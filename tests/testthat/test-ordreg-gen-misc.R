# test-ordreg-gen-misc.R
#
# Tests 4 and 6 (ORDINAL_SPEC.md, Section 5) for the generalized model that
# need no Stata reference: the pre-fit separation check (its criterion,
# complete and quasi-complete, an indicator's 0-rows, zero weights, and its
# absence from the proportional odds model), the C2c combination rejection
# and the data it returns, the Brant test's guard against a split separated
# by a combination, the close-bounds log probabilities, odds ratios by
# threshold, the Vary box's single-use rule, and the constraint test's rank
# check.

d <- read_sim_ordinal()
e <- ordreg_gen_edge_data(ordreg_edge_data(d))

test_that("the pre-fit check: a covariate that alone separates a split, completely or quasi-completely", {
  d2 <- d
  # x_sep is below every row above category 2 exactly for the rows in categories 1 and 2
  d2$x_sep <- ifelse(d2$y_ord <= 2, d2$x1 - 20, d2$x1)
  for (link in c("logit", "probit")) {
    err <- expect_reject(ordreg_fit(d2, "y_ord", "x2", "f1", vary = "x_sep", link = link), "separation_vary")
    p <- err$data$pairs
    expect_identical(p$threshold_label, "2|3")
    expect_identical(p$variable, "x_sep")
    expect_true(is.na(p$level))
    expect_identical(p$complete, TRUE)
  }
  # A tie at the cut: quasi-complete
  d3 <- d2
  i <- which(d3$y_ord <= 2)[1]
  d3$x_sep[i] <- min(d3$x_sep[d3$y_ord > 2])
  err <- expect_reject(ordreg_fit(d3, "y_ord", "x2", "f1", vary = "x_sep"), "separation_vary")
  expect_identical(err$data$pairs$complete, FALSE)
  # One row on the wrong side ends it, unless its weight is zero (dropped)
  d4 <- d2
  j <- which(d4$y_ord > 2)[1]
  d4$x_sep[j] <- -40
  fit <- ordreg_fit(d4, "y_ord", "x2", "f1", vary = "x_sep", seType = "robust", weights = "w")
  expect_s3_class(fit, "raidermetrics_ordreg")
  d4$w0 <- d4$w
  d4$w0[j] <- 0
  expect_reject(ordreg_fit(d4, "y_ord", "x2", "f1", vary = "x_sep", seType = "robust", weights = "w0"), "separation_vary")
  # The proportional odds model is not subject to it: x_sep in Covariates
  # separates one split only, and the shared slope is identified by the others
  po <- ordreg_fit(d2, "y_ord", c("x_sep", "x2"), "f1")
  expect_s3_class(po, "raidermetrics_ordreg")
})

test_that("the pre-fit check: an indicator whose 0-rows lie on one side, and a factor level, named as a level", {
  d2 <- d
  # z = 1 for every row in category 1 and for some others: its 0-rows all lie above split 1
  d2$z <- as.numeric(d2$y_ord == 1 | d2$x1 > 0.5)
  err <- expect_reject(ordreg_fit(d2, "y_ord", "x2", "f1", vary = "z"), "separation_vary")
  expect_identical(err$data$pairs$threshold_label, "1|2")
  # f_mid's level Edge only lies wholly in category 3: every threshold
  err <- expect_reject(ordreg_fit(e, "y_ord", c("x1", "x2"), vary = "f_mid"), "separation_vary")
  p <- err$data$pairs
  expect_identical(unique(p$variable), "f_mid")
  expect_identical(unique(p$level), "Edge only")
  expect_identical(p$threshold_label, c("1|2", "2|3", "3|4", "4|5"))
})

test_that("C2c: two columns separating one split together are rejected after fitting, naming both", {
  for (link in c("logit", "probit")) {
    err <- expect_reject(ordreg_fit(e, "y_c2", factors = "f1", vary = c("x1", "x2"), link = link), "separation_vary_combination")
    p <- err$data$pairs
    expect_identical(p$variable, c("x1", "x2"))
    expect_identical(p$threshold_label, c("1|2", "1|2"))
    expect_identical(err$data$method, "c2c")
    s <- err$data$diagnostics
    expect_true(s$c1 && s$c2c && !s$c2a && !s$c2b)
    expect_lt(s$min_rel_info, 1e-10)
    expect_identical(as.numeric(err$data$n), as.numeric(s$n_boundary_thr[1]))
    # Neither alone, nor with only x1 varying, nor under proportional odds
    fit <- ordreg_fit(e, "y_c2", "x2", "f1", vary = "x1", link = link)
    expect_gt(fit$fit$separation$min_rel_info, 1e-2)
    expect_s3_class(ordreg_fit(e, "y_c2", c("x1", "x2"), "f1", link = link), "raidermetrics_ordreg")
  }
})

test_that("the Brant test is unavailable when a combination separates a split (its binary fits' C2c)", {
  fit <- ordreg_fit(e, "y_c2", c("x1", "x2"), "f1")
  expect_identical(fit$brant$status, "unavailable")
  expect_identical(fit$brant$threshold, 1L)
  expect_null(fit$brant$table)
})

test_that("close bounds: the log probability from the width agrees with exact or integrated values", {
  lp <- raidermetrics:::ordreg_log_prob
  for (link in c("logit", "probit")) {
    for (m in c(-30, -8, -1, 0, 0.7, 8, 30)) {
      for (h in c(1e-12, 1e-8, 1e-5, 4.9e-4)) {
        u <- m + h
        l <- m - h
        # The density integrated over the interval the doubles l and u bound
        # (their width u - l, not the nominal 2h), scaled by f(m)
        lf <- if (link == "logit") function(t) stats::dlogis(t, log = TRUE) else function(t) stats::dnorm(t, log = TRUE)
        ref <- log(stats::integrate(function(t) exp(lf(t) - lf(m)), l, u, rel.tol = 1e-13)$value) + lf(m)
        expect_lt(abs(lp(u, l, link) - ref), 1e-9, label = paste(link, m, h))
      }
    }
    # The two methods agree where they meet (u - l = 1e-3)
    for (m in c(-6, 0.3, 6)) {
      a <- lp(m + 0.5e-3 * (1 + 1e-9), m - 0.5e-3 * (1 + 1e-9), link)
      b <- lp(m + 0.5e-3 * (1 - 1e-9), m - 0.5e-3 * (1 - 1e-9), link)
      expect_lt(abs(a - b), 1e-8, label = paste(link, "switch", m))
    }
  }
})

test_that("odds ratios by threshold are exp of the coefficients; a variable cannot be in two boxes", {
  npo <- read_sim_ordinal("sim_ordinal_npo")
  fit <- ordreg_fit(npo, "y_ord", "x1", "f1", vary = "x2")
  expect_identical(fit$odds_ratios$estimate, exp(fit$coefs$estimate))
  expect_identical(fit$odds_ratios$threshold, fit$coefs$threshold)
  expect_identical(fit$coefs$threshold_label[fit$coefs$term_key == "cov:x2"], c("1|2", "2|3", "3|4", "4|5"))
  expect_null(ordreg_fit(npo, "y_ord", "x1", "f1", vary = "x2", link = "probit")$odds_ratios)
  expect_reject(ordreg_fit(npo, "y_ord", c("x1", "x2"), "f1", vary = "x2"), "variable_repeated")
  expect_reject(ordreg_fit(npo, "y_ord", "x1", "f1", vary = 3), "bad_argument")
})

test_that("the clustered constraint test is missing, with a note, when its variance lacks full rank", {
  # With 3 clusters the clustered variance has rank at most G - 1 = 2, below
  # the q = 3 constraints of x2 varying over five categories
  fit <- ordreg_fit(e, "y_ord", "x1", "f1", vary = "x2", seType = "cluster", cluster = "g3")
  ct <- fit$fit$constraint_test
  expect_identical(ct$type, "Wald")
  expect_true(is.na(ct$chi2))
  expect_true(is.na(ct$p))
  expect_identical(ct$df, 3L)
  expect_true(is.na(ct$f$stat))
  expect_identical(ct$f$df2, 2L)
  expect_null(ct$note)
  note <- fit$notes[[match("constraint_test_rank", note_codes(fit))]]
  expect_identical(note$data$G, 3L)
  expect_identical(note$data$q, 3L)
  expect_identical(note$data$rank, 2L)
  # Full rank with 6 clusters: the statistic is reported and there is no note
  fit6 <- ordreg_fit(e, "y_ord", "x1", "f1", vary = "x2", seType = "cluster", cluster = "g6")
  expect_true(is.finite(fit6$fit$constraint_test$chi2))
  expect_false("constraint_test_rank" %in% note_codes(fit6))
  expect_named(fit6$fit$constraint_test, c("type", "chi2", "df", "p", "f"))
})
