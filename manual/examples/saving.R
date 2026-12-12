# examples/saving.R: the worked example of Chapter 20 (Saving values to the
# spreadsheet) (MANUAL_SPEC.md, Section 5). The code is written once, as the
# text the chapter shows, and the chapter runs that same text, so that what
# is shown is what ran; the test suite runs it too
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated OLS data (data/sim_ols.omv), as `d`: Linear Regression's
# estimator, y on x1, x2 and f1 with robust (HC1) standard errors, its
# fitted values and residuals written back to the rows they belong to, with
# two values of x1 set to missing to show the rows left empty.

saving_code <- 'd$x1[c(3, 10)] <- NA
fit <- raidermetrics::ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1")
d$pred <- NA_real_
d$resid <- NA_real_
d$pred[fit$positions] <- fit$fitted
d$resid[fit$positions] <- fit$residuals'

# Runs the code on a copy of the data and returns the copy with its two new
# columns, and the fit
example_saving <- function(data) {
  env <- new.env()
  env$d <- data
  eval(parse(text = saving_code), envir = env)
  list(d = env$d, fit = env$fit)
}
