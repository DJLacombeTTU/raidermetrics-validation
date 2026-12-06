# setup.R
#
# Runs before the tests. CLAUDE.md pins jmvcore at 2.7.35, the version jamovi
# 2.7.41 bundles, and the tests must run against it.
#
# For a deliberate run against another jmvcore (for example the one the
# current jamovi series bundles, installed in a separate temporary library),
# set the environment variable RAIDERMETRICS_JMVCORE to that version for that
# run only. The guard then requires exactly that version instead, and says so.

local({
  required <- "2.7.35"
  override <- Sys.getenv("RAIDERMETRICS_JMVCORE")
  if (nzchar(override)) {
    message("RAIDERMETRICS_JMVCORE is set: testing against jmvcore ", override,
            " instead of the pinned ", required, ".")
    required <- override
  }
  if (!requireNamespace("jmvcore", quietly = TRUE)) {
    stop("jmvcore is not installed. The tests must run against jmvcore ", required,
         ", the version jamovi 2.7.41 bundles (CLAUDE.md, Environment).", call. = FALSE)
  }
  installed <- as.character(utils::packageVersion("jmvcore"))
  if (installed != required) {
    if (nzchar(override)) {
      stop("jmvcore ", installed, " was loaded, but RAIDERMETRICS_JMVCORE asks for ", required,
           ". Put the library holding jmvcore ", required, " first in .libPaths().", call. = FALSE)
    }
    stop("jmvcore ", installed, " is installed, but the tests must run against jmvcore ", required,
         ", the version jamovi 2.7.41 bundles. Ask the owner before reinstalling it ",
         "(CLAUDE.md, Environment).", call. = FALSE)
  }
})
