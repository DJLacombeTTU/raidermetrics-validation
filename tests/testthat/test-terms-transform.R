# test-terms-transform.R
#
# Log and inverse hyperbolic sine (IHS) terms (INTERACTIONS_SPEC.md, Sections
# 2.2, 3.2 to 3.11 and 4; phase X5) against pipeline 85's references: Stata
# (stata_terms_transform.dta) and R (r_terms_transform.rds), under CONVENTIONS
# 7's decision rule (helper-terms.R). Pipeline 85 holds every family in one
# file, so its rows are selected by family as well as model, case and spec.
#
# Part A, the transformed covariates (spec "tr"), in every family: the model
# x1, f1, ln(income), asinh(wealth), ln(hours), ln(income) x x1, asinh(wealth)
# squared and ln(hours) squared, under every SE type and with weights:
# coefficients and their variance, the fit, the ratios (logit, the count
# models, zero inflation), the AME of x1 and f1's levels (block ame) and of
# income, wealth and hours each per unit of itself (ame_income, ame_wealth,
# ame_hours: the chain rule), the MEM (every variable at the means, a
# transformed one at the transformation of its mean), the predictive margins
# of f1, the conditional effects of income at x1's default values and of x1
# at income's (a log moderator: mean and one SD either side on income's own
# scale, then logged), their differences, income's moderator values, the
# turning points of wealth and hours on the term's scale and in units of x
# (the overflow of binary probit pw_robust, turning_point_units_blank), and
# the tests of each term and each variable.
#
# Part B, the outcome (Sections 3.10, 3.11 and 4), Linear Regression under
# every SE type and Panel Regression under every estimator (first
# differences over every row that enters a difference): the coefficients of
# the model on ln(y) (spec logy), on asinh(y) (ihsy) and on asinh(y / 100)
# (ihsy100); the log outcome's percentage effects (a covariate in levels and
# an IHS covariate 100 x the AME per unit, ln(income)'s elasticity its
# coefficient, a factor level the average of 100 (exp(Delta_i) - 1)); the IHS
# outcome's elasticities at the means with their variance; and the units
# check (e1, e100 and the change, the refit's elasticities those of the fit
# on y / 100). Then the log outcome's domain, OD-11's identity, the units
# check's materiality and a refit that fails (standing rule 9).
#
# Not compared, each by a settled decision: zero inflation's tvar row of f1,
# which the references take in the count equation only (X1-I: a variable's
# test takes both equations; X4 likewise left 81's count-only rows); the
# ordered and multinomial models have no turning points (decision 10), and
# 85 posts none. Zero inflation's x2 (the inflation equation's covariate) has
# an AME and MEM of its own in the module (1.0.0's rule); 85's blocks are the
# transformed model's variables only, so those rows are not posted. Since
# 1.3.0, zero inflation's Tests of Each Variable row of x2 (E2-1) and its
# term tests of the inflation equation (E4-2) are not compared either:
# pipeline 95 references them.

tr_covs <- c("x1", "income", "wealth", "hours")
tr_terms <- list("x1", "f1", "income", "wealth", "hours", c("income", "x1"), c("wealth", "wealth"), c("hours", "hours"))
tr_tf <- list(income = "log", wealth = "ihs", hours = "log")
tr_tn <- list("log:income" = "lninc", "ihs:wealth" = "ihsw", "log:hours" = "lnhrs")
tr_cme <- list(list(focal = "income", moderator = "x1"), list(focal = "x1", moderator = "income"))
tr_stata <- "stata_terms_transform.dta"
tr_r <- "r_terms_transform.rds"

# Pipeline 85's rows of one family, model, case and spec
tr_ref_rows <- function(file, family, model, case, spec) {
  x <- terms_read_ref(file)
  x[x$family == family & x$model == model & x$case == case & x$spec == spec, ]
}
# Compare one case with both references (85 has no estimability blocks:
# nothing is blank)
tr_expect <- function(r, family, model, case, spec, drop = function(x) x) {
  for (f in c(tr_stata, tr_r)) {
    ref <- drop(tr_ref_rows(f, family, model, case, spec))
    testthat::expect_gt(nrow(ref), 0)
    terms_expect_parity(r$rows, ref, r$blank, paste(family, model, case, spec, f))
  }
}
tr_se <- function(case) sub("pw_", "", case)
tr_pw <- function(case) grepl("pw_", case)

# One margins table split into 85's blocks: ame (x1 and f1's levels),
# ame_income, ame_wealth, ame_hours, each with its own variance
tr_put_ame <- function(tab, V, codes, stat_col, eq = "") {
  groups <- list(ame = c("cov:x1", tab$key[startsWith(tab$key, "fac:")]), ame_income = "cov:income",
                 ame_wealth = "cov:wealth", ame_hours = "cov:hours")
  blank <- NULL
  for (g in names(groups)) {
    t <- tab[tab$key %in% groups[[g]], ]
    ids <- intersect(rownames(V), t$key)
    blank <- rbind(blank, terms_put_margins(g, t, V[ids, ids, drop = FALSE], codes, stat_col, eq, tr_tn))
  }
  blank
}
# The conditional effects, their differences, income's moderator values,
# the turning points and the tests
tr_put_rest <- function(fit, codes, tp = TRUE, tests = TRUE) {
  blank <- terms_put_cme(fit, 1, "cme_income_x1", "dif_income_x1", codes, "stat", tr_tn)
  blank <- rbind(blank, terms_put_cme(fit, 2, "cme_x1_income", "dif_x1_income", codes, "stat", tr_tn))
  mx <- fit$cme[fit$cme$spec == 2, ]
  mx <- mx[!duplicated(mx$at), ]
  terms_put("mod_income", "", "income", paste0("at", mx$at), "value", mx$at_value)
  if (tp) for (x in c("wealth", "hours")) terms_put_tp(paste0("tp_", x), fit$turning_points, x)
  if (tests) {
    terms_put_tests("tterm", fit$term_tests, terms_canon_all(fit$term_tests$key, codes, tr_tn))
    terms_put_tests("tvar", fit$var_tests, fit$var_tests$key)
  }
  blank
}
# The blocks of a single-index fit with 1.0.0-style margins tables
tr_put_single <- function(fit, codes, stat_col, pm = TRUE) {
  blank <- tr_put_ame(fit$ame, fit$ame_vcov, codes, stat_col)
  blank <- rbind(blank, terms_put_margins("mem", fit$mem, fit$mem_vcov, codes, stat_col, "", tr_tn))
  if (pm) {
    p <- fit$pred_margins[fit$pred_margins$variable == "f1", ]
    ids <- p$key[!p$omitted]
    blank <- rbind(blank, terms_put_margins("pm_f1", p, fit$pm_vcov[ids, ids, drop = FALSE], codes, stat_col, "", tr_tn))
  }
  rbind(blank, tr_put_rest(fit, codes))
}
tr_put_fit <- function(fit, case, ll = TRUE, df = NULL) {
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (tr_se(case) == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  if (ll) terms_put("fit", "", "", "", "ll", fit$fit$ll)
  if (!is.null(df)) terms_put("fit", "", "", "", "df_r", df)
}
tr_opts <- function(tp = TRUE) list(modelTerms = tr_terms, transforms = tr_tf, cme = tr_cme, cmeDiff = TRUE,
                                    turningPoints = tp, termTests = TRUE, varTests = TRUE)

# ------------------------------------------------------- Part A: linear
test_that("pipeline 85, transformed covariates: linear regression", {
  d <- terms_read_data("ols")
  codes <- attr(d, "codes")
  for (case in c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")) {
    se <- tr_se(case)
    fit <- do.call(ols_fit, c(list(d, "y", tr_covs, "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                                   weights = if (tr_pw(case)) "w", ame = TRUE, mem = TRUE, predMargins = TRUE), tr_opts()))
    terms_rows_env$out <- list()
    terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "t", tr_tn)
    tr_put_fit(fit, case, ll = FALSE, df = fit$fit$df_r)
    blank <- tr_put_single(fit, codes, "t")
    tr_expect(list(rows = terms_collect("linear", "ols", case, "tr"), blank = blank), "linear", "ols", case, "tr")
  }
})

# ------------------------------------------- Part A: binary, fractional
for (fam in c("binary", "fractional")) {
  test_that(paste("pipeline 85, transformed covariates:", fam, "regression"), {
    d <- terms_read_data(fam)
    codes <- attr(d, "codes")
    for (link in c("logit", "probit")) for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      se <- tr_se(case)
      fn <- if (fam == "binary") binreg_fit else fracreg_fit
      fit <- do.call(fn, c(list(d, if (fam == "binary") "ybin" else "yfrac", tr_covs, "f1", link = link, seType = se,
                                cluster = if (se == "cluster") "cluster_id", weights = if (tr_pw(case)) "w"), tr_opts()))
      terms_rows_env$out <- list()
      terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "z", tr_tn)
      tr_put_fit(fit, case)
      if (link == "logit") terms_put_coefs("ratio", fit$odds_ratios, NULL, codes, "z", tr_tn)
      blank <- tr_put_single(fit, codes, "z")
      tr_expect(list(rows = terms_collect(fam, link, case, "tr"), blank = blank), fam, link, case, "tr")
      # the IHS square's turning point in units of wealth overflows (tau = 905)
      if (fam == "binary" && link == "probit" && case == "pw_robust") {
        expect_true("turning_point_units_blank" %in% note_codes(fit))
        expect_true(is.na(fit$turning_points$tpx[fit$turning_points$variable == "wealth"]))
      }
    }
  })
}

# ------------------------------------------------------ Part A: count
test_that("pipeline 85, transformed covariates: Poisson and negative binomial regression", {
  d <- terms_read_data("count")
  codes <- attr(d, "codes")
  for (model in c("poisson", "nb2", "poisson_ni")) {
    cases <- if (model == "poisson_ni") c("oim", "robust") else c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
    for (case in cases) {
      se <- tr_se(case)
      fit <- do.call(countreg_fit, c(list(d, if (model == "poisson_ni") "ynonint" else "ycnt", tr_covs, "f1", exposure = "months",
                                          model = if (model == "nb2") "nb2" else "poisson", seType = se,
                                          cluster = if (se == "cluster") "cluster_id", weights = if (tr_pw(case)) "w"), tr_opts()))
      terms_rows_env$out <- list()
      terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "z", c(tr_tn, list(lnalpha = "/lnalpha")))
      if (model == "nb2") {
        la <- fit$dispersion[fit$dispersion$key == "lnalpha", ]
        terms_put("coef", "", "/lnalpha", "", "b", la$estimate)
        terms_put("coef", "", "/lnalpha", "", "se", la$se)
      }
      tr_put_fit(fit, case)
      terms_put_coefs("ratio", fit$irr, NULL, codes, "z", tr_tn)
      if (model == "nb2") {
        for (k in c("lnalpha", "alpha")) {
          r <- fit$dispersion[fit$dispersion$key == k, ]
          nm <- if (k == "lnalpha") "/lnalpha" else "alpha"
          terms_put("ratio", "", nm, "", "b", r$estimate)
          terms_put("ratio", "", nm, "", "se", r$se)
        }
      }
      blank <- tr_put_single(fit, codes, "z")
      tr_expect(list(rows = terms_collect("count", model, case, "tr"), blank = blank), "count", model, case, "tr")
    }
  }
})

# --------------------------------------------- Part A: zero inflation
tr_zi_name <- function(key, codes) {
  if (key == "lnalpha") return(c("", "/lnalpha"))
  if (startsWith(key, "eq:inflate|")) return(c("inflate", terms_canon(sub("^eq:inflate\\|", "", key), codes, tr_tn)))
  c("yzi", terms_canon(key, codes, tr_tn))
}
tr_zi_stat <- function(r) { r$z <- r$estimate / r$se; r$p <- 2 * stats::pnorm(-abs(r$z)); r }
test_that("pipeline 85, transformed covariates: zero-inflated Poisson and negative binomial regression", {
  d <- terms_read_data("zi")
  codes <- attr(d, "codes")
  for (model in c("zip", "zinb")) for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    se <- tr_se(case)
    fit <- do.call(countreg_fit, c(list(d, "yzi", tr_covs, "f1", exposure = "months", model = if (model == "zinb") "nb2" else "poisson",
                                        seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (tr_pw(case)) "w",
                                        zeroInflated = TRUE, inflCovs = "x2", inflFactors = "f1"), tr_opts()))
    terms_rows_env$out <- list()
    cf <- fit$coefs
    nm <- t(vapply(cf$key, tr_zi_name, c("", ""), codes = codes))
    ok <- !cf$omitted
    terms_put_table("coef", nm[ok, 1], nm[ok, 2], "", cf[ok, ], "z")
    if (model == "zinb") terms_put_table("coef", "", "/lnalpha", "", tr_zi_stat(fit$dispersion[fit$dispersion$key == "lnalpha", ]), "z")
    vn <- vapply(rownames(fit$vcov), function(k) { x <- tr_zi_name(k, codes); paste0(x[1], ":", x[2]) }, "")
    terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(fit$vcov))
    tr_put_fit(fit, case)
    ir <- fit$irr[!fit$irr$omitted, ]
    inm <- t(vapply(ir$key, tr_zi_name, c("", ""), codes = codes))
    terms_put_table("ratio", inm[, 1], inm[, 2], "", ir, "z")
    zr <- cf[cf$equation == "inflate" & !cf$omitted, ]
    znm <- t(vapply(zr$key, tr_zi_name, c("", ""), codes = codes))
    terms_put_table("ratio", znm[, 1], znm[, 2], "", zr, "z")
    if (model == "zinb") {
      terms_put_table("ratio", "", "/lnalpha", "", tr_zi_stat(fit$dispersion[fit$dispersion$key == "lnalpha", ]), "z")
      al <- fit$dispersion[fit$dispersion$key == "alpha", ]
      terms_put("ratio", "_diparm1", "alpha", "", "b", al$estimate)
      terms_put("ratio", "_diparm1", "alpha", "", "se", al$se)
    }
    # f1 is in both equations: its variable test takes both (X1-I), the
    # references' count equation only (not compared)
    fit$var_tests <- fit$var_tests[fit$var_tests$key != "f1", ]
    # 1.3.0 (EXTENSIONS_SPEC.md, Sections 3.4 and 3.6, E2-1 and E4-2): x2,
    # in the inflation equation only, has a row of its own in Tests of Each
    # Variable, and Tests of Model Terms tests the inflation equation's terms
    # (x2, f1); pipeline 85 posts neither, and pipeline 95 references both
    # (test-countreg-zi-infl-terms.R)
    expect_identical(fit$var_tests$key[fit$var_tests$key == "x2"], "x2")
    fit$var_tests <- fit$var_tests[fit$var_tests$key != "x2", ]
    expect_identical(fit$term_tests$key[fit$term_tests$equation == "inflate"],
                     c("eq:inflate|cov:x2", "eq:inflate|fac:2:f1"))
    fit$term_tests <- fit$term_tests[fit$term_tests$equation == "count", ]
    # x2, in the inflation equation only, has an effect of its own (1.0.0's
    # rule) that 85 does not post (its blocks are the transformed model's)
    keep <- setdiff(rownames(fit$mem_vcov), "cov:x2")
    fit$mem <- fit$mem[fit$mem$key != "cov:x2", ]
    fit$mem_vcov <- fit$mem_vcov[keep, keep, drop = FALSE]
    blank <- tr_put_single(fit, codes, "z")
    tr_expect(list(rows = terms_collect("zi", model, case, "tr"), blank = blank), "zi", model, case, "tr",
              drop = function(x) x[!(x$block == "tvar" & x$term == "f1"), ])
  }
})

# ------------------------------------ Part A: Tobit, truncated, interval
tr_put_lim <- function(fit, dep, codes, case) {
  cf <- fit$coefs
  ok <- !cf$omitted
  terms_put_table("coef", dep, terms_canon_all(cf$key[ok], codes, tr_tn), "", cf[ok, ], "z")
  ls <- tr_zi_stat(fit$scale[fit$scale$key == "lnsigma", ])
  terms_put_table("coef", "", "/lnsigma", "", ls, "z")
  vn <- ifelse(rownames(fit$vcov) == "lnsigma", ":/lnsigma", paste0(dep, ":", terms_canon_all(rownames(fit$vcov), codes, tr_tn)))
  terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(fit$vcov))
  tr_put_fit(fit, case)
  blank <- NULL
  for (st in names(fit$margins)) {
    mg <- fit$margins[[st]]
    blank <- rbind(blank, tr_put_ame(mg$ame, mg$ame_vcov, codes, "z", st))
    blank <- rbind(blank, terms_put_margins("mem", mg$mem, mg$mem_vcov, codes, "z", st, tr_tn))
    p <- mg$pred_margins[mg$pred_margins$variable == "f1", ]
    ids <- p$key[!p$omitted]
    blank <- rbind(blank, terms_put_margins("pm_f1", p, mg$pm_vcov[ids, ids, drop = FALSE], codes, "z", st, tr_tn))
  }
  rbind(blank, tr_put_rest(fit, codes, tp = FALSE))
}
# The Tobit family's turning points: one per scale (eq), as 85 posts them
tr_put_lim_tp <- function(fit) {
  tp <- fit$turning_points
  for (x in c("wealth", "hours")) terms_put_tp(paste0("tp_", x), tp, x)
}
test_that("pipeline 85, transformed covariates: Tobit, truncated and interval regression", {
  for (model in c("tobit", "truncated", "intreg")) {
    d <- terms_read_data(if (model == "intreg") "interval" else "tobit")
    codes <- attr(d, "codes")
    cases <- switch(model, tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
                    truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster"),
                    intreg = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))
    for (case in cases) {
      lim <- if (model == "intreg") "two" else sub("_.*$", "", case)
      rest <- if (model == "intreg") case else sub("^[a-z]+_", "", case)
      se <- tr_se(rest)
      args <- c(list(d, switch(model, tobit = "ycens", truncated = "ytr", intreg = NULL), tr_covs, "f1",
                     model = if (model == "intreg") "interval" else model,
                     lower = if (lim != "upper") 0, upper = if (model != "truncated" && lim != "lower") 4, seType = se,
                     cluster = if (se == "cluster") "cluster_id", weights = if (tr_pw(rest)) "w", predMargins = TRUE),
                if (model == "intreg") list(lowerBound = "ylo", upperBound = "yhi"), tr_opts())
      fit <- do.call(limreg_fit, args)
      terms_rows_env$out <- list()
      dep <- switch(model, tobit = "ycens", truncated = "ytr", intreg = "yy")
      blank <- tr_put_lim(fit, dep, codes, rest)
      tr_put_lim_tp(fit)
      fam <- if (model == "intreg") "interval" else "limreg"
      tr_expect(list(rows = terms_collect(fam, model, case, "tr"), blank = blank), fam, model, case, "tr")
    }
  }
})

# ------------------------------------------ Part A: ordered, multinomial
# A margins table of several outcomes as blocks with eq out<j> (split as
# tr_put_ame() for the AME)
tr_put_multi <- function(block, tab, V, codes, J) {
  blank <- NULL
  for (j in seq_len(J)) {
    t <- tab[tab$outcome == j, ]
    t$key <- t$term_key
    ids <- rownames(V)[startsWith(rownames(V), paste0("out:", j, ":")) & sub("^out:[0-9]+:", "", rownames(V)) %in% t$term_key]
    Vj <- V[ids, ids, drop = FALSE]
    dimnames(Vj) <- list(sub("^out:[0-9]+:", "", ids), sub("^out:[0-9]+:", "", ids))
    blank <- rbind(blank, if (block == "ame") tr_put_ame(t, Vj, codes, "z", paste0("out", j)) else
      terms_put_margins(block, t, Vj, codes, "z", paste0("out", j), tr_tn))
  }
  blank
}
# The generalized model's coefficients in the equation form (as
# test-ordreg-terms.R's ot_put_gen)
tr_put_gen <- function(block, fit, codes, E, ratio = FALSE) {
  tab <- if (ratio) fit$odds_ratios else fit$coefs
  tab <- tab[!tab$omitted, ]
  cn <- terms_canon_all(tab$term_key, codes, tr_tn)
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
  ccn <- terms_canon_all(cols, codes, tr_tn)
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
test_that("pipeline 85, transformed covariates: ordered regression, proportional odds and generalized", {
  d <- terms_read_data("ordinal")
  codes <- attr(d, "codes")
  for (model in c("ologit", "oprobit", "genlogit", "genprobit")) for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    se <- tr_se(case)
    gen <- startsWith(model, "gen")
    link <- if (grepl("logit", model)) "logit" else "probit"
    fit <- do.call(ordreg_fit, c(list(d, "yord", if (gen) setdiff(tr_covs, "x1") else tr_covs, "f1", vary = if (gen) "x1" else character(0),
                                      link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                                      weights = if (tr_pw(case)) "w"), tr_opts(tp = FALSE)))
    J <- fit$fit$k_cat
    terms_rows_env$out <- list()
    if (gen) {
      tr_put_gen("coef", fit, codes, J - 1)
      if (link == "logit") tr_put_gen("ratio", fit, codes, J - 1, ratio = TRUE)
    } else {
      terms_put_coefs("coef", fit$coefs, NULL, codes, "z", tr_tn)
      th <- fit$thresholds
      cn <- paste0("/cut", seq_len(nrow(th)))
      terms_put("coef", "", cn, "", "b", th$estimate)
      terms_put("coef", "", cn, "", "se", th$se)
      V <- fit$vcov
      vn <- ifelse(startsWith(rownames(V), "thr:"), paste0("/cut", sub("^thr:", "", rownames(V))), terms_canon_all(rownames(V), codes, tr_tn))
      terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
      if (link == "logit") {
        terms_put_coefs("ratio", fit$odds_ratios, NULL, codes, "z", tr_tn)
        terms_put("ratio", "", cn, "", "b", th$estimate)
        terms_put("ratio", "", cn, "", "se", th$se)
      }
    }
    tr_put_fit(fit, case)
    blank <- tr_put_multi("ame", fit$ame, fit$ame_vcov, codes, J)
    blank <- rbind(blank, tr_put_multi("mem", fit$mem, fit$mem_vcov, codes, J))
    blank <- rbind(blank, tr_put_multi("pm_f1", fit$pred_probs[fit$pred_probs$variable == "f1", ], fit$pm_vcov, codes, J))
    blank <- rbind(blank, tr_put_rest(fit, codes, tp = FALSE))
    tr_expect(list(rows = terms_collect("ordinal", model, case, "tr"), blank = blank), "ordinal", model, case, "tr")
  }
})

test_that("pipeline 85, transformed covariates: multinomial logit and probit", {
  d <- terms_read_data("multinomial")
  codes <- attr(d, "codes")
  for (link in c("logit", "probit")) for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    se <- tr_se(case)
    fit <- do.call(mnreg_fit, c(list(d, "ymn", tr_covs, "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
                                     weights = if (tr_pw(case)) "w", baseLevel = "1", combineTests = FALSE), tr_opts(tp = FALSE)))
    J <- fit$fit$k_cat
    terms_rows_env$out <- list()
    cf <- fit$coefs
    ok <- !cf$omitted
    terms_put_table("coef", cf$outcome_label[ok], terms_canon_all(cf$term_key[ok], codes, tr_tn), "", cf[ok, ], "z")
    V <- fit$vcov
    vk <- rownames(V)
    vj <- sub("^eq:([0-9]+)\\|.*$", "\\1", vk)
    vn <- paste0(fit$fit$categories[as.integer(vj)], ":", terms_canon_all(sub("^eq:[0-9]+\\|", "", vk), codes, tr_tn))
    terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
    if (link == "logit") {
      rr <- fit$rrr[!fit$rrr$omitted, ]
      terms_put_table("ratio", rr$outcome_label, terms_canon_all(rr$term_key, codes, tr_tn), "", rr, "z")
    }
    tr_put_fit(fit, case)
    blank <- tr_put_multi("ame", fit$ame, fit$ame_vcov, codes, J)
    blank <- rbind(blank, tr_put_multi("mem", fit$mem, fit$mem_vcov, codes, J))
    blank <- rbind(blank, tr_put_multi("pm_f1", fit$pred_probs[fit$pred_probs$variable == "f1", ], fit$pm_vcov, codes, J))
    blank <- rbind(blank, tr_put_rest(fit, codes, tp = FALSE, tests = FALSE))
    pt <- fit$pred_tests
    nm <- vapply(pt$key, function(k) if (startsWith(k, "factor:")) paste0("i.", sub("^factor:", "", k)) else terms_canon(k, codes, tr_tn), "")
    terms_put("tterm", "", nm, "", "stat", pt$chi2)
    terms_put("tterm", "", nm, "", "df", pt$df)
    terms_put("tterm", "", nm, "", "p", pt$p)
    vt <- fit$var_tests
    terms_put("tvar", "", vt$key, "", "stat", vt$chi2)
    terms_put("tvar", "", vt$key, "", "df", vt$df)
    terms_put("tvar", "", vt$key, "", "p", vt$p)
    tr_expect(list(rows = terms_collect("multinomial", if (link == "logit") "mlogit" else "mprobit", case, "tr"), blank = blank),
              "multinomial", if (link == "logit") "mlogit" else "mprobit", case, "tr")
  }
})

# -------------------------------------------------------- Part A: panel
test_that("pipeline 85, transformed covariates: panel regression, every estimator", {
  d <- terms_read_data("panel")
  codes <- attr(d, "codes")
  for (case in c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw",
                 "be_model", "re_model", "re_cluster")) {
    est <- sub("_.*$", "", case)
    se <- sub("^[^_]*_", "", case)
    fit <- do.call(panelreg_fit, c(list(d, "y", "id", "t", tr_covs, "f1", estimator = if (est == "pool") "pooled" else est,
                                        seType = if (se == "model") "model" else "cluster", weights = if (se == "pw") "w",
                                        ame = TRUE, mem = TRUE, predMargins = est != "fd"), tr_opts()))
    terms_rows_env$out <- list()
    terms_put_coefs("coef", fit$coefs, NULL, codes, if (fit$fit$stat_type == "z") "stat" else "stat", tr_tn)
    V <- fit$vcov
    vn <- terms_canon_all(rownames(V), codes, tr_tn)
    terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
    terms_put("fit", "", "", "", "N", fit$fit$n)
    if (se != "model") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
    if (fit$fit$stat_type == "t") terms_put("fit", "", "", "", "df_r", fit$fit$df)
    sc <- if (fit$fit$stat_type == "z") "z" else "t"
    blank <- tr_put_single(fit, codes, sc, pm = est != "fd")
    tr_expect(list(rows = terms_collect("panel", est, case, "tr"), blank = blank), "panel", est, case, "tr")
  }
})

# ============================================================== Part B
# The outcome models of 85's Part B: x1, x2, treat, f1, ln(income),
# asinh(wealth), x1 x x2 and f1 x x2, on ln(ypos) (spec logy), on
# asinh(yihs) (ihsy) and on asinh(yihs / 100) (ihsy100), Linear Regression
# under every SE type and Panel Regression under every estimator
oc_covs <- c("x1", "x2", "treat", "income", "wealth")
oc_terms <- list("x1", "x2", "treat", "f1", "income", "wealth", c("x1", "x2"), c("f1", "x2"))
oc_tf <- list(income = "log", wealth = "ihs")
oc_levels <- c("x1", "x2", "treat")  # the covariates in levels
oc_lin_cases <- c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")
oc_panel_cases <- c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw",
                    "be_model", "re_model", "re_cluster")
oc_data <- function(fam) {
  d <- terms_read_data(if (fam == "linear") "ols" else "panel")
  d$yihs100 <- d$yihs / 100
  d
}
# One outcome fit: linear (ols) or panel (est from the case)
oc_fit <- function(d, fam, case, dep, tr) {
  if (fam == "linear") {
    se <- tr_se(case)
    return(ols_fit(d, dep, oc_covs, "f1", seType = se, cluster = if (se == "cluster") "cluster_id",
                   weights = if (tr_pw(case)) "w", modelTerms = oc_terms, transforms = oc_tf, depTransform = tr))
  }
  est <- sub("_.*$", "", case)
  se <- sub("^[^_]*_", "", case)
  panelreg_fit(d, dep, "id", "t", oc_covs, "f1", estimator = if (est == "pool") "pooled" else est,
               seType = if (se == "model") "model" else "cluster", weights = if (se == "pw") "w",
               modelTerms = oc_terms, transforms = oc_tf, depTransform = tr)
}
# The coefficients, their variance and the fit, as 85 posts them
oc_put_coef <- function(fit, fam, case, codes) {
  if (fam == "linear") {
    terms_put_coefs("coef", fit$coefs, fit$vcov, codes, "t", tr_tn)
    tr_put_fit(fit, case, ll = FALSE, df = fit$fit$df_r)
    return(invisible())
  }
  terms_put_coefs("coef", fit$coefs, NULL, codes, "stat", tr_tn)
  V <- fit$vcov
  vn <- terms_canon_all(rownames(V), codes, tr_tn)
  terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (!endsWith(case, "_model")) terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  if (fit$fit$stat_type == "t") terms_put("fit", "", "", "", "df_r", fit$fit$df)
}
oc_model <- function(fam, case) if (fam == "linear") "ols" else sub("_.*$", "", case)

test_that("pipeline 85, the log outcome: percentage effects, linear and panel regression", {
  for (fam in c("linear", "panel")) {
    d <- oc_data(fam)
    codes <- attr(d, "codes")
    for (case in if (fam == "linear") oc_lin_cases else oc_panel_cases) {
      fit <- oc_fit(d, fam, case, "ypos", "log")
      terms_rows_env$out <- list()
      oc_put_coef(fit, fam, case, codes)
      pe <- fit$percent_effects
      nm <- terms_canon_all(pe$key, codes, tr_tn)
      terms_put("pct", "", nm, "", "b", pe$estimate)
      terms_put("pct", "", nm, "", "se", pe$se)
      # 85 posts the statistic and the variance for the covariates in levels
      lv <- pe$variable %in% oc_levels & pe$kind == "approx_pct"
      terms_put("pct", "", nm[lv], "", "stat", pe$stat[lv])
      terms_put("pct", "", nm[lv], "", "p", pe$p[lv])
      ids <- pe$key[lv]
      terms_put_vcov("pct", "", fit$percent_effects_vcov[ids, ids, drop = FALSE], paste0(nm[lv], "|"))
      expect_identical(pe$kind, ifelse(pe$variable == "income", "elasticity", ifelse(is.na(pe$level), "approx_pct", "exact_pct")))
      expect_true("log_outcome_mean" %in% note_codes(fit))
      tr_expect(list(rows = terms_collect(fam, oc_model(fam, case), case, "logy"), blank = NULL), fam, oc_model(fam, case), case, "logy")
    }
  }
})

test_that("the log outcome: a value at or below 0 is rejected; without a transformation 1.0.0's elements", {
  d <- oc_data("linear")
  d$ypos[c(3, 9)] <- c(0, -1)
  r <- expect_reject(ols_fit(d, "ypos", c("x1", "x2"), "f1", depTransform = "log"), "log_domain_outcome")
  expect_identical(r$data, list(variable = "ypos", n = 2L))
  dp <- oc_data("panel")
  dp$ypos[5] <- 0
  r <- expect_reject(panelreg_fit(dp, "ypos", "id", "t", c("x1", "x2"), "f1", depTransform = "log"), "log_domain_outcome")
  expect_identical(r$data, list(variable = "ypos", n = 1L))
  expect_reject(ols_fit(d, "y", "x1", depTransform = "sqrt"), "bad_argument")
  fit <- ols_fit(oc_data("linear"), "ypos", c("x1", "x2"), "f1", depTransform = "none")
  # 1.4.0 adds positions (IMPROVEMENTS_SPEC.md, Section 3.5, rows ii and ii-6)
  expect_identical(names(fit), c("coefs", "fit", "vcov", "fitted", "residuals", "notes", "positions"))
  # the coefficients on ln(y) are those of ln(y) as the outcome
  d2 <- oc_data("linear")
  d2$ly <- log(d2$ypos)
  a <- ols_fit(d2, "ypos", c("x1", "x2"), "f1", depTransform = "log")
  b <- ols_fit(d2, "ly", c("x1", "x2"), "f1")
  expect_identical(a$coefs$estimate, b$coefs$estimate)
  expect_identical(a$vcov, b$vcov)
  # without interactions a factor level's percentage change is 100 (e^b - 1),
  # with SE 100 e^b SE(b) (OD-11), a covariate's 100 b, and ln(income)'s
  # elasticity its coefficient
  pe <- a$percent_effects
  cf <- a$coefs
  i <- match(pe$key, cf$key)
  lv <- !is.na(pe$level)
  expect_equal(pe$estimate[lv], 100 * (exp(cf$estimate[i[lv]]) - 1), tolerance = 1e-12)
  expect_equal(pe$se[lv], 100 * exp(cf$estimate[i[lv]]) * cf$se[i[lv]], tolerance = 1e-12)
  expect_equal(pe$estimate[!lv], 100 * cf$estimate[i[!lv]], tolerance = 1e-12)
  li <- ols_fit(d2, "ypos", c("x1", "income"), "f1", transforms = list(income = "log"), depTransform = "log")
  pi <- li$percent_effects
  expect_identical(pi$kind[pi$variable %in% "income"], "elasticity")
  expect_equal(pi$estimate[pi$key == "cov:income"], li$coefs$estimate[li$coefs$key == "log:income"], tolerance = 1e-12)
  expect_equal(pi$se[pi$key == "cov:income"], li$coefs$se[li$coefs$key == "log:income"], tolerance = 1e-12)
})

test_that("pipeline 85, the IHS outcome: elasticities and the units check, linear and panel regression", {
  for (fam in c("linear", "panel")) {
    d <- oc_data(fam)
    codes <- attr(d, "codes")
    for (case in if (fam == "linear") oc_lin_cases else oc_panel_cases) {
      model <- oc_model(fam, case)
      el_rows <- function(fit) {
        el <- fit$elasticities
        nm <- terms_canon_all(el$key, codes, tr_tn)
        terms_put("elas", "", nm, "", "b", el$estimate)
        terms_put("elas", "", nm, "", "se", el$se)
        ids <- el$key[!el$omitted]
        terms_put_vcov("elas", "", fit$elasticities_vcov[ids, ids, drop = FALSE], paste0(nm[!el$omitted], "|"))
      }
      # y as given: the elasticities and the units check
      fit <- oc_fit(d, fam, case, "yihs", "ihs")
      terms_rows_env$out <- list()
      oc_put_coef(fit, fam, case, codes)
      el_rows(fit)
      uc <- fit$units_check
      nm <- terms_canon_all(uc$key, codes, tr_tn)
      terms_put("units", "", nm, "", "e1", uc$e1)
      terms_put("units", "", nm, "", "e100", uc$e100)
      terms_put("units", "", nm, "", "change", uc$change)
      expect_identical(fit$elasticities$kind, ifelse(is.na(fit$elasticities$level), "elasticity", "pct_level"))
      expect_identical("ihs_units" %in% note_codes(fit), any(uc$material))
      expect_true("ihs_outcome_poisson" %in% note_codes(fit))
      tr_expect(list(rows = terms_collect(fam, model, case, "ihsy"), blank = NULL), fam, model, case, "ihsy")
      # y / 100: the units check's refit as a fit of its own
      fit100 <- oc_fit(d, fam, case, "yihs100", "ihs")
      terms_rows_env$out <- list()
      oc_put_coef(fit100, fam, case, codes)
      el_rows(fit100)
      expect_identical(fit100$elasticities$estimate, uc$e100)
      tr_expect(list(rows = terms_collect(fam, model, case, "ihsy100"), blank = NULL), fam, model, case, "ihsy100")
    }
  }
})

test_that("the units check: a material change, the absolute change near 0, and a refit that fails", {
  el <- data.frame(key = c("cov:a", "cov:b", "cov:c", "cov:d", "fac:1:f:2"), label = c("a", "b", "c", "d", "f: 2"),
                   kind = c(rep("elasticity", 4), "pct_level"), variable = c("a", "b", "c", "d", "f"),
                   level = c(NA, NA, NA, NA, "2"), estimate = c(1, 1, 1e-9, 2, 50), stringsAsFactors = FALSE)
  el100 <- el
  el100$estimate <- c(1.05, 1.2, 5e-9, -0.1, 52)
  uc <- te_units_check(el, el100)
  expect_equal(uc$change, c(5, 20, 4e-9, -105, 4), tolerance = 1e-12)
  expect_identical(uc$change_type, c("percent", "percent", "absolute", "percent", "percent"))
  expect_identical(uc$material, c(FALSE, TRUE, FALSE, TRUE, FALSE))
  # a units refit that fails is auxiliary (standing rule 9): no table, the
  # footnote's code, and the analysis with its elasticities kept
  testthat::local_mocked_bindings(te_units_refit = function(data, dep, fit) function() NULL)
  d <- oc_data("linear")
  fit <- ols_fit(d, "yihs", oc_covs, "f1", modelTerms = oc_terms, transforms = oc_tf, depTransform = "ihs")
  expect_null(fit$units_check)
  expect_true("units_check_unavailable" %in% note_codes(fit))
  expect_false("ihs_units" %in% note_codes(fit))
  expect_false(any(is.na(fit$elasticities$estimate)))
  dp <- oc_data("panel")
  fp <- panelreg_fit(dp, "yihs", "id", "t", oc_covs, "f1", modelTerms = oc_terms, transforms = oc_tf, depTransform = "ihs")
  expect_null(fp$units_check)
  expect_true("units_check_unavailable" %in% note_codes(fp))
})
