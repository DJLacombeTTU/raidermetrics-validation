# test-diag-headless-1.R
#
# 1.2.0's jamovi layer (DIAGNOSTICS_SPEC.md, Sections 3 to 8; R/diag_layer.R),
# headless, part 1: in every analysis, each new table with its options on
# equals the internal functions' values (R/ols_diag.R, R/binreg_diag.R,
# R/limreg_diag.R, R/panelreg_diag.R, R/diag_link.R, R/elasticities.R,
# R/plot_grid.R), and every footnote and title is word for word Section 8's
# wording (standing rule 3: a changed wording changes these copies). Part 2
# (test-diag-headless-2.R): the Notices, visibility, clearWith,
# recomputation, .init() on zero rows, incomplete option states and the
# render functions.

dh_root <- function() normalizePath(file.path(testthat::test_path(), "..", ".."), winslash = "/")
dh_cache <- new.env()
dh_data <- function(nm) {
  if (is.null(dh_cache[[nm]])) dh_cache[[nm]] <- syntax_omv(dh_root(), nm)$data
  dh_cache[[nm]]
}
dh_run <- function(an, data, ...) {
  opts <- do.call(get(paste0(an, "Options"))$new, list(...))
  a <- get(paste0(an, "Class"))$new(options = opts, data = data)
  a$run()
  a
}
dh_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
dh_cell <- function(table, key, col) unlist(table$getCell(rowKey = key, col)$footnotes)
dh_val <- function(table, key, col) table$getCell(rowKey = key, col)$value
dh_notices <- function(a) unname(vapply(Filter(function(it) inherits(it, "Notice"), a$results$items), function(n) n$content, character(1)))
# An analysis for the wording functions, which translate through self
dh_self <- function() olsClass$new(options = olsOptions$new(), data = data.frame(y = numeric(0)))

dh_el_notes <- c(
  kinds = paste("ey/ex: the percentage change in the prediction for a 1% change in x. dy/ex: divided by 100, the change in the",
                "prediction for a 1% change in x. ey/dx: times 100, the percentage change in the prediction for a one-unit change in x.",
                "Delta-method standard errors."),
  avg = "Averaged over the rows used.",
  means = "At the means of the covariates and the proportions of each factor level, with x at its mean.",
  factors = "Factors have no elasticity and are not listed.")

# The elasticity table's rows against el_compute() on the analysis's own
# plot context
dh_expect_elas <- function(t, tab, scaleLabels = NULL) {
  for (i in seq_len(nrow(tab))) {
    key <- paste(tab$variable[i], tab$kind[i], tab$scale[i], sep = "|")
    if (tab$ok[i]) {
      expect_equal(dh_val(t, key, "est"), tab$estimate[i], tolerance = 0, info = key)
      expect_equal(dh_val(t, key, "se"), tab$se[i], tolerance = 0, info = key)
      expect_equal(dh_val(t, key, "p"), tab$p[i], tolerance = 0, info = key)
    } else {
      expect_identical(dh_val(t, key, "est"), "", info = key)
    }
    expect_identical(dh_val(t, key, "kind"), c(eyex = "ey/ex", dyex = "dy/ex", eydx = "ey/dx")[[tab$kind[i]]])
    if (!is.null(scaleLabels)) expect_identical(dh_val(t, key, "eq"), scaleLabels[[tab$scale[i]]])
  }
}

test_that("Linear Regression: the diagnostics' tables, values and footnotes word for word", {
  d <- dh_data("sim_ols")
  a <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", bpTest = TRUE, whiteTest = TRUE, vif = TRUE, reset = TRUE,
              normTests = TRUE)
  r <- a$results
  dd <- ols_diag_design(ols_fit(d, "y", c("x1", "x2"), "f1"), d, "y", c("x1", "x2"), "f1")
  bp <- ols_diag_bp(dd, "fitted")
  wh <- ols_diag_white(dd)
  expect_identical(r$hetTests$asDF$test, c("Breusch\u2013Pagan", "White"))
  expect_equal(dh_val(r$hetTests, "bp", "chi2"), bp$stat, tolerance = 0)
  expect_identical(dh_val(r$hetTests, "bp", "df"), bp$df)
  expect_equal(dh_val(r$hetTests, "white", "p"), wh$p, tolerance = 0)
  expect_identical(dh_notes(r$hetTests), c("LM form, n R\u00b2 of the squared residuals: it does not assume normal errors.",
                                           "Robust and clustered standard errors are valid whether or not this test rejects.",
                                           "Breusch\u2013Pagan on the fitted values."))
  v <- ols_diag_vif(dd)
  expect_identical(r$vifTable$asDF$term, c(v$rows$label, "Mean VIF"))
  expect_equal(r$vifTable$asDF$vif, c(v$rows$vif, v$mean), tolerance = 0)
  expect_identical(dh_notes(r$vifTable), "Each VIF is how much collinearity inflates that coefficient's variance. No cutoff is a test.")
  re <- ols_diag_reset(dd)
  expect_equal(dh_val(r$resetTable, "reset", "f"), re$stat, tolerance = 0)
  expect_identical(dh_notes(r$resetTable), c("Powers 2 to 4 of the fitted values added to the model.",
                                             "A general check of functional form, not a test of any one alternative."))
  nm <- ols_diag_normality(dd)
  expect_identical(r$normTable$asDF$test, c("Skewness and kurtosis", "Shapiro\u2013Wilk"))
  expect_equal(dh_val(r$normTable, "sk", "chi2"), nm$sk$chi2, tolerance = 0)
  expect_equal(dh_val(r$normTable, "sw", "w"), nm$sw$W, tolerance = 0)
  expect_identical(dh_notes(r$normTable), "In large samples, inference on the coefficients does not rely on normal errors.")
  # Breusch-Pagan on the predictors; the terms note on the VIF table
  a2 <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", bpTest = TRUE, bpVars = "rhs", vif = TRUE,
               modelTerms = list("x1", "x2", "f1", c("x1", "x2")))
  expect_identical(dh_notes(a2$results$hetTests)[3], "Breusch\u2013Pagan on the predictors.")
  expect_identical(dh_notes(a2$results$vifTable)[2], paste(
    "Products, squares and factor-by-covariate terms are correlated with their own main effects, so their VIFs are large by",
    "construction. This reflects the terms, not a data problem; centering a covariate lowers them without changing the fit."))
  # clustered SEs blank both heteroskedasticity rows; weights blank them and
  # both normality rows; a log outcome adds the transformed note
  a3 <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "cluster_id", bpTest = TRUE,
               whiteTest = TRUE)
  expect_identical(dh_val(a3$results$hetTests, "bp", "chi2"), "")
  expect_identical(dh_cell(a3$results$hetTests, "bp", "chi2"),
                   "Not shown with clustered standard errors: the test assumes the observations are independent.")
  a4 <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", weights = "w", bpTest = TRUE, normTests = TRUE)
  expect_identical(dh_cell(a4$results$hetTests, "bp", "chi2"), "Not shown with probability weights: Breusch\u2013Pagan is defined for unweighted data.")
  expect_identical(dh_cell(a4$results$normTable, "sk", "chi2"),
                   "Not shown with probability weights: the skewness and kurtosis test is defined for unweighted data.")
  expect_identical(dh_cell(a4$results$normTable, "sw", "w"), "Not shown with probability weights: Shapiro\u2013Wilk is defined for unweighted data.")
  dl <- d[d$y > 0, ]
  a5 <- dh_run("ols", dl, dep = "y", covs = c("x1", "x2"), depTransform = "log", reset = TRUE)
  expect_identical(dh_cell(a5$results$resetTable, "reset", "f"), "Computed from the residuals of ln(y), the model fitted.")
})

test_that("Linear Regression: an exact fit, an intercept-only model, small samples and collinear powers", {
  d <- dh_data("sim_ols")[1:6, ]
  d$y <- 1 + 2 * d$x1
  a <- dh_run("ols", d, dep = "y", covs = "x1", bpTest = TRUE, reset = TRUE, normTests = TRUE, vif = TRUE)
  ex <- "Not computed: the model fits the data exactly, so the residuals are all zero."
  expect_identical(dh_cell(a$results$hetTests, "bp", "chi2"), ex)
  expect_identical(dh_cell(a$results$resetTable, "reset", "f"), ex)
  expect_identical(dh_cell(a$results$normTable, "sw", "w"), ex)
  expect_equal(dh_val(a$results$vifTable, ".mean", "vif"), 1)
  d2 <- dh_data("sim_ols")[1:6, ]
  a2 <- dh_run("ols", d2, dep = "y", bpTest = TRUE, vif = TRUE, normTests = TRUE)
  expect_identical(dh_cell(a2$results$hetTests, "bp", "chi2"), "Not computed: the test needs at least one predictor.")
  expect_identical(dh_cell(a2$results$vifTable, ".mean", "vif"), "Not computed: the test needs at least one predictor.")
  expect_identical(dh_cell(a2$results$normTable, "sk", "chi2"), "The skewness and kurtosis test needs at least 8 observations; this model has 6.")
  a6 <- dh_run("ols", dh_data("sim_ols")[1:3, ], dep = "y", normTests = TRUE)
  expect_identical(dh_cell(a6$results$normTable, "sw", "w"),
                   "The normal approximation behind the Shapiro\u2013Wilk p-value is most reliable for 4 to 2,000 observations and is stated for up to 5,000; this model has 3.")
  d3 <- dh_data("sim_ols")
  d3$b <- as.numeric(d3$x1 > 0)
  a3 <- dh_run("ols", d3, dep = "y", covs = "b", reset = TRUE)
  expect_identical(dh_cell(a3$results$resetTable, "reset", "f"),
                   "RESET not computed: the powers of the fitted values are collinear with the model's predictors.")
  expect_identical(dl_code_text(dh_self(), rm_note("sw_too_few", n = 2)), "Shapiro\u2013Wilk needs at least 3 residuals.")
})

test_that("Binary Regression: the ROC area, Hosmer-Lemeshow and its groups, the link test", {
  b <- dh_data("sim_binary")
  a <- dh_run("binreg", b, dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1", rocArea = TRUE, hlTest = TRUE,
              hlTable = TRUE, linkTest = TRUE)
  r <- a$results
  fit <- binreg_fit(b, "ybin_f", c("x1", "x2"), "f1", eventLevel = "Yes")
  dd <- binreg_diag_design(fit, b, "ybin_f", c("x1", "x2"), "f1", eventLevel = "Yes")
  ro <- binreg_diag_roc(dd)
  expect_equal(dh_val(r$rocArea, "area", "area"), ro$area, tolerance = 0)
  expect_equal(dh_val(r$rocArea, "area", "upper"), ro$upper, tolerance = 0)
  expect_identical(dh_notes(r$rocArea), sprintf("%s events and %s non-events. DeLong, DeLong and Clarke-Pearson's standard error; the interval is clipped to 0 and 1.",
                                                format(ro$n1, big.mark = ","), format(ro$n0, big.mark = ",")))
  hl <- binreg_diag_hl(dd, 10)
  expect_equal(dh_val(r$hlTest, "hl", "chi2"), hl$stat, tolerance = 0)
  expect_identical(dh_val(r$hlTest, "hl", "groups"), hl$groups)
  expect_identical(dh_notes(r$hlTest), "The result depends on the number of groups, and the test has low power: a large p-value is weak evidence of fit.")
  expect_identical(nrow(r$hlGroupsTable$asDF), nrow(hl$table))
  expect_equal(r$hlGroupsTable$asDF$exp1, hl$table$exp1, tolerance = 0)
  lk <- binreg_diag_link(dd)
  expect_identical(r$linkTest$asDF$term, c("Linear predictor", "Linear predictor\u00b2"))
  expect_equal(r$linkTest$asDF$est, lk$rows$estimate, tolerance = 0)
  expect_identical(dh_notes(r$linkTest), paste(
    "The model refitted on its linear predictor and its square. A small p-value for the square suggests a misspecified link",
    "or omitted terms; it is a general check, not a test of any one alternative."))
  # weights: the ROC area and Hosmer-Lemeshow blank
  aw <- dh_run("binreg", b, dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), seType = "robust", weights = "w", rocArea = TRUE,
               hlTest = TRUE)
  expect_identical(dh_cell(aw$results$rocArea, "area", "area"), "Not shown with probability weights: the ROC area is defined for unweighted data.")
  expect_identical(dh_cell(aw$results$hlTest, "hl", "chi2"), "Not shown with probability weights: Hosmer\u2013Lemeshow is defined for unweighted data.")
  # few groups
  b$x0 <- as.numeric(b$x1 > 0)
  a3 <- dh_run("binreg", b, dep = "ybin_f", eventLevel = "Yes", covs = "x0", hlTest = TRUE)
  expect_identical(dh_cell(a3$results$hlTest, "hl", "chi2"), "Not computed: the predicted probabilities form fewer than three groups.")
})

test_that("the link test in Fractional, Poisson, NB, Ordered and the Tobit family equals R/diag_link.R's", {
  fr <- dh_data("sim_fractional")
  a <- dh_run("fracreg", fr, dep = "stock_share", covs = c("x1", "x2"), factors = "f1", linkTest = TRUE)
  fit <- fracreg_fit(fr, "stock_share", c("x1", "x2"), "f1")
  expect_equal(a$results$linkTest$asDF$est, fracreg_diag_link(fracreg_diag_design(fit, fr, "stock_share", c("x1", "x2"), "f1"))$rows$estimate,
               tolerance = 0)
  cn <- dh_data("sim_count")
  for (an in c("poissonreg", "nbreg")) {
    a <- dh_run(an, cn, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed", linkTest = TRUE)
    model <- if (an == "poissonreg") "poisson" else "nb2"
    fit <- countreg_fit(cn, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model)
    lk <- countreg_diag_link(countreg_diag_design(fit, cn, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model))
    expect_equal(a$results$linkTest$asDF$z, lk$rows$z, tolerance = 0, info = an)
  }
  o <- dh_data("sim_ordinal")
  a <- dh_run("ordreg", o, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", linkTest = TRUE)
  expect_true(all(is.finite(a$results$linkTest$asDF$est)))
  tb <- dh_data("sim_tobit")
  a <- dh_run("tobitreg", tb, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15, linkTest = TRUE)
  fit <- limreg_fit(tb, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15)
  lk <- limreg_diag_link(limreg_diag_design(fit, tb, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15))
  expect_equal(a$results$linkTest$asDF$est, lk$rows$estimate, tolerance = 0)
  tr <- dh_data("sim_truncated")
  a <- dh_run("truncatedreg", tr, dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lower = 250, linkTest = TRUE)
  expect_true(all(is.finite(a$results$linkTest$asDF$z)))
  a <- dh_run("intreg", tb, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1", linkTest = TRUE)
  expect_true(all(is.finite(a$results$linkTest$asDF$z)))
})

test_that("the Tobit family: heteroskedasticity and the CM test, values and footnotes word for word", {
  tb <- dh_data("sim_tobit")
  a <- dh_run("tobitreg", tb, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15, hetTest = TRUE,
              cmTest = TRUE, cmReps = 99)
  r <- a$results
  fit <- limreg_fit(tb, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15)
  dd <- limreg_diag_design(fit, tb, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15)
  h <- limreg_diag_het(dd)
  expect_identical(dh_val(r$hetTest, "het", "test"), "Likelihood ratio")
  expect_equal(dh_val(r$hetTest, "het", "chi2"), h$stat, tolerance = 0)
  expect_identical(dh_notes(r$hetTest), paste(
    "Against \u03c3 varying with the predictors, \u03c3\u1d62 = \u03c3 exp(z\u1d62\u2032\u03b3). Unlike linear regression, Tobit estimates",
    "are inconsistent when \u03c3 is not constant."))
  cm <- limreg_diag_cm(dd, 99, 12345)
  expect_equal(dh_val(r$cmTest, "cm", "cm"), cm$stat, tolerance = 0)
  expect_equal(dh_val(r$cmTest, "cm", "p"), cm$p, tolerance = 0)
  expect_identical(dh_val(r$cmTest, "cm", "reps"), 99L)
  expect_identical(dh_val(r$cmTest, "cm", "test"), "Conditional moment: skewness and kurtosis")
  expect_identical(dh_notes(r$cmTest), c(
    "Unlike linear regression, Tobit estimates are inconsistent when the errors are not normal.",
    paste("Third and fourth moments of the errors against the normal model. The p-value is from a parametric bootstrap with 99",
          "replicates (seed 12345); the asymptotic \u03c7\u00b2 p-value rejects too often in samples of ordinary size.")))
  # robust SEs: the Wald form; clustered SEs: the CM row blank
  a2 <- dh_run("tobitreg", tb, dep = "contrib_pct", covs = c("x1", "x2"), upperOn = TRUE, upper = 15, seType = "cluster",
               cluster = "cluster_id", hetTest = TRUE, cmTest = TRUE)
  expect_identical(dh_val(a2$results$hetTest, "het", "test"), "Wald")
  expect_identical(dh_cell(a2$results$cmTest, "cm", "cm"), "Not shown with clustered standard errors: the bootstrap draws each row independently.")
  # interval regression names its own model in the notes
  a3 <- dh_run("intreg", tb, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), hetTest = TRUE)
  expect_identical(dh_notes(a3$results$hetTest), paste(
    "Against \u03c3 varying with the predictors, \u03c3\u1d62 = \u03c3 exp(z\u1d62\u2032\u03b3). Unlike linear regression, interval regression",
    "estimates are inconsistent when \u03c3 is not constant."))
  # the CM test's failure footnotes, word for word
  expect_identical(dl_code_text(dh_self(), rm_note("cm_failures", k = 3, B = 99, blank = FALSE)),
                   "3 of 99 bootstrap replicates could not be estimated and were left out.")
  expect_identical(dl_code_text(dh_self(), rm_note("cm_failures", k = 9, B = 99, blank = TRUE)),
                   "The p-value is not shown: 9 of 99 bootstrap replicates could not be estimated.")
  expect_identical(dl_code_text(dh_self(), rm_note("het_fit_failed")), paste(
    "The test is not available: the model with \u03c3 varying with the predictors could not be estimated. The results above are unaffected."))
  expect_identical(dl_code_text(dh_self(), rm_note("link_fit_failed")),
                   "The link test is not available: the model on the linear predictor and its square could not be estimated.")
  expect_identical(dl_code_text(dh_self(), rm_note("cm_no_grid")), paste(
    "Not computed: with two bound variables, the rows' intervals do not form one grid of cut points, so the bootstrap cannot turn",
    "each draw into an interval."))
})

test_that("Panel Regression: Wooldridge's row of Specification Tests, its note and units footnote", {
  pn <- dh_data("sim_panel_unbal")
  a <- dh_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
              specTests = TRUE, serialTest = TRUE)
  t <- a$results$specTests
  fit <- panelreg_fit(pn, "savings_pct", "household", "year", c("income_k", "debt_ratio"))
  s <- panelreg_diag_serial(panelreg_diag_design(fit, pn, "savings_pct", "household", "year", c("income_k", "debt_ratio")))
  expect_identical(dh_val(t, "serial", "test"), "Wooldridge test: no serial correlation")
  expect_equal(dh_val(t, "serial", "stat"), s$stat, tolerance = 0)
  expect_identical(dh_val(t, "serial", "df2"), s$df2)
  expect_identical(dh_cell(t, "serial", "test"), paste(
    "Tests the idiosyncratic errors for first-order serial correlation. Cluster-robust standard errors, the default, are valid",
    "whether or not there is serial correlation."))
  # under fixed effects with clustered SEs (the default) Specification Tests
  # has no row of its own, which hides it; the Wooldridge row shows it
  expect_true(t$visible)
  # with the option off, the 1.1.0 table has no new row, and stays hidden
  a0 <- dh_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"), specTests = TRUE)
  expect_false("serial" %in% unlist(a0$results$specTests$rowKeys))
  expect_false(a0$results$specTests$visible)
  expect_identical(dl_code_text(dh_self(), rm_note("serial_few_units", units = 1, left_out = 9, blank = TRUE)),
                   "Not computed: 1 units have three consecutive times; the test needs at least two.")
  expect_identical(dl_code_text(dh_self(), rm_note("serial_few_units", units = 40, left_out = 9, blank = FALSE)),
                   "9 units without three consecutive times were left out.")
  aw <- dh_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
               weights = "hh_weight", specTests = TRUE, serialTest = TRUE)
  expect_identical(dh_cell(aw$results$specTests, "serial", "stat")[1],
                   "Not shown with probability weights: Wooldridge's test is defined for unweighted data.")
})

test_that("the elasticity tables equal el_compute() in every analysis, with their titles and footnotes", {
  run_el <- function(an, data, fitfun, ctxfun, args, opts, scaleLabels = NULL) {
    a <- do.call(dh_run, c(list(an, data), opts, list(eyex = TRUE, dyex = TRUE, eydx = TRUE)))
    pc <- do.call(ctxfun, c(list(do.call(fitfun, c(list(data), args)), data), args))
    list(a = a, pc = pc)
  }
  d <- dh_data("sim_ols")
  x <- run_el("ols", d, ols_fit, ols_plot_context, list("y", c("x1", "x2"), "f1"), list(dep = "y", covs = c("x1", "x2"), factors = "f1"))
  t <- x$a$results$genElas
  expect_identical(t$title, "Average Elasticities")
  dh_expect_elas(t, el_compute(x$pc, df = x$pc$df)$table)
  expect_identical(t$getColumn("stat")$title, "t")
  dn <- dh_notes(t)
  expect_identical(dn[1:3], unname(dh_el_notes[c("kinds", "avg", "factors")]))
  expect_true(any(startsWith(dn, "Elasticities that divide by the prediction (ey/ex, ey/dx) are not shown: 49 predictions are at or below 0. dy/ex is shown.")))
  # at the means
  xm <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", eyex = TRUE, elasAt = "means")
  expect_identical(xm$results$genElas$title, "Elasticities at the Means")
  expect_identical(dh_notes(xm$results$genElas)[2], dh_el_notes[["means"]])
  # Binary: z
  b <- dh_data("sim_binary")
  x <- run_el("binreg", b, binreg_fit, binreg_plot_context, list("ybin_f", c("x1", "x2"), "f1", eventLevel = "Yes"),
              list(dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1"))
  dh_expect_elas(x$a$results$genElas, el_compute(x$pc)$table)
  expect_identical(x$a$results$genElas$getColumn("stat")$title, "z")
  # Ordered: a row per category, the Outcome column
  o <- dh_data("sim_ordinal")
  x <- run_el("ordreg", o, ordreg_fit, ordreg_plot_context, list("y_ord_f", c("x1", "x2"), "f1"), list(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1"))
  cats <- levels(o$y_ord_f)
  dh_expect_elas(x$a$results$genElas, el_compute(x$pc)$table, stats::setNames(as.list(cats), paste0("out", seq_along(cats))))
  expect_identical(x$a$results$genElas$getColumn("eq")$title, "Outcome")
  # Variable and Kind in one cell, Kind hidden (the owner's decision on V6's
  # Part 0 (c))
  expect_false(x$a$results$genElas$getColumn("kind")$visible)
  expect_identical(dh_val(x$a$results$genElas, "x1|eyex|out1", "variable"), "x1, ey/ex")
  expect_identical(dh_val(x$a$results$genElas, "x2|eydx|out3", "variable"), "x2, ey/dx")
  # the Tobit family: one table per statistic ticked, titled as its
  # marginal-effects table
  tb <- dh_data("sim_tobit")
  a <- dh_run("tobitreg", tb, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15, meXb = TRUE,
              meYstar = TRUE, eyex = TRUE, dyex = TRUE)
  pc <- limreg_plot_context(limreg_fit(tb, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15), tb, "contrib_pct",
                            c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15, stats = c("xb", "ystar"))
  res <- el_compute(pc, c("eyex", "dyex"))$table
  dh_expect_elas(a$results$elXb, res[res$scale == "xb", ])
  dh_expect_elas(a$results$elYstar, res[res$scale == "ystar", ])
  expect_identical(a$results$elXb$title, "Average Elasticities of the Latent Mean, E(contrib_pct*)")
  expect_identical(a$results$elYstar$title, "Average Elasticities of the Observed Mean, E(contrib_pct)")
  expect_false(a$results$elE$visible)
  am <- dh_run("tobitreg", tb, dep = "contrib_pct", covs = c("x1", "x2"), upperOn = TRUE, upper = 15, meE = TRUE, eydx = TRUE, elasAt = "means")
  expect_identical(am$results$elE$title, "Elasticities at the Means of the Mean Between the Limits, E(contrib_pct | 0 < contrib_pct < 15)")
  tr <- dh_data("sim_truncated")
  at <- dh_run("truncatedreg", tr, dep = "assets_k", covs = c("x1", "x2"), lower = 250, mePr = TRUE, eyex = TRUE)
  expect_identical(at$results$elPr$title, "Average Elasticities of the Probability of Being in the Sample, Pr(assets_k* > 250)")
  # Panel Regression under fixed effects: the average-unit note; a covariate
  # that does not vary within units blank, with 1.1.0's footnote
  pn <- dh_data("sim_panel")
  ap <- dh_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio", "educ_yrs"),
               eyex = TRUE, dyex = TRUE)
  tp <- ap$results$genElas
  expect_true("Levels for the average unit: the intercept is the average of the unit intercepts over the rows." %in% dh_notes(tp))
  expect_identical(dh_val(tp, "educ_yrs|dyex|", "est"), "")
  expect_identical(dh_cell(tp, "educ_yrs|dyex|", "est"), paste(
    "Not identified: computing it would set rows into a combination of levels with no observations, or would move a variable that",
    "does not vary within units. Left blank."))
  afd <- dh_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"), estimator = "fd",
                eyex = TRUE, dyex = TRUE)
  expect_true("Under first differences there is no predicted level, so ey/ex and ey/dx are not shown; dy/ex is." %in% dh_notes(afd$results$genElas))
})

test_that("the plotted-values tables are the plots' states, with their footnotes", {
  d <- dh_data("sim_ols")
  a <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", marginsPlot = TRUE, mpVar = "x1", mpLines = "f1", mpTable = TRUE,
              mpRange = "custom", mpMin = -10, mpMax = 10, effectPlot = TRUE, cmeFocal = "x1", cmeModerator = "x2", epTable = TRUE)
  r <- a$results
  st <- r$marginsPlot$state
  expect_identical(nrow(r$mpTable$asDF), nrow(st$rows))
  expect_equal(r$mpTable$asDF$est, st$rows$estimate, tolerance = 0)
  expect_identical(r$mpTable$getColumn("x")$title, "x1")
  expect_identical(r$mpTable$getColumn("line")$title, "f1")
  expect_identical(st$ylab, "E(y)")
  expect_identical(st$xlab, "x1")
  rg <- range(d$x1)
  expect_identical(dh_notes(r$mpTable), sprintf("The range -10 to 10 extends beyond the observed values of x1 (%s to %s). The curve there extrapolates beyond the data.",
                                               tl_num(rg[1]), tl_num(rg[2])))
  se <- r$effectPlot$state
  expect_equal(r$epTable$asDF$est, se$rows$estimate, tolerance = 0)
  expect_identical(se$ylab, "Effect of x1 on E(y)")
  expect_false(r$epTable$getColumn("line")$visible)
  expect_identical(dh_notes(r$epTable), "The band is pointwise: where it excludes zero, a test at that value of x2 rejects a zero effect at the band's level. It is not a band for the curve as a whole, and points found by scanning the curve overstate the evidence.")
  # a log axis with a range reaching 0: the points left out, the footnote
  tm <- dh_run("ols", d, dep = "y", covs = c("x1", "x2"), transforms = list(list(var = "x2", fn = "none"), list(var = "x1", fn = "ihs")),
               marginsPlot = TRUE, mpVar = "x1", mpTable = TRUE)
  expect_identical(nrow(tm$results$mpTable$asDF), 50L)
  # Binary: the probability's label; Ordered: panels and category labels
  b <- dh_data("sim_binary")
  ab <- dh_run("binreg", b, dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", effectPlot = TRUE,
               cmeFocal = "x1", cmeModerator = "x2", rocPlot = TRUE)
  expect_identical(ab$results$marginsPlot$state$ylab, "Pr(ybin_f = Yes)")
  expect_identical(ab$results$effectPlot$state$ylab, "Effect of x1 on Pr(ybin_f = Yes)")
  ro <- ab$results$rocPlot$state
  expect_identical(c(ro$xlab, ro$ylab), c("1 \u2212 specificity", "Sensitivity"))
  expect_identical(ro$caption, sprintf("Area under the ROC curve = %s", format(round(ro$area, 4), nsmall = 4)))
  o <- dh_data("sim_ordinal")
  ao <- dh_run("ordreg", o, dep = "y_ord_f", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", mpPanels = TRUE, mpTable = TRUE)
  so <- ao$results$marginsPlot$state
  expect_true(so$panels)
  expect_identical(so$ylab, "Probability")
  expect_identical(so$scale_labels, paste0("y_ord_f = ", levels(o$y_ord_f)))
  expect_identical(unique(ao$results$mpTable$asDF$eq), levels(o$y_ord_f))
  # the counts plot draws the frequency table, with the owner's labels
  cn <- dh_data("sim_count")
  ac <- dh_run("poissonreg", cn, dep = "late_payments", covs = c("x1", "x2"), exposure = "months_observed", countsPlot = TRUE, freqTable = TRUE)
  sc <- ac$results$countsPlot$state
  expect_identical(c(sc$xlab, sc$ylab), c("Count", "Share of rows"))
  expect_identical(sc$legend, c("Observed", "Predicted"))
  expect_equal(100 * sc$table$predicted, ac$results$freqTable$asDF$pred, tolerance = 1e-14)
  # the Q-Q plot's labels; with a log outcome, the transformed residuals
  aq <- dh_run("ols", d[d$y > 0, ], dep = "y", covs = "x1", depTransform = "log", qqPlot = TRUE)
  expect_identical(c(aq$results$qqPlot$state$xlab, aq$results$qqPlot$state$ylab), c("Normal quantiles", "Residuals of ln(y)"))
})

test_that("a covariate absorbed by fixed effects: the effect plot follows 1.1.0's CME table, the margins plot is blank (D13)", {
  # the owner's decision of 2026-11-23 (edge row D13): educ_yrs does not vary
  # within households, so fixed effects absorbs it
  pn <- dh_data("sim_panel")
  run <- function(...) dh_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year",
                              covs = c("income_k", "debt_ratio", "educ_yrs"), ...)
  nid <- paste("Some points set rows into a combination of levels with no observations, or move a variable that does not vary",
               "within units. They are not identified and are left out.")
  unused <- "needs a focal variable and a moderator from the model"
  blank <- function(x) all(is.na(x) | x == "")
  # an absorbed focal: drawn, every point blank, as the CME table's rows
  a1 <- run(cme = TRUE, cmeFocal = "educ_yrs", cmeModerator = "income_k", effectPlot = TRUE, epTable = TRUE)
  r1 <- a1$results
  expect_true(r1$effectPlot$visible)
  expect_identical(nrow(r1$effectPlot$state$rows), 50L)
  expect_false(any(r1$effectPlot$state$rows$ok))
  expect_identical(nrow(r1$epTable$asDF), 50L)
  expect_true(blank(r1$epTable$asDF$est))
  expect_true(nid %in% dh_notes(r1$epTable))
  expect_true(blank(r1$cme$asDF$est))
  expect_false(any(grepl(unused, dh_notices(a1), fixed = TRUE)))
  # an absorbed moderator: identified and drawn, equal to the CME table (no
  # interaction, so the effect of income_k is its coefficient at every value)
  a2 <- run(cme = TRUE, cmeFocal = "income_k", cmeModerator = "educ_yrs", effectPlot = TRUE, epTable = TRUE)
  r2 <- a2$results
  s2 <- r2$effectPlot$state$rows
  expect_true(all(s2$ok))
  expect_false(nid %in% dh_notes(r2$epTable))
  cm <- r2$cme$asDF
  expect_equal(s2$estimate, rep(cm$est[1], nrow(s2)), tolerance = 1e-12)
  expect_equal(s2$se, rep(cm$se[1], nrow(s2)), tolerance = 1e-12)
  expect_equal(cm$est, rep(cm$est[1], nrow(cm)), tolerance = 1e-12)
  expect_equal(r2$epTable$asDF$est, s2$estimate, tolerance = 0)
  # the margins plot: an absorbed axis variable, or Lines by, drawn blank
  a3 <- run(marginsPlot = TRUE, mpVar = "educ_yrs", mpTable = TRUE)
  r3 <- a3$results
  expect_true(r3$marginsPlot$visible)
  expect_false(any(r3$marginsPlot$state$rows$ok))
  expect_true(blank(r3$mpTable$asDF$est))
  expect_true(nid %in% dh_notes(r3$mpTable))
  a4 <- run(marginsPlot = TRUE, mpVar = "income_k", mpLines = "educ_yrs", mpTable = TRUE)
  expect_false(any(a4$results$marginsPlot$state$rows$ok))
  expect_true(nid %in% dh_notes(a4$results$mpTable))
  # pooled OLS keeps educ_yrs: identified, no footnote
  a5 <- run(estimator = "pooled", marginsPlot = TRUE, mpVar = "educ_yrs", mpTable = TRUE)
  expect_true(all(a5$results$marginsPlot$state$rows$ok))
  expect_false(nid %in% dh_notes(a5$results$mpTable))
})
