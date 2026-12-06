# 74b_compare_design.R
#
# Pipeline 74, second script: the first invariance layer of 1.1.0's phase X3
# (INTERACTIONS_SPEC.md, Section 10.2, item 1). With the term engine wired
# into every analysis (R/terms_engine.R, terms_design() in place of
# prep_design()), it captures the design matrices again from the same sources
# as X2's capture (validation/74_capture_design.R), with the same traces, into
# a second capture, and compares the two key by key. X4 reran it on a third
# capture (INTERACTIONS_SPEC.md, Section 10.3; Section 10.6), the second
# invariance layer's first check: X4 must not have changed a design.
#
# The second capture uses 74's machinery unchanged, except:
#   terms_design()  traced in place of prep_design(), and recorded under the
#                   name "prep_design" with the inputs (s, data, perfect) and
#                   its value without `record`, so that a call with 1.0.0's
#                   inputs has 1.0.0's key. A call with declared terms or
#                   transformations records the event "declared_terms", which
#                   fails the comparison: X3 passes none.
#   prep_design()   still traced, under the name "prep_design_1_0_0": no
#                   analysis calls it after X3. Four limreg test files call it
#                   directly (18 calls); the comparison rehashes each such call
#                   under the name "prep_design" (below).
#   the tests       the 76 test files of X2's capture: the files of 1.1.0's
#                   terms are left out (an inverted filter on their names,
#                   test-terms-*.R and test-*-terms.R): test-terms-engine.R,
#                   added at X2 after the capture, calls the engine with
#                   declared terms and prep_design() itself; X3's
#                   test-terms-invariance.R and X4's test-terms-effects.R,
#                   test-terms-guards.R and the ten test-<analysis>-terms.R
#                   files were not in X2's capture (X4 widened the filter).
#
# The comparison (mode compare) requires, against the X2 capture
# (RM_CAPTURE_REF, read only; never written):
#   74's own checks on the second capture: every entry has its exit, one value
#   per key, an object per key, every trace set and still in place, no step
#   unmatched, no declared terms;
#   every key of either capture matched to one of the other, overall and for
#   each source: the same key; or, by the owner's decision on the X3 stop
#   (2026-11-16; INTERACTIONS_SPEC.md, Section 10.5), a direct prep_design()
#   call rehashed under the name "prep_design", or a one-to-one pair with
#   identical() inputs whose serialized inputs differ only in R's GROWABLE
#   flag (1.0.0's ols_terms() builds its rows with rbind(), which leaves the
#   flag on the columns of a table of 20 rows or more; the engine builds them
#   with one data.frame() call, and ordreg_vary_keys's key hashes that table);
#   or, by the owner's decision on the X4 stop (2026-11-17; Section 10.6), a
#   key only in the later capture whose every call was made in one of the six
#   existing test cases X4 changed under Section 5.1 (an infinite value now
#   treated as missing, where 1.0.0 rejected it before the design step), and
#   whose captured value is identical() to that of 1.0.0's own function
#   (the release-1.0.0 tree exported with git archive, RM_CAPTURE_RELEASE)
#   called on its captured inputs;
#   the same number of calls for each source and function, the calls of those
#   six test cases apart: there, none of the X2 capture's calls missing (per
#   case and key);
#   for every matched key, the same status and identical() values and inputs
#   (prep_design's value from the engine with `record` set aside, as
#   captured).
# It writes compare_keys.csv (one row per key, with how it was matched),
# compare_counts.csv (calls per source and function, in each capture),
# compare_growable_pairs.csv, compare_s51_cases.csv (the six test cases'
# calls per key, in each capture) and compare_summary.txt to the second
# capture's folder, and stops with an error on any difference.
#
# Modes (RM_CAPTURE_MODE): tests, script, uitest and hook as in 74, writing
# to RM_CAPTURE_STAGE; compare, reading RM_CAPTURE_STAGE and RM_CAPTURE_REF,
# and RM_CAPTURE_RELEASE when a key is left only in the later capture.
# The subprocesses' profile (RM_CAPTURE_PROFILE) sources this file with
# .x3c_mode set to "hook". Run from the repository root, pinned, as 74 is
# (CLAUDE.md, "Common commands"); X3 ran it from a PowerShell driver in its
# work folder. Base R only, plus pkgload, and testthat in the tests mode.
#
# Note (2026-11-27, 1.3.0): a one-time capture check of 1.1.0 (X2 to X4), not
# rerun at gates (INTERACTIONS_SPEC.md, Section 9.6, "Why 74 and 74b are not
# rerun"). Phase Y3a moved the inflation design into countreg_zi_designs(),
# so countreg_zi_fit()'s step pattern was repointed from `notes <- prep$notes`
# to `notes <- dz$notes`, the statement after prep_z, Z and terms_z are set
# from that function's result (EXTENSIONS_SPEC.md, Sections 7.6 and 16.3).

local({
  mode <- if (exists(".x3c_mode", inherits = TRUE)) get(".x3c_mode", inherits = TRUE) else Sys.getenv("RM_CAPTURE_MODE")
  stopifnot(mode %in% c("tests", "script", "uitest", "compare", "hook"))
  root <- Sys.getenv("RM_CAPTURE_ROOT")
  if (!nzchar(root)) {
    root <- normalizePath(getwd(), winslash = "/")
    Sys.setenv(RM_CAPTURE_ROOT = root)
  }
  stage <- Sys.getenv("RM_CAPTURE_STAGE")
  if (!nzchar(stage)) stop("RM_CAPTURE_STAGE is not set")
  stage <- normalizePath(stage, winslash = "/", mustWork = FALSE)
  src <- Sys.getenv("RM_CAPTURE_SOURCE", "unnamed")

  traced_fns <- c("terms_design", "prep_design", "panelreg_demean", "panelreg_unit_means", "panelreg_re")
  # The name each traced function is recorded under, and the arguments its key uses
  record_as <- c(terms_design = "prep_design", prep_design = "prep_design_1_0_0")
  key_args <- list(terms_design = c("s", "data", "perfect"))
  step_fns <- list(
    panelreg_fit = c("nz <- if (ncol(DX) > 0)", "uf <- u[pair]", "cm <- collinear_columns(cbind(Xr, M)"),
    countreg_zi_fit = "notes <- dz$notes",
    ordreg_fit = "if (length(vary_keys) > 0)"
  )
  SENT <- new.env()  # returnValue()'s default: the call ended in an error

  # As in 74: serialization version 2, so identical() inputs give one key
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
  name_of <- function(fn) if (fn %in% names(record_as)) record_as[[fn]] else fn
  enter <- function(fn, frame) {
    inputs <- mget(arg_names[[fn]], envir = frame)
    caller <- caller_of(frame)
    if (fn == "terms_design" && !(is.null(get("model_terms", envir = frame)) && is.null(get("transforms", envir = frame)))) {
      ev("declared_terms", name_of(fn), caller = caller, caller_file = file_of(caller))
    }
    stacks[[fn]] <- c(list(list(inputs = inputs, caller = caller)), stacks[[fn]])
    ev("enter", name_of(fn), caller = caller, caller_file = file_of(caller))
  }
  leave <- function(fn, frame, rv) {
    top <- stacks[[fn]][[1]]
    stacks[[fn]] <- stacks[[fn]][-1]
    status <- if (identical(rv, SENT)) "error" else "ok"
    value <- if (status == "error") NULL else rv
    if (fn == "terms_design" && status == "ok") value$record <- NULL
    if (fn == "panelreg_re" && status == "ok") value <- list(value = rv, Xs = get("Xs", envir = frame), ys = get("ys", envir = frame))
    k <- save_object(name_of(fn), top$inputs, value, status)
    ev("exit", name_of(fn), k[["key"]], k[["value_sha"]], status, top$caller, file_of(top$caller))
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
  find_steps <- function(expr, pattern, path = integer()) {
    out <- list()
    if (!is.call(expr)) return(out)
    brace <- identical(expr[[1]], as.name("{"))
    for (i in seq_along(expr)[-1]) {
      if (identical(expr[[i]], quote(expr = ))) next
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
      arg_names[[fn]] <<- if (fn %in% names(key_args)) key_args[[fn]] else names(formals(f))
      suppressMessages(trace(fn, where = ns, print = FALSE,
                             tracer = as.call(list(enter, fn, quote(environment()))),
                             exit = as.call(list(leave, fn, quote(environment()), call("returnValue", SENT)))))
    }
    for (fn in names(step_fns)) {
      f <- get(fn, envir = ns)
      if (is_traced(f)) next
      paths <- lapply(step_fns[[fn]], function(p) {
        r <- find_steps(body(f), p)
        if (length(r) != 1) stop(sprintf("74b_compare_design.R: %d steps of %s() start with '%s'", length(r), fn, p))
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
    if (isNamespaceLoaded("raidermetrics")) stop("74b_compare_design.R: raidermetrics was loaded before the hook was set")
    reg.finalizer(keeper, function(e) check_traces("process_end"), onexit = TRUE)
  }
  keeper <- new.env()
  children_use_profile <- function() {
    prof <- Sys.getenv("RM_CAPTURE_PROFILE")
    if (!nzchar(prof) || !file.exists(prof)) stop("RM_CAPTURE_PROFILE does not name the profile")
    Sys.setenv(R_PROFILE_USER = normalizePath(prof, winslash = "/"))
  }
  read_events <- function(dir) {
    files <- list.files(file.path(dir, "events"), pattern = "\\.tsv$", full.names = TRUE)
    list(files = files,
         e = do.call(rbind, lapply(files, function(f) utils::read.delim(f, quote = "", colClasses = "character", na.strings = character(0)))))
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
    trial <- Sys.getenv("RM_CAPTURE_TEST_FILTER")  # for trials only: a regular expression on the test files
    res <- if (nzchar(trial)) {
      testthat::test_dir("tests/testthat", load_package = "none", stop_on_failure = FALSE, filter = trial,
                         reporter = testthat::MultiReporter$new(list(testthat::SummaryReporter$new(), CaseReporter$new())))
    } else {
      # X2's 76 files: the files of 1.1.0's terms (test-terms-*.R and
      # test-*-terms.R, all added after X2's capture) left out
      testthat::test_dir("tests/testthat", load_package = "none", stop_on_failure = FALSE,
                         filter = "(^|[/])(test-)?terms-|-terms$", invert = TRUE,
                         reporter = testthat::MultiReporter$new(list(testthat::SummaryReporter$new(), CaseReporter$new())))
    }
    r <- as.data.frame(res)
    Sys.setenv(RM_CAPTURE_CASE = "tests :: (end)")
    check_traces("end of the tests")
    counts <- data.frame(files = length(unique(r$file)), tests = nrow(r), expectations = sum(r$nb), failed = sum(r$failed),
                         errors = sum(r$error), skipped = sum(r$skipped), warnings = sum(r$warning),
                         minutes = round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1))
    utils::write.csv(counts, file.path(stage, "tests_results.csv"), row.names = FALSE)
    utils::write.csv(r[r$failed > 0 | r$error | r$skipped | r$warning > 0, c("file", "test", "nb", "failed", "skipped", "error", "warning")],
                     file.path(stage, "tests_not_passed.csv"), row.names = FALSE)
    cat("files", counts$files, "tests", counts$tests, "expectations", counts$expectations, "failed", counts$failed,
        "errors", counts$errors, "skipped", counts$skipped, "warnings", counts$warnings, "\n")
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
    cat("74b_compare_design.R:", basename(script), status, "\n")
  } else if (mode == "uitest") {
    a <- commandArgs(trailingOnly = TRUE)
    Sys.setenv(RM_CAPTURE_CASE = paste(basename(a[-1]), collapse = " "))
    set_hooks()
    status <- tryCatch({ source("uitest/expected.R", local = globalenv(), echo = FALSE); "ok" },
                       error = function(e) paste("error:", conditionMessage(e)))
    ev("source_end", status = status)
    check_traces("end of expected.R")
    cat("74b_compare_design.R: expected.R", status, "\n")
  } else if (mode == "compare") {
    ref <- Sys.getenv("RM_CAPTURE_REF")
    if (!nzchar(ref) || !file.exists(file.path(ref, "manifest.csv"))) stop("RM_CAPTURE_REF does not name the X2 capture")
    re <- read_events(stage)
    e <- re$e
    calls <- e[e$event %in% c("exit", "step"), ]
    # 74's checks on the second capture
    en <- table(paste(e$pid[e$event == "enter"], e$fn[e$event == "enter"]))
    ex <- table(paste(e$pid[e$event == "exit"], e$fn[e$event == "exit"]))
    pairs <- union(names(en), names(ex))
    unbalanced <- pairs[as.integer(en[pairs]) %in% NA | as.integer(ex[pairs]) %in% NA | as.integer(en[pairs]) != as.integer(ex[pairs])]
    vals <- tapply(calls$value_sha, calls$key, function(v) length(unique(v)))
    objs <- sub("\\.rds$", "", list.files(file.path(stage, "objects"), pattern = "\\.rds$"))
    loads <- table(e$pid[e$event == "ns_load"])
    sets <- table(e$pid[e$event == "trace_set" & e$status == "ok"])
    lost_loads <- names(loads)[as.integer(loads) != as.integer(sets[names(loads)]) | is.na(sets[names(loads)])]
    problems <- c(
      if (length(unbalanced)) paste("entries without exits:", paste(unbalanced, collapse = "; ")),
      if (any(vals > 1)) paste("keys with more than one value:", sum(vals > 1)),
      if (length(setdiff(unique(calls$key), objs))) paste("keys without an object:", length(setdiff(unique(calls$key), objs))),
      if (length(setdiff(objs, unique(calls$key)))) paste("objects without a call:", length(setdiff(objs, unique(calls$key)))),
      if (any(e$event == "trace_check" & !(e$status %in% c("ok", "no_namespace")))) "a trace check failed",
      if (any(e$event == "trace_set" & e$status != "ok")) "a trace could not be set",
      if (any(e$event == "step_unmatched")) "a step tracer matched no step",
      if (any(e$event == "declared_terms")) paste("calls with declared terms:", sum(e$event == "declared_terms")),
      if (length(lost_loads)) paste("namespace loads without their traces, processes", paste(lost_loads, collapse = " "))
    )

    # The X2 capture's calls, from its manifest (source, fn, case, calls per key)
    m1 <- utils::read.csv(file.path(ref, "manifest.csv"), stringsAsFactors = FALSE, colClasses = c(calls = "integer"))
    k1 <- unique(m1$key)
    k2 <- unique(calls$key)
    load1 <- function(k) readRDS(file.path(ref, paste0(k, ".rds")))
    load2 <- function(k) readRDS(file.path(stage, "objects", paste0(k, ".rds")))
    same_obj <- function(a, b) identical(a$value, b$value) && identical(a$inputs, b$inputs) && identical(a$status, b$status)

    # Each second-capture key as the X2 capture writes it (the owner's
    # decision on the X3 stop, 2026-11-16; INTERACTIONS_SPEC.md, Section 10.5):
    # (1) a direct call of 1.0.0's prep_design(), recorded as
    #     "prep_design_1_0_0", is rehashed under the name "prep_design"; the
    #     rehashed key must be an X2 key with identical() inputs, value and
    #     status;
    # (2) a key left in one capture only is paired one to one with a key of the
    #     other capture having the same function and the same sources and
    #     cases, and identical() inputs; the pair's values and status must be
    #     identical(), and its serialized inputs must differ only in R's
    #     GROWABLE flag (bit 5 of a vector's gp levels, which identical()
    #     ignores and serialize() writes): equal bytes once every vector is
    #     copied afresh, and every vector header differing in that bit alone.
    # A key that is neither matched nor paired is a difference.
    map <- stats::setNames(k2, k2)
    how <- stats::setNames(rep("same key", length(k2)), k2)
    direct <- unique(calls$key[calls$fn == "prep_design_1_0_0"])
    direct_bad <- character(0)
    for (k in direct) {
      b <- load2(k)
      h <- hash_obj(list("prep_design", b$inputs))
      if (h %in% k1 && same_obj(load1(h), b)) {
        map[k] <- h
        how[k] <- "direct prep_design() call, rehashed"
      } else direct_bad <- c(direct_bad, k)
    }
    # A fresh copy of every vector (subsetting allocates a new one, without
    # the gp flags), attributes included
    fresh <- function(x) {
      if (!(is.atomic(x) || is.list(x)) || is.null(x)) return(x)
      at <- attributes(x)
      y <- x
      attributes(y) <- NULL
      y <- if (is.list(y)) lapply(y, fresh) else y[seq_along(y)]
      if (!is.null(at)) attributes(y) <- lapply(at, fresh)
      y
    }
    flags <- function(x) {
      b <- as.integer(serialize(x, NULL, version = 2)[15:18])
      sum(b * c(2^24, 2^16, 2^8, 1))
    }
    # The vector headers of a and b (the same structure) that differ, as the
    # XOR of their flag words
    header_xor <- function(a, b) {
      out <- numeric(0)
      if (!(is.atomic(a) || is.list(a)) || is.null(a)) return(out)
      d <- bitwXor(flags(a), flags(b))
      if (d != 0) out <- d
      if (is.list(a)) for (i in seq_along(a)) out <- c(out, header_xor(a[[i]], b[[i]]))
      aa <- attributes(a); ab <- attributes(b)
      for (nm in names(aa)) out <- c(out, header_xor(aa[[nm]], ab[[nm]]))
      out
    }
    growable_bit <- bitwShiftL(1L, 12L + 5L)
    sc1 <- unique(m1[c("key", "fn", "source", "case")])
    sc2 <- unique(data.frame(key = unname(map[calls$key]), fn = ifelse(calls$fn == "prep_design_1_0_0", "prep_design", calls$fn),
                             source = calls$source, case = calls$case, stringsAsFactors = FALSE))
    sig <- function(sc, k) paste(sort(unique(paste(sc$fn[sc$key == k], sc$source[sc$key == k], sc$case[sc$key == k], sep = " | "))),
                                 collapse = " || ")
    left1 <- setdiff(k1, unname(map))
    left2 <- names(map)[!(map %in% k1)]
    left2 <- setdiff(left2, direct_bad)
    pairs <- data.frame(x2_key = character(0), x3_key = character(0), fn = character(0), stringsAsFactors = FALSE)
    unpaired2 <- character(0)
    for (k in left2) {
      s2 <- sig(sc2, map[[k]])
      b <- load2(k)
      cand <- left1[vapply(left1, function(j) identical(sig(sc1, j), s2), TRUE)]
      cand <- cand[vapply(cand, function(j) identical(load1(j)$inputs, b$inputs), TRUE)]
      if (length(cand) != 1) { unpaired2 <- c(unpaired2, k); next }
      a <- load1(cand)
      x <- header_xor(a$inputs, b$inputs)
      ok <- same_obj(a, b) && identical(hash_obj(list(a$fn, fresh(a$inputs))), hash_obj(list(b$fn, fresh(b$inputs)))) &&
        length(x) > 0 && all(x == growable_bit)
      if (!ok) { unpaired2 <- c(unpaired2, k); next }
      map[k] <- cand
      how[k] <- "pair differing only in R's GROWABLE flag"
      left1 <- setdiff(left1, cand)
      pairs[nrow(pairs) + 1, ] <- c(cand, k, a$fn)
    }
    # (3) The owner's decision on the X4 stop (2026-11-17; INTERACTIONS_SPEC.md,
    #     Section 10.6). X4 treats an infinite value as missing (Section 5.1),
    #     and the six existing tests that expected 1.0.0's rejection
    #     (non_finite) now fit: they build designs on inputs that 1.0.0
    #     rejected before its design step. A key left only in the second
    #     capture passes when every call of it was made in one of those test
    #     cases (s51_cases) and 1.0.0's own function, loaded from the exported
    #     release-1.0.0 tree (RM_CAPTURE_RELEASE), called on the key's captured
    #     inputs, returns a value identical() to the captured one, with the
    #     captured status "ok". Any other unmatched key is a difference.
    s51_cases <- c(
      "test-countreg-edge.R :: poisson : the outcome and exposure rules",
      "test-countreg-edge.R :: nb2 : the outcome and exposure rules",
      "test-edge-pweights.R :: weight rejections: not numeric, infinite, no positive weight, bad argument, not found",
      "test-fracreg-headless.R :: the rejection messages, word for word",
      "test-limreg-interval-headless.R :: the shared rejections, from data that cause them",
      "test-ordreg-misc.R :: bad input is rejected with a code",
      "test-panelreg-headless.R :: the shared rejections through the panel layer")
    new51 <- character(0)
    if (length(unpaired2)) {
      release <- Sys.getenv("RM_CAPTURE_RELEASE")
      if (!nzchar(release) || !file.exists(file.path(release, "DESCRIPTION")) ||
          !identical(unname(read.dcf(file.path(release, "DESCRIPTION"), fields = "Version")[1, 1]), "1.0.0")) {
        stop("RM_CAPTURE_RELEASE does not name the release-1.0.0 tree exported with git archive")
      }
      suppressMessages(pkgload::load_all(release, quiet = TRUE, export_all = TRUE))
      rel_ns <- asNamespace("raidermetrics")
      for (k in unpaired2) {
        ck <- calls[calls$key == k, ]
        b <- load2(k)
        in_cases <- nrow(ck) > 0 && all(ck$source == "tests" & ck$case %in% s51_cases)
        v <- if (in_cases && identical(b$status, "ok") && exists(b$fn, envir = rel_ns, inherits = FALSE)) {
          tryCatch(do.call(get(b$fn, envir = rel_ns), b$inputs), error = function(e) SENT)
        } else SENT
        if (in_cases && !identical(v, SENT) && identical(v, b$value)) {
          new51 <- c(new51, k)
          how[k] <- "new call in a Section 5.1 test, identical() to 1.0.0's function"
        }
      }
      unpaired2 <- setdiff(unpaired2, new51)
    }
    only1 <- left1
    only2 <- c(direct_bad, unpaired2)

    # Keys per source, and calls per source and function, with the keys mapped.
    # The accepted new keys (3) are left out of the keys per source; the calls
    # made in the six test cases (s51_cases) are counted apart: none of the X2
    # capture's calls there may be missing (per case and key, the second
    # capture's calls at least the X2 capture's), and every other call is
    # counted per source and function as before.
    calls_m <- calls
    calls_m$fn[calls_m$fn == "prep_design_1_0_0"] <- "prep_design"
    calls_m$key <- unname(map[calls_m$key])
    ks1 <- unique(m1[c("source", "key")])
    ks2 <- unique(calls_m[!(calls_m$key %in% new51), c("source", "key")])
    id1 <- paste(ks1$source, ks1$key)
    id2 <- paste(ks2$source, ks2$key)
    src_only1 <- setdiff(id1, id2)
    src_only2 <- setdiff(id2, id1)
    in51_1 <- m1$source == "tests" & m1$case %in% s51_cases
    in51_2 <- calls_m$source == "tests" & calls_m$case %in% s51_cases
    c1 <- stats::aggregate(list(calls_x2 = m1$calls[!in51_1]), m1[!in51_1, c("source", "fn")], sum)
    c2 <- stats::aggregate(list(calls_x3 = rep(1L, sum(!in51_2))), calls_m[!in51_2, c("source", "fn")], length)
    cc <- merge(c1, c2, all = TRUE)
    cc_diff <- cc[is.na(cc$calls_x2) | is.na(cc$calls_x3) | cc$calls_x2 != cc$calls_x3, ]
    s1 <- stats::aggregate(list(calls_x2 = m1$calls[in51_1]), m1[in51_1, c("case", "key")], sum)
    s2 <- if (any(in51_2)) stats::aggregate(list(calls_x3 = rep(1L, sum(in51_2))), calls_m[in51_2, c("case", "key")], length) else
      data.frame(case = character(0), key = character(0), calls_x3 = integer(0))
    s51 <- merge(s1, s2, all = TRUE)
    s51_lost <- s51[!is.na(s51$calls_x2) & (is.na(s51$calls_x3) | s51$calls_x3 < s51$calls_x2), ]
    s51_extra <- sum(s51$calls_x3, na.rm = TRUE) - sum(s51$calls_x2, na.rm = TRUE)

    # Values, key by key: every key of the second capture against its X2 key
    res <- data.frame(x3_key = k2, x2_key = unname(map[k2]), match = unname(how[k2]), fn = "", status_same = NA, identical = NA,
                      stringsAsFactors = FALSE)
    res$match[res$x3_key %in% only2] <- "unmatched"
    for (i in which(res$x2_key %in% k1 & !(res$x3_key %in% only2))) {
      a <- load1(res$x2_key[i])
      b <- load2(res$x3_key[i])
      res$fn[i] <- a$fn
      res$status_same[i] <- identical(a$status, b$status) && (identical(a$fn, b$fn) || (a$fn == "prep_design" && b$fn == "prep_design_1_0_0"))
      res$identical[i] <- identical(a$value, b$value) && identical(a$inputs, b$inputs)
    }
    fn2 <- stats::setNames(calls$fn, calls$key)
    res$fn[res$fn == ""] <- fn2[res$x3_key[res$fn == ""]]
    # the accepted new keys (3): status "ok", value identical() to 1.0.0's
    res$x2_key[res$x3_key %in% new51] <- NA_character_
    res$status_same[res$x3_key %in% new51] <- TRUE
    res$identical[res$x3_key %in% new51] <- TRUE
    if (length(only1)) {
      res <- rbind(res, data.frame(x3_key = NA_character_, x2_key = only1, match = "only in X2",
                                   fn = unname(stats::setNames(m1$fn, m1$key)[only1]), status_same = NA, identical = NA,
                                   stringsAsFactors = FALSE))
    }
    utils::write.csv(res, file.path(stage, "compare_keys.csv"), row.names = FALSE)
    utils::write.csv(cc, file.path(stage, "compare_counts.csv"), row.names = FALSE)
    utils::write.csv(pairs, file.path(stage, "compare_growable_pairs.csv"), row.names = FALSE)
    utils::write.csv(s51, file.path(stage, "compare_s51_cases.csv"), row.names = FALSE)
    n_same <- sum(res$match == "same key")
    n_direct <- sum(res$match == "direct prep_design() call, rehashed")
    matched <- res[res$match %in% c("same key", "direct prep_design() call, rehashed", "pair differing only in R's GROWABLE flag"), ]
    problems <- c(problems,
      if (length(direct_bad)) paste("direct prep_design() calls not in the X2 capture with identical() inputs, value and status:", length(direct_bad)),
      if (length(only1)) paste("keys only in the X2 capture, unpaired:", length(only1)),
      if (length(unpaired2)) paste("keys only in the second capture, unpaired:", length(unpaired2)),
      if (length(src_only1) || length(src_only2)) paste("keys per source differ:", length(src_only1), "only in X2,", length(src_only2), "only in X3"),
      if (nrow(cc_diff)) paste("calls per source and function differ in", nrow(cc_diff), "rows"),
      if (nrow(s51_lost)) paste("X2 calls missing from the Section 5.1 test cases (case and key):", nrow(s51_lost)),
      if (any(res$status_same %in% FALSE)) paste("keys whose status or function differs:", sum(res$status_same %in% FALSE)),
      if (any(res$identical %in% FALSE)) paste("keys whose values are not identical():", sum(res$identical %in% FALSE))
    )
    per_fn <- table(matched$fn[matched$identical %in% TRUE])
    lines <- c(
      sprintf("events: %d from %d processes; calls: %d", nrow(e), length(re$files), nrow(calls)),
      sprintf("keys: X2 capture %d, second capture %d; the same key %d; direct prep_design() calls rehashed %d (%d distinct X2 keys); pairs differing only in R's GROWABLE flag %d; unmatched: X2 %d, second %d",
              length(k1), length(k2), n_same, n_direct, length(unique(res$x2_key[res$match == "direct prep_design() call, rehashed"])),
              nrow(pairs), length(only1), length(only2)),
      sprintf("new keys in the Section 5.1 test cases, each identical() to 1.0.0's function on its inputs: %d (%s)",
              length(new51), paste(names(table(fn2[new51])), as.integer(table(fn2[new51])), sep = " ", collapse = ", ")),
      sprintf("X2 keys matched: %d of %d", length(intersect(k1, unique(matched$x2_key))), length(k1)),
      sprintf("calls: X2 capture %d, second capture %d; in the Section 5.1 test cases: X2 %d, second %d (%d more; X2 calls missing there: %d)",
              sum(m1$calls), nrow(calls), sum(m1$calls[in51_1]), sum(in51_2), s51_extra, nrow(s51_lost)),
      sprintf("values identical(): %d of %d matched second-capture keys", sum(matched$identical %in% TRUE), nrow(matched)),
      paste0("identical() per function: ", paste(names(per_fn), as.integer(per_fn), sep = " ", collapse = ", ")),
      if (length(problems)) paste("DIFFERENCES:", paste(problems, collapse = " | ")) else "RESULT: no difference"
    )
    writeLines(lines, file.path(stage, "compare_summary.txt"))
    cat(paste0("74b_compare_design.R: ", lines, "\n"), sep = "")
    if (length(problems)) stop("74b_compare_design.R: ", paste(problems, collapse = " | "))
  }
})
