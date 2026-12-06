# 89c_compare_binreg_diag.R
#
# Stata against R for Binary Regression's new tests (DIAGNOSTICS_SPEC.md,
# Sections 4.3, 4.6 and 5.6; pipeline 89): every row of
# 89_stata_binreg_diag.do against 89b_r_binreg_diag.R, under CONVENTIONS 7's
# decision rule (terms_compare_lib.R, unchanged). linktest's own t (x_link)
# is reported against R's, not judged.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/89c_compare_binreg_diag.R
#
# Reads   <refdir>/stata_diag_binreg.dta, <refdir>/r_diag_binreg.rds; <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/89c_compare_binreg_diag.csv (LF line endings); <outdir> the
#         same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 89c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_binreg.dta")))
r <- readRDS(file.path(refdir, "r_diag_binreg.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "89c_compare_binreg_diag.csv"))
tmc_summary(cmp, "Binary Regression's new tests: Stata (89) against R (89b)")
xl <- s[s$block == "x_link", ]
rl <- r[r$block == "link" & r$term == "_hatsq" & r$quantity == "stat", ]
mm <- merge(xl, rl, by = c("model", "case", "spec"), suffixes = c("_s", "_r"))
cat("\nlinktest's own t of _hatsq (the case's vce() typed) against R's (reported):\n")
print(data.frame(model = mm$model, case = mm$case, spec = mm$spec, linktest = mm$value_s, r = mm$value_r,
                 reldiff = abs(mm$value_s - mm$value_r) / abs(mm$value_r)), row.names = FALSE, digits = 6)
validation_lib_check("Script 89c")
if (any(!cmp$pass)) stop("A comparison failed")
