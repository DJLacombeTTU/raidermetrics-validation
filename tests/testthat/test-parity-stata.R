# test-parity-stata.R
#
# Test 1 (PILOT_SPEC.md, Section 4): parity with the Stata references in
# validation/reference/ for all four SE types and the intercept-only fit,
# under the Section 3 decision rules. No test here may be skipped.

d <- read_sim()

for (se in c("classical", "hc1", "hc3", "cluster")) {
  test_that(paste("ols_fit matches Stata:", se), {
    fit <- baseline_fit(d, se)
    expect_matches_reference(fit, read_stata_ref(se), paste("Stata", se))
  })
}

test_that("ols_fit matches Stata: intercept only, including F = 0 on (0, n - 1) with p missing", {
  fit <- ols_fit(d, "y", seType = "classical")
  ref <- read_stata_ref("interceptonly")
  expect_matches_reference(fit, ref, "Stata interceptonly")
  expect_identical(fit$fit$F, 0)
  expect_identical(fit$fit$F_df1, 0L)
  expect_equal(fit$fit$F_df2, 1999)
  expect_true(is.na(fit$fit$F_p))
  expect_true("no_slopes" %in% note_codes(fit))
})
