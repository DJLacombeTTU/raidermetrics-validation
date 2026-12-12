# test-mnreg-r-equivalent.R
#
# The "R equivalent" block of Multinomial Regression (CONVENTIONS 6.4;
# MULTINOMIAL_SPEC.md, exception 1; RELEASE_1_0_PLAN.md, R2d) reproduces the
# analysis's tables for the logit. The code is read from R_EQUIVALENTS.md,
# "Multinomial regression in R", between its markers, exactly as a student
# would copy it; only its four settings (the standard errors, the weights,
# the confidence level, the base outcome) are set for each case, and for the
# numeric outcome the two lines the README names. Each case runs the block
# and the headless analysis on the same data, with every table on, and
# compares Model Fit, Coefficients, Relative Risk Ratios, the marginal
# effects, Predictive Margins and both tests under the decision rule
# (expect_parity(), CONVENTIONS 7), matching rows by their labels. One case
# checks the documented difference: multinom() does not detect a factor
# level whose rows are all one outcome. The block calls sandwich and
# marginaleffects, which are not in DESCRIPTION: both are taken from the R
# validation library, and the test is skipped with its reason when either is
# absent. nnet comes with R.

# The README's block between the markers
mnreg_readme_block <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-mnreg:begin -->")
  end <- which(lines == "<!-- r-equivalent-mnreg:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  inner <- lines[(begin + 1):(end - 1)]
  expect_identical(inner[1], "```r")
  expect_identical(inner[length(inner)], "```")
  inner[2:(length(inner) - 1)]
}

# The block with its four settings set; each must appear once. With
# outcome = "mode_code", the two lines that name the outcome use mode_code
mnreg_set_block <- function(code, se, weights, level, base, outcome = "mode") {
  settings <- c(se = sprintf('se      <- "%s"', se), weights = sprintf("weights <- %s", weights),
                level = sprintf("level   <- %s", level), base = sprintf('base    <- "%s"', base))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  if (outcome != "mode") {
    used <- grep('^used <- c\\("mode"', code)
    y <- grep("^d\\$y <- relevel\\(droplevels\\(factor\\(d\\$mode\\)\\)", code)
    if (length(used) != 1 || length(y) != 1) stop("the outcome's lines are not in the block")
    code[used] <- sub('"mode"', sprintf('"%s"', outcome), code[used])
    code[y] <- sub("d\\$mode\\)", sprintf("d$%s)", outcome), code[y])
  }
  code
}

# Run the block in a new environment holding `data`
mnreg_run_block <- function(code, data, se, weights, level = 0.95, base = "Car", outcome = "mode") {
  env <- new.env(parent = globalenv())
  env$data <- data
  utils::capture.output(suppressPackageStartupMessages(
    eval(parse(text = mnreg_set_block(code, se, weights, level, base, outcome)), envir = env)))
  env
}

# (do.call() passes the outcome's name as a value: the analysis function
# reads a bare symbol as a variable name)
mnreg_run_analysis <- function(data, se, weights, level = 0.95, baseLevel = NULL, dep = "mode") {
  do.call(raidermetrics::mnreg, list(
    data = data, dep = dep, baseLevel = baseLevel, covs = c("x1", "x2"), factors = "f1",
    seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weights) "w",
    ciWidth = level * 100, rrr = TRUE, ame = TRUE, mem = TRUE, predMargins = TRUE, predTests = TRUE,
    combineTests = TRUE))
}

# A design column's name in the block as the analysis's term label
mn_label <- function(v) {
  ifelse(v == "(Intercept)", "Intercept", ifelse(startsWith(v, "f1"), paste0("f1: ", substring(v, 3)), v))
}

# A table of the analysis as a data frame with an id column built from the
# given label columns
mn_tab <- function(table, idcols) {
  df <- table$asDF
  df$id <- do.call(paste, c(lapply(idcols, function(k) as.character(df[[k]])), sep = " | "))
  df
}

# Compare an analysis table's numeric columns with the block's, by id
mn_expect_cols <- function(df, ids, block, cols, label, p_cols = "p") {
  at <- match(ids, df$id)
  testthat::expect(!anyNA(at), sprintf("%s: rows not in the analysis's table: %s", label,
                                        paste(ids[is.na(at)], collapse = ", ")))
  if (anyNA(at)) return(invisible(FALSE))
  expect_identical(nrow(df), length(ids), label = paste(label, "row count"))
  for (k in names(cols)) {
    expect_parity(setNames(as.numeric(df[[k]][at]), ids), setNames(as.numeric(block[[cols[[k]]]]), ids),
                  paste(label, k), p_rule = (k %in% p_cols))
  }
}

# A test table (chi2, df, p) whose statistic may be blank
mn_expect_tests <- function(df, ids, block, label) {
  at <- match(ids, df$id)
  testthat::expect(!anyNA(at), sprintf("%s: rows not in the analysis's table: %s", label,
                                        paste(ids[is.na(at)], collapse = ", ")))
  if (anyNA(at)) return(invisible(FALSE))
  expect_identical(nrow(df), length(ids), label = paste(label, "row count"))
  expect_parity(setNames(as.numeric(df$df[at]), ids), setNames(as.numeric(block[, "df"]), ids), paste(label, "df"))
  blank <- is.na(block[, "chi2"])
  expect_identical(is.na(df$chi2[at]), unname(blank), label = paste(label, "blank statistics"))
  if (any(!blank)) {
    keep <- ids[!blank]
    expect_parity(setNames(as.numeric(df$chi2[at][!blank]), keep), setNames(block[!blank, "chi2"], keep),
                  paste(label, "chi2"))
    expect_parity(setNames(as.numeric(df$p[at][!blank]), keep), setNames(block[!blank, "p"], keep),
                  paste(label, "p"), p_rule = TRUE)
  }
}

# The pair "a and b" with its outcomes in sorted order, so that the
# analysis's order and the block's (the base first) match
mn_pair <- function(x) vapply(strsplit(x, " and ", fixed = TRUE), function(z) paste(sort(z), collapse = " and "),
                              character(1))

expect_mnreg_block_matches <- function(code, data, se, weights, label, level = 0.95, base = "Car",
                                       baseLevel = NULL, outcome = "mode") {
  env <- mnreg_run_block(code, data, se, weights, level, base, outcome)
  res <- mnreg_run_analysis(data, se, weights, level, baseLevel, dep = outcome)
  six <- c(est = "est", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")

  # Coefficients and Relative Risk Ratios: (outcome, term) rows
  nm <- rownames(env$coefs)
  ids <- paste(sub(":.*$", "", nm), mn_label(sub("^[^:]*:", "", nm)), sep = " | ")
  mn_expect_cols(mn_tab(res$coefs, c("outcome", "term")), ids, as.data.frame(env$coefs), six,
                 paste(label, "coefficients"))
  expect_true(res$rrr$visible)
  mn_expect_cols(mn_tab(res$rrr, c("outcome", "term")), ids, as.data.frame(env$rrr),
                 c(est = "RRR", se = "SE", z = "z", p = "p", lower = "lower", upper = "upper"),
                 paste(label, "relative risk ratios"))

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
    for (col in c("aic", "bic")) expect_false(res$modelFit$getColumn(col)$visible)
  } else {
    expect_parity(c(aic = mf$aic, bic = mf$bic), c(aic = b[["AIC"]], bic = b[["BIC"]]), paste(label, "AIC, BIC"))
  }
  if (se == "cluster") expect_parity(c(nclust = mf$nclust), c(nclust = b[["clusters"]]), paste(label, "clusters"))

  # Average marginal effects (marginaleffects): (term, outcome) rows
  a <- as.data.frame(env$ame)
  term <- ifelse(a$term == "f1", paste0("f1: ", sub(" - .*$", "", a$contrast)), a$term)
  a2 <- data.frame(est = a$estimate, se = a$std.error, z = a$statistic, p = a$p.value, lower = a$conf.low,
                   upper = a$conf.high)
  mn_expect_cols(mn_tab(res$ame, c("term", "outcome")), paste(term, as.character(a$group), sep = " | "), a2, six,
                 paste(label, "AME"))

  # Marginal effects at the means (base R): rows named "<column> <outcome>"
  rn <- rownames(env$mem)
  mn_expect_cols(mn_tab(res$mem, c("term", "outcome")),
                 paste(mn_label(sub(" [^ ]+$", "", rn)), sub("^.* ", "", rn), sep = " | "),
                 as.data.frame(env$mem), six, paste(label, "MEM"))

  # Predictive margins: (level, outcome) rows
  p <- as.data.frame(env$predMargins)
  p2 <- data.frame(est = p$estimate, se = p$std.error, lower = p$conf.low, upper = p$conf.high)
  mn_expect_cols(mn_tab(res$predMargins, c("level", "outcome")),
                 paste(as.character(p$f1), as.character(p$group), sep = " | "), p2,
                 c(est = "est", se = "se", lower = "lower", upper = "upper"), paste(label, "predictive margins"))

  # The tests of each predictor and for combining outcomes
  mn_expect_tests(mn_tab(res$predTests, "term"), rownames(env$predTests), env$predTests,
                  paste(label, "tests of each predictor"))
  ct <- res$combineTests$asDF
  ct$id <- mn_pair(as.character(ct$outcomes))
  mn_expect_tests(ct, mn_pair(rownames(env$combineTests)), env$combineTests,
                  paste(label, "tests for combining outcomes"))
}

mnreg_skip_unless_packages <- function(env = parent.frame()) {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "sandwich")) && dir.exists(file.path(lib, "marginaleffects")),
              "sandwich or marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()), .local_envir = env)
  for (pkg in c("nnet", "sandwich", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded"))
  }
}

test_that("the Multinomial Regression R equivalent block reproduces the tables", {
  mnreg_skip_unless_packages()
  code <- mnreg_readme_block()
  d <- read_sim_mn()

  for (se in c("oim", "robust", "cluster")) {
    expect_mnreg_block_matches(code, d, se, FALSE, paste("unweighted", se))
  }
  for (se in c("robust", "cluster")) {
    expect_mnreg_block_matches(code, d, se, TRUE, paste("weighted", se))
  }
  expect_mnreg_block_matches(code, d, "robust", FALSE, "robust at 90%", level = 0.90)

  d_na <- d
  d_na$mode[c(3, 50)] <- NA
  d_na$x1[9] <- NA
  d_na$cluster_id[c(7, 80)] <- NA
  expect_mnreg_block_matches(code, d_na, "oim", FALSE, "missing values, oim")
  expect_mnreg_block_matches(code, d_na, "cluster", FALSE, "missing values, cluster")

  d_w <- d
  d_w$w[c(4, 9)] <- 0
  d_w$w[12] <- -1
  d_w$w[15] <- NA
  expect_mnreg_block_matches(code, d_w, "robust", TRUE, "zero, negative and missing weights, robust")
  expect_mnreg_block_matches(code, d_w, "cluster", TRUE, "zero, negative and missing weights, cluster")

  d_ord <- d
  d_ord$f1 <- factor(d_ord$f1, ordered = TRUE)
  expect_mnreg_block_matches(code, d_ord, "cluster", FALSE, "ordered f1, cluster")

  d_g10 <- d
  d_g10$cluster_id <- (d_g10$cluster_id %% 10) + 1
  expect_mnreg_block_matches(code, d_g10, "cluster", FALSE, "ten clusters")
  # Three clusters: the clustered variance has rank 2, so the model test and
  # both tests are blank
  d_g3 <- d
  d_g3$cluster_id <- (d_g3$cluster_id %% 3) + 1
  expect_mnreg_block_matches(code, d_g3, "cluster", FALSE, "three clusters")

  # Train as the base outcome
  expect_mnreg_block_matches(code, d, "oim", FALSE, "base Train, oim", base = "Train", baseLevel = "Train")
  expect_mnreg_block_matches(code, d, "cluster", TRUE, "base Train, weighted cluster", base = "Train",
                             baseLevel = "Train")

  # An outcome category with no rows: both drop it, and three outcomes remain
  d_e <- d[d$mode != "Train", ]
  expect_mnreg_block_matches(code, d_e, "oim", FALSE, "category Train empty, oim")
  expect_mnreg_block_matches(code, d_e, "robust", FALSE, "category Train empty, robust")

  # A text outcome, its levels in alphabetical order as jamovi imports them
  # from a CSV file: the analysis's default base is the first listed, Bus
  d_t <- d
  d_t$mode <- factor(as.character(d_t$mode))
  expect_mnreg_block_matches(code, d_t, "oim", FALSE, "text outcome, default base", base = "Bus")
  # The numeric outcome: the default base is its smallest code
  expect_mnreg_block_matches(code, d, "oim", FALSE, "numeric outcome mode_code", base = "1", outcome = "mode_code")
  expect_mnreg_block_matches(code, d, "robust", TRUE, "numeric outcome mode_code, weighted robust", base = "1",
                             outcome = "mode_code")
})

test_that("a factor level whose rows are all one outcome: the analysis omits it, and multinom() reports nothing", {
  mnreg_skip_unless_packages()
  code <- mnreg_readme_block()
  d <- read_sim_mn()
  d$mode[d$f1 == "High income"] <- "Bus"
  res <- mnreg_run_analysis(d, "oim", FALSE)
  notices <- unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(x) x$content,
                           character(1)))
  expect_true(any(grepl("High income", notices, fixed = TRUE) & grepl("left out", notices, fixed = TRUE)),
              label = "the analysis's WARNING names the level and says it was left out")
  key <- raidermetrics:::term_key_fac("f1", "High income")
  coef_keys <- unlist(res$coefs$rowKeys)
  expect_identical(unique(res$coefs$asDF$est[endsWith(coef_keys, paste0("|", key))]), "omitted")

  # Documentation of multinom()'s behavior: the block, run up to its fit,
  # raises no warning, and multinom() reports convergence code 0 with a large
  # coefficient for the level
  exprs <- parse(text = mnreg_set_block(code, "oim", FALSE, 0.95, "Car"))
  upto <- which(vapply(exprs, function(e) is.call(e) && identical(e[[1]], as.name("<-")) &&
                         identical(e[[2]], as.name("mfit")), logical(1)))
  expect_length(upto, 1)
  env <- new.env(parent = globalenv())
  env$data <- d
  seen <- character(0)
  withCallingHandlers(suppressPackageStartupMessages(for (e in exprs[seq_len(upto)]) eval(e, envir = env)),
                      warning = function(w) {
                        seen <<- c(seen, conditionMessage(w))
                        invokeRestart("muffleWarning")
                      })
  expect_length(seen, 0)
  expect_equal(env$mfit$convergence, 0)
  expect_gt(abs(coef(env$mfit)["Bus", "f1High income"]), 20)
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives each
# outcome's AME and conditional effects of the analysis with the same terms
# (helper-readme-terms.R); the block names its rows by outcome
test_that("the Multinomial Regression R equivalent's interaction and transformation examples reproduce the analysis", {
  mnreg_skip_unless_packages()
  block <- mnreg_readme_block()
  terms <- readme_terms_block("r-equivalent-mnreg-terms")
  d <- read_sim_mn()
  cats <- levels(d$mode)
  for (cs in list(c("oim", FALSE), c("robust", FALSE), c("cluster", FALSE), c("robust", TRUE))) {
    se <- cs[[1]]
    w <- as.logical(cs[[2]])
    label <- paste(if (w) "weighted" else "unweighted", se)
    env <- readme_terms_run(mnreg_set_block(block, se, w, 0.95, "Car"), terms, d)
    common <- list(d, dep = "mode", covs = c("x1", "x2"), factors = "f1", seType = se, baseLevel = "Car",
                   cluster = if (se == "cluster") "cluster_id", weights = if (w) "w")
    r1 <- do.call(raidermetrics::mnreg, c(common, list(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), ame = TRUE,
                                                       cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeValues = "-1 1")))
    for (j in seq_along(cats)) {
      readme_terms_expect(r1$ame, sprintf("out:%d:cov:x1", j), env$ameInteraction[cats[j], ], paste(label, "AME, interaction"))
      for (i in 1:2)
        readme_terms_expect(r1$cme, sprintf("1|cov:x1|%d|out%d", i, j), env$cmeInteraction[[i]][cats[j], ],
                            paste(label, "conditional effect", i))
    }
    r2 <- do.call(raidermetrics::mnreg, c(common, list(transforms = list(list(var = "x1", fn = "ihs")), ame = TRUE)))
    for (j in seq_along(cats))
      readme_terms_expect(r2$ame, sprintf("out:%d:cov:x1", j), env$ameTransformation[cats[j], ],
                          paste(label, "AME, transformation"))
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Multinomial Regression R equivalent's plot grids reproduce the analysis's, every category (1.2.0)", {
  mnreg_skip_unless_packages()
  block <- mnreg_readme_block()
  extra <- c(readme_terms_block("r-equivalent-mnreg-terms"), readme_terms_block("r-equivalent-mnreg-grids"),
             readme_terms_block("r-equivalent-mnreg-elas"))
  d <- read_sim_mn()
  for (cs in list(c("oim", FALSE), c("robust", TRUE))) {
    se <- cs[[1]]
    w <- as.logical(cs[[2]])
    env <- readme_terms_run(mnreg_set_block(block, se, w, 0.95, "Car"), extra, d)
    a <- list(d, "mode", c("x1", "x2"), "f1", seType = se, baseLevel = "Car", weights = if (w) "w")
    pc <- do.call(mnreg_plot_context, c(list(do.call(mnreg_fit, a)), a))
    label <- paste(se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"), scales = levels(d$mode))
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"), scales = levels(d$mode))
    re_elas_expect(pc, env$elasticities, label, stats::setNames(paste0("out", seq_along(levels(d$mode))), levels(d$mode)))
  }
})
