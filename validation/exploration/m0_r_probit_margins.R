# m0_r_probit_margins.R (scratch, M0 part 3): probit AMEs by formula (composite
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
# Gauss-Legendre derivative integrals; Jacobian by numDeriv's Richardson) at the
# reference estimate, against Stata's margins after mprobit (15 points, default
# tolerances, so the estimate itself is 1.6e-8 from the reference)
.libPaths(c(normalizePath("../tools/r_validation_lib", winslash = "/"), .libPaths()))
suppressPackageStartupMessages({ library(haven); library(numDeriv) })
load("../m0_work/m0_r_probit.RData")
d <- as.data.frame(read_dta("validation/output/28_sim_multinomial.dta"))
st <- as.data.frame(read_dta("validation/output/28_stata_multinomial_results.dta"))
sv <- function(case, q, term) { r <- st[st$case == case & st$quantity == q & st$term == term, "value"]; stopifnot(length(r) == 1); r }
X <- unname(cbind(1, as.numeric(d$x1), as.numeric(d$x2), as.numeric(d$f1 == 2), as.numeric(d$f1 == 3)))
n <- nrow(X); kp <- 5; J <- 4
g <- local({ K <- 20; i <- seq_len(K - 1); b <- i / sqrt(4 * i^2 - 1); Jm <- matrix(0, K, K); Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- b
  e <- eigen(Jm, symmetric = TRUE); list(t = e$values, w = 2 * e$vectors[1, ]^2) })
edges <- seq(-14, 14, by = 1); z <- unlist(lapply(edges[-length(edges)], function(a) a + (g$t + 1) / 2)); wz <- rep(g$w / 2, length(edges) - 1)
Pall <- function(B, X) {
  E <- X %*% B; Z <- matrix(z, nrow(X), length(z), byrow = TRUE); W <- matrix(wz * dnorm(z), nrow(X), length(z), byrow = TRUE)
  sapply(1:J, function(j) { r <- W; for (m in setdiff(1:J, j)) r <- r * pnorm(Z + E[, j] - E[, m]); rowSums(r) })
}
ame <- function(th) {
  B <- cbind(0, matrix(th, kp)); out <- c()
  for (v in 2:3) { h <- 1e-5; Bp <- B; Bm <- B   # derivative in x_v by a central difference of the exact probabilities
    Xp <- X; Xp[, v] <- Xp[, v] + h; Xm <- X; Xm[, v] <- Xm[, v] - h
    out <- c(out, colMeans((Pall(B, Xp) - Pall(B, Xm)) / (2 * h))) }
  for (lv in 4:5) { X1 <- X; X1[, 4:5] <- 0; X1[, lv] <- 1; X0 <- X; X0[, 4:5] <- 0; out <- c(out, colMeans(Pall(B, X1) - Pall(B, X0))) }
  out
}
a <- ame(th_ref); Jm <- jacobian(ame, th_ref); se <- sqrt(diag(Jm %*% V_ref %*% t(Jm)))
tn <- c(paste0("x1:", c("1bn", 2:4), "._predict"), paste0("x2:", c("1bn", 2:4), "._predict"), paste0("2.f1:", c("1bn", 2:4), "._predict"), paste0("3.f1:", c("1bn", 2:4), "._predict"))
sb <- sapply(tn, function(t) sv("j_ame", "b", t)); ss <- sapply(tn, function(t) sv("j_ame", "se", t))
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
cat(sprintf("probit AMEs: estimates %.3g, SEs %.3g from Stata's margins after mprobit (15 points, default tolerances)\n", rel(a, sb), rel(se, ss)))
cat("sums across outcomes (formula):", signif(tapply(a, rep(1:4, each = 4), sum), 3), "\n")
