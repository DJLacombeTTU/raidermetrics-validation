# 44_simulate_count.R
#
# The simulated data for the count regression analyses (version 0.7;
# COUNT_SPEC.md, Section 4, "Simulated data"). Run from the repository root
# with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/44_simulate_count.R
#
# Reads   validation/data/sim_ols_pw.csv and .dta (x1, x2, f1, cluster_id, w),
#         data/sim_ols.omv (only to confirm it is unchanged)
# Writes  validation/data/sim_count.dta, validation/data/sim_count.csv (LF
#         line endings) and data/sim_count.omv (bundled with the module); all
#         three in the folder named by RAIDERMETRICS_REF_DIR instead when it is
#         set (a rerun, which leaves the committed files untouched)
#
# The data: the x1, x2, f1, cluster_id and w of sim_ols_pw, unchanged and in
# the same row order (2,000 rows, 40 clusters), and
#   months_observed  the exposure, uniform on the integers 6 to 36
#                    (sample.int(31, n, replace = TRUE) + 5; R's default
#                    "Rejection" sampling);
#   late_payments    "Number of late payments on credit accounts (simulated)":
#                    y = qpois(U, mu g c), drawn so that E(y | x, months) = mu
#                    holds exactly, where
#                      mu = months exp(a + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High),
#                      the intercept a solved before any draw so that the mean
#                      of mu is 2 with months at its expectation, 21:
#                      a = ln(2 / (21 mean(exp(x'slopes))));
#                      g = qgamma(Ug, shape 1/alpha, scale alpha), alpha = 1,
#                      the NB2 mixing (mean 1, variance alpha);
#                      c = exp(0.3 a_g - 0.045), a_g ~ N(0, 1) per cluster, of
#                      mean exactly 1;
#                    U, Ug uniform. g and c are independent of x and months
#                    with mean 1, so E(y | x, months) = mu by construction;
#                    Var(y | x, months) = mu + {(1 + alpha) e^0.09 - 1} mu^2.
#   late_payments_zi "Number of late payments, with households that never pay
#                    late (simulated)": 0 when an independent uniform M is
#                    below pi = invlogit(-1.2 + 0.6 x2 - 0.5 High), otherwise
#                    late_payments; E(y_zi | x, months) = (1 - pi) mu. Unused
#                    until phase 2 (zero inflation).
#   From set.seed(seed): months_observed, then a_g (one per cluster), then
#   Ug, then U, then M, each in row order. generate_count(seed) does all of
#   this, so the draws depend on nothing but the seed.
#
# Seed rule (written before any draw; COUNT_SPEC.md, Section 4)
#   The first seed from 42261027 upward (at most 42261100) at which every
#   coefficient of the NB2 fit of late_payments (the intercept, x1, x2,
#   Middle, High and ln alpha) lies within 2 SD of its design mean, the rows
#   with late_payments = 0 are between 35% and 50%, and those with
#   late_payments_zi = 0 between 50% and 65%. The design mean and SD of each
#   coefficient come from 300 redraws, generate_count(43261027 + r),
#   r = 1 to 300. Each fit: Poisson by glm.fit at its default tolerance (the
#   start), then Newton steps on (b, ln alpha) with the analytic score and
#   observed information of COUNT_SPEC.md, Section 1, until -g'H^-1 g <
#   1e-20 (alpha is near 1 here, so the log-gamma forms lose nothing).
#   The empirical mean check uses 20,000 redraws, 43761027 + r, a block of
#   its own. These seeds overlap no earlier script's (the blocks listed in
#   `forbidden` below, from FRACTIONAL_SPEC.md and COUNT_SPEC.md, Section 4).
#   The script asserts this for every seed it uses.

source("validation/r_validation_lib.R")
validation_lib_use("Script 44", c("haven", "jmvReadWrite", "zip"))

f1_levels <- c("Low income", "Middle income", "High income")
alpha <- 1
sigma_c <- 0.3
slopes <- c(x1 = 0.5, x2 = -0.4, Middle = 0.3, High = 0.6)
zi_coef <- c(`(Intercept)` = -1.2, x2 = 0.6, High = -0.5)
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

# The intercept, from the covariates only (before any draw)
es <- exp(drop(X[, -1] %*% slopes))
a <- log(2 / (21 * mean(es)))
beta <- c(a, slopes)
names(beta) <- colnames(X)
pi_zi <- plogis(zi_coef[[1]] + zi_coef[["x2"]] * base$x2 + zi_coef[["High"]] * X[, "High"])
cat(sprintf("intercept %.12f; mean of exp(x'slopes) %.10f; mean of pi %.6f\n", a, mean(es), mean(pi_zi)))

generate_count <- function(seed) {
  set.seed(seed)
  months <- sample.int(31, n, replace = TRUE) + 5L
  a_g <- rnorm(G)
  g <- qgamma(runif(n), shape = 1 / alpha, scale = alpha)
  U <- runif(n)
  M <- runif(n)
  mu <- months * exp(drop(X %*% beta))
  cg <- exp(sigma_c * a_g[base$cluster_id] - sigma_c^2 / 2)
  y <- qpois(U, mu * g * cg)
  list(months = months, mu = mu, y = as.integer(y), y_zi = as.integer(ifelse(M < pi_zi, 0, y)))
}

# Seeds: every seed used must lie outside the earlier scripts' streams and the
# other blocks of this analysis
forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527),
                   c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100), c(30261028, 30261327),
                   c(31261027, 31261100), c(32261028, 32261327), c(33261028, 33261527), c(33761028, 33761527),
                   c(33861028, 33861527), c(34261028, 34261527), c(36261027, 36261099),
                   c(37261027, 37261100), c(38261028, 38261327), c(38761028, 38781027),
                   c(39261028, 39261527), c(39761028, 39761527), c(39861028, 39861527),
                   c(40261028, 40261527), c(40761028, 40761527), c(40861028, 40861527),
                   c(41261027, 41261099), c(44261028, 44261527), c(44761028, 44761527), c(44861028, 44861527),
                   c(45261028, 45261527), c(46261028, 46261527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

# The NB2 fit (COUNT_SPEC.md, Section 1): th = (b, ln alpha)
nb2_parts <- function(th, y, off) {
  k <- ncol(X); al <- exp(th[k + 1]); m <- 1 / al
  mu <- exp(drop(X %*% th[1:k]) + off)
  dpsi <- digamma(y + m) - digamma(m)
  dtri <- trigamma(y + m) - trigamma(m)
  L <- log1p(al * mu) - dpsi
  g <- c(colSums(X * ((y - mu) / (1 + al * mu))), sum(L / al + (y - mu) / (1 + al * mu)))
  hee <- -mu * (1 + al * y) / (1 + al * mu)^2
  hea <- -(y - mu) * al * mu / (1 + al * mu)^2
  haa <- mu / (1 + al * mu) + m^2 * dtri - L / al - (y - mu) * al * mu / (1 + al * mu)^2
  H <- rbind(cbind(crossprod(X, X * hee), colSums(X * hea)), c(colSums(X * hea), sum(haa)))
  ll <- sum(lgamma(y + m) - lgamma(m) + y * log(al) + y * log(mu) - lgamma(y + 1) - (m + y) * log1p(al * mu))
  list(g = g, H = H, ll = ll)
}
fit_nb2 <- function(y, months) {
  off <- log(months)
  p <- suppressWarnings(glm.fit(X, y, offset = off, family = poisson()))
  mu <- exp(drop(X %*% p$coefficients) + off)
  a0 <- sum((y - mu)^2 - y) / sum(mu^2)
  th <- c(p$coefficients, lnalpha = log(max(a0, 1e-3)))
  for (it in 1:100) {
    q <- nb2_parts(th, y, off)
    step <- -solve(q$H, q$g)
    crit <- sum(q$g * step)
    if (crit < 0) step <- 0.1 * q$g / max(1, max(abs(q$g)))
    th <- th + step
    if (abs(crit) < 1e-20) break
  }
  q <- nb2_parts(th, y, off)
  stopifnot(abs(sum(q$g * solve(q$H, q$g))) < 1e-18)
  names(th) <- c(colnames(X), "lnalpha")
  th
}

redraws <- t(vapply(seq_len(R), function(r) {
  check_seed(43261027 + r)
  s <- generate_count(43261027 + r)
  fit_nb2(s$y, s$months)
}, numeric(6)))
design_mean <- colMeans(redraws)
design_sd <- apply(redraws, 2, sd)
seed <- 42261027
repeat {
  check_seed(seed)
  s <- generate_count(seed)
  th_hat <- fit_nb2(s$y, s$months)
  z <- (th_hat - design_mean) / design_sd
  s0 <- mean(s$y == 0)
  s0z <- mean(s$y_zi == 0)
  if (all(abs(z) <= 2) && s0 >= 0.35 && s0 <= 0.50 && s0z >= 0.50 && s0z <= 0.65) break
  cat(sprintf("seed %d rejected: largest |z| %.2f (%s); zeros %.4f, zero-inflated %.4f\n", seed, max(abs(z)), names(z)[which.max(abs(z))], s0, s0z))
  seed <- seed + 1
  stopifnot(seed <= 42261100)
}
y <- s$y
y_zi <- s$y_zi
months <- s$months
mu <- s$mu

# Diagnostics ------------------------------------------------------------------
cat(sprintf("\n==== sim_count: seed %d\n", seed))
cat("NB2 coefficients against the design (", R, " redraws, seeds 43261027 + r):\n", sep = "")
truth <- c(beta, lnalpha = NA)
for (j in seq_along(z))
  cat(sprintf("  %-12s estimate %9.4f  design mean %9.4f  (true %8.4f)  SD %.4f  z %6.2f\n", names(z)[j], th_hat[j],
              design_mean[j], truth[j], design_sd[j], z[j]))
cat(sprintf("late_payments: zeros %d (%.2f%%), mean %.4f, variance %.4f, max %d; mean of mu %.4f\n",
            sum(y == 0), 100 * mean(y == 0), mean(y), var(y), max(y), mean(mu)))
cat(sprintf("late_payments_zi: zeros %d (%.2f%%), structural zeros drawn %d (%.2f%%), mean %.4f\n",
            sum(y_zi == 0), 100 * mean(y_zi == 0), sum(y_zi == 0 & y > 0), 100 * mean(y_zi == 0 & y > 0), mean(y_zi)))
cat(sprintf("months_observed: from %d to %d, mean %.3f\n", min(months), max(months), mean(months)))
cat("counts of late_payments:\n")
print(table(pmin(y, 15)))

# The mean condition, empirically: the mean of y - mu (and of y_zi -
# (1 - pi) mu) within ten bins of x'slopes, over 20,000 redraws, with the
# joint Wald test that uses the bins' covariance across redraws (the bins
# share each dataset's cluster effects), as script 37 does
eta <- drop(X[, -1] %*% slopes)
bins <- cut(eta, breaks = quantile(eta, 0:10 / 10), include.lowest = TRUE, labels = FALSE)
big <- t(vapply(seq_len(20000), function(r) {
  check_seed(43761027 + r)
  sr <- generate_count(43761027 + r)
  c(tapply(sr$y - sr$mu, bins, mean), tapply(sr$y_zi - (1 - pi_zi) * sr$mu, bins, mean))
}, numeric(20)))
joint <- function(Pm, label) {
  Wj <- drop(t(colMeans(Pm)) %*% solve(cov(Pm) / nrow(Pm), colMeans(Pm)))
  cat(sprintf("  %s: bin z %s\n    joint Wald test that all ten bin means are zero: %.2f on 10 df, p %.3f; largest |bin mean| %.6f (largest SE %.6f)\n",
              label, paste(sprintf("%.2f", colMeans(Pm) / sqrt(diag(cov(Pm)) / nrow(Pm))), collapse = " "),
              Wj, pchisq(Wj, 10, lower.tail = FALSE), max(abs(colMeans(Pm))), max(sqrt(diag(cov(Pm)) / nrow(Pm)))))
}
cat("\nthe mean condition over 20,000 redraws (seeds 43761027 + r):\n")
joint(big[, 1:10], "late_payments - mu")
joint(big[, 11:20], "late_payments_zi - (1 - pi) mu")

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
dta_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_count.dta")
csv_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_count.csv")
omv_path <- file.path(if (nzchar(refdir)) refdir else "data", "sim_count.omv")
dir.create(dirname(dta_path), showWarnings = FALSE, recursive = TRUE)
dir.create(dirname(omv_path), showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
label_y <- "Number of late payments on credit accounts (simulated)"
label_zi <- "Number of late payments, with households that never pay late (simulated)"
label_m <- "Months observed"
dta <- data.frame(
  late_payments = haven::labelled(y, label = label_y),
  late_payments_zi = haven::labelled(y_zi, label = label_zi),
  months_observed = haven::labelled(months, label = label_m),
  x1 = base$x1,
  x2 = base$x2,
  f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
  cluster_id = base$cluster_id,
  w = haven::labelled(base$w, label = "Probability weight")
)
haven::write_dta(dta, dta_path)
write_csv_lf(data.frame(late_payments = y, late_payments_zi = y_zi, months_observed = months,
                        x1 = sprintf("%.17g", base$x1), x2 = sprintf("%.17g", base$x2),
                        f1 = f1_levels[f1_code], cluster_id = base$cluster_id, w = sprintf("%.17g", base$w)),
             csv_path)

# jamovi file: the counts and months Continuous integers, f1 a factor in its
# stated level order
omv <- data.frame(
  late_payments = y,
  late_payments_zi = y_zi,
  months_observed = months,
  x1 = base$x1,
  x2 = base$x2,
  f1 = factor(f1_levels[f1_code], levels = f1_levels),
  cluster_id = base$cluster_id,
  w = base$w
)
attr(omv$late_payments, "jmv-desc") <- label_y
attr(omv$late_payments_zi, "jmv-desc") <- label_zi
attr(omv$months_observed, "jmv-desc") <- label_m
attr(omv$f1, "jmv-desc") <- "Income group"
attr(omv$w, "jmv-desc") <- "Probability weight"
for (v in c("late_payments", "late_payments_zi", "months_observed", "cluster_id")) attr(omv[[v]], "measureType") <- "Continuous"
jmvReadWrite::write_omv(omv, omv_path, frcWrt = TRUE)

# Read every file back and confirm it holds exactly these values ---------------
back_dta <- haven::read_dta(dta_path)
back_csv <- read.csv(csv_path)
back_omv <- jmvReadWrite::read_omv(omv_path, getSyn = FALSE)
checks <- c(
  dta_y = identical(as.integer(back_dta$late_payments), y), dta_zi = identical(as.integer(back_dta$late_payments_zi), y_zi),
  dta_months = identical(as.integer(back_dta$months_observed), months),
  dta_x1 = identical(as.numeric(back_dta$x1), base$x1), dta_x2 = identical(as.numeric(back_dta$x2), base$x2),
  dta_f1 = identical(as.integer(back_dta$f1), f1_code), dta_cluster = identical(as.integer(back_dta$cluster_id), base$cluster_id),
  dta_w = identical(as.numeric(back_dta$w), base$w),
  dta_f1_labels = identical(names(attr(back_dta$f1, "labels")), f1_levels) && identical(unname(attr(back_dta$f1, "labels")), c(1, 2, 3)),
  dta_y_label = identical(attr(back_dta$late_payments, "label"), label_y),
  csv_y = identical(back_csv$late_payments, y), csv_zi = identical(back_csv$late_payments_zi, y_zi),
  csv_months = identical(back_csv$months_observed, months),
  csv_x1 = identical(back_csv$x1, base$x1), csv_x2 = identical(back_csv$x2, base$x2), csv_w = identical(back_csv$w, base$w),
  csv_f1 = identical(back_csv$f1, f1_levels[f1_code]), csv_cluster = identical(back_csv$cluster_id, base$cluster_id),
  csv_lf_only = !any(readBin(csv_path, "raw", file.info(csv_path)$size) == as.raw(13)),
  omv_names = identical(names(back_omv), c("late_payments", "late_payments_zi", "months_observed", "x1", "x2", "f1", "cluster_id", "w")),
  omv_y = identical(as.integer(back_omv$late_payments), y), omv_zi = identical(as.integer(back_omv$late_payments_zi), y_zi),
  omv_months = identical(as.integer(back_omv$months_observed), months),
  omv_x1 = identical(as.numeric(back_omv$x1), base$x1), omv_x2 = identical(as.numeric(back_omv$x2), base$x2),
  omv_w = identical(as.numeric(back_omv$w), base$w), omv_cluster = identical(as.integer(back_omv$cluster_id), base$cluster_id),
  omv_f1_levels = identical(levels(back_omv$f1), f1_levels), omv_f1 = identical(as.character(back_omv$f1), f1_levels[f1_code]),
  omv_y_measure = identical(attr(back_omv$late_payments, "measureType"), "Continuous"),
  omv_months_measure = identical(attr(back_omv$months_observed, "measureType"), "Continuous"),
  sim_ols_omv_unchanged = identical(readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size), sim_ols_omv_bytes)
)
cat("\nread-back checks:", sum(checks), "of", length(checks), "pass\n")
if (!all(checks)) { print(checks[!checks]); stop("A file does not read back exactly.") }
cat("Wrote", dta_path, "and", csv_path, "(CSV with LF only) and", omv_path, "\n")
cat("omv column types:\n")
for (v in names(back_omv))
  cat(sprintf("  %-17s measureType %-10s dataType %-8s levels %s\n", v, attr(back_omv[[v]], "measureType"),
              attr(back_omv[[v]], "dataType"), if (is.factor(back_omv[[v]])) paste(levels(back_omv[[v]]), collapse = " | ") else "-"))
cat("MD5 of data/sim_ols.omv (unchanged):", unname(tools::md5sum("data/sim_ols.omv")), "\n")
cat("package versions: haven", as.character(packageVersion("haven")), "| jmvReadWrite", as.character(packageVersion("jmvReadWrite")),
    "| zip", as.character(packageVersion("zip")), "\n")
validation_lib_check("Script 44")
