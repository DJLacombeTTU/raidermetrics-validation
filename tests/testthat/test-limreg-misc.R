# test-limreg-misc.R
#
# Convergence (TOBIT_SPEC.md, Section 5, test 8): the estimate does not move
# under further Newton steps (within 1e-8 standard errors and 1e-10
# relative); a low iteration limit gives not_converged. The truncated fits reach the same
# maximum from several starting points (Section 1, "Concavity and
# uniqueness": the module's practice). The argument checks and the result's
# shape.

dt <- read_sim_tobit()
dr <- read_sim_truncated()

newton_polish <- function(fit, d, dep, model, lim, steps = 3) {
  s <- raidermetrics:::prep_sample(d, dep, c("x1", "x2"), "f1", NULL, FALSE)
  p <- raidermetrics:::prep_design(s, d)
  rows <- raidermetrics:::limreg_rows(p$y, model, lim, rep(1, p$n))
  th <- c(fit$coefs$estimate[!fit$coefs$omitted], fit$scale$estimate[1])
  for (i in seq_len(steps)) {
    ev <- raidermetrics:::limreg_eval(th, p$X, rows)
    th <- th + solve(ev$H, ev$g)
  }
  list(theta = th, g = raidermetrics:::limreg_eval(th, p$X, rows)$g, rows = rows, X = p$X)
}

test_that("further Newton steps do not move the estimate, and a low iteration limit gives not_converged", {
  for (cs in list(list(dt, "contrib_pct", "tobit", c(lower = 0, upper = 15)), list(dr, "assets_k", "truncated", c(lower = 250, upper = Inf)))) {
    lim <- cs[[4]]
    fit <- limreg_fit(cs[[1]], cs[[2]], c("x1", "x2"), "f1", cs[[3]], lower = lim[[1]],
                      upper = if (is.finite(lim[[2]])) lim[[2]])
    th0 <- c(fit$coefs$estimate[!fit$coefs$omitted], fit$scale$estimate[1])
    pol <- newton_polish(fit, cs[[1]], cs[[2]], cs[[3]], lim)
    # the convergence rule bounds the last step by 1e-8 standard errors, so
    # the bound is test-countreg-zi-misc.R's 1e-10 relative
    se <- sqrt(diag(fit$vcov))
    expect_lte(max(abs(pol$theta - th0) / se), 1e-8)
    expect_lte(max(abs(pol$theta - th0) / pmax(1, abs(th0))), 1e-10)
    expect_lte(max(abs(pol$g) * se), 1e-8)
    err <- expect_reject(limreg_fit(cs[[1]], cs[[2]], c("x1", "x2"), "f1", cs[[3]], lower = lim[[1]],
                                    upper = if (is.finite(lim[[2]])) lim[[2]], maxIter = 1), "not_converged")
    expect_identical(err$data$status, "max_iter")
    expect_reject(limreg_fit(cs[[1]], cs[[2]], c("x1", "x2"), "f1", cs[[3]], lower = lim[[1]], maxIter = 0), "not_converged")
  }
})

test_that("the truncated fits reach the same maximum from several starting points", {
  cases <- list(list(dr, 250, Inf), list(dr[dr$assets_k < 700, ], 250, 700))
  for (cs in cases) {
    d <- cs[[1]]
    lim <- c(lower = cs[[2]], upper = cs[[3]])
    s <- raidermetrics:::prep_sample(d, "assets_k", c("x1", "x2"), "f1", NULL, FALSE)
    p <- raidermetrics:::prep_design(s, d)
    rows <- raidermetrics:::limreg_rows(p$y, "truncated", lim, rep(1, p$n))
    keys <- c(colnames(p$X), "lnsigma")
    st0 <- raidermetrics:::limreg_start(p$X, rows, keys)
    starts <- list(st0, st0 * 0.5, st0 + c(-100, 30, -30, 20, 40, 0.5), replace(st0, 6, log(20)), replace(st0, 1, 0))
    fits <- lapply(starts, function(s0) raidermetrics:::limreg_newton(setNames(s0, keys), p$X, rows))
    for (f in fits) {
      expect_identical(f$status, "converged")
      expect_lte(max(abs(f$theta - fits[[1]]$theta) / pmax(1, abs(fits[[1]]$theta))), 1e-10)
    }
  }
})

test_that("argument checks and the result's shape", {
  expect_reject(limreg_fit(dt, "contrib_pct", model = "interval", lower = 0), "bad_argument")
  expect_reject(limreg_fit(dt, "contrib_pct", lower = 0, seType = "hc1"), "bad_argument")
  expect_reject(limreg_fit(dt, "contrib_pct", lower = 0, ciWidth = 100), "bad_argument")
  expect_reject(limreg_fit(dt, "contrib_pct", lower = 0, maxIter = 1.5), "bad_argument")
  f <- limreg_fit(dt, "contrib_pct", c("x1", "x2"), "f1", lower = 0, upper = 15, ciWidth = 90)
  expect_s3_class(f, "raidermetrics_limreg")
  expect_identical(f$fit$model, "tobit")
  expect_identical(f$fit$se_type, "oim")
  expect_equal(f$fit$z_crit, stats::qnorm(0.95))
  expect_equal(f$coefs$upper - f$coefs$estimate, stats::qnorm(0.95) * f$coefs$se)
  expect_identical(f$scale$key, c("lnsigma", "sigma"))
  expect_equal(f$scale$estimate[2], exp(f$scale$estimate[1]))
  expect_equal(f$scale$lower[2], exp(f$scale$lower[1]))
  expect_identical(rownames(f$vcov), c(f$coefs$key, "lnsigma"))
  expect_identical(names(f$margins), c("xb", "ystar", "e", "pr"))
  for (s in names(f$margins)) {
    expect_identical(f$margins[[s]]$ame$key, f$coefs$key[-1])
    expect_identical(f$margins[[s]]$mem$key, f$coefs$key[-1])
  }
  expect_equal(f$fit$mean_pr, f$margins$pr$average$estimate)
  expect_equal(f$fitted, drop(cbind(1, dt$x1, dt$x2, dt$f1 == fr_f1_levels[2], dt$f1 == fr_f1_levels[3]) %*% f$coefs$estimate))
  expect_identical(f$summary$group, c("left", "uncensored", "right"))
  expect_true(all(is.na(f$summary$w_percent)))
  ft <- limreg_fit(dr, "assets_k", c("x1", "x2"), "f1", "truncated", lower = 250, seType = "robust", weights = "w")
  expect_identical(names(ft$margins), c("xb", "e", "pr"))
  expect_identical(names(ft$summary), c("n", "mean", "sd", "min", "max", "w_mean", "w_sd"))
  expect_equal(ft$summary$w_mean, sum(dr$w * dr$assets_k) / sum(dr$w))
  expect_true(is.na(ft$fit$aic) && is.na(ft$fit$bic))
  expect_identical(ft$fit$chi2_type, "Wald")
})

test_that("only the statistics asked for are computed, with the same values", {
  full <- limreg_fit(dt, "contrib_pct", c("x1", "x2"), "f1", lower = 0, upper = 15)
  some <- limreg_fit(dt, "contrib_pct", c("x1", "x2"), "f1", lower = 0, upper = 15, marginStats = c("pr", "ystar"))
  expect_identical(names(some$margins), c("ystar", "pr"))
  expect_identical(some$margins$pr, full$margins$pr)
  expect_identical(some$margins$ystar, full$margins$ystar)
  none <- limreg_fit(dt, "contrib_pct", c("x1", "x2"), "f1", lower = 0, upper = 15, marginStats = character(0))
  expect_identical(length(none$margins), 0L)
  expect_identical(none$fit$mean_pr, full$fit$mean_pr)
  expect_identical(none$coefs, full$coefs)
  expect_reject(limreg_fit(dr, "assets_k", model = "truncated", lower = 250, marginStats = "ystar"), "bad_argument")
  expect_reject(limreg_fit(dt, "contrib_pct", lower = 0, marginStats = "mean"), "bad_argument")
  # truncated regression: the share within the limits without the pr statistic
  tr <- limreg_fit(dr, "assets_k", c("x1", "x2"), "f1", "truncated", lower = 250, marginStats = "e")
  expect_identical(names(tr$margins), "e")
  expect_equal(tr$fit$mean_pr, limreg_fit(dr, "assets_k", c("x1", "x2"), "f1", "truncated", lower = 250)$margins$pr$average$estimate,
               tolerance = 1e-15)
})
