# limreg_margins.R
#
# The statistics of limreg_fit() (TOBIT_SPEC.md, Section 1, "Predictions and
# marginal effects") with their average marginal effects, marginal effects
# at the means and average predictions, each with an analytic Jacobian in
# (b, ln sigma) and its delta-method variance. No numerical differentiation.
# Base R only.
#
# With alpha_a = (a - mu)/sigma, alpha_b = (b - mu)/sigma (a, b the
# censoring limits for Tobit, the truncation limits for truncated
# regression; an infinite limit drops its terms), P = Phi(alpha_b) -
# Phi(alpha_a) and r_a = phi(alpha_a)/P, r_b = phi(alpha_b)/P:
#   xb     the latent mean mu
#   pr     P, the probability within the limits
#   e      mu + sigma lam, lam = r_a - r_b, the mean within the limits
#   ystar  a Phi(alpha_a) + b {1 - Phi(alpha_b)} + P (mu + sigma lam), the
#          observed (censored) mean
# limreg_stat() returns each with its derivatives in mu and s = ln sigma:
# m, m_mu, m_s, m_mumu, m_mus. Writing B = a0 r_a - b0 r_b, Q = a0^2 r_a -
# b0^2 r_b (a0, b0 the alphas, 0 at an infinite limit):
#   pr     m_mu = P lam / sigma, m_s = P B, m_mumu = P B / sigma^2,
#          m_mus = P (Q - lam) / sigma
#   e      m_mu = 1 + B - lam^2, m_s = sigma (lam + Q - lam B),
#          m_mumu = {(a0^2 - 1) r_a - (b0^2 - 1) r_b}/sigma - B lam/sigma -
#                   2 lam (B - lam^2)/sigma,
#          m_mus = (a0^3 - a0) r_a - (b0^3 - b0) r_b - B^2 - 2 lam (Q - lam B)
#   ystar  m_mu = P, m_s = sigma P lam, m_mumu = P lam / sigma, m_mus = P B

limreg_stat <- function(stat, mu, sigma, a, b) {
  n <- length(mu)
  za <- (a - mu) / sigma
  zb <- (b - mu) / sigma
  lp <- limreg_log_prob(rep_len(za, n), rep_len(zb, n))
  P <- exp(lp)
  ra <- if (is.finite(a)) exp(stats::dnorm(za, log = TRUE) - lp) else rep(0, n)
  rb <- if (is.finite(b)) exp(stats::dnorm(zb, log = TRUE) - lp) else rep(0, n)
  a0 <- if (is.finite(a)) za else rep(0, n)
  b0 <- if (is.finite(b)) zb else rep(0, n)
  lam <- ra - rb
  B <- a0 * ra - b0 * rb
  Q <- a0^2 * ra - b0^2 * rb
  zero <- rep(0, n)
  switch(stat,
    xb = list(m = mu, m_mu = rep(1, n), m_s = zero, m_mumu = zero, m_mus = zero),
    pr = list(m = P, m_mu = P * lam / sigma, m_s = P * B, m_mumu = P * B / sigma^2, m_mus = P * (Q - lam) / sigma),
    e = {
      ls <- Q - lam * B
      list(m = mu + sigma * lam, m_mu = 1 + B - lam^2, m_s = sigma * (lam + ls),
           m_mumu = ((a0^2 - 1) * ra - (b0^2 - 1) * rb) / sigma - B * lam / sigma - 2 * lam * (B - lam^2) / sigma,
           m_mus = (a0^3 - a0) * ra - (b0^3 - b0) * rb - B^2 - 2 * lam * ls)
    },
    ystar = {
      ta <- if (is.finite(a)) a * stats::pnorm(za) else zero
      tb <- if (is.finite(b)) b * stats::pnorm(zb, lower.tail = FALSE) else zero
      list(m = ta + tb + P * mu + sigma * P * lam, m_mu = P, m_s = sigma * P * lam, m_mumu = P * lam / sigma, m_mus = P * B)
    })
}

# Estimates and Jacobian rows (in theta = c(b, ln sigma)) of the marginal
# effects of one statistic: the AMEs with X the sample's rows and w their
# weights, or the effects at the means with X the one-row matrix of weighted
# column means and w = 1. A covariate's effect is the average of m_mu times
# b_j; a factor level's the average discrete change from the reference
# level, m(x^(l)) - m(x^(0)).
limreg_effects <- function(X, theta, w, stat, lim, covs, fcols) {
  k <- ncol(X)
  b <- theta[seq_len(k)]
  sigma <- exp(theta[[k + 1]])
  W <- sum(w)
  ev <- function(XX) limreg_stat(stat, drop(XX %*% b), sigma, lim[["lower"]], lim[["upper"]])
  est <- numeric(0)
  J <- matrix(0, 0, k + 1, dimnames = list(NULL, c(colnames(X), "lnsigma")))
  keys <- character(0)
  s0 <- ev(X)
  for (v in covs) {
    key <- term_key_cov(v)
    if (!(key %in% colnames(X))) next
    e_j <- as.numeric(colnames(X) == key)
    dm <- sum(w * s0$m_mu) / W
    est <- c(est, dm * b[[key]])
    J <- rbind(J, c(colSums(X * (w * s0$m_mumu)) / W * b[[key]] + dm * e_j, sum(w * s0$m_mus) / W * b[[key]]))
    keys <- c(keys, key)
  }
  for (v in names(fcols)) {
    cols <- fcols[[v]]
    X0 <- binreg_set_level(X, cols)
    e0 <- ev(X0)
    for (key in cols) {
      Xl <- binreg_set_level(X, cols, key)
      el <- ev(Xl)
      est <- c(est, sum(w * (el$m - e0$m)) / W)
      J <- rbind(J, c((colSums(Xl * (w * el$m_mu)) - colSums(X0 * (w * e0$m_mu))) / W, sum(w * (el$m_s - e0$m_s)) / W))
      keys <- c(keys, key)
    }
  }
  list(est = setNames(est, keys), J = J, keys = keys)
}

# The average prediction of one statistic, the mean of m over the rows, and
# its Jacobian row
limreg_average <- function(X, theta, w, stat, lim) {
  k <- ncol(X)
  s0 <- limreg_stat(stat, drop(X %*% theta[seq_len(k)]), exp(theta[[k + 1]]), lim[["lower"]], lim[["upper"]])
  W <- sum(w)
  list(est = c(average = sum(w * s0$m) / W),
       J = matrix(c(colSums(X * (w * s0$m_mu)) / W, sum(w * s0$m_s) / W), 1,
                  dimnames = list(NULL, c(colnames(X), "lnsigma"))))
}

# Every statistic's AMEs, MEMs and average prediction: a list by statistic of
# list(ame, mem, average) tables (binreg_delta_table() rows, the AME and MEM
# filled into the template rows by binreg_fill_rows()) and their variances
limreg_margins <- function(stats, X, theta, V, w, lim, covs, fcols, slope_rows, z_crit) {
  W <- sum(w)
  xbar <- matrix(colSums(X * w) / W, 1, dimnames = list(NULL, colnames(X)))
  out <- list()
  for (st in stats) {
    ame_e <- limreg_effects(X, theta, w, st, lim, covs, fcols)
    ame <- binreg_delta_table(ame_e$est, ame_e$J, V, z_crit)
    mem_e <- limreg_effects(xbar, theta, 1, st, lim, covs, fcols)
    mem <- binreg_delta_table(mem_e$est, mem_e$J, V, z_crit)
    av_e <- limreg_average(X, theta, w, st, lim)
    av <- binreg_delta_table(av_e$est, av_e$J, V, z_crit)
    out[[st]] <- list(ame = binreg_fill_rows(slope_rows, ame$table), mem = binreg_fill_rows(slope_rows, mem$table),
                      average = av$table, ame_vcov = ame$vcov, mem_vcov = mem$vcov)
  }
  out
}

# The prediction of limreg_fit() for the effects machinery (R/terms_effects.R;
# INTERACTIONS_SPEC.md, Section 3.2): each statistic of `stats` a scale, its
# weighted average over a design and, given the derivative rows D, the
# weighted average of m_mu D b, each with its Jacobian in (b, ln sigma):
# 1.0.0's limreg_effects() with b_j replaced by d = D b and e_j by D
limreg_te_model <- function(theta, k, stats, lim) {
  b <- theta[seq_len(k)]
  sigma <- exp(theta[[k + 1]])
  ev <- function(X, stat) limreg_stat(stat, drop(X %*% b), sigma, lim[["lower"]], lim[["upper"]])
  stack <- function(r) list(est = vapply(r, function(x) x$est, 0), J = do.call(rbind, lapply(r, function(x) x$J)))
  list(
    S = length(stats), scales = stats,
    pred = function(Xs, w, st = NULL) {
      X <- Xs$x
      W <- sum(w)
      stack(lapply(stats, function(s) {
        e <- ev(X, s)
        list(est = sum(w * e$m) / W, J = c(colSums(X * (w * e$m_mu)) / W, sum(w * e$m_s) / W))
      }))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      D <- Ds$x
      d <- drop(D %*% b)
      W <- sum(w)
      stack(lapply(stats, function(s) {
        e <- ev(X, s)
        list(est = sum(w * e$m_mu * d) / W,
             J = c((colSums(X * (w * e$m_mumu * d)) + colSums(D * (w * e$m_mu))) / W, sum(w * e$m_mus * d) / W))
      }))
    }
  )
}

# Every statistic's AMEs, MEMs, average prediction and, with pm, predictive
# margins by factor level, through the record (te_single_effects()'s items,
# one scale per statistic): limreg_margins()'s list by statistic
limreg_terms_margins <- function(eff, stats, X1, theta, V, w, lim, z_crit, pm = FALSE) {
  K <- ncol(V)
  out <- list()
  for (i in seq_along(stats)) {
    st <- stats[i]
    a <- te_items_scale(eff$items$ame, i, K)
    m <- te_items_scale(eff$items$mem, i, K)
    ame <- binreg_delta_table(a$est, a$J, V, z_crit)
    mem <- binreg_delta_table(m$est, m$J, V, z_crit)
    av_e <- limreg_average(X1, theta, w, st, lim)
    av <- binreg_delta_table(av_e$est, av_e$J, V, z_crit)
    out[[st]] <- list(ame = te_mark_blank(binreg_fill_rows(eff$slope_rows, ame$table), a$blank),
                      mem = te_mark_blank(binreg_fill_rows(eff$slope_rows, mem$table), m$blank),
                      average = av$table, ame_vcov = ame$vcov, mem_vcov = mem$vcov)
    if (pm) {
      p <- te_items_scale(eff$items$pm, i, K)
      pt <- binreg_delta_table(p$est, p$J, V, z_crit)
      out[[st]]$pred_margins <- te_mark_blank(binreg_fill_rows(eff$pm_rows, pt$table), p$blank)
      out[[st]]$pm_vcov <- pt$vcov
    }
  }
  out
}