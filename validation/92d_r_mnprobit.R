# 92d_r_mnprobit.R
#
# The multinomial probit's part of the R references for the plot grids
# (pipeline 92) and the general elasticities (pipeline 93): its five cases
# (oim, robust, cluster, pw_robust, pw_cluster) on the terms data, with
# 92b's and 93b's blocks (diag_r_lib.R's cb92 and cb93), split from 92b and
# 93b into a script of its own because its grids take about 38 minutes a
# case (V1, 2026-11-21; the owner's decision of that day: a split script
# when the probit's run projects at 6 hours or less). Its cases run as the
# replications of mc_parallel.R's mc_run(), each from its own data and fit,
# put back in their serial order, so the rows are byte-identical whatever
# the number of workers (RAIDERMETRICS_MC_WORKERS, or 8). The SEs use the
# analytic Jacobians of terms_r_lib.R (tm_mnp_jac_avg, tm_mnp_jac_cov) and of
# diag_r_lib.R's dg_item_el.
# Run from the repository root with R 4.5.3, pinned (CLAUDE.md, "Monte Carlo
# in parallel"):
#   Rterm.exe --no-echo --no-restore --file=validation/92d_r_mnprobit.R
#
# Reads   validation/data/sim_terms_multinomial.dta (script 74a, committed)
# Writes  <refdir>/r_diag_grids_mnp.rds (the grid blocks) and
#         <refdir>/r_diag_elas_mnp.rds (el_avg, el_means), data frames of
#         rows in the long form of terms_r_lib.R; <refdir> the folder named
#         by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; 92c and 93c read them with 92b's and 93b's

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/limreg_r_lib.R")
source("validation/panel_r_lib.R")
source("validation/terms_r_lib.R")
source("validation/mc_parallel.R")
source("validation/diag_r_lib.R")
validation_lib_use("Script 92d", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
tg <- file.path(refdir, "r_diag_grids_mnp.rds"); te <- file.path(refdir, "r_diag_elas_mnp.rds")
for (f in c(tg, te)) if (file.exists(f)) stop("A reference file exists; reference files are never overwritten: ", f)

cb92d <- function(ctx) { cb92(ctx); cb93(ctx) }
t0 <- Sys.time()
out <- dg_mn_run(cb92d, "Script 92d", "mprobit")
rownames(out) <- NULL
el <- grepl("^el_", out$block)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out[!el, ], tg)
saveRDS(out[el, ], te)
cat("wrote", tg, ":", sum(!el), "rows;", te, ":", sum(el), "rows;", format(round(difftime(Sys.time(), t0, units = "mins"), 1)), "\n")
validation_lib_check("Script 92d")
