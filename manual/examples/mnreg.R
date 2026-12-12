# examples/mnreg.R: the worked example of Chapter 7 (Multinomial Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated multinomial data (data/sim_multinomial.omv): mode, the travel
# mode with levels Car, Bus, Train and Walk, on x1, x2 and f1, with the
# default model-based standard errors, the default base outcome (Car), and
# the average marginal effects and the tests of each predictor across
# outcomes that are on by default, and
#   logit    the multinomial logit model, with the relative risk ratios, the
#            predictive margins and the tests for combining outcomes ticked;
#   margins  the same model with the margins plot of x1 and its table of
#            plotted values, every other option at its default.
# baseLevel = NULL is passed as syntax mode writes it: the R function has no
# default for it.

example_mnreg <- function(data) list(
  logit = rm_example("mnreg", data, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1",
                     rrr = TRUE, predMargins = TRUE, combineTests = TRUE),
  margins = rm_example("mnreg", data, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1",
                       marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
)
