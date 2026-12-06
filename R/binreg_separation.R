# binreg_separation.R
#
# The outcome and the identification checks of binreg_fit() (LOGIT_SPEC.md,
# Section 1, Outcome and Data handling), in the order binreg_fit() applies
# them: the outcome's coding, the factor levels that predict the outcome
# perfectly, separation by a single covariate, and, after Newton-Raphson,
# separation by a combination of covariates. Base R only.

# The outcome as 0/1 among the rows used. Numeric (or logical) outcomes must
# hold only 0 and 1, and 1 is the event unless eventLevel is "0". A factor
# must have exactly two levels among the rows used; the event is eventLevel
# (a level of the factor) or, when it is NULL, the default of
# binreg_default_event(). Returns y and the event (level, the non-event
# level, the coding, and whether the level is the default).
binreg_outcome <- function(y, dep, eventLevel = NULL) {
  if (!is.null(eventLevel) && (length(eventLevel) != 1 || is.na(eventLevel))) {
    rm_reject("bad_argument", argument = "eventLevel")
  }
  if (is.logical(y)) y <- as.numeric(y)
  if (is.factor(y)) {
    all_levels <- levels(y)
    present <- levels(droplevels(y))
    if (length(present) > 2) rm_reject("dep_not_binary", variable = dep, levels = length(present))
    if (is.null(eventLevel)) {
      event <- binreg_default_event(present)
    } else {
      event <- as.character(eventLevel)
      if (!(event %in% all_levels)) rm_reject("event_level_not_found", variable = dep, level = event)
    }
    other <- setdiff(present, event)
    y01 <- as.numeric(as.character(y) == event)
    return(list(y = y01, event = list(level = event, other = if (length(other)) other[1] else NA_character_,
                                      coding = "factor", default = is.null(eventLevel))))
  }
  if (!is.numeric(y)) rm_reject("dep_not_binary", variable = dep, levels = NA_integer_)
  if (any(!is.finite(y)) || any(!(y %in% c(0, 1)))) {
    rm_reject("dep_not_binary", variable = dep, levels = length(unique(y)))
  }
  event <- if (is.null(eventLevel)) "1" else as.character(eventLevel)
  if (!(event %in% c("0", "1"))) rm_reject("event_level_not_found", variable = dep, level = event)
  y01 <- if (event == "1") as.numeric(y) else 1 - as.numeric(y)
  list(y = y01, event = list(level = event, other = if (event == "1") "0" else "1", coding = "numeric",
                            default = is.null(eventLevel)))
}

# The default event of a factor outcome follows R (CONVENTIONS 4): when both
# levels are numbers, the larger value, which is the last level in value
# order (as factor() sorts numeric codes, whatever order jamovi lists them
# in); otherwise the second level as listed.
binreg_default_event <- function(present) {
  values <- suppressWarnings(as.numeric(present))
  if (length(present) == 2 && !anyNA(values)) return(present[which.max(values)])
  present[length(present)]
}

# Drop, until none is left, each factor level present whose rows all have
# the same outcome, with a level_predicts_perfectly note. Factors are taken
# in model order and levels in level order, and the scan restarts after each
# drop, since dropping rows can create a new case. A level that is the
# reference is treated like any other: the next level present then becomes
# the reference (LOGIT_SPEC.md, Section 1). Returns the reduced sample, the
# dropped levels by factor, and the number of rows dropped.
binreg_perfect_levels <- function(s, dep) {
  perfect <- list()
  n_perfect <- 0L
  repeat {
    found <- FALSE
    for (v in s$factors) {
      f <- s$xfac[[v]]
      present <- levels(droplevels(f))
      if (length(present) < 2) next
      for (lev in present) {
        yl <- s$y[f == lev]
        if (all(yl == yl[1])) {
          s$notes[[length(s$notes) + 1]] <- rm_note("level_predicts_perfectly", factor = v, level = lev,
                                                    outcome = yl[1], n = length(yl))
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
    if (all(s$y == s$y[1])) rm_reject("dep_constant", variable = dep)
  }
  list(s = s, perfect = perfect, n_perfect = n_perfect)
}

# Separation by one numeric covariate (LOGIT_SPEC.md, Section 1). With
# a = max(x | y = 0) and b = min(x | y = 1) (and the mirror pair), a < b is
# complete separation and a = b quasi-complete separation at that value. A
# covariate with a single value is skipped here: it is collinear with the
# intercept and omitted later.
binreg_covariate_separation <- function(y, X, covs) {
  for (v in covs) {
    x <- X[, term_key_cov(v)]
    if (length(unique(x)) < 2) next
    x0 <- x[y == 0]
    x1 <- x[y == 1]
    for (dir in c("above", "below")) {
      a <- if (dir == "above") max(x0) else min(x0)
      b <- if (dir == "above") min(x1) else max(x1)
      if ((dir == "above" && a < b) || (dir == "below" && a > b)) {
        rm_reject("separation_complete", variable = v, direction = dir, value = a)
      }
      if (a == b) rm_reject("separation_quasi", variable = v, direction = dir, value = a)
    }
  }
  invisible(NULL)
}

# The separation_combination trigger (LOGIT_SPEC.md, Section 1), evaluated on
# the result of binreg_newton() however it stopped, by ml_combination_check()
# (ml_common.R), with the boundary measure min(log F, log(1 - F)): a row is at
# the boundary when its fitted probability is numerically 0 or 1. Returns
# whether to reject, the parts of the rule, and the margins to each
# threshold, for the calibration report.
binreg_combination_check <- function(nr, X, y, w, link) {
  ml_combination_check(nr$beta, nr$d, nr$ll, nr$kappas, nr$status,
                       function(b) binreg_loglik(b, X, y, w, link), nr$terms$log_min)
}
