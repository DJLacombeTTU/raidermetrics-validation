# 42_coverage_mc_fractional.R
#
# Monte Carlo interval indicators for the fractional regression analysis
# (FRACTIONAL_SPEC.md, Section 4, "Monte Carlo"), design A: the fractional
# logit, clustered, with its weighted variant. Script 43 runs design B (the
# fractional probit) with this script's code: it sets FR_MC_DESIGN to "B" and
# sources this file. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/42_coverage_mc_fractional.R
#
# 500 replications. Replication r draws the design (x1, x2, f1, cluster_id)
# from the data-generating process of 00_simulate_data.R with seed
# base_seed + r (design A 39261027, design B 40261027), with simulate()
# copied line for line from 34_coverage_mc_multinomial.R. Then, from the same
# random stream:
#   a_g, b_g   standard normals (40 each); e, u standard normals (n each);
#   M          uniform (n); v standard normal (n)
#   U1, U2     Phi(sqrt(0.3) a_g + sqrt(0.7) e) and the same with b_g and u:
#              each exactly uniform, and correlated within clusters
#   w          1 / (0.1 + 0.8 plogis(-x1 + 0.5 v)), as in 07_simulate_pweights.R
#   y          with mu = G(x'b): 1(U1 <= mu) when M < 0.2, and
#              qbeta(U2, 6 mu, 6 (1 - mu)) otherwise, so E(y | x) = mu exactly
#              (script 37's generator)
# Design A: G the logistic cdf, b = sim_fractional's (intercept -1.5253981433;
# x1 0.5, x2 -0.4, Middle 0.3, High 0.6). Design B: G the normal cdf, the
# slopes times sqrt(3)/pi and the intercept solved on sim_ols_pw's covariates
# for a mean of 0.25 (asserted against -0.8938112711).
# In each replication, five fits with the design's link (model-based, robust
# and clustered unweighted; robust and clustered with w), each giving 95%
# intervals for the 5 coefficients and the 4 AMEs, twice:
#   package    fracreg_fit() from this repository's R/ (loaded with pkgload)
#   reference  script 40's method, sharing no code with the package and copied
#              from it: glm(quasibinomial) at epsilon = 1e-14, Newton polish
#              with the observed information, the variances by hand
#              (model-based H^-1 at scale 1; robust n/(n - 1); clustered
#              G/(G - 1)), and the analytic AMEs and their Jacobian. On every
#              25th replication, marginaleffects' avg_slopes() with
#              numderiv = "richardson" and the reference's variance is checked
#              against the analytic AMEs, reported only (as script 34).
# Targets: the true coefficients; for an AME, the sample AME at the true
# parameters given that replication's X (weighted by w in the weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, 22,500 per design (500 x 5 fits x 9
# quantities), and on every Wald statistic under the decision rule (the model
# test on the 4 slopes, and the two size tests below). A rejected or
# unconverged fit is counted, by implementation; a package failure where the
# reference succeeds is a failure. Nominal coverage is reported for teaching,
# model-based included (FRACTIONAL_SPEC.md, Section 1, "Why robust"), and is
# not a pass condition.
# The size of the Wald test (reported only): in replication r, after
# everything above, from their own seeds,
#   x3         c3_g + e3, a standard normal cluster component plus noise
#              (seed size3_seed + r: 39761027 for A, 40761027 for B)
#   x4         standard normal noise (seed size4_seed + r: 39861027, 40861027)
# each with true coefficient 0; the model with x1, x2, f1 and the null by
# both implementations for the five SE types, and the Wald test of the null
# (1 df). Their 5% rejection rates against chi2(1), and for the clustered
# fits also W against F(1, G - 1).
#
# Writes (design A: prefix 42_coverage_mc_fractional; design B:
# 43_mc_fractional_probit), in validation/output, or in the folder named by
# RAIDERMETRICS_REF_DIR when it is set, with LF line endings:
#   <prefix>_indicators.csv   one row per replication, fit and quantity
#   <prefix>_summary.csv      coverage rates by fit and quantity
#   <prefix>_fits.csv         per package fit: iterations, the separation
#                             diagnostics, the Wald model test of both
#   <prefix>_size.csv         per replication, fit and null: the Wald
#                             statistic of both implementations
#   <prefix>_me_check.csv     the marginaleffects check, per checked fit
#   <prefix>_failures.csv     the failed or rejected fits, by implementation
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder.
# Validation-only dependencies (not in DESCRIPTION): pkgload, marginaleffects
# and sandwich, from the R validation library at the versions in
# validation/r_validation_packages.csv.

source("validation/r_validation_lib.R")
validation_lib_use(if (exists("FR_MC_DESIGN")) "Script 43" else "Script 42", c("marginaleffects", "sandwich", "numDeriv", "pkgload", "haven"))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

design <- if (exists("FR_MC_DESIGN")) FR_MC_DESIGN else "A"
stopifnot(design %in% c("A", "B"))
link <- if (design == "A") "logit" else "probit"
prefix <- if (design == "A") "42_coverage_mc_fractional" else "43_mc_fractional_probit"
script <- if (design == "A") "Script 42" else "Script 43"
n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
base_seed <- if (design == "A") 39261027 else 40261027
size3_seed <- if (design == "A") 39761027 else 40761027
size4_seed <- if (design == "A") 39861027 else 40861027
level <- 0.95
z_crit <- qnorm(1 - (1 - level) / 2)
me_every <- if (n_reps == 500) 25 else 1
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
cols <-c("_cons", "x1", "x2", "2.f1", "3.f1")
eff <- c("x1", "x2", "2.f1", "3.f1")

# Seeds: every block of FRACTIONAL_SPEC.md, Section 4, is disjoint from the
# earlier scripts' (the largest existing seed is 34261527 in R) and from the
# others of this analysis
for (s0 in c(base_seed, size3_seed, size4_seed)) stopifnot(s0 + 1 > 34261527, s0 + 1 > 38781027)
stopifnot(base_seed + 500 < size3_seed, size3_seed + 500 < size4_seed)
if (design == "A") stopifnot(size4_seed + 500 < 40261028)

# The true parameters
slopes <- c(0.5, -0.4, 0.3, 0.6)
if (design == "A") {
  beta_true <- c(-1.5253981433, slopes)
} else {
  sb <- slopes * sqrt(3) / pi
  pw <- read.csv("validation/data/sim_ols_pw.csv")
  Xp <- cbind(pw$x1, pw$x2, pw$f1 == "Middle income", pw$f1 == "High income")
  a <- stats::uniroot(function(a) mean(pnorm(a + drop(Xp %*% sb))) - 0.25, c(-5, 5), tol = 1e-15)$root
  stopifnot(abs(a - (-0.8938112711)) < 1e-9)
  beta_true <- c(a, sb)
}
names(beta_true) <- cols
cat(sprintf("design %s (%s): true coefficients %s\n", design, link, paste(sprintf("%.10f", beta_true), collapse = " ")))

# The data-generating process of 00_simulate_data.R, copied line for line
# from 34_coverage_mc_multinomial.R so the random draws come in the same order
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
committed <- read.csv("validation/data/sim_ols.csv")
check <- simulate(20261027)
stopifnot(identical(check$y, committed$y), identical(check$x1, committed$x1), identical(check$x2, committed$x2),
          identical(as.character(check$f1), committed$f1), identical(check$cluster_id, committed$cluster_id))
cat("simulate(20261027) reproduces validation/data/sim_ols.csv exactly\n")

Gf <- function(e) if (link == "logit") plogis(e) else pnorm(e)
gf <- function(e) if (link == "logit") dlogis(e) else dnorm(e)
gp <- function(e) if (link == "logit") dlogis(e) * (1 - 2 * plogis(e)) else -e * dnorm(e)
design_matrix <- function(d, extra = NULL) {
  X <- cbind(1, d$x1, d$x2, as.numeric(d$f1 == "Middle income"), as.numeric(d$f1 == "High income"))
  colnames(X) <- cols
  if (!is.null(extra)) { X <- cbind(X, d[[extra]]); colnames(X)[ncol(X)] <- extra }
  X
}

# One replication's data: the design, then the copulas, the weights and y
replicate_data <- function(seed) {
  d <- simulate(seed)
  n <- nrow(d)
  a <- rnorm(40)
  b <- rnorm(40)
  e <- rnorm(n)
  u <- rnorm(n)
  M <- runif(n)
  v <- rnorm(n)
  U1 <- pnorm(sqrt(0.3) * a[d$cluster_id] + sqrt(0.7) * e)
  U2 <- pnorm(sqrt(0.3) * b[d$cluster_id] + sqrt(0.7) * u)
  d$w <- 1 / (0.1 + 0.8 * plogis(-d$x1 + 0.5 * v))
  mu <- Gf(drop(design_matrix(d) %*% beta_true))
  yb <- qbeta(U2, 6 * mu, 6 * (1 - mu))
  stopifnot(all(yb > 0 & yb < 1))
  d$stock_share <- ifelse(M < 0.2, as.numeric(U1 <= mu), yb)
  d
}

# The sample AMEs at the true parameters, given X, with weights wv
true_ames <- function(d, wv) {
  X <- design_matrix(d)
  W <- sum(wv)
  e <- drop(X %*% beta_true)
  out <- c(x1 = sum(wv * gf(e)) / W * beta_true[["x1"]], x2 = sum(wv * gf(e)) / W * beta_true[["x2"]])
  X0 <- X; X0[, c("2.f1", "3.f1")] <- 0
  for (l in 2:3) { Xl <- X0; Xl[, paste0(l, ".f1")] <- 1
    out[paste0(l, ".f1")] <- sum(wv * (Gf(drop(Xl %*% beta_true)) - Gf(drop(X0 %*% beta_true)))) / W }
  out[eff]
}

# ---- The reference (script 40's method) --------------------------------------
lG <- function(e) if (link == "logit") plogis(e, log.p = TRUE) else pnorm(e, log.p = TRUE)
lam <- function(e, y) {
  if (link == "logit") return(y - plogis(e))
  r1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE)); r0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  ifelse(y > 0, y * r1, 0) - ifelse(y < 1, (1 - y) * r0, 0)
}
hw <- function(e, y) {
  if (link == "logit") return(exp(plogis(e, log.p = TRUE) + plogis(-e, log.p = TRUE)))
  r1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE)); r0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  pmin(pmax(ifelse(y > 0, y * r1 * (r1 + e), 0) + ifelse(y < 1, (1 - y) * r0 * (r0 - e), 0), 0), 1)
}
ref_estimate <- function(X, y, w) {
  g0 <- suppressWarnings(glm.fit(X, y, weights = w, family = quasibinomial(link = link),
                                 control = glm.control(epsilon = 1e-14, maxit = 100)))
  b <- g0$coefficients
  for (it in 1:50) {
    e <- drop(X %*% b)
    g <- colSums(X * (w * lam(e, y)))
    H <- crossprod(X, X * (w * hw(e, y)))
    dd <- solve(H, g)
    if (sum(g * dd) < 1e-24) break
    b <- b + dd
  }
  stopifnot(sum(g * dd) < 1e-24, max(abs(g)) < 1e-9 * max(1, sum(w)))
  e <- drop(X %*% b)
  list(b = b, Hi = solve(H), S = X * (w * lam(e, y)), e = e)
}
ref_vcov <- function(f, se, cl) {
  n <- nrow(f$S)
  switch(se, oim = f$Hi,
         robust = f$Hi %*% crossprod(f$S) %*% f$Hi * n / (n - 1),
         cluster = { Sc <- rowsum(f$S, cl); G <- nrow(Sc); f$Hi %*% crossprod(Sc) %*% f$Hi * G / (G - 1) })
}
ref_ames <- function(X, b, w) {
  W <- sum(w)
  e <- drop(X %*% b)
  est <- c(); J <- NULL
  for (v in c("x1", "x2")) {
    est <- c(est, sum(w * gf(e)) / W * b[[v]])
    J <- rbind(J, colSums(w * (gf(e) * outer(rep(1, nrow(X)), as.numeric(colnames(X) == v)) + b[[v]] * gp(e) * X)) / W)
  }
  X0 <- X; X0[, c("2.f1", "3.f1")] <- 0
  for (l in 2:3) {
    Xl <- X0; Xl[, paste0(l, ".f1")] <- 1
    est <- c(est, sum(w * (Gf(drop(Xl %*% b)) - Gf(drop(X0 %*% b)))) / W)
    J <- rbind(J, colSums(w * (drop(gf(Xl %*% b)) * Xl - drop(gf(X0 %*% b)) * X0)) / W)
  }
  list(est = setNames(est, eff), J = J)
}
fits <- list(oim = c("oim", "FALSE"), robust = c("robust", "FALSE"), cluster = c("cluster", "FALSE"),
             pw_robust = c("robust", "TRUE"), pw_cluster = c("cluster", "TRUE"))

reference_all <- function(d) {
  X <- design_matrix(d)
  y <- d$stock_share
  fu <- ref_estimate(X, y, rep(1, nrow(d)))
  fw <- ref_estimate(X, y, d$w)
  out <- list()
  for (fname in names(fits)) {
    weighted <- as.logical(fits[[fname]][2])
    f <- if (weighted) fw else fu
    w <- if (weighted) d$w else rep(1, nrow(d))
    V <- ref_vcov(f, fits[[fname]][1], d$cluster_id)
    se <- sqrt(diag(V))
    am <- ref_ames(X, f$b, w)
    ase <- sqrt(diag(am$J %*% V %*% t(am$J)))
    est <- c(f$b, am$est)
    sev <- c(se, ase)
    wald <- drop(t(f$b[2:5]) %*% solve(V[2:5, 2:5], f$b[2:5]))
    out[[fname]] <- list(ci = cbind(est - z_crit * sev, est + z_crit * sev), est = est, wald = wald, f = f, V = V)
  }
  out
}
reference_size <- function(d, extra) {
  X <- design_matrix(d, extra)
  y <- d$stock_share
  fu <- ref_estimate(X, y, rep(1, nrow(d)))
  fw <- ref_estimate(X, y, d$w)
  vapply(names(fits), function(fname) {
    f <- if (as.logical(fits[[fname]][2])) fw else fu
    V <- ref_vcov(f, fits[[fname]][1], d$cluster_id)
    f$b[[extra]]^2 / V[extra, extra]
  }, 0)
}

# ---- The package -------------------------------------------------------------
package_fit <- function(d, se, weighted, extra = NULL) {
  p <- tryCatch(fracreg_fit(d, "stock_share", c("x1", "x2", extra), "f1", link = link, seType = se,
                            cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w"),
                raidermetrics_reject = function(e) e)
  if (inherits(p, "raidermetrics_reject")) return(list(rejected = p$code))
  cf <- p$coefs
  am <- p$ame
  list(rejected = NA_character_, fit = p,
       ci = rbind(cbind(cf$lower, cf$upper), cbind(am$lower, am$upper)),
       wald = p$fit$chi2,
       null_wald = if (!is.null(extra)) (cf$estimate[cf$key == paste0("cov:", extra)] / cf$se[cf$key == paste0("cov:", extra)])^2 else NA_real_)
}

me_check <- function(d, ref) {
  dd <- d
  dd$wt_ <- d$w
  out <- c()
  for (fname in c("robust", "pw_cluster")) {
    weighted <- as.logical(fits[[fname]][2])
    dd$wt_ <- if (weighted) d$w else 1
    g <- suppressWarnings(glm(stock_share ~ x1 + x2 + f1, family = quasibinomial(link = link), data = dd, weights = wt_,
                              control = glm.control(epsilon = 1e-14, maxit = 100)))
    g$coefficients[] <- ref[[fname]]$f$b
    V <- ref[[fname]]$V
    dimnames(V) <- list(names(coef(g)), names(coef(g)))
    me <- marginaleffects::avg_slopes(g, vcov = V, numderiv = "richardson", wts = if (weighted) "wt_" else FALSE)
    me <- me[order(match(paste(me$term, me$contrast), c("x1 dY/dX", "x2 dY/dX", "f1 Middle income - Low income",
                                                         "f1 High income - Low income"))), ]
    # positions 6 to 9: the AMEs (the coefficients come first, with the same names)
    a <- unname(ref[[fname]]$est[6:9])
    ci <- ref[[fname]]$ci[6:9, ]
    se_a <- (ci[, 2] - ci[, 1]) / (2 * z_crit)
    out[paste0(fname, "_est")] <- max(abs(me$estimate - a) / abs(a))
    out[paste0(fname, "_se")] <- max(abs(me$std.error - se_a) / se_a)
  }
  out
}

# ---- The replications --------------------------------------------------------
rows <- vector("list", n_reps)
fitrows <- vector("list", n_reps)
sizerows <- vector("list", n_reps)
gaps <- list()
failures <- list()
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- replicate_data(base_seed + r)
  ref <- tryCatch(reference_all(d), error = function(e) e)
  ref_failed <- inherits(ref, "error")
  per <- list(); fr <- list()
  for (fname in names(fits)) {
    se <- fits[[fname]][1]
    weighted <- as.logical(fits[[fname]][2])
    truth <- c(beta_true, true_ames(d, if (weighted) d$w else rep(1, nrow(d))))
    p <- package_fit(d, se, weighted)
    ok <- is.na(p$rejected)
    if (!ok || ref_failed) failures[[length(failures) + 1]] <- data.frame(replication = r, part = "main", fit = fname,
      package = if (ok) "ok" else p$rejected, reference = if (ref_failed) conditionMessage(ref) else "ok")
    pl <- if (ok) p$ci[, 1] else rep(NA_real_, 9)
    pu <- if (ok) p$ci[, 2] else rep(NA_real_, 9)
    rl <- if (!ref_failed) ref[[fname]]$ci[, 1] else rep(NA_real_, 9)
    ru <- if (!ref_failed) ref[[fname]]$ci[, 2] else rep(NA_real_, 9)
    per[[length(per) + 1]] <- data.frame(
      replication = r, seed = base_seed + r, fit = fname,
      quantity = rep(c("coefficient", "ame"), c(5, 4)), term = c(cols, eff), true_value = unname(truth),
      package_lower = pl, package_upper = pu, reference_lower = unname(rl), reference_upper = unname(ru),
      package_covers = pl <= truth & truth <= pu, reference_covers = unname(rl <= truth & truth <= ru),
      package_rejected = p$rejected)
    if (ok) {
      sp <- p$fit$fit$separation
      fr[[length(fr) + 1]] <- data.frame(replication = r, fit = fname, iterations = p$fit$fit$iterations,
        min_eigen = p$fit$fit$min_eigen, rank_interior = p$fit$fit$rank_interior, k = p$fit$fit$k,
        n_boundary = sp$n_boundary, min_rel_info = sp$min_rel_info, kappa_max = sp$kappa_max,
        n_zero = p$fit$outcome_summary$n[1], n_one = p$fit$outcome_summary$n[3],
        package_wald = p$wald, reference_wald = if (ref_failed) NA_real_ else ref[[fname]]$wald)
    }
  }
  if (r %% me_every == 0 && !ref_failed) gaps[[length(gaps) + 1]] <- cbind(data.frame(replication = r), t(me_check(d, ref)))
  # The size of the Wald test, after everything above: x3 and x4
  sz <- list()
  for (nul in c("x3", "x4")) {
    s0 <- if (nul == "x3") size3_seed else size4_seed
    set.seed(s0 + r)
    if (nul == "x3") {
      c3 <- rnorm(40)
      d$x3 <- c3[d$cluster_id] + rnorm(nrow(d))
    } else {
      d$x4 <- rnorm(nrow(d))
    }
    rs <- tryCatch(reference_size(d, nul), error = function(e) e)
    rs_failed <- inherits(rs, "error")
    for (fname in names(fits)) {
      p <- package_fit(d, fits[[fname]][1], as.logical(fits[[fname]][2]), extra = nul)
      ok <- is.na(p$rejected)
      if (!ok || rs_failed) failures[[length(failures) + 1]] <- data.frame(replication = r, part = nul, fit = fname,
        package = if (ok) "ok" else p$rejected, reference = if (rs_failed) conditionMessage(rs) else "ok")
      sz[[length(sz) + 1]] <- data.frame(replication = r, seed = s0 + r, null = nul, fit = fname,
        package_wald = if (ok) p$null_wald else NA_real_, reference_wald = if (rs_failed) NA_real_ else unname(rs[fname]),
        G = length(unique(d$cluster_id)))
    }
    d[[nul]] <- NULL
  }
  rows[[r]] <- do.call(rbind, per)
  fitrows[[r]] <- if (length(fr)) do.call(rbind, fr) else NULL
  sizerows[[r]] <- do.call(rbind, sz)
  if (r %% 25 == 0) cat(sprintf("replication %d of %d, %.1f minutes\n", r, n_reps, as.numeric(difftime(Sys.time(), started, units = "mins"))))
}
elapsed <- as.numeric(difftime(Sys.time(), started, units = "mins"))
ind <- do.call(rbind, rows)
rownames(ind) <- NULL
fd <- do.call(rbind, fitrows)
sz <- do.call(rbind, sizerows)
gp <- if (length(gaps)) do.call(rbind, gaps) else NULL
fl <- if (length(failures)) do.call(rbind, failures) else
  data.frame(replication = integer(0), part = character(0), fit = character(0), package = character(0), reference = character(0))

# ---- The decision rule and the report ----------------------------------------
rule_ok <- function(a, b) !is.na(a) & !is.na(b) & (abs(a - b) <= 1e-6 * abs(b) | (abs(b) < 1e-6 & abs(a - b) <= 1e-8))
ind$agree <- (ind$package_covers == ind$reference_covers) %in% TRUE
fd$wald_agree <- rule_ok(fd$package_wald, fd$reference_wald) | (is.na(fd$package_wald) & is.na(fd$reference_wald))
sz$agree <- rule_ok(sz$package_wald, sz$reference_wald)
bound_gap <- max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)), na.rm = TRUE)
cat(sprintf("\n==== design %s (%s), %d replications, %.1f minutes\n", design, link, n_reps, elapsed))
cat(sprintf("interval indicators: %d of %d agree; largest difference between interval bounds %.2e\n", sum(ind$agree), nrow(ind), bound_gap))
cat(sprintf("Wald model tests: %d of %d agree (largest relative difference %.2e)\n", sum(fd$wald_agree), nrow(fd),
            max(abs(fd$package_wald - fd$reference_wald) / abs(fd$reference_wald), na.rm = TRUE)))
cat(sprintf("Wald size tests: %d of %d agree (largest relative difference %.2e)\n", sum(sz$agree), nrow(sz),
            max(abs(sz$package_wald - sz$reference_wald) / abs(sz$reference_wald), na.rm = TRUE)))
cat(sprintf("failed or rejected fits: %d (package %d, reference %d)\n", nrow(fl), sum(fl$package != "ok"), sum(fl$reference != "ok")))
summary <- aggregate(cbind(package = package_covers, reference = reference_covers) ~ fit + quantity + term, data = ind, FUN = mean)
cat("\nnominal coverage (package = reference), range over the coefficients and over the AMEs:\n")
for (fname in names(fits)) {
  s <- summary[summary$fit == fname, ]
  cat(sprintf("  %-10s coefficients %.3f-%.3f   AMEs %.3f-%.3f\n", fname, min(s$package[s$quantity == "coefficient"]),
              max(s$package[s$quantity == "coefficient"]), min(s$package[s$quantity == "ame"]), max(s$package[s$quantity == "ame"])))
}
cat("\nWald test size at 5% (package; chi2(1), and F(1, G - 1) for the clustered fits):\n")
for (nul in c("x3", "x4")) for (fname in names(fits)) {
  s <- sz[sz$null == nul & sz$fit == fname, ]
  chi <- mean(s$package_wald > qchisq(0.95, 1), na.rm = TRUE)
  ff <- if (grepl("cluster", fname)) sprintf("; F(1, G - 1) %.3f", mean(s$package_wald > qf(0.95, 1, s$G - 1), na.rm = TRUE)) else ""
  cat(sprintf("  %s %-10s chi2 %.3f%s\n", nul, fname, chi, ff))
}
if (!is.null(gp)) cat(sprintf("\nmarginaleffects against the analytic AMEs (%d checks): estimates %.2e, SEs %.2e\n", nrow(gp),
                              max(gp[, grepl("_est$", names(gp))]), max(gp[, grepl("_se$", names(gp))])))
cat(sprintf("package fits: iterations %d-%d; smallest equilibrated eigenvalue %.3g; rows at 0 %d-%d, at 1 %d-%d; separation rule applied in %d fits\n",
            min(fd$iterations), max(fd$iterations), min(fd$min_eigen), min(fd$n_zero), max(fd$n_zero), min(fd$n_one), max(fd$n_one),
            sum(fd$rank_interior < fd$k)))

write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
fmt <- function(x) { for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- sprintf("%.17g", x[[v]]); x }
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(fmt(ind), file.path(out_dir, paste0(prefix, "_indicators.csv")))
write_csv_lf(fmt(summary), file.path(out_dir, paste0(prefix, "_summary.csv")))
write_csv_lf(fmt(fd), file.path(out_dir, paste0(prefix, "_fits.csv")))
write_csv_lf(fmt(sz), file.path(out_dir, paste0(prefix, "_size.csv")))
if (!is.null(gp)) write_csv_lf(fmt(gp), file.path(out_dir, paste0(prefix, "_me_check.csv")))
write_csv_lf(fl, file.path(out_dir, paste0(prefix, "_failures.csv")))
cat("wrote", prefix, "outputs in", out_dir, "\n")
validation_lib_check(script)
pass <- all(ind$agree) && all(fd$wald_agree) && all(sz$agree) && !any(fl$package != "ok" & fl$reference == "ok")
cat(if (pass) "PASS: the package and the reference agree on every interval indicator and Wald statistic\n" else
  "FAIL: see the counts above\n")
