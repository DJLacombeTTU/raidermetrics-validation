# 61_coverage_mc_tobit.R
#
# Monte Carlo interval indicators and statistics for the Tobit and truncated
# regression analyses (TOBIT_SPEC.md, Section 4, "Monte Carlo"), run in
# parallel by validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in
# parallel"). Run from the repository root, pinned to the performance cores
# at high priority, with CLAUDE.md's Rterm command ("Common commands", "Run
# test_local(), and any long R script, pinned") and
# '--file=validation/61_coverage_mc_tobit.R'. Unpinned, the same script runs
# with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/61_coverage_mc_tobit.R
#
# 500 replications of each design, on the fixed x1, x2, f1, cluster_id and w
# of sim_ols_pw (2,000 rows, 40 clusters), with script 56's designs and
# constants (re-solved here as script 56 solves them, and checked against
# TOBIT_SPEC.md's values):
#   Design A (Tobit; set.seed(50261027 + r), the replication's own seed):
#     a_g (one per cluster), then u: y* = a + 2.0 x1 - 1.6 x2 + 1.2 Middle +
#     2.4 High + sigma (0.5 a_g + sqrt(0.75) u), y = min(max(y*, 0), 15), so
#     each row follows the Tobit model and clustered SEs matter. Fits with
#     the limits 0 and 15: model-based, robust, clustered, and clustered with
#     w. Two null covariates (true coefficient 0), each added alone: x3 = c_g
#     + e (set.seed(50361027 + r): c_g one per cluster, then e) and x4 ~ N(0,
#     1) (set.seed(50461027 + r)); the Wald test of the null by both
#     implementations under each fit, its 5% rejection rate reported.
#   Design B (truncated regression; set.seed(50761027 + r)): the uniforms U,
#     y = mu + tau qnorm(Phi(alpha) + U {1 - Phi(alpha)}), alpha = (250 -
#     mu)/tau, mu = c + 60 x1 - 48 x2 + 36 Middle + 72 High, tau = 150: every
#     row drawn from the normal truncated below at 250, exactly the model.
#     Fits with the lower limit 250: model-based, robust and clustered. The
#     package's heavy_truncation and truncated_no_maximum rates reported
#     (expected 0 at 65% kept; T1-D5).
# Two implementations, sharing no code:
#   package    limreg_fit() from this repository's R/ (pkgload)
#   reference  validation/limreg_r_lib.R (lim_fit(), lim_vcov(),
#              lim_margins()), the R reference of scripts 57b and 59
# Indicators: whether each 95% interval covers its target: the true
# coefficients and ln sigma; the AMEs and MEMs of every statistic (design A:
# xb, ystar, e, pr; design B: the AMEs of xb, e, pr), whose targets are the
# sample AMEs at the true parameters given the fixed design (weighted by w in
# the weighted fit) and the MEMs at the true parameters at the (weighted)
# means.
# Statistics: the model test (LR under model-based SEs, Wald otherwise) and
# the null covariates' Wald statistics (design A).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator and on every statistic under the decision
# rule; a fit that fails in one implementation and not in the other is a
# failure. Nominal coverage is reported, not required. The script stops
# after writing its outputs if any of these fails.
#
# Reads validation/data/sim_ols_pw.csv: always the committed copy, also when
# RAIDERMETRICS_REF_DIR is set.
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   61_coverage_mc_tobit_indicators.csv   one row per replication, fit and
#                                         quantity: both indicators
#   61_coverage_mc_tobit_stats.csv        per replication and fit: the test
#                                         statistics of both
#   61_coverage_mc_tobit_summary.csv      coverage by design, fit and
#                                         quantity; the null tests' 5%
#                                         rejection rates; design B's Notice
#                                         and rejection rates
#   61_coverage_mc_tobit_failures.csv     failed fits, by implementation
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder. RAIDERMETRICS_MC_WORKERS sets the number of
# workers (8 by default); the outputs do not depend on it.
# Validation-only dependencies: pkgload, from the R validation library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 61", c("pkgload"))
source("validation/mc_parallel.R")
source("validation/limreg_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 61", c("pkgload"))
  source("validation/limreg_r_lib.R")
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
t_start <- Sys.time()

f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv")
n <- nrow(base)
stopifnot(n == 2000)
base$f1 <- factor(base$f1, levels = f1_levels)
f1c <- as.integer(base$f1)
G <- length(unique(base$cluster_id))
X <- cbind(`_cons` = 1, x1 = base$x1, x2 = base$x2, `2.f1` = as.numeric(f1c == 2), `3.f1` = as.numeric(f1c == 3))

# The constants, solved as script 56 solves them
slopes_t <- c(2.0, -1.6, 1.2, 2.4)
slopes_r <- c(60, -48, 36, 72)
tau <- 150
lin_t <- drop(X[, -1] %*% slopes_t)
shares <- function(p) c(mean(pnorm((0 - p[1] - lin_t) / p[2])), mean(pnorm((15 - p[1] - lin_t) / p[2], lower.tail = FALSE)))
sol <- optim(c(5, 6), function(p) sum((shares(p) - c(0.25, 0.10))^2), method = "Nelder-Mead", control = list(reltol = 1e-16, maxit = 5000))
sol <- optim(sol$par, function(p) sum((shares(p) - c(0.25, 0.10))^2), method = "BFGS", control = list(reltol = 1e-16, maxit = 1000))
a_t <- sol$par[1]
sigma_t <- sol$par[2]
lin_r <- drop(X[, -1] %*% slopes_r)
c_r <- uniroot(function(cc) mean(pnorm((250 - cc - lin_r) / tau)) - 0.35, c(-2000, 2000), tol = 1e-13)$root
stopifnot(abs(a_t - 4.000325159466) < 1e-11, abs(sigma_t - 7.032071931968) < 1e-11, abs(c_r - 282.524431937265) < 1e-10)
mu_t <- a_t + lin_t
mu_r <- c_r + lin_r
theta_A <- setNames(c(a_t, slopes_t, log(sigma_t)), c(colnames(X), "lnsigma"))
theta_B <- setNames(c(c_r, slopes_r, log(tau)), c(colnames(X), "lnsigma"))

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
                   c(48261027, 48261099), c(48361028, 48370527), c(49261027, 49261100), c(49361028, 49361327),
                   c(49761028, 49781027))
for (s in c(50261027, 50361027, 50461027, 50761027) + rep(c(1, R), each = 4)) {
  stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))
}

stats_A <- c("xb", "ystar", "e", "pr")
stats_B <- c("xb", "e", "pr")
facs <- list(c("2.f1", "3.f1"))
eff_terms <- c("x1", "x2", "2.f1", "3.f1")
# The targets: the AMEs and MEMs at the true parameters, given the fixed design
targets <- function(theta, a, b, w, stats, types) {
  out <- c()
  for (s in stats) for (ty in types) {
    m <- lim_margins(theta, diag(length(theta)), X, rep(a, n), rep(b, n), w, s, ty, cont = c("x1", "x2"), facs = facs)
    out <- c(out, setNames(m$est, paste(toupper(ty), s, names(m$est))))
  }
  out
}
tgt_A <- list(unweighted = targets(theta_A, 0, 15, rep(1, n), stats_A, c("ame", "mem")),
              weighted = targets(theta_A, 0, 15, base$w, stats_A, c("ame", "mem")))
tgt_B <- targets(theta_B, 250, Inf, rep(1, n), stats_B, "ame")

zq <- qnorm(0.975)
fits_A <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE), pw_cluster = c("cluster", TRUE))
fits_B <- list(oim = "oim", robust = "robust", cluster = "cluster")

rep_one <- function(r) {
  ind <- list()
  sts <- list()
  fails <- list()
  nts <- list()
  covers <- function(est, se, target) (est - zq * se <= target) & (target <= est + zq * se)
  pkg_names <- function(keys) ifelse(keys == "intercept", "_cons", ifelse(startsWith(keys, "cov:"), sub("^cov:", "", keys),
                                      paste0(match(sub("^fac:[0-9]+:f1:", "", keys), f1_levels), ".f1")))
  try_fit <- function(expr) tryCatch(expr, error = function(e) e)
  fail_msg <- function(x) if (inherits(x, "raidermetrics_reject")) x$code else conditionMessage(x)
  ref_fit <- function(Xr, y, model, L, U, w, se_type) {
    f <- lim_fit(Xr, lim_rows(y, model, L, U, w))
    if (!f$converged) stop("reference: not converged")
    V <- lim_vcov(f, se_type, base$cluster_id)
    th <- f$th
    names(th)[length(th)] <- "lnsigma"
    dimnames(V) <- list(names(th), names(th))
    list(f = f, th = th, V = V)
  }
  # the indicators of one fit: coefficients, ln sigma, and the margins
  fit_indicators <- function(design, fit, pk, rf, theta, tgt, L, U, w, stats, types) {
    pb <- c(setNames(pk$coefs$estimate, pkg_names(pk$coefs$key)), lnsigma = pk$scale$estimate[1])
    pse <- c(setNames(pk$coefs$se, pkg_names(pk$coefs$key)), lnsigma = pk$scale$se[1])
    rse <- sqrt(diag(rf$V))
    out <- lapply(names(theta), function(q) {
      data.frame(design = design, rep = r, fit = fit, quantity = q, target = theta[[q]],
                 pkg = covers(pb[[q]], pse[[q]], theta[[q]]), ref = covers(rf$th[[q]], rse[[q]], theta[[q]]))
    })
    for (s in stats) for (ty in types) {
      m <- lim_margins(rf$th, rf$V, X, rep(L, n), rep(U, n), w, s, ty, cont = c("x1", "x2"), facs = facs)
      tab <- pk$margins[[s]][[ty]]
      pe <- setNames(tab$estimate, pkg_names(tab$key))
      ps <- setNames(tab$se, pkg_names(tab$key))
      for (q in eff_terms) {
        lab <- paste(toupper(ty), s, q)
        out[[length(out) + 1]] <- data.frame(design = design, rep = r, fit = fit, quantity = lab, target = tgt[[lab]],
                                             pkg = covers(pe[[q]], ps[[q]], tgt[[lab]]),
                                             ref = covers(m$est[[q]], m$se[[q]], tgt[[lab]]))
      }
    }
    out
  }
  model_test <- function(rf, Xr, y, model, L, U, w, se_type, weighted) {
    rs <- c("x1", "x2", "2.f1", "3.f1")
    if (se_type == "oim" && !weighted) {
      f0 <- lim_fit(Xr[, "_cons", drop = FALSE], lim_rows(y, model, L, U, w))
      if (!f0$converged) stop("reference: intercept-only fit not converged")
      return(2 * (rf$f$ll - f0$ll))
    }
    drop(t(rf$th[rs]) %*% solve(rf$V[rs, rs], rf$th[rs]))
  }

  # ---------------- design A (the replication's seed, 50261027 + r, is set by mc_run())
  a_g <- rnorm(G)
  u <- rnorm(n)
  y <- pmin(pmax(mu_t + sigma_t * (0.5 * a_g[base$cluster_id] + sqrt(0.75) * u), 0), 15)
  set.seed(50361027 + r)
  c3 <- rnorm(G)
  x3 <- c3[base$cluster_id] + rnorm(n)
  set.seed(50461027 + r)
  x4 <- rnorm(n)
  dat <- data.frame(y = y, x1 = base$x1, x2 = base$x2, f1 = base$f1, cluster_id = base$cluster_id, w = base$w, x3 = x3, x4 = x4)
  for (fn in names(fits_A)) {
    se_type <- fits_A[[fn]][1]
    weighted <- fits_A[[fn]][2] == "TRUE"
    w <- if (weighted) base$w else rep(1, n)
    pk <- try_fit(limreg_fit(dat, "y", c("x1", "x2"), "f1", "tobit", lower = 0, upper = 15, seType = se_type,
                             cluster = if (se_type == "cluster") "cluster_id", weights = if (weighted) "w"))
    rf <- try_fit(ref_fit(X, y, "tobit", 0, 15, w, se_type))
    if (inherits(pk, "error")) fails[[length(fails) + 1]] <- data.frame(design = "A", rep = r, fit = fn, who = "package", msg = fail_msg(pk))
    if (inherits(rf, "error")) fails[[length(fails) + 1]] <- data.frame(design = "A", rep = r, fit = fn, who = "reference", msg = fail_msg(rf))
    if (inherits(pk, "error") || inherits(rf, "error")) next
    ind <- c(ind, fit_indicators("A", fn, pk, rf, theta_A, tgt_A[[if (weighted) "weighted" else "unweighted"]], 0, 15, w, stats_A,
                                 c("ame", "mem")))
    sts[[length(sts) + 1]] <- data.frame(design = "A", rep = r, fit = fn, stat = "model test", pkg = pk$fit$chi2,
                                         ref = model_test(rf, X, y, "tobit", 0, 15, w, se_type, weighted))
    for (nv in c("x3", "x4")) {
      pkn <- try_fit(limreg_fit(dat, "y", c("x1", "x2", nv), "f1", "tobit", lower = 0, upper = 15, seType = se_type,
                                cluster = if (se_type == "cluster") "cluster_id", weights = if (weighted) "w"))
      Xn <- cbind(X, dat[[nv]])
      colnames(Xn)[6] <- nv
      rfn <- try_fit(ref_fit(Xn, y, "tobit", 0, 15, w, se_type))
      if (inherits(pkn, "error")) fails[[length(fails) + 1]] <- data.frame(design = "A", rep = r, fit = paste(fn, nv), who = "package", msg = fail_msg(pkn))
      if (inherits(rfn, "error")) fails[[length(fails) + 1]] <- data.frame(design = "A", rep = r, fit = paste(fn, nv), who = "reference", msg = fail_msg(rfn))
      if (inherits(pkn, "error") || inherits(rfn, "error")) next
      zp <- pkn$coefs$z[pkn$coefs$key == paste0("cov:", nv)]
      zr <- rfn$th[[nv]] / sqrt(rfn$V[nv, nv])
      sts[[length(sts) + 1]] <- data.frame(design = "A", rep = r, fit = fn, stat = paste("null", nv), pkg = zp^2, ref = zr^2)
    }
  }

  # ---------------- design B
  set.seed(50761027 + r)
  U <- runif(n)
  al <- (250 - mu_r) / tau
  y <- mu_r + tau * qnorm(pnorm(al) + U * pnorm(al, lower.tail = FALSE))
  dat <- data.frame(y = y, x1 = base$x1, x2 = base$x2, f1 = base$f1, cluster_id = base$cluster_id)
  w <- rep(1, n)
  for (fn in names(fits_B)) {
    se_type <- fits_B[[fn]]
    pk <- try_fit(limreg_fit(dat, "y", c("x1", "x2"), "f1", "truncated", lower = 250, seType = se_type,
                             cluster = if (se_type == "cluster") "cluster_id"))
    rf <- try_fit(ref_fit(X, y, "truncated", 250, NULL, w, se_type))
    nts[[length(nts) + 1]] <- data.frame(rep = r, fit = fn,
                                         heavy_truncation = !inherits(pk, "error") && "heavy_truncation" %in% vapply(pk$notes, `[[`, "", "code"),
                                         no_maximum = inherits(pk, "raidermetrics_reject") && pk$code == "truncated_no_maximum",
                                         mean_pr = if (inherits(pk, "error")) NA_real_ else pk$fit$mean_pr)
    if (inherits(pk, "error")) fails[[length(fails) + 1]] <- data.frame(design = "B", rep = r, fit = fn, who = "package", msg = fail_msg(pk))
    if (inherits(rf, "error")) fails[[length(fails) + 1]] <- data.frame(design = "B", rep = r, fit = fn, who = "reference", msg = fail_msg(rf))
    if (inherits(pk, "error") || inherits(rf, "error")) next
    ind <- c(ind, fit_indicators("B", fn, pk, rf, theta_B, tgt_B, 250, Inf, w, stats_B, "ame"))
    sts[[length(sts) + 1]] <- data.frame(design = "B", rep = r, fit = fn, stat = "model test", pkg = pk$fit$chi2,
                                         ref = model_test(rf, X, y, "truncated", 250, NULL, w, se_type, FALSE))
  }
  empty_fail <- data.frame(design = character(0), rep = integer(0), fit = character(0), who = character(0), msg = character(0))
  list(indicators = do.call(rbind, ind), stats = do.call(rbind, sts),
       failures = if (length(fails)) do.call(rbind, fails) else empty_fail, notes = do.call(rbind, nts))
}

res <- mc_run(seq_len(R), rep_one, seed = function(r) 50261027 + r, setup = setup,
              export = c("base", "n", "G", "X", "f1_levels", "mu_t", "sigma_t", "mu_r", "tau", "theta_A", "theta_B", "tgt_A",
                         "tgt_B", "zq", "fits_A", "fits_B", "stats_A", "stats_B", "facs", "eff_terms"),
              script = "Script 61")
ind <- res$indicators
sts <- res$stats
fails <- res$failures
nts <- res$notes

# The pass condition
ind_bad <- ind[ind$pkg != ind$ref, ]
rel <- abs(sts$pkg - sts$ref) / pmax(abs(sts$ref), 1e-300)
stat_ok <- (rel <= 1e-6) | (abs(sts$ref) < 1e-6 & abs(sts$pkg - sts$ref) <= 1e-8)
stat_ok[is.na(stat_ok)] <- FALSE
fkey <- function(x) paste(x$design, x$rep, x$fit)
fail_asym <- if (nrow(fails)) {
  fp <- fkey(fails[fails$who == "package", ])
  fr <- fkey(fails[fails$who == "reference", ])
  c(setdiff(fp, fr), setdiff(fr, fp))
} else character(0)

# The summary
cov <- aggregate(cbind(pkg, ref) ~ design + fit + quantity, data = ind, FUN = mean)
names(cov)[4:5] <- c("pkg_coverage", "ref_coverage")
cov$kind <- "coverage"
nul <- sts[startsWith(sts$stat, "null"), ]
rej <- aggregate(cbind(pkg = pkg > qchisq(0.95, 1), ref = ref > qchisq(0.95, 1)) ~ design + fit + stat, data = nul, FUN = mean)
names(rej) <- c("design", "fit", "quantity", "pkg_coverage", "ref_coverage")
rej$kind <- "null rejection rate at 5%"
nb <- aggregate(cbind(heavy_truncation, no_maximum) ~ fit, data = nts, FUN = mean)
nbr <- rbind(data.frame(design = "B", fit = nb$fit, quantity = "heavy_truncation rate", pkg_coverage = nb$heavy_truncation, ref_coverage = NA,
                        kind = "notice rate"),
             data.frame(design = "B", fit = nb$fit, quantity = "truncated_no_maximum rate", pkg_coverage = nb$no_maximum, ref_coverage = NA,
                        kind = "rejection rate"))
summ <- rbind(cov, rej, nbr)

write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(outdir, "61_coverage_mc_tobit_indicators.csv"))
write_csv_lf(sts, file.path(outdir, "61_coverage_mc_tobit_stats.csv"))
write_csv_lf(summ, file.path(outdir, "61_coverage_mc_tobit_summary.csv"))
write_csv_lf(fails, file.path(outdir, "61_coverage_mc_tobit_failures.csv"))

cat(sprintf("\n%d replications: %d indicators (%d disagree), %d statistics (%d outside the rule), %d failed fits (%d in one implementation only)\n",
            R, nrow(ind), nrow(ind_bad), nrow(sts), sum(!stat_ok), nrow(fails), length(fail_asym)))
cat(sprintf("largest relative difference of a statistic: %.2e\n", max(rel)))
cat(sprintf("design B: mean share within the limits %.4f (min %.4f); heavy_truncation %d, truncated_no_maximum %d\n",
            mean(nts$mean_pr, na.rm = TRUE), min(nts$mean_pr, na.rm = TRUE), sum(nts$heavy_truncation), sum(nts$no_maximum)))
print(summ[summ$kind != "coverage", ], row.names = FALSE)
cvs <- aggregate(cbind(pkg_coverage, ref_coverage) ~ design + fit, data = cov, FUN = function(x) c(min = min(x), max = max(x)))
print(cvs, row.names = FALSE)
validation_lib_check("Script 61")
cat(sprintf("wall time %.1f s; wrote 4 files in %s\n", as.numeric(Sys.time() - t_start, units = "secs"), outdir))
if (nrow(ind_bad) > 0 || any(!stat_ok) || length(fail_asym) > 0) stop("Script 61: the package and the reference disagree (above)")
