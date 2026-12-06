# 94_mc_diag_size_power.R
#
# The size and power Monte Carlo of 1.2.0's diagnostic tests
# (DIAGNOSTICS_SPEC.md, Section 11.4), run in parallel by
# validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in parallel"). Run from
# the repository root, pinned to the performance cores at high priority,
# with CLAUDE.md's Rterm command and '--file=validation/94_mc_diag_size_power.R'.
# Unpinned, the same script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/94_mc_diag_size_power.R
#
# Fourteen designs, 500 replications each, every test under its null and one
# alternative. The data follow script 87a's generators (Section 11.1), the
# null without 87a's departure; every alternative "a square omitted" adds
# 0.4 x1^2 to the index, the coefficient of 87a's binary design. x1, x2 ~
# N(0, 1); f1 in 1:3 with probabilities 0.3, 0.4, 0.3; fx = 0.4 [f1 = 2] +
# 0.9 [f1 = 3]; z ~ N(0, 1); c3 = (chi2_3 - 3) / sqrt(6).
#   k  1 lin_null  n = 300: y = 1 + 0.5 x1 - 0.3 x2 + fx + z.
#                  Breusch-Pagan (fitted values; predictors), White, RESET,
#                  skewness-kurtosis, Shapiro-Wilk: their size
#   k  2 lin_het   the same with the error (1 + 0.8 |x1|) z (87a's
#                  heteroskedasticity): Breusch-Pagan, White
#   k  3 lin_sq    the same with 0.4 x1^2 added, the model linear: RESET
#   k  4 lin_chi2  the error c3: skewness-kurtosis, Shapiro-Wilk
#   k  5 tob_null  n = 1,000: 2 + 1.5 x1 - x2 + 1.2 fx + 3 z, censored at 0
#                  and 10: the heteroskedasticity test (LR, model-based;
#                  Wald, robust), the CM test (B = 199, seed 12345), the
#                  link test
#   k  6 tob_het   the error 3 exp(0.35 x1) z (87a's yhet): LR, Wald
#   k  7 tob_skew  the error 3 c3 (87a's yskew): the CM test
#   k  8 tob_sq    0.4 x1^2 added to the index: the link test
#   k  9 bin_null  n = 1,500: Pr(y = 1) = logistic(-0.5 + 0.8 x1 - 0.5 x2 +
#                  0.5 fx), a logit: Hosmer-Lemeshow (10 groups), the link
#                  test, the ROC area interval's coverage of the population
#                  area (computed once, below)
#   k 10 bin_alt   87a's binary: Pr(y = 1) = Phi(-0.5 + 0.8 x1 + 0.4 x1^2 -
#                  0.5 x2 + 0.5 fx), fitted as a logit without the square:
#                  Hosmer-Lemeshow, the link test
#   k 11 poi_null  n = 1,000: y ~ Poisson(exp(0.5 + 0.5 x1 - 0.3 x2 + fx)):
#                  the link test (model-based SEs)
#   k 12 poi_sq    0.4 x1^2 added to the index: the link test
#   k 13 pan_null  87a's panel without its AR(1): 120 households, 2019 to
#                  2024, 20 households missing 2021; savings = 5 + 0.1
#                  income - 3 debt + 2 a + 2 e, e ~ N(0, 1) iid: Wooldridge's
#                  test (fixed effects, clustered)
#   k 14 pan_ar1   87a's panel: e AR(1), rho 0.5: Wooldridge's test
# Seeds: replication r of design k uses set.seed(94000000 + 1000 (k - 1) +
# r), set by mc_run(). The population ROC area of design 9 uses
# set.seed(94999999) once, on 2,000,000 draws of the covariates.
# Indicators: each test's rejection at 5% (p < 0.05), and the ROC area
# interval's coverage, from two implementations sharing no code:
#   package    the module's estimators and diagnostics (R/, pkgload)
#   reference  the R references of pipelines 87b, 88b, 88e, 89b and 90b,
#              their function definitions read from those scripts (nothing
#              else in them runs), and glm() for the link tests
# Pass condition (CONVENTIONS.md, Section 7; Section 11.4): the package and
# the reference agree on every indicator, and the indicator file is
# byte-identical whatever the number of workers. Reported: every rejection
# rate against the binomial band for 500 replications at 5%, [0.018, 0.082]
# (+/- 3.29 SE), and the ROC interval's coverage. The size rule (Section
# 11.4, the owner at Stop 1): a new test whose size falls outside the band
# stops the phase; the script reports it, the phase stops.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   94_mc_diag_size_power_indicators.csv  one row per design, replication
#                                         and test: both p-values (AUC: both
#                                         intervals) and both indicators
#   94_mc_diag_size_power_summary.csv     one row per design and test: the
#                                         rates, the band, agreement
# RAIDERMETRICS_MC_REPS runs fewer replications (the outputs then go to a
# temporary folder unless RAIDERMETRICS_94_OUT names one, for the
# worker-count check); RAIDERMETRICS_MC_WORKERS sets the number of workers
# (8 by default); the outputs do not depend on it.
# Validation-only dependencies: pkgload and numDeriv, from the R validation
# library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 94", c("pkgload", "numDeriv"))
source("validation/mc_parallel.R")
source("validation/limreg_r_lib.R")
# The reference functions, read from the scripts that define them (only
# these assignments are evaluated)
ref_defs <- function(file, names) {
  ex <- parse(file, keep.source = FALSE)
  got <- character(0)
  for (e in ex) {
    if (is.call(e) && identical(e[[1]], as.name("<-")) && is.name(e[[2]]) && as.character(e[[2]]) %in% names) {
      eval(e, globalenv())
      got <- c(got, as.character(e[[2]]))
    }
  }
  stopifnot(setequal(got, names))
}
ref_load <- function() {
  ref_defs("validation/87b_r_ols_diag.R", c("ols", "nr2", "sk_test", "sw_test"))
  ref_defs("validation/88b_r_limreg_diag.R", c("rows_terms", "mk", "fit", "vcov_of", "start_of"))
  ref_defs("validation/88e_r_cm_boot.R", c("moments", "cm_of"))
  ref_defs("validation/89b_r_binreg_diag.R", c("delong", "hl"))
  ref_defs("validation/90b_r_panel_serial.R", "wooldridge")
  # 87b's ols() renamed, so it does not mask the package's ols()
  assign("ref_ols", get("ols", envir = globalenv()), envir = globalenv())
  rm("ols", envir = globalenv())
}
ref_load()
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 94", c("pkgload", "numDeriv"))
  source("validation/limreg_r_lib.R")
  ref_load()
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- Sys.getenv("RAIDERMETRICS_94_OUT")
if (!nzchar(outdir)) outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
t_start <- Sys.time()

designs <- data.frame(
  k = 1:14,
  design = c("lin_null", "lin_het", "lin_sq", "lin_chi2", "tob_null", "tob_het", "tob_skew", "tob_sq", "bin_null", "bin_alt",
             "poi_null", "poi_sq", "pan_null", "pan_ar1"),
  hyp = c("null", "alt", "alt", "alt", "null", "alt", "alt", "alt", "null", "alt", "null", "alt", "null", "alt"),
  stringsAsFactors = FALSE)
tests_of <- list(lin_null = c("bp_fitted", "bp_rhs", "white", "reset", "sk", "sw"), lin_het = c("bp_fitted", "bp_rhs", "white"),
                 lin_sq = "reset", lin_chi2 = c("sk", "sw"), tob_null = c("het_lr", "het_wald", "cm", "link_tobit"),
                 tob_het = c("het_lr", "het_wald"), tob_skew = "cm", tob_sq = "link_tobit", bin_null = c("hl", "link_binary", "auc"),
                 bin_alt = c("hl", "link_binary"), poi_null = "link_poisson", poi_sq = "link_poisson", pan_null = "serial",
                 pan_ar1 = "serial")
f1_lab <- c("Low", "Mid", "High")
fx <- function(f1) 0.4 * (f1 == 2) + 0.9 * (f1 == 3)
c3 <- function(n) (rchisq(n, 3) - 3) / sqrt(6)
c2 <- c("x1", "x2")

# ---- the data ----------------------------------------------------------------

cs_base <- function(n) {
  x1 <- rnorm(n); x2 <- rnorm(n)
  f1 <- sample(1:3, n, replace = TRUE, prob = c(0.3, 0.4, 0.3))
  data.frame(x1 = x1, x2 = x2, f1 = f1)
}
draw <- function(des) {
  if (startsWith(des, "lin")) {
    d <- cs_base(300)
    e <- switch(des, lin_het = (1 + 0.8 * abs(d$x1)) * rnorm(300), lin_chi2 = c3(300), rnorm(300))
    d$y <- 1 + 0.5 * d$x1 - 0.3 * d$x2 + fx(d$f1) + (if (des == "lin_sq") 0.4 * d$x1^2 else 0) + e
  } else if (startsWith(des, "tob")) {
    d <- cs_base(1000)
    m <- 2 + 1.5 * d$x1 - d$x2 + 1.2 * fx(d$f1) + (if (des == "tob_sq") 0.4 * d$x1^2 else 0)
    e <- switch(des, tob_het = 3 * exp(0.35 * d$x1) * rnorm(1000), tob_skew = 3 * c3(1000), 3 * rnorm(1000))
    d$y <- pmin(pmax(m + e, 0), 10)
  } else if (startsWith(des, "bin")) {
    d <- cs_base(1500)
    p <- if (des == "bin_alt") pnorm(-0.5 + 0.8 * d$x1 + 0.4 * d$x1^2 - 0.5 * d$x2 + 0.5 * fx(d$f1)) else
      plogis(-0.5 + 0.8 * d$x1 - 0.5 * d$x2 + 0.5 * fx(d$f1))
    d$y <- as.integer(runif(1500) < p)
  } else if (startsWith(des, "poi")) {
    d <- cs_base(1000)
    d$y <- rpois(1000, exp(0.5 + 0.5 * d$x1 - 0.3 * d$x2 + fx(d$f1) + (if (des == "poi_sq") 0.4 * d$x1^2 else 0)))
  } else {
    N <- 120; Tt <- 6
    a <- rnorm(N)
    hh <- rep(seq_len(N), each = Tt); yr <- rep(2019:2024, N)
    inc <- 40 + 10 * a[hh] + rnorm(N * Tt, sd = 8)
    debt <- pmax(0.05, 0.4 + 0.1 * rnorm(N * Tt))
    e <- numeric(N * Tt)
    for (i in seq_len(N)) {
      r <- which(hh == i)
      u <- rnorm(Tt)
      if (des == "pan_ar1") {
        e[r[1]] <- u[1] / sqrt(1 - 0.25)
        for (t in 2:Tt) e[r[t]] <- 0.5 * e[r[t - 1]] + u[t]
      } else e[r] <- u
    }
    d <- data.frame(household = hh, year = yr, savings_pct = 5 + 0.1 * inc - 3 * debt + 2 * a[hh] + 2 * e, income_k = inc,
                    debt_ratio = debt)
    return(d[!(d$household %in% 1:20 & d$year == 2021), ])
  }
  d$f1 <- factor(f1_lab[d$f1], levels = f1_lab)
  d
}
design_X <- function(d) cbind(`_cons` = 1, x1 = d$x1, x2 = d$x2, f1_2 = as.numeric(d$f1 == "Mid"), f1_3 = as.numeric(d$f1 == "High"))

# ---- the package ---------------------------------------------------------------

pk <- function(nm) get(nm, envir = asNamespace("raidermetrics"))
link_p <- function(l) l$rows$p[l$rows$term == "_hatsq"]
pkg_tests <- function(des, d) {
  if (startsWith(des, "lin")) {
    f <- ols_fit(d, "y", c2, "f1", seType = "classical")
    dd <- pk("ols_diag_design")(f, d, "y", c2, "f1", seType = "classical")
    nm <- pk("ols_diag_normality")(dd)
    return(c(bp_fitted = pk("ols_diag_bp")(dd, "fitted")$p, bp_rhs = pk("ols_diag_bp")(dd, "rhs")$p, white = pk("ols_diag_white")(dd)$p,
             reset = pk("ols_diag_reset")(dd)$p, sk = nm$sk$p, sw = nm$sw$p))
  }
  if (startsWith(des, "tob")) {
    f <- limreg_fit(d, "y", c2, "f1", model = "tobit", lower = 0, upper = 10, marginStats = character(0))
    dd <- pk("limreg_diag_design")(f, d, "y", c2, "f1", model = "tobit", lower = 0, upper = 10)
    fr <- limreg_fit(d, "y", c2, "f1", model = "tobit", lower = 0, upper = 10, seType = "robust", marginStats = character(0))
    dr <- pk("limreg_diag_design")(fr, d, "y", c2, "f1", model = "tobit", lower = 0, upper = 10, seType = "robust")
    out <- c(het_lr = pk("limreg_diag_het")(dd)$p, het_wald = pk("limreg_diag_het")(dr)$p)
    if (des %in% c("tob_null", "tob_skew")) out <- c(out, cm = pk("limreg_diag_cm")(dd, 199L, 12345L)$p)
    if (des %in% c("tob_null", "tob_sq")) out <- c(out, link_tobit = link_p(pk("limreg_diag_link")(dd)))
    return(out)
  }
  if (startsWith(des, "bin")) {
    f <- binreg_fit(d, "y", c2, "f1", eventLevel = "1")
    dd <- pk("binreg_diag_design")(f, d, "y", c2, "f1", eventLevel = "1")
    roc <- pk("binreg_diag_roc")(dd)
    return(c(hl = pk("binreg_diag_hl")(dd, 10L)$p, link_binary = link_p(pk("binreg_diag_link")(dd)), auc_lower = roc$lower,
             auc_upper = roc$upper))
  }
  if (startsWith(des, "poi")) {
    f <- countreg_fit(d, "y", c2, "f1", model = "poisson", seType = "oim")
    dd <- pk("countreg_diag_design")(f, d, "y", c2, "f1", model = "poisson", seType = "oim")
    return(c(link_poisson = link_p(pk("countreg_diag_link")(dd))))
  }
  f <- panelreg_fit(d, "savings_pct", "household", "year", c("income_k", "debt_ratio"), estimator = "fe")
  dd <- pk("panelreg_diag_design")(f, d, "savings_pct", "household", "year", c("income_k", "debt_ratio"), estimator = "fe")
  c(serial = pk("panelreg_diag_serial")(dd)$p)
}

# ---- the reference ---------------------------------------------------------------

glm_tight <- function(...) stats::glm(..., control = stats::glm.control(epsilon = 1e-14, maxit = 100))
glm_link_p <- function(y, eta, family) {
  g <- glm_tight(y ~ eta + I(eta^2), family = family)
  stats::coef(summary(g))[3, 4]
}
tob_bounds <- function(y) list(lo = ifelse(y <= 0, NA, y), hi = ifelse(y >= 10, NA, y))
ref_tests <- function(des, d) {
  if (startsWith(des, "lin")) {
    X <- design_X(d)
    fo <- ref_ols(X, d$y)
    e2 <- fo$e^2
    Xc <- X[, -1]
    P <- NULL
    for (i in seq_len(ncol(Xc))) for (j in seq_len(i)) P <- cbind(P, Xc[, i] * Xc[, j])
    pc <- function(r) pchisq(r[["stat"]], r[["df"]], lower.tail = FALSE)
    z <- (fo$yh - mean(fo$yh)) / sd(fo$yh)
    Xa <- cbind(X, z^2, z^3, z^4)
    fu <- ref_ols(Xa, d$y)
    n <- nrow(Xa); k <- ncol(Xa)
    Fst <- ((sum(fo$e^2) - sum(fu$e^2)) / 3) / (sum(fu$e^2) / (n - k))
    return(c(bp_fitted = pc(nr2(e2, fo$yh)), bp_rhs = pc(nr2(e2, Xc)), white = pc(nr2(e2, cbind(Xc, P))),
             reset = pf(Fst, 3, n - k, lower.tail = FALSE), sk = sk_test(fo$e, TRUE)[["p"]], sw = sw_test(fo$e)[["p"]]))
  }
  if (startsWith(des, "tob")) {
    X <- design_X(d)
    b <- tob_bounds(d$y)
    Z <- X[, -1]
    q <- ncol(Z)
    m0 <- mk(X, NULL, b$lo, b$hi, rep(1, nrow(d))); f0 <- fit(m0, start_of(X, b$lo, b$hi, 0))
    m1 <- mk(X, Z, b$lo, b$hi, rep(1, nrow(d))); f1 <- fit(m1, c(f0$th, rep(0, q)))
    gi <- (ncol(X) + 2):(ncol(X) + 1 + q)
    V <- vcov_of(m1, f1, "robust")
    W <- drop(t(f1$th[gi]) %*% solve(V[gi, gi]) %*% f1$th[gi])
    out <- c(het_lr = pchisq(2 * (f1$ll - f0$ll), q, lower.tail = FALSE), het_wald = pchisq(W, q, lower.tail = FALSE))
    if (des %in% c("tob_null", "tob_skew")) {
      rows0 <- lim_rows(d$y, "tobit", 0, 10)
      g0 <- lim_fit(X, rows0)
      cm0 <- cm_of(g0, X, rows0)
      k <- ncol(X); xb <- drop(X %*% g0$th[1:k]); sg <- exp(g0$th[[k + 1]])
      kind <- RNGkind(); old <- .Random.seed
      set.seed(12345, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
      cms <- rep(NA_real_, 199)
      for (r in 1:199) {
        ys <- xb + sg * rnorm(length(xb))
        rows <- lim_rows(ys, "tobit", 0, 10)
        fr <- tryCatch(lim_fit(X, rows, start = g0$th), error = function(e) NULL)
        if (!is.null(fr) && fr$converged) cms[r] <- cm_of(fr, X, rows)
      }
      suppressWarnings(RNGkind(kind[1], kind[2], kind[3])); assign(".Random.seed", old, envir = globalenv())
      ok <- sum(!is.na(cms))
      out <- c(out, cm = if (199 - ok > 0.05 * 199) NA_real_ else (1 + sum(cms >= cm0, na.rm = TRUE)) / (ok + 1))
    }
    if (des %in% c("tob_null", "tob_sq")) {
      eta <- drop(X %*% f0$th[seq_len(ncol(X))])
      X2 <- cbind(1, eta, eta^2)
      fl <- fit(mk(X2, NULL, b$lo, b$hi, rep(1, nrow(d))), start_of(X2, b$lo, b$hi, 0))
      zst <- fl$th[3] / sqrt(solve(-fl$H)[3, 3])
      out <- c(out, link_tobit = 2 * pnorm(-abs(zst)))
    }
    return(out)
  }
  if (startsWith(des, "bin")) {
    g <- glm_tight(y ~ x1 + x2 + f1, family = binomial("logit"), data = d)
    p <- stats::fitted(g)
    dl <- delong(d$y, p)
    return(c(hl = hl(d$y, p, 10)$p, link_binary = glm_link_p(d$y, stats::predict(g, type = "link"), binomial("logit")),
             auc_lower = dl[["lb"]], auc_upper = dl[["ub"]]))
  }
  if (startsWith(des, "poi")) {
    g <- glm_tight(y ~ x1 + x2 + f1, family = poisson(), data = d)
    return(c(link_poisson = glm_link_p(d$y, stats::predict(g, type = "link"), poisson())))
  }
  c(serial = wooldridge(d, "household", "year", "savings_pct", c("income_k", "debt_ratio"))[["p"]])
}

# ---- the population ROC area of design 9 ------------------------------------------

set.seed(94999999)
pop <- cs_base(2e6)
eta <- -0.5 + 0.8 * pop$x1 - 0.5 * pop$x2 + 0.5 * fx(pop$f1)
o <- order(eta)
p1 <- plogis(eta[o]); p0 <- 1 - p1
auc_true <- sum(p1 * (cumsum(p0) - p0)) / (sum(p1) * sum(p0))
rm(pop, eta, o, p1, p0)
cat(sprintf("population ROC area of bin_null: %.10f\n", auc_true))

# ---- one replication ------------------------------------------------------------

one_rep <- function(r) {
  des <- designs$design[jk]
  d <- draw(des)
  pp <- tryCatch(pkg_tests(des, d), error = function(e) NULL)
  rr <- tryCatch(ref_tests(des, d), error = function(e) NULL)
  tests <- tests_of[[des]]
  rows <- lapply(tests, function(t) {
    if (t == "auc") {
      a <- if (is.null(pp)) c(NA, NA) else pp[c("auc_lower", "auc_upper")]
      b <- if (is.null(rr)) c(NA, NA) else rr[c("auc_lower", "auc_upper")]
      return(data.frame(design = des, rep = r, test = t, pkg_a = a[[1]], pkg_b = a[[2]], ref_a = b[[1]], ref_b = b[[2]],
                        ind_pkg = as.integer(a[[1]] <= auc_true & auc_true <= a[[2]]),
                        ind_ref = as.integer(b[[1]] <= auc_true & auc_true <= b[[2]])))
    }
    a <- if (is.null(pp) || !(t %in% names(pp))) NA_real_ else pp[[t]]
    b <- if (is.null(rr) || !(t %in% names(rr))) NA_real_ else rr[[t]]
    data.frame(design = des, rep = r, test = t, pkg_a = a, pkg_b = NA_real_, ref_a = b, ref_b = NA_real_,
               ind_pkg = as.integer(a < 0.05), ind_ref = as.integer(b < 0.05))
  })
  list(indicators = do.call(rbind, rows))
}

ind <- list()
times <- numeric(0)
for (jk in designs$k) {
  t0 <- Sys.time()
  res <- mc_run(seq_len(R), one_rep, seed = function(r) 94000000 + 1000 * (jk - 1) + r, setup = setup,
                export = c("ref_defs", "ref_load", "jk", "designs", "tests_of", "f1_lab", "fx", "c3", "c2", "cs_base", "draw",
                           "design_X", "pk", "link_p", "pkg_tests", "glm_tight", "glm_link_p", "tob_bounds", "ref_tests",
                           "auc_true"),
                script = "Script 94")
  ind[[jk]] <- res$indicators
  times[jk] <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
  cat(sprintf("%-9s %5.1f min\n", designs$design[jk], times[jk]))
}
ind <- do.call(rbind, ind)

# ---- the summary and the pass condition -------------------------------------------

key <- unique(ind[, c("design", "test")])
summ <- do.call(rbind, lapply(seq_len(nrow(key)), function(i) {
  x <- ind[ind$design == key$design[i] & ind$test == key$test[i], ]
  hyp <- designs$hyp[designs$design == key$design[i]]
  rate_p <- mean(x$ind_pkg, na.rm = TRUE); rate_r <- mean(x$ind_ref, na.rm = TRUE)
  data.frame(design = key$design[i], hypothesis = hyp, test = key$test[i], reps = nrow(x),
             missing_pkg = sum(is.na(x$ind_pkg)), missing_ref = sum(is.na(x$ind_ref)),
             rate_pkg = rate_p, rate_ref = rate_r,
             agree = sum(x$ind_pkg == x$ind_ref, na.rm = TRUE) + sum(is.na(x$ind_pkg) & is.na(x$ind_ref)),
             largest_p_reldiff = suppressWarnings(max(abs(x$pkg_a - x$ref_a) / pmax(abs(x$ref_a), 1e-300), na.rm = TRUE)),
             in_band = if (hyp == "null" && key$test[i] != "auc") rate_p >= 0.018 && rate_p <= 0.082 else NA,
             stringsAsFactors = FALSE)
}))
num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
write_lf <- function(x, path) {
  for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- num(x[[v]])
  con <- file(path, open = "wb"); on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_lf(ind, file.path(outdir, "94_mc_diag_size_power_indicators.csv"))
write_lf(summ, file.path(outdir, "94_mc_diag_size_power_summary.csv"))
cat("\nwrote", nrow(ind), "indicator rows and", nrow(summ), "summary rows in", outdir, "\n\n")
op <- options(width = 200)
print(summ, row.names = FALSE)
options(op)
fails <- summ$agree != summ$reps
off <- summ$in_band %in% FALSE
cat(sprintf("\nagreement: %d of %d design-test rows agree on every indicator\n", sum(!fails), nrow(summ)))
cat(sprintf("size: %d of %d null rates in [0.018, 0.082]%s\n", sum(summ$in_band %in% TRUE), sum(!is.na(summ$in_band)),
            if (any(off)) paste0("; OUTSIDE: ", paste(summ$design[off], summ$test[off], collapse = ", ")) else ""))
cat(sprintf("run time %.1f min\n", as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
validation_lib_check("Script 94")
if (any(fails)) stop("Script 94: the package and the reference disagree on an indicator")
