# test-diag-headless-2.R
#
# 1.2.0's jamovi layer (DIAGNOSTICS_SPEC.md, Sections 5 to 8; R/diag_layer.R),
# headless, part 2: the Notices word for word; every new item hidden with the
# new options at their defaults; clearWith (the display options clear
# nothing but the plot image whose flags they are: mpBand, mpRug and
# mpPanels the margins plot's, epBand the effect plot's, since V7b, V7-F1;
# the tables' checkboxes clear nothing, and nothing but its own options
# reruns the CM bootstrap); recomputation (a stored state is used; a flag
# change leaves no state behind, and the plot is computed again as a fresh
# run would be); .init() on zero rows
# with every new option on; incomplete option states (rule 8 from 1.1.0); the
# render functions TRUE from a state and FALSE without one. Part 1:
# test-diag-headless-1.R.

dh2_root <- function() normalizePath(file.path(testthat::test_path(), "..", ".."), winslash = "/")
dh2_cache <- new.env()
dh2_data <- function(nm) {
  if (is.null(dh2_cache[[nm]])) dh2_cache[[nm]] <- syntax_omv(dh2_root(), nm)$data
  dh2_cache[[nm]]
}
dh2_new <- function(an, data, ...) {
  opts <- do.call(get(paste0(an, "Options"))$new, list(...))
  get(paste0(an, "Class"))$new(options = opts, data = data)
}
dh2_run <- function(an, data, ...) {
  a <- dh2_new(an, data, ...)
  a$run()
  a
}
dh2_notices <- function(a) unname(vapply(Filter(function(it) inherits(it, "Notice"), a$results$items), function(n) n$content, character(1)))
dh2_clear <- function(item) unlist(item$.__enclos_env__$private$.clearWith)

# Each analysis's bundled model and its new items
dh2_cases <- function() {
  list(
    ols = list(data = "sim_ols", opts = list(dep = "y", covs = c("x1", "x2"), factors = "f1")),
    binreg = list(data = "sim_binary", opts = list(dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1")),
    ordreg = list(data = "sim_ordinal", opts = list(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1")),
    mnreg = list(data = "sim_multinomial", opts = list(dep = "mode", covs = c("x1", "x2"), factors = "f1")),
    fracreg = list(data = "sim_fractional", opts = list(dep = "stock_share", covs = c("x1", "x2"), factors = "f1")),
    poissonreg = list(data = "sim_count", opts = list(dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")),
    nbreg = list(data = "sim_count", opts = list(dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed")),
    tobitreg = list(data = "sim_tobit", opts = list(dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15)),
    truncatedreg = list(data = "sim_truncated", opts = list(dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lower = 250)),
    intreg = list(data = "sim_tobit", opts = list(lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1")),
    panelreg = list(data = "sim_panel", opts = list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
                                                    factors = "employment"))
  )
}
dh2_new_items <- c("genElas", "elXb", "elYstar", "elE", "elPr", "hetTests", "vifTable", "resetTable", "normTable", "qqPlot", "rocArea",
                   "hlTest", "hlGroupsTable", "rocPlot", "linkTest", "hetTest", "cmTest", "countsPlot", "marginsPlot", "mpTable",
                   "effectPlot", "epTable")
# Every new option on (those the analysis has), for .init() and the render
# functions
dh2_all_on <- function(an, a0) {
  o <- list(bpTest = TRUE, whiteTest = TRUE, vif = TRUE, reset = TRUE, normTests = TRUE, qqPlot = TRUE, rocArea = TRUE, hlTest = TRUE,
            hlTable = TRUE, rocPlot = TRUE, linkTest = TRUE, hetTest = TRUE, cmTest = TRUE, cmReps = 99, serialTest = TRUE, specTests = TRUE,
            countsPlot = TRUE, marginsPlot = TRUE, mpTable = TRUE, mpPanels = TRUE, mpRug = TRUE, effectPlot = TRUE, epTable = TRUE,
            eyex = TRUE, dyex = TRUE, eydx = TRUE, meXb = TRUE)
  names_ok <- names(formals(get(paste0(an, "Options"))$public_methods$initialize))
  o[names(o) %in% names_ok]
}

test_that("with every new option at its default, every new item is hidden, in all eleven analyses", {
  for (an in names(dh2_cases())) {
    cs <- dh2_cases()[[an]]
    a <- do.call(dh2_run, c(list(an, dh2_data(cs$data)), cs$opts))
    r <- a$results
    for (nm in intersect(dh2_new_items, r$itemNames)) expect_false(r[[nm]]$visible, info = paste(an, nm))
    expect_length(dh2_notices(a)[grepl("plot|elasticit|link test|Q-Q|ROC", dh2_notices(a), ignore.case = TRUE)], 0)
  }
})

test_that("clearWith: the display options clear only their plot's image; each item clears with its own options (Sections 4.2, 5.2, 5.3, 6.2)", {
  display <- c("ci", "mpRug", "mpPanels", "mpBand", "epBand", "mpTable", "epTable", "hlTable", "marginsPlot", "effectPlot", "qqPlot",
               "rocPlot", "countsPlot")
  # the plot images' own display flags (V7b, V7-F1): in the image's
  # clearWith, so a toggle redraws it; in no table's
  mp_flags <- c("mpBand", "mpRug", "mpPanels")
  ep_flags <- "epBand"
  # the statistic checkboxes and meType change 1.1.0's own tables, not the
  # new ones (the elasticities are computed for the statistic, as either
  # meType)
  stat_opts <- c("meXb", "meYstar", "meE", "mePr", "meType")
  for (an in names(dh2_cases())) {
    cs <- dh2_cases()[[an]]
    a <- do.call(dh2_new, c(list(an, dh2_data(cs$data)), cs$opts))
    a$init()
    r <- a$results
    for (nm in r$itemNames) {
      it <- r[[nm]]
      if (inherits(it, "Notice")) next
      own <- if (nm == "marginsPlot") mp_flags else if (nm == "effectPlot") ep_flags else character(0)
      expect_false(any(setdiff(display, own) %in% dh2_clear(it)), info = paste(an, nm))
      if (nm %in% dh2_new_items) expect_false(any(stat_opts %in% dh2_clear(it)), info = paste(an, nm))
    }
    has <- function(o) o[o %in% r$options$names]
    mp <- dh2_clear(r$marginsPlot)
    expect_true(all(c("mpVar", "mpAt", "mpRange", "mpMin", "mpMax", "ciWidth", "covs", "weights") %in% mp), info = an)
    expect_true(all(has(mp_flags) %in% mp), info = an)
    expect_identical(dh2_clear(r$mpTable), setdiff(mp, mp_flags))
    ep <- dh2_clear(r$effectPlot)
    expect_true(all(c("cmeFocal", "cmeModerator", "epRange", "epMin", "epMax", "ciWidth") %in% ep), info = an)
    expect_true(all(has(ep_flags) %in% ep), info = an)
    expect_identical(dh2_clear(r$epTable), setdiff(ep, ep_flags))
    expect_false(any(c("mpVar", "mpAt") %in% ep), info = an)
    if (an %in% c("tobitreg", "truncatedreg", "intreg")) {
      expect_true("mpStat" %in% mp)
      expect_true("epStat" %in% ep)
      for (nm in intersect(c("elXb", "elYstar", "elE", "elPr"), r$itemNames))
        expect_true(all(c("eyex", "dyex", "eydx", "elasAt", "ciWidth") %in% dh2_clear(r[[nm]])), info = paste(an, nm))
    } else {
      expect_true(all(c("eyex", "dyex", "eydx", "elasAt", "ciWidth") %in% dh2_clear(r$genElas)), info = an)
    }
    if ("cmTest" %in% r$itemNames) {
      cw <- dh2_clear(r$cmTest)
      expect_true(all(c("cmTest", "cmReps", "cmSeed", "seType", "weights") %in% cw), info = an)
      expect_false(any(c("ciWidth", grep("^(mp|ep|el|ey|dy)", r$options$names, value = TRUE)) %in% cw), info = an)
    }
    if ("linkTest" %in% r$itemNames) expect_true(all(c("linkTest", "seType", "weights") %in% dh2_clear(r$linkTest)), info = an)
  }
  # Panel Regression: Specification Tests gains serialTest
  a <- do.call(dh2_new, c(list("panelreg", dh2_data("sim_panel")), dh2_cases()$panelreg$opts))
  a$init()
  expect_true("serialTest" %in% dh2_clear(a$results$specTests))
})

test_that("recomputation: a stored CM bootstrap is used; a plot's display flag change leaves no state behind, and the plot is computed again", {
  tb <- dh2_data("sim_tobit")
  opts <- list(dep = "contrib_pct", covs = c("x1", "x2"), upperOn = TRUE, upper = 15, cmTest = TRUE)
  a <- do.call(dh2_new, c(list("tobitreg", tb), opts, list(mpRug = TRUE)))
  a$init()
  stored <- list(stat = 1.5, B = 499L, B_ok = 499L, failures = 0L, exceed = 10L, p = 0.022, seed = 12345L, notes = list())
  a$results$cmTest$setState(stored)
  testthat::local_mocked_bindings(limreg_diag_cm = function(...) stop("the bootstrap was rerun"))
  a$run()
  expect_identical(a$results$cmTest$getCell(rowKey = "cm", "cm")$value, 1.5)
  expect_identical(a$results$cmTest$getCell(rowKey = "cm", "p")$value, 0.022)
  # the plots (V7b, V7-F1): jamovi restores an image's state and file path
  # from the previous results through Image$fromProtoBuf(), unless a changed
  # option is in its clearWith; with the path restored, jmvcore never draws
  # the image again. The previous results are given here as the two fields
  # fromProtoBuf() reads (the state, gzip of an RDS; the image's path),
  # since RProtoBuf is not installed. A display flag's change leaves no
  # state and no path behind, so .run() computes the plot again, equal to a
  # fresh run with the same options; another option's change (not in
  # clearWith) keeps both, and no flag is rewritten in a stored state.
  pb_of <- function(state, path = "res/plot.png") {
    con <- rawConnection(raw(0), "w")
    saveRDS(state, con)
    bytes <- rawConnectionValue(con)
    close(con)
    list(state = memCompress(bytes, type = "gzip"), image = list(path = path))
  }
  d <- dh2_data("sim_ols")
  base <- list(dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", effectPlot = TRUE, cmeFocal = "x1", cmeModerator = "x2")
  b1 <- do.call(dh2_run, c(list("ols", d), base))
  st1 <- b1$results$marginsPlot$state
  se1 <- b1$results$effectPlot$state
  expect_false(st1$rug)
  expect_true(se1$band)
  for (case in list(list(img = "marginsPlot", opts = list(mpRug = TRUE), st = st1),
                    list(img = "marginsPlot", opts = list(mpBand = FALSE), st = st1),
                    list(img = "effectPlot", opts = list(epBand = FALSE), st = se1))) {
    changed <- names(case$opts)
    b2 <- do.call(dh2_new, c(list("ols", d), base, case$opts))
    b2$init()
    b2$results[[case$img]]$fromProtoBuf(pb_of(case$st), oChanges = changed, vChanges = character(0))
    expect_null(b2$results[[case$img]]$state, info = changed)
    expect_null(b2$results[[case$img]]$filePath, info = changed)
    b2$run()
    fresh <- do.call(dh2_run, c(list("ols", d), base, case$opts))
    expect_identical(b2$results[[case$img]]$state, fresh$results[[case$img]]$state, info = changed)
    expect_false(identical(b2$results[[case$img]]$state, case$st), info = changed)
  }
  # an option not in the image's clearWith (the plotted-values table):
  # the state and the path are kept, the values not computed again
  b3 <- do.call(dh2_new, c(list("ols", d), base, list(mpTable = TRUE)))
  b3$init()
  b3$results$marginsPlot$fromProtoBuf(pb_of(st1), oChanges = "mpTable", vChanges = character(0))
  expect_identical(b3$results$marginsPlot$state, st1)
  expect_identical(b3$results$marginsPlot$filePath, "res/plot.png")
  testthat::local_mocked_bindings(plot_margins_data = function(...) stop("the grid was recomputed"))
  b3$run()
  expect_identical(b3$results$marginsPlot$state, st1)
  # no flag is rewritten in a stored state: a state whose flag differs from
  # the options (which jamovi no longer restores) is returned as it is
  b4 <- do.call(dh2_new, c(list("ols", d), base, list(mpRug = TRUE)))
  b4$init()
  b4$results$marginsPlot$setState(st1)
  b4$run()
  expect_identical(b4$results$marginsPlot$state, st1)
})

test_that("the Notices of 1.2.0, word for word", {
  o <- dh2_data("sim_ordinal")
  a <- dh2_run("ordreg", o, dep = "y_ord_f", covs = c("x1", "x2"), vary = "x2", linkTest = TRUE)
  expect_true("The link test is not available when coefficients vary across thresholds: the model has no single linear predictor." %in% dh2_notices(a))
  expect_false(a$results$linkTest$visible)
  cn <- dh2_data("sim_count")
  a <- dh2_run("poissonreg", cn, dep = "late_payments_zi", covs = c("x1", "x2"), exposure = "months_observed", zeroInflated = TRUE,
               inflCovs = "x2", linkTest = TRUE)
  expect_true("The link test is not available with zero inflation: the model has two equations, not a single linear predictor." %in% dh2_notices(a))
  d <- dh2_data("sim_ols")
  a <- dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", marginsPlot = TRUE)
  expect_true("Choose a covariate for the margins plot's horizontal axis." %in% dh2_notices(a))
  expect_false(a$results$marginsPlot$visible)
  a <- dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", marginsPlot = TRUE, mpVar = "x1", mpLines = "x1")
  expect_true(paste("The margins plot needs a covariate of the model on the horizontal axis, and in Lines by a factor or another covariate",
                    "of the model, or nothing.") %in% dh2_notices(a))
  a <- dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", marginsPlot = TRUE, mpVar = "f1")
  expect_false(a$results$marginsPlot$visible)
  a <- dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), effectPlot = TRUE)
  expect_true(paste("The effect plot needs a focal variable and a moderator from the model, different from each other: choose them under",
                    "Marginal Effects.") %in% dh2_notices(a))
  a <- dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), effectPlot = TRUE, cmeFocal = "x1", cmeModerator = "x1")
  expect_false(a$results$effectPlot$visible)
  # line values that cannot be read reject the analysis, as 1.1.0's
  # moderator values do
  msg <- tryCatch({
    dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), factors = "f1", marginsPlot = TRUE, mpVar = "x1", mpLines = "x2", mpLineValues = "1 two")
    NA_character_
  }, error = function(e) conditionMessage(e))
  expect_identical(msg, paste("Under Plots, the line values must be numbers, but 'two' is not one. Enter numbers separated by commas or",
                              "spaces, or leave the box empty for the defaults."))
  a <- dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", mpRange = "custom", mpMin = -10, mpMax = 10)
  rg <- range(d$x1)
  expect_true(sprintf("The range -10 to 10 extends beyond the observed values of x1 (%s to %s). The curve there extrapolates beyond the data.",
                      tl_num(rg[1]), tl_num(rg[2])) %in% dh2_notices(a))
  pn <- dh2_data("sim_panel")
  a <- dh2_run("panelreg", pn, dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"), estimator = "fd",
               marginsPlot = TRUE, mpVar = "income_k")
  expect_true(paste("Taking first differences removes the levels, so there is no predicted level and the margins plot is not drawn. The",
                    "effect plot does not depend on the level and is drawn.") %in% dh2_notices(a))
  tb <- dh2_data("sim_tobit")
  a <- dh2_run("intreg", tb, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1",
               mpStat = "ystar")
  expect_true("Tick Lower limit, Upper limit or both under Marginal Effects to see the effects on E(y), E(y | a < y < b) and Pr(a < y < b)." %in%
                dh2_notices(a))
  expect_false(a$results$marginsPlot$visible)
  # one Notice, not two, when a statistic that needs the limits is also ticked
  a <- dh2_run("intreg", tb, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), meE = TRUE, marginsPlot = TRUE,
               mpVar = "x1", mpStat = "e")
  expect_identical(sum(startsWith(dh2_notices(a), "Tick Lower limit")), 1L)
  a <- dh2_run("tobitreg", tb, dep = "contrib_pct", covs = c("x1", "x2"), upperOn = TRUE, upper = 15, eyex = TRUE)
  expect_true("Elasticities are computed for the statistics ticked under Marginal Effects. Tick at least one to see them." %in% dh2_notices(a))
  dl <- d[d$y > 0, ]
  a <- dh2_run("ols", dl, dep = "y", covs = "x1", depTransform = "log", eyex = TRUE)
  expect_true(paste("With ln(y) as the outcome, elasticities are in the Percentage Effects table; general elasticities of the transformed",
                    "outcome are not shown.") %in% dh2_notices(a))
  expect_false(a$results$genElas$visible)
  a <- dh2_run("ols", d, dep = "y", covs = "x1", depTransform = "ihs", eyex = TRUE)
  expect_true(paste("With asinh(y) as the outcome, elasticities are in the Elasticities table; general elasticities of the transformed",
                    "outcome are not shown.") %in% dh2_notices(a))
  a <- dh2_run("ols", d, dep = "y", factors = "f1", eyex = TRUE)
  expect_true("Elasticities need a covariate in the model; factors have none." %in% dh2_notices(a))
  a <- dh2_run("ols", d, dep = "y", covs = "x1", weights = "w", qqPlot = TRUE)
  expect_true("The normal Q-Q plot is not drawn with probability weights: it is defined for unweighted data." %in% dh2_notices(a))
  de <- d[1:6, ]
  de$y <- 1 + 2 * de$x1
  a <- dh2_run("ols", de, dep = "y", covs = "x1", qqPlot = TRUE)
  expect_true("The normal Q-Q plot is not drawn: the model fits the data exactly, so the residuals are all zero." %in% dh2_notices(a))
  b <- dh2_data("sim_binary")
  a <- dh2_run("binreg", b, dep = "ybin_f", eventLevel = "Yes", covs = "x1", seType = "robust", weights = "w", rocPlot = TRUE)
  expect_true("The ROC curve is not drawn with probability weights: it is defined for unweighted data." %in% dh2_notices(a))
  cn$ynn <- cn$late_payments + 0.5
  a <- dh2_run("poissonreg", cn, dep = "ynn", covs = "x1", countsPlot = TRUE)
  expect_true("The plot of observed and predicted counts is not drawn: 'ynn' has values that are not whole numbers." %in% dh2_notices(a))
  expect_true(paste("The band is pointwise: where it excludes zero, a test at that value of x2 rejects a zero effect at the band's level.",
                    "It is not a band for the curve as a whole, and points found by scanning the curve overstate the evidence.") %in% dh2_notices(dh2_run("ols", d, dep = "y", covs = c("x1", "x2"), effectPlot = TRUE,
                                                                         cmeFocal = "x1", cmeModerator = "x2")))
})

test_that(".init() on zero rows with every new option on, in all eleven analyses; the images sized", {
  for (an in names(dh2_cases())) {
    cs <- dh2_cases()[[an]]
    d <- dh2_data(cs$data)
    focal <- if (an == "panelreg") c("income_k", "debt_ratio") else c("x1", "x2")
    a <- do.call(dh2_new, c(list(an, d[0, , drop = FALSE]), cs$opts, dh2_all_on(an, NULL),
                            list(mpVar = focal[1], cmeFocal = focal[1], cmeModerator = focal[2])))
    a$init()
    expect_false(identical(a$.__enclos_env__$private$.status, "error"), info = an)
    expect_identical(a$results$effectPlot$width, 500L, info = an)
  }
  # one panel per category from the outcome's levels
  o <- dh2_data("sim_ordinal")
  a <- dh2_new("ordreg", o[0, ], dep = "y_ord_f", covs = c("x1", "x2"), marginsPlot = TRUE, mpPanels = TRUE, effectPlot = TRUE)
  a$init()
  J <- nlevels(o$y_ord_f)
  expect_identical(a$results$marginsPlot$height, as.integer(max(400, 220 * J)))
  expect_identical(a$results$effectPlot$height, as.integer(max(400, 220 * J)))
  a <- dh2_new("ols", dh2_data("sim_ols")[0, ], dep = "y", covs = "x1", marginsPlot = TRUE)
  a$init()
  expect_identical(c(a$results$marginsPlot$width, a$results$marginsPlot$height), c(500L, 400L))
  # taller by the legend's strip (V6 Part 0): 14 pixels and 18 a row, three
  # entries a row, two when the longest has more than 14 characters. From
  # 1.4.0 the strip is setSize2()'s B, so the height R draws at and jamovi
  # receives is $size$height, M + B; $height is M (IMPROVEMENTS_SPEC.md,
  # Section 3.5, row s-1, D-2)
  h <- function(an, data, ..., item = "marginsPlot") {
    a <- dh2_new(an, dh2_data(data)[0, , drop = FALSE], ...)
    a$init()
    a$results[[item]]$size$height
  }
  # five categories in one panel, "y_ord_f = Strongly disagree" (27
  # characters): two a row, three rows
  expect_identical(h("ordreg", "sim_ordinal", dep = "y_ord_f", covs = c("x1", "x2"), marginsPlot = TRUE), 468L)
  # a factor's three levels in Lines by, with its title row
  expect_identical(h("binreg", "sim_binary", dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1",
                     marginsPlot = TRUE, mpVar = "x1", mpLines = "f1"), 450L)
  # a covariate in Lines by: its three default values, or four typed ones
  expect_identical(h("ols", "sim_ols", dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", mpLines = "x2"), 450L)
  expect_identical(h("ols", "sim_ols", dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", mpLines = "x2",
                     mpLineValues = "-1 0 1 2"), 468L)
  # a focal factor's two non-reference levels in the effect plot
  expect_identical(h("binreg", "sim_binary", dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1",
                     effectPlot = TRUE, cmeFocal = "f1", cmeModerator = "x2", item = "effectPlot"), 432L)
  # a numeric outcome: no levels on zero rows, the images sized for five
  # categories (the owner's decision on V6's A.2): panels 5 x 220; one panel
  # with five legend entries ("y_ord = 00", three a row: two rows)
  expect_identical(h("ordreg", "sim_ordinal", dep = "y_ord", covs = c("x1", "x2"), marginsPlot = TRUE, mpPanels = TRUE), 1100L)
  expect_identical(h("ordreg", "sim_ordinal", dep = "y_ord", covs = c("x1", "x2"), effectPlot = TRUE, item = "effectPlot"), 1100L)
  expect_identical(h("ordreg", "sim_ordinal", dep = "y_ord", covs = c("x1", "x2"), marginsPlot = TRUE), 450L)
  # the counts plot's two entries
  expect_identical(h("poissonreg", "sim_count", dep = "late_payments", covs = c("x1", "x2"), countsPlot = TRUE, item = "countsPlot"),
                   432L)
})

test_that("the render functions draw from a state and return FALSE without one, in every analysis", {
  f <- tempfile(fileext = ".png")
  grDevices::png(f, 500, 400)
  on.exit({ grDevices::dev.off(); unlink(f) }, add = TRUE)
  for (an in names(dh2_cases())) {
    cs <- dh2_cases()[[an]]
    focal <- if (an == "panelreg") c("income_k", "debt_ratio") else c("x1", "x2")
    opts <- c(cs$opts, dh2_all_on(an, NULL), list(mpVar = focal[1], cmeFocal = focal[1], cmeModerator = focal[2]))
    a <- do.call(dh2_run, c(list(an, dh2_data(cs$data)), opts))
    priv <- a$.__enclos_env__$private
    for (p in list(c("marginsPlot", ".marginsPlot"), c("effectPlot", ".effectPlot"), c("qqPlot", ".qqPlot"), c("rocPlot", ".rocPlot"),
                   c("countsPlot", ".countsPlot"))) {
      if (!(p[1] %in% a$results$itemNames)) next
      img <- a$results[[p[1]]]
      expect_false(is.null(img$state), info = paste(an, p[1]))
      expect_true(priv[[p[2]]](img), info = paste(an, p[1]))
      empty <- jmvcore::Image$new(options = a$options, name = "x", title = "")
      expect_false(priv[[p[2]]](empty), info = paste(an, p[1], "no state"))
    }
  }
})
