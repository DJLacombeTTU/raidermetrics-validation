# test-terms-auxfit.R
#
# The auxiliary-fit audit of 1.1.0 (CLAUDE.md, standing rule 9;
# INTERACTIONS_SPEC.md, Sections 3.9, 3.11 and 12; phase X7), as 1.0.0's R3
# audit made test-r3-guards.R. Each auxiliary fit 1.1.0 added is forced to
# fail, by non-convergence, by each existence rule that can reject it, and by
# a rejection or an R error inside it:
#   the restricted fits behind the likelihood-ratio tests of each term and
#   each variable: binary; Poisson and negative binomial; ZIP and ZINB; the
#   proportional-odds and generalized ordered models; the multinomial logit
#   and probit (Tests of Each Predictor's term rows and Tests of Each
#   Variable); Tobit, truncated and interval;
#   the units check's refit of an IHS outcome (linear and panel).
# Only the restricted fit without the product x1 x x2 is made to fail, so the
# rows whose test drops the product (the term x1 x x2, and the variables x1
# and x2 with all their terms) must be blank with term_test_unavailable's
# footnote, every other row and every other table unchanged, and the analysis
# shown. A units check whose refit fails leaves only the Units Check table
# empty, with units_check_unavailable's footnote. No data are known to reach
# these failures, so the solvers are mocked (as test-r3-guards.R does). The
# columns, data and options are the edge matrix's (helper-edge-matrix.R).

ax_is_blank <- function(x) all(is.na(x) | as.character(x) == "")
ax_cell_notes <- function(table, key, col) unlist(table$getCell(rowKey = key, col)$footnotes)
ax_table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))

# A column's call with x1 x x2 and the test tables, at model-based standard
# errors (where the tests are likelihood-ratio tests)
ax_args <- function(id, opts = list()) {
  col <- em_columns()[[id]]
  a <- em_args(col, em_data(col$data), col$roles, if (col$fun == "panelreg") "model" else "oim")
  r <- col$roles
  a$modelTerms <- list(r$cov1, r$cov2, r$fac, c(r$cov1, r$cov2))
  a$varTests <- TRUE
  if (col$fun != "mnreg") a$termTests <- TRUE
  a[names(opts)] <- opts
  list(col = col, args = a)
}
ax_run <- function(x) do.call(getExportedValue("raidermetrics", x$col$fun), x$args)

# The restricted fit without the product: a design matrix whose columns have
# keys, none of them a product
ax_without_product <- function(X) {
  k <- colnames(X)
  !is.null(k) && !any(grepl("prod:", k, fixed = TRUE)) && any(grepl("cov:", k, fixed = TRUE))
}
ax_first_matrix <- function(a) Find(is.matrix, a)

ax_test_tables <- c("termTests", "varTests", "predTests")

# The failed run against the full one: every table but the tests identical;
# in the tests, the rows that drop the product blank with the footnote, the
# others identical
ax_expect_local <- function(full, failed, x, label) {
  ft <- em_tables(full)
  gt <- em_tables(failed)
  expect_setequal(names(gt), names(ft))
  for (tn in setdiff(names(ft), ax_test_tables))
    expect_identical(gt[[tn]], ft[[tn]], label = paste(label, tn))
  expect_identical(unname(vapply(Filter(function(i) inherits(i, "Notice"), failed$items), function(i) i$content, "")),
                   unname(vapply(Filter(function(i) inherits(i, "Notice"), full$items), function(i) i$content, "")),
                   label = paste(label, "Notices"))
  r <- x$col$roles
  prod_label <- paste(r$cov1, intToUtf8(215), r$cov2)
  hit <- list(termTests = prod_label, predTests = prod_label, varTests = c(r$cov1, r$cov2))
  blanked <- 0
  for (tn in intersect(ax_test_tables, names(ft))) {
    a <- ft[[tn]]
    b <- gt[[tn]]
    expect_identical(b$.key, a$.key, label = paste(label, tn, "rows"))
    stat <- intersect(c("stat", "chi2"), names(a))[1]
    tab <- failed[[tn]]
    for (i in seq_len(nrow(a))) {
      if (a$term[i] %in% hit[[tn]]) {
        blanked <- blanked + 1
        expect_true(ax_is_blank(b[[stat]][i]) && ax_is_blank(b$p[i]), label = paste(label, tn, a$term[i], "blank"))
        notes <- ax_cell_notes(tab, a$.key[i], stat)
        expect_true(any(grepl("is not available: the model without", notes, fixed = TRUE)),
                    label = paste(label, tn, a$term[i], "footnote"))
      } else {
        expect_identical(b[i, ], a[i, ], label = paste(label, tn, a$term[i], "unchanged"))
      }
    }
  }
  expect_true(blanked >= 3, label = paste(label, "the product's rows blanked"))
}

# A solver mocked to fail in the restricted fit without the product only;
# `how` a function of its result (non-convergence, an existence rule), or
# "reject" or "error", raised in place of the fit
ax_failing <- function(name, how, restricted = function(a) ax_without_product(ax_first_matrix(a))) {
  orig <- get(name, envir = asNamespace("raidermetrics"))
  force(orig)
  force(how)
  function(...) {
    if (restricted(list(...))) {
      if (identical(how, "reject")) rm_reject("not_converged")
      if (identical(how, "error")) stop("a forced error in the restricted fit")
      return(how(orig(...)))
    }
    orig(...)
  }
}
ax_unconverged <- function(r) {
  r$status <- "max_iter"
  r
}
ax_modes <- list(unconverged = ax_unconverged, reject = "reject", error = "error")

# Run the column with each mock in `mocks` (a list of lists of bindings) and
# check the failure stays local
ax_audit <- function(id, mocks, opts = list()) {
  x <- ax_args(id, opts)
  full <- ax_run(x)
  for (m in names(mocks)) {
    lab <- paste(id, m)
    failed <- tryCatch(local({
      do.call(local_mocked_bindings, c(mocks[[m]], list(.package = "raidermetrics")))
      ax_run(x)
    }), error = function(e) e)
    if (inherits(failed, "error")) {
      fail(paste(lab, "took down the analysis:", conditionMessage(failed)))
      next
    }
    ax_expect_local(full, failed, x, lab)
  }
}
ax_solver_modes <- function(solver, modes = ax_modes) {
  out <- lapply(modes, function(h) stats::setNames(list(ax_failing(solver, h)), solver))
  stats::setNames(out, paste(solver, names(modes)))
}

test_that("binary: the LR tests' restricted fit fails locally", {
  ax_audit("binreg", c(ax_solver_modes("binreg_newton"),
                       ax_solver_modes("binreg_combination_check", list(combination = function(r) {
                         r$reject <- TRUE
                         r
                       }))))
})

test_that("Poisson: the LR tests' restricted fit fails locally", {
  ax_audit("poissonreg", ax_solver_modes("countreg_newton"), opts = list(seType = "oim"))
})

test_that("negative binomial: the LR tests' restricted fit fails locally", {
  # the existence rule: alpha at the boundary (ln alpha <= -20) in the
  # restricted NB2 fit
  ax_audit("nbreg", c(ax_solver_modes("countreg_newton"),
                      ax_solver_modes("countreg_newton", list(alpha_boundary = function(r) {
                        r$theta[length(r$theta)] <- -25
                        r
                      }))))
})

# ZIP and ZINB's restricted fit: the zero-inflated Newton run (the existence
# rule: the fit identified, its information's condition number at most 1e14)
# and the fit without inflation that starts it
ax_zi_modes <- function() {
  c(ax_solver_modes("countreg_zi_newton"),
    ax_solver_modes("countreg_zi_newton", list(not_identified = function(r) {
      r$kappa_end <- 1e15
      r
    })),
    ax_solver_modes("countreg_plain_fit", list(reject = "reject", error = "error")))
}

test_that("ZIP: the LR tests' restricted fit fails locally", {
  ax_audit("poissonreg_zi", ax_zi_modes(), opts = list(seType = "oim"))
})

test_that("ZINB: the LR tests' restricted fit fails locally", {
  ax_audit("nbreg_zi", ax_zi_modes())
})

test_that("ordered, proportional odds: the LR tests' restricted fit fails locally", {
  # the existence rule: the combination check of the restricted fit, which
  # follows its Newton run
  flag <- new.env()
  orig_nr <- get("ordreg_newton", envir = asNamespace("raidermetrics"))
  orig_cc <- get("ml_combination_check", envir = asNamespace("raidermetrics"))
  combination <- list(
    ordreg_newton = function(X, ...) {
      flag$on <- ax_without_product(X)
      orig_nr(X, ...)
    },
    ml_combination_check = function(...) {
      r <- orig_cc(...)
      if (isTRUE(flag$on)) r$reject <- TRUE
      flag$on <- FALSE
      r
    })
  ax_audit("ordreg", c(ax_solver_modes("ordreg_newton"), list(`ml_combination_check combination` = combination)))
})

test_that("ordered, generalized: the LR tests' restricted fit fails locally", {
  r <- em_columns()$ordreg$roles
  ax_audit("ordreg", ax_solver_modes("ordreg_newton_gen"), opts = list(vary = r$cov2))
})

# The multinomial restricted fit theta = A phi without the product: no
# column of A reaches the product's coefficients
ax_mn_mocks <- function() {
  without <- function(a) {
    X <- a[[3]]
    A <- a[[1]]
    j <- grep("prod:", colnames(X), fixed = TRUE)
    k <- ncol(X)
    rows <- unlist(lapply(seq_len(nrow(A) %/% k) - 1, function(e) e * k + j))
    length(j) > 0 && all(A[rows, ] == 0)
  }
  modes <- list(unconverged = function(r) NA_real_, reject = "reject", error = "error")
  mocks <- lapply(modes, function(h) list(mnreg_restricted_ll = ax_failing("mnreg_restricted_ll", h, without)))
  stats::setNames(mocks, paste("mnreg_restricted_ll", names(modes)))
}

test_that("multinomial logit: the LR tests' restricted fits fail locally", {
  ax_audit("mnreg", ax_mn_mocks())
})

test_that("multinomial probit: the LR tests' restricted fits fail locally", {
  ax_audit("mnreg_probit", ax_mn_mocks())
})

test_that("Tobit: the LR tests' restricted fit fails locally", {
  ax_audit("tobitreg", ax_solver_modes("limreg_newton"))
})

test_that("truncated: the LR tests' restricted fit fails locally", {
  ax_audit("truncatedreg", ax_solver_modes("limreg_newton_truncated"))
})

test_that("interval: the LR tests' restricted fit fails locally", {
  ax_audit("intreg", ax_solver_modes("limreg_newton_interval"))
})

# The units check: its refit (the same fit with the outcome divided by 100,
# .unitsCheck = FALSE) rejected or failing leaves only the Units Check table
# empty, with its footnote; everything else as the run without the failure
ax_units_audit <- function(id, fit_name) {
  col <- em_columns()[[id]]
  a <- em_args(col, em_data(col$data), col$roles, col$se[1])
  a$depTransform <- "ihs"
  a$ame <- TRUE
  a$mem <- TRUE
  x <- list(col = col, args = a)
  full <- ax_run(x)
  expect_true(full$unitsCheck$visible && length(full$unitsCheck$rowKeys) > 0, label = paste(id, "units check shown"))
  refit <- function(a) identical(a$.unitsCheck, FALSE)
  for (m in c("reject", "error")) {
    lab <- paste(id, fit_name, m)
    mocks <- stats::setNames(list(ax_failing(fit_name, m, refit)), fit_name)
    failed <- tryCatch(local({
      do.call(local_mocked_bindings, c(mocks, list(.package = "raidermetrics")))
      ax_run(x)
    }), error = function(e) e)
    if (inherits(failed, "error")) {
      fail(paste(lab, "took down the analysis:", conditionMessage(failed)))
      next
    }
    ft <- em_tables(full)
    gt <- em_tables(failed)
    for (tn in setdiff(names(ft), "unitsCheck")) expect_identical(gt[[tn]], ft[[tn]], label = paste(lab, tn))
    expect_equal(length(failed$unitsCheck$rowKeys), 0, label = paste(lab, "units check empty"))
    expect_true(any(grepl("The units check is not available", ax_table_notes(failed$unitsCheck), fixed = TRUE)),
                label = paste(lab, "units check footnote"))
    # ihs_units's WARNING reads the units check, so it goes with it
    keep <- function(res) Filter(function(t) !grepl("measured in hundreds", t, fixed = TRUE),
                                 unname(vapply(Filter(function(i) inherits(i, "Notice"), res$items), function(i) i$content, "")))
    expect_identical(keep(failed), keep(full), label = paste(lab, "Notices"))
  }
}

test_that("Linear Regression: the units check's refit fails locally", {
  ax_units_audit("ols", "ols_fit")
})

test_that("Panel Regression: the units check's refit fails locally, every estimator", {
  for (id in c("panelreg_fe", "panelreg_pooled", "panelreg_re", "panelreg_be", "panelreg_fd"))
    ax_units_audit(id, "panelreg_fit")
})
