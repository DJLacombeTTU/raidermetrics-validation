# test-ordreg-r-equivalent.R
#
# The "R equivalent" blocks of Ordered Regression (CONVENTIONS 6.4;
# ORDINAL_SPEC.md, exception 2; RELEASE_1_0_PLAN.md, R2c) reproduce the
# analysis's tables. The code is read from R_EQUIVALENTS.md, "Ordered regression in
# R", between its markers, exactly as a student would copy it: the setup
# block, then the proportional odds block or the block with x2 in Vary across
# thresholds; only the setup's four settings (the link, the standard errors,
# the weights, the confidence level) are set for each case, and for the text
# outcome the two lines the README says to change. Each case runs the blocks
# and the headless analysis on the same data, with every table on, and
# compares Model Fit, Coefficients, Thresholds, Odds Ratios, the marginal
# effects, Predictive Margins, the Brant test and the test of the constraints
# under the decision rule (expect_parity(), CONVENTIONS 7), matching rows by
# their labels. One case checks the documented difference: clm() does not
# detect a factor level whose rows all lie in the lowest category. The blocks
# call ordinal, sandwich, lmtest and marginaleffects, which are not in
# DESCRIPTION: all are taken from the R validation library, and the test is
# skipped with its reason when any is absent.

# The README's blocks between the markers: a list of code chunks, in order
ordreg_readme_chunks <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-ordreg:begin -->")
  end <- which(lines == "<!-- r-equivalent-ordreg:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  inner <- lines[(begin + 1):(end - 1)]
  opens <- which(inner == "```r")
  closes <- which(inner == "```")
  expect_length(opens, 3)
  expect_length(closes, 3)
  lapply(seq_along(opens), function(i) inner[(opens[i] + 1):(closes[i] - 1)])
}

# The setup block with its four settings set; each must appear once. With
# text = TRUE, the two lines the README says to change for y_ord_f
ordreg_set_setup <- function(code, link, se, weights, level, text = FALSE) {
  settings <- c(link = sprintf('link    <- "%s"', link), se = sprintf('se      <- "%s"', se),
                weights = sprintf("weights <- %s", weights), level = sprintf("level   <- %s", level))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  if (text) {
    used <- grep('^used <- c\\("y_ord"', code)
    alt <- grep("^# d\\$y <- droplevels\\(factor\\(d\\$y_ord_f", code)
    cur <- grep("^d\\$y <- droplevels\\(factor\\(d\\$y_ord\\)\\)", code)
    if (length(used) != 1 || length(alt) != 1 || length(cur) != 1) stop("the text outcome's lines are not in the block")
    code[used] <- sub('"y_ord"', '"y_ord_f"', code[used])
    code[cur] <- sub("^# ", "", code[alt])
  }
  code
}

# Run the setup block and one model block in a new environment holding `data`
ordreg_run_blocks <- function(chunks, data, link, se, weights, level = 0.95, gen = FALSE, text = FALSE) {
  env <- new.env(parent = globalenv())
  env$data <- data
  code <- c(ordreg_set_setup(chunks[[1]], link, se, weights, level, text), chunks[[if (gen) 3 else 2]])
  utils::capture.output(suppressPackageStartupMessages(eval(parse(text = code), envir = env)))
  env
}

# (do.call() passes the outcome's name as a value: the analysis function
# reads a bare symbol as a variable name)
ordreg_run_analysis <- function(data, link, se, weights, level = 0.95, gen = FALSE, dep = "y_ord") {
  do.call(raidermetrics::ordreg, list(
    data = data, dep = dep, covs = c("x1", "x2"), factors = "f1", vary = if (gen) "x2",
    link = link, seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weights) "w",
    ciWidth = level * 100, oddsRatios = (link == "logit"), ame = TRUE, mem = TRUE, predMargins = TRUE, brant = TRUE))
}

# A design column's name in the blocks as the analysis's term label
ord_label <- function(v) ifelse(startsWith(v, "f1"), paste0("f1: ", substring(v, 3)), v)

# A table of the analysis as a data frame with an id column built from the
# given label columns
ord_tab <- function(table, idcols) {
  df <- table$asDF
  df$id <- do.call(paste, c(lapply(idcols, function(k) as.character(df[[k]])), sep = " | "))
  df
}

# Compare an analysis table's numeric columns with the block's, by id
expect_cols <- function(df, ids, block, cols, label, p_cols = "p") {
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

expect_ordreg_blocks_match <- function(chunks, data, link, se, weights, label, level = 0.95, gen = FALSE,
                                       text = FALSE) {
  env <- ordreg_run_blocks(chunks, data, link, se, weights, level, gen, text)
  res <- ordreg_run_analysis(data, link, se, weights, level, gen, dep = if (text) "y_ord_f" else "y_ord")
  cats <- levels(env$d$y)
  six <- c(est = "est", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")

  # Coefficients and Odds Ratios: (term, threshold) rows
  cf <- as.data.frame(env$coefs)
  rn <- rownames(env$coefs)
  vary <- grepl("\\.x2$", rn)
  ids <- ifelse(vary, paste0("x2 | ", sub("\\.x2$", "", rn)), paste0(ord_label(rn), " | "))
  if (!gen) names(cf)[1:6] <- c("est", "se", "z", "p", "lower", "upper")
  coef_tab <- ord_tab(res$coefs, c("term", "threshold"))
  coef_tab$id <- sub(" \\| NA$", " | ", coef_tab$id)
  expect_cols(coef_tab, ids, cf, six, paste(label, "coefficients"))
  expect_identical(res$oddsRatios$visible, link == "logit")
  if (link == "logit") {
    or <- as.data.frame(env$oddsRatios)
    or_tab <- ord_tab(res$oddsRatios, c("term", "threshold"))
    or_tab$id <- sub(" \\| NA$", " | ", or_tab$id)
    expect_cols(or_tab, ids, or, c(est = "OR", se = "SE", z = "z", p = "p", lower = "lower", upper = "upper"),
                paste(label, "odds ratios"))
  }

  # Thresholds
  thr <- as.data.frame(env$thresholds)
  names(thr)[1:4] <- c("est", "se", "lower", "upper")
  expect_cols(ord_tab(res$thresholds, "threshold"), sub("\\.\\(Intercept\\)$", "", rownames(env$thresholds)), thr,
              c(est = "est", se = "se", lower = "lower", upper = "upper"), paste(label, "thresholds"))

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

  # Marginal effects: (term, outcome) rows
  hand_ids <- function(m) {
    v <- sub(" [0-9]+$", "", rownames(m))
    j <- as.integer(sub("^.* ", "", rownames(m)))
    paste(ord_label(v), cats[j], sep = " | ")
  }
  if (gen) {
    expect_cols(ord_tab(res$ame, c("term", "outcome")), hand_ids(env$ame), as.data.frame(env$ame), six, paste(label, "AME"))
  } else {
    a <- as.data.frame(env$ame)
    term <- ifelse(a$term == "f1", paste0("f1: ", sub(" - .*$", "", a$contrast)), a$term)
    a2 <- data.frame(est = a$estimate, se = a$std.error, z = a$statistic, p = a$p.value, lower = a$conf.low,
                     upper = a$conf.high)
    expect_cols(ord_tab(res$ame, c("term", "outcome")), paste(term, as.character(a$group), sep = " | "), a2, six,
                paste(label, "AME"))
  }
  expect_cols(ord_tab(res$mem, c("term", "outcome")), hand_ids(env$mem), as.data.frame(env$mem), six, paste(label, "MEM"))

  # Predictive margins: (level, outcome) rows
  four <- c(est = "est", se = "se", lower = "lower", upper = "upper")
  if (gen) {
    pm <- as.data.frame(env$predMargins)
    lev <- sub(" [0-9]+$", "", rownames(env$predMargins))
    j <- as.integer(sub("^.* ", "", rownames(env$predMargins)))
    expect_cols(ord_tab(res$predMargins, c("level", "outcome")), paste(lev, cats[j], sep = " | "), pm, four,
                paste(label, "predictive margins"))
  } else {
    p <- as.data.frame(env$predMargins)
    p2 <- data.frame(est = p$estimate, se = p$std.error, lower = p$conf.low, upper = p$conf.high)
    expect_cols(ord_tab(res$predMargins, c("level", "outcome")), paste(as.character(p$f1), as.character(p$group), sep = " | "),
                p2, four, paste(label, "predictive margins"))
  }

  # The Brant test (logit, Model-based, unweighted; in both models, since it
  # uses only the binary logits)
  brant_shown <- link == "logit" && se == "oim" && !weights
  expect_identical(res$brantTest$visible, brant_shown)
  if (brant_shown) {
    br <- as.data.frame(env$brant)
    expect_cols(ord_tab(res$brantTest, "term"), ifelse(rownames(env$brant) == "Overall", "Overall", ord_label(rownames(env$brant))),
                br, c(chi2 = "chi2", df = "df", p = "p"), paste(label, "Brant"))
  } else {
    expect_null(env$brant)
  }

  # The test of the proportional odds constraints (x2 in Vary)
  expect_identical(res$constraints$visible, gen)
  if (gen) {
    ct <- res$constraints$asDF
    k <- env$constraints
    expect_parity(c(df = ct$df), c(df = k[["df"]]), paste(label, "constraints df"))
    if (is.na(k[["chi2"]])) {
      expect_true(is.na(ct$chi2), label = paste(label, "constraints chi2 blank"))
    } else {
      expect_parity(c(chi2 = ct$chi2), c(chi2 = k[["chi2"]]), paste(label, "constraints chi2"))
      expect_parity(c(p = ct$p), c(p = k[["p"]]), paste(label, "constraints p"), p_rule = TRUE)
    }
  }
}

ordreg_skip_unless_packages <- function(env = parent.frame()) {
  lib <- file.path(testthat::test_path("..", ".."), "..", "tools", "r_validation_lib")
  if (nzchar(Sys.getenv("RM_VALIDATION_LIB"))) lib <- Sys.getenv("RM_VALIDATION_LIB")
  skip_if_not(dir.exists(file.path(lib, "ordinal")) && dir.exists(file.path(lib, "marginaleffects")),
              "ordinal or marginaleffects is not in the R validation library (validation/00_setup_r_validation_lib.R)")
  withr::local_libpaths(c(normalizePath(lib, winslash = "/"), .libPaths()), .local_envir = env)
  for (pkg in c("ordinal", "sandwich", "lmtest", "marginaleffects")) {
    skip_if_not(requireNamespace(pkg, quietly = TRUE), paste(pkg, "cannot be loaded from the R validation library"))
  }
}

test_that("the Ordered Regression R equivalent blocks reproduce the tables: proportional odds", {
  ordreg_skip_unless_packages()
  chunks <- ordreg_readme_chunks()
  d <- read_sim_ordinal()

  for (link in c("logit", "probit")) {
    for (se in c("oim", "robust", "cluster")) {
      expect_ordreg_blocks_match(chunks, d, link, se, FALSE, paste(link, "unweighted", se))
    }
    for (se in c("robust", "cluster")) {
      expect_ordreg_blocks_match(chunks, d, link, se, TRUE, paste(link, "weighted", se))
    }
    d_na <- d
    d_na$y_ord[c(3, 50)] <- NA
    d_na$cluster_id[c(7, 80)] <- NA
    expect_ordreg_blocks_match(chunks, d_na, link, "robust", FALSE, paste(link, "missing values, robust"))
    expect_ordreg_blocks_match(chunks, d_na, link, "cluster", FALSE, paste(link, "missing values, cluster"))
    d_w <- d
    d_w$w[c(4, 9)] <- 0
    d_w$w[12] <- -1
    d_w$w[15] <- NA
    expect_ordreg_blocks_match(chunks, d_w, link, "robust", TRUE, paste(link, "zero, negative and missing weights, robust"))
    expect_ordreg_blocks_match(chunks, d_w, link, "cluster", TRUE, paste(link, "zero, negative and missing weights, cluster"))
    d_g10 <- d
    d_g10$cluster_id <- (d_g10$cluster_id %% 10) + 1
    expect_ordreg_blocks_match(chunks, d_g10, link, "cluster", FALSE, paste(link, "ten clusters"))
    d_g3 <- d
    d_g3$cluster_id <- (d_g3$cluster_id %% 3) + 1
    expect_ordreg_blocks_match(chunks, d_g3, link, "cluster", FALSE, paste(link, "three clusters"))
  }

  expect_ordreg_blocks_match(chunks, d, "logit", "robust", FALSE, "logit robust at 90%", level = 0.90)
  d_ord <- d
  d_ord$f1 <- factor(d_ord$f1, ordered = TRUE)
  expect_ordreg_blocks_match(chunks, d_ord, "probit", "cluster", FALSE, "probit ordered f1, cluster")
  # An outcome category with no rows: both drop it
  d_e <- d[d$y_ord != 3, ]
  expect_ordreg_blocks_match(chunks, d_e, "logit", "oim", FALSE, "logit, category 3 empty")
  # The text outcome, its levels in jamovi's order (as read_sim_ordinal()
  # sets them), and set by hand in the block as the README says
  expect_ordreg_blocks_match(chunks, d, "logit", "oim", FALSE, "logit, text outcome y_ord_f", text = TRUE)
})

test_that("the Ordered Regression R equivalent blocks reproduce the tables: x2 in Vary across thresholds", {
  ordreg_skip_unless_packages()
  chunks <- ordreg_readme_chunks()
  d <- read_sim_ordinal()
  for (link in c("logit", "probit")) {
    for (se in c("oim", "robust", "cluster")) {
      expect_ordreg_blocks_match(chunks, d, link, se, FALSE, paste(link, "generalized unweighted", se), gen = TRUE)
    }
    for (se in c("robust", "cluster")) {
      expect_ordreg_blocks_match(chunks, d, link, se, TRUE, paste(link, "generalized weighted", se), gen = TRUE)
    }
  }
  # Three clusters: the constraints' clustered variance is not of full rank
  d_g3 <- d
  d_g3$cluster_id <- (d_g3$cluster_id %% 3) + 1
  expect_ordreg_blocks_match(chunks, d_g3, "logit", "cluster", FALSE, "logit generalized, three clusters", gen = TRUE)
})

test_that("a factor level whose rows all lie in the lowest category: the analysis omits it, and clm() only warns", {
  ordreg_skip_unless_packages()
  chunks <- ordreg_readme_chunks()
  d <- read_sim_ordinal()
  d$y_ord[d$f1 == "High income"] <- 1
  res <- ordreg_run_analysis(d, "logit", "oim", FALSE)
  notices <- unname(vapply(Filter(function(item) inherits(item, "Notice"), res$items), function(x) x$content, character(1)))
  expect_true(any(grepl("High income", notices, fixed = TRUE) & grepl("left out", notices, fixed = TRUE)),
              label = "the analysis's WARNING names the level and says it was left out")
  key <- raidermetrics:::term_key_fac("f1", "High income")
  expect_identical(res$coefs$asDF$est[unlist(res$coefs$rowKeys) == key], "omitted")
  seen <- character(0)
  tryCatch(withCallingHandlers(ordreg_run_blocks(chunks, d, "logit", "oim", FALSE),
                               warning = function(w) {
                                 seen <<- c(seen, conditionMessage(w))
                                 invokeRestart("muffleWarning")
                               }), error = function(e) NULL)
  expect_true(any(grepl("Hessian is numerically singular", seen, fixed = TRUE)),
              label = "clm() warns that the Hessian is numerically singular")
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the setup and proportional-odds blocks with
# their settings, gives each category's AME and conditional effects of the
# analysis with the same terms (helper-readme-terms.R)
test_that("the Ordered Regression R equivalent's interaction and transformation examples reproduce the analysis", {
  ordreg_skip_unless_packages()
  chunks <- ordreg_readme_chunks()
  terms <- readme_terms_block("r-equivalent-ordreg-terms")
  d <- read_sim_ordinal()
  for (cs in list(c("logit", "oim", FALSE), c("logit", "robust", FALSE), c("logit", "cluster", TRUE),
                  c("probit", "oim", FALSE), c("probit", "robust", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    label <- paste(link, if (w) "weighted" else "unweighted", se)
    env <- readme_terms_run(c(ordreg_set_setup(chunks[[1]], link, se, w, 0.95), chunks[[2]]), terms, d)
    common <- list(d, dep = "y_ord", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                   cluster = if (se == "cluster") "cluster_id", weights = if (w) "w")
    r1 <- do.call(raidermetrics::ordreg, c(common, list(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), ame = TRUE,
                                                        cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeValues = "-1 1")))
    J <- nrow(env$ameInteraction)
    for (j in seq_len(J)) {
      readme_terms_expect(r1$ame, sprintf("out:%d:cov:x1", j), env$ameInteraction[j, ], paste(label, "AME, interaction"))
      for (i in 1:2)
        readme_terms_expect(r1$cme, sprintf("1|cov:x1|%d|out%d", i, j), env$cmeInteraction[[i]][j, ],
                            paste(label, "conditional effect", i))
    }
    r2 <- do.call(raidermetrics::ordreg, c(common, list(transforms = list(list(var = "x1", fn = "ihs")), ame = TRUE)))
    for (j in seq_len(J))
      readme_terms_expect(r2$ame, sprintf("out:%d:cov:x1", j), env$ameTransformation[j, ], paste(label, "AME, transformation"))
    # 1.3.0 (EXTENSIONS_SPEC.md, Section 5.8): the product varying across
    # thresholds, x1 and x2 parallel
    r3 <- do.call(raidermetrics::ordreg, c(common, list(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), varyTerms = list(c("x1", "x2")),
                                                        ame = TRUE, cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeValues = "-1 1")))
    for (j in seq_len(J)) {
      readme_terms_expect(r3$ame, sprintf("out:%d:cov:x1", j), env$ameVary[j, ], paste(label, "AME, varying product"))
      for (i in 1:2)
        readme_terms_expect(r3$cme, sprintf("1|cov:x1|%d|out%d", i, j), env$cmeVary[[i]][j, ],
                            paste(label, "conditional effect, varying product", i))
    }
    # the product's coefficients: the analysis's at each threshold are -g_j
    pk <- term_key_prod("cov:x1", "cov:x2")
    co <- vapply(seq_len(J - 1), function(j) r3$coefs$getCell(rowKey = paste0(pk, "|thr:", j), "est")$value, 0)
    expect_parity(co, -unname(env$th3[env$id3]), paste(label, "varying product's coefficients"))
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

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6): the block "The link test", run
# after the setup, proportional-odds and terms blocks with their settings,
# gives the link test of R/diag_link.R (the refit keeps its thresholds)
test_that("the Ordered Regression R equivalent's link test reproduces the analysis's (1.2.0)", {
  ordreg_skip_unless_packages()
  chunks <- ordreg_readme_chunks()
  extra <- c(readme_terms_block("r-equivalent-ordreg-terms"), readme_terms_block("r-equivalent-ordreg-diag"))
  d <- read_sim_ordinal()
  for (cs in list(c("logit", "oim", FALSE), c("logit", "robust", FALSE), c("logit", "cluster", TRUE),
                  c("probit", "oim", FALSE), c("probit", "robust", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    env <- readme_terms_run(c(ordreg_set_setup(chunks[[1]], link, se, w, 0.95), chunks[[2]]), extra, d)
    a <- list(d, "y_ord", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (w) "w")
    dd <- do.call(ordreg_diag_design, c(list(do.call(ordreg_fit, a)), a))
    rt_expect_link(ordreg_diag_link(dd), env$linkTest, paste(link, if (w) "weighted" else "unweighted", se))
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Ordered Regression R equivalent's plot grids reproduce the analysis's, every category (1.2.0)", {
  ordreg_skip_unless_packages()
  chunks <- ordreg_readme_chunks()
  extra <- c(readme_terms_block("r-equivalent-ordreg-terms"), readme_terms_block("r-equivalent-ordreg-grids"),
             readme_terms_block("r-equivalent-ordreg-elas"))
  d <- read_sim_ordinal()
  for (cs in list(c("logit", "oim", FALSE), c("probit", "robust", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    env <- readme_terms_run(c(ordreg_set_setup(chunks[[1]], link, se, w, 0.95), chunks[[2]]), extra, d)
    a <- list(d, "y_ord", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (w) "w")
    pc <- do.call(ordreg_plot_context, c(list(do.call(ordreg_fit, a)), a))
    label <- paste(link, se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"), by_name = FALSE)
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"), by_name = FALSE)
    # the block's categories in their order are the module's out1 .. outJ
    levs <- unique(env$elasticities$scale)
    re_elas_expect(pc, env$elasticities, label, stats::setNames(paste0("out", seq_along(levs)), levs))
  }
})
