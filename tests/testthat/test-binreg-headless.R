# test-binreg-headless.R
#
# Tests 3, 5 and 7 (LOGIT_SPEC.md, Section 5): the jamovi layer of the binary
# regression analysis, R/binreg.b.R, called headless as an R user would call
# raidermetrics::binreg(, eventLevel = NULL). .init() on zero rows; every table under every SE
# type, with and without weights, for both links, equal to binreg_fit()'s
# output exactly; the titles, visibility and footnotes; the syntax-mode round
# trip with non-syntactic names; jamovi's data-level weights; and every
# Notice and rejection message word for word.

d <- read_sim_binary()
chi_sq <- "\u03c7\u00b2"
r_sq <- "R\u00b2"

table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
run_binreg <- function(model, case, ...) {
  se <- sub("pw_", "", case)
  raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), factors = "f1", link = model, seType = se,
                        cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w", ..., eventLevel = NULL)
}
# The six result columns of a table, by row, without row names (asDF names
# its rows by key)
cols6 <- function(df, est = "est") {
  out <- df[c(est, "se", "z", "p", "lower", "upper")]
  rownames(out) <- NULL
  out
}
fit_cols6 <- function(tab) {
  out <- tab[c("estimate", "se", "z", "p", "lower", "upper")]
  names(out) <- c("est", "se", "z", "p", "lower", "upper")
  rownames(out) <- NULL
  out
}

test_that(".init() on zero rows builds the rows and keys binreg_fit() produces", {
  for (w in list(NULL, "w")) {
    for (link in c("logit", "probit")) {
      options <- binregOptions$new(dep = "ybin", covs = c("x1", "x2"), factors = "f1", link = link,
                                   seType = if (is.null(w)) "oim" else "robust", weights = w)
      analysis <- binregClass$new(options = options, data = d[0, , drop = FALSE])
      analysis$init()
      expect_identical(nrow(analysis$data), 0L)
      fit <- binreg_fit(d, "ybin", c("x1", "x2"), "f1", link = link, seType = if (is.null(w)) "oim" else "robust", weights = w)
      res <- analysis$results
      expect_identical(unlist(res$coefs$rowKeys), fit$coefs$key)
      expect_identical(res$coefs$asDF$term, fit$coefs$label)
      expect_identical(unlist(res$oddsRatios$rowKeys), fit$coefs$key)
      expect_identical(unlist(res$ame$rowKeys), fit$ame$key)
      expect_identical(unlist(res$mem$rowKeys), fit$mem$key)
      expect_identical(unlist(res$predMargins$rowKeys), fit$pred_margins$key)
      expect_identical(res$predMargins$asDF$level, fit$pred_margins$level)
      expect_identical(res$modelFit$getColumn("ll")$title, if (is.null(w)) "Log likelihood" else "Log pseudolikelihood")
    }
  }
})

for (model in c("logit", "probit")) {
  for (case in binreg_cases) {
    test_that(paste("headless", model, case, ": every table equals binreg_fit() exactly"), {
      weighted <- startsWith(case, "pw_")
      res <- run_binreg(model, case, oddsRatios = TRUE, mem = TRUE, predMargins = TRUE, classTable = TRUE, auc = TRUE)
      fit <- binreg_main_fit(d, model, case)

      mf <- res$modelFit$asDF
      f <- fit$fit
      expect_identical(mf$n, f$n)
      expect_identical(mf$ll, f$ll)
      expect_identical(mf$r2p, f$r2_p)
      expect_identical(mf$chi2, f$chi2)
      expect_identical(mf$df, f$chi2_df)
      expect_identical(mf$p, f$chi2_p)
      if (weighted) {
        expect_false(res$modelFit$getColumn("aic")$visible)
        expect_false(res$modelFit$getColumn("bic")$visible)
        expect_false(res$modelFit$getColumn("auc")$visible)
      } else {
        expect_identical(mf$aic, f$aic)
        expect_identical(mf$bic, f$bic)
        expect_identical(mf$auc, fit$auc)
        expect_true(res$modelFit$getColumn("auc")$visible)
      }
      expect_identical(res$modelFit$getColumn("nclust")$visible, sub("pw_", "", case) == "cluster")
      if (sub("pw_", "", case) == "cluster") expect_identical(mf$nclust, f$n_clusters)
      expect_identical(res$modelFit$getColumn("chi2")$title, paste(if (case == "oim") "LR" else "Wald", chi_sq))
      expect_identical(res$modelFit$getColumn("ll")$title, if (weighted) "Log pseudolikelihood" else "Log likelihood")

      expect_identical(cols6(res$coefs$asDF), fit_cols6(fit$coefs))
      expect_identical(cols6(res$ame$asDF), fit_cols6(fit$ame))
      expect_identical(cols6(res$mem$asDF), fit_cols6(fit$mem))
      # The predictive margins have no z and p columns
      pm <- res$predMargins$asDF[c("est", "se", "lower", "upper")]
      rownames(pm) <- NULL
      expect_identical(pm, fit_cols6(fit$pred_margins)[c("est", "se", "lower", "upper")])
      expect_identical(names(res$predMargins$asDF), c("factor", "level", "est", "se", "lower", "upper"))
      expect_identical(res$oddsRatios$visible, model == "logit")
      if (model == "logit") expect_identical(cols6(res$oddsRatios$asDF), fit_cols6(fit$odds_ratios))

      cls <- res$classification
      expect_identical(cls$visible, !weighted)
      if (!weighted) {
        cl <- fit$classification
        counts <- cls$classCounts$asDF
        expect_identical(counts$predEvent, c(cl$tp, cl$fp, cl$tp + cl$fp))
        expect_identical(counts$predNonEvent, c(cl$fn, cl$tn, cl$fn + cl$tn))
        expect_identical(counts$total, c(cl$tp + cl$fn, cl$fp + cl$tn, f$n))
        expect_identical(cls$classStats$asDF$pct, c(cl$sensitivity, cl$specificity, cl$ppv, cl$npv, cl$correct))
      }
    })
  }
}

test_that("the default tables, and visibility under the options", {
  res <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL)
  expect_true(res$coefs$visible)
  expect_true(res$ame$visible)
  expect_false(res$oddsRatios$visible)
  expect_false(res$mem$visible)
  expect_false(res$predMargins$visible)
  expect_false(res$classification$visible)
  expect_false(res$modelFit$getColumn("auc")$visible)
  probit <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), link = "probit", oddsRatios = TRUE, eventLevel = NULL)
  expect_false(probit$oddsRatios$visible)
  noci <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), ci = FALSE, eventLevel = NULL)
  expect_false(noci$coefs$getColumn("lower")$visible)
})

test_that("the footnotes, word for word", {
  se_oim <- "Model-based standard errors, from the observed information. z tests and normal-based confidence intervals."
  res <- raidermetrics::binreg(d, dep = "ybin_f", covs = c("x1", "x2"), factors = "f1", oddsRatios = TRUE, mem = TRUE,
                               predMargins = TRUE, classTable = TRUE, eventLevel = NULL)
  expect_identical(table_notes(res$modelFit), c(
    paste0("LR test of the slopes against an intercept-only model, ", chi_sq, " on the number of slopes."),
    paste0("McFadden's pseudo ", r_sq, ", 1 - ll/ll0, where ll0 is the log likelihood of the intercept-only model.")))
  expect_identical(table_notes(res$coefs), c(se_oim, "Event: ybin_f = Yes (the default; choose another level in Event level).",
                                              "Reference level of f1: Low income."))
  expect_identical(table_notes(res$oddsRatios), c(se_oim,
    "The intercept row is the odds of the event when every covariate is 0 and every factor is at its reference level."))
  expect_identical(table_notes(res$ame), c(se_oim, paste(
    "Effects on the probability that ybin_f = Yes. For a covariate, the average derivative; for a factor level,",
    "the average change in probability from the reference level. An effect of 0.05 is 5 percentage points.",
    "Delta-method standard errors.")))
  expect_identical(table_notes(res$mem), c(se_oim,
    "Evaluated at the means of the covariates and at the proportions of each factor level in the sample.",
    paste("Effects on the probability that ybin_f = Yes. For a covariate, the derivative at the means; for a factor",
          "level, the change in probability from the reference level at the means. An effect of 0.05 is 5",
          "percentage points. Delta-method standard errors.")))
  expect_identical(table_notes(res$predMargins), c(se_oim, "The average predicted probability with every row set to the given level."))
  expect_identical(table_notes(res$classification$classCounts), "Classified as the event when the predicted probability is at least 0.5.")

  rob <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), seType = "robust", eventLevel = NULL)
  expect_identical(table_notes(rob$coefs)[1],
    "Robust standard errors, with the small-sample adjustment n/(n - 1). z tests and normal-based confidence intervals.")
  expect_identical(table_notes(rob$coefs)[2], "Event: ybin = 1.")
  expect_identical(table_notes(rob$modelFit)[1],
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."))

  pw <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), seType = "cluster", cluster = "cluster_id",
                              weights = "w", classTable = TRUE, auc = TRUE, eventLevel = NULL)
  expect_identical(table_notes(pw$coefs)[1], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). z tests and normal-based confidence intervals.",
    "Estimates are weighted by w (probability weights)."))
  expect_identical(table_notes(pw$modelFit), c(
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."),
    paste0("McFadden's pseudo ", r_sq, ", 1 - ll/ll0, where ll0 is the log likelihood of the intercept-only model."),
    paste0("Pseudo ", r_sq, " is computed from the pseudo-likelihood."),
    "AIC and BIC are not shown: with probability weights the log likelihood is a pseudo-likelihood, so information criteria are not defined.",
    "The classification table is not shown with probability weights, because it describes the unweighted sample, not the population the weights represent.",
    "AUC is not shown with probability weights, because it describes the unweighted sample, not the population the weights represent.",
    "Sum of weights: 4,636.452."))

  # No factors: Predictive Margins would have no rows, and jamovi shows no
  # footnote on a table with no rows (CONVENTIONS 5), so the table is hidden
  # and the explanation is an INFO Notice, only with its checkbox on
  nofac <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), predMargins = TRUE, eventLevel = NULL)
  expect_false(nofac$predMargins$visible)
  expect_true("There are no factors in the model, so there are no predictive margins." %in% notice_contents(nofac))
  expect_false("There are no factors in the model, so there are no predictive margins." %in% notice_contents(raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), eventLevel = NULL)))
})

test_that("the event level: a factor uses the chosen level, a numeric outcome always uses 1", {
  yes <- raidermetrics::binreg(d, dep = "ybin_f", covs = c("x1", "x2"), eventLevel = NULL)
  no <- raidermetrics::binreg(d, dep = "ybin_f", covs = c("x1", "x2"), eventLevel = "No")
  expect_identical(no$coefs$asDF$est, -yes$coefs$asDF$est)
  expect_identical(table_notes(no$coefs)[2], "Event: ybin_f = No.")
  # A level left over from another variable falls back to the default, with a Notice
  num <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), eventLevel = "No")
  expect_identical(num$coefs$asDF$est, yes$coefs$asDF$est)
  expect_true("'No' is not a level of ybin, so the default event, 1, is used." %in% notice_contents(num))
})

test_that("the default event follows R; a chosen level is used as chosen", {
  event_note <- function(res) grep("^Event: ", table_notes(res$coefs), value = TRUE)
  default_note <- function(dep, event) sprintf("Event: %s = %s (the default; choose another level in Event level).", dep, event)
  db <- d
  ref <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), eventLevel = NULL)
  # A 0/1 variable set to Nominal in jamovi lists its levels by first
  # appearance (here 1, 0); with nothing chosen the event is the larger value
  db$y10 <- factor(as.character(d$ybin), levels = c("1", "0"))
  none <- raidermetrics::binreg(db, dep = "y10", covs = c("x1", "x2"), eventLevel = NULL)
  expect_identical(event_note(none), default_note("y10", "1"))
  expect_identical(none$coefs$asDF$est, ref$coefs$asDF$est)
  # Choosing 0 gives event 0, with no Notice
  zero <- raidermetrics::binreg(db, dep = "y10", covs = c("x1", "x2"), eventLevel = "0")
  expect_identical(event_note(zero), "Event: y10 = 0.")
  expect_identical(zero$coefs$asDF$est, -ref$coefs$asDF$est)
  expect_identical(notice_contents(zero), character(0))
  # Text levels with nothing chosen: the second level as listed
  db$yr <- factor(as.character(d$ybin_f), levels = c("Yes", "No"))
  expect_identical(event_note(raidermetrics::binreg(db, dep = "yr", covs = "x1", eventLevel = NULL)), default_note("yr", "No"))
  expect_identical(event_note(raidermetrics::binreg(db, dep = "ybin_f", covs = "x1", eventLevel = NULL)), default_note("ybin_f", "Yes"))
  # 1/2, listed 2 then 1: event 2
  db$y21 <- factor(as.character(d$ybin + 1), levels = c("2", "1"))
  two <- raidermetrics::binreg(db, dep = "y21", covs = c("x1", "x2"), eventLevel = NULL)
  expect_identical(event_note(two), default_note("y21", "2"))
  expect_identical(two$coefs$asDF$est, ref$coefs$asDF$est)
  # A stale level (chosen for ybin_f, now ybin) falls back to the default
  stale <- raidermetrics::binreg(db, dep = "ybin", covs = c("x1", "x2"), eventLevel = "No")
  expect_identical(stale$coefs$asDF$est, ref$coefs$asDF$est)
  expect_identical(notice_contents(stale), "'No' is not a level of ybin, so the default event, 1, is used.")
  stale_f <- raidermetrics::binreg(db, dep = "y10", covs = c("x1", "x2"), eventLevel = "No")
  expect_identical(event_note(stale_f), default_note("y10", "1"))
  expect_identical(notice_contents(stale_f), "'No' is not a level of y10, so the default event, 1, is used.")
})

test_that("syntax mode quotes non-syntactic names, and the call reproduces the results", {
  dep <- "event (Y/N)"
  cov <- paste0("r", intToUtf8(0xe9), "gion score")
  fac <- "group's"
  data <- d
  names(data)[match(c("ybin_f", "x1", "f1"), names(data))] <- c(dep, cov, fac)
  # The box at None (eventLevel NULL) and a chosen level: binreg() has no
  # default for eventLevel, so the call always names it
  for (args in list(list(seType = "oim", cluster = NULL, weights = NULL, link = "logit", event = "No"),
                    list(seType = "cluster", cluster = "cluster_id", weights = "w", link = "probit", event = "No"),
                    list(seType = "oim", cluster = NULL, weights = NULL, link = "logit", event = NULL))) {
    options <- binregOptions$new(dep = dep, eventLevel = args$event, covs = c(cov, "x2"), factors = fac, link = args$link,
                                 seType = args$seType, cluster = args$cluster, weights = args$weights,
                                 mem = TRUE, predMargins = TRUE)
    analysis <- binregClass$new(options = options, data = data)
    analysis$run()
    source <- analysis$asSource()
    expect_match(source, "dep = `event (Y/N)`", fixed = TRUE)
    expect_match(source, paste0("covs = vars(\"", cov, "\", x2)"), fixed = TRUE)
    expect_match(source, "factors = `group's`", fixed = TRUE)
    expect_match(source, if (is.null(args$event)) "eventLevel = NULL" else "eventLevel = \"No\"", fixed = TRUE)
    replayed <- eval(parse(text = source)[[1]], envir = list(data = data), enclos = globalenv())
    for (tab in c("modelFit", "coefs", "ame", "mem", "predMargins")) {
      expect_identical(replayed[[tab]]$asDF, analysis$results[[tab]]$asDF, info = tab)
    }
  }
})

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  dl <- d
  attr(dl, "jmv-weights") <- dl$w
  res <- raidermetrics::binreg(dl, dep = "ybin", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL)
  plain <- raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL)
  expect_identical(notice_contents(res), "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(res$coefs$asDF, plain$coefs$asDF)
  expect_length(notice_contents(plain), 0)
})

test_that("the Notices, word for word", {
  e <- binreg_edge_data(d)
  dm <- e
  dm$x1[1:3] <- NA
  dm$w[4:6] <- 0
  dm$w[7] <- -1
  res <- raidermetrics::binreg(dm, dep = "ybin", covs = c("x1", "x2", "x3"), factors = "fa", seType = "cluster",
                               cluster = "g5", weights = "w", eventLevel = NULL)
  expect_identical(notice_contents(res), c(
    "3 rows were excluded because they have missing values.",
    "1 row was excluded because its probability weight is negative.",
    "3 rows were excluded because their probability weights are zero.",
    paste0("fa = Events only predicts the outcome perfectly: all ", sum(e$fa[8:2000] == "Events only" & !is.na(dm$x1[8:2000])),
           " of its rows have the event. The level and its rows were left out."),
    "Omitted because of perfect collinearity with earlier terms: x3.",
    "There are only 5 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution."))
  expect_true(paste0("The Wald test is not available: with 5 clusters the clustered variance matrix has rank 4, ",
                     "less than the 5 coefficients, so the slopes cannot be tested jointly.") %in% table_notes(res$modelFit))
  key <- raidermetrics:::term_key_fac("fa", "Events only")
  expect_identical(res$coefs$asDF$est[unlist(res$coefs$rowKeys) == key], "omitted")

  g <- raidermetrics::binreg(e, dep = "ybin", covs = c("x1", "x2"), factors = "fg", seType = "oim", cluster = "cluster_id", eventLevel = NULL)
  expect_identical(notice_contents(g), c(
    "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it.",
    paste0("fg = Non-events only predicts the outcome perfectly: none of its ", sum(e$fg == "Non-events only"),
           " rows has the event. The level and its rows were left out.")))

  h <- raidermetrics::binreg(e, dep = "ybin", covs = c("x1", "x2"), factors = "fh1", eventLevel = NULL)
  expect_identical(notice_contents(h)[2],
    "The first level of fh1 was left out because it predicts the outcome perfectly, so Low income is the reference level.")

  da <- d
  da$f1 <- factor(as.character(d$f1), levels = c("None", levels(d$f1), "Unused"))
  ab <- raidermetrics::binreg(da, dep = "ybin", covs = "x1", factors = "f1", eventLevel = NULL)
  expect_identical(notice_contents(ab), c(
    "Levels of f1 with no observations in the estimation sample are shown as omitted: None, Unused.",
    "The first level of f1 has no observations in the estimation sample, so Low income is the reference level."))
  one <- raidermetrics::binreg(d[d$f1 == "Low income", ], dep = "ybin", covs = "x1", factors = "f1", eventLevel = NULL)
  expect_true("f1 has only one level in the estimation sample, so it adds no coefficients." %in% notice_contents(one))

  j <- raidermetrics::binreg(d, dep = "ybin", eventLevel = NULL)
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(j$modelFit))
  # Blank cells are sent as "" (an empty cell in jamovi), with the footnote above
  expect_identical(j$modelFit$getCell(rowNo = 1, "p")$value, "")
  rob <- raidermetrics::binreg(d, dep = "ybin", seType = "robust", eventLevel = NULL)
  expect_true("With no predictors there is no slope coefficient to test." %in% table_notes(rob$modelFit))
  expect_identical(rob$modelFit$getCell(rowNo = 1, "chi2")$value, "")
  expect_identical(rob$modelFit$getCell(rowNo = 1, "p")$value, "")
})

test_that("the rejection messages, word for word", {
  e <- binreg_edge_data(d)
  expect_error(raidermetrics::binreg(e, dep = "f1", covs = "x1", eventLevel = NULL), paste(
    "The dependent variable 'f1' must be coded 0 and 1, or have exactly two levels. It has the values Low income,",
    "Middle income, High income."), fixed = TRUE)
  e$y4 <- e$ybin + 2 * (e$x1 > 0) + 3 * (e$x2 > 1)
  expect_error(raidermetrics::binreg(e, dep = "y4", covs = "x1", eventLevel = NULL), "It has the values 0, 1, 2, ....", fixed = TRUE)
  # The Nominal hint appears only for a numeric outcome with exactly two values
  for (dep in c("f1", "y4")) {
    msg <- tryCatch(raidermetrics::binreg(e, dep = dep, covs = "x1", eventLevel = NULL), error = conditionMessage)
    expect_false(grepl("Nominal", msg, fixed = TRUE), info = dep)
  }
  expect_error(raidermetrics::binreg(e, dep = "y12", covs = "x1", eventLevel = NULL), paste(
    "The dependent variable 'y12' must be coded 0 and 1, or have exactly two levels. It has the values 1, 2.",
    "It has two values, so set its measure type to Nominal and choose the event level."), fixed = TRUE)
  # Following the hint: y12 as Nominal (a factor with levels 1 and 2) has event 2 and the fit of ybin
  e$y12n <- factor(e$y12)
  nominal <- raidermetrics::binreg(e, dep = "y12n", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL)
  expect_identical(nominal$coefs$asDF$est, raidermetrics::binreg(d, dep = "ybin", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL)$coefs$asDF$est)
  expect_true("Event: y12n = 2 (the default; choose another level in Event level)." %in% table_notes(nominal$coefs))
  expect_error(raidermetrics::binreg(e, dep = "yconst", covs = "x1", eventLevel = NULL),
               "The dependent variable 'yconst' takes only one value in the rows used, so the model cannot be estimated.", fixed = TRUE)
  # In the jamovi layer a level that is not a level of the outcome falls
  # back to the default (binreg_fit() itself rejects it: test-binreg-misc.R)
  maybe <- raidermetrics::binreg(d, dep = "ybin_f", eventLevel = "Maybe", covs = "x1")
  expect_true("'Maybe' is not a level of ybin_f, so the default event, Yes, is used." %in% notice_contents(maybe))
  expect_error(raidermetrics::binreg(d, dep = "ybin", covs = "x1", weights = "w", eventLevel = NULL),
               "Probability weights require Robust or Clustered standard errors.", fixed = TRUE)
  expect_error(raidermetrics::binreg(e, dep = "ycomb", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL),
               "A combination of the predictors predicts the outcome perfectly for 2000 rows (their predicted probabilities are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors.",
               fixed = TRUE)
  set.seed(1)
  e$xsep <- e$ybin + 0.5 * stats::runif(nrow(e))
  v <- format(max(e$xsep[e$ybin == 0]), digits = 7)
  expect_error(raidermetrics::binreg(e, dep = "ybin", covs = c("x1", "xsep"), eventLevel = NULL), paste0(
    "xsep predicts the outcome perfectly: the event occurs exactly when xsep is greater than ", v,
    ". Its coefficient would be infinite, so the model cannot be estimated. Remove xsep from the model."), fixed = TRUE)
  e$xneg <- -e$xsep
  vn <- format(min(e$xneg[e$ybin == 0]), digits = 7)
  expect_error(raidermetrics::binreg(e, dep = "ybin", covs = "xneg", eventLevel = NULL),
               paste0("the event occurs exactly when xneg is less than ", vn, "."), fixed = TRUE)
  e$xd <- as.numeric(e$ybin == 1 & e$x1 > 1)
  expect_error(raidermetrics::binreg(e, dep = "ybin", covs = c("x1", "xd"), eventLevel = NULL), paste(
    "xd predicts the outcome perfectly except at xd = 0: every row above that value has the event and every row below it",
    "does not. Its coefficient would be infinite, so the model cannot be estimated. Remove xd, or, if it is a 0/1",
    "indicator, move it to Factors."), fixed = TRUE)
  e$xdn <- -e$xd
  expect_error(raidermetrics::binreg(e, dep = "ybin", covs = c("x1", "xdn"), eventLevel = NULL),
               "every row below that value has the event and every row above it does not.", fixed = TRUE)

  # not_converged cannot be reached from binreg() (maxIter is fixed at 300),
  # so its message is checked through the layer's mapping
  analysis <- binregClass$new(options = binregOptions$new(dep = "ybin", covs = "x1"), data = d)
  reject <- analysis$.__enclos_env__$private$.reject
  cond <- list(code = "not_converged", data = list(iterations = 300L, status = "max_iter"))
  expect_error(reject(cond, d$ybin, "ybin"), paste(
    "The estimates did not converge after 300 iterations. Check for predictors that nearly predict the outcome",
    "perfectly, or that have very large values; rescaling them can help."), fixed = TRUE)
  expect_error(reject(list(code = "too_few_clusters", data = list()), d$ybin, "ybin"),
               "Clustered standard errors need at least two clusters in the estimation sample.", fixed = TRUE)
})

test_that("no predictors: the marginal-effects tables are hidden, with one Notice", {
  # No predictors: the two marginal-effects tables would have no rows, and jamovi
  # shows no footnote on a table with no rows (CONVENTIONS 5), so both are
  # hidden, with one INFO Notice when either checkbox is on
  text <- "With no predictors there are no marginal effects."
  for (on in list(c(TRUE, TRUE), c(TRUE, FALSE), c(FALSE, TRUE))) {
    res <- raidermetrics::binreg(d, dep = "ybin", ame = on[1], mem = on[2], eventLevel = NULL)
    expect_false(res$ame$visible)
    expect_false(res$mem$visible)
    expect_identical(sum(notice_contents(res) == text), 1L)
  }
  off <- raidermetrics::binreg(d, dep = "ybin", ame = FALSE, mem = FALSE, eventLevel = NULL)
  expect_false(off$ame$visible)
  expect_false(text %in% notice_contents(off))
  # With a predictor both tables are shown, with no Notice
  one <- raidermetrics::binreg(d, dep = "ybin", covs = "x1", ame = TRUE, mem = TRUE, eventLevel = NULL)
  expect_true(one$ame$visible)
  expect_true(one$mem$visible)
  expect_false(text %in% notice_contents(one))
})
