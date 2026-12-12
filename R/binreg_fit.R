# binreg_fit.R
#
# The plain logit and probit estimator (LOGIT_SPEC.md, Sections 1 and 3):
# model-based (OIM), robust and clustered standard errors, probability
# weights, odds ratios, average marginal effects, marginal effects at the
# means, predictive margins, the model test, classification, AUC, AIC and
# BIC, matching Stata's logit, probit and margins. Base R only: no jmvcore
# (CLAUDE.md, hard rule 6), no glm(), no formulas, no numerical derivatives.
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome: numeric 0/1, or a factor with two levels among
#               the rows used
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors are unordered)
#   link        "logit" or "probit"
#   seType      "oim", "robust" or "cluster"
#   cluster     the cluster variable, used only when seType is "cluster"
#   weights     an optional probability-weight variable, allowed only with
#               seType "robust" or "cluster"
#   eventLevel  the event: a level of a factor outcome, or "0" or "1" for a
#               numeric one. The default (NULL) follows R: "1" for a numeric
#               outcome; for a factor, the larger value when both levels are
#               numbers, otherwise the second level present as listed
#   ciWidth     confidence level in percent
#   cutoff      the classification cutoff: the event is predicted when the
#               fitted probability is at least the cutoff
#   maxIter     the iteration limit (300, Stata's c(maxiter))
#
# The steps, in order: the sample (listwise deletion and the weight steps,
# shared with ols_fit()); the outcome's coding; factor levels that predict the
# outcome perfectly, dropped with their rows; separation by one covariate;
# collinear terms; Newton-Raphson; separation by a combination of covariates
# (binreg_separation.R). n counts rows, not the sum of weights.
#
# Returns a list of class "raidermetrics_binreg":
#   coefs, odds_ratios (logit; NULL for probit), ame, mem, pred_margins
#             one row per term: key, label, type, variable, level, estimate,
#             se, z, p, lower, upper, omitted, omit_reason. pred_margins has
#             a row for every level of every factor, the reference included.
#   mem_at    the point at which the marginal effects at the means are
#             evaluated: the weighted means of the identified columns
#   fit       n, n_dropped, n_negative_weights, n_zero_weights, n_perfect, k,
#             ll, ll0, chi2, chi2_df, chi2_p, chi2_type ("LR" or "Wald"),
#             r2_p, aic, bic, n_clusters, sum_w, weighted, se_type, link,
#             ci_width, z_crit, event, reference_levels, iterations,
#             criterion, separation (the combination-check diagnostics)
#   classification   at the cutoff, unweighted only (NULL with weights)
#   auc       unweighted only (NA with weights)
#   vcov, ame_vcov, mem_vcov, pm_vcov   variance matrices, labeled by key
#   fitted    fitted probabilities over the estimation sample
#   notes     list of list(code, data)
# With weights, aic and bic are NA: they are undefined under probability
# weights (CONVENTIONS.md, Section 4). Data problems that prevent estimation
# signal a "raidermetrics_reject" condition with a code (conditions.R).

binreg_fit <- function(data, dep, covs = character(0), factors = character(0),
                       link = c("logit", "probit"), seType = c("oim", "robust", "cluster"),
                       cluster = NULL, weights = NULL, eventLevel = NULL,
                       ciWidth = 95, cutoff = 0.5, maxIter = 300,
                       modelTerms = NULL, transforms = NULL, cme = NULL, cmeDiff = FALSE,
                       turningPoints = FALSE, termTests = FALSE, varTests = FALSE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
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
  if (!is.numeric(cutoff) || length(cutoff) != 1 || is.na(cutoff) || cutoff < 0 || cutoff > 1) {
    rm_reject("bad_argument", argument = "cutoff")
  }
  if (!is.numeric(maxIter) || length(maxIter) != 1 || is.na(maxIter) || maxIter < 0 || maxIter != round(maxIter)) {
    rm_reject("bad_argument", argument = "maxIter")
  }
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  # Stata does not allow pweights with vce(oim)
  if (weighted && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)

  # The sample, the outcome, and the factor levels that predict it perfectly
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  outcome <- binreg_outcome(s$y, dep, eventLevel)
  s$y <- outcome$y
  if (all(s$y == s$y[1])) rm_reject("dep_constant", variable = dep)
  pl <- binreg_perfect_levels(s, dep)
  prep <- terms_design(pl$s, data, pl$perfect, modelTerms, transforms)
  y <- prep$y
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  notes <- prep$notes
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

  # Separation by one covariate: each covariate with a main effect, on its
  # values (a log or IHS transformation separates the same rows)
  rt <- prep$record$terms
  sep_covs <- s$covs[s$covs %in% unlist(rt$variables[rt$kind == "main"])]
  sep_X <- matrix(as.numeric(unlist(pl$s$xcov[sep_covs], use.names = FALSE)), n, length(sep_covs),
                  dimnames = list(NULL, vapply(sep_covs, term_key_cov, "", USE.NAMES = FALSE)))
  binreg_covariate_separation(y, sep_X, sep_covs)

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

  nr <- binreg_newton(X1, y, w, link, maxIter)
  sep <- binreg_combination_check(nr, X1, y, w, link)
  if (sep$reject) rm_reject("separation_combination", n = sep$n_boundary, diagnostics = sep)
  if (nr$status != "converged") rm_reject("not_converged", iterations = nr$iterations, status = nr$status)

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

  # Marginal effects, margins, conditional effects, turning points and the
  # tests of model terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9, through
  # the record: R/terms_effects.R)
  lr_refit <- function(idx) {
    X_r <- X1[, -idx, drop = FALSE]
    r <- binreg_newton(X_r, y, w, link, maxIter)
    if (r$status != "converged" || binreg_combination_check(r, X_r, y, w, link)$reject) return(NULL)
    r$ll
  }
  eff <- binreg_terms_effects(prep, terms, s, pl, data, id_keys, X1, b, V, w, link, z_crit,
                              list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests,
                                   varTests = varTests),
                              test_type = if (seType == "oim") "lr" else "wald", lr_refit = lr_refit, ll = nr$ll)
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
  extra <- eff$extra

  # Fit statistics
  W <- sum(w)
  ll <- nr$ll
  ybar <- sum(w * y) / W
  ll0 <- W * (ybar * log(ybar) + (1 - ybar) * log(1 - ybar))
  mt <- binreg_model_test(seType, b, V, ll, ll0)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note
  p_hat <- binreg_cdf(nr$eta, link)

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = pl$n_perfect, k = k,
    ll = ll, ll0 = ll0, chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    # with no slopes ll is ll0, so the ratio's rounding is not shown (D3f-S1-09)
    r2_p = if (k == 1) 0 else 1 - ll / ll0,
    aic = if (weighted) NA_real_ else -2 * ll + 2 * k,
    bic = if (weighted) NA_real_ else -2 * ll + k * log(n),
    n_clusters = G, sum_w = sum_w, weighted = weighted, se_type = seType, link = link,
    ci_width = ciWidth, z_crit = z_crit, event = outcome$event, reference_levels = prep$reference_levels,
    iterations = nr$iterations, criterion = nr$criterion, separation = sep
  )

  structure(
    c(list(
      coefs = coefs,
      odds_ratios = if (link == "logit") binreg_odds_ratios(coefs) else NULL,
      ame = te_mark_blank(binreg_fill_rows(slope_rows, ame_t$table), ame$blank),
      mem = te_mark_blank(binreg_fill_rows(slope_rows, mem_t$table), mem$blank),
      mem_at = mem_at,
      pred_margins = te_mark_blank(binreg_fill_rows(pm_rows, pm_t$table), pm$blank),
      fit = fit,
      classification = if (weighted) NULL else binreg_classification(p_hat, y, cutoff),
      auc = if (weighted) NA_real_ else binreg_auc(p_hat, y),
      vcov = V, ame_vcov = ame_t$vcov, mem_vcov = mem_t$vcov, pm_vcov = pm_t$vcov,
      fitted = unname(p_hat), notes = notes
    ), extra, list(positions = pl$s$rows)),
    class = "raidermetrics_binreg"
  )
}

# The prediction of binreg_fit() for the effects machinery (R/terms_effects.R):
# Pr(y = 1) = F(X b), its weighted average over a design and, given the
# derivative rows D, the weighted average of f(X b) D b (Section 3.2), each
# with its Jacobian in b
binreg_te_model <- function(b, link) {
  list(
    S = 1L, scales = "",
    pred = function(Xs, w, st = NULL) {
      X <- Xs$x
      eta <- drop(X %*% b)
      W <- sum(w)
      list(est = sum(w * binreg_cdf(eta, link)) / W, J = matrix(colSums(X * (w * binreg_pdf(eta, link))) / W, 1))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      D <- Ds$x
      eta <- drop(X %*% b)
      W <- sum(w)
      d <- drop(D %*% b)
      f <- binreg_pdf(eta, link)
      fp <- binreg_dpdf(eta, link)
      list(est = sum(w * f * d) / W, J = matrix((colSums(X * (w * fp * d)) + colSums(D * (w * f))) / W, 1))
    }
  )
}

# Rows of a marginal-effects table: the template rows (key, label, type,
# variable, level, omit_reason), with the estimates of `table` by key. A row
# without an estimate is omitted, with the template's reason.
binreg_fill_rows <- function(rows, table) {
  m <- match(rows$key, table$key)
  out <- rows[c("key", "label", "type", "variable", "level")]
  for (col in c("estimate", "se", "z", "p", "lower", "upper")) out[[col]] <- table[[col]][m]
  out$omitted <- is.na(m)
  out$omit_reason <- ifelse(is.na(m), ifelse(is.na(rows$omit_reason), "collinear", rows$omit_reason), NA_character_)
  rownames(out) <- NULL
  out
}
