# test-nbreg-ziscore-layer.R
#
# The jamovi layer of the score test for zero inflation (EXTENSIONS_SPEC.md,
# Sections 6.1, 6.2, 6.6 to 6.9 and 8.1; phase Y4): the table Score Test for
# Zero Inflation, its rows (the joint row, the intercept, each term's joint
# row and each column) equal to the estimator's table, its footnotes W2 to
# W8 word for word, the guard's W6 (with its one-row and no-row forms,
# approved 2026-11-28), the Notices W9 to W12 when the test is hidden or a level
# is degenerate, ziscore_unavailable (approved 2026-11-28), a collinear
# candidate's row, a term with too few identified columns (approved 2026-11-28),
# the zero-inflated path, and the option's absence from Poisson Regression.
# The cases are test-nbreg-ziscore-edge.R's, through nbreg().

zsl_read <- function(file) {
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
zsl_sc <- zsl_read("sim_count.dta")
zsl_97 <- zsl_read("sim_zi_score.dta")
zsl_notices <- function(res) unname(vapply(Filter(function(i) inherits(i, "Notice"), res$items), function(n) n$content, ""))
zsl_notes <- function(table) unname(vapply(table$notes, function(n) n$note, ""))
chi2 <- "\u03c7\u00b2"
zsl_readme <- function(d = zsl_sc, ...) {
  nbreg(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
        inflCovs = c("x1", "x2", "w"), inflFactors = "f1", ziScore = TRUE, ...)
}
zsl_97run <- function(y = "y_nb2", icovs = c("z1", "z2", "zb"), ifacs = "zf", expo = "months", d = zsl_97, ...) {
  # do.call(): nbreg() reads a bare name as the variable's name
  do.call(nbreg, c(list(d, dep = y, covs = c("x1", "x2"), factors = "f", exposure = expo, inflCovs = icovs, inflFactors = ifacs,
                        ziScore = TRUE), list(...)))
}
w2 <- paste("Score test of this model against a zero-inflated negative binomial model in which the probability of an excess zero",
            "depends on the inflation predictors; only this model is fitted. A small p-value means that the data are hard to reconcile",
            "with where this model puts the zeros along these predictors. It does not show that some rows are always 0: a group with low counts, a",
            "dispersion that changes with a predictor, or a wrong count equation gives the same result. Each predictor's z is",
            "conditional on the other inflation predictors.")
w4 <- paste("With several predictors, some may be flagged by chance: at the 5% level, about 1 in 20 predictors unrelated to the zeros",
            "is flagged.")
ll2 <- function(x) format(round(x, 2), nsmall = 2)

test_that("the README case: the rows are the estimator's, with W2, W3 (NB2) and W4 (Section 6.10)", {
  r <- zsl_readme()
  f <- countreg_fit(zsl_sc, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2",
                    inflCovs = c("x1", "x2", "w"), inflFactors = "f1", ziScore = TRUE)
  tab <- f$ziscore$table
  t <- r$ziScore
  expect_true(t$visible)
  expect_identical(unlist(t$rowKeys), tab$key)
  df <- t$asDF
  expect_identical(df$term, c("All inflation predictors", "Intercept", "x1", "x2", "w", "f1", "f1: Middle income", "f1: High income"))
  num <- function(x) suppressWarnings(as.numeric(ifelse(x == "", NA, x)))
  expect_identical(num(df$z), tab$z)
  expect_identical(num(df$chi2), tab$chi2)
  expect_identical(num(df$p), tab$p)
  expect_identical(as.integer(num(df$df)), tab$df)
  b <- f$ziscore
  expect_identical(zsl_notes(t), c(w2,
    paste0("The test uses this analysis's model, which fits these rows better (log likelihood ", ll2(b$ll_nb2),
           ") than the negative binomial model with variance proportional to the mean (", ll2(b$ll_nb1), ")."),
    w4))
  expect_identical(ll2(b$ll_nb2), "-2887.80")
  expect_identical(ll2(b$ll_nb1), "-2943.57")
  # S0's numbers (Section 6.10)
  expect_equal(round(tab$chi2[1], 2), 13.10)
  expect_equal(round(tab$p[1], 3), 0.042)
  # the candidates are used, so the inflation boxes are not ignored (W30 not given)
  expect_false(any(grepl("are used only when", zsl_notices(r))))
  # the tables keep their rows and values
  r0 <- nbreg(zsl_sc, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  for (nm in c("modelFit", "coefs", "irr", "ame", "dispersion", "odTest")) expect_identical(r[[nm]]$asDF, r0[[nm]]$asDF, info = nm)
  # off: the table hidden
  expect_false(r0$ziScore$visible)
  # Poisson Regression has no score test
  expect_false("ziScore" %in% names(formals(poissonreg)))
})

test_that("NB1 chosen: W3's NB1 form, and W5 for a negative intercept", {
  r <- zsl_97run("y_nb1")
  f <- countreg_fit(zsl_97, "y_nb1", c("x1", "x2"), "f", exposure = "months", model = "nb2", inflCovs = c("z1", "z2", "zb"),
                    inflFactors = "zf", ziScore = TRUE)
  b <- f$ziscore
  expect_identical(b$baseline, "nb1")
  n <- zsl_notes(r$ziScore)
  expect_true(paste0("The test uses the negative binomial model with variance proportional to the mean (log likelihood ", ll2(b$ll_nb1),
                     "), which fits these rows better than this analysis's model (", ll2(b$ll_nb2), "); its estimates are not shown.") %in% n)
  expect_true(paste("The intercept's statistic is negative: this model predicts more zeros than observed. A flagged predictor then more",
                    "likely reflects the dispersion or the count equation than excess zeros.") %in% n)
})

test_that("W7 (the test's rows), W8 (NB1 unavailable, no W3), a collinear candidate, a term with too few columns", {
  r <- zsl_97run(icovs = c("zmiss", "z2"), ifacs = character(0))
  expect_true("The test uses the 970 rows where every inflation predictor is observed; the other tables use 1000." %in% zsl_notes(r$ziScore))
  r <- zsl_97run("y_big", icovs = c("z1", "z2"), ifacs = character(0), expo = "months_big")
  n <- zsl_notes(r$ziScore)
  expect_true(paste("The negative binomial model with variance proportional to the mean could not be estimated on these rows, so the test",
                    "uses this analysis's model.") %in% n)
  expect_false(any(startsWith(n, "The test uses this analysis's model, which fits")))
  # a collinear candidate: its row blank, with the omitted footnote; the Notice
  r <- zsl_97run(icovs = c("z1", "zcol", "z2"), ifacs = character(0))
  key <- "eq:inflate|cov:zcol"
  expect_identical(r$ziScore$getCell(rowKey = key, "z")$value, "")
  expect_identical(r$ziScore$getCell(rowKey = key, "z")$footnotes, "Omitted because of perfect collinearity with earlier terms.")
  expect_true("Omitted because of perfect collinearity with earlier terms: zcol (inflation equation)." %in% zsl_notices(r))
  # a factor whose second column is collinear with an earlier candidate:
  # its joint row has no test (approved 2026-11-28)
  d <- zsl_97
  lv <- levels(d$zf)
  d$zind <- as.numeric(d$zf == lv[2])
  r <- zsl_97run(icovs = c("zind", "z1"), ifacs = "zf", d = d)
  tk <- "eq:inflate|fac:2:zf"
  expect_identical(r$ziScore$getCell(rowKey = tk, "chi2")$value, "")
  expect_identical(r$ziScore$getCell(rowKey = tk, "chi2")$footnotes, "No joint test: fewer than two of this term's columns could be tested.")
})

test_that("the guard (W6): no p-values, the statistics kept; its forms for 9, 1 and 0 zeros", {
  set.seed(98801)
  n <- 600
  d <- data.frame(x1 = stats::rnorm(n), z1 = stats::rnorm(n), z2 = stats::rnorm(n))
  y0 <- stats::rnbinom(n, size = 5, mu = exp(2.5 + 0.2 * d$x1))
  y0[y0 == 0] <- 1L
  for (k in c(9L, 1L, 0L)) {
    d$y <- y0
    d$y[seq_len(k)] <- 0L
    r <- nbreg(d, dep = "y", covs = "x1", inflCovs = c("z1", "z2"), ziScore = TRUE)
    df <- r$ziScore$asDF
    expect_true(all(is.na(df$p)), info = as.character(k))
    expect_true(is.finite(df$chi2[1]), info = as.character(k))
    g <- grep("^No p-values", zsl_notes(r$ziScore), value = TRUE)
    expect_identical(g, switch(as.character(k),
      "9" = paste0("No p-values: only 9 rows have y = 0, too few for the ", chi2, " approximation to hold."),
      "1" = paste0("No p-values: only 1 row has y = 0, too few for the ", chi2, " approximation to hold."),
      "0" = paste0("No p-values: no row has y = 0, so the ", chi2, " approximation cannot hold.")), info = as.character(k))
  }
})

test_that("hidden, with W9 (weights), W10 (robust, clustered), W11 (boundary); ziscore_unavailable (approved 2026-11-28)", {
  r <- zsl_readme(seType = "robust", weights = "w")
  expect_false(r$ziScore$visible)
  expect_true(paste("The score test for zero inflation is not shown with probability weights: it relies on the model's likelihood, which",
                    "weighted estimation does not use.") %in% zsl_notices(r))
  for (se in c("robust", "cluster")) {
    r <- zsl_readme(seType = se, cluster = if (se == "cluster") "cluster_id")
    expect_false(r$ziScore$visible)
    expect_true(paste("The score test for zero inflation is not shown with robust or clustered standard errors: it uses the model-based",
                      "variance, which those options replace.") %in% zsl_notices(r), info = se)
  }
  set.seed(97301)
  n <- 800
  d <- data.frame(x1 = stats::rnorm(n), z1 = stats::rnorm(n))
  d$y <- stats::rbinom(n, 6, stats::plogis(-0.5 + 0.3 * d$x1))
  r <- nbreg(d, dep = "y", covs = "x1", inflCovs = "z1", ziScore = TRUE)
  expect_false(r$ziScore$visible)
  expect_true(paste("The score test for zero inflation is not shown: the data show no overdispersion, so the negative binomial model",
                    "reduces to the Poisson model, where the test is not reliable.") %in% zsl_notices(r))
  testthat::local_mocked_bindings(countreg_zs_stats = function(...) stop("singular"), .package = "raidermetrics")
  r <- zsl_readme()
  expect_false(r$ziScore$visible)
  expect_true(paste("The score test for zero inflation is not available: the fits it needs could not be computed on these rows. The other",
                    "results are unaffected.") %in% zsl_notices(r))
})

test_that("W12: a degenerate inflation level, Zero-inflated model off", {
  d <- zsl_sc
  d$g3 <- factor(ifelse(d$late_payments_zi == 0 & d$x1 > 1.2, "c", ifelse(d$x2 > 0, "a", "b")), levels = c("a", "b", "c"))
  r <- nbreg(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
             inflCovs = c("x1", "x2", "w"), inflFactors = "g3", ziScore = TRUE)
  expect_true(paste("g3 = c: every row used has late_payments_zi = 0. The score test flags this level, but the zero-inflated model would",
                    "leave the level and its rows out.") %in% zsl_notices(r))
  r <- zsl_97run(icovs = "z1", ifacs = "zdeg")
  n <- grep("^zdeg = ", zsl_notices(r), value = TRUE)
  expect_length(n, 1)
  expect_true(endsWith(n, "The score test flags this level, but the zero-inflated model cannot estimate it and would stop.") ||
              endsWith(n, "The score test flags this level, but the zero-inflated model would leave the level and its rows out."))
})

test_that("with Zero-inflated model on: the test on the zero-inflated analysis's rows, beside its tables", {
  d <- terms_read_data("zi")
  r <- nbreg(d, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", zeroInflated = TRUE, inflCovs = "x2",
             inflFactors = "f1", ziScore = TRUE)
  f <- countreg_fit(d, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "nb2", zeroInflated = TRUE, inflCovs = "x2",
                    inflFactors = "f1", ziScore = TRUE)
  expect_true(r$ziScore$visible)
  expect_identical(unlist(r$ziScore$rowKeys), f$ziscore$table$key)
  r0 <- nbreg(d, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", zeroInflated = TRUE, inflCovs = "x2",
              inflFactors = "f1")
  for (nm in c("modelFit", "coefs", "zeroInflation", "ame")) expect_identical(r[[nm]]$asDF, r0[[nm]]$asDF, info = nm)
})
