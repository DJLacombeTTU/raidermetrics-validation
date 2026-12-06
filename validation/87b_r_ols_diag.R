# 87b_r_ols_diag.R
#
# The R references for Linear Regression's diagnostics (DIAGNOSTICS_SPEC.md,
# Sections 3 and 5.5; pipeline 87): every spec, case and block of
# 87_stata_ols_diag.do, computed independently of the module and of Stata,
# by hand from the definitions (Section 3; the formulas of Section 10.1):
#   bp_fit, bp_rhs  n R^2 of the squared residuals on [1, the fitted values]
#                   or [1, the regressors] (Koenker 1981), df the rank less 1
#   white           n R^2 of the squared residuals on [1, the regressors,
#                   their squares and pairwise products], collinear columns
#                   dropped by a pivoted QR (lm()'s tolerance), df its rank - 1
#   vif             1 / (1 - R_j^2), each column on the others (weighted R^2
#                   with weights); and the mean
#   reset           the 2nd to 4th powers of the standardized fitted values:
#                   the nested-model F unweighted; with probability weights
#                   the Wald F with the weights' HC1 variance,
#                   n/(n - k) B (sum w_i^2 e_i^2 x_i x_i') B, B = (X'WX)^-1
#   sk, sk_na       the skewness and kurtosis test (D'Agostino, Belanger and
#                   D'Agostino 1990) with and without Royston's (1991)
#                   adjustment, for n >= 8
#   sw              Shapiro-Wilk by Royston's algorithm (1992, 1995), written
#                   here, so that the case above 5,000 rows, where R's
#                   shapiro.test() stops, has a reference (V1-B); the exact
#                   p-value at n = 3
#   qq              the i-th smallest residual (y) against mean + sd
#                   qnorm(i/(n + 1)) (x)
# Cross-checks, reported, not references: lmtest::bptest(studentize = TRUE),
# lmtest::resettest(power = 2:4, type = "fitted") and shapiro.test() (n up
# to 5,000).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/87b_r_ols_diag.R
#
# Reads   validation/data/sim_ols_pw.dta, sim_terms_ols.dta; <datadir>/
#         sim_diag_ols.dta, sim_diag_ols_big.dta (script 87a), <datadir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/data
# Writes  <refdir>/r_diag_ols.rds (the long form of terms_r_lib.R); <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/87b_r_ols_crosscheck.csv
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR
#         is set)

source("validation/r_validation_lib.R")
validation_lib_use("Script 87b", c("haven", "lmtest"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_ols.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
rd <- function(dir, f) as.data.frame(haven::zap_labels(haven::read_dta(file.path(dir, f))))

# ---- the long form ------------------------------------------------------
acc <- new.env(); acc$v <- list()
key <- list()
put <- function(block, term, quantity, value) acc$v[[length(acc$v) + 1]] <- c(key$case, key$spec, block, term, quantity, sprintf("%.17g", value))
xc <- list()
add_xc <- function(spec, item, ref, other) xc[[length(xc) + 1]] <<- data.frame(spec = spec, item = item, reference = ref, crosscheck = other,
                                                                               reldiff = abs(ref - other) / max(abs(ref), 1e-300))

# ---- the pieces ----------------------------------------------------------
ols <- function(X, y, w = NULL) {             # X with an intercept column
  f <- if (is.null(w)) lm.fit(X, y) else lm.wfit(X, y, w)
  list(b = f$coefficients, e = f$residuals, yh = y - f$residuals, X = X, y = y, w = w, rank = f$rank)
}
nr2 <- function(z, Z) {                       # n R^2 and rank - 1 of z on [1, Z]
  A <- cbind(1, Z)
  q <- qr(A, tol = 1e-7)
  r <- qr.resid(q, z)
  r2 <- 1 - sum(r^2) / sum((z - mean(z))^2)
  c(stat = length(z) * r2, df = q$rank - 1)
}
wr2 <- function(z, Z, w) {                    # weighted R^2 of z on [1, Z]
  f <- lm.wfit(cbind(1, Z), z, w)
  zb <- sum(w * z) / sum(w)
  1 - sum(w * f$residuals^2) / sum(w * (z - zb)^2)
}
# The skewness and kurtosis test (D'Agostino, Belanger and D'Agostino 1990)
# and Royston's (1991c) adjustment, written out formula by formula in the
# notation of [R] sktest, "Methods and formulas" (Stata 19 [R] manual,
# pp. 2901-2903), with g1 and b2 the coefficients of [R] summarize,
# "Methods and formulas" (p. 3012): m_r = sum((x - mean)^r) / n. adjust =
# TRUE gives the two p-values and the adjusted chi-squared (2 df) with its
# p-value; FALSE gives K^2 = Z1^2 + Z2^2 and its p-value. Rewritten in
# 1.4.1 (phase Q1) from those sources. Script 94 evaluates this assignment
# alone, so everything it uses is defined inside it.
sk_test <- function(x, adjust) {
  n <- length(x)
  xbar <- sum(x) / n
  m2 <- sum((x - xbar)^2) / n
  m3 <- sum((x - xbar)^3) / n
  m4 <- sum((x - xbar)^4) / n
  g1 <- m3 * m2^(-3 / 2)
  b2 <- m4 * m2^(-2)
  # the test of skewness
  Y <- g1 * ((n + 1) * (n + 3) / (6 * (n - 2)))^(1 / 2)
  beta2_g1 <- 3 * (n^2 + 27 * n - 70) * (n + 1) * (n + 3) / ((n - 2) * (n + 5) * (n + 7) * (n + 9))
  W2 <- -1 + (2 * (beta2_g1 - 1))^(1 / 2)
  alpha <- (2 / (W2 - 1))^(1 / 2)
  W <- W2^(1 / 2)
  Z1 <- 1 / sqrt(log(W)) * log(Y / alpha + ((Y / alpha)^2 + 1)^(1 / 2))
  # the test of kurtosis
  E_b2 <- 3 * (n - 1) / (n + 1)
  var_b2 <- 24 * n * (n - 2) * (n - 3) / ((n + 1)^2 * (n + 3) * (n + 5))
  X <- (b2 - E_b2) / sqrt(var_b2)
  sqrt_beta1_b2 <- 6 * (n^2 - 5 * n + 2) / ((n + 7) * (n + 9)) * (6 * (n + 3) * (n + 5) / (n * (n - 2) * (n - 3)))^(1 / 2)
  beta1_b2 <- sqrt_beta1_b2^2
  A <- 6 + 8 / sqrt_beta1_b2 * (2 / sqrt_beta1_b2 + (1 + 4 / beta1_b2)^(1 / 2))
  Z2 <- 1 / sqrt(2 / (9 * A)) * ((1 - 2 / (9 * A)) - ((1 - 2 / A) / (1 + X * sqrt(2 / (A - 4))))^(1 / 3))
  # the omnibus statistic and, by default, Royston's adjustment
  K2 <- Z1^2 + Z2^2
  if (!adjust) return(c(chi2 = K2, p = exp(-K2 / 2)))       # the chi-squared(2) upper tail
  Zc <- -qnorm(exp(-K2 / 2))
  Zt <- 0.55 * n^0.2 - 0.21
  a1 <- (-5 + 3.46 * log(n)) * exp(-1.37 * log(n))
  b1 <- 1 + (0.854 - 0.148 * log(n)) * exp(-0.55 * log(n))
  a2 <- a1 - 2.13 / (1 - 2.37 * log(n)) * Zt
  b2r <- 2.13 / (1 - 2.37 * log(n)) + b1
  if (Zc < -1) {
    Z <- Zc
  } else if (Zc < Zt) {
    Z <- a1 + b1 * Zc
  } else {
    Z <- a2 + b2r * Zc
  }
  P <- pnorm(Z, lower.tail = FALSE)                          # 1 - Phi(Z)
  K2adj <- -2 * log(P)
  c(p_skew = 2 * pnorm(-abs(Z1)), p_kurt = 2 * pnorm(-abs(Z2)), chi2 = K2adj, p = exp(-K2adj / 2))
}
# Royston's Shapiro-Wilk (1992 coefficients, 1995 remark AS R94), the
# coefficients of the sorted sample from m_i = qnorm((i - 3/8)/(n + 1/4)),
# with the exact p-value at n = 3, after
# R's own implementation, src/library/stats/src/swilk.c (Copyright (C)
# 2000-2016 The R Core Team; GPL-2 or later; fetched at R 4.5.3, svn tag
# R-4-5-3), which is based on Royston's Algorithm AS R94 (Royston 1995,
# Applied Statistics 44: 547-551; the coefficients of Royston 1992). This
# code follows swilk.c's steps and constants; compared with it in 1.4.1's
# Q0 (PATCH_1_4_1_SPEC.md, Section 3.1).
sw_test <- function(x) {
  x <- sort(x); n <- length(x)
  m <- qnorm((seq_len(n) - 0.375) / (n + 0.25))
  if (n == 3) {
    a <- sqrt(0.5) * c(-1, 0, 1)
  } else {
    summ2 <- sum((m - mean(m))^2)
    u <- 1 / sqrt(n)
    A1 <- m[n] / sqrt(summ2) + u * (0.221157 + u * (-0.147981 + u * (-2.071190 + u * (4.434685 - u * 2.706056))))
    a <- numeric(n)
    if (n > 5) {
      A2 <- m[n - 1] / sqrt(summ2) + u * (0.042981 + u * (-0.293762 + u * (-1.752461 + u * (5.682633 - u * 3.582633))))
      fac <- sqrt((summ2 - 2 * m[n]^2 - 2 * m[n - 1]^2) / (1 - 2 * A1^2 - 2 * A2^2))
      a[3:(n - 2)] <- m[3:(n - 2)] / fac
      a[c(1, 2, n - 1, n)] <- c(-A1, -A2, A2, A1)
    } else {
      fac <- sqrt((summ2 - 2 * m[n]^2) / (1 - 2 * A1^2))
      a[2:(n - 1)] <- m[2:(n - 1)] / fac
      a[c(1, n)] <- c(-A1, A1)
    }
  }
  W <- cor(x, a)^2
  Y <- log1p(-W)
  if (n == 3) {
    P <- (6 / pi) * (asin(sqrt(W)) - asin(sqrt(0.75))); Z <- -qnorm(P)
  } else if (n <= 11) {
    gam <- n * 0.459 - 2.273
    M <- 0.5440 + n * (-0.39978 + n * (0.025054 - n * 0.0006714))
    S <- exp(1.3822 + n * (-0.77857 + n * (0.062767 - n * 0.0020322)))
    Z <- (-log(gam - Y) - M) / S; P <- pnorm(-Z)
  } else {
    L <- log(n)
    M <- -1.5861 + L * (-0.31082 + L * (-0.083751 + L * 0.0038915))
    S <- exp(-0.4803 + L * (-0.082676 + L * 0.0030302))
    Z <- (Y - M) / S; P <- pnorm(-Z)
  }
  c(W = W, z = Z, p = P)
}
norm_blocks <- function(e, spec) {
  n <- length(e)
  if (n >= 8) {
    a <- sk_test(e, TRUE); b <- sk_test(e, FALSE)
    for (q in names(a)) put("sk", "", q, a[[q]])
    for (q in names(b)) put("sk_na", "", q, b[[q]])
  }
  s <- sw_test(e)
  for (q in names(s)) put("sw", "", q, s[[q]])
  if (n <= 5000) {
    st <- shapiro.test(e)
    add_xc(spec, "sw W against shapiro.test", s[["W"]], unname(st$statistic))
    if (n > 3) add_xc(spec, "sw p against shapiro.test", s[["p"]], st$p.value)
  }
}
res_blocks <- function(f, cols, spec) {
  X <- f$X[, cols, drop = FALSE]
  e2 <- f$e^2
  b1 <- nr2(e2, f$yh); b2 <- nr2(e2, X)
  put("bp_fit", "", "chi2", b1[["stat"]]); put("bp_fit", "", "df", b1[["df"]]); put("bp_fit", "", "p", pchisq(b1[["stat"]], b1[["df"]], lower.tail = FALSE))
  put("bp_rhs", "", "chi2", b2[["stat"]]); put("bp_rhs", "", "df", b2[["df"]]); put("bp_rhs", "", "p", pchisq(b2[["stat"]], b2[["df"]], lower.tail = FALSE))
  P <- NULL
  for (i in seq_along(cols)) for (j in seq_len(i)) P <- cbind(P, X[, i] * X[, j])
  wt <- nr2(e2, cbind(X, P))
  put("white", "", "chi2", wt[["stat"]]); put("white", "", "df", wt[["df"]]); put("white", "", "p", pchisq(wt[["stat"]], wt[["df"]], lower.tail = FALSE))
  lb <- lmtest::bptest(f$y ~ X, studentize = TRUE)
  add_xc(spec, "bp_rhs against lmtest::bptest", b2[["stat"]], unname(lb$statistic))
  norm_blocks(f$e, spec)
}
vif_reset_blocks <- function(f, cols, spec, robust = FALSE) {
  X <- f$X[, cols, drop = FALSE]
  v <- vapply(seq_along(cols), function(j) {
    r2 <- if (is.null(f$w)) { q <- qr(cbind(1, X[, -j])); 1 - sum(qr.resid(q, X[, j])^2) / sum((X[, j] - mean(X[, j]))^2) }
          else wr2(X[, j], X[, -j, drop = FALSE], f$w)
    1 / (1 - r2)
  }, 0)
  for (j in seq_along(cols)) put("vif", cols[j], "vif", v[j])
  put("vif", "mean", "vif", mean(v))
  z <- (f$yh - mean(f$yh)) / sd(f$yh)
  Xa <- cbind(f$X, z^2, z^3, z^4)
  n <- nrow(Xa); k <- ncol(Xa)
  if (!robust) {
    fu <- ols(Xa, f$y, f$w)
    ww <- if (is.null(f$w)) rep(1, n) else f$w
    rss_u <- sum(ww * fu$e^2); rss_r <- sum(ww * f$e^2)
    Fst <- ((rss_r - rss_u) / 3) / (rss_u / (n - k))
    if (is.null(f$w)) {
      lr <- lmtest::resettest(f$y ~ f$X[, -1], power = 2:4, type = "fitted")
      add_xc(spec, "reset against lmtest::resettest", Fst, unname(lr$statistic))
    }
  } else {
    w <- f$w
    sc <- sqrt(colSums(Xa^2))
    Xs <- sweep(Xa, 2, sc, "/")
    Bs <- solve(crossprod(Xs * sqrt(w)))
    bs <- drop(Bs %*% crossprod(Xs, w * f$y))
    e <- f$y - drop(Xs %*% bs)
    Vs <- n / (n - k) * Bs %*% crossprod(Xs * (w * e)) %*% Bs
    idx <- (k - 2):k
    Fst <- drop(t(bs[idx]) %*% solve(Vs[idx, idx]) %*% bs[idx]) / 3
  }
  put("reset", "", "F", Fst); put("reset", "", "df", 3); put("reset", "", "df_r", n - k)
  put("reset", "", "p", pf(Fst, 3, n - k, lower.tail = FALSE))
}
qq_block <- function(e) {
  n <- length(e); s <- sort(e)
  x <- mean(e) + sd(e) * qnorm(seq_len(n) / (n + 1))
  for (i in seq_len(n)) { put("qq", as.character(i), "x", x[i]); put("qq", as.character(i), "y", s[i]) }
}
design <- function(d, cols) cbind(`(Intercept)` = 1, as.matrix(d[, cols, drop = FALSE]))
add_f <- function(d) { d$f1_2 <- as.numeric(d$f1 == 2); d$f1_3 <- as.numeric(d$f1 == 3); d }

# ---- bundled ----------------------------------------------------------------
cb <- c("x1", "x2", "f1_2", "f1_3")
d <- add_f(rd("validation/data", "sim_ols_pw.dta"))
key <- list(case = "classical", spec = "bundled")
f <- ols(design(d, cb), d$y)
res_blocks(f, cb, "bundled"); vif_reset_blocks(f, cb, "bundled"); qq_block(f$e)
key <- list(case = "pw", spec = "bundled")
vif_reset_blocks(ols(design(d, cb), d$y, d$w), cb, "bundled", robust = TRUE)

# ---- terms --------------------------------------------------------------------
t <- add_f(rd("validation/data", "sim_terms_ols.dta"))
t$x1sq <- t$x1^2; t$x1x2 <- t$x1 * t$x2; t$f1_2x2 <- t$f1_2 * t$x2; t$f1_3x2 <- t$f1_3 * t$x2
t$lninc <- log(t$income); t$ihsw <- asinh(t$wealth)
ct <- c("x1", "x2", "x1sq", "x1x2", "f1_2", "f1_3", "f1_2x2", "f1_3x2", "lninc", "ihsw")
key <- list(case = "classical", spec = "terms")
f <- ols(design(t, ct), t$y); res_blocks(f, ct, "terms"); vif_reset_blocks(f, ct, "terms")
for (s in c("logy", "ihsy")) {
  key <- list(case = "classical", spec = s)
  yt <- if (s == "logy") log(t$ypos) else asinh(t$yihs)
  f <- ols(design(t, cb), yt); res_blocks(f, cb, s); vif_reset_blocks(f, cb, s)
}

# ---- diag, big, small n ----------------------------------------------------------
dd <- add_f(rd(datadir, "sim_diag_ols.dta"))
key <- list(case = "classical", spec = "diag")
f <- ols(design(dd, cb), dd$y); res_blocks(f, cb, "diag"); vif_reset_blocks(f, cb, "diag"); qq_block(f$e)
key <- list(case = "pw", spec = "diag")
vif_reset_blocks(ols(design(dd, cb), dd$y, dd$w), cb, "diag", robust = TRUE)
db <- add_f(rd(datadir, "sim_diag_ols_big.dta"))
key <- list(case = "classical", spec = "big")
norm_blocks(ols(design(db, cb), db$y)$e, "big")
for (n in c(3, 7, 8, 20)) {
  key <- list(case = "classical", spec = paste0("n", n))
  ds <- d[seq_len(n), ]
  norm_blocks(ols(design(ds, "x1"), ds$y)$e, paste0("n", n))
}

# ---- write ---------------------------------------------------------------------------
m <- do.call(rbind, acc$v)
out <- data.frame(family = "linear", model = "ols", case = m[, 1], spec = m[, 2], block = m[, 3], eq = "", term = m[, 4], col = "",
                  quantity = m[, 5], value = as.numeric(m[, 6]), stringsAsFactors = FALSE)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out, target)
x <- do.call(rbind, xc)
con <- file(file.path(outdir, "87b_r_ols_crosscheck.csv"), open = "wb"); utils::write.csv(x, con, row.names = FALSE); close(con)
cat("wrote", target, ":", nrow(out), "rows; cross-checks (reported), largest relative difference:", sprintf("%.2e", max(x$reldiff)), "\n")
print(x, row.names = FALSE, digits = 6)
validation_lib_check("Script 87b")
