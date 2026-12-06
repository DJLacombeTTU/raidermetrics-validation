# 75c_compare_ols_terms.R
#
# Stata against R for Linear Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 75): every row of 75_stata_ols_terms.do against
# 75b_r_ols_terms.R, under CONVENTIONS 7's decision rule (terms_compare_lib.R).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/75c_compare_ols_terms.R
#
# Reads   <refdir>/stata_terms_ols.dta, <refdir>/r_terms_ols.rds; <refdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/75c_compare_ols_terms.csv (LF line endings), one row per
#         compared value; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output
# Reported, not judged: margins' estimability flags without noestimcheck
# (Stata's est_* rows, edge case T03); the MEM of x3 by lincom (x_mem_lincom),
# the exact value margins approximates by a numerical derivative.

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 75c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_terms_ols.dta")))
r <- readRDS(file.path(refdir, "r_terms_ols.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "75c_compare_ols_terms.csv"))
tmc_summary(cmp, "Linear Regression with terms: Stata (75) against R (75b)")
xl <- s[s$block == "x_mem_lincom", ]
if (nrow(xl)) {
  cat("\nthe MEM of x3: margins (numerical derivative) and lincom (exact) against R (reported):\n")
  for (i in seq_len(nrow(xl))) {
    k <- r$case == xl$case[i] & r$spec == xl$spec[i] & r$block == "mem" & r$term == "x3" & r$quantity == "b"
    km <- s$case == xl$case[i] & s$spec == xl$spec[i] & s$block == "mem" & s$term == "x3" & s$quantity == "b"
    cat(sprintf("  %-10s R %.15g; lincom rel diff %.2e; margins rel diff %.2e\n", xl$case[i], r$value[k],
                abs(xl$value[i] / r$value[k] - 1), abs(s$value[km] / r$value[k] - 1)))
  }
}
est <- s[grepl("^est_", s$block), ]
if (nrow(est)) {
  cat("\nmargins' estimability without noestimcheck (reported):\n")
  print(aggregate(value ~ spec + case + block + term + col, est, function(v) v[1]), row.names = FALSE)
}
validation_lib_check("Script 75c")
if (any(!cmp$pass)) stop("A comparison failed")
