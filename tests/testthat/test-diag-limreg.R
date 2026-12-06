# test-diag-limreg.R
#
# The Tobit family's heteroskedasticity test and conditional-moment
# normality test (DIAGNOSTICS_SPEC.md, Sections 4.1 and 4.2; R/limreg_diag.R)
# against pipeline 88's committed references under the decision rule
# (Stata's stata_diag_limreg.dta, the judged reference, and the independent
# r_diag_limreg.rds), and the bootstrap p-value against the R reference
# exactly (Section 11.3): at B = 9,999 against 88e's committed
# r_diag_cmboot.rds (the Tobit case), and at B = 499 against 88e's own
# computation (validation/limreg_r_lib.R's Newton fit, the same draws), run
# here. The limit combinations pipeline 88 does not cover (a nonzero lower
# limit; an upper limit only) are checked against limreg_r_lib.R's fit and
# an independent maximization of the heteroskedastic likelihood. Also the
# bracket codes, the grid rule (V0-D), the cluster and weights blanks, and
# the caller's random-number state.

lim_env <- new.env()
sys.source(validation_path("limreg_r_lib.R"), envir = lim_env)

# Data with f1's labels in value order
lim_read <- function(name) {
  d <- haven::read_dta(validation_path("data", paste0(name, ".dta")))
  labs <- sort(attr(d$f1, "labels"))
  d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
  as.data.frame(haven::zap_labels(d))
}
ref88 <- function(file, model, spec, case, block) {
  x <- terms_read_ref(file)
  r <- x[x$model == model & x$spec == spec & x$case == case & x$block == block, ]
  stats::setNames(r$value, r$quantity)
}
# Compare named values with both references (p-values by the p rule)
expect_88 <- function(actual, model, spec, case, block, label) {
  for (file in c("stata_diag_limreg.dta", "r_diag_limreg.rds")) {
    ref <- ref88(file, model, spec, case, block)[names(actual)]
    expect_false(anyNA(ref), label = paste(label, file, "has the quantities"))
    pr <- names(actual) == "p"
    if (any(!pr)) expect_parity(actual[!pr], ref[!pr], paste(label, block, file))
    if (any(pr)) expect_parity(actual[pr], ref[pr], paste(label, block, file, "p"), p_rule = TRUE)
  }
}
codes_of <- function(notes) vapply(notes, function(nt) nt$code, character(1))

# Fit and its diagnostic design with the same arguments
lim_case <- function(data, dep, covs, factors, ...) {
  fit <- limreg_fit(data, dep, covs, factors, marginStats = character(0), ...)
  limreg_diag_design(fit, data, dep, covs, factors, ...)
}
c2 <- c("x1", "x2")

test_that("the heteroskedasticity test: LR and Wald against pipeline 88 in every spec and SE case (Section 4.1)", {
  tb <- lim_read("sim_tobit")
  tt <- lim_read("sim_terms_tobit")
  dg <- lim_read("sim_diag_tobit")
  specs <- list(
    tobit = list(d = tb, model = "tobit", args = list(dep = "contrib_pct", lower = 0, upper = 15)),
    band = list(d = tb, model = "interval", args = list(dep = NULL, lowerBound = "contrib_lo", upperBound = "contrib_hi")),
    terms = list(d = tt, model = "tobit", args = list(dep = "ycens", lower = 0, upper = 4, modelTerms = list("x1", "x2", "income", "f1", c("x1", "x2")),
                                                     transforms = list(income = "log"))),
    dhet = list(d = dg, model = "tobit", args = list(dep = "yhet", lower = 0, upper = 10)),
    dskew = list(d = dg, model = "tobit", args = list(dep = "yskew", lower = 0, upper = 10)),
    dnorm = list(d = dg, model = "tobit", args = list(dep = "ynorm", lower = 0, upper = 10)))
  for (sp in names(specs)) {
    s <- specs[[sp]]
    covs <- if (sp == "terms") c("x1", "x2", "income") else c2
    base <- c(list(s$d, covs = covs, factors = "f1", model = s$model), s$args)
    dd <- do.call(lim_case, base)
    h <- limreg_diag_het(dd)
    expect_identical(h$test, "lr")
    expect_length(h$notes, 0)
    expect_88(c(lr = h$stat, df = h$df, p = h$p), s$model, sp, "oim", "het", sp)
    for (cs in c("robust", "cluster", "pw")) {
      args <- c(base, list(seType = if (cs == "pw") "robust" else cs, cluster = if (cs == "cluster") "cluster_id",
                           weights = if (cs == "pw") "w"))
      hw <- limreg_diag_het(do.call(lim_case, args))
      expect_identical(hw$test, "wald")
      expect_88(c(chi2 = hw$stat, df = hw$df, p = hw$p), s$model, sp, cs, "het", paste(sp, cs))
    }
  }
})

test_that("the CM statistic against pipeline 88, every spec and lower limit 0 only (Section 4.2)", {
  tb <- lim_read("sim_tobit")
  tt <- lim_read("sim_terms_tobit")
  dg <- lim_read("sim_diag_tobit")
  cm_of <- function(dd) limreg_cm_stat(dd$theta, dd$X, dd$rows)
  expect_88(c(cm = cm_of(lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15))), "tobit", "tobit", "oim", "cm", "tobit")
  expect_88(c(cm = cm_of(lim_case(tb, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi"))),
            "interval", "band", "oim", "cm", "band")
  expect_88(c(cm = cm_of(lim_case(tt, "ycens", c("x1", "x2", "income"), "f1", model = "tobit", lower = 0, upper = 4,
                                  modelTerms = list("x1", "x2", "income", "f1", c("x1", "x2")), transforms = list(income = "log")))),
            "tobit", "terms", "oim", "cm", "terms")
  for (sp in c("dhet", "dskew", "dnorm")) {
    dep <- switch(sp, dhet = "yhet", dskew = "yskew", dnorm = "ynorm")
    expect_88(c(cm = cm_of(lim_case(dg, dep, c2, "f1", model = "tobit", lower = 0, upper = 10))), "tobit", sp, "oim", "cm", sp)
  }
  # the lower limit 0 only: the rows at 15 are values
  expect_88(c(cm = cm_of(lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0))), "tobit", "ll0", "oim", "cm", "ll0")
})

# 88e's bootstrap at B replicates, by limreg_r_lib.R's fit (its code, run
# here): CM, B_ok, the count x and p
r_boot <- function(X, rows0, rowfun, B) {
  e <- lim_env
  cm_of <- function(f, rows) {
    k <- ncol(X)
    mu <- drop(X %*% f$th[1:k]); sg <- exp(f$th[[k + 1]])
    m <- limreg_cm_moments(mu, sg, rows)
    G <- cbind(f$S, m$m3, m$m4)
    sum(qr.fitted(qr(G), rep(1, nrow(G)))^2)
  }
  f0 <- e$lim_fit(X, rows0)
  cm0 <- cm_of(f0, rows0)
  k <- ncol(X); xb <- drop(X %*% f0$th[1:k]); sg <- exp(f0$th[[k + 1]])
  set.seed(12345, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  cms <- rep(NA_real_, B)
  for (r in seq_len(B)) {
    ys <- xb + sg * rnorm(length(xb))
    rows <- rowfun(ys)
    fr <- tryCatch(e$lim_fit(X, rows, start = f0$th), error = function(err) NULL)
    if (!is.null(fr) && fr$converged) cms[r] <- cm_of(fr, rows)
  }
  ok <- sum(!is.na(cms)); x <- sum(cms >= cm0, na.rm = TRUE)
  c(cm = cm0, B_ok = ok, x = x, p = (1 + x) / (ok + 1))
}

test_that("the bootstrap p-value equals the R reference's exactly: B = 499 in four cases, B = 9,999 for Tobit (Section 11.3)", {
  RNGkind("default", "default", "default")
  tb <- lim_read("sim_tobit")
  dg <- lim_read("sim_diag_tobit")
  rows_tobit <- function(a, b) function(ys) lim_env$lim_rows(ys, "tobit", a, b)
  band_rows <- function(ys) {
    lo <- ifelse(ys <= 0, NA, ifelse(ys <= 3, 0, ifelse(ys <= 6, 3, ifelse(ys <= 10, 6, ifelse(ys <= 15, 10, 15)))))
    hi <- ifelse(ys <= 0, 0, ifelse(ys <= 3, 3, ifelse(ys <= 6, 6, ifelse(ys <= 10, 10, ifelse(ys <= 15, 15, NA)))))
    lim_env$lim_rows(NULL, "interval", lo = lo, hi = hi)
  }
  cases <- list(
    tobit = list(d = tb, dd = function() lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15),
                 rows0 = function(X) lim_env$lim_rows(tb$contrib_pct, "tobit", 0, 15), rowfun = rows_tobit(0, 15)),
    band = list(d = tb, dd = function() lim_case(tb, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi"),
                rows0 = function(X) lim_env$lim_rows(NULL, "interval", lo = tb$contrib_lo, hi = tb$contrib_hi), rowfun = band_rows),
    dskew = list(d = dg, dd = function() lim_case(dg, "yskew", c2, "f1", model = "tobit", lower = 0, upper = 10),
                 rows0 = function(X) lim_env$lim_rows(dg$yskew, "tobit", 0, 10), rowfun = rows_tobit(0, 10)),
    dnorm = list(d = dg, dd = function() lim_case(dg, "ynorm", c2, "f1", model = "tobit", lower = 0, upper = 10),
                 rows0 = function(X) lim_env$lim_rows(dg$ynorm, "tobit", 0, 10), rowfun = rows_tobit(0, 10)))
  for (nm in names(cases)) {
    cs <- cases[[nm]]
    dd <- cs$dd()
    m <- limreg_diag_cm(dd, reps = 499L)
    r <- r_boot(dd$X, cs$rows0(dd$X), cs$rowfun, 499L)
    expect_parity(c(cm = m$stat), r["cm"], paste(nm, "CM against limreg_r_lib"))
    expect_identical(c(B_ok = m$B_ok, x = m$exceed), c(B_ok = as.integer(r[["B_ok"]]), x = as.integer(r[["x"]])),
                     label = paste(nm, "B = 499: replicates converged and exceeding"))
    expect_identical(m$p, r[["p"]], label = paste(nm, "B = 499: the p-value"))
    expect_identical(m$failures, 0L)
    expect_length(m$notes, 0)
  }
  # B = 9,999: the committed reference of 88e, the Tobit case
  ref <- terms_read_ref("r_diag_cmboot.rds")
  ref <- ref[ref$spec == "tobit", ]
  ref <- stats::setNames(ref$value, ref$quantity)
  m <- limreg_diag_cm(cases$tobit$dd(), reps = 9999L)
  expect_parity(c(cm = m$stat), ref["cm"], "tobit CM against 88e")
  expect_identical(c(B = m$B, B_ok = m$B_ok, x = m$exceed), c(B = 9999L, B_ok = as.integer(ref[["B_ok"]]), x = as.integer(ref[["x"]])))
  expect_identical(m$p, ref[["p"]])
})

test_that("the other limit combinations: a nonzero lower limit and an upper limit only", {
  RNGkind("default", "default", "default")
  tb <- lim_read("sim_tobit")
  tb$ynz <- pmax(tb$contrib_pct, 1)
  het_ll <- function(X, rows, th) {
    k <- ncol(X)
    mu <- drop(X %*% th[1:k]); sg <- exp(drop(cbind(1, X[, -1]) %*% th[-(1:k)]))
    pt <- rows$l == rows$u
    ll <- numeric(length(mu))
    ll[pt] <- stats::dnorm((rows$l[pt] - mu[pt]) / sg[pt], log = TRUE) - log(sg[pt])
    ll[!pt] <- log(stats::pnorm((rows$u[!pt] - mu[!pt]) / sg[!pt]) - stats::pnorm((rows$l[!pt] - mu[!pt]) / sg[!pt]))
    sum(ll)
  }
  for (cs in list(list(dep = "ynz", lower = 1, upper = NULL, label = "lower limit 1 only"),
                  list(dep = "ynz", lower = 1, upper = 15, label = "lower limit 1 and upper 15"),
                  list(dep = "contrib_pct", lower = NULL, upper = 15, label = "upper limit 15 only"))) {
    dd <- lim_case(tb, cs$dep, c2, "f1", model = "tobit", lower = cs$lower, upper = cs$upper)
    rowfun <- function(ys) lim_env$lim_rows(ys, "tobit", cs$lower, cs$upper)
    m <- limreg_diag_cm(dd, reps = 499L)
    r <- r_boot(dd$X, rowfun(tb[[cs$dep]]), rowfun, 499L)
    expect_parity(c(cm = m$stat), r["cm"], paste(cs$label, "CM"))
    expect_identical(c(m$B_ok, m$exceed), as.integer(r[c("B_ok", "x")]), label = paste(cs$label, "bootstrap counts"))
    expect_identical(m$p, r[["p"]], label = paste(cs$label, "bootstrap p"))
    # the heteroskedastic maximum, found independently by nlminb() from the
    # module's homoskedastic estimate, gives the same LR
    h <- limreg_diag_het(dd)
    nl <- stats::nlminb(c(dd$theta, 0, 0, 0, 0), function(th) -het_ll(dd$X, dd$rows, th),
                        control = list(rel.tol = 1e-15, x.tol = 1e-12, eval.max = 5000, iter.max = 2000))
    expect_parity(c(lr = h$stat), c(lr = 2 * (-nl$objective - dd$ll)), paste(cs$label, "LR against nlminb"))
    expect_identical(h$df, 4L)
  }
})

test_that("interval regression: bracket codes as the bands; the grid rule (V0-D); exact rows kept exact", {
  RNGkind("default", "default", "default")
  tb <- lim_read("sim_tobit")
  cuts <- c(0, 3, 6, 10, 15)
  tb$band <- ifelse(is.na(tb$contrib_lo), 1, ifelse(is.na(tb$contrib_hi), 6, match(tb$contrib_lo, cuts) + 1))
  dbr <- lim_case(tb, NULL, c2, "f1", model = "interval", bracketCode = "band", cutPoints = cuts, bracketLowOpen = TRUE, bracketHighOpen = TRUE)
  expect_true(dbr$brackets)
  h <- limreg_diag_het(dbr)
  expect_88(c(lr = h$stat, df = h$df, p = h$p), "interval", "band", "oim", "het", "brackets")
  expect_88(c(cm = limreg_cm_stat(dbr$theta, dbr$X, dbr$rows)), "interval", "band", "oim", "cm", "brackets")
  dbd <- lim_case(tb, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi")
  expect_identical(limreg_diag_cm(dbr, reps = 99L)[c("B_ok", "exceed", "p")], limreg_diag_cm(dbd, reps = 99L)[c("B_ok", "exceed", "p")])

  # a row whose interval is not one cell of the grid: blank with cm_no_grid
  tg <- tb
  i <- which(!is.na(tg$contrib_lo) & tg$contrib_lo == 3)[1]
  tg$contrib_hi[i] <- 10
  dng <- lim_case(tg, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi")
  cm <- limreg_diag_cm(dng)
  expect_true(is.na(cm$stat) && is.na(cm$p))
  expect_identical(codes_of(cm$notes), "cm_no_grid")
  expect_false(is.na(limreg_diag_het(dng)$stat))

  # rows observed exactly stay exact in the draws; the others take the cell
  # of the grid containing the draw, open beyond its ends
  te <- tb
  j <- which(!is.na(te$contrib_lo) & !is.na(te$contrib_hi))[1:5]
  te$contrib_lo[j] <- te$contrib_hi[j] <- c(1.5, 4, 7.25, 12, 2)
  dex <- lim_case(te, NULL, c2, "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi")
  sch <- limreg_cm_scheme(dex)
  expect_false(is.null(sch))
  ys <- seq(-2, 18, length.out = dex$n)
  rows <- sch(ys)
  expect_identical(rows$l[j], ys[j])
  expect_identical(rows$u[j], ys[j])
  k <- setdiff(seq_len(dex$n), j)
  cell <- findInterval(ys[k], cuts, left.open = TRUE)
  expect_identical(rows$l[k], c(-Inf, cuts)[cell + 1])
  expect_identical(rows$u[k], c(cuts, Inf)[cell + 1])
  expect_false(is.na(limreg_diag_cm(dex, reps = 99L)$p))
})

test_that("clustered SEs and weights blank the CM test; truncated regression has neither test (Section 4.2; decision 5)", {
  tb <- lim_read("sim_tobit")
  dc <- lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, seType = "cluster", cluster = "cluster_id")
  cm <- limreg_diag_cm(dc)
  expect_true(is.na(cm$stat) && is.na(cm$p))
  expect_identical(codes_of(cm$notes), "cm_cluster")
  dr <- lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, seType = "robust")
  expect_false(is.na(limreg_diag_cm(dr, reps = 99L)$p))
  dw <- lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, seType = "robust", weights = "w")
  cmw <- limreg_diag_cm(dw)
  expect_true(is.na(cmw$stat))
  expect_identical(codes_of(cmw$notes), "diag_weights")
  dwc <- lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, seType = "cluster", cluster = "cluster_id", weights = "w")
  expect_identical(codes_of(limreg_diag_cm(dwc)$notes), "cm_cluster")

  ts <- read_sim_truncated()
  ft <- limreg_fit(ts, "assets_k", c2, "f1", model = "truncated", lower = 250, marginStats = character(0))
  dt <- limreg_diag_design(ft, ts, "assets_k", c2, "f1", model = "truncated", lower = 250)
  expect_null(limreg_diag_het(dt))
  expect_null(limreg_diag_cm(dt))
  # no predictor: the heteroskedasticity test is blank
  d0 <- lim_case(tb, "contrib_pct", character(0), character(0), model = "tobit", lower = 0, upper = 15)
  h0 <- limreg_diag_het(d0)
  expect_true(is.na(h0$stat))
  expect_identical(codes_of(h0$notes), "diag_no_regressors")
})

test_that("the bootstrap leaves the caller's random-number state and kind unchanged", {
  tb <- lim_read("sim_tobit")
  dd <- lim_case(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(42)
  before <- .Random.seed
  limreg_diag_cm(dd, reps = 99L)
  expect_identical(.Random.seed, before)
  # another kind, restored with its state
  suppressWarnings(RNGkind("L'Ecuyer-CMRG", "Box-Muller", "Rounding"))
  set.seed(7)
  before <- .Random.seed
  limreg_diag_cm(dd, reps = 99L)
  expect_identical(RNGkind(), c("L'Ecuyer-CMRG", "Box-Muller", "Rounding"))
  expect_identical(.Random.seed, before)
  RNGkind("default", "default", "default")
  # with no stream yet, none is left behind
  if (exists(".Random.seed", envir = globalenv())) rm(".Random.seed", envir = globalenv())
  limreg_diag_cm(dd, reps = 9L)
  expect_false(exists(".Random.seed", envir = globalenv()))
  set.seed(NULL)
  # the same seed gives the same p, another seed another draw
  a <- limreg_diag_cm(dd, reps = 99L, seed = 12345L)
  b <- limreg_diag_cm(dd, reps = 99L, seed = 12345L)
  expect_identical(a, b)
  expect_identical(limreg_diag_cm(dd, reps = 99L, seed = 99L)$seed, 99L)
})

test_that("the design rebuilt for the tests is the fit's", {
  tb <- lim_read("sim_tobit")
  fit <- limreg_fit(tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15, marginStats = character(0))
  dd <- limreg_diag_design(fit, tb, "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15)
  ev <- limreg_eval(dd$theta, dd$X, dd$rows)
  expect_equal(ev$ll, fit$fit$ll, tolerance = 1e-12)
  expect_lt(max(abs(ev$g)), 1e-6)
  expect_error(limreg_diag_design(list(), tb, "contrib_pct", c2, "f1"), "not a limreg_fit")
  expect_error(limreg_diag_design(fit, tb[1:100, ], "contrib_pct", c2, "f1", model = "tobit", lower = 0, upper = 15), "does not reproduce")
})

test_that("the Wald form follows the package's Wald rule: invariant to a rescaled predictor, blank below full rank (V6, D16, D19, D20)", {
  # limreg_diag_het() solved V itself, which stopped the analysis with x1
  # times 1e8 or 1e-8 under clustered SEs (a reciprocal condition number of
  # about 1e-18), and with more variance coefficients than clusters. It now
  # uses vcov_rank() and wald_quad(), as the package's other Wald tests do.
  tb <- lim_read("sim_tobit")
  het <- function(d, cl = "cluster_id") {
    f <- limreg_fit(d, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15, seType = "cluster",
                    cluster = cl, marginStats = character(0))
    limreg_diag_het(limreg_diag_design(f, d, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15,
                                       seType = "cluster", cluster = cl))
  }
  h0 <- het(tb)
  expect_identical(h0$test, "wald")
  expect_true(is.finite(h0$stat))
  for (s in c(1e8, 1e-8)) {
    d <- tb
    d$x1 <- d$x1 * s
    h <- het(d)
    expect_equal(h$stat, h0$stat, tolerance = 1e-9, label = paste("x1 times", s))
    expect_identical(h$df, h0$df)
    expect_length(h$notes, 0)
  }
  # three clusters for four variance coefficients: rank at most 2, blank
  d <- tb
  d$cl3 <- d$cluster_id %% 3
  h <- het(d, "cl3")
  expect_true(is.na(h$stat) && is.na(h$p))
  expect_identical(vapply(h$notes, function(n) n$code, ""), "wald_rank")
  expect_identical(h$notes[[1]]$data$G, 3L)
  expect_identical(h$notes[[1]]$data$q, 4L)
  expect_true(h$notes[[1]]$data$rank < 4)
})
