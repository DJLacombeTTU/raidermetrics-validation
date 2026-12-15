# mnreg_outcome.R
#
# The outcome, the base outcome and the pre-fit identification checks of
# mnreg_fit() (MULTINOMIAL_SPEC.md, Section 1, Outcome, The base outcome and
# Perfect prediction and nonexistence), in the order mnreg_fit() applies them:
# the outcome's categories and their count; the factor levels whose rows are
# all one outcome (omitted with their rows); the factor levels with an empty
# outcome cell (rejected, MD2); the covariates that split the outcomes into two
# groups. Separation by a combination of predictors is checked after
# Newton-Raphson (ml_combination_check() with C2c). Base R only.

# The categories of the outcome among the rows used, and each row's category
# index 1 .. J: a numeric (or logical) outcome takes its distinct values in
# ascending order, whatever their spacing or sign; a factor (an ordered factor
# included, treated as nominal) its levels present, in the listed order.
# Rejected: a non-finite value, any other type (dep_not_categorical), one
# category (dep_constant), two (dep_two_categories), more than 30
# (dep_too_many_categories, MD1). Returns y (the indices), the labels, J, and
# the factor levels with no rows (NULL for a numeric outcome).
mnreg_outcome <- function(y, dep) {
  if (is.logical(y)) y <- as.numeric(y)
  if (is.factor(y)) {
    all_levels <- levels(y)
    labels <- levels(droplevels(y))
    idx <- match(as.character(y), labels)
    empty <- setdiff(all_levels, labels)
  } else if (is.numeric(y)) {
    if (any(!is.finite(y))) rm_reject("non_finite", variable = dep)
    # as ordreg_outcome() (1.5.1, R/tolerance.R)
    y <- rm_snap_whole(as.numeric(y))
    values <- sort(unique(as.numeric(y)))
    labels <- as.character(values)
    idx <- match(as.numeric(y), values)
    empty <- NULL
  } else {
    rm_reject("dep_not_categorical", variable = dep)
  }
  J <- length(labels)
  if (J == 1) rm_reject("dep_constant", variable = dep)
  if (J == 2) rm_reject("dep_two_categories", variable = dep)
  if (J > 30) rm_reject("dep_too_many_categories", variable = dep, k = J)
  list(y = idx, labels = labels, J = J, empty = empty)
}

# The labels of an outcome's categories present: a factor's levels with rows,
# in their order; a numeric outcome's values, ascending
outcome_labels_present <- function(y) {
  if (is.factor(y)) levels(droplevels(y)) else as.character(sort(unique(rm_snap_whole(as.numeric(y)))))
}

# The base category's index: the first category present by default
# (decision 3), or the chosen one. A chosen base that is not a category of
# the outcome, or has no rows in the estimation sample, is rejected
# (base_level_not_found; absent = TRUE when it is a level of the factor
# without rows). The jamovi layer falls back to the default instead, with a
# Notice (M4).
mnreg_base <- function(baseLevel, outcome, y_raw, dep) {
  if (is.null(baseLevel)) return(1L)
  if (!is.character(baseLevel) && !is.numeric(baseLevel) || length(baseLevel) != 1 || is.na(baseLevel)) {
    rm_reject("bad_argument", argument = "baseLevel")
  }
  b <- match(as.character(baseLevel), outcome$labels)
  if (is.na(b)) {
    absent <- is.factor(y_raw) && as.character(baseLevel) %in% levels(y_raw)
    rm_reject("base_level_not_found", variable = dep, level = as.character(baseLevel), absent = absent)
  }
  b
}

# Drop, until none is left, each factor level present whose rows are all one
# outcome, with a level_predicts_outcome note (the factor, the level, the
# outcome's label and the row count; MD2). Factors are taken in model order
# and levels in level order, and the scan restarts after each drop, since
# dropping rows can create a new case and can empty a category. The
# categories are recounted after each drop, so the outcome rules apply to the
# reduced sample. A reference level is treated like any other: the next level
# present becomes the reference (as in the binary and ordered analyses).
mnreg_perfect_levels <- function(s, dep) {
  perfect <- list()
  n_perfect <- 0L
  dropped <- list()
  repeat {
    # Once levels are left out, too few categories is reported with them
    # (RELEASE_1_0_PLAN.md, R3, N5): the levels, and the categories left
    oc <- tryCatch(mnreg_outcome(s$y, dep), raidermetrics_reject = function(e) {
      if (length(dropped) > 0 && e$code %in% c("dep_constant", "dep_two_categories")) {
        rm_reject("dep_categories_after_levels", variable = dep, dropped = dropped, remaining = outcome_labels_present(s$y))
      }
      stop(e)
    })
    found <- FALSE
    for (v in s$factors) {
      f <- s$xfac[[v]]
      present <- levels(droplevels(f))
      if (length(present) < 2) next
      for (lev in present) {
        yl <- oc$y[f == lev]
        if (all(yl == yl[1])) {
          s$notes[[length(s$notes) + 1]] <- rm_note("level_predicts_outcome", factor = v, level = lev,
                                                    outcome = oc$labels[yl[1]], n = length(yl))
          dropped[[length(dropped) + 1]] <- list(factor = v, level = lev, category = oc$labels[yl[1]])
          perfect[[v]] <- c(perfect[[v]], lev)
          n_perfect <- n_perfect + length(yl)
          s <- prep_subset(s, f != lev)
          found <- TRUE
          break
        }
      }
      if (found) break
    }
    if (!found) break
  }
  list(s = s, perfect = perfect, n_perfect = n_perfect)
}

# A factor level present with rows in two or more outcomes but none in some
# outcome present: the MLE does not exist (an empty cell of the level-by-
# outcome table; MULTINOMIAL_SPEC.md, Section 1). Rejected with
# level_outcome_empty, listing every such (factor, level, outcomes) in model
# and level order (MD2). Factors with fewer than two levels present are
# skipped: their single column is collinear with the intercept.
mnreg_empty_cells <- function(s, y, labels) {
  cells <- list()
  for (v in s$factors) {
    f <- droplevels(s$xfac[[v]])
    if (nlevels(f) < 2) next
    tab <- table(f, factor(y, levels = seq_along(labels)))
    for (lev in rownames(tab)) {
      miss <- which(tab[lev, ] == 0)
      if (length(miss) > 0) {
        cells[[length(cells) + 1]] <- list(factor = v, level = lev, outcomes = labels[miss], n = sum(tab[lev, ]))
      }
    }
  }
  if (length(cells) > 0) rm_reject("level_outcome_empty", cells = cells)
  invisible(NULL)
}

# A covariate that splits the outcomes into two groups S and T with
# max(x | y in S) <= min(x | y in T) (MULTINOMIAL_SPEC.md, Section 1, "The
# single-column check"): a value t such that every outcome lies wholly at or
# below t or wholly at or above t, with both sides non-empty. Checking t at
# each outcome's minimum and maximum suffices. Complete when no outcome
# touches t from both sides and max(x | S) < min(x | T)
# (separation_split); quasi-complete otherwise (separation_split_quasi, with
# the value t). Outcomes with every row at t are put in the lower group. A
# covariate with a single value is skipped: it is collinear with the
# intercept and omitted later.
mnreg_covariate_split <- function(y, X, covs, labels) {
  J <- length(labels)
  for (v in covs) {
    key <- term_key_cov(v)
    if (!(key %in% colnames(X))) next
    x <- X[, key]
    if (length(unique(x)) < 2) next
    lo <- vapply(seq_len(J), function(j) min(x[y == j]), 0)
    hi <- vapply(seq_len(J), function(j) max(x[y == j]), 0)
    # Every candidate t is examined, so that a complete split is reported in
    # preference to a quasi-complete one
    quasi <- NULL
    for (t in sort(unique(c(lo, hi)))) {
      below <- hi <= t
      above <- lo >= t
      if (!all(below | above)) next
      lower <- below
      upper <- !below
      if (!any(lower) || !any(upper)) next
      if (max(hi[lower]) < min(lo[upper])) {
        rm_reject("separation_split", variable = v, lower = labels[lower], upper = labels[upper])
      }
      if (is.null(quasi)) quasi <- list(lower = labels[lower], upper = labels[upper], value = t)
    }
    if (!is.null(quasi)) {
      rm_reject("separation_split_quasi", variable = v, lower = quasi$lower, upper = quasi$upper, value = quasi$value)
    }
  }
  invisible(NULL)
}
