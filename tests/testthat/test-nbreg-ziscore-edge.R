# test-nbreg-ziscore-edge.R
#
# The score test for zero inflation's codes and edge cases (EXTENSIONS_SPEC.md,
# Sections 6.2 to 6.9; S0, Section 3.3; phase Y3c): each code the test
# returns, from a case built to trigger it, with its data checked. W2 to
# W12 (Section 14): ziscore_test, ziscore_baseline (both baselines),
# ziscore_multiple (D-15: candidate columns, the intercept not counted),
# ziscore_negative_intercept, ziscore_guard, ziscore_rows,
# ziscore_nb1_unavailable (underflow and a failed fit), ziscore_weights,
# ziscore_se, ziscore_boundary and ziscore_level_degenerate (all 0 and all
# positive); the joint rows of D-7; D-8's rejection; and the test's place:
# no change to the tables, the zero-inflated path on the same rows, the
# argument's checks, and an auxiliary failure blanking only the test
# (ziscore_unavailable, standing rule 9).

zse_read <- function(file) {
  d <- haven::read_dta(validation_path("data", file))
  for (v in names(d)) {
    labs <- attr(d[[v]], "labels")
    if (!is.null(labs)) {
      labs <- sort(labs)
      d[[v]] <- factor(names(labs)[match(as.numeric(d[[v]]), labs)], levels = names(labs))
    }
  }
  d <- as.data.frame(haven::zap_labels(d))
  for (v in intersect(c("f", "zf", "zdeg"), names(d))) if (!is.factor(d[[v]])) d[[v]] <- factor(d[[v]], levels = sort(unique(d[[v]])))
  d
}
zse_sc <- function() zse_read("sim_count.dta")
zse_97 <- function() zse_read("sim_zi_score.dta")
zse_note <- function(f, code) Filter(function(n) n$code == code, f$notes)
zse_codes <- function(f) vapply(f$notes, `[[`, "", "code")
zse_readme <- function(d = zse_sc(), ...) {
  countreg_fit(d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2",
               inflCovs = c("x1", "x2", "w"), inflFactors = "f1", ziScore = TRUE, ...)
}
zse_fit97 <- function(y = "y_nb2", icovs = c("z1", "z2", "zb"), ifacs = "zf", expo = "months", ...) {
  countreg_fit(zse_97(), y, c("x1", "x2"), "f", exposure = expo, model = "nb2", inflCovs = icovs, inflFactors = ifacs,
               ziScore = TRUE, ...)
}

test_that("ziscore_test and ziscore_baseline (W2, W3) always, both baselines", {
  f <- zse_readme()
  expect_identical(f$ziscore$status, "ok")
  expect_length(zse_note(f, "ziscore_test"), 1)
  b <- zse_note(f, "ziscore_baseline")
  expect_length(b, 1)
  expect_identical(b[[1]]$data$baseline, "nb2")
  expect_equal(b[[1]]$data$ll_nb2, f$fit$ll, tolerance = 1e-12)
  expect_true(b[[1]]$data$ll_nb1 < b[[1]]$data$ll_nb2)
  g <- zse_fit97("y_nb1")
  b <- zse_note(g, "ziscore_baseline")[[1]]$data
  expect_identical(b$baseline, "nb1")
  expect_identical(g$ziscore$baseline, "nb1")
  expect_true(b$ll_nb1 > b$ll_nb2)
  # the two always-shown footnotes come first
  expect_identical(zse_codes(f)[zse_codes(f) %in% c("ziscore_test", "ziscore_baseline")], c("ziscore_test", "ziscore_baseline"))
})

test_that("ziscore_multiple (W4): two or more candidate columns, the intercept not counted (D-15)", {
  expect_identical(zse_note(zse_readme(), "ziscore_multiple")[[1]]$data, list(k = 5L))
  # one covariate: one column, no footnote
  expect_length(zse_note(zse_fit97(icovs = "z1", ifacs = character(0)), "ziscore_multiple"), 0)
  # no candidates: the intercept alone (q = 1, LM = z(intercept)^2)
  f <- zse_fit97(icovs = character(0), ifacs = character(0))
  expect_length(zse_note(f, "ziscore_multiple"), 0)
  expect_identical(f$ziscore$q, 1L)
  expect_equal(f$ziscore$lm, f$ziscore$z_intercept^2, tolerance = 1e-12)
  # a three-level factor alone: one variable, two columns, so the footnote
  expect_identical(zse_note(zse_fit97(icovs = character(0), ifacs = "zf"), "ziscore_multiple")[[1]]$data, list(k = 2L))
})

test_that("ziscore_negative_intercept (W5) when z(intercept) < 0, with z", {
  g <- zse_fit97("y_nb1")
  n <- zse_note(g, "ziscore_negative_intercept")
  expect_length(n, 1)
  expect_true(g$ziscore$z_intercept < 0)
  expect_identical(n[[1]]$data$z, g$ziscore$z_intercept)
  expect_length(zse_note(zse_readme(), "ziscore_negative_intercept"), 0)
})

test_that("ziscore_rows (W7): a candidate with missing values; the NB2 tables keep their rows", {
  f <- zse_fit97(icovs = c("zmiss", "z2"), ifacs = character(0))
  n <- zse_note(f, "ziscore_rows")
  expect_identical(n[[1]]$data, list(n = 970L, N = 1000L))
  expect_identical(f$ziscore$n, 970L)
  plain <- countreg_fit(zse_97(), "y_nb2", c("x1", "x2"), "f", exposure = "months", model = "nb2")
  expect_identical(f$coefs, plain$coefs)
  expect_identical(f$fit$n, 1000L)
  # on the same rows, no footnote
  expect_length(zse_note(zse_readme(), "ziscore_rows"), 0)
})

test_that("ziscore_nb1_unavailable (W8): NB1's P(y = 0) underflows, or its fit fails; NB2 is used", {
  f <- zse_fit97("y_big", icovs = c("z1", "z2"), ifacs = character(0), expo = "months_big")
  n <- zse_note(f, "ziscore_nb1_unavailable")
  expect_identical(n[[1]]$data, list(reason = "underflow"))
  expect_identical(f$ziscore$baseline, "nb2")
  expect_false(f$ziscore$nb1_ok)
  testthat::local_mocked_bindings(countreg_nb1_fit = function(...) list(status = "unavailable", reason = "not_converged"),
                                  .package = "raidermetrics")
  g <- zse_readme()
  expect_identical(zse_note(g, "ziscore_nb1_unavailable")[[1]]$data, list(reason = "not_converged"))
  expect_identical(g$ziscore$baseline, "nb2")
  expect_true(is.na(g$ziscore$ll_nb1))
  expect_identical(g$ziscore$status, "ok")
})

test_that("hidden with probability weights (W9) and with robust or clustered SEs (W10)", {
  f <- zse_readme(seType = "robust", weights = "w")
  expect_identical(f$ziscore, list(status = "hidden", reason = "weights"))
  expect_identical(zse_codes(f)[startsWith(zse_codes(f), "ziscore")], "ziscore_weights")
  for (se in c("robust", "cluster")) {
    f <- zse_readme(seType = se, cluster = if (se == "cluster") "cluster_id")
    expect_identical(f$ziscore, list(status = "hidden", reason = "se"))
    expect_identical(zse_note(f, "ziscore_se")[[1]]$data, list(seType = se))
    expect_false(any(c("ziscore_test", "ziscore_baseline") %in% zse_codes(f)))
  }
  # the zero-inflated path too
  z <- countreg_fit(zse_sc(), "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2",
                    zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", seType = "robust", ziScore = TRUE)
  expect_identical(z$ziscore$reason, "se")
})

test_that("ziscore_boundary (W11): no overdispersion, the chosen baseline at its boundary, the test hidden", {
  set.seed(97301)
  n <- 800
  d <- data.frame(x1 = stats::rnorm(n), z1 = stats::rnorm(n))
  d$y <- stats::rbinom(n, 6, stats::plogis(-0.5 + 0.3 * d$x1))
  f <- countreg_fit(d, "y", "x1", model = "nb2", inflCovs = "z1", ziScore = TRUE)
  expect_true(f$fit$boundary)
  expect_identical(f$ziscore$status, "hidden")
  expect_identical(f$ziscore$reason, "boundary")
  expect_identical(zse_note(f, "ziscore_boundary")[[1]]$data, list(baseline = "nb2", variable = "y"))
})

test_that("ziscore_level_degenerate (W12): a level all 0 or all positive, Zero-inflated model off", {
  f <- zse_fit97(icovs = "z1", ifacs = "zdeg")
  n <- zse_note(f, "ziscore_level_degenerate")
  expect_length(n, 1)
  d97 <- zse_97()
  lev <- n[[1]]$data$level
  yl <- d97$y_nb2[d97$zdeg == lev]
  expect_identical(n[[1]]$data$kind, if (all(yl > 0)) "all_positive" else "all_zero")
  expect_identical(n[[1]]$data$n, length(yl))
  expect_identical(n[[1]]$data$factor, "zdeg")
  expect_identical(f$ziscore$status, "ok")
  # a level all at 0
  d <- zse_sc()
  d$g3 <- factor(ifelse(d$late_payments_zi == 0 & d$x1 > 1.2, "c", ifelse(d$x2 > 0, "a", "b")), levels = c("a", "b", "c"))
  g <- countreg_fit(d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2",
                    inflCovs = c("x1", "x2", "w"), inflFactors = "g3", ziScore = TRUE)
  m <- zse_note(g, "ziscore_level_degenerate")
  expect_identical(vapply(m, function(x) x$data$kind, ""), "all_zero")
  expect_identical(m[[1]]$data$level, "c")
})

test_that("the joint rows (D-7): a joint chi2 for a term with two or more columns, a column's z otherwise", {
  f <- zse_fit97(icovs = c("z1", "z2"), ifacs = "zf", inflModelTerms = list("z1", "z2", c("z1", "z2"), c("z1", "z1"), "zf",
                                                                              c("zf", "z2")))
  tab <- f$ziscore$table
  expect_identical(tab$type[1:2], c("joint", "intercept"))
  term_rows <- tab[tab$type == "term", ]
  expect_identical(term_rows$label, c("zf", paste0("zf", terms_times, "z2")))
  expect_identical(term_rows$df, c(2L, 2L))
  # a one-column term (a product, a square) has its z row only
  pk <- paste0("eq:inflate|", term_key_prod("cov:z1", "cov:z2"))
  expect_identical(tab$type[tab$key == pk], "column")
  expect_false(any(tab$type == "term" & tab$term_key == pk))
  # each joint row's chi2 is the one-step Wald on its columns; a one-column
  # term's would be its z^2 (S0-j)
  cl <- tab[tab$type == "column" & tab$term_key == term_rows$key[1], ]
  expect_identical(nrow(cl), 2L)
  expect_true(all(is.finite(cl$z)))
  expect_equal(tab$p[tab$type == "term"], stats::pchisq(term_rows$chi2, 2, lower.tail = FALSE))
  # a two-level factor: one column, no joint row
  d <- zse_97()
  d$zb2 <- factor(d$zb)
  g <- countreg_fit(d, "y_nb2", c("x1", "x2"), "f", exposure = "months", model = "nb2", inflFactors = "zb2", ziScore = TRUE)
  expect_false(any(g$ziscore$table$type == "term"))
  expect_identical(sum(g$ziscore$table$type == "column"), 1L)
})

test_that("a collinear candidate is left out with collinear_omitted, its row marked omitted", {
  f <- zse_fit97(icovs = c("z1", "zcol", "z2"), ifacs = character(0))
  n <- zse_note(f, "collinear_omitted")
  expect_identical(n[[length(n)]]$data, list(keys = "eq:inflate|cov:zcol"))
  r <- f$ziscore$table[f$ziscore$table$key == "eq:inflate|cov:zcol", ]
  expect_true(r$omitted)
  expect_identical(r$omit_reason, "collinear")
  expect_true(is.na(r$z))
  expect_identical(f$ziscore$q, 3L)
})

test_that("D-8: with Zero-inflated model on, a rejected zero-inflated fit rejects the analysis, the test with it", {
  expect_reject(zse_readme(zeroInflated = TRUE), "inflation_not_identified")
})

test_that("the test's place: the tables unchanged, the zero-inflated path on the same rows, the argument", {
  d <- zse_sc()
  base <- list(d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2", inflCovs = "x2",
               inflFactors = "f1")
  plain <- do.call(countreg_fit, base)
  on <- do.call(countreg_fit, c(base, list(ziScore = TRUE)))
  expect_identical(do.call(countreg_fit, c(base, list(ziScore = FALSE))), plain)
  strip <- function(f) {
    f$ziscore <- NULL
    f$notes <- Filter(function(n) !startsWith(n$code, "ziscore") && n$code != "inflation_ignored", f$notes)
    f
  }
  expect_identical(strip(on), strip(plain))
  # the inflation boxes are the candidates, so they are not ignored
  expect_true("inflation_ignored" %in% zse_codes(plain))
  expect_false("inflation_ignored" %in% zse_codes(on))
  zi <- do.call(countreg_fit, c(base, list(zeroInflated = TRUE, ziScore = TRUE)))
  zi0 <- do.call(countreg_fit, c(base, list(zeroInflated = TRUE)))
  expect_identical(strip(zi), strip(zi0))
  # Section 6.5: on the same rows the zero-inflated path's test is the plain path's
  expect_identical(zi$ziscore$n, on$ziscore$n)
  expect_equal(zi$ziscore$lm, on$ziscore$lm, tolerance = 1e-10)
  expect_equal(zi$ziscore$table$z, on$ziscore$table$z, tolerance = 1e-8)
  # NB2 only (S0-4); a logical
  expect_identical(expect_reject(countreg_fit(d, "late_payments_zi", c("x1", "x2"), "f1", model = "poisson", ziScore = TRUE),
                                 "bad_argument")$data, list(argument = "ziScore"))
  expect_reject(do.call(countreg_fit, c(base, list(ziScore = NA))), "bad_argument")
})

test_that("an auxiliary failure blanks only the test (ziscore_unavailable; standing rule 9)", {
  testthat::local_mocked_bindings(countreg_zs_stats = function(...) stop("singular"), .package = "raidermetrics")
  f <- zse_readme()
  expect_identical(f$ziscore, list(status = "unavailable", reason = "information_singular"))
  expect_identical(zse_note(f, "ziscore_unavailable")[[1]]$data, list(reason = "information_singular"))
  expect_false(is.null(f$coefs))
})

test_that("the NB1 derivatives agree with central differences of its log likelihood", {
  d <- zse_97()
  X <- cbind(1, d$x1, d$x2)
  th <- c(0.3, 0.4, -0.2, log(0.7))
  off <- log(d$months)
  e <- countreg_nb1_eval(th, X, d$y_nb1, off)
  num_g <- vapply(seq_along(th), function(j) {
    h <- 1e-6 * max(1, abs(th[j])); a <- b <- th; a[j] <- a[j] + h; b[j] <- b[j] - h
    (countreg_nb1_eval(a, X, d$y_nb1, off)$ll - countreg_nb1_eval(b, X, d$y_nb1, off)$ll) / (2 * h)
  }, 0)
  expect_equal(e$g, num_g, tolerance = 1e-6)
  num_H <- vapply(seq_along(th), function(j) {
    h <- 1e-5 * max(1, abs(th[j])); a <- b <- th; a[j] <- a[j] + h; b[j] <- b[j] - h
    -(countreg_nb1_eval(a, X, d$y_nb1, off)$g - countreg_nb1_eval(b, X, d$y_nb1, off)$g) / (2 * h)
  }, numeric(length(th)))
  expect_equal(unname(e$H), num_H, tolerance = 1e-6)
})

test_that("the guard (W6): fewer than 10 zeros, the statistics without p-values (pipeline 98's choice)", {
  expect_identical(countreg_ziscore_guard_rule, list(statistic = "n0", threshold = 10))
  # the rule itself, at, just below and just above the threshold
  expect_true(countreg_ziscore_guard(list(n0 = 9L, E0 = 50, hmax = 0.1, neff = 500)))
  expect_false(countreg_ziscore_guard(list(n0 = 10L, E0 = 1, hmax = 0.99, neff = 1)))
  expect_false(countreg_ziscore_guard(list(n0 = 11L, E0 = 1, hmax = 0.99, neff = 1)))
  # data with exactly k zeros: a large mean, then the first k rows set to 0
  set.seed(98801)
  n <- 600
  d <- data.frame(x1 = stats::rnorm(n), z1 = stats::rnorm(n), z2 = stats::rnorm(n))
  y0 <- stats::rnbinom(n, size = 5, mu = exp(2.5 + 0.2 * d$x1))
  y0[y0 == 0] <- 1L
  for (k in c(9L, 10L, 11L)) {
    d$y <- y0
    d$y[seq_len(k)] <- 0L
    f <- countreg_fit(d, "y", "x1", model = "nb2", inflCovs = c("z1", "z2"), ziScore = TRUE)
    zs <- f$ziscore
    expect_identical(zs$status, "ok")
    expect_identical(zs$guard$n0, k)
    expect_identical(zs$guard$fires, k < 10L)
    g <- Filter(function(x) x$code == "ziscore_guard", f$notes)
    if (k < 10L) {
      expect_length(g, 1)
      expect_identical(g[[1]]$data, list(statistic = "n0", value = k, threshold = 10, n0 = k, variable = "y"))
      # the statistics stay; the p-values go
      expect_true(all(is.na(zs$table$p)))
      expect_true(is.finite(zs$table$chi2[zs$table$type == "joint"]))
      expect_true(all(is.finite(zs$table$z[zs$table$type %in% c("intercept", "column")])))
    } else {
      expect_length(g, 0)
      expect_true(all(is.finite(zs$table$p)))
    }
  }
})
