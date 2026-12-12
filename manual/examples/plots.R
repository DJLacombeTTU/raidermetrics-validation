# examples/plots.R: the worked examples of Chapter 19 (Plots) (MANUAL_SPEC.md,
# Section 5). Each call is written once, here; the chapter sources this
# file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated binary data (data/sim_binary.omv): the logit of ybin_f on x1, x2
# and f1, model-based standard errors and the default event level, with the
# tables of plotted values ticked, and
#   average      the margins plot of x1, the other variables averaged over
#                the rows (the screenshot plots-margins);
#   means        the same plot at the means of the other variables;
#   effect       the effect plot of x1 across x2 in the model without a
#                product;
#   interaction  the effect plot of x1 across x2 with the product x1 × x2 in
#                the model (the screenshot plots-effect).
# eventLevel = NULL is passed as syntax mode writes it.

example_plots <- function(data) {
  run <- function(...) rm_example("binreg", data, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"),
                                  factors = "f1", ...)
  list(
    average = run(marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE),
    means = run(marginsPlot = TRUE, mpVar = "x1", mpAt = "means", mpTable = TRUE),
    effect = run(cmeFocal = "x1", cmeModerator = "x2", effectPlot = TRUE, epTable = TRUE),
    interaction = run(modelTerms = jmvcore::decomposeFormula(~ x1 + x2 + f1 + x1:x2), cmeFocal = "x1",
                      cmeModerator = "x2", effectPlot = TRUE, epTable = TRUE)
  )
}
