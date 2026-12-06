# test-countreg-zi-misc.R
#
# countreg_fit() with zero inflation (COUNT_SPEC.md, Section 9, Z1): the two
# starts (test Z5), convergence (Z7), the analytic score and information
# against central differences in base R (Z9), and phase 1 unchanged with
# zeroInflated = FALSE, its inflation predictors ignored with a note (Z10's
# estimator part).

d <- read_sim_count()
X <- cbind(intercept = 1, x1 = d$x1, x2 = d$x2, m = as.numeric(d$f1 == fr_f1_levels[2]), h = as.numeric(d$f1 == fr_f1_levels[3]))
Z <- cbind(intercept = 1, x2 = d$x2, m = as.numeric(d$f1 == fr_f1_levels[2]), h = as.numeric(d$f1 == fr_f1_levels[3]))
y <- d$late_payments_zi
off <- log(d$months_observed)
w <- rep(1, nrow(d))

zfit <- function(model, ...) {
  countreg_fit(d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = model, zeroInflated = TRUE,
               inflCovs = "x2", inflFactors = "f1", ...)
}

test_that("the starts: both run, the kept fit is the converged one with the higher log likelihood, and starts_differ on a ridge", {
  for (model in c("poisson", "nb2")) for (link in c("logit", "probit")) {
    f <- zfit(model, inflLink = link)$fit
    expect_length(f$ll_starts, 2)
    expect_true(f$start %in% c("A", "B"))
    conv <- f$status_starts == "converged"
    expect_true(any(conv))
    expect_equal(f$ll, max(f$ll_starts[conv]), tolerance = 1e-12)
    expect_false(f$starts_differ)
  }
  # the rule itself, on the internal function: two starts at the same maximum
  zm <- raidermetrics:::countreg_zi_newton
  pl <- raidermetrics:::countreg_plain_fit(X, y, off, w, "zip", 300)
  st <- raidermetrics:::countreg_zi_starts(X, Z, y, w, "logit", pl, "zip")
  nr <- zm(X, Z, y, off, w, "zip", "logit", st, 300)
  nr2 <- zm(X, Z, y, off, w, "zip", "logit", list(A = nr$theta, B = st$B), 300)
  expect_false(nr2$starts_differ)
  expect_equal(nr2$ll, nr$ll, tolerance = 1e-12)
  # the ridge case (Z0's zinb_ioff without the inflation offset, which the
  # package does not take): ZINB with start A's High-income inflation
  # coefficient at -40 converges on the ridge where pi -> 0 for those rows,
  # below the maximum that start B reaches, which is kept
  pl <- raidermetrics:::countreg_plain_fit(X, y, off, w, "zinb", 300)
  st <- raidermetrics:::countreg_zi_starts(X, Z, y, w, "logit", pl, "zinb")
  ref <- zm(X, Z, y, off, w, "zinb", "logit", st, 300)
  A <- st$A
  A[ncol(X) + 4] <- -40
  nr3 <- zm(X, Z, y, off, w, "zinb", "logit", list(A = A, B = st$B), 300)
  expect_identical(unname(nr3$status_starts), c("converged", "converged"))
  expect_gt(nr3$ll_starts[2] - nr3$ll_starts[1], 1)
  expect_true(nr3$starts_differ)
  expect_identical(nr3$start, "B")
  expect_equal(nr3$ll, ref$ll, tolerance = 1e-12)
})

test_that("starts_differ gives the INFO note (Z1, Choices 6, decided in Z3), and none when the starts agree", {
  f <- zfit("nb2")
  expect_false("starts_differ" %in% note_codes(f))
  # countreg_fit() with start A on the ridge of the test above: the fit is
  # start B's maximum, with the note
  st_orig <- raidermetrics:::countreg_zi_starts
  local_mocked_bindings(countreg_zi_starts = function(X, Z, y, w, link, plain, model) {
    st <- st_orig(X, Z, y, w, link, plain, model)
    if (model == "zinb") st$A[ncol(X) + ncol(Z)] <- -40
    st
  }, .package = "raidermetrics")
  g <- zfit("nb2")
  expect_true(g$fit$starts_differ)
  expect_identical(g$fit$start, "B")
  expect_equal(g$fit$ll, f$fit$ll, tolerance = 1e-12)
  expect_equal(g$coefs$estimate, f$coefs$estimate, tolerance = 1e-8)
  nt <- get_note(g, "starts_differ")
  expect_equal(nt$data$ll, f$fit$ll, tolerance = 1e-12)
  expect_gt(nt$data$ll - min(nt$data$ll_starts), 1)
  expect_identical(nt$data$start, "B")
})

test_that("convergence: one more Newton step moves nothing, and maxIter = 0 gives not_converged", {
  for (model in c("poisson", "nb2")) {
    zm <- if (model == "poisson") "zip" else "zinb"
    fit <- zfit(model)
    theta <- c(fit$coefs$estimate[!fit$coefs$omitted], if (model == "nb2") fit$dispersion$estimate[1])
    ev <- raidermetrics:::countreg_zi_eval(theta, X, Z, y, off, w, zm, "logit")
    step <- solve(ev$H, ev$g)
    expect_lt(max(abs(step) / sqrt(diag(solve(ev$H)))), 1e-8)
    expect_lt(max(abs(step) / pmax(abs(theta), 1)), 1e-10)
    r <- expect_reject(countreg_fit(d, "late_payments_zi", "x1", exposure = "months_observed", model = model, maxIter = 0,
                                    zeroInflated = TRUE, inflCovs = "x2"), "not_converged")
    # Newton does not move: ZIP stops at its iteration limit, and ZINB's start
    # can lie where the information is not positive definite, which
    # ml_newton() reports as "singular"
    expect_true(r$data$status %in% c("max_iter", "singular"))
  }
})

test_that("the analytic score and information against central differences, ZIP and ZINB, logit and probit", {
  for (zm in c("zip", "zinb")) for (link in c("logit", "probit")) {
    fit <- zfit(if (zm == "zip") "poisson" else "nb2", inflLink = link)
    theta0 <- c(fit$coefs$estimate[!fit$coefs$omitted], if (zm == "zinb") fit$dispersion$estimate[1])
    for (shift in c(0, 0.1)) {
      theta <- theta0 + shift * sin(seq_along(theta0))
      ev <- raidermetrics:::countreg_zi_eval(theta, X, Z, y, off, w, zm, link)
      p <- length(theta)
      gn <- numeric(p)
      Hn <- matrix(0, p, p)
      for (j in seq_len(p)) {
        h <- 1e-5 * max(1, abs(theta[j]))
        tp <- theta
        tm <- theta
        tp[j] <- tp[j] + h
        tm[j] <- tm[j] - h
        ep <- raidermetrics:::countreg_zi_eval(tp, X, Z, y, off, w, zm, link)
        em <- raidermetrics:::countreg_zi_eval(tm, X, Z, y, off, w, zm, link)
        gn[j] <- (ep$ll - em$ll) / (2 * h)
        Hn[, j] <- -(ep$g - em$g) / (2 * h)
      }
      lab <- paste(zm, link, "shift", shift)
      expect_lt(max(abs(gn - ev$g)) / max(1, max(abs(ev$g))), 1e-6, label = paste(lab, "score"))
      expect_lt(max(abs(Hn - ev$H)) / max(abs(ev$H)), 1e-6, label = paste(lab, "information"))
    }
  }
})

test_that("zeroInflated = FALSE is phase 1's fit, and inflation predictors are then ignored with a note", {
  for (model in c("poisson", "nb2")) {
    a <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model)
    b <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model, zeroInflated = FALSE)
    expect_identical(b, a)
    c2 <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model,
                       inflCovs = "x2", inflFactors = "f1")
    expect_identical(c2$coefs, a$coefs)
    expect_identical(c2$vcov, a$vcov)
    expect_identical(c2$fit, a$fit)
    expect_identical(get_note(c2, "inflation_ignored")$data$variables, c("x2", "f1"))
    expect_false("inflation_ignored" %in% note_codes(a))
  }
  expect_reject(countreg_fit(d, "late_payments", "x1", zeroInflated = TRUE, inflLink = "cloglog"), "bad_argument")
  expect_reject(countreg_fit(d, "late_payments", "x1", zeroInflated = NA), "bad_argument")
})

test_that("at the full boundary pi -> 0, zeroInflated = TRUE reports the zeroInflated = FALSE fit, with the note", {
  de <- zi_edge_data(read_zi_edge())
  for (model in c("poisson", "nb2")) {
    a <- countreg_fit(de, "y_few", c("x1", "x2"), "f1", exposure = "months_observed", model = model, zeroInflated = FALSE)
    z <- countreg_fit(de, "y_few", c("x1", "x2"), "f1", exposure = "months_observed", model = model, zeroInflated = TRUE,
                      inflCovs = "x2", inflFactors = "f1")
    cnt <- z$coefs$equation == "count"
    expect_identical(z$coefs[cnt, names(a$coefs)], a$coefs)
    for (part in c("irr", "dispersion", "ame", "mem", "mem_at", "pred_margins", "freq", "outcome_summary", "vcov", "fitted")) {
      expect_identical(z[[part]], a[[part]], label = paste(model, part))
    }
    expect_identical(z$fit[names(a$fit)], a$fit)
    expect_identical(note_codes(z), c(note_codes(a), "inflation_boundary"))
  }
})
