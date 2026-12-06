# z0_zi_lib.R
#
# Exploratory, for zero inflation (COUNT_SPEC.md, Phase Z0): a hand-written
# zero-inflated Poisson and NB2 likelihood, with a logit or probit inflation
# equation, its analytic score and observed information, Newton's method, the
# OIM, robust and cluster variances, the margins, and the tests for zero
# inflation. Sourced by z0_r_zi.R and z0_r_mc.R; it loads no package and
# writes nothing.
#
# The model, for row i with count y, linear predictors eta = x'b + o (count)
# and zeta = z'g + oz (inflation), and for NB2 a = ln(alpha), m = 1/alpha:
#   pi = F(zeta), F the logistic or normal cdf; mu = exp(eta)
#   Pr(y = 0) = pi + (1 - pi) p0,   p0 = exp(-mu) or (1 + alpha mu)^(-m)
#   Pr(y = k) = (1 - pi) P(k),      k > 0, P the Poisson or NB2 probability
# Parameters are stacked as theta = (b, g, a): the count equation, the
# inflation equation, and for NB2 ln(alpha), Stata's order.

# The inflation link: F, the log of F and of 1 - F, f/F' ratio, and the first
# and second derivatives of log(1 - F)
zi_link <- function(zeta, link) {
  if (link == "logit") {
    F <- plogis(zeta)
    lF <- plogis(zeta, log.p = TRUE)
    l1F <- plogis(zeta, lower.tail = FALSE, log.p = TRUE)
    lf <- lF + l1F
    r <- 1 - 2 * F                      # f'/f
    d1 <- -F                            # d log(1 - F) / d zeta
    d2 <- -exp(lf)                      # d2 log(1 - F) / d zeta2
  } else {
    F <- pnorm(zeta)
    lF <- pnorm(zeta, log.p = TRUE)
    l1F <- pnorm(zeta, lower.tail = FALSE, log.p = TRUE)
    lf <- dnorm(zeta, log = TRUE)
    r <- -zeta
    h <- exp(lf - l1F)                  # inverse Mills ratio of the upper tail
    d1 <- -h
    d2 <- -h * (h - zeta)
  }
  list(F = F, lF = lF, l1F = l1F, lf = lf, r = r, d1 = d1, d2 = d2)
}

# log1p(q) - q/(1 + q), accurate for small q
zi_g1 <- function(q) {
  out <- log1p(q) - q / (1 + q)
  s <- q < 1e-3
  if (any(s)) {
    qs <- q[s]
    k <- 2:10
    out[s] <- vapply(qs, function(v) sum((-1)^k * (k - 1) / k * v^k), 0)
  }
  out
}

# Per-row log likelihood and its first and second derivatives in
# (eta, zeta, a). Returns ll and a matrix D of 9 columns:
# e, z, a, ee, zz, aa, ez, ea, za.
zi_rows <- function(y, eta, zeta, a, model, link) {
  n <- length(y)
  L <- zi_link(zeta, link)
  mu <- exp(eta)
  pos <- y > 0
  D <- matrix(0, n, 9, dimnames = list(NULL, c("e", "z", "a", "ee", "zz", "aa", "ez", "ea", "za")))
  ll <- numeric(n)
  if (model == "poisson") {
    logp <- -mu
    lp_e <- -mu
    lp_ee <- -mu
    lp_a <- lp_aa <- lp_ea <- rep(0, n)
  } else {
    al <- exp(a)
    q <- al * mu
    logp <- -log1p(q) / al
    lp_e <- -mu / (1 + q)
    lp_ee <- -mu / (1 + q)^2
    lp_a <- zi_g1(q) / al
    lp_ea <- al * mu^2 / (1 + q)^2
    lp_aa <- -lp_a + lp_ea
  }
  # the zeros: L = F + (1 - F) p0
  z0 <- !pos
  if (any(z0)) {
    lF <- L$lF[z0]; l1F <- L$l1F[z0]; lp <- logp[z0]
    mx <- pmax(lF, l1F + lp)
    logL <- mx + log(exp(lF - mx) + exp(l1F + lp - mx))
    A <- exp(L$lf[z0] - logL)           # f / L
    Bp <- exp(l1F + lp - logL)          # (1 - F) p0 / L
    p <- exp(lp)
    q1 <- -expm1(lp)                    # 1 - p0
    le <- Bp * lp_e[z0]
    la <- Bp * lp_a[z0]
    lz <- A * q1
    D[z0, "e"] <- le
    D[z0, "z"] <- lz
    D[z0, "a"] <- la
    D[z0, "ee"] <- Bp * (lp_ee[z0] + lp_e[z0]^2) - le^2
    D[z0, "aa"] <- Bp * (lp_aa[z0] + lp_a[z0]^2) - la^2
    D[z0, "ea"] <- Bp * (lp_ea[z0] + lp_e[z0] * lp_a[z0]) - le * la
    D[z0, "zz"] <- A * L$r[z0] * q1 - lz^2
    D[z0, "ez"] <- -A * p * lp_e[z0] - le * lz
    D[z0, "za"] <- -A * p * lp_a[z0] - la * lz
    ll[z0] <- logL
  }
  # the positive counts: log(1 - F) + the count model's log probability
  if (any(pos)) {
    yp <- y[pos]; mp <- mu[pos]; ep <- eta[pos]
    if (model == "poisson") {
      lc <- yp * ep - mp - lgamma(yp + 1)
      ce <- yp - mp
      cee <- -mp
      ca <- caa <- cea <- 0
    } else {
      al <- exp(a)
      q <- al * mp
      # the stable sums over j < y
      S0 <- S1 <- S2 <- numeric(length(yp))
      for (j in seq_len(max(yp)) - 1) {
        s <- yp > j
        S0[s] <- S0[s] + log1p(j * al)
        S1[s] <- S1[s] + 1 / (1 + j * al)
        S2[s] <- S2[s] + 1 / (1 + j * al)^2
      }
      lc <- S0 + yp * ep - lgamma(yp + 1) - (1 / al + yp) * log1p(q)
      ce <- (yp - mp) / (1 + q)
      ca <- log1p(q) / al - S1 + ce
      cee <- -mp * (1 + al * yp) / (1 + q)^2
      cea <- -(yp - mp) * q / (1 + q)^2
      caa <- mp / (1 + q) - S2 - (log1p(q) / al - S1) - (yp - mp) * q / (1 + q)^2
    }
    ll[pos] <- L$l1F[pos] + lc
    D[pos, "e"] <- ce
    D[pos, "a"] <- ca
    D[pos, "z"] <- L$d1[pos]
    D[pos, "ee"] <- cee
    D[pos, "aa"] <- caa
    D[pos, "ea"] <- cea
    D[pos, "zz"] <- L$d2[pos]
  }
  if (model == "poisson") D[, c("a", "aa", "ea", "za")] <- 0
  list(ll = ll, D = D)
}

# The joint log likelihood, gradient, Hessian and per-row scores at theta
zi_eval <- function(theta, sp) {
  kx <- ncol(sp$X); kz <- ncol(sp$Z)
  b <- theta[seq_len(kx)]
  g <- theta[kx + seq_len(kz)]
  a <- if (sp$model == "nb2") theta[kx + kz + 1] else 0
  eta <- drop(sp$X %*% b) + sp$off
  zeta <- drop(sp$Z %*% g) + sp$offz
  R <- zi_rows(sp$y, eta, zeta, a, sp$model, sp$link)
  w <- sp$w
  D <- R$D
  S <- cbind(D[, "e"] * sp$X, D[, "z"] * sp$Z)
  if (sp$model == "nb2") S <- cbind(S, D[, "a"])
  S <- S * w
  H11 <- crossprod(sp$X, sp$X * (w * D[, "ee"]))
  H12 <- crossprod(sp$X, sp$Z * (w * D[, "ez"]))
  H22 <- crossprod(sp$Z, sp$Z * (w * D[, "zz"]))
  H <- rbind(cbind(H11, H12), cbind(t(H12), H22))
  if (sp$model == "nb2") {
    h13 <- crossprod(sp$X, w * D[, "ea"])
    h23 <- crossprod(sp$Z, w * D[, "za"])
    H <- rbind(cbind(H, c(h13, h23)), c(h13, h23, sum(w * D[, "aa"])))
  }
  list(ll = sum(w * R$ll), lli = R$ll, g = colSums(S), H = H, S = S)
}

# Newton with step-halving; a non-ascent direction falls back to the
# eigen-modified Newton step. Converged when g' I^-1 g < 1e-24.
zi_newton <- function(theta, sp, maxit = 500, tol = 1e-24) {
  cur <- zi_eval(theta, sp)
  status <- "maxit"
  it <- 0
  for (it in seq_len(maxit)) {
    I <- -cur$H
    step <- tryCatch(solve(I, cur$g), error = function(e) NULL)
    if (is.null(step) || any(!is.finite(step)) || sum(step * cur$g) <= 0) {
      ev <- eigen(I, symmetric = TRUE)
      vals <- pmax(abs(ev$values), 1e-10 * max(abs(ev$values)))
      step <- drop(ev$vectors %*% (crossprod(ev$vectors, cur$g) / vals))
    }
    crit <- sum(step * cur$g)
    if (is.finite(crit) && crit < tol) { status <- "converged"; break }
    t <- 1
    repeat {
      new <- tryCatch(zi_eval(theta + t * step, sp), error = function(e) NULL)
      if (!is.null(new) && is.finite(new$ll) && new$ll >= cur$ll - 1e-13 * abs(cur$ll)) break
      t <- t / 2
      if (t < 1e-12) break
    }
    if (t < 1e-12) { status <- "stalled"; break }
    theta <- theta + t * step
    cur <- new
  }
  I <- -cur$H
  Vo <- tryCatch(solve(I), error = function(e) matrix(NA, length(theta), length(theta)))
  sg <- abs(cur$g) * sqrt(pmax(diag(Vo), 0))
  list(theta = theta, ll = cur$ll, lli = cur$lli, g = cur$g, H = cur$H, S = cur$S, V_oim = Vo,
       status = status, iterations = it, crit = sum(cur$g * tryCatch(solve(I, cur$g), error = function(e) NA)),
       std_grad = max(sg), max_abs_theta = max(abs(theta)),
       min_eig_I = tryCatch(min(eigen(I, symmetric = TRUE, only.values = TRUE)$values), error = function(e) NA),
       kappa_I = tryCatch(kappa(I, exact = TRUE), error = function(e) NA))
}

# The sandwich variances: robust with n/(n - 1), clustered with G/(G - 1)
zi_vce <- function(fit, cl = NULL) {
  n <- nrow(fit$S)
  Vo <- fit$V_oim
  M <- crossprod(fit$S)
  out <- list(oim = Vo, robust = n / (n - 1) * Vo %*% M %*% Vo)
  if (!is.null(cl)) {
    Sg <- rowsum(fit$S, cl)
    G <- nrow(Sg)
    out$cluster <- G / (G - 1) * Vo %*% crossprod(Sg) %*% Vo
  }
  out
}

# Starting values: the Poisson fit for b, a logit (probit) of y = 0 on Z,
# shifted down by 1, for g, and ln(alpha) = 0
zi_start <- function(sp) {
  b <- suppressWarnings(glm.fit(sp$X, sp$y, family = poisson(), offset = sp$off,
                                control = list(maxit = 100)))$coefficients
  b[!is.finite(b)] <- 0
  g <- suppressWarnings(glm.fit(sp$Z, as.numeric(sp$y == 0), family = binomial(link = sp$link),
                                offset = sp$offz, control = list(maxit = 100)))$coefficients
  g[!is.finite(g)] <- 0
  g[ncol(sp$Z)] <- g[ncol(sp$Z)] - 1
  c(b, g, if (sp$model == "nb2") 0)
}

# A design: the count and inflation matrices in Stata's column order
# (variables as listed, factor levels above the lowest, the constant last)
zi_design <- function(d, vars, cons = TRUE) {
  cols <- list(); nm <- character()
  for (v in vars) {
    x <- d[[v]]
    if (v %in% c("f1", "f4", "f4p")) {
      lv <- sort(unique(x))
      for (l in lv[-1]) { cols[[length(cols) + 1]] <- as.numeric(x == l); nm <- c(nm, paste0(l, ".", v)) }
    } else {
      cols[[length(cols) + 1]] <- as.numeric(x); nm <- c(nm, v)
    }
  }
  if (cons) { cols[[length(cols) + 1]] <- rep(1, nrow(d)); nm <- c(nm, "_cons") }
  M <- do.call(cbind, cols)
  colnames(M) <- nm
  M
}

zi_spec <- function(d, y, cnt, inf, model = "poisson", link = "logit", off = NULL, offz = NULL,
                    w = NULL, inf_cons = TRUE) {
  X <- zi_design(d, cnt)
  Z <- if (length(inf)) zi_design(d, inf, inf_cons) else matrix(1, nrow(d), 1, dimnames = list(NULL, "_cons"))
  list(y = as.numeric(d[[y]]), X = X, Z = Z,
       off = if (is.null(off)) rep(0, nrow(d)) else off,
       offz = if (is.null(offz)) rep(0, nrow(d)) else offz,
       w = if (is.null(w)) rep(1, nrow(d)) else w, model = model, link = link)
}

zi_names <- function(sp) {
  c(paste0("count:", colnames(sp$X)), paste0("inflate:", colnames(sp$Z)),
    if (sp$model == "nb2") "lnalpha")
}

# Per-row predictions at theta, with the design matrices given (so that a
# factor level can be set for every row)
zi_pred <- function(theta, sp, X = sp$X, Z = sp$Z) {
  kx <- ncol(X); kz <- ncol(Z)
  b <- theta[seq_len(kx)]
  g <- theta[kx + seq_len(kz)]
  eta <- drop(X %*% b) + sp$off
  zeta <- drop(Z %*% g) + sp$offz
  mu <- exp(eta)
  pi <- if (sp$link == "logit") plogis(zeta) else pnorm(zeta)
  f <- if (sp$link == "logit") pi * (1 - pi) else dnorm(zeta)
  if (sp$model == "poisson") {
    p0 <- exp(-mu); dlp0 <- -mu
  } else {
    al <- exp(theta[kx + kz + 1]); p0 <- (1 + al * mu)^(-1 / al); dlp0 <- -mu / (1 + al * mu)
  }
  list(mu = mu, pi = pi, f = f, p0 = p0, dlp0 = dlp0,
       n = (1 - pi) * mu, P0 = pi + (1 - pi) * p0)
}

# Average margins: E(y), Pr(y = 0), pi and mu, with their AMEs for the
# covariates (analytic derivatives) and factor levels (discrete changes),
# and E(y)'s predictive margins by level of `fac`
zi_margins <- function(theta, sp, covs, fac = NULL) {
  w <- sp$w / sum(sp$w)
  P <- zi_pred(theta, sp)
  out <- c(n = sum(w * P$n), p0 = sum(w * P$P0), pi = sum(w * P$pi), mu = sum(w * P$mu))
  kx <- ncol(sp$X); kz <- ncol(sp$Z)
  b <- theta[seq_len(kx)]; g <- theta[kx + seq_len(kz)]
  for (v in covs) {
    bj <- if (v %in% colnames(sp$X)) b[match(v, colnames(sp$X))] else 0
    gj <- if (v %in% colnames(sp$Z)) g[match(v, colnames(sp$Z))] else 0
    dpi <- P$f * gj
    dmu <- P$mu * bj
    out[paste0("n_ame:", v)] <- sum(w * ((1 - P$pi) * dmu - dpi * P$mu))
    out[paste0("p0_ame:", v)] <- sum(w * (dpi * (1 - P$p0) + (1 - P$pi) * P$p0 * P$dlp0 * bj))
    out[paste0("pi_ame:", v)] <- sum(w * dpi)
    out[paste0("mu_ame:", v)] <- sum(w * dmu)
  }
  if (!is.null(fac)) {
    at <- function(l) {
      X <- sp$X; Z <- sp$Z
      for (M in c("X", "Z")) {
        A <- if (M == "X") X else Z
        cn <- grep(paste0("^[0-9]+\\.", fac, "$"), colnames(A))
        if (length(cn)) {
          A[, cn] <- 0
          k <- match(paste0(l, ".", fac), colnames(A))
          if (!is.na(k)) A[, k] <- 1
        }
        if (M == "X") X <- A else Z <- A
      }
      zi_pred(theta, sp, X, Z)
    }
    lv <- sort(unique(sp$fac_values))
    base <- at(lv[1])
    for (l in lv) {
      Pl <- at(l)
      out[paste0("n_pm:", l, ".", fac)] <- sum(w * Pl$n)
      if (l != lv[1]) {
        out[paste0("n_ame:", l, ".", fac)] <- sum(w * (Pl$n - base$n))
        out[paste0("p0_ame:", l, ".", fac)] <- sum(w * (Pl$P0 - base$P0))
        out[paste0("pi_ame:", l, ".", fac)] <- sum(w * (Pl$pi - base$pi))
        out[paste0("mu_ame:", l, ".", fac)] <- sum(w * (Pl$mu - base$mu))
      }
    }
  }
  out
}

# van den Broek's (1995) score test of zero inflation with a constant mixing
# probability, against the Poisson regression fitted by glm (with offset):
# U = sum (I(y = 0) - p0)/p0, efficient information
# sum (1 - p0)/p0 - mu'X (X'WX)^-1 X'mu, W = diag(mu)
zi_score_test <- function(y, X, mu) {
  p0 <- exp(-mu)
  U <- sum((as.numeric(y == 0) - p0) / p0)
  I <- sum((1 - p0) / p0) - drop(crossprod(crossprod(X, mu), solve(crossprod(X, X * mu), crossprod(X, mu))))
  c(stat = U^2 / I, z = U / sqrt(I), p = pchisq(U^2 / I, 1, lower.tail = FALSE))
}

# Vuong's statistic as Stata's forcevuong computes it: per-row log
# likelihood differences m, sqrt(n) mean(m) / sd(m)
zi_vuong <- function(l1, l2) {
  m <- l1 - l2
  n <- length(m)
  c(z = sqrt(n) * mean(m) / sd(m), z_aic = NA, n = n)
}

# Poisson and NB2 fits without inflation (for the tests): the log likelihood
# per row, by Newton on the hand-written derivatives (NB2) or glm (Poisson)
zi_plain <- function(sp) {
  if (sp$model == "poisson") {
    fit <- glm.fit(sp$X, sp$y, family = poisson(), offset = sp$off, weights = sp$w,
                   control = list(epsilon = 1e-12, maxit = 100))
    mu <- fit$fitted.values
    lli <- dpois(sp$y, mu, log = TRUE)
    return(list(theta = fit$coefficients, ll = sum(sp$w * lli), lli = lli, mu = mu, k = ncol(sp$X)))
  }
  b <- glm.fit(sp$X, sp$y, family = poisson(), offset = sp$off, control = list(maxit = 100))$coefficients
  th <- c(b, 0)
  f <- function(th) {
    eta <- drop(sp$X %*% th[-length(th)]) + sp$off
    sum(sp$w * dnbinom(sp$y, size = exp(-th[length(th)]), mu = exp(eta), log = TRUE))
  }
  o <- optim(th, f, method = "BFGS", control = list(fnscale = -1, reltol = 1e-15, maxit = 5000))
  eta <- drop(sp$X %*% o$par[-length(o$par)]) + sp$off
  lli <- dnbinom(sp$y, size = exp(-o$par[length(o$par)]), mu = exp(eta), log = TRUE)
  list(theta = o$par, ll = sum(sp$w * lli), lli = lli, mu = exp(eta), k = ncol(sp$X) + 1)
}
