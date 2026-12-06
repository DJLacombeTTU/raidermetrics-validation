# test-mnreg-ondemand.R
#
# mnreg_fit()'s on-demand arguments (M4 Stage B): with every table on (the
# defaults) the results equal those recorded from the M3p code, within
# 1e-12 (identical() until R3's F1 moved the Wald statistics' last bits)
# (tests/testthat/fixtures/mnreg_m3p_fits.hex: the binary serialization,
# xz-compressed, as hexadecimal text so that the ASCII guard on tests/ holds;
# from commit 6081081), for both links, the grid, edge fits and rejections;
# a table turned off is NULL and changes nothing else; the arguments are
# checked. Also the warm starts of the LR tests' restricted fits: the full
# estimate projected onto the constraint.

d <- read_sim_mn()

test_that("with every table on, mnreg_fit() equals the M3p code's results", {
  hex <- paste(readLines(testthat::test_path("fixtures", "mnreg_m3p_fits.hex")), collapse = "")
  bytes <- as.raw(strtoi(substring(hex, seq(1, nchar(hex), 2), seq(2, nchar(hex), 2)), 16L))
  fix <- unserialize(memDecompress(bytes, "xz"))
  expect_identical(length(fix), 27L)
  e <- read_mn_edge_data()
  e$mode <- factor(mn_labels[e$mode], levels = mn_labels)
  codes <- function(x) factor(as.character(x), levels = as.character(sort(unique(x))))
  e$f_one <- codes(e$f_one)
  e$f_never <- codes(e$f_never)
  nc <- rbind(e, e[1, ])
  nc$x1[nrow(nc)] <- 200
  nc$mode[nrow(nc)] <- "Walk"
  comb <- e
  comb$mode <- factor(mn_labels[e$y_comb], levels = mn_labels)
  data_of <- list(sim = d, edge = e, nc = nc, comb = comb)
  for (p in fix) {
    a <- c(list(data = data_of[[p$data]]), p$args[!vapply(p$args, is.null, TRUE)])
    r <- tryCatch(do.call(mnreg_fit, a), raidermetrics_reject = function(err) list(code = err$code, data = err$data))
    # 1.4.0's positions (IMPROVEMENTS_SPEC.md, Section 3.5, row ii-6), which
    # the M3p code did not return: set aside by name after a check of its
    # length, so every other element is compared with the stored fit as before
    if (!is.null(r$positions)) {
      expect_length(r$positions, r$fit$n)
      r$positions <- NULL
    }
    # Within 1e-12 (relative), not identical(): since R3's F1 every Wald
    # quadratic form is solved on the correlation scale (wald_quad()), which
    # moves the Wald statistics in their last bits (3e-16 relative)
    expect_equal(r, p$result, tolerance = 1e-12, label = paste(p$data, paste(unlist(p$args), collapse = " ")))
  }
})

test_that("a table turned off is NULL, and the others are unchanged", {
  for (link in c("logit", "probit")) {
    full <- mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = link)
    off <- mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = link, ame = FALSE, mem = FALSE, predMargins = FALSE,
                     predTests = FALSE, combineTests = FALSE, rrr = FALSE)
    for (nm in c("ame", "mem", "pred_probs", "pred_tests", "combine_tests", "rrr", "ame_vcov", "mem_vcov", "pm_vcov"))
      expect_null(off[[nm]], label = paste(link, nm))
    for (nm in c("coefs", "vcov", "fit", "fitted", "mem_at", "notes")) expect_identical(off[[nm]], full[[nm]], label = paste(link, nm))
    one <- mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = link, ame = FALSE, predTests = FALSE, combineTests = TRUE)
    expect_identical(one$combine_tests, full$combine_tests)
    expect_null(one$pred_tests)
  }
})

test_that("the on-demand arguments are checked", {
  for (nm in c("ame", "mem", "predMargins", "predTests", "combineTests", "rrr")) {
    for (bad in list(NA, "yes", c(TRUE, FALSE), 1)) {
      r <- expect_reject(do.call(mnreg_fit, c(list(d, "mode", "x1"), stats::setNames(list(bad), nm))), "bad_argument")
      expect_identical(r$data$argument, nm)
    }
  }
})

test_that("warm starts: the restricted fits start from the full estimate projected onto the constraint", {
  ns <- asNamespace("raidermetrics")
  k <- 5
  J <- 4
  for (link in c("logit", "probit")) {
    th <- unname(mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = link)$coefs$estimate)
    B <- matrix(th, k)
    # Test (a): the tested coefficients zero, every other one as estimated
    for (cols in list(2, 3, 4:5)) {
      idx <- ns$mnreg_index(cols, k, J - 1)
      A <- diag(length(th))[, -idx, drop = FALSE]
      # (a least-squares solve: equal to the estimate to the last bit or so, and exactly zero where tested)
      s0 <- drop(A %*% ns$mnreg_restricted_start(A, th))
      expect_identical(s0[idx], rep(0, length(idx)))
      expect_equal(s0[-idx], th[-idx], tolerance = 1e-15)
    }
    # Test (b) for two non-base outcomes: their slopes at their average
    m <- ns$mnreg_pair_matrices(2, 3, 1L, k, J)
    S <- matrix(drop(m$A %*% ns$mnreg_restricted_start(m$A, th)), k)
    avg <- (B[-1, 1] + B[-1, 2]) / 2
    expect_equal(S[-1, 1], avg, tolerance = 1e-15)
    expect_equal(S[-1, 2], avg, tolerance = 1e-15)
    expect_equal(S[1, ], B[1, ], tolerance = 1e-15)
    expect_equal(S[, 3], B[, 3], tolerance = 1e-15)
    # Test (b) with the base: the other outcome's slopes zero
    m <- ns$mnreg_pair_matrices(1, 3, 1L, k, J)
    S <- matrix(drop(m$A %*% ns$mnreg_restricted_start(m$A, th)), k)
    expect_identical(S[-1, 2], rep(0, k - 1))
    expect_equal(S[, -2], B[, -2], tolerance = 1e-15)
    # The warm start reaches the cold start's maximum in fewer steps
    X <- model.matrix(~ x1 + x2 + f1, d)
    y <- as.integer(d$mode)
    w <- rep(1, nrow(d))
    start <- if (link == "logit") ns$mnreg_start(y, w, J, 1L, k) else ns$mnreg_probit_start(y, w, J, 1L, k)
    warm <- ns$mnreg_newton(X, y, w, J, 1L, 300, A = m$A, phi0 = ns$mnreg_restricted_start(m$A, th), link = link)
    cold <- ns$mnreg_newton(X, y, w, J, 1L, 300, A = m$A, phi0 = qr.solve(m$A, start), link = link)
    expect_identical(warm$status, "converged")
    expect_lt(warm$iterations, cold$iterations)
    expect_equal(warm$ll, cold$ll, tolerance = 1e-12)
  }
})
