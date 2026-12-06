# test-limreg-interval-parity.R
#
# limreg_fit(model = "interval") against the Stata references of script 64
# and the R references of script 65, for every case of the grid
# (TOBIT_SPEC.md, Section 5, tests I-1 and I-2): the bands of sim_tobit and
# sim_interval's mixed outcome (model-based, robust, clustered, weighted
# robust, weighted clustered) and its current-status outcome (model-based,
# robust), under CONVENTIONS 7's rule: coefficients and ln sigma with SEs, z,
# p and CIs, the variance matrix, sigma, the fit statistics and the model
# test, the Bound Summary, and every statistic's AMEs, MEMs (with their
# evaluation point) and average prediction at each limit set of I1-D11
# (bands (0, 15), (0, none), (none, 15); the others (0, 15)).

cases <- list(band = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"),
              mix = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"),
              cs = c("oim", "robust"))
coef_terms <- c("_cons", "x1", "x2", "2.f1", "3.f1")
th_terms <- c(coef_terms, "lnsigma")
eff_terms <- c("x1", "x2", "2.f1", "3.f1")
q_all <- c("b", "se", "z", "pvalue", "ll", "ul")
st <- read_int_stata()

for (data in names(cases)) {
  d <- int_data(data)
  lim_sets <- if (data == "band") names(int_lims) else "two"
  for (cs in cases[[data]]) {
    r <- read_int_r(data, cs)
    label <- paste(data, cs)
    weighted <- grepl("pw_", cs)
    fits <- lapply(setNames(lim_sets, lim_sets), function(l) int_fit(d, cs, int_lims[[l]]))
    fit <- fits[[1]]

    test_that(paste(label, ": coefficients, ln sigma, the variance and sigma match Stata and R"), {
      expect_identical(fit$fit$model, "interval")
      expect_identical(fit$fit$status, "converged")
      expect_identical(fit$fit$mode, "bounds")
      expect_gt(fit$fit$min_eigen, 0)
      for (q in q_all) {
        a <- int_est(fit, q)
        keep <- if (q %in% c("z", "pvalue")) coef_terms else th_terms
        expect_parity(a[keep], int_stata_family(st, data, "coef", cs, q)[keep], paste(label, "Stata coef", q), p_rule = q == "pvalue")
        rr <- r$coef[r$coef$term %in% keep, ]
        expect_parity(a[keep], setNames(rr[[q]], rr$term), paste(label, "R coef", q), p_rule = q == "pvalue")
      }
      sv <- int_stata_family(st, data, "vcov", cs, "V")
      expect_parity_vcov(int_est_vcov(fit$vcov), sv[as.vector(outer(th_terms, th_terms, paste, sep = "|"))], paste(label, "Stata vcov"))
      expect_parity_vcov(int_est_vcov(fit$vcov), fr_ref_vcov(r$V), paste(label, "R vcov"))
      sg <- fit$scale[fit$scale$key == "sigma", ]
      a <- c(b = sg$estimate, se = sg$se, ll = sg$lower, ul = sg$upper)
      for (q in names(a)) {
        expect_parity(a[q], setNames(int_stata_family(st, data, "scale", cs, q)[["sigma"]], q), paste(label, "Stata sigma", q))
        expect_parity(a[q], r$scale[q], paste(label, "R sigma", q))
      }
      # the limits change only the marginal effects
      for (f in fits) expect_identical(f$coefs, fit$coefs)
    })

    test_that(paste(label, ": the fit statistics, the model test and the Bound Summary match Stata and R"), {
      f <- fit$fit
      act <- c(N = f$n, sum_w = if (weighted) f$sum_w else f$n, ll = f$ll, ll_0 = f$ll0, test_chi2 = f$chi2,
               test_df = f$chi2_df, test_p = f$chi2_p)
      if (!weighted) act <- c(act, aic = f$aic, bic = f$bic, ic_df = f$n_params)
      if (grepl("cluster", cs)) act <- c(act, N_clust = f$n_clusters)
      for (q in names(act)) {
        expect_parity(act[q], setNames(int_stata_scalar(st, data, "fit", cs, q), q), paste(label, "Stata", q), p_rule = q == "test_p")
        expect_parity(act[q], r$fit[q], paste(label, "R", q), p_rule = q == "test_p")
      }
      expect_identical(f$chi2_type, int_stata_scalar(st, data, "fit", cs, "test_type"))
      expect_identical(f$chi2_type, if (cs == "oim") "LR" else "Wald")
      if (weighted) expect_true(is.na(f$aic) && is.na(f$bic))
      sm <- fit$summary
      expect_identical(sm$group, c("exact", "interval", "no_lower", "no_upper"))
      for (g in sm$group) {
        share <- (if (weighted) sm$w_percent else sm$percent)[sm$group == g] / 100
        expect_identical(as.numeric(sm$n[sm$group == g]), int_stata_scalar(st, data, "summary", cs, "n", g))
        expect_parity(c(wshare = share), c(wshare = int_stata_scalar(st, data, "summary", cs, "wshare", g)), paste(label, "Stata", g))
        expect_identical(as.numeric(sm$n[sm$group == g]), unname(r$summary[[paste0(g, "_n")]]))
        expect_parity(c(wshare = share), c(wshare = r$summary[[paste0(g, "_wshare")]]), paste(label, "R", g))
      }
      if (data == "band") expect_identical(as.numeric(sm$n), c(0, 1246, 583, 171))
    })

    test_that(paste(label, ": every statistic's AMEs, MEMs and average prediction match Stata and R, at every limit set"), {
      for (lm in lim_sets) {
        fl <- fits[[lm]]
        expect_identical(names(fl$margins), c("xb", "ystar", "e", "pr"))
        expect_identical(c(fl$fit$lower, fl$fit$upper), ifelse(is.na(int_lims[[lm]]), c(-Inf, Inf), int_lims[[lm]]))
        for (s in c("xb", "ystar", "e", "pr")) for (ty in c("ame", "mem", "avg")) {
          fam <- paste0("m_", lm, "_", s, "_", ty)
          rm <- r$margins[[paste0(lm, "_", s, "_", ty)]]
          lab <- paste(label, fam)
          if (ty == "avg") {
            tab <- fl$margins[[s]]$average
            a <- list(b = tab$estimate, se = tab$se, z = tab$z, pvalue = tab$p, ll = tab$lower, ul = tab$upper)
            sref <- lim_ref_inference(int_stata_family(st, data, fam, cs, "b")[["_cons"]], int_stata_family(st, data, fam, cs, "se")[["_cons"]])
            rref <- lim_ref_inference(rm$est$b, rm$est$se)
            for (q in q_all) {
              expect_parity(setNames(a[[q]], q), setNames(sref[[q]], q), paste(lab, "Stata", q), p_rule = q == "pvalue")
              expect_parity(setNames(a[[q]], q), setNames(rref[[q]], q), paste(lab, "R", q), p_rule = q == "pvalue")
            }
            next
          }
          tab <- fl$margins[[s]][[ty]]
          sref <- lim_ref_inference(int_stata_family(st, data, fam, cs, "b")[eff_terms], int_stata_family(st, data, fam, cs, "se")[eff_terms])
          rref <- lim_ref_inference(setNames(rm$est$b, rm$est$term), setNames(rm$est$se, rm$est$term))
          for (q in q_all) {
            expect_parity(fr_est(tab, q), sref[[q]], paste(lab, "Stata", q), p_rule = q == "pvalue")
            expect_parity(fr_est(tab, q), rref[[q]], paste(lab, "R", q), p_rule = q == "pvalue")
          }
          Vm <- fl$margins[[s]][[paste0(ty, "_vcov")]]
          sv <- int_stata_family(st, data, fam, cs, "V")[as.vector(outer(eff_terms, eff_terms, paste, sep = "|"))]
          expect_parity_vcov(fr_est_vcov(Vm), sv, paste(lab, "Stata V"))
          expect_parity_vcov(fr_est_vcov(Vm), fr_ref_vcov(rm$V), paste(lab, "R V"))
          if (ty == "mem") {
            at <- fl$mem_at
            at_named <- c(x1 = at[["cov:x1"]], x2 = at[["cov:x2"]], `1.f1` = 1 - sum(at[grepl("^fac:", names(at))]),
                          `2.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[2])]],
                          `3.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[3])]])
            expect_parity(at_named, int_stata_family(st, data, fam, cs, "at")[names(at_named)], paste(lab, "Stata point"))
            expect_parity(at_named, rm$at[names(at_named)], paste(lab, "R point"))
          }
        }
      }
      expect_equal(fit$margins$xb$ame$estimate, fit$coefs$estimate[-1], tolerance = 1e-13)
    })
  }
}
