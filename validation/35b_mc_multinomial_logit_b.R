# 35b_mc_multinomial_logit_b.R
#
# The multinomial logit on Monte Carlo design B's data (MULTINOMIAL_SPEC.md,
# Section 4, Monte Carlo): the two tests' agreement and size when the logit is
# fitted to data from the independent-errors probit. A separate script, so
# that script 35 and its outputs are unchanged. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/35b_mc_multinomial_logit_b.R
#
# 500 replications of design B exactly as 35_mc_multinomial_probit.R draws
# them (seeds 34261027 + r; simulate(), the true values and replicate_data()
# copied from script 35, with the Gauss-Legendre probabilities its intercepts
# are solved with). The script checks that its true coefficients are
# identical to those script 35 wrote.
# Under a probit data-generating process the logit's coefficients and AMEs
# have no known pseudo-true values, so no coverage is computed. Both nulls of
# MD7 still hold for the logit: x2 has no effect on any outcome, so the
# logit's pseudo-true coefficients of x2 are zero; and Bus and Train have the
# same slopes, so their pseudo-true logit slopes are equal.
# In each replication, five logit fits (OIM, robust and clustered unweighted;
# robust and clustered with w), and tests (a) (x1, x2, f1) and (b) (six
# pairs), twice:
#   package    mnreg_fit(link = "logit") from this repository's R/ (pkgload)
#   reference  script 34's logit method (copied): VGAM::vglm(multinomial(
#              refLevel = 1)) at epsilon = 1e-14, Newton polish with the
#              analytic information, the sandwich by hand with n/(n - 1) and
#              G/(G - 1); Wald with the fit's variance and, under unweighted
#              OIM, LR against vglm refits without the predictor and with the
#              pair's slopes constrained (VGAM constraint matrices).
# Pass condition (CONVENTIONS.md, Section 7): every test statistic agrees
# under the decision rule (22,500 in all); a rejected or failed fit is
# counted by implementation, and a package failure where the reference
# succeeds is a failure. Reported only: the size of test (a) on x2 (3 df) and
# test (b) on Bus and Train (4 df), as chi-squared and, for the clustered
# Wald, as W/q against F(q, G - 1).
#
# Writes  validation/output/35b_mc_multinomial_logit_b_tests.csv  per replication,
#           fit and test: both implementations' statistics
# With LF line endings, in the folder named by RAIDERMETRICS_REF_DIR instead
# when it is set (a rerun, which leaves the committed files untouched); the
# check of script 35's true coefficients then reads script 35's indicators
# from that folder too. RAIDERMETRICS_MC_REPS runs fewer replications, for
# timing only; the output then goes to a temporary folder.
# Validation-only dependencies (not in DESCRIPTION): pkgload and VGAM, from
# the R validation library at the versions in validation/r_validation_packages.csv.

source("validation/r_validation_lib.R")
validation_lib_use("Script 35b", c("VGAM"))
suppressPackageStartupMessages(library(VGAM))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
base_seed <- 34261027
J <- 4
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
labs <- c("1", "2", "3", "4")
cols <- c("_cons", "x1", "x2", "2.f1", "3.f1")
test_names <- c("a:x1", "a:x2", "a:f1", "b:1&2", "b:1&3", "b:1&4", "b:2&3", "b:2&4", "b:3&4")

# The data-generating process of 00_simulate_data.R, copied line for line
# from 35_mc_multinomial_probit.R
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

# ---- Design B's true values, as script 35 solves them (copied): the
# composite Gauss-Legendre probabilities of script 32
gl20 <- local({ K <- 20; i <- seq_len(K - 1); b <- i / sqrt(4 * i^2 - 1); Jm <- matrix(0, K, K)
  Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- b; e <- eigen(Jm, symmetric = TRUE); list(t = e$values, w = 2 * e$vectors[1, ]^2) })
gl_rule <- function(Dmat) {
  hi <- 14 + ceiling(max(0, -min(Dmat)))
  edges <- seq(-14, hi, by = 1)
  list(z = unlist(lapply(edges[-length(edges)], function(a) a + (gl20$t + 1) / 2)), w = rep(gl20$w / 2, length(edges) - 1))
}
pr_rows_gl <- function(Dmat, need_H = TRUE) {
  r <- gl_rule(Dmat); nr <- nrow(Dmat); m <- ncol(Dmat); K <- length(r$z)
  Z <- matrix(r$z, nr, K, byrow = TRUE); W <- matrix(r$w * dnorm(r$z), nr, K, byrow = TRUE)
  Fm <- lapply(1:m, function(a) pnorm(Z + Dmat[, a])); fm <- lapply(1:m, function(a) dnorm(Z + Dmat[, a]))
  others <- function(ex) { o <- W; for (l in setdiff(1:m, ex)) o <- o * Fm[[l]]; o }
  P <- rowSums(others(integer(0)))
  g <- sapply(1:m, function(a) rowSums(others(a) * fm[[a]])); g <- matrix(g, nr, m)
  H <- NULL
  if (need_H) {
    H <- array(0, c(nr, m, m))
    for (a in 1:m) {
      H[, a, a] <- rowSums(others(a) * (-(Z + Dmat[, a])) * fm[[a]])
      if (a < m) for (b in (a + 1):m) H[, a, b] <- H[, b, a] <- rowSums(others(c(a, b)) * fm[[a]] * fm[[b]])
    }
  }
  list(P = P, g = g, H = H)
}
pr_outcome <- function(B, Xm, j, rule, need_H = TRUE) {
  E <- Xm %*% B; Dmat <- E[, j] - E[, -j, drop = FALSE]
  return(pr_rows_gl(Dmat, need_H))
}
s_pr <- sqrt(6) / pi
slopes_true <- s_pr * cbind(Bus = c(0.50, 0, 0.30, 0.60), Train = c(0.50, 0, 0.30, 0.60), Walk = c(0.80, 0, -0.30, 0.40))
target <- c(0.40, 0.25, 0.20, 0.15)
pw <- read.csv("validation/data/sim_ols_pw.csv")
f1_levels <- c("Low income", "Middle income", "High income")
X <- model.matrix(~ x1 + x2 + f1, transform(pw, f1 = factor(f1, levels = f1_levels)))
n <- nrow(X); kp <- ncol(X)
mean_probs <- function(a) {
  B <- cbind(0, rbind(a, slopes_true))
  colMeans(vapply(1:J, function(j) pr_outcome(B, X, j, "gl", need_H = FALSE)$P, numeric(n)))
}
a <- log(target[-1] / target[1]) * s_pr
for (it in 1:1000) {
  m <- mean_probs(a)
  step <- log(target[-1] / m[-1]) - log(target[1] / m[1])
  a <- a + step
  if (max(abs(step)) < 1e-15) break
}
stopifnot(max(abs(mean_probs(a) - target)) < 1e-14)
B_true <- cbind(0, rbind(a, slopes_true))
dimnames(B_true) <- NULL
theta_true <- as.vector(B_true[, -1])
# identical to the true coefficients script 35 wrote (%.17g round-trips exactly)
ind35 <- read.csv(file.path(if (nzchar(refdir)) refdir else "validation/output", "35_mc_multinomial_probit_indicators.csv"), colClasses = c(true_value = "character"), nrows = 31)
stopifnot(identical(theta_true, as.numeric(ind35$true_value[ind35$quantity == "coefficient"])))
cat("design B's true coefficients are identical to script 35's\n")

# One replication's data (copied from script 35)
replicate_data <- function(seed) {
  d <- simulate(seed)
  n <- nrow(d)
  a <- matrix(rnorm(40 * J), 40)
  e <- matrix(rnorm(n * J), n)
  eps <- sqrt(0.3) * a[d$cluster_id, ] + sqrt(0.7) * e
  v <- rnorm(n)
  d$w <- 1 / (0.1 + 0.8 * plogis(-d$x1 + 0.5 * v))
  Xd <- model.matrix(~ x1 + x2 + f1, d)
  d$y <- max.col(Xd %*% B_true + eps, ties.method = "first")
  d
}

# ---- Package: the two tests from mnreg_fit(link = "logit")
package_tests <- function(d, se, weighted) {
  fit <- tryCatch(
    mnreg_fit(d, "y", c("x1", "x2"), "f1", link = "logit", seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (weighted) "w"),
    raidermetrics_reject = function(e) e, error = function(e) e)
  if (inherits(fit, "raidermetrics_reject")) return(list(rejected = fit$code))
  if (inherits(fit, "error")) return(list(rejected = paste("error:", conditionMessage(fit))))
  list(rejected = NA_character_, test_type = fit$fit$test_type, G = fit$fit$n_clusters,
       tests = c(setNames(fit$pred_tests$chi2, paste0("a:", fit$pred_tests$variable)),
                 setNames(fit$combine_tests$chi2, paste0("b:", fit$combine_tests$label_a, "&", fit$combine_tests$label_b))),
       test_df = c(setNames(fit$pred_tests$df, paste0("a:", fit$pred_tests$variable)),
                   setNames(fit$combine_tests$df, paste0("b:", fit$combine_tests$label_a, "&", fit$combine_tests$label_b))))
}

# ---- Reference: script 34's logit method (copied), the tests only
lg_P <- function(B, Xm) { E <- Xm %*% B; E <- exp(E - apply(E, 1, max)); E / rowSums(E) }
lg_parts <- function(th, w, X, Y) {
  kp <- ncol(X); B <- cbind(0, matrix(th, kp)); P <- lg_P(B, X); eqs <- 2:J; q <- length(th)
  S <- do.call(cbind, lapply(eqs, function(j) X * (w * (Y[, j] - P[, j]))))
  H <- matrix(0, q, q)
  for (a in seq_along(eqs)) for (b in seq_along(eqs)) {
    v <- w * P[, eqs[a]] * ((eqs[a] == eqs[b]) - P[, eqs[b]])
    H[(a - 1) * kp + 1:kp, (b - 1) * kp + 1:kp] <- crossprod(X, v * X)
  }
  list(ll = sum(w * log(rowSums(Y * P))), S = S, g = colSums(S), H = H)
}
vglm_theta <- function(f) as.vector(matrix(coef(f), ncol = J - 1, byrow = TRUE))
ref_fit <- function(d, w, constraints = NULL, formula = y ~ x1 + x2 + f1) {
  dd <- cbind(d, w_ = w)
  dd$y <- factor(dd$y, levels = 1:J)
  f <- if (is.null(constraints)) vglm(formula, multinomial(refLevel = 1), data = dd, weights = w_, control = vglm.control(epsilon = 1e-14, maxit = 100))
       else vglm(formula, multinomial(refLevel = 1), data = dd, weights = w_, constraints = constraints, control = vglm.control(epsilon = 1e-14, maxit = 100))
  f
}
pair_constraints <- function(a, b) {
  M <- diag(J - 1)
  if (a == 1) M <- M[, -(b - 1), drop = FALSE] else { M[b - 1, a - 1] <- 1; M <- M[, -(b - 1), drop = FALSE] }
  list("(Intercept)" = diag(J - 1), x1 = M, x2 = M, f1 = M)
}
reference_tests <- function(d) {
  X <- model.matrix(~ x1 + x2 + f1, d)
  Y <- outer(d$y, 1:J, "==") * 1
  n <- nrow(d); G <- length(unique(d$cluster_id))
  out <- list()
  for (wt in c(FALSE, TRUE)) {
    w <- if (wt) d$w else rep(1, n)
    f <- ref_fit(d, w)
    th <- vglm_theta(f)
    for (i in 1:10) { p <- lg_parts(th, w, X, Y); dlt <- solve(p$H, p$g); if (sum(p$g * dlt) < 1e-24) break; th <- th + dlt }
    stopifnot(max(abs(p$g)) < 1e-9)
    Vo <- solve(p$H)
    V <- list(oim = Vo, robust = Vo %*% crossprod(p$S) %*% Vo * n / (n - 1),
              cluster = Vo %*% crossprod(rowsum(p$S, d$cluster_id)) %*% Vo * G / (G - 1))
    for (se in if (wt) c("robust", "cluster") else c("oim", "robust", "cluster")) {
      Vs <- V[[se]]
      wald <- function(idx_or_R) { R <- idx_or_R; rb <- R %*% th; drop(t(rb) %*% solve(R %*% Vs %*% t(R), rb)) }
      kp <- ncol(X); q <- length(th)
      sel <- function(cc) diag(q)[as.vector(outer(cc, (0:(J - 2)) * kp, "+")), , drop = FALSE]
      tests <- c("a:x1" = wald(sel(2)), "a:x2" = wald(sel(3)), "a:f1" = wald(sel(4:5)))
      for (a in 1:3) for (b in (a + 1):4) {
        R <- t(sapply(2:kp, function(c) { r <- numeric(q); if (a > 1) r[(a - 2) * kp + c] <- 1; r[(b - 2) * kp + c] <- -1; r }))
        tests[paste0("b:", a, "&", b)] <- wald(R)
      }
      if (se == "oim" && !wt) {
        ll <- p$ll
        for (v in c("x1", "x2", "f1")) {
          fr <- ref_fit(d, w, formula = as.formula(paste("y ~", paste(setdiff(c("x1", "x2", "f1"), v), collapse = " + "))))
          tests[paste0("a:", v)] <- 2 * (ll - as.numeric(logLik(fr)))
        }
        for (a in 1:3) for (b in (a + 1):4) tests[paste0("b:", a, "&", b)] <- 2 * (ll - as.numeric(logLik(ref_fit(d, w, pair_constraints(a, b)))))
      }
      out[[paste0(if (wt) "pw_" else "", se)]] <- tests
    }
  }
  out
}

fits <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
             pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))
tests <- vector("list", n_reps)
failures <- list()
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- replicate_data(base_seed + r)
  ref <- tryCatch(reference_tests(d), error = function(e) e)
  ref_failed <- inherits(ref, "error")
  ts <- list()
  for (fname in names(fits)) {
    p <- package_tests(d, fits[[fname]][1], as.logical(fits[[fname]][2]))
    ok <- is.na(p$rejected)
    if (!ok || ref_failed) failures[[length(failures) + 1]] <- data.frame(replication = r, fit = fname,
      package = if (ok) "ok" else p$rejected, reference = if (ref_failed) conditionMessage(ref) else "ok")
    ts[[length(ts) + 1]] <- data.frame(replication = r, seed = base_seed + r, fit = fname, test = test_names,
      test_type = if (ok) p$test_type else NA_character_,
      package_chi2 = if (ok) unname(p$tests[test_names]) else NA_real_,
      reference_chi2 = if (!ref_failed) unname(ref[[fname]][test_names]) else NA_real_,
      df = if (ok) unname(p$test_df[test_names]) else NA_integer_, n_clusters = if (ok) p$G else NA_integer_)
  }
  tests[[r]] <- do.call(rbind, ts)
  if (r %% 25 == 0) cat(sprintf("replication %d of %d, %.1f minutes\n", r, n_reps,
                                as.numeric(difftime(Sys.time(), started, units = "mins"))))
}
ts <- do.call(rbind, tests)
rownames(ts) <- NULL
fl <- if (length(failures)) do.call(rbind, failures) else data.frame(replication = integer(0), fit = character(0), package = character(0), reference = character(0))
cat("elapsed:", format(round(difftime(Sys.time(), started, units = "mins"), 1)), "\n\n")

# The decision rule on the statistics: relative 1e-6, or absolute 1e-8 below 1e-6
ts$agree <- !is.na(ts$package_chi2) & !is.na(ts$reference_chi2) &
  (abs(ts$package_chi2 - ts$reference_chi2) <= 1e-6 * abs(ts$reference_chi2) |
     (abs(ts$reference_chi2) < 1e-6 & abs(ts$package_chi2 - ts$reference_chi2) <= 1e-8))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
fmt <- function(x) { for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- sprintf("%.17g", x[[v]]); x }
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(fmt(ts), file.path(out_dir, "35b_mc_multinomial_logit_b_tests.csv"))

cat(sprintf("test statistics (judged): %d of %d agree, largest relative difference %.3g\n", sum(ts$agree), nrow(ts),
            max(abs(ts$package_chi2 / ts$reference_chi2 - 1), na.rm = TRUE)))
cat("failed or rejected fits: package", sum(fl$package != "ok"), ", reference", sum(fl$reference != "ok"), "\n")
if (nrow(fl)) print(fl)
cat("\nsizes at 5% of the two true nulls (reported only): test (a) on x2 (3 df) and test (b) on Bus and Train (4 df)\n")
for (fname in names(fits)) for (tn in c("a:x2", "b:2&3")) {
  s <- ts[ts$fit == fname & ts$test == tn, ]
  q <- s$df[1]
  line <- sprintf("  %-10s %-6s %-4s package %.3f, reference %.3f (chi2(%d))", fname, tn, s$test_type[1],
                  mean(pchisq(s$package_chi2, q, lower.tail = FALSE) < 0.05, na.rm = TRUE),
                  mean(pchisq(s$reference_chi2, q, lower.tail = FALSE) < 0.05, na.rm = TRUE), q)
  if (grepl("cluster", fname)) line <- paste0(line, sprintf("; W/%d against F(%d, G - 1): package %.3f, reference %.3f", q, q,
    mean(pf(s$package_chi2 / q, q, s$n_clusters - 1, lower.tail = FALSE) < 0.05, na.rm = TRUE),
    mean(pf(s$reference_chi2 / q, q, s$n_clusters - 1, lower.tail = FALSE) < 0.05, na.rm = TRUE)))
  cat(line, "\n")
}
validation_lib_check("Script 35b")
if (any(!ts$agree)) stop(sum(!ts$agree), " test statistics disagree or are missing.")
