# test-fracreg-edge.R
#
# fracreg_fit() in the edge cases of script 38 (FRACTIONAL_SPEC.md, Section
# 5, test 4), both links, robust unless marked:
#   - every case whose estimate exists (script 38b): against its R reference,
#     and against Stata's judged fit (FD3): fracreg's tight fit, or the
#     evaluator fracml's where fracreg does not reach the maximum (x_split1
#     under both links; nc1 and nc2 under the probit). Stata's numbers are
#     used only through edge_ref() (helper-mnreg.R, called by fr_edge_ref()):
#     a fit with return code 0 and nothing posted after an error. fracreg's
#     own result in the fracml cases is asserted as behavior, not compared as
#     a number;
#   - every case without an estimate: the right rejection, or the factor
#     levels omitted with their rows (the result then equals the fit without
#     them);
#   - the outcome rules, weights, few clusters, a collinear term, no
#     predictors, missing values.

d <- fr_edge_data()
dnc <- fr_edge_nc(d)
e <- read_fr_edge()
f1 <- "f1"

test_that("the edge variables are script 38's (count and sum)", {
  for (v in c("stock_share", "xz", "xp", "xs", "xs1", "xa", "xb", "xa1", "xb1", "y_bin", "y_int", "x1_miss", "x3",
              "g3", "g5", "g6", "w_miss", "w_zero", "w_neg", "w_all")) {
    x <- d[[v]]
    st_n <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "n"]
    st_s <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "sum"]
    expect_identical(as.numeric(sum(!is.na(x))), st_n, label = paste(v, "count"))
    expect_parity(c(s = sum(x, na.rm = TRUE)), c(s = st_s), paste(v, "sum"))
  }
  for (v in c("fz", "fo", "fm", "fb", "fr")) {
    x <- as.numeric(as.character(d[[v]]))
    st_s <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "sum"]
    expect_parity(c(s = sum(x)), c(s = st_s), paste(v, "sum"))
  }
})

# The package's fit for each R reference of script 38b (its id: case, SE type,
# weights, cluster); f_zero_kept and the like are the package's fits on the
# full data, which drop the level themselves
fr_edge_fit <- function(id, link) {
  p <- strsplit(id, "|", fixed = TRUE)[[1]]
  case <- p[1]
  se <- p[2]
  wt <- if (p[3] == "none") NULL else p[3]
  cl <- if (length(p) >= 4 && nzchar(p[4])) p[4] else NULL
  fit <- function(data, dep = "stock_share", covs = c("x1", "x2"), factors = f1, weights = wt) {
    fracreg_fit(data, dep, covs, factors, link = link, seType = se, cluster = cl, weights = weights)
  }
  switch(case,
    x_zero_at0 = fit(d[d$stock_share < 1, ], covs = c("xz", "x2")),
    x_split1 = fit(d, covs = c("xs1", "x1", "x2")),
    f_zero_kept = fit(d, factors = "fz"),
    f_one_kept = fit(d, factors = "fo"),
    f_mixed01 = fit(d, factors = "fm"),
    f_both_kept = fit(d, factors = "fb"),
    f_rare = fit(d, factors = "fr"),
    comb1 = fit(d, covs = c("xa1", "xb1", "x2")),
    y_bin = fit(d, dep = "y_bin"),
    y_int = fit(d, dep = "y_int"),
    no_pred = fit(d, covs = character(0), factors = character(0)),
    collinear = fit(d, covs = c("x1", "x2", "x3")),
    few_clust = fit(d),
    x1_miss = fit(d, covs = c("x1_miss", "x2")),
    w_kept = fit(d, weights = "w_all"),
    nc1 = fit(dnc),
    nc2 = fit(dnc, covs = c("x1e5", "x2")),
    stop("no fit for ", id)
  )
}
# The Stata case behind an R reference id (the package's full-data fits of
# f_*_kept and w_kept are judged against Stata's fits on the rows kept)
fr_stata_case <- function(id) strsplit(id, "|", fixed = TRUE)[[1]][1]
# A fit's coefficient table, named as the edge files name terms
fr_edge_est <- function(fit, q) {
  tab <- fit$coefs[!fit$coefs$omitted, ]
  setNames(tab[[fr_cols[[q]]]], fr_stata_term(tab$key))
}

for (link in c("logit", "probit")) {
  re <- read_fr_edge_r(link)

  test_that(paste(link, ": the LP classification of script 38b agrees with script 38's"), {
    expect_identical(re$classification$lp_exists, re$classification$stata_exists)
    expect_identical(sort(re$classification$case[!re$classification$lp_exists]),
                     sort(c("x_zero_int", "x_split", "x_split_noint", "f_zero", "f_one", "f_both", "comb")))
  })

  for (id in names(re$fits)) {
    rf <- re$fits[[id]]
    test_that(paste(link, id, ": against the R reference and Stata's judged fit"), {
      fit <- fr_edge_fit(id, link)
      expect_gt(fit$fit$min_eigen, 0)
      for (q in c("b", "se", "z", "pvalue")) {
        expect_parity(fr_edge_est(fit, q), setNames(rf$coef[[q]], rf$coef$term), paste(link, id, "R", q), p_rule = q == "pvalue")
      }
      expect_parity(c(ll = fit$fit$ll), c(ll = rf$ll), paste(link, id, "R ll"))
      expect_identical(as.numeric(fit$fit$n), as.numeric(rf$N))
      if (rf$se_type == "cluster") expect_identical(as.numeric(fit$fit$n_clusters), as.numeric(rf$N_clust))
      expect_setequal(sub("^cov:", "", fit$coefs$key[fit$coefs$omit_reason %in% "collinear"]), rf$omitted)

      # Stata's judged fit (FD3)
      judged_ml <- rf$case %in% fr_fracml_judged[[link]]
      ft <- fr_edge_pick(e, fr_stata_case(id), "fracreg", link, rf$se_type, rf$weights, rf$cluster, "tight")
      fm <- fr_edge_pick(e, fr_stata_case(id), "fracml", link, rf$se_type, rf$weights, rf$cluster, "tight")
      expect_gt(nrow(ft), 0)
      expect_gt(nrow(fm), 0)
      ses <- fr_edge_coef(ft, "se")[rf$coef$term]
      reached <- fr_edge_scalar(ft, "rc") == 0 && fr_edge_scalar(ft, "converged") == 1 && all(is.finite(ses) & ses > 0) &&
        abs(fr_edge_scalar(ft, "ll") - rf$ll) <= 1e-10 * abs(rf$ll)
      expect_identical(reached, !judged_ml, label = paste(link, id, "fracreg reaches the maximum"))
      x <- fr_edge_ref(if (judged_ml) fm else ft)
      if (judged_ml) expect_identical(fr_edge_scalar(fm, "converged"), 1)
      for (q in c("b", "se", "z", "pvalue")) {
        s <- fr_edge_coef(x, q)
        expect_parity(fr_edge_est(fit, q), s[names(fr_edge_est(fit, q))], paste(link, id, "Stata", q), p_rule = q == "pvalue")
      }
      expect_parity(c(ll = fit$fit$ll), c(ll = fr_edge_scalar(x, "ll")), paste(link, id, "Stata ll"))
      expect_identical(as.numeric(fit$fit$n), fr_edge_scalar(x, "N"))
    })
  }

  test_that(paste(link, ": fracreg's behavior where the evaluator is judged (FD3)"), {
    for (cs in fr_fracml_judged[[link]]) {
      rf <- re$fits[[paste0(cs, "|robust|none|")]]
      for (tol in c("default", "tight")) {
        ft <- fr_edge_pick(e, cs, "fracreg", link, tol = tol)
        expect_identical(fr_edge_scalar(ft, "rc"), 0)
        expect_lt(fr_edge_scalar(ft, "ll"), rf$ll - 1)
        if (link == "logit") {
          expect_identical(fr_edge_scalar(ft, "converged"), 0)
          expect_identical(fr_edge_scalar(ft, "ic"), if (tol == "default") 16000 else 1000)
        } else {
          expect_identical(fr_edge_scalar(ft, "converged"), 1)
          expect_identical(fr_edge_scalar(ft, "rank_V"), 0)
        }
      }
    }
  })

  test_that(paste(link, ": the cases without an estimate are rejected"), {
    r <- expect_reject(fracreg_fit(d, "stock_share", c("xp", "x1", "x2"), f1, link = link), "separation_split")
    expect_identical(r$data$variable, "xp")
    expect_identical(r$data$value, 0)
    r <- expect_reject(fracreg_fit(d, "stock_share", c("xs", "x1", "x2"), f1, link = link), "separation_split")
    expect_identical(r$data$variable, "xs")
    r <- expect_reject(fracreg_fit(d[d$stock_share == 0 | d$stock_share == 1, ], "stock_share", c("xs", "x1", "x2"), f1, link = link),
                       "separation_complete")
    expect_identical(r$data$variable, "xs")
    r <- expect_reject(fracreg_fit(d, "stock_share", c("xa", "xb", "x2"), f1, link = link), "separation_combination")
    expect_gt(r$data$n, 0)
    expect_true(r$data$diagnostics$applied)
  })

  test_that(paste(link, ": a factor level all at 0 or all at 1 is omitted with its rows"), {
    for (cs in list(c("fz", "f_zero_kept"), c("fo", "f_one_kept"), c("fb", "f_both_kept"))) {
      fit <- fracreg_fit(d, "stock_share", c("x1", "x2"), cs[1], link = link)
      nts <- Filter(function(n) n$code == "level_predicts_perfectly", fit$notes)
      if (cs[1] == "fb") {
        expect_length(nts, 2)
        expect_identical(vapply(nts, function(n) n$data$outcome, 0), c(0, 1))
        expect_identical(vapply(nts, function(n) n$data$n, 0L), c(20L, 20L))
      } else {
        expect_length(nts, 1)
        expect_identical(nts[[1]]$data$level, "4")
        expect_identical(nts[[1]]$data$outcome, if (cs[1] == "fz") 0 else 1)
        expect_identical(nts[[1]]$data$n, if (cs[1] == "fz") 40L else 30L)
      }
      expect_identical(fit$fit$n_perfect, if (cs[1] == "fb") 40L else if (cs[1] == "fz") 40L else 30L)
      expect_true(all(fit$pred_margins$omit_reason[fit$pred_margins$level %in% c("4", "5")] == "perfect"))
    }
  })

  test_that(paste(link, ": the negative controls are fitted with no separation Notice"), {
    for (args in list(list(d[d$stock_share < 1, ], c("xz", "x2"), f1), list(d, c("xs1", "x1", "x2"), f1),
                      list(d, c("x1", "x2"), "fm"), list(d, c("x1", "x2"), "fr"), list(d, c("xa1", "xb1", "x2"), f1),
                      list(dnc, c("x1", "x2"), f1), list(dnc, c("x1e5", "x2"), f1))) {
      fit <- fracreg_fit(args[[1]], "stock_share", args[[2]], args[[3]], link = link)
      expect_false(any(vapply(fit$notes, function(n) n$code == "level_predicts_perfectly", TRUE)))
      expect_false(fit$fit$separation$reject)
    }
    # f_mixed01 has a rank-deficient interior design, so step 3 decides, and passes
    fit <- fracreg_fit(d, "stock_share", c("x1", "x2"), "fm", link = link)
    expect_true(fit$fit$separation$applied)
    expect_lt(fit$fit$rank_interior, fit$fit$k)
    # x_split1 has rows at the boundary (C1) and a full-rank interior design
    fit <- fracreg_fit(d, "stock_share", c("xs1", "x1", "x2"), f1, link = link)
    expect_true(fit$fit$separation$c1)
    expect_false(fit$fit$separation$applied)
  })

  test_that(paste(link, ": the outcome rules"), {
    # One stray value: rejected with the count and the range of the values
    # outside [0, 1], and no percentage hint (every value lies in [0, 100],
    # but only one of the nonzero values exceeds 1)
    r <- expect_reject(fracreg_fit(d, "y_hi", c("x1", "x2"), f1, link = link), "dep_out_of_range")
    expect_identical(r$data$n, 1L)
    expect_identical(c(r$data$min, r$data$max), c(1.2, 1.2))
    expect_false(r$data$percent)
    r <- expect_reject(fracreg_fit(d, "y_lo", c("x1", "x2"), f1, link = link), "dep_out_of_range")
    expect_identical(c(r$data$n, r$data$min, r$data$max), c(1, -0.1, -0.1))
    expect_false(r$data$percent)
    # A percentage column: every value in [0, 100] and most nonzero values
    # above 1, so the hint applies
    r <- expect_reject(fracreg_fit(d, "y_pct", c("x1", "x2"), f1, link = link), "dep_out_of_range")
    expect_identical(r$data$n, sum(d$y_pct > 1))
    expect_identical(c(r$data$min, r$data$max), c(min(d$y_pct[d$y_pct > 1]), 100))
    expect_true(r$data$percent)
    # Half the nonzero values above 1 is not more than half: no hint
    d3 <- d[d$stock_share > 0 & d$stock_share < 1, ][1:10, ]
    d3$y_half <- c(d3$stock_share[1:5], 2:6)
    r <- expect_reject(fracreg_fit(d3, "y_half", "x1", link = link), "dep_out_of_range")
    expect_identical(r$data$n, 5L)
    expect_false(r$data$percent)
    d3$y_half[5] <- 7
    r <- expect_reject(fracreg_fit(d3, "y_half", "x1", link = link), "dep_out_of_range")
    expect_true(r$data$percent)
    # 1 + 1e-9 is out of range, though fracreg accepts it
    r <- expect_reject(fracreg_fit(d, "y_eps_hi", c("x1", "x2"), f1, link = link), "dep_out_of_range")
    expect_identical(c(r$data$n, r$data$max), c(1, 1 + 1e-9))
    expect_false(r$data$percent)
    expect_identical(fr_edge_scalar(fr_edge_pick(e, "y_eps_hi", "fracreg", link, tol = "default"), "rc"), 0)
    expect_reject(fracreg_fit(d, "y_eps_lo", c("x1", "x2"), f1, link = link), "dep_out_of_range")
    for (v in c("y_c0", "y_c1", "y_c03")) {
      r <- expect_reject(fracreg_fit(d, v, c("x1", "x2"), f1, link = link), "dep_constant")
      expect_identical(r$data$value, d[[v]][1])
      expect_identical(fr_edge_scalar(fr_edge_pick(e, v, "fracreg", link, tol = "default"), "rc"), 2000)
    }
    d2 <- d
    d2$yf <- factor(d2$y_bin)
    r <- expect_reject(fracreg_fit(d2, "yf", c("x1", "x2"), f1, link = link), "dep_not_numeric")
    expect_true(r$data$binary01)
    # A 0/1 outcome: fitted, with the dep_binary Notice, and equal to the
    # binary analysis's robust fit
    fit <- fracreg_fit(d, "y_bin", c("x1", "x2"), f1, link = link)
    expect_true(any(vapply(fit$notes, function(n) n$code == "dep_binary", TRUE)))
    expect_true(fit$fit$binary)
    bf <- binreg_fit(d, "y_bin", c("x1", "x2"), f1, link = link, seType = "robust")
    expect_parity(setNames(fit$coefs$estimate, fit$coefs$key), setNames(bf$coefs$estimate, bf$coefs$key), paste(link, "binary b"))
    expect_parity(setNames(fit$coefs$se, fit$coefs$key), setNames(bf$coefs$se, bf$coefs$key), paste(link, "binary se"))
    expect_parity(c(ll = fit$fit$ll), c(ll = bf$fit$ll), paste(link, "binary ll"))
    # binary: the deviance R2 is McFadden's
    expect_parity(c(r2 = fit$fit$r2_dev), c(r2 = bf$fit$r2_p), paste(link, "binary deviance R2"))
  })

  test_that(paste(link, ": weights, few clusters, no predictors, a collinear term and missing values"), {
    expect_reject(fracreg_fit(d, "stock_share", c("x1", "x2"), f1, link = link, seType = "oim", weights = "w"), "weights_se_not_allowed")
    fit <- fracreg_fit(d, "stock_share", c("x1", "x2"), f1, link = link, seType = "cluster", cluster = "cluster_id", weights = "w_all")
    codes <- vapply(fit$notes, function(n) n$code, "")
    expect_true(all(c("rows_dropped", "negative_weights_dropped", "zero_weights_dropped") %in% codes))
    expect_identical(fit$fit$n, 1940L)
    fit <- fracreg_fit(d, "stock_share", character(0), character(0), link = link)
    expect_true(is.na(fit$fit$chi2))
    expect_identical(fit$fit$chi2_df, 0L)
    expect_true(any(vapply(fit$notes, function(n) n$code == "no_slopes", TRUE)))
    expect_equal(fit$fit$r2_dev, 0, tolerance = 1e-12)
    fit <- fracreg_fit(d, "stock_share", c("x1", "x2"), f1, link = link, seType = "cluster", cluster = "g3")
    expect_identical(fit$fit$n_clusters, 3L)
    expect_true(is.na(fit$fit$chi2))
    expect_true(any(vapply(fit$notes, function(n) n$code == "wald_unavailable_rank", TRUE)))
    expect_true(any(vapply(fit$notes, function(n) n$code == "few_clusters", TRUE)))
    fit <- fracreg_fit(d, "stock_share", c("x1", "x2", "x3"), f1, link = link)
    expect_identical(fit$coefs$omit_reason[fit$coefs$key == "cov:x3"], "collinear")
    fit <- fracreg_fit(d, "stock_share", c("x1_miss", "x2"), f1, link = link)
    expect_identical(fit$fit$n_dropped, 25L)
  })
}

test_that("fracreg_fit() rejects bad arguments", {
  expect_reject(fracreg_fit(d, "stock_share", "x1", link = "cloglog"), "bad_argument")
  expect_reject(fracreg_fit(d, "stock_share", "x1", seType = "hc3"), "bad_argument")
  expect_reject(fracreg_fit(d, "stock_share", "x1", seType = "cluster"), "cluster_missing")
  fit <- fracreg_fit(d, "stock_share", "x1")
  expect_identical(fit$fit$se_type, "robust")
  expect_identical(fit$fit$link, "logit")
})
