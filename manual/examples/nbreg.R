# examples/nbreg.R: the worked example of Chapter 10 (Negative Binomial
# Regression) (MANUAL_SPEC.md, Section 5). Each call is written once, here;
# the chapter sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated late payments (data/sim_count.omv): a count on x1, x2 and f1,
# with the exposure months_observed and the default model-based standard
# errors; the outcome summary, the incidence-rate ratios, the dispersion,
# the overdispersion test and the average marginal effects are on by
# default.
#   nb       the negative binomial model of late_payments, with the score
#            test for zero inflation ticked and x1, x2, w and f1 as its
#            inflation predictors (Zero-inflated model unticked);
#   score    the same model and score test for late_payments_zi;
#   zinb     the zero-inflated negative binomial model of late_payments_zi,
#            with x2 and f1 in the inflation equation and the logit
#            inflation link, every other option at its default;
#   margins  the model of late_payments with the margins plot of x1 and its
#            table of plotted values, every other option at its default.

example_nbreg <- function(data) list(
  nb = rm_example("nbreg", data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                  exposure = "months_observed", ziScore = TRUE, inflCovs = c("x1", "x2", "w"), inflFactors = "f1"),
  score = rm_example("nbreg", data, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                     exposure = "months_observed", ziScore = TRUE, inflCovs = c("x1", "x2", "w"), inflFactors = "f1"),
  zinb = rm_example("nbreg", data, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                    exposure = "months_observed", zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"),
  margins = rm_example("nbreg", data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                       exposure = "months_observed", marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
)
