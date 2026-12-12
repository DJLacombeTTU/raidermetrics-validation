# examples/ols.R: the worked examples of Chapter 2 (A first analysis) and
# Chapter 4 (Linear Regression) (MANUAL_SPEC.md, Section 5). Each call is
# written once, here; the chapters source this file, and the test suite runs
# run the same calls (tests/testthat/test-manual-examples.R, phase D5).
#
# Simulated OLS data (data/sim_ols.omv): y on x1, x2 and f1, with
#   hc1      every option at its default: robust (HC1) standard errors
#            (Chapter 2, and the first model of Chapter 4);
#   cluster  clustered (CR1) standard errors by cluster_id;
#   weights  probability weights w, with the default HC1.

example_ols <- function(data) list(
  hc1 = rm_example("ols", data, dep = "y", covs = c("x1", "x2"), factors = "f1"),
  cluster = rm_example("ols", data, dep = "y", covs = c("x1", "x2"), factors = "f1",
                       seType = "cluster", cluster = "cluster_id"),
  weights = rm_example("ols", data, dep = "y", covs = c("x1", "x2"), factors = "f1",
                       weights = "w")
)
