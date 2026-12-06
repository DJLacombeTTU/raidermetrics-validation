# f0_r_part3.R (exploration, F0 part 3)
#
# Exploration code, kept for the record of FRACTIONAL_SPEC.md, Phase F0: written
# in jamovi_dev\f0_work on 2026-11-01 and added to the repository unchanged
# but for its paths. Packages: haven 2.5.5, sandwich 3.1-3, marginaleffects
# 1.0.0 and numDeriv 2016.8-1.1 from the validation library; frm 1.2.2 and
# fracreg 1.1.0 (with maxLik 1.6-10 and miscTools 0.6-30) from a scratch
# library, ../f0_work/rlib, kept out of the validation library.
#
# The scratch library (../f0_work/rlib from the repository root; never the
# validation library or the main library) was built on 2026-11-01 with these
# three commands, run in jamovi_dev\f0_work:
#   install.packages(c("frm", "fracreg"), lib = "rlib",
#                    repos = "https://packagemanager.posit.co/cran/2026-10-23",
#                    type = "binary")   (cran_info.R; frm is not there:
#                                        "not available as a binary package")
#   install.packages("https://cran.r-project.org/src/contrib/Archive/frm/frm_1.2.2.tar.gz",
#                    lib = "rlib", repos = NULL, type = "source")
#   install.packages("lpSolve", lib = "rlib",
#                    repos = "https://packagemanager.posit.co/cran/2026-10-23",
#                    type = "binary")
# giving frm 1.2.2 (the CRAN archive, installed from source),
# fracreg 1.1.0, maxLik 1.6-10, miscTools 0.6-30 (fracreg's dependencies) and
# lpSolve 5.6.23 (binaries from the dated Posit snapshot). fracreg's other
# dependencies were already installed, so they load from the main library
# (ggplot2 4.0.2, digest 0.6.39) or R's own (MASS 7.3-65, grid).
#
# R against Stata for the fractional logit and probit on script 36's data:
# glm(quasibinomial), its dispersion and default SEs, its convergence;
# sandwich and vcovCL multipliers and bread; frm and fracreg (CRAN archive
# and CRAN, scratch library); marginaleffects; and analytic AMEs, MEMs and
# predictive margins with their Jacobians, against Stata's margins.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/f0_r_part3.R
# Reads   validation/output/36_sim_fractional.dta,
#         validation/output/36_stata_fractional_results.dta
# Writes  part3_results.csv in a temporary folder (its path is printed)

source("validation/r_validation_lib.R")
validation_lib_use("F0 part 3", c("haven", "sandwich", "marginaleffects", "numDeriv"))
.libPaths(c(.libPaths()[1], normalizePath("../f0_work/rlib", winslash = "/"), .libPaths()[-1]))
suppressPackageStartupMessages({
  library(sandwich)
  library(marginaleffects)
})
out_dir <- tempdir()
cat("R", R.version.string, "; sandwich", format(packageVersion("sandwich")),
    "; marginaleffects", format(packageVersion("marginaleffects")),
    "; frm", format(packageVersion("frm")), "; fracreg", format(packageVersion("fracreg")), "\n")

d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/output/36_sim_fractional.dta")))
d$f1f <- factor(d$f1)
st <- as.data.frame(haven::read_dta("validation/output/36_stata_fractional_results.dta"))
sv <- function(case, q, term = "") {
  v <- st$value[st$case == case & st$quantity == q & st$term == term]
  if (length(v) != 1) stop("Stata value missing: ", case, " ", q, " ", term)
  v
}
# Stata's coefficient vector and SEs in R's order (x1, x2, 2.f1, 3.f1, _cons
# -> (Intercept), x1, x2, f1f2, f1f3)
st_terms <- c("_cons", "x1", "x2", "2.f1", "3.f1")
st_coef <- function(case, q) {
  alt <- c("_cons" = "_cons", x1 = "x1", x2 = "x2", "2.f1" = "d2", "3.f1" = "d3")
  vapply(st_terms, function(t) {
    for (nm in c(paste0("y_frac:", t), paste0("y_frac:", alt[[t]]), alt[[t]]))
      if (any(st$case == case & st$quantity == q & st$term == nm)) return(sv(case, q, nm))
    stop("Stata value missing: ", case, " ", q, " ", t)
  }, 0)
}

rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
X <- model.matrix(~ x1 + x2 + f1f, d)
y <- d$y_frac
n <- nrow(X)
k <- ncol(X)
cl <- d$cluster_id

# ---- The reference: Newton-Raphson with the observed information
lG <- function(e, link) if (link == "logit") plogis(e, log.p = TRUE) else pnorm(e, log.p = TRUE)
qfun <- function(e, y, link) y * lG(e, link) + (1 - y) * lG(-e, link)
qd <- function(e, y, link) {
  if (link == "logit") return(y - plogis(e))
  l1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE))
  l0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  y * l1 - (1 - y) * l0
}
hobs <- function(e, y, link) {
  if (link == "logit") return(plogis(e) * plogis(-e))
  l1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE))
  l0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  y * l1 * (l1 + e) + (1 - y) * l0 * (l0 - e)
}
hexp <- function(e, link) if (link == "logit") plogis(e) * plogis(-e) else dnorm(e)^2 / (pnorm(e) * pnorm(-e))
fit_ref <- function(X, y, w, link) {
  b <- c(qlogis(weighted.mean(y, w)) * (if (link == "probit") sqrt(3) / pi else 1), rep(0, ncol(X) - 1))
  if (link == "probit") b[1] <- qnorm(weighted.mean(y, w))
  ll <- function(b) sum(w * qfun(drop(X %*% b), y, link))
  for (it in 1:200) {
    e <- drop(X %*% b)
    g <- colSums(X * (w * qd(e, y, link)))
    H <- crossprod(X, X * (w * hobs(e, y, link)))
    step <- solve(H, g)
    crit <- sum(g * step)
    if (crit < 1e-24) break
    t <- 1
    l0 <- ll(b)
    while (ll(b + t * step) < l0 - 1e-12 * (1 + abs(l0)) && t > 1e-10) t <- t / 2
    b <- b + t * step
  }
  e <- drop(X %*% b)
  list(b = b, iterations = it, crit = crit, ll = ll(b), e = e,
       g = colSums(X * (w * qd(e, y, link))),
       HO = crossprod(X, X * (w * hobs(e, y, link))),
       HE = crossprod(X, X * (w * hexp(e, link))),
       S = X * (w * qd(e, y, link)))
}
vrob <- function(r, n) { Hi <- solve(r$HO); Hi %*% crossprod(r$S) %*% Hi * n / (n - 1) }
vcl <- function(r, cl) {
  Sc <- rowsum(r$S, cl)
  G <- nrow(Sc)
  Hi <- solve(r$HO)
  Hi %*% crossprod(Sc) %*% Hi * G / (G - 1)
}

res <- list()
add <- function(link, item, value, note = "") {
  res[[length(res) + 1]] <<- data.frame(link = link, item = item, value = value, note = note)
  cat(sprintf("  %-7s %-64s %12.4g %s\n", link, item, value, note))
}

for (link in c("logit", "probit")) {
  cat("\n==== ", link, "\n")
  fam <- quasibinomial(link = link)
  w1 <- rep(1, n)
  r <- fit_ref(X, y, w1, link)
  rw <- fit_ref(X, y, d$w, link)
  add(link, "reference: Newton iterations (unweighted)", r$iterations)
  add(link, "reference: g'H^-1 g at the end (unweighted)", r$crit)
  add(link, "reference: max |gradient| (unweighted)", max(abs(r$g)))
  add(link, "reference: max |gradient| (weighted)", max(abs(rw$g)))

  # Stata at 1e-14 (the m_ cases use i.f1): coefficients and objective
  sb <- st_coef(paste0("m_", link, "_robust_tight"), "b")
  add(link, "Stata tight b vs the reference: rel", rel(sb, r$b))
  add(link, "Stata tight ll vs the reference: rel", rel(sv(paste0("m_", link, "_robust_tight"), "ll"), r$ll))
  sbd <- st_coef(paste0("m_", link, "_robust_default"), "b")
  add(link, "Stata default b vs the reference: rel", rel(sbd, r$b))
  sbw <- st_coef(paste0("m_", link, "_pw_robust_tight"), "b")
  add(link, "Stata tight weighted b vs the reference: rel", rel(sbw, rw$b))

  # glm(quasibinomial) at its defaults and at epsilon = 1e-14
  g0 <- glm(y_frac ~ x1 + x2 + f1f, family = fam, data = d)
  gt <- glm(y_frac ~ x1 + x2 + f1f, family = fam, data = d, control = glm.control(epsilon = 1e-14, maxit = 100))
  gw <- glm(y_frac ~ x1 + x2 + f1f, family = fam, data = d, weights = w, control = glm.control(epsilon = 1e-14, maxit = 100))
  add(link, "glm defaults: epsilon, maxit", glm.control()$epsilon, paste("maxit", glm.control()$maxit, "; iterations", g0$iter))
  add(link, "glm default b vs the reference: rel", rel(coef(g0), r$b))
  add(link, "glm default b vs Stata default: rel", rel(coef(g0), sbd))
  add(link, "glm 1e-14 b vs the reference: rel", rel(coef(gt), r$b), paste("iterations", gt$iter))
  add(link, "glm 1e-14 b vs Stata tight: rel", rel(coef(gt), sb))
  add(link, "glm weighted 1e-14 b vs Stata tight weighted: rel", rel(coef(gw), sbw))
  # binomial() on the same outcome: the same estimates, with a warning?
  wb <- character(0)
  gb <- withCallingHandlers(glm(y_frac ~ x1 + x2 + f1f, family = binomial(link = link), data = d,
                                control = glm.control(epsilon = 1e-14, maxit = 100)),
                            warning = function(w) { wb <<- c(wb, conditionMessage(w)); invokeRestart("muffleWarning") })
  add(link, "glm binomial() 1e-14 b vs quasibinomial: rel", rel(coef(gb), coef(gt)),
      paste0("warnings: ", length(wb), " x '", unique(wb)[1], "'"))

  # The dispersion and the default SEs
  mu <- fitted(gt)
  pear <- sum((y - mu)^2 / (mu * (1 - mu))) / (n - k)
  add(link, "glm dispersion vs Pearson chi2 / (n - k): rel", rel(summary(gt)$dispersion, pear), sprintf("dispersion %.6f", pear))
  add(link, "Pearson chi2 (R) vs Stata glm's, 698.1186137 (logit) / see log (probit)", sum((y - mu)^2 / (mu * (1 - mu))))
  # Deviance and the pseudo R2 candidates (FD2)
  llsat <- sum(ifelse(y > 0, y * log(y), 0) + ifelse(y < 1, (1 - y) * log(1 - y), 0))
  ll0 <- n * (mean(y) * log(mean(y)) + (1 - mean(y)) * log(1 - mean(y)))
  add(link, "glm deviance vs 2 (ll_sat - ll): rel", rel(deviance(gt), 2 * (llsat - r$ll)))
  add(link, "glm deviance vs Stata glm e(deviance) (default tol): rel", rel(deviance(gt), sv(paste0("glm_", link, "_oim"), "deviance")))
  add(link, "glm null.deviance vs 2 (ll_sat - ll0): rel", rel(gt$null.deviance, 2 * (llsat - ll0)))
  add(link, "Stata's pseudo R2, 1 - ll / ll0", 1 - r$ll / ll0)
  add(link, "its ceiling here, 1 - ll_sat / ll0", 1 - llsat / ll0)
  add(link, "deviance R2, 1 - D / D0 (R: 1 - deviance / null.deviance)", 1 - deviance(gt) / gt$null.deviance)
  # glm's binomial log likelihood for non-integer y (Stata's glm e(ll))
  lgc <- sum(lgamma(2) - lgamma(y + 1) - lgamma(2 - y))
  add(link, "Stata glm e(ll) vs ll + sum ln C(1, y) (generalized binomial coefficient): rel",
      rel(sv(paste0("glm_", link, "_oim"), "ll"), r$ll + lgc), sprintf("sum ln C = %.6f", lgc))
  add(link, "R logLik(binomial glm) vs ll + sum ln C(1, y): rel", rel(as.numeric(logLik(gb)), r$ll + lgc),
      sprintf("logLik %.6f", as.numeric(logLik(gb))))
  VE <- solve(r$HE)
  VO <- solve(r$HO)
  add(link, "vcov(glm) vs dispersion x inverse expected information: rel", rel(vcov(gt), pear * VE))
  add(link, "vcov(glm) / dispersion vs inverse observed information: rel", rel(vcov(gt) / pear, VO))
  add(link, "vcov(binomial glm) vs inverse expected information: rel", rel(vcov(gb), VE))
  # Stata's glm: oim (default), eim (irls), scale(x2)
  stV <- function(case) {
    se <- st_coef(case, "se")
    se
  }
  add(link, "Stata glm oim SEs vs sqrt(diag(H_obs^-1)): rel", rel(st_coef(paste0("glm_", link, "_oim"), "se"), sqrt(diag(VO))))
  add(link, "Stata glm oim SEs vs sqrt(diag(H_exp^-1)): rel", rel(st_coef(paste0("glm_", link, "_oim"), "se"), sqrt(diag(VE))))
  add(link, "Stata glm irls (eim) SEs vs sqrt(diag(H_exp^-1)): rel", rel(st_coef(paste0("glm_", link, "_eim"), "se"), sqrt(diag(VE))))
  add(link, "Stata glm scale(x2) SEs vs summary(glm) SEs: rel", rel(st_coef(paste0("glm_", link, "_x2"), "se"), sqrt(diag(vcov(gt)))))
  add(link, "Stata glm scale(x2) SEs vs sqrt(Pearson disp x diag(H_obs^-1)): rel", rel(st_coef(paste0("glm_", link, "_x2"), "se"), sqrt(pear * diag(VO))))
  add(link, "Stata fracreg e(V_modelbased): see the log (Mata)", NA)

  # sandwich: the multipliers and the bread
  Vr <- vrob(r, n)
  Vc <- vcl(r, cl)
  srs <- st_coef(paste0("m_", link, "_robust_tight"), "se")
  scs <- st_coef(paste0("m_", link, "_cluster_tight"), "se")
  add(link, "hand robust (observed bread, n/(n-1)) vs Stata fracreg robust SEs: rel", rel(sqrt(diag(Vr)), srs))
  add(link, "hand clustered (observed bread, G/(G-1)) vs Stata fracreg cluster SEs: rel", rel(sqrt(diag(Vc)), scs))
  s0 <- sandwich(gt)
  add(link, "sandwich(glm) x n/(n-1) vs Stata robust SEs: rel", rel(sqrt(diag(s0 * n / (n - 1))), srs))
  add(link, "sandwich(glm) x 1 vs Stata robust SEs: rel", rel(sqrt(diag(s0)), srs))
  add(link, "vcovHC(glm, HC0) vs sandwich(glm): rel", rel(vcovHC(gt, type = "HC0"), s0))
  add(link, "vcovHC(glm) default (HC3) vs Stata robust SEs: rel", rel(sqrt(diag(vcovHC(gt))), srs))
  add(link, "vcovHC(glm, HC1) vs Stata robust SEs: rel", rel(sqrt(diag(vcovHC(gt, type = "HC1"))), srs))
  Hi <- solve(r$HE)
  add(link, "expected-information bread x n/(n-1) vs sandwich(glm) x n/(n-1): rel",
      rel(Hi %*% crossprod(r$S) %*% Hi * n / (n - 1), s0 * n / (n - 1)))
  add(link, "vcovCL(glm, cluster) default vs Stata cluster SEs: rel", rel(sqrt(diag(vcovCL(gt, cluster = ~ cluster_id))), scs))
  add(link, "vcovCL(glm, HC0, cadjust = TRUE) vs Stata cluster SEs: rel", rel(sqrt(diag(vcovCL(gt, cluster = ~ cluster_id, type = "HC0"))), scs))
  add(link, "vcovCL(glm, HC1) vs Stata cluster SEs: rel", rel(sqrt(diag(vcovCL(gt, cluster = ~ cluster_id, type = "HC1"))), scs))
  # Weighted
  Vrw <- vrob(rw, n)
  Vcw <- vcl(rw, cl)
  add(link, "hand weighted robust vs Stata pw robust SEs: rel", rel(sqrt(diag(Vrw)), st_coef(paste0("m_", link, "_pw_robust_tight"), "se")))
  add(link, "hand weighted clustered vs Stata pw cluster SEs: rel", rel(sqrt(diag(Vcw)), st_coef(paste0("m_", link, "_pw_cluster_tight"), "se")))
  add(link, "sandwich(weighted glm) x n/(n-1) vs Stata pw robust SEs: rel",
      rel(sqrt(diag(sandwich(gw) * n / (n - 1))), st_coef(paste0("m_", link, "_pw_robust_tight"), "se")))
  add(link, "vcovCL(weighted glm) default vs Stata pw cluster SEs: rel",
      rel(sqrt(diag(vcovCL(gw, cluster = ~ cluster_id))), st_coef(paste0("m_", link, "_pw_cluster_tight"), "se")))
  add(link, "Stata model test (robust) vs hand Wald on the slopes: rel",
      rel(sv(paste0("m_", link, "_robust_tight"), "chi2"), drop(t(r$b[-1]) %*% solve(Vr[-1, -1]) %*% r$b[-1])))
  add(link, "Stata model test (cluster) vs hand Wald on the slopes: rel",
      rel(sv(paste0("m_", link, "_cluster_tight"), "chi2"), drop(t(r$b[-1]) %*% solve(Vc[-1, -1]) %*% r$b[-1])))
  add(link, "Stata pseudo R2 vs 1 - ll / ll0 (closed-form ll0): rel",
      rel(sv(paste0("m_", link, "_robust_tight"), "r2_p"), 1 - r$ll / (n * (mean(y) * log(mean(y)) + (1 - mean(y)) * log(1 - mean(y))))))

  # frm and fracreg (CRAN archive and CRAN), on the tight data
  Xn <- X[, -1]
  for (pkg in c("frm", "fracreg")) {
    fun <- if (pkg == "frm") frm::frm else fracreg::fracreg
    for (vt in c("default", "robust")) {
      for (eim in c(TRUE, FALSE)) {
        for (dfc in c(FALSE, TRUE)) {
          fo <- tryCatch(suppressWarnings(capture.output(m <- fun(y, Xn, linkfrac = link, type = "1P", var.type = vt,
                                                                 var.eim = eim, dfc = dfc, table = FALSE))),
                         error = function(e) conditionMessage(e))
          if (!exists("m") || is.character(fo) && length(fo) == 1 && grepl("rror", fo)) { add(link, paste(pkg, vt, eim, dfc, "error"), NA, fo); next }
          bse <- sqrt(diag(m$p.var))
          tgt <- if (vt == "robust") srs else sqrt(diag(if (eim) VE else VO))
          add(link, sprintf("%s var.type=%s var.eim=%s dfc=%s: b vs ref; SEs vs %s", pkg, vt, eim, dfc,
                            if (vt == "robust") "Stata robust" else "H^-1"),
              rel(bse, tgt), sprintf("b rel %.3g", rel(m$p, r$b)))
          rm(m)
        }
      }
    }
    m <- tryCatch(suppressWarnings({ capture.output(mm <- fun(y, Xn, linkfrac = link, type = "1P", var.type = "cluster",
                                                             var.cluster = cl, table = FALSE)); mm }),
                  error = function(e) NULL)
    if (!is.null(m)) add(link, sprintf("%s var.type=cluster (defaults): SEs vs Stata cluster", pkg), rel(sqrt(diag(m$p.var)), scs))
    m <- tryCatch(suppressWarnings({ capture.output(mm <- fun(y, Xn, linkfrac = link, type = "1P", var.type = "cluster",
                                                             var.cluster = cl, var.eim = FALSE, table = FALSE)); mm }),
                  error = function(e) NULL)
    if (!is.null(m)) add(link, sprintf("%s var.type=cluster var.eim=FALSE: SEs vs Stata cluster", pkg), rel(sqrt(diag(m$p.var)), scs))
  }

  # ---- Margins: analytic, against Stata (every fracreg config, and glm oim)
  Gf <- function(e) if (link == "logit") plogis(e) else pnorm(e)
  gf <- function(e) if (link == "logit") dlogis(e) else dnorm(e)
  gp <- function(e) if (link == "logit") dlogis(e) * (1 - 2 * plogis(e)) else -e * dnorm(e)
  margins_an <- function(b, V, w) {
    W <- sum(w)
    e <- drop(X %*% b)
    lev <- function(l) { Xl <- X; Xl[, "f1f2"] <- as.numeric(l == 2); Xl[, "f1f3"] <- as.numeric(l == 3); Xl }
    est <- c(); J <- NULL; nm <- c()
    for (v in c("x1", "x2")) {
      est <- c(est, sum(w * gf(e)) / W * b[v])
      J <- rbind(J, colSums(w * (gf(e) * outer(rep(1, n), as.numeric(colnames(X) == v)) + b[v] * gp(e) * X)) / W)
      nm <- c(nm, v)
    }
    X0 <- lev(1)
    for (l in 2:3) {
      Xl <- lev(l)
      est <- c(est, sum(w * (Gf(Xl %*% b) - Gf(X0 %*% b))) / W)
      J <- rbind(J, colSums(w * (drop(gf(Xl %*% b)) * Xl - drop(gf(X0 %*% b)) * X0)) / W)
      nm <- c(nm, paste0(l, ".f1"))
    }
    ame <- list(b = setNames(est, nm), V = J %*% V %*% t(J))
    xb <- colSums(w * X) / W
    est <- c(); J <- NULL
    for (v in c("x1", "x2")) {
      eb <- sum(xb * b)
      est <- c(est, gf(eb) * b[v])
      J <- rbind(J, gf(eb) * as.numeric(colnames(X) == v) + b[v] * gp(eb) * xb)
    }
    x0 <- xb; x0[c("f1f2", "f1f3")] <- 0
    for (l in 2:3) {
      xl <- x0; xl[paste0("f1f", l)] <- 1
      est <- c(est, Gf(sum(xl * b)) - Gf(sum(x0 * b)))
      J <- rbind(J, gf(sum(xl * b)) * xl - gf(sum(x0 * b)) * x0)
    }
    mem <- list(b = setNames(est, nm), V = J %*% V %*% t(J))
    est <- c(); J <- NULL
    for (l in 1:3) {
      Xl <- lev(l)
      est <- c(est, sum(w * Gf(Xl %*% b)) / W)
      J <- rbind(J, colSums(w * drop(gf(Xl %*% b)) * Xl) / W)
    }
    pm <- list(b = setNames(est, paste0(1:3, ".f1")), V = J %*% V %*% t(J))
    list(ame = ame, mem = mem, pm = pm)
  }
  st_m <- function(case, cols) {
    b <- vapply(cols, function(t) sv(case, "b", t), 0)
    V <- outer(cols, cols, Vectorize(function(a, c) sv(case, "V", paste0(a, "|", c))))
    list(b = b, V = V)
  }
  ame_cols <- c("x1", "x2", "2.f1", "3.f1")
  pm_cols <- c("1bn.f1", "2.f1", "3.f1")
  for (cfg in c("robust", "cluster", "pw_robust", "pw_cluster", "glm_oim", "glm_pw_robust")) {
    case <- paste0("m_", link, "_", cfg, "_tight")
    wv <- if (grepl("pw_", cfg)) d$w else w1
    rr <- if (grepl("pw_", cfg)) rw else r
    V <- switch(cfg, robust = vrob(r, n), cluster = vcl(r, cl), pw_robust = vrob(rw, n), pw_cluster = vcl(rw, cl),
                glm_oim = solve(r$HO), glm_pw_robust = vrob(rw, n))
    a <- margins_an(rr$b, V, wv)
    for (m in c("ame", "mem", "pm")) {
      s <- st_m(paste0(case, "_", m), if (m == "pm") pm_cols else ame_cols)
      add(link, sprintf("%s %s: analytic vs Stata, estimates; SEs", cfg, m), rel(a[[m]]$b, s$b),
          sprintf("SE rel %.3g; V rel %.3g", rel(sqrt(diag(a[[m]]$V)), sqrt(diag(s$V))), rel(a[[m]]$V, s$V)))
    }
  }
  # marginaleffects on the glm fits, with the robust variance and Richardson
  for (cfg in c("robust", "cluster", "pw_robust")) {
    fit <- if (cfg == "pw_robust") gw else gt
    V <- switch(cfg, robust = vrob(r, n), cluster = vcl(r, cl), pw_robust = vrob(rw, n))
    dimnames(V) <- list(names(coef(fit)), names(coef(fit)))
    s <- st_m(paste0("m_", link, "_", cfg, "_tight_ame"), ame_cols)
    for (nd in c("fdforward", "richardson")) {
      me <- avg_slopes(fit, vcov = V, numderiv = nd, wts = if (cfg == "pw_robust") "w" else FALSE)
      me <- me[order(match(paste(me$term, me$contrast), c("x1 dY/dX", "x2 dY/dX", "f1f 2 - 1", "f1f 3 - 1"))), ]
      add(link, sprintf("marginaleffects avg_slopes (%s, numderiv = %s) vs Stata AMEs: estimates; SEs", cfg, nd),
          rel(me$estimate, s$b), sprintf("SE rel %.3g", rel(me$std.error, sqrt(diag(s$V)))))
    }
    sp <- st_m(paste0("m_", link, "_", cfg, "_tight_pm"), pm_cols)
    pr <- avg_predictions(fit, vcov = V, by = "f1f", numderiv = "richardson", wts = if (cfg == "pw_robust") "w" else FALSE)
    add(link, sprintf("marginaleffects avg_predictions(by = f1) (%s) vs Stata margins f1: estimates; SEs", cfg),
        rel(pr$estimate, sp$b), sprintf("SE rel %.3g (by = averages within each observed level)", rel(pr$std.error, sqrt(diag(sp$V)))))
    pr <- avg_predictions(fit, vcov = V, variables = "f1f", numderiv = "richardson", wts = if (cfg == "pw_robust") "w" else FALSE)
    pr <- pr[order(pr$f1f), ]
    add(link, sprintf("marginaleffects avg_predictions(variables = f1) (%s) vs Stata margins f1: estimates; SEs", cfg),
        rel(pr$estimate, sp$b), sprintf("SE rel %.3g", rel(pr$std.error, sqrt(diag(sp$V)))))
  }
  # vcov = "HC0" etc. inside marginaleffects (sandwich's bread)
  s <- st_m(paste0("m_", link, "_robust_tight_ame"), ame_cols)
  me <- avg_slopes(gt, vcov = sandwich(gt) * n / (n - 1), numderiv = "richardson")
  me <- me[order(match(paste(me$term, me$contrast), c("x1 dY/dX", "x2 dY/dX", "f1f 2 - 1", "f1f 3 - 1"))), ]
  add(link, "avg_slopes with sandwich(glm) x n/(n-1) vs Stata AME SEs", rel(me$std.error, sqrt(diag(s$V))))
  # Odds ratios (logit)
  if (link == "logit") {
    add(link, "Stata or: exp(b) vs exp(reference b), at default tolerances: rel",
        rel(vapply(c("x1", "x2", "2.f1", "3.f1", "_cons"), function(t) sv("or_logit", "b", paste0("y_frac:", t)), 0),
            exp(sbd[c(2:5, 1)])))
  }
  # Convergence: Stata default against tight (part i), from the results file
  for (cfg in c("robust", "cluster", "pw_robust", "pw_cluster", "glm_oim", "glm_pw_robust")) {
    cc <- paste0("conv_", link, "_", cfg)
    add(link, sprintf("Stata default vs 1e-14 (%s): b; var; ll; chi2; AME; AME V; PM", cfg), sv(cc, "mreldif_b"),
        sprintf("var %.3g; ll %.3g; chi2 %.3g; AME %.3g; AME V %.3g; PM %.3g", sv(cc, "mreldif_var"), sv(cc, "reldif_ll"),
                sv(cc, "reldif_chi2"), sv(cc, "mreldif_ame"), sv(cc, "mreldif_ame_V"), sv(cc, "mreldif_pm")))
  }
}

all <- do.call(rbind, res)
write.csv(all, file.path(out_dir, "part3_results.csv"), row.names = FALSE)
cat("\nwritten", nrow(all), "rows\n")
