# 65_r_interval_reference.R
#
# The R references for the interval regression analysis (TOBIT_SPEC.md,
# Section 4, "Interval regression: scripts 62 to 67", "The reference grid"):
# the bands of sim_tobit (contrib_lo, contrib_hi) and sim_interval's mixed and
# current-status outcomes (script 62), by the hand-written likelihood of
# validation/limreg_r_lib.R. Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/65_r_interval_reference.R
#
# Reads   validation/data/sim_tobit.dta (always the committed copy) and
#         validation/data/sim_interval.dta (script 62), the latter from the
#         folder named by RAIDERMETRICS_REF_DIR when it is set
# Writes  <refdir>/r_limreg_interval_<data>_<case>.rds (12 files), <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/65_r_interval_crosscheck.csv (LF
#         line endings): the reported cross-checks, <outdir> the same folder
#         when RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The cases are script 64's: data band and mix, each oim, robust, cluster,
# pw_robust, pw_cluster; data cs, oim and robust. The fit: lim_fit() (Newton
# from the midpoint start, to g'H^-1 g < 1e-24; the standardized gradient
# asserted below 1e-9). The variances by lim_vcov(). With W the sum of the
# weights (n without weights):
#   ll_0      the intercept-only model, fitted the same way;
#   the test  LR = 2 (ll - ll_0) under model-based SEs without weights, else
#             the Wald test of the slopes x1, x2, 2.f1, 3.f1 with the case's
#             V; 4 df;
#   AIC, BIC  -2 ll + 2 p and -2 ll + p ln N, p = k + 1, unweighted only;
#   scale     sigma = exp(ln sigma), se sigma se(ln sigma), CI exp() of ln
#             sigma's;
#   summary   the Bound Summary: the rows exact, interval, no_lower,
#             no_upper, and their weighted shares;
#   margins   lim_margins(): stat xb, ystar, e, pr, type ame, mem, avg, at
#             the limits of I1-D11: two (0, 15) for every data, and for the
#             bands also lower (0, none) and upper (none, 15).
# CIs: estimate +- qnorm(0.975) se. Cross-checks reported, not references:
# survival::survreg(Surv(lo, hi, type = "interval2"), dist = "gaussian") at
# rel.tolerance = 1e-12: its b and log(scale), its model-based SEs, and,
# for the record (TOBIT_SPEC.md, Section 10), its robust SEs x n/(n - 1),
# which are wrong for interval-censored rows.
#
# Each rds is list(data, case, N, N_clust, sum_w, coef (data.frame term, b,
# se, z, pvalue, ll, ul), V, scale (named: b, se, ll, ul), fit (named
# numeric), summary (named numeric), margins (list <lim>_<stat>_<type> =
# list(est = data.frame term, b, se; V; at)), convergence, versions). Term
# names as Stata's: _cons, x1, x2, 2.f1, 3.f1, lnsigma.

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 65", c("haven", "lpSolve"))
suppressPackageStartupMessages(library(survival))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
cases <- list(band = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"),
              mix = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"),
              cs = c("oim", "robust"))
targets <- unlist(lapply(names(cases), function(m) file.path(refdir, paste0("r_limreg_interval_", m, "_", cases[[m]], ".rds"))))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))

zq <- qnorm(0.975)
slopes <- c("x1", "x2", "2.f1", "3.f1")
est_tab <- function(term, b, se) data.frame(term = term, b = unname(b), se = unname(se), z = unname(b / se),
                                            pvalue = unname(2 * pnorm(-abs(b / se))), ll = unname(b - zq * se), ul = unname(b + zq * se))
xc <- list()
add_xc <- function(data, case, item, value) xc[[length(xc) + 1]] <<- data.frame(data = data, case = case, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
lims <- list(two = c(0, 15), lower = c(0, Inf), upper = c(-Inf, 15))

for (dn in names(cases)) {
  if (dn == "band") {
    d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_tobit.dta")))
    d$lo <- d$contrib_lo; d$hi <- d$contrib_hi
  } else {
    d <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_interval.dta"))))
    d$lo <- d[[paste0(dn, "_lo")]]; d$hi <- d[[paste0(dn, "_hi")]]
  }
  lm_names <- if (dn == "band") names(lims) else "two"
  ds <- lim_design(d, c("x1", "x2"), "f1")
  stopifnot(length(ds$omitted) == 0)
  X <- ds$X; n <- nrow(X); k <- ncol(X)
  for (cs in cases[[dn]]) {
    w <- if (grepl("pw_", cs)) d$w else rep(1, n)
    se_type <- if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
    rows <- lim_rows(NULL, "interval", lo = d$lo, hi = d$hi, w = w)
    f <- lim_fit(X, rows)
    f0 <- lim_fit(X[, "_cons", drop = FALSE], rows)
    stopifnot(f$converged, f0$converged, f$sg < 1e-9)
    V <- lim_vcov(f, se_type, d$cluster_id)
    G <- if (se_type == "cluster") length(unique(d$cluster_id)) else NA_integer_
    th <- f$th; se <- sqrt(diag(V)); W <- sum(w)
    names(th)[k + 1] <- "lnsigma"
    dimnames(V) <- list(names(th), names(th))
    ll <- f$ll; ll0 <- f0$ll
    unweighted <- !grepl("pw_", cs)
    tst <- if (se_type == "oim" && unweighted) 2 * (ll - ll0) else drop(t(th[slopes]) %*% solve(V[slopes, slopes], th[slopes]))
    fitv <- c(N = n, N_clust = G, sum_w = W, ll = ll, ll_0 = ll0, test_chi2 = tst, test_df = 4, test_p = pchisq(tst, 4, lower.tail = FALSE))
    if (unweighted) fitv <- c(fitv, aic = -2 * ll + 2 * (k + 1), bic = -2 * ll + (k + 1) * log(n), ic_df = k + 1)
    sl <- se[["lnsigma"]]
    scale <- c(b = exp(th[["lnsigma"]]), se = exp(th[["lnsigma"]]) * sl, ll = exp(th[["lnsigma"]] - zq * sl), ul = exp(th[["lnsigma"]] + zq * sl))
    g <- ifelse(rows$l == rows$u, 1, ifelse(is.finite(rows$l) & is.finite(rows$u), 2, ifelse(is.finite(rows$u), 3, 4)))
    gn <- c("exact", "interval", "no_lower", "no_upper")
    summ <- c(setNames(vapply(1:4, function(j) sum(g == j), numeric(1)), paste0(gn, "_n")),
              setNames(vapply(1:4, function(j) sum(w[g == j]) / W, numeric(1)), paste0(gn, "_wshare")))
    margins <- list()
    for (lmn in lm_names) for (st in c("xb", "ystar", "e", "pr")) for (ty in c("ame", "mem", "avg")) {
      a <- lims[[lmn]][1]; b <- lims[[lmn]][2]
      m <- lim_margins(th, V, X, rep(a, n), rep(b, n), w, st, ty, cont = c("x1", "x2"), facs = list(c("2.f1", "3.f1")))
      margins[[paste0(lmn, "_", st, "_", ty)]] <- list(est = data.frame(term = names(m$est), b = unname(m$est), se = unname(m$se)), V = m$V,
                                                       at = if (ty == "mem") c(x1 = m$at[["x1"]], x2 = m$at[["x2"]], `1.f1` = 1 - m$at[["2.f1"]] - m$at[["3.f1"]],
                                                                               `2.f1` = m$at[["2.f1"]], `3.f1` = m$at[["3.f1"]]) else NULL)
    }
    out <- list(data = dn, case = cs, N = n, N_clust = G, sum_w = W, coef = est_tab(names(th), th, se), V = V, scale = scale, fit = fitv,
                summary = summ, margins = margins,
                convergence = c(newton_steps = f$steps, gHg = f$gHg, standardized_gradient = f$sg, ll0_standardized_gradient = f0$sg),
                versions = c(R = R.version.string))
    assign(paste0("ref_", dn, "_", cs), out)
    cat(sprintf("%-5s %-11s N %4d  ll %.10f  ll0 %.10f  test %.6f  sigma %.8f  steps %d  sg %.2e\n", dn, cs, n, ll, ll0, tst,
                scale[["b"]], f$steps, f$sg))
    # cross-checks (reported)
    if (se_type != "cluster") {
      lo <- d$lo; hi <- d$hi
      dd <- data.frame(lo = lo, hi = hi, x1 = d$x1, x2 = d$x2, f1 = factor(d$f1), w = w)
      sv <- survreg(Surv(lo, hi, type = "interval2") ~ x1 + x2 + f1, data = dd, dist = "gaussian", weights = w,
                    robust = se_type == "robust", control = survreg.control(rel.tolerance = 1e-12, iter.max = 100))
      nm <- c("(Intercept)", "x1", "x2", "f12", "f13")
      add_xc(dn, cs, "survreg: max rel diff of b", rel(coef(sv)[nm], th[1:k]))
      add_xc(dn, cs, "survreg: rel diff of log(scale)", rel(log(sv$scale), th[["lnsigma"]]))
      vs <- vcov(sv) * (if (se_type == "robust") n / (n - 1) else 1)
      add_xc(dn, cs, paste0("survreg: max rel diff of SEs (", if (se_type == "robust") "robust x n/(n - 1); wrong for interval rows" else "model-based", ")"),
             rel(sqrt(diag(vs)), se))
    }
  }
}

validation_lib_check("Script 65")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (dn in names(cases)) for (cs in cases[[dn]])
  saveRDS(get(paste0("ref_", dn, "_", cs)), file.path(refdir, paste0("r_limreg_interval_", dn, "_", cs, ".rds")))
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(xcd, file.path(outdir, "65_r_interval_crosscheck.csv"))
cat("\nreported cross-checks:\n")
print(xcd, row.names = FALSE, digits = 3)
cat("Wrote", length(targets), "reference files in", refdir, "and", file.path(outdir, "65_r_interval_crosscheck.csv"), "\n")
