# test-limreg-interval-brackets.R
#
# Bracket mode (TOBIT_SPEC.md, I1-D13; Section 5, test I-12): a code built
# from sim_tobit's contrib_lo and contrib_hi with the cut points 0, 3, 6, 10,
# 15 and both ends open (the six bands) gives the two-variable fit exactly,
# and so the committed band references, under every SE and weight case; the
# rejections (cuts_not_numeric, cuts_not_increasing, cuts_too_few,
# brackets_mismatch); the text-order WARNING; both ends closed; the top open
# only; rows with a missing code; the Brackets table; a jamovi integer
# variable with labels.

d <- int_data("band")
d$band <- int_band_code(d)
cuts <- "0, 3, 6, 10, 15"
bfit <- function(data, case = "oim", code = "band", cut = cuts, low = TRUE, high = TRUE, ...) {
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  limreg_fit(data, NULL, c("x1", "x2"), "f1", model = "interval", bracketCode = code, cutPoints = cut, bracketLowOpen = low,
             bracketHighOpen = high, seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (grepl("pw_", case)) "w",
             marginStats = character(0), ...)
}
codes <- function(f) vapply(f$notes, `[[`, "", "code")

test_that("the bracket-mode fit equals the two-variable fit and the band references exactly, under every SE and weight case", {
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    fb <- bfit(d, cs)
    fv <- int_fit(d, cs, marginStats = character(0))
    expect_identical(fb$fit$mode, "brackets")
    expect_identical(fb$coefs, fv$coefs)
    expect_identical(fb$scale, fv$scale)
    expect_identical(fb$vcov, fv$vcov)
    expect_identical(fb$fit$ll, fv$fit$ll)
    expect_identical(fb$summary, fv$summary)
    r <- read_int_r("band", cs)
    for (q in c("b", "se")) expect_parity(int_est(fb, q), setNames(r$coef[[q]], r$coef$term), paste("brackets", cs, q))
    expect_parity_vcov(int_est_vcov(fb$vcov), fr_ref_vcov(r$V), paste("brackets", cs, "V"))
    tab <- fb$brackets
    expect_identical(tab$code, as.character(1:6))
    expect_identical(tab$lower, c(NA, 0, 3, 6, 10, 15))
    expect_identical(tab$upper, c(0, 3, 6, 10, 15, NA))
    expect_identical(tab$n, as.integer(table(factor(d$band, levels = 1:6))))
    expect_equal(sum(tab$percent), 100)
    if (grepl("pw_", cs)) expect_equal(tab$w_percent, as.vector(100 * tapply(d$w, d$band, sum) / sum(d$w)), tolerance = 1e-12)
    else expect_true(all(is.na(tab$w_percent)))
  }
})

test_that("the cut points are checked, and the levels must match the brackets", {
  err <- expect_reject(bfit(d, cut = "0, x, 6, 10, 15"), "cuts_not_numeric")
  expect_identical(err$data$text, "x")
  expect_reject(bfit(d, cut = "0, 6, 3, 10, 15"), "cuts_not_increasing")
  expect_reject(bfit(d, cut = "0, 3, 3, 10, 15"), "cuts_not_increasing")
  expect_reject(bfit(d, cut = "5"), "cuts_too_few")
  expect_reject(bfit(d, cut = ""), "cuts_too_few")
  expect_identical(raidermetrics:::limreg_parse_cuts(" 0,3 ,6, 10,15 "), c(0, 3, 6, 10, 15))
  expect_identical(raidermetrics:::limreg_parse_cuts(c(0, 3, 6)), c(0, 3, 6))
  d99 <- d
  d99$band[1] <- 99
  err <- expect_reject(bfit(d99), "brackets_mismatch")
  expect_identical(err$data$levels, c(as.character(1:6), "99"))
  expect_identical(c(err$data$k, err$data$m), c(7L, 6L))
  # 99 set as missing: the fit, one row fewer
  d99$band[1] <- NA
  f <- bfit(d99)
  expect_identical(f$fit$n, 1999L)
  expect_identical(f$notes[[match("rows_dropped", codes(f))]]$data$n, 1L)
})

test_that("a text code warns about the order of its levels, and gives the right fit once the levels are in order", {
  labels <- c("none", "0 to 3", "3 to 6", "6 to 10", "10 to 15", "at the limit")
  d$band_text <- labels[d$band]
  f <- bfit(d, code = "band_text")
  expect_true("bracket_text_order" %in% codes(f))
  expect_identical(f$brackets$code, sort(labels))
  expect_false(isTRUE(all.equal(f$coefs$estimate, bfit(d)$coefs$estimate)))
  d$band_text <- factor(d$band_text, levels = labels)
  f <- bfit(d, code = "band_text")
  expect_true("bracket_text_order" %in% codes(f))
  expect_identical(f$brackets$code, labels)
  expect_identical(f$coefs, bfit(d)$coefs)
})

test_that("a jamovi integer variable keeps its labels, ordered by value, with no warning", {
  labels <- c("none", "0 to 3", "3 to 6", "6 to 10", "10 to 15", "at the limit")
  x <- factor(labels[d$band], levels = labels)
  attr(x, "values") <- 1:6
  d$band_int <- x
  f <- bfit(d, code = "band_int")
  expect_false("bracket_text_order" %in% codes(f))
  expect_identical(f$brackets$code, as.character(1:6))
  expect_identical(f$brackets$label, labels)
  expect_identical(f$coefs, bfit(d)$coefs)
})

test_that("both ends closed, and the top open only", {
  inner <- d[d$band %in% 2:5, ]
  inner$code <- inner$band - 1L
  f <- bfit(inner, code = "code", low = FALSE, high = FALSE)
  expect_identical(nrow(f$brackets), 4L)
  expect_identical(f$coefs, int_fit(inner, "oim", marginStats = character(0))$coefs)
  top <- d[d$band %in% 2:6, ]
  top$code <- top$band - 1L
  f <- bfit(top, code = "code", low = FALSE, high = TRUE)
  expect_identical(f$brackets$upper, c(3, 6, 10, 15, NA))
  expect_identical(f$coefs, int_fit(top, "oim", marginStats = character(0))$coefs)
  err <- expect_reject(bfit(top, code = "code", low = TRUE, high = TRUE), "brackets_mismatch")
  expect_identical(c(err$data$k, err$data$m), c(5L, 6L))
})
