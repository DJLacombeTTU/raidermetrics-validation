# 91b_r_linktest.R
#
# The R references for the link test of the other families
# (DIAGNOSTICS_SPEC.md, Section 4.6; pipeline 91), and Poisson's goodness of
# fit on a non-integer outcome (Section 2.3): every model and case of
# 91_stata_linktest.do, computed independently of the module and of Stata:
# each model fitted by the 1.0.0 and 1.1.0 validation libraries' own Newton
# fits (terms_r_lib.R's tm_bern_fit() for the fractional models,
# count_r_lib.R's cnt_fit() for Poisson and NB2, limreg_r_lib.R's lim_fit()
# for the Tobit family, terms_r_lib.R's tm_ord_fit() for the ordered models),
# eta = the linear index (with the log exposure for the count models), and
# the refit on [1, eta, eta^2] (the ordered models without the 1) with no
# exposure, the case's weights and Stata's variance for the case (oim, or
# robust n/(n - 1), or clustered G/(G - 1); V1-F). The goodness of fit:
# D = 2 sum [y ln(y/mu) - (y - mu)], X^2 = sum (y - mu)^2/mu, df n - k.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/91b_r_linktest.R
#
# Reads   validation/data/sim_fractional.dta, sim_count.dta, sim_tobit.dta,
#         sim_truncated.dta, sim_ordinal.dta, sim_terms_count.dta
# Writes  <refdir>/r_diag_linktest.rds (the long form of terms_r_lib.R),
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
source("validation/count_r_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 91b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_linktest.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
rd <- function(f) as.data.frame(haven::zap_labels(haven::read_dta(file.path("validation/data", f))))

acc <- new.env(); acc$v <- list()
key <- list()
put <- function(fam, block, term, quantity, value) acc$v[[length(acc$v) + 1]] <- c(fam, key$model, key$case, key$spec, block, term, quantity, sprintf("%.17g", value))
post <- function(th, V) {
  for (t in c("_hat", "_hatsq")) {
    b <- th[[t]]; se <- sqrt(V[t, t])
    put("linktest", "link", t, "b", b); put("linktest", "link", t, "se", se)
    put("linktest", "link", t, "stat", b / se); put("linktest", "link", t, "p", 2 * pnorm(-abs(b / se)))
  }
}
vtype <- function(cs) if (cs == "oim") "oim" else if (cs == "cluster") "cluster" else "robust"
wts <- function(d, cs) if (cs == "pw") d$w else rep(1, nrow(d))
design <- function(d) cbind(`_cons` = 1, x1 = d$x1, x2 = d$x2, f1_2 = as.numeric(d$f1 == 2), f1_3 = as.numeric(d$f1 == 3))
X2 <- function(eta) cbind(`_cons` = 1, `_hat` = eta, `_hatsq` = eta^2)

# ---- fractional ---------------------------------------------------------------
fr <- rd("sim_fractional.dta"); Xf <- design(fr)
for (link in c("logit", "probit")) for (cs in c("robust", "cluster", "pw")) {
  key <- list(model = paste0("fracreg_", link), case = cs, spec = "bundled")
  w <- wts(fr, cs)
  f <- tm_bern_fit(Xf, fr$stock_share, w, link)
  g <- tm_bern_fit(X2(drop(Xf %*% f$th)), fr$stock_share, w, link)
  post(g$th, tm_ml_vcov(g$Hi, g$S, vtype(cs), fr$cluster_id))
}
# ---- count ----------------------------------------------------------------------
cn <- rd("sim_count.dta"); Xc <- design(cn); off <- log(cn$months_observed)
for (m in c("poisson", "nb2")) for (cs in c("oim", "robust", "cluster", "pw")) {
  key <- list(model = m, case = cs, spec = "bundled")
  w <- wts(cn, cs)
  f <- tm_cnt_fit(Xc, cn$late_payments, off, w, m)
  Z <- X2(drop(Xc %*% f$th[1:ncol(Xc)]) + off)
  g <- tm_cnt_fit(Z, cn$late_payments, rep(0, nrow(cn)), w, m)
  th <- setNames(g$th[1:3], colnames(Z))
  V <- cnt_vcov(g, vtype(cs), cn$cluster_id)[1:3, 1:3]; dimnames(V) <- list(colnames(Z), colnames(Z))
  post(th, V)
}
# ---- Tobit family ---------------------------------------------------------------
lim_case <- function(model, X, rowfun, d, cs) {
  key <<- list(model = model, case = cs, spec = "bundled")
  w <- wts(d, cs)
  f <- lim_fit(X, rowfun(w)); stopifnot(f$converged)
  Z <- X2(drop(X %*% f$th[1:ncol(X)]))
  g <- lim_fit(Z, rowfun(w)); stopifnot(g$converged)
  V <- lim_vcov(g, vtype(cs), d$cluster_id)
  post(g$th, V)
}
tb <- rd("sim_tobit.dta"); Xt <- design(tb)
tr <- rd("sim_truncated.dta"); Xr <- design(tr)
od <- rd("sim_ordinal.dta"); Xo <- design(od)[, -1]
for (cs in c("oim", "robust", "cluster", "pw")) {
  lim_case("tobit", Xt, function(w) lim_rows(tb$contrib_pct, "tobit", 0, 15, w = w), tb, cs)
  lim_case("interval", Xt, function(w) lim_rows(NULL, "interval", w = w, lo = tb$contrib_lo, hi = tb$contrib_hi), tb, cs)
  lim_case("truncated", Xr, function(w) lim_rows(tr$assets_k, "truncated", 250, NULL, w = w), tr, cs)
  for (link in c("logit", "probit")) {
    key <- list(model = paste0("o", link), case = cs, spec = "bundled")
    w <- wts(od, cs)
    f <- tm_ord_fit(Xo, od$y_ord, w, link)
    eta <- drop(Xo %*% f$th[colnames(Xo)])
    Z <- cbind(`_hat` = eta, `_hatsq` = eta^2)
    g <- tm_ord_fit(Z, od$y_ord, w, link)
    post(g$th, tm_ml_vcov(g$Hi, g$S, vtype(cs), od$cluster_id))
  }
}
# ---- Poisson's goodness of fit, a non-integer outcome ------------------------------
tc <- rd("sim_terms_count.dta"); Xn <- design(tc)
key <- list(model = "poisson", case = "oim", spec = "nonint")
f <- tm_cnt_fit(Xn, tc$ynonint, rep(0, nrow(tc)), rep(1, nrow(tc)), "poisson")
mu <- exp(drop(Xn %*% f$th[1:ncol(Xn)])); y <- tc$ynonint; df <- nrow(tc) - ncol(Xn)
D <- 2 * sum(ifelse(y > 0, y * log(y / mu), 0) - (y - mu)); X2s <- sum((y - mu)^2 / mu)
put("count", "gof", "", "chi2_d", D); put("count", "gof", "", "p_d", pchisq(D, df, lower.tail = FALSE))
put("count", "gof", "", "chi2_p", X2s); put("count", "gof", "", "p_p", pchisq(X2s, df, lower.tail = FALSE))
put("count", "gof", "", "df", df)

mm <- do.call(rbind, acc$v)
out <- data.frame(family = mm[, 1], model = mm[, 2], case = mm[, 3], spec = mm[, 4], block = mm[, 5], eq = "", term = mm[, 6], col = "",
                  quantity = mm[, 7], value = as.numeric(mm[, 8]), stringsAsFactors = FALSE)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out, target)
cat("wrote", target, ":", nrow(out), "rows\n")
validation_lib_check("Script 91b")
