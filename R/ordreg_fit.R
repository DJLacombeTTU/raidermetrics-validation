# ordreg_fit.R
#
# The plain ordered logit and probit estimator, the proportional odds model
# and the generalized model (ORDINAL_SPEC.md, Sections 1 and 3): model-based (OIM), robust and
# clustered standard errors, probability weights, odds ratios, average
# marginal effects and marginal effects at the means on every category,
# predicted probabilities by factor level, the model test, AIC and BIC, and
# the Brant test, matching Stata's ologit, oprobit, margins and brant. Base R
# only: no jmvcore (CLAUDE.md, hard rule 6), no formulas, no numerical
# derivatives. Predictors in `vary` get a coefficient for each threshold
# (ordreg_fit_gen(), below); with `vary` empty the fit is the proportional
# odds model's, exactly as before the generalized model existed (O3).
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome: numeric with at least three distinct values (in
#               value order), or a factor with at least three levels present
#               (in the listed order)
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors are unordered)
#   vary        predictors with a coefficient for each threshold (the Vary box,
#               OD6): numeric ones enter as covariates, factor or character
#               ones as factors (every level varies); each variable may be in
#               only one of covs, factors and vary
#   link        "logit" or "probit"
#   seType      "oim", "robust" or "cluster"
#   cluster     the cluster variable, used only when seType is "cluster"
#   weights     an optional probability-weight variable, allowed only with
#               seType "robust" or "cluster"
#   ciWidth     confidence level in percent
#   maxIter     the iteration limit (300, Stata's c(maxiter))
#   varyTerms   products and squares of modelTerms whose columns get a
#               coefficient for each threshold (EXTENSIONS_SPEC.md, Section
#               5): a list of character vectors of two names, as in
#               modelTerms (a square as c(x, x)); NULL (default) for none
#
# The steps, in order: the sample (listwise deletion and the weight steps,
# shared with ols_fit()); the outcome's categories (ordreg_outcome.R); factor
# levels whose rows all lie in the lowest or the highest category, dropped
# with their rows; covariates that order every category; collinear terms,
# checked with the intercept, which the thresholds absorb; Newton-Raphson;
# separation by a combination of predictors. n counts rows, not the sum of
# weights.
#
# Returns a list of class "raidermetrics_ordreg":
#   coefs, odds_ratios (logit; NULL for probit)
#             one row per slope term: key, label, type, variable, level,
#             estimate, se, z, p, lower, upper, omitted, omit_reason
#   thresholds  one row per threshold: key ("thr:<j>"), label ("1|2"),
#             estimate, se, lower, upper (no z or p, OD5)
#   ame, mem, pred_probs   one row per term (pred_probs: per level of every
#             factor, the reference included) and category: key
#             ("out:<j>:<term key>"), label, type, variable, level, term_key,
#             outcome (the category's index), outcome_label, estimate, se, z,
#             p, lower, upper, omitted, omit_reason. The predicted
#             probabilities' z and p are not shown (OD5) but are returned.
#   mem_at    the point at which the marginal effects at the means are
#             evaluated: the weighted means of the identified slope columns
#   brant     list(status, threshold, table): status "ok", "unavailable" (a
#             binary fit separated or failed, at threshold j) or
#             "not_applicable" (probit, weights or robust/clustered SEs) or
#             "no_slopes" (no identified slopes: nothing to test);
#             table: term ("_all", then each slope key), chi2, df, p
#   fit       n, n_dropped, n_negative_weights, n_zero_weights, n_perfect, k
#             (slopes), n_params (k + J - 1), categories (labels), k_cat,
#             ll, ll0, chi2, chi2_df, chi2_p, chi2_type ("LR" or "Wald"),
#             r2_p, aic, bic, n_clusters, sum_w, weighted, se_type, link,
#             ci_width, z_crit, reference_levels, iterations, criterion,
#             separation (the combination-check diagnostics)
#   vcov, ame_vcov, mem_vcov, pm_vcov   variance matrices, labeled by key
#   fitted    the n x J matrix of fitted category probabilities
#   notes     list of list(code, data)
# With weights, aic and bic are NA (CONVENTIONS.md, Section 4). Data problems
# that prevent estimation signal a "raidermetrics_reject" condition with a
# code (conditions.R).

ordreg_fit <- function(data, dep, covs = character(0), factors = character(0), vary = character(0),
                       link = c("logit", "probit"), seType = c("oim", "robust", "cluster"),
                       cluster = NULL, weights = NULL, ciWidth = 95, maxIter = 300,
                       modelTerms = NULL, transforms = NULL, cme = NULL, cmeDiff = FALSE,
                       turningPoints = FALSE, termTests = FALSE, varTests = FALSE, varyTerms = NULL) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  opts <- list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests, varTests = varTests)
  # The Vary box takes main effects only (decision 4): a term (two
  # variables) there is rejected (vary_term). Products and squares vary
  # through varyTerms (EXTENSIONS_SPEC.md, Section 5.3), each entry one of
  # the model's declared terms: a main effect there is rejected here
  # (vary_term_main, D-6), an entry not in the model after the design
  # (vary_term_not_in_model, ordreg_vary_term_notes())
  if (is.list(vary)) {
    long <- vary[lengths(vary) > 1]
    if (length(long) > 0) rm_reject("vary_term", variables = long[[1]], label = paste(long[[1]], collapse = terms_times))
    vary <- unlist(vary)
  }
  if (!is.null(varyTerms)) {
    if (!is.list(varyTerms) || !all(vapply(varyTerms, function(t) is.character(t) && length(t) >= 1 && !anyNA(t), TRUE))) {
      rm_reject("bad_argument", argument = "varyTerms")
    }
    # a term of more than two variables, as in the model's terms (D5e-F-05)
    for (t in varyTerms) terms_check_size(t, character(0), list())
    one <- varyTerms[lengths(varyTerms) == 1]
    if (length(one) > 0) rm_reject("vary_term_main", variable = one[[1]])
  }
  links <- c("logit", "probit")
  se_types <- c("oim", "robust", "cluster")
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
  # Stata does not allow pweights with vce(oim)
  if (weighted && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)
  # The Vary box's variables enter as covariates (numeric) or factors
  # (factor or character), and their columns get a coefficient for each
  # threshold (OD6)
  if (is.null(vary)) vary <- character(0)
  if (!is.character(vary) || anyNA(vary)) rm_reject("bad_argument", argument = "vary")
  vary_fac <- vapply(vary, function(v) is.factor(data[[v]]) || is.character(data[[v]]), TRUE)
  covs <- c(covs, vary[!vary_fac])
  factors <- c(factors, vary[vary_fac])

  # The sample, the outcome, and the factor levels in an extreme category
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  ordreg_outcome(s$y, dep)
  ex <- ordreg_extreme_levels(s, dep)
  outcome <- ordreg_outcome(ex$s$y, dep)
  J <- outcome$J
  if (length(outcome$empty) > 0) {
    ex$s$notes[[length(ex$s$notes) + 1]] <- rm_note("empty_category", variable = dep, categories = outcome$empty,
                                                    thresholds = ordreg_threshold_labels(outcome$labels))
  }
  if (J > 20) ex$s$notes[[length(ex$s$notes) + 1]] <- rm_note("dep_many_categories", variable = dep, k = J)
  prep <- terms_design(ex$s, data, ex$perfect, modelTerms, transforms)
  y <- outcome$y
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  notes <- prep$notes
  if (length(varyTerms) > 0) notes <- c(notes, ordreg_vary_term_notes(varyTerms, prep$record, vary, s$covs))
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

  # each covariate with a main effect, on its values (as binreg_fit())
  rt <- prep$record$terms
  sep_covs <- s$covs[s$covs %in% unlist(rt$variables[rt$kind == "main"])]
  sep_X <- matrix(as.numeric(unlist(ex$s$xcov[sep_covs], use.names = FALSE)), n, length(sep_covs),
                  dimnames = list(NULL, vapply(sep_covs, term_key_cov, "", USE.NAMES = FALSE)))
  ordreg_covariate_separation(y, sep_X, sep_covs, J)

  # Collinearity with the intercept included, since the thresholds absorb
  # it; the intercept is then dropped
  cc <- collinear_columns(X * sqrt(w), prep$col_keys)
  if (length(cc$collinear) > 0) {
    terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
    notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
  }
  idx <- sort(cc$idx)
  idx <- idx[prep$col_keys[idx] != "intercept"]
  id_keys <- prep$col_keys[idx]
  X1 <- X[, idx, drop = FALSE]
  k <- length(idx)
  n_params <- k + J - 1
  if (n - n_params < 1) rm_reject("too_few_observations", n = n, k = n_params)

  G <- NA_integer_
  if (clustered) {
    G <- length(unique(prep$g))
    if (G < 2) rm_reject("too_few_clusters", G = G)
    if (G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)
  }

  # The generalized model, when a column of the Vary box or of a term in
  # varyTerms is identified. The rule is ordreg_vary_keys(); the first
  # statement stays as it was, for pipelines 74 and 74b's tracers
  # (EXTENSIONS_SPEC.md, Section 5.3), and the second adds the terms' columns
  vary_keys <- id_keys[terms$variable[match(id_keys, terms$key)] %in% vary]
  if (length(varyTerms) > 0) vary_keys <- ordreg_vary_keys(id_keys, terms, vary, varyTerms, prep$record)
  if (length(vary_keys) > 0) {
    return(ordreg_fit_gen(list(
      data = data, dep = dep, link = link, seType = seType, weighted = weighted, ciWidth = ciWidth,
      maxIter = maxIter, s = s, ex = ex, outcome = outcome, J = J, prep = prep, y = y, X1 = X1, id_keys = id_keys,
      n = n, terms = terms, notes = notes, w = w, sum_w = sum_w, G = G, vary = vary, vary_keys = vary_keys,
      opts = opts)))
  }

  nr <- ordreg_newton(X1, y, w, J, link, maxIter)
  sep <- ml_combination_check(nr$theta, nr$d, nr$ll, nr$kappas, nr$status,
                              function(theta) ordreg_loglik(theta, X1, y, w, J, link), nr$state$log_boundary)
  sep <- ordreg_c2c(sep, nr$H, ordreg_bound_matrices(X1, y, J), w, k, always = FALSE)
  if (sep$reject) rm_reject("separation_combination", n = sep$n_boundary, diagnostics = sep)
  if (nr$status != "converged") rm_reject("not_converged", iterations = nr$iterations, status = nr$status)

  thr_keys <- paste0("thr:", seq_len(J - 1))
  all_keys <- c(id_keys, thr_keys)
  theta <- setNames(nr$theta, all_keys)
  Hinv <- nr$Hinv
  S <- nr$state$scores * w
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(all_keys, all_keys)

  # Coefficient and threshold tables, with z inference for the slopes
  z_crit <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)
  se <- sqrt(diag(V))
  zstat <- theta / se
  slope_terms <- terms[terms$type != "intercept", ]
  slope_terms$omitted <- !is.na(slope_terms$omit_reason)
  est <- match(slope_terms$key, id_keys)
  est[slope_terms$omitted] <- NA
  coefs <- data.frame(
    key = slope_terms$key, label = slope_terms$label, type = slope_terms$type,
    variable = slope_terms$variable, level = slope_terms$level,
    estimate = unname(theta[est]), se = unname(se[est]), z = unname(zstat[est]),
    p = unname(2 * stats::pnorm(-abs(zstat[est]))),
    lower = unname(theta[est] - z_crit * se[est]), upper = unname(theta[est] + z_crit * se[est]),
    omitted = slope_terms$omitted, omit_reason = slope_terms$omit_reason,
    stringsAsFactors = FALSE
  )
  rownames(coefs) <- NULL
  thresholds <- data.frame(
    key = thr_keys, label = ordreg_threshold_labels(outcome$labels),
    estimate = unname(theta[thr_keys]), se = unname(se[thr_keys]),
    lower = unname(theta[thr_keys] - z_crit * se[thr_keys]), upper = unname(theta[thr_keys] + z_crit * se[thr_keys]),
    stringsAsFactors = FALSE
  )

  # Marginal effects and predicted probabilities through the record
  # (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9; R/terms_effects.R); the tests
  # of model terms LR under oim (the restricted fit, failing locally:
  # standing rule 9), Wald otherwise
  lr_refit <- function(idx) {
    X_r <- X1[, -idx, drop = FALSE]
    r <- ordreg_newton(X_r, y, w, J, link, maxIter)
    sp <- ml_combination_check(r$theta, r$d, r$ll, r$kappas, r$status,
                               function(th) ordreg_loglik(th, X_r, y, w, J, link), r$state$log_boundary)
    if (r$status != "converged" || sp$reject) NULL else r$ll
  }
  tes <- te_setup(prep, terms, s, ex$s, data, ex$perfect, id_keys, X1, w)
  eff <- ordreg_terms_effects(tes, ordreg_te_model(theta, k, J, link), theta, V, z_crit, outcome$labels, opts,
                              if (seType == "oim") "lr" else "wald", lr_refit, nr$ll)
  notes <- c(notes, eff$notes)
  mem_at <- eff$mem_at

  # Fit statistics
  W <- sum(w)
  Wj <- vapply(seq_len(J), function(j) sum(w[y == j]), 0)
  ll <- nr$ll
  ll0 <- sum(Wj * log(Wj / W))
  mt <- ordreg_model_test(seType, theta[seq_len(k)], V, ll, ll0, J)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note

  brant <- if (link != "logit" || seType != "oim" || weighted) {
    list(status = "not_applicable", threshold = NA_integer_, table = NULL)
  } else if (ncol(X1) == 0) {
    # Nothing to test (ORDINAL_SPEC OD2)
    list(status = "no_slopes", threshold = NA_integer_, table = NULL)
  } else {
    ordreg_brant(X1, y, J)
  }
  if (!is.null(brant$table)) {
    brant$table$label <- c("Overall", coefs$label[match(brant$table$term[-1], coefs$key)])
  }

  fitted <- vapply(seq_len(J), function(j) ordreg_category(X1, theta, j, J, link)$p, numeric(n))
  if (n == 1) fitted <- matrix(fitted, 1)
  colnames(fitted) <- outcome$labels

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = ex$n_perfect, k = k, n_params = n_params,
    categories = outcome$labels, k_cat = J,
    ll = ll, ll0 = ll0, chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    r2_p = 1 - ll / ll0,
    aic = if (weighted) NA_real_ else -2 * ll + 2 * n_params,
    bic = if (weighted) NA_real_ else -2 * ll + n_params * log(n),
    n_clusters = G, sum_w = sum_w, weighted = weighted, se_type = seType, link = link,
    ci_width = ciWidth, z_crit = z_crit, reference_levels = prep$reference_levels,
    iterations = nr$iterations, criterion = nr$criterion, separation = sep
  )

  if (link == "logit" && te_has_products(tes$record)) notes[[length(notes) + 1]] <- rm_note("ratio_product")
  structure(
    c(list(
      coefs = coefs,
      thresholds = thresholds,
      odds_ratios = if (link == "logit") binreg_odds_ratios(coefs) else NULL,
      ame = eff$ame,
      mem = eff$mem,
      mem_at = mem_at,
      pred_probs = eff$pred_probs,
      brant = brant,
      fit = fit,
      vcov = V, ame_vcov = eff$ame_vcov, mem_vcov = eff$mem_vcov, pm_vcov = eff$pm_vcov,
      fitted = fitted, notes = notes
    ), eff$extra, list(positions = ex$s$rows)),
    class = "raidermetrics_ordreg"
  )
}

# The generalized ordered model (ORDINAL_SPEC.md, Section 1, "The generalized
# model"), called by ordreg_fit() when an identified column belongs to a
# variable of the Vary box. ctx holds the state of ordreg_fit() after the
# sample, the outcome, the perfect-prediction and covariate checks and the
# collinearity step. The steps:
#   1. the proportional odds model on the same columns: the start, and the
#      constraint test's null. A proportional odds fit rejected by the
#      separation rule rejects the generalized model too (it contains it);
#      one that does not converge leaves the constraint test missing;
#   2. Newton-Raphson for the generalized model from the proportional odds
#      estimates, each varying coefficient copied to every threshold, with
#      the feasibility check (every row's own category positive);
#   3. the separation rule, per threshold (C1 at threshold j: some row has
#      F(lambda_ij) or 1 - F(lambda_ij) below 2^-53; C2 unchanged), rejecting
#      with separation_vary and the involved predictors and thresholds
#      (ordreg_vary_separation());
#   4. the tables as in ordreg_fit(), with one coefficient row per threshold
#      for each varying term (columns threshold and threshold_label), the
#      constraint test, and the count of rows with a negative probability
#      for some category (note negative_probabilities).
# The result adds to the fields of ordreg_fit(): coefs$threshold,
# coefs$threshold_label and coefs$term_key; fit$vary, fit$n_varying,
# fit$n_negative, fit$constraint_test (type, chi2, df, p, and f: the clustered
# Wald statistic over q against F(q, G - 1), stored and not shown; a Wald
# test whose constraint variance lacks full rank is missing, with note
# constraint_test_rank) and
# fit$po (the proportional odds fit: ll, status and iterations);
# fit$separation also holds n_boundary_thr and min_log_thr per threshold.
ordreg_fit_gen <- function(ctx) {
  link <- ctx$link
  seType <- ctx$seType
  weighted <- ctx$weighted
  J <- ctx$J
  y <- ctx$y
  w <- ctx$w
  n <- ctx$n
  G <- ctx$G
  terms <- ctx$terms
  notes <- ctx$notes
  outcome <- ctx$outcome
  prep <- ctx$prep
  s <- ctx$s
  vary_keys <- ctx$vary_keys
  par_keys <- setdiff(ctx$id_keys, vary_keys)
  kp <- length(par_keys)
  kv <- length(vary_keys)
  X <- ctx$X1[, c(par_keys, vary_keys), drop = FALSE]
  n_params <- kp + kv * (J - 1) + J - 1
  if (n - n_params < 1) rm_reject("too_few_observations", n = n, k = n_params)

  # 0. The pre-fit check: a varying column that alone separates a split
  #    (a varying term's column with its term: ordreg_vary_term_pairs())
  split <- ordreg_vary_split_check(X, y, J, kp, kv, terms, outcome$labels)
  if (nrow(split) > 0) rm_reject("separation_vary", pairs = ordreg_vary_term_pairs(split, prep$record))

  # 1. The proportional odds fit, under the proportional odds rule (C2c
  #    included)
  po <- ordreg_newton(X, y, w, J, link, ctx$maxIter)
  sep_po <- ml_combination_check(po$theta, po$d, po$ll, po$kappas, po$status,
                                 function(theta) ordreg_loglik(theta, X, y, w, J, link), po$state$log_boundary)
  sep_po <- ordreg_c2c(sep_po, po$H, ordreg_bound_matrices(X, y, J), w, kp + kv, always = FALSE)
  if (sep_po$reject) rm_reject("separation_combination", n = sep_po$n_boundary, diagnostics = sep_po)
  po_ok <- po$status == "converged"

  # 2. The generalized fit
  start <- if (po_ok) ordreg_start_gen(po$theta, kp, kv, J) else c(numeric(kp + kv * (J - 1)), ordreg_start(y, w, J, 0, link))
  nr <- ordreg_newton_gen(X, y, w, J, link, kv, start, ctx$maxIter)

  # 3. The separation rule, per threshold, with C2c
  n_slopes <- kp + kv * (J - 1)
  sep <- ml_combination_check(nr$theta, nr$d, nr$ll, nr$kappas, nr$status,
                              function(theta) ordreg_loglik_gen(theta, X, y, w, J, link, kv), nr$state$log_boundary)
  sep <- ordreg_c2c(sep, nr$H, ordreg_bound_matrices_gen(X, y, J, kv), w, n_slopes)
  lb <- nr$state$log_boundary_thr
  sep$n_boundary_thr <- colSums(lb < -53 * log(2))
  sep$min_log_thr <- apply(lb, 2, min)
  if (sep$reject) {
    pairs <- ordreg_vary_combination(X, J, kp, kv, sep$rel_info, sep$n_boundary_thr > 0, nr$d, terms, outcome$labels)
    if (nrow(pairs) == 0) rm_reject("separation_combination", n = sep$n_boundary, diagnostics = sep)
    # n: the rows at the boundary at each listed threshold; n_rows: the
    # distinct rows at the boundary at any of them (the message's count)
    thr <- unique(pairs$threshold)
    rm_reject("separation_vary_combination", pairs = ordreg_vary_term_pairs(pairs, prep$record), method = attr(pairs, "method"),
              n = sep$n_boundary_thr[thr], n_rows = sum(apply(lb[, thr, drop = FALSE] < -53 * log(2), 1, any)),
              diagnostics = sep)
  }
  if (nr$status != "converged") rm_reject("not_converged", iterations = nr$iterations, status = nr$status)

  # The estimates and their variance
  thr_keys <- paste0("thr:", seq_len(J - 1))
  gam_keys <- unlist(lapply(seq_len(J - 1), function(j) paste0(vary_keys, "|thr:", j)))
  all_keys <- c(par_keys, gam_keys, thr_keys)
  theta <- setNames(nr$theta, all_keys)
  Hinv <- nr$Hinv
  S <- nr$state$scores * w
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(all_keys, all_keys)

  # Coefficients: one row per threshold for each varying term
  z_crit <- stats::qnorm(1 - (1 - ctx$ciWidth / 100) / 2)
  se <- sqrt(diag(V))
  zstat <- theta / se
  thr_labels <- ordreg_threshold_labels(outcome$labels)
  slope_terms <- terms[terms$type != "intercept", ]
  slope_terms$omitted <- !is.na(slope_terms$omit_reason)
  rows <- list()
  for (i in seq_len(nrow(slope_terms))) {
    tt <- slope_terms[i, ]
    js <- if (tt$key %in% vary_keys) seq_len(J - 1) else NA_integer_
    for (j in js) {
      key <- if (is.na(j)) tt$key else paste0(tt$key, "|thr:", j)
      m <- if (tt$omitted) NA_integer_ else match(key, all_keys)
      rows[[length(rows) + 1]] <- data.frame(
        key = key, label = tt$label, type = tt$type, variable = tt$variable, level = tt$level,
        threshold = j, threshold_label = if (is.na(j)) NA_character_ else thr_labels[j],
        estimate = unname(theta[m]), se = unname(se[m]), z = unname(zstat[m]),
        p = unname(2 * stats::pnorm(-abs(zstat[m]))),
        lower = unname(theta[m] - z_crit * se[m]), upper = unname(theta[m] + z_crit * se[m]),
        omitted = tt$omitted, omit_reason = tt$omit_reason, term_key = tt$key, stringsAsFactors = FALSE)
    }
  }
  coefs <- do.call(rbind, rows)
  rownames(coefs) <- NULL
  thresholds <- data.frame(
    key = thr_keys, label = thr_labels,
    estimate = unname(theta[thr_keys]), se = unname(se[thr_keys]),
    lower = unname(theta[thr_keys] - z_crit * se[thr_keys]), upper = unname(theta[thr_keys] + z_crit * se[thr_keys]),
    stringsAsFactors = FALSE
  )

  # Marginal effects and predicted probabilities through the record: the
  # columns in the fit's order (parallel, then varying); a varying column's
  # key stands for its coefficient at every threshold in the tests
  lr_refit <- function(idx) {
    keep <- setdiff(seq_along(theta), idx)
    par_r <- keep[keep <= kp]
    vary_r <- which(vapply(seq_len(kv), function(cc) all((kp + (seq_len(J - 1) - 1) * kv + cc) %in% keep), TRUE))
    X_r <- X[, c(par_r, kp + vary_r), drop = FALSE]
    r <- ordreg_newton_gen(X_r, y, w, J, link, length(vary_r), theta[keep], ctx$maxIter)
    if (r$status != "converged") NULL else r$ll
  }
  key_index <- function(keys) {
    unlist(lapply(keys, function(k) if (k %in% vary_keys) match(paste0(k, "|thr:", seq_len(J - 1)), all_keys) else match(k, all_keys)))
  }
  tes <- te_setup(prep, terms, s, ctx$ex$s, ctx$data, ctx$ex$perfect, c(par_keys, vary_keys), X, w)
  eff <- ordreg_terms_effects(tes, ordreg_te_model_gen(theta, kp, kv, J, link), theta, V, z_crit, outcome$labels, ctx$opts,
                              if (seType == "oim") "lr" else "wald", lr_refit, nr$ll, key_index)
  notes <- c(notes, eff$notes)
  mem_at <- eff$mem_at

  # Fit statistics, the model test on every slope coefficient, and the
  # constraint test
  W <- sum(w)
  Wj <- vapply(seq_len(J), function(j) sum(w[y == j]), 0)
  ll <- nr$ll
  ll0 <- sum(Wj * log(Wj / W))
  mt <- ordreg_model_test(seType, theta[seq_len(n_slopes)], V, ll, ll0, J)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note
  ct_type <- if (seType == "oim" && !weighted) "LR" else "Wald"
  ct <- ordreg_constraint_test(ct_type, theta, V, kp, kv, J, ll, if (po_ok) po$ll else NA_real_,
                               if (seType == "cluster") G else NA_integer_)
  if (!is.null(ct$note)) notes[[length(notes) + 1]] <- ct$note
  ct$note <- NULL
  if (!po_ok) notes[[length(notes) + 1]] <- rm_note("constraint_test_unavailable", status = po$status)
  if (weighted) notes[[length(notes) + 1]] <- rm_note("constraint_test_wald_weights")

  # The Brant test, as in the proportional odds model, on the identified
  # columns in model order
  X1 <- ctx$X1
  brant <- if (link != "logit" || seType != "oim" || weighted) {
    list(status = "not_applicable", threshold = NA_integer_, table = NULL)
  } else {
    ordreg_brant(X1, y, J)
  }
  if (!is.null(brant$table)) {
    brant$table$label <- c("Overall", slope_terms$label[match(brant$table$term[-1], slope_terms$key)])
  }

  # Fitted probabilities, signed, and the rows with a negative one
  fitted <- vapply(seq_len(J), function(j) ordreg_category_gen(X, theta, j, J, link, kv)$p, numeric(n))
  if (n == 1) fitted <- matrix(fitted, 1)
  colnames(fitted) <- outcome$labels
  n_negative <- sum(apply(fitted < 0, 1, any))
  if (n_negative > 0) notes[[length(notes) + 1]] <- rm_note("negative_probabilities", n = n_negative)

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = ctx$ex$n_perfect, k = n_slopes, n_params = n_params,
    categories = outcome$labels, k_cat = J,
    ll = ll, ll0 = ll0, chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    r2_p = 1 - ll / ll0,
    aic = if (weighted) NA_real_ else -2 * ll + 2 * n_params,
    bic = if (weighted) NA_real_ else -2 * ll + n_params * log(n),
    n_clusters = G, sum_w = ctx$sum_w, weighted = weighted, se_type = seType, link = link,
    ci_width = ctx$ciWidth, z_crit = z_crit, reference_levels = prep$reference_levels,
    iterations = nr$iterations, criterion = nr$criterion, separation = sep,
    vary = ctx$vary, n_varying = kv, n_negative = n_negative, constraint_test = ct,
    po = list(ll = po$ll, status = po$status, iterations = po$iterations)
  )

  if (link == "logit" && te_has_products(tes$record)) notes[[length(notes) + 1]] <- rm_note("ratio_product")
  structure(
    c(list(
      coefs = coefs,
      thresholds = thresholds,
      odds_ratios = if (link == "logit") binreg_odds_ratios(coefs) else NULL,
      ame = eff$ame,
      mem = eff$mem,
      mem_at = mem_at,
      pred_probs = eff$pred_probs,
      brant = brant,
      fit = fit,
      vcov = V, ame_vcov = eff$ame_vcov, mem_vcov = eff$mem_vcov, pm_vcov = eff$pm_vcov,
      fitted = fitted, notes = notes
    ), eff$extra, list(positions = ctx$ex$s$rows)),
    class = "raidermetrics_ordreg"
  )
}

# The columns that vary across thresholds (EXTENSIONS_SPEC.md, Section 5.3):
# the one rule, used by ordreg_fit(), the plot context, the layer's rows and
# the link test. Among `keys`, in their order: the columns whose variable is
# in `vary`, and the columns of each term in `varyTerms` (the model's
# products and squares, matched to the declared terms of `record` by their
# variables in either order; record is needed only with varyTerms). With
# `keys` NULL only the options are known (the link test and the choice of
# plot context, before any design): the requested entries are returned, so
# that length() > 0 says whether the model is the generalized one.
ordreg_vary_keys <- function(keys, terms, vary, varyTerms = NULL, record = NULL) {
  vary <- unlist(vary)
  if (is.null(keys)) return(c(vary, vapply(varyTerms, paste, "", collapse = ":")))
  out <- terms$variable[match(keys, terms$key)] %in% vary
  if (length(varyTerms) > 0) {
    out <- out | record$columns$term[match(keys, record$columns$key)] %in% ordreg_vary_term_keys(varyTerms, record)
  }
  keys[out]
}

# Each varyTerms entry's term key among the record's declared products and
# squares (its variables in either order; a square as c(x, x)); NA for an
# entry that is not one of them
ordreg_vary_term_keys <- function(varyTerms, record) {
  rt <- record$terms
  decl <- which(rt$kind %in% c("product", "square"))
  sig <- vapply(rt$variables[decl], function(t) paste(sort(t), collapse = "\r"), "")
  want <- vapply(varyTerms, function(t) paste(sort(t), collapse = "\r"), "")
  rt$key[decl][match(want, sig)]
}

# varyTerms against the model (EXTENSIONS_SPEC.md, Sections 5.3 and 5.4): an
# entry that is not one of the model's declared products or squares is
# rejected (vary_term_not_in_model, D-6, with the entry's label); then the
# INFO of decision 7, vary_component_parallel, for each varying term (an
# entry repeated in either order counts once) and each of its variables whose
# main effect is in the model but not in `vary`, once per (term, variable),
# with the term's label in the model
ordreg_vary_term_notes <- function(varyTerms, record, vary, covs) {
  tk <- ordreg_vary_term_keys(varyTerms, record)
  for (i in seq_along(varyTerms)) {
    if (is.na(tk[i])) {
      rm_reject("vary_term_not_in_model", variables = varyTerms[[i]], label = terms_term_label(varyTerms[[i]], covs, record$transforms))
    }
  }
  rt <- record$terms
  mains <- unlist(rt$variables[rt$kind == "main"])
  notes <- list()
  for (i in which(!duplicated(tk))) {
    t <- varyTerms[[i]]
    for (v in unique(t)) {
      if (v %in% mains && !(v %in% vary)) {
        notes[[length(notes) + 1]] <- rm_note("vary_component_parallel", variables = t, label = rt$label[match(tk[i], rt$key)],
                                             variable = v)
      }
    }
  }
  notes
}

# The term form of the separation pairs (EXTENSIONS_SPEC.md, Section 5.7; W25,
# W26): when a listed column belongs to a varying product or square, the
# columns term_key and term_label name its term, for the remedy (NA on the
# other rows); otherwise the pairs are returned as they are
ordreg_vary_term_pairs <- function(pairs, record) {
  m <- match(pairs$key, record$columns$key)
  is_term <- record$columns$kind[m] %in% c("product", "square")
  if (!any(is_term)) return(pairs)
  tk <- ifelse(is_term, record$columns$term[m], NA_character_)
  pairs$term_key <- tk
  pairs$term_label <- record$terms$label[match(tk, record$terms$key)]
  pairs
}
