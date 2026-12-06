# test-messages.R
#
# User-facing text in the jamovi layer does not mention Stata (owner
# decision, version 0.2): every string translated with .() in R/ols.b.R,
# R/binreg.b.R, R/ordreg.b.R, R/mnreg.b.R, R/fracreg.b.R, R/countreg_layer.R (the layer of
# R/poissonreg.b.R and R/nbreg.b.R), R/limreg_layer.R (the layer of R/tobitreg.b.R,
# R/truncatedreg.b.R and R/intreg.b.R), R/intreg.b.R, R/panelreg_layer.R (the layer of R/panelreg.b.R) and
# R/layer_common.R is checked, and the reworded HC3 Notice
# and F-test footnotes are checked exactly. Stata stays in PILOT_SPEC.md, code comments and the module
# description in jamovi/0000.yaml.

d <- read_sim()

# The string constants passed to .() in a file: calls whose function name is "."
translated_strings <- function(file) {
  pd <- utils::getParseData(parse(file, keep.source = TRUE))
  calls <- pd[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == ".", ]
  strings <- character(0)
  for (id in calls$parent) {
    call_id <- pd$parent[pd$id == id]
    kids <- pd[pd$parent == call_id, ]
    arg_ids <- kids$id[kids$token == "expr"]
    for (a in arg_ids) {
      s <- pd$text[pd$parent == a & pd$token == "STR_CONST"]
      strings <- c(strings, s)
    }
  }
  strings
}

test_that("no translated string in the jamovi layer mentions Stata", {
  files <- c("ols.b.R", "binreg.b.R", "ordreg.b.R", "mnreg.b.R", "fracreg.b.R", "countreg_layer.R", "limreg_layer.R",
             "intreg.b.R", "panelreg_layer.R", "layer_common.R")
  counts <- c()
  for (f in files) {
    file <- testthat::test_path("..", "..", "R", f)
    expect_true(file.exists(file), info = f)
    strings <- translated_strings(file)
    counts[f] <- length(strings)
    expect_identical(grep("Stata", strings, value = TRUE), character(0), info = f)
  }
  expect_gt(counts[["ols.b.R"]] + counts[["layer_common.R"]], 40)
  expect_gt(counts[["binreg.b.R"]], 40)
  expect_gt(counts[["ordreg.b.R"]], 70)
  expect_gt(counts[["mnreg.b.R"]], 70)
  expect_gt(counts[["fracreg.b.R"]], 40)
  expect_gt(counts[["countreg_layer.R"]], 80)
  expect_gt(counts[["limreg_layer.R"]], 120)
  expect_gt(counts[["panelreg_layer.R"]], 80)
})

notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))

test_that("the HC3 leverage-1 Notice and the robust F footnote use the reworded text", {
  # Edge case (a): a factor level with a single observation has leverage 1
  da <- d
  da$f1 <- factor(as.character(da$f1), levels = c(levels(d$f1), "Singleton"))
  da$f1[1] <- "Singleton"

  hc3 <- raidermetrics::ols(da, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc3")
  expect_true(paste(
    "The HC3 standard errors are blank because 1 observation(s) have leverage 1 (for example, the only observation in a factor level).",
    "HC3 divides each squared residual by (1 - leverage)^2, which is zero for those observations.",
    "Choose Robust (HC1) instead.") %in% notice_contents(hc3))

  hc1 <- raidermetrics::ols(da, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc1")
  expect_true("The F test is not available because the robust variance matrix is not of full rank." %in%
                table_notes(hc1$modelFit))
})

test_that("the Model Fit table says F is a Wald test under every SE type", {
  f_note <- paste("F is a Wald test of the slopes that uses the selected standard errors;",
                  "with Classical standard errors it equals the usual F test.")
  for (se in c("classical", "hc1", "hc3", "cluster")) {
    res <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = se,
                              cluster = if (se == "cluster") "cluster_id")
    expect_identical(table_notes(res$modelFit)[1], f_note)
  }
  # It depends on options only, so .init() on zero rows already sets it
  analysis <- olsClass$new(options = olsOptions$new(dep = "y", covs = c("x1", "x2"), factors = "f1"),
                           data = d[0, , drop = FALSE])
  analysis$init()
  expect_identical(table_notes(analysis$results$modelFit), f_note)
})

test_that("the SE-type footnote states the distribution and degrees of freedom for every SE type", {
  expected <- c(
    classical = "Classical standard errors, which assume homoskedastic errors. t tests use n - k degrees of freedom.",
    hc1 = paste("Heteroskedasticity-robust standard errors (HC1), with the small-sample adjustment n/(n - k).",
                "t tests use n - k degrees of freedom."),
    hc3 = paste("Heteroskedasticity-robust standard errors (HC3), with each squared residual divided by (1 - leverage)^2.",
                "t tests use n - k degrees of freedom."),
    cluster = paste("Cluster-robust standard errors (CR1) by cluster_id, with the adjustment G/(G - 1) x (n - 1)/(n - k).",
                    "t tests use G - 1 degrees of freedom."))
  for (se in names(expected)) {
    res <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = se,
                              cluster = if (se == "cluster") "cluster_id")
    expect_identical(table_notes(res$coefs)[1], expected[[se]])
  }
})

test_that("the clustered F footnote uses the reworded text", {
  # Edge case (d): 3 clusters and 4 slopes, so the clustered V has rank 2 of 5
  d3 <- d
  d3$g3 <- (d3$cluster_id %% 3) + 1
  res <- raidermetrics::ols(d3, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "g3")
  expect_true(paste(
    "The F test is not available: with 3 clusters the clustered variance matrix has rank 2,",
    "less than the 5 coefficients, so the slopes cannot be tested jointly.") %in% table_notes(res$modelFit))
})
