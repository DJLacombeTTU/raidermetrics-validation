# ordreg_tests.R
#
# Tests for ordreg_fit() (ORDINAL_SPEC.md, Section 1, Inference and The Brant
# test): the model test on the slopes and the Brant test of proportional
# odds; for the generalized model (O3g), the test of the constraints, the
# pre-fit separation check, the relative information of C2c and the
# predictors and thresholds a separation rejection names. Base R only.

# The model test on the k slopes, following Stata's ologit and oprobit:
#   no slopes:            LR chi2 = 0 on 0 df under OIM, a missing Wald chi2
#                         on 0 df otherwise; p missing; note no_slopes
#   OIM:                  LR = 2 (ll - ll0) on k df
#   robust or clustered:  Wald b' V_bb^-1 b on k df when V (slopes and
#                         thresholds) has full rank; otherwise missing, on
#                         max(rank(V) - (J - 1), 0) df, with note
#                         wald_unavailable_rank
# V is the variance of (beta, kappa), the slopes first.
ordreg_model_test <- function(seType, beta, V, ll, ll0, J) {
  k <- length(beta)
  p <- nrow(V)
  type <- if (seType == "oim") "LR" else "Wald"
  if (k == 0) {
    return(list(chi2 = if (type == "LR") 0 else NA_real_, df = 0L, p = NA_real_, type = type,
                note = rm_note("no_slopes")))
  }
  if (type == "LR") {
    chi2 <- 2 * (ll - ll0)
    return(list(chi2 = chi2, df = k, p = stats::pchisq(chi2, k, lower.tail = FALSE), type = type, note = NULL))
  }
  r <- vcov_rank(V)
  if (r < p) {
    return(list(chi2 = NA_real_, df = max(r - (J - 1L), 0L), p = NA_real_, type = type,
                note = rm_note("wald_unavailable_rank", rank = r, k = p)))
  }
  s <- seq_len(k)
  chi2 <- wald_quad(beta, V[s, s, drop = FALSE])
  list(chi2 = chi2, df = k, p = stats::pchisq(chi2, k, lower.tail = FALSE), type = type, note = NULL)
}

# The Brant test (Brant 1990; Long and Freese's brant), for an unweighted
# logit fit. For each threshold j, the binary logit of 1(y > j) on Z = (1, X),
# X the identified slope columns, by binreg_newton(). With H_j the information
# of fit j and pi_j its fitted probabilities, the coefficient vectors have the
# covariance blocks, for j <= m,
#   V_jm = H_j^-1 Z' diag(pi_m (1 - pi_j)) Z H_m^-1,
# computed with the full inverses, the intercept included; the slopes'
# covariance is the slope block of each V_jm (owner decision, O3 design). With
# D the contrasts b_1 - b_j, j = 2 .. J-1, the overall statistic is
# (D b)' (D V D')^-1 (D b) on (J - 2) k df, and each term's uses only its own
# contrasts, on J - 2 df.
# A binary fit is unavailable when one of its columns separates the split (a
# 0/1 column whose rows with value 1 all fall on one side, or a covariate
# ordering the split, as binreg_covariate_separation()), when it does not
# converge, or when it meets the separation_combination rule or C2c (a slope
# whose information H_pp / sum z_p^2 is below 1e-10: a split separated by a
# combination of columns, where the binary fit converges once the boundary
# rows' terms underflow). The test is then not computed: status
# "unavailable", with the threshold j.
# Returns status ("ok" or "unavailable"), the threshold j when unavailable,
# and the table: term ("_all" first, then each slope key), chi2, df, p.
ordreg_brant <- function(X, y, J) {
  n <- length(y)
  k <- ncol(X)
  Z <- cbind(intercept = 1, X)
  w1 <- rep(1, n)
  slopes_z <- 1 + seq_len(k)
  fits <- vector("list", J - 1)
  for (j in seq_len(J - 1)) {
    yb <- as.numeric(y > j)
    if (ordreg_split_separated(Z, yb)) return(list(status = "unavailable", threshold = j, table = NULL))
    nr <- binreg_newton(Z, yb, w1, "logit")
    sep <- binreg_combination_check(nr, Z, yb, w1, "logit")
    # C2c for the binary fit: a slope carried only by rows at the boundary
    # (a split separated by a combination, where the fit converges once the
    # boundary rows' terms underflow)
    rel <- diag(nr$H)[slopes_z] / colSums(Z[, slopes_z, drop = FALSE]^2)
    if (nr$status != "converged" || sep$reject || any(rel < 1e-10)) {
      return(list(status = "unavailable", threshold = j, table = NULL))
    }
    fits[[j]] <- list(b = nr$beta, Hinv = nr$Hinv, pi = stats::plogis(drop(Z %*% nr$beta)))
  }
  m1 <- J - 1
  slopes <- 1 + seq_len(k)
  bstar <- unlist(lapply(fits, function(f) f$b[slopes]))
  Vstar <- matrix(0, m1 * k, m1 * k)
  blk <- function(j) (j - 1) * k + seq_len(k)
  for (j in seq_len(m1)) {
    for (m in j:m1) {
      wjm <- fits[[m]]$pi * (1 - fits[[j]]$pi)
      Vjm <- fits[[j]]$Hinv %*% crossprod(Z, Z * wjm) %*% fits[[m]]$Hinv
      Vstar[blk(j), blk(m)] <- Vjm[slopes, slopes]
      if (m != j) Vstar[blk(m), blk(j)] <- t(Vjm[slopes, slopes])
    }
  }
  D <- matrix(0, (m1 - 1) * k, m1 * k)
  for (j in 2:m1) {
    rows <- (j - 2) * k + seq_len(k)
    D[cbind(rows, blk(1))] <- 1
    D[cbind(rows, blk(j))] <- -1
  }
  wald <- function(Dr) {
    d <- drop(Dr %*% bstar)
    wald_quad(d, Dr %*% Vstar %*% t(Dr))
  }
  chi2 <- wald(D)
  terms <- colnames(X)
  per <- vapply(seq_len(k), function(v) wald(D[(seq_len(m1 - 1) - 1) * k + v, , drop = FALSE]), 0)
  df <- c((m1 - 1) * k, rep(m1 - 1, k))
  stat <- c(chi2, per)
  list(status = "ok", threshold = NA_integer_,
       table = data.frame(term = c("_all", terms), chi2 = stat, df = as.integer(df),
                          p = stats::pchisq(stat, df, lower.tail = FALSE), stringsAsFactors = FALSE))
}

# Whether one column of Z separates the binary split yb: a 0/1 column whose
# rows with value 1 all have the same outcome, or a covariate that orders the
# split completely or quasi-completely (binreg's single-covariate rule)
ordreg_split_separated <- function(Z, yb) {
  for (c in colnames(Z)[-1]) {
    x <- Z[, c]
    if (length(unique(x)) < 2) next
    if (all(x %in% c(0, 1))) {
      if (length(unique(yb[x == 1])) == 1) return(TRUE)
      next
    }
    x0 <- x[yb == 0]
    x1 <- x[yb == 1]
    if (max(x0) <= min(x1) || min(x0) >= max(x1)) return(TRUE)
  }
  FALSE
}

# The test of the proportional odds constraints (ORDINAL_SPEC.md, Section 1,
# The test of the constraints; recommendation 10), H0: gamma_v1 = ... =
# gamma_v,J-1 for each of the kv varying columns, on q = (J - 2) kv df:
#   LR = 2 (ll - ll_po) under model-based SEs without weights;
#   otherwise Wald (R theta)' (R V R')^-1 (R theta), R the contrasts
#   gamma_vj - gamma_v1, j = 2, ..., J - 1, V the selected variance;
#     missing when R V R' does not have full rank q (vcov_rank(), the rule
#     of wald_unavailable_rank), with note constraint_test_rank carrying G
#     (NA unless clustered), the rank r and q; also missing when the solve
#     fails.
# With clustered SEs the Wald statistic is also referred to F(q, G - 1) as
# W / q (stored, not shown; missing with the statistic). theta and V in the
# generalized layout (ordreg_ml.R). ll_po is NA when the proportional odds
# fit did not converge: the test is then missing (note
# constraint_test_unavailable).
ordreg_constraint_test <- function(type, theta, V, kp, kv, J, ll, ll_po, G = NA_integer_) {
  q <- (J - 2L) * kv
  out <- list(type = type, chi2 = NA_real_, df = q, p = NA_real_, f = NULL)
  if (is.na(ll_po)) return(out)
  if (type == "LR") {
    out$chi2 <- 2 * (ll - ll_po)
    out$p <- stats::pchisq(out$chi2, q, lower.tail = FALSE)
    return(out)
  }
  R <- matrix(0, q, length(theta))
  r <- 0
  for (c in seq_len(kv)) {
    for (j in 2:(J - 1)) {
      r <- r + 1
      R[r, ordreg_coef_index(kp + c, j, kp, kv)] <- 1
      R[r, ordreg_coef_index(kp + c, 1, kp, kv)] <- -1
    }
  }
  d <- drop(R %*% theta)
  M <- R %*% V %*% t(R)
  r <- vcov_rank(M)
  if (r < q) {
    out$note <- rm_note("constraint_test_rank", G = G, rank = r, q = q)
    if (!is.na(G)) out$f <- list(stat = NA_real_, df1 = q, df2 = G - 1L, p = NA_real_)
    return(out)
  }
  W <- tryCatch(wald_quad(d, M), error = function(e) NA_real_)
  out$chi2 <- W
  out$p <- stats::pchisq(W, q, lower.tail = FALSE)
  if (!is.na(G)) {
    out$f <- list(stat = W / q, df1 = q, df2 = G - 1L, p = stats::pf(W / q, q, G - 1L, lower.tail = FALSE))
  }
  out
}

# The pre-fit separation check of the generalized model (separation_vary;
# ORDINAL_SPEC.md, Section 1, Perfect prediction). Varying column c
# separates the binary split 1(y > j) when, in the estimation sample (after
# listwise deletion and the dropping of zero and negative weights),
#   max(x_c | y <= j) <= min(x_c | y > j)  or  min(x_c | y <= j) >= max(x_c | y > j),
# completely when the inequality is strict, quasi-completely otherwise. For a
# 0/1 column (an indicator or a factor level) this means its rows with value
# 1, or its rows with value 0, all lie on one side of the split. Column c's
# coefficient at threshold j is then infinite or not identified, so the
# model is rejected before it is fitted. Columns constant in the sample are
# skipped (the collinearity step has already dropped them). Returns one row
# per (column, threshold): key, variable, level, label, threshold,
# threshold_label, complete (TRUE for complete separation); no rows when
# none separates.
ordreg_vary_split_check <- function(X, y, J, kp, kv, terms, labels) {
  thr_lab <- ordreg_threshold_labels(labels)
  hit <- matrix(FALSE, kv, J - 1)
  strict <- matrix(FALSE, kv, J - 1)
  for (c in seq_len(kv)) {
    x <- X[, kp + c]
    if (length(unique(x)) < 2) next
    for (j in seq_len(J - 1)) {
      x0 <- x[y <= j]
      x1 <- x[y > j]
      above <- max(x0) <= min(x1)
      below <- min(x0) >= max(x1)
      hit[c, j] <- above || below
      strict[c, j] <- (above && max(x0) < min(x1)) || (below && min(x0) > max(x1))
    }
  }
  ordreg_vary_pairs(X, kp, kv, hit, terms, thr_lab, complete = strict)
}

# The relative information of each slope coefficient, for C2c of the
# separation rule (ORDINAL_SPEC.md, Section 1): H_pp / sum_i w_i (a_u,ip^2 +
# a_l,ip^2), H the observed information (unequilibrated) at the final iterate
# and a_u, a_l the bound vectors (A). It falls toward 0 for a coefficient
# carried only by rows at the boundary. n_slopes: the slope coefficients come
# first in theta.
ordreg_rel_info <- function(H, A, w, n_slopes) {
  if (is.null(H) || n_slopes == 0) return(numeric(0))
  s <- seq_len(n_slopes)
  diag(H)[s] / (colSums(A$Au[, s, drop = FALSE]^2 * w) + colSums(A$Al[, s, drop = FALSE]^2 * w))
}

# The varying coefficients of a generalized fit rejected after fitting
# (separation_vary_combination): those whose relative information is below
# the C2c limit, 1e-10. When C2c does not hold (the rejection came from C2a
# or C2b), the coefficients whose share of the last Newton direction, |d_cj|
# times the column's standard deviation, is at least a tenth of the largest
# share, among the thresholds where C1 holds. Attribute "method": "c2c" or
# "direction".
ordreg_vary_combination <- function(X, J, kp, kv, rel, c1_thr, d, terms, labels) {
  thr_lab <- ordreg_threshold_labels(labels)
  low <- matrix(FALSE, kv, J - 1)
  for (c in seq_len(kv)) {
    for (j in seq_len(J - 1)) low[c, j] <- rel[ordreg_coef_index(kp + c, j, kp, kv)] < 1e-10
  }
  method <- "c2c"
  if (!any(low)) {
    method <- "direction"
    if (!is.null(d)) {
      s <- apply(X[, kp + seq_len(kv), drop = FALSE], 2, stats::sd)
      share <- matrix(0, kv, J - 1)
      for (c in seq_len(kv)) {
        for (j in seq_len(J - 1)) share[c, j] <- abs(d[ordreg_coef_index(kp + c, j, kp, kv)]) * s[c]
      }
      share[, !c1_thr] <- 0
      if (max(share) > 0) low <- share >= 0.1 * max(share)
    }
  }
  out <- ordreg_vary_pairs(X, kp, kv, low, terms, thr_lab)
  attr(out, "method") <- method
  out
}

# The (column, threshold) rows of a logical kv x (J - 1) matrix
ordreg_vary_pairs <- function(X, kp, kv, hit, terms, thr_lab, complete = NULL) {
  keys <- colnames(X)[kp + seq_len(kv)]
  idx <- which(hit, arr.ind = TRUE)
  idx <- idx[order(idx[, 1], idx[, 2]), , drop = FALSE]
  m <- match(keys[idx[, 1]], terms$key)
  out <- data.frame(key = keys[idx[, 1]], variable = terms$variable[m], level = terms$level[m],
                    label = terms$label[m], threshold = as.integer(idx[, 2]), threshold_label = thr_lab[idx[, 2]],
                    stringsAsFactors = FALSE)
  if (!is.null(complete)) out$complete <- complete[idx]
  rownames(out) <- NULL
  out
}

# C2c of the separation rule (ORDINAL_SPEC.md, Section 1): some slope
# coefficient's relative information (ordreg_rel_info()) is below 1e-10. The
# rule then rejects on C1 together with C2a, C2b or C2c. In the proportional
# odds model (always = FALSE) c2c and min_rel_info join the diagnostics only
# when C2c decides (it holds and C2a and C2b do not), so every fit and
# rejection it does not decide is returned exactly as before C2c existed; in
# the generalized model (always = TRUE) they are always recorded, with the
# per-coefficient values in rel_info.
ordreg_c2c <- function(sep, H, A, w, n_slopes, always = TRUE) {
  rel <- ordreg_rel_info(H, A, w, n_slopes)
  c2c <- length(rel) > 0 && any(rel < 1e-10)
  if (always || (c2c && !sep$c2a && !sep$c2b)) {
    sep$c2c <- c2c
    sep$min_rel_info <- if (length(rel)) min(rel) else NA_real_
    sep$reject <- sep$c1 && (sep$c2a || sep$c2b || c2c)
  }
  if (always) sep$rel_info <- rel
  sep
}
