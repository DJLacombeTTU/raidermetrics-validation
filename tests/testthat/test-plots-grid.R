# test-plots-grid.R
#
# The grid engine (DIAGNOSTICS_SPEC.md, Sections 5.1 to 5.3; R/plot_grid.R)
# against pipeline 92's committed references under the decision rule
# (Stata's stata_diag_grids.dta, the judged reference, and the independent
# r_diag_grids.rds): Linear, Binary, Fractional, Poisson, NB2, ZIP, ZINB, the
# Tobit family and Panel Regression on the terms data in every SE and weight
# case (the margins plot averaged and at the means, lines by a factor and by
# a moderator, a log-term axis; the effect plot with a covariate, a log
# moderator, a focal factor and a factor moderator; every scale), and the
# bundled-data cases. Also the counts plot equal to the frequency table and
# to pipeline 92's shares, the Q-Q and ROC points against pipelines 87 and
# 89, the identification and log-domain rules, and a custom range. Ordered
# and Multinomial Regression: test-plots-grid-ord.R and
# test-plots-grid-mnp-1.R and -2.R.

pl_A <- list(covs = pl_covs, factors = pl_factors, modelTerms = pl_terms, transforms = pl_tr)
pl_case_args <- function(cs) list(seType = pl_se(cs), cluster = if (grepl("cluster", cs)) "cluster_id", weights = if (grepl("pw", cs)) "w")

# One terms-data case: fit, context, blocks, both references
pl_run <- function(family, model, case, data, fitfun, ctxfun, eqs, args) {
  a <- c(list(data), args)
  fit <- do.call(fitfun, a)
  pc <- do.call(ctxfun, c(list(fit), a))
  pl_expect(pl_blocks(pc, eqs, levels(data$f1)), family, model, case, "dg", paste(model, case))
}
tob4 <- c(xb = "xb", ystar = "ystar", e = "e", pr = "pr")

test_that("Linear Regression's grids against pipeline 92, every SE and weight case", {
  for (cs in c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")) {
    d <- pl_terms_data("ols", "y", cs)
    se <- if (cs %in% c("classical", "hc1", "hc3")) cs else if (cs == "pw_hc1") "hc1" else "cluster"
    pl_run("linear", "ols", cs, d, ols_fit, ols_plot_context, "",
           c(list("y"), pl_A, list(seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(cs, "pw")) "w")))
  }
})

test_that("Binary and Fractional Regression's grids against pipeline 92, both links, every case", {
  for (fam in c("binary", "fractional")) for (link in c("logit", "probit")) {
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      yv <- if (fam == "binary") "ybin" else "yfrac"
      d <- pl_terms_data(fam, yv, cs)
      if (fam == "binary") {
        pl_run(fam, link, cs, d, binreg_fit, binreg_plot_context, "", c(list(yv), pl_A, list(link = link, eventLevel = "1"), pl_case_args(cs)))
      } else {
        pl_run(fam, link, cs, d, fracreg_fit, fracreg_plot_context, "", c(list(yv), pl_A, list(link = link), pl_case_args(cs)))
      }
    }
  }
})

test_that("the count models' grids against pipeline 92: Poisson, NB2, ZIP and ZINB, every case", {
  for (model in c("poisson", "nb2", "zip", "zinb")) {
    zi <- model %in% c("zip", "zinb")
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      yv <- if (zi) "yzi" else "ycnt"
      d <- pl_terms_data(if (zi) "zi" else "count", yv, cs, "months")
      extra <- list(exposure = "months", model = if (model %in% c("poisson", "zip")) "poisson" else "nb2")
      if (zi) extra <- c(extra, list(zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"))
      pl_run(if (zi) "zi" else "count", model, cs, d, countreg_fit, countreg_plot_context, "", c(list(yv), pl_A, extra, pl_case_args(cs)))
    }
  }
})

test_that("the Tobit family's grids against pipeline 92: every statistic, every limit combination and case", {
  for (cs in c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim", "nzlow_oim",
               "nzlower_oim")) {
    lim <- sub("_.*$", "", cs)
    d <- pl_terms_data("tobit", "ycens", cs)
    nz <- lim %in% c("nzlow", "nzlower")
    if (nz) d$ycens <- pmax(d$ycens, 1)
    lims <- list(lower = if (lim != "upper") (if (nz) 1 else 0), upper = if (!(lim %in% c("lower", "nzlower"))) 4)
    pl_run("limreg", "tobit", cs, d, limreg_fit, limreg_plot_context, tob4,
           c(list("ycens"), pl_A, list(model = "tobit"), lims, pl_case_args(cs)))
  }
  for (cs in c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster")) {
    d <- pl_terms_data("tobit", "ytr", cs)
    pl_run("limreg", "truncated", cs, d, limreg_fit, limreg_plot_context, c(xb = "xb", e = "e", pr = "pr"),
           c(list("ytr"), pl_A, list(model = "truncated", lower = 0), pl_case_args(sub("lower_", "", cs))))
  }
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    d <- pl_terms_data("interval", "x1", cs)
    pl_run("interval", "intreg", cs, d, limreg_fit, limreg_plot_context, tob4,
           c(list(NULL), pl_A, list(model = "interval", lowerBound = "ylo", upperBound = "yhi", lower = 0, upper = 4), pl_case_args(cs)))
  }
})

test_that("Panel Regression's grids against pipeline 92: every estimator; no margins plot under first differences (V0-E)", {
  d <- terms_read_data("panel")
  d <- d[order(d$id, d$t), ]
  est_of <- c(pool = "pooled", fe = "fe", fd = "fd", be = "be", re = "re")
  for (cs in c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw",
               "be_model", "re_model", "re_cluster")) {
    est <- est_of[[sub("_.*$", "", cs)]]
    pw <- endsWith(cs, "_pw")
    args <- c(list("y", "id", "t"), pl_A, list(estimator = est, seType = if (endsWith(cs, "_model")) "model" else "cluster",
                                               weights = if (pw) "w"))
    pl_run("panel", sub("_.*$", "", cs), cs, d, panelreg_fit, panelreg_plot_context, "", args)
  }
  fit <- panelreg_fit(d, "y", "id", "t", pl_covs, pl_factors, estimator = "fd", modelTerms = pl_terms, transforms = pl_tr)
  pc <- panelreg_plot_context(fit, d, "y", "id", "t", pl_covs, pl_factors, estimator = "fd", modelTerms = pl_terms, transforms = pl_tr)
  m <- plot_margins_data(pc, "x1")
  expect_null(m$rows)
  expect_identical(vapply(m$notes, function(n) n$code, ""), "panel_no_levels")
})

test_that("the bundled-data cases against pipeline 92 (each analysis's README example)", {
  bd <- function(f) {
    d <- haven::read_dta(validation_path("data", paste0("sim_", f, ".dta")))
    for (v in names(d)) {
      l <- attr(d[[v]], "labels")
      if (!is.null(l) && v != "mode_code") {
        l <- sort(l)
        d[[v]] <- factor(names(l)[match(as.numeric(d[[v]]), l)], levels = names(l))
      }
    }
    as.data.frame(haven::zap_labels(d))
  }
  c2 <- c("x1", "x2")
  run <- function(family, model, case, data, fitfun, ctxfun, eqs, args, c1 = "x1", cc2 = "x2") {
    a <- c(list(data), args)
    fit <- do.call(fitfun, a)
    pc <- do.call(ctxfun, c(list(fit), a))
    pl_expect(pl_blocks(pc, eqs, bundled = TRUE, c1 = c1, c2 = cc2), family, model, case, "bundled", paste(model, case, "bundled"))
  }
  for (cs in c("classical", "hc1")) run("linear", "ols", cs, bd("ols"), ols_fit, ols_plot_context, "", list("y", c2, "f1", seType = cs))
  run("binary", "logit", "oim", bd("binary"), binreg_fit, binreg_plot_context, "", list("ybin", c2, "f1", eventLevel = "1"))
  for (cs in c("oim", "robust")) run("fractional", "logit", cs, bd("fractional"), fracreg_fit, fracreg_plot_context, "",
                                     list("stock_share", c2, "f1", seType = cs))
  cnt <- bd("count")
  for (model in c("poisson", "nb2", "zip", "zinb")) {
    zi <- model %in% c("zip", "zinb")
    for (cs in if (model %in% c("poisson", "zip")) c("oim", "robust") else "oim") {
      a <- list(if (zi) "late_payments_zi" else "late_payments", c2, "f1", exposure = "months_observed",
                model = if (model %in% c("poisson", "zip")) "poisson" else "nb2", seType = cs)
      if (zi) a <- c(a, list(zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"))
      run(if (zi) "zi" else "count", model, cs, cnt, countreg_fit, countreg_plot_context, "", a)
    }
  }
  tb <- bd("tobit")
  run("limreg", "tobit", "oim", tb, limreg_fit, limreg_plot_context, tob4, list("contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15))
  run("limreg", "truncated", "oim", bd("truncated"), limreg_fit, limreg_plot_context, c(xb = "xb", e = "e", pr = "pr"),
      list("assets_k", c2, "f1", model = "truncated", lower = 250))
  run("interval", "intreg", "oim", tb, limreg_fit, limreg_plot_context, tob4,
      list(NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi", lower = 0, upper = 15))
  pn <- pnl_data("b")
  for (cs in c("fe_model", "fe_cluster")) {
    run("panel", "fe", cs, pn, panelreg_fit, panelreg_plot_context, "",
        list("savings_pct", "household", "year", c("income_k", "debt_ratio", "educ_yrs"), c("employment", "region"),
             seType = if (cs == "fe_model") "model" else "cluster"), c1 = "income_k", cc2 = "debt_ratio")
  }
})

test_that("the counts plot is the frequency table, and its predicted shares are pipeline 92's", {
  check <- function(fit, model, case, spec, family) {
    st <- plot_counts_state(fit)
    expect_identical(st$table, fit$freq$table)
    expect_identical(st$K, fit$freq$K)
    x <- terms_read_ref("r_diag_grids.rds")
    r <- x[x$family == family & x$model == model & x$case == case & x$spec == spec & x$block == "cnt" & x$quantity == "b", ]
    pr <- stats::setNames(r$value[r$col == "pr"], r$term[r$col == "pr"])
    ge <- stats::setNames(r$value[r$col == "ge"], r$term[r$col == "ge"])
    tb <- st$table
    K <- st$K
    ref <- c(pr[as.character(tb$k[!tb$or_more])], ge[as.character(K)])
    expect_parity(stats::setNames(tb$predicted, tb$count), stats::setNames(unname(ref), tb$count), paste(model, case, spec, "counts"))
  }
  d <- pl_terms_data("count", "ycnt", "oim", "months")
  for (model in c("poisson", "nb2")) {
    a <- c(list(d, "ycnt"), pl_A, list(exposure = "months", model = model, seType = "oim"))
    check(do.call(countreg_fit, a), model, "oim", "dg", "count")
  }
  dz <- pl_terms_data("zi", "yzi", "oim", "months")
  for (model in c("zip", "zinb")) {
    a <- c(list(dz, "yzi"), pl_A, list(exposure = "months", model = if (model == "zip") "poisson" else "nb2", seType = "oim",
                                       zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"))
    check(do.call(countreg_fit, a), model, "oim", "dg", "zi")
  }
  # a non-integer Poisson outcome: no frequency table, so no counts plot
  tc <- terms_read_data("count")
  fn <- countreg_fit(tc, "ynonint", c("x1", "x2"), "f1", seType = "oim")
  expect_null(plot_counts_state(fn))
})

test_that("the Q-Q points and the ROC points are V2's and V3's, against pipelines 87 and 89", {
  d <- read_sim_pw()
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = "classical")
  dd <- ols_diag_design(fit, d, "y", c("x1", "x2"), "f1", seType = "classical")
  q <- plot_qq_state(dd)
  x <- terms_read_ref("stata_diag_ols.dta")
  r <- x[x$spec == "bundled" & x$case == "classical" & x$block == "qq", ]
  i <- as.integer(r$term)
  expect_parity(stats::setNames(q$x[i[r$quantity == "x"]], paste0("x", i[r$quantity == "x"])),
                stats::setNames(r$value[r$quantity == "x"], paste0("x", i[r$quantity == "x"])), "Q-Q x")
  expect_parity(stats::setNames(q$y[i[r$quantity == "y"]], paste0("y", i[r$quantity == "y"])),
                stats::setNames(r$value[r$quantity == "y"], paste0("y", i[r$quantity == "y"])), "Q-Q y")
  # weighted: no Q-Q plot
  fw <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1", weights = "w")
  expect_null(plot_qq_state(ols_diag_design(fw, d, "y", c("x1", "x2"), "f1", seType = "hc1", weights = "w")))
  b <- haven::read_dta(validation_path("data", "sim_binary.dta"))
  labs <- sort(attr(b$f1, "labels"))
  b$f1 <- factor(names(labs)[match(as.numeric(b$f1), labs)], levels = names(labs))
  b <- as.data.frame(haven::zap_labels(b))
  fb <- binreg_fit(b, "ybin", c("x1", "x2"), "f1", eventLevel = "1")
  db <- binreg_diag_design(fb, b, "ybin", c("x1", "x2"), "f1", eventLevel = "1")
  ro <- plot_roc_state(db)
  x <- terms_read_ref("stata_diag_binreg.dta")
  r <- x[x$model == "logit" & x$spec == "bundled" & x$block == "rocpts", ]
  j <- as.integer(r$term)
  expect_parity(stats::setNames(c(ro$sens[j[r$quantity == "sens"]], ro$fpr[j[r$quantity == "fpr"]]),
                                c(paste0("s", j[r$quantity == "sens"]), paste0("f", j[r$quantity == "fpr"]))),
                stats::setNames(c(r$value[r$quantity == "sens"], r$value[r$quantity == "fpr"]),
                                c(paste0("s", j[r$quantity == "sens"]), paste0("f", j[r$quantity == "fpr"]))), "ROC points")
  expect_equal(ro$area, binreg_diag_roc(db)$area, tolerance = 0)
  fbw <- binreg_fit(b, "ybin", c("x1", "x2"), "f1", eventLevel = "1", seType = "robust", weights = "w")
  expect_null(plot_roc_state(binreg_diag_design(fbw, b, "ybin", c("x1", "x2"), "f1", eventLevel = "1", seType = "robust", weights = "w")))
})

test_that("the identification rule, the log-domain rule and a custom range (Section 5.1; edge rows D12, D14, D17)", {
  d <- pl_terms_data("ols", "y", "classical")
  # an empty cell of f1 x f2: the line of that f1 level is blank
  lv1 <- levels(d$f1)
  lv2 <- levels(d$f2)
  de <- d[!(d$f1 == lv1[3] & d$f2 == lv2[length(lv2)]), ]
  fit <- do.call(ols_fit, c(list(de, "y"), pl_A, list(seType = "classical")))
  pc <- do.call(ols_plot_context, c(list(fit, de, "y"), pl_A, list(seType = "classical")))
  m <- plot_margins_data(pc, "x1", lines = "f1")
  expect_true(all(!m$rows$ok[m$rows$line == lv1[3]]))
  expect_true(all(m$rows$ok[m$rows$line != lv1[3]]))
  codes <- vapply(m$notes, function(n) n$code, "")
  expect_true("effect_not_identified" %in% codes)
  # a custom range below 0 for a logged covariate: points at or below 0 left
  # out, and the range noted as beyond the data
  fit <- do.call(ols_fit, c(list(d, "y"), pl_A, list(seType = "classical")))
  pc <- do.call(ols_plot_context, c(list(fit, d, "y"), pl_A, list(seType = "classical")))
  g <- plot_grid(pc, "income", "custom", -10, 40)
  expect_true(all(g$values > 0))
  expect_identical(sort(vapply(g$notes, function(n) n$code, "")), c("grid_extrapolates", "grid_log_domain"))
  expect_identical(length(g$values), 50L - g$notes[[2]]$data$n)
  m2 <- plot_margins_data(pc, "income", range = "custom", min = -10, max = 40)
  expect_true(all(m2$rows$ok))
  expect_identical(nrow(m2$rows), length(g$values))
  # not drawn when the axis is not a covariate of the model, or the focal
  # and moderator are the same
  expect_identical(plot_margins_data(pc, "f1")$notes[[1]]$code, "cme_unused")
  expect_identical(plot_effect_data(pc, "x1", "x1")$notes[[1]]$code, "cme_unused")
  # a custom range within the data: no note
  expect_length(plot_grid(pc, "x1", "custom", -1, 1)$notes, 0)
})

test_that("zero inflation: a covariate of the inflation equation only is drawn as 1.1.0's CME table takes it (V6, edge rows D01, D02)", {
  # plot_grid() and plot_lines() read a covariate's transformation as 1.1.0
  # does, "none" outside the count equation's term record; they stopped with
  # "subscript out of bounds" before (V6's edge rows D01 and D02)
  d <- utils::read.csv(validation_path("data", "sim_count.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1)
  args <- list(exposure = "months_observed", zeroInflated = TRUE, inflCovs = c("x1", "x2"), inflFactors = "f1")
  f <- do.call(countreg_fit, c(list(d, "late_payments_zi", "x1", NULL), args, list(cme = list(focal = "x1", moderator = "x2"))))
  pc <- do.call(countreg_zi_plot_context, c(list(f, d, "late_payments_zi", "x1", NULL), args))
  expect_identical(plot_transform(pc, "x2"), "none")
  m <- plot_margins_data(pc, "x2")
  expect_identical(nrow(m$rows), 50L)
  expect_true(all(m$rows$ok) && all(is.finite(m$rows$se)))
  ml <- plot_margins_data(pc, "x1", lines = "x2")
  expect_identical(length(unique(ml$rows$line)), 3L)
  # the effect plot of x1 across x2, its ends set at the table's first and
  # last moderator values: equal to 1.1.0's Conditional Marginal Effects
  cm <- f$cme
  e <- plot_effect_data(pc, "x1", "x2", "custom", min(cm$at_value), max(cm$at_value))
  ends <- e$rows[c(1, nrow(e$rows)), ]
  ref <- cm[order(cm$at_value), ][c(1, nrow(cm)), ]
  expect_equal(ends$estimate, ref$estimate, tolerance = 1e-10)
  expect_equal(ends$se, ref$se, tolerance = 1e-10)
  # an intercept-only count equation: x1 and x2 enter through the inflation
  # equation alone
  f0 <- do.call(countreg_fit, c(list(d, "late_payments_zi", character(0), NULL), args))
  p0 <- do.call(countreg_zi_plot_context, c(list(f0, d, "late_payments_zi", character(0), NULL), args))
  expect_true(all(plot_margins_data(p0, "x1")$rows$ok))
  expect_true(all(plot_effect_data(p0, "x1", "x2")$rows$ok))
})

test_that("zero inflation at the boundary pi -> 0: the plots and elasticities are the plain model's, as 1.1.0's margins (V6, D12)", {
  # NB2 with intercept-only inflation on x1 moved to |x1| + 1: the inflation
  # intercept goes to minus infinity, and 1.1.0 reports phase 1's plain fit
  # (inflation_boundary). The zero-inflated context stopped on the omitted
  # inflation intercept; the plain model's context is used instead
  d <- utils::read.csv(validation_path("data", "sim_count.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1)
  d$x1 <- abs(d$x1) + 1
  zi <- list(exposure = "months_observed", model = "nb2", zeroInflated = TRUE, inflCovs = character(0))
  fz <- do.call(countreg_fit, c(list(d, "late_payments_zi", c("x1", "x2"), "f1"), zi))
  expect_true(isTRUE(fz$fit$inflation_boundary))
  pz <- do.call(countreg_plot_context, c(list(fz, d, "late_payments_zi", c("x1", "x2"), "f1"), zi))
  fp <- countreg_fit(d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2")
  pp <- countreg_plot_context(fp, d, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2")
  mz <- plot_margins_data(pz, "x1", lines = "f1")$rows
  expect_true(all(mz$ok))
  expect_equal(mz, plot_margins_data(pp, "x1", lines = "f1")$rows, tolerance = 1e-12)
  expect_equal(plot_effect_data(pz, "x1", "x2")$rows, plot_effect_data(pp, "x1", "x2")$rows, tolerance = 1e-12)
  ez <- el_compute(pz, c("eyex", "dyex", "eydx"), "average", pz$df)$table
  expect_true(all(ez$ok))
  expect_equal(ez, el_compute(pp, c("eyex", "dyex", "eydx"), "average", pp$df)$table, tolerance = 1e-12)
})
