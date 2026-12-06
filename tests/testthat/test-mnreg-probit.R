# test-mnreg-probit.R
#
# mnreg_fit()'s probit (MULTINOMIAL_SPEC.md, Section 1, The probit; MD3;
# Section 5, tests 6 and 7): the adaptive Gauss-Hermite rule against
# integrate() at rel.tol = 1e-12 on the bundled data (every row and outcome)
# and on a stress set of small probabilities; the probabilities summing to 1;
# the derivative integrals; the continued fraction of the Mills ratio; the
# analytic score and observed information against Richardson differences on
# the bundled data and two edge cases (x_pb, nc1), with the nodes held fixed
# and with the nodes placed afresh at each theta; convergence; the link
# switch; and reordering the outcome's levels.

ns <- asNamespace("raidermetrics")
d <- read_sim_mn()
fit <- mn_main_fit(d, "oim", link = "probit")
X <- model.matrix(~ x1 + x2 + f1, d)
y <- as.integer(d$mode)
B <- ns$mnreg_B(fit$coefs$estimate, 5, 4, 1)
E <- X %*% B

# ln P and the derivative integrals by integrate() (CONVENTIONS 7's reference
# rule, as script 32's); a derivative integrand can change sign, so its
# integral has an absolute floor of at most 1e-13 P
int_ref <- function(f, scale) {
  for (at in c(0, 1e-16, 1e-15, 1e-14, 1e-13) * scale) {
    r <- tryCatch(stats::integrate(f, -Inf, Inf, rel.tol = 1e-12, abs.tol = at, subdivisions = 5000L)$value,
                  error = function(e) NULL)
    if (!is.null(r)) return(r)
  }
  NA_real_
}
ref_row <- function(D, derivs = TRUE) {
  m <- length(D)
  lpz <- function(z, ex) {
    r <- stats::dnorm(z, log = TRUE)
    for (l in setdiff(seq_len(m), ex)) r <- r + stats::pnorm(z + D[l], log.p = TRUE)
    r
  }
  P <- stats::integrate(function(z) exp(lpz(z, integer(0))), -Inf, Inf, rel.tol = 1e-12, abs.tol = 0, subdivisions = 5000L)$value
  if (!derivs) return(list(P = P))
  dn <- function(z, a) stats::dnorm(z + D[a], log = TRUE)
  g <- vapply(seq_len(m), function(a) int_ref(function(z) exp(lpz(z, a) + dn(z, a)), P), 0)
  H <- matrix(0, m, m)
  for (a in seq_len(m)) {
    H[a, a] <- int_ref(function(z) -(z + D[a]) * exp(lpz(z, a) + dn(z, a)), P)
    if (a < m) for (b in (a + 1):m) {
      H[a, b] <- H[b, a] <- int_ref(function(z) exp(lpz(z, c(a, b)) + dn(z, a) + dn(z, b)), P)
    }
  }
  list(P = P, g = g, H = H)
}

test_that("the quadrature: ln P within 1e-12 of integrate() for every row and outcome of the bundled data", {
  for (j in 1:4) {
    D <- ns$mnreg_probit_D(E, rep(j, nrow(E)))
    q <- ns$mnreg_probit_quad(D)
    lr <- log(apply(D, 1, function(r) ref_row(r, derivs = FALSE)$P))
    expect_lt(max(abs(q$log_p - lr)), 1e-12)
  }
  lp <- ns$mnreg_probit_log_probs(X, B)
  expect_lt(max(abs(rowSums(exp(lp)) - 1)), 1e-14)
})

test_that("the quadrature: the derivative integrals within 1e-10 of integrate() relative to P", {
  set.seed(20261027)
  rows <- sample(nrow(E), 100)
  for (j in 1:4) {
    D <- ns$mnreg_probit_D(E, rep(j, nrow(E)))[rows, ]
    q <- ns$mnreg_probit_quad(D, deriv = 2)
    for (i in seq_len(nrow(D))) {
      r <- ref_row(D[i, ])
      expect_lt(max(abs(q$gam[i, ] - r$g / r$P)), 1e-10)
      expect_lt(max(abs(q$hP[i, , ] - r$H / r$P)), 1e-10)
    }
  }
})

test_that("the quadrature: small probabilities, down to 1e-50 and below", {
  set.seed(1)
  stress <- rbind(matrix(rnorm(60, -6, 2), 20), matrix(rnorm(60, -12, 3), 20),
                  matrix(c(rnorm(20, -15, 2), rnorm(20, 5, 2), rnorm(20, 0, 3)), 20), matrix(rnorm(60, -20, 1), 20))
  q <- ns$mnreg_probit_quad(stress, deriv = 2)
  expect_lt(min(q$log_p), log(1e-50))
  for (i in seq_len(nrow(stress))) {
    r <- ref_row(stress[i, ])
    expect_lt(abs(q$log_p[i] - log(r$P)), 1e-12)
    expect_lt(max(abs(q$gam[i, ] - r$g / r$P) / pmax(1, abs(r$g / r$P))), 1e-10)
    expect_lt(max(abs(q$hP[i, , ] - r$H / r$P) / pmax(1, abs(r$H / r$P))), 1e-10)
  }
})

test_that("the Mills ratio's continued fraction agrees with ln phi - ln Phi where both are accurate", {
  u <- -seq(8, 37, by = 0.01)
  expect_lt(max(abs(ns$mnreg_mills(u)$lambda / exp(dnorm(u, log = TRUE) - pnorm(u, log.p = TRUE)) - 1)), 1e-12)
  ml <- ns$mnreg_mills(c(-8.001, -7.999))
  expect_lt(abs(diff(ml$lambda)), 0.01)
})

# The analytic score and observed information against Richardson differences
# of the log likelihood and of the score: with the nodes of the evaluation at
# theta held fixed (the derivatives are exact for that sum), and with the nodes
# placed afresh at each theta (the log likelihood mnreg_fit() maximizes). The
# score is checked away from the MLE, where it is not zero.
expect_probit_derivatives <- function(dd, covs, label) {
  f <- mnreg_fit(dd, "mode", covs, "f1", link = "probit")
  Xd <- model.matrix(stats::as.formula(paste("~", paste(c(covs, "f1"), collapse = " + "))), dd)
  yd <- as.integer(dd$mode)
  w <- rep(1, nrow(Xd))
  th_hat <- f$coefs$estimate
  h <- 1e-3 * pmax(abs(th_hat), 0.1)
  for (pt in c("MLE", "perturbed")) {
    th <- if (pt == "MLE") th_hat else th_hat + 0.5 * f$coefs$se * rep(c(1, -1), length.out = length(th_hat))
    ev <- ns$mnreg_probit_evaluate(th, Xd, yd, w, 4, 1)
    nodes <- ev$nodes
    g_fixed <- function(t) ns$mnreg_probit_evaluate(t, Xd, yd, w, 4, 1, nodes = nodes)$g
    g_adapt <- function(t) ns$mnreg_probit_evaluate(t, Xd, yd, w, 4, 1)$g
    expect_true(all(mn_rel_diff(ev$H, -mn_richardson(g_fixed, th, h)) < 1e-8), label = paste(label, pt, "H, fixed nodes"))
    expect_true(all(mn_rel_diff(ev$H, -mn_richardson(g_adapt, th, h)) < 1e-8), label = paste(label, pt, "H, adaptive nodes"))
    if (pt == "perturbed") {
      ll_fixed <- function(t) ns$mnreg_probit_evaluate(t, Xd, yd, w, 4, 1, nodes = nodes)$ll
      ll_adapt <- function(t) ns$mnreg_probit_loglik(t, Xd, yd, w, 4, 1)
      expect_true(all(mn_rel_diff(ev$g, drop(mn_richardson(ll_fixed, th, h))) < 1e-8), label = paste(label, "g, fixed nodes"))
      expect_true(all(mn_rel_diff(ev$g, drop(mn_richardson(ll_adapt, th, h))) < 1e-8), label = paste(label, "g, adaptive nodes"))
    }
  }
}

test_that("the score and the observed information match Richardson differences to 1e-8 (bundled data, x_pb, nc1)", {
  expect_probit_derivatives(d, c("x1", "x2"), "bundled")
  ed <- read_mn_edge_data()
  ed$mode <- factor(mn_labels[ed$mode], levels = mn_labels)
  expect_probit_derivatives(ed, c("x1", "x2", "x_pb"), "x_pb")
  nc <- rbind(ed, ed[1, ])
  nc$x1[nrow(nc)] <- 200
  nc$mode[nrow(nc)] <- "Walk"
  expect_probit_derivatives(nc, c("x1", "x2"), "nc1")
})

test_that("probit convergence: a low iteration limit is rejected; a refit agrees within 1e-12", {
  expect_reject(mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = "probit", maxIter = 1), "not_converged")
  w <- rep(1, nrow(d))
  nr <- ns$ml_newton(fit$coefs$estimate, function(t) ns$mnreg_probit_evaluate(t, X, y, w, 4, 1),
                     function(t) ns$mnreg_probit_loglik(t, X, y, w, 4, 1))
  expect_identical(nr$status, "converged")
  expect_lt(max(abs(nr$theta / fit$coefs$estimate - 1)), 1e-12)
})

test_that("the link switch: the same sample, a different model; no relative risk ratios for the probit", {
  lg <- mn_main_fit(d, "oim")
  expect_identical(fit$fit$link, "probit")
  expect_identical(lg$fit$link, "logit")
  expect_identical(fit$fit$n, lg$fit$n)
  expect_identical(fit$fit$n_params, lg$fit$n_params)
  expect_equal(fit$fit$ll0, lg$fit$ll0)
  expect_null(fit$rrr)
  expect_false(is.null(lg$rrr))
  expect_false(isTRUE(all.equal(fit$coefs$estimate, lg$coefs$estimate)))
  # every coefficient has the logit's sign here (M0 j)
  expect_identical(sign(fit$coefs$estimate), sign(lg$coefs$estimate))
})

test_that("probit: reordering the outcome's levels changes only the base and the labels", {
  d2 <- d
  d2$mode <- factor(d$mode, levels = rev(mn_labels))
  f2 <- mnreg_fit(d2, "mode", c("x1", "x2"), "f1", link = "probit")
  expect_identical(f2$fit$base_label, "Walk")
  expect_equal(f2$fit$ll, fit$fit$ll, tolerance = 1e-13)
  expect_equal(f2$fitted[, mn_labels], fit$fitted[, mn_labels], tolerance = 1e-10)
  key <- function(t) paste(t$term_key, t$outcome_label)
  a1 <- fit$ame[order(key(fit$ame)), ]
  a2 <- f2$ame[order(key(f2$ame)), ]
  expect_equal(a2$estimate, a1$estimate, tolerance = 1e-10)
  expect_equal(a2$se, a1$se, tolerance = 1e-8)
  expect_equal(f2$pred_tests$chi2, fit$pred_tests$chi2, tolerance = 1e-8)
})
