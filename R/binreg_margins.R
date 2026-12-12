# binreg_margins.R
#
# Marginal effects and odds ratios for binreg_fit() (LOGIT_SPEC.md, Section 1,
# Marginal effects and Odds ratios), each with its analytic Jacobian J and
# delta-method variance J V J'. No numerical differentiation. Base R only.
#
# X holds the identified columns, labeled by term key, b the estimates, V
# their variance and w the weights (all 1 when unweighted), W = sum(w).
# x^(l) is a row with the factor's level columns set to level l, x^(0) with
# them all zero (the reference level).

binreg_cdf <- function(eta, link) if (link == "logit") stats::plogis(eta) else stats::pnorm(eta)
binreg_pdf <- function(eta, link) if (link == "logit") stats::dlogis(eta) else stats::dnorm(eta)
# The derivative of the density
binreg_dpdf <- function(eta, link) {
  if (link == "logit") stats::dlogis(eta) * (1 - 2 * stats::plogis(eta)) else -eta * stats::dnorm(eta)
}

# Rows of X with factor v set to level `lev` (NULL for the reference)
binreg_set_level <- function(X, cols, key = NULL) {
  X[, cols] <- 0
  if (!is.null(key)) X[, key] <- 1
  X
}

# The effects of binreg_fit() and fracreg_fit() through the term engine's
# record (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9; te_single_effects() in
# R/terms_effects.R), on Pr(y = 1) or E(y | x) = F(x'b)
binreg_terms_effects <- function(prep, terms, s, pl, data, id_keys, X1, b, V, w, link, z_crit, opts,
                                 test_type = "wald", lr_refit = NULL, ll = NA_real_) {
  te_single_effects(prep, terms, s, pl$s, data, pl$perfect, id_keys, X1, b, V, w, binreg_te_model(b, link), z_crit,
                    opts, test_type, lr_refit, ll, ratio = link == "logit")
}
# z inference for estimates with Jacobian J against V
binreg_delta_table <- function(est, J, V, z_crit) {
  Vm <- J %*% V %*% t(J)
  se <- sqrt(pmax(diag(Vm), 0))
  z <- est / se
  # a standard error zero to numerical precision: no test (R/terms_effects.R)
  z[se_zero_numerical(J, V, diag(Vm))] <- NA_real_
  dimnames(Vm) <- list(names(est), names(est))
  list(table = data.frame(key = names(est), estimate = unname(est), se = unname(se), z = unname(z),
                          p = unname(2 * stats::pnorm(-abs(z))),
                          lower = unname(est - z_crit * se), upper = unname(est + z_crit * se),
                          stringsAsFactors = FALSE),
       vcov = Vm)
}

# Odds ratios (logit): exp(b), SE exp(b) se, the interval exp(lower, upper);
# z and p are those of b
binreg_odds_ratios <- function(coefs) {
  out <- coefs
  out$estimate <- exp(coefs$estimate)
  out$se <- exp(coefs$estimate) * coefs$se
  out$lower <- exp(coefs$lower)
  out$upper <- exp(coefs$upper)
  out
}
