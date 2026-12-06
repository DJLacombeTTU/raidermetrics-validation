# p0_panel_lib.R (exploration, Phase P0)
#
# Hand computations of the linear static panel estimators for PANEL_SPEC.md,
# Phase P0, in base R only: the independent check on Stata's xtreg and on
# plm. Shares no code with plm. Written for the exploration; not the
# package's estimator. Sourced by p0_r_data.R, p0_r_panel.R and p0_r_mc.R.
#
# Every function takes the outcome y, a design matrix X with Stata-style
# column names ("x1", "2.f", "2002.year", "_cons"), the unit id and, where
# needed, the cluster variable cl and probability weights w. Rows must be
# sorted by unit and time. Collinear columns are dropped as lm() drops them
# (pivoted QR, tolerance 1e-7: the later of two collinear columns); the
# dropped names are returned in $omitted.
#
#   pl_pool()   pooled OLS: conventional, HC1 and cluster (CR1) variances
#   pl_fe()     within (fixed effects), with Stata's _cons and its variance
#               from the regression of y - ybar_i + ybar on x - xbar_i + xbar
#   pl_be()     between: OLS (or WLS with weights T_i) on the unit means
#   pl_re()     random-effects GLS; variance components "stata" (xtreg, re's
#               default: s_u^2 = s_B^2 - s_e^2 / Tbar, Tbar the harmonic
#               mean of T_i) or "sa" (xtreg, re sa: Baltagi and Chang's
#               trace form for unbalanced panels; the default when balanced)
#               or "swar_w" (plm's swar when unbalanced: the same trace form
#               with the residuals of the between regression weighted by T_i)
#   pl_fd()     first differences, differencing only adjacent periods
#               (t - 1 present), with an intercept
#   pl_means()  unit means of the columns of X over the rows given
#   pl_hausman() (b - B)' (V_b - V_B)^+ (b - B), the generalized inverse by
#               SVD with Stata's tolerance (max singular value x k x 1e-9)
#   pl_wald()   Wald chi-squared of a set of coefficients
#   pl_bp()     Breusch and Pagan's LM for unbalanced panels (Baltagi and Li)

pl_ols <- function(y, X, w = NULL) {
  sw <- if (is.null(w)) rep(1, length(y)) else sqrt(w)
  q <- qr(X * sw, tol = 1e-7)
  keep <- sort(q$pivot[seq_len(q$rank)])
  Xk <- X[, keep, drop = FALSE]
  XtXi <- chol2inv(chol(crossprod(Xk * sw)))
  dimnames(XtXi) <- list(colnames(Xk), colnames(Xk))
  b <- drop(XtXi %*% crossprod(Xk * sw, y * sw))
  names(b) <- colnames(Xk)
  e <- drop(y - Xk %*% b)
  list(b = b, X = Xk, XtXi = XtXi, e = e, omitted = setdiff(colnames(X), colnames(Xk)))
}

# Sandwich with scores summed by cluster: q * B M B
pl_sandwich <- function(X, e, cl, XtXi, q, w = NULL) {
  s <- X * (e * (if (is.null(w)) 1 else w))
  m <- if (is.null(cl)) crossprod(s) else crossprod(rowsum(s, cl, reorder = FALSE))
  V <- q * XtXi %*% m %*% XtXi
  dimnames(V) <- dimnames(XtXi)
  V
}

pl_r2corr <- function(a, b) if (sd(a) < 1e-8 || sd(b) < 1e-8) 0 else cor(a, b)^2

pl_wald <- function(b, V, which) {
  which <- intersect(which, names(b))
  if (!length(which)) return(c(chi2 = NA, df = 0, p = NA))
  bb <- b[which]
  Vi <- solve(V[which, which, drop = FALSE])
  chi2 <- drop(t(bb) %*% Vi %*% bb)
  c(chi2 = chi2, df = length(which), p = pchisq(chi2, length(which), lower.tail = FALSE))
}

pl_slopes <- function(b) setdiff(names(b), "_cons")

pl_pool <- function(y, X, id, cl = id, w = NULL) {
  f <- pl_ols(y, X, w)
  N <- length(y); K <- length(f$b); G <- length(unique(cl))
  Vc <- if (is.null(w)) sum(f$e^2) / (N - K) * f$XtXi else NULL
  Vr <- pl_sandwich(f$X, f$e, NULL, f$XtXi, N / (N - K), w)
  Vcl <- pl_sandwich(f$X, f$e, cl, f$XtXi, G / (G - 1) * (N - 1) / (N - K), w)
  sl <- pl_slopes(f$b)
  Fw <- function(V, dfd) { s <- pl_wald(f$b, V, sl); c(F = unname(s["chi2"]) / length(sl), df_m = length(sl), df_r = dfd) }
  tss <- if (is.null(w)) sum((y - mean(y))^2) else sum(w * (y - weighted.mean(y, w))^2)
  rss <- if (is.null(w)) sum(f$e^2) else sum(w * f$e^2)
  list(b = f$b, V = list(conv = Vc, robust = Vr, cluster = Vcl), omitted = f$omitted, N = N, K = K, G = G,
       r2 = 1 - rss / tss, rmse = sqrt(rss / (N - K)), e = f$e,
       F = list(conv = if (!is.null(Vc)) Fw(Vc, N - K), robust = Fw(Vr, N - K), cluster = Fw(Vcl, G - 1)))
}

pl_means <- function(X, id) {
  M <- apply(X, 2, function(v) ave(v, id))
  if (is.null(dim(M))) M <- matrix(M, nrow = nrow(X), dimnames = list(NULL, colnames(X)))
  M
}

# Within. X holds no intercept. w: probability weights constant within unit
pl_fe <- function(y, X, id, cl = id, w = NULL) {
  N <- length(y); n <- length(unique(id)); G <- length(unique(cl))
  if (!is.null(w) && any(tapply(w, id, function(v) diff(range(v))) > 0)) stop("weights vary within unit")
  Xb <- pl_means(X, id); yb <- ave(y, id)
  Xd <- X - Xb; yd <- y - yb
  f <- pl_ols(yd, Xd, w)
  k <- length(f$b); dfr <- N - n - k
  Xk <- X[, names(f$b), drop = FALSE]
  gm <- if (is.null(w)) colMeans(Xk) else colSums(Xk * w) / sum(w)
  gy <- if (is.null(w)) mean(y) else sum(y * w) / sum(w)
  Z <- cbind(sweep(Xd[, names(f$b), drop = FALSE], 2, gm, "+"), `_cons` = 1)
  sw <- if (is.null(w)) 1 else sqrt(w)
  ZtZi <- solve(crossprod(Z * sw)); dimnames(ZtZi) <- list(colnames(Z), colnames(Z))
  b <- c(f$b, `_cons` = gy - sum(gm * f$b))
  rss <- if (is.null(w)) sum(f$e^2) else sum(w * f$e^2)
  se2 <- rss / dfr
  Vc <- if (is.null(w)) se2 * ZtZi else NULL
  Vcl <- pl_sandwich(Z, f$e, cl, ZtZi, G / (G - 1) * (N - 1) / (N - k - 1), w)
  Vcl_alt <- pl_sandwich(Z, f$e, cl, ZtZi, G / (G - 1) * (N - 1) / (N - n - k), w)
  xb <- drop(Xk %*% f$b) + b["_cons"]
  u <- tapply(y - xb, id, mean)
  ui <- u[as.character(id)]
  xbm <- tapply(xb, id, mean); ym <- tapply(y, id, mean)
  # pooled regression for F_f (constant included)
  Xp <- cbind(Xk, `_cons` = 1)
  rssp <- sum(pl_ols(y, Xp)$e^2)
  Ff <- ((rssp - rss) / (n - 1)) / (rss / dfr)
  sl <- names(f$b)
  Fw <- function(V, dfd) { s <- pl_wald(b, V, sl); c(F = unname(s["chi2"]) / length(sl), df_m = length(sl), df_r = dfd) }
  list(b = b, V = list(conv = Vc, cluster = Vcl, cluster_alt = Vcl_alt), omitted = f$omitted, N = N, n = n, k = k, G = G, df_r = dfr,
       sigma_e = sqrt(se2), sigma_u = sd(u), rho = var(u) / (var(u) + se2), corr = cor(xb, ui),
       r2_w = 1 - rss / sum((if (is.null(w)) 1 else w) * yd^2), r2_o = cor(y, xb)^2, r2_b = cor(ym, xbm)^2,
       F_f = Ff, df_f = c(n - 1, dfr), p_f = pf(Ff, n - 1, dfr, lower.tail = FALSE), rss = rss,
       F = list(conv = if (!is.null(Vc)) Fw(Vc, dfr), cluster = Fw(Vcl, G - 1)), e = f$e, u = u)
}

# Between. X includes the intercept column "_cons"
pl_be <- function(y, X, id, wls = FALSE) {
  ids <- unique(id)
  Ti <- as.vector(table(factor(id, levels = ids)))
  Xm <- rowsum(X, id, reorder = FALSE) / Ti
  ym <- drop(rowsum(y, id, reorder = FALSE)) / Ti
  w <- if (wls) Ti / mean(Ti) else NULL
  f <- pl_ols(ym, Xm, w)
  n <- length(ym); K <- length(f$b)
  rss <- if (wls) sum(w * f$e^2) else sum(f$e^2)
  s2 <- rss / (n - K)
  V <- s2 * f$XtXi
  sl <- pl_slopes(f$b)
  s <- pl_wald(f$b, V, sl)
  tss <- if (wls) sum(w * (ym - weighted.mean(ym, w))^2) else sum((ym - mean(ym))^2)
  xb <- drop(X[, names(f$b), drop = FALSE] %*% f$b)
  list(b = f$b, V = list(conv = V), omitted = f$omitted, n = n, K = K, rmse = sqrt(s2), rss = rss,
       F = c(F = unname(s["chi2"]) / length(sl), df_m = length(sl), df_r = n - K),
       r2_b = 1 - rss / tss, r2_o = cor(y, xb)^2,
       r2_w = pl_r2corr(xb - ave(xb, id), y - ave(y, id)), e = f$e)
}

# Random effects (GLS). X includes "_cons"
pl_re <- function(y, X, id, cl = id, method = c("stata", "sa", "swar_w")) {
  method <- match.arg(method)
  N <- length(y); ids <- unique(id); n <- length(ids); G <- length(unique(cl))
  Ti <- as.vector(table(factor(id, levels = ids))); Tit <- ave(rep(1, N), id, FUN = length)
  # within step: s_e^2 = RSS_w / (N - n - k_w), k_w the slopes that vary within
  Xd <- X - pl_means(X, id); yd <- y - ave(y, id)
  fw <- pl_ols(yd, Xd[, colnames(X) != "_cons", drop = FALSE])
  kw <- length(fw$b)
  se2 <- sum(fw$e^2) / (N - n - kw)
  # between step: OLS on the unit means, one row per unit
  Xm <- rowsum(X, id, reorder = FALSE) / Ti; ym <- drop(rowsum(y, id, reorder = FALSE)) / Ti
  fb <- pl_ols(ym, Xm)
  Kb <- length(fb$b)
  sB2 <- sum(fb$e^2) / (n - Kb)
  Tbar <- n / sum(1 / Ti)
  balanced <- length(unique(Ti)) == 1
  if (method %in% c("sa", "swar_w") && !balanced) {
    # sa: the unweighted between residuals ybar_i - xbar_i' b_B (Stata);
    # swar_w: those of the between regression weighted by T_i (plm's swar)
    eB <- if (method == "sa") fb$e else pl_ols(ym, Xm, Ti)$e
    Xmk <- Xm[, names(fb$b), drop = FALSE]
    xpx <- crossprod(Xmk * sqrt(Ti)); xzx <- crossprod(Xmk * Ti)
    tr <- sum(diag(solve(xpx, xzx)))
    su2 <- (sum(Ti * eB^2) - (n - Kb) * se2) / (N - tr)
  } else {
    su2 <- sB2 - se2 / Tbar
  }
  su2_raw <- su2
  if (!is.finite(su2) || su2 < 0) su2 <- 0
  th <- 1 - sqrt(se2) / sqrt(Ti * su2 + se2)
  thr <- th[match(id, ids)]
  Xs <- X - thr * pl_means(X, id); ys <- y - thr * ave(y, id)
  f <- pl_ols(ys, Xs)
  K <- length(f$b)
  rmse2 <- sum(f$e^2) / (N - K)
  Vc <- rmse2 * f$XtXi
  Vcl <- pl_sandwich(f$X, f$e, cl, f$XtXi, G / (G - 1) * (N - 1) / (N - K))
  Vcl_g <- pl_sandwich(f$X, f$e, cl, f$XtXi, G / (G - 1))
  sl <- pl_slopes(f$b)
  xb <- drop(X[, names(f$b), drop = FALSE] %*% f$b)
  list(b = f$b, V = list(conv = Vc, cluster = Vcl, cluster_g = Vcl_g), omitted = f$omitted, N = N, n = n, K = K, G = G,
       sigma_e = sqrt(se2), sigma_u = sqrt(su2), su2_raw = su2_raw, rho = su2 / (su2 + se2), Tbar = Tbar,
       theta = th, Ti = Ti, rmse = sqrt(rmse2), balanced = balanced, kw = kw, Kb = Kb, sB2 = sB2,
       chi2 = list(conv = pl_wald(f$b, Vc, sl), cluster = pl_wald(f$b, Vcl, sl)),
       r2_o = pl_r2corr(xb, y), r2_b = pl_r2corr(tapply(xb, id, mean), tapply(y, id, mean)),
       r2_w = pl_r2corr(xb - ave(xb, id), y - ave(y, id)), e_star = f$e)
}

# First differences of y and the columns of X named in dcols; the columns
# in lcols (time dummies) enter in levels. Adjacent periods only.
pl_fd_data <- function(d, yv, dcols, X, lcols = character()) {
  prev <- c(NA, seq_len(nrow(d) - 1))
  ok <- !is.na(prev) & c(FALSE, d$id[-1] == d$id[-nrow(d)]) & c(FALSE, d$year[-1] - d$year[-nrow(d)] == 1)
  dy <- d[[yv]] - d[[yv]][prev]
  DX <- X[, dcols, drop = FALSE] - X[prev, dcols, drop = FALSE]
  colnames(DX) <- paste0("D.", dcols)
  XX <- cbind(DX, X[, lcols, drop = FALSE], `_cons` = 1)
  list(y = dy[ok], X = XX[ok, , drop = FALSE], id = d$id[ok], keep = ok)
}

pl_hausman <- function(b1, V1, b2, V2, s1 = NULL, s2 = NULL, variant = c("plain", "sigmamore", "sigmaless")) {
  variant <- match.arg(variant)
  cm <- intersect(setdiff(names(b1), "_cons"), setdiff(names(b2), "_cons"))
  V1 <- V1[cm, cm, drop = FALSE]; V2 <- V2[cm, cm, drop = FALSE]
  if (variant == "sigmamore") V1 <- (s2 / s1)^2 * V1
  if (variant == "sigmaless") V2 <- (s1 / s2)^2 * V2
  D <- V1 - V2; d <- b1[cm] - b2[cm]
  sv <- svd(D)
  tol <- max(sv$d) * length(cm) * 1e-9
  inv <- ifelse(sv$d > tol, 1 / sv$d, 0)
  Dp <- sv$v %*% diag(inv, length(inv)) %*% t(sv$u)
  chi2 <- drop(t(d) %*% Dp %*% d)
  rk <- sum(sv$d > tol)
  c(chi2 = chi2, df = rk, p = pchisq(chi2, rk, lower.tail = FALSE), min_eig = min(eigen((D + t(D)) / 2, only.values = TRUE)$values))
}

# Breusch-Pagan LM (xttest0's form): pooled OLS residuals e; chi-bar-squared
# p-value (half the chi-squared(1) tail); Honda's one-sided z as well
pl_bp <- function(e, id) {
  Ti <- tapply(e, id, length); N <- length(e)
  A1 <- 1 - sum(tapply(e, id, sum)^2) / sum(e^2)
  LM <- N^2 / 2 * A1^2 / (sum(Ti^2) - N)
  c(lm = LM, p_chibar = pchisq(LM, 1, lower.tail = FALSE) / 2, p_chi2 = pchisq(LM, 1, lower.tail = FALSE),
    honda = -sign(A1) * sqrt(LM))
}
