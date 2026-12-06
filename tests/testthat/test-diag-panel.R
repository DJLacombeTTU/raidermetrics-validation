# test-diag-panel.R
#
# Wooldridge's test for serial correlation (DIAGNOSTICS_SPEC.md, Section 4.4;
# R/panelreg_diag.R) against pipeline 90's committed references under the
# decision rule: Stata's stata_diag_panel.dta (xtserial and the do-file's
# regressions; the judged reference) and the by-hand r_diag_panel.rds, the
# independent R reference (Q-PN1: plm::pwfdtest() is not a reference). The
# balanced and unbalanced panels, a time step of 2, time effects, a product
# and a log term, the simulated AR(1) panel with gaps; every estimator; the
# units rule; the weights blank.

ref90 <- function(file, spec) {
  x <- terms_read_ref(file)
  r <- x[x$spec == spec & x$block == "serial", ]
  stats::setNames(r$value, r$quantity)
}
expect_90 <- function(r, spec) {
  a <- c(rho = r$rho, se = r$se, N = r$n, G = r$units, F = r$stat, df = r$df1, df_r = r$df2, p = r$p)
  for (file in c("stata_diag_panel.dta", "r_diag_panel.rds")) {
    ref <- ref90(file, spec)
    q <- intersect(names(a), names(ref))
    expect_true(all(c("rho", "F", "p") %in% q), label = paste(spec, file, "quantities"))
    pr <- q == "p"
    expect_parity(a[q[!pr]], ref[q[!pr]], paste(spec, file))
    expect_parity(a[q[pr]], ref[q[pr]], paste(spec, file, "p"), p_rule = TRUE)
  }
}
codes_of <- function(notes) vapply(notes, function(nt) nt$code, character(1))
pnl_case <- function(data, dep, unit, time, covs, ...) {
  fit <- panelreg_fit(data, dep, unit, time, covs, ...)
  panelreg_diag_design(fit, data, dep, unit, time, covs, ...)
}
pv <- c("income_k", "debt_ratio")

test_that("Wooldridge's test against pipeline 90 in every spec (Section 4.4; Q-PN1)", {
  bal <- pnl_data("b")
  expect_90(panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv)), "balanced")
  expect_90(panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv,
                                          modelTerms = list("income_k", "debt_ratio", pv))), "product")
  expect_90(panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, timeEffects = TRUE)), "timedummies")
  expect_90(panelreg_diag_serial(pnl_case(pnl_data("u"), "savings_pct", "household", "year", pv)), "unbal")
  bie <- bal[bal$year %% 2 == 0, ]
  db <- pnl_case(bie, "savings_pct", "household", "year", pv)
  expect_identical(db$period, 2)
  expect_90(panelreg_diag_serial(db), "biennial")
  tp <- pnl_read_dta(validation_path("data", "sim_terms_panel.dta"))
  expect_90(panelreg_diag_serial(pnl_case(tp, "y", "id", "t", c("x1", "x2", "income"),
                                          modelTerms = list("x1", "x2", "income", c("x1", "x2")),
                                          transforms = list(income = "log"))), "terms")
  dg <- pnl_read_dta(validation_path("data", "sim_diag_panel.dta"))
  r <- panelreg_diag_serial(pnl_case(dg, "savings_pct", "household", "year", pv))
  expect_90(r, "diag")
})

test_that("the test is the same whatever the estimator and SE type", {
  bal <- pnl_data("b")
  r0 <- panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv))
  for (est in c("pooled", "re", "be", "fd")) {
    r <- panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, estimator = est))
    expect_identical(r, r0, label = est)
  }
  expect_identical(panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, seType = "model")), r0)
  # under Between, time effects are off, as the analysis turns them off
  rt <- panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, timeEffects = TRUE))
  expect_identical(panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, estimator = "be", timeEffects = TRUE)), r0)
  expect_false(identical(rt$stat, r0$stat))
})

test_that("the units rule: units without three consecutive times drop out, fewer than two blank (D10)", {
  dg <- pnl_read_dta(validation_path("data", "sim_diag_panel.dta"))
  r <- panelreg_diag_serial(pnl_case(dg, "savings_pct", "household", "year", pv))
  # every unit of the simulated panel has three consecutive times
  expect_length(r$notes, 0)
  # two periods: no unit has three consecutive times
  bal <- pnl_data("b")
  two <- bal[bal$year %in% c(2019, 2020), ]
  r2 <- panelreg_diag_serial(pnl_case(two, "savings_pct", "household", "year", pv))
  expect_true(is.na(r2$stat) && is.na(r2$p))
  expect_identical(codes_of(r2$notes), "serial_few_units")
  expect_identical(r2$notes[[1]]$data, list(units = 0L, left_out = length(unique(two$household)), blank = TRUE))
  # units with only two consecutive times drop out, with a note
  keep <- !(bal$household %in% 1:10 & bal$year > 2020)
  r3 <- panelreg_diag_serial(pnl_case(bal[keep, ], "savings_pct", "household", "year", pv))
  expect_false(is.na(r3$stat))
  expect_identical(codes_of(r3$notes), "serial_few_units")
  expect_identical(r3$notes[[1]]$data$left_out, 10L)
  expect_false(r3$notes[[1]]$data$blank)
  expect_identical(r3$units, length(unique(bal$household)) - 10L)
})

test_that("probability weights blank the test (Q-PN1)", {
  bal <- pnl_data("b")
  rw <- panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, weights = "hh_weight"))
  expect_true(is.na(rw$stat))
  expect_identical(codes_of(rw$notes), "diag_weights")
})

test_that("an exact fit blanks the test with diag_exact_fit, as the residual-based tests (D03; V6)", {
  # Section 13, D03: under an exact fit the residual-based tests are blank
  # with diag_exact_fit beside 1.0.0's exact_fit. Wooldridge's first-
  # difference residuals are then zero up to rounding (N1's criterion, the
  # panel estimators' rss <= 1e-24 tss); before V6 the test was computed
  # from that rounding
  bal <- pnl_data("b")
  bal$savings_pct <- 1 + bal$income_k + 2 * bal$debt_ratio
  for (est in c("fe", "pooled", "re", "be", "fd")) {
    s <- panelreg_diag_serial(pnl_case(bal, "savings_pct", "household", "year", pv, estimator = est))
    expect_true(is.na(s$stat) && is.na(s$p), label = est)
    expect_identical(codes_of(s$notes), "diag_exact_fit", label = est)
  }
  # nearly exact is not exact: the test is computed
  near <- pnl_data("b")
  near$savings_pct <- 1 + near$income_k + 2 * near$debt_ratio + 1e-3 * sin(seq_len(nrow(near)))
  s <- panelreg_diag_serial(pnl_case(near, "savings_pct", "household", "year", pv))
  expect_true(is.finite(s$stat))
  expect_length(s$notes, 0)
})
