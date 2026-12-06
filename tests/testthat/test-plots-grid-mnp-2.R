# test-plots-grid-mnp-2.R
#
# The grid engine (DIAGNOSTICS_SPEC.md, Sections 5.1 to 5.3; R/plot_grid.R)
# for the multinomial probit, every category a scale, against pipeline
# 92d's committed references (validation/92d_r_mnprobit.R and Stata's 92)
# under the decision rule: the cases pw_robust, pw_cluster. About 2 minutes a case (the
# probabilities by Gauss-Hermite quadrature at every grid point), so the
# five cases are split over two files, which the suite's workers run apart.

pl_case_args <- function(cs) list(seType = pl_se(cs), cluster = if (grepl("cluster", cs)) "cluster_id", weights = if (grepl("pw", cs)) "w")

test_that("the multinomial probit's grids against pipeline 92d: pw_robust, pw_cluster", {
  for (cs in c("pw_robust", "pw_cluster")) {
    d <- pl_terms_data("multinomial", "ymn", cs)
    a <- c(list(d, "ymn", pl_covs, pl_factors, modelTerms = pl_terms, transforms = pl_tr, link = "probit"), pl_case_args(cs))
    fit <- do.call(mnreg_fit, a)
    pc <- do.call(mnreg_plot_context, c(list(fit), a))
    pl_expect(pl_blocks(pc, paste0("out", seq_along(pc$scales)), levels(d$f1)), "multinomial", "mprobit", cs, "dg", paste("mprobit", cs))
  }
})
