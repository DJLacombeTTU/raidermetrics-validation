# test-limreg-interval-edge.R
#
# The edge cases of interval regression (TOBIT_SPEC.md, Section 5, test I-4),
# from script 62's sim_interval_edge and script 63's codes: every case gives
# its code (bounds_order, interval_fit, scale_not_identified,
# separation_split, separation_combination, perfect_fit), agreeing with 63b's
# R classification; level_open drops the level and fits; every case whose
# estimate exists matches 63b's R reference and, where judged, the Stata
# reference limml (coefficients and ln sigma with SEs, z and p, ll and N)
# under CONVENTIONS 7's rule; the notes of the data rules (rows_dropped,
# all_exact, collinear_omitted, the weight steps, few_clusters); ex_near, a
# maximum near sigma -> infinity, reaches the references' ll.

e <- read_sim_interval_edge()
st <- read_int_stata("stata_limreg_interval_edge.dta")
re <- readRDS(validation_path("reference", "r_limreg_interval_edge.rds"))
codes <- function(f) vapply(f$notes, `[[`, "", "code")
note <- function(f, code) f$notes[[match(code, codes(f))]]

test_that("every edge case's code agrees with scripts 63 and 63b", {
  expect_identical(sort(unique(e$case)), sort(re$classification$case))
  for (cs in unique(e$case)) {
    x <- int_edge_case(e, st, cs)
    expect_identical(re$classification$code[re$classification$case == cs], x$code)
    if (x$code %in% c("exists", "level_open")) {
      f <- int_edge_fit(x)
      expect_identical(f$fit$status, "converged")
      if (x$code == "level_open") expect_true("level_open" %in% codes(f))
    } else {
      expect_reject(int_edge_fit(x), x$code)
    }
  }
})

test_that("every case whose estimate exists matches the R reference, and the Stata reference where judged", {
  for (cs in names(re$fits)) {
    x <- int_edge_case(e, st, cs)
    f <- int_edge_fit(x)
    rf <- re$fits[[cs]]
    lev <- levels(x$d$f1)
    expect_identical(f$fit$n, as.integer(rf$N))
    for (q in c("b", "se", "z", "pvalue")) {
      a <- int_est(f, q, lev)
      keep <- if (q %in% c("z", "pvalue")) setdiff(rf$coef$term, "lnsigma") else rf$coef$term
      expect_parity(a[keep], setNames(rf$coef[[q]], rf$coef$term)[keep], paste(cs, "R", q), p_rule = q == "pvalue")
      if (x$judged) {
        sl <- st[st$case == cs & st$tool == "limml" & st$block == "coef" & st$quantity == q, ]
        expect_parity(a[keep], setNames(sl$value, sl$term)[keep], paste(cs, "Stata limml", q), p_rule = q == "pvalue")
      }
    }
    expect_parity(c(ll = f$fit$ll), c(ll = rf$ll), paste(cs, "R ll"))
    if (x$judged) {
      sll <- st$value[st$case == cs & st$tool == "limml" & st$block == "fit" & st$quantity == "ll"]
      expect_parity(c(ll = f$fit$ll), c(ll = sll), paste(cs, "Stata ll"))
    }
  }
})

test_that("the data rules give their notes", {
  fit <- function(cs) int_edge_fit(int_edge_case(e, st, cs))
  expect_identical(note(fit("ed_missing"), "rows_dropped")$data$n, 5L)
  expect_true("all_exact" %in% codes(fit("ed_exact")))
  expect_identical(note(fit("ed_collin"), "collinear_omitted")$data$keys, "cov:x3")
  expect_identical(note(fit("ed_xmiss"), "rows_dropped")$data$n, 25L)
  expect_identical(note(fit("ed_wmiss"), "rows_dropped")$data$n, 5L)
  expect_identical(note(fit("ed_wzero"), "zero_weights_dropped")$data$n, 5L)
  expect_identical(note(fit("ed_wneg"), "negative_weights_dropped")$data$n, 1L)
  expect_identical(note(fit("ed_fewcl"), "few_clusters")$data$G, 3L)
  for (cs in c("ex_lev", "ex_lev_up")) {
    f <- fit(cs)
    n <- note(f, "level_open")
    expect_identical(n$data$level, "4")
    expect_identical(n$data$n, 20L)
    expect_identical(n$data$side, if (cs == "ex_lev") "no_lower" else "no_upper")
    expect_identical(f$fit$n, 300L)
    expect_identical(f$coefs$omit_reason[f$coefs$key == raidermetrics:::term_key_fac("f1", "4")], "open")
  }
  err <- expect_reject(fit("ed_order"), "bounds_order")
  expect_identical(err$data$n, 3L)
  expect_identical(err$data$row, 6L)
  expect_identical(c(err$data$lo, err$data$hi), c(10, 5))
})

test_that("the rejections carry their diagnostics", {
  fit <- function(cs) int_edge_fit(int_edge_case(e, st, cs))
  err <- expect_reject(fit("ex_sig0"), "interval_fit")
  expect_gt(err$data$diagnostics$d_h, 0)
  err <- expect_reject(fit("ex_pf"), "perfect_fit")
  expect_gt(err$data$diagnostics$d_h, 0)
  err <- expect_reject(fit("ex_const"), "scale_not_identified")
  expect_lte(abs(err$data$diagnostics$boundary$D_rel), 1e-10)
  err <- expect_reject(fit("ex_gap"), "scale_not_identified")
  expect_lt(err$data$diagnostics$boundary$D_rel, 0)
  err <- expect_reject(fit("ex_wflip"), "scale_not_identified")
  expect_lt(err$data$diagnostics$boundary$D_rel, 0)
  expect_gt(fit("ex_wflip_unw")$fit$boundary$D_rel, 0)
  err <- expect_reject(fit("ex_split"), "separation_split")
  expect_identical(err$data$variable, "xc")
  err <- expect_reject(fit("ex_comb"), "separation_combination")
  expect_setequal(err$data$keys, c("cov:xa", "cov:xb"))
  # the boundary test's D on ex_near is I0's (design 7, replication 349)
  expect_equal(fit("ex_near")$fit$boundary$D_rel, re$classification$D_rel[re$classification$case == "ex_near"], tolerance = 1e-6)
})
