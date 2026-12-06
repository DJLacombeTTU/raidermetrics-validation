# test-ordreg-gen-parity.R
#
# Tests 1 and 2 (ORDINAL_SPEC.md, Section 5), the generalized model:
# ordreg_fit() with x2 in the Vary box (npl) and with every predictor in it
# (full), on sim_ordinal_npo, for logit and probit under OIM, robust,
# clustered, weighted robust and weighted clustered SEs, against Stata's ml
# reference with the lf2 evaluator (script 22, models npl and full) and the R
# reference (script 23, clm(nominal = ) with the hand-computed variance),
# under the decision rule of CONVENTIONS.md, Section 7. Every family:
# coefficients by equation and thresholds (eq<j>:_cons = -kappa_j) with
# their variance, the fit statistics, odds ratios, AMEs, MEMs (and their
# point) and predicted probabilities with their SEs, estat ic, and the test
# of the constraints. Stata's margins variance matrices are not compared,
# as in script 24. gologit2 and VGAM are not compared.
# Also the empty-Vary identity: the proportional odds fit is the O3 fit,
# equal to results recorded from the O3 code (commit 201e35e) within 1e-12
# (identical() until R3's F1 moved the Wald statistics' last bits).

st <- lapply(setNames(nm = c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "ic", "ctest")), read_ordreg_stata)
npo <- read_sim_ordinal("sim_ordinal_npo")
E <- 4
plan <- expand.grid(model = c("npl", "full"), link = c("logit", "probit"), case = ordreg_cases, stringsAsFactors = FALSE)

expect_eq_coef <- function(fit, ref, label) {
  for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
    r <- ord_ref_vec(ref, "coef", q)
    slopes <- r[!grepl(":_cons$", names(r))]
    expect_parity(ord_eq_tab(fit$coefs, q, npo, E), slopes, paste(label, "coef", q), p_rule = (q == "pvalue"))
    if (q %in% c("b", "se", "ll", "ul")) {
      expect_parity(ord_eq_cons(fit, q), r[grepl(":_cons$", names(r))], paste(label, "_cons", q))
    }
  }
}

for (i in seq_len(nrow(plan))) {
  model <- plan$model[i]
  link <- plan$link[i]
  case <- plan$case[i]
  label <- paste("gen", model, link, case)
  weighted <- startsWith(case, "pw_")
  se <- sub("pw_", "", case)

  test_that(paste(label, ": Stata's ml reference, every family"), {
    fit <- ordreg_gen_fit(npo, model, link, case)
    ref <- function(f) pick_ord(st[[f]], "npo", link, case, model = model)
    expect_eq_coef(fit, ref("coef"), paste("Stata", label))
    expect_parity(ord_eq_vcov(fit, npo), ord_ref_vec(ref("vcov"), "coef", "V"), paste("Stata", label, "V"))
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
        expect_parity(ord_eq_tab(fit$odds_ratios, q, npo, E), r[!grepl(":_cons$", names(r))], paste(label, "or", q),
                      p_rule = (q == "pvalue"))
      }
    }
    expect_ord_table(function(q) ord_est_tab(fit$ame, q, npo), ref("ame"), "ame", label)
    expect_ord_table(function(q) ord_est_tab(fit$mem, q, npo), ref("mem"), "mem", label)
    expect_ord_table(function(q) ord_est_tab(fit$pred_probs, q, npo), ref("pm"), "pm", label)
    expect_parity(ord_est_at(fit), ord_ref_vec(ref("mem"), "mem", "at"), paste(label, "at"))
    # Stata's margins variance matrices are not judged references (script
    # 24's decision rule skips them: margins differentiates numerically);
    # their diagonals are judged through the SEs above
    for (tab in list(fit$ame, fit$mem)) {
      sums <- tapply(tab$estimate, tab$term_key, sum)
      expect_true(all(abs(sums) <= 1e-14), label = paste(label, "effects sum to zero"))
    }
    if (!weighted) {
      ic <- ref("ic")
      ic_ref <- setNames(as.numeric(ic$value), ic$quantity)
      ic_est <- c(N = fit$fit$n, ll0 = fit$fit$ll0, ll = fit$fit$ll, df = fit$fit$n_params, AIC = fit$fit$aic, BIC = fit$fit$bic)
      expect_parity(ic_est[names(ic_ref)], ic_ref, paste(label, "ic"))
    }
    # The test of the constraints: LR under OIM without weights, Wald otherwise
    ct <- ref("ctest")
    tname <- if (se == "oim" && !weighted) "lr" else "wald"
    expect_identical(fit$fit$constraint_test$type, if (tname == "lr") "LR" else "Wald")
    for (q in c("chi2", "df", "p")) {
      expect_parity(setNames(fit$fit$constraint_test[[q]], q), setNames(as.numeric(ct$value[ct$term == tname & ct$quantity == q]), q),
                    paste(label, "constraint test", q), p_rule = (q == "p"))
    }
    # Clustered: W / q against F(q, G - 1), from the reference's Wald statistic
    if (se == "cluster") {
      W <- as.numeric(ct$value[ct$term == "wald" & ct$quantity == "chi2"])
      q <- as.numeric(ct$value[ct$term == "wald" & ct$quantity == "df"])
      G <- as.numeric(fs$value[fs$quantity == "N_clust"])
      f <- fit$fit$constraint_test$f
      expect_identical(as.numeric(c(f$df1, f$df2)), c(q, G - 1))
      expect_parity(c(stat = f$stat, p = f$p), c(stat = W / q, p = stats::pf(W / q, q, G - 1, lower.tail = FALSE)),
                    paste(label, "F version"), p_rule = TRUE)
    } else {
      expect_null(fit$fit$constraint_test$f)
    }
    if (weighted) expect_true("constraint_test_wald_weights" %in% note_codes(fit))
    expect_identical(fit$fit$n_negative, 0L)
  })

  test_that(paste(label, ": the R reference, every family"), {
    fit <- ordreg_gen_fit(npo, model, link, case)
    r <- read_ordreg_r("npo", link, case, model = model)
    expect_eq_coef(fit, r, paste("R", label))
    expect_parity(ord_eq_vcov(fit, npo), ord_ref_vec(r, "coef", "V"), paste("R", label, "V"))
    fs <- r[r$block == "fit", ]
    for (q in fs$quantity) {
      expect_parity(setNames(ord_est_fit(fit)[[q]], q), setNames(as.numeric(fs$value[fs$quantity == q]), q),
                    paste("R", label, q), p_rule = (q == "p"))
    }
    if (link == "logit") {
      for (q in names(ord_cols)) {
        rv <- ord_ref_vec(r, "or", q)
        expect_parity(ord_eq_tab(fit$odds_ratios, q, npo, E), rv[!grepl(":_cons$", names(rv))], paste("R", label, "or", q),
                      p_rule = (q == "pvalue"))
      }
    }
    expect_ord_table(function(q) ord_est_tab(fit$ame, q, npo), r, "ame", paste("R", label))
    expect_ord_table(function(q) ord_est_tab(fit$mem, q, npo), r, "mem", paste("R", label))
    expect_ord_table(function(q) ord_est_tab(fit$pred_probs, q, npo), r, "pm", paste("R", label))
    expect_parity(ord_est_at(fit), ord_ref_vec(r, "mem", "at"), paste("R", label, "at"))
    if (!weighted) {
      ic <- r[r$block == "ic", ]
      ic_ref <- setNames(as.numeric(ic$value), ic$quantity)
      ic_est <- c(N = fit$fit$n, ll0 = fit$fit$ll0, ll = fit$fit$ll, df = fit$fit$n_params, AIC = fit$fit$aic, BIC = fit$fit$bic)
      expect_parity(ic_est[names(ic_ref)], ic_ref, paste("R", label, "ic"))
    }
    ct <- r[r$block == "ctest", ]
    tname <- if (se == "oim" && !weighted) "lr" else "wald"
    for (q in c("chi2", "df", "p")) {
      expect_parity(setNames(fit$fit$constraint_test[[q]], q), setNames(as.numeric(ct$value[ct$term == tname & ct$quantity == q]), q),
                    paste("R", label, "constraint test", q), p_rule = (q == "p"))
    }
  })
}

test_that("an empty Vary box reproduces the O3 fit (results recorded from the O3 code, within 1e-12)", {
  # The fixture: the exact binary serialization, xz-compressed, as
  # hexadecimal text (ASCII, for the tests/ ASCII guard)
  hex <- paste(readLines(testthat::test_path("fixtures", "ordreg_o3_fits.hex")), collapse = "")
  bytes <- as.raw(strtoi(substring(hex, seq(1, nchar(hex), 2), seq(2, nchar(hex), 2)), 16L))
  fix <- unserialize(memDecompress(bytes, "xz"))
  expect_identical(length(fix), 18L)
  # 1.4.0's positions (IMPROVEMENTS_SPEC.md, Section 3.5, row ii-6), which
  # the O3 code did not return: set aside by name after a check of its
  # length, so every other element is compared with the stored fit as before
  o3_aside <- function(f) {
    if (!is.null(f$positions)) {
      expect_length(f$positions, f$fit$n)
      f$positions <- NULL
    }
    f
  }
  data_of <- function(key) switch(key, ord = read_sim_ordinal(), npo = read_sim_ordinal("sim_ordinal_npo"),
                                  edge = ordreg_edge_data(read_sim_ordinal()), nc = ordreg_nc_data(read_sim_ordinal()))
  for (p in fix) {
    a <- c(list(data = data_of(p$data)), p$args[!vapply(p$args, is.null, TRUE)])
    # Within 1e-12 (relative), not identical(): since R3's F1 every Wald
    # quadratic form is solved on the correlation scale (wald_quad()), which
    # moves the Brant and Wald statistics in their last bits (5e-16 relative)
    expect_equal(o3_aside(do.call(ordreg_fit, a)), p$result, tolerance = 1e-12)
    expect_equal(o3_aside(do.call(ordreg_fit, c(a, list(vary = character(0))))), p$result, tolerance = 1e-12)
  }
})
