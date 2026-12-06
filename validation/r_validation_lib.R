# r_validation_lib.R
#
# The R validation library for the validation scripts (14, 16, 18, 20, 23,
# 23a, 23b, 25, 26, 27, 29, 30b, 32, 33, 34, 35, 35b, 37, 38b, 40, 41, 42, 43,
# 44, 45b, 47, 48, 49, 50b, 52, 53, 54, 55, 56, 57b, 59, 60, 61, 62, 63b, 65,
# 66, 67, 68, 69b, 71, 72 and 73; 1.1.0's 74a, 74c, 75b to 85b, 75c to 85c and
# 86; 1.2.0's 87a, 87b, 87c, 88b, 88c, 88e, 88f, 89b, 89c, 90b, 90c, 91b,
# 91c, 92b, 92c, 92d, 93b, 93c and 94; 1.3.0's 95b, 95c, 96b, 96c, 97a, 97b,
# 97c, 98 and 99; and terms_r_lib.R,
# which 75b to 85b source after this file and which uses its numDeriv; mc_parallel_check.R and the
# workers of mc_parallel.R, and the
# exploration scripts in validation/exploration/: those of C0, C1, F0, T0, T3,
# Z0, I0, I3, P0, P1, X1 (x11_r_behavior.R) and V1 (v12_r_*.R), and fd2.R,
# margins_table.R and proto_sim.R; script
# 00 builds it): the packages they use and the
# package does not, at the versions in validation/r_validation_packages.csv,
# built by validation/00_setup_r_validation_lib.R. Sourced by each script,
# from the repository root.
#
# validation_lib_use(script, packages) finds the library (the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root), puts it first on the library path, and stops, naming
# the package, if any of `packages` is missing from it or not at its pinned
# version.
#
# validation_lib_check(script) checks every loaded namespace. Each must be
#   (a) a package of the manifest, loaded from the validation library at its
#       pinned version;
#   (b) jmvcore 2.7.35, from the main library (CLAUDE.md);
#   (c) a base or recommended package loaded from R's own library (.Library);
#       their versions are printed;
#   (d) raidermetrics itself, loaded by pkgload from this repository (scripts
#       18, 25, 26, 27, 34, 35, 35b, 42, 43, 49, 54, 55, 61, 67, 73, 74c, 86,
#       94, 98 and 99, and
#       mc_parallel_check.R).
# Anything else stops the script, naming the package, its version and its
# path. A script calls it once all its packages are loaded: before it writes
# a reference file (which loads nothing), or at its end.

validation_lib_path <- function() {
  lib <- Sys.getenv("RM_VALIDATION_LIB")
  if (!nzchar(lib)) lib <- file.path(getwd(), "..", "tools", "r_validation_lib")
  lib
}

validation_lib_pins <- function() {
  utils::read.csv("validation/r_validation_packages.csv", stringsAsFactors = FALSE)
}

validation_lib_use <- function(script, packages) {
  lib <- validation_lib_path()
  if (!dir.exists(lib))
    stop("The R validation library ", lib, " is missing; run validation/00_setup_r_validation_lib.R.")
  lib <- normalizePath(lib, winslash = "/")
  .libPaths(c(lib, setdiff(.libPaths(), lib)))
  pins <- validation_lib_pins()
  for (p in packages) {
    v <- pins$version[pins$package == p]
    if (!length(v)) stop(script, " needs ", p, ", which is not in validation/r_validation_packages.csv.")
    f <- file.path(lib, p, "DESCRIPTION")
    have <- if (file.exists(f)) unname(read.dcf(f, fields = "Version")[1, 1]) else "none"
    if (have == "none" || package_version(have) != package_version(v))
      stop(script, " needs ", p, " ", v, " in ", lib, " (found: ", have, ").")
  }
  invisible(lib)
}

validation_lib_check <- function(script) {
  lib <- normalizePath(validation_lib_path(), winslash = "/")
  rlib <- normalizePath(.Library, winslash = "/")
  repo <- normalizePath(getwd(), winslash = "/")
  pins <- validation_lib_pins()
  ns <- sort(loadedNamespaces())
  # base has no namespace information; it is always R's own
  path <- vapply(ns, function(p) {
    normalizePath(if (p == "base") file.path(.Library, "base") else getNamespaceInfo(p, "path"), winslash = "/")
  }, "")
  ver <- vapply(ns, function(p) as.character(getNamespaceVersion(p)), "")
  where <- dirname(path)
  prio <- vapply(ns, function(p) {
    f <- file.path(path[[p]], "DESCRIPTION")
    pr <- if (file.exists(f)) read.dcf(f, fields = "Priority")[1, 1] else NA_character_
    if (is.na(pr)) "" else pr
  }, "")
  pin <- pins$version[match(ns, pins$package)]
  ok_a <- !is.na(pin) & where == lib & mapply(function(a, b) !is.na(b) && package_version(a) == package_version(b), ver, pin)
  ok_b <- ns == "jmvcore" & ver == "2.7.35" & where != lib & where != rlib
  ok_c <- where == rlib & prio %in% c("base", "recommended")
  ok_d <- ns == "raidermetrics" & path == repo
  bad <- !(ok_a | ok_b | ok_c | ok_d)
  if (any(ok_c)) {
    cat(script, ": base and recommended packages from ", rlib, ": ",
        paste(ns[ok_c], ver[ok_c], collapse = ", "), "\n", sep = "")
  }
  if (any(bad)) {
    # printed in full first: an error message is cut at 1,000 characters
    cat(script, ": loaded namespaces outside the validation library's rules:\n",
        paste0("  ", ns[bad], " ", ver[bad], " from ", where[bad], "\n"), sep = "")
    stop(script, ": ", sum(bad), " loaded namespaces outside the validation library's rules: ",
         paste(ns[bad], collapse = ", "), call. = FALSE)
  }
  cat(script, ": namespace check passed: ", sum(ok_a), " from the validation library, ", sum(ok_b),
      " jmvcore, ", sum(ok_c), " base or recommended, ", sum(ok_d), " raidermetrics\n", sep = "")
  invisible(TRUE)
}
