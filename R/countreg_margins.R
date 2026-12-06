# countreg_margins.R
#
# The prediction behind countreg_fit()'s marginal effects and predictive
# margins (computed by R/terms_effects.R since 1.1.0), its frequency table and
# its outcome summary (COUNT_SPEC.md, Section 1, "Marginal effects and
# predictions"; CD5, CD10), each with its analytic Jacobian and delta-method
# variance J V J' (binreg_delta_table()). Base R only.
#
# The mean is E(y | x) = exp(x'b + off): the exposure (or offset) is part of
# every prediction, as in Stata's margins after poisson and nbreg. X holds
# the identified columns labeled by term key, b the coefficients, off the
# offsets, w the weights (all 1 when unweighted), W = sum(w).

# The prediction of countreg_fit() for the effects machinery
# (R/terms_effects.R): E(y | x) = exp(x'b + off) over the rows, and at the
# means ebar exp(xbar'b) with the exposure averaged (CD10); its weighted
# average over a design and, given the derivative rows D, the weighted
# average of mu D b (Section 3.2), each with its Jacobian in b
countreg_te_model <- function(b, off, ebar) {
  mu_of <- function(X, st) if (isTRUE(st$means)) ebar * exp(drop(X %*% b)) else exp(drop(X %*% b) + off)
  list(
    S = 1L, scales = "",
    pred = function(Xs, w, st = NULL) {
      X <- Xs$x
      mu <- mu_of(X, st)
      W <- sum(w)
      list(est = sum(w * mu) / W, J = matrix(colSums(X * (w * mu)) / W, 1))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      D <- Ds$x
      mu <- mu_of(X, st)
      d <- drop(D %*% b)
      W <- sum(w)
      list(est = sum(w * mu * d) / W, J = matrix((colSums(X * (w * mu * d)) + colSums(D * (w * mu))) / W, 1))
    }
  )
}
# The frequency table's cap K (CD5): the smallest k >= 1 at which the share of
# rows with y >= k is at most 5% (weighted shares with weights), but never
# above max(y) or 20
countreg_freq_cap <- function(y, w) {
  W <- sum(w)
  top <- as.integer(max(1, min(max(y), 20)))
  for (k in seq_len(top)) if (sum(w[y >= k]) / W <= 0.05) return(k)
  top
}

# The frequency table (CD5): for k = 0, ..., K - 1 and "K or more", the
# observed share (weighted with weights) and the average predicted
# probability, with its delta-method SE from d ln Pr(y = k) / d theta, which
# is the score of a row with y = k. NB2 at alpha = 0 (boundary = TRUE) uses
# the Poisson probabilities. V is the variance of theta = b (Poisson, or NB2
# at the boundary) or c(b, ln alpha).
countreg_freq_table <- function(X, theta, off, y, w, model, boundary, V) {
  k <- ncol(X)
  b <- theta[seq_len(k)]
  mu <- exp(drop(X %*% b) + off)
  W <- sum(w)
  K <- countreg_freq_cap(y, w)
  nb <- model == "nb2" && !boundary
  if (nb) {
    alpha <- exp(theta[[k + 1]])
    m <- 1 / alpha
  }
  rows <- list()
  p_sum <- 0
  J_sum <- 0
  for (j in 0:K) {
    if (j < K) {
      if (nb) {
        p <- stats::dnbinom(j, size = m, mu = mu)
        de <- (j - mu) / (1 + alpha * mu)
        da <- (log1p(alpha * mu) - (digamma(j + m) - digamma(m))) / alpha + (j - mu) / (1 + alpha * mu)
        Jj <- c(colSums(X * (w * p * de)), sum(w * p * da)) / W
      } else {
        p <- stats::dpois(j, mu)
        Jj <- colSums(X * (w * p * (j - mu))) / W
      }
      pj <- sum(w * p) / W
      p_sum <- p_sum + pj
      J_sum <- J_sum + Jj
      obs <- sum(w[y == j]) / W
      label <- as.character(j)
    } else {
      pj <- 1 - p_sum
      Jj <- -J_sum
      obs <- sum(w[y >= j]) / W
      label <- paste0(j, "+")
    }
    rows[[length(rows) + 1]] <- data.frame(count = label, k = j, or_more = j == K, observed = obs,
                                           n = sum(if (j < K) y == j else y >= j), predicted = pj,
                                           se = sqrt(max(drop(t(Jj) %*% V %*% Jj), 0)), stringsAsFactors = FALSE)
  }
  list(table = do.call(rbind, rows), K = K)
}

# The outcome summary (D2): N, zeros (count and percent), mean, variance,
# variance/mean and maximum, with their weighted versions; with an exposure
# also the mean count per unit of exposure, sum(w y) / sum(w e)
countreg_outcome_summary <- function(y, w, weighted, e = NULL) {
  W <- sum(w)
  wm <- sum(w * y) / W
  wv <- sum(w * (y - wm)^2) / W
  out <- list(n = length(y), zeros = sum(y == 0), zeros_percent = 100 * mean(y == 0),
              mean = mean(y), variance = stats::var(y), max = max(y))
  out$var_mean <- out$variance / out$mean
  if (weighted) {
    out$w_zeros_share <- sum(w[y == 0]) / W
    out$w_mean <- wm
    out$w_variance <- wv
    out$w_var_mean <- wv / wm
  }
  if (!is.null(e)) {
    out$rate <- sum(y) / sum(e)
    if (weighted) out$w_rate <- sum(w * y) / sum(w * e)
  }
  out
}
