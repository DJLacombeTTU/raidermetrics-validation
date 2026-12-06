# 92b_r_plot_grids.R
#
# The R references for the plot grids (DIAGNOSTICS_SPEC.md, Sections 5.1 to
# 5.4 and 11.2; pipeline 92): every family, model, case and block of
# 92_stata_plot_grids.do, computed independently of the module and of Stata,
# by hand from the definitions: the fits of pipelines 75 to 84 and the
# models and margins of terms_r_lib.R (diag_r_lib.R's dg_each()), the
# predictive margins and effects in counterfactual states with every column
# containing the variable recomputed, delta-method SEs from the analytic
# Jacobians where terms_r_lib.R has them (the multinomial probit) and
# numDeriv's Richardson Jacobian otherwise; the count models' predicted
# shares from their probability functions. marginaleffects is not used for
# the judged values: 1.1.0 found its finite differences short of 1e-8
# (INTERACTIONS_SPEC.md, Section 9.5, item 1; 85b's precedent), and it has
# no generalized ordered model and no weighted multinomial probit.
# Run from the repository root with R 4.5.3, pinned (CLAUDE.md, "Monte Carlo
# in parallel": the multinomial jobs run through mc_parallel.R's mc_run()):
#   Rterm.exe --no-echo --no-restore --file=validation/92b_r_plot_grids.R
#
# Reads   validation/data/sim_terms_<family>.dta (script 74a, committed)
# Writes  <refdir>/r_diag_grids.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference
#
# The multinomial probit's rows are 92d_r_mnprobit.R's (about 38 minutes a
# case); this script runs every other model.
# Blocks as 92_stata_plot_grids.do's header lists them (grid, mod_x2, mp_x1,
# mpm_x1, mpf_x1, mpz_x1, mp_inc, ep_x1_x2, ep_x1_inc, ep_f1_x2, ep_x2_f1,
# cnt), b and se; under first differences only the ep_ blocks (V0-E). The
# bundled-data cases (spec bundled): grid, mp, mpm, ep and cnt.

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/limreg_r_lib.R")
source("validation/panel_r_lib.R")
source("validation/terms_r_lib.R")
source("validation/mc_parallel.R")
source("validation/diag_r_lib.R")
validation_lib_use("Script 92b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_grids.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

t0 <- Sys.time()
out <- rbind(dg_each(cb92, "Script 92b", mn_models = "mlogit"), dg_each_bundled(cb92b))
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out, target)
cat("wrote", target, ":", nrow(out), "rows;", format(round(difftime(Sys.time(), t0, units = "mins"), 1)), "\n")
validation_lib_check("Script 92b")
