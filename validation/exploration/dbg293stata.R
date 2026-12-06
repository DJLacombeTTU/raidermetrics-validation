# dbg293stata.R: development only: export design B replication 293 for Stata and record the package's interior point and the point on the ray
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\z2b, whose relative paths it keeps.
source("validation/r_validation_lib.R"); validation_lib_use("dbg293stata", c("pkgload"))
suppressMessages(pkgload::load_all(".", quiet = TRUE))
out <- file.path(gsub("\\\\", "/", Sys.getenv("USERPROFILE")), "Desktop/jamovi_dev/z2b/rep293")
dir.create(out, showWarnings = FALSE)
f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv"); base$f1 <- factor(base$f1, levels = f1_levels); f1c <- as.integer(base$f1); n <- 2000
eta0 <- -2.934827518208 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
pi_true <- plogis(-1.2 + 0.6 * base$x2 - 0.5 * (f1c == 3))
r <- 293
set.seed(46761027 + r); d <- base; d$months <- sample.int(31, n, replace = TRUE) + 5L
V <- runif(n); g <- qgamma(runif(n), shape = 1, scale = 1); U <- runif(n)
y <- ifelse(V < pi_true, 0, qpois(U, d$months * exp(eta0) * g))
write.csv(data.frame(y = y, x1 = sprintf("%.17g", d$x1), x2 = sprintf("%.17g", d$x2), f1 = f1c, months = d$months),
          file.path(out, "rep293.csv"), row.names = FALSE, quote = FALSE)
X <- cbind(intercept = 1, x1 = d$x1, x2 = d$x2, m = as.numeric(f1c == 2), h = as.numeric(f1c == 3))
Z <- cbind(intercept = 1, x2 = d$x2, m = as.numeric(f1c == 2), h = as.numeric(f1c == 3))
off <- log(d$months); w <- rep(1, n)
nm <- c(paste0("b_", colnames(X)), paste0("g_", colnames(Z)), "lnalpha")
ray_d <- c(-1.000, 0.416, -0.266, -0.372)
rows <- list()
for (link in c("logit", "probit")) {
  pl <- countreg_plain_fit(X, y, off, w, "zinb", 300)
  nr <- countreg_zi_newton(X, Z, y, off, w, "zinb", link, countreg_zi_starts(X, Z, y, w, link, pl, "zinb"), 300)
  Z0 <- Z[y == 0, ]
  th <- nr$theta; th[5 + 1:4] <- th[5 + 1:4] + 40 / max(Z0 %*% ray_d) * ray_d
  ry <- countreg_zi_newton(X, Z, y, off, w, "zinb", link, list(A = th), 300)
  for (pt in list(list("interior", nr), list("ray", ry))) {
    f <- pt[[2]]
    se <- tryCatch(sqrt(diag(solve(f$H))), error = function(e) rep(NA_real_, length(f$theta)))
    rows[[length(rows) + 1]] <- data.frame(link = link, point = pt[[1]], status = f$status, ll = sprintf("%.10f", f$ll),
                                           kappa = signif(f$kappa_end, 3), term = nm, b = signif(f$theta, 10), se = signif(se, 6))
  }
}
res <- do.call(rbind, rows)
write.csv(res, file.path(out, "package_points.csv"), row.names = FALSE)
print(res[grepl("^g_|lnalpha", res$term), ], row.names = FALSE)
cat("zeros", sum(y == 0), "positives", sum(y > 0), "\n")
