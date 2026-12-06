# 74_capture_design.R
#
# Pipeline 74, first script: the capture of 1.0.0's design matrices
# (INTERACTIONS_SPEC.md, Section 10.1), for X3's invariance check. The code in
# R/ is not edited: the package is loaded with pkgload::load_all() and the
# functions that build or transform the design are wrapped with trace().
#
# Traced, each call's inputs kept at entry and its value at exit:
#   prep_design()            (R/ols_design.R) every analysis's design; ZIP and
#                            ZINB's inflation design is a second call
#   panelreg_demean()        the within transformation
#   panelreg_unit_means()    the between transformation and every unit mean
#   panelreg_re()            the quasi-demeaning: its value, plus Xs and ys
#                            read from its frame at exit
# Step tracers (trace(at = )), found by the text of the step they precede:
#   panelreg_fit()   panelreg_fd_diff        DX as built (R/panelreg_fit.R:271)
#                    panelreg_fd_design      Xf, DX with the time dummies (290)
#                    panelreg_mundlak_means  M, the Mundlak means (329-330)
#   countreg_zi_fit()  countreg_zi_inflation Z and its terms (R/countreg_zi.R)
#   ordreg_fit()       ordreg_vary_keys      vary_keys (R/ordreg_fit.R:149)
#
# A call's key is the SHA-256 of the list (function, inputs), serialized in
# version 2 so that identical() inputs give one key (hash_obj() below); its
# .rds holds list(fn, key, inputs, value, status, value_sha) and is written
# once, whatever the number of calls with that key. Every call also records
# its caller (the calling function and the R/ file defining it), its case and
# its source in manifest.csv, and the SHA-256 of its value, so that a key
# whose calls gave different values is found.
#
# Modes, set by the environment variable RM_CAPTURE_MODE. Every mode but
# merge appends its events to <RM_CAPTURE_STAGE>/events/<source>_<pid>.tsv
# as they happen, and its objects to <RM_CAPTURE_STAGE>/objects/:
#   tests    testthat::test_dir("tests/testthat", load_package = "none")
#            after load_all(), the case being "<test file> :: <test>"
#   script   sources the validation script RM_CAPTURE_SCRIPT, which loads the
#            package itself; the trace is set again from a
#            packageEvent("raidermetrics", "onLoad") hook at every load
#   uitest   sources uitest/expected.R, with its own arguments after --args
#   merge    checks the events and writes the capture to RM_CAPTURE_OUT:
#            one .rds per key, manifest.csv (key, caller, case, file, fn,
#            source, caller_file, calls) and SHA256SUMS; it stops if
#            RM_CAPTURE_OUT exists, since the capture is written once
#   hook     only the hooks: used by the R_PROFILE_USER profile of the
#            subprocesses the sources start (script 35's workers,
#            test-load-path.R's fresh session), which sources this file with
#            .x2c_mode set to "hook"
# The tests and script modes set R_PROFILE_USER to RM_CAPTURE_PROFILE for
# their subprocesses only. Every mode records, besides the calls: each
# namespace load the hook saw, each pkgload::load_all() call (traced), each
# profile run, and a check that every traced function is still traced at the
# end of each test file, each source and each process.
#
# Other variables: RM_CAPTURE_ROOT, the repository root (set from the working
# directory when absent, and inherited by the subprocesses); RM_CAPTURE_CASE,
# the current case (set by the modes, inherited by the subprocesses);
# RM_CAPTURE_OUT, the capture folder (merge); RM_CAPTURE_TEST_FILTER, a
# regular expression on the test files, for trials only.
#
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# RM_CAPTURE_STAGE, RM_CAPTURE_SOURCE, RM_CAPTURE_PROFILE and (for scripts)
# RAIDERMETRICS_REF_DIR set in the command that starts it, for example:
#   $env:RM_CAPTURE_MODE = 'script'; $env:RM_CAPTURE_SCRIPT = 'validation/04_coverage_mc.R'; ...
#   Start-Process "C:\Program Files\R\R-4.5.3\bin\x64\Rterm.exe" '--no-echo','--no-restore','--file=validation/74_capture_design.R' ...
# X2 ran it from a PowerShell driver in its work folder; X2's result in
# INTERACTIONS_SPEC.md, Section 10, gives the sources, the counts and the
# capture's hashes.
# Base R only (tools::sha256sum(bytes = ) needs R 4.5.0 or later), plus
# pkgload, and testthat in the tests mode.
#
# Note (2026-11-27, 1.3.0): a one-time capture check of 1.1.0 (X2 to X4), not
# rerun at gates (INTERACTIONS_SPEC.md, Section 9.6, "Why 74 and 74b are not
# rerun"). Phase Y3a moved the inflation design into countreg_zi_designs(),
# so countreg_zi_fit()'s step pattern was repointed from `notes <- prep$notes`
# to `notes <- dz$notes`, the statement after prep_z, Z and terms_z are set
# from that function's result (EXTENSIONS_SPEC.md, Sections 7.6 and 16.3).

local({
  mode <- if (exists(".x2c_mode", inherits = TRUE)) get(".x2c_mode", inherits = TRUE) else Sys.getenv("RM_CAPTURE_MODE")
  stopifnot(mode %in% c("tests", "script", "uitest", "merge", "hook"))
  root <- Sys.getenv("RM_CAPTURE_ROOT")
  if (!nzchar(root)) {
    root <- normalizePath(getwd(), winslash = "/")
    Sys.setenv(RM_CAPTURE_ROOT = root)
  }
  stage <- Sys.getenv("RM_CAPTURE_STAGE")
  if (!nzchar(stage)) stop("RM_CAPTURE_STAGE is not set")
  stage <- normalizePath(stage, winslash = "/", mustWork = FALSE)
  src <- Sys.getenv("RM_CAPTURE_SOURCE", "unnamed")

  traced_fns <- c("prep_design", "panelreg_demean", "panelreg_unit_means", "panelreg_re")
  step_fns <- list(
    panelreg_fit = c("nz <- if (ncol(DX) > 0)", "uf <- u[pair]", "cm <- collinear_columns(cbind(Xr, M)"),
    countreg_zi_fit = "notes <- dz$notes",
    ordreg_fit = "if (length(vary_keys) > 0)"
  )
  SENT <- new.env()  # returnValue()'s default: the call ended in an error

  # Serialization version 2 writes every vector expanded. Version 3 keeps
  # ALTREP vectors in their compact form, so two identical() objects, one
  # with deferred character names (as.character() of integers) and one with
  # the names expanded, would hash differently (seen in X2: panelreg_re()'s
  # ys from the Mundlak fit and from the Hausman refit)
  hash_obj <- function(x) unname(tools::sha256sum(bytes = serialize(x, NULL, version = 2)))
  clean <- function(s) gsub("[\t\r\n]+", " ", as.character(s))

  # ---- events ------------------------------------------------------------
  ev_cols <- c("event", "source", "case", "pid", "fn", "key", "value_sha", "status", "caller", "caller_file", "detail", "time")
  ev_file <- NULL
  ev <- function(event, fn = "", key = "", value_sha = "", status = "", caller = "", caller_file = "", detail = "") {
    if (is.null(ev_file)) {
      dir.create(file.path(stage, "events"), recursive = TRUE, showWarnings = FALSE)
      ev_file <<- file.path(stage, "events", paste0(gsub("[^A-Za-z0-9._-]", "_", src), "_", Sys.getpid(), ".tsv"))
      if (!file.exists(ev_file)) cat(paste(ev_cols, collapse = "\t"), "\n", file = ev_file, sep = "")
    }
    v <- clean(c(event, src, Sys.getenv("RM_CAPTURE_CASE"), Sys.getpid(), fn, key, value_sha, status, caller, caller_file,
                 detail, format(Sys.time(), "%Y-%m-%d %H:%M:%OS3")))
    cat(paste(v, collapse = "\t"), "\n", file = ev_file, append = TRUE, sep = "")
  }

  # The R/ file defining each top-level function, for the caller's file
  fn_files <- local({
    out <- character(0)
    for (f in list.files(file.path(root, "R"), pattern = "\\.R$", full.names = TRUE)) {
      ex <- tryCatch(parse(f, keep.source = FALSE), error = function(e) expression())
      for (e in ex) {
        if (is.call(e) && (identical(e[[1]], as.name("<-")) || identical(e[[1]], as.name("="))) && is.name(e[[2]]) &&
            is.call(e[[3]]) && identical(e[[3]][[1]], as.name("function"))) out[as.character(e[[2]])] <- basename(f)
      }
    }
    out
  })

  # The function that called the one whose frame is `frame`: the lowest
  # frame with that environment is the function's own (the tracer's eval()
  # frames above it share the environment)
  caller_of <- function(frame) {
    n <- sys.nframe()
    p <- NA_integer_
    for (i in seq_len(n)) if (identical(sys.frame(i), frame)) { p <- sys.parents()[i]; break }
    if (is.na(p)) return("<unknown>")
    if (p == 0) return("<top level>")
    f <- sys.call(p)[[1]]
    if (is.name(f)) as.character(f)
    else if (is.call(f) && as.character(f[[1]]) %in% c("::", ":::")) as.character(f[[3]])
    else paste(deparse(f, width.cutoff = 60L)[1], collapse = "")
  }
  file_of <- function(name) if (name %in% names(fn_files)) fn_files[[name]] else ""

  # ---- objects -----------------------------------------------------------
  save_object <- function(fn, inputs, value, status) {
    key <- hash_obj(list(fn, inputs))
    vsha <- if (status == "ok") hash_obj(value) else ""
    dir.create(file.path(stage, "objects"), recursive = TRUE, showWarnings = FALSE)
    path <- file.path(stage, "objects", paste0(key, ".rds"))
    if (!file.exists(path)) {
      tmp <- paste0(path, ".", Sys.getpid(), ".tmp")
      saveRDS(list(fn = fn, key = key, inputs = inputs, value = value, status = status, value_sha = vsha), tmp)
      if (!file.exists(path)) file.rename(tmp, path)
      if (file.exists(tmp)) unlink(tmp)
    }
    c(key = key, value_sha = vsha)
  }

  # ---- the tracers -------------------------------------------------------
  arg_names <- list()
  stacks <- new.env()
  enter <- function(fn, frame) {
    inputs <- mget(arg_names[[fn]], envir = frame)
    caller <- caller_of(frame)
    stacks[[fn]] <- c(list(list(inputs = inputs, caller = caller)), stacks[[fn]])
    ev("enter", fn, caller = caller, caller_file = file_of(caller))
  }
  leave <- function(fn, frame, rv) {
    top <- stacks[[fn]][[1]]
    stacks[[fn]] <- stacks[[fn]][-1]
    status <- if (identical(rv, SENT)) "error" else "ok"
    value <- if (status == "error") NULL else rv
    if (fn == "panelreg_re" && status == "ok") value <- list(value = rv, Xs = get("Xs", envir = frame), ys = get("ys", envir = frame))
    k <- save_object(fn, top$inputs, value, status)
    ev("exit", fn, k[["key"]], k[["value_sha"]], status, top$caller, file_of(top$caller))
  }
  step <- function(fn, frame) {
    has <- function(v) exists(v, envir = frame, inherits = FALSE)
    g <- function(...) mget(c(...), envir = frame)
    rec <- function(name, inputs, value) {
      k <- save_object(name, inputs, value, "ok")
      ev("step", name, k[["key"]], k[["value_sha"]], "ok", fn, file_of(fn))
    }
    if (fn == "panelreg_fit") {
      if (has("DX") && !has("nz")) rec("panelreg_fd_diff", g("Xc", "pair", "prev"), get("DX", envir = frame))
      else if (has("Xf") && !has("uf")) rec("panelreg_fd_design", g("DX", "TDf"), get("Xf", envir = frame))
      else if (has("M") && !has("cm")) rec("panelreg_mundlak_means", g("Xr", "tv_keys", "u", "Ti"), get("M", envir = frame))
      else ev("step_unmatched", fn)
    } else if (fn == "countreg_zi_fit") {
      pz <- get("prep_z", envir = frame)
      rec("countreg_zi_inflation", list(X = pz$X, terms = pz$terms), g("Z", "terms_z"))
    } else if (fn == "ordreg_fit") {
      rec("ordreg_vary_keys", g("id_keys", "terms", "vary"), get("vary_keys", envir = frame))
    }
  }

  # The path, in the body of f, of the one step whose deparsed text starts
  # with `pattern` (the indices trace(at = ) takes)
  find_steps <- function(expr, pattern, path = integer()) {
    out <- list()
    if (!is.call(expr)) return(out)
    brace <- identical(expr[[1]], as.name("{"))
    for (i in seq_along(expr)[-1]) {
      if (identical(expr[[i]], quote(expr = ))) next  # an empty argument, as in X[i, , drop = FALSE]
      e <- expr[[i]]
      if (brace && startsWith(deparse(e, width.cutoff = 500L)[1], pattern)) out[[length(out) + 1]] <- c(path, i)
      if (is.call(e)) out <- c(out, find_steps(e, pattern, c(path, i)))
    }
    out
  }

  is_traced <- function(f) methods::is(f, "functionWithTrace")
  install <- function(ns) {
    ok <- TRUE
    for (fn in traced_fns) {
      f <- get(fn, envir = ns)
      if (is_traced(f)) next
      arg_names[[fn]] <<- names(formals(f))
      suppressMessages(trace(fn, where = ns, print = FALSE,
                             tracer = as.call(list(enter, fn, quote(environment()))),
                             exit = as.call(list(leave, fn, quote(environment()), call("returnValue", SENT)))))
    }
    for (fn in names(step_fns)) {
      f <- get(fn, envir = ns)
      if (is_traced(f)) next
      paths <- lapply(step_fns[[fn]], function(p) {
        r <- find_steps(body(f), p)
        if (length(r) != 1) stop(sprintf("74_capture_design.R: %d steps of %s() start with '%s'", length(r), fn, p))
        r[[1]]
      })
      suppressMessages(trace(fn, where = ns, print = FALSE, at = paths,
                             tracer = as.call(list(step, fn, quote(environment())))))
    }
    for (fn in c(traced_fns, names(step_fns))) ok <- ok && is_traced(get(fn, envir = ns))
    ev("trace_set", status = if (ok) "ok" else "failed", detail = getNamespaceInfo(ns, "path"))
  }
  check_traces <- function(where) {
    if (!isNamespaceLoaded("raidermetrics")) return(ev("trace_check", status = "no_namespace", detail = where))
    ns <- asNamespace("raidermetrics")
    ok <- all(vapply(c(traced_fns, names(step_fns)), function(fn) is_traced(get(fn, envir = ns)), TRUE))
    if ("package:raidermetrics" %in% search()) {
      pe <- as.environment("package:raidermetrics")
      for (fn in c(traced_fns, names(step_fns))) if (exists(fn, envir = pe, inherits = FALSE)) ok <- ok && is_traced(get(fn, envir = pe))
    }
    ev("trace_check", status = if (ok) "ok" else "lost", detail = where)
  }
  count_load_all <- function() ev("load_all_call")
  trace_pkgload <- function() {
    if (!is_traced(get("load_all", envir = asNamespace("pkgload"))))
      suppressMessages(trace("load_all", where = asNamespace("pkgload"), print = FALSE, tracer = as.call(list(count_load_all))))
  }
  set_hooks <- function() {
    setHook(packageEvent("raidermetrics", "onLoad"), function(...) {
      ev("ns_load", detail = paste(unlist(list(...)), collapse = " "))
      install(asNamespace("raidermetrics"))
    })
    setHook(packageEvent("pkgload", "onLoad"), function(...) trace_pkgload())
    if (isNamespaceLoaded("pkgload")) trace_pkgload()
    if (isNamespaceLoaded("raidermetrics")) stop("74_capture_design.R: raidermetrics was loaded before the hook was set")
    reg.finalizer(keeper, function(e) check_traces("process_end"), onexit = TRUE)
  }
  keeper <- new.env()  # lives as long as the hooks, so its finalizer runs at the process's end
  children_use_profile <- function() {
    prof <- Sys.getenv("RM_CAPTURE_PROFILE")
    if (!nzchar(prof) || !file.exists(prof)) stop("RM_CAPTURE_PROFILE does not name the profile")
    Sys.setenv(R_PROFILE_USER = normalizePath(prof, winslash = "/"))
  }

  # ---- the modes ---------------------------------------------------------
  if (mode == "hook") {
    ev("profile", detail = paste(commandArgs(), collapse = " "))
    set_hooks()
  } else if (mode == "tests") {
    children_use_profile()
    Sys.setenv(RM_CAPTURE_CASE = "tests :: (load)")
    set_hooks()
    suppressMessages(pkgload::load_all(".", quiet = TRUE))
    cur <- ""
    CaseReporter <- R6::R6Class("CaseReporter", inherit = testthat::Reporter, public = list(
      start_file = function(filename) { cur <<- basename(filename); Sys.setenv(RM_CAPTURE_CASE = paste0(cur, " :: (file)")) },
      start_test = function(context, test) Sys.setenv(RM_CAPTURE_CASE = paste0(cur, " :: ", test)),
      end_test = function(context, test) Sys.setenv(RM_CAPTURE_CASE = paste0(cur, " :: (file)")),
      end_file = function() check_traces(paste("after", cur))
    ))
    started <- Sys.time()
    filter <- Sys.getenv("RM_CAPTURE_TEST_FILTER")  # for trials only: a regular expression on the test files
    res <- testthat::test_dir("tests/testthat", load_package = "none", stop_on_failure = FALSE,
                              filter = if (nzchar(filter)) filter else NULL,
                              reporter = testthat::MultiReporter$new(list(testthat::SummaryReporter$new(), CaseReporter$new())))
    r <- as.data.frame(res)
    Sys.setenv(RM_CAPTURE_CASE = "tests :: (end)")
    check_traces("end of the tests")
    counts <- data.frame(tests = nrow(r), expectations = sum(r$nb), failed = sum(r$failed), errors = sum(r$error),
                         skipped = sum(r$skipped), warnings = sum(r$warning),
                         minutes = round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1))
    utils::write.csv(counts, file.path(stage, "tests_results.csv"), row.names = FALSE)
    utils::write.csv(r[r$failed > 0 | r$error | r$skipped | r$warning > 0, c("file", "test", "nb", "failed", "skipped", "error", "warning")],
                     file.path(stage, "tests_not_passed.csv"), row.names = FALSE)
    cat("tests", counts$tests, "expectations", counts$expectations, "failed", counts$failed, "errors", counts$errors,
        "skipped", counts$skipped, "warnings", counts$warnings, "\n")
  } else if (mode == "script") {
    script <- Sys.getenv("RM_CAPTURE_SCRIPT")
    if (!file.exists(script)) stop("RM_CAPTURE_SCRIPT does not name a script")
    children_use_profile()
    Sys.setenv(RM_CAPTURE_CASE = basename(script))
    set_hooks()
    started <- Sys.time()
    status <- tryCatch({ source(script, local = globalenv(), echo = FALSE); "ok" },
                       error = function(e) paste("error:", conditionMessage(e)))
    ev("source_end", status = status, detail = sprintf("%.1f s", as.numeric(difftime(Sys.time(), started, units = "secs"))))
    check_traces(paste("end of", basename(script)))
    cat("74_capture_design.R:", basename(script), status, "\n")
  } else if (mode == "uitest") {
    a <- commandArgs(trailingOnly = TRUE)
    Sys.setenv(RM_CAPTURE_CASE = paste(basename(a[-1]), collapse = " "))
    set_hooks()
    status <- tryCatch({ source("uitest/expected.R", local = globalenv(), echo = FALSE); "ok" },
                       error = function(e) paste("error:", conditionMessage(e)))
    ev("source_end", status = status)
    check_traces("end of expected.R")
    cat("74_capture_design.R: expected.R", status, "\n")
  } else if (mode == "merge") {
    out <- Sys.getenv("RM_CAPTURE_OUT")
    if (!nzchar(out)) stop("RM_CAPTURE_OUT is not set")
    if (file.exists(out)) stop("74_capture_design.R: ", out, " exists; the capture is written once and never regenerated")
    files <- list.files(file.path(stage, "events"), pattern = "\\.tsv$", full.names = TRUE)
    e <- do.call(rbind, lapply(files, function(f) utils::read.delim(f, quote = "", colClasses = "character", na.strings = character(0))))
    calls <- e[e$event %in% c("exit", "step"), ]
    # Checks: every entry has its exit, in each process and function; every
    # key's calls gave one value; every key has its object; every trace
    # check held; no step went unmatched
    en <- table(paste(e$pid[e$event == "enter"], e$fn[e$event == "enter"]))
    ex <- table(paste(e$pid[e$event == "exit"], e$fn[e$event == "exit"]))
    pairs <- union(names(en), names(ex))
    unbalanced <- pairs[as.integer(en[pairs]) %in% NA | as.integer(ex[pairs]) %in% NA | as.integer(en[pairs]) != as.integer(ex[pairs])]
    vals <- tapply(calls$value_sha, calls$key, function(v) length(unique(v)))
    objs <- sub("\\.rds$", "", list.files(file.path(stage, "objects"), pattern = "\\.rds$"))
    # Every namespace load the hook saw set every trace, in every process
    loads <- table(e$pid[e$event == "ns_load"])
    sets <- table(e$pid[e$event == "trace_set" & e$status == "ok"])
    lost_loads <- names(loads)[as.integer(loads) != as.integer(sets[names(loads)]) | is.na(sets[names(loads)])]
    problems <- c(
      if (length(unbalanced)) paste("entries without exits:", paste(unbalanced, collapse = "; ")),
      if (any(vals > 1)) paste("keys with more than one value:", paste(names(vals)[vals > 1], collapse = " ")),
      if (length(setdiff(unique(calls$key), objs))) paste("keys without an object:", length(setdiff(unique(calls$key), objs))),
      if (length(setdiff(objs, unique(calls$key)))) paste("objects without a call:", length(setdiff(objs, unique(calls$key)))),
      if (any(e$event == "trace_check" & !(e$status %in% c("ok", "no_namespace")))) "a trace check failed",
      if (any(e$event == "trace_set" & e$status != "ok")) "a trace could not be set",
      if (any(e$event == "step_unmatched")) "a step tracer matched no step",
      if (length(lost_loads)) paste("namespace loads without their traces, processes", paste(lost_loads, collapse = " "))
    )
    if (length(problems)) stop("74_capture_design.R: ", paste(problems, collapse = " | "))
    m <- stats::aggregate(list(calls = rep(1L, nrow(calls))),
                          calls[c("key", "caller", "case", "fn", "source", "caller_file")], length)
    m$file <- paste0(m$key, ".rds")
    m <- m[order(m$source, m$case, m$fn, m$key), c("key", "caller", "case", "file", "fn", "source", "caller_file", "calls")]
    dir.create(out, recursive = TRUE)
    stopifnot(all(file.copy(file.path(stage, "objects", unique(m$file)), out, copy.date = TRUE)))
    con <- file(file.path(out, "manifest.csv"), open = "wb")
    utils::write.csv(m, con, row.names = FALSE)
    close(con)
    listed <- sort(c(unique(m$file), "manifest.csv"))
    sums <- tools::sha256sum(file.path(out, listed))
    writeBin(charToRaw(paste0(paste0(unname(sums), "  ", listed, "\n"), collapse = "")), file.path(out, "SHA256SUMS"))
    # The counts per source, for the report (outside the capture folder)
    cnt <- function(ev_name, by = c("source", "fn")) {
      d <- e[e$event == ev_name, by, drop = FALSE]
      if (!nrow(d)) return(NULL)
      a <- stats::aggregate(list(n = rep(1L, nrow(d))), d, length)
      a$event <- ev_name
      a
    }
    counts <- do.call(rbind, lapply(c("enter", "exit", "step"), cnt))
    procs <- do.call(rbind, lapply(c("profile", "ns_load", "load_all_call", "trace_set", "trace_check", "source_end"), function(x) cnt(x, c("source", "status"))))
    utils::write.csv(counts, file.path(stage, "merge_counts.csv"), row.names = FALSE)
    utils::write.csv(procs, file.path(stage, "merge_processes.csv"), row.names = FALSE)
    cat("74_capture_design.R: merged", nrow(e), "events from", length(files), "processes;", nrow(calls), "calls,",
        length(unique(m$key)), "keys,", nrow(m), "manifest rows; written to", out, "\n")
  }
})
