# test-countreg-misc.R
#
# countreg_fit(): the frequency table's cap rule (COUNT_SPEC.md, Section 5,
# test 5; CD5) and convergence (test 7).

d <- read_sim_count()

test_that("the cap K: the smallest k with at most 5% of the rows at or above it, at most max(y) and 20", {
  cap <- raidermetrics:::countreg_freq_cap
  # shares of y >= k: 50% (k = 1), 20% (2), 5% (3): K = 3
  y <- c(rep(0, 50), rep(1, 30), rep(2, 15), rep(3, 4), 9)
  expect_identical(cap(y, rep(1, length(y))), 3L)
  # weighted shares: the rows at 2 or more weighted up to over 5% at k = 3
  w <- ifelse(y >= 3, 3, 1)
  expect_identical(cap(y, w), 4L)
  # a 0/1 outcome: K = 1, the rows "0" and "1 or more"
  expect_identical(cap(c(0, 0, 1, 1, 1), rep(1, 5)), 1L)
  # never above max(y): 90% of the rows at 5
  y <- c(rep(0, 10), rep(5, 90))
  expect_identical(cap(y, rep(1, 100)), 5L)
  # never above 20: one row at each of 0, ..., 99
  expect_identical(cap(0:99, rep(1, 100)), 20L)
})

test_that("the frequency table: rows 0 to K - 1 and K or more, the shares summing to 1", {
  for (model in c("poisson", "nb2")) {
    fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model)
    tb <- fit$freq$table
    K <- fit$freq$K
    expect_identical(tb$count, c(as.character(0:(K - 1)), paste0(K, "+")))
    expect_identical(tb$or_more, c(rep(FALSE, K), TRUE))
    expect_equal(sum(tb$observed), 1, tolerance = 1e-12)
    expect_equal(sum(tb$predicted), 1, tolerance = 1e-12)
    expect_identical(sum(tb$n), nrow(d))
    expect_identical(tb$n[1], sum(d$late_payments == 0))
  }
  fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = "poisson",
                      seType = "cluster", cluster = "cluster_id", weights = "w")
  expect_equal(fit$freq$table$observed[1], sum(d$w[d$late_payments == 0]) / sum(d$w), tolerance = 1e-12)
})

test_that("convergence: the score is zero at the estimate, and maxIter = 0 gives not_converged", {
  for (model in c("poisson", "nb2")) {
    fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model)
    X <- cbind(1, d$x1, d$x2, as.numeric(d$f1 == fr_f1_levels[2]), as.numeric(d$f1 == fr_f1_levels[3]))
    theta <- c(fit$coefs$estimate[!fit$coefs$omitted], if (model == "nb2") fit$dispersion$estimate[1])
    ev <- raidermetrics:::countreg_eval(theta, X, d$late_payments, log(d$months_observed), rep(1, nrow(d)), model)
    step <- solve(ev$H, ev$g)
    # one more Newton step moves no parameter by more than 1e-8 of its SE
    # (ml_newton()'s rule) or 1e-10 of its size
    expect_lt(max(abs(step) / sqrt(diag(solve(ev$H)))), 1e-8)
    expect_lt(max(abs(step) / pmax(abs(theta), 1)), 1e-10)
    expect_lt(fit$fit$criterion, 1e-20)
    r <- expect_reject(countreg_fit(d, "late_payments", "x1", exposure = "months_observed", model = model, maxIter = 0),
                       "not_converged")
    expect_identical(r$data$status, "max_iter")
  }
})

test_that("the outcome summary", {
  fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2")
  os <- fit$outcome_summary
  y <- d$late_payments
  expect_identical(os$n, nrow(d))
  expect_identical(os$zeros, sum(y == 0))
  expect_equal(c(os$mean, os$variance, os$max), c(mean(y), var(y), max(y)), tolerance = 1e-12)
  expect_equal(os$var_mean, var(y) / mean(y), tolerance = 1e-12)
  expect_equal(os$rate, sum(y) / sum(d$months_observed), tolerance = 1e-12)
})
