# 11_coverage_mc_pw.R
#
# Monte Carlo coverage with probability weights (PILOT_SPEC.md, Section 8).
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/11_coverage_mc_pw.R
#
# 500 replications. Replication r draws the data from the data-generating
# process of 00_simulate_data.R with seed 20261027 + r, exactly as
# 04_coverage_mc.R does, and then the weight from the design of
# 07_simulate_pweights.R with seed 21261027 + r. In each replication, every
# slope's 95% CI is computed for HC1 and CR1, with weights w, twice:
#   package    ols_fit(..., weights = "w") from this repository's R/ (loaded
#              with pkgload)
#   reference  lm(weights = w) plus sandwich, exactly as in
#              09_r_pweight_reference.R, sharing no code with the package
# and each CI is checked for covering the slope's true value.
#
# Decision rule (as in script 04): the package's coverage indicators must
# equal the reference's on every replication, SE type and slope. The coverage
# rates are reported for teaching and are not a pass/fail criterion.
#
# Writes  validation/output/11_coverage_mc_pw_indicators.csv  (one row per
#           replication, SE type and slope)
#         validation/output/11_coverage_mc_pw_summary.csv     (coverage rates)
#         (both in the folder named by RAIDERMETRICS_REF_DIR instead when it is
#         set: a rerun, which leaves the committed files untouched)
# Validation-only dependencies: sandwich, pkgload (not in DESCRIPTION).

n_reps <- 500
base_seed <- 20261027
weight_seed <- 21261027
level <- 0.95
true_slopes <- c(x1 = 0.5, x2 = -0.3, "Middle income" = 0.4, "High income" = 0.8)
se_types <- c("hc1", "cluster")
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (nzchar(refdir)) refdir else "validation/output"

suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

# The data-generating process of 00_simulate_data.R, copied line for line
# from 04_coverage_mc.R so the random draws come in the same order
simulate <- function(seed) {
  set.seed(seed)
  n <- 2000
  G <- 40
  min_size <- 10
  f1_levels <- c("Low income", "Middle income", "High income")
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
  data.frame(y = y, x1 = x1, x2 = x2, f1 = factor(f1_levels[f1_code], levels = f1_levels),
             cluster_id = cluster_id)
}

# The weight of 07_simulate_pweights.R, copied line for line. d is forced
# before seeding: called as add_weights(simulate(s), seed), a lazily evaluated
# d would run simulate(), and its set.seed(), after this set.seed().
add_weights <- function(d, seed) {
  force(d)
  set.seed(seed)
  v <- rnorm(nrow(d))
  p_incl <- 0.1 + 0.8 * plogis(-d$x1 + 0.5 * v)
  d$w <- 1 / p_incl
  d
}

# The copies must reproduce the committed weighted data exactly
committed <- read.csv("validation/data/sim_ols_pw.csv")
check <- add_weights(simulate(base_seed), weight_seed)
stopifnot(
  identical(check$y, committed$y), identical(check$x1, committed$x1), identical(check$x2, committed$x2),
  identical(as.character(check$f1), committed$f1), identical(check$cluster_id, committed$cluster_id),
  identical(check$w, committed$w)
)
cat("simulate(", base_seed, ") with weights from seed ", weight_seed,
    " reproduces validation/data/sim_ols_pw.csv exactly\n", sep = "")

# Package: CI bounds for the four slopes, from ols_fit()
package_ci <- function(d, se) {
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = se,
                 cluster = if (se == "cluster") "cluster_id", weights = "w", ciWidth = 100 * level)
  keys <- c("cov:x1", "cov:x2", raidermetrics:::term_key_fac("f1", "Middle income"),
            raidermetrics:::term_key_fac("f1", "High income"))
  cf <- fit$coefs[match(keys, fit$coefs$key), ]
  cbind(lower = cf$lower, upper = cf$upper)
}

# Reference: lm(weights = w) plus sandwich, as in 09_r_pweight_reference.R
reference_ci <- function(d, fit, se) {
  V <- switch(se,
    hc1 = sandwich::vcovHC(fit, type = "HC1"),
    cluster = sandwich::vcovCL(fit, cluster = ~cluster_id, type = "HC1", cadjust = TRUE)
  )
  b <- coef(fit)
  df <- if (se == "cluster") length(unique(d$cluster_id)) - 1 else nobs(fit) - length(b)
  terms <- c("x1", "x2", "f1Middle income", "f1High income")
  s <- sqrt(diag(V))[terms]
  crit <- qt(1 - (1 - level) / 2, df)
  cbind(lower = b[terms] - crit * s, upper = b[terms] + crit * s)
}

rows <- vector("list", n_reps)
started <- Sys.time()
for (r in seq_len(n_reps)) {
  d <- add_weights(simulate(base_seed + r), weight_seed + r)
  stopifnot(all(d$w > 0))
  fit <- lm(y ~ x1 + x2 + f1, data = d, weights = w)
  per_se <- lapply(se_types, function(se) {
    p <- package_ci(d, se)
    q <- reference_ci(d, fit, se)
    data.frame(
      replication = r, seed = base_seed + r, weight_seed = weight_seed + r, se_type = se,
      slope = names(true_slopes), true_value = unname(true_slopes),
      package_lower = p[, "lower"], package_upper = p[, "upper"],
      reference_lower = unname(q[, "lower"]), reference_upper = unname(q[, "upper"]),
      package_covers = p[, "lower"] <= true_slopes & true_slopes <= p[, "upper"],
      reference_covers = unname(q[, "lower"] <= true_slopes & true_slopes <= q[, "upper"])
    )
  })
  rows[[r]] <- do.call(rbind, per_se)
  if (r %% 100 == 0) cat("replication", r, "of", n_reps, "\n")
}
ind <- do.call(rbind, rows)
rownames(ind) <- NULL
cat("elapsed:", format(round(difftime(Sys.time(), started, units = "secs"))), "\n\n")

# Write a CSV with LF line endings on every platform. On Windows, write.csv()
# to a file name writes CRLF, even when eol is set to a line feed, while
# .gitattributes stores CSVs with LF; a binary connection writes the bytes
# unchanged.
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(out_dir, "11_coverage_mc_pw_indicators.csv"))

agree <- ind$package_covers == ind$reference_covers
max_bound_diff <- max(abs(c(ind$package_lower - ind$reference_lower, ind$package_upper - ind$reference_upper)))

summary <- do.call(rbind, lapply(split(ind, list(ind$se_type, ind$slope), drop = TRUE), function(x) {
  data.frame(se_type = x$se_type[1], slope = x$slope[1], replications = nrow(x),
             package_coverage = mean(x$package_covers), reference_coverage = mean(x$reference_covers),
             indicators_identical = all(x$package_covers == x$reference_covers))
}))
summary$se_type <- factor(summary$se_type, levels = se_types)
summary$slope <- factor(summary$slope, levels = names(true_slopes))
summary <- summary[order(summary$se_type, summary$slope), ]
summary$se_type <- as.character(summary$se_type)
summary$slope <- as.character(summary$slope)
rownames(summary) <- NULL
write_csv_lf(summary, file.path(out_dir, "11_coverage_mc_pw_summary.csv"))

print(summary, row.names = FALSE)
cat("\nIndicators compared:", length(agree), " identical:", sum(agree), "\n")
cat("Largest |package - reference| CI bound difference:", format(max_bound_diff, digits = 3), "\n")
cat("Wrote", file.path(out_dir, "11_coverage_mc_pw_indicators.csv"), "and", file.path(out_dir, "11_coverage_mc_pw_summary.csv"), "\n")
cat(if (all(agree)) "DECISION RULE: PASS (package and reference indicators identical on every replication)\n"
    else sprintf("DECISION RULE: FAIL (%d indicators differ)\n", sum(!agree)))
