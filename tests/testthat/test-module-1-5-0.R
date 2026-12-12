# test-module-1-5-0.R
#
# The module fixes of 1.5.0 (MODULE_1_5_0_SPEC.md): the branches of the new
# wordings that no older test reaches, and the behavior changes, each on the
# bundled data or on data simulated here. The texts are the specification's
# Section 2 (W numbers).

m15_root <- function() normalizePath(file.path(testthat::test_path(), "..", ".."), winslash = "/")
m15_data <- function(name) {
  source(file.path(m15_root(), "uitest", "read_omv.R"), local = TRUE)
  read_omv(file.path(m15_root(), "data", paste0(name, ".omv")))
}
m15_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
m15_notices <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
m15_cell_notes <- function(table, key, col) unlist(table$getCell(rowKey = key, col)$footnotes)
m15_cell <- function(table, key, col) table$getCell(rowKey = key, col)$value
chi_sq <- "\u03c7\u00b2"

test_that("cell_empty with one factor names the covariate that is 0 (W1, W3, W4; D3f-S1-06)", {
  d <- m15_data("sim_ols")
  lev <- levels(d$f1)[2]
  d$x2[d$f1 == lev] <- 0
  r <- ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", predMargins = TRUE,
           modelTerms = list("x1", "x2", "f1", c("f1", "x2")))
  n <- m15_notices(r)
  w1 <- grep(paste0("^x2 is 0 in every row used with f1 = ", lev, ", so .* cannot be estimated\\. Omitted\\.$"), n, value = TRUE)
  expect_length(w1, 1)
  expect_false(any(grepl("^No rows used have", n)))
  # the omitted row's footnote
  keys <- unlist(r$coefs$rowKeys)
  k <- keys[vapply(keys, function(k) identical(m15_cell(r$coefs, k, "est"), "omitted"), TRUE)]
  expect_length(k, 1)
  expect_identical(m15_cell_notes(r$coefs, k, "est"), "Omitted: this term is 0 in every row used.")
  # the margins that set rows into the level
  expect_true(paste0("x2 is 0 in every row used with f1 = ", lev,
                     ", so the margins that set rows into that level are not identified. They are left blank.") %in% n)
  # a log covariate is named as its column enters the product
  d$x2p <- exp(d$x2)
  r <- ols(d, dep = "y", covs = c("x1", "x2p"), factors = "f1",
           modelTerms = list("x1", "x2p", "f1", c("f1", "x2p")),
           transforms = list(list(var = "x2p", fn = "log")))
  expect_length(grep(paste0("^ln\\(x2p\\) is 0 in every row used with f1 = ", lev, ","), m15_notices(r)), 1)
})

test_that("the Tobit family's latent-mean footnotes with declared terms (W10, W11; D3f-S1-31)", {
  d <- m15_data("sim_tobit")
  base <- list(d, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE, lower = 0,
               meXb = TRUE, meE = TRUE)
  r0 <- do.call(tobitreg, base)
  expect_true("E(contrib_pct*) = xb, so these equal the coefficients." %in% m15_notes(r0$meXb))
  r1 <- do.call(tobitreg, c(base, list(modelTerms = list("x1", "x2", "f1", c("x1", "x1")))))
  expect_true(paste("E(contrib_pct*) = xb, so each effect is the derivative of xb, which combines the coefficients of",
                    "every term containing the covariate.") %in% m15_notes(r1$meXb))
  expect_false("E(contrib_pct*) = xb, so these equal the coefficients." %in% m15_notes(r1$meXb))
  expect_true(any(grepl("The latent mean moves one for one with xb; the other effects respond less, because only part of the distribution lies between the limits",
                        m15_notes(r1$meCompare), fixed = TRUE)))
  expect_true(any(grepl("moves one for one with the coefficient;", m15_notes(r0$meCompare), fixed = TRUE)))
  t1 <- truncatedreg(m15_data("sim_truncated"), dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE,
                     lower = 250, meXb = TRUE, meE = TRUE, modelTerms = list("x1", "x2", "f1", c("x1", "x2")))
  expect_true(any(grepl("The latent mean moves one for one with xb; the other effects respond less, because the sample holds only part",
                        m15_notes(t1$meCompare), fixed = TRUE)))
})

test_that("Panel Regression: first differences and the model test with time effects (W22, W23; D3f-S2-33, S3-45)", {
  d <- m15_data("sim_panel")
  pr <- function(...) panelreg(d, dep = "savings_pct", unit = "household", time = "year",
                               covs = c("income_k", "debt_ratio"), factors = "employment", ...)
  fd <- pr(estimator = "fd", timeEffects = TRUE)
  expect_true(paste("First differences of consecutive observations (time step 1). With time effects, the intercept is the",
                    "average change at 2020, the first time with a first difference, and each time effect is the difference",
                    "in the average change from it.") %in% m15_notes(fd$coefs))
  expect_true("First differences of consecutive observations (time step 1). The intercept is the average change per time step." %in%
              m15_notes(pr(estimator = "fd")$coefs))
  expect_true("F test of the slopes, the time effects included, using the selected standard errors." %in%
              m15_notes(pr(estimator = "fe", timeEffects = TRUE)$modelFit))
  expect_true("F test of the slopes, the time effects included, using the selected standard errors." %in% m15_notes(fd$modelFit))
  expect_true(paste0("Wald ", chi_sq, " test of the slopes, the time effects included, using the selected standard errors.") %in%
              m15_notes(pr(estimator = "re", timeEffects = TRUE)$modelFit))
  expect_true(paste0("Wald ", chi_sq, " test of the slopes, the time effects included and the unit means excluded (they have the Mundlak test).") %in%
              m15_notes(pr(estimator = "re", timeEffects = TRUE, mundlak = TRUE)$modelFit))
  expect_true("F test of the slopes, using the selected standard errors." %in% m15_notes(pr(estimator = "fe")$modelFit))
})

test_that("Linear Regression's weights box label (W12; D3f-S1-34)", {
  u <- readLines(file.path(m15_root(), "jamovi", "ols.u.yaml"), warn = FALSE)
  expect_true(any(grepl("label: Probability Weights (HC1 or CR1 only)", u, fixed = TRUE)))
  expect_false(any(grepl("Robust and Clustered SEs only", u, fixed = TRUE)))
  expect_false(any(grepl("HC1 and Clustered SEs only", u, fixed = TRUE)))
})

# D6b (2026-12-10): every weights box's label short enough for jamovi to
# show it whole at the panel's default width (W12, W40, W41)
test_that("every analysis's weights box has its 1.5.0 label (W12, W40, W41; D6b)", {
  want <- c(ols = "Probability Weights (HC1 or CR1 only)",
            panelreg = "Probability Weights (Pooled, FE or FD only)")
  for (a in c("binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg"))
    want[[a]] <- "Probability Weights (Robust/Clustered only)"
  for (a in names(want)) {
    u <- readLines(file.path(m15_root(), "jamovi", paste0(a, ".u.yaml")), warn = FALSE)
    labels <- trimws(sub("^\\s*label:", "", grep("^\\s*label: Probability Weights", u, value = TRUE)))
    expect_identical(labels, want[[a]], info = a)
  }
})

# ---- commit 3: behavior ----------------------------------------------------

test_that("Linear and Panel Regression's effects tables have the other analyses' footnotes (W25 to W28; D3f-S1-02)", {
  d <- m15_data("sim_ols")
  r <- ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "cluster_id",
           ame = TRUE, mem = TRUE, predMargins = TRUE, cme = TRUE, cmeFocal = "x1", cmeModerator = "x2")
  se <- r$coefs$notes[["seType"]]$note
  expect_match(se, "^Cluster-robust standard errors \\(CR1\\) by cluster_id")
  ame <- "Effects on the expected value of y. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."
  mem <- "Effects on the expected value of y. For a covariate, the derivative at the means; for a factor level, the change from the reference level at the means. Delta-method standard errors."
  at <- "Evaluated at the means of the covariates and at the proportions of each factor level in the sample."
  expect_identical(m15_notes(r$ame), c(se, ame))
  expect_identical(m15_notes(r$mem), c(se, mem, at))
  expect_identical(m15_notes(r$predMargins), c(se, "The average predicted value of y with every row set to the given level."))
  expect_identical(m15_notes(r$cme)[1], se)
  # the outcome as the model uses it
  rl <- ols(transform(d, yp = exp(y / 10)), dep = "yp", covs = c("x1", "x2"), depTransform = "log", ame = TRUE)
  expect_true(any(startsWith(m15_notes(rl$ame), "Effects on the expected value of ln(yp).")))
  # Panel Regression: the SE note, then the same footnotes; under fixed effects the average unit's too
  p <- panelreg(m15_data("sim_panel"), dep = "savings_pct", unit = "household", time = "year",
                covs = c("income_k", "debt_ratio"), factors = "employment", ame = TRUE, mem = TRUE, predMargins = TRUE,
                cme = TRUE, cmeFocal = "income_k", cmeModerator = "debt_ratio")
  pse <- p$coefs$notes[["se"]]$note
  expect_identical(m15_notes(p$ame), c(pse, sub("of y\\.", "of savings_pct.", ame)))
  expect_identical(m15_notes(p$mem), c(pse, sub("of y\\.", "of savings_pct.", mem), at))
  expect_identical(m15_notes(p$predMargins), c(pse, "The average predicted value of savings_pct with every row set to the given level.",
                                               "Levels for the average unit: the intercept is the average of the unit intercepts over the rows."))
  expect_identical(m15_notes(p$cme)[1], pse)
  # every other analysis's CME table names its standard errors, as its coefficients do
  b <- binreg(m15_data("sim_binary"), dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1",
              cme = TRUE, cmeFocal = "x1", cmeModerator = "x2")
  expect_identical(m15_notes(b$cme)[1], b$coefs$notes[["seType"]]$note)
  t <- tobitreg(m15_data("sim_tobit"), dep = "contrib_pct", covs = c("x1", "x2"), lowerOn = TRUE, lower = 0,
                cme = TRUE, cmeFocal = "x1", cmeModerator = "x2")
  expect_identical(m15_notes(t$cme)[1], t$coefs$notes[["seType"]]$note)
})

test_that("a factor moderator's typed values are ignored with a Notice (W29; D3f-S1-04)", {
  d <- m15_data("sim_ols")
  args <- list(d, dep = "y", covs = c("x1", "x2"), factors = "f1", cme = TRUE, cmeFocal = "x1", cmeModerator = "f1")
  r0 <- do.call(ols, args)
  for (txt in c("1, 2", "Low")) {
    r <- do.call(ols, c(args, list(cmeValues = txt)))
    expect_true("f1 is a factor, so its conditional effects are shown at each of its levels; the values in Moderator values are not used." %in%
                m15_notices(r), info = txt)
    expect_identical(r$cme$asDF, r0$cme$asDF, info = txt)
  }
  expect_false(any(grepl("Moderator values are not used", m15_notices(r0))))
  # the estimator gives the note
  f <- ols_fit(d, "y", c("x1", "x2"), "f1", cme = list(focal = "x1", moderator = "f1", values = c(1, 2)))
  expect_true("moderator_values_ignored" %in% vapply(f$notes, function(n) n$code, ""))
})

test_that("Ordered Regression's constraints test with Vary across thresholds (terms) only (D3f-S1-07)", {
  d <- m15_data("sim_ordinal")
  r <- ordreg(d, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1",
              modelTerms = list("x1", "x2", "f1", c("x1", "x2")), varyTerms = list(c("x1", "x2")))
  fit <- ordreg_fit(d, "y_ord_f", c("x1", "x2"), "f1", modelTerms = list("x1", "x2", "f1", c("x1", "x2")),
                    varyTerms = list(c("x1", "x2")))
  expect_true(r$constraints$visible)
  expect_equal(r$constraints$getCell(rowNo = 1, "chi2")$value, fit$fit$constraint_test$chi2, tolerance = 1e-12)
  expect_identical(r$constraints$getCell(rowNo = 1, "df")$value, as.integer(fit$fit$constraint_test$df))
  expect_false(ordreg(d, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1")$constraints$visible)
})

test_that("a difference of exactly 0 between conditional effects has a footnote (W30; D3f-S1-32)", {
  r <- ols(m15_data("sim_ols"), dep = "y", covs = c("x1", "x2"), factors = "f1", cme = TRUE, cmeFocal = "x1",
           cmeModerator = "x2", cmeDiff = TRUE)
  keys <- unlist(r$cmeDiff$rowKeys)
  expect_length(keys, 2)
  for (k in keys) {
    expect_equal(m15_cell(r$cmeDiff, k, "est"), 0)
    expect_identical(m15_cell_notes(r$cmeDiff, k, "stat"),
                     "The effect of x1 does not depend on x2 in this model, which has no product of the two, so the difference is exactly 0 and is not tested.")
  }
  # with the product the differences are tested, with no such footnote
  rp <- ols(m15_data("sim_ols"), dep = "y", covs = c("x1", "x2"), factors = "f1", cme = TRUE, cmeFocal = "x1",
            cmeModerator = "x2", cmeDiff = TRUE, modelTerms = list("x1", "x2", "f1", c("x1", "x2")))
  for (k in unlist(rp$cmeDiff$rowKeys)) expect_length(m15_cell_notes(rp$cmeDiff, k, "stat"), 0)
})

test_that("the Hausman footnote names the step that failed (W31, W32; D3f-S1-41)", {
  d <- m15_data("sim_panel")
  pr <- function() panelreg(d, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
                            factors = "employment", estimator = "re", hausman = TRUE, seType = "model")
  local({
    local_mocked_bindings(panelreg_within = function(...) stop("within"), .package = "raidermetrics")
    expect_true(any(startsWith(m15_notes(pr()$specTests), "The Hausman test is not available: fixed effects cannot be estimated on these data.")))
  })
  local({
    local_mocked_bindings(panelreg_hausman = function(...) stop("hausman"), .package = "raidermetrics")
    expect_true(any(startsWith(m15_notes(pr()$specTests), "The Hausman test is not available: its statistic could not be computed on these data.")))
  })
  expect_false(any(grepl("Hausman test is not available", m15_notes(pr()$specTests))))
})

test_that("the heteroskedasticity test's rank note, a factor's square, and R-squared with no slopes (W33, W34; D3f-S1-42, S4-20, S1-09)", {
  self <- tobitregClass$new(options = tobitregOptions$new(), data = data.frame(y = numeric(0)))
  expect_identical(dl_code_text(self, rm_note("het_rank", rank = 1L, q = 2L)),
                   "The test is not available: the robust variance of the 2 coefficients that let \u03c3 vary has rank 1, so their Wald test cannot be formed. The results above are unaffected.")
  d <- m15_data("sim_ols")
  msg <- tryCatch({ ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", modelTerms = list("x1", "x2", "f1", c("f1", "f1"))); "" },
                  error = function(e) conditionMessage(e))
  expect_identical(msg, "f1 is a factor, so it has no square or higher power: a power above 1 applies to covariates only. Set its power to 1.")
  expect_error(ols_fit(d, "y", c("x1", "x2"), "f1", modelTerms = list("x1", "x2", "f1", c("f1", "f1"))), class = "raidermetrics_reject")
  b <- binreg(m15_data("sim_binary"), dep = "ybin", eventLevel = NULL)
  expect_identical(b$modelFit$getCell(rowNo = 1, "r2p")$value, 0)
  expect_identical(binreg_fit(m15_data("sim_binary"), "ybin", character(0), character(0))$fit$r2_p, 0)
})

test_that("a term of more than two variables stops with its own message, naming the term, in every analysis (W39; D5e-F-05)", {
  msg <- function(expr) tryCatch({ force(expr); "" }, error = function(e) conditionMessage(e))
  w39 <- function(term) paste0(term, " is a product of more than two variables, but a term holds at most two: a product of two variables, or a covariate's square. Remove the term from the model.")
  three <- list("x1", "x2", "f1", c("x1", "x2", "f1"))
  label3 <- "x1 \u00d7 x2 \u00d7 f1"
  d <- m15_data("sim_ols")
  expect_identical(msg(ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", modelTerms = three)), w39(label3))
  # a power of 3 or more, and a covariate's transformation, in the label
  expect_identical(msg(ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", modelTerms = list("x1", "x2", "f1", c("x1", "x1", "x1")))),
                   w39("x1\u00b3"))
  expect_identical(msg(ols(d, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x2", "x2", "x1")),
                           transforms = list(list(var = "x2", fn = "ihs")))),
                   w39("asinh(x2)\u00b2 \u00d7 x1"))
  expect_error(ols_fit(d, "y", c("x1", "x2"), "f1", modelTerms = three), class = "raidermetrics_reject")
  expect_identical(msg(binreg(m15_data("sim_binary"), dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"), factors = "f1",
                              modelTerms = three)), w39(label3))
  expect_identical(msg(ordreg(m15_data("sim_ordinal"), dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", modelTerms = three)),
                   w39(label3))
  # in Vary across thresholds (terms), checked before the model's terms
  expect_identical(msg(ordreg(m15_data("sim_ordinal"), dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", modelTerms = three,
                              varyTerms = list(c("x1", "x2", "f1")))), w39(label3))
  expect_identical(msg(mnreg(m15_data("sim_multinomial"), dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1",
                             modelTerms = three)), w39(label3))
  expect_identical(msg(fracreg(m15_data("sim_fractional"), dep = "stock_share", covs = c("x1", "x2"), factors = "f1",
                               modelTerms = three)), w39(label3))
  dc <- m15_data("sim_count")
  expect_identical(msg(poissonreg(dc, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", modelTerms = three)), w39(label3))
  expect_identical(msg(nbreg(dc, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", modelTerms = three)), w39(label3))
  # in the inflation equation
  expect_identical(msg(poissonreg(dc, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", zeroInflated = TRUE,
                                  inflCovs = c("x1", "x2"), inflFactors = "f1", inflModelTerms = three)), w39(label3))
  dt <- m15_data("sim_tobit")
  expect_identical(msg(tobitreg(dt, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE, lower = 0,
                                upperOn = TRUE, upper = 15, modelTerms = three)), w39(label3))
  expect_identical(msg(truncatedreg(m15_data("sim_truncated"), dep = "assets_k", covs = c("x1", "x2"), factors = "f1",
                                    lowerOn = TRUE, lower = 250, modelTerms = three)), w39(label3))
  expect_identical(msg(intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1",
                              modelTerms = three)), w39(label3))
  expect_identical(msg(panelreg(m15_data("sim_panel"), dep = "savings_pct", unit = "household", time = "year",
                                covs = c("income_k", "debt_ratio"), factors = "employment",
                                modelTerms = list("income_k", "debt_ratio", "employment", c("income_k", "debt_ratio", "employment")))),
                   w39("income_k \u00d7 debt_ratio \u00d7 employment"))
  # a term of two variables is unchanged: a covariate's square still runs
  expect_identical(msg(ols(d, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x1")))), "")
})

# ---- commit 4: Panel Regression's predictive margins and the zero-SE guard --

test_that("Panel Regression: a factor omitted under fixed effects is omitted at every level of Predictive Margins (Section 10.7)", {
  d <- m15_data("sim_panel")
  r <- panelreg(d, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
                factors = c("employment", "region"), predMargins = TRUE, estimator = "fe")
  keys <- unlist(r$predMargins$rowKeys)
  reg <- keys[grepl(":region:", keys)]
  expect_length(reg, 4)
  why <- "Omitted: it does not vary within any unit, so fixed effects cannot estimate it."
  for (k in reg) {
    expect_identical(m15_cell(r$predMargins, k, "est"), "omitted", info = k)
    expect_identical(m15_cell_notes(r$predMargins, k, "est"), why, info = k)
  }
  # the employment margins are unchanged, and the coefficients' Notice is given
  emp <- keys[grepl(":employment:", keys)]
  expect_true(all(vapply(emp, function(k) is.numeric(m15_cell(r$predMargins, k, "est")), TRUE)))
  expect_true(any(grepl("^region: Midwest, region: South, region: West do not vary within any unit, so fixed effects cannot estimate their coefficients\\. Omitted\\.$",
                        m15_notices(r))))
  f <- panelreg_fit(d, "savings_pct", "household", "year", c("income_k", "debt_ratio"), c("employment", "region"),
                    predMargins = TRUE, estimator = "fe")
  pm <- f$pred_margins
  expect_true(all(pm$omitted[pm$variable == "region"]))
  expect_identical(unique(pm$omit_reason[pm$variable == "region"]), "time_invariant")
  expect_false(any(pm$omitted[pm$variable == "employment"]))
  # random effects estimate region, and its margins stay
  re <- panelreg_fit(d, "savings_pct", "household", "year", c("income_k", "debt_ratio"), c("employment", "region"),
                     predMargins = TRUE, estimator = "re")
  expect_false(any(re$pred_margins$omitted))
})

test_that("a standard error zero to numerical precision blanks its test, with a footnote (W35; Section 10.7)", {
  # the rule: J V J' at or below p eps (|J| sigma)^2
  V <- diag(c(4, 9))
  expect_identical(se_zero_numerical(matrix(c(1, 0), 1), V, 4), FALSE)
  expect_identical(se_zero_numerical(matrix(c(1, 1), 1), V, 1e-40), TRUE)
  expect_identical(se_zero_numerical(matrix(c(0, 0), 1), V, 0), FALSE)
  expect_identical(se_zero_numerical(matrix(c(1, -1), 1), V * NA, NA_real_), FALSE)
  # in the three delta-method tables: a contrast of two perfectly correlated estimates
  V2 <- matrix(c(1, 1, 1, 1), 2)
  J2 <- rbind(a = c(1, -1), b = c(1, 0))
  est <- c(a = 0.5, b = 2)
  for (tab in list(te_delta(est, J2, V2, 1.96)$table, binreg_delta_table(est, J2, V2, 1.96)$table,
                   ols_delta_table(est, J2, V2, 1.96, 100)$table)) {
    st <- if ("z" %in% names(tab)) tab$z else if ("t" %in% names(tab)) tab$t else tab$stat
    expect_true(is.na(st[1]) && is.na(tab$p[1]))
    expect_equal(st[2], 2)
    expect_false(is.na(tab$p[2]))
    expect_identical(tab$estimate, unname(est))
  }
  # the layer's footnote, on a row with a finite SE and a blank test; none on an exact zero
  # difference (its own footnote, W30) or on an ordinary row
  a <- olsClass$new(options = olsOptions$new(dep = "y", covs = c("x1", "x2"), ame = TRUE), data = m15_data("sim_ols"))
  a$run()
  k <- unlist(a$results$ame$rowKeys)
  layer_se_zero_note(a, a$results$ame, k[1], 1, 1e-9, NA_real_)
  expect_identical(m15_cell_notes(a$results$ame, k[1], "se"),
                   "The standard error is zero to numerical precision, so the test and its p-value are not shown.")
  # only the delta-method tables: a threshold's blank z (by design) gets no footnote
  o <- ordreg(m15_data("sim_ordinal"), dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1")
  for (kt in unlist(o$thresholds$rowKeys)) expect_length(m15_cell_notes(o$thresholds, kt, "se"), 0)
  layer_se_zero_note(a, a$results$coefs, unlist(a$results$coefs$rowKeys)[1], 1, 1e-9, NA_real_)
  expect_length(m15_cell_notes(a$results$coefs, unlist(a$results$coefs$rowKeys)[1], "se"), 0)
  layer_se_zero_note(a, a$results$ame, k[2], 0, 0, NaN)
  layer_se_zero_note(a, a$results$ame, k[2], 1, 0.5, 2)
  expect_length(m15_cell_notes(a$results$ame, k[2], "se"), 0)
})

# ---- commit 5: the Breusch-Pagan Notice ------------------------------------

test_that("the Breusch-Pagan Notice when the pooled residuals are negatively correlated within units (W36; D3f-S1-43)", {
  # the D3g verifier's design (jamovi_dev/d3g_work/verify/scratch_b6/p3.R, bw = 3, su = 0.2): within slope 3,
  # between slope -1, sd(u) 0.2; simulated here
  set.seed(11)
  n <- 200
  Tn <- 5
  id <- rep(1:n, each = Tn)
  yr <- rep(1:Tn, n)
  xb <- rnorm(n, 0, 10)[id]
  xw <- rnorm(n * Tn)
  xw <- xw - ave(xw, id)
  u <- rnorm(n, 0, 0.2)[id]
  e <- rnorm(n * Tn, 0, 0.5)
  d <- data.frame(id = factor(id), yr = yr, x = xb + xw, y = 3 * xw - 1 * xb + u + e)
  w36 <- paste("The residuals of the pooled regression are negatively correlated within units, so the Breusch\u2013Pagan",
               "test's evidence does not point toward unit effects, and its one-sided p-value does not apply here.")
  r <- panelreg(d, dep = "y", unit = "id", time = "yr", covs = "x", estimator = "re", seType = "model")
  expect_true(w36 %in% m15_notices(r))
  # the statistic keeps its form (xttest0's): from the pooled OLS residuals, with A above 0 here
  ep <- stats::resid(stats::lm(y ~ x, d))
  A <- 1 - sum(rowsum(ep, d$id)^2) / sum(ep^2)
  expect_gt(A, 0)
  N <- nrow(d)
  f <- panelreg_fit(d, "y", "id", "yr", "x", character(0), estimator = "re", seType = "model")
  expect_true(f$varcomp$sigma_u > 0)
  expect_equal(f$tests$lm$stat, N^2 / 2 * A^2 / (n * Tn^2 - N), tolerance = 1e-10)
  expect_equal(f$tests$lm$p, stats::pchisq(f$tests$lm$stat, 1, lower.tail = FALSE) / 2, tolerance = 1e-12)
  expect_true("bp_wrong_sign" %in% vapply(f$notes, function(nt) nt$code, ""))
  expect_equal(panelreg_lm_score_sign(ep, d$id), A, tolerance = 1e-12)
  # the bundled panel: positively correlated residuals, no Notice
  p <- panelreg(m15_data("sim_panel"), dep = "savings_pct", unit = "household", time = "year",
                covs = c("income_k", "debt_ratio"), factors = "employment", estimator = "re")
  expect_false(w36 %in% m15_notices(p))
  fp <- panelreg_fit(m15_data("sim_panel"), "savings_pct", "household", "year", c("income_k", "debt_ratio"), "employment",
                     estimator = "re")
  expect_false("bp_wrong_sign" %in% vapply(fp$notes, function(nt) nt$code, ""))
})
