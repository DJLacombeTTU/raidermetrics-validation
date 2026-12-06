# 07_simulate_pweights.R
#
# Simulated data for probability weights (PILOT_SPEC.md, Section 8): the
# simulated OLS data of script 00 plus a probability weight w.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/07_simulate_pweights.R
#
# Reads  validation/data/sim_ols.csv (exact doubles) and validation/data/sim_ols.dta
# Writes validation/data/sim_ols_pw.dta and validation/data/sim_ols_pw.csv, or
#        both in the folder named by RAIDERMETRICS_REF_DIR when it is set (a
#        rerun, which leaves the committed files untouched)
# Validation-only dependency: haven (not in DESCRIPTION).
#
# Design
#   y, x1, x2, f1 and cluster_id are those of sim_ols, unchanged, in the same
#   row order and in the same form as script 00 writes them.
#   w = 1 / pi, an inverse inclusion probability, with
#     pi = 0.1 + 0.8 * plogis(-x1 + 0.5 v),  v ~ N(0, 1),
#   so pi lies in (0.1, 0.9), w in (10/9, 10), and w rises with x1.
#   Seed 21261027. This is deliberate, not a typo of 20261027: it is script
#   00's seed plus 10^6. Script 00 uses 20261027 and script 04's replications
#   use 20261027 + r, r = 1 to 500 (20261028 to 20261527), so w is drawn from
#   a stream that none of them uses. Script 11 is to use 21261027 + r for the
#   weights of replication r, which stays clear of those seeds for the same
#   reason.

set.seed(21261027)

f1_levels <- c("Low income", "Middle income", "High income")

base <- read.csv("validation/data/sim_ols.csv")
n <- nrow(base)
stopifnot(n == 2000, identical(names(base), c("y", "x1", "x2", "f1", "cluster_id")))
f1_code <- match(base$f1, f1_levels)
stopifnot(!anyNA(f1_code))

# The CSV and the .dta of script 00 hold the same values
base_dta <- haven::read_dta("validation/data/sim_ols.dta")
stopifnot(
  identical(as.numeric(base_dta$y), base$y),
  identical(as.numeric(base_dta$x1), base$x1),
  identical(as.numeric(base_dta$x2), base$x2),
  identical(as.integer(base_dta$f1), f1_code),
  identical(as.integer(base_dta$cluster_id), base$cluster_id)
)

v <- rnorm(n)
p_incl <- 0.1 + 0.8 * plogis(-base$x1 + 0.5 * v)
w <- 1 / p_incl
stopifnot(all(is.finite(w)), all(w > 10 / 9), all(w < 10))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
dta_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_ols_pw.dta")
csv_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_ols_pw.csv")
dir.create(dirname(dta_path), showWarnings = FALSE, recursive = TRUE)

# Stata file: f1 numeric with value labels, as in script 00
dta <- data.frame(
  y = base$y,
  x1 = base$x1,
  x2 = base$x2,
  f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
  cluster_id = base$cluster_id,
  w = haven::labelled(w, label = "Probability weight")
)
haven::write_dta(dta, dta_path)

# CSV: f1 as label text, numbers at full precision
csv <- data.frame(
  y = sprintf("%.17g", base$y),
  x1 = sprintf("%.17g", base$x1),
  x2 = sprintf("%.17g", base$x2),
  f1 = f1_levels[f1_code],
  cluster_id = base$cluster_id,
  w = sprintf("%.17g", w)
)

# Write a CSV with LF line endings on every platform. On Windows, write.csv()
# to a file name writes CRLF, even when eol is set to a line feed, while
# .gitattributes stores CSVs with LF; a binary connection writes the bytes
# unchanged.
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}

write_csv_lf(csv, csv_path)

# Read both files back and confirm they hold exactly these values
back_dta <- haven::read_dta(dta_path)
back_csv <- read.csv(csv_path)
stopifnot(
  identical(as.numeric(back_dta$y), base$y),
  identical(as.numeric(back_dta$x1), base$x1),
  identical(as.numeric(back_dta$x2), base$x2),
  identical(as.integer(back_dta$f1), f1_code),
  identical(as.integer(back_dta$cluster_id), base$cluster_id),
  identical(as.numeric(back_dta$w), w),
  identical(unname(attr(back_dta$f1, "labels")), 1:3) || identical(unname(attr(back_dta$f1, "labels")), as.numeric(1:3)),
  identical(names(attr(back_dta$f1, "labels")), f1_levels),
  identical(back_csv[1:5], base),
  identical(back_csv$w, w)
)

cat("Wrote", dta_path, "and", csv_path, "\n")
cat("n:", n, "\n")
cat("w: min", format(min(w), digits = 6), " median", format(median(w), digits = 6),
    " mean", format(mean(w), digits = 6), " max", format(max(w), digits = 6), "\n")
cat("sum of w:", format(sum(w), digits = 10), "\n")
cat("cor(w, x1):", format(cor(w, base$x1), digits = 4), "\n")
cat("Kish effective sample size, sum(w)^2 / sum(w^2):", format(sum(w)^2 / sum(w^2), digits = 6), "\n")
cat("mean w by f1:\n")
print(round(tapply(w, factor(f1_levels[f1_code], levels = f1_levels), mean), 4))
