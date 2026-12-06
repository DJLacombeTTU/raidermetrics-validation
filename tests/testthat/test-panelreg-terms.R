# test-panelreg-terms.R
#
# Panel Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9 and
# 4, the panel rows; OD-7 as settled after X1; phase X4) against pipeline
# 84's references: Stata (stata_terms_panel.dta) and R (r_terms_panel.rds),
# under CONVENTIONS 7's decision rule (helper-terms.R). The main model with
# the time-invariant z and x1 x z added, every estimator: pooled, fixed
# effects (the predictive margins for the average unit, its intercept; z's
# own effect absorbed and blank), first differences (the AME and MEM over
# every row that enters a difference, X1-I: blocks ame_all and mem_all; no
# predictive margins), between, random effects, and the Mundlak model (its
# unit means held at their observed values), model-based and clustered SEs
# and weights; conditional effects of x1 at z; the turning point; the tests
# of each term and each variable (F on (q, df), chi2 under random effects);
# the Mundlak test and the Hausman test (1.0.0's tests on the model with
# terms); the assertion that Mundlak's time-varying coefficients equal fixed
# effects'; and edge T20 (two time-invariant variables interacted). Under
# first differences pipeline 84 also posts the AME, MEM, the moderator values
# and the conditional effects over the differenced rows only, which is not
# Section 4's rule (every row that enters a difference): those blocks are
# not compared.

pt_terms <- c(tt_main_terms, list("z", c("x1", "z")))
pt_cme <- c(tt_cme, list(list(block = "cme_x1_z", dblock = "dif_x1_z", spec = list(focal = "x1", moderator = "z"))))
pt_cases <- c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw",
              "be_model", "re_model", "re_cluster", "cre_model", "cre_cluster")
pt_data <- function() terms_read_data("panel")

pt_run <- function(d, case, spec = "main") {
  est <- sub("_.*$", "", case)
  se <- sub("^[^_]*_", "", case)
  codes <- attr(d, "codes")
  main <- spec == "main"
  covs <- if (main) c(tt_main_covs, "z") else c("x1", "x2", "z", "z2")
  terms <- if (main) pt_terms else list("x1", "x2", "z", "z2", c("z", "z2"), c("x1", "z"))
  fit <- panelreg_fit(d, "y", "id", "t", covs, if (main) tt_main_factors else character(0),
                      estimator = switch(est, pool = "pooled", cre = "re", est), mundlak = est == "cre",
                      hausman = case == "fe_model" && main, seType = if (se == "model") "model" else "cluster",
                      weights = if (se == "pw") "w", modelTerms = terms, ame = TRUE, mem = main, predMargins = main,
                      cme = if (main) lapply(pt_cme, `[[`, "spec"), cmeDiff = main, turningPoints = main,
                      termTests = main, varTests = main)
  terms_rows_env$out <- list()
  cf <- fit$coefs
  stat_col <- "stat"
  if (est == "cre") {
    ok <- !cf$omitted
    nm <- terms_canon_all(cf$key, codes)
    terms_put("coef", "", nm[ok], "", "b", cf$estimate[ok])
    terms_put("coef", "", nm[ok], "", "se", cf$se[ok])
    mn <- fit$means[!fit$means$omitted, ]
    mnm <- paste0("mean:", terms_canon_all(sub("^mean:", "", mn$key), codes))
    terms_put("coef", "", mnm, "", "b", mn$estimate)
    terms_put("coef", "", mnm, "", "se", mn$se)
    om <- cf$omitted & cf$omit_reason %in% c("cell_empty", "collinear", "time_invariant")
    terms_put("coef", "", nm[om], "", "omitted", rep(1, sum(om)))
    mw <- fit$tests$mundlak
    terms_put("mundlak", "", "_all", "", "stat", mw$stat)
    terms_put("mundlak", "", "_all", "", "df", mw$df)
    terms_put("mundlak", "", "_all", "", "p", mw$p)
  } else {
    terms_put_coefs("coef", cf, NULL, codes, stat_col, keep = rep(TRUE, nrow(cf)))
    # a time-invariant column is listed as omitted under fixed effects; under
    # first differences pipeline 84 drops z before the regression in the main
    # model, and differences every column in T20
    om <- cf$omitted & cf$omit_reason %in% "time_invariant" & (est == "fe" || !main)
    terms_put("coef", "", terms_canon_all(cf$key[om], codes), "", "omitted", rep(1, sum(om)))
    V <- fit$vcov
    vn <- terms_canon_all(rownames(V), codes)
    terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
  }
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se != "model") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  if (fit$fit$stat_type == "t") terms_put("fit", "", "", "", "df_r", fit$fit$df)
  sc <- if (fit$fit$stat_type == "z") "z" else "t"
  if (!main) {
    # T20 under first differences: the reference's AME is over the
    # differenced rows only (not compared)
    blank <- if (est == "fd") NULL else terms_put_margins("ame", fit$ame, fit$ame_vcov, codes, sc)
    return(list(rows = terms_collect("panel", substr(est, 1, 2), case, spec), blank = blank, fit = fit))
  }
  blank <- terms_put_margins(if (est == "fd") "ame_all" else "ame", fit$ame, fit$ame_vcov, codes, sc)
  blank <- rbind(blank, terms_put_margins(if (est == "fd") "mem_all" else "mem", fit$mem, fit$mem_vcov, codes, sc))
  if (est != "fd") {
    mm <- fit$mem_means
    terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
    if (est == "cre") {
      ma <- fit$mem_at[startsWith(names(fit$mem_at), "mean:")]
      terms_put("mem_at", "", paste0("mean:", terms_canon_all(sub("^mean:", "", names(ma)), codes)), "", "at", ma)
    }
    for (f in c("f1", "f2")) {
      p <- fit$pred_margins[fit$pred_margins$variable == f, ]
      ids <- p$key[!p$omitted]
      blank <- rbind(blank, terms_put_margins(paste0("pm_", f), p, fit$pm_vcov[ids, ids, drop = FALSE], codes, sc))
    }
    for (i in seq_along(pt_cme)) blank <- rbind(blank, terms_put_cme(fit, i, pt_cme[[i]]$block, pt_cme[[i]]$dblock, codes, "stat"))
    for (j in c(1, 7)) {
      mx <- fit$cme[fit$cme$spec == j, ]
      mx <- mx[!duplicated(mx$at), ]
      terms_put(if (j == 1) "mod_x2" else "mod_z", "", if (j == 1) "x2" else "z", paste0("at", mx$at), "value", mx$at_value)
    }
  }
  terms_put_tp("tp_x3", fit$turning_points, "x3")
  terms_put_tests("tterm", fit$term_tests, terms_canon_all(fit$term_tests$key, codes))
  vt <- fit$var_tests
  terms_put_tests("tvar", vt, vt$key)
  if (case == "fe_model") {
    h <- fit$tests$hausman
    terms_put("hausman", "", "", "", "stat", h$stat)
    terms_put("hausman", "", "", "", "df", h$df)
    terms_put("hausman", "", "", "", "p", h$p)
  }
  list(rows = terms_collect("panel", est, case, spec), blank = blank, fit = fit)
}

# first differences: the blocks over the differenced rows only (not
# Section 4's rule) are not compared
pt_drop <- function(x, case) {
  if (!startsWith(case, "fd_")) return(x)
  x[!(x$block %in% c("ame", "mem", "mem_at", "mod_x2", "mod_z") | grepl("^(cme|cmeu|dif|difu)_", x$block)), ]
}

for (case in pt_cases) {
  test_that(paste("panel regression with terms matches pipeline 84:", case), {
    d <- pt_data()
    r <- pt_run(d, case)
    est <- sub("_.*$", "", case)
    for (f in c("stata_terms_panel.dta", "r_terms_panel.rds")) {
      ref <- terms_ref_rows(f, est, case, "main")
      expect_gt(nrow(ref), 0)
      terms_expect_parity(r$rows, pt_drop(ref, case), r$blank, paste(case, f))
    }
    if (est %in% c("fe", "fd")) {
      expect_true("effect_not_identified" %in% note_codes(r$fit))
      expect_true(r$fit$ame$omitted[r$fit$ame$key == "cov:z"])
      expect_identical(r$fit$ame$omit_reason[r$fit$ame$key == "cov:z"], "effect_not_identified")
    }
    if (est == "fd") {
      expect_null(r$fit$pred_margins)
      expect_true("panel_no_levels" %in% note_codes(r$fit))
    }
  })
}

test_that("panel regression: Mundlak's time-varying coefficients equal fixed effects' (Section 4)", {
  d <- pt_data()
  fe <- pt_run(d, "fe_model")$fit
  cre <- pt_run(d, "cre_model")$fit
  tv <- fe$coefs$key[!fe$coefs$omitted & fe$coefs$key != "intercept"]
  a <- setNames(cre$coefs$estimate, cre$coefs$key)[tv]
  b <- setNames(fe$coefs$estimate, fe$coefs$key)[tv]
  expect_lt(max(abs(a - b) / abs(b)), 1e-10)
})

test_that("panel regression: T20, two time-invariant variables interacted, under fixed effects and first differences", {
  d <- pt_data()
  for (case in c("fe_model", "fd_model")) {
    r <- pt_run(d, case, "t20")
    for (f in c("stata_terms_panel.dta", "r_terms_panel.rds")) {
      ref <- terms_ref_rows(f, substr(case, 1, 2), case, "t20")
      expect_gt(nrow(ref), 0)
      terms_expect_parity(r$rows, if (case == "fd_model") ref[ref$block != "ame", ] else ref, r$blank, paste("t20", case, f))
    }
    expect_true("time_invariant_omitted" %in% note_codes(r$fit))
  }
})
