# test-ordreg-brant-omitted.R
#
# The Brant test when a predictor is omitted for collinearity (ORDINAL_SPEC.md,
# OD2): on script 21's collinear model (x3 = x1 + x2, placed last) the
# package's test uses the identified slopes. Its references are Stata's brant
# on the model refit without x3 (validation/21a_stata_brant_omitted.do, case
# nox3) and Brant's formula on the identified columns in R
# (validation/23a_r_brant_omitted.R), both under the CONVENTIONS 7 rule.
# Stata's brant on the collinear model itself (case collinear) returns
# incorrect statistics; that fit enters behavior assertions only.

d <- read_sim_ordinal()
e <- ordreg_edge_data(d)
st <- as.data.frame(haven::read_dta(validation_path("reference", "stata_ordreg_brant_omitted.dta")))
for (v in c("term", "col", "strvalue", "model", "link", "se_type", "weights", "tol")) st[[v]][is.na(st[[v]])] <- ""
rr <- readRDS(validation_path("reference", "r_ordreg_brant_omitted.rds"))
fit <- ordreg_fit(e, "y_ord", c("x1", "x2", "x3"), "f1")

st_brant <- function(case) st[st$case == case & st$model == "brant", ]
st_q <- function(case, q) {
  b <- st_brant(case)
  b <- b[b$block == "brant" & b$quantity == q, ]
  setNames(as.numeric(b$value), b$term)
}

test_that("script 21a used the same x3, and both of its brant runs completed", {
  x3 <- st[st$case == "data" & st$term == "x3", ]
  expect_identical(as.numeric(sum(!is.na(e$x3))), as.numeric(x3$value[x3$quantity == "n"]))
  expect_parity(c(sum = sum(e$x3)), c(sum = as.numeric(x3$value[x3$quantity == "sum"])), "x3 sum")
  for (case in c("collinear", "nox3")) {
    f <- st[st$case == case & st$model == "ologit", ]
    expect_identical(as.numeric(f$value[f$block == "fit" & f$quantity == "rc"]), 0, label = paste(case, "fit rc"))
    expect_false(any(f$quantity == "posted_after_error"), label = case)
    b <- st_brant(case)
    expect_identical(as.numeric(b$value[b$block == "brant" & b$quantity == "rc"]), 0, label = paste(case, "brant rc"))
  }
  f <- st[st$case == "collinear" & st$model == "ologit", ]
  expect_true(grepl("o.x3", f$strvalue[f$quantity == "omitted"], fixed = TRUE))
})

test_that("the package's Brant test on the collinear model uses the identified slopes", {
  expect_identical(fit$brant$status, "ok")
  expect_identical(fit$coefs$omit_reason[fit$coefs$key == "cov:x3"], "collinear")
  expect_false("cov:x3" %in% fit$brant$table$term)
  # Against Stata's brant on the model without x3
  for (q in c("chi2", "p")) {
    expect_parity(ord_est_brant(fit, q, e), st_q("nox3", q)[names(ord_est_brant(fit, q, e))],
                  paste("nox3", q), p_rule = (q == "p"))
  }
  expect_identical(ord_est_brant(fit, "df", e)[["_all"]], st_q("nox3", "df")[["_all"]])
  # Against Brant's formula in R on the identified columns
  expect_identical(rr$term[rr$block == "omitted"], "x3")
  for (q in c("chi2", "df", "p")) {
    r <- rr[rr$block == "brant" & rr$quantity == q, ]
    expect_parity(ord_est_brant(fit, q, e), setNames(r$value, r$term), paste("R formula", q), p_rule = (q == "p"))
  }
})

test_that("Stata's brant on the collinear model differs: x1 and x2 near zero, a smaller overall statistic", {
  chi2 <- st_q("collinear", "chi2")
  p <- st_q("collinear", "p")
  expect_true(all(abs(chi2[c("x1", "x2")]) < 1e-10))
  expect_identical(unname(p[c("x1", "x2")]), c(-999, -999))
  ours <- ord_est_brant(fit, "chi2", e)
  expect_lt(chi2[["_all"]], ours[["_all"]])
  expect_identical(st_q("collinear", "df")[["_all"]], ord_est_brant(fit, "df", e)[["_all"]])
  # The factor's rows are unaffected
  expect_parity(chi2[c("2.f1", "3.f1")], st_q("nox3", "chi2")[c("2.f1", "3.f1")], "collinear factor rows")
})
