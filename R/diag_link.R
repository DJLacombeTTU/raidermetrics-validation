# diag_link.R
#
# The link test (Pregibon 1980; DIAGNOSTICS_SPEC.md, Section 4.6), new in
# 1.2.0 (phase V3), and the read-only design rebuilds of Binary, Fractional,
# Count and Ordered Regression that it and binreg_diag.R use. Internal
# functions returning values and footnote codes, never text (hard rule 6).
# Base R and stats only.
#
# The test: eta = x'b + offset, the linear prediction including any offset
# or log exposure (Stata's predict, xb); the same model refitted on
# [1, eta, eta^2] by the analysis's own estimator, with the same rows,
# weights, SE type, cluster and limits and no offset (V1-F (a)); NB2's
# dispersion estimated again; the ordered models' thresholds kept (their
# refit has no intercept). The rows _hat and _hatsq: estimate, SE, z, p.
# Analyses: binary, fractional, Poisson, NB2, Tobit, truncated, interval,
# ordered logit and probit. Not multinomial, zero inflation, panel (Plan),
# nor the generalized ordered model (Vary across thresholds: several linear
# predictors, as in Multinomial); the functions return NULL there.
# Codes: link_fit_failed (the refit was rejected by the estimator's rules,
# did not converge, or left out a column), diag_no_regressors (an
# intercept-only model, whose eta is constant).
#
# Each *_diag_design() repeats its estimator's preparation with the
# estimator's own helpers, in its order, and checks the rebuilt design
# against the fit's fitted values; the estimators are not changed (Section
# 1.2). The refit runs on a data frame of the estimation rows: the outcome
# as the estimator reads it, eta and eta^2, the cluster and the weights.

diag_link_names <- c("_hat", "_hatsq")

# The rows _hat and _hatsq of a refit's coefficient table, or the blank rows
# with `notes`
diag_link_rows <- function(fit2, notes = list()) {
  if (is.null(fit2)) {
    return(list(rows = data.frame(term = diag_link_names, estimate = NA_real_, se = NA_real_, z = NA_real_, p = NA_real_,
                                  stringsAsFactors = FALSE), notes = notes))
  }
  cf <- fit2$coefs
  i <- match(term_key_cov(diag_link_names), cf$key)
  st <- if (!is.null(cf$z)) cf$z else cf$t
  list(rows = data.frame(term = diag_link_names, estimate = cf$estimate[i], se = cf$se[i], z = st[i], p = cf$p[i],
                         stringsAsFactors = FALSE), notes = notes)
}

# Run a refit (a function of the refit's data frame) on the estimation rows,
# failing locally (standing rule 9): a rejection, an error, an omitted row
# or a missing SE gives link_fit_failed
diag_link_run <- function(refit, df) {
  fit2 <- tryCatch(refit(df), raidermetrics_reject = function(e) NULL, error = function(e) NULL)
  if (is.null(fit2)) return(diag_link_rows(NULL, list(rm_note("link_fit_failed"))))
  out <- diag_link_rows(fit2)
  i <- match(term_key_cov(diag_link_names), fit2$coefs$key)
  if (anyNA(i) || any(fit2$coefs$omitted[i]) || anyNA(out$rows$se)) return(diag_link_rows(NULL, list(rm_note("link_fit_failed"))))
  out
}

# The refit's data frame: the outcome columns, eta and eta^2, the cluster
# and the weights of the estimation rows
diag_link_frame <- function(outcome, eta, g = NULL, w = NULL) {
  df <- as.data.frame(outcome, stringsAsFactors = FALSE)
  df[["_hat"]] <- eta
  df[["_hatsq"]] <- eta^2
  if (!is.null(g)) df[[".g"]] <- g
  if (!is.null(w)) df[[".w"]] <- w
  df
}

# What te_setup() needs to rebuild the fit's effects context (the plots,
# R/plot_grid.R): the preparation, the terms with the collinear columns
# marked as the estimator marks them, the first sample (the variables'
# names), the sample after the dropped levels, and those levels
diag_te_parts <- function(prep, cc, s, sample, perfect) {
  terms <- prep$terms
  if (length(cc$collinear) > 0) terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
  list(prep = prep, terms = terms, s = s, sample = sample, perfect = perfect)
}

diag_check_rebuild <- function(a, b, what) {
  if (length(a) != length(b) || max(abs(a - b)) > 1e-8 * max(1, abs(b))) stop(what, ": the rebuilt design does not reproduce the fit")
}

# ---- Binary Regression ---------------------------------------------------------

# binreg_fit()'s sample, outcome, perfect-prediction drops and identified
# columns; eta = X b, checked against the fitted probabilities
binreg_diag_design <- function(fit, data, dep, covs = character(0), factors = character(0), link = c("logit", "probit"),
                               seType = c("oim", "robust", "cluster"), cluster = NULL, weights = NULL, eventLevel = NULL,
                               modelTerms = NULL, transforms = NULL) {
  if (!inherits(fit, "raidermetrics_binreg")) stop("binreg_diag_design(): `fit` is not a binreg_fit() result")
  if (missing(link)) link <- "logit"
  if (missing(seType)) seType <- "oim"
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  s$y <- binreg_outcome(s$y, dep, eventLevel)$y
  pl <- binreg_perfect_levels(s, dep)
  prep <- terms_design(pl$s, data, pl$perfect, modelTerms, transforms)
  w <- if (weighted) prep$w else rep(1, prep$n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  idx <- sort(cc$idx)
  keys <- prep$col_keys[idx]
  X <- prep$X[, idx, drop = FALSE]
  eta <- drop(X %*% fit$coefs$estimate[match(keys, fit$coefs$key)])
  p <- if (link == "logit") stats::plogis(eta) else stats::pnorm(eta)
  diag_check_rebuild(p, fit$fitted, "binreg_diag_design()")
  list(X = X, keys = keys, y = prep$y, eta = eta, p = p, w = w, g = prep$g, n = prep$n, k = length(keys), link = link,
       seType = seType, weighted = weighted, clustered = clustered, te = diag_te_parts(prep, cc, s, pl$s, pl$perfect))
}

binreg_diag_link <- function(dd, refit = NULL) {
  if (dd$k <= 1) return(diag_link_rows(NULL, list(rm_note("diag_no_regressors"))))
  df <- diag_link_frame(list(y = dd$y), dd$eta, if (dd$clustered) dd$g, if (dd$weighted) dd$w)
  if (is.null(refit)) refit <- function(df) binreg_fit(df, "y", diag_link_names, link = dd$link, seType = dd$seType,
                                                    cluster = if (dd$clustered) ".g", weights = if (dd$weighted) ".w",
                                                    eventLevel = "1")
  diag_link_run(refit, df)
}

# ---- Fractional Regression -----------------------------------------------------

fracreg_diag_design <- function(fit, data, dep, covs = character(0), factors = character(0), link = c("logit", "probit"),
                                seType = c("robust", "cluster", "oim"), cluster = NULL, weights = NULL,
                                modelTerms = NULL, transforms = NULL) {
  if (!inherits(fit, "raidermetrics_fracreg")) stop("fracreg_diag_design(): `fit` is not a fracreg_fit() result")
  if (missing(link)) link <- "logit"
  if (missing(seType)) seType <- "robust"
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  s$y <- fracreg_outcome(s$y, dep)$y
  pl <- fracreg_perfect_levels(s, dep)
  prep <- terms_design(pl$s, data, pl$perfect, modelTerms, transforms)
  w <- if (weighted) prep$w else rep(1, prep$n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  idx <- sort(cc$idx)
  keys <- prep$col_keys[idx]
  X <- prep$X[, idx, drop = FALSE]
  eta <- drop(X %*% fit$coefs$estimate[match(keys, fit$coefs$key)])
  diag_check_rebuild(if (link == "logit") stats::plogis(eta) else stats::pnorm(eta), fit$fitted, "fracreg_diag_design()")
  list(X = X, keys = keys, y = prep$y, eta = eta, w = w, g = prep$g, n = prep$n, k = length(keys), link = link,
       seType = seType, weighted = weighted, clustered = clustered, te = diag_te_parts(prep, cc, s, pl$s, pl$perfect))
}

fracreg_diag_link <- function(dd, refit = NULL) {
  if (dd$k <= 1) return(diag_link_rows(NULL, list(rm_note("diag_no_regressors"))))
  df <- diag_link_frame(list(y = dd$y), dd$eta, if (dd$clustered) dd$g, if (dd$weighted) dd$w)
  if (is.null(refit)) refit <- function(df) fracreg_fit(df, "y", diag_link_names, link = dd$link, seType = dd$seType,
                                                     cluster = if (dd$clustered) ".g", weights = if (dd$weighted) ".w")
  diag_link_run(refit, df)
}

# ---- Poisson and negative binomial regression ---------------------------------------

# countreg_fit()'s sample, outcome, perfect-prediction drops, offset and
# identified columns; eta = X b + offset, checked against the fitted means.
# NULL with zero inflation (no link test).
countreg_diag_design <- function(fit, data, dep, covs = character(0), factors = character(0), exposure = NULL, offset = NULL,
                                 model = c("poisson", "nb2"), seType = NULL, cluster = NULL, weights = NULL,
                                 zeroInflated = FALSE, modelTerms = NULL, transforms = NULL, ...) {
  if (isTRUE(zeroInflated)) return(NULL)
  if (!inherits(fit, "raidermetrics_countreg")) stop("countreg_diag_design(): `fit` is not a countreg_fit() result")
  if (missing(model)) model <- "poisson"
  if (is.null(seType)) seType <- if (model == "poisson") "robust" else "oim"
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  ev <- if (!is.null(exposure)) exposure else offset
  extra <- if (!is.null(ev) && !(ev %in% covs)) ev else character(0)
  s <- prep_sample(data, dep, c(covs, extra), factors, cluster, clustered, weights, dep_type = "raw")
  s$covs <- covs
  s$y <- countreg_outcome(s$y, dep, model)$y
  pl <- countreg_perfect_levels(s, dep)
  prep <- terms_design(pl$s, data, pl$perfect, modelTerms, transforms)
  off <- countreg_offset(if (!is.null(ev)) pl$s$xcov[[ev]] else NULL, exposure, offset, prep$n)
  w <- if (weighted) prep$w else rep(1, prep$n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  idx <- sort(cc$idx)
  keys <- prep$col_keys[idx]
  X <- prep$X[, idx, drop = FALSE]
  eta <- drop(X %*% fit$coefs$estimate[match(keys, fit$coefs$key)]) + off
  diag_check_rebuild(exp(eta), fit$fitted, "countreg_diag_design()")
  list(X = X, keys = keys, y = prep$y, eta = eta, w = w, g = prep$g, n = prep$n, k = length(keys), model = model,
       seType = seType, weighted = weighted, clustered = clustered, off = off, te = diag_te_parts(prep, cc, s, pl$s, pl$perfect))
}

countreg_diag_link <- function(dd, refit = NULL) {
  if (is.null(dd)) return(NULL)
  if (dd$k <= 1) return(diag_link_rows(NULL, list(rm_note("diag_no_regressors"))))
  df <- diag_link_frame(list(y = dd$y), dd$eta, if (dd$clustered) dd$g, if (dd$weighted) dd$w)
  if (is.null(refit)) refit <- function(df) countreg_fit(df, "y", diag_link_names, model = dd$model, seType = dd$seType,
                                                      cluster = if (dd$clustered) ".g", weights = if (dd$weighted) ".w")
  diag_link_run(refit, df)
}

# ---- Ordered Regression ------------------------------------------------------------

# ordreg_fit()'s sample, outcome, extreme-level drops and identified columns
# (no intercept); eta = X b, checked against the fitted probabilities of the
# first category, F(tau_1 - eta). NULL for the generalized ordered model
# (vary or varyTerms set: ordreg_vary_keys()).
ordreg_diag_design <- function(fit, data, dep, covs = character(0), factors = character(0), vary = character(0),
                               link = c("logit", "probit"), seType = c("oim", "robust", "cluster"), cluster = NULL,
                               weights = NULL, modelTerms = NULL, transforms = NULL, varyTerms = NULL) {
  if (length(ordreg_vary_keys(NULL, NULL, vary, varyTerms)) > 0) return(NULL)
  if (!inherits(fit, "raidermetrics_ordreg")) stop("ordreg_diag_design(): `fit` is not an ordreg_fit() result")
  if (missing(link)) link <- "logit"
  if (missing(seType)) seType <- "oim"
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights, dep_type = "raw")
  ex <- ordreg_extreme_levels(s, dep)
  outcome <- ordreg_outcome(ex$s$y, dep)
  prep <- terms_design(ex$s, data, ex$perfect, modelTerms, transforms)
  w <- if (weighted) prep$w else rep(1, prep$n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  idx <- sort(cc$idx)
  idx <- idx[prep$col_keys[idx] != "intercept"]
  keys <- prep$col_keys[idx]
  X <- prep$X[, idx, drop = FALSE]
  eta <- drop(X %*% fit$coefs$estimate[match(keys, fit$coefs$key)])
  tau1 <- fit$thresholds$estimate[1]
  F <- if (link == "logit") stats::plogis else stats::pnorm
  diag_check_rebuild(F(tau1 - eta), fit$fitted[, 1], "ordreg_diag_design()")
  list(X = X, keys = keys, y = outcome$y, eta = eta, w = w, g = prep$g, n = prep$n, k = length(keys), link = link,
       seType = seType, weighted = weighted, clustered = clustered, J = outcome$J,
       te = diag_te_parts(prep, cc, s, ex$s, ex$perfect))
}

ordreg_diag_link <- function(dd, refit = NULL) {
  if (is.null(dd)) return(NULL)
  if (dd$k < 1) return(diag_link_rows(NULL, list(rm_note("diag_no_regressors"))))
  df <- diag_link_frame(list(y = factor(dd$y, levels = sort(unique(dd$y)), ordered = TRUE)), dd$eta,
                        if (dd$clustered) dd$g, if (dd$weighted) dd$w)
  if (is.null(refit)) refit <- function(df) ordreg_fit(df, "y", diag_link_names, link = dd$link, seType = dd$seType,
                                                    cluster = if (dd$clustered) ".g", weights = if (dd$weighted) ".w")
  diag_link_run(refit, df)
}

# ---- The Tobit family ------------------------------------------------------------------

# On limreg_diag_design()'s design: the refit by limreg_fit() with the same
# model and limits (Tobit's censoring limits, truncated regression's
# truncation limits, interval regression's bounds)
limreg_diag_link <- function(dd, refit = NULL) {
  if (dd$k <= 1) return(diag_link_rows(NULL, list(rm_note("diag_no_regressors"))))
  interval <- dd$model == "interval"
  out <- if (interval) list(.lo = dd$lo, .hi = dd$hi) else list(y = dd$y)
  df <- diag_link_frame(out, dd$mu, if (dd$clustered) dd$g, if (dd$weighted) dd$w)
  lim <- function(v) if (is.finite(v)) v else NULL
  if (is.null(refit)) refit <- function(df) {
    limreg_fit(df, if (interval) NULL else "y", diag_link_names, model = dd$model,
               lower = if (interval) NULL else lim(dd$lim[["lower"]]), upper = if (interval) NULL else lim(dd$lim[["upper"]]),
               seType = dd$seType, cluster = if (dd$clustered) ".g", weights = if (dd$weighted) ".w", maxIter = dd$maxIter,
               marginStats = character(0), lowerBound = if (interval) ".lo", upperBound = if (interval) ".hi")
  }
  diag_link_run(refit, df)
}
