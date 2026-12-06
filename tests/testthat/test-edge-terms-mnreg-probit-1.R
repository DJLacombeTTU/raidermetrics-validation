# test-edge-terms-mnreg-probit-1.R
#
# 1.1.0's edge rows T01 to T28 (INTERACTIONS_SPEC.md, Section 12; phase X7) in
# Multinomial Regression (probit), the run at the default standard errors: each cell against
# tests/testthat/fixtures/edge_matrix_terms_expected.csv, by
# em_terms_column_test() (helper-edge-matrix.R). The rows run apart from
# test-edge-matrix.R, split across files so that none takes more than about
# five minutes serially.

for (id in c("mnreg_probit")) {
  local({
    id <- id
    test_that(paste("the edge rows T01 to T28:", id, "run 1"), em_terms_column_test(id, runs = 1))
  })
}
