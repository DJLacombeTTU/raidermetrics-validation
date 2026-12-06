# test-edge-pweights.R
#
# Section 8 test 4 (PILOT_SPEC.md): with probability weights, edge cases (h)
# to (p) against validation/reference/stata_pw_edge_behavior.dta (from
# 08_stata_pweight_reference.do), with the Notice counts of the three-step
# estimation sample; every Section 8 rejection code; and invariance to
# rescaling the weights. Rows 1 to 15 of sim_ols_pw are all in cluster 1, as
# the do-file assumes.

d <- read_sim_pw()
pw_edge <- function(case) read_edge(case, file = "stata_pw_edge_behavior.dta")

pw_fit <- function(d, se, ...) {
  ols_fit(d, "y", c("x1", "x2"), "f1", seType = se,
          cluster = if (se == "cluster") "cluster_id", weights = "w", ...)
}

test_that("the data match the do-file's assumptions", {
  expect_identical(nrow(d), 2000L)
  expect_true(all(d$cluster_id[1:15] == 1))
  expect_identical(sum(d$cluster_id == 1), 63L)
})

test_that("(h) zero weights in rows 1 to 10: dropped with an INFO count, as Stata drops them", {
  dh <- d
  dh$w[1:10] <- 0
  fit <- pw_fit(dh, "hc1")
  expect_matches_edge(fit, pw_edge("h_zero_hc1"), "(h)")
  expect_identical(fit$fit$n, 1990L)
  expect_identical(fit$fit$n_zero_weights, 10L)
  expect_identical(get_note(fit, "zero_weights_dropped")$data$n, 10L)
  expect_false("rows_dropped" %in% note_codes(fit))
  expect_false("negative_weights_dropped" %in% note_codes(fit))
})

test_that("(i) every weight in cluster 1 zero: the cluster is not counted, as in Stata", {
  di <- d
  di$w[di$cluster_id == 1] <- 0
  fit <- pw_fit(di, "cluster")
  expect_matches_edge(fit, pw_edge("i_zerocluster_cluster"), "(i)")
  expect_identical(fit$fit$n, 1937L)
  expect_identical(fit$fit$n_clusters, 39L)
  expect_identical(fit$fit$df_r, 38L)
  expect_identical(get_note(fit, "zero_weights_dropped")$data$n, 63L)
})

test_that("(j) missing weights in rows 1 to 10: listwise deletion, counted in rows_dropped", {
  dj <- d
  dj$w[1:10] <- NA
  fit <- pw_fit(dj, "hc1")
  expect_matches_edge(fit, pw_edge("j_missing_hc1"), "(j)")
  expect_identical(fit$fit$n, 1990L)
  expect_identical(fit$fit$n_dropped, 10L)
  expect_identical(get_note(fit, "rows_dropped")$data$n, 10L)
  expect_false("zero_weights_dropped" %in% note_codes(fit))
})

test_that("(k) negative weights in rows 11 to 15: dropped with a WARNING count, as Stata drops them", {
  dk <- d
  dk$w[11:15] <- -dk$w[11:15]
  for (se in c("hc1", "cluster")) {
    fit <- pw_fit(dk, se)
    expect_matches_edge(fit, pw_edge(paste0("k_negative_", se)), paste("(k)", se))
    expect_identical(fit$fit$n, 1995L)
    expect_identical(fit$fit$n_negative_weights, 5L)
    expect_identical(get_note(fit, "negative_weights_dropped")$data$n, 5L)
    expect_false("rows_dropped" %in% note_codes(fit))
  }
})

test_that("(l) constant dependent variable with weights: slopes omitted, R-squared missing, as in Stata", {
  dl <- d
  dl$yc <- 1
  for (se in c("hc1", "cluster")) {
    fit <- ols_fit(dl, "yc", c("x1", "x2"), "f1", seType = se,
                   cluster = if (se == "cluster") "cluster_id", weights = "w")
    edge <- pw_edge(paste0("l_const_", se))
    cf <- fit$coefs
    expect_identical(cf$estimate[cf$key == "intercept"], unname(edge_values(edge, "b")["intercept"]))
    expect_true(is.na(cf$se[cf$key == "intercept"]))
    expect_identical(cf$omit_reason[cf$key != "intercept"], rep("dep_constant", 4))
    expect_true(is.na(fit$fit$r2) && is.na(edge$scalars[["r2"]]))
    expect_true(is.na(fit$fit$r2_adj) && is.na(edge$scalars[["r2_a"]]))
    expect_identical(fit$fit$rmse, edge$scalars[["rmse"]])
    expect_true(is.na(fit$fit$F) && is.na(edge$scalars[["F"]]))
    expect_equal(fit$fit$F_df1, edge$scalars[["df_m"]])
    expect_equal(fit$fit$F_df2, edge$scalars[["df_r"]])
    expect_parity(c(sum_w = fit$fit$sum_w), c(sum_w = edge$scalars[["sum_w"]]), paste("(l)", se, "sum_w"))
    expect_true("dep_constant" %in% note_codes(fit))
  }
})

test_that("(m) intercept only with weights: F = 0 on (0, df_r), p missing, as in Stata", {
  for (se in c("hc1", "cluster")) {
    fit <- ols_fit(d, "y", seType = se, cluster = if (se == "cluster") "cluster_id", weights = "w")
    expect_matches_edge(fit, pw_edge(paste0("m_interceptonly_", se)), paste("(m)", se))
    expect_identical(fit$fit$F, 0)
    expect_identical(fit$fit$F_df1, 0L)
    expect_identical(fit$fit$F_df2, if (se == "cluster") 39L else 1999L)
    expect_identical(fit$fit$r2, 0)
    expect_true(is.na(fit$fit$F_p))
    expect_true("no_slopes" %in% note_codes(fit))
  }
})

test_that("(n) 5 clusters (q = G - 1) gives F missing, 6 clusters gives F, with weights, as in Stata", {
  dn <- d
  dn$g5 <- (dn$cluster_id %% 5) + 1
  dn$g6 <- (dn$cluster_id %% 6) + 1
  fit5 <- ols_fit(dn, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "g5", weights = "w")
  expect_matches_edge(fit5, pw_edge("n_cluster_5groups"), "(n) 5 groups")
  expect_true(is.na(fit5$fit$F))
  expect_identical(fit5$fit$F_df1, 3L)
  expect_true(all(c("f_unavailable_rank", "few_clusters") %in% note_codes(fit5)))
  fit6 <- ols_fit(dn, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "g6", weights = "w")
  expect_matches_edge(fit6, pw_edge("n_cluster_6groups"), "(n) 6 groups")
  expect_false(is.na(fit6$fit$F))
  expect_false("f_unavailable_rank" %in% note_codes(fit6))
})

test_that("(o) all weights 1: Stata's weighted fit, and the unweighted fit and references", {
  do <- d
  do$w <- 1
  for (se in c("hc1", "cluster")) {
    fit <- pw_fit(do, se)
    expect_matches_edge(fit, pw_edge(paste0("o_unit_", se)), paste("(o)", se))
    expect_matches_reference(fit, read_stata_ref(se), paste("(o) unweighted Stata", se))
    unweighted <- baseline_fit(do, se)
    expect_equal(fit_numbers(fit), fit_numbers(unweighted), tolerance = 1e-12)
  }
})

test_that("(p) missing, zero and negative weights in one fit: each counted once, at its step", {
  dp <- d
  dp$w[1:3] <- NA
  dp$w[4:6] <- 0
  dp$w[7:9] <- -dp$w[7:9]
  fit <- pw_fit(dp, "cluster")
  expect_matches_edge(fit, pw_edge("p_mixed_cluster"), "(p)")
  expect_identical(fit$fit$n, 1991L)
  expect_identical(get_note(fit, "rows_dropped")$data$n, 3L)
  expect_identical(get_note(fit, "negative_weights_dropped")$data$n, 3L)
  expect_identical(get_note(fit, "zero_weights_dropped")$data$n, 3L)
  expect_identical(note_codes(fit), c("rows_dropped", "negative_weights_dropped", "zero_weights_dropped"))
})

test_that("a row missing a predictor and with a negative weight counts only as a missing value", {
  dq <- d
  dq$x1[1] <- NA
  dq$w[1] <- -1
  fit <- pw_fit(dq, "hc1")
  expect_identical(get_note(fit, "rows_dropped")$data$n, 1L)
  expect_false("negative_weights_dropped" %in% note_codes(fit))
})

test_that("multiplying the weights by 10 leaves every result unchanged", {
  d10 <- d
  d10$w <- 10 * d10$w
  for (se in c("hc1", "cluster")) {
    fit <- pw_fit(d, se)
    fit10 <- pw_fit(d10, se)
    ref <- fit_as_ref(fit)
    expect_matches_reference(fit10, ref, paste("10 w", se), scalars = setdiff(names(ref$scalars), "sum_w"))
    expect_parity(c(sum_w = fit10$fit$sum_w), c(sum_w = 10 * fit$fit$sum_w), paste("10 w", se, "sum_w"))
  }
})

test_that("the weight variable may also be a predictor, as Stata allows", {
  fit <- ols_fit(d, "y", c("x1", "w"), "f1", seType = "hc1", weights = "w")
  expect_identical(fit$fit$n, 2000L)
  expect_false(any(fit$coefs$omitted[fit$coefs$type == "covariate"]))
})

test_that("Classical and HC3 with weights are rejected, as Stata rejects them", {
  for (se in c("classical", "hc3")) {
    err <- expect_reject(pw_fit(d, se), "weights_se_not_allowed")
    expect_identical(err$data$seType, se)
  }
})

test_that("weight rejections: not numeric, infinite, no positive weight, bad argument, not found", {
  dc <- d
  dc$wc <- as.character(dc$w)
  expect_reject(ols_fit(dc, "y", c("x1", "x2"), "f1", weights = "wc"), "weights_not_numeric")

  di <- d
  di$w[1] <- Inf
  # an infinite weight is treated as missing (1.1.0, INTERACTIONS_SPEC.md,
  # Section 5.1; until then non_finite)
  fi <- pw_fit(di, "hc1")
  expect_identical(get_note(fi, "infinite_as_missing")$data, list(variable = "w", n = 1L))
  expect_identical(fi$fit$n, nrow(di) - 1L)

  dz <- d
  dz$w <- 0
  expect_reject(pw_fit(dz, "hc1"), "no_rows")
  dz$w <- -1
  expect_reject(pw_fit(dz, "cluster"), "no_rows")

  expect_reject(ols_fit(d, "y", "x1", weights = c("w", "w")), "bad_argument")
  expect_reject(ols_fit(d, "y", "x1", weights = ""), "bad_argument")
  expect_reject(ols_fit(d, "y", "x1", weights = 1), "bad_argument")
  expect_reject(ols_fit(d, "y", "x1", weights = "nope"), "variable_not_found")
})
