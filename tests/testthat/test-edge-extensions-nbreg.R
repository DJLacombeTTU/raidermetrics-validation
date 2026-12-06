# test-edge-extensions-nbreg.R
#
# 1.3.0's edge rows Y13 to Y20 (EXTENSIONS_SPEC.md, Section 8.3; phase Y6) in
# Negative Binomial Regression (the score test for zero inflation): each cell against
# tests/testthat/fixtures/edge_matrix_extensions_expected.csv, by
# em_ext_column_test() (helper-edge-matrix.R).

for (id in c("nbreg")) {
  local({
    id <- id
    test_that(paste("the edge rows Y13 to Y20:", id), em_ext_column_test(id, runs = 1:2))
  })
}