# test-ordreg-terms.R
#
# Ordered Regression with terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9
# and 4; phase X4) against pipeline 77's references: Stata
# (stata_terms_ordreg.dta; the generalized models' margins in Mata from the
# analytic derivatives, X1-F) and R (r_terms_ordreg.rds), under CONVENTIONS
# 7's decision rule (helper-terms.R). The proportional odds models (ologit,
# oprobit) and the generalized ones (genlogit, genprobit: x2 varies, every
# other column, the products and the square included, has one coefficient,
# decision 4) on yord, under oim, robust, cluster, pw_robust and pw_cluster:
# coefficients and thresholds (the generalized model in its equation form,
# eq<j>:_cons = -kappa_j), the odds ratios, AME, MEM and predicted
# probabilities for each outcome (eq out1 .. out4), conditional effects and
# differences, the tests of each term and each variable (a varying column's
# coefficients at every threshold), and the Brant test per column, products
# included (ologit, oim). No turning point: the ordered models show none
# (decision 10, turning_point_not_monotone), so T24's tp_x6, which pipeline
# 77 posts for the index as the other families do, is not compared; the
# INFO is checked instead. The edge cases (proportional odds models), T03's
# blanks against Stata's flags.

ot_data <- function() terms_read_data("ordinal", factors = "g50")
ot_cases <- function(model, spec) {
  if (startsWith(model, "gen") && spec != "main") return(character(0))
  tt_cases(spec, c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))
}

# A margins table of several outcomes (rows out:j:key) as blocks with eq
# out<j>; the variance within each outcome
ot_put_margins <- function(block, tab, V, codes, J) {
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

# The generalized model's coefficients in the equation form: a parallel
# column in every equation, a varying one at its threshold, eq<j>:_cons =
# -kappa_j; the variance A V A'
ot_put_gen <- function(block, fit, codes, J, ratio = FALSE) {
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

ot_run <- function(d, model, case, spec) {
  se <- sub("pw_", "", case)
  codes <- attr(d, "codes")
  a <- tt_args(spec)
  gen <- startsWith(model, "gen")
  link <- if (grepl("logit", model)) "logit" else "probit"
  if (spec == "main") a$turningPoints <- FALSE
  fit <- ordreg_fit(d, "yord", if (gen) setdiff(a$covs, "x2") else a$covs, a$factors, vary = if (gen) "x2" else character(0),
                    link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                    weights = if (startsWith(case, "pw_")) "w",
                    modelTerms = a$modelTerms, cme = a$cme, cmeDiff = a$cmeDiff, turningPoints = a$turningPoints,
                    termTests = a$termTests, varTests = a$varTests)
  J <- fit$fit$k_cat
  terms_rows_env$out <- list()
  if (gen) {
    ot_put_gen("coef", fit, codes, J)
    if (link == "logit") ot_put_gen("ratio", fit, codes, J, ratio = TRUE)
  } else {
    terms_put_coefs("coef", fit$coefs, NULL, codes, "z")
    th <- fit$thresholds
    cn <- paste0("/cut", seq_len(nrow(th)))
    terms_put("coef", "", cn, "", "b", th$estimate)
    terms_put("coef", "", cn, "", "se", th$se)
    V <- fit$vcov
    vn <- ifelse(startsWith(rownames(V), "thr:"), paste0("/cut", sub("^thr:", "", rownames(V))), terms_canon_all(rownames(V), codes))
    terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
    if (link == "logit" && spec == "main") {
      terms_put_coefs("ratio", fit$odds_ratios, NULL, codes, "z")
      terms_put("ratio", "", cn, "", "b", th$estimate)
      terms_put("ratio", "", cn, "", "se", th$se)
    }
  }
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  blank <- ot_put_margins("ame", fit$ame, fit$ame_vcov, codes, J)
  if (spec %in% c("main", "t03")) {
    for (f in if (spec == "main") c("f1", "f2") else "f1") {
      p <- fit$pred_probs[fit$pred_probs$variable == f, ]
      blank <- rbind(blank, ot_put_margins(paste0("pm_", f), p, fit$pm_vcov, codes, J))
    }
  }
  if (spec == "main") {
    blank <- rbind(blank, ot_put_margins("mem", fit$mem, fit$mem_vcov, codes, J))
    mm <- fit$mem_means
    terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
    mx <- fit$cme[fit$cme$spec == 1, ]
    mx <- mx[!duplicated(mx$at), ]
    terms_put("mod_x2", "", "x2", paste0("at", mx$at), "value", mx$at_value)
    for (i in seq_along(tt_cme)) blank <- rbind(blank, terms_put_cme(fit, i, tt_cme[[i]]$block, tt_cme[[i]]$dblock, codes, "stat"))
    terms_put_tests("tterm", fit$term_tests, terms_canon_all(fit$term_tests$key, codes))
    terms_put_tests("tvar", fit$var_tests, fit$var_tests$key)
    if (model == "ologit" && case == "oim") {
      br <- fit$brant$table
      nm <- ifelse(br$term == "overall", "_all", terms_canon_all(br$term, codes))
      terms_put("brant", "", nm, "", "stat", br$chi2)
      terms_put("brant", "", nm, "", "df", br$df)
      terms_put("brant", "", nm, "", "p", br$p)
    }
  }
  if (spec == "t01") blank <- rbind(blank, terms_put_cme(fit, 1, "cme_x1_x2", NULL, codes, "stat"))
  list(rows = terms_collect("ordinal", model, case, spec), blank = blank, fit = fit)
}

for (model in c("ologit", "oprobit", "genlogit", "genprobit")) {
  for (spec in c("main", names(tt_edges))) {
    if (length(ot_cases(model, spec)) == 0) next
    test_that(paste("ordered regression with terms matches pipeline 77:", model, spec), {
      d <- ot_data()
      for (case in ot_cases(model, spec)) {
        r <- ot_run(d, model, case, spec)
        drop_tp <- function(x) x[x$block != "tp_x6", ]
        lab <- paste(model, spec, case)
        st <- terms_ref_rows("stata_terms_ordreg.dta", model, case, spec)
        rr <- terms_ref_rows("r_terms_ordreg.rds", model, case, spec)
        expect_gt(nrow(st), 0)
        terms_expect_parity(r$rows, drop_tp(st), r$blank, paste(lab, "(Stata)"))
        terms_expect_parity(r$rows, drop_tp(rr), r$blank, paste(lab, "(R)"))
        terms_expect_blanks(r$blank, st, lab)
        if (spec == "t24") {
          expect_null(r$fit$turning_points)
          expect_true("turning_point_not_monotone" %in% note_codes(r$fit))
        }
        if (spec == "t03") expect_true(all(c("effect_not_identified", "cell_empty") %in% note_codes(r$fit)))
      }
    })
  }
}

test_that("ordered regression: a term cannot vary across thresholds", {
  d <- ot_data()
  expect_reject(ordreg_fit(d, "yord", c("x1", "x3"), "f1", vary = list("x2", c("x1", "x2")),
                           modelTerms = list("x1", "x2", "x3", "f1", c("x1", "x2"))), "vary_term")
})
