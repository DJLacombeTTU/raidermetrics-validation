# test-mnreg-headless.R
#
# The jamovi layer of the multinomial regression analysis, R/mnreg.b.R, called
# headless as an R user would call raidermetrics::mnreg() (M4 Stage B; the
# plan of the Stage A report, Section 7): .init() on zero rows against
# mnreg_fit()'s keys; every table under both links, the five SE and weight
# cases and a chosen base, equal to mnreg_fit()'s output exactly, with the
# titles and visibility; computation on demand (a table not shown is not
# computed); the base outcome's rules (None, chosen, stale, absent, and
# ignored for a numeric outcome: decision 8); the footnotes, Notices and
# rejection messages word for word, including decision 9's singular wording;
# and the syntax-mode round trip. The outcome's code order and decision 5
# (no categories_alphabetical) are in test-mnreg-layer-outcome.R.

d <- read_sim_mn()
e <- read_mn_edge_data()
e$mode <- factor(mn_labels[e$mode], levels = mn_labels)
codes <- function(x) factor(as.character(x), levels = as.character(sort(unique(x))))
for (v in c("f_one", "f_never", "f_nobase", "f_single")) e[[v]] <- codes(e[[v]])
chi_sq <- "\u03c7\u00b2"
r_sq <- "R\u00b2"

table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
keys <- function(table) unlist(table$rowKeys)
cols <- function(df, names = c("est", "se", "z", "p", "lower", "upper")) {
  out <- df[names]
  rownames(out) <- NULL
  out
}
fit_cols <- function(tab, names = c("est", "se", "z", "p", "lower", "upper")) {
  src <- c(est = "estimate", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")[names]
  out <- tab[unname(src)]
  names(out) <- names
  rownames(out) <- NULL
  out
}
all_on <- list(rrr = TRUE, mem = TRUE, predMargins = TRUE, combineTests = TRUE)
run_mnreg <- function(data, link, case, base = NULL, ...) {
  se <- sub("pw_", "", case)
  raidermetrics::mnreg(data, dep = "mode", baseLevel = base, covs = c("x1", "x2"), factors = "f1", link = link,
                       seType = se, cluster = if (se == "cluster") "cluster_id",
                       weights = if (startsWith(case, "pw_")) "w", ...)
}
init_zero <- function(data, ...) {
  analysis <- mnregClass$new(options = mnregOptions$new(...), data = data)
  analysis$init()
  analysis
}
pair_keys <- function(fit) sprintf("pair:%d:%d", fit$combine_tests$a, fit$combine_tests$b)
expect_rows_like_fit <- function(res, fit, label) {
  expect_identical(keys(res$coefs), fit$coefs$key, info = label)
  expect_identical(res$coefs$asDF$outcome, fit$coefs$outcome_label, info = label)
  expect_identical(res$coefs$asDF$term, fit$coefs$label, info = label)
  expect_identical(keys(res$rrr), fit$coefs$key, info = label)
  expect_identical(keys(res$ame), fit$ame$key, info = label)
  expect_identical(res$ame$asDF$outcome, fit$ame$outcome_label, info = label)
  expect_identical(keys(res$mem), fit$mem$key, info = label)
  expect_identical(keys(res$predMargins), fit$pred_probs$key, info = label)
  expect_identical(res$predMargins$asDF$level, fit$pred_probs$level, info = label)
  expect_identical(keys(res$predTests), fit$pred_tests$key, info = label)
  expect_identical(keys(res$combineTests), pair_keys(fit), info = label)
}

test_that(".init() on zero rows builds the rows and keys mnreg_fit() produces, for both links and a chosen base", {
  for (link in c("logit", "probit")) {
    for (base in list(NULL, "Train")) {
      a <- init_zero(d[0, , drop = FALSE], dep = "mode", baseLevel = base, covs = c("x1", "x2"), factors = "f1", link = link)
      expect_identical(nrow(a$data), 0L)
      fit <- mn_main_fit(d, "oim", base = if (is.null(base)) "Car" else base, link = link)
      expect_rows_like_fit(a$results, fit, paste(link, base))
      expect_identical(a$results$combineTests$asDF$outcomes,
                       paste(fit$combine_tests$label_a, "and", fit$combine_tests$label_b))
    }
  }
  # A stale base gives the default's rows
  a <- init_zero(d[0, , drop = FALSE], dep = "mode", baseLevel = "Plane", covs = c("x1", "x2"), factors = "f1")
  expect_identical(keys(a$results$coefs), mn_main_fit(d, "oim")$coefs$key)
})

test_that(".init() on zero rows matches mnreg_fit() with special characters, an ordered factor and a coded outcome", {
  dep <- "travel mode (main)"
  cov <- paste0("r", intToUtf8(0xe9), "gion score")
  fac <- "group's"
  ds <- d
  names(ds)[match(c("mode", "x1", "f1"), names(ds))] <- c(dep, cov, fac)
  ds[[fac]] <- factor(ds[[fac]], levels = mn_f1_levels, ordered = TRUE)
  a <- init_zero(ds[0, , drop = FALSE], dep = dep, covs = c(cov, "x2"), factors = fac)
  fit <- mnreg_fit(ds, dep, c(cov, "x2"), fac)
  expect_identical(keys(a$results$coefs), fit$coefs$key)
  expect_identical(keys(a$results$ame), fit$ame$key)
  expect_identical(keys(a$results$predMargins), fit$pred_probs$key)
  expect_identical(keys(a$results$predTests), fit$pred_tests$key)
  # A coded outcome stored out of code order: the rows are in code order, base code 1
  dc <- d
  dc$mc <- factor(as.character(d$mode_code), levels = c("3", "1", "4", "2"))
  attr(dc$mc, "values") <- c(3L, 1L, 4L, 2L)
  z <- dc[0, , drop = FALSE]
  attr(z$mc, "values") <- c(3L, 1L, 4L, 2L)
  a <- init_zero(z, dep = "mc", covs = c("x1", "x2"), factors = "f1")
  expect_identical(unique(a$results$coefs$asDF$outcome), c("2", "3", "4"))
  expect_identical(unique(a$results$ame$asDF$outcome), c("1", "2", "3", "4"))
})

test_that("a numeric outcome's coefficient and outcome rows are added in .run()", {
  a <- init_zero(d[0, , drop = FALSE], dep = "mode_code", covs = c("x1", "x2"), factors = "f1")
  expect_identical(nrow(a$results$coefs$asDF), 0L)
  expect_identical(keys(a$results$predTests), c("cov:x1", "cov:x2", "factor:f1"))
  res <- raidermetrics::mnreg(d, dep = "mode_code", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")
  fit <- mnreg_fit(d, "mode_code", c("x1", "x2"), "f1")
  expect_identical(keys(res$coefs), fit$coefs$key)
  expect_identical(cols(res$coefs$asDF), fit_cols(fit$coefs))
  expect_identical(unique(res$coefs$asDF$outcome), c("2", "3", "4"))
})

grid <- rbind(data.frame(link = "logit", case = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"), base = NA),
              data.frame(link = "logit", case = c("oim", "cluster"), base = "Train"),
              data.frame(link = "probit", case = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"), base = NA),
              data.frame(link = "probit", case = "oim", base = "Train"))
for (i in seq_len(nrow(grid))) {
  g <- grid[i, ]
  base <- if (is.na(g$base)) NULL else g$base
  label <- sprintf("%s %s, base %s", g$link, g$case, if (is.null(base)) "default" else base)
  test_that(paste(label, ": every table equals mnreg_fit()'s output exactly"), {
    res <- do.call(run_mnreg, c(list(d, g$link, g$case, base), all_on))
    fit <- mn_main_fit(d, g$case, base = if (is.null(base)) "Car" else base, link = g$link)
    expect_rows_like_fit(res, fit, label)
    f <- fit$fit
    mf <- res$modelFit$asDF
    expect_identical(mf$n, as.integer(f$n))
    expect_identical(c(mf$ll, mf$r2p, mf$chi2, mf$p), c(f$ll, f$r2_p, f$chi2, f$chi2_p))
    expect_identical(mf$df, as.integer(f$chi2_df))
    if (f$weighted) {
      expect_false(res$modelFit$getColumn("aic")$visible)
    } else {
      expect_identical(c(mf$aic, mf$bic), c(f$aic, f$bic))
    }
    if (g$case %in% c("cluster", "pw_cluster")) expect_identical(mf$nclust, 40L)
    expect_identical(cols(res$coefs$asDF), fit_cols(fit$coefs))
    for (tab in list(c("ame", "ame"), c("mem", "mem"))) {
      expect_identical(cols(res[[tab[1]]]$asDF), fit_cols(fit[[tab[2]]]), info = paste(label, tab[1]))
    }
    expect_identical(cols(res$predMargins$asDF, c("est", "se", "lower", "upper")),
                     fit_cols(fit$pred_probs, c("est", "se", "lower", "upper")))
    expect_identical(cols(res$predTests$asDF, c("chi2", "df", "p")),
                     data.frame(chi2 = fit$pred_tests$chi2, df = fit$pred_tests$df, p = fit$pred_tests$p))
    expect_identical(cols(res$combineTests$asDF, c("chi2", "df", "p")),
                     data.frame(chi2 = fit$combine_tests$chi2, df = fit$combine_tests$df, p = fit$combine_tests$p))
    if (g$link == "logit") {
      expect_true(res$rrr$visible)
      expect_identical(cols(res$rrr$asDF), fit_cols(fit$rrr))
    } else {
      expect_false(res$rrr$visible)
    }
    lr <- g$case == "oim"
    for (tab in c("modelFit", "predTests", "combineTests"))
      expect_identical(res[[tab]]$getColumn("chi2")$title, paste(if (lr) "LR" else "Wald", chi_sq), info = tab)
    expect_identical(res$modelFit$getColumn("ll")$title, if (f$weighted) "Log pseudolikelihood" else "Log likelihood")
  })
}

test_that("the default tables, and visibility under the options", {
  res <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")
  for (tab in c("modelFit", "coefs", "ame", "predTests")) expect_true(res[[tab]]$visible, info = tab)
  for (tab in c("rrr", "mem", "predMargins", "combineTests")) expect_false(res[[tab]]$visible, info = tab)
  expect_false(res$modelFit$getColumn("nclust")$visible)
  noci <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1", ci = FALSE, mem = TRUE, predMargins = TRUE)
  for (tab in c("coefs", "ame", "mem")) expect_false(noci[[tab]]$getColumn("lower")$visible, info = tab)
  probit <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1", link = "probit", rrr = TRUE)
  expect_false(probit$rrr$visible)
  ci90 <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1", ciWidth = 90)
  expect_identical(ci90$coefs$getColumn("lower")$superTitle, "90% Confidence Interval")
  off <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1", ame = FALSE, predTests = FALSE)
  expect_false(off$ame$visible)
  expect_false(off$predTests$visible)
})

test_that("computation on demand: a table not shown is not computed, and a shown one is unchanged", {
  ns <- asNamespace("raidermetrics")
  restricted <- ns$mnreg_restricted_ll
  effects <- ns$mnreg_effects
  margins <- ns$mnreg_predictive_margins
  calls <- c(restricted = 0, effects = 0, margins = 0)
  local_mocked_bindings(
    mnreg_restricted_ll = function(...) { calls[["restricted"]] <<- calls[["restricted"]] + 1; restricted(...) },
    mnreg_effects = function(...) { calls[["effects"]] <<- calls[["effects"]] + 1; effects(...) },
    mnreg_predictive_margins = function(...) { calls[["margins"]] <<- calls[["margins"]] + 1; margins(...) },
    .package = "raidermetrics")
  count <- function(...) {
    calls[] <<- 0
    res <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1", ...)
    list(calls = calls, res = res)
  }
  # The defaults: AMEs and test (a) (three LR restricted fits under OIM)
  def <- count()
  expect_identical(def$calls, c(restricted = 3, effects = 1, margins = 0))
  # Everything on: MEMs, predictive margins and test (b)'s six restricted fits as well
  on <- count(mem = TRUE, predMargins = TRUE, combineTests = TRUE, rrr = TRUE)
  expect_identical(on$calls, c(restricted = 9, effects = 2, margins = 1))
  # Everything off: estimation only
  off <- count(ame = FALSE, predTests = FALSE)
  expect_identical(off$calls, c(restricted = 0, effects = 0, margins = 0))
  # Wald tests need no restricted fit
  rob <- count(seType = "robust", combineTests = TRUE)
  expect_identical(rob$calls[["restricted"]], 0)
  # The tables shown are the same whatever else is computed
  for (tab in c("modelFit", "coefs", "ame", "predTests")) expect_identical(def$res[[tab]]$asDF, on$res[[tab]]$asDF, info = tab)
  expect_identical(off$res$coefs$asDF, def$res$coefs$asDF)
  # The relative risk ratios only for the logit with the option on
  expect_null(mnreg_fit(d, "mode", c("x1", "x2"), "f1", rrr = FALSE)$rrr)
})

test_that("the base outcome: None, chosen, stale, absent, and ignored for a numeric outcome (decision 8)", {
  # mnreg() resolves its variable arguments as quosures, so names are passed as values through do.call()
  run <- function(data, dep, base) do.call(raidermetrics::mnreg, list(data = data, dep = dep, baseLevel = base,
                                                                      covs = c("x1", "x2"), factors = "f1"))
  none <- run(d, "mode", NULL)
  train <- run(d, "mode", "Train")
  expect_identical(unique(train$coefs$asDF$outcome), c("Car", "Bus", "Walk"))
  expect_identical(train$coefs$asDF$est, mn_main_fit(d, "oim", base = "Train")$coefs$estimate)
  # The base changes only the coefficients
  for (tab in c("modelFit", "ame", "predTests")) expect_equal(train[[tab]]$asDF, none[[tab]]$asDF, tolerance = 1e-10, info = tab)
  expect_length(notice_contents(train), 0)
  stale <- run(d, "mode", "Plane")
  expect_identical(notice_contents(stale), "'Plane' is not a level of 'mode', so the default base outcome, Car, is used.")
  expect_identical(stale$coefs$asDF, none$coefs$asDF)
  absent <- run(d[d$mode != "Train", ], "mode", "Train")
  expect_identical(notice_contents(absent)[1], "'Train' has no observations in the estimation sample, so the default base outcome, Car, is used.")
  expect_identical(unique(absent$coefs$asDF$outcome), c("Bus", "Walk"))
  # Decision 8: a numeric outcome ignores the option silently
  num <- run(d, "mode_code", "Train")
  expect_length(notice_contents(num), 0)
  expect_identical(num$coefs$asDF$est, run(d, "mode_code", NULL)$coefs$asDF$est)
  expect_identical(table_notes(num$coefs)[2], paste(
    "Base outcome: 1 (the default; to choose another, set mode_code to Nominal and choose it in Base outcome).",
    "Each coefficient compares an outcome with 1: a positive coefficient means that the predictor, or the factor level against",
    "its reference, is associated with a higher probability of the outcome relative to 1. Choosing another base outcome",
    "changes the coefficients and their z tests but not the predicted probabilities, the marginal effects or the tests",
    "across outcomes."))
})

test_that("reordering the outcome's levels changes only the base and the labels", {
  dr <- d
  dr$mode <- factor(d$mode, levels = rev(mn_labels))
  a <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")
  b <- raidermetrics::mnreg(dr, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")
  expect_identical(unique(b$coefs$asDF$outcome), c("Train", "Bus", "Car"))
  expect_equal(b$modelFit$asDF$ll, a$modelFit$asDF$ll, tolerance = 1e-13)
  expect_equal(b$predTests$asDF$chi2, a$predTests$asDF$chi2, tolerance = 1e-10)
  key <- function(df) paste(df$term, df$outcome)
  expect_equal(b$ame$asDF$est[match(key(a$ame$asDF), key(b$ame$asDF))], a$ame$asDF$est, tolerance = 1e-10)
})

test_that("the footnotes, word for word", {
  oim <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1",
                              rrr = TRUE, mem = TRUE, predMargins = TRUE, combineTests = TRUE)
  oim_se <- "Model-based standard errors, from the observed information. z tests and normal-based confidence intervals."
  expect_identical(table_notes(oim$modelFit), c(
    paste0("LR test of the slopes in every equation against a model with intercepts only, ", chi_sq, " on the number of slopes."),
    paste0("McFadden's pseudo ", r_sq, ", 1 - ll/ll0, where ll0 is the log likelihood of the model with intercepts only.")))
  base_logit <- paste(
    "Base outcome: Car (the default; choose another in Base outcome). Each coefficient compares an outcome with Car: a positive",
    "coefficient means that the predictor, or the factor level against its reference, is associated with a higher probability",
    "of the outcome relative to Car. Choosing another base outcome changes the coefficients and their z tests but not the",
    "predicted probabilities, the marginal effects or the tests across outcomes.")
  expect_identical(table_notes(oim$coefs), c(oim_se, base_logit, "Reference level of f1: Low income."))
  expect_identical(table_notes(oim$rrr), c(oim_se,
    "Relative risk ratios, exp(coefficient): the factor by which a one-unit increase multiplies the ratio of the outcome's probability to Car's.",
    "The intercept row is the relative risk of the outcome against Car when every covariate is 0 and every factor is at its reference level."))
  expect_identical(table_notes(oim$ame), c(oim_se, paste(
    "Effects on the probability of each category of mode. For a covariate, the average derivative; for a factor level, the",
    "average change in probability from the reference level. An effect of 0.05 is 5 percentage points. Each term's effects sum",
    "to zero across the categories, because the probabilities sum to one. Delta-method standard errors.")))
  expect_identical(table_notes(oim$mem), c(oim_se,
    "Evaluated at the means of the covariates and at the proportions of each factor level in the sample.", paste(
    "Effects on the probability of each category of mode. For a covariate, the derivative at the means; for a factor level,",
    "the change in probability from the reference level at the means. An effect of 0.05 is 5 percentage points. Each term's",
    "effects sum to zero across the categories, because the probabilities sum to one. Delta-method standard errors.")))
  expect_identical(table_notes(oim$predMargins), c(oim_se,
    "The average predicted probability of each category with every row set to the given level."))
  independence <- paste(
    "These tests assume that the observations are independent. When the observations come in groups, such as students within",
    "schools, and a predictor varies between the groups, the tests reject far too often, even when the hypothesis is true.",
    "For grouped data, choose Clustered standard errors.")
  expect_identical(table_notes(oim$predTests), c(
    paste0("LR test that all of the term's coefficients are zero in every equation (the model against the model without the ",
           "term), ", chi_sq, " on the number of coefficients tested."),
    "The test does not depend on the base outcome: it covers the term's coefficients in every equation at once.",
    independence))
  combine <- paste(
    "Test that two outcomes have the same coefficients apart from their intercepts, so that they could be combined into one",
    "category. When one of the two is the base outcome, Car, the test is that the other outcome's slopes are all zero, its",
    "intercept left free.")
  expect_identical(table_notes(oim$combineTests), c(
    paste0("LR test against the model with the two outcomes' slopes constrained to be equal, ", chi_sq, " on the number of slopes."),
    "The test does not depend on the base outcome.", independence, combine))

  # Robust: the independence footnote's Robust form; Wald wording
  rob <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1", seType = "robust",
                              combineTests = TRUE)
  rob_ind <- paste(
    "Robust standard errors allow for unequal variances but not for grouped observations. When the observations come in",
    "groups, such as students within schools, and a predictor varies between the groups, these tests reject far too often,",
    "even when the hypothesis is true. For grouped data, choose Clustered standard errors.")
  expect_identical(table_notes(rob$predTests), c(
    paste0("Wald test that all of the term's coefficients are zero in every equation, using the selected standard errors, ",
           chi_sq, " on the number of coefficients tested."),
    "The test does not depend on the base outcome: it covers the term's coefficients in every equation at once.", rob_ind))
  expect_identical(table_notes(rob$combineTests)[c(1, 3)],
                   c(paste0("Wald test using the selected standard errors, ", chi_sq, " on the number of slopes."), rob_ind))
  expect_identical(table_notes(rob$coefs)[1],
                   "Robust standard errors, with the small-sample adjustment n/(n - 1). z tests and normal-based confidence intervals.")

  # Clustered with weights, probit, base Train: the cluster footnotes (Model Fit's too), the weighted notes
  cl <- raidermetrics::mnreg(d, dep = "mode", baseLevel = "Train", covs = c("x1", "x2"), factors = "f1", link = "probit",
                             seType = "cluster", cluster = "cluster_id", weights = "w", combineTests = TRUE)
  expect_identical(table_notes(cl$modelFit), c(
    paste0("Wald test of the slopes in every equation using the selected standard errors, ", chi_sq, " on the number of slopes."),
    paste("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the",
          "hypothesis is true. Treat a p-value close to the cutoff with caution."),
    paste0("McFadden's pseudo ", r_sq, ", 1 - ll/ll0, where ll0 is the log likelihood of the model with intercepts only."),
    paste0("Pseudo ", r_sq, " is computed from the pseudo-likelihood."),
    "AIC and BIC are not shown: with probability weights the log likelihood is a pseudo-likelihood, so information criteria are not defined.",
    "Sum of weights: 4,636.452."))
  clusters <- paste("With few clusters, or clusters of very different sizes, the clustered tests can reject too often even",
                    "when the hypothesis is true. Treat a p-value close to the cutoff with caution.")
  expect_identical(table_notes(cl$predTests)[3], clusters)
  expect_identical(table_notes(cl$combineTests)[3], clusters)
  expect_identical(table_notes(cl$coefs), c(
    paste("Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). z tests and normal-based confidence",
          "intervals. Estimates are weighted by w (probability weights)."),
    "Probit: the outcomes' errors are independent standard normal variables, each with variance 1.",
    paste("Base outcome: Train. Each coefficient compares an outcome with Train: a positive coefficient favors the outcome over",
          "Train. How much the probabilities change depends on every outcome's coefficients, which the marginal effects take",
          "into account. Choosing another base outcome changes the coefficients and their z tests but not the predicted",
          "probabilities, the marginal effects or the tests across outcomes."),
    "Reference level of f1: Low income."))
  expect_match(table_notes(cl$combineTests)[4], "When one of the two is the base outcome, Train, the test", fixed = TRUE)

  # No factors; no predictors
  # No factors: Predictive Margins would have no rows, and jamovi shows no
  # footnote on a table with no rows (CONVENTIONS 5), so the table is hidden
  # and the explanation is an INFO Notice, only with its checkbox on
  nof <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1", predMargins = TRUE)
  expect_false(nof$predMargins$visible)
  expect_true("There are no factors in the model, so there are no predictive margins." %in% notice_contents(nof))
  expect_false("There are no factors in the model, so there are no predictive margins." %in% notice_contents(raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1")))
  # No predictors: the two test tables are hidden, with one Notice for both
  np <- raidermetrics::mnreg(e, dep = "mode", baseLevel = NULL, combineTests = TRUE)
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(np$modelFit))
  expect_false(np$predTests$visible)
  expect_false(np$combineTests$visible)
  expect_identical(sum(notice_contents(np) == "With no predictors there are no tests."), 1L)
  np_off <- raidermetrics::mnreg(e, dep = "mode", baseLevel = NULL, predTests = FALSE)
  expect_false("With no predictors there are no tests." %in% notice_contents(np_off))
  expect_identical(nrow(np$predTests$asDF), 0L)
})

test_that("the tests' footnotes: few clusters (rank) and an LR test whose restricted fit does not converge", {
  r3 <- raidermetrics::mnreg(e, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1", seType = "cluster",
                             cluster = "g3", combineTests = TRUE)
  expect_true(paste("The Wald test is not available: with 3 clusters the clustered variance matrix has rank 2, less than the",
                    "15 coefficients, so the slopes cannot be tested jointly.") %in% table_notes(r3$modelFit))
  expect_identical(r3$predTests$footnotes, c(
    "The test is not available: with 3 clusters the clustered variance matrix of the tested coefficients has rank 2, less than the 3 coefficients tested.",
    "The test is not available: with 3 clusters the clustered variance matrix of the tested coefficients has rank 2, less than the 6 coefficients tested."))
  expect_identical(r3$combineTests$footnotes,
    "The test is not available: with 3 clusters the clustered variance matrix of the tested coefficients has rank 2, less than the 4 coefficients tested.")
  expect_true(all(is.na(r3$predTests$asDF$chi2)))
  # A restricted fit that does not converge (mocked)
  local_mocked_bindings(mnreg_restricted_ll = function(...) NA_real_, .package = "raidermetrics")
  un <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1", combineTests = TRUE)
  expect_identical(un$predTests$footnotes, c(
    "The likelihood-ratio test is not available: the model without x1 did not converge.",
    "The likelihood-ratio test is not available: the model without x2 did not converge.",
    "The likelihood-ratio test is not available: the model without f1 did not converge."))
  expect_identical(un$combineTests$footnotes[1],
    "The likelihood-ratio test is not available: the model with the slopes of Car and Bus constrained to be equal did not converge.")
  expect_length(un$combineTests$footnotes, 6)
})

test_that("the Notices, word for word", {
  run <- function(data, ...) raidermetrics::mnreg(data, dep = "mode", baseLevel = NULL, ...)
  expect_identical(notice_contents(run(e, covs = c("x1_miss", "x2"), factors = "f1")),
                   "25 rows were excluded because they have missing values.")
  expect_identical(notice_contents(run(e, covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "cluster_id", weights = "w_neg")),
                   "20 rows were excluded because their probability weights are negative.")
  expect_identical(notice_contents(run(e, covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "cluster_id", weights = "w_zero")),
                   "20 rows were excluded because their probability weights are zero.")
  expect_identical(notice_contents(run(e, covs = c("x1", "x2", "x3"), factors = "f1")),
                   "Omitted because of perfect collinearity with earlier terms: x3.")
  expect_identical(notice_contents(run(e, covs = c("x1", "x2"), factors = "f_one")),
    "f_one = 4 predicts the outcome perfectly: all 40 of its rows are in category 'Bus'. The level and its rows were left out.")
  expect_identical(notice_contents(run(e, covs = c("x1", "x2"), factors = "f_single")),
    "f_single = 4 predicts the outcome perfectly: its only row is in category 'Bus'. The level and its row were left out.")
  e2 <- e
  e2$f_first <- factor(e$f_one, levels = c("4", "1", "2", "3"))
  expect_identical(notice_contents(run(e2, covs = c("x1", "x2"), factors = "f_first"))[2],
    "The first level of f_first was left out because it predicts the outcome perfectly, so 1 is the reference level.")
  e2$f_unused <- factor(as.character(e$f1), levels = c("None", mn_f1_levels))
  expect_identical(notice_contents(run(e2, covs = c("x1", "x2"), factors = "f_unused")), c(
    "Levels of f_unused with no observations in the estimation sample are shown as omitted: None.",
    "The first level of f_unused has no observations in the estimation sample, so Low income is the reference level."))
  e2$y_empty_f <- factor(mn_labels[e$y_empty], levels = mn_labels)
  expect_identical(notice_contents(raidermetrics::mnreg(e2, dep = "y_empty_f", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")), c(
    "405 rows were excluded because they have missing values.",
    "Category 'Train' of 'y_empty_f' has no observations in the estimation sample, so it was left out."))
  e2$y_two_empty <- factor(as.character(e$mode), levels = c(mn_labels, "Plane", "Ship"))
  expect_identical(notice_contents(raidermetrics::mnreg(e2, dep = "y_two_empty", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")),
    "Categories 'Plane' and 'Ship' of 'y_two_empty' have no observations in the estimation sample, so they were left out.")
  expect_identical(notice_contents(raidermetrics::mnreg(e, dep = "y_many11", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1")),
    "'y_many11' has 11 categories, so the model has 50 coefficients. If it is a continuous measure, Linear Regression may be more suitable.")
  expect_identical(notice_contents(run(e, covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "g3")),
    paste("There are only 3 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so",
          "treat the p-values and confidence intervals with caution."))
  expect_identical(notice_contents(run(d, covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id")),
    "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it.")
  dl <- d
  attr(dl, "jmv-weights") <- dl$w
  wl <- run(dl, covs = c("x1", "x2"), factors = "f1")
  expect_identical(notice_contents(wl), "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(wl$coefs$asDF, run(d, covs = c("x1", "x2"), factors = "f1")$coefs$asDF)
})

test_that("the rejection messages, word for word", {
  # Names are passed as values through do.call(): mnreg() resolves its variable arguments as quosures
  m <- function(data, dep = "mode", ...) {
    tryCatch({ do.call(raidermetrics::mnreg, c(list(data = data, dep = dep, baseLevel = NULL), list(...))); NA_character_ },
             error = conditionMessage)
  }
  expect_identical(m(e, "y2", covs = c("x1", "x2"), factors = "f1"),
    "The dependent variable 'y2' has only two categories in the rows used. Use Binary Regression (Logit/Probit) for an outcome with two categories.")
  e3 <- e
  e3$y_const <- 1
  e3$ychr <- as.character(e$mode)
  expect_identical(m(e3, "y_const", covs = "x1"),
    "The dependent variable 'y_const' takes only one value in the rows used, so the model cannot be estimated.")
  expect_identical(m(e3, "ychr", covs = "x1"), "The dependent variable 'ychr' must be numeric, or a Nominal or Ordinal variable.")
  expect_identical(m(e, "y_many31", covs = c("x1", "x2"), factors = "f1"),
    "'y_many31' has 31 categories, more than the 30 a multinomial model allows here. Combine categories, or if it is a continuous measure, use Linear Regression.")
  # MD2: the factor, the level and the outcomes, with the advice to merge
  expect_identical(m(e, covs = c("x1", "x2"), factors = "f_never"), paste(
    "f_never = 4 has no rows in category 'Walk' of 'mode', so its coefficients would be infinite and the model cannot be",
    "estimated. Merge 4 with another level of f_never, or merge 'Walk' with another category of 'mode'."))
  e4 <- e
  e4$f_two <- e$f_never
  e4$f_two[e4$f_two == "4" & e4$mode == "Train"] <- "1"
  expect_identical(m(e4, covs = c("x1", "x2"), factors = "f_two"), paste(
    "f_two = 4 has no rows in categories 'Train' or 'Walk' of 'mode', so its coefficients would be infinite and the model",
    "cannot be estimated. Merge 4 with another level of f_two, or merge each of those categories with another category of 'mode'."))
  expect_identical(m(e, covs = c("x1", "x2"), factors = c("f_never", "f_nobase")), paste(
    "Some factor levels have no rows in some categories of 'mode': f_never = 4 has none in 'Walk'; f_nobase = 4 has none",
    "in 'Car'. Their coefficients would be infinite, so the model cannot be estimated. Merge each such level with another",
    "level of its factor, or merge the categories with others."))
  # The covariate splits; the quasi-complete one without a Factors hint (decision 6)
  expect_identical(m(e, covs = c("x1", "x2", "x_rest"), factors = "f1"), paste(
    "x_rest predicts the outcome perfectly: its values in categories 'Car', 'Bus' and 'Train' are all less than its values",
    "in category 'Walk'. Its coefficients would be infinite, so the model cannot be estimated. Remove x_rest from the model."))
  expect_identical(m(e, covs = c("x1", "x2", "x_block"), factors = "f1"), paste(
    "x_block predicts the outcome perfectly: its values in categories 'Car' and 'Bus' are all less than its values in",
    "categories 'Train' and 'Walk'. Its coefficients would be infinite, so the model cannot be estimated. Remove x_block",
    "from the model."))
  quasi <- m(e, covs = c("x1", "x2", "x_restq"), factors = "f1")
  expect_identical(quasi, paste(
    "x_restq predicts the outcome perfectly except at x_restq = 1: apart from rows at that value, its values in categories",
    "'Car', 'Bus' and 'Train' are all less than its values in category 'Walk'. Its coefficients would be infinite, so the",
    "model cannot be estimated. Remove x_restq from the model."))
  expect_false(grepl("Factors", quasi, fixed = TRUE))
  e3$y_comb_f <- factor(mn_labels[e$y_comb], levels = mn_labels)
  expect_identical(m(e3, "y_comb_f", covs = c("x1", "x2"), factors = "f1"), paste(
    "A combination of the predictors predicts the outcome perfectly for 1995 rows (their predicted probabilities are 0 or",
    "1), so the coefficients would be infinite. Remove one or more of the predictors."))
  expect_identical(m(d, covs = c("x1", "x2"), factors = "f1", weights = "w"), "Probability weights require Robust or Clustered standard errors.")
  expect_identical(m(d[0, ], covs = c("x1", "x2"), factors = "f1"),
    "There are no complete rows: every row has a missing value in at least one variable in the model.")
  expect_identical(m(transform(d, one = 1), covs = "x1", seType = "cluster", cluster = "one"),
    "Clustered standard errors need at least two clusters in the estimation sample.")
  expect_identical(m(d, covs = "x1", seType = "cluster"),
    "Clustered standard errors need a cluster variable. Choose one, or choose another type of standard errors.")
  expect_identical(m(d, covs = c("x1", "x1")), "Each variable can appear only once in the model: x1.")
})

test_that("not_converged: the iteration limit, and decision 9's wording for estimates that are not unique", {
  rej <- function() tryCatch({ raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1"); NA_character_ },
                             error = conditionMessage)
  local_mocked_bindings(mnreg_fit = function(...) rm_reject("not_converged", iterations = 300L, status = "singular"),
                        .package = "raidermetrics")
  expect_identical(rej(), paste(
    "The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict",
    "the outcome perfectly, or are nearly collinear."))
  local_mocked_bindings(mnreg_fit = function(...) rm_reject("not_converged", iterations = 300L, status = "max_iter"),
                        .package = "raidermetrics")
  expect_identical(rej(), paste(
    "The estimates did not converge after 300 iterations. Check for predictors that nearly predict the outcome perfectly,",
    "or that have very large values; rescaling them can help."))
  # The estimator's own iteration limit gives the code and status the layer reads
  r <- expect_reject(mnreg_fit(d, "mode", "x1", maxIter = 0), "not_converged")
  expect_identical(r$data$status, "max_iter")
})

test_that("syntax mode quotes non-syntactic names, writes the base, and the call reproduces the results", {
  dep <- "travel mode (main)"
  cov <- paste0("r", intToUtf8(0xe9), "gion score")
  fac <- "group's"
  data <- d
  names(data)[match(c("mode", "x1", "f1"), names(data))] <- c(dep, cov, fac)
  for (args in list(list(seType = "oim", cluster = NULL, weights = NULL, link = "logit", base = NULL),
                    list(seType = "oim", cluster = NULL, weights = NULL, link = "logit", base = "Train"),
                    list(seType = "cluster", cluster = "cluster_id", weights = "w", link = "probit", base = "Walk"))) {
    options <- mnregOptions$new(dep = dep, baseLevel = args$base, covs = c(cov, "x2"), factors = fac, link = args$link,
                                seType = args$seType, cluster = args$cluster, weights = args$weights, ciWidth = 90,
                                rrr = TRUE, mem = TRUE, predMargins = TRUE, combineTests = TRUE)
    analysis <- mnregClass$new(options = options, data = data)
    analysis$run()
    source <- analysis$asSource()
    expect_match(source, "dep = `travel mode (main)`", fixed = TRUE)
    expect_match(source, paste0("covs = vars(\"", cov, "\", x2)"), fixed = TRUE)
    expect_match(source, "factors = `group's`", fixed = TRUE)
    expect_match(source, if (is.null(args$base)) "baseLevel = NULL" else paste0("baseLevel = \"", args$base, "\""), fixed = TRUE)
    expect_match(source, "combineTests = TRUE", fixed = TRUE)
    replayed <- eval(parse(text = source)[[1]], envir = list(data = data), enclos = globalenv())
    for (tab in c("modelFit", "coefs", "rrr", "ame", "mem", "predMargins", "predTests", "combineTests")) {
      expect_identical(replayed[[tab]]$asDF, analysis$results[[tab]]$asDF, info = tab)
    }
  }
})

test_that("no predictors: the marginal-effects tables are hidden, with one Notice", {
  # No predictors: the two marginal-effects tables would have no rows, and jamovi
  # shows no footnote on a table with no rows (CONVENTIONS 5), so both are
  # hidden, with one INFO Notice when either checkbox is on
  text <- "With no predictors there are no marginal effects."
  for (on in list(c(TRUE, TRUE), c(TRUE, FALSE), c(FALSE, TRUE))) {
    res <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, ame = on[1], mem = on[2])
    expect_false(res$ame$visible)
    expect_false(res$mem$visible)
    expect_identical(sum(notice_contents(res) == text), 1L)
  }
  off <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, ame = FALSE, mem = FALSE)
  expect_false(off$ame$visible)
  expect_false(text %in% notice_contents(off))
  # With a predictor both tables are shown, with no Notice
  one <- raidermetrics::mnreg(d, dep = "mode", baseLevel = NULL, covs = "x1", ame = TRUE, mem = TRUE)
  expect_true(one$ame$visible)
  expect_true(one$mem$visible)
  expect_false(text %in% notice_contents(one))
})
