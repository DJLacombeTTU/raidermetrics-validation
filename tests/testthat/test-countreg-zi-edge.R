# test-countreg-zi-edge.R
#
# countreg_fit() with zero inflation in the edge cases of script 50
# (COUNT_SPEC.md, Section 9, Z1, test Z4; Z2 Stage A, the codes), ZIP and
# ZINB with the analyses' default standard errors (ZIP robust, ZINB
# model-based) unless marked:
#   - every case whose estimate exists (script 50b): against its R reference
#     and against Stata's judged fit (the command's tight fit where it
#     reaches the maximum, the evaluator ziml's where it does not);
#   - ZINB at alpha = 0: the ZIP fit with the note alpha_boundary;
#   - every case without an estimate: the rejection and its data, the
#     inflation level all at 0 omitted with its rows;
#   - the outcome rules, missing values, a single-level factor, a collinear
#     inflation covariate, few clusters and weights x 10.

e <- read_zi_edge()
d <- zi_edge_data(e)

test_that("the edge variables are script 50's (count and sum), and Z0's draws are rebuilt", {
  for (v in c("y", "late_payments", "y_pois", "y_zip", "y_few", "dpos", "dzero", "x_zint", "x_zpos", "y_nozero", "y_half", "y_neg",
              "x2_miss", "g3", "g5", "g6", "w10")) {
    x <- d[[v]]
    st_n <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "n"]
    st_s <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "sum"]
    expect_identical(as.numeric(sum(!is.na(x))), st_n, label = paste(v, "count"))
    expect_parity(c(s = sum(x, na.rm = TRUE)), c(s = st_s), paste(v, "sum"))
  }
  for (v in c("f4", "f4p")) {
    st_s <- e$value[e$case == "data" & e$block == "data" & e$term == v & e$quantity == "sum"]
    expect_parity(c(s = sum(as.numeric(as.character(d[[v]])))), c(s = st_s), paste(v, "sum"))
  }
  expect_identical(c(sum(d$y_pois == 0), sum(d$y_zip == 0), sum(d$y_few == 0)), c(593L, 876L, 110L))
})

zi_edge_fit <- function(model, dep = "y", covs = c("x1", "x2"), ic = "x2", ifac = "f1", se = NULL, cl = NULL, wt = NULL) {
  countreg_fit(d, dep, covs, "f1", exposure = "months_observed", model = model, seType = se, cluster = cl, weights = wt,
               zeroInflated = TRUE, inflCovs = ic, inflFactors = ifac)
}
# The package's call for each R reference of script 50b (its id: case, SE
# type, weights, cluster); f4_inf_kept is the package's fit on the full data,
# which drops the level all at 0 and its rows itself
zi_edge_call <- function(case, model, se, wt, cl) {
  f <- function(...) zi_edge_fit(model, se = se, cl = cl, wt = wt, ...)
  switch(case,
    f4_inf_kept = f(ifac = "f4"),
    dpos_cnt = f(covs = c("x1", "x2", "dpos")),
    xzpos_cnt = f(covs = c("x1", "x2", "x_zpos")),
    ypois_icons = f(dep = "y_pois", ic = NULL, ifac = NULL),
    lp_icons = f(dep = "late_payments", ic = NULL, ifac = NULL),
    lp_inf = f(dep = "late_payments"),
    yzip_inf = f(dep = "y_zip"),
    x2miss_inf = f(ic = "x2_miss"),
    fsingle_inf = f(ifac = "fsingle"),
    xconst_inf = f(ic = c("x2", "xconst")),
    few_clust = f(),
    w10 = f(),
    stop("no call for ", case))
}

for (zm in c("zip", "zinb")) {
  model <- if (zm == "zip") "poisson" else "nb2"
  re <- read_zi_edge_r(zm)
  for (id in names(re$fits)) {
    rf <- re$fits[[id]]
    test_that(paste(zm, id, ": the estimate matches its R reference and Stata's judged fit"), {
      fit <- zi_edge_call(rf$case, model, rf$se_type, if (rf$weights == "none") NULL else rf$weights,
                          if (nzchar(rf$cluster)) rf$cluster else NULL)
      expect_identical(as.numeric(fit$fit$n), as.numeric(rf$N))
      if (isTRUE(rf$alpha_boundary)) {
        expect_true(fit$fit$boundary)
        expect_identical(fit$dispersion$estimate[fit$dispersion$key == "alpha"], 0)
        nt <- get_note(fit, "alpha_boundary")
        expect_true(nt$data$zero_inflated)
      }
      terms <- rf$coef$term[is.finite(rf$coef$b)]
      ccmd <- if (isTRUE(rf$alpha_boundary)) "zip" else zm
      ft <- zi_edge_pick(e, rf$case, ccmd, zm, rf$se_type, rf$weights, rf$cluster)
      fm <- zi_edge_pick(e, rf$case, "ziml", zm, rf$se_type, rf$weights, rf$cluster)
      ses <- zi_edge_coef(ft, "se")[terms]
      reached <- isTRUE(zi_edge_scalar(ft, "converged") == 1) && all(is.finite(ses) & ses > 0) &&
        isTRUE(abs(zi_edge_scalar(ft, "ll") - rf$ll) <= 1e-10 * abs(rf$ll))
      judged <- if (reached) ft else fm
      for (q in c("b", "se", "z", "pvalue")) {
        keep <- if (q %in% c("z", "pvalue")) setdiff(terms, "lnalpha") else terms
        a <- zi_est(fit, q)[keep]
        expect_parity(a, setNames(rf$coef[[q]], rf$coef$term)[keep], paste(zm, id, "R", q), p_rule = q == "pvalue")
        expect_parity(a, zi_edge_coef(judged, q)[keep], paste(zm, id, "Stata", q), p_rule = q == "pvalue")
      }
      expect_parity(c(ll = fit$fit$ll), c(ll = rf$ll), paste(zm, id, "R ll"))
      if (length(rf$omitted)) {
        om <- zi_name(fit$coefs$key[fit$coefs$omitted & fit$coefs$omit_reason == "collinear"])
        expect_true(all(setdiff(rf$omitted, "inflate:1.fsingle") %in% om), label = paste(zm, id, "omitted"))
      }
      if (rf$case == "f4_inf_kept") {
        nt <- get_note(fit, "inflate_level_all_zero")
        expect_identical(nt$data[c("factor", "level", "n")], list(factor = "f4", level = "4", n = 97L))
      }
      if (rf$case == "fsingle_inf") expect_true("factor_single_level" %in% note_codes(fit))
      if (rf$case == "x2miss_inf") expect_identical(get_note(fit, "rows_dropped")$data$n, 25L)
      if (rf$case == "few_clust") expect_true("few_clusters" %in% note_codes(fit))
    })
  }
}

test_that("separation in the inflation equation: the rejections and their data", {
  for (model in c("poisson", "nb2")) {
    r <- expect_reject(zi_edge_fit(model, ic = c("x2", "dpos")), "inflate_separation_split")
    expect_identical(r$data[c("variable", "direction")], list(variable = "dpos", direction = "zeros_below"))
    r <- expect_reject(zi_edge_fit(model, ic = c("x2", "dzero")), "inflate_separation_split")
    expect_identical(r$data[c("variable", "direction")], list(variable = "dzero", direction = "zeros_above"))
    r <- expect_reject(zi_edge_fit(model, ic = c("x2", "x_zint")), "inflate_separation_split")
    expect_identical(r$data$variable, "x_zint")
    r <- expect_reject(zi_edge_fit(model, ic = c("x2", "x_zpos")), "inflate_separation_split")
    expect_identical(r$data$variable, "x_zpos")
    r <- expect_reject(zi_edge_fit(model, ifac = "f4p"), "inflate_level_all_positive")
    expect_identical(r$data[c("factor", "level", "n")], list(factor = "f4p", level = "4", n = 103L))
    # dzero in both equations: the count equation's rule comes first
    r <- expect_reject(zi_edge_fit(model, covs = c("x1", "x2", "dzero"), ic = c("x2", "dzero")), "separation_split")
    expect_identical(r$data$variable, "dzero")
  }
})

test_that("no maximum without separation (code 5): inflation_not_identified, naming the diverging terms", {
  r <- expect_reject(zi_edge_fit("nb2", covs = c("x1", "x2", "dpos")), "inflation_not_identified")
  expect_identical(r$data$labels, "f1: High income")
  expect_lt(r$data$min_rel_info, 1e-10)
  r <- expect_reject(zi_edge_fit("nb2", dep = "late_payments"), "inflation_not_identified")
  expect_setequal(r$data$labels, c("Intercept", "f1: Middle income"))
  r <- expect_reject(zi_edge_fit("poisson", dep = "y_pois"), "inflation_not_identified")
  expect_setequal(r$data$labels, c("Intercept", "f1: High income"))
})

# Script 54's design B (exact ZINB) for replication r, drawn as the script
# draws it
mc54_design_b <- function(r) {
  b <- read_sim_pw()
  f1c <- as.integer(b$f1)
  n <- nrow(b)
  eta0 <- -2.934827518208 + 0.5 * b$x1 - 0.4 * b$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
  pi_true <- stats::plogis(-1.2 + 0.6 * b$x2 - 0.5 * (f1c == 3))
  set.seed(46761027 + r)
  b$months <- sample.int(31, n, replace = TRUE) + 5L
  V <- stats::runif(n)
  g <- stats::qgamma(stats::runif(n), shape = 1, scale = 1)
  U <- stats::runif(n)
  b$y <- ifelse(V < pi_true, 0, stats::qpois(U, b$months * exp(eta0) * g))
  b
}

test_that("a converged fit below a supremum it does not attain: the ridge search rejects it (Z1, step 6)", {
  # Script 54's design B replications whose identified fit is a local
  # maximum: Newton from the High-income inflation coefficient at -40 or +40
  # climbs higher as inflation coefficients diverge (168: pi -> 0 for the
  # High-income rows; 293 and 443: a split in x2 as well)
  cases <- list(list(r = 168, link = "logit", value = -40), list(r = 168, link = "probit", value = -40),
                list(r = 293, link = "logit", value = 40), list(r = 443, link = "logit", value = 40))
  for (cs in cases) {
    db <- mc54_design_b(cs$r)
    zf <- function() {
      countreg_fit(db, "y", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = "oim", zeroInflated = TRUE,
                   inflCovs = "x2", inflFactors = "f1", inflLink = cs$link)
    }
    lab <- paste("replication", cs$r, cs$link)
    r <- expect_reject(zf(), "inflation_not_identified")
    expect_identical(r$data$labels, "f1: High income", label = lab)
    expect_identical(r$data$ridge_key, "eq:inflate|fac:2:f1:High income", label = lab)
    expect_identical(r$data$ridge_value, cs$value, label = lab)
    expect_gt(r$data$ll_ridge - r$data$ll, 1e-6 * abs(r$data$ll), label = lab)
    expect_identical(r$data$variable, "y", label = lab)
    expect_identical(r$data$search, "ridge", label = lab)
    # without the searches, the same data give an identified fit at the lower
    # ll (293 logit is also rejected by the separation search)
    f <- with_mocked_bindings(zf(), countreg_zi_ridge = function(...) NULL, countreg_zi_separation = function(...) NULL,
                              .package = "raidermetrics")
    expect_equal(f$fit$ll, r$data$ll, tolerance = 1e-12, label = lab)
    expect_identical(f$fit$status_starts[[f$fit$start]], "converged", label = lab)
  }
})

test_that("a converged fit below the limit along a separation of zeros: the separation search rejects it (Z1, step 6)", {
  # Script 54's design B replication 293, probit: the 30 zeros with the
  # largest x2 in each income group lie beyond a hyperplane with every
  # positive count on or below it, so along that direction they go to
  # pi = 1 and every other row to pi = 0; the limit, NB2 without inflation on
  # the other 1,970 rows, lies 0.92 above the identified fit, and no single
  # inflation coefficient at -40 or +40 reaches it
  db <- mc54_design_b(293)
  zf <- function() {
    countreg_fit(db, "y", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = "oim", zeroInflated = TRUE,
                 inflCovs = "x2", inflFactors = "f1", inflLink = "probit")
  }
  r <- expect_reject(zf(), "inflation_not_identified")
  expect_identical(r$data$search, "separation")
  expect_identical(r$data$labels, c("Intercept", "x2"))
  expect_identical(r$data$keys, c("eq:inflate|intercept", "eq:inflate|cov:x2"))
  expect_identical(r$data$variable, "y")
  expect_identical(r$data$n_separated, 30L)
  keys_z <- c("eq:inflate|intercept", "eq:inflate|cov:x2", "eq:inflate|fac:2:f1:Middle income", "eq:inflate|fac:2:f1:High income")
  expect_identical(names(r$data$direction), keys_z)
  expect_equal(unname(r$data$direction), c(-1, 0.416, -0.266, -0.372), tolerance = 2e-3)
  expect_gt(r$data$ll_ridge - r$data$ll, 1e-6 * abs(r$data$ll))
  # the rows the direction sends to pi = 1: zeros only, the largest x2 in
  # each income group (22 Low, 7 Middle, 1 High)
  Zd <- cbind(1, db$x2, db$f1 == "Middle income", db$f1 == "High income")
  sep <- drop(Zd %*% r$data$direction) > 1e-8
  expect_identical(sum(sep), 30L)
  expect_true(all(db$y[sep] == 0))
  expect_identical(as.vector(table(db$f1[sep])), c(22L, 7L, 1L))
  for (lev in levels(db$f1)) {
    expect_gt(min(db$x2[sep & db$f1 == lev]), max(db$x2[db$y > 0 & db$f1 == lev]))
  }
  # the point Newton reaches along it is the limit: NB2 without inflation on
  # the rows not separated
  pl <- countreg_fit(db[!sep, ], "y", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = "oim")
  expect_equal(r$data$ll_ridge, pl$fit$ll, tolerance = 1e-8)
  # without the separation search the ridge search finds nothing, and the
  # identified fit at the lower ll is reported
  f <- with_mocked_bindings(zf(), countreg_zi_separation = function(...) NULL, .package = "raidermetrics")
  expect_equal(f$fit$ll, r$data$ll, tolerance = 1e-12)
  expect_identical(f$fit$status_starts[[f$fit$start]], "converged")
})

test_that("the separation limit between the two links' fits: the logit is rejected, the probit is kept (Z1, step 6)", {
  # Script 54's design B replication 404: 27 zeros separable from every
  # positive count; the limit, NB2 without inflation on the other rows, lies
  # 0.060 above the logit's identified fit and 0.064 below the probit's
  db <- mc54_design_b(404)
  zf <- function(link) {
    countreg_fit(db, "y", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = "oim", zeroInflated = TRUE,
                 inflCovs = "x2", inflFactors = "f1", inflLink = link)
  }
  r <- expect_reject(zf("logit"), "inflation_not_identified")
  expect_identical(r$data$search, "separation")
  expect_identical(r$data$n_separated, 27L)
  expect_equal(unname(r$data$direction), c(-1, 0.258, 0.297, 0.3245), tolerance = 2e-3)
  Zd <- cbind(1, db$x2, db$f1 == "Middle income", db$f1 == "High income")
  sep <- drop(Zd %*% r$data$direction) > 1e-8
  expect_identical(sum(sep), 27L)
  expect_true(all(db$y[sep] == 0))
  expect_identical(as.vector(table(db$f1[sep])), c(3L, 15L, 9L))
  pl <- countreg_fit(db[!sep, ], "y", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = "oim")
  expect_equal(r$data$ll_ridge, pl$fit$ll, tolerance = 1e-8)
  expect_gt(r$data$ll_ridge - r$data$ll, 1e-6 * abs(r$data$ll))
  f <- zf("probit")
  expect_identical(f$fit$status_starts[[f$fit$start]], "converged")
  expect_gt(f$fit$ll, pl$fit$ll + 1e-6 * abs(pl$fit$ll))
})

# The full boundary pi -> 0 is reported as the fit without inflation (Z1,
# step 6, as settled after Z3): phase 1's fit on the same rows, identical to
# countreg_fit() with zeroInflated = FALSE, with the Zero Inflation
# statistics at pi = 0 and the INFO note inflation_boundary
expect_boundary_fit <- function(fit, plain, dep, zm, predictors, label) {
  expect_true(fit$fit$inflation_boundary, label = label)
  expect_true(fit$fit$zero_inflated, label = label)
  cnt <- fit$coefs$equation == "count"
  expect_identical(fit$coefs$key[cnt], plain$coefs$key)
  expect_identical(fit$coefs$estimate[cnt], plain$coefs$estimate)
  expect_identical(fit$coefs$se[cnt], plain$coefs$se)
  expect_true(all(is.na(fit$coefs$estimate[!cnt])))
  expect_true(all(fit$coefs$omit_reason[!cnt] == "pi_boundary"))
  expect_identical(fit$vcov, plain$vcov)
  expect_identical(fit$irr, plain$irr)
  expect_identical(fit$dispersion, plain$dispersion)
  expect_identical(fit$ame, plain$ame)
  expect_identical(fit$mem, plain$mem)
  expect_identical(fit$pred_margins, plain$pred_margins)
  expect_identical(fit$freq, plain$freq)
  for (q in c("n", "ll", "ll0", "chi2", "chi2_p", "aic", "bic", "alpha", "lr_alpha", "lr_alpha_p", "boundary")) {
    expect_identical(fit$fit[[q]], plain$fit[[q]], label = paste(label, q))
  }
  expect_identical(c(fit$fit$ll_plain, fit$fit$aic_plain, fit$fit$bic_plain), c(plain$fit$ll, plain$fit$aic, plain$fit$bic))
  expect_identical(fit$fit$pi_bar, 0)
  expect_identical(fit$fit$lr_zi, 0)
  expect_identical(fit$fit$lr_zi_p, if (predictors) NA_real_ else 1)
  expect_identical(fit$fit$zeros_zi, plain$freq$table$predicted[1])
  nt <- get_note(fit, "inflation_boundary")
  expect_identical(nt$data, list(variable = dep, model = zm, predictors = predictors))
  expect_false(any(c("inflation_not_identified", "starts_differ") %in% note_codes(fit)))
}

test_that("pi -> 0 for every row: the fit without inflation, with pi = 0, LR 0 and the note inflation_boundary", {
  pf <- function(model, dep = "y", covs = c("x1", "x2"), data = d, ...) {
    countreg_fit(data, dep, covs, "f1", exposure = "months_observed", model = model, ...)
  }
  expect_boundary_fit(zi_edge_fit("poisson", dep = "y_few"), pf("poisson", "y_few"), "y_few", "zip", TRUE, "zip y_few")
  expect_boundary_fit(zi_edge_fit("nb2", dep = "y_few"), pf("nb2", "y_few"), "y_few", "zinb", TRUE, "zinb y_few")
  expect_boundary_fit(zi_edge_fit("nb2", covs = c("x1", "x2", "x_zpos")), pf("nb2", covs = c("x1", "x2", "x_zpos")),
                      "y", "zinb", TRUE, "zinb x_zpos")
  # intercept-only inflation: the chi-bar-squared(01) p is 1
  for (model in c("poisson", "nb2")) {
    zm <- if (model == "poisson") "zip" else "zinb"
    expect_boundary_fit(zi_edge_fit(model, dep = "y_few", ic = NULL, ifac = NULL), pf(model, "y_few"), "y_few", zm, FALSE,
                        paste(zm, "y_few, intercept-only"))
  }
  # the rows: an inflation covariate missing in 25 rows drops them (with the
  # note rows_dropped), and the fit without inflation uses the same rows
  f <- zi_edge_fit("poisson", dep = "y_few", ic = "x2_miss")
  expect_boundary_fit(f, pf("poisson", "y_few", data = d[!is.na(d$x2_miss), ]), "y_few", "zip", TRUE, "zip y_few, x2_miss")
  expect_identical(f$fit$n_dropped, 25L)
  expect_identical(get_note(f, "rows_dropped")$data$n, 25L)
  # the SE types and weights pass through
  f <- zi_edge_fit("nb2", dep = "y_few", se = "cluster", cl = "cluster_id", wt = "w")
  expect_boundary_fit(f, pf("nb2", "y_few", seType = "cluster", cluster = "cluster_id", weights = "w"), "y_few", "zinb", TRUE,
                      "zinb y_few, weighted clustered")
})

test_that("the outcome rules with zero inflation", {
  for (model in c("poisson", "nb2")) {
    r <- expect_reject(zi_edge_fit(model, dep = "y_nozero"), "zi_no_zeros")
    expect_identical(r$data$variable, "y_nozero")
    expect_reject(zi_edge_fit(model, dep = "y_allzero"), "dep_all_zero")
    # not a whole number: rejected for ZIP too (Z1, Choices 1)
    r <- expect_reject(zi_edge_fit(model, dep = "y_half"), "dep_not_integer")
    expect_identical(r$data$n, sum(d$y_half != floor(d$y_half)))
    expect_reject(zi_edge_fit(model, dep = "y_neg"), "dep_negative")
    expect_reject(zi_edge_fit(model, wt = "w", se = "oim"), "weights_se_not_allowed")
  }
})
