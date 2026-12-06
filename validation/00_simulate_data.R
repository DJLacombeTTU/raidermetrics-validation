# 00_simulate_data.R
#
# Simulated data for the OLS pilot (PILOT_SPEC.md, Section 3).
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/00_simulate_data.R
#
# Writes validation/data/sim_ols.dta and validation/data/sim_ols.csv, or both in
# the folder named by RAIDERMETRICS_REF_DIR when it is set (a rerun, which
# leaves the committed files untouched).
# Validation-only dependency: haven (not in DESCRIPTION).
#
# Design
#   n = 2,000 observations in G = 40 clusters of unequal size (at least 10 each).
#   x1  individual-level, standard normal.
#   x2  cluster-level component c_g plus individual noise, both N(0, 1).
#   f1  three-level factor: "Low income", "Middle income", "High income",
#       drawn independently of the clusters with probabilities 0.40, 0.35, 0.25.
#   u   a_g + e_i, cluster effect a_g ~ N(0, 0.5^2) and heteroskedastic
#       e_i ~ N(0, (0.5 + |x1|)^2), so the error variance rises with |x1|.
#   y = 1 + 0.5 x1 - 0.3 x2 + 0.4 Middle + 0.8 High + u.
#
# In the .dta, f1 is numeric with value labels 1 = Low income, 2 = Middle income,
# 3 = High income, so Stata's base level (the lowest value) is R's first level.
# In the .csv, f1 holds the label text. Numbers in the .csv are written with 17
# significant digits, so reading it back gives exactly the same doubles.

set.seed(20261027)

n <- 2000
G <- 40
min_size <- 10

f1_levels <- c("Low income", "Middle income", "High income")

# Unequal cluster sizes: 10 per cluster plus a multinomial share of the rest
size_weights <- rexp(G)
sizes <- min_size + as.vector(rmultinom(1, n - G * min_size, size_weights))
cluster_id <- rep(seq_len(G), times = sizes)

c_g <- rnorm(G)
a_g <- rnorm(G, sd = 0.5)

x1 <- rnorm(n)
x2 <- c_g[cluster_id] + rnorm(n)
f1_code <- sample(1:3, n, replace = TRUE, prob = c(0.40, 0.35, 0.25))
e <- rnorm(n, sd = 0.5 + abs(x1))
u <- a_g[cluster_id] + e

y <- 1 + 0.5 * x1 - 0.3 * x2 + 0.4 * (f1_code == 2) + 0.8 * (f1_code == 3) + u

stopifnot(length(cluster_id) == n, all(sizes >= min_size), length(unique(cluster_id)) == G)

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
dta_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_ols.dta")
csv_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_ols.csv")
dir.create(dirname(dta_path), showWarnings = FALSE, recursive = TRUE)

# Stata file: f1 numeric with value labels
dta <- data.frame(
  y = y,
  x1 = x1,
  x2 = x2,
  f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
  cluster_id = cluster_id
)
haven::write_dta(dta, dta_path)

# CSV: f1 as label text, numbers at full precision
csv <- data.frame(
  y = sprintf("%.17g", y),
  x1 = sprintf("%.17g", x1),
  x2 = sprintf("%.17g", x2),
  f1 = f1_levels[f1_code],
  cluster_id = cluster_id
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

# Read both files back and confirm they hold exactly the simulated values
back_dta <- haven::read_dta(dta_path)
back_csv <- read.csv(csv_path)
stopifnot(
  identical(as.numeric(back_dta$y), y),
  identical(as.numeric(back_dta$x1), x1),
  identical(as.numeric(back_dta$x2), x2),
  identical(as.integer(back_dta$f1), as.integer(f1_code)),
  identical(as.integer(back_dta$cluster_id), cluster_id),
  identical(unname(attr(back_dta$f1, "labels")), 1:3) || identical(unname(attr(back_dta$f1, "labels")), as.numeric(1:3)),
  identical(names(attr(back_dta$f1, "labels")), f1_levels),
  identical(back_csv$y, y),
  identical(back_csv$x1, x1),
  identical(back_csv$x2, x2),
  identical(back_csv$f1, f1_levels[f1_code]),
  identical(back_csv$cluster_id, cluster_id)
)

cat("Wrote", dta_path, "and", csv_path, "\n")
cat("n:", n, "\n")
cat("clusters:", length(unique(cluster_id)), "\n")
cat("cluster size: min", min(sizes), " max", max(sizes), "\n")
cat("mean x1:", format(mean(x1), digits = 6), "\n")
cat("mean x2:", format(mean(x2), digits = 6), "\n")
cat("f1 counts:\n")
print(table(factor(f1_levels[f1_code], levels = f1_levels)))
