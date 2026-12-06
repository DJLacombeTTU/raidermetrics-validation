# ordreg_margins.R
#
# Marginal effects and predicted probabilities for ordreg_fit()
# (ORDINAL_SPEC.md, Section 1, Marginal effects), for every outcome category,
# each with its analytic Jacobian J and the delta-method variance J V J'
# (binreg_delta_table()). No numerical differentiation. Base R only.
#
# X holds the identified slope columns, labeled by term key; theta =
# (beta, kappa); w the weights (all 1 when unweighted), W = sum(w). For
# category j, u_j = kappa_j - eta and l_j = kappa_{j-1} - eta, with
# kappa_0 = -Inf and kappa_J = +Inf, and P_j = F(u_j) - F(l_j). The
# generalized model's versions follow ordreg_fill_rows().

# f and f', zero at an infinite argument
ordreg_pdf <- function(t, link) ifelse(is.finite(t), binreg_pdf(t, link), 0)
ordreg_dpdf <- function(t, link) ifelse(is.finite(t), binreg_dpdf(t, link), 0)

# Category j's bounds, probabilities and their pieces at each row of X
ordreg_category <- function(X, theta, j, J, link) {
  k <- ncol(X)
  eta <- if (k > 0) drop(X %*% theta[seq_len(k)]) else rep(0, nrow(X))
  ext <- c(-Inf, theta[k + seq_len(J - 1)], Inf)
  u <- ext[j + 1] - eta
  l <- ext[j] - eta
  list(p = exp(ordreg_log_prob(u, l, link)), fu = ordreg_pdf(u, link), fl = ordreg_pdf(l, link),
       du = ordreg_dpdf(u, link), dl = ordreg_dpdf(l, link))
}

# The Jacobian row of a weighted average of P_j over the rows of X:
#   dP_j / d beta = -x (f(u_j) - f(l_j)),  dP_j / d kappa_j = f(u_j),
#   dP_j / d kappa_{j-1} = -f(l_j)
ordreg_prob_jacobian <- function(X, cj, w, j, J) {
  W <- sum(w)
  g <- c(-colSums(X * (w * (cj$fu - cj$fl))) / W, numeric(J - 1))
  k <- ncol(X)
  if (j <= J - 1) g[k + j] <- sum(w * cj$fu) / W
  if (j >= 2) g[k + j - 1] <- -sum(w * cj$fl) / W
  g
}

# The key of a margin: the outcome's index, then the term's key
ordreg_margin_key <- function(j, key) paste0("out:", j, ":", key)

# The table rows of a margin family: each template row (key, label, type,
# variable, level, omit_reason) for each category, with the estimates of
# `table` by margin key. A row without an estimate is omitted, with the
# template's reason. Rows are ordered by term, then category.
ordreg_fill_rows <- function(rows, table, labels) {
  J <- length(labels)
  out <- list()
  for (i in seq_len(nrow(rows))) {
    for (j in seq_len(J)) {
      r <- rows[i, c("key", "label", "type", "variable", "level")]
      r$term_key <- r$key
      r$key <- ordreg_margin_key(j, rows$key[i])
      r$outcome <- j
      r$outcome_label <- labels[j]
      m <- match(r$key, table$key)
      for (col in c("estimate", "se", "z", "p", "lower", "upper")) r[[col]] <- table[[col]][m]
      r$omitted <- is.na(m)
      r$omit_reason <- if (is.na(m)) (if (is.na(rows$omit_reason[i])) "collinear" else rows$omit_reason[i]) else NA_character_
      out[[length(out) + 1]] <- r
    }
  }
  if (!length(out)) {
    return(data.frame(key = character(0), label = character(0), type = character(0), variable = character(0),
                      level = character(0), term_key = character(0), outcome = integer(0), outcome_label = character(0),
                      estimate = numeric(0), se = numeric(0), z = numeric(0), p = numeric(0), lower = numeric(0),
                      upper = numeric(0), omitted = logical(0), omit_reason = character(0), stringsAsFactors = FALSE))
  }
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  res
}

# The generalized model (the last kv columns of X vary across thresholds;
# theta and ordreg_coef_index() as in ordreg_ml.R). Category j's probability
# P_j = F(lambda_j) - F(lambda_{j-1}) is signed: it is negative for a row
# whose cumulative curves cross at j (recommendation 9). With b_cj the
# coefficient of column c at threshold j (b_c0 = b_cJ = 0) and a_j = d
# lambda_j / d theta (-x_c at b_cj, 1 at kappa_j):
#   dP_j / d theta = f(lambda_j) a_j - f(lambda_{j-1}) a_{j-1};
#   a covariate's effect on category j is -b_cj f(lambda_j) + b_c,j-1 f(lambda_{j-1}),
#   with Jacobian -f(lambda_j) e(b_cj) - b_cj f'(lambda_j) a_j
#   + f(lambda_{j-1}) e(b_c,j-1) + b_c,j-1 f'(lambda_{j-1}) a_{j-1}.

# Category j's bounds, signed probability, and f, f' at both bounds
ordreg_category_gen <- function(X, theta, j, J, link, kv) {
  ext <- cbind(-Inf, ordreg_lambda(theta, X, J, kv), Inf)
  u <- ext[, j + 1]
  l <- ext[, j]
  mag <- exp(ordreg_log_prob(pmax(u, l), pmin(u, l), link))
  list(p = ifelse(u >= l, mag, -mag), fu = ordreg_pdf(u, link), fl = ordreg_pdf(l, link),
       du = ordreg_dpdf(u, link), dl = ordreg_dpdf(l, link))
}

# The index of every column's coefficient at threshold j
ordreg_coef_indices <- function(j, kp, kv) vapply(seq_len(kp + kv), function(c) ordreg_coef_index(c, j, kp, kv), 0)

# The Jacobian row of a weighted average of P_j over the rows of X
ordreg_prob_jacobian_gen <- function(X, cj, w, j, J, kp, kv) {
  W <- sum(w)
  g <- numeric(kp + kv * (J - 1) + J - 1)
  if (j <= J - 1) {
    i <- ordreg_coef_indices(j, kp, kv)
    g[i] <- g[i] - colSums(X * (w * cj$fu)) / W
    g[ordreg_kappa_index(j, kp, kv, J)] <- sum(w * cj$fu) / W
  }
  if (j >= 2) {
    i <- ordreg_coef_indices(j - 1, kp, kv)
    g[i] <- g[i] + colSums(X * (w * cj$fl)) / W
    g[ordreg_kappa_index(j - 1, kp, kv, J)] <- -sum(w * cj$fl) / W
  }
  g
}

# The predictions of ordreg_fit() for the effects machinery
# (R/terms_effects.R; INTERACTIONS_SPEC.md, Section 3.2): each category's
# probability P_j a scale (out1 .. outJ), its weighted average over a design
# and, given the derivative rows D, the weighted average of its derivative,
# each with its Jacobian in theta. The proportional odds model: 1.0.0's
# ordreg_effects() with beta_v replaced by d = D beta and e_v by D
ordreg_te_model <- function(theta, k, J, link) {
  p <- k + J - 1
  b <- theta[seq_len(k)]
  stack <- function(r) list(est = vapply(r, function(x) x$est, 0), J = do.call(rbind, lapply(r, function(x) x$J)))
  list(
    S = J, scales = paste0("out", seq_len(J)),
    pred = function(Xs, w, st = NULL) {
      X <- Xs$x
      W <- sum(w)
      stack(lapply(seq_len(J), function(j) {
        cj <- ordreg_category(X, theta, j, J, link)
        list(est = sum(w * cj$p) / W, J = ordreg_prob_jacobian(X, cj, w, j, J))
      }))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      D <- Ds$x
      d <- drop(D %*% b)
      W <- sum(w)
      stack(lapply(seq_len(J), function(j) {
        cj <- ordreg_category(X, theta, j, J, link)
        g <- numeric(p)
        g[seq_len(k)] <- colSums(D * (w * (cj$fl - cj$fu))) / W - colSums(X * (w * d * (cj$dl - cj$du))) / W
        if (j <= J - 1) g[k + j] <- -sum(w * d * cj$du) / W
        if (j >= 2) g[k + j - 1] <- sum(w * d * cj$dl) / W
        list(est = sum(w * d * (cj$fl - cj$fu)) / W, J = g)
      }))
    }
  )
}

# The generalized model: the coefficients at threshold t, beta_t (a varying
# column's its own, every other column's shared), d_t = D beta_t; category
# j's derivative -d_j f(lambda_j) + d_(j-1) f(lambda_(j-1)), 1.0.0's
# ordreg_effects_gen() with b_cj replaced by d_j
ordreg_te_model_gen <- function(theta, kp, kv, J, link) {
  p <- kp + kv * (J - 1) + J - 1
  stack <- function(r) list(est = vapply(r, function(x) x$est, 0), J = do.call(rbind, lapply(r, function(x) x$J)))
  list(
    S = J, scales = paste0("out", seq_len(J)),
    pred = function(Xs, w, st = NULL) {
      X <- Xs$x
      W <- sum(w)
      stack(lapply(seq_len(J), function(j) {
        cj <- ordreg_category_gen(X, theta, j, J, link, kv)
        list(est = sum(w * cj$p) / W, J = ordreg_prob_jacobian_gen(X, cj, w, j, J, kp, kv))
      }))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      D <- Ds$x
      W <- sum(w)
      stack(lapply(seq_len(J), function(j) {
        cj <- ordreg_category_gen(X, theta, j, J, link, kv)
        g <- numeric(p)
        e <- 0
        if (j <= J - 1) {
          i <- ordreg_coef_indices(j, kp, kv)
          dj <- drop(D %*% theta[i])
          e <- e - sum(w * cj$fu * dj) / W
          g[i] <- g[i] - colSums(D * (w * cj$fu)) / W + colSums(X * (w * cj$du * dj)) / W
          kk <- ordreg_kappa_index(j, kp, kv, J)
          g[kk] <- g[kk] - sum(w * cj$du * dj) / W
        }
        if (j >= 2) {
          i <- ordreg_coef_indices(j - 1, kp, kv)
          dl <- drop(D %*% theta[i])
          e <- e + sum(w * cj$fl * dl) / W
          g[i] <- g[i] + colSums(D * (w * cj$fl)) / W - colSums(X * (w * cj$dl * dl)) / W
          kk <- ordreg_kappa_index(j - 1, kp, kv, J)
          g[kk] <- g[kk] + sum(w * cj$dl * dl) / W
        }
        list(est = e, J = g)
      }))
    }
  )
}

# The AME, MEM and predicted probabilities of either ordered model through
# the record, and the extra tables (te_extras(): no turning points,
# turning_point_not_monotone, decision 10)
ordreg_terms_effects <- function(tes, model, theta, V, z_crit, labels, opts, test_type, lr_refit, ll,
                                 key_index = function(keys) match(keys, names(theta))) {
  K <- length(theta)
  key_of <- function(j, key) ordreg_margin_key(j, key)
  out <- list(notes = list())
  ame <- te_items_flat(te_effect_items(tes$ctx, model, tes$st_data, tes$mv$covs, tes$finfo), K, key_of)
  mem <- te_items_flat(te_effect_items(tes$ctx, model, tes$st_means, tes$mv$covs, tes$finfo), K, key_of)
  pm <- te_items_flat(te_pm_items(tes$ctx, model, tes$st_data, tes$finfo), K, key_of)
  ame_t <- binreg_delta_table(ame$est, ame$J, V, z_crit)
  mem_t <- binreg_delta_table(mem$est, mem$J, V, z_crit)
  pm_t <- binreg_delta_table(pm$est, pm$J, V, z_crit)
  out$ame <- te_mark_blank(ordreg_fill_rows(tes$slope_rows, ame_t$table, labels), ame$blank, "term_key")
  out$mem <- te_mark_blank(ordreg_fill_rows(tes$slope_rows, mem_t$table, labels), mem$blank, "term_key")
  out$pred_probs <- te_mark_blank(ordreg_fill_rows(tes$pm_rows, pm_t$table, labels), pm$blank, "term_key")
  out$ame_vcov <- ame_t$vcov
  out$mem_vcov <- mem_t$vcov
  out$pm_vcov <- pm_t$vcov
  out$mem_at <- te_design(tes$ctx, tes$st_means)$x[1, ]
  for (blk in list(list("ame", ame$blank), list("mem", mem$blank), list("pred_probs", pm$blank))) {
    if (length(blk[[2]])) out$notes[[length(out$notes) + 1]] <- rm_note("effect_not_identified", block = blk[[1]], items = blk[[2]])
  }
  ex <- te_extras(tes$ctx, model, tes$record, opts, tes$mv$covs, tes$mv$factors, tes$finfo, theta, V, z_crit,
                  scales = model$scales, key_index = key_index, monotone = FALSE, analysis = "ordered",
                  test_type = test_type, lr_refit = lr_refit, ll = ll)
  out$extra <- ex$extra
  out$notes <- c(out$notes, ex$notes)
  if (te_has_terms(tes$record)) out$extra$mem_means <- te_mem_means(tes$ctx, tes$mv$covs, tes$mv$factors)
  out
}