# 32_r_multinomial_reference.R
#
# The R references for the multinomial regression analysis
# (MULTINOMIAL_SPEC.md, Section 4, "The reference grid"), on
# validation/data/sim_multinomial.csv: mode on x1, x2 and f1, logit and
# probit, for OIM, robust, clustered, weighted robust and weighted clustered
# SEs, with the base outcome Car (the first category); and with base Train for
# the logit's OIM and clustered cases and the probit's OIM case.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/32_r_multinomial_reference.R
#
# Writes r_mnreg_<link>_<case>_<base>.rds in validation/reference, or in the
# folder named by RAIDERMETRICS_REF_DIR when it is set (a dry run or a
# verification). It stops if any of its files exists there (CLAUDE.md, hard
# rule 1). Also writes validation/output/32_r_multinomial_reference.csv: the
# cross-checks, reported and not judged; in that folder too when
# RAIDERMETRICS_REF_DIR is set.
#
# Validation-only dependencies (not in DESCRIPTION): VGAM, sandwich,
# marginaleffects, numDeriv and haven from the R validation library at the
# versions in validation/r_validation_packages.csv, and nnet (a recommended
# package, R's own library). The loaded namespaces are checked at the end
# (validation_lib_check()).
#
# The logit (MULTINOMIAL_SPEC.md, Section 2):
#   estimates: VGAM::vglm(mode ~ x1 + x2 + f1, multinomial(refLevel = base),
#     epsilon = 1e-14), then Newton steps with the analytic observed
#     information until g'H^-1 g < 1e-24 (none may be needed); the gradient of
#     the log likelihood is asserted below 1e-10 in every element;
#   OIM: the inverse analytic information, checked against vcov(vglm) (the
#     expected information, equal for the logit);
#   robust: sandwich::sandwich(fit) x n/(n - 1); clustered:
#     sandwich::vcovCL(fit, cluster = ~ cluster_id, type = "HC0") (its default
#     cadjust, G/(G - 1)). sandwich has no methods for vglm, so the script
#     defines estfun.vglm (the analytic scores) and bread.vglm (n times the
#     inverse information); both sandwiches are checked against the same
#     sandwich computed by hand;
#   AMEs, MEMs (factor indicators at their weighted proportions) and
#     predictive margins by formula, with analytic Jacobians, checked against
#     numDeriv's Richardson Jacobian of the same formulas; relative risk
#     ratios exp(b), SE exp(b) se;
#   cross-check, reported only: marginaleffects (avg_slopes and
#     avg_predictions, numderiv = "richardson") on nnet::multinom at
#     reltol = 1e-16, which marginaleffects supports (it does not support
#     vglm), with the reference's variance matrix.
# The probit (MULTINOMIAL_SPEC.md, MD4):
#   every probability and derivative integral by stats::integrate(),
#   rel.tol = 1e-12 (a derivative integrand can change sign, so its integral
#   has an absolute floor of at most 1e-13 times the row's probability); the
#   estimates by Newton steps on a composite Gauss-Legendre rule from the
#   logit's estimates scaled by sqrt(6)/pi, then Newton steps with the
#   integrate() score and observed information until g'H^-1 g < 1e-24; the
#   gradient asserted below 1e-10;
#   the same quantities as the logit (no relative risk ratios), with analytic
#   Jacobians from the integrate() derivative integrals;
#   the Gauss-Legendre version (20 nodes per unit panel on
#   [-14, 14 + max(0, -min D)]) recomputes every quantity at the integrate()
#   estimate and is compared with it (reported in the CSV), so that the Monte
#   Carlo can rely on it.
# Both links: the null log likelihood is the closed form sum W_j ln(W_j / W);
# the model test is LR under OIM and Wald otherwise, on 12 df; the test of
# each predictor across every equation (x1, x2, f1) and of combining each
# pair of outcomes (6 pairs), Wald with the case's variance and, under
# unweighted OIM, LR against the refit without the predictor and against the
# fit with the pair's slopes constrained equal (VGAM constraint matrices for
# the logit; a reparameterization for the probit).

source("validation/r_validation_lib.R")
validation_lib_use("Script 32", c("VGAM", "sandwich", "marginaleffects", "numDeriv", "haven"))
suppressPackageStartupMessages({ library(VGAM); library(sandwich) })

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
links <- c("logit", "probit")
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
outfiles <- c(as.vector(outer(links, cases, function(l, c) sprintf("r_mnreg_%s_%s_b1.rds", l, c))),
              "r_mnreg_logit_oim_b3.rds", "r_mnreg_logit_cluster_b3.rds", "r_mnreg_probit_oim_b3.rds")
exists_ <- file.exists(file.path(refdir, outfiles))
if (any(exists_)) stop("Reference files exist in ", refdir, ": ", paste(outfiles[exists_], collapse = ", "))

labs <- c("Car", "Bus", "Train", "Walk")
f1_levels <- c("Low income", "Middle income", "High income")
d <- read.csv("validation/data/sim_multinomial.csv")
stopifnot(nrow(d) == 2000)
d$mode <- factor(d$mode, levels = labs)
d$f1 <- factor(d$f1, levels = f1_levels)
n <- nrow(d); J <- 4; G <- length(unique(d$cluster_id))
X <- model.matrix(~ x1 + x2 + f1, d)
kp <- ncol(X)
cols <- c("_cons", "x1", "x2", "2.f1", "3.f1")
yp <- as.integer(d$mode)
Y <- outer(yp, 1:J, "==") * 1
started <- Sys.time()
checks <- list()
check <- function(link, case, quantity, value) checks[[length(checks) + 1]] <<- data.frame(link = link, case = case, quantity = quantity, value = value)

relmax <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
stata_names <- function(base) as.vector(t(outer(labs[-base], cols, paste, sep = ":")))
B_of <- function(th, base) { B <- matrix(0, kp, J); B[, -base] <- matrix(th, kp); B }

# ============================================================ the logit
lg_P <- function(B, Xm = X) { E <- Xm %*% B; E <- exp(E - apply(E, 1, max)); E / rowSums(E) }
lg_parts <- function(th, base, w, Xm = X) {
  B <- B_of(th, base); P <- lg_P(B, Xm); eqs <- setdiff(1:J, base); q <- length(th)
  S <- do.call(cbind, lapply(eqs, function(j) Xm * (w * (Y[, j] - P[, j]))))
  H <- matrix(0, q, q)
  for (a in seq_along(eqs)) for (b in seq_along(eqs)) {
    v <- w * P[, eqs[a]] * ((eqs[a] == eqs[b]) - P[, eqs[b]])
    H[(a - 1) * kp + 1:kp, (b - 1) * kp + 1:kp] <- crossprod(Xm, v * Xm)
  }
  list(ll = sum(w * log(rowSums(Y * P))), S = S, g = colSums(S), H = H)
}
lg_polish <- function(th, base, w) {
  steps <- 0
  repeat {
    p <- lg_parts(th, base, w); d <- solve(p$H, p$g)
    if (sum(p$g * d) < 1e-24 || steps >= 10) break
    th <- th + d; steps <- steps + 1
  }
  list(th = th, steps = steps, parts = p)
}
vglm_theta <- function(f) as.vector(matrix(coef(f), ncol = J - 1, byrow = TRUE))   # by equation, then term
fit_logit <- function(base, w) {
  f <- vglm(mode ~ x1 + x2 + f1, multinomial(refLevel = base), data = cbind(d, w_ = w), weights = w_,
            control = vglm.control(epsilon = 1e-14, maxit = 100))
  th0 <- vglm_theta(f)
  pol <- lg_polish(th0, base, w)
  list(fit = f, th = pol$th, steps = pol$steps, parts = pol$parts, vglm_gap = relmax(th0, pol$th))
}

# sandwich methods for vglm (the multinomial logit): the analytic scores and
# n times the inverse information. They read the base, the weights and the
# polished estimate of the fit in hand from .sw (set just before each call),
# because a vglm fit does not carry them in a documented slot
.sw <- new.env()
estfun.vglm <- function(x, ...) lg_parts(.sw$th, .sw$base, .sw$w)$S
bread.vglm <- function(x, ...) n * solve(lg_parts(.sw$th, .sw$base, .sw$w)$H)

# Margins by formula: AMEs (x1, x2 derivatives; 2.f1, 3.f1 discrete changes),
# MEMs at the weighted means, predictive margins by level of f1. Probabilities
# and their parameter derivatives come from pfun(B, Xm), which returns P
# (n x J) and dP[[j]] (n x q, d P_j / d theta) and, for derivatives in x,
# dPx[[j]][[v]] and its Jacobian; each link supplies its own.
level_X <- function(Xm, l) { Xm[, 4:5] <- 0; if (l > 1) Xm[, 2 + l] <- 1; Xm }
margins_all <- function(link_fun, th, base, w) {
  W <- sum(w); B <- B_of(th, base)
  out <- list(); jac <- list()
  # covariates x1 (column 2) and x2 (column 3)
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
  ame <- list(est = unlist(out), J = do.call(rbind, jac))
  # MEMs at the weighted means
  xb <- matrix(colSums(w * X) / W, 1)
  m <- link_fun(B, xb, base, deriv_x = c(2, 3)); ml <- lapply(1:3, function(l) link_fun(B, level_X(xb, l), base))
  out <- list(); jac <- list()
  for (v in c(2, 3)) for (j in 1:J) { nm <- sprintf("%s:out%d", cols[v], j); out[[nm]] <- m$dx[[j]][[as.character(v)]]; jac[[nm]] <- drop(m$dxth[[j]][[as.character(v)]]) }
  for (l in 2:3) for (j in 1:J) { nm <- sprintf("%d.f1:out%d", l, j); out[[nm]] <- ml[[l]]$P[1, j] - ml[[1]]$P[1, j]; jac[[nm]] <- drop(ml[[l]]$dP[[j]] - ml[[1]]$dP[[j]]) }
  mem <- list(est = unlist(out), J = do.call(rbind, jac), at = setNames(drop(xb), colnames(X)))
  # predictive margins
  out <- list(); jac <- list()
  for (l in 1:3) for (j in 1:J) { nm <- sprintf("%d.f1:out%d", l, j); out[[nm]] <- sum(w * pl[[l]]$P[, j]) / W; jac[[nm]] <- colSums(w * pl[[l]]$dP[[j]]) / W }
  pm <- list(est = unlist(out), J = do.call(rbind, jac))
  list(ame = ame, mem = mem, pm = pm)
}
lg_fun <- function(B, Xm, base, deriv_x = integer(0)) {
  P <- lg_P(B, Xm); eqs <- setdiff(1:J, base)
  dP <- lapply(1:J, function(j) do.call(cbind, lapply(eqs, function(r) Xm * (P[, j] * ((j == r) - P[, r])))))
  res <- list(P = P, dP = dP)
  if (length(deriv_x)) {
    res$dx <- lapply(1:J, function(j) setNames(lapply(deriv_x, function(v) P[, j] * (B[v, j] - drop(P %*% B[v, ]))), deriv_x))
    res$dxth <- lapply(1:J, function(j) setNames(lapply(deriv_x, function(v) {
      bbar <- drop(P %*% B[v, ])
      A <- (B[v, j] - bbar) * dP[[j]]
      C <- do.call(cbind, lapply(eqs, function(r) { e <- matrix(0, nrow(Xm), kp); e[, v] <- P[, j] * ((j == r) - P[, r]); e }))
      Dm <- Reduce(`+`, lapply(1:J, function(m) B[v, m] * dP[[m]]))
      A + C - P[, j] * Dm
    }), deriv_x))
  }
  res
}

# ============================================================ the probit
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
# Newton in phi, theta = A phi (A = identity unless constrained): Gauss-Legendre
# first, then integrate() to g'H^-1 g < 1e-24
pr_fit <- function(phi, base, w, Xm = X, A = diag(length(phi))) {
  it <- c(gl = 0, int = 0)
  for (rule in c("gl", "int")) repeat {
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

# ============================================================ tests
wald <- function(th, V, R) { rb <- R %*% th; s <- drop(t(rb) %*% solve(R %*% V %*% t(R), rb)); c(chi2 = s, df = nrow(R), p = pchisq(s, nrow(R), lower.tail = FALSE)) }
sel <- function(names_, terms) { R <- diag(length(names_))[sub("^[^:]*:", "", names_) %in% terms, , drop = FALSE]; R }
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
vglm_pair_constraints <- function(a, b, base = 1) {
  eq <- labs[-base]; M <- diag(J - 1)
  if (a == base) M <- M[, eq != labs[b], drop = FALSE]
  else { ia <- which(eq == labs[a]); ib <- which(eq == labs[b]); M[ib, ia] <- 1; M <- M[, -ib, drop = FALSE] }
  list("(Intercept)" = diag(J - 1), x1 = M, x2 = M, f1 = M)
}

# ============================================================ the fits
closed_ll0 <- function(w) { Wj <- tapply(w, d$mode, sum); sum(Wj * log(Wj / sum(w))) }
results <- list()
for (link in links) for (wt in c("unw", "w")) for (base in c(1, 3)) {
  if (base == 3 && wt == "w") next
  w <- if (wt == "w") d$w else rep(1, n)
  t0 <- Sys.time()
  lf <- fit_logit(base, w)
  if (link == "logit") {
    th <- lf$th; parts <- lf$parts
    check(link, paste(wt, base), "vglm_to_polished_rel", lf$vglm_gap)
    check(link, paste(wt, base), "polish_steps", lf$steps)
    check(link, paste(wt, base), "vglm_se_vs_inverse_information", relmax(as.vector(matrix(sqrt(diag(vcov(lf$fit))), ncol = J - 1, byrow = TRUE)), sqrt(diag(solve(parts$H)))))
    check(link, paste(wt, base), "vglm_loglik_vs_formula", abs(as.numeric(logLik(lf$fit)) / parts$ll - 1))
    fun <- lg_fun
  } else {
    phi0 <- lf$th * sqrt(6) / pi
    pf <- pr_fit(phi0, base, w)
    th <- pf$th; parts <- pf$parts
    check(link, paste(wt, base), "newton_iterations_gl", pf$iter["gl"])
    check(link, paste(wt, base), "newton_iterations_integrate", pf$iter["int"])
    fun <- pr_fun_rule("int")
  }
  stopifnot(max(abs(parts$g)) < 1e-10)
  Voim <- solve(parts$H)
  nm <- stata_names(base); names(th) <- nm
  ll0 <- closed_ll0(w)
  res <- list(th = th, parts = parts, Voim = Voim, ll0 = ll0, w = w, base = base, link = link, wt = wt)
  if (link == "logit") {
    .sw$th <- th; .sw$base <- base; .sw$w <- w
    res$Vrob <- sandwich::sandwich(lf$fit) * n / (n - 1)
    res$Vcl <- sandwich::vcovCL(lf$fit, cluster = d$cluster_id, type = "HC0")
    hand_r <- Voim %*% crossprod(parts$S) %*% Voim * n / (n - 1)
    Sg <- rowsum(parts$S, d$cluster_id); hand_c <- Voim %*% crossprod(Sg) %*% Voim * G / (G - 1)
    check(link, paste(wt, base), "sandwich_vs_hand", relmax(res$Vrob, hand_r))
    check(link, paste(wt, base), "vcovCL_vs_hand", relmax(res$Vcl, hand_c))
  } else {
    res$Vrob <- Voim %*% crossprod(parts$S) %*% Voim * n / (n - 1)
    Sg <- rowsum(parts$S, d$cluster_id); res$Vcl <- Voim %*% crossprod(Sg) %*% Voim * G / (G - 1)
  }
  res$margins <- margins_all(fun, th, base, w)
  if (link == "logit") {
    # numDeriv check of the analytic Jacobians
    mval <- function(t) { m <- margins_all(lg_fun, t, base, w); c(m$ame$est, m$mem$est, m$pm$est) }
    Jn <- numDeriv::jacobian(mval, th)
    Ja <- rbind(res$margins$ame$J, res$margins$mem$J, res$margins$pm$J)
    check(link, paste(wt, base), "margins_jacobian_vs_richardson", max(abs(Ja - Jn)) / max(abs(Jn)))
  } else {
    # The Gauss-Legendre version at the integrate() estimate
    pg <- pr_parts(th, base, w, "gl")
    check(link, paste(wt, base), "gl_ll_rel", abs(pg$ll / parts$ll - 1))
    check(link, paste(wt, base), "gl_score_maxabs", max(abs(pg$g - parts$g)))
    check(link, paste(wt, base), "gl_information_rel", relmax(pg$H, parts$H))
    mg <- margins_all(pr_fun_rule("gl"), th, base, w)
    for (fam in c("ame", "mem", "pm")) {
      check(link, paste(wt, base), paste0("gl_", fam, "_rel"), relmax(mg[[fam]]$est, res$margins[[fam]]$est))
      check(link, paste(wt, base), paste0("gl_", fam, "_jacobian_rel"), max(abs(mg[[fam]]$J - res$margins[[fam]]$J)) / max(abs(res$margins[[fam]]$J)))
    }
    res$gl <- list(parts = pg, margins = mg)
  }
  # LR tests (unweighted, base 1)
  if (wt == "unw" && base == 1) {
    lr <- list()
    for (v in c("x1", "x2", "f1")) {
      keepc <- if (v == "f1") 1:3 else setdiff(1:kp, match(v, colnames(X)))
      Xr <- X[, keepc, drop = FALSE]
      if (link == "logit") {
        fr <- vglm(as.formula(paste("mode ~", paste(setdiff(c("x1", "x2", "f1"), v), collapse = " + "))), multinomial(refLevel = 1), data = d,
                   control = vglm.control(epsilon = 1e-14, maxit = 100))
        llr <- as.numeric(logLik(fr))
      } else {
        A <- diag(length(th))[, rep(1:kp %in% keepc, J - 1), drop = FALSE]
        fr <- pr_fit(drop(t(A) %*% th), base, w, X, A); stopifnot(max(abs(fr$parts$g)) < 1e-10); llr <- fr$parts$ll
      }
      s <- 2 * (parts$ll - llr); df <- (J - 1) * (kp - length(keepc))
      lr[[v]] <- c(chi2 = s, df = df, p = pchisq(s, df, lower.tail = FALSE))
    }
    lrc <- list()
    for (a in 1:3) for (b in (a + 1):4) {
      key <- paste(labs[a], "&", labs[b])
      if (link == "logit") {
        fc <- vglm(mode ~ x1 + x2 + f1, multinomial(refLevel = 1), data = d, constraints = vglm_pair_constraints(a, b),
                   control = vglm.control(epsilon = 1e-14, maxit = 100))
        llc <- as.numeric(logLik(fc))
      } else {
        A <- pair_A(a, b)
        fc <- pr_fit(drop(qr.solve(A, th)), base, w, X, A); stopifnot(max(abs(fc$parts$g)) < 1e-10); llc <- fc$parts$ll
      }
      s <- 2 * (parts$ll - llc)
      lrc[[key]] <- c(chi2 = s, df = 4, p = pchisq(s, 4, lower.tail = FALSE))
    }
    res$lr <- list(pred = lr, comb = lrc)
  }
  results[[paste(link, wt, base)]] <- res
  cat(sprintf("%s, %s, base %s: ll %.12f, max |gradient| %.2e, %.1f s\n", link, wt, labs[base], parts$ll, max(abs(parts$g)),
              as.numeric(Sys.time() - t0, units = "secs")))
}

# ============================================================ cross-check: marginaleffects (logit)
mfit <- nnet::multinom(mode ~ x1 + x2 + f1, data = d, trace = FALSE, maxit = 10000, reltol = 1e-16, abstol = 1e-300)
r0 <- results[["logit unw 1"]]
Vm <- r0$Voim; dimnames(Vm) <- list(colnames(vcov(mfit)), colnames(vcov(mfit)))
am <- as.data.frame(marginaleffects::avg_slopes(mfit, vcov = Vm, numderiv = "richardson"))
tt <- ifelse(am$term == "f1", ifelse(grepl("Middle", am$contrast), "2.f1", "3.f1"), am$term)
key <- sprintf("%s:out%d", tt, match(am$group, labs))
check("logit", "unw 1", "marginaleffects_ame_rel", relmax(am$estimate, r0$margins$ame$est[key]))
se_ref <- sqrt(diag(r0$margins$ame$J %*% r0$Voim %*% t(r0$margins$ame$J)))[key]
check("logit", "unw 1", "marginaleffects_ame_se_rel", relmax(am$std.error, se_ref))
pp <- as.data.frame(marginaleffects::avg_predictions(mfit, variables = "f1", vcov = Vm, numderiv = "richardson"))
keyp <- sprintf("%d.f1:out%d", match(as.character(pp$f1), f1_levels), match(pp$group, labs))
check("logit", "unw 1", "marginaleffects_pm_rel", relmax(pp$estimate, r0$margins$pm$est[keyp]))
check("logit", "unw 1", "multinom_vs_reference_rel", relmax(as.vector(t(coef(mfit))), r0$th))

# ============================================================ files
zcrit <- qnorm(0.975)
tab_rows <- function(est, V, names_) {
  se <- sqrt(diag(V)); z <- est / se
  data.frame(term = names_, b = unname(est), se = unname(se), z = unname(z), pvalue = 2 * pnorm(-abs(z)),
             ll = unname(est - zcrit * se), ul = unname(est + zcrit * se))
}
for (link in links) for (cs in cases) for (base in c(1, 3)) {
  wt <- if (startsWith(cs, "pw_")) "w" else "unw"; se_type <- sub("pw_", "", cs)
  if (base == 3 && !((link == "logit" && cs %in% c("oim", "cluster")) || (link == "probit" && cs == "oim"))) next
  r <- results[[paste(link, wt, base)]]
  V <- switch(se_type, oim = r$Voim, robust = r$Vrob, cluster = r$Vcl)
  nm <- names(r$th); dimnames(V) <- list(nm, nm)
  slopes <- which(!grepl(":_cons$", nm))
  wm <- wald(r$th, V, diag(length(nm))[slopes, , drop = FALSE])
  out <- list(link = link, case = cs, se_type = se_type, weights = wt, base = labs[base],
              coef = tab_rows(r$th, V, nm), vcov = V,
              fit = list(N = n, N_clust = if (se_type == "cluster") G else NA, ll = r$parts$ll, ll_0 = r$ll0,
                         lr_model = 2 * (r$parts$ll - r$ll0), wald_model = unname(wm["chi2"]), df_m = 12,
                         chi2 = if (se_type == "oim" && wt == "unw") 2 * (r$parts$ll - r$ll0) else unname(wm["chi2"]),
                         r2_mcfadden = 1 - r$parts$ll / r$ll0, aic = -2 * r$parts$ll + 2 * length(nm),
                         bic = -2 * r$parts$ll + length(nm) * log(n), k = length(nm), max_abs_gradient = max(abs(r$parts$g))))
  if (link == "logit") { rr <- tab_rows(r$th, V, nm); out$rrr <- data.frame(term = nm, b = exp(rr$b), se = exp(rr$b) * rr$se, z = rr$z, pvalue = rr$pvalue, ll = exp(rr$ll), ul = exp(rr$ul)) }
  for (fam in c("ame", "mem", "pm")) {
    m <- r$margins[[fam]]; Vm <- m$J %*% V %*% t(m$J)
    out[[fam]] <- tab_rows(m$est, Vm, names(m$est))
  }
  out$mem_at <- r$margins$mem$at
  if (base == 1) {
    pt <- lapply(list(x1 = "x1", x2 = "x2", f1 = c("2.f1", "3.f1")), function(tm) wald(r$th, V, sel(nm, tm)))
    ct <- list(); for (a in 1:3) for (b in (a + 1):4) ct[[paste(labs[a], "&", labs[b])]] <- wald(r$th, V, pair_R(nm, a, b, base))
    out$ptest <- pt; out$ctest <- ct
    if (cs == "oim") { out$ptest_lr <- r$lr$pred; out$ctest_lr <- r$lr$comb }
  }
  if (link == "probit") out$gl_crosscheck <- r$gl
  saveRDS(out, file.path(refdir, sprintf("r_mnreg_%s_%s_b%d.rds", link, cs, base)))
}
chk <- do.call(rbind, checks)
dir.create(out_dir, showWarnings = FALSE)
# Write a CSV with LF line endings on every platform. On Windows, write.csv()
# to a file name writes CRLF, even when eol is set to a line feed, while
# .gitattributes stores CSVs with LF; a binary connection writes the bytes
# unchanged.
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
write_csv_lf(chk, file.path(out_dir, "32_r_multinomial_reference.csv"))
print(chk, digits = 3)
cat(sprintf("\nwrote %d reference files to %s in %.1f minutes\n", length(outfiles), refdir, as.numeric(Sys.time() - started, units = "mins")))
validation_lib_check("Script 32")
