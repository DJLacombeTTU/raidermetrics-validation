# mnreg_margins.R
#
# Marginal effects and predictive margins for mnreg_fit(), the multinomial
# logit and probit (MULTINOMIAL_SPEC.md, Section 1, Marginal effects), for every outcome
# category, each with its analytic Jacobian and the delta-method variance
# J V J' (binreg_delta_table()). No numerical differentiation. Base R only.
#
# X holds the identified columns, the intercept first, labeled by term key;
# theta the coefficients of the non-base categories (mnreg_ml.R), w the
# weights (all 1 unweighted), W = sum(w). With P_ij the probability of
# category j and beta_r the coefficients of category r (beta_base = 0):
#   d P_ij / d beta_r = P_ij (delta_jr - P_ir) x_i;
#   a covariate m's effect on category j is P_ij (beta_jm - bbar_im), with
#   bbar_im = sum_l P_il beta_lm, and its derivative in beta_r is
#   (beta_jm - bbar_im) P_ij (delta_jr - P_ir) x_i
#     + P_ij (delta_jr - P_ir) e_m - P_ij P_ir (beta_rm - bbar_im) x_i;
#   a factor level's effect is the discrete change P_j(x^(l)) - P_j(x^(0)).
# For the probit (link "probit"), with p_jr = d P_j / d eta_r per row (eta_r =
# x' beta_r, beta_base = 0; mnreg_probit_prob_parts()):
#   a covariate m's effect on category j is sum_r p_jr beta_rm, and its
#   derivative in beta_s is sum_r (d p_jr / d eta_s) beta_rm x_i + p_js e_m;
#   d P_ij / d beta_s = p_js x_i.
# Keys follow ordreg_margin_key(): "out:<j>:<term key>".

# The probabilities at the rows of X, and the weighted average over the rows
# of d P_j / d theta, for every category j: a J x q matrix
mnreg_prob_parts <- function(X, theta, w, J, base) {
  k <- ncol(X)
  B <- mnreg_B(theta, k, J, base)
  P <- exp(mnreg_log_probs(X, B))
  eqs <- setdiff(seq_len(J), base)
  W <- sum(w)
  dP <- t(vapply(seq_len(J), function(j) {
    unlist(lapply(eqs, function(r) colSums(X * (w * P[, j] * ((j == r) - P[, r]))) / W), use.names = FALSE)
  }, numeric(length(eqs) * k)))
  list(P = P, B = B, dP = dP, eqs = eqs)
}

# The marginal effects on every category through the record (1.1.0,
# INTERACTIONS_SPEC.md, Sections 3.2 and 3.3): the AMEs with st the data's
# state, or the effects at the means with st the means row; rows ordered by
# term, then category (keys "out:<j>:<term key>"). Returns list(est, J,
# keys, blank). One call per table computed (test-mnreg-headless.R counts
# them: a table not shown is not computed)
mnreg_effects <- function(tes, model, st, K) {
  te_items_flat(te_effect_items(tes$ctx, model, st, tes$mv$covs, tes$finfo), K, ordreg_margin_key)
}

# Predictive margins: the average of P_j(x^(l)) for every level present of
# every factor, the reference included, and every category; keys use the
# level keys (term_key_fac(), also for the reference level)
mnreg_predictive_margins <- function(tes, model, K) {
  te_items_flat(te_pm_items(tes$ctx, model, tes$st_data, tes$finfo), K, ordreg_margin_key)
}
# The predictions of mnreg_fit() for the effects machinery
# (R/terms_effects.R; INTERACTIONS_SPEC.md, Section 3.2): each category's
# probability a scale (out1 .. outJ), its weighted average over a design and,
# given the derivative rows D, the weighted average of its derivative, with
# the Jacobian in theta. With db = D B (the derivative of each equation's
# index, D beta_r summed over every column containing the variable, product
# columns in every equation): the logit's P_j (db_j - sum_l P_l db_l), the
# probit's sum_r p_jr db_r; 1.0.0's mnreg_effects() with B[m, ] replaced by
# db and e_m by D
mnreg_te_model <- function(theta, k, J, base, link) {
  B <- mnreg_B(theta, k, J, base)
  eqs <- setdiff(seq_len(J), base)
  parts <- function(X, w, second = FALSE) {
    if (link == "logit") mnreg_prob_parts(X, theta, w, J, base) else mnreg_probit_prob_parts(X, theta, w, J, base, second = second)
  }
  list(
    S = J, scales = paste0("out", seq_len(J)),
    pred = function(Xs, w, st = NULL) {
      pp <- parts(Xs$x, w)
      W <- sum(w)
      list(est = vapply(seq_len(J), function(j) sum(w * pp$P[, j]) / W, 0), J = pp$dP)
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      D <- Ds$x
      W <- sum(w)
      pp <- parts(X, w, second = TRUE)
      db <- D %*% B
      rows <- lapply(seq_len(J), function(j) {
        if (link == "probit") {
          G <- pp$G[[j]]
          g <- unlist(lapply(eqs, function(s) {
            colSums(X * (w * rowSums(pp$H[[j]][, , s] * db))) / W + colSums(D * (w * G[, s])) / W
          }), use.names = FALSE)
          return(list(est = sum(w * rowSums(G * db)) / W, J = g))
        }
        P <- pp$P
        dbar <- rowSums(P * db)
        dj <- db[, j] - dbar
        g <- unlist(lapply(eqs, function(r) {
          a <- P[, j] * ((j == r) - P[, r])
          colSums(X * (w * (dj * a - P[, j] * P[, r] * (db[, r] - dbar)))) / W + colSums(D * (w * a)) / W
        }), use.names = FALSE)
        list(est = sum(w * P[, j] * dj) / W, J = g)
      })
      list(est = vapply(rows, function(r) r$est, 0), J = do.call(rbind, lapply(rows, function(r) r$J)))
    }
  )
}