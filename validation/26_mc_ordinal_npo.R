# 26_mc_ordinal_npo.R
#
# Monte Carlo interval indicators for the generalized ordered model
# (ORDINAL_SPEC.md, Section 4, Monte Carlo), design B: x2's effect varies
# across thresholds, as in sim_ordinal_npo. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/26_mc_ordinal_npo.R
#
# 500 replications, seeds 26261027 + r (the spec's seed rule). Replication r
# draws the design (x1, x2, f1, cluster_id) with simulate(), copied line for
# line from script 25 (and so from 18_coverage_mc_binary.R), then, from the
# same random stream as script 25: the copula's U, the weights w and, for
# each link, y = 1 + sum_j 1(U > F(kappa_j - x'b_j)), with b_j = (x1 0.45,
# x2 -0.15, -0.30, -0.40, -0.55, Middle 0.40, High 0.95) (sim_ordinal_npo's
# design) and kappa solved for each link so that mean F(kappa_j - x'b_j) =
# 0.10, 0.30, 0.65, 0.90. For logit every row's cumulative probabilities
# increase in j (asserted), so P(y <= j | x) = F(kappa_j - x'b_j) exactly. The
# same coefficients on probit's narrower scale make a few rows with extreme
# x2 cross; they are counted (dgp_crossing_rows) and reported, and affect
# only the targets, not the pass condition.
# In each replication and for each link, ten fits of the true model, x2 in
# the Vary box (OIM, robust and clustered unweighted; robust and clustered
# with w), each giving 95% intervals for 31 quantities: x1, Middle, High,
# x2's four coefficients, the four thresholds, and the twenty AMEs (four
# terms on five categories):
#   package    ordreg_fit(vary = "x2") from this repository's R/ (pkgload)
#   reference  script 23's method, sharing no code with the package:
#              clm(nominal = ~ x2) with script 23's sandwich (vcov_theta())
#              and its analytic AMEs and their Jacobian (margins_psi());
#              marginaleffects is not used for the generalized model.
# Targets: the true coefficients and thresholds; for an AME, the sample AME
# at the true parameters given that replication's X (weighted by w in the
# weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, 155,000 in all (500 x 2 links x 5 fits
# x 31 quantities), and on the test of the constraints' statistic (LR under
# OIM without weights, Wald otherwise; 3 df) under the decision rule. Every
# fit that fails, is rejected, or has a negative predicted probability is
# counted, by implementation; a package failure where the reference
# succeeds is a fail. Reported only, not a pass condition: nominal coverage
# by SE type; the power of the constraint test (LR; clustered Wald against
# chi-squared; W / q against F(q, G - 1)); the Brant test's power, overall
# and for x2 (logit, unweighted, model-based; package and script 23).
#
# Design A size: the package's constraint test with x2 in the Vary box,
# fitted to script 25's design A data (proportional odds true; seeds
# 25261027 + r, script 25's replicate_data(), copied), for each link: LR
# (OIM, unweighted), and the clustered Wald test (unweighted) against
# chi-squared(3) and as W / 3 against F(3, G - 1). Reported only.
#
# Writes  validation/output/26_mc_ordinal_npo_indicators.csv  one row per
#           replication, link, fit and quantity
#         validation/output/26_mc_ordinal_npo_summary.csv     coverage rates
#         validation/output/26_mc_ordinal_npo_fits.csv        per fit and
#           implementation: status, iterations, negative-probability count
#         validation/output/26_mc_ordinal_npo_tests.csv       per fit: the
#           constraint test of both implementations; Brant (logit, OIM)
#         validation/output/26_mc_ordinal_npo_designA_size.csv per design A
#           replication and link: the package's LR, clustered Wald and F
# All with LF line endings, in the folder named by RAIDERMETRICS_REF_DIR
# instead when it is set (a rerun, which leaves the committed files
# untouched). RAIDERMETRICS_MC_REPS runs fewer replications, for timing
# only; the outputs then go to a temporary folder.
# Validation-only dependencies: those of script 23, whose functions it
# sources and whose library check it runs, and pkgload; every loaded
# namespace is checked at the end (validation/r_validation_lib.R).

n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
base_seed <- 26261027
seed_A <- 25261027
level <- 0.95
J <- 5
cum_shares <- c(0.10, 0.30, 0.65, 0.90)
b_par <- c(x1 = 0.45, Middle = 0.40, High = 0.95)
b_x2 <- c(-0.15, -0.30, -0.40, -0.55)
slopes_A <- c(x1 = 0.45, x2 = -0.33, Middle = 0.40, High = 0.95)
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"

ref <- new.env()
sys.source("validation/23_r_ordinal_reference.R", envir = ref)
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
cat("Versions:", paste(names(ref$versions), ref$versions, collapse = ", "), "\n")

# The seed rule (ORDINAL_SPEC.md, Section 4): design B's seeds overlap no
# other stream
seeds <- base_seed + seq_len(500)
stopifnot(min(seeds) > 25261027 + 500, max(seeds) < 27261027, max(seeds) < 28261027, max(seeds) < 29261027)

# The data-generating process of 00_simulate_data.R, copied line for line
# from script 25 (and 18_coverage_mc_binary.R)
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

cdf <- function(z, link) if (link == "logit") plogis(z) else pnorm(z)
pdf <- function(z, link) if (link == "logit") dlogis(z) else dnorm(z)

# Design B's data: the design, then U, the weights and the outcomes, from the
# same stream as script 25; xb_j = x1 0.45 + x2 b_x2[j] + Middle 0.40 + High 0.95
replicate_data_B <- function(seed) {
  d <- simulate(seed)
  n <- nrow(d)
  a <- rnorm(40)
  e <- rnorm(n)
  U <- pnorm(sqrt(0.3) * a[d$cluster_id] + sqrt(0.7) * e)
  v <- rnorm(n)
  d$w <- 1 / (0.1 + 0.8 * plogis(-d$x1 + 0.5 * v))
  base <- b_par[["x1"]] * d$x1 + b_par[["Middle"]] * (d$f1 == "Middle income") + b_par[["High"]] * (d$f1 == "High income")
  xb <- vapply(seq_len(J - 1), function(j) base + b_x2[j] * d$x2, numeric(n))
  kappa <- list()
  crossing <- c()
  for (link in c("logit", "probit")) {
    kappa[[link]] <- vapply(seq_len(J - 1), function(j)
      uniroot(function(k) mean(cdf(k - xb[, j], link)) - cum_shares[j], c(-20, 20), tol = 1e-12)$root, 0)
    Fc <- vapply(seq_len(J - 1), function(j) cdf(kappa[[link]][j] - xb[, j], link), numeric(n))
    # Rows whose cumulative probabilities do not increase in j: for them the
    # outcome does not follow the model exactly. None for logit (the design
    # of sim_ordinal_npo, asserted); with the same coefficients on probit's
    # narrower scale, a few rows with extreme x2 cross. They are counted and
    # reported; they move only the targets (nominal coverage), not the pass
    # condition, which compares the two implementations' intervals.
    crossing[[link]] <- sum(apply(Fc[, -1, drop = FALSE] <= Fc[, -(J - 1), drop = FALSE], 1, any))
    if (link == "logit") stopifnot(crossing[[link]] == 0)
    d[[paste0("y_", link)]] <- 1 + rowSums(U > Fc)
  }
  attr(d, "kappa") <- kappa
  attr(d, "xb") <- xb
  attr(d, "crossing") <- crossing
  d
}

# Design A's data, script 25's replicate_data(), copied line for line
replicate_data_A <- function(seed) {
  d <- simulate(seed)
  n <- nrow(d)
  a <- rnorm(40)
  e <- rnorm(n)
  U <- pnorm(sqrt(0.3) * a[d$cluster_id] + sqrt(0.7) * e)
  v <- rnorm(n)
  d$w <- 1 / (0.1 + 0.8 * plogis(-d$x1 + 0.5 * v))
  xb <- slopes_A[["x1"]] * d$x1 + slopes_A[["x2"]] * d$x2 + slopes_A[["Middle"]] * (d$f1 == "Middle income") +
    slopes_A[["High"]] * (d$f1 == "High income")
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
# covariate v on category m, -b_vm f(lambda_m) + b_v,m-1 f(lambda_{m-1}); for a
# level, the discrete change of P_m from the reference level
true_ames_B <- function(d, link, wv) {
  kap <- attr(d, "kappa")[[link]]
  xb <- attr(d, "xb")
  W <- sum(wv)
  n <- nrow(d)
  lev <- (d$f1 == "Middle income") * b_par[["Middle"]] + (d$f1 == "High income") * b_par[["High"]]
  lam <- function(shift) cbind(-Inf, vapply(seq_len(J - 1), function(j) kap[j] - (xb[, j] - lev + shift), numeric(n)), Inf)
  L <- lam(lev)
  f0 <- function(t) ifelse(is.finite(t), pdf(t, link), 0)
  bmat <- list(x1 = rep(b_par[["x1"]], J - 1), x2 = b_x2)
  out <- c()
  for (term in c("x1", "x2", "Middle", "High")) for (m in seq_len(J)) {
    out[paste0(term, ":out", m)] <- if (term %in% c("x1", "x2")) {
      bu <- if (m <= J - 1) bmat[[term]][m] else 0
      bl <- if (m >= 2) bmat[[term]][m - 1] else 0
      sum(wv * (-bu * f0(L[, m + 1]) + bl * f0(L[, m]))) / W
    } else {
      Ll <- lam(b_par[[term]])
      L0 <- lam(0)
      Pm <- function(LL) cdf(LL[, m + 1], link) - cdf(LL[, m], link)
      sum(wv * (Pm(Ll) - Pm(L0))) / W
    }
  }
  out
}

qnames <- c("x1", "Middle", "High", paste0("x2@", 1:4), paste0("kappa", 1:4),
            as.vector(outer(c("x1", "x2", "Middle", "High"), seq_len(J), function(t, m) paste0(t, ":out", m))))
term_keys <- c(x1 = "cov:x1", x2 = "cov:x2", Middle = "fac:2:f1:Middle income", High = "fac:2:f1:High income")
z_crit <- qnorm(1 - (1 - level) / 2)

# Package: intervals, the constraint test, Brant and the negative count;
# rejected or failed fits are returned as such
package_fit <- function(d, link, se, weighted) {
  fit <- tryCatch(
    ordreg_fit(d, paste0("y_", link), "x1", "f1", vary = "x2", link = link, seType = se,
               cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w", ciWidth = 100 * level),
    raidermetrics_reject = function(e) e, error = function(e) e)
  if (inherits(fit, "error")) {
    return(list(status = if (inherits(fit, "raidermetrics_reject")) paste("rejected", fit$code) else paste("error", conditionMessage(fit))))
  }
  cf <- fit$coefs
  pick <- function(k) cf[match(k, cf$key), c("lower", "upper")]
  ci <- rbind(pick(term_keys[["x1"]]), pick(term_keys[["Middle"]]), pick(term_keys[["High"]]),
              pick(paste0(term_keys[["x2"]], "|thr:", 1:4)),
              fit$thresholds[, c("lower", "upper")])
  ak <- as.vector(outer(term_keys, seq_len(J), function(k, m) paste0("out:", m, ":", k)))
  ci <- rbind(as.matrix(ci), as.matrix(fit$ame[match(ak, fit$ame$key), c("lower", "upper")]))
  list(status = "ok", ci = unname(as.matrix(ci)), ct = fit$fit$constraint_test, n_negative = fit$fit$n_negative,
       iterations = fit$fit$iterations, brant = fit$brant)
}

# Reference: script 23's method for the partial model
ref_data <- function(d, link) {
  y <- as.integer(d[[paste0("y_", link)]])
  data.frame(y = y, yf = factor(y), x1 = d$x1, x2 = d$x2, f1 = d$f1, cluster_id = d$cluster_id, w = d$w)
}
reference_fit <- function(dd, link, se, weighted, ll_po) {
  wv <- if (weighted) dd$w else rep(1, nrow(dd))
  fit <- tryCatch(ref$fit_clm(dd, "npl", link, weighted), error = function(e) e)
  if (inherits(fit, "error")) return(list(status = paste("error", conditionMessage(fit))))
  if (fit$convergence$code != 0) return(list(status = paste("clm convergence", fit$convergence$code)))
  A <- ref$psi_map(fit, J)
  psi <- drop(A %*% coef(fit))
  ls <- ref$loglik_scores(psi, dd, link, wv)
  if (max(abs(colSums(ls$S %*% A))) >= 1e-9) return(list(status = "gradient not below 1e-9"))
  Vt <- ref$vcov_theta(fit, A, dd, link, se, wv)
  Vp <- A %*% Vt %*% t(A)
  k <- length(ref$xcols)
  ib <- function(j, v) (j - 1) * (k + 1) + match(v, ref$xcols)
  ik <- function(j) (j - 1) * (k + 1) + k + 1
  idx <- c(ib(1, "x1"), ib(1, "2.f1"), ib(1, "3.f1"), vapply(1:4, function(j) ib(j, "x2"), 0), vapply(1:4, ik, 0))
  est <- psi[idx]
  s <- sqrt(diag(Vp))[idx]
  an <- ref$margins_psi(psi, dd, link, wv, J, at = "average")
  Ga <- an$G %*% A
  ase <- sqrt(diag(Ga %*% Vt %*% t(Ga)))
  names(ase) <- names(an$value) <- an$term
  canon <- c(x1 = "x1", x2 = "x2", Middle = "2.f1", High = "3.f1")
  wanted <- as.vector(outer(canon, seq_len(J), function(t, m) paste0(t, ":out", m)))
  ae <- an$value[wanted]
  as <- ase[wanted]
  ci <- rbind(cbind(est - z_crit * s, est + z_crit * s), cbind(ae - z_crit * as, ae + z_crit * as))
  # The constraint test: LR under OIM without weights, Wald otherwise
  R <- t(vapply(2:(J - 1), function(j) { r <- numeric(length(psi)); r[ib(1, "x2")] <- 1; r[ib(j, "x2")] <- -1; r }, numeric(length(psi))))
  ct <- if (se == "oim" && !weighted) {
    list(type = "LR", chi2 = 2 * (as.numeric(fit$logLik) - ll_po), df = nrow(R))
  } else {
    W <- drop(t(R %*% psi) %*% solve(R %*% Vp %*% t(R), R %*% psi))
    list(type = "Wald", chi2 = W, df = nrow(R))
  }
  pp <- ref$psi_parts(psi, J)
  L <- ref$lambda(pp, ref$design(dd))
  Fm <- cbind(0, cdf(L, link), 1)
  n_neg <- sum(apply(Fm[, -1] - Fm[, -ncol(Fm)] < 0, 1, any))
  list(status = "ok", ci = unname(ci), ct = ct, n_negative = n_neg, iterations = fit$niter[1])
}

# The decision rule (CONVENTIONS.md, Section 7)
rule_ok <- function(a, r) {
  if (is.na(a) || is.na(r)) return(FALSE)
  if (abs(r) >= 1e-6) abs(a - r) / abs(r) <= 1e-6 else abs(a - r) <= 1e-8
}

fits <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
             pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))
rows <- vector("list", n_reps)
fstat <- vector("list", n_reps)
tests <- vector("list", n_reps)
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- replicate_data_B(base_seed + r)
  per <- list()
  fs <- list()
  ts <- list()
  for (link in c("logit", "probit")) {
    dd <- ref_data(d, link)
    po <- tryCatch(ref$fit_clm(dd, "po", link, FALSE), error = function(e) NULL)
    ll_po <- if (is.null(po) || po$convergence$code != 0) NA_real_ else as.numeric(po$logLik)
    for (fname in names(fits)) {
      se <- fits[[fname]][1]
      weighted <- as.logical(fits[[fname]][2])
      wv <- if (weighted) d$w else rep(1, nrow(d))
      truth <- c(b_par[["x1"]], b_par[["Middle"]], b_par[["High"]], b_x2, attr(d, "kappa")[[link]],
                 true_ames_B(d, link, wv)[qnames[12:31]])
      p <- package_fit(d, link, se, weighted)
      q <- reference_fit(dd, link, se, weighted, ll_po)
      pok <- p$status == "ok"
      qok <- q$status == "ok"
      pl <- if (pok) p$ci[, 1] else rep(NA_real_, 31)
      pu <- if (pok) p$ci[, 2] else rep(NA_real_, 31)
      ql <- if (qok) q$ci[, 1] else rep(NA_real_, 31)
      qu <- if (qok) q$ci[, 2] else rep(NA_real_, 31)
      per[[length(per) + 1]] <- data.frame(
        replication = r, seed = base_seed + r, link = link, fit = fname,
        quantity = rep(c("coefficient", "threshold", "ame"), c(7, 4, 20)), term = qnames, true_value = unname(truth),
        package_lower = pl, package_upper = pu, reference_lower = ql, reference_upper = qu,
        package_covers = pl <= truth & truth <= pu, reference_covers = ql <= truth & truth <= qu)
      fs[[length(fs) + 1]] <- data.frame(
        replication = r, link = link, fit = fname, dgp_crossing_rows = attr(d, "crossing")[[link]],
        package_status = p$status, reference_status = q$status,
        package_iterations = if (pok) p$iterations else NA, reference_iterations = if (qok) q$iterations else NA,
        package_negative = if (pok) p$n_negative else NA, reference_negative = if (qok) q$n_negative else NA)
      pct <- if (pok) p$ct else list(type = NA, chi2 = NA, df = NA, f = NULL)
      qct <- if (qok) q$ct else list(type = NA, chi2 = NA, df = NA)
      bt_p <- bt_r <- NULL
      if (link == "logit" && fname == "oim") {
        bt_r <- tryCatch(ref$brant_test(dd), error = function(e) NULL)
        bt_p <- if (pok) p$brant else NULL
      }
      ts[[length(ts) + 1]] <- data.frame(
        replication = r, link = link, fit = fname,
        package_type = pct$type, package_chi2 = pct$chi2, package_df = pct$df,
        package_p = if (pok) pct$p else NA,
        package_f = if (!is.null(pct$f)) pct$f$stat else NA, package_f_p = if (!is.null(pct$f)) pct$f$p else NA,
        reference_type = qct$type, reference_chi2 = qct$chi2, reference_df = qct$df,
        statistic_agrees = pok && qok && identical(pct$type, qct$type) && pct$df == qct$df && rule_ok(pct$chi2, qct$chi2),
        package_brant_p = if (!is.null(bt_p$table)) bt_p$table$p[1] else NA,
        package_brant_x2_p = if (!is.null(bt_p$table)) bt_p$table$p[bt_p$table$term == "cov:x2"] else NA,
        reference_brant_p = if (!is.null(bt_r)) bt_r$p[1] else NA,
        reference_brant_x2_p = if (!is.null(bt_r)) bt_r$p[bt_r$term == "x2"] else NA)
    }
  }
  rows[[r]] <- do.call(rbind, per)
  fstat[[r]] <- do.call(rbind, fs)
  tests[[r]] <- do.call(rbind, ts)
  if (r %% 25 == 0) cat(sprintf("replication %d of %d, %.1f minutes\n", r, n_reps,
                                as.numeric(difftime(Sys.time(), started, units = "mins"))))
}
ind <- do.call(rbind, rows)
rownames(ind) <- NULL
fsall <- do.call(rbind, fstat)
tsall <- do.call(rbind, tests)

# Design A size: the package's constraint test on script 25's data
sizeA <- list()
for (r in seq_len(n_reps)) {
  d <- replicate_data_A(seed_A + r)
  for (link in c("logit", "probit")) {
    lr <- tryCatch(ordreg_fit(d, paste0("y_", link), "x1", "f1", vary = "x2", link = link)$fit$constraint_test,
                   error = function(e) NULL)
    cw <- tryCatch(ordreg_fit(d, paste0("y_", link), "x1", "f1", vary = "x2", link = link, seType = "cluster",
                              cluster = "cluster_id")$fit$constraint_test, error = function(e) NULL)
    sizeA[[length(sizeA) + 1]] <- data.frame(
      replication = r, seed = seed_A + r, link = link,
      lr_chi2 = if (is.null(lr)) NA else lr$chi2, lr_p = if (is.null(lr)) NA else lr$p,
      wald_chi2 = if (is.null(cw)) NA else cw$chi2, wald_p = if (is.null(cw)) NA else cw$p,
      f_stat = if (is.null(cw)) NA else cw$f$stat, f_df2 = if (is.null(cw)) NA else cw$f$df2,
      f_p = if (is.null(cw)) NA else cw$f$p)
  }
}
sizeA <- do.call(rbind, sizeA)
cat("elapsed:", format(round(difftime(Sys.time(), started, units = "mins"), 1)), "\n\n")

write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
summary <- aggregate(cbind(package = package_covers, reference = reference_covers) ~ link + fit + quantity + term,
                     data = ind, FUN = mean)
fmt <- function(x) { for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- sprintf("%.17g", x[[v]]); x }
write_csv_lf(fmt(ind), file.path(out_dir, "26_mc_ordinal_npo_indicators.csv"))
write_csv_lf(fmt(summary), file.path(out_dir, "26_mc_ordinal_npo_summary.csv"))
write_csv_lf(fmt(fsall), file.path(out_dir, "26_mc_ordinal_npo_fits.csv"))
write_csv_lf(fmt(tsall), file.path(out_dir, "26_mc_ordinal_npo_tests.csv"))
write_csv_lf(fmt(sizeA), file.path(out_dir, "26_mc_ordinal_npo_designA_size.csv"))

# The pass condition and the reports
same <- !is.na(ind$package_covers) & !is.na(ind$reference_covers) & ind$package_covers == ind$reference_covers
bound <- max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)), na.rm = TRUE)
pfail <- fsall$package_status != "ok"
rfail <- fsall$reference_status != "ok"
cat("Indicators compared:", nrow(ind), " identical:", sum(same), "\n")
cat("Largest |package - reference| interval bound difference:", format(bound, digits = 3), "\n")
cat("Fits:", nrow(fsall), "| package failed or rejected:", sum(pfail), "| reference failed:", sum(rfail),
    "| package failed where the reference succeeded:", sum(pfail & !rfail), "\n")
cat("Fits with a negative predicted probability: package", sum(fsall$package_negative > 0, na.rm = TRUE),
    "| reference", sum(fsall$reference_negative > 0, na.rm = TRUE), "| replications with any:",
    length(unique(fsall$replication[(fsall$package_negative > 0 | fsall$reference_negative > 0) %in% TRUE])), "\n")
cat("Constraint-test statistics agreeing under the decision rule:", sum(tsall$statistic_agrees), "of", nrow(tsall), "\n")
cr <- fsall[fsall$fit == "oim", ]
cat("Data-generating rows whose cumulative curves cross (probit only; reported):", sum(cr$dgp_crossing_rows),
    "rows in", sum(cr$dgp_crossing_rows > 0), "of", nrow(cr), "replication-links\n")
if (any(pfail | rfail)) print(table(package = fsall$package_status, reference = fsall$reference_status))
cat("\nReported only: power at 5% over", n_reps, "replications (G = 40, 3 df)\n")
pw <- aggregate(cbind(chi2 = package_p < 0.05, F = package_f_p < 0.05) ~ link + fit + package_type, tsall,
                function(x) mean(x), na.action = na.pass)
print(pw)
bt <- tsall[tsall$link == "logit" & tsall$fit == "oim", ]
cat(sprintf("  Brant (logit, OIM): overall package %.3f, script 23 %.3f; x2 package %.3f, script 23 %.3f\n",
            mean(bt$package_brant_p < 0.05), mean(bt$reference_brant_p < 0.05),
            mean(bt$package_brant_x2_p < 0.05), mean(bt$reference_brant_x2_p < 0.05)))
cat("\nDesign A size of the package's constraint test (x2 in the Vary box, proportional odds true):\n")
print(aggregate(cbind(LR = lr_p < 0.05, Wald_chi2 = wald_p < 0.05, Wald_F = f_p < 0.05) ~ link, sizeA, mean))
cat("  F's denominator df:", paste(unique(sizeA$f_df2), collapse = ", "), "\n")
cat("\nNominal coverage of the 95% intervals (package), by fit and quantity:\n")
print(aggregate(package ~ link + fit + quantity, data = summary, FUN = function(x) sprintf("%.3f to %.3f", min(x), max(x))))
pass <- all(same) && nrow(ind) == 155000 * n_reps / 500 && !any(pfail) && !any(rfail) && all(tsall$statistic_agrees)
cat(if (pass) "PASS CONDITION: MET (every interval indicator and constraint-test statistic agrees; no fit failed)\n"
    else "PASS CONDITION: NOT MET\n")
cat("Wrote the indicators, summary, fits, tests and design A size to", out_dir, "\n")
validation_lib_check("Script 26")
