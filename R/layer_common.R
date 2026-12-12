# layer_common.R
#
# Helpers shared by the jamovi layers of the analyses (ols.b.R and binreg.b.R;
# CONVENTIONS.md, Section 8): Notice insertion, the rejection and Notice
# messages for the codes the estimators share, syntax-mode quoting of variable
# options, the data-level-weights check, and blank cells.
#
# Every user-facing string is wrapped in .(), which looks up `self` in its
# caller; each function here therefore takes the analysis as `self`.

# Insert a Notice above the tables at position `index`
layer_notice <- function(self, index, type, content) {
    notice <- jmvcore::Notice$new(
        options = self$options,
        name = paste0("notice", index),
        type = type,
        content = content)
    self$results$insert(index, notice)
}

# The message of a rejection code shared by the estimators, or NULL
layer_reject_message <- function(self, code, d) {
    switch(code,
        cov_not_numeric = jmvcore::format(.("The covariate '{}' must be numeric. Move it to Factors if it is categorical."), d$variable),
        non_finite = jmvcore::format(.("The variable '{}' contains infinite values."), d$variable),
        no_rows = if (!is.null(d$weights))
                jmvcore::format(.("No row has a usable probability weight: in every row with complete data, '{}' is zero, negative or missing. Probability weights must be positive and non-missing."), d$weights)
            else if (is.null(self$options$weights))
                .("There are no complete rows: every row has a missing value in at least one variable in the model.")
            else
                .("There are no rows to estimate: every row has a missing value in at least one variable in the model, or a probability weight that is zero or negative."),
        weights_not_numeric = jmvcore::format(.("The probability weight '{}' must be numeric."), d$variable),
        too_few_observations = if (d$n == 1 && d$k == 1)
                .("The model has 1 coefficient but only 1 complete row, so it cannot be estimated.")
            else if (d$n == 1)
                jmvcore::format(.("The model has {} coefficients but only 1 complete row, so it cannot be estimated."), d$k)
            else
                jmvcore::format(.("The model has {} coefficients but only {} complete rows, so it cannot be estimated."), d$k, d$n),
        dep_categories_after_levels = {
            r <- d$remaining
            one <- length(d$dropped) == 1
            if (one) {
                x <- d$dropped[[1]]
                if (length(r) == 1)
                    jmvcore::format(.("After leaving out {} = {}, whose rows are all '{}', only one category of '{}' remains ({}), so the model cannot be estimated."), x$factor, x$level, x$category, d$variable, r[1])
                else
                    jmvcore::format(.("After leaving out {} = {}, whose rows are all '{}', only two categories of '{}' remain ({}, {}), so the model cannot be estimated."), x$factor, x$level, x$category, d$variable, r[1], r[2])
            } else {
                lv <- paste(vapply(d$dropped, function(x) jmvcore::format(.("{} = {}, all '{}'"), x$factor, x$level, x$category), ""), collapse = "; ")
                if (length(r) == 1)
                    jmvcore::format(.("After leaving out the factor levels whose rows are all one category ({}), only one category of '{}' remains ({}), so the model cannot be estimated."), lv, d$variable, r[1])
                else
                    jmvcore::format(.("After leaving out the factor levels whose rows are all one category ({}), only two categories of '{}' remain ({}, {}), so the model cannot be estimated."), lv, d$variable, r[1], r[2])
            }
        },
        cluster_missing = .("Clustered standard errors need a cluster variable. Choose one, or choose another type of standard errors."),
        too_few_clusters = .("Clustered standard errors need at least two clusters in the estimation sample."),
        variable_not_found = jmvcore::format(.("Variable not found in the data: {}."), paste(d$variables, collapse = ", ")),
        variable_repeated = jmvcore::format(.("Each variable can appear only once in the model: {}."), paste(d$variables, collapse = ", ")),
        tl_reject_message(self, code, d))
}

# The Notice for ratios too large to display (RELEASE_1_0_PLAN.md, R3, the
# owner's F6 decision): the terms of a shown ratio table (odds ratios "or",
# relative risk ratios "rrr", incidence-rate ratios "irr") whose ratio, SE or
# a confidence limit overflowed to infinity. The values stay as computed.
# `tab` is the estimator's ratio table; `notice` the analysis's Notice
# function (type, content).
layer_ratio_overflow <- function(self, table, tab, kind, notice) {
    if (is.null(tab) || nrow(tab) == 0 || !isTRUE(table$visible))
        return(invisible(NULL))
    cols <- intersect(c("estimate", "se", "lower", "upper"), names(tab))
    vals <- as.matrix(tab[cols])
    shown <- !(tab$omitted %in% TRUE)
    over <- shown & apply(vals, 1, function(v) any(is.infinite(v)))
    # A ratio, or a confidence limit, of exactly 0 is exp() underflowing (a
    # coefficient below about -745): too close to 0 to display (R3, N4)
    under <- shown & !over & apply(vals[, intersect(c("estimate", "lower", "upper"), cols), drop = FALSE], 1,
                                   function(v) any(!is.na(v) & v == 0))
    if (any(under))
        layer_ratio_underflow(self, unique(tab$label[under]), kind, notice)
    if (!any(over))
        return(invisible(NULL))
    labels <- unique(tab$label[over])
    terms <- paste(labels, collapse = ", ")
    one <- length(labels) == 1
    text <- switch(kind,
        or = if (one)
                jmvcore::format(.("The odds ratio of {} is too large to display: the ratio, its SE or a confidence limit exceeds the largest number that can be represented. Rescaling the covariate, for example dividing it by a power of 10, gives a usable ratio."), terms)
            else
                jmvcore::format(.("The odds ratios of {} are too large to display: a ratio, its SE or a confidence limit exceeds the largest number that can be represented. Rescaling the covariates, for example dividing them by a power of 10, gives usable ratios."), terms),
        rrr = if (one)
                jmvcore::format(.("The relative risk ratio of {} is too large to display: the ratio, its SE or a confidence limit exceeds the largest number that can be represented. Rescaling the covariate, for example dividing it by a power of 10, gives a usable ratio."), terms)
            else
                jmvcore::format(.("The relative risk ratios of {} are too large to display: a ratio, its SE or a confidence limit exceeds the largest number that can be represented. Rescaling the covariates, for example dividing them by a power of 10, gives usable ratios."), terms),
        irr = if (one)
                jmvcore::format(.("The incidence-rate ratio of {} is too large to display: the ratio, its SE or a confidence limit exceeds the largest number that can be represented. Rescaling the covariate, for example dividing it by a power of 10, gives a usable ratio."), terms)
            else
                jmvcore::format(.("The incidence-rate ratios of {} are too large to display: a ratio, its SE or a confidence limit exceeds the largest number that can be represented. Rescaling the covariates, for example dividing them by a power of 10, gives usable ratios."), terms))
    notice(jmvcore::NoticeType$WARNING, text)
    invisible(NULL)
}

# The Notice for ratios that underflow to 0 (R3, N4, extending F6)
layer_ratio_underflow <- function(self, labels, kind, notice) {
    terms <- paste(labels, collapse = ", ")
    one <- length(labels) == 1
    text <- switch(kind,
        or = if (one)
                jmvcore::format(.("The odds ratio of {} is too close to 0 to display: the ratio or a confidence limit is below the smallest number that can be represented, and is shown as 0, with its SE. Rescaling the covariate, for example dividing it by a power of 10, gives a usable ratio."), terms)
            else
                jmvcore::format(.("The odds ratios of {} are too close to 0 to display: a ratio or a confidence limit is below the smallest number that can be represented, and is shown as 0, with its SE. Rescaling the covariates, for example dividing them by a power of 10, gives usable ratios."), terms),
        rrr = if (one)
                jmvcore::format(.("The relative risk ratio of {} is too close to 0 to display: the ratio or a confidence limit is below the smallest number that can be represented, and is shown as 0, with its SE. Rescaling the covariate, for example dividing it by a power of 10, gives a usable ratio."), terms)
            else
                jmvcore::format(.("The relative risk ratios of {} are too close to 0 to display: a ratio or a confidence limit is below the smallest number that can be represented, and is shown as 0, with its SE. Rescaling the covariates, for example dividing them by a power of 10, gives usable ratios."), terms),
        irr = if (one)
                jmvcore::format(.("The incidence-rate ratio of {} is too close to 0 to display: the ratio or a confidence limit is below the smallest number that can be represented, and is shown as 0, with its SE. Rescaling the covariate, for example dividing it by a power of 10, gives a usable ratio."), terms)
            else
                jmvcore::format(.("The incidence-rate ratios of {} are too close to 0 to display: a ratio or a confidence limit is below the smallest number that can be represented, and is shown as 0, with its SE. Rescaling the covariates, for example dividing them by a power of 10, gives usable ratios."), terms))
    notice(jmvcore::NoticeType$WARNING, text)
    invisible(NULL)
}

# Stop with a translated rejection message. The message is passed as an
# argument, so braces in variable names are not read as placeholders.
layer_stop <- function(message) {
    jmvcore::reject("{}", code = NULL, message)
}

# The Notice (type and text) of a note code shared by the estimators, or
# NULL. labelOf turns coefficient keys into term labels.
layer_shared_notice <- function(self, code, d, labelOf) {
    switch(code,
        rows_dropped = list(jmvcore::NoticeType$INFO,
            if (d$n == 1) .("1 row was excluded because it has a missing value.")
            else jmvcore::format(.("{} rows were excluded because they have missing values."), d$n)),
        negative_weights_dropped = list(jmvcore::NoticeType$WARNING,
            if (d$n == 1) .("1 row was excluded because its probability weight is negative.")
            else jmvcore::format(.("{} rows were excluded because their probability weights are negative."), d$n)),
        zero_weights_dropped = list(jmvcore::NoticeType$INFO,
            if (d$n == 1) .("1 row was excluded because its probability weight is zero.")
            else jmvcore::format(.("{} rows were excluded because their probability weights are zero."), d$n)),
        collinear_omitted = list(jmvcore::NoticeType$WARNING,
            jmvcore::format(.("Omitted because of perfect collinearity with earlier terms: {}."), labelOf(d$keys))),
        levels_absent = list(jmvcore::NoticeType$WARNING,
            jmvcore::format(.("Levels of {} with no observations in the estimation sample are shown as omitted: {}."),
                d$factor, paste(d$levels, collapse = ", "))),
        exact_fit = list(jmvcore::NoticeType$WARNING,
            .("The outcome is an exact linear function of the predictors: the residuals are zero up to rounding, so standard errors and tests are not defined.")),
        factor_single_level = list(jmvcore::NoticeType$WARNING,
            jmvcore::format(.("{} has only one level in the estimation sample, so it adds no coefficients."), d$factor)),
        NULL)
}

# A table that would be shown with no rows, such as Predictive Margins with
# no factors: jamovi 2.7.41 draws no footnotes on a table with no rows
# (CONVENTIONS 5), so the table is hidden and its explanation is an INFO
# Notice instead, given only when the table's checkbox is on (`shown`).
# `table` can be a list of tables that share the explanation: one Notice,
# given when any of their checkboxes is on (`shown` holds one value each).
# `notice` is the analysis's Notice function (type, content).
layer_empty_table <- function(table, shown, text, notice) {
    for (t in if (is.list(table)) table else list(table))
        t$setVisible(FALSE)
    if (any(vapply(shown, isTRUE, logical(1))))
        notice(jmvcore::NoticeType$INFO, text)
}

# The explanation for Predictive Margins with no factors
layer_no_factors_text <- function(self) {
    .("There are no factors in the model, so there are no predictive margins.")
}

# The explanation for the marginal-effects tables with no predictors
layer_no_predictors_text <- function(self) {
    .("With no predictors there are no marginal effects.")
}

# The pointer Notice for jamovi's data-level weights, which neither analysis
# uses (weightsSupport: none)
layer_data_weights_text <- function(self) {
    .("To use probability weights, put the weight variable in the Probability Weights box.")
}

# Syntax mode: a variable option as R source, or NULL for any other option.
# jmvcore writes variable names as they are (OptionVariable$valueAsSource),
# which is not valid R for names such as "log salario". A single name is
# backtick-quoted. Inside vars() a non-syntactic name is written as a string,
# because jmvcore::resolveQuo() reads vars() with as.character(), which keeps
# backticks but not string quotes. (This follows jmv's own overrides, for
# example ttestISClass.)
layer_sourcify_variables <- function(option, names) {
    if (!(option$name %in% names))
        return(NULL)
    value <- unlist(option$value)
    if (length(value) == 0)
        return("")
    if (length(value) == 1)
        return(paste0(option$name, " = ", sourcify_name(value)))
    quoted <- vapply(value, sourcify_name, character(1), inVars = TRUE, USE.NAMES = FALSE)
    paste0(option$name, " = vars(", paste(quoted, collapse = ", "), ")")
}

# A variable name as R source: bare when it is a syntactic ASCII name (ASCII
# only, so the call parses in any locale). Otherwise in backticks, escaping
# any backslash or backtick inside it, or as a string inside vars().
sourcify_name <- function(name, inVars = FALSE) {
    syntactic <- grepl("^([A-Za-z]|[.][A-Za-z._]|[.]$)[A-Za-z0-9._]*$", name) &&
        !(name %in% c("if", "else", "repeat", "while", "function", "for", "next", "break",
                      "TRUE", "FALSE", "NULL", "Inf", "NaN", "NA", "NA_integer_", "NA_real_",
                      "NA_character_", "NA_complex_", "in"))
    if (syntactic)
        return(name)
    if (inVars)
        return(encodeString(name, quote = '"'))
    paste0("`", gsub("`", "\\`", gsub("\\", "\\\\", name, fixed = TRUE), fixed = TRUE), "`")
}

# Whether jamovi's data-level weights are set and, with weightsSupport: none,
# ignored. In jmvcore 2.7.35 Analysis$init() sets private$.weightsStatus to
# weightsStatus$UNSUPPORTED exactly when the data carry the "jmv-weights"
# attribute and the analysis declares weightsSupport: none, and
# Analysis$asProtoBuf() then prepends jmvcore's own warning. weightsStatus is
# not exported, so it is read from jmvcore's namespace.
data_weights_ignored <- function(status) {
    unsupported <- get("weightsStatus", envir = asNamespace("jmvcore"))$UNSUPPORTED
    isTRUE(status == unsupported)
}

# A value that does not apply as an empty cell, as R leaves such cells empty
# (print.anova(); CONVENTIONS 3). jmvcore sends NA_real_ as a number (it
# would show as NaN) and a logical NA as missing, which jamovi shows as ".";
# an empty string shows as an empty cell in 2.7.41 and 28.14 (checked in
# both). A footnote explains each blank.
blank_cell <- function(x) {
    if (length(x) == 1 && is.na(x)) "" else x
}

# A row whose standard error is zero to numerical precision: the estimator
# left its test and p-value blank (se_zero_numerical(), R/terms_effects.R),
# and the footnote says why (MODULE_1_5_0_SPEC.md Section 3). A difference
# that is exactly 0, with an SE of 0, has its own footnote (tl_fill_cme())
layer_se_zero_note <- function(self, table, key, est, se, stat) {
    # only the tables the delta method builds: a coefficient's or a
    # threshold's blank test has its own reason (thresholds have none)
    delta <- c("ame", "mem", "predMargins", "cme", "cmeDiff", "meXb", "meYstar", "meE", "mePr")
    if (!(table$name %in% delta) || length(est) != 1 || length(se) != 1 || length(stat) != 1)
        return(invisible())
    if (is.numeric(est) && is.finite(est) && is.finite(se) && is.na(stat) && !(se == 0 && est == 0))
        table$addFootnote(rowKey = key, col = "se",
            .("The standard error is zero to numerical precision, so the test and its p-value are not shown."))
}
