# countreg_layer.R
#
# The jamovi layer shared by the Poisson and negative binomial analyses
# (COUNT_SPEC.md, Section 3; design A of C1-Q1), with 1.3.0's inflation terms
# and score test for zero inflation (EXTENSIONS_SPEC.md, Sections 4 and 6):
# R/poissonreg.b.R and
# R/nbreg.b.R call these functions with their model, "poisson" or "nb2", and
# handle nothing else. Estimation is countreg_fit() (R/countreg_fit.R), and
# the coefficient rows come from ols_terms() in R/ols_design.R, shared with
# the estimator so their keys cannot diverge (CLAUDE.md, hard rule 6).
# Notices, the shared rejection messages, syntax quoting and blank cells come
# from R/layer_common.R.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so each function here takes the analysis as `self`. Non-ASCII
# characters are written as escapes (\u03c7 is chi, \u00b2 is a superscript
# 2, \u03b1 is alpha, \u0304 a combining macron, \u00d7 the multiplication
# sign).

# .init(): the rows from the variables and their levels alone (in jamovi
# .init() sees the columns and their levels but no rows), the titles, and
# every footnote that depends on options only. With the zero-inflated model
# (COUNT_SPEC.md, Section 9, Z1) the coefficient table gains the inflation
# rows (keys eq:inflate|<key>; the count rows keep phase 1's keys), the
# marginal-effects tables a row for each slope of either equation, Predictive
# Margins the factors of either equation, and the Zero Inflation table its
# three rows
countreg_layer_init <- function(self, model) {
    opts <- self$options
    covs <- countreg_layer_vars(opts$covs)
    factors <- countreg_layer_vars(opts$factors)
    zi <- isTRUE(opts$zeroInflated)
    inflCovs <- if (zi) countreg_layer_vars(opts$inflCovs) else character(0)
    inflFactors <- if (zi) countreg_layer_vars(opts$inflFactors) else character(0)
    weighted <- !is.null(opts$weights)
    exposure <- opts$exposure
    results <- self$results
    nb <- model == "nb2"

    # the engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3): with no
    # declared terms, 1.0.0's; terms enter the count equation only (decision 5)
    levels <- ols_factor_levels(self$data, factors)
    # the count equation's own transformations (an inflation-only
    # covariate's row is the inflation equation's; Y4), split with the
    # inflation boxes as they stand
    countTr <- function() countreg_split_transforms(tl_transforms(self), covs, countreg_layer_vars(opts$inflCovs))$count
    terms <- tl_coef_rows(self, covs, factors, countTr())
    for (i in seq_len(nrow(terms))) {
        results$coefs$addRow(rowKey = terms$key[i], values = list(eq = .("Count"), term = terms$label[i]))
        results$irr$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))
    }
    effects <- tl_effect_rows(self, covs, factors, countTr())
    tl_add_rows(results$ame, effects)
    tl_add_rows(results$mem, effects)
    allFactors <- tl_model_factors(self, covs, factors, countTr())
    if (zi) {
        levelsZ <- ols_factor_levels(self$data, inflFactors)
        # The engine's rows (EXTENSIONS_SPEC.md, Section 4.3): the inflation
        # equation's terms (inflModelTerms; NULL: the main effects of the
        # inflation boxes) with each inflation covariate on its scale, as
        # the estimator keys them (E1); 1.2.1's rows with main effects only
        # and no inflation covariate transformed
        rz <- tryCatch(terms_rows(inflCovs, inflFactors, levelsZ, tl_infl_model_terms(self),
                                  countreg_split_transforms(tl_transforms(self), covs, inflCovs)$infl),
                       raidermetrics_reject = function(e) NULL)
        termsZ <- if (is.null(rz)) ols_terms(inflCovs, inflFactors, levelsZ) else rz$rows
        for (i in seq_len(nrow(termsZ))) {
            results$coefs$addRow(rowKey = paste0("eq:inflate|", termsZ$key[i]),
                                 values = list(eq = .("Inflation"), term = termsZ$label[i]))
            # A variable in both equations has one row of effects, a
            # covariate's keyed and labeled by the variable; a product or
            # square has none of its own (its variables' rows include it)
            cov <- termsZ$type[i] == "covariate"
            ekey <- if (cov) term_key_cov(termsZ$variable[i]) else termsZ$key[i]
            elab <- if (cov) termsZ$variable[i] else termsZ$label[i]
            if (termsZ$type[i] %in% c("covariate", "factor") && !(ekey %in% effects$key)) {
                results$ame$addRow(rowKey = ekey, values = list(term = elab))
                results$mem$addRow(rowKey = ekey, values = list(term = elab))
                effects <- rbind(effects[c("key", "label")], data.frame(key = ekey, label = elab, stringsAsFactors = FALSE))
            }
        }
        # A variable of the inflation equation that enters only in products
        # or squares there: its rows of effects, as for the count equation
        if (!is.null(rz)) {
            mvz <- te_model_vars(rz$record, inflCovs, inflFactors)
            for (v in mvz$covs) {
                if (!(term_key_cov(v) %in% effects$key)) {
                    results$ame$addRow(rowKey = term_key_cov(v), values = list(term = v))
                    results$mem$addRow(rowKey = term_key_cov(v), values = list(term = v))
                }
            }
            for (v in mvz$factors) {
                for (lev in levelsZ[[v]][-1]) {
                    k <- term_key_fac(v, lev)
                    if (!(k %in% effects$key)) {
                        results$ame$addRow(rowKey = k, values = list(term = paste0(v, ": ", lev)))
                        results$mem$addRow(rowKey = k, values = list(term = paste0(v, ": ", lev)))
                    }
                }
            }
        }
        allFactors <- unique(c(allFactors, inflFactors))
        levels <- c(levels, levelsZ[setdiff(names(levelsZ), names(levels))])
    }
    for (v in allFactors) {
        for (lev in levels[[v]])
            results$predMargins$addRow(rowKey = term_key_fac(v, lev), values = list(factor = v, level = lev))
    }

    # The Outcome Summary: one row of the rows used, and a weighted row with
    # weights; the rate only with an exposure
    summary <- results$outcomeSummary
    summary$addRow(rowKey = "rows", values = list(sample = .("Rows used")))
    if (weighted)
        summary$addRow(rowKey = "weighted", values = list(sample = .("Weighted")))
    summary$getColumn("sample")$setVisible(weighted)
    summary$getColumn("rate")$setVisible(!is.null(exposure))
    if (!is.null(exposure))
        summary$getColumn("rate")$setTitle(jmvcore::format(.("Count per unit of {}"), exposure))

    ciTitle <- jmvcore::format(.("{}% Confidence Interval"), opts$ciWidth)
    tables <- list(results$coefs, results$irr, results$ame, results$mem, results$predMargins, results$cme, results$cmeDiff,
                   results$turningPoints)
    if (nb) tables <- c(tables, list(results$dispersion))
    for (table in tables) {
        table$getColumn("lower")$setSuperTitle(ciTitle)
        table$getColumn("upper")$setSuperTitle(ciTitle)
    }

    # Model Fit (CD4; CONVENTIONS 4 and 5)
    fitTable <- results$modelFit
    oim <- opts$seType == "oim"
    fitTable$getColumn("ll")$setTitle(if (weighted) .("Log pseudolikelihood") else .("Log likelihood"))
    fitTable$getColumn("chi2")$setTitle(if (oim) .("LR \u03c7\u00b2") else .("Wald \u03c7\u00b2"))
    if (weighted) {
        fitTable$getColumn("aic")$setVisible(FALSE)
        fitTable$getColumn("bic")$setVisible(FALSE)
    }

    # With no factors the table has no rows, and jamovi shows no footnote on
    # it: it is hidden, and .run() gives the Notice
    if (length(allFactors) == 0)
        results$predMargins$setVisible(FALSE)
    # With no predictors the two marginal-effects tables have no rows: hidden
    # too, with one Notice from .run()
    if (length(covs) + length(factors) + length(inflCovs) + length(inflFactors) == 0) {
        results$ame$setVisible(FALSE)
        results$mem$setVisible(FALSE)
    }

    # The frequency table (CD5): its rows come with the data, in .run()
    freq <- results$freqTable
    freq$getColumn("pct")$setVisible(!weighted)
    freq$getColumn("wpct")$setVisible(weighted)

    if (nb) {
        disp <- results$dispersion
        disp$setRow(rowNo = 1, values = list(param = .("ln \u03b1")))
        disp$setRow(rowNo = 2, values = list(param = "\u03b1"))
    } else {
        gof <- results$gof
        gof$addRow(rowKey = "deviance", values = list(statistic = .("Deviance")))
        gof$addRow(rowKey = "pearson", values = list(statistic = .("Pearson \u03c7\u00b2")))
        # The deviance and Pearson statistics test the Poisson model without
        # zero inflation: hidden with inflation (Z1, Choices 2), with a Notice
        if (zi)
            gof$setVisible(FALSE)
    }

    # The Zero Inflation table (Z1, table 11): its rows and the footnotes that
    # depend on options only
    zt <- results$zeroInflation
    zt$setRow(rowNo = 1, values = list(model = .("Observed")))
    zt$setRow(rowNo = 2, values = list(model = .("Zero-inflated")))
    zt$setRow(rowNo = 3, values = list(model = .("Without zero inflation")))
    zt$getColumn("ll")$setTitle(if (weighted) .("Log pseudolikelihood") else .("Log likelihood"))

    countreg_layer_notes(self, model, zi, init = TRUE)
    # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R)
    dl_init(self, "count")
}

# The footnotes that depend on the options and the model, set by .init();
# with zi FALSE, phase 1's. At the full boundary pi -> 0 the fit reported is
# phase 1's (Z1, step 6), so .run() calls this again with zi FALSE and init
# FALSE, which replaces each footnote with phase 1's under the same key
countreg_layer_notes <- function(self, model, zi, init) {
    opts <- self$options
    results <- self$results
    nb <- model == "nb2"
    weighted <- !is.null(opts$weights)
    exposure <- opts$exposure
    offset <- opts$offset
    oim <- opts$seType == "oim"
    factors <- countreg_layer_vars(opts$factors)
    allFactors <- if (zi) unique(c(factors, countreg_layer_vars(opts$inflFactors))) else factors
    dep <- if (is.null(opts$dep)) .("the dependent variable") else opts$dep
    probit <- identical(opts$inflLink, "probit")

    summary <- results$outcomeSummary
    summary$setNote("rows",
        if (zi)
            .("The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are unconditional; the Zero Inflation table checks the zeros given the predictors.")
        else if (nb)
            .("The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are unconditional; the test of \u03b1 = 0 checks the variance given the predictors.")
        else
            .("The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are unconditional; the Goodness of Fit table checks the variance given the predictors."),
        init = init)
    if (weighted)
        summary$setNote("weighted",
            jmvcore::format(.("The Weighted row weights each row by {} (probability weights); N, Zeros and Maximum are not weighted."), opts$weights),
            init = init)
    if (!is.null(exposure))
        summary$setNote("rate",
            jmvcore::format(.("Count per unit of {}: the sum of the counts over the sum of {}."), exposure, exposure),
            init = init)

    # Model Fit (CD4; CONVENTIONS 4 and 5); with inflation the test is of the
    # count equation's slopes, against the model with the count equation's
    # intercept only and the same inflation equation (Z1, "Fit statistics")
    fitTable <- results$modelFit
    fitTable$setNote("test",
        if (zi && !oim)
            .("Wald test of the count equation's slopes using the selected standard errors, \u03c7\u00b2 on the number of slopes.")
        else if (zi && !is.null(exposure))
            .("Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept only, the same inflation equation and the same exposure, \u03c7\u00b2 on the number of slopes.")
        else if (zi && !is.null(offset))
            .("Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept only, the same inflation equation and the same offset, \u03c7\u00b2 on the number of slopes.")
        else if (zi)
            .("Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept only and the same inflation equation, \u03c7\u00b2 on the number of slopes.")
        else if (!oim)
            .("Wald test of the slopes using the selected standard errors, \u03c7\u00b2 on the number of slopes.")
        else if (!is.null(exposure))
            .("Likelihood-ratio test of the slopes against the model with the intercept only and the same exposure, \u03c7\u00b2 on the number of slopes.")
        else if (!is.null(offset))
            .("Likelihood-ratio test of the slopes against the model with the intercept only and the same offset, \u03c7\u00b2 on the number of slopes.")
        else
            .("Likelihood-ratio test of the slopes against the model with the intercept only, \u03c7\u00b2 on the number of slopes."),
        init = init)
    fitTable$setNote("pseudoR2",
        if (zi && nb)
            .("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the model with the count equation's intercept only and the same inflation equation, its \u03b1 estimated again.")
        else if (zi)
            .("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the model with the count equation's intercept only and the same inflation equation.")
        else if (nb)
            .("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the negative binomial model with the intercept only, its \u03b1 estimated again.")
        else
            .("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the model with the intercept only."),
        init = init)
    if (weighted) {
        fitTable$setNote("pseudoWeights", .("Pseudo R\u00b2 is computed from the pseudo-likelihood."), init = init)
        fitTable$setNote("icHidden", .("AIC and BIC are not shown with probability weights: they need a true likelihood."),
                         init = init)
    } else {
        fitTable$setNote("ic",
            if (zi && nb) .("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients of both equations and \u03b1.")
            else if (zi) .("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients of both equations.")
            else if (nb) .("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients and \u03b1.")
            else .("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients."),
            init = init)
    }
    if (opts$seType == "cluster")
        fitTable$setNote("clusters",
            .("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution."),
            init = init)

    # Coefficients, IRRs, margins
    results$coefs$setNote("model",
        if (zi && !is.null(exposure))
            jmvcore::format(
                if (probit) .("The model is for the expected count of '{}': E({} | predictors) = (1 - \u03c0) \u00d7 {} \u00d7 exp(xb), where \u03c0, the probability that a row is an excess zero, is the standard normal distribution function of zg.")
                else .("The model is for the expected count of '{}': E({} | predictors) = (1 - \u03c0) \u00d7 {} \u00d7 exp(xb), where \u03c0, the probability that a row is an excess zero, is the logistic function of zg."),
                dep, dep, exposure)
        else if (zi && !is.null(offset))
            jmvcore::format(
                if (probit) .("The model is for the expected count of '{}': E({} | predictors) = (1 - \u03c0) \u00d7 exp({} + xb), where \u03c0, the probability that a row is an excess zero, is the standard normal distribution function of zg.")
                else .("The model is for the expected count of '{}': E({} | predictors) = (1 - \u03c0) \u00d7 exp({} + xb), where \u03c0, the probability that a row is an excess zero, is the logistic function of zg."),
                dep, dep, offset)
        else if (zi)
            jmvcore::format(
                if (probit) .("The model is for the expected count of '{}': E({} | predictors) = (1 - \u03c0) \u00d7 exp(xb), where \u03c0, the probability that a row is an excess zero, is the standard normal distribution function of zg.")
                else .("The model is for the expected count of '{}': E({} | predictors) = (1 - \u03c0) \u00d7 exp(xb), where \u03c0, the probability that a row is an excess zero, is the logistic function of zg."),
                dep, dep)
        else if (!is.null(exposure))
            jmvcore::format(.("The model is for the expected count of '{}': E({} | predictors) = {} \u00d7 exp(xb)."), dep, dep, exposure)
        else if (!is.null(offset))
            jmvcore::format(.("The model is for the expected count of '{}': E({} | predictors) = exp({} + xb)."), dep, dep, offset)
        else
            jmvcore::format(.("The model is for the expected count of '{}': E({} | predictors) = exp(xb)."), dep, dep),
        init = init)
    results$coefs$setNote("inflation",
        if (!zi) NULL
        else if (probit)
            jmvcore::format(.("Inflation: the probit of the probability that '{}' is an excess zero, a row that is always 0; a positive coefficient raises it."), dep)
        else
            jmvcore::format(.("Inflation: the logit of the probability that '{}' is an excess zero, a row that is always 0; a positive coefficient raises it."), dep),
        init = init)
    seNote <- countreg_layer_se_note(self, model, dep, zi)
    for (table in list(results$coefs, results$irr, results$ame, results$mem, results$predMargins, results$cme))
        table$setNote("seType", seNote, init = init)
    results$irr$setNote("irr",
        if (zi && !is.null(exposure))
            jmvcore::format(.("Incidence-rate ratios, exp(coefficient), for the count part: the factor by which a one-unit increase multiplies the expected count of '{}' among rows that are not excess zeros, per unit of {}."), dep, exposure)
        else if (zi)
            jmvcore::format(.("Incidence-rate ratios, exp(coefficient), for the count part: the factor by which a one-unit increase multiplies the expected count of '{}' among rows that are not excess zeros."), dep)
        else if (!is.null(exposure))
            jmvcore::format(.("Incidence-rate ratios, exp(coefficient): the factor by which a one-unit increase multiplies the expected count of '{}', per unit of {}."), dep, exposure)
        else
            jmvcore::format(.("Incidence-rate ratios, exp(coefficient): the factor by which a one-unit increase multiplies the expected count of '{}'."), dep),
        init = init)
    results$irr$setNote("intercept",
        if (zi && !is.null(exposure))
            jmvcore::format(.("The intercept row is the count part's expected count per unit of {} when every covariate is 0 and every factor is at its reference level."), exposure)
        else if (zi && !is.null(offset))
            jmvcore::format(.("The intercept row is the count part's expected count at {} = 0 when every covariate is 0 and every factor is at its reference level."), offset)
        else if (zi)
            .("The intercept row is the count part's expected count when every covariate is 0 and every factor is at its reference level.")
        else if (!is.null(exposure))
            jmvcore::format(.("The intercept row is the expected count per unit of {} when every covariate is 0 and every factor is at its reference level."), exposure)
        else if (!is.null(offset))
            jmvcore::format(.("The intercept row is the expected count at {} = 0 when every covariate is 0 and every factor is at its reference level."), offset)
        else
            .("The intercept row is the expected count when every covariate is 0 and every factor is at its reference level."),
        init = init)
    ziEffects <- if (zi) paste0(" ", .("With zero inflation the expected count is (1 - \u03c0) \u00d7 the count part's mean, and an effect includes the change in \u03c0.")) else ""
    results$ame$setNote("effects", paste0(
        if (!is.null(exposure) || !is.null(offset))
            jmvcore::format(.("Effects on the expected count of '{}', at each row's {}. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."),
                dep, if (!is.null(exposure)) exposure else offset)
        else
            jmvcore::format(.("Effects on the expected count of '{}'. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."), dep),
        ziEffects), init = init)
    results$mem$setNote("effects", paste0(jmvcore::format(
        .("Effects on the expected count of '{}'. For a covariate, the derivative at the means; for a factor level, the change from the reference level at the means. Delta-method standard errors."),
        dep), ziEffects), init = init)
    results$mem$setNote("at",
        if (zi && !is.null(exposure))
            jmvcore::format(.("Evaluated at the means of the covariates and at the proportions of each factor level in both equations; {} is kept at each row's value and averaged."), exposure)
        else if (zi && !is.null(offset))
            jmvcore::format(.("Evaluated at the means of the covariates and at the proportions of each factor level in both equations; {} is kept at each row's value, and exp({}) is averaged."), offset, offset)
        else if (zi)
            .("Evaluated at the means of the covariates and at the proportions of each factor level in both equations.")
        else if (!is.null(exposure))
            jmvcore::format(.("Evaluated at the means of the covariates and at the proportions of each factor level in the sample; {} is kept at each row's value and averaged."), exposure)
        else if (!is.null(offset))
            jmvcore::format(.("Evaluated at the means of the covariates and at the proportions of each factor level in the sample; {} is kept at each row's value, and exp({}) is averaged."), offset, offset)
        else
            .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."),
        init = init)
    if (length(allFactors) > 0)
        results$predMargins$setNote("margins",
            if (zi)
                jmvcore::format(.("The average predicted count of '{}' with every row set to the given level, the level set in both equations."), dep)
            else
                jmvcore::format(.("The average predicted count of '{}' with every row set to the given level."), dep),
            init = init)

    # The frequency table (CD5)
    freq <- results$freqTable
    freq$setNote("cap",
        if (weighted)
            .("Rows 0 to K - 1 and a last row for K or more, where K is the smallest count with at most 5% of the weighted rows at or above it (at most the largest count, and at most 20).")
        else
            .("Rows 0 to K - 1 and a last row for K or more, where K is the smallest count with at most 5% of rows at or above it (at most the largest count, and at most 20)."),
        init = init)
    freq$setNote("predicted", paste0(
        if (weighted) .("Predicted %: the weighted average over the rows of the model's probability of each count.")
        else .("Predicted %: the average over the rows of the model's probability of each count."),
        if (zi) paste0(" ", .("With zero inflation, the predicted share of 0 includes the excess zeros.")) else ""),
        init = init)

    if (nb) {
        disp <- results$dispersion
        disp$setNote("variance",
            if (zi)
                jmvcore::format(.("Var({} | predictors, not an excess zero) = E + \u03b1E\u00b2, with E the count part's mean; \u03b1 = 0 is the zero-inflated Poisson model."), dep)
            else
                jmvcore::format(.("Var({} | predictors) = E + \u03b1E\u00b2, with E the predicted mean; \u03b1 = 0 is the Poisson model."), dep),
            init = init)
        disp$setNote("delta", .("\u03b1's standard error is by the delta method, and its interval is exp() of ln \u03b1's."),
                     init = init)
        test <- results$odTest
        test$setRow(rowNo = 1, values = list(test =
            if (zi) .("Likelihood ratio, \u03b1 = 0 (zero-inflated Poisson)") else .("Likelihood ratio, \u03b1 = 0")))
        test$setNote("test",
            if (zi)
                .("Compares this model with the zero-inflated Poisson model with the same predictors in both equations. Because \u03b1 cannot be negative, the p-value is half the \u03c7\u00b2(1) upper tail.")
            else
                .("Compares this model with the Poisson model. Because \u03b1 cannot be negative, the p-value is half the \u03c7\u00b2(1) upper tail."),
            init = init)
        if (!oim)
            test$setNote("hidden",
                if (zi)
                    .("Not shown with robust or clustered standard errors or with probability weights: the test assumes the zero-inflated negative binomial model holds exactly.")
                else
                    .("Not shown with robust or clustered standard errors or with probability weights: the test assumes the negative binomial model holds exactly."),
                init = init)
    } else {
        gof <- results$gof
        gof$setNote("gof", jmvcore::format(
            .("Tests of the Poisson assumption that the variance of '{}' given the predictors equals its mean, on N - k degrees of freedom. Value/df well above 1 is consistent with overdispersion, and also with a misspecified mean or excess zeros; robust standard errors, the default, do not depend on that assumption."),
            dep), init = init)
        if (weighted)
            gof$setNote("hidden", .("Not shown with probability weights: the statistics need a true likelihood."), init = init)
    }

    # The Zero Inflation table (Z1, table 11; ZD4): the footnotes that depend
    # on options only; the p-value's footnote depends on whether the inflation
    # equation has its intercept alone in the estimation sample, so .run()
    # sets it
    if (zi) {
        zt <- results$zeroInflation
        zt$setNote("compare",
            if (weighted)
                jmvcore::format(.("Compares the model with zero inflation with the same model without it, fitted to the same rows. Zeros %: the weighted share of rows with '{}' = 0, and each model's weighted average predicted probability of 0. Average \u03c0: the average probability of an excess zero."), dep)
            else
                jmvcore::format(.("Compares the model with zero inflation with the same model without it, fitted to the same rows. Zeros %: the observed share of rows with '{}' = 0, and each model's average predicted probability of 0. Average \u03c0: the average probability of an excess zero."), dep),
            init = init)
        if (weighted)
            zt$setNote("hidden", .("Not shown with probability weights: the likelihood-ratio test, AIC and BIC need a true likelihood."),
                       init = init)
        else if (!oim)
            zt$setNote("hidden", .("The likelihood-ratio test is not shown with robust or clustered standard errors: it assumes that the model holds exactly."),
                       init = init)
        if (!nb)
            zt$setNote("overdispersion", .("Excess zeros against the Poisson model can also come from overdispersion. Negative Binomial Regression with a zero-inflated model separates the two."),
                       init = init)
    }
}

# .run(): the fit, then every table and Notice. weightsStatus is the
# analysis's private$.weightsStatus (data_weights_ignored(), layer_common.R)
countreg_layer_run <- function(self, model, weightsStatus) {
    opts <- self$options
    dep <- opts$dep
    if (is.null(dep))
        return()
    covs <- countreg_layer_vars(opts$covs)
    factors <- countreg_layer_vars(opts$factors)
    seType <- opts$seType
    cluster <- if (seType == "cluster") opts$cluster else NULL
    weights <- opts$weights
    exposure <- opts$exposure
    offset <- opts$offset
    zi <- isTRUE(opts$zeroInflated)
    inflCovs <- countreg_layer_vars(opts$inflCovs)
    inflFactors <- countreg_layer_vars(opts$inflFactors)
    results <- self$results
    nb <- model == "nb2"
    # The score test for zero inflation (Negative Binomial Regression only;
    # EXTENSIONS_SPEC.md, Section 6): its candidates are the inflation boxes,
    # whether or not the model is zero-inflated
    zs <- nb && isTRUE(tl_get(self, "ziScore"))

    # The outcome, covariates, exposure, offset and weight to numbers before
    # listwise deletion (in countreg_fit), as in fracreg.b.R: a Nominal or
    # Ordinal integer outcome is used by its numeric codes, with a Notice.
    # One that toNumeric() cannot convert stays a factor, and countreg_fit()
    # rejects it. The inflation covariates join only with the zero-inflated
    # model; with it off countreg_fit() ignores them, with a note
    data <- self$data
    depCoded <- is.factor(data[[dep]])
    for (v in unique(c(dep, covs, exposure, offset, weights, if (zi || zs) inflCovs)))
        data[[v]] <- jmvcore::toNumeric(data[[v]])
    depCoded <- depCoded && is.numeric(data[[dep]])

    fit <- tryCatch(
        tl_with_terms(self, countreg_fit, data, dep, covs, factors, exposure = exposure, offset = offset, model = model,
                     seType = seType, cluster = cluster, weights = weights, ciWidth = opts$ciWidth,
                     zeroInflated = zi, inflCovs = inflCovs, inflFactors = inflFactors,
                     inflLink = opts$inflLink, inflModelTerms = tl_infl_model_terms(self), ziScore = zs),
        raidermetrics_reject = function(e) e)
    if (inherits(fit, "raidermetrics_reject"))
        countreg_layer_reject(self, fit, dep, model)
    # At the full boundary pi -> 0 the fit is phase 1's without inflation
    # (Z1, step 6, as changed after Z3): phase 1's footnotes, the inflation
    # rows blank
    piBoundary <- zi && isTRUE(fit$fit$inflation_boundary)
    if (piBoundary)
        countreg_layer_notes(self, model, FALSE, init = FALSE)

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
    if (depCoded)
        notice(jmvcore::NoticeType$INFO,
            jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable."), dep))

    f <- fit$fit
    results$modelFit$setRow(rowNo = 1, values = list(
        n = f$n, ll = f$ll, r2 = f$r2_mcfadden, aic = f$aic, bic = f$bic, chi2 = blank_cell(f$chi2),
        df = f$chi2_df, p = blank_cell(f$chi2_p), nclust = blank_cell(f$n_clusters)))
    if (f$weighted)
        results$modelFit$setNote("sumWeights",
            jmvcore::format(.("Sum of weights: {}."), format(f$sum_w, digits = 7, big.mark = ",")),
            init = FALSE)

    if (zi && !piBoundary && isTRUE(f$ll0_source == 2L))
        results$modelFit$setNote("ll0Plain",
            .("With the count equation's intercept only, the likelihood is largest without zero inflation, so ll0 is that model's log likelihood without it."),
            init = FALSE)

    countreg_layer_fill_summary(self, fit)
    # A row .init() made that the fit does not fill exists only at the full
    # boundary: an effect or margin of a predictor only in the inflation
    # equation, which the model without inflation does not have
    missingNote <- if (piBoundary)
        .("Not estimated: this predictor is only in the inflation equation, and the model without zero inflation is reported.")
    countreg_layer_fill_terms(self, results$coefs, fit$coefs, dep)
    countreg_layer_fill_terms(self, results$irr, fit$irr, dep)
    layer_ratio_overflow(self, results$irr, fit$irr, "irr", notice)
    countreg_layer_fill_terms(self, results$ame, fit$ame, dep, missingNote)
    countreg_layer_fill_terms(self, results$mem, fit$mem, dep, missingNote)
    countreg_layer_fill_terms(self, results$predMargins, fit$pred_margins, dep, missingNote)
    # 1.1.0's tables and footnotes (INTERACTIONS_SPEC.md, Section 6.3)
    tl_effect_notes(self, results$ame, results$mem)
    tl_ratio_note(self, results$irr, fit)
    tl_fill_cme(self, fit, results$cme, results$cmeDiff, scaleWord = .("the predicted count"))
    tl_fill_tp(self, fit, results$turningPoints)
    tl_fill_tests(self, fit, results$termTests, "terms")
    tl_fill_tests(self, fit, results$varTests, "variables")
    # The reference levels: with inflation, the count equation's factors, then
    # the inflation equation's (both equations use the same rows, so a factor
    # in both has the same reference level)
    refs <- f$reference_levels
    for (v in names(refs)[names(refs) %in% factors | !zi]) {
        results$coefs$setNote(paste0("reference", match(v, names(refs))),
            jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
    }
    if (zi && !piBoundary) {
        for (v in intersect(inflFactors, names(refs))) {
            results$coefs$setNote(paste0("inflReference", match(v, inflFactors)),
                jmvcore::format(.("Reference level of {} in the inflation equation: {}."), v, refs[[v]]), init = FALSE)
        }
    }
    if (piBoundary)
        results$coefs$setNote("piBoundary",
            .("The inflation equation's coefficients are not shown: the estimated probability of an excess zero is 0 for every row, so the model without zero inflation is reported."),
            init = FALSE)

    if (nb) {
        disp <- fit$dispersion
        for (i in 1:2) {
            results$dispersion$setRow(rowNo = i, values = list(
                est = blank_cell(disp$estimate[i]), se = blank_cell(disp$se[i]),
                lower = blank_cell(disp$lower[i]), upper = blank_cell(disp$upper[i])))
        }
        if (f$boundary)
            results$dispersion$setNote("boundary",
                if (zi && !piBoundary)
                    .("The likelihood is largest at \u03b1 = 0, the zero-inflated Poisson model, so the estimates are the zero-inflated Poisson estimates.")
                else
                    .("The likelihood is largest at \u03b1 = 0, the Poisson model, so the estimates are the Poisson estimates."),
                init = FALSE)
        shown <- seType == "oim"
        results$odTest$setRow(rowNo = 1, values = list(
            chi2 = if (shown) blank_cell(f$lr_alpha) else "", p = if (shown) blank_cell(f$lr_alpha_p) else ""))
    } else if (!zi || piBoundary) {
        gof <- results$gof
        for (s in c("deviance", "pearson")) {
            value <- if (s == "deviance") f$deviance else f$pearson
            p <- if (s == "deviance") f$deviance_p else f$pearson_p
            gof$setRow(rowKey = s, values = if (f$weighted)
                list(value = "", df = "", ratio = "", p = "")
            else
                list(value = value, df = f$gof_df, ratio = value / f$gof_df, p = p))
        }
        # At the full boundary the model reported is Poisson regression, so
        # its Goodness of Fit table is shown as in phase 1
        if (piBoundary)
            gof$setVisible(isTRUE(opts$gof))
    }
    if (zi)
        countreg_layer_fill_zi(self, fit, model)
    if (zs)
        countreg_layer_fill_ziscore(self, fit, dep)

    freq <- results$freqTable
    if (!is.null(fit$freq)) {
        tab <- fit$freq$table
        for (i in seq_len(nrow(tab))) {
            label <- if (tab$or_more[i]) jmvcore::format(.("{} or more"), tab$k[i]) else tab$count[i]
            freq$addRow(rowKey = tab$count[i], values = list(
                count = label, n = tab$n[i], pct = 100 * tab$observed[i], wpct = 100 * tab$observed[i],
                pred = 100 * tab$predicted[i]))
        }
    }

    countreg_layer_fill_notes(self, fit, dep, notice)
    # The Goodness of Fit table tests the Poisson model without inflation
    # (Z1, Choices 2): hidden, with a Notice when its checkbox is on
    if (!nb && zi && !piBoundary && isTRUE(opts$gof))
        notice(jmvcore::NoticeType$INFO,
            .("The Goodness of Fit table tests the Poisson model without zero inflation, so it is not shown. The Zero Inflation table compares the two models."))
    # Tables that would have no rows are hidden, with a Notice (jamovi shows
    # no footnote on a table with no rows; CONVENTIONS 5): the two
    # marginal-effects tables with no predictors, Predictive Margins with no
    # factors, and the frequency table of an outcome that is not a count
    # (Poisson only; NB2 rejects such an outcome). With inflation the
    # predictors and factors of both equations count
    if (!zi) {
        inflCovs <- character(0)
        inflFactors <- character(0)
    }
    if (length(covs) + length(factors) + length(inflCovs) + length(inflFactors) == 0)
        layer_empty_table(list(results$ame, results$mem), c(opts$ame, opts$mem), layer_no_predictors_text(self), notice)
    if (length(factors) + length(inflFactors) == 0)
        layer_empty_table(results$predMargins, opts$predMargins, layer_no_factors_text(self), notice)
    if (is.null(fit$freq))
        layer_empty_table(results$freqTable, opts$freqTable,
            jmvcore::format(.("The frequency table is not shown: '{}' has values that are not whole numbers."), dep), notice)
    # 1.2.0: the link test, the counts plot, elasticities and plots
    # (R/diag_layer.R)
    ey <- paste0("E(", dep, ")")
    dl_run(self, "count", fit, data,
           list(dep = dep, covs = covs, factors = factors, exposure = exposure, offset = offset, model = model, seType = seType,
                cluster = cluster, weights = weights, zeroInflated = zi, inflCovs = inflCovs, inflFactors = inflFactors,
                inflLink = opts$inflLink, modelTerms = tl_model_terms(self), transforms = tl_transforms(self),
                inflModelTerms = tl_infl_model_terms(self)),
           notice, list(depName = dep, ylab = ey, effectOn = ey))
}

# The Outcome Summary's values, in the rows .init() made; the weighted
# column with weights
countreg_layer_fill_summary <- function(self, fit) {
    os <- fit$outcome_summary
    summary <- self$results$outcomeSummary
    summary$setRow(rowKey = "rows", values = list(
        n = os$n, zeros = os$zeros, zerosPct = os$zeros_percent, mean = os$mean, variance = os$variance,
        varMean = os$var_mean, max = os$max, rate = if (is.null(os$rate)) "" else os$rate))
    if (fit$fit$weighted)
        summary$setRow(rowKey = "weighted", values = list(
            n = "", zeros = "", zerosPct = 100 * os$w_zeros_share, mean = os$w_mean, variance = os$w_variance,
            varMean = os$w_var_mean, max = "", rate = if (is.null(os$w_rate)) "" else os$w_rate))
}

# Fill a table of terms from one of countreg_fit()'s tables, by key.
# setRow() skips values with no column, so the z and p of the predictive
# margins (a table without those columns) are not shown. The inflation
# equation's rows at the full boundary (omit_reason "pi_boundary") are left
# blank, explained by a table footnote; a row .init() made that the fit does
# not have is left blank with missingNote, when it is given
countreg_layer_fill_terms <- function(self, table, tab, dep, missingNote = NULL) {
    for (i in seq_len(nrow(tab))) {
        key <- tab$key[i]
        if (tab$omitted[i] && identical(tab$omit_reason[i], "pi_boundary")) {
            table$setRow(rowKey = key, values = list(est = "", se = "", z = "", p = "", lower = "", upper = ""))
        } else if (tab$omitted[i]) {
            table$setRow(rowKey = key, values = list(
                est = .("omitted"), se = NA, z = NA, p = NA, lower = NA, upper = NA))
            table$addFootnote(rowKey = key, col = "est",
                countreg_layer_omit_reason(self, tab$omit_reason[i], dep, startsWith(key, "eq:inflate|")))
        } else {
            table$setRow(rowKey = key, values = list(
                est = tab$estimate[i], se = blank_cell(tab$se[i]), z = blank_cell(tab$z[i]),
                p = blank_cell(tab$p[i]), lower = blank_cell(tab$lower[i]), upper = blank_cell(tab$upper[i])))
            layer_se_zero_note(self, table, key, tab$estimate[i], tab$se[i], tab$z[i])
        }
    }
    if (!is.null(missingNote)) {
        for (key in setdiff(unlist(table$rowKeys), tab$key)) {
            table$setRow(rowKey = key, values = list(est = "", se = "", z = "", p = "", lower = "", upper = ""))
            table$addFootnote(rowKey = key, col = "est", missingNote)
        }
    }
}

countreg_layer_omit_reason <- function(self, reason, dep, inflation = FALSE) {
    if (inflation && identical(reason, "perfect"))
        return(jmvcore::format(
            .("Omitted: every row at this level has '{}' = 0, so its probability of an excess zero would be 1. The level and its rows were left out."),
            dep))
    switch(reason,
        collinear = .("Omitted because of perfect collinearity with earlier terms."),
        absent = .("Omitted: this level has no observations in the estimation sample."),
        reference = .("Omitted: this level is the reference level, because the first level is not in the estimation sample."),
        perfect = jmvcore::format(
            .("Omitted: no row at this level has '{}' above 0, so its coefficient would be minus infinity. The level and its rows were left out."),
            dep),
        {
            text <- tl_omit_text(self, reason)
            if (is.null(text)) .("Omitted.") else text
        })
}

# The Zero Inflation table (COUNT_SPEC.md, Section 9, Z1, table 11; ZD4):
# the observed share of zeros; the zero-inflated fit's log likelihood, AIC,
# BIC, predicted zeros, average pi and LR test of zero inflation; the fit
# without inflation on the same rows. The LR test only with model-based SEs
# (CD4), and with probability weights neither it nor AIC and BIC (CONVENTIONS
# 4); its p-value only with the intercept alone in the inflation equation
# (half the chi-squared(1) upper tail), otherwise blank with a footnote
countreg_layer_fill_zi <- function(self, fit, model) {
    f <- fit$fit
    zt <- self$results$zeroInflation
    weighted <- isTRUE(f$weighted)
    lrShown <- self$options$seType == "oim" && !weighted
    ic <- function(x) if (weighted) "" else blank_cell(x)
    zt$setRow(rowNo = 1, values = list(ll = "", aic = "", bic = "", zerosPct = 100 * f$zeros_obs, piBar = "", lr = "", p = ""))
    zt$setRow(rowNo = 2, values = list(
        ll = f$ll, aic = ic(f$aic), bic = ic(f$bic), zerosPct = 100 * f$zeros_zi, piBar = f$pi_bar,
        lr = if (lrShown) blank_cell(f$lr_zi) else "", p = if (lrShown) blank_cell(f$lr_zi_p) else ""))
    zt$setRow(rowNo = 3, values = list(
        ll = f$ll_plain, aic = ic(f$aic_plain), bic = ic(f$bic_plain), zerosPct = 100 * f$zeros_plain, piBar = "",
        lr = "", p = ""))
    if (lrShown)
        zt$setNote("p",
            if (isTRUE(f$inflate_intercept_only))
                .("Likelihood-ratio test of no zero inflation. With an inflation equation of the intercept alone, no zero inflation means \u03c0 = 0, the edge of the possible values, so the p-value is half the \u03c7\u00b2(1) upper tail (\u03c7\u0304\u00b2(01)).")
            else
                .("No p-value: without zero inflation the inflation equation's coefficients are not identified, so the likelihood-ratio statistic has no standard distribution. Compare AIC and BIC, or test zero inflation with the intercept alone in the inflation equation."),
            init = FALSE)
}

# The score test's footnote codes, written by countreg_layer_fill_ziscore()
countreg_ziscore_footnote_codes <- c("ziscore_test", "ziscore_baseline", "ziscore_multiple", "ziscore_negative_intercept",
                                     "ziscore_guard", "ziscore_rows", "ziscore_nb1_unavailable")

# The Score Test for Zero Inflation (EXTENSIONS_SPEC.md, Sections 6.2 and
# 6.8): the joint row, the intercept's z, each term's joint row (two or more
# columns) and each column's z, from the estimator's table; the footnotes
# W2 to W8 from its notes. Hidden when the test is not shown or not
# computed (status "hidden" or "unavailable"), whose Notices
# countreg_layer_fill_notes() gives
countreg_layer_fill_ziscore <- function(self, fit, dep) {
    table <- self$results$ziScore
    zs <- fit$ziscore
    if (is.null(zs) || !identical(zs$status, "ok")) {
        table$setVisible(FALSE)
        return(invisible())
    }
    tab <- zs$table
    for (i in seq_len(nrow(tab))) {
        r <- tab[i, ]
        label <- switch(r$type, joint = .("All inflation predictors"), intercept = .("Intercept"), r$label)
        if (r$omitted) {
            table$addRow(rowKey = r$key, values = list(term = label, z = "", chi2 = "", df = "", p = ""))
            table$addFootnote(rowKey = r$key, col = if (r$type == "term") "chi2" else "z",
                if (identical(r$omit_reason, "too_few_columns"))
                    .("No joint test: fewer than two of this term's columns could be tested.")
                else
                    countreg_layer_omit_reason(self, r$omit_reason, dep, TRUE))
        } else {
            table$addRow(rowKey = r$key, values = list(term = label, z = blank_cell(r$z), chi2 = blank_cell(r$chi2),
                                                       df = blank_cell(r$df), p = blank_cell(r$p)))
        }
    }
    ll <- function(x) format(round(x, 2), nsmall = 2)
    notes <- Filter(function(n) n$code %in% countreg_ziscore_footnote_codes, fit$notes)
    codes <- vapply(notes, function(n) n$code, "")
    nb1Unavailable <- "ziscore_nb1_unavailable" %in% codes
    for (n in notes) {
        d <- n$data
        switch(n$code,
            ziscore_test = table$setNote("test",
                .("Score test of this model against a zero-inflated negative binomial model in which the probability of an excess zero depends on the inflation predictors; only this model is fitted. A small p-value means that the data are hard to reconcile with where this model puts the zeros along these predictors. It does not show that some rows are always 0: a group with low counts, a dispersion that changes with a predictor, or a wrong count equation gives the same result. Each predictor's z is conditional on the other inflation predictors."),
                init = FALSE),
            # With NB1 unavailable its log likelihood is not a comparison
            # (it did not converge, or its P(y = 0) underflows): W8 says
            # which model the test uses
            ziscore_baseline = if (!nb1Unavailable) table$setNote("baseline",
                if (identical(d$baseline, "nb1"))
                    jmvcore::format(.("The test uses the negative binomial model with variance proportional to the mean (log likelihood {}), which fits these rows better than this analysis's model ({}); its estimates are not shown."),
                        ll(d$ll_nb1), ll(d$ll_nb2))
                else
                    jmvcore::format(.("The test uses this analysis's model, which fits these rows better (log likelihood {}) than the negative binomial model with variance proportional to the mean ({})."),
                        ll(d$ll_nb2), ll(d$ll_nb1)),
                init = FALSE),
            ziscore_nb1_unavailable = table$setNote("nb1",
                .("The negative binomial model with variance proportional to the mean could not be estimated on these rows, so the test uses this analysis's model."),
                init = FALSE),
            ziscore_multiple = table$setNote("multiple",
                .("With several predictors, some may be flagged by chance: at the 5% level, about 1 in 20 predictors unrelated to the zeros is flagged."),
                init = FALSE),
            ziscore_negative_intercept = table$setNote("negativeIntercept",
                .("The intercept's statistic is negative: this model predicts more zeros than observed. A flagged predictor then more likely reflects the dispersion or the count equation than excess zeros."),
                init = FALSE),
            # W6, the branch of the guard Y3c chose (n0 < 10); its forms for
            # one row and for none approved (2026-11-28)
            ziscore_guard = table$setNote("guard",
                if (d$n0 == 0)
                    jmvcore::format(.("No p-values: no row has {} = 0, so the \u03c7\u00b2 approximation cannot hold."), dep)
                else if (d$n0 == 1)
                    jmvcore::format(.("No p-values: only 1 row has {} = 0, too few for the \u03c7\u00b2 approximation to hold."), dep)
                else
                    jmvcore::format(.("No p-values: only {} rows have {} = 0, too few for the \u03c7\u00b2 approximation to hold."), d$n0, dep),
                init = FALSE),
            ziscore_rows = table$setNote("rows",
                jmvcore::format(.("The test uses the {} rows where every inflation predictor is observed; the other tables use {}."), d$n, d$N),
                init = FALSE))
    }
}

# The Notices and run-time footnotes of countreg_fit()'s notes, in order
countreg_layer_fill_notes <- function(self, fit, dep, notice) {
    # With inflation every term is named with its equation, since a variable
    # can be in both (R3, F11: "x1, x1 (inflation equation)" read as a
    # repeat)
    labelOf <- function(keys) {
        labels <- fit$coefs$label[match(keys, fit$coefs$key)]
        # the score test's candidates, with the model not zero-inflated
        zt <- fit$ziscore$table
        if (!is.null(zt))
            labels[is.na(labels)] <- zt$label[match(keys[is.na(labels)], zt$key)]
        inflate <- startsWith(keys, "eq:inflate|")
        labels[inflate] <- vapply(labels[inflate], function(l) jmvcore::format(.("{} (inflation equation)"), l), "")
        if (any(startsWith(fit$coefs$key, "eq:inflate|")))
            labels[!inflate] <- vapply(labels[!inflate], function(l) jmvcore::format(.("{} (count equation)"), l), "")
        paste(labels, collapse = ", ")
    }
    zi <- isTRUE(self$options$zeroInflated)
    # "Count equation: " before the count equation's messages, with inflation
    # (Z1, Choices 7)
    countEq <- function(text) if (zi) jmvcore::format(.("Count equation: {}"), text) else text
    codes <- vapply(fit$notes, function(x) x$code, character(1))
    perfect <- fit$notes[codes %in% c("level_predicts_perfectly", "inflate_level_all_zero")]
    # No square in the count equation and one in the inflation equation:
    # one Notice for both (text approved 2026-11-28)
    tpMerged <- "turning_point_none" %in% codes && "turning_point_inflation" %in% codes
    if (tpMerged) {
        v <- unique(vapply(fit$notes[codes == "turning_point_inflation"], function(n) n$data$variable, ""))
        notice(jmvcore::NoticeType$INFO,
            if (length(v) == 1)
                jmvcore::format(.("Turning points need a covariate and its square in the count equation. The square of {} in the inflation equation has no turning point."), v)
            else
                jmvcore::format(.("Turning points need a covariate and its square in the count equation. The squares of {} in the inflation equation have no turning point."),
                    tl_and_list(self, v)))
    }
    for (note in fit$notes) {
        d <- note$data
        if (tpMerged && note$code %in% c("turning_point_none", "turning_point_inflation"))
            next
        # the score test's footnotes: countreg_layer_fill_ziscore()
        if (note$code %in% countreg_ziscore_footnote_codes)
            next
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
            # Auxiliary fits that could not be made (R3, N6 and N7): only the
            # test that needs them is blank, with a footnote
            lr_alpha_unavailable = self$results$odTest$setNote("unavailable",
                .("The likelihood-ratio test of \u03b1 = 0 is not available: the Poisson fit did not converge, so the negative binomial fit was started from the method of moments."),
                init = FALSE),
            ll0_unavailable = self$results$modelFit$setNote("ll0",
                .("The likelihood-ratio test and the pseudo R\u00b2 are not available: the model with the intercept only did not converge."),
                init = FALSE),
            zi_lr_unavailable = self$results$zeroInflation$setNote("lrUnavailable",
                .("The likelihood-ratio test of zero inflation is not available: the model without zero inflation did not converge."),
                init = FALSE),
            inflation_ignored = notice(jmvcore::NoticeType$INFO,
                if (self$options$has("ziScore"))
                    jmvcore::format(.("The inflation covariates and factors ({}) are used only when Zero-inflated model or Score test for zero inflation is checked, so they were ignored."),
                        paste(d$variables, collapse = ", "))
                else
                    jmvcore::format(.("The inflation covariates and factors ({}) are used only when Zero-inflated model is checked, so they were ignored."),
                        paste(d$variables, collapse = ", "))),
            # The score test (EXTENSIONS_SPEC.md, Section 6): hidden, with an
            # INFO (W9 to W11), or not computed (text approved 2026-11-28)
            ziscore_weights = notice(jmvcore::NoticeType$INFO,
                .("The score test for zero inflation is not shown with probability weights: it relies on the model's likelihood, which weighted estimation does not use.")),
            ziscore_se = notice(jmvcore::NoticeType$INFO,
                .("The score test for zero inflation is not shown with robust or clustered standard errors: it uses the model-based variance, which those options replace.")),
            ziscore_boundary = notice(jmvcore::NoticeType$INFO,
                .("The score test for zero inflation is not shown: the data show no overdispersion, so the negative binomial model reduces to the Poisson model, where the test is not reliable.")),
            ziscore_unavailable = notice(jmvcore::NoticeType$INFO,
                .("The score test for zero inflation is not available: the fits it needs could not be computed on these rows. The other results are unaffected.")),
            # W12: a degenerate inflation level, the model not zero-inflated
            ziscore_level_degenerate = notice(jmvcore::NoticeType$INFO,
                if (identical(d$kind, "all_zero"))
                    jmvcore::format(.("{} = {}: every row used has {} = 0. The score test flags this level, but the zero-inflated model would leave the level and its rows out."),
                        d$factor, d$level, dep)
                else
                    jmvcore::format(.("{} = {}: no row used has {} = 0. The score test flags this level, but the zero-inflated model cannot estimate it and would stop."),
                        d$factor, d$level, dep)),
            inflate_level_all_zero = notice(jmvcore::NoticeType$WARNING,
                if (d$n == 1)
                    jmvcore::format(.("Inflation equation: {} = {}: its only row has '{}' = 0, so its probability of an excess zero would be 1. The level and its row were left out."),
                        d$factor, d$level, dep)
                else
                    jmvcore::format(.("Inflation equation: {} = {}: all {} of its rows have '{}' = 0, so its probability of an excess zero would be 1. The level and its {} rows were left out."),
                        d$factor, d$level, d$n, dep, d$n)),
            starts_differ = notice(jmvcore::NoticeType$INFO,
                .("Two starting values reached different maxima; the higher one is reported.")),
            inflation_boundary = notice(jmvcore::NoticeType$INFO,
                .("The estimated probability of an excess zero is 0: the data show no zero inflation beyond the count model's, so the model without zero inflation is reported.")),
            dep_not_integer = notice(jmvcore::NoticeType$INFO,
                if (d$n == 1)
                    jmvcore::format(.("1 value of '{}' is not a whole number, so the model is fitted by Poisson pseudo-maximum likelihood. The coefficients are valid if the model for the mean is right, but the model-based standard errors, the likelihood-ratio tests, AIC, BIC and the goodness-of-fit tests assume counts. Use robust standard errors."), dep)
                else
                    jmvcore::format(.("{} values of '{}' are not whole numbers, so the model is fitted by Poisson pseudo-maximum likelihood. The coefficients are valid if the model for the mean is right, but the model-based standard errors, the likelihood-ratio tests, AIC, BIC and the goodness-of-fit tests assume counts. Use robust standard errors."), d$n, dep)),
            level_predicts_perfectly = notice(jmvcore::NoticeType$WARNING, countEq(
                if (d$n == 1)
                    jmvcore::format(.("{} = {}: its only row has '{}' = 0, so its coefficient would be minus infinity. The level and its row were left out."),
                        d$factor, d$level, dep)
                else
                    jmvcore::format(.("{} = {}: all {} of its rows have '{}' = 0, so its coefficient would be minus infinity. The level and its {} rows were left out."),
                        d$factor, d$level, d$n, dep, d$n))),
            reference_changed = {
                first <- ols_factor_levels(self$data, d$factor)[[1]][1]
                dropped <- any(vapply(perfect, function(p) identical(p$data$factor, d$factor) &&
                                          identical(p$data$level, first), logical(1)))
                notice(jmvcore::NoticeType$INFO,
                    if (dropped)
                        jmvcore::format(.("The first level of {} was left out because all of its rows have '{}' = 0, so {} is the reference level."), d$factor, dep, d$level)
                    else
                        jmvcore::format(.("The first level of {} has no observations in the estimation sample, so {} is the reference level."), d$factor, d$level))
            },
            alpha_boundary = notice(jmvcore::NoticeType$INFO,
                if (isTRUE(d$zero_inflated))
                    .("The data show no overdispersion beyond the zero inflation: the likelihood is largest at \u03b1 = 0, the zero-inflated Poisson model, so the estimates are its estimates. Poisson Regression with a zero-inflated model gives the same coefficients.")
                else
                    .("The data show no overdispersion: the negative binomial likelihood is largest at \u03b1 = 0, the Poisson model, so the estimates are the Poisson estimates. Poisson Regression gives the same coefficients.")),
            few_clusters = notice(jmvcore::NoticeType$WARNING,
                jmvcore::format(.("There are only {} clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."), d$G)),
            no_slopes = self$results$modelFit$setNote("noSlopes",
                .("With no predictors there is no slope coefficient to test."), init = FALSE),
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

# Map a rejection code to a translated message and stop with it
countreg_layer_reject <- function(self, err, dep, model) {
    d <- err$data
    value <- function(x) format(x, digits = 7)
    zi <- isTRUE(self$options$zeroInflated)
    # "Count equation: " before the count equation's messages, with inflation
    # (Z1, Choices 7)
    countEq <- function(text) if (zi) jmvcore::format(.("Count equation: {}"), text) else text
    # Term labels as a list: "a", "a and b", "a, b and c"
    termList <- function(x) if (length(x) <= 1) x else
        jmvcore::format(.("{} and {}"), paste(x[-length(x)], collapse = ", "), x[length(x)])
    message <- layer_reject_message(self, err$code, d)
    if (is.null(message)) {
        message <- switch(err$code,
            dep_not_numeric = jmvcore::format(.("The dependent variable '{}' must be numeric: a count, 0, 1, 2 and so on."), dep),
            dep_negative = if (d$n == 1)
                    jmvcore::format(.("'{}' is a count and cannot be negative, but 1 of its values is below 0 ({})."), dep, value(d$min))
                else
                    jmvcore::format(.("'{}' is a count and cannot be negative, but {} of its values are below 0 (the smallest is {})."),
                        dep, d$n, value(d$min)),
            dep_all_zero = jmvcore::format(.("'{}' is 0 in every row used, so the model cannot be estimated."), dep),
            zi_no_zeros = jmvcore::format(.("'{}' is never 0 in the rows used, so there are no zeros to model. Untick Zero-inflated model."), dep),
            inflate_level_all_positive = if (d$n == 1)
                    jmvcore::format(.("Inflation equation: the only row with {} = {} has '{}' above 0, so its probability of an excess zero would be 0 and its coefficient minus infinity. Remove {} from the inflation factors."),
                        d$factor, d$level, dep, d$factor)
                else
                    jmvcore::format(.("Inflation equation: every one of the {} rows with {} = {} has '{}' above 0, so its probability of an excess zero would be 0 and its coefficient minus infinity. Remove {} from the inflation factors."),
                        d$n, d$factor, d$level, dep, d$factor),
            inflate_separation_split = if (!is.null(d$term)) jmvcore::format(
                if (d$direction == "zeros_above")
                    .("Inflation equation: {} separates the zeros of '{}' from the other counts: every row with '{}' = 0 has {} at or above {}, and every row with '{}' above 0 has it at or below {}. Its inflation coefficient would be infinite. Remove {} from the inflation model terms.")
                else
                    .("Inflation equation: {} separates the zeros of '{}' from the other counts: every row with '{}' = 0 has {} at or below {}, and every row with '{}' above 0 has it at or above {}. Its inflation coefficient would be infinite. Remove {} from the inflation model terms."),
                d$term, dep, dep, d$term, value(d$value), dep, value(d$value), d$term)
            else jmvcore::format(
                if (d$direction == "zeros_above")
                    .("Inflation equation: {} separates the zeros of '{}' from the other counts: every row with '{}' = 0 has {} at or above {}, and every row with '{}' above 0 has it at or below {}. Its inflation coefficient would be infinite. Remove {} from the inflation covariates.")
                else
                    .("Inflation equation: {} separates the zeros of '{}' from the other counts: every row with '{}' = 0 has {} at or below {}, and every row with '{}' above 0 has it at or above {}. Its inflation coefficient would be infinite. Remove {} from the inflation covariates."),
                d$variable, dep, dep, d$variable, value(d$value), dep, value(d$value), d$variable),
            inflation_not_identified = {
                labels <- vapply(d$labels, function(l) if (l == "ln alpha") .("ln \u03b1") else l, "", USE.NAMES = FALSE)
                rising <- if (length(labels) == 0)
                        .("Inflation equation: the likelihood keeps rising as some inflation coefficients go to plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows.")
                    else if (length(labels) == 1)
                        jmvcore::format(.("Inflation equation: the likelihood keeps rising as the coefficient of {} goes to plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows."),
                            labels)
                    else
                        jmvcore::format(.("Inflation equation: the likelihood keeps rising as the coefficients of {} go to plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows."),
                            termList(labels))
                why <- jmvcore::format(.("This happens when the inflation predictors separate the zeros of '{}' from the other counts, or when some rows show no excess zeros beyond the count model's."),
                    dep)
                # With the inflation intercept among the terms named, the
                # remedy names the inflation equation's other variables (the
                # owner, after Z4), or, with the intercept alone, the model
                # without inflation
                keys <- if (is.null(d$keys)) character(0) else d$keys
                remedy <- if ("eq:inflate|intercept" %in% keys) {
                    vars <- unique(stats::na.omit(vapply(sub("^eq:inflate\\|", "", keys[startsWith(keys, "eq:inflate|")]),
                                                         countreg_layer_key_variable, "", USE.NAMES = FALSE)))
                    if (length(vars) == 0)
                        .("Fit the model without zero inflation.")
                    else
                        jmvcore::format(.("Remove {} from the inflation equation, or fit the model without zero inflation."),
                            termList(vars))
                } else
                    .("Remove one or more inflation predictors, or fit the model without zero inflation.")
                paste(rising, why, remedy)
            },
            # Zero-inflated Poisson needs a count (Z1, Choices 1); Poisson
            # regression without inflation does not
            dep_not_integer = if (zi && model == "poisson" && d$n == 1)
                    jmvcore::format(.("The zero-inflated model needs a count, but 1 value of '{}' is not a whole number ({}). Untick Zero-inflated model to fit Poisson regression, which allows it."),
                        dep, value(d$example))
                else if (zi && model == "poisson")
                    jmvcore::format(.("The zero-inflated model needs a count, but {} values of '{}' are not whole numbers (for example {}). Untick Zero-inflated model to fit Poisson regression, which allows them."),
                        d$n, dep, value(d$example))
                else if (d$n == 1)
                    jmvcore::format(.("Negative binomial regression needs a count, but 1 value of '{}' is not a whole number ({}). Poisson Regression can fit an outcome that is not a count."),
                        dep, value(d$example))
                else
                    jmvcore::format(.("Negative binomial regression needs a count, but {} values of '{}' are not whole numbers (for example {}). Poisson Regression can fit an outcome that is not a count."),
                        d$n, dep, value(d$example)),
            exposure_not_positive = if (d$n == 1)
                    jmvcore::format(.("The exposure '{}' must be greater than 0, but 1 row has a value at or below 0."), d$variable)
                else
                    jmvcore::format(.("The exposure '{}' must be greater than 0, but {} rows have values at or below 0."), d$variable, d$n),
            exposure_and_offset = .("Use an exposure or an offset, not both. An exposure e is the same as an offset of ln(e)."),
            separation_split = countEq(jmvcore::format(
                if (d$direction == "zeros_above")
                    .("{} predicts zeros of '{}' perfectly: every row with '{}' above 0 has {} = {}, and all {} rows with {} above {} have '{}' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model.")
                else
                    .("{} predicts zeros of '{}' perfectly: every row with '{}' above 0 has {} = {}, and all {} rows with {} below {} have '{}' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                d$variable, dep, dep, d$variable, value(d$value), d$n, d$variable, value(d$value), dep, d$variable)),
            # With inflation the after-fit rule names the count equation's
            # terms of a diverging direction, without a count of rows
            separation_combination = countEq(if (length(d$labels) > 0 && !is.na(d$n))
                    jmvcore::format(.("A combination of {} is the same for every row with '{}' above 0 and moves {} rows with '{}' = 0 in one direction only, so the coefficients would be infinite. Remove one or more of these predictors."),
                        paste(d$labels, collapse = ", "), dep, d$n, dep)
                else if (length(d$labels) > 0)
                    jmvcore::format(.("A combination of {} predicts some zeros of '{}' perfectly, so the coefficients would be infinite. Remove one or more of these predictors."),
                        paste(d$labels, collapse = ", "), dep)
                else
                    jmvcore::format(.("A combination of the predictors predicts some zeros of '{}' perfectly, so the coefficients would be infinite. Remove one or more of the predictors."), dep)),
            not_converged = if (identical(d$status, "singular"))
                    .("The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict zeros of the outcome perfectly, or are nearly collinear.")
                else
                    jmvcore::format(
                        .("The estimates did not converge after {} iterations. Check for predictors that nearly predict zeros of the outcome perfectly, or that have very large values; rescaling them can help."),
                        d$iterations),
            weights_se_not_allowed = .("Probability weights require Robust or Clustered standard errors."),
            .("The model could not be estimated."))
    }
    layer_stop(message)
}

# The footnote on the standard errors (COUNT_SPEC Section 3, "SE footnotes";
# with inflation, Section 9, Z1, "SE footnotes with inflation")
countreg_layer_se_note <- function(self, model, dep, zi = FALSE) {
    # ZIP's estimates, unlike Poisson's, need the whole model to be right
    zipNote <- if (zi && model == "poisson")
        paste0(" ", .("Unlike Poisson regression's, the zero-inflated model's estimates need the whole model to be right; robust standard errors protect the inference about the fitted model, not the model itself."))
    else ""
    note <- switch(self$options$seType,
        robust = paste0(jmvcore::format(
            .("Robust standard errors, with the small-sample adjustment n/(n - 1). They allow any variance of '{}' given the predictors, but assume that the observations are independent; for grouped observations choose Clustered. z tests and normal-based confidence intervals."),
            dep), zipNote),
        cluster = paste0(jmvcore::format(
            .("Cluster-robust standard errors by {}, with the adjustment G/(G - 1). They allow any variance and any correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence intervals."),
            if (is.null(self$options$cluster)) .("the cluster variable") else self$options$cluster), zipNote),
        oim = if (zi && model == "nb2")
                .("Model-based standard errors, from the observed information of both equations and ln \u03b1 together. They assume that the zero-inflated negative binomial model holds exactly. z tests and normal-based confidence intervals.")
            else if (zi)
                .("Model-based standard errors, from the observed information of both equations. They assume that the zero-inflated Poisson model holds exactly. Counts that vary more than it allows make them too small; robust standard errors, the default, do not need the assumption. z tests and normal-based confidence intervals.")
            else if (model == "nb2")
                jmvcore::format(
                    .("Model-based standard errors, from the observed information of the coefficients and ln \u03b1 together. They assume that the variance of '{}' given the predictors is E + \u03b1E\u00b2, with E the predicted mean. z tests and normal-based confidence intervals."),
                    dep)
            else
                jmvcore::format(
                    .("Model-based standard errors, from the observed information. They assume that the variance of '{}' given the predictors equals its predicted mean. Counts often vary more than that, and then these standard errors are too small. Robust standard errors, the default, do not need the assumption. z tests and normal-based confidence intervals."),
                    dep))
    weights <- self$options$weights
    if (is.null(weights))
        return(note)
    paste(note, jmvcore::format(.("Estimates are weighted by {} (probability weights)."), weights))
}

# Syntax mode: seType is always written, because the two analyses' defaults
# differ (COUNT_SPEC Section 3, "Syntax mode"); with the zero-inflated model
# inflLink is always written too, as fractional regression writes its link
# (Section 9, Z1, "Syntax mode"), and without it never (it changes nothing);
# the variable options are quoted (layer_common.R). NULL for any other
# option, which the analysis leaves to jmvcore
countreg_layer_sourcify <- function(option, options) {
    if (option$name == "seType")
        return(paste0("seType = ", encodeString(option$value, quote = '"')))
    if (option$name == "inflLink")
        return(if (isTRUE(options$zeroInflated)) paste0("inflLink = ", encodeString(option$value, quote = '"')) else "")
    layer_sourcify_variables(option, c("dep", "covs", "factors", "exposure", "offset", "cluster", "weights",
                                       "inflCovs", "inflFactors", "cmeFocal", "cmeModerator", "mpVar", "mpLines"))
}

# The variable of a term key: cov:<name>, or fac:<characters in
# name>:<name>:<level> (term_key_cov() and term_key_fac(), ols_design.R); NA
# for any other key, such as the intercept's
countreg_layer_key_variable <- function(key) {
    if (startsWith(key, "cov:"))
        return(substring(key, 5))
    # a transformed covariate (log:<name>, ihs:<name>; Y3a finding 2)
    if (startsWith(key, "log:") || startsWith(key, "ihs:"))
        return(substring(key, 5))
    if (startsWith(key, "fac:")) {
        rest <- substring(key, 5)
        n <- as.integer(sub(":.*$", "", rest))
        return(substr(sub("^[0-9]+:", "", rest), 1, n))
    }
    NA_character_
}

countreg_layer_vars <- function(x) {
    if (is.null(x)) character(0) else unlist(x)
}
