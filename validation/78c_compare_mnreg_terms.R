# 78c_compare_mnreg_terms.R
#
# Stata against R for Multinomial Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 78): every row of 78_stata_mnreg_terms.do against
# 78b_r_mnreg_terms.R, under CONVENTIONS 7's decision rule
# (terms_compare_lib.R).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/78c_compare_mnreg_terms.R
#
# Reads   <refdir>/stata_terms_mnreg.dta, <refdir>/r_terms_mnreg.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/78c_compare_mnreg_terms.csv (LF line endings), one row per
#         compared value; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output
# Reported, not judged: margins' estimability flags without noestimcheck
# (Stata's est_* rows, edge case T03).

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 78c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_terms_mnreg.dta")))
r <- readRDS(file.path(refdir, "r_terms_mnreg.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "78c_compare_mnreg_terms.csv"))
tmc_summary(cmp, "Multinomial Regression with terms: Stata (78) against R (78b)")
est <- s[grepl("^est_", s$block), ]
if (nrow(est)) {
  cat("\nmargins' estimability without noestimcheck (reported):\n")
  print(aggregate(value ~ model + spec + case + block + eq + term + col, est, function(v) v[1]), row.names = FALSE)
}
validation_lib_check("Script 78c")
if (any(!cmp$pass)) stop("A comparison failed")
