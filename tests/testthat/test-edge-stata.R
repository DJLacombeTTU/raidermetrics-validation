# test-edge-stata.R
#
# Test 4 (PILOT_SPEC.md, Section 4), part 2: in each edge case explored by
# validation/05_stata_edge_behavior.do, the estimator does what Stata does.
# Compared with that do-file's reference, validation/reference/stata_edge_behavior.dta,
# under the Section 3 rules (missing values must be missing in both).

d <- read_sim()

test_that("(a) HC3 with a single-observation level: every SE missing, as in Stata", {
  labels4 <- c(levels(d$f1), "Singleton")
  da <- d
  da$f1 <- factor(as.character(da$f1), levels = labels4)
  da$f1[1] <- "Singleton"

  fit <- baseline_fit(da, "hc3")
  expect_matches_edge(fit, read_edge("a_hc3_singleton", labels4), "(a) hc3")
  expect_true(all(is.na(fit$coefs$se)))
  expect_true(is.na(fit$fit$F))
  expect_identical(fit$fit$F_df1, 0L)
  expect_true("hc3_leverage_one" %in% note_codes(fit))

  # HC1 on the same data: SEs reported, F missing because V is rank deficient
  fit1 <- baseline_fit(da, "hc1")
  expect_matches_edge(fit1, read_edge("a_hc1_singleton", labels4), "(a) hc1")
  expect_true(is.na(fit1$fit$F))
  expect_identical(fit1$fit$F_df1, 4L)
  expect_true("f_unavailable_rank" %in% note_codes(fit1))
})

test_that("(b) constant dependent variable: slopes omitted, SEs and R-squared missing, as in Stata", {
  db <- d
  db$yc <- 1
  for (se in c("classical", "hc1", "hc3", "cluster")) {
    fit <- ols_fit(db, "yc", c("x1", "x2"), "f1", seType = se, cluster = if (se == "cluster") "cluster_id")
    edge <- read_edge(paste0("b_const_", se))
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
    expect_true("dep_constant" %in% note_codes(fit))
  }
})

test_that("(c) intercept only, clustered: F = 0 on (0, G - 1), p missing, as in Stata", {
  fit <- ols_fit(d, "y", seType = "cluster", cluster = "cluster_id")
  expect_matches_edge(fit, read_edge("c_interceptonly_cluster"), "(c)")
  expect_identical(fit$fit$F, 0)
  expect_identical(fit$fit$F_df1, 0L)
  expect_identical(fit$fit$F_df2, 39L)
  expect_true(is.na(fit$fit$F_p))
})

test_that("(d) 3 clusters and 4 slopes: F missing on (rank(V) - 1, G - 1), as in Stata", {
  d3 <- d
  d3$g3 <- (d3$cluster_id %% 3) + 1
  fit <- ols_fit(d3, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "g3")
  expect_matches_edge(fit, read_edge("d_cluster_3groups"), "(d)")
  expect_true(is.na(fit$fit$F))
  expect_identical(fit$fit$F_df1, 1L)
  expect_true(all(c("f_unavailable_rank", "few_clusters") %in% note_codes(fit)))
})

test_that("(g) boundary: 5 clusters (q = G - 1) gives F missing, 6 clusters gives F, as in Stata", {
  dg <- d
  dg$g5 <- (dg$cluster_id %% 5) + 1
  dg$g6 <- (dg$cluster_id %% 6) + 1
  fit5 <- ols_fit(dg, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "g5")
  expect_matches_edge(fit5, read_edge("g_cluster_5groups"), "(g) 5 groups")
  expect_true(is.na(fit5$fit$F))
  expect_identical(fit5$fit$F_df1, 3L)
  fit6 <- ols_fit(dg, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "g6")
  expect_matches_edge(fit6, read_edge("g_cluster_6groups"), "(g) 6 groups")
  expect_false(is.na(fit6$fit$F))
  expect_false("f_unavailable_rank" %in% note_codes(fit6))
})

test_that("(e) x3 = x1 + x2 placed last: Stata and the estimator both omit x3", {
  de <- d
  de$x3 <- de$x1 + de$x2
  fit <- ols_fit(de, "y", c("x1", "x2", "x3"), "f1", seType = "classical")
  edge <- read_edge("e_collinear_last")
  expect_identical(edge$terms$key[edge$terms$omitted], "cov:x3")
  expect_matches_edge(fit, edge, "(e)")
})

test_that("(f) all Low income rows removed: Middle income becomes the base, as in Stata", {
  df <- d[d$f1 != "Low income", ]
  fit <- baseline_fit(df, "classical")
  edge <- read_edge("f_no_low_income")
  middle <- raidermetrics:::term_key_fac("f1", "Middle income")
  expect_identical(edge$terms$key[edge$terms$base], middle)
  expect_identical(fit$fit$reference_levels, c(f1 = "Middle income"))
  expect_identical(fit$coefs$omit_reason[fit$coefs$key == middle], "reference")
  expect_identical(get_note(fit, "reference_changed")$data$level, "Middle income")
  expect_identical(get_note(fit, "levels_absent")$data$levels, "Low income")
  expect_matches_edge(fit, edge, "(f)")
})
