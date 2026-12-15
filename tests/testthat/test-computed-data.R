# test-computed-data.R
#
# 1.5.1 (MANUAL_SPEC.md Section 35; the owner's decisions 2 and 3 of
# 2026-12-12; R/tolerance.R): a value computed in floating point that lands
# a unit in the last place away from a whole number, from another value or
# from a limit gives the result of the exact data. One test per decision of
# R10b's table (jamovi_dev/reports/2026-12-12_2119_R10b.md, Part 3.1), each
# built from R10b's verify.R and natural.R cases: the analysis run on the
# computed data against the same analysis on the exact data, with the same
# structure line for line and every number within 1e-12
# (helper-computed-data.R). Before 1.5.1 each computed case gave another
# result: an uncoded R error, a rejection, a Notice, another category or
# another statistic (Section 35.3 gives each one's before and after).

test_that("tier 1: whole and equal within 1e-9 x max(1, |value|), and the snapped value used", {
  expect_identical(rm_tol, 1e-9)
  expect_true(rm_near(29.000000000000004, 29))
  expect_true(rm_near(2e9 + 1, 2e9))            # 1 within 1e-9 x 2e9
  expect_false(rm_near(2e9 + 3, 2e9))
  expect_true(rm_near(1e-10, 0))                # the scale is at least 1
  expect_false(rm_near(2e-9, 0))
  expect_false(rm_near(NA_real_, 0))
  expect_false(rm_near(Inf, Inf))
  expect_identical(rm_snap_whole(c(29.000000000000004, 2.5, NA, 3 - 1e-12, -1e-17)), c(29, 2.5, NA, 3, 0))
  expect_identical(rm_snap_whole(c(2020 + 1e-7, 3 + 1e-10), scale = 1), c(2020 + 1e-7, 3))
})

test_that("tier 2: boundaries within 64 eps x max(1, |boundary|, max |x|); genuine values near a boundary used as given", {
  expect_identical(rm_tol_boundary, 64 * .Machine$double.eps)
  # Fractional: -5.6e-17 and 1 - 1 ulp snapped; 1.667e-10 (sim_fractional, row 1801) left alone
  y <- c(-5.551115123125783e-17, 1.6669616101142401e-10, 0.5, 1 - 2^-53, 1 + 2^-52)
  expect_identical(rm_snap_boundary(rm_snap_boundary(y, 0), 1), c(0, 1.6669616101142401e-10, 0.5, 1, 1))
  expect_identical(fracreg_outcome(y, "y")$y, c(0, 1.6669616101142401e-10, 0.5, 1, 1))
  # Tobit and truncated: +5.6e-17 above a limit of 0 snapped; the scale grows with the data
  expect_identical(limreg_limit_y(c(5.551115123125783e-17, 3, 15), c(lower = 0, upper = 15)), c(0, 3, 15))
  expect_identical(limreg_limit_y(c(250 + 2^-44, 300, 872), c(lower = 250, upper = Inf)), c(250, 300, 872))
  expect_identical(limreg_limit_y(c(250 + 1e-9, 300), c(lower = 250, upper = Inf)), c(250 + 1e-9, 300))
  # the log's domain: 5.6e-17 is 0, a genuine 1e-10 is not
  expect_identical(rm_snap_boundary(c(5.551115123125783e-17, 1e-10, 5), 0), c(0, 1e-10, 5))
  expect_identical(rm_snap_boundary(c(NA, Inf, 1e-16), 0), c(NA, Inf, 0))
})

# R10b row 4 (case C3): the panel time
test_that("panel times an ulp off whole numbers give the integer times' results (R10b row 4)", {
  pd <- cd_bundled("sim_panel")
  pt <- pd
  pt$t <- pt$year - 2019L
  ptc <- pt
  half <- as.integer(ptc$household) %% 2 == 0
  ptc$t[half] <- (ptc$t[half] * 0.1) * 10
  expect_gt(sum(ptc$t != pt$t), 0)
  o <- list(dep = "savings_pct", unit = "household", time = "t", covs = c("income_k", "debt_ratio"), factors = "employment",
            estimator = "fe", timeEffects = TRUE, serialTest = TRUE)
  expect_cd_same(cd_run(panelreg, ptc, o), cd_run(panelreg, pt, o), "fe, time effects")
  o2 <- modifyList(o, list(estimator = "fd", timeEffects = FALSE))
  expect_cd_same(cd_run(panelreg, ptc, o2), cd_run(panelreg, pt, o2), "fd")
  o3 <- modifyList(o, list(marginsPlot = TRUE, mpVar = "income_k", mpTable = TRUE))
  expect_cd_same(cd_run(panelreg, ptc, o3), cd_run(panelreg, pt, o3), "fe, margins plot")
  # a duplicate unit-time pair, one copy an ulp off: the coded duplicate
  pdup <- pt
  pdup$t[3] <- pdup$t[2]
  pdupc <- pdup
  pdupc$t[3] <- cd_ulp(as.double(pdupc$t[3]), 1)
  e <- cd_run(panelreg, pdup, o)
  expect_match(e$struct[1], "^STOP:")
  expect_cd_same(cd_run(panelreg, pdupc, o), e, "duplicate")
})

# R10b row 5 (case C6): Wooldridge's test for serial correlation
test_that("a computed time-invariant covariate gives the exact covariate's serial-correlation test (R10b row 5)", {
  pd <- cd_bundled("sim_panel")
  tt <- pd$year - 2019
  ex <- pd
  ex$educ_dec <- pd$educ_yrs / 10
  cp <- pd
  cp$educ_dec <- (pd$educ_yrs + 0.1 * tt) / 10 - 0.01 * tt
  expect_gt(sum(cp$educ_dec != ex$educ_dec), 0)
  o <- list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio", "educ_dec"), serialTest = TRUE)
  expect_cd_same(cd_run(panelreg, cp, o), cd_run(panelreg, ex, o), "fe, serial test")
  expect_cd_same(cd_run(panelreg, cp, modifyList(o, list(estimator = "re"))), cd_run(panelreg, ex, modifyList(o, list(estimator = "re"))),
                 "re, serial test")
})

# R10b row 6 (case N3): the count outcome
test_that("a count rebuilt from a rate gives the exact count's results (R10b row 6)", {
  cd <- cd_bundled("sim_count")
  rb <- cd
  rb$late_payments <- (cd$late_payments / cd$months_observed) * cd$months_observed
  rb$late_payments_zi <- (cd$late_payments_zi / cd$months_observed) * cd$months_observed
  expect_gt(sum(rb$late_payments != floor(rb$late_payments)), 0)
  expect_gt(sum(rb$late_payments_zi != floor(rb$late_payments_zi)), 0)
  p <- list(dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed", freqTable = TRUE)
  expect_cd_same(cd_run(poissonreg, rb, p), cd_run(poissonreg, cd, p), "Poisson")
  z <- list(dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed", zeroInflated = TRUE,
            inflCovs = "x2", inflFactors = "f1")
  expect_cd_same(cd_run(poissonreg, rb, z), cd_run(poissonreg, cd, z), "zero-inflated Poisson")
  n <- list(dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  expect_cd_same(cd_run(nbreg, rb, n), cd_run(nbreg, cd, n), "negative binomial")
  expect_cd_same(cd_run(nbreg, rb, modifyList(z, list(ziScore = FALSE))), cd_run(nbreg, cd, modifyList(z, list(ziScore = FALSE))),
                 "zero-inflated negative binomial")
  # a count of 0 computed as -5.6e-17 is 0, not a negative count
  ng <- cd
  ng$late_payments <- as.double(ng$late_payments)
  ng$late_payments[which(ng$late_payments == 0)[1]] <- (0.3 - 0.1) - 0.2
  expect_cd_same(cd_run(poissonreg, ng, p), cd_run(poissonreg, cd, p), "Poisson, a computed 0")
})

# R10b row 7 (case C4): the interval bounds
test_that("computed point bounds, and bounds inverted by an ulp, are one point (R10b row 7)", {
  td <- cd_bundled("sim_tobit")
  iv <- td
  iv$lo <- as.double(td$contrib_lo)
  iv$hi <- as.double(td$contrib_hi)
  pts <- which(!is.na(iv$hi))[1:5]
  iv$hi[pts] <- iv$lo[pts] <- c(0.3, 0.6, 1.1, 2.3, 4.7)
  ivc <- iv
  ivc$hi[pts] <- c(0.1 + 0.2, 0.3 * 2, 0.1 * 11, 2.3 * 1, 4.7 * 1)
  expect_gt(sum(ivc$hi[pts] != ivc$lo[pts]), 0)
  o <- list(lowerBound = "lo", upperBound = "hi", covs = c("x1", "x2"), factors = "f1")
  expect_cd_same(cd_run(intreg, ivc, o), cd_run(intreg, iv, o), "computed point bounds")
  ivd <- iv
  ivd$hi[pts[1]] <- cd_ulp(ivd$lo[pts[1]], -1)
  expect_cd_same(cd_run(intreg, ivd, o), cd_run(intreg, iv, o), "upper bound an ulp below the lower")
  # bounds inverted by more than the tolerance are still bounds_order
  ive <- iv
  ive$hi[pts[1]] <- ive$lo[pts[1]] - 1e-6
  expect_match(cd_run(intreg, ive, o)$struct[1], "^STOP:")
})

# R10b row 8: a numeric ordered (and multinomial) outcome
test_that("a numeric outcome with a value an ulp off a whole number has the exact outcome's categories (R10b row 8)", {
  od <- cd_bundled("sim_ordinal")
  ox <- od
  ox$y_ord <- as.double(od$y_ord)
  oc <- ox
  oc$y_ord[which(oc$y_ord == 3)[1]] <- cd_ulp(3, 1)
  o <- list(dep = "y_ord", covs = c("x1", "x2"), factors = "f1")
  expect_cd_same(cd_run(ordreg, oc, o), cd_run(ordreg, ox, o), "ordered")
  om <- c(o, list(baseLevel = NULL))
  expect_cd_same(cd_run(mnreg, oc, om), cd_run(mnreg, ox, om), "multinomial")
  expect_identical(ordreg_outcome(c(1, 2, cd_ulp(3, 1), 3, 4), "y")$labels, c("1", "2", "3", "4"))
  expect_identical(mnreg_outcome(c(1, 2, cd_ulp(3, 1), 3, 4), "y")$labels, c("1", "2", "3", "4"))
})

# R10b row 10: Fractional's 0 and 1
test_that("a share computed an ulp outside or inside 0 and 1 is 0 or 1 (R10b row 10)", {
  fd <- cd_bundled("sim_fractional")
  o <- list(dep = "stock_share", covs = c("x1", "x2"), factors = "f1")
  ex <- cd_run(fracreg, fd, o)
  i1 <- which(fd$stock_share == 1)[1]
  i0 <- which(fd$stock_share == 0)[1]
  for (v in list(list(i1, cd_ulp(1, 1)), list(i1, cd_ulp(1, -1)), list(i0, (0.3 - 0.1) - 0.2), list(i0, (0.1 + 0.2) - 0.3))) {
    fc <- fd
    fc$stock_share[v[[1]]] <- v[[2]]
    expect_cd_same(cd_run(fracreg, fc, o), ex, sprintf("share %.17g", v[[2]]))
  }
})

# R10b row 11: Tobit's limits
test_that("an outcome computed within the tolerance of a Tobit limit is censored there (R10b row 11)", {
  td <- cd_bundled("sim_tobit")
  o <- list(dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE, lower = 0, upperOn = TRUE, upper = 15)
  ex <- cd_run(tobitreg, td, o)
  i0 <- which(td$contrib_pct == 0)[1]
  i15 <- which(td$contrib_pct == 15)[1]
  for (v in list(list(i0, (0.3 - 0.1) - 0.2), list(i0, (0.1 + 0.2) - 0.3), list(i15, cd_ulp(15, 1)), list(i15, cd_ulp(15, -1)))) {
    tc <- td
    tc$contrib_pct[v[[1]]] <- v[[2]]
    expect_cd_same(cd_run(tobitreg, tc, o), ex, sprintf("outcome %.17g", v[[2]]))
  }
  # the diagnostics rebuild the same sample
  od <- modifyList(o, list(hetTest = TRUE, linkTest = TRUE))
  tc <- td
  tc$contrib_pct[i0] <- (0.1 + 0.2) - 0.3
  expect_cd_same(cd_run(tobitreg, tc, od), cd_run(tobitreg, td, od), "diagnostics")
})

# R10b row 11, extended to Truncated Regression (the owner, 2026-12-12)
test_that("an outcome computed within the tolerance of a truncation point is at it, as the exact value (R10b row 11)", {
  tr <- cd_bundled("sim_truncated")
  o <- list(dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE, lower = 250)
  # the bundled data, and a value 1e-9 above the point (outside the tolerance): results
  ok <- cd_run(truncatedreg, tr, o)
  expect_false(grepl("^STOP:", ok$struct[1]))
  tg <- tr
  tg$assets_k[1] <- 250 + 1e-9
  expect_false(grepl("^STOP:", cd_run(truncatedreg, tg, o)$struct[1]))
  # a value at the point is rejected (dep_beyond_truncation); one an ulp above it, the same
  ex <- tr
  ex$assets_k[1] <- 250
  e <- cd_run(truncatedreg, ex, o)
  expect_match(e$struct[1], "^STOP:")
  tc <- tr
  tc$assets_k[1] <- cd_ulp(250, 1)
  expect_cd_same(cd_run(truncatedreg, tc, o), e, "an ulp above 250")
  # a truncation point of 0: +5.6e-17 above it is at it
  sh <- tr
  sh$assets_k <- tr$assets_k - 250
  o0 <- modifyList(o, list(lower = 0))
  ex0 <- sh
  ex0$assets_k[1] <- 0
  e0 <- cd_run(truncatedreg, ex0, o0)
  expect_match(e0$struct[1], "^STOP:")
  tc0 <- sh
  tc0$assets_k[1] <- (0.1 + 0.2) - 0.3
  expect_cd_same(cd_run(truncatedreg, tc0, o0), e0, "+5.6e-17 above 0")
})

# R10b row 17: the log's domain at 0
test_that("a value computed within the tolerance of 0 is 0 in a log's domain (R10b row 17)", {
  sd <- cd_bundled("sim_ols")
  ex <- sd
  ex$w[1] <- 0
  cp <- sd
  cp$w[1] <- (0.1 + 0.2) - 0.3
  o <- list(dep = "y", covs = c("x1", "x2", "w"), factors = "f1", transforms = list(list(var = "w", fn = "log")))
  e <- cd_run(ols, ex, o)
  expect_match(e$struct[1], "^STOP:")
  expect_cd_same(cd_run(ols, cp, o), e, "log covariate")
  o2 <- list(dep = "w", covs = c("x1", "x2"), factors = "f1", depTransform = "log")
  e2 <- cd_run(ols, ex, o2)
  expect_match(e2$struct[1], "^STOP:")
  expect_cd_same(cd_run(ols, cp, o2), e2, "log outcome")
  # a genuine positive value of 1e-10 is used as given: no rejection, and its
  # log enters the fit
  gv <- sd
  gv$w[1] <- 1e-10
  g <- cd_run(ols, gv, o)
  expect_false(grepl("^STOP:", g$struct[1]))
  f <- ols_fit(gv, "y", c("x1", "x2", "w"), "f1", transforms = list(w = "log"))
  f1 <- ols_fit(sd, "y", c("x1", "x2", "w"), "f1", transforms = list(w = "log"))
  expect_false(isTRUE(all.equal(f$coefs$estimate, f1$coefs$estimate)))
  expect_false(grepl("^STOP:", cd_run(ols, gv, o2)$struct[1]))
})

# R10b row 16: the panel weights within a unit
test_that("weights computed so that they differ within a unit in their last bits are the unit's weight (R10b row 16)", {
  pd <- cd_bundled("sim_panel")
  tt <- pd$year - 2019
  cp <- pd
  cp$hh_weight <- (pd$hh_weight + 0.1 * tt) - 0.1 * tt
  expect_gt(sum(cp$hh_weight != pd$hh_weight), 0)
  o <- list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"), factors = "employment",
            weights = "hh_weight")
  expect_cd_same(cd_run(panelreg, cp, o), cd_run(panelreg, pd, o), "fe, weighted")
  o2 <- modifyList(o, list(marginsPlot = TRUE, mpVar = "income_k", mpTable = TRUE))
  expect_cd_same(cd_run(panelreg, cp, o2), cd_run(panelreg, pd, o2), "fe, weighted, margins plot")
})

# R10b row 18: a numeric bracket code
test_that("a numeric bracket code computed an ulp off a whole number is that code (R10b row 18)", {
  td <- cd_bundled("sim_tobit")
  ex <- td
  ex$band <- as.double(int_band_code(td))
  cp <- ex
  half <- seq_len(nrow(ex)) %% 2 == 0
  cp$band[half] <- (ex$band[half] * 0.1) * 10   # 3 and 6 an ulp off, in half the rows only
  expect_gt(sum(cp$band != ex$band), 0)
  o <- list(boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE,
            covs = c("x1", "x2"), factors = "f1")
  e <- cd_run(intreg, ex, o)
  expect_false(grepl("^STOP:", e$struct[1]))
  expect_cd_same(cd_run(intreg, cp, o), e, "brackets")
})

# Decision 4 (R10b, F5): the round trip's comparison reads a text column's
# numbers as numbers, and its other text exactly
test_that("syntax_table_diff() compares the numbers of a text column as numbers, and its text exactly", {
  a <- data.frame(term = c("x1", "educ_yrs", "x2"), est = c("0.705473970731705", "omitted", "1"), stringsAsFactors = FALSE)
  b <- a
  b$est[1] <- "0.705473970731704"
  d <- syntax_table_diff(b, a)
  expect_gt(d, 0)
  expect_lte(d, 1e-12)
  b2 <- a
  b2$est[3] <- "1.0"
  expect_identical(syntax_table_diff(b2, a), 0)
  b3 <- a
  b3$est[2] <- "0.5"
  expect_identical(syntax_table_diff(b3, a), Inf)
  b4 <- a
  b4$term[1] <- "x9"
  expect_identical(syntax_table_diff(b4, a), Inf)
  b5 <- a
  b5$est[1] <- NA
  expect_identical(syntax_table_diff(b5, a), Inf)
  b6 <- a
  b6$est[1] <- "0.7055"
  expect_gt(syntax_table_diff(b6, a), 1e-12)
})
