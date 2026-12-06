# test-edge-matrix-count.R
#
# The R3 edge-case matrix (RELEASE_1_0_PLAN.md, Section 4.1 and "R3 result") in
# Poisson and Negative Binomial Regression: edge_column_test() (helper-edge-matrix.R) against
# tests/testthat/fixtures/edge_matrix_expected.csv. test-edge-matrix.R ran
# every column in one file until X8 split it by column (X7-F6), with the
# same tests and expectations.

for (id in c("poissonreg", "nbreg")) {
  local({
    id <- id
    test_that(paste("the edge-case matrix:", id), edge_column_test(id))
  })
}
