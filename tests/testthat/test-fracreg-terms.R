# test-fracreg-terms.R
#
# Fractional Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to
# 3.9 and 4; phase X4) against pipeline 79's references: Stata
# (stata_terms_fracreg.dta) and R (r_terms_fracreg.rds), under CONVENTIONS
# 7's decision rule (helper-terms.R). Logit and probit; the main model under
# oim (the model-based SEs), robust, cluster, pw_robust and pw_cluster, with
# every block the references hold (as test-binreg-terms.R; the tests of
# model terms are Wald under every SE type, Section 3.9); and the edge cases
# of Section 12, with T03's blank margins checked against Stata's
# estimability flags.

ft_data <- function() terms_read_data("fractional", factors = "g50")
ft_cases <- function(spec) tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))

ft_run <- function(d, link, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  fit <- fracreg_fit(d, "yfrac", a$covs, a$factors, link = link, seType = se,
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
  list(rows = terms_collect("fractional", link, case, spec), blank = blank, fit = fit)
}

for (link in c("logit", "probit")) {
  for (spec in c("main", names(tt_edges))) {
    test_that(paste("fractional regression with terms matches pipeline 79:", link, spec), {
      d <- ft_data()
      for (case in ft_cases(spec)) {
        r <- ft_run(d, link, case, spec)
        tt_expect_case(r, "stata_terms_fracreg.dta", "r_terms_fracreg.rds", link, case, spec)
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
        if (spec == "main") {
          expect_identical(unique(r$fit$term_tests$type), "Wald")
          expect_identical("ratio_product" %in% note_codes(r$fit), link == "logit")
        }
      }
    })
  }
}
