# elasticities.R
#
# 1.2.0's general elasticities (DIAGNOSTICS_SPEC.md, Section 6; phase V5a):
# for each covariate of the model, on each prediction scale the analysis
# offers,
#   eyex = (1/W) sum_i w_i s_i x_i / yhat_i,   dyex = (1/W) sum_i w_i s_i x_i,
#   eydx = (1/W) sum_i w_i s_i / yhat_i,
# averaged over the rows used, or at the one row of 1.1.0's means convention
# (the covariate at its mean in the ratio), with x on its original scale and
# s_i = d yhat_i / d x_i through every column containing x (Section 6.1). The
# delta method's Jacobians are analytic (Section 6.1):
#   grad eyex = (1/W) sum_i w_i x_i (grad s_i / yhat_i - s_i grad yhat_i / yhat_i^2),
#   grad dyex = (1/W) sum_i w_i x_i grad s_i,
#   grad eydx = (1/W) sum_i w_i (grad s_i / yhat_i - s_i grad yhat_i / yhat_i^2).
#
# 1.1.0's models (each analysis's *_te_model()) return weighted averages, and
# the elasticities need each row's yhat_i, s_i and their gradients. So, as
# Section 6.3 allows, each family's per-row parts are computed here beside
# the averaging code, which is not touched (the invariance rule): el_rows_*()
# builds, from the parameters, a function rows(Xs, Ds, st) returning for each
# scale y (n x S), s (n x S) and the gradient matrices gy and gs (each a list
# of S matrices, n x K), from the same per-row pieces the averages use
# (binreg_cdf(), limreg_stat(), ordreg_category(), mnreg_log_probs(),
# mnreg_probit_prob_parts(), countreg_zi_EJ()). The plot contexts of
# R/plot_grid.R carry the function (pc$rows), so the elasticities use the
# fit's effects context rebuilt read only, as the plots do.
#
# Rules (Section 6.2): covariates only (factors omitted, elas_factors); a log
# or IHS outcome in Linear and Panel Regression gives no table
# (elas_transformed_outcome); eyex and eydx blank when any prediction they
# divide by is at or below 0 (elas_domain, with the count), dyex always
# shown; under first differences dyex only (V0-E, elas_no_levels); a
# covariate absorbed by the panel's transformation is blank
# (effect_not_identified). Codes and numbers only (hard rule 6). Base R.

# ------------------------------------------------------- per-row parts

# Linear and Panel Regression: yhat = X b, s = D b
el_rows_linear <- function(b) {
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    out <- list(y = matrix(drop(X %*% b), ncol = 1), gy = list(X))
    if (!is.null(Ds)) {
      D <- Ds$x
      out$s <- matrix(drop(D %*% b), ncol = 1)
      out$gs <- list(D)
    }
    out
  }
}

# Binary and Fractional Regression: yhat = F(X b), s = f(X b) D b
el_rows_binary <- function(b, link) {
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    eta <- drop(X %*% b)
    f <- binreg_pdf(eta, link)
    out <- list(y = matrix(binreg_cdf(eta, link), ncol = 1), gy = list(X * f))
    if (!is.null(Ds)) {
      D <- Ds$x
      d <- drop(D %*% b)
      out$s <- matrix(f * d, ncol = 1)
      out$gs <- list(X * (binreg_dpdf(eta, link) * d) + D * f)
    }
    out
  }
}

# Poisson and NB2: yhat = exp(X b + off) (at the means ebar exp(x'b), CD10),
# s = yhat D b; the gradient in b only (NB2's ln alpha moves neither)
el_rows_count <- function(b, off, ebar) {
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    mu <- if (isTRUE(st$means)) ebar * exp(drop(X %*% b)) else exp(drop(X %*% b) + off)
    out <- list(y = matrix(mu, ncol = 1), gy = list(X * mu))
    if (!is.null(Ds)) {
      D <- Ds$x
      d <- drop(D %*% b)
      out$s <- matrix(mu * d, ncol = 1)
      out$gs <- list(X * (mu * d) + D * mu)
    }
    out
  }
}

# The zero-inflated models: yhat = (1 - pi) mu, s = (1 - pi) mu D_x b -
# f mu D_z g, in (b, g, ln alpha) (countreg_zi_te_model()'s rows)
el_rows_zi <- function(theta, kx, kz, off, ebar, link, nb) {
  b <- theta[seq_len(kx)]
  g <- theta[kx + seq_len(kz)]
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    Z <- Xs$z
    P <- countreg_zi_EJ(X, Z, b, g, if (isTRUE(st$means)) log(ebar) else off, link, nb)
    out <- list(y = matrix(P$E, ncol = 1), gy = list(P$J))
    if (!is.null(Ds) && (!is.null(Ds$x) || !is.null(Ds$z))) {
      dx <- if (is.null(Ds$x)) 0 else drop(Ds$x %*% b)
      dz <- if (is.null(Ds$z)) 0 else drop(Ds$z %*% g)
      d <- (1 - P$pi) * P$mu * dx - P$f * P$mu * dz
      Jb <- X * d
      if (!is.null(Ds$x)) Jb <- Jb + Ds$x * ((1 - P$pi) * P$mu)
      Jg <- Z * (-P$f * P$mu * (dx + P$r * dz))
      if (!is.null(Ds$z)) Jg <- Jg - Ds$z * (P$f * P$mu)
      out$s <- matrix(d, ncol = 1)
      out$gs <- list(cbind(Jb, Jg, if (nb) 0))
    }
    out
  }
}

# The Tobit family: each statistic of `stats` a scale, yhat = m, s = m_mu D b,
# in (b, ln sigma) (limreg_te_model()'s rows)
el_rows_limreg <- function(theta, k, stats, lim) {
  b <- theta[seq_len(k)]
  sigma <- exp(theta[[k + 1]])
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    mu <- drop(X %*% b)
    ev <- lapply(stats, function(s) limreg_stat(s, mu, sigma, lim[["lower"]], lim[["upper"]]))
    out <- list(y = do.call(cbind, lapply(ev, function(e) e$m)), gy = lapply(ev, function(e) cbind(X * e$m_mu, e$m_s)))
    if (!is.null(Ds)) {
      D <- Ds$x
      d <- drop(D %*% b)
      out$s <- do.call(cbind, lapply(ev, function(e) e$m_mu * d))
      out$gs <- lapply(ev, function(e) cbind(X * (e$m_mumu * d) + D * e$m_mu, e$m_mus * d))
    }
    out
  }
}

# Ordered Regression, proportional odds: category j's P_j a scale, s =
# d (f(l_j) - f(u_j)), in (b, kappa) (ordreg_te_model()'s rows)
el_rows_ord <- function(theta, k, J, link) {
  b <- theta[seq_len(k)]
  p <- k + J - 1
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    n <- nrow(X)
    cs <- lapply(seq_len(J), function(j) ordreg_category(X, theta, j, J, link))
    gy <- lapply(seq_len(J), function(j) {
      cj <- cs[[j]]
      G <- matrix(0, n, p)
      G[, seq_len(k)] <- -X * (cj$fu - cj$fl)
      if (j <= J - 1) G[, k + j] <- cj$fu
      if (j >= 2) G[, k + j - 1] <- -cj$fl
      G
    })
    out <- list(y = do.call(cbind, lapply(cs, function(cj) cj$p)), gy = gy)
    if (!is.null(Ds)) {
      D <- Ds$x
      d <- drop(D %*% b)
      out$s <- do.call(cbind, lapply(cs, function(cj) d * (cj$fl - cj$fu)))
      out$gs <- lapply(seq_len(J), function(j) {
        cj <- cs[[j]]
        G <- matrix(0, n, p)
        G[, seq_len(k)] <- D * (cj$fl - cj$fu) - X * (d * (cj$dl - cj$du))
        if (j <= J - 1) G[, k + j] <- -d * cj$du
        if (j >= 2) G[, k + j - 1] <- d * cj$dl
        G
      })
    }
    out
  }
}

# The generalized ordered model (ordreg_te_model_gen()'s rows): P_j signed,
# s = -f(lambda_j) d_j + f(lambda_(j-1)) d_(j-1), d_t = D beta_t
el_rows_ord_gen <- function(theta, kp, kv, J, link) {
  p <- kp + kv * (J - 1) + J - 1
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    n <- nrow(X)
    cs <- lapply(seq_len(J), function(j) ordreg_category_gen(X, theta, j, J, link, kv))
    gy <- lapply(seq_len(J), function(j) {
      cj <- cs[[j]]
      G <- matrix(0, n, p)
      if (j <= J - 1) {
        i <- ordreg_coef_indices(j, kp, kv)
        G[, i] <- G[, i] - X * cj$fu
        G[, ordreg_kappa_index(j, kp, kv, J)] <- cj$fu
      }
      if (j >= 2) {
        i <- ordreg_coef_indices(j - 1, kp, kv)
        G[, i] <- G[, i] + X * cj$fl
        G[, ordreg_kappa_index(j - 1, kp, kv, J)] <- -cj$fl
      }
      G
    })
    out <- list(y = do.call(cbind, lapply(cs, function(cj) cj$p)), gy = gy)
    if (!is.null(Ds)) {
      D <- Ds$x
      sl <- matrix(0, n, J)
      gs <- vector("list", J)
      for (j in seq_len(J)) {
        cj <- cs[[j]]
        G <- matrix(0, n, p)
        e <- rep(0, n)
        if (j <= J - 1) {
          i <- ordreg_coef_indices(j, kp, kv)
          dj <- drop(D %*% theta[i])
          e <- e - cj$fu * dj
          G[, i] <- G[, i] - D * cj$fu + X * (cj$du * dj)
          kk <- ordreg_kappa_index(j, kp, kv, J)
          G[, kk] <- G[, kk] - cj$du * dj
        }
        if (j >= 2) {
          i <- ordreg_coef_indices(j - 1, kp, kv)
          dl <- drop(D %*% theta[i])
          e <- e + cj$fl * dl
          G[, i] <- G[, i] + D * cj$fl - X * (cj$dl * dl)
          kk <- ordreg_kappa_index(j - 1, kp, kv, J)
          G[, kk] <- G[, kk] + cj$dl * dl
        }
        sl[, j] <- e
        gs[[j]] <- G
      }
      out$s <- sl
      out$gs <- gs
    }
    out
  }
}

# Multinomial Regression (mnreg_te_model()'s rows): category j's P_j a scale.
# The logit's s_j = P_j (db_j - sum_l P_l db_l); the probit's sum_r p_jr db_r,
# with db = D B; the gradient in the non-base equations' coefficients
el_rows_mn <- function(theta, k, J, base, link) {
  B <- mnreg_B(theta, k, J, base)
  eqs <- setdiff(seq_len(J), base)
  function(Xs, Ds, st = NULL) {
    X <- Xs$x
    n <- nrow(X)
    second <- !is.null(Ds)
    if (link == "probit") {
      pp <- mnreg_probit_prob_parts(X, theta, rep(1, n), J, base, second = second)
      P <- pp$P
      gy <- lapply(seq_len(J), function(j) do.call(cbind, lapply(eqs, function(s) X * pp$G[[j]][, s])))
    } else {
      P <- exp(mnreg_log_probs(X, B))
      gy <- lapply(seq_len(J), function(j) do.call(cbind, lapply(eqs, function(r) X * (P[, j] * ((j == r) - P[, r])))))
    }
    out <- list(y = P, gy = gy)
    if (second) {
      D <- Ds$x
      db <- D %*% B
      if (link == "probit") {
        out$s <- do.call(cbind, lapply(seq_len(J), function(j) rowSums(pp$G[[j]] * db)))
        out$gs <- lapply(seq_len(J), function(j) {
          do.call(cbind, lapply(eqs, function(s) X * rowSums(pp$H[[j]][, , s] * db) + D * pp$G[[j]][, s]))
        })
      } else {
        dbar <- rowSums(P * db)
        out$s <- do.call(cbind, lapply(seq_len(J), function(j) P[, j] * (db[, j] - dbar)))
        out$gs <- lapply(seq_len(J), function(j) {
          dj <- db[, j] - dbar
          do.call(cbind, lapply(eqs, function(r) {
            a <- P[, j] * ((j == r) - P[, r])
            X * (dj * a - P[, j] * P[, r] * (db[, r] - dbar)) + D * a
          }))
        })
      }
    }
    out
  }
}

# ------------------------------------------------------------ elasticities

el_kinds <- c("eyex", "dyex", "eydx")

# The covariates of the model that enter an identified column, and those
# absorbed by the panel's transformation (blank, edge row D13), in the order
# of the sample's covariates
el_covariates <- function(pc) {
  v <- names(pc$ctx$xcov)
  v[vapply(v, function(x) x %in% pc$ctx$absorbed || te_has_cov(pc$ctx, x), TRUE)]
}

# The elasticities of a plot context (DIAGNOSTICS_SPEC.md, Section 6): kinds
# a subset of el_kinds; at "average" or "means"; df NULL for z, else t on df.
# Returns list(table, vcov, notes): one row per covariate, kind and scale
# (variable, kind, scale, estimate, se, stat, p, lower, upper, ok, reason),
# ordered by covariate, then kind, then scale; reason NA, "domain",
# "no_levels" or "effect_not_identified". NULL table with the note
# elas_transformed_outcome for a log or IHS outcome.
el_compute <- function(pc, kinds = el_kinds, at = c("average", "means"), df = NULL) {
  at <- match.arg(at)
  kinds <- el_kinds[el_kinds %in% kinds]
  notes <- list()
  dt <- pc$depTransform
  if (!is.null(dt) && dt != "none") {
    return(list(table = NULL, notes = list(rm_note("elas_transformed_outcome", transform = dt))))
  }
  if (length(pc$finfo) > 0) notes[[length(notes) + 1]] <- rm_note("elas_factors")
  ctx <- pc$ctx
  S <- length(pc$scales)
  st <- if (at == "means") te_state_means(ctx) else te_state_data(ctx)
  w <- te_weights(ctx, st)
  W <- sum(w)
  Xs <- te_design(ctx, st)
  base <- pc$rows(Xs, NULL, st)
  # the domain rule, per scale: any prediction at or below 0
  nonpos <- as.integer(colSums(base$y <= 0))
  K <- ncol(pc$V)
  rows <- list()
  Js <- list()
  for (v in el_covariates(pc)) {
    x <- st$cov[[v]]
    absorbed <- v %in% ctx$absorbed
    r <- if (absorbed) NULL else pc$rows(Xs, te_deriv(ctx, st, v), st)
    for (kd in kinds) {
      for (s in seq_len(S)) {
        reason <- if (absorbed) "effect_not_identified" else if (kd != "dyex" && isTRUE(pc$nolev)) "no_levels" else
          if (kd != "dyex" && nonpos[s] > 0) "domain" else NA_character_
        est <- NA_real_
        J <- rep(NA_real_, K)
        if (is.na(reason)) {
          y <- r$y[, s]
          sl <- r$s[, s]
          Gy <- r$gy[[s]]
          Gs <- r$gs[[s]]
          if (kd == "dyex") {
            est <- sum(w * sl * x) / W
            J <- colSums(Gs * (w * x)) / W
          } else {
            a <- if (kd == "eyex") w * x else w
            est <- sum(a * sl / y) / W
            J <- colSums(Gs * (a / y)) / W - colSums(Gy * (a * sl / y^2)) / W
          }
        }
        rows[[length(rows) + 1]] <- data.frame(variable = v, kind = kd, scale = pc$scales[s], estimate = est,
                                               reason = reason, stringsAsFactors = FALSE)
        Js[[length(Js) + 1]] <- J
      }
    }
  }
  if (length(rows) == 0) return(list(table = NULL, notes = notes))
  tab <- do.call(rbind, rows)
  rownames(tab) <- NULL
  Jm <- do.call(rbind, Js)
  ok <- is.na(tab$reason)
  tab$ok <- ok
  tab$se <- NA_real_
  tab$stat <- NA_real_
  tab$p <- NA_real_
  tab$lower <- NA_real_
  tab$upper <- NA_real_
  vc <- matrix(numeric(0), 0, 0)
  if (any(ok)) {
    Jo <- Jm[ok, , drop = FALSE]
    Vm <- Jo %*% pc$V %*% t(Jo)
    se <- sqrt(pmax(diag(Vm), 0))
    stat <- tab$estimate[ok] / se
    tab$se[ok] <- se
    tab$stat[ok] <- stat
    tab$p[ok] <- if (is.null(df)) 2 * stats::pnorm(-abs(stat)) else 2 * stats::pt(-abs(stat), df)
    tab$lower[ok] <- tab$estimate[ok] - pc$crit * se
    tab$upper[ok] <- tab$estimate[ok] + pc$crit * se
    vc <- Vm
  }
  tab <- tab[, c("variable", "kind", "scale", "estimate", "se", "stat", "p", "lower", "upper", "ok", "reason")]
  if (any(tab$reason %in% "domain")) {
    for (s in seq_len(S)) {
      if (any(tab$reason[tab$scale == pc$scales[s]] %in% "domain")) {
        notes[[length(notes) + 1]] <- rm_note("elas_domain", scale = pc$scales[s], k = unname(nonpos[s]))
      }
    }
  }
  if (any(tab$reason %in% "no_levels")) notes[[length(notes) + 1]] <- rm_note("elas_no_levels")
  if (any(tab$reason %in% "effect_not_identified")) {
    notes[[length(notes) + 1]] <- rm_note("effect_not_identified", block = "elasticities",
                                          items = unique(tab$variable[tab$reason %in% "effect_not_identified"]))
  }
  list(table = tab, vcov = vc, notes = notes)
}
