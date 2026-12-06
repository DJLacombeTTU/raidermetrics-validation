# ols_design.R
#
# Data preparation and the design matrix for ols_fit() and binreg_fit():
# variable checks, type conversion, listwise deletion, the probability-weight
# steps (PILOT_SPEC.md, Section 8), factor levels, term keys and labels, X,
# and the collinear columns.
# Base R only. X is built column by column, never from a formula, so variable
# names and factor labels may contain any characters.

# Term keys: unique character row keys for the coefficient table. The length
# prefix keeps factor keys unique whatever characters names and labels hold.
term_key_cov <- function(name) paste0("cov:", name)
term_key_fac <- function(name, level) paste0("fac:", nchar(name), ":", name, ":", level)

# Convert a factor variable: ordered factors become unordered with the same
# level order (so contrasts are treatment, not polynomial); anything else
# becomes a factor with R's default level order.
as_unordered_factor <- function(x) {
  if (is.factor(x)) factor(x, levels = levels(x), ordered = FALSE) else factor(x)
}

# The levels of each factor variable, from the column alone. Called by
# ols_prepare() on the full data and by the jamovi .init() on zero rows, so
# both see the same levels.
ols_factor_levels <- function(data, factors) {
  out <- lapply(factors, function(v) levels(as_unordered_factor(data[[v]])))
  names(out) <- factors
  out
}

# The coefficient-table rows: the intercept, each covariate, and each level
# of each factor after its first, in model order. Built from the variable
# names and factor levels alone, so ols_fit() and the jamovi .init() always
# produce the same keys and labels.
ols_terms <- function(covs, factors, factor_levels) {
  rows <- list(data.frame(
    key = "intercept", label = "Intercept", type = "intercept",
    variable = NA_character_, level = NA_character_
  ))
  for (v in covs) {
    rows[[length(rows) + 1]] <- data.frame(
      key = term_key_cov(v), label = v, type = "covariate",
      variable = v, level = NA_character_
    )
  }
  for (v in factors) {
    for (lev in factor_levels[[v]][-1]) {
      rows[[length(rows) + 1]] <- data.frame(
        key = term_key_fac(v, lev), label = paste0(v, ": ", lev), type = "factor",
        variable = v, level = lev
      )
    }
  }
  terms <- do.call(rbind, rows)
  rownames(terms) <- NULL
  terms
}

# The data preparation shared by ols_fit() and binreg_fit() (CONVENTIONS.md,
# Section 8), in two steps:
#   prep_sample()  argument checks, type conversion, listwise deletion and the
#                  probability-weight steps;
#   terms_design() factor levels, the reference levels and their notes, and X
#                  (R/terms_engine.R, the term engine; from 1.1.0, phase X3,
#                  in place of prep_design() below).
# ols_prepare() is the two in sequence, as before. binreg_fit() runs
# prep_sample() with dep_type = "raw" (the outcome is checked after listwise
# deletion), drops the rows of factor levels that predict the outcome
# perfectly with prep_subset(), and passes those levels to terms_design().
# Every analysis's estimator calls terms_design() the same way.
ols_prepare <- function(data, dep, covs, factors, cluster, clustered, weights = NULL, modelTerms = NULL,
                        transforms = NULL) {
  s <- prep_sample(data, dep, covs, factors, cluster, clustered, weights)
  out <- terms_design(s, data, list(), modelTerms, transforms)
  # the sample, for the effects machinery (R/terms_effects.R)
  out$sample <- s
  out
}

# dep_type "numeric": the dependent variable must be numeric and finite, and
# is converted with as.numeric(). "raw": it is passed through unchanged, and
# only missing values are removed.
prep_sample <- function(data, dep, covs, factors, cluster, clustered, weights = NULL,
                        dep_type = c("numeric", "raw")) {
  dep_type <- match.arg(dep_type)
  if (!is.data.frame(data)) rm_reject("bad_argument", argument = "data")
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  if (!is.character(dep) || length(dep) != 1 || is.na(dep)) rm_reject("bad_argument", argument = "dep")
  if (!is.character(covs) || anyNA(covs)) rm_reject("bad_argument", argument = "covs")
  if (!is.character(factors) || anyNA(factors)) rm_reject("bad_argument", argument = "factors")

  used <- c(dep, covs, factors)
  if (anyDuplicated(used)) rm_reject("variable_repeated", variables = unique(used[duplicated(used)]))

  if (clustered) {
    if (is.null(cluster) || length(cluster) == 0 || identical(cluster, "")) rm_reject("cluster_missing")
    if (!is.character(cluster) || length(cluster) != 1 || is.na(cluster)) rm_reject("bad_argument", argument = "cluster")
  }
  # The weight variable may also be a predictor, as Stata allows, so it is
  # not part of the variable_repeated check
  weighted <- !is.null(weights)
  if (weighted && (!is.character(weights) || length(weights) != 1 || is.na(weights) || weights == "")) {
    rm_reject("bad_argument", argument = "weights")
  }
  needed <- c(used, if (clustered) cluster, if (weighted) weights)
  absent <- setdiff(needed, names(data))
  if (length(absent) > 0) rm_reject("variable_not_found", variables = absent)

  # An infinite value is treated as missing (CONVENTIONS 4; 1.1.0,
  # INTERACTIONS_SPEC.md, Section 5.1): set to NA before listwise deletion,
  # with an INFO naming the variable and the number of rows. The non_finite
  # checks below remain for values this cannot reach (none expected)
  inf_notes <- list()
  for (v in unique(needed)) {
    x <- data[[v]]
    if (is.numeric(x) && any(is.infinite(x))) {
      bad <- is.infinite(x)
      x[bad] <- NA
      data[[v]] <- x
      inf_notes[[length(inf_notes) + 1]] <- rm_note("infinite_as_missing", variable = v, n = sum(bad))
    }
  }

  # Types, converted before listwise deletion
  y <- data[[dep]]
  if (dep_type == "numeric") {
    if (!is.numeric(y)) rm_reject("dep_not_numeric", variable = dep)
    y <- as.numeric(y)
  }
  xcov <- lapply(covs, function(v) {
    x <- data[[v]]
    if (!is.numeric(x)) rm_reject("cov_not_numeric", variable = v)
    as.numeric(x)
  })
  names(xcov) <- covs
  for (v in c(if (dep_type == "numeric") dep, covs)) {
    x <- if (v == dep) y else xcov[[v]]
    if (any(is.infinite(x))) rm_reject("non_finite", variable = v)
  }
  xfac <- lapply(factors, function(v) as_unordered_factor(data[[v]]))
  names(xfac) <- factors
  g <- if (clustered) data[[cluster]] else NULL
  w <- NULL
  if (weighted) {
    w <- data[[weights]]
    if (!is.numeric(w)) rm_reject("weights_not_numeric", variable = weights)
    w <- as.numeric(w)
    if (any(is.infinite(w))) rm_reject("non_finite", variable = weights)
  }

  # Step 1: listwise deletion across the variables in use, the weight included
  keep <- !is.na(y)
  for (x in xcov) keep <- keep & !is.na(x)
  for (x in xfac) keep <- keep & !is.na(x)
  if (clustered) keep <- keep & !is.na(g)
  usable <- keep  # complete in every variable but the weight
  if (weighted) keep <- keep & !is.na(w)
  n_dropped <- length(keep) - sum(keep)

  # Steps 2 and 3 (Section 8): rows with a negative weight, then rows with a
  # zero weight, are dropped as Stata drops them, each counted once
  n_negative <- 0L
  n_zero <- 0L
  if (weighted) {
    negative <- keep & w < 0
    n_negative <- sum(negative)
    keep <- keep & !negative
    zero <- keep & w == 0
    n_zero <- sum(zero)
    keep <- keep & !zero
  }
  n <- sum(keep)
  # When rows complete in every other variable exist, the weights emptied
  # the data, and the message names them (RELEASE_1_0_PLAN.md, R3, item 9)
  if (n == 0 && weighted && any(usable)) rm_reject("no_rows", weights = weights)
  if (n == 0) rm_reject("no_rows")

  y <- y[keep]
  xcov <- lapply(xcov, function(x) x[keep])
  xfac <- lapply(xfac, function(x) x[keep])
  if (clustered) {
    g <- g[keep]
    g <- match(g, unique(g))
  }
  if (weighted) w <- w[keep]

  notes <- inf_notes
  if (n_dropped > 0) notes[[length(notes) + 1]] <- rm_note("rows_dropped", n = n_dropped)
  if (n_negative > 0) notes[[length(notes) + 1]] <- rm_note("negative_weights_dropped", n = n_negative)
  if (n_zero > 0) notes[[length(notes) + 1]] <- rm_note("zero_weights_dropped", n = n_zero)

  # `rows`: the positions in `data` of the kept rows, in the sample's order
  # (1.4.0, IMPROVEMENTS_SPEC.md, Section 5.5). prep_subset() carries it
  # through every later drop, and each estimator returns its final sample's
  # rows as `positions`. No design builder copies it (terms_design() and
  # prep_design() copy named fields), so no design changes
  list(
    y = y, xcov = xcov, xfac = xfac, g = g, w = w, covs = covs, factors = factors,
    n = n, n_dropped = n_dropped, n_negative_weights = n_negative, n_zero_weights = n_zero,
    notes = notes, rows = unname(which(keep))
  )
}

# Keep only the rows of a prepared sample where `keep` is TRUE, renumbering
# the clusters as prep_sample() does; the data positions `rows` follow
prep_subset <- function(s, keep) {
  if (!is.null(s$rows)) s$rows <- s$rows[keep]
  s$y <- s$y[keep]
  s$xcov <- lapply(s$xcov, function(x) x[keep])
  s$xfac <- lapply(s$xfac, function(x) x[keep])
  if (!is.null(s$g)) {
    g <- s$g[keep]
    s$g <- match(g, unique(g))
  }
  if (!is.null(s$w)) s$w <- s$w[keep]
  s$n <- sum(keep)
  s
}

# 1.0.0's design builder, kept unchanged and called by no analysis since
# 1.1.0's phase X3: the reference that the term engine with no declared terms
# reproduces with identical() (tests/testthat/test-terms-engine.R;
# INTERACTIONS_SPEC.md, Section 10). It stays (X4's choice 12, settled at X9;
# INTERACTIONS_SPEC.md, Section 10.11), because these call it:
#   - tests/testthat/test-terms-engine.R and test-terms-invariance.R, as that
#     reference;
#   - the 1.0.0 tests test-limreg-edge.R, test-limreg-lp.R,
#     test-limreg-interval-misc.R and test-limreg-misc.R, directly;
#   - validation/74b_compare_design.R, which traces it and rehashes its direct
#     calls under its name.
# `perfect` names, for each factor, levels removed because they predict the
# outcome perfectly: they are omitted with reason "perfect" and get no
# levels_absent note.
prep_design <- function(s, data, perfect = list()) {
  covs <- s$covs
  factors <- s$factors
  y <- s$y
  xcov <- s$xcov
  xfac <- s$xfac
  n <- s$n
  notes <- s$notes

  # Coefficient-table rows (shared with the jamovi .init()), then which rows
  # the estimation sample identifies, and the columns of X
  terms <- ols_terms(covs, factors, ols_factor_levels(data, factors))
  terms$omit_reason <- NA_character_
  X <- list(rep(1, n))
  col_keys <- "intercept"

  for (v in covs) {
    X[[length(X) + 1]] <- xcov[[v]]
    col_keys <- c(col_keys, term_key_cov(v))
  }

  reference_levels <- character(0)
  for (v in factors) {
    f <- xfac[[v]]
    all_levels <- levels(f)
    present <- levels(droplevels(f))
    reference <- present[1]
    reference_levels[v] <- reference

    if (length(present) == 1) notes[[length(notes) + 1]] <- rm_note("factor_single_level", factor = v)
    perfect_v <- perfect[[v]]
    gone <- setdiff(all_levels, c(present, perfect_v))
    if (length(gone) > 0) notes[[length(notes) + 1]] <- rm_note("levels_absent", factor = v, levels = gone)
    if (!identical(reference, all_levels[1])) {
      notes[[length(notes) + 1]] <- rm_note("reference_changed", factor = v, level = reference)
    }

    for (lev in all_levels[-1]) {
      key <- term_key_fac(v, lev)
      reason <- if (identical(lev, reference)) "reference" else if (lev %in% present) NA_character_ else
        if (lev %in% perfect_v) "perfect" else "absent"
      terms$omit_reason[terms$key == key] <- reason
      if (is.na(reason)) {
        X[[length(X) + 1]] <- as.numeric(f == lev)
        col_keys <- c(col_keys, key)
      }
    }
  }

  X <- matrix(unlist(X, use.names = FALSE), nrow = n, dimnames = list(NULL, col_keys))

  list(
    y = y, X = X, col_keys = col_keys, terms = terms, g = s$g, w = s$w,
    n = n, n_dropped = s$n_dropped, n_negative_weights = s$n_negative_weights,
    n_zero_weights = s$n_zero_weights, reference_levels = reference_levels, notes = notes
  )
}

# The identified columns of Xq (sqrt(w) X when weighted), by QR with lm()'s
# routine and tolerance, so the same collinear term is dropped as in lm() and
# Stata. Returns the QR object, the rank k, the identified column positions
# in their original order, and the keys of the collinear columns.
collinear_columns <- function(Xq, col_keys) {
  qrX <- qr(Xq, tol = 1e-7, LAPACK = FALSE)
  k <- qrX$rank
  idx <- qrX$pivot[seq_len(k)]
  collinear <- if (k < ncol(Xq)) col_keys[qrX$pivot[-seq_len(k)]] else character(0)
  list(qr = qrX, k = k, idx = idx, collinear = collinear)
}
