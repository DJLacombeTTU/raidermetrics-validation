# test-ordreg-edge.R
#
# Test 4 (ORDINAL_SPEC.md, Section 5), proportional odds: the edge cases of
# validation/21_stata_ordinal_edge_behavior.do. Each edge variable is rebuilt
# in R (helper-ordreg.R) and first checked against the row counts, sums and
# category counts script 21 recorded, so the tests run on Stata's data. Then
# the package's behavior in each case: where it fits, against Stata's fit of
# the same model under the CONVENTIONS 7 rule (for a dropped level or dropped
# rows, Stata's fit without them, the "_kept" cases); where it rejects or
# departs from Stata, the code and what Stata did. The generalized model's
# cases (gologit2) are tested in O3g.

d <- read_sim_ordinal()
e <- ordreg_edge_data(d)
nc <- ordreg_nc_data(d)
ed <- read_ordreg_edge()

# One fit of script 21's file
edge_fit <- function(case, model, tol = "tight", se = "oim", wt = "none", data = "ord") {
  x <- ed[ed$case == case & ed$model == model & ed$tol == tol & ed$se_type == se & ed$weights == wt & ed$data == data, ]
  testthat::expect_gt(nrow(x), 0)
  x
}
edge_rc <- function(x) as.numeric(x$value[x$block == "fit" & x$quantity == "rc"])
edge_scalar <- function(x, q) as.numeric(x$value[x$block == "fit" & x$quantity == q])
# A message Stata printed (line<k>, last_line), and whether it posted
# estimates although the command stopped with an error
edge_msg <- function(x, q) x$strvalue[x$block == "msg" & x$quantity == q]
edge_posted <- function(x) any(x$block == "fit" & x$quantity == "posted_after_error")
cmd <- c(logit = "ologit", probit = "oprobit")
# Stata's numbers are a reference only from a fit that completed: rc 0, with
# no estimates posted after an error. A fit that stopped (the r(430) fits,
# flagged posted_after_error, among them) enters behavior assertions only.
edge_ref <- function(x) {
  if (edge_rc(x) != 0 || edge_posted(x))
    stop("Stata's fit ", x$case[1], " (", x$model[1], ", ", x$tol[1], ") did not complete: not a numeric reference")
  x
}

# A fit Stata stopped with an error and no estimates: its rc and message
expect_edge_error <- function(x, rc, message, label) {
  expect_identical(edge_rc(x), rc, label = paste(label, "rc"))
  expect_identical(edge_msg(x, "last_line"), message, label = paste(label, "message"))
  expect_false(edge_posted(x), label = paste(label, "posted"))
  expect_false(any(x$block == "coef"), label = paste(label, "coef"))
}
# A fit Stata ended in r(430) with its estimates posted, or completed
expect_edge_430_or_converged <- function(x, label) {
  rc <- edge_rc(x)
  expect_true(rc %in% c(0, 430), label = paste(label, "rc", rc))
  expect_true(any(x$block == "coef" & x$quantity == "b"), label = paste(label, "coef"))
  if (rc == 430) {
    expect_true(edge_posted(x), label = paste(label, "posted"))
    expect_identical(edge_scalar(x, "converged"), 0, label = paste(label, "converged"))
    expect_identical(edge_msg(x, "last_line"), "convergence not achieved", label = paste(label, "message"))
  } else {
    expect_identical(edge_scalar(x, "converged"), 1, label = paste(label, "converged"))
  }
}

test_that("script 21's file gives a reason for every fit without estimates", {
  fits <- ed[ed$block == "fit" & ed$quantity == "rc", ]
  id <- function(z) paste(z$case, z$data, z$model, z$link, z$se_type, z$weights, z$tol)
  expect_identical(nrow(fits), 152L)
  coef_ids <- unique(id(ed[ed$block == "coef", ]))
  posted <- unique(id(ed[ed$quantity == "posted_after_error", ]))
  last <- unique(id(ed[ed$quantity == "last_line", ]))
  for (i in seq_len(nrow(fits))) {
    f <- id(fits[i, ])
    if (fits$value[i] == 0) {
      expect_true(f %in% coef_ids, label = f)
      expect_false(f %in% last, label = f)
    } else {
      expect_true(f %in% last, label = f)
      # Every r(430) here posted its estimates; no other error did
      expect_identical(f %in% posted, fits$value[i] == 430, label = f)
      expect_identical(f %in% coef_ids, f %in% posted, label = f)
    }
  }
  # The guard refuses a fit that posted its estimates after r(430), and one
  # that stopped with no estimates (negative controls)
  expect_error(edge_ref(edge_fit("f_low0", "ologit", tol = "tight")), "not a numeric reference")
  expect_error(edge_ref(edge_fit("const", "ologit")), "not a numeric reference")
})

# The package's fit against one of Stata's: coefficients (base levels of
# `fac` dropped), thresholds, N, ll, the model test. Stata's omitted columns
# (o.<term>: b 0, no SE) are not in the package's table; they are checked
# where a case has one.
expect_edge_parity <- function(fit, x, label, dd, fac = "f1", base = 1, code_base = c(f1 = 1)) {
  expect_identical(edge_rc(x), 0, label = paste(label, "Stata rc"))
  x <- edge_ref(x)
  for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
    r <- ord_ref_vec(x, "coef", q, fac, base)
    expect_parity(ord_est_coef(fit, q, dd, code_base), r[!grepl("(^|:)o\\.", names(r))], paste(label, q),
                  p_rule = (q == "pvalue"))
  }
  expect_identical(as.numeric(fit$fit$n), edge_scalar(x, "N"), label = paste(label, "N"))
  expect_identical(as.numeric(fit$fit$k_cat), edge_scalar(x, "k_cat"), label = paste(label, "k_cat"))
  expect_parity(c(ll = fit$fit$ll, ll_0 = fit$fit$ll0), c(ll = edge_scalar(x, "ll"), ll_0 = edge_scalar(x, "ll_0")),
                paste(label, "ll"))
  expect_identical(as.numeric(fit$fit$chi2_df), edge_scalar(x, "df_m"), label = paste(label, "df_m"))
  expect_parity(c(chi2 = fit$fit$chi2, p = fit$fit$chi2_p), c(chi2 = edge_scalar(x, "chi2"), p = edge_scalar(x, "p")),
                paste(label, "chi2"), p_rule = TRUE)
}

test_that("the edge variables rebuilt in R are the ones script 21 used", {
  dat <- ed[ed$case == "data", ]
  frames <- list(nc = nc, cross = ordreg_cross_data())
  for (v in unique(dat$term)) {
    src <- if (v %in% c("x1_nc", "x1e5", "y_nc")) "nc" else if (v == "y_cross") "cross" else "e"
    x <- switch(src, nc = switch(v, x1_nc = nc$x1, x1e5 = nc$x1e5, y_nc = nc$y_ord), cross = frames$cross$y_cross,
                e = if (paste0(v, "_code") %in% names(e)) e[[paste0(v, "_code")]] else e[[v]])
    r <- dat[dat$term == v, ]
    expect_identical(as.numeric(sum(!is.na(x))), as.numeric(r$value[r$quantity == "n"]), label = paste(v, "n"))
    expect_parity(c(sum = sum(x, na.rm = TRUE)), c(sum = as.numeric(r$value[r$quantity == "sum"])), paste(v, "sum"))
    cnt <- r[r$quantity == "count", ]
    if (nrow(cnt)) {
      tab <- table(x)
      expect_identical(as.numeric(tab[cnt$col]), as.numeric(cnt$value), label = paste(v, "category counts"))
      expect_identical(length(tab), nrow(cnt), label = paste(v, "categories"))
    }
  }
})

for (link in c("logit", "probit")) {
  m <- cmd[[link]]

  test_that(paste(link, ": the outcome rules against Stata"), {
    # Two categories: Stata fits them; the module rejects (decision 3)
    expect_identical(edge_rc(edge_fit("two_cat", m)), 0)
    expect_reject(ordreg_fit(e, "y2", c("x1", "x2"), "f1", link = link), "dep_two_categories")
    # One category: Stata's r(148); the module's dep_constant
    expect_edge_error(edge_fit("const", m), 148, "too few categories in variable y_const", paste(link, "const"))
    expect_reject(ordreg_fit(e, "y_const", c("x1", "x2"), "f1", link = link), "dep_constant")
    # Recoded values give Stata's fit of y_ord
    for (v in c("y_ord", "y_half", "y_gap", "y_neg")) {
      expect_edge_parity(ordreg_fit(e, v, c("x1", "x2"), "f1", link = link), edge_fit(paste0("recode_", v), m),
                         paste(link, v), e)
    }
    # An empty category: the factor outcome without Neutral against Stata's
    # fit on the rows with y_ord != 3; e(cat) holds the values present
    x <- edge_fit("empty_cat", m)
    fe <- ordreg_fit(e[e$y_ord != 3, ], "y_ord_f", c("x1", "x2"), "f1", link = link)
    expect_edge_parity(fe, x, paste(link, "empty_cat"), e)
    expect_identical(as.numeric(x$value[x$quantity == "cat"]), c(1, 2, 4, 5))
    # 25 categories: fitted, with the note; 120: Stata fits, the module rejects
    f25 <- ordreg_fit(e, "y25", c("x1", "x2"), "f1", link = link)
    expect_edge_parity(f25, edge_fit("many_cat_y25", m), paste(link, "y25"), e)
    expect_true("dep_many_categories" %in% note_codes(f25))
    expect_identical(edge_rc(edge_fit("many_cat_y120", m)), 0)
    expect_reject(ordreg_fit(e, "y120", c("x1", "x2"), "f1", link = link), "dep_too_many_categories")
  })

  test_that(paste(link, ": a factor level in the lowest or highest category is dropped, as Stata's fit without it"), {
    for (f in c("f_low", "f_high", "f_low0", "f_high0")) {
      lev <- if (f %in% c("f_low0", "f_high0")) 0 else 4
      cb <- setNames(if (lev == 0) 0 else 1, f)
      fit <- ordreg_fit(e, "y_ord", c("x1", "x2"), f, link = link)
      n <- get_note(fit, "level_predicts_extreme")
      expect_identical(n$data$level, if (lev == 0) "Edge base" else "Edge only")
      expect_identical(n$data$side, if (f %in% c("f_low", "f_low0")) "lowest" else "highest")
      expect_identical(n$data$n, sum(e[[paste0(f, "_code")]] == lev))
      expect_identical(fit$fit$n_perfect, n$data$n)
      expect_identical(fit$coefs$omit_reason[fit$coefs$level %in% "Edge only"], if (lev == 4) "perfect" else character(0))
      if (lev == 0) expect_true("reference_changed" %in% note_codes(fit))
      # Stata's fit without the level's rows, its base level the first present
      expect_edge_parity(fit, edge_fit(paste0(f, "_kept"), m), paste(link, f), e, fac = f, base = 1, code_base = cb)
      # Stata's own fit with the level reports converged, with very large
      # coefficients for the factor's levels (for the base level, on the others)
      x <- edge_fit(f, m, tol = "default")
      expect_identical(edge_rc(x), 0)
      expect_identical(edge_scalar(x, "converged"), 1)
      # (base level 0 for f_low0 and f_high0, else 1, so level 4 is kept)
      b <- ord_ref_vec(edge_ref(x), "coef", "b", f, if (lev == 0) 0 else 1)
      expect_gt(max(abs(b[endsWith(names(b), paste0(".", f))])), 5)
      expect_true(any(grepl("completely determined", x$strvalue[x$block == "msg"])), label = paste(link, f))
      # At tight tolerances: converged for a non-base level; r(430), with
      # its estimates posted, for the base level
      xt <- edge_fit(f, m, tol = "tight")
      expect_edge_430_or_converged(xt, paste(link, f, "tight"))
      expect_identical(edge_rc(xt), if (lev == 0) 430 else 0)
    }
  })

  test_that(paste(link, ": a level confined to a middle category is finite; Brant's binary fit is unavailable"), {
    fit <- ordreg_fit(e, "y_ord", c("x1", "x2"), "f_mid", link = link)
    expect_edge_parity(fit, edge_fit("f_mid", m), paste(link, "f_mid"), e, fac = "f_mid", code_base = c(f_mid = 1))
    expect_false("level_predicts_extreme" %in% note_codes(fit))
    if (link == "logit") {
      expect_identical(fit$brant$status, "unavailable")
      expect_identical(fit$brant$threshold, 1L)
      # Stata's brant cannot be computed either
      b <- edge_fit("f_mid", "brant")
      expect_identical(as.numeric(b$value[b$block == "brant" & b$quantity == "rc"]), 9993)
      expect_identical(c(edge_msg(b, "line1"), edge_msg(b, "line2")),
                       c("not all independent variables can be retained in binary logits", "brant test cannot be computed"))
    }
  })

  test_that(paste(link, ": covariate separation and the negative controls"), {
    # x_low and x_high separate one extreme category: finite, as Stata
    for (v in c("x_low", "x_high")) {
      fit <- ordreg_fit(e, "y_ord", c(v, "x2"), "f1", link = link)
      expect_false(fit$fit$separation$reject)
      expect_edge_parity(fit, edge_fit(v, m), paste(link, v), e)
    }
    # x_ord orders every category; x_quasi with a tie at 25
    expect_reject(ordreg_fit(e, "y_ord", c("x_ord", "x2"), "f1", link = link), "separation_complete")
    err <- expect_reject(ordreg_fit(e, "y_ord", c("x_quasi", "x2"), "f1", link = link), "separation_quasi")
    expect_identical(err$data$value, 25)
    # Separation by a combination, complete and quasi-complete
    expect_reject(ordreg_fit(e, "y_comb", c("x1", "x2"), "f1", link = link), "separation_combination")
    expect_reject(ordreg_fit(e, "y_qc", c("xa", "xb"), "f1", link = link), "separation_combination")
    # Stata on the same four: r(430) with its estimates posted, or a fit it
    # reports as converged, always with completely determined rows
    for (case in c("x_ord", "x_quasi", "comb", "comb_q")) {
      for (tol in c("default", "tight")) {
        x <- edge_fit(case, m, tol = tol)
        expect_edge_430_or_converged(x, paste(link, case, tol))
        expect_true(any(grepl("completely determined", x$strvalue[x$block == "msg"])), label = paste(link, case, tol))
      }
    }
    # The negative controls: one row at the boundary, not rejected, Stata's fit
    f1 <- ordreg_fit(nc, "y_ord", c("x1", "x2"), "f1", link = link)
    expect_gt(f1$fit$separation$n_boundary, 0)
    expect_false(f1$fit$separation$reject)
    expect_edge_parity(f1, edge_fit("nc1", m), paste(link, "nc1"), nc)
    f2 <- ordreg_fit(nc, "y_ord", c("x1e5", "x2"), "f1", link = link)
    expect_false(f2$fit$separation$reject)
    expect_edge_parity(f2, edge_fit("nc2", m), paste(link, "nc2"), nc)
    x1 <- f2$coefs$key == "cov:x1e5"
    expect_parity(f2$coefs$estimate[x1] * 1e5, f1$coefs$estimate[f1$coefs$key == "cov:x1"], paste(link, "nc2 scaled b"))
  })

  test_that(paste(link, ": no predictors, a collinear term, few clusters, one cluster"), {
    for (case in c("oim", "robust", "cluster", "pw_cluster")) {
      se <- sub("pw_", "", case)
      w <- startsWith(case, "pw_")
      fit <- ordreg_fit(e, "y_ord", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                        weights = if (w) "w")
      x <- edge_ref(edge_fit("no_pred", m, se = se, wt = if (w) "w" else "none"))
      for (q in c("b", "se", "ll", "ul")) {
        expect_parity(ord_est_coef(fit, q, e), ord_ref_vec(x, "coef", q), paste(link, "no_pred", case, q))
      }
      expect_identical(as.numeric(fit$fit$chi2_df), edge_scalar(x, "df_m"))
      expect_parity(c(chi2 = fit$fit$chi2), c(chi2 = edge_scalar(x, "chi2")), paste(link, "no_pred", case, "chi2"))
      expect_true("no_slopes" %in% note_codes(fit))
      # With no slopes the Brant test has nothing to test (OD2); under
      # robust or clustered SEs, weights or probit it is not applicable
      expect_identical(fit$brant$status, if (link == "logit" && case == "oim") "no_slopes" else "not_applicable")
      expect_null(fit$brant$table)
    }
    fit <- ordreg_fit(e, "y_ord", c("x1", "x2", "x3"), "f1", link = link)
    x <- edge_ref(edge_fit("collinear", m))
    expect_identical(fit$coefs$omit_reason[fit$coefs$key == "cov:x3"], "collinear")
    expect_true(grepl("x3", x$strvalue[x$quantity == "omitted"]))
    # Stata's table holds x3 as o.x3: b 0, no SE
    expect_identical(ord_ref_vec(x, "coef", "b")[["o.x3"]], 0)
    expect_true(is.na(ord_ref_vec(x, "coef", "se")[["o.x3"]]))
    expect_edge_parity(fit, x, paste(link, "collinear"), e)
    for (g in c(3, 5, 6)) {
      fit <- ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", link = link, seType = "cluster", cluster = paste0("g", g))
      x <- edge_fit(paste0("few_clust_g", g), m, se = "cluster")
      expect_edge_parity(fit, x, paste(link, "g", g), e)
      expect_identical(as.numeric(fit$fit$n_clusters), edge_scalar(x, "N_clust"))
    }
    expect_reject(ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", link = link, seType = "cluster", cluster = "one_clust"),
                  "too_few_clusters")
  })

  test_that(paste(link, ": missing values, weights and the empty sample"), {
    fit <- ordreg_fit(e, "y_ord", c("x1_miss", "x2"), "f1", link = link)
    expect_edge_parity(fit, edge_fit("x1_miss", m), paste(link, "x1_miss"), e)
    expect_identical(get_note(fit, "rows_dropped")$data$n, 25L)
    for (wv in c("w_miss", "w_zero", "w_neg", "w_all")) {
      fit <- ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", link = link, seType = "cluster", cluster = "cluster_id", weights = wv)
      expect_edge_parity(fit, edge_fit(paste0(wv, "_kept"), m, se = "cluster", wt = wv), paste(link, wv), e)
    }
    # Stata refuses negative weights (r(402)); the module drops those rows with a note
    for (wv in c("w_neg", "w_all")) {
      expect_edge_error(edge_fit(wv, m, se = "cluster", wt = wv), 402, "negative weights encountered", paste(link, wv))
    }
    # Weights under vce(oim): r(198) in Stata, weights_se_not_allowed here
    expect_edge_error(edge_fit("w_oim", m, wt = "w"), 198, "pweights not allowed with option vce(oim)", paste(link, "w_oim"))
    expect_reject(ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", link = link, weights = "w"), "weights_se_not_allowed")
    for (se in c("robust", "cluster")) {
      cl <- if (se == "cluster") "cluster_id"
      for (wv in c("w_times10", "w_one")) {
        fit <- ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", link = link, seType = se, cluster = cl, weights = wv)
        expect_edge_parity(fit, edge_fit(wv, m, se = se, wt = wv), paste(link, wv, se), e)
      }
      fit <- ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", link = link, seType = se, cluster = cl)
      expect_edge_parity(fit, edge_fit("w_one_unw", m, se = se), paste(link, "unweighted", se), e)
    }
    # No rows: Stata's r(2000), the module's no_rows
    expect_edge_error(edge_fit("empty", m), 2000, "no observations", paste(link, "empty"))
    expect_reject(ordreg_fit(e[e$x1 > 100, ], "y_ord", c("x1", "x2"), "f1", link = link), "no_rows")
  })
}
