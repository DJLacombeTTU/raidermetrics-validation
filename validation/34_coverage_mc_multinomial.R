# 34_coverage_mc_multinomial.R
#
# Monte Carlo interval indicators for the multinomial regression analysis
# (MULTINOMIAL_SPEC.md, Section 4, Monte Carlo), design A: the clustered
# multinomial logit, with its weighted variant; the logit fits (phase M3; the
# probit fits join at M3p). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/34_coverage_mc_multinomial.R
#
# 500 replications. Replication r draws the design (x1, x2, f1, cluster_id)
# from the data-generating process of 00_simulate_data.R with seed
# 33261027 + r, with simulate() copied line for line from
# 25_coverage_mc_ordinal.R. Then, from the same random stream:
#   a_g, e     standard normals (40 and n), and U = Phi(sqrt(0.3) a_g + sqrt(0.7) e):
#              each U is uniform, and the U are correlated within clusters
#   v, w       v standard normal, w = 1 / (0.1 + 0.8 plogis(-x1 + 0.5 v)), as
#              in 07_simulate_pweights.R
#   y          j when P_1 + ... + P_{j-1} < U <= P_1 + ... + P_j, with P the
#              multinomial logit of sim_multinomial's design (29_simulate_multinomial.R):
#              Car the base; slopes (x1, x2, Middle, High) Bus 0.50, -0.40,
#              0.30, 0.60; Train -0.30, 0.50, 0.50, -0.40; Walk 0.80, 0.30,
#              -0.30, 0.40; intercepts -0.9445371845, -0.9696171636,
#              -1.1263437323. So P(y = j | x) = P_j exactly.
# In each replication, five fits (OIM, robust and clustered unweighted;
# robust and clustered with w), each giving 95% intervals for the 15
# coefficients and the 16 AMEs (four terms on four outcomes), twice:
#   package    mnreg_fit() from this repository's R/ (loaded with pkgload)
#   reference  script 32's logit method, sharing no code with the package and
#              copied from it: VGAM::vglm(multinomial(refLevel = 1)) at
#              epsilon = 1e-14, Newton polish with the analytic information,
#              the sandwich by hand with n/(n - 1) and G/(G - 1), and the
#              analytic AMEs and their Jacobian. On every 25th replication,
#              marginaleffects' avg_slopes() with numderiv = "richardson" (on
#              nnet::multinom at reltol = 1e-16, with the reference's variance)
#              is checked against the analytic AMEs, reported only (as script
#              25).
# Targets: the true coefficients; for an AME, the sample AME at the true
# parameters given that replication's X (weighted by w in the weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, 77,500 in all (500 x 5 fits x 31
# quantities). A rejected or unconverged fit is counted, by implementation;
# a package failure where the reference succeeds is a failure. Nominal
# coverage is reported for teaching and is not a pass condition.
# Reported only: tests (a) (x1, x2, f1) and (b) (six pairs) from both
# implementations, with their largest relative difference, and their 5%
# rejection rates. Design A has no true null (every coefficient is non-zero
# and no two outcomes share their slopes), so the rates are power; the size
# of the tests is measured in design B (script 35, M3p).
# The size of test (a) for the logit (added at M3p; the fits above, their
# seeds and their outputs are unchanged): in replication r, after everything
# above, a third covariate is drawn from its own seed, 33761027 + r (a block
# of MULTINOMIAL_SPEC.md, Section 4's seed rule that overlaps no other):
#   c3_g, e3   standard normals (40, then n), and x3 = c3_g + e3, a cluster
#              component plus noise, on x2's scale (x2 = c_g + N(0, 1))
# x3 has no effect on the outcome (its true coefficient is zero in every
# equation), so the outcome is the replication's y. The logit with x1, x2, f1
# and x3 is fitted by both implementations for the five SE types, and test
# (a) on x3 (3 df) is LR under OIM without weights and Wald otherwise. The
# package's and the reference's statistics must agree under the decision rule
# (CONVENTIONS.md, Section 7); their 5% rejection rates are the size,
# reported only, with the clustered Wald also as W/3 against F(3, G - 1).
# A row-level null x4 (added after M3p; everything above, its seeds and its
# outputs unchanged): in replication r, after x3's part, from its own seed,
# 33861027 + r (a block between x3's and design B's that overlaps no other):
#   x4         n standard normals, with no cluster component
# The logit with x1, x2, f1 and x4 (not x3) is fitted and test (a) on x4 run
# exactly as for x3, judged and reported the same way.
#
# Writes  validation/output/34_coverage_mc_multinomial_indicators.csv  one row per
#           replication, fit and quantity
#         validation/output/34_coverage_mc_multinomial_summary.csv     coverage rates
#         validation/output/34_coverage_mc_multinomial_fits.csv        per package fit:
#           iterations and the separation diagnostics
#         validation/output/34_coverage_mc_multinomial_tests.csv       per replication
#           and fit: the two tests from both implementations
#         validation/output/34_coverage_mc_multinomial_me_check.csv    the
#           marginaleffects check, per checked fit
#         validation/output/34_coverage_mc_multinomial_size.csv        per replication
#           and fit: test (a) on x3 from both implementations
#         validation/output/34_coverage_mc_multinomial_size_x4.csv     the same for x4
# All with LF line endings, in the folder named by RAIDERMETRICS_REF_DIR
# instead when it is set (a rerun, which leaves the committed files
# untouched). RAIDERMETRICS_MC_REPS runs fewer replications, for timing
# only; the outputs then go to a temporary folder.
# Validation-only dependencies (not in DESCRIPTION): pkgload, VGAM,
# marginaleffects, sandwich and nnet (R's own library), from the R validation
# library at the versions in validation/r_validation_packages.csv.

source("validation/r_validation_lib.R")
validation_lib_use("Script 34", c("VGAM", "marginaleffects", "sandwich", "numDeriv"))
suppressPackageStartupMessages(library(VGAM))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
base_seed <- 33261027
level <- 0.95
J <- 4
me_every <- if (n_reps == 500) 25 else 1
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
B_true <- cbind(0, rbind(c(-0.9445371845, -0.9696171636, -1.1263437323),
                         cbind(c(0.50, -0.40, 0.30, 0.60), c(-0.30, 0.50, 0.50, -0.40), c(0.80, 0.30, -0.30, 0.40))))
theta_true <- as.vector(B_true[, -1])
labs <- c("1", "2", "3", "4")
cols <- c("_cons", "x1", "x2", "2.f1", "3.f1")
coef_names <- as.vector(t(outer(labs[-1], cols, paste, sep = ":")))
ame_names <- as.vector(t(outer(c("x1", "x2", "2.f1", "3.f1"), 1:J, function(t, j) paste0(t, ":out", j))))
z_crit <- qnorm(1 - (1 - level) / 2)

# No seed of this design overlaps an earlier script's (MULTINOMIAL_SPEC.md,
# Section 4, seed blocks)
seeds <- base_seed + seq_len(500)
stopifnot(min(seeds) > 32261027 + 300, max(seeds) < 34261027, min(seeds) > 31261100)
size_seed <- 33761027
stopifnot(size_seed + 1 > max(seeds), size_seed + 500 < 34261027)
size4_seed <- 33861027
stopifnot(size4_seed + 1 > size_seed + 500, size4_seed + 500 < 34261027)

# The data-generating process of 00_simulate_data.R, copied line for line
# from 25_coverage_mc_ordinal.R so the random draws come in the same order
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

lg_P <- function(B, Xm) { E <- Xm %*% B; E <- exp(E - apply(E, 1, max)); E / rowSums(E) }

# One replication's data: the design, then U, the weights and the outcome
replicate_data <- function(seed) {
  d <- simulate(seed)
  n <- nrow(d)
  a <- rnorm(40)
  e <- rnorm(n)
  U <- pnorm(sqrt(0.3) * a[d$cluster_id] + sqrt(0.7) * e)
  v <- rnorm(n)
  d$w <- 1 / (0.1 + 0.8 * plogis(-d$x1 + 0.5 * v))
  X <- model.matrix(~ x1 + x2 + f1, d)
  P <- lg_P(B_true, X)
  d$y <- 1L + as.integer(rowSums(U > t(apply(P, 1, cumsum))[, 1:(J - 1), drop = FALSE]))
  d
}

# The sample AMEs at the true parameters, given X, with weights wv
true_ames <- function(d, wv) {
  X <- model.matrix(~ x1 + x2 + f1, d)
  W <- sum(wv)
  P <- lg_P(B_true, X)
  out <- c()
  for (v in 2:3) for (j in 1:J) out[sprintf("%s:out%d", cols[v], j)] <- sum(wv * P[, j] * (B_true[v, j] - drop(P %*% B_true[v, ]))) / W
  X0 <- X; X0[, 4:5] <- 0
  for (l in 2:3) { Xl <- X0; Xl[, 2 + l] <- 1
    for (j in 1:J) out[sprintf("%d.f1:out%d", l, j)] <- sum(wv * (lg_P(B_true, Xl)[, j] - lg_P(B_true, X0)[, j])) / W }
  out[ame_names]
}

# ---- Package: coefficient and AME intervals and the two tests from mnreg_fit()
package_fit <- function(d, se, weighted) {
  fit <- tryCatch(
    mnreg_fit(d, "y", c("x1", "x2"), "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (weighted) "w", ciWidth = 100 * level),
    raidermetrics_reject = function(e) e)
  if (inherits(fit, "raidermetrics_reject")) return(list(rejected = fit$code))
  cf <- fit$coefs[!fit$coefs$omitted, ]
  tk <- c(intercept = "_cons", "cov:x1" = "x1", "cov:x2" = "x2", "fac:2:f1:Middle income" = "2.f1", "fac:2:f1:High income" = "3.f1")
  names_cf <- paste0(fit$fit$categories[cf$outcome], ":", tk[cf$term_key])
  am <- fit$ame[!fit$ame$omitted, ]
  names_am <- paste0(tk[am$term_key], ":out", am$outcome)
  ci <- rbind(cbind(cf$lower, cf$upper)[match(coef_names, names_cf), ], cbind(am$lower, am$upper)[match(ame_names, names_am), ])
  s <- fit$fit$separation
  list(rejected = NA_character_, ci = ci,
       tests = c(setNames(fit$pred_tests$chi2, paste0("a:", fit$pred_tests$variable)),
                 setNames(fit$combine_tests$chi2, paste0("b:", fit$combine_tests$label_a, "&", fit$combine_tests$label_b))),
       test_df = c(setNames(fit$pred_tests$df, paste0("a:", fit$pred_tests$variable)),
                   setNames(fit$combine_tests$df, paste0("b:", fit$combine_tests$label_a, "&", fit$combine_tests$label_b))),
       diag = data.frame(iterations = fit$fit$iterations, criterion = fit$fit$criterion, n_boundary = s$n_boundary,
                         min_log_min = s$min_log_min, rise = s$rise, kappa_max = s$kappa_max, min_rel_info = s$min_rel_info,
                         min_eigen = fit$fit$min_eigen))
}

# ---- Reference: script 32's logit method (copied)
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
ref_margins <- function(th, X, w) {
  kp <- ncol(X); B <- cbind(0, matrix(th, kp)); W <- sum(w); q <- length(th)
  fun <- function(B, Xm) {
    P <- lg_P(B, Xm)
    dP <- lapply(1:J, function(j) do.call(cbind, lapply(2:J, function(r) Xm * (P[, j] * ((j == r) - P[, r])))))
    list(P = P, dP = dP)
  }
  est <- c(); Jm <- list()
  a <- fun(B, X); P <- a$P
  for (v in 2:3) for (j in 1:J) {
    bbar <- drop(P %*% B[v, ])
    nm <- sprintf("%s:out%d", cols[v], j)
    est[nm] <- sum(w * P[, j] * (B[v, j] - bbar)) / W
    A <- (B[v, j] - bbar) * a$dP[[j]]
    C <- do.call(cbind, lapply(2:J, function(r) { e <- matrix(0, nrow(X), kp); e[, v] <- P[, j] * ((j == r) - P[, r]); e }))
    Dm <- Reduce(`+`, lapply(1:J, function(m) B[v, m] * a$dP[[m]]))
    Jm[[nm]] <- colSums(w * (A + C - P[, j] * Dm)) / W
  }
  X0 <- X; X0[, 4:5] <- 0; a0 <- fun(B, X0)
  for (l in 2:3) { Xl <- X0; Xl[, 2 + l] <- 1; al <- fun(B, Xl)
    for (j in 1:J) { nm <- sprintf("%d.f1:out%d", l, j); est[nm] <- sum(w * (al$P[, j] - a0$P[, j])) / W
      Jm[[nm]] <- colSums(w * (al$dP[[j]] - a0$dP[[j]])) / W } }
  list(est = est[ame_names], J = do.call(rbind, Jm)[ame_names, ])
}
pair_constraints <- function(a, b) {
  M <- diag(J - 1)
  if (a == 1) M <- M[, -(b - 1), drop = FALSE] else { M[b - 1, a - 1] <- 1; M <- M[, -(b - 1), drop = FALSE] }
  list("(Intercept)" = diag(J - 1), x1 = M, x2 = M, f1 = M)
}
reference_all <- function(d) {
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
    m <- ref_margins(th, X, w)
    for (se in if (wt) c("robust", "cluster") else c("oim", "robust", "cluster")) {
      Vs <- V[[se]]
      sb <- sqrt(diag(Vs)); sa <- sqrt(diag(m$J %*% Vs %*% t(m$J)))
      ci <- rbind(cbind(th - z_crit * sb, th + z_crit * sb), cbind(m$est - z_crit * sa, m$est + z_crit * sa))
      # the tests: Wald with Vs; LR under unweighted OIM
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
      out[[paste0(if (wt) "pw_" else "", se)]] <- list(ci = ci, tests = tests, th = th, Vs = Vs, ll = p$ll)
    }
  }
  out
}

# ---- The size of test (a): x3 from its own seed, a cluster component plus noise
draw_x3 <- function(d, seed) {
  set.seed(seed)
  c3 <- rnorm(40)
  c3[d$cluster_id] + rnorm(nrow(d))
}
# x4 from its own seed: noise only
draw_x4 <- function(d, seed) {
  set.seed(seed)
  rnorm(nrow(d))
}
# The package's test (a) on the null covariate v (x3 or x4)
package_size <- function(d, se, weighted, v = "x3") {
  fit <- tryCatch(
    mnreg_fit(d, "y", c("x1", "x2", v), "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (weighted) "w", ciWidth = 100 * level),
    raidermetrics_reject = function(e) e)
  if (inherits(fit, "raidermetrics_reject")) return(list(rejected = fit$code))
  pt <- fit$pred_tests[fit$pred_tests$variable == v, ]
  list(rejected = NA_character_, chi2 = pt$chi2, df = pt$df, type = fit$fit$test_type)
}
# The reference: as reference_all(), with the null covariate v (x3 or x4)
# added; LR against the polished fit without it (ll_without, from
# reference_all()), Wald on its three rows
reference_size <- function(d, ll_without, v = "x3") {
  X <- model.matrix(as.formula(paste("~ x1 + x2 + f1 +", v)), d)
  Y <- outer(d$y, 1:J, "==") * 1
  n <- nrow(d); G <- length(unique(d$cluster_id)); kp <- ncol(X); q <- kp * (J - 1)
  R <- diag(q)[kp * (1:(J - 1)), , drop = FALSE]
  out <- c()
  for (wt in c(FALSE, TRUE)) {
    w <- if (wt) d$w else rep(1, n)
    th <- vglm_theta(ref_fit(d, w, formula = as.formula(paste("y ~ x1 + x2 + f1 +", v))))
    for (i in 1:10) { p <- lg_parts(th, w, X, Y); dlt <- solve(p$H, p$g); if (sum(p$g * dlt) < 1e-24) break; th <- th + dlt }
    stopifnot(max(abs(p$g)) < 1e-9)
    Vo <- solve(p$H)
    V <- list(oim = Vo, robust = Vo %*% crossprod(p$S) %*% Vo * n / (n - 1),
              cluster = Vo %*% crossprod(rowsum(p$S, d$cluster_id)) %*% Vo * G / (G - 1))
    for (se in if (wt) c("robust", "cluster") else c("oim", "robust", "cluster")) {
      rb <- R %*% th
      out[paste0(if (wt) "pw_" else "", se)] <- if (se == "oim" && !wt) 2 * (p$ll - ll_without)
                                                 else drop(t(rb) %*% solve(R %*% V[[se]] %*% t(R), rb))
    }
  }
  out
}

# The marginaleffects check (reported only)
me_check <- function(d, ref) {
  dd <- d; dd$y <- factor(dd$y, levels = 1:J)
  mf <- nnet::multinom(y ~ x1 + x2 + f1, data = dd, trace = FALSE, maxit = 10000, reltol = 1e-16, abstol = 1e-300)
  Vm <- ref$oim$Vs; dimnames(Vm) <- list(colnames(vcov(mf)), colnames(vcov(mf)))
  am <- as.data.frame(marginaleffects::avg_slopes(mf, vcov = Vm, numderiv = "richardson"))
  tt <- ifelse(am$term == "f1", ifelse(grepl("Middle", am$contrast), "2.f1", "3.f1"), am$term)
  key <- sprintf("%s:out%s", tt, am$group)
  X <- model.matrix(~ x1 + x2 + f1, d)
  m <- ref_margins(ref$oim$th, X, rep(1, nrow(d)))
  se <- sqrt(diag(m$J %*% ref$oim$Vs %*% t(m$J)))
  names(se) <- ame_names
  c(estimate = max(abs(am$estimate / m$est[key] - 1)), se = max(abs(am$std.error / se[key] - 1)))
}

fits <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
             pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))
rows <- vector("list", n_reps)
diags <- vector("list", n_reps)
tests <- vector("list", n_reps)
gaps <- list()
failures <- list()
sizes <- vector("list", n_reps)
size_failures <- list()
sizes4 <- vector("list", n_reps)
size4_failures <- list()
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- replicate_data(base_seed + r)
  ref <- tryCatch(reference_all(d), error = function(e) e)
  ref_failed <- inherits(ref, "error")
  per <- list(); dg <- list(); ts <- list()
  for (fname in names(fits)) {
    se <- fits[[fname]][1]
    weighted <- as.logical(fits[[fname]][2])
    truth <- c(theta_true, true_ames(d, if (weighted) d$w else rep(1, nrow(d))))
    p <- package_fit(d, se, weighted)
    ok <- is.na(p$rejected)
    if (!ok || ref_failed) failures[[length(failures) + 1]] <- data.frame(replication = r, fit = fname,
      package = if (ok) "ok" else p$rejected, reference = if (ref_failed) conditionMessage(ref) else "ok")
    pl <- if (ok) p$ci[, 1] else rep(NA_real_, 31)
    pu <- if (ok) p$ci[, 2] else rep(NA_real_, 31)
    rl <- if (!ref_failed) ref[[fname]]$ci[, 1] else rep(NA_real_, 31)
    ru <- if (!ref_failed) ref[[fname]]$ci[, 2] else rep(NA_real_, 31)
    per[[length(per) + 1]] <- data.frame(
      replication = r, seed = base_seed + r, fit = fname,
      quantity = rep(c("coefficient", "ame"), c(15, 16)), term = c(coef_names, ame_names), true_value = unname(truth),
      package_lower = pl, package_upper = pu, reference_lower = unname(rl), reference_upper = unname(ru),
      package_covers = pl <= truth & truth <= pu, reference_covers = unname(rl <= truth & truth <= ru),
      package_rejected = p$rejected)
    if (ok) dg[[length(dg) + 1]] <- cbind(data.frame(replication = r, fit = fname), p$diag)
    if (ok && !ref_failed) {
      tn <- names(ref[[fname]]$tests)
      ts[[length(ts) + 1]] <- data.frame(replication = r, fit = fname, test = tn, package_chi2 = unname(p$tests[tn]),
                                         reference_chi2 = unname(ref[[fname]]$tests[tn]), df = unname(p$test_df[tn]))
    }
  }
  if (r %% me_every == 0 && !ref_failed) gaps[[length(gaps) + 1]] <- cbind(data.frame(replication = r), t(me_check(d, ref)))
  # The size of test (a), after everything above
  d$x3 <- draw_x3(d, size_seed + r)
  ref3 <- tryCatch(reference_size(d, if (ref_failed) NA_real_ else ref$oim$ll), error = function(e) e)
  ref3_failed <- inherits(ref3, "error") || ref_failed
  sz <- list()
  for (fname in names(fits)) {
    p3 <- package_size(d, fits[[fname]][1], as.logical(fits[[fname]][2]))
    ok <- is.na(p3$rejected)
    if (!ok || ref3_failed) size_failures[[length(size_failures) + 1]] <- data.frame(replication = r, fit = fname,
      package = if (ok) "ok" else p3$rejected, reference = if (ref3_failed) "failed" else "ok")
    sz[[length(sz) + 1]] <- data.frame(replication = r, seed = size_seed + r, fit = fname,
      test_type = if (ok) p3$type else NA_character_, df = if (ok) p3$df else NA_integer_,
      package_chi2 = if (ok) p3$chi2 else NA_real_, reference_chi2 = if (ref3_failed) NA_real_ else unname(ref3[fname]))
  }
  sizes[[r]] <- do.call(rbind, sz)
  # The row-level null x4, after x3's part
  d$x4 <- draw_x4(d, size4_seed + r)
  ref4 <- tryCatch(reference_size(d, if (ref_failed) NA_real_ else ref$oim$ll, "x4"), error = function(e) e)
  ref4_failed <- inherits(ref4, "error") || ref_failed
  sz <- list()
  for (fname in names(fits)) {
    p4 <- package_size(d, fits[[fname]][1], as.logical(fits[[fname]][2]), "x4")
    ok <- is.na(p4$rejected)
    if (!ok || ref4_failed) size4_failures[[length(size4_failures) + 1]] <- data.frame(replication = r, fit = fname,
      package = if (ok) "ok" else p4$rejected, reference = if (ref4_failed) "failed" else "ok")
    sz[[length(sz) + 1]] <- data.frame(replication = r, seed = size4_seed + r, fit = fname,
      test_type = if (ok) p4$type else NA_character_, df = if (ok) p4$df else NA_integer_,
      package_chi2 = if (ok) p4$chi2 else NA_real_, reference_chi2 = if (ref4_failed) NA_real_ else unname(ref4[fname]))
  }
  sizes4[[r]] <- do.call(rbind, sz)
  rows[[r]] <- do.call(rbind, per)
  diags[[r]] <- do.call(rbind, dg)
  tests[[r]] <- do.call(rbind, ts)
  if (r %% 25 == 0) cat(sprintf("replication %d of %d, %.1f minutes\n", r, n_reps,
                                as.numeric(difftime(Sys.time(), started, units = "mins"))))
}
ind <- do.call(rbind, rows)
rownames(ind) <- NULL
dg <- do.call(rbind, diags)
ts <- do.call(rbind, tests)
gp <- do.call(rbind, gaps)
fl <- if (length(failures)) do.call(rbind, failures) else data.frame(replication = integer(0), fit = character(0), package = character(0), reference = character(0))
cat("elapsed:", format(round(difftime(Sys.time(), started, units = "mins"), 1)), "\n\n")

write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
summary <- aggregate(cbind(package = package_covers, reference = reference_covers) ~ fit + quantity + term, data = ind, FUN = mean)
fmt <- function(x) { for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- sprintf("%.17g", x[[v]]); x }
write_csv_lf(fmt(ind), file.path(out_dir, "34_coverage_mc_multinomial_indicators.csv"))
write_csv_lf(fmt(summary), file.path(out_dir, "34_coverage_mc_multinomial_summary.csv"))
write_csv_lf(fmt(dg), file.path(out_dir, "34_coverage_mc_multinomial_fits.csv"))
write_csv_lf(fmt(ts), file.path(out_dir, "34_coverage_mc_multinomial_tests.csv"))
write_csv_lf(fmt(gp), file.path(out_dir, "34_coverage_mc_multinomial_me_check.csv"))
sz <- do.call(rbind, sizes)
rownames(sz) <- NULL
# The decision rule on the statistics: relative 1e-6, or absolute 1e-8 below 1e-6
sz$agree <- !is.na(sz$package_chi2) & !is.na(sz$reference_chi2) &
  (abs(sz$package_chi2 - sz$reference_chi2) <= 1e-6 * abs(sz$reference_chi2) |
     (abs(sz$reference_chi2) < 1e-6 & abs(sz$package_chi2 - sz$reference_chi2) <= 1e-8))
write_csv_lf(fmt(sz), file.path(out_dir, "34_coverage_mc_multinomial_size.csv"))
sfl <- if (length(size_failures)) do.call(rbind, size_failures) else data.frame(replication = integer(0), fit = character(0), package = character(0), reference = character(0))
sz4 <- do.call(rbind, sizes4)
rownames(sz4) <- NULL
sz4$agree <- !is.na(sz4$package_chi2) & !is.na(sz4$reference_chi2) &
  (abs(sz4$package_chi2 - sz4$reference_chi2) <= 1e-6 * abs(sz4$reference_chi2) |
     (abs(sz4$reference_chi2) < 1e-6 & abs(sz4$package_chi2 - sz4$reference_chi2) <= 1e-8))
write_csv_lf(fmt(sz4), file.path(out_dir, "34_coverage_mc_multinomial_size_x4.csv"))
sfl4 <- if (length(size4_failures)) do.call(rbind, size4_failures) else data.frame(replication = integer(0), fit = character(0), package = character(0), reference = character(0))

# The pass condition and the reports
same <- !is.na(ind$package_covers) & !is.na(ind$reference_covers) & ind$package_covers == ind$reference_covers
cat(sprintf("interval indicators: %d, agreeing %d, disagreeing or missing %d\n", nrow(ind), sum(same), sum(!same)))
cat(sprintf("largest interval-bound difference, package against reference: %.3g\n",
            max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)), na.rm = TRUE)))
cat("failed or rejected fits: package", sum(fl$package != "ok"), ", reference", sum(fl$reference != "ok"), "\n")
if (nrow(fl)) print(fl)
cat("\nnominal coverage of the 95% intervals (reported only), range across terms:\n")
for (fname in names(fits)) for (qq in c("coefficient", "ame")) {
  s <- summary[summary$fit == fname & summary$quantity == qq, ]
  cat(sprintf("  %-10s %-11s package %.3f to %.3f; reference %.3f to %.3f\n", fname, qq, min(s$package), max(s$package),
              min(s$reference), max(s$reference)))
}
ts$p <- pchisq(ts$package_chi2, ts$df, lower.tail = FALSE)
cat(sprintf("\nthe two tests (reported only): largest relative difference, package against reference, %.3g\n",
            max(abs(ts$package_chi2 / ts$reference_chi2 - 1))))
cat("5% rejection rates (design A has no true null, so these are power):\n")
rates <- aggregate(cbind(rejected = p < 0.05) ~ fit + test, data = ts, FUN = mean)
for (fname in names(fits)) cat(sprintf("  %-10s %s\n", fname, paste(sprintf("%s %.3f", rates$test[rates$fit == fname], rates$rejected[rates$fit == fname]), collapse = "; ")))
if (nrow(gp)) cat(sprintf("\nmarginaleffects check (%d replications, reported only): estimates within %.3g, SEs within %.3g\n",
                          nrow(gp), max(gp$estimate), max(gp$se)))
cat(sprintf("\nthe size of test (a) on x3 (judged: the statistics agree): %d of %d agree, largest relative difference %.3g\n",
            sum(sz$agree), nrow(sz), max(abs(sz$package_chi2 / sz$reference_chi2 - 1), na.rm = TRUE)))
cat("failed or rejected size fits: package", sum(sfl$package != "ok"), ", reference", sum(sfl$reference != "ok"), "\n")
if (nrow(sfl)) print(sfl)
cat("5% rejection rates of test (a) on x3, a true null (reported only):\n")
for (fname in names(fits)) {
  s <- sz[sz$fit == fname, ]
  line <- sprintf("  %-10s %-4s package %.3f, reference %.3f (chi2(3))", fname, s$test_type[1],
                  mean(pchisq(s$package_chi2, 3, lower.tail = FALSE) < 0.05), mean(pchisq(s$reference_chi2, 3, lower.tail = FALSE) < 0.05))
  if (grepl("cluster", fname)) line <- paste0(line, sprintf("; W/3 against F(3, 39): package %.3f, reference %.3f",
    mean(pf(s$package_chi2 / 3, 3, 39, lower.tail = FALSE) < 0.05), mean(pf(s$reference_chi2 / 3, 3, 39, lower.tail = FALSE) < 0.05)))
  cat(line, "\n")
}
cat(sprintf("\nthe size of test (a) on x4 (judged: the statistics agree): %d of %d agree, largest relative difference %.3g\n",
            sum(sz4$agree), nrow(sz4), max(abs(sz4$package_chi2 / sz4$reference_chi2 - 1), na.rm = TRUE)))
cat("failed or rejected x4 fits: package", sum(sfl4$package != "ok"), ", reference", sum(sfl4$reference != "ok"), "\n")
if (nrow(sfl4)) print(sfl4)
cat("5% rejection rates of test (a), x3 (cluster component) and x4 (row-level), true nulls (reported only):\n")
rate <- function(s, f) c(mean(f(s$package_chi2)), mean(f(s$reference_chi2)))
for (fname in names(fits)) {
  chi <- function(x) pchisq(x, 3, lower.tail = FALSE) < 0.05
  ff <- function(x) pf(x / 3, 3, 39, lower.tail = FALSE) < 0.05
  a3 <- rate(sz[sz$fit == fname, ], chi); a4 <- rate(sz4[sz4$fit == fname, ], chi)
  line <- sprintf("  %-10s chi2(3): x3 package %.3f, reference %.3f; x4 package %.3f, reference %.3f", fname, a3[1], a3[2], a4[1], a4[2])
  if (grepl("cluster", fname)) {
    f3 <- rate(sz[sz$fit == fname, ], ff); f4 <- rate(sz4[sz4$fit == fname, ], ff)
    line <- paste0(line, sprintf("; W/3 against F(3, 39): x3 %.3f, %.3f; x4 %.3f, %.3f", f3[1], f3[2], f4[1], f4[2]))
  }
  cat(line, "\n")
}
validation_lib_check("Script 34")
if (any(!same)) stop(sum(!same), " interval indicators disagree or are missing.")
if (any(!sz$agree)) stop(sum(!sz$agree), " size statistics disagree or are missing.")
if (any(!sz4$agree)) stop(sum(!sz4$agree), " x4 size statistics disagree or are missing.")
