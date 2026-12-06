# test-ordreg-vary-terms-layer.R
#
# The jamovi layer of Ordered Regression's varying terms (EXTENSIONS_SPEC.md,
# Sections 5.1 to 5.7 and 8.1; phase Y4): varyTerms through ordreg(), the
# rows of a varying product (one per threshold) from .init() on zero rows
# and from .run(), the generalized model's footnotes with varying terms only,
# vary_component_parallel (W1), the rejections vary_term_not_in_model (W28),
# vary_term_main (W29) and the reworded vary_term (W27), the term forms of
# separation_vary (W25) and separation_vary_combination (W26), word for
# word; the syntax mode; the link test's INFO; and incomplete option states
# (rule 8 from 1.1.0): an empty list, a term no longer in the model.

o <- read_sim_ordinal()
ovl_notices <- function(res) unname(vapply(Filter(function(i) inherits(i, "Notice"), res$items), function(n) n$content, ""))
ovl_notes <- function(table) unname(vapply(table$notes, function(n) n$note, ""))
times <- "\u00d7"
mt <- list("x1", "x2", "f1", c("x1", "x2"))
ovl <- function(...) ordreg(o, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", modelTerms = mt, ...)

test_that("a varying product: its rows by threshold, from .init() on zero rows and from .run(); the footnotes; W1", {
  opts <- ordregOptions$new(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", modelTerms = mt, varyTerms = list(c("x1", "x2")))
  a <- ordregClass$new(options = opts, data = o[0, , drop = FALSE])
  a$init()
  r <- ovl(varyTerms = list(c("x1", "x2")))
  pk <- term_key_prod("cov:x1", "cov:x2")
  J <- nlevels(o$y_ord_f)
  expect_identical(unlist(a$results$coefs$rowKeys), unlist(r$coefs$rowKeys))
  expect_identical(tail(unlist(r$coefs$rowKeys), J - 1), paste0(pk, "|thr:", seq_len(J - 1)))
  # the Threshold column, shown with a varying term only (the targeted item
  # Y1 found it hidden, Y4)
  expect_true(r$coefs$getColumn("threshold")$visible)
  expect_true(r$oddsRatios$getColumn("threshold")$visible)
  expect_identical(tail(r$coefs$asDF$threshold, J - 1), ordreg_threshold_labels(levels(o$y_ord_f)))
  expect_false(ovl()$coefs$getColumn("threshold")$visible)
  # the generalized model's footnotes, with a varying term only
  expect_true(paste("Terms in Vary across thresholds have a coefficient at each threshold. At threshold a|b, a positive coefficient moves",
                    "probability from the categories up to a to those from b up.") %in% ovl_notes(r$coefs))
  expect_identical(ovl_notices(r), c(
    paste0("x1 ", times, " x2 varies across thresholds but x1 does not. The effect of x1 then differs across thresholds only through x1 ", times,
           " x2. Add x1 to Vary across thresholds if its own effect should vary."),
    paste0("x1 ", times, " x2 varies across thresholds but x2 does not. The effect of x2 then differs across thresholds only through x1 ", times,
           " x2. Add x2 to Vary across thresholds if its own effect should vary.")))
  # the estimator's values in the layer's rows
  f <- ordreg_fit(o, "y_ord_f", c("x1", "x2"), "f1", modelTerms = mt, varyTerms = list(c("x1", "x2")))
  expect_identical(r$coefs$asDF$est, f$coefs$estimate[match(unlist(r$coefs$rowKeys), f$coefs$key)])
  # the link test is not available with coefficients that vary
  r2 <- ovl(varyTerms = list(c("x1", "x2")), linkTest = TRUE)
  expect_true(paste("The link test is not available when coefficients vary across thresholds: the model has no single linear predictor.")
              %in% ovl_notices(r2))
})

test_that("an empty list is no varying term; a term no longer in the model is rejected (W28); a main effect (W29)", {
  a <- ovl()
  b <- ovl(varyTerms = list())
  for (t in c("coefs", "thresholds", "modelFit", "ame")) expect_identical(b[[t]]$asDF, a[[t]]$asDF, info = t)
  expect_identical(unlist(b$coefs$rowKeys), unlist(a$coefs$rowKeys))
  expect_error(ordreg(o, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", varyTerms = list(c("x1", "x2"))),
               paste0("x1 ", times, " x2 is in Vary across thresholds (terms) but not in the model. Add it to Model Terms, or remove it from ",
                      "Vary across thresholds (terms)."), fixed = TRUE)
  expect_error(ovl(varyTerms = list("x1")),
               "x1 is a main effect: put it in Vary across thresholds, not in Vary across thresholds (terms).", fixed = TRUE)
})

test_that("vary_term reworded (W27); the term forms of separation_vary (W25) and of the combination (W26)", {
  testthat::local_mocked_bindings(ordreg_fit = function(...) rm_reject("vary_term", variables = c("x1", "x2"),
                                                                       label = paste0("x1 ", times, " x2")), .package = "raidermetrics")
  expect_error(ovl(), paste0("Vary across thresholds takes main effects only; x1 ", times, " x2 is a term. Put it in Vary across thresholds ",
                             "(terms)."), fixed = TRUE)
})

test_that("W25 and W26, word for word", {
  set.seed(96001)
  n <- 600
  d <- data.frame(x1 = stats::rnorm(n), x2 = stats::rnorm(n))
  p <- d$x1 * d$x2
  d$y <- ifelse(p < stats::quantile(p, 0.2), 1L, sample(2:3, n, replace = TRUE))
  term <- paste0("x1 ", times, " x2")
  expect_error(ordreg(d, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2")), varyTerms = list(c("x1", "x2"))),
               paste0(term, " predicts the outcome perfectly at threshold 1|2 once it varies across thresholds: at each, it alone separates ",
                      "the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the ",
                      "model cannot be estimated. Remove ", term, " from Vary across thresholds (terms)."), fixed = TRUE)
  # the combination with a varying term among the predictors
  pairs <- data.frame(key = c("cov:x2", term_key_prod("cov:x1", "cov:x2")), variable = c("x2", NA), level = NA_character_,
                      label = c("x2", term), threshold = c(1L, 1L), threshold_label = "1|2",
                      term_key = c(NA, term_key_prod("cov:x1", "cov:x2")), term_label = c(NA, term), stringsAsFactors = FALSE)
  testthat::local_mocked_bindings(ordreg_fit = function(...) rm_reject("separation_vary_combination", pairs = pairs, n_rows = 7L),
                                  .package = "raidermetrics")
  expect_error(ordreg(d, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2"))),
               paste0("A combination of the predictors that vary across thresholds predicts the outcome perfectly at threshold 1|2 for 7 rows ",
                      "(their predicted probabilities are 0 or 1), so the coefficients of x2 and ", term, " there would be infinite. Remove ",
                      "one of them from Vary across thresholds or Vary across thresholds (terms)."), fixed = TRUE)
})

test_that("syntax mode: varyTerms written when set, left out when empty", {
  src <- function(...) {
    a <- ordregClass$new(options = ordregOptions$new(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", modelTerms = mt, ...), data = o)
    a$asSource()
  }
  expect_false(grepl("varyTerms", src()))
  expect_false(grepl("varyTerms", src(varyTerms = list())))
  expect_match(src(varyTerms = list(c("x1", "x2"))), "varyTerms = ~ x1:x2", fixed = TRUE)
})
