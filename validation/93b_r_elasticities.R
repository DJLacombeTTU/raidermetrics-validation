# 93b_r_elasticities.R
#
# The R references for the general elasticities (DIAGNOSTICS_SPEC.md,
# Sections 6 and 11.2; pipeline 93): every family, model, case and block of
# 93_stata_elasticities.do, computed independently of the module and of
# Stata, by hand from Section 6.1's formulas: the fits of pipelines 75 to 84
# and the models of terms_r_lib.R (diag_r_lib.R's dg_each()); per row the
# prediction P and its derivative s in the base covariate through every
# column containing it (the model's dP and idx: the chain rule through ln
# and asinh, so that income's and wealth's elasticities are in their own
# units), then eyex = mean(x s / P), dyex = mean(x s), eydx = mean(s / P),
# weighted, or at the means (one row, 1.1.0's atmeans convention), with
# delta-method SEs from numDeriv's Richardson Jacobian. marginaleffects is not
# used for the judged values (92b's reasons).
# Run from the repository root with R 4.5.3, pinned (the multinomial jobs run
# through mc_parallel.R's mc_run()):
#   Rterm.exe --no-echo --no-restore --file=validation/93b_r_elasticities.R
#
# Reads   validation/data/sim_terms_<family>.dta (script 74a, committed)
# Writes  <refdir>/r_diag_elas.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference
#
# The multinomial probit's rows are 92d_r_mnprobit.R's; this script runs
# every other model.
# Blocks el_avg and el_means: term the covariate (x1, x2, income, wealth),
# col the kind (eyex, dyex, eydx), b and se; under first differences only
# dyex (V0-E). The bundled-data cases (spec bundled): every covariate of
# the README example.

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/limreg_r_lib.R")
source("validation/panel_r_lib.R")
source("validation/terms_r_lib.R")
source("validation/mc_parallel.R")
source("validation/diag_r_lib.R")
validation_lib_use("Script 93b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_elas.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

t0 <- Sys.time()
out <- rbind(dg_each(cb93, "Script 93b", mn_models = "mlogit"), dg_each_bundled(cb93b))
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out, target)
cat("wrote", target, ":", nrow(out), "rows;", format(round(difftime(Sys.time(), t0, units = "mins"), 1)), "\n")
validation_lib_check("Script 93b")
