# dbg293sep.R: development only: replication 293, is the joint ray a one-sided separation of zero rows in the inflation design?
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\z2b, whose relative paths it keeps.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv"); base$f1 <- factor(base$f1, levels = f1_levels); f1c <- as.integer(base$f1); n <- 2000
eta0 <- -2.934827518208 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
pi_true <- plogis(-1.2 + 0.6 * base$x2 - 0.5 * (f1c == 3))
r <- 293
set.seed(46761027 + r); d <- base; d$months <- sample.int(31, n, replace = TRUE) + 5L
V <- runif(n); g <- qgamma(runif(n), shape = 1, scale = 1); U <- runif(n)
y <- ifelse(V < pi_true, 0, qpois(U, d$months * exp(eta0) * g))
Z <- cbind(intercept = 1, x2 = d$x2, m = as.numeric(f1c == 2), h = as.numeric(f1c == 3))
ray <- c(-1401.9, 580.07, -370.35, -518.92)
s <- drop(Z %*% ray)
cat("ray: rows z'd > 0:", sum(s > 0), " of which y > 0:", sum(s > 0 & y > 0), "; rows z'd < 0 with y > 0:", sum(s < 0 & y > 0), "\n")
print(table(f1 = f1c, side = sign(s), zero = y == 0))
cat("x2 range by income, zero rows vs positive rows:\n")
for (k in 1:3) cat(k, "zeros", round(range(d$x2[f1c == k & y == 0]), 3), "positives", round(range(d$x2[f1c == k & y > 0]), 3), "\n")
gl <- suppressWarnings(glm.fit(Z, as.numeric(y == 0), family = binomial(), control = list(maxit = 100)))
cat("auxiliary logit of y == 0 on Z: converged", gl$converged, "; coefficients", signif(gl$coefficients, 4), "\n")
cat("  fitted > 1 - 1e-8:", sum(gl$fitted.values > 1 - 1e-8), "; of those y > 0:", sum(gl$fitted.values > 1 - 1e-8 & y > 0), "\n")
cat("  direction cosine with the ray:", sum(gl$coefficients * ray) / sqrt(sum(gl$coefficients^2) * sum(ray^2)), "\n")
