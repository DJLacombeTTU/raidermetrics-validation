# panelreg_fit.R
#
# The plain linear static panel estimator (PANEL_SPEC.md, Sections 1 and 3)
# for the Panel Regression analysis: pooled OLS, fixed effects (one-way, or
# two-way with time dummies), random effects (Swamy and Arora's components in
# Baltagi and Chang's form; PD3 as settled) with or without the Mundlak
# correction, between, and first differences; model-based and cluster-robust
# (by unit) standard errors with Stata's small-sample factors; probability
# weights for pooled OLS, fixed effects and first differences (PD12); the
# Panel Summary, the variance components, the R-squared measures, the model
# test, and the F test of the unit effects, the Breusch-Pagan LM test, the
# Mundlak test and the Hausman test. Base R and stats only: no jmvcore (hard
# rule 6), no formulas, no unit dummies (the unit effects are removed by
# demeaning; no N-by-N matrix is formed).
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome, numeric
#   unit        the unit variable (any type)
#   time        the time variable: numbers, or a factor or text column holding
#               numbers; whole numbers after listwise deletion
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors unordered)
#   estimator   "fe" (the default), "pooled", "re", "be" or "fd"
#   timeEffects time dummies as fixed regressors (not for "be"); in "fd" in
#               levels on the differenced rows, the base the first time with
#               a difference
#   mundlak     "re" only: the unit means of the time-varying columns added
#   hausman     "fe" or "re" only: the Hausman test of fixed against random
#               effects (classic with sigmamore under model-based SEs; under
#               cluster-robust SEs the robust form, the Mundlak test, P2-D1)
#   seType      "cluster" (the default; clustered by unit) or "model"
#   weights     an optional probability-weight variable, constant within
#               units; "pooled", "fe" and "fd" only, with seType "cluster"
#   ciWidth     confidence level in percent
#   modelTerms, transforms, ame, mem, predMargins, cme, cmeDiff,
#               turningPoints, termTests, varTests   1.1.0's terms and
#               effects (INTERACTIONS_SPEC.md, Sections 4 and 6.1)
#   depTransform "none" (1.0.0), "log" or "ihs": the outcome's transformation
#               (Sections 3.10, 3.11 and 4; R/terms_outcome.R), which adds
#               percent_effects (log) or elasticities and units_check (ihs),
#               each table with its variance, over the rows the effects use
#               (first differences: every row that enters a difference);
#               .unitsCheck is internal (FALSE in the units check's own refit)
#
# The checks, in order (PANEL_SPEC.md, Section 3, "The order of the checks"):
#   1. the options: variable_repeated; with weights, weights_estimator_not_
#      allowed (re, be), weights_se_not_allowed, weights_hausman_not_available
#      (a note); be_model_based (a note);
#   2. the sample: time_not_numeric; listwise deletion over the outcome, the
#      covariates, the factors, the unit, the time and the weights
#      (rows_dropped), the weights' signs; time_not_integer;
#   3. the panel: duplicate_unit_time, weights_vary_within_unit,
#      too_few_units, the period;
#   4. the design: the factors' notes and collinear_omitted on the pooled
#      design; then fe: time_invariant_omitted, collinear_omitted (within),
#      no_time_varying, singleton_units, fe_no_df; fd: the differences,
#      fd_no_pairs, fd_rows_without_previous, time_invariant_omitted,
#      no_time_varying; re: re_no_within_df, re_too_few_units; be:
#      be_too_few_units;
#   5. the fit: re's sigma_u_zero;
#   6. the tests: mundlak_none, hausman_none;
#   7. few_clusters.
#
# Value: a list of class "raidermetrics_panelreg":
#   coefs        the coefficient table (intercept, covariates, factor levels):
#                key, label, type, variable, level, estimate, se, stat, df, p,
#                lower, upper, omitted, omit_reason
#   time_effects the time dummies' table (key "time:<value>", label the
#                value), the same columns; zero rows without timeEffects
#   means        the unit means' table (key "mean:<key>", label "Mean of
#                <label>"), the same columns; zero rows without mundlak
#   vcov         the variance of every estimated coefficient, by key
#   fit          the estimator, the SE type, N, the units, the clusters, the
#                df, the statistic ("t" or "z"), the R-squared measures, the
#                model test, the time step, and the time the time effects are
#                relative to (time_base; NA without them)
#   varcomp      fe and re: sigma_u, sigma_e, rho (fe: corr; re: theta, or
#                its minimum, median and maximum over units, and the raw
#                s_u^2)
#   panel        the Panel Summary
#   tests        F_f (fe, model-based, unweighted), lm (re), mundlak (re with
#                the correction), hausman: each stat, df (df1, df2), p, status
#   notes        codes with their data
# Predictive margins of a factor the model omits (MANUAL_SPEC.md Section
# 10.7): when every level present but the reference is omitted for a reason
# of the model (time_invariant under fixed effects, or collinear), with no
# other reason than absence from the sample, the factor has no effect, and
# its reference level's margin is the average prediction, a quantity the
# model fixes (its computed SE was about 1e-8). That row is omitted too,
# with the levels' reason
panelreg_pm_omitted_factors <- function(tab) {
  if (is.null(tab) || nrow(tab) == 0) return(tab)
  model_reasons <- c("time_invariant", "collinear")
  for (v in unique(tab$variable)) {
    i <- which(tab$variable == v)
    kept <- i[!tab$omitted[i]]
    if (length(kept) != 1 || length(i) < 2) next
    why <- tab$omit_reason[setdiff(i, kept)]
    if (!any(why %in% model_reasons) || !all(why %in% c(model_reasons, "absent"))) next
    for (col in intersect(c("estimate", "se", "t", "z", "df", "p", "lower", "upper"), names(tab))) tab[[col]][kept] <- NA
    tab$omitted[kept] <- TRUE
    tab$omit_reason[kept] <- why[why %in% model_reasons][1]
  }
  tab
}

panelreg_fit <- function(data, dep, unit, time, covs = character(0), factors = character(0),
                         estimator = c("fe", "pooled", "re", "be", "fd"), timeEffects = FALSE, mundlak = FALSE,
                         hausman = FALSE, seType = c("cluster", "model"), weights = NULL, ciWidth = 95,
                         modelTerms = NULL, transforms = NULL, ame = FALSE, mem = FALSE, predMargins = FALSE, cme = NULL,
                         cmeDiff = FALSE, turningPoints = FALSE, termTests = FALSE, varTests = FALSE,
                         depTransform = "none", .unitsCheck = TRUE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  depTransform <- te_dep_transform_arg(depTransform)
  for (a in c("ame", "mem", "predMargins")) {
    v <- get(a)
    if (!is.logical(v) || length(v) != 1 || is.na(v)) rm_reject("bad_argument", argument = a)
  }
  estimators <- c("fe", "pooled", "re", "be", "fd")
  if (missing(estimator)) estimator <- estimators[1]
  if (!is.character(estimator) || length(estimator) != 1 || !(estimator %in% estimators)) rm_reject("bad_argument", argument = "estimator")
  if (missing(seType)) seType <- "cluster"
  if (!is.character(seType) || length(seType) != 1 || !(seType %in% c("cluster", "model"))) rm_reject("bad_argument", argument = "seType")
  if (!is.numeric(ciWidth) || length(ciWidth) != 1 || is.na(ciWidth) || ciWidth <= 0 || ciWidth >= 100) rm_reject("bad_argument", argument = "ciWidth")
  if (!is.data.frame(data)) rm_reject("bad_argument", argument = "data")
  for (a in c("dep", "unit", "time")) {
    v <- get(a)
    if (!is.character(v) || length(v) != 1 || is.na(v)) rm_reject("bad_argument", argument = a)
  }
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  timeEffects <- isTRUE(timeEffects); mundlak <- isTRUE(mundlak); hausman <- isTRUE(hausman)
  weighted <- !is.null(weights)

  # 1. The options
  used <- c(dep, unit, time, covs, factors)
  if (anyDuplicated(used)) rm_reject("variable_repeated", variables = unique(used[duplicated(used)]))
  notes <- list()
  if (weighted && estimator %in% c("re", "be")) rm_reject("weights_estimator_not_allowed", estimator = estimator)
  if (weighted && seType == "model") rm_reject("weights_se_not_allowed", seType = seType)
  if (!(estimator %in% c("fe", "re"))) hausman <- FALSE
  if (estimator != "re") mundlak <- FALSE
  if (weighted && hausman) {
    notes[[length(notes) + 1]] <- rm_note("weights_hausman_not_available")
    hausman <- FALSE
  }
  if (estimator == "be") {
    timeEffects <- FALSE
    if (seType == "cluster") {
      notes[[length(notes) + 1]] <- rm_note("be_model_based")
      seType <- "model"
    }
  }

  # 2. The sample. The time variable joins the listwise deletion as an extra
  # numeric column under a reserved name; the unit as the cluster variable
  absent <- setdiff(c(unit, time), names(data))
  if (length(absent) > 0) rm_reject("variable_not_found", variables = absent)
  tnum <- panelreg_time_numeric(data[[time]])
  if (is.null(tnum)) rm_reject("time_not_numeric", variable = time)
  # an infinite time is treated as missing, as any variable (Section 5.1)
  if (any(is.infinite(tnum))) {
    notes[[length(notes) + 1]] <- rm_note("infinite_as_missing", variable = time, n = sum(is.infinite(tnum)))
    tnum[is.infinite(tnum)] <- NA
  }
  tname <- ".panelreg_time"
  while (tname %in% names(data)) tname <- paste0(tname, "_")
  d2 <- data
  d2[[tname]] <- tnum
  s <- prep_sample(d2, dep, c(covs, tname), factors, unit, TRUE, weights)
  # the same rows prep_sample() keeps, as positions in data, for the messages
  # (an infinite value counts as missing, as in prep_sample())
  present <- function(x) !is.na(x) & !(is.numeric(x) & is.infinite(x))
  keep <- present(s_col(data, dep)) & !is.na(tnum) & present(data[[unit]])
  for (v in c(covs, factors)) keep <- keep & present(data[[v]])
  if (weighted) {
    wraw <- as.numeric(data[[weights]])
    keep <- keep & present(wraw) & wraw > 0
  }
  rows <- which(keep)
  stopifnot(length(rows) == s$n)
  # the sample's data positions are these rows (IMPROVEMENTS_SPEC.md,
  # Section 5.5); both are sorted below
  stopifnot(identical(as.integer(rows), s$rows))
  t_all <- s$xcov[[tname]]
  s$xcov[[tname]] <- NULL
  s$covs <- covs
  nonint <- which(abs(t_all - round(t_all)) > 1e-9)
  if (length(nonint) > 0) rm_reject("time_not_integer", variable = time, n = length(nonint), value = t_all[nonint[1]], row = rows[nonint[1]])
  # each time accepted as whole is that whole number from here on, so that
  # the duplicate check, the time effects and the balance use it (1.5.1,
  # R/tolerance.R; the time keeps its scale of 1)
  t_all <- rm_snap_whole(t_all, scale = 1)

  # Sort by unit and time; the units coded 1..n in that order
  ord <- order(s$g, t_all)
  s$y <- s$y[ord]
  # the outcome's transformation (Sections 3.10, 3.11 and 4): every estimator
  # works on ln(y) or asinh(y); y in its own units is kept for the
  # elasticities
  y_raw <- s$y
  s$y <- te_dep_apply(s$y, depTransform, dep)
  s$xcov <- lapply(s$xcov, function(x) x[ord])
  s$xfac <- lapply(s$xfac, function(x) x[ord])
  if (weighted) s$w <- s$w[ord]
  t <- t_all[ord]
  rows <- rows[ord]
  s$rows <- s$rows[ord]
  ulab <- data[[unit]][rows]
  u <- match(s$g[ord], unique(s$g[ord]))
  s$g <- u
  N <- s$n

  # 3. The panel
  dup <- c(FALSE, u[-1] == u[-N] & t[-1] == t[-N])
  if (any(dup)) {
    first <- which(dup)[1]
    rm_reject("duplicate_unit_time", n_units = length(unique(u[dup])), unit = as.character(ulab[first]), time = t[first])
  }
  if (weighted) {
    # weights within the tolerance of their unit's are equal (1.5.1)
    uw <- panelreg_unit_weights(s$w, u)
    s$w <- uw$w
    varying <- uw$varying
    if (length(varying) > 0) {
      rm_reject("weights_vary_within_unit", n_units = length(varying), unit = as.character(ulab[match(varying[1], u)]))
    }
  }
  n <- max(u)
  if (n < 2) rm_reject("too_few_units", n = n)
  period <- panelreg_period(u, t)
  panel <- panelreg_summary(u, t, period)
  Ti <- panel$Ti
  # The outcome must vary (RELEASE_1_0_PLAN.md, R3, F4), and for the
  # estimators that use the variation within units, vary within some unit
  # (F5). Otherwise the residuals are zero up to rounding, and the
  # residual-based standard errors would turn noise into significant slopes.
  # A panel of units observed once has no within variation at all, which
  # fe_no_df, fd_no_pairs and re_no_within_df explain more precisely
  if (all(s$y == s$y[1])) rm_reject("dep_constant", variable = dep)
  if (estimator %in% c("fe", "fd", "re") && any(Ti > 1) && !panelreg_varies_within(matrix(s$y), u, Ti)) {
    rm_reject("dep_no_within", variable = dep, estimator = estimator)
  }

  # 4. The design: the pooled design's columns (intercept, covariates, factor
  # levels), its factor notes, the time dummies
  pd <- terms_design(s, data, list(), modelTerms, transforms)
  notes <- c(notes, pd$notes)
  X <- pd$X
  terms <- pd$terms
  times <- sort(unique(t))
  TD <- matrix(numeric(0), N, 0)
  time_base <- NA_real_
  if (timeEffects && length(times) > 1) {
    time_base <- times[1]
    TD <- vapply(times[-1], function(v) as.numeric(t == v), numeric(N))
    if (is.null(dim(TD))) TD <- matrix(TD, N)
    colnames(TD) <- paste0("time:", format_time(times[-1]))
  }
  wn <- if (weighted) s$w * N / sum(s$w) else NULL
  drop_reason <- character(0)
  set_dropped <- function(keys, why) {
    keys <- keys[!(keys %in% names(drop_reason))]
    drop_reason[keys] <<- why
  }
  out <- list(estimator = estimator, se_type = seType, weighted = weighted)
  fit <- NULL; V <- NULL; varcomp <- list(); tests <- list()
  # the per-row values of pooled, FE and RE (IMPROVEMENTS_SPEC.md, Section
  # 5.4, D-3), in the sorted order of s$rows; none for BE and FD
  rv <- NULL
  stat_type <- "t"; df_t <- NA_real_; test <- NULL; means_keys <- character(0)
  M <- NULL
  time_keys <- if (is.null(colnames(TD))) character(0) else colnames(TD)
  G <- n

  if (estimator %in% c("pooled", "re", "be")) {
    Xp <- cbind(X, TD)
    Xq <- if (weighted) Xp * sqrt(wn) else Xp
    cc <- collinear_columns(if (estimator == "be") panelreg_unit_means(Xp, u, Ti) else Xq, colnames(Xp))
    if (length(cc$collinear) > 0) {
      notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
      set_dropped(cc$collinear, "collinear")
      Xp <- Xp[, setdiff(colnames(Xp), cc$collinear), drop = FALSE]
    }
  }

  if (estimator == "pooled") {
    if (N - ncol(Xp) < 1) rm_reject("too_few_observations", n = N, k = ncol(Xp))
    f <- panelreg_pooled(s$y, Xp, u, wn)
    V <- if (seType == "model") f$V_model else f$V_cluster
    df_t <- if (seType == "model") f$df_model else G - 1
    sl <- setdiff(names(f$b), "intercept")
    test <- panelreg_ftest(f$b, V, sl, df_t)
    fit <- list(n = N, n_units = n, r2 = f$r2, rss = f$rss)
    b <- f$b
    rv <- panelreg_row_values("pooled", s$y, Xp, b, u, Ti)
  } else if (estimator == "fe") {
    Xv <- cbind(X[, colnames(X) != "intercept", drop = FALSE], TD)
    tv <- panelreg_varies_within(Xv, u, Ti)
    inv <- colnames(Xv)[!tv]
    if (length(inv) > 0) {
      notes[[length(notes) + 1]] <- rm_note("time_invariant_omitted", keys = inv, estimator = "fe")
      set_dropped(inv, "time_invariant")
    }
    Xv <- Xv[, tv, drop = FALSE]
    if (ncol(Xv) > 0) {
      Xd <- panelreg_demean(Xv, u, Ti)
      cc <- collinear_columns(if (weighted) Xd * sqrt(wn) else Xd, colnames(Xv))
      if (length(cc$collinear) > 0) {
        notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
        set_dropped(cc$collinear, "collinear")
        Xv <- Xv[, setdiff(colnames(Xv), cc$collinear), drop = FALSE]
      }
    }
    # no covariate varies within units (time dummies may remain), as for FD
    if (!any(!startsWith(as.character(colnames(Xv)), "time:"))) notes[[length(notes) + 1]] <- rm_note("no_time_varying", estimator = "fe")
    if (panel$singletons > 0) notes[[length(notes) + 1]] <- rm_note("singleton_units", n = panel$singletons)
    if (N - n - ncol(Xv) <= 0) rm_reject("fe_no_df", N = N, n = n, k = ncol(Xv))
    f <- panelreg_within(s$y, Xv, u, Ti, wn)
    V <- if (seType == "model") f$V_model else f$V_cluster
    df_t <- if (seType == "model") f$df_model else G - 1
    test <- if (f$k > 0) panelreg_ftest(f$b, V, colnames(Xv), df_t) else panelreg_ftest_blank(df_t)
    fit <- list(n = N, n_units = n, r2_w = f$r2_w, r2_b = f$r2_b, r2_o = f$r2_o, rss = f$rss)
    varcomp <- list(sigma_u = f$sigma_u, sigma_e = f$sigma_e, rho = f$rho, corr = f$corr)
    if (seType == "model" && !weighted && !is.null(f$F_f)) tests$F_f <- c(f$F_f, list(status = "ok"))
    b <- f$b
    fe_fit <- f
    rv <- panelreg_row_values("fe", s$y, Xv, b, u, Ti)
  } else if (estimator == "fd") {
    pair <- panelreg_fd_rows(u, t, period)
    if (!any(pair)) rm_reject("fd_no_pairs", period = period)
    if (panel$gap_rows > 0 || panel$singletons > 0) {
      notes[[length(notes) + 1]] <- rm_note("fd_rows_without_previous", n = panel$gap_rows, singletons = panel$singletons)
    }
    prev <- which(pair) - 1L
    Xc <- X[, colnames(X) != "intercept", drop = FALSE]
    DX <- Xc[pair, , drop = FALSE] - Xc[prev, , drop = FALSE]
    nz <- if (ncol(DX) > 0) apply(abs(DX), 2, max) > 1e-10 * pmax(1, apply(abs(Xc), 2, max)) else logical(0)
    inv <- colnames(DX)[!nz]
    if (length(inv) > 0) {
      notes[[length(notes) + 1]] <- rm_note("time_invariant_omitted", keys = inv, estimator = "fd")
      set_dropped(inv, "time_invariant")
    }
    DX <- DX[, nz, drop = FALSE]
    tf <- t[pair]
    ftimes <- sort(unique(tf))
    TDf <- matrix(numeric(0), sum(pair), 0)
    time_base <- NA_real_
    if (timeEffects && length(ftimes) > 1) {
      time_base <- ftimes[1]
      TDf <- vapply(ftimes[-1], function(v) as.numeric(tf == v), numeric(sum(pair)))
      if (is.null(dim(TDf))) TDf <- matrix(TDf, sum(pair))
      colnames(TDf) <- paste0("time:", format_time(ftimes[-1]))
    }
    time_keys <- if (is.null(colnames(TDf))) character(0) else colnames(TDf)
    Xf <- cbind(DX, TDf, intercept = 1)
    uf <- u[pair]; uf <- match(uf, unique(uf))
    yf <- s$y[pair] - s$y[prev]
    wf <- if (weighted) s$w[pair] * sum(pair) / sum(s$w[pair]) else NULL
    cc <- collinear_columns(if (weighted) Xf * sqrt(wf) else Xf, colnames(Xf))
    if (length(cc$collinear) > 0) {
      notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
      set_dropped(cc$collinear, "collinear")
      Xf <- Xf[, setdiff(colnames(Xf), cc$collinear), drop = FALSE]
    }
    if (ncol(DX) == 0 || !any(colnames(Xf) %in% colnames(DX))) notes[[length(notes) + 1]] <- rm_note("no_time_varying", estimator = "fd")
    Nf <- sum(pair)
    if (Nf - ncol(Xf) < 1) rm_reject("too_few_observations", n = Nf, k = ncol(Xf))
    G <- max(uf)
    f <- panelreg_pooled(yf, Xf, uf, wf)
    V <- if (seType == "model") f$V_model else f$V_cluster
    df_t <- if (seType == "model") f$df_model else G - 1
    sl <- setdiff(names(f$b), "intercept")
    test <- if (length(sl) > 0) panelreg_ftest(f$b, V, sl, df_t) else panelreg_ftest_blank(df_t)
    fit <- list(n = Nf, n_units = G, r2 = f$r2, rss = f$rss)
    panel$fd_pairs <- Nf
    b <- f$b
  } else if (estimator == "be") {
    K <- ncol(Xp)
    if (n <= K) rm_reject("be_too_few_units", n = n, K = K)
    f <- panelreg_between(s$y, Xp, u, Ti)
    V <- f$V_model
    df_t <- f$df_model
    test <- panelreg_ftest(f$b, V, setdiff(names(f$b), "intercept"), df_t)
    fit <- list(n = N, n_units = n, r2_w = f$r2_w, r2_b = f$r2_b, r2_o = f$r2_o, rmse = f$rmse)
    b <- f$b
  } else if (estimator == "re") {
    Xr <- Xp
    tvr <- panelreg_varies_within(Xr[, colnames(Xr) != "intercept", drop = FALSE], u, Ti)
    tv_keys <- setdiff(colnames(Xr), "intercept")[tvr]
    if (mundlak) {
      if (length(tv_keys) == 0) {
        notes[[length(notes) + 1]] <- rm_note("mundlak_none")
      } else {
        M <- panelreg_unit_means(Xr[, tv_keys, drop = FALSE], u, Ti)[u, , drop = FALSE]
        colnames(M) <- paste0("mean:", tv_keys)
        cm <- collinear_columns(cbind(Xr, M), c(colnames(Xr), colnames(M)))
        means_keys <- setdiff(colnames(M), cm$collinear)
        Xr <- cbind(Xr, M[, means_keys, drop = FALSE])
      }
    }
    comp <- panelreg_sa(s$y, Xr, u, Ti)
    if (comp$df_w <= 0) rm_reject("re_no_within_df", N = N, n = n, k = comp$kw)
    if (n <= comp$Kb) rm_reject("re_too_few_units", n = n, K = comp$Kb)
    if (comp$su2_raw < 0) notes[[length(notes) + 1]] <- rm_note("sigma_u_zero", value = comp$su2_raw)
    f <- panelreg_re(s$y, Xr, u, Ti, comp)
    V <- if (seType == "model") f$V_model else f$V_cluster
    stat_type <- "z"
    sl <- setdiff(names(f$b), c("intercept", means_keys))
    wt <- panelreg_wald(f$b, V, sl)
    test <- list(type = "chi2", stat = wt$stat, df1 = wt$df, df2 = NA_real_, p = wt$p, rank = wt$rank)
    fit <- list(n = N, n_units = n, r2_w = f$r2_w, r2_b = f$r2_b, r2_o = f$r2_o)
    th <- f$theta
    varcomp <- list(sigma_u = f$sigma_u, sigma_e = f$sigma_e, rho = f$rho, su2_raw = f$su2_raw,
                    theta = if (panel$equal_T) th[1] else NA_real_,
                    theta_min = min(th), theta_median = unname(stats::quantile(th, 0.5, type = 2)), theta_max = max(th),
                    theta_constant = panel$equal_T)
    pooled_e <- panelreg_pooled(s$y, Xp, u)$e
    tests$lm <- c(panelreg_lm_test(pooled_e, u, Ti, f$sigma_u), list(status = "ok"))
    if (f$sigma_u > 0 && isTRUE(panelreg_lm_score_sign(pooled_e, u) > 0)) notes[[length(notes) + 1]] <- rm_note("bp_wrong_sign")
    if (mundlak && length(means_keys) > 0) {
      mw <- panelreg_wald(f$b, V, means_keys)
      tests$mundlak <- list(stat = mw$stat, df = mw$df, p = mw$p, se_type = seType, status = "ok")
      if (!is.null(mw$rank)) notes[[length(notes) + 1]] <- rm_note("wald_rank", test = "mundlak", G = G, rank = mw$rank, q = mw$df)
    }
    b <- f$b
    re_fit <- f
    rv <- panelreg_row_values("re", s$y, Xr, b, u, Ti, f$theta)
  }

  # The model test's rank (N2)
  if (!is.null(test$rank)) notes[[length(notes) + 1]] <- rm_note("wald_rank", test = "model", G = G, rank = test$rank, q = test$df1)

  # 6. The Hausman test (fixed against random effects, the same sample).
  # Its fits are auxiliary: when one cannot be made, the test's row is blank
  # with the reason, and the analysis is not rejected (R3, N3 and item 4)
  aux <- function(expr) {
    tryCatch(expr, raidermetrics_reject = function(e) list(failed = TRUE, code = e$code, data = e$data),
             error = function(e) list(failed = TRUE, code = "aux_error", data = list(message = conditionMessage(e))))
  }
  aux_re <- function(Xa) aux({
    ch <- panelreg_sa(s$y, Xa, u, Ti)
    if (ch$df_w <= 0) rm_reject("re_no_within_df", N = N, n = n, k = ch$kw)
    if (n <= ch$Kb) rm_reject("re_too_few_units", n = n, K = ch$Kb)
    panelreg_re(s$y, Xa, u, Ti, ch)
  })
  # step: the fit or computation that failed (D3f-S1-41): "re", the
  # random-effects fit; "fe", the within fit; "test", the statistic
  failed_test <- function(form, a, step = "re") list(form = form, stat = NA_real_, df = NA_integer_, p = NA_real_,
                                                     status = "re_failed", reason = a$code, reason_data = a$data, step = step)
  if (hausman) {
    Xh <- cbind(X, TD)
    cch <- collinear_columns(Xh, colnames(Xh))
    Xh <- Xh[, setdiff(colnames(Xh), cch$collinear), drop = FALSE]
    tvh <- panelreg_varies_within(Xh[, colnames(Xh) != "intercept", drop = FALSE], u, Ti)
    tvk <- setdiff(colnames(Xh), "intercept")[tvh]
    if (length(tvk) == 0) {
      notes[[length(notes) + 1]] <- rm_note("hausman_none")
      tests$hausman <- list(form = if (seType == "model") "classic" else "robust", stat = NA_real_, df = 0L, p = NA_real_, status = "none")
    } else if (seType == "model") {
      feh <- if (estimator == "fe") fe_fit else aux(panelreg_within(s$y, Xh[, tvk, drop = FALSE], u, Ti))
      reh <- if (estimator == "re" && !mundlak) re_fit else aux_re(Xh)
      if (isTRUE(feh$failed)) {
        tests$hausman <- failed_test("classic", feh, "fe")
      } else if (isTRUE(reh$failed)) {
        tests$hausman <- failed_test("classic", reh)
      } else {
        h <- aux(panelreg_hausman(feh, reh))
        tests$hausman <- if (isTRUE(h$failed)) failed_test("classic", h, "test") else c(list(form = "classic"), h)
      }
    } else {
      M <- panelreg_unit_means(Xh[, tvk, drop = FALSE], u, Ti)[u, , drop = FALSE]
      colnames(M) <- paste0("mean:", tvk)
      cm <- collinear_columns(cbind(Xh, M), c(colnames(Xh), colnames(M)))
      mk <- setdiff(colnames(M), cm$collinear)
      Xc <- cbind(Xh, M[, mk, drop = FALSE])
      cre <- aux_re(Xc)
      if (isTRUE(cre$failed)) {
        tests$hausman <- failed_test("robust", cre)
      } else {
        hw <- panelreg_wald(cre$b, cre$V_cluster, mk)
        tests$hausman <- list(form = "robust", stat = hw$stat, df = hw$df, p = hw$p, status = "ok")
        if (!is.null(hw$rank)) notes[[length(notes) + 1]] <- rm_note("wald_rank", test = "hausman", G = G, rank = hw$rank, q = hw$df)
      }
    }
  }

  # An exact fit (RELEASE_1_0_PLAN.md, R3, N1): the estimator's residuals are
  # zero up to rounding on its own transformed outcome. The estimates are
  # kept; the SEs, the model test and the specification tests are blank,
  # with a Notice
  if (isTRUE(f$exact)) {
    V[] <- NA_real_
    test$stat <- NA_real_
    test$p <- NA_real_
    for (nm in names(tests)) {
      tests[[nm]]$stat <- NA_real_
      tests[[nm]]$p <- NA_real_
    }
    notes[[length(notes) + 1]] <- rm_note("exact_fit")
  }

  # 7. The clusters
  if (seType == "cluster" && G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)

  # The tables
  level <- ciWidth / 100
  crit <- if (stat_type == "z") stats::qnorm(1 - (1 - level) / 2) else stats::qt(1 - (1 - level) / 2, df_t)
  se <- sqrt(diag(V))
  table_for <- function(keys, labels, extra) {
    est <- match(keys, names(b))
    reason <- ifelse(keys %in% names(drop_reason), drop_reason[keys], NA_character_)
    st <- b[est] / se[est]
    p <- if (stat_type == "z") 2 * stats::pnorm(-abs(st)) else 2 * stats::pt(-abs(st), df_t)
    data.frame(key = keys, label = labels, extra, estimate = unname(b[est]), se = unname(se[est]), stat = unname(st),
               df = ifelse(is.na(est) | stat_type == "z", NA_real_, df_t), p = unname(p),
               lower = unname(b[est] - crit * se[est]), upper = unname(b[est] + crit * se[est]),
               omitted = is.na(est), omit_reason = unname(reason), stringsAsFactors = FALSE)
  }
  terms$omit_reason[is.na(terms$omit_reason) & terms$key %in% names(drop_reason)] <- drop_reason[terms$key[is.na(terms$omit_reason) & terms$key %in% names(drop_reason)]]
  coefs <- table_for(terms$key, terms$label, terms[, c("type", "variable", "level")])
  coefs$omit_reason <- terms$omit_reason

  # Marginal effects, margins, conditional effects, turning points and the
  # tests of model terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9, and 4,
  # the panel rows; OD-7 as settled after X1), each only when asked for: the
  # linear prediction on the pooled raw rows (the products built from them,
  # Section 4.1) with the estimator's coefficients, the time dummies and
  # Mundlak's unit means held at their observed values. Fixed effects: the
  # predictive margins for the average unit (its intercept, the average of
  # the unit intercepts); a covariate absorbed as time-invariant has no effect
  # of its own (effect_not_identified). First differences: averaged over
  # every row that enters a difference (X1-I), no predictive margins
  # (panel_no_levels). Tests: F on (q, df), chi2 for random effects
  extra <- list()
  if (ame || mem || predMargins || !is.null(cme) || turningPoints || termTests || varTests || depTransform != "none") {
    rows_e <- if (estimator == "fd") sort(unique(c(which(pair), prev))) else seq_len(N)
    keys_e <- names(b)
    Xe <- matrix(0, length(rows_e), length(keys_e), dimnames = list(NULL, keys_e))
    for (k in keys_e) {
      Xe[, k] <- if (k %in% colnames(X)) X[rows_e, k] else if (k %in% colnames(TD)) TD[rows_e, k] else
        if (!is.null(M) && k %in% colnames(M)) M[rows_e, k] else if (k == "intercept") 1 else 0
    }
    se_e <- prep_subset(s, seq_len(N) %in% rows_e)
    w_e <- if (weighted) wn[rows_e] else rep(1, length(rows_e))
    absorbed <- s$covs[vapply(s$covs, function(v) {
      k <- terms_cov_key(v, pd$record$transforms[[v]])
      identical(unname(drop_reason[k]), "time_invariant")
    }, TRUE)]
    zstat <- stat_type == "z"
    pm_on <- predMargins && estimator != "fd"
    if (predMargins && estimator == "fd") notes[[length(notes) + 1]] <- rm_note("panel_no_levels")
    eff <- te_single_effects(pd, terms, s, se_e, data, list(), keys_e, Xe, b, V, w_e, ols_te_model(b), crit,
                             list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests,
                                  varTests = varTests),
                             test_type = if (zstat) "wald" else "F", df = if (zstat) NULL else df_t, df_r = df_t,
                             delta = if (zstat) binreg_delta_table else function(est, J, V, cr) ols_delta_table(est, J, V, cr, df_t),
                             pm = pm_on, absorbed = absorbed)
    fill <- if (zstat) binreg_fill_rows else ols_fill_rows
    if (ame) {
      extra$ame <- te_mark_blank(fill(eff$slope_rows, eff$ame_t$table), eff$ame$blank)
      extra$ame_vcov <- eff$ame_t$vcov
    }
    if (mem) {
      extra$mem <- te_mark_blank(fill(eff$slope_rows, eff$mem_t$table), eff$mem$blank)
      extra$mem_vcov <- eff$mem_t$vcov
      extra$mem_at <- eff$mem_at
    }
    if (pm_on) {
      extra$pred_margins <- panelreg_pm_omitted_factors(te_mark_blank(fill(eff$pm_rows, eff$pm_t$table), eff$pm$blank))
      extra$pm_vcov <- eff$pm_t$vcov
    }
    ex <- eff$extra
    if (isTRUE(f$exact)) {
      for (nm in c("term_tests", "var_tests")) {
        if (!is.null(ex[[nm]])) {
          ex[[nm]]$stat <- NA_real_
          ex[[nm]]$p <- NA_real_
          ex[[nm]]$omit_reason <- "exact_fit"
        }
      }
      eff$notes <- Filter(function(nt) nt$code != "wald_rank", eff$notes)
    }
    extra <- c(extra, ex)
    shown <- c(if (ame) "ame", if (mem) "mem", if (pm_on) "pred_margins")
    notes <- c(notes, Filter(function(nt) !(nt$code == "effect_not_identified" && nt$data$block %in%
                                            setdiff(c("ame", "mem", "pred_margins"), shown)), eff$notes))
    # a log or IHS outcome: percentage effects or elasticities and the units
    # check, on the same rows as the other effects (Section 4's panel rows;
    # R/terms_outcome.R)
    if (depTransform != "none") {
      refit <- if (depTransform == "ihs" && .unitsCheck) te_units_refit(data, dep, function(d2) {
        panelreg_fit(d2, dep, unit, time, covs, factors, estimator = estimator, timeEffects = timeEffects, mundlak = mundlak,
                     hausman = FALSE, seType = seType, weights = weights, ciWidth = ciWidth, modelTerms = modelTerms,
                     transforms = transforms, depTransform = "ihs", .unitsCheck = FALSE)
      })
      oc <- te_outcome_tables(eff, ols_te_model(b), pd$record, depTransform, y_raw[rows_e], b, V, crit,
                              if (zstat) NULL else df_t, refit)
      extra <- c(extra, oc$extra)
      notes <- c(notes, oc$notes)
    }
  }
  time_effects <- table_for(time_keys, sub("^time:", "", time_keys), data.frame(type = rep("time", length(time_keys)))[, 1, drop = FALSE])
  mk_all <- if (mundlak) grep("^mean:", c(means_keys, names(b)), value = TRUE) else character(0)
  mk_all <- unique(mk_all)
  base_of <- sub("^mean:", "", mk_all)
  mean_labels <- if (length(mk_all) > 0) paste("Mean of", coefs$label[match(base_of, coefs$key)]) else character(0)
  means <- table_for(mk_all, mean_labels,
                     data.frame(type = rep("mean", length(mk_all)))[, 1, drop = FALSE])
  names(time_effects)[names(time_effects) == "extra"] <- "type"
  names(means)[names(means) == "extra"] <- "type"

  out$fit <- c(list(estimator = estimator, se_type = seType, weighted = weighted, stat_type = stat_type,
                    df = if (stat_type == "z") NA_real_ else df_t, n_clusters = if (seType == "cluster") G else NA_real_,
                    ci_width = ciWidth, crit = crit, reference_levels = pd$reference_levels,
                    test_type = test$type, test_stat = test$stat, test_df1 = test$df1, test_df2 = test$df2, test_p = test$p,
                    n_negative_weights = s$n_negative_weights, n_zero_weights = s$n_zero_weights, period = period, time_base = time_base), fit)
  structure(c(list(coefs = coefs, time_effects = time_effects, means = means, vcov = V), out[c("fit")],
              list(varcomp = varcomp, panel = panel, tests = tests, notes = notes), extra,
              list(positions = s$rows), rv),
            class = "raidermetrics_panelreg")
}

# A column of data as it is (for the row bookkeeping)
s_col <- function(data, v) data[[v]]

# Time values as labels: whole numbers without decimals
format_time <- function(v) format(v, scientific = FALSE, trim = TRUE, drop0trailing = TRUE)

# The F test of a set of coefficients with the given denominator df
panelreg_ftest <- function(b, V, which, df2) {
  w <- panelreg_wald(b, V, which)
  if (w$df == 0) return(panelreg_ftest_blank(df2))
  if (!is.null(w$rank)) return(list(type = "F", stat = NA_real_, df1 = w$df, df2 = df2, p = NA_real_, rank = w$rank))
  Fv <- w$stat / w$df
  list(type = "F", stat = Fv, df1 = w$df, df2 = df2, p = stats::pf(Fv, w$df, df2, lower.tail = FALSE))
}
panelreg_ftest_blank <- function(df2) list(type = "F", stat = NA_real_, df1 = 0L, df2 = df2, p = NA_real_)
