# ols.b.R
#
# The jamovi binding for the OLS analysis (PILOT_SPEC.md, Sections 2 and 8). It handles
# options and results only: estimation is ols_fit() in R/ols_fit.R, and the
# coefficient rows come from ols_terms() in R/ols_design.R, shared with the
# estimator so their keys cannot diverge (CLAUDE.md, hard rule 6).
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so all messages are built inside the methods below or in the shared
# helpers of R/layer_common.R, which take the analysis as `self`.

olsClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "olsClass",
    inherit = olsBase,
    private = list(
        .noticeCount = 0,

        .init = function() {
            covs <- private$.covs()
            factors <- private$.factors()

            # Rows from the variables and their levels alone: in jamovi .init()
            # sees the columns and their levels but no rows
            coefs <- self$results$coefs
            # the engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3):
            # with no declared terms, 1.0.0's
            terms <- tl_coef_rows(self, covs, factors)
            for (i in seq_len(nrow(terms)))
                coefs$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))
            effects <- tl_effect_rows(self, covs, factors)
            tl_add_rows(self$results$ame, effects)
            tl_add_rows(self$results$mem, effects)
            tl_add_rows(self$results$predMargins, tl_pm_rows(self, covs, factors))

            ciTitle <- jmvcore::format(.("{}% Confidence Interval"), self$options$ciWidth)
            r <- self$results
            for (table in list(coefs, r$ame, r$mem, r$predMargins, r$cme, r$cmeDiff, r$turningPoints, r$pctEffects,
                               r$elasticities)) {
                table$getColumn("lower")$setSuperTitle(ciTitle)
                table$getColumn("upper")$setSuperTitle(ciTitle)
            }

            # Depend on options only, so they are set here
            coefs$setNote("seType", private$.seTypeNote(), init = TRUE)
            # the other analyses' footnotes on the marginal effects, the margins
            # and the conditional effects (INTERACTIONS_SPEC.md, Section 6.3;
            # D3f-S1-02)
            for (table in list(r$ame, r$mem, r$predMargins, r$cme))
                table$setNote("seType", private$.seTypeNote(), init = TRUE)
            dep <- self$options$dep
            if (!is.null(dep)) {
                y <- switch(self$options$depTransform, log = paste0("ln(", dep, ")"), ihs = paste0("asinh(", dep, ")"), dep)
                r$ame$setNote("effects", jmvcore::format(
                    .("Effects on the expected value of {}. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."),
                    y), init = TRUE)
                r$mem$setNote("effects", jmvcore::format(
                    .("Effects on the expected value of {}. For a covariate, the derivative at the means; for a factor level, the change from the reference level at the means. Delta-method standard errors."),
                    y), init = TRUE)
                r$predMargins$setNote("margins", jmvcore::format(
                    .("The average predicted value of {} with every row set to the given level."), y), init = TRUE)
            }
            r$mem$setNote("at",
                .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."),
                init = TRUE)
            self$results$modelFit$setNote("fTest",
                .("F is a Wald test of the slopes that uses the selected standard errors; with Classical standard errors it equals the usual F test."),
                init = TRUE)
            # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R)
            dl_init(self, "ols")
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

            # The dependent variable, covariates and weight to numbers before
            # listwise deletion (in ols_fit), as jmv's linReg does. An integer
            # variable set to Nominal or Ordinal arrives as a factor and is
            # regressed on its numeric codes, as Stata would; anything
            # toNumeric() cannot convert stays a factor and ols_fit() rejects it.
            data <- self$data
            depCoded <- is.factor(data[[dep]])
            for (v in c(dep, covs, weights))
                data[[v]] <- jmvcore::toNumeric(data[[v]])
            depCoded <- depCoded && is.numeric(data[[dep]])

            fit <- tryCatch(
                do.call(ols_fit, c(list(data, dep, covs, factors, seType = seType,
                        cluster = cluster, weights = weights, ciWidth = self$options$ciWidth,
                        depTransform = self$options$depTransform, ame = self$options$ame, mem = self$options$mem,
                        predMargins = self$options$predMargins), tl_fit_args(self))),
                raidermetrics_reject = function(e) e)
            if (inherits(fit, "raidermetrics_reject"))
                private$.reject(fit)

            private$.noticeCount <- 0
            # jamovi's data-level weights are frequency weights, which this
            # analysis does not use (weightsSupport: none, Section 8). jmvcore
            # adds its own warning above the results; point to the box instead
            if (data_weights_ignored(private$.weightsStatus))
                private$.notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
            # jamovi 2.7.41 cannot disable a variable box, so say when the
            # cluster variable is present but not used
            if (seType != "cluster" && !is.null(self$options$cluster))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered (CR1) to use it."), self$options$cluster))
            if (depCoded)
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable."), dep))
            private$.fillModelFit(fit)
            private$.fillCoefs(fit)
            private$.fillTerms(fit, dep, covs, factors)
            private$.fillNotes(fit, dep)
            private$.fillPlot(fit)
            # 1.2.0: the diagnostics, elasticities and plots (R/diag_layer.R)
            y <- switch(self$options$depTransform, log = paste0("ln(", dep, ")"), ihs = paste0("asinh(", dep, ")"), dep)
            dl_run(self, "ols", fit, data,
                   list(dep = dep, covs = covs, factors = factors, seType = seType, cluster = cluster, weights = weights,
                        modelTerms = tl_model_terms(self), transforms = tl_transforms(self),
                        depTransform = self$options$depTransform),
                   private$.notice, list(depName = dep, ylab = paste0("E(", y, ")"), effectOn = paste0("E(", y, ")")))
        },

        # 1.1.0's tables (INTERACTIONS_SPEC.md, Sections 3, 6.3): the marginal
        # effects and margins, conditional effects, turning points, the tests,
        # and the outcome's percentage effects, elasticities and units check
        .fillTerms = function(fit, dep, covs, factors) {
            r <- self$results
            omit <- function(reason) private$.omitReason(reason)
            tl_fill_effects(self, r$ame, fit[["ame"]], "t", omit)
            tl_fill_effects(self, r$mem, fit[["mem"]], "t", omit)
            tl_fill_effects(self, r$predMargins, fit[["pred_margins"]], "t", omit)
            tl_effect_notes(self, r$ame, r$mem)
            if (length(covs) + length(factors) == 0)
                layer_empty_table(list(r$ame, r$mem), c(self$options$ame, self$options$mem),
                                  layer_no_predictors_text(self), private$.notice)
            if (self$options$predMargins && (is.null(fit[["pred_margins"]]) || nrow(fit[["pred_margins"]]) == 0))
                layer_empty_table(r$predMargins, self$options$predMargins, layer_no_factors_text(self), private$.notice)
            tl_fill_cme(self, fit, r$cme, r$cmeDiff)
            tl_fill_tp(self, fit, r$turningPoints)
            tl_fill_tests(self, fit, r$termTests, "terms")
            tl_fill_tests(self, fit, r$varTests, "variables")
            tl_fill_pct(self, fit, r$pctEffects, dep)
            tl_fill_elas(self, fit, r$elasticities, r$unitsCheck, dep)
        },

        .fillModelFit = function(fit) {
            f <- fit$fit
            self$results$modelFit$setRow(rowNo = 1, values = list(
                n = f$n, r2 = blank_cell(f$r2), r2adj = blank_cell(f$r2_adj), rmse = f$rmse,
                f = blank_cell(f$F), df1 = f$F_df1, df2 = f$F_df2, p = blank_cell(f$F_p),
                nclust = blank_cell(f$n_clusters)))
            if (f$weighted)
                self$results$modelFit$setNote("sumWeights",
                    jmvcore::format(.("Sum of weights: {}."), format(f$sum_w, digits = 7, big.mark = ",")),
                    init = FALSE)
        },

        .fillCoefs = function(fit) {
            table <- self$results$coefs
            cf <- fit$coefs
            for (i in seq_len(nrow(cf))) {
                key <- cf$key[i]
                if (cf$omitted[i]) {
                    table$setRow(rowKey = key, values = list(
                        est = .("omitted"), se = NA, t = NA, p = NA, lower = NA, upper = NA))
                    table$addFootnote(rowKey = key, col = "est", private$.omitReason(cf$omit_reason[i]))
                } else {
                    table$setRow(rowKey = key, values = list(
                        est = cf$estimate[i], se = blank_cell(cf$se[i]), t = blank_cell(cf$t[i]),
                        p = blank_cell(cf$p[i]), lower = blank_cell(cf$lower[i]), upper = blank_cell(cf$upper[i])))
                }
            }

            refs <- fit$fit$reference_levels
            for (v in names(refs)) {
                table$setNote(paste0("reference", match(v, names(refs))),
                    jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
            }
        },

        .fillNotes = function(fit, dep) {
            labelOf <- function(keys) paste(fit$coefs$label[match(keys, fit$coefs$key)], collapse = ", ")
            for (note in fit$notes) {
                d <- note$data
                terms <- tl_notice(self, note$code, d, fit, dep)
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
                    reference_changed = private$.notice(jmvcore::NoticeType$INFO,
                        jmvcore::format(.("The first level of {} has no observations in the estimation sample, so {} is the reference level."),
                            d$factor, d$level)),
                    few_clusters = private$.notice(jmvcore::NoticeType$WARNING,
                        jmvcore::format(.("There are only {} clusters. With fewer than 30 clusters, CR1 standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."), d$G)),
                    dep_constant = private$.notice(jmvcore::NoticeType$WARNING,
                        .("The dependent variable is constant, so the slopes cannot be estimated. They are shown as omitted, and R-squared is undefined.")),
                    hc3_leverage_one = private$.notice(jmvcore::NoticeType$STRONG_WARNING,
                        jmvcore::format(.("The HC3 standard errors are blank because {} observation(s) have leverage 1 (for example, the only observation in a factor level). HC3 divides each squared residual by (1 - leverage)^2, which is zero for those observations. Choose Robust (HC1) instead."), d$n)),
                    f_unavailable_rank = self$results$modelFit$setNote("fUnavailable",
                        if (self$options$seType == "cluster")
                            jmvcore::format(.("The F test is not available: with {} clusters the clustered variance matrix has rank {}, less than the {} coefficients, so the slopes cannot be tested jointly."),
                                fit$fit$n_clusters, d$rank, d$k)
                        else
                            .("The F test is not available because the robust variance matrix is not of full rank."),
                        init = FALSE),
                    no_slopes = self$results$modelFit$setNote("noSlopes",
                        .("With no predictors there is no slope coefficient to test."), init = FALSE)
                )
            }
        },

        .fillPlot = function(fit) {
            image <- self$results$residPlot
            if (self$options$residPlot && is.null(image$state))
                image$setState(list(fitted = fit$fitted, residuals = fit$residuals))
        },

        .residPlot = function(image, ...) {
            # Drawn only from the stored state: saving or exporting the plot
            # does not rerun .run()
            state <- image$state
            if (is.null(state))
                return(FALSE)
            graphics::plot(state$fitted, state$residuals,
                xlab = .("Fitted values"), ylab = .("Residuals"),
                pch = 19, cex = 0.5, las = 1, bty = "l",
                col = grDevices::adjustcolor("#2A6EBB", alpha.f = 0.5))
            graphics::abline(h = 0, lty = 2, col = "grey40")
            TRUE
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .qqPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("qq", image, theme, ggtheme, ...),
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        # Map a rejection code to a translated message and stop with it
        .reject = function(err) {
            d <- err$data
            message <- layer_reject_message(self, err$code, d)
            if (is.null(message))
                message <- switch(err$code,
                    dep_not_numeric = jmvcore::format(.("The dependent variable '{}' must be continuous (numeric)."), d$variable),
                    weights_se_not_allowed = .("Probability weights require Robust (HC1) or Clustered (CR1) standard errors."),
                    .("The model could not be estimated."))
            layer_stop(message)
        },

        # Add a Notice above the tables, in the order the notes arrive
        .notice = function(type, content) {
            private$.noticeCount <- private$.noticeCount + 1
            layer_notice(self, private$.noticeCount, type, content)
        },

        .seTypeNote = function() {
            note <- switch(self$options$seType,
                classical = .("Classical standard errors, which assume homoskedastic errors. t tests use n - k degrees of freedom."),
                hc1 = .("Heteroskedasticity-robust standard errors (HC1), with the small-sample adjustment n/(n - k). t tests use n - k degrees of freedom."),
                hc3 = .("Heteroskedasticity-robust standard errors (HC3), with each squared residual divided by (1 - leverage)^2. t tests use n - k degrees of freedom."),
                cluster = jmvcore::format(
                    .("Cluster-robust standard errors (CR1) by {}, with the adjustment G/(G - 1) x (n - 1)/(n - k). t tests use G - 1 degrees of freedom."),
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
                reference = .("Omitted: this level is the reference level, because the first level has no observations in the estimation sample."),
                dep_constant = .("Omitted because the dependent variable is constant."),
                {
                    text <- tl_omit_text(self, reason)
                    if (is.null(text)) .("Omitted.") else text
                })
        },

        # Syntax mode: the variable options are quoted (layer_common.R); the
        # model's terms and the transformations left out at their defaults
        # (terms_layer.R); the rest is left to jmvcore
        .sourcifyOption = function(option) {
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
