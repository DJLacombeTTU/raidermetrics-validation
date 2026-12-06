# 76c_compare_binreg_terms.R
#
# Stata against R for Binary Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 76): every row of 76_stata_binreg_terms.do against
# 76b_r_binreg_terms.R, under CONVENTIONS 7's decision rule
# (terms_compare_lib.R).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/76c_compare_binreg_terms.R
#
# Reads   <refdir>/stata_terms_binreg.dta, <refdir>/r_terms_binreg.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/76c_compare_binreg_terms.csv (LF line endings), one row per
#         compared value; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output
# Reported, not judged: margins' estimability flags without noestimcheck
# (Stata's est_* rows, edge case T03).

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 76c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_terms_binreg.dta")))
r <- readRDS(file.path(refdir, "r_terms_binreg.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "76c_compare_binreg_terms.csv"))
tmc_summary(cmp, "Binary Regression with terms: Stata (76) against R (76b)")
est <- s[grepl("^est_", s$block), ]
if (nrow(est)) {
  cat("\nmargins' estimability without noestimcheck (reported):\n")
  print(aggregate(value ~ model + spec + case + block + term + col, est, function(v) v[1]), row.names = FALSE)
}
validation_lib_check("Script 76c")
if (any(!cmp$pass)) stop("A comparison failed")
