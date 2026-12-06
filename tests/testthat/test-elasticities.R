# test-elasticities.R
#
# The general elasticities (DIAGNOSTICS_SPEC.md, Section 6; R/elasticities.R)
# against pipeline 93's committed references under the decision rule
# (Stata's stata_diag_elas.dta, the judged reference, and the independent
# r_diag_elas.rds, with r_diag_elas_mnp.rds for the multinomial probit):
# eyex, dyex and eydx of every covariate, averaged and at the means, every
# scale, in every family on the terms data (every SE and weight case) and on
# the bundled data. Where a prediction the ratio divides by is at or below 0,
# the module blanks eyex and eydx (V1-E (b)) and the references, which
# compute them as Stata does after regress and tobit, are not compared;
# dyex always is. Also: the per-row parts average to 1.1.0's own predictions
# and slopes; factors omitted; the transformed-outcome rule; first
# differences (dyex only); a covariate taking values at or below 0.

el_cache <- new.env()
el_refs <- function() {
  if (is.null(el_cache$s)) {
    el_cache$s <- terms_read_ref("stata_diag_elas.dta")
    el_cache$r <- rbind(terms_read_ref("r_diag_elas.rds"), terms_read_ref("r_diag_elas_mnp.rds"))
  }
  el_cache
}

# The module's elasticities of a context in pipeline 93's long form; blank
# rows listed apart with their reasons
el_blocks <- function(pc, eqs) {
  out <- list()
  blank <- list()
  for (at in c("average", "means")) {
    r <- el_compute(pc, at = at, df = pc$df)
    tab <- r$table
    block <- if (at == "average") "el_avg" else "el_means"
    eq <- eqs[match(tab$scale, pc$scales)]
    ok <- tab$ok
    out[[length(out) + 1]] <- rbind(
      data.frame(block = block, eq = eq[ok], term = tab$variable[ok], col = tab$kind[ok], quantity = "b", value = tab$estimate[ok]),
      data.frame(block = block, eq = eq[ok], term = tab$variable[ok], col = tab$kind[ok], quantity = "se", value = tab$se[ok]))
    if (any(!ok)) {
      blank[[length(blank) + 1]] <- data.frame(block = block, eq = eq[!ok], term = tab$variable[!ok], col = tab$kind[!ok],
                                               reason = tab$reason[!ok])
    }
  }
  list(rows = do.call(rbind, out), blank = if (length(blank)) do.call(rbind, blank) else NULL)
}

el_key <- function(d) paste(d$block, d$eq, d$term, d$col, d$quantity, sep = "|")

# Compare one case with both references; every reference key is either
# computed by the module or blank for the domain rule or under first
# differences. Returns the largest relative difference against Stata.
el_expect <- function(pc, eqs, family, model, case, spec, label) {
  m <- el_blocks(pc, eqs)
  refs <- el_refs()
  worst <- 0
  for (src in c("s", "r")) {
    x <- refs[[src]]
    r <- x[x$family == family & x$model == model & x$case == case & x$spec == spec & x$block %in% c("el_avg", "el_means"), ]
    expect_true(nrow(r) > 0, label = paste(label, src, "has reference rows"))
    ref <- stats::setNames(r$value, el_key(r))
    act <- stats::setNames(m$rows$value, el_key(m$rows))
    # every computed value has a reference
    expect_true(all(names(act) %in% names(ref)), label = paste(label, src, "computed keys referenced"))
    # every reference value is computed, or blank for the domain rule
    missing <- setdiff(names(ref), names(act))
    if (!is.null(m$blank)) {
      bk <- c(paste(el_key(cbind(m$blank, quantity = "b"))), paste(el_key(cbind(m$blank, quantity = "se"))))
      expect_true(all(missing %in% bk), label = paste(label, src, "missing keys are blank"))
      expect_true(all(m$blank$reason %in% c("domain", "no_levels", "effect_not_identified")), label = paste(label, "blank reasons"))
      # dyex is blank only for a covariate absorbed by the panel's
      # transformation (edge row D13), whose references post 0 (Stata's
      # omitted coefficient)
      expect_true(all(m$blank$col[m$blank$reason != "effect_not_identified"] %in% c("eyex", "eydx")), label = paste(label, "dyex shown"))
      ab <- m$blank[m$blank$reason == "effect_not_identified", ]
      if (nrow(ab)) {
        ak <- c(el_key(cbind(ab, quantity = "b")), el_key(cbind(ab, quantity = "se")))
        expect_true(all(ref[intersect(ak, names(ref))] == 0), label = paste(label, src, "absorbed covariates post 0"))
      }
    } else {
      expect_length(missing, 0)
    }
    expect_parity(act, ref[names(act)], paste(label, if (src == "s") "Stata" else "R"))
    if (src == "s") {
      e <- ref[names(act)]
      big <- abs(e) >= 1e-6
      worst <- max(c(abs(act - e)[big] / abs(e)[big], abs(act - e)[!big], 0), na.rm = TRUE)
    }
  }
  invisible(worst)
}

el_A <- list(covs = pl_covs, factors = pl_factors, modelTerms = pl_terms, transforms = pl_tr)
el_case_args <- function(cs) list(seType = pl_se(cs), cluster = if (grepl("cluster", cs)) "cluster_id", weights = if (grepl("pw", cs)) "w")
el_run <- function(family, model, case, data, fitfun, ctxfun, eqs, args, spec = "dg") {
  a <- c(list(data), args)
  fit <- do.call(fitfun, a)
  pc <- do.call(ctxfun, c(list(fit), a))
  el_expect(pc, eqs, family, model, case, spec, paste(model, case, spec))
}
el_tob4 <- c(xb = "xb", ystar = "ystar", e = "e", pr = "pr")

test_that("Linear, Binary and Fractional Regression's elasticities against pipeline 93, every case", {
  for (cs in c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")) {
    d <- pl_terms_data("ols", "y", cs)
    se <- if (cs %in% c("classical", "hc1", "hc3")) cs else if (cs == "pw_hc1") "hc1" else "cluster"
    el_run("linear", "ols", cs, d, ols_fit, ols_plot_context, "",
           c(list("y"), el_A, list(seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(cs, "pw")) "w")))
  }
  for (fam in c("binary", "fractional")) for (link in c("logit", "probit")) {
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      yv <- if (fam == "binary") "ybin" else "yfrac"
      d <- pl_terms_data(fam, yv, cs)
      if (fam == "binary") {
        el_run(fam, link, cs, d, binreg_fit, binreg_plot_context, "", c(list(yv), el_A, list(link = link, eventLevel = "1"), el_case_args(cs)))
      } else {
        el_run(fam, link, cs, d, fracreg_fit, fracreg_plot_context, "", c(list(yv), el_A, list(link = link), el_case_args(cs)))
      }
    }
  }
})

test_that("the count models' elasticities against pipeline 93: Poisson, NB2, ZIP and ZINB, every case", {
  for (model in c("poisson", "nb2", "zip", "zinb")) {
    zi <- model %in% c("zip", "zinb")
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      yv <- if (zi) "yzi" else "ycnt"
      d <- pl_terms_data(if (zi) "zi" else "count", yv, cs, "months")
      extra <- list(exposure = "months", model = if (model %in% c("poisson", "zip")) "poisson" else "nb2")
      if (zi) extra <- c(extra, list(zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"))
      el_run(if (zi) "zi" else "count", model, cs, d, countreg_fit, countreg_plot_context, "", c(list(yv), el_A, extra, el_case_args(cs)))
    }
  }
})

test_that("the Tobit family's elasticities against pipeline 93: every statistic, limit combination and case", {
  for (cs in c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim", "nzlow_oim",
               "nzlower_oim")) {
    lim <- sub("_.*$", "", cs)
    d <- pl_terms_data("tobit", "ycens", cs)
    nz <- lim %in% c("nzlow", "nzlower")
    if (nz) d$ycens <- pmax(d$ycens, 1)
    lims <- list(lower = if (lim != "upper") (if (nz) 1 else 0), upper = if (!(lim %in% c("lower", "nzlower"))) 4)
    el_run("limreg", "tobit", cs, d, limreg_fit, limreg_plot_context, el_tob4, c(list("ycens"), el_A, list(model = "tobit"), lims, el_case_args(cs)))
  }
  for (cs in c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster")) {
    d <- pl_terms_data("tobit", "ytr", cs)
    el_run("limreg", "truncated", cs, d, limreg_fit, limreg_plot_context, c(xb = "xb", e = "e", pr = "pr"),
           c(list("ytr"), el_A, list(model = "truncated", lower = 0), el_case_args(sub("lower_", "", cs))))
  }
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    d <- pl_terms_data("interval", "x1", cs)
    el_run("interval", "intreg", cs, d, limreg_fit, limreg_plot_context, el_tob4,
           c(list(NULL), el_A, list(model = "interval", lowerBound = "ylo", upperBound = "yhi", lower = 0, upper = 4), el_case_args(cs)))
  }
})

test_that("Ordered and Multinomial Regression's elasticities against pipeline 93: every category and case", {
  for (model in c("ologit", "oprobit", "genlogit", "genprobit")) {
    link <- if (grepl("logit", model)) "logit" else "probit"
    gen <- startsWith(model, "gen")
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      d <- pl_terms_data("ordinal", "yord", cs)
      a <- c(list("yord", if (gen) setdiff(pl_covs, "x1") else pl_covs, pl_factors), list(modelTerms = pl_terms, transforms = pl_tr,
             link = link), if (gen) list(vary = "x1"), el_case_args(cs))
      el_run("ordinal", model, cs, d, ordreg_fit, ordreg_plot_context, paste0("out", 1:4), a)
    }
  }
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    d <- pl_terms_data("multinomial", "ymn", cs)
    a <- c(list("ymn", pl_covs, pl_factors, modelTerms = pl_terms, transforms = pl_tr), el_case_args(cs))
    fit <- do.call(mnreg_fit, c(list(d), a))
    pc <- do.call(mnreg_plot_context, c(list(fit, d), a))
    el_expect(pc, paste0("out", seq_along(pc$scales)), "multinomial", "mlogit", cs, "dg", paste("mlogit", cs))
  }
})

test_that("the multinomial probit's elasticities against pipeline 93 (92d's R part), oim", {
  d <- pl_terms_data("multinomial", "ymn", "oim")
  a <- list("ymn", pl_covs, pl_factors, modelTerms = pl_terms, transforms = pl_tr, link = "probit", seType = "oim")
  fit <- do.call(mnreg_fit, c(list(d), a))
  pc <- do.call(mnreg_plot_context, c(list(fit, d), a))
  el_expect(pc, paste0("out", seq_along(pc$scales)), "multinomial", "mprobit", "oim", "dg", "mprobit oim")
})
test_that("Panel Regression's elasticities against pipeline 93: every estimator; dyex only under first differences (V0-E)", {
  d <- terms_read_data("panel")
  d <- d[order(d$id, d$t), ]
  est_of <- c(pool = "pooled", fe = "fe", fd = "fd", be = "be", re = "re")
  for (cs in c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw",
               "be_model", "re_model", "re_cluster")) {
    est <- est_of[[sub("_.*$", "", cs)]]
    pw <- endsWith(cs, "_pw")
    args <- c(list("y", "id", "t"), el_A, list(estimator = est, seType = if (endsWith(cs, "_model")) "model" else "cluster",
                                               weights = if (pw) "w"))
    el_run("panel", sub("_.*$", "", cs), cs, d, panelreg_fit, panelreg_plot_context, "", args)
  }
})

test_that("the bundled-data cases against pipeline 93 (each analysis's README example)", {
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
  run <- function(family, model, case, data, fitfun, ctxfun, eqs, args) el_run(family, model, case, data, fitfun, ctxfun, eqs, args, "bundled")
  for (cs in c("classical", "hc1")) run("linear", "ols", cs, bd("ols"), ols_fit, ols_plot_context, "", list("y", c2, "f1", seType = cs))
  run("binary", "logit", "oim", bd("binary"), binreg_fit, binreg_plot_context, "", list("ybin", c2, "f1", eventLevel = "1"))
  for (cs in c("oim", "robust")) run("fractional", "logit", cs, bd("fractional"), fracreg_fit, fracreg_plot_context, "",
                                     list("stock_share", c2, "f1", seType = cs))
  od <- bd("ordinal")
  run("ordinal", "ologit", "oim", od, ordreg_fit, ordreg_plot_context, paste0("out", 1:5), list("y_ord", c2, "f1"))
  md <- bd("multinomial")
  run("multinomial", "mlogit", "oim", md, mnreg_fit, mnreg_plot_context, paste0("out", 1:4), list("mode_code", c2, "f1"))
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
  run("limreg", "tobit", "oim", tb, limreg_fit, limreg_plot_context, el_tob4, list("contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15))
  run("limreg", "truncated", "oim", bd("truncated"), limreg_fit, limreg_plot_context, c(xb = "xb", e = "e", pr = "pr"),
      list("assets_k", c2, "f1", model = "truncated", lower = 250))
  run("interval", "intreg", "oim", tb, limreg_fit, limreg_plot_context, el_tob4,
      list(NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi", lower = 0, upper = 15))
  pn <- pnl_data("b")
  for (cs in c("fe_model", "fe_cluster")) {
    run("panel", "fe", cs, pn, panelreg_fit, panelreg_plot_context, "",
        list("savings_pct", "household", "year", c("income_k", "debt_ratio", "educ_yrs"), c("employment", "region"),
             seType = if (cs == "fe_model") "model" else "cluster"))
  }
})

test_that("the per-row parts average to 1.1.0's own predictions and slopes, in every family", {
  chk <- function(pc, label) {
    ctx <- pc$ctx
    for (st in list(te_state_data(ctx), te_state_means(ctx))) {
      w <- te_weights(ctx, st)
      Xs <- te_design(ctx, st)
      p <- pc$model$pred(Xs, w, st)
      r <- pc$rows(Xs, NULL, st)
      expect_equal(unname(colSums(r$y * w) / sum(w)), unname(as.numeric(p$est)), tolerance = 1e-12, label = paste(label, "pred"))
      Jr <- do.call(rbind, lapply(r$gy, function(G) colSums(G * w) / sum(w)))
      expect_equal(unname(Jr), unname(matrix(p$J, nrow(Jr))), tolerance = 1e-12, label = paste(label, "pred J"))
      for (v in el_covariates(pc)) {
        Ds <- te_deriv(ctx, st, v)
        sl <- pc$model$slope(Xs, Ds, w, st)
        rv <- pc$rows(Xs, Ds, st)
        expect_equal(unname(colSums(rv$s * w) / sum(w)), unname(as.numeric(sl$est)), tolerance = 1e-12, label = paste(label, v, "slope"))
        Js <- do.call(rbind, lapply(rv$gs, function(G) colSums(G * w) / sum(w)))
        expect_equal(unname(Js), unname(matrix(sl$J, nrow(Js))), tolerance = 1e-12, label = paste(label, v, "slope J"))
      }
    }
  }
  ctx_of <- function(fitfun, ctxfun, d, args) {
    a <- c(list(d), args)
    do.call(ctxfun, c(list(do.call(fitfun, a)), a))
  }
  d <- pl_terms_data("ordinal", "yord", "pw_robust")
  chk(ctx_of(ordreg_fit, ordreg_plot_context, d, c(list("yord", setdiff(pl_covs, "x1"), pl_factors, vary = "x1", weights = "w", seType = "robust"),
                                                   el_A[c("modelTerms", "transforms")])), "genlogit")
  chk(ctx_of(ordreg_fit, ordreg_plot_context, d, c(list("yord", pl_covs, pl_factors, link = "probit", weights = "w", seType = "robust"),
                                                   el_A[c("modelTerms", "transforms")])), "oprobit")
  d <- pl_terms_data("multinomial", "ymn", "pw_robust")
  chk(ctx_of(mnreg_fit, mnreg_plot_context, d, c(list("ymn", weights = "w", seType = "robust"), el_A)), "mlogit")
  d <- pl_terms_data("zi", "yzi", "pw_robust", "months")
  chk(ctx_of(countreg_fit, countreg_plot_context, d, c(list("yzi", exposure = "months", model = "nb2", zeroInflated = TRUE,
                                                            inflCovs = "x2", inflFactors = "f1", weights = "w", seType = "robust"), el_A)), "zinb")
  d <- pl_terms_data("tobit", "ycens", "two_pw_robust")
  chk(ctx_of(limreg_fit, limreg_plot_context, d, c(list("ycens", model = "tobit", lower = 0, upper = 4, weights = "w", seType = "robust"), el_A)), "tobit")
  d <- pl_terms_data("count", "ycnt", "pw_robust", "months")
  chk(ctx_of(countreg_fit, countreg_plot_context, d, c(list("ycnt", exposure = "months", weights = "w", seType = "robust"), el_A)), "poisson")
  d <- pl_terms_data("binary", "ybin", "pw_robust")
  chk(ctx_of(binreg_fit, binreg_plot_context, d, c(list("ybin", eventLevel = "1", link = "probit", weights = "w", seType = "robust"), el_A)), "probit")
})

test_that("the rules: factors omitted, a transformed outcome, the domain rule, first differences, x at or below 0", {
  d <- pl_terms_data("ols", "y", "classical")
  # the outcome shifted so that some predictions fall at or below 0
  d$y <- d$y - stats::median(d$y)
  a <- c(list(d, "y"), el_A, list(seType = "classical"))
  pc <- do.call(ols_plot_context, c(list(do.call(ols_fit, a)), a))
  r <- el_compute(pc, df = pc$df)
  codes <- vapply(r$notes, function(n) n$code, "")
  # factors have no elasticity: the note, and no factor in the table
  expect_true("elas_factors" %in% codes)
  expect_setequal(unique(r$table$variable), c("x1", "x2", "income", "wealth"))
  # Linear Regression's predictions on the terms data include values at or
  # below 0: eyex and eydx blank, with the count; dyex shown
  y <- pc$rows(te_design(pc$ctx, te_state_data(pc$ctx)), NULL)$y
  k <- sum(y <= 0)
  expect_gt(k, 0)
  expect_true(all(r$table$reason[r$table$kind != "dyex"] == "domain"))
  expect_true(all(r$table$ok[r$table$kind == "dyex"]))
  dn <- Filter(function(n) n$code == "elas_domain", r$notes)
  expect_length(dn, 1)
  expect_identical(dn[[1]]$data$k, k)
  # a model without factors: no note
  a2 <- c(list(d, "y", c("x1", "x2")), list(seType = "classical"))
  pc2 <- do.call(ols_plot_context, c(list(do.call(ols_fit, a2)), a2))
  expect_false("elas_factors" %in% vapply(el_compute(pc2)$notes, function(n) n$code, ""))
  # a log or IHS outcome: no table, elas_transformed_outcome
  dl <- pl_terms_data("ols", "y", "classical")
  dl <- dl[dl$y > 0, ]
  for (tr in c("log", "ihs")) {
    a3 <- c(list(dl, "y", c("x1", "x2")), list(seType = "classical", depTransform = tr))
    pc3 <- do.call(ols_plot_context, c(list(do.call(ols_fit, a3)), a3))
    r3 <- el_compute(pc3)
    expect_null(r3$table)
    expect_identical(vapply(r3$notes, function(n) n$code, ""), "elas_transformed_outcome")
    expect_identical(r3$notes[[1]]$data$transform, tr)
  }
  # x at or below 0 changes nothing: x1 takes negative values and its
  # elasticities are computed (the bundled binary model, every prediction
  # positive)
  b <- pl_terms_data("binary", "ybin", "oim")
  expect_true(any(b$x1 <= 0))
  ab <- c(list(b, "ybin", c("x1", "x2"), "f1"), list(eventLevel = "1"))
  rb <- el_compute(do.call(binreg_plot_context, c(list(do.call(binreg_fit, ab)), ab)))
  expect_true(all(rb$table$ok))
  # first differences: dyex only, eyex and eydx blank with elas_no_levels
  pd <- terms_read_data("panel")
  pd <- pd[order(pd$id, pd$t), ]
  ap <- c(list(pd, "y", "id", "t", c("x1", "x2")), list(estimator = "fd"))
  rp <- el_compute(do.call(panelreg_plot_context, c(list(do.call(panelreg_fit, ap)), ap)))
  expect_true(all(rp$table$ok[rp$table$kind == "dyex"]))
  expect_true(all(rp$table$reason[rp$table$kind != "dyex"] == "no_levels"))
  expect_true("elas_no_levels" %in% vapply(rp$notes, function(n) n$code, ""))
  # the kinds asked for, in the order ey/ex, dy/ex, ey/dx
  rk <- el_compute(pc2, kinds = c("eydx", "eyex"))
  expect_identical(unique(rk$table$kind), c("eyex", "eydx"))
})