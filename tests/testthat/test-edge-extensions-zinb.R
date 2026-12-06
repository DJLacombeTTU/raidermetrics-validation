# test-edge-extensions-zinb.R
#
# 1.3.0's edge rows Y01 to Y07 (EXTENSIONS_SPEC.md, Section 8.3; phase Y6) in
# Negative Binomial Regression with zero inflation: each cell against
# tests/testthat/fixtures/edge_matrix_extensions_expected.csv, by
# em_ext_column_test() (helper-edge-matrix.R).

for (id in c("nbreg_zi")) {
  local({
    id <- id
    test_that(paste("the edge rows Y01 to Y07:", id), em_ext_column_test(id, runs = 1:2))
  })
}