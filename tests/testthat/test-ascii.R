# test-ascii.R
#
# Every file under R/ and tests/ is plain ASCII: non-ASCII characters in test code
# are written as escapes or built with intToUtf8(), never typed literally.
# Editing tools have twice turned escapes into the literal characters, so
# this test fails on any byte above 0x7F and names the file and line.

# The files under `root` with a byte above 0x7F: file, count, first line
non_ascii_files <- function(root) {
  files <- list.files(root, recursive = TRUE, full.names = TRUE, all.files = TRUE, no.. = TRUE)
  out <- list()
  for (f in files) {
    bytes <- readBin(f, "raw", file.info(f)$size)
    bad <- which(as.integer(bytes) > 0x7F)
    if (length(bad) > 0) {
      line <- sum(bytes[seq_len(bad[1])] == as.raw(0x0A)) + 1
      out[[length(out) + 1]] <- data.frame(file = f, bytes = length(bad), first_line = line)
    }
  }
  if (length(out) == 0) data.frame(file = character(0), bytes = integer(0), first_line = numeric(0))
  else do.call(rbind, out)
}

test_that("the check finds a byte above 0x7F (negative control)", {
  dir <- tempfile("ascii")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  writeBin(charToRaw("plain\n"), file.path(dir, "ok.R"))
  # "x <- 'e-acute'" with the UTF-8 bytes C3 A9 on line 2
  writeBin(c(charToRaw("# line 1\nx <- '"), as.raw(c(0xC3, 0xA9)), charToRaw("'\n")), file.path(dir, "bad.R"))
  found <- non_ascii_files(dir)
  expect_identical(basename(found$file), "bad.R")
  expect_identical(found$bytes, 2L)
  expect_identical(found$first_line, 2)
})

test_that("every file under R/ is ASCII, the binary and ordered regression files included", {
  root <- normalizePath(testthat::test_path("..", "..", "R"), mustWork = TRUE)
  expect_true(all(file.exists(file.path(root, c("binreg_fit.R", "binreg_ml.R", "binreg_separation.R",
                                                 "binreg_margins.R", "binreg_stats.R", "ml_common.R",
                                                 "ordreg_fit.R", "ordreg_ml.R", "ordreg_outcome.R",
                                                 "ordreg_margins.R", "ordreg_tests.R")))))
  found <- non_ascii_files(root)
  expect(nrow(found) == 0, paste0(
    "Files under R/ with bytes above 0x7F:\n",
    paste(sprintf("  %s: %d byte(s), first on line %d", found$file, found$bytes, found$first_line), collapse = "\n")))
})

test_that("every file under tests/ is ASCII", {
  root <- normalizePath(testthat::test_path(".."), mustWork = TRUE)
  n_files <- length(list.files(root, recursive = TRUE, all.files = TRUE, no.. = TRUE))
  expect_gt(n_files, 10)
  found <- non_ascii_files(root)
  expect(nrow(found) == 0, paste0(
    "Files under tests/ with bytes above 0x7F (write such characters as escapes or with intToUtf8()):\n",
    paste(sprintf("  %s: %d byte(s), first on line %d", found$file, found$bytes, found$first_line), collapse = "\n")))
})
