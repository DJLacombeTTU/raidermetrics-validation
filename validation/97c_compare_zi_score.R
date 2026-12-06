# 97c_compare_zi_score.R
#
# Stata against R for the score test for zero inflation (EXTENSIONS_SPEC.md,
# Section 7.1, pipeline 97): every row of 97_stata_zi_score.do against
# 97b_r_zi_score.R, under CONVENTIONS 7's decision rule (terms_compare_lib.R,
# unchanged); then the two checks on zinbscore 1.0.2 (decision 13; D-10):
#   - S0's exact check, judged: the do-file's Mata evaluated at the estimates
#     of zinbscore's own nbreg fits (block x_exact, quantity mine) against
#     zinbscore's statistics (quantity zinbscore), under the decision rule;
#   - the agreement, reported, not judged: zinbscore's statistics (block
#     x_zb), whose nbreg fits are at Stata's default tolerances, against the
#     reference (blocks zs_nb2, zs_nb1 and fit), each relative difference
#     beside D-10's bound, 1e-4 (S0 measured up to 1.1e-5 on LM).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/97c_compare_zi_score.R
#
# Reads   <refdir>/stata_zi_score.dta, <refdir>/r_zi_score.rds; <refdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference
# Writes  <outdir>/97c_compare_zi_score.csv (LF line endings), one row per
#         compared value, and <outdir>/97c_zinbscore.csv, the exact check and
#         the agreement; <outdir> the same folder when RAIDERMETRICS_REF_DIR
#         is set, otherwise validation/output

source("validation/r_validation_lib.R")
source("validation/terms_compare_lib.R")
validation_lib_use("Script 97c", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
s <- as.data.frame(haven::read_dta(file.path(refdir, "stata_zi_score.dta")))
r <- readRDS(file.path(refdir, "r_zi_score.rds"))
cmp <- tmc_compare(s, r)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tmc_write(cmp, file.path(outdir, "97c_compare_zi_score.csv"))
tmc_summary(cmp, "the score test for zero inflation: Stata (97) against R (97b)")

# zinbscore: the exact check (judged) and the agreement (reported)
rule <- function(a, b, p = FALSE) if (abs(b) < 1e-6) abs(a - b) <= (if (p) 1e-10 else 1e-8) else abs(a - b) / abs(b) <= 1e-6
zb <- list()
for (sp in unique(s$spec)) {
  x <- s[s$spec == sp, ]
  ex <- x[x$block == "x_exact", ]
  for (tn in unique(ex$term)) {
    a <- ex$value[ex$term == tn & ex$quantity == "mine"]; b <- ex$value[ex$term == tn & ex$quantity == "zinbscore"]
    zb[[length(zb) + 1]] <- data.frame(spec = sp, check = "exact", item = tn, reference = a, zinbscore = b,
                                       rel = abs(b - a) / max(abs(a), 1e-300), pass = rule(b, a), stringsAsFactors = FALSE)
  }
  xz <- x[x$block == "x_zb", ]
  ref <- function(block, term, q) { v <- x$value[x$block == block & x$term == term & x$quantity == q]; if (length(v)) v else NA }
  pairs <- list(lm_mean = ref("zs_nb2", "all", "stat"), z_int_mean = ref("zs_nb2", "_cons", "z"), ll_mean = ref("fit", "", "ll_nb2"),
                lm_constant = ref("zs_nb1", "all", "stat"), z_int_constant = ref("zs_nb1", "_cons", "z"), ll_constant = ref("fit", "", "ll_nb1"))
  for (tn in names(pairs)) {
    b <- xz$value[xz$term == tn]
    if (!length(b) || is.na(pairs[[tn]])) next
    zb[[length(zb) + 1]] <- data.frame(spec = sp, check = "agreement", item = tn, reference = pairs[[tn]], zinbscore = b,
                                       rel = abs(b - pairs[[tn]]) / max(abs(pairs[[tn]]), 1e-300), pass = abs(b - pairs[[tn]]) / max(abs(pairs[[tn]]), 1e-300) <= 1e-4,
                                       stringsAsFactors = FALSE)
  }
  rc <- xz[xz$quantity == "rc", ]
  if (nrow(rc)) zb[[length(zb) + 1]] <- data.frame(spec = sp, check = "zinbscore rc", item = "rc", reference = NA, zinbscore = rc$value[1],
                                                   rel = NA, pass = NA, stringsAsFactors = FALSE)
}
zb <- do.call(rbind, zb)
tmc_write(zb, file.path(outdir, "97c_zinbscore.csv"))
ex <- zb[zb$check == "exact", ]
ag <- zb[zb$check == "agreement", ]
cat(sprintf("\nS0's exact check (judged): %d values, %d pass, largest relative difference %.3e\n", nrow(ex), sum(ex$pass), if (nrow(ex)) max(ex$rel) else NA))
cat(sprintf("zinbscore's agreement with the reference (reported; D-10's bound 1e-4): %d values, %d within, largest relative difference %.3e\n",
            nrow(ag), sum(ag$pass), if (nrow(ag)) max(ag$rel) else NA))
print(zb, row.names = FALSE)
validation_lib_check("Script 97c")
if (any(!cmp$pass)) stop("A comparison failed")
if (any(!ex$pass)) stop("S0's exact check failed")
