# test-binreg-parity-r.R
#
# Test 2 (LOGIT_SPEC.md, Section 5): binreg_fit() against the independent R
# references of validation/16_r_binary_reference.R (glm(), sandwich,
# marginaleffects), under the decision rule of CONVENTIONS.md, Section 7. The
# R reference computes AUC by the trapezoid rule over the empirical ROC
# curve; the estimator computes it from average ranks, and the two must
# agree.

d <- read_sim_binary()

for (model in c("logit", "probit")) {
  for (case in binreg_cases) {
    label <- paste("R", model, case)
    weighted <- startsWith(case, "pw_")

    test_that(paste(label, ": every quantity the R reference holds"), {
      r <- read_binreg_r(model, case)
      fit <- binreg_main_fit(d, model, case)
      expect_table_parity(fit$coefs, r, "coef", label, d)
      expect_parity(est_vcov(fit$vcov, d), ref_vec(r, "coef", "V"), paste(label, "V"))
      fr <- r[r$block == "fit", ]
      for (q in fr$quantity) {
        expect_parity(setNames(est_fit(fit)[[q]], q), setNames(fr$value[fr$quantity == q], q),
                      paste(label, q), p_rule = (q == "p"))
      }
      if (model == "logit") expect_table_parity(fit$odds_ratios, r, "or", label, d)
      expect_table_parity(fit$ame, r, "ame", label, d)
      expect_table_parity(fit$mem, r, "mem", label, d)
      expect_table_parity(fit$pred_margins, r, "pm", label, d)

      ic <- r[r$block == "ic", ]
      if (weighted) {
        # The R reference holds the pseudo-likelihood criteria; the estimator
        # reports neither (CONVENTIONS 4)
        expect_true(is.na(fit$fit$aic) && is.na(fit$fit$bic))
      } else {
        ic_est <- c(N = fit$fit$n, ll0 = fit$fit$ll0, ll = fit$fit$ll, df = fit$fit$k, AIC = fit$fit$aic, BIC = fit$fit$bic)
        expect_parity(ic_est[ic$quantity], setNames(ic$value, ic$quantity), paste(label, "ic"))
        for (cut in c("0.5", "0.3")) {
          fc <- binreg_main_fit(d, model, case, cutoff = as.numeric(cut))
          cl <- r[r$block == "class" & r$col == cut, ]
          expect_parity(est_class(fc$classification)[cl$quantity], setNames(cl$value, cl$quantity),
                        paste(label, "class", cut))
        }
        # Average ranks against the trapezoid rule
        area <- r$value[r$block == "roc" & r$quantity == "area"]
        expect_parity(c(area = fit$auc), c(area = area), paste(label, "AUC, ranks against trapezoid"))
      }
    })
  }
}

test_that("AUC from average ranks equals the trapezoid rule when fitted probabilities are tied", {
  # The trapezoid rule over the empirical ROC curve, written independently
  trapezoid <- function(p, y) {
    th <- sort(unique(p), decreasing = TRUE)
    tpr <- c(0, vapply(th, function(t) mean(p[y == 1] >= t), 0))
    fpr <- c(0, vapply(th, function(t) mean(p[y == 0] >= t), 0))
    sum(diff(fpr) * (utils::head(tpr, -1) + utils::tail(tpr, -1)) / 2)
  }
  p <- c(0.1, 0.2, 0.2, 0.2, 0.4, 0.4, 0.7, 0.9, 0.9, 0.3)
  y <- c(0, 0, 1, 0, 1, 0, 1, 1, 0, 1)
  expect_equal(raidermetrics:::binreg_auc(p, y), trapezoid(p, y), tolerance = 1e-15)
  # A factor-only model has heavily tied fitted probabilities
  fit <- binreg_fit(d, "ybin", factors = "f1")
  expect_equal(fit$auc, trapezoid(fit$fitted, d$ybin), tolerance = 1e-14)
})
