# test-fracreg-r-equivalent.R
#
# Test 7 (FRACTIONAL_SPEC.md, Section 5): the "R equivalent" block
# (CONVENTIONS 6.4), base R only, reproduces the analysis's tables. The code
# is read from R_EQUIVALENTS.md, "Fractional regression in base R", between its
# markers, exactly as a student would copy it; only its three settings (the
# link, the standard errors, the weights) are set for each case. The README
# holds the only copy (it moved there from FRACTIONAL_SPEC.md at F7), so the
# printed code is the tested code. It is run on the bundled data for both
# links and the five SE and weight cases, and Coefficients, Odds Ratios, Model
# Fit, the Outcome Summary and the Average Marginal Effects are compared with
# the headless analysis's tables under the decision rule (expect_parity(),
# CONVENTIONS 7).

r_equivalent_code <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent:begin -->")
  end <- which(lines == "<!-- r-equivalent:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  code <- lines[(begin + 1):(end - 1)]
  expect_identical(c(code[1], code[length(code)]), c("```r", "```"))
  code[2:(length(code) - 1)]
}

# The block with its three settings set; each setting line must appear once
set_block <- function(code, link, se, weights) {
  settings <- c(link = sprintf('link    <- "%s"', link), se = sprintf('se      <- "%s"', se),
                weights = sprintf("weights <- %s", if (weights) "TRUE" else "FALSE"))
  for (k in names(settings)) {
    at <- grep(paste0("^", k, " +<- "), code)
    if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
    code[at] <- sub(paste0("^", k, " +<- [^#]*"), paste0(settings[[k]], "  "), code[at])
  }
  code
}

named <- function(x, nm) setNames(as.numeric(x), nm)

test_that("the R equivalent block reproduces the tables, both links and every SE case", {
  code <- r_equivalent_code()
  data <- read_sim_fr()
  for (link in c("logit", "probit")) {
    for (case in c("robust", "cluster", "oim", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(link, case)
      env <- new.env(parent = globalenv())
      env$data <- data
      eval(parse(text = set_block(code, link, se, weighted)), envir = env)
      res <- raidermetrics::fracreg(data, dep = "stock_share", covs = c("x1", "x2"), factors = "f1", link = link,
                                    seType = se, cluster = if (se == "cluster") "cluster_id",
                                    weights = if (weighted) "w", oddsRatios = TRUE)

      # The block's rows in the analysis's order, named by its term labels
      terms <- res$coefs$asDF$term
      expect_identical(rownames(env$coefs), c("(Intercept)", "x1", "x2", "f1Middle income", "f1High income"), info = label)
      for (col in c("est", "se", "z", "p", "lower", "upper")) {
        src <- c(est = "estimate", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")[[col]]
        expect_parity(named(env$coefs[[src]], terms), named(res$coefs$asDF[[col]], terms),
                      paste(label, "coefficients", col), p_rule = col == "p")
        expect_parity(named(env$ame[[src]], terms[-1]), named(res$ame$asDF[[col]], terms[-1]),
                      paste(label, "AMEs", col), p_rule = col == "p")
      }
      if (link == "logit") {
        for (col in c("est", "se", "lower", "upper")) {
          src <- c(est = "estimate", se = "se", lower = "lower", upper = "upper")[[col]]
          expect_parity(named(env$odds_ratios[[src]], terms), named(res$oddsRatios$asDF[[col]], terms),
                        paste(label, "odds ratios", col))
        }
      } else {
        expect_null(env$odds_ratios, info = label)
      }

      mf <- res$modelFit$asDF
      expect_parity(named(unlist(env$model_fit[c("n", "ll", "r2_dev", "chi2", "df")]), c("n", "ll", "r2dev", "chi2", "df")),
                    named(unlist(mf[c("n", "ll", "r2dev", "chi2", "df")]), c("n", "ll", "r2dev", "chi2", "df")),
                    paste(label, "model fit"))
      expect_parity(c(p = env$model_fit$p), c(p = mf$p), paste(label, "model test p"), p_rule = TRUE)

      os <- res$outcomeSummary$asDF
      expect_identical(env$outcome_summary$value, os$value, info = label)
      expect_parity(named(env$outcome_summary$n, os$value), named(os$n, os$value), paste(label, "outcome N"))
      expect_parity(named(env$outcome_summary$pct, os$value), named(os$pct, os$value), paste(label, "outcome %"))
      if (weighted)
        expect_parity(named(env$outcome_summary$wpct, os$value), named(os$wpct, os$value), paste(label, "outcome weighted %"))
    }
  }
})

test_that("the block's settings are read as written (a wrong setting is caught)", {
  code <- r_equivalent_code()
  # A block whose setting line is missing fails, rather than running at a default
  expect_error(set_block(code[!grepl("^se +<- ", code)], "logit", "robust", FALSE),
               "the setting se appears 0 times in the block", fixed = TRUE)
  # The settings change the results: the probit's coefficients are not the logit's
  run <- function(link) {
    env <- new.env(parent = globalenv())
    env$data <- read_sim_fr()
    eval(parse(text = set_block(code, link, "robust", FALSE)), envir = env)
    env$coefs$estimate
  }
  expect_false(isTRUE(all.equal(run("logit"), run("probit"))))
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives the
# AME and conditional effects of the analysis with the same terms
# (helper-readme-terms.R)
test_that("the R equivalent's interaction and transformation examples reproduce the analysis, both links and every SE case", {
  code <- r_equivalent_code()
  terms <- readme_terms_block("r-equivalent-terms")
  data <- read_sim_fr()
  for (link in c("logit", "probit")) {
    for (case in c("robust", "cluster", "oim", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(link, case)
      env <- readme_terms_run(set_block(code, link, se, weighted), terms, data)
      common <- list(data, dep = "stock_share", covs = c("x1", "x2"), factors = "f1", link = link, seType = se,
                     cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")
      r1 <- do.call(raidermetrics::fracreg, c(common, list(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), ame = TRUE,
                                                           cme = TRUE, cmeFocal = "x1", cmeModerator = "x2", cmeValues = "-1 1")))
      readme_terms_expect(r1$ame, "cov:x1", env$ame_interaction, paste(label, "AME, interaction"))
      keys <- unlist(r1$cme$rowKeys)
      expect_length(keys, 2)
      for (i in 1:2) readme_terms_expect(r1$cme, keys[i], env$cme_interaction[i, ], paste(label, "conditional effect", i))
      r2 <- do.call(raidermetrics::fracreg, c(common, list(transforms = list(list(var = "x1", fn = "ihs")), ame = TRUE)))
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
# of R/diag_link.R
test_that("the Fractional Regression R equivalent's link test reproduces the analysis's (1.2.0)", {
  code <- r_equivalent_code()
  extra <- c(readme_terms_block("r-equivalent-terms"), readme_terms_block("r-equivalent-fracreg-diag"))
  data <- read_sim_fr()
  for (link in c("logit", "probit")) {
    for (case in c("robust", "cluster", "oim", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      env <- readme_terms_run(set_block(code, link, se, weighted), extra, data)
      a <- list(data, "stock_share", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                weights = if (weighted) "w")
      dd <- do.call(fracreg_diag_design, c(list(do.call(fracreg_fit, a)), a))
      rt_expect_link(fracreg_diag_link(dd), env$linkTest, paste(link, case))
    }
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the Fractional Regression R equivalent's plot grids reproduce the analysis's (1.2.0)", {
  code <- r_equivalent_code()
  extra <- c(readme_terms_block("r-equivalent-terms"), readme_terms_block("r-equivalent-fracreg-grids"),
             readme_terms_block("r-equivalent-fracreg-elas"))
  data <- read_sim_fr()
  for (cs in list(c("logit", "robust", FALSE), c("probit", "cluster", FALSE), c("logit", "robust", TRUE))) {
    link <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    env <- readme_terms_run(set_block(code, link, se, w), extra, data)
    a <- list(data, "stock_share", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
              weights = if (w) "w")
    pc <- do.call(fracreg_plot_context, c(list(do.call(fracreg_fit, a)), a))
    label <- paste(link, se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"))
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"))
    re_elas_expect(pc, env$elasticities, label)
  }
})
