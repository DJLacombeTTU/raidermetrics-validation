# test-edge-diag-count.R
#
# 1.2.0's edge rows D01 to D20 (DIAGNOSTICS_SPEC.md, Section 13; phase V6) in
# Poisson and Negative Binomial Regression: each cell against
# tests/testthat/fixtures/edge_matrix_diag_expected.csv, by
# em_diag_column_test() (helper-edge-matrix.R). The rows run apart from the
# R3 and T rows, split across files so that none takes more than about five
# minutes serially.

for (id in c("poissonreg", "nbreg")) {
  local({
    id <- id
    test_that(paste("the edge rows D01 to D20:", id), em_diag_column_test(id))
  })
}
