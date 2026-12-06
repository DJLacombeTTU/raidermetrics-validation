# test-panelreg-misc.R
#
# panelreg_fit()'s pieces and options (PANEL_SPEC.md, Section 5): P-5 (the
# period rule, Swamy and Arora's components against a direct computation
# written here, theta per unit, the generalized inverse of the Hausman
# test), P-7 (the weights: normalization, weights of 1, the rejections and
# the Hausman note), and the option rules of Section 3 (stale options, the
# time variable's types, between's standard errors, the order of the checks).

d <- pnl_data("u")
db <- pnl_data("b")
reject_of <- function(expr) tryCatch({ expr; NULL }, raidermetrics_reject = function(e) e)
codes_of <- function(f) vapply(f$notes, `[[`, "", "code")
fit <- function(data = d, est = "fe", covs = c("income_k", "debt_ratio"), factors = "employment", ...) {
  panelreg_fit(data, "savings_pct", "household", "year", covs, factors, est, ...)
}

test_that("P-5: the period is the greatest common divisor of the within-unit steps", {
  expect_equal(raidermetrics:::panelreg_period(c(1, 1, 1, 2, 2), c(2019, 2021, 2025, 2020, 2026)), 2)
  expect_equal(raidermetrics:::panelreg_period(c(1, 1, 2, 2), c(2019, 2022, 2010, 2016)), 3)
  expect_equal(raidermetrics:::panelreg_period(c(1, 1, 2), c(2019, 2020, 2023)), 1)
  expect_true(is.na(raidermetrics:::panelreg_period(c(1, 2, 3), c(2019, 2020, 2021))))
  # the Panel Summary's gaps under a period of 2: a step of 4 is a gap
  s <- raidermetrics:::panelreg_summary(c(1, 1, 1, 2, 2), c(2019, 2021, 2025, 2020, 2022), 2)
  expect_equal(c(s$gaps, s$gap_rows, s$singletons), c(1, 1, 0))
  # a time variable in steps of 2: the same fit as in steps of 1
  d2 <- db; d2$year <- 2019 + 2 * (d2$year - 2019)
  f1 <- fit(db, "fd"); f2 <- fit(d2, "fd")
  expect_equal(f2$panel$period, 2)
  expect_equal(pnl_est(f2, "b"), pnl_est(f1, "b"), tolerance = 1e-12)
})

test_that("P-5: Swamy and Arora's components match a direct computation, balanced and unbalanced", {
  for (dd in list(db, d)) {
    f <- fit(dd, "re", c("income_k", "debt_ratio", "educ_yrs"), c("employment", "region"), seType = "model")
    o <- order(dd$household, dd$year); dd <- dd[o, ]
    u <- match(dd$household, unique(dd$household)); Ti <- tabulate(u)
    X <- cbind(1, dd$income_k, dd$debt_ratio, dd$educ_yrs, dd$employment == "Part-time", dd$employment == "Full-time",
               dd$region == "Midwest", dd$region == "South", dd$region == "West") * 1
    y <- dd$savings_pct
    within <- function(v) v - ave(v, u)
    Xw <- apply(X[, c(2, 3, 5, 6)], 2, within)
    ew <- residuals(lm.fit(Xw, within(y)))
    se2 <- sum(ew^2) / (length(y) - length(Ti) - 4)
    Xm <- apply(X, 2, function(v) tapply(v, u, mean)); ym <- tapply(y, u, mean)
    eb <- residuals(lm.fit(Xm, ym))
    K <- ncol(X); n <- length(Ti); N <- length(y)
    su2 <- if (length(unique(Ti)) == 1) sum(eb^2) / (n - K) - se2 / Ti[1] else {
      tr <- sum(diag(solve(t(Xm) %*% diag(Ti) %*% Xm, t(Xm) %*% diag(Ti^2) %*% Xm)))
      (sum(Ti * eb^2) - (n - K) * se2) / (N - tr)
    }
    expect_equal(f$varcomp$sigma_e, sqrt(se2), tolerance = 1e-12)
    expect_equal(f$varcomp$sigma_u, sqrt(su2), tolerance = 1e-12)
    th <- 1 - sqrt(se2) / sqrt(Ti * su2 + se2)
    expect_equal(c(f$varcomp$theta_min, f$varcomp$theta_max), range(th), tolerance = 1e-12)
    expect_equal(f$varcomp$theta_median, unname(quantile(th, 0.5, type = 2)), tolerance = 1e-12)
  }
})

test_that("P-5: the Hausman test's generalized inverse takes the rank of a singular difference", {
  b1 <- c(a = 1, b = 2, intercept = 0); b2 <- c(a = 0.5, b = 1.5, intercept = 0)
  V2 <- matrix(c(1, 0.5, 0, 0.5, 1, 0, 0, 0, 1), 3, dimnames = list(names(b1), names(b1)))
  V1 <- V2 + matrix(c(1, 1, 0, 1, 1, 0, 0, 0, 0), 3, dimnames = list(names(b1), names(b1)))
  h <- raidermetrics:::panelreg_hausman(list(b = b1, V_model = V1, sigma_e = 1), list(b = b2, V_model = V2, rmse = 1))
  expect_equal(h$df, 1)
  # (b - B)' D^+ (b - B), D = [1 1; 1 1], D^+ = D / 4: d = (0.5, 0.5) gives 0.25
  expect_equal(h$stat, 0.25, tolerance = 1e-12)
  expect_identical(h$status, "ok")
  h <- raidermetrics:::panelreg_hausman(list(b = b1, V_model = V2, sigma_e = 1), list(b = b2, V_model = V1, rmse = 1))
  expect_identical(h$status, "not_positive_definite")
  expect_true(is.na(h$p))
})

test_that("P-7: the weights' scale does not matter; weights of 1 give the unweighted fit", {
  for (est in c("pooled", "fe", "fd")) {
    w1 <- fit(d, est, weights = "hh_weight")
    d10 <- d; d10$hh_weight <- d10$hh_weight * 10
    w10 <- fit(d10, est, weights = "hh_weight")
    expect_equal(pnl_est(w10, "b"), pnl_est(w1, "b"), tolerance = 1e-12)
    expect_equal(pnl_est(w10, "se"), pnl_est(w1, "se"), tolerance = 1e-12)
    d1 <- d; d1$hh_weight <- 1
    expect_equal(pnl_est(fit(d1, est, weights = "hh_weight"), "b"), pnl_est(fit(d, est), "b"), tolerance = 1e-12)
    expect_equal(pnl_est(fit(d1, est, weights = "hh_weight"), "se"), pnl_est(fit(d, est), "se"), tolerance = 1e-12)
    expect_true(w1$fit$weighted)
  }
})

test_that("P-7: the weights' rejections, in the order of the checks", {
  for (est in c("re", "be")) {
    e <- reject_of(fit(d, est, c("income_k", "debt_ratio", "educ_yrs"), weights = "hh_weight"))
    expect_identical(e$code, "weights_estimator_not_allowed")
    expect_identical(e$data$estimator, est)
  }
  e <- reject_of(fit(d, "re", mundlak = TRUE, weights = "hh_weight"))
  expect_identical(e$code, "weights_estimator_not_allowed")
  e <- reject_of(fit(d, "fe", seType = "model", weights = "hh_weight"))
  expect_identical(e$code, "weights_se_not_allowed")
  f <- fit(d, "fe", hausman = TRUE, weights = "hh_weight")
  expect_true("weights_hausman_not_available" %in% codes_of(f))
  expect_null(f$tests$hausman)
  expect_null(f$tests$F_f)
})

test_that("the option rules: stale options ignored, between's SEs, the robust Hausman row", {
  f <- fit(d, "fe", mundlak = TRUE)
  expect_equal(nrow(f$means), 0)
  f <- fit(d, "pooled", hausman = TRUE)
  expect_null(f$tests$hausman)
  f <- fit(d, "be", c("income_k", "debt_ratio", "educ_yrs"), timeEffects = TRUE)
  expect_true("be_model_based" %in% codes_of(f))
  expect_identical(f$fit$se_type, "model")
  expect_equal(nrow(f$time_effects), 0)
  # under model-based SEs the classic Hausman test and the Mundlak test are separate
  g <- fit(d, "re", c("income_k", "debt_ratio", "educ_yrs"), mundlak = TRUE, hausman = TRUE, seType = "model")
  expect_identical(g$tests$hausman$form, "classic")
  expect_false(isTRUE(all.equal(g$tests$hausman$stat, g$tests$mundlak$stat)))
  # under cluster-robust SEs they are the same statistic (P2-D1)
  g <- fit(d, "re", c("income_k", "debt_ratio", "educ_yrs"), mundlak = TRUE, hausman = TRUE)
  expect_identical(g$tests$hausman$form, "robust")
  expect_equal(g$tests$hausman$stat, g$tests$mundlak$stat, tolerance = 1e-10)
  # with Mundlak the model test excludes the means
  expect_equal(g$fit$test_df1, sum(!g$coefs$omitted) - 1)
})

test_that("the time variable: numbers, numeric text, or a rejection", {
  ref <- fit(d, "fe")
  dt <- d; dt$year <- factor(dt$year)
  expect_equal(pnl_est(fit(dt, "fe"), "b"), pnl_est(ref, "b"))
  dc <- d; dc$year <- as.character(dc$year)
  expect_equal(pnl_est(fit(dc, "fe"), "b"), pnl_est(ref, "b"))
  dx <- d; dx$year <- paste0("Y", dx$year)
  e <- reject_of(fit(dx, "fe"))
  expect_identical(e$code, "time_not_numeric")
  e <- reject_of(panelreg_fit(d, "savings_pct", "year", "year", "income_k", character(0), "fe"))
  expect_identical(e$code, "variable_repeated")
})

test_that("the rows dropped count missing units and times; the Notices of fixed effects and first differences", {
  dm <- d; dm$year[3] <- NA; dm$household[5] <- NA
  f <- fit(dm, "fe")
  expect_equal(Filter(function(n) n$code == "rows_dropped", f$notes)[[1]]$data$n, 2)
  f <- fit(d, "fe")
  expect_equal(Filter(function(n) n$code == "singleton_units", f$notes)[[1]]$data$n, f$panel$singletons)
  f <- fit(d, "fd")
  nd <- Filter(function(n) n$code == "fd_rows_without_previous", f$notes)[[1]]$data
  expect_equal(c(nd$n, nd$singletons), c(f$panel$gap_rows, f$panel$singletons))
  expect_gt(nd$n, 0)
  # few units: the WARNING under cluster-robust SEs, not under model-based ones
  ds <- d[d$household %in% unique(d$household)[1:20], ]
  expect_true("few_clusters" %in% codes_of(fit(ds, "fe")))
  expect_false("few_clusters" %in% codes_of(fit(ds, "fe", seType = "model")))
})

test_that("no N-by-N matrix: a large panel fits quickly", {
  set.seed(53761030)
  n <- 3000; TT <- 5
  dl <- data.frame(household = rep(seq_len(n), each = TT), year = rep(2001:2005, n))
  a <- rnorm(n)
  dl$income_k <- a[dl$household] + rnorm(n * TT); dl$debt_ratio <- rnorm(n * TT)
  dl$savings_pct <- 1 + 0.5 * dl$income_k + a[dl$household] + rnorm(n * TT)
  tm <- system.time(for (est in c("fe", "re", "fd", "pooled", "be")) fit(dl, est, factors = character(0)))
  expect_lt(tm[["elapsed"]], 30)
})
