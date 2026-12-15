# limreg_checks.R
#
# The limit and outcome rules and the existence rule of limreg_fit()
# (TOBIT_SPEC.md, Section 1, "Existence"; Section 3, "Rejections and
# Notices"), in the order limreg_fit() applies them, and limreg_rows(), the
# one place where the options become Section 1's per-row intervals. Base R
# only.

# The limits as given: a number or NULL each, at least one set, the lower
# below the upper
#   limits_none   neither limit is set
#   limits_order  lower >= upper
limreg_limits <- function(lower, upper) {
  for (a in c("lower", "upper")) {
    v <- get(a)
    if (!is.null(v) && (!is.numeric(v) || length(v) != 1 || !is.finite(v))) rm_reject("bad_argument", argument = a)
  }
  if (is.null(lower) && is.null(upper)) rm_reject("limits_none")
  if (!is.null(lower) && !is.null(upper) && lower >= upper) rm_reject("limits_order", lower = lower, upper = upper)
  c(lower = if (is.null(lower)) -Inf else lower, upper = if (is.null(upper)) Inf else upper)
}

# The outcome among the rows used (Tobit and truncated), each value within
# the boundary tolerance of a limit replaced by the limit (1.5.1,
# R/tolerance.R, tier 2): in Tobit it is censored there, not beyond it; in
# Truncated Regression it is at the truncation point, and so
# dep_beyond_truncation. limreg_fit() and limreg_diag_design() use it,
# before limreg_outcome().
limreg_limit_y <- function(y, lim) {
  for (L in lim) if (is.finite(L)) y <- rm_snap_boundary(y, L)
  y
}

# The outcome against the limits, among the rows used
#   dep_beyond_limit      Tobit: n_below values below the lower limit (the
#                          smallest, min) and n_above above the upper (the
#                          largest, max)
#   dep_beyond_truncation  truncated: n values at or beyond a limit, n_lower
#                          at or below the lower and n_upper at or above the
#                          upper
limreg_outcome <- function(y, dep, model, lim) {
  if (model == "tobit") {
    below <- y < lim[["lower"]]
    above <- y > lim[["upper"]]
    if (any(below) || any(above)) {
      rm_reject("dep_beyond_limit", variable = dep, lower = lim[["lower"]], upper = lim[["upper"]],
                n_below = sum(below), min = if (any(below)) min(y) else NA_real_,
                n_above = sum(above), max = if (any(above)) max(y) else NA_real_)
    }
  } else {
    lo <- y <= lim[["lower"]]
    hi <- y >= lim[["upper"]]
    if (any(lo) || any(hi)) {
      rm_reject("dep_beyond_truncation", variable = dep, lower = lim[["lower"]], upper = lim[["upper"]],
                n = sum(lo | hi), n_lower = sum(lo), n_upper = sum(hi))
    }
  }
  invisible(NULL)
}

# Section 1's rows: the observation interval [l, u] (l = u a point; -Inf or
# Inf an open end), the truncation interval (a, b) and the weight w.
#   tobit      y <= lower: (-Inf, lower]; y >= upper: [upper, Inf); otherwise
#              the point y; no truncation
#   truncated  the point y, truncated to (lower, upper)
#   interval   the bounds lo and hi (TOBIT_SPEC.md, Section 3, "Interval
#              Regression (I1)"): [lo, hi], a missing bound infinite, equal
#              bounds a point; no truncation (y and lim are not used)
# An infinite limit is no limit.
limreg_rows <- function(y, model, lim, w, lo = NULL, hi = NULL) {
  if (model == "interval") {
    return(data.frame(l = ifelse(is.na(lo), -Inf, lo), u = ifelse(is.na(hi), Inf, hi), a = -Inf, b = Inf, w = w))
  }
  L <- lim[["lower"]]
  U <- lim[["upper"]]
  if (model == "tobit") {
    left <- y <= L
    right <- y >= U
    return(data.frame(l = ifelse(left, -Inf, ifelse(right, U, y)), u = ifelse(left, L, ifelse(right, Inf, y)),
                      a = -Inf, b = Inf, w = w))
  }
  data.frame(l = y, u = y, a = L, b = U, w = w)
}

# Step 0: the rows that are not at a limit, a point or a finite interval.
#   no_uncensored  every row is at a limit
limreg_no_uncensored <- function(rows, dep) {
  inner <- rows$l == rows$u | (is.finite(rows$l) & is.finite(rows$u))
  if (!any(inner)) rm_reject("no_uncensored", variable = dep)
  invisible(NULL)
}

# Step 1, first part: drop, until none is left, each factor level present
# all of whose rows are at the same limit, with a level_at_limit note naming
# the factor, the level, the number of rows and the limit ("lower" or
# "upper"). Factors in model order, levels in level order, the reference
# included; the scan restarts after each drop. Tobit only (a truncated
# sample has no row at a limit).
limreg_levels_at_limit <- function(s, lim) {
  at_limit <- list()
  n_at_limit <- 0L
  repeat {
    found <- FALSE
    for (v in s$factors) {
      f <- s$xfac[[v]]
      present <- levels(droplevels(f))
      if (length(present) < 2) next
      for (lev in present) {
        yl <- s$y[f == lev]
        side <- if (all(yl <= lim[["lower"]])) "lower" else if (all(yl >= lim[["upper"]])) "upper" else NA_character_
        if (!is.na(side)) {
          s$notes[[length(s$notes) + 1]] <- rm_note("level_at_limit", factor = v, level = lev, n = length(yl),
                                                    limit = side, value = lim[[side]])
          at_limit[[v]] <- c(at_limit[[v]], lev)
          n_at_limit <- n_at_limit + length(yl)
          s <- prep_subset(s, f != lev)
          found <- TRUE
          break
        }
      }
      if (found) break
    }
    if (!found) break
  }
  list(s = s, at_limit = at_limit, n_at_limit = n_at_limit)
}

# Step 1, second part: the existence program in Olsen's parameterization
# (delta = b / sigma, h = 1 / sigma), on lp_cone_support() (lp_simplex.R).
# A direction z = (d, d_h), d_h >= 0, along which no row's term decreases:
#   a point y:                d_h y - x'd = 0       (two rows of A)
#   left-censored at u:       d_h u - x'd >= 0
#   right-censored at l:      d_h l - x'd <= 0
#   a finite interval [l, u]: both
# The objective is the total increase: for d, the sum of x over the
# right-censored rows less the sum over the left-censored ones; for d_h, the
# sum of u over the left-censored rows less the sum of l over the
# right-censored ones, plus the intervals' widths, plus 1 for the points'
# log h terms when there is a point (TOBIT_SPEC.md, ID6: without a point the
# +1 is an increase no term makes, and half-line data whose bounds all lie on
# one plane would read as a perfect fit; Tobit, whose step 0 requires a
# point, is unaffected). The log likelihood is concave in (delta, h), so the
# MLE exists if and only if the optimum is 0 (TOBIT_SPEC.md, Section 1),
# apart from the boundary h -> 0, which limreg_interval_boundary() tests for
# data with half-lines only. The columns of A
# and the objective are scaled by each column's largest absolute value,
# which changes the box but not the sign of the optimum.
#
# The rank shortcut comes first: when the points' design has full column
# rank and y is not an exact linear function of it on the points, the point
# rows force d = 0 and d_h = 0, so the program finds nothing and is not run.
#
# shortcut = FALSE runs the program in any case (the tests use it).
#
# Returns the check made ("rank_shortcut" or "lp"), the optimum, its
# direction (d, d_h) unscaled, and the pivots, or rejects:
#   perfect_fit             d_h > 0 with a point: the points lie on a plane
#                           that the other rows respect, and sigma tends to 0
#   interval_fit            d_h > 0 without a point (interval data): a plane
#                           lies within every row's bounds, and sigma tends
#                           to 0
#   separation_split        d_h = 0 and the direction involves one covariate
#                           besides the intercept: its value on every point
#                           (value), the censored rows the direction moves
#                           (n_lower at the lower limit, n_upper at the
#                           upper) and on which side of value each set lies
#                           (side_lower, side_upper: "above" or "below")
#   separation_combination  otherwise: the columns involved (keys, labels)
#                           and n, the censored rows the direction moves
limreg_existence <- function(X, rows, terms, shortcut = TRUE) {
  k <- ncol(X)
  # The bounds in their own units: divided by their largest finite absolute
  # value, which does not change whether the estimate exists. Bounds near
  # 1e-7 against the LP's constant row of -1 made the simplex fail
  # (RELEASE_1_0_PLAN.md, R3, finding F3)
  fin <- c(rows$l, rows$u)
  fin <- fin[is.finite(fin)]
  sc <- if (length(fin) && max(abs(fin)) > 0) max(abs(fin)) else 1
  rows$l <- rows$l / sc
  rows$u <- rows$u / sc
  point <- rows$l == rows$u
  Xp <- X[point, , drop = FALSE]
  yp <- rows$l[point]
  qp <- qr(Xp, tol = 1e-7, LAPACK = FALSE)
  if (shortcut && qp$rank == k && max(abs(qr.resid(qp, yp))) > 1e-8 * max(1, abs(yp))) {
    return(list(check = "rank_shortcut", value = 0, d = NULL, d_h = NA_real_, pivots = 0L))
  }
  left <- !point & !is.finite(rows$l)
  right <- !point & !is.finite(rows$u)
  inter <- !point & !left & !right
  A <- rbind(cbind(-Xp, yp), cbind(Xp, -yp),
             cbind(X[left | inter, , drop = FALSE], -rows$u[left | inter]),
             cbind(-X[right | inter, , drop = FALSE], rows$l[right | inter]),
             c(rep(0, k), -1))
  C <- c(colSums(X[right, , drop = FALSE]) - colSums(X[left, , drop = FALSE]),
         sum(rows$u[left]) - sum(rows$l[right]) + sum(rows$u[inter] - rows$l[inter]) + as.numeric(any(point)))
  D <- apply(abs(A), 2, max)
  D[D == 0] <- 1
  sol <- lp_cone_support(sweep(A, 2, D, "/"), matrix(C / D, 1))
  h <- sol$h[1]
  z <- sol$d[1, ] / D
  # d_h back in the bounds' own units (the direction's y component scales by 1 / sc)
  out <- list(check = "lp", value = h, d = setNames(z[seq_len(k)], colnames(X)), d_h = z[[k + 1]] / sc,
              pivots = sol$pivots[1])
  if (!(h > 1e-8 * max(1, sum(abs(C / D))))) return(out)

  if (z[[k + 1]] > 1e-8 * max(abs(z))) rm_reject(if (any(point)) "perfect_fit" else "interval_fit", diagnostics = out)
  d <- z[seq_len(k)]
  a <- drop(X %*% d)
  a[abs(a) <= 1e-9 * max(abs(a))] <- 0
  moved <- a != 0
  support <- colnames(X)[abs(d) > 1e-8 * max(abs(d))]
  slopes <- setdiff(support, "intercept")
  # The rows the direction cannot move: the points and, for interval data,
  # the finite intervals (anchored). Interval data with half-lines only have
  # none, and a split covariate then has a threshold, where x'd changes sign
  anchor <- point | inter
  anchored <- any(anchor)
  if (length(slopes) == 1 && startsWith(slopes, "cov:")) {
    x <- X[, slopes]
    j <- match("intercept", colnames(X))
    c0 <- if (anchored) x[anchor][1] else -(if (is.na(j)) 0 else z[[j]]) / z[[match(slopes, colnames(X))]]
    side <- function(sel) if (!any(sel)) NA_character_ else if (all(x[sel] > c0)) "above" else "below"
    rm_reject("separation_split", variable = terms$variable[terms$key == slopes], value = c0,
              n_lower = sum(moved & left), n_upper = sum(moved & right),
              side_lower = side(moved & left), side_upper = side(moved & right), anchored = anchored, diagnostics = out)
  }
  rm_reject("separation_combination", keys = slopes, labels = terms$label[match(slopes, terms$key)],
            n = sum(moved), anchored = anchored, diagnostics = out)
}

# Truncated regression: whether the MLE exists, exactly, for any design
# (TOBIT_SPEC.md, Section 1, "Existence of the truncated-regression MLE").
# In the natural parameters gamma = b / sigma^2 and t2 = -1 / (2 sigma^2)
# the truncated normal is an exponential family whose natural parameters
# (x'gamma, t2) are linear in (gamma, t2), so the log likelihood is concave
# there. Its supremum over t2 < 0 is attained (a unique maximum) unless it
# lies on the boundary t2 -> 0 (sigma -> infinity), where the model becomes
# the t2 = 0 family: with one limit, an exponential regression on the
# distance d to the limit (y - L, or U - y) with rate lambda_i = x_i'g > 0;
# with two, the exponential family exp(t_i u) on u = (y - L)/(U - L) in
# (0, 1), t_i = x_i'g. That family's log likelihood is concave and has a
# maximum for full-rank data (each term falls to -Inf in every direction).
# By concavity the MLE exists if and only if the score in t2 at that
# maximum is negative, which is
#   sum_i w_i d_i^2 < sum_i w_i E_i(d^2)
# (E(d^2) = 2 / lambda^2 for the exponential; Var + mean^2 for exp(t u)).
# With the intercept only it is del Castillo's condition: the CV of d below 1
# (one limit), t2 < 0 in exp(t1 u + t2 u^2) (two). The t2 = 0 family is fitted
# by ml_newton() on the distance scaled by its weighted mean (one limit) or
# on u (two), which leaves the condition unchanged.
# Returns the check ("exact"), the condition ("one_limit", "two_limits"),
# the value (sum w d^2 less sum w E(d^2), relative to sum w d^2: negative
# when the MLE exists), whether it exists (NA when the t2 = 0 fit failed,
# so that limreg_fit() falls back on the after-fit rule), the t2 = 0 fit's
# status and log likelihood on the scale fitted, and with one limit the
# weighted CV of d.
limreg_truncated_exists <- function(X, y, w, lim, max_iter = 300) {
  W <- sum(w)
  two <- is.finite(lim[["lower"]]) && is.finite(lim[["upper"]])
  k <- ncol(X)
  if (!two) {
    d <- if (is.finite(lim[["lower"]])) y - lim[["lower"]] else lim[["upper"]] - y
    m <- sum(w * d) / W
    u <- d / m
    ev <- function(g) {
      lam <- drop(X %*% g)
      list(ll = sum(w * (log(lam) - lam * u)), g = colSums(X * (w * (1 / lam - u))), H = crossprod(X, X * (w / lam^2)),
           e2 = 2 / lam^2)
    }
    feasible <- function(g) all(drop(X %*% g) > 0)
    start <- c(1, rep(0, k - 1))
  } else {
    u <- (y - lim[["lower"]]) / (lim[["upper"]] - lim[["lower"]])
    ev <- function(g) {
      t <- drop(X %*% g)
      mt <- limreg_unit_exp_moments(t)
      list(ll = sum(w * (t * u - mt$A)), g = colSums(X * (w * (u - mt$mean))), H = crossprod(X, X * (w * mt$var)),
           e2 = mt$var + mt$mean^2)
    }
    feasible <- NULL
    start <- rep(0, k)
  }
  nr <- ml_newton(start, evaluate = ev, loglik = function(g) {
    if (!is.null(feasible) && !feasible(g)) return(-Inf)
    ll <- ev(g)$ll
    if (is.finite(ll)) ll else -Inf
  }, feasible = feasible, max_iter = max_iter)
  s2 <- sum(w * u^2)
  value <- (s2 - sum(w * nr$state$e2)) / s2
  ok <- nr$status == "converged"
  out <- list(check = "exact", condition = if (two) "two_limits" else "one_limit", value = value,
              exists = if (ok) value < 0 else NA, status = nr$status, ll_boundary = nr$ll)
  if (!two) out$cv <- sqrt(sum(w * (d - m)^2) / W) / m
  out
}

# The density proportional to exp(t u) on (0, 1): log of its normalizing
# constant A(t) = log((e^t - 1)/t), its mean A'(t) and variance A''(t), by
# series near t = 0 and in forms that neither overflow nor cancel elsewhere
limreg_unit_exp_moments <- function(t) {
  small <- abs(t) < 1e-2
  ts <- t[small]
  tl <- t[!small]
  A <- mean <- var <- numeric(length(t))
  A[small] <- ts / 2 + ts^2 / 24 - ts^4 / 2880
  mean[small] <- 1 / 2 + ts / 12 - ts^3 / 720 + ts^5 / 30240
  var[small] <- 1 / 12 - ts^2 / 240 + ts^4 / 6048
  pos <- tl > 0
  Al <- numeric(length(tl))
  Al[pos] <- tl[pos] + log(-expm1(-tl[pos])) - log(tl[pos])
  Al[!pos] <- log(-expm1(tl[!pos])) - log(-tl[!pos])
  A[!small] <- Al
  mean[!small] <- -1 / tl - 1 / expm1(-tl)
  var[!small] <- 1 / tl^2 - 1 / (4 * sinh(tl / 2)^2)
  list(A = A, mean = mean, var = var)
}

# Interval regression (TOBIT_SPEC.md, Section 1, "Existence of the
# interval-regression MLE"; Section 3, "Interval Regression (I1)").

# The bounds in the wrong order among the rows used: lo, hi the rows' bounds,
# row the rows' numbers in the data
#   bounds_order  k rows with lo > hi; the first one's row and bounds
limreg_bounds_order <- function(lo, hi, row, lower, upper) {
  bad <- !is.na(lo) & !is.na(hi) & lo > hi
  if (any(bad)) {
    i <- which(bad)[1]
    rm_reject("bounds_order", lower = lower, upper = upper, n = sum(bad), row = as.integer(row[i]), lo = lo[i], hi = hi[i])
  }
  invisible(NULL)
}

# Drop, until none is left, each factor level present all of whose rows lack
# a lower bound, or all lack an upper one (its coefficient is minus or plus
# infinity), with a level_open note naming the factor, the level, the number
# of rows and the side ("no_lower" or "no_upper"). As
# limreg_levels_at_limit(); s$y holds the rows' numbers in lo and hi.
limreg_levels_open <- function(s, lo, hi) {
  at_limit <- list()
  n_open <- 0L
  repeat {
    found <- FALSE
    for (v in s$factors) {
      f <- s$xfac[[v]]
      present <- levels(droplevels(f))
      if (length(present) < 2) next
      for (lev in present) {
        r <- s$y[f == lev]
        side <- if (all(is.na(lo[r]))) "no_lower" else if (all(is.na(hi[r]))) "no_upper" else NA_character_
        if (!is.na(side)) {
          s$notes[[length(s$notes) + 1]] <- rm_note("level_open", factor = v, level = lev, n = length(r), side = side)
          at_limit[[v]] <- c(at_limit[[v]], lev)
          n_open <- n_open + length(r)
          s <- prep_subset(s, f != lev)
          found <- TRUE
          break
        }
      }
      if (found) break
    }
    if (!found) break
  }
  list(s = s, at_limit = at_limit, n_open = n_open)
}

# The test at the boundary sigma -> infinity (h = 1/sigma = 0) for data with
# half-lines only (ID5; weighted, the owner's addition 1 at the I0 approval):
# the weighted probit of the rows with no upper bound on X, f(delta, 0) =
# sum w log Phi(q x'delta), q = +1 for those rows and -1 for the rows with no
# lower bound, maximized by Newton from 0; then its derivative in h there,
#   D = sum_{no lower bound} w u phi(eta)/Phi(-eta) - sum_{no upper bound} w l phi(eta)/Phi(eta),
# eta = x'delta. The MLE exists if and only if D > 0 (by concavity and the
# KKT conditions on h >= 0). D is judged relative to the size of its terms,
# sum w |c| phi/Phi, c each row's finite bound. NULL when some row is a point
# or a finite interval (the boundary then cannot hold the supremum). Also
# returns s_c, the weighted standard deviation of the finite bounds (the
# scale of maximum_near_boundary, I1-D8), their weighted mean, and the
# probit's estimate, status and log likelihood.
limreg_interval_boundary <- function(X, rows, max_iter = 200) {
  if (any(rows$l == rows$u | (is.finite(rows$l) & is.finite(rows$u)))) return(NULL)
  w <- rows$w
  right <- is.finite(rows$l)
  q <- ifelse(right, 1, -1)
  cut <- ifelse(right, rows$l, rows$u)
  ll_of <- function(d) sum(w * stats::pnorm(q * drop(X %*% d), log.p = TRUE))
  d <- rep(0, ncol(X))
  ll <- ll_of(d)
  status <- "max_iter"
  for (it in seq_len(max_iter)) {
    eta <- drop(X %*% d)
    lam <- q * exp(stats::dnorm(eta, log = TRUE) - stats::pnorm(q * eta, log.p = TRUE))
    g <- colSums(X * (w * lam))
    H <- crossprod(X, X * (w * lam * (lam + eta)))
    step <- tryCatch(solve(H, g), error = function(e) NULL)
    if (is.null(step) || any(!is.finite(step))) { status <- "singular"; break }
    t <- 1
    repeat {
      cand <- d + t * step
      lc <- ll_of(cand)
      if (is.finite(lc) && lc >= ll - 1e-12 * (1 + abs(ll))) break
      t <- t / 2
      if (t < 1e-10) break
    }
    d <- cand
    ll <- lc
    if (sum(g * step) < 1e-24 || max(abs(t * step)) < 1e-15 * max(1, max(abs(d)))) { status <- "converged"; break }
  }
  eta <- drop(X %*% d)
  r_lower <- exp(stats::dnorm(eta, log = TRUE) - stats::pnorm(-eta, log.p = TRUE))
  r_upper <- exp(stats::dnorm(eta, log = TRUE) - stats::pnorm(eta, log.p = TRUE))
  D <- sum(w * ifelse(right, -cut * r_upper, cut * r_lower))
  scale <- sum(w * abs(cut) * ifelse(right, r_upper, r_lower))
  W <- sum(w)
  cbar <- sum(w * cut) / W
  list(D = D, D_rel = D / max(scale, .Machine$double.xmin), s_c = sqrt(sum(w * (cut - cbar)^2) / W), c_mean = cbar,
       delta = d, status = status, ll_probit = ll)
}

# The cut points (I1-D13): numbers, or one string of numbers separated by
# commas (spaces allowed)
#   cuts_not_numeric     a token is not a number (text)
#   cuts_too_few         fewer than two cut points
#   cuts_not_increasing  not strictly increasing (cuts)
limreg_parse_cuts <- function(cuts) {
  if (is.null(cuts)) cuts <- character(0)
  if (is.character(cuts)) {
    tokens <- trimws(unlist(strsplit(paste(cuts, collapse = ","), ",", fixed = TRUE)))
    tokens <- tokens[nzchar(tokens)]
    num <- suppressWarnings(as.numeric(tokens))
    bad <- is.na(num) | !is.finite(num)
    if (any(bad)) rm_reject("cuts_not_numeric", text = tokens[bad][1])
    cuts <- num
  }
  if (!is.numeric(cuts) || anyNA(cuts) || any(!is.finite(cuts))) rm_reject("cuts_not_numeric", text = paste(cuts, collapse = ", "))
  cuts <- as.numeric(cuts)
  if (length(cuts) < 2) rm_reject("cuts_too_few", n = length(cuts))
  if (any(diff(cuts) <= 0)) rm_reject("cuts_not_increasing", cuts = cuts)
  cuts
}

# The bounds from a bracket code and cut points (I1-D13). m cut points make
# m - 1 brackets [c_j, c_j+1], with (-Inf, c_1] first when low_open and
# [c_m, Inf) last when high_open; level j of the code is bracket j.
#   numeric codes   the distinct values present, in increasing order
#   factors         a jamovi integer variable (a factor with an integer
#                   "values" attribute): its levels ordered by value, the
#                   level text as the label; any other factor: its levels in
#                   their order, as text (bracket_text_order)
#   character       sorted as on import (factor()), as text
#   brackets_mismatch  the number of levels is not the number of brackets
#                      (variable, the levels found, k, m)
# Returns the rows' bounds lo and hi (NA for an open end, and both NA where
# the code is missing), each row's bracket, the table of brackets (bracket,
# code, label, lower, upper) and whether the code is text.
limreg_bracket_bounds <- function(code, cuts, low_open = FALSE, high_open = TRUE, variable = "code") {
  text <- FALSE
  labels <- NULL
  if (is.factor(code)) {
    vals <- attr(code, "values")
    if (is.numeric(vals) && length(vals) == nlevels(code) && !anyNA(vals)) {
      o <- order(vals)
      codes <- vals[o]
      labels <- levels(code)[o]
      idx <- match(as.character(code), levels(code)[o])
    } else {
      text <- TRUE
      codes <- levels(code)
      idx <- match(as.character(code), codes)
    }
  } else if (is.character(code)) {
    text <- TRUE
    f <- factor(code)
    codes <- levels(f)
    idx <- match(code, codes)
  } else if (is.numeric(code)) {
    # a code within the tolerance of a whole number is that whole number
    # (1.5.1, R/tolerance.R)
    code <- rm_snap_whole(as.numeric(code))
    codes <- sort(unique(code[!is.na(code)]))
    idx <- match(code, codes)
  } else {
    rm_reject("bad_argument", argument = "bracketCode")
  }
  ends <- limreg_bracket_limits(cuts, low_open, high_open)
  lows <- ends$lower
  highs <- ends$upper
  m <- length(lows)
  if (length(codes) != m) {
    rm_reject("brackets_mismatch", variable = variable, levels = as.character(codes), k = length(codes), m = m)
  }
  table <- data.frame(bracket = seq_len(m), code = as.character(codes), label = if (is.null(labels)) NA_character_ else labels,
                      lower = lows, upper = highs, stringsAsFactors = FALSE)
  list(lo = lows[idx], hi = highs[idx], bracket = idx, table = table, text = text)
}

# The brackets' bounds from the cut points and the open ends (I1-D13), lowest
# first, NA for an open end: m cut points give m - 1 + low_open + high_open
# brackets
limreg_bracket_limits <- function(cuts, low_open, high_open) {
  list(lower = c(if (low_open) NA_real_, cuts[-length(cuts)], if (high_open) cuts[length(cuts)]),
       upper = c(if (low_open) cuts[1], cuts[-1], if (high_open) NA_real_))
}

# The Bound Summary (interval regression): the rows exact (lower = upper),
# with both bounds, with no lower bound and with no upper bound; percent of
# the rows, and with weights of the weights
limreg_bound_summary <- function(rows, w, weighted) {
  grp <- ifelse(rows$l == rows$u, "exact", ifelse(is.finite(rows$l) & is.finite(rows$u), "interval",
                ifelse(is.finite(rows$u), "no_lower", "no_upper")))
  groups <- c("exact", "interval", "no_lower", "no_upper")
  W <- sum(w)
  data.frame(group = groups, n = vapply(groups, function(g) sum(grp == g), 0L, USE.NAMES = FALSE),
             percent = vapply(groups, function(g) 100 * mean(grp == g), 0, USE.NAMES = FALSE),
             w_percent = if (weighted) vapply(groups, function(g) 100 * sum(w[grp == g]) / W, 0, USE.NAMES = FALSE) else NA_real_,
             stringsAsFactors = FALSE)
}

# Interval regression's limits, used only by the marginal effects on ystar, e
# and pr (I1-D1): a number each or NULL, either or both. Returns the limits
# (-Inf, Inf for none), none (neither set) and ok (at least one set, and in
# order when both are).
limreg_interval_limits <- function(lower, upper) {
  for (a in c("lower", "upper")) {
    v <- get(a)
    if (!is.null(v) && (!is.numeric(v) || length(v) != 1 || !is.finite(v))) rm_reject("bad_argument", argument = a)
  }
  none <- is.null(lower) && is.null(upper)
  ok <- !none && (is.null(lower) || is.null(upper) || lower < upper)
  list(lim = c(lower = if (is.null(lower)) -Inf else lower, upper = if (is.null(upper)) Inf else upper), none = none, ok = ok)
}

# Interval regression's bounds for every row of the data, before any row is
# dropped: from the two bound variables, or in bracket mode (I1-D13) from the
# code and the cut points. Returns lo and hi (NA for no bound), missing (both
# bounds missing, or the code missing), the bound variables' names, the name
# of a new column for the rows' numbers (row_var), and in bracket mode each
# row's bracket, the brackets' table and the notes (bracket_text_order).
#   bounds_not_numeric  a bound variable is not numeric
#   interval_bound_infinite  +Inf in a lower bound or -Inf in an upper bound
#                       (no value can lie above or below it); -Inf in a
#                       lower bound or +Inf in an upper one is open, as a
#                       missing bound, with the INFO infinite_as_missing
#                       (INTERACTIONS_SPEC.md, Section 5.1, OD-4 (b))
limreg_interval_bounds <- function(data, lowerBound, upperBound, bracketCode = NULL, cutPoints = NULL,
                                   bracketLowOpen = FALSE, bracketHighOpen = TRUE) {
  if (!is.data.frame(data)) rm_reject("bad_argument", argument = "data")
  row_var <- ".limreg_row"
  while (row_var %in% names(data)) row_var <- paste0(row_var, "_")
  notes <- list()
  if (!is.null(bracketCode)) {
    if (!is.character(bracketCode) || length(bracketCode) != 1 || is.na(bracketCode)) rm_reject("bad_argument", argument = "bracketCode")
    if (!(bracketCode %in% names(data))) rm_reject("variable_not_found", variables = bracketCode)
    if (!is.logical(bracketLowOpen) || length(bracketLowOpen) != 1 || is.na(bracketLowOpen)) rm_reject("bad_argument", argument = "bracketLowOpen")
    if (!is.logical(bracketHighOpen) || length(bracketHighOpen) != 1 || is.na(bracketHighOpen)) rm_reject("bad_argument", argument = "bracketHighOpen")
    cuts <- limreg_parse_cuts(cutPoints)
    bb <- limreg_bracket_bounds(data[[bracketCode]], cuts, bracketLowOpen, bracketHighOpen, bracketCode)
    if (bb$text) notes[[1]] <- rm_note("bracket_text_order", variable = bracketCode)
    return(list(lo = bb$lo, hi = bb$hi, missing = is.na(bb$bracket), names = c(bracketCode, bracketCode), row_var = row_var,
                bracket = bb$bracket, brackets = bb$table, cuts = cuts, notes = notes))
  }
  for (a in c("lowerBound", "upperBound")) {
    v <- get(a)
    if (!is.character(v) || length(v) != 1 || is.na(v) || !nzchar(v)) rm_reject("bad_argument", argument = a)
  }
  absent <- setdiff(c(lowerBound, upperBound), names(data))
  if (length(absent) > 0) rm_reject("variable_not_found", variables = absent)
  b <- list()
  for (v in c(lowerBound, upperBound)) {
    x <- data[[v]]
    # a bound missing in every row (every row open on that side) reaches R as
    # a logical column of NA; jamovi keeps it numeric
    if (is.logical(x) && all(is.na(x))) x <- as.numeric(x)
    if (!is.numeric(x)) rm_reject("bounds_not_numeric", variable = v)
    x <- as.numeric(x)
    lower <- length(b) == 0
    wrong <- if (lower) x == Inf else x == -Inf
    if (any(wrong, na.rm = TRUE)) rm_reject("interval_bound_infinite", variable = v, bound = if (lower) "lower" else "upper",
                                           n = sum(wrong, na.rm = TRUE))
    if (any(is.infinite(x))) {
      notes[[length(notes) + 1]] <- rm_note("infinite_as_missing", variable = v, n = sum(is.infinite(x)))
      x[is.infinite(x)] <- NA
    }
    b[[length(b) + 1]] <- x
  }
  # two finite bounds within the tolerance of each other, in either order,
  # are one point at the lower bound (1.5.1, R/tolerance.R): bounds computed
  # separately, or inverted by no more than the tolerance, are not
  # bounds_order
  near <- rm_near(b[[2]], b[[1]], scale = pmax(1, abs(b[[1]]), abs(b[[2]])))
  b[[2]][near] <- b[[1]][near]
  list(lo = b[[1]], hi = b[[2]], missing = is.na(b[[1]]) & is.na(b[[2]]), names = c(lowerBound, upperBound), row_var = row_var,
       bracket = NULL, brackets = NULL, notes = notes)
}
