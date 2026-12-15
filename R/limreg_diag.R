# limreg_diag.R
#
# The Tobit family's diagnostic tests (DIAGNOSTICS_SPEC.md, Sections 4.1 and
# 4.2), new in 1.2.0 (phase V3): internal functions that the jamovi layer
# (V5) calls after limreg_fit(), returning values and footnote codes, never
# text (hard rule 6). Base R and stats only.
#
# limreg_diag_design() rebuilds, read only, what the tests need from the
# arguments of the limreg_fit() call and its result: the sample after the
# factor levels at a limit (or open on one side) are dropped, the identified
# columns X, the rows' observation intervals (Section 1 of TOBIT_SPEC.md),
# the weights and clusters, and theta = c(b, ln sigma) from the fit. It
# repeats limreg_fit()'s own steps with its own helpers, in its order, and
# checks the result against the fit (the latent means equal fit$fitted, the
# log likelihood fit$fit$ll). limreg_fit() is not changed (Section 1.2).
#
#   limreg_diag_het()  the heteroskedasticity test (Section 4.1): the
#       auxiliary fit with ln sigma_i = s + z_i' gamma, z the identified
#       non-intercept columns, by Newton (ml_newton()) from (b, s, 0) with
#       the same rows, weights and iteration limit; LR = 2 (ll_het - ll)
#       under model-based SEs without weights, otherwise the Wald chi2 of
#       gamma with the auxiliary fit's robust or clustered variance and
#       Stata's multipliers n/(n - 1) and G/(G - 1). Tobit and interval
#       regression (decision 5: not truncated). Codes: het_fit_failed (the
#       auxiliary fit did not converge, or its information is not positive
#       definite), diag_no_regressors (no non-intercept column).
#   limreg_diag_cm()   the conditional-moment normality test (Section 4.2):
#       CM = n R^2 (uncentered) of 1 on [the rows' scores in (b, ln sigma),
#       m3, m4] at the estimate, and its parametric bootstrap p-value
#       (1 + #{CM*_r >= CM}) / (B_ok + 1) (V1-D) from `reps` replicates
#       drawn as Section 4.2 specifies (set.seed(seed, "Mersenne-Twister",
#       "Inversion", "Rejection"), then one rnorm(n) per replicate in row
#       order), each draw mapped to the row's observation and refitted by the
#       analysis's own Newton fit from the estimate. The caller's RNG kind
#       and .Random.seed are restored on exit. Codes: cm_failures (k of B
#       replicates did not converge; with more than 5%, the p-value is blank:
#       V0-F), cm_cluster (clustered SEs: blank; Section 17.2, item 1),
#       diag_weights (probability weights: blank; Q-T2), cm_no_grid (interval
#       regression with two bound variables whose rows do not form one grid:
#       blank; V0-D (a)).
# Truncated regression has neither test (decision 5); the functions return
# NULL for it.

# The design of the fitted model, from the arguments of the limreg_fit() call
# that gave `fit` (the arguments of limreg_fit(), unchanged)
limreg_diag_design <- function(fit, data, dep = NULL, covs = character(0), factors = character(0),
                               model = c("tobit", "truncated", "interval"), lower = NULL, upper = NULL,
                               seType = c("oim", "robust", "cluster"), cluster = NULL, weights = NULL, maxIter = NULL,
                               lowerBound = NULL, upperBound = NULL, bracketCode = NULL, cutPoints = NULL,
                               bracketLowOpen = FALSE, bracketHighOpen = TRUE, modelTerms = NULL, transforms = NULL) {
  if (!inherits(fit, "raidermetrics_limreg")) stop("limreg_diag_design(): `fit` is not a limreg_fit() result")
  if (missing(model)) model <- "tobit"
  if (missing(seType)) seType <- "oim"
  if (is.null(maxIter)) maxIter <- if (model %in% c("truncated", "interval")) 2000 else 300
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  interval <- model == "interval"
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  lim <- if (interval) {
    li <- limreg_interval_limits(lower, upper)
    if (li$ok) li$lim else c(lower = -Inf, upper = Inf)
  } else limreg_limits(lower, upper)
  ib <- NULL
  if (interval) {
    ib <- limreg_interval_bounds(data, lowerBound, upperBound, bracketCode, cutPoints, bracketLowOpen, bracketHighOpen)
    dep <- ib$row_var
    rn <- as.numeric(seq_len(nrow(data)))
    rn[ib$missing] <- NA_real_
    data[[dep]] <- rn
  }
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights)
  # the outcome as limreg_fit() uses it (1.5.1)
  if (!interval) s$y <- limreg_limit_y(s$y, lim)
  at_limit <- list()
  if (model == "tobit") {
    al <- limreg_levels_at_limit(s, lim)
    s <- al$s
    at_limit <- al$at_limit
  } else if (interval) {
    al <- limreg_levels_open(s, ib$lo, ib$hi)
    s <- al$s
    at_limit <- al$at_limit
  }
  prep <- terms_design(s, data, at_limit, modelTerms, transforms)
  y <- prep$y
  n <- prep$n
  w <- if (weighted) prep$w else rep(1, n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  idx <- sort(cc$idx)
  keys <- prep$col_keys[idx]
  X <- prep$X[, idx, drop = FALSE]
  rows <- if (interval) limreg_rows(NULL, model, lim, w, lo = ib$lo[y], hi = ib$hi[y]) else limreg_rows(y, model, lim, w)
  b <- fit$coefs$estimate[match(keys, fit$coefs$key)]
  theta <- stats::setNames(c(b, fit$scale$estimate[fit$scale$key == "lnsigma"]), c(keys, "lnsigma"))
  mu <- drop(X %*% b)
  if (length(mu) != length(fit$fitted) || max(abs(mu - fit$fitted)) > 1e-8 * max(1, abs(fit$fitted))) {
    stop("limreg_diag_design(): the rebuilt design does not reproduce the fit")
  }
  list(X = X, keys = keys, rows = rows, theta = theta, mu = mu, sigma = exp(theta[["lnsigma"]]), w = w, g = prep$g,
       n = n, k = length(keys), model = model, lim = lim, weighted = weighted, clustered = clustered, seType = seType,
       maxIter = maxIter, ll = fit$fit$ll, y = if (interval) NULL else y,
       lo = if (interval) ib$lo[y] else NULL, hi = if (interval) ib$hi[y] else NULL,
       brackets = if (interval) !is.null(ib$brackets) else FALSE, cuts = if (interval) ib$cuts else NULL,
       record = prep$record, te = diag_te_parts(prep, cc, s, s, at_limit))
}

# The heteroskedastic model's log likelihood, score and information at
# theta = c(b, s, gamma): ln sigma_i = s + z_i' gamma (S1 = [1, Z]), the
# rows' observation intervals without truncation (Tobit and interval)
limreg_het_eval <- function(theta, X, S1, rows) {
  k <- ncol(X)
  mu <- drop(X %*% theta[seq_len(k)])
  s <- drop(S1 %*% theta[-seq_len(k)])
  sigma <- exp(s)
  n <- length(mu)
  r <- list(ll = numeric(n), dm = numeric(n), ds = numeric(n), dmm = numeric(n), dms = numeric(n), dss = numeric(n))
  pt <- rows$l == rows$u
  if (any(pt)) {
    z <- (rows$l[pt] - mu[pt]) / sigma[pt]
    r$ll[pt] <- stats::dnorm(z, log = TRUE) - s[pt]
    r$dm[pt] <- z / sigma[pt]
    r$ds[pt] <- z^2 - 1
    r$dmm[pt] <- -1 / sigma[pt]^2
    r$dms[pt] <- -2 * z / sigma[pt]
    r$dss[pt] <- -2 * z^2
  }
  if (any(!pt)) {
    iv <- limreg_interval_terms(mu[!pt], sigma[!pt], rows$l[!pt], rows$u[!pt])
    for (nm in names(r)) r[[nm]][!pt] <- iv[[nm]]
  }
  w <- rows$w
  S <- cbind(X * (w * r$dm), S1 * (w * r$ds))
  Hbs <- crossprod(X, S1 * (w * r$dms))
  H <- -rbind(cbind(crossprod(X, X * (w * r$dmm)), Hbs), cbind(t(Hbs), crossprod(S1, S1 * (w * r$dss))))
  list(ll = sum(w * r$ll), g = colSums(S), H = H, S = S)
}

# The heteroskedasticity test (Section 4.1). `fit_het`, for the tests' mocks
# only, replaces the auxiliary fit (a function of the start, returning
# ml_newton()'s list).
limreg_diag_het <- function(dd, fit_het = NULL) {
  if (dd$model == "truncated") return(NULL)
  lr <- dd$seType == "oim" && !dd$weighted
  blank <- function(notes) list(test = if (lr) "lr" else "wald", stat = NA_real_, df = NA_integer_, p = NA_real_, notes = notes)
  if (dd$k <= 1) return(blank(list(rm_note("diag_no_regressors"))))
  Z <- dd$X[, -1, drop = FALSE]
  q <- ncol(Z)
  S1 <- cbind(1, Z)
  k <- dd$k
  start <- c(dd$theta, rep(0, q))
  ev <- function(th) limreg_het_eval(th, dd$X, S1, dd$rows)
  ll_of <- function(th) {
    v <- ev(th)$ll
    if (is.finite(v)) v else -Inf
  }
  nr <- tryCatch(if (is.null(fit_het)) ml_newton(start, evaluate = ev, loglik = ll_of, max_iter = dd$maxIter) else fit_het(start),
                 error = function(e) NULL)
  ok <- !is.null(nr) && identical(nr$status, "converged") && !is.null(nr$Hinv) && all(is.finite(nr$theta))
  if (ok) {
    eq <- binreg_equilibrate(nr$H)
    ok <- eq$ok && min(eigen(nr$H * outer(eq$s, eq$s), symmetric = TRUE, only.values = TRUE)$values) > 0
  }
  if (!ok) return(blank(list(rm_note("het_fit_failed"))))
  if (lr) {
    stat <- 2 * (nr$ll - dd$ll)
  } else {
    gi <- (k + 2):(k + 1 + q)
    Hinv <- nr$Hinv
    S <- nr$state$S
    n <- dd$n
    G <- if (dd$clustered) length(unique(dd$g)) else NA_integer_
    V <- if (dd$clustered) {
      Sg <- rowsum(S, dd$g)
      G / (G - 1) * (Hinv %*% crossprod(Sg) %*% Hinv)
    } else n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv)
    gam <- nr$theta[gi]
    # the package's Wald rule (vcov_rank(), wald_quad(): solved on the
    # correlation scale, so a rescaled predictor gives the same statistic; a
    # variance matrix of rank below q blanks the row, as 1.0.0's Wald tests
    # with too few clusters do). V6's edge rows D16, D19 and D20: solve() on
    # V itself stopped the analysis
    Vg <- V[gi, gi, drop = FALSE]
    rk <- vcov_rank(Vg)
    if (rk < q) {
      return(blank(list(if (dd$clustered) rm_note("wald_rank", test = "het", G = G, rank = rk, q = q) else rm_note("het_rank", rank = rk, q = q))))
    }
    stat <- wald_quad(gam, Vg)
  }
  list(test = if (lr) "lr" else "wald", stat = stat, df = as.integer(q), p = stats::pchisq(stat, q, lower.tail = FALSE),
       notes = list())
}

# The third- and fourth-moment contributions of Section 4.2 at mu, sigma: a
# point v^3 and v^4 - 3; an interval [l, u] the truncated-normal moments, the
# terms of an infinite bound 0
limreg_cm_moments <- function(mu, sigma, rows) {
  n <- length(mu)
  m3 <- m4 <- numeric(n)
  pt <- rows$l == rows$u
  v <- (rows$l[pt] - mu[pt]) / sigma
  m3[pt] <- v^3
  m4[pt] <- v^4 - 3
  if (any(!pt)) {
    zl <- (rows$l[!pt] - mu[!pt]) / sigma
    zu <- (rows$u[!pt] - mu[!pt]) / sigma
    P <- exp(limreg_log_prob(zl, zu))
    fl <- ifelse(is.finite(zl), stats::dnorm(zl), 0)
    fu <- ifelse(is.finite(zu), stats::dnorm(zu), 0)
    zl[!is.finite(zl)] <- 0
    zu[!is.finite(zu)] <- 0
    m3[!pt] <- ((zl^2 + 2) * fl - (zu^2 + 2) * fu) / P
    m4[!pt] <- ((zl^3 + 3 * zl) * fl - (zu^3 + 3 * zu) * fu) / P
  }
  list(m3 = m3, m4 = m4)
}

# CM at theta for the rows: n R^2 (uncentered) of 1 on [S, m3, m4]
limreg_cm_stat <- function(theta, X, rows) {
  k <- ncol(X)
  S <- limreg_eval(theta, X, rows)$S
  m <- limreg_cm_moments(drop(X %*% theta[seq_len(k)]), exp(theta[[k + 1]]), rows)
  G <- cbind(S, m$m3, m$m4)
  sum(qr.fitted(qr(G), rep(1, nrow(G)))^2)
}

# The observation scheme of the bootstrap (Section 4.2; V0-D (a)): a
# function of the draws giving each row's observation, or NULL when interval
# data with two bound variables do not form one grid. Tobit: censored at the
# limits. Interval: the cells of the grid (the cut points in bracket mode,
# otherwise every finite bound), (-Inf, g_1], (g_1, g_2], ..., (g_m, Inf), a
# row observed exactly kept exact.
limreg_cm_scheme <- function(dd) {
  if (dd$model == "tobit") return(function(ys) limreg_rows(ys, "tobit", dd$lim, rep(1, length(ys))))
  lo <- dd$lo
  hi <- dd$hi
  exact <- !is.na(lo) & !is.na(hi) & lo == hi
  grid <- if (dd$brackets) dd$cuts else sort(unique(c(lo[!exact], hi[!exact])))
  grid <- grid[is.finite(grid)]
  j_lo <- ifelse(is.na(lo), 0L, match(lo, grid))
  j_hi <- ifelse(is.na(hi), length(grid) + 1L, match(hi, grid))
  cell <- exact | (!is.na(j_lo) & !is.na(j_hi) & j_hi == j_lo + 1L)
  if (!all(cell)) return(NULL)
  lo_of <- c(NA, grid)
  hi_of <- c(grid, NA)
  function(ys) {
    j <- findInterval(ys, grid, left.open = TRUE) + 1L
    l <- lo_of[j]
    u <- hi_of[j]
    l[exact] <- u[exact] <- ys[exact]
    limreg_rows(NULL, "interval", dd$lim, rep(1, length(ys)), lo = l, hi = u)
  }
}

# One replicate's refit by the analysis's own Newton fit from the estimate:
# its theta when it converged to a maximum with a positive definite
# information (as limreg_fit() requires), otherwise NULL
limreg_cm_refit <- function(dd, rows) {
  nr <- tryCatch(
    if (dd$model == "tobit") limreg_newton(dd$theta, dd$X, rows, dd$maxIter)
    else limreg_newton_interval(dd$theta, dd$X, rows, dd$maxIter, limreg_interval_boundary(dd$X, rows)),
    error = function(e) NULL)
  if (is.null(nr) || nr$status != "converged") return(NULL)
  eq <- binreg_equilibrate(nr$H)
  if (!eq$ok || !(min(eigen(nr$H * outer(eq$s, eq$s), symmetric = TRUE, only.values = TRUE)$values) > 0)) return(NULL)
  nr$theta
}

# The conditional-moment test (Section 4.2). `refit`, for the tests' mocks
# only, replaces limreg_cm_refit() (a function of dd, the rows and the
# replicate's number).
limreg_diag_cm <- function(dd, reps = 499L, seed = 12345L, refit = NULL) {
  if (dd$model == "truncated") return(NULL)
  blank <- function(notes) list(stat = NA_real_, B = as.integer(reps), B_ok = NA_integer_, failures = NA_integer_, p = NA_real_,
                                seed = as.integer(seed), notes = notes)
  if (dd$clustered) return(blank(list(rm_note("cm_cluster"))))
  if (dd$weighted) return(blank(list(rm_note("diag_weights"))))
  scheme <- limreg_cm_scheme(dd)
  if (is.null(scheme)) return(blank(list(rm_note("cm_no_grid"))))
  cm <- limreg_cm_stat(dd$theta, dd$X, dd$rows)

  # the caller's random-number state, restored on exit
  kind <- RNGkind()
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL
  on.exit({
    suppressWarnings(RNGkind(kind[1], kind[2], kind[3]))
    if (had) assign(".Random.seed", old, envir = globalenv())
    else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  }, add = TRUE)
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")

  n <- dd$n
  cms <- rep(NA_real_, reps)
  for (r in seq_len(reps)) {
    ys <- dd$mu + dd$sigma * stats::rnorm(n)
    rows <- scheme(ys)
    th <- if (is.null(refit)) limreg_cm_refit(dd, rows) else refit(dd, rows, r)
    if (!is.null(th)) cms[r] <- limreg_cm_stat(th, dd$X, rows)
  }
  ok <- sum(!is.na(cms))
  fails <- reps - ok
  x <- sum(cms >= cm, na.rm = TRUE)
  blank_p <- fails > 0.05 * reps
  notes <- if (fails > 0) list(rm_note("cm_failures", k = fails, B = as.integer(reps), blank = blank_p)) else list()
  list(stat = cm, B = as.integer(reps), B_ok = ok, failures = fails, exceed = x,
       p = if (blank_p) NA_real_ else (1 + x) / (ok + 1), seed = as.integer(seed), notes = notes)
}
