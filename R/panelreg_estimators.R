# panelreg_estimators.R
#
# The linear static panel estimators of panelreg_fit() (PANEL_SPEC.md,
# Section 1): pooled OLS (and first differences, which are pooled OLS on the
# differenced rows), within (fixed effects), between, and random-effects GLS
# with Swamy and Arora's variance components in Baltagi and Chang's form for
# unbalanced panels (PD3 as settled; Stata's xtreg, re sa). Each takes the
# outcome y, the design X (columns named by term keys, "intercept" for the
# constant), the unit codes u (1..n, rows sorted by unit and time), T_i and,
# where allowed, probability weights w normalized to sum to N. They return
# numbers only (hard rule 6). Base R only.

# The inverse of a cross-product matrix A, equilibrated by its diagonal:
# with d = sqrt(diag(A)), A^-1 = (A / dd')^-1 / dd'. The same matrix, but a
# covariate multiplied by 1e8 no longer makes solve() fail
# (RELEASE_1_0_PLAN.md, R3, finding F2).
panelreg_inv <- function(A) {
  d <- sqrt(diag(A))
  d[!is.finite(d) | d <= 0] <- 1
  solve(A / outer(d, d)) / outer(d, d)
}

# Pooled OLS. X includes "intercept"
panelreg_pooled <- function(y, X, u, w = NULL) {
  N <- length(y)
  f <- panelreg_ols(y, X, w)
  K <- length(f$b); G <- max(u)
  rss <- if (is.null(w)) sum(f$e^2) else sum(w * f$e^2)
  ybar <- if (is.null(w)) mean(y) else sum(w * y) / sum(w)
  tss <- if (is.null(w)) sum((y - ybar)^2) else sum(w * (y - ybar)^2)
  list(b = f$b, omitted = f$omitted, N = N, K = K, G = G, e = f$e, rss = rss, r2 = if (tss > 0) 1 - rss / tss else NA_real_,
       exact = rss <= 1e-24 * tss,
       V_model = if (is.null(w)) rss / (N - K) * f$XtXi else NULL,
       V_cluster = panelreg_sandwich(f$X, f$e, u, f$XtXi, G / (G - 1) * (N - 1) / (N - K), w),
       df_model = N - K)
}

# Within. X holds no intercept, its columns time-varying. The intercept and
# the variance as Stata's xtreg, fe: the regression of y - ybar_i + ybar on
# x - xbar_i + xbar (weighted grand means with weights); the cluster factor
# G/(G - 1) (N - 1)/(N - k - 1), the absorbed unit effects not counted
panelreg_within <- function(y, X, u, Ti, w = NULL) {
  N <- length(y); n <- length(Ti); G <- n
  Xd <- panelreg_demean(X, u, Ti); yd <- drop(panelreg_demean(matrix(y), u, Ti))
  f <- panelreg_ols(yd, Xd, w)
  k <- length(f$b); df_r <- N - n - k
  Xk <- X[, names(f$b), drop = FALSE]
  gm <- if (is.null(w)) colMeans(Xk) else colSums(Xk * w) / sum(w)
  gy <- if (is.null(w)) mean(y) else sum(w * y) / sum(w)
  Z <- cbind(sweep(Xd[, names(f$b), drop = FALSE], 2, gm, "+"), intercept = 1)
  sw <- if (is.null(w)) 1 else sqrt(w)
  ZtZi <- panelreg_inv(crossprod(Z * sw)); dimnames(ZtZi) <- list(colnames(Z), colnames(Z))
  b <- c(f$b, intercept = gy - sum(gm * f$b))
  rss <- if (is.null(w)) sum(f$e^2) else sum(w * f$e^2)
  se2 <- rss / df_r
  xb <- drop(Xk %*% f$b) + b[["intercept"]]
  uhat <- drop(rowsum(y - xb, u, reorder = TRUE)) / Ti
  su <- if (n > 1) stats::sd(uhat) else NA_real_
  Ff <- NULL
  if (is.null(w) && n > 1) {
    rssp <- sum(panelreg_ols(y, cbind(Xk, intercept = 1))$e^2)
    Ffv <- ((rssp - rss) / (n - 1)) / (rss / df_r)
    Ff <- list(stat = Ffv, df1 = n - 1, df2 = df_r, p = stats::pf(Ffv, n - 1, df_r, lower.tail = FALSE))
  }
  ym <- drop(rowsum(y, u, reorder = TRUE)) / Ti; xbm <- drop(rowsum(xb, u, reorder = TRUE)) / Ti
  list(b = b, omitted = f$omitted, N = N, n = n, k = k, G = G, df_model = df_r, rss = rss,
       exact = rss <= 1e-24 * sum((if (is.null(w)) 1 else w) * yd^2),
       V_model = if (is.null(w)) se2 * ZtZi else NULL,
       V_cluster = panelreg_sandwich(Z, f$e, u, ZtZi, G / (G - 1) * (N - 1) / (N - k - 1), w),
       sigma_e = sqrt(se2), sigma_u = su, rho = su^2 / (su^2 + se2), corr = if (k > 0 && stats::sd(xb) > 0 && stats::sd(uhat[u]) > 0) stats::cor(xb, uhat[u]) else NA_real_,
       r2_w = 1 - rss / sum((if (is.null(w)) 1 else w) * yd^2), r2_o = panelreg_r2corr(xb, y), r2_b = panelreg_r2corr(xbm, ym),
       F_f = Ff)
}

# Between: OLS on the unit means, one row per unit. X includes "intercept"
panelreg_between <- function(y, X, u, Ti) {
  Xm <- panelreg_unit_means(X, u, Ti); ym <- drop(panelreg_unit_means(matrix(y), u, Ti))
  f <- panelreg_ols(ym, Xm)
  n <- length(ym); K <- length(f$b)
  rss <- sum(f$e^2)
  xb <- drop(X[, names(f$b), drop = FALSE] %*% f$b)
  xbm <- drop(rowsum(xb, u, reorder = TRUE)) / Ti
  list(b = f$b, omitted = f$omitted, n = n, K = K, df_model = n - K, rmse = sqrt(rss / (n - K)),
       exact = rss <= 1e-24 * sum((ym - mean(ym))^2),
       V_model = rss / (n - K) * f$XtXi,
       r2_b = 1 - rss / sum((ym - mean(ym))^2), r2_o = panelreg_r2corr(xb, y),
       r2_w = panelreg_r2corr(xb - xbm[u], y - ym[u]))
}

# Swamy and Arora's components: s_e^2 = RSS_W / (N - n - k_W) from the within
# regression; s_u^2 from the between regression (OLS on the unit means):
# balanced, s_B^2 - s_e^2 / T; unbalanced (Baltagi and Chang),
# (sum_i T_i e_Bi^2 - (n - K_B) s_e^2) / (N - tr[(sum T_i xbar xbar')^-1 sum
# T_i^2 xbar xbar']). Returns the raw s_u^2 (negative allowed) and the
# degrees of freedom, so the caller can reject before using them
panelreg_sa <- function(y, X, u, Ti) {
  N <- length(y); n <- length(Ti)
  # Only the columns that vary within units: the others (the intercept, the
  # time-invariant columns and the Mundlak means) are zero after demeaning,
  # up to rounding that a QR relative to the column's own norm would keep
  Xw <- X[, colnames(X) != "intercept", drop = FALSE]
  Xw <- Xw[, panelreg_varies_within(Xw, u, Ti), drop = FALSE]
  Xd <- panelreg_demean(Xw, u, Ti)
  yd <- drop(panelreg_demean(matrix(y), u, Ti))
  fw <- panelreg_ols(yd, Xd)
  kw <- length(fw$b)
  df_w <- N - n - kw
  Xm <- panelreg_unit_means(X, u, Ti); ym <- drop(panelreg_unit_means(matrix(y), u, Ti))
  fb <- panelreg_ols(ym, Xm)
  Kb <- length(fb$b)
  out <- list(df_w = df_w, kw = kw, Kb = Kb, n = n, N = N)
  if (df_w <= 0 || n <= Kb) return(out)
  se2 <- sum(fw$e^2) / df_w
  if (length(unique(Ti)) == 1) {
    su2 <- sum(fb$e^2) / (n - Kb) - se2 / Ti[1]
  } else {
    Xmk <- Xm[, names(fb$b), drop = FALSE]
    tr <- sum(diag(panelreg_inv(crossprod(Xmk * sqrt(Ti))) %*% crossprod(Xmk * Ti)))
    su2 <- (sum(Ti * fb$e^2) - (n - Kb) * se2) / (N - tr)
  }
  c(out, list(se2 = se2, su2_raw = su2, su2 = if (is.finite(su2) && su2 > 0) su2 else 0))
}

# Random-effects GLS on the components of panelreg_sa(): OLS of y - theta_i
# ybar_i on X - theta_i xbar_i; the model-based variance from that
# regression's residual variance with N - K df, the cluster factor G/(G - 1)
# (N - 1)/(N - K). X includes "intercept"
panelreg_re <- function(y, X, u, Ti, comp) {
  N <- length(y); n <- length(Ti); G <- n
  theta <- 1 - sqrt(comp$se2) / sqrt(Ti * comp$su2 + comp$se2)
  th <- theta[u]
  Xs <- X - th * panelreg_unit_means(X, u, Ti)[u, , drop = FALSE]
  ys <- y - th * (drop(rowsum(y, u, reorder = TRUE)) / Ti)[u]
  f <- panelreg_ols(ys, Xs)
  K <- length(f$b)
  rmse2 <- sum(f$e^2) / (N - K)
  xb <- drop(X[, names(f$b), drop = FALSE] %*% f$b)
  xbm <- drop(rowsum(xb, u, reorder = TRUE)) / Ti; ym <- drop(rowsum(y, u, reorder = TRUE)) / Ti
  list(b = f$b, omitted = f$omitted, N = N, n = n, K = K, G = G, theta = theta, rmse = sqrt(rmse2),
       exact = sum(f$e^2) <= 1e-24 * sum((ys - mean(ys))^2),
       V_model = rmse2 * f$XtXi,
       V_cluster = panelreg_sandwich(f$X, f$e, u, f$XtXi, G / (G - 1) * (N - 1) / (N - K)),
       sigma_e = sqrt(comp$se2), sigma_u = sqrt(comp$su2), su2_raw = comp$su2_raw, rho = comp$su2 / (comp$su2 + comp$se2),
       r2_o = panelreg_r2corr(xb, y), r2_b = panelreg_r2corr(xbm, ym), r2_w = panelreg_r2corr(xb - xbm[u], y - ym[u]))
}

# The per-row values of pooled, FE and RE (1.4.0; IMPROVEMENTS_SPEC.md,
# Section 5.4, D-3), on the rows and in the order of the fit (sorted by unit
# and time), on the scale fitted: the linear prediction x'b, with the
# intercept the coefficient table reports (FE: the average of the unit
# intercepts, which X, holding no intercept, gains here), and the residual
# y - x'b less the unit's effect for FE and RE. The unit's effect is
# lambda_i times the unit mean of y - x'b: lambda_i = 1 for FE (the within
# residual), and for RE lambda_i = 1 - (1 - theta_i)^2 = T_i s_u^2 / (T_i
# s_u^2 + s_e^2), the predicted effect. Weights are constant within a unit,
# so the unit means need none
panelreg_row_values <- function(estimator, y, X, b, u, Ti, theta = NULL) {
  keys <- names(b)
  if ("intercept" %in% keys && !("intercept" %in% colnames(X))) X <- cbind(X, intercept = 1)
  xb <- drop(X[, keys, drop = FALSE] %*% b)
  e <- y - xb
  if (estimator %in% c("fe", "re")) {
    lambda <- if (estimator == "fe") rep(1, length(Ti)) else 1 - (1 - theta)^2
    ubar <- drop(rowsum(e, u, reorder = TRUE)) / Ti
    e <- e - (lambda * ubar)[u]
  }
  list(fitted = unname(xb), residuals = unname(e))
}