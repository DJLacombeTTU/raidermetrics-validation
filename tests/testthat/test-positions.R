# test-positions.R
#
# 1.4.0, phase U3 (IMPROVEMENTS_SPEC.md, Sections 5.5 and 11.1): every
# estimator returns `positions`, the rows of the data it was given that its
# final sample holds, in the order of its per-row values. For each of the
# eleven analyses and each drop path (missing and infinite values, negative
# and zero weights, the cluster under clustered SEs, the exposure, the
# inflation variables, ordreg's Vary variables, levels that predict the
# outcome perfectly, levels at a limit or open, the zero-inflated boundary,
# and panel's sort), pos_check():
#   - the positions are integers, distinct, within the data's rows, and as
#     many as the fit's n (Panel: the sample's rows, whose n under first
#     differences counts pairs);
#   - their number plus the n of every note that drops rows is the number of
#     rows of the data;
# and pos_refit(), where the fit has per-row values: the fit on the data's
# rows at `positions`, in that order, uses every row in order and gives the
# same per-row values, row for row, so each value belongs to the row its
# position names. The code itself asserts the equalities Section 5.5 names
# (the interval outcome equals the rows, panel's rows before the sort, the
# zero-inflated sample's row numbers), so every fit here exercises them.

pos_drop_codes <- c("rows_dropped", "negative_weights_dropped", "zero_weights_dropped", "level_predicts_perfectly",
                    "level_predicts_extreme", "level_predicts_outcome", "inflate_level_all_zero", "level_at_limit",
                    "level_open")

pos_dropped <- function(fit) {
  nts <- Filter(function(nt) nt$code %in% pos_drop_codes, fit$notes)
  sum(vapply(nts, function(nt) as.numeric(nt$data$n), 0))
}

pos_check <- function(fit, d, n = fit$fit$n, label = "") {
  p <- fit$positions
  expect_true(is.integer(p), label = paste(label, "positions are integers"))
  expect_length(p, n)
  expect_identical(anyDuplicated(p), 0L, label = paste(label, "positions are distinct"))
  expect_true(all(p >= 1L & p <= nrow(d)), label = paste(label, "positions within the data"))
  expect_identical(length(p) + pos_dropped(fit), as.numeric(nrow(d)), label = paste(label, "n plus the dropped rows"))
  invisible(p)
}

pos_refit <- function(fitfun, fit, d, label = "") {
  p <- fit$positions
  f2 <- fitfun(d[p, , drop = FALSE])
  expect_identical(f2$positions, seq_along(p), label = paste(label, "the refit uses every row in order"))
  expect_equal(f2$fitted, fit$fitted, tolerance = 1e-8, label = paste(label, "fitted at the positions"))
  if (!is.null(fit$residuals)) {
    expect_equal(f2$residuals, fit$residuals, tolerance = 1e-8, label = paste(label, "residuals at the positions"))
  }
  invisible(f2)
}

pos_na <- function(d, v, r) {
  d[[v]][r] <- NA
  d
}

pos_top <- "High income"

test_that("Linear Regression: missing and infinite values, weights, the cluster", {
  d <- em_data("ols")
  d <- pos_na(pos_na(pos_na(d, "y", 1:3), "x1", 4:6), "f1", 7:9)
  d$x2[10] <- Inf
  d$w[11:13] <- c(NA, -1, 0)
  ff <- function(dd) ols_fit(dd, "y", c("x1", "x2"), "f1", weights = "w")
  f <- ff(d)
  p <- pos_check(f, d, label = "ols weighted")
  expect_false(any(p %in% 1:13))
  pos_refit(ff, f, d, "ols weighted")
  # clustered SEs drop the rows whose cluster is missing; HC1 keeps them
  dc <- pos_na(d, "cluster_id", 20:24)
  fc <- function(dd) ols_fit(dd, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id")
  f <- fc(dc)
  p <- pos_check(f, dc, label = "ols clustered")
  expect_false(any(p %in% 20:24))
  pos_refit(fc, f, dc, "ols clustered")
  p_hc1 <- pos_check(ols_fit(dc, "y", c("x1", "x2"), "f1"), dc, label = "ols hc1")
  expect_true(all(20:24 %in% p_hc1))
  # the placement against lm(): each fitted value is its row's
  lmf <- stats::fitted(stats::lm(y ~ x1 + x2 + f1, data = dc[p_hc1, ]))
  expect_equal(ols_fit(dc, "y", c("x1", "x2"), "f1")$fitted, unname(lmf[as.character(p_hc1)]), tolerance = 1e-10)
})

test_that("Binary and Fractional Regression: a level that predicts the outcome perfectly", {
  d <- em_data("binary")
  d <- pos_na(d, "x2", 1:4)
  d$ybin[d$f1 == pos_top] <- 1
  d$w[5:6] <- c(-2, 0)
  ff <- function(dd) binreg_fit(dd, "ybin", c("x1", "x2"), "f1", seType = "robust", weights = "w")
  f <- ff(d)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_predicts_perfectly", TRUE)))
  p <- pos_check(f, d, label = "binreg")
  expect_false(any(d$f1[p] == pos_top))
  pos_refit(ff, f, d, "binreg")

  d <- em_data("fractional")
  d <- pos_na(d, "stock_share", 1:4)
  d$stock_share[d$f1 == pos_top] <- 0
  dc <- pos_na(d, "cluster_id", 7:9)
  ff <- function(dd) fracreg_fit(dd, "stock_share", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id")
  f <- ff(dc)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_predicts_perfectly", TRUE)))
  p <- pos_check(f, dc, label = "fracreg")
  expect_false(any(p %in% c(1:4, 7:9)))
  pos_refit(ff, f, dc, "fracreg")
})

test_that("Ordered Regression: a level in an extreme category, and the Vary variables", {
  d <- em_data("ordinal")
  d <- pos_na(d, "x1", 1:4)
  d$y_ord[d$f1 == pos_top] <- min(d$y_ord, na.rm = TRUE)
  ff <- function(dd) ordreg_fit(dd, "y_ord", "x1", "f1")
  f <- ff(d)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_predicts_extreme", TRUE)))
  pos_check(f, d, label = "ordreg extreme")
  pos_refit(ff, f, d, "ordreg extreme")
  # a variable of the Vary box joins the listwise deletion (the generalized
  # model's own return)
  dv <- pos_na(em_data("ordinal"), "x2", 20:25)
  fv <- function(dd) ordreg_fit(dd, "y_ord", "x1", "f1", vary = "x2")
  f <- fv(dv)
  expect_true("vary" %in% names(f$fit) && identical(f$fit$vary, "x2"))
  p <- pos_check(f, dv, label = "ordreg vary")
  expect_false(any(p %in% 20:25))
  pos_refit(fv, f, dv, "ordreg vary")
})

test_that("Multinomial Regression: a level that predicts one outcome", {
  d <- em_data("multinomial")
  d <- pos_na(d, "x1", 1:4)
  d$mode[d$f1 == pos_top] <- "Car"
  ff <- function(dd) mnreg_fit(dd, "mode", c("x1", "x2"), "f1", ame = FALSE, mem = FALSE, predMargins = FALSE,
                               predTests = FALSE, combineTests = FALSE)
  f <- ff(d)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_predicts_outcome", TRUE)))
  p <- pos_check(f, d, label = "mnreg")
  expect_false(any(d$f1[p] == pos_top))
  pos_refit(ff, f, d, "mnreg")
})

test_that("Poisson and Negative Binomial Regression: the exposure, a level all at 0", {
  d <- em_data("count")
  d <- pos_na(d, "months_observed", 1:4)
  ff <- function(dd) countreg_fit(dd, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed")
  f <- ff(d)
  p <- pos_check(f, d, label = "poisson exposure")
  expect_false(any(p %in% 1:4))
  pos_refit(ff, f, d, "poisson exposure")
  d$late_payments[d$f1 == pos_top] <- 0
  fn <- function(dd) countreg_fit(dd, "late_payments", c("x1", "x2"), "f1", model = "nb2", seType = "robust",
                                     weights = "w")
  d$w[7:8] <- c(-1, 0)
  f <- fn(d)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_predicts_perfectly", TRUE)))
  pos_check(f, d, label = "nb2 level")
  pos_refit(fn, f, d, "nb2 level")
})

test_that("zero inflation: the inflation variables and an inflation level all at 0", {
  d <- em_data("count")
  # a variable of the inflation equation only joins the listwise deletion
  d <- pos_na(pos_na(d, "x2", 1:3), "x1", 4:6)
  fz <- function(dd) countreg_fit(dd, "late_payments_zi", "x1", NULL, zeroInflated = TRUE, inflCovs = "x2")
  f <- fz(d)
  p <- pos_check(f, d, label = "zip inflation variable")
  expect_false(any(p %in% 1:6))
  pos_refit(fz, f, d, "zip inflation variable")
  # a level of the inflation equation's factor all at 0: dropped with its rows
  d$late_payments_zi[d$f1 == pos_top] <- 0
  fl <- function(dd) countreg_fit(dd, "late_payments_zi", "x1", NULL, model = "nb2", zeroInflated = TRUE,
                                  inflCovs = "x2", inflFactors = "f1")
  f <- fl(d)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "inflate_level_all_zero", TRUE)))
  p <- pos_check(f, d, label = "zinb inflation level")
  expect_false(any(d$f1[p] == pos_top))
  pos_refit(fl, f, d, "zinb inflation level")
})

test_that("zero inflation: the boundary fit's positions are mapped back through the zero-inflated sample", {
  # y_few has fewer zeros than the count model predicts (Y07's data), so pi
  # -> 0 and the fit without inflation is reported, refitted on the rows of
  # the zero-inflated sample; missing values in a variable of the inflation
  # equation only make those rows differ from 1..N
  d <- em_data("count")
  d$y_few <- zi_edge_data(read_zi_edge())$y_few
  d <- pos_na(pos_na(d, "w", 1:5), "x1", 9:10)
  fb <- function(dd) countreg_fit(dd, "y_few", c("x1", "x2"), "f1", exposure = "months_observed", zeroInflated = TRUE,
                                  inflCovs = c("x2", "w"), inflFactors = "f1")
  f <- fb(d)
  expect_true(isTRUE(f$fit$inflation_boundary))
  p <- pos_check(f, d, label = "zip boundary")
  expect_false(any(p %in% c(1:5, 9:10)))
  expect_identical(p, setdiff(seq_len(nrow(d)), c(1:5, 9:10)))
  # the boundary's values are the count model's on those rows
  fc <- countreg_fit(d[p, , drop = FALSE], "y_few", c("x1", "x2"), "f1", exposure = "months_observed")
  expect_equal(f$fitted, fc$fitted, tolerance = 1e-8)
  # a count level all at 0 dropped inside the boundary's own fit
  d$y_few[d$f1 == pos_top] <- 0
  f <- fb(d)
  if (isTRUE(f$fit$inflation_boundary)) {
    p <- pos_check(f, d, label = "zip boundary, count level")
    expect_false(any(d$f1[p] == pos_top))
  }
})

test_that("Tobit, Truncated and Interval Regression: missing values, levels at a limit or open", {
  d <- em_data("tobit")
  d <- pos_na(d, "x1", 1:4)
  ft <- function(dd) limreg_fit(dd, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15)
  dt <- d
  dt$contrib_pct[dt$f1 == pos_top] <- 0
  f <- ft(dt)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_at_limit", TRUE)))
  p <- pos_check(f, dt, label = "tobit")
  expect_false(any(dt$f1[p] == pos_top))
  pos_refit(ft, f, dt, "tobit")
  # interval: the outcome is each row's number, so the rows ride with it
  # (asserted in limreg_fit()); both bounds missing drops the row, and a
  # level whose rows are all open above is dropped
  di <- pos_na(pos_na(d, "contrib_lo", 5:6), "contrib_hi", 5:6)
  di$contrib_hi[di$f1 == pos_top] <- NA
  di$w[7:8] <- c(-1, 0)
  fi <- function(dd) limreg_fit(dd, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "contrib_lo",
                                upperBound = "contrib_hi", seType = "robust", weights = "w")
  f <- fi(di)
  expect_true(any(vapply(f$notes, function(nt) nt$code == "level_open", TRUE)))
  p <- pos_check(f, di, label = "intreg")
  expect_false(any(p %in% 1:8))
  pos_refit(fi, f, di, "intreg")
  dr <- pos_na(em_data("truncated"), "x2", 3:5)
  fr <- function(dd) limreg_fit(dd, "assets_k", c("x1", "x2"), "f1", model = "truncated", lower = 250,
                                seType = "cluster", cluster = "cluster_id")
  dr <- pos_na(dr, "cluster_id", 6)
  f <- fr(dr)
  p <- pos_check(f, dr, label = "truncated")
  expect_false(any(p %in% 3:6))
  pos_refit(fr, f, dr, "truncated")
})

test_that("Panel Regression: the positions sorted with the sample, and the per-row values", {
  d <- em_data("panel")
  d <- pos_na(d, "income_k", 1:3)
  d$year[40] <- NA
  # rows in a shuffled order (a fixed permutation)
  d <- d[order(em_seq01(nrow(d))), ]
  rownames(d) <- NULL
  for (est in c("pooled", "fe", "re", "be", "fd")) {
    fp <- function(dd) panelreg_fit(dd, "savings_pct", "household", "year", c("income_k", "debt_ratio"), "employment",
                                    estimator = est, timeEffects = TRUE)
    f <- fp(d)
    p <- pos_check(f, d, n = nrow(d) - 4L, label = paste("panel", est))
    # sorted by unit and time: each unit's rows together, time increasing
    u <- d$household[p]
    tt <- d$year[p]
    expect_identical(length(rle(u)$values), length(unique(u)))
    expect_true(all(diff(tt)[u[-1] == u[-length(u)]] > 0))
    if (est %in% c("pooled", "fe", "re")) {
      expect_length(f$fitted, length(p))
      expect_length(f$residuals, length(p))
      pos_refit(fp, f, d, paste("panel", est))
    } else {
      expect_null(f$fitted)
      expect_null(f$residuals)
    }
  }
  # pooled against lm(), placed by the data's rows
  f <- panelreg_fit(d, "savings_pct", "household", "year", c("income_k", "debt_ratio"), "employment",
                    estimator = "pooled")
  m <- stats::lm(savings_pct ~ income_k + debt_ratio + employment, data = d[f$positions, ])
  expect_equal(f$fitted, unname(stats::fitted(m)), tolerance = 1e-10)
  expect_equal(f$residuals, unname(stats::residuals(m)), tolerance = 1e-10)
  # weights: a unit with a negative weight and one with a zero weight
  dw <- d
  dw$hh_weight[dw$household == dw$household[1]] <- -1
  dw$hh_weight[dw$household == dw$household[2]] <- 0
  f <- panelreg_fit(dw, "savings_pct", "household", "year", c("income_k", "debt_ratio"), "employment",
                    estimator = "fe", weights = "hh_weight")
  p <- pos_check(f, dw, label = "panel weighted")
  expect_false(any(dw$household[p] %in% dw$household[1:2]))
})
