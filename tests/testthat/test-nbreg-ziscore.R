# test-nbreg-ziscore.R
#
# The score test for zero inflation (EXTENSIONS_SPEC.md, Section 6; phase
# Y3c) against pipeline 97's references: Stata (stata_zi_score.dta, the
# test in Mata from S0's closed forms at tightly polished fits) and R
# (r_zi_score.rds, the information as E[v v'] of the full score on the
# tail-mass grid), under CONVENTIONS 7's decision rule (helper-terms.R), in
# the form of the parity tests of pipelines 95 and 96. zinbscore's rows are
# the references' cross-checks only (D-10) and are not compared.
#
# The twelve cases, as the do-file's: the README example and late_payments
# on sim_count, and 97a's data with NB2 data, NB1 data (NB1 chosen), few
# zeros, no candidates, terms as candidates (a product, a square, a factor x
# covariate product and the log of zpos, here through `transforms`), a
# candidate with missing values (the test on fewer rows than the tables), a
# collinear candidate, a degenerate level, NB1 unavailable (its P(y = 0)
# underflows), and zero-inflated data. Compared: the fit block (N, both log
# likelihoods, whether NB1 is available, the baseline chosen), the chosen
# baseline's table (the joint row, the intercept's z, each column's one-step
# z, each term's joint chi2), the joint and intercept rows at both
# baselines (the one not chosen from the module's own functions on the
# test's inputs), and the guard's statistics.

zst_stata <- "stata_zi_score.dta"
zst_r <- "r_zi_score.rds"

# 97a's data (its factors f, zf and zdeg as factors of their values) and
# sim_count (f1 by its labels, with Stata's codes)
zst_read <- function(file) {
  d <- haven::read_dta(validation_path("data", file))
  codes <- list()
  for (v in names(d)) {
    labs <- attr(d[[v]], "labels")
    if (!is.null(labs)) {
      labs <- sort(labs)
      d[[v]] <- factor(names(labs)[match(as.numeric(d[[v]]), labs)], levels = names(labs))
      codes[[v]] <- stats::setNames(as.character(labs), names(labs))
    }
  }
  d <- as.data.frame(haven::zap_labels(d))
  for (v in intersect(c("f", "zf", "zdeg"), names(d))) {
    if (is.factor(d[[v]])) next
    vals <- sort(unique(d[[v]][!is.na(d[[v]])]))
    d[[v]] <- factor(d[[v]], levels = vals)
    codes[[v]] <- stats::setNames(as.character(vals), as.character(vals))
  }
  attr(d, "codes") <- codes
  d
}
zst_data <- local({
  cache <- list()
  function(file) {
    if (is.null(cache[[file]])) cache[[file]] <<- zst_read(file)
    cache[[file]]
  }
})

zst_zc <- list(covs = c("z1", "z2", "zb"), factors = "zf")
zst_cases <- list(
  readme = list(file = "sim_count.dta", y = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", expo = "months_observed",
                icovs = c("x1", "x2", "w"), ifacs = "f1"),
  lp = list(file = "sim_count.dta", y = "late_payments", covs = c("x1", "x2"), factors = "f1", expo = "months_observed",
            icovs = c("x1", "x2", "w"), ifacs = "f1"),
  nb2 = list(y = "y_nb2", icovs = zst_zc$covs, ifacs = zst_zc$factors),
  nb1 = list(y = "y_nb1", icovs = zst_zc$covs, ifacs = zst_zc$factors),
  few = list(y = "y_few", icovs = zst_zc$covs, ifacs = zst_zc$factors),
  none = list(y = "y_nb2", icovs = character(0), ifacs = character(0)),
  terms = list(y = "y_nb2", icovs = c("z1", "z2", "zpos"), ifacs = "zf",
               iterms = list("z1", "z2", c("z1", "z2"), c("z1", "z1"), "zf", c("zf", "z2"), "zpos"), transforms = list(zpos = "log")),
  miss = list(y = "y_nb2", icovs = c("zmiss", "z2"), ifacs = character(0)),
  col = list(y = "y_nb2", icovs = c("z1", "zcol", "z2"), ifacs = character(0)),
  deg = list(y = "y_nb2", icovs = "z1", ifacs = "zdeg"),
  big = list(y = "y_big", expo = "months_big", icovs = c("z1", "z2"), ifacs = character(0)),
  zinb = list(y = "y_zinb", icovs = zst_zc$covs, ifacs = zst_zc$factors)
)
zst_tn <- list("log:zpos" = "lnzpos")

# The fit with the test on, and the inputs countreg_ziscore_core() was given
zst_fit <- function(cs, ...) {
  d <- zst_data(if (is.null(cs$file)) "sim_zi_score.dta" else cs$file)
  cap <- NULL
  core <- countreg_ziscore_core
  testthat::local_mocked_bindings(countreg_ziscore_core = function(...) {
    cap <<- list(...)
    core(...)
  }, .package = "raidermetrics")
  f <- countreg_fit(d, cs$y, if (is.null(cs$covs)) c("x1", "x2") else cs$covs, if (is.null(cs$factors)) "f" else cs$factors,
                    exposure = if (is.null(cs$expo)) "months" else cs$expo, model = "nb2", inflCovs = cs$icovs,
                    inflFactors = cs$ifacs, inflModelTerms = cs$iterms, transforms = cs$transforms, ziScore = TRUE, ...)
  names(cap)[1:7] <- c("y", "X1", "off", "Z1", "record", "terms_z", "nb2")
  list(fit = f, cap = cap, codes = attr(d, "codes"))
}

zst_canon <- function(keys, codes) terms_canon_all(sub("^eq:inflate\\|", "", keys), codes, zst_tn)

# The module's rows in the references' long form
zst_rows <- function(r, spec) {
  zs <- r$fit$ziscore
  cap <- r$cap
  terms_rows_env$out <- list()
  terms_put("fit", "", "", "", "N", zs$n)
  terms_put("fit", "", "", "", "ll_nb2", zs$ll_nb2)
  if (!is.na(zs$ll_nb1)) terms_put("fit", "", "", "", "ll_nb1", zs$ll_nb1)
  terms_put("fit", "", "", "", "nb1_ok", as.numeric(zs$nb1_ok))
  terms_put("fit", "", "", "", "chosen", if (zs$baseline == "nb1") 2 else 1)
  tab <- zs$table
  put_jz <- function(block, lm, q, zint) {
    terms_put(block, "", "all", "", "stat", lm)
    terms_put(block, "", "all", "", "df", q)
    terms_put(block, "", "all", "", "p", stats::pchisq(lm, q, lower.tail = FALSE))
    terms_put(block, "", "_cons", "", "z", zint)
    terms_put(block, "", "_cons", "", "p", 2 * stats::pnorm(-abs(zint)))
  }
  # the chosen baseline's table
  j <- tab[tab$type == "joint", ]
  terms_put("zs", "", "all", "", "stat", j$chi2)
  terms_put("zs", "", "all", "", "df", j$df)
  terms_put("zs", "", "all", "", "p", j$p)
  ic <- tab[tab$type == "intercept", ]
  terms_put("zs", "", "_cons", "", "z", ic$z)
  terms_put("zs", "", "_cons", "", "p", ic$p)
  cl <- tab[tab$type == "column" & !tab$omitted, ]
  terms_put("zs", "", zst_canon(cl$key, r$codes), "", "z", cl$z)
  terms_put("zs", "", zst_canon(cl$key, r$codes), "", "p", cl$p)
  tm <- tab[tab$type == "term" & !is.na(tab$chi2), ]
  terms_put("zs", "", zst_canon(tm$key, r$codes), "", "stat", tm$chi2)
  terms_put("zs", "", zst_canon(tm$key, r$codes), "", "df", tm$df)
  terms_put("zs", "", zst_canon(tm$key, r$codes), "", "p", tm$p)
  g <- zs$guard
  for (q in c("n0", "E0", "hmax", "neff")) terms_put("zsg", "", "", "", q, g[[q]])
  # both baselines' joint and intercept rows
  put_jz(paste0("zs_", zs$baseline), zs$lm, zs$q, zs$z_intercept)
  k <- ncol(cap$X1)
  if (zs$baseline == "nb1") {
    st <- countreg_zs_stats(cap$y, cap$X1, cap$off, cap$Z1, unname(cap$nb2$theta), "nb2")
    put_jz("zs_nb2", st$LM, st$q, st$zint)
  } else if (zs$nb1_ok) {
    one <- rep(1, length(cap$y))
    pois <- countreg_newton(countreg_poisson_start(cap$X1, cap$y, cap$off, one), cap$X1, cap$y, cap$off, one, "poisson", 300)
    nb1 <- countreg_nb1_fit(cap$X1, cap$y, cap$off, pois, 300)
    st <- countreg_zs_stats(cap$y, cap$X1, cap$off, cap$Z1, unname(nb1$theta), "nb1")
    put_jz("zs_nb1", st$LM, st$q, st$zint)
  }
  terms_collect("nbreg", "zscore", "oim", spec)
}

for (spec in names(zst_cases)) {
  test_that(paste("the score test for zero inflation matches pipeline 97:", spec), {
    r <- zst_fit(zst_cases[[spec]])
    expect_identical(r$fit$ziscore$status, "ok")
    rows <- zst_rows(r, spec)
    for (file in c(zst_stata, zst_r)) {
      ref <- terms_ref_rows(file, "zscore", "oim", spec)
      expect_gt(nrow(ref), 0)
      terms_expect_parity(rows, ref, NULL, paste(spec, if (file == zst_stata) "(Stata)" else "(R)"))
    }
  })
}

test_that("the README example reproduces S0's numbers (EXTENSIONS_SPEC.md, Section 6.10)", {
  r <- zst_fit(zst_cases$readme)
  zs <- r$fit$ziscore
  tab <- zs$table
  expect_identical(zs$baseline, "nb2")
  expect_identical(zs$q, 6L)
  # S0's numbers, at the precision S0 printed them
  expect_equal(round(zs$lm, 4), 13.0974)
  expect_equal(round(zs$z_intercept, 4), 2.2185)
  expect_equal(round(tab$z[tab$key == "eq:inflate|cov:x2"], 2), 2.42)
  expect_equal(round(tab$z[tab$key == "eq:inflate|cov:x1"], 2), 0.78)
  expect_equal(round(tab$z[tab$key == "eq:inflate|cov:w"], 2), -0.19)
  expect_equal(round(tab$chi2[tab$key == "eq:inflate|fac:2:f1"], 2), 0.20)
  expect_equal(round(tab$p[tab$type == "joint"], 3), 0.042)
  lp <- zst_fit(zst_cases$lp)$fit$ziscore
  expect_equal(round(lp$lm, 2), 2.09)
  expect_true(all(lp$table$p[lp$table$type != "intercept"] > 0.05, na.rm = TRUE))
})
