# 40_r_fractional_reference.R
#
# The R references for the fractional regression analysis (FRACTIONAL_SPEC.md,
# Section 4, "The reference grid"): the fractional logit and probit on
# sim_fractional, five SE cases each (model-based, robust, clustered,
# weighted robust, weighted clustered). Run from the repository root with
# R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/40_r_fractional_reference.R
#
# Reads   validation/data/sim_fractional.dta (script 37)
# Writes  <refdir>/r_fracreg_<link>_<case>.rds (10 files), <refdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/40_r_fractional_crosscheck.csv
#         (LF line endings): the reported cross-checks, <outdir> the same
#         folder when RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The fit: glm(quasibinomial(link)) at glm.control(epsilon = 1e-14,
# maxit = 100), then Newton steps with the observed information (Section 1)
# until g'H^-1 g < 1e-24; every element of the gradient is asserted below
# 1e-10. The variances, by hand (Section 1, "Standard-error options"):
#   model-based  H^-1, the observed information at scale 1 (not vcov(glm),
#                which scales the expected information by the Pearson
#                dispersion);
#   robust       n/(n - 1) H^-1 S'S H^-1, S the scores, n the rows;
#   clustered    G/(G - 1) H^-1 (sum_g S_g S_g') H^-1, G the clusters.
# For the logit the observed and expected information coincide, so the
# robust and clustered variances are checked against sandwich::sandwich()
# x n/(n - 1) and sandwich::vcovCL() at its defaults (reported); for the
# probit the bread is the observed information by hand (sandwich's is the
# expected information). Odds ratios (logit): exp(b), exp(b) se, the CI
# transformed. AMEs, MEMs (every factor indicator at its weighted sample
# proportion) and predictive margins by the formulas of Section 1 with
# analytic Jacobians; marginaleffects (avg_slopes, avg_predictions with
# variables =, numderiv = "richardson") with the same variance as a
# reported cross-check. The Wald test of the slopes; ll, ll_0 (closed form),
# ll_sat, D = 2 (ll_sat - ll), D0 = 2 (ll_sat - ll_0) and the deviance R2
# 1 - D/D0, with glm's deviance and null deviance reported beside them.
# CIs: estimate +- qnorm(0.975) se.
#
# Each rds is list(link, case, N, N_clust, sum_w, coef (data.frame term, b,
# se, z, pvalue, ll, ul), V, fit (named numeric), or (logit), ame, mem, pm
# (each list(est = data.frame term, b, se, z, pvalue, ll, ul; V; at for
# mem)), convergence (iterations, gHg, max_abs_gradient), versions). Term
# names as Stata's: _cons, x1, x2, 2.f1, 3.f1; predictive margins 1.f1, 2.f1,
# 3.f1.

source("validation/r_validation_lib.R")
validation_lib_use("Script 40", c("haven", "sandwich", "marginaleffects", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
targets <- file.path(refdir, paste0("r_fracreg_", rep(c("logit", "probit"), each = 5), "_", cases, ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))

d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_fractional.dta")))
d$f1f <- factor(d$f1, levels = 1:3)
X <- cbind(`_cons` = 1, x1 = d$x1, x2 = d$x2, `2.f1` = as.numeric(d$f1 == 2), `3.f1` = as.numeric(d$f1 == 3))
y <- d$stock_share
n <- nrow(X)
zq <- qnorm(0.975)

Gf <- function(e, link) if (link == "logit") plogis(e) else pnorm(e)
gf <- function(e, link) if (link == "logit") dlogis(e) else dnorm(e)
gp <- function(e, link) if (link == "logit") dlogis(e) * (1 - 2 * plogis(e)) else -e * dnorm(e)
lG <- function(e, link) if (link == "logit") plogis(e, log.p = TRUE) else pnorm(e, log.p = TRUE)
lam <- function(e, link) {
  if (link == "logit") return(y - plogis(e))
  r1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE)); r0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  ifelse(y > 0, y * r1, 0) - ifelse(y < 1, (1 - y) * r0, 0)
}
hw <- function(e, link) {
  if (link == "logit") return(exp(plogis(e, log.p = TRUE) + plogis(-e, log.p = TRUE)))
  r1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE)); r0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  pmin(pmax(ifelse(y > 0, y * r1 * (r1 + e), 0) + ifelse(y < 1, (1 - y) * r0 * (r0 - e), 0), 0), 1)
}
qsum <- function(e, w, link) sum(w * (ifelse(y > 0, y * lG(e, link), 0) + ifelse(y < 1, (1 - y) * lG(-e, link), 0)))
est_tab <- function(term, b, se) data.frame(term = term, b = unname(b), se = unname(se), z = unname(b / se),
                                            pvalue = unname(2 * pnorm(-abs(b / se))), ll = unname(b - zq * se), ul = unname(b + zq * se))

xc <- list()
add_xc <- function(link, case, item, value) xc[[length(xc) + 1]] <<- data.frame(link = link, case = case, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

for (link in c("logit", "probit")) {
  for (cs in cases) {
    w <- if (startsWith(cs, "pw_")) d$w else rep(1, n)
    d$wt_ <- w
    clustered <- grepl("cluster", cs)
    fit_glm <- glm(stock_share ~ x1 + x2 + f1f, family = quasibinomial(link = link), data = d, weights = wt_,
                   control = glm.control(epsilon = 1e-14, maxit = 100))
    b <- unname(coef(fit_glm))
    it <- 0
    repeat {
      e <- drop(X %*% b)
      g <- colSums(X * (w * lam(e, link)))
      H <- crossprod(X, X * (w * hw(e, link)))
      dd <- solve(H, g)
      gHg <- sum(g * dd)
      if (gHg < 1e-24 || it >= 50) break
      b <- b + dd
      it <- it + 1
    }
    stopifnot(gHg < 1e-24, max(abs(g)) < 1e-10)
    names(b) <- colnames(X)
    e <- drop(X %*% b)
    Hi <- solve(H)
    S <- X * (w * lam(e, link))
    G <- NA_integer_
    V <- switch(cs,
      oim = Hi,
      robust = , pw_robust = Hi %*% crossprod(S) %*% Hi * n / (n - 1),
      cluster = , pw_cluster = { Sc <- rowsum(S, d$cluster_id); G <- nrow(Sc); Hi %*% crossprod(Sc) %*% Hi * G / (G - 1) })
    dimnames(V) <- list(colnames(X), colnames(X))
    se <- sqrt(diag(V))
    # cross-checks of the variance (reported)
    sd_glm <- vcov(fit_glm)
    if (link == "logit" && !startsWith(cs, "oim")) {
      Vs <- if (clustered) sandwich::vcovCL(fit_glm, cluster = ~ cluster_id) else sandwich::sandwich(fit_glm) * n / (n - 1)
      add_xc(link, cs, "max rel diff of SEs, hand variance against sandwich (logit)", rel(sqrt(diag(Vs)), se))
    }
    add_xc(link, cs, "max rel diff of the coefficients, glm at 1e-14 against the polished fit", rel(coef(fit_glm), b))
    # fit statistics
    W <- sum(w); yb <- sum(w * y) / W
    ll <- qsum(e, w, link)
    ll0 <- W * (yb * log(yb) + (1 - yb) * log(1 - yb))
    llsat <- sum(w * (ifelse(y > 0, y * log(y), 0) + ifelse(y < 1, (1 - y) * log(1 - y), 0)))
    D <- 2 * (llsat - ll); D0 <- 2 * (llsat - ll0)
    sl <- 2:5
    wald <- drop(t(b[sl]) %*% solve(V[sl, sl], b[sl]))
    fitv <- c(N = n, N_clust = G, ll = ll, ll_0 = ll0, ll_sat = llsat, deviance = D, deviance_0 = D0, r2_dev = 1 - D / D0,
              wald_chi2 = wald, wald_df = 4, wald_p = pchisq(wald, 4, lower.tail = FALSE), sum_w = W)
    add_xc(link, cs, "rel diff of the deviance, by formula against glm's deviance()", rel(D, deviance(fit_glm)))
    add_xc(link, cs, "rel diff of D0, by formula against glm's null.deviance", rel(D0, fit_glm$null.deviance))
    # odds ratios
    orr <- if (link == "logit") data.frame(term = colnames(X), b = exp(b), se = exp(b) * se, z = b / se, pvalue = 2 * pnorm(-abs(b / se)),
                                           ll = exp(b - zq * se), ul = exp(b + zq * se)) else NULL
    # margins by formula
    lev <- function(l) { Xl <- X; Xl[, "2.f1"] <- as.numeric(l == 2); Xl[, "3.f1"] <- as.numeric(l == 3); Xl }
    est <- c(); J <- NULL
    for (v in c("x1", "x2")) {
      est <- c(est, sum(w * gf(e, link)) / W * b[[v]])
      J <- rbind(J, colSums(w * (gf(e, link) * outer(rep(1, n), as.numeric(colnames(X) == v)) + b[[v]] * gp(e, link) * X)) / W)
    }
    X0 <- lev(1)
    for (l in 2:3) {
      Xl <- lev(l)
      est <- c(est, sum(w * (Gf(Xl %*% b, link) - Gf(X0 %*% b, link))) / W)
      J <- rbind(J, colSums(w * (drop(gf(Xl %*% b, link)) * Xl - drop(gf(X0 %*% b, link)) * X0)) / W)
    }
    eff <- c("x1", "x2", "2.f1", "3.f1")
    VA <- J %*% V %*% t(J); dimnames(VA) <- list(eff, eff)
    ame <- list(est = est_tab(eff, est, sqrt(diag(VA))), V = VA)
    xb <- colSums(w * X) / W
    est <- c(); J <- NULL
    for (v in c("x1", "x2")) {
      eb <- sum(xb * b)
      est <- c(est, gf(eb, link) * b[[v]])
      J <- rbind(J, gf(eb, link) * as.numeric(colnames(X) == v) + b[[v]] * gp(eb, link) * xb)
    }
    x0 <- xb; x0[c("2.f1", "3.f1")] <- 0
    for (l in 2:3) {
      xl <- x0; xl[paste0(l, ".f1")] <- 1
      est <- c(est, Gf(sum(xl * b), link) - Gf(sum(x0 * b), link))
      J <- rbind(J, gf(sum(xl * b), link) * xl - gf(sum(x0 * b), link) * x0)
    }
    VM <- J %*% V %*% t(J); dimnames(VM) <- list(eff, eff)
    at <- c(x1 = xb[["x1"]], x2 = xb[["x2"]], `1.f1` = 1 - xb[["2.f1"]] - xb[["3.f1"]], `2.f1` = xb[["2.f1"]], `3.f1` = xb[["3.f1"]])
    mem <- list(est = est_tab(eff, est, sqrt(diag(VM))), V = VM, at = at)
    est <- c(); J <- NULL
    for (l in 1:3) {
      Xl <- lev(l)
      est <- c(est, sum(w * Gf(Xl %*% b, link)) / W)
      J <- rbind(J, colSums(w * drop(gf(Xl %*% b, link)) * Xl) / W)
    }
    pmn <- paste0(1:3, ".f1")
    VP <- J %*% V %*% t(J); dimnames(VP) <- list(pmn, pmn)
    pm <- list(est = est_tab(pmn, est, sqrt(diag(VP))), V = VP)
    # marginaleffects with the same variance (reported cross-check)
    Vg <- V; dimnames(Vg) <- list(names(coef(fit_glm)), names(coef(fit_glm)))
    fit_glm$coefficients[] <- b
    wts <- if (startsWith(cs, "pw_")) "wt_" else FALSE
    me <- marginaleffects::avg_slopes(fit_glm, vcov = Vg, numderiv = "richardson", wts = wts)
    me <- me[order(match(paste(me$term, me$contrast), c("x1 dY/dX", "x2 dY/dX", "f1f 2 - 1", "f1f 3 - 1"))), ]
    add_xc(link, cs, "avg_slopes against the AME formula: max rel diff, estimates", rel(me$estimate, ame$est$b))
    add_xc(link, cs, "avg_slopes against the AME formula: max rel diff, SEs", rel(me$std.error, ame$est$se))
    pr <- marginaleffects::avg_predictions(fit_glm, vcov = Vg, variables = "f1f", numderiv = "richardson", wts = wts)
    pr <- pr[order(pr$f1f), ]
    add_xc(link, cs, "avg_predictions(variables =) against the formula: max rel diff, estimates", rel(pr$estimate, pm$est$b))
    add_xc(link, cs, "avg_predictions(variables =) against the formula: max rel diff, SEs", rel(pr$std.error, pm$est$se))
    out <- list(link = link, case = cs, N = n, N_clust = G, sum_w = W, coef = est_tab(colnames(X), b, se), V = V, fit = fitv,
                or = orr, ame = ame, mem = mem, pm = pm,
                convergence = c(newton_steps = it, gHg = gHg, max_abs_gradient = max(abs(g))),
                versions = c(R = R.version.string, sandwich = as.character(packageVersion("sandwich")),
                             marginaleffects = as.character(packageVersion("marginaleffects")),
                             numDeriv = as.character(packageVersion("numDeriv"))))
    assign(paste0("ref_", link, "_", cs), out)
    cat(sprintf("%-6s %-10s ll %.12f  deviance R2 %.10f  Wald %.6f  Newton steps %d  max|g| %.2e\n", link, cs, ll, 1 - D / D0, wald, it, max(abs(g))))
  }
}

validation_lib_check("Script 40")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (link in c("logit", "probit")) for (cs in cases)
  saveRDS(get(paste0("ref_", link, "_", cs)), file.path(refdir, paste0("r_fracreg_", link, "_", cs, ".rds")))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(xcd, file.path(outdir, "40_r_fractional_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) for (lk in c("logit", "probit")) {
  v <- xcd$value[xcd$item == it & xcd$link == lk]
  if (length(v)) cat(sprintf("  %-6s %-78s %.3e\n", lk, it, max(v)))
}
cat("Wrote 10 reference files in", refdir, "and", file.path(outdir, "40_r_fractional_crosscheck.csv"), "\n")
