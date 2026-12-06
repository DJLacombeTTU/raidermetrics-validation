# test-action-guard.R
#
# 1.4.0, phase U4 (IMPROVEMENTS_SPEC.md, Sections 3.2, 6.3, 6.4 and 11.1):
# the Actions in plain R. OptionAction$perform() needs jamovi's session
# folder, which plain R does not have, so the layer's guard (dl_in_jamovi())
# skips it: with mpOpen = TRUE and epOpen = TRUE in every analysis, the call
# runs without an error, adds the INFO W18 for each plot drawn, gives every
# table of the run without them, and adds no results item named after an
# Action (perform() would add one). The syntax leaves an Action out while
# it is FALSE (D-1) and writes it while it is TRUE, as right after a click.

ag_data <- function(nm) syntax_omv(syntax_root(), nm)$data

ag_run <- function(an, data, opts) {
  o <- do.call(get(paste0(an, "Options"))$new, opts)
  a <- get(paste0(an, "Class"))$new(options = o, data = data)
  a$run()
  a
}

ag_notices <- function(a) unname(vapply(Filter(function(i) inherits(i, "Notice"), a$results$items), function(n) n$content, ""))

ag_w18 <- c(mp = "The plotted values open as a new data set only in jamovi. In R they are in the table of plotted values (mpTable = TRUE).",
            ep = "The plotted values open as a new data set only in jamovi. In R they are in the table of plotted values (epTable = TRUE).")

test_that("the guard: plain R is not jamovi", {
  a <- ag_run("ols", ag_data("sim_ols"), list(dep = "y", covs = "x1"))
  expect_false(raidermetrics:::dl_in_jamovi(a))
})

test_that("mpOpen and epOpen in plain R: no error, the INFO, every table as without them, no item added, in every analysis", {
  for (cs in syntax_cases_120()) {
    d <- ag_data(cs$data)
    for (v in cs$opts$factors) if (v %in% names(d)) d[[v]] <- as.factor(d[[v]])
    label <- paste(cs$analysis, cs$setting)
    a0 <- ag_run(cs$analysis, d, cs$opts)
    a1 <- ag_run(cs$analysis, d, c(cs$opts, list(mpOpen = TRUE, epOpen = TRUE)))
    expect_false(identical(a1$.__enclos_env__$private$.status, "error"), label = label)
    expect_identical(syntax_tables(a1$results), syntax_tables(a0$results), label = paste(label, "tables"))
    expect_false(any(c("mpOpen", "epOpen") %in% a1$results$itemNames), label = paste(label, "items"))
    n1 <- ag_notices(a1)
    expect_true(all(ag_w18 %in% n1), label = paste(label, "INFO"))
    expect_identical(setdiff(n1, ag_w18), ag_notices(a0), label = paste(label, "other Notices"))
    # the syntax right after a click names both Actions; without them, neither
    expect_match(a1$asSource(), "mpOpen = TRUE", fixed = TRUE, label = label)
    expect_match(a1$asSource(), "epOpen = TRUE", fixed = TRUE, label = label)
    expect_false(grepl("mpOpen|epOpen", a0$asSource()), label = label)
    expect_identical(a0$asSource(), ag_run(cs$analysis, d, c(cs$opts, list(mpOpen = FALSE, epOpen = FALSE)))$asSource(), label = label)
  }
})

test_that("no INFO when the plot is off or not drawn; the exported functions take the arguments", {
  d <- ag_data("sim_ols")
  a <- ag_run("ols", d, list(dep = "y", covs = c("x1", "x2"), mpOpen = TRUE, epOpen = TRUE))
  expect_false(any(ag_w18 %in% ag_notices(a)))
  # the margins plot without an axis variable: its own INFO only
  a <- ag_run("ols", d, list(dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpOpen = TRUE))
  expect_false(ag_w18[["mp"]] %in% ag_notices(a))
  expect_true("Choose a covariate for the margins plot's horizontal axis." %in% ag_notices(a))
  # the exported function (it returns the results)
  r <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", mpOpen = TRUE)
  expect_true(ag_w18[["mp"]] %in% unname(vapply(Filter(function(i) inherits(i, "Notice"), r$items), function(n) n$content, "")))
  for (an in c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg", "panelreg")) {
    f <- formals(get(an, envir = asNamespace("raidermetrics")))
    expect_identical(f$mpOpen, FALSE, label = an)
    expect_identical(f$epOpen, FALSE, label = an)
  }
})
