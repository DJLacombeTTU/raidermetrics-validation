# 56_simulate_tobit.R
#
# The simulated data for the Tobit and truncated regression analyses (version
# 0.9; TOBIT_SPEC.md, Section 4, "Simulated data"; T1-D7). Run from the
# repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/56_simulate_tobit.R
#
# Reads   validation/data/sim_ols_pw.csv and .dta (x1, x2, f1, cluster_id, w),
#         data/sim_ols.omv (only to confirm it is unchanged)
# Writes  validation/data/sim_tobit.{dta,csv}, validation/data/sim_truncated.{dta,csv}
#         (CSV with LF line endings), data/sim_tobit.omv and data/sim_truncated.omv
#         (bundled with the module); all in the folder named by
#         RAIDERMETRICS_REF_DIR instead when it is set (a rerun, which leaves the
#         committed files untouched)
#
# Both files hold the x1, x2, f1, cluster_id and w of sim_ols_pw, unchanged and
# in the same row order (2,000 rows, 40 clusters), and
#   sim_tobit
#     contrib_pct  "Employee 401(k) contribution, percent of salary
#                  (simulated)": min(max(y*, 0), 15), not rounded, with
#                  y* = a + 2.0 x1 - 1.6 x2 + 1.2 Middle + 2.4 High + sigma e,
#                  e = 0.5 a_g + sqrt(0.75) u, a_g ~ N(0, 1) per cluster and
#                  u ~ N(0, 1), so e ~ N(0, 1) in every row and rows correlate
#                  within clusters; a and sigma solved before any draw so that
#                  the expected shares at 0 and at 15 are 25% and 10%
#     contrib_lo, contrib_hi  the contribution in survey bands {0}, (0, 3],
#                  (3, 6], (6, 10], (10, 15), {15}: the band's bounds, the lower
#                  missing at 0 and the upper missing at 15; unused until the
#                  interval regression phases (TOBIT_SPEC.md, I phases)
#   sim_truncated
#     assets_k     "Investable assets of the firm's clients, thousands of
#                  dollars (simulated)": y* = c + 60 x1 - 48 x2 + 36 Middle
#                  + 72 High + 150 u, u ~ N(0, 1), drawn from N(mu, 150^2)
#                  truncated below at 250 (the firm's minimum) by the inverse
#                  CDF of one uniform per row, so the sample follows the
#                  truncated regression model exactly; c solved before any
#                  draw so that 35% of the latent population lies below 250
#   From set.seed(seed): a_g (one per cluster), then u (the 401(k) errors),
#   then the truncated uniforms, each in row order. generate_tobit(seed) does
#   all of this, so the draws depend on nothing but the seed.
#
# Seed rule (written before any draw; TOBIT_SPEC.md, Section 4)
#   The first seed from 49261027 upward (at most 49261100) at which every
#   coefficient of the Tobit fit of contrib_pct (limits 0 and 15) and of the
#   truncated fit of assets_k (lower limit 250), ln sigma included, lies within
#   2 SD of its design mean, and the shares of contrib_pct at 0 and at 15 lie
#   in [20%, 30%] and [7%, 13%]. The design means and SDs come from 300
#   redraws, generate_tobit(49361027 + r). The fits: lim_fit() of
#   validation/limreg_r_lib.R. The empirical mean check uses 20,000 redraws,
#   49761027 + r, a block of its own. Every seed used is checked against the
#   blocks of the earlier scripts and of TOBIT_SPEC.md's T0 (`forbidden`).

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 56", c("haven", "jmvReadWrite", "zip"))

f1_levels <- c("Low income", "Middle income", "High income")
slopes_t <- c(x1 = 2.0, x2 = -1.6, Middle = 1.2, High = 2.4)
slopes_r <- c(x1 = 60, x2 = -48, Middle = 36, High = 72)
tau <- 150
R <- 300

base <- read.csv("validation/data/sim_ols_pw.csv")
n <- nrow(base)
stopifnot(n == 2000, identical(names(base), c("y", "x1", "x2", "f1", "cluster_id", "w")))
f1_code <- match(base$f1, f1_levels)
stopifnot(!anyNA(f1_code))
base_dta <- haven::read_dta("validation/data/sim_ols_pw.dta")
stopifnot(identical(as.numeric(base_dta$x1), base$x1), identical(as.numeric(base_dta$x2), base$x2),
          identical(as.integer(base_dta$f1), f1_code), identical(as.integer(base_dta$cluster_id), base$cluster_id),
          identical(as.numeric(base_dta$w), base$w))
G <- length(unique(base$cluster_id))
stopifnot(identical(sort(unique(base$cluster_id)), seq_len(G)))
Xs <- cbind(x1 = base$x1, x2 = base$x2, Middle = as.numeric(f1_code == 2), High = as.numeric(f1_code == 3))
sim_ols_omv_bytes <- readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size)

# The constants, from the covariates only (before any draw)
lin_t <- drop(Xs %*% slopes_t)
shares <- function(p) c(mean(pnorm((0 - p[1] - lin_t) / p[2])), mean(pnorm((15 - p[1] - lin_t) / p[2], lower.tail = FALSE)))
sol <- optim(c(5, 6), function(p) sum((shares(p) - c(0.25, 0.10))^2), method = "Nelder-Mead", control = list(reltol = 1e-16, maxit = 5000))
sol <- optim(sol$par, function(p) sum((shares(p) - c(0.25, 0.10))^2), method = "BFGS", control = list(reltol = 1e-16, maxit = 1000))
a_t <- sol$par[1]; sigma_t <- sol$par[2]
stopifnot(max(abs(shares(c(a_t, sigma_t)) - c(0.25, 0.10))) < 1e-9)
lin_r <- drop(Xs %*% slopes_r)
c_r <- uniroot(function(cc) mean(pnorm((250 - cc - lin_r) / tau)) - 0.35, c(-2000, 2000), tol = 1e-13)$root
mu_t <- a_t + lin_t
mu_r <- c_r + lin_r
cat(sprintf("Tobit: a %.12f, sigma %.12f (expected shares %.10f at 0, %.10f at 15)\n", a_t, sigma_t, shares(c(a_t, sigma_t))[1], shares(c(a_t, sigma_t))[2]))
cat(sprintf("truncated: c %.12f, tau %g (expected share below 250: %.10f)\n", c_r, tau, mean(pnorm((250 - mu_r) / tau))))

bands <- function(y) {
  lo <- ifelse(y <= 0, NA, ifelse(y >= 15, 15, ifelse(y <= 3, 0, ifelse(y <= 6, 3, ifelse(y <= 10, 6, 10)))))
  hi <- ifelse(y <= 0, 0, ifelse(y >= 15, NA, ifelse(y <= 3, 3, ifelse(y <= 6, 6, ifelse(y <= 10, 10, 15)))))
  list(lo = lo, hi = hi)
}
generate_tobit <- function(seed) {
  set.seed(seed)
  a_g <- rnorm(G)
  u <- rnorm(n)
  ut <- runif(n)
  ys <- mu_t + sigma_t * (0.5 * a_g[base$cluster_id] + sqrt(0.75) * u)
  y <- pmin(pmax(ys, 0), 15)
  al <- (250 - mu_r) / tau
  assets <- mu_r + tau * qnorm(pnorm(al) + ut * pnorm(al, lower.tail = FALSE))
  b <- bands(y)
  list(contrib = y, lo = b$lo, hi = b$hi, assets = assets)
}

forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527),
                   c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100), c(30261028, 30261327),
                   c(31261027, 31261100), c(32261028, 32261327), c(33261028, 33261527), c(33761028, 33761527),
                   c(33861028, 33861527), c(34261028, 34261527), c(36261027, 36261099),
                   c(37261027, 37261100), c(38261028, 38261327), c(38761028, 38781027),
                   c(39261028, 39261527), c(39761028, 39761527), c(39861028, 39861527),
                   c(40261028, 40261527), c(40761028, 40761527), c(40861028, 40861527),
                   c(41261027, 41261099), c(42261027, 42261100), c(43261028, 43261327), c(43761028, 43781027),
                   c(44261028, 44261527), c(44761028, 44761527), c(44861028, 44861527), c(45261028, 45261527),
                   c(46261028, 46261527), c(46761028, 46761527), c(46861028, 46861527), c(46961028, 46961527),
                   c(47261027, 47261027), c(47361028, 47364527), c(47461028, 47461527), c(47561028, 47562027),
                   c(48261027, 48261099), c(48361028, 48370527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

X <- cbind(`_cons` = 1, Xs); colnames(X) <- c("_cons", "x1", "x2", "2.f1", "3.f1")
fit_both <- function(s) {
  ft <- lim_fit(X, lim_rows(s$contrib, "tobit", 0, 15))
  fr <- lim_fit(X, lim_rows(s$assets, "truncated", 250, NULL))
  stopifnot(ft$converged, fr$converged)
  c(setNames(ft$th, paste0("tobit:", names(ft$th))), setNames(fr$th, paste0("trunc:", names(fr$th))))
}
redraws <- t(vapply(seq_len(R), function(r) { check_seed(49361027 + r); fit_both(generate_tobit(49361027 + r)) }, numeric(12)))
design_mean <- colMeans(redraws); design_sd <- apply(redraws, 2, sd)
seed <- 49261027
repeat {
  check_seed(seed)
  s <- generate_tobit(seed)
  th <- fit_both(s)
  z <- (th - design_mean) / design_sd
  s0 <- mean(s$contrib <= 0); s15 <- mean(s$contrib >= 15)
  if (all(abs(z) <= 2) && s0 >= 0.20 && s0 <= 0.30 && s15 >= 0.07 && s15 <= 0.13) break
  cat(sprintf("seed %d rejected: largest |z| %.2f (%s); shares %.4f at 0, %.4f at 15\n", seed, max(abs(z)), names(z)[which.max(abs(z))], s0, s15))
  seed <- seed + 1
  stopifnot(seed <= 49261100)
}

# Diagnostics ------------------------------------------------------------------
cat(sprintf("\n==== seed %d\n", seed))
truth <- c(`tobit:_cons` = a_t, setNames(slopes_t, paste0("tobit:", c("x1", "x2", "2.f1", "3.f1"))), `tobit:lnsigma` = log(sigma_t),
           `trunc:_cons` = c_r, setNames(slopes_r, paste0("trunc:", c("x1", "x2", "2.f1", "3.f1"))), `trunc:lnsigma` = log(tau))
for (j in seq_along(z))
  cat(sprintf("  %-14s estimate %11.5f  design mean %11.5f  (true %11.5f)  SD %.5f  z %6.2f\n", names(z)[j], th[j], design_mean[j], truth[j], design_sd[j], z[j]))
cat(sprintf("contrib_pct: at 0 %d (%.2f%%), at 15 %d (%.2f%%), between %d; mean %.4f\n", sum(s$contrib <= 0), 100 * s0,
            sum(s$contrib >= 15), 100 * s15, sum(s$contrib > 0 & s$contrib < 15), mean(s$contrib)))
cat("survey bands (lower bound, upper bound):\n"); print(table(paste(s$lo, s$hi), useNA = "ifany"))
cat(sprintf("assets_k: from %.4f to %.4f, mean %.4f, SD %.4f; CV of assets_k - 250 %.4f\n", min(s$assets), max(s$assets),
            mean(s$assets), sd(s$assets), lim_cv(s$assets, 250)))

# The mean conditions over 20,000 redraws: the mean of y - E(y | x) for
# contrib_pct (E(y) the censored mean at the true parameters) and of assets_k -
# E(y | x, y > 250), within ten bins of each linear predictor, with the joint
# Wald test that uses the bins' covariance across redraws
ey_t <- lim_stat("ystar", mu_t, sigma_t, 0, 15)$m
ey_r <- lim_stat("e", mu_r, tau, 250, Inf)$m
bins_t <- cut(lin_t, quantile(lin_t, 0:10 / 10), include.lowest = TRUE, labels = FALSE)
bins_r <- cut(lin_r, quantile(lin_r, 0:10 / 10), include.lowest = TRUE, labels = FALSE)
big <- t(vapply(seq_len(20000), function(r) {
  check_seed(49761027 + r)
  sr <- generate_tobit(49761027 + r)
  c(tapply(sr$contrib - ey_t, bins_t, mean), tapply(sr$assets - ey_r, bins_r, mean))
}, numeric(20)))
joint <- function(Pm, label) {
  Wj <- drop(t(colMeans(Pm)) %*% solve(cov(Pm) / nrow(Pm), colMeans(Pm)))
  cat(sprintf("  %s: bin z %s\n    joint Wald test that all ten bin means are zero: %.2f on 10 df, p %.3f\n", label,
              paste(sprintf("%.2f", colMeans(Pm) / sqrt(diag(cov(Pm)) / nrow(Pm))), collapse = " "), Wj, pchisq(Wj, 10, lower.tail = FALSE)))
}
cat("\nthe mean conditions over 20,000 redraws (seeds 49761027 + r):\n")
joint(big[, 1:10], "contrib_pct - E(y | x)")
joint(big[, 11:20], "assets_k - E(y | x, y > 250)")

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ddir <- if (nzchar(refdir)) refdir else "validation/data"
odir <- if (nzchar(refdir)) refdir else "data"
dir.create(ddir, showWarnings = FALSE, recursive = TRUE); dir.create(odir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
lab <- c(contrib_pct = "Employee 401(k) contribution, percent of salary (simulated)",
         contrib_lo = "Lower bound of the contribution's survey band (simulated)",
         contrib_hi = "Upper bound of the contribution's survey band (simulated)",
         assets_k = "Investable assets of the firm's clients, thousands of dollars (simulated)")
common_dta <- function() list(x1 = base$x1, x2 = base$x2,
                              f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
                              cluster_id = base$cluster_id, w = haven::labelled(base$w, label = "Probability weight"))
dta_t <- data.frame(c(list(contrib_pct = haven::labelled(s$contrib, label = lab[["contrib_pct"]]),
                           contrib_lo = haven::labelled(s$lo, label = lab[["contrib_lo"]]),
                           contrib_hi = haven::labelled(s$hi, label = lab[["contrib_hi"]])), common_dta()))
dta_r <- data.frame(c(list(assets_k = haven::labelled(s$assets, label = lab[["assets_k"]])), common_dta()))
haven::write_dta(dta_t, file.path(ddir, "sim_tobit.dta"))
haven::write_dta(dta_r, file.path(ddir, "sim_truncated.dta"))
num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
common_csv <- function() data.frame(x1 = num(base$x1), x2 = num(base$x2), f1 = f1_levels[f1_code], cluster_id = base$cluster_id, w = num(base$w))
write_csv_lf(cbind(data.frame(contrib_pct = num(s$contrib), contrib_lo = num(s$lo), contrib_hi = num(s$hi)), common_csv()), file.path(ddir, "sim_tobit.csv"))
write_csv_lf(cbind(data.frame(assets_k = num(s$assets)), common_csv()), file.path(ddir, "sim_truncated.csv"))
common_omv <- function() {
  o <- data.frame(x1 = base$x1, x2 = base$x2, f1 = factor(f1_levels[f1_code], levels = f1_levels), cluster_id = base$cluster_id, w = base$w)
  attr(o$f1, "jmv-desc") <- "Income group"; attr(o$w, "jmv-desc") <- "Probability weight"
  attr(o$cluster_id, "measureType") <- "Continuous"
  o
}
omv_t <- cbind(data.frame(contrib_pct = s$contrib, contrib_lo = s$lo, contrib_hi = s$hi), common_omv())
omv_r <- cbind(data.frame(assets_k = s$assets), common_omv())
for (v in c("contrib_pct", "contrib_lo", "contrib_hi")) { attr(omv_t[[v]], "jmv-desc") <- lab[[v]]; attr(omv_t[[v]], "measureType") <- "Continuous" }
attr(omv_r$assets_k, "jmv-desc") <- lab[["assets_k"]]; attr(omv_r$assets_k, "measureType") <- "Continuous"
for (o in c("omv_t", "omv_r")) { x <- get(o); for (v in c("f1", "w")) attr(x[[v]], "jmv-desc") <- c(f1 = "Income group", w = "Probability weight")[[v]]; attr(x$cluster_id, "measureType") <- "Continuous"; assign(o, x) }
jmvReadWrite::write_omv(omv_t, file.path(odir, "sim_tobit.omv"), frcWrt = TRUE)
jmvReadWrite::write_omv(omv_r, file.path(odir, "sim_truncated.omv"), frcWrt = TRUE)

# Read every file back and confirm it holds exactly these values ---------------
same <- function(a, b) identical(is.na(a), is.na(b)) && identical(as.numeric(a[!is.na(a)]), as.numeric(b[!is.na(b)]))
bt <- haven::read_dta(file.path(ddir, "sim_tobit.dta")); br <- haven::read_dta(file.path(ddir, "sim_truncated.dta"))
ct <- read.csv(file.path(ddir, "sim_tobit.csv")); cr <- read.csv(file.path(ddir, "sim_truncated.csv"))
ot <- jmvReadWrite::read_omv(file.path(odir, "sim_tobit.omv"), getSyn = FALSE)
or <- jmvReadWrite::read_omv(file.path(odir, "sim_truncated.omv"), getSyn = FALSE)
cmn <- function(x, kind) c(x1 = same(x$x1, base$x1), x2 = same(x$x2, base$x2), w = same(x$w, base$w), cluster = same(x$cluster_id, base$cluster_id),
                           f1 = if (kind == "csv") identical(x$f1, f1_levels[f1_code]) else if (kind == "omv") identical(as.character(x$f1), f1_levels[f1_code]) &&
                             identical(levels(x$f1), f1_levels) else identical(as.integer(x$f1), f1_code))
checks <- c(
  dta_t = same(bt$contrib_pct, s$contrib) && same(bt$contrib_lo, s$lo) && same(bt$contrib_hi, s$hi), dta_r = same(br$assets_k, s$assets),
  csv_t = same(ct$contrib_pct, s$contrib) && same(ct$contrib_lo, s$lo) && same(ct$contrib_hi, s$hi), csv_r = same(cr$assets_k, s$assets),
  omv_t = same(ot$contrib_pct, s$contrib) && same(ot$contrib_lo, s$lo) && same(ot$contrib_hi, s$hi), omv_r = same(or$assets_k, s$assets),
  setNames(cmn(bt, "dta"), paste0("dta_t_", names(cmn(bt, "dta")))), setNames(cmn(br, "dta"), paste0("dta_r_", names(cmn(br, "dta")))),
  setNames(cmn(ct, "csv"), paste0("csv_t_", names(cmn(ct, "csv")))), setNames(cmn(cr, "csv"), paste0("csv_r_", names(cmn(cr, "csv")))),
  setNames(cmn(ot, "omv"), paste0("omv_t_", names(cmn(ot, "omv")))), setNames(cmn(or, "omv"), paste0("omv_r_", names(cmn(or, "omv")))),
  csv_lf_only = !any(readBin(file.path(ddir, "sim_tobit.csv"), "raw", 1e8) == as.raw(13)) && !any(readBin(file.path(ddir, "sim_truncated.csv"), "raw", 1e8) == as.raw(13)),
  omv_t_names = identical(names(ot), c("contrib_pct", "contrib_lo", "contrib_hi", "x1", "x2", "f1", "cluster_id", "w")),
  omv_r_names = identical(names(or), c("assets_k", "x1", "x2", "f1", "cluster_id", "w")),
  omv_measures = all(vapply(c("contrib_pct", "contrib_lo", "contrib_hi"), function(v) identical(attr(ot[[v]], "measureType"), "Continuous"), TRUE)) &&
    identical(attr(or$assets_k, "measureType"), "Continuous"),
  dta_label = identical(attr(bt$contrib_pct, "label"), lab[["contrib_pct"]]) && identical(attr(br$assets_k, "label"), lab[["assets_k"]]),
  sim_ols_omv_unchanged = identical(readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size), sim_ols_omv_bytes))
cat("\nread-back checks:", sum(checks), "of", length(checks), "pass\n")
if (!all(checks)) { print(checks[!checks]); stop("A file does not read back exactly.") }
for (o in list(ot, or)) for (v in names(o))
  cat(sprintf("  %-12s measureType %-10s dataType %-8s levels %s\n", v, attr(o[[v]], "measureType"), attr(o[[v]], "dataType"),
              if (is.factor(o[[v]])) paste(levels(o[[v]]), collapse = " | ") else "-"))
cat("MD5 of data/sim_ols.omv (unchanged):", unname(tools::md5sum("data/sim_ols.omv")), "\n")
cat("Wrote", file.path(ddir, "sim_tobit.{dta,csv}"), file.path(ddir, "sim_truncated.{dta,csv}"), file.path(odir, "sim_tobit.omv"), file.path(odir, "sim_truncated.omv"), "\n")
validation_lib_check("Script 56")
