# mnreg.b.R
#
# The jamovi binding for the multinomial regression analysis
# (MULTINOMIAL_SPEC.md, Section 3). It handles options and results only:
# estimation is mnreg_fit() in R/mnreg_fit.R, which computes only the tables
# whose options are on (the LR tests' restricted fits, the margins and the
# relative risk ratios), and the term rows come from ols_terms() in
# R/ols_design.R, shared with the estimator so their keys cannot diverge
# (CLAUDE.md, hard rule 6). Notices, the shared rejection messages, syntax
# quoting and blank cells come from R/layer_common.R; the outcome's code order
# is ordreg_layer_outcome() (R/ordreg.b.R), as in the ordered analysis.
#
# The base outcome is a Level option with allowNone, as binreg's Event level:
# None (NULL) is the first category present. A level that is not a category of
# the outcome, or that has no rows in the estimation sample, falls back to the
# default with an INFO Notice. For a numeric outcome the box is disabled and
# the option is ignored without a Notice.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so all messages are built inside the methods below or in the shared
# helpers, which take the analysis as `self`. Non-ASCII characters are
# written as escapes (\u03c7 is chi, \u00b2 is a superscript 2).

mnregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "mnregClass",
    inherit = mnregBase,
    private = list(
        .noticeCount = 0,

        .init = function() {
            covs <- private$.covs()
            factors <- private$.factors()
            dep <- self$options$dep
            weighted <- !is.null(self$options$weights)
            seType <- self$options$seType
            lr <- seType == "oim"
            results <- self$results

            # Rows from the variables and their levels alone: in jamovi .init()
            # sees the columns and their levels but no rows. A factor outcome
            # gives the categories (in code order when it has codes) and the
            # base; a numeric outcome's rows are added in .run()
            categories <- NULL
            if (!is.null(dep) && dep %in% names(self$data)) {
                y <- ordreg_layer_outcome(self$data[[dep]])$y
                if (is.factor(y))
                    categories <- levels(y)
            }
            base <- NULL
            if (length(categories) > 0) {
                chosen <- self$options$baseLevel
                base <- if (!is.null(chosen) && chosen %in% categories) match(chosen, categories) else 1L
            }
            # The engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3):
            # with no declared terms, 1.0.0's
            levels <- ols_factor_levels(self$data, factors)
            terms <- tl_coef_rows(self, covs, factors)
            rows <- private$.rowSpecs(terms, tl_model_factors(self, covs, factors), levels, categories, base, covs,
                                      tl_effect_rows(self, covs, factors))
            for (name in names(rows))
                private$.setRows(results[[name]], rows[[name]])

            ciTitle <- jmvcore::format(.("{}% Confidence Interval"), self$options$ciWidth)
            for (table in list(results$coefs, results$rrr, results$ame, results$mem, results$predMargins, results$cme,
                               results$cmeDiff, results$turningPoints)) {
                table$getColumn("lower")$setSuperTitle(ciTitle)
                table$getColumn("upper")$setSuperTitle(ciTitle)
            }

            # Titles, visibility and footnotes that depend on options only
            fitTable <- results$modelFit
            fitTable$getColumn("ll")$setTitle(if (weighted) .("Log pseudolikelihood") else .("Log likelihood"))
            chi2Title <- if (lr) .("LR \u03c7\u00b2") else .("Wald \u03c7\u00b2")
            for (table in list(fitTable, results$predTests, results$combineTests))
                table$getColumn("chi2")$setTitle(chi2Title)
            fitTable$setNote("test",
                if (lr)
                    .("LR test of the slopes in every equation against a model with intercepts only, \u03c7\u00b2 on the number of slopes.")
                else
                    .("Wald test of the slopes in every equation using the selected standard errors, \u03c7\u00b2 on the number of slopes."),
                init = TRUE)
            if (seType == "cluster")
                fitTable$setNote("clusters",
                    .("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution."),
                    init = TRUE)
            fitTable$setNote("pseudoR2",
                .("McFadden's pseudo R\u00b2, 1 - ll/ll0, where ll0 is the log likelihood of the model with intercepts only."),
                init = TRUE)
            if (weighted) {
                fitTable$getColumn("aic")$setVisible(FALSE)
                fitTable$getColumn("bic")$setVisible(FALSE)
                fitTable$setNote("pseudoWeights", .("Pseudo R\u00b2 is computed from the pseudo-likelihood."), init = TRUE)
                fitTable$setNote("icHidden",
                    .("AIC and BIC are not shown: with probability weights the log likelihood is a pseudo-likelihood, so information criteria are not defined."),
                    init = TRUE)
            }

            seNote <- private$.seTypeNote()
            for (table in list(results$coefs, results$rrr, results$ame, results$mem, results$predMargins, results$cme))
                table$setNote("seType", seNote, init = TRUE)
            if (self$options$link == "probit")
                results$coefs$setNote("probit",
                    .("Probit: the outcomes' errors are independent standard normal variables, each with variance 1."),
                    init = TRUE)
            results$mem$setNote("at",
                .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."),
                init = TRUE)
            # With no factors the table has no rows, and jamovi shows no
            # footnote on it: it is hidden, and .run() gives the Notice; so
            # are the two test tables and the two marginal-effects tables with
            # no predictors at all
            if (length(factors) == 0)
                results$predMargins$setVisible(FALSE)
            else
                results$predMargins$setNote("margins",
                    .("The average predicted probability of each category with every row set to the given level."),
                    init = TRUE)
            if (length(covs) + length(factors) == 0) {
                results$predTests$setVisible(FALSE)
                results$combineTests$setVisible(FALSE)
                results$ame$setVisible(FALSE)
                results$mem$setVisible(FALSE)
            }

            # The two tests: what each tests, that neither depends on the base
            # outcome, and the cautions for grouped data
            results$predTests$setNote("test",
                if (lr)
                    .("LR test that all of the term's coefficients are zero in every equation (the model against the model without the term), \u03c7\u00b2 on the number of coefficients tested.")
                else
                    .("Wald test that all of the term's coefficients are zero in every equation, using the selected standard errors, \u03c7\u00b2 on the number of coefficients tested."),
                init = TRUE)
            results$predTests$setNote("base",
                .("The test does not depend on the base outcome: it covers the term's coefficients in every equation at once."),
                init = TRUE)
            results$combineTests$setNote("type",
                if (lr)
                    .("LR test against the model with the two outcomes' slopes constrained to be equal, \u03c7\u00b2 on the number of slopes.")
                else
                    .("Wald test using the selected standard errors, \u03c7\u00b2 on the number of slopes."),
                init = TRUE)
            results$combineTests$setNote("base", .("The test does not depend on the base outcome."), init = TRUE)
            caution <- switch(seType,
                oim = .("These tests assume that the observations are independent. When the observations come in groups, such as students within schools, and a predictor varies between the groups, the tests reject far too often, even when the hypothesis is true. For grouped data, choose Clustered standard errors."),
                robust = .("Robust standard errors allow for unequal variances but not for grouped observations. When the observations come in groups, such as students within schools, and a predictor varies between the groups, these tests reject far too often, even when the hypothesis is true. For grouped data, choose Clustered standard errors."),
                cluster = .("With few clusters, or clusters of very different sizes, the clustered tests can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution."))
            for (table in list(results$predTests, results$combineTests))
                table$setNote(if (seType == "cluster") "clusters" else "independence", caution, init = TRUE)
            # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R): the
            # categories from the outcome's levels
            depv <- self$options$dep
            J <- if (!is.null(depv) && is.factor(self$data[[depv]])) nlevels(self$data[[depv]]) else NULL
            dl_init(self, "mnreg", list(J = J))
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
            # mnreg_fit), as in ols.b.R; the outcome in its code order
            # (ordreg_layer_outcome()) before any subsetting
            data <- self$data
            outcome <- ordreg_layer_outcome(data[[dep]])
            data[[dep]] <- outcome$y
            for (v in c(covs, weights))
                data[[v]] <- jmvcore::toNumeric(data[[v]])

            # NULL (the box at None) means the first category present. The box
            # keeps a level chosen for an earlier outcome: one that is not a
            # category of this outcome falls back to the default, with a
            # Notice. A numeric outcome has no levels to choose from, so the
            # option is ignored there without a Notice (as binreg's Event level)
            baseLevel <- self$options$baseLevel
            staleLevel <- NULL
            if (identical(baseLevel, "") || !is.factor(data[[dep]]))
                baseLevel <- NULL
            if (!is.null(baseLevel) && !(baseLevel %in% levels(data[[dep]]))) {
                staleLevel <- baseLevel
                baseLevel <- NULL
            }

            fitWith <- function(base) tl_with_terms(self, mnreg_fit, data, dep, covs, factors, link = self$options$link, seType = seType,
                cluster = cluster, weights = weights, baseLevel = base, ciWidth = self$options$ciWidth,
                ame = self$options$ame, mem = self$options$mem, predMargins = self$options$predMargins,
                predTests = self$options$predTests, combineTests = self$options$combineTests,
                rrr = self$options$rrr && self$options$link == "logit")
            absentLevel <- NULL
            fit <- tryCatch(fitWith(baseLevel), raidermetrics_reject = function(e) e)
            # A chosen base with no rows in the estimation sample: the default
            if (inherits(fit, "raidermetrics_reject") && identical(fit$code, "base_level_not_found")) {
                absentLevel <- baseLevel
                baseLevel <- NULL
                fit <- tryCatch(fitWith(NULL), raidermetrics_reject = function(e) e)
            }
            if (inherits(fit, "raidermetrics_reject"))
                private$.reject(fit, dep)

            private$.noticeCount <- 0
            if (data_weights_ignored(private$.weightsStatus))
                private$.notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
            if (outcome$reordered)
                private$.notice(jmvcore::NoticeType$INFO, jmvcore::format(
                    .("The categories of '{}' are in the order of their numeric codes: {}. Reordering its levels in the data setup does not change this order, so the default base outcome is {}; to use another, choose it in Base outcome."),
                    dep, paste(levels(outcome$y), collapse = ", "), levels(outcome$y)[1]))
            if (!is.null(staleLevel))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("'{}' is not a level of '{}', so the default base outcome, {}, is used."),
                        staleLevel, dep, fit$fit$base_label))
            if (!is.null(absentLevel))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("'{}' has no observations in the estimation sample, so the default base outcome, {}, is used."),
                        absentLevel, fit$fit$base_label))
            if (seType != "cluster" && !is.null(self$options$cluster))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it."), self$options$cluster))

            # Rows the fit has and .init() could not know: a numeric outcome's
            # categories, an empty category, a dropped level, a chosen base
            rows <- private$.fitRowSpecs(fit)
            for (name in names(rows))
                private$.setRows(self$results[[name]], rows[[name]])

            private$.fillModelFit(fit)
            private$.fillTerms(self$results$coefs, fit$coefs)
            if (!is.null(fit$rrr)) {
                private$.fillTerms(self$results$rrr, fit$rrr)
                layer_ratio_overflow(self, self$results$rrr, fit$rrr, "rrr", private$.notice)
            }
            if (!is.null(fit$ame))
                private$.fillTerms(self$results$ame, fit$ame)
            if (!is.null(fit$mem))
                private$.fillTerms(self$results$mem, fit$mem)
            if (!is.null(fit$pred_probs))
                private$.fillTerms(self$results$predMargins, fit$pred_probs)
            emptyTests <- FALSE
            if (!is.null(fit$pred_tests))
                emptyTests <- private$.fillTests(self$results$predTests, fit$pred_tests$key, fit$pred_tests) || emptyTests
            if (!is.null(fit$combine_tests))
                emptyTests <- private$.fillTests(self$results$combineTests, private$.pairKey(fit$combine_tests), fit$combine_tests) || emptyTests
            private$.fillFootnotes(fit, dep, is.null(baseLevel), is.factor(data[[dep]]))
            # 1.1.0's tables and footnotes (INTERACTIONS_SPEC.md, Section 6.3).
            # The Tests of Each Predictor Across Outcomes are the term tests
            # (Section 4; OD-1); the tests of each variable are new
            tl_effect_notes(self, self$results$ame, self$results$mem)
            if (!is.null(fit$rrr))
                tl_ratio_note(self, self$results$rrr, fit)
            categories <- fit$fit$categories
            tl_fill_cme(self, fit, self$results$cme, self$results$cmeDiff,
                        eqLabel = function(eq) categories[as.integer(sub("^out", "", eq))],
                        scaleWord = .("each category's probability"))
            tl_fill_tp(self, fit, self$results$turningPoints)
            vt <- fit[["var_tests"]]
            if (!is.null(vt))
                vt <- data.frame(key = vt$key, label = vt$label, stat = vt$chi2, df = vt$df, df2 = NA_real_, p = vt$p,
                                 type = rep(fit$fit$test_type, nrow(vt)), omit_reason = NA_character_,
                                 stringsAsFactors = FALSE)
            tl_fill_tests(self, list(var_tests = vt, notes = fit$notes), self$results$varTests, "variables")
            private$.fillNotes(fit)
            if (length(covs) + length(factors) == 0)
                layer_empty_table(list(self$results$ame, self$results$mem), c(self$options$ame, self$options$mem),
                                  layer_no_predictors_text(self), private$.notice)
            if (length(factors) == 0)
                layer_empty_table(self$results$predMargins, self$options$predMargins, layer_no_factors_text(self), private$.notice)
            # One Notice for the two test tables, which share the explanation
            if (emptyTests)
                private$.notice(jmvcore::NoticeType$INFO, .("With no predictors there are no tests."))
            # 1.2.0: the elasticities and plots (R/diag_layer.R)
            cats <- fit$fit$categories
            outs <- paste0("out", seq_along(cats))
            dl_run(self, "mnreg", fit, data,
                   list(dep = dep, covs = covs, factors = factors, link = self$options$link, seType = seType, cluster = cluster,
                        weights = weights, modelTerms = tl_model_terms(self), transforms = tl_transforms(self)),
                   private$.notice, list(depName = dep, ylab = .("Probability"), effectOn = .("the probability"),
                                         scaleLabels = stats::setNames(as.list(cats), outs),
                                         plotLabels = stats::setNames(as.list(paste0(dep, " = ", cats)), outs)))
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        # The rows of every table from the terms and the categories (.init());
        # the coefficient tables only when the categories and the base are known
        .rowSpecs = function(terms, factors, levels, categories, base, covs, slopes = terms[terms$type != "intercept", ]) {
            J <- length(categories)
            coefs <- list()
            effects <- list()
            margins <- list()
            if (J > 0) {
                for (j in setdiff(seq_len(J), base))
                    coefs[[length(coefs) + 1]] <- data.frame(key = paste0("eq:", j, "|", terms$key), outcome = categories[j],
                                                             term = terms$label, stringsAsFactors = FALSE)
                for (i in seq_len(nrow(slopes)))
                    effects[[i]] <- data.frame(key = ordreg_margin_key(seq_len(J), slopes$key[i]), term = slopes$label[i],
                                               outcome = categories, stringsAsFactors = FALSE)
                for (v in factors) {
                    for (lev in levels[[v]])
                        margins[[length(margins) + 1]] <- data.frame(
                            key = ordreg_margin_key(seq_len(J), term_key_fac(v, lev)), factor = v, level = lev,
                            outcome = categories, stringsAsFactors = FALSE)
                }
            }
            tests <- private$.testRows(terms)
            pairs <- list()
            if (J > 0 && nrow(slopes) > 0) {
                for (a in seq_len(J - 1)) for (b in (a + 1):J)
                    pairs[[length(pairs) + 1]] <- data.frame(key = sprintf("pair:%d:%d", a, b),
                        outcomes = jmvcore::format(.("{} and {}"), categories[a], categories[b]), stringsAsFactors = FALSE)
            }
            coefs <- private$.bind(coefs, c("key", "outcome", "term"))
            list(coefs = coefs, rrr = coefs,
                 ame = private$.bind(effects, c("key", "term", "outcome")),
                 mem = private$.bind(effects, c("key", "term", "outcome")),
                 predMargins = private$.bind(margins, c("key", "factor", "level", "outcome")),
                 predTests = tests,
                 combineTests = private$.bind(pairs, c("key", "outcomes")))
        },

        # The same rows from the fit's own tables (a table the fit did not
        # compute keeps its rows)
        .fitRowSpecs = function(fit) {
            coefs <- data.frame(key = fit$coefs$key, outcome = fit$coefs$outcome_label, term = fit$coefs$label,
                                stringsAsFactors = FALSE)
            effects <- function(tab) data.frame(key = tab$key, term = tab$label, outcome = tab$outcome_label,
                                                stringsAsFactors = FALSE)
            out <- list(coefs = coefs, rrr = coefs)
            if (!is.null(fit$ame)) out$ame <- effects(fit$ame)
            if (!is.null(fit$mem)) out$mem <- effects(fit$mem)
            if (!is.null(fit$pred_probs))
                out$predMargins <- data.frame(key = fit$pred_probs$key, factor = fit$pred_probs$variable,
                                              level = fit$pred_probs$level, outcome = fit$pred_probs$outcome_label,
                                              stringsAsFactors = FALSE)
            if (!is.null(fit$pred_tests))
                out$predTests <- data.frame(key = fit$pred_tests$key, term = fit$pred_tests$label, stringsAsFactors = FALSE)
            if (!is.null(fit$combine_tests)) {
                ct <- fit$combine_tests
                out$combineTests <- data.frame(key = private$.pairKey(ct),
                    outcomes = vapply(seq_len(nrow(ct)), function(i) jmvcore::format(.("{} and {}"), ct$label_a[i], ct$label_b[i]), ""),
                    stringsAsFactors = FALSE)
            }
            out
        },

        .pairKey = function(ct) sprintf("pair:%d:%d", ct$a, ct$b),

        # The rows of the Tests of Each Predictor Across Outcomes from the
        # coefficient rows: a covariate's main effect (cov:x), a factor's
        # (factor:f, its levels together), each product or square by its key,
        # in the rows' order; with no declared terms 1.0.0's, covariates then
        # factors
        .testRows = function(terms) {
            keys <- character(0)
            labels <- character(0)
            for (i in seq_len(nrow(terms))) {
                type <- terms$type[i]
                if (type == "intercept") next
                key <- switch(type, covariate = paste0("cov:", terms$variable[i]), factor = paste0("factor:", terms$variable[i]),
                              terms$key[i])
                if (key %in% keys) next
                keys <- c(keys, key)
                labels <- c(labels, if (type %in% c("covariate", "factor")) terms$variable[i] else terms$label[i])
            }
            data.frame(key = keys, term = labels, stringsAsFactors = FALSE)
        },

        .bind = function(parts, columns) {
            if (length(parts) == 0)
                return(as.data.frame(stats::setNames(rep(list(character(0)), length(columns)), columns),
                                     stringsAsFactors = FALSE))
            do.call(rbind, parts)
        },

        # Give a table exactly the rows of spec (key, then the label columns),
        # rebuilding it only when its keys differ
        .setRows = function(table, spec) {
            current <- unlist(table$rowKeys)
            if (identical(as.character(current), spec$key))
                return()
            if (length(current) > 0)
                table$deleteRows()
            for (i in seq_len(nrow(spec)))
                table$addRow(rowKey = spec$key[i], values = as.list(spec[i, -1, drop = FALSE]))
        },

        .fillModelFit = function(fit) {
            f <- fit$fit
            self$results$modelFit$setRow(rowNo = 1, values = list(
                n = f$n, ll = f$ll, r2p = f$r2_p, chi2 = blank_cell(f$chi2), df = f$chi2_df,
                p = blank_cell(f$chi2_p), aic = blank_cell(f$aic), bic = blank_cell(f$bic),
                nclust = blank_cell(f$n_clusters)))
            if (f$weighted)
                self$results$modelFit$setNote("sumWeights",
                    jmvcore::format(.("Sum of weights: {}."), format(f$sum_w, digits = 7, big.mark = ",")),
                    init = FALSE)
        },

        # Fill a table of terms from one of mnreg_fit()'s tables, by key.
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

        # Returns TRUE for a table with no rows (no predictors), which is
        # hidden: jamovi shows no footnote on a table with no rows, so .run()
        # gives the explanation as a Notice
        .fillTests = function(table, keys, tab) {
            for (i in seq_len(nrow(tab)))
                table$setRow(rowKey = keys[i], values = list(chi2 = blank_cell(tab$chi2[i]), df = tab$df[i],
                                                             p = blank_cell(tab$p[i])))
            if (nrow(tab) > 0)
                return(FALSE)
            table$setVisible(FALSE)
            TRUE
        },

        # Footnotes that depend on the data: the base outcome, the reference
        # levels, the relative risk ratios, the effects and test (b)
        .fillFootnotes = function(fit, dep, default, choosable) {
            b <- fit$fit$base_label
            first <- if (!default)
                jmvcore::format(.("Base outcome: {}."), b)
            else if (choosable)
                jmvcore::format(.("Base outcome: {} (the default; choose another in Base outcome)."), b)
            else
                jmvcore::format(.("Base outcome: {} (the default; to choose another, set {} to Nominal and choose it in Base outcome)."), b, dep)
            rest <- if (fit$fit$link == "logit")
                jmvcore::format(.("Each coefficient compares an outcome with {}: a positive coefficient means that the predictor, or the factor level against its reference, is associated with a higher probability of the outcome relative to {}. Choosing another base outcome changes the coefficients and their z tests but not the predicted probabilities, the marginal effects or the tests across outcomes."), b, b)
            else
                jmvcore::format(.("Each coefficient compares an outcome with {}: a positive coefficient favors the outcome over {}. How much the probabilities change depends on every outcome's coefficients, which the marginal effects take into account. Choosing another base outcome changes the coefficients and their z tests but not the predicted probabilities, the marginal effects or the tests across outcomes."), b, b)
            self$results$coefs$setNote("base", paste(first, rest), init = FALSE)
            refs <- fit$fit$reference_levels
            for (v in names(refs)) {
                note <- jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]])
                self$results$coefs$setNote(paste0("reference", match(v, names(refs))), note, init = FALSE)
            }
            self$results$rrr$setNote("rrr", jmvcore::format(
                .("Relative risk ratios, exp(coefficient): the factor by which a one-unit increase multiplies the ratio of the outcome's probability to {}'s."),
                b), init = FALSE)
            self$results$rrr$setNote("intercept", jmvcore::format(
                .("The intercept row is the relative risk of the outcome against {} when every covariate is 0 and every factor is at its reference level."),
                b), init = FALSE)
            self$results$ame$setNote("effects", jmvcore::format(
                .("Effects on the probability of each category of {}. For a covariate, the average derivative; for a factor level, the average change in probability from the reference level. An effect of 0.05 is 5 percentage points. Each term's effects sum to zero across the categories, because the probabilities sum to one. Delta-method standard errors."),
                dep), init = FALSE)
            self$results$mem$setNote("effects", jmvcore::format(
                .("Effects on the probability of each category of {}. For a covariate, the derivative at the means; for a factor level, the change in probability from the reference level at the means. An effect of 0.05 is 5 percentage points. Each term's effects sum to zero across the categories, because the probabilities sum to one. Delta-method standard errors."),
                dep), init = FALSE)
            self$results$combineTests$setNote("test", jmvcore::format(
                .("Test that two outcomes have the same coefficients apart from their intercepts, so that they could be combined into one category. When one of the two is the base outcome, {}, the test is that the other outcome's slopes are all zero, its intercept left free."),
                b), init = FALSE)
        },

        .fillNotes = function(fit) {
            # Coefficient keys are per equation; a term's label is the same in each
            labelOf <- function(keys) paste(fit$coefs$label[match(keys, fit$coefs$term_key)], collapse = ", ")
            codes <- vapply(fit$notes, function(x) x$code, character(1))
            perfect <- fit$notes[codes == "level_predicts_outcome"]
            cluster <- self$options$seType == "cluster"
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
                    level_predicts_outcome = private$.notice(jmvcore::NoticeType$WARNING,
                        if (d$n == 1)
                            jmvcore::format(.("{} = {} predicts the outcome perfectly: its only row is in category '{}'. The level and its row were left out."), d$factor, d$level, d$outcome)
                        else
                            jmvcore::format(.("{} = {} predicts the outcome perfectly: all {} of its rows are in category '{}'. The level and its rows were left out."), d$factor, d$level, d$n, d$outcome)),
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
                    empty_category = private$.notice(jmvcore::NoticeType$INFO,
                        if (length(d$categories) == 1)
                            jmvcore::format(.("Category '{}' of '{}' has no observations in the estimation sample, so it was left out."),
                                d$categories, d$variable)
                        else
                            jmvcore::format(.("Categories {} of '{}' have no observations in the estimation sample, so they were left out."),
                                private$.andList(paste0("'", d$categories, "'")), d$variable)),
                    dep_many_categories = private$.notice(jmvcore::NoticeType$WARNING,
                        jmvcore::format(.("'{}' has {} categories, so the model has {} coefficients. If it is a continuous measure, Linear Regression may be more suitable."),
                            d$variable, d$k, d$q)),
                    few_clusters = private$.notice(jmvcore::NoticeType$WARNING,
                        jmvcore::format(.("There are only {} clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."), d$G)),
                    no_slopes = self$results$modelFit$setNote("noSlopes",
                        .("With no predictors there is no slope coefficient to test."), init = FALSE),
                    wald_unavailable_rank = self$results$modelFit$setNote("waldUnavailable",
                        if (cluster)
                            jmvcore::format(.("The Wald test is not available: with {} clusters the clustered variance matrix has rank {}, less than the {} coefficients, so the slopes cannot be tested jointly."),
                                fit$fit$n_clusters, d$rank, d$k)
                        else
                            .("The Wald test is not available because the robust variance matrix is not of full rank."),
                        init = FALSE),
                    pred_test_rank = if (d$key %in% fit$var_tests$key && !(d$key %in% fit$pred_tests$key))
                        self$results$varTests$addFootnote(rowKey = d$key, col = "stat", private$.rankText(d))
                    else
                        self$results$predTests$addFootnote(rowKey = d$key, col = "chi2", private$.rankText(d)),
                    combine_test_rank = self$results$combineTests$addFootnote(
                        rowKey = private$.pairKey(fit$combine_tests[fit$combine_tests$label_a == d$a & fit$combine_tests$label_b == d$b, ]),
                        col = "chi2", private$.rankText(d)),
                    pred_test_unavailable = {
                        varTest <- d$key %in% fit$var_tests$key && !(d$key %in% fit$pred_tests$key)
                        label <- if (varTest || grepl("^(cov|factor):", d$key)) sub("^(cov|factor):", "", d$key)
                                 else fit$pred_tests$label[match(d$key, fit$pred_tests$key)]
                        # 1.0.0's text in Tests of Each Predictor; Tests of
                        # Each Variable's settled at Stop 2 (F14)
                        text <- if (varTest)
                            jmvcore::format(.("The likelihood-ratio test is not available: the model without {} could not be estimated."), label)
                        else
                            jmvcore::format(.("The likelihood-ratio test is not available: the model without {} did not converge."), label)
                        if (varTest)
                            self$results$varTests$addFootnote(rowKey = d$key, col = "stat", text)
                        else
                            self$results$predTests$addFootnote(rowKey = d$key, col = "chi2", text)
                    },
                    combine_test_unavailable = self$results$combineTests$addFootnote(
                        rowKey = private$.pairKey(fit$combine_tests[fit$combine_tests$label_a == d$a & fit$combine_tests$label_b == d$b, ]),
                        col = "chi2",
                        jmvcore::format(.("The likelihood-ratio test is not available: the model with the slopes of {} and {} constrained to be equal did not converge."),
                            d$a, d$b))
                )
            }
        },

        .rankText = function(d) {
            if (self$options$seType == "cluster")
                jmvcore::format(.("The test is not available: with {} clusters the clustered variance matrix of the tested coefficients has rank {}, less than the {} coefficients tested."),
                    d$G, d$rank, d$q)
            else
                .("The test is not available because the robust variance matrix of the tested coefficients is not of full rank.")
        },

        # Map a rejection code to a translated message and stop with it
        .reject = function(err, dep) {
            d <- err$data
            message <- layer_reject_message(self, err$code, d)
            if (is.null(message)) {
                message <- switch(err$code,
                    dep_two_categories = jmvcore::format(.("The dependent variable '{}' has only two categories in the rows used. Use Binary Regression (Logit/Probit) for an outcome with two categories."), dep),
                    dep_constant = jmvcore::format(.("The dependent variable '{}' takes only one value in the rows used, so the model cannot be estimated."), dep),
                    dep_not_categorical = jmvcore::format(.("The dependent variable '{}' must be numeric, or a Nominal or Ordinal variable."), dep),
                    dep_too_many_categories = jmvcore::format(.("'{}' has {} categories, more than the 30 a multinomial model allows here. Combine categories, or if it is a continuous measure, use Linear Regression."), dep, d$k),
                    level_outcome_empty = private$.emptyCellText(d$cells, dep),
                    separation_split = jmvcore::format(
                        .("{} predicts the outcome perfectly: its values in {} are all less than its values in {}. Its coefficients would be infinite, so the model cannot be estimated. Remove {} from the model."),
                        d$variable, private$.categoryPhrase(d$lower), private$.categoryPhrase(d$upper), d$variable),
                    separation_split_quasi = jmvcore::format(
                        .("{} predicts the outcome perfectly except at {} = {}: apart from rows at that value, its values in {} are all less than its values in {}. Its coefficients would be infinite, so the model cannot be estimated. Remove {} from the model."),
                        d$variable, d$variable, format(d$value, digits = 7), private$.categoryPhrase(d$lower),
                        private$.categoryPhrase(d$upper), d$variable),
                    separation_combination = jmvcore::format(
                        .("A combination of the predictors predicts the outcome perfectly for {} rows (their predicted probabilities are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors."),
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

        # level_outcome_empty (MD2): the factor, the level and the empty
        # categories, and the advice to merge levels or categories
        .emptyCellText = function(cells, dep) {
            if (length(cells) == 1) {
                c1 <- cells[[1]]
                if (length(c1$outcomes) == 1)
                    return(jmvcore::format(.("{} = {} has no rows in category '{}' of '{}', so its coefficients would be infinite and the model cannot be estimated. Merge {} with another level of {}, or merge '{}' with another category of '{}'."),
                        c1$factor, c1$level, c1$outcomes, dep, c1$level, c1$factor, c1$outcomes, dep))
                return(jmvcore::format(.("{} = {} has no rows in categories {} of '{}', so its coefficients would be infinite and the model cannot be estimated. Merge {} with another level of {}, or merge each of those categories with another category of '{}'."),
                    c1$factor, c1$level, private$.orList(paste0("'", c1$outcomes, "'")), dep, c1$level, c1$factor, dep))
            }
            parts <- vapply(cells, function(c1) jmvcore::format(.("{} = {} has none in {}"), c1$factor, c1$level,
                                                                private$.orList(paste0("'", c1$outcomes, "'"))), "")
            jmvcore::format(.("Some factor levels have no rows in some categories of '{}': {}. Their coefficients would be infinite, so the model cannot be estimated. Merge each such level with another level of its factor, or merge the categories with others."),
                dep, paste(parts, collapse = "; "))
        },

        # "category 'Walk'" or "categories 'Car', 'Bus' and 'Train'"
        .categoryPhrase = function(x) {
            quoted <- paste0("'", x, "'")
            if (length(x) == 1)
                jmvcore::format(.("category {}"), quoted)
            else
                jmvcore::format(.("categories {}"), private$.andList(quoted))
        },

        # "a", "a and b", "a, b and c"
        .andList = function(x) {
            n <- length(x)
            if (n <= 1)
                return(paste(x, collapse = ""))
            jmvcore::format(.("{} and {}"), paste(x[-n], collapse = ", "), x[n])
        },

        # "a", "a or b", "a, b or c"
        .orList = function(x) {
            n <- length(x)
            if (n <= 1)
                return(paste(x, collapse = ""))
            jmvcore::format(.("{} or {}"), paste(x[-n], collapse = ", "), x[n])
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
            # mnreg() has no default for baseLevel (a Level option), so the
            # call always names it: NULL for the default, or the chosen level
            if (option$name == "baseLevel") {
                value <- option$value
                if (is.null(value) || identical(value, ""))
                    return("baseLevel = NULL")
                return(paste0("baseLevel = ", encodeString(value, quote = '"')))
            }
            source <- layer_sourcify_variables(option, c("dep", "covs", "factors", "cluster", "weights", "cmeFocal", "cmeModerator", "mpVar"))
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
