# 91c_compare_linktest.R
#
# Stata against R for the link test of the other families and Poisson's
# goodness of fit on a non-integer outcome (DIAGNOSTICS_SPEC.md, Sections 4.6
# and 2.3; pipeline 91): every row of 91_stata_linktest.do against
# 91b_r_linktest.R, under CONVENTIONS 7's decision rule (terms_compare_lib.R,
# unchanged).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/91c_compare_linktest.R
#
# Reads   <refdir>/stata_diag_linktest.dta, <refdir>/r_diag_linktest.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/91c_compare_linktest.csv (LF line endings); <outdir> the
#         same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 91c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_linktest.dta")))
r <- readRDS(file.path(refdir, "r_diag_linktest.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "91c_compare_linktest.csv"))
tmc_summary(cmp, "The link test of the other families and Poisson's goodness of fit: Stata (91) against R (91b)")
validation_lib_check("Script 91c")
if (any(!cmp$pass)) stop("A comparison failed")
