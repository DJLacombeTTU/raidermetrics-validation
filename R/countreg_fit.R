# countreg_fit.R
#
# The plain Poisson and negative binomial (NB2) estimator (COUNT_SPEC.md,
# Sections 1 and 3), shared by the analyses poissonreg and nbreg: E(y | x) =
# exp(x'b + off), off the log of an exposure or a given offset, by Poisson
# (quasi-)maximum likelihood or by NB2 maximum likelihood in (b, ln alpha),
# with model-based (the joint observed information), robust and clustered
# standard errors, probability weights, incidence-rate ratios, the dispersion
# (NB2), average marginal effects, marginal effects at the means, predictive
# margins, the frequency table, the fit statistics and tests, matching
# Stata's poisson, nbreg and margins. Base R only: no jmvcore (CLAUDE.md,
# hard rule 6), no glm(), no formulas, no numerical derivatives.
#
# Arguments
#   data        a data frame; variables are named by their exact column names
#   dep         the outcome: a count (Poisson also takes y >= 0 that is not a
#               whole number, with a note)
#   covs        numeric predictors
#   factors     categorical predictors (treatment contrasts on the first level
#               present in the estimation sample; ordered factors unordered)
#   exposure    an optional exposure variable, every value > 0 (its log is the
#               offset); or
#   offset      an optional offset variable (not both)
#   model       "poisson" or "nb2"
#   seType      "robust", "cluster" or "oim"; the default is robust for
#               Poisson (CD3) and oim for NB2 (CD2)
#   cluster     the cluster variable, used only when seType is "cluster"
#   weights     an optional probability-weight variable, allowed only with
#               seType "robust" or "cluster"
#   ciWidth     confidence level in percent
#   maxIter     the iteration limit (300)
#   zeroInflated  the zero-inflated model (COUNT_SPEC.md, Section 9, Z1):
#               ZIP for Poisson, ZINB for NB2, fitted by countreg_zi_fit()
#               (countreg_zi.R); FALSE (the default) is phase 1's model,
#               unchanged, and any inflation predictors are ignored with the
#               note inflation_ignored
#   inflCovs, inflFactors  the inflation equation's covariates and factors
#               (none: intercept-only inflation)
#   inflLink    the inflation link, "logit" (the default) or "probit"
#   inflModelTerms  the inflation equation's terms (1.3.0; EXTENSIONS_SPEC.md,
#               Section 4): a list of character vectors, as modelTerms, of the
#               inflation covariates and factors; NULL (the default) gives the
#               main effects of inflCovs and inflFactors, 1.2.1's design
#   transforms  as for the other analyses; with zero inflation, one
#               transformation per covariate of either equation, applied in
#               every equation the covariate enters (E1), and a row whose
#               covariate is in neither equation rejected (bad_argument);
#               without it, the count covariates' rows only, as before
#   ziScore     the score test for zero inflation (1.3.0; EXTENSIONS_SPEC.md,
#               Section 6), NB2 only: TRUE adds the element ziscore and the
#               test's notes (R/countreg_ziscore.R), its candidates the
#               inflation design, with or without zeroInflated; FALSE (the
#               default) leaves every output as before
#
# The steps, in order: the sample (listwise deletion over every variable,
# the exposure or offset included, and the weight steps); the outcome rules
# (CD8); the exposure rule (CD7); factor levels whose rows are all 0, dropped
# with their rows (existence step 1); collinear terms; the null space of the
# rows with y > 0 (steps 0 and 2); Newton-Raphson on the observed
# information (for NB2 from the Poisson fit); the after-fit rule when that
# null space has dimension 2 or more (step 3); the Hessian check; for NB2
# the alpha boundary (CD9): when the score in alpha at alpha = 0 is not
# positive and no interior maximum beats the Poisson fit, the estimates are
# the Poisson fit's with alpha = 0 and the note alpha_boundary. n counts
# rows, not the sum of weights.
#
# Returns a list of class "raidermetrics_countreg":
#   coefs, irr, ame, mem, pred_margins   as fracreg_fit()'s tables (key,
#             label, type, variable, level, estimate, se, z, p, lower, upper,
#             omitted, omit_reason); irr is exp() of coefs
#   dispersion   NB2: the rows lnalpha and alpha (estimate, se, lower, upper;
#             alpha's SE by the delta method, its interval exp() of ln
#             alpha's); at the boundary alpha 0 and ln alpha missing; NULL
#             for Poisson
#   mem_at    the weighted means of the identified columns
#   freq      the frequency table (count, k, or_more, observed, n,
#             predicted, se) and K; NULL for an outcome that is not a count
#   outcome_summary   see countreg_outcome_summary()
#   fit       n, n_dropped, n_negative_weights, n_zero_weights, n_perfect, k,
#             model, se_type, ll, ll0 (the intercept-only model of the same
#             kind), r2_mcfadden, chi2, chi2_df, chi2_p, chi2_type (LR under
#             oim, Wald otherwise), aic, bic, n_params, deviance, pearson,
#             gof_df and their p-values (Poisson), lr_alpha and lr_alpha_p
#             (NB2: 2 (ll - ll of the Poisson fit), its p-value from the
#             50:50 mixture of 0 and chi2(1): half the chi2(1) upper tail,
#             and 1 when the statistic is 0), alpha,
#             boundary, alpha_score0, n_clusters, sum_w, weighted, ci_width,
#             z_crit, exposure, offset, integer, reference_levels,
#             iterations, criterion, roundoff (countreg_newton()), min_eigen,
#             nullspace_dim, separation
#   vcov      the variance of the coefficients and, for NB2, ln alpha
#   ame_vcov, mem_vcov, pm_vcov
#   fitted    the fitted means exp(x'b + off) over the estimation sample
#   notes     list of list(code, data)
# Data problems that prevent estimation signal a "raidermetrics_reject"
# condition with a code (conditions.R).

countreg_fit <- function(data, dep, covs = character(0), factors = character(0), exposure = NULL, offset = NULL,
                         model = c("poisson", "nb2"), seType = NULL, cluster = NULL, weights = NULL,
                         ciWidth = 95, maxIter = 300, zeroInflated = FALSE, inflCovs = NULL, inflFactors = NULL,
                         inflLink = "logit", modelTerms = NULL, transforms = NULL, cme = NULL, cmeDiff = FALSE,
                         turningPoints = FALSE, termTests = FALSE, varTests = FALSE, inflModelTerms = NULL,
                         ziScore = FALSE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  opts <- list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests, varTests = varTests)
  models <- c("poisson", "nb2")
  if (missing(model)) model <- models[1]
  if (!is.character(model) || length(model) != 1 || !(model %in% models)) rm_reject("bad_argument", argument = "model")
  if (is.null(seType)) seType <- if (model == "poisson") "robust" else "oim"
  if (!is.character(seType) || length(seType) != 1 || !(seType %in% c("robust", "cluster", "oim"))) {
    rm_reject("bad_argument", argument = "seType")
  }
  if (!is.numeric(ciWidth) || length(ciWidth) != 1 || is.na(ciWidth) || ciWidth <= 0 || ciWidth >= 100) {
    rm_reject("bad_argument", argument = "ciWidth")
  }
  if (!is.numeric(maxIter) || length(maxIter) != 1 || is.na(maxIter) || maxIter < 0 || maxIter != round(maxIter)) {
    rm_reject("bad_argument", argument = "maxIter")
  }
  for (a in c("exposure", "offset")) {
    v <- get(a)
    if (!is.null(v) && (!is.character(v) || length(v) != 1 || is.na(v) || v == "")) rm_reject("bad_argument", argument = a)
  }
  if (!is.null(exposure) && !is.null(offset)) rm_reject("exposure_and_offset", exposure = exposure, offset = offset)
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  if (!is.logical(zeroInflated) || length(zeroInflated) != 1 || is.na(zeroInflated)) rm_reject("bad_argument", argument = "zeroInflated")
  if (is.null(inflCovs)) inflCovs <- character(0)
  if (is.null(inflFactors)) inflFactors <- character(0)
  if (!is.character(inflCovs) || anyNA(inflCovs)) rm_reject("bad_argument", argument = "inflCovs")
  if (!is.character(inflFactors) || anyNA(inflFactors)) rm_reject("bad_argument", argument = "inflFactors")
  if (!is.character(inflLink) || length(inflLink) != 1 || !(inflLink %in% c("logit", "probit"))) {
    rm_reject("bad_argument", argument = "inflLink")
  }
  # The score test is Negative Binomial Regression's only (S0-4)
  if (!is.logical(ziScore) || length(ziScore) != 1 || is.na(ziScore) || (ziScore && model != "nb2")) {
    rm_reject("bad_argument", argument = "ziScore")
  }
  if (zeroInflated) {
    if (!is.null(weights) && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)
    return(countreg_zi_fit(data, dep, covs, factors, exposure, offset, if (model == "poisson") "zip" else "zinb", seType,
                           cluster, weights, ciWidth, maxIter, inflCovs, inflFactors, inflLink, modelTerms, transforms,
                           opts, inflModelTerms = inflModelTerms, ziScore = ziScore))
  }
  ignored <- c(inflCovs, inflFactors)
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  if (weighted && seType == "oim") rm_reject("weights_se_not_allowed", seType = seType)

  # The sample: the exposure or offset joins the listwise deletion as an
  # extra numeric column, kept in s$xcov through the row drops of step 1
  ev <- if (!is.null(exposure)) exposure else offset
  extra <- if (!is.null(ev) && !(ev %in% covs)) ev else character(0)
  s <- prep_sample(data, dep, c(covs, extra), factors, cluster, clustered, weights, dep_type = "raw")
  s$covs <- covs
  outcome <- countreg_outcome(s$y, dep, model)
  s$y <- outcome$y
  if (!is.null(outcome$note)) s$notes[[length(s$notes) + 1]] <- outcome$note
  if (!is.null(exposure)) countreg_offset(s$xcov[[exposure]], exposure, NULL, s$n)

  # Step 1 (factor levels all at 0), the design, the offset
  pl <- countreg_perfect_levels(s, dep)
  # with the score test, the transformations of inflation-only candidates
  # are the test's (decision 17), not the count equation's
  prep <- terms_design(pl$s, data, pl$perfect, modelTerms,
                       if (ziScore) countreg_split_transforms(transforms, covs, inflCovs)$count else transforms)
  y <- prep$y
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  notes <- prep$notes
  off <- countreg_offset(if (!is.null(ev)) pl$s$xcov[[ev]] else NULL, exposure, offset, n)
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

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

  # Steps 0 and 2: the null space of the rows with y > 0
  dim <- countreg_nullspace_check(X1, y, terms)

  # Poisson, always (NB2 starts from it and its LR test of alpha needs it)
  np <- countreg_newton(countreg_poisson_start(X1, y, off, w), X1, y, off, w, "poisson", maxIter)
  sep <- countreg_combination_check(np, X1, w, "poisson", dim)
  if (model == "poisson" && sep$reject) rm_reject("separation_combination", keys = character(0), labels = character(0), n = NA_integer_,
                                                  diagnostics = sep)
  # NB2's fallback (RELEASE_1_0_PLAN.md, R3, N6): when the Poisson fit does
  # not converge, NB2 starts from the closed-form Poisson start (the
  # intercept, slopes 0) with alpha by the method of moments, and only the
  # LR test of alpha = 0, which needs the Poisson fit, is blank. No known
  # data reach it: the Poisson log likelihood is concave, and its maximum
  # exists whenever NB2's does. Whenever the Poisson fit converges it is
  # NB2's start, as before
  poisson_failed <- model == "nb2" && np$status != "converged"
  if (np$status != "converged" && !poisson_failed) rm_reject("not_converged", iterations = np$iterations, status = np$status)
  if (poisson_failed) {
    notes[[length(notes) + 1]] <- rm_note("lr_alpha_unavailable", status = np$status)
    np$theta <- countreg_poisson_start(X1, y, off, w)
    np$state$rows$mu <- exp(drop(X1 %*% np$theta) + off)
    np$ll <- NA_real_
  }
  ll_p <- np$ll
  mu_p <- np$state$rows$mu

  # NB2 and the alpha boundary
  boundary <- FALSE
  score0 <- NA_real_
  nr <- np
  if (model == "nb2") {
    score0 <- countreg_alpha_score0(y, mu_p, w)
    a_mom <- sum(w * ((y - mu_p)^2 - y)) / sum(w * mu_p^2)
    start <- c(np$theta, lnalpha = log(if (score0 > 0) max(a_mom, 1e-4) else 0.1))
    nb <- countreg_newton(start, X1, y, off, w, "nb2", maxIter)
    interior <- nb$status == "converged" && nb$theta[[k + 1]] > -20 && (poisson_failed || nb$ll > ll_p + 1e-10 * abs(ll_p))
    if (interior) {
      nr <- nb
      sep <- countreg_combination_check(nr, X1, w, "nb2", dim)
    } else if (!poisson_failed && (score0 <= 0 || (nb$theta[[k + 1]] <= -20 && nb$ll <= ll_p + 1e-10 * abs(ll_p)))) {
      boundary <- TRUE
      notes[[length(notes) + 1]] <- rm_note("alpha_boundary", variable = dep)
    } else {
      rm_reject("not_converged", iterations = nb$iterations, status = nb$status)
    }
    if (sep$reject) rm_reject("separation_combination", keys = character(0), labels = character(0), n = NA_integer_,
                              diagnostics = sep)
  }
  eq <- binreg_equilibrate(nr$H)
  min_eigen <- if (eq$ok) min(eigen(nr$H * outer(eq$s, eq$s), symmetric = TRUE, only.values = TRUE)$values) else NA_real_
  if (!eq$ok || !(min_eigen > 0)) rm_reject("not_converged", iterations = nr$iterations, status = "singular")

  # The variance of theta = b, or c(b, ln alpha) for NB2 away from the boundary
  th_keys <- c(id_keys, if (model == "nb2" && !boundary) "lnalpha")
  theta <- setNames(nr$theta, th_keys)
  Hinv <- nr$Hinv
  S <- nr$state$S
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(th_keys, th_keys)
  b <- theta[id_keys]
  Vb <- V[id_keys, id_keys, drop = FALSE]

  # Coefficients, with z inference; the IRRs
  z_crit <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)
  se <- sqrt(diag(Vb))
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

  # The dispersion (NB2): ln alpha and alpha, no z or p (D4)
  dispersion <- NULL
  alpha <- NA_real_
  if (model == "nb2") {
    if (boundary) {
      alpha <- 0
      dispersion <- data.frame(key = c("lnalpha", "alpha"), estimate = c(NA, 0), se = NA_real_, lower = NA_real_,
                               upper = NA_real_, stringsAsFactors = FALSE)
    } else {
      la <- theta[["lnalpha"]]
      sla <- sqrt(V["lnalpha", "lnalpha"])
      alpha <- exp(la)
      dispersion <- data.frame(key = c("lnalpha", "alpha"), estimate = c(la, alpha), se = c(sla, alpha * sla),
                               lower = c(la - z_crit * sla, exp(la - z_crit * sla)),
                               upper = c(la + z_crit * sla, exp(la + z_crit * sla)), stringsAsFactors = FALSE)
    }
  }

  # Marginal effects and predictive margins on exp(x'b + off), through the
  # record (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9; R/terms_effects.R);
  # the tests of model terms LR under oim (the restricted fit of the same
  # model, failing locally: standing rule 9), Wald otherwise
  W <- sum(w)
  lr_refit <- function(idx) {
    X_r <- X1[, -idx, drop = FALSE]
    r <- if (model == "nb2" && !boundary) {
      countreg_newton(c(b[-idx], lnalpha = theta[["lnalpha"]]), X_r, y, off, w, "nb2", maxIter)
    } else {
      countreg_newton(countreg_poisson_start(X_r, y, off, w), X_r, y, off, w, "poisson", maxIter)
    }
    if (r$status != "converged" || (model == "nb2" && !boundary && r$theta[[length(r$theta)]] <= -20)) return(NULL)
    r$ll
  }
  eff <- te_single_effects(prep, terms, s, pl$s, data, pl$perfect, id_keys, X1, b, Vb, w,
                           countreg_te_model(b, off, sum(w * exp(off)) / W), z_crit, opts,
                           test_type = if (seType == "oim") "lr" else "wald", lr_refit = lr_refit, ll = nr$ll, ratio = TRUE)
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

  # The frequency table (CD5), for a count outcome
  freq <- if (outcome$integer) countreg_freq_table(X1, theta, off, y, w, model, boundary, V) else NULL

  # Fit statistics: the intercept-only model of the same kind (for NB2 with
  # alpha estimated again, and its own boundary), the model test, McFadden's
  # R2, AIC and BIC (alpha counted for NB2), the deviance and Pearson
  # statistics (Poisson), the LR test of alpha = 0 (NB2)
  ll <- nr$ll
  X0 <- X1[, 1, drop = FALSE]
  n0 <- countreg_newton(countreg_poisson_start(X0, y, off, w), X0, y, off, w, "poisson", maxIter)
  # The Poisson intercept-only fit has a closed form, the log of the weighted
  # total count over the weighted total exposure, which is also its start:
  # the iterated fit is checked against it, and when they disagree (or the
  # fit did not converge) the null log likelihood, and the LR test and R2
  # that use it, are blank (RELEASE_1_0_PLAN.md, R3, N7)
  b00 <- countreg_poisson_start(X0, y, off, w)[[1]]
  ll0 <- if (n0$status == "converged" && abs(n0$theta[[1]] - b00) <= 1e-8 * max(1, abs(b00))) n0$ll else NA_real_
  if (model == "nb2") {
    mu0 <- n0$state$rows$mu
    s00 <- countreg_alpha_score0(y, mu0, w)
    a0 <- sum(w * ((y - mu0)^2 - y)) / sum(w * mu0^2)
    nb0 <- countreg_newton(c(n0$theta, lnalpha = log(if (s00 > 0) max(a0, 1e-4) else 0.1)), X0, y, off, w, "nb2", maxIter)
    if (nb0$status == "converged" && nb0$theta[[2]] > -20 && (is.na(ll0) || nb0$ll > ll0 + 1e-10 * abs(ll0))) ll0 <- nb0$ll
  }
  if (is.na(ll0)) notes[[length(notes) + 1]] <- rm_note("ll0_unavailable")
  mt <- binreg_model_test(seType, b, Vb, ll, ll0)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note
  n_params <- k + (model == "nb2")
  mu <- exp(drop(X1 %*% b) + off)
  dev <- 2 * sum(w * (ifelse(y > 0, y * log(y / mu), 0) - (y - mu)))
  pear <- sum(w * (y - mu)^2 / mu)
  lr_alpha <- if (model == "nb2" && !poisson_failed) max(2 * (ll - ll_p), 0) else NA_real_

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = pl$n_perfect, k = k, model = model, se_type = seType,
    ll = ll, ll0 = ll0, r2_mcfadden = 1 - ll / ll0,
    chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    aic = -2 * ll + 2 * n_params, bic = -2 * ll + n_params * log(n), n_params = n_params,
    deviance = if (model == "poisson") dev else NA_real_, pearson = if (model == "poisson") pear else NA_real_,
    gof_df = n - k,
    deviance_p = if (model == "poisson") stats::pchisq(dev, n - k, lower.tail = FALSE) else NA_real_,
    pearson_p = if (model == "poisson") stats::pchisq(pear, n - k, lower.tail = FALSE) else NA_real_,
    lr_alpha = lr_alpha,
    lr_alpha_p = if (model != "nb2" || is.na(lr_alpha)) NA_real_ else if (lr_alpha == 0) 1 else stats::pchisq(lr_alpha, 1, lower.tail = FALSE) / 2,
    alpha = alpha, boundary = boundary, alpha_score0 = score0,
    n_clusters = G, sum_w = sum_w, weighted = weighted, ci_width = ciWidth, z_crit = z_crit,
    exposure = if (is.null(exposure)) NA_character_ else exposure, offset = if (is.null(offset)) NA_character_ else offset,
    integer = outcome$integer, reference_levels = prep$reference_levels,
    iterations = nr$iterations, criterion = nr$criterion, roundoff = isTRUE(nr$roundoff) || isTRUE(np$roundoff),
    min_eigen = min_eigen, nullspace_dim = dim, separation = sep
  )

  # The score test (EXTENSIONS_SPEC.md, Section 6): the inflation boxes are
  # its candidates, so they are not ignored
  zs <- NULL
  if (ziScore) {
    zs <- countreg_ziscore_plain(data, dep, covs, factors, exposure, offset, modelTerms, transforms, inflCovs, inflFactors,
                                 inflModelTerms, seType, weights, cluster, maxIter,
                                 list(X1 = X1, off = off, theta = nr$theta, ll = nr$ll, boundary = boundary), notes)
    notes <- c(notes, zs$notes)
  }
  if (length(ignored) > 0 && !ziScore) notes[[length(notes) + 1]] <- rm_note("inflation_ignored", variables = ignored)

  structure(
    c(list(
      coefs = coefs,
      irr = binreg_odds_ratios(coefs),
      dispersion = dispersion,
      ame = te_mark_blank(binreg_fill_rows(slope_rows, ame_t$table), ame$blank),
      mem = te_mark_blank(binreg_fill_rows(slope_rows, mem_t$table), mem$blank),
      mem_at = mem_at,
      pred_margins = te_mark_blank(binreg_fill_rows(pm_rows, pm_t$table), pm$blank),
      freq = freq,
      outcome_summary = countreg_outcome_summary(y, w, weighted, if (!is.null(exposure)) exp(off) else NULL),
      fit = fit,
      vcov = V, ame_vcov = ame_t$vcov, mem_vcov = mem_t$vcov, pm_vcov = pm_t$vcov,
      fitted = unname(mu), notes = notes
    ), eff$extra, if (ziScore) list(ziscore = zs$ziscore), list(positions = pl$s$rows)),
    class = "raidermetrics_countreg"
  )
}
