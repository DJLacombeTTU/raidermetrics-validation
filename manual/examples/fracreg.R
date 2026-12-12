# examples/fracreg.R: the worked example of Chapter 8 (Fractional Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated stock shares (data/sim_fractional.omv): stock_share, the share of
# a household's financial assets held in stocks, on x1, x2 and f1, with the
# default robust standard errors and the outcome summary and average
# marginal effects that are on by default, and
#   logit    the fractional logit model, with the odds ratios and the
#            predictive margins ticked;
#   probit   the probit link, every other option at its default, for
#            comparison;
#   margins  the logit model with the margins plot of x1 and its table of
#            plotted values, the model of the screenshot fracreg-margins-plot
#            (shots.yaml), every other option at its default.

example_fracreg <- function(data) list(
  logit = rm_example("fracreg", data, dep = "stock_share", covs = c("x1", "x2"), factors = "f1",
                     oddsRatios = TRUE, predMargins = TRUE),
  probit = rm_example("fracreg", data, dep = "stock_share", covs = c("x1", "x2"), factors = "f1",
                      link = "probit"),
  margins = rm_example("fracreg", data, dep = "stock_share", covs = c("x1", "x2"), factors = "f1",
                       marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
)
