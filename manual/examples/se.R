# examples/se.R: the worked examples of Chapter 17 (Standard errors and
# weights) (MANUAL_SPEC.md, Section 5). Each call is written once, here; the
# chapter sources this file, and the test suite runs the same calls
# (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated OLS data (data/sim_ols.omv): y on x1, x2 and f1 under each of
# Linear Regression's four standard errors (classical, hc1, hc3, cluster by
# cluster_id; hc3 is the screenshot se-choices), and with the probability
# weights w under the two that allow them (pw_hc1, pw_cluster).
# Simulated binary data (data/sim_binary.omv): the logit of ybin_f on x1, x2
# and f1 under Binary Regression's three standard errors (oim, robust,
# cluster by cluster_id), for the comparison across analyses.

example_se <- function(d_ols, d_bin) {
  ols <- function(...) rm_example("ols", d_ols, dep = "y", covs = c("x1", "x2"), factors = "f1", ...)
  bin <- function(...) rm_example("binreg", d_bin, dep = "ybin_f", eventLevel = NULL, covs = c("x1", "x2"),
                                  factors = "f1", ...)
  list(
    classical = ols(seType = "classical"),
    hc1 = ols(),
    hc3 = ols(seType = "hc3"),
    cluster = ols(seType = "cluster", cluster = "cluster_id"),
    pw_hc1 = ols(weights = "w"),
    pw_cluster = ols(seType = "cluster", cluster = "cluster_id", weights = "w"),
    bin_oim = bin(),
    bin_robust = bin(seType = "robust"),
    bin_cluster = bin(seType = "cluster", cluster = "cluster_id")
  )
}
