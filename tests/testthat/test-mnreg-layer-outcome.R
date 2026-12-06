# test-mnreg-layer-outcome.R
#
# The outcome's category order in the multinomial layer (MULTINOMIAL_SPEC.md,
# recommendation 8, the O4 rule): jamovi sends an Integer variable as a factor
# whose levels are in stored order, with its codes as the "values" attribute;
# the layer puts a coded factor in code order (ordreg_layer_outcome()) before
# any subsetting, so the default base outcome is the smallest code. Each case
# is built as the engine sends it and checked against mnreg_fit() on the
# codes, with a negative control. Also: the categories_by_code Notice with the
# cases where it stays silent, and decision 5 (no categories_alphabetical
# Notice in this analysis: a nominal outcome has no natural order).

d <- read_sim_mn()

notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
# A factor as jamovi sends an Integer column: codes y, the levels in `stored`
# order, each labeled by `labels` (indexed by code), the codes as "values"
jmv_integer <- function(y, stored, labels = NULL) {
  lab <- if (is.null(labels)) as.character(stored) else labels[stored]
  f <- factor(lab[match(y, stored)], levels = lab)
  attr(f, "values") <- as.integer(stored)
  f
}
fit_on <- function(data, dep, base = NULL) {
  do.call(raidermetrics::mnreg, list(data = data, dep = dep, baseLevel = base, covs = c("x1", "x2"), factors = "f1"))
}
note_of <- function(table, key) Filter(function(n) identical(n$key, key), table$notes)[[1]]$note
ref <- fit_on(d, "mode_code")

test_that("an Integer outcome is in code order whatever its stored order, so its default base is the smallest code", {
  for (stored in list(4:1, c(3L, 1L, 4L, 2L), c(2L, 1L, 3L, 4L))) {
    dc <- d
    dc$yc <- jmv_integer(d$mode_code, stored)
    res <- fit_on(dc, "yc")
    expect_identical(res$coefs$asDF$est, ref$coefs$asDF$est)
    expect_identical(unique(res$coefs$asDF$outcome), c("2", "3", "4"))
    expect_identical(res$ame$asDF$outcome[1:4], as.character(1:4))
  }
  # Labeled codes, stored scrambled: the labels in code order, base Car (code 1)
  dc <- d
  dc$yl <- jmv_integer(d$mode_code, c(3L, 1L, 4L, 2L), mn_labels)
  res <- fit_on(dc, "yl")
  expect_identical(res$coefs$asDF$est, ref$coefs$asDF$est)
  expect_identical(unique(res$coefs$asDF$outcome), c("Bus", "Train", "Walk"))
  expect_match(note_of(res$coefs, "base"), "^Base outcome: Car \\(the default; choose another in Base outcome\\)\\.")
  # A chosen base among the labels still applies
  expect_identical(unique(fit_on(dc, "yl", "Walk")$coefs$asDF$outcome), c("Car", "Bus", "Train"))
})

test_that("negative control: the same factor without its codes keeps its stored order, and its base differs", {
  dc <- d
  dc$yl <- jmv_integer(d$mode_code, c(3L, 1L, 4L, 2L), mn_labels)
  attr(dc$yl, "values") <- NULL
  res <- fit_on(dc, "yl")
  expect_identical(unique(res$coefs$asDF$outcome), c("Car", "Walk", "Bus"))
  expect_false(identical(res$coefs$asDF$est, ref$coefs$asDF$est))
})

test_that("categories_by_code: when the stored order differs from the code order, and silent otherwise", {
  dc <- d
  dc$yc <- jmv_integer(d$mode_code, c(3L, 1L, 4L, 2L), mn_labels)
  expect_identical(notice_contents(fit_on(dc, "yc")), paste(
    "The categories of 'yc' are in the order of their numeric codes: Car, Bus, Train, Walk. Reordering its levels in the",
    "data setup does not change this order, so the default base outcome is Car; to use another, choose it in Base outcome."))
  dc$yo <- jmv_integer(d$mode_code, 1:4, mn_labels)
  expect_length(notice_contents(fit_on(dc, "yo")), 0)
  expect_length(notice_contents(fit_on(d, "mode")), 0)
  expect_length(notice_contents(ref), 0)
})

test_that("decision 5: no categories_alphabetical Notice; a text outcome in alphabetical order is used as listed", {
  dt <- d
  dt$mt <- factor(as.character(d$mode), levels = sort(mn_labels))
  res <- fit_on(dt, "mt")
  expect_length(notice_contents(res), 0)
  expect_identical(unique(res$coefs$asDF$outcome), c("Car", "Train", "Walk"))
  expect_match(note_of(res$coefs, "base"), "^Base outcome: Bus ")
  # The source has no such message
  src <- paste(readLines(testthat::test_path("..", "..", "R", "mnreg.b.R")), collapse = "\n")
  expect_false(grepl("alphabetical", src, fixed = TRUE))
})
