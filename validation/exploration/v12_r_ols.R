# v12_r_ols.R
#
# Exploratory, for phase V1 of version 1.2.0: the R check of
# v12_stata_ols.do (DIAGNOSTICS_SPEC.md Section 10, Q-L1 to Q-L6). It
# recomputes every statistic Stata gave, by hand from the formulas of
# Section 3 and of Stata's ado files (transcribed in Section 10.1), and with
# lmtest and shapiro.test(), and prints the largest relative difference of
# each. Nothing it writes is a reference file; it writes only to V12_OUT.
# Stata's estat imtest, estat vif and estat ovtest hold intermediate results
# as float (their ado source), so their differences from these double
# computations are expected near float precision (about 1e-7 relative).
# Run from the repository root, after v12_stata_ols.do:
#   $env:V12_OUT = "...\v1_work\explore"; Rscript validation/exploration/v12_r_ols.R
# Reads   <V12_OUT>/v12_stata_ols.dta, v12_ols_norm_data.csv;
#         validation/data/sim_ols_pw.csv, sim_terms_ols.csv
# Writes  <V12_OUT>/v12_r_ols.csv  (section, case, quantity, stata, r, reldiff)

source("validation/r_validation_lib.R")
validation_lib_use("v12_r_ols.R", c("haven"))
out <- Sys.getenv("V12_OUT")
if (!nzchar(out)) stop("V12_OUT is not set")
st <- as.data.frame(haven::read_dta(file.path(out, "v12_stata_ols.dta")))
sv <- function(sec, case, q) {
  v <- st$value[st$section == sec & st$case == case & st$quantity == q]
  if (length(v) != 1) NA_real_ else v
}
res <- list()
cmp <- function(sec, case, q, r) {
  s <- sv(sec, case, q)
  rel <- if (is.na(s) && is.na(r)) 0 else abs(s - r) / max(abs(s), 1e-300)
  res[[length(res) + 1]] <<- data.frame(section = sec, case = case, quantity = q, stata = s, r = r, reldiff = rel)
}
f1lev <- c("Low income", "Middle income", "High income")

# ---- the statistics, by hand -------------------------------------------
nr2 <- function(y, Z, w = NULL) {           # N * R^2 of y on [1, Z] (weighted R^2 with weights)
  f <- if (is.null(w)) lm(y ~ Z) else lm(y ~ Z, weights = w)
  r2 <- if (is.null(w)) summary(f)$r.squared else {
    yb <- sum(w * y) / sum(w); 1 - sum(w * residuals(f)^2) / sum(w * (y - yb)^2) }
  c(stat = length(y) * r2, df = f$rank - 1)
}
bp <- function(fit, Z, w = NULL) {          # Koenker's n R^2 (Stata scales e^2 by rss/N: no effect on R^2)
  e <- residuals(fit)
  nr2(e^2, Z, w)
}
white <- function(fit) {                    # e^2 on X, its squares and products; lm() drops the collinear ones
  X <- model.matrix(fit)[, -1, drop = FALSE]
  X <- X[, !is.na(coef(fit))[-1], drop = FALSE]
  P <- NULL
  for (i in seq_len(ncol(X))) for (j in seq_len(i)) P <- cbind(P, X[, i] * X[, j])
  e <- residuals(fit)
  nr2(e^2, cbind(X, P))
}
vifs <- function(fit, w = NULL) {
  X <- model.matrix(fit)[, -1, drop = FALSE]
  X <- X[, !is.na(coef(fit))[-1], drop = FALSE]
  sapply(seq_len(ncol(X)), function(j) {
    y <- X[, j]
    f <- if (is.null(w)) lm(y ~ X[, -j]) else lm(y ~ X[, -j], weights = w)
    r2 <- if (is.null(w)) summary(f)$r.squared else {
      yb <- sum(w * y) / sum(w); 1 - sum(w * residuals(f)^2) / sum(w * (y - yb)^2) }
    1 / (1 - r2)
  })
}
reset <- function(fit, w = NULL, robust = FALSE) {  # powers 2 to 4 of the standardized fitted values
  yh <- fitted(fit)
  z <- (yh - mean(yh)) / sd(yh)
  X <- model.matrix(fit)
  X <- X[, !is.na(coef(fit)), drop = FALSE]
  y <- model.response(model.frame(fit))
  Xa <- cbind(X, z^2, z^3, z^4)
  fa <- if (is.null(w)) lm.fit(Xa, y) else lm.wfit(Xa, y, w)
  q <- sum(!is.na(fa$coefficients[ncol(X) + 1:3]))
  if (q == 0) return(c(F = NA, df = 0, df_r = NA))
  keep <- !is.na(fa$coefficients)
  Xk <- Xa[, keep]; b <- fa$coefficients[keep]; e <- fa$residuals
  n <- nrow(Xk); k <- ncol(Xk)
  idx <- (ncol(X) + 1):k
  if (!robust) {                            # the nested-model F, from the residual sums of squares
    ww <- if (is.null(w)) rep(1, n) else w
    fr <- lm.wfit(X, y, ww)
    rss_u <- sum(ww * e^2); rss_r <- sum(ww * fr$residuals^2)
    Fst <- ((rss_r - rss_u) / length(idx)) / (rss_u / (n - k))
  } else {                                  # Stata's pweight VCE: HC1 with the weights
    B <- chol2inv(qr.R(qr(Xk * sqrt(w)))); M <- crossprod(Xk * (w * e))
    V <- n / (n - k) * B %*% M %*% B
    bb <- b[idx]
    Fst <- drop(t(bb) %*% solve(V[idx, idx]) %*% bb) / length(idx)
  }
  c(F = Fst, df = length(idx), df_r = n - k)
}
# sk() removed in 1.4.1 (2026-12-05); this script is not run again (PATCH_1_4_1_SPEC.md, Section 7)

alltests <- function(sec, case, fit, Zrhs, w = NULL, robust_reset = FALSE, what = c("bp", "white", "vif", "reset")) {
  if ("bp" %in% what) {
    b1 <- bp(fit, fitted(fit), w); cmp(sec, case, "bp_fit_chi2", b1[["stat"]]); cmp(sec, case, "bp_fit_df", b1[["df"]])
    b2 <- bp(fit, Zrhs, w); cmp(sec, case, "bp_rhs_chi2", b2[["stat"]]); cmp(sec, case, "bp_rhs_df", b2[["df"]])
  }
  if ("white" %in% what) { wt <- white(fit); cmp(sec, case, "white_chi2", wt[["stat"]]); cmp(sec, case, "white_df", wt[["df"]]) }
  if ("vif" %in% what) { v <- vifs(fit, w); for (j in seq_along(v)) cmp(sec, case, paste0("vif_", j), v[j]) }
  if ("reset" %in% what) {
    r <- reset(fit, w, robust_reset)
    cmp(sec, case, "reset_F", r[["F"]]); cmp(sec, case, "reset_df", r[["df"]]); cmp(sec, case, "reset_df_r", r[["df_r"]])
  }
}
normtests <- function(sec, case, e, w = NULL, sw = TRUE) {
  a <- sk(e, w, TRUE); b <- sk(e, w, FALSE)
  cmp(sec, case, "sk_p_skew", a[["p_skew"]]); cmp(sec, case, "sk_p_kurt", a[["p_kurt"]]); cmp(sec, case, "sk_p_chi2", a[["p_chi2"]])
  cmp(sec, case, "skna_chi2", b[["chi2"]]); cmp(sec, case, "skna_p_chi2", b[["p_chi2"]])
  if (sw) { s <- shapiro.test(e); cmp(sec, case, "sw_W", unname(s$statistic)); cmp(sec, case, "sw_p", s$p.value) }
}

# ---- Q-L1, Q-L2 ----------------------------------------------------------
d <- read.csv("validation/data/sim_ols_pw.csv")
d$f1 <- factor(d$f1, levels = f1lev)
fit <- lm(y ~ x1 + x2 + f1, data = d)
Zr <- model.matrix(fit)[, -1]
alltests("se", "classical", fit, Zr)
normtests("se", "classical", residuals(fit))
for (case in c("robust", "cluster", "hc3")) alltests("se", case, fit, Zr,
  what = if (case == "hc3") c("bp", "white", "vif", "reset") else if (case == "robust") c("white", "vif", "reset") else c("vif", "reset"))
fw <- lm(y ~ x1 + x2 + f1, data = d, weights = w)
alltests("wt", "pw", fw, Zr, w = d$w, robust_reset = TRUE, what = c("vif", "reset"))
normtests("wt", "pw", residuals(fw), w = d$w, sw = FALSE)
alltests("wt", "aw", fw, Zr, w = d$w, what = c("bp", "vif", "reset"))
normtests("wt", "aw", residuals(fw), w = d$w, sw = FALSE)

# ---- Q-L3 ----------------------------------------------------------------
nd <- read.csv(file.path(out, "v12_ols_norm_data.csv"))
for (n in c(3, 4, 7, 8, 19, 20, 2000)) normtests("n", paste0("n", n), nd$e_cl[nd$n == 2000][seq_len(n)])
for (n in c(2001, 5000)) normtests("n", paste0("n", n), nd$e_cl[nd$n == n])

# ---- Q-L4 to Q-L6 --------------------------------------------------------
t <- read.csv("validation/data/sim_terms_ols.csv")
t$f1 <- factor(t$f1, levels = c("Low", "Mid", "High"))   # the order of the .dta's value labels (74a)
st_levels <- levels(t$f1)
# the columns in Stata's order: x1 x2 c.x1#c.x1 c.x1#c.x2 2.f1 3.f1 2.f1#c.x2 3.f1#c.x2
Xt <- with(t, cbind(x1 = x1, x2 = x2, x1sq = x1^2, x1x2 = x1 * x2, f1_2 = as.numeric(f1 == "Mid"),
                    f1_3 = as.numeric(f1 == "High"), f1_2x2 = (f1 == "Mid") * x2, f1_3x2 = (f1 == "High") * x2))
ft <- lm(t$y ~ Xt)
alltests("trm", "terms", ft, Xt)
t$x1dup <- 2 * t$x1
fc <- lm(y ~ x1 + x2 + x1dup + f1, data = t)
alltests("trm", "collinear", fc, model.matrix(fc)[, -1][, !is.na(coef(fc))[-1]])
f2 <- lm(y ~ treat, data = t)
r2v <- reset(f2); cmp("rst", "twovalued", "reset_df", r2v[["df"]])
t$x1big <- t$x1 * 1e8
fs <- lm(y ~ x1big + x2 + f1, data = t)
alltests("rst", "scaled", fs, model.matrix(fs)[, -1], what = c("reset"))
fl <- lm(log(ypos) ~ x1 + x2 + f1, data = t)
alltests("tr", "log", fl, model.matrix(fl)[, -1]); normtests("tr", "log", residuals(fl))
fi <- lm(asinh(yihs) ~ x1 + x2 + f1, data = t)
alltests("tr", "ihs", fi, model.matrix(fi)[, -1]); normtests("tr", "ihs", residuals(fi))

tab <- do.call(rbind, res)
write.csv(tab, file.path(out, "v12_r_ols.csv"), row.names = FALSE)
cat("terms data f1 levels:", paste(st_levels, collapse = ", "), "\n")
cat("compared", nrow(tab), "values; largest relative difference by quantity group:\n")
tab$group <- sub("_[0-9]+$", "", tab$quantity)
agg <- aggregate(reldiff ~ section + group, data = tab, FUN = function(x) max(x, na.rm = TRUE), na.action = na.pass)
print(agg[order(-agg$reldiff), ], row.names = FALSE)
validation_lib_check("v12_r_ols.R")
