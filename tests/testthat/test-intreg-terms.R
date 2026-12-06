# test-intreg-terms.R
#
# Interval Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9
# and 4; phase X4) against pipeline 83's references: Stata
# (stata_terms_intreg.dta, limml's estimates in (b, ln sigma), the margins in
# Mata from the analytic formulas) and R (r_terms_intreg.rds), under
# CONVENTIONS 7's decision rule (helper-terms.R). The bounds ylo and yhi of
# sim_terms_interval (a missing bound open, equal bounds a point), every SE
# type and weights; the statistics xb and, at the limits 0 and 4, pr, e and
# ystar, each a scale of every margins block (AME, MEM, the predictive
# margins of f1 and f2, conditional effects, differences); the turning point
# of x3; the tests of each term and each variable (LR under oim, Wald
# otherwise); and the edge cases of Section 12, T03's blanks against Stata's
# flags.

it_data <- function() terms_read_data("interval", factors = "g50")
it_cases <- function(spec) tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))

it_run <- function(d, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  fit <- limreg_fit(d, NULL, a$covs, a$factors, model = "interval", lowerBound = "ylo", upperBound = "yhi",
                    lower = 0, upper = 4, seType = se, cluster = if (se == "cluster") "cluster_id",
                    weights = if (startsWith(case, "pw_")) "w",
                    modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = a$turningPoints,
                    termTests = a$termTests, varTests = a$varTests, predMargins = spec %in% c("main", "t03"))
  terms_rows_env$out <- list()
  blank <- tt_put_limreg(fit, "yy", codes, spec, se)
  list(rows = terms_collect("interval", "intreg", case, spec), blank = blank, fit = fit)
}

for (spec in c("main", names(tt_edges))) {
  test_that(paste("interval regression with terms matches pipeline 83:", spec), {
    d <- it_data()
    for (case in it_cases(spec)) {
      r <- it_run(d, case, spec)
      tt_expect_case(r, "stata_terms_intreg.dta", "r_terms_intreg.rds", "intreg", case, spec)
      if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
      if (spec == "main") expect_identical(unique(r$fit$term_tests$type), if (case == "oim") "LR" else "Wald")
    }
  })
}
