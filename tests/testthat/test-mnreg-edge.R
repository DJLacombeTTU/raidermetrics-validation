# test-mnreg-edge.R
#
# mnreg_fit() in the edge cases of script 30 (MULTINOMIAL_SPEC.md, Section 5,
# test 4), for each link against Stata's mlogit or mprobit (intpoints(100)):
# the 15 separation cases (9 with no finite MLE, 6 finite negative controls),
# the outcome rules and MD1's limits, missing values, zero and negative
# weights, few clusters, a collinear term and no predictors.
# Stata's numbers are used only through edge_ref(): never from a fit with
# rc != 0 or estimates posted after an error. Where script 30b has an R
# reference for the fit (every case Stata fits to an identified estimate,
# except many11), the package is judged against it too, and 30b's references
# are compared with Stata's fits. The data are script 30's
# (validation/output/30_sim_multinomial_edge.dta), checked against the row
# counts and sums script 30 recorded.

e <- read_mn_edge()
ed <- read_mn_edge_data()
ed$mode <- factor(mn_labels[ed$mode], levels = mn_labels)
codes <- function(x) factor(as.character(x), levels = as.character(sort(unique(x))))
rref <- list(logit = read_mn_edge_r("logit"), probit = read_mn_edge_r("probit"))
r_used <- new.env()

test_that("the edge data are script 30's", {
  for (v in c("u_e", "x_rest", "x_restq", "x_block", "x_pb", "x_pn", "f_one", "f_never", "f_nobase", "f_refnw",
              "f_rare", "f_single", "y_comb", "y_cpair", "y_many11", "y_many31", "x1_miss", "w_zero", "w_neg")) {
    r <- e[e$block == "data" & e$term == v, ]
    x <- as.numeric(ed[[v]])
    expect_identical(sum(!is.na(x)), as.integer(r$value[r$quantity == "n"]), label = paste(v, "n"))
    expect_equal(sum(x, na.rm = TRUE), r$value[r$quantity == "sum"], tolerance = 1e-12, label = paste(v, "sum"))
  }
})

# The package's fit against a completed Stata fit and, where script 30b has
# one, its R reference: coefficients (b, se, z, p), N and the log likelihood
expect_mn_edge_parity <- function(fit, x, label, levels = mn_f1_levels, factor = "f1") {
  x <- edge_ref(x)
  rf <- mn_edge_r_fit(rref[[link]], x)
  for (q in c("b", "se", "z", "pvalue")) {
    est <- mn_est_coef(fit$coefs, q, fit$fit$categories, levels = levels, factor = factor)
    expect_parity(est, mn_edge_coef(x, q), paste(label, q), p_rule = q == "pvalue")
    if (!is.null(rf)) expect_parity(est, mn_edge_r_coef(rf, q), paste(label, q, "(R)"), p_rule = q == "pvalue")
  }
  expect_identical(as.numeric(fit$fit$n), mn_edge_scalar(x, "N"))
  expect_parity(c(ll = fit$fit$ll), c(ll = mn_edge_scalar(x, "ll")), paste(label, "ll"))
  if (!is.null(rf)) {
    expect_identical(as.numeric(fit$fit$n), as.numeric(rf$N))
    expect_parity(c(ll = fit$fit$ll), c(ll = rf$ll), paste(label, "ll (R)"))
    assign(paste(link, rf$case, rf$se_type, rf$weights), TRUE, envir = r_used)
  }
}
fit_cov <- function(v, data = ed, ...) mnreg_fit(data, "mode", c("x1", "x2", v), "f1", link = link, ...)
fit_fac <- function(v, data = ed, ...) {
  data[[v]] <- codes(data[[v]])
  mnreg_fit(data, "mode", c("x1", "x2"), v, link = link, ...)
}
# Stata did not give an identified fit: it stopped (r(430)), or its SEs are
# unbounded or its variance matrix is rank deficient
expect_stata_unidentified <- function(x, label) {
  rc <- mn_edge_rc(x)
  bad <- rc != 0 || mn_edge_scalar(x, "max_se") > 100 || mn_edge_scalar(x, "rank_V") < 18
  expect_true(bad, label = label)
}

for (link in c("logit", "probit")) {
model <- c(logit = "mlogit", probit = "mprobit")[[link]]
ef <- function(case) mn_edge_fit(e, case, model)
lab <- function(x) paste0(link, ": ", x)

test_that(lab("script 30b's R references agree with Stata's fits under the decision rule"), {
  cmp <- mn_edge_compare(e, rref[[link]])
  expect_length(unique(cmp$fit), 19)
  bad <- cmp[!cmp$pass, ]
  expect(nrow(bad) == 0, sprintf("%d of %d values differ, first %s %s %s: Stata %s, R %s", nrow(bad), nrow(cmp),
                                 bad$fit[1], bad$quantity[1], bad$term[1], bad$stata[1], bad$r[1]))
})

test_that(lab("a covariate splitting the outcomes into two groups is rejected before fitting (x_rest, x_restq, x_block)"), {
  r <- expect_reject(fit_cov("x_rest"), "separation_split")
  expect_identical(r$data$lower, c("Car", "Bus", "Train"))
  expect_identical(r$data$upper, "Walk")
  r <- expect_reject(fit_cov("x_restq"), "separation_split_quasi")
  expect_identical(r$data$value, 1)
  expect_identical(r$data$upper, "Walk")
  r <- expect_reject(fit_cov("x_block"), "separation_split")
  expect_identical(r$data$lower, c("Car", "Bus"))
  expect_identical(r$data$upper, c("Train", "Walk"))
  for (v in c("x_rest", "x_restq", "x_block")) expect_stata_unidentified(ef(v), paste("Stata", v))
})

test_that(lab("a covariate separating one pair of outcomes only is fitted and matches Stata (x_pb, x_pn)"), {
  for (v in c("x_pb", "x_pn")) {
    fit <- fit_cov(v)
    expect_false("separation_combination" %in% note_codes(fit))
    expect_mn_edge_parity(fit, ef(v), v)
  }
})

test_that(lab("a factor level all of one outcome is omitted with its rows and matches Stata's fit on the remaining rows (f_one, f_single)"), {
  for (v in c("f_one", "f_single")) {
    fit <- fit_fac(v)
    nt <- get_note(fit, "level_predicts_outcome")
    expect_identical(nt$data$factor, v)
    expect_identical(nt$data$level, "4")
    expect_identical(nt$data$n, if (v == "f_one") 40L else 1L)
    if (v == "f_one") expect_identical(nt$data$outcome, "Bus")
    expect_identical(fit$coefs$omit_reason[fit$coefs$term_key == raidermetrics:::term_key_fac(v, "4")][1], "perfect")
    expect_mn_edge_parity(fit, ef(paste0(v, "_drop")), paste(v, "dropped"), levels = c("1", "2", "3", "4"), factor = v)
    expect_stata_unidentified(ef(v), paste("Stata", v))
  }
})

test_that(lab("a factor level with an empty outcome cell is rejected, naming the factor, level and outcome (f_never, f_nobase, f_refnw)"), {
  for (cs in list(c("f_never", "4", "Walk"), c("f_nobase", "4", "Car"), c("f_refnw", "1", "Walk"))) {
    r <- expect_reject(fit_fac(cs[1]), "level_outcome_empty")
    expect_length(r$data$cells, 1)
    expect_identical(r$data$cells[[1]]$factor, cs[1])
    expect_identical(r$data$cells[[1]]$level, cs[2])
    expect_identical(r$data$cells[[1]]$outcomes, cs[3])
    expect_stata_unidentified(ef(cs[1]), paste("Stata", cs[1]))
  }
})

test_that(lab("a level with every outcome, one of them once, is fitted and matches Stata (f_rare)"), {
  fit <- fit_fac("f_rare")
  expect_false(any(c("level_predicts_outcome", "separation_combination") %in% note_codes(fit)))
  expect_mn_edge_parity(fit, ef("f_rare"), "f_rare", levels = c("1", "2", "3", "4"), factor = "f_rare")
})

test_that(lab("separation by a combination is rejected after fitting (comb); a combination separating one pair is fitted (cpair)"), {
  d2 <- ed
  d2$mode <- factor(mn_labels[ed$y_comb], levels = mn_labels)
  r <- expect_reject(mnreg_fit(link = link, d2, "mode", c("x1", "x2"), "f1"), "separation_combination")
  expect_true(r$data$diagnostics$c1)
  expect_true(r$data$n > 0)
  expect_stata_unidentified(ef("comb"), "Stata comb")
  d2$mode <- factor(mn_labels[ed$y_cpair], levels = mn_labels)
  fit <- mnreg_fit(link = link, d2, "mode", c("x1", "x2"), "f1")
  expect_mn_edge_parity(fit, ef("cpair"), "cpair")
})

test_that(lab("one row at a fitted probability of numerically 1 is fitted, at any scale of x1 (nc1, nc2)"), {
  nc <- rbind(ed, ed[1, ])
  nc$x1[nrow(nc)] <- 200
  nc$mode[nrow(nc)] <- "Walk"
  fit <- mnreg_fit(link = link, nc, "mode", c("x1", "x2"), "f1")
  expect_true(fit$fit$separation$c1)
  expect_false(fit$fit$separation$reject)
  expect_mn_edge_parity(fit, ef("nc1"), "nc1")
  nc$x1e5 <- nc$x1 * 1e5
  fit2 <- mnreg_fit(link = link, nc, "mode", c("x1e5", "x2"), "f1")
  expect_false(fit2$fit$separation$reject)
  expect_mn_edge_parity(fit2, ef("nc2"), "nc2")
})

test_that(lab("the outcome rules: an empty category, two categories, one category, and MD1's limits"), {
  d2 <- ed
  d2$mode <- factor(mn_labels[ed$y_empty], levels = mn_labels)
  fit <- mnreg_fit(link = link, d2, "mode", c("x1", "x2"), "f1")
  expect_identical(get_note(fit, "empty_category")$data$categories, "Train")
  expect_identical(fit$fit$categories, c("Car", "Bus", "Walk"))
  expect_mn_edge_parity(fit, ef("empty"), "empty")
  d2$y2 <- ed$y2
  expect_reject(mnreg_fit(link = link, d2, "y2", c("x1", "x2"), "f1"), "dep_two_categories")
  expect_identical(mn_edge_rc(ef("two_cat")), 0)
  d2$y_const <- 1
  expect_reject(mnreg_fit(link = link, d2, "y_const", c("x1", "x2"), "f1"), "dep_constant")
  expect_identical(mn_edge_rc(ef("const")), 148)
  # Script 30's baseoutcome(1) names the value 1, the second of the codes 0 to 10
  fit <- mnreg_fit(link = link, ed, "y_many11", c("x1", "x2"), "f1", baseLevel = "1")
  nt <- get_note(fit, "dep_many_categories")
  expect_identical(nt$data$k, 11L)
  expect_identical(nt$data$q, 50L)
  expect_mn_edge_parity(fit, ef("many11"), "many11")
  r <- expect_reject(mnreg_fit(link = link, ed, "y_many31", c("x1", "x2"), "f1"), "dep_too_many_categories")
  expect_identical(r$data$k, 31L)
  expect_identical(mn_edge_rc(ef("many31")), if (link == "logit") 0 else 149)
})

test_that(lab("missing values, zero and negative weights"), {
  fit <- mnreg_fit(link = link, ed, "mode", c("x1_miss", "x2"), "f1")
  expect_identical(get_note(fit, "rows_dropped")$data$n, 25L)
  expect_mn_edge_parity(fit, ef("x1_miss"), "x1_miss")
  fit <- mnreg_fit(link = link, ed, "mode", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id", weights = "w_zero")
  expect_identical(get_note(fit, "zero_weights_dropped")$data$n, 20L)
  expect_mn_edge_parity(fit, ef("w_zero"), "w_zero")
  # Stata refuses negative weights; the module drops their rows with a note
  x <- ef("w_neg")
  expect_identical(mn_edge_rc(x), 402)
  expect_identical(mn_edge_msg(x, "last_line"), "negative weights encountered")
  fit <- mnreg_fit(link = link, ed, "mode", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id", weights = "w_neg")
  expect_identical(get_note(fit, "negative_weights_dropped")$data$n, 20L)
  sub <- ed[ed$w_neg > 0, ]
  ref <- mnreg_fit(link = link, sub, "mode", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id", weights = "w_neg")
  expect_identical(fit$coefs, ref$coefs)
  kept <- ed[ed$w_zero > 0 & ed$w_neg > 0, ]
  fit <- mnreg_fit(link = link, kept, "mode", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id", weights = "w")
  expect_mn_edge_parity(fit, ef("w_kept"), "w_kept")
})

test_that(lab("few clusters: the model test is missing with the rank note, df as Stata's"), {
  for (g in c(3, 5)) {
    fit <- mnreg_fit(link = link, ed, "mode", c("x1", "x2"), "f1", seType = "cluster", cluster = paste0("g", g))
    x <- ef(paste0("few_clust", g))
    expect_mn_edge_parity(fit, x, paste("few clusters", g))
    expect_true(is.na(fit$fit$chi2))
    expect_identical(as.numeric(fit$fit$chi2_df), mn_edge_scalar(x, "df_m"))
    expect_true(is.na(mn_edge_scalar(x, "chi2")))
    expect_true("wald_unavailable_rank" %in% note_codes(fit))
    expect_true("few_clusters" %in% note_codes(fit))
  }
})

test_that(lab("a collinear term is omitted, as Stata omits it"), {
  fit <- mnreg_fit(link = link, ed, "mode", c("x1", "x2", "x3"), "f1")
  expect_true(all(fit$coefs$omit_reason[fit$coefs$term_key == "cov:x3"] == "collinear"))
  x <- ef("collinear")
  expect_true(grepl("Bus:o.x3", x$strvalue[x$block == "fit" & x$quantity == "omitted"], fixed = TRUE))
  expect_mn_edge_parity(fit, x, "collinear")
})

test_that(lab("no predictors: the intercepts, and the model test with no slopes"), {
  xs <- ef("no_pred")
  for (cs in c("oim", "robust", "cluster", "pw_cluster")) {
    se <- sub("pw_", "", cs)
    fit <- mnreg_fit(link = link, ed, "mode", character(0), character(0), seType = se, cluster = if (se == "cluster") "cluster_id",
                     weights = if (cs == "pw_cluster") "w")
    x <- xs[xs$se_type == se & xs$weights == if (cs == "pw_cluster") "w" else "", ]
    expect_mn_edge_parity(fit, x, paste("no predictors", cs))
    expect_identical(fit$fit$chi2_df, 0L)
    expect_true("no_slopes" %in% note_codes(fit))
    expect_identical(nrow(fit$pred_tests), 0L)
    expect_identical(nrow(fit$combine_tests), 0L)
  }
})
}

test_that("every R reference of script 30b was compared with the package", {
  for (link in names(rref)) {
    keys <- vapply(rref[[link]]$fits, function(f) paste(link, f$case, f$se_type, f$weights), "")
    expect_true(all(vapply(keys, exists, TRUE, envir = r_used, inherits = FALSE)),
                label = paste(link, "fits compared:", paste(keys[!vapply(keys, exists, TRUE, envir = r_used, inherits = FALSE)], collapse = ", ")))
  }
})
