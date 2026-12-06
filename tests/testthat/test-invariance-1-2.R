# test-invariance-1-2.R
#
# 1.2.0's invariance rule (DIAGNOSTICS_SPEC.md, Section 1.2; Section 12):
# every analysis with every new option at its default gives identical()
# results to the same call without the new arguments. Each setting of the
# syntax round trip (helper-syntax-roundtrip.R: every analysis, on every
# bundled data set, with 1.0.0's and 1.1.0's options; plus the unbalanced
# panel) is run twice, through <analysis>Options and <analysis>Class as the
# generated analysis function runs it: without the new options, and with
# each new option given its default explicitly. Every results element (its
# title, visibility, table values, columns, notes and footnotes, image state
# and size, Notices) and the syntax mode's code are compared with
# identical(), as R values (rule 7 from 1.1.0). The comparison with 1.1.0's
# own package is test-legacy-1-1.R.

inv_new <- c("bpTest", "bpVars", "whiteTest", "vif", "reset", "normTests", "qqPlot", "rocArea", "hlTest", "hlGroups", "hlTable", "rocPlot",
             "linkTest", "hetTest", "cmTest", "cmReps", "cmSeed", "serialTest", "countsPlot", "marginsPlot", "mpVar", "mpLines",
             "mpLineValues", "mpAt", "mpStat", "mpRange", "mpMin", "mpMax", "mpBand", "mpRug", "mpPanels", "mpTable", "effectPlot", "epStat",
             "epRange", "epMin", "epMax", "epBand", "epTable", "eyex", "dyex", "eydx", "elasAt")

# The new options of an analysis with their defaults, from its Options class
inv_defaults <- function(an) {
  f <- formals(get(paste0(an, "Options"))$public_methods$initialize)
  f <- f[names(f) %in% inv_new]
  lapply(f, eval)
}

# A results element as R values
inv_snap <- function(el) {
  out <- list(class = class(el)[1], name = el$name, title = el$title, visible = el$visible)
  if (inherits(el, "Table")) {
    out$df <- el$asDF
    out$notes <- el$notes
    out$footnotes <- el$footnotes
    out$columns <- lapply(el$columns, function(c) list(c$name, c$title, c$visible, c$superTitle))
  } else if (inherits(el, "Image")) {
    out$state <- el$state
    out$size <- c(el$width, el$height)
  } else if (inherits(el, "Notice")) {
    out$content <- el$content
  } else if (inherits(el, "Group") || inherits(el, "Array")) {
    out$items <- lapply(el$items, inv_snap)
  }
  out
}

inv_run <- function(an, data, opts) {
  options <- do.call(get(paste0(an, "Options"))$new, opts)
  a <- get(paste0(an, "Class"))$new(options = options, data = data)
  a$run()
  a
}

test_that("every new option at its default gives identical() results, every analysis and bundled data set", {
  root <- syntax_root()
  cases <- syntax_cases_110()
  cases[[length(cases) + 1]] <- list(analysis = "panelreg", data = "sim_panel_unbal", setting = "unbalanced, Hausman",
                                     opts = list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
                                                 factors = "employment", hausman = TRUE))
  data_cache <- list()
  seen <- character(0)
  for (cs in cases) {
    if (is.null(data_cache[[cs$data]])) data_cache[[cs$data]] <- syntax_omv(root, cs$data)$data
    d <- data_cache[[cs$data]]
    for (v in cs$opts$factors) if (v %in% names(d)) d[[v]] <- as.factor(d[[v]])
    def <- inv_defaults(cs$analysis)
    expect_true(length(def) >= 20, info = cs$analysis)
    a1 <- inv_run(cs$analysis, d, cs$opts)
    a2 <- inv_run(cs$analysis, d, c(cs$opts, def[setdiff(names(def), names(cs$opts))]))
    label <- paste(cs$analysis, cs$setting)
    expect_identical(lapply(a2$results$items, inv_snap), lapply(a1$results$items, inv_snap), info = label)
    expect_identical(a2$asSource(), a1$asSource(), info = label)
    seen <- c(seen, cs$data)
  }
  expect_setequal(unique(seen), sub("\\.omv$", "", list.files(file.path(root, "data"), pattern = "\\.omv$")))
})
