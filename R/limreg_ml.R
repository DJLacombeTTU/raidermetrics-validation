# limreg_ml.R
#
# The censored and truncated normal log likelihood of limreg_fit()
# (TOBIT_SPEC.md, Section 1, "The general form"), row by row, with its score
# and observed information in (b, s), s = ln sigma, and the Newton fit
# through ml_newton() (ml_common.R). Base R only; no numerical derivatives.
#
# A row has an observation interval [l, u] (l = u: the value is seen; -Inf
# or Inf an open end) and a truncation interval (a, b) ((-Inf, Inf): none).
# Its log likelihood, with weight w:
#   w {log f - log P(a, b)},  P(a, b) = Phi((b - mu)/sigma) - Phi((a - mu)/sigma),
#   log f = log phi(z) - s, z = (y - mu)/sigma, for a point;
#   log f = log P(l', u') for an interval, [l', u'] = [l, u] intersected
#           with (a, b) (only y* inside the truncation interval is sampled).
# log P is a difference of upper-tail probabilities when the lower bound is
# above the mean and of lower-tail ones otherwise (limreg_log_prob()).

# log{Phi(zu) - Phi(zl)}, zl < zu, either possibly infinite
limreg_log_prob <- function(zl, zu) {
  out <- numeric(length(zl))
  up <- zl > 0
  lq <- stats::pnorm(zl[up], lower.tail = FALSE, log.p = TRUE)
  out[up] <- lq + log1p(-exp(stats::pnorm(zu[up], lower.tail = FALSE, log.p = TRUE) - lq))
  lp <- stats::pnorm(zu[!up], log.p = TRUE)
  out[!up] <- lp + log1p(-exp(stats::pnorm(zl[!up], log.p = TRUE) - lp))
  out
}

# log P(l < y* < u) per row and its derivatives in mu and s, with
# r = phi(z)/P at each bound (0 at an infinite one, whose z-terms are then 0)
limreg_interval_terms <- function(mu, sigma, l, u) {
  zl <- (l - mu) / sigma
  zu <- (u - mu) / sigma
  lp <- limreg_log_prob(zl, zu)
  rl <- ifelse(is.finite(zl), exp(stats::dnorm(zl, log = TRUE) - lp), 0)
  ru <- ifelse(is.finite(zu), exp(stats::dnorm(zu, log = TRUE) - lp), 0)
  zl[!is.finite(zl)] <- 0
  zu[!is.finite(zu)] <- 0
  dm <- -(ru - rl) / sigma
  ds <- -(zu * ru - zl * rl)
  list(ll = lp, dm = dm, ds = ds,
       dmm = -(zu * ru - zl * rl) / sigma^2 - dm^2,
       dms = (ru - rl) / sigma - (zu^2 * ru - zl^2 * rl) / sigma - dm * ds,
       dss = (1 - zu^2) * zu * ru - (1 - zl^2) * zl * rl - ds^2)
}

# Per row, before the weights: the log likelihood and its first and second
# derivatives in mu and s
limreg_rows_terms <- function(mu, s, rows) {
  sigma <- exp(s)
  n <- length(mu)
  point <- rows$l == rows$u
  out <- list(ll = numeric(n), dm = numeric(n), ds = numeric(n), dmm = numeric(n), dms = numeric(n), dss = numeric(n))
  if (any(point)) {
    z <- (rows$l[point] - mu[point]) / sigma
    out$ll[point] <- stats::dnorm(z, log = TRUE) - s
    out$dm[point] <- z / sigma
    out$ds[point] <- z^2 - 1
    out$dmm[point] <- -1 / sigma^2
    out$dms[point] <- -2 * z / sigma
    out$dss[point] <- -2 * z^2
  }
  if (any(!point)) {
    iv <- limreg_interval_terms(mu[!point], sigma, pmax(rows$l[!point], rows$a[!point]), pmin(rows$u[!point], rows$b[!point]))
    for (nm in names(out)) out[[nm]][!point] <- iv[[nm]]
  }
  trunc <- is.finite(rows$a) | is.finite(rows$b)
  if (any(trunc)) {
    tr <- limreg_interval_terms(mu[trunc], sigma, rows$a[trunc], rows$b[trunc])
    for (nm in names(out)) out[[nm]][trunc] <- out[[nm]][trunc] - tr[[nm]]
  }
  out
}

# The log likelihood, score and observed information (minus the Hessian) at
# theta = c(b, s); S holds the rows' weighted scores
limreg_eval <- function(theta, X, rows) {
  k <- ncol(X)
  w <- rows$w
  r <- limreg_rows_terms(drop(X %*% theta[seq_len(k)]), theta[[k + 1]], rows)
  S <- cbind(X * (w * r$dm), w * r$ds)
  hms <- colSums(X * (w * r$dms))
  H <- -rbind(cbind(crossprod(X, X * (w * r$dmm)), hms), c(hms, sum(w * r$dss)))
  dimnames(H) <- list(names(theta), names(theta))
  list(ll = sum(w * r$ll), g = colSums(S), H = H, S = S)
}

limreg_loglik <- function(theta, X, rows) {
  ll <- limreg_eval(theta, X, rows)$ll
  if (is.finite(ll)) ll else -Inf
}

# The start: least squares on every row's value or limit (a point's value; an
# interval's midpoint; an open interval's finite end), ln sigma from its
# residuals
limreg_start <- function(X, rows, keys) {
  yy <- ifelse(rows$l == rows$u, rows$l,
               ifelse(is.finite(rows$l) & is.finite(rows$u), (rows$l + rows$u) / 2, ifelse(is.finite(rows$l), rows$l, rows$u)))
  f <- stats::lm.wfit(X, yy, rows$w)
  b <- f$coefficients
  b[is.na(b)] <- 0
  s <- log(max(sqrt(sum(rows$w * f$residuals^2) / sum(rows$w)), 1e-8 * max(1, abs(yy))))
  setNames(c(b, s), keys)
}

# Newton-Raphson from `start`. Away from the maximum the information in
# (b, s) need not be positive definite (with truncation the log likelihood
# is not concave in (b, s)), and ml_newton() stops at a matrix it cannot
# factor. So wherever it is not, damped (Levenberg) steps are taken, theta +
# (H + lambda diag(|H|))^-1 g with lambda raised until the step raises ll,
# until it is; then ml_newton() with the convergence rule of the other
# analyses, resumed the same way if it stops at such a matrix. max_iter
# bounds the steps of both kinds together. Returns ml_newton()'s last result,
# with every step counted in `iterations`, the damped ones also in `damped`,
# and the evaluation at the estimate in `state`.
limreg_newton <- function(start, X, rows, max_iter = 300) {
  theta <- start
  used <- 0L
  damped <- 0L
  repeat {
    stuck <- FALSE
    repeat {
      ev <- limreg_eval(theta, X, rows)
      if (binreg_equilibrate(ev$H)$ok || used >= max_iter) break
      D <- diag(pmax(abs(diag(ev$H)), 1e-8), length(theta))
      stuck <- TRUE
      for (lambda in 10^(-3:8)) {
        step <- tryCatch(solve(ev$H + lambda * D, ev$g), error = function(e) NULL)
        if (is.null(step) || any(!is.finite(step))) next
        if (limreg_loglik(theta + step, X, rows) > ev$ll) {
          theta <- theta + step
          stuck <- FALSE
          break
        }
      }
      if (stuck) break
      used <- used + 1L
      damped <- damped + 1L
    }
    nr <- ml_newton(theta,
                    evaluate = function(th) limreg_eval(th, X, rows),
                    loglik = function(th) limreg_loglik(th, X, rows),
                    max_iter = max_iter - used)
    used <- used + nr$iterations
    if (nr$status != "singular" || stuck || used >= max_iter) break
    theta <- nr$theta
  }
  nr$iterations <- used
  nr$damped <- damped
  nr
}

# Truncated regression (every row a point with truncation): Newton first in
# the natural parameters phi = (gamma, t2), gamma = b / sigma^2 and t2 =
# -1 / (2 sigma^2), where the log likelihood is concave (TOBIT_SPEC.md,
# Section 1, "Existence of the truncated-regression MLE"), so that Newton
# with step-halving reaches the maximum from any start; then
# limreg_newton() in (b, s) from it, which gives the information and its
# inverse there in the usual parameters (usually with no step). Near the
# boundary sigma -> infinity, Newton in (b, s) alone can need more than a
# thousand steps (T3's verification). The score and information in phi come
# from those in theta = (b, s) by the chain rule, with J = d theta / d phi:
#   db/dgamma = sigma^2 I, db/dt2 = 2 sigma^2 b, ds/dt2 = sigma^2,
#   d2 b_j / dgamma_j dt2 = 2 sigma^4, d2 b_j / dt2^2 = 8 sigma^4 b_j,
#   d2 s / dt2^2 = 2 sigma^4.
# If Newton in phi does not converge, limreg_newton() starts from `start` as
# before. Returns limreg_newton()'s result, with both stages' steps in
# `iterations` and the first stage's status in `natural`.
limreg_newton_truncated <- function(start, X, rows, max_iter = 300) {
  k <- ncol(X)
  to_theta <- function(phi) {
    s2 <- -1 / (2 * phi[[k + 1]])
    c(phi[seq_len(k)] * s2, 0.5 * log(s2))
  }
  evaluate <- function(phi) {
    th <- to_theta(phi)
    s2 <- exp(2 * th[[k + 1]])
    b <- th[seq_len(k)]
    e <- limreg_eval(th, X, rows)
    J <- matrix(0, k + 1, k + 1)
    J[seq_len(k), seq_len(k)] <- diag(s2, k)
    J[seq_len(k), k + 1] <- 2 * s2 * b
    J[k + 1, k + 1] <- s2
    gb <- e$g[seq_len(k)]
    C <- matrix(0, k + 1, k + 1)
    C[seq_len(k), k + 1] <- C[k + 1, seq_len(k)] <- 2 * s2^2 * gb
    C[k + 1, k + 1] <- 8 * s2^2 * sum(gb * b) + 2 * s2^2 * e$g[[k + 1]]
    list(ll = e$ll, g = drop(crossprod(J, e$g)), H = crossprod(J, e$H %*% J) - C)
  }
  s20 <- exp(2 * start[[k + 1]])
  nat <- ml_newton(c(start[seq_len(k)] / s20, -1 / (2 * s20)), evaluate = evaluate,
                   loglik = function(phi) if (phi[[k + 1]] < 0) limreg_loglik(to_theta(phi), X, rows) else -Inf,
                   feasible = function(phi) phi[[k + 1]] < 0, max_iter = max_iter)
  from <- if (nat$status == "converged") setNames(to_theta(nat$theta), names(start)) else start
  nr <- limreg_newton(from, X, rows, max_iter)
  nr$iterations <- nr$iterations + nat$iterations
  nr$natural <- nat$status
  nr
}

# Interval regression (TOBIT_SPEC.md, ID7): Newton first in Olsen's
# parameters phi = (delta, h), delta = b / sigma and h = 1 / sigma, where the
# log likelihood of points, intervals and half-lines is concave (Section 1,
# "Concavity and uniqueness"), so that Newton with step-halving reaches the
# maximum from any start; then limreg_newton() in (b, s) from it, which
# gives the information and its inverse in the usual parameters. With b =
# delta / h and s = -log h, J = d theta / d phi has db/ddelta = I / h, db/dh
# = -b / h and ds/dh = -1 / h, and the second derivatives d2 b_j / ddelta_j
# dh = -1 / h^2, d2 b_j / dh^2 = 2 b_j / h^2 and d2 s / dh^2 = 1 / h^2.
# Two starts: the midpoint start `start` (limreg_start()), and, for data with
# half-lines only, the boundary test's probit (`boundary`, from
# limreg_interval_boundary()) with h = 1 / s_c and the intercept shifted by h
# times the bounds' mean (the probit's index is x'delta - h c). The one used
# first is the probit for half-line data and the midpoint otherwise; the
# other is tried when the first does not converge. If neither converges,
# limreg_newton() starts from `start` as before. Returns limreg_newton()'s
# result, with both stages' steps in `iterations` and the first stage's
# status in `natural`.
limreg_newton_interval <- function(start, X, rows, max_iter = 2000, boundary = NULL) {
  k <- ncol(X)
  to_theta <- function(phi) c(phi[seq_len(k)] / phi[[k + 1]], -log(phi[[k + 1]]))
  evaluate <- function(phi) {
    h <- phi[[k + 1]]
    th <- to_theta(phi)
    b <- th[seq_len(k)]
    e <- limreg_eval(th, X, rows)
    J <- matrix(0, k + 1, k + 1)
    J[seq_len(k), seq_len(k)] <- diag(1 / h, k)
    J[seq_len(k), k + 1] <- -b / h
    J[k + 1, k + 1] <- -1 / h
    gb <- e$g[seq_len(k)]
    C <- matrix(0, k + 1, k + 1)
    C[seq_len(k), k + 1] <- C[k + 1, seq_len(k)] <- -gb / h^2
    C[k + 1, k + 1] <- 2 * sum(gb * b) / h^2 + e$g[[k + 1]] / h^2
    list(ll = e$ll, g = drop(crossprod(J, e$g)), H = crossprod(J, e$H %*% J) - C)
  }
  run <- function(phi0) {
    ml_newton(phi0, evaluate = evaluate,
              loglik = function(phi) if (phi[[k + 1]] > 0) limreg_loglik(to_theta(phi), X, rows) else -Inf,
              feasible = function(phi) phi[[k + 1]] > 0, max_iter = max_iter)
  }
  mid <- c(start[seq_len(k)] * exp(-start[[k + 1]]), exp(-start[[k + 1]]))
  starts <- list(mid)
  if (!is.null(boundary) && is.finite(boundary$s_c) && boundary$s_c > 0) {
    h0 <- 1 / boundary$s_c
    probit <- c(boundary$delta, h0)
    probit[1] <- probit[1] + h0 * boundary$c_mean
    starts <- list(probit, mid)
  }
  nat <- NULL
  used <- 0L
  for (phi0 in starts) {
    cand <- run(phi0)
    used <- used + cand$iterations
    if (is.null(nat) || (cand$status == "converged" && nat$status != "converged") ||
        (cand$status == nat$status && cand$ll > nat$ll)) nat <- cand
    if (nat$status == "converged") break
  }
  from <- if (nat$status == "converged") setNames(to_theta(nat$theta), names(start)) else start
  nr <- limreg_newton(from, X, rows, max_iter)
  nr$iterations <- nr$iterations + used
  nr$natural <- nat$status
  nr
}
