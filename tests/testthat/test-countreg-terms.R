# test-countreg-terms.R
#
# Poisson and negative binomial regression with terms (INTERACTIONS_SPEC.md,
# Sections 3.2 to 3.9 and 4; phase X4) against pipeline 80's references:
# Stata (stata_terms_count.dta) and R (r_terms_count.rds), under CONVENTIONS
# 7's decision rule (helper-terms.R). Poisson and NB2 with exposure(months);
# the main model under oim, robust, cluster, pw_robust and pw_cluster, with
# every block the references hold (as test-binreg-terms.R: coefficients, NB2's
# ln alpha with them, the incidence-rate ratios with NB2's ln alpha and alpha,
# the margins on the expected count with the exposure averaged at the means
# (CD10), conditional effects, differences, the turning point of x3, the
# tests of each term and each variable, likelihood ratio under oim and Wald
# otherwise); Poisson on a non-integer outcome (model poisson_ni, oim and
# robust: pseudo-maximum likelihood, decisions 7 and 7a); and the edge cases
# of Section 12, T03's blank margins checked against Stata's estimability
# flags.

ct_data <- function() terms_read_data("count", factors = "g50")
ct_cases <- function(model, spec) {
  if (model == "poisson_ni") return(if (spec == "main") c("oim", "robust") else character(0))
  tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))
}
ct_tnames <- list(lnalpha = "/lnalpha")

ct_run <- function(d, model, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  fit <- countreg_fit(d, if (model == "poisson_ni") "ynonint" else "ycnt", a$covs, a$factors, exposure = "months",
                      model = if (model == "nb2") "nb2" else "poisson", seType = se,
                      cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w",
                      modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = a$turningPoints,
                      termTests = a$termTests, varTests = a$varTests)
  terms_rows_env$out <- list()
  terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "z", ct_tnames)
  if (model == "nb2") {
    la <- fit$dispersion[fit$dispersion$key == "lnalpha", ]
    terms_put("coef", "", "/lnalpha", "", "b", la$estimate)
    terms_put("coef", "", "/lnalpha", "", "se", la$se)
  }
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  terms_put_coefs("ratio", fit$irr, NULL, codes, "z")
  if (model == "nb2") {
    for (k in c("lnalpha", "alpha")) {
      r <- fit$dispersion[fit$dispersion$key == k, ]
      nm <- if (k == "lnalpha") "/lnalpha" else "alpha"
      terms_put("ratio", "", nm, "", "b", r$estimate)
      terms_put("ratio", "", nm, "", "se", r$se)
    }
  }
  blank <- tt_put_effects(fit, spec, codes)
  list(rows = terms_collect("count", model, case, spec), blank = blank, fit = fit)
}

for (model in c("poisson", "nb2", "poisson_ni")) {
  for (spec in c("main", names(tt_edges))) {
    if (length(ct_cases(model, spec)) == 0) next
    test_that(paste("count regression with terms matches pipeline 80:", model, spec), {
      d <- ct_data()
      for (case in ct_cases(model, spec)) {
        r <- ct_run(d, model, case, spec)
        tt_expect_case(r, "stata_terms_count.dta", "r_terms_count.rds", model, case, spec)
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
        if (spec == "main") {
          expect_true("ratio_product" %in% note_codes(r$fit))
          expect_identical(unique(r$fit$term_tests$type), if (case == "oim") "LR" else "Wald")
          expect_identical("dep_not_integer" %in% note_codes(r$fit), model == "poisson_ni")
        }
      }
    })
  }
}
