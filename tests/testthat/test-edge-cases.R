# test-edge-cases.R
#
# Test 4 (PILOT_SPEC.md, Section 4), part 1: edge cases as invariance checks
# against the main fit or reference, and the rejection and note codes.
# Part 2, Stata's own behavior in edge cases, is test-edge-stata.R.

d <- read_sim()
se_types <- c("classical", "hc1", "hc3", "cluster")

test_that("missing values in y and a predictor are dropped: N = 2,000 and identical results", {
  extra <- d[1:2, ]
  extra$y[1] <- NA
  extra$x1[2] <- NA
  for (se in se_types) {
    fit <- baseline_fit(rbind(d, extra), se)
    expect_identical(fit$fit$n, 2000L)
    expect_identical(fit_numbers(fit), fit_numbers(baseline_fit(d, se)))
    expect_identical(get_note(fit, "rows_dropped")$data$n, 2L)
  }
})

test_that("a missing cluster value is dropped only when clustering", {
  extra <- d[1, ]
  extra$cluster_id <- NA
  fit <- baseline_fit(rbind(d, extra), "cluster")
  expect_identical(fit$fit$n, 2000L)
  expect_identical(fit_numbers(fit), fit_numbers(baseline_fit(d, "cluster")))
  expect_identical(get_note(fit, "rows_dropped")$data$n, 1L)

  unclustered <- ols_fit(rbind(d, extra), "y", c("x1", "x2"), "f1", seType = "classical", cluster = "cluster_id")
  expect_identical(unclustered$fit$n, 2001L)
})

test_that("names with spaces and accents, and labels with apostrophes, give identical numbers", {
  old <- c("y", "x1", "x2", "f1", "cluster_id")
  new <- c("log wage", "\u00c5lder \u00fc", "x 2", "R\u00e9gion", "\u00e9tat id")
  d2 <- d
  names(d2)[match(old, names(d2))] <- new
  new_levels <- c("Low income l'\u00e9t\u00e9", "Middle d'\u00e7a va", "High \u00e0 l'\u0153il")
  levels(d2[["R\u00e9gion"]]) <- new_levels
  for (se in se_types) {
    fit2 <- ols_fit(d2, "log wage", c("\u00c5lder \u00fc", "x 2"), "R\u00e9gion", seType = se,
                    cluster = if (se == "cluster") "\u00e9tat id")
    expect_identical(fit_numbers(fit2), fit_numbers(baseline_fit(d, se)))
  }
  expect_identical(fit2$coefs$label, c("Intercept", "\u00c5lder \u00fc", "x 2",
                                       paste0("R\u00e9gion: ", new_levels[2:3])))
  expect_false(anyDuplicated(fit2$coefs$key) > 0)
  expect_identical(fit2$fit$reference_levels, c("R\u00e9gion" = new_levels[1]))
})

test_that("x3 = x1 + x2 listed last is omitted, and everything else matches the Stata reference", {
  d3 <- d
  d3$x3 <- d3$x1 + d3$x2
  for (se in se_types) {
    fit3 <- ols_fit(d3, "y", c("x1", "x2", "x3"), "f1", seType = se,
                    cluster = if (se == "cluster") "cluster_id")
    row <- fit3$coefs[fit3$coefs$key == "cov:x3", ]
    expect_true(row$omitted)
    expect_identical(row$omit_reason, "collinear")
    expect_identical(get_note(fit3, "collinear_omitted")$data$keys, "cov:x3")
    expect_matches_reference(fit3, read_stata_ref(se), paste("collinear", se))
  }
})

test_that("a single-level factor gives a note and leaves the numbers unchanged", {
  d4 <- d
  d4$g1 <- "only"
  for (se in se_types) {
    fit4 <- ols_fit(d4, "y", c("x1", "x2"), c("f1", "g1"), seType = se,
                    cluster = if (se == "cluster") "cluster_id")
    expect_identical(get_note(fit4, "factor_single_level")$data$factor, "g1")
    expect_identical(fit_numbers(fit4), fit_numbers(baseline_fit(d, se)))
  }
})

test_that("an ordered factor gives the same estimates as the unordered factor", {
  d5 <- d
  d5$f1 <- factor(d5$f1, levels = levels(d$f1), ordered = TRUE)
  for (se in se_types) {
    expect_identical(fit_numbers(baseline_fit(d5, se)), fit_numbers(baseline_fit(d, se)))
  }
})

test_that("a non-numeric dependent variable is rejected", {
  expect_reject(ols_fit(d, "f1", c("x1", "x2")), "dep_not_numeric")
  d6 <- d
  d6$ych <- as.character(d6$y)
  expect_reject(ols_fit(d6, "ych", c("x1", "x2"), "f1"), "dep_not_numeric")
})

test_that("an empty data frame is rejected", {
  expect_reject(ols_fit(d[0, ], "y", c("x1", "x2"), "f1"), "no_rows")
})

test_that("clustering with one cluster is rejected", {
  d7 <- d
  d7$one <- 1
  expect_reject(ols_fit(d7, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "one"), "too_few_clusters")
})

test_that("clustering with no cluster variable is rejected", {
  expect_reject(ols_fit(d, "y", c("x1", "x2"), "f1", seType = "cluster"), "cluster_missing")
})
