# test-legacy-1-2.R
#
# The 1.2.1 file test (EXTENSIONS_SPEC.md, Sections 7.6 and 8.1; Section 13,
# risk 2, headless), after test-legacy-1-1.R: a file saved with 1.2.1 holds
# 1.2.1's options only, and 1.3.0 must open it with its 1.2.1 results and
# the new results hidden. Each setting of the syntax round trip with 1.0.0's
# to 1.2.0's options (helper-syntax-roundtrip.R: syntax_cases_110() and
# syntax_cases_120(), every analysis) is run by 1.3.0 here, and by
# release-1.2.1's own package in a fresh R session: the tag's source (git
# archive), installed with R CMD INSTALL into a new library outside the
# repository with jmvcore, R6 and their dependencies copied
# (syntax_lib_build()). The code 1.3.0's syntax mode writes for each setting
# holds no new option (each is at its default: no inflation term, no varying
# term, the score test off), so it is the code 1.2.1 writes; evaluated in the
# 1.2.1 session it gives 1.2.1's tables. Every 1.2.1 table must be identical
# in values to 1.3.0's (none of the settings meets E1, E2 or E4's condition:
# no transformed inflation covariate, and no zero-inflated setting with
# Tests of Model Terms or of Each Variable), and every table 1.3.0 adds (the
# Score Test for Zero Inflation) must be hidden. The tag and git are part of
# every clone (CLAUDE.md, "Releasing a version"), so nothing here skips.

test_that("1.2.1's options give 1.2.1's tables in 1.3.0, the new results hidden (release-1.2.1's own package)", {
  root <- syntax_root()
  src <- tempfile("rel121src-")
  dir.create(src)
  zip <- tempfile(fileext = ".zip")
  on.exit(unlink(c(src, zip), recursive = TRUE), add = TRUE)
  st <- system2("git", c("-C", shQuote(root), "archive", "--format=zip", "-o", shQuote(zip), "release-1.2.1"), stdout = TRUE, stderr = TRUE)
  expect_true(file.exists(zip), info = paste(st, collapse = "\n"))
  utils::unzip(zip, exdir = src)
  desc <- read.dcf(file.path(src, "DESCRIPTION"))
  expect_identical(unname(desc[1, "Version"]), "1.2.1")
  lib <- tempfile("rel121lib-")
  on.exit(unlink(lib, recursive = TRUE), add = TRUE)
  b <- syntax_lib_build(lib, src)
  expect_true(isTRUE(b$ok), info = b$why)
  expect_identical(b$raidermetrics, "1.2.1")

  cases <- c(syntax_cases_110(), syntax_cases_120())
  refs <- syntax_reference(cases, root)
  # the 1.3.0 code holds no new option
  new_opts <- c("inflModelTerms", "ziScore", "varyTerms")
  for (r in refs) expect_false(any(vapply(new_opts, function(o) grepl(paste0("\\b", o, " ="), r$source), TRUE)), info = r$source)
  u <- syntax_user_run(refs, lib)
  expect_true(u$ok, info = paste(u$log, collapse = "\n"))
  if (!isTRUE(u$ok)) return(invisible())
  np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  expect_identical(np(u$namespaces[["raidermetrics"]]), np(lib))

  # the visibility of 1.3.0's tables, by path, from the same settings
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
  # 1.4.1 (PATCH_1_4_1_SPEC.md, Section 5, row T-2; the owner's QD-2 (a)):
  # the skewness and kurtosis test and the Hosmer-Lemeshow grouping were
  # rewritten from their published methods, so these cells may differ from
  # the released package's in the last digits: the numeric cells of Linear
  # Regression's Normality table, row "Skewness and kurtosis", and of Binary
  # Regression's Hosmer-Lemeshow table and groups table. They are compared
  # under the R3 numerics class, |new - old| <= 1e-12 + 1e-10 |old|, with the
  # same missing cells; every other cell and table exactly as before, and
  # still one expectation per table.
  r3_rows <- function(analysis, nm, tab) {
    if (analysis == "ols" && nm == "/normTable") return(as.character(tab$test) == "Skewness and kurtosis")
    rep(analysis == "binreg" && nm %in% c("/hlTest", "/hlGroupsTable"), nrow(tab))
  }
  table_same <- function(new, old, analysis, nm) {
    if (!identical(dim(new), dim(old)) || !identical(names(new), names(old))) return(FALSE)
    rows <- r3_rows(analysis, nm, old)
    if (!any(rows)) return(identical(syntax_table_diff(new, old), 0))
    num <- vapply(old, is.numeric, TRUE)
    a <- as.matrix(new[rows, num, drop = FALSE])
    b <- as.matrix(old[rows, num, drop = FALSE])
    k <- !is.na(b)
    identical(syntax_table_diff(new[!rows, , drop = FALSE], old[!rows, , drop = FALSE]), 0) &&
      identical(syntax_table_diff(new[rows, !num, drop = FALSE], old[rows, !num, drop = FALSE]), 0) &&
      identical(is.na(a), is.na(b)) && all(abs(a[k] - b[k]) <= 1e-12 + 1e-10 * abs(b[k]))
  }
  for (i in seq_along(cases)) {
    old <- u$res[[i]]$tables
    new <- refs[[i]]$tables
    label <- paste(cases[[i]]$analysis, cases[[i]]$setting)
    expect_null(u$res[[i]]$error, info = label)
    # every 1.2.1 table is in 1.3.0, identical in values (QD-2's cells in
    # the R3 class, above)
    expect_true(all(names(old) %in% names(new)), info = label)
    for (nm in intersect(names(old), names(new)))
      expect_true(table_same(new[[nm]], old[[nm]], cases[[i]]$analysis, nm),
                  info = paste(label, nm, "largest relative difference", format(syntax_table_diff(new[[nm]], old[[nm]]), digits = 3)))
    # the tables 1.3.0 adds: the score test's, in Negative Binomial
    # Regression only, and hidden
    added <- setdiff(names(new), names(old))
    expect_identical(added, if (cases[[i]]$analysis == "nbreg") "/ziScore" else character(0), info = label)
    for (nm in added) expect_false(isTRUE(vis[[i]][[nm]]), info = paste(label, nm))
  }
})
