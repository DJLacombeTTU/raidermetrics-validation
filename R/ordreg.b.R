# ordreg.b.R
#
# The jamovi binding for the ordered regression analysis (ORDINAL_SPEC.md,
# Section 3). It handles options and results only: estimation is ordreg_fit()
# in R/ordreg_fit.R, and the coefficient rows come from ols_terms() in
# R/ols_design.R, shared with the estimator so their keys cannot diverge
# (CLAUDE.md, hard rule 6). Notices, the shared rejection messages, syntax
# quoting and blank cells come from R/layer_common.R.
#
# The Vary across thresholds box holds predictors that are also in Covariates
# or Factors (the panel's Supplier, jamovi/js/ordreg.js). ordreg_fit()
# takes each predictor in one box only (OD6's interface), so a Vary variable
# is passed in `vary` and left out of `covs` or `factors`: it enters as a
# covariate when it is in Covariates and as a factor when it is in Factors,
# after the other predictors of its box (ordreg_layer_model()).
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller, so all messages are built inside the methods below or in the shared
# helpers, which take the analysis as `self`. Non-ASCII characters are
# written as escapes (\u03c7 is chi, \u00b2 is a superscript 2, \u2264 is
# less than or equal to).

# The outcome in its category order (CONVENTIONS.md, Section 4). A factor
# with jamovi's integer codes (the "values" attribute of an Integer column)
# is put in code order, keeping its labels: jamovi stores an integer
# variable's levels in import order, order of entry, or the order set in
# Setup, none of which need be the order of the codes. Any other factor keeps
# its listed order; a numeric outcome is ordered by ordreg_fit(). Called
# before any subsetting, which drops the attribute. Returns the outcome,
# whether it was coded, whether its stored order differed from its code
# order (Notice categories_by_code), and whether a factor without codes has
# three or more levels in exact alphabetical order (Notice
# categories_alphabetical). Alphabetical order is Unicode codepoint order
# (sort(method = "radix"), R's C-locale order), the order of Python's
# list.sort(), which jamovi's importer applies to text values
# (ColumnReader.ruminate).
ordreg_layer_outcome <- function(y) {
  codes <- attr(y, "values", exact = TRUE)
  if (is.factor(y) && !is.null(codes) && length(codes) == nlevels(y)) {
    o <- order(codes)
    return(list(y = factor(y, levels = levels(y)[o]), coded = TRUE,
                reordered = !identical(o, seq_along(codes)), alphabetical = FALSE))
  }
  alphabetical <- is.factor(y) && nlevels(y) >= 3 && identical(levels(y), sort(levels(y), method = "radix"))
  list(y = y, coded = FALSE, reordered = FALSE, alphabetical = alphabetical)
}

# The predictors as ordreg_fit() takes them: Covariates and Factors without
# the Vary variables, and Vary across thresholds, whose variables ordreg_fit()
# appends to the covariates (numeric) or the factors (factor), in the Vary
# box's order (so for collinearity a Vary term counts as later than the
# parallel terms of its box). The tables list the terms in the user's order
# instead: box_covs and box_factors are the boxes as given, and order is the
# variables in that order, covariates first. absent lists the Vary variables
# in neither box (rejected: vary_not_in_model).
ordreg_layer_model <- function(covs, factors, vary) {
  vary_covs <- vary[vary %in% covs]
  vary_factors <- vary[vary %in% factors & !(vary %in% covs)]
  list(
    fit_covs = setdiff(covs, vary), fit_factors = setdiff(factors, vary), vary = c(vary_covs, vary_factors),
    covs = c(setdiff(covs, vary), vary_covs), factors = c(setdiff(factors, vary), vary_factors),
    box_covs = covs, box_factors = factors, order = c(covs, factors),
    vary_covs = vary_covs, vary_factors = vary_factors, absent = vary[!(vary %in% c(covs, factors))])
}

# A fit table's rows in the user's term order: by each row's variable, in
# `order`, keeping the estimator's order within a variable (its levels,
# thresholds and categories)
ordreg_layer_user_order <- function(tab, order) {
  if (nrow(tab) == 0) return(tab)
  tab[order(match(tab$variable, order), seq_len(nrow(tab))), , drop = FALSE]
}

ordregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "ordregClass",
    inherit = ordregBase,
    private = list(
        .noticeCount = 0,

        .init = function() {
            model <- private$.model()
            dep <- self$options$dep
            weighted <- !is.null(self$options$weights)
            # the generalized model: a variable in Vary across thresholds, or
            # (from 1.3.0) a term in Vary across thresholds (terms)
            vary <- length(model$vary) > 0 || !is.null(tl_vary_terms(self))
            results <- self$results

            # Rows from the variables and their levels alone: in jamovi .init()
            # sees the columns and their levels but no rows. A factor outcome
            # gives the thresholds and categories, in code order when it has
            # codes; a numeric outcome's rows are added in .run(). Terms are
            # listed in the user's order: covariates, then factors, each in
            # box order, a Vary term in its place with its threshold rows
            categories <- NULL
            if (!is.null(dep) && dep %in% names(self$data)) {
                y <- ordreg_layer_outcome(self$data[[dep]])$y
                if (is.factor(y))
                    categories <- levels(y)
            }
            # The engine's rows (INTERACTIONS_SPEC.md, Section 14.2, item 3),
            # in the user's order as the fit's: with no declared terms,
            # 1.0.0's; products and squares after the main effects
            levels <- ols_factor_levels(self$data, model$box_factors)
            terms <- tl_coef_rows(self, model$box_covs, model$box_factors)
            terms <- ordreg_layer_user_order(terms[terms$type != "intercept", ], model$order)
            effects <- ordreg_layer_user_order(tl_effect_rows(self, model$box_covs, model$box_factors), model$order)
            record <- tryCatch(terms_rows(model$box_covs, model$box_factors, levels, tl_model_terms(self), tl_transforms(self))$record,
                               raidermetrics_reject = function(e) NULL)
            # The Threshold column: bound to Vary across thresholds in the
            # YAML; shown too when only terms vary (1.3.0; Y4)
            if (length(model$vary) == 0 && !is.null(tl_vary_terms(self))) {
                results$coefs$getColumn("threshold")$setVisible(TRUE)
                results$oddsRatios$getColumn("threshold")$setVisible(TRUE)
            }
            rows <- private$.rowSpecs(terms, model, levels, categories, effects,
                                      tl_model_factors(self, model$box_covs, model$box_factors), record)
            for (name in c("coefs", "oddsRatios", "thresholds", "ame", "mem", "predMargins"))
                private$.setRows(results[[name]], rows[[name]])
            results$brantTest$addRow(rowKey = "_all", values = list(term = .("Overall")))
            for (i in seq_len(nrow(terms)))
                results$brantTest$addRow(rowKey = terms$key[i], values = list(term = terms$label[i]))

            ciTitle <- jmvcore::format(.("{}% Confidence Interval"), self$options$ciWidth)
            for (table in list(results$coefs, results$thresholds, results$oddsRatios, results$ame, results$mem,
                               results$predMargins, results$cme, results$cmeDiff, results$turningPoints)) {
                table$getColumn("lower")$setSuperTitle(ciTitle)
                table$getColumn("upper")$setSuperTitle(ciTitle)
            }

            # Titles, visibility and footnotes that depend on options only
            lr <- self$options$seType == "oim"
            fitTable <- results$modelFit
            fitTable$getColumn("ll")$setTitle(
                if (weighted) .("Log pseudolikelihood") else .("Log likelihood"))
            fitTable$getColumn("chi2")$setTitle(if (lr) .("LR \u03c7\u00b2") else .("Wald \u03c7\u00b2"))
            fitTable$setNote("test",
                if (lr)
                    .("LR test of the slopes against a model with thresholds only, \u03c7\u00b2 on the number of slopes.")
                else
                    .("Wald test of the slopes using the selected standard errors, \u03c7\u00b2 on the number of slopes."),
                init = TRUE)
            fitTable$setNote("pseudoR2",
                .("McFadden's pseudo R\u00b2, 1 - ll/ll0, where ll0 is the log likelihood of the model with thresholds only."),
                init = TRUE)
            if (weighted) {
                fitTable$getColumn("aic")$setVisible(FALSE)
                fitTable$getColumn("bic")$setVisible(FALSE)
                fitTable$setNote("pseudoWeights", .("Pseudo R\u00b2 is computed from the pseudo-likelihood."), init = TRUE)
                fitTable$setNote("icHidden",
                    .("AIC and BIC are not shown: with probability weights the log likelihood is a pseudo-likelihood, so information criteria are not defined."),
                    init = TRUE)
            }
            if (self$options$brant && !(self$options$link == "logit" && lr))
                fitTable$setNote("brantHidden",
                    .("The Brant test is not shown: it is available only for logit with model-based standard errors, because it cannot use robust or clustered standard errors. To test proportional odds with the selected standard errors, use Vary across thresholds and the test of the constraints."),
                    init = TRUE)

            seNote <- private$.seTypeNote()
            for (table in list(results$coefs, results$thresholds, results$oddsRatios, results$ame, results$mem,
                               results$predMargins, results$cme))
                table$setNote("seType", seNote, init = TRUE)
            results$coefs$setNote("direction", .("Positive coefficients move probability toward higher categories."),
                init = TRUE)
            if (vary)
                results$coefs$setNote("vary",
                    .("Terms in Vary across thresholds have a coefficient at each threshold. At threshold a|b, a positive coefficient moves probability from the categories up to a to those from b up."),
                    init = TRUE)
            if (!is.null(dep))
                results$thresholds$setNote("model", jmvcore::format(
                    if (self$options$link == "logit")
                        .("Thresholds of the cumulative model P({} \u2264 j) = F(threshold j - linear predictor), with F the logistic distribution function.")
                    else
                        .("Thresholds of the cumulative model P({} \u2264 j) = F(threshold j - linear predictor), with F the standard normal distribution function."),
                    dep), init = TRUE)
            results$thresholds$setNote("noTest",
                .("Thresholds have no z test or p-value, because their values depend on where the latent scale is centered."),
                init = TRUE)
            results$oddsRatios$setNote("odds",
                if (vary || length(tl_vary_terms(self)) > 0)
                    .("Odds ratios for a higher category against a lower or equal one, the same at every threshold except for terms in Vary across thresholds. Thresholds are not exponentiated.")
                else
                    .("Odds ratios for a higher category against a lower or equal one, the same at every threshold. Thresholds are not exponentiated."),
                init = TRUE)
            if (vary)
                results$oddsRatios$setNote("vary", .("For a term in Vary across thresholds, the odds ratio at each threshold."),
                    init = TRUE)
            results$mem$setNote("at",
                .("Evaluated at the means of the covariates and at the proportions of each factor level in the sample."),
                init = TRUE)
            # With no factors the table has no rows, and jamovi shows no
            # footnote on it: it is hidden, and .run() gives the Notice
            if (length(model$factors) == 0)
                results$predMargins$setVisible(FALSE)
            else
                results$predMargins$setNote("margins",
                    .("The average predicted probability of each category with every row set to the given level."),
                    init = TRUE)
            # With no predictors the coefficients, the odds ratios and the two
            # marginal-effects tables have no rows (the thresholds have a
            # table of their own): hidden too, with the Notices from .run()
            if (length(model$covs) + length(model$factors) == 0) {
                results$coefs$setVisible(FALSE)
                results$oddsRatios$setVisible(FALSE)
                results$ame$setVisible(FALSE)
                results$mem$setVisible(FALSE)
            }
            results$brantTest$setNote("independence",
                .("The Brant test assumes that the observations are independent. When they come in groups, such as students within schools, it rejects proportional odds too often, even when proportional odds holds. For grouped data, put the predictor in Vary across thresholds and use the test of the constraints with Clustered standard errors."),
                init = TRUE)
            if (vary)
                results$brantTest$setNote("vary",
                    .("The Brant test is of the model with every term parallel; it does not depend on Vary across thresholds."),
                    init = TRUE)
            # The constraint test: LR under model-based SEs (a weighted
            # model-based fit is rejected), Wald otherwise
            constraints <- results$constraints
            # shown with either box in use: the r.yaml's visible: names only
            # Vary across thresholds, and setVisible() replaces it (jmvcore
            # 2.7.35's ResultsElement; D3f-S1-07)
            if (length(model$vary) == 0 && !is.null(tl_vary_terms(self)))
                constraints$setVisible(TRUE)
            constraints$getColumn("chi2")$setTitle(if (lr) .("LR \u03c7\u00b2") else .("Wald \u03c7\u00b2"))
            if (lr) {
                constraints$setNote("test",
                    .("LR test that each term in Vary across thresholds has the same coefficient at every threshold (this model against the proportional odds model), \u03c7\u00b2 on the number of constraints."),
                    init = TRUE)
                constraints$setNote("independence",
                    .("The likelihood-ratio test assumes that the observations are independent. When they come in groups, such as students within schools, it rejects the constraints too often, even when they hold. For grouped data, choose Clustered standard errors, which give a Wald test that allows for the grouping."),
                    init = TRUE)
            } else {
                constraints$setNote("test",
                    .("Wald test that each term in Vary across thresholds has the same coefficient at every threshold, using the selected standard errors, \u03c7\u00b2 on the number of constraints."),
                    init = TRUE)
                if (self$options$seType == "cluster")
                    constraints$setNote("fewClusters",
                        .("With few clusters, the clustered test can reject the constraints too often even when they hold. Treat a p-value close to the cutoff with caution."),
                        init = TRUE)
            }
            # 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7; R/diag_layer.R): the
            # categories from the outcome's levels (jamovi's Ordinal variable)
            depv <- self$options$dep
            J <- if (!is.null(depv) && is.factor(self$data[[depv]])) nlevels(self$data[[depv]]) else NULL
            dl_init(self, "ordreg", list(J = J))
        },

        .run = function() {
            dep <- self$options$dep
            if (is.null(dep))
                return()

            model <- private$.model()
            seType <- self$options$seType
            cluster <- if (seType == "cluster") self$options$cluster else NULL
            weights <- self$options$weights

            # Headless and syntax calls have no panel to keep Vary across
            # thresholds within the model, so a variable in neither box is
            # rejected rather than added
            if (length(model$absent) > 0)
                layer_stop(
                    if (length(model$absent) == 1)
                        jmvcore::format(.("{} is in Vary across thresholds but not in Covariates or Factors. Put it in Covariates or Factors as well, or remove it from Vary across thresholds."),
                            model$absent)
                    else
                        jmvcore::format(.("{} are in Vary across thresholds but not in Covariates or Factors. Put them in Covariates or Factors as well, or remove them from Vary across thresholds."),
                            private$.andList(model$absent)))

            # The outcome in code order and the covariates and the weight to
            # numbers, before listwise deletion (in ordreg_fit), as in
            # binreg.b.R. A Vary variable from Covariates is then numeric
            # (jmvcore's option check refuses a covariate that cannot be), so
            # it enters as a covariate; one from Factors enters as a factor.
            data <- self$data
            outcome <- ordreg_layer_outcome(data[[dep]])
            data[[dep]] <- outcome$y
            for (v in c(model$covs, weights))
                data[[v]] <- jmvcore::toNumeric(data[[v]])
            for (v in model$vary_factors) {
                if (!is.factor(data[[v]]) && !is.character(data[[v]]))
                    data[[v]] <- factor(data[[v]])
            }

            fit <- tryCatch(
                tl_with_terms(self, ordreg_fit, data, dep, model$fit_covs, model$fit_factors, vary = model$vary,
                           link = self$options$link, seType = seType, cluster = cluster, weights = weights,
                           ciWidth = self$options$ciWidth, varyTerms = tl_vary_terms(self)),
                raidermetrics_reject = function(e) e)
            if (inherits(fit, "raidermetrics_reject"))
                private$.reject(fit, dep)

            private$.noticeCount <- 0
            if (data_weights_ignored(private$.weightsStatus))
                private$.notice(jmvcore::NoticeType$INFO, layer_data_weights_text(self))
            if (outcome$reordered)
                private$.notice(jmvcore::NoticeType$INFO, jmvcore::format(
                    .("'{}' is ordered by its numeric codes, from lowest to highest: {}. Reordering its levels in the data setup does not change this; recode the values to change the order."),
                    dep, paste(levels(outcome$y), collapse = ", ")))
            if (outcome$alphabetical)
                private$.notice(jmvcore::NoticeType$INFO, jmvcore::format(
                    .("The categories of '{}' are in alphabetical order, which is how text values are ordered when data are imported: {}. If that is not their natural order, reorder the levels in the variable's setup."),
                    dep, paste(levels(outcome$y), collapse = ", ")))
            if (seType != "cluster" && !is.null(self$options$cluster))
                private$.notice(jmvcore::NoticeType$INFO,
                    jmvcore::format(.("{} is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it."), self$options$cluster))

            # Rows the fit has and .init() could not know: a numeric outcome's
            # categories, a category with no rows, a Vary term that is omitted
            rows <- private$.fitRowSpecs(fit, model$order)
            for (name in names(rows))
                private$.setRows(self$results[[name]], rows[[name]])

            private$.fillModelFit(fit)
            private$.fillTerms(self$results$coefs, fit$coefs)
            private$.fillTerms(self$results$thresholds, transform(fit$thresholds, z = NA, p = NA, omitted = FALSE))
            if (!is.null(fit$odds_ratios)) {
                private$.fillTerms(self$results$oddsRatios, fit$odds_ratios)
                layer_ratio_overflow(self, self$results$oddsRatios, fit$odds_ratios, "or", private$.notice)
            }
            private$.fillTerms(self$results$ame, fit$ame)
            private$.fillTerms(self$results$mem, fit$mem)
            private$.fillTerms(self$results$predMargins, fit$pred_probs)
            private$.fillBrant(fit)
            private$.fillConstraints(fit)
            private$.fillFootnotes(fit, dep)
            # 1.1.0's tables and footnotes (INTERACTIONS_SPEC.md, Section 6.3)
            tl_effect_notes(self, self$results$ame, self$results$mem)
            if (!is.null(fit$odds_ratios))
                tl_ratio_note(self, self$results$oddsRatios, fit)
            categories <- fit$fit$categories
            tl_fill_cme(self, fit, self$results$cme, self$results$cmeDiff,
                        eqLabel = function(eq) categories[as.integer(sub("^out", "", eq))],
                        scaleWord = .("each category's probability"))
            tl_fill_tp(self, fit, self$results$turningPoints)
            # the tests in the user's order, as every other table (a product or
            # square after the main effects)
            byUser <- function(tab, vars) {
                if (is.null(tab) || nrow(tab) == 0)
                    return(tab)
                tab$variable <- vars
                ordreg_layer_user_order(tab, model$order)
            }
            tt <- fit[["term_tests"]]
            if (!is.null(tt))
                tt <- byUser(tt, ifelse(grepl("^cov:", tt$key), sub("^cov:", "", tt$key),
                                        ifelse(grepl("^fac:", tt$key), sub("^fac:[0-9]+:", "", tt$key), NA_character_)))
            vt <- fit[["var_tests"]]
            if (!is.null(vt))
                vt <- byUser(vt, vt$key)
            tl_fill_tests(self, list(term_tests = tt, notes = fit$notes), self$results$termTests, "terms")
            tl_fill_tests(self, list(var_tests = vt, notes = fit$notes), self$results$varTests, "variables")
            private$.fillNotes(fit)
            # The coefficients table has no checkbox, so its Notice is always
            # given; it names the odds ratios when that table would be shown
            if (length(model$covs) + length(model$factors) == 0) {
                layer_empty_table(list(self$results$coefs, self$results$oddsRatios), TRUE,
                    if (isTRUE(self$options$oddsRatios) && self$options$link == "logit")
                        .("With no predictors there are no coefficients or odds ratios: the model has only its thresholds.")
                    else
                        .("With no predictors there are no coefficients: the model has only its thresholds."),
                    private$.notice)
                layer_empty_table(list(self$results$ame, self$results$mem), c(self$options$ame, self$options$mem),
                                  layer_no_predictors_text(self), private$.notice)
            }
            if (length(model$factors) == 0)
                layer_empty_table(self$results$predMargins, self$options$predMargins, layer_no_factors_text(self), private$.notice)
            # 1.2.0: the link test, elasticities and plots (R/diag_layer.R)
            cats <- fit$fit$categories
            outs <- paste0("out", seq_along(cats))
            dl_run(self, "ordreg", fit, data,
                   list(dep = dep, covs = model$fit_covs, factors = model$fit_factors, vary = model$vary, link = self$options$link,
                        seType = seType, cluster = cluster, weights = weights, modelTerms = tl_model_terms(self),
                        transforms = tl_transforms(self), varyTerms = tl_vary_terms(self)),
                   private$.notice, list(depName = dep, ylab = .("Probability"), effectOn = .("the probability"),
                                         scaleLabels = stats::setNames(as.list(cats), outs),
                                         plotLabels = stats::setNames(as.list(paste0(dep, " = ", cats)), outs)))
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        # The rows of every table from the model's terms and the outcome's
        # categories (NULL when not known): a list of data frames with the
        # row key and the label columns of each table
        .rowSpecs = function(terms, model, levels, categories, effectRows = terms, pmFactors = model$box_factors,
                             record = NULL) {
            J <- length(categories)
            thr <- if (J >= 2) ordreg_threshold_labels(categories) else character(0)
            coefs <- list()
            # the rows that vary: ordreg_vary_keys(), the estimator's rule,
            # with the varying terms when the options can be read into terms
            # (an entry not in the model is rejected in .run())
            varyTerms <- if (is.null(record)) NULL else tl_vary_terms(self)
            varyKeys <- tryCatch(ordreg_vary_keys(terms$key, terms, model$vary, varyTerms, record),
                                 error = function(e) ordreg_vary_keys(terms$key, terms, model$vary))
            for (i in seq_len(nrow(terms))) {
                varies <- terms$key[i] %in% varyKeys && length(thr) > 0
                if (varies) {
                    coefs[[i]] <- data.frame(key = paste0(terms$key[i], "|thr:", seq_along(thr)), term = terms$label[i],
                                             threshold = thr, stringsAsFactors = FALSE)
                } else {
                    coefs[[i]] <- data.frame(key = terms$key[i], term = terms$label[i], threshold = "",
                                             stringsAsFactors = FALSE)
                }
            }
            coefs <- private$.bind(coefs, c("key", "term", "threshold"))
            effects <- list()
            margins <- list()
            if (J > 0) {
                for (i in seq_len(nrow(effectRows)))
                    effects[[i]] <- data.frame(key = ordreg_margin_key(seq_len(J), effectRows$key[i]), term = effectRows$label[i],
                                               outcome = categories, stringsAsFactors = FALSE)
                for (v in pmFactors) {
                    for (lev in levels[[v]])
                        margins[[length(margins) + 1]] <- data.frame(
                            key = ordreg_margin_key(seq_len(J), term_key_fac(v, lev)), factor = v, level = lev,
                            outcome = categories, stringsAsFactors = FALSE)
                }
            }
            effects <- private$.bind(effects, c("key", "term", "outcome"))
            list(
                coefs = coefs, oddsRatios = coefs,
                thresholds = data.frame(key = sprintf("thr:%d", seq_along(thr)), threshold = thr, stringsAsFactors = FALSE),
                ame = effects, mem = effects,
                predMargins = private$.bind(margins, c("key", "factor", "level", "outcome")))
        },

        # The same rows from the fit's own tables, in the user's term order
        .fitRowSpecs = function(fit, order) {
            fc <- ordreg_layer_user_order(fit$coefs, order)
            coefs <- data.frame(key = fc$key, term = fc$label,
                                threshold = if (is.null(fc$threshold_label)) rep("", nrow(fc)) else
                                    ifelse(is.na(fc$threshold_label), "", fc$threshold_label),
                                stringsAsFactors = FALSE)
            effects <- function(tab) {
                tab <- ordreg_layer_user_order(tab, order)
                data.frame(key = tab$key, term = tab$label, outcome = tab$outcome_label, stringsAsFactors = FALSE)
            }
            pm <- ordreg_layer_user_order(fit$pred_probs, order)
            list(
                coefs = coefs, oddsRatios = coefs,
                thresholds = data.frame(key = fit$thresholds$key, threshold = fit$thresholds$label, stringsAsFactors = FALSE),
                ame = effects(fit$ame), mem = effects(fit$mem),
                predMargins = data.frame(key = pm$key, factor = pm$variable, level = pm$level, outcome = pm$outcome_label,
                                         stringsAsFactors = FALSE))
        },

        .bind = function(parts, columns) {
            if (length(parts) == 0) {
                out <- as.data.frame(stats::setNames(rep(list(character(0)), length(columns)), columns),
                                     stringsAsFactors = FALSE)
                return(out)
            }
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

        # Fill a table of terms from one of ordreg_fit()'s tables, by key.
        # setRow() skips values with no column, so the z and p of the
        # thresholds and the predictive margins (tables without those
        # columns) are not shown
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

        # The Brant test (shown for logit with model-based SEs): the overall
        # row and one row per term; a term omitted from the model has a blank
        # row with the coefficient table's reason
        .fillBrant = function(fit) {
            table <- self$results$brantTest
            b <- fit$brant
            blank <- list(chi2 = "", df = "", p = "")
            for (key in unlist(table$rowKeys))
                table$setRow(rowKey = key, values = blank)
            if (b$status == "unavailable") {
                table$setNote("unavailable", jmvcore::format(
                    .("The Brant test is not available: the binary logit for threshold {} could not be estimated, because the predictors separate the categories on either side of it or the fit did not converge."),
                    ordreg_threshold_labels(fit$fit$categories)[b$threshold]), init = FALSE)
                return()
            }
            if (b$status == "no_slopes") {
                table$setNote("noSlopes", .("With no predictors there is no slope coefficient to test."), init = FALSE)
                return()
            }
            if (b$status != "ok")
                return()
            for (i in seq_len(nrow(b$table)))
                table$setRow(rowKey = b$table$term[i], values = list(
                    chi2 = b$table$chi2[i], df = as.integer(b$table$df[i]), p = b$table$p[i]))
            terms <- fit$coefs[!duplicated(if (is.null(fit$coefs$term_key)) fit$coefs$key else fit$coefs$term_key), ]
            omitted <- terms[terms$omitted, ]
            for (i in seq_len(nrow(omitted))) {
                key <- if (is.null(omitted$term_key)) omitted$key[i] else omitted$term_key[i]
                table$addFootnote(rowKey = key, col = "chi2", private$.omitReason(omitted$omit_reason[i]))
            }
            if (nrow(omitted) > 0)
                table$setNote("omitted", .("The test uses the terms that are not omitted."), init = FALSE)
        },

        # The test of the proportional odds constraints (Vary not empty)
        .fillConstraints = function(fit) {
            if (length(private$.model()$vary) == 0 && is.null(tl_vary_terms(self)))
                return()
            table <- self$results$constraints
            ct <- fit$fit$constraint_test
            if (is.null(ct)) {
                table$setRow(rowNo = 1, values = list(chi2 = "", df = "", p = ""))
                table$setNote("noVarying",
                    .("No coefficient varies across thresholds (the terms in Vary across thresholds are omitted), so there are no constraints to test."),
                    init = FALSE)
                return()
            }
            table$setRow(rowNo = 1, values = list(chi2 = blank_cell(ct$chi2), df = as.integer(ct$df), p = blank_cell(ct$p)))
        },

        # Footnotes that depend on the data: the reference levels, the
        # categories, and the meaning of the marginal effects
        .fillFootnotes = function(fit, dep) {
            refs <- fit$fit$reference_levels
            for (v in names(refs)) {
                self$results$coefs$setNote(paste0("reference", match(v, names(refs))),
                    jmvcore::format(.("Reference level of {}: {}."), v, refs[[v]]), init = FALSE)
            }
            self$results$thresholds$setNote("categories", jmvcore::format(
                .("Categories of {}, from lowest to highest: {}."), dep, paste(fit$fit$categories, collapse = ", ")),
                init = FALSE)
            self$results$ame$setNote("effects", jmvcore::format(
                .("Effects on the probability of each category of {}. For a covariate, the average derivative; for a factor level, the average change in probability from the reference level. An effect of 0.05 is 5 percentage points. Each term's effects sum to zero across the categories, because the probabilities sum to one. Delta-method standard errors."),
                dep), init = FALSE)
            self$results$mem$setNote("effects", jmvcore::format(
                .("Effects on the probability of each category of {}. For a covariate, the derivative at the means; for a factor level, the change in probability from the reference level at the means. An effect of 0.05 is 5 percentage points. Each term's effects sum to zero across the categories, because the probabilities sum to one. Delta-method standard errors."),
                dep), init = FALSE)
        },

        .fillNotes = function(fit) {
            labelOf <- function(keys) {
                tab <- fit$coefs[!duplicated(if (is.null(fit$coefs$term_key)) fit$coefs$key else fit$coefs$term_key), ]
                k <- if (is.null(tab$term_key)) tab$key else tab$term_key
                paste(tab$label[match(keys, k)], collapse = ", ")
            }
            codes <- vapply(fit$notes, function(x) x$code, character(1))
            extreme <- fit$notes[codes == "level_predicts_extreme"]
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
                    level_predicts_extreme = private$.notice(jmvcore::NoticeType$WARNING,
                        if (d$side == "lowest") {
                            if (d$n == 1) jmvcore::format(.("{} = {} predicts the outcome perfectly: its only row is in the lowest category, '{}'. The level and its row were left out."), d$factor, d$level, d$category)
                            else jmvcore::format(.("{} = {} predicts the outcome perfectly: all {} of its rows are in the lowest category, '{}'. The level and its rows were left out."), d$factor, d$level, d$n, d$category)
                        } else {
                            if (d$n == 1) jmvcore::format(.("{} = {} predicts the outcome perfectly: its only row is in the highest category, '{}'. The level and its row were left out."), d$factor, d$level, d$category)
                            else jmvcore::format(.("{} = {} predicts the outcome perfectly: all {} of its rows are in the highest category, '{}'. The level and its rows were left out."), d$factor, d$level, d$n, d$category)
                        }),
                    reference_changed = {
                        first <- ols_factor_levels(self$data, d$factor)[[1]][1]
                        dropped <- any(vapply(extreme, function(p) identical(p$data$factor, d$factor) &&
                                                  identical(p$data$level, first), logical(1)))
                        private$.notice(jmvcore::NoticeType$INFO,
                            if (dropped)
                                jmvcore::format(.("The first level of {} was left out because it predicts the outcome perfectly, so {} is the reference level."), d$factor, d$level)
                            else
                                jmvcore::format(.("The first level of {} has no observations in the estimation sample, so {} is the reference level."), d$factor, d$level))
                    },
                    empty_category = private$.notice(jmvcore::NoticeType$INFO,
                        if (length(d$categories) == 1)
                            jmvcore::format(.("Category '{}' of '{}' has no observations in the estimation sample, so it was left out. The thresholds are {}."),
                                d$categories, d$variable, private$.andList(d$thresholds))
                        else
                            jmvcore::format(.("Categories {} of '{}' have no observations in the estimation sample, so they were left out. The thresholds are {}."),
                                private$.andList(paste0("'", d$categories, "'")), d$variable, private$.andList(d$thresholds))),
                    dep_many_categories = private$.notice(jmvcore::NoticeType$WARNING,
                        jmvcore::format(.("'{}' has {} categories. If it is a continuous measure, Linear Regression may be more suitable."), d$variable, d$k)),
                    negative_probabilities = private$.notice(jmvcore::NoticeType$WARNING,
                        private$.negativeText(d$n, min(fit$fitted))),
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
                        init = FALSE),
                    constraint_test_unavailable = self$results$constraints$setNote("unavailable",
                        .("The test of the constraints is not available: the model without coefficients for each threshold did not converge."),
                        init = FALSE),
                    constraint_test_rank = self$results$constraints$setNote("rank",
                        if (!is.na(d$G))
                            jmvcore::format(.("The test of the constraints is not available: with {} clusters the clustered variance matrix of the constraints has rank {}, less than the {} constraints."),
                                d$G, d$rank, d$q)
                        else
                            .("The test of the constraints is not available because the robust variance matrix of the constraints is not of full rank."),
                        init = FALSE)
                    # constraint_test_wald_weights is not shown: a weighted fit
                    # has robust or clustered SEs, so its test is the Wald test
                    # the test footnote describes (O4 decision)
                )
            }
        },

        # The negative_probabilities Notice: the most negative probability to
        # 2 significant digits when it is -0.0001 or below, otherwise as a
        # range (O4 decision)
        .negativeText = function(n, p) {
            tiny <- p > -1e-4
            shown <- formatC(signif(p, 2), format = "fg", digits = 2)
            if (n == 1) {
                if (tiny) .("1 row has a negative predicted probability for at least one category (between -0.0001 and 0). The estimates are reported; letting fewer predictors vary across thresholds can avoid this.")
                else jmvcore::format(.("1 row has a negative predicted probability for at least one category ({}). The estimates are reported; letting fewer predictors vary across thresholds can avoid this."), shown)
            } else {
                if (tiny) jmvcore::format(.("{} rows have a negative predicted probability for at least one category (the most negative is between -0.0001 and 0). The estimates are reported; letting fewer predictors vary across thresholds can avoid this."), n)
                else jmvcore::format(.("{} rows have a negative predicted probability for at least one category (the most negative is {}). The estimates are reported; letting fewer predictors vary across thresholds can avoid this."), n, shown)
            }
        },

        # Map a rejection code to a translated message and stop with it
        .reject = function(err, dep) {
            d <- err$data
            message <- layer_reject_message(self, err$code, d)
            if (is.null(message)) {
                message <- switch(err$code,
                    dep_two_categories = jmvcore::format(.("The dependent variable '{}' has only two categories in the rows used. Use Binary Regression (Logit/Probit) for an outcome with two categories."), dep),
                    dep_constant = jmvcore::format(.("The dependent variable '{}' takes only one value in the rows used, so the model cannot be estimated."), dep),
                    dep_too_many_categories = jmvcore::format(.("'{}' has {} categories, more than the 100 an ordered model allows here. If it is a continuous measure, use Linear Regression."), dep, d$k),
                    dep_not_ordinal = jmvcore::format(.("The dependent variable '{}' must be numeric, or a Nominal or Ordinal variable."), dep),
                    separation_complete = jmvcore::format(
                        if (d$direction == "above")
                            .("{} predicts the outcome perfectly: each category's values of {} are all greater than those of the category below it. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model.")
                        else
                            .("{} predicts the outcome perfectly: each category's values of {} are all less than those of the category below it. Its coefficient would be infinite, so the model cannot be estimated. Remove {} from the model."),
                        d$variable, d$variable, d$variable),
                    separation_quasi = jmvcore::format(
                        if (d$direction == "above")
                            .("{} predicts the outcome perfectly except at {} = {}: apart from rows at that value, each category's values of {} are all greater than those of the category below it. Its coefficient would be infinite, so the model cannot be estimated. Remove {}, or, if it is a 0/1 indicator whose rows at one of its two values are all in the lowest or all in the highest category, move it to Factors.")
                        else
                            .("{} predicts the outcome perfectly except at {} = {}: apart from rows at that value, each category's values of {} are all less than those of the category below it. Its coefficient would be infinite, so the model cannot be estimated. Remove {}, or, if it is a 0/1 indicator whose rows at one of its two values are all in the lowest or all in the highest category, move it to Factors."),
                        d$variable, d$variable, format(d$value, digits = 7), d$variable, d$variable),
                    separation_combination = jmvcore::format(
                        .("A combination of the predictors predicts the outcome perfectly for {} rows (their predicted probabilities are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors."),
                        d$n),
                    separation_vary = private$.separationVaryText(d$pairs),
                    separation_vary_combination = {
                        pairs <- d$pairs
                        thresholds <- unique(pairs$threshold_label[order(pairs$threshold)])
                        # a varying term's column is named by its term (W26)
                        isTerm <- if (is.null(pairs$term_key)) rep(FALSE, nrow(pairs)) else !is.na(pairs$term_key)
                        named <- unique(ifelse(isTerm, if (is.null(pairs$term_label)) "" else pairs$term_label,
                                               private$.predictorName(pairs$variable, pairs$level)))
                        if (any(isTerm))
                            jmvcore::format(
                                if (length(thresholds) == 1)
                                    .("A combination of the predictors that vary across thresholds predicts the outcome perfectly at threshold {} for {} rows (their predicted probabilities are 0 or 1), so the coefficients of {} there would be infinite. Remove one of them from Vary across thresholds or Vary across thresholds (terms).")
                                else
                                    .("A combination of the predictors that vary across thresholds predicts the outcome perfectly at thresholds {} for {} rows (their predicted probabilities are 0 or 1), so the coefficients of {} there would be infinite. Remove one of them from Vary across thresholds or Vary across thresholds (terms)."),
                                private$.andList(thresholds), d$n_rows, private$.andList(named))
                        else
                        jmvcore::format(
                            if (length(thresholds) == 1)
                                .("A combination of the predictors that vary across thresholds predicts the outcome perfectly at threshold {} for {} rows (their predicted probabilities are 0 or 1), so the coefficients of {} there would be infinite. Remove one of them from Vary across thresholds.")
                            else
                                .("A combination of the predictors that vary across thresholds predicts the outcome perfectly at thresholds {} for {} rows (their predicted probabilities are 0 or 1), so the coefficients of {} there would be infinite. Remove one of them from Vary across thresholds."),
                            private$.andList(thresholds), d$n_rows, private$.andList(named))
                    },
                    not_converged = jmvcore::format(
                        .("The estimates did not converge after {} iterations. Check for predictors that nearly predict the outcome perfectly, or that have very large values; rescaling them can help."),
                        d$iterations),
                    weights_se_not_allowed = .("Probability weights require Robust or Clustered standard errors."),
                    .("The model could not be estimated."))
            }
            layer_stop(message)
        },

        # separation_vary: one sentence per predictor (a covariate, or a
        # factor level), with the thresholds where it separates, then the
        # instruction
        .separationVaryText = function(pairs) {
            pairs <- pairs[order(match(pairs$key, unique(pairs$key)), pairs$threshold), ]
            sentences <- character(0)
            # a varying product or square (1.3.0; W25): one sentence per term,
            # its columns' thresholds together, and its own remedy
            isTerm <- if (is.null(pairs$term_key)) rep(FALSE, nrow(pairs)) else !is.na(pairs$term_key)
            termPairs <- pairs[isTerm, , drop = FALSE]
            pairs <- pairs[!isTerm, , drop = FALSE]
            for (tk in unique(termPairs$term_key)) {
                p <- termPairs[termPairs$term_key == tk, ]
                thrs <- unique(p$threshold_label[order(p$threshold)])
                thr <- private$.andList(thrs)
                sentences <- c(sentences,
                    if (length(thrs) > 1) jmvcore::format(.("{} predicts the outcome perfectly at thresholds {} once it varies across thresholds: at each, it alone separates the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the model cannot be estimated."), p$term_label[1], thr)
                    else jmvcore::format(.("{} predicts the outcome perfectly at threshold {} once it varies across thresholds: at each, it alone separates the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the model cannot be estimated."), p$term_label[1], thr))
            }
            for (key in unique(pairs$key)) {
                p <- pairs[pairs$key == key, ]
                thr <- private$.andList(p$threshold_label)
                several <- nrow(p) > 1
                v <- p$variable[1]
                sentences <- c(sentences,
                    if (is.na(p$level[1])) {
                        if (several) jmvcore::format(.("{} predicts the outcome perfectly at thresholds {} once it varies across thresholds: at each, it alone separates the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the model cannot be estimated."), v, thr)
                        else jmvcore::format(.("{} predicts the outcome perfectly at threshold {} once it varies across thresholds: at each, it alone separates the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the model cannot be estimated."), v, thr)
                    } else {
                        if (several) jmvcore::format(.("{} (level {}) predicts the outcome perfectly at thresholds {} once {} varies across thresholds: at each, all of its rows lie on one side of the threshold. Its coefficient there would be infinite or undefined, so the model cannot be estimated."), v, p$level[1], thr, v)
                        else jmvcore::format(.("{} (level {}) predicts the outcome perfectly at threshold {} once {} varies across thresholds: at each, all of its rows lie on one side of the threshold. Its coefficient there would be infinite or undefined, so the model cannot be estimated."), v, p$level[1], thr, v)
                    })
            }
            variables <- unique(pairs$variable)
            last <- if (length(variables) == 0)
                character(0)
            else if (length(variables) == 1)
                jmvcore::format(.("Remove {} from Vary across thresholds."), variables)
            else
                .("Remove them from Vary across thresholds.")
            if (nrow(termPairs) > 0)
                last <- c(last, jmvcore::format(.("Remove {} from Vary across thresholds (terms)."),
                                                private$.andList(unique(termPairs$term_label))))
            paste(c(sentences, last), collapse = " ")
        },

        # A predictor named in a message: a covariate by its name, a factor
        # level as "f (level l)"
        .predictorName = function(variable, level) {
            ifelse(is.na(level), variable, vapply(seq_along(variable), function(i)
                jmvcore::format(.("{} (level {})"), variable[i], level[i]), character(1)))
        },

        # "a", "a and b", "a, b and c"
        .andList = function(x) {
            n <- length(x)
            if (n <= 1)
                return(paste(x, collapse = ""))
            jmvcore::format(.("{} and {}"), paste(x[-n], collapse = ", "), x[n])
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
            source <- layer_sourcify_variables(option, c("dep", "covs", "factors", "vary", "cluster", "weights", "cmeFocal", "cmeModerator", "mpVar"))
            if (!is.null(source))
                return(source)
            source <- tl_sourcify(self, option)
            if (!is.null(source))
                return(source)
            super$.sourcifyOption(option)
        },

        .model = function() {
            names <- function(x) if (is.null(x)) character(0) else unlist(x)
            ordreg_layer_model(names(self$options$covs), names(self$options$factors), names(self$options$vary))
        })
)
