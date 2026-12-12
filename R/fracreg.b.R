# fracreg.b.R
#
# The jamovi binding for the fractional regression analysis
# (FRACTIONAL_SPEC.md, Section 3). It handles options and results only:
# estimation is fracreg_fit() in R/fracreg_fit.R, and the coefficient rows
# come from ols_terms() in R/ols_design.R, shared with the estimator so their
# keys cannot diverge (CLAUDE.md, hard rule 6). Notices, the shared rejection
# messages, syntax quoting and blank cells come from R/layer_common.R.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so all messages are built inside the methods below or in the shared
# helpers, which take the analysis as `self`. Non-ASCII characters are
# written as escapes (\u03c7 is chi, \u00b2 is a superscript 2).

fracregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "fracregClass",
    inherit = fracregBase,
    private = list(
        .noticeCount = 0,

        .init = function() {
            covs <- private$.covs()
            factors <- private$.factors()
            weighted <- !is.null(self$options$weights)
            results <- self$results

            # Rows from the variables and their levels alone: in jamovi .init()
            # sees the columns and their levels but no rows
            # the engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3):
            # with no declared terms, 1.0.0's
            levels <- ols_factor_levels(self$data, factors)
            terms <- tl_coef_rows(self, covs, factors)
            for (i in seq_len(nrow(terms))) {
                results$coefs$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))
                results$oddsRatios$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))
            }
            effects <- tl_effect_rows(self, covs, factors)
            tl_add_rows(results$ame, effects)
            tl_add_rows(results$mem, effects)
            for (v in tl_model_factors(self, covs, factors)) {
                for (lev in levels[[v]])
                    results$predMargins$addRow(rowKey = term_key_fac(v, lev), values = list(factor = v, level = lev))
            }
            summary <- results$outcomeSummary
            summary$setRow(rowNo = 1, values = list(value = "0"))
            summary$setRow(rowNo = 2, values = list(value = .("Between 0 and 1")))
            summary$setRow(rowNo = 3, values = list(value = "1"))
            summary$getColumn("wpct")$setVisible(weighted)
            summary$setNote("rows", .("The rows used to fit the model."), init = TRUE)

            ciTitle <- jmvcore::format(.("{}% Confidence Interval"), self$options$ciWidth)
            for (table in list(results$coefs, results$oddsRatios, results$ame, results$mem, results$predMargins,
                               results$cme, results$cmeDiff, results$turningPoints)) {
                table$getColumn("lower")$setSuperTitle(ciTitle)
                table$getColumn("upper")$setSuperTitle(ciTitle)
            }

            # Footnotes that depend on options only. The fit statistic is the
            # log pseudolikelihood and the model test is Wald in every fit
            # (FD1; the spec's exception 2), so no title changes
            fitTable <- results$modelFit
            fitTable$setNote("test",
                .("Wald test of the slopes using the selected standard errors, \u03c7\u00b2 on the number of slopes."),
                init = TRUE)
            fitTable$setNote("devianceR2",
                .("Deviance R\u00b2 = 1 - D/D0, where D = 2(llsat - ll) is the model's deviance and D0 = 2(llsat - ll0) that of the intercept-only model; llsat is the largest possible log pseudolikelihood, reached when every predicted mean equals the outcome. It runs from 0 to 1 and, for a 0/1 outcome, equals McFadden's pseudo R\u00b2."),
                init = TRUE)
            fitTable$setNote("pseudolikelihood",
                .("The estimates maximize a log pseudolikelihood: the log likelihood of a 0/1 outcome, applied to an outcome between 0 and 1. It is not a true likelihood, so likelihood-ratio tests, AIC and BIC are not available."),
                init = TRUE)
            if (self$options$seType == "cluster")
                fitTable$setNote("clusters",
                    .("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution."),
                    init = TRUE)

            dep <- private$.depName()
            results$coefs$setNote("model",
                if (self$options$link == "logit")
                    jmvcore::format(.("The model is for the mean of '{}': E({} | predictors) = F(xb), where F is the logistic distribution function, so every predicted mean lies between 0 and 1."), dep, dep)
                else
                    jmvcore::format(.("The model is for the mean of '{}': E({} | predictors) = F(xb), where F is the standard normal distribution function, so every predicted mean lies between 0 and 1."), dep, dep),
                init = TRUE)
            seNote <- private$.seTypeNote(dep)
            for (table in list(results$coefs, results$oddsRatios, results$ame, results$mem, results$predMargins, results$cme))
                table$setNote("seType", seNote, init = TRUE)
            results$oddsRatios$setNote("oddsRatios",
                jmvcore::format(.("Odds ratios, exp(coefficient): the factor by which a one-unit increase multiplies the odds of the mean of '{}', E/(1 - E), with E its predicted mean."), dep),
                init = TRUE)
            results$oddsRatios$setNote("intercept",
                .("The intercept row is the odds of the mean, E/(1 - E), when every covariate is 0 and every factor is at its reference level."),
                init = TRUE)
            results$ame$setNote("effects", jmvcore::format(
                .("Effects on the mean of '{}'. For a covariate, the average derivative; for a factor level, the average change in the mean from the reference level. An effect of 0.05 is 5 percentage points. Delta-method standard errors."),
                dep), init = TRUE)
            results$mem$setNote("effects", jmvcore::format(
                .("Effects on the mean of '{}'. For a covariate, the derivative at the means; for a factor level, the change in the mean from the reference level at the means. An effect of 0.05 is 5 percentage points. Delta-method standard errors."),
                dep), init = TRUE)
            results$mem$setNote("at",
                .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."),
                init = TRUE)
            # With no factors the table has no rows, and jamovi shows no
            # footnote on it: it is hidden, and .run() gives the Notice
            if (length(factors) == 0)
                results$predMargins$setVisible(FALSE)
            else
                results$predMargins$setNote("margins",
                    jmvcore::format(.("The average predicted mean of '{}' with every row set to the given level."), dep),
                    init = TRUE)
            # With no predictors the two marginal-effects tables have no rows:
            # hidden too, with one Notice from .run()
            if (length(covs) + length(factors) == 0) {
                results$ame$setVisible(FALSE)
                results$mem$setVisible(FALSE)
            }
            # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R)
            dl_init(self, "fracreg")
        },

        .run = function() {
            dep <- self$options$dep
            if (is.null(dep))
                return()

            covs <- private$.covs()
            factors <- private$.factors()
            seType <- self$options$seType
            cluster <- if (seType == "cluster") self$options$cluster else NULL
            weights <- self$options$weights

            # The outcome, covariates and weight to numbers before listwise
            # deletion (in fracreg_fit), as in ols.b.R: a Nominal or Ordinal
            # integer outcome is used by its numeric codes, with a Notice
            # (decision D4). One that toNumeric() cannot convert stays a
            # factor, and fracreg_fit() rejects it.
            data <- self$data
            depCoded <- is.factor(data[[dep]])
            for (v in c(dep, covs, weights))
                data[[v]] <- jmvcore::toNumeric(data[[v]])
            depCoded <- depCoded && is.numeric(data[[dep]])

            fit <- tryCatch(
                tl_with_terms(self, fracreg_fit, data, dep, covs, factors, link = self$options$link, seType = seType,
                            cluster = cluster, weights = weights, ciWidth = self$options$ciWidth),
                raidermetrics_reject = function(e) e)
            if (inherits(fit, "raidermetrics_reject"))
                private$.reject(fit, dep)

            private$.noticeCount <- 0
            if (data_weights_ignored(private$.weightsStatus))
                private$.notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
            if (seType != "cluster" && !is.null(self$options$cluster))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it."), self$options$cluster))
            if (depCoded)
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable."), dep))
            private$.fillModelFit(fit)
            private$.fillOutcomeSummary(fit, dep)
            private$.fillTerms(self$results$coefs, fit$coefs)
            if (!is.null(fit$odds_ratios)) {
                private$.fillTerms(self$results$oddsRatios, fit$odds_ratios)
                layer_ratio_overflow(self, self$results$oddsRatios, fit$odds_ratios, "or", private$.notice)
            }
            private$.fillTerms(self$results$ame, fit$ame)
            private$.fillTerms(self$results$mem, fit$mem)
            private$.fillTerms(self$results$predMargins, fit$pred_margins)
            # 1.1.0's tables and footnotes (INTERACTIONS_SPEC.md, Section 6.3)
            tl_effect_notes(self, self$results$ame, self$results$mem)
            tl_ratio_note(self, self$results$oddsRatios, fit)
            tl_fill_cme(self, fit, self$results$cme, self$results$cmeDiff, scaleWord = .("the predicted mean"))
            tl_fill_tp(self, fit, self$results$turningPoints)
            tl_fill_tests(self, fit, self$results$termTests, "terms")
            tl_fill_tests(self, fit, self$results$varTests, "variables")
            refs <- fit$fit$reference_levels
            for (v in names(refs)) {
                self$results$coefs$setNote(paste0("reference", match(v, names(refs))),
                    jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
            }
            private$.fillNotes(fit, dep)
            if (length(covs) + length(factors) == 0)
                layer_empty_table(list(self$results$ame, self$results$mem), c(self$options$ame, self$options$mem),
                                  layer_no_predictors_text(self), private$.notice)
            if (length(factors) == 0)
                layer_empty_table(self$results$predMargins, self$options$predMargins, layer_no_factors_text(self), private$.notice)
            # 1.2.0: the link test, elasticities and plots (R/diag_layer.R)
            ey <- paste0("E(", dep, ")")
            dl_run(self, "fracreg", fit, data,
                   list(dep = dep, covs = covs, factors = factors, link = self$options$link, seType = seType, cluster = cluster,
                        weights = weights, modelTerms = tl_model_terms(self), transforms = tl_transforms(self)),
                   private$.notice, list(depName = dep, ylab = ey, effectOn = ey))
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        .fillModelFit = function(fit) {
            f <- fit$fit
            self$results$modelFit$setRow(rowNo = 1, values = list(
                n = f$n, ll = f$ll, r2dev = f$r2_dev, chi2 = blank_cell(f$chi2), df = f$chi2_df,
                p = blank_cell(f$chi2_p), nclust = blank_cell(f$n_clusters)))
            if (f$weighted)
                self$results$modelFit$setNote("sumWeights",
                    jmvcore::format(.("Sum of weights: {}."), format(f$sum_w, digits = 7, big.mark = ",")),
                    init = FALSE)
        },

        # The rows at 0, between 0 and 1, and at 1, in that order, and the
        # mean of the outcome (weighted with weights)
        .fillOutcomeSummary = function(fit, dep) {
            tab <- fit$outcome_summary
            summary <- self$results$outcomeSummary
            for (i in seq_len(nrow(tab))) {
                summary$setRow(rowNo = i, values = list(
                    n = tab$n[i], pct = tab$percent[i], wpct = blank_cell(100 * tab$weighted_share[i])))
            }
            mean <- format(fit$fit$y_mean, digits = 7)
            summary$setNote("mean",
                if (fit$fit$weighted) jmvcore::format(.("Weighted mean of '{}': {}."), dep, mean)
                else jmvcore::format(.("Mean of '{}': {}."), dep, mean),
                init = FALSE)
        },

        # Fill a table of terms from one of fracreg_fit()'s tables, by key.
        # setRow() skips values with no column, so the z and p of the
        # predictive margins (a table without those columns) are not shown
        .fillTerms = function(table, tab) {
            for (i in seq_len(nrow(tab))) {
                key <- tab$key[i]
                if (tab$omitted[i]) {
                    table$setRow(rowKey = key, values = list(
                        est = .("omitted"), se = NA, z = NA, p = NA, lower = NA, upper = NA))
                    table$addFootnote(rowKey = key, col = "est", private$.omitReason(tab$omit_reason[i]))
                } else {
                    table$setRow(rowKey = key, values = list(
                        est = tab$estimate[i], se = blank_cell(tab$se[i]), z = blank_cell(tab$z[i]),
                        p = blank_cell(tab$p[i]), lower = blank_cell(tab$lower[i]), upper = blank_cell(tab$upper[i])))
                    layer_se_zero_note(self, table, key, tab$estimate[i], tab$se[i], tab$z[i])
                }
            }
        },

        .fillNotes = function(fit, dep) {
            labelOf <- function(keys) paste(fit$coefs$label[match(keys, fit$coefs$key)], collapse = ", ")
            codes <- vapply(fit$notes, function(x) x$code, character(1))
            perfect <- fit$notes[codes == "level_predicts_perfectly"]
            for (note in fit$notes) {
                d <- note$data
                terms <- tl_notice(self, note$code, d, fit)
                if (identical(terms, "footnote"))
                    next
                if (!is.null(terms)) {
                    private$.notice(terms[[1]], terms[[2]])
                    next
                }
                shared <- layer_shared_notice(self, note$code, d, labelOf)
                if (!is.null(shared)) {
                    private$.notice(shared[[1]], shared[[2]])
                    next
                }
                switch(note$code,
                    dep_binary = private$.notice(jmvcore::NoticeType$INFO,
                        if (self$options$link == "logit")
                            jmvcore::format(.("'{}' takes only the values 0 and 1 in the rows used, so the estimates equal those of a binary logit with the same standard errors. Binary Regression (Logit/Probit) also offers likelihood-ratio tests and a classification table for a 0/1 outcome."), dep)
                        else
                            jmvcore::format(.("'{}' takes only the values 0 and 1 in the rows used, so the estimates equal those of a binary probit with the same standard errors. Binary Regression (Logit/Probit) also offers likelihood-ratio tests and a classification table for a 0/1 outcome."), dep)),
                    level_predicts_perfectly = private$.notice(jmvcore::NoticeType$WARNING,
                        if (d$n == 1)
                            jmvcore::format(.("{} = {} predicts the outcome perfectly: its only row has '{}' = {}. The level and its row were left out."),
                                d$factor, d$level, dep, d$outcome)
                        else
                            jmvcore::format(.("{} = {} predicts the outcome perfectly: all {} of its rows have '{}' = {}. The level and its rows were left out."),
                                d$factor, d$level, d$n, dep, d$outcome)),
                    reference_changed = {
                        first <- ols_factor_levels(self$data, d$factor)[[1]][1]
                        dropped <- any(vapply(perfect, function(p) identical(p$data$factor, d$factor) &&
                                                  identical(p$data$level, first), logical(1)))
                        private$.notice(jmvcore::NoticeType$INFO,
                            if (dropped)
                                jmvcore::format(.("The first level of {} was left out because it predicts the outcome perfectly, so {} is the reference level."), d$factor, d$level)
                            else
                                jmvcore::format(.("The first level of {} has no observations in the estimation sample, so {} is the reference level."), d$factor, d$level))
                    },
                    few_clusters = private$.notice(jmvcore::NoticeType$WARNING,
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
        },

        # Map a rejection code to a translated message and stop with it
        .reject = function(err, dep) {
            d <- err$data
            value <- function(x) format(x, digits = 7)
            # A value outside [0, 1] with at least 7 digits, and more when 7
            # would round it into [0, 1] (1 + 1e-9 would show as 1)
            outside <- function(x) {
                for (digits in 7:17) {
                    s <- format(x, digits = digits)
                    shown <- as.numeric(s)
                    if (shown < 0 || shown > 1) return(s)
                }
                s
            }
            message <- layer_reject_message(self, err$code, d)
            if (is.null(message)) {
                message <- switch(err$code,
                    dep_out_of_range = {
                        text <- if (d$n == 1)
                            jmvcore::format(.("'{}' must lie between 0 and 1, but 1 of its values is outside that range ({})."),
                                dep, outside(d$min))
                        else
                            jmvcore::format(.("'{}' must lie between 0 and 1, but {} of its values are outside that range (from {} to {})."),
                                dep, d$n, outside(d$min), outside(d$max))
                        if (isTRUE(d$percent))
                            text <- paste(text, jmvcore::format(.("If '{}' is a percentage, divide it by 100."), dep))
                        text
                    },
                    dep_not_numeric = {
                        text <- jmvcore::format(.("The dependent variable '{}' must be numeric, with every value between 0 and 1."), dep)
                        if (isTRUE(d$binary01))
                            text <- paste(text, .("Its values are 0 and 1, so Binary Regression (Logit/Probit) also fits it."))
                        text
                    },
                    dep_constant = jmvcore::format(.("The dependent variable '{}' takes only one value ({}) in the rows used, so the model cannot be estimated."),
                        dep, value(d$value)),
                    separation_split = jmvcore::format(
                        if (d$direction == "zeros_below")
                            .("{} predicts the zeros and ones of '{}' perfectly: every row with '{}' between 0 and 1 has {} = {}, the rows with '{}' = 0 have {} at or below {}, and the rows with '{}' = 1 have it at or above {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model.")
                        else
                            .("{} predicts the zeros and ones of '{}' perfectly: every row with '{}' between 0 and 1 has {} = {}, the rows with '{}' = 0 have {} at or above {}, and the rows with '{}' = 1 have it at or below {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                        d$variable, dep, dep, d$variable, value(d$value), dep, d$variable, value(d$value), dep, value(d$value), d$variable),
                    separation_complete = jmvcore::format(
                        if (d$direction == "above")
                            .("{} predicts the outcome perfectly: '{}' is 1 exactly when {} is greater than {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model.")
                        else
                            .("{} predicts the outcome perfectly: '{}' is 1 exactly when {} is less than {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                        d$variable, dep, d$variable, value(d$value), d$variable),
                    separation_quasi = jmvcore::format(
                        if (d$direction == "above")
                            .("{} predicts the outcome perfectly except at {} = {}: every row above that value has '{}' = 1 and every row below it has '{}' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove {}, or, if it is a 0/1 indicator, move it to Factors.")
                        else
                            .("{} predicts the outcome perfectly except at {} = {}: every row below that value has '{}' = 1 and every row above it has '{}' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove {}, or, if it is a 0/1 indicator, move it to Factors."),
                        d$variable, d$variable, value(d$value), dep, dep, d$variable),
                    separation_combination = jmvcore::format(
                        .("A combination of the predictors predicts the outcome perfectly for {} rows (their predicted means are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors."),
                        d$n),
                    not_converged = if (identical(d$status, "singular"))
                        .("The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict the outcome perfectly, or are nearly collinear.")
                    else
                        jmvcore::format(
                            .("The estimates did not converge after {} iterations. Check for predictors that nearly predict the outcome perfectly, or that have very large values; rescaling them can help."),
                            d$iterations),
                    weights_se_not_allowed = .("Probability weights require Robust or Clustered standard errors."),
                    .("The model could not be estimated."))
            }
            layer_stop(message)
        },

        .notice = function(type, content) {
            private$.noticeCount <- private$.noticeCount + 1
            layer_notice(self, private$.noticeCount, type, content)
        },

        .seTypeNote = function(dep) {
            note <- switch(self$options$seType,
                robust = jmvcore::format(
                    .("Robust standard errors, with the small-sample adjustment n/(n - 1). They allow any variance of '{}' given the predictors, but assume that the observations are independent; for grouped observations, such as people within households, choose Clustered. z tests and normal-based confidence intervals."),
                    dep),
                cluster = jmvcore::format(
                    .("Cluster-robust standard errors by {}, with the adjustment G/(G - 1). They allow any variance and any correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence intervals."),
                    if (is.null(self$options$cluster)) .("the cluster variable") else self$options$cluster),
                oim = jmvcore::format(
                    .("Model-based standard errors, from the observed information. They assume that the variance of '{}' given the predictors is E(1 - E), with E its predicted mean, as for a 0/1 outcome. For an outcome between 0 and 1 that rarely holds, and these standard errors can be far too large or far too small. Robust standard errors, the default, do not need it. z tests and normal-based confidence intervals."),
                    dep))
            weights <- self$options$weights
            if (is.null(weights))
                return(note)
            paste(note, jmvcore::format(.("Estimates are weighted by {} (probability weights)."), weights))
        },

        .omitReason = function(reason) {
            switch(reason,
                collinear = .("Omitted because of perfect collinearity with earlier terms."),
                absent = .("Omitted: this level has no observations in the estimation sample."),
                reference = .("Omitted: this level is the reference level, because the first level is not in the estimation sample."),
                perfect = .("Omitted: this level predicts the outcome perfectly, so it and its rows were left out."),
                {
                    text <- tl_omit_text(self, reason)
                    if (is.null(text)) .("Omitted.") else text
                })
        },

        # Syntax mode: seType is always written, because this analysis's
        # default (Robust) differs from the other analyses' (decision D8);
        # the variable options are quoted (layer_common.R); the rest is left
        # to jmvcore, which leaves out options at their defaults
        .sourcifyOption = function(option) {
            if (option$name == "seType")
                return(paste0("seType = ", encodeString(option$value, quote = '"')))
            source <- layer_sourcify_variables(option, c("dep", "covs", "factors", "cluster", "weights", "cmeFocal", "cmeModerator", "mpVar", "mpLines"))
            if (!is.null(source))
                return(source)
            source <- tl_sourcify(self, option)
            if (!is.null(source))
                return(source)
            super$.sourcifyOption(option)
        },

        # The outcome's name for the footnotes set in .init(), before any fit
        .depName = function() {
            dep <- self$options$dep
            if (is.null(dep)) .("the dependent variable") else dep
        },

        .covs = function() {
            x <- self$options$covs
            if (is.null(x)) character(0) else unlist(x)
        },

        .factors = function() {
            x <- self$options$factors
            if (is.null(x)) character(0) else unlist(x)
        })
)
