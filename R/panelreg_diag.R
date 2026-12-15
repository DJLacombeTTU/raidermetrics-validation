# panelreg_diag.R
#
# Wooldridge's test for serial correlation in Panel Regression
# (DIAGNOSTICS_SPEC.md, Section 4.4; Wooldridge 2010, Section 10.6.3;
# Drukker 2003), new in 1.2.0 (phase V3): an internal function returning
# values and footnote codes, never text (hard rule 6). Base R and stats only.
#
# panelreg_diag_design() rebuilds, read only, panelreg_fit()'s sample in its
# order (by unit, then time), the units, times and the time step the
# analysis infers (panelreg_period()), and the pooled design: the term
# engine's columns and, with time effects, the time dummies, with
# panelreg_fit()'s own helpers. panelreg_fit() is not changed (Section 1.2).
#
# The test, whatever the estimator (it tests the idiosyncratic errors): with
# Delta v_it = v_it - v_i,t-delta where both rows exist, OLS without an
# intercept of Delta y on Delta X (X the identified non-intercept columns of
# the pooled design, products differenced as products; a column whose
# differences are all zero, by the first-difference estimator's rule, left
# out, as are collinear ones); its residuals
# e; OLS without an intercept of e_it on e_i,t-delta over the rows where both
# exist (a unit needs three consecutive times), with the cluster-robust
# variance by unit, G/(G - 1) (N - 1)/(N - k), k = 1; F = ((rho + 0.5) /
# SE)^2 on (1, G - 1). Codes: diag_weights (probability weights: blank,
# Q-PN1), serial_few_units (fewer than 2 units with three consecutive times:
# blank; otherwise, when units drop out, a note with the counts).

panelreg_diag_design <- function(fit, data, dep, unit, time, covs = character(0), factors = character(0),
                                 estimator = "fe", timeEffects = FALSE, weights = NULL, modelTerms = NULL,
                                 transforms = NULL, depTransform = "none", ...) {
  if (!inherits(fit, "raidermetrics_panelreg")) stop("panelreg_diag_design(): `fit` is not a panelreg_fit() result")
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  depTransform <- te_dep_transform_arg(depTransform)
  weighted <- !is.null(weights)
  if (identical(estimator, "be")) timeEffects <- FALSE
  tnum <- panelreg_time_numeric(data[[time]])
  tnum[is.infinite(tnum)] <- NA
  tname <- ".panelreg_time"
  while (tname %in% names(data)) tname <- paste0(tname, "_")
  d2 <- data
  d2[[tname]] <- tnum
  s <- prep_sample(d2, dep, c(covs, tname), factors, unit, TRUE, weights)
  # the times as panelreg_fit() uses them (1.5.1, R/tolerance.R)
  t_all <- rm_snap_whole(s$xcov[[tname]], scale = 1)
  s$xcov[[tname]] <- NULL
  s$covs <- covs
  ord <- order(s$g, t_all)
  s$y <- te_dep_apply(s$y[ord], depTransform, dep)
  s$xcov <- lapply(s$xcov, function(x) x[ord])
  s$xfac <- lapply(s$xfac, function(x) x[ord])
  if (weighted) s$w <- s$w[ord]
  t <- t_all[ord]
  u <- match(s$g[ord], unique(s$g[ord]))
  s$g <- u
  period <- panelreg_period(u, t)
  pd <- terms_design(s, data, list(), modelTerms, transforms)
  X <- pd$X[, colnames(pd$X) != "intercept", drop = FALSE]
  times <- sort(unique(t))
  if (isTRUE(timeEffects) && length(times) > 1) {
    TD <- vapply(times[-1], function(v) as.numeric(t == v), numeric(length(t)))
    if (is.null(dim(TD))) TD <- matrix(TD, length(t))
    colnames(TD) <- paste0("time:", format_time(times[-1]))
    X <- cbind(X, TD)
  }
  if (length(s$y) != fit$panel$n_rows || !identical(period, fit$fit$period)) {
    stop("panelreg_diag_design(): the rebuilt sample does not reproduce the fit")
  }
  list(y = s$y, X = X, u = u, t = t, period = period, n_units = max(u), weighted = weighted)
}

# Wooldridge's test on the design. `pairs`, for the tests' mocks only,
# replaces the rows with a previous row one period earlier (a logical
# vector over the rows).
panelreg_diag_serial <- function(dd, pairs = NULL) {
  blank <- function(notes) list(rho = NA_real_, se = NA_real_, stat = NA_real_, df1 = NA_integer_, df2 = NA_integer_, p = NA_real_,
                                units = NA_integer_, n = NA_integer_, notes = notes)
  if (dd$weighted) return(blank(list(rm_note("diag_weights"))))
  N <- length(dd$y)
  u <- dd$u
  t <- dd$t
  same <- c(FALSE, u[-1] == u[-N])
  pair <- if (is.null(pairs)) same & !is.na(dd$period) & abs(c(NA, t[-1] - t[-N]) - dd$period) < 1e-9 else pairs
  pair[is.na(pair)] <- FALSE
  i <- which(pair)
  units_all <- dd$n_units
  if (length(i) > 0) {
    Dy <- dd$y[i] - dd$y[i - 1]
    DX <- dd$X[i, , drop = FALSE] - dd$X[i - 1, , drop = FALSE]
    # a column that does not change within units: the first-difference
    # estimator's rule (panelreg_fit()), not exact inequality (1.5.1)
    if (ncol(DX) > 0) DX <- DX[, apply(abs(DX), 2, max) > 1e-10 * pmax(1, apply(abs(dd$X), 2, max)), drop = FALSE]
    e <- rep(NA_real_, N)
    e[i] <- if (ncol(DX) > 0) qr.resid(qr(DX, tol = 1e-7), Dy) else Dy
    # an exact fit (edge row D03; N1's criterion, the panel estimators'
    # rss <= 1e-24 tss): the residuals are zero up to rounding, and the test
    # is not computed from that rounding
    if (sum(e[i]^2) <= 1e-24 * sum(Dy^2)) return(blank(list(rm_note("diag_exact_fit"))))
    # rows whose previous row also has a residual: three consecutive times
    j <- i[pair[i - 1]]
  } else j <- integer(0)
  G <- length(unique(u[j]))
  if (G < 2) return(blank(list(rm_note("serial_few_units", units = G, left_out = units_all - G, blank = TRUE))))
  ee <- e[j]
  el <- e[j - 1]
  g <- u[j]
  rho <- sum(ee * el) / sum(el^2)
  r <- ee - rho * el
  n <- length(ee)
  sg <- rowsum(el * r, g)
  V <- G / (G - 1) * (n - 1) / (n - 1) * sum(sg^2) / sum(el^2)^2
  se <- sqrt(V)
  Fst <- ((rho + 0.5) / se)^2
  notes <- if (G < units_all) list(rm_note("serial_few_units", units = G, left_out = units_all - G, blank = FALSE)) else list()
  list(rho = rho, se = se, stat = Fst, df1 = 1L, df2 = as.integer(G - 1), p = stats::pf(Fst, 1, G - 1, lower.tail = FALSE),
       units = G, n = n, notes = notes)
}
