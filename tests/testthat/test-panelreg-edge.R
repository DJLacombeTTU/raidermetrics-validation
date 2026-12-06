# test-panelreg-edge.R
#
# panelreg_fit() on the edge cases of sim_panel_edge (PANEL_SPEC.md,
# Section 5, test P-4): each case's rejection or Notice code, with its data,
# against script 69b's code table; and every fit script 69 judges against
# Stata's (script 69) and the R reference's (script 69b) under CONVENTIONS
# 7's rule.

se <- as.data.frame(haven::read_dta(validation_path("reference", "stata_panel_edge_behavior.dta")))
re <- readRDS(validation_path("reference", "r_panel_edge.rds"))
XT <- list(covs = c("income_k", "debt_ratio"), factors = "employment")
XA <- list(covs = c("income_k", "debt_ratio", "educ_yrs"), factors = c("employment", "region"))

run <- function(case, est, x = XT, se_type = "model", weights = NULL, unit = "household", extra = NULL, ...) {
  d <- pnl_edge_data(case)
  panelreg_fit(d, "savings_pct", unit, "year", c(x$covs, extra), x$factors, est, seType = se_type, weights = weights, ...)
}
reject_of <- function(expr) tryCatch({ expr; NULL }, raidermetrics_reject = function(e) e)
codes_of <- function(f) vapply(f$notes, `[[`, "", "code")
note_of <- function(f, code) Filter(function(n) n$code == code, f$notes)[[1]]$data

# A judged fit against Stata's and R's references
expect_edge_fit <- function(f, key) {
  cf <- strsplit(key, ":")[[1]]
  s <- se[se$case == cf[1] & se$fit == cf[2], ]
  r <- re$fits[[key]]
  a <- pnl_est(f, "b")
  sb <- s[s$quantity == "b", ]
  ref_s <- setNames(sb$value, pnl_key(sb$term)); ref_s <- ref_s[!is.na(names(ref_s))]
  expect_parity(a, ref_s, paste(key, "Stata b"))
  expect_parity(a, setNames(r$b, pnl_key(names(r$b))), paste(key, "R b"))
  sv <- s[s$quantity == "V", ]
  expect_parity_vcov(pnl_est_vcov(f$vcov), pnl_vcov_ref(sv$term, sv$col, sv$value), paste(key, "Stata V"))
  rv <- r$V
  expect_parity_vcov(pnl_est_vcov(f$vcov), setNames(as.vector(rv), paste(rep(pnl_key(rownames(rv)), times = ncol(rv)),
                                                                          rep(pnl_key(colnames(rv)), each = nrow(rv)), sep = "|")), paste(key, "R V"))
  vc <- f$varcomp
  a2 <- c(N = f$fit$n, N_g = f$fit$n_units, sigma_u = vc$sigma_u, sigma_e = vc$sigma_e, rho = vc$rho,
          r2_w = f$fit$r2_w, N_clust = if (f$fit$se_type == "cluster") f$fit$n_clusters else NA)
  a2 <- a2[!vapply(a2, is.null, TRUE)]; a2 <- unlist(a2); a2 <- a2[!is.na(a2)]
  for (q in intersect(names(a2), names(r$stats))) {
    expect_parity(a2[q], r$stats[q], paste(key, "R", q))
    sq <- s$value[s$quantity == q]
    if (length(sq)) expect_parity(a2[q], setNames(sq[1], q), paste(key, "Stata", q))
  }
}

test_that("the codes table of script 69b names every case", {
  expect_setequal(unique(re$codes$case), c("dup", "noninteger", "step2", "nopairs", "singletons", "oneunit", "negsu", "hneg", "tinv",
                                           "wvary", "wzero", "wneg", "constunit", "textunit", "fewunits", "missing", "collinear",
                                           "constcov", "absentlevel"))
})

test_that("dup: a repeated unit-time pair is rejected, naming the unit and the time", {
  e <- reject_of(run("dup", "fe"))
  expect_identical(e$code, "duplicate_unit_time")
  expect_identical(e$data$n_units, 1L)
  expect_identical(e$data$unit, "1")
  expect_equal(e$data$time, 2019)
})

test_that("noninteger: a time value that is not whole is rejected, with its value and row", {
  e <- reject_of(run("noninteger", "pooled", XA))
  expect_identical(e$code, "time_not_integer")
  expect_equal(e$data$n, 1L)
  expect_equal(e$data$value, 2020.5)
  expect_equal(e$data$row, 6L)
})

test_that("step2: the period is 2; first differences and fixed effects match the references", {
  f <- run("step2", "fd")
  expect_equal(f$panel$period, 2)
  expect_equal(f$panel$fd_pairs, 90)
  expect_false("fd_rows_without_previous" %in% codes_of(f))
  expect_edge_fit(f, "step2:fd_d2")
  expect_edge_fit(run("step2", "fe"), "step2:fe")
})

test_that("nopairs: no consecutive observations reject first differences", {
  e <- reject_of(run("nopairs", "fd"))
  expect_identical(e$code, "fd_no_pairs")
  expect_equal(e$data$period, 1)
})

test_that("singletons: fixed effects and random effects have no within degrees of freedom", {
  e <- reject_of(run("singletons", "fe"))
  expect_identical(e$code, "fe_no_df")
  expect_equal(c(e$data$N, e$data$n), c(30, 30))
  e <- reject_of(run("singletons", "re", XA))
  expect_identical(e$code, "re_no_within_df")
  expect_equal(c(e$data$N, e$data$n), c(30, 30))
})

test_that("oneunit: one unit is rejected", {
  e <- reject_of(run("oneunit", "fe"))
  expect_identical(e$code, "too_few_units")
  expect_equal(e$data$n, 1)
})

test_that("negsu: a negative unit variance is set to 0, random effects equals pooled OLS, LM is 0", {
  x <- list(covs = c("income_k", "debt_ratio"), factors = character(0))
  f <- run("negsu", "re", x)
  expect_true("sigma_u_zero" %in% codes_of(f))
  expect_lt(note_of(f, "sigma_u_zero")$value, 0)
  expect_equal(f$varcomp$sigma_u, 0)
  expect_equal(f$varcomp$theta, 0)
  expect_edge_fit(f, "negsu:re")
  expect_edge_fit(run("negsu", "pooled", x), "negsu:pool")
  expect_equal(f$tests$lm$stat, 0)
  expect_equal(f$tests$lm$p, 1)
  expect_equal(re$fits[["negsu:xttest0"]]$stats[["lm"]], 0)
})

test_that("hneg: the classic Hausman test with sigmamore is positive where the plain one is negative", {
  x <- list(covs = c("income_k", "debt_ratio"), factors = character(0))
  f <- run("hneg", "fe", x, hausman = TRUE)
  expect_edge_fit(f, "hneg:fe")
  expect_edge_fit(run("hneg", "re", x), "hneg:re")
  h <- f$tests$hausman
  expect_identical(h$form, "classic")
  expect_identical(h$status, "ok")
  s <- se[se$case == "hneg" & se$fit == "haus_sigmamore", ]
  expect_parity(c(chi2 = h$stat, p = h$p), setNames(s$value[match(c("chi2", "p"), s$quantity)], c("chi2", "p")), "hneg sigmamore Stata")
  expect_parity(c(chi2 = h$stat), c(chi2 = re$fits[["hneg:haus_sigmamore"]]$stats[["chi2"]]), "hneg sigmamore R")
  expect_lt(se$value[se$case == "hneg" & se$fit == "haus_plain" & se$quantity == "chi2"], 0)
})

test_that("tinv: only time-invariant covariates leave fixed effects no slope and the Mundlak correction no mean", {
  x <- list(covs = "educ_yrs", factors = "region")
  f <- run("tinv", "fe", x)
  expect_true(all(c("time_invariant_omitted", "no_time_varying") %in% codes_of(f)))
  expect_true(is.na(f$fit$test_stat))
  g <- run("tinv", "re", x, mundlak = TRUE)
  expect_true("mundlak_none" %in% codes_of(g))
  expect_null(g$tests$mundlak)
  expect_equal(nrow(g$means), 0)
  h <- run("tinv", "re", x, hausman = TRUE)
  expect_true("hausman_none" %in% codes_of(h))
  expect_identical(h$tests$hausman$status, "none")
})

test_that("wvary: weights that vary within units are rejected, with the count and the first unit", {
  e <- reject_of(run("wvary", "fe", se_type = "cluster", weights = "hh_weight"))
  expect_identical(e$code, "weights_vary_within_unit")
  expect_equal(e$data$n_units, 3)
  expect_identical(e$data$unit, "1")
})

test_that("wzero and wneg: zero and negative weights are dropped with their notes; the fit matches", {
  f <- run("wzero", "fe", se_type = "cluster", weights = "hh_weight")
  expect_equal(note_of(f, "zero_weights_dropped")$n, 4)
  expect_edge_fit(f, "wzero:fe")
  g <- run("wneg", "fe", se_type = "cluster", weights = "hh_weight")
  expect_equal(note_of(g, "negative_weights_dropped")$n, 4)
  d <- pnl_edge_data("wneg")
  g0 <- panelreg_fit(d[d$household != 2, ], "savings_pct", "household", "year", XT$covs, XT$factors, "fe", weights = "hh_weight")
  expect_equal(pnl_est(g, "b"), pnl_est(g0, "b"), tolerance = 1e-12)
  expect_equal(pnl_est(g, "se"), pnl_est(g0, "se"), tolerance = 1e-12)
  expect_equal(g$fit$n_units, 29)
})

test_that("constunit, textunit, fewunits, missing: the fits match the references, with their notes", {
  expect_edge_fit(run("constunit", "fe"), "constunit:fe")
  expect_edge_fit(run("constunit", "re", XA), "constunit:re")
  f <- run("textunit", "fe", unit = "household_txt")
  expect_edge_fit(f, "textunit:fe")
  f <- run("fewunits", "fe", se_type = "cluster")
  expect_equal(note_of(f, "few_clusters")$G, 12)
  expect_edge_fit(f, "fewunits:fe")
  f <- run("missing", "fe")
  expect_equal(note_of(f, "rows_dropped")$n, 4)
  expect_edge_fit(f, "missing:fe")
  expect_edge_fit(run("missing", "re", XA), "missing:re")
})

test_that("collinear and constcov: the covariate is omitted with the right code; the fits match", {
  f <- run("collinear", "fe", extra = "extra")
  expect_identical(note_of(f, "collinear_omitted")$keys, "cov:extra")
  expect_edge_fit(f, "collinear:fe")
  f <- run("collinear", "pooled", XA, extra = "extra")
  expect_identical(note_of(f, "collinear_omitted")$keys, "cov:extra")
  expect_edge_fit(f, "collinear:pool")
  f <- run("constcov", "fe", extra = "extra")
  expect_identical(note_of(f, "time_invariant_omitted")$keys, "cov:extra")
  expect_edge_fit(f, "constcov:fe")
  f <- run("constcov", "pooled", XA, extra = "extra")
  expect_identical(note_of(f, "collinear_omitted")$keys, "cov:extra")
  expect_edge_fit(f, "constcov:pool")
})

test_that("absentlevel: the first level present is the reference, with the levels notes; the fits match", {
  f <- run("absentlevel", "fe")
  expect_true(all(c("levels_absent", "reference_changed") %in% codes_of(f)))
  expect_identical(f$fit$reference_levels[["employment"]], "Part-time")
  expect_edge_fit(f, "absentlevel:fe")
  expect_edge_fit(run("absentlevel", "re", XA), "absentlevel:re")
})
