# examples/margins.R: the worked examples of Chapter 16 (Margins, marginal
# effects and elasticities) (MANUAL_SPEC.md, Section 5). Each call is written
# once, here; the chapter sources this file, and the test suite runs the
# same calls (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated binary data (data/sim_binary.omv): ybin_f on x1, x2 and f1, the
# logit link, model-based standard errors and the default event level, as in
# Chapter 5, and
#   main         the main-effects model with every summary of an effect: the
#                average marginal effects (on by default), the marginal
#                effects at the means, the predictive margins, the
#                conditional effects of x1 at the default values of x2 with
#                their differences, the three elasticities averaged over the
#                rows, and the effect plot of x1 across x2 with its table;
#   means        the same model's elasticities at the means;
#   interaction  the model with the product x1 × x2, and the conditional
#                effects of x1 at x2 = -1, 0 and 1 with their differences
#                (the screenshots margins-section and margins-conditional).
# eventLevel = NULL is passed as syntax mode writes it: the R function has no
# default for it.

example_margins <- function(data) {
  base <- list(dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"), factors = "f1")
  run <- function(...) do.call(rm_example, c(list("binreg", data), base, list(...)))
  cme <- list(cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeDiff = TRUE)
  list(
    main = do.call(run, c(list(mem = TRUE, predMargins = TRUE), cme,
                          list(eyex = TRUE, dyex = TRUE, eydx = TRUE, effectPlot = TRUE, epTable = TRUE))),
    means = run(eyex = TRUE, dyex = TRUE, eydx = TRUE, elasAt = "means"),
    interaction = do.call(run, c(list(modelTerms = jmvcore::decomposeFormula(~ x1 + x2 + f1 + x1:x2)), cme,
                                 list(cmeValues = "-1 0 1")))
  )
}
