# examples/ordreg.R: the worked example of Chapter 6 (Ordered Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated ordinal data (data/sim_ordinal.omv): y_ord_f, five ordered
# levels from Strongly disagree to Strongly agree, on x1, x2 and f1, with the
# default model-based standard errors and the average marginal effects that
# are on by default, and
#   logit    the proportional odds logit model, with the odds ratios, the
#            predictive margins and the Brant test ticked;
#   probit   the probit link, every other option at its default, for
#            comparison;
#   margins  the logit model with the margins plot of x1 and its table of
#            plotted values, every other option at its default.
# Section 4.2's second model, x2 varying across thresholds, is not a worked
# example: no committed reference covers it on these data (MANUAL_SPEC.md,
# Section 19).

example_ordreg <- function(data) list(
  logit = rm_example("ordreg", data, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1",
                     oddsRatios = TRUE, predMargins = TRUE, brant = TRUE),
  probit = rm_example("ordreg", data, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1",
                      link = "probit"),
  margins = rm_example("ordreg", data, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1",
                       marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
)
