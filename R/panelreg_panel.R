# panelreg_panel.R
#
# The panel structure for panelreg_fit() (PANEL_SPEC.md, Sections 1 and 3):
# the time variable's conversion, the period (the time step), the Panel
# Summary, and the within, between and first-difference transforms. Base R
# only. Units are coded 1..n with the rows sorted by unit and time, so unit
# sums are rowsum() over n rows and no N-by-N matrix is ever formed.

# The time variable as numbers: numeric columns as they are; a factor or text
# column whose values are all numbers (a Nominal or Ordinal integer column)
# converted; anything else NULL (time_not_numeric)
panelreg_time_numeric <- function(x) {
  if (is.numeric(x)) return(as.numeric(x))
  if (is.factor(x) || is.character(x)) {
    v <- as.character(x)
    num <- suppressWarnings(as.numeric(v))
    if (any(is.na(num) & !is.na(v) & nzchar(trimws(v)))) return(NULL)
    return(num)
  }
  NULL
}

# The weights of the rows sorted by unit (u coded 1..n), each within the
# tolerance of its unit's first weight replaced by it (1.5.1,
# R/tolerance.R), and the units whose weights still vary
panelreg_unit_weights <- function(w, u) {
  first <- w[match(u, u)]
  near <- rm_near(w, first)
  w[near] <- first[near]
  list(w = w, varying = unique(u[w != first]))
}

# The greatest common divisor of two positive whole numbers held as doubles
panelreg_gcd <- function(a, b) {
  while (b > 0.5) {
    r <- a %% b
    a <- b
    b <- r
  }
  a
}

# The period: the greatest common divisor of the differences between
# consecutive times within units (P1-D10); NA when no unit has two times.
# u and t sorted by unit and time.
panelreg_period <- function(u, t) {
  n <- length(u)
  if (n < 2) return(NA_real_)
  same <- u[-1] == u[-n]
  d <- round((t[-1] - t[-n])[same])
  d <- d[d > 0]
  if (length(d) == 0) return(NA_real_)
  Reduce(panelreg_gcd, d)
}

# The Panel Summary. gap_row marks a row whose previous row in its unit is
# more than one period earlier
panelreg_summary <- function(u, t, period) {
  n_units <- max(u)
  Ti <- tabulate(u, n_units)
  N <- length(u)
  first <- c(TRUE, u[-1] != u[-N])
  step <- c(NA, t[-1] - t[-N])
  gap_row <- !first & !is.na(period) & step > period + 1e-9
  n_times <- length(unique(t))
  list(units = n_units, n_rows = N, T_min = min(Ti), T_mean = mean(Ti), T_max = max(Ti),
       gaps = length(unique(u[gap_row])), gap_rows = sum(gap_row), singletons = sum(Ti == 1),
       period = period, balanced = all(Ti == n_times), equal_T = length(unique(Ti)) == 1, Ti = Ti)
}

# Unit means of the columns of X (n_units rows), and their expansion to rows
panelreg_unit_means <- function(X, u, Ti) rowsum(X, u, reorder = TRUE) / Ti
panelreg_demean <- function(X, u, Ti) X - panelreg_unit_means(X, u, Ti)[u, , drop = FALSE]

# Columns with variation within some unit (the time-varying columns)
panelreg_varies_within <- function(X, u, Ti) {
  if (ncol(X) == 0) return(logical(0))
  Xd <- panelreg_demean(X, u, Ti)
  scale <- pmax(1, apply(abs(X), 2, max))
  apply(abs(Xd), 2, max) > 1e-10 * scale
}

# OLS (weighted when w is given), the identified columns chosen as lm() and
# collinear_columns() choose them (pivoted QR, tolerance 1e-7: the later of
# two collinear columns is dropped). Returns b, the inverse cross-product,
# the residuals, the kept column names and the dropped ones.
panelreg_ols <- function(y, X, w = NULL) {
  sw <- if (is.null(w)) 1 else sqrt(w)
  if (ncol(X) == 0) {
    return(list(b = setNames(numeric(0), character(0)), XtXi = matrix(0, 0, 0), e = y, X = X, omitted = character(0)))
  }
  q <- qr(X * sw, tol = 1e-7, LAPACK = FALSE)
  keep <- sort(q$pivot[seq_len(q$rank)])
  Xk <- X[, keep, drop = FALSE]
  XtXi <- chol2inv(chol(crossprod(Xk * sw)))
  dimnames(XtXi) <- list(colnames(Xk), colnames(Xk))
  b <- drop(XtXi %*% crossprod(Xk * sw, y * sw))
  names(b) <- colnames(Xk)
  list(b = b, XtXi = XtXi, e = drop(y - Xk %*% b), X = Xk, omitted = setdiff(colnames(X), colnames(Xk)))
}

# The cluster-robust sandwich q B (sum_g s_g s_g') B, the scores w e x summed
# by unit (G by p, never N by N)
panelreg_sandwich <- function(X, e, u, XtXi, q, w = NULL) {
  s <- X * (e * (if (is.null(w)) 1 else w))
  m <- crossprod(rowsum(s, u, reorder = FALSE))
  V <- q * XtXi %*% m %*% XtXi
  dimnames(V) <- dimnames(XtXi)
  V
}

# The Wald chi-squared of a set of coefficients
panelreg_wald <- function(b, V, which) {
  which <- intersect(which, names(b))
  if (length(which) == 0) return(list(stat = NA_real_, df = 0L, p = NA_real_))
  bb <- b[which]
  # The other analyses' rank rule (RELEASE_1_0_PLAN.md, R3, N2): with few
  # clusters the cluster-robust variance of the tested coefficients is not
  # of full rank, and the statistic is blank, with its rank for the footnote
  r <- vcov_rank(V[which, which, drop = FALSE])
  if (r < length(which)) return(list(stat = NA_real_, df = length(which), p = NA_real_, rank = r))
  stat <- wald_quad(bb, V[which, which, drop = FALSE])
  list(stat = stat, df = length(which), p = stats::pchisq(stat, length(which), lower.tail = FALSE))
}

# The squared correlation, 0 when either side does not vary (Stata's rule)
panelreg_r2corr <- function(a, b) {
  if (length(a) < 2 || stats::sd(a) < 1e-8 || stats::sd(b) < 1e-8) return(0)
  stats::cor(a, b)^2
}

# First differences: the rows whose previous row is the same unit one period
# earlier. dcols are differenced; lcols (time dummies) enter in levels
panelreg_fd_rows <- function(u, t, period) {
  N <- length(u)
  if (is.na(period) || N < 2) return(logical(N))
  c(FALSE, u[-1] == u[-N] & abs(t[-1] - t[-N] - period) < 1e-9)
}
