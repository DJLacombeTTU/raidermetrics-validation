# dbg293r.R: development only: replication 293 probit, the reference's random start 3 with the reference's Newton
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\z2b, whose relative paths it keeps.
source("validation/r_validation_lib.R")
invisible(validation_lib_use("dbg", c("pkgload")))
source("validation/count_r_lib.R"); source("validation/zi_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE))
f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv"); base$f1 <- factor(base$f1, levels = f1_levels); f1c <- as.integer(base$f1); n <- 2000
eta0 <- -2.934827518208 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
pi_true <- plogis(-1.2 + 0.6 * base$x2 - 0.5 * (f1c == 3))
r <- 293
set.seed(46761027 + r); d <- base; d$months <- sample.int(31, n, replace = TRUE) + 5L
V <- runif(n); g <- qgamma(runif(n), shape = 1, scale = 1); U <- runif(n)
y <- ifelse(V < pi_true, 0, qpois(U, d$months * exp(eta0) * g))
dc <- d; dc$f1 <- f1c
sp <- zi_spec(y, zi_design(dc, c("x1", "x2"), "f1")$X, zi_design(dc, "x2", "f1")$X, log(d$months), rep(1, n), "zinb", "probit")
rf <- zi_fit(sp)
cat("reference fit", rf$status, sprintf("%.7f", rf$ll), "\n")
set.seed(47461027 + 6 * (r - 1) + 4); j <- grep("^inflate:", names(rf$theta)); Ur <- matrix(runif(10 * length(j), -40, 40), 10, length(j), byrow = TRUE)
th <- rf$theta; th[j] <- Ur[3, ]
cat("start 3:", round(Ur[3, ], 3), "\n")
f <- zi_newton(th, sp)
cat("end:", f$status, sprintf("%.7f", f$ll), "\n"); print(signif(f$theta, 5))
# the package's ll at the reference's end point, and the package's Newton from there
X <- sp$X; Z <- sp$Z
th2 <- unname(f$theta)
cat("package ll at that point:", sprintf("%.7f", countreg_zi_loglik(th2, X, Z, y, log(d$months), rep(1, n), "zinb", "probit")), "\n")
g2 <- countreg_zi_newton(X, Z, y, log(d$months), rep(1, n), "zinb", "probit", list(A = th2), 300)
cat("package Newton from there:", g2$status, sprintf("%.7f", g2$ll), "\n"); print(signif(setNames(g2$theta, names(f$theta)), 5))
# profile along the reference's travelled direction
for (s in c(0.5, 1, 2, 4, 8)) {
  ths <- th2; ths[j] <- rf$theta[j] + s * (th2[j] - rf$theta[j])
  h <- countreg_zi_newton(X, Z, y, log(d$months), rep(1, n), "zinb", "probit", list(A = ths), 300)
  cat("scale", s, ": ll at the point", sprintf("%.4f", countreg_zi_loglik(ths, X, Z, y, log(d$months), rep(1, n), "zinb", "probit")),
      "; package Newton from it:", h$status, sprintf("%.7f", h$ll), "\n")
}
