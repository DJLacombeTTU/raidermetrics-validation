# examples/truncatedreg.R: the worked example of Chapter 12 (Truncated
# Regression) (MANUAL_SPEC.md, Section 5). Each call is written once, here;
# the chapter sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated advisory clients (data/sim_truncated.omv): assets_k, client
# assets in thousands of dollars, truncated below at the firm's minimum of
# 250, on x1, x2 and f1, with the default model-based standard errors; the
# outcome summary and the scale are on by default.
#   truncated  the three marginal effects ticked (averaged over the rows,
#              the default), with the predictive margins and the link test;
#   margins    the same model with the margins plot of x1 on the mean in the
#              truncated population and its table of plotted values, every
#              other option at its default.

example_truncatedreg <- function(data) list(
  truncated = rm_example("truncatedreg", data, dep = "assets_k", covs = c("x1", "x2"), factors = "f1",
                         lowerOn = TRUE, lower = 250, meXb = TRUE, meE = TRUE, mePr = TRUE, predMargins = TRUE,
                         linkTest = TRUE),
  margins = rm_example("truncatedreg", data, dep = "assets_k", covs = c("x1", "x2"), factors = "f1",
                       lowerOn = TRUE, lower = 250, marginsPlot = TRUE, mpVar = "x1", mpStat = "e", mpTable = TRUE)
)
