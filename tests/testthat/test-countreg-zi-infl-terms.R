# test-countreg-zi-infl-terms.R
#
# Terms in the inflation equation of zero-inflated Poisson and negative
# binomial regression (EXTENSIONS_SPEC.md, Section 4; phase Y3a) against
# pipeline 95's references: Stata (stata_zi_infl_terms.dta, its margins
# computed in Mata from the analytic derivatives, Section 7.2) and R
# (r_zi_infl_terms.rds), under CONVENTIONS 7's decision rule (helper-terms.R),
# in the form of the parity tests of pipelines 81 and 85.
#
# The specs, as the do-file's: an inflation product (infl_prod), a factor x
# covariate product (infl_fxc), a factor x factor product (infl_fxf), a
# square (infl_sq), the transformations in both equations with a transformed
# inflation-only covariate and an inflation-only variable (e1; E1, E2), and
# different terms in each equation (diff); ZIP and ZINB under oim, robust,
# cluster, pw_robust and pw_cluster, infl_prod also with the probit link
# under oim; exposure months. Compared: both equations' coefficients, ln
# alpha and their variance, the fit, the ratios, the AME, MEM and their
# point, the predictive margins, the conditional effects and their
# differences, Tests of Model Terms (both equations' terms, E4) and Tests of
# Each Variable (a variable's columns in both equations, an inflation-only
# variable's in the inflation equation, E2). A test whose restricted fit has
# no maximum is unavailable on both sides (C-1): Stata's return-code row and
# 95b's unavailable row, as 95c reads them. The edge rows y02, y03 and y06
# under oim and cluster: the coefficients, the fit, the ratios and the AME
# (y02 also the predictive margins).
#
# Edge row y02 (an empty inflation cell) is judged by the module's own rule,
# effect_not_identified, not by Stata's margins flags (Section 8.3's note):
# the module blanks exactly the margins that set a row into the empty cell.
#
# Then C-2's retried test, the module's inflation-equation messages (the
# term form of inflate_separation_split, hierarchy, cell_empty,
# term_variable_missing, collinear_omitted, log_domain for an inflation-only
# covariate, turning_point_inflation), E2's footnotes, and the invariance of
# a main-effects inflModelTerms.

zit_tn <- list("log:income" = "lninc", "ihs:wealth" = "ihsw", "log:hours" = "lnhrs")
zit_stata <- "stata_zi_infl_terms.dta"
zit_r <- "r_zi_infl_terms.rds"
zit_cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")

zit_specs <- list(
  infl_prod = list(icovs = c("x1", "x2"), ifacs = "f1", iterms = list("x1", "x2", c("x1", "x2"), "f1"),
                   cme = list(focal = "x1", moderator = "x2"), block = "cme_x1_x2", dblock = "dif_x1_x2"),
  infl_fxc = list(icovs = "x2", ifacs = "f1", iterms = list("x2", "f1", c("f1", "x2")),
                  cme = list(focal = "x2", moderator = "f1"), block = "cme_x2_f1", dblock = "dif_x2_f1"),
  infl_fxf = list(icovs = "x2", ifacs = c("f1", "f2"), iterms = list("x2", "f1", "f2", c("f1", "f2")),
                  cme = list(focal = "f1", moderator = "f2"), block = "cme_f1_f2", dblock = "dif_f1_f2"),
  infl_sq = list(icovs = c("x1", "x2"), ifacs = "f1", iterms = list("x1", c("x1", "x1"), "x2", "f1")),
  e1 = list(covs = c("x1", "wealth", "income"), transforms = list(wealth = "ihs", income = "log", hours = "log"),
            icovs = c("wealth", "income", "hours", "x2"), ifacs = character(0)),
  diff = list(terms = list("x1", "x2", "f1", c("x1", "x2")), icovs = c("x2", "x3"), ifacs = "f1",
              iterms = list("x2", c("x2", "x2"), "x3", "f1"), cme = list(focal = "x1", moderator = "x2"),
              block = "cme_x1_x2", dblock = "dif_x1_x2"),
  y02 = list(icovs = "x2", ifacs = c("f1", "f2"), iterms = list("x2", "f1", "f2", c("f1", "f2")), edge = TRUE),
  y03 = list(icovs = c("x1", "x2"), ifacs = "f1", iterms = list("x2", c("x1", "x2"), "f1"), edge = TRUE),
  y06 = list(icovs = c("treat", "x2"), ifacs = "f1", iterms = list("treat", c("treat", "treat"), "x2", "f1"), edge = TRUE)
)
zit_spec_cases <- function(spec) {
  if (isTRUE(zit_specs[[spec]]$edge)) c("oim", "cluster") else c(zit_cases, if (spec == "infl_prod") "oim_probit")
}

zit_data <- function() terms_read_data("zi")
# Edge row y02's rows: without the cell f1 = 3, f2 = 3 (95b, 95's do-file)
zit_drop_cell <- function(d) {
  codes <- attr(d, "codes")
  l1 <- names(codes$f1)[codes$f1 == "3"]
  l2 <- names(codes$f2)[codes$f2 == "3"]
  out <- d[!(d$f1 %in% l1 & d$f2 %in% l2), , drop = FALSE]
  attr(out, "codes") <- codes
  out
}

zit_fit <- function(d, model, spec, case, ...) {
  sp <- zit_specs[[spec]]
  edge <- isTRUE(sp$edge)
  base <- sub("_probit$", "", case)
  se <- sub("^pw_", "", base)
  if (spec == "y02") d <- zit_drop_cell(d)
  countreg_fit(d, "yzi", if (is.null(sp$covs)) c("x1", "x2") else sp$covs, "f1", exposure = "months",
               model = if (model == "zinb") "nb2" else "poisson", seType = se,
               cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(base, "pw_")) "w",
               zeroInflated = TRUE, inflCovs = sp$icovs, inflFactors = sp$ifacs,
               inflLink = if (endsWith(case, "_probit")) "probit" else "logit", modelTerms = sp$terms,
               transforms = sp$transforms, inflModelTerms = sp$iterms, cme = if (!edge) sp$cme,
               cmeDiff = !edge && !is.null(sp$cme), termTests = !edge, varTests = !edge, ...)
}

# A coefficient key's name with its equation, as fitpost's keepeq posts it
zit_name <- function(key, codes) {
  if (key == "lnalpha") return(c("", "/lnalpha"))
  if (startsWith(key, "eq:inflate|")) return(c("inflate", terms_canon(sub("^eq:inflate\\|", "", key), codes, zit_tn)))
  c("yzi", terms_canon(key, codes, zit_tn))
}
zit_stat <- function(r) { r$z <- r$estimate / r$se; r$p <- 2 * stats::pnorm(-abs(r$z)); r }

# A test table as the references post it: stat, df and p, and unavailable 1
# for a test whose restricted fit failed
zit_put_tests <- function(block, tab, nm) {
  terms_put_tests(block, tab, nm)
  u <- !is.na(tab$omit_reason) & tab$omit_reason == "unavailable"
  terms_put(block, "", nm[u], "", "unavailable", rep(1, sum(u)))
}

# The module's rows of one case, in the references' long form; the blank
# items
zit_rows <- function(fit, model, spec, case, codes) {
  sp <- zit_specs[[spec]]
  edge <- isTRUE(sp$edge)
  terms_rows_env$out <- list()
  cf <- fit$coefs
  nm <- t(vapply(cf$key, zit_name, c("", ""), codes = codes))
  ok <- !cf$omitted
  terms_put_table("coef", nm[ok, 1], nm[ok, 2], "", cf[ok, ], "z")
  om <- cf$omitted & cf$omit_reason %in% c("cell_empty", "collinear")
  terms_put("coef", nm[om, 1], nm[om, 2], "", "omitted", rep(1, sum(om)))
  if (model == "zinb") terms_put_table("coef", "", "/lnalpha", "", zit_stat(fit$dispersion[fit$dispersion$key == "lnalpha", ]), "z")
  vn <- vapply(rownames(fit$vcov), function(k) { x <- zit_name(k, codes); paste0(x[1], ":", x[2]) }, "")
  terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(fit$vcov))
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (startsWith(sub("^pw_", "", case), "cluster")) terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  # the ratios: the count equation's incidence-rate ratios, the inflation
  # equation and ln alpha as Stata leaves them, alpha as its diparm
  ir <- fit$irr
  iok <- !ir$omitted
  inm <- t(vapply(ir$key[iok], zit_name, c("", ""), codes = codes))
  terms_put_table("ratio", inm[, 1], inm[, 2], "", ir[iok, ], "z")
  zr <- cf[cf$equation == "inflate" & ok, ]
  znm <- t(vapply(zr$key, zit_name, c("", ""), codes = codes))
  terms_put_table("ratio", znm[, 1], znm[, 2], "", zr, "z")
  terms_put("ratio", nm[om, 1], nm[om, 2], "", "omitted", rep(1, sum(om)))
  if (model == "zinb") {
    terms_put_table("ratio", "", "/lnalpha", "", zit_stat(fit$dispersion[fit$dispersion$key == "lnalpha", ]), "z")
    al <- fit$dispersion[fit$dispersion$key == "alpha", ]
    terms_put("ratio", "_diparm1", "alpha", "", "b", al$estimate)
    terms_put("ratio", "_diparm1", "alpha", "", "se", al$se)
  }
  blank <- terms_put_margins("ame", fit$ame, fit$ame_vcov, codes, "z", "", zit_tn)
  pm <- function(f) {
    p <- fit$pred_margins[fit$pred_margins$variable == f, ]
    ids <- p$key[!p$omitted]
    terms_put_margins(paste0("pm_", f), p, fit$pm_vcov[ids, ids, drop = FALSE], codes, "z", "", zit_tn)
  }
  facs <- unique(c("f1", sp$ifacs))
  if (spec == "y02") for (f in facs) blank <- rbind(blank, pm(f))
  if (!edge) {
    blank <- rbind(blank, terms_put_margins("mem", fit$mem, fit$mem_vcov, codes, "z", "", zit_tn))
    mm <- fit$mem_means
    terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
    for (f in facs) blank <- rbind(blank, pm(f))
    if (!is.null(sp$cme)) {
      if (sp$block == "cme_x1_x2") {
        mx <- fit$cme[!duplicated(fit$cme$at), ]
        terms_put("mod_x2", "", "x2", paste0("at", mx$at), "value", mx$at_value)
      }
      blank <- rbind(blank, terms_put_cme(fit, 1, sp$block, sp$dblock, codes, "stat", zit_tn))
    }
    tt <- fit$term_tests
    tn <- vapply(tt$key, function(k) {
      if (startsWith(k, "eq:inflate|")) paste0("inflate:", terms_canon(sub("^eq:inflate\\|", "", k), codes, zit_tn))
      else terms_canon(k, codes, zit_tn)
    }, "", USE.NAMES = FALSE)
    zit_put_tests("tterm", tt, tn)
    zit_put_tests("tvar", fit$var_tests, fit$var_tests$key)
  }
  list(rows = terms_collect("zi", model, case, spec), blank = blank)
}

# The references of one case; Stata's return-code rows (a test whose
# restricted fit has no maximum, C-1) read as unavailable, as 95c reads them
zit_ref <- function(file, model, case, spec) {
  x <- terms_ref_rows(file, model, case, spec)
  rc <- x$quantity == "rc" & !grepl("^(est_|beh_|x_)", x$block)
  x$quantity[rc] <- "unavailable"
  x$value[rc] <- 1
  x
}

# Edge row y02's blanks by the module's rule: the margins that set a row into
# the empty cell f1 = 3, f2 = 3 (f1's or f2's third level), and no other
zit_y02_blanks <- function(codes) {
  l3 <- function(f) paste0(codes[[f]][[names(codes[[f]])[codes[[f]] == "3"]]], ".", f)
  sort(c(paste0("ame|", l3("f1")), paste0("ame|", l3("f2")), paste0("pm_f1|", l3("f1")), paste0("pm_f2|", l3("f2"))))
}

for (model in c("zip", "zinb")) {
  for (spec in names(zit_specs)) {
    test_that(paste("inflation-equation terms match pipeline 95:", model, spec), {
      d <- zit_data()
      codes <- attr(d, "codes")
      for (case in zit_spec_cases(spec)) {
        fit <- zit_fit(d, model, spec, case)
        r <- zit_rows(fit, model, spec, case, codes)
        lab <- paste(model, spec, case)
        st <- zit_ref(zit_stata, model, case, spec)
        rr <- zit_ref(zit_r, model, case, spec)
        expect_gt(nrow(st), 0)
        expect_gt(nrow(rr), 0)
        terms_expect_parity(r$rows, st, r$blank, paste(lab, "(Stata)"))
        terms_expect_parity(r$rows, rr, r$blank, paste(lab, "(R)"))
        if (spec == "y02") {
          expect_identical(sort(paste(r$blank$block, r$blank$term, sep = "|")), zit_y02_blanks(codes))
          expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(fit)))
        } else {
          expect_identical(nrow(r$blank), 0L)
        }
        if (!isTRUE(zit_specs[[spec]]$edge)) {
          tt <- fit$term_tests
          expect_identical(tt$equation, ifelse(startsWith(tt$key, "eq:inflate|"), "inflate", "count"))
          expect_identical(unique(tt$type), if (startsWith(case, "oim")) "LR" else "Wald")
        }
      }
    })
  }
}

test_that("C-2: ZINB, oim, infl_fxf: x2's variable test refits at the interior maximum, inflate:x2's test is unavailable", {
  d <- zit_data()
  fit <- zit_fit(d, "zinb", "infl_fxf", "oim")
  ref <- zit_ref(zit_r, "zinb", "oim", "infl_fxf")
  # Tests of Each Variable, x2 (its columns in both equations): Stata's first
  # refit stopped on a ridge at ll -2131.229; its retry from the full fit's
  # estimates and 95b reach the interior maximum, -2131.139 (Section 16.1)
  vt <- fit$var_tests[fit$var_tests$key == "x2", ]
  expect_true(is.na(vt$omit_reason))
  llr <- fit$fit$ll - vt$stat / 2
  llr_ref <- ref$value[ref$block == "fit" & ref$quantity == "ll"] -
    ref$value[ref$block == "tvar" & ref$term == "x2" & ref$quantity == "stat"] / 2
  expect_lt(abs(llr - llr_ref), 1e-6 * abs(llr_ref))
  expect_equal(round(llr, 3), -2131.139)
  expect_gt(llr, -2131.229 + 0.05)
  # Tests of Model Terms, inflate:x2: no maximum from either start on both
  # sides (C-1); the module blanks the row with term_test_unavailable
  tt <- fit$term_tests[fit$term_tests$key == "eq:inflate|cov:x2", ]
  expect_identical(tt$omit_reason, "unavailable")
  expect_true(is.na(tt$stat))
  un <- Filter(function(n) n$code == "term_test_unavailable", fit$notes)
  expect_identical(vapply(un, function(n) n$data$term, ""), "eq:inflate|cov:x2")
  expect_identical(ref$value[ref$block == "tterm" & ref$term == "inflate:x2" & ref$quantity == "unavailable"], 1)
})

# ------------------------------------------------- the inflation equation's messages

zit_one <- function(d, ...) {
  countreg_fit(d, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "poisson", seType = "oim",
               zeroInflated = TRUE, ...)
}
zit_note <- function(fit, code) Filter(function(n) n$code == code, fit$notes)

test_that("a product column that separates the zeros is rejected in its term form (W24)", {
  d <- zit_data()
  p <- d$x1 * d$x2
  cut <- stats::quantile(p, 0.8, na.rm = TRUE)
  d$yzi <- ifelse(p > cut, 0, pmax(d$yzi, 1))
  # neither x1 nor x2 alone separates
  ok <- !is.na(p) & !is.na(d$yzi)
  expect_false(min(d$x1[ok][d$yzi[ok] == 0]) >= max(d$x1[ok][d$yzi[ok] > 0]))
  e <- expect_reject(zit_one(d, inflCovs = c("x1", "x2"), inflModelTerms = list("x1", "x2", c("x1", "x2"))),
                     "inflate_separation_split")
  expect_identical(e$data$term, paste0("x1", terms_times, "x2"))
  expect_identical(e$data$key, paste0("eq:inflate|", term_key_prod("cov:x1", "cov:x2")))
  expect_identical(e$data$direction, "zeros_above")
  # an untransformed main effect keeps 1.0.0's data (the variable only)
  d2 <- zit_data()
  d2$yzi <- ifelse(d2$x2 > stats::quantile(d2$x2, 0.8, na.rm = TRUE), 0, pmax(d2$yzi, 1))
  e2 <- expect_reject(zit_one(d2, inflCovs = "x2"), "inflate_separation_split")
  expect_identical(names(e2$data), c("variable", "direction", "value", "dep"))
  expect_identical(e2$data$variable, "x2")
})

test_that("hierarchy, cell_empty, term_variable_missing and collinear_omitted carry the inflation equation", {
  d <- zit_data()
  # y03: x1 x x2 in the inflation equation without x1's main effect there
  f <- zit_fit(d, "zip", "y03", "oim")
  h <- zit_note(f, "hierarchy")
  expect_length(h, 1)
  expect_identical(h[[1]]$data$variable, "x1")
  expect_identical(h[[1]]$data$equation, "inflate")
  # y02: the empty cell of f1 x f2 in the inflation equation
  f <- zit_fit(d, "zip", "y02", "oim")
  ce <- zit_note(f, "cell_empty")
  expect_length(ce, 1)
  expect_identical(ce[[1]]$data$equation, "inflate")
  expect_identical(ce[[1]]$data$factors, c("f1", "f2"))
  # y06: treat squared, collinear with treat (0/1)
  f <- zit_fit(d, "zip", "y06", "oim")
  co <- zit_note(f, "collinear_omitted")
  expect_length(co, 1)
  expect_identical(co[[1]]$data$keys, paste0("eq:inflate|", term_key_sq("cov:treat")))
  # a term whose variable is not an inflation covariate or factor
  f <- zit_one(d, inflCovs = "x2", inflFactors = "f1", inflModelTerms = list("x2", "f1", c("x1", "x2")))
  tm <- zit_note(f, "term_variable_missing")
  expect_length(tm, 1)
  expect_identical(tm[[1]]$data$missing, "x1")
  expect_identical(tm[[1]]$data$equation, "inflate")
  expect_false(any(grepl("^eq:inflate\\|prod:", f$coefs$key)))
  # the count equation's notes keep their data (no equation field)
  f <- countreg_fit(d, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "poisson", seType = "oim",
                    zeroInflated = TRUE, inflCovs = "x2", modelTerms = list("x2", "f1", c("x1", "x2")))
  h <- zit_note(f, "hierarchy")
  expect_length(h, 1)
  expect_null(h[[1]]$data$equation)
})

test_that("an inflation-only covariate set to log is checked for its domain (log_domain)", {
  d <- zit_data()
  expect_reject(countreg_fit(d, "yzi", "x2", "f1", exposure = "months", model = "poisson", seType = "oim",
                             zeroInflated = TRUE, inflCovs = "x1", transforms = list(x1 = "log")), "log_domain")
  # a transformations row whose covariate is in neither equation
  expect_reject(countreg_fit(d, "yzi", "x2", "f1", exposure = "months", model = "poisson", seType = "oim",
                             zeroInflated = TRUE, inflCovs = "x3", transforms = list(income = "log")), "bad_argument")
  # without zero inflation, a row of an inflation-only covariate is rejected,
  # as in 1.2.1 (the owner, 2026-11-27)
  expect_reject(countreg_fit(d, "yzi", "x2", "f1", exposure = "months", model = "poisson", seType = "oim",
                             inflCovs = "income", transforms = list(income = "log")), "bad_argument")
})

test_that("a square in the inflation equation has no turning point (turning_point_inflation)", {
  d <- zit_data()
  f <- zit_fit(d, "zip", "infl_sq", "oim", turningPoints = TRUE)
  tp <- zit_note(f, "turning_point_inflation")
  expect_length(tp, 1)
  expect_identical(tp[[1]]$data$variable, "x1")
  expect_null(f$turning_points)
  # with a count-equation square, its turning point is shown as before
  f2 <- countreg_fit(d, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "poisson", seType = "oim",
                     zeroInflated = TRUE, inflCovs = c("x1", "x2"), modelTerms = list("x1", "x2", "f1", c("x2", "x2")),
                     inflModelTerms = list("x1", c("x1", "x1"), "x2"), turningPoints = TRUE)
  expect_identical(f2$turning_points$variable, "x2")
  expect_length(zit_note(f2, "turning_point_inflation"), 1)
})

test_that("Tests of Each Variable: an inflation-only variable's row and the two footnotes (E2; W19)", {
  d <- zit_data()
  f <- zit_fit(d, "zinb", "e1", "robust")
  # the AME tables' order: the count covariates, the inflation-only ones,
  # then the factors (f1, in the count equation only in spec e1)
  expect_identical(f$var_tests$key, c("x1", "wealth", "income", "hours", "x2", "f1"))
  expect_identical(f$var_tests$df, c(1L, 2L, 2L, 1L, 1L, 2L))
  only <- zit_note(f, "var_tests_inflation_only")
  expect_length(only, 1)
  expect_identical(only[[1]]$data$variables, c("hours", "x2"))
  both <- zit_note(f, "var_tests_both_equations")
  expect_identical(both[[1]]$data$variables, c("wealth", "income"))
})

test_that("inflModelTerms with exactly the main effects, in any order, is the design of NULL (Section 3.1)", {
  d <- zit_data()
  a <- list(d, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = "oim", zeroInflated = TRUE,
            inflCovs = c("x2", "x1"), inflFactors = "f1", termTests = TRUE, varTests = TRUE, cme = list(focal = "x1", moderator = "x2"))
  f0 <- do.call(countreg_fit, a)
  f1 <- do.call(countreg_fit, c(a, list(inflModelTerms = list("f1", "x1", "x2"))))
  expect_identical(f1, f0)
})
