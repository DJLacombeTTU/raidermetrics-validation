# mnreg_probit.R
#
# The multinomial probit with independent errors for mnreg_fit()
# (MULTINOMIAL_SPEC.md, Section 1, The probit; MD3), in Stata's default
# normalization (every error's variance 1): the probabilities on the log scale
# by Dunnett's one-dimensional reduction and adaptive Gauss-Hermite quadrature
# at 40 nodes, the log likelihood, the score and the observed information, the
# start, and the probabilities' derivatives for the margins. Base R only.
#
# For row i and outcome j, with D_m = eta_ij - eta_im for the other outcomes m,
#   P_ij = int phi(z) prod_m Phi(z + D_m) dz = int exp(psi(z)) dz,
#   psi(z) = ln phi(z) + sum_m ln Phi(z + D_m),
# and, with lambda(u) = phi(u) / Phi(u) and u_m = z + D_m, every derivative
# in D is an integral of exp(psi) times
#   d P / d D_m:            lambda(u_m)
#   d2 P / d D_m^2:         -u_m lambda(u_m)
#   d2 P / d D_m d D_l:     lambda(u_m) lambda(u_l)        (l != m).
# The adaptive rule centres the nodes at the mode z^ of psi (strictly concave)
# and scales them by s^ = (-psi''(z^))^(-1/2): with the Gauss-Hermite nodes
# x_k and weights w_k for int exp(-t^2) f(t) dt and z_k = z^ + sqrt(2) s^ x_k,
#   P = sqrt(2) s^ sum_k w_k exp(x_k^2 + psi(z_k)),
# summed on the log scale, so that a probability far below the smallest
# double still has an accurate logarithm. The derivative integrals use the
# same nodes, as the node weights pi_k (the terms of the sum, divided by P).
#
# The nodes and the derivatives. The nodes depend on theta through z^ and s^.
# Within one evaluation (one Newton iteration) the nodes are held fixed: the
# score and the observed information are the exact first and second
# derivatives of the quadrature sum with that evaluation's nodes, and the
# dependence of the node placement on theta is not differentiated. Its effect
# is the derivative of the quadrature error with respect to the centre and
# scale, which is of the order of that error (MD3's budget, 1e-12 in ln P).
# Every evaluation places its nodes afresh at its own theta, so the log
# likelihood is a function of theta alone.
#
# Shapes follow mnreg_ml.R: X the identified columns (the intercept first), y
# the category indices 1 .. J, w the weights, base the base category, theta the
# non-base categories' coefficient vectors stacked in category order.

# The 40-node Gauss-Hermite rule for int exp(-t^2) f(t) dt, by Golub and
# Welsch's eigenvalue method, computed once when the package is built and
# symmetrized; log weights
mnreg_gh <- local({
  K <- 40
  i <- seq_len(K - 1)
  Jm <- matrix(0, K, K)
  Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- sqrt(i / 2)
  e <- eigen(Jm, symmetric = TRUE)
  o <- order(e$values)
  x <- e$values[o]
  w <- sqrt(pi) * e$vectors[1, o]^2
  list(x = (x - rev(x)) / 2, log_w = log((w + rev(w)) / 2))
})

# The inverse Mills ratio lambda(u) = phi(u) / Phi(u) and u + lambda(u). For
# u < -8 by the continued fraction of the Mills ratio,
#   lambda(-x) = x + 1 / (x + 2 / (x + 3 / (x + ...))),
# which avoids the cancellation of ln phi - ln Phi deep in the left tail and
# gives u + lambda without subtraction; otherwise from the logarithms (lp:
# ln Phi(u), when already computed).
mnreg_mills <- function(u, lp = stats::pnorm(u, log.p = TRUE)) {
  lam <- exp(stats::dnorm(u, log = TRUE) - lp)
  ul <- u + lam
  lo <- !is.na(u) & u < -8
  if (any(lo)) {
    x <- -u[lo]
    t <- x
    for (k in 60:2) t <- x + k / t
    lam[lo] <- x + 1 / t
    ul[lo] <- 1 / t
  }
  list(lambda = lam, u_lambda = ul)
}

# The adaptive rule for every row of D (n x m, the differences of one outcome
# against the m others). deriv 0: ln P; 1: also gam = (d P / d D) / P; 2: also
# hP = (d2 P / d D d D') / P, an n x m x m array. nodes: list(z, s) to hold the
# centres and scales fixed (otherwise each row's mode and curvature, found by
# Newton steps on psi'). Returns log_p, gam, hP and the nodes used.
mnreg_probit_quad <- function(D, deriv = 0, nodes = NULL) {
  n <- nrow(D)
  m <- ncol(D)
  if (is.null(nodes)) {
    # psi'(z) = -z + sum_m lambda(z + D_m) is convex and decreasing, so Newton
    # steps from 0 approach the root from below after the first step
    z <- numeric(n)
    for (it in 1:100) {
      d1 <- -z
      d2 <- rep(-1, n)
      for (a in seq_len(m)) {
        ml <- mnreg_mills(z + D[, a])
        d1 <- d1 + ml$lambda
        d2 <- d2 - ml$lambda * ml$u_lambda
      }
      step <- -d1 / d2
      z <- z + step
      if (all(abs(step) <= 1e-12 * (1 + abs(z)))) break
    }
    d2 <- rep(-1, n)
    for (a in seq_len(m)) {
      ml <- mnreg_mills(z + D[, a])
      d2 <- d2 - ml$lambda * ml$u_lambda
    }
    nodes <- list(z = z, s = 1 / sqrt(-d2))
  }
  K <- length(mnreg_gh$x)
  Z <- nodes$z + outer(sqrt(2) * nodes$s, mnreg_gh$x)
  la <- stats::dnorm(Z, log = TRUE) + matrix(mnreg_gh$log_w + mnreg_gh$x^2, n, K, byrow = TRUE)
  U <- vector("list", m)
  LP <- vector("list", m)
  for (a in seq_len(m)) {
    U[[a]] <- Z + D[, a]
    LP[[a]] <- stats::pnorm(U[[a]], log.p = TRUE)
    la <- la + LP[[a]]
  }
  top <- apply(la, 1, max)
  e <- exp(la - top)
  tot <- rowSums(e)
  out <- list(log_p = log(sqrt(2) * nodes$s) + top + log(tot), nodes = nodes)
  if (deriv >= 1) {
    pk <- e / tot
    L <- lapply(seq_len(m), function(a) matrix(mnreg_mills(U[[a]], LP[[a]])$lambda, n, K))
    out$gam <- vapply(L, function(l) rowSums(pk * l), numeric(n))
    if (n == 1) out$gam <- matrix(out$gam, 1)
    if (deriv >= 2) {
      hP <- array(0, c(n, m, m))
      for (a in seq_len(m)) {
        hP[, a, a] <- -rowSums(pk * U[[a]] * L[[a]])
        if (a < m) for (b in (a + 1):m) hP[, a, b] <- hP[, b, a] <- rowSums(pk * L[[a]] * L[[b]])
      }
      out$hP <- hP
    }
  }
  out
}

# The other categories of each category, in order: a J x (J - 1) matrix
mnreg_others <- function(J) t(vapply(seq_len(J), function(j) setdiff(seq_len(J), j), integer(J - 1)))

# The differences D (n x (J - 1)) of category j[i] against the others, for
# every row of the linear predictors E (n x J)
mnreg_probit_D <- function(E, j) {
  n <- nrow(E)
  O <- mnreg_others(ncol(E))[j, , drop = FALSE]
  matrix(E[cbind(seq_len(n), j)] - E[cbind(rep(seq_len(n), ncol(O)), as.vector(O))], n)
}

# ln P_ij for every row and category: an n x J matrix
mnreg_probit_log_probs <- function(X, B) {
  E <- X %*% B
  n <- nrow(X)
  vapply(seq_len(ncol(B)), function(j) mnreg_probit_quad(mnreg_probit_D(E, rep(j, n)))$log_p, numeric(n))
}

mnreg_probit_loglik <- function(theta, X, y, w, J, base) {
  E <- X %*% mnreg_B(theta, ncol(X), J, base)
  sum(w * mnreg_probit_quad(mnreg_probit_D(E, y))$log_p)
}

# The eta-gradient (n x J) and eta-Hessian (n x J x J) of a function of the
# differences D_m = eta_j - eta_O[m] (O the others of j), from its gradient G
# (n x m) and Hessian Hd (n x m x m) in D: d D_m / d eta_r = delta_rj -
# delta_rO[m]
mnreg_probit_chain <- function(G, Hd, j, J) {
  n <- nrow(G)
  O <- mnreg_others(J)[j, , drop = FALSE]
  i <- seq_len(n)
  m <- ncol(G)
  Ge <- matrix(0, n, J)
  Ge[cbind(i, j)] <- rowSums(G)
  for (a in seq_len(m)) Ge[cbind(i, O[, a])] <- -G[, a]
  He <- NULL
  if (!is.null(Hd)) {
    He <- array(0, c(n, J, J))
    He[cbind(i, j, j)] <- apply(Hd, 1, sum)
    for (a in seq_len(m)) {
      ca <- -apply(Hd[, , a, drop = FALSE], 1, sum)
      He[cbind(i, j, O[, a])] <- ca
      He[cbind(i, O[, a], j)] <- ca
      for (b in seq_len(m)) He[cbind(i, O[, a], O[, b])] <- Hd[, a, b]
    }
  }
  list(G = Ge, H = He)
}

# The log likelihood, the score, the observed information and the per-row
# pieces at theta, as mnreg_evaluate() returns them for the logit: from row
# i's own outcome, d ln P / d D = gam and d2 ln P / d D d D' = hP - gam gam',
# chained to eta and then to theta (d eta_r / d beta_r = x_i). scores are
# unweighted; g = colSums(w * scores); H is minus the Hessian of ll. nodes:
# the rule's centres and scales to hold fixed (the derivative checks).
mnreg_probit_evaluate <- function(theta, X, y, w, J, base, nodes = NULL) {
  n <- nrow(X)
  k <- ncol(X)
  eqs <- setdiff(seq_len(J), base)
  E <- X %*% mnreg_B(theta, k, J, base)
  qd <- mnreg_probit_quad(mnreg_probit_D(E, y), deriv = 2, nodes = nodes)
  Kd <- qd$hP
  for (a in seq_len(J - 1)) for (b in seq_len(J - 1)) Kd[, a, b] <- Kd[, a, b] - qd$gam[, a] * qd$gam[, b]
  ch <- mnreg_probit_chain(qd$gam, Kd, y, J)
  scores <- do.call(cbind, lapply(eqs, function(r) X * ch$G[, r]))
  q <- length(eqs) * k
  H <- matrix(0, q, q)
  for (a in seq_along(eqs)) {
    for (b in seq_along(eqs)) {
      H[(a - 1) * k + seq_len(k), (b - 1) * k + seq_len(k)] <- -crossprod(X, X * (w * ch$H[, eqs[a], eqs[b]]))
    }
  }
  list(ll = sum(w * qd$log_p), g = colSums(scores * w), H = H, scores = scores, nodes = qd$nodes)
}

# The start: the slopes 0 and the intercepts the null probit's, by Newton
# steps on the intercepts alone (J rows of the intercept, weighted by the
# categories' weighted counts) from sqrt(6) / pi times the logit's null
# intercepts, the scaling Stata's mprobit uses for its start; the scaled
# logit intercepts if those steps do not converge
mnreg_probit_start <- function(y, w, J, base, k) {
  Wj <- vapply(seq_len(J), function(j) sum(w[y == j]), 0)
  b0 <- sqrt(6) / pi * log(Wj / Wj[base])[-base]
  X0 <- matrix(1, J, 1)
  nr <- ml_newton(b0, function(t) mnreg_probit_evaluate(t, X0, seq_len(J), Wj, J, base),
                  function(t) mnreg_probit_loglik(t, X0, seq_len(J), Wj, J, base), max_iter = 50)
  B <- matrix(0, k, J)
  B[1, -base] <- if (nr$status == "converged") nr$theta else b0
  as.vector(B[, -base, drop = FALSE])
}

# The probabilities at the rows of X for every category, the weighted average
# over the rows of d P_j / d theta (J x q), and with second = TRUE each
# category's eta-gradient and eta-Hessian of P_j per row (the covariate
# effects' Jacobians): the counterpart of mnreg_prob_parts() (mnreg_margins.R)
mnreg_probit_prob_parts <- function(X, theta, w, J, base, second = FALSE) {
  k <- ncol(X)
  n <- nrow(X)
  B <- mnreg_B(theta, k, J, base)
  E <- X %*% B
  eqs <- setdiff(seq_len(J), base)
  W <- sum(w)
  P <- matrix(0, n, J)
  dP <- matrix(0, J, length(eqs) * k)
  Ge <- vector("list", J)
  He <- vector("list", J)
  for (j in seq_len(J)) {
    jj <- rep(j, n)
    qd <- mnreg_probit_quad(mnreg_probit_D(E, jj), deriv = if (second) 2 else 1)
    p <- exp(qd$log_p)
    P[, j] <- p
    ch <- mnreg_probit_chain(qd$gam * p, if (second) qd$hP * p else NULL, jj, J)
    dP[j, ] <- unlist(lapply(eqs, function(r) colSums(X * (w * ch$G[, r])) / W), use.names = FALSE)
    Ge[[j]] <- ch$G
    He[[j]] <- ch$H
  }
  list(P = P, B = B, dP = dP, eqs = eqs, G = Ge, H = He)
}
