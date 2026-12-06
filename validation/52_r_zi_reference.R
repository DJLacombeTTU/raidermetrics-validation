# 52_r_zi_reference.R
#
# The R references for the zero-inflated count models (COUNT_SPEC.md,
# Section 9, Z1, "The validation pipeline", the grid): ZIP and ZINB on
# sim_count's late_payments_zi, the eleven cases of script 51, by the
# hand-written likelihood of validation/zi_r_lib.R (not pscl::zeroinfl, a
# reported comparison only; COUNT_SPEC.md, Section 9, Z0 a). Run from the
# repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/52_r_zi_reference.R
#
# Reads   validation/data/sim_count.dta
# Writes  <refdir>/r_zi_<model>_<case>.rds (22 files), <refdir> the folder
#         named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/52_r_zi_crosscheck.csv (LF line
#         endings), the reported cross-checks, <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The fit: zi_fit() (both starts, Newton to g'I^-1 g < 1e-24, the
# standardized gradient asserted below 1e-9). With W = the sum of the weights
# (n without weights):
#   ll_0      the count equation's constant only and the same inflation
#             equation, by zi_fit(); when it does not converge, or reaches
#             pi -> 0, the constant-only fit without inflation (its supremum);
#             otherwise the larger of the two (script 51's rule); ll_0_source
#             1 or 2;
#   the test  LR 2 (ll - ll_0) under model-based SEs, else the Wald test of
#             the count equation's slopes with the case's V;
#   r2        McFadden's 1 - ll/ll_0;
#   AIC, BIC  -2 ll + 2 p and -2 ll + p ln N, p every parameter, unweighted;
#             the same for the fit without inflation (p = k, + 1 for NB2);
#   lr_zi     2 (ll - ll_plain), with its chi-bar-squared(01) p for
#             icons_oim; lr_zinb_zip for ZINB's unweighted oim cases;
#   zeros     the observed share of y = 0, the average Pr(y = 0) without
#             inflation and with it;
#   alpha     exp(ln alpha), SE alpha se(ln alpha), CI exp() of ln alpha's;
#   IRRs      the count equation: exp(b), exp(b) se, z and p of b, CI exp();
#   margins   zi_margins(): AMEs, MEMs (both designs at their weighted means,
#             each row's exposure kept and averaged) and predictive margins on
#             E(y) = (1 - pi) mu, with analytic Jacobians and V = J V J';
#   prk       K by freq_cap(), the observed shares, zi_prk() with SEs;
#   pibar     zi_pibar(), the average pi and its SE.
# CIs: estimate +- qnorm(0.975) se. Cross-check reported, not a reference:
# the analytic Jacobians against numDeriv's (Richardson).
#
# Each rds is list(model, case, N, N_clust, sum_w, coef (data.frame term, b,
# se, z, pvalue, ll, ul), V, fit (named numeric), irr, ame, mem, pm (each
# list(est = data.frame term, b, se, z, pvalue, ll, ul; V; at for mem)), prk
# (data.frame term, observed, b, se), K, pibar (b, se), convergence,
# versions). Term names as script 51's: the count equation's plain (x1, x2,
# 2.f1, 3.f1, _cons), the inflation equation's inflate:<term>, lnalpha.

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
validation_lib_use("Script 52", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "prb_oim", "prb_robust", "icons_oim", "offset_oim",
           "same_oim", "infonly_oim")
models <- c("zip", "zinb")
targets <- file.path(refdir, paste0("r_zi_", rep(models, each = length(cases)), "_", cases, ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))

d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_count.dta")))
y <- d$late_payments_zi
n <- nrow(d)
zq <- qnorm(0.975)
est_tab <- function(term, b, se) data.frame(term = term, b = unname(b), se = unname(se), z = unname(b / se),
                                            pvalue = unname(2 * pnorm(-abs(b / se))), ll = unname(b - zq * se), ul = unname(b + zq * se))
xc <- list()
add_xc <- function(model, case, item, value) xc[[length(xc) + 1]] <<- data.frame(model = model, case = case, item = item, value = value)

ll_zip <- list()
for (model in models) for (cs in cases) {
  w <- if (startsWith(cs, "pw_")) d$w else rep(1, n)
  off <- log(d$months_observed)
  se_type <- if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
  link <- if (startsWith(cs, "prb_")) "probit" else "logit"
  xcov <- if (cs == "infonly_oim") "x1" else c("x1", "x2")
  zcov <- switch(cs, icons_oim = character(0), same_oim = c("x1", "x2"), "x2")
  zfac <- if (cs == "icons_oim") character(0) else "f1"
  X <- zi_design(d, xcov, "f1")$X
  Z <- zi_design(d, zcov, zfac)$X
  sp <- zi_spec(y, X, Z, off, w, model, link)
  f <- zi_fit(sp)
  stopifnot(f$status == "converged", !zi_boundary(f, sp))
  V <- zi_vcov(f, se_type, d$cluster_id)
  G <- if (se_type == "cluster") length(unique(d$cluster_id)) else NA_integer_
  th <- f$theta
  se <- sqrt(diag(V))
  W <- sum(w)
  ll <- f$ll
  # ll_0
  sp0 <- zi_spec(y, X[, "_cons", drop = FALSE], Z, off, w, model, link)
  f0 <- tryCatch(zi_fit(sp0), error = function(e) NULL)
  pl0 <- zi_plain(sp0)$ll
  if (!is.null(f0) && f0$status == "converged" && !zi_boundary(f0, sp0) && f0$ll >= pl0) { ll0 <- f0$ll; src <- 1 } else { ll0 <- pl0; src <- 2 }
  slopes <- setdiff(colnames(X), "_cons")
  if (se_type == "oim") tst <- 2 * (ll - ll0) else tst <- drop(t(th[slopes]) %*% solve(V[slopes, slopes], th[slopes]))
  fitv <- c(N = n, N_clust = G, sum_w = W, ll = ll, ll_0 = ll0, ll_0_source = src, r2_mcfadden = 1 - ll / ll0,
            test_chi2 = tst, test_df = length(slopes), test_p = pchisq(tst, length(slopes), lower.tail = FALSE))
  p <- length(th)
  pl <- f$plain
  if (!startsWith(cs, "pw_"))
    fitv <- c(fitv, aic = -2 * ll + 2 * p, bic = -2 * ll + p * log(n), ic_df = p,
              aic_plain = -2 * pl$ll + 2 * pl$n_params, bic_plain = -2 * pl$ll + pl$n_params * log(n))
  lrz <- 2 * (ll - pl$ll)
  fitv <- c(fitv, ll_plain = pl$ll, lr_zi = lrz)
  if (cs == "icons_oim") fitv <- c(fitv, lr_zi_p = pchisq(max(lrz, 0), 1, lower.tail = FALSE) / 2)
  if (model == "zip" && se_type == "oim" && !startsWith(cs, "pw_")) ll_zip[[cs]] <- ll
  if (model == "zinb") {
    sla <- se[["lnalpha"]]; al <- exp(th[["lnalpha"]])
    fitv <- c(fitv, alpha_est = al, alpha_se = al * sla, alpha_lb = exp(th[["lnalpha"]] - zq * sla), alpha_ub = exp(th[["lnalpha"]] + zq * sla))
    if (se_type == "oim" && !startsWith(cs, "pw_")) {
      lra <- 2 * (ll - ll_zip[[cs]])
      fitv <- c(fitv, lr_zinb_zip = lra, lr_zinb_zip_p = pchisq(max(lra, 0), 1, lower.tail = FALSE) / 2)
    }
  }
  fitv <- c(fitv, zeros_obs = sum(w * (y == 0)) / W, zeros_plain = sum(w * pl$p0) / W)
  k <- ncol(X)
  bc <- th[1:k]; sc <- se[1:k]
  irr <- data.frame(term = names(bc), b = exp(bc), se = exp(bc) * sc, z = bc / sc, pvalue = 2 * pnorm(-abs(bc / sc)),
                    ll = exp(bc - zq * sc), ul = exp(bc + zq * sc))
  # margins
  covs <- unique(c(xcov, zcov))
  mg <- zi_margins(th, sp, covs, "f1", list(f1 = 1:3))
  mtab <- function(m) {
    VM <- m$J %*% V %*% t(m$J); dimnames(VM) <- list(names(m$est), names(m$est))
    list(est = est_tab(names(m$est), m$est, sqrt(diag(VM))), V = VM)
  }
  ame <- mtab(mg$ame); mem <- mtab(mg$mem); mem$at <- mg$mem$at; pm <- mtab(mg$pm)
  K <- freq_cap(y, w)
  pk <- zi_prk(th, sp, K)
  obs <- c(vapply(0:(K - 1), function(kk) sum(w * (y == kk)) / W, 0), sum(w * (y >= K)) / W)
  prk <- data.frame(term = names(pk$est), observed = obs, b = unname(pk$est), se = sqrt(rowSums((pk$J %*% V) * pk$J)))
  fitv <- c(fitv, zeros_zi = prk$b[1])
  pb <- zi_pibar(th, sp)
  pibar <- c(b = pb$est, se = sqrt(drop(t(pb$J) %*% V %*% pb$J)))
  # cross-check: the analytic Jacobians against numDeriv
  Jn <- numDeriv::jacobian(function(t) { z <- zi_margins(t, sp, covs, "f1", list(f1 = 1:3)); c(z$ame$est, z$mem$est, z$pm$est) }, th)
  Ja <- rbind(mg$ame$J, mg$mem$J, mg$pm$J)
  add_xc(model, cs, "margins: analytic Jacobian against numDeriv, max abs diff / max abs", max(abs(Jn - Ja)) / max(abs(Ja)))
  Jp <- numDeriv::jacobian(function(t) zi_prk(t, sp, K)$est, th)
  add_xc(model, cs, "prk: analytic Jacobian against numDeriv, max abs diff / max abs", max(abs(Jp - pk$J)) / max(abs(pk$J)))
  out <- list(model = model, case = cs, N = n, N_clust = G, sum_w = W, coef = est_tab(names(th), th, se), V = V, fit = fitv,
              irr = irr, ame = ame, mem = mem, pm = pm, prk = prk, K = K, pibar = pibar,
              convergence = list(newton_steps = f$steps, gIg = f$gIg, standardized_gradient = f$sg, start = f$start,
                                 ll_A = f$ll_A, ll_B = f$ll_B, starts_differ = f$starts_differ),
              versions = c(R = R.version.string, numDeriv = as.character(packageVersion("numDeriv"))))
  assign(paste0("ref_", model, "_", cs), out)
  cat(sprintf("%-5s %-12s ll %.12f  ll0 %.12f (%d)  test %.6f  lr_zi %.6f  K %d  start %s%s  steps %d  sg %.2e\n", model, cs, ll, ll0, src,
              tst, lrz, K, f$start, if (f$starts_differ) " (starts differ)" else "", f$steps, f$sg))
}

validation_lib_check("Script 52")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (model in models) for (cs in cases)
  saveRDS(get(paste0("ref_", model, "_", cs)), file.path(refdir, paste0("r_zi_", model, "_", cs, ".rds")))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(xcd, file.path(outdir, "52_r_zi_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) for (md in models) {
  v <- xcd$value[xcd$item == it & xcd$model == md]
  if (length(v)) cat(sprintf("  %-5s %-70s %.3e\n", md, it, max(v)))
}
cat("Wrote", length(targets), "reference files in", refdir, "and", file.path(outdir, "52_r_zi_crosscheck.csv"), "\n")
