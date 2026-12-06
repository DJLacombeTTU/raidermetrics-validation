# zi_r_lib.R
#
# The R reference's zero-inflated Poisson (ZIP) and NB2 (ZINB) likelihoods
# for the count analyses' phase 2 (COUNT_SPEC.md, Section 9, Z0 a and Z1),
# shared by validation scripts 50b and 52 (and 54 at Z3) so that the edge and
# grid references are one implementation; also by 1.1.0's 81b and 85b,
# 1.2.0's 92b, 92d and 93b, and 1.3.0's 95b. Validation-only; sourced from the
# repository root after r_validation_lib.R and count_r_lib.R (whose cnt_fit()
# and cnt_nb2_boundary() give the fits without inflation). Base R only. It
# shares no code with the package's estimator or with Stata's ziml.
#
# The model, row i: eta = x'b + off (count), zeta = z'g (inflation), a =
# ln alpha (ZINB); mu = exp(eta), pi = F(zeta), F the logistic or the normal
# cdf; p0 the count model's Pr(y = 0), exp(-mu) or (1 + alpha mu)^(-1/alpha):
#   y = 0:  ln{pi + (1 - pi) p0}, computed as a log-sum-exp;
#   y > 0:  ln(1 - pi) + ln P(y), NB2's in the stable sums of Section 1.
# Parameters theta = (b, g[, ln alpha]), Stata's order; one joint observed
# information. The per-row derivatives are Z0's (z0_zi_lib.R), checked there
# against numDeriv within 1.1e-10.
#
# zi_design(d, covs, facs)  the design with Stata's names and order (the
#     covariates, <level>.<factor> for every level but the first present, then
#     _cons); collinear columns dropped by a pivoted QR (tolerance 1e-10) with
#     the constant first, so a column collinear with it is the one dropped, as
#     Stata marks it omitted; a factor with one level present has no column,
#     and that level is listed as omitted (<level>.<factor>), as Stata marks
#     it (1o.f); returns X and the omitted names
# zi_spec(...)  the fit's data: y, X, Z, off, w, model ("zip", "zinb"), link
# zi_rows(), zi_eval()  per-row log likelihood and derivatives; the total ll,
#     gradient, Hessian and weighted scores
# zi_newton(theta, sp)  Newton with step-halving (an eigen-modified step when
#     the Newton direction is not an ascent), to g'I^-1 g < 1e-24
# zi_plain(sp)  the fit without inflation on the same rows (cnt_fit(); NB2 at
#     alpha = 0 by cnt_nb2_boundary(): the Poisson fit)
# zi_fit(sp)  both starts of COUNT_SPEC Z1 (A: a logit/probit of 1(y = 0) on Z,
#     its constant lowered by 1; B: slopes 0, constant F^-1(s), s the share of
#     excess zeros over the fit without inflation, in [0.01, 0.5]), each by
#     zi_newton(); the converged fit with the higher ll kept; starts_differ when
#     both converged and their ll differ by more than 1e-6 relative; asserts the
#     kept fit's standardized gradient below 1e-9 when it converged
# zi_boundary(f, plain)  pi -> 0: the largest fitted pi below 1e-8 and ll within
#     1e-8 relative of the fit without inflation
# zi_vcov(f, type, cl)  oim I^-1; robust n/(n - 1) I^-1 S'S I^-1; cluster
#     G/(G - 1) on the cluster sums
# zi_pred(theta, sp, X, Z)  per-row mu, pi, f, f'/f, p0 and its derivatives
# zi_margins(theta, sp, covs, facs)  on E(y) = (1 - pi) mu: AMEs (covariates
#     analytic, factor levels as discrete changes with the level set in both
#     equations), MEMs (every covariate and factor indicator of both equations
#     at its weighted mean, each row's exposure kept and averaged: (1 -
#     F(zbar'g)) exp(xbar'b) ebar), predictive margins; each with its analytic
#     Jacobian in theta
# zi_prk(theta, sp, K)  the average Pr(y = k), k < K, and Pr(y >= K) = 1 -
#     their sum, with analytic Jacobians
# zi_pibar(theta, sp)  the average pi and its Jacobian

zi_design <- function(d, covs, facs, cons = TRUE) {
  cols <- list(); nm <- character(); single <- character()
  if (cons) { cols[["_cons"]] <- rep(1, nrow(d)); nm <- "_cons" }
  for (v in covs) { cols[[v]] <- as.numeric(d[[v]]); nm <- c(nm, v) }
  for (f in facs) {
    lv <- sort(unique(d[[f]]))
    if (length(lv) == 1) single <- c(single, paste0(lv, ".", f))
    for (l in lv[-1]) { k <- paste0(l, ".", f); cols[[k]] <- as.numeric(d[[f]] == l); nm <- c(nm, k) }
  }
  X <- do.call(cbind, cols); colnames(X) <- nm
  q <- qr(X, tol = 1e-10)
  keep <- sort(q$pivot[seq_len(q$rank)])
  X <- X[, keep, drop = FALSE]
  ord <- c(setdiff(colnames(X), "_cons"), intersect("_cons", colnames(X)))
  list(X = X[, ord, drop = FALSE], omitted = c(nm[-keep], single))
}

zi_spec <- function(y, X, Z, off, w, model, link) {
  list(y = as.numeric(y), X = X, Z = Z, off = off, w = w, model = model, link = link)
}

zi_link <- function(zeta, link) {
  if (link == "logit") {
    F <- plogis(zeta)
    lF <- plogis(zeta, log.p = TRUE)
    l1F <- plogis(zeta, lower.tail = FALSE, log.p = TRUE)
    lf <- lF + l1F
    r <- 1 - 2 * F
    d1 <- -F
    d2 <- -exp(lf)
  } else {
    F <- pnorm(zeta)
    lF <- pnorm(zeta, log.p = TRUE)
    l1F <- pnorm(zeta, lower.tail = FALSE, log.p = TRUE)
    lf <- dnorm(zeta, log = TRUE)
    r <- -zeta
    h <- exp(lf - l1F)
    d1 <- -h
    d2 <- -h * (h - zeta)
  }
  list(F = F, lF = lF, l1F = l1F, lf = lf, f = exp(lf), r = r, d1 = d1, d2 = d2)
}

# log1p(q) - q/(1 + q), by its series below q = 1e-3
zi_g1 <- function(q) {
  out <- log1p(q) - q / (1 + q)
  s <- q < 1e-3
  if (any(s)) {
    k <- 2:10
    out[s] <- vapply(q[s], function(v) sum((-1)^k * (k - 1) / k * v^k), 0)
  }
  out
}

# ln p0 and its derivatives in (eta, a)
zi_lp0 <- function(mu, a, model) {
  if (model == "zip") return(list(lp = -mu, e = -mu, ee = -mu, a = 0 * mu, aa = 0 * mu, ea = 0 * mu))
  al <- exp(a); q <- al * mu
  la <- zi_g1(q) / al
  ea <- al * mu^2 / (1 + q)^2
  list(lp = -log1p(q) / al, e = -mu / (1 + q), ee = -mu / (1 + q)^2, a = la, aa = -la + ea, ea = ea)
}

zi_rows <- function(y, eta, zeta, a, model, link) {
  n <- length(y)
  L <- zi_link(zeta, link)
  mu <- exp(eta)
  pos <- y > 0
  D <- matrix(0, n, 9, dimnames = list(NULL, c("e", "z", "a", "ee", "zz", "aa", "ez", "ea", "za")))
  ll <- numeric(n)
  P0 <- zi_lp0(mu, a, model)
  z0 <- !pos
  if (any(z0)) {
    lF <- L$lF[z0]; l1F <- L$l1F[z0]; lp <- P0$lp[z0]
    mx <- pmax(lF, l1F + lp)
    logL <- mx + log(exp(lF - mx) + exp(l1F + lp - mx))
    A <- exp(L$lf[z0] - logL)
    Bp <- exp(l1F + lp - logL)
    p <- exp(lp)
    q1 <- -expm1(lp)
    le <- Bp * P0$e[z0]; la <- Bp * P0$a[z0]; lz <- A * q1
    D[z0, "e"] <- le; D[z0, "z"] <- lz; D[z0, "a"] <- la
    D[z0, "ee"] <- Bp * (P0$ee[z0] + P0$e[z0]^2) - le^2
    D[z0, "aa"] <- Bp * (P0$aa[z0] + P0$a[z0]^2) - la^2
    D[z0, "ea"] <- Bp * (P0$ea[z0] + P0$e[z0] * P0$a[z0]) - le * la
    D[z0, "zz"] <- A * L$r[z0] * q1 - lz^2
    D[z0, "ez"] <- -A * p * P0$e[z0] - le * lz
    D[z0, "za"] <- -A * p * P0$a[z0] - la * lz
    ll[z0] <- logL
  }
  if (any(pos)) {
    yp <- y[pos]; mp <- mu[pos]; ep <- eta[pos]
    if (model == "zip") {
      lc <- yp * ep - mp - lgamma(yp + 1)
      ce <- yp - mp; cee <- -mp; ca <- caa <- cea <- 0
    } else {
      al <- exp(a); q <- al * mp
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
    D[pos, "e"] <- ce; D[pos, "a"] <- ca; D[pos, "z"] <- L$d1[pos]
    D[pos, "ee"] <- cee; D[pos, "aa"] <- caa; D[pos, "ea"] <- cea; D[pos, "zz"] <- L$d2[pos]
  }
  if (model == "zip") D[, c("a", "aa", "ea", "za")] <- 0
  list(ll = ll, D = D)
}

zi_names <- function(sp) c(colnames(sp$X), paste0("inflate:", colnames(sp$Z)), if (sp$model == "zinb") "lnalpha")

zi_eval <- function(theta, sp) {
  kx <- ncol(sp$X); kz <- ncol(sp$Z)
  eta <- drop(sp$X %*% theta[seq_len(kx)]) + sp$off
  zeta <- drop(sp$Z %*% theta[kx + seq_len(kz)])
  a <- if (sp$model == "zinb") theta[[kx + kz + 1]] else 0
  R <- zi_rows(sp$y, eta, zeta, a, sp$model, sp$link)
  w <- sp$w; D <- R$D
  S <- cbind(D[, "e"] * sp$X, D[, "z"] * sp$Z)
  if (sp$model == "zinb") S <- cbind(S, D[, "a"])
  S <- S * w
  H11 <- crossprod(sp$X, sp$X * (w * D[, "ee"]))
  H12 <- crossprod(sp$X, sp$Z * (w * D[, "ez"]))
  H22 <- crossprod(sp$Z, sp$Z * (w * D[, "zz"]))
  H <- rbind(cbind(H11, H12), cbind(t(H12), H22))
  if (sp$model == "zinb") {
    h13 <- crossprod(sp$X, w * D[, "ea"]); h23 <- crossprod(sp$Z, w * D[, "za"])
    H <- rbind(cbind(H, c(h13, h23)), c(h13, h23, sum(w * D[, "aa"])))
  }
  nm <- zi_names(sp)
  colnames(S) <- nm; dimnames(H) <- list(nm, nm)
  list(ll = sum(w * R$ll), g = setNames(colSums(S), nm), H = H, S = S)
}

zi_newton <- function(theta, sp, maxit = 500) {
  cur <- zi_eval(theta, sp)
  status <- "maxit"; it <- 0
  for (it in seq_len(maxit)) {
    I <- -cur$H
    step <- tryCatch(solve(I, cur$g), error = function(e) NULL)
    if (is.null(step) || any(!is.finite(step)) || sum(step * cur$g) <= 0) {
      ev <- eigen(I, symmetric = TRUE)
      vals <- pmax(abs(ev$values), 1e-10 * max(abs(ev$values)))
      step <- drop(ev$vectors %*% (crossprod(ev$vectors, cur$g) / vals))
    }
    if (sum(step * cur$g) < 1e-24) { status <- "converged"; break }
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
  names(theta) <- zi_names(sp)
  I <- -cur$H
  Hi <- tryCatch(solve(I), error = function(e) matrix(NA_real_, length(theta), length(theta), dimnames = dimnames(I)))
  list(theta = theta, ll = cur$ll, g = cur$g, H = cur$H, Hi = Hi, S = cur$S, status = status, steps = it,
       gIg = tryCatch(sum(cur$g * solve(I, cur$g)), error = function(e) NA_real_),
       sg = max(abs(cur$g) * sqrt(pmax(diag(Hi), 0))),
       kappa = tryCatch(kappa(I, exact = TRUE), error = function(e) Inf),
       min_eig = tryCatch(min(eigen(I, symmetric = TRUE, only.values = TRUE)$values), error = function(e) NA_real_))
}

zi_plain <- function(sp) {
  cm <- if (sp$model == "zip") "poisson" else "nb2"
  boundary <- FALSE
  if (cm == "nb2") {
    b <- cnt_nb2_boundary(sp$X, sp$y, sp$off, sp$w)
    boundary <- b$boundary
  }
  f <- if (boundary) b$poisson else cnt_fit(sp$X, sp$y, sp$off, sp$w, cm)
  k <- ncol(sp$X)
  mu <- exp(drop(sp$X %*% f$th[1:k]) + sp$off)
  al <- if (cm == "nb2" && !boundary) exp(f$th[["lnalpha"]]) else 0
  p0 <- if (al > 0) (1 + al * mu)^(-1 / al) else exp(-mu)
  list(fit = f, ll = f$ll, b = f$th[1:k], lnalpha = if (al > 0) log(al) else NA_real_, boundary = boundary, mu = mu, p0 = p0,
       n_params = k + (al > 0))
}

zi_starts <- function(sp, plain) {
  k <- ncol(sp$X); kz <- ncol(sp$Z)
  la <- if (sp$model == "zinb") (if (is.na(plain$lnalpha)) log(0.1) else plain$lnalpha) else NULL
  zero <- as.numeric(sp$y == 0)
  gA <- tryCatch(suppressWarnings(glm.fit(sp$Z, zero, weights = sp$w, family = binomial(link = sp$link),
                                          control = list(maxit = 100)))$coefficients, error = function(e) rep(0, kz))
  gA[!is.finite(gA)] <- 0
  gA[kz] <- gA[kz] - 1
  W <- sum(sp$w)
  s <- min(max((sum(sp$w * zero) - sum(sp$w * plain$p0)) / W, 0.01), 0.5)
  gB <- rep(0, kz); gB[kz] <- if (sp$link == "logit") qlogis(s) else qnorm(s)
  list(A = c(plain$b, gA, la), B = c(plain$b, gB, la))
}

zi_fit <- function(sp, maxit = 500) {
  plain <- zi_plain(sp)
  st <- zi_starts(sp, plain)
  fA <- zi_newton(st$A, sp, maxit)
  fB <- zi_newton(st$B, sp, maxit)
  conv <- c(A = fA$status == "converged", B = fB$status == "converged")
  pick <- if (all(conv)) (if (fB$ll > fA$ll) "B" else "A") else if (conv[["B"]]) "B" else if (conv[["A"]]) "A" else (if (fB$ll > fA$ll) "B" else "A")
  f <- if (pick == "A") fA else fB
  f$start <- pick
  f$ll_A <- fA$ll; f$ll_B <- fB$ll
  f$status_A <- fA$status; f$status_B <- fB$status
  f$starts_differ <- all(conv) && abs(fA$ll - fB$ll) > 1e-6 * abs(f$ll)
  f$plain <- plain
  if (f$status == "converged" && !(f$sg < 1e-9)) stop(sprintf("zi_fit: standardized gradient %.3g", f$sg))
  f
}

zi_boundary <- function(f, sp) {
  kx <- ncol(sp$X); kz <- ncol(sp$Z)
  zeta <- drop(sp$Z %*% f$theta[kx + seq_len(kz)])
  pmax_ <- max(if (sp$link == "logit") plogis(zeta) else pnorm(zeta))
  pmax_ < 1e-8 && abs(f$ll - f$plain$ll) <= 1e-8 * abs(f$plain$ll)
}

zi_vcov <- function(f, type, cl = NULL) {
  n <- nrow(f$S)
  V <- switch(type,
    oim = f$Hi,
    robust = f$Hi %*% crossprod(f$S) %*% f$Hi * n / (n - 1),
    cluster = { Sc <- rowsum(f$S, cl); G <- nrow(Sc); f$Hi %*% crossprod(Sc) %*% f$Hi * G / (G - 1) })
  dimnames(V) <- dimnames(f$Hi)
  V
}

# Per-row quantities at theta for the design matrices given (X, Z may be
# modified copies: a factor level set for every row, or a single mean row)
zi_pred <- function(theta, sp, X = sp$X, Z = sp$Z, off = sp$off) {
  kx <- ncol(sp$X); kz <- ncol(sp$Z)
  b <- theta[seq_len(kx)]; g <- theta[kx + seq_len(kz)]
  a <- if (sp$model == "zinb") theta[[kx + kz + 1]] else 0
  mu <- exp(drop(X %*% b) + off)
  L <- zi_link(drop(Z %*% g), sp$link)
  P0 <- zi_lp0(mu, a, sp$model)
  list(mu = mu, pi = L$F, f = L$f, r = L$r, p0 = exp(P0$lp), lp_e = P0$e, lp_a = P0$a, b = b, g = g, a = a)
}

# E(y) per row and its Jacobian rows (n x p)
zi_EJ <- function(theta, sp, X, Z, off = sp$off) {
  P <- zi_pred(theta, sp, X, Z, off)
  E <- (1 - P$pi) * P$mu
  J <- cbind(E * X, -P$f * P$mu * Z, if (sp$model == "zinb") 0)
  list(E = E, J = J, P = P)
}

zi_set_level <- function(M, fac, l) {
  cn <- grep(paste0("^[0-9]+\\.", fac, "$"), colnames(M))
  if (length(cn)) {
    M[, cn] <- 0
    k <- match(paste0(l, ".", fac), colnames(M))
    if (!is.na(k)) M[, k] <- 1
  }
  M
}

zi_margins <- function(theta, sp, covs, facs, levels) {
  w <- sp$w / sum(sp$w)
  kx <- ncol(sp$X); kz <- ncol(sp$Z); p <- length(theta)
  base <- zi_EJ(theta, sp, sp$X, sp$Z)
  P <- base$P
  ame_est <- c(); ame_J <- NULL; nmA <- c()
  for (v in covs) {
    jx <- match(v, colnames(sp$X)); jz <- match(v, colnames(sp$Z))
    bj <- if (is.na(jx)) 0 else P$b[[jx]]
    gj <- if (is.na(jz)) 0 else P$g[[jz]]
    d <- (1 - P$pi) * P$mu * bj - P$f * P$mu * gj
    Jb <- d * sp$X; if (!is.na(jx)) Jb[, jx] <- Jb[, jx] + (1 - P$pi) * P$mu
    Jg <- -P$f * P$mu * (bj + P$r * gj) * sp$Z; if (!is.na(jz)) Jg[, jz] <- Jg[, jz] - P$f * P$mu
    J <- cbind(Jb, Jg, if (sp$model == "zinb") 0)
    ame_est <- c(ame_est, sum(w * d)); ame_J <- rbind(ame_J, colSums(w * J)); nmA <- c(nmA, v)
  }
  pm_est <- c(); pm_J <- NULL; nmP <- c()
  for (fac in facs) {
    lv <- levels[[fac]]
    at <- lapply(lv, function(l) zi_EJ(theta, sp, zi_set_level(sp$X, fac, l), zi_set_level(sp$Z, fac, l)))
    for (i in seq_along(lv)) {
      pm_est <- c(pm_est, sum(w * at[[i]]$E)); pm_J <- rbind(pm_J, colSums(w * at[[i]]$J)); nmP <- c(nmP, paste0(lv[i], ".", fac))
      if (i > 1) {
        ame_est <- c(ame_est, sum(w * (at[[i]]$E - at[[1]]$E))); ame_J <- rbind(ame_J, colSums(w * (at[[i]]$J - at[[1]]$J)))
        nmA <- c(nmA, paste0(lv[i], ".", fac))
      }
    }
  }
  # MEMs: both designs at their weighted means, exposure averaged
  xbar <- colSums(sp$w * sp$X) / sum(sp$w); zbar <- colSums(sp$w * sp$Z) / sum(sp$w)
  ebar <- sum(sp$w * exp(sp$off)) / sum(sp$w)
  X1 <- matrix(xbar, 1, dimnames = list(NULL, colnames(sp$X))); Z1 <- matrix(zbar, 1, dimnames = list(NULL, colnames(sp$Z)))
  mem_est <- c(); mem_J <- NULL; nmM <- c()
  m0 <- zi_EJ(theta, sp, X1, Z1, log(ebar))
  Pm <- m0$P
  for (v in covs) {
    jx <- match(v, colnames(sp$X)); jz <- match(v, colnames(sp$Z))
    bj <- if (is.na(jx)) 0 else Pm$b[[jx]]
    gj <- if (is.na(jz)) 0 else Pm$g[[jz]]
    d <- (1 - Pm$pi) * Pm$mu * bj - Pm$f * Pm$mu * gj
    Jb <- d * xbar; if (!is.na(jx)) Jb[jx] <- Jb[jx] + (1 - Pm$pi) * Pm$mu
    Jg <- -Pm$f * Pm$mu * (bj + Pm$r * gj) * zbar; if (!is.na(jz)) Jg[jz] <- Jg[jz] - Pm$f * Pm$mu
    mem_est <- c(mem_est, d); mem_J <- rbind(mem_J, c(Jb, Jg, if (sp$model == "zinb") 0)); nmM <- c(nmM, v)
  }
  at_vec <- c()
  for (v in covs) at_vec[v] <- if (v %in% names(xbar)) xbar[[v]] else zbar[[v]]
  for (fac in facs) {
    lv <- levels[[fac]]
    src <- if (any(grepl(paste0("\\.", fac, "$"), names(xbar)))) xbar else zbar
    props <- vapply(lv[-1], function(l) { k <- paste0(l, ".", fac); if (k %in% names(src)) src[[k]] else 0 }, 0)
    at_vec[paste0(lv[1], ".", fac)] <- 1 - sum(props)
    for (i in seq_along(lv)[-1]) at_vec[paste0(lv[i], ".", fac)] <- props[i - 1]
    e1 <- zi_EJ(theta, sp, zi_set_level(X1, fac, lv[1]), zi_set_level(Z1, fac, lv[1]), log(ebar))
    for (l in lv[-1]) {
      el <- zi_EJ(theta, sp, zi_set_level(X1, fac, l), zi_set_level(Z1, fac, l), log(ebar))
      mem_est <- c(mem_est, el$E - e1$E); mem_J <- rbind(mem_J, el$J - e1$J); nmM <- c(nmM, paste0(l, ".", fac))
    }
  }
  names(ame_est) <- nmA; names(pm_est) <- nmP; names(mem_est) <- nmM
  list(ame = list(est = ame_est, J = ame_J), mem = list(est = mem_est, J = mem_J, at = at_vec),
       pm = list(est = pm_est, J = pm_J))
}

zi_prk <- function(theta, sp, K) {
  w <- sp$w / sum(sp$w)
  P <- zi_pred(theta, sp)
  al <- if (sp$model == "zinb") exp(P$a) else 0
  est <- c(); J <- NULL; Psum <- 0; Jsum <- 0
  for (k in 0:(K - 1)) {
    if (k == 0) {
      pk <- P$pi + (1 - P$pi) * P$p0
      jb <- (1 - P$pi) * P$p0 * P$lp_e; jg <- P$f * (1 - P$p0); ja <- (1 - P$pi) * P$p0 * P$lp_a
    } else {
      if (sp$model == "zip") { pc <- dpois(k, P$mu); de <- k - P$mu; da <- 0 * P$mu }
      else {
        m <- 1 / al
        pc <- dnbinom(k, size = m, mu = P$mu)
        de <- (k - P$mu) / (1 + al * P$mu)
        da <- (log1p(al * P$mu) - (digamma(k + m) - digamma(m))) / al + de
      }
      pk <- (1 - P$pi) * pc
      jb <- (1 - P$pi) * pc * de; jg <- -P$f * pc; ja <- (1 - P$pi) * pc * da
    }
    jk <- c(colSums(w * jb * sp$X), colSums(w * jg * sp$Z), if (sp$model == "zinb") sum(w * ja))
    est <- c(est, sum(w * pk)); J <- rbind(J, jk)
    Psum <- Psum + sum(w * pk); Jsum <- Jsum + jk
  }
  est <- c(est, 1 - Psum); J <- rbind(J, -Jsum)
  names(est) <- c(as.character(0:(K - 1)), paste0(K, "+"))
  list(est = est, J = J)
}

zi_pibar <- function(theta, sp) {
  w <- sp$w / sum(sp$w)
  P <- zi_pred(theta, sp)
  list(est = sum(w * P$pi), J = c(rep(0, ncol(sp$X)), colSums(w * P$f * sp$Z), if (sp$model == "zinb") 0))
}
