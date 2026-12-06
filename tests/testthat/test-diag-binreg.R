# test-diag-binreg.R
#
# Binary Regression's ROC area with DeLong's SE, the ROC curve's points and
# the Hosmer-Lemeshow test (DIAGNOSTICS_SPEC.md, Section 4.3;
# R/binreg_diag.R) against pipeline 89's committed references under the
# decision rule: Stata's stata_diag_binreg.dta (the judged reference) and
# the independent r_diag_binreg.rds. The bundled data with both links, the
# simulated misspecified data and the terms model; the groups table; hlGroups
# from 3 to 100; few groups; the interval at another confidence level; the
# weights blank.

ref89 <- function(file, model, case, spec, block) {
  x <- terms_read_ref(file)
  r <- x[x$model == model & x$case == case & x$spec == spec & x$block == block, ]
  stats::setNames(r$value, paste(r$term, r$quantity, sep = "|"))
}
expect_89 <- function(actual, model, spec, block, label) {
  for (file in c("stata_diag_binreg.dta", "r_diag_binreg.rds")) {
    ref <- ref89(file, model, "oim", spec, block)
    expect_true(length(ref) > 0, label = paste(label, block, file, "rows"))
    a <- stats::setNames(actual[names(ref)], names(ref))
    pr <- grepl("[|]p$", names(ref))
    if (any(!pr)) expect_parity(a[!pr], ref[!pr], paste(label, block, file))
    if (any(pr)) expect_parity(a[pr], ref[pr], paste(label, block, file, "p"), p_rule = TRUE)
  }
}
codes_of <- function(notes) vapply(notes, function(nt) nt$code, character(1))
bin_read <- function(name) {
  d <- haven::read_dta(validation_path("data", paste0(name, ".dta")))
  labs <- sort(attr(d$f1, "labels"))
  d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
  as.data.frame(haven::zap_labels(d))
}
bin_case <- function(data, covs, factors = "f1", ...) {
  fit <- binreg_fit(data, "ybin", covs, factors, eventLevel = "1", ...)
  binreg_diag_design(fit, data, "ybin", covs, factors, eventLevel = "1", ...)
}
v_roc <- function(r) c(`|area` = r$area, `|se` = r$se, `|lb` = r$lower, `|ub` = r$upper)
v_hl <- function(h) c(`|chi2` = h$stat, `|df` = h$df, `|m` = h$groups, `|p` = h$p)
v_tab <- function(h) {
  tb <- h$table
  i <- as.character(tb$group)
  c(stats::setNames(tb$total, paste0(i, "|n")), stats::setNames(tb$obs1, paste0(i, "|obs1")),
    stats::setNames(tb$exp1, paste0(i, "|exp1")), stats::setNames(tb$cutoff, paste0(i, "|cut")))
}
v_pts <- function(r) {
  i <- as.character(seq_len(nrow(r$points)))
  c(stats::setNames(r$points$sens, paste0(i, "|sens")), stats::setNames(r$points$fpr, paste0(i, "|fpr")))
}
all89 <- function(dd, model, spec) {
  r <- binreg_diag_roc(dd)
  expect_89(v_roc(r), model, spec, "roc", paste(model, spec))
  expect_89(v_pts(r), model, spec, "rocpts", paste(model, spec))
  h10 <- binreg_diag_hl(dd, 10)
  expect_89(v_hl(h10), model, spec, "hl10", paste(model, spec))
  expect_89(v_tab(h10), model, spec, "hltab10", paste(model, spec))
  expect_89(v_hl(binreg_diag_hl(dd, 5)), model, spec, "hl5", paste(model, spec))
  expect_length(r$notes, 0)
  expect_length(h10$notes, 0)
}

test_that("the ROC area, its points and Hosmer-Lemeshow against pipeline 89: bundled and simulated data, both links", {
  b <- bin_read("sim_binary")
  dg <- bin_read("sim_diag_binary")
  for (link in c("logit", "probit")) {
    all89(bin_case(b, c("x1", "x2"), link = link), link, "bundled")
    all89(bin_case(dg, c("x1", "x2"), link = link), link, "diag")
  }
  # the terms model, logit: x1 x2 x1*x2 x1^2 and f1
  t <- bin_read("sim_terms_binary")
  all89(bin_case(t, c("x1", "x2"), modelTerms = list("x1", "x2", "f1", c("x1", "x2"), c("x1", "x1"))), "logit", "terms")
})

test_that("the groups table's columns, the SE types, another level, and hlGroups from 3 to 100 (Q-B1, Q-B2)", {
  b <- bin_read("sim_binary")
  dd <- bin_case(b, c("x1", "x2"))
  h <- binreg_diag_hl(dd, 10)
  expect_identical(h$table$obs0, h$table$total - h$table$obs1)
  expect_equal(h$table$exp0, h$table$total - h$table$exp1, tolerance = 1e-12)
  expect_identical(sum(h$table$total), as.numeric(dd$n))
  expect_identical(h$groups, 10L)
  expect_identical(h$df, 8L)
  # the SE type changes nothing (estat gof and roctab after robust and
  # clustered fits)
  for (se in c("robust", "cluster")) {
    ds <- bin_case(b, c("x1", "x2"), seType = se, cluster = if (se == "cluster") "cluster_id")
    expect_identical(binreg_diag_hl(ds, 10), h)
    expect_identical(binreg_diag_roc(ds), binreg_diag_roc(dd))
  }
  # another confidence level: the interval only
  r90 <- binreg_diag_roc(dd, 90)
  r95 <- binreg_diag_roc(dd)
  expect_identical(r90[c("area", "se")], r95[c("area", "se")])
  expect_equal(r90$upper - r90$area, stats::qnorm(0.95) * r90$se, tolerance = 1e-12)
  expect_identical(c(r95$n1, r95$n0), c(sum(dd$y == 1), sum(dd$y == 0)))
  for (G in c(3, 7, 20, 50, 100)) {
    hg <- binreg_diag_hl(dd, G)
    expect_true(hg$groups <= G && hg$groups >= 3, label = paste("groups for G =", G))
    expect_identical(hg$df, hg$groups - 2L)
    expect_identical(sum(hg$table$total), as.numeric(dd$n))
    expect_true(all(diff(hg$table$cutoff) > 0))
  }
})

test_that("few distinct predictions: groups collapse, and fewer than three are blank with hl_few_groups (D07)", {
  b <- bin_read("sim_binary")
  b$xb <- as.numeric(b$x1 > 0)
  # one binary predictor: two distinct predictions, two groups
  d2 <- bin_case(b, "xb", factors = character(0))
  h2 <- binreg_diag_hl(d2, 10)
  expect_true(is.na(h2$stat) && is.na(h2$p))
  expect_identical(h2$groups, 2L)
  expect_identical(codes_of(h2$notes), "hl_few_groups")
  expect_identical(h2$notes[[1]]$data, list(groups = 2L))
  # the factor f1 alone: three distinct predictions, three groups whatever G
  d3 <- bin_case(b, character(0))
  for (G in c(10, 50)) {
    h3 <- binreg_diag_hl(d3, G)
    expect_identical(h3$groups, 3L)
    expect_identical(h3$df, 1L)
  }
})

test_that("probability weights blank the ROC area and Hosmer-Lemeshow (Q-B1, Q-B2)", {
  b <- bin_read("sim_binary")
  dw <- bin_case(b, c("x1", "x2"), seType = "robust", weights = "w")
  r <- binreg_diag_roc(dw)
  h <- binreg_diag_hl(dw)
  expect_true(is.na(r$area) && is.na(r$se) && nrow(r$points) == 0)
  expect_true(is.na(h$stat) && nrow(h$table) == 0)
  expect_identical(codes_of(r$notes), "diag_weights")
  expect_identical(codes_of(h$notes), "diag_weights")
})

test_that("the design rebuilt for the tests is the fit's, with perfect-prediction levels dropped", {
  b <- bin_read("sim_binary")
  fit <- binreg_fit(b, "ybin", c("x1", "x2"), "f1", eventLevel = "1")
  dd <- binreg_diag_design(fit, b, "ybin", c("x1", "x2"), "f1", eventLevel = "1")
  expect_identical(dd$p, stats::plogis(dd$eta))
  expect_equal(dd$p, fit$fitted, tolerance = 1e-12)
  # a level that predicts the outcome perfectly: dropped with its rows, as
  # the fit drops it
  bp <- b
  bp$f1 <- factor(as.character(bp$f1), levels = c(levels(b$f1), "Perfect"))
  bp$f1[1:30] <- "Perfect"
  bp$ybin[1:30] <- 1
  fp <- binreg_fit(bp, "ybin", c("x1", "x2"), "f1", eventLevel = "1")
  dp <- binreg_diag_design(fp, bp, "ybin", c("x1", "x2"), "f1", eventLevel = "1")
  expect_identical(dp$n, fp$fit$n)
  expect_error(binreg_diag_design(list(), b, "ybin"), "not a binreg_fit")
})
