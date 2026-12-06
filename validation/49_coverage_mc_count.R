# 49_coverage_mc_count.R
#
# Monte Carlo interval indicators for the count regression analyses
# (COUNT_SPEC.md, Section 4, "Monte Carlo"). Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/49_coverage_mc_count.R
#
# 500 replications of each design, on the fixed x1, x2, f1, cluster_id and w
# of sim_ols_pw (2,000 rows, 40 clusters), with script 44's mean:
# mu = months exp(a + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High), a solved as
# script 44 solves it.
#   Design A (Poisson quasi-ML): replication r draws, from set.seed(44261027 + r)
#     and in script 44's order, months_observed, a_g, the gamma mixing g
#     (alpha = 1) and the Poisson uniforms: y = qpois(U, mu g c_g), c_g =
#     exp(0.3 a_g - 0.045), so E(y | x, months) = mu exactly and the variance
#     is overdispersed and correlated within clusters. Five Poisson fits:
#     model-based, robust and clustered unweighted; robust and clustered with
#     w. Two null covariates (true coefficient 0), as script 42's: x3 = c3_g +
#     e3 (seed 44761027 + r: a standard normal cluster component and noise)
#     and x4 (seed 44861027 + r: standard normal noise), each added alone; the
#     Wald test of the null by both implementations, its 5% rejection rate
#     reported.
#   Design B (NB2): from set.seed(45261027 + r), months, g (alpha = 1) and U:
#     y = qpois(U, mu g), exactly NB2 with alpha = 1; NB2 fits model-based and
#     robust. And yp = qpois(U, mu), Poisson draws from the same uniforms:
#     NB2 model-based, the LR test of alpha = 0 by both implementations, the
#     share at the boundary and the 5% rejection rate of the chibar2(01) test
#     reported.
# Two implementations, sharing no code:
#   package    countreg_fit() from this repository's R/ (pkgload)
#   reference  validation/count_r_lib.R (cnt_fit(), cnt_vcov(),
#              cnt_nb2_boundary()), the R reference of scripts 45b and 47,
#              with stable_all = TRUE (NB2's stable sums whatever alpha, the
#              package's rule from C3: near alpha = 1e-4 to 1e-3 the lgamma
#              form leaves ll good only to about 1e-9, while NB2's gain over
#              Poisson on Poisson draws can be 1e-4), and the AMEs by script
#              47's formulas written here
# Indicators: whether each 95% interval covers its target: the true
# coefficients (ln alpha 0 in design B), and for an AME the sample AME at the
# true parameters given that replication's X and months (weighted by w in the
# weighted fits).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator (design A: 500 x 5 fits x 9 quantities;
# design B: 500 x 2 fits x 10 quantities), and on every Wald and LR statistic
# under the decision rule (the model test, the null-covariate tests, the LR
# test of alpha). A failed fit is counted, by implementation; a package
# failure where the reference succeeds is a failure. Nominal coverage is
# reported, not required.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   49_coverage_mc_count_indicators.csv   one row per replication, fit and
#                                         quantity: both indicators
#   49_coverage_mc_count_summary.csv      coverage by design, fit and quantity
#   49_coverage_mc_count_stats.csv        per replication and fit: the test
#                                         statistics of both
#   49_coverage_mc_count_failures.csv     failed fits, by implementation
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder.
# Validation-only dependencies: pkgload and haven, from the R validation
# library.

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
validation_lib_use("Script 49", c("pkgload", "haven"))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"

f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv")
n <- nrow(base)
stopifnot(n == 2000)
base$f1 <- factor(base$f1, levels = f1_levels)
f1c <- as.integer(base$f1)
G <- length(unique(base$cluster_id))
X <- cbind(`_cons` = 1, x1 = base$x1, x2 = base$x2, `2.f1` = as.numeric(f1c == 2), `3.f1` = as.numeric(f1c == 3))
slopes <- c(0.5, -0.4, 0.3, 0.6)
es <- exp(drop(X[, -1] %*% slopes))
a <- log(2 / (21 * mean(es)))
beta <- c(a, slopes)
names(beta) <- colnames(X)
stopifnot(abs(a - (-2.934827518208)) < 1e-11)

forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527),
                   c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100), c(30261028, 30261327),
                   c(31261027, 31261100), c(32261028, 32261327), c(33261028, 33261527), c(33761028, 33761527),
                   c(33861028, 33861527), c(34261028, 34261527), c(36261027, 36261099),
                   c(37261027, 37261100), c(38261028, 38261327), c(38761028, 38781027),
                   c(39261028, 39261527), c(39761028, 39761527), c(39861028, 39861527),
                   c(40261028, 40261527), c(40761028, 40761527), c(40861028, 40861527),
                   c(41261027, 41261099), c(42261027, 42261100), c(43261028, 43261327), c(43761028, 43781027),
                   c(46261028, 46261527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

# The reference AMEs (script 47's formulas): the effects on exp(x'b + off),
# weighted by w, with their Jacobian in b
ref_ame <- function(b, off, w) {
  W <- sum(w)
  mu <- exp(drop(X %*% b) + off)
  lev <- function(l) { Xl <- X; Xl[, "2.f1"] <- as.numeric(l == 2); Xl[, "3.f1"] <- as.numeric(l == 3); Xl }
  est <- c(); J <- NULL
  for (v in c("x1", "x2")) {
    est <- c(est, b[[v]] * sum(w * mu) / W)
    J <- rbind(J, b[[v]] * colSums(w * mu * X) / W + as.numeric(colnames(X) == v) * sum(w * mu) / W)
  }
  X0 <- lev(1); m0 <- exp(drop(X0 %*% b) + off)
  for (l in 2:3) {
    Xl <- lev(l); ml <- exp(drop(Xl %*% b) + off)
    est <- c(est, sum(w * (ml - m0)) / W)
    J <- rbind(J, colSums(w * (ml * Xl - m0 * X0)) / W)
  }
  list(est = setNames(est, c("x1", "x2", "2.f1", "3.f1")), J = J)
}

zq <- qnorm(0.975)
fits_A <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE),
               pw_robust = c("robust", TRUE), pw_cluster = c("cluster", TRUE))
ind_rows <- list(); stat_rows <- list(); fail_rows <- list()
add_ind <- function(design, r, fit, q, target, pkg, ref) {
  ind_rows[[length(ind_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, quantity = q, target = target,
                                                  pkg = pkg, ref = ref)
}
add_stat <- function(design, r, fit, stat, pkg, ref) {
  stat_rows[[length(stat_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, stat = stat, pkg = pkg, ref = ref)
}
add_fail <- function(design, r, fit, who, msg) fail_rows[[length(fail_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, who = who, msg = msg)
covers <- function(est, se, target) (est - zq * se <= target) & (target <= est + zq * se)
pkg_names <- function(keys) ifelse(keys == "intercept", "_cons", ifelse(startsWith(keys, "cov:"), sub("^cov:", "", keys),
                                    paste0(match(sub("^fac:2:f1:", "", keys), f1_levels), ".f1")))
try_fit <- function(expr) tryCatch(expr, error = function(e) e)

t_start <- Sys.time()
for (r in seq_len(R)) {
  # ---------------- design A
  check_seed(44261027 + r); check_seed(44761027 + r); check_seed(44861027 + r)
  set.seed(44261027 + r)
  months <- sample.int(31, n, replace = TRUE) + 5L
  a_g <- rnorm(G)
  g <- qgamma(runif(n), shape = 1, scale = 1)
  U <- runif(n)
  mu <- months * exp(drop(X %*% beta))
  y <- qpois(U, mu * g * exp(0.3 * a_g[base$cluster_id] - 0.045))
  set.seed(44761027 + r)
  c3 <- rnorm(G); x3 <- c3[base$cluster_id] + rnorm(n)
  set.seed(44861027 + r)
  x4 <- rnorm(n)
  dat <- data.frame(y = y, x1 = base$x1, x2 = base$x2, f1 = base$f1, cluster_id = base$cluster_id, w = base$w,
                    months = months, x3 = x3, x4 = x4)
  off <- log(months)
  for (fn in names(fits_A)) {
    se_type <- fits_A[[fn]][1]; weighted <- fits_A[[fn]][2] == "TRUE"
    w <- if (weighted) base$w else rep(1, n)
    pk <- try_fit(countreg_fit(dat, "y", c("x1", "x2"), "f1", exposure = "months", model = "poisson", seType = se_type,
                               cluster = if (se_type == "cluster") "cluster_id", weights = if (weighted) "w"))
    rf <- try_fit({ f <- cnt_fit(X, y, off, w, "poisson", stable_all = TRUE); list(f = f, V = cnt_vcov(f, se_type, base$cluster_id)) })
    if (inherits(pk, "error")) add_fail("A", r, fn, "package", conditionMessage(pk))
    if (inherits(rf, "error")) add_fail("A", r, fn, "reference", conditionMessage(rf))
    if (inherits(pk, "error") || inherits(rf, "error")) next
    tgt_ame <- ref_ame(beta, off, w)$est
    pb <- setNames(pk$coefs$estimate, pkg_names(pk$coefs$key)); pse <- setNames(pk$coefs$se, pkg_names(pk$coefs$key))
    rb <- rf$f$th; rse <- sqrt(diag(rf$V))
    for (q in names(beta)) add_ind("A", r, fn, q, beta[[q]], covers(pb[[q]], pse[[q]], beta[[q]]), covers(rb[[q]], rse[[q]], beta[[q]]))
    ra <- ref_ame(rb, off, w); rav <- setNames(sqrt(diag(ra$J %*% rf$V %*% t(ra$J))), names(ra$est))
    pa <- setNames(pk$ame$estimate, pkg_names(pk$ame$key)); pas <- setNames(pk$ame$se, pkg_names(pk$ame$key))
    for (q in names(tgt_ame)) add_ind("A", r, fn, paste0("AME ", q), tgt_ame[[q]], covers(pa[[q]], pas[[q]], tgt_ame[[q]]),
                                      covers(ra$est[[q]], rav[[q]], tgt_ame[[q]]))
    rs <- 2:5
    rchi <- if (se_type == "oim") 2 * (rf$f$ll - cnt_fit(X[, 1, drop = FALSE], y, off, w, "poisson", stable_all = TRUE)$ll) else
      drop(t(rb[rs]) %*% solve(rf$V[rs, rs], rb[rs]))
    add_stat("A", r, fn, "model test", pk$fit$chi2, rchi)
    for (nv in c("x3", "x4")) {
      pkn <- try_fit(countreg_fit(dat, "y", c("x1", "x2", nv), "f1", exposure = "months", model = "poisson", seType = se_type,
                                  cluster = if (se_type == "cluster") "cluster_id", weights = if (weighted) "w"))
      Xn <- cbind(X, dat[[nv]]); colnames(Xn)[6] <- nv
      rfn <- try_fit({ f <- cnt_fit(Xn, y, off, w, "poisson", stable_all = TRUE); list(f = f, V = cnt_vcov(f, se_type, base$cluster_id)) })
      if (inherits(pkn, "error") || inherits(rfn, "error")) { add_fail("A", r, paste(fn, nv), "either", "null fit"); next }
      zp <- pkn$coefs$z[pkn$coefs$key == paste0("cov:", nv)]
      zr <- rfn$f$th[[nv]] / sqrt(rfn$V[nv, nv])
      add_stat("A", r, fn, paste("null", nv), zp^2, zr^2)
    }
  }

  # ---------------- design B
  check_seed(45261027 + r)
  set.seed(45261027 + r)
  months <- sample.int(31, n, replace = TRUE) + 5L
  g <- qgamma(runif(n), shape = 1, scale = 1)
  U <- runif(n)
  mu <- months * exp(drop(X %*% beta))
  y <- qpois(U, mu * g)
  yp <- qpois(U, mu)
  off <- log(months)
  dat <- data.frame(y = y, yp = yp, x1 = base$x1, x2 = base$x2, f1 = base$f1, months = months)
  w <- rep(1, n)
  theta0 <- c(beta, lnalpha = 0)
  tgt_ame <- ref_ame(beta, off, w)$est
  for (se_type in c("oim", "robust")) {
    pk <- try_fit(countreg_fit(dat, "y", c("x1", "x2"), "f1", exposure = "months", model = "nb2", seType = se_type))
    rf <- try_fit({ f <- cnt_fit(X, y, off, w, "nb2", stable_all = TRUE); list(f = f, V = cnt_vcov(f, se_type)) })
    if (inherits(pk, "error")) add_fail("B", r, se_type, "package", conditionMessage(pk))
    if (inherits(rf, "error")) add_fail("B", r, se_type, "reference", conditionMessage(rf))
    if (inherits(pk, "error") || inherits(rf, "error")) next
    pb <- c(setNames(pk$coefs$estimate, pkg_names(pk$coefs$key)), lnalpha = pk$dispersion$estimate[1])
    pse <- c(setNames(pk$coefs$se, pkg_names(pk$coefs$key)), lnalpha = pk$dispersion$se[1])
    rb <- rf$f$th; rse <- sqrt(diag(rf$V))
    for (q in names(theta0)) add_ind("B", r, se_type, q, theta0[[q]], covers(pb[[q]], pse[[q]], theta0[[q]]),
                                     covers(rb[[q]], rse[[q]], theta0[[q]]))
    ra <- ref_ame(rb[1:5], off, w); rav <- setNames(sqrt(diag(ra$J %*% rf$V[1:5, 1:5] %*% t(ra$J))), names(ra$est))
    pa <- setNames(pk$ame$estimate, pkg_names(pk$ame$key)); pas <- setNames(pk$ame$se, pkg_names(pk$ame$key))
    for (q in names(tgt_ame)) add_ind("B", r, se_type, paste0("AME ", q), tgt_ame[[q]], covers(pa[[q]], pas[[q]], tgt_ame[[q]]),
                                      covers(ra$est[[q]], rav[[q]], tgt_ame[[q]]))
    if (se_type == "oim") {
      rp <- cnt_fit(X, y, off, w, "poisson", stable_all = TRUE)
      add_stat("B", r, se_type, "LR alpha", pk$fit$lr_alpha, 2 * (rf$f$ll - rp$ll))
    }
  }
  # Poisson draws: NB2's LR test of alpha = 0 and its boundary
  pk <- try_fit(countreg_fit(dat, "yp", c("x1", "x2"), "f1", exposure = "months", model = "nb2"))
  rb0 <- try_fit(cnt_nb2_boundary(X, yp, off, w, stable_all = TRUE))
  if (inherits(pk, "error") || inherits(rb0, "error")) {
    add_fail("B", r, "poisson draws", if (inherits(pk, "error")) "package" else "reference",
             conditionMessage(if (inherits(pk, "error")) pk else rb0))
  } else {
    rlr <- if (rb0$boundary) 0 else 2 * (cnt_fit(X, yp, off, w, "nb2", stable_all = TRUE)$ll - rb0$poisson$ll)
    add_stat("B", r, "poisson draws", "LR alpha", pk$fit$lr_alpha, rlr)
    add_stat("B", r, "poisson draws", "boundary", as.numeric(pk$fit$boundary), as.numeric(rb0$boundary))
  }
  if (r %% 50 == 0) cat(sprintf("replication %d, %.1f min\n", r, as.numeric(Sys.time() - t_start, units = "mins")))
}

ind <- do.call(rbind, ind_rows)
st <- do.call(rbind, stat_rows)
fl <- if (length(fail_rows)) do.call(rbind, fail_rows) else data.frame(design = character(0), rep = integer(0), fit = character(0),
                                                                       who = character(0), msg = character(0))
parity <- function(p, r) ifelse(abs(r) < 1e-6, abs(p - r) <= 1e-8, abs(p - r) / abs(r) <= 1e-6)
st$pass <- parity(st$pkg, st$ref)
summ <- aggregate(cbind(pkg, ref) ~ design + fit + quantity, ind, mean)
names(summ)[4:5] <- c("coverage_pkg", "coverage_ref")
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(ind, file.path(outdir, "49_coverage_mc_count_indicators.csv"))
write_csv_lf(summ, file.path(outdir, "49_coverage_mc_count_summary.csv"))
write_csv_lf(st, file.path(outdir, "49_coverage_mc_count_stats.csv"))
write_csv_lf(fl, file.path(outdir, "49_coverage_mc_count_failures.csv"))

cat(sprintf("\n%d replications, %.1f min\n", R, as.numeric(Sys.time() - t_start, units = "mins")))
for (ds in c("A", "B")) {
  x <- ind[ind$design == ds, ]
  cat(sprintf("design %s: %d interval indicators, %d disagree\n", ds, nrow(x), sum(x$pkg != x$ref)))
}
cat(sprintf("statistics: %d, %d outside the rule\n", nrow(st), sum(!st$pass)))
cat(sprintf("failed fits: package %d, reference %d\n", sum(fl$who == "package"), sum(fl$who == "reference")))
cat("\ncoverage (package; nominal 0.95, reported only):\n")
print(reshape(summ[, c("design", "fit", "quantity", "coverage_pkg")], idvar = c("design", "fit"), timevar = "quantity", direction = "wide"),
      row.names = FALSE, digits = 3)
nl <- st[grepl("^null", st$stat), ]
cat("\nsize of the Wald test of a null covariate at 5% (chi2(1), package):\n")
print(aggregate(cbind(reject = pkg > qchisq(0.95, 1)) ~ fit + stat, nl, mean), row.names = FALSE, digits = 3)
pl <- st[st$fit == "poisson draws", ]
if (nrow(pl)) cat(sprintf("\nPoisson draws: NB2 at alpha = 0 in %.3f of replications; LR test of alpha = 0 rejects at 5%% (chibar2(01): LR > %.4f) in %.3f\n",
                          mean(pl$pkg[pl$stat == "boundary"]), qchisq(0.90, 1), mean(pl$pkg[pl$stat == "LR alpha"] > qchisq(0.90, 1))))
validation_lib_check("Script 49")
if (any(ind$pkg != ind$ref) || any(!st$pass) || any(fl$who == "package" & !(paste(fl$rep, fl$fit) %in% paste(fl$rep[fl$who == "reference"], fl$fit[fl$who == "reference"])))) {
  stop("The package and the reference disagree")
}
