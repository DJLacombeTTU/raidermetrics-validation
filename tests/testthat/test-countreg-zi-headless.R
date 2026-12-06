# test-countreg-zi-headless.R
#
# The jamovi layer of the count analyses with the zero-inflated model
# (COUNT_SPEC.md, Section 9, Z1, "Tests"), R/poissonreg.b.R and R/nbreg.b.R
# over R/countreg_layer.R, called headless as an R user would call
# raidermetrics::poissonreg() and raidermetrics::nbreg():
#   - test Z6, .init() on zero rows with inflation on, both analyses: the
#     Equation column, the inflation rows from the factors' levels, the
#     effect rows of both equations, the Zero Inflation table's rows;
#   - test Z3, every table and its visibility under both models and the grid
#     cases, equal to countreg_fit()'s output exactly; the Equation column;
#     the footnotes word for word, the Zero Inflation table's three p cases
#     included; the defaults; the hidden statistics under robust SEs and
#     weights; the Notices and rejections of Z1 word for word;
#     inflation_ignored with the checkbox off; the syntax-mode round trip;
#   - test Z10's layer part: at the full boundary pi -> 0, zeroInflated =
#     TRUE gives the zeroInflated = FALSE analysis's tables, with the
#     inflation rows blank and the INFO Notice inflation_boundary.
# The R equivalent block (test Z8) is tested by
# test-countreg-zi-r-equivalent.R.

d <- read_sim_count()
d$lnmonths <- log(d$months_observed)
zi_cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "prb_oim", "icons_oim", "offset_oim")
chi_sq <- "\u03c7\u00b2"
alpha <- "\u03b1"
pi_ <- "\u03c0"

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
cnt_fun <- function(model) if (model == "poisson") raidermetrics::poissonreg else raidermetrics::nbreg
case_se <- function(case) if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
# The analysis for a grid case of scripts 51 and 52 (zi_grid_fit() is the
# estimator's call for the same case)
run_zi <- function(model, case, ...) {
  se <- case_se(case)
  cnt_fun(model)(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                 exposure = if (case == "offset_oim") NULL else "months_observed",
                 offset = if (case == "offset_oim") "lnmonths" else NULL,
                 seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w",
                 zeroInflated = TRUE, inflCovs = if (case != "icons_oim") "x2", inflFactors = if (case != "icons_oim") "f1",
                 inflLink = if (startsWith(case, "prb_")) "probit" else "logit", ...)
}
reject_message <- function(model, ...) tryCatch({ cnt_fun(model)(...); NA_character_ }, error = conditionMessage)
new_analysis <- function(model, data, ...) {
  if (model == "poisson") poissonregClass$new(options = poissonregOptions$new(...), data = data)
  else nbregClass$new(options = nbregOptions$new(...), data = data)
}

# ---- Test Z6: .init() on zero rows ------------------------------------------

test_that(".init() on zero rows with inflation builds the rows and keys countreg_fit() produces, both analyses", {
  specs <- list(
    list(covs = c("x1", "x2"), factors = "f1", ic = "x2", ifac = "f1"),
    # a covariate and a factor only in the inflation equation
    list(covs = "x1", factors = character(0), ic = "x2", ifac = "f1"),
    # intercept-only inflation
    list(covs = c("x1", "x2"), factors = "f1", ic = character(0), ifac = character(0)))
  for (model in c("poisson", "nb2")) {
    for (s in specs) {
      label <- paste(model, paste(s$covs, collapse = "+"), "|", paste(c(s$ic, s$ifac), collapse = "+"))
      analysis <- new_analysis(model, d[0, , drop = FALSE], dep = "late_payments_zi", covs = s$covs, factors = s$factors,
                               exposure = "months_observed", zeroInflated = TRUE, inflCovs = s$ic, inflFactors = s$ifac)
      analysis$init()
      expect_identical(nrow(analysis$data), 0L)
      fit <- countreg_fit(d, "late_payments_zi", s$covs, s$factors, exposure = "months_observed", model = model,
                          zeroInflated = TRUE, inflCovs = s$ic, inflFactors = s$ifac)
      res <- analysis$results
      expect_identical(keys(res$coefs), fit$coefs$key, info = label)
      expect_identical(res$coefs$asDF$term, fit$coefs$label, info = label)
      expect_identical(res$coefs$asDF$eq, ifelse(fit$coefs$equation == "count", "Count", "Inflation"), info = label)
      expect_true(res$coefs$getColumn("eq")$visible, info = label)
      expect_identical(keys(res$irr), fit$irr$key, info = label)
      expect_identical(keys(res$ame), fit$ame$key, info = label)
      expect_identical(res$ame$asDF$term, fit$ame$label, info = label)
      expect_identical(keys(res$mem), fit$mem$key, info = label)
      expect_identical(keys(res$predMargins), fit$pred_margins$key, info = label)
      expect_identical(res$predMargins$asDF$level, fit$pred_margins$level, info = label)
      expect_identical(res$zeroInflation$asDF$model, c("Observed", "Zero-inflated", "Without zero inflation"), info = label)
      expect_true(res$zeroInflation$visible, info = label)
      if (model == "poisson") expect_false(res$gof$visible, info = label)
    }
  }
  # Without inflation the Equation column and the Zero Inflation table are
  # hidden, and the inflation boxes add no rows
  for (model in c("poisson", "nb2")) {
    analysis <- new_analysis(model, d[0, , drop = FALSE], dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                             inflCovs = "x2", inflFactors = "f1")
    analysis$init()
    res <- analysis$results
    expect_false(res$coefs$getColumn("eq")$visible)
    expect_false(res$zeroInflation$visible)
    expect_false(any(startsWith(keys(res$coefs), "eq:inflate|")))
    # the comparison checkbox hides the table with inflation on
    analysis <- new_analysis(model, d[0, , drop = FALSE], dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                             zeroInflated = TRUE, ziTable = FALSE)
    analysis$init()
    expect_false(analysis$results$zeroInflation$visible)
  }
})

# ---- Test Z3: every table, both models, the grid cases ----------------------

for (model in c("poisson", "nb2")) {
  for (case in zi_cases) {
    test_that(paste("headless zero-inflated", model, case, ": every table equals countreg_fit() exactly"), {
      se <- case_se(case)
      weighted <- startsWith(case, "pw_")
      lr_shown <- se == "oim" && !weighted
      res <- run_zi(model, case, mem = TRUE, predMargins = TRUE, freqTable = TRUE)
      fit <- zi_grid_fit(d, model, case)
      f <- fit$fit

      mf <- res$modelFit
      expect_identical(mf$asDF$n, f$n)
      expect_identical(mf$asDF$ll, f$ll)
      expect_identical(mf$asDF$r2, f$r2_mcfadden)
      expect_identical(mf$asDF$chi2, f$chi2)
      expect_identical(mf$asDF$df, f$chi2_df)
      expect_identical(mf$asDF$p, f$chi2_p)
      expect_identical(mf$getColumn("aic")$visible, !weighted)
      if (!weighted) {
        expect_identical(mf$asDF$aic, f$aic)
        expect_identical(mf$asDF$bic, f$bic)
      }
      expect_identical(mf$getColumn("chi2")$title, if (se == "oim") paste("LR", chi_sq) else paste("Wald", chi_sq))

      expect_identical(keys(res$coefs), fit$coefs$key)
      expect_identical(cols6(res$coefs$asDF), fit_cols6(fit$coefs))
      expect_identical(res$coefs$asDF$eq, ifelse(fit$coefs$equation == "count", "Count", "Inflation"))
      expect_true(res$coefs$getColumn("eq")$visible)
      expect_identical(cols6(res$irr$asDF), fit_cols6(fit$irr))
      expect_false(any(startsWith(keys(res$irr), "eq:inflate|")))
      expect_identical(cols6(res$ame$asDF), fit_cols6(fit$ame))
      expect_identical(cols6(res$mem$asDF), fit_cols6(fit$mem))
      pm <- res$predMargins$asDF[c("est", "se", "lower", "upper")]
      rownames(pm) <- NULL
      expect_identical(pm, fit_cols6(fit$pred_margins)[c("est", "se", "lower", "upper")])

      zt <- res$zeroInflation
      expect_true(zt$visible)
      z <- zt$asDF
      expect_identical(z$model, c("Observed", "Zero-inflated", "Without zero inflation"))
      expect_identical(z$zerosPct, 100 * c(f$zeros_obs, f$zeros_zi, f$zeros_plain))
      expect_identical(z$ll[2:3], c(f$ll, f$ll_plain))
      expect_identical(z$piBar[2], f$pi_bar)
      expect_true(all(is.na(c(z$ll[1], z$aic[1], z$bic[1], z$piBar[c(1, 3)], z$lr[c(1, 3)], z$p[c(1, 3)]))))
      if (weighted) {
        expect_true(all(is.na(c(z$aic, z$bic))))
      } else {
        expect_identical(z$aic[2:3], c(f$aic, f$aic_plain))
        expect_identical(z$bic[2:3], c(f$bic, f$bic_plain))
      }
      expect_identical(zt$getColumn("ll")$title, if (weighted) "Log pseudolikelihood" else "Log likelihood")
      if (lr_shown) {
        expect_identical(z$lr[2], f$lr_zi)
        # the p-value only with the intercept alone in the inflation equation
        if (case == "icons_oim") expect_identical(z$p[2], f$lr_zi_p) else expect_true(is.na(z$p[2]))
      } else {
        expect_true(is.na(z$lr[2]) && is.na(z$p[2]))
      }

      if (model == "nb2") {
        dp <- res$dispersion$asDF
        rownames(dp) <- NULL
        disp <- fit$dispersion[c("estimate", "se", "lower", "upper")]
        names(disp) <- c("est", "se", "lower", "upper")
        rownames(disp) <- NULL
        expect_identical(dp[c("est", "se", "lower", "upper")], disp)
        od <- res$odTest$asDF
        expect_identical(od$test, paste0("Likelihood ratio, ", alpha, " = 0 (zero-inflated Poisson)"))
        if (se == "oim") {
          expect_identical(od$chi2, f$lr_alpha)
          expect_identical(od$p, f$lr_alpha_p)
        } else {
          expect_true(is.na(od$chi2) && is.na(od$p))
        }
      } else {
        expect_false(res$gof$visible)
      }

      ft <- res$freqTable$asDF
      tab <- fit$freq$table
      expect_identical(keys(res$freqTable), tab$count)
      expect_identical(if (weighted) ft$wpct else ft$pct, 100 * tab$observed)
      expect_identical(ft$pred, 100 * tab$predicted)
    })
  }
}

test_that("the defaults with inflation: Robust for ZIP, Model-based for ZINB, logit, the comparison shown", {
  for (model in c("poisson", "nb2")) {
    plain <- cnt_fun(model)(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                            zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1")
    explicit <- run_zi(model, if (model == "poisson") "robust" else "oim")
    expect_identical(plain$coefs$asDF, explicit$coefs$asDF)
    expect_identical(plain$zeroInflation$asDF, explicit$zeroInflation$asDF)
    expect_identical(plain$options$inflLink, "logit")
    expect_true(plain$zeroInflation$visible)
    hidden <- cnt_fun(model)(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                             zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", ziTable = FALSE)
    expect_false(hidden$zeroInflation$visible)
    expect_identical(hidden$coefs$asDF, plain$coefs$asDF)
  }
  expect_false(poissonregOptions$new()$option("zeroInflated")$default)
  expect_false(nbregOptions$new()$option("zeroInflated")$default)
  expect_true(nbregOptions$new()$option("ziTable")$default)
})

# ---- Footnotes, word for word -----------------------------------------------

robust_zip_note <- paste(
  "Robust standard errors, with the small-sample adjustment n/(n - 1). They allow any variance of 'late_payments_zi'",
  "given the predictors, but assume that the observations are independent; for grouped observations choose Clustered.",
  "z tests and normal-based confidence intervals. Unlike Poisson regression's, the zero-inflated model's estimates need",
  "the whole model to be right; robust standard errors protect the inference about the fitted model, not the model itself.")
oim_zinb_note <- paste0(
  "Model-based standard errors, from the observed information of both equations and ln ", alpha, " together. They ",
  "assume that the zero-inflated negative binomial model holds exactly. z tests and normal-based confidence intervals.")
oim_zip_note <- paste(
  "Model-based standard errors, from the observed information of both equations. They assume that the zero-inflated",
  "Poisson model holds exactly. Counts that vary more than it allows make them too small; robust standard errors, the",
  "default, do not need the assumption. z tests and normal-based confidence intervals.")
zi_effects <- paste0("With zero inflation the expected count is (1 - ", pi_, ") \u00d7 the count part's mean, and an effect ",
                     "includes the change in ", pi_, ".")
zi_compare <- paste0(
  "Compares the model with zero inflation with the same model without it, fitted to the same rows. Zeros %: the ",
  "observed share of rows with 'late_payments_zi' = 0, and each model's average predicted probability of 0. Average ",
  pi_, ": the average probability of an excess zero.")
zi_lr_p <- paste0(
  "Likelihood-ratio test of no zero inflation. With an inflation equation of the intercept alone, no zero inflation ",
  "means ", pi_, " = 0, the edge of the possible values, so the p-value is half the ", chi_sq, "(1) upper tail ",
  "(\u03c7\u0304\u00b2(01)).")
zi_no_p <- paste(
  "No p-value: without zero inflation the inflation equation's coefficients are not identified, so the",
  "likelihood-ratio statistic has no standard distribution. Compare AIC and BIC, or test zero inflation with the",
  "intercept alone in the inflation equation.")
zi_overdispersion <- paste(
  "Excess zeros against the Poisson model can also come from overdispersion. Negative Binomial Regression with a",
  "zero-inflated model separates the two.")

test_that("ZIP, the default with an exposure: every footnote word for word", {
  res <- run_zi("poisson", "robust", mem = TRUE, predMargins = TRUE, freqTable = TRUE)
  expect_identical(table_notes(res$modelFit), c(
    paste("Wald test of the count equation's slopes using the selected standard errors,", chi_sq, "on the number of slopes."),
    paste("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the model with the count equation's",
          "intercept only and the same inflation equation."),
    "AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients of both equations."))
  expect_identical(table_notes(res$outcomeSummary), c(
    paste("The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are",
          "unconditional; the Zero Inflation table checks the zeros given the predictors."),
    "Count per unit of months_observed: the sum of the counts over the sum of months_observed."))
  expect_identical(table_notes(res$coefs), c(
    paste0("The model is for the expected count of 'late_payments_zi': E(late_payments_zi | predictors) = (1 - ", pi_,
           ") \u00d7 months_observed \u00d7 exp(xb), where ", pi_, ", the probability that a row is an excess zero, is ",
           "the logistic function of zg."),
    paste("Inflation: the logit of the probability that 'late_payments_zi' is an excess zero, a row that is always 0; a",
          "positive coefficient raises it."),
    robust_zip_note, "Reference level of f1: Low income.", "Reference level of f1 in the inflation equation: Low income."))
  expect_identical(table_notes(res$irr), c(robust_zip_note,
    paste("Incidence-rate ratios, exp(coefficient), for the count part: the factor by which a one-unit increase multiplies",
          "the expected count of 'late_payments_zi' among rows that are not excess zeros, per unit of months_observed."),
    paste("The intercept row is the count part's expected count per unit of months_observed when every covariate is 0 and",
          "every factor is at its reference level.")))
  expect_identical(table_notes(res$ame), c(robust_zip_note, paste(
    "Effects on the expected count of 'late_payments_zi', at each row's months_observed. For a covariate, the average",
    "derivative; for a factor level, the average change from the reference level. Delta-method standard errors.",
    zi_effects)))
  expect_identical(table_notes(res$mem), c(robust_zip_note,
    paste("Effects on the expected count of 'late_payments_zi'. For a covariate, the derivative at the means; for a",
          "factor level, the change from the reference level at the means. Delta-method standard errors.", zi_effects),
    paste("Evaluated at the means of the covariates and at the proportions of each factor level in both equations;",
          "months_observed is kept at each row's value and averaged.")))
  expect_identical(table_notes(res$predMargins), c(robust_zip_note, paste(
    "The average predicted count of 'late_payments_zi' with every row set to the given level, the level set in both",
    "equations.")))
  expect_identical(table_notes(res$freqTable)[2], paste(
    "Predicted %: the average over the rows of the model's probability of each count. With zero inflation, the",
    "predicted share of 0 includes the excess zeros."))
  expect_identical(table_notes(res$zeroInflation), c(zi_compare,
    "The likelihood-ratio test is not shown with robust or clustered standard errors: it assumes that the model holds exactly.",
    zi_overdispersion))
  # The Goodness of Fit table is hidden, with its Notice (Z1, Choices 2)
  expect_identical(notice_contents(res), paste(
    "The Goodness of Fit table tests the Poisson model without zero inflation, so it is not shown. The Zero Inflation",
    "table compares the two models."))
  expect_length(notice_contents(run_zi("poisson", "robust", gof = FALSE)), 0)
})

test_that("ZINB, the default with an exposure: every footnote word for word, and the three p-value cases", {
  res <- run_zi("nb2", "oim")
  expect_identical(table_notes(res$modelFit), c(
    paste("Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept",
          "only, the same inflation equation and the same exposure,", chi_sq, "on the number of slopes."),
    paste0("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the model with the count ",
           "equation's intercept only and the same inflation equation, its ", alpha, " estimated again."),
    paste0("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients of both equations and ", alpha, ".")))
  expect_identical(table_notes(res$coefs)[3], oim_zinb_note)
  expect_identical(table_notes(res$dispersion), c(
    paste0("Var(late_payments_zi | predictors, not an excess zero) = E + ", alpha, "E\u00b2, with E the count part's ",
           "mean; ", alpha, " = 0 is the zero-inflated Poisson model."),
    paste0(alpha, "'s standard error is by the delta method, and its interval is exp() of ln ", alpha, "'s.")))
  expect_identical(table_notes(res$odTest), paste0(
    "Compares this model with the zero-inflated Poisson model with the same predictors in both equations. Because ",
    alpha, " cannot be negative, the p-value is half the ", chi_sq, "(1) upper tail."))
  expect_identical(table_notes(res$zeroInflation), c(zi_compare, zi_no_p))
  expect_length(notice_contents(res), 0)
  # the intercept alone in the inflation equation: the LR test's p-value
  expect_identical(table_notes(run_zi("nb2", "icons_oim")$zeroInflation), c(zi_compare, zi_lr_p))
  # robust SEs and weights: the LR test (and with weights AIC and BIC) blank
  rob <- run_zi("nb2", "robust")
  expect_identical(table_notes(rob$zeroInflation), c(zi_compare,
    "The likelihood-ratio test is not shown with robust or clustered standard errors: it assumes that the model holds exactly."))
  expect_identical(table_notes(rob$odTest)[2], paste(
    "Not shown with robust or clustered standard errors or with probability weights: the test assumes the zero-inflated",
    "negative binomial model holds exactly."))
  pw <- run_zi("nb2", "pw_cluster")
  expect_identical(table_notes(pw$zeroInflation), c(paste0(
    "Compares the model with zero inflation with the same model without it, fitted to the same rows. Zeros %: the ",
    "weighted share of rows with 'late_payments_zi' = 0, and each model's weighted average predicted probability of 0. ",
    "Average ", pi_, ": the average probability of an excess zero."),
    "Not shown with probability weights: the likelihood-ratio test, AIC and BIC need a true likelihood."))
  expect_identical(table_notes(pw$coefs)[3], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow any variance and any",
    "correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence",
    "intervals. Estimates are weighted by w (probability weights)."))
})

test_that("the footnotes that follow the options: the probit link, an offset, model-based and clustered ZIP", {
  prb <- run_zi("nb2", "prb_oim")
  expect_identical(table_notes(prb$coefs)[1:2], c(
    paste0("The model is for the expected count of 'late_payments_zi': E(late_payments_zi | predictors) = (1 - ", pi_,
           ") \u00d7 months_observed \u00d7 exp(xb), where ", pi_, ", the probability that a row is an excess zero, is ",
           "the standard normal distribution function of zg."),
    paste("Inflation: the probit of the probability that 'late_payments_zi' is an excess zero, a row that is always 0; a",
          "positive coefficient raises it.")))
  off <- run_zi("poisson", "offset_oim", mem = TRUE)
  expect_identical(table_notes(off$modelFit)[1], paste(
    "Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept only,",
    "the same inflation equation and the same offset,", chi_sq, "on the number of slopes."))
  expect_identical(table_notes(off$coefs)[c(1, 3)], c(
    paste0("The model is for the expected count of 'late_payments_zi': E(late_payments_zi | predictors) = (1 - ", pi_,
           ") \u00d7 exp(lnmonths + xb), where ", pi_, ", the probability that a row is an excess zero, is the logistic ",
           "function of zg."), oim_zip_note))
  expect_identical(table_notes(off$irr)[c(2, 3)], c(
    paste("Incidence-rate ratios, exp(coefficient), for the count part: the factor by which a one-unit increase multiplies",
          "the expected count of 'late_payments_zi' among rows that are not excess zeros."),
    paste("The intercept row is the count part's expected count at lnmonths = 0 when every covariate is 0 and every factor",
          "is at its reference level.")))
  expect_identical(table_notes(off$mem)[3], paste(
    "Evaluated at the means of the covariates and at the proportions of each factor level in both equations; lnmonths is",
    "kept at each row's value, and exp(lnmonths) is averaged."))
  cl <- run_zi("poisson", "cluster")
  expect_identical(table_notes(cl$coefs)[3], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow any variance and any",
    "correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence",
    "intervals. Unlike Poisson regression's, the zero-inflated model's estimates need the whole model to be right;",
    "robust standard errors protect the inference about the fitted model, not the model itself."))
  # ZINB's clustered footnote is phase 1's
  expect_identical(table_notes(run_zi("nb2", "cluster")$coefs)[3], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow any variance and any",
    "correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence",
    "intervals."))
})

# ---- Notices and rejections, word for word -----------------------------------

e_ref <- read_zi_edge()
de <- zi_edge_data(e_ref)
# The analyses read a bare name as a column (jmvcore::resolveQuo()), so the
# variables are passed as values through do.call()
run_edge <- function(model, dep = "y", covs = c("x1", "x2"), factors = "f1", ic = "x2", ifac = "f1", ...) {
  do.call(cnt_fun(model), c(list(de, dep = dep, covs = covs, factors = factors, exposure = "months_observed",
                                 zeroInflated = TRUE, inflCovs = ic, inflFactors = ifac), list(...)))
}

test_that("the Notices with inflation: a level all at 0, alpha = 0, the count equation's level, the starts, the boxes unused", {
  for (model in c("poisson", "nb2")) {
    # Poisson also gives the Goodness of Fit table's Notice (its checkbox is on
    # by default)
    gof <- if (model == "poisson") paste(
      "The Goodness of Fit table tests the Poisson model without zero inflation, so it is not shown. The Zero Inflation",
      "table compares the two models.")
    # An inflation level whose 97 rows are all 0: omitted with its rows
    res <- run_edge(model, ifac = "f4")
    expect_identical(notice_contents(res), c(paste(
      "Inflation equation: f4 = 4: all 97 of its rows have 'y' = 0, so its probability of an excess zero would be 1.",
      "The level and its 97 rows were left out."), gof))
    key <- paste0("eq:inflate|", term_key_fac("f4", "4"))
    expect_identical(res$coefs$getCell(rowKey = key, "est")$value, "omitted")
    expect_identical(res$coefs$getCell(rowKey = key, "est")$footnotes, paste(
      "Omitted: every row at this level has 'y' = 0, so its probability of an excess zero would be 1. The level and its",
      "rows were left out."))
    # The same level in the count equation: CD6's rule, prefixed
    res <- run_edge(model, factors = "f4", ifac = NULL)
    expect_identical(notice_contents(res), c(paste(
      "Count equation: f4 = 4: all 97 of its rows have 'y' = 0, so its coefficient would be minus infinity. The level",
      "and its 97 rows were left out."), gof))
    # The checkbox off with the inflation boxes filled; in Negative Binomial
    # Regression the text names the score test too (W30, E3-1;
    # EXTENSIONS_SPEC.md, Section 3.5)
    res <- cnt_fun(model)(de, dep = "y", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                          inflCovs = "x2", inflFactors = "f1")
    expect_identical(notice_contents(res), if (model == "nb2")
      paste("The inflation covariates and factors (x2, f1) are used only when Zero-inflated model or Score test for zero",
            "inflation is checked, so they were ignored.")
    else
      "The inflation covariates and factors (x2, f1) are used only when Zero-inflated model is checked, so they were ignored.")
    plain <- cnt_fun(model)(de, dep = "y", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
    for (tab in c("modelFit", "coefs", "irr", "ame", "freqTable"))
      expect_identical(res[[tab]]$asDF, plain[[tab]]$asDF, info = tab)
  }
  # ZINB at alpha = 0: the ZIP fit, with the Notice and the footnote
  res <- run_edge("nb2", dep = "y_zip")
  expect_identical(notice_contents(res), paste0(
    "The data show no overdispersion beyond the zero inflation: the likelihood is largest at ", alpha, " = 0, the ",
    "zero-inflated Poisson model, so the estimates are its estimates. Poisson Regression with a zero-inflated model gives ",
    "the same coefficients."))
  expect_identical(table_notes(res$dispersion)[3], paste0(
    "The likelihood is largest at ", alpha, " = 0, the zero-inflated Poisson model, so the estimates are the ",
    "zero-inflated Poisson estimates."))
  zip <- run_edge("poisson", dep = "y_zip", seType = "oim")
  expect_identical(res$coefs$asDF, zip$coefs$asDF)
  # The two starts reached different maxima (Z1, Choices 6): the note's
  # Notice, here added to the bundled fit's notes (the fit is made before
  # countreg_fit() is replaced)
  out <- zi_grid_fit(d, "nb2", "oim")
  out$notes[[length(out$notes) + 1]] <- rm_note("starts_differ", ll = out$fit$ll, ll_starts = c(-1, -2), start = "A")
  local_mocked_bindings(countreg_fit = function(...) out, .package = "raidermetrics")
  expect_identical(notice_contents(run_zi("nb2", "oim")),
                   "Two starting values reached different maxima; the higher one is reported.")
})

test_that("the rejections with inflation, word for word", {
  for (model in c("poisson", "nb2")) {
    msg <- function(...) reject_message(model, de, exposure = "months_observed", zeroInflated = TRUE, ...)
    expect_identical(msg(dep = "y_nozero", covs = "x1", inflCovs = "x2"),
      "'y_nozero' is never 0 in the rows used, so there are no zeros to model. Uncheck Zero-inflated model.")
    expect_identical(msg(dep = "y", covs = "x1", inflFactors = "f4p"), paste(
      "Inflation equation: every one of the 103 rows with f4p = 4 has 'y' above 0, so its probability of an excess zero",
      "would be 0 and its coefficient minus infinity. Remove f4p from the inflation factors."))
    expect_identical(msg(dep = "y", covs = "x1", inflCovs = c("x2", "dpos")), paste(
      "Inflation equation: dpos separates the zeros of 'y' from the other counts: every row with 'y' = 0 has dpos at or",
      "below 0, and every row with 'y' above 0 has it at or above 0. Its inflation coefficient would be infinite. Remove",
      "dpos from the inflation covariates."))
    r <- expect_reject(countreg_fit(de, "y", "x1", exposure = "months_observed", model = model, zeroInflated = TRUE,
                                    inflCovs = c("x2", "dzero")), "inflate_separation_split")
    expect_identical(msg(dep = "y", covs = "x1", inflCovs = c("x2", "dzero")), paste0(
      "Inflation equation: dzero separates the zeros of 'y' from the other counts: every row with 'y' = 0 has dzero at ",
      "or above ", format(r$data$value, digits = 7), ", and every row with 'y' above 0 has it at or below ",
      format(r$data$value, digits = 7), ". Its inflation coefficient would be infinite. Remove dzero from the inflation ",
      "covariates."))
    # The count equation's separation, prefixed (Z1, Choices 7)
    r <- expect_reject(countreg_fit(de, "y", c("x1", "x2", "dzero"), "f1", exposure = "months_observed", model = model,
                                    zeroInflated = TRUE, inflCovs = "x2"), "separation_split")
    expect_identical(msg(dep = "y", covs = c("x1", "x2", "dzero"), factors = "f1", inflCovs = "x2"), paste0(
      "Count equation: dzero predicts zeros of 'y' perfectly: every row with 'y' above 0 has dzero = ",
      format(r$data$value, digits = 7), ", and all ", r$data$n, " rows with dzero above ", format(r$data$value, digits = 7),
      " have 'y' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove dzero from the model."))
  }
  # No maximum (Z1, step 6): the terms named by the naming rule
  expect_identical(reject_message("nb2", de, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                                  exposure = "months_observed", zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"),
    paste("Inflation equation: the likelihood keeps rising as the coefficients of Intercept and f1: Middle income go to",
          "plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows. This happens",
          "when the inflation predictors separate the zeros of 'late_payments' from the other counts, or when some rows",
          "show no excess zeros beyond the count model's. Remove f1 from the inflation equation, or fit the model without",
          "zero inflation."))
  expect_identical(reject_message("nb2", de, dep = "y", covs = c("x1", "x2", "dpos"), factors = "f1",
                                  exposure = "months_observed", zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"),
    paste("Inflation equation: the likelihood keeps rising as the coefficient of f1: High income goes to plus or minus",
          "infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows. This happens when the",
          "inflation predictors separate the zeros of 'y' from the other counts, or when some rows show no excess zeros",
          "beyond the count model's. Remove one or more inflation predictors, or fit the model without zero inflation."))
  # Not a whole number: rejected for ZIP, with its own message (Z1, Choices 1)
  half <- de$y_half[de$y_half != floor(de$y_half)]
  expect_identical(reject_message("poisson", de, dep = "y_half", covs = "x1", exposure = "months_observed",
                                  zeroInflated = TRUE), paste0(
    "The zero-inflated model needs a count, but ", length(half), " values of 'y_half' are not whole numbers (for example ",
    format(half[1], digits = 7), "). Uncheck Zero-inflated model to fit Poisson regression, which allows them."))
  # Messages the data above do not reach
  rej <- function(model, ...) {
    args <- list(...)
    local_mocked_bindings(countreg_fit = function(...) do.call(rm_reject, args), .package = "raidermetrics")
    reject_message(model, d, dep = "late_payments_zi", covs = "x1", zeroInflated = TRUE)
  }
  expect_identical(rej("poisson", "dep_not_integer", variable = "late_payments_zi", n = 1L, example = 1.5), paste(
    "The zero-inflated model needs a count, but 1 value of 'late_payments_zi' is not a whole number (1.5). Uncheck",
    "Zero-inflated model to fit Poisson regression, which allows it."))
  expect_identical(rej("nb2", "inflate_level_all_positive", factor = "g", level = "b", n = 1L, variable = "late_payments_zi"),
    paste("Inflation equation: the only row with g = b has 'late_payments_zi' above 0, so its probability of an excess",
          "zero would be 0 and its coefficient minus infinity. Remove g from the inflation factors."))
  expect_identical(rej("nb2", "inflation_not_identified", keys = character(0), labels = character(0),
                       variable = "late_payments_zi"), paste(
    "Inflation equation: the likelihood keeps rising as some inflation coefficients go to plus or minus infinity, so the",
    "probability of an excess zero would be exactly 0 or 1 for some rows. This happens when the inflation predictors",
    "separate the zeros of 'late_payments_zi' from the other counts, or when some rows show no excess zeros beyond the",
    "count model's. Remove one or more inflation predictors, or fit the model without zero inflation."))
  # With the inflation intercept among the terms named, the remedy names the
  # inflation equation's other variables (a factor once, by its name), and
  # with the intercept alone it is the model without inflation (the owner,
  # after Z4)
  why <- paste("This happens when the inflation predictors separate the zeros of 'late_payments_zi' from the other",
               "counts, or when some rows show no excess zeros beyond the count model's.")
  expect_identical(rej("nb2", "inflation_not_identified", keys = c("eq:inflate|intercept", "eq:inflate|cov:x2", "lnalpha"),
                       labels = c("Intercept", "x2", "ln alpha"), variable = "late_payments_zi"), paste0(
    "Inflation equation: the likelihood keeps rising as the coefficients of Intercept, x2 and ln ", alpha, " go to plus ",
    "or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows. ", why, " Remove x2 ",
    "from the inflation equation, or fit the model without zero inflation."))
  expect_identical(rej("nb2", "inflation_not_identified",
                       keys = c("eq:inflate|intercept", "eq:inflate|fac:2:f1:Middle income", "eq:inflate|cov:x2"),
                       labels = c("Intercept", "f1: Middle income", "x2"), variable = "late_payments_zi"), paste(
    "Inflation equation: the likelihood keeps rising as the coefficients of Intercept, f1: Middle income and x2 go to",
    "plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows.", why,
    "Remove f1 and x2 from the inflation equation, or fit the model without zero inflation."))
  expect_identical(rej("poisson", "inflation_not_identified", keys = "eq:inflate|intercept", labels = "Intercept",
                       variable = "late_payments_zi"), paste(
    "Inflation equation: the likelihood keeps rising as the coefficient of Intercept goes to plus or minus infinity, so",
    "the probability of an excess zero would be exactly 0 or 1 for some rows.", why, "Fit the model without zero inflation."))
  expect_identical(rej("nb2", "separation_combination", keys = c("cov:x1", "cov:x2"), labels = c("x1", "x2"),
                       n = NA_integer_, equation = "count"), paste(
    "Count equation: A combination of x1, x2 predicts some zeros of 'late_payments_zi' perfectly, so the coefficients",
    "would be infinite. Remove one or more of these predictors."))
})

# ---- Test Z10: the full boundary ---------------------------------------------

test_that("at the full boundary, zeroInflated = TRUE gives the analysis without inflation, the inflation rows blank", {
  for (model in c("poisson", "nb2")) {
    for (ic in list("x2", NULL)) {
      label <- paste(model, if (is.null(ic)) "intercept-only" else "x2, f1")
      on <- run_edge(model, dep = "y_few", ic = ic, ifac = if (!is.null(ic)) "f1", mem = TRUE, predMargins = TRUE,
                     freqTable = TRUE)
      off <- cnt_fun(model)(de, dep = "y_few", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                            mem = TRUE, predMargins = TRUE, freqTable = TRUE)
      tabs <- c("modelFit", "outcomeSummary", "irr", "ame", "mem", "predMargins", "freqTable",
                if (model == "poisson") "gof" else c("dispersion", "odTest"))
      for (tab in tabs) {
        expect_identical(on[[tab]]$asDF, off[[tab]]$asDF, info = paste(label, tab))
        expect_identical(table_notes(on[[tab]]), table_notes(off[[tab]]), info = paste(label, tab, "notes"))
        expect_identical(on[[tab]]$visible, off[[tab]]$visible, info = paste(label, tab, "visible"))
      }
      count <- !startsWith(keys(on$coefs), "eq:inflate|")
      expect_identical(on$coefs$asDF[count, names(off$coefs$asDF)], off$coefs$asDF, info = label)
      expect_true(all(is.na(unlist(on$coefs$asDF[!count, c("est", "se", "z", "p", "lower", "upper")]))), info = label)
      expect_identical(table_notes(on$coefs), c(table_notes(off$coefs),
        "The inflation equation's coefficients are not shown: the estimated probability of an excess zero is 0 for every row, so the model without zero inflation is reported."),
        info = label)
      expect_identical(notice_contents(on), paste(
        "The estimated probability of an excess zero is 0: the data show no zero inflation beyond the count model's, so",
        "the model without zero inflation is reported."), info = label)
      # the Zero Inflation table: the reported fit's values, pi 0, LR 0
      z <- on$zeroInflation$asDF
      expect_identical(z$ll[2:3], rep(off$modelFit$asDF$ll, 2), info = label)
      expect_identical(z$zerosPct[2], z$zerosPct[3], info = label)
      expect_identical(z$piBar[2], 0, info = label)
      if (model == "nb2") {
        expect_identical(z$lr[2], 0, info = label)
        if (is.null(ic)) expect_identical(z$p[2], 1, info = label) else expect_true(is.na(z$p[2]), info = label)
      }
    }
  }
  # A predictor only in the inflation equation has no effect to report there:
  # a covariate (x2), then a factor (f1), each a boundary case for ZINB
  note <- "Not estimated: this predictor is only in the inflation equation, and the model without zero inflation is reported."
  on <- run_edge("nb2", dep = "y_few", covs = "x1", factors = "f1", ic = "x2", ifac = "f1")
  off <- raidermetrics::nbreg(de, dep = "y_few", covs = "x1", factors = "f1", exposure = "months_observed")
  expect_identical(on$modelFit$asDF, off$modelFit$asDF)
  expect_identical(on$ame$asDF[keys(on$ame) != "cov:x2", ], off$ame$asDF)
  expect_identical(on$ame$getCell(rowKey = "cov:x2", "est")$footnotes, note)
  expect_true(all(is.na(unlist(on$ame$asDF[keys(on$ame) == "cov:x2", c("est", "se", "z", "p", "lower", "upper")]))))
  on <- run_edge("nb2", dep = "y_few", covs = c("x1", "x2"), factors = NULL, ic = "x2", ifac = "f1", predMargins = TRUE)
  off <- raidermetrics::nbreg(de, dep = "y_few", covs = c("x1", "x2"), exposure = "months_observed")
  expect_identical(on$modelFit$asDF, off$modelFit$asDF)
  for (lev in c("Middle income", "High income"))
    expect_identical(on$ame$getCell(rowKey = term_key_fac("f1", lev), "est")$footnotes, note)
  expect_true(on$predMargins$visible)
  for (lev in c("Low income", "Middle income", "High income"))
    expect_identical(on$predMargins$getCell(rowKey = term_key_fac("f1", lev), "est")$footnotes, note)
  expect_true(all(is.na(on$predMargins$asDF$est)))
})

# ---- Syntax mode -------------------------------------------------------------

test_that("syntax mode with inflation: inflLink always written, the call reproduces every table", {
  data <- d
  names(data)[match(c("late_payments_zi", "x2", "f1", "months_observed"), names(data))] <-
    c("late payments (n)", "r\u00e9gion score", "group's", "months observed")
  for (model in c("poisson", "nb2")) {
    analysis <- new_analysis(model, data, dep = "late payments (n)", covs = c("x1", "r\u00e9gion score"),
                             factors = "group's", exposure = "months observed", seType = "cluster", cluster = "cluster_id",
                             weights = "w", zeroInflated = TRUE, inflCovs = "r\u00e9gion score", inflFactors = "group's",
                             ciWidth = 90, mem = TRUE, predMargins = TRUE, freqTable = TRUE)
    analysis$run()
    source <- analysis$asSource()
    expect_match(source, "zeroInflated = TRUE", fixed = TRUE)
    expect_match(source, "inflCovs = `r\u00e9gion score`", fixed = TRUE)
    expect_match(source, "inflFactors = `group's`", fixed = TRUE)
    expect_match(source, "inflLink = \"logit\"", fixed = TRUE)
    replayed <- eval(parse(text = source)[[1]], envir = list(data = data), enclos = globalenv())
    tabs <- c("modelFit", "outcomeSummary", "coefs", "zeroInflation", "irr", "ame", "mem", "predMargins", "freqTable",
              if (model == "nb2") c("dispersion", "odTest"))
    for (tab in tabs)
      expect_identical(replayed[[tab]]$asDF, analysis$results[[tab]]$asDF, info = paste(model, tab))
  }
  # The probit link and intercept-only inflation
  plain <- new_analysis("nb2", d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                        exposure = "months_observed", zeroInflated = TRUE, inflLink = "probit")
  plain$run()
  expect_identical(plain$asSource(), paste0(
    "raidermetrics::nbreg(\n    data = data,\n    dep = late_payments_zi,\n    covs = vars(x1, x2),\n",
    "    factors = f1,\n    exposure = months_observed,\n    seType = \"oim\",\n    zeroInflated = TRUE,\n",
    "    inflLink = \"probit\")"))
  # With the checkbox off inflLink is not written, even when it is not the
  # default (it changes nothing)
  off <- new_analysis("poisson", d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                      exposure = "months_observed", inflLink = "probit")
  off$run()
  expect_false(grepl("inflLink", off$asSource(), fixed = TRUE))
})
