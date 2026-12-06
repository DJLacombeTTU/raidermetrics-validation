# test-library-metadata.R
#
# The module's library metadata, as the owner set it for 1.2.1 (decisions J3
# to J5, 2026-11-26; DIAGNOSTICS_SPEC.md Section 16.11). The datasets listed
# in jamovi/0000.yaml are exactly the .omv files in data/. Each dataset's
# description is at most 141 characters, so that an entry of jamovi 2.7.41's
# Data Library list (a title and about two lines) does not run into the entry
# below it (J4). No dataset has tags: J5 was withdrawn (the owner's option
# A, 2026-11-26), because jamovi 2.7.41 draws the tag pills over the
# description. The module's description and version in 0000.yaml are
# DESCRIPTION's, the description compared after whitespace is normalized
# (J3). Headless and fast: it reads the two files only. It needs the yaml
# package, and skips without it.

library_meta <- function() {
  root <- testthat::test_path("..", "..")
  list(root = root,
       yaml = yaml::read_yaml(file.path(root, "jamovi", "0000.yaml")),
       desc = read.dcf(file.path(root, "DESCRIPTION"), fields = c("Version", "Description")))
}

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

test_that("every dataset in 0000.yaml is a file in data/, and every .omv in data/ has an entry", {
  skip_if_not_installed("yaml")
  m <- library_meta()
  sets <- m$yaml$datasets
  expect_gt(length(sets), 0)
  for (d in sets) expect_true(all(c("name", "path", "description") %in% names(d)), info = paste(names(d), collapse = ", "))
  paths <- vapply(sets, function(d) as.character(d$path), "")
  expect_false(anyDuplicated(paths) > 0, label = "a dataset path listed twice")
  missing <- paths[!file.exists(file.path(m$root, "data", paths))]
  expect(length(missing) == 0, paste("Listed in 0000.yaml but not in data/:", paste(missing, collapse = ", ")))
  omv <- list.files(file.path(m$root, "data"), pattern = "\\.omv$")
  unlisted <- setdiff(omv, paths)
  expect(length(unlisted) == 0, paste("In data/ but not in 0000.yaml's datasets:", paste(unlisted, collapse = ", ")))
})

test_that("every dataset description is 141 characters or fewer (J4)", {
  skip_if_not_installed("yaml")
  m <- library_meta()
  for (d in m$yaml$datasets) {
    expect_true(is.character(d$description) && length(d$description) == 1, info = d$path)
    n <- nchar(d$description, type = "chars")
    expect_gt(n, 0)
    expect(n <= 141, sprintf("%s: description has %d characters, more than 141", d$path, n))
  }
})

# jamovi 2.7.41 draws a dataset's tags as pills in the same grid row as its
# description, over the description's right end: in release step 1 of 1.2.1,
# with two or three tags per dataset, the pills hid 32 to 75 characters of
# every description (DIAGNOSTICS_SPEC.md Section 16.11, the Part 6
# measurements). So J5 was withdrawn. Revisit when minApp reaches a jamovi
# series that puts tags beside the title.
test_that("no dataset has tags (J5 withdrawn)", {
  skip_if_not_installed("yaml")
  m <- library_meta()
  for (d in m$yaml$datasets) expect_null(d$tags, label = paste0(d$path, "'s tags"))
})

test_that("DESCRIPTION's Description equals 0000.yaml's description (J3)", {
  skip_if_not_installed("yaml")
  m <- library_meta()
  expect_true(is.character(m$yaml$description) && length(m$yaml$description) == 1)
  expect_identical(squish(m$yaml$description), squish(unname(m$desc[1, "Description"])))
})

test_that("DESCRIPTION's Version equals 0000.yaml's version", {
  skip_if_not_installed("yaml")
  m <- library_meta()
  expect_identical(as.character(m$yaml$version), unname(m$desc[1, "Version"]))
})
