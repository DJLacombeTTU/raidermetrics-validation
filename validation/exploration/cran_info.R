# cran_info.R (exploration, F0 part 3): details of the candidate packages, and
# install them into the scratch library only
# Exploration code (FRACTIONAL_SPEC.md, Section 2, "The fractional packages on
# CRAN"): written in jamovi_dev\f0_work on 2026-11-01 and added to the
# repository on 2026-11-02 unchanged but for its library path. The details come
# from CRAN's live package database, which changes, so they are not exactly
# reproducible: the spec cites the run of 2026-11-01. The installation uses a
# dated snapshot and is reproducible; it is the first of the three commands
# that built the scratch library (all three: f0_r_part3.R's header). Needs the
# internet. It installs into ../f0_work/rlib, or into the folder named by
# RM_F0_LIB when it is set (which must exist). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/cran_info.R
db <- tools::CRAN_package_db()
for (p in c("frm", "fracreg", "mfx", "betareg", "glmmTMB", "ordbetareg", "zoib", "gamlss")) {
  r <- db[db$Package == p, ][1, ]
  if (is.na(r$Package)) { cat(p, ": not on CRAN\n"); next }
  cat("==", p, r$Version, "|", gsub("\n", " ", r$Title), "| Imports:", gsub("\n", " ", r$Imports), "| Published", r$Published, "\n")
  cat(strwrap(gsub("\n", " ", r$Description), 160), sep = "\n"); cat("\n")
}
lib <- normalizePath(Sys.getenv("RM_F0_LIB", "../f0_work/rlib"), winslash = "/")
install.packages(c("frm", "fracreg"), lib = lib, repos = "https://packagemanager.posit.co/cran/2026-10-23", type = "binary", quiet = TRUE)
print(installed.packages(lib)[, c("Package", "Version")])
