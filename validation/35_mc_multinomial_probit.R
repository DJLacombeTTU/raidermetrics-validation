# 35_mc_multinomial_probit.R
#
# Monte Carlo interval indicators and test sizes for the multinomial regression
# analysis (MULTINOMIAL_SPEC.md, Section 4, Monte Carlo), design B: the
# independent-errors multinomial probit, with its weighted variant; the probit
# fits (phase M3p). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/35_mc_multinomial_probit.R
#
# 500 replications. Replication r draws the design (x1, x2, f1, cluster_id)
# from the data-generating process of 00_simulate_data.R with seed
# 34261027 + r, with simulate() copied line for line from
# 34_coverage_mc_multinomial.R (itself from 25_coverage_mc_ordinal.R). Then,
# from the same random stream:
#   a, e       standard normals, a 40 x 4 matrix (one per cluster and outcome)
#              and an n x 4 matrix, and eps = sqrt(0.3) a_g + sqrt(0.7) e: the
#              cluster copula applied to each outcome's U = Phi(eps) separately,
#              so each eps_ij is exactly standard normal, independent across
#              outcomes within a row and correlated within clusters
#   v, w       v standard normal, w = 1 / (0.1 + 0.8 plogis(-x1 + 0.5 v)), as
#              in 07_simulate_pweights.R
#   y          the outcome j with the largest x' b_j + eps_ij (Car = 1 the base)
# The true values (MD7): x2's coefficients zero in every equation (test (a)
# on x2 is a true null) and Train's slopes equal to Bus's (test (b) for Bus
# and Train is a true null); the other slopes design A's times sqrt(6) / pi:
#   slopes (x1, x2, Middle, High)  Bus and Train  0.50, 0, 0.30, 0.60
#                                  Walk           0.80, 0, -0.30, 0.40
#   (times sqrt(6) / pi); the intercepts solved before any draw, on the
#   covariates of validation/data/sim_ols_pw.csv, so that the mean
#   probabilities are 0.40, 0.25, 0.20 and 0.15, by script 29's fixed point
#   with the reference's probabilities.
# In each replication, five fits (OIM, robust and clustered unweighted;
# robust and clustered with w), each giving 95% intervals for the 15
# coefficients and the 16 AMEs (four terms on four outcomes), twice:
#   package    mnreg_fit(link = "probit") from this repository's R/ (loaded
#              with pkgload)
#   reference  script 32's probit method by the composite Gauss-Legendre rule
#              (MD4: 20 nodes per unit panel on [-14, 14 + max(0, -min D)]),
#              sharing no rule or code with the package and copied from script
#              32: Newton steps from the logit's estimates (VGAM::vglm at
#              epsilon = 1e-14) times sqrt(6) / pi until g'H^-1 g < 1e-24, the
#              gradient asserted below 1e-9; the observed information; the
#              sandwich by hand with n/(n - 1) and G/(G - 1); the AMEs and their
#              Jacobian from the derivative integrals; tests (a) (x1, x2, f1)
#              and (b) (six pairs), Wald with the fit's variance and, under
#              unweighted OIM, LR against the restricted fits theta = A phi.
#              On every 25th replication its unweighted fit is recomputed by
#              stats::integrate() (script 32's integrate() reference) at the
#              Gauss-Legendre estimate: the log likelihood, score, information
#              and AMEs with their Jacobian, reported only.
# Targets: the true coefficients; for an AME, the sample AME at the true
# parameters given that replication's X (weighted by w in the weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, 77,500 in all (500 x 5 fits x 31
# quantities), and on every test statistic under the decision rule. A
# rejected, unconverged or failed fit is counted, by implementation; a
# package failure where the reference succeeds is a failure. Reported only:
# nominal coverage; the size of test (a) on x2 and test (b) on Bus and Train,
# by SE type (LR under unweighted OIM, Wald otherwise, the clustered Wald also
# as W/q against F(q, G - 1)); the run time.
#
# The replications run in RAIDERMETRICS_MC_WORKERS worker processes (default
# 16; base R's parallel package). Each replication sets its own seed, so the
# results do not depend on the number of workers. Each worker runs the
# namespace check (validation_lib_check()) before returning.
#
# Writes  validation/output/35_mc_multinomial_probit_indicators.csv  one row per
#           replication, fit and quantity
#         validation/output/35_mc_multinomial_probit_summary.csv     coverage rates
#         validation/output/35_mc_multinomial_probit_fits.csv        per package fit:
#           iterations and the separation diagnostics
#         validation/output/35_mc_multinomial_probit_tests.csv       per replication
#           and fit: the two tests from both implementations
#         validation/output/35_mc_multinomial_probit_int_check.csv   the
#           integrate() check, per checked replication
# All with LF line endings, in the folder named by RAIDERMETRICS_REF_DIR
# instead when it is set (a rerun, which leaves the committed files
# untouched). RAIDERMETRICS_MC_REPS runs fewer replications, for timing
# only; the outputs then go to a temporary folder.
# Validation-only dependencies (not in DESCRIPTION): pkgload and VGAM, from
# the R validation library at the versions in validation/r_validation_packages.csv.

source("validation/r_validation_lib.R")
validation_lib_use("Script 35", c("VGAM"))
suppressPackageStartupMessages(library(VGAM))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

n_reps <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
n_workers <- as.integer(Sys.getenv("RAIDERMETRICS_MC_WORKERS", "16"))
base_seed <- 34261027
level <- 0.95
J <- 4
int_every <- if (n_reps == 500) 25 else n_reps
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (n_reps != 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
labs <- c("1", "2", "3", "4")
cols <- c("_cons", "x1", "x2", "2.f1", "3.f1")
coef_names <- as.vector(t(outer(labs[-1], cols, paste, sep = ":")))
ame_names <- as.vector(t(outer(c("x1", "x2", "2.f1", "3.f1"), 1:J, function(t, j) paste0(t, ":out", j))))
z_crit <- qnorm(1 - (1 - level) / 2)
test_names <- c("a:x1", "a:x2", "a:f1", "b:1&2", "b:1&3", "b:1&4", "b:2&3", "b:2&4", "b:3&4")

# No seed of this design overlaps an earlier script's (MULTINOMIAL_SPEC.md,
# Section 4, seed blocks)
seeds <- base_seed + seq_len(500)
stopifnot(min(seeds) > 33761027 + 500, max(seeds) < 35261027)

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

# The copy must reproduce the committed simulated data exactly
committed <- read.csv("validation/data/sim_ols.csv")
check <- simulate(20261027)
stopifnot(identical(check$y, committed$y), identical(check$x1, committed$x1), identical(check$x2, committed$x2),
          identical(as.character(check$f1), committed$f1), identical(check$cluster_id, committed$cluster_id))
cat("simulate(20261027) reproduces validation/data/sim_ols.csv exactly\n")

# ---- The reference: script 32's probit method (copied). It reads the
# replication's X, yp, n and kp as globals, as in script 32.
B_of <- function(th, base) { B <- matrix(0, kp, J); B[, -base] <- matrix(th, kp); B }
stata_names <- function(base) as.vector(t(outer(labs[-base], cols, paste, sep = ":")))
int1 <- function(f, scale = 1) {
  for (at in c(0, 1e-16, 1e-15, 1e-14, 1e-13) * scale) {
    r <- tryCatch(integrate(f, -Inf, Inf, rel.tol = 1e-12, abs.tol = at, subdivisions = 2000L)$value, error = function(e) NULL)
    if (!is.null(r)) return(r)
  }
  stop("integrate() failed at every tolerance")
}
# P, g (m) and H (m x m) in the differences D for one row and outcome
pr_row_int <- function(D, need_H = TRUE) {
  m <- length(D)
  P <- int1(function(z) { r <- dnorm(z); for (dm in D) r <- r * pnorm(z + dm); r })
  g <- vapply(1:m, function(a) int1(function(z) { r <- dnorm(z) * dnorm(z + D[a]); for (l in setdiff(1:m, a)) r <- r * pnorm(z + D[l]); r }, P), 0)
  H <- NULL
  if (need_H) {
    H <- matrix(0, m, m)
    for (a in 1:m) {
      H[a, a] <- int1(function(z) { r <- -dnorm(z) * (z + D[a]) * dnorm(z + D[a]); for (l in setdiff(1:m, a)) r <- r * pnorm(z + D[l]); r }, P)
      if (a < m) for (b in (a + 1):m)
        H[a, b] <- H[b, a] <- int1(function(z) { r <- dnorm(z) * dnorm(z + D[a]) * dnorm(z + D[b]); for (l in setdiff(1:m, c(a, b))) r <- r * pnorm(z + D[l]); r }, P)
    }
  }
  list(P = P, g = g, H = H)
}
# The same by the composite Gauss-Legendre rule, vectorized over rows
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
# For outcome j of every row: P, g, H, via the chosen rule
pr_outcome <- function(B, Xm, j, rule, need_H = TRUE) {
  E <- Xm %*% B; Dmat <- E[, j] - E[, -j, drop = FALSE]
  if (rule == "gl") return(pr_rows_gl(Dmat, need_H))
  rs <- lapply(seq_len(nrow(Dmat)), function(i) pr_row_int(Dmat[i, ], need_H))
  list(P = vapply(rs, `[[`, 0, "P"), g = t(vapply(rs, `[[`, numeric(J - 1), "g")),
       H = if (need_H) aperm(simplify2array(lapply(rs, `[[`, "H")), c(3, 1, 2)) else NULL)
}
# d D_m / d theta for outcome j: rows m != j; theta stacks the non-base columns
dD <- function(Xm, j, base) {
  eqs <- setdiff(1:J, base); others <- setdiff(1:J, j)
  lapply(seq_along(others), function(a) do.call(cbind, lapply(eqs, function(r) Xm * ((r == j) - (r == others[a])))))
}
pr_parts <- function(th, base, w, rule, Xm = X, A = NULL) {
  B <- B_of(th, base); q <- length(th)
  S <- matrix(0, n, q); H <- matrix(0, q, q); ll <- 0
  for (j in 1:J) {
    rows <- which(yp == j); if (!length(rows)) next
    o <- pr_outcome(B, Xm[rows, , drop = FALSE], j, rule)
    M <- dD(Xm[rows, , drop = FALSE], j, base)
    ll <- ll + sum(w[rows] * log(o$P))
    s <- o$g / o$P
    for (a in seq_along(M)) S[rows, ] <- S[rows, ] + w[rows] * s[, a] * M[[a]]
    for (a in seq_along(M)) for (b in seq_along(M)) {
      hab <- o$H[, a, b] / o$P - s[, a] * s[, b]
      H <- H - crossprod(M[[a]], w[rows] * hab * M[[b]])
    }
  }
  if (!is.null(A)) list(ll = ll, S = S %*% A, g = colSums(S %*% A), H = t(A) %*% H %*% A)
  else list(ll = ll, S = S, g = colSums(S), H = H)
}
# Newton in phi, theta = A phi (A = identity unless constrained), by the rules
# in turn (here the Gauss-Legendre rule alone) to g'H^-1 g < 1e-24
pr_fit <- function(phi, base, w, Xm = X, A = diag(length(phi)), rules = "gl") {
  it <- setNames(numeric(length(rules)), rules)
  for (rule in rules) repeat {
    p <- pr_parts(drop(A %*% phi), base, w, rule, Xm, A)
    d <- solve(p$H, p$g)
    if (sum(p$g * d) < 1e-24 || it[rule] >= 50) break
    l0 <- p$ll; t <- 1
    repeat { if (rule == "int" || pr_parts_ll(drop(A %*% (phi + t * d)), base, w, Xm) >= l0 - 1e-12 * abs(l0) || t < 1e-8) break; t <- t / 2 }
    phi <- phi + t * d; it[rule] <- it[rule] + 1
  }
  list(phi = phi, th = drop(A %*% phi), parts = p, iter = it)
}
pr_parts_ll <- function(th, base, w, Xm) {
  B <- B_of(th, base); ll <- 0
  for (j in 1:J) { rows <- which(yp == j); o <- pr_outcome(B, Xm[rows, , drop = FALSE], j, "gl", need_H = FALSE); ll <- ll + sum(w[rows] * log(o$P)) }
  ll
}
# Margins for the probit: P and its theta derivatives for every outcome, and
# the derivatives in x with their Jacobians
pr_fun_rule <- function(rule) function(B, Xm, base, deriv_x = integer(0)) {
  eqs <- setdiff(1:J, base); q <- (J - 1) * kp
  P <- matrix(0, nrow(Xm), J); dP <- vector("list", J); dx <- vector("list", J); dxth <- vector("list", J)
  for (j in 1:J) {
    o <- pr_outcome(B, Xm, j, rule, need_H = length(deriv_x) > 0)
    M <- dD(Xm, j, base); others <- setdiff(1:J, j)
    P[, j] <- o$P
    dP[[j]] <- Reduce(`+`, lapply(seq_along(M), function(a) o$g[, a] * M[[a]]))
    if (length(deriv_x)) {
      dx[[j]] <- setNames(lapply(deriv_x, function(v) drop(o$g %*% (B[v, j] - B[v, others]))), deriv_x)
      dxth[[j]] <- setNames(lapply(deriv_x, function(v) {
        acc <- matrix(0, nrow(Xm), q)
        for (a in seq_along(others)) {
          coef_a <- B[v, j] - B[v, others[a]]
          for (l in seq_along(others)) acc <- acc + coef_a * o$H[, a, l] * M[[l]]
          ev <- do.call(cbind, lapply(eqs, function(r) { e <- matrix(0, nrow(Xm), kp); e[, v] <- (r == j) - (r == others[a]); e }))
          acc <- acc + o$g[, a] * ev
        }
        acc
      }), deriv_x)
    }
  }
  list(P = P, dP = dP, dx = dx, dxth = dxth)
}
# The AMEs (x1, x2 derivatives; 2.f1, 3.f1 discrete changes) and their Jacobian
level_X <- function(Xm, l) { Xm[, 4:5] <- 0; if (l > 1) Xm[, 2 + l] <- 1; Xm }
ames_all <- function(link_fun, th, base, w) {
  W <- sum(w); B <- B_of(th, base)
  out <- list(); jac <- list()
  a <- link_fun(B, X, base, deriv_x = c(2, 3))
  for (v in c(2, 3)) for (j in 1:J) {
    nm <- sprintf("%s:out%d", cols[v], j)
    out[[nm]] <- sum(w * a$dx[[j]][[as.character(v)]]) / W
    jac[[nm]] <- colSums(w * a$dxth[[j]][[as.character(v)]]) / W
  }
  pl <- lapply(1:3, function(l) link_fun(B, level_X(X, l), base))
  for (l in 2:3) for (j in 1:J) {
    nm <- sprintf("%d.f1:out%d", l, j)
    out[[nm]] <- sum(w * (pl[[l]]$P[, j] - pl[[1]]$P[, j])) / W
    jac[[nm]] <- colSums(w * (pl[[l]]$dP[[j]] - pl[[1]]$dP[[j]])) / W
  }
  list(est = unlist(out)[ame_names], J = do.call(rbind, jac)[ame_names, ])
}
# The tests: Wald; and the restricted parameterizations of the LR tests
wald <- function(th, V, R) { rb <- R %*% th; drop(t(rb) %*% solve(R %*% V %*% t(R), rb)) }
pair_R <- function(names_, a, b, base) {
  t(sapply(c("x1", "x2", "2.f1", "3.f1"), function(s) { r <- numeric(length(names_))
    if (labs[a] != labs[base]) r[names_ == paste0(labs[a], ":", s)] <- 1
    if (labs[b] != labs[base]) r[names_ == paste0(labs[b], ":", s)] <- -1
    r }))
}
# Constraint matrix A (theta = A phi) for combining outcomes a and b (base 1)
pair_A <- function(a, b, base = 1) {
  nm <- stata_names(base); keep <- rep(TRUE, length(nm)); A <- diag(length(nm))
  slopes <- c("x1", "x2", "2.f1", "3.f1")
  for (s in slopes) {
    ib <- which(nm == paste0(labs[b], ":", s))
    if (a == base) { keep[ib] <- FALSE }
    else { ia <- which(nm == paste0(labs[a], ":", s)); A[ib, ] <- A[ia, ]; keep[ib] <- FALSE }
  }
  A[, keep, drop = FALSE]
}
# The logit start (as script 34's ref_fit()), scaled by sqrt(6) / pi
vglm_theta <- function(f) as.vector(matrix(coef(f), ncol = J - 1, byrow = TRUE))
logit_start <- function(d, w) {
  dd <- cbind(d, w_ = w)
  dd$y <- factor(dd$y, levels = 1:J)
  f <- vglm(y ~ x1 + x2 + f1, multinomial(refLevel = 1), data = dd, weights = w_, control = vglm.control(epsilon = 1e-14, maxit = 100))
  vglm_theta(f) * sqrt(6) / pi
}

# ---- The true values: intercepts solved on sim_ols_pw's covariates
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
cat(sprintf("intercepts: %.10f %.10f %.10f (%d iterations); mean probabilities %s\n", a[1], a[2], a[3], it,
            paste(sprintf("%.12f", mean_probs(a)), collapse = " ")))
cat("true coefficients (equations Bus, Train, Walk; _cons, x1, x2, 2.f1, 3.f1):\n")
print(round(B_true[, -1], 10))

# One replication's data: the design, then the errors, the weights and the outcome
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

# The sample AMEs at the true parameters, given X, with weights wv
true_ames <- function(wv) {
  W <- sum(wv)
  out <- c()
  for (j in 1:J) {
    o <- pr_outcome(B_true, X, j, "gl", need_H = FALSE)
    for (v in 2:3) out[sprintf("%s:out%d", cols[v], j)] <- sum(wv * drop(o$g %*% (B_true[v, j] - B_true[v, -j]))) / W
  }
  for (l in 2:3) for (j in 1:J) {
    out[sprintf("%d.f1:out%d", l, j)] <- sum(wv * (pr_outcome(B_true, level_X(X, l), j, "gl", need_H = FALSE)$P -
                                                     pr_outcome(B_true, level_X(X, 1), j, "gl", need_H = FALSE)$P)) / W
  }
  out[ame_names]
}

# ---- Package: coefficient and AME intervals and the two tests from mnreg_fit()
package_fit <- function(d, se, weighted) {
  fit <- tryCatch(
    mnreg_fit(d, "y", c("x1", "x2"), "f1", link = "probit", seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (weighted) "w", ciWidth = 100 * level),
    raidermetrics_reject = function(e) e, error = function(e) e)
  if (inherits(fit, "raidermetrics_reject")) return(list(rejected = fit$code))
  if (inherits(fit, "error")) return(list(rejected = paste("error:", conditionMessage(fit))))
  cf <- fit$coefs[!fit$coefs$omitted, ]
  tk <- c(intercept = "_cons", "cov:x1" = "x1", "cov:x2" = "x2", "fac:2:f1:Middle income" = "2.f1", "fac:2:f1:High income" = "3.f1")
  names_cf <- paste0(fit$fit$categories[cf$outcome], ":", tk[cf$term_key])
  am <- fit$ame[!fit$ame$omitted, ]
  names_am <- paste0(tk[am$term_key], ":out", am$outcome)
  ci <- rbind(cbind(cf$lower, cf$upper)[match(coef_names, names_cf), ], cbind(am$lower, am$upper)[match(ame_names, names_am), ])
  s <- fit$fit$separation
  list(rejected = NA_character_, ci = ci, test_type = fit$fit$test_type, G = fit$fit$n_clusters,
       tests = c(setNames(fit$pred_tests$chi2, paste0("a:", fit$pred_tests$variable)),
                 setNames(fit$combine_tests$chi2, paste0("b:", fit$combine_tests$label_a, "&", fit$combine_tests$label_b))),
       test_df = c(setNames(fit$pred_tests$df, paste0("a:", fit$pred_tests$variable)),
                   setNames(fit$combine_tests$df, paste0("b:", fit$combine_tests$label_a, "&", fit$combine_tests$label_b))),
       diag = data.frame(iterations = fit$fit$iterations, criterion = fit$fit$criterion, n_boundary = s$n_boundary,
                         min_log_min = s$min_log_min, rise = s$rise, kappa_max = s$kappa_max, min_rel_info = s$min_rel_info,
                         min_eigen = fit$fit$min_eigen))
}

# ---- Reference: the five fits from two estimations (unweighted and weighted)
reference_all <- function(d) {
  G <- length(unique(d$cluster_id))
  out <- list()
  for (wt in c(FALSE, TRUE)) {
    w <- if (wt) d$w else rep(1, n)
    pf <- pr_fit(logit_start(d, w), 1, w)
    p <- pf$parts
    th <- pf$th
    stopifnot(max(abs(p$g)) < 1e-9)
    Vo <- solve(p$H)
    V <- list(oim = Vo, robust = Vo %*% crossprod(p$S) %*% Vo * n / (n - 1),
              cluster = Vo %*% crossprod(rowsum(p$S, d$cluster_id)) %*% Vo * G / (G - 1))
    m <- ames_all(pr_fun_rule("gl"), th, 1, w)
    nm <- stata_names(1)
    sel <- function(cc) diag(length(th))[as.vector(outer(cc, (0:(J - 2)) * kp, "+")), , drop = FALSE]
    for (se in if (wt) c("robust", "cluster") else c("oim", "robust", "cluster")) {
      Vs <- V[[se]]
      sb <- sqrt(diag(Vs)); sa <- sqrt(diag(m$J %*% Vs %*% t(m$J)))
      ci <- rbind(cbind(th - z_crit * sb, th + z_crit * sb), cbind(m$est - z_crit * sa, m$est + z_crit * sa))
      tests <- c("a:x1" = wald(th, Vs, sel(2)), "a:x2" = wald(th, Vs, sel(3)), "a:f1" = wald(th, Vs, sel(4:5)))
      for (a in 1:3) for (b in (a + 1):4) tests[paste0("b:", a, "&", b)] <- wald(th, Vs, pair_R(nm, a, b, 1))
      if (se == "oim" && !wt) {
        for (v in c("x1", "x2", "f1")) {
          keepc <- if (v == "f1") 1:3 else setdiff(1:kp, match(v, colnames(X)))
          A <- diag(length(th))[, rep(1:kp %in% keepc, J - 1), drop = FALSE]
          fr <- pr_fit(drop(t(A) %*% th), 1, w, X, A)
          stopifnot(max(abs(fr$parts$g)) < 1e-9)
          tests[paste0("a:", v)] <- 2 * (p$ll - fr$parts$ll)
        }
        for (a in 1:3) for (b in (a + 1):4) {
          A <- pair_A(a, b)
          fc <- pr_fit(drop(qr.solve(A, th)), 1, w, X, A)
          stopifnot(max(abs(fc$parts$g)) < 1e-9)
          tests[paste0("b:", a, "&", b)] <- 2 * (p$ll - fc$parts$ll)
        }
      }
      out[[paste0(if (wt) "pw_" else "", se)]] <- list(ci = ci, tests = tests, th = th)
    }
    if (!wt) out$unw <- list(th = th, parts = p, ames = m, iter = pf$iter)
  }
  out
}

# The integrate() check at the Gauss-Legendre estimate (reported only)
int_check <- function(ref) {
  u <- ref$unw
  w <- rep(1, n)
  pi_ <- pr_parts(u$th, 1, w, "int")
  mi <- ames_all(pr_fun_rule("int"), u$th, 1, w)
  rel <- function(a, b) max(abs(a - b)) / max(abs(b))
  c(ll_rel = abs(u$parts$ll / pi_$ll - 1), score_int_maxabs = max(abs(pi_$g)), information_rel = rel(u$parts$H, pi_$H),
    se_rel = max(abs(sqrt(diag(solve(u$parts$H))) / sqrt(diag(solve(pi_$H))) - 1)),
    ame_rel = rel(u$ames$est, mi$est), ame_jacobian_rel = rel(u$ames$J, mi$J))
}

fits <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
             pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))

# One replication, in a worker: everything it writes
run_replication <- function(r) {
  t0 <- Sys.time()
  d <- replicate_data(base_seed + r)
  X <<- model.matrix(~ x1 + x2 + f1, d)
  yp <<- d$y
  n <<- nrow(d)
  ref <- tryCatch(reference_all(d), error = function(e) e)
  ref_failed <- inherits(ref, "error")
  t_ref <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  per <- list(); dg <- list(); ts <- list(); failures <- list()
  t1 <- Sys.time()
  for (fname in names(fits)) {
    se <- fits[[fname]][1]
    weighted <- as.logical(fits[[fname]][2])
    truth <- c(theta_true, true_ames(if (weighted) d$w else rep(1, n)))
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
    ts[[length(ts) + 1]] <- data.frame(replication = r, fit = fname, test = test_names,
      test_type = if (ok) p$test_type else NA_character_,
      package_chi2 = if (ok) unname(p$tests[test_names]) else NA_real_,
      reference_chi2 = if (!ref_failed) unname(ref[[fname]]$tests[test_names]) else NA_real_,
      df = if (ok) unname(p$test_df[test_names]) else NA_integer_, n_clusters = if (ok) p$G else NA_integer_)
  }
  t_pkg <- as.numeric(difftime(Sys.time(), t1, units = "secs"))
  ic <- NULL
  if (r %% int_every == 0 && !ref_failed) ic <- cbind(data.frame(replication = r), t(int_check(ref)))
  list(ind = do.call(rbind, per), diag = do.call(rbind, dg), tests = do.call(rbind, ts),
       failures = if (length(failures)) do.call(rbind, failures) else NULL, int = ic,
       time = data.frame(replication = r, reference_s = t_ref, package_s = t_pkg,
                         total_s = as.numeric(difftime(Sys.time(), t0, units = "secs")),
                         ref_iter_gl = if (ref_failed) NA_real_ else unname(ref$unw$iter["gl"])))
}

# ---- The replications, in worker processes
started <- Sys.time()
cl <- parallel::makeCluster(min(n_workers, n_reps))
parallel::clusterCall(cl, setwd, getwd())
parallel::clusterEvalQ(cl, {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 35 worker", c("VGAM"))
  suppressPackageStartupMessages(library(VGAM))
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
  NULL
})
parallel::clusterExport(cl, c("J", "labs", "cols", "coef_names", "ame_names", "z_crit", "test_names", "level", "base_seed",
                              "int_every", "simulate", "B_of", "stata_names", "int1", "pr_row_int", "gl20", "gl_rule",
                              "pr_rows_gl", "pr_outcome", "dD", "pr_parts", "pr_fit", "pr_parts_ll", "pr_fun_rule",
                              "level_X", "ames_all", "wald", "pair_R", "pair_A", "vglm_theta", "logit_start", "B_true",
                              "theta_true", "replicate_data", "true_ames", "package_fit", "reference_all", "int_check",
                              "fits", "run_replication", "kp"))
res <- parallel::parLapplyLB(cl, seq_len(n_reps), function(r) run_replication(r))
worker_checks <- parallel::clusterEvalQ(cl, {
  ok <- tryCatch({ capture.output(validation_lib_check("Script 35 worker")); TRUE }, error = function(e) conditionMessage(e))
  ok
})
parallel::stopCluster(cl)
elapsed <- as.numeric(difftime(Sys.time(), started, units = "mins"))
if (!all(vapply(worker_checks, isTRUE, TRUE))) stop("a worker's namespace check failed: ", paste(unlist(worker_checks), collapse = "; "))
cat(sprintf("namespace check passed in all %d workers\n", length(worker_checks)))

ind <- do.call(rbind, lapply(res, `[[`, "ind"))
rownames(ind) <- NULL
dg <- do.call(rbind, lapply(res, `[[`, "diag"))
ts <- do.call(rbind, lapply(res, `[[`, "tests"))
ic <- do.call(rbind, lapply(res, `[[`, "int"))
tm <- do.call(rbind, lapply(res, `[[`, "time"))
fl <- do.call(rbind, lapply(res, `[[`, "failures"))
if (is.null(fl)) fl <- data.frame(replication = integer(0), fit = character(0), package = character(0), reference = character(0))
cat(sprintf("elapsed: %.1f minutes with %d workers; per replication (seconds, in a worker): reference median %.1f, package median %.1f (all five fits), total median %.1f\n\n",
            elapsed, min(n_workers, n_reps), median(tm$reference_s), median(tm$package_s), median(tm$total_s)))

write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
summary <- aggregate(cbind(package = package_covers, reference = reference_covers) ~ fit + quantity + term, data = ind, FUN = mean)
# The decision rule on the statistics: relative 1e-6, or absolute 1e-8 below 1e-6
ts$agree <- !is.na(ts$package_chi2) & !is.na(ts$reference_chi2) &
  (abs(ts$package_chi2 - ts$reference_chi2) <= 1e-6 * abs(ts$reference_chi2) |
     (abs(ts$reference_chi2) < 1e-6 & abs(ts$package_chi2 - ts$reference_chi2) <= 1e-8))
fmt <- function(x) { for (v in names(x)) if (is.double(x[[v]])) x[[v]] <- sprintf("%.17g", x[[v]]); x }
write_csv_lf(fmt(ind), file.path(out_dir, "35_mc_multinomial_probit_indicators.csv"))
write_csv_lf(fmt(summary), file.path(out_dir, "35_mc_multinomial_probit_summary.csv"))
write_csv_lf(fmt(dg), file.path(out_dir, "35_mc_multinomial_probit_fits.csv"))
write_csv_lf(fmt(ts), file.path(out_dir, "35_mc_multinomial_probit_tests.csv"))
if (!is.null(ic)) write_csv_lf(fmt(ic), file.path(out_dir, "35_mc_multinomial_probit_int_check.csv"))

# The pass condition and the reports
same <- !is.na(ind$package_covers) & !is.na(ind$reference_covers) & ind$package_covers == ind$reference_covers
cat(sprintf("interval indicators: %d, agreeing %d, disagreeing or missing %d\n", nrow(ind), sum(same), sum(!same)))
cat(sprintf("largest interval-bound difference, package against reference: %.3g\n",
            max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)), na.rm = TRUE)))
cat(sprintf("test statistics (judged): %d of %d agree, largest relative difference %.3g\n", sum(ts$agree), nrow(ts),
            max(abs(ts$package_chi2 / ts$reference_chi2 - 1), na.rm = TRUE)))
cat("failed or rejected fits: package", sum(fl$package != "ok"), ", reference", sum(fl$reference != "ok"), "\n")
if (nrow(fl)) print(fl)
cat("\nnominal coverage of the 95% intervals (reported only), range across terms:\n")
for (fname in names(fits)) for (qq in c("coefficient", "ame")) {
  s <- summary[summary$fit == fname & summary$quantity == qq, ]
  cat(sprintf("  %-10s %-11s package %.3f to %.3f; reference %.3f to %.3f\n", fname, qq, min(s$package), max(s$package),
              min(s$reference), max(s$reference)))
}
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
if (!is.null(ic)) cat(sprintf("\nintegrate() check of the Gauss-Legendre reference (%d replications, reported only): ll %.3g, score under integrate() %.3g, information %.3g, OIM SEs %.3g, AMEs %.3g, AME Jacobian %.3g\n",
                              nrow(ic), max(ic$ll_rel), max(ic$score_int_maxabs), max(ic$information_rel), max(ic$se_rel),
                              max(ic$ame_rel), max(ic$ame_jacobian_rel)))
validation_lib_check("Script 35")
if (any(!same)) stop(sum(!same), " interval indicators disagree or are missing.")
if (any(!ts$agree)) stop(sum(!ts$agree), " test statistics disagree or are missing.")
