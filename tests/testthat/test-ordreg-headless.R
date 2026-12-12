# test-ordreg-headless.R
#
# The jamovi layer of the ordered regression analysis, R/ordreg.b.R, called
# headless as an R user would call raidermetrics::ordreg() (O4 Stage B; the
# plan of the Stage A report, Section 7): .init() on zero rows against
# ordreg_fit()'s keys; every table under both links, the five SE and weight
# cases and the proportional odds, partial (x2 varies) and fully generalized
# models, equal to ordreg_fit()'s output exactly, with the titles and
# visibility; the footnotes, Notices and rejection messages word for word;
# the Vary box's rules (design C: its variables are also in Covariates or
# Factors); and the syntax-mode round trip. The outcome's level order and its
# two Notices are in test-ordreg-layer-outcome.R.

d <- read_sim_ordinal()
npo <- read_sim_ordinal("sim_ordinal_npo")
e <- ordreg_gen_edge_data(ordreg_edge_data(d))
chi_sq <- "\u03c7\u00b2"
r_sq <- "R\u00b2"
le <- "\u2264"
models <- list(po = NULL, npl = "x2", full = c("x1", "x2", "f1"))

table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
run_ordreg <- function(data, model, link, case, ...) {
  se <- sub("pw_", "", case)
  raidermetrics::ordreg(data, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = models[[model]],
                        link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                        weights = if (startsWith(case, "pw_")) "w", ...)
}
fit_ordreg <- function(data, model, link, case) {
  if (model == "po") ordreg_main_fit(data, link, case) else ordreg_gen_fit(data, model, link, case, dep = "y_ord_f")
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
init_zero <- function(data, ...) {
  analysis <- ordregClass$new(options = ordregOptions$new(...), data = data)
  analysis$init()
  analysis
}
brant_keys <- function(fit) {
  terms <- fit$coefs[!duplicated(if (is.null(fit$coefs$term_key)) fit$coefs$key else fit$coefs$term_key), ]
  c("_all", if (is.null(terms$term_key)) terms$key else terms$term_key)
}
expect_rows_like_fit <- function(res, fit, label) {
  expect_identical(keys(res$coefs), fit$coefs$key, info = label)
  expect_identical(res$coefs$asDF$term, fit$coefs$label, info = label)
  expect_identical(keys(res$oddsRatios), fit$coefs$key, info = label)
  expect_identical(keys(res$thresholds), fit$thresholds$key, info = label)
  expect_identical(res$thresholds$asDF$threshold, fit$thresholds$label, info = label)
  expect_identical(keys(res$ame), fit$ame$key, info = label)
  expect_identical(res$ame$asDF$outcome, fit$ame$outcome_label, info = label)
  expect_identical(keys(res$mem), fit$mem$key, info = label)
  expect_identical(keys(res$predMargins), fit$pred_probs$key, info = label)
  expect_identical(res$predMargins$asDF$level, fit$pred_probs$level, info = label)
  expect_identical(keys(res$brantTest), brant_keys(fit), info = label)
}

test_that(".init() on zero rows builds the rows and keys ordreg_fit() produces, in every model", {
  for (model in names(models)) {
    for (link in c("logit", "probit")) {
      a <- init_zero(npo[0, , drop = FALSE], dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1",
                     vary = models[[model]], link = link)
      expect_identical(nrow(a$data), 0L)
      fit <- fit_ordreg(npo, model, link, "oim")
      expect_rows_like_fit(a$results, fit, paste(model, link))
      if (model != "po") {
        thr <- a$results$coefs$asDF$threshold[a$results$coefs$asDF$term == "x2"]
        expect_identical(thr, fit$thresholds$label)
      }
    }
  }
})

test_that(".init() on zero rows matches ordreg_fit() with special characters, an ordered factor and coded levels", {
  d2 <- npo
  fac <- paste0("R", intToUtf8(0xe9), "gion")
  names(d2)[match(c("y_ord_f", "f1"), names(d2))] <- c("log wage (5)", fac)
  levels(d2[[fac]]) <- c(paste0("Low l'", intToUtf8(c(0xe9, 0x74, 0xe9))), "Middle d'a", "High {x}")
  d2[[fac]] <- factor(d2[[fac]], levels = levels(d2[[fac]]), ordered = TRUE)
  a <- init_zero(d2[0, , drop = FALSE], dep = "log wage (5)", covs = c("x1", "x2"), factors = fac, vary = "x2")
  fit <- ordreg_fit(d2, "log wage (5)", "x1", fac, vary = "x2")
  expect_rows_like_fit(a$results, fit, "special")

  # An Integer outcome whose stored order is 5, 4, 3, 2, 1: the engine sends
  # the codes as the "values" attribute, which the zero-row frame must carry
  # (subsetting a factor drops it)
  z <- npo[0, , drop = FALSE]
  z$yc <- structure(factor(character(0), levels = as.character(5:1)), values = 5:1)
  a <- init_zero(z, dep = "yc", covs = c("x1", "x2"), factors = "f1", vary = "x2")
  fit <- ordreg_fit(transform(npo, yc = y_ord), "yc", "x1", "f1", vary = "x2")
  expect_rows_like_fit(a$results, fit, "coded")
  expect_identical(a$results$thresholds$asDF$threshold, c("1|2", "2|3", "3|4", "4|5"))
})

test_that("a numeric outcome's thresholds and outcome rows are added in .run()", {
  a <- init_zero(npo[0, , drop = FALSE], dep = "y_ord", covs = c("x1", "x2"), factors = "f1", vary = "x2")
  expect_length(keys(a$results$thresholds), 0)
  expect_length(keys(a$results$ame), 0)
  expect_identical(keys(a$results$coefs), c("cov:x1", "cov:x2", "fac:2:f1:Middle income", "fac:2:f1:High income"))
  res <- raidermetrics::ordreg(npo, dep = "y_ord", covs = c("x1", "x2"), factors = "f1", vary = "x2")
  expect_rows_like_fit(res, ordreg_fit(npo, "y_ord", "x1", "f1", vary = "x2"), "numeric")
})

for (model in names(models)) {
  for (link in c("logit", "probit")) {
    for (case in ordreg_cases) {
      test_that(paste("headless", model, link, case, ": every table equals ordreg_fit() exactly"), {
        weighted <- startsWith(case, "pw_")
        se <- sub("pw_", "", case)
        res <- run_ordreg(npo, model, link, case, oddsRatios = TRUE, mem = TRUE, predMargins = TRUE, brant = TRUE)
        fit <- fit_ordreg(npo, model, link, case)
        expect_rows_like_fit(res, fit, paste(model, link, case))

        mf <- res$modelFit$asDF
        f <- fit$fit
        expect_identical(mf$n, f$n)
        expect_identical(mf$ll, f$ll)
        expect_identical(mf$r2p, f$r2_p)
        expect_identical(mf$chi2, f$chi2)
        expect_identical(mf$df, f$chi2_df)
        expect_identical(mf$p, f$chi2_p)
        expect_identical(res$modelFit$getColumn("aic")$visible, !weighted)
        expect_identical(res$modelFit$getColumn("bic")$visible, !weighted)
        if (!weighted) {
          expect_identical(mf$aic, f$aic)
          expect_identical(mf$bic, f$bic)
        }
        expect_identical(res$modelFit$getColumn("nclust")$visible, se == "cluster")
        if (se == "cluster") expect_identical(mf$nclust, f$n_clusters)
        expect_identical(res$modelFit$getColumn("chi2")$title, paste(if (case == "oim") "LR" else "Wald", chi_sq))
        expect_identical(res$modelFit$getColumn("ll")$title, if (weighted) "Log pseudolikelihood" else "Log likelihood")

        expect_identical(cols(res$coefs$asDF), fit_cols(fit$coefs))
        four <- c("est", "se", "lower", "upper")
        expect_identical(cols(res$thresholds$asDF, four), fit_cols(fit$thresholds, four))
        expect_identical(names(res$thresholds$asDF), c("threshold", four))
        expect_identical(cols(res$ame$asDF), fit_cols(fit$ame))
        expect_identical(cols(res$mem$asDF), fit_cols(fit$mem))
        expect_identical(cols(res$predMargins$asDF, four), fit_cols(fit$pred_probs, four))
        expect_identical(names(res$predMargins$asDF), c("factor", "level", "outcome", four))
        expect_identical(res$oddsRatios$visible, link == "logit")
        if (link == "logit") expect_identical(cols(res$oddsRatios$asDF), fit_cols(fit$odds_ratios))
        expect_identical(res$coefs$getColumn("threshold")$visible, model != "po")
        expect_identical(res$oddsRatios$getColumn("threshold")$visible, model != "po")

        brant_shown <- link == "logit" && case == "oim"
        expect_identical(res$brantTest$visible, brant_shown)
        if (brant_shown) {
          b <- fit$brant$table
          bt <- res$brantTest$asDF[match(b$term, keys(res$brantTest)), ]
          expect_identical(bt$chi2, b$chi2)
          expect_identical(bt$df, as.integer(b$df))
          expect_identical(bt$p, b$p)
          expect_identical(bt$term, b$label)
        }
        expect_identical(res$constraints$visible, model != "po")
        expect_identical(res$constraints$getColumn("chi2")$title, paste(if (case == "oim") "LR" else "Wald", chi_sq))
        if (model != "po") {
          ct <- res$constraints$asDF
          expect_identical(ct$chi2, f$constraint_test$chi2)
          expect_identical(ct$df, as.integer(f$constraint_test$df))
          expect_identical(ct$p, f$constraint_test$p)
        }
        expect_identical(notice_contents(res), character(0))
      })
    }
  }
}

test_that("the default tables, and visibility under the options", {
  res <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1")
  for (tab in c("modelFit", "coefs", "thresholds", "ame")) expect_true(res[[tab]]$visible, info = tab)
  for (tab in c("oddsRatios", "mem", "predMargins", "brantTest", "constraints")) expect_false(res[[tab]]$visible, info = tab)
  expect_false(res$coefs$getColumn("threshold")$visible)
  noci <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = "x1", ci = FALSE)
  for (tab in c("coefs", "thresholds", "ame"))
    expect_false(noci[[tab]]$getColumn("lower")$visible, info = tab)
  probit <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = "x1", link = "probit", oddsRatios = TRUE, brant = TRUE)
  expect_false(probit$oddsRatios$visible)
  expect_false(probit$brantTest$visible)
  rob <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = "x1", seType = "robust", brant = TRUE)
  expect_false(rob$brantTest$visible)
  ci90 <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = "x1", ciWidth = 90)
  expect_identical(ci90$thresholds$getColumn("lower")$superTitle, "90% Confidence Interval")
})

test_that("the footnotes, word for word", {
  se_oim <- "Model-based standard errors, from the observed information. z tests and normal-based confidence intervals."
  effects <- function(how) paste0(
    "Effects on the probability of each category of y_ord_f. For a covariate, ", how, " An effect of 0.05 is 5 ",
    "percentage points. Each term's effects sum to zero across the categories, because the probabilities sum to one. ",
    "Delta-method standard errors.")
  res <- raidermetrics::ordreg(npo, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = "x2", oddsRatios = TRUE,
                               mem = TRUE, predMargins = TRUE, brant = TRUE)
  expect_identical(table_notes(res$modelFit), c(
    paste0("LR test of the slopes against a model with thresholds only, ", chi_sq, " on the number of slopes."),
    paste0("McFadden's pseudo ", r_sq, ", 1 - ll/ll0, where ll0 is the log likelihood of the model with thresholds only.")))
  expect_identical(table_notes(res$coefs), c(se_oim, "Positive coefficients move probability toward higher categories.",
    paste("Terms in Vary across thresholds have a coefficient at each threshold. At threshold a|b, a positive coefficient",
          "moves probability from the categories up to a to those from b up."),
    "Reference level of f1: Low income."))
  expect_identical(table_notes(res$thresholds), c(se_oim,
    paste0("Thresholds of the cumulative model P(y_ord_f ", le, " j) = F(threshold j - linear predictor), with F the logistic distribution function."),
    "Thresholds have no z test or p-value, because their values depend on where the latent scale is centered.",
    "Categories of y_ord_f, from lowest to highest: Strongly disagree, Disagree, Neutral, Agree, Strongly agree."))
  expect_identical(table_notes(res$oddsRatios), c(se_oim,
    "Odds ratios for a higher category against a lower or equal one, the same at every threshold except for terms in Vary across thresholds. Thresholds are not exponentiated.",
    "For a term in Vary across thresholds, the odds ratio at each threshold."))
  expect_identical(table_notes(res$ame), c(se_oim, effects(
    "the average derivative; for a factor level, the average change in probability from the reference level.")))
  expect_identical(table_notes(res$mem), c(se_oim,
    "Evaluated at the means of the covariates and at the proportions of each factor level in the sample.",
    effects("the derivative at the means; for a factor level, the change in probability from the reference level at the means.")))
  expect_identical(table_notes(res$predMargins), c(se_oim,
    "The average predicted probability of each category with every row set to the given level."))
  expect_identical(table_notes(res$brantTest), c(
    paste("The Brant test assumes that the observations are independent. When they come in groups, such as students",
          "within schools, it rejects proportional odds too often, even when proportional odds holds. For grouped data,",
          "put the predictor in Vary across thresholds and use the test of the constraints with Clustered standard errors."),
    "The Brant test is of the model with every term parallel; it does not depend on Vary across thresholds."))
  expect_identical(table_notes(res$constraints), c(
    paste0("LR test that each term in Vary across thresholds has the same coefficient at every threshold (this model ",
           "against the proportional odds model), ", chi_sq, " on the number of constraints."),
    paste("The likelihood-ratio test assumes that the observations are independent. When they come in groups, such as",
          "students within schools, it rejects the constraints too often, even when they hold. For grouped data, choose",
          "Clustered standard errors, which give a Wald test that allows for the grouping.")))

  # Probit, robust, the proportional odds model: no Vary notes
  rob <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", link = "probit",
                               seType = "robust", oddsRatios = TRUE)
  se_rob <- "Robust standard errors, with the small-sample adjustment n/(n - 1). z tests and normal-based confidence intervals."
  expect_identical(table_notes(rob$coefs), c(se_rob, "Positive coefficients move probability toward higher categories.",
                                             "Reference level of f1: Low income."))
  expect_identical(table_notes(rob$thresholds)[2],
    paste0("Thresholds of the cumulative model P(y_ord_f ", le, " j) = F(threshold j - linear predictor), with F the standard normal distribution function."))
  expect_identical(table_notes(rob$modelFit)[1],
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."))

  # Weighted and clustered, the Vary box filled: the Wald constraint test and
  # its few-clusters footnote; constraint_test_wald_weights is not shown
  pw <- raidermetrics::ordreg(npo, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = "x2", seType = "cluster",
                              cluster = "cluster_id", weights = "w", brant = TRUE)
  expect_identical(table_notes(pw$coefs)[1], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). z tests and normal-based confidence intervals.",
    "Estimates are weighted by w (probability weights)."))
  expect_identical(table_notes(pw$modelFit), c(
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."),
    paste0("McFadden's pseudo ", r_sq, ", 1 - ll/ll0, where ll0 is the log likelihood of the model with thresholds only."),
    paste0("Pseudo ", r_sq, " is computed from the pseudo-likelihood."),
    "AIC and BIC are not shown: with probability weights the log likelihood is a pseudo-likelihood, so information criteria are not defined.",
    paste("The Brant test is not shown: it is available only for logit with model-based standard errors, because it cannot",
          "use robust or clustered standard errors. To test proportional odds with the selected standard errors, use Vary",
          "across thresholds and the test of the constraints."),
    paste0("Sum of weights: ", format(sum(npo$w), digits = 7, big.mark = ","), ".")))
  expect_identical(table_notes(pw$constraints), c(
    paste0("Wald test that each term in Vary across thresholds has the same coefficient at every threshold, using the ",
           "selected standard errors, ", chi_sq, " on the number of constraints."),
    "With few clusters, the clustered test can reject the constraints too often even when they hold. Treat a p-value close to the cutoff with caution."))
  expect_true("constraint_test_wald_weights" %in% note_codes(ordreg_gen_fit(npo, "npl", "logit", "pw_cluster", dep = "y_ord_f")))
  # Robust, unweighted: Wald, without the few-clusters footnote
  rv <- raidermetrics::ordreg(npo, dep = "y_ord_f", covs = "x2", vary = "x2", seType = "robust")
  expect_length(table_notes(rv$constraints), 1)

  # No factors: Predictive Margins would have no rows, and jamovi shows no
  # footnote on a table with no rows (CONVENTIONS 5), so the table is hidden
  # and the explanation is an INFO Notice, only with its checkbox on
  nofac <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = c("x1", "x2"), predMargins = TRUE)
  expect_false(nofac$predMargins$visible)
  expect_true("There are no factors in the model, so there are no predictive margins." %in% notice_contents(nofac))
  expect_false("There are no factors in the model, so there are no predictive margins." %in% notice_contents(raidermetrics::ordreg(d, dep = "y_ord_f", covs = c("x1", "x2"))))
})

test_that("the Brant footnotes: unavailable, no slopes, an omitted term", {
  c2 <- raidermetrics::ordreg(e, dep = "y_c2", covs = c("x1", "x2"), factors = "f1", brant = TRUE)
  expect_true(paste("The Brant test is not available: the binary logit for threshold 1|2 could not be estimated, because",
                    "the predictors separate the categories on either side of it or the fit did not converge.") %in%
              table_notes(c2$brantTest))
  for (key in keys(c2$brantTest)) expect_identical(c2$brantTest$getCell(rowKey = key, "chi2")$value, "")
  none <- raidermetrics::ordreg(e, dep = "y_ord", brant = TRUE)
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(none$brantTest))
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(none$modelFit))
  x3 <- raidermetrics::ordreg(e, dep = "y_ord", covs = c("x1", "x2", "x3"), factors = "f1", brant = TRUE)
  fit <- ordreg_fit(e, "y_ord", c("x1", "x2", "x3"), "f1")
  bt <- x3$brantTest$asDF
  expect_identical(x3$brantTest$getCell(rowKey = "cov:x3", "chi2")$value, "")
  expect_identical(bt$chi2[match(fit$brant$table$term, keys(x3$brantTest))], fit$brant$table$chi2)
  expect_true("The test uses the terms that are not omitted." %in% table_notes(x3$brantTest))
  expect_identical(x3$brantTest$getCell(rowKey = "cov:x3", "chi2")$footnotes,
                   "Omitted because of perfect collinearity with earlier terms.")
})

test_that("the constraint test's footnotes: rank, unavailable, no varying coefficient", {
  g3 <- raidermetrics::ordreg(e, dep = "y_ord", covs = c("x1", "x2"), factors = "f1", vary = "x2", seType = "cluster",
                              cluster = "g3")
  expect_identical(table_notes(g3$constraints)[3],
    "The test of the constraints is not available: with 3 clusters the clustered variance matrix of the constraints has rank 2, less than the 3 constraints.")
  expect_identical(g3$constraints$getCell(rowNo = 1, "chi2")$value, "")
  expect_identical(g3$constraints$asDF$df, 3L)
  x3 <- raidermetrics::ordreg(e, dep = "y_ord", covs = c("x1", "x2", "x3"), factors = "f1", vary = "x3")
  expect_identical(keys(x3$coefs), ordreg_fit(e, "y_ord", c("x1", "x2"), "f1", vary = "x3")$coefs$key)
  expect_identical(x3$coefs$asDF$est[keys(x3$coefs) == "cov:x3"], "omitted")
  expect_true(paste("No coefficient varies across thresholds (the terms in Vary across thresholds are omitted), so there",
                    "are no constraints to test.") %in% table_notes(x3$constraints))

  # Cases no edge dataset reaches: the proportional odds fit failing to
  # converge, the robust rank wordings
  real <- ordreg_fit(npo, "y_ord", "x1", "f1", vary = "x2", seType = "robust")
  fake <- real
  fake$fit$constraint_test$chi2 <- NA_real_
  fake$fit$constraint_test$p <- NA_real_
  fake$notes <- c(fake$notes, list(rm_note("constraint_test_unavailable", status = "max_iter"),
                                   rm_note("constraint_test_rank", G = NA_integer_, rank = 2L, q = 3L),
                                   rm_note("wald_unavailable_rank", rank = 9L, k = 11L)))
  local_mocked_bindings(ordreg_fit = function(...) fake)
  res <- raidermetrics::ordreg(npo, dep = "y_ord", covs = c("x1", "x2"), factors = "f1", vary = "x2", seType = "robust")
  expect_identical(table_notes(res$constraints)[2:3], c(
    "The test of the constraints is not available: the model without coefficients for each threshold did not converge.",
    "The test of the constraints is not available because the robust variance matrix of the constraints is not of full rank."))
  expect_true("The Wald test is not available because the robust variance matrix is not of full rank." %in% table_notes(res$modelFit))
})

test_that("the Notices, word for word", {
  dm <- e
  dm$x1[1:3] <- NA
  dm$w[4:6] <- 0
  dm$w[7] <- -1
  res <- raidermetrics::ordreg(dm, dep = "y_ord", covs = c("x1", "x2", "x3"), factors = "f1", seType = "cluster",
                               cluster = "g5", weights = "w")
  expect_identical(notice_contents(res), c(
    "3 rows were excluded because they have missing values.",
    "1 row was excluded because its probability weight is negative.",
    "3 rows were excluded because their probability weights are zero.",
    "Omitted because of perfect collinearity with earlier terms: x3.",
    "There are only 5 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."))
  expect_true(paste("The Wald test is not available: with 5 clusters the clustered variance matrix has rank 4, less than",
                    "the 8 coefficients, so the slopes cannot be tested jointly.") %in% table_notes(res$modelFit))

  low <- raidermetrics::ordreg(e, dep = "y_ord", covs = c("x1", "x2"), factors = "f_low")
  n_low <- sum(e$f_low == "Edge only")
  expect_identical(notice_contents(low), paste0("f_low = Edge only predicts the outcome perfectly: all ", n_low,
    " of its rows are in the lowest category, '1'. The level and its rows were left out."))
  expect_identical(low$coefs$asDF$est[keys(low$coefs) == term_key_fac("f_low", "Edge only")], "omitted")
  high0 <- raidermetrics::ordreg(e, dep = "y_ord", covs = c("x1", "x2"), factors = "f_high0")
  expect_identical(notice_contents(high0), c(
    paste0("f_high0 = Edge base predicts the outcome perfectly: all ", sum(e$f_high0 == "Edge base"),
           " of its rows are in the highest category, '5'. The level and its rows were left out."),
    "The first level of f_high0 was left out because it predicts the outcome perfectly, so Low income is the reference level."))
  # One row in an extreme category
  e1 <- e
  lev <- c("Solo low", levels(e$f1), "Solo high")
  e1$fs <- factor(as.character(e$f1), levels = lev)
  e1$fs[which(e$y_ord_f == "Strongly disagree")[1]] <- "Solo low"
  e1$fs[which(e$y_ord_f == "Strongly agree")[1]] <- "Solo high"
  one <- raidermetrics::ordreg(e1, dep = "y_ord_f", covs = "x1", factors = "fs")
  expect_identical(notice_contents(one), c(
    "fs = Solo low predicts the outcome perfectly: its only row is in the lowest category, 'Strongly disagree'. The level and its row were left out.",
    "fs = Solo high predicts the outcome perfectly: its only row is in the highest category, 'Strongly agree'. The level and its row were left out.",
    "The first level of fs was left out because it predicts the outcome perfectly, so Low income is the reference level."))

  da <- d
  da$f1 <- factor(as.character(d$f1), levels = c("None", levels(d$f1), "Unused"))
  ab <- raidermetrics::ordreg(da, dep = "y_ord", covs = "x1", factors = "f1")
  expect_identical(notice_contents(ab), c(
    "Levels of f1 with no observations in the estimation sample are shown as omitted: None, Unused.",
    "The first level of f1 has no observations in the estimation sample, so Low income is the reference level."))
  single <- raidermetrics::ordreg(d[d$f1 == "Low income", ], dep = "y_ord", covs = "x1", factors = "f1")
  expect_true("f1 has only one level in the estimation sample, so it adds no coefficients." %in% notice_contents(single))

  dn <- d
  dn$x1[dn$y_ord_f == "Neutral"] <- NA
  n1 <- raidermetrics::ordreg(dn, dep = "y_ord_f", covs = "x1", factors = "f1")
  expect_identical(notice_contents(n1), c(
    paste(sum(d$y_ord_f == "Neutral"), "rows were excluded because they have missing values."),
    paste("Category 'Neutral' of 'y_ord_f' has no observations in the estimation sample, so it was left out. The thresholds",
          "are Strongly disagree|Disagree, Disagree|Agree and Agree|Strongly agree.")))
  expect_rows_like_fit(n1, ordreg_fit(dn, "y_ord_f", "x1", "f1"), "empty category")
  dn$x1[dn$y_ord_f == "Agree"] <- NA
  n2 <- raidermetrics::ordreg(dn, dep = "y_ord_f", covs = "x1")
  expect_identical(notice_contents(n2)[2], paste(
    "Categories 'Neutral' and 'Agree' of 'y_ord_f' have no observations in the estimation sample, so they were left out.",
    "The thresholds are Strongly disagree|Disagree and Disagree|Strongly agree."))

  many <- raidermetrics::ordreg(e, dep = "y25", covs = c("x1", "x2"), factors = "f1")
  expect_identical(notice_contents(many), "'y25' has 25 categories. If it is a continuous measure, Linear Regression may be more suitable.")
  cr <- ordreg_cross_data()
  cross <- raidermetrics::ordreg(cr, dep = "y_cross", covs = "x2", vary = "x2")
  fit <- ordreg_fit(cr, "y_cross", vary = "x2")
  shown <- formatC(signif(min(fit$fitted), 2), format = "fg", digits = 2)
  expect_identical(shown, "-0.69")
  expect_identical(notice_contents(cross), paste(
    "503 rows have a negative predicted probability for at least one category (the most negative is -0.69). The",
    "estimates are reported; letting fewer predictors vary across thresholds can avoid this."))
  ign <- raidermetrics::ordreg(e, dep = "y_ord", covs = "x1", cluster = "cluster_id")
  expect_identical(notice_contents(ign),
    "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it.")
  dl <- d
  attr(dl, "jmv-weights") <- dl$w
  dw <- raidermetrics::ordreg(dl, dep = "y_ord", covs = "x1")
  expect_identical(notice_contents(dw), "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(dw$coefs$asDF, raidermetrics::ordreg(d, dep = "y_ord", covs = "x1")$coefs$asDF)
  rob <- raidermetrics::ordreg(e, dep = "y_ord", seType = "robust")
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(rob$modelFit))
  expect_identical(rob$modelFit$getCell(rowNo = 1, "chi2")$value, "")
})

test_that("negative_probabilities: the most negative probability, to 2 significant digits or as a range", {
  real <- ordreg_fit(d, "y_ord", "x1")
  notice_for <- function(n, p) {
    fake <- real
    fake$fitted[1, 1] <- p
    fake$notes <- list(rm_note("negative_probabilities", n = n))
    local_mocked_bindings(ordreg_fit = function(...) fake)
    notice_contents(raidermetrics::ordreg(d, dep = "y_ord", covs = "x1"))
  }
  tail <- "The estimates are reported; letting fewer predictors vary across thresholds can avoid this."
  expect_identical(notice_for(1, -0.004217), paste("1 row has a negative predicted probability for at least one category (-0.0042).", tail))
  expect_identical(notice_for(1, -2e-9), paste("1 row has a negative predicted probability for at least one category (between -0.0001 and 0).", tail))
  expect_identical(notice_for(7, -0.0001), paste("7 rows have a negative predicted probability for at least one category (the most negative is -0.0001).", tail))
  expect_identical(notice_for(7, -0.00009999),
    paste("7 rows have a negative predicted probability for at least one category (the most negative is between -0.0001 and 0).", tail))
  expect_identical(notice_for(12, -0.2134), paste("12 rows have a negative predicted probability for at least one category (the most negative is -0.21).", tail))
})

test_that("the rejection messages, word for word", {
  rej <- function(...) tryCatch({ raidermetrics::ordreg(...); NA_character_ }, error = conditionMessage)
  expect_identical(rej(e, dep = "y2", covs = c("x1", "x2"), factors = "f1"),
    "The dependent variable 'y2' has only two categories in the rows used. Use Binary Regression (Logit/Probit) for an outcome with two categories.")
  expect_identical(rej(e, dep = "y_const", covs = "x1"),
    "The dependent variable 'y_const' takes only one value in the rows used, so the model cannot be estimated.")
  expect_identical(rej(e, dep = "y120", covs = "x1"),
    "'y120' has 120 categories, more than the 100 an ordered model allows here. If it is a continuous measure, use Linear Regression.")
  ec <- e
  ec$ychr <- as.character(e$y_ord_f)
  expect_identical(rej(ec, dep = "ychr", covs = "x1"),
    "The dependent variable 'ychr' must be numeric, or a Nominal or Ordinal variable.")
  expect_identical(rej(e, dep = "y_ord", covs = "x1", weights = "w"), "Probability weights require Robust or Clustered standard errors.")
  expect_identical(rej(e, dep = "y_ord", covs = c("x_ord", "x2"), factors = "f1"), paste(
    "x_ord predicts the outcome perfectly: each category's values of x_ord are all greater than those of the category",
    "below it. Its coefficient would be infinite, so the model cannot be estimated. Remove x_ord from the model."))
  ec$x_ord_neg <- -e$x_ord
  expect_match(rej(ec, dep = "y_ord", covs = "x_ord_neg"),
    "each category's values of x_ord_neg are all less than those of the category below it.", fixed = TRUE)
  expect_identical(rej(e, dep = "y_ord", covs = c("x_quasi", "x2"), factors = "f1"), paste(
    "x_quasi predicts the outcome perfectly except at x_quasi = 25: apart from rows at that value, each category's values",
    "of x_quasi are all greater than those of the category below it. Its coefficient would be infinite, so the model",
    "cannot be estimated. Remove x_quasi, or, if it is a 0/1 indicator whose rows at one of its two values are all in the",
    "lowest or all in the highest category, move it to Factors."))
  ec$x_quasi_neg <- -e$x_quasi
  expect_match(rej(ec, dep = "y_ord", covs = c("x_quasi_neg", "x2")),
    "except at x_quasi_neg = -25: apart from rows at that value, each category's values of x_quasi_neg are all less than", fixed = TRUE)
  expect_identical(rej(e, dep = "y_comb", covs = c("x1", "x2"), factors = "f1"), paste(
    "A combination of the predictors predicts the outcome perfectly for 2000 rows (their predicted probabilities are 0 or",
    "1), so the coefficients would be infinite. Remove one or more of the predictors."))

  # The generalized model's separation messages (O3g wording; thresholds in
  # the plural when there are several)
  sep_x <- paste("x_low predicts the outcome perfectly at threshold 1|2 once it varies across thresholds: at each, it alone",
                 "separates the categories below the threshold from those above it. Its coefficient there would be",
                 "infinite or undefined, so the model cannot be estimated.")
  sep_f <- paste("f_mid (level Edge only) predicts the outcome perfectly at thresholds 1|2, 2|3, 3|4 and 4|5 once f_mid",
                 "varies across thresholds: at each, all of its rows lie on one side of the threshold. Its coefficient",
                 "there would be infinite or undefined, so the model cannot be estimated.")
  expect_identical(rej(e, dep = "y_ord", covs = c("x2", "x_low"), factors = "f1", vary = "x_low"),
                   paste(sep_x, "Remove x_low from Vary across thresholds."))
  expect_identical(rej(e, dep = "y_ord", covs = c("x1", "x2"), factors = "f_mid", vary = "f_mid"),
                   paste(sep_f, "Remove f_mid from Vary across thresholds."))
  expect_identical(rej(e, dep = "y_ord", covs = c("x2", "x_low"), factors = "f_mid", vary = c("x_low", "f_mid")),
                   paste(sep_x, sep_f, "Remove them from Vary across thresholds."))
  expect_identical(rej(e, dep = "y_c2", covs = c("x1", "x2"), factors = "f1", vary = c("x1", "x2")), paste(
    "A combination of the predictors that vary across thresholds predicts the outcome perfectly at threshold 1|2 for 1993",
    "rows (their predicted probabilities are 0 or 1), so the coefficients of x1 and x2 there would be infinite. Remove",
    "one of them from Vary across thresholds."))
  # At two thresholds the count is the number of distinct rows at either:
  # 1993 at 1|2 and 1997 at 4|5, 2000 in all
  e3 <- e
  s3 <- e$x1 + e$x2
  e3$y_c3 <- ifelse(s3 < -2.2, 1, ifelse(s3 > 2.6, 5, pmin(pmax(e$y_ord, 2), 4)))
  err <- tryCatch(ordreg_fit(e3, "y_c3", factors = "f1", vary = c("x1", "x2")), raidermetrics_reject = function(x) x)
  expect_identical(err$code, "separation_vary_combination")
  expect_identical(as.numeric(err$data$n), c(1993, 1997))
  expect_identical(err$data$n_rows, 2000L)
  expect_identical(rej(e3, dep = "y_c3", covs = c("x1", "x2"), factors = "f1", vary = c("x1", "x2")), paste(
    "A combination of the predictors that vary across thresholds predicts the outcome perfectly at thresholds 1|2 and 4|5",
    "for 2000 rows (their predicted probabilities are 0 or 1), so the coefficients of x1 and x2 there would be infinite.",
    "Remove one of them from Vary across thresholds."))

  # Design C: a Vary variable must also be in Covariates or Factors
  expect_identical(rej(e, dep = "y_ord", covs = "x1", vary = "x2"), paste(
    "x2 is in Vary across thresholds but not in Covariates or Factors. Put it in Covariates or Factors as well, or remove",
    "it from Vary across thresholds."))
  expect_identical(rej(e, dep = "y_ord", covs = "x1", vary = c("x2", "f1")), paste(
    "x2 and f1 are in Vary across thresholds but not in Covariates or Factors. Put them in Covariates or Factors as well,",
    "or remove them from Vary across thresholds."))

  # Shared with the other analyses (layer_common.R)
  tiny <- data.frame(y = c(1, 2, 3, 1, 3), x1 = c(1, 5, 2, 4, 3), x2 = c(2, 1, 4, 3, 5), x3 = c(5, 3, 1, 2, 4))
  expect_identical(rej(tiny, dep = "y", covs = c("x1", "x2", "x3")),
    "The model has 5 coefficients but only 5 complete rows, so it cannot be estimated.")
  expect_identical(rej(e, dep = "y_ord", covs = "x1", seType = "cluster", cluster = "one_clust"),
    "Clustered standard errors need at least two clusters in the estimation sample.")
  expect_identical(rej(e, dep = "y_ord", covs = "x1", seType = "cluster"),
    "Clustered standard errors need a cluster variable. Choose one, or choose another type of standard errors.")
  expect_identical(rej(e, dep = "y_ord", covs = c("x1", "y_ord")), "Each variable can appear only once in the model: y_ord.")
  allna <- e
  allna$x1 <- NA_real_
  expect_identical(rej(allna, dep = "y_ord", covs = "x1"),
    "There are no complete rows: every row has a missing value in at least one variable in the model.")

  # Cases no edge dataset reaches: non-convergence, an unknown code
  local_mocked_bindings(ordreg_fit = function(...) rm_reject("not_converged", iterations = 300L, status = "max_iter"))
  expect_identical(rej(e, dep = "y_ord", covs = "x1"), paste(
    "The estimates did not converge after 300 iterations. Check for predictors that nearly predict the outcome perfectly,",
    "or that have very large values; rescaling them can help."))
  local_mocked_bindings(ordreg_fit = function(...) rm_reject("bad_argument", argument = "link"))
  expect_identical(rej(e, dep = "y_ord", covs = "x1"), "The model could not be estimated.")
})

# A fit table's rows in the order of a result table's keys
by_keys <- function(tab, keys) tab[match(keys, tab$key), , drop = FALSE]

test_that("the Vary box: a variable enters from the box it is in, and keeps its place in the user's order", {
  # Covariates x1, x2, x3 with x2 in Vary: the rows are x1, x2 (one per
  # threshold), x3, then the factor, in every table; the values are the
  # fit's by key (ordreg_fit() itself puts x2 after x3)
  n3 <- npo
  n3$x3 <- sin(seq_len(nrow(npo)))
  res <- raidermetrics::ordreg(n3, dep = "y_ord_f", covs = c("x1", "x2", "x3"), factors = "f1", vary = "x2",
                               oddsRatios = TRUE, mem = TRUE, predMargins = TRUE, brant = TRUE)
  fit <- ordreg_fit(n3, "y_ord_f", c("x1", "x3"), "f1", vary = "x2")
  expect_identical(unique(res$coefs$asDF$term), c("x1", "x2", "x3", "f1: Middle income", "f1: High income"))
  expect_identical(res$coefs$asDF$term[1:6], c("x1", "x2", "x2", "x2", "x2", "x3"))
  expect_identical(res$coefs$asDF$threshold[2:5], fit$thresholds$label)
  expect_identical(unique(fit$coefs$label)[1:3], c("x1", "x3", "x2"))
  for (tab in c("oddsRatios", "ame", "mem"))
    expect_identical(unique(res[[tab]]$asDF$term), c("x1", "x2", "x3", "f1: Middle income", "f1: High income"), info = tab)
  expect_identical(res$brantTest$asDF$term, c("Overall", "x1", "x2", "x3", "f1: Middle income", "f1: High income"))
  expect_identical(cols(res$coefs$asDF), fit_cols(by_keys(fit$coefs, keys(res$coefs))))
  expect_identical(cols(res$ame$asDF), fit_cols(by_keys(fit$ame, keys(res$ame))))
  expect_identical(cols(res$mem$asDF), fit_cols(by_keys(fit$mem, keys(res$mem))))
  expect_identical(cols(res$oddsRatios$asDF), fit_cols(by_keys(fit$odds_ratios, keys(res$oddsRatios))))
  # Factors in box order, a Vary factor in its place
  n3$f2 <- factor(ifelse(npo$x1 > 0, "Up", "Down"), levels = c("Down", "Up"))
  rf <- raidermetrics::ordreg(n3, dep = "y_ord_f", covs = "x1", factors = c("f1", "f2"), vary = "f1", predMargins = TRUE)
  expect_identical(unique(rf$coefs$asDF$term), c("x1", "f1: Middle income", "f1: High income", "f2: Up"))
  expect_identical(unique(rf$predMargins$asDF$factor), c("f1", "f2"))
  # A Vary variable last in its box keeps the estimator's order
  res <- raidermetrics::ordreg(npo, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = "x2")
  fit <- ordreg_fit(npo, "y_ord_f", "x1", "f1", vary = "x2")
  expect_identical(keys(res$coefs), fit$coefs$key)
  expect_identical(cols(res$coefs$asDF), fit_cols(fit$coefs))
  # From Factors: a numeric column enters as a factor, every level varying
  res <- raidermetrics::ordreg(e, dep = "y_ord", covs = "x1", factors = "g3", vary = "g3")
  ef <- e
  ef$g3 <- factor(e$g3)
  fit <- ordreg_fit(ef, "y_ord", "x1", vary = "g3")
  expect_identical(keys(res$coefs), fit$coefs$key)
  expect_true(paste0(term_key_fac("g3", "2"), "|thr:1") %in% keys(res$coefs))
  expect_identical(cols(res$coefs$asDF), fit_cols(fit$coefs))
  # Every predictor varying is the fully generalized model
  full <- raidermetrics::ordreg(npo, dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = c("f1", "x2", "x1"))
  ffit <- ordreg_fit(npo, "y_ord_f", vary = c("x2", "x1", "f1"))
  expect_identical(unique(full$coefs$asDF$term), c("x1", "x2", "f1: Middle income", "f1: High income"))
  expect_identical(cols(full$coefs$asDF), fit_cols(by_keys(ffit$coefs, keys(full$coefs))))
})

test_that("syntax mode quotes non-syntactic names, and the call reproduces the results", {
  dep <- "y (ordinal)"
  cov <- paste0("r", intToUtf8(0xe9), "gion score")
  fac <- "group's"
  data <- npo
  names(data)[match(c("y_ord_f", "x1", "f1"), names(data))] <- c(dep, cov, fac)
  for (args in list(list(seType = "oim", cluster = NULL, weights = NULL, link = "logit"),
                    list(seType = "cluster", cluster = "cluster_id", weights = "w", link = "probit"))) {
    options <- ordregOptions$new(dep = dep, covs = c(cov, "x2"), factors = fac, vary = cov, link = args$link,
                                 seType = args$seType, cluster = args$cluster, weights = args$weights, ciWidth = 90,
                                 oddsRatios = TRUE, mem = TRUE, predMargins = TRUE, brant = TRUE)
    analysis <- ordregClass$new(options = options, data = data)
    analysis$run()
    source <- analysis$asSource()
    expect_match(source, "dep = `y (ordinal)`", fixed = TRUE)
    expect_match(source, paste0("covs = vars(\"", cov, "\", x2)"), fixed = TRUE)
    expect_match(source, "factors = `group's`", fixed = TRUE)
    expect_match(source, paste0("vary = `", cov, "`"), fixed = TRUE)
    replayed <- eval(parse(text = source)[[1]], envir = list(data = data), enclos = globalenv())
    for (tab in c("modelFit", "coefs", "thresholds", "oddsRatios", "ame", "mem", "predMargins", "brantTest", "constraints")) {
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
    res <- raidermetrics::ordreg(d, dep = "y_ord_f", ame = on[1], mem = on[2])
    expect_false(res$ame$visible)
    expect_false(res$mem$visible)
    expect_identical(sum(notice_contents(res) == text), 1L)
  }
  off <- raidermetrics::ordreg(d, dep = "y_ord_f", ame = FALSE, mem = FALSE)
  expect_false(off$ame$visible)
  expect_false(text %in% notice_contents(off))
  # With a predictor both tables are shown, with no Notice
  one <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = "x1", ame = TRUE, mem = TRUE)
  expect_true(one$ame$visible)
  expect_true(one$mem$visible)
  expect_false(text %in% notice_contents(one))
})

test_that("no predictors: the coefficients and odds ratios are hidden, with a Notice", {
  # Both tables hold only the predictors (the thresholds have a table of their
  # own), so with none they would have no rows: hidden, with one INFO Notice.
  # The coefficients table has no checkbox, so the Notice is always given; it
  # names the odds ratios when that table would be shown (logit, checkbox on)
  both <- "With no predictors there are no coefficients or odds ratios: the model has only its thresholds."
  coefs <- "With no predictors there are no coefficients: the model has only its thresholds."
  res <- raidermetrics::ordreg(d, dep = "y_ord_f", oddsRatios = TRUE)
  expect_false(res$coefs$visible)
  expect_false(res$oddsRatios$visible)
  expect_true(res$thresholds$visible)
  expect_gt(nrow(res$thresholds$asDF), 0)
  expect_identical(sum(notice_contents(res) == both), 1L)
  expect_false(coefs %in% notice_contents(res))
  for (res in list(raidermetrics::ordreg(d, dep = "y_ord_f"),
                   raidermetrics::ordreg(d, dep = "y_ord_f", oddsRatios = TRUE, link = "probit"))) {
    expect_false(res$coefs$visible)
    expect_false(res$oddsRatios$visible)
    expect_identical(sum(notice_contents(res) == coefs), 1L)
    expect_false(both %in% notice_contents(res))
  }
  # With a predictor neither Notice is given
  one <- raidermetrics::ordreg(d, dep = "y_ord_f", covs = "x1", oddsRatios = TRUE)
  expect_true(one$coefs$visible)
  expect_false(any(c(both, coefs) %in% notice_contents(one)))
})
