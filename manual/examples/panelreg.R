# examples/panelreg.R: the worked example of Chapter 14 (Panel Regression)
# (MANUAL_SPEC.md, Section 5). Each call is written once, here; the chapter
# sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated household panel (data/sim_panel.omv, 150 households, 2019 to
# 2024, balanced) and its unbalanced version (data/sim_panel_unbal.omv):
# savings_pct on income_k, debt_ratio, educ_yrs, employment and region, unit
# household, time year, with the default cluster-robust standard errors; the
# panel summary, the variance components and the specification tests are on
# by default.
#   fe       fixed effects (the default estimator), with the Hausman test,
#            which under cluster-robust standard errors is the Mundlak test
#            (robust Hausman);
#   re       random effects, with the Hausman test;
#   unbal    fixed effects on the unbalanced panel, every other option at
#            its default;
#   serial   fixed effects of savings_pct on income_k and debt_ratio alone,
#            with Wooldridge's test for serial correlation: the model that
#            the test's committed reference covers;
#   margins  fixed effects with the margins plot of income_k and its table
#            of plotted values, every other option at its default.

example_panelreg <- function(data, unbal) {
  model <- list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio", "educ_yrs"),
                factors = c("employment", "region"))
  run <- function(d, ...) do.call(rm_example, c(list("panelreg", d), model, list(...)))
  list(
    fe = run(data, hausman = TRUE),
    re = run(data, estimator = "re", hausman = TRUE),
    unbal = run(unbal),
    serial = rm_example("panelreg", data, dep = "savings_pct", unit = "household", time = "year",
                        covs = c("income_k", "debt_ratio"), serialTest = TRUE),
    margins = run(data, marginsPlot = TRUE, mpVar = "income_k", mpTable = TRUE)
  )
}
