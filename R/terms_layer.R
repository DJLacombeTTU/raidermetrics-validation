# terms_layer.R
#
# The jamovi layer of 1.1.0's terms, shared by the eleven analyses
# (INTERACTIONS_SPEC.md, Sections 6 and 7; phase X6): the new options read
# into the *_fit() arguments, the rows .init() builds from the engine, the
# new tables filled from the fit (conditional effects and their differences,
# turning points, the tests of each term and each variable, and in Linear and
# Panel Regression the percentage effects, elasticities and units check), the
# footnotes those tables carry, and the text of the 1.1.0 Notices. Every
# user-facing string is wrapped in .(), which looks up `self` in its caller,
# so each function takes the analysis as `self` (as R/layer_common.R does).
# The wordings are Section 7's drafts; those marked there for Stop 2 are
# settled by the owner at Stop 2 (X7). The estimators return codes and data
# (hard rule 6).

# ------------------------------------------------------------------ options

tl_get <- function(self, name) if (self$options$has(name)) self$options$get(name) else NULL

# The model's terms as the engine takes them: NULL (the main effects of the
# covariates and factors), or a list of character vectors
tl_model_terms <- function(self) {
    mt <- tl_get(self, "modelTerms")
    if (is.null(mt) || length(mt) == 0)
        return(NULL)
    lapply(mt, function(t) as.character(unlist(t)))
}

# The inflation equation's terms (Poisson and Negative Binomial Regression,
# from 1.3.0; EXTENSIONS_SPEC.md, Section 4.1): NULL (the main effects of the
# inflation boxes), or a list of character vectors
tl_infl_model_terms <- function(self) {
    mt <- tl_get(self, "inflModelTerms")
    if (is.null(mt) || length(mt) == 0)
        return(NULL)
    lapply(mt, function(t) as.character(unlist(t)))
}

# The terms that vary across thresholds (Ordered Regression, from 1.3.0;
# Section 5.1): NULL (none), or a list of character vectors
tl_vary_terms <- function(self) {
    vt <- tl_get(self, "varyTerms")
    if (is.null(vt) || length(vt) == 0)
        return(NULL)
    lapply(vt, function(t) as.character(unlist(t)))
}

# The transformations: a named list (covariate -> "log" or "ihs"), or NULL. A
# row whose transformation is NULL (a row the panel has just added) or none
# is left out; any other value is rejected (Section 6.1, OD-16 (c))
tl_transforms <- function(self) {
    tr <- tl_get(self, "transforms")
    if (is.null(tr) || length(tr) == 0)
        return(NULL)
    out <- list()
    for (row in tr) {
        v <- unlist(row$var)
        fn <- unlist(row$fn)
        if (is.null(v) || length(v) != 1 || is.null(fn) || identical(fn, "none"))
            next
        if (!is.character(fn) || length(fn) != 1 || !(fn %in% c("log", "ihs")))
            rm_reject("bad_argument", argument = "transforms")
        out[[v]] <- fn
    }
    if (length(out) == 0) NULL else out
}

# The conditional-effects specification: NULL when the checkbox is off;
# otherwise list(focal, moderator, values), the values parsed from the text
# box (numbers separated by commas or spaces; empty means the defaults). An
# entry that is not a finite number is rejected, naming the first such entry
# (cme_value_unreadable; the owner, X6 decision 2 (a), 2026-11-17)
tl_cme <- function(self) {
    if (!isTRUE(tl_get(self, "cme")))
        return(NULL)
    txt <- tl_get(self, "cmeValues")
    values <- numeric(0)
    # a factor moderator: the box's text is passed on unparsed, and the
    # estimator ignores it with a Notice (D3f-S1-04)
    mod <- tl_get(self, "cmeModerator")
    if (!is.null(txt) && nzchar(trimws(txt)) && !is.null(mod) && mod %in% unlist(tl_get(self, "factors")))
        return(list(focal = tl_get(self, "cmeFocal"), moderator = mod, values = trimws(txt)))
    if (!is.null(txt) && nzchar(trimws(txt))) {
        tok <- strsplit(trimws(txt), "[,;[:space:]]+")[[1]]
        tok <- tok[nzchar(tok)]
        values <- suppressWarnings(as.numeric(tok))
        bad <- is.na(values) | !is.finite(values)
        if (any(bad))
            rm_reject("cme_value_unreadable", entry = tok[which(bad)[1]])
    }
    list(focal = tl_get(self, "cmeFocal"), moderator = tl_get(self, "cmeModerator"), values = values)
}

# The arguments of 1.1.0 that every *_fit() takes
tl_fit_args <- function(self) {
    list(modelTerms = tl_model_terms(self), transforms = tl_transforms(self), cme = tl_cme(self),
         cmeDiff = isTRUE(tl_get(self, "cme")) && isTRUE(tl_get(self, "cmeDiff")),
         turningPoints = isTRUE(tl_get(self, "turningPoints")), termTests = isTRUE(tl_get(self, "termTests")),
         varTests = isTRUE(tl_get(self, "varTests")))
}

# A *_fit() call with 1.1.0's arguments added to the analysis's own
tl_with_terms <- function(self, fn, ...) do.call(fn, c(list(...), tl_fit_args(self)))

# Whether the options declare terms or transformations (the footnotes added
# only then, Section 6.3)
tl_declares_terms <- function(self) {
    mt <- tryCatch(tl_model_terms(self), error = function(e) NULL)
    tr <- tryCatch(tl_transforms(self), error = function(e) NULL)
    any(lengths(mt) == 2) || length(tr) > 0
}

# Syntax mode (standing rule 10): the model's terms are left out when they
# are the main effects of the covariates and factors (the default), and the
# transformations when every row is none, so a main-effects model's syntax is
# 1.0.0's; NULL for any other option (jmvcore writes it)
tl_sourcify <- function(self, option) {
    if (option$name == "modelTerms") {
        mt <- tl_model_terms(self)
        vars <- c(unlist(self$options$covs), unlist(self$options$factors))
        if (is.null(mt) || (all(lengths(mt) == 1) && setequal(unlist(mt), vars) && length(mt) == length(vars)))
            return("")
        return(NULL)
    }
    if (option$name == "transforms") {
        tr <- tryCatch(tl_transforms(self), raidermetrics_reject = function(e) "bad")
        if (is.null(tr))
            return("")
        return(NULL)
    }
    # 1.3.0 (standing rule 10): the inflation equation's terms are left out
    # when they are the main effects of the inflation boxes (the default),
    # and the varying terms when there are none, so that a model without
    # either has 1.2.1's syntax
    if (option$name == "inflModelTerms") {
        mt <- tl_infl_model_terms(self)
        vars <- c(unlist(self$options$inflCovs), unlist(self$options$inflFactors))
        if (is.null(mt) || (all(lengths(mt) == 1) && setequal(unlist(mt), vars) && length(mt) == length(vars)))
            return("")
        return(NULL)
    }
    if (option$name == "varyTerms") {
        if (is.null(tl_vary_terms(self)))
            return("")
        return(NULL)
    }
    # 1.4.0 (IMPROVEMENTS_SPEC.md, Section 3.2, D-1): the Actions are left out
    # when FALSE, so a call that has not just opened data keeps 1.3.0's syntax
    if (option$name %in% c("mpOpen", "epOpen") && !isTRUE(option$value))
        return("")
    NULL
}

# ------------------------------------------------------------- .init() rows

# The coefficient rows from the engine (keys, labels; the intercept first),
# built from names and levels alone, so .init() can use them on zero rows.
# When the options cannot be read into terms (a rejection .run() reports),
# the main effects' rows, as 1.0.0. `transforms`: the equation's own
# transformations (from 1.3.0 the count analyses pass the count equation's;
# Y4), evaluated inside the guard
tl_coef_rows <- function(self, covs, factors, transforms = tl_transforms(self)) {
    levels <- ols_factor_levels(self$data, factors)
    r <- tryCatch(terms_rows(covs, factors, levels, tl_model_terms(self), transforms),
                  raidermetrics_reject = function(e) NULL)
    if (is.null(r)) ols_terms(covs, factors, levels) else r$rows
}

# The rows of the AME and MEM tables (Section 3.2): with terms or
# transformations, one per covariate of the model and one per level after a
# factor's first; otherwise 1.0.0's (the coefficient rows without the
# intercept)
tl_effect_rows <- function(self, covs, factors, transforms = tl_transforms(self)) {
    levels <- ols_factor_levels(self$data, factors)
    r <- tryCatch(terms_rows(covs, factors, levels, tl_model_terms(self), transforms),
                  raidermetrics_reject = function(e) NULL)
    if (is.null(r)) {
        rows <- ols_terms(covs, factors, levels)
        return(rows[rows$type != "intercept", ])
    }
    rows <- r$rows
    rows$omit_reason <- NA_character_
    mv <- te_model_vars(r$record, covs, factors)
    ref <- lapply(levels, function(l) l[1])
    out <- te_effect_rows(rows, r$record, mv$covs, mv$factors, levels, levels, ref)
    out[c("key", "label", "type", "variable", "level")]
}

# The rows of a Predictive Margins table in Linear and Panel Regression: every
# level of each factor of the model (key term_key_fac(), label "f: level")
tl_pm_rows <- function(self, covs, factors) {
    levels <- ols_factor_levels(self$data, factors)
    r <- tryCatch(terms_rows(covs, factors, levels, tl_model_terms(self), tl_transforms(self)),
                  raidermetrics_reject = function(e) NULL)
    fs <- if (is.null(r)) factors else te_model_vars(r$record, covs, factors)$factors
    keys <- character(0)
    labels <- character(0)
    for (f in fs) {
        for (l in levels[[f]]) {
            keys <- c(keys, term_key_fac(f, l))
            labels <- c(labels, paste0(f, ": ", l))
        }
    }
    data.frame(key = keys, label = labels, stringsAsFactors = FALSE)
}

# The factors of the model (those in a term), for the predictive margins'
# rows; all of them when the options cannot be read into terms
tl_model_factors <- function(self, covs, factors, transforms = tl_transforms(self)) {
    levels <- ols_factor_levels(self$data, factors)
    r <- tryCatch(terms_rows(covs, factors, levels, tl_model_terms(self), transforms),
                  raidermetrics_reject = function(e) NULL)
    if (is.null(r)) factors else te_model_vars(r$record, covs, factors)$factors
}

# The ratio tables' footnote for a product or square (ratio_product, Section
# 6.3), when the estimator gives the note
tl_ratio_note <- function(self, table, fit) {
    if (any(vapply(fit$notes, function(n) n$code == "ratio_product", TRUE)))
        table$setNote("ratioProduct",
            .("For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own."),
            init = FALSE)
}

# Add the rows of `rows` (key, label) to a table, the term column `col`
tl_add_rows <- function(table, rows, col = "term") {
    for (i in seq_len(nrow(rows))) {
        values <- list()
        values[[col]] <- rows$label[i]
        table$addRow(rowKey = rows$key[i], values = values)
    }
}

# Set a row, adding it first when .init() did not
tl_set_row <- function(table, key, values) {
    if (key %in% table$rowKeys) table$setRow(rowKey = key, values = values) else table$addRow(rowKey = key, values = values)
}

# --------------------------------------------------------------- reasons

# A footnote for a row omitted for one of 1.1.0's reasons, or NULL
# A covariate as its column enters a product: ln(x) or asinh(x) under a
# transformation (the cell_empty texts, D3f-S1-06)
tl_cov_label <- function(self, v) {
    tr <- tryCatch(tl_transforms(self)[[v]], error = function(e) NULL)
    if (identical(tr, "log")) paste0("ln(", v, ")") else if (identical(tr, "ihs")) paste0("asinh(", v, ")") else v
}

tl_omit_text <- function(self, reason) {
    switch(reason,
        effect_not_identified = .("Not identified: computing it would set rows into a combination of levels with no observations, or would move a variable that does not vary within units. Left blank."),
        cell_empty = .("Omitted: this term is 0 in every row used."),
        NULL)
}

# --------------------------------------------------------- effect tables

# Fill a table of effects or margins (AME, MEM, predictive margins in Linear
# and Panel Regression) from the estimator's table; `stat` the estimator's
# column of the statistic; `omitText(reason)` the analysis's footnote for an
# omitted row
tl_fill_effects <- function(self, table, tab, stat, omitText) {
    if (is.null(tab))
        return(invisible())
    for (i in seq_len(nrow(tab))) {
        key <- tab$key[i]
        if (tab$omitted[i]) {
            tl_set_row(table, key, list(term = tab$label[i], est = .("omitted"), se = NA, stat = NA, p = NA, lower = NA, upper = NA))
            text <- tl_omit_text(self, tab$omit_reason[i])
            table$addFootnote(rowKey = key, col = "est", if (is.null(text)) omitText(tab$omit_reason[i]) else text)
        } else {
            tl_set_row(table, key, list(term = tab$label[i], est = tab$estimate[i], se = blank_cell(tab$se[i]),
                                        stat = blank_cell(tab[[stat]][i]), p = blank_cell(tab$p[i]),
                                        lower = blank_cell(tab$lower[i]), upper = blank_cell(tab$upper[i])))
            layer_se_zero_note(self, table, key, tab$estimate[i], tab$se[i], tab[[stat]][i])
        }
    }
}

# The footnotes 1.1.0 adds to the AME and MEM tables when the model has terms
# or transformations (Section 6.3: termsAme, termsMem)
tl_effect_notes <- function(self, ame, mem) {
    if (!tl_declares_terms(self))
        return(invisible())
    log_ihs <- !is.null(tryCatch(tl_transforms(self), error = function(e) NULL))
    for (t in if (is.list(ame)) ame else list(ame)) {
        t$setNote("termsAme", if (log_ihs)
            .("A covariate's effect includes every term containing it, per unit of x for a log or IHS covariate.")
        else
            .("A covariate's effect includes every term containing it."), init = FALSE)
    }
    for (t in if (is.list(mem)) mem else list(mem)) {
        t$setNote("termsMem", .("Products are evaluated at the product of the means, and a log or IHS covariate at the log or IHS of its mean."),
                  init = FALSE)
    }
}

# ---------------------------------------------------- conditional effects

# A number for a label: four significant digits
tl_num <- function(x) format(signif(x, 4), trim = TRUE, scientific = FALSE, drop0trailing = TRUE)

# The moderator's value as text: "z = 1.25", or a factor's "f2: Low"
tl_at_text <- function(moderator, value, level) {
    if (!is.na(level)) paste0(moderator, ": ", level) else paste0(moderator, " = ", tl_num(value))
}

# The focal variable's label in a row: a covariate's name, a factor level's
# "f: level"
tl_focal_text <- function(key, focal) {
    if (startsWith(key, "fac:")) {
        lev <- sub(paste0("^fac:", nchar(focal), ":", focal, ":"), "", key, fixed = FALSE)
        return(paste0(focal, ": ", lev))
    }
    focal
}

# Fill the Conditional Marginal Effects table and the Differences Between
# Conditional Effects (Sections 3.6, 3.7; 6.3). eqLabel(eq) gives the text of
# a scale or outcome (NULL: the analysis has one); scaleWord the prediction
# the differences are about ("the predicted probability"; NULL for a linear
# model)
tl_fill_cme <- function(self, fit, table, diffTable, eqLabel = NULL, scaleWord = NULL) {
    cme <- fit[["cme"]]
    if (is.null(cme) || nrow(cme) == 0) {
        table$setVisible(FALSE)
        diffTable$setVisible(FALSE)
        return(invisible())
    }
    eq_col <- function(eq) if (is.null(eqLabel)) "" else eqLabel(eq)
    for (i in seq_len(nrow(cme))) {
        r <- cme[i, ]
        key <- paste(r$spec, r$id, r$eq, sep = "|")
        values <- list(term = tl_focal_text(r$key, r$focal), moderator = tl_at_text(r$moderator, r$at_value, r$at_level),
                       eq = eq_col(r$eq))
        if (r$omitted) {
            table$addRow(rowKey = key, values = c(values, list(est = NA, se = NA, stat = NA, p = NA, lower = NA, upper = NA)))
            table$addFootnote(rowKey = key, col = "est", tl_omit_text(self, "effect_not_identified"))
        } else {
            table$addRow(rowKey = key, values = c(values, list(est = r$estimate, se = blank_cell(r$se), stat = blank_cell(r$stat),
                                                               p = blank_cell(r$p), lower = blank_cell(r$lower), upper = blank_cell(r$upper))))
            layer_se_zero_note(self, table, key, r$estimate, r$se, r$stat)
        }
    }
    f <- cme$focal[1]
    u <- cme$moderator[1]
    txt <- tl_get(self, "cmeValues")
    user <- !is.null(txt) && nzchar(trimws(txt))
    dropped <- any(vapply(fit$notes, function(n) n$code == "moderator_value_dropped" && identical(n$data$variable, u), TRUE))
    which <- if (!all(is.na(cme$at_level))) .("Each level.")
        else if (user) .("The values entered.")
        else if (length(unique(cme$at)) == 2 && !dropped) .("Its two values.")
        else jmvcore::format(.("Default values: the mean of {} and one standard deviation either side."), u)
    table$setNote("cme", paste(jmvcore::format(.("The effect of {} at each value of {}, averaged over the sample with {} set to that value."), f, u, u),
                               which, .("Delta-method standard errors.")), init = FALSE)
    d <- fit[["cme_diff"]]
    if (is.null(d) || nrow(d) == 0) {
        diffTable$setVisible(FALSE)
        return(invisible())
    }
    for (i in seq_len(nrow(d))) {
        r <- d[i, ]
        key <- paste(r$spec, r$id, r$eq, sep = "|")
        contrast <- paste0("(", tl_at_text(r$moderator, r$at_value, r$at_level), ") \u2212 (",
                           tl_at_text(r$moderator, r$vs_value, r$vs_level), ")")
        values <- list(term = tl_focal_text(r$key, r$focal), contrast = contrast, eq = eq_col(r$eq))
        if (r$omitted) {
            diffTable$addRow(rowKey = key, values = c(values, list(est = NA, se = NA, stat = NA, p = NA, lower = NA, upper = NA)))
            diffTable$addFootnote(rowKey = key, col = "est", tl_omit_text(self, "effect_not_identified"))
        } else {
            diffTable$addRow(rowKey = key, values = c(values, list(est = r$estimate, se = blank_cell(r$se), stat = blank_cell(r$stat),
                                                                   p = blank_cell(r$p), lower = blank_cell(r$lower), upper = blank_cell(r$upper))))
            layer_se_zero_note(self, diffTable, key, r$estimate, r$se, r$stat)
            # no product of the two: the effect does not change with the
            # moderator, and the difference is exactly 0 (D3f-S1-32)
            if (is.finite(r$se) && r$se == 0 && is.finite(r$estimate) && r$estimate == 0)
                diffTable$addFootnote(rowKey = key, col = "stat", jmvcore::format(
                    .("The effect of {} does not depend on {} in this model, which has no product of the two, so the difference is exactly 0 and is not tested."),
                    f, u))
        }
    }
    note <- .("Each row is the difference between two conditional effects, with a delta-method standard error.")
    if (!is.null(scaleWord))
        note <- paste(note, jmvcore::format(.("In a nonlinear model this difference, not the coefficient of the product, tests whether {} changes the effect of {} on {}."),
                                            u, f, scaleWord))
    diffTable$setNote("diff", note, init = FALSE)
}

# ----------------------------------------------------------- turning points

tl_transform_word <- function(self, tr) if (identical(tr, "log")) .("log") else .("inverse hyperbolic sine")
tl_transform_fn <- function(tr) if (identical(tr, "log")) "ln" else "asinh"

# Fill the Turning Points table (Section 3.8): one row per squared covariate,
# its kind, the turning point on the term's scale with its interval, and in
# units of x for a log or IHS covariate; the per-row footnotes
# turning_point_units_blank and turning_point_outside
tl_fill_tp <- function(self, fit, table) {
    tp <- fit[["turning_points"]]
    if (is.null(tp) || nrow(tp) == 0) {
        table$setVisible(FALSE)
        return(invisible())
    }
    for (i in seq_len(nrow(tp))) {
        r <- tp[i, ]
        key <- r$variable
        table$addRow(rowKey = key, values = list(
            term = r$label, kind = if (r$kind == "maximum") .("Maximum") else .("Minimum"),
            est = r$estimate, se = blank_cell(r$se), stat = blank_cell(r$stat), p = blank_cell(r$p),
            lower = blank_cell(r$lower), upper = blank_cell(r$upper), tpX = blank_cell(r$tpx)))
        if (r$transform != "none" && is.na(r$tpx)) {
            table$addFootnote(rowKey = key, col = "tpX", jmvcore::format(
                .("The turning point of {} in units of {} is too large to compute ({}({}) = {}); it is shown on the {} scale only."),
                r$variable, r$variable, tl_transform_fn(r$transform), r$variable, tl_num(r$estimate), tl_transform_word(self, r$transform)))
        }
        if (isTRUE(r$outside)) {
            x <- r$variable
            note <-Filter(function(n) n$code == "turning_point_outside" && identical(n$data$variable, x), fit$notes)
            if (length(note)) {
                d <- note[[1]]$data
                scale <- if (d$transform == "none") x else paste0(tl_transform_fn(d$transform), "(", x, ")")
                table$addFootnote(rowKey = key, col = "est", jmvcore::format(
                    .("The turning point of {} ({}) lies outside the observed range of {}, {} to {}. It extrapolates beyond the data."),
                    x, tl_num(d$tau), scale, tl_num(d$min), tl_num(d$max)))
            }
        }
    }
    table$setNote("tp", .("\u2212b\u2081 / (2 b\u2082), with a delta-method standard error. The interval is unreliable when the coefficient of the squared term is close to zero."),
                  init = FALSE)
}

# ------------------------------------------------------------------- tests

# The standard errors in words, for the tests' footnote
tl_se_words <- function(self) {
    se <- tl_get(self, "seType")
    switch(if (is.null(se)) "" else se,
        oim = .("model-based standard errors"), model = .("model-based standard errors"),
        classical = .("classical standard errors"), hc1 = .("robust (HC1) standard errors"), hc3 = .("robust (HC3) standard errors"),
        robust = .("robust standard errors"), cluster = .("cluster-robust standard errors"),
        .("the selected standard errors"))
}

# Fill the Tests of Model Terms or of Each Variable (Section 3.9; 6.3) from
# the estimator's table (key, label, stat, df, df2, p, type, omit_reason);
# `which` "terms" or "variables"
tl_fill_tests <- function(self, fit, table, which = c("terms", "variables")) {
    which <- match.arg(which)
    tab <- if (which == "terms") fit[["term_tests"]] else fit[["var_tests"]]
    if (is.null(tab) || nrow(tab) == 0) {
        table$setVisible(FALSE)
        return(invisible())
    }
    # The Equation column (W18; D-2): Tests of Model Terms of a zero-inflated
    # model with inflation rows (EXTENSIONS_SPEC.md, Section 4.3), as the
    # coefficient table's
    eqShown <- which == "terms" && !is.null(tab$equation) && any(tab$equation == "inflate")
    for (i in seq_len(nrow(tab))) {
        r <- tab[i, ]
        values <- list(term = r$label, stat = blank_cell(r$stat), df = r$df, df2 = blank_cell(r$df2), p = blank_cell(r$p))
        if (eqShown)
            values$eq <- if (r$equation == "inflate") .("Inflation") else .("Count")
        table$addRow(rowKey = r$key, values = values)
        if (!is.na(r$omit_reason)) {
            text <- switch(r$omit_reason,
                unavailable = if (which == "terms")
                        jmvcore::format(.("The likelihood-ratio test of {} is not available: the model without it could not be estimated."), r$label)
                    else
                        jmvcore::format(.("The likelihood-ratio test is not available: the model without {} could not be estimated."), r$label),
                rank = .("Not available: the variance of the tested coefficients is not of full rank."),
                exact_fit = .("Not available: the model fits exactly, so the test is not defined."),
                dep_constant = .("Not available: the dependent variable is constant."),
                .("Not available."))
            table$addFootnote(rowKey = r$key, col = "stat", text)
        }
    }
    type <- tab$type[1]
    table$getColumn("stat")$setTitle(switch(type, F = "F", "\u03C7\u00B2"))
    test_note <- switch(type,
        LR = .("Likelihood-ratio tests."),
        jmvcore::format(.("Wald tests with {}."), tl_se_words(self)))
    if (which == "variables")
        test_note <- paste(.("Each row tests a variable's main effect and every term containing it, jointly."), test_note)
    table$setNote("type", test_note, init = FALSE)
    if (which == "variables" && any(vapply(fit$notes, function(n) n$code == "var_tests_both_equations", TRUE)))
        table$setNote("both", .("Each row tests the variable's coefficients in both the count and the inflation equations, jointly."), init = FALSE)
    if (eqShown)
        table$getColumn("eq")$setVisible(TRUE)
    # W19 (E2): the rows of variables in the inflation equation only
    only <- Filter(function(n) n$code == "var_tests_inflation_only", fit$notes)
    if (which == "variables" && length(only) > 0) {
        v <- unlist(only[[1]]$data$variables)
        table$setNote("inflationOnly",
            if (length(v) == 1)
                jmvcore::format(.("{} is in the inflation equation only; its row tests its inflation coefficients."), v)
            else
                jmvcore::format(.("{} are in the inflation equation only; their rows test their inflation coefficients."), tl_and_list(self, v)),
            init = FALSE)
    }
}

# "a", "a and b", "a, b and c"
tl_and_list <- function(self, x) {
    n <- length(x)
    if (n <= 1)
        return(paste(x, collapse = ""))
    jmvcore::format(.("{} and {}"), paste(x[-n], collapse = ", "), x[n])
}

# -------------------------------------------- the outcome (linear, panel)

tl_kind_label <- function(self, kind) {
    switch(kind,
        approx_pct = .("Approximate % per unit"),
        exact_pct = .("Exact %"),
        elasticity = .("Elasticity"),
        pct_level = .("% change from the mean"),
        kind)
}

# The Percentage Effects table (a log outcome, Section 3.10)
tl_fill_pct <- function(self, fit, table, dep) {
    pe <- fit[["percent_effects"]]
    if (is.null(pe)) {
        table$setVisible(FALSE)
        return(invisible())
    }
    for (i in seq_len(nrow(pe))) {
        r <- pe[i, ]
        values <- list(term = r$label, kind = tl_kind_label(self, r$kind))
        if (r$omitted) {
            table$addRow(rowKey = r$key, values = c(values, list(est = NA, se = NA, stat = NA, p = NA, lower = NA, upper = NA)))
            table$addFootnote(rowKey = r$key, col = "est", tl_omit_text(self, "effect_not_identified"))
        } else {
            table$addRow(rowKey = r$key, values = c(values, list(est = r$estimate, se = blank_cell(r$se), stat = blank_cell(r$stat),
                                                                 p = blank_cell(r$p), lower = blank_cell(r$lower), upper = blank_cell(r$upper))))
        }
    }
    table$setNote("pct", jmvcore::format(
        .("For a covariate, 100 \u00D7 the coefficient: the approximate percentage change in {} per unit. For a factor level, the exact percentage change, 100 \u00D7 (e^b \u2212 1). For ln(x), the coefficient is the elasticity of {} with respect to x."),
        dep, dep), init = FALSE)
}

# The Elasticities and Units Check tables (an IHS outcome, Section 3.11)
tl_fill_elas <- function(self, fit, table, unitsTable, dep) {
    el <- fit[["elasticities"]]
    if (is.null(el)) {
        table$setVisible(FALSE)
        unitsTable$setVisible(FALSE)
        return(invisible())
    }
    for (i in seq_len(nrow(el))) {
        r <- el[i, ]
        values <- list(term = r$label, kind = tl_kind_label(self, r$kind))
        if (r$omitted) {
            table$addRow(rowKey = r$key, values = c(values, list(est = NA, se = NA, stat = NA, p = NA, lower = NA, upper = NA)))
            table$addFootnote(rowKey = r$key, col = "est", tl_omit_text(self, "effect_not_identified"))
        } else {
            table$addRow(rowKey = r$key, values = c(values, list(est = r$estimate, se = blank_cell(r$se), stat = blank_cell(r$stat),
                                                                 p = blank_cell(r$p), lower = blank_cell(r$lower), upper = blank_cell(r$upper))))
        }
    }
    table$setNote("elas", jmvcore::format(
        .("Elasticities of {} for the inverse hyperbolic sine model (Bellemare and Wichman), at the means of {} and x. For a factor level, the percentage change from the mean of {}, taken as the value at the reference level."),
        dep, dep, dep), init = FALSE)
    uc <- fit[["units_check"]]
    if (is.null(uc)) {
        if (any(vapply(fit$notes, function(n) n$code == "units_check_unavailable", TRUE))) {
            unitsTable$setNote("unavailable", jmvcore::format(.("The units check is not available: the model with {} in hundreds could not be estimated."), dep),
                               init = FALSE)
        } else {
            unitsTable$setVisible(FALSE)
        }
        return(invisible())
    }
    for (i in seq_len(nrow(uc))) {
        r <- uc[i, ]
        unitsTable$addRow(rowKey = r$key, values = list(term = r$label, e1 = blank_cell(r$e1), e100 = blank_cell(r$e100),
                                                        change = blank_cell(r$change)))
        if (identical(r$change_type, "absolute"))
            unitsTable$addFootnote(rowKey = r$key, col = "change", .("The elasticity is close to 0, so the change is the difference itself, not a percentage."))
    }
    unitsTable$setNote("units", jmvcore::format(
        .("The model refitted with {} divided by 100. Inverse hyperbolic sine results depend on the units of the outcome; a large change means the elasticities say more about the units than about the data."),
        dep), init = FALSE)
}

# --------------------------------------------------------------- Notices

# The codes whose message is a table footnote, written by the fill functions
# above (or by the ratio tables): not Notices
tl_footnote_codes <- c("turning_point_units_blank", "turning_point_outside", "term_test_unavailable",
                       "var_tests_both_equations", "units_check_unavailable", "ratio_product",
                       "var_tests_inflation_only")

# The Notice (type, text) of a 1.1.0 note code, "footnote" for a code a table
# footnote carries, or NULL for a code this function does not handle.
# `fit` gives the context (the analysis's notes, the estimator)
tl_notice <- function(self, code, d, fit = NULL, dep = NULL) {
    if (code %in% tl_footnote_codes)
        return("footnote")
    if (code == "wald_rank" && !is.null(d$test) && d$test %in% c("terms", "variables"))
        return("footnote")
    switch(code,
        infinite_as_missing = list(jmvcore::NoticeType$INFO,
            if (d$n == 1) jmvcore::format(.("1 row has an infinite value in '{}' (for example ln(0) is \u2212\u221E). It is treated as missing."), d$variable)
            else jmvcore::format(.("{} rows have an infinite value in '{}' (for example ln(0) is \u2212\u221E). They are treated as missing."), d$n, d$variable)),
        hierarchy = list(jmvcore::NoticeType$WARNING,
            if (identical(d$equation, "inflate"))
                jmvcore::format(
                    .("{} is in the inflation equation without the main effect of {} there. This is usually a mistake: the term's coefficient then also carries {}'s own effect on the excess zeros. Add {} to the inflation model unless you mean to leave it out."),
                    d$label, d$variable, d$variable, d$variable)
            else
                jmvcore::format(
                    .("{} is in the model without the main effect of {}. This is usually a mistake: the term's coefficient then also carries {}'s own effect. Add {} unless you mean to leave it out."),
                    d$label, d$variable, d$variable, d$variable)),
        cell_empty = list(jmvcore::NoticeType$WARNING,
            if (identical(d$equation, "inflate") && length(d$factors) == 2)
                jmvcore::format(.("Inflation equation: no rows used have {} = {} and {} = {}, so {} cannot be estimated. Omitted."),
                                d$factors[1], d$levels[1], d$factors[2], d$levels[2], d$label)
            else if (identical(d$equation, "inflate"))
                jmvcore::format(.("Inflation equation: {} is 0 in every row used with {} = {}, so {} cannot be estimated. Omitted."),
                                tl_cov_label(self, d$covariate[1]), d$factors[1], d$levels[1], d$label)
            else if (length(d$factors) == 2)
                jmvcore::format(.("No rows used have {} = {} and {} = {}, so {} cannot be estimated. Omitted."),
                                d$factors[1], d$levels[1], d$factors[2], d$levels[2], d$label)
            else
                jmvcore::format(.("{} is 0 in every row used with {} = {}, so {} cannot be estimated. Omitted."),
                                tl_cov_label(self, d$covariate[1]), d$factors[1], d$levels[1], d$label)),
        term_variable_missing = list(jmvcore::NoticeType$INFO,
            if (identical(d$equation, "inflate"))
                jmvcore::format(.("{} was left out of the inflation equation: {} is not among the inflation covariates or factors."),
                                paste(d$variables, collapse = " \u00D7 "), paste(d$missing, collapse = ", "))
            else
                jmvcore::format(.("{} was left out: {} is not among the covariates or factors."), paste(d$variables, collapse = " \u00D7 "),
                                paste(d$missing, collapse = ", "))),
        moderator_value_dropped = list(jmvcore::NoticeType$INFO,
            if (isTRUE(d$user))
                jmvcore::format(.("The value {} of {} is not above 0, so ln({}) is not defined there. It is left out."),
                                paste(vapply(d$values, tl_num, ""), collapse = ", "), d$variable, d$variable)
            else
                jmvcore::format(.("The default value {} of {} (its mean minus one standard deviation) is not above 0, so ln({}) is not defined there. It is left out."),
                                paste(vapply(d$values, tl_num, ""), collapse = ", "), d$variable, d$variable)),
        moderator_extrapolates = list(jmvcore::NoticeType$INFO,
            if (length(d$values) == 1)
                jmvcore::format(.("The value {} lies outside the observed range of {} ({} to {}). Effects there extrapolate beyond the data."),
                                tl_num(d$values), d$variable, tl_num(d$min), tl_num(d$max))
            else
                jmvcore::format(.("The values {} lie outside the observed range of {} ({} to {}). Effects there extrapolate beyond the data."),
                                paste(vapply(d$values, tl_num, ""), collapse = ", "), d$variable, tl_num(d$min), tl_num(d$max))),
        turning_point_not_monotone = list(jmvcore::NoticeType$INFO,
            if (identical(d$analysis, "ordered"))
                .("Turning points are not shown in Ordered Regression: every category's probability is level where the linear predictor turns, but a middle category's probability can turn at other values too, and the value is a maximum for some categories and a minimum for others.")
            else
                .("Turning points are not shown in Multinomial Regression: the category probabilities do not rise or fall steadily with the linear predictor, so a turning point of the predictor is not a turning point of any probability.")),
        turning_point_none = list(jmvcore::NoticeType$INFO, .("Turning points need a covariate together with its square in the model.")),
        # W20 (D-13): a square in the inflation equation has no turning point
        turning_point_inflation = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("Turning points are shown for squares in the count equation only; the square of {} in the inflation equation has none."),
            d$variable)),
        # W1 (decision 7): a varying term whose component does not vary
        vary_component_parallel = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("{} varies across thresholds but {} does not. The effect of {} then differs across thresholds only through {}. Add {} to Vary across thresholds if its own effect should vary."),
            d$label, d$variable, d$variable, d$label, d$variable)),
        turning_point_depends = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("The turning point of {} depends on {}, because {} also enters {}; it is not shown."),
            d$variable, paste(d$others, collapse = ", "), d$variable, paste(d$terms, collapse = ", "))),
        panel_no_levels = list(jmvcore::NoticeType$INFO,
            .("Taking first differences removes the levels: the intercept of the differenced model is the average change per time step, a trend, so there is no predicted level and Predictive Margins are not shown. Average marginal effects, marginal effects at the means, conditional effects and turning points do not depend on the level and are shown.")),
        effect_not_identified = list(jmvcore::NoticeType$WARNING, tl_not_identified_text(self, d, fit)),
        moderator_values_ignored = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("{} is a factor, so its conditional effects are shown at each of its levels; the values in Moderator values are not used."),
            d$variable)),
        cme_unused = list(jmvcore::NoticeType$INFO,
            .("Conditional marginal effects need a focal variable and a moderator from the model, different from each other.")),
        log_outcome_mean = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("Effects on the mean of {} in its own units are not estimated from a model of ln({}). Poisson Regression with robust standard errors estimates them directly."),
            dep, dep)),
        ihs_mean_not_positive = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("The elasticities are not computed: the mean of {} is not above 0, and an elasticity at the mean divides by it. The coefficients are shown."),
            dep)),
        ihs_outcome_poisson = list(jmvcore::NoticeType$INFO, jmvcore::format(
            .("The inverse hyperbolic sine's results depend on the units of {}. For an outcome with zeros, Poisson Regression with robust standard errors gives effects that do not."),
            dep)),
        ihs_units = list(jmvcore::NoticeType$WARNING, jmvcore::format(
            .("The elasticities change by up to {}% when {} is measured in hundreds (Units Check table). Inverse hyperbolic sine results depend on the outcome's units; consider Poisson Regression with robust standard errors."),
            if (is.na(d$max_change)) "100" else tl_num(d$max_change), dep)),
        NULL)
}

# effect_not_identified: a variable absorbed by fixed effects or first
# differences (its own effect), or an empty cell (Section 7.3)
tl_not_identified_text <- function(self, d, fit) {
    est <- tl_get(self, "estimator")
    if (!is.null(est) && est %in% c("fe", "fd")) {
        tinv <- Filter(function(n) n$code == "time_invariant_omitted", if (is.null(fit)) list() else fit$notes)
        keys <- if (length(tinv)) unlist(tinv[[1]]$data$keys) else character(0)
        z <- sub("^(cov|log|ihs):", "", keys[grepl("^(cov|log|ihs):", keys)])
        if (length(z)) {
            others <- unique(unlist(lapply(tl_model_terms(self), function(t) if (length(t) == 2 && any(t %in% z)) setdiff(t, z))))
            return(jmvcore::format(
                .("{} does not vary within units, so {} cannot estimate its own effect, and its average and conditional effects are not identified. They are left blank; the effect of {} at each value of {} is still estimated."),
                paste(z, collapse = ", "), if (est == "fe") .("fixed effects") else .("first differences"),
                if (length(others)) paste(others, collapse = ", ") else .("the variables it interacts with"), paste(z, collapse = ", ")))
        }
    }
    cells <- Filter(function(n) n$code == "cell_empty", if (is.null(fit)) list() else fit$notes)
    if (length(cells)) {
        c1 <- cells[[1]]$data
        if (length(c1$factors) == 2)
            return(jmvcore::format(.("No rows used have {} = {} and {} = {}, so the margins that set rows into that combination are not identified. They are left blank."),
                                   c1$factors[1], c1$levels[1], c1$factors[2], c1$levels[2]))
        return(jmvcore::format(.("{} is 0 in every row used with {} = {}, so the margins that set rows into that level are not identified. They are left blank."),
                               tl_cov_label(self, c1$covariate[1]), c1$factors[1], c1$levels[1]))
    }
    .("Some margins set rows into a combination of levels that is not identified. They are left blank.")
}

# ------------------------------------------------------------ rejections

# The message of a 1.1.0 rejection code, or NULL
tl_reject_message <- function(self, code, d) {
    switch(code,
        # a factor with a power above 1 in the Model Builder (D3f-S4-20)
        factor_square = jmvcore::format(
            .("{} is a factor, so it has no square or higher power: a power above 1 applies to covariates only. Set its power to 1."),
            d$variable),
        # a term of more than two variables in the Model Builder (D5e-F-05)
        term_too_many = jmvcore::format(
            .("{} is a product of more than two variables, but a term holds at most two: a product of two variables, or a covariate's square. Remove the term from the model."),
            d$label),
        log_domain = if (d$n == 1)
                jmvcore::format(.("ln({}) needs values above 0, but 1 row used has {} at or below 0. Use the inverse hyperbolic sine (IHS), which accepts any value, or choose rows with {} above 0."),
                                d$variable, d$variable, d$variable)
            else
                jmvcore::format(.("ln({}) needs values above 0, but {} rows used have {} at or below 0. Use the inverse hyperbolic sine (IHS), which accepts any value, or choose rows with {} above 0."),
                                d$variable, d$n, d$variable, d$variable),
        log_domain_outcome = if (d$n == 1)
                jmvcore::format(.("ln({}) needs values above 0, but 1 row used has {} at or below 0. Use the inverse hyperbolic sine (IHS), or model {} with Poisson Regression, which accepts zeros."),
                                d$variable, d$variable, d$variable)
            else
                jmvcore::format(.("ln({}) needs values above 0, but {} rows used have {} at or below 0. Use the inverse hyperbolic sine (IHS), or model {} with Poisson Regression, which accepts zeros."),
                                d$variable, d$n, d$variable, d$variable),
        term_repeated = jmvcore::format(.("The term {} is in the model twice. Remove one of them."), d$label),
        vary_term = jmvcore::format(.("Vary across thresholds takes main effects only; {} is a term. Put it in Vary across thresholds (terms)."), d$label),
        vary_term_not_in_model = jmvcore::format(
            .("{} is in Vary across thresholds (terms) but not in the model. Add it to Model Terms, or remove it from Vary across thresholds (terms)."),
            d$label),
        vary_term_main = jmvcore::format(.("{} is a main effect: put it in Vary across thresholds, not in Vary across thresholds (terms)."), d$variable),
        cme_value_unreadable = jmvcore::format(
            .("Under Marginal Effects, the moderator values must be numbers, but '{}' is not one. Enter numbers separated by commas or spaces, or leave the box empty for the defaults."),
            d$entry),
        interval_bound_infinite = if (identical(d$bound, "lower"))
                jmvcore::format(.("The lower bound '{}' contains +\u221E in {} rows, which no value can lie above. Correct those rows, or leave the bound empty for an interval open below."), d$variable, d$n)
            else
                jmvcore::format(.("The upper bound '{}' contains \u2212\u221E in {} rows, which no value can lie below. Correct those rows, or leave the bound empty for an interval open above."), d$variable, d$n),
        NULL)
}
