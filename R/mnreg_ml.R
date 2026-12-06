# mnreg_ml.R
#
# Maximum likelihood for mnreg_fit(), the multinomial logit
# (MULTINOMIAL_SPEC.md, Section 1): the probabilities on the log scale, the
# log likelihood, the score and the observed information (equal to the
# expected information for the logit), Newton-Raphson through ml_newton()
# (ml_common.R) for either link (the probit's pieces are in mnreg_probit.R),
# a fit under linear constraints theta = A phi (the LR tests), and the start.
# Base R only.
#
# X holds the identified columns, the intercept first, labeled by term key;
# y the outcome's category index 1 .. J; w the weights (all 1 unweighted);
# base the base category. theta stacks the coefficients of the non-base
# categories in category order, ncol(X) each; mnreg_B() puts them in a
# ncol(X) x J matrix with a zero column for the base.

mnreg_B <- function(theta, k, J, base) {
  B <- matrix(0, k, J)
  B[, -base] <- theta
  B
}

# log P_ij for every row and category, by log-sum-exp after subtracting each
# row's largest linear predictor, so no probability is formed by subtraction
mnreg_log_probs <- function(X, B) {
  E <- X %*% B
  m <- apply(E, 1, max)
  E - (m + log(rowSums(exp(E - m))))
}

mnreg_loglik <- function(theta, X, y, w, J, base) {
  lp <- mnreg_log_probs(X, mnreg_B(theta, ncol(X), J, base))
  sum(w * lp[cbind(seq_len(nrow(X)), y)])
}

# The log likelihood, the score, the observed information and the per-row
# pieces at theta. The score of row i in equation r is w_i (y_ir - P_ir) x_i;
# the information block (r, s) is sum_i w_i P_ir (delta_rs - P_is) x_i x_i'.
# log_boundary is each row's smallest log probability among the categories it
# does not have (the separation rule's C1, MULTINOMIAL_SPEC.md, Section 1).
mnreg_evaluate <- function(theta, X, y, w, J, base) {
  n <- nrow(X)
  k <- ncol(X)
  eqs <- setdiff(seq_len(J), base)
  lp <- mnreg_log_probs(X, mnreg_B(theta, k, J, base))
  P <- exp(lp)
  Y <- outer(y, seq_len(J), "==") * 1
  scores <- do.call(cbind, lapply(eqs, function(r) X * (Y[, r] - P[, r])))
  q <- length(eqs) * k
  H <- matrix(0, q, q)
  for (a in seq_along(eqs)) {
    for (b in seq_along(eqs)) {
      v <- w * P[, eqs[a]] * ((eqs[a] == eqs[b]) - P[, eqs[b]])
      H[(a - 1) * k + seq_len(k), (b - 1) * k + seq_len(k)] <- crossprod(X, X * v)
    }
  }
  other <- lp
  other[cbind(seq_len(n), y)] <- Inf
  list(ll = sum(w * lp[cbind(seq_len(n), y)]), g = colSums(scores * w), H = H, scores = scores,
       log_probs = lp, log_boundary = apply(other, 1, min))
}

# The start: the slopes 0 and each equation's intercept the log of its
# weighted share against the base's, the null model's estimate
mnreg_start <- function(y, w, J, base, k) {
  Wj <- vapply(seq_len(J), function(j) sum(w[y == j]), 0)
  B <- matrix(0, k, J)
  B[1, ] <- log(Wj / Wj[base])
  as.vector(B[, -base, drop = FALSE])
}

# Newton-Raphson, by ml_newton(); with A (q x p), the fit under theta = A phi
# from phi0, so that the returned theta is A phi. link "probit" uses the
# probit's evaluation, log likelihood and start (mnreg_probit.R).
mnreg_newton <- function(X, y, w, J, base, max_iter = 300, A = NULL, phi0 = NULL, link = "logit") {
  ev <- if (link == "logit") mnreg_evaluate else mnreg_probit_evaluate
  loglik <- if (link == "logit") mnreg_loglik else mnreg_probit_loglik
  if (is.null(A)) {
    start <- if (link == "logit") mnreg_start(y, w, J, base, ncol(X)) else mnreg_probit_start(y, w, J, base, ncol(X))
    nr <- ml_newton(start, function(theta) ev(theta, X, y, w, J, base),
                    function(theta) loglik(theta, X, y, w, J, base), max_iter = max_iter)
    nr$theta_full <- nr$theta
    return(nr)
  }
  evaluate <- function(phi) {
    e <- ev(drop(A %*% phi), X, y, w, J, base)
    e$g <- drop(crossprod(A, e$g))
    e$H <- crossprod(A, e$H %*% A)
    e
  }
  nr <- ml_newton(phi0, evaluate, function(phi) loglik(drop(A %*% phi), X, y, w, J, base), max_iter = max_iter)
  nr$theta_full <- drop(A %*% nr$theta)
  nr
}
