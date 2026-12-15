# test-examples-pinned.R
#
# 1.5.1 (MANUAL_SPEC.md Section 35; the owner's decision 3 of 2026-12-12):
# the rule for computed values (R/tolerance.R) changes no result on the
# bundled data. Every worked example of the manual and every R usage line,
# 81 in all (helper-computed-data.R, cd_examples()), is run on its bundled
# data, and pinned to the release-1.5.0 build's results:
#   - every numeric cell (16,543), written as R10a's xplat_numbers.R writes
#     them (helper-computed-data.R, cd_cells());
#   - every structure line (8,964: each table's visibility and row count,
#     each cell's kind and the text cells, every note, footnote, Notice and
#     other element, the warnings; cd_signature()).
# How they are compared depends on the platform (the owner, P1 of 1.5.1,
# 2026-12-13):
#   - on Windows, by SHA-256: the cells' CSV has the hash of R10a's Windows
#     baseline (jamovi_dev/r10a_work/baseline/xplat_numbers_windows_local.csv),
#     and the structure lines the hash of the same lines from the
#     release-1.5.0 build, which P1 computed with these helpers;
#   - on other platforms, where the numbers differ in their last digits
#     (R10a, F2), every cell within a relative 1e-10 (with an absolute floor
#     of 1e-10 at 0) of fixtures/examples_pinned_cells.csv, its position and
#     kind (a number, NaN, NA, Inf or -Inf) exactly, and the structure lines
#     exactly as fixtures/examples_pinned_struct.txt holds them (written as
#     ASCII by pinned_escape()).
# The fixtures were written from this machine's run, and on Windows they are
# checked against the same two hashes, so they are the pinned results; the
# comparison other platforms use also runs on Windows, with a negative
# control of its tolerance.

pinned_cells_fixture <- function() {
  utils::read.csv(testthat::test_path("fixtures", "examples_pinned_cells.csv"),
                  colClasses = "character", na.strings = character(0), encoding = "UTF-8")
}
pinned_struct_fixture <- function() {
  pinned_unescape(readLines(testthat::test_path("fixtures", "examples_pinned_struct.txt"), encoding = "UTF-8"))
}

# The cells (as cd_cells() gives them) against the fixture's: the positions
# and kinds exactly, the numbers within a relative 1e-10 (absolute floor
# 1e-10). Returns the three verdicts, the largest scaled difference and the
# first cells outside the tolerance.
pinned_compare_cells <- function(cells, exp) {
  key <- c("analysis", "example", "table", "row", "column")
  got <- data.frame(lapply(cells[key], as.character), stringsAsFactors = FALSE)
  same_pos <- identical(dim(got), dim(exp[key])) && all(mapply(identical, got, exp[key]))
  special <- c("NaN", "NA", "Inf", "-Inf")
  a <- cells$value
  b <- exp$value
  same_kind <- length(a) == length(b) && identical(ifelse(a %in% special, a, "num"), ifelse(b %in% special, b, "num"))
  scaled <- numeric(0)
  if (same_pos && same_kind) {
    k <- !(b %in% special)
    x <- as.numeric(a[k])
    y <- as.numeric(b[k])
    scaled <- abs(x - y) / pmax(1, abs(y))
  }
  worst <- if (length(scaled)) max(scaled) else NA_real_
  off <- if (length(scaled)) which(is.na(scaled) | scaled > 1e-10) else integer(0)
  list(same_pos = same_pos, same_kind = same_kind, within = same_pos && same_kind && !length(off),
       worst = worst, first = head(paste(exp$example, exp$table, exp$row, exp$column)[!(b %in% special)][off], 5))
}

test_that("the 81 examples give release-1.5.0's numbers and structure, cell for cell", {
  jobs <- cd_examples()
  expect_length(jobs, 81)
  cells <- list()
  struct <- character(0)
  for (j in jobs) {
    warns <- character(0)
    res <- withCallingHandlers(tryCatch(j$run(), error = function(e) e),
                               warning = function(w) {
                                 warns <<- c(warns, conditionMessage(w))
                                 invokeRestart("muffleWarning")
                               })
    expect_false(inherits(res, "error"), label = j$id)
    if (inherits(res, "error")) next
    cells[[length(cells) + 1]] <- cd_cells(j$analysis, j$id, res)
    struct <- c(struct, cd_signature(res, warns)$struct)
  }
  cells <- do.call(rbind, cells)
  expect_identical(nrow(cells), 16543L)
  expect_length(struct, 8964)

  # the hashes of the cells' CSV and of the structure lines, as this file writes them
  sha_cells <- function(d) {
    f <- tempfile(fileext = ".csv")
    on.exit(unlink(f))
    utils::write.csv(d, f, row.names = FALSE, fileEncoding = "UTF-8")
    unname(tools::sha256sum(f))
  }
  sha_struct <- function(s) {
    g <- tempfile(fileext = ".txt")
    on.exit(unlink(g))
    con <- file(g, "wb")
    writeBin(charToRaw(enc2utf8(paste0(paste(s, collapse = "\n"), "\n"))), con)
    close(con)
    unname(tools::sha256sum(g))
  }
  pin_cells <- "5b43af7b7ed5848290c1d02dd6e2d6e19efb1670118e3460ccd9515382a6ab43"
  pin_struct <- "54caca56a48475eca40eaa3490aca9f381109e8e50c57edfdb98e930d960a62b"
  exp_cells <- pinned_cells_fixture()
  exp_struct <- pinned_struct_fixture()

  if (.Platform$OS.type == "windows") {
    expect_identical(sha_cells(cells), pin_cells)
    expect_identical(sha_struct(struct), pin_struct)
    # the fixtures are the pinned results
    exp_typed <- exp_cells
    exp_typed$row <- as.integer(exp_typed$row)
    expect_identical(sha_cells(exp_typed), pin_cells, label = "fixtures/examples_pinned_cells.csv")
    expect_identical(sha_struct(exp_struct), pin_struct, label = "fixtures/examples_pinned_struct.txt")
    # the tolerance of the other platforms' comparison: a cell moved by
    # 5e-11 of itself passes, one moved by 2e-10 does not
    i <- which(!(exp_cells$value %in% c("NaN", "NA", "Inf", "-Inf")) & abs(suppressWarnings(as.numeric(exp_cells$value))) > 1)[1]
    near <- cells
    near$value[i] <- sprintf("%.17g", as.numeric(near$value[i]) * (1 + 5e-11))
    far <- cells
    far$value[i] <- sprintf("%.17g", as.numeric(far$value[i]) * (1 + 2e-10))
    expect_true(pinned_compare_cells(near, exp_cells)$within, label = "a cell 5e-11 away")
    expect_false(pinned_compare_cells(far, exp_cells)$within, label = "a cell 2e-10 away")
  }

  # the comparison other platforms rely on
  cmp <- pinned_compare_cells(cells, exp_cells)
  expect_true(cmp$same_pos, label = "the numeric cells' positions")
  expect_true(cmp$same_kind, label = "the numeric cells' kinds")
  expect_true(cmp$within, label = paste0("every cell within a relative 1e-10 (largest ", format(cmp$worst, digits = 3),
                                         "; first outside: ", paste(cmp$first, collapse = "; "), ")"))
  expect_identical(struct, exp_struct, label = "the structure lines")
})
