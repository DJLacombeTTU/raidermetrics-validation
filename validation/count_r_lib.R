# count_r_lib.R
#
# The R reference's Poisson and NB2 likelihoods for the count regression
# analyses (COUNT_SPEC.md, Section 1), shared by validation scripts 45b and
# 47 (and 49 at C3) so that the edge and grid references are one
# implementation; also by 1.1.0's 80b, 81b, 85b and 86, 1.2.0's 91b, 92b, 92d and
# 93b, and 1.3.0's 95b and 97b. Validation-only; sourced from the repository root after
# r_validation_lib.R. Base R only. It shares no code with the package's
# estimator or with Stata's cntml.
#
# cnt_design(d, covs, fac)  the design with Stata's term names (_cons, the
#     covariates, <level>.<factor> for every level but the first present),
#     collinear columns dropped by pivoted QR (tolerance 1e-10), the later
#     column of a set, as Stata's omitted terms; the tolerance is fixed here,
#     never derived from a fitting tolerance (COUNT_SPEC.md, Section 4, "Notes
#     on references": glm.fit's rank tolerance shrinks with epsilon)
# cnt_rows(y, eta, la, w, model)  per row: ll, the scores in eta and ln alpha,
#     and the observed information's three entries, NB2 in the stable sums
#     when alpha < 1e-4, max(y) is between 1 and 1e5 and every y is a whole
#     number, and by lgamma, digamma and trigamma otherwise (the switch of
#     45a's cntml); with stable_all = TRUE (script 49; the package's rule
#     from C3) the stable sums whatever alpha. The default, FALSE, is the rule
#     scripts 45b and 47 ran with, so their reference files are reproduced.
#     The log likelihood of the lgamma branch is in the large-count form
#     (cnt_lgamma_diff() for y >= 1e5, and -y log1p(1/(alpha mu)))
# cnt_fit(X, y, off, w, model, start)  Newton on (b[, ln alpha]) with the
#     analytic information and step-halving, from the Poisson maximizer
#     (glm.fit at its default tolerance, then Newton) and, for NB2, ln alpha
#     from the moment estimate; stops when g'H^-1 g < 1e-24, or when three
#     steps in a row fail to raise ll; asserts the standardized gradient
#     max_k |g_k| sqrt((H^-1)_kk) below 1e-9, or below 1e-6 where the steps
#     stalled (the round-off floor of very large counts; roundoff = TRUE)
# cnt_vcov(f, type, cl)  oim H^-1; robust n/(n - 1) H^-1 S'S H^-1; cluster
#     G/(G - 1) H^-1 (sum_g S_g S_g') H^-1; n and G count rows and clusters
# cnt_nb2_boundary(X, y, off, w)  whether NB2's maximum lies at alpha = 0
#     (COUNT_SPEC.md, CD9): the score in alpha at alpha = 0 and the Poisson
#     fit, s0 = sum w {(y - mu)^2 - y} / 2, is not positive, and the profile
#     log likelihood at ln alpha = -1, -3, -6, -10, -20, -30 (b refitted at
#     each, the stable sums) never exceeds the Poisson ll by more than 1e-10
#     relative
# freq_cap(y, w)  the frequency table's cap K (COUNT_SPEC.md, CD5)

cnt_design <- function(d, covs, fac) {
  X <- matrix(1, nrow(d), 1, dimnames = list(NULL, "_cons"))
  for (v in covs) { X <- cbind(X, as.numeric(d[[v]])); colnames(X)[ncol(X)] <- v }
  if (!is.null(fac)) {
    levs <- sort(unique(d[[fac]]))
    for (l in levs[-1]) { X <- cbind(X, as.numeric(d[[fac]] == l)); colnames(X)[ncol(X)] <- paste0(l, ".", fac) }
  }
  q <- qr(X, tol = 1e-10)
  keep <- sort(q$pivot[seq_len(q$rank)])
  list(X = X[, keep, drop = FALSE], omitted = colnames(X)[-keep])
}

cnt_stable_sums <- function(y, al) {
  m <- 1 / al
  s1 <- s2 <- s3 <- numeric(length(y))
  for (j in seq_len(max(y)) - 1) {
    k <- y > j
    s1[k] <- s1[k] + log1p(j * al)
    s2[k] <- s2[k] + 1 / (m + j)
    s3[k] <- s3[k] - 1 / (m + j)^2
  }
  list(L1 = s1, dpsi = s2, dtri = s3)
}

# ln G(y + m) - ln G(y + 1) for large y (y >= 1e5), by Stirling's series
# without the large cancelling terms: with a = y + m and b = y + 1,
# (m - 1) ln b + (a - 1/2) log1p((m - 1)/b) - (m - 1) + 1/(12 a) - 1/(12 b)
# - 1/(360 a^3) + 1/(360 b^3); within 1.5e-11 of -lbeta(m, y + 1) - ln(y + m)
# + ln G(m) for y from 1e5 to 1e6 and m from 0.05 to 1e4 (checked in C2)
cnt_lgamma_diff <- function(y, m) {
  a <- y + m; b <- y + 1
  (m - 1) * log(b) + (a - 0.5) * log1p((m - 1) / b) - (m - 1) + 1 / (12 * a) - 1 / (12 * b) - 1 / (360 * a^3) + 1 / (360 * b^3)
}

cnt_rows <- function(y, eta, la, w, model, stable_all = FALSE) {
  mu <- exp(eta)
  if (model == "poisson")
    return(list(ll = w * (y * eta - mu - lgamma(y + 1)), ge = w * (y - mu), hee = -w * mu, stable = NA))
  al <- exp(la); m <- 1 / al
  stable <- (stable_all || al < 1e-4) && max(y) >= 1 && max(y) <= 1e5 && all(y == floor(y))
  if (stable) {
    ss <- cnt_stable_sums(y, al); dpsi <- ss$dpsi; dtri <- ss$dtri
    lli <- ss$L1 - lgamma(y + 1) + y * eta - (m + y) * log1p(al * mu)
  } else {
    dpsi <- digamma(y + m) - digamma(m)
    dtri <- trigamma(y + m) - trigamma(m)
    # the large-count form: ln G(y + m) - ln G(y + 1) by Stirling's series for
    # y >= 1e5, and y ln alpha + y eta - y ln(1 + alpha mu) = -y log1p(1/(alpha mu))
    C <- ifelse(y >= 1e5, cnt_lgamma_diff(y, m), lgamma(y + m) - lgamma(y + 1))
    lli <- C - lgamma(m) - ifelse(y > 0, y * log1p(1 / (al * mu)), 0) - m * log1p(al * mu)
  }
  L <- log1p(al * mu) - dpsi
  q <- 1 + al * mu
  list(ll = w * lli,
       ge = w * (y - mu) / q, ga = w * (L / al + (y - mu) / q),
       hee = -w * mu * (1 + al * y) / q^2, hea = -w * (y - mu) * al * mu / q^2,
       haa = w * (mu / q + m^2 * dtri - L / al - (y - mu) * al * mu / q^2), stable = stable)
}

cnt_eval <- function(th, X, y, off, w, model, stable_all = FALSE) {
  k <- ncol(X)
  eta <- drop(X %*% th[1:k]) + off
  r <- cnt_rows(y, eta, if (model == "nb2") th[[k + 1]] else NA, w, model, stable_all)
  if (model == "poisson") {
    S <- X * r$ge
    H <- -crossprod(X, X * r$hee)
  } else {
    S <- cbind(X * r$ge, lnalpha = r$ga)
    hea <- colSums(X * r$hea)
    H <- -rbind(cbind(crossprod(X, X * r$hee), hea), c(hea, sum(r$haa)))
  }
  list(ll = sum(r$ll), g = colSums(S), S = S, H = H, stable = r$stable)
}

cnt_fit <- function(X, y, off, w, model, start = NULL, max_steps = 500, stable_all = FALSE) {
  k <- ncol(X)
  if (is.null(start)) {
    p <- suppressWarnings(glm.fit(X, y, weights = w, offset = off, family = poisson()))
    th <- p$coefficients
    th[is.na(th)] <- 0
    if (model == "nb2") {
      th <- cnt_fit(X, y, off, w, "poisson", start = th, stable_all = stable_all)$th
      mu <- exp(drop(X %*% th) + off)
      a0 <- sum(w * ((y - mu)^2 - y)) / sum(w * mu^2)
      th <- c(th, lnalpha = log(max(a0, 1e-3)))
    }
  } else th <- start
  steps <- 0
  stalled <- 0
  for (it in seq_len(max_steps)) {
    e <- cnt_eval(th, X, y, off, w, model, stable_all)
    dd <- solve(e$H, e$g)
    gHg <- sum(e$g * dd)
    if (gHg < 1e-24) break
    if (gHg < 0) dd <- e$g / max(1, max(abs(e$g)))
    t <- 1
    while (cnt_eval(th + t * dd, X, y, off, w, model, stable_all)$ll < e$ll - 1e-12 * (1 + abs(e$ll)) && t > 2^-40) t <- t / 2
    th_new <- th + t * dd
    stalled <- if (cnt_eval(th_new, X, y, off, w, model, stable_all)$ll <= e$ll) stalled + 1 else 0
    th <- th_new
    steps <- steps + 1
    if (stalled >= 3) break
  }
  e <- cnt_eval(th, X, y, off, w, model, stable_all)
  Hi <- solve(e$H)
  sg <- max(abs(e$g) * sqrt(diag(Hi)))
  # Below 1e-9, or, where Newton can no longer raise ll (three steps in a
  # row), below 1e-6: the round-off floor of very large counts (y + 1e9),
  # recorded as roundoff = TRUE
  roundoff <- !(sg < 1e-9) && stalled >= 3 && sg < 1e-6
  if (!(sg < 1e-9) && !roundoff) stop(sprintf("cnt_fit (%s): standardized gradient %.3g after %d steps", model, sg, steps))
  nm <- c(colnames(X), if (model == "nb2") "lnalpha")
  names(th) <- nm
  dimnames(Hi) <- list(nm, nm)
  colnames(e$S) <- nm
  list(th = th, H = e$H, Hi = Hi, S = e$S, ll = e$ll, sg = sg, gHg = sum(e$g * solve(e$H, e$g)), steps = steps, stable = e$stable,
       roundoff = roundoff)
}

cnt_vcov <- function(f, type, cl = NULL) {
  n <- nrow(f$S)
  V <- switch(type,
    oim = f$Hi,
    robust = f$Hi %*% crossprod(f$S) %*% f$Hi * n / (n - 1),
    cluster = { Sc <- rowsum(f$S, cl); G <- nrow(Sc); f$Hi %*% crossprod(Sc) %*% f$Hi * G / (G - 1) })
  dimnames(V) <- dimnames(f$Hi)
  V
}

cnt_nb2_boundary <- function(X, y, off, w, stable_all = FALSE) {
  fp <- cnt_fit(X, y, off, w, "poisson", stable_all = stable_all)
  mu <- exp(drop(X %*% fp$th) + off)
  s0 <- sum(w * ((y - mu)^2 - y)) / 2
  gaps <- vapply(c(-1, -3, -6, -10, -20, -30), function(la) {
    b <- fp$th
    for (it in 1:100) {
      e <- cnt_eval(c(b, la), X, y, off, w, "nb2", stable_all)
      k <- ncol(X)
      d <- solve(e$H[1:k, 1:k], e$g[1:k])
      b <- b + d
      if (sum(e$g[1:k] * d) < 1e-24) break
    }
    cnt_eval(c(b, la), X, y, off, w, "nb2", stable_all)$ll - fp$ll
  }, 0)
  list(boundary = s0 <= 0 && all(gaps <= 1e-10 * abs(fp$ll)), s0 = s0, profile_gap = gaps, poisson = fp)
}

freq_cap <- function(y, w = rep(1, length(y)), threshold = 0.05, max_k = 20) {
  W <- sum(w)
  k <- 1
  while (sum(w[y >= k]) / W > threshold) k <- k + 1
  max(1, min(k, max(y), max_k))
}
