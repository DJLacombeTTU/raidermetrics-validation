# 88b_r_limreg_diag.R
#
# The R references for the Tobit family's heteroskedasticity test and
# conditional-moment statistic (DIAGNOSTICS_SPEC.md, Sections 4.1 and 4.2;
# pipeline 88): every spec, case and block of 88_stata_limreg_diag.do,
# computed independently of the module and of Stata. The interval log
# likelihood with ln sigma_i = s + z_i' gamma (Section 4.1; z the model's
# columns), written here: each row's contribution and its derivatives in
# (mu, ln sigma); the fit by Newton's method on the analytic score, its
# Hessian by numDeriv's Richardson Jacobian of the score, to a step below
# 1e-11; the variances
#   oim       (-H)^-1
#   robust    n/(n - 1) (-H)^-1 (sum_i w_i^2 s_i s_i') (-H)^-1
#   cluster   G/(G - 1) (-H)^-1 (sum_g S_g S_g') (-H)^-1, S_g the cluster
#             sums of w_i s_i
# (Stata's multipliers for maximum likelihood, CONVENTIONS 3), w the
# probability weights (1 without). The LR statistic from the two log
# likelihoods; the Wald statistic of gamma. The CM statistic: n R^2
# (uncentered) of 1 on [x_i dl_i/dmu, dl_i/dln sigma, m3_i, m4_i] at the
# homoskedastic estimate (Section 4.2).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/88b_r_limreg_diag.R
#
# Reads   validation/data/sim_tobit.dta, sim_terms_tobit.dta; <datadir>/
#         sim_diag_tobit.dta (script 87a), <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_diag_limreg.rds (the long form of terms_r_lib.R);
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference

source("validation/r_validation_lib.R")
validation_lib_use("Script 88b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_limreg.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
rd <- function(dir, f) as.data.frame(haven::zap_labels(haven::read_dta(file.path(dir, f))))

acc <- new.env(); acc$v <- list()
key <- list()
put <- function(block, quantity, value) acc$v[[length(acc$v) + 1]] <- c(key$model, key$case, key$spec, block, quantity, sprintf("%.17g", value))

# ---- the interval log likelihood -------------------------------------------
# rows: lo, hi (NA = open; lo == hi a point). Returns each row's ll and its
# derivatives in mu and in ln sigma, and the moment contributions m3, m4.
rows_terms <- function(mu, ls, lo, hi) {
  sg <- exp(ls)
  pt <- !is.na(lo) & !is.na(hi) & lo == hi
  n <- length(mu)
  ll <- dm <- dl <- m3 <- m4 <- numeric(n)
  u <- (hi[pt] - mu[pt]) / sg[pt]
  ll[pt] <- dnorm(u, log = TRUE) - ls[pt]; dm[pt] <- u / sg[pt]; dl[pt] <- u^2 - 1; m3[pt] <- u^3; m4[pt] <- u^4 - 3
  iv <- !pt
  zl <- ifelse(is.na(lo[iv]), -Inf, (lo[iv] - mu[iv]) / sg[iv]); zu <- ifelse(is.na(hi[iv]), Inf, (hi[iv] - mu[iv]) / sg[iv])
  lp <- ifelse(zl > 0, log(pnorm(zl, lower.tail = FALSE) - pnorm(zu, lower.tail = FALSE)), log(pnorm(zu) - pnorm(zl)))
  P <- exp(lp)
  fl <- ifelse(is.finite(zl), dnorm(zl), 0); fu <- ifelse(is.finite(zu), dnorm(zu), 0)
  zl0 <- ifelse(is.finite(zl), zl, 0); zu0 <- ifelse(is.finite(zu), zu, 0)
  ll[iv] <- lp; dm[iv] <- (fl - fu) / (sg[iv] * P); dl[iv] <- (zl0 * fl - zu0 * fu) / P
  m3[iv] <- ((zl0^2 + 2) * fl - (zu0^2 + 2) * fu) / P
  m4[iv] <- ((zl0^3 + 3 * zl0) * fl - (zu0^3 + 3 * zu0) * fu) / P
  list(ll = ll, dm = dm, dl = dl, m3 = m3, m4 = m4)
}
mk <- function(X, Z, lo, hi, w) {
  k <- ncol(X); q <- if (is.null(Z)) 0 else ncol(Z)
  S1 <- if (q) cbind(1, Z) else matrix(1, nrow(X), 1)
  ev <- function(th) {
    r <- rows_terms(drop(X %*% th[1:k]), drop(S1 %*% th[(k + 1):(k + 1 + q)]), lo, hi)
    r$S <- cbind(X * r$dm, S1 * r$dl)
    r
  }
  list(k = k, q = q, X = X, S1 = S1, w = w, ev = ev,
       ll = function(th) sum(w * ev(th)$ll), g = function(th) colSums(w * ev(th)$S))
}
fit <- function(m, start) {
  th <- start
  for (it in 1:200) {
    g <- m$g(th)
    H <- numDeriv::jacobian(m$g, th, method = "Richardson")
    H <- (H + t(H)) / 2
    step <- solve(-H, g)
    l0 <- m$ll(th); t <- 1
    while (m$ll(th + t * step) < l0 - 1e-10 && t > 1e-8) t <- t / 2
    th <- th + t * step
    if (max(abs(t * step)) < 1e-11) break
  }
  H <- numDeriv::jacobian(m$g, th, method = "Richardson"); H <- (H + t(H)) / 2
  list(th = th, ll = m$ll(th), H = H, it = it)
}
vcov_of <- function(m, f, type, cl = NULL) {
  Hi <- solve(-f$H)
  if (type == "oim") return(Hi)
  S <- m$w * m$ev(f$th)$S
  n <- nrow(S)
  if (type == "robust") return(n / (n - 1) * Hi %*% crossprod(S) %*% Hi)
  Sg <- rowsum(S, cl); G <- nrow(Sg)
  G / (G - 1) * Hi %*% crossprod(Sg) %*% Hi
}
start_of <- function(X, lo, hi, q) {           # least squares on each row's value or finite bound
  yy <- ifelse(!is.na(lo) & !is.na(hi), (lo + hi) / 2, ifelse(is.na(lo), hi, lo))
  b <- qr.coef(qr(X), yy); e <- yy - drop(X %*% b)
  c(b, log(sqrt(mean(e^2))), rep(0, q))
}
cm_stat <- function(m, th) {
  r <- m$ev(th)
  G <- cbind(r$S, r$m3, r$m4)
  sum(qr.fitted(qr(G), rep(1, nrow(G)))^2)
}

# ---- one spec ---------------------------------------------------------------
dspec <- function(spec, model, d, lo, hi, cols) {
  X <- cbind(1, as.matrix(d[, cols])); Z <- as.matrix(d[, cols]); q <- length(cols)
  one <- rep(1, nrow(d))
  m0 <- mk(X, NULL, lo, hi, one); f0 <- fit(m0, start_of(X, lo, hi, 0))
  m1 <- mk(X, Z, lo, hi, one); f1 <- fit(m1, c(f0$th, rep(0, q)))
  key <<- list(model = model, case = "oim", spec = spec)
  lr <- 2 * (f1$ll - f0$ll)
  put("het", "ll_hom", f0$ll); put("het", "ll_het", f1$ll); put("het", "lr", lr); put("het", "df", q)
  put("het", "p", pchisq(lr, q, lower.tail = FALSE))
  put("cm", "cm", cm_stat(m0, f0$th)); put("cm", "N", nrow(d))
  gi <- (ncol(X) + 2):(ncol(X) + 1 + q)
  for (cs in c("robust", "cluster", "pw")) {
    key <<- list(model = model, case = cs, spec = spec)
    if (cs == "pw") {
      mw0 <- mk(X, NULL, lo, hi, d$w); fw0 <- fit(mw0, f0$th)
      mw <- mk(X, Z, lo, hi, d$w); fw <- fit(mw, c(fw0$th, rep(0, q)))
      V <- vcov_of(mw, fw, "robust"); th <- fw$th
    } else {
      V <- vcov_of(m1, f1, cs, d$cluster_id); th <- f1$th
    }
    W <- drop(t(th[gi]) %*% solve(V[gi, gi]) %*% th[gi])
    put("het", "chi2", W); put("het", "df", q); put("het", "p", pchisq(W, q, lower.tail = FALSE))
  }
}
add_f <- function(d) { d$f1_2 <- as.numeric(d$f1 == 2); d$f1_3 <- as.numeric(d$f1 == 3); d }
bounds <- function(y, a, b) list(lo = ifelse(y <= a, NA, y), hi = ifelse(y >= b, NA, y))
c4 <- c("x1", "x2", "f1_2", "f1_3")

tb <- add_f(rd("validation/data", "sim_tobit.dta"))
bt <- bounds(tb$contrib_pct, 0, 15)
dspec("tobit", "tobit", tb, bt$lo, bt$hi, c4)
dspec("band", "interval", tb, tb$contrib_lo, tb$contrib_hi, c4)
tt <- add_f(rd("validation/data", "sim_terms_tobit.dta"))
tt$x1x2 <- tt$x1 * tt$x2; tt$lninc <- log(tt$income)
bt <- bounds(tt$ycens, 0, 4)
dspec("terms", "tobit", tt, bt$lo, bt$hi, c("x1", "x2", "x1x2", "lninc", "f1_2", "f1_3"))
dg <- add_f(rd(datadir, "sim_diag_tobit.dta"))
for (s in c("dhet", "dskew", "dnorm")) {
  y <- dg[[switch(s, dhet = "yhet", dskew = "yskew", dnorm = "ynorm")]]
  bt <- bounds(y, 0, 10)
  dspec(s, "tobit", dg, bt$lo, bt$hi, c4)
}
# ll0: censored at 0 only
X <- cbind(1, as.matrix(tb[, c4])); lo <- ifelse(tb$contrib_pct <= 0, NA, tb$contrib_pct); hi <- ifelse(tb$contrib_pct <= 0, 0, tb$contrib_pct)
m0 <- mk(X, NULL, lo, hi, rep(1, nrow(tb))); f0 <- fit(m0, start_of(X, lo, hi, 0))
key <- list(model = "tobit", case = "oim", spec = "ll0")
put("cm", "cm", cm_stat(m0, f0$th)); put("cm", "N", nrow(tb))

mm <- do.call(rbind, acc$v)
out <- data.frame(family = "limreg", model = mm[, 1], case = mm[, 2], spec = mm[, 3], block = mm[, 4], eq = "", term = "", col = "",
                  quantity = mm[, 5], value = as.numeric(mm[, 6]), stringsAsFactors = FALSE)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out, target)
cat("wrote", target, ":", nrow(out), "rows\n")
validation_lib_check("Script 88b")
