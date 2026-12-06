# test-limreg-parity.R
#
# limreg_fit() against the Stata references of script 58 and the R references
# of script 59, for every case of the grid: Tobit on contrib_pct (0 and 15 x
# model-based, robust, clustered, weighted robust, weighted clustered; 0 only
# and 15 only, model-based) and truncated regression on assets_k (250 x the
# same five; 250 and 700 on the rows below 700, model-based and robust)
# (TOBIT_SPEC.md, Section 5, tests 1 and 2), under CONVENTIONS 7's rule
# (expect_parity(); covariance matrices by expect_parity_vcov()):
# coefficients and ln sigma with SEs, z, p and CIs, the variance matrix,
# sigma, the fit statistics and the model test, the censoring counts or the
# outcome summary, and every statistic's AMEs, MEMs (with their evaluation
# point) and average prediction, with SEs, z, p, CIs and variance matrices.

cases <- list(tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
              truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster", "two_oim",
                            "two_robust"))
coef_terms <- c("_cons", "x1", "x2", "2.f1", "3.f1")
th_terms <- c(coef_terms, "lnsigma")
eff_terms <- c("x1", "x2", "2.f1", "3.f1")
q_all <- c("b", "se", "z", "pvalue", "ll", "ul")

for (model in names(cases)) {
  d <- if (model == "tobit") read_sim_tobit() else read_sim_truncated()
  st <- read_lim_stata(model)
  stats <- if (model == "tobit") c("xb", "ystar", "e", "pr") else c("xb", "e", "pr")
  for (cs in cases[[model]]) {
    fit <- lim_main_fit(d, model, cs)
    r <- read_lim_r(model, cs)
    label <- paste(model, cs)
    weighted <- grepl("_pw_", cs)

    test_that(paste(label, ": coefficients, ln sigma, the variance and sigma match Stata and R"), {
      expect_identical(fit$fit$model, model)
      expect_identical(fit$fit$status, "converged")
      expect_gt(fit$fit$min_eigen, 0)
      expect_identical(fit$fit$existence$check, if (model == "tobit") "rank_shortcut" else "exact")
      if (model == "truncated") expect_true(fit$fit$existence$exists)
      for (q in q_all) {
        a <- lim_est(fit, q)
        keep <- if (q %in% c("z", "pvalue")) coef_terms else th_terms
        expect_parity(a, lim_stata_family(st, "coef", cs, q)[keep], paste(label, "Stata coef", q), p_rule = q == "pvalue")
        rr <- r$coef[r$coef$term %in% keep, ]
        expect_parity(a, setNames(rr[[q]], rr$term), paste(label, "R coef", q), p_rule = q == "pvalue")
      }
      sv <- lim_stata_family(st, "vcov", cs, "V")
      expect_parity_vcov(lim_est_vcov(fit$vcov), sv[as.vector(outer(th_terms, th_terms, paste, sep = "|"))],
                         paste(label, "Stata vcov"))
      expect_parity_vcov(lim_est_vcov(fit$vcov), fr_ref_vcov(r$V), paste(label, "R vcov"))
      sg <- fit$scale[fit$scale$key == "sigma", ]
      a <- c(b = sg$estimate, se = sg$se, ll = sg$lower, ul = sg$upper)
      for (q in names(a)) {
        expect_parity(a[q], setNames(lim_stata_family(st, "scale", cs, q)[["sigma"]], q), paste(label, "Stata sigma", q))
        expect_parity(a[q], r$scale[q], paste(label, "R sigma", q))
      }
    })

    test_that(paste(label, ": the fit statistics, the model test and the summary match Stata and R"), {
      f <- fit$fit
      act <- c(N = f$n, sum_w = if (weighted) f$sum_w else f$n, ll = f$ll, ll_0 = f$ll0, test_chi2 = f$chi2,
               test_df = f$chi2_df, test_p = f$chi2_p)
      if (!weighted) act <- c(act, aic = f$aic, bic = f$bic, ic_df = f$n_params)
      if (grepl("cluster", cs)) act <- c(act, N_clust = f$n_clusters)
      for (q in names(act)) {
        expect_parity(act[q], setNames(lim_stata_scalar(st, "fit", cs, q), q), paste(label, "Stata", q), p_rule = q == "test_p")
        expect_parity(act[q], r$fit[q], paste(label, "R", q), p_rule = q == "test_p")
      }
      expect_identical(f$chi2_type, lim_stata_scalar(st, "fit", cs, "test_type"))
      expect_identical(f$chi2_type, if (grepl("oim", cs)) "LR" else "Wald")
      if (weighted) expect_true(is.na(f$aic) && is.na(f$bic))
      sm <- fit$summary
      if (model == "tobit") {
        for (g in sm$group) {
          share <- (if (weighted) sm$w_percent else sm$percent)[sm$group == g] / 100
          expect_identical(as.numeric(sm$n[sm$group == g]), lim_stata_scalar(st, "summary", cs, "n", g))
          expect_parity(c(wshare = share), c(wshare = lim_stata_scalar(st, "summary", cs, "wshare", g)), paste(label, "Stata", g))
          expect_identical(as.numeric(sm$n[sm$group == g]), unname(r$summary[[paste0(g, "_n")]]))
          expect_parity(c(wshare = share), c(wshare = r$summary[[paste0(g, "_wshare")]]), paste(label, "R", g))
        }
        groups <- c(if (!is.null(lim_case_limits(model, cs)$lower)) "left", "uncensored",
                    if (!is.null(lim_case_limits(model, cs)$upper)) "right")
        expect_identical(sm$group, groups)
      } else {
        a <- c(N = sm$n, mean = sm$mean, sd = sm$sd, min = sm$min, max = sm$max)
        for (q in names(a)) {
          expect_parity(a[q], setNames(lim_stata_scalar(st, "summary", cs, q), q), paste(label, "Stata summary", q))
          expect_parity(a[q], r$summary[q], paste(label, "R summary", q))
        }
      }
    })

    test_that(paste(label, ": every statistic's AMEs, MEMs and average prediction match Stata and R"), {
      expect_identical(names(fit$margins), stats)
      for (s in stats) {
        for (ty in c("ame", "mem", "avg")) {
          fam <- paste0("m_", s, "_", ty)
          rm <- r$margins[[paste0(s, "_", ty)]]
          if (ty == "avg") {
            tab <- fit$margins[[s]]$average
            a <- list(b = tab$estimate, se = tab$se, z = tab$z, pvalue = tab$p, ll = tab$lower, ul = tab$upper)
            sref <- lim_ref_inference(lim_stata_family(st, fam, cs, "b")[["_cons"]], lim_stata_family(st, fam, cs, "se")[["_cons"]])
            rref <- lim_ref_inference(rm$est$b, rm$est$se)
            for (q in q_all) {
              expect_parity(setNames(a[[q]], q), setNames(sref[[q]], q), paste(label, "Stata", fam, q), p_rule = q == "pvalue")
              expect_parity(setNames(a[[q]], q), setNames(rref[[q]], q), paste(label, "R", fam, q), p_rule = q == "pvalue")
            }
            next
          }
          tab <- fit$margins[[s]][[ty]]
          sb <- lim_stata_family(st, fam, cs, "b")[eff_terms]
          sref <- lim_ref_inference(sb, lim_stata_family(st, fam, cs, "se")[eff_terms])
          rref <- lim_ref_inference(setNames(rm$est$b, rm$est$term), setNames(rm$est$se, rm$est$term))
          for (q in q_all) {
            expect_parity(fr_est(tab, q), sref[[q]], paste(label, "Stata", fam, q), p_rule = q == "pvalue")
            expect_parity(fr_est(tab, q), rref[[q]], paste(label, "R", fam, q), p_rule = q == "pvalue")
          }
          Vm <- fit$margins[[s]][[paste0(ty, "_vcov")]]
          sv <- lim_stata_family(st, fam, cs, "V")[as.vector(outer(eff_terms, eff_terms, paste, sep = "|"))]
          expect_parity_vcov(fr_est_vcov(Vm), sv, paste(label, "Stata", fam, "V"))
          expect_parity_vcov(fr_est_vcov(Vm), fr_ref_vcov(rm$V), paste(label, "R", fam, "V"))
          if (ty == "mem") {
            at <- fit$mem_at
            at_named <- c(x1 = at[["cov:x1"]], x2 = at[["cov:x2"]],
                          `1.f1` = 1 - sum(at[grepl("^fac:", names(at))]),
                          `2.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[2])]],
                          `3.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[3])]])
            expect_parity(at_named, lim_stata_family(st, fam, cs, "at")[names(at_named)], paste(label, "Stata", fam, "point"))
            expect_parity(at_named, rm$at[names(at_named)], paste(label, "R", fam, "point"))
          }
        }
      }
      # the latent mean's effects are the coefficients
      expect_equal(fit$margins$xb$ame$estimate, fit$coefs$estimate[-1], tolerance = 1e-13)
      expect_equal(fit$margins$xb$mem$se, fit$coefs$se[-1], tolerance = 1e-13)
    })
  }
}
