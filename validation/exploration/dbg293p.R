# dbg293p.R: development only: replication 293 probit, the reference's random start 3, followed by the package's Newton
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\z2b, whose relative paths it keeps.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv"); base$f1 <- factor(base$f1, levels = f1_levels); f1c <- as.integer(base$f1); n <- 2000
eta0 <- -2.934827518208 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
pi_true <- plogis(-1.2 + 0.6 * base$x2 - 0.5 * (f1c == 3))
r <- 293; link <- "probit"
set.seed(46761027 + r); d <- base; d$months <- sample.int(31, n, replace = TRUE) + 5L
V <- runif(n); g <- qgamma(runif(n), shape = 1, scale = 1); U <- runif(n)
y <- ifelse(V < pi_true, 0, qpois(U, d$months * exp(eta0) * g))
X <- cbind(intercept = 1, x1 = d$x1, x2 = d$x2, m = as.numeric(f1c == 2), h = as.numeric(f1c == 3))
Z <- cbind(intercept = 1, x2 = d$x2, m = as.numeric(f1c == 2), h = as.numeric(f1c == 3))
off <- log(d$months); w <- rep(1, n)
pl <- countreg_plain_fit(X, y, off, w, "zinb", 300)
nr <- countreg_zi_newton(X, Z, y, off, w, "zinb", link, countreg_zi_starts(X, Z, y, w, link, pl, "zinb"), 300)
set.seed(47461027 + 6 * (r - 1) + 4); Ur <- matrix(runif(40, -40, 40), 10, 4, byrow = TRUE)
out <- rbind(fit = nr$theta)
lls <- c(fit = nr$ll)
for (s in 1:10) {
  th <- nr$theta; th[6:9] <- Ur[s, ]
  f <- countreg_zi_newton(X, Z, y, off, w, "zinb", link, list(A = th), 300)
  out <- rbind(out, f$theta); lls <- c(lls, f$ll); rownames(out)[nrow(out)] <- sprintf("start %d %s", s, f$status)
}
colnames(out) <- c(paste0("b_", colnames(X)), paste0("g_", colnames(Z)), "lnalpha")
print(cbind(ll = round(lls, 4), signif(out[, 6:10], 4)))
cat("High income: n", sum(f1c == 3), "zeros", sum(y[f1c == 3] == 0), "\n")
