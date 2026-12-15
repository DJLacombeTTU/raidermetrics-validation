# plot_grid.R
#
# The grid engine of 1.2.0's margins and effect plots (DIAGNOSTICS_SPEC.md,
# Sections 5.1 to 5.3; phase V4): internal functions over 1.1.0's effects
# machinery (R/terms_effects.R), used read only: te_setup(), te_state_data(),
# te_state_means(), te_set(), te_design(), te_identified(), te_item_cov(),
# te_item_dc(), te_moderator_values() and each analysis's model$pred and
# model$slope. Codes and numbers only (hard rule 6). Base R and stats.
#
# A plot context (plot_context()) holds the fit's effects context rebuilt
# read only, as the analysis's own te_single_effects() or te_setup() call
# builds it, the model, the variance V of its parameters, the critical value
# and the scales (the Tobit family's statistics, the categories of Ordered
# and Multinomial Regression). Each analysis's *_plot_context() rebuilds it
# from the arguments of its *_fit() call and the fit, through the design
# rebuilds of R/ols_diag.R, R/diag_link.R and R/limreg_diag.R. From V5a each
# context also carries the family's per-row predictions and slopes (pc$rows,
# R/elasticities.R's el_rows_*()), for the elasticities, and in Linear and
# Panel Regression the t statistic's df (pc$df) and the outcome's
# transformation (pc$depTransform).
#
#   plot_grid()          50 equally spaced values of the axis variable on its
#                        original scale, from the observed minimum to the
#                        maximum over the rows used, or the custom range;
#                        grid_extrapolates for a custom range beyond the data,
#                        grid_log_domain for points at or below 0 of a logged
#                        covariate (left out)
#   plot_margins_data()  the predictive margin at each grid point (Section
#                        5.2): averaged over the rows (mpAt "average") or at
#                        the means (1.1.0's atmeans convention), for each line
#                        (a factor's levels, or a covariate moderator's values
#                        as 1.1.0's Conditional Marginal Effects take them)
#   plot_effect_data()   the conditional marginal effect of cmeFocal across
#                        cmeModerator (Section 5.3): a focal covariate one
#                        curve, a focal factor one curve per non-reference
#                        level (the discrete change), a factor moderator a
#                        point per level
# Each row: line (or level), x (the grid value or the moderator's level),
# scale, estimate, se, lower, upper, ok. A point whose counterfactual rows
# fall in an empty cell is blank (1.1.0's identification rule), with
# effect_not_identified.

# The context of a plot: ctx and finfo from te_setup(), the model, V, the
# critical value, the scales and their labels; nolev TRUE where no margins
# plot is drawn (first differences, V0-E)
plot_context <- function(tes, model, V, crit, nolev = FALSE) {
  list(ctx = tes$ctx, finfo = tes$finfo, record = tes$record, model = model, V = V, crit = crit, scales = model$scales,
       nolev = nolev)
}

# 50 values on the axis variable's original scale (Section 5.1)
plot_grid <- function(pc, x, range = c("data", "custom"), min = NULL, max = NULL, n = 50L) {
  range <- match.arg(range)
  xs <- pc$ctx$xcov[[x]]
  a <- base::min(xs)
  b <- base::max(xs)
  notes <- list()
  lo <- if (range == "custom") min else a
  hi <- if (range == "custom") max else b
  g <- lo + (seq_len(n) - 1) * (hi - lo) / (n - 1)
  if (range == "custom" && (lo < a || hi > b)) {
    notes[[length(notes) + 1]] <- rm_note("grid_extrapolates", variable = x, min = lo, max = hi, a = a, b = b)
  }
  tr <- plot_transform(pc, x)
  if (tr == "log" && any(g <= 0)) {
    notes[[length(notes) + 1]] <- rm_note("grid_log_domain", variable = x, n = sum(g <= 0))
    g <- g[g > 0]
  }
  list(values = g, notes = notes)
}

# A covariate's transformation, "none" for one outside the term record (a
# zero-inflated model's covariate of the inflation equation only), as 1.1.0
# reads it (te_moderator_values()'s callers; V6's edge rows D01, D02)
plot_transform <- function(pc, v) if (v %in% names(pc$record$transforms)) pc$record$transforms[[v]] else "none"

# The prediction or effect r (est, J) as rows with the delta-method SE
plot_rows <- function(pc, r, line, x) {
  S <- length(pc$scales)
  if (is.null(r) || isFALSE(r$ok) || is.null(r$J)) {
    return(data.frame(line = line, x = x, scale = pc$scales, estimate = NA_real_, se = NA_real_, lower = NA_real_,
                      upper = NA_real_, ok = FALSE, stringsAsFactors = FALSE))
  }
  J <- matrix(r$J, S)
  se <- sqrt(pmax(rowSums((J %*% pc$V) * J), 0))
  est <- as.numeric(r$est)
  data.frame(line = line, x = x, scale = pc$scales, estimate = est, se = se, lower = est - pc$crit * se,
             upper = est + pc$crit * se, ok = TRUE, stringsAsFactors = FALSE)
}


# The prediction in a state, or NULL where the identification rule fails or
# the state moves a covariate absorbed by fixed effects or first differences
# (its level effect is unknown; edge row D13, the owner, 2026-11-23)
plot_pred <- function(pc, st) {
  ctx <- pc$ctx
  if (any(st$changed %in% ctx$absorbed)) return(NULL)
  if (!te_identified(ctx, st)) return(NULL)
  r <- pc$model$pred(te_design(ctx, st), te_weights(ctx, st), st)
  r$ok <- TRUE
  r
}

# Whether v is a covariate (or a factor) entering the model
plot_is_cov <- function(pc, v) v %in% names(pc$ctx$xcov) && te_has_cov(pc$ctx, v)
plot_is_factor <- function(pc, v) v %in% names(pc$finfo)
# A covariate of the model, its column kept or absorbed by fixed effects or
# first differences (pc$ctx$absorbed, set by panelreg_plot_context()): the
# plots take it as 1.1.0's Conditional Marginal Effects do (edge row D13)
plot_in_model <- function(pc, v) plot_is_cov(pc, v) || (length(v) == 1 && v %in% pc$ctx$absorbed)

# The lines of a margins plot: a factor's levels present, or a covariate's
# values as 1.1.0's Conditional Marginal Effects take them (user values, or
# its two values, or the mean and one SD either side)
plot_lines <- function(pc, lines, values = numeric(0)) {
  if (is.null(lines)) return(list(values = list(NULL), labels = "", notes = list()))
  if (plot_is_factor(pc, lines)) {
    lv <- pc$finfo[[lines]]$present
    return(list(values = as.list(lv), labels = lv, notes = list()))
  }
  mv <- te_moderator_values(pc$ctx, lines, values, pc$finfo, plot_transform(pc, lines))
  list(values = as.list(mv$values), labels = format(mv$values, digits = 4), notes = mv$notes)
}

# The margins plot's data (Section 5.2). at "average" or "means"; lines a
# factor or covariate of the model (or NULL); NULL with the reason in notes
# when the plot is not drawn
plot_margins_data <- function(pc, x, at = c("average", "means"), lines = NULL, lineValues = numeric(0),
                              range = "data", min = NULL, max = NULL) {
  at <- match.arg(at)
  if (pc$nolev) return(list(rows = NULL, notes = list(rm_note("panel_no_levels"))))
  if (!plot_in_model(pc, x) || (!is.null(lines) && (identical(lines, x) || !(plot_in_model(pc, lines) || plot_is_factor(pc, lines))))) {
    return(list(rows = NULL, notes = list(rm_note("cme_unused", focal = x, moderator = lines))))
  }
  ctx <- pc$ctx
  st0 <- if (at == "means") te_state_means(ctx) else te_state_data(ctx)
  gr <- plot_grid(pc, x, range, min, max)
  ln <- plot_lines(pc, lines, lineValues)
  out <- list()
  for (j in seq_along(ln$values)) {
    stj <- if (is.null(lines)) st0 else te_set(st0, lines, ln$values[[j]])
    for (g in gr$values) out[[length(out) + 1]] <- plot_rows(pc, plot_pred(pc, te_set(stj, x, g)), ln$labels[j], g)
  }
  rows <- do.call(rbind, out)
  notes <- c(gr$notes, ln$notes)
  if (any(!rows$ok)) notes[[length(notes) + 1]] <- rm_note("effect_not_identified", block = "margins_plot",
                                                         items = unique(rows$line[!rows$ok]))
  list(rows = rows, grid = gr$values, lines = ln$labels, notes = notes)
}

# The effect plot's data (Section 5.3), on 1.1.0's Focal and Moderator
plot_effect_data <- function(pc, focal, moderator, range = "data", min = NULL, max = NULL) {
  ok_focal <- plot_in_model(pc, focal) || plot_is_factor(pc, focal)
  ok_mod <- plot_in_model(pc, moderator) || plot_is_factor(pc, moderator)
  if (!ok_focal || !ok_mod || identical(focal, moderator)) {
    return(list(rows = NULL, notes = list(rm_note("cme_unused", focal = focal, moderator = moderator))))
  }
  ctx <- pc$ctx
  st0 <- te_state_data(ctx)
  notes <- list()
  if (plot_is_factor(pc, moderator)) {
    mv <- pc$finfo[[moderator]]$present
    labels <- mv
  } else {
    gr <- plot_grid(pc, moderator, range, min, max)
    mv <- gr$values
    labels <- gr$values
    notes <- gr$notes
  }
  out <- list()
  for (i in seq_along(mv)) {
    st <- te_set(st0, moderator, mv[[i]])
    if (plot_is_factor(pc, focal)) {
      fi <- pc$finfo[[focal]]
      for (l in setdiff(fi$present, fi$ref)) {
        out[[length(out) + 1]] <- plot_rows(pc, te_item_dc(ctx, pc$model, st, focal, l, fi$ref), l, labels[[i]])
      }
    } else {
      out[[length(out) + 1]] <- plot_rows(pc, te_item_cov(ctx, pc$model, st, focal), "", labels[[i]])
    }
  }
  rows <- do.call(rbind, out)
  if (any(!rows$ok)) notes[[length(notes) + 1]] <- rm_note("effect_not_identified", block = "effect_plot",
                                                         items = unique(rows$line[!rows$ok]))
  list(rows = rows, moderator_factor = plot_is_factor(pc, moderator), notes = notes)
}

# ---------------------------------------------------------------- contexts

plot_z <- function(fit) stats::qnorm(1 - (1 - fit$fit$ci_width / 100) / 2)

# Linear Regression (ols_fit()'s te_single_effects() call): the sample, the
# identified columns, the weights (1 unweighted), ols_te_model(b), t on df_r
ols_plot_context <- function(fit, data, dep, covs = character(0), factors = character(0), seType = "hc1", cluster = NULL,
                             weights = NULL, modelTerms = NULL, transforms = NULL, depTransform = "none") {
  dd <- ols_diag_design(fit, data, dep, covs, factors, seType = seType, cluster = cluster, weights = weights,
                        modelTerms = modelTerms, transforms = transforms, depTransform = depTransform)
  prep <- ols_prepare(data, dep, covs, factors, cluster, identical(seType, "cluster"), weights, modelTerms, transforms)
  cc <- collinear_columns(if (is.null(weights)) prep$X else prep$X * sqrt(prep$w), prep$col_keys)
  te <- diag_te_parts(prep, cc, prep$sample, prep$sample, list())
  w <- if (is.null(weights)) rep(1, dd$n) else dd$w
  b <- stats::setNames(fit$coefs$estimate[match(dd$keys, fit$coefs$key)], dd$keys)
  tes <- te_setup(te$prep, te$terms, te$s, te$sample, data, te$perfect, dd$keys, dd$X, w)
  pc <- plot_context(tes, ols_te_model(b), fit$vcov, fit$fit$t_crit)
  pc$depTransform <- dd$depTransform
  pc$rows <- el_rows_linear(b)
  pc$df <- fit$fit$df_r
  pc
}

binreg_plot_context <- function(fit, data, ...) {
  dd <- binreg_diag_design(fit, data, ...)
  b <- stats::setNames(fit$coefs$estimate[match(dd$keys, fit$coefs$key)], dd$keys)
  tes <- te_setup(dd$te$prep, dd$te$terms, dd$te$s, dd$te$sample, data, dd$te$perfect, dd$keys, dd$X, dd$w)
  pc <- plot_context(tes, binreg_te_model(b, dd$link), fit$vcov[dd$keys, dd$keys, drop = FALSE], plot_z(fit))
  pc$rows <- el_rows_binary(b, dd$link)
  pc
}

fracreg_plot_context <- function(fit, data, ...) {
  dd <- fracreg_diag_design(fit, data, ...)
  b <- stats::setNames(fit$coefs$estimate[match(dd$keys, fit$coefs$key)], dd$keys)
  tes <- te_setup(dd$te$prep, dd$te$terms, dd$te$s, dd$te$sample, data, dd$te$perfect, dd$keys, dd$X, dd$w)
  pc <- plot_context(tes, binreg_te_model(b, dd$link), fit$vcov[dd$keys, dd$keys, drop = FALSE], plot_z(fit))
  pc$rows <- el_rows_binary(b, dd$link)
  pc
}

# Poisson and NB2 (countreg_fit()'s call: the count coefficients' block of
# the variance, the offset and its weighted mean exponent)
countreg_plot_context <- function(fit, data, ...) {
  a <- list(...)
  # At the boundary pi -> 0 the zero-inflated fit is phase 1's plain fit
  # (countreg_zi_boundary_fit()), whose margins and conditional effects
  # 1.1.0 reports: the plain model's context, on the zero-inflated fit's
  # sample (the rows complete in the inflation equation's variables too).
  # V6's edge row D12: the zero-inflated context stopped on the omitted
  # inflation intercept
  if (isTRUE(a$zeroInflated) && isTRUE(fit$fit$inflation_boundary)) {
    iv <- intersect(c(a$inflCovs, a$inflFactors), names(data))
    keep <- rep(TRUE, nrow(data))
    for (v in iv) keep <- keep & !is.na(data[[v]]) & (!is.numeric(data[[v]]) | is.finite(data[[v]]))
    a$zeroInflated <- FALSE
    # the plain model's transformations: the count covariates' (1.3.0, E1),
    # as countreg_zi_boundary_fit() passes them
    if (length(a[["transforms"]])) a["transforms"] <- list(countreg_split_transforms(a[["transforms"]], a[["covs"]], a[["inflCovs"]])$count)
    return(do.call(countreg_plot_context, c(list(fit, data[keep, , drop = FALSE]), a)))
  }
  dd <- countreg_diag_design(fit, data, ...)
  if (is.null(dd)) return(countreg_zi_plot_context(fit, data, ...))
  b <- stats::setNames(fit$coefs$estimate[match(dd$keys, fit$coefs$key)], dd$keys)
  tes <- te_setup(dd$te$prep, dd$te$terms, dd$te$s, dd$te$sample, data, dd$te$perfect, dd$keys, dd$X, dd$w)
  ebar <- sum(dd$w * exp(dd$off)) / sum(dd$w)
  model <- countreg_te_model(b, dd$off, ebar)
  pc <- plot_context(tes, model, fit$vcov[dd$keys, dd$keys, drop = FALSE], plot_z(fit))
  pc$rows <- el_rows_count(b, dd$off, ebar)
  pc
}

# The Tobit family (limreg_fit()'s call): theta = c(b, ln sigma), the
# statistics asked for as the scales, the limits as the fit uses them
limreg_plot_context <- function(fit, data, ..., stats = NULL) {
  dd <- limreg_diag_design(fit, data, ...)
  all <- if (dd$model == "truncated") c("xb", "e", "pr") else c("xb", "ystar", "e", "pr")
  if (is.null(stats)) stats <- all
  tes <- te_setup(dd$te$prep, dd$te$terms, dd$te$s, dd$te$sample, data, dd$te$perfect, dd$keys, dd$X, dd$w)
  pc <- plot_context(tes, limreg_te_model(dd$theta, dd$k, stats, dd$lim), fit$vcov, plot_z(fit))
  pc$rows <- el_rows_limreg(dd$theta, dd$k, stats, dd$lim)
  pc
}

# Ordered Regression (ordreg_fit()'s te_setup() call): theta = c(b, the
# cutpoints) in the order of the fit's variance; each category a scale.
# The generalized ordered model (vary or varyTerms set: ordreg_vary_keys()):
# ordreg_gen_plot_context()
ordreg_plot_context <- function(fit, data, ..., vary = character(0), varyTerms = NULL) {
  if (length(ordreg_vary_keys(NULL, NULL, vary, varyTerms)) > 0) {
    return(ordreg_gen_plot_context(fit, data, ..., vary = vary, varyTerms = varyTerms))
  }
  dd <- ordreg_diag_design(fit, data, ...)
  theta <- stats::setNames(c(fit$coefs$estimate[match(dd$keys, fit$coefs$key)], fit$thresholds$estimate), rownames(fit$vcov))
  tes <- te_setup(dd$te$prep, dd$te$terms, dd$te$s, dd$te$sample, data, dd$te$perfect, dd$keys, dd$X, dd$w)
  pc <- plot_context(tes, ordreg_te_model(theta, dd$k, dd$J, dd$link), fit$vcov, plot_z(fit))
  pc$rows <- el_rows_ord(theta, dd$k, dd$J, dd$link)
  pc
}

# The parameters named by the rows of the fit's variance, from the fit's
# estimate tables (coefficients, thresholds, time effects, Mundlak's means)
plot_theta <- function(fit, keys) {
  tabs <- Filter(function(t) is.data.frame(t) && all(c("key", "estimate") %in% names(t)),
                 list(fit$coefs, fit$thresholds, fit$time_effects, fit$means))
  est <- stats::setNames(unlist(lapply(tabs, function(t) t$estimate)), unlist(lapply(tabs, function(t) t$key)))
  stats::setNames(unname(est[keys]), keys)
}

# The generalized ordered model (ordreg_fit_gen()'s te_setup() call): the
# parallel columns, then the varying ones (ordreg_vary_keys(): the Vary box's
# and those of the terms in varyTerms); ordreg_te_model_gen()
ordreg_gen_plot_context <- function(fit, data, dep, covs = character(0), factors = character(0), vary = character(0),
                                    link = "logit", seType = "oim", cluster = NULL, weights = NULL, modelTerms = NULL,
                                    transforms = NULL, varyTerms = NULL) {
  vary <- unlist(vary)
  vary_fac <- vapply(vary, function(v) is.factor(data[[v]]) || is.character(data[[v]]), TRUE)
  covs <- c(covs, vary[!vary_fac])
  factors <- c(factors, vary[vary_fac])
  weighted <- !is.null(weights)
  s <- prep_sample(data, dep, covs, factors, cluster, identical(seType, "cluster"), weights, dep_type = "raw")
  ex <- ordreg_extreme_levels(s, dep)
  outcome <- ordreg_outcome(ex$s$y, dep)
  prep <- terms_design(ex$s, data, ex$perfect, modelTerms, transforms)
  w <- if (weighted) prep$w else rep(1, prep$n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  te <- diag_te_parts(prep, cc, s, ex$s, ex$perfect)
  idx <- sort(cc$idx)
  idx <- idx[prep$col_keys[idx] != "intercept"]
  id_keys <- prep$col_keys[idx]
  vary_keys <- ordreg_vary_keys(id_keys, te$terms, vary, varyTerms, prep$record)
  par_keys <- setdiff(id_keys, vary_keys)
  X <- prep$X[, c(par_keys, vary_keys), drop = FALSE]
  theta <- plot_theta(fit, rownames(fit$vcov))
  tes <- te_setup(te$prep, te$terms, te$s, te$sample, data, te$perfect, c(par_keys, vary_keys), X, w)
  pc <- plot_context(tes, ordreg_te_model_gen(theta, length(par_keys), length(vary_keys), outcome$J, link), fit$vcov, plot_z(fit))
  pc$rows <- el_rows_ord_gen(theta, length(par_keys), length(vary_keys), outcome$J, link)
  pc
}

# Multinomial Regression (mnreg_fit()'s te_setup() call): mnreg_te_model()
# with the fit's base outcome, logit or probit
mnreg_plot_context <- function(fit, data, dep, covs = character(0), factors = character(0), link = "logit", seType = "oim",
                               cluster = NULL, weights = NULL, modelTerms = NULL, transforms = NULL, ...) {
  weighted <- !is.null(weights)
  s <- prep_sample(data, dep, covs, factors, cluster, identical(seType, "cluster"), weights, dep_type = "raw")
  ex <- mnreg_perfect_levels(s, dep)
  outcome <- mnreg_outcome(ex$s$y, dep)
  prep <- terms_design(ex$s, data, ex$perfect, modelTerms, transforms)
  w <- if (weighted) prep$w else rep(1, prep$n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  te <- diag_te_parts(prep, cc, s, ex$s, ex$perfect)
  idx <- sort(cc$idx)
  keys <- prep$col_keys[idx]
  X <- prep$X[, idx, drop = FALSE]
  theta <- plot_theta(fit, rownames(fit$vcov))
  tes <- te_setup(te$prep, te$terms, te$s, te$sample, data, te$perfect, keys, X, w)
  pc <- plot_context(tes, mnreg_te_model(theta, length(keys), outcome$J, fit$fit$base, link), fit$vcov, plot_z(fit))
  pc$rows <- el_rows_mn(theta, length(keys), outcome$J, fit$fit$base, link)
  pc
}

# The zero-inflated models (countreg_zi_fit()'s two designs, from the same
# builder, countreg_zi_designs()): each equation's terms, both equations'
# transformations in the record that plot_transform() reads
countreg_zi_plot_context <- function(fit, data, dep, covs = character(0), factors = character(0), exposure = NULL,
                                     offset = NULL, model = "poisson", seType = NULL, cluster = NULL, weights = NULL,
                                     zeroInflated = TRUE, inflCovs = NULL, inflFactors = NULL, inflLink = "logit",
                                     modelTerms = NULL, transforms = NULL, inflModelTerms = NULL, ...) {
  if (is.null(seType)) seType <- if (model == "poisson") "robust" else "oim"
  if (is.null(inflCovs)) inflCovs <- character(0)
  if (is.null(inflFactors)) inflFactors <- character(0)
  weighted <- !is.null(weights)
  ev <- if (!is.null(exposure)) exposure else offset
  all_covs <- unique(c(covs, inflCovs))
  all_factors <- unique(c(factors, inflFactors))
  extra <- if (!is.null(ev) && !(ev %in% all_covs)) ev else character(0)
  s <- prep_sample(data, dep, c(all_covs, extra), all_factors, cluster, identical(seType, "cluster"), weights, dep_type = "raw")
  s$y <- countreg_outcome(s$y, dep, "nb2")$y
  s$covs <- covs
  s$factors <- factors
  pl <- countreg_perfect_levels(s, dep)
  s <- pl$s
  zl <- countreg_zi_levels(s, inflFactors, dep)
  s <- zl$s
  dz <- countreg_zi_designs(s, data, pl$perfect, zl$perfect, covs, factors, inflCovs, inflFactors, modelTerms,
                            inflModelTerms, transforms)
  prep <- dz$prep
  prep_z <- dz$prep_z
  n <- prep$n
  w <- if (weighted) prep$w else rep(1, n)
  off <- countreg_offset(if (!is.null(ev)) s$xcov[[ev]] else NULL, exposure, offset, n)
  cc <- collinear_columns(prep$X * sqrt(w), prep$col_keys)
  cz <- collinear_columns(prep_z$X * sqrt(w), colnames(prep_z$X))
  terms <- diag_te_parts(prep, cc, s, s, list())$terms
  terms_z <- diag_te_parts(prep_z, cz, s, s, list())$terms
  X1 <- prep$X[, sort(cc$idx), drop = FALSE]
  Z1 <- prep_z$X[, sort(cz$idx), drop = FALSE]
  ctx <- te_context(list(x = list(record = prep$record, keys = colnames(X1), X = X1),
                         z = list(record = prep_z$record, keys = colnames(Z1), X = Z1)),
                    s$xcov, s$xfac, w, nonid = list(x = te_nonid(terms), z = te_nonid(terms_z)))
  ref_levels <- c(prep$reference_levels, prep_z$reference_levels[setdiff(names(prep_z$reference_levels), names(prep$reference_levels))])
  mvx <- te_model_vars(prep$record, covs, factors)
  mvz <- te_model_vars(prep_z$record, inflCovs, inflFactors)
  m_factors <- all_factors[all_factors %in% c(mvx$factors, mvz$factors)]
  finfo <- te_factor_info(ctx, m_factors, ref_levels)
  theta <- plot_theta(fit, rownames(fit$vcov))
  nb <- "lnalpha" %in% names(theta)
  ebar <- sum(w * exp(off)) / sum(w)
  model_zi <- countreg_zi_te_model(theta, ncol(X1), ncol(Z1), off, ebar, inflLink, nb)
  rec <- prep$record
  rec$transforms <- dz$transforms
  pc <- plot_context(list(ctx = ctx, finfo = finfo, record = rec), model_zi, fit$vcov, plot_z(fit))
  pc$rows <- el_rows_zi(theta, ncol(X1), ncol(Z1), off, ebar, inflLink, nb)
  pc
}

# Panel Regression (panelreg_fit()'s te_single_effects() call): the pooled
# rows' term columns, the time dummies and Mundlak's unit means at their
# observed values, the estimator's coefficients (the rows of its variance);
# fixed effects' average-unit intercept (pmAverageUnit); first differences
# averaged over the rows that enter a difference, with no margins plot
# (V0-E); a covariate absorbed as time-invariant has no effect of its own
panelreg_plot_context <- function(fit, data, dep, unit, time, covs = character(0), factors = character(0),
                                  estimator = "fe", timeEffects = FALSE, weights = NULL, modelTerms = NULL,
                                  transforms = NULL, depTransform = "none", ...) {
  dd <- panelreg_diag_design(fit, data, dep, unit, time, covs, factors, estimator = estimator, timeEffects = timeEffects,
                             weights = weights, modelTerms = modelTerms, transforms = transforms, depTransform = depTransform)
  weighted <- !is.null(weights)
  tnum <- panelreg_time_numeric(data[[time]])
  tnum[is.infinite(tnum)] <- NA
  tname <- ".panelreg_time"
  while (tname %in% names(data)) tname <- paste0(tname, "_")
  d2 <- data
  d2[[tname]] <- tnum
  s <- prep_sample(d2, dep, c(covs, tname), factors, unit, TRUE, weights)
  # the times as panelreg_fit() uses them (1.5.1, R/tolerance.R)
  t_all <- rm_snap_whole(s$xcov[[tname]], scale = 1)
  s$xcov[[tname]] <- NULL
  s$covs <- covs
  ord <- order(s$g, t_all)
  s$y <- s$y[ord]
  s$xcov <- lapply(s$xcov, function(x) x[ord])
  s$xfac <- lapply(s$xfac, function(x) x[ord])
  if (weighted) s$w <- s$w[ord]
  t <- t_all[ord]
  u <- match(s$g[ord], unique(s$g[ord]))
  s$g <- u
  if (weighted) s$w <- panelreg_unit_weights(s$w, u)$w
  N <- s$n
  Ti <- tabulate(u, max(u))
  pd <- terms_design(s, data, list(), modelTerms, transforms)
  X <- pd$X
  te_on <- isTRUE(timeEffects) && !identical(estimator, "be")
  times <- sort(unique(t))
  TD <- matrix(numeric(0), N, 0)
  if (te_on && length(times) > 1) {
    TD <- vapply(times[-1], function(v) as.numeric(t == v), numeric(N))
    if (is.null(dim(TD))) TD <- matrix(TD, N)
    colnames(TD) <- paste0("time:", format_time(times[-1]))
  }
  wn <- if (weighted) s$w * N / sum(s$w) else NULL
  keys_e <- rownames(fit$vcov)
  b <- plot_theta(fit, keys_e)
  rows_e <- if (identical(estimator, "fd")) {
    pair <- panelreg_fd_rows(u, t, dd$period)
    sort(unique(c(which(pair), which(pair) - 1L)))
  } else seq_len(N)
  Xp <- cbind(X, TD)
  Xe <- matrix(0, length(rows_e), length(keys_e), dimnames = list(NULL, keys_e))
  for (k in keys_e) {
    Xe[, k] <- if (k %in% colnames(X)) X[rows_e, k] else if (k %in% colnames(TD)) TD[rows_e, k] else
      if (startsWith(k, "mean:")) panelreg_unit_means(Xp[, sub("^mean:", "", k), drop = FALSE], u, Ti)[u, 1][rows_e] else
        if (k == "intercept") 1 else 0
  }
  se_e <- prep_subset(s, seq_len(N) %in% rows_e)
  w_e <- if (weighted) wn[rows_e] else rep(1, length(rows_e))
  terms <- pd$terms
  cf <- fit$coefs
  terms$omit_reason <- cf$omit_reason[match(terms$key, cf$key)]
  absorbed <- covs[vapply(covs, function(v) {
    k <- terms_cov_key(v, pd$record$transforms[[v]])
    identical(cf$omit_reason[match(k, cf$key)], "time_invariant")
  }, TRUE)]
  tes <- te_setup(pd, terms, s, se_e, data, list(), keys_e, Xe, w_e)
  tes$ctx$absorbed <- absorbed
  pc <- plot_context(tes, ols_te_model(b), fit$vcov, fit$fit$crit, nolev = identical(estimator, "fd"))
  pc$rows <- el_rows_linear(b)
  pc$depTransform <- depTransform
  pc$df <- if (identical(fit$fit$stat_type, "z")) NULL else fit$fit$df
  pc
}
