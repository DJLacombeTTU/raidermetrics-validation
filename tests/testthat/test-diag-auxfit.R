# test-diag-auxfit.R
#
# The auxiliary-fit audit extended to 1.2.0's tests (DIAGNOSTICS_SPEC.md,
# Section 12; standing rule 9): the link test's refit, the heteroskedastic
# fit, a bootstrap replicate and the units of Wooldridge's test, each made
# to fail by a mock. Each failure blanks only its own row, with its code;
# the analysis's fit and the other tests are unchanged.

codes_of <- function(notes) vapply(notes, function(nt) nt$code, character(1))
aux_read <- function(name) {
  d <- haven::read_dta(validation_path("data", paste0(name, ".dta")))
  labs <- sort(attr(d$f1, "labels"))
  d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
  as.data.frame(haven::zap_labels(d))
}
c2 <- c("x1", "x2")

test_that("a link-test refit that is rejected, errs or leaves out a column blanks the link test only (link_fit_failed)", {
  b <- aux_read("sim_binary")
  fit <- binreg_fit(b, "ybin", c2, "f1", eventLevel = "1")
  fit0 <- fit
  dd <- binreg_diag_design(fit, b, "ybin", c2, "f1", eventLevel = "1")
  roc <- binreg_diag_roc(dd)
  hl <- binreg_diag_hl(dd)
  good <- binreg_diag_link(dd)
  expect_length(good$notes, 0)
  mocks <- list(
    rejected = function(df) rm_reject("separation_combination", n = 1L),
    error = function(df) stop("the refit failed"),
    omitted = function(df) {
      f <- binreg_fit(df, "y", "_hat", eventLevel = "1")
      f$coefs <- rbind(f$coefs, transform(f$coefs[2, ], key = term_key_cov("_hatsq"), estimate = NA_real_, se = NA_real_,
                                          omitted = TRUE))
      f
    })
  for (nm in names(mocks)) {
    l <- binreg_diag_link(dd, refit = mocks[[nm]])
    expect_true(all(is.na(l$rows$estimate)) && all(is.na(l$rows$se)), label = nm)
    expect_identical(codes_of(l$notes), "link_fit_failed")
  }
  # the other tests and the fit are untouched
  expect_identical(binreg_diag_roc(dd), roc)
  expect_identical(binreg_diag_hl(dd), hl)
  expect_identical(binreg_diag_link(dd), good)
  expect_identical(fit, fit0)
  # the same rule in the Tobit family
  tb <- aux_read("sim_tobit")
  ft <- limreg_fit(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, marginStats = character(0))
  dt <- limreg_diag_design(ft, tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15)
  lt <- limreg_diag_link(dt, refit = function(df) rm_reject("not_converged", iterations = 300L, status = "max_iter"))
  expect_identical(codes_of(lt$notes), "link_fit_failed")
  expect_false(is.na(limreg_diag_het(dt)$stat))
})

test_that("a heteroskedastic fit that does not converge or errs blanks that test only (het_fit_failed; D09)", {
  tb <- aux_read("sim_tobit")
  ft <- limreg_fit(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, marginStats = character(0))
  ft0 <- ft
  dd <- limreg_diag_design(ft, tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15)
  cm <- limreg_diag_cm(dd, reps = 49L)
  link <- limreg_diag_link(dd)
  for (mock in list(function(start) list(status = "max_iter", theta = start, Hinv = NULL),
                    function(start) list(status = "singular", theta = start, Hinv = NULL),
                    function(start) stop("no maximum"))) {
    h <- limreg_diag_het(dd, fit_het = mock)
    expect_true(is.na(h$stat) && is.na(h$df) && is.na(h$p))
    expect_identical(codes_of(h$notes), "het_fit_failed")
  }
  expect_identical(limreg_diag_cm(dd, reps = 49L), cm)
  expect_identical(limreg_diag_link(dd), link)
  expect_identical(ft, ft0)
  # robust SEs: the Wald form blanks the same way
  fr <- limreg_fit(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, seType = "robust", marginStats = character(0))
  dr <- limreg_diag_design(fr, tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, seType = "robust")
  hr <- limreg_diag_het(dr, fit_het = function(start) list(status = "no_ascent", theta = start, Hinv = NULL))
  expect_identical(hr$test, "wald")
  expect_identical(codes_of(hr$notes), "het_fit_failed")
})

test_that("bootstrap replicates that fail are counted; above 5% the p-value is blank (cm_failures; V0-F; D08)", {
  RNGkind("default", "default", "default")
  tb <- aux_read("sim_tobit")
  ft <- limreg_fit(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, marginStats = character(0))
  dd <- limreg_diag_design(ft, tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15)
  full <- limreg_diag_cm(dd, reps = 99L)
  het <- limreg_diag_het(dd)
  # 3 of 99 fail (3.0%): counted, the p-value shown from the 96 left
  m3 <- limreg_diag_cm(dd, reps = 99L, refit = function(dd, rows, r) if (r %% 25 == 0) NULL else limreg_cm_refit(dd, rows))
  expect_identical(c(m3$failures, m3$B_ok), c(3L, 96L))
  expect_false(is.na(m3$p))
  expect_identical(m3$p, (1 + m3$exceed) / (m3$B_ok + 1))
  expect_identical(codes_of(m3$notes), "cm_failures")
  expect_identical(m3$notes[[1]]$data, list(k = 3L, B = 99L, blank = FALSE))
  expect_identical(m3$stat, full$stat)
  # 9 of 99 fail (9.1%): the p-value is blank, the statistic shown
  m9 <- limreg_diag_cm(dd, reps = 99L, refit = function(dd, rows, r) if (r %% 11 == 0) NULL else limreg_cm_refit(dd, rows))
  expect_identical(m9$failures, 9L)
  expect_true(is.na(m9$p))
  expect_identical(m9$stat, full$stat)
  expect_identical(m9$notes[[1]]$data, list(k = 9L, B = 99L, blank = TRUE))
  # a replicate's error counts as a failure, not as the analysis's
  me <- limreg_diag_cm(dd, reps = 99L, refit = function(dd, rows, r) if (r == 5) NULL else limreg_cm_refit(dd, rows))
  expect_identical(me$failures, 1L)
  expect_identical(limreg_diag_het(dd), het)
  expect_identical(limreg_diag_cm(dd, reps = 99L), full)
})

test_that("Wooldridge's test with fewer than two usable units blanks its row only (serial_few_units; D10)", {
  bal <- pnl_data("b")
  pv <- c("income_k", "debt_ratio")
  fit <- panelreg_fit(bal, "savings_pct", "household", "year", pv)
  fit0 <- fit
  dd <- panelreg_diag_design(fit, bal, "savings_pct", "household", "year", pv)
  full <- panelreg_diag_serial(dd)
  # the mock keeps one unit's pairs only
  N <- length(dd$y)
  pr <- c(FALSE, dd$u[-1] == dd$u[-N]) & dd$u == 1
  r <- panelreg_diag_serial(dd, pairs = pr)
  expect_true(is.na(r$stat) && is.na(r$p))
  expect_identical(codes_of(r$notes), "serial_few_units")
  expect_true(r$notes[[1]]$data$blank)
  expect_identical(r$notes[[1]]$data$units, 1L)
  # no pairs at all
  r0 <- panelreg_diag_serial(dd, pairs = rep(FALSE, N))
  expect_identical(r0$notes[[1]]$data$units, 0L)
  expect_identical(panelreg_diag_serial(dd), full)
  expect_identical(fit, fit0)
})

test_that("every analysis's link-test refit that fails blanks only its link test (link_fit_failed; V6's audit)", {
  # A refit that is rejected, errs, leaves out _hatsq or has no SE, for each
  # refit path of Section 4.6 not mocked above: Fractional, Poisson and NB2,
  # Ordered, truncated and interval regression. Each blanks the link test
  # with link_fit_failed; the design, the fit and the link test without the
  # mock are unchanged.
  fake <- function(se2, omitted2) function(df) {
    list(coefs = data.frame(key = term_key_cov(c("_hat", "_hatsq")), estimate = c(1, 0.1), se = c(0.1, se2), z = c(10, 1),
                            p = c(0.01, 0.3), omitted = c(FALSE, omitted2), stringsAsFactors = FALSE))
  }
  mocks <- list(rejected = function(df) rm_reject("not_converged", iterations = 300L, status = "max_iter"),
                error = function(df) stop("the refit failed"),
                omitted = fake(NA_real_, TRUE),
                no_se = fake(NA_real_, FALSE))
  check <- function(label, fit, dd, link_fun) {
    fit0 <- fit
    dd0 <- dd
    good <- link_fun(dd)
    expect_length(good$notes, 0)
    expect_true(all(is.finite(good$rows$estimate)), label = paste(label, "the link test without a mock"))
    for (nm in names(mocks)) {
      l <- link_fun(dd, refit = mocks[[nm]])
      expect_true(all(is.na(l$rows$estimate)) && all(is.na(l$rows$se)), label = paste(label, nm))
      expect_identical(codes_of(l$notes), "link_fit_failed", label = paste(label, nm))
    }
    expect_identical(link_fun(dd), good, label = paste(label, "unchanged after the mocks"))
    expect_identical(dd, dd0, label = paste(label, "design unchanged"))
    expect_identical(fit, fit0, label = paste(label, "fit unchanged"))
  }
  fr <- aux_read("sim_fractional")
  ff <- fracreg_fit(fr, "stock_share", c2, "f1")
  check("fractional", ff, fracreg_diag_design(ff, fr, "stock_share", c2, "f1"), fracreg_diag_link)
  cn <- aux_read("sim_count")
  for (m in c("poisson", "nb2")) {
    fc <- countreg_fit(cn, "late_payments", c2, "f1", model = m, exposure = "months_observed")
    check(m, fc, countreg_diag_design(fc, cn, "late_payments", c2, "f1", model = m, exposure = "months_observed"), countreg_diag_link)
  }
  od <- aux_read("sim_ordinal")
  fo <- ordreg_fit(od, "y_ord", c2, "f1")
  check("ordered", fo, ordreg_diag_design(fo, od, "y_ord", c2, "f1"), ordreg_diag_link)
  tr <- aux_read("sim_truncated")
  ftr <- limreg_fit(tr, "assets_k", c2, "f1", model = "truncated", lower = 250, marginStats = character(0))
  check("truncated", ftr, limreg_diag_design(ftr, tr, "assets_k", c2, "f1", model = "truncated", lower = 250), limreg_diag_link)
  tb <- aux_read("sim_tobit")
  fi <- limreg_fit(tb, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi",
                   marginStats = character(0))
  check("interval", fi, limreg_diag_design(fi, tb, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo",
                                           upperBound = "contrib_hi"), limreg_diag_link)
})
