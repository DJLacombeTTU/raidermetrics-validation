# proto_sim.R (exploration, F1): the proposed generator of sim_fractional, checked
# by simulation: E(y | x) = G(x'b) row by row, and the shares at 0 and 1.
# y = B ~ Bernoulli(mu) via U1 <= mu with probability pi_b = 0.2 (indicator
# M < 0.2), else a beta draw qbeta(U2, phi mu, phi (1 - mu)), phi = 6; U1 and
# U2 from the cluster copula, rho = 0.3. Seeds here are scratch-only.
# Exploration code (FRACTIONAL_SPEC.md, Phase F1): written in
# jamovi_dev\f0_work on 2026-11-01 and added to the repository unchanged but
# for its paths. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/proto_sim.R
source("validation/r_validation_lib.R")
validation_lib_use("proto", c("haven"))
d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_ols_pw.dta")))
X <- cbind(1, d$x1, d$x2, d$f1 == 2, d$f1 == 3)
slopes <- c(0.5, -0.4, 0.3, 0.6)
for (link in c("logit", "probit")) {
  G <- if (link == "logit") plogis else pnorm
  s <- if (link == "logit") slopes else slopes * sqrt(3) / pi * 1.0
  a <- uniroot(function(a) mean(G(a + X[, -1] %*% s)) - 0.25, c(-5, 5), tol = 1e-14)$root
  mu <- drop(G(a + X[, -1] %*% s))
  set.seed(99)
  R <- 20000
  n <- nrow(d); G_cl <- max(d$cluster_id)
  acc <- numeric(n); acc2 <- numeric(n); z0 <- 0; z1 <- 0
  for (r in 1:R) {
    ag <- rnorm(G_cl); bg <- rnorm(G_cl)
    U1 <- pnorm(sqrt(0.3) * ag[d$cluster_id] + sqrt(0.7) * rnorm(n))
    U2 <- pnorm(sqrt(0.3) * bg[d$cluster_id] + sqrt(0.7) * rnorm(n))
    M <- runif(n)
    y <- ifelse(M < 0.2, as.numeric(U1 <= mu), qbeta(U2, 6 * mu, 6 * (1 - mu)))
    acc <- acc + y; acc2 <- acc2 + y^2; z0 <- z0 + sum(y == 0); z1 <- z1 + sum(y == 1)
  }
  m <- acc / R; v <- acc2 / R - m^2
  zstat <- (m - mu) / sqrt(v / R)
  cat(sprintf("%s: intercept %.10f; mean mu %.6f; share at 0 %.4f (pi_b E(1 - mu) = %.4f), at 1 %.4f (%.4f)\n", link, a, mean(mu),
              z0 / (R * n), 0.2 * mean(1 - mu), z1 / (R * n), 0.2 * mean(mu)))
  cat(sprintf("  row means over %d draws minus mu: max |z| %.2f over %d rows (|z| > 3.5 in %d); mean of z %.4f, sd %.4f\n",
              R, max(abs(zstat)), n, sum(abs(zstat) > 3.5), mean(zstat), sd(zstat)))
  cat(sprintf("  Var(y | x) / (mu (1 - mu)): range %.3f to %.3f (theory: pi_b + (1 - pi_b) / (1 + phi) = %.4f)\n",
              min(v / (mu * (1 - mu))), max(v / (mu * (1 - mu))), 0.2 + 0.8 / 7))
}
