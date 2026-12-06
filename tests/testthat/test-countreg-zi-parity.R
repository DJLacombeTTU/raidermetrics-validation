# test-countreg-zi-parity.R
#
# countreg_fit() with zero inflation against the Stata references of script
# 51 and the R references of script 52, for every case of the grid: ZIP and
# ZINB x logit model-based, robust, clustered, weighted robust, weighted
# clustered; probit model-based and robust; intercept-only inflation; the
# offset ln(months); the same predictors in both equations; and x2 in the
# inflation equation only (the MEM check) (COUNT_SPEC.md, Section 9, Z1,
# tests Z1 and Z2), under CONVENTIONS 7's rule (expect_parity();
# covariance matrices by expect_parity_vcov()): both equations'
# coefficients and ln alpha with SEs, z, p and CIs, the variance matrix, the
# IRRs, AMEs, MEMs (and their evaluation point) and predictive margins with
# their variance matrices, the fit statistics and the Zero Inflation table's
# statistics, alpha, the frequency table and the average pi.

d <- read_sim_count()
d$lnmonths <- log(d$months_observed)
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "prb_oim", "prb_robust", "icons_oim", "offset_oim",
           "same_oim", "infonly_oim")
p_quantities <- c("test_p", "lr_zi_p", "lr_zinb_zip_p")

for (model in c("poisson", "nb2")) {
  zm <- if (model == "poisson") "zip" else "zinb"
  st <- read_zi_stata(zm)
  for (cs in cases) {
    fit <- zi_grid_fit(d, model, cs)
    r <- read_zi_r(zm, cs)
    label <- paste(zm, cs)
    th_terms <- r$coef$term
    nolna <- setdiff(th_terms, "lnalpha")

    test_that(paste(label, ": coefficients of both equations, ln alpha, the variance and the IRRs match Stata and R"), {
      expect_true(fit$fit$zero_inflated)
      expect_false(fit$fit$boundary)
      expect_gt(fit$fit$min_eigen, 0)
      expect_identical(fit$fit$link, if (startsWith(cs, "prb_")) "probit" else "logit")
      expect_setequal(unique(fit$coefs$equation), c("count", "inflate"))
      for (q in names(fr_cols)) {
        keep <- if (q %in% c("z", "pvalue")) nolna else th_terms
        a <- zi_est(fit, q)[keep]
        expect_parity(a, zi_stata_family(st, "coef", cs, q)[keep], paste(label, "Stata coef", q), p_rule = q == "pvalue")
        expect_parity(a, setNames(r$coef[[q]], r$coef$term)[keep], paste(label, "R coef", q), p_rule = q == "pvalue")
        ai <- zi_est_tab(fit$irr, q)
        expect_parity(ai, zi_stata_family(st, "irr", cs, q)[names(ai)], paste(label, "Stata IRR", q), p_rule = q == "pvalue")
        expect_parity(ai, setNames(r$irr[[q]], r$irr$term), paste(label, "R IRR", q), p_rule = q == "pvalue")
      }
      sv <- zi_stata_family(st, "vcov", cs, "V")
      expect_parity_vcov(zi_est_vcov(fit$vcov), sv[as.vector(outer(th_terms, th_terms, paste, sep = "|"))], paste(label, "Stata vcov"))
      expect_parity_vcov(zi_est_vcov(fit$vcov), fr_ref_vcov(r$V), paste(label, "R vcov"))
    })

    test_that(paste(label, ": marginal effects and predictive margins on E(y) match Stata and R"), {
      for (m in c("ame", "mem")) {
        tab <- fit[[m]]
        eff <- r[[m]]$est$term
        for (q in c("b", "se", "pvalue", "ll", "ul")) {
          a <- zi_est_tab(tab, q)
          expect_parity(a, zi_stata_family(st, m, cs, q)[eff], paste(label, "Stata", m, q), p_rule = q == "pvalue")
          expect_parity(a, setNames(r[[m]]$est[[q]], eff), paste(label, "R", m, q), p_rule = q == "pvalue")
        }
        Vm <- fit[[paste0(m, "_vcov")]]
        sv <- zi_stata_family(st, m, cs, "V")
        expect_parity_vcov(zi_est_vcov(Vm), sv[as.vector(outer(eff, eff, paste, sep = "|"))], paste(label, "Stata", m, "V"))
        expect_parity_vcov(zi_est_vcov(Vm), fr_ref_vcov(r[[m]]$V), paste(label, "R", m, "V"))
      }
      at <- fit$mem_at
      at_cov <- function(v) {
        k <- raidermetrics:::term_key_cov(v)
        if (k %in% names(at)) at[[k]] else at[[paste0("eq:inflate|", k)]]
      }
      fk <- function(l) raidermetrics:::term_key_fac("f1", fr_f1_levels[l])
      fprop <- function(l) if (fk(l) %in% names(at)) at[[fk(l)]] else at[[paste0("eq:inflate|", fk(l))]]
      at_named <- c(sapply(setdiff(names(r$mem$at), c("1.f1", "2.f1", "3.f1")), at_cov),
                    `1.f1` = 1 - fprop(2) - fprop(3), `2.f1` = fprop(2), `3.f1` = fprop(3))
      expect_parity(at_named, zi_stata_family(st, "mem", cs, "at")[names(at_named)], paste(label, "Stata MEM point"))
      expect_parity(at_named, r$mem$at[names(at_named)], paste(label, "R MEM point"))
      pm <- fit$pred_margins
      pm_terms <- r$pm$est$term
      for (q in c("b", "se", "pvalue", "ll", "ul")) {
        a <- setNames(pm[[fr_cols[[q]]]], paste0(match(pm$level, fr_f1_levels), ".f1"))
        expect_parity(a, zi_stata_family(st, "pm", cs, q)[pm_terms], paste(label, "Stata pm", q), p_rule = q == "pvalue")
        expect_parity(a, setNames(r$pm$est[[q]], pm_terms), paste(label, "R pm", q), p_rule = q == "pvalue")
      }
      spv <- zi_stata_family(st, "pm", cs, "V")[as.vector(outer(pm_terms, pm_terms, paste, sep = "|"))]
      expect_parity_vcov(fr_est_vcov(fit$pm_vcov), spv, paste(label, "Stata pm V"))
      expect_parity_vcov(fr_est_vcov(fit$pm_vcov), fr_ref_vcov(r$pm$V), paste(label, "R pm V"))
    })

    test_that(paste(label, ": fit statistics, the zero-inflation statistics, alpha, the frequency table and the average pi"), {
      f <- fit$fit
      unweighted <- !startsWith(cs, "pw_")
      act <- c(ll = f$ll, ll_0 = f$ll0, r2_mcfadden = f$r2_mcfadden, test_chi2 = f$chi2, test_p = f$chi2_p,
               sum_w = sum(if (f$weighted) d$w else rep(1, f$n)), ll_plain = f$ll_plain, lr_zi = f$lr_zi,
               zeros_obs = f$zeros_obs, zeros_plain = f$zeros_plain, zeros_zi = f$zeros_zi)
      if (unweighted) act <- c(act, aic = f$aic, bic = f$bic, aic_plain = f$aic_plain, bic_plain = f$bic_plain)
      if (cs == "icons_oim") act <- c(act, lr_zi_p = f$lr_zi_p) else expect_true(is.na(f$lr_zi_p))
      if (model == "nb2") {
        dr <- fit$dispersion[fit$dispersion$key == "alpha", ]
        act <- c(act, alpha_est = dr$estimate, alpha_se = dr$se, alpha_lb = dr$lower, alpha_ub = dr$upper)
        if (unweighted && grepl("oim", cs)) act <- c(act, lr_zinb_zip = f$lr_alpha, lr_zinb_zip_p = f$lr_alpha_p)
      }
      for (q in names(act)) {
        expect_parity(act[q], setNames(zi_stata_scalar(st, "fit", cs, q), q), paste(label, "Stata", q), p_rule = q %in% p_quantities)
        expect_parity(act[q], r$fit[q], paste(label, "R", q), p_rule = q %in% p_quantities)
      }
      expect_identical(as.numeric(f$ll0_source), zi_stata_scalar(st, "fit", cs, "ll_0_source"))
      expect_identical(f$chi2_type, if (grepl("oim", cs)) "LR" else "Wald")
      expect_identical(as.numeric(f$chi2_df), zi_stata_scalar(st, "fit", cs, "test_df"))
      expect_identical(as.numeric(f$n), zi_stata_scalar(st, "fit", cs, "N"))
      if (unweighted) expect_identical(as.numeric(f$n_params), zi_stata_scalar(st, "fit", cs, "ic_df"))
      if (grepl("cluster", cs)) expect_identical(as.numeric(f$n_clusters), zi_stata_scalar(st, "fit", cs, "N_clust"))
      expect_identical(f$inflate_intercept_only, cs == "icons_oim")
      fq <- fit$freq
      expect_identical(as.numeric(fq$K), zi_stata_scalar(st, "prk", cs, "K"))
      for (q in c("observed", "predicted", "se")) {
        a <- setNames(fq$table[[q]], fq$table$count)
        sq <- if (q == "predicted") "b" else q
        expect_parity(a, zi_stata_family(st, "prk", cs, sq)[names(a)], paste(label, "Stata frequencies", q))
        expect_parity(a, setNames(r$prk[[sq]], r$prk$term), paste(label, "R frequencies", q))
      }
      pb <- c(b = f$pi_bar, se = f$pi_bar_se)
      expect_parity(pb, c(b = zi_stata_scalar(st, "pibar", cs, "b"), se = zi_stata_scalar(st, "pibar", cs, "se")), paste(label, "Stata average pi"))
      expect_parity(pb, r$pibar[c("b", "se")], paste(label, "R average pi"))
    })
  }
}

test_that("zero inflation: the offset ln(months) gives the exposure's fit, and the defaults are robust (ZIP) and model-based (ZINB)", {
  for (model in c("poisson", "nb2")) {
    a <- zi_grid_fit(d, model, "oim")
    b <- zi_grid_fit(d, model, "offset_oim")
    expect_equal(a$coefs$estimate, b$coefs$estimate, tolerance = 1e-12)
    expect_equal(a$vcov, b$vcov, tolerance = 1e-12)
    f <- countreg_fit(d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = model,
                      zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1")
    expect_identical(f$fit$se_type, if (model == "poisson") "robust" else "oim")
  }
})
