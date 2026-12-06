# test-binreg-terms.R
#
# Binary Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9
# and 4; phase X4) against pipeline 76's references: Stata
# (stata_terms_binreg.dta) and R (r_terms_binreg.rds), under CONVENTIONS 7's
# decision rule (helper-terms.R). Logit and probit; the main model (every
# term kind) under oim, robust, cluster, pw_robust and pw_cluster, with every
# block the references hold: coefficients and their variance, the fit's N,
# N_clust and ll, the odds ratios (logit), AME, MEM and the means, the
# predictive margins of f1 and f2, conditional effects at the default
# values, at user values, with a two-valued and a factor moderator, a factor
# focal variable at a factor and a covariate moderator, their differences,
# the turning point of x3, the tests of each term and each variable
# (likelihood ratio under oim, Wald otherwise); and the edge cases T01,
# T01f, T02, T03, T05, T06, T07, T08, T12 and T24 of Section 12, with T03's
# blank margins checked against Stata's estimability flags.

bt_data <- function() terms_read_data("binary", factors = "g50")
bt_cases <- function(spec) tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))

# One case: the estimator's rows in the long form, and its blank items
bt_run <- function(d, link, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  fit <- binreg_fit(d, "ybin", a$covs, a$factors, link = link, seType = se,
                    cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w",
                    modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = a$turningPoints,
                    termTests = a$termTests, varTests = a$varTests)
  terms_rows_env$out <- list()
  terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "z")
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  if (link == "logit") terms_put_coefs("ratio", fit$odds_ratios, NULL, codes, "z")
  blank <- tt_put_effects(fit, spec, codes)
  list(rows = terms_collect("binary", link, case, spec), blank = blank, fit = fit)
}

for (link in c("logit", "probit")) {
  for (spec in c("main", names(tt_edges))) {
    test_that(paste("binary regression with terms matches pipeline 76:", link, spec), {
      d <- bt_data()
      for (case in bt_cases(spec)) {
        r <- bt_run(d, link, case, spec)
        tt_expect_case(r, "stata_terms_binreg.dta", "r_terms_binreg.rds", link, case, spec)
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
        if (spec == "t01") expect_true("hierarchy" %in% note_codes(r$fit))
        if (spec == "t02") expect_true("collinear_omitted" %in% note_codes(r$fit))
        if (spec == "main") {
          expect_identical("ratio_product" %in% note_codes(r$fit), link == "logit")
          expect_false("effect_not_identified" %in% note_codes(r$fit))
        }
      }
    })
  }
}
