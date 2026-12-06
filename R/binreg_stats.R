# binreg_stats.R
#
# Fit statistics for binreg_fit() (LOGIT_SPEC.md, Section 1, Inference and
# Classification, AUC and information criteria): the model test, the
# classification table and the AUC. Base R only.

# The model test on the q = k - 1 slopes, following Stata's logit and probit:
#   no slopes:            LR chi2 = 0 on 0 df under OIM, a missing Wald chi2
#                         on 0 df otherwise; p missing; note no_slopes
#   OIM:                  LR = 2 (ll - ll0) on q df
#   robust or clustered:  Wald b_s' V_ss^-1 b_s on q df when V has full rank
#                         k; otherwise missing, on max(rank(V) - 1, 0) df,
#                         with note wald_unavailable_rank
binreg_model_test <- function(seType, b, V, ll, ll0) {
  k <- length(b)
  q <- k - 1L
  type <- if (seType == "oim") "LR" else "Wald"
  if (q == 0) {
    return(list(chi2 = if (type == "LR") 0 else NA_real_, df = 0L, p = NA_real_, type = type,
                note = rm_note("no_slopes")))
  }
  if (type == "LR") {
    chi2 <- 2 * (ll - ll0)
    return(list(chi2 = chi2, df = q, p = stats::pchisq(chi2, q, lower.tail = FALSE), type = type, note = NULL))
  }
  r <- vcov_rank(V)
  if (r < k) {
    return(list(chi2 = NA_real_, df = max(r - 1L, 0L), p = NA_real_, type = type,
                note = rm_note("wald_unavailable_rank", rank = r, k = k)))
  }
  slopes <- seq_len(k)[-1]
  bs <- b[slopes]
  chi2 <- wald_quad(bs, V[slopes, slopes, drop = FALSE])
  list(chi2 = chi2, df = q, p = stats::pchisq(chi2, q, lower.tail = FALSE), type = type, note = NULL)
}

# The classification table at a cutoff: a row is classified as the event
# when its fitted probability is at least the cutoff. The four counts and
# the nine percentages Stata's estat classification reports (NA when a
# denominator is zero).
binreg_classification <- function(p, y, cutoff) {
  pos <- p >= cutoff
  tp <- sum(y == 1 & pos)
  fn <- sum(y == 1 & !pos)
  fp <- sum(y == 0 & pos)
  tn <- sum(y == 0 & !pos)
  pct <- function(a, b) if (b > 0) 100 * a / b else NA_real_
  list(
    cutoff = cutoff, tp = tp, fn = fn, fp = fp, tn = tn,
    correct = pct(tp + tn, length(y)),
    sensitivity = pct(tp, tp + fn), specificity = pct(tn, tn + fp),
    false_pos_true_neg = pct(fp, tn + fp), false_neg_true_pos = pct(fn, tp + fn),
    ppv = pct(tp, tp + fp), npv = pct(tn, tn + fn),
    false_pos_classified_pos = pct(fp, tp + fp), false_neg_classified_neg = pct(fn, tn + fn)
  )
}

# The area under the ROC curve from average ranks: the Mann-Whitney
# statistic, with ties between an event and a non-event counted as 1/2
binreg_auc <- function(p, y) {
  r <- rank(p, ties.method = "average")
  n1 <- sum(y == 1)
  n0 <- sum(y == 0)
  (sum(r[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}
