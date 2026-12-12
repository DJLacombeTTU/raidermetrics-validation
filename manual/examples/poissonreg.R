# examples/poissonreg.R: the worked example of Chapter 9 (Poisson
# Regression) (MANUAL_SPEC.md, Section 5). Each call is written once, here;
# the chapter sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated late payments (data/sim_count.omv): late_payments, a count, on
# x1, x2 and f1, with the exposure months_observed and the default robust
# standard errors; the outcome summary, the goodness-of-fit tests, the
# incidence-rate ratios and the average marginal effects are on by default.
#   poisson  the Poisson model, with the observed and predicted frequencies
#            ticked;
#   zip      the zero-inflated Poisson model of late_payments_zi, with x2 and
#            f1 in the inflation equation and the logit inflation link, every
#            other option at its default;
#   margins  the Poisson model with the margins plot of x1 and its table of
#            plotted values, every other option at its default.

example_poissonreg <- function(data) list(
  poisson = rm_example("poissonreg", data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                       exposure = "months_observed", freqTable = TRUE),
  zip = rm_example("poissonreg", data, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                   exposure = "months_observed", zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"),
  margins = rm_example("poissonreg", data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                       exposure = "months_observed", marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
)
