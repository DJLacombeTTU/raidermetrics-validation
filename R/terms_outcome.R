# terms_outcome.R
#
# The log and inverse hyperbolic sine (IHS) outcome of Linear and Panel
# Regression (INTERACTIONS_SPEC.md, Sections 3.10, 3.11 and 4; phase X5),
# through the effects machinery of R/terms_effects.R. The model is fitted to
# ln(y) or asinh(y); its coefficients, margins and predictions are on that
# scale. Then:
#   a log outcome   the Percentage Effects table (Section 3.10): for a
#                   covariate in levels or an IHS covariate, 100 x its AME
#                   per unit of x; for a log covariate, its elasticity, the
#                   average over the rows of d ln(y) / d ln(x) (the
#                   coefficient itself when it enters only as ln(x)); for a
#                   factor level, the average over the rows of
#                   100 (exp(Delta_i) - 1), Delta_i the row's discrete change
#                   in ln(y) (Section 3.3; OD-11). The INFO log_outcome_mean.
#   an IHS outcome  the Elasticities table (Section 3.11; Bellemare and
#                   Wichman), at the means: with delta the marginal effect on
#                   asinh(y) at the means (Section 3.4, per unit of x by the
#                   chain rule) and ybar the weighted mean of y, a covariate's
#                   elasticity is delta xbar sqrt(ybar^2 + 1) / ybar, which is
#                   the paper's equation (7) for a covariate in levels, its
#                   equation (16) for an IHS covariate and the same chain rule
#                   for a log one; a factor level's percentage change is
#                   100 (sinh(asinh(ybar) + Delta) / ybar - 1), Delta its
#                   discrete change at the means (equation (10) with the base
#                   point ybar, X1-B). Delta-method SEs with ybar and xbar
#                   fixed. The units check: the elasticities of the model
#                   refitted to asinh(y / 100) on the same rows with the same
#                   options (the caller's refit), each row's elasticity with
#                   y as given (e1) and with y / 100 (e100), and the change
#                   100 (e100 - e1) / |e1| in percent, or e100 - e1 when
#                   |e1| < 1e-8 (Section 3.11); material (OD-12) when a row's
#                   change exceeds 10 or its sign changes, with the WARNING
#                   ihs_units. A refit that fails blanks only the table, with
#                   units_check_unavailable (CLAUDE.md, standing rule 9). The
#                   INFO ihs_outcome_poisson. When ybar is not clearly above 0
#                   (ybar <= 1e-8 SD(y), SD(y) Section 3.6's weighted SD on
#                   the same rows), an elasticity at the mean is not defined:
#                   no Elasticities table, no units check (so no ihs_units),
#                   and the INFO ihs_mean_not_positive (the owner, Stop 2,
#                   X7-F3).
# Every effect is averaged over the rows the effects machinery uses (first
# differences: every row that enters a difference, X1-I). Messages are codes
# and data (hard rule 6). Base R only.

# The depTransform argument: "none" (1.0.0), "log" or "ihs"
te_dep_transform_arg <- function(x) {
  if (is.null(x)) return("none")
  if (!is.character(x) || length(x) != 1 || is.na(x) || !(x %in% c("none", "log", "ihs"))) {
    rm_reject("bad_argument", argument = "depTransform")
  }
  x
}

# The outcome on the rows used, transformed: a log needs every value above 0
# (log_domain_outcome, Section 7.2); a value within 1.5.1's boundary
# tolerance of 0 is 0 (R/tolerance.R, tier 2)
te_dep_apply <- function(y, tr, dep) {
  if (tr == "log") {
    bad <- sum(rm_snap_boundary(y, 0) <= 0)
    if (bad > 0) rm_reject("log_domain_outcome", variable = dep, n = bad)
    return(log(y))
  }
  if (tr == "ihs") return(asinh(y))
  y
}

# A log covariate's elasticity on a log outcome: the average over the rows
# of x_i d_iv, d_iv the row's derivative of the index in x (Section 3.2)
te_item_elas <- function(ctx, model, st, v) {
  if (v %in% ctx$absorbed || !te_identified(ctx, st)) return(te_blank(model))
  Ds <- te_deriv(ctx, st, v)
  Ds <- lapply(Ds, function(D) if (is.null(D)) NULL else D * st$cov[[v]])
  r <- model$slope(te_design(ctx, st), Ds, te_weights(ctx, st), st)
  r$ok <- TRUE
  r
}

# A factor level's exact percentage change on a log outcome: the average over
# the rows of 100 (exp(Delta_i) - 1), Delta_i = (X^(l)_i - X^(ref)_i) b
te_item_pct_level <- function(ctx, model, st, f, l, ref, b) {
  s1 <- te_set(st, f, l)
  s0 <- te_set(st, f, ref)
  if (!te_identified(ctx, s1) || !te_identified(ctx, s0)) return(te_blank(model))
  w <- te_weights(ctx, st)
  dX <- te_design(ctx, s1)$x - te_design(ctx, s0)$x
  e <- exp(drop(dX %*% b[colnames(dX)]))
  W <- sum(w)
  list(est = 100 * sum(w * (e - 1)) / W, J = matrix(100 * colSums(dX * (w * e)) / W, 1), ok = TRUE)
}

# The rows of an outcome table: each covariate of the model (key
# term_key_cov(), its kind), then each factor's levels after its reference
te_outcome_rows <- function(items, kinds, eff) {
  keys <- names(items)
  var <- vapply(keys, function(k) if (startsWith(k, "cov:")) sub("^cov:", "", k) else NA_character_, "", USE.NAMES = FALSE)
  lev <- rep(NA_character_, length(keys))
  lab <- var
  for (f in names(eff$finfo)) {
    for (l in eff$finfo[[f]]$present) {
      i <- match(term_key_fac(f, l), keys)
      if (!is.na(i)) {
        var[i] <- f
        lev[i] <- l
        lab[i] <- paste0(f, ": ", l)
      }
    }
  }
  data.frame(key = keys, label = lab, kind = unname(kinds[keys]), variable = var, level = lev, stringsAsFactors = FALSE)
}

# A table from items (a list of list(est, J, ok)) with their rows, and the
# variance of its identified rows
te_outcome_table <- function(items, rows, V, crit, df) {
  bt <- te_block_table(items, rows, V, crit, df)
  tab <- bt$table
  tab$id <- NULL
  tab$eq <- NULL
  list(table = tab, vcov = bt$vcov[[1]])
}

# The Percentage Effects table (log outcome). eff: te_single_effects()'s
# value; b: the fit's coefficients by design key
te_percent_effects <- function(eff, model, record, b, V, crit, df) {
  ctx <- eff$ctx
  st <- te_state_data(ctx)
  items <- list()
  kinds <- character(0)
  for (v in eff$mv$covs) {
    if (!te_has_cov(ctx, v)) next
    key <- term_key_cov(v)
    tr <- if (v %in% names(record$transforms)) record$transforms[[v]] else "none"
    if (tr == "log") {
      items[[key]] <- te_item_elas(ctx, model, st, v)
      kinds[key] <- "elasticity"
    } else {
      it <- eff$items$ame[[key]]
      if (isTRUE(it$ok)) {
        it$est <- 100 * it$est
        it$J <- 100 * it$J
      }
      items[[key]] <- it
      kinds[key] <- "approx_pct"
    }
  }
  for (f in names(eff$finfo)) {
    fi <- eff$finfo[[f]]
    for (l in setdiff(fi$present, fi$ref)) {
      if (te_level_main_omitted(ctx, f, l)) next
      key <- term_key_fac(f, l)
      items[[key]] <- te_item_pct_level(ctx, model, st, f, l, fi$ref, b)
      kinds[key] <- "exact_pct"
    }
  }
  te_outcome_table(items, te_outcome_rows(items, kinds, eff), V, crit, df)
}

# The Elasticities table (IHS outcome) at the means, from the MEM items;
# yraw the outcome in its own units on the rows the context holds
te_elasticities <- function(eff, yraw, V, crit, df) {
  ctx <- eff$ctx
  sm <- te_state_means(ctx)
  ybar <- sum(ctx$w * yraw) / ctx$W
  sy <- sqrt(ybar^2 + 1) / ybar
  items <- list()
  kinds <- character(0)
  for (key in names(eff$items$mem)) {
    it <- eff$items$mem[[key]]
    if (startsWith(key, "cov:")) {
      kinds[key] <- "elasticity"
      if (isTRUE(it$ok)) {
        m <- sm$cov[[sub("^cov:", "", key)]] * sy
        it$est <- it$est * m
        it$J <- it$J * m
      }
    } else {
      kinds[key] <- "pct_level"
      if (isTRUE(it$ok)) {
        a <- asinh(ybar) + it$est
        it$J <- it$J * (100 * cosh(a) / ybar)
        it$est <- 100 * (sinh(a) / ybar - 1)
      }
    }
    items[[key]] <- it
  }
  out <- te_outcome_table(items, te_outcome_rows(items, kinds, eff), V, crit, df)
  out$ybar <- ybar
  out
}

# Whether the weighted mean of y is clearly above 0: ybar > 1e-8 SD(y), with
# SD(y) Section 3.6's weighted SD, sqrt(n / (n - 1) sum w (y - ybar)^2 / W),
# on the rows and weights the elasticities use (Stop 2, X7-F3)
te_ihs_mean_positive <- function(eff, yraw) {
  w <- eff$ctx$w
  W <- eff$ctx$W
  n <- length(yraw)
  ybar <- sum(w * yraw) / W
  sdy <- sqrt(n / (n - 1) * sum(w * (yraw - ybar)^2) / W)
  is.finite(ybar) && ybar > 1e-8 * sdy
}

# The units check from the elasticities with y as given and with y / 100
# (NULL when the refit failed)
te_units_check <- function(el, el100) {
  tab <- el[c("key", "label", "kind", "variable", "level")]
  e1 <- el$estimate
  e100 <- el100$estimate[match(el$key, el100$key)]
  small <- abs(e1) < 1e-8
  tab$e1 <- e1
  tab$e100 <- e100
  tab$change <- ifelse(small, e100 - e1, 100 * (e100 - e1) / abs(e1))
  tab$change_type <- ifelse(small, "absolute", "percent")
  tab$material <- !is.na(tab$change) & (abs(tab$change) > 10 | (!small & sign(e100) != sign(e1)))
  tab
}

# The outcome tables and their notes. kind "log" or "ihs"; yraw the outcome
# in its own units on the context's rows; refit() returns the refit's
# Elasticities table (asinh(y / 100), same rows and options) or NULL when it
# fails; refit NULL is the refit itself (no units check, no INFO). Returns
# list(extra, notes)
te_outcome_tables <- function(eff, model, record, kind, yraw, b, V, crit, df, refit) {
  extra <- list()
  notes <- list()
  blank_note <- function(tab, block) {
    nb <- tab$key[tab$omitted]
    if (length(nb)) list(rm_note("effect_not_identified", block = block, items = nb)) else list()
  }
  if (kind == "log") {
    pe <- te_percent_effects(eff, model, record, b, V, crit, df)
    extra$percent_effects <- pe$table
    extra$percent_effects_vcov <- pe$vcov
    notes <- c(notes, blank_note(pe$table, "percent_effects"), list(rm_note("log_outcome_mean")))
  } else if (!te_ihs_mean_positive(eff, yraw)) {
    # the elasticities divide by the mean of y (Stop 2, X7-F3)
    notes[[length(notes) + 1]] <- rm_note("ihs_mean_not_positive")
    if (!is.null(refit)) notes[[length(notes) + 1]] <- rm_note("ihs_outcome_poisson")
  } else {
    el <- te_elasticities(eff, yraw, V, crit, df)
    extra$elasticities <- el$table
    extra$elasticities_vcov <- el$vcov
    notes <- c(notes, blank_note(el$table, "elasticities"))
    el100 <- if (is.null(refit)) NULL else refit()
    if (is.null(refit)) {
      # the refit itself: no units check of its own
    } else if (is.null(el100)) {
      notes[[length(notes) + 1]] <- rm_note("units_check_unavailable")
    } else {
      uc <- te_units_check(el$table, el100)
      extra$units_check <- uc
      if (any(uc$material)) {
        rel <- uc$change[uc$change_type == "percent" & !is.na(uc$change)]
        notes[[length(notes) + 1]] <- rm_note("ihs_units", max_change = if (length(rel)) max(abs(rel)) else NA_real_,
                                              sign_change = uc$key[uc$change_type == "percent" & !is.na(uc$e100) &
                                                                     sign(uc$e100) != sign(uc$e1)])
      }
    }
    if (!is.null(refit)) notes[[length(notes) + 1]] <- rm_note("ihs_outcome_poisson")
  }
  list(extra = extra, notes = notes)
}

# The units check's refit (Section 3.11): fit(data2) with the outcome divided
# by 100 in data2, every other argument the caller's; its Elasticities table,
# or NULL when it is rejected or fails (auxiliary: standing rule 9)
te_units_refit <- function(data, dep, fit) {
  function() {
    d2 <- data
    d2[[dep]] <- d2[[dep]] / 100
    r <- tryCatch(fit(d2), raidermetrics_reject = function(e) NULL, error = function(e) NULL)
    if (is.null(r) || is.null(r$elasticities)) NULL else r$elasticities
  }
}
