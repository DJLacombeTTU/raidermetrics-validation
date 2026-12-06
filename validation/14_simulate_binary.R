# 14_simulate_binary.R
#
# Simulated data for the binary regression analysis (LOGIT_SPEC.md, Section 4):
# the covariates, clusters and probability weight of sim_ols_pw, with a binary
# outcome drawn from a latent-index model.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/14_simulate_binary.R
#
# Reads  validation/data/sim_ols_pw.csv (exact doubles) and validation/data/sim_ols_pw.dta
# Writes validation/data/sim_binary.dta, validation/data/sim_binary.csv (LF endings)
#        and data/sim_binary.omv ("Simulated binary data" in jamovi's Data Library);
#        all three in the folder named by RAIDERMETRICS_REF_DIR instead when it
#        is set (a rerun, which leaves the committed files untouched)
# Validation-only dependencies (not in DESCRIPTION): haven (2.5.5),
# jmvReadWrite (0.4.14), which writes the .omv, and its dependency zip
# (3.0.2), all from the R validation library at the versions in
# validation/r_validation_packages.csv (built by
# validation/00_setup_r_validation_lib.R): the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root. A missing package or version stops the script.
# At the end, every loaded namespace is checked against the library's rules
# (validation_lib_check(), in validation/r_validation_lib.R).
# The library leaves the main library, where jmvcore is pinned at 2.7.35
# (CLAUDE.md), untouched.
# The script prints the versions it used.
#
# Design
#   x1, x2, f1, cluster_id and w are those of sim_ols_pw, unchanged, in the
#   same row order. y is not carried over.
#   Latent index: ystar = b0 + 0.45 x1 - 0.33 x2 + 0.40 Middle + 0.95 High
#                         + a_g + e,
#   with a cluster effect a_g ~ N(0, 0.5^2), one per cluster, and e standard
#   logistic; ybin = 1 if ystar > 0. The cluster effect (and x2's cluster
#   component) makes the clustered standard errors differ visibly from the
#   others.
#   b0 is set, after a_g is drawn and before e is drawn, so that the expected
#   event rate given the covariates and the cluster effects is exactly 0.30:
#   mean(plogis(b0 + x'b + a_g)) = 0.30, solved with uniroot().
#   ybin_f is ybin as a two-level factor with levels "No" then "Yes", for the
#   event-level selector.
#   generate_binary(seed) does all of this, drawing a_g and then e from
#   set.seed(seed); the dataset and the redraws below both call it.
#
# Seed rule (owner decision, fixed before any redraw)
#   Use the first seed from 23261027 upward at which every logit coefficient
#   lies within 2 SD of its design mean over the redraws. The design mean and
#   SD of each coefficient come from 300 redraws, generate_binary(24261027 + r),
#   r = 1 to 300, each fit by logit. 23261027 is script 00's seed plus
#   3 x 10^6 and 24261027 its seed plus 4 x 10^6. Scripts 00 and 04 use
#   20261027 and 20261027 + r, scripts 07 and 11 use 21261027 and
#   21261027 + r, and script 18 is to use 22261027 + r (r = 1 to 500), so
#   neither stream overlaps any of them. (The first seed, 23261027, gave an x1
#   coefficient 3.4 SD below its design mean, which is why the rule exists.)
#
# Population-averaged coefficients
#   The cluster effect attenuates the logit coefficients that a model without
#   it estimates. The script reports them two ways: the redraw means, and the
#   logit fit to the expected outcome E[ybin | x] with a_g integrated out
#   (40-point Gauss-Hermite quadrature), at the intercept that gives an
#   expected event rate of 0.30.

source("validation/r_validation_lib.R")
validation_lib_use("Script 14", c("jmvReadWrite", "zip"))
for (p in c("haven", "jmvReadWrite"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 14 needs the ", p, " package.")

f1_levels <- c("Low income", "Middle income", "High income")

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
beta <- c(x1 = 0.45, x2 = -0.33, Middle = 0.40, High = 0.95)
xb <- beta[["x1"]] * base$x1 + beta[["x2"]] * base$x2 + beta[["Middle"]] * (f1_code == 2) +
  beta[["High"]] * (f1_code == 3)
f1 <- factor(f1_levels[f1_code], levels = f1_levels)

generate_binary <- function(seed) {
  set.seed(seed)
  a_g <- rnorm(G, sd = 0.5)
  index <- xb + a_g[base$cluster_id]
  b0 <- uniroot(function(b) mean(plogis(b + index)) - 0.30, c(-10, 10), tol = 1e-12)$root
  e <- rlogis(n)
  list(ybin = as.integer(b0 + index + e > 0), b0 = b0)
}
fit_coef <- function(y, link)
  coef(glm(y ~ base$x1 + base$x2 + f1, family = binomial(link), control = glm.control(epsilon = 1e-12, maxit = 100)))
terms <- c("(Intercept)", "x1", "x2", "Middle", "High")

# Design means and SDs over 300 redraws
R <- 300
redraw <- lapply(seq_len(R), function(r) {
  y <- generate_binary(24261027 + r)$ybin
  rbind(logit = fit_coef(y, "logit"), probit = fit_coef(y, "probit"))
})
design <- lapply(c(logit = "logit", probit = "probit"), function(lk) {
  M <- t(vapply(redraw, function(x) x[lk, ], numeric(5)))
  list(mean = setNames(colMeans(M), terms), sd = setNames(apply(M, 2, sd), terms))
})

# The seed rule
seed <- 23261027
repeat {
  g <- generate_binary(seed)
  z_logit <- (fit_coef(g$ybin, "logit") - design$logit$mean) / design$logit$sd
  if (all(abs(z_logit) <= 2)) break
  cat(sprintf("seed %d rejected: logit z = %s\n", seed, paste(sprintf("%.2f", z_logit), collapse = " ")))
  seed <- seed + 1
}
ybin <- g$ybin
b0 <- g$b0
est <- rbind(logit = fit_coef(ybin, "logit"), probit = fit_coef(ybin, "probit"))

# Population-averaged logit coefficients: the cluster effect integrated out
gauss_hermite <- function(k) {
  # Golub-Welsch nodes and weights for the weight exp(-t^2)
  J <- matrix(0, k, k)
  off <- sqrt(seq_len(k - 1) / 2)
  J[cbind(1:(k - 1), 2:k)] <- off
  J[cbind(2:k, 1:(k - 1))] <- off
  e <- eigen(J, symmetric = TRUE)
  list(t = e$values, w = sqrt(pi) * e$vectors[1, ]^2)
}
q <- gauss_hermite(40)
a_nodes <- sqrt(2) * 0.5 * q$t
a_wts <- q$w / sqrt(pi)
p_avg <- function(b) vapply(b + xb, function(v) sum(a_wts * plogis(v + a_nodes)), 0)
b0_pa <- uniroot(function(b) mean(p_avg(b)) - 0.30, c(-10, 10), tol = 1e-12)$root
ey <- p_avg(b0_pa)
pa <- suppressWarnings(coef(glm(ey ~ base$x1 + base$x2 + f1, family = quasibinomial("logit"),
                               control = glm.control(epsilon = 1e-14, maxit = 100))))
names(pa) <- terms

# Diagnostics ------------------------------------------------------------------
cat("seed:", seed, "\n")
cat("b0 =", format(b0, digits = 10), "\n")
for (lk in c("logit", "probit")) {
  cat(sprintf("%s coefficients against the design (%d redraws, seeds 24261027 + r):\n", lk, R))
  z <- (est[lk, ] - design[[lk]]$mean) / design[[lk]]$sd
  for (j in seq_along(terms))
    cat(sprintf("  %-12s estimate %8.4f  design mean %8.4f  SD %.4f  z %6.2f%s\n", terms[j], est[lk, j],
                design[[lk]]$mean[j], design[[lk]]$sd[j], z[j],
                if (lk == "logit" && j > 1) sprintf("  latent %5.2f  population-averaged %.4f", beta[[j - 1]], pa[j]) else
                if (lk == "logit") sprintf("  population-averaged %.4f", pa[j]) else ""))
}
cat(sprintf("attenuation, population-averaged / latent slope: %s\n",
            paste(sprintf("%.4f", pa[-1] / beta), collapse = " ")))
cat("events:", sum(ybin), "of", n, sprintf("(%.2f%%)", 100 * mean(ybin)), "\n")
by_f1 <- tapply(ybin, factor(f1_levels[f1_code], levels = f1_levels), function(v) c(n = length(v), events = sum(v), rate = mean(v)))
cat("event rate by f1:\n")
for (l in f1_levels) cat(sprintf("  %-14s n = %4d, events = %4d, rate = %.4f\n", l, by_f1[[l]][["n"]], by_f1[[l]][["events"]], by_f1[[l]][["rate"]]))
ev_cl <- tapply(ybin, base$cluster_id, sum)
nn_cl <- tapply(1 - ybin, base$cluster_id, sum)
sz_cl <- tapply(ybin, base$cluster_id, length)
cat(sprintf("events per cluster: min %d, max %d (cluster sizes %d to %d); non-events per cluster: min %d, max %d\n",
            min(ev_cl), max(ev_cl), min(sz_cl), max(sz_cl), min(nn_cl), max(nn_cl)))
cat(sprintf("event rate across clusters: min %.3f, max %.3f\n", min(ev_cl / sz_cl), max(ev_cl / sz_cl)))

# No separation: for each covariate the outcome classes overlap strictly, and
# every factor level holds both outcomes
sep <- character()
for (v in c("x1", "x2")) {
  x <- base[[v]]
  overlap <- max(x[ybin == 0]) > min(x[ybin == 1]) && max(x[ybin == 1]) > min(x[ybin == 0])
  cat(sprintf("  %s: y = 0 range [%.4f, %.4f], y = 1 range [%.4f, %.4f], classes overlap: %s\n",
              v, min(x[ybin == 0]), max(x[ybin == 0]), min(x[ybin == 1]), max(x[ybin == 1]), overlap))
  if (!overlap) sep <- c(sep, v)
}
for (l in seq_along(f1_levels)) {
  both <- any(ybin[f1_code == l] == 1) && any(ybin[f1_code == l] == 0)
  if (!both) sep <- c(sep, f1_levels[l])
}
cat("covariates or factor levels that separate the outcome:", if (length(sep)) paste(sep, collapse = ", ") else "none", "\n")
stopifnot(length(sep) == 0, all(ev_cl > 0), all(nn_cl > 0))

# Both links converge to finite estimates
for (lk in c("logit", "probit")) {
  fit <- glm(ybin ~ base$x1 + base$x2 + f1, family = binomial(lk), control = glm.control(epsilon = 1e-14, maxit = 100))
  stopifnot(fit$converged, all(is.finite(coef(fit))), max(abs(coef(fit))) < 10)
  p <- fitted(fit)
  cat(sprintf("%s: converged in %d iterations; coefficients %s; fitted p in [%.4f, %.4f]\n", lk, fit$iter,
              paste(sprintf("%.4f", coef(fit)), collapse = " "), min(p), max(p)))
}

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
dta_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_binary.dta")
csv_path <- file.path(if (nzchar(refdir)) refdir else "validation/data", "sim_binary.csv")
omv_path <- file.path(if (nzchar(refdir)) refdir else "data", "sim_binary.omv")
dir.create(dirname(dta_path), showWarnings = FALSE, recursive = TRUE)

dta <- data.frame(
  x1 = base$x1,
  x2 = base$x2,
  f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
  cluster_id = base$cluster_id,
  w = haven::labelled(base$w, label = "Probability weight"),
  ybin = haven::labelled(ybin, label = "Event (1) or not (0)"),
  ybin_f = haven::labelled(ybin, labels = c(No = 0L, Yes = 1L), label = "Event, as No or Yes")
)
haven::write_dta(dta, dta_path)

csv <- data.frame(
  x1 = sprintf("%.17g", base$x1),
  x2 = sprintf("%.17g", base$x2),
  f1 = f1_levels[f1_code],
  cluster_id = base$cluster_id,
  w = sprintf("%.17g", base$w),
  ybin = ybin,
  ybin_f = c("No", "Yes")[ybin + 1]
)

# Write a CSV with LF line endings on every platform (as in script 07)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
write_csv_lf(csv, csv_path)

# jamovi file: f1 and ybin_f as factors in their stated level order, ybin as
# a Continuous integer 0/1 column, the others as in sim_ols.omv
omv <- data.frame(
  x1 = base$x1,
  x2 = base$x2,
  f1 = factor(f1_levels[f1_code], levels = f1_levels),
  cluster_id = base$cluster_id,
  w = base$w,
  ybin = ybin,
  ybin_f = factor(c("No", "Yes")[ybin + 1], levels = c("No", "Yes"))
)
attr(omv$f1, "jmv-desc") <- "Income group"
attr(omv$w, "jmv-desc") <- "Probability weight"
attr(omv$ybin, "jmv-desc") <- "Event (1) or not (0)"
attr(omv$ybin_f, "jmv-desc") <- "Event, as No or Yes"
attr(omv$ybin, "measureType") <- "Continuous"
attr(omv$cluster_id, "measureType") <- "Continuous"
jmvReadWrite::write_omv(omv, omv_path, frcWrt = TRUE)

# Read every file back and confirm it holds exactly these values ---------------
back_dta <- haven::read_dta(dta_path)
back_csv <- read.csv(csv_path)
back_omv <- jmvReadWrite::read_omv(omv_path, getSyn = FALSE)
stopifnot(
  identical(as.numeric(back_dta$x1), base$x1),
  identical(as.numeric(back_dta$x2), base$x2),
  identical(as.integer(back_dta$f1), f1_code),
  identical(as.integer(back_dta$cluster_id), base$cluster_id),
  identical(as.numeric(back_dta$w), base$w),
  identical(as.integer(back_dta$ybin), ybin),
  identical(as.integer(back_dta$ybin_f), ybin),
  identical(names(attr(back_dta$f1, "labels")), f1_levels),
  identical(names(attr(back_dta$ybin_f, "labels")), c("No", "Yes")),
  identical(back_csv$x1, base$x1), identical(back_csv$x2, base$x2), identical(back_csv$w, base$w),
  identical(back_csv$f1, f1_levels[f1_code]), identical(back_csv$cluster_id, base$cluster_id),
  identical(back_csv$ybin, ybin), identical(back_csv$ybin_f, c("No", "Yes")[ybin + 1]),
  identical(as.numeric(back_omv$x1), base$x1),
  identical(as.numeric(back_omv$x2), base$x2),
  identical(as.numeric(back_omv$w), base$w),
  identical(as.integer(back_omv$cluster_id), base$cluster_id),
  identical(as.integer(back_omv$ybin), ybin),
  identical(levels(back_omv$f1), f1_levels),
  identical(as.character(back_omv$f1), f1_levels[f1_code]),
  identical(levels(back_omv$ybin_f), c("No", "Yes")),
  identical(as.character(back_omv$ybin_f), c("No", "Yes")[ybin + 1])
)
csv_bytes <- readBin(csv_path, "raw", file.info(csv_path)$size)
stopifnot(!any(csv_bytes == as.raw(13)))

cat("\nWrote", dta_path, "and", csv_path, "(LF only) and", omv_path, "\n")
cat("omv column types:\n")
for (v in names(back_omv))
  cat(sprintf("  %-10s measureType %-10s dataType %-8s levels %s\n", v, attr(back_omv[[v]], "measureType"),
              attr(back_omv[[v]], "dataType"), if (is.factor(back_omv[[v]])) paste(levels(back_omv[[v]]), collapse = " | ") else "-"))
cat("package versions: haven", as.character(packageVersion("haven")), "| jmvReadWrite", as.character(packageVersion("jmvReadWrite")),
    "| zip", as.character(packageVersion("zip")), "\n")
validation_lib_check("Script 14")
