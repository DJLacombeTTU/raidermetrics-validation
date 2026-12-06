# test-countreg-zi-terms.R
#
# Zero-inflated Poisson and negative binomial regression with terms
# (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9 and 4; phase X4) against
# pipeline 81's references: Stata (stata_terms_zi.dta, its margins computed
# in Mata from the analytic derivatives, X1-F) and R (r_terms_zi.rds), under
# CONVENTIONS 7's decision rule (helper-terms.R). The terms in the count
# equation only (decision 5), the inflation equation x2 and f1, exposure
# months, logit inflation; ZIP and ZINB under oim, robust, cluster,
# pw_robust and pw_cluster: both equations' coefficients and ln alpha, the
# incidence-rate ratios, the margins on E(y) = (1 - pi) mu with the
# two-equation slope (x2 and f1 change both equations), conditional effects,
# differences, the turning point of x3 in the count equation, the tests of
# each term (the count equation) and of each variable: a variable's test
# takes its columns in both equations (X1-I), so x2's and f1's rows are
# compared with block tvar_both and the others with tvar (the count
# equation's columns, the same for a variable only in it); tvar's count-only
# rows of x2 and f1, the alternative X1-I did not choose, are not compared.
# And the edge cases of Section 12, T03's blanks against Stata's flags.

zt_data <- function() terms_read_data("zi", factors = "g50")
zt_cases <- function(spec) tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))

# A coefficient key's name with its equation, as fitpost's keepeq posts it
zt_name <- function(key, codes) {
  if (key == "lnalpha") return(c("", "/lnalpha"))
  if (startsWith(key, "eq:inflate|")) return(c("inflate", terms_canon(sub("^eq:inflate\\|", "", key), codes)))
  c("yzi", terms_canon(key, codes))
}

# ln alpha with the z statistic and p-value zinb displays for it
zt_stat <- function(r) { r$z <- r$estimate / r$se; r$p <- 2 * stats::pnorm(-abs(r$z)); r }

zt_run <- function(d, model, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  fit <- countreg_fit(d, "yzi", a$covs, a$factors, exposure = "months", model = if (model == "zinb") "nb2" else "poisson",
                      seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w",
                      zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1",
                      modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = a$turningPoints,
                      termTests = a$termTests, varTests = a$varTests)
  terms_rows_env$out <- list()
  cf <- fit$coefs
  nm <- t(vapply(cf$key, zt_name, c("", ""), codes = codes))
  ok <- !cf$omitted
  terms_put("coef", nm[ok, 1], nm[ok, 2], "", "b", cf$estimate[ok])
  terms_put("coef", nm[ok, 1], nm[ok, 2], "", "se", cf$se[ok])
  terms_put("coef", nm[ok, 1], nm[ok, 2], "", "stat", cf$z[ok])
  terms_put("coef", nm[ok, 1], nm[ok, 2], "", "p", cf$p[ok])
  om <- cf$omitted & cf$omit_reason %in% c("cell_empty", "collinear")
  terms_put("coef", nm[om, 1], nm[om, 2], "", "omitted", rep(1, sum(om)))
  if (model == "zinb") {
    la <- fit$dispersion[fit$dispersion$key == "lnalpha", ]
    terms_put_table("coef", "", "/lnalpha", "", zt_stat(la), "z")
  }
  vn <- vapply(rownames(fit$vcov), function(k) { x <- zt_name(k, codes); paste0(x[1], ":", x[2]) }, "")
  terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(fit$vcov))
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  # the ratios: the count equation's incidence-rate ratios, the inflation
  # equation and ln alpha as Stata leaves them, alpha as its diparm
  ir <- fit$irr
  ok <- !ir$omitted
  inm <- t(vapply(ir$key[ok], zt_name, c("", ""), codes = codes))
  terms_put_table("ratio", inm[, 1], inm[, 2], "", ir[ok, ], "z")
  om <- ir$omitted & ir$omit_reason %in% c("cell_empty", "collinear")
  if (any(om)) terms_put("ratio", "yzi", terms_canon_all(ir$key[om], codes), "", "omitted", rep(1, sum(om)))
  zr <- cf[cf$equation == "inflate" & !cf$omitted, ]
  znm <- t(vapply(zr$key, zt_name, c("", ""), codes = codes))
  terms_put_table("ratio", znm[, 1], znm[, 2], "", zr, "z")
  if (model == "zinb") {
    la <- fit$dispersion[fit$dispersion$key == "lnalpha", ]
    al <- fit$dispersion[fit$dispersion$key == "alpha", ]
    terms_put_table("ratio", "", "/lnalpha", "", zt_stat(la), "z")
    terms_put("ratio", "_diparm1", "alpha", "", "b", al$estimate)
    terms_put("ratio", "_diparm1", "alpha", "", "se", al$se)
  }
  if (spec == "main") {
    # 1.3.0 (EXTENSIONS_SPEC.md, Section 3.6, E4-1): Tests of Model Terms
    # also tests the inflation equation's terms (x2, f1), which pipeline 81
    # does not post; pipeline 95 references them
    # (test-countreg-zi-infl-terms.R)
    expect_identical(fit$term_tests$key[fit$term_tests$equation == "inflate"],
                     c("eq:inflate|cov:x2", "eq:inflate|fac:2:f1"))
    fit$term_tests <- fit$term_tests[fit$term_tests$equation == "count", ]
    vt <- fit$var_tests
    both <- vt$key %in% c("x2", "f1")
    fit$var_tests <- vt[!both, ]
    terms_put_tests("tvar_both", vt[both, ], vt$key[both])
  }
  blank <- tt_put_effects(fit, spec, codes)
  rows <- terms_collect("zi", model, case, spec)
  list(rows = rows, blank = blank, fit = fit)
}

for (model in c("zip", "zinb")) {
  for (spec in c("main", names(tt_edges))) {
    test_that(paste("zero-inflated regression with terms matches pipeline 81:", model, spec), {
      d <- zt_data()
      for (case in zt_cases(spec)) {
        r <- zt_run(d, model, case, spec)
        ref_s <- terms_ref_rows("stata_terms_zi.dta", model, case, spec)
        ref_r <- terms_ref_rows("r_terms_zi.rds", model, case, spec)
        # tvar's count-only rows of x2 and f1: the alternative X1-I did not
        # choose (tvar_both is compared)
        drop_alt <- function(x) x[!(x$block == "tvar" & x$term %in% c("x2", "f1")), ]
        lab <- paste(model, spec, case)
        expect_gt(nrow(ref_s), 0)
        terms_expect_parity(r$rows, drop_alt(ref_s), r$blank, paste(lab, "(Stata)"))
        terms_expect_parity(r$rows, drop_alt(ref_r), r$blank, paste(lab, "(R)"))
        terms_expect_blanks(r$blank, ref_s, lab)
        if (spec == "main") {
          expect_true(all(c("ratio_product", "var_tests_both_equations") %in% note_codes(r$fit)))
          expect_identical(unique(r$fit$term_tests$type), if (case == "oim") "LR" else "Wald")
        }
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
      }
    })
  }
}
