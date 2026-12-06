# 43_mc_fractional_probit.R
#
# Monte Carlo design B for the fractional regression analysis
# (FRACTIONAL_SPEC.md, Section 4, "Monte Carlo"): the fractional probit,
# clustered, with its weighted variant. It runs 42_coverage_mc_fractional.R's
# code with FR_MC_DESIGN = "B": the probit link, its true parameters, the
# seed blocks 40261027 + r (the replications), 40761027 + r (x3) and
# 40861027 + r (x4), and the output prefix 43_mc_fractional_probit; its
# outputs go where script 42's do (validation/output, or the folder named by
# RAIDERMETRICS_REF_DIR when it is set). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/43_mc_fractional_probit.R

FR_MC_DESIGN <- "B"
source("validation/42_coverage_mc_fractional.R")
