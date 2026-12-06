# ordreg_ml.R
#
# Maximum likelihood for ordreg_fit(), the proportional odds model and (from
# ordreg_lambda() on) the generalized model (ORDINAL_SPEC.md, Section 1, The
# model and Estimation): the link functions
# on the log scale, the log likelihood, score and observed information in the
# unified form, and Newton-Raphson through ml_newton() (ml_common.R). Base R
# only.
#
# Row i in category y_i has the bounds u = kappa_{y_i} - eta_i and
# l = kappa_{y_i - 1} - eta_i, eta_i = x_i' beta, kappa_0 = -Inf and
# kappa_J = +Inf, and P_i = F(u) - F(l). The parameter vector is
# theta = (beta, kappa_1, ..., kappa_{J-1}); row i's bound vectors are
# a_u = (-x_i, e_{y_i}) and a_l = (-x_i, e_{y_i - 1}).

# log F, log(1 - F) and log f, finite or -Inf at every t, +-Inf included
ordreg_log_cdf <- function(t, link) if (link == "logit") stats::plogis(t, log.p = TRUE) else stats::pnorm(t, log.p = TRUE)
ordreg_log_sf <- function(t, link) ordreg_log_cdf(-t, link)
ordreg_log_pdf <- function(t, link) {
  if (link == "logit") stats::plogis(t, log.p = TRUE) + stats::plogis(-t, log.p = TRUE) else stats::dnorm(t, log = TRUE)
}

# log(1 - exp(-a)) for a >= 0, accurate at both ends (Maechler's rule)
ordreg_log1mexp <- function(a) ifelse(a <= log(2), log(-expm1(-a)), log1p(-exp(-a)))

# log(exp(a) + exp(b)), with -Inf for both -Inf
ordreg_logsumexp <- function(a, b) {
  m <- pmax(a, b)
  ifelse(m == -Inf, -Inf, m + log1p(exp(-abs(a - b))))
}

# The log probability of the interval (l, u], l < u: from the lower tail when
# u <= 0 and from the upper tail otherwise, so neither tail cancels. When the
# bounds are close (u - l < 1e-3, both finite), the difference of the two log
# probabilities would lose relative precision, so the probability is
# computed from the width instead (ordreg_log_prob_close()).
ordreg_log_prob <- function(u, l, link) {
  out <- ifelse(u <= 0,
                ordreg_log_cdf(u, link) + ordreg_log1mexp(ordreg_log_cdf(u, link) - ordreg_log_cdf(l, link)),
                ordreg_log_sf(l, link) + ordreg_log1mexp(ordreg_log_sf(l, link) - ordreg_log_sf(u, link)))
  close <- is.finite(u) & is.finite(l) & u - l < 1e-3
  if (any(close)) out[close] <- ordreg_log_prob_close(u[close], l[close], link)
  out
}

# log(F(u) - F(l)) for close finite bounds, from the width d = u - l > 0:
#   logit, exactly: log(expm1(d)) - u + log F(u) + log F(l) for u > 0, and
#     its mirror l + log(expm1(d)) + log F(-l) + log F(-u) otherwise;
#   probit, by the expansion of the integral of phi about the midpoint m,
#     with h = d / 2: 2 h phi(m) {1 + h^2 (m^2 - 1) / 6 + h^4 (m^4 - 6 m^2 + 3) / 120},
#     whose next term is below 1e-11 (relative) for h <= 5e-4 and |m| <= 100.
# A width of 0 gives -Inf; a negative width (an infeasible row) gives NaN.
ordreg_log_prob_close <- function(u, l, link) {
  d <- u - l
  if (link == "logit") {
    ld <- log(expm1(d))
    return(ifelse(u > 0, ld - u + stats::plogis(u, log.p = TRUE) + stats::plogis(l, log.p = TRUE),
                  ld + l + stats::plogis(-l, log.p = TRUE) + stats::plogis(-u, log.p = TRUE)))
  }
  h <- d / 2
  m <- (u + l) / 2
  log(d) + stats::dnorm(m, log = TRUE) + log1p(h^2 * (m^2 - 1) / 6 + h^4 * (m^4 - 6 * m^2 + 3) / 120)
}

# f'(t) / P from r = f(t) / P: logit f' = f (1 - 2 F) = f tanh(-t / 2);
# probit f' = -t f. Zero at an infinite bound, where f = f' = 0.
ordreg_dratio <- function(r, t, link) {
  q <- if (link == "logit") r * tanh(-t / 2) else -t * r
  ifelse(is.finite(t), q, 0)
}

# Per-row bounds of category y at (beta, kappa), X the slope columns
ordreg_bounds <- function(theta, X, y, J) {
  k <- ncol(X)
  beta <- theta[seq_len(k)]
  kappa <- theta[k + seq_len(J - 1)]
  eta <- if (k > 0) drop(X %*% beta) else rep(0, length(y))
  ext <- c(-Inf, kappa, Inf)
  list(eta = eta, kappa = kappa, u = ext[y + 1] - eta, l = ext[y] - eta)
}

# The thresholds are strictly increasing (the parameter space)
ordreg_feasible <- function(theta, k, J) all(diff(theta[k + seq_len(J - 1)]) > 0)

# The log likelihood, -Inf outside the parameter space or where a row's
# probability is not positive
ordreg_loglik <- function(theta, X, y, w, J, link) {
  if (!ordreg_feasible(theta, ncol(X), J)) return(-Inf)
  b <- ordreg_bounds(theta, X, y, J)
  ll <- sum(w * ordreg_log_prob(b$u, b$l, link))
  if (is.finite(ll)) ll else -Inf
}

# The bound vectors a_u and a_l of every row, as n x p matrices: -X in the
# slope columns, and the indicator of threshold y_i (a_u, absent for the
# highest category) or y_i - 1 (a_l, absent for the lowest)
ordreg_bound_matrices <- function(X, y, J) {
  n <- length(y)
  Eu <- matrix(0, n, J - 1)
  El <- matrix(0, n, J - 1)
  iu <- which(y <= J - 1)
  il <- which(y >= 2)
  Eu[cbind(iu, y[iu])] <- 1
  El[cbind(il, y[il] - 1)] <- 1
  list(Au = cbind(-X, Eu), Al = cbind(-X, El))
}

# The log likelihood, the per-row scores (unweighted, n x p), the score g and
# the observed information H at theta, with the per-row pieces:
#   s_i / w_i = r_u a_u - r_l a_l,           r = f / P
#   H = sum_i w_i [ (s_i / w_i)(s_i / w_i)' - (q_u a_u a_u' - q_l a_l a_l') ],   q = f' / P
# and log(1 - P_i) = log(F(l) + 1 - F(u)), the boundary measure of the
# separation_combination trigger.
ordreg_evaluate <- function(theta, X, y, w, J, link, A) {
  b <- ordreg_bounds(theta, X, y, J)
  logP <- ordreg_log_prob(b$u, b$l, link)
  ru <- exp(ordreg_log_pdf(b$u, link) - logP)
  rl <- exp(ordreg_log_pdf(b$l, link) - logP)
  qu <- ordreg_dratio(ru, b$u, link)
  ql <- ordreg_dratio(rl, b$l, link)
  S <- A$Au * ru - A$Al * rl
  H <- crossprod(S, S * w) - crossprod(A$Au, A$Au * (w * qu)) + crossprod(A$Al, A$Al * (w * ql))
  list(ll = sum(w * logP), g = colSums(S * w), H = H, scores = S, eta = b$eta, log_p = logP,
       log_boundary = ordreg_logsumexp(ordreg_log_cdf(b$l, link), ordreg_log_sf(b$u, link)))
}

# The thresholds-only start: kappa_j = F^-1 of the weighted share of
# categories 1 .. j, slopes 0. This is the thresholds-only MLE.
ordreg_start <- function(y, w, J, k, link) {
  share <- cumsum(vapply(seq_len(J), function(j) sum(w[y == j]), 0)) / sum(w)
  q <- share[-J]
  c(rep(0, k), if (link == "logit") stats::qlogis(q) else stats::qnorm(q))
}

# Newton-Raphson for the proportional odds model, through ml_newton(), with
# the feasibility check (strictly increasing thresholds) in step-halving.
# X holds the identified slope columns (no intercept). Returns ml_newton()'s
# result; its state holds the scores and the boundary measure at the estimate.
ordreg_newton <- function(X, y, w, J, link, max_iter = 300) {
  k <- ncol(X)
  A <- ordreg_bound_matrices(X, y, J)
  ml_newton(ordreg_start(y, w, J, k, link),
            function(theta) ordreg_evaluate(theta, X, y, w, J, link, A),
            function(theta) ordreg_loglik(theta, X, y, w, J, link),
            feasible = function(theta) ordreg_feasible(theta, k, J),
            max_iter = max_iter)
}

# The generalized model (ORDINAL_SPEC.md, Section 1, "The generalized
# model" and "The unified form"). The last kv columns of X vary across
# thresholds (the Vary box) and the first kp = ncol(X) - kv are parallel.
# theta = (beta (kp), gamma_1 (kv), ..., gamma_{J-1} (kv), kappa (J - 1)),
# and lambda_ij = kappa_j - x_P,i' beta - x_N,i' gamma_j, with P(y_i <= j) =
# F(lambda_ij). With kv = 0 this is the proportional odds model's theta; the
# functions above serve that case unchanged.

# The index in theta of column c's coefficient at threshold j
ordreg_coef_index <- function(c, j, kp, kv) if (c <= kp) c else kp + (j - 1) * kv + (c - kp)
ordreg_kappa_index <- function(j, kp, kv, J) kp + kv * (J - 1) + j

# lambda_ij for every row and threshold, an n x (J - 1) matrix
ordreg_lambda <- function(theta, X, J, kv) {
  n <- nrow(X)
  kp <- ncol(X) - kv
  kappa <- theta[kp + kv * (J - 1) + seq_len(J - 1)]
  etaP <- if (kp > 0) drop(X[, seq_len(kp), drop = FALSE] %*% theta[seq_len(kp)]) else rep(0, n)
  L <- matrix(kappa, n, J - 1, byrow = TRUE) - etaP
  XN <- X[, kp + seq_len(kv), drop = FALSE]
  for (j in seq_len(J - 1)) L[, j] <- L[, j] - drop(XN %*% theta[kp + (j - 1) * kv + seq_len(kv)])
  L
}

# Per-row bounds of the row's own category: u = lambda_{i,y_i} (+Inf for the
# highest category) and l = lambda_{i,y_i - 1} (-Inf for the lowest)
ordreg_bounds_gen <- function(theta, X, y, J, kv) {
  L <- ordreg_lambda(theta, X, J, kv)
  ext <- cbind(-Inf, L, Inf)
  n <- length(y)
  list(lambda = L, u = ext[cbind(seq_len(n), y + 1)], l = ext[cbind(seq_len(n), y)])
}

# Feasible: every row's own category has a positive probability, u > l. The
# thresholds are not constrained to be ordered.
ordreg_feasible_gen <- function(theta, X, y, J, kv) {
  b <- ordreg_bounds_gen(theta, X, y, J, kv)
  all(b$u > b$l)
}

# The log likelihood, -Inf where a row's own-category probability is not
# positive
ordreg_loglik_gen <- function(theta, X, y, w, J, link, kv) {
  b <- ordreg_bounds_gen(theta, X, y, J, kv)
  if (!all(b$u > b$l)) return(-Inf)
  ll <- sum(w * ordreg_log_prob(b$u, b$l, link))
  if (is.finite(ll)) ll else -Inf
}

# The bound vectors a_u = d lambda_{i,y_i} / d theta and a_l = d lambda_{i,y_i - 1} / d theta,
# as n x p matrices: -x_P in the parallel columns, -x_N in the block of
# threshold y_i (a_u) or y_i - 1 (a_l), and the indicator of that threshold
ordreg_bound_matrices_gen <- function(X, y, J, kv) {
  n <- length(y)
  kp <- ncol(X) - kv
  XP <- X[, seq_len(kp), drop = FALSE]
  XN <- X[, kp + seq_len(kv), drop = FALSE]
  Nu <- matrix(0, n, kv * (J - 1))
  Nl <- matrix(0, n, kv * (J - 1))
  Eu <- matrix(0, n, J - 1)
  El <- matrix(0, n, J - 1)
  for (j in seq_len(J - 1)) {
    cols <- (j - 1) * kv + seq_len(kv)
    iu <- which(y == j)
    il <- which(y == j + 1)
    Nu[iu, cols] <- -XN[iu, , drop = FALSE]
    Nl[il, cols] <- -XN[il, , drop = FALSE]
    Eu[iu, j] <- 1
    El[il, j] <- 1
  }
  list(Au = cbind(-XP, Nu, Eu), Al = cbind(-XP, Nl, El))
}

# As ordreg_evaluate(), for the generalized model. The boundary measure is
# per threshold: min(log F(lambda_ij), log(1 - F(lambda_ij))), the n x (J - 1)
# matrix log_boundary_thr; log_boundary is its row minimum, so C1 of the
# separation_combination trigger holds when some row is at the boundary at
# some threshold.
ordreg_evaluate_gen <- function(theta, X, y, w, J, link, A, kv) {
  b <- ordreg_bounds_gen(theta, X, y, J, kv)
  logP <- ordreg_log_prob(b$u, b$l, link)
  ru <- exp(ordreg_log_pdf(b$u, link) - logP)
  rl <- exp(ordreg_log_pdf(b$l, link) - logP)
  qu <- ordreg_dratio(ru, b$u, link)
  ql <- ordreg_dratio(rl, b$l, link)
  S <- A$Au * ru - A$Al * rl
  H <- crossprod(S, S * w) - crossprod(A$Au, A$Au * (w * qu)) + crossprod(A$Al, A$Al * (w * ql))
  lb <- pmin(ordreg_log_cdf(b$lambda, link), ordreg_log_sf(b$lambda, link))
  dim(lb) <- dim(b$lambda)
  list(ll = sum(w * logP), g = colSums(S * w), H = H, scores = S, log_p = logP,
       log_boundary = apply(lb, 1, min), log_boundary_thr = lb)
}

# Newton-Raphson for the generalized model, through ml_newton(), from
# `start` (the proportional odds estimates, each varying coefficient copied
# across thresholds), with the feasibility check (every row's own category
# positive) in step-halving
ordreg_newton_gen <- function(X, y, w, J, link, kv, start, max_iter = 300) {
  A <- ordreg_bound_matrices_gen(X, y, J, kv)
  ml_newton(start,
            function(theta) ordreg_evaluate_gen(theta, X, y, w, J, link, A, kv),
            function(theta) ordreg_loglik_gen(theta, X, y, w, J, link, kv),
            feasible = function(theta) ordreg_feasible_gen(theta, X, y, J, kv),
            max_iter = max_iter)
}

# The generalized start from the proportional odds estimates theta_po =
# (beta (kp + kv), kappa): parallel coefficients as they are, each varying
# coefficient copied to every threshold
ordreg_start_gen <- function(theta_po, kp, kv, J) {
  b <- theta_po[seq_len(kp + kv)]
  c(b[seq_len(kp)], rep(b[kp + seq_len(kv)], J - 1), theta_po[kp + kv + seq_len(J - 1)])
}
