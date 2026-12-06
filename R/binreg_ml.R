# binreg_ml.R
#
# Maximum likelihood for binreg_fit() (LOGIT_SPEC.md, Section 1, Estimation):
# the link functions on the log scale, the log likelihood, score and observed
# information, the equilibrated Cholesky factorization, and Newton-Raphson
# with step-halving. Base R only.

# Per-row pieces of the log likelihood at index eta, for y in {0, 1}, all on
# the log scale so that they stay finite at |eta| > 37:
#   ll       log F(eta) if y = 1, log(1 - F(eta)) if y = 0
#   lambda   d ll / d eta
#   h        -d^2 ll / d eta^2, the observed-information weight
#   log_min  min(log F(eta), log(1 - F(eta))), for the boundary check
binreg_link_terms <- function(eta, y, link) {
  if (link == "logit") {
    lp1 <- stats::plogis(eta, log.p = TRUE)
    lp0 <- stats::plogis(-eta, log.p = TRUE)
    lambda <- y - exp(lp1)
    h <- exp(lp1 + lp0)
  } else {
    lp1 <- stats::pnorm(eta, log.p = TRUE)
    lp0 <- stats::pnorm(-eta, log.p = TRUE)
    ld <- stats::dnorm(eta, log = TRUE)
    # The inverse Mills ratios phi/Phi and -phi/(1 - Phi), from logs
    lambda <- ifelse(y == 1, exp(ld - lp1), -exp(ld - lp0))
    # lambda (lambda + eta) lies in (0, 1); the clamp removes rounding outside it
    h <- pmin(pmax(lambda * (lambda + eta), 0), 1)
  }
  list(ll = ifelse(y == 1, lp1, lp0), lambda = lambda, h = h, log_min = pmin(lp1, lp0))
}

binreg_loglik <- function(beta, X, y, w, link) {
  sum(w * binreg_link_terms(drop(X %*% beta), y, link)$ll)
}

# The Cholesky factor of the equilibrated information D^-1/2 H D^-1/2, with
# D = diag(H), and its condition number (LOGIT_SPEC.md, Section 1). ok is
# FALSE when a diagonal element is not positive or the factorization fails.
binreg_equilibrate <- function(H) {
  dH <- diag(H)
  if (any(!is.finite(H)) || any(dH <= 0)) return(list(ok = FALSE, kappa = Inf))
  s <- 1 / sqrt(dH)
  Hs <- H * outer(s, s)
  ev <- eigen(Hs, symmetric = TRUE, only.values = TRUE)$values
  kappa <- if (min(ev) > 0) max(ev) / min(ev) else Inf
  R <- tryCatch(chol(Hs), error = function(e) NULL)
  if (is.null(R)) return(list(ok = FALSE, kappa = kappa))
  list(ok = TRUE, kappa = kappa, s = s, R = R)
}

# H^-1 g and H^-1 from the equilibrated factor, mapped back to the original scale
binreg_solve <- function(eq, g) eq$s * backsolve(eq$R, forwardsolve(t(eq$R), eq$s * g))
binreg_inverse <- function(eq) chol2inv(eq$R) * outer(eq$s, eq$s)

# Newton-Raphson on the observed information, with step-halving and the
# convergence rule of ml_newton() (ml_common.R; LOGIT_SPEC.md, Section 1).
# X holds the identified columns, the intercept first; the start is the
# intercept F^-1(ybar), slopes 0. Returns the estimate and, at it, the per-row
# terms, score, information, its inverse, the last Newton direction, the
# condition-number history, the number of steps taken and the status.
binreg_newton <- function(X, y, w, link, max_iter = 300) {
  k <- ncol(X)
  ybar <- sum(w * y) / sum(w)
  beta <- c(if (link == "logit") stats::qlogis(ybar) else stats::qnorm(ybar), rep(0, k - 1))
  evaluate <- function(beta) {
    eta <- drop(X %*% beta)
    lt <- binreg_link_terms(eta, y, link)
    list(ll = sum(w * lt$ll), g = colSums(X * (w * lt$lambda)), H = crossprod(X, X * (w * lt$h)),
         eta = eta, terms = lt)
  }
  nr <- ml_newton(beta, evaluate, function(b) binreg_loglik(b, X, y, w, link), max_iter = max_iter)
  list(beta = nr$theta, eta = nr$state$eta, terms = nr$state$terms, ll = nr$ll, g = nr$g, H = nr$H,
       Hinv = nr$Hinv, d = nr$d, kappas = nr$kappas, iterations = nr$iterations, status = nr$status,
       criterion = nr$criterion)
}
