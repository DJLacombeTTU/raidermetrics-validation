# test-fracreg-parity.R
#
# fracreg_fit() against the Stata references of script 39 and the R
# references of script 40, for every case of the grid: both links x
# model-based, robust, clustered, weighted robust and weighted clustered
# (FRACTIONAL_SPEC.md, Section 5, tests 1 and 2), under CONVENTIONS 7's rule
# (expect_parity()): coefficients, SEs, z, p, CIs, the variance matrix, odds
# ratios (logit), AMEs, MEMs (and their evaluation point), predictive margins
# with their variance matrices, the log pseudolikelihood, the intercept-only
# and saturated values, the deviances and the deviance R2, the Wald model
# test, N and the clusters. Also: the model-based SEs equal glm's at scale 1.

d <- read_sim_fr()
st <- list()
for (f in c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "mlcheck")) st[[f]] <- read_fr_stata(f)
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
coef_terms <- c("_cons", "x1", "x2", "2.f1", "3.f1")
eff_terms <- c("x1", "x2", "2.f1", "3.f1")
pm_terms <- c("1.f1", "2.f1", "3.f1")

# The predictive-margins and effects tables, named as the references name them
fr_pm_names <- function(tab) paste0(match(tab$level, fr_f1_levels), ".f1")

for (link in c("logit", "probit")) {
  for (cs in cases) {
    fit <- fr_main_fit(d, cs, link)
    r <- read_fr_r(link, cs)
    label <- paste(link, cs)

    test_that(paste(label, ": coefficients, variance and odds ratios match Stata and R"), {
      expect_identical(fit$fit$link, link)
      expect_identical(fit$fit$se_type, sub("pw_", "", cs))
      # The Hessian check: the information at the estimate is positive definite
      expect_gt(fit$fit$min_eigen, 0)
      # The rank shortcut applies: the separation check does not decide
      expect_false(fit$fit$separation$applied)
      for (q in names(fr_cols)) {
        expect_parity(fr_est(fit$coefs, q), fr_drop_base(fr_stata_family(st$coef, link, cs, q), coef_terms),
                      paste(label, "Stata coef", q), p_rule = q == "pvalue")
        expect_parity(fr_est(fit$coefs, q), setNames(r$coef[[q]], r$coef$term), paste(label, "R coef", q), p_rule = q == "pvalue")
        if (link == "logit") {
          expect_parity(fr_est(fit$odds_ratios, q), fr_drop_base(fr_stata_family(st$or, link, cs, q), coef_terms),
                        paste(label, "Stata odds ratios", q), p_rule = q == "pvalue")
          expect_parity(fr_est(fit$odds_ratios, q), setNames(r$or[[q]], r$or$term), paste(label, "R odds ratios", q), p_rule = q == "pvalue")
        }
      }
      if (link == "probit") expect_null(fit$odds_ratios)
      sv <- fr_stata_family(st$vcov, link, cs, "V")
      keep <- outer(coef_terms, coef_terms, paste, sep = "|")
      expect_parity(fr_est_vcov(fit$vcov), sv[as.vector(keep)], paste(label, "Stata vcov"))
      expect_parity(fr_est_vcov(fit$vcov), fr_ref_vcov(r$V), paste(label, "R vcov"))
    })

    test_that(paste(label, ": marginal effects and predictive margins match Stata and R"), {
      for (m in c("ame", "mem")) {
        tab <- fit[[m]]
        for (q in c("b", "se", "pvalue", "ll", "ul")) {
          expect_parity(fr_est(tab, q), fr_drop_base(fr_stata_family(st[[m]], link, cs, q), eff_terms),
                        paste(label, "Stata", m, q), p_rule = q == "pvalue")
          expect_parity(fr_est(tab, q), setNames(r[[m]]$est[[q]], r[[m]]$est$term), paste(label, "R", m, q), p_rule = q == "pvalue")
        }
        Vm <- fit[[paste0(m, "_vcov")]]
        sv <- fr_stata_family(st[[m]], link, cs, "V")
        expect_parity(fr_est_vcov(Vm), sv[as.vector(outer(eff_terms, eff_terms, paste, sep = "|"))], paste(label, "Stata", m, "V"))
        expect_parity(fr_est_vcov(Vm), fr_ref_vcov(r[[m]]$V), paste(label, "R", m, "V"))
      }
      # The MEMs' evaluation point: the weighted means, each factor level at its share
      at <- fit$mem_at
      at_named <- c(x1 = at[["cov:x1"]], x2 = at[["cov:x2"]],
                    `1.f1` = 1 - sum(at[grepl("^fac:", names(at))]),
                    `2.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[2])]],
                    `3.f1` = at[[raidermetrics:::term_key_fac("f1", fr_f1_levels[3])]])
      expect_parity(at_named, fr_stata_family(st$mem, link, cs, "at")[names(at_named)], paste(label, "Stata MEM point"))
      expect_parity(at_named, r$mem$at[names(at_named)], paste(label, "R MEM point"))
      pm <- fit$pred_margins
      for (q in c("b", "se", "pvalue", "ll", "ul")) {
        a <- setNames(pm[[fr_cols[[q]]]], fr_pm_names(pm))
        expect_parity(a, fr_stata_family(st$pm, link, cs, q)[pm_terms], paste(label, "Stata pm", q), p_rule = q == "pvalue")
        expect_parity(a, setNames(r$pm$est[[q]], r$pm$est$term), paste(label, "R pm", q), p_rule = q == "pvalue")
      }
      Vp <- fit$pm_vcov
      nm <- fr_pm_names(pm)
      Vp_named <- setNames(as.vector(Vp), paste(rep(nm, times = ncol(Vp)), rep(nm, each = nrow(Vp)), sep = "|"))
      expect_parity(Vp_named, fr_stata_family(st$pm, link, cs, "V")[as.vector(outer(pm_terms, pm_terms, paste, sep = "|"))],
                    paste(label, "Stata pm V"))
      expect_parity(Vp_named, fr_ref_vcov(r$pm$V), paste(label, "R pm V"))
    })

    test_that(paste(label, ": fit statistics, the deviance R2 and the Wald test match Stata and R"), {
      f <- fit$fit
      sf <- function(q) fr_stata_scalar(st$fit, link, cs, q)
      expect_identical(as.numeric(f$n), sf("N"))
      expect_identical(as.numeric(f$n), unname(r$fit[["N"]]))
      if (f$se_type == "cluster") {
        expect_identical(as.numeric(f$n_clusters), sf("N_clust"))
        expect_identical(as.numeric(f$n_clusters), unname(r$fit[["N_clust"]]))
      }
      pairs <- list(ll = c("ll", "ll"), ll0 = c("ll_0_closed", "ll_0"), ll_sat = c("ll_sat", "ll_sat"),
                    deviance = c("deviance", "deviance"), deviance0 = c("deviance_0", "deviance_0"),
                    r2_dev = c("r2_dev", "r2_dev"), chi2 = c("wald_chi2", "wald_chi2"))
      for (nm in names(pairs)) {
        expect_parity(setNames(f[[nm]], nm), setNames(sf(pairs[[nm]][1]), nm), paste(label, "Stata", nm))
        expect_parity(setNames(f[[nm]], nm), setNames(unname(r$fit[[pairs[[nm]][2]]]), nm), paste(label, "R", nm))
      }
      # fracreg's own e(ll_0) (an intercept-only fit) and glm's deviances
      expect_parity(c(ll0 = f$ll0), c(ll0 = sf("ll_0")), paste(label, "Stata e(ll_0)"))
      expect_parity(c(D = f$deviance), c(D = sf("deviance_glm")), paste(label, "Stata glm deviance"))
      expect_parity(c(D0 = f$deviance0), c(D0 = sf("deviance_0_glm")), paste(label, "Stata glm null deviance"))
      expect_parity(c(p = f$chi2_p), c(p = sf("wald_p")), paste(label, "Stata Wald p"), p_rule = TRUE)
      expect_identical(as.numeric(f$chi2_df), sf("wald_df"))
      expect_identical(f$chi2_type, "Wald")
      if (cs != "oim") expect_parity(c(chi2 = f$chi2), c(chi2 = sf("chi2")), paste(label, "Stata e(chi2)"))
      if (startsWith(cs, "pw_")) expect_parity(c(W = f$sum_w), c(W = sf("sum_w")), paste(label, "sum of weights"))
    })
  }
}

test_that("the outcome summary counts the rows at 0, between 0 and 1, and at 1", {
  fit <- fr_main_fit(d, "robust", "logit")
  os <- fit$outcome_summary
  y <- d$stock_share
  expect_identical(os$key, c("zero", "interior", "one"))
  expect_identical(os$n, c(sum(y == 0), sum(y > 0 & y < 1), sum(y == 1)))
  expect_equal(sum(os$percent), 100)
  expect_true(all(is.na(os$weighted_share)))
  fw <- fr_main_fit(d, "pw_robust", "logit")
  expect_equal(fw$outcome_summary$weighted_share, c(sum(d$w[y == 0]), sum(d$w[y > 0 & y < 1]), sum(d$w[y == 1])) / sum(d$w))
  expect_equal(fw$fit$y_mean, sum(d$w * y) / sum(d$w))
})

test_that("the model-based SEs equal glm's at scale 1", {
  # Stata: script 39 asserted fracreg's e(V_modelbased) = glm's default OIM
  # variance within 1e-10; the oim case's SEs above are those
  for (link in c("logit", "probit")) {
    expect_lt(fr_stata_scalar(st$fit, link, "oim", "mreldif_V_glm"), 1e-10)
    expect_lt(fr_stata_scalar(st$fit, link, "oim", "maxrel_se_glm"), 1e-10)
  }
  # R: for the logit the observed and expected information coincide, so
  # glm(binomial)'s SEs at dispersion 1 are the model-based SEs
  fit <- fr_main_fit(d, "oim", "logit")
  g <- suppressWarnings(stats::glm(stock_share ~ x1 + x2 + f1, family = stats::quasibinomial("logit"), data = d,
                                   control = stats::glm.control(epsilon = 1e-14, maxit = 100)))
  se_glm <- summary(g, dispersion = 1)$coefficients[, "Std. Error"]
  names(se_glm) <- c("_cons", "x1", "x2", "2.f1", "3.f1")
  expect_parity(fr_est(fit$coefs, "se"), se_glm, "logit model-based SEs against glm at scale 1")
})

test_that("the evaluator fracml reproduced fracreg on the whole grid (script 39)", {
  for (link in c("logit", "probit")) for (cs in cases) {
    for (q in c("mreldif_b", "mreldif_V", "reldif_ll")) expect_lt(fr_stata_scalar(st$mlcheck, link, cs, q), 1e-10)
    expect_identical(fr_stata_scalar(st$mlcheck, link, cs, "converged"), 1)
  }
})
