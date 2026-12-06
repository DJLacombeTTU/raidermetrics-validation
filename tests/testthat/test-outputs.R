# test-outputs.R
#
# 1.4.0, phase U4 (IMPROVEMENTS_SPEC.md, Sections 5 and 11.1): the Output
# columns of every analysis, through the analysis. An Output option cannot be
# set from R (it is not an argument: decision 1's exception), so each is
# enabled through its private option state (jamovi-traps, testing.md:
# enable_output(), checked on jmvcore 2.7.35 in U1). For each analysis:
#   - the row numbers are rownames(data)[fit$positions], also under
#     non-sequential row names (jamovi's under a filter);
#   - the values are the estimator's per-row values (Section 5.4): fitted,
#     residuals, the per-category matrix, Fractional Regression's y - G(x'b);
#   - the titles and descriptions are W3 to W11 (Section 15);
#   - Panel Regression's between and first-difference estimators write no
#     values, with the INFO W12, and keep the titles; its pooled, FE and RE
#     values satisfy Section 5.4's identities;
#   - Ordered Regression's generalized model writes negative probabilities
#     as computed (D-8);
#   - an option outside the fit's leaves the values as they are
#     (isNotFilled() FALSE after jmvcore's fromProtoBuf()), the title still
#     set; an option of the fit's clears them;
#   - the README's R route (Section 5.9) places the values as the column does.

out_data <- function(nm) syntax_omv(syntax_root(), nm)$data

# jamovi-traps' enable_output(): the option ticked, as jamovi sends it
out_enable <- function(opts, name, synced = list()) {
  p <- opts$.__enclos_env__$private
  p$.options[[name]]$value <- list(value = TRUE, synced = synced)
  p$.env[[name]] <- TRUE
  opts
}

out_new <- function(an, data, outs, ...) {
  o <- get(paste0(an, "Options"))$new(...)
  for (n in outs) o <- out_enable(o, n)
  get(paste0(an, "Class"))$new(options = o, data = data)
}

out_run <- function(an, data, outs, ...) {
  a <- out_new(an, data, outs, ...)
  a$init()
  a$run()
  a
}

out_priv <- function(a, name) a$results[[name]]$.__enclos_env__$private

out_notices <- function(a) unname(vapply(Filter(function(i) inherits(i, "Notice"), a$results$items), function(n) n$content, ""))

# One column: its row numbers, values, title and description
expect_out1 <- function(a, name, d, fit, values, title, desc, label = name) {
  p <- out_priv(a, name)
  expect_identical(p$.rowNums, as.integer(rownames(d)[fit$positions]), label = paste(label, "row numbers"))
  expect_identical(length(p$.values), 1L, label = paste(label, "one column"))
  expect_identical(p$.values[[1]], as.numeric(values), label = paste(label, "values"))
  expect_false(p$.stales[1], label = paste(label, "filled"))
  expect_identical(p$.titles, title, label = paste(label, "title"))
  expect_identical(p$.descriptions, desc, label = paste(label, "description"))
}

# Non-sequential row names with a missing value, as jamovi gives the data of
# a filter that hides a row
out_filtered <- function(d, v, r = 3L) {
  d[[v]][r] <- NA
  rownames(d) <- as.character(c(1:6, 8:(nrow(d) + 1)))
  d
}

test_that("Linear Regression: predicted values and residuals, filtered rows, the outcome transformed", {
  d <- out_filtered(out_data("sim_ols"), "x1")
  a <- out_run("ols", d, c("predictOV", "residsOV"), dep = "y", covs = c("x1", "x2"), factors = "f1")
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1")
  an <- "Linear Regression (Robust SE)"
  expect_out1(a, "predictOV", d, fit, fit$fitted, "Predicted values (y)",
              paste0(an, ": the fitted values x\u2032b, on the scale of y"))
  expect_out1(a, "residsOV", d, fit, fit$residuals, "Residuals (y)", paste0(an, ": the residuals, y minus the fitted value"))
  # the missing row (row name 3) and the hidden row 7 are not written
  expect_false(any(c(3L, 7L) %in% out_priv(a, "predictOV")$.rowNums))
  # the outcome transformed: the values on the scale fitted, its label
  a <- out_run("ols", d, c("predictOV", "residsOV"), dep = "y", covs = c("x1", "x2"), factors = "f1", depTransform = "ihs")
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1", depTransform = "ihs")
  expect_out1(a, "predictOV", d, fit, fit$fitted, "Predicted values (asinh(y))",
              paste0(an, ": the fitted values x\u2032b, on the scale of asinh(y)"))
  expect_out1(a, "residsOV", d, fit, fit$residuals, "Residuals (asinh(y))", paste0(an, ": the residuals, asinh(y) minus the fitted value"))
  # clustered SEs: the cluster's missing rows leave the sample (Section 5.2)
  dc <- d
  dc$cluster_id[10] <- NA
  a <- out_run("ols", dc, "predictOV", dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "cluster_id")
  fit <- ols_fit(dc, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id")
  expect_out1(a, "predictOV", dc, fit, fit$fitted, "Predicted values (y)", paste0(an, ": the fitted values x\u2032b, on the scale of y"))
  expect_false(rownames(dc)[10] %in% as.character(out_priv(a, "predictOV")$.rowNums))
  # off: nothing written; on or off, the same Notices (an Output adds none)
  a0 <- out_run("ols", d, character(0), dep = "y", covs = c("x1", "x2"), factors = "f1")
  a1 <- out_run("ols", d, c("predictOV", "residsOV"), dep = "y", covs = c("x1", "x2"), factors = "f1")
  expect_null(out_priv(a0, "predictOV")$.rowNums)
  expect_null(out_priv(a0, "predictOV")$.values[[1]])
  expect_identical(out_notices(a0), out_notices(a1))
})

test_that("the README's R route places the values as the column does (Section 5.9)", {
  d <- out_filtered(out_data("sim_ols"), "x2")
  # the README's block, run as printed, on d (helper-readme-terms.R reads it)
  env <- new.env(parent = globalenv())
  env$d <- d
  eval(parse(text = readme_terms_block("outputs-r")), envir = env)
  a <- out_run("ols", d, "predictOV", dep = "y", covs = c("x1", "x2"), factors = "f1")
  p <- out_priv(a, "predictOV")
  expect_identical(env$d$pred[match(as.character(p$.rowNums), rownames(d))], p$.values[[1]])
  expect_true(is.na(env$d$pred[3]))
  expect_identical(sum(!is.na(env$d$pred)), length(p$.rowNums))
})

test_that("Fractional Regression: the predicted mean and y - G(x'b)", {
  d <- out_filtered(out_data("sim_fractional"), "stock_share", 5L)
  a <- out_run("fracreg", d, c("predictOV", "residsOV"), dep = "stock_share", covs = c("x1", "x2"), factors = "f1")
  fit <- fracreg_fit(d, "stock_share", c("x1", "x2"), "f1")
  an <- "Fractional Regression (Logit/Probit)"
  expect_out1(a, "predictOV", d, fit, fit$fitted, "Predicted values (stock_share)", paste0(an, ": the predicted mean, G(x\u2032b)"))
  expect_out1(a, "residsOV", d, fit, d$stock_share[fit$positions] - fit$fitted, "Residuals (stock_share)",
              paste0(an, ": the residuals, stock_share minus the predicted mean"))
})

test_that("Binary Regression: the predicted probability of the event", {
  d <- out_data("sim_binary")
  a <- out_run("binreg", d, "probOV", dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1")
  fit <- binreg_fit(d, "ybin_f", c("x1", "x2"), "f1", eventLevel = "Yes")
  an <- "Binary Regression (Logit/Probit)"
  expect_out1(a, "probOV", d, fit, fit$fitted, "Predicted probability of Yes (ybin_f)",
              paste0(an, ": the predicted probability that ybin_f is Yes"))
  # a numeric 0/1 outcome, its default event
  a <- out_run("binreg", d, "probOV", dep = "ybin", covs = c("x1", "x2"), link = "probit")
  fit <- binreg_fit(d, "ybin", c("x1", "x2"), link = "probit")
  expect_out1(a, "probOV", d, fit, fit$fitted, "Predicted probability of 1 (ybin)", paste0(an, ": the predicted probability that ybin is 1"))
})

# Per-category columns (Section 5.7): keys "1" to "J", the titles and
# descriptions through set(), one row mapping
expect_out_multi <- function(a, d, fit, dep, an, label) {
  p <- out_priv(a, "probsOV")
  cats <- as.character(fit$fit$categories)
  J <- length(cats)
  expect_identical(ncol(fit$fitted), J, label = label)
  expect_identical(unlist(p$.keys), as.character(seq_len(J)), label = paste(label, "keys"))
  expect_identical(p$.rowNums, as.integer(rownames(d)[fit$positions]), label = paste(label, "row numbers"))
  for (j in seq_len(J)) expect_identical(p$.values[[j]], as.numeric(fit$fitted[, j]), label = paste(label, "values", j))
  expect_identical(p$.titles, sprintf("Predicted probability of %s (%s)", cats, dep), label = paste(label, "titles"))
  expect_identical(p$.descriptions, sprintf("%s: the predicted probability that %s is %s", an, dep, cats), label = paste(label, "descriptions"))
  expect_identical(p$.measureTypes, rep("continuous", J), label = label)
  expect_false(any(p$.stales), label = paste(label, "filled"))
}

test_that("Ordered Regression: one column per category, the generalized model's negative probabilities as computed", {
  d <- out_filtered(out_data("sim_ordinal"), "x2")
  an <- "Ordered Regression (Logit/Probit)"
  a <- out_run("ordreg", d, "probsOV", dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1")
  expect_out_multi(a, d, ordreg_fit(d, "y_ord_f", c("x1", "x2"), "f1"), "y_ord_f", an, "parallel")
  a <- out_run("ordreg", d, "probsOV", dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = "x2", link = "probit")
  expect_out_multi(a, d, ordreg_fit(d, "y_ord_f", "x1", "f1", vary = "x2", link = "probit"), "y_ord_f", an, "generalized")
  # the generalized model of test-ordreg-gen-edge.R's "cross" case (test
  # 549), whose probabilities go below 0 for some rows: written as computed
  # (D-8), the WARNING unchanged
  cr <- ordreg_cross_data()
  a <- out_run("ordreg", cr, "probsOV", dep = "y_cross", covs = "x2", vary = "x2")
  fit <- ordreg_fit(cr, "y_cross", character(0), character(0), vary = "x2")
  expect_gt(fit$fit$n_negative, 0)
  expect_out_multi(a, cr, fit, "y_cross", an, "negative")
  expect_true(any(unlist(out_priv(a, "probsOV")$.values) < 0))
  expect_true(any(grepl("negative", out_notices(a))))
})

test_that("Multinomial Regression: one column per category", {
  d <- out_filtered(out_data("sim_multinomial"), "x1", 9L)
  an <- "Multinomial Regression (Logit/Probit)"
  a <- out_run("mnreg", d, "probsOV", dep = "mode", covs = c("x1", "x2"), factors = "f1", baseLevel = "Bus")
  expect_out_multi(a, d, mnreg_fit(d, "mode", c("x1", "x2"), "f1", baseLevel = "Bus"), "mode", an, "logit")
  a <- out_run("mnreg", d, "probsOV", dep = "mode", covs = c("x1", "x2"), link = "probit")
  expect_out_multi(a, d, mnreg_fit(d, "mode", c("x1", "x2"), link = "probit"), "mode", an, "probit")
})

test_that("Poisson and Negative Binomial Regression: the predicted mean, with exposure, without one, an offset, zero inflation", {
  d <- out_filtered(out_data("sim_count"), "x2")
  d$lnm <- log(d$months_observed)
  a <- out_run("poissonreg", d, "meanOV", dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = "poisson", seType = "robust")
  expect_out1(a, "meanOV", d, fit, fit$fitted, "Predicted mean (late_payments)",
              "Poisson Regression: the expected count, exp(x\u2032b), at the row's exposure")
  # neither an exposure nor an offset: the fourth variant (the owner, U4, DECISION NEEDED 1 (b))
  a <- out_run("poissonreg", d, "meanOV", dep = "late_payments", covs = c("x1", "x2"), factors = "f1")
  fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", model = "poisson", seType = "robust")
  expect_out1(a, "meanOV", d, fit, fit$fitted, "Predicted mean (late_payments)",
              "Poisson Regression: the expected count, exp(x\u2032b)")
  a <- out_run("nbreg", d, "meanOV", dep = "late_payments", covs = c("x1", "x2"), factors = "f1", offset = "lnm")
  fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", offset = "lnm", model = "nb2", seType = "robust")
  expect_out1(a, "meanOV", d, fit, fit$fitted, "Predicted mean (late_payments)",
              "Negative Binomial Regression: the expected count, exp(x\u2032b + offset)")
  # zero-inflated, an inflation-only covariate with a missing value
  dz <- d
  dz$w[20] <- NA
  a <- out_run("nbreg", dz, "meanOV", dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
               zeroInflated = TRUE, inflCovs = "w")
  fit <- countreg_fit(dz, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2", seType = "robust",
                      zeroInflated = TRUE, inflCovs = "w")
  expect_out1(a, "meanOV", dz, fit, fit$fitted, "Predicted mean (late_payments_zi)",
              "Negative Binomial Regression, zero-inflated: the expected count, (1 \u2212 \u03c0)\u03bc")
  expect_false(rownames(dz)[20] %in% as.character(out_priv(a, "meanOV")$.rowNums))
})

test_that("Tobit, Truncated and Interval Regression: the linear prediction", {
  d <- out_filtered(out_data("sim_tobit"), "x1")
  a <- out_run("tobitreg", d, "xbOV", dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15)
  fit <- limreg_fit(d, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15)
  expect_out1(a, "xbOV", d, fit, fit$fitted, "Linear prediction (contrib_pct)", "Tobit Regression: x\u2032b, the mean of the latent outcome")
  a <- out_run("intreg", d, "xbOV", lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")
  fit <- limreg_fit(d, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi")
  expect_out1(a, "xbOV", d, fit, fit$fitted, "Linear prediction (contrib_lo, contrib_hi)",
              "Interval Regression: x\u2032b, the mean of the latent outcome")
  # bracket mode: the code's name in the title
  db <- d
  db$band <- int_band_code(db)
  a <- out_run("intreg", db, "xbOV", boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE,
               covs = c("x1", "x2"), factors = "f1")
  fit <- limreg_fit(db, NULL, c("x1", "x2"), "f1", model = "interval", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                    bracketLowOpen = TRUE)
  expect_out1(a, "xbOV", db, fit, fit$fitted, "Linear prediction (band)", "Interval Regression: x\u2032b, the mean of the latent outcome")
  dt <- out_filtered(out_data("sim_truncated"), "x2")
  a <- out_run("truncatedreg", dt, "xbOV", dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE, lower = 250)
  fit <- limreg_fit(dt, "assets_k", c("x1", "x2"), "f1", model = "truncated", lower = 250)
  expect_out1(a, "xbOV", dt, fit, fit$fitted, "Linear prediction (assets_k)",
              "Truncated Regression: x\u2032b, the mean of the outcome without truncation")
})

test_that("Panel Regression: pooled, FE and RE values and identities; between and first differences write none", {
  d <- out_data("sim_panel")
  d <- d[c(seq(900, 1, by = -2), seq(1, 900, by = 2)), ]   # rows out of order: the values are placed by row number
  d$income_k[11] <- NA
  covs <- c("income_k", "debt_ratio")
  run <- function(est, outs = c("xbOV", "residsOV"), ...)
    out_run("panelreg", d, outs, dep = "savings_pct", unit = "household", time = "year", covs = covs, estimator = est, ...)
  fitf <- function(est, ...) panelreg_fit(d, "savings_pct", "household", "year", covs, estimator = est, ...)
  an <- "Panel Regression"
  for (est in c("pooled", "fe", "re")) {
    e <- switch(est, pooled = "Pooled OLS", fe = "Fixed effects (within)", re = "Random effects (GLS)")
    a <- run(est)
    fit <- fitf(est)
    expect_out1(a, "xbOV", d, fit, fit$fitted, "Linear prediction (savings_pct)",
                if (est == "fe") paste0(an, ", ", e, ": x\u2032b, with the average of the unit intercepts") else paste0(an, ", ", e, ": x\u2032b"),
                label = est)
    expect_out1(a, "residsOV", d, fit, fit$residuals, "Residuals (savings_pct)",
                if (est == "pooled") paste0(an, ", ", e, ": savings_pct minus x\u2032b") else paste0(an, ", ", e, ": savings_pct minus x\u2032b and the unit's effect"),
                label = est)
    expect_false(any(grepl("saved for the pooled", out_notices(a))), label = est)
  }
  # Section 5.4's identities, on the rows of the sample in the order of the
  # values: pooled y - x'b; FE the within residual, as lm() with unit dummies
  # (and the time dummies the default fit has); RE y - x'b - lambda_i (ybar_i
  # - xbar_i'b), lambda_i = 1 - (1 - theta_i)^2
  s <- d[fitf("pooled")$positions, ]
  fp <- fitf("pooled")
  expect_equal(fp$residuals, s$savings_pct - fp$fitted, tolerance = 1e-12)
  ff <- fitf("fe")
  s <- d[ff$positions, ]
  # the analysis's default is no time effects
  expect_false(isTRUE(panelregOptions$new()$timeEffects))
  form <- savings_pct ~ income_k + debt_ratio + factor(household)
  expect_equal(ff$residuals, unname(stats::residuals(stats::lm(form, data = s))), tolerance = 1e-8)
  fr <- fitf("re")
  s <- d[fr$positions, ]
  e0 <- s$savings_pct - fr$fitted
  Ti <- stats::ave(rep(1, nrow(s)), s$household, FUN = sum)
  su2 <- fr$varcomp$sigma_u^2
  lambda <- Ti * su2 / (Ti * su2 + fr$varcomp$sigma_e^2)
  expect_equal(fr$residuals, e0 - lambda * stats::ave(e0, s$household), tolerance = 1e-8)
  expect_true(any(Ti < 6))   # the missing income_k leaves one unit with fewer rows
  # between and first differences: no values, the INFO, the titles kept
  for (est in c("be", "fd")) {
    a <- run(est)
    expect_true("Linear prediction and residuals are saved for the pooled, fixed-effects and random-effects estimators only, so the columns are left empty." %in%
                  out_notices(a), label = est)
    for (nm in c("xbOV", "residsOV")) {
      p <- out_priv(a, nm)
      expect_null(p$.rowNums, label = paste(est, nm))
      expect_null(p$.values[[1]], label = paste(est, nm))
      expect_true(p$.stales[1], label = paste(est, nm))
    }
    expect_identical(out_priv(a, "xbOV")$.titles, "Linear prediction (savings_pct)")
    expect_identical(out_priv(a, "residsOV")$.titles, "Residuals (savings_pct)")
    # no Output ticked: no Notice
    expect_false(any(grepl("saved for the pooled", out_notices(run(est, character(0))))), label = est)
  }
})

# jmvcore's Output$fromProtoBuf() with a stored, filled column: the values
# are kept when the options that changed are outside its clearWith, and
# cleared otherwise (Section 5.8). The stored element is the minimum
# fromProtoBuf() reads; synced names the column, as jamovi sets it
test_that("an option outside the fit's keeps the values; an option of the fit's clears them", {
  d <- out_data("sim_ols")
  kept <- function(changed) {
    a <- out_new("ols", d, character(0), dep = "y", covs = c("x1", "x2"), factors = "f1")
    out_enable(a$options, "predictOV", synced = list("1"))
    a$init()
    el <- list(outputs = list(outputs = list(list(name = "1", title = "Predicted values (y)", description = "", measureType = 0L,
                                                  stale = FALSE))),
               state = raw())
    a$results$predictOV$fromProtoBuf(el, changed, character(0))
    a
  }
  for (ch in c("ciWidth", "ci", "ame", "marginsPlot", "mpTable", "eyex", "bpTest"))
    expect_false(kept(ch)$results$predictOV$isNotFilled(), label = ch)
  for (ch in c("dep", "depTransform", "covs", "modelTerms", "transforms", "factors", "seType", "cluster", "weights"))
    expect_true(kept(ch)$results$predictOV$isNotFilled(), label = ch)
  # kept: run() writes no values, and sets the title and description again
  a <- kept("ciWidth")
  a$run()
  p <- out_priv(a, "predictOV")
  expect_null(p$.values[[1]])
  expect_identical(p$.titles, "Predicted values (y)")
  expect_identical(p$.descriptions, "Linear Regression (Robust SE): the fitted values x\u2032b, on the scale of y")
})
