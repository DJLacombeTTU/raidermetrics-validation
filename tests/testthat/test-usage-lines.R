# test-usage-lines.R
#
# Every R usage example of every analysis runs on its bundled data set
# (MANUAL_SPEC.md Section 10.5, item 3; MODULE_1_5_0_SPEC.md Section 1.1).
# The examples are the lines of the `description: R: usage:` block of each
# jamovi/*.a.yaml, which jmvtools::prepare() copies into the generated
# R/*.h.R as the function's examples. Each line is parsed and evaluated with
# `data` set to the analysis's bundled data set, read from data/<name>.omv
# with uitest/read_omv.R, as the syntax round trip and the manual read it.
# An analysis with no entry in the map below, an example that does not parse
# and an example that stops all fail the test; it never skips (standing
# rule 5). Found by the manual's quick starts: Binary Regression's first
# example stopped with `argument "eventLevel" is missing, with no default`.

usage_root <- function() normalizePath(file.path(testthat::test_path(), "..", ".."), winslash = "/")

# The bundled data set of each analysis's examples
usage_data <- c(ols = "sim_ols", binreg = "sim_binary", ordreg = "sim_ordinal", mnreg = "sim_multinomial",
                fracreg = "sim_fractional", poissonreg = "sim_count", nbreg = "sim_count",
                tobitreg = "sim_tobit", truncatedreg = "sim_truncated", intreg = "sim_tobit",
                panelreg = "sim_panel")

# The usage lines of one .a.yaml: the lines after `usage: |` that are
# indented more deeply than it, up to the first that is not (read by hand,
# so that the test needs no YAML package)
usage_lines <- function(path) {
  x <- readLines(path, warn = FALSE)
  i <- grep("^\\s+usage:\\s*\\|\\s*$", x)
  if (length(i) != 1) return(character(0))
  ind <- nchar(sub("usage:.*$", "", x[i]))
  out <- character(0)
  for (line in x[-seq_len(i)]) {
    if (!nzchar(trimws(line))) break
    if (nchar(sub("\\S.*$", "", line)) <= ind) break
    out <- c(out, trimws(line))
  }
  out
}

test_that("every analysis has usage examples and a bundled data set", {
  files <- list.files(file.path(usage_root(), "jamovi"), pattern = "\\.a\\.yaml$")
  analyses <- sub("\\.a\\.yaml$", "", files)
  expect_length(analyses, 11)
  expect_setequal(analyses, names(usage_data))
  for (a in analyses) {
    lines <- usage_lines(file.path(usage_root(), "jamovi", paste0(a, ".a.yaml")))
    expect_true(length(lines) >= 1, info = a)
    expect_true(file.exists(file.path(usage_root(), "data", paste0(usage_data[[a]], ".omv"))), info = a)
  }
})

test_that("every usage example runs on its bundled data set", {
  source(file.path(usage_root(), "uitest", "read_omv.R"), local = TRUE)
  cache <- list()
  files <- list.files(file.path(usage_root(), "jamovi"), pattern = "\\.a\\.yaml$")
  n <- 0
  for (f in files) {
    a <- sub("\\.a\\.yaml$", "", f)
    ds <- usage_data[[a]]
    if (is.null(cache[[ds]])) cache[[ds]] <- read_omv(file.path(usage_root(), "data", paste0(ds, ".omv")))
    for (line in usage_lines(file.path(usage_root(), "jamovi", f))) {
      n <- n + 1
      expr <- tryCatch(parse(text = line), error = function(e) e)
      expect_false(inherits(expr, "error"), info = paste(a, line))
      if (inherits(expr, "error")) next
      expect_identical(as.character(expr[[1]][[1]]), a, info = line)
      env <- new.env(parent = environment())
      env$data <- cache[[ds]]
      res <- tryCatch(eval(expr[[1]], envir = env), error = function(e) e)
      expect_false(inherits(res, "error"), info = paste(a, line, if (inherits(res, "error")) conditionMessage(res) else ""))
      # the analysis ran: it returned its results, not an error object
      if (!inherits(res, "error")) expect_true(inherits(res, "ResultsElement") || inherits(res, "Group"), info = line)
    }
  }
  # 23 examples in 1.4.1: two per analysis, three for Interval Regression
  expect_equal(n, 23)
})
