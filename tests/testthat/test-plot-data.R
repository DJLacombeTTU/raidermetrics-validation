# test-plot-data.R
#
# 1.4.0, phase U4 (IMPROVEMENTS_SPEC.md, Sections 6.2 and 11.1): the data set
# the Action opens, against the plot's state, for every analysis's margins
# and effect plot. dl_in_jamovi() is replaced to answer TRUE and
# dl_open_action() to capture the data frame and title it would hand to
# OptionAction$perform() (testthat::local_mocked_bindings()), so each run
# shows what jamovi would open:
#   - one row per row of the state, in its order;
#   - the columns: Line (when the plot has lines), the axis variable,
#     Outcome (Ordered and Multinomial), Estimate or Effect, SE, Lower, Upper;
#   - text columns as factors (jamovi's Nominal), numbers as doubles;
#   - a point not identified (ok FALSE) missing;
#   - each column's description (W17) and the title (W16);
#   - a variable named as a fixed column takes the suffix " (variable)".

pd_data <- function(nm) syntax_omv(syntax_root(), nm)$data

# The run of a case with both Actions TRUE, and what each would open
pd_capture <- function(an, data, opts) {
  got <- list()
  testthat::local_mocked_bindings(
    dl_in_jamovi = function(self) TRUE,
    dl_open_action = function(self, name, df, title) got[[name]] <<- list(df = df, title = title),
    .package = "raidermetrics")
  o <- do.call(get(paste0(an, "Options"))$new, c(opts, list(mpOpen = TRUE, epOpen = TRUE)))
  a <- get(paste0(an, "Class"))$new(options = o, data = data)
  a$run()
  list(a = a, got = got)
}

# The expected data set of a plot from its state, as Section 6.2 sets it
pd_expect <- function(r, an, what, opts, multi) {
  a <- r$a
  got <- r$got[[if (what == "margins") "mpOpen" else "epOpen"]]
  label <- paste(an, what)
  st <- a$results[[if (what == "margins") "marginsPlot" else "effectPlot"]]$state
  expect_false(is.null(st), label = paste(label, "state"))
  expect_false(is.null(got), label = paste(label, "captured"))
  rows <- st$rows
  df <- got$df
  xname <- if (what == "margins") opts$mpVar else opts$cmeModerator
  linename <- if (what == "margins") opts$mpLines else if (length(unique(rows$line)) > 1 || any(nzchar(rows$line))) opts$cmeFocal else NULL
  est <- if (what == "margins") "Estimate" else "Effect"
  nms <- c(linename, xname, if (multi) "Outcome", est, "SE", "Lower", "Upper")
  expect_identical(names(df), nms, label = paste(label, "columns"))
  expect_identical(nrow(df), nrow(rows), label = paste(label, "rows"))
  na_if <- function(v) ifelse(rows$ok, v, NA_real_)
  expect_identical(unname(as.numeric(df[[est]])), unname(na_if(rows$estimate)), label = paste(label, est))
  expect_identical(unname(as.numeric(df$SE)), unname(na_if(rows$se)), label = paste(label, "SE"))
  expect_identical(unname(as.numeric(df$Lower)), unname(na_if(rows$lower)), label = paste(label, "Lower"))
  expect_identical(unname(as.numeric(df$Upper)), unname(na_if(rows$upper)), label = paste(label, "Upper"))
  if (is.character(rows$x)) {
    expect_true(is.factor(df[[xname]]), label = paste(label, "axis text"))
    expect_identical(as.character(df[[xname]]), rows$x, label = paste(label, "axis"))
  } else {
    expect_true(is.double(df[[xname]]), label = paste(label, "axis numeric"))
    expect_identical(as.numeric(df[[xname]]), as.numeric(rows$x), label = paste(label, "axis"))
  }
  if (!is.null(linename)) {
    expect_true(is.factor(df[[linename]]), label = paste(label, "line"))
    expect_identical(as.character(df[[linename]]), as.character(rows$line), label = paste(label, "line values"))
  }
  if (multi) expect_true(is.factor(df$Outcome), label = paste(label, "Outcome"))
  desc <- vapply(df, function(v) attr(v, "jmv-desc"), "")
  ci <- if (is.null(opts$ciWidth)) 95 else opts$ciWidth
  dep <- if (an == "intreg") "y" else opts$dep
  expect_identical(unname(desc[c("SE", "Lower", "Upper")]), c("Delta-method standard error", sprintf("%s%% confidence interval, lower bound", ci),
                                                             sprintf("%s%% confidence interval, upper bound", ci)), label = label)
  expect_identical(unname(desc[[xname]]), paste0("Horizontal axis: ", xname), label = label)
  expect_identical(unname(desc[[est]]), if (what == "margins") paste0("The margin, ", st$ylab) else paste0("The effect of ", opts$cmeFocal),
                   label = label)
  if (multi) expect_identical(unname(desc[["Outcome"]]), paste0("The category of ", dep), label = label)
  if (!is.null(linename))
    expect_identical(unname(desc[[linename]]), if (what == "margins") paste0("Lines by ", linename) else paste0("Level of ", linename), label = label)
  expect_identical(got$title, sprintf("Plotted values: %s, %s", if (what == "margins") "Margins Plot" else "Effect Plot", a$results$title),
                   label = paste(label, "title"))
}

test_that("every analysis's margins and effect plot open their state's rows, with the columns, types, descriptions and title", {
  cases <- syntax_cases_120()
  for (cs in cases) {
    d <- pd_data(cs$data)
    for (v in cs$opts$factors) if (v %in% names(d)) d[[v]] <- as.factor(d[[v]])
    r <- pd_capture(cs$analysis, d, cs$opts)
    multi <- cs$analysis %in% c("ordreg", "mnreg")
    pd_expect(r, cs$analysis, "margins", cs$opts, multi)
    pd_expect(r, cs$analysis, "effect", cs$opts, multi)
    # in jamovi no INFO about R is added
    nt <- vapply(Filter(function(i) inherits(i, "Notice"), r$a$results$items), function(n) n$content, "")
    expect_false(any(grepl("only in jamovi", nt)), label = cs$analysis)
  }
})

test_that("an effect plot with a focal factor has a Line column; a factor moderator's axis is text", {
  d <- pd_data("sim_ols")
  opts <- list(dep = "y", covs = c("x1", "x2"), factors = "f1", effectPlot = TRUE, cmeFocal = "f1", cmeModerator = "x2",
               marginsPlot = TRUE, mpVar = "x1", mpLines = "f1", ciWidth = 90)
  r <- pd_capture("ols", d, opts)
  pd_expect(r, "ols", "margins", opts, FALSE)
  pd_expect(r, "ols", "effect", opts, FALSE)
  expect_identical(names(r$got$epOpen$df)[1], "f1")
  opts2 <- list(dep = "y", covs = c("x1", "x2"), factors = "f1", effectPlot = TRUE, cmeFocal = "x1", cmeModerator = "f1")
  r2 <- pd_capture("ols", d, opts2)
  expect_true(is.factor(r2$got$epOpen$df$f1))
  expect_null(r2$got$mpOpen)
})

test_that("a point not identified is missing; a variable named as a fixed column takes ' (variable)'", {
  d <- pd_data("sim_ols")
  r <- pd_capture("ols", d, list(dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1"))
  st <- r$a$results$marginsPlot$state
  st$rows$ok[c(2, 5)] <- FALSE
  df <- raidermetrics:::dl_plot_data(r$a, "margins", st, "SE", "Estimate", list())
  expect_identical(names(df), c("Estimate (variable)", "SE (variable)", "Estimate", "SE", "Lower", "Upper"))
  for (v in c("Estimate", "SE", "Lower", "Upper")) {
    expect_true(all(is.na(df[[v]][c(2, 5)])), label = v)
    expect_false(anyNA(df[[v]][-c(2, 5)]), label = v)
  }
})

test_that("nothing is opened when the plot is off or not drawn, or the option is FALSE", {
  d <- pd_data("sim_ols")
  r <- pd_capture("ols", d, list(dep = "y", covs = c("x1", "x2")))
  expect_identical(length(r$got), 0L)
  # the plot on without an axis variable: its INFO, nothing opened
  r <- pd_capture("ols", d, list(dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE))
  expect_null(r$got$mpOpen)
  got <- list()
  testthat::local_mocked_bindings(dl_in_jamovi = function(self) TRUE,
                                  dl_open_action = function(self, name, df, title) got[[name]] <<- df, .package = "raidermetrics")
  a <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), marginsPlot = TRUE, mpVar = "x1", effectPlot = TRUE, cmeFocal = "x1",
                          cmeModerator = "x2")
  expect_identical(length(got), 0L)
})
