# test-edge-terms-limreg.R
#
# 1.1.0's edge rows T01 to T28 (INTERACTIONS_SPEC.md, Section 12; phase X7) in
# Tobit, Truncated and Interval Regression: each cell against
# tests/testthat/fixtures/edge_matrix_terms_expected.csv, by
# em_terms_column_test() (helper-edge-matrix.R). The rows run apart from
# test-edge-matrix.R, split across files so that none takes more than about
# five minutes serially.

for (id in c("tobitreg", "truncatedreg", "intreg")) {
  local({
    id <- id
    test_that(paste("the edge rows T01 to T28:", id), em_terms_column_test(id, runs = 1:2))
  })
}
