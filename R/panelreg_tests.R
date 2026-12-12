# panelreg_tests.R
#
# The specification tests of panelreg_fit() (PANEL_SPEC.md, Section 1, "The
# tests"; Section 3, Specification Tests). The F test of the unit effects is
# panelreg_within()'s; the Mundlak test is a Wald test of the unit means
# (panelreg_wald()); the robust Hausman test is that Wald test with the
# cluster-robust variance (P2-D1). Here: the classic Hausman test and the
# Breusch-Pagan LM test. Base R only.

# The classic Hausman test with Stata's sigmamore: both variances scaled to
# the random-effects sigma (V_FE times (rmse_RE / sigma_e,FE)^2), over the
# coefficients the two fits share without the intercept; the generalized
# inverse by SVD of the difference scaled by the FE variance's diagonal,
# singular values below max x k x 1e-9 dropped (hausman.ado's MatGinv rule,
# applied to the scaled difference: a deliberate departure, R3 F7); df the
# rank. A negative statistic (the difference of the
# variances not positive semidefinite) is returned with status
# "not_positive_definite" and no p-value.
panelreg_hausman <- function(fe, re) {
  cm <- intersect(setdiff(names(fe$b), "intercept"), setdiff(names(re$b), "intercept"))
  if (length(cm) == 0) return(list(stat = NA_real_, df = 0L, p = NA_real_, status = "none"))
  V1 <- (re$rmse / fe$sigma_e)^2 * fe$V_model[cm, cm, drop = FALSE]
  # Scaled by the fixed-effects variance's diagonal before the SVD (the
  # owner's decision, RELEASE_1_0_PLAN.md, R3, F7; PANEL_SPEC.md, Section 1),
  # S (V_FE - V_RE) S with S = diag(V_FE)^(-1/2), and the difference d by S:
  # the same statistic when the difference has full rank, but the singular
  # values, and so the rank, no longer depend on the covariates' units.
  # hausman.ado's MatGinv works on the unscaled difference, where a covariate
  # multiplied by 1e-8 changed the test from 92.45 on 4 df to 58.22 on 1 df
  sc <- sqrt(diag(V1))
  sc[!is.finite(sc) | sc <= 0] <- 1
  D <- (V1 - re$V_model[cm, cm, drop = FALSE]) / outer(sc, sc)
  d <- (fe$b[cm] - re$b[cm]) / sc
  sv <- svd(D)
  tol <- max(sv$d) * length(cm) * 1e-9
  inv <- ifelse(sv$d > tol, 1 / sv$d, 0)
  stat <- drop(t(d) %*% (sv$v %*% diag(inv, length(inv)) %*% t(sv$u)) %*% d)
  rk <- sum(sv$d > tol)
  if (!is.finite(stat) || stat < 0 || rk == 0) {
    return(list(stat = stat, df = rk, p = NA_real_, status = "not_positive_definite"))
  }
  list(stat = stat, df = rk, p = stats::pchisq(stat, rk, lower.tail = FALSE), status = "ok")
}

# Breusch and Pagan's LM test for random effects, as xttest0 computes it
# (Baltagi and Li's form for unbalanced panels): from the pooled OLS
# residuals e, LM = N^2 / 2 A^2 / (sum T_i^2 - N), A = 1 - sum_i (sum_t
# e_it)^2 / sum e_it^2, with the one-sided (chi-bar-squared) p-value, half
# the chi-squared(1) tail. When sigma_u is estimated at 0, LM is 0 and p 1.
# The sign of the one-sided score of the LM test (Honda's form), A = 1 -
# sum_i (sum_t e_it)^2 / sum e_it^2: above 0 when the pooled residuals are
# negatively correlated within units, where the statistic's evidence does not
# point toward unit effects and its one-sided p-value does not apply. The
# statistic itself keeps xttest0's form (PANEL_SPEC.md PD7); the layer gives
# a Notice (D3f-S1-43; MANUAL_SPEC.md Section 10.11, item 5)
panelreg_lm_score_sign <- function(e, u) 1 - sum(rowsum(e, u, reorder = FALSE)^2) / sum(e^2)

panelreg_lm_test <- function(e, u, Ti, sigma_u) {
  if (sigma_u <= 0) return(list(stat = 0, df = 1L, p = 1))
  N <- length(e)
  A <- 1 - sum(rowsum(e, u, reorder = FALSE)^2) / sum(e^2)
  lm <- N^2 / 2 * A^2 / (sum(Ti^2) - N)
  list(stat = lm, df = 1L, p = stats::pchisq(lm, 1, lower.tail = FALSE) / 2)
}
