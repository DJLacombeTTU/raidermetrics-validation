# examples/plotted.R: the worked example of Chapter 21 (Opening plotted
# values as data) (MANUAL_SPEC.md, Section 5). Each call is written once,
# here; the chapter sources this file, and the test suite runs the same
# calls (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated binary data (data/sim_binary.omv): the logit of ybin_f on x1, x2
# and f1, model-based standard errors, the margins plot of x1, as in the
# screenshots plotted-values-button and plotted-values-window, and
#   table  with the table of plotted values, which holds the values the
#          button opens;
#   open   with the button's option as syntax mode writes it after a click,
#          mpOpen = TRUE, which in R gives the results with a Notice.
# eventLevel = NULL is passed as syntax mode writes it.

example_plotted <- function(data) {
  run <- function(...) rm_example("binreg", data, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"),
                                  factors = "f1", marginsPlot = TRUE, mpVar = "x1", ...)
  list(table = run(mpTable = TRUE), open = run(mpOpen = TRUE))
}

# The text of the Notices among an analysis's results
notices_of <- function(results) {
  out <- character()
  for (it in results$items) if (inherits(it, "Notice")) out <- c(out, it$content)
  out
}
