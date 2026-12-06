# test-reference-hashes.R
#
# Hard rule 1 (CLAUDE.md): the reference files are immutable. Every file in
# validation/reference/ is listed in validation/reference/SHA256SUMS with the
# SHA-256 of its committed blob (git show HEAD:<path>, at the commit that
# added it), and this test recomputes every hash from the working copy and
# fails on a mismatch, a listed file that is missing, or a file that is not
# listed. The reference files are binary (.dta, .rds) and .gitattributes
# marks validation/reference/** as -text, so Git never converts their line
# endings and the working copy's bytes are the blob's on every checkout. A new
# reference file is added to SHA256SUMS in the same commit.

test_that("every reference file matches its SHA-256 in SHA256SUMS", {
  dir <- dirname(validation_path("reference", "SHA256SUMS"))
  lines <- readLines(file.path(dir, "SHA256SUMS"), warn = FALSE)
  lines <- sub("\r$", "", lines)
  lines <- lines[nzchar(lines)]
  m <- regmatches(lines, regexec("^([0-9a-f]{64}) [ *](.+)$", lines))
  ok_format <- lengths(m) == 3
  expect(all(ok_format), paste("Lines of SHA256SUMS not in the form '<sha256>  <file>':",
                               paste(lines[!ok_format], collapse = "; ")))
  listed <- setNames(vapply(m[ok_format], `[`, "", 2), vapply(m[ok_format], `[`, "", 3))
  expect_false(anyDuplicated(names(listed)) > 0, label = "a file listed twice")

  on_disk <- setdiff(list.files(dir, all.files = TRUE, no.. = TRUE), "SHA256SUMS")
  missing <- setdiff(names(listed), on_disk)
  unlisted <- setdiff(on_disk, names(listed))
  expect(length(missing) == 0, paste("Listed in SHA256SUMS but missing:", paste(missing, collapse = ", ")))
  expect(length(unlisted) == 0, paste("Not listed in SHA256SUMS:", paste(unlisted, collapse = ", ")))

  present <- intersect(names(listed), on_disk)
  actual <- tools::sha256sum(file.path(dir, present))
  bad <- present[unname(actual) != listed[present]]
  expect(length(bad) == 0, paste("SHA-256 differs from SHA256SUMS:", paste(bad, collapse = ", ")))
  expect_gt(length(present), 130)
})

test_that("the hash check detects a changed, a missing and an unlisted file (negative control)", {
  dir <- tempfile("refs")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  writeBin(as.raw(1:10), file.path(dir, "a.rds"))
  writeBin(as.raw(11:20), file.path(dir, "b.rds"))
  sums <- tools::sha256sum(file.path(dir, c("a.rds", "b.rds")))
  # a changed byte
  writeBin(as.raw(c(1:9, 99)), file.path(dir, "a.rds"))
  expect_false(unname(tools::sha256sum(file.path(dir, "a.rds"))) == unname(sums[1]))
  # a missing file and an unlisted one
  file.remove(file.path(dir, "b.rds"))
  writeBin(as.raw(1), file.path(dir, "c.rds"))
  listed <- c("a.rds", "b.rds")
  expect_identical(setdiff(listed, list.files(dir)), "b.rds")
  expect_identical(setdiff(list.files(dir), listed), "c.rds")
})
