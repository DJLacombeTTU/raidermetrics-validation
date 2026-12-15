# ordreg_outcome.R
#
# The outcome and the identification checks of ordreg_fit() (ORDINAL_SPEC.md,
# Section 1, Outcome and Data handling), in the order ordreg_fit() applies
# them: the outcome's categories and their count, the factor levels whose
# rows all lie in the lowest or the highest category, and the covariates
# that order every category. Separation by a combination of predictors is
# checked after Newton-Raphson (ml_combination_check()). Base R only.

# The categories of the outcome among the rows used, and each row's category
# index 1 .. J. A numeric (or logical) outcome takes its distinct values in
# ascending order, whatever their spacing or sign; a factor (an ordered factor
# included) takes its levels present, in the listed order. Rejected: a
# non-finite value, any other type, one category (dep_constant), two
# (dep_two_categories) and more than 100 (dep_too_many_categories). Returns y
# (the indices), the category labels, the number of categories J, and the
# factor levels with no rows (NULL for a numeric outcome).
ordreg_outcome <- function(y, dep) {
  if (is.logical(y)) y <- as.numeric(y)
  if (is.factor(y)) {
    all_levels <- levels(y)
    labels <- levels(droplevels(y))
    idx <- match(as.character(y), labels)
    empty <- setdiff(all_levels, labels)
  } else if (is.numeric(y)) {
    if (any(!is.finite(y))) rm_reject("non_finite", variable = dep)
    # a value within the tolerance of a whole number is that whole number,
    # not a category of its own (1.5.1, R/tolerance.R)
    y <- rm_snap_whole(as.numeric(y))
    values <- sort(unique(as.numeric(y)))
    labels <- as.character(values)
    idx <- match(as.numeric(y), values)
    empty <- NULL
  } else {
    rm_reject("dep_not_ordinal", variable = dep)
  }
  J <- length(labels)
  if (J == 1) rm_reject("dep_constant", variable = dep)
  if (J == 2) rm_reject("dep_two_categories", variable = dep)
  if (J > 100) rm_reject("dep_too_many_categories", variable = dep, k = J)
  list(y = idx, labels = labels, J = J, empty = empty)
}

# The threshold labels "1|2", ... from the category labels
ordreg_threshold_labels <- function(labels) {
  paste(labels[-length(labels)], labels[-1], sep = "|")
}

# Drop, until none is left, each factor level present whose rows all lie in
# the lowest or all in the highest category of the outcome, with a
# level_predicts_extreme note (side "lowest" or "highest", the category's
# label and the row count). Factors are taken in model order and levels in
# level order, and the scan restarts after each drop, since dropping rows can
# create a new case and can empty a category. The categories are recounted
# after each drop, so the outcome rules of ordreg_outcome() apply to the
# reduced sample. A level that is the reference is treated like any other:
# the next level present becomes the reference (as in the binary analysis).
# Returns the reduced sample, the dropped levels by factor, and the number of
# rows dropped.
ordreg_extreme_levels <- function(s, dep) {
  perfect <- list()
  n_perfect <- 0L
  dropped <- list()
  repeat {
    # Once levels are left out, too few categories is reported with them
    # (RELEASE_1_0_PLAN.md, R3, N5), as in the multinomial analysis
    oc <- tryCatch(ordreg_outcome(s$y, dep), raidermetrics_reject = function(e) {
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
        side <- if (all(yl == 1)) "lowest" else if (all(yl == oc$J)) "highest" else NA_character_
        if (!is.na(side)) {
          s$notes[[length(s$notes) + 1]] <- rm_note("level_predicts_extreme", factor = v, level = lev, side = side,
                                                    category = oc$labels[yl[1]], n = length(yl))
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

# Separation by one numeric covariate (ORDINAL_SPEC.md, Section 1, Data
# handling): with y the category index 1 .. J, the covariate orders every
# category when max(x | y = j) < min(x | y = j + 1) for every j
# (separation_complete), or the mirror. When every adjacent pair is ordered
# with at least one equality, max(x | y = j) = min(x | y = j + 1), it is
# separation_quasi, at the first tied value. A covariate that separates only
# some categories is not flagged here: it is finite, or left to the
# combination check. A covariate with a single value is skipped: it is
# collinear with the thresholds and omitted later.
ordreg_covariate_separation <- function(y, X, covs, J) {
  for (v in covs) {
    x <- X[, term_key_cov(v)]
    if (length(unique(x)) < 2) next
    hi <- vapply(seq_len(J), function(j) max(x[y == j]), 0)
    lo <- vapply(seq_len(J), function(j) min(x[y == j]), 0)
    for (dir in c("above", "below")) {
      a <- if (dir == "above") hi[-J] else -lo[-J]
      b <- if (dir == "above") lo[-1] else -hi[-1]
      if (all(a < b)) rm_reject("separation_complete", variable = v, direction = dir)
      if (all(a <= b)) {
        tie <- which(a == b)[1]
        rm_reject("separation_quasi", variable = v, direction = dir, value = if (dir == "above") a[tie] else -a[tie])
      }
    }
  }
  invisible(NULL)
}
