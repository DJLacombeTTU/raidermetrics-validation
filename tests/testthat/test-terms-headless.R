# test-terms-headless.R
#
# The jamovi layer of 1.1.0's terms (INTERACTIONS_SPEC.md, Sections 6 and 7;
# phase X6), through each analysis function as jamovi runs it: the new
# tables against the estimator's values, their titles, visibility and
# footnotes, the Notices and rejections word for word (Section 7's drafts;
# those marked there for Stop 2 are settled at Stop 2), .init() on zero rows
# with terms, and syntax mode (a main-effects model writes 1.0.0's syntax).

th_table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
th_notices <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
th_cell_notes <- function(table, key, col) unlist(table$getCell(rowKey = key, col)$footnotes)
th_reject <- function(expr) tryCatch({ force(expr); NA_character_ }, error = function(e) conditionMessage(e))
th_values <- function(table, col) unname(vapply(table$rowKeys, function(k) {
  v <- table$getCell(rowKey = k, col)$value
  if (is.numeric(v)) v else NA_real_
}, 0))

# The terms data of script 74a (helper-terms.R), as jamovi gives it: factors
# with their labels
th_ols <- terms_read_data("ols")
th_panel <- terms_read_data("panel")
th_terms <- list("x1", "x2", "income", "x3", "f1", c("x1", "x2"), c("x3", "x3"))
th_tf <- list(list(var = "income", fn = "log"))
th_ols_run <- function(...) raidermetrics::ols(th_ols, dep = "y", covs = c("x1", "x2", "income", "x3"), factors = "f1", ...)

test_that("Linear Regression: the new tables equal the estimator's values, with their footnotes", {
  res <- th_ols_run(modelTerms = th_terms, transforms = th_tf, ame = TRUE, mem = TRUE, predMargins = TRUE,
                    cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeDiff = TRUE, turningPoints = TRUE,
                    termTests = TRUE, varTests = TRUE)
  fit <- ols_fit(th_ols, "y", c("x1", "x2", "income", "x3"), "f1", modelTerms = th_terms, transforms = list(income = "log"),
                 ame = TRUE, mem = TRUE, predMargins = TRUE, cme = list(focal = "x1", moderator = "x2"), cmeDiff = TRUE,
                 turningPoints = TRUE, termTests = TRUE, varTests = TRUE)
  expect_identical(res$coefs$rowKeys, as.list(fit$coefs$key))
  expect_equal(th_values(res$ame, "est"), fit$ame$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$mem, "est"), fit$mem$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$predMargins, "est"), fit$pred_margins$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$cme, "est"), fit$cme$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$cmeDiff, "est"), fit$cme_diff$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$turningPoints, "est"), fit$turning_points$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$termTests, "stat"), fit$term_tests$stat, tolerance = 1e-12)
  expect_equal(th_values(res$varTests, "stat"), fit$var_tests$stat, tolerance = 1e-12)
  # 1.5.0: the standard errors, the effects and the means (D3f-S1-02), before 1.1.0's footnotes
  hc1 <- "Heteroskedasticity-robust standard errors (HC1), with the small-sample adjustment n/(n - k). t tests use n - k degrees of freedom."
  expect_identical(th_table_notes(res$ame), c(hc1,
    "Effects on the expected value of y. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors.",
    "A covariate's effect includes every term containing it, per unit of x for a log or IHS covariate."))
  expect_identical(th_table_notes(res$mem), c(hc1,
    "Effects on the expected value of y. For a covariate, the derivative at the means; for a factor level, the change from the reference level at the means. Delta-method standard errors.",
    "Evaluated at the means of the covariates and at the proportions of each factor level in the sample.",
    "Products are evaluated at the product of the means, and a log or IHS covariate at the log or IHS of its mean."))
  expect_identical(th_table_notes(res$cme), c(hc1, paste(
    "The effect of x1 at each value of x2, averaged over the sample with x2 set to that value.",
    "Default values: the mean of x2 and one standard deviation either side. Delta-method standard errors.")))
  expect_identical(th_table_notes(res$cmeDiff), "Each row is the difference between two conditional effects, with a delta-method standard error.")
  expect_identical(th_table_notes(res$turningPoints),
                   "\u2212b\u2081 / (2 b\u2082), with a delta-method standard error. The interval is unreliable when the coefficient of the squared term is close to zero.")
  expect_identical(th_table_notes(res$termTests), "Wald tests with robust (HC1) standard errors.")
  expect_identical(th_table_notes(res$varTests),
                   "Each row tests a variable's main effect and every term containing it, jointly. Wald tests with robust (HC1) standard errors.")
  expect_identical(res$cme$getCell(rowKey = res$cme$rowKeys[[1]], "moderator")$value,
                   paste0("x2 = ", format(signif(fit$cme$at_value[1], 4), trim = TRUE, drop0trailing = TRUE)))
  expect_identical(res$turningPoints$getCell(rowKey = "x3", "kind")$value, "Maximum")
  # a main-effects model: no 1.1.0 footnotes on the AME table, 1.0.0's rows; from 1.5.0 the
  # standard errors and the effects are named (D3f-S1-02)
  me <- raidermetrics::ols(th_ols, dep = "y", covs = c("x1", "x2"), factors = "f1", ame = TRUE)
  expect_identical(th_table_notes(me$ame), c(hc1,
    "Effects on the expected value of y. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."))
  expect_identical(unlist(me$ame$rowKeys), c("cov:x1", "cov:x2", unname(vapply(levels(th_ols$f1)[-1], function(l) term_key_fac("f1", l), ""))))
})

test_that("Linear Regression: the 1.1.0 Notices, word for word", {
  # hierarchy; turning_point_depends; moderator_extrapolates
  res <- th_ols_run(modelTerms = list("x1", "income", "x3", "f1", c("x1", "x2"), c("x3", "x3"), c("x3", "x1")),
                    cme = TRUE, cmeFocal = "x1", cmeModerator = "x3", cmeValues = "-100, 0", turningPoints = TRUE)
  n <- th_notices(res)
  expect_true("x1 \u00D7 x2 is in the model without the main effect of x2. This is usually a mistake: the term's coefficient then also carries x2's own effect. Add x2 unless you mean to leave it out." %in% n)
  expect_true("The turning point of x3 depends on x1, because x3 also enters x3 \u00D7 x1; it is not shown." %in% n)
  ext <- n[startsWith(n, "The value -100 lies outside the observed range of x3")]
  expect_length(ext, 1)
  expect_match(ext, "^The value -100 lies outside the observed range of x3 \\(.* to .*\\)\\. Effects there extrapolate beyond the data\\.$")
  # turning_point_none; cme_unused
  res <- th_ols_run(turningPoints = TRUE, cme = TRUE, cmeFocal = "x1")
  n <- th_notices(res)
  expect_true("Turning points need a covariate together with its square in the model." %in% n)
  expect_true("Conditional marginal effects need a focal variable and a moderator from the model, different from each other." %in% n)
  expect_false(res$cme$visible)
  expect_false(res$turningPoints$visible)
  # term_variable_missing (a stale term, as syntax mode can give)
  res <- raidermetrics::ols(th_ols, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x3")))
  expect_true("x1 \u00D7 x3 was left out: x3 is not among the covariates or factors." %in% th_notices(res))
  # infinite_as_missing (rejectInf: false lets the value reach R)
  di <- th_ols
  di$x1[1:3] <- c(Inf, -Inf, Inf)
  res <- raidermetrics::ols(di, dep = "y", covs = c("x1", "x2"))
  expect_true("3 rows have an infinite value in 'x1' (for example ln(0) is \u2212\u221E). They are treated as missing." %in% th_notices(res))
  di$x1[1:3] <- c(Inf, 1, 1)
  expect_true("1 row has an infinite value in 'x1' (for example ln(0) is \u2212\u221E). It is treated as missing." %in%
              th_notices(raidermetrics::ols(di, dep = "y", covs = c("x1", "x2"))))
  # moderator_value_dropped: a log moderator's value at or below 0
  dl <- th_ols
  res <- raidermetrics::ols(dl, dep = "y", covs = c("x1", "income"), modelTerms = list("x1", "income", c("x1", "income")),
                            transforms = th_tf, cme = TRUE, cmeFocal = "x1", cmeModerator = "income", cmeValues = "-5, 10")
  expect_true("The value -5 of income is not above 0, so ln(income) is not defined there. It is left out." %in% th_notices(res))
})

test_that("Linear Regression: the 1.1.0 rejections, word for word", {
  expect_identical(th_reject(raidermetrics::ols(th_ols, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2"), c("x2", "x1")))),
                   "The term x2 \u00D7 x1 is in the model twice. Remove one of them.")
  dn <- th_ols
  dn$x2[1] <- -1
  expect_identical(th_reject(raidermetrics::ols(dn, dep = "y", covs = c("x1", "x2"), transforms = list(list(var = "x2", fn = "log")))),
                   paste0("ln(x2) needs values above 0, but ", sum(dn$x2 <= 0), " rows used have x2 at or below 0. Use the inverse hyperbolic sine (IHS), which accepts any value, or choose rows with x2 above 0."))
  expect_identical(th_reject(raidermetrics::ols(th_ols, dep = "y", covs = "x1", depTransform = "log")),
                   paste0("ln(y) needs values above 0, but ", sum(th_ols$y <= 0), " rows used have y at or below 0. Use the inverse hyperbolic sine (IHS), or model y with Poisson Regression, which accepts zeros."))
  expect_identical(th_reject(raidermetrics::ols(th_ols, dep = "y", covs = "x1", transforms = list(list(var = "x1", fn = "sqrt")))),
                   "The model could not be estimated.")
  expect_identical(th_reject(raidermetrics::ols(th_ols, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2")),
                                                cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeValues = "1, two")),
                   "Under Marginal Effects, the moderator values must be numbers, but 'two' is not one. Enter numbers separated by commas or spaces, or leave the box empty for the defaults.")
})

test_that("a moderator value that is not a number: cme_value_unreadable names the first such entry, in every analysis's layer", {
  # the owner, X6 decision 2 (a), 2026-11-17 (INTERACTIONS_SPEC.md, Section 7.2)
  text <- function(entry) paste0("Under Marginal Effects, the moderator values must be numbers, but '", entry,
                                 "' is not one. Enter numbers separated by commas or spaces, or leave the box empty for the defaults.")
  cme <- function(values) list(modelTerms = list("x1", "x2", c("x1", "x2")), cme = TRUE, cmeFocal = "x1", cmeModerator = "x2",
                               cmeValues = values)
  ols <- function(values) th_reject(do.call(raidermetrics::ols, c(list(th_ols, dep = "y", covs = c("x1", "x2")), cme(values))))
  expect_identical(ols("-1 1,abc; 2x"), text("abc"))
  expect_identical(ols("0 Inf"), text("Inf"))
  expect_identical(ols("NaN"), text("NaN"))
  tob <- read_sim_tobit()
  expect_identical(th_reject(do.call(raidermetrics::tobitreg, c(list(tob, dep = "contrib_pct", covs = c("x1", "x2"), meXb = TRUE),
                                                                 cme("1 one")))), text("one"))
  # the box unticked: the text is not read
  expect_true(is.na(th_reject(raidermetrics::ols(th_ols, dep = "y", covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2")),
                                                 cmeFocal = "x1", cmeModerator = "x2", cmeValues = "abc"))))
})

test_that("the wordings settled at Stop 2 (X8): one row, several values, the LR tests' footnotes", {
  # log_domain_outcome's one-row form (X7-F7)
  d1 <- th_ols
  d1$ypos[1] <- 0
  expect_identical(th_reject(raidermetrics::ols(d1, dep = "ypos", covs = "x1", depTransform = "log")),
                   "ln(ypos) needs values above 0, but 1 row used has ypos at or below 0. Use the inverse hyperbolic sine (IHS), or model ypos with Poisson Regression, which accepts zeros.")
  # moderator_extrapolates with several values
  n <- th_notices(th_ols_run(modelTerms = list("x1", "x3", c("x3", "x1")), cme = TRUE, cmeFocal = "x1", cmeModerator = "x3",
                             cmeValues = "-100, 0, 200"))
  ext <- n[startsWith(n, "The values -100, 200 lie outside the observed range of x3")]
  expect_length(ext, 1)
  expect_match(ext, "^The values -100, 200 lie outside the observed range of x3 \\(.* to .*\\)\\. Effects there extrapolate beyond the data\\.$")
  # term_test_unavailable (F13) and a variable's test (F14): the restricted
  # fit without the product made to fail (as test-terms-auxfit.R)
  orig <- get("binreg_newton", envir = asNamespace("raidermetrics"))
  testthat::local_mocked_bindings(binreg_newton = function(X, ...) {
    r <- orig(X, ...)
    if (!any(grepl("prod:", colnames(X), fixed = TRUE)) && any(grepl("cov:", colnames(X), fixed = TRUE))) r$status <- "max_iter"
    r
  })
  res <- raidermetrics::binreg(terms_read_data("binary"), dep = "ybin", eventLevel = NULL, covs = c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2")),
                               termTests = TRUE, varTests = TRUE)
  prod <- res$termTests$rowKeys[[3]]
  expect_identical(res$termTests$getCell(rowKey = prod, "term")$value, "x1 \u00D7 x2")
  expect_identical(th_cell_notes(res$termTests, prod, "stat"),
                   "The likelihood-ratio test of x1 \u00D7 x2 is not available: the model without it could not be estimated.")
  for (v in c("x1", "x2")) {
    k <- res$varTests$rowKeys[[match(v, vapply(res$varTests$rowKeys, function(r) res$varTests$getCell(rowKey = r, "term")$value, ""))]]
    expect_identical(th_cell_notes(res$varTests, k, "stat"),
                     paste0("The likelihood-ratio test is not available: the model without ", v, " could not be estimated."))
  }
})

test_that("an IHS outcome whose mean is not clearly above 0 (X7-F3): no elasticities, the INFO, the coefficients", {
  info <- function(dep) paste0("The elasticities are not computed: the mean of ", dep,
                               " is not above 0, and an elasticity at the mean divides by it. The coefficients are shown.")
  zero_mean <- function(y) {
    y <- y - mean(y)
    for (i in 1:5) if (sum(y) != 0) y[length(y)] <- y[length(y)] - sum(y)
    y
  }
  sd_w <- function(y) sqrt(length(y) / (length(y) - 1) * sum((y - mean(y))^2) / length(y))
  base <- zero_mean(th_ols$y)
  for (case in c("zero", "negative", "just above")) {
    d <- th_ols
    d$y <- switch(case, zero = base, negative = base - 1, `just above` = base + 2e-8 * sd_w(base))
    res <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", depTransform = "ihs")
    n <- th_notices(res)
    expect_true(length(res$coefs$rowKeys) > 0 && all(is.finite(th_values(res$coefs, "est"))), label = paste(case, "coefficients"))
    if (case == "just above") {
      expect_true(res$elasticities$visible && res$unitsCheck$visible, label = case)
      expect_false(info("y") %in% n, label = case)
    } else {
      expect_false(res$elasticities$visible, label = case)
      expect_false(res$unitsCheck$visible, label = case)
      expect_true(info("y") %in% n, label = case)
      expect_false(any(startsWith(n, "The elasticities change by up to ")), label = paste(case, "no ihs_units"))
      expect_true("The inverse hyperbolic sine's results depend on the units of y. For an outcome with zeros, Poisson Regression with robust standard errors gives effects that do not." %in% n,
                  label = case)
    }
  }
  # every panel estimator, the mean exactly 0
  dp <- th_panel
  dp$y <- zero_mean(dp$y)
  for (est in c("pooled", "fe", "re", "be", "fd")) {
    res <- raidermetrics::panelreg(dp, dep = "y", unit = "id", time = "t", covs = c("x1", "x2"), factors = "f1", estimator = est,
                                   depTransform = "ihs")
    expect_false(res$elasticities$visible, label = est)
    expect_false(res$unitsCheck$visible, label = est)
    expect_true(info("y") %in% th_notices(res), label = est)
  }
})

test_that("Linear Regression: a log and an IHS outcome, the units check and its failure", {
  res <- raidermetrics::ols(th_ols, dep = "ypos", covs = c("x1", "x2"), factors = "f1", depTransform = "log")
  fit <- ols_fit(th_ols, "ypos", c("x1", "x2"), "f1", depTransform = "log")
  expect_true(res$pctEffects$visible)
  expect_false(res$elasticities$visible)
  expect_equal(th_values(res$pctEffects, "est"), fit$percent_effects$estimate, tolerance = 1e-12)
  expect_identical(res$pctEffects$getCell(rowKey = "cov:x1", "kind")$value, "Approximate % per unit")
  expect_identical(th_table_notes(res$pctEffects), paste(
    "For a covariate, 100 \u00D7 the coefficient: the approximate percentage change in ypos per unit. For a factor level,",
    "the exact percentage change, 100 \u00D7 (e^b \u2212 1). For ln(x), the coefficient is the elasticity of ypos with respect to x."))
  expect_true("Effects on the mean of ypos in its own units are not estimated from a model of ln(ypos). Poisson Regression with robust standard errors estimates them directly." %in% th_notices(res))
  res <- raidermetrics::ols(th_ols, dep = "yihs", covs = c("x1", "x2"), factors = "f1", depTransform = "ihs")
  fit <- ols_fit(th_ols, "yihs", c("x1", "x2"), "f1", depTransform = "ihs")
  expect_equal(th_values(res$elasticities, "est"), fit$elasticities$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$unitsCheck, "change"), fit$units_check$change, tolerance = 1e-12)
  expect_identical(th_table_notes(res$elasticities), paste(
    "Elasticities of yihs for the inverse hyperbolic sine model (Bellemare and Wichman), at the means of yihs and x.",
    "For a factor level, the percentage change from the mean of yihs, taken as the value at the reference level."))
  expect_identical(th_table_notes(res$unitsCheck), paste(
    "The model refitted with yihs divided by 100. Inverse hyperbolic sine results depend on the units of the outcome;",
    "a large change means the elasticities say more about the units than about the data."))
  n <- th_notices(res)
  expect_true("The inverse hyperbolic sine's results depend on the units of yihs. For an outcome with zeros, Poisson Regression with robust standard errors gives effects that do not." %in% n)
  units <- n[startsWith(n, "The elasticities change by up to ")]
  expect_identical(units, paste0("The elasticities change by up to ", format(signif(max(abs(fit$units_check$change)), 4), trim = TRUE, drop0trailing = TRUE),
                                 "% when yihs is measured in hundreds (Units Check table). Inverse hyperbolic sine results depend on the outcome's units; consider Poisson Regression with robust standard errors."))
  testthat::local_mocked_bindings(te_units_refit = function(data, dep, fit) function() NULL)
  res <- raidermetrics::ols(th_ols, dep = "yihs", covs = c("x1", "x2"), depTransform = "ihs")
  expect_true(res$elasticities$visible)
  expect_identical(th_table_notes(res$unitsCheck), "The units check is not available: the model with yihs in hundreds could not be estimated.")
})

test_that("Panel Regression: fixed effects' absorbed moderator, first differences' margins, the average unit", {
  res <- raidermetrics::panelreg(th_panel, dep = "y", unit = "id", time = "t", covs = c("x1", "x2", "z"), factors = "f1",
                                 estimator = "fe", modelTerms = list("x1", "x2", "z", "f1", c("x1", "z")),
                                 ame = TRUE, predMargins = TRUE, cme = TRUE, cmeFocal = "x1", cmeModerator = "z")
  expect_true("z does not vary within units, so fixed effects cannot estimate its own effect, and its average and conditional effects are not identified. They are left blank; the effect of x1 at each value of z is still estimated." %in%
              th_notices(res))
  expect_identical(th_cell_notes(res$ame, "cov:z", "est"),
                   "Not identified: computing it would set rows into a combination of levels with no observations, or would move a variable that does not vary within units. Left blank.")
  expect_identical(th_table_notes(res$predMargins), c(res$coefs$notes[["se"]]$note,
    "The average predicted value of y with every row set to the given level.",
    "Levels for the average unit: the intercept is the average of the unit intercepts over the rows."))
  expect_true(res$cme$visible)
  res <- raidermetrics::panelreg(th_panel, dep = "y", unit = "id", time = "t", covs = c("x1", "x2"), factors = "f1",
                                 estimator = "fd", predMargins = TRUE, ame = TRUE)
  expect_false(res$predMargins$visible)
  expect_true(paste("Taking first differences removes the levels: the intercept of the differenced model is the average change per time step,",
                    "a trend, so there is no predicted level and Predictive Margins are not shown. Average marginal effects, marginal",
                    "effects at the means, conditional effects and turning points do not depend on the level and are shown.") %in% th_notices(res))
  res <- raidermetrics::panelreg(th_panel, dep = "y", unit = "id", time = "t", covs = c("x1", "x2"), estimator = "re", termTests = TRUE)
  expect_identical(res$termTests$getColumn("stat")$title, "\u03C7\u00B2")
  expect_identical(th_table_notes(res$termTests), "Wald tests with cluster-robust standard errors.")
})

test_that(".init() builds the engine's rows on zero rows, with terms and transformations", {
  zero <- th_ols[0, ]
  o <- olsOptions$new(dep = "y", covs = c("x1", "x2", "income"), factors = "f1", modelTerms = list("x1", "x2", "income", "f1", c("x1", "x2")),
                      transforms = th_tf, ame = TRUE)
  a <- olsClass$new(options = o, data = zero)
  a$init()
  keys <- unlist(a$results$coefs$rowKeys)
  expect_identical(keys, terms_rows(c("x1", "x2", "income"), "f1", list(f1 = levels(th_ols$f1)),
                                    list("x1", "x2", "income", "f1", c("x1", "x2")), list(income = "log"))$rows$key)
  expect_identical(unlist(a$results$ame$rowKeys)[1:3], c("cov:x1", "cov:x2", "cov:income"))
  op <- panelregOptions$new(dep = "y", unit = "id", time = "t", covs = c("x1", "z"), modelTerms = list("x1", "z", c("x1", "z")), ame = TRUE)
  ap <- panelregClass$new(options = op, data = th_panel[0, ])
  ap$init()
  expect_identical(unlist(ap$results$coefs$rowKeys), c("intercept", "cov:x1", "cov:z", term_key_prod("cov:x1", "cov:z")))
})

test_that("syntax mode: a main-effects model writes 1.0.0's syntax; terms as a formula", {
  src <- function(...) {
    o <- olsOptions$new(...)
    a <- olsClass$new(options = o, data = th_ols)
    a$run()
    a$asSource()
  }
  base <- src(dep = "y", covs = c("x1", "x2"), factors = "f1")
  expect_identical(src(dep = "y", covs = c("x1", "x2"), factors = "f1", modelTerms = list("x1", "x2", "f1"),
                       transforms = list(list(var = "x1", fn = "none"), list(var = "x2", fn = NULL))), base)
  s <- src(dep = "ypos", covs = c("x1", "x2"), factors = "f1", modelTerms = list("x1", "x2", "f1", c("x1", "x2"), c("x1", "x1")),
           depTransform = "log")
  expect_match(s, "modelTerms = ~ x1 + x2 + f1 + x1:x2 + I(x1^2)", fixed = TRUE)
  expect_match(s, "depTransform = \"log\"", fixed = TRUE)
})

# ------------------------------------------- Binary and Fractional Regression
th_bin <- terms_read_data("binary")
th_frac <- terms_read_data("fractional")
th_main_terms <- list("x1", "x2", "x3", "f1", c("x1", "x2"), c("x3", "x3"))

for (an in c("binreg", "fracreg")) {
  test_that(paste(an, ": the new tables equal the estimator's values; the ratio and test footnotes"), {
    d <- if (an == "binreg") th_bin else th_frac
    dep <- if (an == "binreg") "ybin" else "yfrac"
    fn <- if (an == "binreg") raidermetrics::binreg else raidermetrics::fracreg
    est <- if (an == "binreg") binreg_fit else fracreg_fit
    args <- list(d, dep = dep, covs = c("x1", "x2", "x3"), factors = "f1", modelTerms = th_main_terms, oddsRatios = TRUE,
                 ame = TRUE, cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeDiff = TRUE, turningPoints = TRUE,
                 termTests = TRUE, varTests = TRUE)
    if (an == "binreg") {
      args$seType <- "oim"
      args$eventLevel <- NULL
      args["eventLevel"] <- list(NULL)
    }
    res <- do.call(fn, args)
    fit <- est(d, dep, c("x1", "x2", "x3"), "f1", seType = if (an == "binreg") "oim" else "robust", modelTerms = th_main_terms,
               cme = list(focal = "x1", moderator = "x2"), cmeDiff = TRUE, turningPoints = TRUE, termTests = TRUE, varTests = TRUE)
    expect_identical(unlist(res$coefs$rowKeys), fit$coefs$key)
    expect_equal(th_values(res$ame, "est"), fit$ame$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$cme, "est"), fit$cme$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$cmeDiff, "est"), fit$cme_diff$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$turningPoints, "est"), fit$turning_points$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$termTests, "stat"), fit$term_tests$stat, tolerance = 1e-12)
    expect_true("For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own." %in%
                th_table_notes(res$oddsRatios))
    scale <- if (an == "binreg") "the predicted probability" else "the predicted mean"
    expect_identical(th_table_notes(res$cmeDiff), paste(
      "Each row is the difference between two conditional effects, with a delta-method standard error.",
      paste0("In a nonlinear model this difference, not the coefficient of the product, tests whether x2 changes the effect of x1 on ", scale, ".")))
    expect_identical(th_table_notes(res$termTests), if (an == "binreg") "Likelihood-ratio tests." else "Wald tests with robust standard errors.")
    expect_identical(res$termTests$getColumn("stat")$title, "\u03C7\u00B2")
    # a main-effects model: no 1.1.0 footnote on the ratio and AME tables
    me <- do.call(fn, c(list(d, dep = dep, covs = c("x1", "x2"), factors = "f1", oddsRatios = TRUE),
                        if (an == "binreg") list(eventLevel = NULL)))
    expect_false(any(grepl("ratio of ratios", th_table_notes(me$oddsRatios))))
    expect_false(any(grepl("every term containing it", th_table_notes(me$ame))))
  })
}


# ------------------------------------------- Poisson and Negative Binomial
th_cnt <- terms_read_data("count")
th_zi <- terms_read_data("zi")

for (an in c("poissonreg", "nbreg")) {
  test_that(paste(an, ": the new tables equal the estimator's values; the ratio and test footnotes"), {
    fn <- if (an == "poissonreg") raidermetrics::poissonreg else raidermetrics::nbreg
    model <- if (an == "poissonreg") "poisson" else "nb2"
    res <- do.call(fn, list(th_cnt, dep = "ycnt", covs = c("x1", "x2", "x3"), factors = "f1", modelTerms = th_main_terms,
                            irr = TRUE, ame = TRUE, cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeDiff = TRUE,
                            turningPoints = TRUE, termTests = TRUE, varTests = TRUE))
    fit <- countreg_fit(th_cnt, "ycnt", c("x1", "x2", "x3"), "f1", model = model, modelTerms = th_main_terms,
                        cme = list(focal = "x1", moderator = "x2"), cmeDiff = TRUE, turningPoints = TRUE,
                        termTests = TRUE, varTests = TRUE)
    expect_identical(unlist(res$coefs$rowKeys), fit$coefs$key)
    expect_equal(th_values(res$coefs, "est"), fit$coefs$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$ame, "est"), fit$ame$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$cme, "est"), fit$cme$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$cmeDiff, "est"), fit$cme_diff$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$turningPoints, "est"), fit$turning_points$estimate, tolerance = 1e-12)
    expect_equal(th_values(res$termTests, "stat"), fit$term_tests$stat, tolerance = 1e-12)
    expect_equal(th_values(res$varTests, "stat"), fit$var_tests$stat, tolerance = 1e-12)
    expect_true("For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own." %in%
                th_table_notes(res$irr))
    expect_identical(th_table_notes(res$cmeDiff), paste(
      "Each row is the difference between two conditional effects, with a delta-method standard error.",
      "In a nonlinear model this difference, not the coefficient of the product, tests whether x2 changes the effect of x1 on the predicted count."))
    expect_identical(th_table_notes(res$termTests),
                     if (an == "poissonreg") "Wald tests with robust standard errors." else "Likelihood-ratio tests.")
    expect_false("Each row tests the variable's coefficients in both the count and the inflation equations, jointly." %in% th_table_notes(res$varTests))
    # a main-effects model: no 1.1.0 footnote on the ratio and AME tables
    me <- fn(th_cnt, dep = "ycnt", covs = c("x1", "x2"), factors = "f1", irr = TRUE, ame = TRUE)
    expect_false(any(grepl("ratio of ratios", th_table_notes(me$irr))))
    expect_false(any(grepl("every term containing it", th_table_notes(me$ame))))
  })
}

test_that("Zero inflation: terms in the count equation only; a variable's tests across both equations", {
  res <- raidermetrics::poissonreg(th_zi, dep = "yzi", covs = c("x1", "x2"), factors = "f1", modelTerms = list("x1", "x2", "f1", c("x1", "x2")),
                                   zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", ame = TRUE, varTests = TRUE)
  fit <- countreg_fit(th_zi, "yzi", c("x1", "x2"), "f1", model = "poisson", modelTerms = list("x1", "x2", "f1", c("x1", "x2")),
                      zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", varTests = TRUE)
  expect_identical(unlist(res$coefs$rowKeys), fit$coefs$key)
  expect_equal(th_values(res$coefs, "est"), fit$coefs$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$ame, "est"), fit$ame$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$varTests, "stat"), fit$var_tests$stat, tolerance = 1e-12)
  expect_true("Each row tests the variable's coefficients in both the count and the inflation equations, jointly." %in% th_table_notes(res$varTests))
})


# ------------------------------------------- Ordered and Multinomial Regression
th_ord <- terms_read_data("ordinal")
th_ord$yord <- factor(th_ord$yord)
th_mn <- terms_read_data("multinomial")
th_mn$ymn <- factor(th_mn$ymn)
th_om_terms <- list("x1", "x2", "x3", "f1", c("x1", "x3"), c("x3", "x3"))

test_that("Ordered Regression: rows in the user's order, the new tables, the outcome column, the turning-point Notice", {
  res <- raidermetrics::ordreg(th_ord, dep = "yord", covs = c("x1", "x2", "x3"), factors = "f1", vary = "x2",
                               modelTerms = th_om_terms, oddsRatios = TRUE, ame = TRUE, cme = TRUE, cmeFocal = "x1",
                               cmeModerator = "x3", cmeDiff = TRUE, turningPoints = TRUE, termTests = TRUE, varTests = TRUE,
                               brant = TRUE)
  fit <- ordreg_fit(th_ord, "yord", c("x1", "x3"), "f1", vary = "x2", modelTerms = th_om_terms,
                    cme = list(focal = "x1", moderator = "x3"), cmeDiff = TRUE, turningPoints = TRUE, termTests = TRUE,
                    varTests = TRUE)
  expect_identical(unlist(res$coefs$rowKeys),
                   c("cov:x1", "cov:x2|thr:1", "cov:x2|thr:2", "cov:x2|thr:3", "cov:x3", "fac:2:f1:Mid", "fac:2:f1:High",
                     "prod:6:cov:x1:cov:x3", "sq:cov:x3"))
  expect_equal(th_values(res$cme, "est"), fit$cme$estimate, tolerance = 1e-12)
  expect_identical(unname(vapply(res$cme$rowKeys, function(k) res$cme$getCell(rowKey = k, "eq")$value, "")),
                   as.character(fit$fit$categories[as.integer(sub("^out", "", fit$cme$eq))]))
  expect_equal(th_values(res$cmeDiff, "est"), fit$cme_diff$estimate, tolerance = 1e-12)
  # the tests in the user's order, as the coefficients (x2 in its box's place)
  expect_identical(unlist(res$termTests$rowKeys), c("cov:x1", "cov:x2", "cov:x3", "fac:2:f1", "prod:6:cov:x1:cov:x3", "sq:cov:x3"))
  expect_equal(th_values(res$termTests, "stat"), fit$term_tests$stat[match(unlist(res$termTests$rowKeys), fit$term_tests$key)],
               tolerance = 1e-12)
  expect_identical(unlist(res$varTests$rowKeys), c("x1", "x2", "x3", "f1"))
  expect_equal(th_values(res$varTests, "stat"), fit$var_tests$stat[match(unlist(res$varTests$rowKeys), fit$var_tests$key)],
               tolerance = 1e-12)
  expect_false(res$turningPoints$visible)
  expect_true(paste("Turning points are not shown in Ordered Regression: every category's probability is level where the linear",
                    "predictor turns, but a middle category's probability can turn at other values too, and the value is a maximum",
                    "for some categories and a minimum for others.") %in%
              th_notices(res))
  expect_identical(th_table_notes(res$cmeDiff), paste(
    "Each row is the difference between two conditional effects, with a delta-method standard error.",
    "In a nonlinear model this difference, not the coefficient of the product, tests whether x3 changes the effect of x1 on each category's probability."))
  expect_true("For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own." %in%
              th_table_notes(res$oddsRatios))
  expect_identical(unlist(res$brantTest$rowKeys)[7:8], c("prod:6:cov:x1:cov:x3", "sq:cov:x3"))
})

test_that("Multinomial Regression: the predictor tests take the terms; the tests of each variable; the turning-point Notice", {
  res <- raidermetrics::mnreg(th_mn, dep = "ymn", baseLevel = NULL, covs = c("x1", "x2", "x3"), factors = "f1",
                              modelTerms = th_om_terms, rrr = TRUE, ame = TRUE, cme = TRUE, cmeFocal = "x1",
                              cmeModerator = "f1", cmeDiff = TRUE, turningPoints = TRUE, varTests = TRUE)
  fit <- mnreg_fit(th_mn, "ymn", c("x1", "x2", "x3"), "f1", modelTerms = th_om_terms,
                   cme = list(focal = "x1", moderator = "f1"), cmeDiff = TRUE, turningPoints = TRUE, varTests = TRUE)
  expect_identical(unlist(res$predTests$rowKeys), c("cov:x1", "cov:x2", "cov:x3", "factor:f1", "prod:6:cov:x1:cov:x3", "sq:cov:x3"))
  expect_equal(th_values(res$predTests, "chi2"), fit$pred_tests$chi2, tolerance = 1e-12)
  expect_equal(th_values(res$varTests, "stat"), fit$var_tests$chi2, tolerance = 1e-12)
  expect_identical(th_table_notes(res$varTests),
                   "Each row tests a variable's main effect and every term containing it, jointly. Likelihood-ratio tests.")
  expect_equal(th_values(res$cme, "est"), fit$cme$estimate, tolerance = 1e-12)
  expect_identical(unname(vapply(res$cme$rowKeys, function(k) res$cme$getCell(rowKey = k, "moderator")$value, ""))[1:3],
                   c("f1: Low", "f1: Mid", "f1: High"))
  expect_true(paste("Turning points are not shown in Multinomial Regression: the category probabilities do not rise or fall steadily",
                    "with the linear predictor, so a turning point of the predictor is not a turning point of any probability.") %in%
              th_notices(res))
  expect_true("For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own." %in%
              th_table_notes(res$rrr))
  # .init() on zero rows: the predictor tests' rows from the terms
  a <- mnregClass$new(options = mnregOptions$new(dep = "ymn", covs = c("x1", "x3"), factors = "f1",
                                                 modelTerms = list("x1", "x3", "f1", c("x1", "x3"), c("x3", "x3"))),
                      data = th_mn[0, ])
  a$init()
  expect_identical(unlist(a$results$predTests$rowKeys), c("cov:x1", "cov:x3", "factor:f1", "prod:6:cov:x1:cov:x3", "sq:cov:x3"))
  # a main-effects model: 1.0.0's predictor tests, no ratio footnote
  me <- raidermetrics::mnreg(th_mn, dep = "ymn", baseLevel = NULL, covs = c("x1", "x2"), factors = "f1", rrr = TRUE)
  expect_identical(unlist(me$predTests$rowKeys), c("cov:x1", "cov:x2", "factor:f1"))
  expect_false(any(grepl("ratio of ratios", th_table_notes(me$rrr))))
})


# ------------------------------------------- Tobit, Truncated and Interval Regression
th_tob <- terms_read_data("tobit")
th_int <- terms_read_data("interval")

test_that("Tobit Regression: the new tables on each statistic, the Scale column, predictive margins", {
  res <- raidermetrics::tobitreg(th_tob, dep = "ycens", covs = c("x1", "x2", "x3"), factors = "f1", lowerOn = TRUE, lower = 0,
                                 upperOn = TRUE, upper = 4, modelTerms = th_om_terms, meXb = TRUE, meE = TRUE, predMargins = TRUE,
                                 cme = TRUE, cmeFocal = "x1", cmeModerator = "x3", cmeDiff = TRUE, turningPoints = TRUE,
                                 termTests = TRUE, varTests = TRUE)
  fit <- limreg_fit(th_tob, "ycens", c("x1", "x2", "x3"), "f1", lower = 0, upper = 4, marginStats = c("xb", "e"),
                    modelTerms = th_om_terms, cme = list(focal = "x1", moderator = "x3"), cmeDiff = TRUE, turningPoints = TRUE,
                    termTests = TRUE, varTests = TRUE, predMargins = TRUE)
  expect_identical(unlist(res$coefs$rowKeys), fit$coefs$key)
  expect_equal(th_values(res$meXb, "est"), fit$margins$xb$ame$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$predMargins, "est"),
               c(fit$margins$xb$pred_margins$estimate, fit$margins$e$pred_margins$estimate), tolerance = 1e-12)
  expect_identical(unique(unname(vapply(res$predMargins$rowKeys, function(k) res$predMargins$getCell(rowKey = k, "eq")$value, ""))),
                   c("E(ycens*)", "E(ycens | 0 < ycens < 4)"))
  expect_equal(th_values(res$cme, "est"), fit$cme$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$cmeDiff, "est"), fit$cme_diff$estimate, tolerance = 1e-12)
  expect_equal(th_values(res$termTests, "stat"), fit$term_tests$stat, tolerance = 1e-12)
  expect_equal(th_values(res$varTests, "stat"), fit$var_tests$stat, tolerance = 1e-12)
  expect_identical(th_table_notes(res$cmeDiff), paste(
    "Each row is the difference between two conditional effects, with a delta-method standard error.",
    "In a nonlinear model this difference, not the coefficient of the product, tests whether x3 changes the effect of x1 on the statistic of each row."))
  expect_true("A covariate's effect includes every term containing it." %in% th_table_notes(res$meXb))
  # x3's square with x3 also in a product: no turning point, with the Notice
  expect_false(res$turningPoints$visible)
  expect_true("The turning point of x3 depends on x1, because x3 also enters x1 \u00D7 x3; it is not shown." %in% th_notices(res))
})

test_that("Truncated and Interval Regression: a turning point, predictive margins, and the table's Notices when empty", {
  rt <- raidermetrics::truncatedreg(th_tob, dep = "ytr", covs = c("x1", "x3"), factors = "f1", lowerOn = TRUE, lower = 0,
                                    modelTerms = list("x1", "x3", "f1", c("x3", "x3")), mePr = TRUE, predMargins = TRUE,
                                    turningPoints = TRUE)
  ft <- limreg_fit(th_tob, "ytr", c("x1", "x3"), "f1", model = "truncated", lower = 0, marginStats = "pr",
                   modelTerms = list("x1", "x3", "f1", c("x3", "x3")), turningPoints = TRUE, predMargins = TRUE)
  expect_equal(th_values(rt$predMargins, "est"), ft$margins$pr$pred_margins$estimate, tolerance = 1e-12)
  expect_identical(rt$predMargins$getCell(rowKey = "pr|fac:2:f1:Low", "eq")$value, "Pr(ytr* > 0)")
  expect_equal(th_values(rt$turningPoints, "est"), ft$turning_points$estimate, tolerance = 1e-12)
  # Interval Regression with no statistic ticked: no predictive margins, the Notice
  ri <- raidermetrics::intreg(th_int, lowerBound = "ylo", upperBound = "yhi", covs = c("x1", "x3"), factors = "f1",
                              predMargins = TRUE)
  expect_false(ri$predMargins$visible)
  expect_true("Predictive margins are computed for the statistics ticked under Marginal Effects. Tick at least one to see them." %in%
              th_notices(ri))
  # a statistic ticked but no factors: the other analyses' Notice
  rn <- raidermetrics::intreg(th_int, lowerBound = "ylo", upperBound = "yhi", covs = c("x1", "x3"), meXb = TRUE, predMargins = TRUE)
  expect_false(rn$predMargins$visible)
  expect_true("There are no factors in the model, so there are no predictive margins." %in% th_notices(rn))
  # a main-effects model: 1.0.0's footnotes on the marginal effects
  me <- raidermetrics::intreg(th_int, lowerBound = "ylo", upperBound = "yhi", covs = c("x1", "x3"), factors = "f1", meXb = TRUE)
  expect_false(any(grepl("every term containing it", th_table_notes(me$meXb))))
})


# ------------------------------------------- .init() on zero rows, every analysis
# The engine's rows in .init() (Section 14.2, item 3), on zero rows as
# jamovi gives them: the coefficient keys equal the fit's on the full data
# (Ordered Regression's in the user's order, Section 4), and the AME rows
# equal the fit's
test_that(".init() on zero rows builds the fit's rows with terms, in every analysis", {
  mt <- list("x1", "x2", "x3", "f1", c("x1", "f1"), c("x3", "x3"))
  tf <- list(list(var = "x2", fn = "ihs"))
  check <- function(an, d, opts, fit, ame = fit$ame$key) {
    a <- get(paste0(an, "Class"))$new(options = do.call(get(paste0(an, "Options"))$new, opts), data = d[0, ])
    a$init()
    expect_identical(unlist(a$results$coefs$rowKeys), fit$coefs$key, info = an)
    if (!is.null(ame))
      expect_identical(unlist(a$results[[if (an %in% c("tobitreg", "truncatedreg", "intreg")) "meXb" else "ame"]]$rowKeys), ame, info = an)
  }
  base <- list(covs = c("x1", "x2", "x3"), factors = "f1", modelTerms = mt, transforms = tf)
  tr <- list(x2 = "ihs")
  check("binreg", th_bin, c(base, list(dep = "ybin", eventLevel = NULL)),
        binreg_fit(th_bin, "ybin", c("x1", "x2", "x3"), "f1", modelTerms = mt, transforms = tr))
  check("fracreg", th_frac, c(base, list(dep = "yfrac")),
        fracreg_fit(th_frac, "yfrac", c("x1", "x2", "x3"), "f1", modelTerms = mt, transforms = tr))
  fc <- countreg_fit(th_cnt, "ycnt", c("x1", "x2", "x3"), "f1", modelTerms = mt, transforms = tr)
  check("poissonreg", th_cnt, c(base, list(dep = "ycnt")), fc)
  check("nbreg", th_cnt, c(base, list(dep = "ycnt")),
        countreg_fit(th_cnt, "ycnt", c("x1", "x2", "x3"), "f1", model = "nb2", modelTerms = mt, transforms = tr))
  fo <- ordreg_fit(th_ord, "yord", c("x1", "x2", "x3"), "f1", modelTerms = mt, transforms = tr)
  check("ordreg", th_ord, c(base, list(dep = "yord")), fo, ame = fo$ame$key)
  check("mnreg", th_mn, c(base, list(dep = "ymn", baseLevel = NULL)),
        mnreg_fit(th_mn, "ymn", c("x1", "x2", "x3"), "f1", modelTerms = mt, transforms = tr), ame = NULL)
  ft <- limreg_fit(th_tob, "ycens", c("x1", "x2", "x3"), "f1", lower = 0, marginStats = "xb", modelTerms = mt, transforms = tr)
  check("tobitreg", th_tob, c(base, list(dep = "ycens", lowerOn = TRUE, lower = 0, meXb = TRUE)), ft, ame = ft$margins$xb$ame$key)
  fu <- limreg_fit(th_tob, "ytr", c("x1", "x2", "x3"), "f1", model = "truncated", lower = 0, marginStats = "xb", modelTerms = mt,
                   transforms = tr)
  check("truncatedreg", th_tob, c(base, list(dep = "ytr", lowerOn = TRUE, lower = 0, meXb = TRUE)), fu, ame = fu$margins$xb$ame$key)
  fi <- limreg_fit(th_int, NULL, c("x1", "x2", "x3"), "f1", model = "interval", lowerBound = "ylo", upperBound = "yhi",
                   marginStats = "xb", modelTerms = mt, transforms = tr)
  check("intreg", th_int, c(base, list(lowerBound = "ylo", upperBound = "yhi", meXb = TRUE)), fi, ame = fi$margins$xb$ame$key)
})

test_that("Conditional marginal effects ticked before either variable is chosen: cme_unused, in every analysis (X8, D2)", {
  # In the panel the checkbox comes first; with neither box filled the
  # specification is still one specification, not a list of them
  txt <- "Conditional marginal effects need a focal variable and a moderator from the model, different from each other."
  mt <- list("x1", "x2", c("x1", "x2"))
  run <- function(fn, d, ...) {
    res <- fn(d, covs = c("x1", "x2"), modelTerms = mt, cme = TRUE, cmeDiff = TRUE, ...)
    expect_true(txt %in% th_notices(res), info = deparse(substitute(fn)))
    expect_false(res$cme$visible, info = deparse(substitute(fn)))
    expect_false(res$cmeDiff$visible, info = deparse(substitute(fn)))
  }
  run(raidermetrics::ols, th_ols, dep = "y")
  run(raidermetrics::binreg, th_bin, dep = "ybin", eventLevel = NULL)
  run(raidermetrics::fracreg, th_frac, dep = "yfrac")
  run(raidermetrics::poissonreg, th_cnt, dep = "ycnt")
  run(raidermetrics::nbreg, th_cnt, dep = "ycnt")
  run(raidermetrics::ordreg, th_ord, dep = "yord")
  run(raidermetrics::mnreg, th_mn, dep = "ymn", baseLevel = NULL)
  run(raidermetrics::tobitreg, th_tob, dep = "ycens", lowerOn = TRUE, lower = 0, meXb = TRUE)
  run(raidermetrics::truncatedreg, th_tob, dep = "ytr", lowerOn = TRUE, lower = 0, meXb = TRUE)
  run(raidermetrics::intreg, th_int, lowerBound = "ylo", upperBound = "yhi", meXb = TRUE)
  run(raidermetrics::panelreg, th_panel, dep = "y", unit = "id", time = "t")
  # the estimator alone: the empty specification gives the code
  fit <- ols_fit(th_ols, "y", c("x1", "x2"), modelTerms = mt, cme = list(focal = NULL, moderator = NULL, values = numeric(0)))
  expect_true("cme_unused" %in% note_codes(fit))
  expect_null(fit$cme)
})
