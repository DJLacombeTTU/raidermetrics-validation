# test-countreg-r-equivalent.R
#
# Test 8 (COUNT_SPEC.md, Section 5; D6): the "R equivalent" block
# (CONVENTIONS 6.4), base R only, reproduces the count analyses' tables. The
# code is read from R_EQUIVALENTS.md, "Count regression in base R", between its
# markers, exactly as a student would copy it; only its three settings (the
# model, the standard errors, the weights) are set for each case. It is run
# on the bundled data for both models and the five SE and weight cases, and
# Coefficients, Incidence-Rate Ratios, Model Fit, Dispersion, the
# Overdispersion Test (model-based NB2) and the Average Marginal Effects are
# compared with the headless analyses' tables under the decision rule
# (expect_parity(), CONVENTIONS 7).

count_block <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-count:begin -->")
  end <- which(lines == "<!-- r-equivalent-count:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  code <- lines[(begin + 1):(end - 1)]
  expect_identical(c(code[1], code[length(code)]), c("```r", "```"))
  code[2:(length(code) - 1)]
}

# The block with its three settings set; each setting line must appear once
set_count_block <- function(code, model, se, weights) {
  settings <- c(model = sprintf('model   <- "%s"', model), se = sprintf('se      <- "%s"', se),
                weights = sprintf("weights <- %s", if (weights) "TRUE" else "FALSE"))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  code
}

named <- function(x, nm) setNames(as.numeric(x), nm)

test_that("the R equivalent block reproduces the tables, both models and every SE case", {
  code <- count_block()
  data <- read_sim_count()
  for (model in c("poisson", "nb2")) {
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- new.env(parent = globalenv())
      env$data <- data
      utils::capture.output(eval(parse(text = set_count_block(code, model, se, weighted)), envir = env))
      fun <- if (model == "poisson") raidermetrics::poissonreg else raidermetrics::nbreg
      res <- fun(data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                 seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")

      terms <- res$coefs$asDF$term
      expect_identical(rownames(env$coefs), c("(Intercept)", "x1", "x2", "f1Middle income", "f1High income"), info = label)
      src <- c(est = "estimate", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")
      for (col in names(src)) {
        expect_parity(named(env$coefs[[src[[col]]]], terms), named(res$coefs$asDF[[col]], terms),
                      paste(label, "coefficients", col), p_rule = col == "p")
        expect_parity(named(env$ame[[src[[col]]]], terms[-1]), named(res$ame$asDF[[col]], terms[-1]),
                      paste(label, "AMEs", col), p_rule = col == "p")
      }
      for (col in c("est", "se", "lower", "upper")) {
        expect_parity(named(env$irr[[src[[col]]]], terms), named(res$irr$asDF[[col]], terms), paste(label, "IRRs", col))
      }

      mf <- res$modelFit$asDF
      stats <- c("n", "ll", "r2", "chi2", "df", if (!weighted) c("aic", "bic"))
      expect_parity(named(unlist(env$model_fit[stats]), stats), named(unlist(mf[stats]), stats), paste(label, "model fit"))
      expect_parity(c(p = env$model_fit$p), c(p = mf$p), paste(label, "model test p"), p_rule = TRUE)

      if (model == "nb2") {
        dp <- res$dispersion$asDF
        for (col in c("est", "se", "lower", "upper")) {
          expect_parity(named(env$dispersion[[src[[col]]]], c("lnalpha", "alpha")), named(dp[[col]], c("lnalpha", "alpha")),
                        paste(label, "dispersion", col))
        }
        if (se == "oim") {
          od <- res$odTest$asDF
          expect_parity(c(lr = env$model_fit$lr_alpha), c(lr = od$chi2), paste(label, "LR test of alpha"))
          expect_parity(c(p = env$model_fit$lr_alpha_p), c(p = od$p), paste(label, "LR test of alpha p"), p_rule = TRUE)
        }
      } else {
        expect_null(env$dispersion, info = label)
      }
    }
  }
})

test_that("the block's settings are read as written (a wrong setting is caught)", {
  code <- count_block()
  expect_error(set_count_block(code[!grepl("^model +<- ", code)], "poisson", "robust", FALSE),
               "the setting model appears 0 times in the block", fixed = TRUE)
  # The settings change the results: NB2's coefficients are not Poisson's
  run <- function(model) {
    env <- new.env(parent = globalenv())
    env$data <- read_sim_count()
    utils::capture.output(eval(parse(text = set_count_block(code, model, "robust", FALSE)), envir = env))
    env$coefs$estimate
  }
  expect_false(isTRUE(all.equal(run("poisson"), run("nb2"))))
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives the
# AME and conditional effects of the analysis with the same terms
# (helper-readme-terms.R)
test_that("the R equivalent's interaction and transformation examples reproduce the analysis, both models and every SE case", {
  code <- count_block()
  terms <- readme_terms_block("r-equivalent-count-terms")
  data <- read_sim_count()
  for (model in c("poisson", "nb2")) {
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- readme_terms_run(set_count_block(code, model, se, weighted), terms, data)
      fn <- if (model == "poisson") raidermetrics::poissonreg else raidermetrics::nbreg
      common <- list(data, dep = "late_payments", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                     seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")
      r1 <- do.call(fn, c(common, list(modelTerms = list("x1", "f1", "x2", c("x1", "f1")), ame = TRUE, cme = TRUE,
                                       cmeFocal = "x1", cmeModerator = "f1")))
      readme_terms_expect(r1$ame, "cov:x1", env$ame_interaction, paste(label, "AME, interaction"))
      keys <- unlist(r1$cme$rowKeys)
      expect_length(keys, nrow(env$cme_interaction))
      for (i in seq_along(keys))
        readme_terms_expect(r1$cme, keys[i], env$cme_interaction[i, ], paste(label, "conditional effect", i))
      r2 <- do.call(fn, c(common, list(transforms = list(list(var = "x1", fn = "ihs")), ame = TRUE)))
      readme_terms_expect(r2$ame, "cov:x1", env$ame_transformation, paste(label, "AME, transformation"))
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

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6): the block "The link test", run
# after the main and terms blocks with their settings, gives the link test
# of R/diag_link.R (eta with the log exposure, the refit without it)
test_that("the count regression R equivalent's link test reproduces the analysis's, both models and every SE case (1.2.0)", {
  code <- count_block()
  extra <- c(readme_terms_block("r-equivalent-count-terms"), readme_terms_block("r-equivalent-count-diag"))
  data <- read_sim_count()
  for (model in c("poisson", "nb2")) {
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      env <- readme_terms_run(set_count_block(code, model, se, weighted), extra, data)
      a <- list(data, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model, seType = se,
                cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")
      dd <- do.call(countreg_diag_design, c(list(do.call(countreg_fit, a)), a))
      rt_expect_link(countreg_diag_link(dd), env$linkTest, paste(model, case))
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the count regression R equivalent's plot grids reproduce the analysis's (1.2.0)", {
  code <- count_block()
  extra <- c(readme_terms_block("r-equivalent-count-terms"), readme_terms_block("r-equivalent-count-grids"),
             readme_terms_block("r-equivalent-count-elas"))
  data <- read_sim_count()
  for (cs in list(c("poisson", "robust", FALSE), c("nb2", "oim", FALSE), c("poisson", "cluster", TRUE))) {
    model <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    env <- readme_terms_run(set_count_block(code, model, se, w), extra, data)
    a <- list(data, "late_payments", c("x1", "x2"), "f1", exposure = "months_observed", model = model, seType = se,
              cluster = if (se == "cluster") "cluster_id", weights = if (w) "w")
    pc <- do.call(countreg_plot_context, c(list(do.call(countreg_fit, a)), a))
    label <- paste(model, se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"))
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"))
    re_elas_expect(pc, env$elasticities, label)
  }
})
