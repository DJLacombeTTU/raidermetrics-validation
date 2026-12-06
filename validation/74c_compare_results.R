# 74c_compare_results.R
#
# Pipeline 74, third script: the second invariance layer of 1.1.0 (phase X4,
# Part 5; INTERACTIONS_SPEC.md, Sections 10.3 and 10.6). With no declared
# terms, every analysis's *_fit() returns 1.0.0's value. The coefficients,
# standard errors, fit statistics, tests, notes and every other element are
# identical() to 1.0.0's. The marginal effects and margins agree within the
# R3 numerics class (CLAUDE.md, standing rule 8; CONVENTIONS 7:
# |new - 1.0.0| <= 1e-12 + 1e-10 x |1.0.0|), number by number, with their
# keys, labels, reasons and every other column identical(): Sections 3.2 and
# 3.4 compute them by a new path.
#
# The 1.0.0 code is exported with git archive (no worktree, no checkout in
# the clone) into <dir>/release-1.0.0, unless that folder already holds
# version 1.0.0. A worker script, written to <dir>, runs the grid below in its
# own R process for each version, loading that version's tree with
# pkgload::load_all(), and saves every case's return value (or its
# rejection) to <dir>/74c_<version>.rds. The comparison then walks the two
# values of each case element by element.
#
# The grid: each analysis on its bundled data set (data/*.omv, read as jamovi
# passes it, uitest/read_omv.R), every SE type, unweighted and with weights,
# every model variant (link, distribution, exposure, zero inflation, the
# generalized ordered model, the multinomial probit, every panel estimator
# on the balanced and unbalanced panels, time effects, Mundlak and Hausman),
# with every margin 1.0.0 computes (Multinomial Regression with ame, mem,
# predMargins, predTests, combineTests and rrr on; the Tobit family with
# every statistic). Linear and Panel Regression have no margins in 1.0.0.
#
# The margin elements, compared within the R3 class: ame, mem, mem_at,
# pred_margins, pred_probs, ame_vcov, mem_vcov, pm_vcov and margins (the Tobit
# family's). Everything else must be identical().
#
# Run from the repository root with R 4.5.3, <dir> outside the repository,
# pinned as CLAUDE.md's "Common commands" says (the workers inherit the
# affinity), with both variables set in the command that starts it:
#   $env:RAIDERMETRICS_74C_DIR = '<dir>'; $env:RM_VALIDATION_LIB = '<lib>'; $p = Start-Process
#     -FilePath "C:\Program Files\R\R-4.5.3\bin\x64\Rterm.exe"
#     -ArgumentList '--no-echo','--no-restore','--file=validation/74c_compare_results.R' ...
# Writes  <dir>/74c_grid.rds (the grid, for the workers), <dir>/74c_cases.csv
#         (each case: analysis, status in each version), <dir>/74c_leaves.csv
#         (each compared element: case, path, class, largest absolute
#         difference), <dir>/74c_summary.csv (per analysis: the counts per
#         class and the largest difference in the R3 class),
#         <dir>/74c_set_aside.csv (D-5, below: each field set aside, its
#         length and the length expected), and prints RESULT. Nothing is
#         written to the repository.
#
# 1.4.0 (phase U3; IMPROVEMENTS_SPEC.md, D-5): every fit's value gains
# `positions`, and Panel Regression's pooled, FE and RE values gain `fitted`
# and `residuals` (Section 3.5, row ii-1, and D-3). They are set aside by
# name, where 1.0.0's value lacks them, after a check of their lengths, and
# add no leaf, so 74c_cases.csv, 74c_leaves.csv and 74c_summary.csv are as
# before; everything else is compared as before.

source("validation/r_validation_lib.R")
validation_lib_use("Script 74c", c("pkgload", "jsonlite"))

dir <- Sys.getenv("RAIDERMETRICS_74C_DIR")
if (!nzchar(dir)) stop("Set RAIDERMETRICS_74C_DIR to a work folder outside the repository.")
dir.create(dir, showWarnings = FALSE, recursive = TRUE)
dir <- normalizePath(dir, winslash = "/")
repo <- normalizePath(getwd(), winslash = "/")
if (startsWith(dir, repo)) stop("RAIDERMETRICS_74C_DIR must be outside the repository.")
rel <- file.path(dir, "release-1.0.0")
if (!file.exists(file.path(rel, "DESCRIPTION"))) {
  tarfile <- file.path(dir, "release-1.0.0.tar")
  st <- system2("git", c("archive", "--format=tar", "-o", shQuote(tarfile), "release-1.0.0"))
  if (st != 0) stop("git archive failed")
  utils::untar(tarfile, exdir = rel)
}
if (!identical(unname(read.dcf(file.path(rel, "DESCRIPTION"), fields = "Version")[1, 1]), "1.0.0")) {
  stop(rel, " does not hold version 1.0.0")
}
t0 <- Sys.time()

# ------------------------------------------------------------- the grid
# Each case: id, analysis, fn, data (a data/*.omv name), args (1.0.0's
# arguments only)
grid <- list()
case <- function(analysis, fn, data, ...) {
  args <- list(...)
  id <- paste(analysis, data, paste(vapply(names(args), function(n) paste0(n, "=", paste(args[[n]], collapse = "+")), ""),
                                    collapse = ","), sep = "|")
  grid[[length(grid) + 1]] <<- list(id = id, analysis = analysis, fn = fn, data = data, args = args)
}
add_cases <- function(analysis, fn, data, base, types, weighted, cluster = "cluster_id") {
  sc <- c(lapply(types, function(t) list(seType = t)), lapply(weighted, function(t) list(seType = t, weights = "w")))
  for (s in sc) {
    a <- c(base, s)
    if (identical(s$seType, "cluster")) a$cluster <- cluster
    do.call(case, c(list(analysis, fn, data), a))
  }
}
# Linear Regression
add_cases("ols", "ols_fit", "sim_ols", list(dep = "y", covs = c("x1", "x2"), factors = "f1"),
          c("classical", "hc1", "hc3", "cluster"), c("hc1", "cluster"))
# Binary Regression, the 0/1 outcome and the two-level factor
for (link in c("logit", "probit")) {
  add_cases("binreg", "binreg_fit", "sim_binary", list(dep = "ybin", covs = c("x1", "x2"), factors = "f1", link = link),
            c("oim", "robust", "cluster"), c("robust", "cluster"))
  case("binreg", "binreg_fit", "sim_binary", dep = "ybin_f", covs = c("x1", "x2"), factors = "f1", link = link)
}
# Fractional Regression
for (link in c("logit", "probit")) {
  add_cases("fracreg", "fracreg_fit", "sim_fractional", list(dep = "stock_share", covs = c("x1", "x2"), factors = "f1", link = link),
            c("robust", "cluster", "oim"), c("robust", "cluster"))
}
# Poisson and negative binomial, with exposure and without; zero inflation
for (model in c("poisson", "nb2")) {
  add_cases("countreg", "countreg_fit", "sim_count", list(dep = "late_payments", covs = c("x1", "x2"), factors = "f1",
                                                          exposure = "months_observed", model = model),
            c("oim", "robust", "cluster"), c("robust", "cluster"))
  case("countreg", "countreg_fit", "sim_count", dep = "late_payments", covs = c("x1", "x2"), factors = "f1", model = model)
  add_cases("countreg_zi", "countreg_fit", "sim_count", list(dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                                                             exposure = "months_observed", model = model, zeroInflated = TRUE,
                                                             inflCovs = "x1", inflFactors = "f1"),
            c("oim", "robust", "cluster"), "robust")
}
# Ordered Regression: proportional odds; generalized (x2 varies)
for (link in c("logit", "probit")) {
  add_cases("ordreg", "ordreg_fit", "sim_ordinal", list(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", link = link),
            c("oim", "robust", "cluster"), c("robust", "cluster"))
  add_cases("ordreg_gen", "ordreg_fit", "sim_ordinal", list(dep = "y_ord_f", covs = "x1", factors = "f1", vary = "x2", link = link),
            c("oim", "robust"), character(0))
}
# Multinomial Regression, every table on
for (link in c("logit", "probit")) {
  add_cases("mnreg", "mnreg_fit", "sim_multinomial", list(dep = "mode", covs = c("x1", "x2"), factors = "f1", link = link,
                                                          ame = TRUE, mem = TRUE, predMargins = TRUE, predTests = TRUE,
                                                          combineTests = TRUE, rrr = TRUE),
            if (link == "logit") c("oim", "robust", "cluster") else c("oim", "robust"), "robust")
}
# Tobit, truncated and interval regression, every statistic (marginStats NULL)
add_cases("tobit", "limreg_fit", "sim_tobit", list(dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", model = "tobit",
                                                   lower = 0, upper = 15),
          c("oim", "robust", "cluster"), c("robust", "cluster"))
case("tobit", "limreg_fit", "sim_tobit", dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", model = "tobit", lower = 0)
add_cases("truncated", "limreg_fit", "sim_truncated", list(dep = "assets_k", covs = c("x1", "x2"), factors = "f1",
                                                           model = "truncated", lower = 250),
          c("oim", "robust", "cluster"), c("robust", "cluster"))
add_cases("interval", "limreg_fit", "sim_tobit", list(dep = NULL, covs = c("x1", "x2"), factors = "f1", model = "interval",
                                                      lowerBound = "contrib_lo", upperBound = "contrib_hi", lower = 0, upper = 15),
          c("oim", "robust", "cluster"), c("robust", "cluster"))
# Panel Regression: every estimator, both panels
for (data in c("sim_panel", "sim_panel_unbal")) {
  base <- list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio", "educ_yrs"),
               factors = c("employment", "region"))
  for (est in c("pooled", "fe", "fd", "be", "re")) {
    for (se in c("model", "cluster")) {
      if (est == "be" && se == "cluster") next
      do.call(case, c(list("panelreg", "panelreg_fit", data), base, list(estimator = est, seType = se)))
    }
  }
  for (est in c("pooled", "fe", "fd")) {
    do.call(case, c(list("panelreg", "panelreg_fit", data), base, list(estimator = est, seType = "cluster", weights = "hh_weight")))
  }
  do.call(case, c(list("panelreg", "panelreg_fit", data), base, list(estimator = "fe", timeEffects = TRUE, hausman = TRUE, seType = "model")))
  do.call(case, c(list("panelreg", "panelreg_fit", data), base, list(estimator = "re", mundlak = TRUE, hausman = TRUE, seType = "cluster")))
  do.call(case, c(list("panelreg", "panelreg_fit", data), base, list(estimator = "fd", timeEffects = TRUE, seType = "cluster")))
}
if (anyDuplicated(vapply(grid, `[[`, "", "id"))) stop("two cases of the grid have the same id")
saveRDS(grid, file.path(dir, "74c_grid.rds"))

# ------------------------------------------------------------ the worker
# Run from the repository root (the validation library and its pins, the
# reader of .omv files and the data are the repository's); loads the tree it
# is given, records where raidermetrics was loaded from, and checks the
# other loaded namespaces under the validation library's rules with
# raidermetrics unloaded (validation_lib_check() accepts raidermetrics only
# from the repository itself).
worker <- file.path(dir, "74c_worker.R")
writeLines(c(
  "# 74c_worker.R, written by validation/74c_compare_results.R",
  "args <- commandArgs(trailingOnly = TRUE)",
  "pkg <- args[1]; out <- args[2]; gridfile <- args[3]",
  "source('validation/r_validation_lib.R')",
  "validation_lib_use('Script 74c worker', c('pkgload', 'jsonlite'))",
  "suppressMessages(pkgload::load_all(pkg, quiet = TRUE, export_all = FALSE))",
  "loaded_from <- normalizePath(getNamespaceInfo('raidermetrics', 'path'), winslash = '/')",
  "if (!identical(loaded_from, normalizePath(pkg, winslash = '/'))) stop('raidermetrics was loaded from ', loaded_from)",
  "cat('raidermetrics', as.character(getNamespaceVersion('raidermetrics')), 'from', loaded_from, '\\n')",
  "source('uitest/read_omv.R')",
  "omv_cache <- list()",
  "omv <- function(nm) { if (is.null(omv_cache[[nm]])) omv_cache[[nm]] <<- read_omv(file.path('data', paste0(nm, '.omv'))); omv_cache[[nm]] }",
  "grid <- readRDS(gridfile)",
  "ns <- asNamespace('raidermetrics')",
  "res <- lapply(grid, function(cs) tryCatch(do.call(get(cs$fn, envir = ns), c(list(omv(cs$data)), cs$args)),",
  "  raidermetrics_reject = function(e) list(.rejected = e$code, .data = e$data),",
  "  error = function(e) list(.error = conditionMessage(e))))",
  "names(res) <- vapply(grid, function(cs) cs$id, '')",
  "saveRDS(res, out)",
  "cat('cases', length(res), '| rejected', sum(vapply(res, function(r) !is.null(r$.rejected), TRUE)),",
  "    '| errors', sum(vapply(res, function(r) !is.null(r$.error), TRUE)), '\\n')",
  "pkgload::unload('raidermetrics')",
  "validation_lib_check('Script 74c worker')"
), worker)

rscript <- file.path(R.home("bin"), "Rscript.exe")
run_version <- function(pkg, tag) {
  out <- file.path(dir, paste0("74c_", tag, ".rds"))
  log <- file.path(dir, paste0("74c_", tag, ".log"))
  if (file.exists(out)) unlink(out)
  t1 <- Sys.time()
  st <- system2(rscript, c(shQuote(worker), shQuote(pkg), shQuote(out), shQuote(file.path(dir, "74c_grid.rds"))),
                stdout = log, stderr = log)
  if (st != 0 || !file.exists(out)) stop("the ", tag, " worker failed; see ", log)
  cat(sprintf("%s: %.1f s\n", tag, as.numeric(difftime(Sys.time(), t1, units = "secs"))))
  cat(paste0("  ", readLines(log), "\n"), sep = "")
  readRDS(out)
}
old <- run_version(rel, "1.0.0")
new <- run_version(repo, "dev")

# -------------------------------------------------------- the comparison
margin_elems <- c("ame", "mem", "mem_at", "pred_margins", "pred_probs", "ame_vcov", "mem_vcov", "pm_vcov", "margins")
r3_ok <- function(a, b) abs(a - b) <= 1e-12 + 1e-10 * abs(b)
leaves <- list()
add_leaf <- function(case, path, class, diff = NA_real_) {
  leaves[[length(leaves) + 1]] <<- data.frame(case = case, path = path, class = class, diff = diff, stringsAsFactors = FALSE)
}
# a: dev-1.1's value, b: 1.0.0's. Outside the margin elements only
# identical() passes. Inside them a data frame or list is walked element by
# element; a numeric vector or matrix with identical() attributes and the
# same missing cells passes within the R3 class (the largest absolute
# difference recorded); anything else must be identical().
compare <- function(a, b, case, path, margin) {
  if (identical(a, b)) return(add_leaf(case, path, "identical", 0))
  if (!margin) return(add_leaf(case, path, "outside"))
  if (is.data.frame(a) && is.data.frame(b)) {
    if (!identical(attributes(a), attributes(b))) return(add_leaf(case, path, "outside"))
    for (nm in names(a)) compare(a[[nm]], b[[nm]], case, paste0(path, "$", nm), TRUE)
    return(invisible())
  }
  if (is.list(a) && is.list(b)) {
    if (!identical(attributes(a), attributes(b)) || length(a) != length(b)) return(add_leaf(case, path, "outside"))
    for (i in seq_along(a)) compare(a[[i]], b[[i]], case, paste0(path, "$", if (is.null(names(a))) i else names(a)[i]), TRUE)
    return(invisible())
  }
  if (is.double(a) && is.double(b) && identical(attributes(a), attributes(b)) && identical(is.na(a), is.na(b)) &&
      identical(is.nan(a), is.nan(b))) {
    k <- !is.na(a)
    ok <- all(a[k] == b[k] | (is.finite(a[k]) & is.finite(b[k]) & r3_ok(a[k], b[k])))
    d <- if (any(k & is.finite(a))) max(abs(a[k & is.finite(a)] - b[k & is.finite(a)])) else 0
    return(add_leaf(case, path, if (ok) "r3" else "outside", d))
  }
  add_leaf(case, path, "outside")
}
cases <- list()
aside <- list()
for (cs in grid) {
  a <- new[[cs$id]]
  b <- old[[cs$id]]
  status <- function(x) if (!is.null(x$.rejected)) paste("rejected", x$.rejected) else if (!is.null(x$.error)) paste("error:", x$.error) else "fit"
  cases[[length(cases) + 1]] <- data.frame(case = cs$id, analysis = cs$analysis, dev = status(a), release = status(b),
                                           stringsAsFactors = FALSE)
  # D-5 (1.4.0; IMPROVEMENTS_SPEC.md, Sections 3.5, row ii-1, and 10.2): the
  # fields 1.4.0 adds to a fit's value are set aside by name, only where
  # 1.0.0's value lacks them, after a check of their lengths: positions
  # (distinct integers, one per row of the final sample: the fit's n, or
  # Panel Regression's sample rows, whose n under first differences counts
  # pairs) and Panel Regression's fitted and residuals (one per position).
  # They add no leaf; a length that fails adds an "outside" leaf.
  if (is.null(a$.rejected) && is.null(a$.error) && is.null(b$.rejected) && is.null(b$.error)) {
    n_sample <- if (cs$analysis == "panelreg") a$panel$n_rows else a$fit$n
    n_pos <- length(a$positions)
    for (nm in intersect(c("positions", "fitted", "residuals"), setdiff(names(a), names(b)))) {
      len <- length(a[[nm]])
      expect <- if (nm == "positions") n_sample else n_pos
      ok <- len == expect && (nm != "positions" || (is.integer(a[[nm]]) && !anyDuplicated(a[[nm]])))
      aside[[length(aside) + 1]] <- data.frame(case = cs$id, field = nm, length = len, expected = expect, ok = ok,
                                               stringsAsFactors = FALSE)
      if (!ok) add_leaf(cs$id, paste("<set aside>", nm), "outside")
      a[[nm]] <- NULL
    }
  }
  if (!identical(names(a), names(b))) {
    add_leaf(cs$id, paste("<names>", paste(setdiff(union(names(a), names(b)), intersect(names(a), names(b))), collapse = " ")), "outside")
    next
  }
  for (nm in names(b)) compare(a[[nm]], b[[nm]], cs$id, nm, nm %in% margin_elems)
}
cases <- do.call(rbind, cases)
lv <- do.call(rbind, leaves)
lv$analysis <- cases$analysis[match(lv$case, cases$case)]
summ <- do.call(rbind, lapply(split(lv, lv$analysis), function(x) data.frame(
  analysis = x$analysis[1], cases = length(unique(x$case)), identical = sum(x$class == "identical"),
  r3 = sum(x$class == "r3"), outside = sum(x$class == "outside"),
  largest_r3_abs_diff = if (any(x$class == "r3")) max(x$diff[x$class == "r3"]) else NA_real_, stringsAsFactors = FALSE)))
wcsv <- function(x, f) {
  con <- file(file.path(dir, f), open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
wcsv(cases, "74c_cases.csv")
wcsv(lv, "74c_leaves.csv")
wcsv(summ, "74c_summary.csv")
aside <- if (length(aside)) do.call(rbind, aside) else
  data.frame(case = character(0), field = character(0), length = integer(0), expected = integer(0), ok = logical(0))
wcsv(aside, "74c_set_aside.csv")
cat("\ncases:", nrow(cases), "| fits in both:", sum(cases$dev == "fit" & cases$release == "fit"),
    "| rejected in both:", sum(startsWith(cases$dev, "rejected") & cases$dev == cases$release),
    "| status differs:", sum(cases$dev != cases$release), "\n")
cat("set aside (D-5):", nrow(aside), "fields in", length(unique(aside$case)), "cases (",
    paste(sprintf("%s %d", names(table(aside$field)), as.integer(table(aside$field))), collapse = ", "),
    ") | lengths as expected:", sum(aside$ok), "| not:", sum(!aside$ok), "\n")
print(summ, row.names = FALSE)
r3 <- lv[lv$class == "r3", ]
if (nrow(r3)) {
  cat("\nthe elements within the R3 class (path: cases, largest absolute difference):\n")
  pth <- sub("^([^$]*\\$?[^$]*).*$", "\\1", r3$path)
  agg <- do.call(rbind, lapply(split(r3, pth), function(x) data.frame(path = sub("^([^$]*\\$?[^$]*).*$", "\\1", x$path[1]),
                                                                      cases = length(unique(x$case)), largest = max(x$diff))))
  print(agg, row.names = FALSE)
}
bad <- lv[lv$class == "outside", ]
validation_lib_check("Script 74c")
cat(sprintf("\n%.1f s in all\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
if (nrow(bad) > 0 || any(cases$dev != cases$release)) {
  print(utils::head(bad, 40), row.names = FALSE)
  print(utils::head(cases[cases$dev != cases$release, ], 40), row.names = FALSE)
  cat("RESULT: DIFFERENCES OUTSIDE THEIR CLASS\n")
} else {
  cat("RESULT: every element identical(), the margins within the R3 class\n")
}
