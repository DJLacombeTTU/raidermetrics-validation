# test-sktest-underflow.R
#
# The skewness and kurtosis test of Linear Regression (ols_diag_sktest(),
# R/ols_diag.R) where a probability falls below 2.2251e-308, the smallest
# normal double: PATCH_1_4_1_SPEC.md Section 5.4 (D-SK; the owner's decision
# Q2-P2, with (c), 2026-12-05), also recorded in DIAGNOSTICS_SPEC.md
# Section 3.5. In two bands Stata 19's sktest differs from the module:
#   - the adjusted chi2 and its p, for 1416.79 < K2 <= 1489.05: Stata shows
#     "." for both, the module gives numbers;
#   - a single p-value (skewness or kurtosis), for 37.52 < |Z| <= 38.46:
#     Stata gives 0, the module a subnormal number.
# The cause is Stata's arithmetic: its exp() and normal() return 0 below
# 2.2251e-308, and invnormal(0) is missing. The module's values are kept
# deliberately where Stata's arithmetic gives 0 or missing: they are the
# mathematically correct ones, and 1.4.0 gave the same cells and blanks.
# This file fixes that behavior.
#
# The inputs are Q2's three residual vectors, e the residuals of lm(y ~ x)
# with x ~ N(0, 1), stored at 17 significant digits in
# fixtures/sktest_underflow_residuals.csv (copied from Q2's files, not
# regenerated from a seed):
#   kurt_sub:  y normal with y[1] = 1000 and y[2] = -1000, n = 2,600, seed 1
#              (p_kurt subnormal; chi2 and p numbers)
#   kurt_zero: the same at n = 3,000 (p_kurt exactly 0; chi2 and p blank)
#   skew_sub:  y exponential, n = 5,500, seed 3 (p_skew subnormal; chi2 and
#              p blank)
# The expected values are those 1.4.0 and 1.4.1 gave in Q2
# (jamovi_dev\reports\2026-12-05_1344_Q2.md, Part 2). The two versions
# differ only in the last digits; each is compared under the decision rule
# (parity_ok(), helper-references.R), p-values under its p-value rule.

sk_underflow_e <- function(case) {
  d <- utils::read.csv(testthat::test_path("fixtures", "sktest_underflow_residuals.csv"),
                       colClasses = c("character", "numeric"))
  d$e[d$case == case]
}

# Q2's recorded values, by version: p_skew, p_kurt, chi2, p (NA for a blank)
sk_underflow_recorded <- list(
  kurt_sub = list(
    `1.4.0` = c(p_skew = 0.88107073832515348, p_kurt = 7.1384649942917083e-316,
                chi2 = 1127.1097620383953, p = 1.7833021111917473e-245),
    `1.4.1` = c(p_skew = 0.88107073832515292, p_kurt = 7.1384649942917083e-316,
                chi2 = 1127.1097620383953, p = 1.7833021111916719e-245)),
  kurt_zero = list(
    `1.4.0` = c(p_skew = 0.9067314018566508, p_kurt = 0, chi2 = NA, p = NA),
    `1.4.1` = c(p_skew = 0.90673140185664969, p_kurt = 0, chi2 = NA, p = NA)),
  skew_sub = list(
    `1.4.0` = c(p_skew = 1.0454429066000777e-320, p_kurt = 1.5793811873290753e-120,
                chi2 = NA, p = NA),
    `1.4.1` = c(p_skew = 1.0454429066000777e-320, p_kurt = 1.5793811873290753e-120,
                chi2 = NA, p = NA))
)

# Every recorded cell, against both versions' values, by the decision rule
expect_sk_recorded <- function(r, case) {
  got <- c(p_skew = r$p_skew, p_kurt = r$p_kurt, chi2 = r$chi2, p = r$p)
  for (v in names(sk_underflow_recorded[[case]])) {
    rec <- sk_underflow_recorded[[case]][[v]]
    expect_parity(got["chi2"], rec["chi2"], paste(case, "chi2 against", v))
    pn <- c("p_skew", "p_kurt", "p")
    expect_parity(got[pn], rec[pn], paste(case, "p-values against", v), p_rule = TRUE)
  }
}

test_that("the fixture holds Q2's three residual vectors whole", {
  expect_length(sk_underflow_e("kurt_sub"), 2600)
  expect_length(sk_underflow_e("kurt_zero"), 3000)
  expect_length(sk_underflow_e("skew_sub"), 5500)
  for (cs in c("kurt_sub", "kurt_zero", "skew_sub")) {
    expect_false(anyNA(sk_underflow_e(cs)), label = paste(cs, "has no missing value"))
  }
})

test_that("kurt_sub: a subnormal kurtosis p-value, and the adjusted chi2 and p kept", {
  r <- raidermetrics:::ols_diag_sktest(sk_underflow_e("kurt_sub"))
  expect_identical(r$df, 2L)
  # Stata gives 0 for p_kurt and "." for chi2 and p (Section 5.4)
  expect_gt(r$p_kurt, 0)
  expect_lt(r$p_kurt, 1e-300)
  expect_true(is.finite(r$chi2))
  expect_true(is.finite(r$p) && r$p > 0)
  expect_sk_recorded(r, "kurt_sub")
})

test_that("kurt_zero: a kurtosis p-value of exactly 0, and chi2 and p blank", {
  r <- raidermetrics:::ols_diag_sktest(sk_underflow_e("kurt_zero"))
  expect_identical(r$df, 2L)
  expect_identical(r$p_kurt, 0)
  expect_true(is.na(r$chi2))
  expect_true(is.na(r$p))
  expect_sk_recorded(r, "kurt_zero")
})

test_that("skew_sub: a subnormal skewness p-value, and chi2 and p blank", {
  r <- raidermetrics:::ols_diag_sktest(sk_underflow_e("skew_sub"))
  expect_identical(r$df, 2L)
  # Stata gives 0 for p_skew (Section 5.4)
  expect_gt(r$p_skew, 0)
  expect_lt(r$p_skew, 1e-300)
  expect_true(is.na(r$chi2))
  expect_true(is.na(r$p))
  expect_sk_recorded(r, "skew_sub")
})
