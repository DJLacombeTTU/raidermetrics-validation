# test-limreg-interval-headless.R
#
# The jamovi layer of interval regression, R/intreg.b.R over
# R/limreg_layer.R, called headless as an R user would call
# raidermetrics::intreg() (TOBIT_SPEC.md, Section 5): test I-7, .init() on
# zero rows against limreg_fit()'s keys, in both entry modes; test I-3, every
# table under the grid's SE, weight and limit cases equal to limreg_fit()'s
# output exactly, AME and MEM, with the titles and visibility, the defaults,
# LR and Wald, the hidden AIC and BIC under weights, the Bound Summary with
# zeros, the Brackets table, the margins' limits (me_limits_none,
# me_limits_order, clearWith, the enable rules), the footnotes word for word,
# and the syntax-mode round trip; every Notice and rejection of interval
# regression word for word, each fired by data that cause it, or, where no
# data can reach it through the layer, by a step limit or a mocked estimator
# (the I4 prompt: maximum_near_boundary, information_singular and
# ll0_not_converged by a step limit or a mock, bounds_not_numeric and the
# argument checks by a mock); and test I-10, jamovi's data-level weights. The
# R equivalent block (test I-9) is tested by
# test-limreg-interval-r-equivalent.R.

dt <- read_sim_tobit()
dmix <- read_sim_interval()
sig <- "\u03c3"
chi_sq <- "\u03c7\u00b2"
e <- read_sim_interval_edge()
st <- read_int_stata("stata_limreg_interval_edge.dta")

table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
keys <- function(table) unlist(table$rowKeys)
cols6 <- function(df) {
  out <- df[c("est", "se", "z", "p", "lower", "upper")]
  rownames(out) <- NULL
  out
}
fit_cols6 <- function(tab) {
  out <- tab[c("estimate", "se", "z", "p", "lower", "upper")]
  names(out) <- c("est", "se", "z", "p", "lower", "upper")
  rownames(out) <- NULL
  out
}
me_opts <- c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr")
all_me <- as.list(setNames(rep(TRUE, 4), me_opts))
lim_args <- function(lims) {
  if (is.null(lims)) return(list())
  list(meLowerOn = !is.na(lims[1]), meLower = if (is.na(lims[1])) 0 else lims[1],
       meUpperOn = !is.na(lims[2]), meUpper = if (is.na(lims[2])) 1 else lims[2])
}
# intreg() on the bands (or another data set with columns lo and hi), with a
# case's SEs and weights, as int_fit() fits them
run_int <- function(case, lims = NULL, data = int_data("band"), ...) {
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  do.call(raidermetrics::intreg, c(list(data, lowerBound = "lo", upperBound = "hi", covs = c("x1", "x2"), factors = "f1",
                                        seType = se, cluster = if (se == "cluster") "cluster_id",
                                        weights = if (grepl("pw_", case)) "w"), lim_args(lims), list(...)))
}
reject_message <- function(...) tryCatch({ raidermetrics::intreg(...); NA_character_ }, error = conditionMessage)
# the rejection message for a code and its data, through a mocked estimator
mocked_message <- function(code, ..., args = list(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1")) {
  data <- list(...)
  local_mocked_bindings(limreg_fit = function(...) do.call(rm_reject, c(list(code), data)), .package = "raidermetrics")
  do.call(reject_message, args)
}
# intreg() on an edge case of script 62
edge <- function(cs, ...) {
  x <- int_edge_case(e, st, cs)
  raidermetrics::intreg(x$d, lowerBound = "lo", upperBound = "hi", covs = x$covs, factors = x$factors, seType = x$se,
                        cluster = if (x$se == "cluster") "cluster_id", weights = if (x$weighted) "w", ...)
}
edge_message <- function(cs, ...) tryCatch({ edge(cs, ...); NA_character_ }, error = conditionMessage)
oim_note <- paste0("Model-based standard errors, from the observed information of the coefficients and ln ", sig,
                   " together. They assume that the model holds: e normal with a constant variance. z tests and normal-based confidence intervals.")
ame_note <- "The average over the rows of each covariate's derivative and each factor level's change from the reference level, with delta-method standard errors and z tests."
limits_note <- "The limits are those set under Marginal Effects, not the bounds of the data: each row's bounds describe what is known about that row, not a limit on y*."

# ---- Test I-7: .init() on zero rows ----------------------------------------------

test_that(".init() on zero rows builds the rows and keys limreg_fit() produces, in both entry modes", {
  d <- int_data("band")
  fit <- int_fit(d, "oim", c(0, 15))
  for (w in list(NULL, "w")) {
    label <- if (is.null(w)) "unweighted" else "weighted"
    a <- intregClass$new(options = intregOptions$new(lowerBound = "lo", upperBound = "hi", covs = c("x1", "x2"), factors = "f1",
                                                     weights = w, seType = if (is.null(w)) "oim" else "robust"),
                         data = d[0, , drop = FALSE])
    a$init()
    expect_identical(nrow(a$data), 0L)
    r <- a$results
    expect_identical(keys(r$coefs), fit$coefs$key, info = label)
    expect_identical(r$coefs$asDF$term, fit$coefs$label, info = label)
    for (o in me_opts) expect_identical(keys(r[[o]]), fit$coefs$key[-1], info = label)
    expect_identical(keys(r$meCompare), fit$coefs$key[-1], info = label)
    expect_identical(keys(r$boundSummary), c("exact", "interval", "no_lower", "no_upper"), info = label)
    expect_identical(r$boundSummary$asDF$group, c("Exact value (lower = upper)", "Interval (both bounds)", "No lower bound", "No upper bound"))
    expect_identical(r$boundSummary$getColumn("wpct")$visible, !is.null(w), info = label)
    expect_identical(r$modelFit$getColumn("aic")$visible, is.null(w), info = label)
    expect_identical(r$scale$asDF$param, c(paste("ln", sig), sig), info = label)
    expect_false(r$brackets$visible)
    expect_false(r$meCompare$visible, info = label)
  }
  # bracket mode: the Brackets rows come from the cut points, before the fit
  db <- transform(d, band = int_band_code(d))
  a <- intregClass$new(options = intregOptions$new(boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                                                   bracketLowOpen = TRUE, covs = c("x1", "x2"), factors = "f1"),
                       data = db[0, , drop = FALSE])
  a$init()
  bt <- a$results$brackets
  expect_true(bt$visible)
  expect_identical(keys(bt), as.character(1:6))
  # an open end is a blank cell
  expect_identical(bt$asDF$lower, c(NA, 0, 3, 6, 10, 15))
  expect_identical(bt$asDF$upper, c(0, 3, 6, 10, 15, NA))
  expect_false(bt$getColumn("label")$visible)
  expect_false(bt$getColumn("wpct")$visible)
  expect_identical(keys(a$results$coefs), fit$coefs$key)
  # a jamovi integer variable with labels shows the Label column; cut points
  # that cannot be read leave the table empty
  dz <- db[0, , drop = FALSE]
  dz$band <- structure(factor(character(0), levels = c("None", "Under 3", "3-6", "6-10", "10-15", "15+")), values = 1:6)
  a <- intregClass$new(options = intregOptions$new(boundsMode = "brackets", bracketCode = "band", cutPoints = "0, x"), data = dz)
  a$init()
  expect_true(a$results$brackets$getColumn("label")$visible)
  expect_length(keys(a$results$brackets), 0)
})

test_that(".init(): the titles, and the three statistics that need a limit hidden without a valid one", {
  init <- function(...) {
    a <- intregClass$new(options = intregOptions$new(lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", ...),
                         data = dt[0, ])
    a$init()
    a$results
  }
  r <- init(meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE, meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15)
  expect_identical(r$meXb$title, "Marginal Effects on the Latent Mean, E(y*)")
  expect_identical(r$meYstar$title, "Marginal Effects on the Observed Mean, E(y)")
  expect_identical(r$meE$title, "Marginal Effects on the Mean Between the Limits, E(y | 0 < y < 15)")
  expect_identical(r$mePr$title, "Marginal Effects on the Probability Between the Limits, Pr(0 < y < 15)")
  for (o in me_opts) expect_true(r[[o]]$visible)
  expect_true(r$meCompare$visible)
  expect_identical(init(meE = TRUE, meLowerOn = TRUE, meLower = 2)$meE$title,
                   "Marginal Effects on the Mean Between the Limits, E(y | y > 2)")
  expect_identical(init(mePr = TRUE, meUpperOn = TRUE, meUpper = 12.5)$mePr$title,
                   "Marginal Effects on the Probability Between the Limits, Pr(y < 12.5)")
  # no limit, or the limits in the wrong order: hidden, and so are their
  # comparison columns; the latent mean alone gives no comparison
  for (r in list(init(meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE),
                 init(meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE, meLowerOn = TRUE, meLower = 15, meUpperOn = TRUE, meUpper = 0))) {
    expect_true(r$meXb$visible)
    for (o in me_opts[-1]) expect_false(r[[o]]$visible)
    for (s in c("ystar", "e", "pr")) expect_false(r$meCompare$getColumn(s)$visible)
    expect_false(r$meCompare$visible)
    expect_identical(r$meE$title, "Marginal Effects on the Mean Between the Limits, E(y | a < y < b)")
  }
  # two statistics with one limit: the comparison is shown
  expect_true(init(meXb = TRUE, mePr = TRUE, meLowerOn = TRUE)$meCompare$visible)
})

# ---- Test I-3: the tables against limreg_fit() -------------------------------------

grid <- list(c("oim", "two"), c("oim", "lower"), c("oim", "upper"), c("robust", "two"), c("cluster", "two"),
             c("pw_robust", "two"), c("pw_cluster", "lower"))
for (g in grid) {
  test_that(paste("bands", g[1], g[2], ": every table equals limreg_fit()'s output"), {
    case <- g[1]
    lims <- int_lims[[g[2]]]
    fit <- int_fit(int_data("band"), case, lims)
    weighted <- grepl("pw_", case)
    for (type in c("ame", "mem")) {
      res <- do.call(run_int, c(list(case, lims, meType = type), all_me))
      f <- fit$fit
      mf <- res$modelFit$asDF
      expect_identical(mf$n, f$n)
      expect_identical(mf$ll, f$ll)
      expect_identical(mf$chi2, f$chi2)
      expect_identical(mf$df, as.integer(f$chi2_df))
      expect_identical(mf$p, f$chi2_p)
      if (!weighted) expect_identical(c(mf$aic, mf$bic), c(f$aic, f$bic))
      expect_identical(res$modelFit$getColumn("aic")$visible, !weighted)
      expect_identical(res$modelFit$getColumn("chi2")$title, if (case == "oim") paste("LR", chi_sq) else paste("Wald", chi_sq))
      expect_identical(res$modelFit$getColumn("ll")$title, if (weighted) "Log pseudolikelihood" else "Log likelihood")
      expect_equal(cols6(res$coefs$asDF), fit_cols6(fit$coefs), tolerance = 0)
      sc <- res$scale$asDF
      expect_identical(c(sc$est, sc$se, sc$lower, sc$upper), c(fit$scale$estimate, fit$scale$se, fit$scale$lower, fit$scale$upper))
      for (s in names(me_opts)) {
        expect_true(res[[me_opts[[s]]]]$visible)
        expect_equal(cols6(res[[me_opts[[s]]]]$asDF), fit_cols6(fit$margins[[s]][[type]]), tolerance = 0)
        expect_identical(res$meCompare$asDF[[s]], fit$margins[[s]][[type]]$estimate)
      }
      expect_true(res$meCompare$visible)
      bs <- res$boundSummary$asDF
      expect_identical(bs$n, fit$summary$n)
      expect_identical(bs$pct, fit$summary$percent)
      if (weighted) expect_identical(bs$wpct, fit$summary$w_percent)
      expect_false(res$brackets$visible)
    }
  })
}

test_that("exact values and current status data: the Bound Summary with its zeros", {
  for (data in c("mix", "cs")) {
    d <- int_data(data)
    fit <- int_fit(d, "oim", c(0, 15))
    res <- do.call(run_int, c(list("oim", c(0, 15), data = d), all_me))
    expect_equal(cols6(res$coefs$asDF), fit_cols6(fit$coefs), tolerance = 0)
    expect_identical(res$boundSummary$asDF$n, fit$summary$n)
    if (data == "mix") expect_gt(res$boundSummary$asDF$n[1], 0L)
    if (data == "cs") expect_identical(res$boundSummary$asDF$n[1:2], c(0L, 0L))
  }
  band <- raidermetrics::intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")
  expect_identical(band$boundSummary$asDF$n, c(0L, 1246L, 583L, 171L))
})

test_that("bracket mode: the Brackets table, and the fit equal to the bounds' exactly", {
  d <- transform(int_data("band"), band = int_band_code(int_data("band")))
  for (case in c("oim", "pw_cluster")) {
    fit <- int_fit(d, case, c(0, 15))
    se <- if (case == "oim") "oim" else "cluster"
    res <- do.call(raidermetrics::intreg, c(list(d, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                                                 bracketLowOpen = TRUE, covs = c("x1", "x2"), factors = "f1", seType = se,
                                                 cluster = if (se == "cluster") "cluster_id", weights = if (case != "oim") "w"),
                                            lim_args(c(0, 15)), all_me))
    expect_equal(cols6(res$coefs$asDF), fit_cols6(fit$coefs), tolerance = 0)
    for (s in names(me_opts)) expect_equal(cols6(res[[me_opts[[s]]]]$asDF), fit_cols6(fit$margins[[s]]$ame), tolerance = 0)
    expect_identical(res$modelFit$asDF$ll, fit$fit$ll)
    bt <- res$brackets
    expect_true(bt$visible)
    df <- bt$asDF
    expect_identical(df$code, as.character(1:6))
    expect_identical(df$n, c(583L, 281L, 304L, 364L, 297L, 171L))
    expect_identical(df$pct, 100 * df$n / 2000)
    expect_identical(bt$getColumn("wpct")$visible, case != "oim")
    if (case != "oim") expect_equal(sum(df$wpct), 100, tolerance = 1e-12)
    expect_false(bt$getColumn("label")$visible)
  }
  # a jamovi integer variable with labels: the labels shown
  dl <- d
  dl$band <- structure(factor(c("None", "Under 3", "3-6", "6-10", "10-15", "15+")[d$band],
                              levels = c("None", "Under 3", "3-6", "6-10", "10-15", "15+")), values = 1:6)
  res <- raidermetrics::intreg(dl, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE,
                               covs = "x1")
  expect_true(res$brackets$getColumn("label")$visible)
  expect_identical(res$brackets$asDF$label, c("None", "Under 3", "3-6", "6-10", "10-15", "15+"))
  # one whose labels are its codes (jamovi's import of an integer column):
  # no Label column, before and after the fit
  dn <- d
  dn$band <- structure(factor(as.character(d$band), levels = as.character(1:6)), values = 1:6)
  a <- intregClass$new(options = intregOptions$new(boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                                                   bracketLowOpen = TRUE, covs = "x1"), data = dn)
  a$init()
  expect_false(a$results$brackets$getColumn("label")$visible)
  a$run()
  expect_false(a$results$brackets$getColumn("label")$visible)
  expect_identical(a$results$coefs$asDF, raidermetrics::intreg(d, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                                                               bracketLowOpen = TRUE, covs = "x1")$coefs$asDF)
})

test_that("the defaults: model-based SEs, no limits, every marginal effect off", {
  res <- raidermetrics::intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")
  fit <- limreg_fit(dt, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi")
  expect_equal(cols6(res$coefs$asDF), fit_cols6(fit$coefs), tolerance = 0)
  expect_identical(res$modelFit$getColumn("chi2")$title, paste("LR", chi_sq))
  for (o in me_opts) expect_false(res[[o]]$visible)
  expect_false(res$meCompare$visible)
  expect_false(res$brackets$visible)
  expect_length(notice_contents(res), 0)
  o <- intregOptions$new()
  expect_identical(c(o$boundsMode, o$seType, o$meType), c("bounds", "oim", "ame"))
  expect_identical(c(o$meLowerOn, o$meUpperOn, o$meXb, o$meYstar, o$meE, o$mePr, o$bracketLowOpen, o$bracketHighOpen),
                   c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE))
  expect_identical(c(o$boundSummary, o$scale, o$ci), c(TRUE, TRUE, TRUE))
})

test_that("the margins' limits: me_limits_none and me_limits_order, the other tables unchanged", {
  base <- run_int("oim", meXb = TRUE)
  none <- run_int("oim", meXb = TRUE, meYstar = TRUE, meE = TRUE)
  expect_identical(notice_contents(none),
    "Tick Lower limit, Upper limit or both under Marginal Effects to see the effects on E(y), E(y | a < y < b) and Pr(a < y < b).")
  expect_true(none$meXb$visible)
  expect_false(none$meYstar$visible)
  expect_false(none$meE$visible)
  expect_false(none$meCompare$visible)
  expect_identical(none$coefs$asDF, base$coefs$asDF)
  expect_identical(none$meXb$asDF, base$meXb$asDF)
  order <- run_int("oim", c(15, 0), meXb = TRUE, mePr = TRUE)
  expect_identical(notice_contents(order),
    "Under Marginal Effects, the lower limit (15) must be below the upper limit (0), so the effects on E(y), E(y | a < y < b) and Pr(a < y < b) are not shown.")
  expect_false(order$mePr$visible)
  expect_identical(order$coefs$asDF, base$coefs$asDF)
  expect_identical(order$modelFit$asDF, base$modelFit$asDF)
  # a limit set with no statistic that needs it: no Notice
  expect_length(notice_contents(run_int("oim", c(15, 0), meXb = TRUE)), 0)
})

test_that("clearWith: the limits clear only the marginal-effects tables; the enable rules", {
  res <- run_int("oim")
  clear <- function(item) unlist(item$.__enclos_env__$private$.clearWith)
  limits <- c("meLowerOn", "meLower", "meUpperOn", "meUpper", "meType")
  outcome <- c("boundsMode", "lowerBound", "upperBound", "bracketCode", "cutPoints", "bracketLowOpen", "bracketHighOpen",
               "covs", "factors", "seType", "cluster", "weights")
  for (name in c("modelFit", "brackets", "boundSummary", "coefs", "scale")) {
    expect_true(all(outcome %in% clear(res[[name]])), info = name)
    expect_false(any(limits %in% clear(res[[name]])), info = name)
  }
  for (name in c(me_opts, "meCompare")) {
    expect_true(all(c(outcome, limits, "ciWidth") %in% clear(res[[name]])), info = name)
  }
  new_tables <- c("predMargins", "cme", "cmeDiff")
  for (name in c("modelFit", "brackets", "boundSummary", setdiff(names(res$items), new_tables)))
    expect_false(any(c("ci", "boundSummary", "scale", me_opts) %in% clear(res[[name]])), info = name)
  # 1.1.0's predictive margins, conditional effects and their differences have
  # one row per statistic ticked, so the statistic checkboxes and the margins'
  # limits change their values (INTERACTIONS_SPEC.md, Section 6.3; the owner,
  # X6 decision 1); the options that only show or hide stay out
  own <- list(predMargins = "predMargins", cme = c("cme", "cmeFocal", "cmeModerator", "cmeValues"),
              cmeDiff = c("cme", "cmeFocal", "cmeModerator", "cmeValues", "cmeDiff"))
  for (name in new_tables) {
    expect_true(all(c(outcome, "modelTerms", "transforms", setdiff(limits, "meType"), me_opts, "ciWidth", own[[name]]) %in%
                      clear(res[[name]])), info = name)
    expect_false(any(c("ci", "boundSummary", "scale", "meType") %in% clear(res[[name]])), info = name)
  }
  # the panel's enable rules (jamovi/intreg.u.yaml)
  u <- readLines(testthat::test_path("..", "..", "jamovi", "intreg.u.yaml"), warn = FALSE)
  rule <- function(name) {
    at <- grep(paste0("^ *name: ", name, "$"), u)
    expect_length(at, 1)
    nxt <- u[at + 1:5]
    trimws(sub("^ *enable: ", "", nxt[grepl("^ *enable: ", nxt)][1]))
  }
  for (s in c("meYstar", "meE", "mePr")) expect_identical(rule(s), "(meLowerOn || meUpperOn)")
  expect_identical(rule("meLower"), "(meLowerOn)")
  expect_identical(rule("meUpper"), "(meUpperOn)")
  for (s in c("cutPoints", "bracketLowOpen", "bracketHighOpen")) expect_identical(rule(s), "(boundsMode:brackets)")
})

test_that("the footnotes, word for word", {
  r <- do.call(run_int, c(list("oim", c(0, 15)), all_me))
  expect_identical(table_notes(r$modelFit), c(
    paste0("Likelihood-ratio test of the slopes against the model with the intercept only, ", sig, " estimated again."),
    paste0("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients and ", sig, ".")))
  expect_identical(table_notes(r$boundSummary),
    "Each row's y* lies between lo and hi; a missing bound means no bound on that side, and rows with both bounds missing are left out.")
  expect_identical(table_notes(r$coefs), c(
    paste0("y* = xb + e, with e normal, mean 0 and standard deviation ", sig, ". Each row's y* is known only to lie between lo and hi ",
           "(an exact value when they are equal). The coefficients are effects on y*."),
    oim_note, "Reference level of f1: Low income."))
  expect_identical(table_notes(r$scale), c(oim_note, paste0(sig, " is the standard deviation of e in the latent model. Its standard error is by the delta method, and its interval is exp() of ln ", sig, "'s.")))
  expect_identical(table_notes(r$meXb), c(oim_note, ame_note, "E(y*) = xb, so these equal the coefficients."))
  expect_identical(table_notes(r$meYstar), c(oim_note, ame_note,
    "E(y), where y is y* censored at the limits set under Marginal Effects: below 0 counted as 0, above 15 as 15.", limits_note))
  expect_identical(table_notes(r$meE), c(oim_note, ame_note,
    "E(y | 0 < y < 15), the mean of y* within the limits set under Marginal Effects.", limits_note))
  expect_identical(table_notes(r$mePr), c(oim_note, ame_note,
    "Pr(0 < y < 15), the chance that y* lies within the limits set under Marginal Effects.", limits_note))
  expect_identical(table_notes(r$meCompare), c(paste(
    "One coefficient, several effects: each column answers a different question about the same model. The latent mean moves",
    "one for one with the coefficient; the other effects respond less, because only part of the distribution lies within the",
    "limits you set, and each is in its own units. The standard errors and tests are in each statistic's table."),
    "Average marginal effects."))
  lo <- run_int("oim", c(0, NA), meYstar = TRUE, meE = TRUE, meType = "mem")
  expect_identical(table_notes(lo$meYstar)[2:3], c(paste(
    "The value at the means of the covariates and the proportions of each factor level of each covariate's derivative and",
    "each factor level's change from the reference level, with delta-method standard errors and z tests."),
    "E(y), where y is y* censored at the limits set under Marginal Effects: below 0 counted as 0."))
  expect_identical(table_notes(lo$meE)[3], "E(y | y > 0), the mean of y* within the limits set under Marginal Effects.")
  expect_identical(table_notes(lo$meCompare)[2], "Marginal effects at the means.")
  up <- run_int("oim", c(NA, 15), meYstar = TRUE, mePr = TRUE)
  expect_identical(table_notes(up$meYstar)[3], "E(y), where y is y* censored at the limits set under Marginal Effects: above 15 counted as 15.")
  expect_identical(table_notes(up$mePr)[3], "Pr(y < 15), the chance that y* lies within the limits set under Marginal Effects.")
  w <- run_int("pw_cluster")
  expect_identical(table_notes(w$modelFit), c(
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."),
    "With probability weights the log likelihood is a log pseudolikelihood: it is not a true likelihood.",
    "AIC and BIC are not shown with probability weights: they need a true likelihood.",
    "With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution.",
    "Sum of weights: 4,636.452."))
  expect_identical(table_notes(w$boundSummary)[2], "Weighted % weights each row by w (probability weights).")
  expect_identical(table_notes(w$coefs)[2], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow correlation within clusters but",
    "assume independent clusters, and, like robust standard errors, they do not correct the estimates if the normal model fails.",
    "z tests and normal-based confidence intervals. Estimates are weighted by w (probability weights)."))
  rb <- run_int("robust")
  expect_identical(table_notes(rb$coefs)[2], paste(
    "Robust standard errors, with the small-sample adjustment n/(n - 1). They do not need the variance to be right, but the",
    "estimates themselves need the normal model with a constant variance: if it fails, the coefficients are biased whichever",
    "standard errors are chosen. They assume independent observations; for grouped observations choose Clustered. z tests and",
    "normal-based confidence intervals."))
  # bracket mode
  db <- transform(dt, band = int_band_code(dt))
  b <- raidermetrics::intreg(db, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE,
                             covs = "x1", seType = "robust", weights = "w")
  expect_identical(table_notes(b$brackets), c(paste(
    "Each value of band is one bracket, taken in increasing order of the codes, or for a text variable in the order of its",
    "levels, so that the first is the lowest bracket. A blank Lower or Upper means no bound on that side. Check that the order",
    "matches the brackets."), "Weighted % weights each row by w (probability weights)."))
  expect_identical(table_notes(b$boundSummary)[1], "Each row's y* lies within its bracket of band; rows with the code missing are left out.")
  expect_identical(table_notes(b$coefs)[1], paste0(
    "y* = xb + e, with e normal, mean 0 and standard deviation ", sig, ". Each row's y* is known only to lie within the bracket ",
    "that its value of band gives. The coefficients are effects on y*."))
  # both ends closed: four codes, four brackets, no blank bound
  dc <- db[db$band %in% 2:5, ]
  c4 <- raidermetrics::intreg(dc, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                              bracketHighOpen = FALSE, covs = "x1")
  expect_identical(table_notes(c4$brackets), paste(
    "Each value of band is one bracket, taken in increasing order of the codes, or for a text variable in the order of its",
    "levels, so that the first is the lowest bracket. Check that the order matches the brackets."))
  expect_identical(c4$brackets$asDF$upper, c(3, 6, 10, 15))
})

test_that("the rejection messages, word for word", {
  expect_identical(reject_message(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", weights = "w"),
    "Probability weights require Robust or Clustered standard errors.")
  # the bound variables in each other's boxes, and one row out of order
  expect_identical(reject_message(dt, lowerBound = "contrib_hi", upperBound = "contrib_lo", covs = "x1"),
    "In 1246 rows the lower bound 'contrib_hi' is above the upper bound 'contrib_lo' (the first is row 1: contrib_hi = 6, contrib_lo = 3). Check that each variable is in the right box.")
  d1 <- dt
  d1$contrib_lo[3] <- 20
  expect_identical(reject_message(d1, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1"),
    "In 1 row the lower bound 'contrib_lo' is above the upper bound 'contrib_hi' (row 3: contrib_lo = 20, contrib_hi = 6). Check that each variable is in the right box.")
  expect_identical(edge_message("ex_split"),
    "xc predicts which rows are open perfectly: every row with both bounds or an exact value has xc = 0, and all 53 rows with xc above 0 have no lower bound. Its coefficient would be infinite, so the model cannot be estimated. Remove xc from the model.")
  expect_identical(edge_message("ex_comb"),
    "A combination of xa and xb is the same for every row with both bounds or an exact value, and moves 53 rows toward their open side only, so the coefficients would be infinite. Remove one or more of these predictors.")
  # half-lines only: a split covariate has a threshold, and nothing anchors a
  # combination (seed 52661028)
  set.seed(52661028)
  x1 <- stats::rnorm(200)
  x2 <- stats::rnorm(200)
  cc <- stats::rnorm(200)
  dh <- data.frame(x1 = x1, x2 = x2, lo = ifelse(x1 > 0.3, cc, NA), hi = ifelse(x1 > 0.3, NA, cc))
  expect_identical(reject_message(dh, lowerBound = "lo", upperBound = "hi", covs = "x1"),
    "x1 predicts which rows are open perfectly: all 124 rows with x1 below 0.3011875 have no lower bound and all 75 rows with x1 above 0.3011875 have no upper bound. Its coefficient would be infinite, so the model cannot be estimated. Remove x1 from the model.")
  expect_identical(reject_message(dh, lowerBound = "lo", upperBound = "hi", covs = c("x1", "x2")),
    "A combination of x1 and x2 moves 198 rows toward their open side only, so the coefficients would be infinite. Remove one or more of these predictors.")
  expect_identical(edge_message("ex_pf"), paste0(
    "The exact values of y* are an exact linear function of the predictors, and every other row's bounds contain it, so ", sig,
    " would be 0 and the model cannot be estimated."))
  expect_identical(edge_message("ex_sig0"), paste0(
    "A linear function of the predictors lies within every row's bounds, so the likelihood rises as ", sig, " shrinks toward 0 and has ",
    "no maximum. The bounds are too wide for this sample to estimate the model: more rows, or narrower bounds, are needed."))
  scale_text <- paste0(
    "Every row has only a lower or only an upper bound, and these bounds do not vary enough with y* to estimate its spread: the ",
    "likelihood has no maximum (", sig, " grows without bound). With one bound per row, the bounds must differ from row to row and be ",
    "informative about y*.")
  for (cs in c("ex_const", "ex_gap", "ex_wflip")) expect_identical(edge_message(cs), scale_text, info = cs)
  # bracket mode
  db <- transform(dt, band = int_band_code(dt))
  brk <- function(cuts, data = db, ...) reject_message(data, boundsMode = "brackets", bracketCode = "band", cutPoints = cuts, covs = "x1", ...)
  expect_identical(brk("0, 3, six, 10"), "The cut points must be numbers separated by commas: 'six' is not.")
  expect_identical(brk("0, 3, 3, 10"), "The cut points must increase from left to right: 0, 3, 3, 10.")
  expect_identical(brk(""), "Enter at least two cut points.")
  expect_identical(brk("5"), "Enter at least two cut points.")
  d99 <- db
  d99$band[5] <- 99
  expect_identical(brk("0, 3, 6, 10, 15", data = d99, bracketLowOpen = TRUE),
    "'band' has 7 levels (1, 2, 3, 4, 5, 6, 99), but the cut points and open ends give 6 brackets. Each level must be one bracket: codes such as 'don't know' or 'refused' should be set as missing values in the data.")
  # once 99 is set as missing, the fit has one row fewer
  d99$band[5] <- NA
  ok <- raidermetrics::intreg(d99, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE,
                              covs = "x1")
  expect_identical(ok$modelFit$asDF$n, 1999L)
  expect_identical(notice_contents(ok), "1 row was excluded because it has a missing value.")
})

test_that("the messages of a fit that stops short, by a step limit: maximum_near_boundary, information_singular, not_converged", {
  real <- limreg_fit
  step_limit <- function(k) local_mocked_bindings(limreg_fit = function(...) real(..., maxIter = k), .package = "raidermetrics",
                                                  .env = parent.frame())
  # maximum_near_boundary: script 62's ex_near (I0's design 7, replication
  # 349), its maximum at sigma about 22 times s_c, stopped after 3 steps of
  # each stage; the estimator's own code and data first
  x <- int_edge_case(e, st, "ex_near")
  err <- expect_reject(int_edge_fit(x, maxIter = 3), "maximum_near_boundary")
  expect_gt(err$data$ratio, 10)
  expect_identical(err$data$scale, "bounds")
  local({
    step_limit(3)
    expect_identical(edge_message("ex_near"), paste0(
      "The likelihood has a maximum, but it lies close to the boundary ", sig, " \u2192 \u221e (", sig, " about ", round(err$data$ratio),
      " times the standard deviation of the bounds), and the estimates did not converge to the required precision after ",
      err$data$iterations, " iterations. The bounds carry little information on the spread of y*, so the estimates would be very imprecise."))
    # the results stay hidden: the analysis ends in its error, with no
    # estimate in any table
    a <- intregClass$new(options = intregOptions$new(lowerBound = "lo", upperBound = "hi", covs = x$covs, factors = x$factors,
                                                     meXb = TRUE), data = x$d)
    a$init()
    a$run(noThrow = TRUE)
    expect_true(a$errored)
    expect_identical(a$results$.__enclos_env__$private$.error, edge_message("ex_near"))
    expect_true(all(is.na(a$results$coefs$asDF$est)))
    expect_true(all(is.na(unlist(a$results$scale$asDF[c("est", "se")]))))
    expect_true(all(is.na(unlist(a$results$modelFit$asDF[c("n", "ll")]))))
    expect_true(all(is.na(a$results$meXb$asDF$est)))
  })
  # the fit at its own limit: the same sample converges, nothing rejected
  expect_identical(int_edge_fit(x)$fit$status, "converged")
  # information_singular: x3, x1 plus noise of SD 1e-6 (seed 52661029), passes
  # the collinearity check, and the fit stopped after 5 steps is stationary
  # where the information has an eigenvalue far below 1e-8
  d <- dt
  set.seed(52661029)
  d$x3 <- d$x1 + 1e-6 * stats::rnorm(nrow(d))
  args <- list(d, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x3", "x2"), factors = "f1")
  expect_reject(limreg_fit(d, NULL, c("x1", "x3", "x2"), "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi",
                           maxIter = 5), "information_singular")
  local({
    step_limit(5)
    expect_identical(do.call(reject_message, args),
      "The maximum exists, but its standard errors cannot be computed: the information matrix is singular at the estimate.")
  })
  expect_identical(do.call(raidermetrics::intreg, args)$modelFit$asDF$n, 2000L)
  # not_converged, both kinds: a step limit of 1 on the bands, and the
  # singular kind through a mocked estimator
  err <- expect_reject(limreg_fit(dt, NULL, "x1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi", maxIter = 1),
                       "not_converged")
  local({
    step_limit(1)
    expect_identical(reject_message(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1"),
      if (identical(err$data$status, "singular"))
        "The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict which rows are open, or are nearly collinear."
      else
        paste0("The estimates did not converge after ", err$data$iterations, " iterations. Check for predictors that have very large values; rescaling them can help."))
  })
  expect_identical(mocked_message("not_converged", iterations = 7L, status = "singular"),
    "The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict which rows are open, or are nearly collinear.")
  expect_identical(mocked_message("not_converged", iterations = 2000L, status = "max_iter"),
    "The estimates did not converge after 2000 iterations. Check for predictors that have very large values; rescaling them can help.")
})

test_that("the messages no data can reach through the layer, by a mocked estimator", {
  # a text bound, covariate or weight is refused by jmvcore's permitted:
  # numeric before .run(); the estimator's checks are tested in
  # test-limreg-interval-misc.R and the other analyses' tests
  expect_identical(mocked_message("bounds_not_numeric", variable = "contrib_lo"), "The lower bound 'contrib_lo' must be numeric.")
  expect_identical(mocked_message("bounds_not_numeric", variable = "contrib_hi"), "The upper bound 'contrib_hi' must be numeric.")
  expect_identical(mocked_message("cov_not_numeric", variable = "x1"), "The covariate 'x1' must be numeric. Move it to Factors if it is categorical.")
  expect_identical(mocked_message("weights_not_numeric", variable = "w"), "The probability weight 'w' must be numeric.")
  expect_identical(mocked_message("variable_not_found", variables = "zz"), "Variable not found in the data: zz.")
  expect_identical(mocked_message("variable_repeated", variables = "x1"), "Each variable can appear only once in the model: x1.")
})

test_that("the shared rejections, from data that cause them", {
  args <- function(d, ...) c(list(d, lowerBound = "contrib_lo", upperBound = "contrib_hi"), list(...))
  rej <- function(d, ...) do.call(reject_message, args(d, ...))
  di <- dt
  di$contrib_hi[4] <- Inf
  # +Inf in an upper bound is open, as a missing bound (1.1.0,
  # INTERACTIONS_SPEC.md, Section 5.1, OD-4 (b); until then non_finite); the
  # Notice's wording is X6's
  fi <- limreg_fit(di, NULL, "x1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi")
  expect_identical(get_note(fi, "infinite_as_missing")$data, list(variable = "contrib_hi", n = 1L))
  dn <- dt
  dn$x1 <- NA_real_
  expect_identical(rej(dn, covs = "x1"),
    "There are no complete rows: every row has a missing value in at least one variable in the model.")
  expect_identical(rej(dt[1:3, ], covs = c("x1", "x2")),
    "The model has 3 coefficients but only 3 complete rows, so it cannot be estimated.")
  expect_identical(rej(dt, covs = "x1", seType = "cluster"),
    "Clustered standard errors need a cluster variable. Choose one, or choose another type of standard errors.")
  d1 <- transform(dt, g = 1)
  expect_identical(rej(d1, covs = "x1", seType = "cluster", cluster = "g"),
    "Clustered standard errors need at least two clusters in the estimation sample.")
})

test_that("the Notices and run-time footnotes, word for word", {
  expect_identical(notice_contents(edge("ex_lev")),
    "f1 = 4: all 20 of its rows have no lower bound, so its coefficient would be minus infinity. The level and its 20 rows were left out.")
  up <- edge("ex_lev_up")
  expect_identical(notice_contents(up),
    "f1 = 4: all 20 of its rows have no upper bound, so its coefficient would be plus infinity. The level and its 20 rows were left out.")
  ft <- up$coefs$asDF
  expect_identical(ft$est[ft$term == "f1: 4"], "omitted")
  # one row: its own wording
  d1 <- dt
  d1$f1 <- factor(as.character(d1$f1), levels = c(levels(dt$f1), "Single"))
  d1$f1[1] <- "Single"
  d1$contrib_lo[1] <- NA
  d1$contrib_hi[1] <- 1
  expect_identical(notice_contents(raidermetrics::intreg(d1, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", factors = "f1")),
    "f1 = Single: its only row has no lower bound, so its coefficient would be minus infinity. The level and its row were left out.")
  d1$contrib_lo[1] <- 1
  d1$contrib_hi[1] <- NA
  expect_identical(notice_contents(raidermetrics::intreg(d1, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", factors = "f1")),
    "f1 = Single: its only row has no upper bound, so its coefficient would be plus infinity. The level and its row were left out.")
  # the reference level left out, or absent
  dl <- dt
  low <- dt$f1 == "Low income"
  dl$contrib_lo[low] <- NA
  dl$contrib_hi[low & is.na(dt$contrib_hi)] <- 30
  expect_identical(notice_contents(raidermetrics::intreg(dl, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", factors = "f1")), c(
    "f1 = Low income: all 825 of its rows have no lower bound, so its coefficient would be minus infinity. The level and its 825 rows were left out.",
    "The first level of f1 was left out because none of its rows has a lower bound, so Middle income is the reference level."))
  du <- dt
  du$contrib_hi[low] <- NA
  du$contrib_lo[low & is.na(dt$contrib_lo)] <- -5
  expect_identical(notice_contents(raidermetrics::intreg(du, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", factors = "f1"))[2],
    "The first level of f1 was left out because none of its rows has an upper bound, so Middle income is the reference level.")
  dz <- dt
  dz$f1[low] <- NA
  expect_identical(notice_contents(raidermetrics::intreg(dz, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", factors = "f1")), c(
    "825 rows were excluded because they have missing values.",
    "Levels of f1 with no observations in the estimation sample are shown as omitted: Low income.",
    "The first level of f1 has no observations in the estimation sample, so Middle income is the reference level."))
  da <- dt
  da$f1 <- factor(as.character(da$f1), levels = c(levels(dt$f1), "Unused"))
  expect_identical(notice_contents(raidermetrics::intreg(da, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", factors = "f1")),
    "Levels of f1 with no observations in the estimation sample are shown as omitted: Unused.")
  expect_identical(notice_contents(raidermetrics::intreg(transform(dt, g = factor("one")), lowerBound = "contrib_lo", upperBound = "contrib_hi",
                                                         covs = "x1", factors = "g")),
    "g has only one level in the estimation sample, so it adds no coefficients.")
  expect_identical(notice_contents(raidermetrics::intreg(transform(dt, x3 = 2 * x1), lowerBound = "contrib_lo", upperBound = "contrib_hi",
                                                         covs = c("x1", "x3"))),
    "Omitted because of perfect collinearity with earlier terms: x3.")
  # rows with both bounds missing are dropped and counted (ID3, I1-D9)
  dm <- dt
  dm$contrib_lo[2] <- NA
  dm$contrib_hi[2] <- NA
  rm1 <- raidermetrics::intreg(dm, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1")
  expect_identical(notice_contents(rm1), "1 row was excluded because it has a missing value.")
  expect_identical(rm1$modelFit$asDF$n, 1999L)
  dw <- dt
  dw$w[1] <- -1
  dw$w[2] <- 0
  expect_identical(notice_contents(raidermetrics::intreg(dw, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1",
                                                         seType = "robust", weights = "w")),
    c("1 row was excluded because its probability weight is negative.", "1 row was excluded because its probability weight is zero."))
  # every row exact: the coefficients equal OLS (I1-D7)
  ex <- raidermetrics::intreg(transform(dt, lo = contrib_pct, hi = contrib_pct), lowerBound = "lo", upperBound = "hi", covs = c("x1", "x2"),
                              factors = "f1")
  expect_identical(notice_contents(ex), paste0(
    "Every row has an exact value (the lower bound equals the upper), so the coefficients equal ordinary least squares. The standard ",
    "errors use the maximum likelihood estimate of ", sig, ", so the Model-based standard errors are smaller than the Classical ",
    "standard errors of ordinary least squares by the factor \u221a((n - k)/n)."))
  ols <- stats::lm(contrib_pct ~ x1 + x2 + f1, data = dt)
  expect_equal(unlist(ex$coefs$asDF$est), unname(stats::coef(ols)), tolerance = 1e-10)
  expect_equal(unlist(ex$coefs$asDF$se), unname(sqrt(diag(stats::vcov(ols))) * sqrt((2000 - 5) / 2000)), tolerance = 1e-8)
  # few clusters: the WARNING, and the Wald test blank with the rank footnote
  # (I2's ed_fewcl: 3 clusters, rank 2 against 5 coefficients)
  fc <- edge("ed_fewcl")
  expect_identical(notice_contents(fc),
    "There are only 3 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution.")
  expect_identical(table_notes(fc$modelFit)[4],
    "The Wald test is not available: with 3 clusters the clustered variance matrix has rank 2, less than the 5 coefficients, so the slopes cannot be tested jointly.")
  expect_true(is.na(fc$modelFit$asDF$chi2) && is.na(fc$modelFit$asDF$p))
  expect_identical(fc$modelFit$asDF$nclust, 3L)
  # a text bracket code: the WARNING (I1-D13)
  dtt <- transform(dt, band = c("a", "b", "c", "d", "e", "f")[int_band_code(dt)])
  expect_identical(notice_contents(raidermetrics::intreg(dtt, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                                                         bracketLowOpen = TRUE, covs = "x1")),
    "'band' is a text variable. Text levels are sorted alphabetically when data are imported, so the brackets follow that order unless it was changed in the variable's setup. Check the order in the Brackets table.")
  # the unused boxes and the cluster variable
  db <- transform(dt, band = int_band_code(dt))
  brk <- function(...) notice_contents(raidermetrics::intreg(db, boundsMode = "brackets", bracketCode = "band", cutPoints = "0, 3, 6, 10, 15",
                                                             bracketLowOpen = TRUE, covs = "x1", ...))
  expect_identical(brk(lowerBound = "contrib_lo", cluster = "cluster_id"), c(
    "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it.",
    "contrib_lo is in the Lower Bound box but is not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use it."))
  expect_identical(brk(upperBound = "contrib_hi"),
    "contrib_hi is in the Upper Bound box but is not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use it.")
  expect_identical(brk(lowerBound = "contrib_lo", upperBound = "contrib_hi"),
    "contrib_lo and contrib_hi are in the Lower Bound and Upper Bound boxes but are not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use them.")
  expect_identical(notice_contents(raidermetrics::intreg(db, lowerBound = "contrib_lo", upperBound = "contrib_hi", bracketCode = "band",
                                                         covs = "x1")),
    "band is in the Bracket Code box but is not used, because the outcome is entered as bounds in two variables. Choose Bracket codes with cut points to use it.")
  # a bound set to Nominal (a jamovi integer variable): its codes used
  dv <- dt
  dv$contrib_hi <- factor(dv$contrib_hi)
  attr(dv$contrib_hi, "values") <- as.integer(levels(dv$contrib_hi))
  cv <- raidermetrics::intreg(dv, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1")
  expect_identical(notice_contents(cv), "contrib_hi is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the upper bound.")
  expect_identical(cv$coefs$asDF, raidermetrics::intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1")$coefs$asDF)
  # no predictors: the slopes footnote, and one Notice for the tables
  np <- raidermetrics::intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", meXb = TRUE)
  expect_identical(table_notes(np$modelFit)[3], "With no predictors there is no slope coefficient to test.")
  expect_identical(notice_contents(np), "With no predictors there are no marginal effects.")
  expect_false(np$meXb$visible)
  # the model with the intercept only has no maximum (current status data
  # whose cut moves with x1; seed 52661027): the LR cells blank
  set.seed(52661027)
  x1 <- stats::rnorm(400) * 2
  cc <- x1 + stats::rnorm(400)
  ys <- 2 * x1 + stats::rnorm(400)
  dn <- data.frame(x1 = x1, lo = ifelse(ys > cc, cc, NA), hi = ifelse(ys > cc, NA, cc))
  l0 <- raidermetrics::intreg(dn, lowerBound = "lo", upperBound = "hi", covs = "x1")
  mf <- l0$modelFit$asDF
  expect_true(is.na(mf$chi2) && is.na(mf$df) && is.na(mf$p))
  expect_identical(table_notes(l0$modelFit)[3],
    "The model with the intercept only has no maximum here, so the likelihood-ratio test cannot be computed.")
  # its fit does not converge: no interval sample found does this (the
  # intercept-only fit in Olsen's parameters converged in at most 5 steps with
  # D within 6e-8 of 0), so the intercept-only Newton is mocked to stop
  real_newton <- limreg_newton_interval
  local({
    local_mocked_bindings(limreg_newton_interval = function(start, X, rows, max_iter, boundary = NULL) {
      r <- real_newton(start, X, rows, max_iter, boundary)
      if (ncol(X) == 1) r$status <- "max_iter"
      r
    }, .package = "raidermetrics")
    nc <- raidermetrics::intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1")
    expect_true(is.na(nc$modelFit$asDF$chi2) && is.na(nc$modelFit$asDF$p))
    expect_identical(table_notes(nc$modelFit)[3], paste0(
      "The model with the intercept only could not be fitted precisely enough (its maximum lies very close to ", sig,
      " \u2192 \u221e), so the likelihood-ratio test cannot be computed."))
  })
})

test_that("syntax mode: the calls written, and run again, reproduce the tables", {
  src_of <- function(data, ...) {
    a <- intregClass$new(options = intregOptions$new(...), data = data)
    a$init()
    a$run()
    list(src = a$asSource(), res = a$results)
  }
  rerun <- function(src, data) {
    env <- new.env()
    env$data <- data
    eval(parse(text = src), envir = env)
  }
  x <- src_of(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")
  expect_identical(x$src, paste0("raidermetrics::intreg(\n    data = data,\n    lowerBound = contrib_lo,\n    upperBound = contrib_hi,\n",
                                 "    covs = vars(x1, x2),\n    factors = f1)"))
  expect_identical(rerun(x$src, dt)$coefs$asDF, x$res$coefs$asDF)
  y <- src_of(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1", meYstar = TRUE,
              meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15)
  expect_identical(y$src, paste0("raidermetrics::intreg(\n    data = data,\n    lowerBound = contrib_lo,\n    upperBound = contrib_hi,\n",
                                 "    covs = vars(x1, x2),\n    factors = f1,\n    meYstar = TRUE,\n    meLowerOn = TRUE,\n",
                                 "    meLower = 0,\n    meUpperOn = TRUE,\n    meUpper = 15)"))
  again <- rerun(y$src, dt)
  expect_identical(again$coefs$asDF, y$res$coefs$asDF)
  expect_identical(again$meYstar$asDF, y$res$meYstar$asDF)
  # a limit whose checkbox is off is not written, whatever its value; no
  # lower = or upper = ever
  z <- src_of(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = "x1", meLowerOn = FALSE, meLower = 5, meUpperOn = TRUE,
              meUpper = 1, meE = TRUE)
  expect_identical(z$src, paste0("raidermetrics::intreg(\n    data = data,\n    lowerBound = contrib_lo,\n    upperBound = contrib_hi,\n",
                                 "    covs = x1,\n    meE = TRUE,\n    meUpperOn = TRUE,\n    meUpper = 1)"))
  for (s in c(x$src, y$src, z$src)) expect_false(grepl("\n    (lower|upper) =", s))
  # bracket mode, the specification's example
  db <- transform(dt, contrib_band = int_band_code(dt))
  b <- src_of(db, boundsMode = "brackets", bracketCode = "contrib_band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE,
              covs = c("x1", "x2"), factors = "f1")
  expect_identical(b$src, paste0("raidermetrics::intreg(\n    data = data,\n    boundsMode = \"brackets\",\n    bracketCode = contrib_band,\n",
                                 "    cutPoints = \"0, 3, 6, 10, 15\",\n    bracketLowOpen = TRUE,\n    covs = vars(x1, x2),\n    factors = f1)"))
  ab <- rerun(b$src, db)
  expect_identical(ab$coefs$asDF, b$res$coefs$asDF)
  expect_identical(ab$brackets$asDF, b$res$brackets$asDF)
  expect_identical(ab$coefs$asDF, x$res$coefs$asDF)
})

# ---- Test I-10: jamovi's data-level weights ------------------------------------------

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  dl <- dt
  attr(dl, "jmv-weights") <- dl$w
  res <- raidermetrics::intreg(dl, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")
  plain <- raidermetrics::intreg(dt, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")
  expect_identical(notice_contents(res), "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(res$coefs$asDF, plain$coefs$asDF)
  expect_identical(res$modelFit$asDF, plain$modelFit$asDF)
  expect_identical(res$boundSummary$asDF, plain$boundSummary$asDF)
  expect_length(notice_contents(plain), 0)
})
