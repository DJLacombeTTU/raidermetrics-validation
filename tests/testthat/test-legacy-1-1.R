# test-legacy-1-1.R
#
# The 1.1.0 file test (DIAGNOSTICS_SPEC.md, Section 14; RELEASE_1_2_PLAN.md,
# "The 1.1.0 file test"), headless, after X8's legacy method for 1.0.0 files:
# a file saved with 1.1.0 holds 1.1.0's options only, and 1.2.0 must open it
# with its 1.1.0 results and the new results hidden. Each setting of the
# syntax round trip (helper-syntax-roundtrip.R: every analysis, with 1.0.0's
# and 1.1.0's options) is run by 1.2.0 here, and by release-1.1.0's own
# package in a fresh R session: the tag's source (git archive), installed
# with R CMD INSTALL into a new library outside the repository with jmvcore,
# R6 and their dependencies copied (syntax_lib_build()). The 1.2.0 code each
# setting's syntax mode writes holds no new option (each is at its default),
# so it is the code 1.1.0 writes; evaluated in the 1.1.0 session it gives
# 1.1.0's tables. Every 1.1.0 table must be identical in values to 1.2.0's,
# and every table 1.2.0 adds must be hidden. The tag and git are part of
# every clone (CLAUDE.md, "Releasing a version"), so nothing here skips.

test_that("1.1.0's options give 1.1.0's tables in 1.2.0, the new results hidden (release-1.1.0's own package)", {
  root <- syntax_root()
  src <- tempfile("rel110src-")
  dir.create(src)
  zip <- tempfile(fileext = ".zip")
  on.exit(unlink(c(src, zip), recursive = TRUE), add = TRUE)
  st <- system2("git", c("-C", shQuote(root), "archive", "--format=zip", "-o", shQuote(zip), "release-1.1.0"), stdout = TRUE, stderr = TRUE)
  expect_true(file.exists(zip), info = paste(st, collapse = "\n"))
  utils::unzip(zip, exdir = src)
  desc <- read.dcf(file.path(src, "DESCRIPTION"))
  expect_identical(unname(desc[1, "Version"]), "1.1.0")
  lib <- tempfile("rel110lib-")
  on.exit(unlink(lib, recursive = TRUE), add = TRUE)
  b <- syntax_lib_build(lib, src)
  expect_true(isTRUE(b$ok), info = b$why)
  expect_identical(b$raidermetrics, "1.1.0")

  cases <- syntax_cases_110()
  refs <- syntax_reference(cases, root)
  # the 1.2.0 code holds no new option
  new_opts <- c("bpTest", "whiteTest", "vif", "reset", "normTests", "qqPlot", "rocArea", "hlTest", "rocPlot", "linkTest", "hetTest", "cmTest",
                "serialTest", "countsPlot", "marginsPlot", "mpVar", "effectPlot", "eyex", "dyex", "eydx", "elasAt")
  for (r in refs) expect_false(any(vapply(new_opts, function(o) grepl(paste0("\\b", o, " ="), r$source), TRUE)), info = r$source)
  u <- syntax_user_run(refs, lib)
  expect_true(u$ok, info = paste(u$log, collapse = "\n"))
  if (!isTRUE(u$ok)) return(invisible())
  np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  expect_identical(np(u$namespaces[["raidermetrics"]]), np(lib))

  # the visibility of 1.2.0's tables, by path, from the same settings
  vis <- lapply(cases, function(cs) {
    o <- syntax_omv(root, cs$data)
    d <- o$data
    for (v in cs$opts$factors) if (v %in% names(d)) d[[v]] <- as.factor(d[[v]])
    options <- do.call(get(paste0(cs$analysis, "Options"))$new, cs$opts)
    a <- get(paste0(cs$analysis, "Class"))$new(options = options, data = d)
    a$run()
    out <- list()
    walk <- function(el, path) {
      if (inherits(el, "Table")) out[[path]] <<- el$visible
      else if (inherits(el, "Group") || inherits(el, "Array")) for (it in el$items) walk(it, paste0(path, "/", it$name))
    }
    for (it in a$results$items) walk(it, paste0("/", it$name))
    out
  })
  for (i in seq_along(cases)) {
    old <- u$res[[i]]$tables
    new <- refs[[i]]$tables
    label <- paste(cases[[i]]$analysis, cases[[i]]$setting)
    expect_null(u$res[[i]]$error, info = label)
    # every 1.1.0 table is in 1.2.0, identical in values
    expect_true(all(names(old) %in% names(new)), info = label)
    for (nm in intersect(names(old), names(new))) expect_identical(syntax_table_diff(new[[nm]], old[[nm]]), 0, info = paste(label, nm))
    # every table 1.2.0 adds is hidden
    added <- setdiff(names(new), names(old))
    expect_true(length(added) > 0, info = label)
    for (nm in added) expect_false(isTRUE(vis[[i]][[nm]]), info = paste(label, nm))
  }
})
