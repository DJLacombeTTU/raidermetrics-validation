# test-syntax-roundtrip.R
#
# The R code jamovi's syntax mode shows (jmvcore's Analysis$asSource()) runs
# in a fresh R session with only raidermetrics and its dependencies
# installed, on data read as a user would read it, and gives the module's own
# tables (R8b of 1.0.0). The cases, the library and the comparison are in
# helper-syntax-roundtrip.R. Skipped, never failed, when the library cannot be
# built on this machine (jmvcore, R6 or a dependency not installed, or R CMD
# INSTALL unavailable).

test_that("syntax mode's code runs in a fresh library and reproduces every table", {
  skip_if_not_installed("jsonlite")
  if (is.null(syntax_closure())) skip("syntax round trip: jmvcore, R6 or a package they depend on is not installed here")
  root <- syntax_root()
  lib <- tempfile("syntaxlib-")
  on.exit(unlink(lib, recursive = TRUE), add = TRUE)
  b <- syntax_lib_build(lib, root)
  if (!isTRUE(b$ok)) skip(paste("syntax round trip: the temporary library could not be built:", b$why))

  # The library holds raidermetrics and the dependency closure, nothing else
  expect_setequal(b$contents, c(b$copied, "raidermetrics"))
  expect_true(all(c("jmvcore", "R6") %in% b$copied))
  expect_identical(b$jmvcore, as.character(utils::packageVersion("jmvcore")))
  expect_identical(b$raidermetrics, as.character(utils::packageVersion("raidermetrics")))

  cases <- syntax_cases()
  refs <- syntax_reference(cases, root)
  for (r in refs) {
    expect_true(r$csv_same, info = r$csv)
    expect_match(r$source, "^raidermetrics::[a-z]+\\(")
  }

  u <- syntax_user_run(refs, lib)
  expect_true(u$ok, info = paste(u$log, collapse = "\n"))
  if (!isTRUE(u$ok)) return(invisible())

  # The user's session saw only the new library and R's own library
  np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  expect_identical(np(u$libPaths), np(c(lib, .Library)))
  expect_true(all(np(u$namespaces) %in% np(c(lib, .Library))), info = paste(names(u$namespaces), u$namespaces, collapse = "; "))
  expect_identical(np(u$namespaces[["raidermetrics"]]), np(lib))
  expect_identical(np(u$namespaces[["jmvcore"]]), np(lib))

  res <- syntax_compare(cases, refs, u)
  for (i in seq_len(nrow(res))) {
    info <- paste(res$analysis[i], res$setting[i], res$note[i])
    expect_true(res$ran[i], info = info)
    expect_true(res$same_tables[i], info = info)
    expect_gt(res$with_rows[i], 0)
    expect_lte(res$largest[i], 1e-12)
  }
  expect_setequal(unique(res$analysis), c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg",
                                          "tobitreg", "truncatedreg", "intreg", "panelreg"))

  # The comparison detects a difference
  t1 <- refs[[1]]$tables[[which(vapply(refs[[1]]$tables, nrow, 0L) > 0)[1]]]
  num <- names(t1)[vapply(t1, is.numeric, TRUE)][1]
  t2 <- t1
  t2[[num]][1] <- t2[[num]][1] * (1 + 1e-9)
  expect_gt(syntax_table_diff(t2, t1), 1e-12)
})

# 1.4.0 (IMPROVEMENTS_SPEC.md, Section 11.3; standing rule 10): every
# option 1.4.0 adds that is an argument (the Actions; the Output options are
# not arguments, decision 1's exception) is set away from its default in a
# 1.4.0 setting of its analysis, and the code syntax mode writes for each
# case names it, as right after a click
test_that("every option 1.4.0 adds is set away from its default in a setting of its analysis", {
  new <- c("mpOpen", "epOpen")
  cases <- syntax_cases_140()
  analyses <- c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg", "panelreg")
  expect_setequal(unique(vapply(cases, function(cs) cs$analysis, "")), analyses)
  for (an in analyses) {
    f <- formals(get(paste0(an, "Options"))$public_methods$initialize)
    expect_true(all(new %in% names(f)), info = an)
    for (o in new) expect_identical(f[[o]], FALSE, info = paste(an, o))
    opts <- do.call(c, lapply(Filter(function(cs) cs$analysis == an, cases), function(cs) cs$opts))
    for (o in new) expect_identical(opts[[o]], TRUE, info = paste(an, o))
  }
  refs <- syntax_reference(cases)
  for (i in seq_along(cases)) {
    for (o in new) expect_match(refs[[i]]$source, paste0("\\b", o, " = TRUE"), info = paste(cases[[i]]$analysis, cases[[i]]$setting))
  }
  # D-1: at FALSE the Actions are left out, so the earlier settings' code holds neither
  for (r in syntax_reference(syntax_cases_120())) expect_false(grepl("\\b(mpOpen|epOpen) =", r$source), info = r$source)
})

# 1.3.0 (EXTENSIONS_SPEC.md, Section 8.2; standing rule 10): every option
# 1.3.0 adds is set away from its default in a 1.3.0 setting of its
# analysis, and the code syntax mode writes for each case names it
test_that("every option 1.3.0 adds is set away from its default in a setting of its analysis", {
  new <- list(poissonreg = "inflModelTerms", nbreg = c("inflModelTerms", "ziScore"), ordreg = "varyTerms")
  cases <- syntax_cases_130()
  expect_setequal(unique(vapply(cases, function(cs) cs$analysis, "")), names(new))
  for (an in names(new)) {
    f <- formals(get(paste0(an, "Options"))$public_methods$initialize)
    expect_true(all(new[[an]] %in% names(f)), info = an)
    opts <- do.call(c, lapply(Filter(function(cs) cs$analysis == an, cases), function(cs) cs$opts))
    expect_true(all(new[[an]] %in% names(opts)), info = an)
  }
  refs <- syntax_reference(cases)
  for (i in seq_along(cases)) {
    for (o in intersect(unlist(new), names(cases[[i]]$opts)))
      expect_match(refs[[i]]$source, paste0("\\b", o, " ="), info = paste(cases[[i]]$analysis, cases[[i]]$setting))
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 7.1; standing rule 10): every option
# 1.2.0 adds to an analysis is set away from its default in that analysis's
# 1.2.0 setting, so the code syntax mode writes for it runs in the user's
# session above
test_that("every option 1.2.0 adds is set away from its default in a setting of its analysis", {
  new <- c("bpTest", "bpVars", "whiteTest", "vif", "reset", "normTests", "qqPlot", "rocArea", "hlTest", "hlGroups", "hlTable", "rocPlot",
           "linkTest", "hetTest", "cmTest", "cmReps", "cmSeed", "serialTest", "countsPlot", "marginsPlot", "mpVar", "mpLines", "mpLineValues",
           "mpAt", "mpStat", "mpRange", "mpMin", "mpMax", "mpBand", "mpRug", "mpPanels", "mpTable", "effectPlot", "epStat", "epRange",
           "epMin", "epMax", "epBand", "epTable", "eyex", "dyex", "eydx", "elasAt")
  cases <- syntax_cases_120()
  analyses <- unique(vapply(cases, function(cs) cs$analysis, ""))
  expect_setequal(analyses, c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg",
                              "panelreg"))
  for (an in analyses) {
    f <- formals(get(paste0(an, "Options"))$public_methods$initialize)
    mine <- intersect(names(f), new)
    opts <- do.call(c, lapply(Filter(function(cs) cs$analysis == an, cases), function(cs) cs$opts))
    expect_true(all(mine %in% names(opts)), info = paste(an, paste(setdiff(mine, names(opts)), collapse = ", ")))
    for (o in intersect(mine, names(opts))) expect_false(identical(opts[[o]], eval(f[[o]])), info = paste(an, o))
  }
})