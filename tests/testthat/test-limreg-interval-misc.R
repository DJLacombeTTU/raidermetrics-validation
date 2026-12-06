# test-limreg-interval-misc.R
#
# Interval regression's rows, existence rule and convergence (TOBIT_SPEC.md,
# Section 5, tests I-5, I-6 and I-8): limreg_rows() for the interval model
# and rows with one bound kept; the program's objective counting the points'
# +1 only with a point (ID6: one common bound gives scale_not_identified, not
# perfect_fit), the boundary test's D against a probit fitted here by glm(),
# with and without weights; and the fit in Olsen's parameters: further
# Newton steps do not move the estimate, a low iteration limit gives
# not_converged, and current-status data converge.

d <- int_data("band")
e <- read_sim_interval_edge()
st <- read_int_stata("stata_limreg_interval_edge.dta")

test_that("limreg_rows() turns the bounds into rows, and rows with one bound are kept", {
  rows <- raidermetrics:::limreg_rows(NULL, "interval", NULL, c(1, 2, 3), lo = c(1, NA, 2), hi = c(1, 3, NA))
  expect_identical(rows$l, c(1, -Inf, 2))
  expect_identical(rows$u, c(1, 3, Inf))
  expect_true(all(rows$a == -Inf & rows$b == Inf))
  expect_identical(rows$w, c(1, 2, 3))
  dd <- d
  dd$lo[1:7] <- NA
  dd$hi[1:7] <- NA
  i <- which(!is.na(dd$lo) & !is.na(dd$hi))[1:5]
  dd$lo[i] <- NA
  f <- int_fit(dd, "oim")
  expect_identical(f$fit$n, 1993L)
  n <- f$notes[[match("rows_dropped", vapply(f$notes, `[[`, "", "code"))]]
  expect_identical(n$data$n, 7L)
  # a bound missing in every row arrives as a logical column of NA: read as
  # numeric (found in I3's verification: current status data with every row
  # below its bound). With no row bounded below, every row is open below,
  # which is rejected before the fit (RELEASE_1_0_PLAN.md, R3, F12)
  dl <- d
  dl$lo <- NA
  err <- expect_reject(int_fit(dl, "oim"), "bounds_one_side")
  expect_identical(err$data$side, "below")
  dl$hi <- "a"
  expect_reject(int_fit(dl, "oim"), "bounds_not_numeric")
  # the original rows with no lower bound, less those among the 7 dropped,
  # plus the 5 intervals whose lower bound was removed
  expect_identical(f$summary$n[f$summary$group == "no_lower"], as.integer(sum(is.na(d$contrib_lo)) - sum(is.na(d$contrib_lo[1:7])) + 5L))
})

test_that("the program counts the points' +1 only with a point, and Tobit's cases keep their results", {
  x <- int_edge_case(e, st, "ex_const")
  X <- cbind(intercept = 1, "cov:x1" = x$d$x1, "cov:x2" = x$d$x2)
  rows <- raidermetrics:::limreg_rows(NULL, "interval", NULL, rep(1, nrow(x$d)), lo = x$d$lo, hi = x$d$hi)
  terms <- data.frame(key = colnames(X), label = colnames(X), variable = c("", "x1", "x2"))
  ex <- raidermetrics:::limreg_existence(X, rows, terms)
  expect_identical(ex$check, "lp")
  expect_lte(ex$value, 1e-8)
  expect_reject(int_edge_fit(x), "scale_not_identified")
  # with a point the +1 is counted, as before: a point on the common bound's
  # plane makes the fit perfect
  rows2 <- rbind(rows, data.frame(l = 5, u = 5, a = -Inf, b = Inf, w = 1))
  X2 <- rbind(X, c(1, 0, 0))
  X2[, 2:3] <- 0
  err <- tryCatch(raidermetrics:::limreg_existence(X2[, 1, drop = FALSE], rows2, terms[1, ]), raidermetrics_reject = function(e) e)
  expect_identical(err$code, "perfect_fit")
})

test_that("the boundary test's D agrees with a probit fitted by glm(), with and without weights", {
  for (cs in c("ex_cs", "ex_cs2", "ex_wflip", "ex_wflip_unw")) {
    x <- int_edge_case(e, st, cs)
    w <- if (x$weighted) x$d$w else rep(1, nrow(x$d))
    X <- cbind(1, x$d$x1, x$d$x2)
    rows <- raidermetrics:::limreg_rows(NULL, "interval", NULL, w, lo = x$d$lo, hi = x$d$hi)
    b <- raidermetrics:::limreg_interval_boundary(X, rows)
    right <- !is.na(x$d$lo)
    g <- suppressWarnings(stats::glm.fit(X, as.numeric(right), weights = w, family = stats::binomial(link = "probit"),
                                         control = stats::glm.control(epsilon = 1e-14, maxit = 200)))
    eta <- drop(X %*% g$coefficients)
    cut <- ifelse(right, x$d$lo, x$d$hi)
    rl <- stats::dnorm(eta) / stats::pnorm(-eta)
    rr <- stats::dnorm(eta) / stats::pnorm(eta)
    D <- sum(w * ifelse(right, -cut * rr, cut * rl))
    # glm()'s own convergence leaves its estimate near 1e-8 relative from the
    # maximum the package's Newton reaches
    expect_equal(b$delta, unname(g$coefficients), tolerance = 1e-6)
    expect_equal(b$D, D, tolerance = 1e-6)
    expect_identical(b$D_rel > 0, cs != "ex_wflip")
    W <- sum(w)
    expect_equal(b$s_c, sqrt(sum(w * (cut - sum(w * cut) / W)^2) / W), tolerance = 1e-12)
  }
  expect_null(raidermetrics:::limreg_interval_boundary(cbind(1, d$x1), raidermetrics:::limreg_rows(NULL, "interval", NULL, rep(1, 2000), lo = d$lo, hi = d$hi)))
})

test_that("further Newton steps do not move the estimate, a low iteration limit gives not_converged, and current status data converge", {
  fit <- int_fit(d, "oim")
  s <- raidermetrics:::prep_sample(transform(d, .r = seq_len(nrow(d))), ".r", c("x1", "x2"), "f1", NULL, FALSE)
  p <- raidermetrics:::prep_design(s, d)
  rows <- raidermetrics:::limreg_rows(NULL, "interval", NULL, rep(1, p$n), lo = d$lo[p$y], hi = d$hi[p$y])
  th0 <- c(fit$coefs$estimate, fit$scale$estimate[1])
  th <- th0
  for (i in 1:3) {
    ev <- raidermetrics:::limreg_eval(th, p$X, rows)
    th <- th + solve(ev$H, ev$g)
  }
  se <- sqrt(diag(fit$vcov))
  expect_lte(max(abs(th - th0) / se), 1e-8)
  expect_lte(max(abs(th - th0) / pmax(1, abs(th0))), 1e-10)
  expect_identical(fit$fit$natural, "converged")
  err <- expect_reject(int_fit(d, "oim", maxIter = 1), "not_converged")
  expect_reject(int_fit(d, "oim", maxIter = 0), "not_converged")
  for (cs in c("ex_cs", "ex_cs2", "ex_near")) {
    f <- int_edge_fit(int_edge_case(e, st, cs))
    expect_identical(f$fit$status, "converged")
    expect_identical(f$fit$natural, "converged")
  }
  # sim_interval's current-status outcome: the same fit from the midpoint
  # start alone and from the probit's
  dc <- int_data("cs")
  expect_identical(int_fit(dc, "oim")$fit$status, "converged")
})

test_that("the limits of the marginal effects: none, one, in the wrong order", {
  f <- int_fit(d, "oim", marginStats = c("xb", "e"))
  expect_identical(names(f$margins), "xb")
  expect_true("me_limits_none" %in% vapply(f$notes, `[[`, "", "code"))
  f <- int_fit(d, "oim", lims = c(15, 0), marginStats = c("xb", "pr"))
  expect_identical(names(f$margins), "xb")
  expect_true("me_limits_order" %in% vapply(f$notes, `[[`, "", "code"))
  f <- int_fit(d, "oim")
  expect_identical(names(f$margins), "xb")
  expect_false(any(c("me_limits_none", "me_limits_order") %in% vapply(f$notes, `[[`, "", "code")))
  f <- int_fit(d, "oim", lims = c(NA, 15))
  expect_identical(names(f$margins), c("xb", "ystar", "e", "pr"))
})
