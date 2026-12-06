# 80c_compare_count_terms.R
#
# Stata against R for Poisson and negative binomial regression with terms (INTERACTIONS_SPEC.md, Section 9.2, pipeline
# 80): every row of 80_stata_count_terms.do against 80b_r_count_terms.R, under CONVENTIONS 7's decision rule
# (terms_compare_lib.R).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/80c_compare_count_terms.R
#
# Reads   <refdir>/stata_terms_count.dta, <refdir>/r_terms_count.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/80c_compare_count_terms.csv (LF line endings), one row per
#         compared value; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output
# Reported, not judged: Stata's behavior rows (est_*: margins' estimability
# without noestimcheck, edge case T03; x_*: cross-checks).

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 80c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_terms_count.dta")))
r <- readRDS(file.path(refdir, "r_terms_count.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "80c_compare_count_terms.csv"))
tmc_summary(cmp, "Poisson and negative binomial regression with terms: Stata (80) against R (80b)")
xr <- s[grepl("^x_", s$block), ]
if (nrow(xr)) { cat("\nStata's cross-checks (reported):\n"); print(xr[, c("model", "case", "spec", "block", "term", "quantity", "value")], row.names = FALSE) }
est <- s[grepl("^est_", s$block), ]
if (nrow(est)) {
  cat("\nmargins' estimability without noestimcheck (reported):\n")
  print(aggregate(value ~ model + spec + case + block + eq + term + col, est, function(v) v[1]), row.names = FALSE)
}
validation_lib_check("Script 80c")
if (any(!cmp$pass)) stop("A comparison failed")
