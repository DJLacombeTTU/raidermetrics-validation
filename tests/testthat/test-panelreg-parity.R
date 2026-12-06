# test-panelreg-parity.R
#
# panelreg_fit() against the Stata references of script 70 and the R
# references of script 71, for every case of the grid on sim_panel and
# sim_panel_unbal (PANEL_SPEC.md, Section 5, tests P-1 and P-2), under
# CONVENTIONS 7's rule (the covariance matrix's off-diagonal elements on the
# correlation scale): the coefficients, time effects and unit means with
# their SEs, t or z, p, CIs and df; the variance matrix; the fit statistics,
# the model test and the variance components; the specification tests (the
# F test of the unit effects, the LM test, the classic Hausman test with
# sigmamore, the robust Hausman test, the Mundlak test); the Panel Summary.

cases <- c("pool_model", "pool_cluster", "pool_pw", "pool2_cluster", "pool2_pw", "fe_model", "fe_cluster", "fe_pw", "fe2_model",
           "fe2_cluster", "fe2_pw", "re_model", "re_cluster", "re2_model", "re2_cluster", "cre_model", "cre_cluster", "cre2_model",
           "cre2_cluster", "be_model", "fd_model", "fd_cluster", "fd_pw", "fd2_cluster", "fd2_pw")
st <- pnl_stata()
counts <- c("N", "N_g", "N_clust", "df_r", "df_m", "df_b", "df_a", "g_min", "g_max", "df_mundlak", "haus_df", "haus_rank", "hr_df",
            "units", "T_min", "T_max", "gaps", "singletons")
p_names <- c("p", "p_f", "p_mundlak", "lm_p", "haus_p", "hr_p")

# The fit's statistics under Stata's names
pnl_fit_values <- function(f, case) {
  ft <- f$fit; vc <- f$varcomp; ts <- f$tests; est <- ft$estimator
  v <- c(N = ft$n, N_clust = if (ft$se_type == "cluster") ft$n_clusters else NA)
  if (est %in% c("pooled", "fd")) v <- c(v, df_r = ft$df, F = ft$test_stat, df_m = ft$test_df1, r2 = ft$r2, rss = ft$rss)
  if (est == "fe") {
    v <- c(v, N_g = ft$n_units, g_min = f$panel$T_min, g_avg = f$panel$T_mean, g_max = f$panel$T_max, df_r = ft$df, F = ft$test_stat,
           df_b = ft$test_df1, p = ft$test_p, r2_w = ft$r2_w, r2_b = ft$r2_b, r2_o = ft$r2_o, sigma_u = vc$sigma_u, sigma_e = vc$sigma_e,
           rho = vc$rho, corr = vc$corr, df_a = ft$n_units - 1, rss = ft$rss)
    if (!is.null(ts$F_f)) v <- c(v, F_f = ts$F_f$stat, p_f = ts$F_f$p)
  }
  if (est == "re") {
    v <- c(v, N_g = ft$n_units, g_min = f$panel$T_min, g_avg = f$panel$T_mean, g_max = f$panel$T_max, chi2 = ft$test_stat, p = ft$test_p,
           r2_w = ft$r2_w, r2_b = ft$r2_b, r2_o = ft$r2_o, sigma_u = vc$sigma_u, sigma_e = vc$sigma_e, rho = vc$rho)
    v <- c(v, if (vc$theta_constant) c(theta = vc$theta) else c(thta_min = vc$theta_min, thta_50 = vc$theta_median, thta_max = vc$theta_max))
    if (!is.null(ts$mundlak)) v <- c(v, chi2_mundlak = ts$mundlak$stat, df_mundlak = ts$mundlak$df, p_mundlak = ts$mundlak$p)
    if (!is.null(ts$lm)) v <- c(v, lm = ts$lm$stat, lm_p = ts$lm$p)
    h <- ts$hausman
    if (!is.null(h) && h$form == "classic") v <- c(v, haus_chi2 = h$stat, haus_df = h$df, haus_p = h$p, haus_rank = h$df)
    if (!is.null(h) && h$form == "robust") v <- c(v, hr_chi2 = h$stat, hr_df = h$df, hr_p = h$p)
  }
  if (est == "be") v <- c(v, N_g = ft$n_units, g_min = f$panel$T_min, g_avg = f$panel$T_mean, g_max = f$panel$T_max, df_r = ft$df,
                          F = ft$test_stat, p = ft$test_p, r2_b = ft$r2_b, r2_w = ft$r2_w, r2_o = ft$r2_o, rmse = ft$rmse)
  v[!is.na(v)]
}
compare_named <- function(a, ref, label) {
  common <- intersect(names(a), names(ref)[!is.na(ref)])
  for (q in common) {
    if (q %in% counts) expect_equal(unname(a[[q]]), unname(ref[[q]]), label = paste(label, q))
    else expect_parity(a[q], ref[q], paste(label, q), p_rule = q %in% p_names)
  }
  length(common)
}

for (D in c("b", "u")) {
  d <- pnl_data(D)
  for (cs in cases) {
    label <- paste(D, cs)
    f <- pnl_run_case(d, cs)
    r <- pnl_r(D, cs)
    s <- st[st$data == D & st$case == cs, ]

    test_that(paste(label, ": the coefficients and the variance match Stata and R"), {
      stat_q <- if (any(s$family == "coef" & s$quantity == "z")) "z" else "t"
      expect_identical(f$fit$stat_type, stat_q)
      for (q in c("b", "se", "stat", "pvalue", "ll", "ul", if (stat_q == "t") "df")) {
        sq <- if (q == "stat") stat_q else q
        sr <- s[s$family == "coef" & s$quantity == sq, ]
        ref_s <- setNames(sr$value, pnl_key(sr$term)); ref_s <- ref_s[!is.na(names(ref_s))]
        ref_r <- setNames(r$coef[[q]], pnl_key(r$coef$term))
        a <- pnl_est(f, q)
        expect_parity(a, ref_s, paste(label, "Stata", q), p_rule = q == "pvalue")
        expect_parity(a, ref_r, paste(label, "R", q), p_rule = q == "pvalue")
      }
      sv <- s[s$family == "vcov", ]
      expect_parity_vcov(pnl_est_vcov(f$vcov), pnl_vcov_ref(sv$term, sv$col, sv$value), paste(label, "Stata vcov"))
      rv <- r$V
      expect_parity_vcov(pnl_est_vcov(f$vcov),
                         setNames(as.vector(rv), paste(rep(pnl_key(rownames(rv)), times = ncol(rv)), rep(pnl_key(colnames(rv)), each = nrow(rv)), sep = "|")),
                         paste(label, "R vcov"))
    })

    test_that(paste(label, ": the fit statistics, the variance components and the tests match Stata and R"), {
      a <- pnl_fit_values(f, cs)
      sf <- s[s$family %in% c("fit", "test") & !is.na(s$value), ]
      ref_s <- setNames(sf$value, sf$quantity)
      n_s <- compare_named(a, ref_s, paste(label, "Stata"))
      n_r <- compare_named(a, c(r$fit, r$test), paste(label, "R"))
      expect_gt(n_s, 3)
      expect_gt(n_r, 3)
    })
  }

  test_that(paste(D, ": the Panel Summary matches Stata and R"), {
    f <- pnl_run_case(d, "fe_model")
    a <- c(units = f$panel$units, N = f$panel$n_rows, T_min = f$panel$T_min, T_mean = f$panel$T_mean, T_max = f$panel$T_max,
           gaps = f$panel$gaps, singletons = f$panel$singletons)
    sp <- st[st$data == D & st$case == "panel", ]
    expect_equal(compare_named(a, setNames(sp$value, sp$quantity), paste(D, "panel Stata")), 7)
    expect_equal(compare_named(a, pnl_r(D, "fe_model")$panel, paste(D, "panel R")), 7)
    expect_equal(f$panel$period, 1)
    expect_identical(f$panel$balanced, D == "b")
  })

  test_that(paste(D, ": the robust Hausman test and the Mundlak test are the same statistic (P2-D1)"), {
    h <- pnl_run_case(d, "re_cluster")$tests$hausman
    m <- pnl_run_case(d, "cre_cluster")$tests$mundlak
    expect_identical(h$form, "robust")
    expect_parity(c(x = h$stat), c(x = m$stat), paste(D, "robust Hausman against Mundlak"))
    expect_equal(h$df, m$df)
  })

  test_that(paste(D, ": fixed effects with the time-invariant covariates included omits them and keeps the slopes"), {
    f0 <- pnl_run_case(d, "fe_model")
    f1 <- panelreg_fit(d, "savings_pct", "household", "year", c("income_k", "debt_ratio", "educ_yrs"), c("employment", "region"), "fe",
                       seType = "model")
    expect_equal(pnl_est(f1, "b"), pnl_est(f0, "b"), tolerance = 1e-12)
    note <- Filter(function(n) n$code == "time_invariant_omitted", f1$notes)
    expect_length(note, 1)
    expect_setequal(note[[1]]$data$keys, c("cov:educ_yrs", raidermetrics:::term_key_fac("region", pnl_reg[2:4])))
    expect_true(all(f1$coefs$omit_reason[f1$coefs$variable %in% c("educ_yrs", "region") & f1$coefs$type != "intercept"] %in% c("time_invariant")))
  })
}
