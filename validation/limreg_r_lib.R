# limreg_r_lib.R
#
# The R reference's censored and truncated normal regression for the Tobit
# and truncated regression analyses (TOBIT_SPEC.md, Section 1, "The general
# form"), shared by validation scripts 56, 57b, 59 and 61 so that
# the edge and grid references are one implementation; and for interval
# regression (Section 1, "Existence of the interval-regression MLE") by
# scripts 62, 63b and 65 (I2); also by 1.1.0's 82b, 83b and 85b and 1.2.0's
# 88e, 91b, 92b, 92d, 93b and 94. Validation-only;
# sourced from the repository root after r_validation_lib.R. Base R, and
# lpSolve for the existence check. It shares no code with the package's
# estimator or with Stata's limml.
#
# A row has an observation interval [l, u] (l = u a point; -Inf or Inf an
# open end) and a truncation interval (a, b); its log likelihood is
# w {log f - log Pr(a < y* < b)}, with log f = log phi(z) - s for a point and
# log Pr(l' < y* < u') for an interval, [l', u'] = [l, u] intersected with
# (a, b); y* = x'b + e, e ~ N(0, sigma^2), s = ln sigma.
#
# lim_design(d, covs, fac)  the design with Stata's term names (_cons, the
#     covariates, <level>.<factor> for every level but the first present),
#     collinear columns dropped by pivoted QR (tolerance 1e-10), the later
#     column of a set, as Stata's omitted terms
# lim_rows(y, model, lower, upper, w)  the rows: "tobit" censors at the
#     limits (y <= lower left-censored, y >= upper right-censored; TOBIT_SPEC
#     TD12), "truncated" makes every row a point with truncation (lower,
#     upper); a limit NULL or NA is infinite; "interval" takes the bounds
#     lo and hi (I2): l = lo, u = hi, a missing bound infinite, equal bounds
#     a point, no truncation (y is not used)
# lim_logdiff(zl, zu)  log{Phi(zu) - Phi(zl)}, stable in both tails
# lim_parts(th, X, rows)  per row: ll and its derivatives in mu and s
# lim_fit(X, rows, start, maxit, s_max)  Newton with step-halving from OLS;
#     stops at g'H^-1 g < 1e-24 or after three steps that do not raise ll;
#     reports the standardized gradient max_k |g_k| sqrt((H^-1)_kk), and
#     diverged = TRUE when ln sigma reaches s_max or the estimate runs off
# lim_vcov(f, type, cl)  oim H^-1; robust n/(n - 1) H^-1 S'S H^-1; cluster
#     G/(G - 1) H^-1 (sum_g S_g S_g') H^-1
# lim_stat(stat, mu, sig, a, b)  the statistics of TOBIT_SPEC Section 1's
#     table, "xb", "pr", "e" and "ystar", with their first and second
#     derivatives in mu and s (m, m_mu, m_s, m_mumu, m_mus), analytic
# lim_margins(th, V, X, a, b, w, stat, type, cont, facs)  AMEs ("ame"), MEMs
#     ("mem") and average predictions ("avg"), with analytic Jacobians in
#     (b, ln sigma) and their delta-method variances; facs a list of the
#     factors' indicator columns, each level's change from the reference
# lim_lp_exists(X, rows, point_term)  the existence program in Olsen's
#     parameterization (TOBIT_SPEC Section 1, "Existence"), by lpSolve;
#     point_term "always" (the default, as in T2) adds 1 to the objective's
#     d_h term for the points' log h, "if_points" only when some row is a
#     point (TOBIT_SPEC ID6, for interval data)
# lim_boundary(X, rows)  for data with half-lines only, the test at sigma ->
#     infinity (TOBIT_SPEC ID5): the weighted probit of the right-open rows
#     on X by glm(), polished by up to five Newton steps, and D = sum w (u phi/Phi(-eta) over the left-open rows -
#     l phi/Phi(eta) over the right-open rows) at its maximum, with D relative
#     to the size of its terms; NULL when some row is a point or a finite
#     interval
# lim_cv(y, a), lim_dt_family(y, a, b)  the intercept-only truncated-normal
#     conditions (del Castillo 1994): the CV of y - a below 1; the family
#     exp(t1 y + t2 y^2) on (a, b) with t2 < 0

lim_design <- function(d, covs, fac) {
  X <- matrix(1, nrow(d), 1, dimnames = list(NULL, "_cons"))
  for (v in covs) { X <- cbind(X, as.numeric(d[[v]])); colnames(X)[ncol(X)] <- v }
  for (f in fac) {
    levs <- sort(unique(d[[f]]))
    for (l in levs[-1]) { X <- cbind(X, as.numeric(d[[f]] == l)); colnames(X)[ncol(X)] <- paste0(l, ".", f) }
  }
  q <- qr(X, tol = 1e-10)
  keep <- sort(q$pivot[seq_len(q$rank)])
  list(X = X[, keep, drop = FALSE], omitted = colnames(X)[-keep])
}

lim_rows <- function(y, model, lower = NULL, upper = NULL, w = 1, lo = NULL, hi = NULL) {
  if (model == "interval") {
    stopifnot(length(lo) == length(hi), !any(is.na(lo) & is.na(hi)), all(is.na(lo) | is.na(hi) | lo <= hi))
    return(data.frame(l = ifelse(is.na(lo), -Inf, lo), u = ifelse(is.na(hi), Inf, hi), a = -Inf, b = Inf, w = rep_len(w, length(lo))))
  }
  n <- length(y)
  L <- if (is.null(lower) || is.na(lower)) -Inf else lower
  U <- if (is.null(upper) || is.na(upper)) Inf else upper
  w <- rep_len(w, n)
  if (model == "tobit") {
    l <- ifelse(y <= L, -Inf, ifelse(y >= U, U, y))
    u <- ifelse(y <= L, L, ifelse(y >= U, Inf, y))
    return(data.frame(l = l, u = u, a = -Inf, b = Inf, w = w))
  }
  stopifnot(model == "truncated", all(y > L & y < U))
  data.frame(l = y, u = y, a = L, b = U, w = w)
}

lim_logdiff <- function(zl, zu) {
  out <- numeric(length(zl))
  up <- zl > 0
  lq <- pnorm(zl[up], lower.tail = FALSE, log.p = TRUE)
  out[up] <- lq + log1p(-exp(pnorm(zu[up], lower.tail = FALSE, log.p = TRUE) - lq))
  lp <- pnorm(zu[!up], log.p = TRUE)
  out[!up] <- lp + log1p(-exp(pnorm(zl[!up], log.p = TRUE) - lp))
  out
}

# log Pr(l < y* < u) and its derivatives in (mu, s); r = phi(z)/P, with the
# z-terms 0 at an infinite bound
lim_interval <- function(mu, sig, l, u) {
  zl <- (l - mu) / sig; zu <- (u - mu) / sig
  g <- lim_logdiff(zl, zu)
  rl <- ifelse(is.finite(zl), exp(dnorm(zl, log = TRUE) - g), 0)
  ru <- ifelse(is.finite(zu), exp(dnorm(zu, log = TRUE) - g), 0)
  zl[!is.finite(zl)] <- 0; zu[!is.finite(zu)] <- 0
  gm <- -(ru - rl) / sig
  gs <- -(zu * ru - zl * rl)
  list(g = g, gm = gm, gs = gs,
       gmm = -(zu * ru - zl * rl) / sig^2 - gm^2,
       gms = (ru - rl) / sig - (zu^2 * ru - zl^2 * rl) / sig - gm * gs,
       gss = (1 - zu^2) * zu * ru - (1 - zl^2) * zl * rl - gs^2)
}

lim_parts <- function(th, X, rows) {
  k <- ncol(X); n <- nrow(X)
  mu <- drop(X %*% th[1:k]); s <- th[k + 1]; sig <- exp(s)
  pt <- rows$l == rows$u
  l <- ifelse(pt, rows$l, pmax(rows$l, rows$a)); u <- ifelse(pt, rows$u, pmin(rows$u, rows$b))
  g <- gm <- gs <- gmm <- gms <- gss <- numeric(n)
  if (any(pt)) {
    z <- (rows$l[pt] - mu[pt]) / sig
    g[pt] <- dnorm(z, log = TRUE) - s; gm[pt] <- z / sig; gs[pt] <- z^2 - 1
    gmm[pt] <- -1 / sig^2; gms[pt] <- -2 * z / sig; gss[pt] <- -2 * z^2
  }
  if (any(!pt)) {
    iv <- lim_interval(mu[!pt], sig, l[!pt], u[!pt])
    g[!pt] <- iv$g; gm[!pt] <- iv$gm; gs[!pt] <- iv$gs; gmm[!pt] <- iv$gmm; gms[!pt] <- iv$gms; gss[!pt] <- iv$gss
  }
  tr <- is.finite(rows$a) | is.finite(rows$b)
  if (any(tr)) {
    q <- lim_interval(mu[tr], sig, rows$a[tr], rows$b[tr])
    g[tr] <- g[tr] - q$g; gm[tr] <- gm[tr] - q$gm; gs[tr] <- gs[tr] - q$gs
    gmm[tr] <- gmm[tr] - q$gmm; gms[tr] <- gms[tr] - q$gms; gss[tr] <- gss[tr] - q$gss
  }
  w <- rows$w
  list(ll = w * g, gm = w * gm, gs = w * gs, gmm = w * gmm, gms = w * gms, gss = w * gss)
}

lim_eval <- function(th, X, rows) {
  p <- lim_parts(th, X, rows)
  S <- cbind(X * p$gm, p$gs)
  H <- rbind(cbind(crossprod(X, X * p$gmm), crossprod(X, p$gms)), c(crossprod(X, p$gms), sum(p$gss)))
  nm <- c(colnames(X), "lnsigma"); colnames(S) <- nm; dimnames(H) <- list(nm, nm)
  list(ll = sum(p$ll), g = colSums(S), H = H, S = S)
}

lim_fit <- function(X, rows, start = NULL, maxit = 300, s_max = 25) {
  k <- ncol(X)
  if (is.null(start)) {
    yy <- ifelse(rows$l == rows$u, rows$l, ifelse(is.finite(rows$l) & is.finite(rows$u), (rows$l + rows$u) / 2,
                 ifelse(is.finite(rows$l), rows$l, rows$u)))
    f0 <- lm.fit(X, yy)
    start <- c(f0$coefficients, log(max(sqrt(mean(f0$residuals^2)), 1e-8)))
  }
  th <- start
  ev <- lim_eval(th, X, rows)
  steps <- 0L; stall <- 0L; gHg <- NA_real_; diverged <- FALSE
  for (it in seq_len(maxit)) {
    step <- tryCatch(solve(-ev$H, ev$g), error = function(e) NULL)
    if (is.null(step) || any(!is.finite(step)) || sum(ev$g * step) <= 0) step <- ev$g / max(1, max(abs(ev$g)))
    gHg <- sum(ev$g * step)
    if (is.finite(gHg) && gHg < 1e-24) break
    t <- 1
    repeat {
      cand <- th + t * step
      cand[k + 1] <- min(cand[k + 1], s_max)
      ec <- tryCatch(lim_eval(cand, X, rows), error = function(e) NULL)
      if (!is.null(ec) && is.finite(ec$ll) && ec$ll >= ev$ll - 1e-12 * (1 + abs(ev$ll))) break
      t <- t / 2
      if (t < 1e-12) { ec <- NULL; break }
    }
    if (is.null(ec)) { stall <- stall + 1L; if (stall >= 3) break; next }
    stall <- if (ec$ll <= ev$ll) stall + 1L else 0L
    th <- cand; ev <- ec; steps <- steps + 1L
    if (th[k + 1] >= s_max || any(abs(th) > 1e8)) { diverged <- TRUE; break }
    if (stall >= 3) break
  }
  names(th) <- c(colnames(X), "lnsigma")
  Hi <- tryCatch(solve(-ev$H), error = function(e) matrix(NA_real_, k + 1, k + 1))
  sg <- max(abs(ev$g) * sqrt(pmax(diag(Hi), 0)))
  list(th = th, ll = ev$ll, g = ev$g, H = ev$H, S = ev$S, Hinv = Hi, sg = sg, gHg = gHg, steps = steps,
       diverged = diverged, converged = !diverged && is.finite(sg) && sg < 1e-9, X = X, rows = rows)
}

lim_vcov <- function(f, type = c("oim", "robust", "cluster"), cl = NULL) {
  type <- match.arg(type)
  Hi <- f$Hinv
  if (type == "oim") return(Hi)
  S <- f$S
  if (type == "robust") { n <- nrow(S); V <- n / (n - 1) * Hi %*% crossprod(S) %*% Hi }
  else { Sg <- rowsum(S, cl); G <- nrow(Sg); V <- G / (G - 1) * Hi %*% crossprod(Sg) %*% Hi }
  dimnames(V) <- dimnames(Hi); V
}

# The statistics and their derivatives in (mu, s), per row
lim_stat <- function(stat, mu, sig, a, b) {
  n <- length(mu); a <- rep_len(a, n); b <- rep_len(b, n)
  aa <- (a - mu) / sig; bb <- (b - mu) / sig
  logP <- lim_logdiff(aa, bb); P <- exp(logP)
  ra <- ifelse(is.finite(aa), exp(dnorm(aa, log = TRUE) - logP), 0)
  rb <- ifelse(is.finite(bb), exp(dnorm(bb, log = TRUE) - logP), 0)
  a0 <- ifelse(is.finite(aa), aa, 0); b0 <- ifelse(is.finite(bb), bb, 0)
  lam <- ra - rb                                  # D/P
  Bp <- a0 * ra - b0 * rb                         # B/P, B = P_s
  Qp <- a0^2 * ra - b0^2 * rb                     # Q/P, Q = D_s
  Bmp <- ((a0^2 - 1) * ra - (b0^2 - 1) * rb) / sig  # B_mu/P
  Bsp <- (a0^3 - a0) * ra - (b0^3 - b0) * rb       # B_s/P
  z <- rep(0, n)
  switch(stat,
    xb = list(m = mu, m_mu = rep(1, n), m_s = z, m_mumu = z, m_mus = z),
    pr = list(m = P, m_mu = P * lam / sig, m_s = P * Bp, m_mumu = P * Bp / sig^2, m_mus = P * (Qp - lam) / sig),
    e = {
      lmu <- (Bp - lam^2) / sig
      ls <- Qp - lam * Bp
      list(m = mu + sig * lam, m_mu = 1 + Bp - lam^2, m_s = sig * (lam + ls),
           m_mumu = Bmp - Bp * lam / sig - 2 * lam * lmu, m_mus = Bsp - Bp^2 - 2 * lam * ls)
    },
    ystar = {
      ta <- ifelse(is.finite(a), a * pnorm(aa), 0)
      tb <- ifelse(is.finite(b), b * pnorm(bb, lower.tail = FALSE), 0)
      list(m = ta + tb + P * mu + sig * P * lam, m_mu = P, m_s = sig * P * lam, m_mumu = P * lam / sig, m_mus = P * Bp)
    })
}

lim_margins <- function(th, V, X, a, b, w, stat, type = c("ame", "mem", "avg"), cont = character(0), facs = list()) {
  type <- match.arg(type)
  k <- ncol(X); beta <- th[1:k]; sig <- exp(th[k + 1]); W <- sum(w)
  if (type == "mem") {
    xbar <- colSums(X * w) / W
    Xu <- matrix(xbar, 1, k, dimnames = list(NULL, colnames(X)))
    wu <- 1; Wu <- 1
    # with fixed limits the point is one row
    au <- a[1]; bu <- b[1]
  } else { Xu <- X; wu <- w; Wu <- W; au <- a; bu <- b }
  ev <- function(XX) lim_stat(stat, drop(XX %*% beta), sig, au, bu)
  est <- c(); J <- NULL; nms <- c()
  if (type == "avg") {
    s0 <- ev(Xu)
    est <- sum(wu * s0$m) / Wu
    J <- rbind(c(colSums(wu * s0$m_mu * Xu) / Wu, sum(wu * s0$m_s) / Wu))
    nms <- "_cons"
  } else {
    s0 <- ev(Xu)
    for (v in cont) {
      est <- c(est, sum(wu * s0$m_mu) / Wu * beta[[v]])
      jb <- colSums(wu * s0$m_mumu * Xu) / Wu * beta[[v]] + as.numeric(colnames(X) == v) * sum(wu * s0$m_mu) / Wu
      J <- rbind(J, c(jb, sum(wu * s0$m_mus) / Wu * beta[[v]]))
      nms <- c(nms, v)
    }
    for (fc in facs) {
      X0 <- Xu; X0[, fc] <- 0
      e0 <- ev(X0)
      for (cc in fc) {
        X1 <- X0; X1[, cc] <- 1
        e1 <- ev(X1)
        est <- c(est, sum(wu * (e1$m - e0$m)) / Wu)
        J <- rbind(J, c(colSums(wu * (e1$m_mu * X1 - e0$m_mu * X0)) / Wu, sum(wu * (e1$m_s - e0$m_s)) / Wu))
        nms <- c(nms, cc)
      }
    }
  }
  names(est) <- nms
  VM <- J %*% V %*% t(J); dimnames(VM) <- list(nms, nms)
  list(est = est, se = sqrt(diag(VM)), V = VM, J = J, at = if (type == "mem") colSums(X * w) / W else NULL)
}

lim_lp_exists <- function(X, rows, point_term = c("always", "if_points")) {
  point_term <- match.arg(point_term)
  k <- ncol(X)
  pt <- rows$l == rows$u
  lc <- !pt & !is.finite(rows$l); rc <- !pt & !is.finite(rows$u); iv <- !pt & !lc & !rc
  A <- NULL; dir <- NULL; rhs <- NULL
  add <- function(cdh, xr, d) { A <<- rbind(A, c(-xr, xr, cdh)); dir <<- c(dir, d); rhs <<- c(rhs, 0) }
  for (i in which(pt)) add(rows$l[i], X[i, ], "=")
  for (i in which(lc)) add(rows$u[i], X[i, ], ">=")
  for (i in which(rc)) add(rows$l[i], X[i, ], "<=")
  for (i in which(iv)) { add(rows$l[i], X[i, ], "<="); add(rows$u[i], X[i, ], ">=") }
  for (j in seq_len(k)) { e <- numeric(2 * k + 1); e[j] <- 1; e[k + j] <- 1; A <- rbind(A, e); dir <- c(dir, "<="); rhs <- c(rhs, 1) }
  e <- numeric(2 * k + 1); e[2 * k + 1] <- 1; A <- rbind(A, e); dir <- c(dir, "<="); rhs <- c(rhs, 1)
  ox <- -colSums(X[lc, , drop = FALSE]) + colSums(X[rc, , drop = FALSE])
  odh <- sum(rows$u[lc]) - sum(rows$l[rc]) + (if (point_term == "always" || any(pt)) 1 else 0) + sum(rows$u[iv] - rows$l[iv])
  s <- lpSolve::lp("max", c(ox, -ox, odh), A, dir, rhs)
  stopifnot(s$status == 0)
  d <- s$solution[1:k] - s$solution[(k + 1):(2 * k)]
  list(exists = s$objval < 1e-7, objective = s$objval, d = setNames(d, colnames(X)), dh = s$solution[2 * k + 1])
}

lim_boundary <- function(X, rows) {
  pt <- rows$l == rows$u
  if (any(pt | (is.finite(rows$l) & is.finite(rows$u)))) return(NULL)
  right <- is.finite(rows$l)
  g <- suppressWarnings(glm.fit(X, as.numeric(right), weights = rows$w, family = binomial(link = "probit"),
                                control = glm.control(epsilon = 1e-14, maxit = 200)))
  # glm()'s own convergence leaves the score near 1e-11 relative; up to five
  # Newton steps on the weighted probit bring it to rounding, so that D is
  # judged at the probit's maximum (a common bound gives D = 0 exactly)
  dl <- g$coefficients
  q <- 2 * as.numeric(right) - 1
  for (it in 1:5) {
    eta <- drop(X %*% dl)
    lam <- q * exp(dnorm(eta, log = TRUE) - pnorm(q * eta, log.p = TRUE))
    sc <- colSums(X * (rows$w * lam))
    H <- crossprod(X, X * (rows$w * lam * (lam + eta)))
    step <- tryCatch(solve(H, sc), error = function(e) NULL)
    if (is.null(step)) break
    dl <- dl + step
    if (max(abs(step)) < 1e-15 * max(1, max(abs(dl)))) break
  }
  eta <- drop(X %*% dl)
  rl <- exp(dnorm(eta, log = TRUE) - pnorm(-eta, log.p = TRUE))
  rr <- exp(dnorm(eta, log = TRUE) - pnorm(eta, log.p = TRUE))
  cut <- ifelse(right, rows$l, rows$u)
  D <- sum(rows$w * ifelse(right, -cut * rr, cut * rl))
  scale <- sum(rows$w * abs(cut) * ifelse(right, rr, rl))
  list(D = D, D_rel = D / max(scale, .Machine$double.xmin), converged = g$converged, delta = dl,
       ll_probit = sum(rows$w * ifelse(right, pnorm(eta, log.p = TRUE), pnorm(-eta, log.p = TRUE))))
}

lim_cv <- function(y, a) { z <- y - a; m <- mean(z); sqrt(mean((z - m)^2)) / m }

# on u = (y - a)/(b - a) in (0, 1): t2's sign does not change under a
# positive affine map, and the integral cannot overflow
lim_dt_family <- function(y, a, b) {
  u <- (y - a) / (b - a)
  nll <- function(t) -(t[1] * mean(u) + t[2] * mean(u^2) - log(integrate(function(v) exp(t[1] * v + t[2] * v^2), 0, 1, rel.tol = 1e-12)$value))
  o <- optim(c(0, -0.1), nll, method = "BFGS", control = list(reltol = 1e-14, maxit = 2000))
  c(t1 = o$par[1], t2 = o$par[2], convergence = o$convergence)
}
