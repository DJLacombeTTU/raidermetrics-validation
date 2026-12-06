# m0_r_gh_stress.R (scratch, M0 part 3): Gauss-Hermite against integrate() for
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
# extreme differences (small probabilities), plain and log-scale evaluation
options(width = 200)
gh <- function(K) { i <- seq_len(K - 1); Jm <- matrix(0, K, K); Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- sqrt(i / 2)
  e <- eigen(Jm, symmetric = TRUE); list(x = e$values, w = sqrt(pi) * e$vectors[1, ]^2) }
p_int <- function(D) integrate(function(z) { r <- dnorm(z, log = TRUE); for (d in D) r <- r + pnorm(z + d, log.p = TRUE); exp(r) },
                               -Inf, Inf, rel.tol = 1e-12, abs.tol = 0, subdivisions = 5000L)$value
lp_gh <- function(D, r) { z <- sqrt(2) * r$x; l <- log(r$w / sqrt(pi)); for (d in D) l <- l + pnorm(z + d, log.p = TRUE); m <- max(l); m + log(sum(exp(l - m))) }
# Adaptive Gauss-Hermite: nodes centred at the integrand's mode and scaled by its curvature
lp_agh <- function(D, r) {
  lf <- function(z) dnorm(z, log = TRUE) + sum(pnorm(z + D, log.p = TRUE))
  mu <- optimize(function(z) -lf(z), c(-40, 40), tol = 1e-12)$minimum
  h <- 1e-4; c2 <- -(lf(mu + h) - 2 * lf(mu) + lf(mu - h)) / h^2; s <- 1 / sqrt(c2)
  z <- mu + sqrt(2) * s * r$x
  l <- log(r$w) + r$x^2 + log(sqrt(2) * s) + sapply(z, lf)
  m <- max(l); m + log(sum(exp(l - m)))
}
set.seed(35261099)
cases <- list(moderate = matrix(rnorm(300, 0, 1.5), 100), large_neg = matrix(rnorm(300, -6, 2), 100),
              very_neg = matrix(rnorm(300, -12, 3), 100), mixed = matrix(c(rnorm(100, -15, 2), rnorm(100, 5, 2), rnorm(100, 0, 3)), 100))
for (nm in names(cases)) {
  D <- cases[[nm]]
  li <- log(apply(D, 1, p_int))
  cat(sprintf("\n%-9s ln P from %.1f to %.1f (P down to %.2g)\n", nm, min(li), max(li), exp(min(li))))
  for (K in c(20, 40, 60, 100, 200)) {
    r <- gh(K)
    e1 <- max(abs(apply(D, 1, lp_gh, r = r) - li))
    e2 <- max(abs(apply(D, 1, lp_agh, r = r) - li))
    cat(sprintf("  K = %3d: max |error in ln P|, plain GH %.3g; adaptive GH %.3g\n", K, e1, e2))
  }
}
