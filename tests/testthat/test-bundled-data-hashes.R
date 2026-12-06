# test-bundled-data-hashes.R
#
# The bundled data files (data/, shipped in the .jmo as the Data Library) are
# the committed ones. Every file in data/ is listed in
# validation/bundled_data_SHA256SUMS with the SHA-256 of its committed blob
# (git show HEAD:<path>), kept like validation/reference/SHA256SUMS, and this
# test recomputes every hash from the working copy and fails on a mismatch, a
# listed file that is missing, or a file that is not listed. A rerun of a
# simulation script that writes over a bundled file (script 37 with
# RAIDERMETRICS_REF_DIR unset, for example) then fails here before a build can
# ship it. The list lives outside data/ because everything in data/ ships.
# .gitattributes marks data/** as -text, so the working copy's bytes are the
# blob's on every checkout. A changed or new bundled file is recorded in the
# list in the same commit.

test_that("every bundled data file matches its SHA-256 in bundled_data_SHA256SUMS", {
  root <- testthat::test_path("..", "..")
  lines <- readLines(validation_path("bundled_data_SHA256SUMS"), warn = FALSE)
  lines <- sub("\r$", "", lines)
  lines <- lines[nzchar(lines)]
  m <- regmatches(lines, regexec("^([0-9a-f]{64}) [ *](.+)$", lines))
  ok_format <- lengths(m) == 3
  expect(all(ok_format), paste("Lines of bundled_data_SHA256SUMS not in the form '<sha256>  <file>':",
                               paste(lines[!ok_format], collapse = "; ")))
  listed <- setNames(vapply(m[ok_format], `[`, "", 2), vapply(m[ok_format], `[`, "", 3))
  expect_false(anyDuplicated(names(listed)) > 0, label = "a file listed twice")

  on_disk <- file.path("data", list.files(file.path(root, "data"), all.files = TRUE, no.. = TRUE))
  missing <- setdiff(names(listed), on_disk)
  unlisted <- setdiff(on_disk, names(listed))
  expect(length(missing) == 0, paste("Listed in bundled_data_SHA256SUMS but missing:", paste(missing, collapse = ", ")))
  expect(length(unlisted) == 0, paste("Not listed in bundled_data_SHA256SUMS:", paste(unlisted, collapse = ", ")))

  present <- intersect(names(listed), on_disk)
  actual <- tools::sha256sum(file.path(root, present))
  bad <- present[unname(actual) != listed[present]]
  expect(length(bad) == 0, paste("SHA-256 differs from bundled_data_SHA256SUMS:", paste(bad, collapse = ", ")))
  expect_gte(length(present), 5)
})
