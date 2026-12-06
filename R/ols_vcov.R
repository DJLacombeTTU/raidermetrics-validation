# ols_vcov.R
#
# Variance estimators and the model F test for ols_fit(), each from the
# PILOT_SPEC.md Section 1 formula. Base R only (no sandwich). X1 holds the
# identified columns, u the residuals, A = (X1'X1)^-1, h the leverages, and
# k = ncol(X1). With probability weights w (Section 8), ols_fit() passes
# sqrt(w) X1 and sqrt(w) u, and A = (X1'WX1)^-1, so the HC1 and CR1 branches
# give the weighted formulas; classical and HC3 are not used with weights.

# Leverages within this distance of 1 count as h_ii = 1
leverage_one_tol <- 1e-10

ols_vcov <- function(seType, X1, u, A, h, g) {
  n <- nrow(X1)
  k <- ncol(X1)
  switch(seType,
    classical = sum(u^2) / (n - k) * A,
    hc1 = n / (n - k) * (A %*% crossprod(X1 * u) %*% A),
    hc3 = {
      if (any(h >= 1 - leverage_one_tol)) {
        # (1 - h_ii) is zero: Stata reports every SE as missing
        matrix(NA_real_, k, k)
      } else {
        A %*% crossprod(X1 * (u / (1 - h))) %*% A
      }
    },
    cluster = {
      G <- length(unique(g))
      G / (G - 1) * (n - 1) / (n - k) * (A %*% crossprod(rowsum(X1 * u, g)) %*% A)
    }
  )
}

# Rank of a variance matrix, from the eigenvalues of its correlation form. A
# matrix with any missing entry has rank 0, as Stata reports. Rank-deficient
# matrices give relative eigenvalues near 1e-16; full-rank ones are far above
# the 1e-10 threshold.
vcov_rank <- function(V) {
  if (anyNA(V)) return(0L)
  s <- sqrt(diag(V))
  pos <- s > 0
  if (!any(pos)) return(0L)
  C <- V[pos, pos, drop = FALSE] / outer(s[pos], s[pos])
  e <- eigen(C, symmetric = TRUE, only.values = TRUE)$values
  sum(e > 1e-10 * max(e))
}

# A Wald quadratic form b' V^-1 b, solved on the correlation scale of V, the
# scale vcov_rank() judges the rank on: with s = sqrt(diag(V)), z = b / s
# and C = V / (s s'), b' V^-1 b = z' C^-1 z. The number is the same, but the
# units of the columns cannot make solve() fail: a covariate multiplied by
# 1e8 gave V entries 1e16 apart and "system is computationally singular"
# (RELEASE_1_0_PLAN.md, R3, finding F1).
wald_quad <- function(b, V) {
  s <- sqrt(diag(V))
  s[!is.finite(s) | s <= 0] <- 1
  z <- b / s
  drop(crossprod(z, solve(V / outer(s, s), z)))
}

# The model F test, following Stata's regress:
#   no slopes:              F = 0 on (0, df_r), p missing
#   classical:              Wald F on (q, df_r)
#   robust or clustered:    Wald F on (q, df_r) when V has full rank k;
#                           otherwise F missing on (max(rank(V) - 1, 0), df_r)
# Returns F, df1, df2, p, and the note it needs (or NULL).
ols_f_test <- function(seType, b, V, df_r) {
  k <- length(b)
  q <- k - 1
  slopes <- seq_len(k)[-1]
  unavailable <- function(df1, rank) {
    list(F = NA_real_, df1 = df1, df2 = df_r, p = NA_real_,
         note = rm_note("f_unavailable_rank", rank = rank, k = k))
  }

  if (q == 0) {
    return(list(F = 0, df1 = 0L, df2 = df_r, p = NA_real_, note = rm_note("no_slopes")))
  }
  if (seType != "classical") {
    r <- vcov_rank(V)
    if (r < k) return(unavailable(max(r - 1L, 0L), r))
  }
  bs <- b[slopes]
  fstat <- tryCatch(
    wald_quad(bs, V[slopes, slopes, drop = FALSE]) / q,
    error = function(e) NA_real_
  )
  if (is.na(fstat)) return(unavailable(q, vcov_rank(V)))
  list(F = fstat, df1 = q, df2 = df_r, p = stats::pf(fstat, q, df_r, lower.tail = FALSE), note = NULL)
}
