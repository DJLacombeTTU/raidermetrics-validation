# ols_diag.R
#
# Linear Regression's diagnostics (DIAGNOSTICS_SPEC.md, Section 3) and the
# normal Q-Q plot's points (Section 5.5), new in 1.2.0 (phase V2). Internal
# functions: the jamovi layer (V5) calls them after ols_fit() and maps their
# footnote codes to the Section 8 wording (hard rule 6: codes and numbers
# here, never text). Base R and stats only.
#
# ols_diag_design() rebuilds what the tests need from the arguments of the
# ols_fit() call and its result, read only: the identified columns X of the
# design (ols_prepare() and collinear_columns(), as ols_fit() finds them),
# the outcome on the scale fitted (log or IHS, Sections 3.10 and 3.11 of
# INTERACTIONS_SPEC.md), the weights, the term record (R/terms_engine.R),
# and the fit's residuals, fitted values and notes. ols_fit() is not changed
# (the invariance rule, Section 1.2). Each test then takes that design:
#   ols_diag_bp()         Breusch-Pagan, Koenker's LM form (Section 3.1)
#   ols_diag_white()      White's test (Section 3.2)
#   ols_diag_vif()        variance inflation factors (Section 3.3)
#   ols_diag_reset()      Ramsey's RESET (Section 3.4)
#   ols_diag_normality()  skewness and kurtosis, and Shapiro-Wilk (Section 3.5)
#   ols_diag_qq()         the Q-Q points (Section 5.5)
#
# Availability (Section 3, V1-A and Q-L1; Section 3.6, failure behavior). A
# row is blank (its values NA) with its footnote codes, never the analysis:
#   diag_weights        probability weights: Breusch-Pagan, White, both
#                       normality rows and the Q-Q points (Stata refuses them)
#   diag_cluster        clustered SEs: Breusch-Pagan and White
#   diag_exact_fit      an exact fit (ols_fit()'s exact_fit note) or a
#                       constant outcome (dep_constant): every residual-based
#                       item; the VIF still reports
#   diag_no_regressors  an intercept-only model: Breusch-Pagan, White, VIF and
#                       RESET
# Footnotes that leave the values shown: sw_range (n outside 4 to 2,000),
# sk_range (n < 8: the skewness and kurtosis row is blank), vif_terms (a
# product or square among the columns), diag_transformed_outcome (a log or
# IHS outcome: every item computed from the residuals or the outcome,
# Breusch-Pagan, White, RESET, both normality rows and the Q-Q points, not
# the VIF; the owner's decision of 2026-11-22, Section 16.1), each time the
# item's values are shown. Two codes for rows
# that cannot be computed, which Section 8 does not yet word (V5):
# reset_powers_collinear (every power of the fitted values collinear with
# the columns, as Stata's estat ovtest refuses, Q-L5) and sw_too_few (fewer
# than 3 residuals, where Shapiro-Wilk is not defined).
#
# None of the tests changes with the SE type (Section 3: they describe the
# fit, not the variance estimator; Q-L2), except that clustered SEs blank
# Breusch-Pagan and White. Under probability weights the VIF's auxiliary
# regressions are weighted, and RESET's F is the robust Wald F with the
# weights' HC1 variance, as Stata's estat ovtest refit gives it (Q-L1).
#
# Every auxiliary regression is OLS by QR with lm()'s routine and tolerance
# (qr(tol = 1e-7), LINPACK), as collinear_columns() uses, so a collinear
# auxiliary column is dropped and the df counts the identified columns.

# The design of the fitted model, from the arguments of the ols_fit() call
# that gave `fit`. The arguments are those of ols_fit(), unchanged.
ols_diag_design <- function(fit, data, dep, covs = character(0), factors = character(0),
                            seType = c("hc1", "classical", "hc3", "cluster"), cluster = NULL, weights = NULL,
                            modelTerms = NULL, transforms = NULL, depTransform = "none") {
  if (!inherits(fit, "raidermetrics_ols")) stop("ols_diag_design(): `fit` is not an ols_fit() result")
  if (missing(seType)) seType <- "hc1"
  depTransform <- te_dep_transform_arg(depTransform)
  clustered <- identical(seType, "cluster")
  weighted <- !is.null(weights)
  prep <- ols_prepare(data, dep, covs, factors, cluster, clustered, weights, modelTerms, transforms)
  y <- te_dep_apply(prep$y, depTransform, dep)
  w <- prep$w
  Xq <- if (weighted) prep$X * sqrt(w) else prep$X
  cc <- collinear_columns(Xq, prep$col_keys)
  idx <- sort(cc$idx)
  X <- prep$X[, idx, drop = FALSE]
  keys <- prep$col_keys[idx]
  if (length(fit$residuals) != prep$n) stop("ols_diag_design(): the fit and the data have different numbers of rows")
  codes <- vapply(fit$notes, function(nt) nt$code, character(1))
  rec <- prep$record
  lab <- prep$terms$label[match(keys, prep$terms$key)]
  lab[keys == "intercept"] <- "Intercept"
  list(
    X = X, keys = keys, labels = lab, kinds = rec$columns$kind[match(keys, rec$columns$key)],
    y = y, u = fit$residuals, fitted = fit$fitted, w = if (weighted) w else NULL,
    n = prep$n, p = length(idx), weighted = weighted, clustered = clustered,
    exact = any(codes %in% c("exact_fit", "dep_constant")),
    dep = dep, depTransform = depTransform, record = rec
  )
}

# The footnotes that blank an item, in a fixed order: weights, clusters, the
# exact fit, no regressors. Each argument says whether the item is
# undefined under that condition.
ols_diag_blank_notes <- function(dd, weights = FALSE, cluster = FALSE, resid = FALSE, regressors = FALSE) {
  notes <- list()
  if (weights && dd$weighted) notes[[length(notes) + 1]] <- rm_note("diag_weights")
  if (cluster && dd$clustered) notes[[length(notes) + 1]] <- rm_note("diag_cluster")
  if (resid && dd$exact) notes[[length(notes) + 1]] <- rm_note("diag_exact_fit")
  if (regressors && dd$p <= 1) notes[[length(notes) + 1]] <- rm_note("diag_no_regressors")
  notes
}

ols_diag_transformed_note <- function(dd) {
  if (dd$depTransform == "none") list() else list(rm_note("diag_transformed_outcome", transform = dd$depTransform, dep = dd$dep))
}

# n R^2 of z on [1, Z] and the auxiliary regression's rank less 1
# (Sections 3.1, 3.2): the R^2 about z's mean
ols_diag_nr2 <- function(z, Z) {
  q <- qr(cbind(1, Z), tol = 1e-7)
  r <- qr.resid(q, z)
  r2 <- 1 - sum(r^2) / sum((z - mean(z))^2)
  list(stat = length(z) * r2, df = q$rank - 1L)
}

ols_diag_chi2_row <- function(stat, df, notes) {
  if (is.na(stat) || df < 1) return(list(stat = NA_real_, df = NA_integer_, p = NA_real_, notes = notes))
  list(stat = stat, df = as.integer(df), p = stats::pchisq(stat, df, lower.tail = FALSE), notes = notes)
}

# Breusch-Pagan, Koenker's LM form (Section 3.1): n R^2 of the squared
# residuals on [1, the fitted values] (vars "fitted", df 1) or on [1, the
# identified non-intercept columns] (vars "rhs", df their rank in the
# auxiliary regression). Stata: estat hettest, iid and estat hettest, rhs iid.
ols_diag_bp <- function(dd, vars = c("fitted", "rhs")) {
  vars <- match.arg(vars)
  notes <- ols_diag_blank_notes(dd, weights = TRUE, cluster = TRUE, resid = TRUE, regressors = TRUE)
  if (length(notes) > 0) return(c(list(vars = vars), ols_diag_chi2_row(NA_real_, NA_integer_, notes)))
  Z <- if (vars == "fitted") matrix(dd$fitted) else dd$X[, -1, drop = FALSE]
  r <- ols_diag_nr2(dd$u^2, Z)
  if (r$df < 1) return(c(list(vars = vars), ols_diag_chi2_row(NA_real_, r$df, list(rm_note("diag_no_regressors")))))
  c(list(vars = vars), ols_diag_chi2_row(r$stat, r$df, ols_diag_transformed_note(dd)))
}

# White's test (Section 3.2): n R^2 of the squared residuals on [1, the
# identified non-intercept columns, their squares and pairwise products],
# duplicate columns removed first (the square of an indicator is the
# indicator; x times x duplicates a square already among the columns) and
# collinear ones dropped by the QR step; df the auxiliary rank less 1.
# Stata: estat imtest, white (Q-L4: the same columns dropped and df).
ols_diag_white <- function(dd) {
  notes <- ols_diag_blank_notes(dd, weights = TRUE, cluster = TRUE, resid = TRUE, regressors = TRUE)
  if (length(notes) > 0) return(ols_diag_chi2_row(NA_real_, NA_integer_, notes))
  X <- dd$X[, -1, drop = FALSE]
  m <- ncol(X)
  P <- vector("list", m * (m + 1) / 2)
  k <- 0L
  for (i in seq_len(m)) for (j in seq_len(i)) {
    k <- k + 1L
    P[[k]] <- X[, i] * X[, j]
  }
  Z <- cbind(X, matrix(unlist(P, use.names = FALSE), nrow = nrow(X)))
  Z <- Z[, !duplicated(t(Z)) & colSums(Z != 0) > 0, drop = FALSE]
  r <- ols_diag_nr2(dd$u^2, Z)
  ols_diag_chi2_row(r$stat, r$df, if (r$df < 1) list(rm_note("diag_no_regressors")) else ols_diag_transformed_note(dd))
}

# R^2 of column j of X on the other columns (the intercept among them),
# weighted with weights w (Section 3.3)
ols_diag_aux_r2 <- function(X, j, w = NULL) {
  z <- X[, j]
  Z <- X[, -j, drop = FALSE]
  if (is.null(w)) {
    r <- qr.resid(qr(Z, tol = 1e-7), z)
    return(1 - sum(r^2) / sum((z - mean(z))^2))
  }
  sw <- sqrt(w)
  r <- qr.resid(qr(Z * sw, tol = 1e-7), z * sw)
  zb <- sum(w * z) / sum(w)
  1 - sum(r^2) / sum(w * (z - zb)^2)
}

# Variance inflation factors (Section 3.3): for each identified
# non-intercept column, 1/(1 - R^2_j) and its reciprocal, and their mean.
# Weighted as the fit under probability weights (Q-L1: estat vif's
# auxiliary regressions are weighted). A model with one non-intercept column
# has VIF 1. vif_terms when a product or a square is among the columns.
# Stata: estat vif (computed here in double, Q-L4).
ols_diag_vif <- function(dd) {
  notes <- ols_diag_blank_notes(dd, regressors = TRUE)
  empty <- data.frame(key = character(0), label = character(0), vif = numeric(0), inv_vif = numeric(0),
                      stringsAsFactors = FALSE)
  if (length(notes) > 0) return(list(rows = empty, mean = NA_real_, notes = notes))
  js <- seq_len(dd$p)[-1]
  v <- vapply(js, function(j) 1 / (1 - ols_diag_aux_r2(dd$X, j, dd$w)), numeric(1))
  rows <- data.frame(key = dd$keys[js], label = dd$labels[js], vif = v, inv_vif = 1 / v, stringsAsFactors = FALSE)
  if (any(dd$kinds[js] %in% c("product", "square"))) notes[[length(notes) + 1]] <- rm_note("vif_terms")
  list(rows = rows, mean = mean(v), notes = notes)
}

# Ramsey's RESET (Section 3.4): the fitted values standardized to mean 0 and
# SD 1, their 2nd to 4th powers added to the model, and the F test of the
# powers on (q, n - p - q), q = 3 less any power collinear with the columns.
# Unweighted, the nested-model F; under probability weights, the Wald F with
# the weights' HC1 variance, n/(n - k) B (sum w_i^2 e_i^2 x_i x_i') B,
# B = (X'WX)^-1, its columns scaled to unit length first (Q-L1). Stata:
# estat ovtest (computed here in double: estat ovtest holds its powers as
# float, Q-L5). Clustered and robust SEs change nothing (Q-L2).
ols_diag_reset <- function(dd) {
  blank <- function(notes) list(stat = NA_real_, df1 = NA_integer_, df2 = NA_integer_, p = NA_real_, notes = notes)
  notes <- ols_diag_blank_notes(dd, resid = TRUE, regressors = TRUE)
  if (length(notes) > 0) return(blank(notes))
  f <- dd$fitted
  s <- stats::sd(f)
  if (!is.finite(s) || s == 0) return(blank(list(rm_note("diag_no_regressors"))))
  z <- (f - mean(f)) / s
  A <- cbind(dd$X, z^2, z^3, z^4)
  w <- dd$w
  sw <- if (is.null(w)) 1 else sqrt(w)
  qa <- qr(A * sw, tol = 1e-7)
  q <- qa$rank - dd$p
  if (q < 1) return(blank(list(rm_note("reset_powers_collinear"))))
  A <- A[, sort(qa$pivot[seq_len(qa$rank)]), drop = FALSE]
  n <- dd$n
  k <- ncol(A)
  df2 <- n - k
  if (df2 < 1) return(blank(list(rm_note("reset_powers_collinear"))))
  if (is.null(w)) {
    rss_u <- sum(qr.resid(qa, dd$y)^2)
    rss_r <- sum(dd$u^2)
    Fst <- ((rss_r - rss_u) / q) / (rss_u / df2)
  } else {
    sc <- sqrt(colSums(A^2))
    As <- sweep(A, 2, sc, "/")
    qs <- qr(As * sw, tol = 1e-7)
    B <- chol2inv(qr.R(qs))[order(qs$pivot), order(qs$pivot), drop = FALSE]
    b <- drop(B %*% crossprod(As, w * dd$y))
    e <- dd$y - drop(As %*% b)
    V <- n / df2 * B %*% crossprod(As * (w * e)) %*% B
    pw <- (dd$p + 1):k
    Fst <- drop(t(b[pw]) %*% solve(V[pw, pw, drop = FALSE], b[pw])) / q
  }
  list(stat = Fst, df1 = as.integer(q), df2 = as.integer(df2), p = stats::pf(Fst, q, df2, lower.tail = FALSE),
       notes = ols_diag_transformed_note(dd))
}

# The skewness and kurtosis test (DIAGNOSTICS_SPEC.md, Section 3.5), for
# n >= 8: D'Agostino, Belanger and D'Agostino (1990), American Statistician
# 44: 316-321, with Royston's (1991c, STB-3 sg3.5) adjustment of the joint
# statistic, as the Stata 19 manual states the method ([R] sktest, "Methods
# and formulas", pp. 2901-2903). The coefficient of skewness is m3 / m2^1.5
# and of kurtosis m4 / m2^2, from the moments about the mean with divisor n
# ([R] summarize, "Methods and formulas", p. 3012). Returns the two-sided
# p-values of the skewness and kurtosis statistics Z1 and Z2, the adjusted
# joint chi-squared on 2 df and its p-value. Where a quantity of the method
# has no real value (a negative number under the cube root of Z2) or leaves
# the range of a double (the adjustment's tail probability underflowing,
# the case [R] sktest's technical note says shows as '.'), the elements that
# depend on it are NA (PATCH_1_4_1_INTERFACE.md, Section 1). Rewritten in
# 1.4.1 (phase Q1) from those sources.
ols_diag_sktest <- function(x) {
  finite_or_na <- function(v) if (is.finite(v)) v else NA_real_
  n <- as.numeric(length(x))
  dev <- x - mean(x)
  m2 <- mean(dev^2)
  skew <- mean(dev^3) / m2^1.5
  kurt <- mean(dev^4) / m2^2

  # Z1 for the skewness: Y scaled by alpha, transformed by
  # ln(t + sqrt(t^2 + 1)) = asinh(t), over sqrt(ln W)
  z_skew <- function(g, n) {
    y <- g * sqrt((n + 1) * (n + 3) / (6 * (n - 2)))
    beta2 <- 3 * (n^2 + 27 * n - 70) * (n + 1) * (n + 3) / ((n - 2) * (n + 5) * (n + 7) * (n + 9))
    w_sq <- sqrt(2 * (beta2 - 1)) - 1
    alpha <- sqrt(2 / (w_sq - 1))
    asinh(y / alpha) / sqrt(0.5 * log(w_sq))
  }
  # Z2 for the kurtosis: the standardized kurtosis X and the constant A
  z_kurt <- function(b, n) {
    mean_b <- 3 * (n - 1) / (n + 1)
    var_b <- 24 * n * (n - 2) * (n - 3) / ((n + 1)^2 * (n + 3) * (n + 5))
    std_b <- (b - mean_b) / sqrt(var_b)
    root_beta1 <- 6 * (n^2 - 5 * n + 2) / ((n + 7) * (n + 9)) * sqrt(6 * (n + 3) * (n + 5) / (n * (n - 2) * (n - 3)))
    A <- 6 + (8 / root_beta1) * (2 / root_beta1 + sqrt(1 + 4 / root_beta1^2))
    ratio <- (1 - 2 / A) / (1 + std_b * sqrt(2 / (A - 4)))
    (1 - 2 / (9 * A) - ratio^(1 / 3)) / sqrt(2 / (9 * A))
  }
  # Royston's adjustment of K2 = Z1^2 + Z2^2: Zc from K2's chi-squared(2)
  # tail, mapped piecewise to Z, and -2 ln(1 - Phi(Z))
  adjust <- function(k2, n) {
    ln_n <- log(n)
    zc <- -stats::qnorm(exp(-k2 / 2))
    zt <- 0.55 * n^0.2 - 0.21
    a1 <- (-5 + 3.46 * ln_n) * exp(-1.37 * ln_n)
    b1 <- 1 + (0.854 - 0.148 * ln_n) * exp(-0.55 * ln_n)
    slope <- 2.13 / (1 - 2.37 * ln_n)
    z <- if (zc < -1) zc else if (zc < zt) a1 + b1 * zc else (a1 - slope * zt) + (slope + b1) * zc
    upper <- stats::pnorm(z, lower.tail = FALSE)
    if (upper > 0) -2 * log(upper) else NA_real_
  }

  z1 <- finite_or_na(z_skew(skew, n))
  z2 <- finite_or_na(z_kurt(kurt, n))
  p_of <- function(z) if (is.na(z)) NA_real_ else finite_or_na(2 * stats::pnorm(-abs(z)))
  chi2 <- if (is.na(z1) || is.na(z2)) NA_real_ else finite_or_na(adjust(z1^2 + z2^2, n))
  p <- if (is.na(chi2)) NA_real_ else stats::pchisq(chi2, 2, lower.tail = FALSE)
  list(p_skew = p_of(z1), p_kurt = p_of(z2), chi2 = chi2, df = 2L, p = p)
}

# Shapiro-Wilk above 5,000 rows, where stats::shapiro.test() stops
# (DIAGNOSTICS_SPEC.md, Section 3.5, V1-B; pipeline 87's case of 6,000 rows):
# the coefficients from m_i = qnorm((i - 3/8)/(n + 1/4)), W the squared
# correlation of the sorted sample with them, and the normalizing
# transformation for n > 11, after
# R's own implementation, src/library/stats/src/swilk.c (Copyright (C)
# 2000-2016 The R Core Team; GPL-2 or later; fetched at R 4.5.3, svn tag
# R-4-5-3), which is based on Royston's Algorithm AS R94 (Royston 1995,
# Applied Statistics 44: 547-551; the coefficients of Royston 1992). This
# code follows swilk.c's steps and constants; compared with it in 1.4.1's
# Q0 (PATCH_1_4_1_SPEC.md, Section 3.1).
ols_diag_swilk_large <- function(x) {
  x <- sort(x)
  n <- length(x)
  m <- stats::qnorm((seq_len(n) - 0.375) / (n + 0.25))
  summ2 <- sum((m - mean(m))^2)
  u <- 1 / sqrt(n)
  A1 <- m[n] / sqrt(summ2) + u * (0.221157 + u * (-0.147981 + u * (-2.071190 + u * (4.434685 - u * 2.706056))))
  A2 <- m[n - 1] / sqrt(summ2) + u * (0.042981 + u * (-0.293762 + u * (-1.752461 + u * (5.682633 - u * 3.582633))))
  fac <- sqrt((summ2 - 2 * m[n]^2 - 2 * m[n - 1]^2) / (1 - 2 * A1^2 - 2 * A2^2))
  a <- m / fac
  a[c(1, 2, n - 1, n)] <- c(-A1, -A2, A2, A1)
  W <- stats::cor(x, a)^2
  L <- log(n)
  M <- -1.5861 + L * (-0.31082 + L * (-0.083751 + L * 0.0038915))
  S <- exp(-0.4803 + L * (-0.082676 + L * 0.0030302))
  z <- (log1p(-W) - M) / S
  list(W = W, z = z, p = stats::pnorm(-z))
}

# Shapiro-Wilk W, its normalizing z and p (Section 3.5): stats::shapiro.test()
# for 3 <= n <= 5,000 (the exact p-value at n = 3; its z is -qnorm(p), as
# swilk gives it), Royston's algorithm above. The residuals are divided by
# their SD first, which leaves W unchanged and keeps shapiro.test()'s check
# of an all-equal sample (a range below 1e-10) from refusing residuals in
# small units.
ols_diag_swilk <- function(x) {
  n <- length(x)
  if (n > 5000) return(ols_diag_swilk_large(x))
  st <- stats::shapiro.test(x / stats::sd(x))
  p <- unname(st$p.value)
  list(W = unname(st$statistic), z = -stats::qnorm(p), p = p)
}

# The normality tests (Section 3.5), on the residuals of the model fitted:
# the skewness and kurtosis row (n >= 8, else blank with sk_range) and
# Shapiro-Wilk (n >= 3; sw_range outside 4 to 2,000). Both blank under
# probability weights and under an exact fit.
ols_diag_normality <- function(dd) {
  blank_sk <- list(p_skew = NA_real_, p_kurt = NA_real_, chi2 = NA_real_, df = NA_integer_, p = NA_real_)
  blank_sw <- list(W = NA_real_, z = NA_real_, p = NA_real_)
  notes <- ols_diag_blank_notes(dd, weights = TRUE, resid = TRUE)
  tr <- ols_diag_transformed_note(dd)
  if (length(notes) > 0) return(list(sk = c(blank_sk, list(notes = notes)), sw = c(blank_sw, list(notes = notes))))
  e <- dd$u
  n <- length(e)
  sk <- if (n < 8) c(blank_sk, list(notes = c(list(rm_note("sk_range", n = n)), tr))) else
    c(ols_diag_sktest(e), list(notes = tr))
  sw <- if (n < 3) c(blank_sw, list(notes = c(list(rm_note("sw_too_few", n = n)), tr))) else
    c(ols_diag_swilk(e), list(notes = c(if (n < 4 || n > 2000) list(rm_note("sw_range", n = n)), tr)))
  list(sk = sk, sw = sw)
}

# The normal Q-Q points (Section 5.5, Stata's qnorm): the i-th smallest
# residual (y) against mean + SD qnorm(i/(n + 1)) (x), the SD with divisor
# n - 1. Blank under probability weights and under an exact fit.
ols_diag_qq <- function(dd) {
  notes <- ols_diag_blank_notes(dd, weights = TRUE, resid = TRUE)
  if (length(notes) > 0) return(list(x = numeric(0), y = numeric(0), notes = notes))
  e <- dd$u
  n <- length(e)
  list(x = mean(e) + stats::sd(e) * stats::qnorm(seq_len(n) / (n + 1)), y = sort(e), notes = ols_diag_transformed_note(dd))
}
