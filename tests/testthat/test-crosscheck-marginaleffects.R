# test-crosscheck-marginaleffects.R
#
# A cross-check of 1.1.0's marginal effects against two standard R packages
# (INTERACTIONS_SPEC.md, Section 10.11, X9 Part 3), on three headline cases
# with an interaction or a square:
#   - Linear Regression, y ~ x1 * x2 + f1 (Simulated OLS data), Robust (HC1);
#   - Binary Regression (logit), ybin ~ x1 + x2 + f1 + x1^2 + x1:x2 (Simulated
#     binary data), robust SEs;
#   - Poisson Regression, late_payments ~ x1 * f1 + x2 with months_observed
#     as the exposure (Simulated late payments), robust SEs.
# For each, the module's average marginal effects (covariates and factor
# levels), its conditional effects of x1 at the moderator's default values,
# and their differences from the first value are compared with
# marginaleffects: avg_slopes(), avg_slopes() on a counterfactual datagrid()
# by the moderator, and the same with hypothesis = difference ~ reference.
# The coefficients' robust SEs are compared with sandwich.
#
# The packages' own precision:
#   - marginaleffects differentiates numerically. X1 measured its slopes() at
#     the default step within 5.6e-7 to 7.1e-6 of the closed form, row by row
#     (INTERACTIONS_SPEC.md, Section 9.5, item 1). That is wider than
#     CONVENTIONS 7's 1e-6, so its values are judged at 7.1e-6 relative, with
#     CONVENTIONS 7's absolute fallback (1e-8) when the module's value is
#     below 1e-6. Its delta-method Jacobian uses numderiv = "richardson", as
#     the README's "Relation to R defaults" recommends: with the default
#     forward difference the Poisson case's SEs differ by up to 1.9e-5. On
#     these cases, at 2026-11-19, every value agreed within 3.6e-8.
#   - sandwich computes the robust variances analytically, so the SEs are
#     judged by CONVENTIONS 7's rule (expect_parity(), 1e-6 relative).
#
# Both packages come from the R validation library
# (validation/00_setup_r_validation_lib.R; RM_VALIDATION_LIB, or
# ../tools/r_validation_lib), as test-panelreg-r-equivalent.R takes plm, at
# the versions validation/r_validation_packages.csv pins. Neither is in
# DESCRIPTION. A package that is missing, or at another version, is an error,
# not a skip (CLAUDE.md, standing rule 5).

xc_tol <- 7.1e-6

xc_packages <- function() {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  pins <- utils::read.csv(testthat::test_path("..", "..", "validation", "r_validation_packages.csv"),
                          stringsAsFactors = FALSE)
  for (pkg in c("marginaleffects", "sandwich")) {
    if (!dir.exists(file.path(lib, pkg))) {
      stop(pkg, " is not in the R validation library ", lib, " (validation/00_setup_r_validation_lib.R)", call. = FALSE)
    }
  }
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()), .local_envir = parent.frame())
  for (pkg in c("marginaleffects", "sandwich")) {
    if (!requireNamespace(pkg, quietly = TRUE)) stop(pkg, " cannot be loaded from the R validation library", call. = FALSE)
    have <- as.character(getNamespaceVersion(pkg))
    pin <- pins$version[pins$package == pkg]
    if (length(pin) != 1 || package_version(have) != package_version(pin)) {
      stop(pkg, " ", have, " is loaded, but validation/r_validation_packages.csv pins ", pin, call. = FALSE)
    }
  }
}

# marginaleffects' values against the module's, at xc_tol
expect_xcheck <- function(actual, expected, label) {
  testthat::expect(length(actual) == length(expected) && length(expected) > 0,
                   sprintf("%s: %d values against %d", label, length(actual), length(expected)))
  if (length(actual) != length(expected)) return(invisible(FALSE))
  rel <- abs(actual - expected) / abs(actual)
  ok <- (rel <= xc_tol) | (abs(actual) < 1e-6 & abs(actual - expected) <= 1e-8)
  ok[is.na(ok)] <- FALSE
  worst <- which.max(ifelse(is.na(rel), Inf, rel))
  testthat::expect(all(ok), sprintf("%s: %d of %d values outside %g. Worst: module %s, marginaleffects %s (relative difference %s).",
                                    label, sum(!ok), length(ok), xc_tol, format(actual[worst], digits = 17),
                                    format(expected[worst], digits = 17), format(rel[worst], digits = 3)))
  invisible(all(ok))
}

# The AMEs, the conditional effects of x1 at the module's moderator values,
# and their differences from the first value
xc_effects <- function(m, fit, V, moderator, values, label) {
  a <- marginaleffects::avg_slopes(fit, variables = c("x1", "x2", "f1"), vcov = V, numderiv = "richardson")
  a <- as.data.frame(a)
  rows <- ifelse(a$term == "f1", paste0("f1: ", sub(" - .*$", "", a$contrast)), a$term)
  i <- match(rows, m$ame$label)
  expect_false(anyNA(i), info = paste(label, "AME rows"))
  expect_setequal(rows, m$ame$label)
  expect_xcheck(m$ame$estimate[i], a$estimate, paste(label, "AME"))
  expect_xcheck(m$ame$se[i], a$std.error, paste(label, "AME SE"))

  grid <- list(model = fit, grid_type = "counterfactual")
  grid[[moderator]] <- values
  nd <- do.call(marginaleffects::datagrid, grid)
  cm <- as.data.frame(marginaleffects::avg_slopes(fit, variables = "x1", newdata = nd, by = moderator,
                                                  vcov = V, numderiv = "richardson"))
  expect_identical(as.character(cm[[moderator]]), as.character(values))
  expect_xcheck(m$cme$estimate, cm$estimate, paste(label, "conditional effects"))
  expect_xcheck(m$cme$se, cm$std.error, paste(label, "conditional effects SE"))

  dif <- as.data.frame(marginaleffects::avg_slopes(fit, variables = "x1", newdata = nd, by = moderator, vcov = V,
                                                   numderiv = "richardson", hypothesis = difference ~ reference))
  expect_xcheck(m$cme_diff$estimate, dif$estimate, paste(label, "differences"))
  expect_xcheck(m$cme_diff$se, dif$std.error, paste(label, "differences SE"))
}

# The module's coefficient SEs against sandwich's, by position (both in the
# design's column order)
xc_coef_se <- function(m, V, label) {
  se <- sqrt(diag(V))
  expect_identical(length(se), nrow(m$coefs))
  expect_parity(setNames(m$coefs$se, m$coefs$label), setNames(unname(se), m$coefs$label), paste(label, "robust SEs"))
}

test_that("Linear Regression with x1 x x2: AMEs, conditional effects, differences and HC1 SEs match marginaleffects and sandwich", {
  xc_packages()
  d <- read_sim()
  m <- ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1", modelTerms = list("x1", "x2", "f1", c("x1", "x2")),
               ame = TRUE, cme = list(focal = "x1", moderator = "x2"), cmeDiff = TRUE)
  fit <- stats::lm(y ~ x1 * x2 + f1, data = d)
  V <- sandwich::vcovHC(fit, type = "HC1")
  expect_identical(m$coefs$label, c("Intercept", "x1", "x2", "f1: Middle income", "f1: High income", "x1 \u00D7 x2"))
  xc_coef_se(m, V, "linear")
  xc_effects(m, fit, V, "x2", m$cme$at_value, "linear")
})

test_that("Binary Regression (logit) with x1 squared and x1 x x2: AMEs, conditional effects, differences and robust SEs match", {
  xc_packages()
  d <- read_sim_binary()
  m <- binreg_fit(d, "ybin", c("x1", "x2"), "f1", link = "logit", seType = "robust",
                  modelTerms = list("x1", "x2", "f1", c("x1", "x1"), c("x1", "x2")),
                  cme = list(focal = "x1", moderator = "x2"), cmeDiff = TRUE)
  fit <- stats::glm(ybin ~ x1 + x2 + f1 + I(x1^2) + x1:x2, family = stats::binomial, data = d,
                    control = stats::glm.control(epsilon = 1e-14, maxit = 100))
  n <- nrow(d)
  # Stata's robust multiplier n / (n - 1) on HC0 (README, "Relation to R defaults")
  V <- sandwich::vcovHC(fit, type = "HC0") * n / (n - 1)
  expect_identical(m$coefs$label, c("Intercept", "x1", "x2", "f1: Middle income", "f1: High income",
                                    "x1\u00B2", "x1 \u00D7 x2"))
  xc_coef_se(m, V, "logit")
  xc_effects(m, fit, V, "x2", m$cme$at_value, "logit")
})

test_that("Poisson Regression with x1 x f1 and an exposure: AMEs, conditional effects, differences and robust SEs match", {
  xc_packages()
  d <- read_sim_count()
  m <- countreg_fit(d, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = "poisson",
                    seType = "robust", modelTerms = list("x1", "x2", "f1", c("x1", "f1")),
                    cme = list(focal = "x1", moderator = "f1"), cmeDiff = TRUE)
  fit <- stats::glm(late_payments ~ x1 + x2 + f1 + x1:f1 + offset(log(months_observed)), family = stats::poisson,
                    data = d, control = stats::glm.control(epsilon = 1e-14, maxit = 100))
  n <- nrow(d)
  V <- sandwich::vcovHC(fit, type = "HC0") * n / (n - 1)
  expect_identical(m$coefs$label, c("Intercept", "x1", "x2", "f1: Middle income", "f1: High income",
                                    "x1 \u00D7 f1: Middle income", "x1 \u00D7 f1: High income"))
  expect_identical(m$cme$at_level, levels(d$f1))
  xc_coef_se(m, V, "Poisson")
  xc_effects(m, fit, V, "f1", levels(d$f1), "Poisson")
})
