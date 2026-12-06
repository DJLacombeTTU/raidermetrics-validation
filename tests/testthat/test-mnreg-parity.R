# test-mnreg-parity.R
#
# mnreg_fit() against the Stata references of script 31 and the R references
# of script 32, for every case of the grid: for each link, OIM, robust,
# clustered, weighted robust and weighted clustered with base Car; with base
# Train, the logit's OIM and clustered cases and the probit's OIM case
# (MULTINOMIAL_SPEC.md, Section 5, tests 1 and 2), under CONVENTIONS 7's rule
# (expect_parity()). The probit's Stata reference is mprobit at
# intpoints(100) (MD4), whose model test is Wald even under OIM: under OIM
# the package's LR test is compared with script 31's lr_model, 2 (ll - ll0)
# with ll0 from Stata's constant-only fit, and mprobit stores no e(ll_0) or
# e(r2_p), so McFadden's R2 is compared with script 31's r2_mcfadden.

d <- read_sim_mn()
st <- list()
for (f in c("coef", "vcov", "fit", "rrr", "ame", "mem", "pm", "ic", "ptest", "ctest")) st[[f]] <- read_mn_stata(f)
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
grid <- rbind(data.frame(link = "logit", case = cases, base = 1), data.frame(link = "logit", case = c("oim", "cluster"), base = 3),
              data.frame(link = "probit", case = cases, base = 1), data.frame(link = "probit", case = "oim", base = 3))
fits <- lapply(seq_len(nrow(grid)), function(i) mn_main_fit(d, grid$case[i], mn_labels[grid$base[i]], link = grid$link[i]))

for (i in seq_len(nrow(grid))) {
  cs <- grid$case[i]
  b <- grid$base[i]
  link <- grid$link[i]
  fit <- fits[[i]]
  sc <- sprintf("%s_%s_b%d", link, cs, b)
  r <- read_mn_r(cs, b, link)
  label <- sprintf("%s %s, base %s", link, cs, mn_labels[b])

  test_that(paste(label, ": coefficients, variance and relative risk ratios match Stata and R"), {
    expect_identical(fit$fit$base_label, mn_labels[b])
    expect_identical(fit$fit$link, link)
    # The Hessian check: the information at the estimate is positive definite
    expect_gt(fit$fit$min_eigen, 0)
    for (q in names(mn_cols)) {
      expect_parity(mn_est_coef(fit$coefs, q), mn_ref(st$coef, sc, q), paste(label, "Stata coef", q), p_rule = q == "pvalue")
      expect_parity(mn_est_coef(fit$coefs, q), setNames(r$coef[[q]], r$coef$term), paste(label, "R coef", q), p_rule = q == "pvalue")
      if (link == "logit") {
        expect_parity(mn_est_coef(fit$rrr, q), mn_ref(st$rrr, sc, q), paste(label, "Stata rrr", q), p_rule = q == "pvalue")
        expect_parity(mn_est_coef(fit$rrr, q), setNames(r$rrr[[q]], r$rrr$term), paste(label, "R rrr", q), p_rule = q == "pvalue")
      }
    }
    if (link == "probit") expect_null(fit$rrr)
    expect_parity(mn_est_vcov(fit$vcov), mn_ref(st$vcov, sc, "V"), paste(label, "Stata vcov"))
    expect_parity(mn_est_vcov(fit$vcov), mn_est_vcov_names(r$vcov), paste(label, "R vcov"))
  })

  test_that(paste(label, ": fit statistics match Stata and R"), {
    f <- fit$fit
    sf <- function(q) st$fit$value[st$fit$case == sc & st$fit$quantity == q]
    expect_identical(as.numeric(f$n), sf("N"))
    if (f$se_type == "cluster") expect_identical(as.numeric(f$n_clusters), sf("N_clust"))
    expect_parity(c(ll = f$ll), c(ll = sf("ll")), paste(label, "ll"))
    expect_parity(c(ll0 = f$ll0), c(ll0 = sf("ll0_null_fit")), paste(label, "ll0"))
    if (link == "logit") expect_parity(c(ll0 = f$ll0), c(ll0 = sf("ll_0")), paste(label, "ll_0"))
    stata_chi2 <- if (link == "probit" && cs == "oim") sf("lr_model") else sf("chi2")
    expect_parity(c(chi2 = f$chi2), c(chi2 = stata_chi2), paste(label, "model chi2"))
    expect_identical(as.numeric(f$chi2_df), sf("df_m"))
    expect_identical(f$chi2_type, if (cs == "oim") "LR" else "Wald")
    expect_parity(c(r2 = f$r2_p), c(r2 = sf(if (link == "logit") "r2_p" else "r2_mcfadden")), paste(label, "pseudo R2"))
    expect_parity(c(chi2 = f$chi2), c(chi2 = r$fit$chi2), paste(label, "R model chi2"))
    if (!f$weighted) {
      si <- function(q) st$ic$value[st$ic$case == sc & st$ic$quantity == q]
      expect_parity(c(aic = f$aic, bic = f$bic), c(aic = si("AIC"), bic = si("BIC")), paste(label, "AIC BIC"))
    } else {
      expect_true(is.na(f$aic) && is.na(f$bic))
    }
  })

  # Stata's margins are at base 1 for every case, and at base 3 for OIM only
  if (any(st$ame$case == sc)) test_that(paste(label, ": AMEs, MEMs and predictive margins match Stata and R"), {
    for (q in names(mn_cols)) {
      pr <- q == "pvalue"
      expect_parity(mn_est_margin(fit$ame, q), mn_ref(st$ame, sc, q), paste(label, "Stata AME", q), p_rule = pr)
      expect_parity(mn_est_margin(fit$mem, q), mn_ref(st$mem, sc, q), paste(label, "Stata MEM", q), p_rule = pr)
      expect_parity(mn_est_margin(fit$pred_probs, q, pm = TRUE), mn_ref(st$pm, sc, q), paste(label, "Stata PM", q), p_rule = pr)
      expect_parity(mn_est_margin(fit$ame, q), setNames(r$ame[[q]], r$ame$term), paste(label, "R AME", q), p_rule = pr)
      expect_parity(mn_est_margin(fit$mem, q), setNames(r$mem[[q]], r$mem$term), paste(label, "R MEM", q), p_rule = pr)
      expect_parity(mn_est_margin(fit$pred_probs, q, pm = TRUE), setNames(r$pm[[q]], r$pm$term), paste(label, "R PM", q), p_rule = pr)
    }
    at <- st$mem[st$mem$case == sc & st$mem$quantity == "at", ]
    ours <- c("at:x1" = fit$mem_at[["cov:x1"]], "at:x2" = fit$mem_at[["cov:x2"]],
              "at:2.f1" = fit$mem_at[[raidermetrics:::term_key_fac("f1", "Middle income")]],
              "at:3.f1" = fit$mem_at[[raidermetrics:::term_key_fac("f1", "High income")]])
    expect_parity(ours, setNames(at$value, at$term)[names(ours)], paste(label, "MEM evaluation point"))
    # Each term's effects sum to zero across the outcomes
    sums <- tapply(fit$ame$estimate, fit$ame$term_key, sum)
    expect_true(all(abs(sums) < 1e-14))
  })

  if (b == 1) test_that(paste(label, ": tests (a) and (b) match Stata and R"), {
    pt <- fit$pred_tests
    ct <- fit$combine_tests
    lr <- cs == "oim"
    expect_identical(fit$fit$test_type, if (lr) "LR" else "Wald")
    q <- if (lr) c("lr_chi2", "lr_df", "lr_p") else c("chi2", "df", "p")
    pref <- st$ptest[st$ptest$case == sc, ]
    sv <- function(tab, term, quantity) tab$value[tab$term == term & tab$quantity == quantity]
    for (j in seq_len(nrow(pt))) {
      v <- pt$variable[j]
      expect_parity(c(chi2 = pt$chi2[j]), c(chi2 = sv(pref, v, q[1])), paste(label, "test (a)", v))
      expect_identical(as.numeric(pt$df[j]), sv(pref, v, q[2]))
      expect_parity(c(p = pt$p[j]), c(p = sv(pref, v, q[3])), paste(label, "test (a) p", v), p_rule = TRUE)
      rr <- if (lr) r$ptest_lr[[v]] else r$ptest[[v]]
      expect_parity(c(chi2 = pt$chi2[j]), c(chi2 = rr[["chi2"]]), paste(label, "R test (a)", v))
    }
    expect_setequal(pt$variable, c("x1", "x2", "f1"))
    cref <- st$ctest[st$ctest$case == sc, ]
    for (j in seq_len(nrow(ct))) {
      pr <- paste(ct$label_a[j], "&", ct$label_b[j])
      expect_parity(c(chi2 = ct$chi2[j]), c(chi2 = sv(cref, pr, q[1])), paste(label, "test (b)", pr))
      expect_identical(as.numeric(ct$df[j]), sv(cref, pr, q[2]))
      expect_parity(c(p = ct$p[j]), c(p = sv(cref, pr, q[3])), paste(label, "test (b) p", pr), p_rule = TRUE)
      rr <- if (lr) r$ctest_lr[[pr]] else r$ctest[[pr]]
      expect_parity(c(chi2 = ct$chi2[j]), c(chi2 = rr[["chi2"]]), paste(label, "R test (b)", pr))
    }
    expect_identical(nrow(ct), 6L)
  })
}

test_that("test (a) does not depend on the base outcome", {
  for (lc in list(c("logit", "oim"), c("logit", "cluster"), c("probit", "oim"))) {
    a <- fits[[which(grid$link == lc[1] & grid$case == lc[2] & grid$base == 1)]]$pred_tests
    b <- fits[[which(grid$link == lc[1] & grid$case == lc[2] & grid$base == 3)]]$pred_tests
    expect_equal(b$chi2, a$chi2, tolerance = 1e-10)
  }
})
