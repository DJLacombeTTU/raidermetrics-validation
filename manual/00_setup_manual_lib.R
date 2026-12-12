# 00_setup_manual_lib.R
#
# Builds the R library that renders the user manual (MANUAL_SPEC.md, MD-16):
# the packages the book's build needs, at the exact versions in
# manual/r_manual_packages.csv, so that every machine and every gate's clone
# renders the same book. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" manual/00_setup_manual_lib.R
#
# The library is the folder named by the environment variable RM_MANUAL_LIB
# when it is set, and otherwise ../tools/r_manual_lib from the repository
# root (jamovi_dev\tools\r_manual_lib), outside the repository and outside
# %TEMP%, like the validation library (validation/00_setup_r_validation_lib.R).
# The book's build (manual/render.ps1) and its helpers (manual/R/setup.R)
# read it from the same place.
#
# The list (D1, 2026-12-06) is the dependency closure (Depends and Imports)
# of the packages the build loads, less R's base and recommended packages:
#   - knitr and rmarkdown, which Quarto's knitr engine runs;
#   - htmlwidgets, which Quarto's engine loads for every HTML render
#     (fig-responsive is on by default), so that it does not come from
#     another library;
#   - pkgload, which loads raidermetrics from the edition's own checkout;
#   - jsonlite, which reads the bundled .omv files (uitest/read_omv.R) and
#     writes the messages catalog;
#   - R6, rlang and base64enc, which raidermetrics and jmvcore import, so
#     that they load from this library and not from another.
# jmvcore itself is not in the list: it stays the main library's pinned
# 2.7.35 (CLAUDE.md), as for the validation library. Every version is the
# one the Posit Package Manager snapshot of 2026-12-04 holds as a Windows
# binary for R 4.5; the source column names it.
#
# A package already in the library at its version is left as it is. The
# others are installed as Windows binaries with dependencies = FALSE, so
# nothing outside the list enters the library. The script stops, naming the
# package, if a version differs after installation, if a package does not
# load from the library, if the library holds a package not in the list, or
# if jmvcore is not 2.7.35. It installs nothing into the main library, and
# checks that the main library is unchanged.

lib <- Sys.getenv("RM_MANUAL_LIB")
if (!nzchar(lib)) lib <- file.path(getwd(), "..", "tools", "r_manual_lib")
dir.create(lib, showWarnings = FALSE, recursive = TRUE)
lib <- normalizePath(lib, winslash = "/")
pins <- utils::read.csv("manual/r_manual_packages.csv", stringsAsFactors = FALSE)
cat("Manual library:", lib, "\n")

main_state <- function() {
  ip <- utils::installed.packages(lib.loc = .libPaths())
  paste(ip[, "LibPath"], ip[, "Package"], ip[, "Version"])
}
main_before <- main_state()

installed_version <- function(p) {
  f <- file.path(lib, p, "DESCRIPTION")
  if (!file.exists(f)) return(NA_character_)
  unname(read.dcf(f, fields = "Version")[1, 1])
}
for (i in seq_len(nrow(pins))) {
  p <- pins$package[i]
  v <- pins$version[i]
  have <- installed_version(p)
  if (!is.na(have) && package_version(have) == package_version(v)) {
    cat(sprintf("  %-12s %-8s present\n", p, v))
    next
  }
  cat(sprintf("  %-12s %-8s installing from %s\n", p, v, pins$source[i]))
  utils::install.packages(p, lib = lib, repos = pins$source[i], type = "binary", dependencies = FALSE, quiet = TRUE)
  have <- installed_version(p)
  if (is.na(have) || package_version(have) != package_version(v))
    stop("Package ", p, " ", v, " was not installed (found ", have, ").")
}

# Every package loads from the library, and jmvcore is still the pinned version
.libPaths(c(lib, .libPaths()))
extra <- setdiff(list.files(lib), pins$package)
if (length(extra)) stop("The library holds packages not in the list: ", paste(extra, collapse = ", "))
for (p in pins$package) {
  if (!requireNamespace(p, quietly = TRUE)) stop("Package ", p, " does not load from ", lib, ".")
  where <- normalizePath(dirname(find.package(p)), winslash = "/")
  if (where != lib) stop("Package ", p, " loads from ", where, ", not from ", lib, ".")
}
if (as.character(packageVersion("jmvcore")) != "2.7.35")
  stop("jmvcore is ", as.character(packageVersion("jmvcore")), ", not the pinned 2.7.35.")
.libPaths(setdiff(.libPaths(), lib))
if (!identical(sort(main_state()), sort(main_before))) stop("The main library changed.")
cat("All", nrow(pins), "packages at their versions; jmvcore", as.character(packageVersion("jmvcore")),
    "from", dirname(find.package("jmvcore")), "; the main library is unchanged.\n")
