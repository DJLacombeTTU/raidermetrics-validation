# test-load-path.R
#
# testthat::test_local() loads the package with pkgload, which makes every
# internal object visible. jamovi instead loads an installed copy and finds
# each analysis through jmvcore::create(), which looks up <name>Options and
# <name>Class in the package namespace. Install a copy into a temporary
# library and check, in a fresh R session, that ols(), binreg(), ordreg() and
# mnreg() are exported and the classes are where create() looks for them, and
# that ols(), ordreg() and mnreg() run from the installed copy.

test_that("an installed copy exposes ols(), binreg(), ordreg(), mnreg() and the classes jmvcore::create() looks up", {
  root <- normalizePath(testthat::test_path("..", ".."), winslash = "/")
  lib <- normalizePath(tempfile("raidermetrics-lib-"), winslash = "/", mustWork = FALSE)
  dir.create(lib)
  on.exit(unlink(lib, recursive = TRUE), add = TRUE)

  install <- system2(file.path(R.home("bin"), "R"),
                     c("CMD", "INSTALL", "--no-test-load", paste0("--library=", shQuote(lib)), shQuote(root)),
                     stdout = TRUE, stderr = TRUE)
  status <- attr(install, "status")
  expect(is.null(status) || status == 0, paste(c("R CMD INSTALL failed:", install), collapse = "\n"))
  expect_true(dir.exists(file.path(lib, "raidermetrics")))

  script <- tempfile(fileext = ".R")
  on.exit(unlink(script), add = TRUE)
  writeLines(c(
    sprintf(".libPaths(c(%s, .libPaths()))", deparse(lib)),
    "stopifnot(normalizePath(find.package('raidermetrics'), winslash = '/') == normalizePath(file.path(.libPaths()[1], 'raidermetrics'), winslash = '/'))",
    "stopifnot(all(c('ols', 'ols_fit', 'binreg', 'binreg_fit', 'ordreg', 'ordreg_fit', 'mnreg', 'mnreg_fit') %in% getNamespaceExports('raidermetrics')))",
    "ns <- base::getNamespace('raidermetrics')",
    "stopifnot(inherits(ns[['olsOptions']], 'R6ClassGenerator'), inherits(ns[['olsClass']], 'R6ClassGenerator'))",
    "stopifnot(inherits(ns[['binregOptions']], 'R6ClassGenerator'), inherits(ns[['binregClass']], 'R6ClassGenerator'))",
    "stopifnot(inherits(ns[['ordregOptions']], 'R6ClassGenerator'), inherits(ns[['ordregClass']], 'R6ClassGenerator'))",
    "stopifnot(inherits(ns[['mnregOptions']], 'R6ClassGenerator'), inherits(ns[['mnregClass']], 'R6ClassGenerator'))",
    "o <- data.frame(y = rep(1:3, 4), x = c(1, 3, 2, 5, 4, 6, 8, 7, 9, 12, 10, 11))",
    "q <- raidermetrics::ordreg(o, dep = 'y', covs = 'x')",
    "cat('ordreg-ok', q$modelFit$asDF$n, nrow(q$thresholds$asDF), '\\n')",
    "m <- raidermetrics::mnreg(o, dep = 'y', baseLevel = NULL, covs = 'x')",
    "cat('mnreg-ok', m$modelFit$asDF$n, nrow(m$coefs$asDF), '\\n')",
    "d <- data.frame(y = c(1, 3, 2, 5, 4, 6), x = c(1, 2, 3, 4, 5, 6))",
    "r <- raidermetrics::ols(d, dep = 'y', covs = 'x', seType = 'classical')",
    "cat('installed-ok', r$modelFit$asDF$n, '\\n')"
  ), script)
  run <- system2(file.path(R.home("bin"), "Rscript"), shQuote(script), stdout = TRUE, stderr = TRUE)
  expect(any(grepl("ordreg-ok 12 2", run, fixed = TRUE)),
         paste(c("ordreg() did not run from the installed copy:", run), collapse = "\n"))
  expect(any(grepl("mnreg-ok 12 4", run, fixed = TRUE)),
         paste(c("mnreg() did not run from the installed copy:", run), collapse = "\n"))
  expect(any(grepl("installed-ok 6", run, fixed = TRUE)),
         paste(c("The installed copy did not run:", run), collapse = "\n"))
})
