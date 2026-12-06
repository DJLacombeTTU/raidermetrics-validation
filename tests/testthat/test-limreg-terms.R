# test-limreg-terms.R
#
# Tobit and truncated regression with terms (INTERACTIONS_SPEC.md, Sections
# 3.2 to 3.9 and 4; phase X4) against pipeline 82's references: Stata
# (stata_terms_limreg.dta, the estimates of its limml in (b, ln sigma), the
# margins in Mata from the analytic formulas) and R (r_terms_limreg.rds),
# under CONVENTIONS 7's decision rule (helper-terms.R). The Tobit on ycens
# with limits 0 and 4 (cases two_*), the lower limit only (lower_oim) and the
# upper only (upper_oim); the truncated model on ytr, truncated below at 0;
# every SE type and weights. Each statistic the analysis offers is a scale
# (eq): xb, pr, e and ystar for the Tobit, xb, pr and e for the truncated
# model, with AME, MEM, the predictive margins of f1 and f2 (predMargins),
# conditional effects and differences on each; the turning point of x3 (one,
# on the index: every statistic shares it, Section 3.8); the tests of each
# term and each variable (LR under oim without weights, Wald otherwise); and
# the edge cases of Section 12, T03's blanks against Stata's flags.

lt_data <- function() terms_read_data("tobit", factors = "g50")
lt_cases <- function(model, spec) {
  if (model == "tobit") tt_cases(spec, c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
                                 c("two_oim", "two_cluster"), c("two_pw_robust", "two_pw_cluster"))
  else tt_cases(spec, c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster"),
                c("lower_oim", "lower_cluster"), c("lower_pw_robust", "lower_pw_cluster"))
}

lt_run <- function(d, model, case, spec) {
  lim <- sub("_.*$", "", case)
  rest <- sub("^[a-z]+_", "", case)
  se <- sub("pw_", "", rest)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  dep <- if (model == "tobit") "ycens" else "ytr"
  fit <- limreg_fit(d, dep, a$covs, a$factors, model = model, lower = if (lim != "upper") 0,
                    upper = if (model == "tobit" && lim != "lower") 4, seType = se,
                    cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(rest, "pw_")) "w",
                    modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = a$turningPoints,
                    termTests = a$termTests, varTests = a$varTests, predMargins = spec %in% c("main", "t03"))
  terms_rows_env$out <- list()
  blank <- tt_put_limreg(fit, dep, codes, spec, se)
  list(rows = terms_collect("limreg", model, case, spec), blank = blank, fit = fit)
}

for (model in c("tobit", "truncated")) {
  for (spec in c("main", names(tt_edges))) {
    test_that(paste("Tobit and truncated regression with terms match pipeline 82:", model, spec), {
      d <- lt_data()
      for (case in lt_cases(model, spec)) {
        r <- lt_run(d, model, case, spec)
        tt_expect_case(r, "stata_terms_limreg.dta", "r_terms_limreg.rds", model, case, spec)
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
        if (spec == "main") expect_identical(unique(r$fit$term_tests$type), if (case == "two_oim" || case == "lower_oim" || case == "upper_oim") "LR" else "Wald")
      }
    })
  }
}
