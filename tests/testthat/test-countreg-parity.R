# test-countreg-parity.R
#
# countreg_fit() against the Stata references of script 46 and the R
# references of script 47, for every case of the grid: Poisson and NB2 x
# model-based, robust, clustered, weighted robust, weighted clustered,
# model-based without the exposure, and model-based with the offset
# ln(months) (COUNT_SPEC.md, Section 5, tests 1 and 2), under CONVENTIONS 7's
# rule (expect_parity(); covariance matrices by expect_parity_vcov(), the
# rule as amended on 2026-11-04): coefficients and ln alpha with SEs, z, p
# and CIs, the variance matrix, the IRRs, AMEs, MEMs (and their evaluation
# point) and predictive margins with their variance matrices, the fit
# statistics and tests, alpha (NB2), and the frequency table.

d <- read_sim_count()
d$lnmonths <- log(d$months_observed)
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "noexp_oim", "offset_oim")
coef_terms <- c("_cons", "x1", "x2", "2.f1", "3.f1")
eff_terms <- c("x1", "x2", "2.f1", "3.f1")
pm_terms <- c("1.f1", "2.f1", "3.f1")
fr_pm_names <- function(tab) paste0(match(tab$level, fr_f1_levels), ".f1")

for (model in c("poisson", "nb2")) {
  st <- read_cnt_stata(model)
  th_terms <- c(coef_terms, if (model == "nb2") "lnalpha")
  for (cs in cases) {
    fit <- cnt_main_fit(d, model, cs)
    r <- read_cnt_r(model, cs)
    label <- paste(model, cs)

    test_that(paste(label, ": coefficients, ln alpha, the variance and the IRRs match Stata and R"), {
      expect_identical(fit$fit$model, model)
      expect_false(fit$fit$boundary)
      expect_gt(fit$fit$min_eigen, 0)
      # the rank shortcut: the rows with y > 0 have a full-rank design
      expect_identical(fit$fit$nullspace_dim, 0L)
      expect_false(fit$fit$separation$applied)
      for (q in names(fr_cols)) {
        a <- cnt_est(fit, q)
        keep <- if (q %in% c("z", "pvalue")) coef_terms else th_terms
        expect_parity(a, cnt_stata_family(st, "coef", cs, q)[keep], paste(label, "Stata coef", q), p_rule = q == "pvalue")
        rr <- r$coef[r$coef$term %in% keep, ]
        expect_parity(a, setNames(rr[[q]], rr$term), paste(label, "R coef", q), p_rule = q == "pvalue")
        expect_parity(fr_est(fit$irr, q), cnt_stata_family(st, "irr", cs, q)[coef_terms], paste(label, "Stata IRR", q), p_rule = q == "pvalue")
        expect_parity(fr_est(fit$irr, q), setNames(r$irr[[q]], r$irr$term), paste(label, "R IRR", q), p_rule = q == "pvalue")
      }
      sv <- cnt_stata_family(st, "vcov", cs, "V")
      expect_parity_vcov(cnt_est_vcov(fit$vcov), sv[as.vector(outer(th_terms, th_terms, paste, sep = "|"))], paste(label, "Stata vcov"))
      expect_parity_vcov(cnt_est_vcov(fit$vcov), fr_ref_vcov(r$V), paste(label, "R vcov"))
    })

    test_that(paste(label, ": marginal effects and predictive margins match Stata and R"), {
      for (m in c("ame", "mem")) {
        tab <- fit[[m]]
        for (q in c("b", "se", "pvalue", "ll", "ul")) {
          expect_parity(fr_est(tab, q), cnt_stata_family(st, m, cs, q)[eff_terms], paste(label, "Stata", m, q), p_rule = q == "pvalue")
          expect_parity(fr_est(tab, q), setNames(r[[m]]$est[[q]], r[[m]]$est$term), paste(label, "R", m, q), p_rule = q == "pvalue")
        }
        Vm <- fit[[paste0(m, "_vcov")]]
        sv <- cnt_stata_family(st, m, cs, "V")
        expect_parity_vcov(fr_est_vcov(Vm), sv[as.vector(outer(eff_terms, eff_terms, paste, sep = "|"))], paste(label, "Stata", m, "V"))
        expect_parity_vcov(fr_est_vcov(Vm), fr_ref_vcov(r[[m]]$V), paste(label, "R", m, "V"))
      }
      at <- fit$mem_at
      at_named <- c(x1 = at[["cov:x1"]], x2 = at[["cov:x2"]],
                    `1.f1` = 1 - sum(at[grepl("^fac:", names(at))]),
                    `2.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[2])]],
                    `3.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[3])]])
      expect_parity(at_named, cnt_stata_family(st, "mem", cs, "at")[names(at_named)], paste(label, "Stata MEM point"))
      expect_parity(at_named, r$mem$at[names(at_named)], paste(label, "R MEM point"))
      pm <- fit$pred_margins
      for (q in c("b", "se", "pvalue", "ll", "ul")) {
        a <- setNames(pm[[fr_cols[[q]]]], fr_pm_names(pm))
        expect_parity(a, cnt_stata_family(st, "pm", cs, q)[pm_terms], paste(label, "Stata pm", q), p_rule = q == "pvalue")
        expect_parity(a, setNames(r$pm$est[[q]], r$pm$est$term), paste(label, "R pm", q), p_rule = q == "pvalue")
      }
      spv <- cnt_stata_family(st, "pm", cs, "V")[as.vector(outer(pm_terms, pm_terms, paste, sep = "|"))]
      expect_parity_vcov(fr_est_vcov(fit$pm_vcov), spv, paste(label, "Stata pm V"))
      expect_parity_vcov(fr_est_vcov(fit$pm_vcov), fr_ref_vcov(r$pm$V), paste(label, "R pm V"))
    })

    test_that(paste(label, ": fit statistics, tests, alpha and the frequency table match Stata and R"), {
      f <- fit$fit
      act <- c(ll = f$ll, ll_0 = f$ll0, r2_mcfadden = f$r2_mcfadden, test_chi2 = f$chi2, sum_w = sum(if (f$weighted) d$w else rep(1, f$n)))
      act <- c(act, test_p = f$chi2_p)
      unweighted <- !startsWith(cs, "pw_")
      if (unweighted) act <- c(act, aic = f$aic, bic = f$bic)
      if (model == "poisson" && unweighted) {
        act <- c(act, gof_chi2_d = f$deviance, gof_p_d = f$deviance_p, gof_chi2_p = f$pearson, gof_p_p = f$pearson_p)
      }
      if (model == "nb2") {
        dr <- fit$dispersion[fit$dispersion$key == "alpha", ]
        act <- c(act, alpha_est = dr$estimate, alpha_se = dr$se, alpha_lb = dr$lower, alpha_ub = dr$upper)
        if (cs %in% c("oim", "noexp_oim", "offset_oim")) act <- c(act, lr_alpha = f$lr_alpha, lr_alpha_p = f$lr_alpha_p)
      }
      for (q in names(act)) {
        is_p <- q %in% c("test_p", "gof_p_d", "gof_p_p", "lr_alpha_p")
        expect_parity(act[q], setNames(cnt_stata_scalar(st, "fit", cs, q), q), paste(label, "Stata", q), p_rule = is_p)
        expect_parity(act[q], r$fit[q], paste(label, "R", q), p_rule = is_p)
      }
      expect_identical(f$chi2_type, if (grepl("oim", cs)) "LR" else "Wald")
      expect_identical(as.numeric(f$chi2_df), 4)
      expect_identical(as.numeric(f$n), cnt_stata_scalar(st, "fit", cs, "N"))
      if (unweighted) expect_identical(as.numeric(f$n_params), cnt_stata_scalar(st, "fit", cs, "ic_df"))
      if (model == "poisson" && unweighted) expect_identical(as.numeric(f$gof_df), cnt_stata_scalar(st, "fit", cs, "gof_df"))
      if (grepl("cluster", cs)) expect_identical(as.numeric(f$n_clusters), cnt_stata_scalar(st, "fit", cs, "N_clust"))
      # the frequency table
      fq <- fit$freq
      expect_identical(as.numeric(fq$K), cnt_stata_scalar(st, "prk", cs, "K"))
      expect_identical(as.numeric(fq$K), as.numeric(r$K))
      for (q in c("observed", "predicted", "se")) {
        a <- setNames(fq$table[[q]], fq$table$count)
        sq <- if (q == "predicted") "b" else q
        expect_parity(a, cnt_stata_family(st, "prk", cs, sq)[names(a)], paste(label, "Stata frequencies", q))
        expect_parity(a, setNames(r$prk[[sq]], r$prk$term), paste(label, "R frequencies", q))
      }
    })
  }
}

test_that("the offset ln(months) gives the exposure's fit, and the defaults are robust (Poisson) and model-based (NB2)", {
  for (model in c("poisson", "nb2")) {
    a <- cnt_main_fit(d, model, "oim")
    b <- cnt_main_fit(d, model, "offset_oim")
    expect_equal(a$coefs$estimate, b$coefs$estimate, tolerance = 1e-12)
    expect_equal(a$vcov, b$vcov, tolerance = 1e-12)
    f <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model)
    expect_identical(f$fit$se_type, if (model == "poisson") "robust" else "oim")
  }
})
