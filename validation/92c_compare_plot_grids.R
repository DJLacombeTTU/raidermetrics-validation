# 92c_compare_plot_grids.R
#
# Stata against R for the plot grids (DIAGNOSTICS_SPEC.md, Sections 5 and
# 11.2; pipeline 92): every row of 92_stata_plot_grids.do against
# 92b_r_plot_grids.R, under CONVENTIONS 7's decision rule (terms_compare_lib.R,
# unchanged), one family, model and case at a time (tmc_compare()'s row loop
# grows with the square of its rows). margins' own cross-checks (x_mp_x1,
# x_ep_x1_x2) are reported against R's mp_x1 and ep_x1_x2, not judged.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/92c_compare_plot_grids.R
#
# Reads   <refdir>/stata_diag_grids.dta, <refdir>/r_diag_grids.rds and
#         r_diag_grids_mnp.rds (92d, the multinomial probit); <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/92c_compare_plot_grids.csv (LF line endings); <outdir> the
#         same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 92c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_grids.dta")))
r <- rbind(readRDS(file.path(refdir, "r_diag_grids.rds")), readRDS(file.path(refdir, "r_diag_grids_mnp.rds")))
grp <- function(x) paste(x$family, x$model, x$case, sep = "|")
gs <- grp(s); gr <- grp(r)
groups <- union(unique(gr), unique(gs))
cmp <- do.call(rbind, lapply(groups, function(g) tmc_compare(s[gs == g, ], r[gr == g, ])))
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "92c_compare_plot_grids.csv"))
tmc_summary(cmp, "The plot grids: Stata (92) against R (92b)")
# margins' own, reported
for (b in c("mp_x1", "ep_x1_x2")) {
  xs <- s[s$block == paste0("x_", b), ]
  if (!nrow(xs)) next
  # spec in the key, as in 93c (the owner, 2026-11-22)
  k <- c("family", "model", "case", "spec", "eq", "term", "quantity")
  mm <- merge(xs[c(k, "value")], r[r$block == b, c(k, "value")], by = k, suffixes = c("_s", "_r"))
  rel <- abs(mm$value_s - mm$value_r) / pmax(abs(mm$value_r), 1e-300)
  cat(sprintf("\nmargins' own %s against R's (reported): %d values; largest relative difference %.2e (b %.2e, se %.2e)\n",
              b, nrow(mm), max(rel), max(rel[mm$quantity == "b"]), max(rel[mm$quantity == "se"])))
}
validation_lib_check("Script 92c")
if (any(!cmp$pass)) stop("A comparison failed")
