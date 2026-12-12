# binreg.b.R
#
# The jamovi binding for the binary regression analysis (LOGIT_SPEC.md,
# Section 3). It handles options and results only: estimation is binreg_fit()
# in R/binreg_fit.R, and the coefficient rows come from ols_terms() in
# R/ols_design.R, shared with the estimator so their keys cannot diverge
# (CLAUDE.md, hard rule 6). Notices, the shared rejection messages, syntax
# quoting and blank cells come from R/layer_common.R.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so all messages are built inside the methods below or in the shared
# helpers, which take the analysis as `self`. Non-ASCII characters are
# written as escapes (\u03c7 is chi, \u00b2 is a superscript 2).

binregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "binregClass",
    inherit = binregBase,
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
            counts <- results$classification$classCounts
            counts$setRow(rowNo = 1, values = list(observed = .("Event")))
            counts$setRow(rowNo = 2, values = list(observed = .("Non-event")))
            counts$setRow(rowNo = 3, values = list(observed = .("Total")))
            stats <- results$classification$classStats
            statLabels <- c(.("Sensitivity"), .("Specificity"), .("Positive predictive value"),
                            .("Negative predictive value"), .("Correctly classified"))
            for (i in seq_along(statLabels))
                stats$setRow(rowNo = i, values = list(statistic = statLabels[i]))

            ciTitle <- jmvcore::format(.("{}% Confidence Interval"), self$options$ciWidth)
            for (table in list(results$coefs, results$oddsRatios, results$ame, results$mem, results$predMargins,
                               results$cme, results$cmeDiff, results$turningPoints)) {
                table$getColumn("lower")$setSuperTitle(ciTitle)
                table$getColumn("upper")$setSuperTitle(ciTitle)
            }

            # Titles, visibility and footnotes that depend on options only
            fitTable <- results$modelFit
            fitTable$getColumn("ll")$setTitle(
                if (weighted) .("Log pseudolikelihood") else .("Log likelihood"))
            fitTable$getColumn("chi2")$setTitle(
                if (self$options$seType == "oim") .("LR \u03c7\u00b2") else .("Wald \u03c7\u00b2"))
            fitTable$setNote("test",
                if (self$options$seType == "oim")
                    .("LR test of the slopes against an intercept-only model, \u03c7\u00b2 on the number of slopes.")
                else
                    .("Wald test of the slopes using the selected standard errors, \u03c7\u00b2 on the number of slopes."),
                init = TRUE)
            fitTable$setNote("pseudoR2",
                .("McFadden's pseudo R\u00b2, 1 - ll/ll0, where ll0 is the log likelihood of the intercept-only model."),
                init = TRUE)
            if (weighted) {
                fitTable$getColumn("aic")$setVisible(FALSE)
                fitTable$getColumn("bic")$setVisible(FALSE)
                fitTable$getColumn("auc")$setVisible(FALSE)
                # A group is shown whenever a child is, so hide both tables
                results$classification$classCounts$setVisible(FALSE)
                results$classification$classStats$setVisible(FALSE)
                fitTable$setNote("pseudoWeights", .("Pseudo R\u00b2 is computed from the pseudo-likelihood."), init = TRUE)
                fitTable$setNote("icHidden",
                    .("AIC and BIC are not shown: with probability weights the log likelihood is a pseudo-likelihood, so information criteria are not defined."),
                    init = TRUE)
                if (self$options$classTable)
                    fitTable$setNote("classHidden",
                        .("The classification table is not shown with probability weights, because it describes the unweighted sample, not the population the weights represent."),
                        init = TRUE)
                if (self$options$auc)
                    fitTable$setNote("aucHidden",
                        .("AUC is not shown with probability weights, because it describes the unweighted sample, not the population the weights represent."),
                        init = TRUE)
            }

            seNote <- private$.seTypeNote()
            for (table in list(results$coefs, results$oddsRatios, results$ame, results$mem, results$predMargins, results$cme))
                table$setNote("seType", seNote, init = TRUE)
            results$oddsRatios$setNote("intercept",
                .("The intercept row is the odds of the event when every covariate is 0 and every factor is at its reference level."),
                init = TRUE)
            results$mem$setNote("at",
                .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."),
                init = TRUE)
            # With no factors the table has no rows, and jamovi shows no
            # footnote on it: it is hidden, and .run() gives the Notice
            if (length(factors) == 0)
                results$predMargins$setVisible(FALSE)
            else
                results$predMargins$setNote("margins",
                    .("The average predicted probability with every row set to the given level."), init = TRUE)
            # With no predictors the two marginal-effects tables have no rows:
            # hidden too, with one Notice from .run()
            if (length(covs) + length(factors) == 0) {
                results$ame$setVisible(FALSE)
                results$mem$setVisible(FALSE)
            }
            counts$setNote("cutoff",
                jmvcore::format(.("Classified as the event when the predicted probability is at least {}."), self$options$cutoff),
                init = TRUE)
            # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R)
            dl_init(self, "binreg")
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

            # Covariates and the weight to numbers before listwise deletion (in
            # binreg_fit), as in ols.b.R. The outcome is left as it is: a
            # factor (a Nominal or Ordinal variable) is used by its levels.
            data <- self$data
            for (v in c(covs, weights))
                data[[v]] <- jmvcore::toNumeric(data[[v]])
            # NULL (the box at None) means the default event, which follows R
            # (binreg_default_event()). The box keeps a level chosen for an
            # earlier outcome; one that is not a level of this outcome falls
            # back to the default, with a Notice after the fit.
            eventLevel <- self$options$eventLevel
            staleLevel <- NULL
            if (identical(eventLevel, ""))
                eventLevel <- NULL
            if (!is.null(eventLevel) && !(is.factor(data[[dep]]) && eventLevel %in% levels(data[[dep]]))) {
                staleLevel <- eventLevel
                eventLevel <- NULL
            }

            fit <- tryCatch(
                tl_with_terms(self, binreg_fit, data, dep, covs, factors, link = self$options$link, seType = seType,
                           cluster = cluster, weights = weights, eventLevel = eventLevel,
                           ciWidth = self$options$ciWidth, cutoff = self$options$cutoff),
                raidermetrics_reject = function(e) e)
            if (inherits(fit, "raidermetrics_reject"))
                private$.reject(fit, data[[dep]], dep)

            private$.noticeCount <- 0
            if (data_weights_ignored(private$.weightsStatus))
                private$.notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
            if (!is.null(staleLevel))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("'{}' is not a level of {}, so the default event, {}, is used."),
                        staleLevel, dep, fit$fit$event$level))
            if (seType != "cluster" && !is.null(self$options$cluster))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it."), self$options$cluster))
            private$.fillModelFit(fit)
            private$.fillTerms(self$results$coefs, fit$coefs, fit)
            if (!is.null(fit$odds_ratios)) {
                private$.fillTerms(self$results$oddsRatios, fit$odds_ratios, fit)
                layer_ratio_overflow(self, self$results$oddsRatios, fit$odds_ratios, "or", private$.notice)
            }
            private$.fillTerms(self$results$ame, fit$ame, fit)
            private$.fillTerms(self$results$mem, fit$mem, fit)
            private$.fillTerms(self$results$predMargins, fit$pred_margins, fit)
            # 1.1.0's tables and footnotes (INTERACTIONS_SPEC.md, Section 6.3)
            tl_effect_notes(self, self$results$ame, self$results$mem)
            tl_ratio_note(self, self$results$oddsRatios, fit)
            tl_fill_cme(self, fit, self$results$cme, self$results$cmeDiff, scaleWord = .("the predicted probability"))
            tl_fill_tp(self, fit, self$results$turningPoints)
            tl_fill_tests(self, fit, self$results$termTests, "terms")
            tl_fill_tests(self, fit, self$results$varTests, "variables")
            private$.fillClassification(fit)
            private$.fillFootnotes(fit, dep)
            private$.fillNotes(fit)
            if (length(covs) + length(factors) == 0)
                layer_empty_table(list(self$results$ame, self$results$mem), c(self$options$ame, self$options$mem),
                                  layer_no_predictors_text(self), private$.notice)
            if (length(factors) == 0)
                layer_empty_table(self$results$predMargins, self$options$predMargins, layer_no_factors_text(self), private$.notice)
            # 1.2.0: the diagnostics, elasticities and plots (R/diag_layer.R)
            pr <- paste0("Pr(", dep, " = ", fit$fit$event$level, ")")
            dl_run(self, "binreg", fit, data,
                   list(dep = dep, covs = covs, factors = factors, link = self$options$link, seType = seType, cluster = cluster,
                        weights = weights, eventLevel = eventLevel, modelTerms = tl_model_terms(self), transforms = tl_transforms(self)),
                   private$.notice, list(depName = dep, ylab = pr, effectOn = pr))
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .rocPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("roc", image, theme, ggtheme, ...),
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        .fillModelFit = function(fit) {
            f <- fit$fit
            self$results$modelFit$setRow(rowNo = 1, values = list(
                n = f$n, ll = f$ll, r2p = f$r2_p, chi2 = blank_cell(f$chi2), df = f$chi2_df,
                p = blank_cell(f$chi2_p), aic = blank_cell(f$aic), bic = blank_cell(f$bic),
                auc = blank_cell(fit$auc), nclust = blank_cell(f$n_clusters)))
            if (f$weighted)
                self$results$modelFit$setNote("sumWeights",
                    jmvcore::format(.("Sum of weights: {}."), format(f$sum_w, digits = 7, big.mark = ",")),
                    init = FALSE)
        },

        # Fill a table of terms from one of binreg_fit()'s tables, by key
        # setRow() skips values with no column, so the z and p of the
        # predictive margins (a table without those columns) are not shown
        .fillTerms = function(table, tab, fit) {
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

        .fillClassification = function(fit) {
            cl <- fit$classification
            if (is.null(cl))
                return()
            counts <- self$results$classification$classCounts
            counts$setRow(rowNo = 1, values = list(predEvent = cl$tp, predNonEvent = cl$fn, total = cl$tp + cl$fn))
            counts$setRow(rowNo = 2, values = list(predEvent = cl$fp, predNonEvent = cl$tn, total = cl$fp + cl$tn))
            counts$setRow(rowNo = 3, values = list(predEvent = cl$tp + cl$fp, predNonEvent = cl$fn + cl$tn,
                                                   total = cl$tp + cl$fn + cl$fp + cl$tn))
            pct <- c(cl$sensitivity, cl$specificity, cl$ppv, cl$npv, cl$correct)
            stats <- self$results$classification$classStats
            for (i in seq_along(pct))
                stats$setRow(rowNo = i, values = list(pct = blank_cell(pct[i])))
        },

        # Footnotes that depend on the data: the event, the reference levels,
        # and the meaning of the marginal effects
        .fillFootnotes = function(fit, dep) {
            event <- fit$fit$event$level
            # The default wording only where the Event level box can change
            # it: a numeric 0/1 outcome has no levels to choose from
            eventNote <- if (isTRUE(fit$fit$event$default) && identical(fit$fit$event$coding, "factor"))
                jmvcore::format(.("Event: {} = {} (the default; choose another level in Event level)."), dep, event)
            else
                jmvcore::format(.("Event: {} = {}."), dep, event)
            self$results$coefs$setNote("event", eventNote, init = FALSE)
            refs <- fit$fit$reference_levels
            for (v in names(refs)) {
                self$results$coefs$setNote(paste0("reference", match(v, names(refs))),
                    jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
            }
            self$results$ame$setNote("effects", jmvcore::format(
                .("Effects on the probability that {} = {}. For a covariate, the average derivative; for a factor level, the average change in probability from the reference level. An effect of 0.05 is 5 percentage points. Delta-method standard errors."),
                dep, event), init = FALSE)
            self$results$mem$setNote("effects", jmvcore::format(
                .("Effects on the probability that {} = {}. For a covariate, the derivative at the means; for a factor level, the change in probability from the reference level at the means. An effect of 0.05 is 5 percentage points. Delta-method standard errors."),
                dep, event), init = FALSE)
        },

        .fillNotes = function(fit) {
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
                    level_predicts_perfectly = private$.notice(jmvcore::NoticeType$WARNING,
                        if (d$outcome == 1) {
                            if (d$n == 1) jmvcore::format(.("{} = {} predicts the outcome perfectly: its only row has the event. The level and its row were left out."), d$factor, d$level)
                            else jmvcore::format(.("{} = {} predicts the outcome perfectly: all {} of its rows have the event. The level and its rows were left out."), d$factor, d$level, d$n)
                        } else {
                            if (d$n == 1) jmvcore::format(.("{} = {} predicts the outcome perfectly: its only row does not have the event. The level and its row were left out."), d$factor, d$level)
                            else jmvcore::format(.("{} = {} predicts the outcome perfectly: none of its {} rows has the event. The level and its rows were left out."), d$factor, d$level, d$n)
                        }),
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

        # Map a rejection code to a translated message and stop with it.
        # y is the outcome column, for the values named by dep_not_binary.
        .reject = function(err, y, dep) {
            d <- err$data
            message <- layer_reject_message(self, err$code, d)
            if (is.null(message)) {
                message <- switch(err$code,
                    dep_not_binary = {
                        values <- if (is.factor(y)) levels(droplevels(y[!is.na(y)])) else sort(unique(y[!is.na(y)]))
                        shown <- paste(utils::head(as.character(values), 3), collapse = ", ")
                        if (length(values) > 3) shown <- paste0(shown, ", ...")
                        text <- jmvcore::format(.("The dependent variable '{}' must be coded 0 and 1, or have exactly two levels. It has the values {}."),
                            dep, shown)
                        # The hint fits only a numeric outcome with two values, such as 1 and 2
                        if (is.numeric(y) && length(values) == 2)
                            text <- paste(text, .("It has two values, so set its measure type to Nominal and choose the event level."))
                        text
                    },
                    dep_constant = jmvcore::format(.("The dependent variable '{}' takes only one value in the rows used, so the model cannot be estimated."), dep),
                    event_level_not_found = jmvcore::format(.("'{}' is not a level of the dependent variable '{}'."), d$level, dep),
                    separation_complete = jmvcore::format(
                        if (d$direction == "above")
                            .("{} predicts the outcome perfectly: the event occurs exactly when {} is greater than {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model.")
                        else
                            .("{} predicts the outcome perfectly: the event occurs exactly when {} is less than {}. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                        d$variable, d$variable, format(d$value, digits = 7), d$variable),
                    separation_quasi = jmvcore::format(
                        if (d$direction == "above")
                            .("{} predicts the outcome perfectly except at {} = {}: every row above that value has the event and every row below it does not. Its coefficient would be infinite, so the model cannot be estimated. Remove {}, or, if it is a 0/1 indicator, move it to Factors.")
                        else
                            .("{} predicts the outcome perfectly except at {} = {}: every row below that value has the event and every row above it does not. Its coefficient would be infinite, so the model cannot be estimated. Remove {}, or, if it is a 0/1 indicator, move it to Factors."),
                        d$variable, d$variable, format(d$value, digits = 7), d$variable),
                    separation_combination = jmvcore::format(
                        .("A combination of the predictors predicts the outcome perfectly for {} rows (their predicted probabilities are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors."),
                        d$n),
                    not_converged = jmvcore::format(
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

        .seTypeNote = function() {
            note <- switch(self$options$seType,
                oim = .("Model-based standard errors, from the observed information. z tests and normal-based confidence intervals."),
                robust = .("Robust standard errors, with the small-sample adjustment n/(n - 1). z tests and normal-based confidence intervals."),
                cluster = jmvcore::format(
                    .("Cluster-robust standard errors by {}, with the adjustment G/(G - 1). z tests and normal-based confidence intervals."),
                    if (is.null(self$options$cluster)) .("the cluster variable") else self$options$cluster))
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

        # Syntax mode: the variable options are quoted (layer_common.R), the
        # rest is left to jmvcore
        .sourcifyOption = function(option) {
            # binreg() has no default for eventLevel (a Level option), so the
            # call always names it: NULL for the default, or the chosen level
            if (option$name == "eventLevel") {
                value <- option$value
                if (is.null(value) || identical(value, ""))
                    return("eventLevel = NULL")
                return(paste0("eventLevel = ", encodeString(value, quote = '"')))
            }
            source <- layer_sourcify_variables(option, c("dep", "covs", "factors", "cluster", "weights", "cmeFocal", "cmeModerator", "mpVar", "mpLines"))
            if (!is.null(source))
                return(source)
            source <- tl_sourcify(self, option)
            if (!is.null(source))
                return(source)
            super$.sourcifyOption(option)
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
