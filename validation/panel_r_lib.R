# panel_r_lib.R
#
# The R reference library for the Panel Regression analysis (PANEL_SPEC.md,
# Section 4): every estimator, variance, statistic and test of the linear
# static panel models, in base R only, sharing no code with the package. It
# grows P0's validation/exploration/p0_panel_lib.R into the references' code.
# Sourced by scripts 68, 69b, 71 and 72 (and 73 from P3), 1.1.0's 84b and
# 85b, and 1.2.0's 92b, 92d and 93b, from the repository root. Not a pipeline step (CLAUDE.md, "Conventions").
#
# Every function takes the outcome y, a design matrix X with Stata-style
# column names ("income_k", "2.employment", "2020.year", "_cons"), the unit id
# (rows sorted by unit and time) and, where it applies, probability weights w
# (constant within units). Collinear columns are dropped as lm() drops them
# (pivoted QR, tolerance 1e-7: the later of two collinear columns); their
# names are returned in $omitted. Weights are normalized to sum to N.
#
#   pr_period()    the time step: the greatest common divisor of the
#                  differences between consecutive times within units (NA when
#                  no unit has two times; PANEL_SPEC P1-D10)
#   pr_summary()   the Panel Summary: units, N, T_i min, mean and max, units
#                  with a gap, singleton units, the period, balanced
#   pr_pool()      pooled OLS: model-based and cluster-robust (CR1) variances
#   pr_fe()        within: Stata's xtreg, fe (its _cons and variance from the
#                  regression of y - ybar_i + ybar on x - xbar_i + xbar; the
#                  cluster factor G/(G-1) (N-1)/(N-k-1)); F_f; R-squared within
#                  (weighted with weights), between and overall; sigma_u,
#                  sigma_e, rho, corr
#   pr_be()        between: OLS on the unit means
#   pr_re()        random-effects GLS with Swamy and Arora's components, in
#                  Baltagi and Chang's trace form when unbalanced (Stata's
#                  xtreg, re sa; plm's random.models = c("within", "between")):
#                  s_e^2 = RSS_W / (N - n - k_W); s_u^2 = (sum_i T_i e_Bi^2 -
#                  (n - K_B) s_e^2) / (N - tr[(sum T_i xbar xbar')^-1 sum T_i^2
#                  xbar xbar']), e_B the residuals of the unweighted between
#                  regression; balanced, s_B^2 - s_e^2 / T. A negative s_u^2 is
#                  set to 0. theta_i = 1 - s_e / sqrt(T_i s_u^2 + s_e^2)
#   pr_fd_data()   first differences of adjacent observations (the previous
#                  row in the same unit, one period earlier); time dummies in
#                  levels, the base the first time with a difference
#   pr_means()     unit means of columns over the rows given
#   pr_hausman()   the classic test, (b - B)' (V_b - V_B)^+ (b - B) over the
#                  common coefficients without _cons, the generalized inverse
#                  by SVD (singular values below max x k x 1e-9 dropped), df the
#                  rank; variants plain, sigmamore, sigmaless
#   pr_hausman_robust()  the auxiliary regression (Wooldridge 2010, 10.7.3):
#                  y - theta_i ybar_i on X - theta_i xbar_i (the intercept 1 -
#                  theta_i) and the within deviations of the time-varying
#                  columns, theta_i from the random-effects fit without the
#                  means; the Wald chi-squared of the deviations' coefficients
#                  with the CR1 variance G/(G-1) (N-1)/(N-K)
#   pr_bp()        Breusch and Pagan's LM (Baltagi and Li's unbalanced form;
#                  xttest0): 0 with p 1 when sigma_u is 0, else the chi-bar
#                  p-value, half the chi-squared(1) tail
#   pr_wald()      the Wald chi-squared of a set of coefficients

pr_period <- function(id, t) {
  d <- unlist(tapply(t, id, function(v) diff(sort(v))), use.names = FALSE)
  d <- d[d > 0]
  if (!length(d)) return(NA_real_)
  g <- function(a, b) if (b < 1e-9) a else g(b, a %% b)
  Reduce(g, d)
}

pr_summary <- function(id, t) {
  Ti <- as.vector(table(id))
  p <- pr_period(id, t)
  gaps <- if (is.na(p)) 0L else sum(tapply(t, id, function(v) any(diff(sort(v)) > p + 1e-9)))
  c(units = length(Ti), N = length(id), T_min = min(Ti), T_mean = mean(Ti), T_max = max(Ti),
    gaps = gaps, singletons = sum(Ti == 1), period = p, balanced = as.numeric(length(unique(Ti)) == 1 && gaps == 0))
}

pr_ols <- function(y, X, w = NULL) {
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

pr_sandwich <- function(X, e, cl, XtXi, q, w = NULL) {
  s <- X * (e * (if (is.null(w)) 1 else w))
  m <- crossprod(rowsum(s, cl, reorder = FALSE))
  V <- q * XtXi %*% m %*% XtXi
  dimnames(V) <- dimnames(XtXi)
  V
}

pr_wald <- function(b, V, which) {
  which <- intersect(which, names(b))
  if (!length(which)) return(c(chi2 = NA, df = 0, p = NA))
  bb <- b[which]
  chi2 <- drop(t(bb) %*% solve(V[which, which, drop = FALSE], bb))
  c(chi2 = chi2, df = length(which), p = pchisq(chi2, length(which), lower.tail = FALSE))
}

pr_r2corr <- function(a, b) if (sd(a) < 1e-8 || sd(b) < 1e-8) 0 else cor(a, b)^2

pr_means <- function(X, id) {
  M <- apply(X, 2, function(v) ave(v, id))
  if (is.null(dim(M))) M <- matrix(M, nrow = nrow(X), dimnames = list(NULL, colnames(X)))
  M
}

pr_norm_w <- function(w, n) if (is.null(w)) NULL else w * n / sum(w)

pr_ftest <- function(b, V, which, df_r) {
  s <- pr_wald(b, V, which)
  k <- unname(s["df"])
  c(F = unname(s["chi2"]) / k, df1 = k, df2 = df_r, p = pf(unname(s["chi2"]) / k, k, df_r, lower.tail = FALSE))
}

# Pooled OLS (and FD on differenced data). X includes "_cons"
pr_pool <- function(y, X, id, w = NULL) {
  N <- length(y); w <- pr_norm_w(w, N)
  f <- pr_ols(y, X, w)
  K <- length(f$b); G <- length(unique(id))
  sl <- setdiff(names(f$b), "_cons")
  rss <- if (is.null(w)) sum(f$e^2) else sum(w * f$e^2)
  ybar <- if (is.null(w)) mean(y) else sum(w * y) / sum(w)
  tss <- if (is.null(w)) sum((y - ybar)^2) else sum(w * (y - ybar)^2)
  Vm <- if (is.null(w)) rss / (N - K) * f$XtXi else NULL
  Vc <- pr_sandwich(f$X, f$e, id, f$XtXi, G / (G - 1) * (N - 1) / (N - K), w)
  list(b = f$b, V = list(model = Vm, cluster = Vc), omitted = f$omitted, N = N, K = K, G = G, r2 = 1 - rss / tss,
       rmse = sqrt(rss / (N - K)), rss = rss, e = f$e,
       test = list(model = if (!is.null(Vm)) pr_ftest(f$b, Vm, sl, N - K), cluster = pr_ftest(f$b, Vc, sl, G - 1)))
}

# Within. X holds no intercept
pr_fe <- function(y, X, id, w = NULL) {
  N <- length(y); n <- length(unique(id)); G <- n
  if (!is.null(w) && any(tapply(w, id, function(v) diff(range(v))) > 0)) stop("weights vary within a unit")
  w <- pr_norm_w(w, N)
  Xd <- X - pr_means(X, id); yd <- y - ave(y, id)
  f <- pr_ols(yd, Xd, w)
  k <- length(f$b); dfr <- N - n - k
  Xk <- X[, names(f$b), drop = FALSE]
  gm <- if (is.null(w)) colMeans(Xk) else colSums(Xk * w) / sum(w)
  gy <- if (is.null(w)) mean(y) else sum(w * y) / sum(w)
  Z <- cbind(sweep(Xd[, names(f$b), drop = FALSE], 2, gm, "+"), `_cons` = 1)
  sw <- if (is.null(w)) 1 else sqrt(w)
  ZtZi <- solve(crossprod(Z * sw)); dimnames(ZtZi) <- list(colnames(Z), colnames(Z))
  b <- c(f$b, `_cons` = gy - sum(gm * f$b))
  rss <- if (is.null(w)) sum(f$e^2) else sum(w * f$e^2)
  se2 <- rss / dfr
  Vm <- if (is.null(w)) se2 * ZtZi else NULL
  Vc <- pr_sandwich(Z, f$e, id, ZtZi, G / (G - 1) * (N - 1) / (N - k - 1), w)
  xb <- drop(Xk %*% f$b) + b[["_cons"]]
  u <- tapply(y - xb, id, mean)
  sl <- names(f$b)
  Ff <- NA_real_
  if (is.null(w)) {
    rssp <- sum(pr_ols(y, cbind(Xk, `_cons` = 1))$e^2)
    Ff <- ((rssp - rss) / (n - 1)) / (rss / dfr)
  }
  list(b = b, V = list(model = Vm, cluster = Vc), omitted = f$omitted, N = N, n = n, k = k, G = G, df_r = dfr,
       sigma_e = sqrt(se2), sigma_u = sd(u), rho = var(u) / (var(u) + se2), corr = cor(xb, u[as.character(id)]),
       r2_w = 1 - rss / sum((if (is.null(w)) 1 else w) * yd^2), r2_o = cor(y, xb)^2,
       r2_b = cor(tapply(y, id, mean), tapply(xb, id, mean))^2, rss = rss,
       F_f = c(F = Ff, df1 = n - 1, df2 = dfr, p = if (is.na(Ff)) NA else pf(Ff, n - 1, dfr, lower.tail = FALSE)),
       test = list(model = if (!is.null(Vm) && k) pr_ftest(b, Vm, sl, dfr), cluster = if (k) pr_ftest(b, Vc, sl, G - 1)))
}

# Between. X includes "_cons"
pr_be <- function(y, X, id) {
  ids <- unique(id); Ti <- as.vector(table(factor(id, levels = ids)))
  Xm <- rowsum(X, id, reorder = FALSE) / Ti
  ym <- drop(rowsum(y, id, reorder = FALSE)) / Ti
  f <- pr_ols(ym, Xm)
  n <- length(ym); K <- length(f$b)
  rss <- sum(f$e^2); s2 <- rss / (n - K)
  V <- s2 * f$XtXi
  sl <- setdiff(names(f$b), "_cons")
  xb <- drop(X[, names(f$b), drop = FALSE] %*% f$b)
  list(b = f$b, V = list(model = V), omitted = f$omitted, n = n, K = K, rmse = sqrt(s2),
       r2_b = 1 - rss / sum((ym - mean(ym))^2), r2_o = pr_r2corr(xb, y), r2_w = pr_r2corr(xb - ave(xb, id), y - ave(y, id)),
       test = list(model = pr_ftest(f$b, V, sl, n - K)))
}

# The Swamy-Arora components (Baltagi and Chang's form when unbalanced)
pr_sa <- function(y, X, id) {
  N <- length(y); ids <- unique(id); n <- length(ids)
  Ti <- as.vector(table(factor(id, levels = ids)))
  Xd <- X - pr_means(X, id); yd <- y - ave(y, id)
  fw <- pr_ols(yd, Xd[, colnames(X) != "_cons", drop = FALSE])
  kw <- length(fw$b)
  se2 <- sum(fw$e^2) / (N - n - kw)
  Xm <- rowsum(X, id, reorder = FALSE) / Ti; ym <- drop(rowsum(y, id, reorder = FALSE)) / Ti
  fb <- pr_ols(ym, Xm)
  Kb <- length(fb$b)
  balanced <- length(unique(Ti)) == 1
  if (balanced) su2 <- sum(fb$e^2) / (n - Kb) - se2 / Ti[1]
  else {
    Xmk <- Xm[, names(fb$b), drop = FALSE]
    tr <- sum(diag(solve(crossprod(Xmk * sqrt(Ti)), crossprod(Xmk * Ti))))
    su2 <- (sum(Ti * fb$e^2) - (n - Kb) * se2) / (N - tr)
  }
  list(se2 = se2, su2_raw = su2, su2 = if (is.finite(su2) && su2 > 0) su2 else 0, Ti = Ti, ids = ids, n = n,
       kw = kw, Kb = Kb, balanced = balanced)
}

pr_theta <- function(c) 1 - sqrt(c$se2) / sqrt(c$Ti * c$su2 + c$se2)

# Random effects (GLS). X includes "_cons"
pr_re <- function(y, X, id) {
  N <- length(y)
  c <- pr_sa(y, X, id)
  th <- pr_theta(c); thr <- th[match(id, c$ids)]
  Xs <- X - thr * pr_means(X, id); ys <- y - thr * ave(y, id)
  f <- pr_ols(ys, Xs)
  K <- length(f$b); G <- c$n
  rmse2 <- sum(f$e^2) / (N - K)
  Vm <- rmse2 * f$XtXi
  Vc <- pr_sandwich(f$X, f$e, id, f$XtXi, G / (G - 1) * (N - 1) / (N - K))
  sl <- setdiff(names(f$b), "_cons")
  xb <- drop(X[, names(f$b), drop = FALSE] %*% f$b)
  list(b = f$b, V = list(model = Vm, cluster = Vc), omitted = f$omitted, N = N, n = c$n, K = K, G = G,
       sigma_e = sqrt(c$se2), sigma_u = sqrt(c$su2), su2_raw = c$su2_raw, rho = c$su2 / (c$su2 + c$se2),
       theta = th, theta_q = c(min = min(th), p50 = unname(quantile(th, 0.5, type = 2)), max = max(th)),
       balanced = c$balanced, rmse = sqrt(rmse2),
       test = list(model = pr_wald(f$b, Vm, sl), cluster = pr_wald(f$b, Vc, sl)),
       r2_o = pr_r2corr(xb, y), r2_b = pr_r2corr(tapply(xb, id, mean), tapply(y, id, mean)),
       r2_w = pr_r2corr(xb - ave(xb, id), y - ave(y, id)))
}

# Correlated random effects: the unit means of the time-varying columns tv
# (named "mean:<col>"), then pr_re()
pr_cre <- function(y, X, id, tv) {
  M <- pr_means(X[, tv, drop = FALSE], id); colnames(M) <- paste0("mean:", tv)
  fit <- pr_re(y, cbind(X, M), id)
  mn <- intersect(colnames(M), names(fit$b))
  fit$mundlak <- list(model = pr_wald(fit$b, fit$V$model, mn), cluster = pr_wald(fit$b, fit$V$cluster, mn))
  fit$means_omitted <- setdiff(colnames(M), mn)
  fit
}

# First differences: the rows whose previous row is the same unit one period
# earlier. dcols are differenced; lcols (time dummies) enter in levels
pr_fd_data <- function(y, X, id, t, period, dcols, lcols = character()) {
  N <- length(y)
  prev <- c(NA, seq_len(N - 1))
  ok <- c(FALSE, id[-1] == id[-N] & abs(t[-1] - t[-N] - period) < 1e-9)
  DX <- X[, dcols, drop = FALSE] - X[prev, dcols, drop = FALSE]
  colnames(DX) <- paste0("D.", dcols)
  XX <- cbind(DX, X[, lcols, drop = FALSE], `_cons` = 1)
  list(y = (y - y[prev])[ok], X = XX[ok, , drop = FALSE], id = id[ok], t = t[ok], keep = ok)
}

pr_hausman <- function(b1, V1, b2, V2, s1 = NULL, s2 = NULL, variant = c("sigmamore", "plain", "sigmaless")) {
  variant <- match.arg(variant)
  cm <- intersect(setdiff(names(b1), "_cons"), setdiff(names(b2), "_cons"))
  V1 <- V1[cm, cm, drop = FALSE]; V2 <- V2[cm, cm, drop = FALSE]
  if (variant == "sigmamore") V1 <- (s2 / s1)^2 * V1
  if (variant == "sigmaless") V2 <- (s1 / s2)^2 * V2
  D <- V1 - V2; d <- b1[cm] - b2[cm]
  sv <- svd(D)
  tol <- max(sv$d) * length(cm) * 1e-9
  inv <- ifelse(sv$d > tol, 1 / sv$d, 0)
  chi2 <- drop(t(d) %*% (sv$v %*% diag(inv, length(inv)) %*% t(sv$u)) %*% d)
  rk <- sum(sv$d > tol)
  c(chi2 = chi2, df = rk, p = if (chi2 >= 0) pchisq(chi2, rk, lower.tail = FALSE) else 1)
}

# The robust Hausman test by the auxiliary regression. X includes "_cons";
# tv the time-varying columns
pr_hausman_robust <- function(y, X, id, tv) {
  N <- length(y)
  c <- pr_sa(y, X, id)
  th <- pr_theta(c)[match(id, c$ids)]
  Xq <- X - th * pr_means(X, id)
  Wd <- X[, tv, drop = FALSE] - pr_means(X[, tv, drop = FALSE], id); colnames(Wd) <- paste0("w:", tv)
  f <- pr_ols(y - th * ave(y, id), cbind(Xq, Wd))
  K <- length(f$b); G <- c$n
  V <- pr_sandwich(f$X, f$e, id, f$XtXi, G / (G - 1) * (N - 1) / (N - K))
  wt <- pr_wald(f$b, V, colnames(Wd))
  list(chi2 = wt, tested = intersect(colnames(Wd), names(f$b)), omitted = f$omitted)
}

# Breusch-Pagan LM from the pooled OLS residuals e; sigma_u of the RE fit
pr_bp <- function(e, id, sigma_u) {
  Ti <- tapply(e, id, length); N <- length(e)
  A1 <- 1 - sum(tapply(e, id, sum)^2) / sum(e^2)
  LM <- N^2 / 2 * A1^2 / (sum(Ti^2) - N)
  if (sigma_u <= 0) return(c(lm = 0, df = 1, p = 1, lm_formula = LM))
  c(lm = LM, df = 1, p = pchisq(LM, 1, lower.tail = FALSE) / 2, lm_formula = LM)
}
