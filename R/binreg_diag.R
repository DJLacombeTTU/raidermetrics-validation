# binreg_diag.R
#
# Binary Regression's ROC area with DeLong's standard error, the ROC curve's
# points and the Hosmer-Lemeshow test (DIAGNOSTICS_SPEC.md, Section 4.3),
# new in 1.2.0 (phase V3): internal functions on binreg_diag_design()'s
# design (R/diag_link.R), returning values and footnote codes, never text
# (hard rule 6). Base R and stats only. Both are blank under probability
# weights, with diag_weights (Stata's roctab, lroc and estat gof refuse
# them: Q-B1, Q-B2), and change with no SE type (Q-B1).

# The area under the ROC curve (the Mann-Whitney form, ties counted 1/2),
# DeLong, DeLong and Clarke-Pearson's (1988) variance
#   Var = s^2_10 / n1 + s^2_01 / n0,
# V10_i = (#{non-events below p_i} + #{equal}/2) / n0 for each event i,
# V01_j = (#{events above p_j} + #{equal}/2) / n1 for each non-event j, the
# sample variances with divisor n - 1; the interval area +- z SE at the
# confidence level, clipped to [0, 1] (Stata's roctab, Q-B2); and the ROC
# curve's points, sensitivity and 1 - specificity at each distinct
# predicted probability as the cutoff (p >= c), highest first.
binreg_diag_roc <- function(dd, ciWidth = 95) {
  if (dd$weighted) {
    return(list(area = NA_real_, se = NA_real_, lower = NA_real_, upper = NA_real_, n1 = NA_integer_, n0 = NA_integer_,
                points = data.frame(cutoff = numeric(0), sens = numeric(0), fpr = numeric(0)), notes = list(rm_note("diag_weights"))))
  }
  y <- dd$y
  p <- dd$p
  a <- p[y == 1]
  b <- p[y == 0]
  n1 <- length(a)
  n0 <- length(b)
  ob <- sort(b)
  oa <- sort(a)
  lt <- findInterval(a, ob, left.open = TRUE)
  le <- findInterval(a, ob)
  V10 <- (lt + 0.5 * (le - lt)) / n0
  gt <- n1 - findInterval(b, oa)
  ge <- n1 - findInterval(b, oa, left.open = TRUE)
  V01 <- (gt + 0.5 * (ge - gt)) / n1
  area <- mean(V10)
  se <- sqrt(sum((V10 - area)^2) / (n1 - 1) / n1 + sum((V01 - area)^2) / (n0 - 1) / n0)
  z <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)
  u <- sort(unique(p), decreasing = TRUE)
  # sensitivity and 1 - specificity at each cutoff, by cumulative counts
  k <- match(p, u)
  c1 <- cumsum(tabulate(k[y == 1], length(u)))
  c0 <- cumsum(tabulate(k[y == 0], length(u)))
  list(area = area, se = se, lower = max(area - z * se, 0), upper = min(area + z * se, 1), n1 = n1, n0 = n0,
       points = data.frame(cutoff = u, sens = c1 / n1, fpr = c0 / n0), notes = list())
}

# Hosmer and Lemeshow's test and its groups table (DIAGNOSTICS_SPEC.md,
# Section 4.3; Hosmer and Lemeshow 1980, Communications in Statistics:
# Theory and Methods 9: 1043-1069). The rows are grouped on the quantiles of
# the fitted probabilities, as the Stata 19 manual defines them: [R] estat
# gof, "Methods and formulas" (p. 759), the groups closed on the right; and
# [D] pctile, "Methods and formulas" (p. 783), the default percentile at
# 100 k / G for k = 1, ..., G - 1 and xtile's categories between successive
# percentiles, an empty category formed when two percentiles are equal (its
# rows then fall in the category below), so tied probabilities share a
# group. The percentile's position N k / G is evaluated exactly in whole
# numbers, since its whole-number case (the average of two adjacent ordered
# values) is the usual one when G divides N. Empty categories are not
# groups. Each group's cutoff is its upper percentile, the last group's the
# largest fitted probability. The statistic sums (O - E)^2 / (E (1 - E / n))
# over the m groups formed, on m - 2 df; fewer than three groups leave it
# blank (hl_few_groups), as do probability weights (diag_weights).
# Rewritten in 1.4.1 (phase Q1) from those sources.
binreg_diag_hl <- function(dd, groups = 10L) {
  empty <- data.frame(group = integer(0), cutoff = numeric(0), obs1 = numeric(0), exp1 = numeric(0),
                      obs0 = numeric(0), exp0 = numeric(0), total = numeric(0))
  if (dd$weighted) {
    return(list(stat = NA_real_, df = NA_integer_, p = NA_real_, groups = NA_integer_, table = empty,
                notes = list(rm_note("diag_weights"))))
  }
  G <- as.integer(groups)
  y <- dd$y
  p <- dd$p
  N <- as.numeric(length(p))
  sorted <- sort(p)
  # the percentiles: the first ordered position past P = N k / G, or the
  # mean of positions P and P + 1 when P is whole (exact in doubles, as
  # N k < 2^53)
  Nk <- N * seq_len(G - 1L)
  pos <- Nk %/% G + 1
  whole <- Nk %% G == 0
  pct <- ifelse(whole, (sorted[pmax(pos - 1, 1)] + sorted[pos]) / 2, sorted[pos])
  # xtile's category: one more than the number of percentiles below the value
  category <- findInterval(p, pct, left.open = TRUE) + 1L
  formed <- sort(unique(category))
  m <- length(formed)
  if (m < 3L) {
    return(list(stat = NA_real_, df = NA_integer_, p = NA_real_, groups = m, table = empty,
                notes = list(rm_note("hl_few_groups", groups = m))))
  }
  g <- match(category, formed)
  sums <- rowsum(cbind(1, y, p), g, reorder = TRUE)
  total <- unname(sums[, 1])
  obs1 <- unname(sums[, 2])
  exp1 <- unname(sums[, 3])
  cutoff <- c(pct, max(p))[formed]
  cutoff[m] <- max(p)
  stat <- sum((obs1 - exp1)^2 / (exp1 * (1 - exp1 / total)))
  df <- m - 2L
  list(stat = stat, df = df, p = stats::pchisq(stat, df, lower.tail = FALSE), groups = m,
       table = data.frame(group = seq_len(m), cutoff = cutoff, obs1 = obs1, exp1 = exp1, obs0 = total - obs1,
                          exp0 = total - exp1, total = total),
       notes = list())
}
