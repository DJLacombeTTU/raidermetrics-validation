# panelreg_layer.R
#
# The jamovi layer of the panel regression analysis (PANEL_SPEC.md, Section
# 3): R/panelreg.b.R calls panelreg_layer_init() and panelreg_layer_run() and
# handles nothing else. Estimation is panelreg_fit() (R/panelreg_fit.R), and
# the coefficient rows come from ols_terms() in R/ols_design.R, shared with
# the estimator so their keys cannot diverge (CLAUDE.md, hard rule 6). The
# estimator returns codes and numbers; the text is written here. Notices, the
# shared rejection messages, syntax quoting and blank cells come from
# R/layer_common.R.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so each function here takes the analysis as `self`. Non-ASCII
# characters are written as escapes (\u03c3 is sigma, \u03c1 rho, \u03b8
# theta, \u03c7 chi, \u00b2 a superscript 2, \u00d7 the multiplication sign,
# \u221a the square root sign, \u2013 an en dash).

# The estimator as fitted: Between has model-based standard errors only
# (be_model_based)
panelreg_layer_se_type <- function(opts) {
    if (opts$estimator == "be") "model" else opts$seType
}

# .init(): the rows from the variables and their levels alone (in jamovi
# .init() sees the columns and their levels but no rows), the columns and
# tables each estimator shows, and every footnote that depends on options
# only
panelreg_layer_init <- function(self) {
    opts <- self$options
    results <- self$results
    est <- opts$estimator
    covs <- panelreg_layer_vars(opts$covs)
    factors <- panelreg_layer_vars(opts$factors)
    seType <- panelreg_layer_se_type(opts)
    z <- est == "re"

    # the engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3): with no
    # declared terms, 1.0.0's
    terms <- tl_coef_rows(self, covs, factors)
    for (i in seq_len(nrow(terms)))
        results$coefs$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))
    effects <- tl_effect_rows(self, covs, factors)
    tl_add_rows(results$ame, effects)
    tl_add_rows(results$mem, effects)
    if (est != "fd")
        tl_add_rows(results$predMargins, tl_pm_rows(self, covs, factors))

    ciTitle <- jmvcore::format(.("{}% Confidence Interval"), opts$ciWidth)
    for (table in list(results$coefs, results$unitMeans, results$timeTable, results$ame, results$mem, results$predMargins,
                       results$cme, results$cmeDiff, results$turningPoints, results$pctEffects, results$elasticities)) {
        table$getColumn("lower")$setSuperTitle(ciTitle)
        table$getColumn("upper")$setSuperTitle(ciTitle)
        table$getColumn("stat")$setTitle(if (z) "z" else "t")
    }
    for (table in list(results$termTests, results$varTests)) {
        table$getColumn("stat")$setTitle(if (z) "\u03C7\u00B2" else "F")
        table$getColumn("df2")$setVisible(!z)
    }

    # Model Fit: one R\u00b2 for Pooled and FD, three for the others; the model
    # test F (df1, df2) or, for RE, Wald \u03c7\u00b2 (df)
    fitTable <- results$modelFit
    three <- est %in% c("fe", "re", "be")
    fitTable$getColumn("r2")$setVisible(!three)
    for (col in c("r2w", "r2b", "r2o"))
        fitTable$getColumn(col)$setVisible(three)
    fitTable$getColumn("stat")$setTitle(if (z) .("Wald \u03c7\u00b2") else "F")
    fitTable$getColumn("df1")$setTitle(if (z) "df" else "df1")
    fitTable$getColumn("df2")$setVisible(!z)

    # The tables that apply to some estimators only
    if (!(est %in% c("fe", "re")))
        results$varComp$setVisible(FALSE)
    # theta for RE: one column until .run() finds units with different
    # numbers of observations, which show its minimum, median and maximum
    results$varComp$getColumn("theta")$setVisible(z)
    for (col in c("thetaMin", "thetaMed", "thetaMax"))
        results$varComp$getColumn(col)$setVisible(FALSE)
    if (!z)
        results$unitMeans$setVisible(FALSE)
    if (est == "be")
        results$timeTable$setVisible(FALSE)

    panelreg_layer_notes(self)
    # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R)
    dl_init(self, "panel")
}

# The footnotes that depend on the options only, set by .init()
panelreg_layer_notes <- function(self) {
    opts <- self$options
    results <- self$results
    est <- opts$estimator

    fitTable <- results$modelFit
    fitTable$setNote("r2", switch(est,
        fe = .("R\u00b2 within is from the regression on deviations from unit means; R\u00b2 between and R\u00b2 overall are squared correlations of the fitted values (without the unit effects) with the unit means and with the outcome."),
        pooled = .("R\u00b2 of the pooled regression."),
        fd = .("R\u00b2 of the first-difference regression."),
        .("Each R\u00b2 is the squared correlation of the fitted values with the outcome: within units, between unit means, and overall.")))
    # with time effects the test covers them too (D3f-S3-45)
    timeOn <- isTRUE(opts$timeEffects) && est != "be"
    fitTable$setNote("test",
        if (est == "re" && isTRUE(opts$mundlak) && timeOn)
            .("Wald \u03c7\u00b2 test of the slopes, the time effects included and the unit means excluded (they have the Mundlak test).")
        else if (est == "re" && isTRUE(opts$mundlak))
            .("Wald \u03c7\u00b2 test of the slopes, the unit means excluded (they have the Mundlak test).")
        else if (est == "re" && timeOn)
            .("Wald \u03c7\u00b2 test of the slopes, the time effects included, using the selected standard errors.")
        else if (est == "re")
            .("Wald \u03c7\u00b2 test of the slopes, using the selected standard errors.")
        else if (timeOn)
            .("F test of the slopes, the time effects included, using the selected standard errors.")
        else
            .("F test of the slopes, using the selected standard errors."))

    vc <- results$varComp
    vc$setNote("components",
        .("\u03c3u is the standard deviation of the unit effects, \u03c3e that of the idiosyncratic error, and \u03c1 = \u03c3u\u00b2 / (\u03c3u\u00b2 + \u03c3e\u00b2), the share of the variance due to the unit effects."))
    if (est == "fe")
        vc$setNote("estimator", .("\u03c3u is the standard deviation of the estimated unit effects."))
    else if (est == "re")
        vc$setNote("estimator",
            .("Swamy and Arora's estimates (Baltagi and Chang's form for unbalanced panels). \u03b8 = 1 - \u03c3e / \u221a(Ti \u03c3u\u00b2 + \u03c3e\u00b2) is the share of each unit's mean removed by the GLS transformation."))

    # The model footnote of Coefficients; first differences' needs the time
    # step and is set by .run()
    model <- switch(est,
        pooled = .("Pooled OLS: one regression on all rows, ignoring the panel structure in the estimates."),
        fe = .("Fixed effects: deviations from each unit's means. The intercept is the average of the unit intercepts over the rows."),
        re = .("Random effects: GLS, with the unit effects uncorrelated with the covariates."),
        be = .("Between: OLS on the unit means, one row per unit."),
        NULL)
    if (!is.null(model))
        results$coefs$setNote("model", model)

    um <- results$unitMeans
    um$setNote("means",
        .("The unit means of the time-varying covariates, over each unit's rows in the sample. With them the coefficients in Coefficients equal fixed effects' estimates; the means' coefficients measure how the unit effect moves with the covariates."))
    um$setNote("invariant",
        .("The correction does not protect the coefficients of time-invariant covariates: if they are correlated with the unit effect, their estimates remain biased."))
}

# The footnote on the standard errors (PANEL_SPEC.md, Section 3, "SE
# footnotes"); G is the number of clusters (units)
panelreg_layer_se_note <- function(self, G) {
    opts <- self$options
    est <- opts$estimator
    cluster <- panelreg_layer_se_type(opts) == "cluster"
    note <- if (est == "be")
            .("Model-based standard errors from the regression on the unit means. t tests with n - K degrees of freedom.")
        else if (cluster && est == "fe")
            jmvcore::format(.("Cluster-robust standard errors, clustered by unit ({}, G = {} units), with the adjustment G/(G - 1) \u00d7 (N - 1)/(N - k - 1), k the slopes (the unit effects are not counted). They allow any correlation within a unit over time. t tests with G - 1 degrees of freedom."), opts$unit, G)
        else if (cluster && est == "re")
            jmvcore::format(.("Cluster-robust standard errors, clustered by unit ({}, G = {} units), from the GLS-transformed regression, with the adjustment G/(G - 1) \u00d7 (N - 1)/(N - K). z tests and normal-based confidence intervals."), opts$unit, G)
        else if (cluster)
            jmvcore::format(.("Cluster-robust standard errors, clustered by unit ({}, G = {} units), with the adjustment G/(G - 1) \u00d7 (N - 1)/(N - K). They allow any correlation within a unit over time. t tests with G - 1 degrees of freedom."), opts$unit, G)
        else if (est == "fe")
            .("Model-based standard errors: they assume independent errors with a constant variance. t tests with N - n - k degrees of freedom (n units, k slopes).")
        else if (est == "re")
            .("Model-based standard errors from the GLS-transformed regression: they assume the random-effects model holds. z tests and normal-based confidence intervals.")
        else
            .("Model-based standard errors: they assume independent errors with a constant variance. t tests with N - K degrees of freedom.")
    if (is.null(opts$weights))
        return(note)
    paste(note, jmvcore::format(.("Estimates are weighted by {} (probability weights, constant within units)."), opts$weights))
}

# .run(): the fit, then every table and Notice. weightsStatus is the
# analysis's private$.weightsStatus (data_weights_ignored(), layer_common.R)
panelreg_layer_run <- function(self, weightsStatus) {
    opts <- self$options
    dep <- opts$dep
    unit <- opts$unit
    time <- opts$time
    if (is.null(dep) || is.null(unit) || is.null(time))
        return()
    covs <- panelreg_layer_vars(opts$covs)
    factors <- panelreg_layer_vars(opts$factors)
    weights <- opts$weights
    est <- opts$estimator
    results <- self$results

    # The outcome, covariates, weight and time to numbers before listwise
    # deletion (in panelreg_fit), as in limreg_layer.R: a Nominal or Ordinal
    # outcome is used by its numeric codes, with a Notice; a time variable
    # set to Nominal or Ordinal by its values (P1-D10). A column that
    # toNumeric() cannot convert stays a factor, and panelreg_fit() rejects
    # it, or reads a text time variable's numbers itself
    data <- self$data
    coded <- is.factor(data[[dep]])
    for (v in unique(c(dep, covs, weights, time)))
        data[[v]] <- jmvcore::toNumeric(data[[v]])
    coded <- coded && is.numeric(data[[dep]])

    fit <- tryCatch(
        panelreg_fit(data, dep, unit, time, covs, factors, estimator = est, timeEffects = isTRUE(opts$timeEffects),
                     mundlak = isTRUE(opts$mundlak), hausman = isTRUE(opts$hausman), seType = opts$seType,
                     weights = weights, ciWidth = opts$ciWidth, depTransform = opts$depTransform, ame = opts$ame,
                     mem = opts$mem, predMargins = opts$predMargins, modelTerms = tl_model_terms(self),
                     transforms = tl_transforms(self), cme = tl_cme(self), cmeDiff = isTRUE(opts$cme) && isTRUE(opts$cmeDiff),
                     turningPoints = isTRUE(opts$turningPoints), termTests = isTRUE(opts$termTests),
                     varTests = isTRUE(opts$varTests)),
        raidermetrics_reject = function(e) e)
    if (inherits(fit, "raidermetrics_reject"))
        panelreg_layer_reject(self, fit)

    count <- 0
    notice <- function(type, content) {
        count <<- count + 1
        layer_notice(self, count, type, content)
    }
    if (data_weights_ignored(weightsStatus))
        notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
    if (coded)
        notice(jmvcore::NoticeType$INFO,
            jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable."), dep))

    f <- fit$fit
    pn <- fit$panel
    period <- if (is.na(f$period)) NA_character_ else format_time(f$period)

    # Panel Summary and its notes
    ps <- results$panelSummary
    ps$setRow(rowNo = 1, values = list(units = pn$units, n = pn$n_rows, tmin = pn$T_min, tmean = pn$T_mean,
                                       tmax = pn$T_max, gaps = pn$gaps, singletons = pn$singletons))
    ps$setNote("step",
        if (is.na(period)) .("Time step: not defined (no unit has two time values).")
        else jmvcore::format(.("Time step: {}, inferred from the time variable."), period), init = FALSE)
    ps$setNote("form",
        if (pn$balanced) .("Balanced: every unit is observed at every time.")
        else .("Unbalanced: units are observed at different numbers of times."), init = FALSE)
    if (est == "fd")
        ps$setNote("pairs", jmvcore::format(.("First differences use {} pairs of consecutive observations."), pn$fd_pairs), init = FALSE)

    # Model Fit
    weighted <- f$weighted
    chi2 <- identical(f$test_type, "chi2")
    noTest <- is.na(f$test_stat)
    results$modelFit$setRow(rowNo = 1, values = list(
        n = f$n, r2 = blank_cell(if (is.null(f$r2)) NA else f$r2),
        r2w = blank_cell(if (is.null(f$r2_w)) NA else f$r2_w),
        r2b = if (weighted) "" else blank_cell(if (is.null(f$r2_b)) NA else f$r2_b),
        r2o = if (weighted) "" else blank_cell(if (is.null(f$r2_o)) NA else f$r2_o),
        stat = blank_cell(f$test_stat), df1 = if (noTest) "" else f$test_df1,
        df2 = if (noTest || chi2) "" else f$test_df2, p = blank_cell(f$test_p)))
    if (weighted && est == "fe")
        results$modelFit$setNote("weighted",
            .("R\u00b2 between and R\u00b2 overall are omitted with probability weights: they have no consistent weighted form. R\u00b2 within is weighted."), init = FALSE)

    # Variance Components
    vc <- fit$varcomp
    if (est %in% c("fe", "re")) {
        values <- list(sigmaU = if (weighted) "" else vc$sigma_u, sigmaE = vc$sigma_e, rho = if (weighted) "" else vc$rho)
        if (est == "re") {
            constant <- isTRUE(vc$theta_constant)
            results$varComp$getColumn("theta")$setVisible(constant)
            for (col in c("thetaMin", "thetaMed", "thetaMax"))
                results$varComp$getColumn(col)$setVisible(!constant)
            values <- c(values, if (constant) list(theta = vc$theta)
                                else list(thetaMin = vc$theta_min, thetaMed = vc$theta_median, thetaMax = vc$theta_max))
        }
        results$varComp$setRow(rowNo = 1, values = values)
        if (weighted)
            results$varComp$setNote("weighted",
                .("\u03c3u and \u03c1 are omitted with probability weights: they have no consistent weighted form. \u03c3e is weighted."), init = FALSE)
    }

    # Coefficients, Unit Means and Time Effects
    G <- if (is.na(f$n_clusters)) f$n_units else f$n_clusters
    seNote <- panelreg_layer_se_note(self, G)
    labelOf <- panelreg_layer_labels(self, fit)
    panelreg_layer_fill_terms(self, results$coefs, fit$coefs, est)
    results$coefs$setNote("se", seNote, init = FALSE)
    # the marginal effects, margins and conditional effects name their
    # standard errors too (D3f-S1-02)
    for (table in list(results$ame, results$mem, results$predMargins, results$cme))
        table$setNote("se", seNote, init = FALSE)
    if (est == "fd" && isTRUE(opts$timeEffects) && nrow(fit$time_effects) > 0 && !is.na(f$time_base))
        results$coefs$setNote("model", jmvcore::format(
            .("First differences of consecutive observations (time step {}). With time effects, the intercept is the average change at {}, the first time with a first difference, and each time effect is the difference in the average change from it."),
            period, format_time(f$time_base)), init = FALSE)
    else if (est == "fd")
        results$coefs$setNote("model", jmvcore::format(
            .("First differences of consecutive observations (time step {}). The intercept is the average change per time step."), period), init = FALSE)
    refs <- f$reference_levels
    for (v in names(refs)) {
        results$coefs$setNote(paste0("reference", match(v, names(refs))),
            jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
    }
    codes <- vapply(fit$notes, function(x) x$code, character(1))
    if (est == "re" && isTRUE(opts$mundlak)) {
        means <- fit$means
        means$label <- labelOf(means$key)
        panelreg_layer_fill_terms(self, results$unitMeans, means, est, add = TRUE)
        results$unitMeans$setNote("se", seNote, init = FALSE)
        # no means (mundlak_none, whose Notice explains): a table with no rows
        # draws no footnotes (CONVENTIONS 5), so it is hidden
        if (nrow(means) == 0)
            results$unitMeans$setVisible(FALSE)
        # the covariates left without a mean: those that do not vary within
        # units (with none varying, mundlak_none's Notice says so instead)
        cf <- fit$coefs
        noMean <- cf$key[cf$type != "intercept" & !cf$omitted & !(paste0("mean:", cf$key) %in% means$key)]
        if (length(noMean) > 0 && !("mundlak_none" %in% codes))
            results$unitMeans$setNote("noMean", jmvcore::format(
                if (length(noMean) == 1) .("{} does not vary within units, so it has no mean term.")
                else .("{} do not vary within units, so they have no mean term."),
                labelOf(noMean, collapse = TRUE)), init = FALSE)
    }
    if (isTRUE(opts$timeEffects) && est != "be" && nrow(fit$time_effects) == 0) {
        layer_empty_table(results$timeTable, list(TRUE),
            if (est == "fd") .("There are no time effects: only one time has a first difference.")
            else .("There are no time effects: only one time is in the estimation sample."), notice)
    } else if (isTRUE(opts$timeEffects) && est != "be") {
        panelreg_layer_fill_terms(self, results$timeTable, fit$time_effects, est, add = TRUE)
        results$timeTable$setNote("se", seNote, init = FALSE)
        if (!is.na(f$time_base))
            results$timeTable$setNote("base",
                if (est == "fd") jmvcore::format(.("Effects of each time relative to {}, the first time with a first difference."), format_time(f$time_base))
                else jmvcore::format(.("Effects of each time relative to {}."), format_time(f$time_base)), init = FALSE)
    }

    panelreg_layer_fill_tests(self, fit, notice)
    panelreg_layer_fill_terms_tables(self, fit, dep, covs, factors, est, notice)
    panelreg_layer_fill_notes(self, fit, labelOf, notice, dep)
    # 1.2.0: Wooldridge's test, elasticities and plots (R/diag_layer.R)
    y <- switch(opts$depTransform, log = paste0("ln(", dep, ")"), ihs = paste0("asinh(", dep, ")"), dep)
    dl_run(self, "panel", fit, data,
           list(dep = dep, unit = unit, time = time, covs = covs, factors = factors, estimator = est,
                timeEffects = isTRUE(opts$timeEffects), weights = weights, modelTerms = tl_model_terms(self),
                transforms = tl_transforms(self), depTransform = opts$depTransform),
           notice, list(depName = dep, ylab = paste0("E(", y, ")"), effectOn = paste0("E(", y, ")")))
}

# 1.1.0's tables (INTERACTIONS_SPEC.md, Sections 3, 4, 6.3): the marginal
# effects and margins (under fixed effects the predictive margins for the
# average unit; none under first differences), conditional effects, turning
# points, the tests, and the outcome's percentage effects, elasticities and
# units check
panelreg_layer_fill_terms_tables <- function(self, fit, dep, covs, factors, est, notice) {
    opts <- self$options
    r <- self$results
    stat <- if (identical(fit$fit$stat_type, "z")) "z" else "t"
    omit <- function(reason) panelreg_layer_omit_reason(self, reason, est)
    tl_fill_effects(self, r$ame, fit[["ame"]], stat, omit)
    tl_fill_effects(self, r$mem, fit[["mem"]], stat, omit)
    tl_fill_effects(self, r$predMargins, fit[["pred_margins"]], stat, omit)
    # the other analyses' footnotes (INTERACTIONS_SPEC.md, Section 6.3;
    # D3f-S1-02)
    y <- switch(opts$depTransform, log = paste0("ln(", dep, ")"), ihs = paste0("asinh(", dep, ")"), dep)
    r$ame$setNote("effects", jmvcore::format(
        .("Effects on the expected value of {}. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."),
        y), init = FALSE)
    r$mem$setNote("effects", jmvcore::format(
        .("Effects on the expected value of {}. For a covariate, the derivative at the means; for a factor level, the change from the reference level at the means. Delta-method standard errors."),
        y), init = FALSE)
    r$mem$setNote("at",
        .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."), init = FALSE)
    r$predMargins$setNote("margins", jmvcore::format(
        .("The average predicted value of {} with every row set to the given level."), y), init = FALSE)
    tl_effect_notes(self, r$ame, r$mem)
    if (est == "fe" && isTRUE(opts$predMargins))
        r$predMargins$setNote("pmAverageUnit",
            .("Levels for the average unit: the intercept is the average of the unit intercepts over the rows."), init = FALSE)
    if (length(covs) + length(factors) == 0)
        layer_empty_table(list(r$ame, r$mem), c(opts$ame, opts$mem), layer_no_predictors_text(self), notice)
    if (est == "fd")
        r$predMargins$setVisible(FALSE)
    else if (isTRUE(opts$predMargins) && (is.null(fit[["pred_margins"]]) || nrow(fit[["pred_margins"]]) == 0))
        layer_empty_table(r$predMargins, opts$predMargins, layer_no_factors_text(self), notice)
    tl_fill_cme(self, fit, r$cme, r$cmeDiff)
    tl_fill_tp(self, fit, r$turningPoints)
    tl_fill_tests(self, fit, r$termTests, "terms")
    tl_fill_tests(self, fit, r$varTests, "variables")
    tl_fill_pct(self, fit, r$pctEffects, dep)
    tl_fill_elas(self, fit, r$elasticities, r$unitsCheck, dep)
}

# The labels of coefficient keys: the terms', the time values, and "Mean of
# <term>" for the unit means. With collapse = TRUE, one string
panelreg_layer_labels <- function(self, fit) {
    keys <- c(fit$coefs$key, fit$time_effects$key)
    labels <- c(fit$coefs$label, fit$time_effects$label)
    function(k, collapse = FALSE) {
        out <- vapply(k, function(key) {
            if (startsWith(key, "mean:")) {
                base <- labels[match(sub("^mean:", "", key), keys)]
                return(jmvcore::format(.("Mean of {}"), base))
            }
            labels[match(key, keys)]
        }, character(1), USE.NAMES = FALSE)
        if (collapse) paste(out, collapse = ", ") else out
    }
}

# Fill a table of terms from one of panelreg_fit()'s tables, by key; add =
# TRUE adds the rows that .init() could not make (the time effects and the
# unit means need the data). setRow() skips values with no column
panelreg_layer_fill_terms <- function(self, table, tab, est, add = FALSE) {
    present <- unlist(table$rowKeys)
    for (i in seq_len(nrow(tab))) {
        key <- tab$key[i]
        values <- if (tab$omitted[i])
                list(term = tab$label[i], est = .("omitted"), se = NA, stat = NA, p = NA, lower = NA, upper = NA)
            else
                list(term = tab$label[i], est = tab$estimate[i], se = blank_cell(tab$se[i]), stat = blank_cell(tab$stat[i]),
                     p = blank_cell(tab$p[i]), lower = blank_cell(tab$lower[i]), upper = blank_cell(tab$upper[i]))
        if (add && !(key %in% present))
            table$addRow(rowKey = key, values = values)
        else
            table$setRow(rowKey = key, values = values)
        if (tab$omitted[i])
            table$addFootnote(rowKey = key, col = "est", panelreg_layer_omit_reason(self, tab$omit_reason[i], est))
    }
}

panelreg_layer_omit_reason <- function(self, reason, est) {
    if (is.na(reason))
        return(.("Omitted."))
    switch(reason,
        collinear = .("Omitted because of perfect collinearity with earlier terms."),
        absent = .("Omitted: this level has no observations in the estimation sample."),
        reference = .("Omitted: this level is the reference level, because the first level is not in the estimation sample."),
        time_invariant = if (est == "fd")
                .("Omitted: it does not vary within any unit, so first differences cannot estimate it.")
            else
                .("Omitted: it does not vary within any unit, so fixed effects cannot estimate it."),
        {
            text <- tl_omit_text(self, reason)
            if (is.null(text)) .("Omitted.") else text
        })
}

# Specification Tests: the rows as they apply (PANEL_SPEC.md, Section 3,
# item 7; P2-D1). A table left with no rows is hidden; for fixed effects the
# reason the F test is not shown becomes an INFO Notice (CONVENTIONS 5)
panelreg_layer_fill_tests <- function(self, fit, notice) {
    opts <- self$options
    tests <- fit$tests
    table <- self$results$specTests
    est <- opts$estimator
    cluster <- fit$fit$se_type == "cluster"
    present <- unlist(table$rowKeys)
    row <- function(key, values) {
        if (key %in% present) table$setRow(rowKey = key, values = values)
        else table$addRow(rowKey = key, values = values)
    }
    rows <- 0
    fNote <- .("The F test of the unit effects assumes homoskedastic, independent errors, so it is shown only with model-based standard errors and no weights.")
    mundlakNote <- .("A small p-value is evidence that the unit effects are correlated with the covariates, so random effects without the correction is inconsistent; fixed effects and the correction are consistent either way.")

    if (!is.null(tests$F_f)) {
        row("F_f", list(test = .("F test that all unit effects are zero"), stat = tests$F_f$stat, df1 = tests$F_f$df1,
                        df2 = tests$F_f$df2, p = tests$F_f$p))
        rows <- rows + 1
    }
    if (!is.null(tests$lm)) {
        row("lm", list(test = .("Breusch\u2013Pagan LM test for random effects"), stat = tests$lm$stat, df1 = tests$lm$df,
                       df2 = "", p = tests$lm$p))
        table$setNote("lm",
            .("Tests \u03c3u\u00b2 = 0 against \u03c3u\u00b2 > 0, from the pooled OLS residuals (Baltagi and Li's form for unbalanced panels). When \u03c3u is estimated at 0, LM is reported as 0 with p = 1."),
            init = FALSE)
        rows <- rows + 1
    }
    h <- tests$hausman
    hOk <- !is.null(h) && !identical(h$status, "none")
    # An auxiliary random-effects fit that could not be made (R3, N3): the
    # row is blank, and a footnote gives the reason
    if (hOk && identical(h$status, "re_failed")) {
        table$setNote("hausmanRe", jmvcore::format(
            if (identical(h$step, "fe"))
                .("The Hausman test is not available: fixed effects cannot be estimated on these data. {}")
            else if (identical(h$step, "test"))
                .("The Hausman test is not available: its statistic could not be computed on these data. {}")
            else
                .("The Hausman test is not available: random effects cannot be estimated on these data. {}"),
            panelreg_layer_reject_message(self, list(code = h$reason, data = h$reason_data))), init = FALSE)
    }
    if (cluster) {
        # one row: the Mundlak test with clustered SEs is the robust Hausman
        # test (P2-D1)
        m <- if (!is.null(tests$mundlak)) tests$mundlak else if (hOk) h else NULL
        if (!is.null(m)) {
            row("robust", list(test = .("Mundlak test (robust Hausman)"), stat = m$stat, df1 = m$df, df2 = "", p = m$p))
            table$setNote("robust", .("The fully robust Hausman test and the Mundlak test are the same test."), init = FALSE)
            if (!is.null(tests$mundlak))
                table$setNote("mundlak", mundlakNote, init = FALSE)
            rows <- rows + 1
        }
    } else {
        if (!is.null(tests$mundlak)) {
            row("mundlak", list(test = .("Mundlak test: unit means jointly zero"), stat = tests$mundlak$stat,
                                df1 = tests$mundlak$df, df2 = "", p = tests$mundlak$p))
            table$setNote("mundlak", mundlakNote, init = FALSE)
            rows <- rows + 1
        }
        if (hOk) {
            valid <- identical(h$status, "ok")
            row("hausman", list(test = .("Hausman test: fixed vs random effects"), stat = if (valid) h$stat else "",
                                df1 = if (valid) h$df else "", df2 = "", p = if (valid) h$p else ""))
            table$setNote("hausman",
                .("Compares fixed and random effects over the coefficients they share, both variances scaled to the random-effects \u03c3; df is the rank of the difference of the variances."),
                init = FALSE)
            if (!valid && !identical(h$status, "re_failed"))
                table$setNote("hausmanInvalid",
                    .("The difference of the variances is not positive definite here, so the classic test is not valid. Choose cluster-robust standard errors for the robust form."),
                    init = FALSE)
            rows <- rows + 1
        }
    }
    fHidden <- est == "fe" && is.null(tests$F_f)
    if (rows == 0) {
        if (fHidden)
            layer_empty_table(table, list(opts$specTests), fNote, notice)
        else
            table$setVisible(FALSE)
    } else if (fHidden) {
        table$setNote("fHidden", fNote, init = FALSE)
    }
}

# The Notices and run-time footnotes of panelreg_fit()'s notes, in order
panelreg_layer_fill_notes <- function(self, fit, labelOf, notice, dep = NULL) {
    opts <- self$options
    for (note in fit$notes) {
        d <- note$data
        terms <- tl_notice(self, note$code, d, fit, dep)
        if (identical(terms, "footnote"))
            next
        if (!is.null(terms)) {
            notice(terms[[1]], terms[[2]])
            next
        }
        shared <- layer_shared_notice(self, note$code, d, function(keys) labelOf(keys, collapse = TRUE))
        if (!is.null(shared)) {
            notice(shared[[1]], shared[[2]])
            next
        }
        switch(note$code,
            # The rank rule of the Wald tests (R3, N2)
            wald_rank = {
                text <- switch(d$test,
                    model = jmvcore::format(.("The model test is not available: with {} clusters the cluster-robust variance matrix of the tested coefficients has rank {}, less than the {} coefficients tested."), d$G, d$rank, d$q),
                    mundlak = jmvcore::format(.("The Mundlak test is not available: with {} clusters the cluster-robust variance matrix of the tested coefficients has rank {}, less than the {} coefficients tested."), d$G, d$rank, d$q),
                    jmvcore::format(.("The robust Hausman test is not available: with {} clusters the cluster-robust variance matrix of the tested coefficients has rank {}, less than the {} coefficients tested."), d$G, d$rank, d$q))
                table <- if (identical(d$test, "model")) self$results$modelFit else self$results$specTests
                table$setNote(paste0("rank_", d$test), text, init = FALSE)
            },
            weights_hausman_not_available = notice(jmvcore::NoticeType$INFO,
                .("The Hausman test needs random effects, which has no weighted form here, so it is not shown with probability weights.")),
            be_model_based = notice(jmvcore::NoticeType$INFO,
                .("Between estimation has model-based standard errors only, so they are used.")),
            reference_changed = notice(jmvcore::NoticeType$INFO,
                jmvcore::format(.("The first level of {} has no observations in the estimation sample, so {} is the reference level."), d$factor, d$level)),
            time_invariant_omitted = {
                terms <- labelOf(d$keys, collapse = TRUE)
                one <- length(d$keys) == 1
                notice(jmvcore::NoticeType$WARNING,
                    if (d$estimator == "fd" && one)
                        jmvcore::format(.("{} does not vary within any unit, so first differences cannot estimate its coefficient. Omitted."), terms)
                    else if (d$estimator == "fd")
                        jmvcore::format(.("{} do not vary within any unit, so first differences cannot estimate their coefficients. Omitted."), terms)
                    else if (one)
                        jmvcore::format(.("{} does not vary within any unit, so fixed effects cannot estimate its coefficient. Omitted."), terms)
                    else
                        jmvcore::format(.("{} do not vary within any unit, so fixed effects cannot estimate their coefficients. Omitted."), terms))
            },
            no_time_varying = {
                onlyIntercept <- !any(!fit$time_effects$omitted)
                notice(jmvcore::NoticeType$INFO,
                    if (d$estimator == "fd" && onlyIntercept)
                        .("No covariate varies within units, so first differences estimates no slopes; only the intercept is shown.")
                    else if (d$estimator == "fd")
                        .("No covariate varies within units, so first differences estimates no slopes.")
                    else if (onlyIntercept)
                        .("No covariate varies within units, so fixed effects estimates no slopes; only the intercept is shown.")
                    else
                        .("No covariate varies within units, so fixed effects estimates no slopes."))
            },
            singleton_units = notice(jmvcore::NoticeType$INFO,
                if (d$n == 1)
                    .("1 unit has a single observation. It counts among the units but does not contribute to the fixed-effects estimates.")
                else
                    jmvcore::format(.("{} units have a single observation. They count among the units but do not contribute to the fixed-effects estimates."), d$n)),
            fd_rows_without_previous = notice(jmvcore::NoticeType$INFO,
                if (d$n > 0 && d$singletons > 0)
                    jmvcore::format(.("Observations with no previous observation give no first difference: {} follow a gap in their unit's times, and {} are the only observation of their unit."), d$n, d$singletons)
                else if (d$n == 1)
                    .("1 observation follows a gap in its unit's times, so it has no previous observation and gives no first difference.")
                else if (d$n > 1)
                    jmvcore::format(.("{} observations follow a gap in their unit's times, so they have no previous observation and give no first difference."), d$n)
                else if (d$singletons == 1)
                    .("1 unit has a single observation, so it has no previous observation and gives no first difference.")
                else
                    jmvcore::format(.("{} units have a single observation, so they have no previous observation and give no first difference."), d$singletons)),
            sigma_u_zero = {
                notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("The estimated variance of the unit effects is negative ({}), so it is set to 0: \u03b8 is 0 and random effects equals pooled OLS here."),
                        format(d$value, digits = 4)))
                self$results$varComp$setNote("sigmaUZero", .("The estimate of \u03c3u\u00b2 was negative and is set to 0."), init = FALSE)
            },
            bp_wrong_sign = notice(jmvcore::NoticeType$WARNING,
                .("The residuals of the pooled regression are negatively correlated within units, so the Breusch\u2013Pagan test's evidence does not point toward unit effects, and its one-sided p-value does not apply here.")),
            mundlak_none = notice(jmvcore::NoticeType$INFO,
                .("No covariate varies within units, so the Mundlak correction adds no means and its test is not computed.")),
            hausman_none = notice(jmvcore::NoticeType$INFO,
                .("Fixed and random effects share no time-varying coefficient, so the Hausman test cannot be computed.")),
            few_clusters = notice(jmvcore::NoticeType$WARNING,
                jmvcore::format(.("There are only {} clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."), d$G))
        )
    }
}

# Map a rejection code to a translated message and stop with it
panelreg_layer_reject <- function(self, err) {
    layer_stop(panelreg_layer_reject_message(self, err))
}

# The message of a rejection code: for the analysis's rejections, and for the
# reason an auxiliary fit failed (the Hausman test's, R3 N3)
panelreg_layer_reject_message <- function(self, err) {
    d <- err$data
    opts <- self$options
    value <- function(x) format(x, digits = 7)
    message <- layer_reject_message(self, err$code, d)
    if (is.null(message)) {
        message <- switch(err$code,
            dep_not_numeric = jmvcore::format(.("The dependent variable '{}' must be numeric."), opts$dep),
            weights_estimator_not_allowed = if (identical(d$estimator, "be"))
                    .("Between estimation has no weighted form here. Probability weights are accepted by Pooled OLS, Fixed effects and First differences.")
                else
                    .("Random effects has no weighted form here. Probability weights are accepted by Pooled OLS, Fixed effects and First differences."),
            weights_se_not_allowed = .("Probability weights require cluster-robust standard errors."),
            time_not_numeric = jmvcore::format(.("The time variable {} must hold numbers (for example years). Text values cannot be ordered in time."), d$variable),
            time_not_integer = {
                # the row as jamovi numbers it: the data's row names, which
                # jamovi sets to the rows' numbers
                row <- suppressWarnings(as.integer(rownames(self$data)[d$row]))
                if (length(row) != 1 || is.na(row))
                    row <- d$row
                if (d$n == 1)
                    jmvcore::format(.("The time variable {} must hold whole numbers; 1 value is not whole ({} in row {})."), d$variable, value(d$value), row)
                else
                    jmvcore::format(.("The time variable {} must hold whole numbers; {} values are not whole (the first is {} in row {})."), d$variable, d$n, value(d$value), row)
            },
            duplicate_unit_time = if (d$n_units == 1)
                    jmvcore::format(.("Unit {} has more than one row for time {}. Each unit can have one row per time."), d$unit, format_time(d$time))
                else
                    jmvcore::format(.("{} units have more than one row for the same time (the first is unit {} at time {}). Each unit can have one row per time."), d$n_units, d$unit, format_time(d$time)),
            weights_vary_within_unit = if (d$n_units == 1)
                    jmvcore::format(.("The probability weights must be the same in every row of a unit. They vary within unit {}."), d$unit)
                else
                    jmvcore::format(.("The probability weights must be the same in every row of a unit. They vary within {} units (the first is unit {})."), d$n_units, d$unit),
            too_few_units = jmvcore::format(.("A panel needs at least two units; the data hold {}."), d$n),
            dep_constant = jmvcore::format(.("The dependent variable '{}' takes only one value in the rows used, so the model cannot be estimated."), d$variable),
            dep_no_within = switch(d$estimator,
                fe = jmvcore::format(.("The dependent variable '{}' does not vary within any unit, so Fixed effects cannot estimate the model. Pooled OLS and Between estimation use the differences between units."), d$variable),
                fd = jmvcore::format(.("The dependent variable '{}' does not vary within any unit, so First differences cannot estimate the model. Pooled OLS and Between estimation use the differences between units."), d$variable),
                jmvcore::format(.("The dependent variable '{}' does not vary within any unit, so Random effects cannot estimate the model. Pooled OLS and Between estimation use the differences between units."), d$variable)),
            fe_no_df = jmvcore::format(.("Fixed effects leaves no residual degrees of freedom: {} observations, {} units and {} slopes."), d$N, d$n, d$k),
            fd_no_pairs = if (is.na(d$period))
                    .("No unit has observations at two times, so first differences cannot be formed.")
                else
                    jmvcore::format(.("No unit has observations at two consecutive times (time step {}), so first differences cannot be formed."), format_time(d$period)),
            be_too_few_units = jmvcore::format(.("Between estimation needs more units ({}) than terms in the regression on the unit means ({})."), d$n, d$K),
            re_too_few_units = jmvcore::format(.("Random effects needs more units ({}) than terms in the regression on the unit means ({})."), d$n, d$K),
            re_no_within_df = jmvcore::format(.("Random effects needs variation within units to estimate \u03c3e: {} observations, {} units and {} time-varying slopes leave no degrees of freedom."), d$N, d$n, d$k),
            aux_error = jmvcore::format(.("Its computation failed: {}"), d$message),
            .("The model could not be estimated."))
    }
    message
}

# Syntax mode (PANEL_SPEC.md, Section 3, "Syntax mode"): the estimator always
# written, since it defines the model; the variable options quoted
# (layer_common.R). NULL for any other option, which the analysis leaves to
# jmvcore
panelreg_layer_sourcify <- function(self, option) {
    if (option$name == "estimator")
        return(paste0("estimator = \"", option$value, "\""))
    source <- layer_sourcify_variables(option, c("dep", "unit", "time", "covs", "factors", "weights", "cmeFocal", "cmeModerator", "mpVar", "mpLines"))
    if (!is.null(source))
        return(source)
    tl_sourcify(self, option)
}

panelreg_layer_vars <- function(x) {
    if (is.null(x)) character(0) else unlist(x)
}
