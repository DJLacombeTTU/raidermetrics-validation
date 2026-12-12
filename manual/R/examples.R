# examples.R: running a worked example (MANUAL_SPEC.md, Section 5). Sourced
# by setup.R.
#
# rm_example(analysis, data, ...) runs one analysis with the options given
# in `...`, twice from the same options, so the call the book shows cannot
# drift from the call that made its numbers:
#   - results: the exported analysis function (raidermetrics::ols() and the
#     others), called as a user's R session calls it; its tables are what
#     jamovi shows (res$coefs$asDF);
#   - source: the call as jamovi's syntax mode writes it, from the same
#     options, through the analysis's own asSource() (the text the syntax
#     round trip test runs, tests/testthat/helper-syntax-roundtrip.R).
# rm_code(src) prints a call as an R code block (a chunk with `results: asis`).
#
# rm_reference(file) reads a committed reference of the independent R
# implementation (validation/reference/r_*.rds) for a check chunk, so that a
# check compares the module with the reference and types no number. The
# references are read only (CLAUDE.md, hard rule 1).

rm_example <- function(analysis, data, ...) {
  opts <- list(...)
  fun <- getExportedValue("raidermetrics", analysis)
  results <- do.call(fun, c(list(data = data), opts))
  ns <- asNamespace("raidermetrics")
  options <- do.call(get(paste0(analysis, "Options"), envir = ns)$new, opts)
  source <- get(paste0(analysis, "Class"), envir = ns)$new(options = options, data = data)$asSource()
  list(results = results, source = source, options = opts)
}

# `lang` "" fences the code as plain text (D3g: Appendix A's BibLaTeX entries)
rm_code <- function(src, lang = "r") cat("", paste0("```", lang), src, "```", "", sep = "\n")

rm_reference <- function(file) readRDS(file.path(rm_repo, "validation", "reference", file))

# A relative difference small enough for a check chunk: the book's numbers
# are shown to three or four significant figures, so 1e-6 catches any change
# that could move them
rm_same <- function(a, b, tol = 1e-6) isTRUE(all.equal(as.numeric(a), as.numeric(b), tolerance = tol))
