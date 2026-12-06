# test-limreg-likelihood.R
#
# The general censored and truncated likelihood of limreg_ml.R
# (TOBIT_SPEC.md, Section 5, test 5): its score and observed information
# against central differences written here (base R), on Section 1's 11
# cases, interval and combined rows included, at the estimate and at a point
# away from it; log P in both tails; limreg_rows() for each model, and the
# intersection of censoring with truncation.

d <- read_sim_tobit()[1:80, ]
X <- cbind(intercept = 1, x1 = d$x1, x2 = d$x2, mid = as.numeric(d$f1 == fr_f1_levels[2]))
y <- d$contrib_pct
n <- nrow(d)
w <- d$w
lo_v <- -1 + 0.5 * (d$cluster_id %% 3)
hi_v <- 14 + (d$cluster_id %% 4)
yt <- 5 + 2 * d$x1 + (d$contrib_pct - 5) / 3

lim_case_rows <- function(case) {
  pt <- function(v, a = -Inf, b = Inf, ww = 1) data.frame(l = v, u = v, a = a, b = b, w = ww)
  tob <- function(v, L, U, ww = 1) data.frame(l = ifelse(v <= L, -Inf, ifelse(v >= U, U, v)), u = ifelse(v <= L, L, ifelse(v >= U, Inf, v)),
                                               a = -Inf, b = Inf, w = ww)
  switch(case,
    tobit_left = tob(y, 0, Inf),
    tobit_right = tob(y, -Inf, 15),
    tobit_two = tob(y, 0, 15),
    tobit_variable = tob(pmin(pmax(y, lo_v), hi_v), lo_v, hi_v),
    interval = data.frame(l = ifelse(is.na(d$contrib_lo), -Inf, d$contrib_lo), u = ifelse(is.na(d$contrib_hi), Inf, d$contrib_hi),
                          a = -Inf, b = Inf, w = 1),
    truncated_left = pt(yt, a = 3),
    truncated_two = pt(yt, a = 3, b = 7.5),
    truncated_variable = pt(yt, a = 3 - 0.2 * (d$cluster_id %% 2), b = 7.5 + 0.3 * (d$cluster_id %% 3)),
    combined = data.frame(l = ifelse(y <= 0, -Inf, y), u = ifelse(y <= 0, 0, y), a = -0.5, b = ifelse(y >= 15, Inf, 30), w = 1),
    tobit_weighted = tob(y, 0, 15, w),
    truncated_weighted = pt(yt, a = 3, ww = w))
}
cases <- c("tobit_left", "tobit_right", "tobit_two", "tobit_variable", "interval", "truncated_left", "truncated_two",
           "truncated_variable", "combined", "tobit_weighted", "truncated_weighted")

for (cs in cases) {
  test_that(paste("the score and information agree with central differences:", cs), {
    rows <- lim_case_rows(cs)
    keep <- !(rows$l == rows$u & (rows$l <= rows$a | rows$l >= rows$b))
    rows <- rows[keep, ]
    Xc <- X[keep, ]
    keys <- c(colnames(Xc), "lnsigma")
    nr <- raidermetrics:::limreg_newton(raidermetrics:::limreg_start(Xc, rows, keys), Xc, rows)
    expect_identical(nr$status, "converged")
    for (th in list(nr$theta, nr$theta + c(0.3, -0.2, 0.15, 0.1, -0.25))) {
      th <- setNames(th, keys)
      ev <- raidermetrics:::limreg_eval(th, Xc, rows)
      ll <- function(t) raidermetrics:::limreg_eval(setNames(t, keys), Xc, rows)$ll
      sc <- function(t) raidermetrics:::limreg_eval(setNames(t, keys), Xc, rows)$g
      k <- length(th)
      g_num <- numeric(k)
      H_num <- matrix(0, k, k)
      for (j in seq_len(k)) {
        h <- 1e-5 * max(1, abs(th[[j]]))
        e_j <- replace(numeric(k), j, h)
        g_num[j] <- (ll(th + e_j) - ll(th - e_j)) / (2 * h)
        H_num[, j] <- -(sc(th + e_j) - sc(th - e_j)) / (2 * h)
      }
      expect_lte(max(abs(ev$g - g_num) / pmax(1, abs(g_num))), 1e-6)
      expect_lte(max(abs(ev$H - H_num) / pmax(1, abs(H_num))), 1e-6)
      expect_equal(unname(colSums(ev$S)), unname(ev$g), tolerance = 1e-12)
    }
  })
}

test_that("log P is accurate in both tails", {
  lp <- raidermetrics:::limreg_log_prob
  # 40 standard deviations out, where Phi(zu) - Phi(zl) underflows
  expect_identical(log(stats::pnorm(41) - stats::pnorm(40)), -Inf)
  up <- stats::pnorm(40, lower.tail = FALSE, log.p = TRUE)
  ref <- up + log1p(-exp(stats::pnorm(41, lower.tail = FALSE, log.p = TRUE) - up))
  expect_equal(lp(40, 41), ref, tolerance = 1e-14)
  expect_equal(lp(-41, -40), ref, tolerance = 1e-14)
  expect_equal(lp(40, Inf), up, tolerance = 1e-14)
  expect_equal(lp(-Inf, -40), stats::pnorm(-40, log.p = TRUE), tolerance = 1e-14)
  expect_identical(lp(-Inf, Inf), 0)
  # in the middle, the plain difference
  zl <- c(-2, -0.5, 0.3, 1.1)
  zu <- c(-1, 0.7, 2.5, 4)
  expect_equal(lp(zl, zu), log(stats::pnorm(zu) - stats::pnorm(zl)), tolerance = 1e-14)
  # the interval terms stay finite there
  it <- raidermetrics:::limreg_interval_terms(0, 1, 40, 41)
  expect_true(all(is.finite(unlist(it))))
})

test_that("limreg_rows() builds Section 1's rows, and censoring is intersected with truncation", {
  lim <- c(lower = 0, upper = 15)
  yy <- c(0, 3, 15, 7.5)
  r <- raidermetrics:::limreg_rows(yy, "tobit", lim, c(1, 2, 3, 4))
  expect_identical(r$l, c(-Inf, 3, 15, 7.5))
  expect_identical(r$u, c(0, 3, Inf, 7.5))
  expect_identical(r$a, rep(-Inf, 4))
  expect_identical(r$b, rep(Inf, 4))
  expect_identical(r$w, c(1, 2, 3, 4))
  r1 <- raidermetrics:::limreg_rows(yy, "tobit", c(lower = 0, upper = Inf), rep(1, 4))
  expect_identical(r1$u, c(0, 3, 15, 7.5))
  expect_identical(r1$l, c(-Inf, 3, 15, 7.5))
  rt <- raidermetrics:::limreg_rows(c(260, 300), "truncated", c(lower = 250, upper = 700), c(1, 1))
  expect_identical(rt$l, rt$u)
  expect_identical(rt$a, c(250, 250))
  expect_identical(rt$b, c(700, 700))
  # a row left-censored at 0 with truncation (-0.5, 2.5): log P(-0.5, 0) - log P(-0.5, 2.5) <= 0
  row <- data.frame(l = -Inf, u = 0, a = -0.5, b = 2.5, w = 1)
  t <- raidermetrics:::limreg_rows_terms(0.4, log(1.3), row)
  manual <- log(stats::pnorm(-0.4 / 1.3) - stats::pnorm(-0.9 / 1.3)) - log(stats::pnorm(2.1 / 1.3) - stats::pnorm(-0.9 / 1.3))
  expect_equal(t$ll, manual, tolerance = 1e-14)
  expect_lt(t$ll, 0)
})
