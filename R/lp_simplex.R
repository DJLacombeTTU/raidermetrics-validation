# lp_simplex.R
#
# A small dense simplex for the support function of the polytope
#   P = {d : A d <= 0, -1 <= d_l <= 1}:
# for each row c of C, h(c) = max over P of c'd, with a maximizing vertex
# (COUNT_SPEC.md, Section 9, Z1, step 6, the separation search). Base R only.
#
# Solved through the dual, which has one equality row per column of A:
#   min 1'(p + q)  subject to  A'v + p - q = c,  v, p, q >= 0.
# It is always feasible and bounded below by 0, and at an optimal basis its
# simplex multipliers y are a maximizing d: the reduced costs -a_j'y >= 0
# (a_j a row of A), 1 - y_l >= 0 and 1 + y_l >= 0 say y is in P, and
# h(c) = c'y. The first c is solved by the primal simplex from the basis of
# p_l or q_l (by the sign of c_l), which is feasible; each later c by the dual
# simplex from the previous optimal basis, which stays dual feasible because
# the costs do not change, so most rows need no pivot. Bland's rule (the
# smallest index) chooses both the entering and the leaving variable, against
# cycling. The basis inverse is recomputed at each pivot (it is k x k).
# A pivot element must exceed piv_tol in magnitude: script 54's design A,
# replication 463, has a degenerate basis whose dual pivot element was
# -3.0e-9, rounding error on an exact 0, and taking it made the basis
# singular. tol is the tolerance on reduced costs and basic values.
#
# Returns h (length nrow(C)), d (nrow(C) x k, each row a maximizing vertex)
# and the number of pivots per row. With skip_covered, a row that a vertex
# already found makes positive (c'd > h_tol) is not solved: its h and d are
# NA and covered is TRUE. With dual, also x (nrow(C) x (nrow(A) + 2k)), each
# row the solution (v, p, q) of the dual problem: an optimality certificate,
# since c'd = 1'(p + q) with both points feasible.
lp_cone_support <- function(A, C, tol = 1e-9, piv_tol = 1e-7, max_pivots = 50 * (nrow(A) + ncol(A)),
                            skip_covered = FALSE, h_tol = 1e-8, dual = FALSE) {
  k <- ncol(A)
  m <- nrow(A)
  M <- cbind(t(A), diag(k), -diag(k))
  cost <- c(rep(0, m), rep(1, 2 * k))
  h <- numeric(nrow(C))
  d <- matrix(NA_real_, nrow(C), k)
  pivots <- integer(nrow(C))
  covered <- logical(nrow(C))
  x <- if (dual) matrix(NA_real_, nrow(C), ncol(M)) else NULL
  basis <- NULL
  Binv <- NULL
  for (i in seq_len(nrow(C))) {
    if (covered[i]) {
      h[i] <- NA_real_
      next
    }
    b <- C[i, ]
    piv <- 0L
    if (is.null(basis)) {
      # The primal simplex from the feasible basis of p and q
      basis <- m + ifelse(b >= 0, seq_len(k), k + seq_len(k))
      Binv <- solve(M[, basis, drop = FALSE])
      repeat {
        y <- drop(crossprod(Binv, cost[basis]))
        rc <- cost - drop(crossprod(M, y))
        rc[basis] <- 0
        enter <- which(rc < -tol)
        if (!length(enter)) break
        j <- enter[1]
        u <- drop(Binv %*% M[, j])
        xB <- drop(Binv %*% b)
        rows <- which(u > piv_tol)
        if (!length(rows)) stop("lp_cone_support: unbounded dual, which cannot happen")
        ratio <- pmax(xB[rows], 0) / u[rows]
        tie <- rows[ratio <= min(ratio) + tol]
        r <- tie[which.min(basis[tie])]
        basis[r] <- j
        Binv <- solve(M[, basis, drop = FALSE])
        piv <- piv + 1L
        if (piv > max_pivots) stop("lp_cone_support: pivot limit reached")
      }
    }
    # The dual simplex from the current (dual feasible) basis
    repeat {
      xB <- drop(Binv %*% b)
      bad <- which(xB < -tol)
      if (!length(bad)) break
      r <- bad[which.min(basis[bad])]
      y <- drop(crossprod(Binv, cost[basis]))
      rc <- pmax(cost - drop(crossprod(M, y)), 0)
      alpha <- drop(Binv[r, , drop = FALSE] %*% M)
      alpha[basis] <- 0
      cand <- which(alpha < -piv_tol)
      if (!length(cand)) stop("lp_cone_support: infeasible dual, which cannot happen")
      ratio <- rc[cand] / (-alpha[cand])
      j <- cand[ratio <= min(ratio) + tol][1]
      basis[r] <- j
      Binv <- solve(M[, basis, drop = FALSE])
      piv <- piv + 1L
      if (piv > max_pivots) stop("lp_cone_support: pivot limit reached")
    }
    y <- drop(crossprod(Binv, cost[basis]))
    h[i] <- sum(b * y)
    d[i, ] <- y
    pivots[i] <- piv
    if (dual) {
      x[i, ] <- 0
      x[i, basis] <- drop(Binv %*% b)
    }
    if (skip_covered && h[i] > h_tol) {
      later <- seq_len(nrow(C)) > i
      covered[later & drop(C %*% y) > h_tol] <- TRUE
    }
  }
  out <- list(h = h, d = d, pivots = pivots, covered = covered)
  if (dual) out$x <- x
  out
}
