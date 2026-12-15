# fracreg_outcome.R
#
# The outcome rules, the outcome summary and the separation rule of
# fracreg_fit() (FRACTIONAL_SPEC.md, Section 1, "Outcome", "The outcome
# summary" and "Perfect prediction and nonexistence"), in the order
# fracreg_fit() applies them. Base R only.

# The outcome among the rows used: numeric (a logical is taken as 0/1), every
# value finite and in [0, 1], and not constant; a value within 1.5.1's
# boundary tolerance of 0 or 1 (R/tolerance.R, tier 2) is 0 or 1, and is
# checked as such.
# Returns y and whether it is binary (only the values 0 and 1).
#   dep_not_numeric   a factor or other non-numeric outcome; binary01 = TRUE
#                     when its levels present are exactly 0 and 1
#   non_finite        an infinite value
#   dep_out_of_range  values below 0 or above 1: n, the number of them, and
#                     min and max, their range; percent = TRUE (the layer's
#                     divide-by-100 hint) when every value lies in [0, 100]
#                     and more than half of the nonzero values exceed 1
#   dep_constant      one value among the rows used
fracreg_outcome <- function(y, dep) {
  if (is.logical(y)) y <- as.numeric(y)
  if (!is.numeric(y)) {
    present <- if (is.factor(y)) levels(droplevels(y)) else sort(unique(as.character(y)))
    rm_reject("dep_not_numeric", variable = dep, binary01 = setequal(present, c("0", "1")))
  }
  y <- as.numeric(y)
  if (any(is.infinite(y))) rm_reject("non_finite", variable = dep)
  # a value within the boundary tolerance of 0 or 1 is 0 or 1, for the range
  # and the boundary groups, and every caller uses the y returned (1.5.1,
  # R/tolerance.R, tier 2)
  y <- rm_snap_boundary(rm_snap_boundary(y, 0), 1)
  out <- y < 0 | y > 1
  if (any(out)) {
    nonzero <- y[y != 0]
    rm_reject("dep_out_of_range", variable = dep, n = sum(out), min = min(y[out]), max = max(y[out]),
              percent = all(y >= 0 & y <= 100) && sum(nonzero > 1) > length(nonzero) / 2)
  }
  if (all(y == y[1])) rm_reject("dep_constant", variable = dep, value = y[1])
  list(y = y, binary = all(y == 0 | y == 1))
}

# Step 1 of the rule: drop, until none is left, each factor level present
# that has no interior row and all of whose rows are at 0, or all at 1, with
# a level_predicts_perfectly note (outcome 0 or 1, as the binary analysis's).
# A level with rows at both 0 and 1 and none between is kept: its estimate
# exists. Factors in model order, levels in level order; the scan restarts
# after each drop, since dropping rows can create a new case.
fracreg_perfect_levels <- function(s, dep) {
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
        if (all(yl == 0) || all(yl == 1)) {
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
    if (all(s$y == s$y[1])) rm_reject("dep_constant", variable = dep, value = s$y[1])
  }
  list(s = s, perfect = perfect, n_perfect = n_perfect)
}

# Step 2: a covariate whose interior rows all take one value c0 and which
# splits the rows at 0 from those at 1 around it (the rows at 0 at or below
# c0 and the rows at 1 at or above, or the mirror), separation_split, with
# the value and the direction ("zeros_below" or "zeros_above"). With no
# interior row the outcome is binary and the binary analysis's check applies
# (binreg_covariate_separation(): separation_complete, separation_quasi). A
# covariate with a single value is skipped: it is collinear with the
# intercept and omitted later.
fracreg_covariate_separation <- function(y, X, covs) {
  interior <- y > 0 & y < 1
  if (!any(interior)) return(binreg_covariate_separation(y, X, covs))
  for (v in covs) {
    x <- X[, term_key_cov(v)]
    if (length(unique(x)) < 2) next
    ux <- unique(x[interior])
    if (length(ux) != 1) next
    x0 <- x[y == 0]
    x1 <- x[y == 1]
    if (all(x0 <= ux) && all(x1 >= ux)) rm_reject("separation_split", variable = v, value = ux, direction = "zeros_below")
    if (all(x0 >= ux) && all(x1 <= ux)) rm_reject("separation_split", variable = v, value = ux, direction = "zeros_above")
  }
  invisible(NULL)
}

# The rank shortcut (step 0): the rank of the interior rows' design. When it
# equals ncol(X) no separating direction exists (Section 1, step 6), and
# step 3 does not run.
fracreg_interior_rank <- function(X, y) {
  interior <- y > 0 & y < 1
  if (!any(interior)) return(0L)
  qr(X[interior, , drop = FALSE], tol = 1e-7, LAPACK = FALSE)$rank
}

# Step 3, after fitting: C1 (some row with min(log G, log(1 - G)) below
# log 2^-53) with C2a, C2b (ml_combination_check()) or C2c (a coefficient's
# relative information H_pp / sum_i w_i x_ip^2 below 1e-10; mnreg_c2c() with
# one equation). The diagnostics are always computed and returned; `applied`
# says whether the rule decides, which it does only when the interior rows'
# design is rank-deficient.
fracreg_combination_check <- function(nr, X, y, w, link, rank_interior) {
  sep <- ml_combination_check(nr$beta, nr$d, nr$ll, nr$kappas, nr$status,
                              function(b) fracreg_loglik(b, X, y, w, link), nr$terms$log_min)
  sep <- mnreg_c2c(sep, nr$H, X, w, 2)
  sep$rank_interior <- rank_interior
  sep$applied <- rank_interior < ncol(X)
  if (!sep$applied) sep$reject <- FALSE
  sep
}

# The outcome summary (recommendation 7): the rows used at 0, strictly
# between 0 and 1, and at 1, with their percentages of n and, with weights,
# their weighted shares; and the mean of the outcome (weighted with weights).
fracreg_outcome_summary <- function(y, w, weighted) {
  grp <- list(zero = y == 0, interior = y > 0 & y < 1, one = y == 1)
  n <- length(y)
  W <- sum(w)
  data.frame(
    key = names(grp), value = c("0", "between", "1"),
    n = vapply(grp, sum, 0L), percent = vapply(grp, function(g) 100 * sum(g) / n, 0),
    weighted_share = if (weighted) vapply(grp, function(g) sum(w[g]) / W, 0) else NA_real_,
    row.names = NULL, stringsAsFactors = FALSE
  )
}
