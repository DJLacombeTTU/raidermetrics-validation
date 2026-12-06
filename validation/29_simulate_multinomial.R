# 29_simulate_multinomial.R
#
# Simulated data for the multinomial regression analysis (MULTINOMIAL_SPEC.md,
# Section 4, Simulated data): the covariates, clusters and probability weight
# of sim_ols_pw, with a four-category nominal outcome drawn from a multinomial
# logit.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/29_simulate_multinomial.R
#
# Reads  validation/data/sim_ols_pw.csv (exact doubles) and validation/data/sim_ols_pw.dta
# Writes validation/data/sim_multinomial.dta, validation/data/sim_multinomial.csv
#        (LF endings) and data/sim_multinomial.omv ("Simulated multinomial data"
#        in jamovi's Data Library; its entry in jamovi/0000.yaml is added at M4);
#        all three in the folder named by RAIDERMETRICS_REF_DIR instead when it
#        is set (a rerun, which leaves the committed files untouched)
# Validation-only dependencies (not in DESCRIPTION): haven, jmvReadWrite and
# its dependency zip from the R validation library at the versions in
# validation/r_validation_packages.csv, and nnet (a recommended package, from
# R's own library). A missing package or version stops the script. At the end,
# every loaded namespace is checked (validation_lib_check(), in
# validation/r_validation_lib.R). The main library's jmvcore stays pinned at
# 2.7.35 (CLAUDE.md).
#
# Design (MULTINOMIAL_SPEC.md, Section 4)
#   x1, x2, f1, cluster_id and w are those of sim_ols_pw, unchanged, in the
#   same row order. y is not carried over.
#   P(y = j | x) = exp(x'b_j) / sum_m exp(x'b_m), Car (j = 1) the base, with
#   the slopes (x1, x2, Middle, High)
#     Bus    0.50, -0.40,  0.30,  0.60
#     Train -0.30,  0.50,  0.50, -0.40
#     Walk   0.80,  0.30, -0.30,  0.40
#   and the intercepts solved before any draw so that the mean probabilities
#   are 0.40, 0.25, 0.20 and 0.15 (script 28 solved the same equations in Mata:
#   -0.94453718, -0.96961716, -1.12634373; asserted here within 1e-8).
#   The cluster copula of the binary Monte Carlo (script 18): from
#   set.seed(seed), a_g ~ N(0, 1), one per cluster (drawn first), then
#   e_i ~ N(0, 1); U_i = pnorm(sqrt(0.3) a_g + sqrt(0.7) e_i), exactly uniform,
#   and y_i = j when P_i1 + ... + P_i,j-1 < U_i <= P_i1 + ... + P_ij, so that
#   P(y_i = j | x_i) = P_ij exactly; the rows are correlated within clusters.
#   generate_multinomial(seed) does all of this; the dataset and the redraws
#   below both call it.
#
# Seed rule (written before any draw; MULTINOMIAL_SPEC.md, Section 4)
#   The first seed from 31261027 upward (at most 31261100) at which every
#   coefficient of the multinomial logit fit (15: three equations of intercept,
#   x1, x2, Middle, High) lies within 2 SD of its design mean. The design mean
#   and SD of each coefficient come from 300 redraws,
#   generate_multinomial(32261027 + r), r = 1 to 300. Each fit is
#   nnet::multinom at reltol = 1e-16, abstol = 1e-300, maxit = 10000.
#   These streams overlap no earlier script's seeds: 20261027 and 20261027 + r
#   (scripts 00, 04, 11; r <= 500), 21261027 and 21261027 + r (07, 11),
#   22261027 + r (18), 23261027 to 23261100 (14), 24261027 + r (14; r <= 300),
#   25261027 + r and 26261027 + r (25, 26; r <= 500), 27261027 to 27261100 and
#   29261027 to 29261100 (20), 28261027 + r and 30261027 + r (20; r <= 300),
#   and the Monte Carlo blocks still to come, 33261027 + r and 34261027 + r
#   (r <= 500). The script asserts this for every seed it uses.
#   The tests are not part of the rule: the script reports the tests of each
#   predictor and of combining each pair of outcomes on the drawn data, for
#   information only.

source("validation/r_validation_lib.R")
validation_lib_use("Script 29", c("haven", "jmvReadWrite", "zip"))
for (p in c("haven", "jmvReadWrite", "nnet"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 29 needs the ", p, " package.")

f1_levels <- c("Low income", "Middle income", "High income")
y_levels <- c("Car", "Bus", "Train", "Walk")
J <- 4
rho <- 0.3
target <- c(0.40, 0.25, 0.20, 0.15)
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
X <- cbind(x1 = base$x1, x2 = base$x2, Middle = as.numeric(f1_code == 2), High = as.numeric(f1_code == 3))
f1 <- factor(f1_levels[f1_code], levels = f1_levels)
sim_ols_omv_bytes <- readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size)

# The slopes: a 4 x 3 matrix, column j - 1 = outcome j's slopes (Car is the base)
B <- cbind(Bus = c(0.50, -0.40, 0.30, 0.60), Train = c(-0.30, 0.50, 0.50, -0.40), Walk = c(0.80, 0.30, -0.30, 0.40))
rownames(B) <- colnames(X)

prob <- function(a) {
  E <- cbind(0, sweep(X %*% B, 2, a, "+"))
  E <- exp(E - apply(E, 1, max))
  E / rowSums(E)
}
# The intercepts, from the covariates only (before any draw): the fixed point
# a_j <- a_j + log(target_j / mean P_j) - log(target_1 / mean P_1)
a <- log(target[-1] / target[1])
for (it in 1:1000) {
  m <- colMeans(prob(a))
  step <- log(target[-1] / m[-1]) - log(target[1] / m[1])
  a <- a + step
  if (max(abs(step)) < 1e-15) break
}
stopifnot(max(abs(colMeans(prob(a)) - target)) < 1e-14)
stopifnot(max(abs(a - c(-0.94453718, -0.96961716, -1.12634373))) < 1e-8)
P <- prob(a)
cat(sprintf("intercepts: %.10f %.10f %.10f (%d iterations); mean probabilities %s\n", a[1], a[2], a[3], it,
            paste(sprintf("%.12f", colMeans(P)), collapse = " ")))

generate_multinomial <- function(seed) {
  set.seed(seed)
  a_g <- rnorm(G)
  e <- rnorm(n)
  U <- pnorm(sqrt(rho) * a_g[base$cluster_id] + sqrt(1 - rho) * e)
  1L + as.integer(rowSums(U > t(apply(P, 1, cumsum))[, 1:(J - 1)]))
}

# Seeds: every seed used must lie outside the earlier scripts' streams and the
# Monte Carlo blocks to come
forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527),
                   c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100), c(30261028, 30261327),
                   c(33261028, 33261527), c(34261028, 34261527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

fit <- function(y) nnet::multinom(factor(y, levels = 1:J) ~ x1 + x2 + f1,
                                  data = data.frame(y = y, base[c("x1", "x2")], f1 = f1),
                                  trace = FALSE, maxit = 10000, reltol = 1e-16, abstol = 1e-300, Hess = TRUE)
coefs <- function(f) { cf <- coef(f); v <- as.vector(t(cf)); names(v) <- as.vector(t(outer(rownames(cf), colnames(cf), paste, sep = ":"))); v }

redraws <- t(vapply(seq_len(R), function(r) {
  check_seed(32261027 + r)
  coefs(fit(generate_multinomial(32261027 + r)))
}, numeric(15)))
design_mean <- colMeans(redraws)
design_sd <- apply(redraws, 2, sd)
seed <- 31261027
repeat {
  check_seed(seed)
  y <- generate_multinomial(seed)
  fy <- fit(y)
  z <- (coefs(fy) - design_mean) / design_sd
  if (all(abs(z) <= 2)) break
  cat(sprintf("seed %d rejected: largest |z| %.2f (%s)\n", seed, max(abs(z)), names(z)[which.max(abs(z))]))
  seed <- seed + 1
  stopifnot(seed <= 31261100)
}
stopifnot(fy$convergence == 0)

# Diagnostics ------------------------------------------------------------------
cat(sprintf("\n==== sim_multinomial: seed %d\n", seed))
cat("coefficients against the design (", R, " redraws, seeds 32261027 + r):\n", sep = "")
truth <- as.vector(rbind(a, B)); names(truth) <- names(z)
for (j in seq_along(z))
  cat(sprintf("  %-22s estimate %9.4f  design mean %9.4f  (true %7.4f)  SD %.4f  z %6.2f\n", names(z)[j], coefs(fy)[j],
              design_mean[j], truth[j], design_sd[j], z[j]))
tab <- table(factor(y, levels = 1:J))
cat("category counts:", paste(sprintf("%s %d (%.1f%%)", y_levels, as.integer(tab), 100 * as.numeric(tab) / n), collapse = "; "), "\n")
cat("expected shares: 40.0 / 25.0 / 20.0 / 15.0 percent\n")
cat("shares by f1 (percent):\n")
print(round(100 * prop.table(table(f1, factor(y_levels[y], levels = y_levels)), 1), 1))
ct <- table(factor(base$cluster_id, levels = seq_len(G)), factor(y, levels = 1:J))
cat("observations per category in each cluster (cluster sizes", min(rowSums(ct)), "to", max(rowSums(ct)), "):\n")
for (j in 1:J) cat(sprintf("  %-6s min %3d  max %3d  clusters with none %d\n", y_levels[j], min(ct[, j]), max(ct[, j]), sum(ct[, j] == 0)))
# A cluster without a category is harmless: clusters enter only through the
# clustered sandwich, whose rank (at most G - 1 = 39) exceeds the 15 coefficients
cat("clusters lacking at least one category:", sum(apply(ct, 1, min) == 0), "of", G, "\n")

# The two tests on the drawn data, for information (model-based: LR for each
# predictor; Wald from the inverse information for combining each pair)
lr_drop <- function(fml) 2 * (as.numeric(logLik(fy)) - as.numeric(logLik(nnet::multinom(fml, data = data.frame(y = y, base[c("x1", "x2")], f1 = f1),
                                                                                           trace = FALSE, maxit = 10000, reltol = 1e-16, abstol = 1e-300))))
cat("tests of each predictor across outcomes (LR):\n")
for (tt in list(c("x1", "factor(y, levels = 1:J) ~ x2 + f1", 3), c("x2", "factor(y, levels = 1:J) ~ x1 + f1", 3), c("f1", "factor(y, levels = 1:J) ~ x1 + x2", 6))) {
  s <- lr_drop(as.formula(tt[2])); cat(sprintf("  %-3s chi2 %9.4f  df %s  p %.4g\n", tt[1], s, tt[3], pchisq(s, as.numeric(tt[3]), lower.tail = FALSE)))
}
cat("tests for combining outcomes (Wald, model-based):\n")
b <- coefs(fy); V <- solve(fy$Hessian)
stopifnot(identical(names(b), rownames(V)) || all(sub("^([^:]*):", "\\1:", rownames(V)) == names(b)))
slopes <- c("x1", "x2", "f1Middle income", "f1High income")
for (pr in combn(y_levels, 2, simplify = FALSE)) {
  Rm <- t(sapply(slopes, function(s) { r <- numeric(15); if (pr[1] != "Car") r[names(b) == paste0(match(pr[1], y_levels), ":", s)] <- 1
    r[names(b) == paste0(match(pr[2], y_levels), ":", s)] <- -1; r }))
  rb <- Rm %*% b; w <- drop(t(rb) %*% solve(Rm %*% V %*% t(Rm), rb))
  cat(sprintf("  %-5s & %-5s chi2 %9.4f  df 4  p %.4g\n", pr[1], pr[2], w, pchisq(w, 4, lower.tail = FALSE)))
}

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
dta_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_multinomial.dta")
csv_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_multinomial.csv")
omv_path <- file.path(if (nzchar(refdir)) refdir else "data", "sim_multinomial.omv")
dir.create(dirname(dta_path), showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dta <- data.frame(
  x1 = base$x1,
  x2 = base$x2,
  f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
  cluster_id = base$cluster_id,
  w = haven::labelled(base$w, label = "Probability weight"),
  mode = haven::labelled(y, labels = setNames(1:J, y_levels), label = "Travel mode"),
  mode_code = haven::labelled(y, label = "Travel mode, 1 (Car) to 4 (Walk)")
)
haven::write_dta(dta, dta_path)
write_csv_lf(data.frame(x1 = sprintf("%.17g", base$x1), x2 = sprintf("%.17g", base$x2), f1 = f1_levels[f1_code],
                        cluster_id = base$cluster_id, w = sprintf("%.17g", base$w), mode = y_levels[y], mode_code = y),
             csv_path)

# jamovi file: f1 and mode factors in their stated level order (mode Nominal),
# mode_code an Integer Nominal variable with levels 1 to 4
omv <- data.frame(
  x1 = base$x1,
  x2 = base$x2,
  f1 = factor(f1_levels[f1_code], levels = f1_levels),
  cluster_id = base$cluster_id,
  w = base$w,
  mode = factor(y_levels[y], levels = y_levels),
  mode_code = factor(y, levels = 1:J)
)
attr(omv$f1, "jmv-desc") <- "Income group"
attr(omv$w, "jmv-desc") <- "Probability weight"
attr(omv$mode, "jmv-desc") <- "Travel mode"
attr(omv$mode_code, "jmv-desc") <- "Travel mode, 1 (Car) to 4 (Walk)"
attr(omv$mode, "measureType") <- "Nominal"
attr(omv$mode_code, "measureType") <- "Nominal"
attr(omv$mode_code, "dataType") <- "Integer"
attr(omv$cluster_id, "measureType") <- "Continuous"
jmvReadWrite::write_omv(omv, omv_path, frcWrt = TRUE)

# Read every file back and confirm it holds exactly these values ---------------
back_dta <- haven::read_dta(dta_path)
back_csv <- read.csv(csv_path)
checks <- c(
  dta_x1 = identical(as.numeric(back_dta$x1), base$x1), dta_x2 = identical(as.numeric(back_dta$x2), base$x2),
  dta_f1 = identical(as.integer(back_dta$f1), f1_code), dta_cluster = identical(as.integer(back_dta$cluster_id), base$cluster_id),
  dta_w = identical(as.numeric(back_dta$w), base$w), dta_mode = identical(as.integer(back_dta$mode), y),
  dta_mode_code = identical(as.integer(back_dta$mode_code), y),
  dta_f1_labels = identical(names(attr(back_dta$f1, "labels")), f1_levels) && identical(unname(attr(back_dta$f1, "labels")), c(1, 2, 3)),
  dta_mode_labels = identical(names(attr(back_dta$mode, "labels")), y_levels) && identical(unname(attr(back_dta$mode, "labels")), c(1, 2, 3, 4)),
  csv_x1 = identical(back_csv$x1, base$x1), csv_x2 = identical(back_csv$x2, base$x2), csv_w = identical(back_csv$w, base$w),
  csv_f1 = identical(back_csv$f1, f1_levels[f1_code]), csv_cluster = identical(back_csv$cluster_id, base$cluster_id),
  csv_mode = identical(back_csv$mode, y_levels[y]), csv_mode_code = identical(back_csv$mode_code, y),
  csv_lf_only = !any(readBin(csv_path, "raw", file.info(csv_path)$size) == as.raw(13))
)
back_omv <- jmvReadWrite::read_omv(omv_path, getSyn = FALSE)
checks <- c(checks,
  omv_names = identical(names(back_omv), c("x1", "x2", "f1", "cluster_id", "w", "mode", "mode_code")),
  omv_x1 = identical(as.numeric(back_omv$x1), base$x1), omv_x2 = identical(as.numeric(back_omv$x2), base$x2),
  omv_w = identical(as.numeric(back_omv$w), base$w), omv_cluster = identical(as.integer(back_omv$cluster_id), base$cluster_id),
  omv_f1_levels = identical(levels(back_omv$f1), f1_levels), omv_f1 = identical(as.character(back_omv$f1), f1_levels[f1_code]),
  omv_mode_levels = identical(levels(back_omv$mode), y_levels), omv_mode = identical(as.character(back_omv$mode), y_levels[y]),
  omv_mode_measure = identical(attr(back_omv$mode, "measureType"), "Nominal"),
  omv_mode_code_levels = identical(levels(back_omv$mode_code), as.character(1:J)),
  omv_mode_code = identical(as.integer(as.character(back_omv$mode_code)), y),
  omv_mode_code_types = identical(attr(back_omv$mode_code, "measureType"), "Nominal") && identical(attr(back_omv$mode_code, "dataType"), "Integer"),
  sim_ols_omv_unchanged = identical(readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size), sim_ols_omv_bytes)
)
cat("\nread-back checks:", sum(checks), "of", length(checks), "pass\n")
if (!all(checks)) { print(checks[!checks]); stop("A file does not read back exactly.") }
cat("Wrote", dta_path, "and", csv_path, "(CSV with LF only) and", omv_path, "\n")
cat("omv column types:\n")
for (v in names(back_omv))
  cat(sprintf("  %-10s measureType %-10s dataType %-8s levels %s\n", v, attr(back_omv[[v]], "measureType"),
              attr(back_omv[[v]], "dataType"), if (is.factor(back_omv[[v]])) paste(levels(back_omv[[v]]), collapse = " | ") else "-"))
cat("MD5 of data/sim_ols.omv (unchanged):", unname(tools::md5sum("data/sim_ols.omv")), "\n")
cat("package versions: haven", as.character(packageVersion("haven")), "| jmvReadWrite", as.character(packageVersion("jmvReadWrite")),
    "| zip", as.character(packageVersion("zip")), "| nnet", as.character(packageVersion("nnet")), "\n")
validation_lib_check("Script 29")
