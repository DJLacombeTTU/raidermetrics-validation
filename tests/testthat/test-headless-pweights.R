# test-headless-pweights.R
#
# Section 8 tests 3, 5 and 6 (PILOT_SPEC.md) for the jamovi layer with
# probability weights: raidermetrics::ols() called as an R user would call it,
# against the Stata pweight references; the SE-type rejection; the Notices
# and footnotes; .init() on zero rows with a weight variable; jamovi's
# data-level weights; and the syntax-mode round trip with weights.

d <- read_sim_pw()

# The coefficient and model-fit tables in the shape of a reference
tables_as_ref <- function(res) {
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

# The tables against a reference; sum_w is not a table cell (it is in a
# footnote), so it is checked separately
expect_weighted_tables_match <- function(res, ref, label) {
  act <- tables_as_ref(res)
  for (q in c("b", "se", "t", "pvalue", "ll", "ul")) {
    expect_parity(act[[q]], ref[[q]], paste(label, q), p_rule = (q == "pvalue"))
  }
  for (s in setdiff(names(ref$scalars), "sum_w")) {
    expect_parity(setNames(unname(act$scalars[s]), s), setNames(unname(ref$scalars[s]), s), paste(label, s))
  }
}

notice_contents <- function(res) {
  unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
}
table_notes <- function(table) unname(vapply(table$notes, function(n) n$note, character(1)))

pw_ols <- function(data, se, ...) {
  raidermetrics::ols(data, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = se,
                     cluster = if (se == "cluster") "cluster_id", weights = "w", ...)
}

for (se in c("hc1", "cluster")) {
  test_that(paste("raidermetrics::ols() with weights matches Stata:", se), {
    res <- pw_ols(d, se)
    ref <- read_stata_ref(paste0("pw_", se))
    expect_weighted_tables_match(res, ref, paste("ols() pw", se))
    expect_true("Sum of weights: 4,636.452." %in% table_notes(res$modelFit))
    expect_true(any(grepl("Estimates are weighted by w (probability weights).", table_notes(res$coefs), fixed = TRUE)))
    expect_length(notice_contents(res), 0)
  })
}

test_that("the SE-type footnote names the weights only when weights are set", {
  res <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc1")
  expect_false(any(grepl("weighted", table_notes(res$coefs), fixed = TRUE)))
  expect_false(any(grepl("Sum of weights", table_notes(res$modelFit), fixed = TRUE)))
  weighted <- pw_ols(d, "hc1")
  expect_true(paste("Heteroskedasticity-robust standard errors (HC1), with the small-sample adjustment n/(n - k).",
                    "t tests use n - k degrees of freedom.",
                    "Estimates are weighted by w (probability weights).") %in% table_notes(weighted$coefs))
})

test_that("Classical and HC3 with weights are rejected with the approved message", {
  for (se in c("classical", "hc3")) {
    expect_error(pw_ols(d, se),
                 "Probability weights require Robust (HC1) or Clustered (CR1) standard errors.",
                 fixed = TRUE)
  }
})

test_that("negative, zero and missing weights give their Notices, in the estimation-sample order", {
  d2 <- d
  d2$w[1:3] <- NA
  d2$w[4:6] <- 0
  d2$w[7:9] <- -d2$w[7:9]
  res <- pw_ols(d2, "cluster")
  expect_identical(notice_contents(res), c(
    "3 rows were excluded because they have missing values.",
    "3 rows were excluded because their probability weights are negative.",
    "3 rows were excluded because their probability weights are zero."))
  expect_identical(res$modelFit$asDF$n, 1991L)

  # jmvcore 2.7.35 keeps a Notice's type in a private field only
  types <- vapply(Filter(function(item) inherits(item, "Notice"), res$items),
                  function(n) n$.__enclos_env__$private$.type, numeric(1))
  expect_identical(unname(types), as.numeric(c(jmvcore::NoticeType$INFO, jmvcore::NoticeType$WARNING, jmvcore::NoticeType$INFO)))

  d1 <- d
  d1$w[1] <- -1
  d1$w[2] <- 0
  expect_identical(notice_contents(pw_ols(d1, "hc1")), c(
    "1 row was excluded because its probability weight is negative.",
    "1 row was excluded because its probability weight is zero."))
})

test_that("no positive weight is rejected with a message that mentions the weights", {
  d0 <- d
  d0$w <- 0
  # the message names the weight (RELEASE_1_0_PLAN.md, R3, item 9)
  expect_error(pw_ols(d0, "hc1"), "'w' is zero, negative or missing. Probability weights must be positive and non-missing.",
               fixed = TRUE)
})

test_that(".init() on zero rows with a weight variable builds the same rows as without one", {
  zero <- d[0, , drop = FALSE]
  with_w <- olsClass$new(options = olsOptions$new(dep = "y", covs = c("x1", "x2"), factors = "f1", weights = "w"),
                         data = zero)
  with_w$init()
  without <- olsClass$new(options = olsOptions$new(dep = "y", covs = c("x1", "x2"), factors = "f1"), data = zero)
  without$init()
  expect_identical(nrow(with_w$data), 0L)
  expect_identical(unlist(with_w$results$coefs$rowKeys), unlist(without$results$coefs$rowKeys))
  expect_identical(with_w$results$coefs$asDF$term, without$results$coefs$asDF$term)
  fit <- ols_fit(d, "y", c("x1", "x2"), "f1", weights = "w")
  expect_identical(unlist(with_w$results$coefs$rowKeys), fit$coefs$key)
})

test_that("jamovi's data-level weights give the pointer Notice, and the numbers stay unweighted", {
  # jamovi delivers data-level weights as the "jmv-weights" attribute of the
  # data; headless, jmvcore keeps that attribute but drops "jmv-weights-name"
  dl <- d
  attr(dl, "jmv-weights") <- dl$w
  attr(dl, "jmv-weights-name") <- "w"
  res <- raidermetrics::ols(dl, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc1")
  plain <- raidermetrics::ols(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc1")
  expect_identical(notice_contents(res),
                   "To use probability weights, put the weight variable in the Probability Weights box.")
  expect_identical(res$coefs$asDF, plain$coefs$asDF)
  expect_identical(res$modelFit$asDF, plain$modelFit$asDF)
  expect_length(notice_contents(plain), 0)
  expect_weighted_tables_match(res, read_stata_ref("hc1"), "data-level weights ignored")

  # The pointer comes first among the module's Notices, right after jmvcore's
  # own warning, which jmvcore prepends when it serializes the results
  dl$y[1] <- NA
  res2 <- raidermetrics::ols(dl, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = "hc1")
  expect_identical(notice_contents(res2)[1],
                   "To use probability weights, put the weight variable in the Probability Weights box.")

  # With the Probability Weights box also set, the pointer still appears and
  # the probability weights are used
  res3 <- pw_ols(dl[-1, ], "hc1")
  expect_true("To use probability weights, put the weight variable in the Probability Weights box." %in% notice_contents(res3))
})

test_that("data_weights_ignored() follows jmvcore's weightsStatus", {
  status <- get("weightsStatus", envir = asNamespace("jmvcore"))
  expect_true(data_weights_ignored(status$UNSUPPORTED))
  expect_false(data_weights_ignored(status$NOT_APPLICABLE))
  expect_false(data_weights_ignored(status$OK))
  expect_false(data_weights_ignored(NULL))
})

test_that("syntax mode quotes the weight variable, and the call reproduces the results", {
  wname <- paste0("poids ", intToUtf8(0xe9), "chantillon")
  data <- d
  names(data)[names(data) == "w"] <- wname
  for (se in c("hc1", "cluster")) {
    options <- olsOptions$new(dep = "y", covs = c("x1", "x2"), factors = "f1", seType = se,
                              cluster = if (se == "cluster") "cluster_id", weights = wname)
    analysis <- olsClass$new(options = options, data = data)
    analysis$run()
    source <- analysis$asSource()
    expect_match(source, paste0("weights = `", wname, "`"), fixed = TRUE)

    parsed <- parse(text = source)
    replayed <- eval(parsed[[1]], envir = list(data = data), enclos = globalenv())
    expect_identical(replayed$coefs$asDF, analysis$results$coefs$asDF)
    expect_identical(replayed$modelFit$asDF, analysis$results$modelFit$asDF)
    expect_weighted_tables_match(replayed, read_stata_ref(paste0("pw_", se)), paste("syntax replay", se))
  }
})
