# test-mnreg-terms.R
#
# Multinomial Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to
# 3.9 and 4; phase X4) against pipeline 78's references: Stata
# (stata_terms_mnreg.dta; the multinomial probit's margins in Mata from the
# analytic derivatives, X1-F) and R (r_terms_mnreg.rds), under CONVENTIONS
# 7's decision rule (helper-terms.R). The multinomial logit and probit on
# ymn, base outcome 1, under oim, robust, cluster, pw_robust and pw_cluster:
# the coefficients of every non-base equation (product columns in every
# equation), the relative-risk ratios (logit), AME, MEM and predictive
# margins for each outcome (eq out1 .. out3), conditional effects and
# differences, the Tests of Each Predictor Across Outcomes by term (each
# term's columns in every equation) and the tests of each variable (table 2);
# no turning point (decision 10). The edge cases of Section 12, T03's blanks
# against Stata's flags.

mt_data <- function() terms_read_data("multinomial", factors = "g50")
mt_cases <- function(spec) tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))

# A margins table of several outcomes as blocks with eq out<j>
mt_put_margins <- function(block, tab, V, codes, J) {
  blank <- NULL
  for (j in seq_len(J)) {
    t <- tab[tab$outcome == j, ]
    t$key <- t$term_key
    ids <- rownames(V)[startsWith(rownames(V), paste0("out:", j, ":")) & sub("^out:[0-9]+:", "", rownames(V)) %in% t$term_key]
    Vj <- V[ids, ids, drop = FALSE]
    dimnames(Vj) <- list(sub("^out:[0-9]+:", "", ids), sub("^out:[0-9]+:", "", ids))
    blank <- rbind(blank, terms_put_margins(block, t, Vj, codes, "z", paste0("out", j)))
  }
  blank
}

# A test table's key as the reference's name: factor:<v> -> i.<v>
mt_test_names <- function(keys, codes) {
  vapply(keys, function(k) if (startsWith(k, "factor:")) paste0("i.", sub("^factor:", "", k)) else terms_canon(k, codes), "",
         USE.NAMES = FALSE)
}

mt_run <- function(d, link, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  fit <- mnreg_fit(d, "ymn", a$covs, a$factors, link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                   weights = if (startsWith(case, "pw_")) "w", baseLevel = "1",
                   predTests = spec == "main", combineTests = FALSE,
                   modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = FALSE,
                   termTests = a$termTests, varTests = a$varTests)
  J <- fit$fit$k_cat
  terms_rows_env$out <- list()
  cf <- fit$coefs[fit$coefs$type != "intercept" | TRUE, ]
  ok <- !cf$omitted
  nm <- terms_canon_all(cf$term_key, codes)
  terms_put_table("coef", cf$outcome_label[ok], nm[ok], "", cf[ok, ], "z")
  om <- cf$omitted & cf$omit_reason %in% c("cell_empty", "collinear")
  terms_put("coef", cf$outcome_label[om], nm[om], "", "omitted", rep(1, sum(om)))
  V <- fit$vcov
  vk <- rownames(V)
  vj <- sub("^eq:([0-9]+)\\|.*$", "\\1", vk)
  vn <- paste0(fit$fit$categories[as.integer(vj)], ":", terms_canon_all(sub("^eq:[0-9]+\\|", "", vk), codes))
  terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
  if (link == "logit") {
    rr <- fit$rrr
    ok <- !rr$omitted
    terms_put_table("ratio", rr$outcome_label[ok], terms_canon_all(rr$term_key[ok], codes), "", rr[ok, ], "z")
    om <- rr$omitted & rr$omit_reason %in% c("cell_empty", "collinear")
    terms_put("ratio", rr$outcome_label[om], terms_canon_all(rr$term_key[om], codes), "", "omitted", rep(1, sum(om)))
  }
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  blank <- mt_put_margins("ame", fit$ame, fit$ame_vcov, codes, J)
  if (spec %in% c("main", "t03")) {
    for (f in if (spec == "main") c("f1", "f2") else "f1") {
      p <- fit$pred_probs[fit$pred_probs$variable == f, ]
      blank <- rbind(blank, mt_put_margins(paste0("pm_", f), p, fit$pm_vcov, codes, J))
    }
  }
  if (spec == "main") {
    blank <- rbind(blank, mt_put_margins("mem", fit$mem, fit$mem_vcov, codes, J))
    mm <- fit$mem_means
    terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
    mx <- fit$cme[fit$cme$spec == 1, ]
    mx <- mx[!duplicated(mx$at), ]
    terms_put("mod_x2", "", "x2", paste0("at", mx$at), "value", mx$at_value)
    for (i in seq_along(tt_cme)) blank <- rbind(blank, terms_put_cme(fit, i, tt_cme[[i]]$block, tt_cme[[i]]$dblock, codes, "stat"))
    pt <- fit$pred_tests
    terms_put("tterm", "", mt_test_names(pt$key, codes), "", "stat", pt$chi2)
    terms_put("tterm", "", mt_test_names(pt$key, codes), "", "df", pt$df)
    terms_put("tterm", "", mt_test_names(pt$key, codes), "", "p", pt$p)
    vt <- fit$var_tests
    terms_put("tvar", "", vt$key, "", "stat", vt$chi2)
    terms_put("tvar", "", vt$key, "", "df", vt$df)
    terms_put("tvar", "", vt$key, "", "p", vt$p)
  }
  if (spec == "t01") blank <- rbind(blank, terms_put_cme(fit, 1, "cme_x1_x2", NULL, codes, "stat"))
  list(rows = terms_collect("multinomial", if (link == "logit") "mlogit" else "mprobit", case, spec), blank = blank, fit = fit)
}

for (link in c("logit", "probit")) {
  for (spec in c("main", names(tt_edges))) {
    test_that(paste("multinomial regression with terms matches pipeline 78:", link, spec), {
      d <- mt_data()
      model <- if (link == "logit") "mlogit" else "mprobit"
      for (case in mt_cases(spec)) {
        r <- mt_run(d, link, case, spec)
        drop_tp <- function(x) x[x$block != "tp_x6", ]
        lab <- paste(model, spec, case)
        st <- terms_ref_rows("stata_terms_mnreg.dta", model, case, spec)
        rr <- terms_ref_rows("r_terms_mnreg.rds", model, case, spec)
        expect_gt(nrow(st), 0)
        terms_expect_parity(r$rows, drop_tp(st), r$blank, paste(lab, "(Stata)"))
        terms_expect_parity(r$rows, drop_tp(rr), r$blank, paste(lab, "(R)"))
        terms_expect_blanks(r$blank, st, lab)
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
      }
    })
  }
}

test_that("multinomial regression: turning points are not shown (decision 10)", {
  d <- mt_data()
  fit <- mnreg_fit(d, "ymn", c("x1", "x6"), baseLevel = "1", modelTerms = list("x1", "x6", c("x6", "x6")), turningPoints = TRUE)
  expect_null(fit$turning_points)
  expect_true("turning_point_not_monotone" %in% note_codes(fit))
})
