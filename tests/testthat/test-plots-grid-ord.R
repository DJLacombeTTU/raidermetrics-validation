# test-plots-grid-ord.R
#
# The grid engine (DIAGNOSTICS_SPEC.md, Sections 5.1 to 5.3; R/plot_grid.R)
# for Ordered Regression (logit, probit, the generalized ordered model with
# x1 in Vary) and Multinomial Regression (logit), every category a scale,
# against pipeline 92's committed references under the decision rule, in
# every SE and weight case and on the bundled data. The multinomial probit:
# test-plots-grid-mnp-1.R and -2.R. Split from test-plots-grid.R so the suite's workers
# share the run.

pl_case_args <- function(cs) list(seType = pl_se(cs), cluster = if (grepl("cluster", cs)) "cluster_id", weights = if (grepl("pw", cs)) "w")

test_that("Ordered Regression's grids against pipeline 92: logit, probit, the generalized model; every category and case", {
  for (model in c("ologit", "oprobit", "genlogit", "genprobit")) {
    link <- if (grepl("logit", model)) "logit" else "probit"
    gen <- startsWith(model, "gen")
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      d <- pl_terms_data("ordinal", "yord", cs)
      a <- c(list(d, "yord", if (gen) setdiff(pl_covs, "x1") else pl_covs, pl_factors), list(modelTerms = pl_terms, transforms = pl_tr,
             link = link), if (gen) list(vary = "x1"), pl_case_args(cs))
      fit <- do.call(ordreg_fit, a)
      pc <- do.call(ordreg_plot_context, c(list(fit), a))
      expect_identical(length(pc$scales), 4L)
      pl_expect(pl_blocks(pc, paste0("out", 1:4), levels(d$f1)), "ordinal", model, cs, "dg", paste(model, cs))
    }
  }
})

test_that("Multinomial Regression's grids against pipeline 92: logit, every category and case", {
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    d <- pl_terms_data("multinomial", "ymn", cs)
    a <- c(list(d, "ymn", pl_covs, pl_factors, modelTerms = pl_terms, transforms = pl_tr), pl_case_args(cs))
    fit <- do.call(mnreg_fit, a)
    pc <- do.call(mnreg_plot_context, c(list(fit), a))
    pl_expect(pl_blocks(pc, paste0("out", seq_along(pc$scales)), levels(d$f1)), "multinomial", "mlogit", cs, "dg", paste("mlogit", cs))
  }
})

test_that("the bundled Ordered and Multinomial cases against pipeline 92", {
  rd <- function(f) {
    d <- haven::read_dta(validation_path("data", paste0("sim_", f, ".dta")))
    labs <- sort(attr(d$f1, "labels"))
    d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
    as.data.frame(haven::zap_labels(d))
  }
  od <- rd("ordinal")
  fit <- ordreg_fit(od, "y_ord", c("x1", "x2"), "f1")
  pc <- ordreg_plot_context(fit, od, "y_ord", c("x1", "x2"), "f1")
  pl_expect(pl_blocks(pc, paste0("out", seq_along(pc$scales)), bundled = TRUE), "ordinal", "ologit", "oim", "bundled", "ologit bundled")
  md <- rd("multinomial")
  fit <- mnreg_fit(md, "mode_code", c("x1", "x2"), "f1")
  pc <- mnreg_plot_context(fit, md, "mode_code", c("x1", "x2"), "f1")
  pl_expect(pl_blocks(pc, paste0("out", seq_along(pc$scales)), bundled = TRUE), "multinomial", "mlogit", "oim", "bundled", "mlogit bundled")
})
