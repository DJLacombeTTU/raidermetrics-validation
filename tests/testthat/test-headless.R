# test-headless.R
#
# Test 3 (PILOT_SPEC.md, Section 4): the jamovi analysis called as an R user
# would call it, raidermetrics::ols(), checked against the Stata references
# under the Section 3 rules, plus one rejection and one Notice.

d <- read_sim()

# The coefficient and model-fit tables in the shape of a reference
ols_as_ref <- function(res) {
  cf <- res$coefs$asDF
  keys <- unlist(res$coefs$rowKeys)
  v <- function(col) setNames(as.numeric(cf[[col]]), keys)
  mf <- res$modelFit$asDF
  scalars <- c(N = mf$n, r2 = mf$r2, r2_a = mf$r2adj, rmse = mf$rmse,
               F = mf$f, df_m = mf$df1, df_r = mf$df2)
  if ("nclust" %in% names(mf) && !is.na(mf$nclust)) scalars["N_clust"] <- mf$nclust
  list(b = v("est"), se = v("se"), t = v("t"), pvalue = v("p"), ll = v("lower"), ul = v("upper"),
       scalars = scalars)
}

expect_tables_match <- function(res, ref, label) {
  act <- ols_as_ref(res)
  for (q in c("b", "se", "t", "pvalue", "ll", "ul")) {
    expect_parity(act[[q]], ref[[q]], paste(label, q), p_rule = (q == "pvalue"))
  }
  for (s in names(ref$scalars)) {
    expect_parity(setNames(unname(act$scalars[s]), s), setNames(unname(ref$scalars[s]), s), paste(label, s))
  }
}

for (se in c("classical", "hc1", "hc3", "cluster")) {
  test_that(paste("raidermetrics::ols() matches Stata:", se), {
    res <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1",
                              seType = se, cluster = if (se == "cluster") "cluster_id")
    expect_tables_match(res, read_stata_ref(se), paste("ols()", se))
  })
}

test_that("raidermetrics::ols() with no predictors matches Stata's intercept-only fit", {
  res <- raidermetrics::ols(d, dep = "y", seType = "classical")
  expect_tables_match(res, read_stata_ref("interceptonly"), "ols() interceptonly")
  # A blank cell is sent as "" (jamovi shows an empty cell; NA would show
  # as "."), and asDF reads it back as NA
  expect_true(is.na(res$modelFit$asDF$p))
  expect_identical(res$modelFit$getCell(rowNo = 1, "p")$value, "")
  notes <- vapply(res$modelFit$notes, function(n) n$note, character(1))
  expect_true("With no predictors there is no slope coefficient to test." %in% notes)
})

test_that("a blank F (clustered variance matrix not of full rank) is sent as an empty cell", {
  d3 <- d
  d3$g3 <- (d3$cluster_id %% 3) + 1
  res <- raidermetrics::ols(d3, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "cluster", cluster = "g3")
  expect_identical(res$modelFit$getCell(rowNo = 1, "f")$value, "")
  expect_identical(res$modelFit$getCell(rowNo = 1, "p")$value, "")
})

test_that("raidermetrics::ols() rejects clustered SEs with no cluster variable", {
  expect_error(
    raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "cluster"),
    "Clustered standard errors need a cluster variable", fixed = TRUE)
})

test_that("an integer dependent variable set to Nominal is regressed on its codes, with a Notice", {
  # jamovi delivers an integer variable set to Nominal or Ordinal as a factor
  # whose "values" attribute holds the integer codes (jmvcore::toNumeric())
  d3 <- d
  d3$yint <- as.integer(round(2 * d3$y))
  codes <- sort(unique(d3$yint))
  d3$ycoded <- factor(d3$yint, levels = codes)
  attr(d3$ycoded, "values") <- codes

  coded <- raidermetrics::ols(d3, dep = "ycoded", covs = c("x1", "x2"), factors = "f1")
  plain <- raidermetrics::ols(d3, dep = "yint", covs = c("x1", "x2"), factors = "f1")
  expect_identical(coded$coefs$asDF, plain$coefs$asDF)
  expect_identical(coded$modelFit$asDF, plain$modelFit$asDF)

  contents <- vapply(Filter(function(item) inherits(item, "Notice"), coded$items), function(n) n$content, character(1))
  expect_true("ycoded is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the dependent variable." %in% contents)
  expect_length(Filter(function(item) inherits(item, "Notice"), plain$items), 0)
})

test_that("a dependent variable toNumeric() cannot convert is still rejected", {
  # jmvcore rejects it first: an option with `permitted: numeric` accepts only
  # numeric columns or factors carrying integer codes (jmvcore::canBeNumeric()).
  # ols_fit()'s own dep_not_numeric rejection is tested in test-edge-cases.R.
  expect_error(raidermetrics::ols(d, dep = "f1", covs = c("x1", "x2")),
               "Argument 'dep' requires a numeric variable ('f1' is not valid)", fixed = TRUE)
})

test_that("a cluster variable that is not used gives a Notice and changes nothing", {
  # jamovi 2.7.41 cannot disable the Cluster Variable box (item 3), so a
  # variable left there under another SE type is ignored, with a Notice
  with_cluster <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1",
                                     seType = "hc1", cluster = "cluster_id")
  without <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc1")
  expect_identical(with_cluster$coefs$asDF, without$coefs$asDF)
  expect_identical(with_cluster$modelFit$asDF, without$modelFit$asDF)
  contents <- vapply(Filter(function(item) inherits(item, "Notice"), with_cluster$items), function(n) n$content, character(1))
  expect_identical(unname(contents), "cluster_id is in the Cluster Variable box but is not used, because the standard errors are not clustered. Choose Clustered (CR1) to use it.")
})

test_that("syntax mode quotes names with spaces and accents, and the call reproduces the results", {
  dep <- "log sal\u00e1rio"
  cov <- "\u00c5lder \u00fc"
  fac <- "R\u00e9gion"
  data <- d
  names(data)[match(c("y", "x1", "f1"), names(data))] <- c(dep, cov, fac)

  calls <- list(
    list(covs = c(cov, "x2"), factors = fac, seType = "hc1", cluster = NULL),
    list(covs = c(cov, "x2"), factors = NULL, seType = "cluster", cluster = fac))
  for (args in calls) {
    options <- olsOptions$new(dep = dep, covs = args$covs, factors = args$factors,
                              seType = args$seType, cluster = args$cluster)
    analysis <- olsClass$new(options = options, data = data)
    analysis$run()
    source <- analysis$asSource()

    expect_match(source, "dep = `log sal\u00e1rio`", fixed = TRUE)
    expect_match(source, "covs = vars(\"\u00c5lder \u00fc\", x2)", fixed = TRUE)
    expect_match(source, if (is.null(args$cluster)) "factors = `R\u00e9gion`" else "cluster = `R\u00e9gion`", fixed = TRUE)

    parsed <- parse(text = source)
    replayed <- eval(parsed[[1]], envir = list(data = data), enclos = globalenv())
    expect_identical(replayed$coefs$asDF, analysis$results$coefs$asDF)
    expect_identical(replayed$modelFit$asDF, analysis$results$modelFit$asDF)
  }
})

test_that("syntactic names stay bare, and backticks inside names are escaped", {
  expect_identical(sourcify_name("x1"), "x1")
  expect_identical(sourcify_name(".x"), ".x")
  expect_identical(sourcify_name("log wage"), "`log wage`")
  expect_identical(sourcify_name("R\u00e9gion"), "`R\u00e9gion`")
  expect_identical(sourcify_name("if"), "`if`")
  expect_identical(sourcify_name("2x"), "`2x`")
  expect_identical(sourcify_name("a`b"), "`a\\`b`")
  expect_identical(parse(text = sourcify_name("a`b"))[[1]], as.name("a`b"))
  expect_identical(sourcify_name("x1", inVars = TRUE), "x1")
  expect_identical(sourcify_name("log wage", inVars = TRUE), "\"log wage\"")
  expect_identical(sourcify_name("a\"b", inVars = TRUE), "\"a\\\"b\"")
  expect_identical(parse(text = sourcify_name("a\"b", inVars = TRUE))[[1]], "a\"b")
})

test_that("raidermetrics::ols() reports dropped rows in a Notice", {
  d2 <- d
  d2$y[1] <- NA
  d2$x1[2] <- NA
  res <- raidermetrics::ols(d2, dep = "y", covs = c("x1", "x2"), factors = "f1")
  notices <- Filter(function(item) inherits(item, "Notice"), res$items)
  contents <- vapply(notices, function(n) n$content, character(1))
  expect_true("2 rows were excluded because they have missing values." %in% contents)
  expect_identical(res$modelFit$asDF$n, 1998L)
})
