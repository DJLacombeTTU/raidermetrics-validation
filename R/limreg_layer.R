# limreg_layer.R
#
# The jamovi layer shared by the Tobit, truncated and interval regression
# analyses (TOBIT_SPEC.md, Section 3): R/tobitreg.b.R, R/truncatedreg.b.R and
# R/intreg.b.R call these functions with their model, "tobit", "truncated" or
# "interval", and handle nothing else. Interval regression has its own
# outcome (two bound variables, or a bracket code with cut points; I1-D13),
# the Bound Summary and Brackets tables, and limits that serve only the
# marginal effects (meLowerOn, meLower, meUpperOn, meUpper; I1-D2), so the
# three statistics that need them are hidden while no valid limit is set
# (I1-D3, I1-D4). Estimation is limreg_fit() (R/limreg_fit.R), and the coefficient rows
# come from ols_terms() in R/ols_design.R, shared with the estimator so their
# keys cannot diverge (CLAUDE.md, hard rule 6). Notices, the shared rejection
# messages, syntax quoting and blank cells come from R/layer_common.R.
#
# The marginal effects (the owner, T3 approval): one table per statistic,
# shown when its checkbox is on, and a comparison table of the effects alone
# when two or more are on; only the ticked statistics are computed.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so each function here takes the analysis as `self`. Non-ASCII
# characters are written as escapes (\u03c3 is sigma, \u03c7 is chi, \u00b2
# is a superscript 2, \u2264 and \u2265 are less and greater than or equal,
# \u221a is the square root sign, \u2192 an arrow, \u221e infinity).

# The statistics of each model, in the order of the tables, with their
# checkbox options
limreg_layer_stats <- function(model) {
    if (model %in% c("tobit", "interval"))
        c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr")
    else
        c(xb = "meXb", e = "meE", pr = "mePr")
}

# The statistics whose checkboxes are on
limreg_layer_ticked <- function(self, model) {
    st <- limreg_layer_stats(model)
    names(st)[vapply(st, function(o) isTRUE(self$options[[o]]), logical(1))]
}

# The statistics whose tables are shown: those ticked, less, for interval
# regression, the three that need a limit while no valid limit is set
limreg_layer_shown <- function(self, model) {
    ticked <- limreg_layer_ticked(self, model)
    if (model == "interval" && !limreg_layer_me_valid(limreg_layer_limits(self$options, model)))
        ticked <- intersect(ticked, "xb")
    ticked
}

# The limits as set (NULL for a limit that is off); for interval regression
# the marginal effects' limits
limreg_layer_limits <- function(opts, model = "tobit") {
    if (model == "interval")
        return(list(lower = if (isTRUE(opts$meLowerOn)) opts$meLower, upper = if (isTRUE(opts$meUpperOn)) opts$meUpper))
    list(lower = if (isTRUE(opts$lowerOn)) opts$lower, upper = if (isTRUE(opts$upperOn)) opts$upper)
}

# Interval regression: whether the marginal effects' limits can be used, at
# least one set and, with both, in order (limreg_interval_limits())
limreg_layer_me_valid <- function(lim) {
    if (is.null(lim$lower) && is.null(lim$upper))
        return(FALSE)
    is.null(lim$lower) || is.null(lim$upper) || lim$lower < lim$upper
}

# Interval regression's Notice me_limits_none, also given by 1.2.0's plots
# (R/diag_layer.R)
limreg_layer_me_limits_text <- function(self) {
    .("Tick Lower limit, Upper limit or both under Marginal Effects to see the effects on E(y), E(y | a < y < b) and Pr(a < y < b).")
}

# A number in its shortest decimal form, for the limits in text
limreg_layer_num <- function(x) format(x, digits = 15)

# The condition "L < y < U", or "y > L" or "y < U" with one limit; star
# writes the latent y*
limreg_layer_cond <- function(self, dep, lim, star = FALSE) {
    y <- if (star) paste0(dep, "*") else dep
    if (!is.null(lim$lower) && !is.null(lim$upper))
        return(paste(limreg_layer_num(lim$lower), "<", y, "<", limreg_layer_num(lim$upper)))
    if (!is.null(lim$lower))
        return(paste(y, ">", limreg_layer_num(lim$lower)))
    if (!is.null(lim$upper))
        return(paste(y, "<", limreg_layer_num(lim$upper)))
    paste("a <", y, "< b")
}

# .init(): the rows from the variables and their levels alone (in jamovi
# .init() sees the columns and their levels but no rows), the titles, and
# every footnote that depends on options only
limreg_layer_init <- function(self, model) {
    opts <- self$options
    covs <- limreg_layer_vars(opts$covs)
    factors <- limreg_layer_vars(opts$factors)
    weighted <- !is.null(opts$weights)
    results <- self$results
    tobit <- model == "tobit"
    interval <- model == "interval"
    lim <- limreg_layer_limits(opts, model)
    # interval regression names its outcome y* and y (I1-D5); the conditions
    # use its limits only when they can be used
    dep <- if (interval) "y" else if (is.null(opts$dep)) .("y") else opts$dep
    valid <- !interval || limreg_layer_me_valid(lim)
    if (!valid)
        lim <- list()
    stats <- limreg_layer_stats(model)
    meTables <- lapply(names(stats), function(s) results[[stats[[s]]]])
    names(meTables) <- names(stats)

    # the engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3): with no
    # declared terms, 1.0.0's
    terms <- tl_coef_rows(self, covs, factors)
    for (i in seq_len(nrow(terms)))
        results$coefs$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))
    effects <- tl_effect_rows(self, covs, factors)
    for (table in meTables)
        tl_add_rows(table, effects)
    tl_add_rows(results$meCompare, effects)

    # The summary table
    if (interval) {
        bs <- results$boundSummary
        bs$addRow(rowKey = "exact", values = list(group = .("Exact value (lower = upper)")))
        bs$addRow(rowKey = "interval", values = list(group = .("Interval (both bounds)")))
        bs$addRow(rowKey = "no_lower", values = list(group = .("No lower bound")))
        bs$addRow(rowKey = "no_upper", values = list(group = .("No upper bound")))
        bs$getColumn("wpct")$setVisible(weighted)
        limreg_layer_init_brackets(self)
    } else if (tobit) {
        cs <- results$censSummary
        if (!is.null(lim$lower))
            cs$addRow(rowKey = "left", values = list(group = jmvcore::format(.("At or below {} (left-censored)"), limreg_layer_num(lim$lower))))
        cs$addRow(rowKey = "uncensored", values = list(group = .("Between the limits (uncensored)")))
        if (!is.null(lim$upper))
            cs$addRow(rowKey = "right", values = list(group = jmvcore::format(.("At or above {} (right-censored)"), limreg_layer_num(lim$upper))))
        cs$getColumn("wpct")$setVisible(weighted)
    } else {
        os <- results$outcomeSummary
        os$addRow(rowKey = "rows", values = list(sample = .("Rows used")))
        if (weighted)
            os$addRow(rowKey = "weighted", values = list(sample = .("Weighted")))
        os$getColumn("sample")$setVisible(weighted)
    }

    ciTitle <- jmvcore::format(.("{}% Confidence Interval"), opts$ciWidth)
    for (table in c(list(results$coefs, results$scale, results$predMargins, results$cme, results$cmeDiff,
                         results$turningPoints), unname(meTables))) {
        table$getColumn("lower")$setSuperTitle(ciTitle)
        table$getColumn("upper")$setSuperTitle(ciTitle)
    }

    # Model Fit (TD6; CONVENTIONS 4 and 5)
    fitTable <- results$modelFit
    oim <- opts$seType == "oim"
    fitTable$getColumn("ll")$setTitle(if (weighted) .("Log pseudolikelihood") else .("Log likelihood"))
    fitTable$getColumn("chi2")$setTitle(if (oim && !weighted) .("LR \u03c7\u00b2") else .("Wald \u03c7\u00b2"))
    if (weighted) {
        fitTable$getColumn("aic")$setVisible(FALSE)
        fitTable$getColumn("bic")$setVisible(FALSE)
    }

    results$scale$setRow(rowNo = 1, values = list(param = .("ln \u03c3")))
    results$scale$setRow(rowNo = 2, values = list(param = "\u03c3"))

    # The marginal-effects tables' titles, and the comparison table, shown
    # with two or more statistics ticked
    cond <- limreg_layer_cond(self, dep, lim)
    condStar <- limreg_layer_cond(self, dep, lim, star = TRUE)
    meTables$xb$setTitle(jmvcore::format(.("Marginal Effects on the Latent Mean, E({}*)"), dep))
    if (tobit || interval) {
        meTables$ystar$setTitle(jmvcore::format(.("Marginal Effects on the Observed Mean, E({})"), dep))
        meTables$e$setTitle(jmvcore::format(.("Marginal Effects on the Mean Between the Limits, E({} | {})"), dep, cond))
        meTables$pr$setTitle(jmvcore::format(.("Marginal Effects on the Probability Between the Limits, Pr({})"), cond))
    } else {
        meTables$e$setTitle(jmvcore::format(.("Marginal Effects on the Mean in the Truncated Population, E({} | {})"), dep, cond))
        meTables$pr$setTitle(jmvcore::format(.("Marginal Effects on the Probability of Being in the Sample, Pr({})"), condStar))
    }
    shown <- limreg_layer_shown(self, model)
    results$meCompare$setVisible(length(shown) >= 2)
    # Interval regression without a valid limit: the three statistics that
    # need one are hidden, with a Notice from .run() when one is ticked
    # (I1-D3, I1-D4)
    if (!valid) {
        for (s in c("ystar", "e", "pr")) {
            meTables[[s]]$setVisible(FALSE)
            results$meCompare$getColumn(s)$setVisible(FALSE)
        }
    }
    # With no predictors the tables have no rows: hidden, with a Notice from
    # .run()
    if (length(covs) + length(factors) == 0) {
        for (table in meTables)
            table$setVisible(FALSE)
        results$meCompare$setVisible(FALSE)
    }

    limreg_layer_notes(self, model)
    # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R)
    dl_init(self, "limreg")
}

# The footnotes that depend on the options only, set by .init()
limreg_layer_notes <- function(self, model) {
    opts <- self$options
    results <- self$results
    tobit <- model == "tobit"
    interval <- model == "interval"
    weighted <- !is.null(opts$weights)
    oim <- opts$seType == "oim"
    lim <- limreg_layer_limits(opts, model)
    dep <- if (interval) "y" else if (is.null(opts$dep)) .("y") else opts$dep
    valid <- !interval || limreg_layer_me_valid(lim)
    if (!valid)
        lim <- list()
    cond <- limreg_layer_cond(self, dep, lim)
    condStar <- limreg_layer_cond(self, dep, lim, star = TRUE)

    fitTable <- results$modelFit
    fitTable$setNote("test",
        if (oim && !weighted)
            .("Likelihood-ratio test of the slopes against the model with the intercept only, \u03c3 estimated again.")
        else
            .("Wald test of the slopes using the selected standard errors, \u03c7\u00b2 on the number of slopes."))
    if (weighted) {
        fitTable$setNote("pseudo", .("With probability weights the log likelihood is a log pseudolikelihood: it is not a true likelihood."))
        fitTable$setNote("icHidden", .("AIC and BIC are not shown with probability weights: they need a true likelihood."))
    } else {
        fitTable$setNote("ic", .("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients and \u03c3."))
    }
    if (opts$seType == "cluster")
        fitTable$setNote("clusters",
            .("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution."))

    if (interval) {
        limreg_layer_interval_notes(self)
    } else if (tobit) {
        cs <- results$censSummary
        cs$setNote("censored", .("A value at a limit is treated as censored there: the latent value could be anywhere at or beyond the limit."))
        if (weighted)
            cs$setNote("weighted", jmvcore::format(.("Weighted % weights each row by {} (probability weights)."), opts$weights))
    } else {
        os <- results$outcomeSummary
        os$setNote("sample",
            if (!is.null(lim$lower) && !is.null(lim$upper))
                jmvcore::format(.("The sample holds only units with {}: units outside the limits are not in the data."), cond)
            else if (!is.null(lim$lower))
                jmvcore::format(.("The sample holds only units with {} (no upper limit): units below the limit are not in the data."), cond)
            else
                jmvcore::format(.("The sample holds only units with {} (no lower limit): units above the limit are not in the data."), cond))
        if (weighted)
            os$setNote("weighted", jmvcore::format(.("The Weighted row weights each row by {} (probability weights); N, Minimum and Maximum are not weighted."), opts$weights))
    }

    results$coefs$setNote("model", limreg_layer_model_note(self, model, dep, lim))
    seNote <- limreg_layer_se_note(self)
    stats <- limreg_layer_stats(model)
    for (table in c(list(results$coefs, results$scale), lapply(unname(stats), function(o) results[[o]]), list(results$cme)))
        table$setNote("seType", seNote)
    results$scale$setNote("scale", .("\u03c3 is the standard deviation of e in the latent model. Its standard error is by the delta method, and its interval is exp() of ln \u03c3's."))

    typeNote <- if (opts$meType == "mem")
        .("The value at the means of the covariates and the proportions of each factor level of each covariate's derivative and each factor level's change from the reference level, with delta-method standard errors and z tests.")
    else
        .("The average over the rows of each covariate's derivative and each factor level's change from the reference level, with delta-method standard errors and z tests.")
    # with products, squares or transformations an effect is not one
    # coefficient (D3f-S1-31); a main-effects model keeps 1.0.0's footnote
    terms <- tl_declares_terms(self)
    statNote <- list(xb = if (terms)
            jmvcore::format(.("E({}*) = xb, so each effect is the derivative of xb, which combines the coefficients of every term containing the covariate."), dep)
        else
            jmvcore::format(.("E({}*) = xb, so these equal the coefficients."), dep))
    if (interval) {
        # the three statistics at the limits set under Marginal Effects; their
        # tables are hidden while no valid limit is set
        if (valid) {
            L <- if (!is.null(lim$lower)) limreg_layer_num(lim$lower)
            U <- if (!is.null(lim$upper)) limreg_layer_num(lim$upper)
            statNote$ystar <- if (!is.null(L) && !is.null(U))
                    jmvcore::format(.("E(y), where y is y* censored at the limits set under Marginal Effects: below {} counted as {}, above {} as {}."), L, L, U, U)
                else if (!is.null(L))
                    jmvcore::format(.("E(y), where y is y* censored at the limits set under Marginal Effects: below {} counted as {}."), L, L)
                else
                    jmvcore::format(.("E(y), where y is y* censored at the limits set under Marginal Effects: above {} counted as {}."), U, U)
            statNote$e <- jmvcore::format(.("E(y | {}), the mean of y* within the limits set under Marginal Effects."), cond)
            statNote$pr <- jmvcore::format(.("Pr({}), the chance that y* lies within the limits set under Marginal Effects."), cond)
        }
    } else if (tobit) {
        statNote$ystar <- jmvcore::format(.("E({}), with censored values counted at their limits."), dep)
        statNote$e <- jmvcore::format(.("E({} | {}), the mean among the uncensored."), dep, cond)
        statNote$pr <- jmvcore::format(.("Pr({}), the chance of being uncensored."), cond)
    } else {
        statNote$e <- jmvcore::format(.("E({} | {}), the mean among units like those sampled."), dep, cond)
        statNote$pr <- jmvcore::format(.("Pr({}), the chance that a unit is in the sample."), condStar)
    }
    for (s in names(stats)) {
        table <- results[[stats[[s]]]]
        table$setNote("type", typeNote)
        if (!is.null(statNote[[s]]))
            table$setNote("statistic", statNote[[s]])
        if (interval && s != "xb" && valid)
            table$setNote("limits", .("The limits are those set under Marginal Effects, not the bounds of the data: each row's bounds describe what is known about that row, not a limit on y*."))
    }
    results$meCompare$setNote("differ",
        if (terms && interval)
            .("One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with xb; the other effects respond less, because only part of the distribution lies within the limits you set, and each is in its own units. The standard errors and tests are in each statistic's table.")
        else if (terms && tobit)
            .("One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with xb; the other effects respond less, because only part of the distribution lies between the limits, and each is in its own units. The standard errors and tests are in each statistic's table.")
        else if (terms)
            .("One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with xb; the other effects respond less, because the sample holds only part of the distribution, and each is in its own units. The standard errors and tests are in each statistic's table.")
        else if (interval)
            .("One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with the coefficient; the other effects respond less, because only part of the distribution lies within the limits you set, and each is in its own units. The standard errors and tests are in each statistic's table.")
        else if (tobit)
            .("One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with the coefficient; the other effects respond less, because only part of the distribution lies between the limits, and each is in its own units. The standard errors and tests are in each statistic's table.")
        else
            .("One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with the coefficient; the other effects respond less, because the sample holds only part of the distribution, and each is in its own units. The standard errors and tests are in each statistic's table."))
    results$meCompare$setNote("type",
        if (opts$meType == "mem") .("Marginal effects at the means.") else .("Average marginal effects."))
}

# A variable's name, or a stand-in while its box is empty
limreg_layer_name <- function(name, otherwise) if (is.null(name)) otherwise else name

# Interval regression in bracket mode: the Brackets table's rows from the cut
# points and the open ends, which are options, so that the rows are there
# before the fit; cut points that cannot be read leave the table empty (.run()
# rejects them). The Label column is shown for a code whose levels have
# labels (a jamovi integer variable), which .init() can see with zero rows
limreg_layer_init_brackets <- function(self) {
    opts <- self$options
    if (opts$boundsMode != "brackets")
        return()
    table <- self$results$brackets
    table$getColumn("wpct")$setVisible(!is.null(opts$weights))
    code <- if (is.null(opts$bracketCode)) NULL else self$data[[opts$bracketCode]]
    values <- attr(code, "values")
    table$getColumn("label")$setVisible(is.factor(code) && is.numeric(values) && length(values) == nlevels(code) &&
                                            any(levels(code) != as.character(values)))
    cuts <- tryCatch(limreg_parse_cuts(opts$cutPoints), raidermetrics_reject = function(e) NULL)
    if (is.null(cuts))
        return()
    ends <- limreg_bracket_limits(cuts, isTRUE(opts$bracketLowOpen), isTRUE(opts$bracketHighOpen))
    for (j in seq_along(ends$lower)) {
        table$addRow(rowKey = as.character(j), values = list(lower = blank_cell(ends$lower[j]),
                                                            upper = blank_cell(ends$upper[j])))
    }
}

# Interval regression: the footnotes of the Bound Summary and the Brackets
# table, which depend on the options only
limreg_layer_interval_notes <- function(self) {
    opts <- self$options
    results <- self$results
    brackets <- opts$boundsMode == "brackets"
    code <- limreg_layer_name(opts$bracketCode, .("the bracket code"))
    bs <- results$boundSummary
    bs$setNote("bounds",
        if (brackets)
            jmvcore::format(.("Each row's y* lies within its bracket of {}; rows with the code missing are left out."), code)
        else
            jmvcore::format(.("Each row's y* lies between {} and {}; a missing bound means no bound on that side, and rows with both bounds missing are left out."),
                limreg_layer_name(opts$lowerBound, .("the lower bound")), limreg_layer_name(opts$upperBound, .("the upper bound"))))
    weightedNote <- if (!is.null(opts$weights))
        jmvcore::format(.("Weighted % weights each row by {} (probability weights)."), opts$weights)
    if (!is.null(weightedNote))
        bs$setNote("weighted", weightedNote)
    if (brackets) {
        bt <- results$brackets
        open <- isTRUE(opts$bracketLowOpen) || isTRUE(opts$bracketHighOpen)
        bt$setNote("order", paste(c(
            jmvcore::format(.("Each value of {} is one bracket, taken in increasing order of the codes, or for a text variable in the order of its levels, so that the first is the lowest bracket."), code),
            if (open) .("A blank Lower or Upper means no bound on that side."),
            .("Check that the order matches the brackets.")), collapse = " "))
        if (!is.null(weightedNote))
            bt$setNote("weighted", weightedNote)
    }
}

# The model footnote of the coefficient table: only the clauses for the
# limits set
limreg_layer_model_note <- function(self, model, dep, lim) {
    if (model == "interval") {
        opts <- self$options
        known <- if (opts$boundsMode == "brackets")
                jmvcore::format(.("Each row's y* is known only to lie within the bracket that its value of {} gives."),
                    limreg_layer_name(opts$bracketCode, .("the bracket code")))
            else
                jmvcore::format(.("Each row's y* is known only to lie between {} and {} (an exact value when they are equal)."),
                    limreg_layer_name(opts$lowerBound, .("the lower bound")), limreg_layer_name(opts$upperBound, .("the upper bound")))
        return(paste(.("y* = xb + e, with e normal, mean 0 and standard deviation \u03c3."), known, .("The coefficients are effects on y*.")))
    }
    if (model == "truncated")
        return(jmvcore::format(
            .("{}* = xb + e, with e normal, mean 0 and standard deviation \u03c3, in the whole population; a unit is in the sample only if {}. The coefficients are effects on {}* in the whole population."),
            dep, limreg_layer_cond(self, dep, lim, star = TRUE), dep))
    L <- if (!is.null(lim$lower)) limreg_layer_num(lim$lower)
    U <- if (!is.null(lim$upper)) limreg_layer_num(lim$upper)
    rule <- if (!is.null(L) && !is.null(U))
        jmvcore::format(.("{} = {} when {}* \u2264 {}, {} when {}* \u2265 {}, and {}* otherwise."), dep, L, dep, L, U, dep, U, dep)
    else if (!is.null(L))
        jmvcore::format(.("{} = {} when {}* \u2264 {}, and {}* otherwise."), dep, L, dep, L, dep)
    else if (!is.null(U))
        jmvcore::format(.("{} = {} when {}* \u2265 {}, and {}* otherwise."), dep, U, dep, U, dep)
    else
        ""
    paste(jmvcore::format(.("{}* = xb + e, with e normal, mean 0 and standard deviation \u03c3."), dep), rule,
          jmvcore::format(.("The coefficients are effects on the latent {}*; Marginal Effects gives the effects on {} itself."), dep, dep))
}

# The footnote on the standard errors (TOBIT_SPEC.md, Section 3, "SE
# footnotes")
limreg_layer_se_note <- function(self) {
    opts <- self$options
    note <- switch(opts$seType,
        oim = .("Model-based standard errors, from the observed information of the coefficients and ln \u03c3 together. They assume that the model holds: e normal with a constant variance. z tests and normal-based confidence intervals."),
        robust = .("Robust standard errors, with the small-sample adjustment n/(n - 1). They do not need the variance to be right, but the estimates themselves need the normal model with a constant variance: if it fails, the coefficients are biased whichever standard errors are chosen. They assume independent observations; for grouped observations choose Clustered. z tests and normal-based confidence intervals."),
        cluster = jmvcore::format(
            .("Cluster-robust standard errors by {}, with the adjustment G/(G - 1). They allow correlation within clusters but assume independent clusters, and, like robust standard errors, they do not correct the estimates if the normal model fails. z tests and normal-based confidence intervals."),
            if (is.null(opts$cluster)) .("the cluster variable") else opts$cluster))
    if (is.null(opts$weights))
        return(note)
    paste(note, jmvcore::format(.("Estimates are weighted by {} (probability weights)."), opts$weights))
}

# .run(): the fit, then every table and Notice. weightsStatus is the
# analysis's private$.weightsStatus (data_weights_ignored(), layer_common.R)
limreg_layer_run <- function(self, model, weightsStatus) {
    opts <- self$options
    interval <- model == "interval"
    # Interval regression's outcome: both bound variables, or in bracket mode
    # the code (I1-D13); .run() returns quietly while they are unassigned
    if (interval) {
        brackets <- opts$boundsMode == "brackets"
        if (brackets && is.null(opts$bracketCode))
            return()
        if (!brackets && (is.null(opts$lowerBound) || is.null(opts$upperBound)))
            return()
        dep <- NULL
        bounds <- if (brackets) character(0) else unique(c(opts$lowerBound, opts$upperBound))
    } else {
        dep <- opts$dep
        if (is.null(dep))
            return()
        bounds <- dep
    }
    covs <- limreg_layer_vars(opts$covs)
    factors <- limreg_layer_vars(opts$factors)
    seType <- opts$seType
    cluster <- if (seType == "cluster") opts$cluster else NULL
    weights <- opts$weights
    results <- self$results
    tobit <- model == "tobit"
    lim <- limreg_layer_limits(opts, model)
    stats <- limreg_layer_stats(model)
    ticked <- limreg_layer_ticked(self, model)

    # The outcome (the bounds), covariates and weight to numbers before
    # listwise deletion (in limreg_fit), as in fracreg.b.R: a Nominal or
    # Ordinal outcome is used by its numeric codes, with a Notice; one that
    # toNumeric() cannot convert stays a factor, and limreg_fit() rejects it.
    # A bracket code is left as it is: its levels are the brackets
    data <- self$data
    coded <- bounds[vapply(bounds, function(v) is.factor(data[[v]]), logical(1))]
    for (v in unique(c(bounds, covs, weights)))
        data[[v]] <- jmvcore::toNumeric(data[[v]])
    coded <- coded[vapply(coded, function(v) is.numeric(data[[v]]), logical(1))]

    fit <- tryCatch(
        if (interval)
            tl_with_terms(self, limreg_fit, data, NULL, covs, factors, model = model, lower = lim$lower, upper = lim$upper,
                       seType = seType, cluster = cluster, weights = weights, ciWidth = opts$ciWidth, marginStats = ticked,
                       predMargins = isTRUE(opts$predMargins),
                       lowerBound = if (!brackets) opts$lowerBound, upperBound = if (!brackets) opts$upperBound,
                       bracketCode = if (brackets) opts$bracketCode, cutPoints = if (brackets) opts$cutPoints,
                       bracketLowOpen = isTRUE(opts$bracketLowOpen), bracketHighOpen = isTRUE(opts$bracketHighOpen))
        else
            tl_with_terms(self, limreg_fit, data, dep, covs, factors, model = model, lower = lim$lower, upper = lim$upper,
                          seType = seType, cluster = cluster, weights = weights, ciWidth = opts$ciWidth, marginStats = ticked,
                          predMargins = isTRUE(opts$predMargins)),
        raidermetrics_reject = function(e) e)
    if (inherits(fit, "raidermetrics_reject"))
        limreg_layer_reject(self, fit, dep, model)

    count <- 0
    notice <- function(type, content) {
        count <<- count + 1
        layer_notice(self, count, type, content)
    }
    if (data_weights_ignored(weightsStatus))
        notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
    if (seType != "cluster" && !is.null(opts$cluster))
        notice(jmvcore::NoticeType$INFO,
            jmvcore::format(.("{} is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it."), opts$cluster))
    if (interval) {
        limreg_layer_interval_notices(self, coded, notice)
    } else if (length(coded) > 0) {
        notice(jmvcore::NoticeType$INFO,
            jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable."), dep))
    }

    f <- fit$fit
    noTest <- f$chi2_type == "LR" && is.na(f$ll0)
    results$modelFit$setRow(rowNo = 1, values = list(
        n = f$n, ll = f$ll, aic = blank_cell(f$aic), bic = blank_cell(f$bic), chi2 = blank_cell(f$chi2),
        df = if (noTest) "" else f$chi2_df, p = blank_cell(f$chi2_p), nclust = blank_cell(f$n_clusters)))
    if (f$weighted)
        results$modelFit$setNote("sumWeights",
            jmvcore::format(.("Sum of weights: {}."), format(f$sum_w, digits = 7, big.mark = ",")), init = FALSE)

    limreg_layer_fill_summary(self, fit, model)
    limreg_layer_fill_terms(self, results$coefs, fit$coefs, dep)
    refs <- f$reference_levels
    for (v in names(refs)) {
        results$coefs$setNote(paste0("reference", match(v, names(refs))),
            jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
    }
    sc <- fit$scale
    for (i in 1:2) {
        results$scale$setRow(rowNo = i, values = list(est = sc$estimate[i], se = sc$se[i], lower = sc$lower[i],
                                                      upper = sc$upper[i]))
    }
    type <- opts$meType
    # the statistics computed: those ticked, less, for interval regression,
    # those left out for want of a valid limit
    shown <- intersect(ticked, names(fit$margins))
    for (s in shown)
        limreg_layer_fill_terms(self, results[[stats[[s]]]], fit$margins[[s]][[type]], dep)
    if (length(shown) >= 2) {
        for (s in shown) {
            tab <- fit$margins[[s]][[type]]
            for (i in seq_len(nrow(tab))) {
                results$meCompare$setRow(rowKey = tab$key[i], values = setNames(
                    list(if (tab$omitted[i]) "" else tab$estimate[i]), s))
            }
        }
    }

    # 1.1.0's tables and footnotes (INTERACTIONS_SPEC.md, Section 6.3), with
    # the statistic of each row in the Scale column, written as the
    # marginal-effects tables' titles write it
    scaleOf <- limreg_layer_scale_labels(self, model, dep, lim)
    meShown <- lapply(unname(stats[shown]), function(o) results[[o]])
    tl_effect_notes(self, if (type == "ame") meShown else list(), if (type == "mem") meShown else list())
    limreg_layer_fill_pm(self, fit, shown, scaleOf, dep, notice)
    tl_fill_cme(self, fit, results$cme, results$cmeDiff, eqLabel = function(eq) scaleOf[[eq]],
                scaleWord = .("the statistic of each row"))
    tl_fill_tp(self, fit, results$turningPoints)
    tl_fill_tests(self, fit, results$termTests, "terms")
    tl_fill_tests(self, fit, results$varTests, "variables")
    limreg_layer_fill_notes(self, fit, dep, model, notice)
    if (length(covs) + length(factors) == 0)
        layer_empty_table(c(lapply(unname(stats), function(o) results[[o]]), list(results$meCompare)),
            c(vapply(unname(stats), function(o) isTRUE(opts[[o]]), logical(1)), FALSE),
            layer_no_predictors_text(self), notice)
    # 1.2.0: the tests, elasticities and plots (R/diag_layer.R); the
    # elasticities of the statistics shown, the plots' statistic any of the
    # model's but, in interval regression without a valid limit, the latent
    # mean only
    codes <- vapply(fit$notes, function(x) x$code, character(1))
    valid <- model != "interval" || limreg_layer_me_valid(lim)
    args <- if (interval)
        list(dep = NULL, covs = covs, factors = factors, model = model, lower = lim$lower, upper = lim$upper, seType = seType,
             cluster = cluster, weights = weights, lowerBound = if (!brackets) opts$lowerBound,
             upperBound = if (!brackets) opts$upperBound, bracketCode = if (brackets) opts$bracketCode,
             cutPoints = if (brackets) opts$cutPoints, bracketLowOpen = isTRUE(opts$bracketLowOpen),
             bracketHighOpen = isTRUE(opts$bracketHighOpen), modelTerms = tl_model_terms(self), transforms = tl_transforms(self))
    else
        list(dep = dep, covs = covs, factors = factors, model = model, lower = lim$lower, upper = lim$upper, seType = seType,
             cluster = cluster, weights = weights, modelTerms = tl_model_terms(self), transforms = tl_transforms(self))
    dl_run(self, "limreg", fit, data, args, notice,
           list(depName = if (interval) "y" else dep, stats = intersect(shown, names(stats)), plotLabels = scaleOf,
                validStats = if (valid) NULL else "xb", limitsNoticed = "me_limits_none" %in% codes))
}

# The censoring summary (Tobit) or the outcome summary (truncated), in the
# rows .init() made
limreg_layer_fill_summary <- function(self, fit, model) {
    sm <- fit$summary
    if (model == "interval") {
        bs <- self$results$boundSummary
        for (i in seq_len(nrow(sm))) {
            bs$setRow(rowKey = sm$group[i], values = list(n = sm$n[i], pct = sm$percent[i],
                                                         wpct = blank_cell(sm$w_percent[i])))
        }
        br <- fit$brackets
        if (!is.null(br)) {
            bt <- self$results$brackets
            # a label is shown only where it is not the code itself (a jamovi
            # integer variable's levels are its codes unless relabeled)
            labelled <- !is.na(br$label) & br$label != br$code
            for (i in seq_len(nrow(br))) {
                key <- as.character(br$bracket[i])
                values <- list(code = br$code[i], label = if (labelled[i]) br$label[i] else "",
                               lower = blank_cell(br$lower[i]), upper = blank_cell(br$upper[i]),
                               n = br$n[i], pct = br$percent[i], wpct = blank_cell(br$w_percent[i]))
                if (key %in% unlist(bt$rowKeys))
                    bt$setRow(rowKey = key, values = values)
                else
                    bt$addRow(rowKey = key, values = values)
            }
            bt$getColumn("label")$setVisible(any(labelled))
        }
    } else if (model == "tobit") {
        cs <- self$results$censSummary
        for (i in seq_len(nrow(sm))) {
            cs$setRow(rowKey = sm$group[i], values = list(n = sm$n[i], pct = sm$percent[i],
                                                         wpct = blank_cell(sm$w_percent[i])))
        }
    } else {
        os <- self$results$outcomeSummary
        os$setRow(rowKey = "rows", values = list(n = sm$n, mean = sm$mean, sd = sm$sd, min = sm$min, max = sm$max))
        if (fit$fit$weighted)
            os$setRow(rowKey = "weighted", values = list(n = "", mean = sm$w_mean, sd = sm$w_sd, min = "", max = ""))
    }
}

# Fill a table of terms from one of limreg_fit()'s tables, by key. setRow()
# skips values with no column
limreg_layer_fill_terms <- function(self, table, tab, dep) {
    for (i in seq_len(nrow(tab))) {
        key <- tab$key[i]
        if (tab$omitted[i]) {
            table$setRow(rowKey = key, values = list(est = .("omitted"), se = NA, z = NA, p = NA, lower = NA, upper = NA))
            table$addFootnote(rowKey = key, col = "est", limreg_layer_omit_reason(self, tab$omit_reason[i], dep))
        } else {
            table$setRow(rowKey = key, values = list(
                est = tab$estimate[i], se = blank_cell(tab$se[i]), z = blank_cell(tab$z[i]),
                p = blank_cell(tab$p[i]), lower = blank_cell(tab$lower[i]), upper = blank_cell(tab$upper[i])))
            layer_se_zero_note(self, table, key, tab$estimate[i], tab$se[i], tab$z[i])
        }
    }
}

limreg_layer_omit_reason <- function(self, reason, dep) {
    switch(reason,
        collinear = .("Omitted because of perfect collinearity with earlier terms."),
        absent = .("Omitted: this level has no observations in the estimation sample."),
        reference = .("Omitted: this level is the reference level, because the first level is not in the estimation sample."),
        at_limit = jmvcore::format(.("Omitted: every row at this level has '{}' at the same limit, so its coefficient would be infinite. The level and its rows were left out."), dep),
        open = .("Omitted: every row at this level is open on the same side (no lower bound, or no upper bound), so its coefficient would be infinite. The level and its rows were left out."),
        {
            text <- tl_omit_text(self, reason)
            if (is.null(text)) .("Omitted.") else text
        })
}

# The text of each statistic in a Scale column: the formula of its
# marginal-effects table's title (limreg_layer_init())
limreg_layer_scale_labels <- function(self, model, dep, lim) {
    interval <- model == "interval"
    y <- if (interval) "y" else dep
    if (interval && !limreg_layer_me_valid(lim))
        lim <- list()
    cond <- limreg_layer_cond(self, y, lim)
    out <- list(xb = paste0("E(", y, "*)"), ystar = paste0("E(", y, ")"), e = paste0("E(", y, " | ", cond, ")"),
                pr = paste0("Pr(", cond, ")"))
    if (model == "truncated")
        out$pr <- paste0("Pr(", limreg_layer_cond(self, y, lim, star = TRUE), ")")
    out
}

# The Predictive Margins table (INTERACTIONS_SPEC.md, Section 10.6, X4
# decision 2 (c)): for each statistic shown, each level of each factor of the
# model, the statistic in the Scale column. Hidden when it has no rows, with
# an INFO Notice (Section 6.3): no statistic ticked, or no factors
limreg_layer_fill_pm <- function(self, fit, shown, scaleOf, dep, notice) {
    table <- self$results$predMargins
    if (!isTRUE(self$options$predMargins))
        return(invisible())
    if (length(shown) == 0) {
        layer_empty_table(table, TRUE,
            .("Predictive margins are computed for the statistics ticked under Marginal Effects. Tick at least one to see them."),
            notice)
        return(invisible())
    }
    n <- 0
    for (s in shown) {
        tab <- fit$margins[[s]]$pred_margins
        for (i in seq_len(if (is.null(tab)) 0 else nrow(tab))) {
            key <- paste(s, tab$key[i], sep = "|")
            values <- list(term = tab$label[i], eq = scaleOf[[s]])
            if (tab$omitted[i]) {
                table$addRow(rowKey = key, values = c(values, list(est = NA, se = NA, stat = NA, p = NA, lower = NA, upper = NA)))
                table$addFootnote(rowKey = key, col = "est", limreg_layer_omit_reason(self, tab$omit_reason[i], dep))
            } else {
                table$addRow(rowKey = key, values = c(values, list(est = tab$estimate[i], se = blank_cell(tab$se[i]),
                    stat = blank_cell(tab$z[i]), p = blank_cell(tab$p[i]), lower = blank_cell(tab$lower[i]),
                    upper = blank_cell(tab$upper[i]))))
            }
            n <- n + 1
        }
    }
    if (n == 0)
        layer_empty_table(table, TRUE, layer_no_factors_text(self), notice)
}

# The Notices and run-time footnotes of limreg_fit()'s notes, in order
limreg_layer_fill_notes <- function(self, fit, dep, model, notice) {
    labelOf <- function(keys) paste(fit$coefs$label[match(keys, fit$coefs$key)], collapse = ", ")
    codes <- vapply(fit$notes, function(x) x$code, character(1))
    atLimit <- fit$notes[codes %in% c("level_at_limit", "level_open")]
    for (note in fit$notes) {
        d <- note$data
        terms <- tl_notice(self, note$code, d, fit)
        if (identical(terms, "footnote"))
            next
        if (!is.null(terms)) {
            notice(terms[[1]], terms[[2]])
            next
        }
        shared <- layer_shared_notice(self, note$code, d, labelOf)
        if (!is.null(shared)) {
            notice(shared[[1]], shared[[2]])
            next
        }
        switch(note$code,
            level_at_limit = {
                where <- if (d$limit == "lower")
                    jmvcore::format(.("the lower limit {}"), limreg_layer_num(d$value))
                else
                    jmvcore::format(.("the upper limit {}"), limreg_layer_num(d$value))
                notice(jmvcore::NoticeType$WARNING,
                    if (d$n == 1 && d$limit == "lower")
                        jmvcore::format(.("{} = {}: its only row has '{}' at {}, so its coefficient would be minus infinity. The level and its row were left out."),
                            d$factor, d$level, dep, where)
                    else if (d$n == 1)
                        jmvcore::format(.("{} = {}: its only row has '{}' at {}, so its coefficient would be plus infinity. The level and its row were left out."),
                            d$factor, d$level, dep, where)
                    else if (d$limit == "lower")
                        jmvcore::format(.("{} = {}: all {} of its rows have '{}' at {}, so its coefficient would be minus infinity. The level and its {} rows were left out."),
                            d$factor, d$level, d$n, dep, where, d$n)
                    else
                        jmvcore::format(.("{} = {}: all {} of its rows have '{}' at {}, so its coefficient would be plus infinity. The level and its {} rows were left out."),
                            d$factor, d$level, d$n, dep, where, d$n))
            },
            level_open = {
                lower <- d$side == "no_lower"
                notice(jmvcore::NoticeType$WARNING,
                    if (d$n == 1 && lower)
                        jmvcore::format(.("{} = {}: its only row has no lower bound, so its coefficient would be minus infinity. The level and its row were left out."),
                            d$factor, d$level)
                    else if (d$n == 1)
                        jmvcore::format(.("{} = {}: its only row has no upper bound, so its coefficient would be plus infinity. The level and its row were left out."),
                            d$factor, d$level)
                    else if (lower)
                        jmvcore::format(.("{} = {}: all {} of its rows have no lower bound, so its coefficient would be minus infinity. The level and its {} rows were left out."),
                            d$factor, d$level, d$n, d$n)
                    else
                        jmvcore::format(.("{} = {}: all {} of its rows have no upper bound, so its coefficient would be plus infinity. The level and its {} rows were left out."),
                            d$factor, d$level, d$n, d$n))
            },
            reference_changed = {
                first <- ols_factor_levels(self$data, d$factor)[[1]][1]
                drop <- Filter(function(p) identical(p$data$factor, d$factor) && identical(p$data$level, first), atLimit)
                notice(jmvcore::NoticeType$INFO,
                    if (length(drop) > 0 && drop[[1]]$code == "level_open" && drop[[1]]$data$side == "no_lower")
                        jmvcore::format(.("The first level of {} was left out because none of its rows has a lower bound, so {} is the reference level."), d$factor, d$level)
                    else if (length(drop) > 0 && drop[[1]]$code == "level_open")
                        jmvcore::format(.("The first level of {} was left out because none of its rows has an upper bound, so {} is the reference level."), d$factor, d$level)
                    else if (length(drop) > 0)
                        jmvcore::format(.("The first level of {} was left out because all of its rows have '{}' at the same limit, so {} is the reference level."), d$factor, dep, d$level)
                    else
                        jmvcore::format(.("The first level of {} has no observations in the estimation sample, so {} is the reference level."), d$factor, d$level))
            },
            all_exact = notice(jmvcore::NoticeType$INFO,
                .("Every row has an exact value (the lower bound equals the upper), so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of \u03c3, so the Model-based standard errors are smaller than the Classical standard errors of ordinary least squares by the factor \u221a((n - k)/n).")),
            me_limits_none = notice(jmvcore::NoticeType$INFO, limreg_layer_me_limits_text(self)),
            me_limits_order = notice(jmvcore::NoticeType$WARNING,
                jmvcore::format(.("Under Marginal Effects, the lower limit ({}) must be below the upper limit ({}), so the effects on E(y), E(y | a < y < b) and Pr(a < y < b) are not shown."),
                    limreg_layer_num(d$lower), limreg_layer_num(d$upper))),
            bracket_text_order = notice(jmvcore::NoticeType$WARNING,
                jmvcore::format(.("'{}' is a text variable. Text levels are sorted alphabetically when data are imported, so the brackets follow that order unless it was changed in the variable's setup. Check the order in the Brackets table."),
                    d$variable)),
            no_censored = notice(jmvcore::NoticeType$INFO,
                jmvcore::format(.("No observation of '{}' is at a censoring limit, so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of \u03c3, so the Model-based standard errors are smaller than the Classical standard errors of ordinary least squares by the factor \u221a((n - k)/n). If units beyond the limit are missing from the data, rather than recorded at it, use truncated regression."), dep)),
            heavy_truncation = notice(jmvcore::NoticeType$WARNING,
                jmvcore::format(.("The fitted model puts on average only {}% of the population within the truncation limits. With so little of the distribution observed, the estimates are imprecise and depend heavily on the normal model."),
                    sprintf("%.1f", d$percent))),
            few_clusters = notice(jmvcore::NoticeType$WARNING,
                jmvcore::format(.("There are only {} clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."), d$G)),
            no_slopes = self$results$modelFit$setNote("noSlopes",
                .("With no predictors there is no slope coefficient to test."), init = FALSE),
            ll0_no_maximum = self$results$modelFit$setNote("ll0",
                .("The model with the intercept only has no maximum here, so the likelihood-ratio test cannot be computed."), init = FALSE),
            ll0_not_converged = self$results$modelFit$setNote("ll0",
                .("The model with the intercept only could not be fitted precisely enough (its maximum lies very close to \u03c3 \u2192 \u221e), so the likelihood-ratio test cannot be computed."), init = FALSE),
            wald_unavailable_rank = self$results$modelFit$setNote("waldUnavailable",
                if (self$options$seType == "cluster")
                    jmvcore::format(.("The Wald test is not available: with {} clusters the clustered variance matrix has rank {}, less than the {} coefficients, so the slopes cannot be tested jointly."),
                        fit$fit$n_clusters, d$rank, d$k)
                else
                    .("The Wald test is not available because the robust variance matrix is not of full rank."),
                init = FALSE)
        )
    }
}

# Interval regression's Notices about its outcome boxes: a box of the mode
# not chosen holds a variable, which is not used (a variable box cannot be
# disabled; CLAUDE.md, "YAML"), and a bound set to Nominal or Ordinal, used
# by its numeric codes (coded, the bound variables converted)
limreg_layer_interval_notices <- function(self, coded, notice) {
    opts <- self$options
    if (opts$boundsMode == "brackets") {
        lo <- opts$lowerBound
        hi <- opts$upperBound
        if (!is.null(lo) && !is.null(hi))
            notice(jmvcore::NoticeType$INFO,
                jmvcore::format(.("{} and {} are in the Lower Bound and Upper Bound boxes but are not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use them."), lo, hi))
        else if (!is.null(lo))
            notice(jmvcore::NoticeType$INFO,
                jmvcore::format(.("{} is in the Lower Bound box but is not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use it."), lo))
        else if (!is.null(hi))
            notice(jmvcore::NoticeType$INFO,
                jmvcore::format(.("{} is in the Upper Bound box but is not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use it."), hi))
        return(invisible(NULL))
    }
    if (!is.null(opts$bracketCode))
        notice(jmvcore::NoticeType$INFO,
            jmvcore::format(.("{} is in the Bracket Code box but is not used, because the outcome is entered as bounds in two variables. Choose Bracket codes with cut points to use it."), opts$bracketCode))
    for (v in coded) {
        notice(jmvcore::NoticeType$INFO,
            if (identical(v, opts$lowerBound) && identical(v, opts$upperBound))
                jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as both bounds."), v)
            else if (identical(v, opts$lowerBound))
                jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the lower bound."), v)
            else
                jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the upper bound."), v))
    }
}

# Map a rejection code to a translated message and stop with it
limreg_layer_reject <- function(self, err, dep, model) {
    d <- err$data
    value <- function(x) format(x, digits = 7)
    num <- limreg_layer_num
    tobit <- model == "tobit"
    termList <- function(x) if (length(x) <= 1) x else
        jmvcore::format(.("{} and {}"), paste(x[-length(x)], collapse = ", "), x[length(x)])
    message <- layer_reject_message(self, err$code, d)
    if (is.null(message) && model == "interval")
        message <- limreg_layer_reject_interval(self, err$code, d, termList)
    if (is.null(message)) {
        message <- switch(err$code,
            limits_none = if (tobit)
                    .("Set a lower limit, an upper limit or both. Without a limit nothing is censored, and the model is linear regression.")
                else
                    .("Set a lower truncation limit, an upper one or both. Without a limit the model is linear regression."),
            limits_order = jmvcore::format(.("The lower limit ({}) must be below the upper limit ({})."), num(d$lower), num(d$upper)),
            dep_not_numeric = jmvcore::format(.("The dependent variable '{}' must be numeric."), dep),
            dep_constant = jmvcore::format(.("The dependent variable '{}' takes only one value in the rows used, so the model cannot be estimated."), dep),
            dep_beyond_limit = {
                below <- if (d$n_below == 1)
                        jmvcore::format(.("1 value of '{}' is below the lower limit {} ({})."), dep, num(d$lower), value(d$min))
                    else if (d$n_below > 1)
                        jmvcore::format(.("{} values of '{}' are below the lower limit {} (the smallest is {})."), d$n_below, dep, num(d$lower), value(d$min))
                above <- if (d$n_above == 1)
                        jmvcore::format(.("1 value of '{}' is above the upper limit {} ({})."), dep, num(d$upper), value(d$max))
                    else if (d$n_above > 1)
                        jmvcore::format(.("{} values of '{}' are above the upper limit {} (the largest is {})."), d$n_above, dep, num(d$upper), value(d$max))
                paste(c(below, above, .("In censored data a value beyond a limit is recorded at the limit, so check the limit.")), collapse = " ")
            },
            no_uncensored = jmvcore::format(.("Every observation of '{}' is at a censoring limit, so the model cannot be estimated: no value between the limits is observed."), dep),
            separation_split = {
                at <- c()
                if (d$n_lower > 0)
                    at <- c(at, jmvcore::format(
                        if (d$side_lower == "above") .("all {} rows with {} above {} are at the lower limit") else .("all {} rows with {} below {} are at the lower limit"),
                        d$n_lower, d$variable, value(d$value)))
                if (d$n_upper > 0)
                    at <- c(at, jmvcore::format(
                        if (d$side_upper == "above") .("all {} rows with {} above {} are at the upper limit") else .("all {} rows with {} below {} are at the upper limit"),
                        d$n_upper, d$variable, value(d$value)))
                jmvcore::format(.("{} predicts censoring of '{}' perfectly: every uncensored row has {} = {}, and {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                    d$variable, dep, d$variable, value(d$value), termList(at), d$variable)
            },
            separation_combination = jmvcore::format(
                .("A combination of {} is the same for every uncensored row and moves {} censored rows toward their limits only, so the coefficients would be infinite. Remove one or more of these predictors."),
                termList(d$labels), d$n),
            perfect_fit = jmvcore::format(.("The values of '{}' between the limits are an exact linear function of the predictors, so \u03c3 would be 0 and the model cannot be estimated."), dep),
            dep_beyond_truncation = {
                parts <- c(if (d$n_lower > 0) jmvcore::format(.("{} at or below {}"), d$n_lower, num(d$lower)),
                           if (d$n_upper > 0) jmvcore::format(.("{} at or above {}"), d$n_upper, num(d$upper)))
                paste(
                    if (d$n == 1)
                        jmvcore::format(.("1 observation has a value of '{}' at or beyond a truncation limit ({})."), dep, paste(parts, collapse = ", "))
                    else
                        jmvcore::format(.("{} observations have values of '{}' at or beyond a truncation limit ({})."), d$n, dep, paste(parts, collapse = ", ")),
                    .("A truncated sample cannot contain them. If those values were recorded at the limit, the data are censored: use Tobit Regression."))
            },
            truncated_no_maximum = jmvcore::format(.("The values of '{}' are more spread out than a truncated normal distribution allows, so the likelihood has no maximum (\u03c3 grows without bound) and the model cannot be estimated."), dep),
            information_singular = .("The maximum exists, but its standard errors cannot be computed: the information matrix is singular at the estimate."),
            maximum_near_boundary = jmvcore::format(
                .("The likelihood has a maximum, but it lies close to the boundary \u03c3 \u2192 \u221e (\u03c3 about {} times the standard deviation of '{}'), and the estimates did not converge to the required precision after {} iterations. The values of '{}' are almost as spread out as a truncated normal distribution allows, so the estimates would be very imprecise."),
                format(round(d$ratio), big.mark = ","), dep, d$iterations, dep),
            not_converged = if (identical(d$status, "singular") && model == "truncated")
                    .("The model could not be estimated: its estimates are not unique. This usually means that some predictors are nearly collinear, or nearly constant, in the truncated sample.")
                else if (identical(d$status, "singular"))
                    .("The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict censoring perfectly, or are nearly collinear.")
                else
                    jmvcore::format(
                        .("The estimates did not converge after {} iterations. Check for predictors that have very large values; rescaling them can help."),
                        d$iterations),
            weights_se_not_allowed = .("Probability weights require Robust or Clustered standard errors."),
            .("The model could not be estimated."))
    }
    layer_stop(message)
}

# Interval regression's rejection messages (TOBIT_SPEC.md, Section 3,
# "Interval Regression (I1)", "Rejections and Notices"), or NULL for the codes
# it shares with Tobit word for word (information_singular, not_converged,
# weights_se_not_allowed)
limreg_layer_reject_interval <- function(self, code, d, termList) {
    opts <- self$options
    value <- function(x) format(x, digits = 7)
    switch(code,
        bounds_not_numeric = if (identical(d$variable, opts$lowerBound))
                jmvcore::format(.("The lower bound '{}' must be numeric."), d$variable)
            else
                jmvcore::format(.("The upper bound '{}' must be numeric."), d$variable),
        bounds_order = {
            # the row as jamovi numbers it: the data's row names, which
            # jamovi sets to the rows' numbers
            row <- suppressWarnings(as.integer(rownames(self$data)[d$row]))
            if (length(row) != 1 || is.na(row))
                row <- d$row
            if (d$n == 1)
                jmvcore::format(.("In 1 row the lower bound '{}' is above the upper bound '{}' (row {}: {} = {}, {} = {}). Check that each variable is in the right box."),
                    d$lower, d$upper, row, d$lower, value(d$lo), d$upper, value(d$hi))
            else
                jmvcore::format(.("In {} rows the lower bound '{}' is above the upper bound '{}' (the first is row {}: {} = {}, {} = {}). Check that each variable is in the right box."),
                    d$n, d$lower, d$upper, row, d$lower, value(d$lo), d$upper, value(d$hi))
        },
        separation_split = {
            at <- c()
            if (d$n_lower > 0)
                at <- c(at, jmvcore::format(
                    if (d$side_lower == "above") .("all {} rows with {} above {} have no lower bound") else .("all {} rows with {} below {} have no lower bound"),
                    d$n_lower, d$variable, value(d$value)))
            if (d$n_upper > 0)
                at <- c(at, jmvcore::format(
                    if (d$side_upper == "above") .("all {} rows with {} above {} have no upper bound") else .("all {} rows with {} below {} have no upper bound"),
                    d$n_upper, d$variable, value(d$value)))
            if (isFALSE(d$anchored))
                jmvcore::format(.("{} predicts which rows are open perfectly: {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                    d$variable, termList(at), d$variable)
            else
                jmvcore::format(.("{} predicts which rows are open perfectly: every row with both bounds or an exact value has {} = {}, and {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                    d$variable, d$variable, value(d$value), termList(at), d$variable)
        },
        separation_combination = if (isFALSE(d$anchored))
                jmvcore::format(.("A combination of {} moves {} rows toward their open side only, so the coefficients would be infinite. Remove one or more of these predictors."),
                    termList(d$labels), d$n)
            else
                jmvcore::format(.("A combination of {} is the same for every row with both bounds or an exact value, and moves {} rows toward their open side only, so the coefficients would be infinite. Remove one or more of these predictors."),
                    termList(d$labels), d$n),
        perfect_fit = .("The exact values of y* are an exact linear function of the predictors, and every other row's bounds contain it, so \u03c3 would be 0 and the model cannot be estimated."),
        bounds_one_side = if (identical(d$side, "below"))
                .("Every row's interval is open below: no row has a lower bound, so the likelihood has no maximum (the intercept would go to minus infinity). Interval regression needs some rows with a lower bound.")
            else
                .("Every row's interval is open above: no row has an upper bound, so the likelihood has no maximum (the intercept would go to plus infinity). Interval regression needs some rows with an upper bound."),
        interval_fit = .("A linear function of the predictors lies within every row's bounds, so the likelihood rises as \u03c3 shrinks toward 0 and has no maximum. The bounds are too wide for this sample to estimate the model: more rows, or narrower bounds, are needed."),
        scale_not_identified = .("Every row has only a lower or only an upper bound, and these bounds do not vary enough with y* to estimate its spread: the likelihood has no maximum (\u03c3 grows without bound). With one bound per row, the bounds must differ from row to row and be informative about y*."),
        maximum_near_boundary = jmvcore::format(
            .("The likelihood has a maximum, but it lies close to the boundary \u03c3 \u2192 \u221e (\u03c3 about {} times the standard deviation of the bounds), and the estimates did not converge to the required precision after {} iterations. The bounds carry little information on the spread of y*, so the estimates would be very imprecise."),
            format(round(d$ratio), big.mark = ","), d$iterations),
        not_converged = if (identical(d$status, "singular"))
                .("The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict which rows are open, or are nearly collinear.")
            else
                NULL,
        cuts_not_numeric = jmvcore::format(.("The cut points must be numbers separated by commas: '{}' is not."), d$text),
        cuts_not_increasing = jmvcore::format(.("The cut points must increase from left to right: {}."),
            paste(vapply(d$cuts, limreg_layer_num, character(1)), collapse = ", ")),
        cuts_too_few = .("Enter at least two cut points."),
        brackets_mismatch = jmvcore::format(
            .("'{}' has {} levels ({}), but the cut points and open ends give {} brackets. Each level must be one bracket: codes such as 'don't know' or 'refused' should be set as missing values in the data."),
            d$variable, d$k, paste(d$levels, collapse = ", "), d$m),
        NULL)
}

# Syntax mode: the limit options always written, because they define the
# model (TOBIT_SPEC.md, Section 3, "Syntax mode"); the variable options
# quoted (layer_common.R). NULL for any other option, which the analysis
# leaves to jmvcore
limreg_layer_sourcify <- function(self, option) {
    if (option$name %in% c("lowerOn", "upperOn"))
        return(paste0(option$name, " = ", if (isTRUE(option$value)) "TRUE" else "FALSE"))
    if (option$name %in% c("lower", "upper"))
        return(paste0(option$name, " = ", limreg_layer_num(option$value)))
    source <- layer_sourcify_variables(option, c("dep", "covs", "factors", "cluster", "weights", "cmeFocal", "cmeModerator", "mpVar", "mpLines"))
    if (!is.null(source))
        return(source)
    tl_sourcify(self, option)
}

# Syntax mode for interval regression (TOBIT_SPEC.md, Section 3, "Syntax
# mode"): options at their defaults are left out, as jamovi writes them, but a
# margins limit is written whenever its checkbox is on, even at its default
# value, and never while it is off, so the limits appear only when set and
# always under their own names (meLower, meUpper); the variable options
# quoted. NULL for any other option
limreg_layer_sourcify_interval <- function(self, option) {
    if (option$name %in% c("meLower", "meUpper")) {
        on <- isTRUE(self$options[[paste0(option$name, "On")]])
        return(if (on) paste0(option$name, " = ", limreg_layer_num(option$value)) else "")
    }
    source <- layer_sourcify_variables(option, c("lowerBound", "upperBound", "bracketCode", "covs", "factors", "cluster",
                                                 "weights", "cmeFocal", "cmeModerator", "mpVar", "mpLines"))
    if (!is.null(source))
        return(source)
    tl_sourcify(self, option)
}

limreg_layer_vars <- function(x) {
    if (is.null(x)) character(0) else unlist(x)
}
