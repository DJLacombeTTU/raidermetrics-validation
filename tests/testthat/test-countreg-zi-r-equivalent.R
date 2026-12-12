# test-countreg-zi-r-equivalent.R
#
# Test Z8 (COUNT_SPEC.md, Section 9, Z1, "Tests"; "R equivalent"): the "R
# equivalent" block for the zero-inflated models (CONVENTIONS 6.4), base R
# only, reproduces the analyses' tables. The code is read from R_EQUIVALENTS.md,
# "Zero-inflated count regression in base R", between its markers, exactly as
# a student would copy it; only its three settings (the model, the standard
# errors, the weights) are set for each case. It is run on the bundled data
# for both models and the five SE and weight cases, and Coefficients (both
# equations), Incidence-Rate Ratios, Model Fit, Dispersion and the Zero
# Inflation table are compared with the headless analyses' tables under the
# decision rule (expect_parity(), CONVENTIONS 7).

countzi_block <- function() {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  expect_true(file.exists(readme))
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-countzi:begin -->")
  end <- which(lines == "<!-- r-equivalent-countzi:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  code <- lines[(begin + 1):(end - 1)]
  expect_identical(c(code[1], code[length(code)]), c("```r", "```"))
  code[2:(length(code) - 1)]
}

# The block with its three settings set; each setting line must appear once
set_countzi_block <- function(code, model, se, weights) {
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

test_that("the zero-inflated R equivalent block reproduces the tables, both models and every SE case", {
  code <- countzi_block()
  data <- read_sim_count()
  for (model in c("poisson", "nb2")) {
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- new.env(parent = globalenv())
      env$data <- data
      utils::capture.output(eval(parse(text = set_countzi_block(code, model, se, weighted)), envir = env))
      fun <- if (model == "poisson") raidermetrics::poissonreg else raidermetrics::nbreg
      res <- fun(data, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                 seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w",
                 zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1")

      keys <- unlist(res$coefs$rowKeys)
      expect_identical(rownames(env$coefs), c("(Intercept)", "x1", "x2", "f1Middle income", "f1High income",
                                              "inflate:(Intercept)", "inflate:x2", "inflate:f1Middle income",
                                              "inflate:f1High income"), info = label)
      expect_identical(startsWith(rownames(env$coefs), "inflate:"), startsWith(keys, "eq:inflate|"), info = label)
      src <- c(est = "estimate", se = "se", z = "z", p = "p", lower = "lower", upper = "upper")
      for (col in names(src)) {
        expect_parity(named(env$coefs[[src[[col]]]], keys), named(res$coefs$asDF[[col]], keys),
                      paste(label, "coefficients", col), p_rule = col == "p")
      }
      count <- keys[!startsWith(keys, "eq:inflate|")]
      for (col in c("est", "se", "lower", "upper")) {
        expect_parity(named(env$irr[[src[[col]]]], count), named(res$irr$asDF[[col]], count), paste(label, "IRRs", col))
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
      } else {
        expect_null(env$dispersion, info = label)
      }

      # The Zero Inflation table: the cells the analysis shows
      zt <- res$zeroInflation$asDF
      zb <- env$zero_inflation
      rows <- c("observed", "zi", "plain")
      expect_parity(named(zb$zeros, rows), named(zt$zerosPct, rows), paste(label, "zeros"))
      expect_parity(named(zb$ll[2:3], rows[2:3]), named(zt$ll[2:3], rows[2:3]), paste(label, "zero inflation ll"))
      expect_parity(c(pi = zb$pi[2]), c(pi = zt$piBar[2]), paste(label, "average pi"))
      if (!weighted) {
        expect_parity(named(c(zb$aic[2:3], zb$bic[2:3]), c("aic_zi", "aic_plain", "bic_zi", "bic_plain")),
                      named(c(zt$aic[2:3], zt$bic[2:3]), c("aic_zi", "aic_plain", "bic_zi", "bic_plain")),
                      paste(label, "zero inflation AIC and BIC"))
      }
      if (se == "oim" && !weighted) expect_parity(c(lr = zb$lr[2]), c(lr = zt$lr[2]), paste(label, "LR of zero inflation"))
    }
  }
})

test_that("the zero-inflated block's settings are read as written (a wrong setting is caught)", {
  code <- countzi_block()
  expect_error(set_countzi_block(code[!grepl("^se +<- ", code)], "poisson", "robust", FALSE),
               "the setting se appears 0 times in the block", fixed = TRUE)
  # The settings change the results: ZINB's coefficients are not ZIP's
  run <- function(model) {
    env <- new.env(parent = globalenv())
    env$data <- read_sim_count()
    utils::capture.output(eval(parse(text = set_countzi_block(code, model, "robust", FALSE)), envir = env))
    env$coefs$estimate
  }
  expect_false(isTRUE(all.equal(run("poisson"), run("nb2"))))
})

# 1.1.0 (INTERACTIONS_SPEC.md, Section 8): the block "Interactions and
# transformations", run after the block above with its settings, gives the
# AME and conditional effects of the analysis with the same terms in the
# count equation, and the AME of x2 with asinh(x2) in the count equation
# and x2 in the inflation equation (helper-readme-terms.R)
test_that("the zero-inflated R equivalent's interaction and transformation examples reproduce the analysis", {
  code <- countzi_block()
  terms <- readme_terms_block("r-equivalent-countzi-terms")
  data <- read_sim_count()
  for (model in c("poisson", "nb2")) {
    for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- sub("pw_", "", case)
      weighted <- startsWith(case, "pw_")
      label <- paste(model, case)
      env <- readme_terms_run(set_countzi_block(code, model, se, weighted), terms, data)
      fn <- if (model == "poisson") raidermetrics::poissonreg else raidermetrics::nbreg
      common <- list(data, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1", exposure = "months_observed",
                     zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", seType = se,
                     cluster = if (se == "cluster") "cluster_id", weights = if (weighted) "w")
      r1 <- do.call(fn, c(common, list(modelTerms = list("x1", "x2", "f1", c("x1", "x2")), ame = TRUE, cme = TRUE,
                                       cmeFocal = "x1", cmeModerator = "x2", cmeValues = "-1 1")))
      readme_terms_expect(r1$ame, "cov:x1", env$ame_interaction, paste(label, "AME, interaction"))
      keys <- unlist(r1$cme$rowKeys)
      expect_length(keys, 2)
      for (i in 1:2) readme_terms_expect(r1$cme, keys[i], env$cme_interaction[i, ], paste(label, "conditional effect", i))
      r2 <- do.call(fn, c(common, list(transforms = list(list(var = "x2", fn = "ihs")), ame = TRUE)))
      readme_terms_expect(r2$ame, "cov:x2", env$ame_transformation, paste(label, "AME, transformation"))
      # 1.3.0 (EXTENSIONS_SPEC.md, Section 4.9): a product in the inflation
      # equation, f1 x x2, through both equations
      r3 <- do.call(fn, c(common, list(inflModelTerms = list("x2", "f1", c("f1", "x2")), ame = TRUE, cme = TRUE,
                                       cmeFocal = "x2", cmeModerator = "f1")))
      readme_terms_expect(r3$ame, "cov:x2", env$ame_inflation_product, paste(label, "AME, inflation product"))
      keys <- unlist(r3$cme$rowKeys)
      expect_length(keys, nlevels(data$f1))
      for (i in seq_along(keys))
        readme_terms_expect(r3$cme, keys[i], env$cme_inflation_product[i, ], paste(label, "conditional effect (inflation product)", i))
    }
  }
})

# 1.3.0 (EXTENSIONS_SPEC.md, Section 6.11): the block "The score test for
# zero inflation", base R on its own, gives Negative Binomial Regression's
# Score Test for Zero Inflation: on the README's example (NB2 chosen), and on
# pipeline 97's data where NB1 fits better, its settings set for that case;
# every row under the decision rule (expect_parity())
test_that("the score test's R equivalent block reproduces the analysis's table, both baselines", {
  readme <- testthat::test_path("..", "..", "R_EQUIVALENTS.md")
  lines <- sub("\r$", "", readLines(readme, warn = FALSE, encoding = "UTF-8"))
  begin <- which(lines == "<!-- r-equivalent-countzi-score:begin -->")
  end <- which(lines == "<!-- r-equivalent-countzi-score:end -->")
  expect_length(begin, 1)
  expect_length(end, 1)
  code <- lines[(begin + 2):(end - 2)]
  set <- function(code, values) {
    for (k in names(values)) {
      at <- grep(paste0("^", k, " +<- "), code)
      if (length(at) != 1) stop(sprintf("the setting %s appears %d times in the block", k, length(at)))
      code[at] <- paste0(k, " <- ", values[[k]])
    }
    code
  }
  rd <- function(file) {
    x <- haven::read_dta(validation_path("data", file))
    for (v in names(x)) {
      labs <- attr(x[[v]], "labels")
      if (!is.null(labs)) {
        labs <- sort(labs)
        x[[v]] <- factor(names(labs)[match(as.numeric(x[[v]]), labs)], levels = names(labs))
      }
    }
    x <- as.data.frame(haven::zap_labels(x))
    for (v in intersect(c("f", "zf"), names(x))) if (!is.factor(x[[v]])) x[[v]] <- factor(x[[v]], levels = sort(unique(x[[v]])))
    x
  }
  d97 <- rd("sim_zi_score.dta")
  cases <- list(
    list(label = "README example", data = read_sim_count(), code = code, baseline = "NB2",
         run = function(d) raidermetrics::nbreg(d, dep = "late_payments_zi", covs = c("x1", "x2"), factors = "f1",
                                                exposure = "months_observed", inflCovs = c("x1", "x2", "w"), inflFactors = "f1",
                                                ziScore = TRUE)),
    list(label = "NB1 chosen", data = d97, baseline = "NB1",
         code = set(code, list(y = "data$y_nb1", X = "model.matrix(~ x1 + x2 + f, data)", off = "log(data$months)",
                               Z = "model.matrix(~ z1 + z2 + zb + zf, data)", groups = "list(zf = 5:6)")),
         run = function(d) raidermetrics::nbreg(d, dep = "y_nb1", covs = c("x1", "x2"), factors = "f", exposure = "months",
                                                inflCovs = c("z1", "z2", "zb"), inflFactors = "zf", ziScore = TRUE)))
  ep <- function(a, e, label, ...) expect_parity(unname(a), unname(e), label, ...)
  for (cs in cases) {
    env <- new.env(parent = globalenv())
    env$data <- cs$data
    utils::capture.output(eval(parse(text = cs$code), envir = env))
    expect_identical(env$baseline, cs$baseline, info = cs$label)
    st <- env$score_table
    tab <- cs$run(cs$data)$ziScore$asDF
    q <- ncol(env$Z)
    # the joint row, the intercept, the columns in Z's order, the factor's joint row
    ep(c(tab$chi2[1], tab$df[1]), c(st$chi2[1], st$df[1]), paste(cs$label, "joint"))
    ep(tab$p[1], st$p[1], paste(cs$label, "joint p"), p_rule = TRUE)
    ep(tab$z[2], st$z[2], paste(cs$label, "intercept"))
    cols <- which(is.na(tab$chi2) & seq_len(nrow(tab)) > 2)
    expect_length(cols, q - 1)
    ep(tab$z[cols], st$z[3:(q + 1)], paste(cs$label, "columns"))
    ep(tab$p[cols], st$p[3:(q + 1)], paste(cs$label, "columns p"), p_rule = TRUE)
    terms <- which(!is.na(tab$chi2) & seq_len(nrow(tab)) > 1)
    expect_length(terms, nrow(st) - q - 1)
    ep(tab$chi2[terms], st$chi2[(q + 2):nrow(st)], paste(cs$label, "joint rows of terms"))
    ep(tab$p[terms], st$p[(q + 2):nrow(st)], paste(cs$label, "joint rows of terms p"), p_rule = TRUE)
  }
})

# 1.2.0 (DIAGNOSTICS_SPEC.md, Section 11.6; phase V4): the block "The plots'
# grids", run after the main and terms blocks with their settings, gives the
# margins plot's and the effect plot's values of R/plot_grid.R
# (helper-readme-grids.R)
test_that("the zero-inflated R equivalent's plot grids reproduce the analysis's (1.2.0)", {
  code <- countzi_block()
  extra <- c(readme_terms_block("r-equivalent-countzi-terms"), readme_terms_block("r-equivalent-countzi-grids"),
             readme_terms_block("r-equivalent-countzi-elas"))
  data <- read_sim_count()
  for (cs in list(c("poisson", "robust", FALSE), c("nb2", "oim", FALSE), c("poisson", "cluster", TRUE))) {
    model <- cs[[1]]
    se <- cs[[2]]
    w <- as.logical(cs[[3]])
    env <- readme_terms_run(set_countzi_block(code, model, se, w), extra, data)
    a <- list(data, "late_payments_zi", c("x1", "x2"), "f1", exposure = "months_observed", model = model, seType = se,
              zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1", cluster = if (se == "cluster") "cluster_id",
              weights = if (w) "w")
    pc <- do.call(countreg_plot_context, c(list(do.call(countreg_fit, a)), a))
    label <- paste(model, se, if (w) "weighted")
    rg_expect(plot_margins_data(pc, "x1")$rows, env$marginsGrid, paste(label, "margins grid"))
    rg_expect(plot_effect_data(pc, "x1", "x2")$rows, env$effectGrid, paste(label, "effect grid"))
    re_elas_expect(pc, env$elasticities, label)
  }
})
