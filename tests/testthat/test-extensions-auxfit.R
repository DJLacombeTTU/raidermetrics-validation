# test-extensions-auxfit.R
#
# The auxiliary-fit audit of 1.3.0 (CLAUDE.md, standing rule 9; EXTENSIONS_
# SPEC.md, Sections 4.7, 6.4, 6.5 and 10, phase Y6), as test-terms-auxfit.R
# audits 1.1.0's. Each auxiliary fit 1.3.0 added is forced to fail, by
# non-convergence and by a rejection or an R error raised inside it, in the
# jamovi layer (nbreg(), poissonreg()):
#   the score test's NB1 fit (Section 6.4), and the Poisson fit that starts
#   it: NB2 is used, with ziscore_nb1_unavailable, or the test is
#   unavailable;
#   the score test's NB2 refit on its own rows (Section 6.5, a candidate with
#   missing values), and its NB2 fit on the zero-inflated model's rows: the
#   test is unavailable (ziscore_unavailable);
#   the restricted zero-inflated refits behind the inflation equation's rows
#   of Tests of Each Variable (E2) and Tests of Model Terms (E4): the rows
#   whose test drops the inflation product blank with term_test_unavailable's
#   footnote.
# In each case every other table is identical to the run without the
# failure, and the analysis is shown. A failure raised inside a score-test
# fit carries its own reason value (poisson_failed, nb1_failed, nb2_failed;
# data only, the owner's decision after Y6). No data are known to reach these
# failures, so the solvers are mocked.

xa_is_blank <- function(x) all(is.na(x) | as.character(x) == "")
xa_cell_notes <- function(table, key, col) unlist(table$getCell(rowKey = key, col)$footnotes)
xa_table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
xa_notices <- function(res) unname(vapply(Filter(function(i) inherits(i, "Notice"), res$items), function(i) i$content, ""))
xa_ns <- asNamespace("raidermetrics")

# The count data as the edge matrix reads them, and an analysis's call
xa_data <- function() em_data("count")
xa_run <- function(fn, args) do.call(getExportedValue("raidermetrics", fn), args)
xa_run_mocked <- function(fn, args, mocks) {
  tryCatch(local({
    do.call(testthat::local_mocked_bindings, c(mocks, list(.package = "raidermetrics")))
    xa_run(fn, args)
  }), error = function(e) e)
}

# A function of the namespace failing while `active()` holds: `how` a
# function of its result (non-convergence), or "reject" or "error", raised in
# place of the call
xa_failing <- function(name, how, active) {
  orig <- get(name, envir = xa_ns)
  force(orig)
  force(how)
  function(...) {
    if (active(list(...))) {
      if (identical(how, "reject")) rm_reject("not_converged")
      if (identical(how, "error")) stop("a forced error in an auxiliary fit")
      return(how(orig(...)))
    }
    orig(...)
  }
}

# A flag set while a function of the namespace runs (the score test's own
# computations), so that a solver shared with the analysis fails only there
xa_flagged <- function(name, flag) {
  orig <- get(name, envir = xa_ns)
  force(orig)
  function(...) {
    flag$on <- TRUE
    on.exit(flag$on <- FALSE)
    orig(...)
  }
}

# ---- the score test --------------------------------------------------------

xa_zs_args <- function(extra = list()) {
  utils::modifyList(list(data = xa_data(), dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                         exposure = "months_observed", inflCovs = c("x1", "x2", "w"), inflFactors = "f1", ziScore = TRUE), extra)
}

# The failed run against the full one: every table but the score test's
# identical; the score test's table empty, with ziscore_unavailable's Notice,
# or (NB1) shown with NB2 as its baseline and ziscore_nb1_unavailable's
# footnote
xa_expect_zs_local <- function(full, failed, label, nb1 = FALSE) {
  if (inherits(failed, "error")) {
    fail(paste(label, "took down the analysis:", conditionMessage(failed)))
    return(invisible())
  }
  ft <- em_tables(full)
  gt <- em_tables(failed)
  for (tn in setdiff(names(ft), "ziScore")) expect_identical(gt[[tn]], ft[[tn]], label = paste(label, tn))
  expect_true("ziScore" %in% names(ft), label = paste(label, "the full run shows the test"))
  zs_text <- "score test for zero inflation"
  keep <- function(res) Filter(function(t) !grepl(zs_text, t, ignore.case = TRUE), xa_notices(res))
  expect_identical(keep(failed), keep(full), label = paste(label, "other Notices"))
  if (nb1) {
    a <- ft$ziScore
    b <- gt$ziScore
    num <- names(a)[vapply(a, is.numeric, TRUE)]
    expect_identical(b[num], a[num], label = paste(label, "the test's values (NB2 chosen in both)"))
    expect_true(any(grepl("variance proportional to the mean could not be estimated", xa_table_notes(failed$ziScore), fixed = TRUE)),
                label = paste(label, "ziscore_nb1_unavailable's footnote"))
  } else {
    expect_false("ziScore" %in% names(gt) && nrow(gt$ziScore) > 0 && any(!is.na(unlist(gt$ziScore[vapply(gt$ziScore, is.numeric, TRUE)]))),
                 label = paste(label, "the test's table holds no value"))
    expect_true(any(grepl("is not available", xa_notices(failed), fixed = TRUE) & grepl(zs_text, xa_notices(failed), ignore.case = TRUE)),
                label = paste(label, "ziscore_unavailable's Notice"))
  }
}

xa_modes <- function(unconverged) list(unconverged = unconverged, reject = "reject", error = "error")

test_that("the score test's NB1 fit fails locally: NB2 is used (ziscore_nb1_unavailable)", {
  args <- xa_zs_args()
  full <- xa_run("nbreg", args)
  always <- function(a) TRUE
  for (m in names(xa_modes(NULL))) {
    how <- xa_modes(function(r) list(status = "unavailable", reason = "not_converged"))[[m]]
    failed <- xa_run_mocked("nbreg", args, list(countreg_nb1_fit = xa_failing("countreg_nb1_fit", how, always)))
    xa_expect_zs_local(full, failed, paste("countreg_nb1_fit", m), nb1 = TRUE)
  }
  # NB1's own solver failing inside its fit
  for (m in c("reject", "error")) {
    failed <- xa_run_mocked("nbreg", args, list(countreg_nb1_eval = xa_failing("countreg_nb1_eval", m, always)))
    xa_expect_zs_local(full, failed, paste("countreg_nb1_eval", m), nb1 = TRUE)
  }
})

test_that("the Poisson fit that starts NB1 fails locally: the test is unavailable", {
  args <- xa_zs_args()
  full <- xa_run("nbreg", args)
  flag <- new.env()
  on <- function(a) isTRUE(flag$on)
  for (m in names(xa_modes(NULL))) {
    how <- xa_modes(function(r) {
      r$status <- "max_iter"
      r
    })[[m]]
    failed <- xa_run_mocked("nbreg", args, list(countreg_ziscore_core = xa_flagged("countreg_ziscore_core", flag),
                                               countreg_newton = xa_failing("countreg_newton", how, on)))
    xa_expect_zs_local(full, failed, paste("the Poisson fit", m))
  }
})

test_that("the score test's NB2 refit on its own rows fails locally: the test is unavailable", {
  d <- xa_data()
  d$w[1:5] <- NA
  args <- xa_zs_args(list(data = d))
  full <- xa_run("nbreg", args)
  expect_true(any(grepl("rows", xa_table_notes(full$ziScore), fixed = TRUE)), label = "the refit's rows footnote")
  flag <- new.env()
  on <- function(a) isTRUE(flag$on)
  for (m in names(xa_modes(NULL))) {
    how <- xa_modes(function(r) {
      r$converged <- FALSE
      r
    })[[m]]
    failed <- xa_run_mocked("nbreg", args, list(countreg_ziscore_plain = xa_flagged("countreg_ziscore_plain", flag),
                                               countreg_plain_fit = xa_failing("countreg_plain_fit", how, on)))
    xa_expect_zs_local(full, failed, paste("the NB2 refit", m))
  }
})

test_that("the score test's NB2 fit on the zero-inflated model's rows fails locally: the test is unavailable", {
  args <- list(data = xa_data(), dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
               zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", ziScore = TRUE)
  full <- xa_run("nbreg", args)
  flag <- new.env()
  on <- function(a) isTRUE(flag$on)
  for (m in names(xa_modes(NULL))) {
    how <- xa_modes(function(r) {
      r$converged <- FALSE
      r
    })[[m]]
    failed <- xa_run_mocked("nbreg", args, list(countreg_ziscore_zi = xa_flagged("countreg_ziscore_zi", flag),
                                               countreg_plain_fit = xa_failing("countreg_plain_fit", how, on)))
    xa_expect_zs_local(full, failed, paste("the zero-inflated path's NB2 fit", m))
  }
})

test_that("a thrown failure in the score test's fits carries its own reason value (data only)", {
  reason_of <- function(f, code) {
    n <- Filter(function(x) identical(x$code, code), f$notes)
    if (length(n)) n[[1]]$data$reason else NA_character_
  }
  fit_mocked <- function(args, mocks) local({
    do.call(testthat::local_mocked_bindings, c(mocks, list(.package = "raidermetrics")))
    do.call(countreg_fit, args)
  })
  base <- list(xa_data(), "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2",
               inflCovs = c("x1", "x2", "w"), inflFactors = "f1", ziScore = TRUE)
  d_miss <- xa_data()
  d_miss$w[1:5] <- NA
  refit <- base
  refit[[1]] <- d_miss
  zi <- list(xa_data(), "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = "nb2",
             zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", ziScore = TRUE)
  flag <- new.env()
  on <- function(a) isTRUE(flag$on)
  for (m in c("reject", "error")) {
    f <- fit_mocked(base, list(countreg_nb1_fit = xa_failing("countreg_nb1_fit", m, function(a) TRUE)))
    expect_identical(reason_of(f, "ziscore_nb1_unavailable"), "nb1_failed", label = paste("NB1", m))
    expect_identical(f$ziscore$status, "ok", label = paste("NB1", m, "status"))
    expect_identical(f$ziscore$baseline, "nb2", label = paste("NB1", m, "baseline"))
    f <- fit_mocked(base, list(countreg_ziscore_core = xa_flagged("countreg_ziscore_core", flag),
                               countreg_newton = xa_failing("countreg_newton", m, on)))
    expect_identical(f$ziscore, list(status = "unavailable", reason = "poisson_failed"), label = paste("Poisson", m))
    expect_identical(reason_of(f, "ziscore_unavailable"), "poisson_failed", label = paste("Poisson", m, "note"))
    f <- fit_mocked(refit, list(countreg_ziscore_plain = xa_flagged("countreg_ziscore_plain", flag),
                                countreg_plain_fit = xa_failing("countreg_plain_fit", m, on)))
    expect_identical(f$ziscore, list(status = "unavailable", reason = "nb2_failed"), label = paste("NB2 refit", m))
    f <- fit_mocked(zi, list(countreg_ziscore_zi = xa_flagged("countreg_ziscore_zi", flag),
                             countreg_plain_fit = xa_failing("countreg_plain_fit", m, on)))
    expect_identical(f$ziscore, list(status = "unavailable", reason = "nb2_failed"), label = paste("zero-inflated NB2", m))
  }
})

# ---- the restricted inflation refits (E2, E4) ------------------------------

# A zero-inflated model with the inflation product x2 x w, w in the inflation
# equation only, both tests on, at model-based SEs (LR tests)
xa_zi_args <- function(fn) {
  list(data = xa_data(), dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
       zeroInflated = TRUE, inflCovs = c("x2", "w"), inflFactors = "f1",
       inflModelTerms = list("x2", "f1", "w", c("x2", "w")), seType = "oim", termTests = TRUE, varTests = TRUE)
}
# The restricted zero-inflated fit without the inflation product: an
# inflation design (the second matrix) whose columns have keys, none of them
# the product
xa_without_infl_product <- function(a) {
  mats <- Filter(is.matrix, a)
  if (length(mats) < 2) return(FALSE)
  k <- colnames(mats[[2]])
  !is.null(k) && length(k) >= 1 && !any(grepl("prod:", k, fixed = TRUE))
}

xa_expect_tests_local <- function(full, failed, label) {
  if (inherits(failed, "error")) {
    fail(paste(label, "took down the analysis:", conditionMessage(failed)))
    return(invisible())
  }
  ft <- em_tables(full)
  gt <- em_tables(failed)
  expect_setequal(names(gt), names(ft))
  for (tn in setdiff(names(ft), c("termTests", "varTests"))) expect_identical(gt[[tn]], ft[[tn]], label = paste(label, tn))
  expect_identical(xa_notices(failed), xa_notices(full), label = paste(label, "Notices"))
  prod_label <- paste("x2", intToUtf8(215), "w")
  hit <- list(termTests = prod_label, varTests = c("x2", "w"))
  blanked <- 0
  for (tn in c("termTests", "varTests")) {
    a <- ft[[tn]]
    b <- gt[[tn]]
    expect_identical(b$.key, a$.key, label = paste(label, tn, "rows"))
    stat <- intersect(c("stat", "chi2"), names(a))[1]
    for (i in seq_len(nrow(a))) {
      infl <- tn == "varTests" || startsWith(a$.key[i], "eq:inflate|")
      if (infl && a$term[i] %in% hit[[tn]]) {
        blanked <- blanked + 1
        expect_true(xa_is_blank(b[[stat]][i]) && xa_is_blank(b$p[i]), label = paste(label, tn, a$term[i], "blank"))
        expect_true(any(grepl("is not available: the model without", xa_cell_notes(failed[[tn]], a$.key[i], stat), fixed = TRUE)),
                    label = paste(label, tn, a$term[i], "footnote"))
      } else {
        expect_identical(b[i, ], a[i, ], label = paste(label, tn, a$term[i], "unchanged"))
      }
    }
  }
  # the inflation product's term row, and the rows of x2 and w (E2: w is in
  # the inflation equation only)
  expect_identical(blanked, 3, label = paste(label, "the rows that drop the inflation product"))
}

for (fn in c("poissonreg", "nbreg")) {
  local({
    fn <- fn
    test_that(paste(fn, "zero-inflated: the restricted inflation refits fail locally (E2, E4)"), {
      args <- xa_zi_args(fn)
      full <- xa_run(fn, args)
      modes <- list(unconverged = function(r) {
        r$status <- "max_iter"
        r
      }, not_identified = function(r) {
        r$kappa_end <- 1e15
        r
      }, reject = "reject", error = "error")
      for (m in names(modes)) {
        failed <- xa_run_mocked(fn, args, list(countreg_zi_newton = xa_failing("countreg_zi_newton", modes[[m]], xa_without_infl_product)))
        xa_expect_tests_local(full, failed, paste(fn, "countreg_zi_newton", m))
      }
    })
  })
}
