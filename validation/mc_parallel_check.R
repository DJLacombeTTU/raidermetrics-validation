# mc_parallel_check.R
#
# The check of validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in
# parallel"), not a pipeline step: script 04's design (the OLS pilot's
# coverage Monte Carlo, 500 replications) run through mc_run() with 1, 3 and
# 8 workers. Script 04's definitions (its constants, simulate(),
# package_ci(), reference_ci() and write_csv_lf()) are read from
# validation/04_coverage_mc.R itself, unchanged; the replication is script
# 04's loop body. Run from the repository root, pinned, with CLAUDE.md's
# Rterm command ("Common commands") and '--file=validation/mc_parallel_check.R'.
#
# Pass condition: the three indicator files are byte-identical. Also
# reported: whether they equal the committed
# validation/output/04_coverage_mc_indicators.csv, which script 04 wrote
# serially.
#
# Writes mc_parallel_check_w<workers>.csv to the folder named by
# RAIDERMETRICS_REF_DIR when it is set, otherwise to a temporary folder;
# nothing in the repository.
# Validation-only dependencies: sandwich and pkgload, from the R validation
# library.

source("validation/r_validation_lib.R")
source("validation/mc_parallel.R")
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("mc_parallel_check", c("sandwich", "pkgload"))
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}
setup()

defs <- c("n_reps", "base_seed", "level", "true_slopes", "se_types", "simulate", "package_ci", "reference_ci", "write_csv_lf")
for (e in parse("validation/04_coverage_mc.R"))
  if (is.call(e) && identical(e[[1]], as.name("<-")) && is.name(e[[2]]) && as.character(e[[2]]) %in% defs) eval(e, globalenv())
stopifnot(all(vapply(defs, exists, TRUE)), n_reps == 500)

# Script 04's loop body, for replication r
replication <- function(r) {
  d <- simulate(base_seed + r)
  fit <- lm(y ~ x1 + x2 + f1, data = d)
  per_se <- lapply(se_types, function(se) {
    p <- package_ci(d, se)
    q <- reference_ci(d, fit, se)
    data.frame(
      replication = r, seed = base_seed + r, se_type = se, slope = names(true_slopes),
      true_value = unname(true_slopes),
      package_lower = p[, "lower"], package_upper = p[, "upper"],
      reference_lower = unname(q[, "lower"]), reference_upper = unname(q[, "upper"]),
      package_covers = p[, "lower"] <= true_slopes & true_slopes <= p[, "upper"],
      reference_covers = unname(q[, "lower"] <= true_slopes & true_slopes <= q[, "upper"])
    )
  })
  list(indicators = do.call(rbind, per_se))
}

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else tempdir()
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
files <- character()
for (w in c(1, 3, 8)) {
  out <- mc_run(seq_len(n_reps), replication, seed = function(r) base_seed + r, setup = setup,
                export = c(defs, "replication"), workers = w, script = "mc_parallel_check")
  f <- file.path(outdir, sprintf("mc_parallel_check_w%d.csv", w))
  write_csv_lf(out$indicators, f)
  files[as.character(w)] <- f
}

bytes <- function(f) readBin(f, "raw", file.size(f))
committed <- "validation/output/04_coverage_mc_indicators.csv"
cat("\n", sprintf("%-40s %10s  %s\n", c(basename(files), committed), file.size(c(files, committed)),
                  tools::md5sum(c(files, committed))), sep = "")
same <- vapply(files[-1], function(f) identical(bytes(f), bytes(files[1])), TRUE)
cat("byte-identical to 1 worker: ", paste(sprintf("%s workers %s", names(files)[-1], same), collapse = ", "), "\n", sep = "")
cat("equal to the committed file (script 04, serial): ", identical(bytes(files[1]), bytes(committed)), "\n", sep = "")
validation_lib_check("mc_parallel_check")
if (!all(same)) stop("The indicator files differ with the number of workers")
cat("PASS: the indicator files are byte-identical with 1, 3 and 8 workers\n")
