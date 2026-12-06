# test-ordreg-parity-r.R
#
# Test 2 (ORDINAL_SPEC.md, Section 5), proportional odds: ordreg_fit()
# against the R references of validation/23_r_ordinal_reference.R (clm, the
# sandwich, marginaleffects and the analytic margins, Brant's formula), for
# the same models as the Stata parity test, under the same decision rule.

datasets <- list(ord = read_sim_ordinal(), npo = read_sim_ordinal("sim_ordinal_npo"))
plan <- rbind(expand.grid(data = "ord", link = c("logit", "probit"), case = ordreg_cases, stringsAsFactors = FALSE),
              expand.grid(data = "npo", link = c("logit", "probit"), case = "oim", stringsAsFactors = FALSE))

for (i in seq_len(nrow(plan))) {
  dn <- plan$data[i]
  link <- plan$link[i]
  case <- plan$case[i]
  d <- datasets[[dn]]
  label <- paste("R", dn, link, case)
  weighted <- startsWith(case, "pw_")

  test_that(paste(label, ": every quantity of the R reference"), {
    fit <- ordreg_main_fit(d, link, case, dep = "y_ord")
    r <- read_ordreg_r(dn, link, case)
    expect_ord_table(function(q) ord_est_coef(fit, q, d), r, "coef", label)
    expect_parity(ord_est_vcov(fit$vcov, d), ord_ref_vec(r, "coef", "V"), paste(label, "V"))
    fs <- r[r$block == "fit", ]
    for (q in fs$quantity) {
      expect_parity(setNames(ord_est_fit(fit)[[q]], q), setNames(as.numeric(fs$value[fs$quantity == q]), q),
                    paste(label, q), p_rule = (q == "p"))
    }
    if (link == "logit") {
      for (q in names(ord_cols)) {
        rv <- ord_ref_vec(r, "or", q)
        expect_parity(ord_est_tab(fit$odds_ratios, q, d), rv[!startsWith(names(rv), "cut")], paste(label, "or", q),
                      p_rule = (q == "pvalue"))
      }
    }
    expect_ord_table(function(q) ord_est_tab(fit$ame, q, d), r, "ame", label)
    expect_ord_table(function(q) ord_est_tab(fit$mem, q, d), r, "mem", label)
    expect_ord_table(function(q) ord_est_tab(fit$pred_probs, q, d), r, "pm", label)
    expect_parity(ord_est_at(fit), ord_ref_vec(r, "mem", "at"), paste(label, "at"))
    if (!weighted) {
      ic <- r[r$block == "ic", ]
      ic_ref <- setNames(as.numeric(ic$value), ic$quantity)
      ic_est <- c(N = fit$fit$n, ll0 = fit$fit$ll0, ll = fit$fit$ll, df = fit$fit$n_params, AIC = fit$fit$aic, BIC = fit$fit$bic)
      expect_parity(ic_est[names(ic_ref)], ic_ref, paste(label, "ic"))
    }
    br <- r[r$block == "brant" & r$quantity != "chi2_oparallel", ]
    if (nrow(br)) {
      for (q in c("chi2", "df", "p")) {
        expect_parity(ord_est_brant(fit, q, d), ord_ref_vec(br, "brant", q), paste(label, "brant", q), p_rule = (q == "p"))
      }
    }
  })
}
