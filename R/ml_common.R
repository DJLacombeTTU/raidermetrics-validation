# ml_common.R
#
# Maximum-likelihood machinery shared by binreg_fit() and ordreg_fit():
# Newton-Raphson on the equilibrated observed information with step-halving
# and the convergence rule (LOGIT_SPEC.md, Section 1, Estimation;
# ORDINAL_SPEC.md, Section 1, Estimation), and the separation_combination
# trigger. The equilibration itself is binreg_equilibrate(), binreg_solve()
# and binreg_inverse() in binreg_ml.R. Base R only.

# Newton-Raphson from theta. evaluate(theta) returns a list with the log
# likelihood ll, the score g and the observed information H at theta, and
# anything else the caller needs at the estimate (kept as `state`).
# loglik(theta) is the log likelihood alone, for step-halving. feasible(theta),
# when given, is checked first: a step to an infeasible theta is halved like
# one that lowers the log likelihood. Converged at the current theta when
#   g' H^-1 g <= 1e-20  and  max_j |d_j| / sqrt((H^-1)_jj) <= 1e-8,
# with d = H^-1 g the Newton step. A step is accepted when the log likelihood
# is finite and at least ll - 1e-12 (1 + |ll|), with up to 30 halvings.
# Returns the estimate and, at it, the evaluation, score, information, its
# inverse, the last Newton direction, the condition-number history, the
# number of steps taken and the status: "converged", "max_iter" (no
# convergence in max_iter steps), "singular" (the equilibrated information
# could not be factored) or "no_ascent" (step-halving found no step that
# keeps ll).
ml_newton <- function(theta, evaluate, loglik, feasible = NULL, max_iter = 300) {
  kappas <- numeric(0)
  status <- "max_iter"
  steps <- 0L
  repeat {
    state <- evaluate(theta)
    ll <- state$ll
    g <- state$g
    H <- state$H
    eq <- binreg_equilibrate(H)
    kappas <- c(kappas, eq$kappa)
    if (!eq$ok) {
      status <- "singular"
      d <- NULL
      Hinv <- NULL
      break
    }
    d <- binreg_solve(eq, g)
    Hinv <- binreg_inverse(eq)
    if (sum(g * d) <= 1e-20 && max(abs(d) / sqrt(diag(Hinv))) <= 1e-8) {
      status <- "converged"
      break
    }
    if (steps >= max_iter) break
    t <- 1
    accepted <- FALSE
    for (halving in 0:30) {
      theta_new <- theta + t * d
      ll_new <- if (is.null(feasible) || feasible(theta_new)) loglik(theta_new) else -Inf
      if (is.finite(ll_new) && ll_new >= ll - 1e-12 * (1 + abs(ll))) {
        accepted <- TRUE
        break
      }
      t <- t / 2
    }
    if (!accepted) {
      status <- "no_ascent"
      break
    }
    theta <- theta_new
    steps <- steps + 1L
  }
  list(theta = theta, state = state, ll = ll, g = g, H = H, Hinv = Hinv, d = d,
       kappas = kappas, iterations = steps, status = status,
       criterion = if (is.null(d)) NA_real_ else sum(g * d))
}

# The separation_combination trigger (LOGIT_SPEC.md and ORDINAL_SPEC.md,
# Section 1), evaluated on the result of ml_newton() however it stopped.
# log_boundary holds each row's boundary measure on the log scale: for the
# binary model min(log F, log(1 - F)); for the ordered model log(1 - P_i),
# P_i the probability of the row's own category.
#   C1  some row is at the boundary: log_boundary < log(2^-53);
#   C2  evidence that the likelihood is not identified, either
#       (a) along the last Newton direction d, ll(theta + t d) - ll(theta) >
#           1e-10 |ll| at every t = 2, 4, ..., 2^20; or
#       (b) the condition number of the equilibrated information rose at
#           least 10-fold at each of the last five iterations, exceeds 1e14,
#           or the information could not be factored.
# loglik(theta) returns -Inf where the likelihood is undefined, so (a) is
# false along a direction that leaves the parameter space. Returns whether to
# reject, the parts of the rule, and the margins to each threshold, for the
# calibration report.
ml_combination_check <- function(theta, d, ll, kappas, status, loglik, log_boundary) {
  log_tau <- -53 * log(2)
  n_boundary <- sum(log_boundary < log_tau)
  c1 <- n_boundary > 0

  rise <- NA_real_
  c2a <- FALSE
  if (!is.null(d)) {
    gains <- vapply(2^(1:20), function(t) loglik(theta + t * d) - ll, 0)
    rise <- min(gains) / abs(ll)
    c2a <- all(is.finite(gains)) && rise > 1e-10
  }

  m <- length(kappas)
  ratios <- if (m >= 6) kappas[(m - 4):m] / kappas[(m - 5):(m - 1)] else numeric(0)
  growth <- length(ratios) == 5 && all(is.finite(ratios)) && all(ratios >= 10)
  kappa_max <- max(kappas)
  c2b <- status == "singular" || kappa_max > 1e14 || growth

  list(reject = c1 && (c2a || c2b), n_boundary = n_boundary, c1 = c1, c2a = c2a, c2b = c2b,
       min_log_min = min(log_boundary), rise = rise, kappa_last = kappas[m], kappa_max = kappa_max,
       min_ratio_last5 = if (length(ratios)) min(ratios) else NA_real_)
}
