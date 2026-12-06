# 18_coverage_mc_binary.R
#
# Monte Carlo interval indicators for the binary regression analysis
# (LOGIT_SPEC.md, Section 4, Monte Carlo). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/18_coverage_mc_binary.R
#
# 500 replications. Replication r draws the design (x1, x2, f1, cluster_id)
# from the data-generating process of 00_simulate_data.R with seed
# 22261027 + r, with simulate() copied line for line from 04_coverage_mc.R.
# Then, from the same random stream:
#   a_g, e     standard normals (40 and n), and U = Phi(sqrt(0.3) a_g + sqrt(0.7) e):
#              each U is uniform, and the U are correlated within clusters
#   y          1(U < F(b0 + x'beta)) for each link, with the same U; beta's
#              slopes are script 14's design values (x1 0.45, x2 -0.33,
#              Middle 0.40, High 0.95) and b0 is set for each link so that
#              mean F(b0 + x'beta) = 0.30. The marginal model is correctly
#              specified for each link.
#   v, w       v standard normal, w = 1 / (0.1 + 0.8 plogis(-x1 + 0.5 v)), as
#              in 07_simulate_pweights.R
# In each replication and for each link, ten fits (OIM, robust and clustered
# unweighted; robust and clustered with w), each giving 95% intervals for the
# four slopes and the four AMEs, computed twice:
#   package    binreg_fit() from this repository's R/ (loaded with pkgload)
#   reference  glm() plus sandwich and marginaleffects, the method of
#              16_r_binary_reference.R, sharing no code with the package
# Targets: the true slopes; for an AME, the sample AME at the true beta given
# that replication's X (weighted by w in the weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, 40,000 in all (500 x 2 links x 5 fits x
# 8 quantities). A rejected or unconverged fit is a failure. Nominal coverage
# is reported for teaching and is not a pass condition.
#
# Writes  validation/output/18_coverage_mc_binary_indicators.csv   one row per
#           replication, link, fit and quantity
#         validation/output/18_coverage_mc_binary_summary.csv      coverage rates
#         validation/output/18_coverage_mc_binary_fits.csv         per package fit:
#           iterations and the separation_combination diagnostics, for the
#           threshold-margin report
# All with LF line endings, in the folder named by RAIDERMETRICS_REF_DIR
# instead when it is set (a rerun, which leaves the committed files
# untouched). RAIDERMETRICS_MC_REPS runs fewer replications, for timing
# only; the outputs then go to a temporary folder.
# Validation-only dependencies (not in DESCRIPTION): pkgload, sandwich and
# marginaleffects (with insight, data.table and Formula), all from the R
# validation library at the versions in
# validation/r_validation_packages.csv (built by
# validation/00_setup_r_validation_lib.R): the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root. A missing package or version stops the script.
# At the end, every loaded namespace is checked against the library's rules
# (validation_lib_check(), in validation/r_validation_lib.R).

n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
base_seed <- 22261027
level <- 0.95
slopes <- c(x1 = 0.45, x2 = -0.33, Middle = 0.40, High = 0.95)
target_rate <- 0.30
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"

source("validation/r_validation_lib.R")
validation_lib_use("Script 18", c("marginaleffects", "insight", "data.table", "Formula"))
for (p in c("pkgload", "sandwich", "marginaleffects"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 18 needs the ", p, " package.")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
cat("sandwich", as.character(packageVersion("sandwich")), "| marginaleffects", as.character(packageVersion("marginaleffects")), "\n")

# The data-generating process of 00_simulate_data.R, copied line for line
# from 04_coverage_mc.R so the random draws come in the same order
simulate <- function(seed) {
  set.seed(seed)
  n <- 2000
  G <- 40
  min_size <- 10
  f1_levels <- c("Low income", "Middle income", "High income")
  size_weights <- rexp(G)
  sizes <- min_size + as.vector(rmultinom(1, n - G * min_size, size_weights))
  cluster_id <- rep(seq_len(G), times = sizes)
  c_g <- rnorm(G)
  a_g <- rnorm(G, sd = 0.5)
  x1 <- rnorm(n)
  x2 <- c_g[cluster_id] + rnorm(n)
  f1_code <- sample(1:3, n, replace = TRUE, prob = c(0.40, 0.35, 0.25))
  e <- rnorm(n, sd = 0.5 + abs(x1))
  u <- a_g[cluster_id] + e
  y <- 1 + 0.5 * x1 - 0.3 * x2 + 0.4 * (f1_code == 2) + 0.8 * (f1_code == 3) + u
  data.frame(y = y, x1 = x1, x2 = x2, f1 = factor(f1_levels[f1_code], levels = f1_levels),
             cluster_id = cluster_id)
}

# The copy must reproduce the committed simulated data exactly
committed <- read.csv("validation/data/sim_ols.csv")
check <- simulate(20261027)
stopifnot(identical(check$y, committed$y), identical(check$x1, committed$x1), identical(check$x2, committed$x2),
          identical(as.character(check$f1), committed$f1), identical(check$cluster_id, committed$cluster_id))
cat("simulate(20261027) reproduces validation/data/sim_ols.csv exactly\n")

cdf <- function(z, link) if (link == "logit") plogis(z) else pnorm(z)
pdf <- function(z, link) if (link == "logit") dlogis(z) else dnorm(z)

# One replication's data: the design, then U, the outcomes and the weights
replicate_data <- function(seed) {
  d <- simulate(seed)
  n <- nrow(d)
  a <- rnorm(40)
  e <- rnorm(n)
  U <- pnorm(sqrt(0.3) * a[d$cluster_id] + sqrt(0.7) * e)
  v <- rnorm(n)
  d$w <- 1 / (0.1 + 0.8 * plogis(-d$x1 + 0.5 * v))
  xb <- slopes[["x1"]] * d$x1 + slopes[["x2"]] * d$x2 + slopes[["Middle"]] * (d$f1 == "Middle income") +
    slopes[["High"]] * (d$f1 == "High income")
  b0 <- c()
  for (link in c("logit", "probit")) {
    b0[link] <- uniroot(function(b) mean(cdf(b + xb, link)) - target_rate, c(-10, 10), tol = 1e-12)$root
    d[[paste0("y_", link)]] <- as.numeric(U < cdf(b0[[link]] + xb, link))
  }
  attr(d, "b0") <- b0
  attr(d, "xb") <- xb
  d
}

# The sample AME at the true beta, given X, with weights wv
true_ames <- function(d, link, wv) {
  b0 <- attr(d, "b0")[[link]]
  xb <- attr(d, "xb")
  eta <- b0 + xb
  W <- sum(wv)
  base <- eta - slopes[["Middle"]] * (d$f1 == "Middle income") - slopes[["High"]] * (d$f1 == "High income")
  c(x1 = sum(wv * pdf(eta, link)) / W * slopes[["x1"]], x2 = sum(wv * pdf(eta, link)) / W * slopes[["x2"]],
    Middle = sum(wv * (cdf(base + slopes[["Middle"]], link) - cdf(base, link))) / W,
    High = sum(wv * (cdf(base + slopes[["High"]], link) - cdf(base, link))) / W)
}

term_keys <- c(x1 = "cov:x1", x2 = "cov:x2", Middle = "fac:2:f1:Middle income", High = "fac:2:f1:High income")
z_crit <- qnorm(1 - (1 - level) / 2)

# Package: slope and AME intervals from binreg_fit(); NULL if it rejects
package_ci <- function(d, link, se, weighted) {
  fit <- tryCatch(
    binreg_fit(d, paste0("y_", link), c("x1", "x2"), "f1", link = link, seType = se,
               cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w", ciWidth = 100 * level),
    raidermetrics_reject = function(e) e)
  if (inherits(fit, "raidermetrics_reject")) return(list(rejected = fit$code))
  cf <- fit$coefs[match(term_keys, fit$coefs$key), ]
  am <- fit$ame[match(term_keys, fit$ame$key), ]
  s <- fit$fit$separation
  list(rejected = NA_character_,
       ci = rbind(cbind(cf$lower, cf$upper), cbind(am$lower, am$upper)),
       diag = data.frame(iterations = fit$fit$iterations, criterion = fit$fit$criterion, n_boundary = s$n_boundary,
                         min_log_min = s$min_log_min, rise = s$rise, kappa_max = s$kappa_max,
                         min_ratio_last5 = s$min_ratio_last5))
}

# Reference: the method of 16_r_binary_reference.R
exact_score <- function(fit, link, wv) {
  X <- model.matrix(fit)
  eta <- drop(X %*% coef(fit))
  lam <- if (link == "logit") fit$y - plogis(eta) else
    ifelse(fit$y == 1, dnorm(eta) / pnorm(eta), -dnorm(eta) / (1 - pnorm(eta)))
  X * (wv * lam)
}
fit_glm <- function(d, link, weighted, wv) {
  ctrl <- glm.control(epsilon = 1e-14, maxit = 100)
  fml <- as.formula(paste0("y_", link, " ~ x1 + x2 + f1"))
  run <- function(start) withCallingHandlers(
    if (weighted) glm(fml, data = d, family = binomial(link), weights = w, control = ctrl, start = start)
    else glm(fml, data = d, family = binomial(link), control = ctrl, start = start),
    warning = function(cnd) {
      if (weighted && conditionMessage(cnd) == "non-integer #successes in a binomial glm!") invokeRestart("muffleWarning")
    })
  fit <- run(NULL)
  stopifnot(fit$converged)
  for (rerun in 1:20) {
    fit <- run(coef(fit))
    stopifnot(fit$converged)
    if (max(abs(colSums(exact_score(fit, link, wv)))) < 1e-10) break
  }
  fit
}
observed_info <- function(fit, link, wv) {
  X <- model.matrix(fit)
  eta <- drop(X %*% coef(fit))
  h <- if (link == "logit") { p <- plogis(eta); p * (1 - p) } else {
    lam <- ifelse(fit$y == 1, dnorm(eta) / pnorm(eta), -dnorm(eta) / (1 - pnorm(eta)))
    lam * (lam + eta)
  }
  crossprod(X, wv * h * X)
}
reference_ci <- function(d, link, se, weighted) {
  wv <- if (weighted) d$w else rep(1, nrow(d))
  fit <- fit_glm(d, link, weighted, wv)
  n <- nobs(fit)
  bread_obs <- n * solve(observed_info(fit, link, wv))
  V <- if (link == "logit") {
    switch(se, oim = vcov(fit), robust = sandwich::vcovHC(fit, type = "HC0") * n / (n - 1),
           cluster = sandwich::vcovCL(fit, cluster = ~cluster_id))
  } else {
    switch(se, oim = bread_obs / n,
           robust = sandwich::sandwich(fit, bread. = bread_obs, meat. = sandwich::meat(fit)) * n / (n - 1),
           cluster = sandwich::sandwich(fit, bread. = bread_obs, meat. = sandwich::meatCL(fit, cluster = ~cluster_id)))
  }
  b <- coef(fit)
  terms <- c("x1", "x2", "f1Middle income", "f1High income")
  s <- sqrt(diag(V))[terms]
  a <- as.data.frame(marginaleffects::avg_slopes(fit, vcov = V, wts = if (weighted) d$w else FALSE))
  lev <- ifelse(a$term == "f1", sub(" - .*$", "", sub("^mean\\((.*)\\) - mean\\((.*)\\)$", "\\1 - \\2", a$contrast)), a$term)
  a <- a[match(c("x1", "x2", "Middle income", "High income"), lev), ]
  rbind(cbind(b[terms] - z_crit * s, b[terms] + z_crit * s),
        cbind(a$estimate - z_crit * a$std.error, a$estimate + z_crit * a$std.error))
}

fits <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
             pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))
rows <- vector("list", n_reps)
diags <- vector("list", n_reps)
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- replicate_data(base_seed + r)
  per <- list()
  dg <- list()
  for (link in c("logit", "probit")) {
    for (fname in names(fits)) {
      se <- fits[[fname]][1]
      weighted <- as.logical(fits[[fname]][2])
      truth <- c(slopes, true_ames(d, link, if (weighted) d$w else rep(1, nrow(d))))
      p <- package_ci(d, link, se, weighted)
      q <- reference_ci(d, link, se, weighted)
      pl <- if (is.na(p$rejected)) p$ci[, 1] else rep(NA_real_, 8)
      pu <- if (is.na(p$rejected)) p$ci[, 2] else rep(NA_real_, 8)
      per[[length(per) + 1]] <- data.frame(
        replication = r, seed = base_seed + r, link = link, fit = fname,
        quantity = rep(c("slope", "ame"), each = 4), term = rep(names(slopes), 2), true_value = unname(truth),
        package_lower = pl, package_upper = pu, reference_lower = unname(q[, 1]), reference_upper = unname(q[, 2]),
        package_covers = pl <= truth & truth <= pu,
        reference_covers = unname(q[, 1] <= truth & truth <= q[, 2]),
        package_rejected = p$rejected)
      if (is.na(p$rejected)) dg[[length(dg) + 1]] <- cbind(data.frame(replication = r, link = link, fit = fname), p$diag)
    }
  }
  rows[[r]] <- do.call(rbind, per)
  diags[[r]] <- do.call(rbind, dg)
  if (r %% 25 == 0) cat(sprintf("replication %d of %d, %.1f minutes\n", r, n_reps,
                                as.numeric(difftime(Sys.time(), started, units = "mins"))))
}
ind <- do.call(rbind, rows)
rownames(ind) <- NULL
dg <- do.call(rbind, diags)
cat("elapsed:", format(round(difftime(Sys.time(), started, units = "mins"), 1)), "\n\n")

# Write a CSV with LF line endings on every platform (as in script 07)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(out_dir, "18_coverage_mc_binary_indicators.csv"))
write_csv_lf(dg, file.path(out_dir, "18_coverage_mc_binary_fits.csv"))

agree <- !is.na(ind$package_covers) & ind$package_covers == ind$reference_covers
n_rejected <- sum(!is.na(ind$package_rejected)) / 8
max_bound_diff <- max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)), na.rm = TRUE)

groups <- split(ind, list(ind$link, ind$fit, ind$quantity, ind$term), drop = TRUE)
summary <- do.call(rbind, lapply(groups, function(x) {
  data.frame(link = x$link[1], fit = x$fit[1], quantity = x$quantity[1], term = x$term[1], replications = nrow(x),
             package_coverage = mean(x$package_covers), reference_coverage = mean(x$reference_covers),
             indicators_identical = all(!is.na(x$package_covers) & x$package_covers == x$reference_covers))
}))
summary$link <- factor(summary$link, levels = c("logit", "probit"))
summary$fit <- factor(summary$fit, levels = names(fits))
summary$quantity <- factor(summary$quantity, levels = c("slope", "ame"))
summary$term <- factor(summary$term, levels = names(slopes))
summary <- summary[order(summary$link, summary$fit, summary$quantity, summary$term), ]
for (v in c("link", "fit", "quantity", "term")) summary[[v]] <- as.character(summary[[v]])
rownames(summary) <- NULL
write_csv_lf(summary, file.path(out_dir, "18_coverage_mc_binary_summary.csv"))

print(summary, row.names = FALSE)
cat("\nIndicators compared:", nrow(ind), " identical:", sum(agree), " package fits rejected:", n_rejected, "\n")
cat("Largest |package - reference| interval bound difference:", format(max_bound_diff, digits = 3), "\n")
cat("Package fits: largest kappa", format(max(dg$kappa_max), digits = 3), "; rows at the boundary in any fit:",
    sum(dg$n_boundary > 0), "; largest rise along the last direction", format(max(dg$rise), digits = 3),
    "; iterations", min(dg$iterations), "to", max(dg$iterations), "\n")
cat("Wrote the indicators, summary and fit diagnostics to", out_dir, "\n")
cat(if (all(agree) && n_rejected == 0) "PASS CONDITION: MET (package and reference indicators identical on every interval)\n"
    else sprintf("PASS CONDITION: NOT MET (%d indicators differ, %g fits rejected)\n", sum(!agree), n_rejected))
validation_lib_check("Script 18")
