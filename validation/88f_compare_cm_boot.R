# 88f_compare_cm_boot.R
#
# The bootstrap validation of the Tobit family's CM test (DIAGNOSTICS_SPEC.md,
# Section 11.3; pipeline 88f), with the bound fixed in the specification
# before any run and never widened after one:
#   - the statistic CM, Stata (88d) against R (88e), under CONVENTIONS 7's
#     decision rule (relative 1e-6);
#   - the p-value, R against Stata within Monte Carlo error: with B = 9,999
#     replicates on each side, x_R and x_S the replicates with CM* >= CM, and
#     p = (1 + x)/(B_ok + 1) on both sides (V1-D), the case passes when
#       |p_R - p_S| <= 3.29 sqrt(2 p~ (1 - p~) / B) + 1/B,
#     p~ = (x_R + x_S + 1)/(2 B + 2), 3.29 the two-sided 0.001 normal quantile;
#   - B_ok is reported (the refits that converged).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/88f_compare_cm_boot.R
#
# Reads   <refdir>/stata_diag_cmboot.dta, <refdir>/r_diag_cmboot.rds; <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/88f_compare_cm_boot.csv (LF line endings), one row per case;
#         <outdir> the same folder when RAIDERMETRICS_REF_DIR is set, otherwise
#         validation/output

source("validation/r_validation_lib.R")
validation_lib_use("Script 88f", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_diag_cmboot.dta")))
r <- readRDS(file.path(refdir, "r_diag_cmboot.rds"))
s <- s[s$block == "boot", ]
g <- function(d, sp, q) { v <- d$value[d$spec == sp & d$quantity == q]; stopifnot(length(v) == 1); v }
rows <- list()
for (sp in unique(r$spec)) {
  cmS <- g(s, sp, "cm"); cmR <- g(r, sp, "cm")
  BS <- g(s, sp, "B"); BR <- g(r, sp, "B"); stopifnot(BS == BR)
  okS <- g(s, sp, "B_ok"); okR <- g(r, sp, "B_ok")
  xS <- g(s, sp, "x"); xR <- g(r, sp, "x")
  pS <- (1 + xS) / (okS + 1); pR <- (1 + xR) / (okR + 1)
  pt <- (xR + xS + 1) / (2 * BR + 2)
  bound <- 3.29 * sqrt(2 * pt * (1 - pt) / BR) + 1 / BR
  cm_rel <- abs(cmS - cmR) / abs(cmR)
  rows[[length(rows) + 1]] <- data.frame(spec = sp, cm_stata = cmS, cm_r = cmR, cm_rel = cm_rel, cm_pass = cm_rel <= 1e-6,
                                         B = BR, ok_stata = okS, ok_r = okR, x_stata = xS, x_r = xR, p_stata = pS, p_r = pR,
                                         diff = abs(pR - pS), bound = bound, p_pass = abs(pR - pS) <= bound)
}
tab <- do.call(rbind, rows)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
con <- file(file.path(outdir, "88f_compare_cm_boot.csv"), open = "wb"); utils::write.csv(tab, con, row.names = FALSE); close(con)
cat("\n==== The CM bootstrap, R (88e) against Stata (88d), Section 11.3's bound:\n")
print(tab, row.names = FALSE, digits = 6)
validation_lib_check("Script 88f")
if (any(!tab$cm_pass) || any(!tab$p_pass)) stop("A comparison failed")
cat("all", nrow(tab), "cases pass\n")
