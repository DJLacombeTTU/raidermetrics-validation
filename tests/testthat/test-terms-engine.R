# test-terms-engine.R
#
# The term engine alone (INTERACTIONS_SPEC.md, Sections 2 and 11; phase X2):
# every term kind; keys, labels and order; the record's components and the
# derivatives against finite differences; collinear, empty-cell and repeated
# terms; the log's domain; names with any characters (the edge matrix's G15
# names); zero rows (.init()); and, with no terms, 1.0.0's prep_design() and
# ols_terms() exactly. The engine is not used by any analysis until X3.
# Non-ASCII characters are written as escapes (test-ascii.R).

times <- paste0(" ", intToUtf8(0xD7), " ")
sq <- intToUtf8(0xB2)

# Synthetic data: every f1 x f2 cell filled; x1 and w positive
te_data <- function() {
  set.seed(74110201)
  n <- 60
  data.frame(
    y = stats::rnorm(n),
    x1 = stats::runif(n, 0.5, 3),
    x2 = stats::rnorm(n),
    w = stats::rexp(n) + 0.1,
    z = stats::rnorm(n),
    b = rep(c(0, 1), length.out = n),
    f1 = factor(rep(c("Low", "Mid", "High"), length.out = n), levels = c("Low", "Mid", "High")),
    f2 = factor(rep(c("A", "B", "C"), each = n / 3), levels = c("A", "B", "C")),
    stringsAsFactors = FALSE
  )
}
te_sample <- function(d, covs, factors, dep = "y") prep_sample(d, dep, covs, factors, NULL, FALSE)
te_design <- function(d, covs, factors, model_terms = NULL, transforms = NULL, perfect = list()) {
  terms_design(te_sample(d, covs, factors), d, perfect, model_terms, transforms)
}
te_codes <- function(p) vapply(p$notes, function(x) x$code, character(1))

test_that("with no terms, the engine returns prep_design()'s value and ols_terms()'s rows exactly", {
  d <- te_data()
  d$f1[3] <- NA
  s <- prep_sample(d, "y", c("x1", "x2"), c("f1", "f2"), NULL, FALSE)
  p <- terms_design(s, d)
  expect_false(is.null(p$record))
  q <- p
  q$record <- NULL
  expect_identical(q, prep_design(s, d))
  expect_identical(terms_rows(c("x1", "x2"), c("f1", "f2"), ols_factor_levels(d, c("f1", "f2")))$rows,
                   ols_terms(c("x1", "x2"), c("f1", "f2"), ols_factor_levels(d, c("f1", "f2"))))
  # main effects listed explicitly, in another order, give the same design
  r <- terms_design(s, d, model_terms = list("f2", "x2", "f1", "x1"))
  r$record <- NULL
  expect_identical(r, q)
  # transforms all "none" change nothing
  r <- terms_design(s, d, transforms = c(x1 = "none", x2 = "none"))
  r$record <- NULL
  expect_identical(r, q)
  # weights, clusters, a changed reference, an absent level, perfect levels
  dd <- d
  dd$f1[dd$f1 == "Low"] <- NA
  dd$f2 <- factor(as.character(dd$f2), levels = c("A", "B", "C", "D"))
  s2 <- prep_sample(dd, "y", "x1", c("f1", "f2"), "f2", TRUE, weights = "w")
  s2b <- prep_subset(s2, s2$xfac$f2 != "C")
  for (perfect in list(list(), list(f2 = "C"))) {
    p2 <- terms_design(s2b, dd, perfect)
    p2$record <- NULL
    expect_identical(p2, prep_design(s2b, dd, perfect))
  }
  # no factors; no covariates
  p3 <- terms_design(prep_sample(d, "y", "x1", NULL, NULL, FALSE), d)
  p3$record <- NULL
  expect_identical(p3, prep_design(prep_sample(d, "y", "x1", NULL, NULL, FALSE), d))
  p4 <- terms_design(prep_sample(d, "y", NULL, "f1", NULL, FALSE), d)
  p4$record <- NULL
  expect_identical(p4, prep_design(prep_sample(d, "y", NULL, "f1", NULL, FALSE), d))
})

test_that("every term kind builds its columns, keys, labels and kinds, in the specified order", {
  d <- te_data()
  mt <- list("f1", "x2", "x1", c("x1", "x2"), c("f1", "x2"), c("x2", "f2"), c("f1", "f2"), c("x1", "x1"), "f2")
  p <- te_design(d, c("x1", "x2"), c("f1", "f2"), mt)
  k_mid <- term_key_fac("f1", "Mid"); k_high <- term_key_fac("f1", "High")
  k_b <- term_key_fac("f2", "B"); k_c <- term_key_fac("f2", "C")
  keys <- c("intercept", "cov:x1", "cov:x2", k_mid, k_high, k_b, k_c,
            term_key_prod("cov:x1", "cov:x2"),
            term_key_prod(k_mid, "cov:x2"), term_key_prod(k_high, "cov:x2"),
            term_key_prod("cov:x2", k_b), term_key_prod("cov:x2", k_c),
            term_key_prod(k_mid, k_b), term_key_prod(k_mid, k_c), term_key_prod(k_high, k_b), term_key_prod(k_high, k_c),
            "sq:cov:x1")
  expect_identical(p$col_keys, keys)
  expect_identical(colnames(p$X), keys)
  expect_identical(p$terms$key, keys)
  expect_identical(p$terms$label, c("Intercept", "x1", "x2", "f1: Mid", "f1: High", "f2: B", "f2: C",
                                    paste0("x1", times, "x2"),
                                    paste0("f1: Mid", times, "x2"), paste0("f1: High", times, "x2"),
                                    paste0("x2", times, "f2: B"), paste0("x2", times, "f2: C"),
                                    paste0("f1: Mid", times, "f2: B"), paste0("f1: Mid", times, "f2: C"),
                                    paste0("f1: High", times, "f2: B"), paste0("f1: High", times, "f2: C"),
                                    paste0("x1", sq)))
  expect_identical(p$terms$type, c("intercept", "covariate", "covariate", rep("factor", 4), rep("product", 9), "square"))
  expect_identical(p$record$columns$kind, c("intercept", "covariate", "covariate", rep("level", 4), rep("product", 9), "square"))
  expect_true(all(is.na(p$terms$omit_reason)))
  # the values
  X <- p$X
  expect_identical(X[, "intercept"], rep(1, 60))
  expect_identical(X[, "cov:x1"], d$x1)
  expect_identical(X[, keys[8]], d$x1 * d$x2)
  expect_identical(X[, keys[9]], as.numeric(d$f1 == "Mid") * d$x2)
  expect_identical(X[, keys[12]], d$x2 * as.numeric(d$f2 == "C"))
  expect_identical(X[, keys[16]], as.numeric(d$f1 == "High") * as.numeric(d$f2 == "C"))
  expect_identical(X[, "sq:cov:x1"], d$x1 * d$x1)
  # the terms and the columns each belongs to
  expect_identical(p$record$terms$key, c("intercept", "cov:x1", "cov:x2", term_key_factor("f1"), term_key_factor("f2"),
                                         term_key_prod("cov:x1", "cov:x2"), term_key_prod(term_key_factor("f1"), "cov:x2"),
                                         term_key_prod("cov:x2", term_key_factor("f2")),
                                         term_key_prod(term_key_factor("f1"), term_key_factor("f2")), "sq:cov:x1"))
  expect_identical(p$record$terms$kind, c("intercept", "main", "main", "main", "main", "product", "product", "product", "product", "square"))
  expect_identical(p$record$terms$label[6:10], c(paste0("x1", times, "x2"), paste0("f1", times, "x2"),
                                                  paste0("x2", times, "f2"), paste0("f1", times, "f2"), paste0("x1", sq)))
  expect_identical(p$record$columns$term[p$record$columns$key == keys[13]], term_key_prod(term_key_factor("f1"), term_key_factor("f2")))
  expect_identical(sum(p$record$columns$term == term_key_factor("f1")), 2L)
  expect_identical(p$record$terms$variables[[8]], c("x2", "f2"))
  expect_false(any(c("hierarchy", "cell_empty") %in% te_codes(p)))
})

test_that("log and IHS covariates replace the covariate everywhere it appears", {
  d <- te_data()
  mt <- list("x1", "x2", "f1", c("x1", "x2"), c("x1", "x1"), c("f1", "x2"), c("x2", "x2"))
  p <- te_design(d, c("x1", "x2"), "f1", mt, c(x1 = "log", x2 = "ihs"))
  k_mid <- term_key_fac("f1", "Mid")
  expect_identical(p$col_keys, c("intercept", "log:x1", "ihs:x2", k_mid, term_key_fac("f1", "High"),
                                 term_key_prod("log:x1", "ihs:x2"), "sq:log:x1",
                                 term_key_prod(k_mid, "ihs:x2"), term_key_prod(term_key_fac("f1", "High"), "ihs:x2"),
                                 "sq:ihs:x2"))
  expect_identical(p$terms$label, c("Intercept", "ln(x1)", "asinh(x2)", "f1: Mid", "f1: High",
                                    paste0("ln(x1)", times, "asinh(x2)"), paste0("ln(x1)", sq),
                                    paste0("f1: Mid", times, "asinh(x2)"), paste0("f1: High", times, "asinh(x2)"),
                                    paste0("asinh(x2)", sq)))
  X <- p$X
  expect_identical(X[, "log:x1"], log(d$x1))
  expect_identical(X[, "ihs:x2"], asinh(d$x2))
  expect_equal(X[, "ihs:x2"], log(d$x2 + sqrt(d$x2^2 + 1)), tolerance = 1e-14)
  expect_identical(X[, 6], log(d$x1) * asinh(d$x2))
  expect_identical(X[, "sq:log:x1"], log(d$x1) * log(d$x1))
  expect_identical(X[, 8], as.numeric(d$f1 == "Mid") * asinh(d$x2))
  # the components: (variable, form, level, transform)
  comp <- p$record$components
  expect_identical(comp[["log:x1"]], data.frame(variable = "x1", form = "value", level = NA_character_, transform = "log",
                                                stringsAsFactors = FALSE))
  expect_identical(comp[[k_mid]], data.frame(variable = "f1", form = "indicator", level = "Mid", transform = NA_character_,
                                             stringsAsFactors = FALSE))
  expect_identical(comp[[p$col_keys[6]]]$variable, c("x1", "x2"))
  expect_identical(comp[[p$col_keys[6]]]$transform, c("log", "ihs"))
  expect_identical(comp[["sq:log:x1"]]$variable, c("x1", "x1"))
  expect_identical(comp[[p$col_keys[8]]]$form, c("indicator", "value"))
  expect_identical(comp[[p$col_keys[8]]]$level, c("Mid", NA))
  expect_identical(comp[["intercept"]]$variable, character(0))
  expect_identical(p$record$transforms, c(x1 = "log", x2 = "ihs"))
  # terms_values() reproduces X from the record
  expect_identical(terms_values(p$record, list(x1 = d$x1, x2 = d$x2), list(f1 = d$f1)), X)
})

test_that("each column's derivative agrees with finite differences, for every transformation", {
  d <- te_data()
  d$x2 <- abs(d$x2) + 0.5  # positive, for the log
  mt <- list("x1", "x2", "z", "f1", c("x1", "x2"), c("x1", "x1"), c("f1", "x2"), c("x2", "z"), c("z", "z"), c("x2", "x2"))
  for (tr in list(c(x1 = "none", x2 = "none", z = "none"), c(x1 = "log", x2 = "ihs", z = "none"),
                  c(x1 = "ihs", x2 = "log", z = "ihs"))) {
    p <- te_design(d, c("x1", "x2", "z"), "f1", mt, tr)
    xc <- list(x1 = d$x1, x2 = d$x2, z = d$z)
    xf <- list(f1 = d$f1)
    for (v in c("x1", "x2", "z")) {
      D <- terms_derivative(p$record, xc, xf, v)
      expect_identical(dim(D), dim(p$X))
      expect_identical(colnames(D), p$col_keys)
      h <- 1e-5 * pmax(1, abs(xc[[v]]))
      up <- xc; up[[v]] <- xc[[v]] + h
      dn <- xc; dn[[v]] <- xc[[v]] - h
      fd <- (terms_values(p$record, up, xf) - terms_values(p$record, dn, xf)) / (2 * h)
      expect_lt(max(abs(D - fd) / pmax(1, abs(D))), 1e-7, label = paste(v, paste(tr, collapse = " ")))
      # the columns without v, and every indicator, have derivative 0
      without <- !vapply(p$col_keys, function(k) v %in% p$record$components[[k]]$variable, TRUE)
      expect_true(all(D[, without] == 0))
    }
    # the square's derivative is 2 t(x) t'(x)
    t1 <- switch(tr[["x1"]], none = d$x1, log = log(d$x1), ihs = asinh(d$x1))
    dt1 <- switch(tr[["x1"]], none = 1, log = 1 / d$x1, ihs = 1 / sqrt(d$x1^2 + 1))
    sk <- paste0("sq:", terms_cov_key("x1", tr[["x1"]]))
    expect_equal(terms_derivative(p$record, xc, xf, "x1")[, sk], 2 * t1 * dt1, tolerance = 1e-14)
  }
})

test_that("main effects come first in 1.0.0's order, declared terms in their own order", {
  d <- te_data()
  p <- te_design(d, c("x2", "x1"), c("f2", "f1"), list(c("x1", "x2"), "f1", "x1", c("x2", "x2"), "f2", "x2"))
  expect_identical(p$col_keys[1:7], c("intercept", "cov:x2", "cov:x1", term_key_fac("f2", "B"), term_key_fac("f2", "C"),
                                      term_key_fac("f1", "Mid"), term_key_fac("f1", "High")))
  expect_identical(p$col_keys[8:9], c(term_key_prod("cov:x1", "cov:x2"), "sq:cov:x2"))
  # the order of a product's variables sets its key, label and level order
  q <- te_design(d, c("x1", "x2"), c("f1", "f2"), list("x1", "f1", "f2", c("f2", "f1")))
  expect_identical(q$col_keys[7:10], c(term_key_prod(term_key_fac("f2", "B"), term_key_fac("f1", "Mid")),
                                      term_key_prod(term_key_fac("f2", "B"), term_key_fac("f1", "High")),
                                      term_key_prod(term_key_fac("f2", "C"), term_key_fac("f1", "Mid")),
                                      term_key_prod(term_key_fac("f2", "C"), term_key_fac("f1", "High"))))
  expect_identical(q$terms$label[7], paste0("f2: B", times, "f1: Mid"))
  # a covariate in the box but in no term enters no column
  expect_false("cov:x2" %in% q$col_keys)
})

test_that("a term without its main effects is estimated, with the hierarchy note", {
  d <- te_data()
  p <- te_design(d, c("x1", "x2"), "f1", list("x1", c("x1", "x2"), c("f1", "x2")))
  h <- p$notes[te_codes(p) == "hierarchy"]
  # one note per variable of a term without its main effect
  expect_identical(vapply(h, function(x) x$data$variable, ""), c("x2", "f1", "x2"))
  expect_identical(h[[1]]$data$variables, c("x1", "x2"))
  expect_identical(h[[1]]$data$label, paste0("x1", times, "x2"))
  expect_identical(h[[3]]$data$label, paste0("f1", times, "x2"))
  # the factor-level columns of the product keep the first level as reference
  expect_identical(p$col_keys, c("intercept", "cov:x1", term_key_prod("cov:x1", "cov:x2"),
                                 term_key_prod(term_key_fac("f1", "Mid"), "cov:x2"),
                                 term_key_prod(term_key_fac("f1", "High"), "cov:x2")))
  expect_identical(p$reference_levels, c(f1 = "Low"))
  # a square without its main effect: one note
  q <- te_design(d, "x1", NULL, list(c("x1", "x1")))
  expect_identical(sum(te_codes(q) == "hierarchy"), 1L)
  expect_identical(q$col_keys, c("intercept", "sq:cov:x1"))
})

test_that("a changed reference, an absent level and perfect levels carry into the products", {
  d <- te_data()
  d$f1[d$f1 == "Low"] <- "Mid"           # Low absent: Mid becomes the reference
  d$f2[d$f1 == "High" & d$f2 == "B"] <- "A"  # the cell (High, B) empty
  p <- te_design(d, "x2", c("f1", "f2"), list("x2", "f1", "f2", c("f1", "x2"), c("f1", "f2")))
  r <- setNames(p$terms$omit_reason, p$terms$label)
  expect_identical(unname(r[c("f1: Mid", "f1: High")]), c("reference", NA))
  expect_identical(unname(r[paste0(c("f1: Mid", "f1: High"), times, "x2")]), c("reference", NA))
  expect_identical(unname(r[paste0("f1: Mid", times, c("f2: B", "f2: C"))]), c("reference", "reference"))
  expect_identical(unname(r[paste0("f1: High", times, c("f2: B", "f2: C"))]), c("cell_empty", NA))
  expect_identical(p$reference_levels, c(f1 = "Mid", f2 = "A"))
  expect_true(all(c("reference_changed", "cell_empty") %in% te_codes(p)))
  ce <- p$notes[[match("cell_empty", te_codes(p))]]$data
  expect_identical(ce$factors, c("f1", "f2"))
  expect_identical(ce$levels, c("High", "B"))
  expect_identical(ce$label, paste0("f1: High", times, "f2: B"))
  expect_false(term_key_prod(term_key_fac("f1", "High"), term_key_fac("f2", "B")) %in% p$col_keys)
  expect_identical(p$record$columns$in_X, is.na(p$record$columns$omit_reason))
  # a level absent from the data: absent in the products too
  d2 <- te_data()
  d2$f1 <- factor(as.character(d2$f1), levels = c("Low", "Mid", "High", "Top"))
  q <- te_design(d2, "x2", "f1", list("x2", "f1", c("f1", "x2")))
  expect_identical(q$terms$omit_reason[q$terms$label == paste0("f1: Top", times, "x2")], "absent")
  # perfect levels: omitted as perfect in the products, with no levels_absent note for them
  s <- te_sample(d2, "x2", "f1")
  s <- prep_subset(s, s$xfac$f1 != "High")
  q2 <- terms_design(s, d2, list(f1 = "High"), list("x2", "f1", c("f1", "x2")))
  expect_identical(q2$terms$omit_reason[q2$terms$label == paste0("f1: High", times, "x2")], "perfect")
  expect_identical(q2$notes[[match("levels_absent", te_codes(q2))]]$data$levels, "Top")
  # a factor-level x covariate column zero in every row of the level
  d3 <- te_data()
  d3$x2[d3$f1 == "High"] <- 0
  q3 <- te_design(d3, "x2", "f1", list("x2", "f1", c("f1", "x2")))
  expect_identical(q3$terms$omit_reason[q3$terms$label == paste0("f1: High", times, "x2")], "cell_empty")
  ce3 <- q3$notes[[match("cell_empty", te_codes(q3))]]$data
  expect_identical(ce3$covariate, "x2")
})

test_that("collinear squares and products are left to the QR rule, which drops the later column", {
  d <- te_data()
  p <- te_design(d, c("b", "x2"), NULL, list("b", "x2", c("b", "b")))
  expect_true("sq:cov:b" %in% p$col_keys)
  cc <- collinear_columns(p$X, p$col_keys)
  expect_identical(cc$collinear, "sq:cov:b")
  # a product equal to a main effect (b x b2 with b2 = b), and two collinear products
  d$b2 <- d$b
  d$x3 <- 2 * d$x2
  q <- te_design(d, c("b", "b2", "x2", "x3"), NULL, list("b", "x2", c("b", "b2"), c("b", "x2"), c("b", "x3")))
  cq <- collinear_columns(q$X, q$col_keys)
  expect_identical(cq$collinear, c(term_key_prod("cov:b", "cov:b2"), term_key_prod("cov:b", "cov:x3")))
})

test_that("a repeated term is rejected, in either order of its variables", {
  d <- te_data()
  expect_reject(te_design(d, c("x1", "x2"), NULL, list("x1", "x2", c("x1", "x2"), c("x2", "x1"))), "term_repeated")
  expect_reject(te_design(d, c("x1", "x2"), NULL, list("x1", "x2", c("x1", "x2"), c("x1", "x2"))), "term_repeated")
  expect_reject(te_design(d, c("x1", "x2"), NULL, list("x1", "x1")), "term_repeated")
  expect_reject(te_design(d, "x1", NULL, list("x1", c("x1", "x1"), c("x1", "x1"))), "term_repeated")
  e <- expect_reject(te_design(d, "x1", "f1", list("x1", "f1", c("f1", "x1"), c("x1", "f1"))), "term_repeated")
  expect_identical(e$data$label, paste0("x1", times, "f1"))
})

test_that("malformed terms and transformations are rejected, and a term's missing variable is left out with a note", {
  d <- te_data()
  # a term of more than two variables, before a missing variable is left out (D5e-F-05)
  e3 <- expect_reject(te_design(d, "x1", "f1", list(c("x1", "x2", "f1"))), "term_too_many")
  expect_identical(e3$data$variables, c("x1", "x2", "f1"))
  expect_identical(e3$data$label, paste0("x1", times, "x2", times, "f1"))
  expect_reject(te_design(d, "x1", "f1", list("x1", c("x1", "x1", "x1", "x1"))), "term_too_many")
  expect_reject(te_design(d, "x1", "f1", list(character(0))), "bad_argument")
  expect_reject(te_design(d, "x1", "f1", list("x1", c("f1", "f1"))), "factor_square")
  expect_reject(te_design(d, "x1", "f1", "x1"), "bad_argument")
  expect_reject(te_design(d, "x1", "f1", transforms = c(x1 = "sqrt")), "bad_argument")
  expect_reject(te_design(d, "x1", "f1", transforms = c(f1 = "log")), "bad_argument")
  expect_reject(te_design(d, "x1", "f1", transforms = c(x9 = "log")), "bad_argument")
  p <- te_design(d, "x1", "f1", list("x1", "f1", c("x1", "x2")))
  n <- p$notes[[match("term_variable_missing", te_codes(p))]]$data
  expect_identical(n$variables, c("x1", "x2"))
  expect_identical(n$missing, "x2")
  expect_identical(p$col_keys, c("intercept", "cov:x1", term_key_fac("f1", "Mid"), term_key_fac("f1", "High")))
})

test_that("a log covariate with values at or below 0 among the rows used is rejected; the IHS accepts them", {
  d <- te_data()
  d$x1[c(4, 9)] <- c(0, -1)
  e <- expect_reject(te_design(d, "x1", NULL, list("x1"), c(x1 = "log")), "log_domain")
  expect_identical(e$data$variable, "x1")
  expect_identical(e$data$n, 2L)
  # a row dropped by listwise deletion does not count
  d$y[9] <- NA
  e <- expect_reject(te_design(d, "x1", NULL, list("x1"), c(x1 = "log")), "log_domain")
  expect_identical(e$data$n, 1L)
  d$y[4] <- NA
  p <- te_design(d, "x1", NULL, list("x1"), c(x1 = "log"))
  expect_identical(p$n, 58L)
  # the IHS
  d <- te_data()
  d$x1[c(4, 9)] <- c(0, -1)
  q <- te_design(d, "x1", NULL, list("x1", c("x1", "x1")), c(x1 = "ihs"))
  expect_identical(q$X[c(4, 9), "ihs:x1"], c(0, asinh(-1)))
  # a covariate set to log is checked wherever it is used, a product included
  expect_reject(te_design(d, c("x1", "x2"), NULL, list("x2", c("x1", "x2")), c(x1 = "log")), "log_domain")
})

test_that("names with any characters give unique keys, the right labels and the right columns (the G15 names)", {
  sets <- list(
    c(c1 = "x 1", c2 = "x 2", f = "f 1"),
    c(c1 = "x1-(%)", c2 = "x2/$", f = "f1[a]"),
    c(c1 = intToUtf8(c(97, 241, 111)), c2 = intToUtf8(c(103, 114, 246, 223, 101)), f = intToUtf8(c(25910, 20837))),
    c(c1 = strrep("covariate_one_", 5), c2 = strrep("covariate_two_", 5), f = strrep("factor_", 9)),
    c(c1 = "TRUE", c2 = "NA", f = "function"),
    c(c1 = "x 1", c2 = "x.1", f = "if"),
    c(c1 = "(Intercept)", c2 = "y", f = "intercept"),
    c(c1 = "cov:a", c2 = "prod:3:x", f = "fac:1:")
  )
  d0 <- te_data()
  for (nm in sets) {
    d <- data.frame(dep = d0$y, a = d0$x1, b = d0$x2, g = d0$f1)
    names(d) <- c("dep_v", nm[["c1"]], nm[["c2"]], nm[["f"]])
    if (nm[["c2"]] == "y") names(d)[1] <- "outcome"
    dep <- names(d)[1]
    levels(d[[nm[["f"]]]]) <- c("Low", "Mid: two", intToUtf8(c(72, 105, 233)))
    mt <- list(nm[["c1"]], nm[["c2"]], nm[["f"]], c(nm[["c1"]], nm[["c2"]]), c(nm[["f"]], nm[["c2"]]), c(nm[["c1"]], nm[["c1"]]))
    p <- terms_design(prep_sample(d, dep, unname(nm[c("c1", "c2")]), nm[["f"]], NULL, FALSE), d, model_terms = mt,
                      transforms = setNames("log", nm[["c1"]]))
    expect_false(anyDuplicated(p$col_keys) > 0)
    expect_identical(length(p$col_keys), 9L)
    lab1 <- paste0("ln(", nm[["c1"]], ")")
    expect_identical(p$terms$label[c(2, 3, 6, 7, 9)], c(lab1, nm[["c2"]], paste0(lab1, times, nm[["c2"]]),
                                                      paste0(nm[["f"]], ": Mid: two", times, nm[["c2"]]), paste0(lab1, sq)))
    expect_identical(unname(p$X[, 6]), log(d[[nm[["c1"]]]]) * d[[nm[["c2"]]]])
    expect_identical(unname(p$X[, 8]), as.numeric(d[[nm[["f"]]]] == levels(d[[nm[["f"]]]])[3]) * d[[nm[["c2"]]]])
    # the derivative finds its variable by name
    D <- terms_derivative(p$record, setNames(list(d[[nm[["c1"]]]], d[[nm[["c2"]]]]), unname(nm[c("c1", "c2")])),
                          setNames(list(d[[nm[["f"]]]]), nm[["f"]]), nm[["c2"]])
    expect_identical(unname(D[, 6]), log(d[[nm[["c1"]]]]))
  }
})

test_that("on zero rows, terms_rows() gives the rows the engine gives on the full data", {
  d <- te_data()
  d$f1 <- factor(as.character(d$f1), levels = c("Low", "Mid", "High"), ordered = TRUE)
  mt <- list("x1", "f1", "f2", c("x1", "x2"), c("f1", "x1"), c("f1", "f2"), c("x2", "x2"))
  tr <- c(x2 = "ihs")
  full <- te_design(d, c("x1", "x2"), c("f1", "f2"), mt, tr)
  z <- d[0, , drop = FALSE]
  rows <- terms_rows(c("x1", "x2"), c("f1", "f2"), ols_factor_levels(z, c("f1", "f2")), mt, tr)
  expect_identical(rows$rows, full$terms[c("key", "label", "type", "variable", "level")])
  expect_identical(rows$record$components, full$record$components)
  expect_identical(rows$record$terms, full$record$terms)
  expect_identical(rows$record$columns[c("key", "label", "kind", "term")], full$record$columns[c("key", "label", "kind", "term")])
})
