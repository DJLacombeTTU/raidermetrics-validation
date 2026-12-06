# test-r3-guards.R
#
# The R3 round-4 decisions (RELEASE_1_0_PLAN.md, "R3 part 1, fourth round"):
# N5, too few categories after levels are left out, named with those levels
# (multinomial and ordered); N6, negative binomial's fallback when its
# Poisson fit does not converge (no known data reach it, so the Poisson fit
# is mocked, as the multinomial guards are); N7, the zero-inflated model's
# fit without inflation and the Poisson intercept-only fit, checked before
# their likelihood-ratio tests use them (mocked the same way).

# A blank cell reads back as NA or ""
is_blank <- function(x) all(is.na(x) | as.character(x) == "")

notice_texts <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(x) x$content, character(1)))
}

test_that("N5: the multinomial names the level left out and the two categories that remain", {
  d <- read_sim_mn()
  rows <- c(which(d$mode == "Car" & d$f1 == "Low income")[1:2], which(d$mode == "Bus" & d$f1 == "Middle income")[1],
            which(d$mode == "Train" & d$f1 == "High income")[1])
  e <- tryCatch(raidermetrics::mnreg(d[rows, ], dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1"),
                error = function(e) conditionMessage(e))
  expect_identical(e, paste("After leaving out f1 = Low income, whose rows are all 'Car', only two categories of 'mode'",
                            "remain (Bus, Train), so the model cannot be estimated."))
})

test_that("N5: the ordered analysis names the level left out and the categories that remain", {
  d <- read_sim_ordinal()
  rows <- c(which(d$y_ord == 1 & d$f1 == "Low income")[1:2], which(d$y_ord == 3 & d$f1 == "Middle income")[1:2],
            which(d$y_ord == 4 & d$f1 == "Middle income")[1:2])
  e <- tryCatch(raidermetrics::ordreg(d[rows, ], dep = "y_ord", covs = "x1", factors = "f1"),
                error = function(e) conditionMessage(e))
  expect_identical(e, paste("After leaving out f1 = Low income, whose rows are all '1', only two categories of 'y_ord'",
                            "remain (3, 4), so the model cannot be estimated."))
})

test_that("N6: when the Poisson fit fails, negative binomial starts from the method of moments, with the LR test of alpha blank", {
  d <- read_sim_count()
  full <- raidermetrics::nbreg(d, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  orig <- get("countreg_newton", envir = asNamespace("raidermetrics"))
  local_mocked_bindings(countreg_newton = function(start, X, y, off, w, model, max_iter) {
    r <- orig(start, X, y, off, w, model, max_iter)
    if (model == "poisson" && ncol(X) > 1) r$status <- "max_iter"
    r
  }, .package = "raidermetrics")
  fb <- raidermetrics::nbreg(d, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  # the NB estimates are the same maximum, from another start
  expect_equal(as.numeric(fb$coefs$asDF$est), as.numeric(full$coefs$asDF$est), tolerance = 1e-8)
  expect_true(is_blank(fb$odTest$asDF$chi2))
  expect_true(any(grepl("The likelihood-ratio test of", vapply(fb$odTest$notes, function(n) n$note, ""), fixed = TRUE) &
                  grepl("the Poisson fit did not converge", vapply(fb$odTest$notes, function(n) n$note, ""), fixed = TRUE)))
})

test_that("N7: the zero-inflated LR test of zero inflation is blank when the fit without inflation did not converge", {
  d <- read_sim_count()
  orig <- get("countreg_plain_fit", envir = asNamespace("raidermetrics"))
  local_mocked_bindings(countreg_plain_fit = function(X, y, off, w, model, maxIter) {
    r <- orig(X, y, off, w, model, maxIter)
    if (ncol(X) > 1) r$converged <- FALSE
    r
  }, .package = "raidermetrics")
  r <- raidermetrics::poissonreg(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                                 exposure = "months_observed", seType = "oim", zeroInflated = TRUE)
  expect_true(is_blank(r$zeroInflation$asDF$lr[2]))
  expect_true(any(grepl("the model without zero inflation did not converge",
                        vapply(r$zeroInflation$notes, function(n) n$note, ""), fixed = TRUE)))
})

test_that("N7: the model LR test is blank when the Poisson intercept-only fit disagrees with its closed form", {
  d <- read_sim_count()
  orig <- get("countreg_newton", envir = asNamespace("raidermetrics"))
  local_mocked_bindings(countreg_newton = function(start, X, y, off, w, model, max_iter) {
    r <- orig(start, X, y, off, w, model, max_iter)
    if (model == "poisson" && ncol(X) == 1) r$theta[1] <- r$theta[1] + 1e-3
    r
  }, .package = "raidermetrics")
  r <- raidermetrics::poissonreg(d, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                                 exposure = "months_observed", seType = "oim")
  expect_true(is_blank(r$modelFit$asDF$chi2))
  expect_true(any(grepl("the model with the intercept only did not converge",
                        vapply(r$modelFit$notes, function(n) n$note, ""), fixed = TRUE)))
})
