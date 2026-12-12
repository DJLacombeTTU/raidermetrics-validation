# test-ordreg-vary-terms.R
#
# Products and squares that vary across thresholds in Ordered Regression's
# generalized model (EXTENSIONS_SPEC.md, Section 5; phase Y3b) against
# pipeline 96's references: Stata (stata_ordreg_vary_terms.dta; script 22's
# ordgen ml programs, the margins in Mata) and R (r_ordreg_vary_terms.rds),
# under CONVENTIONS 7's decision rule (helper-terms.R), in the form of the
# parity tests of pipelines 77 and 95.
#
# The specs, as the do-file's (Y0's G1 to G5): the product varying with its
# components parallel (g1), the components varying with the product parallel
# (g2), all three (g3), a factor x covariate product varying (g4, Stata's two
# level columns), a square varying (g5); logit and probit under oim, robust,
# cluster, pw_robust and pw_cluster. Compared: the coefficients in the
# equation form (a parallel column in every equation, a varying one at its
# threshold, eq<j>:_cons = -kappa_j) and their variance, the fit, the odds
# ratios (logit), the AME and MEM of each category and the MEM's point, the
# predicted probabilities by f1's level, the conditional effects and their
# differences (g1 to g4), the test of the constraints, and the tests of each
# term and each variable (a varying column's coefficients at every
# threshold). Edge row Y12 (the first 300 rows of sim_ordinal, every column
# varying): the coefficients, the fit, and the rows with a negative fitted
# probability (2, the smallest -0.0807728).
#
# Then the codes and data for Y4: vary_component_parallel (decision 7),
# vary_term_not_in_model and vary_term_main (D-6), bad_argument, vary_term
# (its code and data unchanged), the term form of the separation pairs (W25,
# W26), negative_probabilities and Brant unchanged, turning points, the plot
# context, and ordreg_vary_keys() as the one rule.

ovt_stata <- "stata_ordreg_vary_terms.dta"
ovt_r <- "r_ordreg_vary_terms.rds"
ovt_cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
ovt_main_terms <- list("x1", "x2", c("x1", "x2"), "f1")
ovt_specs <- list(
  g1 = list(covs = c("x1", "x2"), vary = character(0), terms = ovt_main_terms, vterms = list(c("x1", "x2")),
            cme = list(focal = "x1", moderator = "x2"), block = "cme_x1_x2", dblock = "dif_x1_x2"),
  g2 = list(covs = character(0), vary = c("x1", "x2"), terms = ovt_main_terms, vterms = NULL,
            cme = list(focal = "x1", moderator = "x2"), block = "cme_x1_x2", dblock = "dif_x1_x2"),
  g3 = list(covs = character(0), vary = c("x1", "x2"), terms = ovt_main_terms, vterms = list(c("x1", "x2")),
            cme = list(focal = "x1", moderator = "x2"), block = "cme_x1_x2", dblock = "dif_x1_x2"),
  g4 = list(covs = c("x1", "x2"), vary = character(0), terms = list("x1", "x2", "f1", c("f1", "x2")), vterms = list(c("f1", "x2")),
            cme = list(focal = "x2", moderator = "f1"), block = "cme_x2_f1", dblock = "dif_x2_f1"),
  g5 = list(covs = c("x1", "x2"), vary = character(0), terms = list("x1", c("x1", "x1"), "x2", "f1"), vterms = list(c("x1", "x1")))
)

ovt_data <- function() terms_read_data("ordinal")

ovt_fit <- function(d, model, spec, case, vterms = ovt_specs[[spec]]$vterms) {
  sp <- ovt_specs[[spec]]
  se <- sub("^pw_", "", case)
  ordreg_fit(d, "yord", sp$covs, "f1", vary = sp$vary, link = if (model == "genlogit") "logit" else "probit",
             seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w",
             modelTerms = sp$terms, cme = sp$cme, cmeDiff = !is.null(sp$cme), termTests = TRUE, varTests = TRUE,
             varyTerms = vterms)
}

# A margins table of several outcomes (rows out:j:key) as blocks with eq
# out<j>; the variance within each outcome (test-ordreg-terms.R's
# ot_put_margins())
ovt_put_margins <- function(block, tab, V, codes, J) {
  blank <- NULL
  for (j in seq_len(J)) {
    t <- tab[tab$outcome == j, ]
    t$key <- t$term_key
    ids <- rownames(V)[startsWith(rownames(V), paste0("out:", j, ":")) & sub("^out:[0-9]+:", "", rownames(V)) %in% t$term_key]
    Vj <- V[ids, ids, drop = FALSE]
    dimnames(Vj) <- list(sub("^out:[0-9]+:", "", ids), sub("^out:[0-9]+:", "", ids))
    blank <- rbind(blank, terms_put_margins(block, t, Vj, codes, "z", paste0("out", j)))
  }
  blank
}

# The generalized model's coefficients in the equation form, and their
# variance A V A' (test-ordreg-terms.R's ot_put_gen())
ovt_put_gen <- function(block, fit, codes, J, ratio = FALSE) {
  E <- J - 1
  tab <- if (ratio) fit$odds_ratios else fit$coefs
  tab <- tab[!tab$omitted, ]
  cn <- terms_canon_all(tab$term_key, codes)
  for (i in seq_len(nrow(tab))) {
    js <- if (is.na(tab$threshold[i])) seq_len(E) else tab$threshold[i]
    for (j in js) terms_put_table(block, paste0("eq", j), cn[i], "", tab[i, ], "z")
  }
  th <- fit$thresholds
  cons <- data.frame(estimate = -th$estimate, se = th$se)
  cons$z <- cons$estimate / cons$se
  cons$p <- 2 * stats::pnorm(-abs(cons$z))
  if (ratio) {
    cons$se <- exp(cons$estimate) * cons$se
    cons$estimate <- exp(cons$estimate)
  }
  for (j in seq_len(E)) terms_put_table(block, paste0("eq", j), "_cons", "", cons[j, ], "z")
  if (ratio) return(invisible())
  V <- fit$vcov
  thn <- rownames(V)
  thr <- paste0("thr:", seq_len(E))
  cols <- unique(sub("\\|thr:[0-9]+$", "", setdiff(thn, thr)))
  ccn <- terms_canon_all(cols, codes)
  A <- matrix(0, E * (length(cols) + 1), length(thn))
  rn <- character(0)
  r <- 0
  for (j in seq_len(E)) {
    for (cc in seq_along(cols)) {
      r <- r + 1
      vk <- paste0(cols[cc], "|thr:", j)
      A[r, if (vk %in% thn) match(vk, thn) else match(cols[cc], thn)] <- 1
      rn <- c(rn, paste0("eq", j, ":", ccn[cc]))
    }
    r <- r + 1
    A[r, match(thr[j], thn)] <- -1
    rn <- c(rn, paste0("eq", j, ":_cons"))
  }
  W <- A %*% V %*% t(A)
  terms_put(block, "", rep(rn, times = length(rn)), rep(rn, each = length(rn)), "V", as.vector(W))
}

ovt_run <- function(d, model, spec, case) {
  sp <- ovt_specs[[spec]]
  codes <- attr(d, "codes")
  fit <- ovt_fit(d, model, spec, case)
  J <- fit$fit$k_cat
  se <- sub("^pw_", "", case)
  terms_rows_env$out <- list()
  ovt_put_gen("coef", fit, codes, J)
  if (model == "genlogit") ovt_put_gen("ratio", fit, codes, J, ratio = TRUE)
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  blank <- ovt_put_margins("ame", fit$ame, fit$ame_vcov, codes, J)
  blank <- rbind(blank, ovt_put_margins("mem", fit$mem, fit$mem_vcov, codes, J))
  mm <- fit$mem_means
  terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
  p <- fit$pred_probs[fit$pred_probs$variable == "f1", ]
  blank <- rbind(blank, ovt_put_margins("pm_f1", p, fit$pm_vcov, codes, J))
  if (!is.null(sp$cme)) {
    if (sp$cme$moderator == "x2") {
      mx <- fit$cme[fit$cme$spec == 1, ]
      mx <- mx[!duplicated(mx$at), ]
      terms_put("mod_x2", "", "x2", paste0("at", mx$at), "value", mx$at_value)
    }
    blank <- rbind(blank, terms_put_cme(fit, 1, sp$block, sp$dblock, codes, "stat"))
  }
  ct <- fit$fit$constraint_test
  terms_put("ctest", "", "constraints", "", "stat", ct$chi2)
  terms_put("ctest", "", "constraints", "", "df", ct$df)
  terms_put("ctest", "", "constraints", "", "p", ct$p)
  ovt_put_tests("tterm", fit$term_tests, terms_canon_all(fit$term_tests$key, codes))
  ovt_put_tests("tvar", fit$var_tests, fit$var_tests$key)
  list(rows = terms_collect("ordinal", model, case, spec), blank = blank, fit = fit)
}
# A test table, with a test whose restricted fit has no maximum posted as
# unavailable = 1 (96c's reading of Stata's return-code row)
ovt_put_tests <- function(block, tab, names_) {
  terms_put_tests(block, tab, names_)
  na <- !is.na(tab$omit_reason) & tab$omit_reason == "term_test_unavailable"
  terms_put(block, "", names_[na], "", "unavailable", rep(1, sum(na)))
}
# The references, with Stata's return-code rows read as unavailable = 1, as
# 96c reads them
ovt_ref <- function(file, model, case, spec) {
  x <- terms_ref_rows(file, model, case, spec)
  rc <- x$quantity == "rc"
  x$quantity[rc] <- "unavailable"
  x$value[rc] <- 1
  x
}

for (model in c("genlogit", "genprobit")) {
  for (spec in names(ovt_specs)) {
    test_that(paste("varying terms in the generalized ordered model match pipeline 96:", model, spec), {
      d <- ovt_data()
      for (case in ovt_cases) {
        r <- ovt_run(d, model, spec, case)
        lab <- paste(model, spec, case)
        st <- ovt_ref(ovt_stata, model, case, spec)
        rr <- ovt_ref(ovt_r, model, case, spec)
        expect_gt(nrow(st), 0)
        expect_gt(nrow(rr), 0)
        terms_expect_parity(r$rows, st, r$blank, paste(lab, "(Stata)"))
        terms_expect_parity(r$rows, rr, r$blank, paste(lab, "(R)"))
        # no blank margin: every effect is identified
        expect_true(is.null(r$blank) || nrow(r$blank) == 0, label = paste(lab, "no blank margins"))
      }
    })
  }
}

# sim_ordinal (script 20), its labeled factors as factors with Stata's codes
ovt_read_sim_ordinal <- function() {
  d <- haven::read_dta(validation_path("data", "sim_ordinal.dta"))
  codes <- list()
  for (v in names(d)) {
    labs <- attr(d[[v]], "labels")
    if (!is.null(labs)) {
      labs <- sort(labs)
      d[[v]] <- factor(names(labs)[match(as.numeric(d[[v]]), labs)], levels = names(labs))
      codes[[v]] <- stats::setNames(as.character(labs), names(labs))
    }
  }
  d <- as.data.frame(haven::zap_labels(d))
  if (!is.factor(d$f1)) {
    d$f1 <- factor(d$f1, levels = sort(unique(d$f1)))
    codes$f1 <- stats::setNames(levels(d$f1), levels(d$f1))
  }
  attr(d, "codes") <- codes
  d
}

test_that("edge row Y12: varying terms with negative fitted probabilities (negative_probabilities unchanged)", {
  d <- ovt_read_sim_ordinal()
  codes <- attr(d, "codes")
  d1 <- d[1:300, ]
  fit <- ordreg_fit(d1, "y_ord", character(0), character(0), vary = c("x1", "x2", "f1"), modelTerms = ovt_main_terms,
                    varyTerms = list(c("x1", "x2")))
  J <- fit$fit$k_cat
  terms_rows_env$out <- list()
  ovt_put_gen("coef", fit, codes, J)
  terms_put("fit", "", "", "", "N", fit$fit$n)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  terms_put("negp", "", "", "", "n_neg", fit$fit$n_negative)
  terms_put("negp", "", "", "", "min_p", min(fit$fitted))
  rows <- terms_collect("ordinal", "genlogit", "oim", "y12")
  st <- ovt_ref(ovt_stata, "genlogit", "oim", "y12")
  rr <- ovt_ref(ovt_r, "genlogit", "oim", "y12")
  expect_gt(nrow(st), 0)
  terms_expect_parity(rows, st, NULL, "Y12 (Stata)")
  terms_expect_parity(rows, rr, NULL, "Y12 (R)")
  expect_identical(fit$fit$n_negative, 2L)
  expect_equal(min(fit$fitted), -0.0807728, tolerance = 1e-6)
  neg <- Filter(function(n) n$code == "negative_probabilities", fit$notes)
  expect_length(neg, 1)
  expect_identical(neg[[1]]$data, list(n = 2L))
  # every column varies: no parallel component, so no vary_component_parallel
  expect_false("vary_component_parallel" %in% note_codes(fit))
})

ovt_note <- function(fit, code) Filter(function(n) n$code == code, fit$notes)

test_that("a varying term with a parallel component draws vary_component_parallel, once per (term, variable)", {
  d <- ovt_data()
  times <- terms_times
  g1 <- ovt_fit(d, "genlogit", "g1", "oim")
  n1 <- ovt_note(g1, "vary_component_parallel")
  expect_length(n1, 2)
  expect_identical(lapply(n1, `[[`, "data"), list(
    list(variables = c("x1", "x2"), label = paste0("x1", times, "x2"), variable = "x1"),
    list(variables = c("x1", "x2"), label = paste0("x1", times, "x2"), variable = "x2")))
  # the components vary too (g3), or the product is parallel (g2): none
  expect_length(ovt_note(ovt_fit(d, "genlogit", "g3", "oim"), "vary_component_parallel"), 0)
  expect_length(ovt_note(ovt_fit(d, "genlogit", "g2", "oim"), "vary_component_parallel"), 0)
  # one component varies: only the other is named
  f <- ordreg_fit(d, "yord", "x2", "f1", vary = "x1", modelTerms = ovt_main_terms, varyTerms = list(c("x2", "x1")))
  n <- ovt_note(f, "vary_component_parallel")
  expect_length(n, 1)
  expect_identical(n[[1]]$data, list(variables = c("x2", "x1"), label = paste0("x1", times, "x2"), variable = "x2"))
  # a factor x covariate product (g4): the factor and the covariate, in the
  # entry's order
  n4 <- ovt_note(ovt_fit(d, "genlogit", "g4", "oim"), "vary_component_parallel")
  expect_identical(vapply(n4, function(x) x$data$variable, ""), c("f1", "x2"))
  expect_identical(n4[[1]]$data$label, paste0("f1", times, "x2"))
  # a square (g5): its variable once
  n5 <- ovt_note(ovt_fit(d, "genlogit", "g5", "oim"), "vary_component_parallel")
  expect_length(n5, 1)
  expect_identical(n5[[1]]$data, list(variables = c("x1", "x1"), label = paste0("x1", terms_squared), variable = "x1"))
  # a component without a main effect in the model: hierarchy speaks, not
  # vary_component_parallel
  f <- ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = list("x1", c("x1", "x2"), "f1"), varyTerms = list(c("x1", "x2")))
  expect_identical(vapply(ovt_note(f, "vary_component_parallel"), function(x) x$data$variable, ""), "x1")
  expect_true("hierarchy" %in% note_codes(f))
})

test_that("varyTerms entries the panel cannot produce: vary_term_not_in_model, vary_term_main, term_too_many, bad_argument", {
  d <- ovt_data()
  times <- terms_times
  r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = list("x1", "x2", "f1"), varyTerms = list(c("x1", "x2"))),
                     "vary_term_not_in_model")
  expect_identical(r$data, list(variables = c("x1", "x2"), label = paste0("x1", times, "x2")))
  r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = list("x1", c("x1", "x1"), "x2", "f1"),
                                varyTerms = list(c("x2", "x2"))), "vary_term_not_in_model")
  expect_identical(r$data, list(variables = c("x2", "x2"), label = paste0("x2", terms_squared)))
  # with modelTerms NULL (main effects only) no product is in the model
  expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", varyTerms = list(c("x1", "x2"))), "vary_term_not_in_model")
  r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms, varyTerms = list("x1")), "vary_term_main")
  expect_identical(r$data, list(variable = "x1"))
  r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms, varyTerms = list(c("x1", "x2"), "f1")),
                     "vary_term_main")
  expect_identical(r$data, list(variable = "f1"))
  for (bad in list(c("x1", "x2"), list(NA_character_), list(1))) {
    r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms, varyTerms = bad), "bad_argument")
    expect_identical(r$data, list(argument = "varyTerms"))
  }
  # a term of more than two variables has its own rejection, as in the
  # model's terms (D5f; D5e-F-05)
  r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms, varyTerms = list(c("x1", "x2", "f1"))),
                     "term_too_many")
  expect_identical(r$data, list(variables = c("x1", "x2", "f1"), label = paste0("x1", times, "x2", times, "f1")))
  # a term in vary: vary_term, its code and data unchanged (its text, W27, is the layer's)
  r <- expect_reject(ordreg_fit(d, "yord", c("x1", "x2"), "f1", vary = list("x2", c("x1", "x2")), modelTerms = ovt_main_terms),
                     "vary_term")
  expect_identical(r$data, list(variables = c("x1", "x2"), label = paste0("x1", times, "x2")))
})

test_that("varyTerms empty leaves the fit identical; a duplicated entry is the same term", {
  d <- ovt_data()
  a <- ordreg_fit(d, "yord", "x1", "f1", vary = "x2", modelTerms = ovt_main_terms, varTests = TRUE)
  expect_identical(ordreg_fit(d, "yord", "x1", "f1", vary = "x2", modelTerms = ovt_main_terms, varTests = TRUE, varyTerms = NULL), a)
  expect_identical(ordreg_fit(d, "yord", "x1", "f1", vary = "x2", modelTerms = ovt_main_terms, varTests = TRUE, varyTerms = list()), a)
  b <- ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms)
  expect_identical(ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms, varyTerms = list()), b)
  g <- ovt_fit(d, "genlogit", "g1", "oim")
  g2 <- ovt_fit(d, "genlogit", "g1", "oim", vterms = list(c("x1", "x2"), c("x2", "x1")))
  expect_identical(g2$coefs, g$coefs)
  expect_identical(g2$vcov, g$vcov)
})

test_that("Brant is unchanged by varying terms, and the ordered model shows no turning point for a varying square", {
  d <- ovt_data()
  g <- ovt_fit(d, "genlogit", "g1", "oim")
  po <- ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = ovt_main_terms)
  expect_identical(g$brant, po$brant)
  # the constraint test counts the varying product's column: J - 2 constraints
  expect_equal(g$fit$constraint_test$df, g$fit$k_cat - 2)
  f <- ordreg_fit(d, "yord", c("x1", "x2"), "f1", modelTerms = list("x1", c("x1", "x1"), "x2", "f1"), varyTerms = list(c("x1", "x1")),
                  turningPoints = TRUE)
  expect_null(f$turning_points)
  expect_true("turning_point_not_monotone" %in% note_codes(f))
})

test_that("the term form of the separation pairs (W25, W26)", {
  # a varying product whose column alone separates threshold 1: every row
  # with y = 1 has x1 x2 below every other row's
  set.seed(96001)
  n <- 600
  d <- data.frame(x1 = stats::rnorm(n), x2 = stats::rnorm(n))
  p <- d$x1 * d$x2
  d$y <- ifelse(p < stats::quantile(p, 0.2), 1L, sample(2:3, n, replace = TRUE))
  r <- expect_reject(ordreg_fit(d, "y", c("x1", "x2"), modelTerms = list("x1", "x2", c("x1", "x2")), varyTerms = list(c("x1", "x2"))),
                     "separation_vary")
  pr <- r$data$pairs
  key <- term_key_prod("cov:x1", "cov:x2")
  expect_identical(pr$key, key)
  expect_identical(pr$threshold, 1L)
  expect_true(pr$complete)
  expect_true(is.na(pr$variable))
  expect_identical(pr$label, paste0("x1", terms_times, "x2"))
  expect_identical(pr$term_key, key)
  expect_identical(pr$term_label, paste0("x1", terms_times, "x2"))
  # a main effect's pairs keep 1.2.1's columns
  d$y <- ifelse(d$x1 < stats::quantile(d$x1, 0.2), 1L, sample(2:3, n, replace = TRUE))
  r <- expect_reject(ordreg_fit(d, "y", "x2", vary = "x1"), "separation_vary")
  expect_identical(names(r$data$pairs), c("key", "variable", "level", "label", "threshold", "threshold_label", "complete"))
  # the combination's pairs (ordreg_vary_term_pairs() on a factor x covariate
  # product's level column, beside a main effect's column)
  rows <- terms_rows("x2", "f1", list(f1 = c("a", "b", "c")), list("x2", "f1", c("f1", "x2")))
  pk <- term_key_prod(term_key_fac("f1", "b"), "cov:x2")
  pairs <- data.frame(key = c("cov:x2", pk), variable = c("x2", NA), level = NA_character_,
                      label = rows$rows$label[match(c("cov:x2", pk), rows$rows$key)], threshold = 1:2,
                      threshold_label = c("1|2", "2|3"), stringsAsFactors = FALSE)
  attr(pairs, "method") <- "c2c"
  tp <- ordreg_vary_term_pairs(pairs, rows$record)
  expect_identical(tp$term_key, c(NA, term_key_prod(term_key_factor("f1"), "cov:x2")))
  expect_identical(tp$term_label, c(NA, paste0("f1", terms_times, "x2")))
  expect_identical(attr(tp, "method"), "c2c")
  expect_identical(ordreg_vary_term_pairs(pairs[1, ], rows$record), pairs[1, ])
})

test_that("ordreg_vary_keys() is the one rule: the plot context and the layer's rows follow the fit", {
  d <- ovt_data()
  rows <- terms_rows(c("x1", "x2"), "f1", list(f1 = levels(d$f1)), ovt_main_terms)
  keys <- rows$rows$key
  # vary alone: 1.2.1's statement, identical()
  expect_identical(ordreg_vary_keys(keys, rows$rows, "x2"), keys[rows$rows$variable[match(keys, rows$rows$key)] %in% "x2"])
  pk <- term_key_prod("cov:x1", "cov:x2")
  expect_identical(ordreg_vary_keys(keys, rows$rows, "x2", list(c("x2", "x1")), rows$record), c("cov:x2", pk))
  expect_identical(ordreg_vary_keys(keys, rows$rows, character(0), list(c("x1", "x2")), rows$record), pk)
  # the options alone (the link test and the plot context's choice)
  expect_length(ordreg_vary_keys(NULL, NULL, character(0), NULL), 0)
  expect_length(ordreg_vary_keys(NULL, NULL, list(), list()), 0)
  expect_true(length(ordreg_vary_keys(NULL, NULL, "x2", NULL)) > 0)
  expect_true(length(ordreg_vary_keys(NULL, NULL, character(0), list(c("x1", "x2")))) > 0)
  # the plot context reproduces the fit's AME of x1 on each category
  for (spec in c("g1", "g4", "g5")) {
    sp <- ovt_specs[[spec]]
    fit <- ovt_fit(d, "genlogit", spec, "oim")
    pc <- ordreg_plot_context(fit, d, "yord", sp$covs, "f1", vary = sp$vary, varyTerms = sp$vterms, modelTerms = sp$terms)
    ctx <- pc$ctx
    st <- te_state_data(ctx)
    w <- te_weights(ctx, st)
    sl <- pc$model$slope(te_design(ctx, st), te_deriv(ctx, st, "x1"), w, st)
    am <- fit$ame[fit$ame$term_key == "cov:x1", ]
    expect_equal(unname(as.numeric(sl$est)), am$estimate[order(am$outcome)], tolerance = 1e-10, label = paste(spec, "plot slope"))
  }
  # the link test's design: none for a model with varying terms
  expect_null(ordreg_diag_design(ovt_fit(d, "genlogit", "g1", "oim"), d, "yord", c("x1", "x2"), "f1",
                                 modelTerms = ovt_main_terms, varyTerms = list(c("x1", "x2"))))
})
