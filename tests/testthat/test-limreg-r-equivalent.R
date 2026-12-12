# test-limreg-r-equivalent.R
#
# Test 9 (TOBIT_SPEC.md, Section 5; T1-D6): the "R equivalent" blocks
# (CONVENTIONS 6.4) reproduce the Tobit and truncated regression analyses'
# tables. The code is read from R_EQUIVALENTS.md, "Tobit and truncated regression in
# R", between its markers, exactly as a student would copy it; only its two
# settings (the standard errors, the weights) are set for each case. Each
# block is run on its bundled data for the five SE and weight cases, and
# Coefficients, Scale, Model Fit and the average marginal effects of every
# statistic are compared with the headless analyses' tables under the
# decision rule (expect_parity(), CONVENTIONS 7). The Tobit block calls
# survival::survreg(); survival is in R's own library, so it is reached with
# requireNamespace() and is not in DESCRIPTION.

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

test_that("the R equivalent blocks reproduce the tables, both models and every SE case", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  for (model in c("tobit", "truncated")) {
    code <- readme_block(model)
    data <- if (model == "tobit") read_sim_tobit() else read_sim_truncated()
    stats <- if (model == "tobit") c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr") else c(xb = "meXb", e = "meE", pr = "mePr")
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- new.env(parent = globalenv())
      env$data <- data
      utils::capture.output(suppressPackageStartupMessages(eval(parse(text = set_block(code, se, weighted)), envir = env)))
      args <- c(list(data, covs = c("x1", "x2"), factors = "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                     weights = if (weighted) "w"), as.list(setNames(rep(TRUE, length(stats)), stats)))
      res <- if (model == "tobit") do.call(raidermetrics::tobitreg, c(list(dep = "contrib_pct", upperOn = TRUE, upper = 15), args))
             else do.call(raidermetrics::truncatedreg, c(list(dep = "assets_k", lower = 250), args))

      terms <- res$coefs$asDF$term
      src <- c(est = "estimate", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")
      for (col in names(src)) {
        expect_parity(named(env$coefs[[src[[col]]]], terms), named(res$coefs$asDF[[col]], terms),
                      paste(label, "coefficients", col), p_rule = col == "p")
        for (s in names(stats)) {
          expect_parity(named(env$ames[[s]][[src[[col]]]], terms[-1]), named(res[[stats[[s]]]]$asDF[[col]], terms[-1]),
                        paste(label, "AMEs", s, col), p_rule = col == "p")
        }
      }
      for (col in c("est", "se", "lower", "upper")) {
        expect_parity(named(env$scale[[src[[col]]]], c("lnsigma", "sigma")), named(res$scale$asDF[[col]], c("lnsigma", "sigma")),
                      paste(label, "scale", col))
      }
      mf <- res$modelFit$asDF
      fs <- c("n", "ll", "chi2", "df", if (!weighted) c("aic", "bic"))
      expect_parity(named(unlist(env$model_fit[fs]), fs), named(unlist(mf[fs]), fs), paste(label, "model fit"))
      expect_parity(c(p = env$model_fit$p), c(p = mf$p), paste(label, "model test p"), p_rule = TRUE)
    }
  }
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the blocks "Interactions and
# transformations", each run after its model's block with its settings, give
# the AME on every statistic and the conditional effects of the analysis with
# the same terms (helper-readme-terms.R)
test_that("the R equivalents' interaction and transformation examples reproduce the analyses, both models and every SE case", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  for (model in c("tobit", "truncated")) {
    code <- readme_block(model)
    terms <- readme_terms_block(sprintf("r-equivalent-%s-terms", model))
    data <- if (model == "tobit") read_sim_tobit() else read_sim_truncated()
    stats <- if (model == "tobit") c(xb = "meXb", ystar = "meYstar", e = "meE", pr = "mePr") else c(xb = "meXb", e = "meE", pr = "mePr")
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- readme_terms_run(set_block(code, se, weighted), terms, data)
      args <- c(list(data, covs = c("x1", "x2"), factors = "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                     weights = if (weighted) "w"), as.list(setNames(rep(TRUE, length(stats)), stats)))
      run <- function(...) if (model == "tobit") do.call(raidermetrics::tobitreg, c(list(dep = "contrib_pct", upperOn = TRUE, upper = 15), args, list(...)))
                           else do.call(raidermetrics::truncatedreg, c(list(dep = "assets_k", lower = 250), args, list(...)))
      r1 <- run(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), cme = TRUE, cmeFocal = "x1", cmeModerator = "x2",
                cmeValues = "-1 1")
      r2 <- run(transforms = list(list(var = "x1", fn = "ihs")))
      for (s in names(stats)) {
        readme_terms_expect(r1[[stats[[s]]]], "cov:x1", env$ame_interaction[[s]], paste(label, s, "AME, interaction"))
        for (i in 1:2)
          readme_terms_expect(r1$cme, sprintf("1|cov:x1|%d|%s", i, s), env$cme_interaction[[i]][[s]],
                              paste(label, s, "conditional effect", i))
        readme_terms_expect(r2[[stats[[s]]]], "cov:x1", env$ame_transformation[[s]], paste(label, s, "AME, transformation"))
      }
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

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6): the blocks "Diagnostics" (Tobit:
# heteroskedasticity, the CM test with its bootstrap, the link test) and "The
# link test" (truncated), each run after its model's main and terms blocks
# with their settings, give R/limreg_diag.R's and R/diag_link.R's values;
# the bootstrap p-value exactly (the same draws)
test_that("the Tobit and truncated R equivalents' diagnostics reproduce the analyses' (1.2.0)", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "numDeriv")), "numDeriv is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  for (model in c("tobit", "truncated")) {
    code <- readme_block(model)
    extra <- c(readme_terms_block(sprintf("r-equivalent-%s-terms", model)), readme_terms_block(sprintf("r-equivalent-%s-diag", model)))
    data <- if (model == "tobit") read_sim_tobit() else read_sim_truncated()
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- readme_terms_run(set_block(code, se, weighted), extra, data)
      a <- c(if (model == "tobit") list(data, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15) else
               list(data, "assets_k", c("x1", "x2"), "f1", model = "truncated", lower = 250),
             list(seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w"))
      dd <- do.call(limreg_diag_design, c(list(do.call(limreg_fit, c(a, list(marginStats = character(0))))), a))
      rt_expect_link(limreg_diag_link(dd), env$linkTest, label)
      if (model == "truncated") next
      h <- limreg_diag_het(dd)
      expect_parity(c(stat = h$stat, df = h$df), env$hetTest[c("stat", "df")], paste(label, "heteroskedasticity"))
      expect_parity(c(p = h$p), env$hetTest["p"], paste(label, "heteroskedasticity p"), p_rule = TRUE)
      cm <- limreg_diag_cm(dd)
      if (se == "cluster" || weighted) {
        expect_true(is.na(env$cmTest[["CM"]]) && is.na(cm$stat), label = paste(label, "CM blank"))
      } else {
        expect_parity(c(CM = cm$stat), env$cmTest["CM"], paste(label, "CM"))
        expect_identical(cm$p, env$cmTest[["p"]], label = paste(label, "the bootstrap p-value"))
      }
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Tobit and truncated R equivalents' plot grids reproduce the analyses', every statistic (1.2.0)", {
  skip_if_not(requireNamespace("survival", quietly = TRUE), "survival (R's own library) is not available")
  for (model in c("tobit", "truncated")) {
    code <- readme_block(model)
    extra <- c(readme_terms_block(sprintf("r-equivalent-%s-terms", model)), readme_terms_block(sprintf("r-equivalent-%s-grids", model)),
               readme_terms_block(sprintf("r-equivalent-%s-elas", model)))
    data <- if (model == "tobit") read_sim_tobit() else read_sim_truncated()
    for (case in c("oim", "cluster", "pw_robust")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      env <- readme_terms_run(set_block(code, se, weighted), extra, data)
      a <- c(if (model == "tobit") list(data, "contrib_pct", c("x1", "x2"), "f1", model = "tobit", lower = 0, upper = 15) else
               list(data, "assets_k", c("x1", "x2"), "f1", model = "truncated", lower = 250),
             list(seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w"))
      pc <- do.call(limreg_plot_context, c(list(do.call(limreg_fit, c(a, list(marginStats = character(0))))), a))
      label <- paste(model, case)
      rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"), scales = pc$scales)
      rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"), scales = pc$scales)
      re_elas_expect(pc, env$elasticities, label)
    }
  }
})
