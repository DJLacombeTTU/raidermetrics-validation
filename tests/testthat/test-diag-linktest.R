# test-diag-linktest.R
#
# The link test (DIAGNOSTICS_SPEC.md, Section 4.6; R/diag_link.R) in every
# analysis that has it, against pipelines 89 (Binary) and 91 (the others)
# under the decision rule: Stata's references (linktest with the analysis's
# vce() and limits typed, or the do-file's refit after fracreg and intreg:
# V1-F, V1-G; the judged reference) and the independent R references. Every
# SE and weight case, the exposure (Q-K2: eta includes the log exposure, the
# refit has none), the terms model; the cases with no link test; an
# intercept-only model. Also Poisson's goodness of fit on a non-integer
# outcome against pipeline 91 (Q-P1; Section 4.5: unchanged).

link_ref <- function(file, model, case, spec) {
  x <- terms_read_ref(file)
  r <- x[x$model == model & x$case == case & x$spec == spec & x$block == "link", ]
  stats::setNames(r$value, paste(r$term, r$quantity, sep = "|"))
}
v_link <- function(l) {
  r <- l$rows
  c(stats::setNames(r$estimate, paste0(r$term, "|b")), stats::setNames(r$se, paste0(r$term, "|se")),
    stats::setNames(r$z, paste0(r$term, "|stat")), stats::setNames(r$p, paste0(r$term, "|p")))
}
expect_link <- function(l, files, model, case, spec, label) {
  expect_length(l$notes, 0)
  a <- v_link(l)
  for (file in files) {
    ref <- link_ref(file, model, case, spec)
    expect_length(ref, 8)
    pr <- grepl("[|]p$", names(ref))
    expect_parity(a[names(ref)[!pr]], ref[!pr], paste(label, file))
    expect_parity(a[names(ref)[pr]], ref[pr], paste(label, file, "p"), p_rule = TRUE)
  }
}
codes_of <- function(notes) vapply(notes, function(nt) nt$code, character(1))
lt_read <- function(name) {
  d <- haven::read_dta(validation_path("data", paste0(name, ".dta")))
  labs <- sort(attr(d$f1, "labels"))
  d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
  as.data.frame(haven::zap_labels(d))
}
se_of <- function(cs) if (cs == "pw") "robust" else cs
case_args <- function(cs) list(seType = se_of(cs), cluster = if (cs == "cluster") "cluster_id", weights = if (cs == "pw") "w")
L89 <- c("stata_diag_binreg.dta", "r_diag_binreg.rds")
L91 <- c("stata_diag_linktest.dta", "r_diag_linktest.rds")
c2 <- c("x1", "x2")

test_that("Binary Regression's link test against pipeline 89: both links, every SE and weight case, the simulated and terms data", {
  b <- lt_read("sim_binary")
  run <- function(d, link, cs, covs = c2, ...) {
    a <- c(list(d, "ybin", covs, "f1", link = link, eventLevel = "1"), case_args(cs), list(...))
    binreg_diag_link(do.call(binreg_diag_design, c(list(do.call(binreg_fit, a)), a)))
  }
  for (link in c("logit", "probit")) {
    for (cs in c("oim", "robust", "cluster", "pw")) expect_link(run(b, link, cs), L89, link, cs, "bundled", paste(link, cs))
    expect_link(run(lt_read("sim_diag_binary"), link, "oim"), L89, link, "oim", "diag", paste(link, "diag"))
  }
  expect_link(run(lt_read("sim_terms_binary"), "logit", "oim", modelTerms = list("x1", "x2", "f1", c("x1", "x2"), c("x1", "x1"))),
              L89, "logit", "oim", "terms", "logit terms")
})

test_that("Fractional, Poisson and NB2 link tests against pipeline 91, every case, with the exposure (V0-A, V1-G; Q-K2)", {
  fr <- lt_read("sim_fractional")
  for (link in c("logit", "probit")) for (cs in c("robust", "cluster", "pw")) {
    a <- c(list(fr, "stock_share", c2, "f1", link = link), case_args(cs))
    l <- fracreg_diag_link(do.call(fracreg_diag_design, c(list(do.call(fracreg_fit, a)), a)))
    expect_link(l, L91, paste0("fracreg_", link), cs, "bundled", paste("fracreg", link, cs))
  }
  cn <- lt_read("sim_count")
  for (m in c("poisson", "nb2")) for (cs in c("oim", "robust", "cluster", "pw")) {
    a <- c(list(cn, "late_payments", c2, "f1", exposure = "months_observed", model = m), case_args(cs))
    dd <- do.call(countreg_diag_design, c(list(do.call(countreg_fit, a)), a))
    expect_link(countreg_diag_link(dd), L91, m, cs, "bundled", paste(m, cs))
  }
  # eta includes the log exposure: the same as an offset of log(months)
  cn$lm <- log(cn$months_observed)
  a1 <- list(cn, "late_payments", c2, "f1", exposure = "months_observed", model = "poisson")
  a2 <- list(cn, "late_payments", c2, "f1", offset = "lm", model = "poisson")
  l1 <- countreg_diag_link(do.call(countreg_diag_design, c(list(do.call(countreg_fit, a1)), a1)))
  l2 <- countreg_diag_link(do.call(countreg_diag_design, c(list(do.call(countreg_fit, a2)), a2)))
  expect_parity(v_link(l1), v_link(l2), "exposure against offset")
})

test_that("the Tobit family's and the ordered models' link tests against pipeline 91, every case (Q-K1, Q-K3)", {
  tb <- lt_read("sim_tobit")
  tr <- lt_read("sim_truncated")
  od <- lt_read("sim_ordinal")
  for (cs in c("oim", "robust", "cluster", "pw")) {
    for (mm in c("tobit", "interval", "truncated")) {
      base <- switch(mm,
        tobit = list(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15),
        interval = list(tb, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi"),
        truncated = list(tr, "assets_k", c2, "f1", model = "truncated", lower = 250))
      f <- do.call(limreg_fit, c(base, case_args(cs), list(marginStats = character(0))))
      dd <- do.call(limreg_diag_design, c(list(f), base, case_args(cs)))
      expect_link(limreg_diag_link(dd), L91, mm, cs, "bundled", paste(mm, cs))
    }
    for (link in c("logit", "probit")) {
      a <- c(list(od, "y_ord", c2, "f1", link = link), case_args(cs))
      l <- ordreg_diag_link(do.call(ordreg_diag_design, c(list(do.call(ordreg_fit, a)), a)))
      expect_link(l, L91, paste0("o", link), cs, "bundled", paste0("o", link, " ", cs))
    }
  }
})

test_that("no link test for zero inflation or the generalized ordered model; an intercept-only model is blank", {
  cn <- lt_read("sim_count")
  az <- list(cn, "late_payments_zi", c2, "f1", model = "poisson", zeroInflated = TRUE, inflCovs = "x2")
  expect_null(do.call(countreg_diag_design, c(list(do.call(countreg_fit, az)), az)))
  expect_null(countreg_diag_link(NULL))
  od <- lt_read("sim_ordinal")
  ag <- list(od, "y_ord", "x2", "f1", vary = "x1")
  expect_null(do.call(ordreg_diag_design, c(list(do.call(ordreg_fit, ag)), ag)))
  b <- lt_read("sim_binary")
  a0 <- list(b, "ybin", character(0), character(0), eventLevel = "1")
  l0 <- binreg_diag_link(do.call(binreg_diag_design, c(list(do.call(binreg_fit, a0)), a0)))
  expect_true(all(is.na(l0$rows$estimate)))
  expect_identical(codes_of(l0$notes), "diag_no_regressors")
  tb <- lt_read("sim_tobit")
  a1 <- list(tb, "contrib_pct", character(0), character(0), model = "tobit", lower = 0, upper = 15)
  d1 <- do.call(limreg_diag_design, c(list(do.call(limreg_fit, c(a1, list(marginStats = character(0))))), a1))
  expect_identical(codes_of(limreg_diag_link(d1)$notes), "diag_no_regressors")
  ao <- list(od, "y_ord", character(0), character(0))
  expect_identical(codes_of(ordreg_diag_link(do.call(ordreg_diag_design, c(list(do.call(ordreg_fit, ao)), ao)))$notes),
                   "diag_no_regressors")
})

test_that("Poisson's goodness of fit on a non-integer outcome agrees with pipeline 91 (Q-P1; unchanged)", {
  tc <- terms_read_data("count")
  f <- countreg_fit(tc, "ynonint", c2, "f1", model = "poisson", seType = "oim")
  act <- c(chi2_d = f$fit$deviance, p_d = f$fit$deviance_p, chi2_p = f$fit$pearson, p_p = f$fit$pearson_p, df = f$fit$gof_df)
  for (file in L91) {
    x <- terms_read_ref(file)
    r <- x[x$model == "poisson" & x$spec == "nonint" & x$block == "gof", ]
    ref <- stats::setNames(r$value, r$quantity)
    expect_parity(act[c("chi2_d", "chi2_p", "df")], ref[c("chi2_d", "chi2_p", "df")], paste("gof", file))
    expect_parity(act[c("p_d", "p_p")], ref[c("p_d", "p_p")], paste("gof", file, "p"), p_rule = TRUE)
  }
})
