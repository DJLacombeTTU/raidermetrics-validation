# 96c_compare_ordreg_vary_terms.R
#
# Stata against R for products and squares that vary across thresholds in the
# generalized ordered model (EXTENSIONS_SPEC.md, Section 7.1, pipeline 96): every row of
# 96_stata_ordreg_vary_terms.do against 96b_r_ordreg_vary_terms.R, under CONVENTIONS
# 7's decision rule (terms_compare_lib.R, unchanged).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/96c_compare_ordreg_vary_terms.R
#
# Reads   <refdir>/stata_ordreg_vary_terms.dta, <refdir>/r_ordreg_vary_terms.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/96c_compare_ordreg_vary_terms.csv (LF line endings), one row
#         per compared value; <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
# A test whose restricted fit has no maximum: Stata's tlr posts the refit's
# return code (quantity rc, r(430) "convergence not achieved"), and 96b,
# whose refit does not converge, posts quantity unavailable = 1.
# Both mean the test is unavailable (the module's term_test_unavailable,
# standing rule 9), so a nonzero rc row is read as unavailable = 1 before
# the comparison, which then requires the two sides to agree on every such
# test. Reported, not judged: Stata's behavior rows (est_*: margins'
# estimability without noestimcheck, none here; x_*: cross-checks, margins after ordgen and gologit2).

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 96c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_ordreg_vary_terms.dta")))
r <- readRDS(file.path(refdir, "r_ordreg_vary_terms.rds"))
rc <- s$quantity == "rc"
if (any(rc & s$value == 0)) stop("A Stata rc row with value 0")
s$quantity[rc] <- "unavailable"
s$value[rc] <- 1
judged <- !grepl("^(est_|beh_|x_)", s$block)
cat(sprintf("Tests unavailable (no maximum of the restricted fit): Stata %d, R %d; return codes in Stata's reported cross-checks: %d\n",
            sum(rc & judged), sum(r$quantity == "unavailable"), sum(rc & !judged)))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "96c_compare_ordreg_vary_terms.csv"))
tmc_summary(cmp, "varying terms in the generalized ordered model: Stata (96) against R (96b)")
xr <- s[grepl("^x_", s$block), ]
if (nrow(xr)) cat(sprintf("\nStata's cross-checks (reported): %d rows\n", nrow(xr)))
est <- s[grepl("^est_", s$block), ]
if (nrow(est)) {
  cat("\nmargins' estimability without noestimcheck (reported):\n")
  print(aggregate(value ~ model + spec + case + block + eq + term + col, est, function(v) v[1]), row.names = FALSE)
}
validation_lib_check("Script 96c")
if (any(!cmp$pass)) stop("A comparison failed")
