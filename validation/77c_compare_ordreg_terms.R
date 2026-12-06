# 77c_compare_ordreg_terms.R
#
# Stata against R for Ordered Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 77): every row of 77_stata_ordreg_terms.do against
# 77b_r_ordreg_terms.R, under CONVENTIONS 7's decision rule
# (terms_compare_lib.R).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/77c_compare_ordreg_terms.R
#
# Reads   <refdir>/stata_terms_ordreg.dta, <refdir>/r_terms_ordreg.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/77c_compare_ordreg_terms.csv (LF line endings), one row per
#         compared value; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output
# Reported, not judged: margins' estimability flags without noestimcheck
# (est_*, edge case T03); SPost13's brant, detail (x_brant) against the
# Brant test by its formula (brant, judged); gologit2's autofit with a
# product (beh_gologit2, recorded for 1.3.0).

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 77c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_terms_ordreg.dta")))
r <- readRDS(file.path(refdir, "r_terms_ordreg.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "77c_compare_ordreg_terms.csv"))
tmc_summary(cmp, "Ordered Regression with terms: Stata (77) against R (77b)")
xb <- s[s$block == "x_brant", ]
if (nrow(xb)) {
  cat("\nSPost13's brant, detail against the Brant test by its formula (reported):\n")
  for (i in seq_len(nrow(xb))) {
    v <- r$value[r$block == "brant" & r$term == xb$term[i] & r$quantity == "stat"]
    cat(sprintf("  %-12s brant %.10f  formula (R) %.10f  rel diff %.2e\n", xb$term[i], xb$value[i], v, abs(xb$value[i] / v - 1)))
  }
}
bg <- s[s$block == "beh_gologit2", ]
if (nrow(bg)) { cat("\ngologit2 autofit with a product (recorded for 1.3.0):\n"); print(bg[, c("quantity", "value")], row.names = FALSE) }
est <- s[grepl("^est_", s$block), ]
if (nrow(est)) {
  cat("\nmargins' estimability without noestimcheck (reported):\n")
  print(aggregate(value ~ model + spec + case + block + eq + term + col, est, function(v) v[1]), row.names = FALSE)
}
validation_lib_check("Script 77c")
if (any(!cmp$pass)) stop("A comparison failed")
