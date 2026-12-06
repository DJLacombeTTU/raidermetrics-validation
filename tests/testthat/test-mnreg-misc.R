# test-mnreg-misc.R
#
# mnreg_fit() (logit): the observed information equals the expected
# information; reordering the outcome's levels changes only the base and the
# labels; the outcome's codes; the base outcome's rules; the argument checks;
# convergence and the Hessian check (MULTINOMIAL_SPEC.md, Sections 1 and 5).

d <- read_sim_mn()
fit <- mn_main_fit(d, "oim")

test_that("the observed information equals the expected information for the logit", {
  # mnreg_evaluate()'s H is the expected information, sum w [diag(P) - P P'] (x) x x';
  # the observed information is minus the derivative of the analytic score,
  # here by central differences, which agree to about 1e-9
  X <- model.matrix(~ x1 + x2 + f1, d)
  y <- as.integer(d$mode)
  w <- rep(1, nrow(d))
  theta <- unname(fit$coefs$estimate)
  H <- raidermetrics:::mnreg_evaluate(theta, X, y, w, 4, 1)$H
  h <- 1e-5
  Hobs <- sapply(seq_along(theta), function(p) {
    e <- replace(numeric(length(theta)), p, h)
    -(raidermetrics:::mnreg_evaluate(theta + e, X, y, w, 4, 1)$g - raidermetrics:::mnreg_evaluate(theta - e, X, y, w, 4, 1)$g) / (2 * h)
  })
  expect_lt(max(abs(Hobs - H)) / max(abs(H)), 1e-8)
  expect_equal(unname(fit$vcov), unname(solve(H)), tolerance = 1e-10)
})

test_that("the Hessian check: the information at every fit is positive definite", {
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    f <- mn_main_fit(d, cs)
    expect_gt(f$fit$min_eigen, 0)
    expect_identical(f$fit$iterations > 0, TRUE)
  }
})

test_that("reordering the outcome's levels changes only the base and the labels", {
  d2 <- d
  d2$mode <- factor(d$mode, levels = rev(mn_labels))
  f2 <- mnreg_fit(d2, "mode", c("x1", "x2"), "f1")
  expect_identical(f2$fit$base_label, "Walk")
  expect_identical(f2$fit$categories, rev(mn_labels))
  expect_equal(f2$fit$ll, fit$fit$ll, tolerance = 1e-13)
  expect_equal(f2$fitted[, mn_labels], fit$fitted[, mn_labels], tolerance = 1e-10)
  key <- function(t) paste(t$term_key, t$outcome_label)
  a1 <- fit$ame[order(key(fit$ame)), ]
  a2 <- f2$ame[order(key(f2$ame)), ]
  expect_equal(a2$estimate, a1$estimate, tolerance = 1e-10)
  expect_equal(a2$se, a1$se, tolerance = 1e-8)
  expect_equal(f2$pred_tests$chi2, fit$pred_tests$chi2, tolerance = 1e-8)
  # The coefficients are contrasts with a different base
  expect_false(isTRUE(all.equal(f2$coefs$estimate, fit$coefs$estimate)))
})

test_that("a numeric outcome gives the same fit as the factor, whatever its codes", {
  for (tr in list(function(x) x, function(x) x / 2 + 0.25, function(x) 2 * x - 5, function(x) x^2)) {
    d2 <- d
    d2$code <- tr(d$mode_code)
    f2 <- mnreg_fit(d2, "code", c("x1", "x2"), "f1")
    expect_equal(f2$coefs$estimate, fit$coefs$estimate, tolerance = 1e-14)
    expect_equal(f2$coefs$se, fit$coefs$se, tolerance = 1e-14)
    expect_identical(f2$fit$categories, as.character(sort(unique(tr(1:4)))))
  }
})

test_that("the base outcome: a chosen base, a base that is not a category, a base without rows", {
  f3 <- mn_main_fit(d, "oim", base = "Train")
  expect_identical(f3$fit$base, 3L)
  expect_equal(f3$fit$ll, fit$fit$ll, tolerance = 1e-13)
  r <- expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", baseLevel = "Plane"), "base_level_not_found")
  expect_false(r$data$absent)
  d2 <- d[d$mode != "Train", ]
  r <- expect_reject(mnreg_fit(d2, "mode", c("x1", "x2"), "f1", baseLevel = "Train"), "base_level_not_found")
  expect_true(r$data$absent)
})

test_that("the argument checks", {
  expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = "tobit"), "bad_argument")
  expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = "probit", weights = "w"), "weights_se_not_allowed")
  expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", weights = "w"), "weights_se_not_allowed")
  d2 <- d
  d2$txt <- as.character(d$mode)
  expect_reject(mnreg_fit(d2, "txt", c("x1", "x2"), "f1"), "dep_not_categorical")
  expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", seType = "cluster"), "cluster_missing")
})

test_that("convergence: a low iteration limit is rejected; a refit agrees within 1e-12", {
  expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", maxIter = 1), "not_converged")
  X <- model.matrix(~ x1 + x2 + f1, d)
  nr <- raidermetrics:::ml_newton(unname(fit$coefs$estimate),
                                  function(t) raidermetrics:::mnreg_evaluate(t, X, as.integer(d$mode), rep(1, nrow(d)), 4, 1),
                                  function(t) raidermetrics:::mnreg_loglik(t, X, as.integer(d$mode), rep(1, nrow(d)), 4, 1))
  expect_identical(nr$status, "converged")
  expect_lt(max(abs(nr$theta / fit$coefs$estimate - 1)), 1e-12)
})

test_that("relative risk ratios are exp(b), with SE exp(b) se and the same z and p", {
  expect_equal(fit$rrr$estimate, exp(fit$coefs$estimate))
  expect_equal(fit$rrr$se, exp(fit$coefs$estimate) * fit$coefs$se)
  expect_identical(fit$rrr$z, fit$coefs$z)
  expect_identical(fit$rrr$p, fit$coefs$p)
})
