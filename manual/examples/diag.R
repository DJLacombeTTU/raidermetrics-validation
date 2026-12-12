# examples/diag.R: the worked examples of Chapter 18 (Diagnostics)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated OLS data (data/sim_ols.omv): y on x1, x2 and f1 with classical
# standard errors (the setting the references cover; the tests' values do
# not depend on the standard errors), and
#   ols      Breusch-Pagan on the fitted values, White's test, the variance
#            inflation factors, RESET and the two normality tests;
#   ols_rhs  Breusch-Pagan on the predictors.
# Simulated binary data (data/sim_binary.omv): the logit of ybin_f on x1, x2
# and f1, model-based standard errors, with
#   binreg   the area under the ROC curve, Hosmer-Lemeshow with 10 groups and
#            the link test (the screenshot diagnostics-section has the last
#            two).

example_diag <- function(d_ols, d_bin) {
  ols <- function(...) rm_example("ols", d_ols, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "classical", ...)
  list(
    ols = ols(bpTest = TRUE, whiteTest = TRUE, vif = TRUE, reset = TRUE, normTests = TRUE),
    ols_rhs = ols(bpTest = TRUE, bpVars = "rhs"),
    binreg = rm_example("binreg", d_bin, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"), factors = "f1",
                        rocArea = TRUE, hlTest = TRUE, linkTest = TRUE)
  )
}
