# test-ordreg-parity-stata.R
#
# Test 1 (ORDINAL_SPEC.md, Section 5), proportional odds: ordreg_fit()
# against the Stata references of validation/22_stata_ordinal_reference.do,
# for logit and probit under OIM, robust and clustered SEs, unweighted and
# with [pweight=w], on sim_ordinal, and under OIM on sim_ordinal_npo (the null
# of the constraint tests), under the decision rule of CONVENTIONS.md,
# Section 7 (parity_ok()). Every family: coefficients, thresholds and their
# variance, the fit statistics, odds ratios, AMEs, MEMs (and their evaluation
# point) and predicted probabilities with their variance matrices, estat ic,
# and the Brant test.

st <- lapply(setNames(nm = c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "ic", "brant")), read_ordreg_stata)
datasets <- list(ord = read_sim_ordinal(), npo = read_sim_ordinal("sim_ordinal_npo"))
plan <- rbind(expand.grid(data = "ord", link = c("logit", "probit"), case = ordreg_cases, stringsAsFactors = FALSE),
              expand.grid(data = "npo", link = c("logit", "probit"), case = "oim", stringsAsFactors = FALSE))

for (i in seq_len(nrow(plan))) {
  dn <- plan$data[i]
  link <- plan$link[i]
  case <- plan$case[i]
  d <- datasets[[dn]]
  label <- paste("Stata", dn, link, case)
  weighted <- startsWith(case, "pw_")

  test_that(paste(label, ": coefficients, thresholds, variance, fit, odds ratios and margins"), {
    fit <- ordreg_main_fit(d, link, case)
    ref <- function(f) pick_ord(st[[f]], dn, link, case)
    expect_ord_table(function(q) ord_est_coef(fit, q, d), ref("coef"), "coef", label)
    expect_parity(ord_est_vcov(fit$vcov, d), ord_ref_vec(ref("vcov"), "coef", "V"), paste(label, "V"))

    fs <- ref("fit")
    for (q in c("N", "N_clust", "ll", "ll_0", "chi2", "df_m", "p", "r2_p", "rank", "k_cat", "sum_w")) {
      expect_parity(setNames(ord_est_fit(fit)[[q]], q), setNames(as.numeric(fs$value[fs$quantity == q]), q),
                    paste(label, q), p_rule = (q == "p"))
    }
    for (q in c("N", "N_clust", "df_m", "rank", "k_cat")) {
      expect_identical(unname(ord_est_fit(fit)[[q]]), as.numeric(fs$value[fs$quantity == q]), label = paste(label, q, "exact"))
    }
    expect_identical(fit$fit$chi2_type, fs$strvalue[fs$quantity == "chi2type"])

    if (link == "logit") {
      orr <- ref("or")
      for (q in names(ord_cols)) {
        r <- ord_ref_vec(orr, "or", q)
        expect_parity(ord_est_tab(fit$odds_ratios, q, d), r[!startsWith(names(r), "cut")], paste(label, "or", q),
                      p_rule = (q == "pvalue"))
      }
    } else {
      expect_null(fit$odds_ratios)
    }
    expect_ord_table(function(q) ord_est_tab(fit$ame, q, d), ref("ame"), "ame", label)
    expect_ord_table(function(q) ord_est_tab(fit$mem, q, d), ref("mem"), "mem", label)
    expect_ord_table(function(q) ord_est_tab(fit$pred_probs, q, d), ref("pm"), "pm", label)
    expect_parity(ord_est_at(fit), ord_ref_vec(ref("mem"), "mem", "at"), paste(label, "at"))
    for (b in c("ame", "mem", "pm")) {
      expect_parity(ord_est_vcov(fit[[paste0(b, "_vcov")]], d), ord_ref_vec(ref("vcov"), b, "V"), paste(label, b, "V"))
    }

    # Each term's effects sum to zero across the categories, and so do
    # their Jacobian rows (through the variance)
    for (tab in list(fit$ame, fit$mem)) {
      sums <- tapply(tab$estimate, tab$term_key, sum)
      expect_true(all(abs(sums) <= 1e-14), label = paste(label, "effects sum to zero"))
    }

    if (!weighted) {
      ic <- ref("ic")
      ic_ref <- setNames(as.numeric(ic$value), ic$quantity)
      ic_est <- c(N = fit$fit$n, ll0 = fit$fit$ll0, ll = fit$fit$ll, df = fit$fit$n_params, AIC = fit$fit$aic, BIC = fit$fit$bic)
      expect_parity(ic_est[names(ic_ref)], ic_ref, paste(label, "ic"))
    } else {
      expect_true(is.na(fit$fit$aic))
      expect_true(is.na(fit$fit$bic))
    }

    if (link == "logit" && case == "oim") {
      br <- st$brant[st$brant$data == dn & st$brant$quantity != "chi2_oparallel", ]
      expect_identical(fit$brant$status, "ok")
      for (q in c("chi2", "df", "p")) {
        expect_parity(ord_est_brant(fit, q, d), ord_ref_vec(br, "brant", q), paste(label, "brant", q), p_rule = (q == "p"))
      }
    } else {
      expect_identical(fit$brant$status, "not_applicable")
    }
  })

  if (weighted) {
    test_that(paste(label, ": Stata's weighted AIC and BIC"), {
      skip("undefined under probability weights (CONVENTIONS 4)")
    })
  }
}
