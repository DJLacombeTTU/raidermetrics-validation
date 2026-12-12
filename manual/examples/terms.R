# examples/terms.R: the worked examples of Chapter 15 (Interactions,
# squares, logs and IHS) (MANUAL_SPEC.md, Section 5). Each call is written
# once, here; the chapter sources this file, and the test suite runs the
# same calls (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated OLS data (data/sim_ols.omv): y on x1, x2 and f1 with the default
# robust (HC1) standard errors, and
#   interaction  the product x1 × f1 (the screenshot terms-interaction);
#   square       the square of x2, with the average marginal effects and the
#                turning point (the screenshot terms-square);
#   ihs          x1 entered as its inverse hyperbolic sine, with the average
#                marginal effects (the screenshot terms-transformations);
#   ihs_outcome  the outcome entered as its inverse hyperbolic sine, with its
#                Elasticities and Units Check tables (terms-units-check).
# The log of x1 is refused (log_domain), since x1 has values at or below 0:
# terms_log_message() returns the message the analysis stops with.
# A model term list is given as jmvcore's decomposed form of the formula
# syntax mode writes, which both the analysis function and its options take.

example_terms <- function(data) {
  base <- list(dep = "y", covs = c("x1", "x2"), factors = "f1")
  run <- function(...) do.call(rm_example, c(list("ols", data), base, list(...)))
  list(
    interaction = run(modelTerms = jmvcore::decomposeFormula(~ x1 + x2 + f1 + x1:f1)),
    square = run(modelTerms = jmvcore::decomposeFormula(~ x1 + x2 + f1 + I(x2^2)), ame = TRUE,
                 turningPoints = TRUE),
    ihs = run(transforms = list(list(var = "x1", fn = "ihs"), list(var = "x2", fn = "none")), ame = TRUE),
    ihs_outcome = run(depTransform = "ihs")
  )
}

terms_log_message <- function(data) {
  out <- tryCatch(raidermetrics::ols(data = data, dep = "y", covs = c("x1", "x2"), factors = "f1",
                                     transforms = list(list(var = "x1", fn = "log"), list(var = "x2", fn = "none"))),
                  error = function(e) conditionMessage(e))
  if (!is.character(out)) stop("The log of x1 was expected to stop the analysis.")
  out
}
