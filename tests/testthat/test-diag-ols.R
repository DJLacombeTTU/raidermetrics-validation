# test-diag-ols.R
#
# Linear Regression's diagnostics (DIAGNOSTICS_SPEC.md, Section 3) and the
# Q-Q points (Section 5.5), R/ols_diag.R, against pipeline 87's committed
# references under the decision rule (CONVENTIONS 7): Stata's
# (stata_diag_ols.dta, the judged reference) and the independent R
# reference (r_diag_ols.rds). Every SE type and probability weights (Q-L1,
# Q-L2), the terms model (Q-L4), a covariate scaled by 1e8 (Q-L5), the log
# and IHS outcomes (Q-L6), Shapiro-Wilk's and the skewness test's ranges
# (Q-L3), the exact-fit and intercept-only rules, and the clustered and
# weighted blanks (Section 3.6). Shapiro-Wilk at n = 4 and 2,001, which
# pipeline 87 does not reference, is checked against stats::shapiro.test(),
# the algorithm Section 3.5 names.

# One spec, case and block of a pipeline-87 reference, as a named vector
# "term|quantity" (term empty for a single-row block)
d87 <- function(file, spec, case, block) {
  x <- terms_read_ref(file)
  r <- x[x$spec == spec & x$case == case & x$block == block, ]
  stats::setNames(r$value, paste(r$term, r$quantity, sep = "|"))
}
p_names <- function(v) grepl("[|](p|p_skew|p_kurt)$", names(v))

# Compare a named vector of the module's values with both references
expect_d87 <- function(actual, spec, case, block, label) {
  for (file in c("stata_diag_ols.dta", "r_diag_ols.rds")) {
    ref <- d87(file, spec, case, block)
    expect_true(length(ref) > 0, label = paste(label, file, "has rows"))
    a <- actual[names(ref)]
    names(a) <- names(ref)
    pr <- p_names(ref)
    if (any(!pr)) expect_parity(a[!pr], ref[!pr], paste(label, block, file))
    if (any(pr)) expect_parity(a[pr], ref[pr], paste(label, block, file, "p"), p_rule = TRUE)
  }
}

# The module's values in the reference's long form
v_chi2 <- function(r) c(`|chi2` = r$stat, `|df` = r$df, `|p` = r$p)
v_reset <- function(r) c(`|F` = r$stat, `|df` = r$df1, `|df_r` = r$df2, `|p` = r$p)
v_sk <- function(r) c(`|p_skew` = r$p_skew, `|p_kurt` = r$p_kurt, `|chi2` = r$chi2, `|p` = r$p)
v_sw <- function(r) c(`|W` = r$W, `|z` = r$z, `|p` = r$p)
v_vif <- function(r, names_of) c(stats::setNames(r$rows$vif, paste0(names_of[r$rows$key], "|vif")), `mean|vif` = r$mean)
v_qq <- function(r) {
  i <- seq_along(r$x)
  c(stats::setNames(r$x, paste0(i, "|x")), stats::setNames(r$y, paste0(i, "|y")))
}
codes_of <- function(notes) vapply(notes, function(nt) nt$code, character(1))

# Fit and its diagnostic design with the same arguments
diag_case <- function(data, dep, covs = character(0), factors = character(0), seType = "classical", ...) {
  fit <- ols_fit(data, dep, covs, factors, seType = seType, ...)
  ols_diag_design(fit, data, dep, covs, factors, seType = seType, ...)
}

# Data with f1's labels in value order (validation/data, Stata files)
diag_read <- function(name) {
  d <- haven::read_dta(validation_path("data", paste0(name, ".dta")))
  labs <- sort(attr(d$f1, "labels"))
  d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
  as.data.frame(haven::zap_labels(d))
}

# The keys of the bundled model's columns as pipeline 87's names
bundled_names <- function(levels) {
  stats::setNames(c("x1", "x2", "f1_2", "f1_3"),
                  c(term_key_cov("x1"), term_key_cov("x2"), term_key_fac("f1", levels[2]), term_key_fac("f1", levels[3])))
}

# Every block of a classical, unweighted case
expect_all_blocks <- function(dd, spec, label, names_of, qq = FALSE) {
  expect_d87(v_chi2(ols_diag_bp(dd, "fitted")), spec, "classical", "bp_fit", label)
  expect_d87(v_chi2(ols_diag_bp(dd, "rhs")), spec, "classical", "bp_rhs", label)
  expect_d87(v_chi2(ols_diag_white(dd)), spec, "classical", "white", label)
  expect_d87(v_vif(ols_diag_vif(dd), names_of), spec, "classical", "vif", label)
  expect_d87(v_reset(ols_diag_reset(dd)), spec, "classical", "reset", label)
  nm <- ols_diag_normality(dd)
  expect_d87(v_sk(nm$sk), spec, "classical", "sk", label)
  expect_d87(v_sw(nm$sw), spec, "classical", "sw", label)
  if (qq) expect_d87(v_qq(ols_diag_qq(dd)), spec, "classical", "qq", label)
}

test_that("the bundled data: every test and the Q-Q points against pipeline 87, under every SE type", {
  d <- read_sim_pw()
  nms <- bundled_names(levels(d$f1))
  dd <- diag_case(d, "y", c("x1", "x2"), "f1")
  expect_all_blocks(dd, "bundled", "bundled classical", nms, qq = TRUE)
  # no footnote in the plain case
  expect_length(ols_diag_bp(dd)$notes, 0)
  expect_length(ols_diag_vif(dd)$notes, 0)
  expect_length(ols_diag_normality(dd)$sw$notes, 0)
  expect_identical(ols_diag_bp(dd, "rhs")$vars, "rhs")

  # Q-L2: the robust SE types change no value
  for (se in c("hc1", "hc3")) {
    ds <- diag_case(d, "y", c("x1", "x2"), "f1", seType = se)
    expect_all_blocks(ds, "bundled", paste("bundled", se), nms, qq = TRUE)
    expect_identical(ols_diag_white(ds), ols_diag_white(dd))
    expect_identical(ols_diag_normality(ds), ols_diag_normality(dd))
  }

  # V1-A: clustered SEs blank Breusch-Pagan and White; the rest is the
  # classical fit's
  dc <- diag_case(d, "y", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id")
  for (r in list(ols_diag_bp(dc), ols_diag_bp(dc, "rhs"), ols_diag_white(dc))) {
    expect_true(is.na(r$stat) && is.na(r$df) && is.na(r$p))
    expect_identical(codes_of(r$notes), "diag_cluster")
  }
  expect_identical(ols_diag_vif(dc), ols_diag_vif(dd))
  expect_identical(ols_diag_reset(dc), ols_diag_reset(dd))
  expect_identical(ols_diag_normality(dc), ols_diag_normality(dd))
  expect_identical(ols_diag_qq(dc), ols_diag_qq(dd))
})

test_that("probability weights: the VIF and RESET against pipeline 87; the other items blank (Q-L1)", {
  d <- read_sim_pw()
  nms <- bundled_names(levels(d$f1))
  for (se in c("hc1", "cluster")) {
    dw <- diag_case(d, "y", c("x1", "x2"), "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                    weights = "w")
    lab <- paste("bundled pw", se)
    expect_d87(v_vif(ols_diag_vif(dw), nms), "bundled", "pw", "vif", lab)
    expect_d87(v_reset(ols_diag_reset(dw)), "bundled", "pw", "reset", lab)
    want <- c("diag_weights", if (se == "cluster") "diag_cluster")
    for (r in list(ols_diag_bp(dw), ols_diag_bp(dw, "rhs"), ols_diag_white(dw))) {
      expect_true(is.na(r$stat) && is.na(r$p))
      expect_identical(codes_of(r$notes), want)
    }
    nm <- ols_diag_normality(dw)
    expect_true(all(is.na(unlist(nm$sk[c("p_skew", "p_kurt", "chi2", "df", "p")]))))
    expect_true(all(is.na(unlist(nm$sw[c("W", "z", "p")]))))
    expect_identical(codes_of(nm$sk$notes), "diag_weights")
    expect_identical(codes_of(nm$sw$notes), "diag_weights")
    q <- ols_diag_qq(dw)
    expect_length(q$x, 0)
    expect_identical(codes_of(q$notes), "diag_weights")
  }
  # the simulated heteroskedastic data, weighted
  dd <- diag_read("sim_diag_ols")
  nms <- bundled_names(levels(dd$f1))
  dw <- diag_case(dd, "y", c("x1", "x2"), "f1", seType = "hc1", weights = "w")
  expect_d87(v_vif(ols_diag_vif(dw), nms), "diag", "pw", "vif", "diag pw")
  expect_d87(v_reset(ols_diag_reset(dw)), "diag", "pw", "reset", "diag pw")
})

test_that("the simulated heteroskedastic, skewed data: every test and the Q-Q points against pipeline 87", {
  dd <- diag_read("sim_diag_ols")
  ds <- diag_case(dd, "y", c("x1", "x2"), "f1")
  expect_all_blocks(ds, "diag", "diag classical", bundled_names(levels(dd$f1)), qq = TRUE)
})

test_that("the terms model: every test against pipeline 87, with the terms footnote (Q-L4)", {
  t <- terms_read_data("ols")
  lv <- levels(t$f1)
  dd <- diag_case(t, "y", c("x1", "x2", "income", "wealth"), "f1",
                  modelTerms = list("x1", "x2", "income", "wealth", "f1", c("x1", "x1"), c("x1", "x2"), c("f1", "x2")),
                  transforms = list(income = "log", wealth = "ihs"))
  kx1 <- term_key_cov("x1")
  kx2 <- term_key_cov("x2")
  nms <- stats::setNames(
    c("x1", "x2", "lninc", "ihsw", "f1_2", "f1_3", "x1sq", "x1x2", "f1_2x2", "f1_3x2"),
    c(kx1, kx2, term_key_log("income"), term_key_ihs("wealth"), term_key_fac("f1", lv[2]), term_key_fac("f1", lv[3]),
      term_key_sq(kx1), term_key_prod(kx1, kx2), term_key_prod(term_key_fac("f1", lv[2]), kx2),
      term_key_prod(term_key_fac("f1", lv[3]), kx2)))
  expect_setequal(dd$keys[-1], names(nms))
  expect_all_blocks(dd, "terms", "terms classical", nms)
  expect_identical(codes_of(ols_diag_vif(dd)$notes), "vif_terms")
  expect_length(ols_diag_normality(dd)$sw$notes, 0)

  # a column collinear with another is left out, as Stata leaves it out:
  # the same columns, values and df as without it (Q-L4)
  d <- read_sim_pw()
  d$x1dup <- 2 * d$x1
  dd1 <- diag_case(d, "y", c("x1", "x2", "x1dup"), "f1")
  dd0 <- diag_case(d, "y", c("x1", "x2"), "f1")
  expect_identical(dd1$keys, dd0$keys)
  expect_d87(v_chi2(ols_diag_white(dd1)), "bundled", "classical", "white", "x1dup")
  expect_identical(ols_diag_white(dd1)$df, 11L)
  expect_identical(ols_diag_vif(dd1)$rows$key, ols_diag_vif(dd0)$rows$key)
})

test_that("a log and an IHS outcome: every test on the transformed regression, with its footnote (Q-L6)", {
  t <- terms_read_data("ols")
  nms <- bundled_names(levels(t$f1))
  for (s in c("logy", "ihsy")) {
    dep <- if (s == "logy") "ypos" else "yihs"
    tr <- if (s == "logy") "log" else "ihs"
    dd <- diag_case(t, dep, c("x1", "x2"), "f1", depTransform = tr)
    expect_all_blocks(dd, s, s, nms)
    nm <- ols_diag_normality(dd)
    # every item computed from the residuals or the outcome carries the
    # note, the VIF does not (the owner's decision of 2026-11-22, V3 Part 0)
    for (r in list(ols_diag_bp(dd), ols_diag_bp(dd, "rhs"), ols_diag_white(dd), ols_diag_reset(dd),
                   nm$sk, nm$sw, ols_diag_qq(dd))) {
      expect_identical(codes_of(r$notes), "diag_transformed_outcome")
      expect_identical(r$notes[[1]]$data, list(transform = tr, dep = dep))
    }
    expect_length(ols_diag_vif(dd)$notes, 0)
    # a blank row carries only its blanking note; the computed rows keep it
    dc <- diag_case(t, dep, c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id", depTransform = tr)
    expect_identical(codes_of(ols_diag_bp(dc)$notes), "diag_cluster")
    expect_identical(codes_of(ols_diag_white(dc)$notes), "diag_cluster")
    expect_identical(codes_of(ols_diag_reset(dc)$notes), "diag_transformed_outcome")
    expect_identical(codes_of(ols_diag_normality(dc)$sw$notes), "diag_transformed_outcome")
  }
  # an untransformed outcome: no note on any item
  d <- read_sim_pw()
  dd <- diag_case(d, "y", c("x1", "x2"), "f1")
  nm <- ols_diag_normality(dd)
  for (r in list(ols_diag_bp(dd), ols_diag_white(dd), ols_diag_reset(dd), nm$sk, nm$sw, ols_diag_qq(dd))) {
    expect_length(r$notes, 0)
  }
})

test_that("a covariate scaled by 1e8 gives the unscaled model's tests (Q-L5; edge row D16)", {
  t <- terms_read_data("ols")
  expect_equal(t$big1, t$x1 * 1e8, tolerance = 1e-12)
  lv <- levels(t$f1)
  nms <- stats::setNames(c("x1", "x2", "f1_2", "f1_3"),
                         c(term_key_cov("big1"), term_key_cov("x2"), term_key_fac("f1", lv[2]), term_key_fac("f1", lv[3])))
  dd <- diag_case(t, "ypos", c("big1", "x2"), "f1", depTransform = "log")
  expect_all_blocks(dd, "logy", "logy with x1 scaled by 1e8", nms)
})

test_that("Shapiro-Wilk and the skewness test across their ranges (Q-L3; edge row D05)", {
  d <- read_sim_pw()
  # n = 3, 7, 8, 20: y on x1, the first n rows, against pipeline 87
  for (n in c(3, 7, 8, 20)) {
    dn <- d[seq_len(n), ]
    dd <- diag_case(dn, "y", "x1")
    nm <- ols_diag_normality(dd)
    spec <- paste0("n", n)
    expect_d87(v_sw(nm$sw), spec, "classical", "sw", spec)
    expect_identical(codes_of(nm$sw$notes), if (n < 4) "sw_range" else character(0))
    if (n < 4) expect_identical(nm$sw$notes[[1]]$data, list(n = as.integer(n)))
    if (n >= 8) {
      expect_d87(v_sk(nm$sk), spec, "classical", "sk", spec)
      expect_length(nm$sk$notes, 0)
    } else {
      expect_true(all(is.na(unlist(nm$sk[c("p_skew", "p_kurt", "chi2", "df", "p")]))))
      expect_identical(codes_of(nm$sk$notes), "sk_range")
      expect_identical(nm$sk$notes[[1]]$data, list(n = as.integer(n)))
    }
  }
  # n = 3: the exact p-value, z = -qnorm(p)
  nm3 <- ols_diag_normality(diag_case(d[1:3, ], "y", "x1"))
  st <- stats::shapiro.test(ols_fit(d[1:3, ], "y", "x1", seType = "classical")$residuals)
  expect_parity(c(W = nm3$sw$W, p = nm3$sw$p, z = nm3$sw$z),
                c(W = unname(st$statistic), p = st$p.value, z = -stats::qnorm(st$p.value)), "n = 3 against shapiro.test")

  # n = 4 and 2,001, not in pipeline 87: against shapiro.test()
  big <- diag_read("sim_diag_ols_big")
  for (case in list(list(d = d[1:4, ], covs = "x1", factors = character(0), n = 4),
                    list(d = big[1:2001, ], covs = c("x1", "x2"), factors = "f1", n = 2001))) {
    fit <- ols_fit(case$d, "y", case$covs, case$factors, seType = "classical")
    nm <- ols_diag_normality(ols_diag_design(fit, case$d, "y", case$covs, case$factors, seType = "classical"))
    st <- stats::shapiro.test(fit$residuals)
    expect_parity(c(W = nm$sw$W, z = nm$sw$z), c(W = unname(st$statistic), z = -stats::qnorm(st$p.value)),
                  paste("n =", case$n, "against shapiro.test"))
    expect_parity(c(p = nm$sw$p), c(p = st$p.value), paste("n =", case$n, "p against shapiro.test"), p_rule = TRUE)
    expect_identical(codes_of(nm$sw$notes), if (case$n > 2000) "sw_range" else character(0))
  }
  # n = 2,000 (the bundled data): at the limit, no footnote (tested above);
  # above 5,000 rows: Royston's algorithm, against pipeline 87
  dd <- diag_case(big, "y", c("x1", "x2"), "f1")
  expect_identical(dd$n, 6000L)
  nm <- ols_diag_normality(dd)
  expect_d87(v_sw(nm$sw), "big", "classical", "sw", "big")
  expect_d87(v_sk(nm$sk), "big", "classical", "sk", "big")
  expect_identical(codes_of(nm$sw$notes), "sw_range")
  expect_identical(nm$sw$notes[[1]]$data, list(n = 6000L))
  # Royston's algorithm agrees with shapiro.test() where both apply
  e <- ols_fit(big[1:5000, ], "y", c("x1", "x2"), "f1", seType = "classical")$residuals
  r <- ols_diag_swilk_large(e)
  st <- stats::shapiro.test(e)
  expect_parity(c(W = r$W, p = r$p), c(W = unname(st$statistic), p = st$p.value), "Royston against shapiro.test at 5,000")
})

test_that("an exact fit and a constant outcome blank the residual-based items; the VIF reports (Section 3.6; D03)", {
  d <- read_sim_pw()
  d$yx <- 1 + 2 * d$x1 - 3 * d$x2
  fit <- ols_fit(d, "yx", c("x1", "x2"), "f1", seType = "classical")
  expect_true("exact_fit" %in% vapply(fit$notes, function(nt) nt$code, ""))
  dx <- ols_diag_design(fit, d, "yx", c("x1", "x2"), "f1", seType = "classical")
  expect_true(dx$exact)
  for (r in list(ols_diag_bp(dx), ols_diag_bp(dx, "rhs"), ols_diag_white(dx), ols_diag_reset(dx))) {
    expect_true(is.na(r$stat) && is.na(r$p))
    expect_identical(codes_of(r$notes), "diag_exact_fit")
  }
  nm <- ols_diag_normality(dx)
  expect_true(is.na(nm$sw$W) && is.na(nm$sk$chi2))
  expect_identical(codes_of(nm$sw$notes), "diag_exact_fit")
  expect_identical(codes_of(nm$sk$notes), "diag_exact_fit")
  expect_identical(codes_of(ols_diag_qq(dx)$notes), "diag_exact_fit")
  expect_length(ols_diag_qq(dx)$x, 0)
  # the VIF does not use the residuals: the bundled model's values
  nms <- bundled_names(levels(d$f1))
  expect_d87(v_vif(ols_diag_vif(dx), nms), "bundled", "classical", "vif", "exact fit")
  # clustered SEs and an exact fit: both footnotes
  dxc <- diag_case(d, "yx", c("x1", "x2"), "f1", seType = "cluster", cluster = "cluster_id")
  expect_identical(codes_of(ols_diag_white(dxc)$notes), c("diag_cluster", "diag_exact_fit"))

  d$yc <- 5
  dc <- diag_case(d, "yc", c("x1", "x2"), "f1")
  expect_true(dc$exact)
  expect_identical(codes_of(ols_diag_bp(dc)$notes), "diag_exact_fit")
  expect_identical(codes_of(ols_diag_normality(dc)$sw$notes), "diag_exact_fit")
})

test_that("an intercept-only model: the tests that need a predictor blank; normality reports (Section 3.6; D01)", {
  d <- read_sim_pw()
  dd <- diag_case(d, "y")
  expect_identical(dd$p, 1L)
  for (r in list(ols_diag_bp(dd), ols_diag_bp(dd, "rhs"), ols_diag_white(dd), ols_diag_reset(dd))) {
    expect_true(is.na(r$stat) && is.na(r$p))
    expect_identical(codes_of(r$notes), "diag_no_regressors")
  }
  v <- ols_diag_vif(dd)
  expect_identical(nrow(v$rows), 0L)
  expect_true(is.na(v$mean))
  expect_identical(codes_of(v$notes), "diag_no_regressors")
  nm <- ols_diag_normality(dd)
  e <- d$y - mean(d$y)
  st <- stats::shapiro.test(e)
  expect_parity(c(W = nm$sw$W), c(W = unname(st$statistic)), "intercept-only Shapiro-Wilk")
  expect_parity(c(p = nm$sw$p), c(p = st$p.value), "intercept-only Shapiro-Wilk p", p_rule = TRUE)
  expect_false(is.na(nm$sk$chi2))
  expect_length(ols_diag_qq(dd)$x, nrow(d))

  # one covariate: VIF 1 (D02); White on x and x^2
  d1 <- diag_case(d, "y", "x1")
  v1 <- ols_diag_vif(d1)
  expect_identical(v1$rows$vif, 1)
  expect_identical(v1$mean, 1)
  expect_identical(ols_diag_white(d1)$df, 2L)
  expect_length(v1$notes, 0)
})

test_that("RESET is blank when every power of the fitted values is collinear with the columns (Q-L5)", {
  d <- read_sim_pw()
  # three distinct fitted values: their powers lie in the span of the factor
  dd <- diag_case(d, "y", factors = "f1")
  r <- ols_diag_reset(dd)
  expect_true(is.na(r$stat) && is.na(r$df1) && is.na(r$p))
  expect_identical(codes_of(r$notes), "reset_powers_collinear")
  # Breusch-Pagan and White are computed
  expect_false(is.na(ols_diag_white(dd)$stat))
})

test_that("Shapiro-Wilk with fewer than 3 residuals is blank with sw_too_few", {
  d <- read_sim_pw()[1:2, ]
  dd <- diag_case(d, "y")
  nm <- ols_diag_normality(dd)
  expect_true(is.na(nm$sw$W))
  expect_identical(codes_of(nm$sw$notes), "sw_too_few")
  expect_identical(codes_of(nm$sk$notes), "sk_range")
})

test_that("the diagnostic design is the fit's: columns, outcome, residuals and weights", {
  d <- read_sim_pw()
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1", weights = "w")
  dd <- ols_diag_design(fit, d, "y", c("x1", "x2"), "f1", seType = "hc1", weights = "w")
  expect_identical(dd$keys, fit$coefs$key[!fit$coefs$omitted])
  expect_identical(dd$u, fit$residuals)
  expect_identical(dd$fitted, fit$fitted)
  expect_equal(drop(dd$X %*% fit$coefs$estimate[!fit$coefs$omitted]), fit$fitted, tolerance = 1e-12)
  expect_identical(dd$n, fit$fit$n)
  expect_true(dd$weighted)
  expect_error(ols_diag_design(list(), d, "y"), "not an ols_fit")
  expect_error(ols_diag_design(fit, d[1:10, ], "y", c("x1", "x2"), "f1", seType = "hc1", weights = "w"), "different numbers")
})
