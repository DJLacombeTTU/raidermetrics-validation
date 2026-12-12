# test-binreg-r-equivalent.R
#
# The "R equivalent" block of Binary Regression (CONVENTIONS 6.4; LOGIT_SPEC.md,
# Section 3; RELEASE_1_0_PLAN.md, R2b) reproduces the analysis's tables. The
# code is read from R_EQUIVALENTS.md, "Binary regression in R", between its markers,
# exactly as a student would copy it; only its five settings (the link, the
# standard errors, the weights, the confidence level, the cutoff) are set for
# each case. Each case runs the block and the headless analysis on the same
# data, with every table on, and compares Coefficients, Odds Ratios, Model
# Fit, the marginal effects, Predictive Margins and Classification under the
# decision rule (expect_parity(), CONVENTIONS 7). Two cases check the
# documented difference: glm() does not detect separation, which the analysis
# handles. The block calls sandwich, lmtest and marginaleffects, which are not
# in DESCRIPTION: all three are taken from the R validation library, and the
# test is skipped with its reason when any is absent.

# The README's block between the markers, as lines of code
binreg_readme_block <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-binreg:begin -->")
  end <- which(lines == "<!-- r-equivalent-binreg:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  inner <- lines[(begin + 1):(end - 1)]
  opens <- which(inner == "```r")
  closes <- which(inner == "```")
  expect_length(opens, 1)
  expect_length(closes, 1)
  inner[(opens + 1):(closes - 1)]
}

# The block with its five settings set; each must appear once
binreg_set_settings <- function(code, link, se, weights, level, cutoff) {
  settings <- c(link = sprintf('link    <- "%s"', link), se = sprintf('se      <- "%s"', se),
                weights = sprintf("weights <- %s", weights), level = sprintf("level   <- %s", level),
                cutoff = sprintf("cutoff  <- %s", cutoff))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  code
}

# Run the block in a new environment holding `data`; returns the environment
binreg_run_block <- function(block, data, link, se, weights, level = 0.95, cutoff = 0.5) {
  env <- new.env(parent = globalenv())
  env$data <- data
  utils::capture.output(suppressPackageStartupMessages(
    eval(parse(text = binreg_set_settings(block, link, se, weights, level, cutoff)), envir = env)))
  env
}

# A coefficient or effect name in the block as the analysis's row key
binreg_blk_key <- function(nm) {
  vapply(gsub("`", "", nm), function(x) {
    if (x == "(Intercept)") return("intercept")
    if (startsWith(x, "f1")) return(raidermetrics:::term_key_fac("f1", substring(x, 3)))
    raidermetrics:::term_key_cov(x)
  }, character(1), USE.NAMES = FALSE)
}

binreg_run_analysis <- function(data, link, se, weights, level = 0.95, cutoff = 0.5) {
  raidermetrics::binreg(data, dep = "ybin", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                        cluster = if (se == "cluster") "cluster_id", weights = if (weights) "w",
                        ciWidth = level * 100, oddsRatios = (link == "logit"), ame = TRUE, mem = TRUE,
                        predMargins = TRUE, classTable = TRUE, cutoff = cutoff, auc = TRUE, eventLevel = NULL)
}

# A table's numeric column by row key
binreg_col <- function(table, col) {
  setNames(as.numeric(table$asDF[[col]]), unlist(table$rowKeys))
}

# The six inference columns of a table against the block's estimates, SEs,
# z, p and bounds, named by row key
expect_six <- function(table, est, se, z, p, lower, upper, label) {
  expect_parity(binreg_col(table, "est"), est, paste(label, "estimate"))
  expect_parity(binreg_col(table, "se"), se, paste(label, "SE"))
  expect_parity(binreg_col(table, "z"), z, paste(label, "z"))
  expect_parity(binreg_col(table, "p"), p, paste(label, "p"), p_rule = TRUE)
  expect_parity(binreg_col(table, "lower"), lower, paste(label, "lower"))
  expect_parity(binreg_col(table, "upper"), upper, paste(label, "upper"))
}

expect_binreg_block_matches <- function(block, data, link, se, weights, label, level = 0.95, cutoff = 0.5) {
  env <- binreg_run_block(block, data, link, se, weights, level, cutoff)
  res <- binreg_run_analysis(data, link, se, weights, level, cutoff)

  # Coefficients and Odds Ratios
  k <- binreg_blk_key(rownames(env$coefs))
  nm <- function(v) setNames(unname(v), k)
  expect_six(res$coefs, nm(env$coefs[, 1]), nm(env$coefs[, 2]), nm(env$coefs[, 3]), nm(env$coefs[, 4]),
             nm(env$ci[, 1]), nm(env$ci[, 2]), paste(label, "coefficients"))
  expect_identical(res$oddsRatios$visible, link == "logit")
  if (link == "logit") {
    o <- env$oddsRatios
    expect_six(res$oddsRatios, nm(o[, "OR"]), nm(o[, "SE"]), nm(o[, "z"]), nm(o[, "p"]),
               nm(o[, "lower"]), nm(o[, "upper"]), paste(label, "odds ratios"))
  }

  # Model Fit
  mf <- res$modelFit$asDF
  b <- env$modelFit
  expect_parity(c(n = mf$n, ll = mf$ll, r2p = mf$r2p, df = mf$df),
                c(n = b[["N"]], ll = b[["logLik"]], r2p = b[["pseudoR2"]], df = b[["df"]]), paste(label, "Model Fit"))
  if (is.na(b[["chi2"]])) {
    expect_true(is.na(mf$chi2), label = paste(label, "chi2 blank"))
    expect_true(is.na(mf$p), label = paste(label, "p blank"))
  } else {
    expect_parity(c(chi2 = mf$chi2), c(chi2 = b[["chi2"]]), paste(label, "chi2"))
    expect_parity(c(p = mf$p), c(p = b[["p"]]), paste(label, "chi2 p"), p_rule = TRUE)
  }
  if (weights) {
    for (col in c("aic", "bic", "auc")) expect_false(res$modelFit$getColumn(col)$visible)
    expect_true(all(is.na(b[c("AIC", "BIC", "AUC")])), label = paste(label, "AIC, BIC and AUC not given"))
  } else {
    expect_parity(c(aic = mf$aic, bic = mf$bic, auc = mf$auc),
                  c(aic = b[["AIC"]], bic = b[["BIC"]], auc = b[["AUC"]]), paste(label, "AIC, BIC, AUC"))
  }
  if (se == "cluster") expect_parity(c(nclust = mf$nclust), c(nclust = b[["clusters"]]), paste(label, "clusters"))

  # Average marginal effects (marginaleffects): a covariate's term, or a
  # factor level's contrast "<level> - <reference>"
  a <- as.data.frame(env$ame)
  ak <- ifelse(a$term == "f1", raidermetrics:::term_key_fac("f1", sub(" - .*$", "", a$contrast)),
               raidermetrics:::term_key_cov(a$term))
  an <- function(v) setNames(v, ak)
  expect_six(res$ame, an(a$estimate), an(a$std.error), an(a$statistic), an(a$p.value),
             an(a$conf.low), an(a$conf.high), paste(label, "AME"))

  # Marginal effects at the means (base R)
  m <- env$mem
  mk <- binreg_blk_key(rownames(m))
  mn <- function(v) setNames(unname(v), mk)
  expect_six(res$mem, mn(m[, "est"]), mn(m[, "se"]), mn(m[, "z"]), mn(m[, "p"]),
             mn(m[, "lower"]), mn(m[, "upper"]), paste(label, "MEM"))

  # Predictive margins (marginaleffects), by level
  pm <- as.data.frame(env$predMargins)
  rp <- res$predMargins$asDF
  at <- match(rp$level, as.character(pm$f1))
  expect_false(anyNA(at))
  pn <- function(v) setNames(v[at], rp$level)
  expect_parity(setNames(as.numeric(rp$est), rp$level), pn(pm$estimate), paste(label, "predictive margins"))
  expect_parity(setNames(as.numeric(rp$se), rp$level), pn(pm$std.error), paste(label, "predictive margins SE"))
  expect_parity(setNames(as.numeric(rp$lower), rp$level), pn(pm$conf.low), paste(label, "predictive margins lower"))
  expect_parity(setNames(as.numeric(rp$upper), rp$level), pn(pm$conf.high), paste(label, "predictive margins upper"))

  # Classification (not shown under weights)
  cls <- res$classification
  expect_identical(cls$visible, !weights)
  if (!weights) {
    cc <- env$classCounts
    counts <- cls$classCounts$asDF
    expect_identical(as.numeric(counts$predEvent), as.numeric(c(cc[1, 1], cc[2, 1], sum(cc[, 1]))))
    expect_identical(as.numeric(counts$predNonEvent), as.numeric(c(cc[1, 2], cc[2, 2], sum(cc[, 2]))))
    expect_parity(setNames(as.numeric(cls$classStats$asDF$pct), names(env$classStats)), env$classStats,
                  paste(label, "classification statistics"))
  }
}

# The block's warnings, and its error if it stops, when run on `data`
binreg_block_warnings <- function(block, data, link, se, weights) {
  seen <- character(0)
  err <- NULL
  tryCatch(withCallingHandlers(
    binreg_run_block(block, data, link, se, weights),
    warning = function(w) {
      seen <<- c(seen, conditionMessage(w))
      invokeRestart("muffleWarning")
    }), error = function(e) err <<- conditionMessage(e))
  list(warnings = seen, error = err)
}

test_that("the Binary Regression R equivalent block reproduces the tables in every link, SE, weight and data case", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "marginaleffects")),
              "marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  for (pkg in c("sandwich", "lmtest", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded from the R validation library"))
  }

  block <- binreg_readme_block()
  d <- read_sim_binary()

  for (link in c("logit", "probit")) {
    # The five combinations the analysis allows: three SE types unweighted,
    # and Robust and Clustered weighted
    for (se in c("oim", "robust", "cluster")) {
      expect_binreg_block_matches(block, d, link, se, FALSE, paste(link, "unweighted", se))
    }
    for (se in c("robust", "cluster")) {
      expect_binreg_block_matches(block, d, link, se, TRUE, paste(link, "weighted", se))
    }

    # Missing values: the outcome missing in two rows, the cluster variable in
    # two others (counted only with clustered SEs)
    d_na <- d
    d_na$ybin[c(3, 50)] <- NA
    d_na$cluster_id[c(7, 80)] <- NA
    expect_binreg_block_matches(block, d_na, link, "robust", FALSE, paste(link, "missing values, robust"))
    expect_binreg_block_matches(block, d_na, link, "cluster", FALSE, paste(link, "missing values, cluster"))

    # Zero, negative and missing weights, dropped by the analysis and the block
    d_w <- d
    d_w$w[c(4, 9)] <- 0
    d_w$w[12] <- -1
    d_w$w[15] <- NA
    expect_binreg_block_matches(block, d_w, link, "robust", TRUE, paste(link, "zero, negative and missing weights, robust"))
    expect_binreg_block_matches(block, d_w, link, "cluster", TRUE, paste(link, "zero, negative and missing weights, cluster"))

    # Few clusters: 10 (full rank), and 3, where the Wald test is blank
    d_g10 <- d
    d_g10$cluster_id <- (d_g10$cluster_id %% 10) + 1
    expect_binreg_block_matches(block, d_g10, link, "cluster", FALSE, paste(link, "ten clusters"))
    d_g3 <- d
    d_g3$cluster_id <- (d_g3$cluster_id %% 3) + 1
    expect_binreg_block_matches(block, d_g3, link, "cluster", FALSE, paste(link, "three clusters"))
  }

  # Another confidence level and cutoff
  expect_binreg_block_matches(block, d, "logit", "robust", FALSE, "logit robust at 90%, cutoff 0.3",
                              level = 0.90, cutoff = 0.3)

  # An Ordinal factor: treatment contrasts in both
  d_ord <- d
  d_ord$f1 <- factor(d_ord$f1, ordered = TRUE)
  expect_binreg_block_matches(block, d_ord, "probit", "cluster", FALSE, "probit ordered f1, cluster")
})

test_that("separation: the analysis handles it, and glm() in the block only warns (the documented difference)", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "marginaleffects")),
              "marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  for (pkg in c("sandwich", "lmtest", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded from the R validation library"))
  }
  block <- binreg_readme_block()
  d <- read_sim_binary()
  fitted_warning <- "fitted probabilities numerically 0 or 1 occurred"
  notice_contents <- function(res) {
    unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(n) n$content, character(1)))
  }

  # A factor level that predicts the outcome perfectly: every High income row
  # has the event. The analysis leaves the level and its rows out, with its
  # WARNING; glm() warns that fitted probabilities are 0 or 1
  d_lvl <- d
  d_lvl$ybin[d_lvl$f1 == "High income"] <- 1
  res <- raidermetrics::binreg(d_lvl, dep = "ybin", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL)
  expect_true(paste0("f1 = High income predicts the outcome perfectly: all ", sum(d_lvl$f1 == "High income"),
                     " of its rows have the event. The level and its rows were left out.") %in% notice_contents(res))
  key <- raidermetrics:::term_key_fac("f1", "High income")
  expect_identical(res$coefs$asDF$est[unlist(res$coefs$rowKeys) == key], "omitted")
  out <- binreg_block_warnings(block, d_lvl, "logit", "oim", FALSE)
  expect_true(any(grepl(fitted_warning, out$warnings, fixed = TRUE)),
              label = "glm() warns that fitted probabilities are 0 or 1 (factor level)")

  # Complete separation by x1: the analysis rejects the model; glm() warns
  d_sep <- d
  d_sep$ybin <- as.integer(d_sep$x1 > stats::median(d_sep$x1))
  expect_error(raidermetrics::binreg(d_sep, dep = "ybin", covs = c("x1", "x2"), factors = "f1", eventLevel = NULL),
               "x1 predicts the outcome perfectly", fixed = TRUE)
  out <- binreg_block_warnings(block, d_sep, "logit", "oim", FALSE)
  expect_true(any(grepl(fitted_warning, out$warnings, fixed = TRUE)),
              label = "glm() warns that fitted probabilities are 0 or 1 (complete separation)")
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives the
# AME and conditional effects of the analysis with the same terms
# (helper-readme-terms.R)
test_that("the Binary Regression R equivalent's interaction and transformation examples reproduce the analysis", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "marginaleffects")),
              "marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  for (pkg in c("sandwich", "lmtest", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded from the R validation library"))
  }

  block <- binreg_readme_block()
  terms <- readme_terms_block("r-equivalent-binreg-terms")
  d <- read_sim_binary()
  for (cs in list(c("logit", "oim", FALSE), c("logit", "robust", FALSE), c("logit", "cluster", FALSE),
                  c("logit", "robust", TRUE), c("probit", "oim", FALSE), c("probit", "robust", FALSE),
                  c("probit", "cluster", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    label <- paste(link, if (w) "weighted" else "unweighted", se)
    env <- readme_terms_run(binreg_set_settings(block, link, se, w, 0.95, 0.5), terms, d)
    common <- list(d, dep = "ybin", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                   cluster = if (se == "cluster") "cluster_id", weights = if (w) "w")
    common["eventLevel"] <- list(NULL)
    r1 <- do.call(raidermetrics::binreg, c(common, list(modelTerms = list("x1", "f1", "x2", c("x1", "f1")), ame = TRUE,
                                                        cme = TRUE, cmeFocal = "x1", cmeModerator = "f1")))
    readme_terms_expect(r1$ame, "cov:x1", env$ameInteraction, paste(label, "AME, interaction"))
    keys <- unlist(r1$cme$rowKeys)
    expect_length(keys, nrow(env$cmeInteraction))
    for (i in seq_along(keys))
      readme_terms_expect(r1$cme, keys[i], env$cmeInteraction[i, ], paste(label, "conditional effect", i))
    r2 <- do.call(raidermetrics::binreg, c(common, list(transforms = list(list(var = "x1", fn = "ihs")), ame = TRUE)))
    readme_terms_expect(r2$ame, "cov:x1", env$ameTransformation, paste(label, "AME, transformation"))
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
# after the main and terms blocks with their settings, gives the ROC area,
# Hosmer-Lemeshow and the link test of R/binreg_diag.R and R/diag_link.R
test_that("the Binary Regression R equivalent's diagnostics reproduce the analysis's (1.2.0)", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "marginaleffects")),
              "marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  for (pkg in c("sandwich", "lmtest", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded from the R validation library"))
  }
  block <- binreg_readme_block()
  extra <- c(readme_terms_block("r-equivalent-binreg-terms"), readme_terms_block("r-equivalent-binreg-diag"))
  d <- read_sim_binary()
  for (cs in list(c("logit", "oim", FALSE), c("logit", "robust", FALSE), c("logit", "cluster", FALSE),
                  c("logit", "robust", TRUE), c("probit", "oim", FALSE), c("probit", "robust", FALSE),
                  c("probit", "cluster", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    label <- paste(link, if (w) "weighted" else "unweighted", se)
    env <- readme_terms_run(binreg_set_settings(block, link, se, w, 0.95, 0.5), extra, d)
    a <- list(d, "ybin", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (w) "w", eventLevel = "1")
    dd <- do.call(binreg_diag_design, c(list(do.call(binreg_fit, a)), a))
    rt_expect_link(binreg_diag_link(dd), env$linkTest, label)
    r <- binreg_diag_roc(dd)
    h <- binreg_diag_hl(dd)
    if (w) {
      expect_true(all(is.na(env$rocArea)) && all(is.na(env$hlTest)), label = paste(label, "NA in the block"))
      expect_true(is.na(r$area) && is.na(h$stat), label = paste(label, "blank in the analysis"))
    } else {
      expect_parity(c(area = r$area, se = r$se, lower = r$lower, upper = r$upper), env$rocArea, paste(label, "ROC area"))
      expect_parity(c(chi2 = h$stat, df = h$df, groups = h$groups), env$hlTest[c("chi2", "df", "groups")], paste(label, "HL"))
      expect_parity(c(p = h$p), env$hlTest["p"], paste(label, "HL p"), p_rule = TRUE)
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Binary Regression R equivalent's plot grids reproduce the analysis's (1.2.0)", {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "marginaleffects")),
              "marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
  for (pkg in c("sandwich", "lmtest", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded from the R validation library"))
  }
  block <- binreg_readme_block()
  extra <- c(readme_terms_block("r-equivalent-binreg-terms"), readme_terms_block("r-equivalent-binreg-grids"),
             readme_terms_block("r-equivalent-binreg-elas"))
  d <- read_sim_binary()
  for (cs in list(c("logit", "oim", FALSE), c("logit", "cluster", FALSE), c("probit", "robust", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    env <- readme_terms_run(binreg_set_settings(block, link, se, w, 0.95, 0.5), extra, d)
    a <- list(d, "ybin", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (w) "w", eventLevel = "1")
    pc <- do.call(binreg_plot_context, c(list(do.call(binreg_fit, a)), a))
    label <- paste(link, se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"))
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"))
    re_elas_expect(pc, env$elasticities, label)
  }
})
