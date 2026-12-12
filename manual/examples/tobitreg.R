# examples/tobitreg.R: the worked example of Chapter 11 (Tobit Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated 401(k) contributions (data/sim_tobit.omv): contrib_pct, the
# percent of pay contributed, censored at 0 and at 15, on x1, x2 and f1, with
# the default model-based standard errors; the censoring summary and the
# scale are on by default.
#   tobit    the four marginal effects ticked (averaged over the rows, the
#            default), with the heteroskedasticity test, the normality test
#            (499 replicates and seed 12345, the defaults) and the link test;
#   margins  the same model with the margins plot of x1 on the observed mean
#            and its table of plotted values, every other option at its
#            default.

example_tobitreg <- function(data) list(
  tobit = rm_example("tobitreg", data, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1",
                     lowerOn = TRUE, lower = 0, upperOn = TRUE, upper = 15,
                     meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE,
                     hetTest = TRUE, cmTest = TRUE, linkTest = TRUE),
  margins = rm_example("tobitreg", data, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1",
                       lowerOn = TRUE, lower = 0, upperOn = TRUE, upper = 15,
                       marginsPlot = TRUE, mpVar = "x1", mpStat = "ystar", mpTable = TRUE)
)
