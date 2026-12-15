# helper-computed-data.R
#
# Helpers for the tests of 1.5.1's rule for computed values
# (test-computed-data.R; R/tolerance.R; MANUAL_SPEC.md Section 35) and for
# the pinned run of every worked example and usage line
# (test-examples-pinned.R). The comparisons are R10b's (2026-12-12,
# jamovi_dev/r10b_work/cmp_lib.R and perturb.R): every table's visibility
# and row count, each cell's kind (number, NA, NaN, Inf, text), the text
# cells, every table note and footnote, every Notice and other element,
# warnings, and an analysis that stops with its message; then the numbers.

# A bundled data set as jamovi gives it to an analysis (read_omv(), as
# uitest/expected.R and R10b's scripts read it)
cd_bundled <- local({
  cache <- list()
  function(name) {
    if (is.null(cache[[name]])) {
      root <- syntax_root()
      e <- new.env()
      sys.source(file.path(root, "uitest", "read_omv.R"), envir = e)
      cache[[name]] <<- e$read_omv(file.path(root, "data", paste0(name, ".omv")))
    }
    cache[[name]]
  }
})

# One step of one unit in the last place, up (k = 1) or down (k = -1), for
# a positive finite x
cd_ulp <- function(x, k) {
  e <- floor(log2(x))
  if (k < 0 && x == 2^e) e <- e - 1
  x + sign(k) * 2^(e - 52)
}

cd_walk <- function(el, path = "") {
  o <- list(tables = list(), lines = character(0))
  if (inherits(el, "Table")) {
    o$tables[[path]] <- el$asDF
    o$lines <- c(o$lines, paste0("TABLE ", path, " visible=", el$visible, " rows=", el$rowCount))
    for (nt in el$notes) o$lines <- c(o$lines, paste0("NOTE ", path, " ", nt$key, ": ", nt$note))
    for (fn in el$footnotes) o$lines <- c(o$lines, paste0("FOOTNOTE ", path, ": ", fn))
  } else if (inherits(el, "Notice")) {
    o$lines <- c(o$lines, paste0("NOTICE ", path, " visible=", el$visible, ": ", paste(el$content, collapse = " ")))
  } else if (inherits(el, "Group") || inherits(el, "Array")) {
    for (it in el$items) {
      s <- cd_walk(it, paste0(path, "/", it$name))
      o$tables <- c(o$tables, s$tables)
      o$lines <- c(o$lines, s$lines)
    }
  } else {
    o$lines <- c(o$lines, paste0("ELEMENT ", path, " ", class(el)[1], " visible=", el$visible))
  }
  o
}

# The structure (lines) and the numbers of a result, or of the stop
cd_signature <- function(res, warns = character(0)) {
  if (inherits(res, "error")) {
    return(list(struct = c(paste("STOP:", conditionMessage(res)), paste("WARNING:", warns)), num = numeric(0), id = character(0)))
  }
  w <- cd_walk(res)
  struct <- c(w$lines, paste("WARNING:", warns))
  num <- numeric(0)
  id <- character(0)
  for (p in names(w$tables)) {
    df <- w$tables[[p]]
    if (!nrow(df)) next
    for (v in names(df)) {
      x <- df[[v]]
      if (is.numeric(x)) {
        kind <- ifelse(is.nan(x), "NaN", ifelse(is.na(x), "NA", ifelse(is.infinite(x), ifelse(x > 0, "Inf", "-Inf"), "num")))
        xn <- as.double(x)
      } else {
        s <- as.character(x)
        xn <- suppressWarnings(as.numeric(s))
        kind <- ifelse(is.na(s), "NA", ifelse(!is.na(xn) & is.finite(xn), "num", paste0("text:", s)))
      }
      struct <- c(struct, paste0("CELLS ", p, " ", v, " ", paste(kind, collapse = "|")))
      k <- kind == "num"
      num <- c(num, xn[k])
      id <- c(id, paste0(p, "[", which(k), ",", v, "]"))
    }
  }
  list(struct = struct, num = num, id = id)
}

# Run an analysis (a function and its options) on data: its signature, the
# warnings it raised included
cd_run <- function(fun, d, opts) {
  warns <- character(0)
  r <- withCallingHandlers(tryCatch(do.call(fun, c(list(data = d), opts)), error = function(e) e),
                           warning = function(w) {
                             warns <<- c(warns, conditionMessage(w))
                             invokeRestart("muffleWarning")
                           })
  cd_signature(r, warns)
}

# The computed data's result against the exact data's: the same structure,
# line for line, and every number within 1e-12 of the exact one (relative,
# with an absolute floor of 1e-12 at 0)
expect_cd_same <- function(computed, exact, label) {
  # an option the analysis does not have, or a required one left out, would
  # stop both runs alike
  expect_false(any(grepl("unused argument|is missing, with no default", c(computed$struct[1], exact$struct[1]))), label = paste(label, "options"))
  expect_identical(computed$struct, exact$struct, label = paste(label, "structure"))
  expect_identical(computed$id, exact$id, label = paste(label, "numeric cells"))
  if (identical(computed$id, exact$id) && length(exact$num)) {
    d <- abs(computed$num - exact$num)
    expect_true(all(d <= 1e-12 * pmax(1, abs(exact$num))),
                label = paste(label, "numbers within 1e-12; largest difference", format(max(d), digits = 3)))
  }
}

# The 81 examples of R10a and R10b (jamovi_dev/r10a_work/xplat_numbers.R):
# every worked example of the manual (the calls manual/examples/*.R make,
# recorded as test-manual-examples.R records them, each on the bundled data
# set its map gives) and every R usage line of jamovi/*.a.yaml (as
# test-usage-lines.R reads them). Returns a list of jobs, each with an id,
# the analysis and a function that runs it.
cd_examples <- function(root = syntax_root()) {
  env <- new.env(parent = globalenv())
  env$calls <- list()
  env$current <- NA_character_
  env$rm_repo <- root
  env$rm_example <- function(analysis, data, ...) {
    env$calls[[length(env$calls) + 1]] <- list(fn = env$current, analysis = analysis, data = data, opts = list(...))
    list(results = NULL, source = NULL, options = list(...))
  }
  for (f in sort(list.files(file.path(root, "manual", "examples"), pattern = "\\.R$", full.names = TRUE))) sys.source(f, envir = env)
  map <- list(
    example_ols = list("sim_ols"), example_binreg = list("sim_binary"), example_ordreg = list("sim_ordinal"),
    example_mnreg = list("sim_multinomial"), example_fracreg = list("sim_fractional"),
    example_poissonreg = list("sim_count"), example_nbreg = list("sim_count"), example_tobitreg = list("sim_tobit"),
    example_truncatedreg = list("sim_truncated"), example_intreg = list("sim_tobit"),
    example_panelreg = list("sim_panel", "sim_panel_unbal"), example_terms = list("sim_ols"),
    example_margins = list("sim_binary"), example_se = list("sim_ols", "sim_binary"),
    example_diag = list("sim_ols", "sim_binary"), example_plots = list("sim_binary"),
    example_plotted = list("sim_binary"), example_saving = list("sim_ols"))
  defined <- grep("^example_", ls(env), value = TRUE)
  if (!setequal(defined, names(map))) stop("the example functions and the map differ")
  for (fn in names(map)) {
    env$current <- fn
    do.call(get(fn, envir = env), lapply(map[[fn]], cd_bundled))
  }
  jobs <- list()
  k_fn <- list()
  for (cl in env$calls) {
    k_fn[[cl$fn]] <- (if (is.null(k_fn[[cl$fn]])) 0 else k_fn[[cl$fn]]) + 1
    jobs[[length(jobs) + 1]] <- local({
      cl <- cl
      list(id = sprintf("manual/%s/%d", cl$fn, k_fn[[cl$fn]]), analysis = cl$analysis,
           run = function() do.call(getExportedValue("raidermetrics", cl$analysis), c(list(data = cl$data), cl$opts)))
    })
  }
  usage_data <- c(ols = "sim_ols", binreg = "sim_binary", ordreg = "sim_ordinal", mnreg = "sim_multinomial",
                  fracreg = "sim_fractional", poissonreg = "sim_count", nbreg = "sim_count",
                  tobitreg = "sim_tobit", truncatedreg = "sim_truncated", intreg = "sim_tobit", panelreg = "sim_panel")
  usage_lines <- function(path) {
    x <- readLines(path, warn = FALSE)
    i <- grep("^\\s+usage:\\s*\\|\\s*$", x)
    if (length(i) != 1) return(character(0))
    ind <- nchar(sub("usage:.*$", "", x[i]))
    res <- character(0)
    for (line in x[-seq_len(i)]) {
      if (!nzchar(trimws(line))) break
      if (nchar(sub("\\S.*$", "", line)) <= ind) break
      res <- c(res, trimws(line))
    }
    res
  }
  for (f in sort(list.files(file.path(root, "jamovi"), pattern = "\\.a\\.yaml$"))) {
    a <- sub("\\.a\\.yaml$", "", f)
    k <- 0
    for (line in usage_lines(file.path(root, "jamovi", f))) {
      k <- k + 1
      jobs[[length(jobs) + 1]] <- local({
        line <- line
        d <- cd_bundled(usage_data[[a]])
        list(id = sprintf("usage/%s/%d", a, k), analysis = a,
             run = function() {
               e <- new.env(parent = globalenv())
               e$data <- d
               eval(parse(text = line)[[1]], envir = e)
             })
      })
    }
  }
  jobs
}

# Every numeric cell of every table of one example, as R10a's
# xplat_numbers.R writes them: analysis, example, table, row, column, value
# (%.17g; NA, NaN, Inf and -Inf as words)
cd_cells <- function(analysis, example, res) {
  fmt <- function(x) ifelse(is.nan(x), "NaN", ifelse(is.na(x), "NA", ifelse(is.infinite(x), ifelse(x > 0, "Inf", "-Inf"),
                                                                              sprintf("%.17g", x))))
  tabs <- cd_walk(res)$tables
  rows <- list()
  for (tp in names(tabs)) {
    df <- tabs[[tp]]
    if (is.null(df) || !nrow(df)) next
    for (col in names(df)) {
      x <- df[[col]]
      if (!is.numeric(x)) next
      rows[[length(rows) + 1]] <- data.frame(analysis = analysis, example = example, table = tp, row = seq_along(x),
                                             column = col, value = fmt(as.double(x)), stringsAsFactors = FALSE)
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# The structure lines as ASCII, for fixtures/examples_pinned_struct.txt
# (test-ascii.R): a backslash is written as two, and a character above 0x7F
# as a backslash, "u{", its code point in hexadecimal, and "}".
# pinned_unescape() reverses it.
pinned_escape <- function(x) {
  x <- enc2utf8(x)
  vapply(x, function(s) {
    if (!grepl("[^\\x01-\\x7F]|\\\\", s, perl = TRUE)) return(s)
    cp <- utf8ToInt(s)
    paste0(vapply(cp, function(c) if (c == 92L) "\\\\" else if (c < 128L) intToUtf8(c) else sprintf("\\u{%X}", c), ""),
           collapse = "")
  }, "", USE.NAMES = FALSE)
}
pinned_unescape <- function(x) {
  vapply(x, function(s) {
    if (!grepl("\\", s, fixed = TRUE)) return(enc2utf8(s))
    m <- gregexpr("\\\\(\\\\|u\\{[0-9A-F]+\\})", s)
    regmatches(s, m) <- list(vapply(regmatches(s, m)[[1]], function(t)
      if (t == "\\\\") "\\" else intToUtf8(strtoi(substr(t, 4, nchar(t) - 1), 16L)), ""))
    enc2utf8(s)
  }, "", USE.NAMES = FALSE)
}
