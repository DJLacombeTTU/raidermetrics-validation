# helper-readme-terms.R
#
# The README's "Interactions and transformations" blocks (1.1.0;
# INTERACTIONS_SPEC.md, Section 8): each runs after its analysis's R
# equivalent block, in the same environment and with the same settings, and
# computes AMEs and conditional effects by the chain rule with delta-method
# standard errors. The tests in each test-*-r-equivalent.R compare them with
# the analysis's AME and Conditional Marginal Effects tables for the same
# terms, under the decision rule (expect_parity(), CONVENTIONS 7).

# The code of the block between <!-- <marker>:begin --> and its end marker,
# one ```r chunk
readme_terms_block <- function(marker) {
  lines <- sub("\r$", "", readLines(testthat::test_path("..", "..", "R_EQUIVALENTS.md"), warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == sprintf("<!-- %s:begin -->", marker))
  end <- which(lines == sprintf("<!-- %s:end -->", marker))
  testthat::expect_length(begin, 1)
  testthat::expect_length(end, 1)
  inner <- lines[(begin + 1):(end - 1)]
  testthat::expect_identical(c(inner[1], inner[length(inner)]), c("```r", "```"))
  inner[2:(length(inner) - 1)]
}

# Run the analysis's block (its settings set) and then the terms block in a
# new environment holding `data`; returns the environment
readme_terms_run <- function(main, terms, data) {
  env <- new.env(parent = globalenv())
  env$data <- data
  utils::capture.output(suppressPackageStartupMessages({
    eval(parse(text = main), envir = env)
    eval(parse(text = terms), envir = env)
  }))
  env
}

# One row of an effects table as est, se, stat, p, lower, upper (the
# statistic's column is stat, z or t)
readme_terms_row <- function(table, key) {
  r <- table$asDF[match(key, unlist(table$rowKeys)), ]
  st <- if (!is.null(r$stat)) r$stat else if (!is.null(r$z)) r$z else r$t
  v <- suppressWarnings(as.numeric(c(r$est, r$se, st, r$p, r$lower, r$upper)))
  setNames(v, c("est", "se", "stat", "p", "lower", "upper"))
}

# Compare a row with the block's (a vector, a one-row data frame or a matrix
# row, in the order est, se, stat, p, lower, upper); the p-value under its
# own rule
readme_terms_expect <- function(table, key, expected, label) {
  testthat::expect_true(key %in% unlist(table$rowKeys), label = paste(label, key))
  e <- setNames(unname(as.numeric(unlist(expected))), c("est", "se", "stat", "p", "lower", "upper"))
  a <- readme_terms_row(table, key)
  expect_parity(a[-4], e[-4], label)
  expect_parity(a[4], e[4], paste(label, "p"), p_rule = TRUE)
}
