# 90c_compare_panel_serial.R
#
# Stata against R for Panel Regression's test for serial correlation
# (DIAGNOSTICS_SPEC.md, Section 4.4; pipeline 90): every row of
# 90_stata_panel_serial.do against 90b_r_panel_serial.R, under CONVENTIONS
# 7's decision rule (terms_compare_lib.R, unchanged). xtserial's own F
# (x_xtserial) is reported against R's, not judged.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/90c_compare_panel_serial.R
#
# Reads   <refdir>/stata_diag_panel.dta, <refdir>/r_diag_panel.rds; <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/90c_compare_panel_serial.csv (LF line endings); <outdir>
#         the same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 90c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_panel.dta")))
r <- readRDS(file.path(refdir, "r_diag_panel.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "90c_compare_panel_serial.csv"))
tmc_summary(cmp, "Panel Regression's serial-correlation test: Stata (90) against R (90b)")
xs <- s[s$block == "x_xtserial", ]
rf <- r[r$quantity == "F", ]
mm <- merge(xs, rf, by = "spec", suffixes = c("_s", "_r"))
cat("\nxtserial's own F against R's (reported): largest relative difference",
    sprintf("%.2e", max(abs(mm$value_s - mm$value_r) / mm$value_r)), "over", nrow(mm), "specs\n")
validation_lib_check("Script 90c")
if (any(!cmp$pass)) stop("A comparison failed")
