# 47_r_count_reference.R
#
# The R references for the count regression analyses (COUNT_SPEC.md,
# Section 4, "The reference grid"): Poisson and NB2 on sim_count, seven cases
# each (model-based, robust, clustered, weighted robust, weighted clustered,
# model-based without the exposure, model-based with the offset ln(months)),
# by the hand-written likelihoods of validation/count_r_lib.R, not glm.nb
# (COUNT_SPEC.md, Section 4, "Notes on references"). Run from the repository
# root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/47_r_count_reference.R
#
# Reads   validation/data/sim_count.dta (script 44)
# Writes  <refdir>/r_countreg_<model>_<case>.rds (14 files), <refdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/47_r_count_crosscheck.csv (LF
#         line endings): the reported cross-checks, <outdir> the same folder
#         when RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The fit: cnt_fit() (Newton with the analytic information from the Poisson
# maximizer, to g'H^-1 g < 1e-24, the standardized gradient asserted below
# 1e-9). The variances by cnt_vcov(): model-based H^-1 (the joint observed
# information of b and ln alpha for NB2), robust n/(n - 1) H^-1 S'S H^-1,
# clustered G/(G - 1) H^-1 (sum_g S_g S_g') H^-1. With W = sum of the
# weights (n without weights):
#   ll_0       the intercept-only model, fitted the same way;
#   the test   LR = 2 (ll - ll_0) under model-based SEs, else the Wald test of
#              the slopes x1, x2, 2.f1, 3.f1 with the case's V; 4 df;
#   r2         McFadden's 1 - ll/ll_0;
#   AIC, BIC   -2 ll + 2 p and -2 ll + p ln N, p = k (+ 1 for ln alpha),
#              unweighted only;
#   gof        Poisson, unweighted: the deviance 2 sum {y ln(y/mu) - (y - mu)}
#              and Pearson sum (y - mu)^2/mu on N - k df;
#   alpha      exp(ln alpha), SE alpha se(ln alpha), CI exp() of ln alpha's;
#   LR alpha   NB2 model-based unweighted: 2 (ll_nb2 - ll_poisson), boundary
#              p = pchisq(LR, 1, upper)/2;
#   IRRs       exp(b), exp(b) se, z and p of b, CI exp() of b's;
#   AMEs       mu = exp(x'b + offset); for a covariate b_j sum w mu / W, for
#              a level the average change from the reference level; Jacobians
#              analytic; the b block of V;
#   MEMs       the covariates and the factor indicators at their (weighted)
#              means, each row's exposure kept and averaged (COUNT_SPEC.md,
#              CD10): b_j exp(xbar'b) ebar, ebar = sum w exp(offset) / W;
#   pm         sum w exp(x_i(l)'b + offset_i) / W for each level l;
#   prk        K by freq_cap() (weighted shares), the observed shares, the
#              average Pr(y = k), k < K, and Pr(y >= K) = 1 - sum_{k<K}, with
#              delta-method SEs from the analytic derivatives of ln Pr(y = k)
#              (the score of a row with y = k).
# CIs: estimate +- qnorm(0.975) se. Cross-checks reported, not references:
# sandwich() x n/(n - 1) and vcovCL() at their defaults on glm(poisson)
# (epsilon = 1e-12); marginaleffects avg_slopes() (Richardson) on a glm
# object holding the reference's b and V.
#
# Each rds is list(model, case, N, N_clust, sum_w, coef, V, fit (named
# numeric), irr, ame, mem, pm (each list(est = data.frame term, b, se, z,
# pvalue, ll, ul; V; at for mem)), prk (data.frame term, observed, b, se),
# K, convergence, versions). Term names as Stata's: _cons, x1, x2, 2.f1,
# 3.f1, lnalpha; predictive margins 1.f1, 2.f1, 3.f1; prk 0, 1, ..., "K+".

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
validation_lib_use("Script 47", c("haven", "sandwich", "marginaleffects", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "noexp_oim", "offset_oim")
models <- c("poisson", "nb2")
targets <- file.path(refdir, paste0("r_countreg_", rep(models, each = length(cases)), "_", cases, ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))

d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_count.dta")))
d$f1f <- factor(d$f1, levels = 1:3)
ds <- cnt_design(d, c("x1", "x2"), "f1")
stopifnot(length(ds$omitted) == 0)
X <- ds$X
X1 <- X[, "_cons", drop = FALSE]
y <- d$late_payments
n <- nrow(X)
zq <- qnorm(0.975)
slopes <- c("x1", "x2", "2.f1", "3.f1")
est_tab <- function(term, b, se) data.frame(term = term, b = unname(b), se = unname(se), z = unname(b / se),
                                            pvalue = unname(2 * pnorm(-abs(b / se))), ll = unname(b - zq * se), ul = unname(b + zq * se))
xc <- list()
add_xc <- function(model, case, item, value) xc[[length(xc) + 1]] <<- data.frame(model = model, case = case, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

# ln Pr(y = k) and its derivatives in (eta, ln alpha), per row
lpk <- function(k, mu, al, model) {
  if (model == "poisson") return(list(p = dpois(k, mu), de = k - mu, da = 0 * mu))
  m <- 1 / al
  list(p = dnbinom(k, size = m, mu = mu), de = (k - mu) / (1 + al * mu),
       da = (log1p(al * mu) - (digamma(k + m) - digamma(m))) / al + (k - mu) / (1 + al * mu))
}

ll_poisson <- list()
warns <- character(0)
for (model in models) for (cs in cases) {
  w <- if (startsWith(cs, "pw_")) d$w else rep(1, n)
  off <- switch(cs, noexp_oim = rep(0, n), log(d$months_observed))
  se_type <- if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
  f <- cnt_fit(X, y, off, w, model)
  f0 <- cnt_fit(X1, y, off, w, model)
  V <- cnt_vcov(f, se_type, d$cluster_id)
  G <- if (se_type == "cluster") length(unique(d$cluster_id)) else NA_integer_
  th <- f$th
  k <- ncol(X)
  b <- th[1:k]
  Vb <- V[1:k, 1:k]
  se <- sqrt(diag(V))
  W <- sum(w)
  ll <- f$ll; ll0 <- f0$ll
  if (se_type == "oim") { tst <- 2 * (ll - ll0) } else { tst <- drop(t(b[slopes]) %*% solve(Vb[slopes, slopes], b[slopes])) }
  fitv <- c(N = n, N_clust = G, sum_w = W, ll = ll, ll_0 = ll0, r2_mcfadden = 1 - ll / ll0, test_chi2 = tst, test_df = 4,
            test_p = pchisq(tst, 4, lower.tail = FALSE))
  p <- length(th)
  if (!startsWith(cs, "pw_")) fitv <- c(fitv, aic = -2 * ll + 2 * p, bic = -2 * ll + p * log(n), ic_df = p)
  mu <- exp(drop(X %*% b) + off)
  if (model == "poisson" && !startsWith(cs, "pw_")) {
    dev <- 2 * sum(ifelse(y > 0, y * log(y / mu), 0) - (y - mu))
    pear <- sum((y - mu)^2 / mu)
    fitv <- c(fitv, gof_chi2_d = dev, gof_p_d = pchisq(dev, n - k, lower.tail = FALSE), gof_chi2_p = pear,
              gof_p_p = pchisq(pear, n - k, lower.tail = FALSE), gof_df = n - k)
  }
  if (model == "poisson" && se_type == "oim") ll_poisson[[cs]] <- ll
  al <- if (model == "nb2") exp(th[["lnalpha"]]) else NA
  if (model == "nb2") {
    sla <- se[["lnalpha"]]
    fitv <- c(fitv, alpha_est = al, alpha_se = al * sla, alpha_lb = exp(th[["lnalpha"]] - zq * sla), alpha_ub = exp(th[["lnalpha"]] + zq * sla))
    if (se_type == "oim" && !startsWith(cs, "pw_")) {
      lra <- 2 * (ll - ll_poisson[[cs]])
      fitv <- c(fitv, lr_alpha = lra, lr_alpha_p = pchisq(lra, 1, lower.tail = FALSE) / 2)
    }
  }
  irr <- data.frame(term = colnames(X), b = exp(b), se = exp(b) * se[1:k], z = b / se[1:k], pvalue = 2 * pnorm(-abs(b / se[1:k])),
                    ll = exp(b - zq * se[1:k]), ul = exp(b + zq * se[1:k]))
  # margins
  lev <- function(l) { Xl <- X; Xl[, "2.f1"] <- as.numeric(l == 2); Xl[, "3.f1"] <- as.numeric(l == 3); Xl }
  mexp <- function(Xm) exp(drop(Xm %*% b) + off)
  est <- c(); J <- NULL
  for (v in c("x1", "x2")) {
    est <- c(est, b[[v]] * sum(w * mu) / W)
    J <- rbind(J, b[[v]] * colSums(w * mu * X) / W + as.numeric(colnames(X) == v) * sum(w * mu) / W)
  }
  X0 <- lev(1)
  for (l in 2:3) {
    Xl <- lev(l)
    est <- c(est, sum(w * (mexp(Xl) - mexp(X0))) / W)
    J <- rbind(J, colSums(w * (mexp(Xl) * Xl - mexp(X0) * X0)) / W)
  }
  eff <- c("x1", "x2", "2.f1", "3.f1")
  VA <- J %*% Vb %*% t(J); dimnames(VA) <- list(eff, eff)
  ame <- list(est = est_tab(eff, est, sqrt(diag(VA))), V = VA)
  xb <- colSums(w * X) / W
  ebar <- sum(w * exp(off)) / W
  est <- c(); J <- NULL
  for (v in c("x1", "x2")) {
    eb <- exp(sum(xb * b)) * ebar
    est <- c(est, b[[v]] * eb)
    J <- rbind(J, eb * (as.numeric(colnames(X) == v) + b[[v]] * xb))
  }
  x0 <- xb; x0[c("2.f1", "3.f1")] <- 0
  for (l in 2:3) {
    xl <- x0; xl[paste0(l, ".f1")] <- 1
    est <- c(est, (exp(sum(xl * b)) - exp(sum(x0 * b))) * ebar)
    J <- rbind(J, ebar * (exp(sum(xl * b)) * xl - exp(sum(x0 * b)) * x0))
  }
  VM <- J %*% Vb %*% t(J); dimnames(VM) <- list(eff, eff)
  at <- c(x1 = xb[["x1"]], x2 = xb[["x2"]], `1.f1` = 1 - xb[["2.f1"]] - xb[["3.f1"]], `2.f1` = xb[["2.f1"]], `3.f1` = xb[["3.f1"]])
  mem <- list(est = est_tab(eff, est, sqrt(diag(VM))), V = VM, at = at)
  est <- c(); J <- NULL
  for (l in 1:3) {
    Xl <- lev(l)
    est <- c(est, sum(w * mexp(Xl)) / W)
    J <- rbind(J, colSums(w * mexp(Xl) * Xl) / W)
  }
  pmn <- paste0(1:3, ".f1")
  VP <- J %*% Vb %*% t(J); dimnames(VP) <- list(pmn, pmn)
  pm <- list(est = est_tab(pmn, est, sqrt(diag(VP))), V = VP)
  # the frequency table
  K <- freq_cap(y, w)
  rows <- list()
  Jsum <- 0; Psum <- 0
  for (kk in 0:K) {
    if (kk < K) {
      q <- lpk(kk, mu, al, model)
      pk <- sum(w * q$p) / W
      jk <- c(colSums(w * q$p * q$de * X) / W, if (model == "nb2") sum(w * q$p * q$da) / W)
      Psum <- Psum + pk; Jsum <- Jsum + jk
      obs <- sum(w * (y == kk)) / W
      lab <- as.character(kk)
    } else {
      pk <- 1 - Psum; jk <- -Jsum
      obs <- sum(w * (y >= kk)) / W
      lab <- paste0(kk, "+")
    }
    rows[[length(rows) + 1]] <- data.frame(term = lab, observed = obs, b = pk, se = sqrt(drop(t(jk) %*% V %*% jk)))
  }
  prk <- do.call(rbind, rows)
  # cross-checks (reported)
  d$wt_ <- w; d$off_ <- off
  gm <- withCallingHandlers(glm(late_payments ~ x1 + x2 + f1f + offset(off_), family = poisson, data = d, weights = wt_,
                                control = glm.control(epsilon = 1e-12, maxit = 100)),
                            warning = function(m) { warns <<- c(warns, paste("glm:", conditionMessage(m))); invokeRestart("muffleWarning") })
  if (model == "poisson" && se_type != "oim") {
    Vs <- if (se_type == "cluster") sandwich::vcovCL(gm, cluster = ~ cluster_id) else sandwich::sandwich(gm) * n / (n - 1)
    add_xc(model, cs, "max rel diff of SEs, hand variance against sandwich on glm (Poisson)", rel(sqrt(diag(Vs)), sqrt(diag(Vb))))
  }
  if (model == "poisson") add_xc(model, cs, "max rel diff of b, glm at epsilon 1e-12 against the reference", rel(coef(gm), b))
  Vg <- Vb; dimnames(Vg) <- list(names(coef(gm)), names(coef(gm)))
  gm$coefficients[] <- b
  wts <- if (startsWith(cs, "pw_")) "wt_" else FALSE
  me <- withCallingHandlers(marginaleffects::avg_slopes(gm, variables = c("x1", "x2", "f1f"), vcov = Vg, numderiv = "richardson", wts = wts),
                            warning = function(m) { warns <<- c(warns, paste("avg_slopes:", conditionMessage(m))); invokeRestart("muffleWarning") })
  me <- me[order(match(paste(me$term, me$contrast), c("x1 dY/dX", "x2 dY/dX", "f1f 2 - 1", "f1f 3 - 1"))), ]
  add_xc(model, cs, "avg_slopes against the AME formula: max rel diff, estimates", rel(me$estimate, ame$est$b))
  add_xc(model, cs, "avg_slopes against the AME formula: max rel diff, SEs", rel(me$std.error, ame$est$se))
  out <- list(model = model, case = cs, N = n, N_clust = G, sum_w = W, coef = est_tab(names(th), th, se), V = V, fit = fitv,
              irr = irr, ame = ame, mem = mem, pm = pm, prk = prk, K = K,
              convergence = c(newton_steps = f$steps, gHg = f$gHg, standardized_gradient = f$sg, stable = f$stable,
                              ll0_standardized_gradient = f0$sg),
              versions = c(R = R.version.string, sandwich = as.character(packageVersion("sandwich")),
                           marginaleffects = as.character(packageVersion("marginaleffects")),
                           numDeriv = as.character(packageVersion("numDeriv"))))
  assign(paste0("ref_", model, "_", cs), out)
  cat(sprintf("%-7s %-11s ll %.12f  ll0 %.12f  test %.6f  K %d%s  steps %d  sg %.2e\n", model, cs, ll, ll0, tst, K,
              if (model == "nb2") sprintf("  alpha %.8f", al) else "", f$steps, f$sg))
}

validation_lib_check("Script 47")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (model in models) for (cs in cases)
  saveRDS(get(paste0("ref_", model, "_", cs)), file.path(refdir, paste0("r_countreg_", model, "_", cs, ".rds")))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(xcd, file.path(outdir, "47_r_count_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) for (md in models) {
  v <- xcd$value[xcd$item == it & xcd$model == md]
  if (length(v)) cat(sprintf("  %-7s %-78s %.3e\n", md, it, max(v)))
}
cat("warnings in the cross-checks (glm and avg_slopes only; the references raise none):", length(warns), "\n")
for (u in unique(warns)) cat(sprintf("  %d x %s\n", sum(warns == u), u))
cat("Wrote", length(targets), "reference files in", refdir, "and", file.path(outdir, "47_r_count_crosscheck.csv"), "\n")
