# test-lp-simplex.R
#
# lp_cone_support() (R/lp_simplex.R), the support function of
# P = {d : A d <= 0, -1 <= d_l <= 1}, against the maximum over P's vertices
# found by enumerating every set of three constraints (k = 3), and on script
# 54's design A, replication 463, by its optimality certificate. Script 55
# compares it with lpSolve on the shapes of designs A and B.

brute_support <- function(A, cvec) {
  k <- ncol(A)
  G <- rbind(A, diag(k), -diag(k))
  g <- c(rep(0, nrow(A)), rep(1, 2 * k))
  best <- -Inf
  for (s in utils::combn(nrow(G), k, simplify = FALSE)) {
    M <- G[s, , drop = FALSE]
    if (abs(det(M)) < 1e-10) next
    v <- solve(M, g[s])
    if (all(G %*% v <= g + 1e-9)) best <- max(best, sum(cvec * v))
  }
  best
}

test_that("lp_cone_support agrees with vertex enumeration and returns a maximizing point of P", {
  set.seed(5510)
  for (p in 1:40) {
    m <- c(1, 2, 3, 6, 12)[(p - 1) %% 5 + 1]
    A <- matrix(stats::rnorm(m * 3), m, 3)
    if (p %% 4 == 0) A[, 1] <- abs(A[, 1])
    if (p %% 7 == 0) A <- rbind(A, A[1, ])
    C <- matrix(stats::rnorm(15 * 3), 15, 3)
    res <- lp_cone_support(A, C)
    for (i in seq_len(nrow(C))) {
      lab <- sprintf("problem %d, row %d", p, i)
      expect_equal(res$h[i], brute_support(A, C[i, ]), tolerance = 1e-9, label = lab)
      expect_lte(max(A %*% res$d[i, ]), 1e-9, label = lab)
      expect_lte(max(abs(res$d[i, ])), 1 + 1e-9, label = lab)
      expect_equal(sum(C[i, ] * res$d[i, ]), res$h[i], tolerance = 1e-12, label = lab)
    }
  }
})

test_that("skip_covered solves only rows no earlier vertex separates, and finds the same separated rows", {
  set.seed(5511)
  n <- 400
  Z <- cbind(1, stats::rnorm(n), stats::rbinom(n, 1, 0.4))
  zero <- Z[, 2] > 1.2 | stats::runif(n) < 0.4
  full <- lp_cone_support(Z[!zero, ], Z[zero, ])
  skip <- lp_cone_support(Z[!zero, ], Z[zero, ], skip_covered = TRUE)
  expect_true(any(full$h > 1e-8))
  expect_identical(skip$covered | skip$h > 1e-8, full$h > 1e-8)
  expect_equal(skip$h[!skip$covered], full$h[!skip$covered], tolerance = 1e-9)
  expect_true(all(is.na(skip$h[skip$covered])))
})

test_that("a degenerate basis with a pivot element of rounding size: every row solved, with a certificate", {
  # Script 54's design A, replication 463, drawn as the script draws it: the
  # inflation design (1, x2, x4, Middle, High), scaled as
  # countreg_zi_separation() scales it. Its dual pivot element at row 877 was
  # -3.0e-9, an exact 0 in rounding error, and took the basis to rank 4
  b <- read_sim_pw()
  f1c <- as.integer(b$f1)
  n <- nrow(b)
  eta0 <- -2.934827518208 + 0.5 * b$x1 - 0.4 * b$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
  pi_true <- stats::plogis(-1.2 + 0.6 * b$x2 - 0.5 * (f1c == 3))
  G <- length(unique(b$cluster_id))
  set.seed(46261027 + 463)
  months <- sample.int(31, n, replace = TRUE) + 5L
  a_g <- stats::rnorm(G)
  V <- stats::runif(n)
  U <- stats::runif(n)
  y <- ifelse(V < pi_true, 0, stats::qpois(U, months * exp(eta0) * exp(0.3 * a_g[b$cluster_id] - 0.045)))
  # x3's cluster and row draws, then x4
  invisible(stats::rnorm(G))
  invisible(stats::rnorm(n))
  x4 <- stats::rnorm(n)
  Z <- cbind(1, b$x2, x4, f1c == 2, f1c == 3)
  Z <- sweep(Z, 2, apply(abs(Z), 2, max), "/")
  A <- Z[y > 0, ]
  C <- Z[y == 0, ]
  expect_identical(c(nrow(A), nrow(C)), c(1081L, 919L))
  res <- lp_cone_support(A, C, dual = TRUE)
  k <- ncol(A)
  m <- nrow(A)
  # the certificate: d in P, (v, p, q) >= 0 with A'v + p - q = c, and
  # c'd = 1'(p + q), so both are optimal
  expect_lte(max(A %*% t(res$d)), 1e-9)
  expect_lte(max(abs(res$d)), 1 + 1e-9)
  expect_gte(min(res$x), -1e-9)
  expect_lte(max(abs(res$x[, seq_len(m)] %*% A + res$x[, m + seq_len(k)] - res$x[, m + k + seq_len(k)] - C)), 1e-9)
  expect_equal(res$h, rowSums(res$x[, m + seq_len(2 * k)]), tolerance = 1e-9)
  expect_equal(res$h, rowSums(C * res$d), tolerance = 1e-12)
  expect_true(any(res$h > 1e-8))
})
