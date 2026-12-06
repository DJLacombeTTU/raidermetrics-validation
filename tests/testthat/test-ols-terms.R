# test-ols-terms.R
#
# Linear Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9
# and 4; phase X4) against pipeline 75's references: Stata
# (stata_terms_ols.dta) and R (r_terms_ols.rds), under CONVENTIONS 7's
# decision rule (helper-terms.R). The main model on y under the classical,
# HC1, HC3 and clustered SEs, and HC1 and clustered with [pweight = w]:
# coefficients and their variance, N, N_clust and df_r, the AME, MEM and
# predictive margins (new in Linear Regression, OD-7) with t on the
# residual df, conditional effects (exact: b1 + b1z z0 plus the other terms
# containing the focal variable, averaged), differences, the turning point of
# x3, the tests of each term and each variable as Wald F on (q, df_r); and
# the edge cases of Section 12, T03's blanks against Stata's flags.

lm_data <- function() terms_read_data("ols", factors = "g50")
lm_cases <- function(spec) tt_cases(spec, c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster"),
                                    c("classical", "cluster"), c("pw_hc1", "pw_cluster"))

lm_run <- function(d, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  main <- spec == "main"
  fit <- ols_fit(d, "y", a$covs, a$factors, seType = se, cluster = if (se == "cluster") "cluster_id",
                 weights = if (startsWith(case, "pw_")) "w", modelTerms = a$modelTerms,
                 ame = TRUE, mem = main, predMargins = main || spec == "t03", cme = a$cme, cmeDiff = a$cmeDiff,
                 turningPoints = a$turningPoints, termTests = a$termTests, varTests = a$varTests)
  terms_rows_env$out <- list()
  terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "t")
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "df_r", fit$fit$df_r)
  blank <- tt_put_effects(fit, spec, codes, stat_col = "t", pm = main)
  if (spec == "t03") {
    p <- fit$pred_margins[fit$pred_margins$variable == "f1", ]
    ids <- p$key[!p$omitted]
    blank <- rbind(blank, terms_put_margins("pm_f1", p, fit$pm_vcov[ids, ids, drop = FALSE], codes, "t"))
  }
  list(rows = terms_collect("linear", "ols", case, spec), blank = blank, fit = fit)
}

for (spec in c("main", names(tt_edges))) {
  test_that(paste("linear regression with terms matches pipeline 75:", spec), {
    d <- lm_data()
    for (case in lm_cases(spec)) {
      r <- lm_run(d, case, spec)
      tt_expect_case(r, "stata_terms_ols.dta", "r_terms_ols.rds", "ols", case, spec)
      if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
      if (spec == "main") expect_identical(unique(r$fit$term_tests$type), "F")
    }
  })
}

test_that("linear regression: a conditional effect with x1 and x1 z only is b1 + b1z z0 exactly", {
  d <- lm_data()
  fit <- ols_fit(d, "y", c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2")),
                 cme = list(focal = "x1", moderator = "x2", values = c(-1, 0, 2)))
  b <- setNames(fit$coefs$estimate, fit$coefs$key)
  expect_equal(fit$cme$estimate, b[["cov:x1"]] + b[[term_key_prod("cov:x1", "cov:x2")]] * c(-1, 0, 2), tolerance = 1e-12)
})

test_that("linear regression without the new options returns 1.0.0's elements", {
  d <- lm_data()
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1")
  # 1.4.0 adds positions (IMPROVEMENTS_SPEC.md, Section 3.5, rows ii and ii-6)
  expect_identical(names(fit), c("coefs", "fit", "vcov", "fitted", "residuals", "notes", "positions"))
})
