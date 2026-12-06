# 37_simulate_fractional.R
#
# The simulated data for the fractional regression analysis (version 0.6;
# FRACTIONAL_SPEC.md, Section 4, "Simulated data"). Run from the repository
# root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/37_simulate_fractional.R
#
# Reads   validation/data/sim_ols_pw.csv and .dta (x1, x2, f1, cluster_id, w),
#         data/sim_ols.omv (only to confirm it is unchanged)
# Writes  validation/data/sim_fractional.dta, validation/data/sim_fractional.csv
#         (LF line endings) and data/sim_fractional.omv (bundled with the module);
#         all three in the folder named by RAIDERMETRICS_REF_DIR instead when it
#         is set (a rerun, which leaves the committed files untouched)
#
# The data: the x1, x2, f1, cluster_id and w of sim_ols_pw, unchanged and in
# the same row order (2,000 rows, 40 clusters), and the outcome stock_share,
# "Share of financial assets held in stocks (simulated)", drawn so that
# E(y | x) = mu = invlogit(x'b) holds exactly:
#   mu_i = invlogit(a + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High), with the
#   intercept a solved before any draw so that the mean of mu is 0.25 (script
#   36 solved the same equation in Mata: -1.5253981433; asserted here within
#   1e-9);
#   with probability 0.2 (M_i < 0.2, M_i uniform) y_i = 1(U1_i <= mu_i), a
#   Bernoulli draw with mean mu_i; otherwise y_i = qbeta(U2_i, 6 mu_i,
#   6 (1 - mu_i)), a beta draw with mean mu_i, strictly between 0 and 1;
#   U1 and U2 from the cluster copula of the binary Monte Carlo (script 18),
#   each with its own normals: U = pnorm(sqrt(0.3) a_g + sqrt(0.7) e_i).
#   From set.seed(seed): a_g (one per cluster), then b_g (one per cluster),
#   then e_i, u_i (normal) and M_i (uniform), each in row order, so the draws
#   depend on nothing but the seed. generate_fractional(seed) does all of this.
#   The mean condition holds by construction: each U is exactly uniform given
#   x, so P(U1 <= mu | x) = mu and qbeta(U2, ...) has exactly the beta
#   distribution with mean mu; M is independent of both, so E(y | x) =
#   0.2 mu + 0.8 mu = mu. The script also shows it empirically: the mean of
#   y - mu within ten bins of x'b, on the drawn data, over the 300 redraws,
#   and over 20,000 further redraws with seeds 38761027 + r (r = 1 to
#   20,000), each set of redraws with a joint Wald test that uses the bins'
#   covariance across redraws (the bins share each dataset's cluster effects).
#
# Seed rule (written before any draw; FRACTIONAL_SPEC.md, Section 4)
#   The first seed from 37261027 upward (at most 37261100) at which every
#   coefficient of the fractional logit fit (5: intercept, x1, x2, Middle,
#   High) lies within 2 SD of its design mean, and the rows at 0 are between
#   12% and 18% and the rows at 1 between 3% and 7%. The design mean and SD of
#   each coefficient come from 300 redraws, generate_fractional(38261027 + r),
#   r = 1 to 300. Each fit is glm(quasibinomial) at epsilon = 1e-14, polished
#   by Newton steps with the observed information to g'H^-1 g < 1e-24.
#   The mean check's 20,000 redraws use 38761027 + r, a block of its own.
#   These seeds overlap no earlier script's: the blocks of
#   MULTINOMIAL_SPEC.md and FRACTIONAL_SPEC.md, Section 4, listed in
#   `forbidden` below. The script asserts this for every seed it uses.

source("validation/r_validation_lib.R")
validation_lib_use("Script 37", c("haven", "jmvReadWrite", "zip"))

f1_levels <- c("Low income", "Middle income", "High income")
rho <- 0.3
pi_b <- 0.2
phi <- 6
slopes <- c(x1 = 0.5, x2 = -0.4, Middle = 0.3, High = 0.6)
R <- 300

base <- read.csv("validation/data/sim_ols_pw.csv")
n <- nrow(base)
stopifnot(n == 2000, identical(names(base), c("y", "x1", "x2", "f1", "cluster_id", "w")))
f1_code <- match(base$f1, f1_levels)
stopifnot(!anyNA(f1_code))
base_dta <- haven::read_dta("validation/data/sim_ols_pw.dta")
stopifnot(
  identical(as.numeric(base_dta$x1), base$x1),
  identical(as.numeric(base_dta$x2), base$x2),
  identical(as.integer(base_dta$f1), f1_code),
  identical(as.integer(base_dta$cluster_id), base$cluster_id),
  identical(as.numeric(base_dta$w), base$w)
)
G <- length(unique(base$cluster_id))
stopifnot(identical(sort(unique(base$cluster_id)), seq_len(G)))
X <- cbind(`(Intercept)` = 1, x1 = base$x1, x2 = base$x2, Middle = as.numeric(f1_code == 2), High = as.numeric(f1_code == 3))
sim_ols_omv_bytes <- readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size)

# The intercept, from the covariates only (before any draw), by Newton's method
eta_s <- drop(X[, -1] %*% slopes)
a <- qlogis(0.25)
for (it in 1:100) {
  m <- plogis(a + eta_s)
  step <- (mean(m) - 0.25) / mean(m * (1 - m))
  a <- a - step
  if (abs(step) < 1e-16) break
}
stopifnot(abs(mean(plogis(a + eta_s)) - 0.25) < 1e-15, abs(a - (-1.5253981433)) < 1e-9)
beta <- c(a, slopes)
names(beta) <- colnames(X)
mu <- plogis(drop(X %*% beta))
cat(sprintf("intercept %.12f (%d Newton steps); mean of mu %.15f; mu from %.4f to %.4f\n", a, it, mean(mu), min(mu), max(mu)))

generate_fractional <- function(seed) {
  set.seed(seed)
  a_g <- rnorm(G)
  b_g <- rnorm(G)
  e <- rnorm(n)
  u <- rnorm(n)
  M <- runif(n)
  U1 <- pnorm(sqrt(rho) * a_g[base$cluster_id] + sqrt(1 - rho) * e)
  U2 <- pnorm(sqrt(rho) * b_g[base$cluster_id] + sqrt(1 - rho) * u)
  yb <- qbeta(U2, phi * mu, phi * (1 - mu))
  stopifnot(all(yb > 0 & yb < 1))
  ifelse(M < pi_b, as.numeric(U1 <= mu), yb)
}

# Seeds: every seed used must lie outside the earlier scripts' streams and the
# other blocks of this analysis
forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527),
                   c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100), c(30261028, 30261327),
                   c(31261027, 31261100), c(32261028, 32261327), c(33261028, 33261527), c(33761028, 33761527),
                   c(33861028, 33861527), c(34261028, 34261527), c(36261027, 36261099),
                   c(39261028, 39261527), c(39761028, 39761527), c(39861028, 39861527),
                   c(40261028, 40261527), c(40761028, 40761527), c(40861028, 40861527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

# The fit: glm at 1e-14, then Newton steps with the observed information
# (the logit's equals the expected information)
fit <- function(y) {
  g <- suppressWarnings(glm.fit(X, y, family = quasibinomial(), control = glm.control(epsilon = 1e-14, maxit = 100)))
  b <- g$coefficients
  for (k in 1:20) {
    p <- plogis(drop(X %*% b))
    gr <- colSums(X * (y - p))
    H <- crossprod(X, X * (p * (1 - p)))
    d <- solve(H, gr)
    if (sum(gr * d) < 1e-24) break
    b <- b + d
  }
  stopifnot(sum(gr * d) < 1e-24)
  b
}

redraws <- t(vapply(seq_len(R), function(r) {
  check_seed(38261027 + r)
  fit(generate_fractional(38261027 + r))
}, numeric(5)))
colnames(redraws) <- colnames(X)
design_mean <- colMeans(redraws)
design_sd <- apply(redraws, 2, sd)
seed <- 37261027
repeat {
  check_seed(seed)
  y <- generate_fractional(seed)
  b_hat <- fit(y)
  z <- (b_hat - design_mean) / design_sd
  s0 <- mean(y == 0)
  s1 <- mean(y == 1)
  if (all(abs(z) <= 2) && s0 >= 0.12 && s0 <= 0.18 && s1 >= 0.03 && s1 <= 0.07) break
  cat(sprintf("seed %d rejected: largest |z| %.2f (%s); at 0 %.4f, at 1 %.4f\n", seed, max(abs(z)), names(z)[which.max(abs(z))], s0, s1))
  seed <- seed + 1
  stopifnot(seed <= 37261100)
}

# Diagnostics ------------------------------------------------------------------
cat(sprintf("\n==== sim_fractional: seed %d\n", seed))
cat("coefficients against the design (", R, " redraws, seeds 38261027 + r):\n", sep = "")
for (j in seq_along(z))
  cat(sprintf("  %-12s estimate %9.4f  design mean %9.4f  (true %7.4f)  SD %.4f  z %6.2f\n", names(z)[j], b_hat[j],
              design_mean[j], beta[j], design_sd[j], z[j]))
cat(sprintf("rows at 0: %d (%.2f%%); interior: %d; at 1: %d (%.2f%%); expected 15%% and 5%%\n",
            sum(y == 0), 100 * s0, sum(y > 0 & y < 1), sum(y == 1), 100 * s1))
cat(sprintf("smallest interior value %.6g, largest %.6g; mean of y %.6f\n", min(y[y > 0 & y < 1]), max(y[y > 0 & y < 1]), mean(y)))
cat("rows at 0 / 1 by f1:\n")
print(table(f1 = f1_levels[f1_code], value = ifelse(y == 0, "0", ifelse(y == 1, "1", "interior"))))
ct <- tapply(y, base$cluster_id, mean)
cat(sprintf("cluster means of y from %.3f to %.3f\n", min(ct), max(ct)))

# The mean condition, empirically: mean of y - mu within ten bins of x'b (the
# true index), on the drawn data and pooled over the 300 redraws
eta <- drop(X %*% beta)
bins <- cut(eta, breaks = quantile(eta, 0:10 / 10), include.lowest = TRUE, labels = FALSE)
pooled <- matrix(0, R, 10)
for (r in seq_len(R)) {
  yr <- generate_fractional(38261027 + r)
  pooled[r, ] <- tapply(yr - mu, bins, mean)
}
res <- y - mu
cat("\nthe mean condition: mean of y - mu by decile of x'b\n")
cat(sprintf("  %-4s %-17s %10s %9s %8s | %13s %9s %8s\n", "bin", "x'b range", "drawn", "SE", "z", "300 redraws", "SE", "z"))
for (k in 1:10) {
  rk <- res[bins == k]
  m1 <- mean(rk); se1 <- sd(rk) / sqrt(length(rk))
  m2 <- mean(pooled[, k]); se2 <- sd(pooled[, k]) / sqrt(R)
  cat(sprintf("  %-4d [%6.3f, %6.3f] %10.5f %9.5f %8.2f | %13.6f %9.6f %8.2f\n", k, min(eta[bins == k]), max(eta[bins == k]),
              m1, se1, m1 / se1, m2, se2, m2 / se2))
}
cat("  (the drawn data's SEs treat rows as independent; the redraws' are across the 300 independent datasets)\n")
# The ten bins share each dataset's cluster effects, so they are correlated:
# the joint test uses their covariance across the redraws. 300 redraws are
# few for a 10 x 10 covariance, so the check is repeated on 20,000 redraws
joint <- function(Pm, label) {
  Wj <- drop(t(colMeans(Pm)) %*% solve(cov(Pm) / nrow(Pm), colMeans(Pm)))
  cat(sprintf("  %s: bin z %s\n    joint Wald test that all ten bin means are zero: %.2f on 10 df, p %.3f; overall mean of y - mu %.7f\n",
              label, paste(sprintf("%.2f", colMeans(Pm) / sqrt(diag(cov(Pm)) / nrow(Pm))), collapse = " "),
              Wj, pchisq(Wj, 10, lower.tail = FALSE), mean(Pm)))
}
joint(pooled, "the 300 redraws (seeds 38261027 + r)")
big <- t(vapply(seq_len(20000), function(r) {
  check_seed(38761027 + r)
  tapply(generate_fractional(38761027 + r) - mu, bins, mean)
}, numeric(10)))
joint(big, "20,000 redraws (seeds 38761027 + r)")
cat(sprintf("    their ten bin means of y - mu all lie within %.6f of zero (largest SE %.6f)\n", max(abs(colMeans(big))),
            max(sqrt(diag(cov(big)) / nrow(big)))))

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
dta_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_fractional.dta")
csv_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_fractional.csv")
omv_path <- file.path(if (nzchar(refdir)) refdir else "data", "sim_fractional.omv")
dir.create(dirname(dta_path), showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
label_y <- "Share of financial assets held in stocks (simulated)"
dta <- data.frame(
  stock_share = haven::labelled(y, label = label_y),
  x1 = base$x1,
  x2 = base$x2,
  f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
  cluster_id = base$cluster_id,
  w = haven::labelled(base$w, label = "Probability weight")
)
haven::write_dta(dta, dta_path)
write_csv_lf(data.frame(stock_share = sprintf("%.17g", y), x1 = sprintf("%.17g", base$x1), x2 = sprintf("%.17g", base$x2),
                        f1 = f1_levels[f1_code], cluster_id = base$cluster_id, w = sprintf("%.17g", base$w)),
             csv_path)

# jamovi file: stock_share Continuous, f1 a factor in its stated level order
omv <- data.frame(
  stock_share = y,
  x1 = base$x1,
  x2 = base$x2,
  f1 = factor(f1_levels[f1_code], levels = f1_levels),
  cluster_id = base$cluster_id,
  w = base$w
)
attr(omv$stock_share, "jmv-desc") <- label_y
attr(omv$f1, "jmv-desc") <- "Income group"
attr(omv$w, "jmv-desc") <- "Probability weight"
attr(omv$stock_share, "measureType") <- "Continuous"
attr(omv$cluster_id, "measureType") <- "Continuous"
jmvReadWrite::write_omv(omv, omv_path, frcWrt = TRUE)

# Read every file back and confirm it holds exactly these values ---------------
back_dta <- haven::read_dta(dta_path)
back_csv <- read.csv(csv_path)
back_omv <- jmvReadWrite::read_omv(omv_path, getSyn = FALSE)
checks <- c(
  dta_y = identical(as.numeric(back_dta$stock_share), y), dta_x1 = identical(as.numeric(back_dta$x1), base$x1),
  dta_x2 = identical(as.numeric(back_dta$x2), base$x2), dta_f1 = identical(as.integer(back_dta$f1), f1_code),
  dta_cluster = identical(as.integer(back_dta$cluster_id), base$cluster_id), dta_w = identical(as.numeric(back_dta$w), base$w),
  dta_f1_labels = identical(names(attr(back_dta$f1, "labels")), f1_levels) && identical(unname(attr(back_dta$f1, "labels")), c(1, 2, 3)),
  dta_y_label = identical(attr(back_dta$stock_share, "label"), label_y),
  csv_y = identical(back_csv$stock_share, y), csv_x1 = identical(back_csv$x1, base$x1), csv_x2 = identical(back_csv$x2, base$x2),
  csv_w = identical(back_csv$w, base$w), csv_f1 = identical(back_csv$f1, f1_levels[f1_code]),
  csv_cluster = identical(back_csv$cluster_id, base$cluster_id),
  csv_lf_only = !any(readBin(csv_path, "raw", file.info(csv_path)$size) == as.raw(13)),
  omv_names = identical(names(back_omv), c("stock_share", "x1", "x2", "f1", "cluster_id", "w")),
  omv_y = identical(as.numeric(back_omv$stock_share), y), omv_x1 = identical(as.numeric(back_omv$x1), base$x1),
  omv_x2 = identical(as.numeric(back_omv$x2), base$x2), omv_w = identical(as.numeric(back_omv$w), base$w),
  omv_cluster = identical(as.integer(back_omv$cluster_id), base$cluster_id),
  omv_f1_levels = identical(levels(back_omv$f1), f1_levels), omv_f1 = identical(as.character(back_omv$f1), f1_levels[f1_code]),
  omv_y_measure = identical(attr(back_omv$stock_share, "measureType"), "Continuous"),
  sim_ols_omv_unchanged = identical(readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size), sim_ols_omv_bytes)
)
cat("\nread-back checks:", sum(checks), "of", length(checks), "pass\n")
if (!all(checks)) { print(checks[!checks]); stop("A file does not read back exactly.") }
cat("Wrote", dta_path, "and", csv_path, "(CSV with LF only) and", omv_path, "\n")
cat("omv column types:\n")
for (v in names(back_omv))
  cat(sprintf("  %-12s measureType %-10s dataType %-8s levels %s\n", v, attr(back_omv[[v]], "measureType"),
              attr(back_omv[[v]], "dataType"), if (is.factor(back_omv[[v]])) paste(levels(back_omv[[v]]), collapse = " | ") else "-"))
cat("MD5 of data/sim_ols.omv (unchanged):", unname(tools::md5sum("data/sim_ols.omv")), "\n")
cat("package versions: haven", as.character(packageVersion("haven")), "| jmvReadWrite", as.character(packageVersion("jmvReadWrite")),
    "| zip", as.character(packageVersion("zip")), "\n")
validation_lib_check("Script 37")
