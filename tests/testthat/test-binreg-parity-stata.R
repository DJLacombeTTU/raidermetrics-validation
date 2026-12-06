# test-binreg-parity-stata.R
#
# Test 1 (LOGIT_SPEC.md, Section 5): binreg_fit() against the Stata
# references of validation/15_stata_binary_reference.do, for logit and probit
# under OIM, robust and clustered SEs, unweighted and with [pweight=w], under
# the decision rule of CONVENTIONS.md, Section 7 (parity_ok()). Every family:
# the coefficients and their variance, the fit statistics, odds ratios,
# AMEs, marginal effects at the means (and their evaluation point),
# predictive margins, classification at 0.5 and 0.3, AUC, and AIC/BIC.

d <- read_sim_binary()
st <- lapply(setNames(nm = c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "class", "roc", "ic")), read_binreg_stata)
pick <- function(x, model, case) {
  x[x$model == model & x$se_type == sub("pw_", "", case) & x$weights == if (startsWith(case, "pw_")) "w" else "none", ]
}

for (model in c("logit", "probit")) {
  for (case in binreg_cases) {
    label <- paste("Stata", model, case)
    weighted <- startsWith(case, "pw_")

    test_that(paste(label, ": coefficients, variance, fit, odds ratios and margins"), {
      fit <- binreg_main_fit(d, model, case)
      expect_table_parity(fit$coefs, pick(st$coef, model, case), "coef", label, d)
      expect_parity(est_vcov(fit$vcov, d), ref_vec(pick(st$vcov, model, case), "coef", "V"), paste(label, "V"))

      fs <- pick(st$fit, model, case)
      for (q in c("N", "N_clust", "ll", "ll_0", "chi2", "df_m", "p", "r2_p", "rank", "sum_w")) {
        expect_parity(setNames(est_fit(fit)[[q]], q), setNames(as.numeric(fs$value[fs$quantity == q]), q),
                      paste(label, q), p_rule = (q == "p"))
      }
      expect_identical(fit$fit$chi2_type, fs$strvalue[fs$quantity == "chi2type"])

      if (model == "logit") {
        expect_table_parity(fit$odds_ratios, pick(st$or, model, case), "or", label, d)
      } else {
        expect_null(fit$odds_ratios)
      }
      expect_table_parity(fit$ame, pick(st$ame, model, case), "ame", label, d)
      expect_table_parity(fit$mem, pick(st$mem, model, case), "mem", label, d)
      expect_table_parity(fit$pred_margins, pick(st$pm, model, case), "pm", label, d)
      for (b in c("ame", "mem", "pm")) {
        V <- fit[[paste0(if (b == "pm") "pm" else b, "_vcov")]]
        expect_parity(est_vcov(V, d), ref_vec(pick(st$vcov, model, case), b, "V"), paste(label, b, "V"))
      }

      # The evaluation point of the effects at the means: the weighted
      # column means, the base level's proportion being 1 minus the others
      at <- fit$mem_at
      at_est <- c(x1 = at[["cov:x1"]], x2 = at[["cov:x2"]],
                  "2.f1" = at[[raidermetrics:::term_key_fac("f1", "Middle income")]],
                  "3.f1" = at[[raidermetrics:::term_key_fac("f1", "High income")]])
      at_est["1.f1"] <- 1 - at_est[["2.f1"]] - at_est[["3.f1"]]
      expect_parity(at_est, ref_vec(pick(st$mem, model, case), "mem", "at", drop_base = FALSE), paste(label, "at"))
    })

    if (!weighted) {
      test_that(paste(label, ": classification, AUC, AIC and BIC"), {
        for (cut in c("0.5", "0.3")) {
          fit <- binreg_main_fit(d, model, case, cutoff = as.numeric(cut))
          cl <- pick(st$class, model, case)
          ref <- setNames(as.numeric(cl$value[cl$col == cut]), cl$quantity[cl$col == cut])
          expect_parity(est_class(fit$classification)[names(ref)], ref, paste(label, "class", cut))
        }
        ro <- pick(st$roc, model, case)
        expect_parity(c(area = fit$auc), c(area = as.numeric(ro$value[ro$quantity == "area"])), paste(label, "AUC"))
        ic <- pick(st$ic, model, case)
        ic_ref <- setNames(as.numeric(ic$value), ic$quantity)
        ic_est <- c(N = fit$fit$n, ll0 = fit$fit$ll0, ll = fit$fit$ll, df = fit$fit$k, AIC = fit$fit$aic, BIC = fit$fit$bic)
        expect_parity(ic_est[names(ic_ref)], ic_ref, paste(label, "ic"))
      })
    } else {
      test_that(paste(label, ": AIC, BIC, classification and AUC are not reported with weights"), {
        fit <- binreg_main_fit(d, model, case)
        expect_true(is.na(fit$fit$aic))
        expect_true(is.na(fit$fit$bic))
        expect_null(fit$classification)
        expect_true(is.na(fit$auc))
        # Stata refuses estat classification and lroc after pweights (r(101))
        expect_identical(as.numeric(pick(st$class, model, case)$value), 101)
        expect_identical(as.numeric(pick(st$roc, model, case)$value), 101)
      })
      test_that(paste(label, ": Stata's weighted AIC and BIC"), {
        skip("undefined under probability weights (CONVENTIONS 4)")
      })
    }
  }
}
