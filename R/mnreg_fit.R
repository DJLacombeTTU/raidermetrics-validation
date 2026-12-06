# mnreg_fit.R
#
# The plain multinomial logit and probit estimator (MULTINOMIAL_SPEC.md,
# Sections 1 and 3): coefficients by equation against a base outcome,
# model-based (OIM), robust and clustered standard errors, probability
# weights, relative risk ratios (logit), average marginal effects and
# marginal effects at the means on every
# outcome, predictive margins by factor level, the model test, AIC and BIC,
# and the two tests (each predictor across every equation; combining each
# pair of outcomes), matching Stata's mlogit and mprobit (its default
# normalization, every error's variance 1), margins, test and lrtest. Base R
# only: no jmvcore (CLAUDE.md, hard rule 6), no formulas, no numerical
# derivatives. The probit's probabilities and their derivatives come from
# adaptive Gauss-Hermite quadrature (mnreg_probit.R, MD3).
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome: numeric with at least three distinct values (in
#               value order), or a factor with at least three levels present
#               (in the listed order); at most 30 categories (MD1)
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors are unordered)
#   link        "logit" or "probit" (independent standard normal errors)
#   seType      "oim", "robust" or "cluster"
#   cluster     the cluster variable, used only when seType is "cluster"
#   weights     an optional probability-weight variable, allowed only with
#               seType "robust" or "cluster"
#   baseLevel   the base outcome's label (NULL: the first category present)
#   ciWidth     confidence level in percent
#   maxIter     the iteration limit (300, Stata's c(maxiter))
#   ame, mem, predMargins, predTests, combineTests, rrr
#               whether to compute the AMEs, the MEMs, the predictive margins,
#               test (a), test (b) and the relative risk ratios (each TRUE by
#               default). The jamovi layer passes its checkboxes, so a table
#               that is not shown is not computed: in particular the LR tests'
#               restricted fits run only when their table is on. A table not
#               computed is NULL in the result, with its variance matrix
#
# The steps, in order: the sample (listwise deletion and the weight steps,
# shared with the other estimators); the outcome's categories
# (mnreg_outcome.R); factor levels whose rows are all one outcome, dropped
# with their rows; factor levels with an empty outcome cell, rejected (MD2);
# the base outcome; covariates that split the outcomes into two groups;
# collinear terms; Newton-Raphson; separation by a combination of predictors
# (C1 with C2a, C2b or C2c); the Hessian check (uniqueness: the observed
# information at the estimate must be positive definite). n counts rows, not
# the sum of weights.
#
# Returns a list of class "raidermetrics_mnreg":
#   coefs, rrr  one row per non-base outcome and term (the intercept first):
#             key ("eq:<j>|<term key>"), outcome (the category's index),
#             outcome_label, term_key, label, type, variable, level, estimate,
#             se, z, p, lower, upper, omitted, omit_reason. rrr (logit; NULL
#             for the probit) holds exp(b), its SE exp(b) se and the
#             transformed interval
#   ame, mem, pred_probs   one row per term (pred_probs: per level of every
#             factor, the reference included) and category, as ordreg_fit()'s
#             (NULL when not computed)
#   mem_at    the weighted means of the identified columns
#   pred_tests  test (a): key ("cov:<name>" or "factor:<name>"), variable,
#             label, chi2, df, p; type in fit$test_type
#   combine_tests  test (b): a, b (category indices), label_a, label_b, chi2,
#             df, p
#   fit       n, n_dropped, n_negative_weights, n_zero_weights, n_perfect, k
#             (identified columns per equation, the intercept included),
#             n_params ((J - 1) k), categories, k_cat, base, base_label, ll,
#             ll0, chi2, chi2_df, chi2_p, chi2_type ("LR" or "Wald"), r2_p, aic,
#             bic, n_clusters, sum_w, weighted, se_type, link, ci_width,
#             z_crit, reference_levels, test_type, iterations, criterion,
#             separation (the combination-check diagnostics), min_eigen (the
#             smallest eigenvalue of the equilibrated information)
#   vcov, ame_vcov, mem_vcov, pm_vcov   variance matrices, labeled by key
#   fitted    the n x J matrix of fitted probabilities
#   notes     list of list(code, data)
# With weights, aic and bic are NA (CONVENTIONS.md, Section 4). Data problems
# that prevent estimation signal a "raidermetrics_reject" condition with a
# code (conditions.R).

mnreg_fit <- function(data, dep, covs = character(0), factors = character(0),
                      link = c("logit", "probit"), seType = c("oim", "robust", "cluster"),
                      cluster = NULL, weights = NULL, baseLevel = NULL, ciWidth = 95, maxIter = 300,
                      ame = TRUE, mem = TRUE, predMargins = TRUE, predTests = TRUE, combineTests = TRUE,
                      rrr = TRUE, modelTerms = NULL, transforms = NULL, cme = NULL, cmeDiff = FALSE,
                      turningPoints = FALSE, termTests = FALSE, varTests = FALSE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  # The Tests of Each Predictor Across Outcomes are the tests of each term
  # (INTERACTIONS_SPEC.md, Section 15, OD-1): termTests asks for them too
  if (isTRUE(termTests)) predTests <- TRUE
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
  flags <- list(ame = ame, mem = mem, predMargins = predMargins, predTests = predTests, combineTests = combineTests,
                rrr = rrr)
  for (nm in names(flags)) {
    if (!is.logical(flags[[nm]]) || length(flags[[nm]]) != 1 || is.na(flags[[nm]])) rm_reject("bad_argument", argument = nm)
  }
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  # Stata's mlogit does not allow pweights with vce(oim) (M0 d); mprobit
  # allows them but reports model-based SEs that are too small (M0 j)
  if (weighted && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)

  # The sample, the outcome, the factor levels that are all one outcome, and
  # the empty cells
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  y_raw <- s$y
  mnreg_outcome(s$y, dep)
  ex <- mnreg_perfect_levels(s, dep)
  outcome <- mnreg_outcome(ex$s$y, dep)
  J <- outcome$J
  y <- outcome$y
  mnreg_empty_cells(ex$s, y, outcome$labels)
  base <- mnreg_base(baseLevel, outcome, y_raw, dep)
  if (length(outcome$empty) > 0) {
    ex$s$notes[[length(ex$s$notes) + 1]] <- rm_note("empty_category", variable = dep, categories = outcome$empty)
  }
  if (J > 10) ex$s$notes[[length(ex$s$notes) + 1]] <- rm_note("dep_many_categories", variable = dep, k = J,
                                                             q = NA_integer_)
  prep <- terms_design(ex$s, data, ex$perfect, modelTerms, transforms)
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  notes <- prep$notes
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

  # each covariate with a main effect, on its values (as binreg_fit())
  rt <- prep$record$terms
  sep_covs <- s$covs[s$covs %in% unlist(rt$variables[rt$kind == "main"])]
  sep_X <- matrix(as.numeric(unlist(ex$s$xcov[sep_covs], use.names = FALSE)), n, length(sep_covs),
                  dimnames = list(NULL, vapply(sep_covs, term_key_cov, "", USE.NAMES = FALSE)))
  mnreg_covariate_split(y, sep_X, sep_covs, outcome$labels)

  # Collinearity with the intercept, which every equation has
  cc <- collinear_columns(X * sqrt(w), prep$col_keys)
  if (length(cc$collinear) > 0) {
    terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
    notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
  }
  idx <- sort(cc$idx)
  id_keys <- prep$col_keys[idx]
  X1 <- X[, idx, drop = FALSE]
  k <- length(idx)
  n_eq <- J - 1
  n_params <- as.integer(n_eq * k)
  if (n - n_params < 1) rm_reject("too_few_observations", n = n, k = n_params)
  if (J > 10) notes <- lapply(notes, function(nt) { if (nt$code == "dep_many_categories") nt$data$q <- n_params; nt })

  G <- NA_integer_
  if (clustered) {
    G <- length(unique(prep$g))
    if (G < 2) rm_reject("too_few_clusters", G = G)
    if (G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)
  }

  # Newton-Raphson, the separation rule and the Hessian check
  nr <- mnreg_newton(X1, y, w, J, base, maxIter, link = link)
  if (link == "logit") {
    log_probs <- nr$state$log_probs
    log_boundary <- nr$state$log_boundary
    loglik <- function(theta) mnreg_loglik(theta, X1, y, w, J, base)
  } else {
    log_probs <- mnreg_probit_log_probs(X1, mnreg_B(nr$theta, k, J, base))
    other <- log_probs
    other[cbind(seq_len(n), y)] <- Inf
    log_boundary <- apply(other, 1, min)
    loglik <- function(theta) mnreg_probit_loglik(theta, X1, y, w, J, base)
  }
  sep <- ml_combination_check(nr$theta, nr$d, nr$ll, nr$kappas, nr$status, loglik, log_boundary)
  sep <- mnreg_c2c(sep, nr$H, X1, w, J)
  if (sep$reject) rm_reject("separation_combination", n = sep$n_boundary, diagnostics = sep)
  if (nr$status != "converged") rm_reject("not_converged", iterations = nr$iterations, status = nr$status)
  eq <- binreg_equilibrate(nr$H)
  min_eigen <- if (eq$ok) min(eigen(nr$H * outer(eq$s, eq$s), symmetric = TRUE, only.values = TRUE)$values) else NA_real_
  if (!eq$ok || !(min_eigen > 0)) rm_reject("not_converged", iterations = nr$iterations, status = "singular")

  eqs <- setdiff(seq_len(J), base)
  all_keys <- unlist(lapply(eqs, function(j) paste0("eq:", j, "|", id_keys)))
  theta <- setNames(nr$theta, all_keys)
  Hinv <- nr$Hinv
  S <- nr$state$scores * w
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(all_keys, all_keys)

  # The coefficient table: every non-base outcome, then every term
  z_crit <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)
  se <- sqrt(diag(V))
  zstat <- theta / se
  terms$omitted <- !is.na(terms$omit_reason)
  rows <- list()
  for (j in eqs) {
    for (i in seq_len(nrow(terms))) {
      tt <- terms[i, ]
      key <- paste0("eq:", j, "|", tt$key)
      m <- if (tt$omitted) NA_integer_ else match(key, all_keys)
      rows[[length(rows) + 1]] <- data.frame(
        key = key, outcome = j, outcome_label = outcome$labels[j], term_key = tt$key, label = tt$label,
        type = tt$type, variable = tt$variable, level = tt$level,
        estimate = unname(theta[m]), se = unname(se[m]), z = unname(zstat[m]),
        p = unname(2 * stats::pnorm(-abs(zstat[m]))),
        lower = unname(theta[m] - z_crit * se[m]), upper = unname(theta[m] + z_crit * se[m]),
        omitted = tt$omitted, omit_reason = tt$omit_reason, stringsAsFactors = FALSE)
    }
  }
  coefs <- do.call(rbind, rows)
  rownames(coefs) <- NULL

  # Marginal effects and predictive margins through the record
  # (INTERACTIONS_SPEC.md, Sections 3.2 to 3.7; R/terms_effects.R), each
  # table only when asked for
  tes <- te_setup(prep, terms, s, ex$s, data, ex$perfect, id_keys, X1, w)
  slope_rows <- tes$slope_rows
  pm_rows <- tes$pm_rows
  mmodel <- mnreg_te_model(nr$theta, k, J, base, link)
  K <- length(theta)
  blanks <- list()
  ame_t <- NULL
  if (ame) {
    ae <- mnreg_effects(tes, mmodel, tes$st_data, K)
    ame_t <- binreg_delta_table(ae$est, ae$J, V, z_crit)
    blanks$ame <- ae$blank
  }
  mem_at <- te_design(tes$ctx, tes$st_means)$x[1, ]
  mem_t <- NULL
  if (mem) {
    me <- mnreg_effects(tes, mmodel, tes$st_means, K)
    mem_t <- binreg_delta_table(me$est, me$J, V, z_crit)
    blanks$mem <- me$blank
  }
  pm_t <- NULL
  if (predMargins) {
    pm <- mnreg_predictive_margins(tes, mmodel, K)
    pm_t <- binreg_delta_table(pm$est, pm$J, V, z_crit)
    blanks$pred_probs <- pm$blank
  }
  for (b in names(blanks)) {
    if (length(blanks[[b]])) notes[[length(notes) + 1]] <- rm_note("effect_not_identified", block = b, items = blanks[[b]])
  }
  # Conditional effects (every equation's columns) and the turning points'
  # INFO (decision 10); the tests below
  key_index <- function(keys) unlist(lapply(eqs, function(j) match(paste0("eq:", j, "|", keys), all_keys)))
  ex_t <- te_extras(tes$ctx, mmodel, tes$record,
                    list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = FALSE, varTests = FALSE),
                    tes$mv$covs, tes$mv$factors, tes$finfo, theta, V, z_crit, scales = mmodel$scales,
                    key_index = key_index, monotone = FALSE, analysis = "multinomial")
  extra <- ex_t$extra
  notes <- c(notes, ex_t$notes)
  if (te_has_terms(tes$record)) extra$mem_means <- te_mem_means(tes$ctx, tes$mv$covs, tes$mv$factors)
  if (link == "logit" && rrr && te_has_products(tes$record)) notes[[length(notes) + 1]] <- rm_note("ratio_product")

  # Fit statistics and the model test
  W <- sum(w)
  Wj <- vapply(seq_len(J), function(j) sum(w[y == j]), 0)
  ll <- nr$ll
  ll0 <- sum(Wj * log(Wj / W))
  mt <- mnreg_model_test(seType, nr$theta, V, ll, ll0, k, n_eq, G)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note

  # The two tests: LR under OIM (weights are not allowed there), Wald otherwise
  test_type <- if (seType == "oim") "LR" else "Wald"
  # The Tests of Each Predictor Across Outcomes: one row per term of the
  # model, its columns in every equation (a main effect's key and label as
  # 1.0.0's: cov:<name> or factor:<name>, the variable's name); the tests of
  # each variable with all its terms (table 2, varTests)
  rec_terms <- tes$record$terms
  terms_cols <- list()
  t_var <- character(0)
  t_lab <- character(0)
  for (i in seq_len(nrow(rec_terms))) {
    if (rec_terms$kind[i] == "intercept") next
    tk <- rec_terms$key[i]
    m <- which(id_keys %in% tes$record$columns$key[tes$record$columns$term == tk])
    if (length(m) == 0) next
    v <- rec_terms$variables[[i]]
    main <- rec_terms$kind[i] == "main"
    key <- if (main && v %in% s$factors) paste0("factor:", v) else tk
    terms_cols[[key]] <- m
    t_var[key] <- if (main) v else NA_character_
    t_lab[key] <- rec_terms$label[i]
  }
  pt <- list(table = NULL, notes = list())
  if (predTests) {
    pt <- mnreg_predictor_tests(test_type, terms_cols, nr$theta, V, ll, X1, y, w, J, base, G, maxIter, link)
    pt$table$variable <- unname(t_var[pt$table$key])
    pt$table$label <- unname(t_lab[pt$table$key])
    pt$table <- pt$table[, c("key", "variable", "label", "chi2", "df", "p")]
  }
  if (isTRUE(varTests)) {
    vs <- te_var_sets(tes$record, id_keys, c(tes$mv$covs, tes$mv$factors))
    vt <- mnreg_predictor_tests(test_type, lapply(vs, match, id_keys), nr$theta, V, ll, X1, y, w, J, base, G, maxIter, link)
    vt$table$variable <- vt$table$key
    vt$table$label <- vt$table$key
    extra$var_tests <- vt$table[, c("key", "variable", "label", "chi2", "df", "p")]
    notes <- c(notes, vt$notes)
  }
  ct <- list(table = NULL, notes = list())
  if (combineTests) ct <- mnreg_combine_tests(test_type, nr$theta, V, ll, X1, y, w, J, base, outcome$labels, G, maxIter, link)
  notes <- c(notes, pt$notes, ct$notes)

  fitted <- if (link == "logit") exp(mnreg_log_probs(X1, mnreg_B(nr$theta, k, J, base))) else exp(log_probs)
  colnames(fitted) <- outcome$labels

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = ex$n_perfect, k = k, n_params = n_params,
    categories = outcome$labels, k_cat = J, base = base, base_label = outcome$labels[base],
    ll = ll, ll0 = ll0, chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    r2_p = 1 - ll / ll0,
    aic = if (weighted) NA_real_ else -2 * ll + 2 * n_params,
    bic = if (weighted) NA_real_ else -2 * ll + n_params * log(n),
    n_clusters = G, sum_w = sum_w, weighted = weighted, se_type = seType, link = link,
    ci_width = ciWidth, z_crit = z_crit, reference_levels = prep$reference_levels, test_type = test_type,
    iterations = nr$iterations, criterion = nr$criterion, separation = sep, min_eigen = min_eigen
  )

  structure(
    c(list(
      coefs = coefs,
      rrr = if (link == "logit" && rrr) binreg_odds_ratios(coefs) else NULL,
      ame = if (ame) te_mark_blank(ordreg_fill_rows(slope_rows, ame_t$table, outcome$labels), blanks$ame, "term_key") else NULL,
      mem = if (mem) te_mark_blank(ordreg_fill_rows(slope_rows, mem_t$table, outcome$labels), blanks$mem, "term_key") else NULL,
      mem_at = mem_at,
      pred_probs = if (predMargins) te_mark_blank(ordreg_fill_rows(pm_rows, pm_t$table, outcome$labels), blanks$pred_probs, "term_key") else NULL,
      pred_tests = pt$table,
      combine_tests = ct$table,
      fit = fit,
      vcov = V, ame_vcov = ame_t$vcov, mem_vcov = mem_t$vcov, pm_vcov = pm_t$vcov,
      fitted = fitted, notes = notes
    ), extra, list(positions = ex$s$rows)),
    class = "raidermetrics_mnreg"
  )
}
