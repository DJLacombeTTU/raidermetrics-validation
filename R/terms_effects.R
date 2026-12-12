# terms_effects.R
#
# The shared effects machinery of 1.1.0 (INTERACTIONS_SPEC.md, Sections 3.2
# to 3.9; phase X4): marginal effects, margins, conditional effects, their
# differences, turning points and the tests of model terms, read from the
# term engine's record (R/terms_engine.R). Written once and used by every
# analysis. Base R only, no jmvcore (hard rule 6); analytic Jacobians only,
# no numerical differentiation.
#
# The pieces:
#   a context   te_context(): the designs of the fit (one, or two for zero
#               inflation), each with its record, its identified columns (in
#               the fit's order) and its matrix over the rows used; the raw
#               covariates and factors of those rows; the weights; and each
#               design's columns that are not identified (omitted as an empty
#               cell or as collinear)
#   a state     the values of the base variables: the data (te_state_data()),
#               the means row (te_state_means(): covariates at their weighted
#               means on the original scale, factor indicators at their
#               weighted proportions, Section 3.4), or either with variables
#               set to a value or level (te_set(): the counterfactuals X^(l)
#               and X^[u = u0] of Sections 3.3 and 3.6)
#   designs     te_design(): the identified columns of every design in a
#               state, each column the product of its components; in a state
#               of the data only the columns containing a changed variable are
#               recomputed
#   derivatives te_deriv(): the derivative rows D_v of Section 2.2
#   a model     supplied by each analysis: model$pred(Xs, w) and
#               model$slope(Xs, Ds, w) give, for a list of designs Xs (and
#               derivative rows Ds) and the state, the weighted average of
#               the prediction (or of its derivative in the base covariate,
#               Section 3.2),
#               each a list(est = S values, J = S x K Jacobian in the fit's
#               parameters), S the scales or outcomes of the analysis
#   items       te_item_cov() (an AME or MEM of a covariate), te_item_dc() (a
#               factor level's discrete change), te_item_pm() (a predictive
#               margin): each list(est, J, ok)
#
# The identification rule (Section 2.7, X1-I; the X4 prompt, Part 1, item
# 2): a margin, discrete change, conditional effect or difference is blank,
# with effect_not_identified, when any row of its counterfactual design has
# a nonzero value in a column the counterfactual recomputes (a column
# containing a variable it sets) that is not identified, whether omitted as
# an empty cell or as collinear. A covariate's own derivative has no
# counterfactual design: it is taken over the identified columns, an omitted
# column's coefficient counted as 0, and it is omitted only when no
# identified column contains the covariate (T02, T07; both references post
# it so).

# ------------------------------------------------------------------ context

te_compile <- function(record) {
  lapply(record$components, function(comp) {
    list(var = comp$variable, form = comp$form, level = comp$level, tr = comp$transform)
  })
}

# designs: a named list, each list(record, keys, X); nonid: a named list of
# each design's record keys that are not identified (cell_empty, collinear)
te_context <- function(designs, xcov, xfac, w, nonid = list()) {
  ctx <- list(designs = designs, xcov = xcov, xfac = xfac, w = w, W = sum(w), n = length(w), comps = list(),
              vars = list(), nonid = list())
  for (d in names(designs)) {
    comps <- te_compile(designs[[d]]$record)
    ctx$comps[[d]] <- comps
    ctx$vars[[d]] <- lapply(comps, function(cp) unique(cp$var))
    # a fixed column (no record entry: the panel's time dummies, Mundlak
    # means): its observed values in every state, its weighted mean in the
    # means row, derivative 0
    fixed <- setdiff(designs[[d]]$keys, names(comps))
    for (k in fixed) ctx$vars[[d]][[k]] <- character(0)
    ctx$nonid[[d]] <- if (is.null(nonid[[d]])) character(0) else nonid[[d]]
  }
  ctx
}

# The design keys whose columns are not identified: an empty cell (the
# engine's cell_empty) or a collinear column (the fit's own QR step)
te_nonid <- function(terms) terms$key[!is.na(terms$omit_reason) & terms$omit_reason %in% c("cell_empty", "collinear")]

# The covariates and factors of the model (those in a term), in box order
te_model_vars <- function(record, covs, factors) {
  used <- unique(unlist(record$terms$variables))
  list(covs = covs[covs %in% used], factors = factors[factors %in% used])
}

# ------------------------------------------------------------------- states

te_state_data <- function(ctx) {
  list(n = ctx$n, cov = ctx$xcov, fac = lapply(ctx$xfac, as.character), changed = character(0), means = FALSE)
}

te_state_means <- function(ctx) {
  w <- ctx$w
  W <- ctx$W
  fac <- lapply(ctx$xfac, function(f) {
    lev <- levels(f)
    stats::setNames(vapply(lev, function(l) sum(w * (f == l)) / W, 0), lev)
  })
  list(n = 1L, cov = lapply(ctx$xcov, function(x) sum(w * x) / W), fac = fac, changed = character(0), means = TRUE)
}

te_set <- function(st, v, value) {
  if (v %in% names(st$fac)) st$fac[[v]] <- as.character(value) else st$cov[[v]] <- value
  st$changed <- union(st$changed, v)
  st
}

# -------------------------------------------------------- column values

te_tfun <- function(x, tr) switch(tr, none = x, log = log(x), ihs = asinh(x))
te_dtfun <- function(x, tr) switch(tr, none = 1, log = 1 / x, ihs = 1 / sqrt(x^2 + 1))

te_comp_value <- function(cp, k, st) {
  v <- cp$var[k]
  if (cp$form[k] == "indicator") {
    f <- st$fac[[v]]
    if (is.numeric(f)) {
      p <- f[cp$level[k]]
      return(if (is.na(p)) 0 else unname(p))
    }
    return(as.numeric(f == cp$level[k]))
  }
  te_tfun(st$cov[[v]], cp$tr[k])
}

te_col_value <- function(cp, st) {
  m <- length(cp$var)
  if (m == 0) return(rep(1, st$n))
  h <- te_comp_value(cp, 1, st)
  if (m == 2) h <- h * te_comp_value(cp, 2, st)
  if (length(h) == 1 && st$n > 1) rep(h, st$n) else h
}

# The derivative of a column in covariate v (Section 2.2)
te_col_deriv <- function(cp, st, v) {
  on_v <- which(cp$form == "value" & cp$var == v)
  tot <- 0
  for (k in on_v) {
    p <- te_dtfun(st$cov[[v]], cp$tr[k])
    for (l in seq_along(cp$var)) if (l != k) p <- p * te_comp_value(cp, l, st)
    tot <- tot + p
  }
  if (length(tot) == 1 && st$n > 1) rep(tot, st$n) else tot
}

# ------------------------------------------------------------ designs

# The identified columns of every design in state st
te_design <- function(ctx, st) {
  out <- lapply(names(ctx$designs), function(d) {
    keys <- ctx$designs[[d]]$keys
    comps <- ctx$comps[[d]]
    if (st$means) {
      X <- matrix(0, 1, length(keys), dimnames = list(NULL, keys))
      for (k in keys) {
        X[, k] <- if (is.null(comps[[k]])) sum(ctx$w * ctx$designs[[d]]$X[, k]) / ctx$W else te_col_value(comps[[k]], st)
      }
      return(X)
    }
    X <- ctx$designs[[d]]$X
    if (length(st$changed) == 0) return(X)
    for (k in keys) if (any(ctx$vars[[d]][[k]] %in% st$changed)) X[, k] <- te_col_value(comps[[k]], st)
    X
  })
  names(out) <- names(ctx$designs)
  out
}

# The derivative rows D_v of every design (NULL for a design where no
# identified column contains v)
te_deriv <- function(ctx, st, v) {
  out <- lapply(names(ctx$designs), function(d) {
    keys <- ctx$designs[[d]]$keys
    comps <- ctx$comps[[d]]
    on <- keys[vapply(keys, function(k) any(comps[[k]]$form == "value" & comps[[k]]$var == v), TRUE)]
    if (length(on) == 0) return(NULL)
    D <- matrix(0, st$n, length(keys), dimnames = list(NULL, keys))
    for (k in on) D[, k] <- te_col_deriv(comps[[k]], st, v)
    D
  })
  names(out) <- names(ctx$designs)
  out
}

# Whether covariate v enters any identified column
te_has_cov <- function(ctx, v) {
  any(vapply(names(ctx$designs), function(d) {
    keys <- ctx$designs[[d]]$keys
    any(vapply(keys, function(k) any(ctx$comps[[d]][[k]]$form == "value" & ctx$comps[[d]][[k]]$var == v), TRUE))
  }, TRUE))
}

# The identification rule: FALSE when a column that st recomputes and that
# is not identified has a nonzero value in any row
te_identified <- function(ctx, st) {
  if (length(st$changed) == 0) return(TRUE)
  for (d in names(ctx$designs)) {
    for (k in ctx$nonid[[d]]) {
      if (!any(ctx$vars[[d]][[k]] %in% st$changed)) next
      if (any(te_col_value(ctx$comps[[d]][[k]], st) != 0)) return(FALSE)
    }
  }
  TRUE
}

# --------------------------------------------------------------- items

te_blank <- function(model) list(est = rep(NA_real_, model$S), J = NULL, ok = FALSE)

te_weights <- function(ctx, st) if (st$means) 1 else ctx$w

te_item_cov <- function(ctx, model, st, v) {
  # a covariate absorbed by the panel's transformation (its main effect
  # omitted as time-invariant): its own effect is not identified
  if (v %in% ctx$absorbed || !te_identified(ctx, st)) return(te_blank(model))
  r <- model$slope(te_design(ctx, st), te_deriv(ctx, st, v), te_weights(ctx, st), st)
  r$ok <- TRUE
  r
}

te_item_dc <- function(ctx, model, st, f, l, ref) {
  s1 <- te_set(st, f, l)
  s0 <- te_set(st, f, ref)
  if (!te_identified(ctx, s1) || !te_identified(ctx, s0)) return(te_blank(model))
  w <- te_weights(ctx, st)
  a <- model$pred(te_design(ctx, s1), w, s1)
  b <- model$pred(te_design(ctx, s0), w, s0)
  list(est = a$est - b$est, J = a$J - b$J, ok = TRUE)
}

te_item_pm <- function(ctx, model, st, f, l) {
  s1 <- te_set(st, f, l)
  if (!te_identified(ctx, s1)) return(te_blank(model))
  r <- model$pred(te_design(ctx, s1), te_weights(ctx, st), s1)
  r$ok <- TRUE
  r
}

te_item_diff <- function(a, b, model) {
  if (!a$ok || !b$ok) return(te_blank(model))
  list(est = a$est - b$est, J = a$J - b$J, ok = TRUE)
}

# ---------------------------------------------------------- the factors

# Each factor's levels present in the rows used, and its reference
te_factor_info <- function(ctx, factors, reference_levels) {
  out <- lapply(factors, function(f) {
    present <- levels(droplevels(ctx$xfac[[f]]))
    list(present = present, ref = reference_levels[[f]])
  })
  names(out) <- factors
  out
}

# Whether a factor level's own main-effect column exists in a design's
# record but is identified in none (collinear, or any other omission): its
# effect then keeps that column's row and reason, as in 1.0.0
te_level_main_omitted <- function(ctx, f, l) {
  key <- term_key_fac(f, l)
  ds <- names(ctx$designs)
  has <- vapply(ds, function(d) key %in% names(ctx$comps[[d]]), TRUE)
  idf <- vapply(ds, function(d) key %in% ctx$designs[[d]]$keys, TRUE)
  any(has) && !any(idf)
}

# ----------------------------------------------- AME, MEM and the margins

# The items of the AME (st the data) or the MEM (st the means row), one per
# covariate of the model that enters an identified column and one per
# non-reference level present of each factor of the model: a list of items
# named by key (term_key_cov(), term_key_fac())
te_effect_items <- function(ctx, model, st, covs, finfo) {
  items <- list()
  for (v in covs) {
    if (!te_has_cov(ctx, v)) next
    items[[term_key_cov(v)]] <- te_item_cov(ctx, model, st, v)
  }
  for (f in names(finfo)) {
    fi <- finfo[[f]]
    for (l in setdiff(fi$present, fi$ref)) {
      if (te_level_main_omitted(ctx, f, l)) next
      items[[term_key_fac(f, l)]] <- te_item_dc(ctx, model, st, f, l, fi$ref)
    }
  }
  items
}

# The predictive margins: every level present of every factor of the model
te_pm_items <- function(ctx, model, st, finfo) {
  items <- list()
  for (f in names(finfo)) {
    fi <- finfo[[f]]
    for (l in fi$present) {
      if (!identical(l, fi$ref) && te_level_main_omitted(ctx, f, l)) next
      items[[term_key_fac(f, l)]] <- te_item_pm(ctx, model, st, f, l)
    }
  }
  items
}

# The items of one scale as 1.0.0's list(est, J, keys), the blank ones left
# out; blank lists their keys
te_items_scale <- function(items, s = 1, K = NULL) {
  ok <- vapply(items, function(it) it$ok, TRUE)
  nm <- if (length(items)) names(items) else character(0)
  keys <- nm[ok]
  est <- vapply(items[ok], function(it) it$est[s], 0)
  J <- if (any(ok)) do.call(rbind, lapply(items[ok], function(it) it$J[s, , drop = FALSE])) else matrix(0, 0, K)
  rownames(J) <- NULL
  list(est = stats::setNames(est, keys), J = J, keys = keys, blank = nm[!ok])
}

# The rows of the AME and MEM tables (Section 3.2: one row per base
# variable). Without declared terms or transformations they are 1.0.0's: the
# coefficient rows without the intercept, with their reasons. With them: each
# covariate of the model (key term_key_cov(), label its name), then each
# factor's levels after its first, a level's reason that of its main-effect
# row when it has one, otherwise reference, perfect or absent from the rows
# used
te_effect_rows <- function(terms, record, covs, factors, factor_levels, present, reference_levels, perfect = list()) {
  cols <- c("key", "label", "type", "variable", "level", "omit_reason")
  if (!te_has_terms(record)) return(terms[terms$type != "intercept", cols])
  rows <- list()
  for (v in covs) {
    tr <- if (v %in% names(record$transforms)) record$transforms[[v]] else "none"
    r <- terms$omit_reason[terms$key == terms_cov_key(v, tr)]
    rows[[length(rows) + 1]] <- data.frame(key = term_key_cov(v), label = v, type = "covariate", variable = v,
                                           level = NA_character_, omit_reason = if (length(r)) r else NA_character_,
                                           stringsAsFactors = FALSE)
  }
  for (f in factors) {
    for (l in factor_levels[[f]][-1]) {
      k <- term_key_fac(f, l)
      r <- terms$omit_reason[terms$key == k]
      if (length(r) == 0) {
        r <- if (identical(l, reference_levels[[f]])) "reference" else if (l %in% present[[f]]) NA_character_ else
          if (l %in% perfect[[f]]) "perfect" else "absent"
      }
      rows[[length(rows) + 1]] <- data.frame(key = k, label = paste0(f, ": ", l), type = "factor", variable = f,
                                             level = l, omit_reason = r, stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# The predictive-margins rows: every level of every factor of the model, the
# reference included (1.0.0's binreg_level_rows() for a factor with main
# effects; for a factor in products only, a level present has no reason)
te_level_rows <- function(factors, factor_levels, terms, reference_levels, perfect, id_keys, present) {
  rows <- list()
  for (v in factors) {
    for (lev in factor_levels[[v]]) {
      key <- term_key_fac(v, lev)
      reason <- if (identical(lev, reference_levels[[v]]) || key %in% id_keys) NA_character_ else
        if (lev %in% perfect[[v]]) "perfect" else if (!(key %in% terms$key) && lev %in% present[[v]]) NA_character_ else {
          r <- terms$omit_reason[terms$key == key]
          if (length(r) == 1 && !is.na(r) && r != "reference") r else "absent"
        }
      rows[[length(rows) + 1]] <- data.frame(key = key, label = paste0(v, ": ", lev), type = "factor",
                                             variable = v, level = lev, omit_reason = reason,
                                             stringsAsFactors = FALSE)
    }
  }
  if (length(rows) == 0) {
    return(data.frame(key = character(0), label = character(0), type = character(0), variable = character(0),
                      level = character(0), omit_reason = character(0), stringsAsFactors = FALSE))
  }
  do.call(rbind, rows)
}

# A filled table's blank items: omitted, with effect_not_identified
te_mark_blank <- function(tab, blank, by = "key") {
  i <- tab[[by]] %in% blank
  tab$omitted[i] <- TRUE
  tab$omit_reason[i] <- "effect_not_identified"
  tab
}

# ---------------------------------------------------- delta-method tables

# A standard error that is zero to numerical precision (MODULE_1_5_0_SPEC.md
# Section 3): the variance J V J' of a row is no larger than the rounding
# error of its computation, bounded by p eps (|J| sigma)^2 with sigma the
# square roots of V's diagonal and p its order, so its square root is not
# distinguishable from 0. Rows with J = 0 (a difference that is exactly 0)
# are left as they are. TRUE where the test should not be computed
se_zero_numerical <- function(J, V, v) {
  if (length(v) == 0) return(logical(0))
  s <- sqrt(pmax(diag(V), 0))
  a <- drop(abs(J) %*% s)
  out <- !is.na(v) & is.finite(a) & a > 0 & v <= ncol(V) * .Machine$double.eps * a^2
  out[is.na(out)] <- FALSE
  out
}

# A table of estimates with Jacobian J against V: stat is z (df NULL) or t
# on df; ids name the rows; a standard error that is zero to numerical
# precision leaves its stat and p blank (se_zero_numerical())
te_delta <- function(est, J, V, crit, df = NULL) {
  Vm <- J %*% V %*% t(J)
  se <- sqrt(pmax(diag(Vm), 0))
  stat <- est / se
  stat[se_zero_numerical(J, V, diag(Vm))] <- NA_real_
  p <- if (is.null(df)) 2 * stats::pnorm(-abs(stat)) else 2 * stats::pt(-abs(stat), df)
  dimnames(Vm) <- list(names(est), names(est))
  list(table = data.frame(id = names(est), estimate = unname(est), se = unname(se), stat = unname(stat),
                          p = unname(p), lower = unname(est - crit * se), upper = unname(est + crit * se),
                          stringsAsFactors = FALSE),
       vcov = Vm)
}

# A block of items (a list, each with est over the scales and J), with row
# descriptions `rows` (a data frame with one row per item, in the items'
# order): one table with a row per item and scale (column eq), blank rows
# with omitted TRUE and the reason, and the variance of each scale's
# identified items
te_block_table <- function(items, rows, V, crit, df = NULL, scales = "", reason = "effect_not_identified") {
  rows$id <- names(items)
  tabs <- list()
  vc <- list()
  for (s in seq_along(scales)) {
    sc <- te_items_scale(items, s, ncol(V))
    t <- if (length(sc$keys)) te_delta(sc$est, sc$J, V, crit, df) else NULL
    out <- rows
    out$eq <- scales[s]
    m <- if (is.null(t)) rep(NA_integer_, nrow(out)) else match(out$id, t$table$id)
    for (col in c("estimate", "se", "stat", "p", "lower", "upper")) {
      out[[col]] <- if (is.null(t)) rep(NA_real_, nrow(out)) else t$table[[col]][m]
    }
    out$omitted <- is.na(m)
    out$omit_reason <- ifelse(is.na(m), reason, NA_character_)
    tabs[[s]] <- out
    vc[[scales[s]]] <- if (is.null(t)) matrix(numeric(0), 0, 0) else t$vcov
  }
  tab <- do.call(rbind, tabs)
  rownames(tab) <- NULL
  list(table = tab, vcov = vc)
}

# ------------------------------------------------- conditional effects

# The moderator values of Section 3.6. Returns list(values, labels, notes):
# a factor's levels present; a covariate's user values, or its two values,
# or its weighted mean and one n/(n - 1) weighted SD either side; a value
# not above 0 of a log moderator left out (moderator_value_dropped), and
# user values outside the observed range noted (moderator_extrapolates)
te_moderator_values <- function(ctx, u, values, finfo, transform = "none") {
  notes <- list()
  if (u %in% names(ctx$xfac)) {
    # a factor always uses its levels: values given for it are ignored, with a
    # Notice (D3f-S1-04; 1.4.1 rejected them)
    if (length(values) > 0) notes[[length(notes) + 1]] <- rm_note("moderator_values_ignored", variable = u)
    return(list(values = finfo[[u]]$present, notes = notes, factor = TRUE))
  }
  x <- ctx$xcov[[u]]
  w <- ctx$w
  user <- length(values) > 0
  if (user) {
    if (!is.numeric(values) || anyNA(values) || any(!is.finite(values))) rm_reject("bad_argument", argument = "cme")
    vals <- as.numeric(values)
    out <- vals[vals < min(x) | vals > max(x)]
    if (length(out) > 0) notes[[length(notes) + 1]] <- rm_note("moderator_extrapolates", variable = u, values = out,
                                                              min = min(x), max = max(x))
  } else {
    ux <- sort(unique(x))
    if (length(ux) <= 2) {
      vals <- ux
    } else {
      n <- length(x)
      W <- sum(w)
      m <- sum(w * x) / W
      s <- sqrt(n / (n - 1) * sum(w * (x - m)^2) / W)
      vals <- c(m - s, m, m + s)
    }
  }
  if (transform == "log" && any(vals <= 0)) {
    notes[[length(notes) + 1]] <- rm_note("moderator_value_dropped", variable = u, values = vals[vals <= 0], user = user)
    vals <- vals[vals > 0]
  }
  list(values = vals, notes = notes, factor = FALSE)
}

# One conditional-effects specification: focal, moderator, user values.
# Returns NULL with the note cme_unused when the variables are not two
# different variables of the model; otherwise list(items, rows, diff_items,
# diff_rows, notes)
te_cme <- function(ctx, model, spec, covs, finfo, transforms) {
  focal <- spec$focal
  mod <- spec$moderator
  vars <- c(covs, names(finfo))
  if (is.null(focal) || is.null(mod) || length(focal) != 1 || length(mod) != 1 || !(focal %in% vars) ||
      !(mod %in% vars) || focal == mod) {
    return(list(notes = list(rm_note("cme_unused", focal = focal, moderator = mod))))
  }
  tr <- if (mod %in% names(transforms)) transforms[[mod]] else "none"
  mv <- te_moderator_values(ctx, mod, spec$values, finfo, tr)
  st <- te_state_data(ctx)
  items <- list()
  rows <- list()
  focal_items <- function(sj) {
    if (focal %in% covs) {
      out <- list(if (te_has_cov(ctx, focal)) te_item_cov(ctx, model, sj, focal) else te_blank(model))
      names(out) <- term_key_cov(focal)
      return(out)
    }
    fi <- finfo[[focal]]
    levs <- setdiff(fi$present, fi$ref)
    out <- lapply(levs, function(l) {
      if (te_level_main_omitted(ctx, focal, l)) te_blank(model) else te_item_dc(ctx, model, sj, focal, l, fi$ref)
    })
    names(out) <- vapply(levs, function(l) term_key_fac(focal, l), "")
    out
  }
  by_at <- list()
  for (j in seq_along(mv$values)) {
    sj <- te_set(st, mod, mv$values[j])
    fi <- focal_items(sj)
    by_at[[j]] <- fi
    for (k in names(fi)) {
      items[[paste0(k, "|", j)]] <- fi[[k]]
      rows[[length(rows) + 1]] <- data.frame(focal = focal, moderator = mod, key = k, at = j,
                                             at_value = if (mv$factor) NA_real_ else mv$values[j],
                                             at_level = if (mv$factor) mv$values[j] else NA_character_,
                                             stringsAsFactors = FALSE)
    }
  }
  ditems <- list()
  drows <- list()
  for (j in seq_along(mv$values)[-1]) {
    for (k in names(by_at[[j]])) {
      ditems[[paste0(k, "|", j, "vs1")]] <- te_item_diff(by_at[[j]][[k]], by_at[[1]][[k]], model)
      drows[[length(drows) + 1]] <- data.frame(focal = focal, moderator = mod, key = k, at = j, vs = 1L,
                                               at_value = if (mv$factor) NA_real_ else mv$values[j],
                                               at_level = if (mv$factor) mv$values[j] else NA_character_,
                                               vs_value = if (mv$factor) NA_real_ else mv$values[1],
                                               vs_level = if (mv$factor) mv$values[1] else NA_character_,
                                               stringsAsFactors = FALSE)
    }
  }
  bind <- function(x) if (length(x)) do.call(rbind, x) else NULL
  list(items = items, rows = bind(rows), diff_items = ditems, diff_rows = bind(drows), notes = mv$notes)
}

# The conditional effects of one or more specifications (a list(focal,
# moderator, values), or a list of them), with the differences when diff is
# TRUE. Returns list(cme, cme_vcov, cme_diff, cme_diff_vcov, notes): tables
# with a column spec (the specification's number), the variances by spec
# and scale
te_cme_tables <- function(ctx, model, specs, covs, finfo, transforms, V, crit, df = NULL, scales = "", diff = FALSE) {
  # One specification is a list named focal, moderator, values; a list of
  # them has no names. A specification with neither variable chosen (the
  # checkbox ticked first in the panel) is still one specification, and gives
  # cme_unused (X8, D2)
  if (any(c("focal", "moderator", "values") %in% names(specs))) specs <- list(specs)
  notes <- list()
  tabs <- list(); vcs <- list(); dtabs <- list(); dvcs <- list()
  blank <- list()
  for (i in seq_along(specs)) {
    r <- te_cme(ctx, model, specs[[i]], covs, finfo, transforms)
    notes <- c(notes, r$notes)
    if (is.null(r$items)) next
    b <- te_block_table(r$items, r$rows, V, crit, df, scales)
    b$table$spec <- i
    tabs[[length(tabs) + 1]] <- b$table
    vcs[[as.character(i)]] <- b$vcov
    nb <- unique(b$table$id[b$table$omitted])
    if (length(nb)) blank[[length(blank) + 1]] <- rm_note("effect_not_identified", block = "cme", spec = i, items = nb)
    if (diff && length(r$diff_items)) {
      d <- te_block_table(r$diff_items, r$diff_rows, V, crit, df, scales)
      d$table$spec <- i
      dtabs[[length(dtabs) + 1]] <- d$table
      dvcs[[as.character(i)]] <- d$vcov
    }
  }
  bind <- function(x) if (length(x)) { y <- do.call(rbind, x); rownames(y) <- NULL; y } else NULL
  list(cme = bind(tabs), cme_vcov = vcs, cme_diff = if (diff) bind(dtabs) else NULL,
       cme_diff_vcov = if (diff) dvcs else NULL, notes = c(notes, blank))
}

# ------------------------------------------------------------ turning points

# The turning points of Section 3.8, from the record and the identified
# coefficients b (named by key) with variance V: one row per covariate that
# enters as t(x) and t(x)^2 and in no other term. Notes: turning_point_none
# (no such pair), turning_point_depends (x also in another term),
# turning_point_outside, turning_point_units_blank
te_turning_points <- function(record, b, V, crit, df = NULL, xcov) {
  notes <- list()
  terms <- record$terms
  sq <- which(terms$kind == "square")
  rows <- list()
  for (i in sq) {
    x <- terms$variables[[i]][1]
    others <- which(terms$kind == "product" & vapply(terms$variables, function(v) x %in% v, TRUE))
    if (length(others) > 0) {
      notes[[length(notes) + 1]] <- rm_note("turning_point_depends", variable = x, terms = terms$label[others],
                                            others = setdiff(unique(unlist(terms$variables[others])), x))
      next
    }
    tr <- record$transforms[[x]]
    k1 <- terms_cov_key(x, tr)
    k2 <- terms$key[i]
    if (!(k1 %in% names(b)) || !(k2 %in% names(b))) next
    b1 <- b[[k1]]
    b2 <- b[[k2]]
    tau <- -b1 / (2 * b2)
    g <- c(-1 / (2 * b2), b1 / (2 * b2^2))
    se <- sqrt(max(drop(t(g) %*% V[c(k1, k2), c(k1, k2)] %*% g), 0))
    stat <- tau / se
    p <- if (is.null(df)) 2 * stats::pnorm(-abs(stat)) else 2 * stats::pt(-abs(stat), df)
    tpx <- switch(tr, log = exp(tau), ihs = sinh(tau), NA_real_)
    tpx_se <- switch(tr, log = exp(tau) * se, ihs = cosh(tau) * se, NA_real_)
    if (tr != "none" && (!is.finite(tpx) || !is.finite(tpx_se))) {
      notes[[length(notes) + 1]] <- rm_note("turning_point_units_blank", variable = x, transform = tr, tau = tau)
      tpx <- NA_real_
      tpx_se <- NA_real_
    }
    rng <- range(te_tfun(xcov[[x]], tr))
    outside <- tau < rng[1] || tau > rng[2]
    if (outside) notes[[length(notes) + 1]] <- rm_note("turning_point_outside", variable = x, transform = tr, tau = tau,
                                                      min = rng[1], max = rng[2])
    rows[[length(rows) + 1]] <- data.frame(
      variable = x, key = k1, key_sq = k2, label = terms$label[i], transform = tr,
      kind = if (b2 < 0) "maximum" else "minimum", estimate = tau, se = se, stat = stat, p = p,
      lower = tau - crit * se, upper = tau + crit * se, tpx = tpx, tpx_se = tpx_se, outside = outside,
      stringsAsFactors = FALSE)
  }
  if (length(rows) == 0 && length(notes) == 0) notes[[1]] <- rm_note("turning_point_none")
  tab <- if (length(rows)) do.call(rbind, rows) else NULL
  if (!is.null(tab)) rownames(tab) <- NULL
  list(table = tab, notes = notes)
}

# ---------------------------------------------------------------- tests

# The columns of each term of the model (Section 3.9, table 1): a named
# list, term key -> its identified column keys
te_term_sets <- function(record, keys) {
  terms <- record$terms[record$terms$kind != "intercept", ]
  out <- lapply(terms$key, function(t) intersect(record$columns$key[record$columns$term == t], keys))
  names(out) <- terms$key
  out
}

# The columns of each variable with all its terms (table 2): every variable
# of the model, its main effect and every identified column whose record
# contains it (Section 3.9; a variable with only its main effect is tested on
# that alone, as pipeline 85's references do; X4 had kept only the variables
# of a declared term, corrected in X5)
te_var_sets <- function(record, keys, vars) {
  in_terms <- unique(unlist(record$terms$variables[record$terms$kind != "intercept"]))
  vars <- vars[vars %in% in_terms]
  comps <- record$components
  out <- lapply(vars, function(v) keys[vapply(keys, function(k) v %in% comps[[k]]$variable, TRUE)])
  names(out) <- vars
  out
}

# A test table: each set of parameter indices (in the fit's parameter
# vector theta) tested jointly. type "lr": 2 (ll - ll_r) on q df, ll_r from
# lr_refit(idx), which returns NULL when the restricted fit fails (the row is
# then blank, with term_test_unavailable; CLAUDE.md, standing rule 9). A
# rejection or an error inside the restricted fit counts as its failure too,
# so it blanks only that row (X7's auxiliary-fit audit, as 1.0.0's N3 for the
# Hausman test's fits; tests/testthat/test-terms-auxfit.R); "wald":
# chi2 on q df; "F": W/q on (q, df_r). A Wald test whose tested variance has
# rank below q is blank, with wald_rank. A set with no identified column has
# no row.
te_test_table <- function(sets, labels, theta, V, type = c("wald", "lr", "F"), lr_refit = NULL, ll = NA_real_,
                          df_r = NA_real_, block = "terms") {
  type <- match.arg(type)
  notes <- list()
  rows <- list()
  for (nm in names(sets)) {
    idx <- sets[[nm]]
    q <- length(idx)
    if (q == 0) next
    stat <- NA_real_
    p <- NA_real_
    reason <- NA_character_
    if (type == "lr") {
      llr <- tryCatch(lr_refit(idx), raidermetrics_reject = function(e) NULL, error = function(e) NULL)
      if (is.null(llr) || !is.finite(llr)) {
        reason <- "unavailable"
        notes[[length(notes) + 1]] <- rm_note("term_test_unavailable", block = block, term = nm, label = labels[[nm]])
      } else {
        stat <- 2 * (ll - llr)
        p <- stats::pchisq(stat, q, lower.tail = FALSE)
      }
    } else {
      Vr <- V[idx, idx, drop = FALSE]
      r <- vcov_rank(Vr)
      if (r < q) {
        reason <- "rank"
        notes[[length(notes) + 1]] <- rm_note("wald_rank", test = block, term = nm, rank = r, q = q)
      } else {
        W <- wald_quad(theta[idx], Vr)
        if (type == "F") {
          stat <- W / q
          p <- stats::pf(stat, q, df_r, lower.tail = FALSE)
        } else {
          stat <- W
          p <- stats::pchisq(W, q, lower.tail = FALSE)
        }
      }
    }
    rows[[length(rows) + 1]] <- data.frame(key = nm, label = labels[[nm]], stat = stat, df = q,
                                           df2 = if (type == "F") df_r else NA_real_, p = p,
                                           type = switch(type, lr = "LR", wald = "Wald", F = "F"),
                                           omit_reason = reason, stringsAsFactors = FALSE)
  }
  tab <- if (length(rows)) do.call(rbind, rows) else NULL
  if (!is.null(tab)) rownames(tab) <- NULL
  list(table = tab, notes = notes)
}

# The labels of the terms and variables
te_term_labels <- function(record) stats::setNames(as.list(record$terms$label), record$terms$key)

# --------------------------------------- several outcomes (ordered, mnreg)

# The context, the model's variables, factors and states, and the template
# rows of the AME and predictive-margins tables, for a fit with one design X
# (columns id_keys) built from `sample`
te_setup <- function(prep, terms, s, sample, data, perfect, id_keys, X, w) {
  record <- prep$record
  mv <- te_model_vars(record, s$covs, s$factors)
  factor_levels <- ols_factor_levels(data, s$factors)
  ctx <- te_context(list(x = list(record = record, keys = id_keys, X = X)), sample$xcov, sample$xfac, w,
                    nonid = list(x = te_nonid(terms)))
  finfo <- te_factor_info(ctx, mv$factors, prep$reference_levels)
  present <- lapply(finfo, function(fi) fi$present)
  list(record = record, mv = mv, ctx = ctx, finfo = finfo, present = present, st_data = te_state_data(ctx),
       st_means = te_state_means(ctx),
       slope_rows = te_effect_rows(terms, record, mv$covs, mv$factors, factor_levels, present, prep$reference_levels,
                                   perfect),
       pm_rows = te_level_rows(mv$factors, factor_levels, terms, prep$reference_levels, perfect, id_keys, present))
}

# Items over several outcomes as 1.0.0's list(est, J, keys): the items in
# order, each item's outcomes within it, the keys keyfun(outcome, item key);
# blank lists the blank items' keys
te_items_flat <- function(items, K, keyfun) {
  nm <- if (length(items)) names(items) else character(0)
  ok <- vapply(items, function(it) it$ok, TRUE)
  est <- numeric(0)
  rows <- list()
  keys <- character(0)
  for (k in nm[ok]) {
    it <- items[[k]]
    for (s in seq_along(it$est)) {
      est <- c(est, it$est[s])
      rows[[length(rows) + 1]] <- it$J[s, ]
      keys <- c(keys, keyfun(s, k))
    }
  }
  J <- if (length(rows)) do.call(rbind, rows) else matrix(0, 0, K)
  list(est = stats::setNames(est, keys), J = J, keys = keys, blank = nm[!ok])
}

# ----------------------------------------- one design, one set of tables

# The effects of a fit with one design (binary, fractional, count, Tobit
# family, linear, panel), through the record: the AME and MEM items and
# tables (one row per base variable with terms), the point of the MEM, the
# predictive margins, and, when asked for in opts, the conditional effects,
# turning points and tests of model terms (te_extras()). sample is the
# sample the design was built from (its xcov, xfac), perfect the levels
# removed before; model gives the prediction (model$S scales, model$scales
# their names); crit and df the statistic's critical value and df (NULL: z).
# ratio: the fit has a ratio table (the ratio_product footnote). Returns,
# for one scale (s, default 1), the tables' parts as 1.0.0's code builds
# them: slope_rows, ame, ame_t, mem, mem_t, mem_at, pm, pm_t, pm_rows; for
# every scale, items (ame, mem, pm items); extra and notes.
te_single_effects <- function(prep, terms, s, sample, data, perfect, id_keys, X1, b, V, w, model, crit, opts,
                              test_type = "wald", lr_refit = NULL, ll = NA_real_, ratio = FALSE, df = NULL,
                              df_r = NA_real_, delta = binreg_delta_table, pm = TRUE, absorbed = character(0)) {
  record <- prep$record
  mv <- te_model_vars(record, s$covs, s$factors)
  factor_levels <- ols_factor_levels(data, s$factors)
  ctx <- te_context(list(x = list(record = record, keys = id_keys, X = X1)), sample$xcov, sample$xfac, w,
                    nonid = list(x = te_nonid(terms)))
  ctx$absorbed <- absorbed
  finfo <- te_factor_info(ctx, mv$factors, prep$reference_levels)
  present <- lapply(finfo, function(fi) fi$present)
  st_data <- te_state_data(ctx)
  st_means <- te_state_means(ctx)
  out <- list(notes = list(), ctx = ctx, finfo = finfo, mv = mv)
  out$slope_rows <- te_effect_rows(terms, record, mv$covs, mv$factors, factor_levels, present, prep$reference_levels,
                                   perfect)
  out$items <- list(ame = te_effect_items(ctx, model, st_data, mv$covs, finfo),
                    mem = te_effect_items(ctx, model, st_means, mv$covs, finfo),
                    pm = if (pm) te_pm_items(ctx, model, st_data, finfo) else list())
  K <- ncol(V)
  out$ame <- te_items_scale(out$items$ame, 1, K)
  out$ame_t <- delta(out$ame$est, out$ame$J, V, crit)
  out$mem_at <- te_design(ctx, st_means)$x[1, ]
  out$mem <- te_items_scale(out$items$mem, 1, K)
  out$mem_t <- delta(out$mem$est, out$mem$J, V, crit)
  out$pm <- te_items_scale(out$items$pm, 1, K)
  out$pm_t <- delta(out$pm$est, out$pm$J, V, crit)
  out$pm_rows <- te_level_rows(mv$factors, factor_levels, terms, prep$reference_levels, perfect, id_keys, present)
  for (blk in list(list("ame", out$ame$blank), list("mem", out$mem$blank), list("pred_margins", out$pm$blank))) {
    if (length(blk[[2]])) out$notes[[length(out$notes) + 1]] <- rm_note("effect_not_identified", block = blk[[1]], items = blk[[2]])
  }
  ex <- te_extras(ctx, model, record, opts, mv$covs, mv$factors, finfo, b, V, crit, df, model$scales,
                  test_type = test_type, lr_refit = lr_refit, ll = ll, df_r = df_r)
  out$extra <- ex$extra
  out$notes <- c(out$notes, ex$notes)
  if (te_has_terms(record)) out$extra$mem_means <- te_mem_means(ctx, mv$covs, mv$factors)
  if (ratio && te_has_products(record)) out$notes[[length(out$notes) + 1]] <- rm_note("ratio_product")
  out
}

# ------------------------------------------------------ the extra tables

# The conditional effects, turning points and tests of model terms
# (Sections 3.6 to 3.9), each only when its option is on (opts: cme,
# cmeDiff, turningPoints, termTests, varTests). theta and V: the fit's
# parameters and their variance; key_index(keys) maps design keys to the
# indices of theta (every equation where they enter); tp_b, tp_V: the
# coefficients (named by key) and variance of the design holding the
# squares; monotone FALSE gives turning_point_not_monotone in place of the
# table (ordered and multinomial models, decision 10); test_type "lr" (with
# lr_refit and ll), "wald" or "F" (with df_r); var_index(v) overrides a
# variable's indices (zero inflation: both equations). Returns list(extra,
# notes).
te_extras <- function(ctx, model, record, opts, covs, factors, finfo, theta, V, crit, df = NULL, scales = "",
                      key_index = function(keys) match(keys, names(theta)), tp_b = theta, tp_V = V, monotone = TRUE,
                      analysis = "", test_type = "wald", lr_refit = NULL, ll = NA_real_, df_r = NA_real_,
                      var_index = NULL, design = names(ctx$designs)[1]) {
  extra <- list()
  notes <- list()
  if (!is.null(opts$cme)) {
    ct <- te_cme_tables(ctx, model, opts$cme, covs, finfo, record$transforms, V, crit, df, scales, isTRUE(opts$cmeDiff))
    # the elements together or not at all ($ matches names partially)
    if (!is.null(ct$cme)) {
      extra$cme <- ct$cme
      extra$cme_vcov <- ct$cme_vcov
    }
    if (isTRUE(opts$cmeDiff) && !is.null(ct$cme_diff)) {
      extra$cme_diff <- ct$cme_diff
      extra$cme_diff_vcov <- ct$cme_diff_vcov
    }
    notes <- c(notes, ct$notes)
  }
  if (isTRUE(opts$turningPoints)) {
    if (!monotone) {
      notes[[length(notes) + 1]] <- rm_note("turning_point_not_monotone", analysis = analysis)
    } else {
      tp <- te_turning_points(record, tp_b, tp_V, crit, df, ctx$xcov)
      extra$turning_points <- tp$table
      notes <- c(notes, tp$notes)
    }
  }
  keys <- ctx$designs[[design]]$keys
  if (isTRUE(opts$termTests)) {
    sets <- lapply(te_term_sets(record, keys), key_index)
    tt <- te_test_table(sets, te_term_labels(record), theta, V, test_type, lr_refit, ll, df_r, block = "terms")
    extra$term_tests <- tt$table
    notes <- c(notes, tt$notes)
  }
  if (isTRUE(opts$varTests)) {
    vs <- te_var_sets(record, keys, c(covs, factors))
    sets <- lapply(names(vs), function(v) if (is.null(var_index)) key_index(vs[[v]]) else var_index(v, vs[[v]]))
    names(sets) <- names(vs)
    vt <- te_test_table(sets, stats::setNames(as.list(names(vs)), names(vs)), theta, V, test_type, lr_refit, ll, df_r,
                        block = "variables")
    extra$var_tests <- vt$table
    notes <- c(notes, vt$notes)
  }
  list(extra = extra, notes = notes)
}

# ------------------------------------------------------------- arguments

# The new arguments of every *_fit() (INTERACTIONS_SPEC.md, Section 6.1),
# checked once: modelTerms and transforms by the engine; cme a list(focal,
# moderator, values) or a list of them; the flags TRUE or FALSE
te_check_args <- function(cme, cmeDiff, turningPoints, termTests, varTests) {
  flag <- function(x) is.logical(x) && length(x) == 1 && !is.na(x)
  if (!flag(cmeDiff)) rm_reject("bad_argument", argument = "cmeDiff")
  if (!flag(turningPoints)) rm_reject("bad_argument", argument = "turningPoints")
  if (!flag(termTests)) rm_reject("bad_argument", argument = "termTests")
  if (!flag(varTests)) rm_reject("bad_argument", argument = "varTests")
  if (!is.null(cme) && !is.list(cme)) rm_reject("bad_argument", argument = "cme")
  invisible(TRUE)
}

# Whether the model has a product or square column (the ratio_product
# footnote, Section 3.9)
te_has_products <- function(record) any(record$columns$kind %in% c("product", "square"))

# Whether the model has declared terms or transformations
te_has_terms <- function(record) {
  any(record$terms$kind %in% c("product", "square")) || any(record$transforms != "none")
}

# The base variables' means and every factor level's proportion, the point
# of the marginal effects at the means (Section 3.4): a named vector, the
# covariates by name, the levels by term_key_fac()
te_mem_means <- function(ctx, covs, factors) {
  sm <- te_state_means(ctx)
  out <- unlist(lapply(covs, function(v) stats::setNames(sm$cov[[v]], v)))
  for (f in factors) out <- c(out, stats::setNames(sm$fac[[f]], vapply(names(sm$fac[[f]]), function(l) term_key_fac(f, l), "")))
  out
}
