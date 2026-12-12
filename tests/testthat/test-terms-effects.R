# test-terms-effects.R
#
# The shared effects machinery (R/terms_effects.R; INTERACTIONS_SPEC.md,
# Sections 3.4, 3.6, 3.8 and 3.9; phase X4), on the rules the pipelines'
# references do not reach: the moderator values (the n/(n - 1) weighted SD,
# two values, a log moderator's value at or below 0, user values outside
# the data), the turning point's footnote rules (outside the data, a value in
# units of x that overflows, a covariate in another term, no square), the
# test table's auxiliary-fit rule (CLAUDE.md, standing rule 9) and its rank
# rule, the means row (Section 3.4), and the arguments.

te_test_ctx <- function(x, f = NULL, w = rep(1, length(x)), record = NULL) {
  xcov <- list(u = x)
  xfac <- if (is.null(f)) list() else list(g = f)
  list(xcov = xcov, xfac = xfac, w = w, W = sum(w), n = length(x))
}

test_that("moderator values: mean and one weighted SD either side, two values, user values", {
  set.seed(1)
  x <- rnorm(40, 3, 2)
  w <- runif(40, 0.5, 2)
  ctx <- te_test_ctx(x, w = w)
  mv <- te_moderator_values(ctx, "u", NULL, list())
  m <- sum(w * x) / sum(w)
  s <- sqrt(40 / 39 * sum(w * (x - m)^2) / sum(w))
  expect_equal(mv$values, c(m - s, m, m + s), tolerance = 1e-14)
  # unweighted, the ordinary SD
  mv1 <- te_moderator_values(te_test_ctx(x), "u", NULL, list())
  expect_equal(mv1$values, mean(x) + c(-1, 0, 1) * sd(x), tolerance = 1e-14)
  # a covariate with two values: those values, in increasing order
  mv2 <- te_moderator_values(te_test_ctx(rep(c(5, 2), 20)), "u", NULL, list())
  expect_identical(mv2$values, c(2, 5))
  expect_length(mv2$notes, 0)
  # user values: computed as given, those outside the observed range noted
  mv3 <- te_moderator_values(ctx, "u", c(min(x) - 1, 3, max(x) + 1), list())
  expect_identical(mv3$values, c(min(x) - 1, 3, max(x) + 1))
  expect_identical(mv3$notes[[1]]$code, "moderator_extrapolates")
  expect_identical(mv3$notes[[1]]$data$values, c(min(x) - 1, max(x) + 1))
  # the defaults never draw the note
  expect_length(mv$notes, 0)
})

test_that("a log moderator's default value at or below 0 is left out, with an INFO", {
  x <- c(0.1, 0.2, 0.3, 5, 9)
  mv <- te_moderator_values(te_test_ctx(x), "u", NULL, list(), transform = "log")
  expect_length(mv$values, 2)
  expect_true(all(mv$values > 0))
  expect_identical(mv$notes[[1]]$code, "moderator_value_dropped")
  expect_true(mv$notes[[1]]$data$values <= 0)
  expect_false(mv$notes[[1]]$data$user)
  # a factor moderator takes no values: they are ignored, with a note (D3f-S1-04; 1.4.1 rejected them)
  f <- factor(rep(c("a", "b"), 3))
  mf <- te_moderator_values(te_test_ctx(1:6, f), "g", c(1, 2), list(g = list(present = c("a", "b"))))
  expect_identical(mf$values, c("a", "b"))
  expect_identical(vapply(mf$notes, function(n) n$code, ""), "moderator_values_ignored")
})

te_tp_record <- function(transform = "none", product = FALSE) {
  covs <- c("x", "z")
  terms <- list("x", "z", c("x", "x"))
  if (product) terms <- c(terms, list(c("x", "z")))
  terms_rows(covs, character(0), list(), model_terms = terms, transforms = list(x = transform))$record
}

test_that("turning points: maximum or minimum, the outside footnote, the overflow of a log or IHS turning point", {
  rec <- te_tp_record()
  b <- c(intercept = 1, "cov:x" = 2, "cov:z" = 0.5, "sq:cov:x" = -0.5)
  V <- diag(c(0.1, 0.01, 0.02, 0.0004))
  dimnames(V) <- list(names(b), names(b))
  tp <- te_turning_points(rec, b, V, 1.96, NULL, list(x = seq(0, 3, by = 0.5), z = 1:7))
  expect_identical(tp$table$kind, "maximum")
  expect_equal(tp$table$estimate, 2)
  g <- c(-1 / (2 * -0.5), 2 / (2 * 0.25))
  expect_equal(tp$table$se, sqrt(sum(g^2 * c(0.01, 0.0004))))
  expect_false(tp$table$outside)
  expect_length(tp$notes, 0)
  # outside the observed range of x
  tp2 <- te_turning_points(rec, b, V, 1.96, NULL, list(x = seq(0, 1, by = 0.5), z = 1:3))
  expect_true(tp2$table$outside)
  expect_identical(tp2$notes[[1]]$code, "turning_point_outside")
  # a squared IHS term whose turning point overflows sinh(): the cells in
  # units of x blank, with the footnote; tau and its SE kept
  rec3 <- te_tp_record("ihs")
  b3 <- c(intercept = 1, "ihs:x" = 905 * 2e-3, "cov:z" = 0.5, "sq:ihs:x" = -1e-3)
  names(b3)[2:4] <- c("ihs:x", "cov:z", "sq:ihs:x")
  V3 <- diag(c(0.1, 1e-4, 0.02, 1e-8))
  dimnames(V3) <- list(names(b3), names(b3))
  tp3 <- te_turning_points(rec3, b3, V3, 1.96, NULL, list(x = c(-3, 0, 4, 20), z = 1:4))
  expect_equal(tp3$table$estimate, 905)
  expect_true(is.na(tp3$table$tpx))
  expect_true(is.na(tp3$table$tpx_se))
  expect_true(all(c("turning_point_units_blank", "turning_point_outside") %in% vapply(tp3$notes, `[[`, "", "code")))
  # a log term's value in units of x
  rec4 <- te_tp_record("log")
  b4 <- c(intercept = 1, "log:x" = 2, "cov:z" = 0.5, "sq:log:x" = -0.5)
  V4 <- V
  dimnames(V4) <- list(names(b4), names(b4))
  tp4 <- te_turning_points(rec4, b4, V4, 1.96, NULL, list(x = c(1, 5, 20), z = 1:3))
  expect_equal(tp4$table$tpx, exp(2))
  expect_equal(tp4$table$tpx_se, exp(2) * tp4$table$se)
  # x also in a product: not shown, with turning_point_depends
  rec5 <- te_tp_record(product = TRUE)
  tp5 <- te_turning_points(rec5, c(b, "prod:5:cov:x:cov:z" = 0.1), diag(5), 1.96, NULL, list(x = 1:3, z = 1:3))
  expect_null(tp5$table)
  expect_identical(tp5$notes[[1]]$code, "turning_point_depends")
  # no square: turning_point_none
  rec6 <- terms_rows("x", character(0), list())$record
  tp6 <- te_turning_points(rec6, c(intercept = 1, "cov:x" = 1), diag(2), 1.96, NULL, list(x = 1:3))
  expect_identical(tp6$notes[[1]]$code, "turning_point_none")
})

test_that("tests of model terms: a failed restricted fit blanks only its row; a rank-deficient variance blanks its row", {
  sets <- list(a = 2L, b = 3:4)
  labels <- list(a = "A", b = "B")
  theta <- c(1, 0.5, 0.2, -0.3)
  V <- diag(c(0.1, 0.01, 0.02, 0.03))
  # LR: the refit without b fails, a's row stays
  lr <- function(idx) if (identical(idx, 3:4)) NULL else -100.5
  t1 <- te_test_table(sets, labels, theta, V, "lr", lr, ll = -100)
  expect_equal(t1$table$stat, c(1, NA))
  expect_identical(t1$table$omit_reason, c(NA, "unavailable"))
  expect_equal(t1$table$df, c(1, 2))
  expect_identical(t1$notes[[1]]$code, "term_test_unavailable")
  expect_identical(t1$notes[[1]]$data$term, "b")
  # Wald, chi2 and F
  t2 <- te_test_table(sets, labels, theta, V, "wald")
  expect_equal(t2$table$stat, c(0.5^2 / 0.01, 0.2^2 / 0.02 + 0.3^2 / 0.03))
  t3 <- te_test_table(sets, labels, theta, V, "F", df_r = 50)
  expect_equal(t3$table$stat, t2$table$stat / c(1, 2))
  expect_equal(t3$table$p, stats::pf(t3$table$stat, c(1, 2), 50, lower.tail = FALSE))
  # a variance without full rank: blank, wald_rank
  V2 <- V
  V2[3:4, 3:4] <- matrix(0.02, 2, 2)
  t4 <- te_test_table(sets, labels, theta, V2, "wald")
  expect_identical(t4$table$omit_reason, c(NA, "rank"))
  expect_identical(t4$notes[[1]]$code, "wald_rank")
  # a term with no identified column has no row
  t5 <- te_test_table(list(a = 2L, c = integer(0)), list(a = "A", c = "C"), theta, V, "wald")
  expect_identical(t5$table$key, "a")
})

test_that("the means row: covariates at their means, factor indicators at their proportions, products of the means", {
  set.seed(2)
  d <- data.frame(y = rbinom(60, 1, 0.5), x1 = rnorm(60), x2 = rnorm(60, 2), inc = rlnorm(60),
                  f = factor(sample(c("a", "b", "c"), 60, TRUE)), w = runif(60, 0.5, 2))
  fit <- binreg_fit(d, "y", c("x1", "x2", "inc"), "f", seType = "robust", weights = "w",
                    modelTerms = list("x1", "x2", "inc", "f", c("x1", "x2"), c("f", "x2")), transforms = list(inc = "log"))
  m <- function(v) sum(d$w * v) / sum(d$w)
  at <- fit$mem_at
  expect_equal(at[["cov:x1"]], m(d$x1), tolerance = 1e-15)
  expect_equal(at[["log:inc"]], log(m(d$inc)), tolerance = 1e-15)
  expect_equal(at[[term_key_prod("cov:x1", "cov:x2")]], m(d$x1) * m(d$x2), tolerance = 1e-15)
  expect_equal(at[[term_key_prod(term_key_fac("f", "b"), "cov:x2")]], m(d$f == "b") * m(d$x2), tolerance = 1e-15)
  expect_equal(fit$mem_means[[term_key_fac("f", "a")]], m(d$f == "a"), tolerance = 1e-15)
  # the AME of a log covariate is per unit of the covariate: b f(eta) / x
  eta <- qlogis(fit$fitted)
  b <- fit$coefs$estimate[fit$coefs$key == "log:inc"]
  expect_equal(fit$ame$estimate[fit$ame$key == "cov:inc"], sum(d$w * dlogis(eta) * b / d$inc) / sum(d$w), tolerance = 1e-12)
})

test_that("conditional effects need two different variables of the model", {
  set.seed(3)
  d <- data.frame(y = rbinom(50, 1, 0.5), x1 = rnorm(50), x2 = rnorm(50))
  fit <- binreg_fit(d, "y", c("x1", "x2"), cme = list(focal = "x1", moderator = "x1"))
  expect_null(fit$cme)
  expect_true("cme_unused" %in% note_codes(fit))
  fit2 <- binreg_fit(d, "y", c("x1", "x2"), cme = list(focal = "x1", moderator = "nope"))
  expect_true("cme_unused" %in% note_codes(fit2))
  expect_reject(binreg_fit(d, "y", c("x1", "x2"), termTests = NA), "bad_argument")
  expect_reject(binreg_fit(d, "y", c("x1", "x2"), cme = "x1"), "bad_argument")
})
