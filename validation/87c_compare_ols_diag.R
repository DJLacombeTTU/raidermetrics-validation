# 87c_compare_ols_diag.R
#
# Stata against R for Linear Regression's diagnostics (DIAGNOSTICS_SPEC.md,
# Sections 3 and 5.5; pipeline 87): every row of 87_stata_ols_diag.do against
# 87b_r_ols_diag.R, under CONVENTIONS 7's decision rule (terms_compare_lib.R,
# unchanged). Stata's x_* blocks (the float-based estat values and swilk's
# own) and beh_* blocks (the commands Stata refuses) are reported, not judged.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/87c_compare_ols_diag.R
#
# Reads   <refdir>/stata_diag_ols.dta, <refdir>/r_diag_ols.rds; <refdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/87c_compare_ols_diag.csv (LF line endings), one row per
#         compared value; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 87c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_ols.dta")))
r <- readRDS(file.path(refdir, "r_diag_ols.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "87c_compare_ols_diag.csv"))
tmc_summary(cmp, "Linear Regression's diagnostics: Stata (87) against R (87b)")
# reported: Stata's float-based estat values and swilk's own, against the references
cat("\nStata's estat imtest, estat vif, estat ovtest and swilk against the double references (reported):\n")
pairs <- list(c("x_white", "white", "chi2"), c("x_reset", "reset", "F"), c("x_sw", "sw", "W"), c("x_sw", "sw", "p"))
for (pr in pairs) {
  a <- s[s$block == pr[1] & s$quantity == pr[3], ]
  if (!nrow(a)) next
  b <- r[r$block == pr[2] & r$quantity == pr[3], ]
  mm <- merge(a, b, by = c("case", "spec"), suffixes = c("_s", "_r"))
  cat(sprintf("  %-8s %-5s largest relative difference %.2e over %d values\n", pr[1], pr[3],
              max(abs(mm$value_s - mm$value_r) / pmax(abs(mm$value_r), 1e-300)), nrow(mm)))
}
beh <- s[grepl("^beh_", s$block), ]
if (nrow(beh)) { cat("\nreturn codes of the commands Stata refuses (reported):\n"); print(beh[c("spec", "case", "term", "value")], row.names = FALSE) }
validation_lib_check("Script 87c")
if (any(!cmp$pass)) stop("A comparison failed")
