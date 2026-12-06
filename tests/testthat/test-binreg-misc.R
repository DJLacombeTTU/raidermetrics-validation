# test-binreg-misc.R
#
# Tests 4 and 6 (LOGIT_SPEC.md, Section 5), the rest: the outcome's coding
# and the event level, rejections of bad input, missing values, names and
# labels with special characters, factor handling, clusters, weights,
# numerical stability at |eta| > 37, convergence, and hard rule 6 (the
# estimator files call no jmvcore and hold no user-facing text).

d <- read_sim_binary()
base_fit <- function(data = d, dep = "ybin", ...) binreg_fit(data, dep, c("x1", "x2"), "f1", ...)
codes <- function(fit) vapply(fit$notes, function(x) x$code, character(1))

test_that("the outcome as numeric 0/1, logical, a two-level factor or a Nominal 0/1 gives the same fit", {
  for (link in c("logit", "probit")) {
    ref <- base_fit(link = link)
    d2 <- d
    d2$ylog <- d$ybin == 1
    d2$y01f <- factor(d$ybin)
    for (dep in c("ybin_f", "ylog", "y01f")) {
      fit <- base_fit(d2, dep, link = link)
      expect_identical(fit$coefs$estimate, ref$coefs$estimate)
      expect_identical(fit$ame$se, ref$ame$se)
    }
    expect_identical(base_fit(d2, "ybin_f", link = link)$fit$event, list(level = "Yes", other = "No", coding = "factor", default = TRUE))
    expect_identical(ref$fit$event, list(level = "1", other = "0", coding = "numeric", default = TRUE))
  }
})

test_that("reversing the event level negates every coefficient and marginal effect", {
  for (link in c("logit", "probit")) {
    ref <- base_fit(d, "ybin_f", link = link)
    rev <- base_fit(d, "ybin_f", link = link, eventLevel = "No")
    num <- base_fit(d, "ybin", link = link, eventLevel = "0")
    for (f in list(rev, num)) {
      expect_parity(f$coefs$estimate, -ref$coefs$estimate, paste(link, "b"))
      expect_parity(f$coefs$se, ref$coefs$se, paste(link, "se"))
      expect_parity(f$ame$estimate, -ref$ame$estimate, paste(link, "AME"))
      expect_parity(f$mem$estimate, -ref$mem$estimate, paste(link, "MEM"))
      expect_parity(f$pred_margins$estimate, 1 - ref$pred_margins$estimate, paste(link, "margins"))
      expect_parity(f$fit$ll, ref$fit$ll, paste(link, "ll"))
    }
    expect_identical(rev$fit$event$level, "No")
  }
})

test_that("outcomes that are not binary, and bad arguments, are rejected", {
  d3 <- d
  d3$y3 <- d$f1
  d3$y12 <- d$ybin + 1
  d3$ychr <- as.character(d$ybin_f)
  expect_reject(binreg_fit(d3, "y3", c("x1", "x2")), "dep_not_binary")
  expect_reject(binreg_fit(d3, "y12", c("x1", "x2")), "dep_not_binary")
  expect_reject(binreg_fit(d3, "ychr", c("x1", "x2")), "dep_not_binary")
  expect_reject(binreg_fit(d, "ybin_f", c("x1", "x2"), eventLevel = "Maybe"), "event_level_not_found")
  expect_reject(binreg_fit(d, "ybin", c("x1", "x2"), eventLevel = "2"), "event_level_not_found")
  # A third level that has no rows does not count
  d3$y2of3 <- factor(as.character(d$ybin_f), levels = c("No", "Yes", "Unused"))
  expect_identical(binreg_fit(d3, "y2of3", c("x1", "x2"))$coefs$estimate,
                   binreg_fit(d, "ybin", c("x1", "x2"))$coefs$estimate)
  expect_reject(base_fit(link = "cloglog"), "bad_argument")
  expect_reject(base_fit(seType = "hc1"), "bad_argument")
  expect_reject(base_fit(cutoff = 1.5), "bad_argument")
  expect_reject(base_fit(weights = "w"), "weights_se_not_allowed")
  expect_reject(base_fit(seType = "cluster"), "cluster_missing")
  d1 <- d
  d1$one_cluster <- 1
  expect_reject(base_fit(d1, seType = "cluster", cluster = "one_cluster"), "too_few_clusters")
  expect_reject(binreg_fit(d[0, ], "ybin", c("x1", "x2")), "no_rows")
  expect_reject(binreg_fit(d, "ybin", c("x1", "f1")), "cov_not_numeric")
})

test_that("missing values in the outcome, a predictor and the cluster variable are dropped and counted", {
  dm <- d
  dm$ybin[1:2] <- NA
  dm$x1[3:5] <- NA
  dm$cluster_id[6] <- NA
  fit <- base_fit(dm, seType = "cluster", cluster = "cluster_id")
  expect_identical(fit$fit$n, 1994L)
  expect_identical(fit$notes[[1]]$data, list(n = 6L))
  ref <- base_fit(d[-(1:6), ], seType = "cluster", cluster = "cluster_id")
  expect_identical(fit$coefs$estimate, ref$coefs$estimate)
  # The cluster variable is not used, and its missing values do not matter, without clustering
  expect_identical(base_fit(dm)$fit$n, 1995L)
})

test_that("names and labels with spaces, accents and apostrophes", {
  e_acute <- intToUtf8(0xe9)
  dn <- d
  names(dn)[match(c("ybin", "x1", "f1"), names(dn))] <- c("event (0/1)", paste0("r", e_acute, "gion"), "group's")
  levels(dn[["group's"]]) <- c(paste0("Low l'", e_acute, "t", e_acute), "Middle d'a", "High")
  fit <- binreg_fit(dn, "event (0/1)", c(paste0("r", e_acute, "gion"), "x2"), "group's")
  ref <- base_fit()
  expect_identical(fit$coefs$estimate, ref$coefs$estimate)
  expect_identical(fit$pred_margins$estimate, ref$pred_margins$estimate)
  expect_identical(fit$coefs$label[2], paste0("r", e_acute, "gion"))
})

test_that("an ordered factor gets treatment contrasts, and a single-level factor is noted", {
  do <- d
  do$f1 <- factor(do$f1, levels = levels(do$f1), ordered = TRUE)
  expect_identical(base_fit(do)$coefs$estimate, base_fit()$coefs$estimate)
  ds <- d[d$f1 == "Low income", ]
  fit <- base_fit(ds)
  expect_true("factor_single_level" %in% codes(fit))
  expect_true(all(fit$coefs$omitted[fit$coefs$type == "factor"]))
})

test_that("a numeric 0/1 covariate that separates the outcome is rejected, pointing to Factors", {
  dq <- d
  dq$xd <- as.numeric(d$ybin == 1 & d$x1 > 1)
  err <- expect_reject(binreg_fit(dq, "ybin", c("x1", "xd")), "separation_quasi")
  expect_identical(err$data$variable, "xd")
  expect_identical(err$data$value, 0)
})

test_that("weights multiplied by 10 leave every result unchanged", {
  d10 <- d
  d10$w10 <- 10 * d$w
  for (link in c("logit", "probit")) {
    for (se in c("robust", "cluster")) {
      a <- base_fit(link = link, seType = se, cluster = if (se == "cluster") "cluster_id", weights = "w")
      b <- base_fit(d10, link = link, seType = se, cluster = if (se == "cluster") "cluster_id", weights = "w10")
      expect_parity(b$coefs$estimate, a$coefs$estimate, paste(link, se, "b"))
      expect_parity(b$coefs$se, a$coefs$se, paste(link, se, "se"))
      expect_parity(b$ame$se, a$ame$se, paste(link, se, "AME se"))
      expect_parity(b$fit$chi2, a$fit$chi2, paste(link, se, "chi2"))
      expect_parity(b$fit$r2_p, a$fit$r2_p, paste(link, se, "pseudo R2"))
    }
  }
})

test_that("the link terms stay finite at |eta| > 37", {
  eta <- c(-60, -40, -38, 38, 40, 60)
  for (link in c("logit", "probit")) {
    for (y in 0:1) {
      lt <- raidermetrics:::binreg_link_terms(eta, rep(y, length(eta)), link)
      expect_true(all(is.finite(lt$ll)))
      expect_true(all(is.finite(lt$lambda)))
      expect_true(all(lt$h >= 0 & lt$h <= 1))
      expect_true(all(lt$log_min < -53 * log(2)))
    }
  }
  # The probit inverse Mills ratio for an event at eta = -40 is about 40
  expect_equal(raidermetrics:::binreg_link_terms(-40, 1, "probit")$lambda, 40, tolerance = 1e-3)
})

test_that("the fit is converged: further Newton steps move no coefficient by more than 1e-9 of its SE", {
  # g' H^-1 g <= 1e-20 bounds the remaining Newton step: by Cauchy-Schwarz,
  # |d_j| <= sqrt(g' H^-1 g) sqrt((H^-1)_jj) <= 1e-10 model-based SEs
  for (link in c("logit", "probit")) {
    for (w in list(NULL, "w")) {
      fit <- base_fit(link = link, seType = "robust", weights = w)
      X <- cbind(1, d$x1, d$x2, d$f1 == "Middle income", d$f1 == "High income")
      wv <- if (is.null(w)) rep(1, nrow(d)) else d$w
      b <- fit$coefs$estimate
      for (step in 1:3) {
        lt <- raidermetrics:::binreg_link_terms(drop(X %*% b), d$ybin, link)
        g <- colSums(X * (wv * lt$lambda))
        H <- crossprod(X, X * (wv * lt$h))
        b <- b + solve(H, g)
      }
      sd_model <- sqrt(diag(solve(H)))
      expect_lte(max(abs(b - fit$coefs$estimate) / sd_model), 1e-9)
      expect_lte(fit$fit$criterion, 1e-20)
    }
  }
  err <- expect_reject(base_fit(maxIter = 1), "not_converged")
  expect_identical(err$data$iterations, 1L)
})

test_that("hard rule 6: the estimator files call no jmvcore and translate nothing", {
  root <- testthat::test_path("..", "..", "R")
  files <- c("binreg_fit.R", "binreg_ml.R", "binreg_separation.R", "binreg_margins.R", "binreg_stats.R",
             "ols_fit.R", "ols_design.R", "ols_vcov.R", "conditions.R")
  for (f in files) {
    pd <- utils::getParseData(parse(file.path(root, f), keep.source = TRUE))
    expect_false(any(pd$token == "SYMBOL_PACKAGE" & pd$text == "jmvcore"), info = f)
    expect_false(any(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == "."), info = f)
  }
})
