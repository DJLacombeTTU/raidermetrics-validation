# 88c_compare_limreg_diag.R
#
# Stata against R for the Tobit family's heteroskedasticity test and CM
# statistic (DIAGNOSTICS_SPEC.md, Sections 4.1 and 4.2; pipeline 88): every
# row of 88_stata_limreg_diag.do against 88b_r_limreg_diag.R, under
# CONVENTIONS 7's decision rule (terms_compare_lib.R, unchanged). tobcm's
# statistic (x_tobcm, spec ll0) is reported against R's, not judged (V1-C).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/88c_compare_limreg_diag.R
#
# Reads   <refdir>/stata_diag_limreg.dta, <refdir>/r_diag_limreg.rds; <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/88c_compare_limreg_diag.csv (LF line endings); <outdir> the
#         same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 88c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_limreg.dta")))
r <- readRDS(file.path(refdir, "r_diag_limreg.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "88c_compare_limreg_diag.csv"))
tmc_summary(cmp, "Tobit family: heteroskedasticity and CM, Stata (88) against R (88b)")
xt <- s$value[s$block == "x_tobcm"]
rr <- r$value[r$spec == "ll0" & r$block == "cm" & r$quantity == "cm"]
cat(sprintf("\ntobcm (after version 12: tobit, ll(0)) %.15g against R %.15g: relative difference %.2e (reported)\n", xt, rr, abs(xt - rr) / abs(rr)))
validation_lib_check("Script 88c")
if (any(!cmp$pass)) stop("A comparison failed")
