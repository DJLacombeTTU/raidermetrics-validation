# test-parity-r.R
#
# Test 2 (PILOT_SPEC.md, Section 4): parity with the independent R references
# (lm() and sandwich) in validation/reference/ for all four SE types and the
# intercept-only fit, under the Section 3 decision rules. The R reference
# stores the intercept-only F as missing, so that one value is checked against
# Stata only (test-parity-stata.R). No test here may be skipped.

d <- read_sim()

for (se in c("classical", "hc1", "hc3", "cluster")) {
  test_that(paste("ols_fit matches the R reference:", se), {
    fit <- baseline_fit(d, se)
    expect_matches_reference(fit, read_r_ref(se), paste("R", se))
  })
}

test_that("ols_fit matches the R reference: intercept only (F excluded)", {
  fit <- ols_fit(d, "y", seType = "classical")
  ref <- read_r_ref("interceptonly")
  expect_matches_reference(fit, ref, "R interceptonly", scalars = setdiff(names(ref$scalars), "F"))
})
