# test-ols-r-equivalent.R
#
# The "R equivalent" block of Linear Regression (CONVENTIONS 6.4; PILOT_SPEC.md,
# Section 9; RELEASE_1_0_PLAN.md, R2a) reproduces the analysis's tables. The
# code is read from R_EQUIVALENTS.md, "Linear regression in R", between its markers,
# exactly as a student would copy it; only its three settings (the standard
# errors, the weights, the confidence level) are set for each case. Each case
# runs the block and the headless analysis on the same data, and Coefficients
# and Model Fit are compared under the decision rule (expect_parity(),
# CONVENTIONS 7). The block calls sandwich and lmtest, which are in neither
# DESCRIPTION nor, for lmtest, R's main library: both are taken from the R
# validation library, and the test is skipped with its reason when either is
# absent.

# The README's block between the markers, as lines of code
ols_readme_block <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-ols:begin -->")
  end <- which(lines == "<!-- r-equivalent-ols:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  inner <- lines[(begin + 1):(end - 1)]
  opens <- which(inner == "```r")
  closes <- which(inner == "```")
  expect_length(opens, 1)
  expect_length(closes, 1)
  inner[(opens + 1):(closes - 1)]
}

# The block with its three settings set; each must appear once
ols_set_settings <- function(code, se, weights, level) {
  settings <- c(se = sprintf('se      <- "%s"', se), weights = sprintf("weights <- %s", weights),
                level = sprintf("level   <- %s", level))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  code
}

# A coefficient name in the block as the analysis's row key
ols_blk_key <- function(nm) {
  vapply(gsub("`", "", nm), function(x) {
    if (x == "(Intercept)") return("intercept")
    if (startsWith(x, "f1")) return(raidermetrics:::term_key_fac("f1", substring(x, 3)))
    raidermetrics:::term_key_cov(x)
  }, character(1), USE.NAMES = FALSE)
}

# Run the block on `data` with the settings, and the analysis on the same
# data, and compare Coefficients and Model Fit
expect_block_matches <- function(block, data, se, weights, level, label) {
  env <- new.env(parent = globalenv())
  env$data <- data
  utils::capture.output(suppressPackageStartupMessages(
    eval(parse(text = ols_set_settings(block, se, weights, level)), envir = env)))
  res <- raidermetrics::ols(data, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = se,
                            cluster = if (se == "cluster") "cluster_id", weights = if (weights) "w",
                            ciWidth = level * 100)

  cf <- res$coefs$asDF
  keys <- unlist(res$coefs$rowKeys)
  col <- function(name) setNames(as.numeric(cf[[name]]), keys)
  k <- ols_blk_key(rownames(env$coefs))
  expect_parity(col("est"), setNames(env$coefs[, 1], k), paste(label, "estimate"))
  expect_parity(col("se"), setNames(env$coefs[, 2], k), paste(label, "SE"))
  expect_parity(col("t"), setNames(env$coefs[, 3], k), paste(label, "t"))
  expect_parity(col("p"), setNames(env$coefs[, 4], k), paste(label, "p"), p_rule = TRUE)
  expect_parity(col("lower"), setNames(env$ci[, 1], k), paste(label, "lower"))
  expect_parity(col("upper"), setNames(env$ci[, 2], k), paste(label, "upper"))

  mf <- res$modelFit$asDF
  fs <- env$fitStats
  expected <- c(n = fs[["N"]], r2 = fs[["R2"]], r2adj = fs[["adjR2"]], rmse = fs[["rootMSE"]])
  actual <- c(n = mf$n, r2 = mf$r2, r2adj = mf$r2adj, rmse = mf$rmse)
  if (se == "cluster") {
    expected["nclust"] <- fs[["clusters"]]
    actual["nclust"] <- mf$nclust
  }
  expect_parity(actual, expected, paste(label, "Model Fit"))
  mt <- env$modelTest
  if (is.na(mt[["F"]])) {
    # A blank F and p: the analysis sends empty cells, which asDF reads as NA
    expect_true(is.na(mf$f), label = paste(label, "F blank"))
    expect_true(is.na(mf$p), label = paste(label, "p blank"))
    expect_parity(c(df1 = mf$df1, df2 = mf$df2), c(df1 = mt[["df1"]], df2 = mt[["df2"]]), paste(label, "df"))
  } else {
    expect_parity(c(f = mf$f, df1 = mf$df1, df2 = mf$df2),
                  c(f = mt[["F"]], df1 = mt[["df1"]], df2 = mt[["df2"]]), paste(label, "F test"))
    expect_parity(c(p = mf$p), c(p = mt[["p"]]), paste(label, "F test p"), p_rule = TRUE)
  }
}

test_that("the Linear Regression R equivalent block reproduces the tables in every SE, weight and data case", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "lmtest")), "lmtest is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich cannot be loaded")
  skip_if_not(requireNamespace("lmtest", quietly = TRUE), "lmtest cannot be loaded from the R validation library")

  block <- ols_readme_block()
  d <- read_sim_pw()

  # The six combinations the analysis allows: four SE types unweighted, and
  # Robust (HC1) and Clustered (CR1) weighted
  for (se in c("classical", "hc1", "hc3", "cluster")) {
    expect_block_matches(block, d, se, FALSE, 0.95, paste("unweighted", se))
  }
  for (se in c("hc1", "cluster")) {
    expect_block_matches(block, d, se, TRUE, 0.95, paste("weighted", se))
  }

  # Another confidence level
  expect_block_matches(block, d, "hc1", FALSE, 0.90, "hc1 at 90%")

  # Missing values: the outcome missing in two rows, the cluster variable in
  # two others (counted only with clustered SEs)
  d_na <- d
  d_na$y[c(3, 50)] <- NA
  d_na$cluster_id[c(7, 80)] <- NA
  expect_block_matches(block, d_na, "hc1", FALSE, 0.95, "missing values, hc1")
  expect_block_matches(block, d_na, "cluster", FALSE, 0.95, "missing values, cluster")

  # Zero, negative and missing weights, dropped by the analysis and the block
  d_w <- d
  d_w$w[c(4, 9)] <- 0
  d_w$w[12] <- -1
  d_w$w[15] <- NA
  expect_block_matches(block, d_w, "hc1", TRUE, 0.95, "zero, negative and missing weights, hc1")
  expect_block_matches(block, d_w, "cluster", TRUE, 0.95, "zero, negative and missing weights, cluster")

  # An Ordinal factor: treatment contrasts in both
  d_ord <- d
  d_ord$f1 <- factor(d_ord$f1, ordered = TRUE)
  expect_block_matches(block, d_ord, "cluster", FALSE, 0.95, "ordered f1, cluster")

  # Three clusters: the clustered variance is not of full rank, so the F
  # test is blank in both
  d_g3 <- d
  d_g3$cluster_id <- (d_g3$cluster_id %% 3) + 1
  expect_block_matches(block, d_g3, "cluster", FALSE, 0.95, "three clusters")
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives the
# AME and conditional effects of the analysis with the same terms
# (helper-readme-terms.R)
test_that("the Linear Regression R equivalent's interaction and transformation examples reproduce the analysis", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "lmtest")), "lmtest is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich cannot be loaded")
  skip_if_not(requireNamespace("lmtest", quietly = TRUE), "lmtest cannot be loaded from the R validation library")

  block <- ols_readme_block()
  terms <- readme_terms_block("r-equivalent-ols-terms")
  d <- read_sim_pw()
  for (cs in list(c("classical", FALSE), c("hc1", FALSE), c("hc3", FALSE), c("cluster", FALSE), c("hc1", TRUE),
                  c("cluster", TRUE))) {
    se <- cs[[1]]
    w <- as.logical(cs[[2]])
    label <- paste(if (w) "weighted" else "unweighted", se)
    env <- readme_terms_run(ols_set_settings(block, se, w, 0.95), terms, d)
    common <- list(d, dep = "y", covs = c("x1", "x2"), factors = "f1", seType = se,
                   cluster = if (se == "cluster") "cluster_id", weights = if (w) "w")
    r1 <- do.call(raidermetrics::ols, c(common, list(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), ame = TRUE,
                                                     cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeValues = "-1 1")))
    readme_terms_expect(r1$ame, "cov:x1", env$ameInteraction, paste(label, "AME, interaction"))
    keys <- unlist(r1$cme$rowKeys)
    expect_length(keys, 2)
    for (i in 1:2) readme_terms_expect(r1$cme, keys[i], env$cmeInteraction[i, ], paste(label, "conditional effect", i))
    r2 <- do.call(raidermetrics::ols, c(common, list(transforms = list(list(var = "x1", fn = "ihs")), ame = TRUE)))
    readme_terms_expect(r2$ame, "cov:x1", env$ameTransformation, paste(label, "AME, transformation"))
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6): the block "Diagnostics", run
# after the first block with its settings, gives the diagnostic tests and
# the Q-Q points of R/ols_diag.R for the same model, under the decision
# rule; the items blank under clustered SEs or weights are NA in the block
test_that("the Linear Regression R equivalent's diagnostics reproduce the analysis's (1.2.0)", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "lmtest")), "lmtest is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich cannot be loaded")
  skip_if_not(requireNamespace("lmtest", quietly = TRUE), "lmtest cannot be loaded from the R validation library")

  block <- ols_readme_block()
  diag <- readme_terms_block("r-equivalent-ols-diag")
  d <- read_sim_pw()
  for (cs in list(c("classical", FALSE), c("hc1", FALSE), c("hc3", FALSE), c("cluster", FALSE), c("hc1", TRUE),
                  c("cluster", TRUE))) {
    se <- cs[[1]]
    w <- as.logical(cs[[2]])
    label <- paste(if (w) "weighted" else "unweighted", se, "diagnostics")
    env <- readme_terms_run(ols_set_settings(block, se, w, 0.95), diag, d)
    args <- list(d, "y", c("x1", "x2"), "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                 weights = if (w) "w")
    fit <- do.call(ols_fit, args)
    dd <- do.call(ols_diag_design, c(list(fit), args))

    v <- ols_diag_vif(dd)
    expect_parity(stats::setNames(v$rows$vif, v$rows$key), stats::setNames(unname(env$vif), ols_blk_key(names(env$vif))),
                  paste(label, "VIF"))
    expect_parity(c(mean = v$mean), c(mean = env$meanVIF), paste(label, "mean VIF"))
    r <- ols_diag_reset(dd)
    expect_parity(c(F = r$stat, df1 = r$df1, df2 = r$df2), env$reset[c("F", "df1", "df2")], paste(label, "RESET"))
    expect_parity(c(p = r$p), env$reset["p"], paste(label, "RESET p"), p_rule = TRUE)

    het <- list(bpFitted = ols_diag_bp(dd, "fitted"), bpRhs = ols_diag_bp(dd, "rhs"), white = ols_diag_white(dd))
    for (nm in names(het)) {
      blk <- env[[nm]]
      if (!w && se != "cluster") {
        expect_parity(c(chi2 = het[[nm]]$stat, df = het[[nm]]$df), blk[c("chi2", "df")], paste(label, nm))
        expect_parity(c(p = het[[nm]]$p), blk["p"], paste(label, nm, "p"), p_rule = TRUE)
      } else {
        expect_true(all(is.na(blk)), label = paste(label, nm, "NA in the block"))
        expect_true(is.na(het[[nm]]$stat), label = paste(label, nm, "blank in the analysis"))
      }
    }

    nm <- ols_diag_normality(dd)
    q <- ols_diag_qq(dd)
    if (!w) {
      expect_parity(c(pSkew = nm$sk$p_skew, pKurt = nm$sk$p_kurt, p = nm$sk$p), env$skTest[c("pSkew", "pKurt", "p")],
                    paste(label, "skewness and kurtosis p"), p_rule = TRUE)
      expect_parity(c(chi2 = nm$sk$chi2, df = nm$sk$df), env$skTest[c("chi2", "df")], paste(label, "skewness and kurtosis"))
      expect_parity(c(W = nm$sw$W, z = nm$sw$z), env$swTest[c("W", "z")], paste(label, "Shapiro-Wilk"))
      expect_parity(c(p = nm$sw$p), env$swTest["p"], paste(label, "Shapiro-Wilk p"), p_rule = TRUE)
      i <- seq_along(q$x)
      expect_parity(stats::setNames(c(q$x, q$y), c(paste0("x", i), paste0("y", i))),
                    stats::setNames(c(env$qq$x, env$qq$y), c(paste0("x", i), paste0("y", i))), paste(label, "Q-Q points"))
    } else {
      expect_true(all(is.na(env$skTest)) && all(is.na(env$swTest)) && is.null(env$qq), label = paste(label, "normality NA"))
      expect_true(is.na(nm$sw$W) && length(q$x) == 0, label = paste(label, "normality blank in the analysis"))
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Linear Regression R equivalent's plot grids reproduce the analysis's (1.2.0)", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "lmtest")), "lmtest is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  skip_if_not(requireNamespace("sandwich", quietly = TRUE), "sandwich cannot be loaded")
  skip_if_not(requireNamespace("lmtest", quietly = TRUE), "lmtest cannot be loaded from the R validation library")
  block <- ols_readme_block()
  extra <- c(readme_terms_block("r-equivalent-ols-terms"), readme_terms_block("r-equivalent-ols-grids"),
             readme_terms_block("r-equivalent-ols-elas"))
  d <- read_sim_pw()
  for (cs in list(c("classical", FALSE), c("hc1", FALSE), c("cluster", FALSE), c("hc1", TRUE))) {
    se <- cs[[1]]
    w <- as.logical(cs[[2]])
    env <- readme_terms_run(ols_set_settings(block, se, w, 0.95), extra, d)
    a <- list(d, "y", c("x1", "x2"), "f1", seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (w) "w")
    pc <- do.call(ols_plot_context, c(list(do.call(ols_fit, a)), a))
    label <- paste(se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"))
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"))
    re_elas_expect(pc, env$elasticities, label)
  }
})
