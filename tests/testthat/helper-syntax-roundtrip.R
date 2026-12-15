# helper-syntax-roundtrip.R
#
# The syntax-mode round trip (R8b of 1.0.0), used by test-syntax-roundtrip.R.
#
# jamovi's R syntax mode shows the string jmvcore's Analysis$asSource()
# returns: in jmvcore 2.7.35, Analysis$asProtoBuf() adds a results element
# named "syntax" with preformatted = self$asSource(), which is
# "<package>::<analysis>(" followed by the options that differ from their
# defaults (private$.asArgs()). The round trip checks that this code runs in
# a fresh R session with only raidermetrics and its dependencies installed:
#
# 1. syntax_lib_build(): a new library outside the repository, holding
#    raidermetrics, installed from the package source with R CMD INSTALL, and
#    jmvcore, R6 and their dependency closure (from the installed packages'
#    DESCRIPTION files), copied from the library they are installed in.
#    Nothing is downloaded, and nothing is installed anywhere else.
# 2. syntax_reference(): each case run as the generated analysis function
#    runs it (<analysis>Options, <analysis>Class, run()), on the bundled .omv
#    read as jamovi gives it to an analysis (Nominal columns as factors,
#    Ordinal columns as ordered factors), and its asSource() and every table
#    (asDF) kept.
# 3. syntax_user_run(): one Rscript --vanilla process, with .libPaths() set
#    to the new library only (R's own library of base packages stays, as it
#    always does). It reads each data set as a user would, from a CSV copy
#    of the bundled data with base R's read.csv(), sets the factor types the
#    jamovi data set defines (factor() or factor(ordered = TRUE), with the
#    levels in jamovi's order), evaluates the generated code, and writes
#    every table. No raidermetrics function other than the analysis call is
#    used.
# 4. syntax_compare(): every table of the user's run against the reference:
#    the same tables, rows and columns, strings identical, numbers equal to
#    within 1e-12 relative.
#
# The CSV copies are validation/data/<data set>.csv (sim_ols_pw.csv for
# sim_ols, which also holds the weight); each equals its .omv in every value
# (checked at R8b and again by syntax_reference()).

# Every setting: 1.0.0's and 1.1.0's (syntax_cases_110()), 1.2.0's
# (syntax_cases_120()), 1.3.0's (syntax_cases_130()) and 1.4.0's
# (syntax_cases_140())
syntax_cases <- function() c(syntax_cases_110(), syntax_cases_120(), syntax_cases_130(), syntax_cases_140())

syntax_cases_110 <- function() {
  ols <- list(dep = "y", covs = c("x1", "x2"), factors = "f1")
  bin <- list(dep = "ybin_f", eventLevel = "Yes", covs = c("x1", "x2"), factors = "f1",
              oddsRatios = TRUE, mem = TRUE, predMargins = TRUE, classTable = TRUE, auc = TRUE)
  ord <- list(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1",
              oddsRatios = TRUE, mem = TRUE, predMargins = TRUE, brant = TRUE)
  mn <- list(dep = "mode", covs = c("x1", "x2"), factors = "f1",
             rrr = TRUE, mem = TRUE, predMargins = TRUE, combineTests = TRUE)
  fr <- list(dep = "stock_share", covs = c("x1", "x2"), factors = "f1",
             oddsRatios = TRUE, mem = TRUE, predMargins = TRUE)
  cnt <- list(dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
              freqTable = TRUE, mem = TRUE, predMargins = TRUE)
  zi <- list(dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
             zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", freqTable = TRUE, mem = TRUE, predMargins = TRUE)
  tob <- list(dep = "contrib_pct", covs = c("x1", "x2"), factors = "f1", upperOn = TRUE, upper = 15,
              meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE)
  trc <- list(dep = "assets_k", covs = c("x1", "x2"), factors = "f1", lower = 250,
              meXb = TRUE, meE = TRUE, mePr = TRUE)
  itr <- list(lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"), factors = "f1",
              meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE,
              meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15)
  pan <- list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"),
              factors = "employment")
  w <- list(weights = "w")
  cl <- list(seType = "cluster", cluster = "cluster_id")
  rob <- list(seType = "robust")
  case <- function(analysis, data, setting, opts) list(analysis = analysis, data = data, setting = setting, opts = opts)
  # 1.1.0's options (INTERACTIONS_SPEC.md, Section 6.1; standing rule 10): a
  # product with a factor, a square, an IHS covariate, conditional effects
  # with their differences, turning points and both kinds of test; in Linear
  # and Panel Regression also the outcome's transformation and the AME, MEM
  # and predictive margins; in the Tobit family predictive margins
  tm <- list(modelTerms = list("x1", "x2", "f1", c("x1", "f1"), c("x2", "x2")),
             transforms = list(list(var = "x1", fn = "none"), list(var = "x2", fn = "ihs")),
             cme = TRUE, cmeFocal = "x1", cmeModerator = "f1", cmeDiff = TRUE, turningPoints = TRUE, varTests = TRUE)
  tt <- list(termTests = TRUE)
  extra <- list(depTransform = "ihs", ame = TRUE, mem = TRUE, predMargins = TRUE)
  tmp <- list(modelTerms = list("income_k", "debt_ratio", "employment", c("income_k", "employment"), c("debt_ratio", "debt_ratio")),
              transforms = list(list(var = "income_k", fn = "log"), list(var = "debt_ratio", fn = "none")),
              cme = TRUE, cmeFocal = "income_k", cmeModerator = "employment", cmeValues = "", cmeDiff = TRUE, turningPoints = TRUE,
              termTests = TRUE, varTests = TRUE, depTransform = "ihs", ame = TRUE, mem = TRUE, predMargins = TRUE)
  list(
    case("ols", "sim_ols", "defaults", ols),
    case("ols", "sim_ols", "weighted", c(ols, w)),
    case("ols", "sim_ols", "clustered", c(ols, cl)),
    case("binreg", "sim_binary", "defaults, all tables", bin),
    case("binreg", "sim_binary", "weighted, robust", c(bin, w, rob)),
    case("binreg", "sim_binary", "clustered", c(bin, cl)),
    case("ordreg", "sim_ordinal", "defaults, all tables", ord),
    case("ordreg", "sim_ordinal", "weighted, robust", c(ord, w, rob)),
    case("ordreg", "sim_ordinal", "clustered", c(ord, cl)),
    case("mnreg", "sim_multinomial", "defaults, all tables", mn),
    case("mnreg", "sim_multinomial", "weighted, robust", c(mn, w, rob)),
    case("mnreg", "sim_multinomial", "clustered", c(mn, cl)),
    case("fracreg", "sim_fractional", "defaults, all tables", fr),
    case("fracreg", "sim_fractional", "weighted", c(fr, w)),
    case("fracreg", "sim_fractional", "clustered", c(fr, cl)),
    case("poissonreg", "sim_count", "defaults, all tables", cnt),
    case("poissonreg", "sim_count", "weighted", c(cnt, w)),
    case("poissonreg", "sim_count", "clustered", c(cnt, cl)),
    case("poissonreg", "sim_count", "zero-inflated", zi),
    case("nbreg", "sim_count", "defaults, all tables", cnt),
    case("nbreg", "sim_count", "weighted, robust", c(cnt, w, rob)),
    case("nbreg", "sim_count", "clustered", c(cnt, cl)),
    case("nbreg", "sim_count", "zero-inflated", zi),
    case("tobitreg", "sim_tobit", "defaults, all tables", tob),
    case("tobitreg", "sim_tobit", "weighted, robust", c(tob, w, rob)),
    case("tobitreg", "sim_tobit", "clustered", c(tob, cl)),
    case("truncatedreg", "sim_truncated", "defaults, all tables", trc),
    case("truncatedreg", "sim_truncated", "weighted, robust", c(trc, w, rob)),
    case("truncatedreg", "sim_truncated", "clustered", c(trc, cl)),
    case("intreg", "sim_tobit", "defaults, all tables", itr),
    case("intreg", "sim_tobit", "weighted, robust", c(itr, w, rob)),
    case("intreg", "sim_tobit", "clustered", c(itr, cl)),
    case("panelreg", "sim_panel", "defaults (FE, clustered by unit), Hausman", c(pan, list(hausman = TRUE))),
    case("panelreg", "sim_panel", "weighted (FE)", c(pan, list(weights = "hh_weight"))),
    case("panelreg", "sim_panel", "RE, Mundlak, Hausman, model-based", c(pan, list(estimator = "re", mundlak = TRUE, hausman = TRUE, seType = "model"))),
    case("ols", "sim_ols", "1.1.0 terms, IHS outcome, user moderator values",
         c(ols, modifyList(tm, list(cmeModerator = "x2", cmeValues = "-1 1")), tt, extra)),
    case("binreg", "sim_binary", "1.1.0 terms", c(bin, tm, tt)),
    case("ordreg", "sim_ordinal", "1.1.0 terms", c(ord, tm, tt)),
    case("mnreg", "sim_multinomial", "1.1.0 terms", c(mn, tm)),
    case("fracreg", "sim_fractional", "1.1.0 terms", c(fr, tm, tt)),
    case("poissonreg", "sim_count", "1.1.0 terms", c(cnt, tm, tt)),
    case("nbreg", "sim_count", "1.1.0 terms", c(cnt, tm, tt)),
    case("tobitreg", "sim_tobit", "1.1.0 terms, predictive margins", c(tob, tm, tt, list(predMargins = TRUE))),
    case("truncatedreg", "sim_truncated", "1.1.0 terms, predictive margins", c(trc, tm, tt, list(predMargins = TRUE))),
    case("intreg", "sim_tobit", "1.1.0 terms, predictive margins", c(itr, tm, tt, list(predMargins = TRUE))),
    case("panelreg", "sim_panel", "1.1.0 terms, log covariate, IHS outcome (RE)", c(pan, tmp, list(estimator = "re")))
  )
}

# 1.2.0's options (DIAGNOSTICS_SPEC.md, Section 7.1; standing rule 10): in
# each analysis its diagnostic tests, the margins plot (lines, the means,
# a custom range, the display flags) and the effect plot with their tables
# of plotted values, and the three elasticities (in Ordered, Multinomial and
# the Tobit family on several categories or statistics); the counts plot,
# the Q-Q plot and the ROC curve where they apply
syntax_cases_120 <- function() {
  case <- function(analysis, data, setting, opts) list(analysis = analysis, data = data, setting = setting, opts = opts)
  # every plot option away from its default (standing rule 10): the means,
  # a custom range (beyond the data in Panel Regression), no band, the rug,
  # the tables; Lines by a covariate with user values where it is offered
  pl <- function(x, z, lines = NULL, values = "-1 1", band = FALSE) {
    c(list(marginsPlot = TRUE, mpVar = x, mpAt = "means", mpRange = "custom", mpMin = -1.5, mpMax = 1.5, mpBand = band, mpRug = TRUE,
           mpTable = TRUE, effectPlot = TRUE, cmeFocal = x, cmeModerator = z, epRange = "custom", epMin = -1.5, epMax = 1.5, epBand = FALSE,
           epTable = TRUE),
      if (!is.null(lines)) list(mpLines = lines, mpLineValues = values))
  }
  el <- list(eyex = TRUE, dyex = TRUE, eydx = TRUE, elasAt = "means")
  base <- list(covs = c("x1", "x2"), factors = "f1")
  list(
    case("ols", "sim_ols", "1.2.0 diagnostics, plots (lines by a covariate, custom range), elasticities at the means",
         c(list(dep = "y"), base, list(bpTest = TRUE, bpVars = "rhs", whiteTest = TRUE, vif = TRUE, reset = TRUE, normTests = TRUE,
                                      qqPlot = TRUE), pl("x1", "x2", "x2"), el)),
    case("binreg", "sim_binary", "1.2.0 ROC area, Hosmer-Lemeshow (5 groups), link test, plots, elasticities",
         c(list(dep = "ybin_f", eventLevel = "Yes"), base, list(rocArea = TRUE, hlTest = TRUE, hlGroups = 5, hlTable = TRUE, rocPlot = TRUE,
                                                                 linkTest = TRUE), pl("x1", "f1", "x2"), el)),
    case("ordreg", "sim_ordinal", "1.2.0 link test, plots (one panel per category), elasticities",
         c(list(dep = "y_ord_f"), base, list(linkTest = TRUE, mpPanels = TRUE), pl("x1", "x2", band = TRUE), el)),
    case("mnreg", "sim_multinomial", "1.2.0 plots (one panel per category), elasticities",
         c(list(dep = "mode"), base, list(mpPanels = TRUE), pl("x2", "x1", band = TRUE), el)),
    case("fracreg", "sim_fractional", "1.2.0 link test, plots, elasticities",
         c(list(dep = "stock_share"), base, list(linkTest = TRUE), pl("x1", "x2", "x2"), el)),
    case("poissonreg", "sim_count", "1.2.0 link test, counts plot, plots, elasticities",
         c(list(dep = "late_payments", exposure = "months_observed"), base, list(linkTest = TRUE, countsPlot = TRUE, freqTable = TRUE),
           pl("x1", "x2", "x2"), el)),
    case("nbreg", "sim_count", "1.2.0 link test, counts plot, plots, elasticities",
         c(list(dep = "late_payments", exposure = "months_observed"), base, list(linkTest = TRUE, countsPlot = TRUE), pl("x2", "x1", "x1"), el)),
    case("tobitreg", "sim_tobit", "1.2.0 heteroskedasticity, CM test (99 replicates, seed 7), link test, plots, elasticities",
         c(list(dep = "contrib_pct", upperOn = TRUE, upper = 15, meXb = TRUE, meE = TRUE), base,
           list(hetTest = TRUE, cmTest = TRUE, cmReps = 99, cmSeed = 7, linkTest = TRUE, mpStat = "pr", epStat = "e"), pl("x1", "x2", "x2"), el)),
    case("truncatedreg", "sim_truncated", "1.2.0 link test, plots, elasticities",
         c(list(dep = "assets_k", lower = 250, mePr = TRUE), base, list(linkTest = TRUE, mpStat = "e", epStat = "pr"), pl("x1", "x2", "x2"), el)),
    case("intreg", "sim_tobit", "1.2.0 heteroskedasticity, CM test, link test, plots with the margins' limits, elasticities",
         c(list(lowerBound = "contrib_lo", upperBound = "contrib_hi", meXb = TRUE, meYstar = TRUE, meLowerOn = TRUE, meLower = 0,
                meUpperOn = TRUE, meUpper = 15), base,
           list(hetTest = TRUE, cmTest = TRUE, cmReps = 99, cmSeed = 11, linkTest = TRUE, mpStat = "ystar", epStat = "pr"), pl("x1", "x2", "x2"), el)),
    case("panelreg", "sim_panel", "1.2.0 Wooldridge's test, plots, elasticities (FE)",
         c(list(dep = "savings_pct", unit = "household", time = "year", covs = c("income_k", "debt_ratio"), factors = "employment",
                specTests = TRUE, serialTest = TRUE), pl("income_k", "debt_ratio", "debt_ratio", "0.2 0.5"), el))
  )
}

# 1.3.0's options (EXTENSIONS_SPEC.md, Section 8.2; standing rule 10): the
# inflation equation's terms with a product and a square and an IHS
# inflation-only covariate (Poisson Regression); a product, the IHS
# covariate and the score test (Negative Binomial Regression, zero-inflated:
# with an inflation square no NB2 zero-inflated model on sim_count has an
# identified maximum, Y4); the score test without zero inflation with a
# factor candidate; varying terms, a product and a square, with a varying
# covariate (Ordered Regression)
syntax_cases_130 <- function() {
  case <- function(analysis, data, setting, opts) list(analysis = analysis, data = data, setting = setting, opts = opts)
  cnt <- list(dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed", seType = "oim")
  zi <- c(cnt, list(zeroInflated = TRUE, inflCovs = c("x2", "w"), inflFactors = "f1",
                    transforms = list(list(var = "x1", fn = "none"), list(var = "x2", fn = "none"), list(var = "w", fn = "ihs"))))
  list(
    case("poissonreg", "sim_count", "1.3.0 inflation terms (a product and a square), an IHS inflation-only covariate",
         c(zi, list(inflModelTerms = list("x2", "w", "f1", c("x2", "w"), c("w", "w"))))),
    case("nbreg", "sim_count", "1.3.0 inflation terms (a product), an IHS inflation-only covariate, the score test",
         c(zi, list(inflModelTerms = list("x2", "w", "f1", c("x2", "w")), ziScore = TRUE))),
    case("nbreg", "sim_count", "1.3.0 the score test without zero inflation, a factor candidate",
         c(cnt, list(inflCovs = c("x1", "x2", "w"), inflFactors = "f1", ziScore = TRUE))),
    case("ordreg", "sim_ordinal", "1.3.0 varying terms (a product and a square), a varying covariate",
         list(dep = "y_ord_f", covs = c("x1", "x2"), factors = "f1", vary = "x1",
              modelTerms = list("x1", "x2", "f1", c("x1", "x2"), c("x2", "x2")), varyTerms = list(c("x1", "x2"), c("x2", "x2"))))
  )
}

# 1.4.0's Actions (IMPROVEMENTS_SPEC.md, Sections 6.4 and 11.3; standing
# rule 10): each analysis's 1.2.0 plot setting (syntax_cases_120(), both
# plots drawn with their tables) with mpOpen = TRUE and epOpen = TRUE, the
# syntax jamovi shows right after a click. Run in R, the call reaches the
# plain-R guard (an INFO, nothing opened) and gives every table of the
# setting. The Output options cannot be covered: they are not arguments
# (decision 1's exception); test-outputs.R runs the README's R route instead
syntax_cases_140 <- function() {
  lapply(syntax_cases_120(), function(cs) {
    cs$setting <- paste0("1.4.0 both Actions clicked (the plain-R guard), on ", sub("^1\\.2\\.0 ", "", cs$setting))
    cs$opts <- c(cs$opts, list(mpOpen = TRUE, epOpen = TRUE))
    cs
  })
}

syntax_root <- function() normalizePath(file.path(testthat::test_path(), "..", ".."), winslash = "/")

syntax_csv <- function(root, data) {
  file.path(root, "validation", "data", if (data == "sim_ols") "sim_ols_pw.csv" else paste0(data, ".csv"))
}

# The packages to copy: jmvcore, R6 and their dependency closure, without the
# base packages R's own library always provides. NULL when one is missing.
syntax_closure <- function() {
  ip <- utils::installed.packages()
  if (!all(c("jmvcore", "R6") %in% rownames(ip))) return(NULL)
  deps <- tools::package_dependencies(c("jmvcore", "R6"), db = ip, which = c("Depends", "Imports", "LinkingTo"), recursive = TRUE)
  closure <- sort(unique(c("jmvcore", "R6", unlist(deps))))
  base <- rownames(ip)[!is.na(ip[, "Priority"]) & ip[, "Priority"] == "base"]
  copy <- setdiff(closure, c(base, "R"))
  if (!all(copy %in% rownames(ip))) return(NULL)
  list(copy = copy, base = intersect(closure, base))
}

# Builds the library; returns a list (ok, why, lib, copied, contents).
syntax_lib_build <- function(lib, root = syntax_root()) {
  cl <- syntax_closure()
  if (is.null(cl)) return(list(ok = FALSE, why = "jmvcore, R6 or a package they depend on is not installed"))
  if (dir.exists(lib)) return(list(ok = FALSE, why = paste("the library folder already exists:", lib)))
  dir.create(lib, recursive = TRUE)
  for (p in cl$copy) {
    if (!file.copy(find.package(p), lib, recursive = TRUE)) return(list(ok = FALSE, why = paste("could not copy", p)))
  }
  rcmd <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "R.exe" else "R")
  env <- c(paste0("R_LIBS=", lib), paste0("R_LIBS_USER=", lib), paste0("R_LIBS_SITE=", lib))
  out <- suppressWarnings(system2(rcmd, c("CMD", "INSTALL", "--no-multiarch", paste0("--library=", shQuote(lib)), shQuote(root)),
                                  env = env, stdout = TRUE, stderr = TRUE))
  status <- attr(out, "status")
  contents <- sort(list.files(lib))
  if ((!is.null(status) && status != 0) || !"raidermetrics" %in% contents) {
    return(list(ok = FALSE, why = paste("R CMD INSTALL failed:", paste(utils::tail(out, 5), collapse = " | ")), lib = lib))
  }
  list(ok = TRUE, lib = lib, copied = cl$copy, base = cl$base, contents = contents,
       jmvcore = as.character(utils::packageDescription("jmvcore", lib.loc = lib)$Version),
       raidermetrics = as.character(utils::packageDescription("raidermetrics", lib.loc = lib)$Version))
}

# The bundled data set as jamovi gives it to an analysis, and the factor
# types and levels its metadata defines
syntax_omv <- function(root, data) {
  source(file.path(root, "uitest", "read_omv.R"), local = TRUE)
  path <- file.path(root, "data", paste0(data, ".omv"))
  d <- read_omv(path)
  tmp <- tempfile("omvmeta-")
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  utils::unzip(path, files = "metadata.json", exdir = tmp)
  fields <- jsonlite::fromJSON(file.path(tmp, "metadata.json"), simplifyVector = FALSE)$dataSet$fields
  types <- list(nominal = list(), ordinal = list())
  for (f in fields) {
    if (f$measureType == "Ordinal") {
      d[[f$name]] <- factor(d[[f$name]], levels = levels(d[[f$name]]), ordered = TRUE)
      types$ordinal[[f$name]] <- levels(d[[f$name]])
    } else if (f$measureType == "Nominal") {
      types$nominal[[f$name]] <- levels(d[[f$name]])
    }
  }
  list(data = d, types = types)
}

# Every table of a results object, by path, as asDF
syntax_tables <- function(el, path = "") {
  out <- list()
  if (inherits(el, "Table")) {
    out[[path]] <- el$asDF
  } else if (inherits(el, "Group") || inherits(el, "Array")) {
    for (it in el$items) out <- c(out, syntax_tables(it, paste0(path, "/", it$name)))
  }
  out
}

syntax_reference <- function(cases, root = syntax_root()) {
  ns <- asNamespace("raidermetrics")
  cache <- list()
  lapply(cases, function(cs) {
    if (is.null(cache[[cs$data]])) {
      o <- syntax_omv(root, cs$data)
      csv <- utils::read.csv(syntax_csv(root, cs$data), stringsAsFactors = FALSE)
      same <- identical(names(csv), names(o$data)) && all(vapply(names(csv), function(v) {
        a <- o$data[[v]]
        if (is.factor(a)) identical(as.character(a), as.character(csv[[v]])) else identical(as.numeric(a), as.numeric(csv[[v]]))
      }, TRUE))
      o$csv_same <- same
      cache[[cs$data]] <<- o
    }
    o <- cache[[cs$data]]
    d <- o$data
    for (v in cs$opts$factors) if (v %in% names(d)) d[[v]] <- as.factor(d[[v]])
    options <- do.call(get(paste0(cs$analysis, "Options"), envir = ns)$new, cs$opts)
    analysis <- get(paste0(cs$analysis, "Class"), envir = ns)$new(options = options, data = d)
    analysis$run()
    list(source = analysis$asSource(), tables = syntax_tables(analysis$results),
         types = o$types, csv = syntax_csv(root, cs$data), csv_same = o$csv_same)
  })
}

# The user's session: one Rscript --vanilla process on the new library only
syntax_user_run <- function(refs, lib, workdir = tempfile("syntaxrun-")) {
  dir.create(workdir)
  jobs <- lapply(refs, function(r) list(source = r$source, csv = r$csv, types = r$types))
  saveRDS(jobs, file.path(workdir, "jobs.rds"))
  script <- c(
    sprintf(".libPaths(%s)", deparse(lib)),
    sprintf("jobs <- readRDS(%s)", deparse(file.path(workdir, "jobs.rds"))),
    "tables_of <- function(el, path = '') {",
    "  out <- list()",
    "  if (inherits(el, 'Table')) out[[path]] <- el$asDF",
    "  else if (inherits(el, 'Group') || inherits(el, 'Array')) for (it in el$items) out <- c(out, tables_of(it, paste0(path, '/', it$name)))",
    "  out",
    "}",
    "res <- lapply(jobs, function(j) {",
    "  d <- utils::read.csv(j$csv, stringsAsFactors = FALSE)",
    "  for (v in names(j$types$nominal)) d[[v]] <- factor(d[[v]], levels = j$types$nominal[[v]])",
    "  for (v in names(j$types$ordinal)) d[[v]] <- factor(d[[v]], levels = j$types$ordinal[[v]], ordered = TRUE)",
    "  data <- d",
    "  r <- tryCatch(eval(parse(text = j$source)), error = function(e) e)",
    "  if (inherits(r, 'error')) list(error = conditionMessage(r)) else list(tables = tables_of(r))",
    "})",
    "ns <- loadedNamespaces()",
    "saveRDS(list(res = res, libPaths = .libPaths(), namespaces = setNames(vapply(ns, function(n) dirname(find.package(n)), ''), ns)),",
    sprintf("        %s)", deparse(file.path(workdir, "out.rds"))))
  writeLines(script, file.path(workdir, "user.R"))
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  old <- setwd(workdir)
  on.exit(setwd(old), add = TRUE)
  log <- suppressWarnings(system2(rscript, c("--vanilla", "user.R"), stdout = TRUE, stderr = TRUE))
  out <- file.path(workdir, "out.rds")
  if (!file.exists(out)) return(list(ok = FALSE, log = log))
  c(list(ok = TRUE, log = log), readRDS(out))
}

# Largest relative difference between two tables; NA patterns, strings,
# dimensions and names must agree (Inf otherwise). In a text column, cells
# that both read as finite numbers are compared as numbers, under the same
# relative measure: a column that holds estimates and the text "omitted"
# (an omitted term) reaches asDF as text, and its numbers must not be
# compared to the 15th digit as strings (1.5.1, decision 4; R10b, F5). Every
# other text cell is compared exactly.
syntax_table_diff <- function(a, b) {
  if (!identical(dim(a), dim(b)) || !identical(names(a), names(b))) return(Inf)
  worst <- 0
  for (v in names(a)) {
    x <- a[[v]]; y <- b[[v]]
    if (is.numeric(x) && is.numeric(y)) {
      if (!identical(is.na(x), is.na(y))) return(Inf)
      k <- !is.na(x)
      if (!identical(is.finite(x[k]), is.finite(y[k]))) return(Inf)
      f <- k & is.finite(x)
      if (any(x[k & !is.finite(x)] != y[k & !is.finite(x)])) return(Inf)
      den <- pmax(abs(x[f]), abs(y[f]))
      rel <- ifelse(den == 0, 0, abs(x[f] - y[f]) / den)
      if (length(rel)) worst <- max(worst, rel)
    } else {
      xs <- as.character(x)
      ys <- as.character(y)
      if (!identical(is.na(xs), is.na(ys))) return(Inf)
      xn <- suppressWarnings(as.numeric(xs))
      yn <- suppressWarnings(as.numeric(ys))
      num <- !is.na(xs) & is.finite(xn) & is.finite(yn)
      if (!identical(xs[!num], ys[!num])) return(Inf)
      den <- pmax(abs(xn[num]), abs(yn[num]))
      rel <- ifelse(den == 0, 0, abs(xn[num] - yn[num]) / den)
      if (length(rel)) worst <- max(worst, rel)
    }
  }
  worst
}

syntax_compare <- function(cases, refs, user) {
  do.call(rbind, lapply(seq_along(cases), function(i) {
    cs <- cases[[i]]; ref <- refs[[i]]; got <- user$res[[i]]
    if (!is.null(got$error)) {
      return(data.frame(analysis = cs$analysis, setting = cs$setting, ran = FALSE, tables = 0L, with_rows = 0L,
                        same_tables = FALSE, largest = NA_real_, note = got$error, stringsAsFactors = FALSE))
    }
    same <- identical(sort(names(ref$tables)), sort(names(got$tables)))
    nm <- intersect(names(ref$tables), names(got$tables))
    d <- vapply(nm, function(n) syntax_table_diff(got$tables[[n]], ref$tables[[n]]), 0)
    data.frame(analysis = cs$analysis, setting = cs$setting, ran = TRUE, tables = length(nm),
               with_rows = sum(vapply(nm, function(n) nrow(ref$tables[[n]]) > 0, TRUE)),
               same_tables = same, largest = if (length(d)) max(d) else 0,
               note = if (any(!is.finite(d))) paste("differs:", paste(nm[!is.finite(d)], collapse = ", ")) else "",
               stringsAsFactors = FALSE)
  }))
}
