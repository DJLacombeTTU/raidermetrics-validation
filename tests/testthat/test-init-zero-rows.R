# test-init-zero-rows.R
#
# Test 5 (PILOT_SPEC.md, Section 4; Phase 1, row 23): in jamovi, .init() sees
# the columns and their levels but no rows. Run .init() on a zero-row copy of
# the data and check that the coefficient rows and keys are exactly the ones
# ols_fit() produces on the full data.

d <- read_sim()

init_on_zero_rows <- function(data, dep, covs, factors) {
  options <- olsOptions$new(dep = dep, covs = covs, factors = factors)
  analysis <- olsClass$new(options = options, data = data[0, , drop = FALSE])
  analysis$init()
  analysis
}

test_that(".init() on zero rows builds the same rows and keys as ols_fit() on the full data", {
  analysis <- init_on_zero_rows(d, "y", c("x1", "x2"), "f1")
  expect_identical(nrow(analysis$data), 0L)
  expect_true(is.factor(analysis$data$f1))

  fit <- ols_fit(d, "y", c("x1", "x2"), "f1")
  coefs <- analysis$results$coefs
  expect_identical(unlist(coefs$rowKeys), fit$coefs$key)
  expect_identical(coefs$asDF$term, fit$coefs$label)
})

test_that(".init() on zero rows matches ols_fit() with special characters and an ordered factor", {
  d2 <- d
  names(d2)[match(c("y", "f1"), names(d2))] <- c("log wage", "R\u00e9gion")
  levels(d2[["R\u00e9gion"]]) <- c("Low l'\u00e9t\u00e9", "Middle d'\u00e7a", "High \u00e0 l'\u0153il")
  d2[["R\u00e9gion"]] <- factor(d2[["R\u00e9gion"]], levels = levels(d2[["R\u00e9gion"]]), ordered = TRUE)
  analysis <- init_on_zero_rows(d2, "log wage", "x1", "R\u00e9gion")

  fit <- ols_fit(d2, "log wage", "x1", "R\u00e9gion")
  coefs <- analysis$results$coefs
  expect_identical(unlist(coefs$rowKeys), fit$coefs$key)
  expect_identical(coefs$asDF$term, fit$coefs$label)
})

# 1.3.0 (EXTENSIONS_SPEC.md, Section 8.1): .init() on zero rows with the
# inflation equation's terms (a product, a square, a transformed inflation-only
# covariate) and with a varying product and square builds the rows and keys
# of the estimator's fit on the full data
test_that(".init() on zero rows with inflation terms and with varying terms matches the fit on the full data", {
  z <- terms_read_data("zi")
  opts <- list(dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", seType = "oim", zeroInflated = TRUE,
               inflCovs = c("x2", "income"), inflFactors = "f1", inflModelTerms = list("x2", "income", "f1", c("x2", "income")),
               transforms = list(list(var = "x1", fn = "none"), list(var = "x2", fn = "none"), list(var = "income", fn = "log")))
  for (an in c("poissonreg", "nbreg")) {
    a <- get(paste0(an, "Class"))$new(options = do.call(get(paste0(an, "Options"))$new, opts), data = z[0, , drop = FALSE])
    a$init()
    fit <- countreg_fit(z, "yzi", c("x1", "x2"), "f1", exposure = "months", model = if (an == "nbreg") "nb2" else "poisson",
                        seType = "oim", zeroInflated = TRUE, inflCovs = c("x2", "income"), inflFactors = "f1",
                        inflModelTerms = opts$inflModelTerms, transforms = list(income = "log"))
    expect_identical(unlist(a$results$coefs$rowKeys), fit$coefs$key, info = an)
    expect_identical(a$results$coefs$asDF$term, fit$coefs$label, info = an)
    expect_true(paste0("eq:inflate|", term_key_prod("cov:x2", "log:income")) %in% fit$coefs$key)
  }
  o <- read_sim_ordinal()
  mt <- list("x1", "x2", "f1", c("x1", "x2"), c("x2", "x2"))
  vt <- list(c("x1", "x2"), c("x2", "x2"))
  a <- ordregClass$new(options = ordregOptions$new(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", modelTerms = mt, varyTerms = vt),
                       data = o[0, , drop = FALSE])
  a$init()
  fit <- ordreg_fit(o, "y_ord_f", c("x1", "x2"), "f1", modelTerms = mt, varyTerms = vt)
  expect_setequal(unlist(a$results$coefs$rowKeys), fit$coefs$key)
  expect_identical(length(unlist(a$results$coefs$rowKeys)), nrow(fit$coefs))
})
