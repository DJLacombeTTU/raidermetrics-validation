# test-parity-pweights.R
#
# Section 8 tests 1 and 2 (PILOT_SPEC.md): with probability weights, parity
# with the Stata references (stata_ols_pw_<se>.dta, from
# 08_stata_pweight_reference.do) and with the independent R references
# (r_ols_pw_<se>.rds, lm() and sandwich, from 09_r_pweight_reference.R) for
# HC1 and CR1, under the Section 3 decision rules, sum_w included. No test
# here may be skipped.

d <- read_sim_pw()

pw_fit <- function(d, se, ...) {
  ols_fit(d, "y", c("x1", "x2"), "f1", seType = se,
          cluster = if (se == "cluster") "cluster_id", weights = "w", ...)
}

for (se in c("hc1", "cluster")) {
  test_that(paste("weighted ols_fit matches Stata:", se), {
    fit <- pw_fit(d, se)
    ref <- read_stata_ref(paste0("pw_", se))
    expect_true("sum_w" %in% names(ref$scalars))
    expect_matches_reference(fit, ref, paste("Stata pw", se))
  })

  test_that(paste("weighted ols_fit matches the R reference:", se), {
    fit <- pw_fit(d, se)
    ref <- read_r_ref(paste0("pw_", se))
    expect_true("sum_w" %in% names(ref$scalars))
    expect_matches_reference(fit, ref, paste("R pw", se))
  })
}

test_that("a weighted fit reports its weights and no dropped rows", {
  fit <- pw_fit(d, "hc1")
  expect_true(fit$fit$weighted)
  expect_identical(fit$fit$n, 2000L)
  expect_identical(fit$fit$n_negative_weights, 0L)
  expect_identical(fit$fit$n_zero_weights, 0L)
  expect_identical(note_codes(fit), character(0))
  expect_equal(fit$residuals, d$y - fit$fitted)
})

test_that("an unweighted fit reports weighted = FALSE and sum_w missing", {
  fit <- baseline_fit(d, "hc1")
  expect_false(fit$fit$weighted)
  expect_true(is.na(fit$fit$sum_w))
  expect_identical(fit$fit$n_negative_weights, 0L)
  expect_identical(fit$fit$n_zero_weights, 0L)
})
