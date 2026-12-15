# limreg_fit.R
#
# The plain censored and truncated normal regression estimator
# (TOBIT_SPEC.md, Sections 1 and 3), shared by the analyses tobitreg,
# truncatedreg and (from I4) intreg: y* = x'b + e, e normal with
# mean 0 and standard deviation sigma, observed censored at the limits
# (Tobit), only between them (truncated regression), or within each row's
# bounds (interval regression), by maximum
# likelihood in (b, ln sigma) on Section 1's general rows, with model-based
# (the joint observed information), robust and clustered standard errors,
# probability weights, the scale, the marginal effects of every statistic,
# the censoring or outcome summary, the fit statistics and the model test,
# matching Stata's tobit and truncreg (polished to the maximum) and the
# analytic margins. Base R only: no jmvcore (CLAUDE.md, hard rule 6), no
# survreg(), no formulas, no numerical derivatives.
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome, numeric
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors unordered)
#   model       "tobit", "truncated" or "interval" (interval regression,
#               TOBIT_SPEC.md, Section 3, "Interval Regression (I1)")
#   lower, upper  the limits, a number each or NULL for none (at least one):
#               the censoring limits for Tobit, the truncation limits for
#               truncated regression; for interval regression the limits of
#               the marginal effects on ystar, e and pr only (either or both
#               may be NULL; I1-D1)
#   lowerBound, upperBound  interval regression: the bound variables, a
#               missing bound meaning no bound on that side
#   bracketCode, cutPoints, bracketLowOpen, bracketHighOpen  interval
#               regression in bracket mode (I1-D13), instead of the bound
#               variables: the code variable, the cut points (numbers, or one
#               string of numbers separated by commas) and whether the
#               lowest and the highest bracket are open
#   seType      "oim" (the default), "robust" or "cluster"
#   cluster     the cluster variable, used only when seType is "cluster"
#   weights     an optional probability-weight variable, allowed only with
#               seType "robust" or "cluster"
#   ciWidth     confidence level in percent
#   maxIter     the iteration limit of each Newton stage: NULL (the default)
#               for 300 with Tobit and 2,000 with truncated regression, whose
#               maxima near the boundary sigma -> infinity can need more than
#               1,000 steps (TOBIT_SPEC.md, Section 6, "T5 result"); 2,000
#               for interval regression (ID7)
#   marginStats the statistics whose marginal effects are computed: NULL (the
#               default) for all of the model's (Tobit and interval xb,
#               ystar, e, pr; truncated xb, e, pr), character(0) for none.
#               Interval regression computes ystar, e and pr only with a
#               valid limit: with none, or in the wrong order, they are left
#               out, with a me_limits_none or me_limits_order note when they
#               were asked for by name
#
# The argument names follow the other estimators (seType, ciWidth, maxIter).
# Both the AMEs and the MEMs are returned, so the analyses' meType chooses
# among them in the jamovi layer; the analyses ask only for the ticked
# statistics.
#
# The steps, in order (TOBIT_SPEC.md, Section 3, "The order of the checks"):
#   1. the options: limits_none, limits_order, weights_se_not_allowed;
#   2. the sample: listwise deletion and the weight steps (prep_sample());
#   3. the outcome: dep_beyond_limit (Tobit) or dep_beyond_truncation;
#   4. Tobit: no_uncensored; factor levels whose rows are all at one limit,
#      dropped with their rows until none is left (level_at_limit); then the
#      design and its collinear terms; then the existence program
#      (separation_split, separation_combination, perfect_fit) unless the
#      rank shortcut applies. Truncated: the design and its collinear terms,
#      then the exact existence check (truncated_no_maximum;
#      limreg_truncated_exists());
#   5. the fit (truncated regression by Newton in the natural parameters,
#      then in (b, ln sigma); limreg_newton_truncated()): information_singular
#      when the maximum exists but the fit stops, stationary, at an
#      information matrix that cannot be factored; for truncated regression,
#      maximum_near_boundary when the fit stops short with sigma above 10
#      times the outcome's SD; otherwise not_converged. Truncated, only when
#      the exact check could not be computed: the after-fit rule on sigma as
#      a backstop (truncated_no_maximum);
#   6. truncated: heavy_truncation;
#   7. Tobit: no_censored.
# Interval regression (TOBIT_SPEC.md, Section 3, "The order of the checks"):
#   1. the options: weights_se_not_allowed; in bracket mode the cut points
#      (cuts_not_numeric, cuts_too_few, cuts_not_increasing) and
#      brackets_mismatch, with bracket_text_order for a text code;
#   2. the sample: listwise deletion, a row dropped when both bounds (or its
#      bracket code) are missing; the weight steps;
#   3. the bounds: bounds_not_numeric (before deletion), bounds_order;
#   4. factor levels whose rows are all open on one side, dropped with their
#      rows until none is left (level_open); the design and its collinear
#      terms; the existence program (separation_split,
#      separation_combination, perfect_fit, interval_fit) unless the rank
#      shortcut applies; with half-lines only, the boundary test
#      (scale_not_identified; limreg_interval_boundary());
#   5. the fit (limreg_newton_interval()): information_singular, then for
#      half-line data maximum_near_boundary (sigma above 10 s_c, I1-D8), then
#      not_converged;
#   6. all_exact; me_limits_none, me_limits_order.
# n counts rows, not the sum of weights.
#
# Returns a list of class "raidermetrics_limreg":
#   coefs     one row per term: key, label, type, variable, level, estimate,
#             se, z, p, lower, upper, omitted, omit_reason ("collinear",
#             "reference", "absent", or "at_limit" for a level dropped by
#             level_at_limit)
#   scale     the rows lnsigma and sigma: estimate, se, lower, upper (sigma's
#             SE by the delta method, its interval exp() of ln sigma's)
#   margins   by statistic, those of marginStats in the model's order:
#             ame and mem (the coefficient-table rows without the intercept,
#             with estimate, se, z, p, lower, upper, omitted, omit_reason),
#             average (the average prediction), ame_vcov, mem_vcov
#   mem_at    the weighted means of the identified columns
#   summary   Tobit: the censoring summary (one row per limit set and one
#             between: group, n, percent, w_percent); truncated: the outcome
#             summary (n, mean, sd, min, max, and with weights w_mean, w_sd);
#             interval: the Bound Summary (group exact, interval, no_lower,
#             no_upper: n, percent, w_percent)
#   brackets  interval regression in bracket mode: one row per bracket
#             (bracket, code, label, lower, upper, n, percent, w_percent);
#             NULL otherwise
#   fit       n, n_dropped, n_negative_weights, n_zero_weights, n_at_limit, k,
#             n_params (k + 1), model, se_type, lower, upper, ll, ll0 (the
#             intercept-only model, sigma estimated again; NA when it has no
#             maximum or its fit did not converge), ll0_exists, ll0_converged
#             (NA when ll0_exists is FALSE), chi2, chi2_df, chi2_p, chi2_type
#             (LR under oim, Wald otherwise), aic, bic (NA with weights), sigma,
#             mean_pr (the average probability within the limits),
#             n_clusters, sum_w, weighted, ci_width, z_crit,
#             reference_levels, iterations, criterion, status, min_eigen,
#             existence (the check made and its result); interval: boundary
#             (the boundary test's D, D_rel and s_c, NULL unless the data are
#             half-lines only), mode ("bounds" or "brackets"), bounds (the
#             variables' names)
#   vcov      the variance of c(b, ln sigma), labeled by key and "lnsigma"
#   fitted    the latent means x'b over the estimation sample
#   notes     list of list(code, data)
# Data problems that prevent estimation signal a "raidermetrics_reject"
# condition with a code (conditions.R).

limreg_fit <- function(data, dep, covs = character(0), factors = character(0), model = c("tobit", "truncated", "interval"),
                       lower = NULL, upper = NULL, seType = c("oim", "robust", "cluster"), cluster = NULL,
                       weights = NULL, ciWidth = 95, maxIter = NULL, marginStats = NULL,
                       lowerBound = NULL, upperBound = NULL, bracketCode = NULL, cutPoints = NULL,
                       bracketLowOpen = FALSE, bracketHighOpen = TRUE, modelTerms = NULL, transforms = NULL, cme = NULL,
                       cmeDiff = FALSE, turningPoints = FALSE, termTests = FALSE, varTests = FALSE, predMargins = FALSE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  if (!is.logical(predMargins) || length(predMargins) != 1 || is.na(predMargins)) rm_reject("bad_argument", argument = "predMargins")
  models <- c("tobit", "truncated", "interval")
  se_types <- c("oim", "robust", "cluster")
  if (missing(model)) model <- models[1]
  if (missing(seType)) seType <- se_types[1]
  if (!is.character(model) || length(model) != 1 || !(model %in% models)) rm_reject("bad_argument", argument = "model")
  if (!is.character(seType) || length(seType) != 1 || !(seType %in% se_types)) rm_reject("bad_argument", argument = "seType")
  if (!is.numeric(ciWidth) || length(ciWidth) != 1 || is.na(ciWidth) || ciWidth <= 0 || ciWidth >= 100) {
    rm_reject("bad_argument", argument = "ciWidth")
  }
  if (is.null(maxIter)) maxIter <- if (model %in% c("truncated", "interval")) 2000 else 300
  if (!is.numeric(maxIter) || length(maxIter) != 1 || is.na(maxIter) || maxIter < 0 || maxIter != round(maxIter)) {
    rm_reject("bad_argument", argument = "maxIter")
  }
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  all_stats <- if (model == "truncated") c("xb", "e", "pr") else c("xb", "ystar", "e", "pr")
  stats_named <- !is.null(marginStats)
  if (is.null(marginStats)) marginStats <- all_stats
  if (!is.character(marginStats) || anyNA(marginStats) || !all(marginStats %in% all_stats)) {
    rm_reject("bad_argument", argument = "marginStats")
  }
  interval <- model == "interval"
  pre_notes <- list()
  if (interval) {
    lim <- limreg_interval_limits(lower, upper)
    if (!lim$ok && stats_named && any(marginStats %in% c("ystar", "e", "pr"))) {
      pre_notes[[1]] <- if (lim$none) rm_note("me_limits_none") else rm_note("me_limits_order", lower = lower, upper = upper)
    }
    if (!lim$ok) marginStats <- intersect(marginStats, "xb")
    # limits in the wrong order are not used at all (the notes carry them)
    lim <- if (lim$ok) lim$lim else c(lower = -Inf, upper = Inf)
  } else {
    lim <- limreg_limits(lower, upper)
  }
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  if (weighted && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)

  # The sample and the outcome; for interval regression the outcome is each
  # row's number, missing where both bounds (or the bracket code) are, so
  # that prep_sample()'s listwise deletion and prep_subset() carry the
  # bounds with the rows
  if (interval) {
    ib <- limreg_interval_bounds(data, lowerBound, upperBound, bracketCode, cutPoints, bracketLowOpen, bracketHighOpen)
    pre_notes <- c(pre_notes, ib$notes)
    dep <- ib$row_var
    # numeric even with no rows, so that 0 rows give no_rows (R3, F9)
    rn <- as.numeric(seq_len(nrow(data)))
    rn[ib$missing] <- NA_real_
    data[[dep]] <- rn
    s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights)
    limreg_bounds_order(ib$lo[s$y], ib$hi[s$y], s$y, ib$names[1], ib$names[2])
    # Every row open on the same side: the intercept would go to infinity
    # (R3, F12)
    if (all(!is.finite(ib$lo[s$y]))) rm_reject("bounds_one_side", side = "below")
    if (all(!is.finite(ib$hi[s$y]))) rm_reject("bounds_one_side", side = "above")
    s$notes <- c(pre_notes, s$notes)
  } else {
    s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights)
    s$y <- limreg_limit_y(s$y, lim)
    limreg_outcome(s$y, dep, model, lim)
    # A constant outcome has no truncated-normal fit (R3, F10)
    if (model == "truncated" && all(s$y == s$y[1])) rm_reject("dep_constant", variable = dep)
  }
  # The outcome as notes and rejections name it: interval regression has two
  # bound variables (or a code), so its notes carry none
  dep_name <- if (interval) NA_character_ else dep

  # Tobit: no row between the limits; factor levels all at one limit.
  # Interval: factor levels whose rows are all open on one side (no step 0:
  # data with half-lines only can have a maximum; ID5)
  at_limit <- list()
  n_at_limit <- 0L
  if (model == "tobit") {
    limreg_no_uncensored(limreg_rows(s$y, model, lim, rep(1, s$n)), dep)
    al <- limreg_levels_at_limit(s, lim)
    s <- al$s
    at_limit <- al$at_limit
    n_at_limit <- al$n_at_limit
  } else if (interval) {
    al <- limreg_levels_open(s, ib$lo, ib$hi)
    s <- al$s
    at_limit <- al$at_limit
    n_at_limit <- al$n_open
    # the outcome is each row's number, so it equals the sample's data
    # positions (IMPROVEMENTS_SPEC.md, Section 5.5)
    stopifnot(identical(s$y, as.numeric(s$rows)))
  }
  prep <- terms_design(s, data, at_limit, modelTerms, transforms)
  y <- prep$y
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  terms$omit_reason[terms$omit_reason %in% "perfect"] <- if (interval) "open" else "at_limit"
  notes <- prep$notes
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

  cc <- collinear_columns(X * sqrt(w), prep$col_keys)
  k <- cc$k
  if (length(cc$collinear) > 0) {
    terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
    notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
  }
  if (n - k < 1) rm_reject("too_few_observations", n = n, k = k)

  G <- NA_integer_
  if (clustered) {
    G <- length(unique(prep$g))
    if (G < 2) rm_reject("too_few_clusters", G = G)
    if (G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)
  }

  # Identified columns in their original order, the intercept first
  idx <- sort(cc$idx)
  id_keys <- prep$col_keys[idx]
  X1 <- X[, idx, drop = FALSE]
  rows <- if (interval) limreg_rows(NULL, model, lim, w, lo = ib$lo[y], hi = ib$hi[y]) else limreg_rows(y, model, lim, w)

  # Existence before the fit
  boundary <- NULL
  if (model == "tobit") {
    existence <- limreg_existence(X1, rows, terms)
  } else if (interval) {
    existence <- limreg_existence(X1, rows, terms)
    boundary <- limreg_interval_boundary(X1, rows)
    if (!is.null(boundary) && !(boundary$D_rel > 1e-10)) rm_reject("scale_not_identified", diagnostics = c(existence, list(boundary = boundary)))
  } else {
    # An exact fit, before the fit (RELEASE_1_0_PLAN.md, R3, item 4): the
    # outcome an exact linear function of the predictors (the residual sum of
    # squares at most 1e-24 of the total), rejected with Tobit's perfect_fit.
    # The fit itself would stop short as sigma tends to 0 (not_converged)
    qx <- qr(X1 * sqrt(w), tol = 1e-7, LAPACK = FALSE)
    ybar <- sum(w * y) / sum(w)
    if (sum(qr.resid(qx, y * sqrt(w))^2) <= 1e-24 * sum(w * (y - ybar)^2)) {
      rm_reject("perfect_fit", diagnostics = list(check = "exact_fit"))
    }
    existence <- limreg_truncated_exists(X1, y, w, lim)
    if (isFALSE(existence$exists)) rm_reject("truncated_no_maximum", variable = dep_name, diagnostics = existence)
  }

  # The fit; for truncated regression whose exact check failed, the
  # after-fit rule as a backstop
  th_keys <- c(id_keys, "lnsigma")
  start <- limreg_start(X1, rows, th_keys)
  nr <- switch(model,
    tobit = limreg_newton(start, X1, rows, maxIter),
    truncated = limreg_newton_truncated(start, X1, rows, maxIter),
    interval = limreg_newton_interval(start, X1, rows, maxIter, boundary))
  if (model == "truncated" && is.na(existence$exists)) {
    existence$backstop <- limreg_truncated_after_fit(nr, y, w)
    if (!existence$backstop$exists) rm_reject("truncated_no_maximum", variable = dep_name, diagnostics = existence)
  }
  eq <- binreg_equilibrate(nr$H)
  min_eigen <- if (eq$ok) min(eigen(nr$H * outer(eq$s, eq$s), symmetric = TRUE, only.values = TRUE)$values) else NA_real_
  # A fit that stopped, stationary, where the information (equilibrated, so
  # unit diagonal) cannot be factored or has an eigenvalue below 1e-8: the
  # maximum exists, but it has no standard errors (TOBIT_SPEC.md, Section 6,
  # "T5 result": a factor level with one row, or a maximum near sigma ->
  # infinity)
  failed <- nr$status != "converged" || !eq$ok || !(min_eigen > 0)
  if (failed && (!eq$ok || !(min_eigen > 1e-8))) {
    stat <- limreg_stationarity(nr)
    if (stat <= 1e-5) rm_reject("information_singular", variable = dep_name, iterations = nr$iterations, stationarity = stat)
  }
  # Interval regression with half-lines only, whose maximum exists (D > 0)
  # but lies near sigma -> infinity, where the fit can stop short of it
  # (I1-D8): sigma above 10 times s_c, the weighted SD of the finite bounds
  if (failed && interval && !is.null(boundary)) {
    ratio <- exp(nr$theta[[k + 1]]) / boundary$s_c
    if (is.finite(ratio) && ratio > 10) rm_reject("maximum_near_boundary", variable = dep_name, iterations = nr$iterations, ratio = ratio,
                                                  status = nr$status, scale = "bounds")
  }
  # Truncated regression whose maximum exists but lies near sigma ->
  # infinity, where Newton can stop short of it (TOBIT_SPEC.md, Section 6,
  # "T5 result"): the fit stopped with sigma above 10 times the outcome's SD
  if (failed && model == "truncated" && isTRUE(existence$exists)) {
    ratio <- exp(nr$theta[[k + 1]]) / sqrt(sum(w * (y - sum(w * y) / sum(w))^2) / sum(w))
    if (ratio > 10) rm_reject("maximum_near_boundary", variable = dep_name, iterations = nr$iterations, ratio = ratio,
                              status = nr$status)
  }
  if (failed) rm_reject("not_converged", iterations = nr$iterations, status = if (nr$status == "converged") "singular" else nr$status)

  # The variance of theta = c(b, ln sigma)
  theta <- setNames(nr$theta, th_keys)
  Hinv <- nr$Hinv
  S <- nr$state$S
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(th_keys, th_keys)
  b <- theta[id_keys]
  Vb <- V[id_keys, id_keys, drop = FALSE]

  # Coefficients, with z inference
  z_crit <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)
  se <- sqrt(diag(Vb))
  zstat <- b / se
  terms$omitted <- !is.na(terms$omit_reason)
  est <- match(terms$key, id_keys)
  est[terms$omitted] <- NA
  coefs <- data.frame(
    key = terms$key, label = terms$label, type = terms$type,
    variable = terms$variable, level = terms$level,
    estimate = unname(b[est]), se = unname(se[est]), z = unname(zstat[est]),
    p = unname(2 * stats::pnorm(-abs(zstat[est]))),
    lower = unname(b[est] - z_crit * se[est]), upper = unname(b[est] + z_crit * se[est]),
    omitted = terms$omitted, omit_reason = terms$omit_reason,
    stringsAsFactors = FALSE
  )

  # The scale: ln sigma and sigma, no z or p (TD10)
  ls <- theta[["lnsigma"]]
  sls <- sqrt(V["lnsigma", "lnsigma"])
  sigma <- exp(ls)
  scale <- data.frame(key = c("lnsigma", "sigma"), estimate = c(ls, sigma), se = c(sls, sigma * sls),
                      lower = c(ls - z_crit * sls, exp(ls - z_crit * sls)),
                      upper = c(ls + z_crit * sls, exp(ls + z_crit * sls)), stringsAsFactors = FALSE)

  # The marginal effects of the statistics asked for, through the record
  # (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9; R/terms_effects.R), each
  # statistic a scale; the predictive margins by factor level with
  # predMargins; the tests of model terms LR under oim without weights (the
  # restricted fit, failing locally: standing rule 9), Wald otherwise. With
  # no statistic asked for, the shared items are those of xb, and the
  # margins list stays empty
  stats <- all_stats[all_stats %in% marginStats]
  lr_refit <- function(idx) {
    X_r <- X1[, -idx, drop = FALSE]
    st_r <- theta[-idx]
    r <- tryCatch(switch(model,
      tobit = limreg_newton(st_r, X_r, rows, maxIter),
      truncated = limreg_newton_truncated(st_r, X_r, rows, maxIter),
      interval = limreg_newton_interval(st_r, X_r, rows, maxIter, boundary)), raidermetrics_reject = function(e) NULL)
    if (is.null(r) || r$status != "converged") NULL else r$ll
  }
  W <- sum(w)
  eff <- te_single_effects(prep, terms, s, s, data, at_limit, id_keys, X1, theta, V, w,
                           limreg_te_model(theta, k, if (length(stats)) stats else "xb", lim), z_crit,
                           list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests,
                                varTests = varTests),
                           test_type = if (seType == "oim" && !weighted) "lr" else "wald", lr_refit = lr_refit, ll = nr$ll,
                           pm = predMargins)
  reason_limit <- if (interval) "open" else "at_limit"
  eff$slope_rows$omit_reason[eff$slope_rows$omit_reason %in% "perfect"] <- reason_limit
  eff$pm_rows$omit_reason[eff$pm_rows$omit_reason %in% "perfect"] <- reason_limit
  notes <- c(notes, eff$notes)
  margins <- limreg_terms_margins(eff, stats, X1, theta, V, w, lim, z_crit, predMargins)
  mem_at <- eff$mem_at
  mean_pr <- limreg_average(X1, theta, w, "pr", lim)$est[[1]]

  # Truncated: the share of the population within the limits
  if (model == "truncated" && mean_pr < 0.1) notes[[length(notes) + 1]] <- rm_note("heavy_truncation", percent = 100 * mean_pr)

  # Fit statistics: the intercept-only model (sigma estimated again; for
  # truncated regression only when its maximum exists), the model test, AIC
  # and BIC with sigma counted
  ll <- nr$ll
  ll0 <- NA_real_
  X0 <- X1[, 1, drop = FALSE]
  b0 <- NULL
  ll0_exists <- switch(model,
    tobit = TRUE,
    truncated = isTRUE(limreg_truncated_exists(X0, y, w, lim)$exists),
    # interval: the intercept-only model can lack a maximum when the full
    # model has one (one value within every row's bounds, or half-lines
    # whose bounds carry no information on the scale)
    interval = {
      e0 <- tryCatch(limreg_existence(X0, rows, terms), raidermetrics_reject = function(e) NULL)
      b0 <- if (is.null(e0)) NULL else limreg_interval_boundary(X0, rows)
      !is.null(e0) && (is.null(b0) || b0$D_rel > 1e-10)
    })
  ll0_converged <- NA
  if (ll0_exists) {
    start0 <- limreg_start(X0, rows, c("intercept", "lnsigma"))
    n0 <- switch(model,
      tobit = limreg_newton(start0, X0, rows, maxIter),
      truncated = limreg_newton_truncated(start0, X0, rows, maxIter),
      interval = limreg_newton_interval(start0, X0, rows, maxIter, b0))
    ll0_converged <- n0$status == "converged"
    # A maximum very near the boundary sigma -> infinity can be beyond the
    # convergence rule in double precision (T3's verification, after the
    # owner's approval): the LR test is then blank, as without a maximum
    if (ll0_converged) ll0 <- n0$ll
    else if (seType == "oim" && k > 1) notes[[length(notes) + 1]] <- rm_note("ll0_not_converged", status = n0$status)
  } else if (seType == "oim" && k > 1) {
    notes[[length(notes) + 1]] <- rm_note("ll0_no_maximum")
  }
  mt <- binreg_model_test(seType, b, Vb, ll, ll0)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note
  n_params <- k + 1L

  # Tobit: no row at a limit
  if (model == "tobit" && all(rows$l == rows$u)) notes[[length(notes) + 1]] <- rm_note("no_censored", variable = dep)
  # Interval: every row exact (the coefficients equal OLS; I1-D7)
  if (interval && all(rows$l == rows$u)) notes[[length(notes) + 1]] <- rm_note("all_exact")

  # Interval regression in bracket mode: the brackets' counts over the rows
  # used
  brackets <- NULL
  if (interval && !is.null(ib$brackets)) {
    br <- ib$bracket[y]
    brackets <- ib$brackets
    brackets$n <- vapply(brackets$bracket, function(j) sum(br == j), 0L)
    brackets$percent <- 100 * brackets$n / n
    brackets$w_percent <- if (weighted) vapply(brackets$bracket, function(j) 100 * sum(w[br == j]) / sum(w), 0) else NA_real_
  }

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_at_limit = n_at_limit, k = k, n_params = n_params,
    model = model, se_type = seType, lower = lim[["lower"]], upper = lim[["upper"]],
    ll = ll, ll0 = ll0, ll0_exists = ll0_exists, ll0_converged = ll0_converged,
    chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    aic = if (weighted) NA_real_ else -2 * ll + 2 * n_params,
    bic = if (weighted) NA_real_ else -2 * ll + n_params * log(n),
    sigma = sigma, mean_pr = mean_pr,
    n_clusters = G, sum_w = sum_w, weighted = weighted, ci_width = ciWidth, z_crit = z_crit,
    reference_levels = prep$reference_levels,
    iterations = nr$iterations, criterion = nr$criterion, status = nr$status, min_eigen = min_eigen,
    existence = existence
  )
  if (interval) {
    fit$boundary <- if (is.null(boundary)) NULL else boundary[c("D", "D_rel", "s_c")]
    fit$mode <- if (is.null(ib$brackets)) "bounds" else "brackets"
    fit$bounds <- ib$names
    fit$natural <- nr$natural
  }

  structure(
    c(list(
      coefs = coefs, scale = scale, margins = margins, mem_at = mem_at,
      summary = switch(model,
        tobit = limreg_censoring_summary(y, w, weighted, lim),
        truncated = limreg_outcome_summary(y, w, weighted),
        interval = limreg_bound_summary(rows, w, weighted)),
      brackets = brackets,
      fit = fit, vcov = V, fitted = unname(drop(X1 %*% b)), notes = notes
    ), eff$extra, list(positions = s$rows)),
    class = "raidermetrics_limreg"
  )
}

# The after-fit rule for truncated regression, a backstop used only when the
# exact check (limreg_truncated_exists()) could not be computed
# (TOBIT_SPEC.md, Section 1, "Existence of the truncated-regression MLE"):
# where no maximum exists the likelihood rises toward its supremum as sigma
# -> infinity, so a fit whose sigma is more than 1000 times the outcome's
# weighted standard deviation, or that did not converge with sigma above 10
# times it, has no maximum (calibrated in T3). Returns the check, the ratio
# and whether the MLE exists.
limreg_truncated_after_fit <- function(nr, y, w) {
  W <- sum(w)
  sd_w <- sqrt(sum(w * (y - sum(w * y) / W)^2) / W)
  ratio <- exp(nr$theta[[length(nr$theta)]]) / sd_w
  list(check = "after_fit", value = ratio, status = nr$status,
       exists = !(ratio > 1000 || (nr$status != "converged" && ratio > 10)))
}

# How far a fit that stopped at an information matrix it could not factor is
# from a stationary point: the largest score element relative to the square
# root of its diagonal information, max_j |g_j| / sqrt(|H_jj|), which does
# not depend on the parameters' scales (information_singular when it is at
# most 1e-5)
limreg_stationarity <- function(nr) max(abs(nr$g) / sqrt(pmax(abs(diag(nr$H)), .Machine$double.xmin)))

# The censoring summary (Tobit): the rows at or below the lower limit, between
# the limits, and at or above the upper limit, a row for each limit set;
# percent of the rows, and with weights of the weights
limreg_censoring_summary <- function(y, w, weighted, lim) {
  grp <- ifelse(y <= lim[["lower"]], "left", ifelse(y >= lim[["upper"]], "right", "uncensored"))
  groups <- c(if (is.finite(lim[["lower"]])) "left", "uncensored", if (is.finite(lim[["upper"]])) "right")
  W <- sum(w)
  data.frame(group = groups, n = vapply(groups, function(g) sum(grp == g), 0L, USE.NAMES = FALSE),
             percent = vapply(groups, function(g) 100 * mean(grp == g), 0, USE.NAMES = FALSE),
             w_percent = if (weighted) vapply(groups, function(g) 100 * sum(w[grp == g]) / W, 0, USE.NAMES = FALSE) else NA_real_,
             stringsAsFactors = FALSE)
}

# The outcome summary (truncated regression): n, mean, SD (n - 1), minimum and
# maximum of the rows used; with weights, the weighted mean and SD (W
# denominator)
limreg_outcome_summary <- function(y, w, weighted) {
  out <- list(n = length(y), mean = mean(y), sd = stats::sd(y), min = min(y), max = max(y))
  if (weighted) {
    W <- sum(w)
    out$w_mean <- sum(w * y) / W
    out$w_sd <- sqrt(sum(w * (y - out$w_mean)^2) / W)
  }
  out
}
