# countreg_ml.R
#
# The Poisson and NB2 log likelihoods of countreg_fit() (COUNT_SPEC.md,
# Section 1), row by row, with their scores and observed information in
# eta = x'b + offset and a = ln(alpha), and the Newton fit through
# ml_newton() (ml_common.R). Base R only; no numerical derivatives.
#
# NB2, with alpha = exp(a) and m = 1/alpha, in one of two forms:
#   the stable sums, whenever every y is a whole number and max(y) is between
#     1 and 1e5, whatever alpha: lgamma(y + m) - lgamma(m) + y ln(alpha) is
#     sum_{j < y} log1p(j alpha), and the digamma and trigamma differences
#     are sum_{j < y} 1/(m + j) and -sum_{j < y} 1/(m + j)^2, so nothing of
#     size m ln(m) is subtracted (CD9). C3's Monte Carlo found the lgamma
#     form good only to about 1e-9 in ll at alpha near 1e-4 to 1e-3, where
#     NB2's gain over Poisson can be 1e-4 (script 49);
#   the large-count form otherwise: ll = C - lgamma(m) - y log1p(1/(alpha mu))
#     - m log1p(alpha mu), with C = lgamma(y + m) - lgamma(y + 1) taken from
#     Stirling's series for y >= 1e5 (countreg_lgamma_diff()), so no two
#     terms of size y ln(y) are subtracted (C2 Stage A).

# lgamma(y + m) - lgamma(y + 1) for large y, without cancelling terms: with
# a = y + m and b = y + 1, (m - 1) ln(b) + (a - 1/2) log1p((m - 1)/b)
# - (m - 1) + 1/(12 a) - 1/(12 b) - 1/(360 a^3) + 1/(360 b^3)
countreg_lgamma_diff <- function(y, m) {
  a <- y + m
  b <- y + 1
  (m - 1) * log(b) + (a - 0.5) * log1p((m - 1) / b) - (m - 1) +
    1 / (12 * a) - 1 / (12 * b) - 1 / (360 * a^3) + 1 / (360 * b^3)
}

# Cumulative sums over j = 0, ..., max(y) - 1, read off at each row's y:
# sum_{j < y} f(j) for every row at once
countreg_cumsum_at <- function(y, f) {
  top <- max(y)
  c(0, cumsum(f(seq_len(top) - 1)))[y + 1]
}

# Per row, before the weights: the log likelihood ll, the score in eta (se)
# and in a (sa), and the second derivatives hee, hea and haa. For Poisson
# only ll, se and hee. `stable` reports which NB2 form was used.
countreg_rows <- function(y, eta, a, model) {
  mu <- exp(eta)
  if (model == "poisson") {
    return(list(ll = y * eta - mu - lgamma(y + 1), se = y - mu, hee = -mu, mu = mu, stable = NA))
  }
  alpha <- exp(a)
  m <- 1 / alpha
  stable <- max(y) >= 1 && max(y) <= 1e5 && all(y == floor(y))
  if (stable) {
    dpsi <- countreg_cumsum_at(y, function(j) 1 / (m + j))
    dtri <- -countreg_cumsum_at(y, function(j) 1 / (m + j)^2)
    lsum <- countreg_cumsum_at(y, function(j) log1p(j * alpha))
    ll <- lsum - lgamma(y + 1) + y * eta - (m + y) * log1p(alpha * mu)
  } else {
    dpsi <- digamma(y + m) - digamma(m)
    dtri <- trigamma(y + m) - trigamma(m)
    cdiff <- ifelse(y >= 1e5, countreg_lgamma_diff(y, m), lgamma(y + m) - lgamma(y + 1))
    ll <- cdiff - lgamma(m) - ifelse(y > 0, y * log1p(1 / (alpha * mu)), 0) - m * log1p(alpha * mu)
  }
  q <- 1 + alpha * mu
  L <- log1p(alpha * mu) - dpsi
  r <- (y - mu) / q
  list(ll = ll, se = r, sa = L / alpha + r,
       hee = -mu * (1 + alpha * y) / q^2, hea = -r * alpha * mu / q,
       haa = mu / q + m^2 * dtri - L / alpha - r * alpha * mu / q,
       mu = mu, stable = stable)
}

# The log likelihood, score and observed information (minus the Hessian) at
# theta = b (Poisson) or c(b, a) (NB2); S holds the rows' scores, weighted
countreg_eval <- function(theta, X, y, off, w, model) {
  k <- ncol(X)
  eta <- drop(X %*% theta[seq_len(k)]) + off
  r <- countreg_rows(y, eta, if (model == "nb2") theta[[k + 1]] else NA_real_, model)
  if (model == "poisson") {
    S <- X * (w * r$se)
    H <- crossprod(X, X * (-w * r$hee))
  } else {
    S <- cbind(X * (w * r$se), w * r$sa)
    hea <- colSums(X * (w * r$hea))
    H <- -rbind(cbind(crossprod(X, X * (w * r$hee)), hea), c(hea, sum(w * r$haa)))
  }
  list(ll = sum(w * r$ll), g = colSums(S), H = H, S = S, rows = r, eta = eta)
}

countreg_loglik <- function(theta, X, y, off, w, model) {
  ll <- countreg_eval(theta, X, y, off, w, model)$ll
  if (is.finite(ll)) ll else -Inf
}

# Newton-Raphson from `start` (ml_newton(): equilibrated information,
# step-halving, the convergence rule of the other analyses). Returns
# ml_newton()'s result with the estimate as `theta` and, at it, the
# evaluation (S, rows, eta) in `state`, and `roundoff`.
# The round-off floor (C2 Stage A): with very large counts (y near 1e9) the
# log likelihood is near 1e11 and g'H^-1 g cannot fall to 1e-20, so
# ml_newton() runs to its iteration limit at the maximum. Such a stop
# ("max_iter" or "no_ascent") is accepted as converged when the Newton step
# is within 1e-8 of every SE (ml_newton()'s own second condition) and
# g'H^-1 g is below .Machine$double.eps * max(1, |ll|), the precision of the
# log likelihood itself; roundoff = TRUE records it.
countreg_newton <- function(start, X, y, off, w, model, max_iter) {
  nr <- ml_newton(start,
                  evaluate = function(th) countreg_eval(th, X, y, off, w, model),
                  loglik = function(th) countreg_loglik(th, X, y, off, w, model),
                  max_iter = max_iter)
  nr$roundoff <- FALSE
  if (nr$status %in% c("max_iter", "no_ascent") && !is.null(nr$d) && max_iter > 0 &&
      max(abs(nr$d) / sqrt(diag(nr$Hinv))) <= 1e-8 && nr$criterion <= .Machine$double.eps * max(1, abs(nr$ll))) {
    nr$status <- "converged"
    nr$roundoff <- TRUE
  }
  nr
}

# The Poisson start: the intercept-only maximizer ln(sum w y / sum w e^off),
# every slope 0
countreg_poisson_start <- function(X, y, off, w) {
  b <- setNames(numeric(ncol(X)), colnames(X))
  b[1] <- log(sum(w * y) / sum(w * exp(off)))
  b
}
