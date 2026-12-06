# test-fracreg-headless.R
#
# The jamovi layer of the fractional regression analysis, R/fracreg.b.R,
# called headless as an R user would call raidermetrics::fracreg() (F4 Stage
# B; the plan of the Stage A report, items 1 to 9 and 11, with the approved
# decisions D1 to D13): .init() on zero rows against fracreg_fit()'s keys;
# every table under both links and the five SE and weight cases, equal to
# fracreg_fit()'s output exactly, with the titles and visibility; the default
# SE type (robust); the outcome summary with and without weights; the
# footnotes (the D6 wording), Notices and rejection messages word for word;
# a 0/1 outcome against the binary analysis; a Nominal or Ordinal integer
# outcome used by its codes (D4); the syntax-mode round trip (D8); and
# jamovi's data-level weights. The R equivalent block (plan item 10) is
# tested by test-fracreg-r-equivalent.R, from its copy in the README.

d <- read_sim_fr()
e <- fr_edge_data()
chi_sq <- "\u03c7\u00b2"
r_sq <- "R\u00b2"
fr_cases <- c("robust", "cluster", "oim", "pw_robust", "pw_cluster")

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
run_fr <- function(data, link, case, ...) {
  se <- sub("pw_", "", case)
  raidermetrics::fracreg(data, dep = "stock_share", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                         cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w", ...)
}
reject_message <- function(...) tryCatch({ raidermetrics::fracreg(...); NA_character_ }, error = conditionMessage)

test_that(".init() on zero rows builds the rows and keys fracreg_fit() produces", {
  for (w in list(NULL, "w")) {
    for (link in c("logit", "probit")) {
      options <- fracregOptions$new(dep = "stock_share", covs = c("x1", "x2"), factors = "f1", link = link, weights = w)
      analysis <- fracregClass$new(options = options, data = d[0, , drop = FALSE])
      analysis$init()
      expect_identical(nrow(analysis$data), 0L)
      fit <- fracreg_fit(d, "stock_share", c("x1", "x2"), "f1", link = link, weights = w)
      res <- analysis$results
      expect_identical(keys(res$coefs), fit$coefs$key)
      expect_identical(res$coefs$asDF$term, fit$coefs$label)
      expect_identical(keys(res$oddsRatios), fit$coefs$key)
      expect_identical(keys(res$ame), fit$ame$key)
      expect_identical(keys(res$mem), fit$mem$key)
      expect_identical(keys(res$predMargins), fit$pred_margins$key)
      expect_identical(res$predMargins$asDF$level, fit$pred_margins$level)
      expect_identical(res$outcomeSummary$asDF$value, c("0", "Between 0 and 1", "1"))
      expect_identical(res$outcomeSummary$getColumn("wpct")$visible, !is.null(w))
    }
  }
})

test_that(".init() on zero rows matches fracreg_fit() with special characters and an ordered factor", {
  d2 <- d
  names(d2)[match(c("stock_share", "x1", "f1"), names(d2))] <- c("share (%)", "r\u00e9gion score", "income group")
  d2[["income group"]] <- factor(d2[["income group"]], levels = fr_f1_levels, ordered = TRUE)
  options <- fracregOptions$new(dep = "share (%)", covs = c("r\u00e9gion score", "x2"), factors = "income group")
  analysis <- fracregClass$new(options = options, data = d2[0, , drop = FALSE])
  analysis$init()
  fit <- fracreg_fit(d2, "share (%)", c("r\u00e9gion score", "x2"), "income group")
  expect_identical(keys(analysis$results$coefs), fit$coefs$key)
  expect_identical(analysis$results$coefs$asDF$term, fit$coefs$label)
  expect_identical(keys(analysis$results$predMargins), fit$pred_margins$key)
})

for (link in c("logit", "probit")) {
  for (case in fr_cases) {
    test_that(paste("headless", link, case, ": every table equals fracreg_fit() exactly"), {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      res <- run_fr(d, link, case, oddsRatios = TRUE, mem = TRUE, predMargins = TRUE)
      fit <- fr_main_fit(d, case, link)

      mf <- res$modelFit$asDF
      f <- fit$fit
      expect_identical(mf$n, f$n)
      expect_identical(mf$ll, f$ll)
      expect_identical(mf$r2dev, f$r2_dev)
      expect_identical(mf$chi2, f$chi2)
      expect_identical(mf$df, f$chi2_df)
      expect_identical(mf$p, f$chi2_p)
      expect_identical(res$modelFit$getColumn("nclust")$visible, se == "cluster")
      if (se == "cluster") expect_identical(mf$nclust, f$n_clusters)
      # The titles never change (FD1; the spec's exception 2)
      expect_identical(res$modelFit$getColumn("ll")$title, "Log pseudolikelihood")
      expect_identical(res$modelFit$getColumn("chi2")$title, paste("Wald", chi_sq))
      expect_identical(res$modelFit$getColumn("r2dev")$title, paste("Deviance", r_sq))

      os <- res$outcomeSummary$asDF
      expect_identical(os$n, fit$outcome_summary$n)
      expect_identical(os$pct, fit$outcome_summary$percent)
      expect_identical(res$outcomeSummary$getColumn("wpct")$visible, weighted)
      if (weighted) expect_identical(os$wpct, 100 * fit$outcome_summary$weighted_share)

      expect_identical(cols6(res$coefs$asDF), fit_cols6(fit$coefs))
      expect_identical(cols6(res$ame$asDF), fit_cols6(fit$ame))
      expect_identical(cols6(res$mem$asDF), fit_cols6(fit$mem))
      # The predictive margins have no z and p columns
      pm <- res$predMargins$asDF[c("est", "se", "lower", "upper")]
      rownames(pm) <- NULL
      expect_identical(pm, fit_cols6(fit$pred_margins)[c("est", "se", "lower", "upper")])
      expect_identical(names(res$predMargins$asDF), c("factor", "level", "est", "se", "lower", "upper"))
      expect_identical(res$oddsRatios$visible, link == "logit")
      if (link == "logit") expect_identical(cols6(res$oddsRatios$asDF), fit_cols6(fit$odds_ratios))
    })
  }
}

test_that("the defaults: robust standard errors, the tables shown, and visibility under the options", {
  res <- raidermetrics::fracreg(d, dep = "stock_share", covs = c("x1", "x2"), factors = "f1")
  expect_identical(res$options$seType, "robust")
  expect_identical(cols6(res$coefs$asDF), fit_cols6(fr_main_fit(d, "robust", "logit")$coefs))
  for (tab in c("modelFit", "outcomeSummary", "coefs", "ame")) expect_true(res[[tab]]$visible, info = tab)
  for (tab in c("oddsRatios", "mem", "predMargins")) expect_false(res[[tab]]$visible, info = tab)
  expect_false(res$modelFit$getColumn("nclust")$visible)
  expect_false(res$outcomeSummary$getColumn("wpct")$visible)
  probit <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", link = "probit", oddsRatios = TRUE)
  expect_false(probit$oddsRatios$visible)
  noci <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", ci = FALSE, oddsRatios = TRUE, mem = TRUE)
  for (tab in c("coefs", "oddsRatios", "ame", "mem", "predMargins")) expect_false(noci[[tab]]$getColumn("lower")$visible, info = tab)
  ci90 <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", ciWidth = 90)
  expect_identical(ci90$coefs$getColumn("lower")$superTitle, "90% Confidence Interval")
  off <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", ame = FALSE, outcomeSummary = FALSE)
  expect_false(off$ame$visible)
  expect_false(off$outcomeSummary$visible)
  # A visibility-only option leaves the values as they are
  expect_identical(noci$coefs$asDF[c("est", "se")], raidermetrics::fracreg(d, dep = "stock_share", covs = "x1")$coefs$asDF[c("est", "se")])
})

test_that("the outcome summary, with and without weights, and its mean footnote", {
  plain <- raidermetrics::fracreg(d, dep = "stock_share", covs = c("x1", "x2"), factors = "f1")
  os <- plain$outcomeSummary$asDF
  y <- d$stock_share
  expect_identical(os$value, c("0", "Between 0 and 1", "1"))
  expect_identical(os$n, c(sum(y == 0), sum(y > 0 & y < 1), sum(y == 1)))
  expect_equal(os$pct, 100 * os$n / length(y), tolerance = 1e-14)
  notes <- table_notes(plain$outcomeSummary)
  expect_identical(notes[1], "The rows used to fit the model.")
  expect_identical(notes[2], paste0("Mean of 'stock_share': ", format(mean(y), digits = 7), "."))

  w <- raidermetrics::fracreg(d, dep = "stock_share", covs = c("x1", "x2"), factors = "f1", weights = "w")
  wos <- w$outcomeSummary$asDF
  expect_equal(wos$wpct, 100 * c(sum(d$w[y == 0]), sum(d$w[y > 0 & y < 1]), sum(d$w[y == 1])) / sum(d$w), tolerance = 1e-12)
  expect_identical(table_notes(w$outcomeSummary)[2],
                   paste0("Weighted mean of 'stock_share': ", format(sum(d$w * y) / sum(d$w), digits = 7), "."))
})

test_that("the footnotes, word for word (the D6 wording)", {
  robust <- run_fr(d, "logit", "robust", oddsRatios = TRUE, mem = TRUE, predMargins = TRUE)
  fit_notes <- c(
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."),
    paste0("Deviance ", r_sq, " = 1 - D/D0, where D = 2(llsat - ll) is the model's deviance and D0 = 2(llsat - ll0) that ",
           "of the intercept-only model; llsat is the largest possible log pseudolikelihood, reached when every predicted ",
           "mean equals the outcome. It runs from 0 to 1 and, for a 0/1 outcome, equals McFadden's pseudo ", r_sq, "."),
    paste("The estimates maximize a log pseudolikelihood: the log likelihood of a 0/1 outcome, applied to an outcome",
          "between 0 and 1. It is not a true likelihood, so likelihood-ratio tests, AIC and BIC are not available."))
  expect_identical(table_notes(robust$modelFit), fit_notes)
  robust_se <- paste("Robust standard errors, with the small-sample adjustment n/(n - 1). They allow any variance of",
                     "'stock_share' given the predictors, but assume that the observations are independent; for grouped",
                     "observations, such as people within households, choose Clustered. z tests and normal-based confidence intervals.")
  logit_model <- paste("The model is for the mean of 'stock_share': E(stock_share | predictors) = F(xb), where F is the",
                       "logistic distribution function, so every predicted mean lies between 0 and 1.")
  expect_identical(table_notes(robust$coefs), c(logit_model, robust_se, "Reference level of f1: Low income."))
  expect_identical(table_notes(robust$oddsRatios), c(robust_se,
    paste("Odds ratios, exp(coefficient): the factor by which a one-unit increase multiplies the odds of the mean of",
          "'stock_share', E/(1 - E), with E its predicted mean."),
    "The intercept row is the odds of the mean, E/(1 - E), when every covariate is 0 and every factor is at its reference level."))
  expect_identical(table_notes(robust$ame), c(robust_se, paste(
    "Effects on the mean of 'stock_share'. For a covariate, the average derivative; for a factor level, the average",
    "change in the mean from the reference level. An effect of 0.05 is 5 percentage points. Delta-method standard errors.")))
  expect_identical(table_notes(robust$mem), c(robust_se, paste(
    "Effects on the mean of 'stock_share'. For a covariate, the derivative at the means; for a factor level, the change",
    "in the mean from the reference level at the means. An effect of 0.05 is 5 percentage points. Delta-method standard errors."),
    "Evaluated at the means of the covariates and at the proportions of each factor level in the sample."))
  expect_identical(table_notes(robust$predMargins), c(robust_se,
    "The average predicted mean of 'stock_share' with every row set to the given level."))
  # No factors: Predictive Margins would have no rows, and jamovi shows no
  # footnote on a table with no rows (CONVENTIONS 5), so the table is hidden
  # and the explanation is an INFO Notice, only with its checkbox on
  nofac <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", predMargins = TRUE)
  expect_false(nofac$predMargins$visible)
  expect_true("There are no factors in the model, so there are no predictive margins." %in% notice_contents(nofac))
  expect_false("There are no factors in the model, so there are no predictive margins." %in% notice_contents(raidermetrics::fracreg(d, dep = "stock_share", covs = "x1")))

  # Clustered: the few-clusters caution on Model Fit only (D12), not in the SE footnote
  cl <- run_fr(d, "probit", "pw_cluster")
  expect_identical(table_notes(cl$modelFit), c(fit_notes,
    paste("With few clusters, or clusters of very different sizes, the clustered test can reject too often even when",
          "the hypothesis is true. Treat a p-value close to the cutoff with caution."),
    paste0("Sum of weights: ", format(sum(d$w), digits = 7, big.mark = ","), ".")))
  expect_identical(table_notes(cl$coefs), c(
    paste("The model is for the mean of 'stock_share': E(stock_share | predictors) = F(xb), where F is the",
          "standard normal distribution function, so every predicted mean lies between 0 and 1."),
    paste("Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow any variance and any",
          "correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence",
          "intervals. Estimates are weighted by w (probability weights)."),
    "Reference level of f1: Low income."))

  oim <- run_fr(d, "logit", "oim")
  oim_se <- paste("Model-based standard errors, from the observed information. They assume that the variance of",
                  "'stock_share' given the predictors is E(1 - E), with E its predicted mean, as for a 0/1 outcome. For an",
                  "outcome between 0 and 1 that rarely holds, and these standard errors can be far too large or far too",
                  "small. Robust standard errors, the default, do not need it. z tests and normal-based confidence intervals.")
  for (tab in c("coefs", "oddsRatios", "ame", "mem", "predMargins")) expect_true(oim_se %in% table_notes(oim[[tab]]), info = tab)
  # The model test stays Wald under model-based SEs (exception 2)
  expect_identical(table_notes(oim$modelFit), fit_notes)
  expect_identical(oim$modelFit$getColumn("chi2")$title, paste("Wald", chi_sq))
})

test_that("the Notices, word for word", {
  dm <- e
  dm$x1[1:3] <- NA
  dm$w[4:6] <- 0
  dm$w[7] <- -1
  res <- raidermetrics::fracreg(dm, dep = "stock_share", covs = c("x1", "x2", "x3"), factors = "fz", seType = "cluster",
                                cluster = "g5", weights = "w")
  expect_identical(notice_contents(res), c(
    "3 rows were excluded because they have missing values.",
    "1 row was excluded because its probability weight is negative.",
    "3 rows were excluded because their probability weights are zero.",
    paste0("fz = 4 predicts the outcome perfectly: all ", sum(e$fz[8:2000] == "4"),
           " of its rows have 'stock_share' = 0. The level and its rows were left out."),
    "Omitted because of perfect collinearity with earlier terms: x3.",
    "There are only 5 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."))
  expect_true(paste0("The Wald test is not available: with 5 clusters the clustered variance matrix has rank 4, ",
                     "less than the 5 coefficients, so the slopes cannot be tested jointly.") %in% table_notes(res$modelFit))
  key <- raidermetrics:::term_key_fac("fz", "4")
  expect_identical(res$coefs$asDF$est[keys(res$coefs) == key], "omitted")

  fo <- raidermetrics::fracreg(e, dep = "stock_share", covs = "x1", factors = "fo", cluster = "cluster_id")
  expect_identical(notice_contents(fo), c(
    "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it.",
    paste0("fo = 4 predicts the outcome perfectly: all ", sum(e$fo == "4"),
           " of its rows have 'stock_share' = 1. The level and its rows were left out.")))

  e1 <- e
  first0 <- which(e$stock_share == 0)[1]
  e1$fone <- factor(ifelse(e1$row == first0, "Solo", as.character(e1$f1)), levels = c(fr_f1_levels, "Solo"))
  expect_identical(notice_contents(raidermetrics::fracreg(e1, dep = "stock_share", covs = "x1", factors = "fone")),
    "fone = Solo predicts the outcome perfectly: its only row has 'stock_share' = 0. The level and its row were left out.")

  e1$fref <- factor(ifelse(e1$fz == "4", "A", as.character(e1$f1)), levels = c("A", fr_f1_levels))
  expect_identical(notice_contents(raidermetrics::fracreg(e1, dep = "stock_share", covs = "x1", factors = "fref"))[2],
    "The first level of fref was left out because it predicts the outcome perfectly, so Low income is the reference level.")
  da <- d
  da$f1 <- factor(as.character(d$f1), levels = c("None", fr_f1_levels, "Unused"))
  expect_identical(notice_contents(raidermetrics::fracreg(da, dep = "stock_share", covs = "x1", factors = "f1")), c(
    "Levels of f1 with no observations in the estimation sample are shown as omitted: None, Unused.",
    "The first level of f1 has no observations in the estimation sample, so Low income is the reference level."))
  one <- raidermetrics::fracreg(d[d$f1 == "Low income", ], dep = "stock_share", covs = "x1", factors = "f1")
  expect_true("f1 has only one level in the estimation sample, so it adds no coefficients." %in% notice_contents(one))

  # A 0/1 outcome (dep_binary), under each link
  expect_identical(notice_contents(raidermetrics::fracreg(e, dep = "y_bin", covs = c("x1", "x2"))), paste(
    "'y_bin' takes only the values 0 and 1 in the rows used, so the estimates equal those of a binary logit with the",
    "same standard errors. Binary Regression (Logit/Probit) also offers likelihood-ratio tests and a classification table",
    "for a 0/1 outcome."))
  expect_identical(notice_contents(raidermetrics::fracreg(e, dep = "y_bin", covs = c("x1", "x2"), link = "probit")), paste(
    "'y_bin' takes only the values 0 and 1 in the rows used, so the estimates equal those of a binary probit with the",
    "same standard errors. Binary Regression (Logit/Probit) also offers likelihood-ratio tests and a classification table",
    "for a 0/1 outcome."))

  j <- raidermetrics::fracreg(d, dep = "stock_share")
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(j$modelFit))
  expect_identical(j$modelFit$getCell(rowNo = 1, "chi2")$value, "")
  expect_identical(j$modelFit$getCell(rowNo = 1, "p")$value, "")
  rob <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", seType = "cluster", cluster = "cluster_id")
  expect_length(notice_contents(rob), 0)
})

test_that("the rejection messages, word for word", {
  # The outcome's range (D5: the singular form; the hint by the owner's rule)
  expect_identical(reject_message(e, dep = "y_hi", covs = "x1"),
                   "'y_hi' must lie between 0 and 1, but 1 of its values is outside that range (1.2).")
  expect_identical(reject_message(e, dep = "y_lo", covs = "x1"),
                   "'y_lo' must lie between 0 and 1, but 1 of its values is outside that range (-0.1).")
  # A value just outside [0, 1] is shown with enough digits to be outside
  expect_identical(reject_message(e, dep = "y_eps_hi", covs = "x1"),
                   "'y_eps_hi' must lie between 0 and 1, but 1 of its values is outside that range (1.000000001).")
  expect_identical(reject_message(e, dep = "y_eps_lo", covs = "x1"),
                   "'y_eps_lo' must lie between 0 and 1, but 1 of its values is outside that range (-1e-09).")
  e2 <- e
  e2$y_two <- ifelse(e2$row <= 2, c(1.5, 3), e2$stock_share)
  expect_identical(reject_message(e2, dep = "y_two", covs = "x1"),
                   "'y_two' must lie between 0 and 1, but 2 of its values are outside that range (from 1.5 to 3).")
  above <- e$y_pct[e$y_pct > 1]
  expect_identical(reject_message(e, dep = "y_pct", covs = "x1"), paste0(
    "'y_pct' must lie between 0 and 1, but ", length(above), " of its values are outside that range (from ",
    format(min(above), digits = 7), " to 100). If 'y_pct' is a percentage, divide it by 100."))

  expect_identical(reject_message(e, dep = "y_c03", covs = "x1"),
                   "The dependent variable 'y_c03' takes only one value (0.3) in the rows used, so the model cannot be estimated.")
  expect_identical(reject_message(e, dep = "y_c1", covs = "x1"),
                   "The dependent variable 'y_c1' takes only one value (1) in the rows used, so the model cannot be estimated.")
  e2$y_inf <- ifelse(e2$row == 1, Inf, e2$stock_share)
  # an infinite outcome is treated as missing (1.1.0, INTERACTIONS_SPEC.md,
  # Section 5.1; until then rejected, non_finite); the Notice's wording is X6's
  fi <- fracreg_fit(e2, "y_inf", "x1")
  expect_identical(get_note(fi, "infinite_as_missing")$data, list(variable = "y_inf", n = 1L))

  # Separation (Section 1, steps 2 and 3)
  expect_identical(reject_message(e, dep = "stock_share", covs = c("x1", "xs")), paste(
    "xs predicts the zeros and ones of 'stock_share' perfectly: every row with 'stock_share' between 0 and 1 has xs = 0,",
    "the rows with 'stock_share' = 0 have xs at or below 0, and the rows with 'stock_share' = 1 have it at or above 0.",
    "Its coefficient would be infinite, so the model cannot be estimated. Remove xs from the model."))
  expect_identical(reject_message(e, dep = "stock_share", covs = c("x1", "xp")), paste(
    "xp predicts the zeros and ones of 'stock_share' perfectly: every row with 'stock_share' between 0 and 1 has xp = 0,",
    "the rows with 'stock_share' = 0 have xp at or above 0, and the rows with 'stock_share' = 1 have it at or below 0.",
    "Its coefficient would be infinite, so the model cannot be estimated. Remove xp from the model."))
  # With no interior row, the binary analysis's checks
  e2$xc <- ifelse(e2$y_bin == 1, 1 + e2$x2^2, -1 - e2$x2^2)
  expect_identical(reject_message(e2, dep = "y_bin", covs = c("x1", "xc")), paste(
    "xc predicts the outcome perfectly: 'y_bin' is 1 exactly when xc is greater than -1. Its coefficient would be",
    "infinite, so the model cannot be estimated. Remove xc from the model."))
  e2$xcn <- -e2$xc
  expect_identical(reject_message(e2, dep = "y_bin", covs = c("x1", "xcn")), paste(
    "xcn predicts the outcome perfectly: 'y_bin' is 1 exactly when xcn is less than 1. Its coefficient would be",
    "infinite, so the model cannot be estimated. Remove xcn from the model."))
  e2$xq <- ifelse(e2$y_bin == 1 & e2$row %% 2 == 0, 1, 0)
  expect_identical(reject_message(e2, dep = "y_bin", covs = c("x1", "xq")), paste(
    "xq predicts the outcome perfectly except at xq = 0: every row above that value has 'y_bin' = 1 and every row",
    "below it has 'y_bin' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove xq, or, if",
    "it is a 0/1 indicator, move it to Factors."))
  e2$xqn <- -e2$xq
  expect_identical(reject_message(e2, dep = "y_bin", covs = c("x1", "xqn")), paste(
    "xqn predicts the outcome perfectly except at xqn = 0: every row below that value has 'y_bin' = 1 and every row",
    "above it has 'y_bin' = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove xqn, or, if",
    "it is a 0/1 indicator, move it to Factors."))
  comb <- expect_reject(fracreg_fit(e, "stock_share", c("xa", "xb")), "separation_combination")
  expect_identical(reject_message(e, dep = "stock_share", covs = c("xa", "xb")), paste0(
    "A combination of the predictors predicts the outcome perfectly for ", comb$data$n, " rows (their predicted means ",
    "are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors."))

  # The SE and cluster rules, and the shared messages
  expect_identical(reject_message(d, dep = "stock_share", covs = "x1", weights = "w", seType = "oim"),
                   "Probability weights require Robust or Clustered standard errors.")
  expect_identical(reject_message(d, dep = "stock_share", covs = "x1", seType = "cluster"),
                   "Clustered standard errors need a cluster variable. Choose one, or choose another type of standard errors.")
  d1 <- d
  d1$one <- 1
  expect_identical(reject_message(d1, dep = "stock_share", covs = "x1", seType = "cluster", cluster = "one"),
                   "Clustered standard errors need at least two clusters in the estimation sample.")
  d1$x_na <- NA_real_
  expect_identical(reject_message(d1, dep = "stock_share", covs = "x_na"),
                   "There are no complete rows: every row has a missing value in at least one variable in the model.")
  few <- expect_reject(fracreg_fit(d1[1:3, ], "stock_share", c("x1", "x2"), "f1"), "too_few_observations")
  expect_identical(reject_message(d1[1:3, ], dep = "stock_share", covs = c("x1", "x2"), factors = "f1"), paste0(
    "The model has ", few$data$k, " coefficients but only ", few$data$n, " complete rows, so it cannot be estimated."))
})

test_that("rejections the layer cannot meet in a model: the outcome's type, not_converged and an unknown code", {
  # The estimator's own iteration limit gives the code and status the layer reads
  r <- expect_reject(fracreg_fit(d, "stock_share", "x1", maxIter = 0), "not_converged")
  expect_identical(r$data$status, "max_iter")
  rej <- function() reject_message(d, dep = "stock_share", covs = "x1")
  local_mocked_bindings(fracreg_fit = function(...) rm_reject("dep_not_numeric", variable = "stock_share", binary01 = FALSE),
                        .package = "raidermetrics")
  expect_identical(rej(), "The dependent variable 'stock_share' must be numeric, with every value between 0 and 1.")
  local_mocked_bindings(fracreg_fit = function(...) rm_reject("dep_not_numeric", variable = "stock_share", binary01 = TRUE),
                        .package = "raidermetrics")
  expect_identical(rej(), paste("The dependent variable 'stock_share' must be numeric, with every value between 0 and 1.",
                                "Its values are 0 and 1, so Binary Regression (Logit/Probit) also fits it."))
  local_mocked_bindings(fracreg_fit = function(...) rm_reject("not_converged", iterations = 300L, status = "singular"),
                        .package = "raidermetrics")
  expect_identical(rej(), paste(
    "The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict",
    "the outcome perfectly, or are nearly collinear."))
  local_mocked_bindings(fracreg_fit = function(...) rm_reject("not_converged", iterations = 300L, status = "max_iter"),
                        .package = "raidermetrics")
  expect_identical(rej(), paste(
    "The estimates did not converge after 300 iterations. Check for predictors that nearly predict the outcome perfectly,",
    "or that have very large values; rescaling them can help."))
  local_mocked_bindings(fracreg_fit = function(...) rm_reject("bad_argument", argument = "link"), .package = "raidermetrics")
  expect_identical(rej(), "The model could not be estimated.")
})

test_that("a non-numeric outcome is refused by the option check before the layer", {
  e2 <- e
  e2$y_txt <- factor(ifelse(e2$stock_share > 0.5, "high", "low"))
  expect_identical(reject_message(e2, dep = "y_txt", covs = "x1"), "Argument 'dep' requires a numeric variable ('y_txt' is not valid)")
})

test_that("a 0/1 outcome gives the binary analysis's estimates with the same standard errors", {
  for (link in c("logit", "probit")) {
    for (se in c("robust", "cluster", "oim")) {
      fr <- raidermetrics::fracreg(e, dep = "y_bin", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                                   cluster = if (se == "cluster") "cluster_id")
      br <- raidermetrics::binreg(e, dep = "y_bin", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                                  cluster = if (se == "cluster") "cluster_id", eventLevel = NULL)
      for (tab in c("coefs", "ame", "mem")) {
        expect_equal(fr[[tab]]$asDF[c("est", "se")], br[[tab]]$asDF[c("est", "se")], tolerance = 1e-8, info = paste(link, se, tab))
      }
      expect_equal(fr$modelFit$asDF$ll, br$modelFit$asDF$ll, tolerance = 1e-10, info = paste(link, se))
      # The deviance R2 equals McFadden's for a 0/1 outcome
      expect_equal(fr$modelFit$asDF$r2dev, br$modelFit$asDF$r2p, tolerance = 1e-10, info = paste(link, se))
    }
  }
})

test_that("a Nominal or Ordinal integer outcome is used by its codes, with the Notice (D4)", {
  coded <- function(x, ordered = FALSE) {
    f <- factor(x, levels = sort(unique(x)), ordered = ordered)
    attr(f, "values") <- as.integer(sort(unique(x)))
    f
  }
  e2 <- e
  e2$y_nom <- coded(e2$y_bin)
  e2$y_ord <- coded(e2$y_bin, ordered = TRUE)
  numeric <- raidermetrics::fracreg(e2, dep = "y_bin", covs = c("x1", "x2"), factors = "f1")
  for (v in c("y_nom", "y_ord")) {
    res <- do.call(raidermetrics::fracreg, list(e2, dep = v, covs = c("x1", "x2"), factors = "f1"))
    expect_identical(notice_contents(res), c(
      paste0(v, " is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable."),
      paste0("'", v, "' takes only the values 0 and 1 in the rows used, so the estimates equal those of a binary logit with ",
             "the same standard errors. Binary Regression (Logit/Probit) also offers likelihood-ratio tests and a ",
             "classification table for a 0/1 outcome.")), info = v)
    for (tab in c("modelFit", "outcomeSummary", "coefs", "ame")) expect_identical(res[[tab]]$asDF, numeric[[tab]]$asDF, info = paste(v, tab))
  }
  # Codes outside [0, 1] are rejected by the range rule, as numbers
  e2$cl_nom <- coded(e2$cluster_id)
  expect_identical(reject_message(e2, dep = "cl_nom", covs = "x1"), paste0(
    "'cl_nom' must lie between 0 and 1, but ", sum(e2$cluster_id > 1), " of its values are outside that range (from 2 to 40). ",
    "If 'cl_nom' is a percentage, divide it by 100."))
})

test_that("syntax mode always writes seType (D8), quotes non-syntactic names, and the call reproduces the results", {
  dep <- "stock share (%)"
  cov <- paste0("r", intToUtf8(0xe9), "gion score")
  fac <- "group's"
  data <- d
  names(data)[match(c("stock_share", "x1", "f1"), names(data))] <- c(dep, cov, fac)
  for (args in list(list(seType = "robust", cluster = NULL, weights = NULL, link = "logit"),
                    list(seType = "oim", cluster = NULL, weights = NULL, link = "logit"),
                    list(seType = "cluster", cluster = "cluster_id", weights = "w", link = "probit"))) {
    options <- fracregOptions$new(dep = dep, covs = c(cov, "x2"), factors = fac, link = args$link, seType = args$seType,
                                  cluster = args$cluster, weights = args$weights, ciWidth = 90, oddsRatios = TRUE,
                                  mem = TRUE, predMargins = TRUE)
    analysis <- fracregClass$new(options = options, data = data)
    analysis$run()
    source <- analysis$asSource()
    expect_match(source, "dep = `stock share (%)`", fixed = TRUE)
    expect_match(source, paste0("covs = vars(\"", cov, "\", x2)"), fixed = TRUE)
    expect_match(source, "factors = `group's`", fixed = TRUE)
    expect_match(source, paste0("seType = \"", args$seType, "\""), fixed = TRUE)
    expect_match(source, "ciWidth = 90", fixed = TRUE)
    replayed <- eval(parse(text = source)[[1]], envir = list(data = data), enclos = globalenv())
    for (tab in c("modelFit", "outcomeSummary", "coefs", "oddsRatios", "ame", "mem", "predMargins")) {
      expect_identical(replayed[[tab]]$asDF, analysis$results[[tab]]$asDF, info = tab)
    }
  }
  # The default call names seType although it is the default
  plain <- fracregClass$new(options = fracregOptions$new(dep = "stock_share", covs = c("x1", "x2"), factors = "f1"), data = d)
  plain$run()
  expect_identical(plain$asSource(), paste0(
    "raidermetrics::fracreg(\n    data = data,\n    dep = stock_share,\n    covs = vars(x1, x2),\n",
    "    factors = f1,\n    seType = \"robust\")"))
})

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  dl <- d
  attr(dl, "jmv-weights") <- dl$w
  res <- raidermetrics::fracreg(dl, dep = "stock_share", covs = c("x1", "x2"), factors = "f1")
  plain <- raidermetrics::fracreg(d, dep = "stock_share", covs = c("x1", "x2"), factors = "f1")
  expect_identical(notice_contents(res), "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(res$coefs$asDF, plain$coefs$asDF)
  expect_length(notice_contents(plain), 0)
})

test_that("no predictors: the marginal-effects tables are hidden, with one Notice", {
  # No predictors: the two marginal-effects tables would have no rows, and jamovi
  # shows no footnote on a table with no rows (CONVENTIONS 5), so both are
  # hidden, with one INFO Notice when either checkbox is on
  text <- "With no predictors there are no marginal effects."
  for (on in list(c(TRUE, TRUE), c(TRUE, FALSE), c(FALSE, TRUE))) {
    res <- raidermetrics::fracreg(d, dep = "stock_share", ame = on[1], mem = on[2])
    expect_false(res$ame$visible)
    expect_false(res$mem$visible)
    expect_identical(sum(notice_contents(res) == text), 1L)
  }
  off <- raidermetrics::fracreg(d, dep = "stock_share", ame = FALSE, mem = FALSE)
  expect_false(off$ame$visible)
  expect_false(text %in% notice_contents(off))
  # With a predictor both tables are shown, with no Notice
  one <- raidermetrics::fracreg(d, dep = "stock_share", covs = "x1", ame = TRUE, mem = TRUE)
  expect_true(one$ame$visible)
  expect_true(one$mem$visible)
  expect_false(text %in% notice_contents(one))
})
