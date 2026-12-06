# 00_setup_r_validation_lib.R
#
# Builds the R validation library: the packages that validation scripts use
# and the package does not (so they stay out of DESCRIPTION), at the exact
# versions in validation/r_validation_packages.csv. Run from the repository
# root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/00_setup_r_validation_lib.R
#
# The library is the folder named by the environment variable
# RM_VALIDATION_LIB when it is set, and otherwise ../tools/r_validation_lib
# from the repository root (jamovi_dev\tools\r_validation_lib), outside the
# repository and outside %TEMP%, whose cleanup emptied the earlier scratch
# library on 2026-10-29. The validation scripts read it from the same place
# (validation/r_validation_lib.R).
#
# The versions are those that produced the O2 R references: the references
# record ordinal, marginaleffects, VGAM and brant (attr(, "versions")), and
# the O0 install log records their dependencies (ucminf, data.table, Formula,
# insight); numDeriv, which ordinal imports and which marginaleffects can use,
# is the version the main library held when the references were produced
# (2016.8-1.1, the same in the snapshot); fixest, estimatr, lmtest,
# jmvReadWrite and zip are the versions
# LOGIT_SPEC, README and script 14 record. dreamerr, stringmagic and Rcpp
# (fixest's dependencies) were not recorded; they are the snapshot's. Rcpp
# was added in O7, when script 27, the first committed script to load fixest,
# found it loaded from the main library. lpSolve (no dependencies) was added
# in F2 (version 0.6), for script 38b's linear-programming classification of
# the fractional edge cases (FRACTIONAL_SPEC.md, Section 1). pscl (whose
# imports are all base or recommended) was added in Z0 (version 0.8), for
# zeroinfl(), the R tool compared in COUNT_SPEC's zero-inflation exploration.
# truncreg 0.2-5 and censReg 0.5-40 were added in T0 (version 0.9), the R
# tools compared in TOBIT_SPEC's exploration, with their nine dependencies
# not already pinned (maxLik, miscTools, digest; censReg's glmmML, plm and
# plm's bdsmatrix, collapse, Rdpack and rbibutils); AER was not added, since
# its tobit() is a wrapper of survival::survreg() (R's own library) and it
# would bring 40 more packages through car (TOBIT_SPEC.md). These come from
# the Posit Package Manager snapshot of 2026-10-23, the day the O0 library was
# built, which holds every recorded version (the 2026-10-29 snapshot has
# insight 1.6.1).
# The rest (haven, sandwich, pkgload, testthat, R6 and every package they,
# marginaleffects and jmvcore import, 45 in all) are the versions the main
# library held on 2026-10-29, when the loaded-namespace check
# (validation_lib_check()) found the scripts loading them from there. Each
# comes from a Posit snapshot whose Windows binary has that version, named in
# its source column.
#
# A package already in the library at its version is left as it is. The
# others are installed as Windows binaries with dependencies = FALSE, so
# nothing outside the list enters the library; in particular jmvReadWrite's
# jmvcore stays the main library's pinned 2.7.35 (CLAUDE.md). The script
# stops, naming the package, if a version differs after installation, if a
# package does not load, or if jmvcore is not 2.7.35. It installs nothing
# into the main library, and checks that the main library is unchanged.

lib <- Sys.getenv("RM_VALIDATION_LIB")
if (!nzchar(lib)) lib <- file.path(getwd(), "..", "tools", "r_validation_lib")
dir.create(lib, showWarnings = FALSE, recursive = TRUE)
lib <- normalizePath(lib, winslash = "/")
pins <- utils::read.csv("validation/r_validation_packages.csv", stringsAsFactors = FALSE)
cat("Validation library:", lib, "\n")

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
    cat(sprintf("  %-16s %-10s present\n", p, v))
    next
  }
  cat(sprintf("  %-16s %-10s installing from %s\n", p, v, pins$source[i]))
  utils::install.packages(p, lib = lib, repos = pins$source[i], type = "binary", dependencies = FALSE, quiet = TRUE)
  have <- installed_version(p)
  if (is.na(have) || package_version(have) != package_version(v))
    stop("Package ", p, " ", v, " was not installed (found ", have, ").")
}

# Every package loads from the library, with its dependencies from the
# library or the main library, and jmvcore is still the pinned version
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
