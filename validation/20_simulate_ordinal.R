# 20_simulate_ordinal.R
#
# Simulated data for the ordered regression analysis (ORDINAL_SPEC.md,
# Section 4, Simulated data): the covariates, clusters and probability weight
# of sim_ols_pw, with a five-category outcome drawn from the ordered logit.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/20_simulate_ordinal.R
#
# Reads  validation/data/sim_ols_pw.csv (exact doubles) and validation/data/sim_ols_pw.dta
# Writes validation/data/sim_ordinal.dta, validation/data/sim_ordinal.csv (LF endings)
#        and data/sim_ordinal.omv ("Simulated ordinal data" in jamovi's Data
#        Library; its entry in jamovi/0000.yaml is added at O4)
#        validation/data/sim_ordinal_npo.dta and validation/data/sim_ordinal_npo.csv
#        (not bundled); all five in the folder named by RAIDERMETRICS_REF_DIR
#        instead when it is set (a rerun, which leaves the committed files
#        untouched)
# Validation-only dependencies (not in DESCRIPTION): haven (2.5.5), ordinal
# (with ucminf), jmvReadWrite and its dependency zip, all from the R
# validation library at the versions in
# validation/r_validation_packages.csv (built by
# validation/00_setup_r_validation_lib.R): the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root. A missing package or version stops the script.
# At the end, every loaded namespace is checked against the library's rules
# (validation_lib_check(), in validation/r_validation_lib.R).
# The main library's jmvcore stays pinned at 2.7.35 (CLAUDE.md). The
# script prints the versions it used.
#
# Design (ORDINAL_SPEC.md, OD3)
#   x1, x2, f1, cluster_id and w are those of sim_ols_pw, unchanged, in the
#   same row order. y is not carried over.
#   P(y <= j | x) = plogis(kappa_j - x'b_j), j = 1..4, with
#     sim_ordinal      b_j = (x1 0.45, x2 -0.33, Middle 0.40, High 0.95) for
#                      every j: proportional odds holds exactly
#     sim_ordinal_npo  the same, except x2's coefficient: -0.15, -0.30,
#                      -0.40, -0.55 at j = 1..4
#   The thresholds kappa_j are solved before any draw, so that
#   mean_i plogis(kappa_j - x_i'b_j) = 0.10, 0.30, 0.65, 0.90 (expected
#   category shares 10/20/35/25/10 percent).
#   The cluster copula of the binary Monte Carlo (script 18): from
#   set.seed(seed), a_g ~ N(0, 1), one per cluster (drawn first), then
#   e_i ~ N(0, 1); U_i = pnorm(sqrt(0.3) a_g + sqrt(0.7) e_i). Each U_i is
#   exactly uniform, and y_i = 1 + sum_j 1(U_i > plogis(kappa_j - x_i'b_j)).
#   Since the cumulative probabilities increase in j (asserted for every
#   row), P(y_i <= j | x_i) is exactly the ordered logit's: the marginal model
#   is exactly the ordered logit, and the rows are correlated within
#   clusters.
#   generate_ordinal(seed, B) does all of this; the datasets and the redraws
#   below all call it.
#
# Seed rule (written before any draw; ORDINAL_SPEC.md, Section 4)
#   sim_ordinal: the first seed from 27261027 upward at which every
#     coefficient of the ordered logit fit (clm(): four slopes and four
#     thresholds) lies within 2 SD of its design mean. The design mean and SD
#     of each coefficient come from 300 redraws, generate_ordinal(28261027 + r),
#     r = 1 to 300, each fit by clm().
#   sim_ordinal_npo: the same from 29261027 upward, for the eleven
#     coefficients of the model with x2 varying (clm(nominal = ~ x2)), with
#     redraws 30261027 + r.
#   These streams overlap no earlier script's seeds: scripts 00, 04 and 11
#   use 20261027 and 20261027 + r; 07 and 11 use 21261027 and 21261027 + r;
#   18 uses 22261027 + r; 14 uses 23261027 upward (it chose 23261028) and
#   24261027 + r; script 25 is to use 25261027 + r and 26261027 + r, r = 1 to
#   500. The script asserts this for every seed it uses.
#   The tests are not part of the rule. The script reports each dataset's
#   Brant test and, for sim_ordinal_npo, the LR test of x2's constraints;
#   sim_ordinal should not reject proportional odds and sim_ordinal_npo
#   should. A result the other way is reported for the owner's decision.

source("validation/r_validation_lib.R")
validation_lib_use("Script 20", c("ordinal", "ucminf", "jmvReadWrite", "zip"))
for (p in c("haven", "jmvReadWrite", "ordinal"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 20 needs the ", p, " package.")

f1_levels <- c("Low income", "Middle income", "High income")
y_levels <- c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")
J <- 5
rho <- 0.3
cum_shares <- c(0.10, 0.30, 0.65, 0.90)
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

# The slopes by threshold: a (J - 1) x 4 matrix, row j = b_j
beta <- c(x1 = 0.45, x2 = -0.33, Middle = 0.40, High = 0.95)
B_po <- matrix(beta, J - 1, 4, byrow = TRUE, dimnames = list(NULL, names(beta)))
B_npo <- B_po
B_npo[, "x2"] <- c(-0.15, -0.30, -0.40, -0.55)

# The thresholds, from the covariates only (before any draw)
solve_kappa <- function(B) vapply(seq_len(J - 1), function(j) {
  xb <- drop(X %*% B[j, ])
  uniroot(function(k) mean(plogis(k - xb)) - cum_shares[j], c(-20, 20), tol = 1e-12)$root
}, 0)
cum_prob <- function(kappa, B) plogis(matrix(kappa, n, J - 1, byrow = TRUE) - X %*% t(B))
kappa_po <- solve_kappa(B_po)
kappa_npo <- solve_kappa(B_npo)
for (cp in list(cum_prob(kappa_po, B_po), cum_prob(kappa_npo, B_npo)))
  stopifnot(all(cp[, -1] - cp[, -(J - 1)] > 0))
cat("every row's cumulative probabilities increase in j, in both designs; smallest gap",
    format(min(cum_prob(kappa_npo, B_npo)[, -1] - cum_prob(kappa_npo, B_npo)[, -(J - 1)]), digits = 3), "(npo)\n")

generate_ordinal <- function(seed, kappa, B) {
  set.seed(seed)
  a_g <- rnorm(G)
  e <- rnorm(n)
  U <- pnorm(sqrt(rho) * a_g[base$cluster_id] + sqrt(1 - rho) * e)
  1L + as.integer(rowSums(U > cum_prob(kappa, B)))
}

# Seeds: every seed used must lie outside the earlier scripts' streams
forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

ctl <- ordinal::clm.control(gradTol = 1e-10, relTol = 1e-10, maxIter = 200, convergence = "stop")
fit_po <- function(y) ordinal::clm(factor(y, levels = 1:J) ~ x1 + x2 + f1,
                                   data = data.frame(y = y, base[c("x1", "x2")], f1 = f1), control = ctl)
fit_npo <- function(y) ordinal::clm(factor(y, levels = 1:J) ~ x1 + f1, nominal = ~ x2,
                                    data = data.frame(y = y, base[c("x1", "x2")], f1 = f1), control = ctl)

choose <- function(label, start, redraw_base, kappa, B, fit) {
  redraws <- t(vapply(seq_len(R), function(r) {
    check_seed(redraw_base + r)
    coef(fit(generate_ordinal(redraw_base + r, kappa, B)))
  }, numeric(length(coef(fit(generate_ordinal(redraw_base + 1, kappa, B)))))))
  m <- colMeans(redraws)
  s <- apply(redraws, 2, sd)
  seed <- start
  repeat {
    check_seed(seed)
    y <- generate_ordinal(seed, kappa, B)
    z <- (coef(fit(y)) - m) / s
    if (all(abs(z) <= 2)) break
    cat(sprintf("%s: seed %d rejected: largest |z| %.2f (%s)\n", label, seed, max(abs(z)), names(z)[which.max(abs(z))]))
    seed <- seed + 1
    stopifnot(seed < start + 1000)
  }
  list(seed = seed, y = y, z = z, mean = m, sd = s, fit = fit(y))
}

# Brant's (1990) test from the J - 1 binary logits of 1(y > j) on (1, X)
brant <- function(y) {
  Z <- cbind(1, X)
  k <- ncol(X)
  fits <- lapply(seq_len(J - 1), function(j) {
    yb <- as.numeric(y > j)
    f <- glm.fit(Z, yb, family = binomial(), control = list(epsilon = 1e-14, maxit = 100))
    for (i in 1:20) {
      if (max(abs(crossprod(Z, yb - f$fitted.values))) < 1e-10) break
      f <- glm.fit(Z, yb, start = f$coefficients, family = binomial(), control = list(epsilon = 1e-14, maxit = 100))
    }
    f
  })
  P <- sapply(fits, `[[`, "fitted.values")
  Bh <- sapply(fits, `[[`, "coefficients")
  inv <- lapply(seq_len(J - 1), function(j) solve(crossprod(Z, Z * (P[, j] * (1 - P[, j])))))
  V <- matrix(0, (J - 1) * (k + 1), (J - 1) * (k + 1))
  for (j in seq_len(J - 1)) for (l in seq_len(J - 1))
    V[(j - 1) * (k + 1) + 1:(k + 1), (l - 1) * (k + 1) + 1:(k + 1)] <-
      inv[[j]] %*% crossprod(Z, Z * (P[, max(j, l)] * (1 - P[, min(j, l)]))) %*% inv[[l]]
  keep <- as.vector(sapply(seq_len(J - 1), function(j) (j - 1) * (k + 1) + 1 + 1:k))
  bs <- as.vector(Bh[-1, ])
  Vs <- V[keep, keep]
  D <- do.call(rbind, lapply(2:(J - 1), function(j) { m <- matrix(0, k, (J - 1) * k); m[, 1:k] <- diag(k); m[, (j - 1) * k + 1:k] <- -diag(k); m }))
  wald <- function(Dm) drop(t(Dm %*% bs) %*% solve(Dm %*% Vs %*% t(Dm), Dm %*% bs))
  chi2 <- c(Overall = wald(D), vapply(seq_len(k), function(v) wald(D[seq(v, nrow(D), by = k), , drop = FALSE]), 0))
  names(chi2)[-1] <- colnames(X)
  df <- c((J - 2) * k, rep(J - 2, k))
  data.frame(term = names(chi2), chi2 = chi2, df = df, p = pchisq(chi2, df, lower.tail = FALSE), row.names = NULL)
}

# Diagnostics for one dataset
report <- function(label, ch, kappa, B) {
  y <- ch$y
  cat(sprintf("\n==== %s: seed %d\n", label, ch$seed))
  cat("thresholds kappa_j:", sprintf("%.6f", kappa), "\n")
  cat("coefficients against the design (", R, " redraws):\n", sep = "")
  for (j in seq_along(ch$z))
    cat(sprintf("  %-22s estimate %9.4f  design mean %9.4f  SD %.4f  z %6.2f\n", names(ch$z)[j], coef(ch$fit)[j], ch$mean[j], ch$sd[j], ch$z[j]))
  tab <- table(factor(y, levels = 1:J))
  cat("category counts:", paste(sprintf("%s %d (%.1f%%)", y_levels, as.integer(tab), 100 * as.numeric(tab) / n), collapse = "; "), "\n")
  cat("expected shares: 10.0 / 20.0 / 35.0 / 25.0 / 10.0 percent\n")
  ct <- table(factor(base$cluster_id, levels = seq_len(G)), factor(y, levels = 1:J))
  cat("observations per category in each cluster (cluster sizes", min(rowSums(ct)), "to", max(rowSums(ct)), "):\n")
  for (j in 1:J) cat(sprintf("  %-18s min %3d  max %3d  clusters with none %d\n", y_levels[j], min(ct[, j]), max(ct[, j]), sum(ct[, j] == 0)))
  bt <- brant(y)
  cat("Brant test (logit, from the binary logits):\n")
  for (i in seq_len(nrow(bt))) cat(sprintf("  %-8s chi2 %8.4f  df %2d  p %.4f\n", bt$term[i], bt$chi2[i], bt$df[i], bt$p[i]))
  po <- fit_po(y)
  npo <- fit_npo(y)
  lr <- 2 * (as.numeric(logLik(npo)) - as.numeric(logLik(po)))
  cat(sprintf("LR test of x2's constraints (x2 varying against proportional odds): chi2 %.4f, df 3, p %.4g\n",
              lr, pchisq(lr, 3, lower.tail = FALSE)))
  invisible(list(brant = bt, lr = lr))
}

ch_po <- choose("sim_ordinal", 27261027, 28261027, kappa_po, B_po, fit_po)
ch_npo <- choose("sim_ordinal_npo", 29261027, 30261027, kappa_npo, B_npo, fit_npo)
r_po <- report("sim_ordinal (proportional odds)", ch_po, kappa_po, B_po)
r_npo <- report("sim_ordinal_npo (x2 varies across thresholds)", ch_npo, kappa_npo, B_npo)

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
data_dir <- if (nzchar(refdir)) refdir else "validation/data"
omv_path <- file.path(if (nzchar(refdir)) refdir else "data", "sim_ordinal.omv")
dir.create(data_dir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
write_files <- function(y, stem) {
  dta <- data.frame(
    x1 = base$x1,
    x2 = base$x2,
    f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
    cluster_id = base$cluster_id,
    w = haven::labelled(base$w, label = "Probability weight"),
    y_ord = haven::labelled(y, label = "Agreement, 1 (Strongly disagree) to 5 (Strongly agree)"),
    y_ord_f = haven::labelled(y, labels = setNames(1:J, y_levels), label = "Agreement")
  )
  haven::write_dta(dta, file.path(data_dir, paste0(stem, ".dta")))
  write_csv_lf(data.frame(x1 = sprintf("%.17g", base$x1), x2 = sprintf("%.17g", base$x2), f1 = f1_levels[f1_code],
                          cluster_id = base$cluster_id, w = sprintf("%.17g", base$w), y_ord = y, y_ord_f = y_levels[y]),
               file.path(data_dir, paste0(stem, ".csv")))
}
write_files(ch_po$y, "sim_ordinal")
write_files(ch_npo$y, "sim_ordinal_npo")

# jamovi file: f1 a factor and y_ord_f an ordered factor in their stated level
# order, y_ord a Continuous integer 1..5, the others as in sim_binary.omv
omv <- data.frame(
  x1 = base$x1,
  x2 = base$x2,
  f1 = factor(f1_levels[f1_code], levels = f1_levels),
  cluster_id = base$cluster_id,
  w = base$w,
  y_ord = ch_po$y,
  y_ord_f = factor(y_levels[ch_po$y], levels = y_levels, ordered = TRUE)
)
attr(omv$f1, "jmv-desc") <- "Income group"
attr(omv$w, "jmv-desc") <- "Probability weight"
attr(omv$y_ord, "jmv-desc") <- "Agreement, 1 (Strongly disagree) to 5 (Strongly agree)"
attr(omv$y_ord_f, "jmv-desc") <- "Agreement"
attr(omv$y_ord, "measureType") <- "Continuous"
attr(omv$cluster_id, "measureType") <- "Continuous"
jmvReadWrite::write_omv(omv, omv_path, frcWrt = TRUE)

# Read every file back and confirm it holds exactly these values ---------------
for (stem in c("sim_ordinal", "sim_ordinal_npo")) {
  y <- if (stem == "sim_ordinal") ch_po$y else ch_npo$y
  back_dta <- haven::read_dta(file.path(data_dir, paste0(stem, ".dta")))
  back_csv <- read.csv(file.path(data_dir, paste0(stem, ".csv")))
  stopifnot(
    identical(as.numeric(back_dta$x1), base$x1), identical(as.numeric(back_dta$x2), base$x2),
    identical(as.integer(back_dta$f1), f1_code), identical(as.integer(back_dta$cluster_id), base$cluster_id),
    identical(as.numeric(back_dta$w), base$w), identical(as.integer(back_dta$y_ord), y),
    identical(as.integer(back_dta$y_ord_f), y),
    identical(names(attr(back_dta$f1, "labels")), f1_levels),
    identical(names(attr(back_dta$y_ord_f, "labels")), y_levels),
    identical(back_csv$x1, base$x1), identical(back_csv$x2, base$x2), identical(back_csv$w, base$w),
    identical(back_csv$f1, f1_levels[f1_code]), identical(back_csv$cluster_id, base$cluster_id),
    identical(back_csv$y_ord, y), identical(back_csv$y_ord_f, y_levels[y])
  )
  csv_file <- file.path(data_dir, paste0(stem, ".csv"))
  stopifnot(!any(readBin(csv_file, "raw", file.info(csv_file)$size) == as.raw(13)))
}
back_omv <- jmvReadWrite::read_omv(omv_path, getSyn = FALSE)
stopifnot(
  identical(as.numeric(back_omv$x1), base$x1),
  identical(as.numeric(back_omv$x2), base$x2),
  identical(as.numeric(back_omv$w), base$w),
  identical(as.integer(back_omv$cluster_id), base$cluster_id),
  identical(as.integer(back_omv$y_ord), ch_po$y),
  identical(levels(back_omv$f1), f1_levels),
  identical(as.character(back_omv$f1), f1_levels[f1_code]),
  identical(levels(back_omv$y_ord_f), y_levels),
  identical(as.character(back_omv$y_ord_f), y_levels[ch_po$y]),
  identical(attr(back_omv$y_ord_f, "measureType"), "Ordinal"),
  identical(attr(back_omv$y_ord, "measureType"), "Continuous")
)

cat("\nWrote sim_ordinal.{dta,csv} and sim_ordinal_npo.{dta,csv} in", data_dir, "(CSV with LF only) and", omv_path, "\n")
cat("omv column types:\n")
for (v in names(back_omv))
  cat(sprintf("  %-10s measureType %-10s dataType %-8s levels %s\n", v, attr(back_omv[[v]], "measureType"),
              attr(back_omv[[v]], "dataType"), if (is.factor(back_omv[[v]])) paste(levels(back_omv[[v]]), collapse = " | ") else "-"))
cat("package versions: haven", as.character(packageVersion("haven")), "| ordinal", as.character(packageVersion("ordinal")),
    "| jmvReadWrite", as.character(packageVersion("jmvReadWrite")), "| zip", as.character(packageVersion("zip")), "\n")
validation_lib_check("Script 20")
