# 67_coverage_mc_interval.R
#
# Monte Carlo interval indicators, statistics and existence codes for the
# interval regression analysis (TOBIT_SPEC.md, Section 4, "Interval
# regression: scripts 62 to 67", "The Monte Carlo"), run in parallel by
# validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in parallel"). Run from
# the repository root, pinned to the performance cores at high priority,
# with CLAUDE.md's Rterm command and '--file=validation/67_coverage_mc_interval.R'.
# Unpinned, the same script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/67_coverage_mc_interval.R
#
# 500 replications, each with three designs, on the fixed x1, x2, f1,
# cluster_id and w of sim_ols_pw (2,000 rows, 40 clusters), with script 56's
# design and constants (re-solved here as script 56 solves them, and checked
# against TOBIT_SPEC.md's values): y* = a + 2.0 x1 - 1.6 x2 + 1.2 Middle +
# 2.4 High + sigma e.
#   Design A (set.seed(52161027 + r), the replication's own seed): e = 0.5
#     a_g + sqrt(0.75) u (a_g one per cluster, then u), observed in
#     sim_tobit's bands {<= 0}, (0, 3], (3, 6], (6, 10], (10, 15), {>= 15};
#     fits model-based, robust, clustered and clustered with w; indicators:
#     the coefficients, ln sigma, and the AMEs and MEMs of xb, ystar, e and pr
#     at the limits (0, 15), whose targets are the sample AMEs at the true
#     parameters given the fixed design (weighted by w in the weighted fit) and
#     the MEMs at the true parameters at the (weighted) means.
#   Design C (set.seed(52261027 + r)): current status on the first 500 rows,
#     e = u, each row's bound c ~ N(5, 8^2) (u, then c); model-based and
#     robust; indicators for the coefficients and ln sigma.
#   Design D (set.seed(52361027 + r)): the bands on the first 15 rows, e = u,
#     predictors x1 and x2: the existence code of the package
#     (limreg_fit(model = "interval")) against the R reference's
#     classification (limreg_r_lib.R: lim_lp_exists(point_term = "if_points")
#     and lim_boundary(), as script 63b classifies), and, where a maximum
#     exists, the model-based indicators.
# Two implementations, sharing no code:
#   package    limreg_fit() from this repository's R/ (pkgload)
#   reference  validation/limreg_r_lib.R (lim_fit(), lim_vcov(), lim_margins())
# Statistics: the model test (LR under model-based SEs, Wald otherwise).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator, on every statistic under the decision
# rule, and on every design D code; a fit that fails in one implementation
# and not in the other is a failure. Nominal coverage is reported, not
# required. The script stops after writing its outputs if any of these fails.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   67_coverage_mc_interval_indicators.csv  one row per replication, fit and
#                                           quantity: both indicators
#   67_coverage_mc_interval_stats.csv       per replication and fit: the
#                                           model tests of both
#   67_coverage_mc_interval_rule.csv        design D: both codes per
#                                           replication
#   67_coverage_mc_interval_summary.csv     coverage by design, fit and
#                                           quantity; design D's code rates
#   67_coverage_mc_interval_failures.csv    failed fits, by implementation
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder. RAIDERMETRICS_MC_WORKERS sets the number of
# workers (8 by default); the outputs do not depend on it.
# Validation-only dependencies: pkgload and lpSolve, from the R validation
# library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 67", c("pkgload", "lpSolve"))
source("validation/mc_parallel.R")
source("validation/limreg_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 67", c("pkgload", "lpSolve"))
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
lin_t <- drop(X[, -1] %*% slopes_t)
shares <- function(p) c(mean(pnorm((0 - p[1] - lin_t) / p[2])), mean(pnorm((15 - p[1] - lin_t) / p[2], lower.tail = FALSE)))
sol <- optim(c(5, 6), function(p) sum((shares(p) - c(0.25, 0.10))^2), method = "Nelder-Mead", control = list(reltol = 1e-16, maxit = 5000))
sol <- optim(sol$par, function(p) sum((shares(p) - c(0.25, 0.10))^2), method = "BFGS", control = list(reltol = 1e-16, maxit = 1000))
a_t <- sol$par[1]
sigma_t <- sol$par[2]
stopifnot(abs(a_t - 4.000325159466) < 1e-11, abs(sigma_t - 7.032071931968) < 1e-11)
mu_t <- a_t + lin_t
theta_A <- setNames(c(a_t, slopes_t, log(sigma_t)), c(colnames(X), "lnsigma"))
bands <- function(y) {
  lo <- ifelse(y <= 0, NA, ifelse(y >= 15, 15, ifelse(y <= 3, 0, ifelse(y <= 6, 3, ifelse(y <= 10, 6, 10)))))
  hi <- ifelse(y <= 0, 0, ifelse(y >= 15, NA, ifelse(y <= 3, 3, ifelse(y <= 6, 6, ifelse(y <= 10, 10, 15)))))
  list(lo = lo, hi = hi)
}

stats_A <- c("xb", "ystar", "e", "pr")
facs <- list(c("2.f1", "3.f1"))
eff_terms <- c("x1", "x2", "2.f1", "3.f1")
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
zq <- qnorm(0.975)
fits_A <- list(oim = c("oim", FALSE), robust = c("robust", FALSE), cluster = c("cluster", FALSE), pw_cluster = c("cluster", TRUE))
fits_C <- list(oim = "oim", robust = "robust")
nC <- 500
nD <- 15

rep_one <- function(r) {
  ind <- list()
  sts <- list()
  fails <- list()
  covers <- function(est, se, target) (est - zq * se <= target) & (target <= est + zq * se)
  pkg_names <- function(keys) ifelse(keys == "intercept", "_cons", ifelse(startsWith(keys, "cov:"), sub("^cov:", "", keys),
                                      paste0(match(sub("^fac:[0-9]+:f1:", "", keys), f1_levels), ".f1")))
  try_fit <- function(expr) tryCatch(expr, error = function(e) e)
  fail_msg <- function(x) if (inherits(x, "raidermetrics_reject")) x$code else conditionMessage(x)
  ref_fit <- function(Xr, lo, hi, w, se_type, cl) {
    f <- lim_fit(Xr, lim_rows(NULL, "interval", lo = lo, hi = hi, w = w))
    if (!f$converged) stop("reference: not converged")
    V <- lim_vcov(f, se_type, cl)
    th <- f$th
    names(th)[length(th)] <- "lnsigma"
    dimnames(V) <- list(names(th), names(th))
    list(f = f, th = th, V = V)
  }
  base_indicators <- function(design, fit, pk, rf, theta) {
    pb <- c(setNames(pk$coefs$estimate, pkg_names(pk$coefs$key)), lnsigma = pk$scale$estimate[1])
    pse <- c(setNames(pk$coefs$se, pkg_names(pk$coefs$key)), lnsigma = pk$scale$se[1])
    rse <- sqrt(diag(rf$V))
    lapply(names(theta), function(q) {
      data.frame(design = design, rep = r, fit = fit, quantity = q, target = theta[[q]],
                 pkg = covers(pb[[q]], pse[[q]], theta[[q]]), ref = covers(rf$th[[q]], rse[[q]], theta[[q]]))
    })
  }
  model_test <- function(rf, Xr, lo, hi, w, se_type, weighted) {
    rs <- setdiff(colnames(Xr), "_cons")
    if (se_type == "oim" && !weighted) {
      f0 <- lim_fit(Xr[, "_cons", drop = FALSE], lim_rows(NULL, "interval", lo = lo, hi = hi, w = w))
      if (!f0$converged) stop("reference: intercept-only fit not converged")
      return(2 * (rf$f$ll - f0$ll))
    }
    drop(t(rf$th[rs]) %*% solve(rf$V[rs, rs], rf$th[rs]))
  }
  fail_row <- function(design, fit, who, x) data.frame(design = design, rep = r, fit = fit, who = who, msg = fail_msg(x))

  # ---------------- design A (the replication's seed, 52161027 + r, is set by mc_run())
  a_g <- rnorm(G)
  u <- rnorm(n)
  b <- bands(mu_t + sigma_t * (0.5 * a_g[base$cluster_id] + sqrt(0.75) * u))
  dat <- data.frame(lo = b$lo, hi = b$hi, x1 = base$x1, x2 = base$x2, f1 = base$f1, cluster_id = base$cluster_id, w = base$w)
  for (fn in names(fits_A)) {
    se_type <- fits_A[[fn]][1]
    weighted <- fits_A[[fn]][2] == "TRUE"
    w <- if (weighted) base$w else rep(1, n)
    pk <- try_fit(limreg_fit(dat, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "lo", upperBound = "hi", lower = 0, upper = 15,
                             seType = se_type, cluster = if (se_type == "cluster") "cluster_id", weights = if (weighted) "w"))
    rf <- try_fit(ref_fit(X, b$lo, b$hi, w, se_type, base$cluster_id))
    if (inherits(pk, "error")) fails[[length(fails) + 1]] <- fail_row("A", fn, "package", pk)
    if (inherits(rf, "error")) fails[[length(fails) + 1]] <- fail_row("A", fn, "reference", rf)
    if (inherits(pk, "error") || inherits(rf, "error")) next
    ind <- c(ind, base_indicators("A", fn, pk, rf, theta_A))
    tgt <- tgt_A[[if (weighted) "weighted" else "unweighted"]]
    for (s in stats_A) for (ty in c("ame", "mem")) {
      m <- lim_margins(rf$th, rf$V, X, rep(0, n), rep(15, n), w, s, ty, cont = c("x1", "x2"), facs = facs)
      tab <- pk$margins[[s]][[ty]]
      pe <- setNames(tab$estimate, pkg_names(tab$key))
      ps <- setNames(tab$se, pkg_names(tab$key))
      for (q in eff_terms) {
        lab <- paste(toupper(ty), s, q)
        ind[[length(ind) + 1]] <- data.frame(design = "A", rep = r, fit = fn, quantity = lab, target = tgt[[lab]],
                                             pkg = covers(pe[[q]], ps[[q]], tgt[[lab]]), ref = covers(m$est[[q]], m$se[[q]], tgt[[lab]]))
      }
    }
    sts[[length(sts) + 1]] <- data.frame(design = "A", rep = r, fit = fn, stat = "model test", pkg = pk$fit$chi2,
                                         ref = model_test(rf, X, b$lo, b$hi, w, se_type, weighted))
  }

  # ---------------- design C
  set.seed(52261027 + r)
  ys <- mu_t[seq_len(nC)] + sigma_t * rnorm(nC)
  cc <- rnorm(nC, 5, 8)
  lo <- ifelse(ys > cc, cc, NA)
  hi <- ifelse(ys > cc, NA, cc)
  datc <- data.frame(lo = lo, hi = hi, x1 = base$x1[seq_len(nC)], x2 = base$x2[seq_len(nC)], f1 = base$f1[seq_len(nC)])
  Xc <- X[seq_len(nC), ]
  for (fn in names(fits_C)) {
    se_type <- fits_C[[fn]]
    pk <- try_fit(limreg_fit(datc, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "lo", upperBound = "hi", seType = se_type,
                             marginStats = character(0)))
    rf <- try_fit(ref_fit(Xc, lo, hi, rep(1, nC), se_type, NULL))
    if (inherits(pk, "error")) fails[[length(fails) + 1]] <- fail_row("C", fn, "package", pk)
    if (inherits(rf, "error")) fails[[length(fails) + 1]] <- fail_row("C", fn, "reference", rf)
    if (inherits(pk, "error") || inherits(rf, "error")) next
    ind <- c(ind, base_indicators("C", fn, pk, rf, theta_A))
    sts[[length(sts) + 1]] <- data.frame(design = "C", rep = r, fit = fn, stat = "model test", pkg = pk$fit$chi2,
                                         ref = model_test(rf, Xc, lo, hi, rep(1, nC), se_type, FALSE))
  }

  # ---------------- design D
  set.seed(52361027 + r)
  b <- bands(mu_t[seq_len(nD)] + sigma_t * rnorm(nD))
  datd <- data.frame(lo = b$lo, hi = b$hi, x1 = base$x1[seq_len(nD)], x2 = base$x2[seq_len(nD)])
  Xd <- X[seq_len(nD), c("_cons", "x1", "x2")]
  pk <- try_fit(limreg_fit(datd, NULL, c("x1", "x2"), model = "interval", lowerBound = "lo", upperBound = "hi", marginStats = character(0)))
  pk_code <- if (inherits(pk, "raidermetrics_reject")) pk$code else if (inherits(pk, "error")) "error" else "exists"
  rows <- lim_rows(NULL, "interval", lo = b$lo, hi = b$hi)
  e <- lim_lp_exists(Xd, rows, point_term = "if_points")
  ref_code <- "exists"
  if (e$objective > 1e-7) {
    if (e$dh > 1e-8 * max(abs(c(e$d, e$dh)))) {
      ref_code <- if (any(rows$l == rows$u)) "perfect_fit" else "interval_fit"
    } else {
      slopes <- setdiff(names(e$d)[abs(e$d) > 1e-8 * max(abs(e$d))], "_cons")
      ref_code <- if (length(slopes) == 1) "separation_split" else "separation_combination"
    }
  } else {
    bd <- lim_boundary(Xd, rows)
    if (!is.null(bd) && !(bd$D_rel > 1e-10)) ref_code <- "scale_not_identified"
  }
  rule <- data.frame(rep = r, pkg = pk_code, ref = ref_code)
  if (pk_code == "exists" && ref_code == "exists") {
    rf <- try_fit(ref_fit(Xd, b$lo, b$hi, rep(1, nD), "oim", NULL))
    if (inherits(rf, "error")) fails[[length(fails) + 1]] <- fail_row("D", "oim", "reference", rf)
    else ind <- c(ind, base_indicators("D", "oim", pk, rf, theta_A[c("_cons", "x1", "x2", "lnsigma")]))
  }
  empty_fail <- data.frame(design = character(0), rep = integer(0), fit = character(0), who = character(0), msg = character(0))
  list(indicators = do.call(rbind, ind), stats = do.call(rbind, sts), rule = rule,
       failures = if (length(fails)) do.call(rbind, fails) else empty_fail)
}

res <- mc_run(seq_len(R), rep_one, seed = function(r) 52161027 + r, setup = setup,
              export = c("base", "n", "G", "X", "f1_levels", "mu_t", "sigma_t", "theta_A", "tgt_A", "zq", "fits_A", "fits_C",
                         "stats_A", "facs", "eff_terms", "bands", "nC", "nD"),
              script = "Script 67")
ind <- res$indicators
sts <- res$stats
rule <- res$rule
fails <- res$failures

# The pass condition
ind_bad <- ind[ind$pkg != ind$ref, ]
rel <- abs(sts$pkg - sts$ref) / pmax(abs(sts$ref), 1e-300)
stat_ok <- (rel <= 1e-6) | (abs(sts$ref) < 1e-6 & abs(sts$pkg - sts$ref) <= 1e-8)
stat_ok[is.na(stat_ok)] <- FALSE
rule_bad <- rule[rule$pkg != rule$ref, ]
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
rt <- as.data.frame(table(code = rule$pkg), stringsAsFactors = FALSE)
rr <- data.frame(design = "D", fit = "oim", quantity = rt$code, pkg_coverage = rt$Freq / R,
                 ref_coverage = vapply(rt$code, function(cd) mean(rule$ref == cd), 0), kind = "code rate")
summ <- rbind(cov, rr)

write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(outdir, "67_coverage_mc_interval_indicators.csv"))
write_csv_lf(sts, file.path(outdir, "67_coverage_mc_interval_stats.csv"))
write_csv_lf(rule, file.path(outdir, "67_coverage_mc_interval_rule.csv"))
write_csv_lf(summ, file.path(outdir, "67_coverage_mc_interval_summary.csv"))
write_csv_lf(fails, file.path(outdir, "67_coverage_mc_interval_failures.csv"))

cat(sprintf("\n%d replications: %d indicators (%d disagree), %d statistics (%d outside the rule), %d design D codes (%d disagree), %d failed fits (%d in one implementation only)\n",
            R, nrow(ind), nrow(ind_bad), nrow(sts), sum(!stat_ok), nrow(rule), nrow(rule_bad), nrow(fails), length(fail_asym)))
cat(sprintf("largest relative difference of a statistic: %.2e\n", max(rel)))
print(summ[summ$kind != "coverage", ], row.names = FALSE)
cvs <- aggregate(cbind(pkg_coverage, ref_coverage) ~ design + fit, data = cov, FUN = function(x) c(min = min(x), max = max(x)))
print(cvs, row.names = FALSE)
validation_lib_check("Script 67")
cat(sprintf("wall time %.1f s; wrote 5 files in %s\n", as.numeric(Sys.time() - t_start, units = "secs"), outdir))
if (nrow(ind_bad) > 0 || any(!stat_ok) || nrow(rule_bad) > 0 || length(fail_asym) > 0) stop("Script 67: the package and the reference disagree (above)")
