# testthat.R
#
# Standard testthat runner. During development run the suite from the
# repository root with testthat::test_local() (CLAUDE.md, Common commands).

library(testthat)
library(raidermetrics)

test_check("raidermetrics")
