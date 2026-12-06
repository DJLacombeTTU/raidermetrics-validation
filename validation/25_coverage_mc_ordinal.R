# 25_coverage_mc_ordinal.R
#
# Monte Carlo interval indicators for the ordered regression analysis
# (ORDINAL_SPEC.md, Section 4, Monte Carlo), design A: proportional odds true.
# Design B (x2 varying) is script 26 (O3g). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/25_coverage_mc_ordinal.R
#
# 500 replications. Replication r draws the design (x1, x2, f1, cluster_id)
# from the data-generating process of 00_simulate_data.R with seed
# 25261027 + r, with simulate() copied line for line from
# 18_coverage_mc_binary.R. Then, from the same random stream:
#   a_g, e     standard normals (40 and n), and U = Phi(sqrt(0.3) a_g + sqrt(0.7) e):
#              each U is uniform, and the U are correlated within clusters
#   v, w       v standard normal, w = 1 / (0.1 + 0.8 plogis(-x1 + 0.5 v)), as
#              in 07_simulate_pweights.R
#   y          for each link, 1 + sum_j 1(U > F(kappa_j - x'beta)), with the
#              same U; beta is the design of sim_ordinal (x1 0.45, x2 -0.33,
#              Middle 0.40, High 0.95), and kappa is solved for each link so
#              that mean F(kappa_j - x'beta) = 0.10, 0.30, 0.65, 0.90. So
#              P(y <= j | x) = F(kappa_j - x'beta) exactly: proportional odds
#              holds, for each link.
# In each replication and for each link, ten fits (OIM, robust and clustered
# unweighted; robust and clustered with w), each giving 95% intervals for the
# four slopes and the twenty AMEs (four terms on five categories), twice:
#   package    ordreg_fit() from this repository's R/ (loaded with pkgload)
#   reference  script 23's method, sharing no code with the package: clm with
#              script 23's sandwich (vcov_theta()), and script 23's analytic
#              AMEs and their Jacobian (margins_psi()) (owner decision, O3
#              design). On every 25th replication, marginaleffects'
#              avg_slopes() with numderiv = "richardson" is checked against
#              the analytic AMEs for every fit: the estimates within 1e-6
#              (relative), a condition of the run; the SEs reported only, with
#              their largest gap (owner decision, 2026-10-29). In the first
#              full run three fits of replication 25 (probit, unweighted)
#              had SE gaps of 6.4e-6 to 6.8e-6, all on x1's AME on category 3
#              (0.00026, near zero), with marginaleffects' built-in Richardson
#              and with numDeriv's alike. There the package's SE and a
#              Richardson difference of the analytic AMEs both agree with the
#              analytic SE within 6e-12, so the gap is marginaleffects'
#              numerical error. The AME SEs are judged through the interval
#              indicators against the analytic R reference.
# Targets: the true slopes; for an AME, the sample AME at the true parameters
# given that replication's X (weighted by w in the weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, 120,000 in all (500 x 2 links x 5 fits
# x 24 quantities). A rejected or unconverged fit is a failure. Nominal
# coverage is reported for teaching and is not a pass condition.
# Reported only, not a pass condition (owner decision, 2026-10-29): the 5%
# rejection rates, under these clustered proportional odds data, of
#   the Brant test, overall and for x1 and x2 (logit, unweighted,
#     model-based), from the package and from script 23's brant_test();
#   the Wald test of x2's constraints with clustered SEs (logit, unweighted),
#     from the reference: clm(nominal = ~ x2) with script 23's clustered
#     sandwich. The package's is added in O3g.
#
# Writes  validation/output/25_coverage_mc_ordinal_indicators.csv   one row per
#           replication, link, fit and quantity
#         validation/output/25_coverage_mc_ordinal_summary.csv      coverage rates
#         validation/output/25_coverage_mc_ordinal_fits.csv         per package fit:
#           iterations and the separation_combination diagnostics
#         validation/output/25_coverage_mc_ordinal_tests.csv        per replication:
#           the Brant and Wald statistics and p-values
#         validation/output/25_coverage_mc_ordinal_me_check.csv     the
#           marginaleffects check, per checked fit
# All with LF line endings, in the folder named by RAIDERMETRICS_REF_DIR
# instead when it is set (a rerun, which leaves the committed files
# untouched). RAIDERMETRICS_MC_REPS runs fewer replications, for timing
# only; the outputs then go to a temporary folder.
# Validation-only dependencies (not in DESCRIPTION): pkgload, haven,
# sandwich, ordinal, marginaleffects, VGAM and brant (the last four needed to
# source script 23), all from the R validation library, which script
# 23's code finds and checks when this script sources it: the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root, at the versions in validation/r_validation_packages.csv.
# A missing package or version stops the script.

n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
base_seed <- 25261027
level <- 0.95
slopes <- c(x1 = 0.45, x2 = -0.33, Middle = 0.40, High = 0.95)
cum_shares <- c(0.10, 0.30, 0.65, 0.90)
J <- 5
# the marginaleffects check: every 25th replication (every one in a timing run)
me_every <- if (n_reps == 500) 25 else 1
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"

# Script 23's functions, without running its main part
ref <- new.env()
sys.source("validation/23_r_ordinal_reference.R", envir = ref)
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
cat("Versions:", paste(names(ref$versions), ref$versions, collapse = ", "), "\n")

# No seed of this design overlaps an earlier script's (ORDINAL_SPEC.md,
# Section 4, The seed rule)
seeds <- base_seed + seq_len(500)
stopifnot(min(seeds) > 24261027 + 500, max(seeds) < 26261027, max(seeds) < 27261027)

# The data-generating process of 00_simulate_data.R, copied line for line
# from 18_coverage_mc_binary.R so the random draws come in the same order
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

# One replication's data: the design, then U, the weights and the outcomes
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
  kappa <- list()
  for (link in c("logit", "probit")) {
    kappa[[link]] <- vapply(seq_len(J - 1), function(j)
      uniroot(function(k) mean(cdf(k - xb, link)) - cum_shares[j], c(-20, 20), tol = 1e-12)$root, 0)
    Fc <- vapply(seq_len(J - 1), function(j) cdf(kappa[[link]][j] - xb, link), numeric(n))
    d[[paste0("y_", link)]] <- 1 + rowSums(U > Fc)
  }
  attr(d, "kappa") <- kappa
  attr(d, "xb") <- xb
  d
}

# The sample AMEs at the true parameters, given X, with weights wv: for a
# covariate on category m, beta_v (f(l_m) - f(u_m)); for a level, the
# discrete change of P_m from the reference level
true_ames <- function(d, link, wv) {
  kap <- c(-Inf, attr(d, "kappa")[[link]], Inf)
  xb <- attr(d, "xb")
  W <- sum(wv)
  base <- xb - slopes[["Middle"]] * (d$f1 == "Middle income") - slopes[["High"]] * (d$f1 == "High income")
  P <- function(eta, m) cdf(kap[m + 1] - eta, link) - cdf(kap[m] - eta, link)
  f0 <- function(t) ifelse(is.finite(t), pdf(t, link), 0)
  out <- c()
  for (term in names(slopes)) for (m in seq_len(J)) {
    out[paste0(term, ":out", m)] <- if (term %in% c("x1", "x2")) {
      sum(wv * slopes[[term]] * (f0(kap[m] - xb) - f0(kap[m + 1] - xb))) / W
    } else {
      sum(wv * (P(base + slopes[[term]], m) - P(base, m))) / W
    }
  }
  out
}

term_keys <- c(x1 = "cov:x1", x2 = "cov:x2", Middle = "fac:2:f1:Middle income", High = "fac:2:f1:High income")
ref_terms <- c(x1 = "x1", x2 = "x2", Middle = "2.f1", High = "3.f1")
clm_terms <- c(x1 = "x1", x2 = "x2", Middle = "f1Middle income", High = "f1High income")
ame_names <- as.vector(outer(names(slopes), seq_len(J), function(t, m) paste0(t, ":out", m)))
z_crit <- qnorm(1 - (1 - level) / 2)

# Package: slope and AME intervals from ordreg_fit(); NULL if it rejects
package_ci <- function(d, link, se, weighted) {
  fit <- tryCatch(
    ordreg_fit(d, paste0("y_", link), c("x1", "x2"), "f1", link = link, seType = se,
               cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w", ciWidth = 100 * level),
    raidermetrics_reject = function(e) e)
  if (inherits(fit, "raidermetrics_reject")) return(list(rejected = fit$code))
  cf <- fit$coefs[match(term_keys, fit$coefs$key), ]
  ak <- as.vector(outer(term_keys, seq_len(J), function(k, m) paste0("out:", m, ":", k)))
  am <- fit$ame[match(ak, fit$ame$key), ]
  s <- fit$fit$separation
  list(rejected = NA_character_,
       ci = rbind(cbind(cf$lower, cf$upper), cbind(am$lower, am$upper)),
       brant = fit$brant,
       diag = data.frame(iterations = fit$fit$iterations, criterion = fit$fit$criterion, n_boundary = s$n_boundary,
                         min_log_min = s$min_log_min, rise = s$rise, kappa_max = s$kappa_max,
                         min_ratio_last5 = s$min_ratio_last5))
}

# Reference: script 23's method. Data in script 23's layout: y, yf, x1, x2,
# f1, cluster_id, w
ref_data <- function(d, link) {
  y <- as.integer(d[[paste0("y_", link)]])
  data.frame(y = y, yf = factor(y), x1 = d$x1, x2 = d$x2, f1 = d$f1, cluster_id = d$cluster_id, w = d$w)
}
reference_ci <- function(dd, link, se, weighted, me_check) {
  wv <- if (weighted) dd$w else rep(1, nrow(dd))
  fit <- ref$fit_clm(dd, "po", link, weighted)
  A <- ref$psi_map(fit, J)
  psi <- drop(A %*% coef(fit))
  ls <- ref$loglik_scores(psi, dd, link, wv)
  stopifnot(max(abs(colSums(ls$S %*% A))) < 1e-9)
  Vt <- ref$vcov_theta(fit, A, dd, link, se, wv)
  b <- coef(fit)[clm_terms]
  s <- sqrt(diag(Vt))[clm_terms]
  an <- ref$margins_psi(psi, dd, link, wv, J, at = "average")
  Ga <- an$G %*% A
  ase <- sqrt(diag(Ga %*% Vt %*% t(Ga)))
  names(ase) <- names(an$value) <- an$term
  wanted <- as.vector(outer(ref_terms, seq_len(J), function(t, m) paste0(t, ":out", m)))
  ae <- an$value[wanted]
  as <- ase[wanted]
  gap <- NULL
  if (me_check) {
    me <- ref$me_margins(fit, dd, "ame", Vt, weighted)
    m <- match(wanted, me$term)
    stopifnot(!anyNA(m))
    gap <- c(estimate = max(abs(me$estimate[m] - ae) / abs(ae)), se = max(abs(me$std.error[m] - as) / as))
  }
  list(ci = rbind(cbind(b - z_crit * s, b + z_crit * s), cbind(ae - z_crit * as, ae + z_crit * as)), gap = gap)
}

# The reported-only tests on the logit outcome, unweighted: script 23's Brant
# test, and the clustered Wald test of x2's constraints from clm(nominal = ~ x2)
reference_tests <- function(dd) {
  bt <- ref$brant_test(dd)
  fit <- ref$fit_clm(dd, "npl", "logit", FALSE)
  A <- ref$psi_map(fit, J)
  psi <- drop(A %*% coef(fit))
  Vt <- ref$vcov_theta(fit, A, dd, "logit", "cluster", rep(1, nrow(dd)))
  Vp <- A %*% Vt %*% t(A)
  k <- length(ref$xcols)
  R <- t(vapply(2:(J - 1), function(j) {
    r <- numeric((J - 1) * (k + 1))
    r[match("x2", ref$xcols)] <- 1
    r[(j - 1) * (k + 1) + match("x2", ref$xcols)] <- -1
    r
  }, numeric((J - 1) * (k + 1))))
  wald <- drop(t(R %*% psi) %*% solve(R %*% Vp %*% t(R), R %*% psi))
  list(brant = bt, wald = wald, wald_df = nrow(R), wald_p = pchisq(wald, nrow(R), lower.tail = FALSE))
}

fits <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
             pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))
rows <- vector("list", n_reps)
diags <- vector("list", n_reps)
tests <- vector("list", n_reps)
gaps <- list()
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- replicate_data(base_seed + r)
  me_check <- r %% me_every == 0
  per <- list()
  dg <- list()
  for (link in c("logit", "probit")) {
    dd <- ref_data(d, link)
    for (fname in names(fits)) {
      se <- fits[[fname]][1]
      weighted <- as.logical(fits[[fname]][2])
      truth <- c(slopes, true_ames(d, link, if (weighted) d$w else rep(1, nrow(d)))[ame_names])
      p <- package_ci(d, link, se, weighted)
      q <- reference_ci(dd, link, se, weighted, me_check)
      if (me_check) gaps[[length(gaps) + 1]] <- data.frame(replication = r, link = link, fit = fname,
                                                           estimate_gap = q$gap[["estimate"]], se_gap = q$gap[["se"]])
      ok <- is.na(p$rejected)
      pl <- if (ok) p$ci[, 1] else rep(NA_real_, 24)
      pu <- if (ok) p$ci[, 2] else rep(NA_real_, 24)
      per[[length(per) + 1]] <- data.frame(
        replication = r, seed = base_seed + r, link = link, fit = fname,
        quantity = rep(c("slope", "ame"), c(4, 20)), term = c(names(slopes), ame_names), true_value = unname(truth),
        package_lower = pl, package_upper = pu, reference_lower = unname(q$ci[, 1]), reference_upper = unname(q$ci[, 2]),
        package_covers = pl <= truth & truth <= pu,
        reference_covers = unname(q$ci[, 1] <= truth & truth <= q$ci[, 2]),
        package_rejected = p$rejected)
      if (ok) dg[[length(dg) + 1]] <- cbind(data.frame(replication = r, link = link, fit = fname), p$diag)
      if (link == "logit" && fname == "oim") {
        rt <- reference_tests(dd)
        pb <- if (ok) p$brant else list(status = "rejected", table = NULL)
        tab <- pb$table
        tests[[r]] <- data.frame(
          replication = r, package_brant_status = pb$status,
          package_brant_chi2 = if (is.null(tab)) NA else tab$chi2[1], package_brant_p = if (is.null(tab)) NA else tab$p[1],
          package_brant_x1_chi2 = if (is.null(tab)) NA else tab$chi2[tab$term == "cov:x1"],
          package_brant_x1_p = if (is.null(tab)) NA else tab$p[tab$term == "cov:x1"],
          package_brant_x2_chi2 = if (is.null(tab)) NA else tab$chi2[tab$term == "cov:x2"],
          package_brant_x2_p = if (is.null(tab)) NA else tab$p[tab$term == "cov:x2"],
          reference_brant_chi2 = rt$brant$chi2[1], reference_brant_p = rt$brant$p[1],
          reference_brant_x1_chi2 = rt$brant$chi2[rt$brant$term == "x1"], reference_brant_x1_p = rt$brant$p[rt$brant$term == "x1"],
          reference_brant_x2_chi2 = rt$brant$chi2[rt$brant$term == "x2"], reference_brant_x2_p = rt$brant$p[rt$brant$term == "x2"],
          reference_wald_x2_cluster_chi2 = rt$wald, reference_wald_x2_cluster_df = rt$wald_df,
          reference_wald_x2_cluster_p = rt$wald_p)
      }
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
ts <- do.call(rbind, tests)
gp <- do.call(rbind, gaps)
cat("elapsed:", format(round(difftime(Sys.time(), started, units = "mins"), 1)), "\n\n")

# Write a CSV with LF line endings on every platform (as in script 07)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
summary <- aggregate(cbind(package = package_covers, reference = reference_covers) ~ link + fit + quantity + term,
                     data = ind, FUN = mean)
fmt <- function(x) { for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- sprintf("%.17g", x[[v]]); x }
write_csv_lf(fmt(ind), file.path(out_dir, "25_coverage_mc_ordinal_indicators.csv"))
write_csv_lf(fmt(summary), file.path(out_dir, "25_coverage_mc_ordinal_summary.csv"))
write_csv_lf(fmt(dg), file.path(out_dir, "25_coverage_mc_ordinal_fits.csv"))
write_csv_lf(fmt(ts), file.path(out_dir, "25_coverage_mc_ordinal_tests.csv"))
write_csv_lf(fmt(gp), file.path(out_dir, "25_coverage_mc_ordinal_me_check.csv"))

# The pass condition and the reports
same <- !is.na(ind$package_covers) & ind$package_covers == ind$reference_covers
bound <- max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)), na.rm = TRUE)
cat("Indicators compared:", nrow(ind), " identical:", sum(same), " package fits rejected:",
    sum(!is.na(ind$package_rejected)) / 24, "\n")
cat("Largest |package - reference| interval bound difference:", format(bound, digits = 3), "\n")
cat("Package fits: largest kappa", format(max(dg$kappa_max), digits = 3), "; rows at the boundary in any fit:",
    sum(dg$n_boundary), "; smallest log boundary measure", format(min(dg$min_log_min), digits = 4),
    "; largest rise along the last direction", format(max(dg$rise, na.rm = TRUE), digits = 3),
    "; iterations", min(dg$iterations), "to", max(dg$iterations), "\n")
cat("marginaleffects (richardson) against the analytic AMEs, on", nrow(gp), "checked fits: largest gap, estimates",
    format(max(gp$estimate_gap), digits = 3), "(judged at 1e-6), SEs", format(max(gp$se_gap), digits = 3),
    "(reported only;", sum(gp$se_gap > 1e-6), "fits above 1e-6)\n")
cat("\nReported only: 5% rejection rates over", nrow(ts), "replications (logit, unweighted)\n")
cat(sprintf("  Brant overall: package %.3f, script 23 %.3f;  Brant x1: package %.3f, script 23 %.3f;  Brant x2: package %.3f, script 23 %.3f\n",
            mean(ts$package_brant_p < 0.05), mean(ts$reference_brant_p < 0.05),
            mean(ts$package_brant_x1_p < 0.05), mean(ts$reference_brant_x1_p < 0.05),
            mean(ts$package_brant_x2_p < 0.05), mean(ts$reference_brant_x2_p < 0.05)))
cat(sprintf("  Brant statistic, package against script 23: largest relative difference %.2e\n",
            max(abs(ts$package_brant_chi2 - ts$reference_brant_chi2) / ts$reference_brant_chi2)))
cat(sprintf("  Wald test of x2's constraints, clustered SEs (reference): %.3f, chi-squared on %s df, G = %s clusters\n",
            mean(ts$reference_wald_x2_cluster_p < 0.05), paste(unique(ts$reference_wald_x2_cluster_df), collapse = ", "),
            paste(unique(vapply(seq_len(n_reps), function(r) length(unique(replicate_data(base_seed + r)$cluster_id)), 0L)),
                  collapse = ", ")))
cat("\nNominal coverage of the 95% intervals (package), by fit and quantity:\n")
print(aggregate(package ~ link + fit + quantity, data = summary, FUN = function(x) sprintf("%.3f to %.3f", min(x), max(x))))
stopifnot(max(gp$estimate_gap) <= 1e-6)
cat(if (all(same)) "PASS CONDITION: MET (package and reference indicators identical on every interval)\n"
    else "PASS CONDITION: NOT MET\n")
cat("Wrote the indicators, summary, fit diagnostics, tests and marginaleffects check to", out_dir, "\n")
validation_lib_check("Script 25")
