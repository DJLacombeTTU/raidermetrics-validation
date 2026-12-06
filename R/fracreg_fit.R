# fracreg_fit.R
#
# The plain fractional logit and probit estimator (FRACTIONAL_SPEC.md,
# Sections 1 and 3): E(y | x) = G(x'b) for an outcome in [0, 1], estimated by
# Bernoulli quasi-maximum likelihood (Papke and Wooldridge 1996), with robust
# (the default), clustered and model-based standard errors, probability
# weights, odds ratios (logit), average marginal effects, marginal effects at
# the means, predictive margins, the log pseudolikelihood, the deviance R2,
# the Wald model test and the outcome summary, matching Stata's fracreg and
# margins (model-based: glm, family(binomial)). Base R only: no jmvcore
# (CLAUDE.md, hard rule 6), no glm(), no formulas, no numerical derivatives.
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome: numeric, every value in [0, 1] among the rows used
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors are unordered)
#   link        "logit" or "probit"
#   seType      "robust" (the default; decision 2), "cluster" or "oim"
#               (model-based: the inverse observed information at scale 1)
#   cluster     the cluster variable, used only when seType is "cluster"
#   weights     an optional probability-weight variable, allowed only with
#               seType "robust" or "cluster"
#   ciWidth     confidence level in percent
#   maxIter     the iteration limit (300)
#
# The steps, in order: the sample (listwise deletion and the weight steps,
# shared with the other estimators); the outcome's rules (fracreg_outcome.R);
# factor levels with no interior row whose rows are all at 0 or all at 1,
# dropped with their rows (step 1); covariates whose interior rows share one
# value and that split the rows at 0 from those at 1 (step 2); collinear
# terms; Newton-Raphson on the observed information; the combination check
# (step 3: C1 with C2a, C2b or C2c), deciding only when the interior rows'
# design is rank-deficient (the rank shortcut, step 0); the Hessian check
# (the observed information at the estimate must be positive definite). n
# counts rows, not the sum of weights.
#
# Returns a list of class "raidermetrics_fracreg":
#   coefs, odds_ratios (logit; NULL for probit), ame, mem, pred_margins
#             as binreg_fit()'s: one row per term (pred_margins per level of
#             every factor, the reference included), key, label, type,
#             variable, level, estimate, se, z, p, lower, upper, omitted,
#             omit_reason
#   mem_at    the weighted means of the identified columns
#   outcome_summary   the rows at 0, between 0 and 1, and at 1: n, percent
#             and, with weights, the weighted share
#   fit       n, n_dropped, n_negative_weights, n_zero_weights, n_perfect, k,
#             ll (the log pseudolikelihood), ll0 (the intercept-only fit's,
#             closed form), ll_sat, deviance, deviance0, r2_dev (1 - D / D0),
#             chi2, chi2_df, chi2_p, chi2_type ("Wald" in every fit),
#             n_clusters, sum_w, weighted, se_type, link, ci_width, z_crit,
#             y_mean (weighted with weights), binary, reference_levels,
#             iterations, criterion, min_eigen, rank_interior, separation
#             (the step 3 diagnostics)
#   vcov, ame_vcov, mem_vcov, pm_vcov   variance matrices, labeled by key
#   fitted    fitted means G(x'b) over the estimation sample
#   notes     list of list(code, data)
# Data problems that prevent estimation signal a "raidermetrics_reject"
# condition with a code (conditions.R).

fracreg_fit <- function(data, dep, covs = character(0), factors = character(0),
                        link = c("logit", "probit"), seType = c("robust", "cluster", "oim"),
                        cluster = NULL, weights = NULL, ciWidth = 95, maxIter = 300,
                        modelTerms = NULL, transforms = NULL, cme = NULL, cmeDiff = FALSE,
                        turningPoints = FALSE, termTests = FALSE, varTests = FALSE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  links <- c("logit", "probit")
  se_types <- c("robust", "cluster", "oim")
  if (missing(link)) link <- links[1]
  if (missing(seType)) seType <- se_types[1]
  if (!is.character(link) || length(link) != 1 || !(link %in% links)) rm_reject("bad_argument", argument = "link")
  if (!is.character(seType) || length(seType) != 1 || !(seType %in% se_types)) {
    rm_reject("bad_argument", argument = "seType")
  }
  if (!is.numeric(ciWidth) || length(ciWidth) != 1 || is.na(ciWidth) || ciWidth <= 0 || ciWidth >= 100) {
    rm_reject("bad_argument", argument = "ciWidth")
  }
  if (!is.numeric(maxIter) || length(maxIter) != 1 || is.na(maxIter) || maxIter < 0 || maxIter != round(maxIter)) {
    rm_reject("bad_argument", argument = "maxIter")
  }
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  if (weighted && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)

  # The sample, the outcome, and step 1 (factor levels)
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  outcome <- fracreg_outcome(s$y, dep)
  s$y <- outcome$y
  if (outcome$binary) s$notes[[length(s$notes) + 1]] <- rm_note("dep_binary", variable = dep)
  pl <- fracreg_perfect_levels(s, dep)
  prep <- terms_design(pl$s, data, pl$perfect, modelTerms, transforms)
  y <- prep$y
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  notes <- prep$notes
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

  # Step 2 (covariates)
  # each covariate with a main effect, on its values (as binreg_fit())
  rt <- prep$record$terms
  sep_covs <- s$covs[s$covs %in% unlist(rt$variables[rt$kind == "main"])]
  sep_X <- matrix(as.numeric(unlist(pl$s$xcov[sep_covs], use.names = FALSE)), n, length(sep_covs),
                  dimnames = list(NULL, vapply(sep_covs, term_key_cov, "", USE.NAMES = FALSE)))
  fracreg_covariate_separation(y, sep_X, sep_covs)

  cc <- collinear_columns(X * sqrt(w), prep$col_keys)
  k <- cc$k
  if (length(cc$collinear) > 0) {
    terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
    notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
  }
  if (n - k < 1) rm_reject("too_few_observations", n = n, k = k)

  G <- NA_integer_
  if (clustered) {
    G <- length(unique(prep$g))
    if (G < 2) rm_reject("too_few_clusters", G = G)
    if (G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)
  }

  # Identified columns in their original order, the intercept first
  idx <- sort(cc$idx)
  id_keys <- prep$col_keys[idx]
  X1 <- X[, idx, drop = FALSE]

  # Newton-Raphson, step 3 (only with a rank-deficient interior design), and
  # the Hessian check
  rank_interior <- fracreg_interior_rank(X1, y)
  nr <- fracreg_newton(X1, y, w, link, maxIter)
  sep <- fracreg_combination_check(nr, X1, y, w, link, rank_interior)
  if (sep$reject) rm_reject("separation_combination", n = sep$n_boundary, diagnostics = sep)
  if (nr$status != "converged") rm_reject("not_converged", iterations = nr$iterations, status = nr$status)
  eq <- binreg_equilibrate(nr$H)
  min_eigen <- if (eq$ok) min(eigen(nr$H * outer(eq$s, eq$s), symmetric = TRUE, only.values = TRUE)$values) else NA_real_
  if (!eq$ok || !(min_eigen > 0)) rm_reject("not_converged", iterations = nr$iterations, status = "singular")

  b <- setNames(nr$beta, id_keys)
  Hinv <- nr$Hinv
  S <- X1 * (w * nr$terms$lambda)
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(id_keys, id_keys)

  # Coefficient table, with z inference
  z_crit <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)
  se <- sqrt(diag(V))
  zstat <- b / se
  terms$omitted <- !is.na(terms$omit_reason)
  est <- match(terms$key, id_keys)
  est[terms$omitted] <- NA
  coefs <- data.frame(
    key = terms$key, label = terms$label, type = terms$type,
    variable = terms$variable, level = terms$level,
    estimate = unname(b[est]), se = unname(se[est]), z = unname(zstat[est]),
    p = unname(2 * stats::pnorm(-abs(zstat[est]))),
    lower = unname(b[est] - z_crit * se[est]), upper = unname(b[est] + z_crit * se[est]),
    omitted = terms$omitted, omit_reason = terms$omit_reason,
    stringsAsFactors = FALSE
  )

  # Marginal effects on E(y | x) = G(x'b): the binary analysis's formulas
  # with F replaced by G (binreg_margins.R), through the record; the tests of
  # model terms are Wald under every SE type (QML; INTERACTIONS_SPEC.md,
  # Section 3.9)
  eff <- binreg_terms_effects(prep, terms, s, pl, data, id_keys, X1, b, V, w, link, z_crit,
                              list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests,
                                   varTests = varTests), test_type = "wald")
  notes <- c(notes, eff$notes)
  slope_rows <- eff$slope_rows
  ame <- eff$ame
  ame_t <- eff$ame_t
  mem <- eff$mem
  mem_t <- eff$mem_t
  mem_at <- eff$mem_at
  pm <- eff$pm
  pm_t <- eff$pm_t
  pm_rows <- eff$pm_rows

  # Fit statistics: the log pseudolikelihood, the intercept-only fit's
  # (closed form), the saturated value, the deviances and the deviance R2
  # (FD2), and the Wald model test under every SE type (exception 2)
  W <- sum(w)
  ll <- nr$ll
  ybar <- sum(w * y) / W
  ll0 <- W * (ybar * log(ybar) + (1 - ybar) * log(1 - ybar))
  ll_sat <- sum(w * (ifelse(y > 0, y * log(y), 0) + ifelse(y < 1, (1 - y) * log(1 - y), 0)))
  D <- 2 * (ll_sat - ll)
  D0 <- 2 * (ll_sat - ll0)
  mt <- binreg_model_test("robust", b, V, ll, ll0)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = pl$n_perfect, k = k,
    ll = ll, ll0 = ll0, ll_sat = ll_sat, deviance = D, deviance0 = D0, r2_dev = 1 - D / D0,
    chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    n_clusters = G, sum_w = sum_w, weighted = weighted, se_type = seType, link = link,
    ci_width = ciWidth, z_crit = z_crit, y_mean = ybar, binary = outcome$binary,
    reference_levels = prep$reference_levels, iterations = nr$iterations, criterion = nr$criterion,
    min_eigen = min_eigen, rank_interior = rank_interior, separation = sep
  )

  structure(
    c(list(
      coefs = coefs,
      odds_ratios = if (link == "logit") binreg_odds_ratios(coefs) else NULL,
      ame = te_mark_blank(binreg_fill_rows(slope_rows, ame_t$table), ame$blank),
      mem = te_mark_blank(binreg_fill_rows(slope_rows, mem_t$table), mem$blank),
      mem_at = mem_at,
      pred_margins = te_mark_blank(binreg_fill_rows(pm_rows, pm_t$table), pm$blank),
      outcome_summary = fracreg_outcome_summary(y, w, weighted),
      fit = fit,
      vcov = V, ame_vcov = ame_t$vcov, mem_vcov = mem_t$vcov, pm_vcov = pm_t$vcov,
      fitted = unname(binreg_cdf(nr$eta, link)), notes = notes
    ), eff$extra, list(positions = pl$s$rows)),
    class = "raidermetrics_fracreg"
  )
}
