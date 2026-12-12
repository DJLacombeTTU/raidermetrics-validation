# test-panelreg-headless.R
#
# The jamovi layer of Panel Regression, R/panelreg.b.R over
# R/panelreg_layer.R, called headless as an R user would call
# raidermetrics::panelreg() (PANEL_SPEC.md, Section 5):
# - test P-6, .init() on zero rows for each estimator, with and without time
#   effects and weights;
# - test P-3: every table equal to panelreg_fit()'s output, its visibility and
#   its footnotes word for word, for each estimator; the defaults; the
#   time-step note and its "not defined" form; Model Fit's columns; the
#   theta columns; Time Effects; Unit Means; the specification tests under
#   both SE types (P2-D1), the robust row against the Stata references; the
#   weights (P1-D2, P1-D3, P1-D8); stale disabled checkboxes; be_model_based;
#   the syntax-mode round trip;
# - every rejection and Notice code of panelreg_fit() with its message word
#   for word, each fired by data that cause it or, where no data reach it
#   through the layer, by a mocked estimator (bad_argument,
#   variable_not_found, and the classic Hausman test's not-positive-definite
#   form, which sigmamore does not produce on any data P0 found);
# - test P-8, jamovi's data-level weights.
# The R equivalent block (test P-9) is tested by
# test-panelreg-r-equivalent.R.

db <- pnl_data("b")
du <- pnl_data("u")
sig <- "\u03c3"
chi_sq <- "\u03c7\u00b2"
XT <- list(covs = c("income_k", "debt_ratio"), factors = "employment")
XA <- list(covs = c("income_k", "debt_ratio", "educ_yrs"), factors = c("employment", "region"))

table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
keys <- function(table) unlist(table$rowKeys)
# panelreg() quotes its variable arguments, so they are passed by do.call()
pr <- function(data, x = XT, ...) {
  do.call(raidermetrics::panelreg, c(list(data, dep = "savings_pct", unit = "household", time = "year"), x, list(...)))
}
fit_of <- function(data, x = XT, ...) {
  a <- list(...)
  panelreg_fit(data, "savings_pct", "household", "year", x$covs, x$factors,
               estimator = if (is.null(a$estimator)) "fe" else a$estimator, timeEffects = isTRUE(a$timeEffects),
               mundlak = isTRUE(a$mundlak), hausman = isTRUE(a$hausman),
               seType = if (is.null(a$seType)) "cluster" else a$seType, weights = a$weights)
}
reject_message <- function(...) tryCatch({ pr(...); NA_character_ }, error = conditionMessage)
# the rejection message for a code and its data, through a mocked estimator
mocked_message <- function(code, ...) {
  data <- list(...)
  local_mocked_bindings(panelreg_fit = function(...) do.call(rm_reject, c(list(code), data)), .package = "raidermetrics")
  reject_message(db)
}
cols6 <- function(table) {
  df <- table$asDF
  out <- df[c("est", "se", "stat", "p", "lower", "upper")]
  rownames(out) <- NULL
  out
}
fit_cols6 <- function(tab) {
  out <- tab[c("estimate", "se", "stat", "p", "lower", "upper")]
  names(out) <- c("est", "se", "stat", "p", "lower", "upper")
  rownames(out) <- NULL
  out
}
edge <- function(case) pnl_edge_data(case)

f_note <- "The F test of the unit effects assumes homoskedastic, independent errors, so it is shown only with model-based standard errors and no weights."
lm_note <- paste0("Tests ", sig, "u\u00b2 = 0 against ", sig, "u\u00b2 > 0, from the pooled OLS residuals (Baltagi and Li's form for unbalanced panels). When ",
                  sig, "u is estimated at 0, LM is reported as 0 with p = 1.")
robust_note <- "The fully robust Hausman test and the Mundlak test are the same test."
mundlak_note <- "A small p-value is evidence that the unit effects are correlated with the covariates, so random effects without the correction is inconsistent; fixed effects and the correction are consistent either way."
hausman_note <- paste0("Compares fixed and random effects over the coefficients they share, both variances scaled to the random-effects ", sig,
                       "; df is the rank of the difference of the variances.")
comp_note <- paste0(sig, "u is the standard deviation of the unit effects, ", sig, "e that of the idiosyncratic error, and \u03c1 = ", sig, "u\u00b2 / (",
                    sig, "u\u00b2 + ", sig, "e\u00b2), the share of the variance due to the unit effects.")
re_comp_note <- paste0("Swamy and Arora's estimates (Baltagi and Chang's form for unbalanced panels). \u03b8 = 1 - ", sig, "e / \u221a(Ti ", sig,
                       "u\u00b2 + ", sig, "e\u00b2) is the share of each unit's mean removed by the GLS transformation.")
se_note <- function(est, se, G = NULL, w = NULL) {
  note <- if (est == "be") "Model-based standard errors from the regression on the unit means. t tests with n - K degrees of freedom."
    else if (se == "cluster" && est == "fe")
      sprintf("Cluster-robust standard errors, clustered by unit (household, G = %d units), with the adjustment G/(G - 1) \u00d7 (N - 1)/(N - k - 1), k the slopes (the unit effects are not counted). They allow any correlation within a unit over time. t tests with G - 1 degrees of freedom.", G)
    else if (se == "cluster" && est == "re")
      sprintf("Cluster-robust standard errors, clustered by unit (household, G = %d units), from the GLS-transformed regression, with the adjustment G/(G - 1) \u00d7 (N - 1)/(N - K). z tests and normal-based confidence intervals.", G)
    else if (se == "cluster")
      sprintf("Cluster-robust standard errors, clustered by unit (household, G = %d units), with the adjustment G/(G - 1) \u00d7 (N - 1)/(N - K). They allow any correlation within a unit over time. t tests with G - 1 degrees of freedom.", G)
    else if (est == "fe") "Model-based standard errors: they assume independent errors with a constant variance. t tests with N - n - k degrees of freedom (n units, k slopes)."
    else if (est == "re") "Model-based standard errors from the GLS-transformed regression: they assume the random-effects model holds. z tests and normal-based confidence intervals."
    else "Model-based standard errors: they assume independent errors with a constant variance. t tests with N - K degrees of freedom."
  if (is.null(w)) note else paste(note, sprintf("Estimates are weighted by %s (probability weights, constant within units).", w))
}
model_note <- c(
  pooled = "Pooled OLS: one regression on all rows, ignoring the panel structure in the estimates.",
  fe = "Fixed effects: deviations from each unit's means. The intercept is the average of the unit intercepts over the rows.",
  re = "Random effects: GLS, with the unit effects uncorrelated with the covariates.",
  be = "Between: OLS on the unit means, one row per unit.")
r2_note <- c(
  fe = "R\u00b2 within is from the regression on deviations from unit means; R\u00b2 between and R\u00b2 overall are squared correlations of the fitted values (without the unit effects) with the unit means and with the outcome.",
  pooled = "R\u00b2 of the pooled regression.",
  fd = "R\u00b2 of the first-difference regression.",
  re = "Each R\u00b2 is the squared correlation of the fitted values with the outcome: within units, between unit means, and overall.",
  be = "Each R\u00b2 is the squared correlation of the fitted values with the outcome: within units, between unit means, and overall.")
f_test_note <- "F test of the slopes, using the selected standard errors."
chi_test_note <- paste0("Wald ", chi_sq, " test of the slopes, using the selected standard errors.")

# ---- Test P-6: .init() on zero rows -----------------------------------------------

test_that(".init() on zero rows builds the rows and keys panelreg_fit() produces, for every estimator", {
  for (est in c("fe", "pooled", "re", "be", "fd")) for (te in c(FALSE, TRUE)) for (w in list(NULL, "hh_weight")) {
    if (!is.null(w) && est %in% c("re", "be")) next
    label <- sprintf("%s%s%s", est, if (te) " two-way" else "", if (is.null(w)) "" else " weighted")
    fit <- fit_of(db, XA, estimator = est, timeEffects = te, weights = w)
    a <- panelregClass$new(options = panelregOptions$new(dep = "savings_pct", unit = "household", time = "year", covs = XA$covs,
                                                         factors = XA$factors, estimator = est, timeEffects = te, weights = w),
                           data = db[0, , drop = FALSE])
    a$init()
    expect_identical(nrow(a$data), 0L)
    r <- a$results
    expect_identical(keys(r$coefs), fit$coefs$key, info = label)
    expect_identical(r$coefs$asDF$term, fit$coefs$label, info = label)
    # the rows that need the data are added by .run()
    expect_length(keys(r$timeTable), 0)
    expect_length(keys(r$unitMeans), 0)
    expect_length(keys(r$specTests), 0)
    three <- est %in% c("fe", "re", "be")
    expect_identical(r$modelFit$getColumn("r2")$visible, !three, info = label)
    expect_identical(r$modelFit$getColumn("r2w")$visible, three, info = label)
    expect_identical(r$modelFit$getColumn("stat")$title, if (est == "re") paste("Wald", chi_sq) else "F", info = label)
    expect_identical(r$modelFit$getColumn("df2")$visible, est != "re", info = label)
    # no Units or Clusters column (the owner, P4)
    expect_identical(unname(vapply(r$modelFit$columns, function(c) c$name, "")), c("n", "r2", "r2w", "r2b", "r2o", "stat", "df1", "df2", "p"))
    expect_identical(r$coefs$getColumn("stat")$title, if (est == "re") "z" else "t", info = label)
    expect_identical(r$varComp$visible, est %in% c("fe", "re"), info = label)
    expect_identical(r$varComp$getColumn("theta")$visible, est == "re", info = label)
    expect_false(r$varComp$getColumn("thetaMin")$visible)
    expect_identical(r$unitMeans$visible, FALSE, info = label)
    expect_identical(r$timeTable$visible, te && est != "be", info = label)
    expect_identical(r$coefs$getColumn("lower")$superTitle, "95% Confidence Interval")
    # with time effects the model test's footnote says they are included (D3f-S3-45)
    test_note <- if (est == "re" && te) paste0("Wald ", chi_sq, " test of the slopes, the time effects included, using the selected standard errors.")
      else if (est == "re") chi_test_note
      else if (te && est != "be") "F test of the slopes, the time effects included, using the selected standard errors."
      else f_test_note
    expect_identical(table_notes(r$modelFit), unname(c(r2_note[[est]], test_note)), info = label)
    expect_identical(table_notes(r$coefs), unname(if (est == "fd") character(0) else model_note[[est]]), info = label)
  }
})

# ---- Test P-3: the defaults and every table -----------------------------------------

test_that("the defaults: fixed effects, cluster-robust SEs, the display checkboxes on; every table equals panelreg_fit()", {
  res <- pr(db)
  fit <- fit_of(db)
  expect_identical(cols6(res$coefs), fit_cols6(fit$coefs[!fit$coefs$omitted, ]))
  expect_identical(keys(res$coefs), fit$coefs$key)
  ps <- res$panelSummary$asDF
  expect_identical(unlist(ps[1, ]), c(units = 150, n = 900, tmin = 6, tmax = 6, gaps = 0, singletons = 0, tmean = 6)[names(ps)])
  expect_identical(table_notes(res$panelSummary), c("Time step: 1, inferred from the time variable.",
                                                     "Balanced: every unit is observed at every time."))
  mf <- res$modelFit$asDF
  expect_identical(mf$n, 900L)
  expect_identical(mf$r2w, fit$fit$r2_w)
  expect_identical(mf$r2b, fit$fit$r2_b)
  expect_identical(mf$r2o, fit$fit$r2_o)
  expect_identical(mf$stat, fit$fit$test_stat)
  expect_equal(c(mf$df1, mf$df2), c(fit$fit$test_df1, fit$fit$test_df2))
  expect_identical(mf$p, fit$fit$test_p)
  vc <- res$varComp$asDF
  expect_identical(c(vc$sigmaU, vc$sigmaE, vc$rho), c(fit$varcomp$sigma_u, fit$varcomp$sigma_e, fit$varcomp$rho))
  expect_identical(table_notes(res$varComp), c(comp_note, paste0(sig, "u is the standard deviation of the estimated unit effects.")))
  expect_identical(table_notes(res$coefs), c(model_note[["fe"]], se_note("fe", "cluster", 150), "Reference level of employment: Unemployed."))
  # the F test of the unit effects is not shown under cluster-robust SEs:
  # Specification Tests has no row, so it is hidden and the reason is a Notice
  expect_false(res$specTests$visible)
  expect_identical(notice_contents(res), f_note)
  expect_true(res$panelSummary$visible)
  expect_false(res$unitMeans$visible)
  expect_false(res$timeTable$visible)
})

test_that("each estimator's tables equal panelreg_fit(), with their footnotes, on both panels", {
  for (D in c("b", "u")) for (est in c("pooled", "fe", "re", "be", "fd")) for (se in c("cluster", "model")) {
    if (est == "be" && se == "cluster") next
    d <- if (D == "b") db else du
    x <- if (est %in% c("fe", "fd")) XT else XA
    label <- paste(D, est, se)
    res <- pr(d, x, estimator = est, seType = se)
    fit <- fit_of(d, x, estimator = est, seType = se)
    expect_identical(cols6(res$coefs), fit_cols6(fit$coefs[!fit$coefs$omitted, ]), info = label)
    mf <- res$modelFit$asDF
    expect_identical(mf$n, as.integer(fit$fit$n), info = label)
    if (est %in% c("pooled", "fd")) expect_identical(mf$r2, fit$fit$r2, info = label)
    else expect_identical(c(mf$r2w, mf$r2b, mf$r2o), c(fit$fit$r2_w, fit$fit$r2_b, fit$fit$r2_o), info = label)
    expect_identical(c(mf$stat, mf$p), c(fit$fit$test_stat, fit$fit$test_p), info = label)
    G <- fit$fit$n_clusters
    notes <- table_notes(res$coefs)
    expect_identical(notes[notes != "Reference level of employment: Unemployed." & notes != "Reference level of region: Northeast."],
                     c(if (est == "fd") character(0) else model_note[[est]], se_note(est, se, G),
                       if (est == "fd") "First differences of consecutive observations (time step 1). The intercept is the average change per time step."),
                     info = label)
    expect_identical(table_notes(res$panelSummary)[2],
                     if (D == "b") "Balanced: every unit is observed at every time." else "Unbalanced: units are observed at different numbers of times.")
    if (est == "fd") expect_identical(table_notes(res$panelSummary)[3],
                                      sprintf("First differences use %d pairs of consecutive observations.", fit$panel$fd_pairs))
    if (est == "re") {
      vc <- res$varComp
      expect_identical(vc$getColumn("theta")$visible, D == "b", info = label)
      expect_identical(vc$getColumn("thetaMin")$visible, D == "u", info = label)
      v <- vc$asDF
      if (D == "b") expect_identical(v$theta, fit$varcomp$theta)
      else expect_identical(c(v$thetaMin, v$thetaMed, v$thetaMax), c(fit$varcomp$theta_min, fit$varcomp$theta_median, fit$varcomp$theta_max))
      expect_identical(table_notes(vc), c(comp_note, re_comp_note))
      st <- res$specTests
      expect_identical(keys(st), "lm")
      expect_identical(st$asDF$test, "Breusch\u2013Pagan LM test for random effects")
      expect_identical(c(st$asDF$stat, st$asDF$p), c(fit$tests$lm$stat, fit$tests$lm$p))
      expect_identical(table_notes(st), lm_note)
    }
    if (est == "fe" && se == "model") {
      st <- res$specTests
      expect_identical(keys(st), "F_f")
      expect_identical(st$asDF$test, "F test that all unit effects are zero")
      expect_identical(c(st$asDF$stat, st$asDF$df1, st$asDF$df2, st$asDF$p),
                       c(fit$tests$F_f$stat, fit$tests$F_f$df1, fit$tests$F_f$df2, fit$tests$F_f$p))
    }
    if (est %in% c("pooled", "be", "fd")) expect_false(res$specTests$visible, info = label)
  }
})

test_that("the time-step note on every run, and its 'not defined' form", {
  res <- pr(edge("step2"), XT, estimator = "fd")
  expect_identical(table_notes(res$panelSummary)[1], "Time step: 2, inferred from the time variable.")
  expect_identical(table_notes(res$coefs)[2], "First differences of consecutive observations (time step 2). The intercept is the average change per time step.")
  # every unit observed once: the step is not defined
  res <- pr(edge("singletons"), XA, estimator = "pooled")
  expect_identical(table_notes(res$panelSummary), c("Time step: not defined (no unit has two time values).",
                                                     "Unbalanced: units are observed at different numbers of times."))
})

test_that("Time Effects: the time dummies' rows, the base footnote, and FD's base", {
  for (est in c("fe", "pooled", "re", "fd")) for (D in c("b", "u")) {
    d <- if (D == "b") db else du
    res <- pr(d, XT, estimator = est, timeEffects = TRUE)
    fit <- fit_of(d, XT, estimator = est, timeEffects = TRUE)
    tt <- res$timeTable
    expect_true(tt$visible)
    expect_identical(keys(tt), fit$time_effects$key)
    expect_identical(tt$asDF$term, fit$time_effects$label)
    expect_identical(cols6(tt), fit_cols6(fit$time_effects))
    expect_identical(table_notes(tt), c(se_note(est, "cluster", fit$fit$n_clusters),
                                        if (est == "fd") "Effects of each time relative to 2020, the first time with a first difference."
                                        else "Effects of each time relative to 2019."))
  }
  # Between has no time effects: the table is hidden, the checkbox disabled
  expect_false(pr(db, XA, estimator = "be", timeEffects = TRUE)$timeTable$visible)
})

test_that("Unit Means and the Mundlak row: footnotes, the owner's addition, and the terms without a mean", {
  for (D in c("b", "u")) for (se in c("model", "cluster")) {
    d <- if (D == "b") db else du
    res <- pr(d, XA, estimator = "re", mundlak = TRUE, seType = se)
    fit <- fit_of(d, XA, estimator = "re", mundlak = TRUE, seType = se)
    um <- res$unitMeans
    expect_true(um$visible)
    expect_identical(keys(um), fit$means$key)
    expect_identical(um$asDF$term, c("Mean of income_k", "Mean of debt_ratio", "Mean of employment: Part-time", "Mean of employment: Full-time"))
    expect_identical(cols6(um), fit_cols6(fit$means))
    expect_identical(table_notes(um), c(
      "The unit means of the time-varying covariates, over each unit's rows in the sample. With them the coefficients in Coefficients equal fixed effects' estimates; the means' coefficients measure how the unit effect moves with the covariates.",
      "The correction does not protect the coefficients of time-invariant covariates: if they are correlated with the unit effect, their estimates remain biased.",
      se_note("re", se, fit$fit$n_clusters),
      "educ_yrs, region: Midwest, region: South, region: West do not vary within units, so they have no mean term."))
    expect_identical(table_notes(res$modelFit)[2], paste0("Wald ", chi_sq, " test of the slopes, the unit means excluded (they have the Mundlak test)."))
    st <- res$specTests
    row <- if (se == "model") "mundlak" else "robust"
    expect_identical(keys(st), c("lm", row))
    expect_identical(st$asDF$test[2], if (se == "model") "Mundlak test: unit means jointly zero" else "Mundlak test (robust Hausman)")
    expect_identical(c(st$asDF$stat[2], st$asDF$df1[2], st$asDF$p[2]), c(fit$tests$mundlak$stat, fit$tests$mundlak$df, fit$tests$mundlak$p))
    expect_identical(table_notes(st), c(lm_note, if (se == "cluster") robust_note, mundlak_note))
  }
  # a single time-invariant covariate: the singular form
  res <- pr(db, list(covs = c("income_k", "educ_yrs"), factors = NULL), estimator = "re", mundlak = TRUE)
  expect_identical(table_notes(res$unitMeans)[4], "educ_yrs does not vary within units, so it has no mean term.")
})

test_that("the specification tests: Hausman and Mundlak rows under model-based SEs, one robust row under cluster-robust SEs (P2-D1)", {
  st_ref <- pnl_stata()
  stv <- function(D, case, q) st_ref$value[st_ref$data == D & st_ref$case == case & st_ref$quantity == q]
  for (D in c("b", "u")) {
    d <- if (D == "b") db else du
    # model-based: the classic Hausman row (with RE and with FE) and the
    # Mundlak row, separate
    for (est in c("re", "fe")) {
      res <- pr(d, XA, estimator = est, hausman = TRUE, seType = "model")
      fit <- fit_of(d, XA, estimator = est, hausman = TRUE, seType = "model")
      st <- res$specTests
      expect_identical(keys(st), c(if (est == "re") "lm" else "F_f", "hausman"))
      expect_identical(st$asDF$test[2], "Hausman test: fixed vs random effects")
      expect_identical(c(st$asDF$stat[2], st$asDF$df1[2], st$asDF$p[2]), c(fit$tests$hausman$stat, fit$tests$hausman$df, fit$tests$hausman$p))
      expect_parity(c(chi2 = st$asDF$stat[2]), c(chi2 = stv(D, "re_model", "haus_chi2")), paste(D, est, "classic Hausman against Stata"))
      expect_identical(table_notes(st), c(if (est == "re") lm_note, hausman_note))
    }
    res <- pr(d, XA, estimator = "re", mundlak = TRUE, hausman = TRUE, seType = "model")
    expect_identical(keys(res$specTests), c("lm", "mundlak", "hausman"))
    expect_identical(table_notes(res$specTests), c(lm_note, mundlak_note, hausman_note))
    # cluster-robust: one row, from the Hausman checkbox, the correction, or both
    for (opts in list(list(estimator = "fe", hausman = TRUE), list(estimator = "re", hausman = TRUE),
                      list(estimator = "re", mundlak = TRUE), list(estimator = "re", mundlak = TRUE, hausman = TRUE))) {
      label <- paste(D, paste(names(opts), unlist(opts), collapse = " "))
      res <- do.call(pr, c(list(d, XA), opts))
      st <- res$specTests
      expect_identical(keys(st), c(if (opts$estimator == "re") "lm", "robust"), info = label)
      at <- match("robust", keys(st))
      expect_identical(st$asDF$test[at], "Mundlak test (robust Hausman)", info = label)
      expect_parity(c(chi2 = st$asDF$stat[at]), c(chi2 = stv(D, "cre_cluster", "chi2_mundlak")), paste(label, "against Stata's clustered Mundlak test"))
      expect_parity(c(chi2 = st$asDF$stat[at]), c(chi2 = stv(D, "re_cluster", "hr_chi2")), paste(label, "against Stata's robust Hausman test"))
      expect_identical(table_notes(st), c(if (opts$estimator == "re") lm_note, robust_note, if (isTRUE(opts$mundlak)) mundlak_note,
                                          if (opts$estimator == "fe") f_note), info = label)
    }
  }
})

test_that("the F test of the unit effects is hidden under cluster-robust SEs and under weights", {
  res <- pr(db, XT, seType = "model")
  expect_identical(keys(res$specTests), "F_f")
  expect_length(notice_contents(res), 0)
  for (r in list(pr(db, XT), pr(db, XT, weights = "hh_weight"))) {
    expect_false(r$specTests$visible)
    expect_identical(notice_contents(r)[1], f_note)
  }
  # with another row the reason is a footnote instead
  res <- pr(db, XT, hausman = TRUE)
  expect_identical(keys(res$specTests), "robust")
  expect_identical(table_notes(res$specTests), c(robust_note, f_note))
})

test_that("weights: the rejections (P1-D2, P1-D3), the Hausman Notice, and the blanks with their footnotes (P1-D8)", {
  expect_identical(reject_message(db, XA, estimator = "re", weights = "hh_weight"),
                   "Random effects has no weighted form here. Probability weights are accepted by Pooled OLS, Fixed effects and First differences.")
  expect_identical(reject_message(db, XA, estimator = "re", mundlak = TRUE, weights = "hh_weight"),
                   "Random effects has no weighted form here. Probability weights are accepted by Pooled OLS, Fixed effects and First differences.")
  expect_identical(reject_message(db, XA, estimator = "be", weights = "hh_weight"),
                   "Between estimation has no weighted form here. Probability weights are accepted by Pooled OLS, Fixed effects and First differences.")
  for (est in c("pooled", "fe", "fd")) {
    expect_identical(reject_message(db, XT, estimator = est, weights = "hh_weight", seType = "model"),
                     "Probability weights require cluster-robust standard errors.")
  }
  for (D in c("b", "u")) {
    d <- if (D == "b") db else du
    res <- pr(d, XT, weights = "hh_weight", hausman = TRUE, timeEffects = TRUE)
    fit <- fit_of(d, XT, weights = "hh_weight", timeEffects = TRUE)
    expect_identical(notice_contents(res)[1:2], c(f_note,
      "The Hausman test needs random effects, which has no weighted form here, so it is not shown with probability weights."))
    expect_false(res$specTests$visible)
    mf <- res$modelFit$asDF
    expect_identical(mf$r2w, fit$fit$r2_w)
    # a blank cell ("") reads back as NA
    expect_true(all(is.na(c(mf$r2b, mf$r2o))))
    expect_identical(table_notes(res$modelFit)[3],
                     "R\u00b2 between and R\u00b2 overall are omitted with probability weights: they have no consistent weighted form. R\u00b2 within is weighted.")
    vc <- res$varComp$asDF
    expect_true(all(is.na(c(vc$sigmaU, vc$rho))))
    expect_identical(vc$sigmaE, fit$varcomp$sigma_e)
    expect_identical(table_notes(res$varComp)[3],
                     paste0(sig, "u and \u03c1 are omitted with probability weights: they have no consistent weighted form. ", sig, "e is weighted."))
    expect_identical(cols6(res$coefs), fit_cols6(fit$coefs[!fit$coefs$omitted, ]))
    sn <- se_note("fe", "cluster", fit$fit$n_clusters, "hh_weight")
    expect_identical(table_notes(res$coefs)[2], sn)
    expect_identical(table_notes(res$timeTable)[1], sn)
    # Pooled and FD keep their one R-squared, weighted
    for (est in c("pooled", "fd")) {
      r <- pr(d, XT, estimator = est, weights = "hh_weight")
      f <- fit_of(d, XT, estimator = est, weights = "hh_weight")
      expect_identical(r$modelFit$asDF$r2, f$fit$r2)
      expect_identical(table_notes(r$coefs)[if (est == "fd") 1 else 2], se_note(est, "cluster", f$fit$n_clusters, "hh_weight"))
    }
  }
})

test_that("stale disabled checkboxes are ignored, and Between's standard errors are model-based", {
  # the Mundlak correction ticked under FE: no means, no Mundlak row
  res <- pr(db, XT, mundlak = TRUE)
  expect_false(res$unitMeans$visible)
  expect_identical(cols6(res$coefs), cols6(pr(db, XT)$coefs))
  # the Hausman checkbox under pooled OLS
  res <- pr(db, XA, estimator = "pooled", hausman = TRUE)
  expect_false(res$specTests$visible)
  expect_length(notice_contents(res), 0)
  # Between with cluster-robust SEs chosen: model-based, with the Notice
  res <- pr(du, XA, estimator = "be")
  expect_identical(notice_contents(res), "Between estimation has model-based standard errors only, so they are used.")
  expect_identical(table_notes(res$coefs)[2], se_note("be", "model"))
  expect_identical(cols6(res$coefs), cols6(pr(du, XA, estimator = "be", seType = "model")$coefs))
})

test_that("syntax mode: the calls written, and run again, reproduce the tables", {
  src_of <- function(data, ...) {
    a <- panelregClass$new(options = panelregOptions$new(...), data = data)
    a$init()
    a$run()
    list(src = a$asSource(), res = a$results)
  }
  rerun <- function(src, data) {
    env <- new.env()
    env$data <- data
    eval(parse(text = src), envir = env)
  }
  x <- src_of(db, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"), factors = "employment")
  expect_identical(x$src, paste0("raidermetrics::panelreg(\n    data = data,\n    dep = savings_pct,\n    unit = household,\n",
                                 "    time = year,\n    covs = vars(income_k, debt_ratio),\n    factors = employment,\n    estimator = \"fe\")"))
  expect_identical(rerun(x$src, db)$coefs$asDF, x$res$coefs$asDF)
  # the specification's example
  y <- src_of(db, dep = "savings_pct", unit = "household", time = "year", covs = XA$covs, factors = XA$factors, estimator = "re",
              mundlak = TRUE, hausman = TRUE)
  expect_identical(y$src, paste0("raidermetrics::panelreg(\n    data = data,\n    dep = savings_pct,\n    unit = household,\n",
                                 "    time = year,\n    covs = vars(income_k, debt_ratio, educ_yrs),\n    factors = vars(employment, region),\n",
                                 "    estimator = \"re\",\n    mundlak = TRUE,\n    hausman = TRUE)"))
  again <- rerun(y$src, db)
  for (t in c("coefs", "unitMeans", "modelFit", "varComp", "specTests")) expect_identical(again[[t]]$asDF, y$res[[t]]$asDF, info = t)
  # time effects, model-based SEs and weights written when they differ from
  # the defaults
  z <- src_of(du, dep = "savings_pct", unit = "household", time = "year", covs = XT$covs, estimator = "fd", timeEffects = TRUE,
              weights = "hh_weight")
  expect_identical(z$src, paste0("raidermetrics::panelreg(\n    data = data,\n    dep = savings_pct,\n    unit = household,\n",
                                 "    time = year,\n    covs = vars(income_k, debt_ratio),\n    estimator = \"fd\",\n    timeEffects = TRUE,\n",
                                 "    weights = hh_weight)"))
  again <- rerun(z$src, du)
  expect_identical(again$timeTable$asDF, z$res$timeTable$asDF)
  m <- src_of(db, dep = "savings_pct", unit = "household", time = "year", covs = XT$covs, seType = "model")
  expect_true(grepl("\n    seType = \"model\")$", m$src))
})

# ---- Every rejection and Notice code ----------------------------------------------------

test_that("the panel's rejections, each with its counts and first unit or row", {
  expect_identical(reject_message(edge("dup"), XT), "Unit 1 has more than one row for time 2019. Each unit can have one row per time.")
  d <- edge("dup")
  d2 <- d[d$household == 2 & d$year == 2020, ]
  dd <- rbind(d, d2)
  expect_identical(reject_message(dd, XT),
                   "2 units have more than one row for the same time (the first is unit 1 at time 2019). Each unit can have one row per time.")
  expect_identical(reject_message(edge("noninteger"), XA, estimator = "pooled"),
                   "The time variable year must hold whole numbers; 1 value is not whole (2020.5 in row 6).")
  d <- db
  d$year[c(8, 20)] <- d$year[c(8, 20)] + 0.25
  expect_identical(reject_message(d, XT), "The time variable year must hold whole numbers; 2 values are not whole (the first is 2020.25 in row 8).")
  d <- db
  d$year <- as.character(d$year)
  d$year[3] <- "third"
  expect_identical(reject_message(d, XT), "The time variable year must hold numbers (for example years). Text values cannot be ordered in time.")
  expect_identical(reject_message(edge("wvary"), XT, weights = "hh_weight"),
                   "The probability weights must be the same in every row of a unit. They vary within 3 units (the first is unit 1).")
  d <- db
  d$hh_weight[2] <- d$hh_weight[2] + 1
  expect_identical(reject_message(d, XT, weights = "hh_weight"),
                   "The probability weights must be the same in every row of a unit. They vary within unit 1.")
  expect_identical(reject_message(edge("oneunit"), XT), "A panel needs at least two units; the data hold 1.")
  expect_identical(reject_message(edge("singletons"), XT),
                   "Fixed effects leaves no residual degrees of freedom: 30 observations, 30 units and 0 slopes.")
  expect_identical(reject_message(edge("nopairs"), XT, estimator = "fd"),
                   "No unit has observations at two consecutive times (time step 1), so first differences cannot be formed.")
  expect_identical(reject_message(edge("singletons"), XT, estimator = "fd"),
                   "No unit has observations at two times, so first differences cannot be formed.")
  expect_identical(reject_message(edge("singletons"), XA, estimator = "re"),
                   paste0("Random effects needs variation within units to estimate ", sig, "e: 30 observations, 30 units and 0 time-varying slopes leave no degrees of freedom."))
  # three units: Between and random effects need more units than terms
  d3 <- db[db$household %in% 1:3, ]
  expect_identical(reject_message(d3, XA, estimator = "be"),
                   "Between estimation needs more units (3) than terms in the regression on the unit means (3).")
  expect_identical(reject_message(d3, XA, estimator = "re"),
                   "Random effects needs more units (3) than terms in the regression on the unit means (3).")
  # pooled OLS with more coefficients than rows
  d2r <- db[db$household %in% 1:2 & db$year %in% 2019:2020, ]
  expect_identical(reject_message(d2r, XA, estimator = "pooled"),
                   "The model has 4 coefficients but only 4 complete rows, so it cannot be estimated.")
})

test_that("the shared rejections through the panel layer", {
  expect_identical(reject_message(db, list(covs = "savings_pct", factors = NULL)),
                   "Each variable can appear only once in the model: savings_pct.")
  d <- db
  d$year[5] <- Inf
  # an infinite time is treated as missing (1.1.0, INTERACTIONS_SPEC.md,
  # Section 5.1; until then non_finite); the Notice's wording is X6's
  fi <- panelreg_fit(d, "savings_pct", "household", "year", XT$covs, XT$factors)
  expect_identical(get_note(fi, "infinite_as_missing")$data, list(variable = "year", n = 1L))
  d <- db
  d$savings_pct <- NA_real_
  expect_identical(reject_message(d, XT), "There are no complete rows: every row has a missing value in at least one variable in the model.")
  expect_identical(reject_message(d, XT, weights = "hh_weight"),
                   "There are no rows to estimate: every row has a missing value in at least one variable in the model, or a probability weight that is zero or negative.")
  # codes no data reach through the layer, by a mocked estimator: a text
  # column in a numeric box is refused by jmvcore's option check before
  # .run(), and the unit and time are checked to exist by it too
  expect_identical(mocked_message("cov_not_numeric", variable = "income_k"),
                   "The covariate 'income_k' must be numeric. Move it to Factors if it is categorical.")
  expect_identical(mocked_message("dep_not_numeric", variable = "savings_pct"), "The dependent variable 'savings_pct' must be numeric.")
  expect_identical(mocked_message("weights_not_numeric", variable = "hh_weight"), "The probability weight 'hh_weight' must be numeric.")
  expect_identical(mocked_message("variable_not_found", variables = "hh_id"), "Variable not found in the data: hh_id.")
  expect_identical(mocked_message("bad_argument", argument = "estimator"), "The model could not be estimated.")
})

test_that("the panel's Notices, each with its counts", {
  # singleton_units (FE), with the plural and the singular
  res <- pr(du, XT, seType = "model")
  expect_identical(notice_contents(res),
                   "5 units have a single observation. They count among the units but do not contribute to the fixed-effects estimates.")
  d <- du[!(du$household %in% unique(du$household[ave(du$year, du$household, FUN = length) == 1])[-1]), ]
  expect_identical(notice_contents(pr(d, XT, seType = "model")),
                   "1 unit has a single observation. It counts among the units but does not contribute to the fixed-effects estimates.")
  # fd_rows_without_previous: gaps and singletons; gaps only; singletons only
  expect_identical(notice_contents(pr(du, XT, estimator = "fd")),
                   "Observations with no previous observation give no first difference: 160 follow a gap in their unit's times, and 5 are the only observation of their unit.")
  dg <- db[!(db$household == 1 & db$year == 2021), ]
  expect_identical(notice_contents(pr(dg, XT, estimator = "fd")),
                   "1 observation follows a gap in its unit's times, so it has no previous observation and gives no first difference.")
  dg <- db[!(db$household %in% 1:2 & db$year == 2021), ]
  expect_identical(notice_contents(pr(dg, XT, estimator = "fd")),
                   "2 observations follow a gap in their unit's times, so they have no previous observation and give no first difference.")
  ds <- rbind(db, transform(db[db$household == 1 & db$year == 2019, ], household = 999))
  expect_identical(notice_contents(pr(ds, XT, estimator = "fd")),
                   "1 unit has a single observation, so it has no previous observation and gives no first difference.")
  ds <- rbind(ds, transform(db[db$household == 2 & db$year == 2019, ], household = 998))
  expect_identical(notice_contents(pr(ds, XT, estimator = "fd")),
                   "2 units have a single observation, so they have no previous observation and give no first difference.")
  # time_invariant_omitted and no_time_varying, FE and FD; mundlak_none,
  # hausman_none
  xi <- list(covs = "educ_yrs", factors = "region")
  res <- pr(edge("tinv"), xi)
  expect_identical(notice_contents(res), c(f_note,
    "educ_yrs, region: Midwest, region: South, region: West do not vary within any unit, so fixed effects cannot estimate their coefficients. Omitted.",
    "No covariate varies within units, so fixed effects estimates no slopes; only the intercept is shown."))
  expect_true(is.na(res$modelFit$asDF$stat))
  expect_identical(notice_contents(pr(edge("tinv"), xi, estimator = "fd")), c(
    "educ_yrs, region: Midwest, region: South, region: West do not vary within any unit, so first differences cannot estimate their coefficients. Omitted.",
    "No covariate varies within units, so first differences estimates no slopes; only the intercept is shown."))
  expect_identical(notice_contents(pr(edge("tinv"), list(covs = "educ_yrs", factors = NULL), timeEffects = TRUE, seType = "model")), c(
    "educ_yrs does not vary within any unit, so fixed effects cannot estimate its coefficient. Omitted.",
    "No covariate varies within units, so fixed effects estimates no slopes."))
  expect_identical(notice_contents(pr(edge("tinv"), list(covs = "educ_yrs", factors = NULL), estimator = "fd", timeEffects = TRUE)), c(
    "educ_yrs does not vary within any unit, so first differences cannot estimate its coefficient. Omitted.",
    "No covariate varies within units, so first differences estimates no slopes."))
  res <- pr(edge("tinv"), xi, estimator = "re", mundlak = TRUE, hausman = TRUE)
  expect_identical(notice_contents(res), c(
    "No covariate varies within units, so the Mundlak correction adds no means and its test is not computed.",
    "Fixed and random effects share no time-varying coefficient, so the Hausman test cannot be computed."))
  expect_false(res$unitMeans$visible)
  expect_identical(keys(res$specTests), "lm")
  # sigma_u_zero: the Notice and the Variance Components footnote
  res <- pr(edge("negsu"), XA, estimator = "re")
  f <- fit_of(edge("negsu"), XA, estimator = "re")
  expect_identical(notice_contents(res)[1], sprintf(
    "The estimated variance of the unit effects is negative (%s), so it is set to 0: \u03b8 is 0 and random effects equals pooled OLS here.",
    format(f$varcomp$su2_raw, digits = 4)))
  expect_identical(table_notes(res$varComp)[3], paste0("The estimate of ", sig, "u\u00b2 was negative and is set to 0."))
  expect_identical(c(res$specTests$asDF$stat, res$specTests$asDF$p), c(0, 1))
  # few_clusters
  expect_identical(notice_contents(pr(edge("fewunits"), XT))[2],
                   "There are only 12 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution.")
  # the time effects with one time: hidden, with the Notice
  d1 <- db[db$year == 2019, ]
  expect_identical(notice_contents(pr(d1, XA, estimator = "pooled", timeEffects = TRUE)),
                   "There are no time effects: only one time is in the estimation sample.")
  d2 <- db[db$year %in% 2019:2020, ]
  res <- pr(d2, XT, estimator = "fd", timeEffects = TRUE)
  expect_false(res$timeTable$visible)
  expect_identical(notice_contents(res), "There are no time effects: only one time has a first difference.")
})

test_that("the shared Notices through the panel layer", {
  expect_identical(notice_contents(pr(edge("missing"), XT))[2], "4 rows were excluded because they have missing values.")
  expect_identical(notice_contents(pr(edge("wzero"), XT, weights = "hh_weight"))[2], "4 rows were excluded because their probability weights are zero.")
  expect_identical(notice_contents(pr(edge("wneg"), XT, weights = "hh_weight"))[2], "4 rows were excluded because their probability weights are negative.")
  res <- pr(edge("absentlevel"), XT)
  expect_identical(notice_contents(res)[2:3], c(
    "Levels of employment with no observations in the estimation sample are shown as omitted: Unemployed.",
    "The first level of employment has no observations in the estimation sample, so Part-time is the reference level."))
  d <- db
  d$employment <- factor(rep("Full-time", nrow(d)), levels = pnl_emp)
  res <- pr(d, XA, estimator = "pooled")
  expect_true("employment has only one level in the estimation sample, so it adds no coefficients." %in% notice_contents(res))
  # collinear_omitted, pooled and within
  d <- db
  d$income2 <- 2 * d$income_k
  res <- pr(d, list(covs = c("income_k", "income2"), factors = NULL), estimator = "pooled")
  expect_identical(notice_contents(res), "Omitted because of perfect collinearity with earlier terms: income2.")
  expect_identical(res$coefs$asDF$est[3], "omitted")
  res <- pr(d, list(covs = c("income_k", "income2"), factors = NULL), seType = "model")
  expect_identical(notice_contents(res), "Omitted because of perfect collinearity with earlier terms: income2.")
  # a dependent variable set to Nominal: its codes, with the Notice
  d <- db
  d$savings_pct <- structure(factor(round(d$savings_pct)), values = sort(unique(round(d$savings_pct))))
  expect_identical(notice_contents(pr(d, XT))[1],
                   "savings_pct is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable.")
  # a time variable set to Nominal (integer codes with labels): its values
  d <- db
  d$year <- structure(factor(d$year, labels = paste("Year", 2019:2024)), values = 2019:2024)
  expect_identical(cols6(pr(d, XT)$coefs), cols6(pr(db, XT)$coefs))
})

test_that("the classic Hausman test's not-positive-definite form (mocked: sigmamore gave none on any data P0 found)", {
  real <- fit_of(db, XA, estimator = "re", hausman = TRUE, seType = "model")
  bad <- real
  bad$tests$hausman$status <- "not_positive_definite"
  bad$tests$hausman$stat <- -3.2
  bad$tests$hausman$p <- NA_real_
  local_mocked_bindings(panelreg_fit = function(...) bad, .package = "raidermetrics")
  res <- pr(db, XA, estimator = "re", hausman = TRUE, seType = "model")
  st <- res$specTests$asDF
  expect_true(all(is.na(c(st$stat[2], st$df1[2], st$p[2]))))
  expect_identical(table_notes(res$specTests), c(lm_note, hausman_note,
    "The difference of the variances is not positive definite here, so the classic test is not valid. Choose cluster-robust standard errors for the robust form."))
})

# ---- Test P-8: jamovi's data-level weights ------------------------------------------

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  dl <- db
  attr(dl, "jmv-weights") <- dl$hh_weight
  res <- pr(dl, XT, seType = "model")
  plain <- pr(db, XT, seType = "model")
  expect_identical(notice_contents(res), "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(res$coefs$asDF, plain$coefs$asDF)
  expect_identical(res$modelFit$asDF, plain$modelFit$asDF)
  expect_identical(res$varComp$asDF, plain$varComp$asDF)
  expect_length(notice_contents(plain), 0)
})
