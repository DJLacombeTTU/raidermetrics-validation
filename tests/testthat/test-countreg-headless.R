# test-countreg-headless.R
#
# The jamovi layer of the count analyses, R/poissonreg.b.R and R/nbreg.b.R over
# R/countreg_layer.R, called headless as an R user would call
# raidermetrics::poissonreg() and raidermetrics::nbreg() (COUNT_SPEC.md,
# Section 5): test 6, .init() on zero rows against countreg_fit()'s keys;
# test 3, every table under both models and the seven cases of the grid,
# equal to countreg_fit()'s output exactly, with the titles and visibility,
# the defaults (Robust for Poisson, Model-based for NB2), the hidden
# statistics under robust SEs and weights (CD4), the footnotes, Notices and
# rejection messages word for word, and the syntax-mode round trip; and
# test 9, jamovi's data-level weights. The R equivalent block (test 8) is
# tested by test-countreg-r-equivalent.R, from its copy in the README.

d <- read_sim_count()
d$lnmonths <- log(d$months_observed)
cnt_cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "noexp_oim", "offset_oim")
chi_sq <- "\u03c7\u00b2"
alpha <- "\u03b1"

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
cnt_se <- function(case) if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
run_cnt <- function(model, case, data = d, ...) {
  se <- cnt_se(case)
  cnt_fun(model)(data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                 exposure = if (case %in% c("noexp_oim", "offset_oim")) NULL else "months_observed",
                 offset = if (case == "offset_oim") "lnmonths" else NULL,
                 seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w", ...)
}
reject_message <- function(model, ...) tryCatch({ cnt_fun(model)(...); NA_character_ }, error = conditionMessage)
new_analysis <- function(model, data, ...) {
  if (model == "poisson") poissonregClass$new(options = poissonregOptions$new(...), data = data)
  else nbregClass$new(options = nbregOptions$new(...), data = data)
}

# ---- Test 6: .init() on zero rows ---------------------------------------------

test_that(".init() on zero rows builds the rows and keys countreg_fit() produces, both analyses", {
  for (model in c("poisson", "nb2")) {
    for (w in list(NULL, "w")) {
      for (expo in list(NULL, "months_observed")) {
        label <- paste(model, if (is.null(w)) "unweighted" else "weighted", if (is.null(expo)) "no exposure" else "exposure")
        analysis <- new_analysis(model, d[0, , drop = FALSE], dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                                 exposure = expo, weights = w, seType = if (is.null(w)) "oim" else "robust")
        analysis$init()
        expect_identical(nrow(analysis$data), 0L)
        fit <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = expo, model = model,
                            seType = if (is.null(w)) "oim" else "robust", weights = w)
        res <- analysis$results
        expect_identical(keys(res$coefs), fit$coefs$key, info = label)
        expect_identical(res$coefs$asDF$term, fit$coefs$label, info = label)
        expect_identical(keys(res$irr), fit$irr$key, info = label)
        expect_identical(keys(res$ame), fit$ame$key, info = label)
        expect_identical(keys(res$mem), fit$mem$key, info = label)
        expect_identical(keys(res$predMargins), fit$pred_margins$key, info = label)
        expect_identical(res$predMargins$asDF$level, fit$pred_margins$level, info = label)
        expect_identical(keys(res$outcomeSummary), c("rows", if (!is.null(w)) "weighted"), info = label)
        expect_identical(res$outcomeSummary$getColumn("sample")$visible, !is.null(w), info = label)
        expect_identical(res$outcomeSummary$getColumn("rate")$visible, !is.null(expo), info = label)
        expect_identical(res$freqTable$rowCount, 0, info = label)
        expect_identical(res$freqTable$getColumn("pct")$visible, is.null(w), info = label)
        expect_identical(res$freqTable$getColumn("wpct")$visible, !is.null(w), info = label)
        expect_identical(res$modelFit$getColumn("aic")$visible, is.null(w), info = label)
        expect_identical(res$coefs$getColumn("eq")$visible, FALSE, info = label)
        if (model == "nb2") {
          expect_identical(res$dispersion$asDF$param, c(paste("ln", alpha), alpha), info = label)
          expect_identical(res$odTest$asDF$test, paste0("Likelihood ratio, ", alpha, " = 0"), info = label)
          expect_false("gof" %in% res$itemNames, info = label)
        } else {
          expect_identical(keys(res$gof), c("deviance", "pearson"), info = label)
          expect_identical(res$gof$asDF$statistic, c("Deviance", paste("Pearson", chi_sq)), info = label)
          expect_false(any(c("dispersion", "odTest") %in% res$itemNames), info = label)
        }
      }
    }
  }
})

test_that(".init() on zero rows matches countreg_fit() with special characters and an ordered factor", {
  d2 <- d
  names(d2)[match(c("late_payments", "x1", "f1", "months_observed"), names(d2))] <-
    c("late (n)", "r\u00e9gion score", "income group", "months observed")
  d2[["income group"]] <- factor(d2[["income group"]], levels = fr_f1_levels, ordered = TRUE)
  for (model in c("poisson", "nb2")) {
    analysis <- new_analysis(model, d2[0, , drop = FALSE], dep = "late (n)", covs = c("r\u00e9gion score", "x2"),
                             factors = "income group", exposure = "months observed")
    analysis$init()
    fit <- countreg_fit(d2, "late (n)", c("r\u00e9gion score", "x2"), "income group", exposure = "months observed", model = model)
    expect_identical(keys(analysis$results$coefs), fit$coefs$key)
    expect_identical(analysis$results$coefs$asDF$term, fit$coefs$label)
    expect_identical(keys(analysis$results$predMargins), fit$pred_margins$key)
    expect_identical(analysis$results$outcomeSummary$getColumn("rate")$title, "Count per unit of months observed")
  }
})

# ---- Test 3: every table, both models, the seven cases -----------------------

for (model in c("poisson", "nb2")) {
  for (case in cnt_cases) {
    test_that(paste("headless", model, case, ": every table equals countreg_fit() exactly"), {
      se <- cnt_se(case)
      weighted <- startsWith(case, "pw_")
      res <- run_cnt(model, case, mem = TRUE, predMargins = TRUE, freqTable = TRUE)
      fit <- cnt_main_fit(d, model, case)
      f <- fit$fit

      mf <- res$modelFit
      expect_identical(mf$asDF$n, f$n)
      expect_identical(mf$asDF$ll, f$ll)
      expect_identical(mf$asDF$r2, f$r2_mcfadden)
      expect_identical(mf$asDF$chi2, f$chi2)
      expect_identical(mf$asDF$df, f$chi2_df)
      expect_identical(mf$asDF$p, f$chi2_p)
      # CD4: AIC and BIC hidden under weights only; the labels (CONVENTIONS 5)
      expect_identical(mf$getColumn("aic")$visible, !weighted)
      expect_identical(mf$getColumn("bic")$visible, !weighted)
      if (!weighted) {
        expect_identical(mf$asDF$aic, f$aic)
        expect_identical(mf$asDF$bic, f$bic)
      }
      expect_identical(mf$getColumn("ll")$title, if (weighted) "Log pseudolikelihood" else "Log likelihood")
      expect_identical(mf$getColumn("chi2")$title, if (se == "oim") paste("LR", chi_sq) else paste("Wald", chi_sq))
      expect_identical(f$chi2_type, if (se == "oim") "LR" else "Wald")
      expect_identical(mf$getColumn("nclust")$visible, se == "cluster")
      if (se == "cluster") expect_identical(mf$asDF$nclust, f$n_clusters)

      os <- res$outcomeSummary$asDF
      o <- fit$outcome_summary
      expect_identical(os$n[1], o$n)
      expect_identical(os$zeros[1], o$zeros)
      expect_identical(os$zerosPct[1], o$zeros_percent)
      expect_identical(os$mean[1], o$mean)
      expect_identical(os$variance[1], o$variance)
      expect_identical(os$varMean[1], o$var_mean)
      expect_identical(os$max[1], o$max)
      expect_identical(res$outcomeSummary$getColumn("rate")$visible, !is.na(f$exposure))
      if (!is.na(f$exposure)) expect_identical(os$rate[1], o$rate)
      expect_identical(nrow(os), if (weighted) 2L else 1L)
      if (weighted) {
        expect_identical(os$zerosPct[2], 100 * o$w_zeros_share)
        expect_identical(os$mean[2], o$w_mean)
        expect_identical(os$variance[2], o$w_variance)
        expect_identical(os$varMean[2], o$w_var_mean)
        expect_identical(os$rate[2], o$w_rate)
        expect_true(is.na(os$n[2]) && is.na(os$zeros[2]) && is.na(os$max[2]))
      }

      expect_identical(cols6(res$coefs$asDF), fit_cols6(fit$coefs))
      expect_identical(cols6(res$irr$asDF), fit_cols6(fit$irr))
      expect_identical(cols6(res$ame$asDF), fit_cols6(fit$ame))
      expect_identical(cols6(res$mem$asDF), fit_cols6(fit$mem))
      pm <- res$predMargins$asDF[c("est", "se", "lower", "upper")]
      rownames(pm) <- NULL
      expect_identical(pm, fit_cols6(fit$pred_margins)[c("est", "se", "lower", "upper")])
      expect_identical(names(res$predMargins$asDF), c("factor", "level", "est", "se", "lower", "upper"))

      if (model == "nb2") {
        dp <- res$dispersion$asDF
        rownames(dp) <- NULL
        disp <- fit$dispersion[c("estimate", "se", "lower", "upper")]
        names(disp) <- c("est", "se", "lower", "upper")
        rownames(disp) <- NULL
        expect_identical(dp[c("est", "se", "lower", "upper")], disp)
        od <- res$odTest$asDF
        if (se == "oim") {
          expect_identical(od$chi2, f$lr_alpha)
          expect_identical(od$p, f$lr_alpha_p)
        } else {
          expect_true(is.na(od$chi2) && is.na(od$p))
        }
      } else {
        gf <- res$gof$asDF
        if (weighted) {
          expect_true(all(is.na(unlist(gf[c("value", "df", "ratio", "p")]))))
        } else {
          expect_identical(gf$value, c(f$deviance, f$pearson))
          expect_identical(gf$df, rep(f$gof_df, 2))
          expect_identical(gf$ratio, c(f$deviance, f$pearson) / f$gof_df)
          expect_identical(gf$p, c(f$deviance_p, f$pearson_p))
        }
      }

      ft <- res$freqTable$asDF
      tab <- fit$freq$table
      K <- fit$freq$K
      expect_identical(keys(res$freqTable), tab$count)
      expect_identical(ft$count, c(as.character(seq_len(K) - 1L), paste(K, "or more")))
      expect_identical(ft$n, tab$n)
      expect_identical(if (weighted) ft$wpct else ft$pct, 100 * tab$observed)
      expect_identical(ft$pred, 100 * tab$predicted)
    })
  }
}

test_that("the defaults: Robust for Poisson, Model-based for NB2, and the tables shown", {
  for (model in c("poisson", "nb2")) {
    plain <- cnt_fun(model)(d, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
    explicit <- run_cnt(model, if (model == "poisson") "robust" else "oim")
    expect_identical(plain$coefs$asDF, explicit$coefs$asDF)
    expect_identical(plain$modelFit$asDF, explicit$modelFit$asDF)
    expect_true(plain$irr$visible)
    expect_true(plain$outcomeSummary$visible)
    expect_true(plain$ame$visible)
    expect_false(plain$mem$visible)
    expect_false(plain$predMargins$visible)
    expect_false(plain$freqTable$visible)
    if (model == "poisson") {
      expect_true(plain$gof$visible)
      expect_identical(plain$options$seType, "robust")
    } else {
      expect_true(plain$dispersion$visible)
      expect_true(plain$odTest$visible)
      expect_identical(plain$options$seType, "oim")
    }
  }
  # The radio buttons are listed with the default first
  expect_identical(poissonregOptions$new()$option("seType")$default, "robust")
  expect_identical(nbregOptions$new()$option("seType")$default, "oim")
  # The Standard Errors radio buttons (the zero-inflated model's link has its
  # own), each the line after its optionName
  radios <- function(name) {
    u <- sub("\r$", "", readLines(testthat::test_path("..", "..", "jamovi", paste0(name, ".u.yaml")), warn = FALSE))
    sub("^ *optionPart: ", "", u[grep("^ *optionName: seType$", u) + 1])
  }
  expect_identical(radios("poissonreg"), c("robust", "cluster", "oim"))
  expect_identical(radios("nbreg"), c("oim", "robust", "cluster"))
})

# ---- Footnotes, word for word -----------------------------------------------

robust_note <- paste(
  "Robust standard errors, with the small-sample adjustment n/(n - 1). They allow any variance of 'late_payments' given",
  "the predictors, but assume that the observations are independent; for grouped observations choose Clustered. z tests",
  "and normal-based confidence intervals.")
oim_nb_note <- paste0(
  "Model-based standard errors, from the observed information of the coefficients and ln ", alpha, " together. They ",
  "assume that the variance of 'late_payments' given the predictors is E + ", alpha, "E\u00b2, with E the predicted mean. ",
  "z tests and normal-based confidence intervals.")
oim_pois_note <- paste(
  "Model-based standard errors, from the observed information. They assume that the variance of 'late_payments' given",
  "the predictors equals its predicted mean. Counts often vary more than that, and then these standard errors are too",
  "small. Robust standard errors, the default, do not need the assumption. z tests and normal-based confidence intervals.")
cluster_w_note <- paste(
  "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow any variance and any",
  "correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence",
  "intervals. Estimates are weighted by w (probability weights).")

test_that("Poisson, the default with an exposure: every footnote word for word", {
  res <- run_cnt("poisson", "robust", mem = TRUE, predMargins = TRUE, freqTable = TRUE)
  expect_identical(table_notes(res$modelFit), c(
    paste("Wald test of the slopes using the selected standard errors,", chi_sq, "on the number of slopes."),
    "McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the model with the intercept only.",
    "AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients."))
  expect_identical(table_notes(res$outcomeSummary), c(
    paste("The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are",
          "unconditional; the Goodness of Fit table checks the variance given the predictors."),
    "Count per unit of months_observed: the sum of the counts over the sum of months_observed."))
  expect_identical(table_notes(res$coefs), c(
    "The model is for the expected count of 'late_payments': E(late_payments | predictors) = months_observed \u00d7 exp(xb).",
    robust_note, "Reference level of f1: Low income."))
  expect_identical(table_notes(res$gof), paste(
    "Tests of the Poisson assumption that the variance of 'late_payments' given the predictors equals its mean, on N - k",
    "degrees of freedom. Value/df well above 1 is consistent with overdispersion, and also with a misspecified mean or",
    "excess zeros; robust standard errors, the default, do not",
    "depend on that assumption."))
  expect_identical(table_notes(res$irr), c(robust_note,
    paste("Incidence-rate ratios, exp(coefficient): the factor by which a one-unit increase multiplies the expected count",
          "of 'late_payments', per unit of months_observed."),
    paste("The intercept row is the expected count per unit of months_observed when every covariate is 0 and every factor",
          "is at its reference level.")))
  expect_identical(table_notes(res$ame), c(robust_note, paste(
    "Effects on the expected count of 'late_payments', at each row's months_observed. For a covariate, the average",
    "derivative; for a factor level, the average change from the reference level. Delta-method standard errors.")))
  expect_identical(table_notes(res$mem), c(robust_note,
    paste("Effects on the expected count of 'late_payments'. For a covariate, the derivative at the means; for a factor",
          "level, the change from the reference level at the means. Delta-method standard errors."),
    paste("Evaluated at the means of the covariates and at the proportions of each factor level in the sample;",
          "months_observed is kept at each row's value and averaged.")))
  expect_identical(table_notes(res$predMargins), c(robust_note,
    "The average predicted count of 'late_payments' with every row set to the given level."))
  expect_identical(table_notes(res$freqTable), c(
    paste("Rows 0 to K - 1 and a last row for K or more, where K is the smallest count with at most 5% of rows at or",
          "above it (at most the largest count, and at most 20)."),
    "Predicted %: the average over the rows of the model's probability of each count."))
  expect_length(notice_contents(res), 0)
})

test_that("NB2, the default with an exposure: every footnote word for word", {
  res <- run_cnt("nb2", "oim")
  expect_identical(table_notes(res$modelFit), c(
    paste("Likelihood-ratio test of the slopes against the model with the intercept only and the same exposure,", chi_sq,
          "on the number of slopes."),
    paste0("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the negative binomial model with ",
           "the intercept only, its ", alpha, " estimated again."),
    paste0("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients and ", alpha, ".")))
  expect_identical(table_notes(res$outcomeSummary)[1], paste0(
    "The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are ",
    "unconditional; the test of ", alpha, " = 0 checks the variance given the predictors."))
  expect_identical(table_notes(res$coefs)[2], oim_nb_note)
  expect_identical(table_notes(res$dispersion), c(
    paste0("Var(late_payments | predictors) = E + ", alpha, "E\u00b2, with E the predicted mean; ", alpha,
           " = 0 is the Poisson model."),
    paste0(alpha, "'s standard error is by the delta method, and its interval is exp() of ln ", alpha, "'s.")))
  expect_identical(table_notes(res$odTest), paste0(
    "Compares this model with the Poisson model. Because ", alpha, " cannot be negative, the p-value is half the ",
    chi_sq, "(1) upper tail."))
  expect_identical(res$odTest$getColumn("chi2")$title, "\u03c7\u0304\u00b2(01)")
  expect_length(notice_contents(res), 0)
})

test_that("the footnotes that follow the options: weights, clusters, no exposure, an offset, model-based Poisson", {
  pw <- run_cnt("nb2", "pw_cluster", freqTable = TRUE)
  expect_identical(table_notes(pw$modelFit), c(
    paste("Wald test of the slopes using the selected standard errors,", chi_sq, "on the number of slopes."),
    paste0("McFadden's pseudo R\u00b2 = 1 - ll/ll0, where ll0 is the log likelihood of the negative binomial model with ",
           "the intercept only, its ", alpha, " estimated again."),
    "Pseudo R\u00b2 is computed from the pseudo-likelihood.",
    "AIC and BIC are not shown with probability weights: they need a true likelihood.",
    paste("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the",
          "hypothesis is true. Treat a p-value close to the cutoff with caution."),
    "Sum of weights: 4,636.452."))
  expect_identical(table_notes(pw$outcomeSummary)[2],
    "The Weighted row weights each row by w (probability weights); N, Zeros and Maximum are not weighted.")
  expect_identical(table_notes(pw$coefs)[2], cluster_w_note)
  expect_identical(table_notes(pw$odTest)[2], paste(
    "Not shown with robust or clustered standard errors or with probability weights: the test assumes the negative",
    "binomial model holds exactly."))
  expect_identical(table_notes(pw$freqTable), c(
    paste("Rows 0 to K - 1 and a last row for K or more, where K is the smallest count with at most 5% of the weighted",
          "rows at or above it (at most the largest count, and at most 20)."),
    "Predicted %: the weighted average over the rows of the model's probability of each count."))
  expect_identical(pw$outcomeSummary$asDF$sample, c("Rows used", "Weighted"))

  ppw <- run_cnt("poisson", "pw_robust")
  expect_identical(table_notes(ppw$gof)[2], "Not shown with probability weights: the statistics need a true likelihood.")

  noexp <- run_cnt("poisson", "noexp_oim")
  expect_identical(table_notes(noexp$modelFit)[1], paste(
    "Likelihood-ratio test of the slopes against the model with the intercept only,", chi_sq, "on the number of slopes."))
  expect_identical(table_notes(noexp$coefs)[1:2], c(
    "The model is for the expected count of 'late_payments': E(late_payments | predictors) = exp(xb).", oim_pois_note))
  expect_identical(table_notes(noexp$irr)[2:3], c(
    "Incidence-rate ratios, exp(coefficient): the factor by which a one-unit increase multiplies the expected count of 'late_payments'.",
    "The intercept row is the expected count when every covariate is 0 and every factor is at its reference level."))
  expect_identical(table_notes(noexp$ame)[2], paste(
    "Effects on the expected count of 'late_payments'. For a covariate, the average derivative; for a factor level, the",
    "average change from the reference level. Delta-method standard errors."))
  expect_identical(table_notes(noexp$outcomeSummary), paste(
    "The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are",
    "unconditional; the Goodness of Fit table checks the variance given the predictors."))

  off <- run_cnt("nb2", "offset_oim", mem = TRUE)
  expect_identical(table_notes(off$modelFit)[1], paste(
    "Likelihood-ratio test of the slopes against the model with the intercept only and the same offset,", chi_sq,
    "on the number of slopes."))
  expect_identical(table_notes(off$coefs)[1],
    "The model is for the expected count of 'late_payments': E(late_payments | predictors) = exp(lnmonths + xb).")
  expect_identical(table_notes(off$irr)[3],
    "The intercept row is the expected count at lnmonths = 0 when every covariate is 0 and every factor is at its reference level.")
  expect_identical(table_notes(off$ame)[2], paste(
    "Effects on the expected count of 'late_payments', at each row's lnmonths. For a covariate, the average derivative;",
    "for a factor level, the average change from the reference level. Delta-method standard errors."))
  expect_identical(table_notes(off$mem)[3], paste(
    "Evaluated at the means of the covariates and at the proportions of each factor level in the sample; lnmonths is",
    "kept at each row's value, and exp(lnmonths) is averaged."))
  expect_false(off$outcomeSummary$getColumn("rate")$visible)

  for (model in c("poisson", "nb2")) {
    nof <- cnt_fun(model)(d, dep = "late_payments", covs = c("x1", "x2"), predMargins = TRUE)
    nof_off <- cnt_fun(model)(d, dep = "late_payments", covs = c("x1", "x2"))
    # No factors: Predictive Margins would have no rows, and jamovi shows no
    # footnote on a table with no rows (CONVENTIONS 5), so the table is hidden
    # and the explanation is an INFO Notice, only with its checkbox on
    expect_false(nof$predMargins$visible)
    expect_true("There are no factors in the model, so there are no predictive margins." %in% notice_contents(nof))
    expect_false("There are no factors in the model, so there are no predictive margins." %in% notice_contents(nof_off))
  }
})

# ---- Notices and rejections, word for word -----------------------------------

e_ref <- read_cnt_edge()
de <- cnt_edge_data(e_ref)

test_that("the Notices: perfect levels, the reference level, the boundary, non-integer counts, the cluster box", {
  for (model in c("poisson", "nb2")) {
    # A factor level whose 40 rows are all 0 (f_zero), its row footnoted
    res <- cnt_fun(model)(de, dep = "y", covs = c("x1", "x2"), factors = "fz", exposure = "months_observed")
    expect_identical(notice_contents(res), paste(
      "fz = 4: all 40 of its rows have 'y' = 0, so its coefficient would be minus infinity. The level and its 40 rows",
      "were left out."))
    expect_identical(res$coefs$getCell(rowKey = term_key_fac("fz", "4"), "est")$value, "omitted")
    expect_identical(res$coefs$getCell(rowKey = term_key_fac("fz", "4"), "est")$footnotes, paste(
      "Omitted: no row at this level has 'y' above 0, so its coefficient would be minus infinity. The level and its",
      "rows were left out."))
    # The first level all at 0 (f_ref): left out, so the reference moves
    res <- cnt_fun(model)(de, dep = "y", covs = c("x1", "x2"), factors = "f0", exposure = "months_observed")
    expect_identical(notice_contents(res), c(
      paste("f0 = 0: all 40 of its rows have 'y' = 0, so its coefficient would be minus infinity. The level and its",
            "40 rows were left out."),
      "The first level of f0 was left out because all of its rows have 'y' = 0, so 1 is the reference level."))
    # The cluster variable set but not used
    res <- cnt_fun(model)(de, dep = "y", covs = "x1", exposure = "months_observed", seType = "robust", cluster = "cluster_id")
    expect_identical(notice_contents(res), paste(
      "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered.",
      "Choose Clustered to use it."))
  }
  # NB2 at alpha = 0 (CD9): the Notice, the dispersion row and footnote, the
  # test at 0 with p = 1
  res <- raidermetrics::nbreg(de, dep = "y_det", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  expect_identical(notice_contents(res), paste0(
    "The data show no overdispersion: the negative binomial likelihood is largest at ", alpha, " = 0, the Poisson ",
    "model, so the estimates are the Poisson estimates. Poisson Regression gives the same coefficients."))
  expect_identical(table_notes(res$dispersion)[3], paste0(
    "The likelihood is largest at ", alpha, " = 0, the Poisson model, so the estimates are the Poisson estimates."))
  dp <- res$dispersion$asDF
  expect_true(is.na(dp$est[1]) && is.na(dp$se[1]) && is.na(dp$se[2]))
  expect_identical(dp$est[2], 0)
  expect_identical(res$odTest$asDF$chi2, 0)
  expect_identical(res$odTest$asDF$p, 1)
  pois <- raidermetrics::poissonreg(de, dep = "y_det", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                                 seType = "oim")
  expect_identical(res$coefs$asDF, pois$coefs$asDF)
  # A Poisson outcome that is not a count: fitted, with the Notice, and no
  # frequency table
  res <- raidermetrics::poissonreg(de, dep = "y_half", covs = "x1", exposure = "months_observed", freqTable = TRUE)
  n_half <- sum(de$y_half != floor(de$y_half))
  expect_identical(notice_contents(res), c(paste(n_half,
    "values of 'y_half' are not whole numbers, so the model is fitted by Poisson pseudo-maximum likelihood. The",
    "coefficients are valid if the model for the mean is right, but the model-based standard errors, the likelihood-ratio",
    "tests, AIC, BIC and the goodness-of-fit tests assume counts. Use robust standard errors."),
    "The frequency table is not shown: 'y_half' has values that are not whole numbers."))
  expect_identical(res$freqTable$rowCount, 0)
  expect_false(res$freqTable$visible)
  # Without its checkbox, no Notice for the frequency table
  res <- raidermetrics::poissonreg(de, dep = "y_half", covs = "x1", exposure = "months_observed")
  expect_length(notice_contents(res), 1)
  # A Nominal integer outcome is used by its codes
  dn <- d
  dn$late_payments <- factor(dn$late_payments)
  attr(dn$late_payments, "values") <- as.integer(levels(dn$late_payments))
  res <- raidermetrics::poissonreg(dn, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
  expect_identical(notice_contents(res),
    "late_payments is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable.")
  expect_identical(res$coefs$asDF, run_cnt("poisson", "robust")$coefs$asDF)
})

test_that("the rejections, word for word", {
  for (model in c("poisson", "nb2")) {
    msg <- function(...) reject_message(model, de, ...)
    expect_identical(msg(dep = "y_neg", covs = "x1", exposure = "months_observed"),
      "'y_neg' is a count and cannot be negative, but 1 of its values is below 0 (-1).")
    expect_identical(msg(dep = "y_zero", covs = "x1", exposure = "months_observed"),
      "'y_zero' is 0 in every row used, so the model cannot be estimated.")
    expect_identical(msg(dep = "y", covs = "x1", exposure = "expo0"),
      "The exposure 'expo0' must be greater than 0, but 1 row has a value at or below 0.")
    expect_identical(msg(dep = "y", covs = "x1", exposure = "months_observed", offset = "lnmonths"),
      "Use an exposure or an offset, not both. An exposure e is the same as an offset of ln(e).")
    expect_identical(msg(dep = "y", covs = "x1", exposure = "months_observed", seType = "oim", weights = "w"),
      "Probability weights require Robust or Clustered standard errors.")
    expect_identical(msg(dep = "y", covs = c("xp", "x1", "x2"), factors = "f1", exposure = "months_observed"), paste(
      "xp predicts zeros of 'y' perfectly: every row with 'y' above 0 has xp = 0, and all 908 rows with xp above 0 have",
      "'y' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove xp from the model."))
    expect_identical(msg(dep = "y", covs = c("xa", "xb", "x2"), factors = "f1", exposure = "months_observed"), paste(
      "A combination of xa, xb is the same for every row with 'y' above 0 and moves 908 rows with 'y' = 0 in one",
      "direction only, so the coefficients would be infinite. Remove one or more of these predictors."))
    # A factor outcome is refused by the option check, before the layer
    dt <- de
    dt$y_txt <- factor(ifelse(dt$y > 0, "some", "none"))
    expect_identical(reject_message(model, dt, dep = "y_txt", covs = "x1"),
      "Argument 'dep' requires a numeric variable ('y_txt' is not valid)")
  }
  half <- de$y_half[de$y_half != floor(de$y_half)]
  expect_identical(reject_message("nb2", de, dep = "y_half", covs = "x1", exposure = "months_observed"), paste0(
    "Negative binomial regression needs a count, but ", length(half), " values of 'y_half' are not whole numbers ",
    "(for example ", format(half[1], digits = 7), "). Poisson Regression can fit an outcome that is not a count."))
  # Shared messages come from layer_common.R
  expect_identical(reject_message("poisson", d, dep = "late_payments", covs = "x1", seType = "cluster"),
    "Clustered standard errors need a cluster variable. Choose one, or choose another type of standard errors.")
})

test_that("rejections the data above do not reach: the other counts, the outcome's type, not_converged, an unknown code", {
  r <- expect_reject(countreg_fit(d, "late_payments", "x1", maxIter = 0), "not_converged")
  expect_identical(r$data$status, "max_iter")
  for (model in c("poisson", "nb2")) {
    rej <- function(...) {
      args <- list(...)
      local_mocked_bindings(countreg_fit = function(...) do.call(rm_reject, args), .package = "raidermetrics")
      reject_message(model, d, dep = "late_payments", covs = "x1")
    }
    expect_identical(rej("dep_not_numeric", variable = "late_payments"),
      "The dependent variable 'late_payments' must be numeric: a count, 0, 1, 2 and so on.")
    expect_identical(rej("dep_negative", variable = "late_payments", n = 3L, min = -2.5),
      "'late_payments' is a count and cannot be negative, but 3 of its values are below 0 (the smallest is -2.5).")
    expect_identical(rej("dep_not_integer", variable = "late_payments", n = 1L, example = 1.5), paste(
      "Negative binomial regression needs a count, but 1 value of 'late_payments' is not a whole number (1.5).",
      "Poisson Regression can fit an outcome that is not a count."))
    expect_identical(rej("exposure_not_positive", variable = "months_observed", n = 4L),
      "The exposure 'months_observed' must be greater than 0, but 4 rows have values at or below 0.")
    expect_identical(rej("separation_split", variable = "x9", value = 2, n = 12L, direction = "zeros_below"), paste(
      "x9 predicts zeros of 'late_payments' perfectly: every row with 'late_payments' above 0 has x9 = 2, and all 12",
      "rows with x9 below 2 have 'late_payments' = 0. Its coefficient would be infinite, so the model cannot be",
      "estimated. Remove x9 from the model."))
    expect_identical(rej("separation_combination", keys = character(0), labels = character(0), n = NA_integer_), paste(
      "A combination of the predictors predicts some zeros of 'late_payments' perfectly, so the coefficients would be",
      "infinite. Remove one or more of the predictors."))
    expect_identical(rej("not_converged", iterations = 300L, status = "singular"), paste(
      "The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly",
      "predict zeros of the outcome perfectly, or are nearly collinear."))
    expect_identical(rej("not_converged", iterations = 300L, status = "max_iter"), paste(
      "The estimates did not converge after 300 iterations. Check for predictors that nearly predict zeros of the",
      "outcome perfectly, or that have very large values; rescaling them can help."))
    expect_identical(rej("bad_argument", argument = "model"), "The model could not be estimated.")
  }
})

# ---- Syntax mode -------------------------------------------------------------

test_that("syntax mode: the call reproduces every table, with seType always written", {
  data <- d
  names(data)[match(c("late_payments", "x1", "f1", "months_observed"), names(data))] <-
    c("late payments (n)", "r\u00e9gion score", "group's", "months observed")
  for (model in c("poisson", "nb2")) {
    for (args in list(list(seType = "robust", cluster = NULL, weights = NULL),
                      list(seType = "cluster", cluster = "cluster_id", weights = "w"))) {
      analysis <- new_analysis(model, data, dep = "late payments (n)", covs = c("r\u00e9gion score", "x2"),
                               factors = "group's", exposure = "months observed", seType = args$seType,
                               cluster = args$cluster, weights = args$weights, ciWidth = 90, mem = TRUE,
                               predMargins = TRUE, freqTable = TRUE)
      analysis$run()
      source <- analysis$asSource()
      expect_match(source, if (model == "poisson") "raidermetrics::poissonreg(" else "raidermetrics::nbreg(", fixed = TRUE)
      expect_match(source, "dep = `late payments (n)`", fixed = TRUE)
      expect_match(source, "covs = vars(\"r\u00e9gion score\", x2)", fixed = TRUE)
      expect_match(source, "factors = `group's`", fixed = TRUE)
      expect_match(source, "exposure = `months observed`", fixed = TRUE)
      expect_match(source, paste0("seType = \"", args$seType, "\""), fixed = TRUE)
      expect_match(source, "ciWidth = 90", fixed = TRUE)
      replayed <- eval(parse(text = source)[[1]], envir = list(data = data), enclos = globalenv())
      tabs <- c("modelFit", "outcomeSummary", "coefs", "irr", "ame", "mem", "predMargins", "freqTable",
                if (model == "poisson") "gof" else c("dispersion", "odTest"))
      for (tab in tabs)
        expect_identical(replayed[[tab]]$asDF, analysis$results[[tab]]$asDF, info = paste(model, tab))
    }
  }
  # The default call names seType although it is the default
  for (model in c("poisson", "nb2")) {
    plain <- new_analysis(model, d, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
    plain$run()
    expect_identical(plain$asSource(), paste0(
      "raidermetrics::", if (model == "poisson") "poissonreg" else "nbreg",
      "(\n    data = data,\n    dep = late_payments,\n    covs = vars(x1, x2),\n",
      "    factors = f1,\n    exposure = months_observed,\n    seType = \"",
      if (model == "poisson") "robust" else "oim", "\")"))
  }
})

# ---- Test 9: jamovi's data-level weights -------------------------------------

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  for (model in c("poisson", "nb2")) {
    dl <- d
    attr(dl, "jmv-weights") <- dl$w
    res <- cnt_fun(model)(dl, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
    plain <- cnt_fun(model)(d, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")
    expect_identical(notice_contents(res), "To use probability weights, put the weight variable in the Probability Weights box.")
    expect_identical(res$coefs$asDF, plain$coefs$asDF)
    expect_identical(res$modelFit$asDF, plain$modelFit$asDF)
    expect_length(notice_contents(plain), 0)
  }
})

test_that("no predictors: the marginal-effects tables are hidden, with one Notice", {
  for (model in c("poisson", "nb2")) {
    # No predictors: the two marginal-effects tables would have no rows, and jamovi
    # shows no footnote on a table with no rows (CONVENTIONS 5), so both are
    # hidden, with one INFO Notice when either checkbox is on
    text <- "With no predictors there are no marginal effects."
    for (on in list(c(TRUE, TRUE), c(TRUE, FALSE), c(FALSE, TRUE))) {
      res <- cnt_fun(model)(d, dep = "late_payments", ame = on[1], mem = on[2])
      expect_false(res$ame$visible)
      expect_false(res$mem$visible)
      expect_identical(sum(notice_contents(res) == text), 1L)
    }
    off <- cnt_fun(model)(d, dep = "late_payments", ame = FALSE, mem = FALSE)
    expect_false(off$ame$visible)
    expect_false(text %in% notice_contents(off))
    # With a predictor both tables are shown, with no Notice
    one <- cnt_fun(model)(d, dep = "late_payments", covs = "x1", ame = TRUE, mem = TRUE)
    expect_true(one$ame$visible)
    expect_true(one$mem$visible)
    expect_false(text %in% notice_contents(one))
  }
})
