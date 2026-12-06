# fracreg_ml.R
#
# The Bernoulli quasi-likelihood of fracreg_fit() (FRACTIONAL_SPEC.md,
# Section 1, "The objective" and "Estimation"): the per-row terms on the log
# scale for any y in [0, 1], the log pseudolikelihood, and Newton-Raphson
# through ml_newton() (ml_common.R). Base R only.

# Per-row pieces at index eta, for y in [0, 1], on the log scale:
#   ll       y log G(eta) + (1 - y) log(1 - G(eta)), each term dropped when
#            its weight y or 1 - y is 0 (so a row at 0 or 1 whose fitted value
#            rounds to its own boundary contributes 0, not a missing value)
#   lambda   d ll / d eta: logit y - G; probit y r1 - (1 - y) r0, with
#            r1 = phi / Phi(eta) and r0 = phi / Phi(-eta), from logs
#   h        -d^2 ll / d eta^2, the observed-information weight: logit
#            G (1 - G); probit y r1 (r1 + eta) + (1 - y) r0 (r0 - eta), in
#            (0, 1) for every y in [0, 1] (Section 1, "Concavity"), clamped to
#            [0, 1] to remove rounding outside it
#   log_min  min(log G(eta), log(1 - G(eta))), for the boundary check (C1)
# For y in {0, 1} these are binreg_link_terms()'s.
fracreg_link_terms <- function(eta, y, link) {
  if (link == "logit") {
    lp1 <- stats::plogis(eta, log.p = TRUE)
    lp0 <- stats::plogis(-eta, log.p = TRUE)
    lambda <- y - exp(lp1)
    h <- exp(lp1 + lp0)
  } else {
    lp1 <- stats::pnorm(eta, log.p = TRUE)
    lp0 <- stats::pnorm(-eta, log.p = TRUE)
    ld <- stats::dnorm(eta, log = TRUE)
    r1 <- exp(ld - lp1)
    r0 <- exp(ld - lp0)
    lambda <- ifelse(y > 0, y * r1, 0) - ifelse(y < 1, (1 - y) * r0, 0)
    h <- pmin(pmax(ifelse(y > 0, y * r1 * (r1 + eta), 0) + ifelse(y < 1, (1 - y) * r0 * (r0 - eta), 0), 0), 1)
  }
  ll <- ifelse(y > 0, y * lp1, 0) + ifelse(y < 1, (1 - y) * lp0, 0)
  list(ll = ll, lambda = lambda, h = h, log_min = pmin(lp1, lp0))
}

fracreg_loglik <- function(beta, X, y, w, link) {
  sum(w * fracreg_link_terms(drop(X %*% beta), y, link)$ll)
}

# Newton-Raphson on the observed information (ml_newton()), from the
# intercept-only maximizer: the intercept G^-1(ybar_w), the slopes 0. X holds
# the identified columns, the intercept first. Returns the estimate and, at
# it, the per-row terms, score, information, its inverse, the last Newton
# direction, the condition-number history, the number of steps and the status.
fracreg_newton <- function(X, y, w, link, max_iter = 300) {
  ybar <- sum(w * y) / sum(w)
  beta <- c(if (link == "logit") stats::qlogis(ybar) else stats::qnorm(ybar), rep(0, ncol(X) - 1))
  evaluate <- function(beta) {
    eta <- drop(X %*% beta)
    lt <- fracreg_link_terms(eta, y, link)
    list(ll = sum(w * lt$ll), g = colSums(X * (w * lt$lambda)), H = crossprod(X, X * (w * lt$h)),
         eta = eta, terms = lt)
  }
  nr <- ml_newton(beta, evaluate, function(b) fracreg_loglik(b, X, y, w, link), max_iter = max_iter)
  list(beta = nr$theta, eta = nr$state$eta, terms = nr$state$terms, ll = nr$ll, g = nr$g, H = nr$H,
       Hinv = nr$Hinv, d = nr$d, kappas = nr$kappas, iterations = nr$iterations, status = nr$status,
       criterion = nr$criterion)
}
