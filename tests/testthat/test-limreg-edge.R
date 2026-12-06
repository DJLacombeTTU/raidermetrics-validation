# test-limreg-edge.R
#
# limreg_fit() on the edge cases of scripts 57 and 57b (TOBIT_SPEC.md,
# Section 5, test 4): each fit against its R reference (r_limreg_edge.rds)
# and Stata's (limml, polished, where the estimate exists) under CONVENTIONS
# 7's rule; every existence case with its code and the negative controls,
# none rejected; the rank shortcut; the limit and outcome rules; no_censored
# with its OLS equality; heavy truncation; missing values, an empty dataset,
# names with spaces and accents, ordered factors, one cluster and few
# clusters, weights under model-based SEs, weights times 10 and all weights
# 1. Stata's own commands' behavior on the cases without a maximum is
# asserted as recorded behavior (the return codes of script 57).

e <- read_lim_edge()
refs <- readRDS(validation_path("reference", "r_limreg_edge.rds"))
dt <- lim_edge_tobit()
dr <- lim_edge_truncated(e)
cut85 <- lim_heavy_cut(dr, 301)
cut97 <- lim_heavy_cut(dr, 61)
cv2 <- c("x1", "x2")

# A fit against its R reference (id case|se|weights|cluster) and against
# limml's estimates in script 57
expect_edge_fit <- function(fit, model, case, se = "oim", weights = "none", cluster = "") {
  label <- paste(model, case, se, weights, cluster)
  r <- refs$fits[[paste(model, case, se, weights, cluster, sep = "|")]]
  testthat::expect_false(is.null(r), info = label)
  expect_identical(as.integer(fit$fit$n), as.integer(r$N))
  for (q in c("b", "se", "z", "pvalue")) {
    a <- lim_est(fit, q)
    rr <- r$coef[r$coef$term %in% names(a), ]
    expect_parity(a, setNames(rr[[q]], rr$term), paste(label, "R", q), p_rule = q == "pvalue")
    st <- lim_edge_value(e, case, model, "limml", q, block = "coef", se_type = se, weights = weights, cluster = cluster)
    expect_parity(a, setNames(st$value, st$term)[names(a)], paste(label, "Stata limml", q), p_rule = q == "pvalue")
  }
  expect_parity_vcov(lim_est_vcov(fit$vcov), fr_ref_vcov(r$V), paste(label, "R vcov"))
  expect_parity(c(ll = fit$fit$ll), c(ll = r$ll), paste(label, "R ll"))
  st_ll <- lim_edge_value(e, case, model, "limml", "ll", se_type = se, weights = weights, cluster = cluster)
  expect_parity(c(ll = fit$fit$ll), c(ll = st_ll$value), paste(label, "Stata ll"))
  expect_identical(fit$fit$status, "converged")
}
stata_rc <- function(case, model, cmd = if (model == "tobit") "tobit" else "truncreg") {
  lim_edge_value(e, case, model, cmd, "rc", tol = NULL)$value
}
reject_data <- function(expr, code) expect_reject(expr, code)$data

test_that("the edge variables are script 57's", {
  sval <- function(model, term, q) e$value[e$case == "data" & e$model == model & e$block == "data" & e$term == term & e$quantity == q]
  vars <- list(tobit = c("c", "xc", "xa", "xb", "xcp", "y_pf", "y_both", "x1_miss", "x3", "g3", "g5", "g6", "w_miss", "w_zero",
                         "w_neg", "w_all"),
               truncated = c("a", "t_ln", "t_gam", "t_beta", "y_lr", "y_at", "x1_miss", "x3", "w_all"))
  for (model in names(vars)) for (v in vars[[model]]) {
    x <- (if (model == "tobit") dt else dr)[[v]]
    expect_identical(sum(!is.na(x)), as.integer(sval(model, v, "n")))
    expect_lte(abs(sum(x, na.rm = TRUE) - sval(model, v, "sum")), 1e-9 * max(1, abs(sval(model, v, "sum"))))
  }
  for (v in c("fl", "flu", "fr")) {
    x <- as.integer(as.character(dt[[v]]))
    expect_identical(sum(x), as.integer(sval("tobit", v, "sum")))
  }
  expect_identical(cut85, sval("truncated", "cut85", "value"))
  expect_identical(cut97, sval("truncated", "cut97", "value"))
})

test_that("Tobit: a factor level all at a limit is left out with its rows, with level_at_limit", {
  f <- limreg_fit(dt, "c", cv2, "fl", "tobit", lower = 0, upper = 15)
  nt <- get_note(f, "level_at_limit")$data
  expect_identical(nt[c("factor", "level", "n", "limit")], list(factor = "fl", level = "4", n = 40L, limit = "lower"))
  expect_identical(f$fit$n_at_limit, 40L)
  expect_identical(f$coefs$omit_reason[f$coefs$key == raidermetrics:::term_key_fac("fl", "4")], "at_limit")
  expect_edge_fit(f, "tobit", "f_lim_kept")
  fu <- limreg_fit(dt, "c", cv2, "flu", "tobit", lower = 0, upper = 15)
  expect_identical(get_note(fu, "level_at_limit")$data$limit, "upper")
  expect_edge_fit(fu, "tobit", "f_lim_up_kept")
  # tobit reports convergence with no message (behavior)
  expect_identical(stata_rc("f_lim", "tobit"), c(0, 0))
  expect_identical(stata_rc("f_lim_up", "tobit"), c(0, 0))
})

test_that("Tobit: the existence program rejects separation and the perfect fit; the controls fit", {
  d1 <- reject_data(limreg_fit(dt, "c", c("xc", "x1", "x2"), "f1", "tobit", lower = 0, upper = 15), "separation_split")
  expect_identical(d1[c("variable", "value", "n_lower", "n_upper", "side_lower", "side_upper")],
                   list(variable = "xc", value = 0, n_lower = 583L, n_upper = 0L, side_lower = "above", side_upper = NA_character_))
  d2 <- reject_data(limreg_fit(dt, "c", c("xa", "xb", "x2"), "f1", "tobit", lower = 0, upper = 15), "separation_combination")
  expect_setequal(d2$keys, c("cov:xa", "cov:xb"))
  expect_identical(d2$n, 583L)
  d3 <- reject_data(limreg_fit(dt, "y_pf", cv2, "f1", "tobit", lower = 0, upper = 15), "perfect_fit")
  expect_gt(d3$diagnostics$d_h, 0)
  expect_reject(limreg_fit(dt, "y_allc", cv2, "f1", "tobit", lower = 0, upper = 15), "no_uncensored")
  expect_reject(limreg_fit(dt, "y_both", cv2, "f1", "tobit", lower = 0, upper = 15), "no_uncensored")
  # the negative controls, by the rank shortcut
  fr <- limreg_fit(dt, "c", cv2, "fr", "tobit", lower = 0, upper = 15)
  expect_identical(fr$fit$existence$check, "rank_shortcut")
  expect_false("level_at_limit" %in% note_codes(fr))
  expect_edge_fit(fr, "tobit", "f_rare")
  fp <- limreg_fit(dt, "c", c("xcp", "x1", "x2"), "f1", "tobit", lower = 0, upper = 15)
  expect_identical(fp$fit$existence$check, "rank_shortcut")
  expect_edge_fit(fp, "tobit", "x_cpos")
  # Stata: x_cint reported as converged; r(430) for comb and the perfect fit;
  # r(1400) with every row at 0; r(430) with every row at a limit
  expect_identical(stata_rc("x_cint", "tobit"), c(0, 0))
  expect_identical(stata_rc("comb", "tobit"), c(430, 430))
  expect_identical(stata_rc("y_pf", "tobit"), c(430, 430))
  expect_identical(stata_rc("y_allc", "tobit"), c(1400, 1400))
  expect_identical(stata_rc("y_both", "tobit"), c(430, 430))
})

test_that("truncated regression: the exact existence check, with and without predictors; the controls fit", {
  cvs <- function(v) e$value[e$case == "data" & e$model == "truncated" & e$term == v & e$quantity == "cv"]
  # intercept only, one limit: del Castillo's CV < 1, the check's value (CV^2 - 1)/(CV^2 + 1)
  for (v in c("t_ln", "y_lr")) {
    dd <- reject_data(limreg_fit(dr, v, NULL, NULL, "truncated", lower = 250), "truncated_no_maximum")
    expect_identical(dd$diagnostics[c("check", "condition")], list(check = "exact", condition = "one_limit"))
    expect_equal(dd$diagnostics$cv, cvs(v), tolerance = 1e-12)
    expect_equal(dd$diagnostics$value, (cvs(v)^2 - 1) / (cvs(v)^2 + 1), tolerance = 1e-10)
  }
  # intercept only, two limits: t2 > 0 (script 57b's 6.84)
  d3 <- reject_data(limreg_fit(dr, "t_beta", NULL, NULL, "truncated", lower = 250, upper = 1000), "truncated_no_maximum")
  expect_identical(d3$diagnostics$condition, "two_limits")
  expect_gt(d3$diagnostics$value, 0)
  # with predictors, before the fit
  for (v in list(list("t_beta", 1000), list("t_ln", NULL))) {
    dd <- reject_data(limreg_fit(dr, v[[1]], cv2, "f1", "truncated", lower = 250, upper = v[[2]]), "truncated_no_maximum")
    expect_identical(dd$diagnostics$check, "exact")
    expect_identical(dd$diagnostics$status, "converged")
    expect_gt(dd$diagnostics$value, 0)
    expect_null(dd$diagnostics$backstop)
  }
  # the backstop (used only when the exact check fails) agrees on the same fits
  for (v in list(list("t_beta", 1000), list("t_ln", Inf))) {
    s <- raidermetrics:::prep_sample(dr, v[[1]], cv2, "f1", NULL, FALSE)
    p <- raidermetrics:::prep_design(s, dr)
    rows <- raidermetrics:::limreg_rows(p$y, "truncated", c(lower = 250, upper = v[[2]]), rep(1, p$n))
    nr <- raidermetrics:::limreg_newton(raidermetrics:::limreg_start(p$X, rows, c(colnames(p$X), "lnsigma")), p$X, rows)
    expect_false(raidermetrics:::limreg_truncated_after_fit(nr, p$y, rep(1, p$n))$exists)
  }
  # the controls
  fg <- limreg_fit(dr, "t_gam", NULL, NULL, "truncated", lower = 250)
  expect_equal(fg$fit$existence$cv, cvs("t_gam"), tolerance = 1e-12)
  expect_lt(fg$fit$existence$value, 0)
  expect_true("no_slopes" %in% note_codes(fg))
  expect_edge_fit(fg, "truncated", "t_gam0")
  fl <- limreg_fit(dr, "y_lr", cv2, "f1", "truncated", lower = 250)
  expect_identical(fl$fit$existence$check, "exact")
  expect_lt(fl$fit$existence$value, 0)
  expect_edge_fit(fl, "truncated", "y_lr")
  # the intercept-only model has no maximum: no LR test (T1-D10)
  expect_false(fl$fit$ll0_exists)
  expect_true(is.na(fl$fit$ll0) && is.na(fl$fit$chi2) && is.na(fl$fit$chi2_p))
  expect_true("ll0_no_maximum" %in% note_codes(fl))
  # under robust SEs the Wald test needs no ll0
  flr <- limreg_fit(dr, "y_lr", cv2, "f1", "truncated", lower = 250, seType = "robust")
  expect_false(is.na(flr$fit$chi2))
  expect_false("ll0_no_maximum" %in% note_codes(flr))
  # Stata: r(430) wherever no maximum exists, and on t_gam's existing one at the tight tolerances
  for (cs in c("t_ln0", "t_beta0", "t_beta_x", "t_ln_x", "y_lr0")) expect_identical(stata_rc(cs, "truncated"), c(430, 430))
  expect_identical(stata_rc("t_gam0", "truncated"), c(0, 430))
})

test_that("a maximum whose information is singular at the estimate: information_singular", {
  # T0's design B, 5% kept, n = 500, replication 301 (t0_r_mc.R's seed): 19
  # rows; the exact check finds a maximum, by a margin of 0.05%, and the fit
  # stops there at an information matrix that cannot be factored
  b <- read_sim_pw()
  X <- cbind(1, b$x1, b$x2, b$f1 == levels(b$f1)[2], b$f1 == levels(b$f1)[3])
  xb <- drop(X %*% c(0.3, 0.5, -0.4, 0.3, 0.6))
  cut <- stats::uniroot(function(cc) mean(stats::pnorm(cc - xb, lower.tail = FALSE)) - 0.05, c(-10, 10), tol = 1e-12)$root
  set.seed(48361027 + 1000 * 8 + 301)
  ys <- xb[1:500] + stats::rnorm(500)
  kp <- ys > cut
  d <- data.frame(y = ys[kp], x1 = b$x1[1:500][kp], x2 = b$x2[1:500][kp], f1 = b$f1[1:500][kp])
  expect_identical(nrow(d), 19L)
  s <- raidermetrics:::prep_sample(d, "y", cv2, "f1", NULL, FALSE)
  p <- raidermetrics:::prep_design(s, d)
  ex <- raidermetrics:::limreg_truncated_exists(p$X, p$y, rep(1, p$n), c(lower = cut, upper = Inf))
  expect_true(ex$exists)
  expect_gt(ex$value, -0.001)
  di <- reject_data(limreg_fit(d, "y", cv2, "f1", "truncated", lower = cut), "information_singular")
  expect_lte(di$stationarity, 1e-5)
})

test_that("an intercept-only model whose fit does not converge leaves the LR test blank (ll0_not_converged)", {
  # t3b_truncated_exact.R's design 3 (n = 500, 10% kept), replication 484:
  # the full model converges, and the intercept-only model's maximum lies too
  # near sigma -> infinity to reach within the default 2,000 steps
  b <- read_sim_pw()
  X <- cbind(1, b$x1, b$x2, b$f1 == levels(b$f1)[2], b$f1 == levels(b$f1)[3])
  xb <- drop(X %*% c(0.3, 0.5, -0.4, 0.3, 0.6))
  cut <- stats::uniroot(function(cc) mean(stats::pnorm(cc - xb, lower.tail = FALSE)) - 0.10, c(-30, 30), tol = 1e-12)$root
  set.seed(51061027 + 2000 + 484)
  ys <- xb[1:500] + stats::rnorm(500)
  kp <- ys > cut
  d <- data.frame(y = ys[kp], x1 = b$x1[1:500][kp], x2 = b$x2[1:500][kp], f1 = b$f1[1:500][kp])
  f <- limreg_fit(d, "y", cv2, "f1", "truncated", lower = cut)
  expect_true(f$fit$ll0_exists)
  expect_false(f$fit$ll0_converged)
  expect_true(is.na(f$fit$ll0) && is.na(f$fit$chi2) && is.na(f$fit$chi2_p))
  expect_true("ll0_not_converged" %in% note_codes(f))
  fr <- limreg_fit(d, "y", cv2, "f1", "truncated", lower = cut, seType = "robust")
  expect_false(is.na(fr$fit$chi2))
  expect_false("ll0_not_converged" %in% note_codes(fr))
})

test_that("a maximum near sigma -> infinity: maximum_near_boundary; the default step limit reaches the others", {
  # t3b_truncated_exact.R's samples (TOBIT_SPEC.md, Section 6, "T5 result")
  b <- read_sim_pw()
  X <- cbind(1, b$x1, b$x2, b$f1 == levels(b$f1)[2], b$f1 == levels(b$f1)[3])
  xb <- drop(X %*% c(0.3, 0.5, -0.4, 0.3, 0.6))
  cut <- function(p, sf) stats::uniroot(function(cc) mean(sf(cc - xb)) - p, c(-30, 30), tol = 1e-12)$root
  draw <- function(k, r, n, err, L, wt = FALSE) {
    set.seed(51061027 + 1000 * (k - 1) + r)
    e <- if (err == "t3") stats::rt(n, 3) else stats::rnorm(n)
    ys <- xb[1:n] + e
    kp <- ys > L
    data.frame(y = ys[kp], x1 = b$x1[1:n][kp], x2 = b$x2[1:n][kp], f1 = b$f1[1:n][kp], w = if (wt) b$w[1:n][kp] else 1)
  }
  # design 10 (t(3) errors, 20% kept), replication 841: 91 rows, the maximum
  # 44 SDs out, the check's margin 0.06%; Newton stops short of it even with
  # 20,000 steps
  d841 <- draw(10, 841, 500, "t3", cut(0.20, function(z) stats::pt(z, 3, lower.tail = FALSE)))
  expect_identical(nrow(d841), 91L)
  dm <- reject_data(limreg_fit(d841, "y", cv2, "f1", "truncated", lower = cut(0.20, function(z) stats::pt(z, 3, lower.tail = FALSE))),
                    "maximum_near_boundary")
  expect_gt(dm$ratio, 40)
  expect_lt(dm$ratio, 50)
  # design 8 (weighted, 5% kept), replication 978: converges within the
  # default 2,000 steps, not within 300
  L8 <- cut(0.05, function(z) stats::pnorm(z, lower.tail = FALSE))
  d978 <- draw(8, 978, 500, "normal", L8, wt = TRUE)
  f978 <- limreg_fit(d978, "y", cv2, "f1", "truncated", lower = L8, seType = "robust", weights = "w")
  expect_identical(f978$fit$status, "converged")
  expect_gt(f978$fit$iterations, 300)
  expect_reject(limreg_fit(d978, "y", cv2, "f1", "truncated", lower = L8, seType = "robust", weights = "w", maxIter = 300),
                "maximum_near_boundary")
  # design 4 (n = 2,000, 2% kept), replication 506: 34 rows, one of them the
  # only row of the reference level, so the intercept is nearly unidentified;
  # the maximum exists (sigma 1.5 SDs) but its information is nearly singular
  L4 <- cut(0.02, function(z) stats::pnorm(z, lower.tail = FALSE))
  d506 <- draw(4, 506, 2000, "normal", L4)
  expect_identical(as.vector(table(d506$f1))[1], 1L)
  di <- reject_data(limreg_fit(d506, "y", cv2, "f1", "truncated", lower = L4), "information_singular")
  expect_lte(di$stationarity, 1e-5)
})

test_that("heavy truncation: the 85th and 97th percentile cuts fit, and the WARNING fires below 10%", {
  f85 <- limreg_fit(dr[dr$a > cut85, ], "a", cv2, "f1", "truncated", lower = cut85)
  expect_edge_fit(f85, "truncated", "heavy85")
  f97 <- limreg_fit(dr[dr$a > cut97, ], "a", cv2, "f1", "truncated", lower = cut97)
  expect_edge_fit(f97, "truncated", "heavy97")
  # the fitted model puts 18.8% and 40.4% within the limits, so no WARNING
  expect_equal(f85$fit$mean_pr, 0.188, tolerance = 1e-3)
  expect_equal(f97$fit$mean_pr, 0.404, tolerance = 1e-3)
  expect_false("heavy_truncation" %in% c(note_codes(f85), note_codes(f97)))
  # a large sample truncated far out: 1,515 of 40,000 rows kept (3.8%), and
  # the fit puts 5.4% within the limit
  set.seed(50961027)
  n <- 40000
  x <- stats::rnorm(n)
  ys <- 1 + 0.5 * x + stats::rnorm(n)
  dh <- data.frame(y = ys, x = x)[ys > 3, ]
  fh <- limreg_fit(dh, "y", "x", NULL, "truncated", lower = 3)
  expect_true("heavy_truncation" %in% note_codes(fh))
  expect_equal(get_note(fh, "heavy_truncation")$data$percent, 100 * fh$fit$mean_pr)
  expect_lt(fh$fit$mean_pr, 0.1)
})

test_that("the limits and the outcome rules", {
  expect_reject(limreg_fit(dt, "c", cv2, "f1", "tobit"), "limits_none")
  expect_reject(limreg_fit(dr, "a", cv2, "f1", "truncated"), "limits_none")
  expect_identical(reject_data(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 15, upper = 0), "limits_order"),
                   list(lower = 15, upper = 0))
  expect_reject(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 5, upper = 5), "limits_order")
  expect_reject(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = NA_real_), "bad_argument")
  expect_reject(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = "0"), "bad_argument")
  db <- reject_data(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 1, upper = 15), "dep_beyond_limit")
  expect_identical(db[c("n_below", "min", "n_above")], list(n_below = 677L, min = 0, n_above = 0L))
  du <- reject_data(limreg_fit(dt, "c", cv2, "f1", "tobit", upper = 10), "dep_beyond_limit")
  expect_identical(du$n_above, sum(dt$c > 10))
  expect_identical(du$max, 15)
  # Stata's tobit counts the values below ll(1) as censored, without a message (behavior)
  expect_identical(stata_rc("beyond", "tobit"), c(0, 0))
  expect_identical(lim_edge_value(e, "beyond", "tobit", "tobit", "N_lc", tol = NULL)$value, c(677, 677))
  dtr <- reject_data(limreg_fit(dr, "a", cv2, "f1", "truncated", lower = 300), "dep_beyond_truncation")
  expect_identical(dtr[c("n", "n_lower", "n_upper")], list(n = 380L, n_lower = 380L, n_upper = 0L))
  dat <- reject_data(limreg_fit(dr, "y_at", cv2, "f1", "truncated", lower = 250), "dep_beyond_truncation")
  expect_identical(dat[c("n", "n_lower")], list(n = 1L, n_lower = 1L))
  dup <- reject_data(limreg_fit(dr, "a", cv2, "f1", "truncated", lower = 250, upper = 700), "dep_beyond_truncation")
  expect_identical(dup$n_upper, sum(dr$a >= 700))
  # Stata's truncreg drops those rows with only a note (behavior)
  expect_identical(lim_edge_value(e, "beyond_trunc", "truncated", "truncreg", "N", tol = "default")$value, 1620)
  expect_reject(limreg_fit(transform(dt, cf = factor(c)), "cf", cv2, "f1", "tobit", lower = 0), "dep_not_numeric")
})

test_that("no observation at a limit: no_censored, the coefficients of OLS and its SEs times sqrt((n - k)/n)", {
  f <- limreg_fit(dt, "c", cv2, "f1", "tobit", lower = -10, upper = 100)
  expect_true("no_censored" %in% note_codes(f))
  expect_identical(f$summary$n, c(0L, 2000L, 0L))
  ols <- stats::lm(c ~ x1 + x2 + f1, data = dt)
  b <- f$coefs$estimate
  expect_lte(max(abs(b - stats::coef(ols)) / abs(stats::coef(ols))), 1e-9)
  expect_lte(max(abs(f$coefs$se / sqrt(diag(stats::vcov(ols))) - sqrt((2000 - 5) / 2000))), 1e-9)
  expect_edge_fit(f, "tobit", "no_cens")
  expect_false("no_censored" %in% note_codes(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 0)))
})

test_that("collinearity, missing values, few clusters, weights and no predictors match the references", {
  fc <- limreg_fit(dt, "c", c("x1", "x2", "x3"), "f1", "tobit", lower = 0, upper = 15)
  expect_identical(get_note(fc, "collinear_omitted")$data$keys, "cov:x3")
  expect_edge_fit(fc, "tobit", "collinear")
  fcr <- limreg_fit(dr, "a", c("x1", "x2", "x3"), "f1", "truncated", lower = 250)
  expect_edge_fit(fcr, "truncated", "collinear")
  fm <- limreg_fit(dt, "c", c("x1_miss", "x2"), "f1", "tobit", lower = 0, upper = 15)
  expect_identical(get_note(fm, "rows_dropped")$data$n, 25L)
  expect_edge_fit(fm, "tobit", "x1_miss")
  expect_edge_fit(limreg_fit(dr, "a", c("x1_miss", "x2"), "f1", "truncated", lower = 250), "truncated", "x1_miss")
  for (g in c("g3", "g5", "g6")) {
    ft <- limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 0, upper = 15, seType = "cluster", cluster = g)
    expect_identical(get_note(ft, "few_clusters")$data$G, as.integer(substr(g, 2, 2)))
    expect_edge_fit(ft, "tobit", "few_clust", "cluster", "none", g)
    expect_edge_fit(limreg_fit(dr, "a", cv2, "f1", "truncated", lower = 250, seType = "cluster", cluster = g),
                    "truncated", "few_clust", "cluster", "none", g)
  }
  for (model in c("tobit", "truncated")) {
    d <- if (model == "tobit") dt else dr
    dep <- if (model == "tobit") "c" else "a"
    lims <- if (model == "tobit") list(0, 15) else list(250, NULL)
    fw <- limreg_fit(d, dep, cv2, "f1", model, lower = lims[[1]], upper = lims[[2]], seType = "cluster", cluster = "cluster_id",
                     weights = "w_all")
    expect_identical(note_codes(fw)[1:3], c("rows_dropped", "negative_weights_dropped", "zero_weights_dropped"))
    expect_edge_fit(fw, model, "w_kept", "cluster", "w", "cluster_id")
    f0 <- limreg_fit(d, dep, NULL, NULL, model, lower = lims[[1]], upper = lims[[2]])
    expect_true("no_slopes" %in% note_codes(f0))
    expect_edge_fit(f0, model, "no_pred")
    expect_edge_fit(limreg_fit(d, dep, NULL, NULL, model, lower = lims[[1]], upper = lims[[2]], seType = "cluster",
                               cluster = "cluster_id"), model, "no_pred", "cluster", "none", "cluster_id")
    expect_edge_fit(limreg_fit(d, dep, NULL, NULL, model, lower = lims[[1]], upper = lims[[2]], seType = "cluster",
                               cluster = "cluster_id", weights = "w"), model, "no_pred", "cluster", "w", "cluster_id")
  }
  # Stata: negative weights stop tobit and truncreg (r(402)); missing and zero weights run silently
  expect_identical(stata_rc("w_neg", "tobit"), 402)
  expect_identical(stata_rc("w_neg", "truncated"), 402)
  expect_identical(stata_rc("w_zero", "tobit"), 0)
})

test_that("weights under model-based SEs, weights times 10 and all weights 1", {
  expect_reject(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 0, weights = "w"), "weights_se_not_allowed")
  expect_reject(limreg_fit(dr, "a", cv2, "f1", "truncated", lower = 250, weights = "w"), "weights_se_not_allowed")
  for (model in c("tobit", "truncated")) {
    d <- if (model == "tobit") dt else dr
    dep <- if (model == "tobit") "c" else "a"
    lims <- if (model == "tobit") list(0, 15) else list(250, NULL)
    d$w10 <- 10 * d$w
    d$one <- 1
    fw <- limreg_fit(d, dep, cv2, "f1", model, lims[[1]], lims[[2]], seType = "robust", weights = "w")
    f10 <- limreg_fit(d, dep, cv2, "f1", model, lims[[1]], lims[[2]], seType = "robust", weights = "w10")
    expect_equal(f10$coefs$estimate, fw$coefs$estimate, tolerance = 1e-10)
    expect_equal(f10$coefs$se, fw$coefs$se, tolerance = 1e-10)
    expect_equal(f10$fit$ll, 10 * fw$fit$ll, tolerance = 1e-12)
    expect_equal(f10$margins$e$ame$se, fw$margins$e$ame$se, tolerance = 1e-10)
    f1 <- limreg_fit(d, dep, cv2, "f1", model, lims[[1]], lims[[2]], seType = "robust", weights = "one")
    fu <- limreg_fit(d, dep, cv2, "f1", model, lims[[1]], lims[[2]], seType = "robust")
    expect_equal(f1$coefs[c("estimate", "se", "z", "p")], fu$coefs[c("estimate", "se", "z", "p")], tolerance = 1e-12)
    expect_equal(f1$fit$ll, fu$fit$ll, tolerance = 1e-12)
  }
})

test_that("an empty dataset, one cluster, names with spaces and accents, and ordered factors", {
  expect_reject(limreg_fit(dt[0, ], "c", cv2, "f1", "tobit", lower = 0), "no_rows")
  d1 <- transform(dt, one = 1)
  expect_reject(limreg_fit(d1, "c", cv2, "f1", "tobit", lower = 0, seType = "cluster", cluster = "one"), "too_few_clusters")
  expect_reject(limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 0, seType = "cluster"), "cluster_missing")
  base <- limreg_fit(dt, "c", cv2, "f1", "tobit", lower = 0, upper = 15)
  dn <- dt[c("c", "x1", "x2", "f1")]
  names(dn) <- c("contribution \u00e9t\u00e9", "x one", "x\u00b2", "income \u00fc")
  levels(dn[[4]]) <- c("Low \u00e9", "Mid", "High income, top")
  fn <- limreg_fit(dn, names(dn)[1], names(dn)[2:3], names(dn)[4], "tobit", lower = 0, upper = 15)
  expect_equal(fn$coefs$estimate, base$coefs$estimate, tolerance = 1e-14)
  expect_equal(fn$margins$ystar$ame$se, base$margins$ystar$ame$se, tolerance = 1e-14)
  expect_identical(fn$coefs$label[4], "income \u00fc: Mid")
  do <- dt
  do$f1 <- factor(do$f1, levels = fr_f1_levels, ordered = TRUE)
  fo <- limreg_fit(do, "c", cv2, "f1", "tobit", lower = 0, upper = 15)
  expect_equal(fo$coefs$estimate, base$coefs$estimate, tolerance = 1e-14)
  expect_identical(fo$coefs$key, base$coefs$key)
})
