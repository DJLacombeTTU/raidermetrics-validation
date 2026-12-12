# examples/intreg.R: the worked example of Chapter 13 (Interval Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated 401(k) contributions (data/sim_tobit.omv): the contribution in
# survey bands, contrib_lo and contrib_hi, a missing bound meaning no bound
# on that side, on x1, x2 and f1, with the default model-based standard
# errors; the bound summary and the scale are on by default.
#   bounds    the bounds in two variables, with the four marginal effects at
#             the limits 0 and 15 (averaged over the rows, the default), the
#             heteroskedasticity test, the normality test (499 replicates and
#             seed 12345, the defaults) and the link test;
#   brackets  the same bands as bracket codes: band, computed as the
#             screenshots compute it in jamovi (1 for a contribution at or
#             below 0, then 2 to 5 for the bands up to 15, 6 at 15), with the
#             cut points 0, 3, 6, 10, 15 and the lowest bracket open below
#             (the highest is open above by default), every other option at
#             its default;
#   margins   the bounds model with the margins plot of x1 on the observed
#             mean at the limits 0 and 15 and its table of plotted values,
#             every other option at its default.

# The bracket code of the screenshots (shots.yaml, intreg-panel-brackets):
# jamovi's IF(contrib_pct <= 0, 1, IF(contrib_pct <= 3, 2, ...)) in R
intreg_band <- function(data) {
  p <- data$contrib_pct
  data$band <- ifelse(p <= 0, 1, ifelse(p <= 3, 2, ifelse(p <= 6, 3, ifelse(p <= 10, 4, ifelse(p < 15, 5, 6)))))
  data
}

example_intreg <- function(data) list(
  bounds = rm_example("intreg", data, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"),
                      factors = "f1", meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE,
                      meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15,
                      hetTest = TRUE, cmTest = TRUE, linkTest = TRUE),
  brackets = rm_example("intreg", intreg_band(data), boundsMode = "brackets", bracketCode = "band",
                        cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE, covs = c("x1", "x2"), factors = "f1"),
  margins = rm_example("intreg", data, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"),
                       factors = "f1", meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15,
                       marginsPlot = TRUE, mpVar = "x1", mpStat = "ystar", mpTable = TRUE)
)
