# test-legacy-1-3.R
#
# The 1.3.0 file test (IMPROVEMENTS_SPEC.md, Section 11.1, D-11 (a)), after
# test-legacy-1-2.R: a file saved with 1.3.0 holds 1.3.0's options only, and
# 1.4.0 must open it with its 1.3.0 results. Each setting of the syntax round
# trip with 1.0.0's to 1.3.0's options (helper-syntax-roundtrip.R:
# syntax_cases_110(), syntax_cases_120() and syntax_cases_130(), every
# analysis) is run by 1.4.0 here, and by release-1.3.0's own package in a
# fresh R session: the tag's source (git archive), installed with R CMD
# INSTALL into a new library outside the repository with jmvcore, R6 and
# their dependencies copied (syntax_lib_build()). The code 1.4.0's syntax
# mode writes for each setting holds no new option (the Actions are FALSE and
# left out, D-1; the Output options are not arguments), so it is the code
# 1.3.0 writes; evaluated in the 1.3.0 session it gives 1.3.0's tables. Every
# 1.3.0 table must be identical in values to 1.4.0's, and 1.4.0 adds no
# table (its Outputs are not tables). The tag and git are part of every
# clone (CLAUDE.md, "Releasing a version"), so nothing here skips.

test_that("1.3.0's options give 1.3.0's tables in 1.4.0, no table added (release-1.3.0's own package)", {
  root <- syntax_root()
  src <- tempfile("rel130src-")
  dir.create(src)
  zip <- tempfile(fileext = ".zip")
  on.exit(unlink(c(src, zip), recursive = TRUE), add = TRUE)
  st <- system2("git", c("-C", shQuote(root), "archive", "--format=zip", "-o", shQuote(zip), "release-1.3.0"), stdout = TRUE, stderr = TRUE)
  expect_true(file.exists(zip), info = paste(st, collapse = "\n"))
  utils::unzip(zip, exdir = src)
  desc <- read.dcf(file.path(src, "DESCRIPTION"))
  expect_identical(unname(desc[1, "Version"]), "1.3.0")
  lib <- tempfile("rel130lib-")
  on.exit(unlink(lib, recursive = TRUE), add = TRUE)
  b <- syntax_lib_build(lib, src)
  expect_true(isTRUE(b$ok), info = b$why)
  expect_identical(b$raidermetrics, "1.3.0")

  cases <- c(syntax_cases_110(), syntax_cases_120(), syntax_cases_130())
  refs <- syntax_reference(cases, root)
  # the 1.4.0 code holds no new option
  for (r in refs) expect_false(grepl("\\b(mpOpen|epOpen) =", r$source), info = r$source)
  u <- syntax_user_run(refs, lib)
  expect_true(u$ok, info = paste(u$log, collapse = "\n"))
  if (!isTRUE(u$ok)) return(invisible())
  np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  expect_identical(np(u$namespaces[["raidermetrics"]]), np(lib))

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
    # the same tables, identical in values (QD-2's cells in the R3 class,
    # above)
    expect_setequal(names(new), names(old))
    for (nm in intersect(names(old), names(new)))
      expect_true(table_same(new[[nm]], old[[nm]], cases[[i]]$analysis, nm),
                  info = paste(label, nm, "largest relative difference", format(syntax_table_diff(new[[nm]], old[[nm]]), digits = 3)))
  }
})
