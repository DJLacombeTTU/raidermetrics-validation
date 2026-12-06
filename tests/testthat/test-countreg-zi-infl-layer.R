# test-countreg-zi-infl-layer.R
#
# The headless jamovi layer of Poisson and Negative Binomial Regression with
# 1.3.0's inflation terms (EXTENSIONS_SPEC.md, Sections 4.1 to 4.8 and 8.1):
# the coefficient and effect rows .init() builds on zero rows, their labels
# and keys; Tests of Model Terms' Equation column (W18; D-2); E2's footnote
# (W19); the inflation forms of hierarchy, term_variable_missing and
# cell_empty (W21 to W23) and of the separation split (W24), word for word;
# turning_point_inflation (W20) and its merged form with turning_point_none
# (approved 2026-11-28); a transformed inflation covariate named in a remedy (Y3a
# finding 2); clearWith; the syntax mode; the plots' and conditional
# effects' inflation-only variables (D-4); and incomplete option states
# (rule 8 from 1.1.0): an empty list, NULL, a stale term, the inflation
# boxes with Zero-inflated model off.

d <- terms_read_data("zi")
cnt_notices <- function(res) unname(vapply(Filter(function(i) inherits(i, "Notice"), res$items), function(n) n$content, ""))
cnt_notes <- function(table) unname(vapply(table$notes, function(n) n$note, ""))
times <- "\u00d7"
sq <- "\u00b2"
# .init() alone on a zero-row copy of the data, as jamovi runs it
# (test-init-zero-rows.R); the results
zero_init <- function(an, ...) {
  a <- get(paste0(an, "Class"))$new(options = get(paste0(an, "Options"))$new(...), data = d[0, , drop = FALSE])
  a$init()
  a$results
}
zl <- function(fn, ...) fn(d, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", seType = "oim",
                          zeroInflated = TRUE, ...)

test_that(".init() builds the inflation rows from the terms on zero rows, with effect rows by variable", {
  for (an in c("poissonreg", "nbreg")) {
    r <- zero_init(an, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", zeroInflated = TRUE,
                   inflCovs = c("x2", "x3"), inflFactors = "f1", inflModelTerms = list("x2", c("x2", "x3"), c("x2", "x2"), "f1"))
    keys <- unlist(r$coefs$rowKeys)
    infl <- keys[startsWith(keys, "eq:inflate|")]
    expect_identical(infl, paste0("eq:inflate|", c("intercept", "cov:x2", term_key_fac("f1", "Mid"), term_key_fac("f1", "High"),
                                                   term_key_prod("cov:x2", "cov:x3"), term_key_sq("cov:x2"))))
    labels <- vapply(infl, function(k) r$coefs$getCell(rowKey = k, "term")$value, "")
    expect_identical(unname(labels[5:6]), c(paste0("x2 ", times, " x3"), paste0("x2", sq)))
    # x3 enters in a product only: its effect row, keyed by the variable
    expect_identical(unlist(r$ame$rowKeys), c("cov:x1", "cov:x2", term_key_fac("f1", "Mid"), term_key_fac("f1", "High"), "cov:x3"))
    expect_identical(unlist(r$mem$rowKeys), unlist(r$ame$rowKeys))
  }
  # main effects only, in any order: 1.2.1's rows
  a <- zero_init("poissonreg", dep = "yzi", covs = "x1", zeroInflated = TRUE, inflCovs = c("x2", "x3"), inflFactors = "f1")
  b <- zero_init("poissonreg", dep = "yzi", covs = "x1", zeroInflated = TRUE, inflCovs = c("x2", "x3"), inflFactors = "f1",
                 inflModelTerms = list("f1", "x3", "x2"))
  for (t in c("coefs", "ame", "mem", "predMargins")) expect_identical(b[[t]]$asDF, a[[t]]$asDF, info = t)
  expect_identical(unlist(b$coefs$rowKeys), unlist(a$coefs$rowKeys))
})

test_that("Tests of Model Terms shows the Equation column with inflation rows only (W18; D-2)", {
  r <- zl(nbreg, inflCovs = c("x1", "x2"), inflFactors = "f1", inflModelTerms = list("x1", "x2", c("x1", "x2"), "f1"), termTests = TRUE)
  tt <- r$termTests
  expect_true(tt$getColumn("eq")$visible)
  expect_identical(tt$asDF$eq, c("Count", "Count", "Count", "Inflation", "Inflation", "Inflation", "Inflation"))
  expect_identical(tt$asDF$term, c("x1", "x2", "f1", "x1", "x2", "f1", paste0("x1 ", times, " x2")))
  expect_identical(unlist(tt$rowKeys)[4:7], paste0("eq:inflate|", c("cov:x1", "cov:x2", "fac:2:f1", term_key_prod("cov:x1", "cov:x2"))))
  # without zero inflation, and with an intercept-only inflation equation:
  # no inflation rows, the column hidden
  r0 <- nbreg(d, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", termTests = TRUE)
  expect_false(r0$termTests$getColumn("eq")$visible)
  expect_false("eq" %in% names(r0$termTests$asDF))
  r1 <- zl(poissonreg, termTests = TRUE)
  expect_false(r1$termTests$getColumn("eq")$visible)
  expect_identical(r1$termTests$asDF$term, c("x1", "x2", "f1"))
})

test_that("Tests of Each Variable: W19 names the inflation-only variables (E2)", {
  r <- zl(poissonreg, inflCovs = c("x2", "x3"), inflFactors = "f1", inflModelTerms = list("x2", c("x2", "x3"), "f1"), varTests = TRUE)
  expect_identical(r$varTests$asDF$term, c("x1", "x2", "x3", "f1"))
  n <- cnt_notes(r$varTests)
  expect_true("x3 is in the inflation equation only; its row tests its inflation coefficients." %in% n)
  expect_true("Each row tests the variable's coefficients in both the count and the inflation equations, jointly." %in% n)
  r2 <- zl(poissonreg, inflCovs = c("x3", "x4"), varTests = TRUE)
  expect_true("x3 and x4 are in the inflation equation only; their rows test their inflation coefficients." %in% cnt_notes(r2$varTests))
})

test_that("the inflation forms of hierarchy, term_variable_missing and cell_empty, word for word (W21 to W23)", {
  r <- zl(poissonreg, inflCovs = c("x1", "x2"), inflFactors = "f1", inflModelTerms = list("x2", c("x1", "x2"), "f1"))
  expect_true(paste0("x1 ", times, " x2 is in the inflation equation without the main effect of x1 there. This is usually a mistake: ",
                     "the term's coefficient then also carries x1's own effect on the excess zeros. Add x1 to the inflation model unless ",
                     "you mean to leave it out.") %in% cnt_notices(r))
  # a stale term (a variable no longer in the inflation boxes), as syntax
  # mode or an old panel state gives it
  r <- zl(poissonreg, inflCovs = "x2", inflFactors = "f1", inflModelTerms = list("x2", "f1", c("x1", "x2")))
  expect_true(paste0("x1 ", times, " x2 was left out of the inflation equation: x1 is not among the inflation covariates or factors.")
              %in% cnt_notices(r))
  expect_false(any(grepl("^eq:inflate\\|prod:", unlist(r$coefs$rowKeys))))
  # an empty cell of an inflation factor x factor product (edge row y02)
  codes <- attr(d, "codes")
  e <- d[!(d$f1 %in% names(codes$f1)[codes$f1 == "3"] & d$f2 %in% names(codes$f2)[codes$f2 == "3"]), ]
  r <- poissonreg(e, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", seType = "oim", zeroInflated = TRUE,
                  inflCovs = "x2", inflFactors = c("f1", "f2"), inflModelTerms = list("x2", "f1", "f2", c("f1", "f2")))
  ce <- grep("^Inflation equation: no rows used have", cnt_notices(r), value = TRUE)
  expect_identical(ce, paste0("Inflation equation: no rows used have f1 = High and f2 = C, so f1: High ", times,
                              " f2: C cannot be estimated. Omitted."))
  # the count equation's forms are unchanged
  r <- zl(poissonreg, inflCovs = "x2", modelTerms = list("x2", "f1", c("x1", "x2")))
  expect_true(paste0("x1 ", times, " x2 is in the model without the main effect of x1. This is usually a mistake: the term's coefficient ",
                     "then also carries x1's own effect. Add x1 unless you mean to leave it out.") %in% cnt_notices(r))
})

test_that("the term form of the separation split (W24), word for word; a transformed covariate named in a remedy", {
  e <- d
  p <- e$x1 * e$x2
  e$yzi <- ifelse(p > stats::quantile(p, 0.8, na.rm = TRUE), 0, pmax(e$yzi, 1))
  fit <- tryCatch(countreg_fit(e, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "poisson", seType = "oim",
                               zeroInflated = TRUE, inflCovs = c("x1", "x2"), inflModelTerms = list("x1", "x2", c("x1", "x2"))),
                  raidermetrics_reject = function(err) err)
  expect_identical(fit$code, "inflate_separation_split")
  v <- format(fit$data$value, digits = 7)
  term <- paste0("x1 ", times, " x2")
  expect_error(poissonreg(e, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", seType = "oim", zeroInflated = TRUE,
                          inflCovs = c("x1", "x2"), inflModelTerms = list("x1", "x2", c("x1", "x2"))),
               paste0("Inflation equation: ", term, " separates the zeros of 'yzi' from the other counts: every row with 'yzi' = 0 has ",
                      term, " at or above ", v, ", and every row with 'yzi' above 0 has it at or below ", v,
                      ". Its inflation coefficient would be infinite. Remove ", term, " from the inflation model terms."),
               fixed = TRUE)
  # Y3a finding 2: a transformed inflation covariate's key names its variable
  expect_identical(countreg_layer_key_variable("log:income"), "income")
  expect_identical(countreg_layer_key_variable("ihs:wealth"), "wealth")
  expect_identical(countreg_layer_key_variable("cov:x2"), "x2")
  expect_true(is.na(countreg_layer_key_variable("intercept")))
})

test_that("turning points: W20 with a count-equation square, the merged Notice without one (approved 2026-11-28)", {
  r <- zl(poissonreg, inflCovs = c("x1", "x2"), modelTerms = list("x1", "x2", "f1", c("x2", "x2")),
          inflModelTerms = list("x1", c("x1", "x1"), "x2"), turningPoints = TRUE)
  expect_true(paste0("Turning points are shown for squares in the count equation only; the square of x1 in the inflation equation has none.")
              %in% cnt_notices(r))
  expect_identical(unlist(r$turningPoints$rowKeys), "x2")
  r <- zl(poissonreg, inflCovs = c("x1", "x2"), inflFactors = "f1", inflModelTerms = list("x1", c("x1", "x1"), "x2", "f1"),
          turningPoints = TRUE)
  n <- cnt_notices(r)
  expect_true(paste0("Turning points need a covariate and its square in the count equation. The square of x1 in the inflation ",
                     "equation has no turning point.") %in% n)
  expect_false("Turning points need a covariate together with its square in the model." %in% n)
  expect_false(any(grepl("^Turning points are shown for squares", n)))
})

test_that("clearWith: every results element that clears with inflCovs also clears with inflModelTerms; vary with varyTerms", {
  for (an in c("poissonreg", "nbreg", "ordreg")) {
    y <- yaml::read_yaml(file.path(syntax_root(), "jamovi", paste0(an, ".r.yaml")))
    walk <- function(items) {
      for (it in items) {
        cw <- unlist(it$clearWith)
        if (an != "ordreg" && "inflCovs" %in% cw) expect_true("inflModelTerms" %in% cw, info = paste(an, it$name))
        if (an == "ordreg" && "vary" %in% cw) expect_true("varyTerms" %in% cw, info = paste(an, it$name))
        if (!is.null(it$items)) walk(it$items)
      }
    }
    walk(y$items)
  }
  y <- yaml::read_yaml(file.path(syntax_root(), "jamovi", "nbreg.r.yaml"))
  zs <- Filter(function(it) identical(it$name, "ziScore"), y$items)[[1]]
  expect_setequal(unlist(zs$clearWith), c("dep", "covs", "factors", "modelTerms", "transforms", "exposure", "offset", "seType", "cluster",
                                          "weights", "zeroInflated", "inflCovs", "inflFactors", "inflModelTerms", "ziScore"))
})

test_that("syntax mode: the inflation terms are written only when they are not the main effects", {
  src <- function(...) {
    o <- poissonregOptions$new(dep = "yzi", covs = c("x1", "x2"), zeroInflated = TRUE, inflCovs = c("x2", "x3"), inflFactors = "f1", ...)
    a <- poissonregClass$new(options = o, data = d)
    a$asSource()
  }
  expect_false(grepl("inflModelTerms", src()))
  expect_false(grepl("inflModelTerms", src(inflModelTerms = list("f1", "x2", "x3"))))
  expect_false(grepl("inflModelTerms", src(inflModelTerms = list())))
  expect_match(src(inflModelTerms = list("x2", "x3", "f1", c("x2", "x3"))), "inflModelTerms = ~ x2 + x3 + f1 + x2:x3,", fixed = TRUE)
})

test_that("incomplete option states: an empty list, NULL, the boxes with Zero-inflated model off", {
  a <- zl(poissonreg, inflCovs = "x2", inflFactors = "f1")
  b <- zl(poissonreg, inflCovs = "x2", inflFactors = "f1", inflModelTerms = list())
  for (t in c("coefs", "ame", "modelFit")) expect_identical(b[[t]]$asDF, a[[t]]$asDF, info = t)
  # inflation terms with Zero-inflated model off: ignored, with the INFO
  r <- poissonreg(d, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", inflCovs = c("x2", "x3"),
                  inflModelTerms = list("x2", "x3", c("x2", "x3")))
  expect_identical(cnt_notices(r),
    "The inflation covariates and factors (x2, x3) are used only when Zero-inflated model is checked, so they were ignored.")
  expect_false(any(startsWith(unlist(r$coefs$rowKeys), "eq:inflate|")))
  # terms with the inflation boxes empty: each left out, the equation's
  # intercept alone
  r <- zl(poissonreg, inflModelTerms = list("x2", c("x2", "x3")))
  expect_identical(unlist(r$coefs$rowKeys)[startsWith(unlist(r$coefs$rowKeys), "eq:inflate|")], "eq:inflate|intercept")
  expect_true(any(grepl("was left out of the inflation equation", cnt_notices(r))))
})

test_that("conditional effects and the margins plot take an inflation-only variable (D-4)", {
  r <- zl(poissonreg, inflCovs = c("x2", "x3"), inflModelTerms = list("x2", "x3", c("x2", "x3")), cme = TRUE, cmeFocal = "x2",
          cmeModerator = "x3", marginsPlot = TRUE, mpVar = "x3", mpTable = TRUE)
  expect_gt(length(r$cme$rowKeys), 0)
  expect_true(r$cme$visible)
  expect_false(any(grepl("Conditional marginal effects need", cnt_notices(r))))
  expect_gt(nrow(r$mpTable$asDF), 0)
  # with Zero-inflated model off, an inflation-only moderator is not in the
  # model: the existing INFO
  r0 <- poissonreg(d, dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", inflCovs = c("x2", "x3"),
                   cme = TRUE, cmeFocal = "x2", cmeModerator = "x3")
  expect_true("Conditional marginal effects need a focal variable and a moderator from the model, different from each other."
              %in% cnt_notices(r0))
})

test_that("an inflation-only covariate's transformation leaves the count equation's rows to its own (Y4, the targeted item Y3)", {
  # x1 transformed in both equations, w transformed in the inflation
  # equation only: the count rows are the count equation's (asinh(x1)), not
  # 1.0.0's fallback rows, which .run() could not fill
  tr <- list(list(var = "x1", fn = "ihs"), list(var = "x2", fn = "none"), list(var = "w", fn = "ihs"))
  r <- zl(poissonreg, inflCovs = c("x2", "w", "x1"), transforms = tr)
  keys <- unlist(r$coefs$rowKeys)
  expect_true(all(c("ihs:x1", "eq:inflate|ihs:x1", "eq:inflate|ihs:w") %in% keys))
  expect_false("cov:x1" %in% keys)
  f <- countreg_fit(d, "yzi", c("x1", "x2"), "f1", exposure = "months", model = "poisson", seType = "oim", zeroInflated = TRUE,
                    inflCovs = c("x2", "w", "x1"), transforms = list(x1 = "ihs", w = "ihs"))
  expect_identical(keys, f$coefs$key)
  expect_identical(r$coefs$asDF$est, f$coefs$estimate)
  # a count product beside a transformed inflation-only covariate
  r2 <- zl(poissonreg, inflCovs = c("x2", "w"), modelTerms = list("x1", "x2", "f1", c("x1", "x2")),
           transforms = list(list(var = "x1", fn = "none"), list(var = "x2", fn = "none"), list(var = "w", fn = "ihs")))
  expect_true(term_key_prod("cov:x1", "cov:x2") %in% unlist(r2$coefs$rowKeys))
  expect_true(is.numeric(r2$coefs$getCell(rowKey = term_key_prod("cov:x1", "cov:x2"), "est")$value))
  # the same rows from .init() on zero rows
  z <- zero_init("poissonreg", dep = "yzi", covs = c("x1", "x2"), factors = "f1", exposure = "months", zeroInflated = TRUE,
                 inflCovs = c("x2", "w", "x1"), transforms = tr)
  expect_identical(unlist(z$coefs$rowKeys), keys)
})
