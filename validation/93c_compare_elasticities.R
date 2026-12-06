# 93c_compare_elasticities.R
#
# Stata against R for the general elasticities (DIAGNOSTICS_SPEC.md, Sections
# 6 and 11.2; pipeline 93): every row of 93_stata_elasticities.do against
# 93b_r_elasticities.R, under CONVENTIONS 7's decision rule
# (terms_compare_lib.R, unchanged), one family, model and case at a time.
# margins' own eyex(), dyex() and eydx() of x1 and x2 (x_el_avg) are reported
# against R's el_avg, not judged.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/93c_compare_elasticities.R
#
# Reads   <refdir>/stata_diag_elas.dta, <refdir>/r_diag_elas.rds and
#         r_diag_elas_mnp.rds (92d, the multinomial probit); <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/93c_compare_elasticities.csv (LF line endings); <outdir>
#         the same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 93c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_elas.dta")))
r <- rbind(readRDS(file.path(refdir, "r_diag_elas.rds")), readRDS(file.path(refdir, "r_diag_elas_mnp.rds")))
grp <- function(x) paste(x$family, x$model, x$case, sep = "|")
gs <- grp(s); gr <- grp(r)
groups <- union(unique(gr), unique(gs))
cmp <- do.call(rbind, lapply(groups, function(g) tmc_compare(s[gs == g, ], r[gr == g, ])))
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "93c_compare_elasticities.csv"))
tmc_summary(cmp, "The general elasticities: Stata (93) against R (93b)")
xs <- s[s$block == "x_el_avg", ]
if (nrow(xs)) {
  # spec in the key: Stata writes x_el_avg for the terms data only, and the
  # bundled cases share family, model and case (the owner, 2026-11-22)
  k <- c("family", "model", "case", "spec", "eq", "term", "col", "quantity")
  mm <- merge(xs[c(k, "value")], r[r$block == "el_avg", c(k, "value")], by = k, suffixes = c("_s", "_r"))
  rel <- abs(mm$value_s - mm$value_r) / pmax(abs(mm$value_r), 1e-300)
  cat(sprintf("\nmargins' own elasticities against R's (reported): %d values; largest relative difference %.2e (b %.2e, se %.2e)\n",
              nrow(mm), max(rel), max(rel[mm$quantity == "b"]), max(rel[mm$quantity == "se"])))
}
validation_lib_check("Script 93c")
if (any(!cmp$pass)) stop("A comparison failed")
