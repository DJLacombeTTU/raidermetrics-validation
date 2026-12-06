# test-countreg-edge.R
#
# countreg_fit() in the edge cases of script 45 (COUNT_SPEC.md, Section 5,
# test 4), Poisson and NB2, with the analyses' default standard errors
# (Poisson robust, NB2 model-based) unless marked:
#   - every case whose estimate exists (script 45b): against its R reference,
#     and against Stata's judged fit: the command's tight fit, or the
#     evaluator cntml's where the command does not reach the maximum (as FD3
#     decided for fractional regression). Stata's numbers are used only
#     through cnt_edge_ref(): a fit with return code 0 and nothing posted
#     after an error;
#   - NB2 at alpha = 0 (CD9): the Poisson fit with the note alpha_boundary;
#   - every case without an estimate: the factor levels omitted with their
#     rows (the WARNING's data: factor, level, rows), or the right rejection;
#   - the outcome rules (CD8), the exposure rules (CD7), weights, few
#     clusters, a collinear term, no predictors, missing values.

e <- read_cnt_edge()
d <- cnt_edge_data(e)

test_that("the edge variables are script 45's (count and sum)", {
  for (v in c("y", "xp", "xz", "xt", "xa", "xb", "xa1", "y_half", "y_bin", "y_012", "y_big", "y_huge", "mu_d", "y_det", "y_pois",
              "expo_miss", "lnmonths", "x1_miss", "x3", "g3", "g5", "g6", "w_miss", "w_zero", "w_neg", "w_all")) {
    x <- d[[v]]
    st_n <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "n"]
    st_s <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "sum"]
    expect_identical(as.numeric(sum(!is.na(x))), st_n, label = paste(v, "count"))
    expect_parity(c(s = sum(x, na.rm = TRUE)), c(s = st_s), paste(v, "sum"))
  }
  for (v in c("fz", "ft", "f0", "fr")) {
    st_s <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "sum"]
    expect_parity(c(s = sum(as.numeric(as.character(d[[v]])))), c(s = st_s), paste(v, "sum"))
  }
})

# The package's fit for each R reference of script 45b (its id: case, SE
# type, weights, cluster); the *_kept cases and w_kept are the package's fits
# on the full data, which drop the level or the rows themselves
cnt_edge_fit <- function(id, model) {
  p <- strsplit(id, "|", fixed = TRUE)[[1]]
  case <- p[1]
  se <- p[2]
  wt <- if (p[3] == "none") NULL else p[3]
  cl <- if (length(p) >= 4 && nzchar(p[4])) p[4] else NULL
  fit <- function(data, dep = "y", covs = c("x1", "x2"), factors = "f1", weights = wt, exposure = "months_observed", offset = NULL) {
    countreg_fit(data, dep, covs, factors, exposure = exposure, offset = offset, model = model, seType = se,
                 cluster = cl, weights = weights)
  }
  switch(case,
    f_zero_kept = fit(d, factors = "fz"),
    f_two_kept = fit(d, factors = "ft"),
    f_ref_kept = fit(d, factors = "f0"),
    f_rare = fit(d, factors = "fr"),
    x_zpos = fit(d, covs = c("xz", "x1", "x2")),
    x_two = fit(d, covs = c("xt", "x1", "x2")),
    comb1 = fit(d, covs = c("xa1", "xb", "x2")),
    y_half = fit(d, dep = "y_half"),
    y_bin = fit(d, dep = "y_bin"),
    y_012 = fit(d, dep = "y_012"),
    y_big = fit(d, dep = "y_big"),
    y_huge = fit(d, dep = "y_huge"),
    y_det = fit(d, dep = "y_det"),
    y_pois = fit(d, dep = "y_pois"),
    expo_miss = fit(d, exposure = "expo_miss"),
    offset_lnmonths = fit(d, exposure = NULL, offset = "lnmonths"),
    no_pred = fit(d, covs = character(0), factors = character(0)),
    collinear = fit(d, covs = c("x1", "x2", "x3")),
    few_clust = fit(d),
    x1_miss = fit(d, covs = c("x1_miss", "x2")),
    w_kept = fit(d, weights = "w_all"),
    nc1 = fit(cnt_edge_nc(d, -2000)),
    nc2 = fit(cnt_edge_nc(d, 2000)),
    stop("no fit for ", id)
  )
}
cnt_stata_case <- function(id) strsplit(id, "|", fixed = TRUE)[[1]][1]

# The cases whose judged Stata reference is cntml: the command does not reach
# the maximum (C2 Stage A; COUNT_SPEC.md, Section 4)
cnt_cntml_judged <- list(poisson = "y_big", nb2 = c("comb1", "nc1", "y_big", "y_huge", "no_pred|oim", "no_pred|cluster|none"))

for (model in c("poisson", "nb2")) {
  re <- read_cnt_edge_r(model)
  cmd <- if (model == "poisson") "poisson" else "nbreg"

  test_that(paste(model, ": the LP classification and the alpha boundary of script 45b agree with script 45's"), {
    cl <- re$classification
    expect_identical(cl$lp_exists, cl$stata_exists_poisson)
    expect_identical(cl$lp_exists, cl$stata_exists_nb2)
    expect_identical(sort(cl$case[!cl$lp_exists]), sort(c("f_zero", "f_two", "f_ref", "x_zint", "comb")))
    b <- re$boundary
    expect_identical(sort(unique(b$case[b$boundary])), c("y_012", "y_bin", "y_det"))
  })

  for (id in names(re$fits)) {
    rf <- re$fits[[id]]
    test_that(paste(model, id, ": against the R reference and Stata's judged fit"), {
      fit <- cnt_edge_fit(id, model)
      expect_gt(fit$fit$min_eigen, 0)
      expect_identical(fit$fit$boundary, isTRUE(rf$boundary))
      if (isTRUE(rf$boundary)) {
        expect_true("alpha_boundary" %in% note_codes(fit))
        expect_identical(fit$fit$alpha, 0)
        expect_identical(fit$fit$lr_alpha, 0)
        expect_lte(fit$fit$alpha_score0, 0)
      }
      terms <- rf$coef$term[is.finite(rf$coef$b)]
      for (q in c("b", "se", "z", "pvalue")) {
        a <- cnt_est(fit, q)
        tq <- if (q %in% c("z", "pvalue")) setdiff(terms, "lnalpha") else terms
        expect_parity(a[tq], setNames(rf$coef[[q]], rf$coef$term)[tq], paste(model, id, "R", q), p_rule = q == "pvalue")
      }
      expect_parity(c(ll = fit$fit$ll), c(ll = rf$ll), paste(model, id, "R ll"))
      expect_identical(as.numeric(fit$fit$n), as.numeric(rf$N))
      if (rf$se_type == "cluster") expect_identical(as.numeric(fit$fit$n_clusters), as.numeric(rf$N_clust))
      expect_setequal(sub("^cov:", "", fit$coefs$key[fit$coefs$omit_reason %in% "collinear"]), rf$omitted)

      # Stata's judged fit
      key <- if (rf$case == "no_pred") paste(rf$case, rf$se_type, rf$weights, sep = "|") else rf$case
      judged_ml <- any(startsWith(key, cnt_cntml_judged[[model]]))
      ccmd <- if (isTRUE(rf$boundary)) "poisson" else cmd
      ft <- cnt_edge_pick(e, cnt_stata_case(id), ccmd, model, rf$se_type, rf$weights, rf$cluster)
      fm <- cnt_edge_pick(e, cnt_stata_case(id), "cntml", model, rf$se_type, rf$weights, rf$cluster)
      expect_gt(nrow(ft), 0)
      expect_gt(nrow(fm), 0)
      ses <- cnt_edge_coef(ft, "se")[terms]
      reached <- cnt_edge_scalar(ft, "rc") == 0 && isTRUE(cnt_edge_scalar(ft, "converged") == 1) && all(is.finite(ses) & ses > 0) &&
        abs(cnt_edge_scalar(ft, "ll") - rf$ll) <= 1e-10 * abs(rf$ll)
      expect_identical(reached, !judged_ml, label = paste(model, id, "the command reaches the maximum"))
      x <- cnt_edge_ref(if (judged_ml) fm else ft)
      for (q in c("b", "se", "z", "pvalue")) {
        a <- cnt_est(fit, q)
        tq <- if (q %in% c("z", "pvalue")) setdiff(terms, "lnalpha") else terms
        expect_parity(a[tq], cnt_edge_coef(x, q)[tq], paste(model, id, "Stata", q), p_rule = q == "pvalue")
      }
      expect_parity(c(ll = fit$fit$ll), c(ll = cnt_edge_scalar(x, "ll")), paste(model, id, "Stata ll"))
      expect_identical(as.numeric(fit$fit$n), cnt_edge_scalar(x, "N"))
    })
  }

  test_that(paste(model, ": the cases without an estimate"), {
    # a factor level all at 0: omitted with its rows; the WARNING's data
    # names the factor, the level and the rows (CD6)
    for (cs in list(c("fz", "f_zero_kept"), c("ft", "f_two_kept"), c("f0", "f_ref_kept"))) {
      fit <- countreg_fit(d, "y", c("x1", "x2"), cs[1], exposure = "months_observed", model = model)
      nts <- Filter(function(n) n$code == "level_predicts_perfectly", fit$notes)
      expect_length(nts, if (cs[1] == "ft") 2 else 1)
      expect_identical(vapply(nts, function(n) n$data$factor, ""), rep(cs[1], length(nts)))
      expect_identical(vapply(nts, function(n) n$data$level, ""), if (cs[1] == "ft") c("4", "5") else if (cs[1] == "f0") "0" else "4")
      expect_identical(vapply(nts, function(n) n$data$n, 0L), rep(40L, length(nts)))
      expect_identical(vapply(nts, function(n) n$data$outcome, 0), rep(0, length(nts)))
      expect_identical(fit$fit$n_perfect, 40L * length(nts))
      if (cs[1] == "f0") expect_true("reference_changed" %in% note_codes(fit))
    }
    # a covariate positive only at the zeros: separation_split
    r <- expect_reject(countreg_fit(d, "y", c("xp", "x1", "x2"), "f1", exposure = "months_observed", model = model), "separation_split")
    expect_identical(r$data$variable, "xp")
    expect_identical(r$data$value, 0)
    expect_identical(r$data$direction, "zeros_above")
    expect_identical(r$data$n, sum(d$y == 0))
    # a combination: separation_combination, naming its columns
    r <- expect_reject(countreg_fit(d, "y", c("xa", "xb", "x2"), "f1", exposure = "months_observed", model = model),
                       "separation_combination")
    expect_setequal(r$data$keys, c("cov:xa", "cov:xb"))
    expect_identical(r$data$n, sum(d$y == 0))
  })

  test_that(paste(model, ": the negative controls pass the existence rule"), {
    for (covs in list(c("xz", "x1", "x2"), c("xt", "x1", "x2"), c("xa1", "xb", "x2"))) {
      fit <- countreg_fit(d, "y", covs, "f1", exposure = "months_observed", model = model)
      expect_false(fit$fit$separation$reject)
    }
    # x_two: the rows with y > 0 leave one free direction, along which the
    # rows at 0 move both ways (the null-space check passes it)
    fit <- countreg_fit(d, "y", c("xt", "x1", "x2"), "f1", exposure = "months_observed", model = model)
    expect_identical(fit$fit$nullspace_dim, 1L)
    fit <- countreg_fit(d, "y", c("x1", "x2"), "fr", exposure = "months_observed", model = model)
    expect_identical(fit$fit$nullspace_dim, 0L)
    expect_false("level_predicts_perfectly" %in% note_codes(fit))
  })

  test_that(paste(model, ": the outcome and exposure rules"), {
    r <- expect_reject(countreg_fit(d, "y_neg", "x1", exposure = "months_observed", model = model), "dep_negative")
    expect_identical(c(r$data$n, r$data$min), c(1, -1))
    expect_reject(countreg_fit(d, "y_zero", "x1", exposure = "months_observed", model = model), "dep_all_zero")
    if (model == "nb2") {
      r <- expect_reject(countreg_fit(d, "y_half", "x1", exposure = "months_observed", model = model), "dep_not_integer")
    } else {
      fit <- countreg_fit(d, "y_half", "x1", exposure = "months_observed", model = model)
      expect_identical(get_note(fit, "dep_not_integer")$data$n, sum(d$y_half != floor(d$y_half)))
      expect_null(fit$freq)
      expect_false(fit$fit$integer)
    }
    dd <- d
    dd$y_txt <- factor(dd$y)
    expect_reject(countreg_fit(dd, "y_txt", "x1", model = model), "dep_not_numeric")
    r <- expect_reject(countreg_fit(d, "y", "x1", exposure = "expo0", model = model), "exposure_not_positive")
    expect_identical(r$data$n, 1L)
    r <- expect_reject(countreg_fit(d, "y", "x1", exposure = "exponeg", model = model), "exposure_not_positive")
    expect_identical(r$data$n, 1L)
    expect_reject(countreg_fit(d, "y", "x1", exposure = "months_observed", offset = "lnmonths", model = model), "exposure_and_offset")
    # an infinite offset (the log of 0) is treated as missing (1.1.0,
    # INTERACTIONS_SPEC.md, Section 5.1; until then non_finite)
    fit <- countreg_fit(d, "y", "x1", offset = "lnexpo0", model = model)
    expect_identical(get_note(fit, "infinite_as_missing")$data, list(variable = "lnexpo0", n = sum(is.infinite(d$lnexpo0))))
    # a missing exposure drops the row, with the rows_dropped note
    fit <- countreg_fit(d, "y", c("x1", "x2"), "f1", exposure = "expo_miss", model = model)
    expect_identical(get_note(fit, "rows_dropped")$data$n, 25L)
  })

  test_that(paste(model, ": weights, few clusters, no predictors and a collinear term"), {
    expect_reject(countreg_fit(d, "y", "x1", exposure = "months_observed", model = model, seType = "oim", weights = "w"),
                  "weights_se_not_allowed")
    fit <- countreg_fit(d, "y", c("x1", "x2"), "f1", exposure = "months_observed", model = model, seType = "cluster",
                        cluster = "cluster_id", weights = "w_all")
    expect_identical(get_note(fit, "negative_weights_dropped")$data$n, 20L)
    expect_identical(get_note(fit, "zero_weights_dropped")$data$n, 20L)
    expect_identical(get_note(fit, "rows_dropped")$data$n, 20L)
    fit <- countreg_fit(d, "y", c("x1", "x2"), "f1", exposure = "months_observed", model = model, seType = "cluster", cluster = "g5")
    expect_identical(get_note(fit, "few_clusters")$data$G, 5L)
    fit <- countreg_fit(d, "y", character(0), character(0), exposure = "months_observed", model = model)
    expect_true("no_slopes" %in% note_codes(fit))
    fit <- countreg_fit(d, "y", c("x1", "x2", "x3"), "f1", exposure = "months_observed", model = model)
    expect_identical(get_note(fit, "collinear_omitted")$data$keys, "cov:x3")
  })
}

test_that("NB2's alpha boundary: the Poisson fit, alpha 0, the LR test 0 with p 1 (CD9)", {
  for (dep in c("y_bin", "y_012", "y_det")) {
    nb <- countreg_fit(d, dep, c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2")
    po <- countreg_fit(d, dep, c("x1", "x2"), "f1", exposure = "months_observed", model = "poisson", seType = "oim")
    expect_true(nb$fit$boundary)
    expect_equal(nb$coefs$estimate, po$coefs$estimate, tolerance = 1e-12)
    expect_equal(nb$coefs$se, po$coefs$se, tolerance = 1e-12)
    expect_identical(nb$dispersion$estimate[nb$dispersion$key == "alpha"], 0)
    expect_true(is.na(nb$dispersion$estimate[nb$dispersion$key == "lnalpha"]))
    expect_identical(nb$fit$lr_alpha_p, 1)
  }
  fit <- countreg_fit(d, "y_pois", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2")
  expect_false(fit$fit$boundary)
  expect_gt(fit$fit$alpha_score0, 0)
})

test_that("countreg_fit() rejects bad arguments", {
  expect_reject(countreg_fit(d, "y", "x1", model = "nb1"), "bad_argument")
  expect_reject(countreg_fit(d, "y", "x1", seType = "hc3"), "bad_argument")
  expect_reject(countreg_fit(d, "y", "x1", exposure = 3), "bad_argument")
  expect_reject(countreg_fit(d, "y", "x1", ciWidth = 100), "bad_argument")
})
