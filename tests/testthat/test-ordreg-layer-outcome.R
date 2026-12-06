# test-ordreg-layer-outcome.R
#
# The outcome's category order in the jamovi layer (O4, Stage A question
# 1(a)): jamovi sends an Integer variable as a factor whose levels are in
# stored order (import order, order of entry, or as reordered in Setup), with
# its codes as the "values" attribute (the engine's readdf.cpp); a Text
# variable carries no codes and is used in its listed order. The layer puts
# a coded factor in code order before any subsetting. Each case here is built
# as the engine sends it and checked against ordreg_fit() on the codes, with
# a negative control showing that the check would fail if the order were
# wrong. Also: the Notices categories_by_code and categories_alphabetical,
# each with the cases where it must stay silent, and the categories
# footnote.

d <- read_sim_ordinal()
labels5 <- c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")

notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))
# A factor as jamovi sends an Integer column: codes y, the levels in `stored`
# order (codes), each labeled by `labels` (indexed by code), with the codes
# as the "values" attribute
jmv_integer <- function(y, stored, labels = NULL) {
  lab <- if (is.null(labels)) as.character(stored) else labels[stored]
  f <- factor(lab[match(y, stored)], levels = lab)
  attr(f, "values") <- as.integer(stored)
  f
}
# ordreg() resolves its variable arguments as quosures, so the name is passed
# as a value through do.call()
fit_on <- function(data, dep) {
  do.call(raidermetrics::ordreg, list(data = data, dep = dep, covs = c("x1", "x2"), factors = "f1", vary = "x2"))
}
# The proportional odds model, for outcomes in an unnatural order (with x2
# varying their fits can have negative probabilities, a Notice of its own)
fit_po <- function(data, dep) do.call(raidermetrics::ordreg, list(data = data, dep = dep, covs = c("x1", "x2"), factors = "f1"))
same_estimates <- function(res, ref) {
  expect_identical(res$coefs$asDF$est, ref$coefs$asDF$est)
  expect_identical(res$thresholds$asDF$est, ref$thresholds$asDF$est)
}

ref <- fit_on(d, "y_ord")

test_that("an Integer outcome is ordered by its codes, whatever its stored order", {
  for (stored in list(5:1, c(3L, 1L, 5L, 2L, 4L), c(2L, 1L, 3L, 4L, 5L))) {
    dc <- d
    dc$yc <- jmv_integer(d$y_ord, stored)
    res <- fit_on(dc, "yc")
    same_estimates(res, ref)
    expect_identical(res$thresholds$asDF$threshold, c("1|2", "2|3", "3|4", "4|5"))
    expect_identical(res$ame$asDF$outcome[1:5], as.character(1:5))
  }
  # Labeled codes, stored scrambled: labels in code order
  dc <- d
  dc$yl <- jmv_integer(d$y_ord, c(4L, 2L, 5L, 1L, 3L), labels5)
  res <- fit_on(dc, "yl")
  same_estimates(res, ref)
  expect_identical(res$thresholds$asDF$threshold, paste(labels5[-5], labels5[-1], sep = "|"))
  # A gap in the codes (1, 2, 4, 5): ordered by value, spacing ignored
  y4 <- c(1, 2, 4, 4, 5)[d$y_ord]
  dg <- d
  dg$yg <- jmv_integer(y4, c(4L, 1L, 5L, 2L))
  dg$yn <- y4
  gap <- fit_on(dg, "yg")
  same_estimates(gap, fit_on(dg, "yn"))
  expect_identical(gap$thresholds$asDF$threshold, c("1|2", "2|4", "4|5"))
})

test_that("negative control: the same factor without its codes is fitted in its stored order, and differs", {
  dc <- d
  dc$yc <- jmv_integer(d$y_ord, c(3L, 1L, 5L, 2L, 4L))
  attr(dc$yc, "values") <- NULL
  res <- fit_on(dc, "yc")
  expect_identical(res$thresholds$asDF$threshold, c("3|1", "1|5", "5|2", "2|4"))
  expect_false(isTRUE(all.equal(res$coefs$asDF$est, ref$coefs$asDF$est)))
})

test_that("a Text outcome keeps its listed order, as reordered in Setup", {
  dt <- d
  order2 <- c("Disagree", "Strongly disagree", "Neutral", "Agree", "Strongly agree")
  dt$yt <- factor(as.character(d$y_ord_f), levels = order2)
  res <- fit_on(dt, "yt")
  fit <- ordreg_fit(dt, "yt", "x1", "f1", vary = "x2")
  expect_identical(res$coefs$asDF$est, fit$coefs$estimate)
  expect_identical(res$thresholds$asDF$threshold, paste(order2[-5], order2[-1], sep = "|"))
  expect_false(isTRUE(all.equal(res$coefs$asDF$est, ref$coefs$asDF$est)))
})

test_that("categories_by_code: when the stored order differs from the code order, and silent otherwise", {
  dc <- d
  dc$yc <- jmv_integer(d$y_ord, c(3L, 1L, 5L, 2L, 4L))
  expect_identical(notice_contents(fit_on(dc, "yc")), paste(
    "'yc' is ordered by its numeric codes, from lowest to highest: 1, 2, 3, 4, 5. Reordering its levels in the data",
    "setup does not change this; recode the values to change the order."))
  dc$yl <- jmv_integer(d$y_ord, 5:1, labels5)
  expect_identical(notice_contents(fit_on(dc, "yl")), paste0(
    "'yl' is ordered by its numeric codes, from lowest to highest: ", paste(labels5, collapse = ", "), ". Reordering its",
    " levels in the data setup does not change this; recode the values to change the order."))
  # Silent: stored in code order (as imported), with or without labels, and
  # labels that happen to be alphabetical (a coded factor is never checked
  # for alphabetical order)
  dc$yo <- jmv_integer(d$y_ord, 1:5)
  expect_identical(notice_contents(fit_on(dc, "yo")), character(0))
  dc$ya <- jmv_integer(d$y_ord, 1:5, c("a", "b", "c", "d", "e"))
  expect_identical(notice_contents(fit_on(dc, "ya")), character(0))
  # Silent: numeric outcomes, and Text outcomes
  expect_identical(notice_contents(ref), character(0))
})

test_that("categories_alphabetical: three or more Text levels in codepoint order, and silent otherwise", {
  dt <- d
  # A text column as imported: levels sorted alphabetically
  dt$yt <- factor(as.character(d$y_ord_f))
  alpha <- sort(labels5, method = "radix")
  expect_identical(levels(dt$yt), alpha)
  expect_identical(notice_contents(fit_po(dt, "yt")), paste0(
    "The categories of 'yt' are in alphabetical order, which is how text values are ordered when data are imported: ",
    paste(alpha, collapse = ", "), ". If that is not their natural order, reorder the levels in the variable's setup."))
  # Codepoint order, as Python's sort in jamovi's importer: "B" < "a" < "c"
  # fires; the locale order a, B, c does not
  y3 <- c("a", "B", "c")[pmin(d$y_ord, 3)]
  dt$cp <- factor(y3, levels = c("B", "a", "c"))
  expect_length(notice_contents(fit_po(dt, "cp")), 1)
  dt$loc <- factor(y3, levels = c("a", "B", "c"))
  expect_identical(notice_contents(fit_po(dt, "loc")), character(0))
  # Silent: the natural order (y_ord_f), and reordered levels
  expect_identical(notice_contents(fit_po(d, "y_ord_f")), character(0))
  dt$yr <- factor(as.character(d$y_ord_f), levels = rev(alpha))
  expect_identical(notice_contents(fit_po(dt, "yr")), character(0))
})

test_that("the categories footnote is on every fit, labels with | included", {
  dt <- d
  lab <- c("No|never", "Sometimes", "Yes|always")
  dt$yp <- factor(lab[pmin(d$y_ord, 3)], levels = lab)
  res <- fit_on(dt, "yp")
  expect_true("Categories of yp, from lowest to highest: No|never, Sometimes, Yes|always." %in% table_notes(res$thresholds))
  expect_identical(res$thresholds$asDF$threshold, c("No|never|Sometimes", "Sometimes|Yes|always"))
  expect_true("Categories of y_ord, from lowest to highest: 1, 2, 3, 4, 5." %in% table_notes(ref$thresholds))
})
