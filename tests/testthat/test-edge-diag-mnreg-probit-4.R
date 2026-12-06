# test-edge-diag-mnreg-probit-4.R
#
# 1.2.0's edge rows D01 to D20 (DIAGNOSTICS_SPEC.md, Section 13; phase V6) in
# Multinomial Regression (probit), the rows D12 and D17: each cell against
# tests/testthat/fixtures/edge_matrix_diag_expected.csv, by
# em_diag_column_test() (helper-edge-matrix.R). The rows run apart from the
# R3 and T rows, split across files so that none takes more than about five
# minutes serially.

test_that("the edge rows D12, D17: mnreg_probit", em_diag_column_test("mnreg_probit", cases = c("D12", "D17")))
