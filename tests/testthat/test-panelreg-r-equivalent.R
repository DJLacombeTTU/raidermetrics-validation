# test-panelreg-r-equivalent.R
#
# Test P-9 (PANEL_SPEC.md, Section 5): the "R equivalent" blocks of Panel
# Regression (CONVENTIONS 6.4) reproduce the analysis's tables. The code is
# read from R_EQUIVALENTS.md, "Panel regression in R", between its markers, exactly
# as a student would copy it: the setup block, then one block per estimator
# (Pooled OLS, fixed effects, random effects, the Mundlak correction,
# between, first differences) and the classic Hausman test; only the three
# settings (the standard errors, the weights, the time effects) are set for
# each case. Each is run on both bundled panels, unweighted and weighted where
# weights are allowed, one-way and two-way, and Coefficients, Time Effects,
# Unit Means, Model Fit, Variance Components and Specification Tests are
# compared with the headless analysis's tables under the decision rule
# (expect_parity(), CONVENTIONS 7). The blocks call plm, from the validation
# library (P1-D14), and sandwich, from R's main library; neither is in
# DESCRIPTION, and the test is skipped with its reason when either is absent.

# The README's blocks between the markers: a list of code chunks, in order
readme_chunks <- function(marker) {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == sprintf("<!-- r-equivalent-%s:begin -->", marker))
  end <- which(lines == sprintf("<!-- r-equivalent-%s:end -->", marker))
  expect_length(begin, 1)
  expect_length(end, 1)
  inner <- lines[(begin + 1):(end - 1)]
  opens <- which(inner == "```r")
  closes <- which(inner == "```")
  expect_identical(length(opens), length(closes))
  lapply(seq_along(opens), function(i) inner[(opens[i] + 1):(closes[i] - 1)])
}

# The setup block with its three settings set; each must appear once
set_setup <- function(code, se, weights, two_way) {
  settings <- c(se = sprintf('se      <- "%s"', se), weights = sprintf("weights <- %s", weights),
                two_way = sprintf("two_way <- %s", two_way))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  code
}

# A coefficient name in the blocks as the analysis's key
blk_key <- function(nm) {
  vapply(gsub("`", "", nm), function(x) {
    if (x == "(Intercept)") return("intercept")
    if (startsWith(x, "Mean of ")) return(paste0("mean:", blk_key(sub("^Mean of ", "", x))))
    if (grepl("^yr[0-9]+$", x)) return(paste0("time:", sub("^yr", "", x)))
    for (f in c("employment", "region")) {
      if (startsWith(x, f)) return(raidermetrics:::term_key_fac(f, substring(x, nchar(f) + 1)))
    }
    raidermetrics:::term_key_cov(x)
  }, character(1), USE.NAMES = FALSE)
}

# A table's numeric column by row key, blank cells and omitted rows dropped
tab_col <- function(table, col) {
  df <- table$asDF
  v <- suppressWarnings(as.numeric(as.character(df[[col]])))
  names(v) <- unlist(table$rowKeys)
  v[!is.na(v)]
}

test_that("the R equivalent blocks reproduce the tables for every estimator, SE, weight and time-effects case", {
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich (R's main library) is not available")
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "plm")), "plm is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("plm", quietly = TRUE), "plm cannot be loaded from the R validation library")

  chunks <- readme_chunks("panelreg")
  expect_length(chunks, 8)
  names(chunks) <- c("setup", "pooled", "fe", "re", "cre", "be", "fd", "hausman")
  # panelreg() quotes its variable arguments, so they are passed by do.call()
  run_panelreg <- function(data, ...) {
    do.call(raidermetrics::panelreg, list(data, dep = "savings_pct", unit = "household", time = "year",
                                          covs = c("income_k", "debt_ratio", "educ_yrs"), factors = c("employment", "region"), ...))
  }
  run_blocks <- function(data, se, weighted, two_way, which) {
    env <- new.env(parent = globalenv())
    env$data <- data
    code <- c(set_setup(chunks$setup, se, weighted, two_way), unlist(chunks[which]))
    utils::capture.output(suppressPackageStartupMessages(eval(parse(text = code), envir = env)))
    env
  }
  # the block's coefficient table as named vectors, one per column
  blk_coefs <- function(env, col) setNames(env$coefs[[col]], blk_key(rownames(env$coefs)))
  n_cases <- 0L
  for (D in c("b", "u")) {
    data <- pnl_data(D)
    for (est in c("pooled", "fe", "re", "cre", "be", "fd")) {
      cases <- switch(est, re = , cre = list(c("model", FALSE), c("cluster", FALSE)), be = list(c("model", FALSE)),
                      list(c("model", FALSE), c("cluster", FALSE), c("cluster", TRUE)))
      for (cs in cases) for (two_way in if (est == "be") FALSE else c(FALSE, TRUE)) {
        se <- cs[1]
        weighted <- as.logical(cs[2])
        label <- sprintf("%s %s %s%s%s", D, est, se, if (weighted) " weighted" else "", if (two_way) " two-way" else "")
        env <- run_blocks(data, se, weighted, two_way, if (est == "cre") c("re", "cre") else est)
        res <- run_panelreg(data, estimator = if (est == "cre") "re" else est, timeEffects = two_way, mundlak = est == "cre",
                            seType = se, weights = if (weighted) "hh_weight")
        n_cases <- n_cases + 1L
        # every term: Coefficients, Time Effects and Unit Means together
        for (col in c("est", "se", "stat", "p", "lower", "upper")) {
          act <- c(tab_col(res$coefs, col), tab_col(res$timeTable, col), tab_col(res$unitMeans, col))
          expect_parity(act, blk_coefs(env, col), paste(label, col), p_rule = col == "p")
        }
        mf <- res$modelFit
        f <- function(col) tab_col(mf, col)[[1]]
        test <- c(stat = f("stat"), df1 = f("df1"), p = f("p"))
        if (est %in% c("re", "cre")) {
          expect_parity(test, setNames(env$test[c("chi2", "df", "p")], names(test)), paste(label, "model test"))
        } else {
          expect_parity(c(test, df2 = f("df2")), setNames(env$model_fit[c("F", "df1", "p", "df2")], c(names(test), "df2")),
                        paste(label, "model test"))
        }
        if (est != "cre") {
          r2 <- if (est %in% c("pooled", "fd")) c(r2 = "r2") else if (weighted) c(r2w = "r2_within")
                else c(r2w = "r2_within", r2b = "r2_between", r2o = "r2_overall")
          act <- c(n = f("n"), vapply(names(r2), f, numeric(1)))
          expect_parity(act, setNames(env$model_fit[c("N", r2)], names(act)), paste(label, "model fit"))
        }
        vc <- res$varComp
        if (est == "fe") {
          cols <- if (weighted) c(sigmaE = "sigma_e") else c(sigmaU = "sigma_u", sigmaE = "sigma_e", rho = "rho")
          act <- vapply(names(cols), function(c) tab_col(vc, c)[[1]], numeric(1))
          expect_parity(act, setNames(env$var_comp[cols], names(cols)), paste(label, "variance components"))
          if (se == "model") {
            st <- res$specTests
            act <- c(F = tab_col(st, "stat")[["F_f"]], df1 = tab_col(st, "df1")[["F_f"]], df2 = tab_col(st, "df2")[["F_f"]],
                     p = tab_col(st, "p")[["F_f"]])
            expect_parity(act, env$spec_tests[c("F", "df1", "df2", "p")], paste(label, "F test of the unit effects"), p_rule = TRUE)
          }
        }
        if (est == "re") {
          theta <- if (D == "b") c(theta = "theta_min") else c(thetaMin = "theta_min", thetaMed = "theta_median", thetaMax = "theta_max")
          cols <- c(sigmaU = "sigma_u", sigmaE = "sigma_e", rho = "rho", theta)
          act <- vapply(names(cols), function(c) tab_col(vc, c)[[1]], numeric(1))
          expect_parity(act, setNames(env$var_comp[cols], names(cols)), paste(label, "variance components"))
          st <- res$specTests
          act <- c(LM = tab_col(st, "stat")[["lm"]], df = tab_col(st, "df1")[["lm"]], p = tab_col(st, "p")[["lm"]])
          expect_parity(act, env$spec_tests[c("LM", "df", "p")], paste(label, "LM test"), p_rule = TRUE)
        }
        if (est == "cre") {
          st <- res$specTests
          row <- if (se == "cluster") "robust" else "mundlak"
          act <- c(chi2 = tab_col(st, "stat")[[row]], df = tab_col(st, "df1")[[row]], p = tab_col(st, "p")[[row]])
          expect_parity(act, env$mundlak[c("chi2", "df", "p")], paste(label, "Mundlak test"), p_rule = TRUE)
        }
      }
    }
    # The classic Hausman test, after the fixed- and random-effects blocks with
    # model-based standard errors, against the analysis's row, under FE and RE
    for (two_way in c(FALSE, TRUE)) {
      env <- run_blocks(data, "model", FALSE, two_way, c("fe", "re", "hausman"))
      for (est in c("fe", "re")) {
        res <- run_panelreg(data, estimator = est, timeEffects = two_way, hausman = TRUE, seType = "model")
        st <- res$specTests
        act <- c(chi2 = tab_col(st, "stat")[["hausman"]], df = tab_col(st, "df1")[["hausman"]], p = tab_col(st, "p")[["hausman"]])
        expect_parity(act, env$hausman[c("chi2", "df", "p")], sprintf("%s %s Hausman%s", D, est, if (two_way) " two-way" else ""),
                      p_rule = TRUE)
      }
    }
  }
  expect_identical(n_cases, 2L * (3L * 2L * 3L + 2L * 2L * 2L + 1L))
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the first block above with its settings, gives
# the AME and conditional effects of fixed effects with the same terms
# (helper-readme-terms.R)
test_that("the R equivalent's interaction and transformation examples reproduce fixed effects", {
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich (R's main library) is not available")
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "plm")), "plm is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("plm", quietly = TRUE), "plm cannot be loaded from the R validation library")

  setup <- readme_chunks("panelreg")[[1]]
  terms <- readme_terms_block("r-equivalent-panelreg-terms")
  for (D in c("b", "u")) {
    data <- pnl_data(D)
    for (cs in list(c("cluster", FALSE, FALSE), c("model", FALSE, FALSE), c("cluster", TRUE, FALSE), c("cluster", FALSE, TRUE),
                    c("model", FALSE, TRUE))) {
      se <- cs[[1]]
      weighted <- as.logical(cs[[2]])
      two_way <- as.logical(cs[[3]])
      label <- sprintf("%s fe %s%s%s", D, se, if (weighted) " weighted" else "", if (two_way) " two-way" else "")
      env <- readme_terms_run(set_setup(setup, se, weighted, two_way), terms, data)
      common <- list(data, dep = "savings_pct", unit = "household", time = "year", factors = "employment", estimator = "fe",
                     seType = se, timeEffects = two_way, weights = if (weighted) "hh_weight")
      r1 <- do.call(raidermetrics::panelreg, c(common, list(covs = c("income_k", "debt_ratio", "educ_yrs"),
        modelTerms = list("income_k", "educ_yrs", c("income_k", "educ_yrs"), "debt_ratio", "employment"), ame = TRUE,
        cme = TRUE, cmeFocal = "income_k", cmeModerator = "educ_yrs", cmeValues = "12 16")))
      readme_terms_expect(r1$ame, "cov:income_k", env$ame_interaction, paste(label, "AME, interaction"))
      keys <- unlist(r1$cme$rowKeys)
      expect_length(keys, 2)
      for (i in 1:2) readme_terms_expect(r1$cme, keys[i], env$cme_interaction[i, ], paste(label, "conditional effect", i))
      r2 <- do.call(raidermetrics::panelreg, c(common, list(covs = c("income_k", "debt_ratio"),
        transforms = list(list(var = "income_k", fn = "ihs")), ame = TRUE)))
      readme_terms_expect(r2$ame, "cov:income_k", env$ame_transformation, paste(label, "AME, transformation"))
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6): the block "Wooldridge's test",
# run after the first block with its settings, gives R/panelreg_diag.R's
# test on the balanced and unbalanced panels, with and without time effects
test_that("the Panel Regression R equivalent's Wooldridge test reproduces the analysis's (1.2.0)", {
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich (R's main library) is not available")
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "plm")), "plm is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("plm", quietly = TRUE), "plm cannot be loaded from the R validation library")
  setup <- readme_chunks("panelreg")[[1]]
  diag <- readme_terms_block("r-equivalent-panelreg-diag")
  covs <- c("income_k", "debt_ratio", "educ_yrs")
  for (D in c("b", "u")) {
    data <- pnl_data(D)
    for (cs in list(c("cluster", FALSE, FALSE), c("cluster", FALSE, TRUE), c("cluster", TRUE, FALSE))) {
      se <- cs[[1]]
      weighted <- as.logical(cs[[2]])
      two_way <- as.logical(cs[[3]])
      label <- sprintf("%s %s%s", D, if (weighted) "weighted" else "unweighted", if (two_way) " two-way" else "")
      env <- readme_terms_run(set_setup(setup, se, weighted, two_way), diag, data)
      a <- list(data, "savings_pct", "household", "year", covs, c("employment", "region"), timeEffects = two_way,
                weights = if (weighted) "hh_weight")
      r <- panelreg_diag_serial(do.call(panelreg_diag_design, c(list(do.call(panelreg_fit, a)), a)))
      if (weighted) {
        expect_true(all(is.na(env$serialTest)) && is.na(r$stat), label = paste(label, "blank"))
      } else {
        expect_parity(c(F = r$stat, df1 = r$df1, df2 = r$df2), env$serialTest[c("F", "df1", "df2")], paste(label, "Wooldridge"))
        expect_parity(c(p = r$p), env$serialTest["p"], paste(label, "Wooldridge p"), p_rule = TRUE)
      }
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Panel Regression R equivalent's plot grids reproduce fixed effects' (1.2.0)", {
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich (R's main library) is not available")
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "plm")), "plm is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("plm", quietly = TRUE), "plm cannot be loaded from the R validation library")
  setup <- readme_chunks("panelreg")[[1]]
  extra <- c(readme_terms_block("r-equivalent-panelreg-terms"), readme_terms_block("r-equivalent-panelreg-grids"),
             readme_terms_block("r-equivalent-panelreg-elas"))
  for (D in c("b", "u")) {
    data <- pnl_data(D)
    for (cs in list(c("cluster", FALSE, FALSE), c("model", FALSE, TRUE), c("cluster", TRUE, FALSE))) {
      se <- cs[[1]]
      weighted <- as.logical(cs[[2]])
      two_way <- as.logical(cs[[3]])
      env <- readme_terms_run(set_setup(setup, se, weighted, two_way), extra, data)
      a <- list(data, "savings_pct", "household", "year", c("income_k", "debt_ratio", "educ_yrs"), c("employment", "region"),
                estimator = "fe", seType = se, timeEffects = two_way, weights = if (weighted) "hh_weight")
      pc <- do.call(panelreg_plot_context, c(list(do.call(panelreg_fit, a)), a))
      label <- sprintf("%s %s%s%s", D, se, if (weighted) " weighted" else "", if (two_way) " two-way" else "")
      rg_expect(plot_margins_data(pc, "income_k")$rows, env$marginsGrid, paste(label, "margins grid"))
      rg_expect(plot_effect_data(pc, "income_k", "debt_ratio")$rows, env$effectGrid, paste(label, "effect grid"))
      re_elas_expect(pc, env$elasticities, label)
    }
  }
})
