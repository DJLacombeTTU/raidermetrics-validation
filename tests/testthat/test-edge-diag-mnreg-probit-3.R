# test-edge-diag-mnreg-probit-3.R
#
# 1.2.0's edge rows D01 to D20 (DIAGNOSTICS_SPEC.md, Section 13; phase V6) in
# Multinomial Regression (probit), the rows D16a and D16b: each cell against
# tests/testthat/fixtures/edge_matrix_diag_expected.csv, by
# em_diag_column_test() (helper-edge-matrix.R). The rows run apart from the
# R3 and T rows, split across files so that none takes more than about five
# minutes serially.

test_that("the edge rows D16a, D16b: mnreg_probit", em_diag_column_test("mnreg_probit", cases = c("D16a", "D16b")))
