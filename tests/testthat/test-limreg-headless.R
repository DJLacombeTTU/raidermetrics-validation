# test-limreg-headless.R
#
# The jamovi layer of the Tobit and truncated regression analyses,
# R/tobitreg.b.R and R/truncatedreg.b.R over R/limreg_layer.R, called headless
# as an R user would call raidermetrics::tobitreg() and
# raidermetrics::truncatedreg() (TOBIT_SPEC.md, Section 5): test 7, .init() on
# zero rows against limreg_fit()'s keys; test 3, every table under both models
# and the grid's cases, equal to limreg_fit()'s output exactly, with the
# titles and visibility, the defaults, LR and Wald, the hidden AIC and BIC
# under weights, one marginal-effects table per ticked statistic and the
# comparison table (the owner, T3 approval), the footnotes, Notices and
# rejection messages word for word, and the syntax-mode round trip; and test
# 10, jamovi's data-level weights. The R equivalent block (test 9) is tested
# by test-limreg-r-equivalent.R.

dt <- read_sim_tobit()
dr <- read_sim_truncated()
sig <- "\u03c3"
chi_sq <- "\u03c7\u00b2"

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
lim_args <- function(model, case) {
  lim <- lim_case_limits(model, case)
  list(lowerOn = !is.null(lim$lower), lower = if (is.null(lim$lower)) 0 else lim$lower,
       upperOn = !is.null(lim$upper), upper = if (is.null(lim$upper)) 1 else lim$upper)
}
run_lim <- function(model, case, data = NULL, ...) {
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  if (is.null(data)) {
    data <- if (model == "tobit") dt else dr
    if (model == "truncated" && startsWith(case, "two")) data <- data[data$assets_k < 700, ]
  }
  fun <- if (model == "tobit") raidermetrics::tobitreg else raidermetrics::truncatedreg
  do.call(fun, c(list(data, dep = if (model == "tobit") "contrib_pct" else "assets_k", covs = c("x1", "x2"), factors = "f1",
                      seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (grepl("_pw_", case)) "w"),
                 lim_args(model, case), list(...)))
}
reject_message <- function(fun, ...) tryCatch({ fun(...); NA_character_ }, error = conditionMessage)
me_options <- function(model) if (model == "tobit") c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr") else
  c(xb = "meXb", e = "meE", pr = "mePr")

# ---- Test 7: .init() on zero rows ---------------------------------------------

test_that(".init() on zero rows builds the rows and keys limreg_fit() produces, both analyses", {
  for (model in c("tobit", "truncated")) {
    for (w in list(NULL, "w")) {
      d <- if (model == "tobit") dt else dr
      dep <- if (model == "tobit") "contrib_pct" else "assets_k"
      opts <- c(list(dep = dep, covs = c("x1", "x2"), factors = "f1", weights = w, seType = if (is.null(w)) "oim" else "robust"),
                lim_args(model, if (model == "tobit") "two_oim" else "lower_oim"))
      analysis <- if (model == "tobit") tobitregClass$new(options = do.call(tobitregOptions$new, opts), data = d[0, , drop = FALSE])
                  else truncatedregClass$new(options = do.call(truncatedregOptions$new, opts), data = d[0, , drop = FALSE])
      analysis$init()
      label <- paste(model, if (is.null(w)) "unweighted" else "weighted")
      expect_identical(nrow(analysis$data), 0L)
      fit <- limreg_main_fit <- lim_main_fit(d, model, if (model == "tobit") "two_oim" else "lower_oim")
      res <- analysis$results
      expect_identical(keys(res$coefs), fit$coefs$key, info = label)
      expect_identical(res$coefs$asDF$term, fit$coefs$label, info = label)
      for (o in me_options(model)) expect_identical(keys(res[[o]]), fit$coefs$key[-1], info = label)
      expect_identical(keys(res$meCompare), fit$coefs$key[-1], info = label)
      if (model == "tobit") {
        expect_identical(keys(res$censSummary), c("left", "uncensored", "right"), info = label)
        expect_identical(res$censSummary$getColumn("wpct")$visible, !is.null(w), info = label)
      } else {
        expect_identical(keys(res$outcomeSummary), c("rows", if (!is.null(w)) "weighted"), info = label)
        expect_identical(res$outcomeSummary$getColumn("sample")$visible, !is.null(w), info = label)
      }
      expect_identical(res$modelFit$getColumn("aic")$visible, is.null(w), info = label)
      expect_identical(res$scale$asDF$param, c(paste("ln", sig), sig), info = label)
      # the default: no statistic ticked, so no comparison table
      expect_false(res$meCompare$visible, info = label)
    }
  }
})

test_that(".init(): the marginal-effects titles name the statistic, and the comparison needs two statistics", {
  a <- tobitregClass$new(options = tobitregOptions$new(dep = "contrib_pct", covs = "x1", lowerOn = TRUE, lower = 0, upperOn = TRUE,
                                                       upper = 15, meE = TRUE), data = dt[0, ])
  a$init()
  r <- a$results
  expect_identical(r$meXb$title, "Marginal Effects on the Latent Mean, E(contrib_pct*)")
  expect_identical(r$meYstar$title, "Marginal Effects on the Observed Mean, E(contrib_pct)")
  expect_identical(r$meE$title, "Marginal Effects on the Mean Between the Limits, E(contrib_pct | 0 < contrib_pct < 15)")
  expect_identical(r$mePr$title, "Marginal Effects on the Probability Between the Limits, Pr(0 < contrib_pct < 15)")
  expect_false(r$meCompare$visible)
  b <- tobitregClass$new(options = tobitregOptions$new(dep = "contrib_pct", covs = "x1", lowerOn = FALSE, upperOn = TRUE, upper = 15,
                                                       meE = TRUE, mePr = TRUE), data = dt[0, ])
  b$init()
  expect_identical(b$results$mePr$title, "Marginal Effects on the Probability Between the Limits, Pr(contrib_pct < 15)")
  expect_true(b$results$meCompare$visible)
  t <- truncatedregClass$new(options = truncatedregOptions$new(dep = "assets_k", covs = "x1", lower = 250), data = dr[0, ])
  t$init()
  expect_identical(t$results$meE$title, "Marginal Effects on the Mean in the Truncated Population, E(assets_k | assets_k > 250)")
  expect_identical(t$results$mePr$title, "Marginal Effects on the Probability of Being in the Sample, Pr(assets_k* > 250)")
})

# ---- Test 3: the tables against limreg_fit() ------------------------------------

grid <- list(tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
             truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster", "two_oim", "two_robust"))
for (model in names(grid)) {
  for (cs in grid[[model]]) {
    test_that(paste(model, cs, ": every table equals limreg_fit()'s output"), {
      d <- if (model == "tobit") dt else dr
      fit <- lim_main_fit(d, model, cs)
      opts <- me_options(model)
      for (type in c("ame", "mem")) {
        res <- do.call(run_lim, c(list(model, cs, meType = type), as.list(setNames(rep(TRUE, length(opts)), opts))))
        f <- fit$fit
        mf <- res$modelFit$asDF
        expect_identical(mf$n, f$n)
        expect_identical(mf$ll, f$ll)
        expect_identical(mf$chi2, f$chi2)
        expect_identical(mf$df, as.integer(f$chi2_df))
        expect_identical(mf$p, f$chi2_p)
        weighted <- grepl("_pw_", cs)
        if (!weighted) expect_identical(c(mf$aic, mf$bic), c(f$aic, f$bic))
        expect_identical(res$modelFit$getColumn("aic")$visible, !weighted)
        expect_identical(res$modelFit$getColumn("chi2")$title, if (grepl("oim", cs)) paste("LR", chi_sq) else paste("Wald", chi_sq))
        expect_identical(res$modelFit$getColumn("ll")$title, if (weighted) "Log pseudolikelihood" else "Log likelihood")
        expect_equal(cols6(res$coefs$asDF), fit_cols6(fit$coefs), tolerance = 0)
        sc <- res$scale$asDF
        expect_identical(sc$est, fit$scale$estimate)
        expect_identical(sc$se, fit$scale$se)
        expect_identical(c(sc$lower, sc$upper), c(fit$scale$lower, fit$scale$upper))
        for (s in names(opts)) {
          expect_true(res[[opts[[s]]]]$visible)
          expect_equal(cols6(res[[opts[[s]]]]$asDF), fit_cols6(fit$margins[[s]][[type]]), tolerance = 0)
          expect_identical(res$meCompare$asDF[[s]], fit$margins[[s]][[type]]$estimate)
        }
        expect_true(res$meCompare$visible)
        if (model == "tobit") {
          cs_df <- res$censSummary$asDF
          expect_identical(cs_df$n, fit$summary$n)
          expect_identical(cs_df$pct, fit$summary$percent)
          if (weighted) expect_identical(cs_df$wpct, fit$summary$w_percent)
        } else {
          os <- res$outcomeSummary$asDF
          expect_identical(c(os$n[1], os$mean[1], os$sd[1], os$min[1], os$max[1]),
                           c(fit$summary$n, fit$summary$mean, fit$summary$sd, fit$summary$min, fit$summary$max))
          if (weighted) expect_identical(c(os$mean[2], os$sd[2]), c(fit$summary$w_mean, fit$summary$w_sd))
        }
      }
    })
  }
}

test_that("the defaults: model-based SEs, the lower limit on at 0, the upper off, no statistic ticked", {
  res <- raidermetrics::tobitreg(dt, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1")
  fit <- limreg_fit(dt, "contrib_pct", c("x1", "x2"), "f1", "tobit", lower = 0)
  expect_equal(cols6(res$coefs$asDF), fit_cols6(fit$coefs), tolerance = 0)
  expect_identical(keys(res$censSummary), c("left", "uncensored"))
  expect_identical(res$censSummary$asDF$group, c("At or below 0 (left-censored)", "Between the limits (uncensored)"))
  for (o in me_options("tobit")) expect_false(res[[o]]$visible)
  expect_false(res$meCompare$visible)
  # an unticked statistic is not computed: its table stays empty
  expect_true(all(is.na(res$meYstar$asDF$est)))
  one <- raidermetrics::tobitreg(dt, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", meE = TRUE)
  expect_true(one$meE$visible)
  expect_false(one$meCompare$visible)
  expect_true(all(is.na(one$mePr$asDF$est)))
  expect_identical(one$meE$asDF$est, fit$margins$e$ame$estimate)
  rt <- raidermetrics::truncatedreg(dr, dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lower = 250)
  expect_identical(keys(rt$outcomeSummary), "rows")
  expect_false(rt$outcomeSummary$getColumn("sample")$visible)
})

test_that("the footnotes, word for word", {
  r <- run_lim("tobit", "two_oim", meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE)
  expect_identical(table_notes(r$modelFit), c(
    paste0("Likelihood-ratio test of the slopes against the model with the intercept only, ", sig, " estimated again."),
    paste0("AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients and ", sig, ".")))
  expect_identical(table_notes(r$censSummary),
                   "A value at a limit is treated as censored there: the latent value could be anywhere at or beyond the limit.")
  oim <- paste0("Model-based standard errors, from the observed information of the coefficients and ln ", sig,
                " together. They assume that the model holds: e normal with a constant variance. z tests and normal-based confidence intervals.")
  expect_identical(table_notes(r$coefs), c(
    paste0("contrib_pct* = xb + e, with e normal, mean 0 and standard deviation ", sig, ". contrib_pct = 0 when contrib_pct* \u2264 0, ",
           "15 when contrib_pct* \u2265 15, and contrib_pct* otherwise. The coefficients are effects on the latent contrib_pct*; ",
           "Marginal Effects gives the effects on contrib_pct itself."),
    oim, "Reference level of f1: Low income."))
  expect_identical(table_notes(r$scale), c(oim, paste0(sig, " is the standard deviation of e in the latent model. Its standard error is by the delta method, and its interval is exp() of ln ", sig, "'s.")))
  ame <- "The average over the rows of each covariate's derivative and each factor level's change from the reference level, with delta-method standard errors and z tests."
  expect_identical(table_notes(r$meXb), c(oim, ame, "E(contrib_pct*) = xb, so these equal the coefficients."))
  expect_identical(table_notes(r$meYstar), c(oim, ame, "E(contrib_pct), with censored values counted at their limits."))
  expect_identical(table_notes(r$meE), c(oim, ame, "E(contrib_pct | 0 < contrib_pct < 15), the mean among the uncensored."))
  expect_identical(table_notes(r$mePr), c(oim, ame, "Pr(0 < contrib_pct < 15), the chance of being uncensored."))
  expect_identical(table_notes(r$meCompare), c(paste(
    "One coefficient, several effects: each column answers a different question about the same model. The latent mean",
    "moves one for one with the coefficient; the other effects respond less, because only part of the distribution lies",
    "between the limits, and each is in its own units. The standard errors and tests are in each statistic's table."),
    "Average marginal effects."))
  m <- run_lim("tobit", "lower_oim", meXb = TRUE, meType = "mem")
  expect_identical(table_notes(m$meXb)[2], paste(
    "The value at the means of the covariates and the proportions of each factor level of each covariate's derivative and",
    "each factor level's change from the reference level, with delta-method standard errors and z tests."))
  expect_identical(table_notes(m$coefs)[1], paste0(
    "contrib_pct* = xb + e, with e normal, mean 0 and standard deviation ", sig, ". contrib_pct = 0 when contrib_pct* \u2264 0, ",
    "and contrib_pct* otherwise. The coefficients are effects on the latent contrib_pct*; Marginal Effects gives the effects on contrib_pct itself."))
  u <- run_lim("tobit", "upper_oim")
  expect_identical(table_notes(u$coefs)[1], paste0(
    "contrib_pct* = xb + e, with e normal, mean 0 and standard deviation ", sig, ". contrib_pct = 15 when contrib_pct* \u2265 15, ",
    "and contrib_pct* otherwise. The coefficients are effects on the latent contrib_pct*; Marginal Effects gives the effects on contrib_pct itself."))
  w <- run_lim("tobit", "two_pw_cluster")
  expect_identical(table_notes(w$modelFit), c(
    paste0("Wald test of the slopes using the selected standard errors, ", chi_sq, " on the number of slopes."),
    "With probability weights the log likelihood is a log pseudolikelihood: it is not a true likelihood.",
    "AIC and BIC are not shown with probability weights: they need a true likelihood.",
    "With few clusters, or clusters of very different sizes, the clustered test can reject too often even when the hypothesis is true. Treat a p-value close to the cutoff with caution.",
    "Sum of weights: 4,636.452."))
  expect_identical(table_notes(w$censSummary)[2], "Weighted % weights each row by w (probability weights).")
  expect_identical(table_notes(w$coefs)[2], paste(
    "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). They allow correlation within clusters but",
    "assume independent clusters, and, like robust standard errors, they do not correct the estimates if the normal model fails.",
    "z tests and normal-based confidence intervals. Estimates are weighted by w (probability weights)."))
  rb <- run_lim("tobit", "two_robust")
  expect_identical(table_notes(rb$coefs)[2], paste(
    "Robust standard errors, with the small-sample adjustment n/(n - 1). They do not need the variance to be right, but the",
    "estimates themselves need the normal model with a constant variance: if it fails, the coefficients are biased whichever",
    "standard errors are chosen. They assume independent observations; for grouped observations choose Clustered. z tests and",
    "normal-based confidence intervals."))
  t <- run_lim("truncated", "lower_pw_robust", meXb = TRUE, meE = TRUE, mePr = TRUE)
  expect_identical(table_notes(t$outcomeSummary), c(
    "The sample holds only units with assets_k > 250 (no upper limit): units below the limit are not in the data.",
    "The Weighted row weights each row by w (probability weights); N, Minimum and Maximum are not weighted."))
  expect_identical(table_notes(t$coefs)[1], paste0(
    "assets_k* = xb + e, with e normal, mean 0 and standard deviation ", sig, ", in the whole population; a unit is in the sample ",
    "only if assets_k* > 250. The coefficients are effects on assets_k* in the whole population."))
  expect_identical(table_notes(t$meE)[3], "E(assets_k | assets_k > 250), the mean among units like those sampled.")
  expect_identical(table_notes(t$mePr)[3], "Pr(assets_k* > 250), the chance that a unit is in the sample.")
  expect_identical(table_notes(t$meCompare)[1], paste(
    "One coefficient, several effects: each column answers a different question about the same model. The latent mean",
    "moves one for one with the coefficient; the other effects respond less, because the sample holds only part of the",
    "distribution, and each is in its own units. The standard errors and tests are in each statistic's table."))
  t2 <- run_lim("truncated", "two_oim")
  expect_identical(table_notes(t2$outcomeSummary),
                   "The sample holds only units with 250 < assets_k < 700: units outside the limits are not in the data.")
})

test_that("the rejection messages, word for word", {
  e <- read_lim_edge()
  de <- lim_edge_tobit()
  dre <- lim_edge_truncated(e)
  tob <- raidermetrics::tobitreg
  tru <- raidermetrics::truncatedreg
  expect_identical(reject_message(tob, dt, dep = "contrib_pct", lowerOn = FALSE),
    "Set a lower limit, an upper limit or both. Without a limit nothing is censored, and the model is linear regression.")
  expect_identical(reject_message(tru, dr, dep = "assets_k", lowerOn = FALSE),
    "Set a lower truncation limit, an upper one or both. Without a limit the model is linear regression.")
  expect_identical(reject_message(tob, dt, dep = "contrib_pct", lower = 15, upperOn = TRUE, upper = 0),
    "The lower limit (15) must be below the upper limit (0).")
  expect_identical(reject_message(tob, dt, dep = "contrib_pct", lower = 1, upperOn = TRUE, upper = 15),
    "677 values of 'contrib_pct' are below the lower limit 1 (the smallest is 0). In censored data a value beyond a limit is recorded at the limit, so check the limit.")
  expect_identical(reject_message(tob, de, dep = "y_allc", covs = "x1"),
    "Every observation of 'y_allc' is at a censoring limit, so the model cannot be estimated: no value between the limits is observed.")
  expect_identical(reject_message(tob, de, dep = "c", covs = c("xc", "x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15),
    "xc predicts censoring of 'c' perfectly: every uncensored row has xc = 0, and all 583 rows with xc above 0 are at the lower limit. Its coefficient would be infinite, so the model cannot be estimated. Remove xc from the model.")
  expect_identical(reject_message(tob, de, dep = "c", covs = c("xa", "xb", "x2"), factors = "f1", upperOn = TRUE, upper = 15),
    "A combination of xa and xb is the same for every uncensored row and moves 583 censored rows toward their limits only, so the coefficients would be infinite. Remove one or more of these predictors.")
  expect_identical(reject_message(tob, de, dep = "y_pf", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15),
    paste0("The values of 'y_pf' between the limits are an exact linear function of the predictors, so ", sig, " would be 0 and the model cannot be estimated."))
  expect_identical(reject_message(tru, dre, dep = "a", covs = "x1", lower = 300),
    "380 observations have values of 'a' at or beyond a truncation limit (380 at or below 300). A truncated sample cannot contain them. If those values were recorded at the limit, the data are censored: use Tobit Regression.")
  expect_identical(reject_message(tru, dre, dep = "y_at", covs = "x1", lower = 250),
    "1 observation has a value of 'y_at' at or beyond a truncation limit (1 at or below 250). A truncated sample cannot contain them. If those values were recorded at the limit, the data are censored: use Tobit Regression.")
  expect_identical(reject_message(tru, dre, dep = "t_ln", covs = c("x1", "x2"), factors = "f1", lower = 250),
    paste0("The values of 't_ln' are more spread out than a truncated normal distribution allows, so the likelihood has no maximum (", sig, " grows without bound) and the model cannot be estimated."))
  expect_identical(reject_message(tob, dt, dep = "contrib_pct", weights = "w"),
    "Probability weights require Robust or Clustered standard errors.")
  # information_singular: replication 301 of T3's calibration (test-limreg-edge.R)
  b <- read_sim_pw()
  X <- cbind(1, b$x1, b$x2, b$f1 == levels(b$f1)[2], b$f1 == levels(b$f1)[3])
  xb <- drop(X %*% c(0.3, 0.5, -0.4, 0.3, 0.6))
  cut <- stats::uniroot(function(cc) mean(stats::pnorm(cc - xb, lower.tail = FALSE)) - 0.05, c(-10, 10), tol = 1e-12)$root
  set.seed(48361027 + 1000 * 8 + 301)
  ys <- xb[1:500] + stats::rnorm(500)
  kp <- ys > cut
  d301 <- data.frame(y = ys[kp], x1 = b$x1[1:500][kp], x2 = b$x2[1:500][kp], f1 = b$f1[1:500][kp])
  expect_identical(reject_message(tru, d301, dep = "y", covs = c("x1", "x2"), factors = "f1", lower = cut),
    "The maximum exists, but its standard errors cannot be computed: the information matrix is singular at the estimate.")
  # maximum_near_boundary: test-limreg-edge.R's sample of design 10, replication 841
  xt <- stats::uniroot(function(cc) mean(stats::pt(cc - xb, 3, lower.tail = FALSE)) - 0.20, c(-30, 30), tol = 1e-12)$root
  set.seed(51061027 + 9000 + 841)
  yt <- xb[1:500] + stats::rt(500, 3)
  kt <- yt > xt
  d841 <- data.frame(y = yt[kt], x1 = b$x1[1:500][kt], x2 = b$x2[1:500][kt], f1 = b$f1[1:500][kt])
  fit841 <- tryCatch(limreg_fit(d841, "y", c("x1", "x2"), "f1", "truncated", lower = xt), raidermetrics_reject = function(e) e)
  expect_identical(fit841$code, "maximum_near_boundary")
  expect_identical(reject_message(tru, d841, dep = "y", covs = c("x1", "x2"), factors = "f1", lower = xt), paste0(
    "The likelihood has a maximum, but it lies close to the boundary ", sig, " \u2192 \u221e (", sig, " about ",
    round(fit841$data$ratio), " times the standard deviation of 'y'), and the estimates did not converge to the required precision after ",
    fit841$data$iterations, " iterations. The values of 'y' are almost as spread out as a truncated normal distribution allows, so the estimates would be very imprecise."))
})

test_that("the Notices and run-time footnotes, word for word", {
  e <- read_lim_edge()
  de <- lim_edge_tobit()
  dre <- lim_edge_truncated(e)
  f <- raidermetrics::tobitreg(de, dep = "c", covs = c("x1", "x2"), factors = "fl", upperOn = TRUE, upper = 15)
  expect_identical(notice_contents(f),
    "fl = 4: all 40 of its rows have 'c' at the lower limit 0, so its coefficient would be minus infinity. The level and its 40 rows were left out.")
  ft <- f$coefs$asDF
  expect_identical(ft$est[ft$term == "fl: 4"], "omitted")
  fu <- raidermetrics::tobitreg(de, dep = "c", covs = c("x1", "x2"), factors = "flu", upperOn = TRUE, upper = 15)
  expect_identical(notice_contents(fu),
    "flu = 4: all 40 of its rows have 'c' at the upper limit 15, so its coefficient would be plus infinity. The level and its 40 rows were left out.")
  n <- raidermetrics::tobitreg(dt, dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", lower = -10, upperOn = TRUE, upper = 100)
  expect_identical(notice_contents(n), paste0(
    "No observation of 'contrib_pct' is at a censoring limit, so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of ",
    sig, ", so the Model-based standard errors are smaller than the Classical standard errors of ordinary least squares by the factor \u221a((n - k)/n). If units beyond the limit are missing from the data, rather than recorded at it, use truncated regression."))
  # heavy truncation: click-through item 11's data (TOBIT_SPEC.md, Section 0, "Settled at the T3 approval")
  set.seed(50961027)
  x <- stats::rnorm(40000)
  ys <- 1 + 0.5 * x + stats::rnorm(40000)
  dh <- data.frame(y = ys, x = x)[ys > 3, ]
  h <- raidermetrics::truncatedreg(dh, dep = "y", covs = "x", lower = 3)
  expect_identical(notice_contents(h),
    "The fitted model puts on average only 5.4% of the population within the truncation limits. With so little of the distribution observed, the estimates are imprecise and depend heavily on the normal model.")
  g <- raidermetrics::tobitreg(de, dep = "c", covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "g5")
  expect_identical(notice_contents(g),
    "There are only 5 clusters. With fewer than 30 clusters, clustered standard errors can understate uncertainty, so treat the p-values and confidence intervals with caution.")
  uc <- raidermetrics::tobitreg(dt, dep = "contrib_pct", covs = "x1", cluster = "cluster_id")
  expect_identical(notice_contents(uc),
    "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered to use it.")
  # the intercept-only truncated model without a maximum: the LR cells blank
  l <- raidermetrics::truncatedreg(dre, dep = "y_lr", covs = c("x1", "x2"), factors = "f1", lower = 250)
  mf <- l$modelFit$asDF
  expect_true(is.na(mf$chi2) && is.na(mf$df) && is.na(mf$p))
  expect_identical(table_notes(l$modelFit)[3],
    "The model with the intercept only has no maximum here, so the likelihood-ratio test cannot be computed.")
  np <- raidermetrics::tobitreg(dt, dep = "contrib_pct", upperOn = TRUE, upper = 15)
  expect_identical(table_notes(np$modelFit)[3], "With no predictors there is no slope coefficient to test.")
})

test_that("no predictors: the marginal-effects tables are hidden, with one Notice", {
  text <- "With no predictors there are no marginal effects."
  res <- raidermetrics::tobitreg(dt, dep = "contrib_pct", meXb = TRUE, meE = TRUE)
  for (o in me_options("tobit")) expect_false(res[[o]]$visible)
  expect_false(res$meCompare$visible)
  expect_identical(sum(notice_contents(res) == text), 1L)
  off <- raidermetrics::tobitreg(dt, dep = "contrib_pct")
  expect_false(text %in% notice_contents(off))
})

test_that("syntax mode: the call written, and run again, reproduces the tables", {
  a <- tobitregClass$new(options = tobitregOptions$new(dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", lowerOn = TRUE,
                                                       lower = 0, upperOn = TRUE, upper = 15, meYstar = TRUE), data = dt)
  a$init()
  a$run()
  src <- a$asSource()
  expect_identical(src, paste0("raidermetrics::tobitreg(\n    data = data,\n    dep = contrib_pct,\n    covs = vars(x1, x2),\n",
                               "    factors = f1,\n    lowerOn = TRUE,\n    lower = 0,\n    upperOn = TRUE,\n    upper = 15,\n",
                               "    meYstar = TRUE)"))
  env <- new.env()
  env$data <- dt
  again <- eval(parse(text = src), envir = env)
  expect_identical(again$coefs$asDF, a$results$coefs$asDF)
  expect_identical(again$meYstar$asDF, a$results$meYstar$asDF)
  tr <- truncatedregClass$new(options = truncatedregOptions$new(dep = "assets_k", covs = "x1", lower = 250), data = dr)
  tr$init()
  tr$run()
  expect_identical(tr$asSource(), paste0("raidermetrics::truncatedreg(\n    data = data,\n    dep = assets_k,\n    covs = x1,\n",
                                         "    lowerOn = TRUE,\n    lower = 250,\n    upperOn = FALSE,\n    upper = 1)"))
})

test_that("clearWith: the statistic checkboxes clear only 1.1.0's tables computed on them, both analyses", {
  # 1.1.0's predictive margins, conditional effects and their differences have
  # one row per statistic ticked, so the statistic checkboxes change their
  # values (INTERACTIONS_SPEC.md, Section 6.3; the owner, X6 decision 1); in
  # every other table they only show or hide, as in interval regression's test
  clear <- function(item) unlist(item$.__enclos_env__$private$.clearWith)
  new_tables <- c("predMargins", "cme", "cmeDiff")
  own <- list(predMargins = "predMargins", cme = c("cme", "cmeFocal", "cmeModerator", "cmeValues"),
              cmeDiff = c("cme", "cmeFocal", "cmeModerator", "cmeValues", "cmeDiff"))
  outcome <- c("dep", "covs", "modelTerms", "transforms", "factors", "lowerOn", "lower", "upperOn", "upper", "seType", "cluster",
               "weights")
  for (model in c("tobit", "truncated")) {
    res <- run_lim(model, "lower_oim")
    stats <- unname(me_options(model))
    for (name in setdiff(names(res$items), new_tables))
      expect_false(any(c("ci", stats) %in% clear(res[[name]])), info = paste(model, name))
    for (name in new_tables) {
      expect_true(all(c(outcome, stats, "ciWidth", own[[name]]) %in% clear(res[[name]])), info = paste(model, name))
      expect_false(any(c("ci", "meType") %in% clear(res[[name]])), info = paste(model, name))
    }
  }
})

# ---- Test 10: jamovi's data-level weights ---------------------------------------

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  for (model in c("tobit", "truncated")) {
    d <- if (model == "tobit") dt else dr
    dl <- d
    attr(dl, "jmv-weights") <- dl$w
    res <- run_lim(model, if (model == "tobit") "two_oim" else "lower_oim", data = dl)
    plain <- run_lim(model, if (model == "tobit") "two_oim" else "lower_oim", data = d)
    expect_identical(notice_contents(res), "To use probability weights, put the weight variable in the Probability Weights box.")
    expect_identical(res$coefs$asDF, plain$coefs$asDF)
    expect_identical(res$modelFit$asDF, plain$modelFit$asDF)
    expect_length(notice_contents(plain), 0)
  }
})
