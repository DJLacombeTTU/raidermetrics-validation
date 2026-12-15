# countreg_checks.R
#
# The outcome and exposure rules, the existence rule and the alpha boundary
# of countreg_fit() (COUNT_SPEC.md, Section 0, CD6 to CD9; Section 1,
# "Existence of the MLE"), in the order countreg_fit() applies them. Base R
# only.

# The outcome among the rows used (CD8): numeric (a logical is taken as
# 0/1), finite, never negative, not all zero. A value within 1.5.1's
# tolerance of a whole number is that whole number (R/tolerance.R); a value
# that is not a whole number is rejected by NB2 and noted by Poisson.
#   dep_not_numeric  a factor or other non-numeric outcome
#   non_finite       an infinite value
#   dep_negative     n, the number of negative values, and min, the smallest
#   dep_all_zero     every value is 0
#   dep_not_integer  n values that are not whole numbers, and an example:
#                    a rejection for NB2, a note for Poisson
countreg_outcome <- function(y, dep, model) {
  if (is.logical(y)) y <- as.numeric(y)
  if (!is.numeric(y)) rm_reject("dep_not_numeric", variable = dep)
  y <- as.numeric(y)
  if (any(is.infinite(y))) rm_reject("non_finite", variable = dep)
  # a value within the tolerance of a whole number is that whole number, and
  # every caller uses the y returned (1.5.1, R/tolerance.R)
  y <- rm_snap_whole(y)
  if (any(y < 0)) rm_reject("dep_negative", variable = dep, n = sum(y < 0), min = min(y))
  if (all(y == 0)) rm_reject("dep_all_zero", variable = dep)
  frac <- y != floor(y)
  note <- NULL
  if (any(frac)) {
    if (model == "nb2") rm_reject("dep_not_integer", variable = dep, n = sum(frac), example = y[frac][1])
    note <- rm_note("dep_not_integer", variable = dep, n = sum(frac), example = y[frac][1])
  }
  list(y = y, integer = !any(frac), note = note)
}

# The offset of every row used (CD7): ln(exposure), the offset itself, or 0.
# An exposure at or below 0 is rejected with the number of such rows.
countreg_offset <- function(e, exposure, offset, n) {
  if (!is.null(exposure)) {
    bad <- e <= 0
    if (any(bad)) rm_reject("exposure_not_positive", variable = exposure, n = sum(bad))
    return(log(e))
  }
  if (!is.null(offset)) return(e)
  rep(0, n)
}

# Step 1 of the existence rule (CD6): drop, until none is left, each factor
# level present all of whose rows have y = 0, with a level_predicts_perfectly
# note naming the factor, the level and the number of rows dropped (outcome
# 0). Factors in model order, levels in level order; the scan restarts after
# each drop.
countreg_perfect_levels <- function(s, dep) {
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
        if (all(yl == 0)) {
          s$notes[[length(s$notes) + 1]] <- rm_note("level_predicts_perfectly", factor = v, level = lev,
                                                    outcome = 0, n = length(yl))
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
    if (all(s$y == 0)) rm_reject("dep_all_zero", variable = dep)
  }
  list(s = s, perfect = perfect, n_perfect = n_perfect)
}

# Steps 0 and 2 (CD6): the rank of the design's rows with y > 0, X_+. With
# full rank no separating direction exists (the rank shortcut). With a null
# space of dimension 1, spanned by v, the model is rejected when X_0 v is
# one-signed and not all zero (X_0 the rows with y = 0): separation_split
# when v involves one covariate besides the intercept (its value c0 on every
# row with y > 0, the number n of rows at 0 off c0, and whether they lie
# above or below), separation_combination otherwise (the columns involved
# and n). Returns the dimension of the null space.
countreg_nullspace_check <- function(X, y, terms) {
  pos <- y > 0
  Xp <- X[pos, , drop = FALSE]
  k <- ncol(X)
  r <- qr(Xp, tol = 1e-7, LAPACK = FALSE)$rank
  dim <- k - r
  if (dim != 1) return(dim)
  v <- svd(Xp, nu = 0, nv = k)$v[, k]
  a <- drop(X[!pos, , drop = FALSE] %*% v)
  a[abs(a) <= 1e-9 * max(abs(a), 0)] <- 0
  if (!any(a != 0) || (any(a > 0) && any(a < 0))) return(dim)
  support <- colnames(X)[abs(v) > 1e-8 * max(abs(v))]
  slopes <- setdiff(support, "intercept")
  n <- sum(a != 0)
  if (length(slopes) == 1 && startsWith(slopes, "cov:")) {
    x <- X[, slopes]
    c0 <- x[pos][1]
    var <- terms$variable[terms$key == slopes]
    rm_reject("separation_split", variable = var, value = c0, n = n,
              direction = if (all(x[!pos] >= c0)) "zeros_above" else "zeros_below")
  }
  rm_reject("separation_combination", keys = slopes, labels = terms$label[match(slopes, terms$key)], n = n)
}

# Step 3 (CD6), after fitting, only when the null space of X_+ has
# dimension 2 or more: C2b (ml_combination_check(): the equilibrated
# information singular, its condition number above 1e14, or growing tenfold
# at each of the last five steps) or C2c (some coefficient's relative
# information H_pp / sum_i w_i x_ip^2 below 1e-10; mnreg_c2c() with one
# equation), without C1 (Section 1: C1 is not usable for counts). The
# diagnostics are always computed and returned; `applied` says whether the
# rule decides.
countreg_combination_check <- function(nr, X, w, model, dim) {
  k <- ncol(X)
  sep <- ml_combination_check(nr$theta, nr$d, nr$ll, nr$kappas, nr$status,
                              function(th) -Inf, rep(0, nrow(X)))
  Hb <- nr$H[seq_len(k), seq_len(k), drop = FALSE]
  sep <- mnreg_c2c(sep, Hb, X, w, 2)
  sep$applied <- dim >= 2
  sep$reject <- sep$applied && (sep$c2b || isTRUE(sep$c2c))
  sep
}

# NB2's score in alpha at alpha = 0 and the Poisson fit (CD9):
# sum_i w_i {(y_i - mu_i)^2 - y_i} / 2. When it is not positive, NB2's
# likelihood falls as alpha leaves 0 (C2 Stage A: every boundary case of
# script 45 had it negative, the interior one positive).
countreg_alpha_score0 <- function(y, mu, w) sum(w * ((y - mu)^2 - y)) / 2
