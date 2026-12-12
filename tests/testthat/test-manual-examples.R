# test-manual-examples.R
#
# Every worked example of the user manual (MANUAL_SPEC.md, Section 5, item 3)
# also runs in the test suite, so a change that breaks an example fails the
# suite, not only the book's render. The calls are written once, in
# manual/examples/*.R, which the chapters source; this file sources the same
# files:
#
# 1. Each analysis call. The example functions call rm_example(analysis,
#    data, ...); here rm_example() records the call instead, and each
#    example function runs on the bundled data set its chapter gives it (the
#    map below; an example function missing from the map fails the test).
#    For each call, the module's own tables come from the exported analysis
#    function (raidermetrics::ols() and the others, as rm_example() runs
#    it), and the code the book prints is the call as syntax mode writes it,
#    from the same options (asSource(), as rm_example() makes it).
# 2. That code runs through the syntax round trip's helpers
#    (helper-syntax-roundtrip.R): a new library holding only raidermetrics,
#    jmvcore, R6 and their dependencies (syntax_lib_build()), and one
#    Rscript --vanilla process on that library only, with each data set read
#    from a CSV file (every number written with 17 significant digits, so
#    read.csv() gives it back exactly) and its factors set as the chapter's
#    data has them. Every table must equal the module's own
#    (syntax_table_diff(), within 1e-12 relative), with the same tables.
# 3. The other code the chapters print and run: Chapter 22's CSV example
#    (csv_code, from validation/data/sim_binary.csv) and the estimator call
#    (fit_code), Chapter 20's saved values (saving_code), and Chapter 15's
#    log of x1, which stops (terms_log_message()): each runs in the same
#    fresh session and must give what it gives here (the tables, the
#    estimator's positions and fitted values, the message).
# Not run here, since they call no raidermetrics function: Chapter 23's
# formula recipes (formula.R) and Chapter 22's factor_code and formula_code.
#
# Never skipped (standing rule 5): a missing manual/ folder, an example
# function without a data map, or a library that cannot be built fails.

manual_examples_env <- function(root) {
  env <- new.env(parent = globalenv())
  env$calls <- list()
  env$rm_repo <- root
  env$rm_example <- function(analysis, data, ...) {
    opts <- list(...)
    env$calls[[length(env$calls) + 1]] <- list(analysis = analysis, data = data, opts = opts)
    list(results = NULL, source = NULL, options = opts)
  }
  files <- sort(list.files(file.path(root, "manual", "examples"), pattern = "\\.R$", full.names = TRUE))
  for (f in files) sys.source(f, envir = env)
  env$files <- basename(files)
  env
}

# Each example function, with the data sets its chapter passes it
manual_examples_map <- function(bundled) list(
  example_ols = list(bundled("sim_ols")),
  example_binreg = list(bundled("sim_binary")),
  example_ordreg = list(bundled("sim_ordinal")),
  example_mnreg = list(bundled("sim_multinomial")),
  example_fracreg = list(bundled("sim_fractional")),
  example_poissonreg = list(bundled("sim_count")),
  example_nbreg = list(bundled("sim_count")),
  example_tobitreg = list(bundled("sim_tobit")),
  example_truncatedreg = list(bundled("sim_truncated")),
  example_intreg = list(bundled("sim_tobit")),
  example_panelreg = list(bundled("sim_panel"), bundled("sim_panel_unbal")),
  example_terms = list(bundled("sim_ols")),
  example_margins = list(bundled("sim_binary")),
  example_se = list(bundled("sim_ols"), bundled("sim_binary")),
  example_diag = list(bundled("sim_ols"), bundled("sim_binary")),
  example_plots = list(bundled("sim_binary")),
  example_plotted = list(bundled("sim_binary")),
  example_saving = list(bundled("sim_ols"))
)

# A data frame as a CSV file whose numbers read.csv() gives back exactly,
# with what the user's session needs to rebuild the columns' types
manual_examples_csv <- function(d, file) {
  out <- d
  for (v in names(out)) if (is.double(out[[v]])) out[[v]] <- ifelse(is.na(out[[v]]), NA, sprintf("%.17g", out[[v]]))
  for (v in names(out)) if (is.factor(out[[v]])) out[[v]] <- as.character(out[[v]])
  utils::write.csv(out, file, row.names = FALSE, fileEncoding = "UTF-8")
  list(csv = file,
       class = vapply(d, function(x) if (is.ordered(x)) "ordered" else if (is.factor(x)) "factor" else typeof(x), ""),
       levels = lapply(d, function(x) if (is.factor(x)) levels(x) else NULL))
}

test_that("every worked example of the manual runs in a fresh library and gives the module's own tables", {
  root <- syntax_root()
  expect_true(dir.exists(file.path(root, "manual", "examples")))
  source(file.path(root, "uitest", "read_omv.R"), local = TRUE)
  bundled <- function(name) read_omv(file.path(root, "data", paste0(name, ".omv")))
  env <- manual_examples_env(root)

  # Every example function is in the map, and runs
  defined <- grep("^example_", ls(env), value = TRUE)
  map <- manual_examples_map(bundled)
  expect_setequal(defined, names(map))
  for (fn in names(map)) do.call(get(fn, envir = env), map[[fn]])
  calls <- env$calls
  expect_gt(length(calls), 40)
  expect_setequal(unique(vapply(calls, function(cl) cl$analysis, "")),
                  c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg", "panelreg"))

  # The module's own tables and the code the book prints, as rm_example() makes them
  ns <- asNamespace("raidermetrics")
  ref <- lapply(calls, function(cl) {
    res <- do.call(getExportedValue("raidermetrics", cl$analysis), c(list(data = cl$data), cl$opts))
    options <- do.call(get(paste0(cl$analysis, "Options"), envir = ns)$new, cl$opts)
    source <- get(paste0(cl$analysis, "Class"), envir = ns)$new(options = options, data = cl$data)$asSource()
    list(tables = syntax_tables(res), source = source)
  })
  for (r in ref) expect_match(r$source, "^raidermetrics::[a-z]+\\(")

  # The data sets, one CSV file each
  work <- tempfile("manualex-")
  dir.create(work)
  on.exit(unlink(work, recursive = TRUE), add = TRUE)
  sets <- list(); which_set <- integer(length(calls))
  for (i in seq_along(calls)) {
    k <- Position(function(s) identical(s, calls[[i]]$data), sets)
    if (is.na(k)) { sets[[length(sets) + 1]] <- calls[[i]]$data; k <- length(sets) }
    which_set[i] <- k
  }
  csvs <- lapply(seq_along(sets), function(k) manual_examples_csv(sets[[k]], file.path(work, sprintf("set%02d.csv", k))))

  # The other code the chapters print: Chapter 22's CSV example and
  # estimator call, Chapter 20's saved values, Chapter 15's log of x1
  csv_dir <- file.path(root, "validation", "data")
  last_value <- function(code, env) { ex <- parse(text = code); for (e in ex) out <- eval(e, envir = env); out }
  here_csv <- local({ e <- new.env(); old <- setwd(csv_dir); on.exit(setwd(old)); last_value(env$csv_code, e); e })
  here_fit <- local({ e <- new.env(); e$data <- bundled("sim_binary"); last_value(env$fit_code, e); e$fit })
  here_save <- env$example_saving(bundled("sim_ols"))
  here_log <- env$terms_log_message(bundled("sim_ols"))
  expect_type(here_log, "character")

  # The fresh library and the user's session
  lib <- file.path(work, "lib")
  b <- syntax_lib_build(lib, root)
  expect_true(isTRUE(b$ok), info = b$why)
  if (!isTRUE(b$ok)) return(invisible())
  expect_setequal(b$contents, c(b$copied, "raidermetrics"))
  jobs <- lapply(seq_along(calls), function(i) c(list(source = ref[[i]]$source), csvs[[which_set[i]]]))
  extra <- list(csv_code = env$csv_code, csv_dir = csv_dir, fit_code = env$fit_code, saving_code = env$saving_code,
                log_fun = paste(deparse(env$terms_log_message), collapse = "\n"),
                binary = csvs[[which_set[Position(function(cl) identical(cl$data, bundled("sim_binary")), calls)]]],
                ols = csvs[[which_set[Position(function(cl) identical(cl$data, bundled("sim_ols")), calls)]]])
  saveRDS(list(jobs = jobs, extra = extra), file.path(work, "jobs.rds"))
  script <- c(
    sprintf(".libPaths(%s)", deparse(lib)),
    sprintf("x <- readRDS(%s)", deparse(file.path(work, "jobs.rds"))),
    "tables_of <- function(el, path = '') {",
    "  out <- list()",
    "  if (inherits(el, 'Table')) out[[path]] <- el$asDF",
    "  else if (inherits(el, 'Group') || inherits(el, 'Array')) for (it in el$items) out <- c(out, tables_of(it, paste0(path, '/', it$name)))",
    "  out",
    "}",
    "read_set <- function(j) {",
    "  d <- utils::read.csv(j$csv, stringsAsFactors = FALSE, fileEncoding = 'UTF-8')",
    "  for (v in names(d)) d[[v]] <- switch(j$class[[v]], double = as.double(d[[v]]), integer = as.integer(d[[v]]),",
    "    logical = as.logical(d[[v]]), character = as.character(d[[v]]),",
    "    factor = factor(d[[v]], levels = j$levels[[v]]), ordered = factor(d[[v]], levels = j$levels[[v]], ordered = TRUE))",
    "  d",
    "}",
    "last_value <- function(code, env) { ex <- parse(text = code); for (e in ex) out <- eval(e, envir = env); out }",
    "res <- lapply(x$jobs, function(j) {",
    "  data <- read_set(j)",
    "  r <- tryCatch(eval(parse(text = j$source)), error = function(e) e)",
    "  if (inherits(r, 'error')) list(error = conditionMessage(r)) else list(tables = tables_of(r))",
    "})",
    "e1 <- new.env(); old <- setwd(x$extra$csv_dir); last_value(x$extra$csv_code, e1); setwd(old)",
    "e2 <- new.env(); e2$data <- read_set(x$extra$binary); last_value(x$extra$fit_code, e2)",
    "e3 <- new.env(); e3$d <- read_set(x$extra$ols); eval(parse(text = x$extra$saving_code), envir = e3)",
    "log_fun <- eval(parse(text = x$extra$log_fun))",
    "other <- list(csv = tables_of(e1$res), fit = list(positions = e2$fit$positions, fitted = e2$fit$fitted, names = names(e2$fit)),",
    "  save = list(pred = e3$d$pred, resid = e3$d$resid), log = log_fun(read_set(x$extra$ols)))",
    "ns <- loadedNamespaces()",
    "saveRDS(list(res = res, other = other, libPaths = .libPaths(),",
    "  namespaces = setNames(vapply(ns, function(n) dirname(find.package(n)), ''), ns)),",
    sprintf("  %s)", deparse(file.path(work, "out.rds"))))
  writeLines(script, file.path(work, "user.R"))
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  log <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(work, "user.R"))), stdout = TRUE, stderr = TRUE))
  out_file <- file.path(work, "out.rds")
  expect_true(file.exists(out_file), info = paste(log, collapse = "\n"))
  if (!file.exists(out_file)) return(invisible())
  u <- readRDS(out_file)

  # The user's session saw only the new library and R's own library
  np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  expect_identical(np(u$libPaths), np(c(lib, .Library)))
  expect_true(all(np(u$namespaces) %in% np(c(lib, .Library))))
  expect_identical(np(u$namespaces[["raidermetrics"]]), np(lib))

  # Every call: the same tables, each equal to the module's own
  for (i in seq_along(calls)) {
    info <- paste(calls[[i]]$analysis, ref[[i]]$source)
    got <- u$res[[i]]
    expect_null(got$error, info = info)
    if (!is.null(got$error)) next
    expect_identical(sort(names(got$tables)), sort(names(ref[[i]]$tables)), info = info)
    nm <- intersect(names(ref[[i]]$tables), names(got$tables))
    expect_gt(sum(vapply(nm, function(n) nrow(ref[[i]]$tables[[n]]) > 0, TRUE)), 0)
    d <- vapply(nm, function(n) syntax_table_diff(got$tables[[n]], ref[[i]]$tables[[n]]), 0)
    expect_lte(max(d), 1e-12, label = info)
  }

  # The other code: the same tables, values and message as here
  here_csv_tables <- syntax_tables(here_csv$res)
  expect_identical(sort(names(u$other$csv)), sort(names(here_csv_tables)))
  expect_lte(max(vapply(names(here_csv_tables), function(n) syntax_table_diff(u$other$csv[[n]], here_csv_tables[[n]]), 0)), 1e-12)
  expect_identical(u$other$fit$positions, here_fit$positions)
  expect_lte(max(abs(u$other$fit$fitted - here_fit$fitted) / pmax(abs(here_fit$fitted), 1e-300)), 1e-12)
  expect_identical(u$other$fit$names, names(here_fit))
  expect_identical(is.na(u$other$save$pred), is.na(here_save$d$pred))
  expect_lte(max(abs(u$other$save$pred - here_save$d$pred), na.rm = TRUE), 1e-12 * max(abs(here_save$d$pred), na.rm = TRUE))
  expect_lte(max(abs(u$other$save$resid - here_save$d$resid), na.rm = TRUE), 1e-12 * max(abs(here_save$d$resid), na.rm = TRUE))
  expect_identical(u$other$log, here_log)

  # The comparison detects a difference
  t1 <- ref[[1]]$tables[[which(vapply(ref[[1]]$tables, nrow, 0L) > 0)[1]]]
  num <- names(t1)[vapply(t1, is.numeric, TRUE)][1]
  t2 <- t1
  t2[[num]][1] <- t2[[num]][1] * (1 + 1e-9)
  expect_gt(syntax_table_diff(t2, t1), 1e-12)
})
