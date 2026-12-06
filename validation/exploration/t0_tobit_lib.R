# t0_tobit_lib.R (exploration, Phase T0)
#
# The general censored and truncated normal regression of TOBIT_SPEC.md,
# Section 1, written for the exploration only (scratch code, not the
# package's estimator and not a reference). Sourced by t0_r_tobit.R and
# t0_r_mc.R.
#
# y* = x'b + e, e ~ N(0, sigma^2), s = ln sigma. Row i has
#   an observation interval [l_i, u_i]: l = u, the value is seen (a point);
#     l = -Inf, left-censored at u; u = Inf, right-censored at l; otherwise
#     interval-censored (y* is known to lie in [l, u]);
#   a truncation interval (a_i, b_i): the row is in the sample only because
#     a < y* < b; (-Inf, Inf) when there is no truncation.
# Row i's log likelihood, with weight w_i:
#   w_i { log f_i - log Pr(a_i < y* < b_i) },
#   log f_i = log phi(z) - s, z = (y - mu)/sigma, for a point (a < y < b), and
#   log f_i = log{Phi(z_u) - Phi(z_l)} for an interval (censoring), with
#   [l, u] intersected with (a, b) first,
# so Tobit (fixed limits, censoring), truncated regression (points with a
# truncation interval) and interval regression (per-row intervals) are
# special cases, and censoring and truncation can be combined.
#
# Functions:
#   t0_logdiff(zl, zu)       log{Phi(zu) - Phi(zl)}, stable in both tails
#   t0_rows(theta, X, rows)  per-row log likelihood, derivatives in mu and s
#   t0_ll, t0_grad, t0_hess  totals, with weights
#   t0_fit()                 Newton with step-halving
#   t0_vcov()                OIM, robust (n/(n-1)) and clustered (G/(G-1))
#   t0_stats()               xb, Pr(a < y < b), E(y | a < y < b), E(ystar),
#                            from per-row limits
#   t0_lp_exists()           the existence check for censored rows (Olsen's
#                            parameterization; lpSolve)

t0_logdiff <- function(zl, zu) {
  out <- numeric(length(zl))
  up <- zl > 0
  # both in the upper tail: use upper-tail probabilities
  lq <- pnorm(zl[up], lower.tail = FALSE, log.p = TRUE)
  out[up] <- lq + log1p(-exp(pnorm(zu[up], lower.tail = FALSE, log.p = TRUE) - lq))
  lp <- pnorm(zu[!up], log.p = TRUE)
  out[!up] <- lp + log1p(-exp(pnorm(zl[!up], log.p = TRUE) - lp))
  out
}

# Per-row value and first and second derivatives in mu and s of log Pr(l <
# y* < u) for an interval, with r = phi(z)/P and the z-terms set to 0 at an
# infinite bound (where r is 0)
t0_interval <- function(mu, sig, l, u) {
  zl <- (l - mu) / sig
  zu <- (u - mu) / sig
  g <- t0_logdiff(zl, zu)
  rl <- exp(dnorm(zl, log = TRUE) - g)
  ru <- exp(dnorm(zu, log = TRUE) - g)
  zl[!is.finite(zl)] <- 0
  zu[!is.finite(zu)] <- 0
  gm <- -(ru - rl) / sig
  gs <- -(zu * ru - zl * rl)
  Pmm <- -(zu * ru - zl * rl) / sig^2
  Pms <- (ru - rl) / sig - (zu^2 * ru - zl^2 * rl) / sig
  Pss <- (1 - zu^2) * zu * ru - (1 - zl^2) * zl * rl
  list(g = g, gm = gm, gs = gs, gmm = Pmm - gm^2, gms = Pms - gm * gs, gss = Pss - gs^2)
}

# rows: a data frame with l, u (observation), a, b (truncation) and w
t0_rows <- function(theta, X, rows) {
  k <- ncol(X)
  mu <- drop(X %*% theta[1:k])
  s <- theta[k + 1]
  sig <- exp(s)
  n <- nrow(X)
  g <- gm <- gs <- gmm <- gms <- gss <- numeric(n)
  pt <- rows$l == rows$u
  # A censored row's interval is intersected with its truncation interval:
  # only y* inside (a, b) can be in the sample, so a row left-censored at u
  # with truncation (a, b) has Pr(a < y* <= u | a < y* < b)
  rows$l <- ifelse(pt, rows$l, pmax(rows$l, rows$a))
  rows$u <- ifelse(pt, rows$u, pmin(rows$u, rows$b))
  if (any(pt)) {
    z <- (rows$l[pt] - mu[pt]) / sig
    g[pt] <- dnorm(z, log = TRUE) - s
    gm[pt] <- z / sig
    gs[pt] <- z^2 - 1
    gmm[pt] <- -1 / sig^2
    gms[pt] <- -2 * z / sig
    gss[pt] <- -2 * z^2
  }
  if (any(!pt)) {
    iv <- t0_interval(mu[!pt], sig, rows$l[!pt], rows$u[!pt])
    g[!pt] <- iv$g; gm[!pt] <- iv$gm; gs[!pt] <- iv$gs
    gmm[!pt] <- iv$gmm; gms[!pt] <- iv$gms; gss[!pt] <- iv$gss
  }
  tr <- is.finite(rows$a) | is.finite(rows$b)
  if (any(tr)) {
    q <- t0_interval(mu[tr], sig, rows$a[tr], rows$b[tr])
    g[tr] <- g[tr] - q$g; gm[tr] <- gm[tr] - q$gm; gs[tr] <- gs[tr] - q$gs
    gmm[tr] <- gmm[tr] - q$gmm; gms[tr] <- gms[tr] - q$gms; gss[tr] <- gss[tr] - q$gss
  }
  w <- rows$w
  list(g = w * g, gm = w * gm, gs = w * gs, gmm = w * gmm, gms = w * gms, gss = w * gss)
}

t0_ll <- function(theta, X, rows) sum(t0_rows(theta, X, rows)$g)
t0_scores <- function(theta, X, rows) {
  r <- t0_rows(theta, X, rows)
  cbind(X * r$gm, r$gs)
}
t0_grad <- function(theta, X, rows) colSums(t0_scores(theta, X, rows))
t0_hess <- function(theta, X, rows) {
  r <- t0_rows(theta, X, rows)
  H <- rbind(cbind(crossprod(X, X * r$gmm), crossprod(X, r$gms)),
             cbind(t(crossprod(X, r$gms)), sum(r$gss)))
  dimnames(H) <- list(c(colnames(X), "lnsigma"), c(colnames(X), "lnsigma"))
  H
}

# Newton with step-halving from OLS on the rows seen as points (or all rows
# at their midpoints); stops at g'H^-1 g < 1e-24, or reports the last step.
# s_max caps ln sigma to show divergence without overflow.
t0_fit <- function(X, rows, start = NULL, maxit = 200, s_max = 30) {
  k <- ncol(X)
  if (is.null(start)) {
    yy <- ifelse(rows$l == rows$u, rows$l, ifelse(is.finite(rows$l) & is.finite(rows$u), (rows$l + rows$u) / 2,
                 ifelse(is.finite(rows$l), rows$l, rows$u)))
    f <- lm.fit(X, yy)
    b0 <- f$coefficients; b0[is.na(b0)] <- 0
    start <- c(b0, log(max(sd(f$residuals), 1e-3)))
  }
  th <- start
  ll <- t0_ll(th, X, rows)
  conv <- FALSE; it <- 0; dec <- NA
  for (it in seq_len(maxit)) {
    g <- t0_grad(th, X, rows)
    H <- t0_hess(th, X, rows)
    step <- tryCatch(solve(-H, g), error = function(e) NULL)
    if (is.null(step) || any(!is.finite(step)) || sum(g * step) <= 0) step <- g / max(1, max(abs(g)))
    dec <- sum(g * step)
    if (is.finite(dec) && dec < 1e-24) { conv <- TRUE; break }
    t <- 1
    repeat {
      cand <- th + t * step
      cand[k + 1] <- min(cand[k + 1], s_max)
      lc <- t0_ll(cand, X, rows)
      if (is.finite(lc) && lc >= ll - 1e-12 * abs(ll)) break
      t <- t / 2
      if (t < 1e-12) break
    }
    if (t < 1e-12) break
    th <- cand; ll <- lc
    if (th[k + 1] >= s_max) break
  }
  names(th) <- c(colnames(X), "lnsigma")
  list(theta = th, ll = ll, converged = conv, iter = it, decrement = dec,
       grad = t0_grad(th, X, rows), H = t0_hess(th, X, rows))
}

t0_vcov <- function(fit, X, rows, type = c("oim", "robust", "cluster"), cluster = NULL) {
  type <- match.arg(type)
  Hinv <- solve(-fit$H)
  if (type == "oim") return(Hinv)
  S <- t0_scores(fit$theta, X, rows)
  n <- nrow(S)
  if (type == "robust") return(n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv)
  Sg <- rowsum(S, cluster)
  G <- nrow(Sg)
  G / (G - 1) * Hinv %*% crossprod(Sg) %*% Hinv
}

# The four statistics at linear predictor mu with per-row limits a < b
# (possibly infinite): xb; pr = Pr(a < y* < b); e = E(y* | a < y* < b);
# ystar = E(max(a, min(y*, b)))
t0_stats <- function(mu, sig, a, b) {
  a <- rep_len(a, length(mu)); b <- rep_len(b, length(mu))
  aa <- (a - mu) / sig
  bb <- (b - mu) / sig
  P <- exp(t0_logdiff(aa, bb))
  pa <- dnorm(aa); pb <- dnorm(bb)
  # lambda = (phi(a) - phi(b))/P, its log taken on |phi(a) - phi(b)|
  lam <- sign(pa - pb) * exp(log(abs(pa - pb)) - t0_logdiff(aa, bb))
  e <- mu + sig * lam
  ta <- ifelse(is.finite(a), a * pnorm(aa), 0)
  tb <- ifelse(is.finite(b), b * pnorm(bb, lower.tail = FALSE), 0)
  list(xb = mu, pr = P, e = e, ystar = ta + tb + P * e)
}

# The existence check for censored, interval and point rows (no truncation),
# in Olsen's parameterization (delta = b/sigma, h = 1/sigma), where the log
# likelihood is concave. A direction (d, dh), dh >= 0, along which no row's
# term decreases:
#   point y:            dh y - x'd = 0
#   left-censored at u: dh u - x'd >= 0
#   right-censored at l: dh l - x'd <= 0
#   interval [l, u]:    dh l - x'd <= 0 <= dh u - x'd
# The LP maximizes the total increase, Sum_left (dh u - x'd) - Sum_right
# (dh l - x'd) + dh (1 + Sum_interval (u - l)), over |d_j| <= 1, 0 <= dh <=
# 1. A positive optimum means the supremum is not attained (an infinite
# coefficient, or sigma -> 0 with a perfect fit to the points); 0 means the
# MLE exists when X has full column rank.
t0_lp_exists <- function(X, rows) {
  k <- ncol(X)
  pt <- rows$l == rows$u
  lc <- !pt & !is.finite(rows$l)
  rc <- !pt & !is.finite(rows$u)
  iv <- !pt & !lc & !rc
  # variables: d+ (k), d- (k), dh
  A <- NULL; dir <- NULL; rhs <- NULL
  add <- function(coef_dh, xr, d, r) {
    A <<- rbind(A, c(-xr, xr, coef_dh)); dir <<- c(dir, d); rhs <<- c(rhs, r)
  }
  for (i in which(pt)) add(rows$l[i], X[i, ], "=", 0)
  for (i in which(lc)) add(rows$u[i], X[i, ], ">=", 0)
  for (i in which(rc)) add(rows$l[i], X[i, ], "<=", 0)
  for (i in which(iv)) { add(rows$l[i], X[i, ], "<=", 0); add(rows$u[i], X[i, ], ">=", 0) }
  # bounds |d_j| <= 1, dh <= 1
  for (j in seq_len(k)) { e <- numeric(2 * k + 1); e[j] <- 1; e[k + j] <- 1; A <- rbind(A, e); dir <- c(dir, "<="); rhs <- c(rhs, 1) }
  e <- numeric(2 * k + 1); e[2 * k + 1] <- 1; A <- rbind(A, e); dir <- c(dir, "<="); rhs <- c(rhs, 1)
  obj_x <- -colSums(X[lc, , drop = FALSE]) + colSums(X[rc, , drop = FALSE])
  obj_dh <- sum(rows$u[lc]) - sum(rows$l[rc]) + 1 + sum(rows$u[iv] - rows$l[iv])
  obj <- c(obj_x, -obj_x, obj_dh)
  s <- lpSolve::lp("max", obj, A, dir, rhs)
  sol <- s$solution
  d <- sol[1:k] - sol[(k + 1):(2 * k)]
  list(status = s$status, objective = s$objval, d = setNames(d, colnames(X)), dh = sol[2 * k + 1])
}
