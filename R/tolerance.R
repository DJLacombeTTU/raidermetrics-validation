# tolerance.R
#
# The module's rule for values computed in floating point (1.5.1; the
# owner's decisions of 2026-12-12, MANUAL_SPEC.md Section 35). A value meant
# to be whole, or equal to another value, or at a boundary, can land one
# unit in the last place away from it when it is computed: 29 rebuilt from a
# rate as 29.000000000000004; an upper bound computed as 0.1 + 0.2 against a
# lower bound typed as 0.3; a share of 0 computed as 0.3 - 0.1 - 0.2 =
# -5.6e-17. A value within the tolerance is replaced by the whole number,
# the shared value or the boundary (it is "snapped"), and that value is used
# from there on, so every later step sees exact data. A value outside the
# tolerance is used as given. Two tiers, each with its reason:
#
# 1. Whole numbers and equal values: within rm_tol * max(1, |value|),
#    rm_tol = 1e-9. Counts, a numeric ordered or multinomial outcome, the
#    panel time (on the scale 1, its own check: panelreg_fit()), the panel
#    weights within a unit, interval point bounds and a numeric bracket
#    code. These values are whole, or equal, by their meaning: a count of
#    29.0000000001 or a bound pair 1e-12 apart is computed data, not a real
#    difference, so a tolerance far above rounding noise and far below any
#    real difference fits. It is the panel time's rule put on the value's
#    scale.
#
# 2. Boundaries: within rm_tol_boundary * max(1, |boundary|, max |x|),
#    rm_tol_boundary = 64 * .Machine$double.eps (about 1.4e-14), max |x|
#    over the analysis sample of the variable being checked. Fractional's 0
#    and 1, Tobit's limits, Truncated Regression's truncation points, and
#    the log's domain at 0 (the variable being logged). A value near a
#    boundary can be genuine data: a share of 1.667e-10 is a real share
#    (sim_fractional, row 1801), and a positive value of 1e-10 under a log
#    is a real value. So only rounding noise is snapped: the error of a
#    computed result is a few units in the last place of the numbers it was
#    computed from, which max(1, |boundary|, max |x|) stands for.
#
# Base R only.

rm_tol <- 1e-9
rm_tol_boundary <- 64 * .Machine$double.eps

# Tier 1. Whether each x lies within the tolerance of target (recycled), on
# the scale max(1, |x|) unless one is given. A missing or infinite value is
# never near.
rm_near <- function(x, target, scale = pmax(1, abs(x))) {
  ok <- is.finite(x) & is.finite(target)
  ok & abs(x - target) <= rm_tol * scale
}

# Tier 1. x with each value near a whole number replaced by that whole number
rm_snap_whole <- function(x, scale = pmax(1, abs(x))) {
  r <- round(x)
  near <- rm_near(x, r, scale)
  x[near] <- r[near]
  x
}

# Tier 2. x (the analysis sample of one variable) with each value within
# rm_tol_boundary * max(1, |boundary|, max |x|) of the boundary (one finite
# number) replaced by it; missing and infinite values are left as they are
rm_snap_boundary <- function(x, boundary) {
  fin <- is.finite(x)
  scale <- max(1, abs(boundary), abs(x[fin]))
  near <- fin & abs(x - boundary) <= rm_tol_boundary * scale
  x[near] <- boundary
  x
}
