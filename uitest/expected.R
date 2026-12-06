# expected.R
#
# Expected values for the UI suite. Reads the item files
# (uitest/clickthrough_*.yaml), evaluates every numeric source in R at full
# precision, and writes the plan the runner follows: the items with each
# numeric check's value filled in. A source is an R expression on the
# package's estimators (ols_fit(), binreg_fit(), ordreg_fit(), mnreg_fit(),
# fracreg_fit(), countreg_fit(), limreg_fit(), panelreg_fit()) or on a reference file in validation/reference/ (read
# only). A text check may carry text_source, an R expression giving its
# expected text (a message from a headless call, for text that holds counts
# or values from the data), so no such number is typed into an item file.
# An item file's `generated` section names data sets made at run time by an
# R expression (for example draws from a fixed seed): each is written, at
# full precision, to the run's temporary folder as files/generated_<name>.csv
# (the runner's open_generated action imports it), and read back from there,
# so that the sources see exactly the values jamovi reads. Nothing else is
# written anywhere but the output file.
# A column check (1.4.0) names a source per row: each is evaluated to one
# number, or to NA for a row outside the sample (expected blank), into the
# check's expected_rows; per_row() and at_row() place an estimator's per-row
# values in the spreadsheet's rows by the fit's positions, and kept_rows()
# gives the rows a filter keeps.
#
# Usage, from the repository root:
#   Rscript uitest/expected.R <plan.json> <items.yaml> [<items.yaml> ...]

args <- commandArgs(trailingOnly = TRUE)
out_file <- args[1]
item_files <- args[-1]

suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
source("uitest/read_omv.R")

# A value from a Stata reference file in long form: the rows matching every
# named argument, column `value`. Exactly one row must match.
st <- function(file, ...) {
  d <- as.data.frame(haven::read_dta(file.path("validation", "reference", paste0(file, ".dta"))))
  keys <- list(...)
  keep <- rep(TRUE, nrow(d))
  for (k in names(keys)) keep <- keep & !is.na(d[[k]]) & d[[k]] == keys[[k]]
  if (sum(keep) != 1) stop(sprintf("st(%s): %d rows match %s", file, sum(keep), deparse(keys)))
  d$value[keep]
}

# A value from one of a fit's term tables, by the term label shown in jamovi
cf <- function(fit, table, label, field) {
  tab <- fit[[table]]
  # A table without a level column (thresholds) matches by label only
  lv <- if (is.null(tab$level)) rep(FALSE, nrow(tab)) else !is.na(tab$level) & tab$level == label
  i <- which(tab$label == label | lv)
  if (length(i) != 1) stop(sprintf("cf(): %d rows of %s labelled '%s'", length(i), table, label))
  tab[[field]][i]
}

# A value from an ordered-regression table: the row whose label (or level)
# is `label` and, when `by` is given, whose outcome (effects, predictive
# margins) or threshold (coefficients of a term in Vary across thresholds)
# is `by`, or, in the count analyses' coefficient table with zero inflation,
# whose equation is `by` as jamovi shows it ("Count" or "Inflation"). Exactly
# one row must match.
ot <- function(fit, table, label, by = NULL, field = "estimate") {
  tab <- fit[[table]]
  lv <- if (is.null(tab$level)) rep(FALSE, nrow(tab)) else !is.na(tab$level) & tab$level == label
  keep <- tab$label == label | lv
  if (!is.null(by)) {
    sub <- if (!is.null(tab$outcome_label)) tab$outcome_label
      else if (!is.null(tab$threshold_label)) tab$threshold_label
      else c(count = "Count", inflate = "Inflation")[tab$equation]
    keep <- keep & !is.na(sub) & sub == by
  }
  i <- which(keep)
  if (length(i) != 1) stop(sprintf("ot(): %d rows of %s labelled '%s' / '%s'", length(i), table, label, deparse(by)))
  tab[[field]][i]
}

# A value from a fit's Brant table, by the term label shown ("Overall", "x1")
bt <- function(fit, label, field) {
  tab <- fit$brant$table
  i <- which(tab$label == label)
  if (length(i) != 1) stop(sprintf("bt(): %d Brant rows labelled '%s'", length(i), label))
  tab[[field]][i]
}

# A copy of a data frame with cells set (rows are 1-based, as in jamovi)
edit <- function(d, column, rows, value) {
  d[[column]][rows] <- value
  d
}

# R3 part 2: rows typed below the last one (add_rows). Each argument names a
# column and gives its values for the new rows, all the same length; a column
# not named is missing in them, as in jamovi. A factor's values must be its
# levels (jamovi takes a typed label as that level). Subassignment keeps each
# column's attributes, as edit() does
append_rows <- function(d, ...) {
  add <- list(...)
  k <- unique(lengths(add))
  if (length(k) != 1 || is.null(names(add)) || !all(names(add) %in% names(d)))
    stop("append_rows(): name each column once, every one with the same number of values")
  idx <- nrow(d) + seq_len(k)
  cols <- lapply(names(d), function(v) {
    x <- d[[v]]
    val <- if (v %in% names(add)) add[[v]] else rep(NA, k)
    if (is.factor(x) && !all(is.na(val) | val %in% levels(x)))
      stop("append_rows(): ", v, " has no level ", paste(setdiff(val, levels(x)), collapse = ", "))
    x[idx] <- val
    x
  })
  a <- attributes(d)
  a$row.names <- seq_len(nrow(d) + k)
  attributes(cols) <- a
  cols
}

# R3 part 2: a row filter (filter). The rows where the condition, evaluated
# in the data, is TRUE; a missing result leaves the row out, as jamovi's
# filter does. Each column keeps its attributes
keep_rows <- function(d, cond) {
  k <- eval(substitute(cond), d, parent.frame())
  k <- !is.na(k) & k
  out <- d[k, , drop = FALSE]
  for (v in names(d)) {
    a <- attributes(d[[v]])
    for (nm in setdiff(names(a), c("names", "dim", "dimnames"))) attr(out[[v]], nm) <- a[[nm]]
  }
  rownames(out) <- NULL
  out
}

# 1.4.0 (IMPROVEMENTS_SPEC.md, Sections 5.5 and 8.3): the spreadsheet rows of
# a filter, as jamovi numbers them: the rows of `d` where the condition is
# TRUE (a missing result leaves the row out, as in keep_rows()). They map the
# rows of keep_rows(d, cond), the data an analysis sees under the filter,
# back to the spreadsheet.
kept_rows <- function(d, cond) {
  k <- eval(substitute(cond), d, parent.frame())
  which(!is.na(k) & k)
}

# 1.4.0's Output columns (IMPROVEMENTS_SPEC.md, Sections 5.5 and 8.3): an
# estimator's per-row values placed in the spreadsheet's rows by the fit's
# positions (fit$positions: the rows of the data it was given that its final
# sample holds, in the order of its per-row values), every other row NA,
# which the column check reads as a blank cell. So no number is typed into
# an item file.
#   field: the per-row values, fit[[field]] ("fitted", "residuals"); or
#   values: the values themselves, in the order of the positions (a
#     quantity the layer computes, such as Fractional Regression's
#     residuals, y[fit$positions] - fit$fitted);
#   col: for a matrix of per-category values (Ordered and Multinomial
#     Regression's fitted), the category's column, by number or name;
#   rows: the spreadsheet row of each row of the data the fit was given
#     (default: the same rows; under a filter, kept_rows(d, cond));
#   n: the number of rows of the spreadsheet (default: the last of `rows`);
#   data: the data the fit was given, whose rows are then the default `rows`
#     (without it, the rows up to the last position).
# Returns a vector of n values; at_row() gives one row's value (NA past n).
per_row <- function(fit, field = "fitted", values = NULL, col = NULL, rows = NULL, n = NULL, data = NULL) {
  pos <- fit$positions
  if (is.null(pos)) stop("per_row(): the fit has no positions")
  v <- if (is.null(values)) fit[[field]] else values
  if (is.null(v)) stop(sprintf("per_row(): the fit has no field '%s'", field))
  if (!is.null(col)) v <- v[, col]
  else if (!is.null(dim(v)) && ncol(v) > 1) stop("per_row(): name the column (col) of a matrix of values")
  v <- as.vector(v)
  if (length(v) != length(pos)) stop(sprintf("per_row(): %d values for %d positions", length(v), length(pos)))
  if (is.null(rows)) rows <- seq_len(if (!is.null(data)) nrow(data) else max(pos))
  if (anyDuplicated(pos) || any(pos < 1 | pos > length(rows))) stop("per_row(): positions outside the data, or repeated")
  if (is.null(n)) n <- max(rows)
  out <- rep(NA_real_, n)
  out[rows[pos]] <- v
  out
}
at_row <- function(fit, row, ...) per_row(fit, ...)[row]

# A generated data set written to <the plan's folder>/files/generated_<name>.csv:
# numbers with 17 significant digits, which read back to the same doubles;
# text unquoted, so no value may hold a comma or a quote. Returns the data as
# read back from the file.
write_generated <- function(name, d) {
  stopifnot(is.data.frame(d), nrow(d) > 0)
  out <- d
  for (v in names(out)) {
    if (is.numeric(out[[v]])) out[[v]] <- sprintf("%.17g", out[[v]])
    else {
      out[[v]] <- as.character(out[[v]])
      if (any(grepl("[,\"]", out[[v]]))) stop("generated data ", name, ": column ", v, " holds a comma or a quote")
    }
  }
  file <- file.path(dirname(out_file), "files", paste0("generated_", name, ".csv"))
  utils::write.table(out, file, sep = ",", quote = FALSE, row.names = FALSE, eol = "\n")
  utils::read.csv(file, stringsAsFactors = FALSE)
}

# YAML 1.1 reads y, n, yes, no, on and off as booleans, which would turn the
# variable y, the column N and the levels Yes and No into TRUE and FALSE.
# Only true and false are booleans in the item files.
read_items <- function(file) {
  keep <- function(x) if (x %in% c("true", "True", "TRUE")) TRUE else if (x %in% c("false", "False", "FALSE")) FALSE else x
  yaml::read_yaml(file, handlers = list("bool#yes" = keep, "bool#no" = keep))
}

# The plan's numeric checks, expanded and evaluated
# A row is a label, or a pair [label, outcome or threshold] for the
# ordered-regression tables (ot()). With outcome_first, a pair is [outcome,
# label] (the multinomial coefficient tables, grouped by outcome), and the
# runner finds the outcome's group first. kept passes through to each check.
expand_numbers <- function(chk) {
  spec <- chk$numbers
  out <- list()
  for (row in spec$rows) {
    for (col in names(spec$cols)) {
      first <- isTRUE(spec$outcome_first)
      source <- if (length(row) == 2)
        sprintf("ot(%s, %s, %s, %s, %s)", spec$fit, deparse(spec$from), deparse(row[[if (first) 2 else 1]]),
                deparse(row[[if (first) 1 else 2]]), deparse(spec$cols[[col]]))
      else
        sprintf("cf(%s, %s, %s, %s)", spec$fit, deparse(spec$from), deparse(row), deparse(spec$cols[[col]]))
      out[[length(out) + 1]] <- list(
        number = list(table = spec$table, row = if (length(row) == 2) unlist(row) else row, col = col, analysis = spec$analysis),
        source = source, kept = if (isTRUE(spec$kept)) TRUE else NULL)
    }
  }
  out
}

evaluate <- function(expr, env) {
  value <- tryCatch(eval(parse(text = expr), envir = env), error = function(e) structure(conditionMessage(e), class = "plan_error"))
  if (inherits(value, "plan_error")) return(list(error = unclass(value)))
  if (!is.numeric(value) || length(value) != 1) return(list(error = sprintf("not a single number: %s", deparse(value))))
  list(value = unname(value))
}

# A text check's expected text (text_source): one string, such as a message
# from a headless call, which holds counts or values from the data
evaluate_text <- function(expr, env) {
  value <- tryCatch(eval(parse(text = expr), envir = env), error = function(e) structure(conditionMessage(e), class = "plan_error"))
  if (inherits(value, "plan_error")) return(list(error = unclass(value)))
  if (!is.character(value) || length(value) != 1) return(list(error = sprintf("not a single string: %s", deparse(value))))
  list(text = unname(value))
}

# A column check's row (1.4.0): one number, or NA for a row outside the
# sample, which the runner then expects blank
evaluate_cell <- function(expr, env) {
  value <- tryCatch(eval(parse(text = expr), envir = env), error = function(e) structure(conditionMessage(e), class = "plan_error"))
  if (inherits(value, "plan_error")) return(list(error = unclass(value)))
  if (length(value) == 1 && is.na(value) && !is.nan(value)) return(list(blank = TRUE))
  if (!is.numeric(value) || length(value) != 1 || !is.finite(value)) return(list(error = sprintf("not a single number or NA: %s", deparse(value))))
  list(value = unname(value))
}

plan <- list()
for (file in item_files) {
  spec <- read_items(file)
  env <- new.env(parent = globalenv())
  legacy <- spec$legacy
  env$legacy <- function(key) normalizePath(legacy[[key]], mustWork = TRUE)
  fixtures <- spec$fixtures
  env$fixture <- function(key) normalizePath(fixtures[[key]], mustWork = TRUE)
  for (nm in names(spec$data)) assign(nm, eval(parse(text = spec$data[[nm]]), envir = env), envir = env)
  for (nm in names(spec$generated)) assign(nm, write_generated(nm, eval(parse(text = spec$generated[[nm]]), envir = env)), envir = env)
  # Fits are evaluated when first used, so one failing fit fails only its checks
  for (nm in names(spec$fits)) {
    local({
      expr <- spec$fits[[nm]]
      delayedAssign(nm, eval(parse(text = expr), envir = env), assign.env = env)
    })
  }
  for (i in seq_along(spec$items)) {
    for (s in seq_along(spec$items[[i]]$steps)) {
      step <- spec$items[[i]]$steps[[s]]
      checks <- list()
      for (chk in step$check) {
        if (!is.null(chk$numbers)) checks <- c(checks, expand_numbers(chk)) else checks[[length(checks) + 1]] <- chk
      }
      for (k in seq_along(checks)) {
        chk <- checks[[k]]
        if (!is.null(chk$source)) chk$expected <- evaluate(chk$source, env)
        if (!is.null(chk$text_source)) chk$expected_text <- evaluate_text(chk$text_source, env)
        # [[ ]], not $: chk$column would partially match the check `columns`
        if (!is.null(chk[["column"]][["rows"]])) chk$expected_rows <- lapply(chk[["column"]][["rows"]], evaluate_cell, env = env)
        if (!is.null(chk$syntax_run)) {
          chk$syntax_run$numbers <- lapply(chk$syntax_run$numbers, function(n) c(n, list(expected = evaluate(n$source, env))))
        }
        checks[[k]] <- chk
      }
      spec$items[[i]]$steps[[s]]$check <- checks
    }
  }
  spec$file <- basename(file)
  plan[[length(plan) + 1]] <- spec
}

writeLines(jsonlite::toJSON(plan, auto_unbox = TRUE, null = "null", digits = NA, pretty = TRUE), out_file, useBytes = TRUE)
# Sources that failed to evaluate (the runner fails those checks)
bad <- character(0)
for (spec in plan) for (item in spec$items) for (step in item$steps) for (chk in step$check) {
  # [[ ]], not $: chk$expected would partially match expected_text
  for (e in c(list(chk[["expected"]], chk[["expected_text"]]), lapply(chk$syntax_run$numbers, function(n) n[["expected"]]), chk[["expected_rows"]]))
    if (!is.null(e$error)) bad <- c(bad, sprintf("%s item %s: %s", spec$file, item$id, e$error))
}
cat(sprintf("expected.R: %d item file(s), plan written to %s, %d source error(s)\n", length(plan), out_file, length(bad)))
if (length(bad)) cat(paste0("  ", unique(bad), "\n"), sep = "")
