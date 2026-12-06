# test-terms-invariance.R
#
# The first invariance layer of 1.1.0 (INTERACTIONS_SPEC.md, Sections 10 and
# 11; phase X3): with no declared terms and no transformations, the term
# engine's terms_design() (R/terms_engine.R) returns exactly what 1.0.0's
# prep_design() returns, which R/ols_design.R keeps unchanged as the
# reference, followed by `record`. Checked with identical() on every bundled
# data set (data/*.omv), read as jamovi passes it to an analysis, through
# syntax_omv() (helper-syntax-roundtrip.R), and for each data set its outcome
# with covariates only, factors only, both, neither (the intercept alone),
# weights, clusters, rows with missing values, a level absent, the reference
# level absent, and a level removed because it predicts the outcome perfectly
# (binreg's path, prep_subset() then `perfect`). The panel data sets include
# the household factor, 150 and 200 levels.
#
# identical() compares values, not bytes: it ignores R's GROWABLE flag, which
# 1.0.0's rbind() leaves on the columns of a long coefficient table and the
# engine's single data.frame() call does not (INTERACTIONS_SPEC.md, Section
# 10.5).

invariance_sets <- list(
  sim_binary = list(dep = "ybin", covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w"),
  sim_count = list(dep = "late_payments", covs = c("x1", "x2", "months_observed"), factors = "f1",
                   cluster = "cluster_id", weights = "w"),
  sim_fractional = list(dep = "stock_share", covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w"),
  sim_multinomial = list(dep = "mode", raw = TRUE, covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w"),
  sim_ols = list(dep = "y", covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w"),
  sim_ordinal = list(dep = "y_ord_f", raw = TRUE, covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w"),
  sim_panel = list(dep = "savings_pct", covs = c("income_k", "debt_ratio", "educ_yrs", "year"),
                   factors = c("employment", "region", "household"), cluster = "household", weights = "hh_weight"),
  sim_panel_unbal = list(dep = "savings_pct", covs = c("income_k", "debt_ratio", "educ_yrs", "year"),
                         factors = c("employment", "region", "household"), cluster = "household", weights = "hh_weight"),
  sim_tobit = list(dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w"),
  sim_truncated = list(dep = "assets_k", covs = c("x1", "x2"), factors = "f1", cluster = "cluster_id", weights = "w")
)

# One comparison: the engine's list is prep_design()'s, then `record`
invariance_check <- function(d, set, case, covs = set$covs, factors = set$factors, cluster = NULL, weights = NULL,
                             perfect_level = FALSE) {
  dep_type <- if (isTRUE(set$raw)) "raw" else "numeric"
  s <- prep_sample(d, set$dep, covs, factors, cluster, !is.null(cluster), weights, dep_type = dep_type)
  perfect <- list()
  if (perfect_level) {
    v <- factors[1]
    lev <- levels(s$xfac[[v]])[2]
    s <- prep_subset(s, s$xfac[[v]] != lev)
    perfect <- stats::setNames(list(lev), v)
  }
  p <- prep_design(s, d, perfect)
  q <- terms_design(s, d, perfect)
  expect_identical(names(q), c(names(p), "record"), info = case)
  q$record <- NULL
  expect_identical(q, p, info = case)
}

for (nm in names(invariance_sets)) {
  test_that(paste0("with no terms, the engine returns prep_design()'s value exactly: ", nm), {
    set <- invariance_sets[[nm]]
    d <- syntax_omv(testthat::test_path("..", ".."), nm)$data
    f1 <- set$factors[1]
    levs <- levels(d[[f1]])
    invariance_check(d, set, paste(nm, "covariates only"), factors = NULL)
    invariance_check(d, set, paste(nm, "factors only"), covs = NULL)
    invariance_check(d, set, paste(nm, "intercept only"), covs = NULL, factors = NULL)
    invariance_check(d, set, paste(nm, "covariates and factors"))
    invariance_check(d, set, paste(nm, "weights"), weights = set$weights)
    invariance_check(d, set, paste(nm, "clusters"), cluster = set$cluster)
    dm <- d
    dm[[set$covs[1]]][c(1, 5, 9)] <- NA
    dm[[f1]][c(2, 6)] <- NA
    invariance_check(dm, set, paste(nm, "missing values"), cluster = set$cluster, weights = set$weights)
    invariance_check(d[d[[f1]] != levs[2], , drop = FALSE], set, paste(nm, "a level absent"))
    invariance_check(d[d[[f1]] != levs[1], , drop = FALSE], set, paste(nm, "the reference level absent"))
    invariance_check(d, set, paste(nm, "a perfect level"), perfect_level = TRUE)
  })
}
