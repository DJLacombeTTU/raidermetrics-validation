# setup.R: the setup every chapter with R code sources first (MANUAL_SPEC.md,
# Section 3.3). Chunks run from the manual's folder (execute-dir: project).
#
#  - The library: the render must use the pinned manual library
#    (00_setup_manual_lib.R), named by RM_MANUAL_LIB, which render.ps1 puts
#    first on R's library path. Every package of r_manual_packages.csv that
#    is loaded must come from it at its pinned version; jmvcore must be
#    2.7.35; the check runs here and again when the chapter has been knitted,
#    so a package loaded by a chunk is checked too.
#  - The edition: the package is loaded from this checkout (the edition's own
#    commit) with pkgload::load_all(export_all = FALSE), so the book calls
#    only the exported API, as a user's R session does. The render stops
#    unless its version equals rm-edition in _quarto.yml.
#  - The data: the bundled .omv files in data/, read with the base-R reader
#    the UI suite and the syntax round trip use (uitest/read_omv.R).
# It then sources the other helpers in R/.

rm_repo <- normalizePath(Sys.getenv("RM_REPO", ".."), winslash = "/", mustWork = TRUE)
if (!file.exists(file.path(rm_repo, "DESCRIPTION")) ||
    read.dcf(file.path(rm_repo, "DESCRIPTION"), fields = "Package")[1, 1] != "raidermetrics")
  stop("The repository root (", rm_repo, ") does not hold raidermetrics; set RM_REPO.")

# The library
rm_lib <- Sys.getenv("RM_MANUAL_LIB")
if (!nzchar(rm_lib) || !dir.exists(rm_lib))
  stop("RM_MANUAL_LIB is not set to the manual's R library; render with manual/render.ps1.")
rm_lib <- normalizePath(rm_lib, winslash = "/")
if (normalizePath(.libPaths()[1], winslash = "/") != rm_lib)
  stop("The manual's R library is not first on the library path; render with manual/render.ps1.")
rm_pins <- utils::read.csv("r_manual_packages.csv", stringsAsFactors = FALSE)
rm_check_namespaces <- function() {
  for (p in intersect(loadedNamespaces(), rm_pins$package)) {
    where <- normalizePath(dirname(find.package(p)), winslash = "/")
    v <- as.character(getNamespaceVersion(p))
    if (where != rm_lib || v != rm_pins$version[rm_pins$package == p])
      stop("Package ", p, " ", v, " is loaded from ", where, ", not ", rm_pins$version[rm_pins$package == p],
           " from the manual's library ", rm_lib, ".")
  }
  if ("jmvcore" %in% loadedNamespaces() && as.character(utils::packageVersion("jmvcore")) != "2.7.35")
    stop("jmvcore is ", as.character(utils::packageVersion("jmvcore")), ", not the pinned 2.7.35.")
  invisible(TRUE)
}
rm_check_namespaces()
local({
  old <- knitr::knit_hooks$get("document")
  knitr::knit_hooks$set(document = function(x) { rm_check_namespaces(); old(x) })
})

# The edition
rm_edition <- as.character(yaml::read_yaml("_quarto.yml")[["rm-edition"]])
suppressMessages(pkgload::load_all(rm_repo, export_all = FALSE, helpers = FALSE, quiet = TRUE))
if (as.character(utils::packageVersion("raidermetrics")) != rm_edition)
  stop("The manual's edition is ", rm_edition, " (rm-edition in _quarto.yml), but the package in ",
       rm_repo, " is ", as.character(utils::packageVersion("raidermetrics")), ".")
if (as.character(utils::packageVersion("jmvcore")) != "2.7.35")
  stop("jmvcore is ", as.character(utils::packageVersion("jmvcore")), ", not the pinned 2.7.35.")
rm_check_namespaces()

# The commit the edition was rendered from, for the colophon
rm_commit <- local({
  out <- tryCatch(system2("git", c("-C", shQuote(rm_repo), "rev-parse", "--short=7", "HEAD"), stdout = TRUE, stderr = FALSE),
                  error = function(e) NA_character_)
  if (length(out) == 1 && grepl("^[0-9a-f]{7}$", out)) out else NA_character_
})

# The data
source(file.path(rm_repo, "uitest", "read_omv.R"))
bundled <- function(name) read_omv(file.path(rm_repo, "data", paste0(name, ".omv")))

for (f in c("R/format.R", "R/markers.R", "R/messages.R", "R/examples.R", "R/shared.R", "R/quickstart.R", "R/guide.R", "R/limits.R")) source(f)

# The Quick Start Guide (profiles quick and quickpdf; R/guide.R): the list of
# the manual's sections that its links are made from, before the chapter's
# filters run
if (rm_doc() == "guide") rm_guide_links_write()
