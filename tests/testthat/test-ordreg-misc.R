# test-ordreg-misc.R
#
# Tests 4 and 6 (ORDINAL_SPEC.md, Section 5), proportional odds, the cases
# that need no Stata reference: the outcome's coding (numeric, factor,
# ordered factor, recoded values), rejections of bad input, names and labels
# with special characters, ordered-factor predictors, weights rescaled or all
# 1, numerical stability in both tails, convergence, and hard rule 6 (the
# estimator files call no jmvcore and hold no user-facing text).

d <- read_sim_ordinal()
base_fit <- function(data = d, dep = "y_ord_f", ...) ordreg_fit(data, dep, c("x1", "x2"), "f1", ...)

test_that("a numeric, factor or ordered-factor outcome gives the same fit, and so do recoded numeric values", {
  for (link in c("logit", "probit")) {
    ref <- base_fit(link = link)
    d2 <- d
    d2$y_ordered <- factor(d$y_ord_f, levels = y_levels_ord, ordered = TRUE)
    d2$y_half <- d$y_ord / 2 + 0.25
    d2$y_gap <- d$y_ord^2
    d2$y_neg <- d$y_ord - 3
    for (dep in c("y_ord", "y_ordered", "y_half", "y_gap", "y_neg")) {
      fit <- base_fit(d2, dep, link = link)
      expect_identical(fit$coefs$estimate, ref$coefs$estimate, label = paste(link, dep))
      expect_identical(fit$thresholds$estimate, ref$thresholds$estimate, label = paste(link, dep))
      expect_identical(fit$ame$se, ref$ame$se, label = paste(link, dep))
    }
    expect_identical(ref$thresholds$label, paste(y_levels_ord[-5], y_levels_ord[-1], sep = "|"))
    expect_identical(base_fit(d2, "y_neg", link = link)$thresholds$label, c("-2|-1", "-1|0", "0|1", "1|2"))
  }
})

test_that("the outcome rules: two categories, one, more than 100 rejected; more than 20 noted; empty level noted", {
  e <- ordreg_edge_data(d)
  expect_reject(base_fit(e, "y2"), "dep_two_categories")
  expect_reject(base_fit(e, "y_const"), "dep_constant")
  err <- expect_reject(base_fit(e, "y120"), "dep_too_many_categories")
  expect_identical(err$data$k, 120L)
  f25 <- base_fit(e, "y25")
  expect_true("dep_many_categories" %in% note_codes(f25))
  expect_identical(f25$fit$k_cat, 25L)
  expect_false("dep_many_categories" %in% note_codes(base_fit()))
  # A factor outcome with a level that has no rows: dropped, thresholds relabeled
  sub <- d[d$y_ord != 3, ]
  fe <- base_fit(sub)
  expect_true("empty_category" %in% note_codes(fe))
  n <- fe$notes[[match("empty_category", note_codes(fe))]]
  expect_identical(n$data$categories, "Neutral")
  expect_identical(fe$thresholds$label, c("Strongly disagree|Disagree", "Disagree|Agree", "Agree|Strongly agree"))
  expect_identical(n$data$thresholds, fe$thresholds$label)
  # A numeric outcome missing a value has no empty category
  expect_false("empty_category" %in% note_codes(base_fit(sub, "y_ord")))
  # Two categories left after rows are dropped
  sub2 <- d[d$y_ord %in% c(2, 4), ]
  expect_reject(base_fit(sub2), "dep_two_categories")
})

test_that("bad input is rejected with a code", {
  expect_reject(base_fit(weights = "w"), "weights_se_not_allowed")
  expect_reject(base_fit(link = "cloglog"), "bad_argument")
  expect_reject(base_fit(seType = "hc3"), "bad_argument")
  expect_reject(base_fit(ciWidth = 100), "bad_argument")
  expect_reject(base_fit(maxIter = -1), "bad_argument")
  expect_reject(base_fit(seType = "cluster"), "cluster_missing")
  expect_reject(base_fit(d[d$x1 > 100, ]), "no_rows")
  d2 <- d
  d2$y_chr <- as.character(d$y_ord_f)
  expect_reject(base_fit(d2, "y_chr"), "dep_not_ordinal")
  d2$y_inf <- ifelse(seq_len(nrow(d)) == 1, Inf, d$y_ord)
  # an infinite outcome is treated as missing (1.1.0, INTERACTIONS_SPEC.md,
  # Section 5.1; until then non_finite)
  expect_identical(get_note(base_fit(d2, "y_inf"), "infinite_as_missing")$data, list(variable = "y_inf", n = 1L))
  expect_reject(ordreg_fit(d, "y_ord", c("x1", "x1")), "variable_repeated")
  expect_reject(ordreg_fit(d, "y_ord", "nope"), "variable_not_found")
  d2$one_clust <- 1
  expect_reject(base_fit(d2, seType = "cluster", cluster = "one_clust"), "too_few_clusters")
})

test_that("names and labels with spaces and accents, and ordered-factor predictors", {
  e_acute <- intToUtf8(233)
  d2 <- d
  names(d2)[names(d2) == "x1"] <- paste0("x one ", e_acute)
  d2$f1 <- factor(as.character(d$f1), levels = f1_levels_ord, labels = paste0(f1_levels_ord, " ", e_acute))
  names(d2)[names(d2) == "f1"] <- "f 1"
  ref <- base_fit()
  fit <- ordreg_fit(d2, "y_ord_f", c(paste0("x one ", e_acute), "x2"), "f 1")
  expect_identical(fit$coefs$estimate, ref$coefs$estimate)
  expect_identical(fit$coefs$label[2], "x2")
  expect_identical(fit$ame$se, ref$ame$se)
  d3 <- d
  d3$f1 <- factor(d$f1, levels = f1_levels_ord, ordered = TRUE)
  expect_identical(base_fit(d3)$coefs$estimate, ref$coefs$estimate)
})

test_that("weights multiplied by 10 change nothing but the log likelihood scale; all weights 1 equal no weights", {
  for (se in c("robust", "cluster")) {
    cl <- if (se == "cluster") "cluster_id"
    a <- base_fit(seType = se, cluster = cl, weights = "w")
    d2 <- d
    d2$w10 <- 10 * d$w
    d2$w1 <- 1
    b <- base_fit(d2, seType = se, cluster = cl, weights = "w10")
    expect_parity(b$coefs$estimate, a$coefs$estimate, paste(se, "w x 10, b"))
    expect_parity(b$coefs$se, a$coefs$se, paste(se, "w x 10, se"))
    expect_parity(b$ame$se, a$ame$se, paste(se, "w x 10, AME se"))
    expect_parity(b$fit$ll, 10 * a$fit$ll, paste(se, "w x 10, ll"))
    u <- base_fit(seType = se, cluster = cl)
    o <- base_fit(d2, seType = se, cluster = cl, weights = "w1")
    expect_parity(o$coefs$se, u$coefs$se, paste(se, "all weights 1, se"))
    expect_parity(o$fit$ll, u$fit$ll, paste(se, "all weights 1, ll"))
  }
})

test_that("the interval probabilities stay finite and accurate in both tails, for both links", {
  for (link in c("logit", "probit")) {
    u <- c(-60, -40, -5, 0.5, 5, 40, 60, Inf, 3)
    l <- c(-70, -41, -6, -0.5, 4, 39, 59, 50, -Inf)
    lp <- raidermetrics:::ordreg_log_prob(u, l, link)
    expect_true(all(is.finite(lp)), label = link)
    # Symmetry of F: P(l < Z <= u) = P(-u < Z <= -l)
    expect_parity(lp, raidermetrics:::ordreg_log_prob(-l, -u, link), paste(link, "symmetry"))
    # Moderate values against the direct difference
    F <- if (link == "logit") stats::plogis else stats::pnorm
    mid <- c(3, 4, 9)
    expect_parity(exp(lp[mid]), F(u[mid]) - F(l[mid]), paste(link, "direct"))
  }
})

test_that("convergence: three more Newton steps move no estimate by 1e-9 SE; a low limit gives not_converged", {
  for (link in c("logit", "probit")) {
    fit <- base_fit(link = link)
    X <- cbind("cov:x1" = d$x1, "cov:x2" = d$x2,
               stats::setNames(as.data.frame(sapply(f1_levels_ord[-1], function(l) as.numeric(d$f1 == l))), NULL))
    X <- as.matrix(X)
    y <- as.integer(d$y_ord_f)
    A <- raidermetrics:::ordreg_bound_matrices(X, y, 5)
    theta <- c(fit$coefs$estimate, fit$thresholds$estimate)
    se <- c(fit$coefs$se, fit$thresholds$se)
    t2 <- theta
    for (s in 1:3) {
      ev <- raidermetrics:::ordreg_evaluate(t2, X, y, rep(1, nrow(d)), 5, link, A)
      t2 <- t2 + drop(solve(ev$H, ev$g))
    }
    expect_true(max(abs(t2 - theta) / se) <= 1e-9, label = link)
    err <- expect_reject(base_fit(link = link, maxIter = 1), "not_converged")
    expect_identical(err$data$iterations, 1L)
  }
})

test_that("hard rule 6: the ordered estimator files call no jmvcore and translate nothing", {
  root <- testthat::test_path("..", "..", "R")
  files <- c("ordreg_fit.R", "ordreg_ml.R", "ordreg_outcome.R", "ordreg_margins.R", "ordreg_tests.R", "ml_common.R")
  expect_true(all(file.exists(file.path(root, files))))
  for (f in files) {
    pd <- utils::getParseData(parse(file.path(root, f), keep.source = TRUE))
    expect_false(any(pd$token == "SYMBOL_PACKAGE" & pd$text == "jmvcore"), info = f)
    expect_false(any(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == "."), info = f)
  }
})
