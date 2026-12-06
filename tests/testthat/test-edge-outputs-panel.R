# test-edge-outputs-panel.R
#
# 1.4.0's edge rows P01 to P08, the group "outputs" (IMPROVEMENTS_SPEC.md,
# Section 11.2; phase U3): each cell of the columns below against
# tests/testthat/fixtures/edge_matrix_outputs_expected.csv, by
# em_outputs_column_test() (helper-edge-matrix.R).

for (id in c("panelreg_fe", "panelreg_pooled", "panelreg_re", "panelreg_be", "panelreg_fd")) {
  local({
    id <- id
    test_that(paste("the edge rows P01 to P08:", id), em_outputs_column_test(id))
  })
}