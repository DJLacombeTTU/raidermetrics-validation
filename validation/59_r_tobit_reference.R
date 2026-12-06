# 59_r_tobit_reference.R
#
# The R references for the Tobit and truncated regression analyses
# (TOBIT_SPEC.md, Section 4, "The reference grid"): Tobit on sim_tobit and
# truncated regression on sim_truncated, seven cases each, by the
# hand-written likelihood of validation/limreg_r_lib.R. Run from the
# repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/59_r_tobit_reference.R
#
# Reads   validation/data/sim_tobit.dta and sim_truncated.dta (script 56), or
#         those in the folder named by RAIDERMETRICS_REF_DIR when it is set
# Writes  <refdir>/r_limreg_<model>_<case>.rds (14 files), <refdir> the folder
#         named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/59_r_tobit_crosscheck.csv (LF line
#         endings): the reported cross-checks, <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The cases are script 58's. The fit: lim_fit() (Newton with the analytic
# information from OLS, to g'H^-1 g < 1e-24; the standardized gradient
# asserted below 1e-9). The variances by lim_vcov(): model-based H^-1 (the
# joint observed information of b and ln sigma), robust n/(n - 1) H^-1 S'S
# H^-1, clustered G/(G - 1) H^-1 (sum_g S_g S_g') H^-1. With W the sum of the
# weights (n without weights):
#   ll_0      the intercept-only model, fitted the same way;
#   the test  LR = 2 (ll - ll_0) under model-based SEs without weights, else
#             the Wald test of the slopes x1, x2, 2.f1, 3.f1 with the case's
#             V; 4 df;
#   AIC, BIC  -2 ll + 2 p and -2 ll + p ln N, p = k + 1, unweighted only;
#   scale     sigma = exp(ln sigma), se sigma se(ln sigma), CI exp() of ln
#             sigma's;
#   summary   Tobit: the rows at or below the lower limit, between, at or above
#             the upper limit, and their weighted shares; truncated: N, mean,
#             SD (n - 1), minimum, maximum;
#   margins   lim_margins(): stat xb, ystar, e, pr (truncated xb, e, pr), type
#             ame, mem, avg, the limits the case's own, analytic Jacobians,
#             delta-method V.
# CIs: estimate +- qnorm(0.975) se. Cross-checks reported, not references:
# survival::survreg with AER::tobit's Surv() construction (the two-limit and
# one-limit Tobit cases, model-based, and robust = TRUE x n/(n - 1)); censReg
# (the model-based Tobit cases); the truncreg package (lower_oim).
#
# Each rds is list(model, case, N, N_clust, sum_w, limits, coef (data.frame
# term, b, se, z, pvalue, ll, ul), V, scale (named: b, se, ll, ul), fit
# (named numeric), summary (named numeric), margins (list <stat>_<type> =
# list(est = data.frame term, b, se; V; at)), convergence, versions). Term
# names as Stata's: _cons, x1, x2, 2.f1, 3.f1, lnsigma.

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 59", c("haven", "censReg", "truncreg", "maxLik"))
suppressPackageStartupMessages({ library(survival); library(censReg); library(truncreg) })

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
cases <- list(tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
              truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster", "two_oim", "two_robust"))
targets <- unlist(lapply(names(cases), function(m) file.path(refdir, paste0("r_limreg_", m, "_", cases[[m]], ".rds"))))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))

zq <- qnorm(0.975)
slopes <- c("x1", "x2", "2.f1", "3.f1")
est_tab <- function(term, b, se) data.frame(term = term, b = unname(b), se = unname(se), z = unname(b / se),
                                            pvalue = unname(2 * pnorm(-abs(b / se))), ll = unname(b - zq * se), ul = unname(b + zq * se))
xc <- list()
add_xc <- function(model, case, item, value) xc[[length(xc) + 1]] <<- data.frame(model = model, case = case, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

for (model in names(cases)) {
  d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, if (model == "tobit") "sim_tobit.dta" else "sim_truncated.dta"))))
  d0$y <- if (model == "tobit") d0$contrib_pct else d0$assets_k
  stats <- if (model == "tobit") c("xb", "ystar", "e", "pr") else c("xb", "e", "pr")
  for (cs in cases[[model]]) {
    d <- d0
    if (model == "tobit") {
      L <- if (startsWith(cs, "two") || startsWith(cs, "lower")) 0 else NA
      U <- if (startsWith(cs, "two") || startsWith(cs, "upper")) 15 else NA
    } else {
      L <- 250; U <- NA
      if (startsWith(cs, "two")) { U <- 700; d <- d[d$y < 700, ] }
    }
    ds <- lim_design(d, c("x1", "x2"), "f1")
    stopifnot(length(ds$omitted) == 0)
    X <- ds$X; n <- nrow(X)
    w <- if (grepl("_pw_", cs)) d$w else rep(1, n)
    se_type <- if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
    rows <- lim_rows(d$y, model, L, U, w)
    f <- lim_fit(X, rows)
    f0 <- lim_fit(X[, "_cons", drop = FALSE], rows)
    stopifnot(f$converged, f0$converged)
    V <- lim_vcov(f, se_type, d$cluster_id)
    G <- if (se_type == "cluster") length(unique(d$cluster_id)) else NA_integer_
    th <- f$th; k <- ncol(X); se <- sqrt(diag(V)); W <- sum(w)
    names(th)[k + 1] <- "lnsigma"
    dimnames(V) <- list(names(th), names(th))
    ll <- f$ll; ll0 <- f0$ll
    tst <- if (se_type == "oim" && !grepl("_pw_", cs)) 2 * (ll - ll0) else drop(t(th[slopes]) %*% solve(V[slopes, slopes], th[slopes]))
    fitv <- c(N = n, N_clust = G, sum_w = W, ll = ll, ll_0 = ll0, test_chi2 = tst, test_df = 4, test_p = pchisq(tst, 4, lower.tail = FALSE))
    if (!grepl("_pw_", cs)) fitv <- c(fitv, aic = -2 * ll + 2 * (k + 1), bic = -2 * ll + (k + 1) * log(n), ic_df = k + 1)
    sl <- se[["lnsigma"]]
    scale <- c(b = exp(th[["lnsigma"]]), se = exp(th[["lnsigma"]]) * sl, ll = exp(th[["lnsigma"]] - zq * sl), ul = exp(th[["lnsigma"]] + zq * sl))
    if (model == "tobit") {
      g <- ifelse(!is.na(L) & d$y <= L, 1, ifelse(!is.na(U) & d$y >= U, 3, 2))
      summ <- c(left_n = sum(g == 1), uncensored_n = sum(g == 2), right_n = sum(g == 3),
                left_wshare = sum(w[g == 1]) / W, uncensored_wshare = sum(w[g == 2]) / W, right_wshare = sum(w[g == 3]) / W)
    } else summ <- c(N = n, mean = mean(d$y), sd = sd(d$y), min = min(d$y), max = max(d$y))
    a <- if (is.na(L)) -Inf else L; b <- if (is.na(U)) Inf else U
    margins <- list()
    for (st in stats) for (ty in c("ame", "mem", "avg")) {
      m <- lim_margins(th, V, X, rep(a, n), rep(b, n), w, st, ty, cont = c("x1", "x2"), facs = list(c("2.f1", "3.f1")))
      margins[[paste0(st, "_", ty)]] <- list(est = data.frame(term = names(m$est), b = unname(m$est), se = unname(m$se)), V = m$V,
                                             at = if (ty == "mem") c(x1 = m$at[["x1"]], x2 = m$at[["x2"]], `1.f1` = 1 - m$at[["2.f1"]] - m$at[["3.f1"]],
                                                                     `2.f1` = m$at[["2.f1"]], `3.f1` = m$at[["3.f1"]]) else NULL)
    }
    out <- list(model = model, case = cs, N = n, N_clust = G, sum_w = W, limits = c(lower = L, upper = U),
                coef = est_tab(names(th), th, se), V = V, scale = scale, fit = fitv, summary = summ, margins = margins,
                convergence = c(newton_steps = f$steps, gHg = f$gHg, standardized_gradient = f$sg, ll0_standardized_gradient = f0$sg),
                versions = c(R = R.version.string))
    assign(paste0("ref_", model, "_", cs), out)
    cat(sprintf("%-9s %-17s N %4d  ll %.10f  ll0 %.10f  test %.6f  sigma %.8f  steps %d  sg %.2e\n", model, cs, n, ll, ll0, tst,
                scale[["b"]], f$steps, f$sg))
    # cross-checks (reported)
    if (model == "tobit") {
      lo <- ifelse(rows$l == -Inf, NA, rows$l); hi <- ifelse(rows$u == Inf, NA, rows$u)
      dd <- data.frame(lo = lo, hi = hi, x1 = d$x1, x2 = d$x2, f1 = factor(d$f1), w = w, cl = d$cluster_id)
      nm <- c("(Intercept)", "x1", "x2", "f12", "f13")
      if (se_type != "cluster") {
        sv <- survreg(Surv(lo, hi, type = "interval2") ~ x1 + x2 + f1, data = dd, dist = "gaussian", weights = w,
                      robust = se_type == "robust", control = survreg.control(rel.tolerance = 1e-12, iter.max = 100))
        add_xc(model, cs, "survreg: max rel diff of b", rel(coef(sv)[nm], th[1:k]))
        add_xc(model, cs, "survreg: rel diff of log(scale)", rel(log(sv$scale), th[["lnsigma"]]))
        vs <- vcov(sv) * (if (se_type == "robust") n / (n - 1) else 1)
        add_xc(model, cs, "survreg: max rel diff of SEs (robust x n/(n - 1))", rel(sqrt(diag(vs)), se))
      }
      if (se_type == "oim") {
        cr <- censReg(y ~ x1 + x2 + factor(f1), left = if (is.na(L)) -Inf else L, right = if (is.na(U)) Inf else U, data = d)
        add_xc(model, cs, "censReg: max rel diff of b and logSigma", rel(coef(cr), th))
      }
    } else if (cs == "lower_oim") {
      tp <- truncreg(y ~ x1 + x2 + factor(f1), data = d, point = 250, direction = "left")
      add_xc(model, cs, "truncreg package: max rel diff of b", rel(coef(tp)[1:k], th[1:k]))
      add_xc(model, cs, "truncreg package: rel diff of sigma", rel(coef(tp)[["sigma"]], exp(th[["lnsigma"]])))
    }
  }
}

validation_lib_check("Script 59")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (model in names(cases)) for (cs in cases[[model]])
  saveRDS(get(paste0("ref_", model, "_", cs)), file.path(refdir, paste0("r_limreg_", model, "_", cs, ".rds")))
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(xcd, file.path(outdir, "59_r_tobit_crosscheck.csv"))
cat("\nreported cross-checks:\n")
print(xcd, row.names = FALSE, digits = 3)
cat("Wrote", length(targets), "reference files in", refdir, "and", file.path(outdir, "59_r_tobit_crosscheck.csv"), "\n")
