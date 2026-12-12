# examples/binreg.R: the worked example of Chapter 5 (Binary Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated binary data (data/sim_binary.omv): ybin_f on x1, x2 and f1, with
# model-based standard errors, the default event level and the average
# marginal effects that are on by default, and
#   logit    the logit link, with the odds ratios, the classification table
#            at the default cutoff and the area under the ROC curve ticked;
#   probit   the probit link, every other option at its default, for
#            comparison;
#   margins  the logit link with the margins plot of x1 and its table of
#            plotted values, the model of the screenshot plots-margins
#            (shots.yaml), every other option at its default.
# eventLevel = NULL is passed as syntax mode writes it: the R function has
# no default for it.

example_binreg <- function(data) list(
  logit = rm_example("binreg", data, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"),
                     factors = "f1", oddsRatios = TRUE, classTable = TRUE, auc = TRUE),
  probit = rm_example("binreg", data, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"),
                      factors = "f1", link = "probit"),
  margins = rm_example("binreg", data, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"),
                       factors = "f1", marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
)
