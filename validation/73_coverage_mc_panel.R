# 73_coverage_mc_panel.R
#
# Monte Carlo interval indicators and statistics for the Panel Regression
# analysis (PANEL_SPEC.md, Section 4, "The Monte Carlo"), run in parallel by
# validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in parallel"). Run from
# the repository root, pinned to the performance cores at high priority,
# with CLAUDE.md's Rterm command and '--file=validation/73_coverage_mc_panel.R'.
# Unpinned, the same script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/73_coverage_mc_panel.R
#
# 500 replications of each design, on script 68's household design with
# n = 100 households and T = 5 years (2019 to 2023): a_i ~ N(0, 3^2);
# income_k = 50 + 2 a_i + 12 v (correlated with a_i); debt_ratio =
# min(max(0.3 + 0.1 u, 0), 1); educ_yrs = 14 + round(0.3 a_i + 2 g)
# (time-invariant); employment Unemployed, Part-time, Full-time as 0.3 a_i
# + h is below -1.2, below -0.2, or above; hh_weight ~ U(0.5, 3) per
# household; savings_pct = 6 + 0.08 income_k - 5 debt_ratio + 0.3 educ_yrs +
# 1.5 [Part-time] + 3 [Full-time] + 0.3 (year - 2019) + a_i + e. The draw
# order is script 68's (per household a, g, hh_weight; per row v, u, h, m;
# then the keep uniforms).
#   k 1  A  balanced, e ~ N(0, 4^2) iid: every estimator (pooled, fe, re with
#           the Hausman test, re with Mundlak, be, fd), model-based and
#           cluster-robust (be model-based only)
#   k 2  B  unbalanced (each row kept with probability 0.7): the same
#   k 3  C  balanced, weighted by hh_weight: pooled, fe, fd, cluster-robust
#   k 4  C  unbalanced, weighted: the same
#   k 5  D  unbalanced, two-way (time dummies): pooled, fe, re, re with
#           Mundlak, fd; both SE types
#   k 6  E  (E', the owner's P3-D1) balanced: e AR(1) within households
#           (rho 0.5, SD 4) plus a_i; a_i independent of the covariates
#           (income_k = 50 + 12 v*, educ_yrs = 14 + round(2 g), the
#           employment latent h* without a_i); the within-household parts
#           v*, u*, h* AR(1) with rho 0.5 and variance 1 (z*_t = 0.5 z*_t-1 +
#           sqrt(0.75) z_t), as in real panels. Pooled, fe, re; both SE
#           types: the README's case for cluster-robust SEs. E as first
#           specified (P0's generator with AR(1) errors) measured the bias of
#           pooled OLS and RE rather than the SEs (PANEL_SPEC.md, "P3
#           result")
# Seeds: replication r of design k uses set.seed(53561027 + 1000 (k - 1) +
# r) (PANEL_SPEC.md, Section 4, "Seed blocks"), set by mc_run().
# Indicators (95% intervals): every slope (income_k, debt_ratio, educ_yrs,
# the two employment levels) and every time effect each fit estimates, the
# target its true value (time effects in levels 0.3 (year - 2019); in first
# differences 0, the trend going to the intercept). Statistics: the model
# test; fe model-based: F_f; re: the LM test, the classic Hausman test
# (model-based) or its robust form (cluster-robust); re with Mundlak: the
# Mundlak test and the means' estimates.
# Two implementations, sharing no code:
#   package    panelreg_fit() from this repository's R/ (pkgload)
#   reference  validation/panel_r_lib.R
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator and on every statistic under the
# decision rule; a fit that fails in one and not the other is a failure.
# Nominal coverage is reported, not required. The script stops after
# writing its outputs if any of these fails.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   73_coverage_mc_panel_indicators.csv  one row per replication, fit and
#                                        term: both indicators
#   73_coverage_mc_panel_stats.csv       one row per replication, fit and
#                                        statistic: both values
#   73_coverage_mc_panel_summary.csv     coverage by design, fit and term
#   73_coverage_mc_panel_failures.csv    failed fits, by implementation
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder. RAIDERMETRICS_MC_WORKERS sets the number of
# workers (8 by default); the outputs do not depend on it.
# Validation-only dependency: pkgload, from the R validation library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 73", c("pkgload"))
source("validation/mc_parallel.R")
source("validation/panel_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 73", c("pkgload"))
  source("validation/panel_r_lib.R")
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
t_start <- Sys.time()

emp_levels <- c("Unemployed", "Part-time", "Full-time")
years <- 2019:2023
designs <- data.frame(k = 1:6, design = c("A", "B", "C", "C", "D", "E"), balanced = c(TRUE, FALSE, TRUE, FALSE, FALSE, TRUE),
                      weighted = c(FALSE, FALSE, TRUE, TRUE, FALSE, FALSE), two = c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE),
                      ar1 = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE), stringsAsFactors = FALSE)
fits_of <- list(A = c("pooled_model", "pooled_cluster", "fe_model", "fe_cluster", "re_model", "re_cluster", "cre_model", "cre_cluster",
                      "be_model", "fd_model", "fd_cluster"),
                C = c("pooled_cluster", "fe_cluster", "fd_cluster"),
                D = c("pooled_model", "pooled_cluster", "fe_model", "fe_cluster", "re_model", "re_cluster", "cre_model", "cre_cluster",
                      "fd_model", "fd_cluster"),
                E = c("pooled_model", "pooled_cluster", "fe_model", "fe_cluster", "re_model", "re_cluster"))
fits_of$B <- fits_of$A
key_pt <- raidermetrics:::term_key_fac("employment", "Part-time")
key_ft <- raidermetrics:::term_key_fac("employment", "Full-time")
truth <- setNames(c(0.08, -5, 0.3, 1.5, 3), c("cov:income_k", "cov:debt_ratio", "cov:educ_yrs", key_pt, key_ft))

draw <- function(des) {
  n <- 100; TT <- length(years)
  a <- rnorm(n, sd = 3); g <- rnorm(n); w <- runif(n, 0.5, 3)
  d <- data.frame(household = rep(seq_len(n), each = TT), year = rep(years, n))
  N <- nrow(d); ai <- a[d$household]
  v <- rnorm(N); u <- rnorm(N); h <- rnorm(N); m <- rnorm(N)
  ar1 <- function(z) { o <- numeric(N); for (r in seq_len(N)) o[r] <- if (d$year[r] == years[1]) z[r] else 0.5 * o[r - 1] + sqrt(0.75) * z[r]; o }
  if (des$ar1) {
    # E': the covariates persistent within households and independent of a_i
    v <- ar1(v); u <- ar1(u); h <- ar1(h)
    d$income_k <- 50 + 12 * v
    d$educ_yrs <- (14 + round(2 * g))[d$household]
    s <- h
  } else {
    d$income_k <- 50 + 2 * ai + 12 * v
    d$educ_yrs <- (14 + round(0.3 * a + 2 * g))[d$household]
    s <- 0.3 * ai + h
  }
  d$debt_ratio <- pmin(pmax(0.3 + 0.1 * u, 0), 1)
  emp <- ifelse(s < -1.2, 1L, ifelse(s < -0.2, 2L, 3L))
  e <- if (des$ar1) 4 * ar1(m) else 4 * m
  d$savings_pct <- 6 + 0.08 * d$income_k - 5 * d$debt_ratio + 0.3 * d$educ_yrs + 1.5 * (emp == 2) + 3 * (emp == 3) +
    0.3 * (d$year - 2019) + ai + e
  d$employment <- factor(emp_levels[emp], levels = emp_levels)
  d$hh_weight <- w[d$household]
  if (!des$balanced) d <- d[runif(N) < 0.7, ]
  rownames(d) <- NULL
  d
}

# The reference: the same fits by panel_r_lib.R, the columns named by the
# package's keys ("_cons" for the intercept), with 95% intervals
ref_fit <- function(d, est, se, two, weighted) {
  d <- d[order(d$household, d$year), ]
  id <- d$household; y <- d$savings_pct; w <- if (weighted) d$hh_weight else NULL
  emp <- cbind(as.numeric(d$employment == "Part-time"), as.numeric(d$employment == "Full-time")); colnames(emp) <- c(key_pt, key_ft)
  present <- colSums(emp) > 0
  emp <- emp[, present, drop = FALSE]
  yrs <- sort(unique(d$year))
  TD <- if (two) { M <- sapply(yrs[-1], function(v) as.numeric(d$year == v)); colnames(M) <- paste0("time:", yrs[-1]); M } else NULL
  Xt <- cbind(`cov:income_k` = d$income_k, `cov:debt_ratio` = d$debt_ratio, emp, TD)
  XA <- cbind(`cov:income_k` = d$income_k, `cov:debt_ratio` = d$debt_ratio, `cov:educ_yrs` = d$educ_yrs, emp, TD, `_cons` = 1)
  tv <- colnames(Xt)
  q <- function(df) if (is.finite(df)) qt(0.975, df) else qnorm(0.975)
  out <- list(stats = c())
  if (est == "pooled") {
    f <- pr_pool(y, XA, id, w); V <- f$V[[se]]; df <- f$test[[se]][["df2"]]; out$stats <- c(model_test = f$test[[se]][["F"]])
  } else if (est == "fe") {
    f <- pr_fe(y, Xt, id, w); V <- f$V[[se]]; df <- f$test[[se]][["df2"]]
    out$stats <- c(model_test = f$test[[se]][["F"]], if (se == "model" && !weighted) c(F_f = f$F_f[["F"]]))
  } else if (est == "re") {
    f <- pr_re(y, XA, id); V <- f$V[[se]]; df <- Inf
    out$stats <- c(model_test = f$test[[se]][["chi2"]], lm = pr_bp(pr_pool(y, XA, id)$e, id, f$sigma_u)[["lm"]])
    if (se == "model") {
      fe <- pr_fe(y, Xt, id)
      out$stats <- c(out$stats, hausman = pr_hausman(fe$b, fe$V$model, f$b, f$V$model, fe$sigma_e, f$rmse, "sigmamore")[["chi2"]])
    } else out$stats <- c(out$stats, hausman = pr_hausman_robust(y, XA, id, tv)$chi2[["chi2"]])
  } else if (est == "cre") {
    f <- pr_cre(y, XA, id, tv); V <- f$V[[se]]; df <- Inf
    mn <- grep("^mean:", names(f$b), value = TRUE)
    out$stats <- c(model_test = pr_wald(f$b, V, setdiff(names(f$b), c("_cons", mn)))[["chi2"]], mundlak = f$mundlak[[se]][["chi2"]],
                   setNames(f$b[mn], mn))
  } else if (est == "be") {
    XB <- XA[, setdiff(colnames(XA), colnames(TD)), drop = FALSE]
    f <- pr_be(y, XB, id); V <- f$V$model; df <- f$n - f$K; out$stats <- c(model_test = f$test$model[["F"]])
  } else if (est == "fd") {
    per <- pr_period(id, d$year)
    XF <- cbind(`cov:income_k` = d$income_k, `cov:debt_ratio` = d$debt_ratio, emp)
    fdd <- pr_fd_data(y, XF, id, d$year, per, colnames(XF))
    if (two) {
      fy <- sort(unique(fdd$t))
      TDF <- sapply(fy, function(v) as.numeric(d$year == v)); colnames(TDF) <- paste0("time:", fy)
      fdd <- pr_fd_data(y, cbind(XF, TDF), id, d$year, per, colnames(XF), paste0("time:", fy[-1]))
    }
    colnames(fdd$X) <- sub("^D\\.", "", colnames(fdd$X))
    f <- pr_pool(fdd$y, fdd$X, fdd$id, if (weighted) d$hh_weight[fdd$keep] else NULL)
    V <- f$V[[se]]; df <- f$test[[se]][["df2"]]; out$stats <- c(model_test = f$test[[se]][["F"]])
  }
  b <- f$b; s <- sqrt(diag(V)[names(b)])
  out$lower <- b - q(df) * s; out$upper <- b + q(df) * s
  out
}

pkg_fit <- function(d, est, se, two, weighted) {
  tvonly <- est %in% c("fe", "fd")
  f <- panelreg_fit(d, "savings_pct", "household", "year", if (tvonly) c("income_k", "debt_ratio") else c("income_k", "debt_ratio", "educ_yrs"),
                    "employment", if (est == "cre") "re" else est, timeEffects = two, mundlak = est == "cre", hausman = est == "re",
                    seType = se, weights = if (weighted) "hh_weight" else NULL)
  tab <- rbind(f$coefs[, c("key", "lower", "upper", "omitted")], f$time_effects[, c("key", "lower", "upper", "omitted")])
  tab <- tab[!tab$omitted, ]
  st <- c(model_test = f$fit$test_stat)
  if (!is.null(f$tests$F_f)) st <- c(st, F_f = f$tests$F_f$stat)
  if (!is.null(f$tests$lm)) st <- c(st, lm = f$tests$lm$stat)
  if (!is.null(f$tests$hausman)) st <- c(st, hausman = f$tests$hausman$stat)
  if (!is.null(f$tests$mundlak)) st <- c(st, mundlak = f$tests$mundlak$stat, setNames(f$means$estimate[!f$means$omitted], f$means$key[!f$means$omitted]))
  list(lower = setNames(tab$lower, tab$key), upper = setNames(tab$upper, tab$key), stats = st)
}

rep_one <- function(r, des) {
  d <- draw(des)
  ind <- list(); sts <- list(); fails <- list()
  for (fit in fits_of[[des$design]]) {
    est <- sub("_.*$", "", fit); se <- sub("^.*_", "", fit)
    p <- tryCatch(pkg_fit(d, est, se, des$two, des$weighted), error = function(e) e)
    q <- tryCatch(ref_fit(d, est, se, des$two, des$weighted), error = function(e) e)
    if (inherits(p, "error") || inherits(q, "error")) {
      fails[[length(fails) + 1]] <- data.frame(k = des$k, rep = r, fit = fit,
                                               who = c(if (inherits(p, "error")) "package", if (inherits(q, "error")) "reference"),
                                               message = c(if (inherits(p, "error")) conditionMessage(p), if (inherits(q, "error")) conditionMessage(q)))
      next
    }
    tgt <- c(truth, if (des$two) setNames(if (est == "fd") rep(0, length(years) - 2) else 0.3 * (years[-1] - 2019),
                                         paste0("time:", if (est == "fd") years[-(1:2)] else years[-1])))
    terms <- intersect(names(tgt), names(q$lower))
    pkg_in <- p$lower[terms] <= tgt[terms] & tgt[terms] <= p$upper[terms]
    ref_in <- q$lower[terms] <= tgt[terms] & tgt[terms] <= q$upper[terms]
    ind[[length(ind) + 1]] <- data.frame(k = des$k, design = des$design, rep = r, fit = fit, term = terms,
                                         pkg = as.integer(pkg_in), ref = as.integer(ref_in))
    sn <- names(q$stats)
    sts[[length(sts) + 1]] <- data.frame(k = des$k, design = des$design, rep = r, fit = fit, stat = sn,
                                         pkg = unname(p$stats[sn]), ref = unname(q$stats[sn]))
  }
  list(indicators = do.call(rbind, ind), stats = do.call(rbind, sts),
       failures = if (length(fails)) do.call(rbind, fails) else data.frame(k = integer(0), rep = integer(0), fit = character(0), who = character(0), message = character(0)))
}

res <- list()
for (k in designs$k) {
  des <- designs[k, ]
  fun <- function(r) rep_one(r, des)
  seed_k <- (function(kk) { force(kk); function(r) 53561027 + 1000 * (kk - 1) + r })(k)
  res[[k]] <- mc_run(seq_len(R), fun, seed = seed_k, setup = setup,
                     export = c("des", "draw", "ref_fit", "pkg_fit", "rep_one", "fits_of", "truth", "years", "emp_levels", "key_pt", "key_ft"),
                     script = "Script 73")
  cat(sprintf("design %d (%s) done\n", k, des$design))
}
ind <- do.call(rbind, lapply(res, `[[`, "indicators"))
sts <- do.call(rbind, lapply(res, `[[`, "stats"))
fails <- do.call(rbind, lapply(res, `[[`, "failures"))

# The pass condition
ind_bad <- ind[ind$pkg != ind$ref, ]
rel <- abs(sts$pkg - sts$ref) / pmax(abs(sts$ref), 1e-300)
stat_ok <- (rel <= 1e-6) | (abs(sts$ref) < 1e-6 & abs(sts$pkg - sts$ref) <= 1e-8)
stat_ok[is.na(stat_ok)] <- FALSE
fkey <- function(x) paste(x$k, x$rep, x$fit)
fail_asym <- if (nrow(fails)) {
  fp <- fkey(fails[fails$who == "package", ]); fr <- fkey(fails[fails$who == "reference", ])
  c(setdiff(fp, fr), setdiff(fr, fp))
} else character(0)

# The summary
summ <- aggregate(cbind(pkg, ref) ~ k + design + fit + term, data = ind, FUN = mean)
names(summ)[5:6] <- c("pkg_coverage", "ref_coverage")
summ <- summ[order(summ$k, summ$fit, summ$term), ]

write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(outdir, "73_coverage_mc_panel_indicators.csv"))
write_csv_lf(sts, file.path(outdir, "73_coverage_mc_panel_stats.csv"))
write_csv_lf(summ, file.path(outdir, "73_coverage_mc_panel_summary.csv"))
write_csv_lf(fails, file.path(outdir, "73_coverage_mc_panel_failures.csv"))

cat(sprintf("\n%d replications per design: %d indicators (%d disagree), %d statistics (%d outside the rule), %d failed fits (%d in one implementation only)\n",
            R, nrow(ind), nrow(ind_bad), nrow(sts), sum(!stat_ok), nrow(fails), length(fail_asym)))
cat(sprintf("largest relative difference of a statistic: %.2e\n", max(rel)))
cat("\ndesign E (AR(1) errors), coverage of income_k and debt_ratio by fit:\n")
print(summ[summ$design == "E" & summ$term %in% c("cov:income_k", "cov:debt_ratio"), ], row.names = FALSE)
cat("\ncoverage range by design and fit:\n")
print(aggregate(pkg_coverage ~ design + fit, data = summ, FUN = function(x) round(c(min = min(x), max = max(x)), 3)), row.names = FALSE)
validation_lib_check("Script 73")
cat(sprintf("wall time %.1f s; wrote 4 files in %s\n", as.numeric(Sys.time() - t_start, units = "secs"), outdir))
if (nrow(ind_bad) > 0 || any(!stat_ok) || length(fail_asym) > 0) stop("Script 73: the package and the reference disagree (above)")
