# test-outputs-reject.R
#
# 1.4.0, phase U7 (IMPROVEMENTS_SPEC.md, Sections 20.1 and 21; the owner's
# decision 3 on U6): an analysis that ends in a rejection writes nothing to
# its Output columns. U6 checked this from a scratch script outside the
# repository (jamovi_dev\u6_work\reject_outputs.R); this file makes it a
# test. The cells are the 8 REJECT cells of the edge group "outputs"
# (helper-edge-matrix.R, em_outputs_cases(); their codes in
# fixtures/edge_matrix_outputs_expected.csv) and U4's Linear Regression with
# ln(y) where y is at or below 0. Each runs with every Output of its analysis
# ticked, through its private option state as test-outputs.R does (an Output
# option is not an argument: decision 1's exception), and must:
#   - end in the analysis's own rejection, with its own code (the code the
#     estimator raised last, as em_call() reads it);
#   - raise no other error and no warning;
#   - write no row number and no value to any Output.

# Every Output of each analysis
rj_outputs <- list(ols = c("predictOV", "residsOV"), binreg = "probOV", fracreg = c("predictOV", "residsOV"),
                   ordreg = "probsOV", mnreg = "probsOV", poissonreg = "meanOV", nbreg = "meanOV", tobitreg = "xbOV",
                   truncatedreg = "xbOV", intreg = "xbOV", panelreg = c("xbOV", "residsOV"))

# Run one analysis with every Output ticked; record the rejection codes the
# estimator raised, the calls to jmvcore::reject(), the warnings, the error,
# and what each Output holds
rj_run <- function(fun, args) {
  ns <- asNamespace("raidermetrics")
  data <- args$data
  for (v in args$factors) if (v %in% names(data)) data[[v]] <- as.factor(data[[v]])
  o <- do.call(get(paste0(fun, "Options"), envir = ns)$new, args[names(args) != "data"])
  p <- o$.__enclos_env__$private
  for (nm in rj_outputs[[fun]]) {
    p$.options[[nm]]$value <- list(value = TRUE, synced = list())
    p$.env[[nm]] <- TRUE
  }
  a <- get(paste0(fun, "Class"), envir = ns)$new(options = o, data = data)
  rec <- new.env()
  rec$codes <- character(0)
  rec$rejects <- 0L
  rec$warnings <- character(0)
  orig_rm <- get("rm_reject", envir = ns)
  orig_jr <- jmvcore::reject
  err <- testthat::with_mocked_bindings(
    testthat::with_mocked_bindings(
      withCallingHandlers(
        tryCatch({
          a$init()
          a$run()
          NULL
        }, error = function(e) e),
        warning = function(w) {
          rec$warnings <- c(rec$warnings, conditionMessage(w))
          invokeRestart("muffleWarning")
        }),
      reject = function(formats, ...) {
        rec$rejects <- rec$rejects + 1L
        orig_jr(formats, ...)
      },
      .package = "jmvcore"),
    rm_reject = function(code, ...) {
      rec$codes <- c(rec$codes, code)
      orig_rm(code, ...)
    },
    .package = "raidermetrics")
  written <- vapply(rj_outputs[[fun]], function(nm) {
    pr <- a$results[[nm]]$.__enclos_env__$private
    length(pr$.rowNums) + sum(lengths(pr$.values))
  }, 0)
  list(err = err, codes = rec$codes, rejects = rec$rejects, warnings = rec$warnings, written = written)
}

rj_expect <- function(x, code, where) {
  expect_true(inherits(x$err, "error"), label = paste(where, "ends in an error"))
  expect_identical(x$rejects, 1L, label = paste(where, "calls to jmvcore::reject()"))
  expect_identical(utils::tail(x$codes, 1), code, label = paste(where, "rejection code"))
  if (inherits(x$err, "error"))
    expect_false(startsWith(conditionMessage(x$err), "raidermetrics: "), label = paste(where, "is the analysis's own message"))
  expect_identical(x$warnings, character(0), label = paste(where, "warnings"))
  for (nm in names(x$written)) expect_identical(x$written[[nm]], 0, label = paste(where, nm, "row numbers and values"))
}

test_that("the 8 REJECT cells of the edge group \"outputs\", every Output ticked, write nothing", {
  cols <- em_columns()
  names(cols) <- vapply(cols, function(c) c$id, "")
  cases <- em_outputs_cases()
  names(cases) <- vapply(cases, function(c) c$id, "")
  cells <- list(c("nbreg_zi", "P01", "inflation_not_identified"), c("nbreg_zi", "P03", "inflation_not_identified"),
                c("nbreg_zi", "P05", "inflation_not_identified"), c("truncatedreg", "P07", "dep_beyond_truncation"),
                c("panelreg_re", "P01", "weights_estimator_not_allowed"),
                c("panelreg_re", "P03", "weights_estimator_not_allowed"),
                c("panelreg_be", "P01", "weights_estimator_not_allowed"),
                c("panelreg_be", "P03", "weights_estimator_not_allowed"))
  for (cl in cells) {
    col <- cols[[cl[1]]]
    case <- cases[[cl[2]]]
    b <- case$build(em_data(col$data), col, col$roles, 1)
    se <- em_se(col, 1, case$weights)
    args <- em_args(col, b$data, b$roles, se, use_weights = case$weights, opts = b$opts %||% list())
    rj_expect(rj_run(col$fun, args), cl[3], paste(cl[1], cl[2], se))
  }
})

test_that("Linear Regression with ln(y) and y at or below 0, both Outputs ticked, writes nothing", {
  d <- em_data("ols")
  expect_lt(min(d$y), 0)
  x <- rj_run("ols", list(data = d, dep = "y", depTransform = "log", covs = c("x1", "x2"), factors = "f1"))
  rj_expect(x, "log_domain_outcome", "ols ln(y)")
})
