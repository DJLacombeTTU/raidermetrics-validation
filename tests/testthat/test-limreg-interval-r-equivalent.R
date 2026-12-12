# test-limreg-interval-r-equivalent.R
#
# Test I-9 (TOBIT_SPEC.md, Section 5; ID10): the "R equivalent" block of
# interval regression (CONVENTIONS 6.4) reproduces the analysis's tables. The
# code is read from R_EQUIVALENTS.md, "Interval regression in R", between its
# markers, exactly as a student would copy it; only its two settings (the
# standard errors, the weights) are set for each case. It is run on the
# bundled bands for the five SE and weight cases, and Coefficients, Scale,
# Model Fit and the average marginal effects of every statistic at the limits
# 0 and 15 are compared with the headless analysis's tables under the
# decision rule (expect_parity(), CONVENTIONS 7). The block calls
# survival::survreg(); survival is in R's own library, so it is reached with
# requireNamespace() and is not in DESCRIPTION. The two lines that make the
# bounds from a bracket code (I1-D13) are checked against the bands.

readme_block <- function(marker) {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == sprintf("<!-- r-equivalent-%s:begin -->", marker))
  end <- which(lines == sprintf("<!-- r-equivalent-%s:end -->", marker))
  expect_length(begin, 1)
  expect_length(end, 1)
  code <- lines[(begin + 1):(end - 1)]
  expect_identical(c(code[1], code[length(code)]), c("```r", "```"))
  code[2:(length(code) - 1)]
}

# The block with its two settings set; each setting line must appear once
set_block <- function(code, se, weights) {
  settings <- c(se = sprintf('se      <- "%s"', se), weights = sprintf("weights <- %s", if (weights) "TRUE" else "FALSE"))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  code
}

named <- function(x, nm) setNames(as.numeric(x), nm)

test_that("the R equivalent block reproduces the tables for every SE and weight case", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  code <- readme_block("intreg")
  # the margins' limits are named me_lower and me_upper, never lower or upper
  # (settled at the I1 approval)
  expect_length(grep("^me_lower <- 0; me_upper <- 15$", code), 1)
  expect_length(grep("\\b(lower|upper) *<-", code), 0)
  data <- read_sim_tobit()
  stats <- c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr")
  for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    se <- sub("pw_", "", case)
    weighted <- startsWith(case, "pw_")
    env <- new.env(parent = globalenv())
    env$data <- data
    utils::capture.output(suppressPackageStartupMessages(eval(parse(text = set_block(code, se, weighted)), envir = env)))
    res <- do.call(raidermetrics::intreg, c(list(data, lowerBound = "contrib_lo", upperBound = "contrib_hi", covs = c("x1", "x2"),
                                                 factors = "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                                                 weights = if (weighted) "w", meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE,
                                                 meUpper = 15), as.list(setNames(rep(TRUE, length(stats)), stats))))

    terms <- res$coefs$asDF$term
    src <- c(est = "estimate", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")
    for (col in names(src)) {
      expect_parity(named(env$coefs[[src[[col]]]], terms), named(res$coefs$asDF[[col]], terms),
                    paste(case, "coefficients", col), p_rule = col == "p")
      for (s in names(stats)) {
        expect_parity(named(env$ames[[s]][[src[[col]]]], terms[-1]), named(res[[stats[[s]]]]$asDF[[col]], terms[-1]),
                      paste(case, "AMEs", s, col), p_rule = col == "p")
      }
    }
    for (col in c("est", "se", "lower", "upper")) {
      expect_parity(named(env$scale[[src[[col]]]], c("lnsigma", "sigma")), named(res$scale$asDF[[col]], c("lnsigma", "sigma")),
                    paste(case, "scale", col))
    }
    mf <- res$modelFit$asDF
    fs <- c("n", "ll", "chi2", "df", if (!weighted) c("aic", "bic"))
    expect_parity(named(unlist(env$model_fit[fs]), fs), named(unlist(mf[fs]), fs), paste(case, "model fit"))
    expect_parity(c(p = env$model_fit$p), c(p = mf$p), paste(case, "model test p"), p_rule = TRUE)
  }
})

test_that("the two bracket lines rebuild the bands from their codes", {
  code <- readme_block("intreg-brackets")
  expect_length(code, 2)
  d <- read_sim_tobit()
  env <- new.env(parent = globalenv())
  env$data <- d
  env$data$contrib_band <- int_band_code(d)
  env$data$contrib_lo <- NULL
  env$data$contrib_hi <- NULL
  eval(parse(text = code), envir = env)
  expect_identical(env$data$contrib_lo, as.numeric(d$contrib_lo))
  expect_identical(env$data$contrib_hi, as.numeric(d$contrib_hi))
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives the
# AME on every statistic and the conditional effects of the analysis with the
# same terms (helper-readme-terms.R)
test_that("the R equivalent's interaction and transformation examples reproduce the analysis for every SE and weight case", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  code <- readme_block("intreg")
  terms <- readme_terms_block("r-equivalent-intreg-terms")
  data <- read_sim_tobit()
  stats <- c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr")
  for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    se <- sub("pw_", "", case)
    weighted <- startsWith(case, "pw_")
    env <- readme_terms_run(set_block(code, se, weighted), terms, data)
    run <- function(...) do.call(raidermetrics::intreg, c(list(data, lowerBound = "contrib_lo", upperBound = "contrib_hi",
      covs = c("x1", "x2"), factors = "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
      weights = if (weighted) "w", meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15),
      as.list(setNames(rep(TRUE, length(stats)), stats)), list(...)))
    r1 <- run(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), cme = TRUE, cmeFocal = "x1", cmeModerator = "x2",
              cmeValues = "-1 1")
    r2 <- run(transforms = list(list(var = "x1", fn = "ihs")))
    for (s in names(stats)) {
      readme_terms_expect(r1[[stats[[s]]]], "cov:x1", env$ame_interaction[[s]], paste(case, s, "AME, interaction"))
      for (i in 1:2)
        readme_terms_expect(r1$cme, sprintf("1|cov:x1|%d|%s", i, s), env$cme_interaction[[i]][[s]],
                            paste(case, s, "conditional effect", i))
      readme_terms_expect(r2[[stats[[s]]]], "cov:x1", env$ame_transformation[[s]], paste(case, s, "AME, transformation"))
    }
  }
})

# The module's link test against the block's linkTest matrix (rows hat,
# hatsq; estimate, se, z, p)
rt_expect_link <- function(l, m, label) {
  expect_length(l$notes, 0)
  a <- c(l$rows$estimate, l$rows$se, l$rows$z)
  e <- c(m[, "estimate"], m[, "se"], m[, "z"])
  names(a) <- names(e) <- paste(rep(c("estimate", "se", "z"), each = 2), c("hat", "hatsq"))
  expect_parity(a, e, paste(label, "link test"))
  expect_parity(stats::setNames(l$rows$p, c("hat", "hatsq")), stats::setNames(m[, "p"], c("hat", "hatsq")),
                paste(label, "link test p"), p_rule = TRUE)
}

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6): the block "Diagnostics", run
# after the main and terms blocks with their settings, gives R/limreg_diag.R's
# heteroskedasticity and CM tests (the bootstrap p-value exactly) and the
# link test of R/diag_link.R
test_that("the interval regression R equivalent's diagnostics reproduce the analysis's for every SE and weight case (1.2.0)", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "numDeriv")), "numDeriv is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  code <- readme_block("intreg")
  extra <- c(readme_terms_block("r-equivalent-intreg-terms"), readme_terms_block("r-equivalent-intreg-diag"))
  data <- read_sim_tobit()
  for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    se <- sub("pw_", "", case)
    weighted <- startsWith(case, "pw_")
    env <- readme_terms_run(set_block(code, se, weighted), extra, data)
    a <- list(data, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi",
              seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")
    dd <- do.call(limreg_diag_design, c(list(do.call(limreg_fit, c(a, list(marginStats = character(0))))), a))
    rt_expect_link(limreg_diag_link(dd), env$linkTest, case)
    h <- limreg_diag_het(dd)
    expect_parity(c(stat = h$stat, df = h$df), env$hetTest[c("stat", "df")], paste(case, "heteroskedasticity"))
    expect_parity(c(p = h$p), env$hetTest["p"], paste(case, "heteroskedasticity p"), p_rule = TRUE)
    cm <- limreg_diag_cm(dd)
    if (se == "cluster" || weighted) {
      expect_true(is.na(env$cmTest[["CM"]]) && is.na(cm$stat), label = paste(case, "CM blank"))
    } else {
      expect_parity(c(CM = cm$stat), env$cmTest["CM"], paste(case, "CM"))
      expect_identical(cm$p, env$cmTest[["p"]], label = paste(case, "the bootstrap p-value"))
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the interval regression R equivalent's plot grids reproduce the analysis's, every statistic (1.2.0)", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  code <- readme_block("intreg")
  extra <- c(readme_terms_block("r-equivalent-intreg-terms"), readme_terms_block("r-equivalent-intreg-grids"),
             readme_terms_block("r-equivalent-intreg-elas"))
  data <- read_sim_tobit()
  for (case in c("oim", "cluster", "pw_robust")) {
    se <- sub("pw_", "", case)
    weighted <- startsWith(case, "pw_")
    env <- readme_terms_run(set_block(code, se, weighted), extra, data)
    a <- list(data, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "contrib_lo", upperBound = "contrib_hi",
              lower = 0, upper = 15, seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")
    pc <- do.call(limreg_plot_context, c(list(do.call(limreg_fit, c(a, list(marginStats = character(0))))), a))
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(case, "margins grid"), scales = pc$scales)
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(case, "effect grid"), scales = pc$scales)
    re_elas_expect(pc, env$elasticities, case)
  }
})
