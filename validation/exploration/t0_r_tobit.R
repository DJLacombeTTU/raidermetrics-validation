# t0_r_tobit.R (exploration, Phase T0)
#
# The R side of TOBIT_SPEC.md, Phase T0, on the data that
# validation/exploration/t0_stata_tobit.do draws:
#   - the general censored and truncated normal regression of
#     t0_tobit_lib.R (hand-written), its analytic score and observed
#     information checked against numerical derivatives (numDeriv);
#   - every Stata quantity (tobit, truncreg, intreg: estimates, variances,
#     log likelihoods, model tests, margins, predictions) reproduced by it;
#   - the reported comparisons: survival::survreg (the engine of
#     AER::tobit, which builds a Surv() response and calls survreg with
#     dist = "gaussian"; AER is not in the validation library), censReg and
#     truncreg;
#   - existence: the linear-programming check of t0_tobit_lib.R for censored
#     rows, the boundary sigma -> infinity, and the truncated-normal
#     condition for intercept-only fits; what each tool does;
#   - edge cases and statistics.
# Packages: haven, numDeriv, lpSolve, censReg, truncreg (and maxLik,
# miscTools) from the validation library; survival and stats from R's own
# library.
# Run from the repository root, after the do-file, with T0_OUT set to the
# do-file's folder (outside the repository):
#   $env:T0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\t0_work"
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/t0_r_tobit.R
# Reads   <T0_OUT>/t0_data.dta, <T0_OUT>/t0_stata_results.dta
# Writes  <T0_OUT>/t0_r_compare.csv   every R value against Stata's: part,
#                                     case, quantity, term, r, stata, reldif
#         <T0_OUT>/t0_r_behavior.csv  what each fit or tool did: part, case,
#                                     tool, quantity, value
#         <T0_OUT>/t0_r_derivs.csv    analytic against numerical derivatives
# The comparison uses the decision rule of CONVENTIONS 7 only as a yardstick
# (relative difference, with an absolute fallback below 1e-6); nothing here
# is a reference.

source("validation/r_validation_lib.R")
validation_lib_use("t0_r_tobit.R", c("haven", "numDeriv", "lpSolve", "censReg", "truncreg", "maxLik"))
source("validation/exploration/t0_tobit_lib.R")
suppressPackageStartupMessages({
  library(survival)
  library(censReg)
  library(truncreg)
})

out <- Sys.getenv("T0_OUT")
stopifnot(nzchar(out), dir.exists(out))
d <- as.data.frame(haven::read_dta(file.path(out, "t0_data.dta")))
st <- as.data.frame(haven::read_dta(file.path(out, "t0_stata_results.dta")))
for (v in names(d)) if (inherits(d[[v]], "haven_labelled")) d[[v]] <- as.numeric(d[[v]])
d$f1 <- factor(d$f1, levels = 1:3)
n <- nrow(d)
stopifnot(n == 2000)
cat(sprintf("%s; survival %s, censReg %s, truncreg %s, maxLik %s; data %d rows; Stata results %d rows\n", R.version.string,
            packageVersion("survival"), packageVersion("censReg"), packageVersion("truncreg"), packageVersion("maxLik"), n, nrow(st)))

cmp_rows <- list(); beh_rows <- list(); der_rows <- list()
reldif <- function(r, s) ifelse(abs(s) < 1e-6, abs(r - s), abs(r - s) / abs(s))
cmp <- function(part, case, quantity, r, s) {
  stopifnot(length(r) == length(s))
  nm <- names(s); if (is.null(nm)) nm <- names(r); if (is.null(nm)) nm <- rep("", length(r))
  cmp_rows[[length(cmp_rows) + 1]] <<- data.frame(part = part, case = case, quantity = quantity, term = nm,
                                                 r = as.numeric(r), stata = as.numeric(s), reldif = reldif(as.numeric(r), as.numeric(s)))
  invisible(max(reldif(as.numeric(r), as.numeric(s))))
}
beh <- function(part, case, tool, quantity, value) {
  beh_rows[[length(beh_rows) + 1]] <<- data.frame(part = part, case = case, tool = tool, quantity = quantity, value = paste(as.character(value), collapse = " "))
}
# Covariance matrices under CONVENTIONS 7: the diagonal by the decision rule,
# the off-diagonal on the correlation scale (judged against R's diagonal)
cmpV <- function(part, case, quantity, Vr, Vs) {
  stopifnot(identical(dim(Vr), dim(Vs)))
  dg <- reldif(diag(Vr), diag(Vs))
  sc <- sqrt(outer(diag(Vr), diag(Vr)))
  off <- abs(Vr - Vs) / sc
  diag(off) <- 0
  cmp_rows[[length(cmp_rows) + 1]] <<- data.frame(part = part, case = case, quantity = c(paste(quantity, "diagonal"), paste(quantity, "off-diagonal (correlation scale)")),
                                                 term = "max", r = NA_real_, stata = NA_real_, reldif = c(max(dg), max(off)))
}

# Stata's terms in R's names: "yl:x1" -> x1, "_cons" -> (Intercept), "2.f1"
# -> f12, "/var(e.y)" -> var, "/sigma" and "sigma:_cons" -> sigma,
# "lnsigma:_cons" -> lnsigma; base and omitted terms -> NA
skey <- function(t) {
  nm <- t
  nm[grepl("var\\(e\\.", nm)] <- "var"
  nm[nm %in% c("/sigma", "sigma:_cons")] <- "sigma"
  nm[nm == "lnsigma:_cons"] <- "lnsigma"
  nm <- sub("^[^:]*:", "", nm)
  nm[nm == "_cons"] <- "(Intercept)"
  base <- grepl("^[0-9]+b\\.|^[0-9]*o\\.|^o\\.", nm)
  nm <- sub("^([0-9]+)\\.([A-Za-z_][A-Za-z0-9_]*)$", "\\2\\1", nm)
  nm[base] <- NA
  nm
}
sq <- function(part, case, quantity) st[st$part == part & st$case == case & st$quantity == quantity, ]
sval <- function(part, case, quantity, term = "") { x <- sq(part, case, quantity); x <- x[x$term == term, ]; if (nrow(x) == 0) NA_real_ else x$value[1] }
sstr <- function(part, case, quantity, term = "") { x <- sq(part, case, quantity); x <- x[x$term == term, ]; if (nrow(x) == 0) NA_character_ else x$strvalue[1] }
svec <- function(part, case, quantity = "b") { x <- sq(part, case, quantity); k <- skey(x$term); v <- setNames(x$value, k); v[!is.na(k)] }
smat <- function(part, case, quantity = "V") {
  x <- sq(part, case, quantity)
  rr <- skey(sub("\\|.*$", "", x$term)); cc <- skey(sub("^.*\\|", "", x$term))
  keep <- !is.na(rr) & !is.na(cc); x <- x[keep, ]; rr <- rr[keep]; cc <- cc[keep]
  lv <- unique(cc)
  M <- matrix(NA_real_, length(lv), length(lv), dimnames = list(lv, lv)); M[cbind(rr, cc)] <- x$value; M
}
smsgs <- function(part, case) paste(sq(part, case, "msg")$strvalue, collapse = " || ")
catch <- function(expr) {
  w <- character(0)
  val <- withCallingHandlers(tryCatch(expr, error = function(e) structure(conditionMessage(e), class = "t0_error")),
                             warning = function(m) { w <<- c(w, conditionMessage(m)); invokeRestart("muffleWarning") })
  list(value = val, warnings = unique(w), error = if (inherits(val, "t0_error")) as.character(val) else NA_character_)
}
fmtw <- function(w) if (length(w)) paste(w, collapse = " | ") else "none"

# ---------------------------------------------------------------- the design
Xof <- function(dd, extra = NULL, fac = "f1") {
  f <- factor(dd[[fac]])
  lev <- levels(f)
  X <- cbind(`(Intercept)` = 1, x1 = dd$x1, x2 = dd$x2)
  if (!is.null(extra)) X <- cbind(X, as.matrix(dd[, extra, drop = FALSE]))
  D <- matrix(sapply(lev[-1], function(l) as.numeric(f == l)), nrow(dd), dimnames = list(NULL, paste0(fac, lev[-1])))
  cbind(X, D)
}
X <- Xof(d)
k <- ncol(X)
inf <- Inf
cens_rows <- function(y, L = -Inf, U = Inf, w = 1) {
  L <- rep_len(L, length(y)); U <- rep_len(U, length(y))
  lo <- ifelse(y <= L, -Inf, ifelse(y >= U, U, y))
  hi <- ifelse(y <= L, L, ifelse(y >= U, Inf, y))
  data.frame(l = lo, u = hi, a = -Inf, b = Inf, w = rep_len(w, length(y)))
}
trunc_rows <- function(y, A = -Inf, B = Inf, w = 1) data.frame(l = y, u = y, a = rep_len(A, length(y)), b = rep_len(B, length(y)), w = rep_len(w, length(y)))
# Stata's parameterizations of the last parameter, from ln sigma
to_stata <- function(th, V, kind) {
  s <- th[length(th)]
  last <- switch(kind, var = exp(2 * s), sigma = exp(s), lnsigma = s)
  dl <- switch(kind, var = 2 * exp(2 * s), sigma = exp(s), lnsigma = 1)
  J <- diag(c(rep(1, length(th) - 1), dl))
  b <- c(th[-length(th)], last); names(b) <- c(names(th)[-length(th)], kind)
  Vs <- J %*% V %*% J; dimnames(Vs) <- list(names(b), names(b))
  list(b = b, V = Vs)
}
fits <- list()
fit_case <- function(name, rows, Xm = X, vce = "oim", cl = NULL) {
  f <- t0_fit(Xm, rows)
  f$V <- t0_vcov(f, Xm, rows, vce, cl)
  f$X <- Xm; f$rows <- rows; f$vce <- vce
  fits[[name]] <<- f
  invisible(f)
}
# Compare a fit with Stata's e(b), e(V) and e(ll)
cmp_fit <- function(part, case, f, kind) {
  s <- to_stata(f$theta, f$V, kind)
  sb <- svec(part, case)
  nm <- intersect(names(s$b), names(sb))
  cmp(part, case, "b", s$b[nm], sb[nm])
  SV <- smat(part, case)
  cmpV(part, case, "V", s$V[nm, nm], SV[nm, nm])
  cmp(part, case, "ll", f$ll, sval(part, case, "ll"))
  beh(part, case, "R hand", "converged; iterations; max |gradient|", c(f$converged, f$iter, signif(max(abs(f$grad)), 3)))
}

# ================================================================ derivatives
cat("\n==== derivatives\n")
w <- d$w
dcases <- list(
  tobit_left = cens_rows(d$yl, 0, Inf),
  tobit_right = cens_rows(d$yr, -Inf, 2),
  tobit_two = cens_rows(d$y2, 0, 2),
  tobit_var = cens_rows(d$yv, d$lv, d$uv),
  interval = data.frame(l = ifelse(is.na(d$lo), -Inf, d$lo), u = ifelse(is.na(d$hi), Inf, d$hi), a = -Inf, b = Inf, w = 1),
  trunc_left = trunc_rows(d$yt, 0, Inf),
  trunc_two = trunc_rows(d$yt2, 0, 2),
  trunc_var = trunc_rows(d$ytv, d$lv, Inf),
  cens_and_trunc = transform(cens_rows(d$y2, 0, 2), a = -0.5, b = 2.5),
  tobit_two_weighted = cens_rows(d$y2, 0, 2, w),
  trunc_left_weighted = trunc_rows(d$yt, 0, Inf, w)
)
for (nm in names(dcases)) {
  rows <- dcases[[nm]]
  f <- t0_fit(X, rows)
  for (where in c("estimate", "away")) {
    th <- if (where == "estimate") f$theta else f$theta + c(0.3, -0.2, 0.25, -0.15, 0.2, -0.4)
    ga <- t0_grad(th, X, rows)
    gn <- numDeriv::grad(function(t) t0_ll(t, X, rows), th)
    Ha <- t0_hess(th, X, rows)
    Hn <- numDeriv::jacobian(function(t) t0_grad(t, X, rows), th)
    Hn2 <- numDeriv::hessian(function(t) t0_ll(t, X, rows), th)
    der_rows[[length(der_rows) + 1]] <- data.frame(case = nm, at = where, ll = t0_ll(th, X, rows),
      max_abs_grad = max(abs(ga)), grad_maxdiff = max(abs(ga - gn)), grad_maxreldiff = max(abs(ga - gn) / pmax(1, abs(gn))),
      hess_maxdiff_vs_jacobian = max(abs(Ha - Hn)), hess_maxreldiff_vs_jacobian = max(abs(Ha - Hn) / pmax(1, abs(Hn))),
      hess_maxreldiff_vs_hessian = max(abs(Ha - Hn2) / pmax(1, abs(Hn2))), converged = f$converged, iterations = f$iter)
  }
}
der <- do.call(rbind, der_rows)
print(der[, c("case", "at", "grad_maxreldiff", "hess_maxreldiff_vs_jacobian", "hess_maxreldiff_vs_hessian", "converged", "iterations")], row.names = FALSE)

# ================================================================ a  Tobit
cat("\n==== a  Tobit\n")
cl <- d$cluster_id
fit_case("t_left", cens_rows(d$yl, 0, Inf)); cmp_fit("a", "t_left", fits$t_left, "var")
cmp("a", "t_left_default", "b (default tolerance)", to_stata(fits$t_left$theta, fits$t_left$V, "var")$b[names(svec("a", "t_left_default"))], svec("a", "t_left_default"))
fit_case("t_right", cens_rows(d$yr, -Inf, 2)); cmp_fit("a", "t_right", fits$t_right, "var")
fit_case("t_two", cens_rows(d$y2, 0, 2)); cmp_fit("a", "t_two", fits$t_two, "var")
fit_case("t_two_rob", cens_rows(d$y2, 0, 2), vce = "robust"); cmp_fit("a", "t_two_rob", fits$t_two_rob, "var")
fit_case("t_two_cl", cens_rows(d$y2, 0, 2), vce = "cluster", cl = cl); cmp_fit("a", "t_two_cl", fits$t_two_cl, "var")
fit_case("t_two_pw", cens_rows(d$y2, 0, 2, w), vce = "robust"); cmp_fit("a", "t_two_pw", fits$t_two_pw, "var")
fit_case("t_two_pw_cl", cens_rows(d$y2, 0, 2, w), vce = "cluster", cl = cl); cmp_fit("a", "t_two_pw_cl", fits$t_two_pw_cl, "var")
cmp_fit("a", "t_two_auto", fits$t_two, "var")
cmp_fit("a", "t_two_v14", fits$t_two, "sigma")
fit_case("t_var", cens_rows(d$yv, d$lv, d$uv)); cmp_fit("a", "t_var", fits$t_var, "var")
cmp_fit("a", "i_var", fits$t_var, "lnsigma")
beh("a", "t_var_v14", "Stata", "rc; last line", c(sval("a", "t_var_v14", "rc"), sstr("a", "t_var_v14", "last_line")))
beh("a", "t_two_v14", "Stata", "e(b) names", paste(sq("a", "t_two_v14", "b")$term, collapse = " "))
beh("a", "t_two", "Stata", "e(b) names", paste(sq("a", "t_two", "b")$term, collapse = " "))
beh("a", "i_var", "Stata", "e(b) names", paste(sq("a", "i_var", "b")$term, collapse = " "))
beh("b", "tr_left", "Stata", "e(b) names", paste(sq("b", "tr_left", "b")$term, collapse = " "))

# constant-only fits, the model tests and pseudo R-squared
X0 <- X[, 1, drop = FALSE]
model_tests <- function(part, case, f, rows0, robust) {
  slopes <- setdiff(colnames(f$X), "(Intercept)")
  if (!robust) {
    f0 <- t0_fit(X0, rows0)
    cmp(part, case, "ll_0", f0$ll, sval(part, case, "ll_0"))
    cmp(part, case, "LR chi2", 2 * (f$ll - f0$ll), sval(part, case, "chi2"))
    cmp(part, case, "r2_p", 1 - f$ll / f0$ll, sval(part, case, "r2_p"))
  } else {
    b <- f$theta[slopes]; V <- f$V[slopes, slopes]
    cmp(part, case, "Wald chi2", drop(t(b) %*% solve(V, b)), sval(part, case, "chi2"))
  }
  beh(part, case, "Stata", "chi2type; vcetype; crittype", c(sstr(part, case, "chi2type"), sstr(part, case, "vcetype"), sstr(part, case, "crittype")))
}
model_tests("a", "t_left", fits$t_left, cens_rows(d$yl, 0, Inf), FALSE)
model_tests("a", "t_right", fits$t_right, cens_rows(d$yr, -Inf, 2), FALSE)
model_tests("a", "t_two", fits$t_two, cens_rows(d$y2, 0, 2), FALSE)
model_tests("a", "t_two_rob", fits$t_two_rob, NULL, TRUE)
model_tests("a", "t_two_cl", fits$t_two_cl, NULL, TRUE)
model_tests("a", "t_two_pw", fits$t_two_pw, NULL, TRUE)
model_tests("a", "t_var", fits$t_var, cens_rows(d$yv, d$lv, d$uv), FALSE)

# margins: the four statistics as AMEs, MEMs and average predictions, by
# formula, with the Jacobian by numDeriv (Stata's margins also differentiates
# numerically)
dm_dmu <- function(mu, sig, a, b, stat) {
  aa <- (a - mu) / sig; bb <- (b - mu) / sig
  P <- exp(t0_logdiff(aa, bb))
  pa <- dnorm(aa); pb <- dnorm(bb)
  apa <- ifelse(is.finite(aa), aa * pa, 0); bpb <- ifelse(is.finite(bb), bb * pb, 0)
  lam <- (pa - pb) / P
  switch(stat, xb = rep(1, length(mu)), pr = (pa - pb) / sig, e = 1 + (apa - bpb) / P - lam^2, ystar = P)
}
marg_vec <- function(theta, Xm, a, b, stat, type, w, cont = c("x1", "x2"), fac = c("f12", "f13"), base_cols = fac) {
  kk <- ncol(Xm); beta <- theta[1:kk]; sig <- exp(theta[kk + 1])
  W <- sum(w)
  m <- function(XX) t0_stats(drop(XX %*% beta), sig, a, b)[[stat]]
  if (type == "avg") return(c(`(Intercept)` = sum(w * m(Xm)) / W))
  Xb0 <- Xm; Xb0[, base_cols] <- 0
  if (type == "ame") {
    mu <- drop(Xm %*% beta)
    out <- sapply(cont, function(v) sum(w * dm_dmu(mu, sig, a, b, stat)) / W * beta[[v]])
    for (fv in fac) { X1 <- Xb0; X1[, fv] <- 1; out[fv] <- sum(w * (m(X1) - m(Xb0))) / W }
    return(out)
  }
  xbar <- colSums(Xm * w) / W
  Xa <- matrix(xbar, nrow(Xm), kk, byrow = TRUE, dimnames = list(NULL, colnames(Xm)))
  mu <- drop(Xa %*% beta)
  out <- sapply(cont, function(v) sum(w * dm_dmu(mu, sig, a, b, stat)) / W * beta[[v]])
  Xb <- Xa; Xb[, base_cols] <- 0
  for (fv in fac) { X1 <- Xb; X1[, fv] <- 1; out[fv] <- sum(w * (m(X1) - m(Xb))) / W }
  out
}
cmp_margins <- function(part, est, f, a, b, w = rep(1, n), stats = c("xb", "ystar", "e", "pr")) {
  for (stt in stats) for (type in c("ame", "mem", "avg")) {
    case <- paste0(est, "_m_", type, "_", stt)
    if (is.na(sval(part, case, "rc")) || sval(part, case, "rc") != 0) { beh(part, case, "Stata", "margins rc", sval(part, case, "rc")); next }
    a_ <- rep_len(a, n); b_ <- rep_len(b, n)
    fn <- function(th) marg_vec(th, f$X, a_, b_, stt, type, w)
    est_r <- fn(f$theta)
    J <- numDeriv::jacobian(fn, f$theta)
    Vr <- J %*% f$V %*% t(J); dimnames(Vr) <- list(names(est_r), names(est_r))
    sb <- svec(part, case)
    nm <- intersect(names(est_r), names(sb))
    cmp(part, case, "margin", est_r[nm], sb[nm])
    if (length(nm) > 1) cmpV(part, case, "margin V", Vr[nm, nm, drop = FALSE], smat(part, case)[nm, nm, drop = FALSE])
    else cmp(part, case, "margin V", Vr[nm, nm], smat(part, case)[nm, nm])
    if (type == "mem") {
      at <- svec(part, case, "at")
      xbar <- colSums(f$X * w) / sum(w)
      atn <- intersect(names(at), names(xbar))
      cmp(part, case, "atmeans", xbar[atn], at[atn])
    }
  }
}
cmp_margins("a", "t_left", fits$t_left, 0, Inf)
cmp_margins("a", "t_right", fits$t_right, -Inf, 2)
cmp_margins("a", "t_two", fits$t_two, 0, 2)
cmp_margins("a", "t_two_rob", fits$t_two_rob, 0, 2)
cmp_margins("a", "t_two_cl", fits$t_two_cl, 0, 2)
cmp_margins("a", "t_two_pw", fits$t_two_pw, 0, 2, w = w)
cmp_margins("a", "t_var", fits$t_var, d$lv, d$uv)
# With limits in variables, Stata's atmeans takes the limits of the first
# row (found in T0): the MEMs at row 1's limits
for (stt in c("ystar", "e", "pr")) {
  case <- paste0("t_var_m_mem_", stt)
  r1 <- marg_vec(fits$t_var$theta, X, rep(d$lv[1], n), rep(d$uv[1], n), stt, "mem", rep(1, n))
  sb <- svec("a", case)
  cmp("a", case, "margin at the limits of row 1", r1[names(sb)], sb)
}

# row-level predictions
s2 <- t0_stats(drop(X %*% fits$t_two$theta[1:k]), exp(fits$t_two$theta[k + 1]), 0, 2)
cmp("a", "t_two_pred", "xb (every row, max)", max(reldif(s2$xb, d$p2_xb)), 0)
for (v in c("xb", "ystar", "e", "pr")) cmp("a", "t_two_pred", paste0("p2_", v), s2[[v]][1:3], d[[paste0("p2_", v)]][1:3])
for (v in c("xb", "ystar", "e", "pr")) beh("a", "t_two_pred", "R", paste("max reldif over rows", v), signif(max(reldif(s2[[v]], d[[paste0("p2_", v)]])), 3))
s0 <- t0_stats(drop(X %*% fits$t_two$theta[1:k]), exp(fits$t_two$theta[k + 1]), -Inf, 0)
beh("a", "t_two_pred", "R", "max reldif over rows pr(., 0)", signif(max(reldif(s0$pr, d$p2_pr0)), 3))
sv <- t0_stats(drop(X %*% fits$t_var$theta[1:k]), exp(fits$t_var$theta[k + 1]), d$lv, d$uv)
for (v in c("ystar", "e", "pr")) beh("a", "t_var_pred", "R", paste("max reldif over rows", v), signif(max(reldif(sv[[v]], d[[paste0("pv_", v)]])), 3))

# The reported R tools: survreg (AER::tobit's engine), censReg
aer_two <- survreg(Surv(ifelse(y2 >= 2, 2, ifelse(y2 <= 0, 0, y2)), time2 = rep(2, n),
                        event = ifelse(y2 >= 2, 0, ifelse(y2 <= 0, 2, 1)), type = "interval") ~ x1 + x2 + f1,
                   data = d, dist = "gaussian")
th_r <- fits$t_two$theta
names_sr <- c("(Intercept)", "x1", "x2", "f12", "f13")
cmp("a", "t_two_survreg", "b (AER::tobit's survreg call)", coef(aer_two)[names_sr], th_r[names_sr])
cmp("a", "t_two_survreg", "log(scale)", log(aer_two$scale), th_r[["lnsigma"]])
cmp("a", "t_two_survreg", "ll", aer_two$loglik[2], fits$t_two$ll)
Vs <- vcov(aer_two); idx <- c(names_sr, "Log(scale)")
Vh <- fits$t_two$V; dimnames(Vh) <- list(c(colnames(X), "Log(scale)"), c(colnames(X), "Log(scale)"))
cmpV("a", "t_two_survreg", "vcov (survreg) vs OIM", Vs[idx, idx], Vh[idx, idx])
aer_rob <- survreg(Surv(ifelse(y2 >= 2, 2, ifelse(y2 <= 0, 0, y2)), time2 = rep(2, n),
                        event = ifelse(y2 >= 2, 0, ifelse(y2 <= 0, 2, 1)), type = "interval") ~ x1 + x2 + f1,
                   data = d, dist = "gaussian", robust = TRUE)
Vr2 <- fits$t_two_rob$V; dimnames(Vr2) <- dimnames(Vh)
cmpV("a", "t_two_survreg", "vcov (survreg, robust = TRUE) vs robust x (n-1)/n", vcov(aer_rob)[idx, idx], Vr2[idx, idx] * (n - 1) / n)
aer_cl <- survreg(Surv(ifelse(y2 >= 2, 2, ifelse(y2 <= 0, 0, y2)), time2 = rep(2, n),
                       event = ifelse(y2 >= 2, 0, ifelse(y2 <= 0, 2, 1)), type = "interval") ~ x1 + x2 + f1,
                  data = d, dist = "gaussian", cluster = cluster_id)
G <- length(unique(cl))
Vc2 <- fits$t_two_cl$V; dimnames(Vc2) <- dimnames(Vh)
cmpV("a", "t_two_survreg", "vcov (survreg, cluster) vs clustered x (G-1)/G", vcov(aer_cl)[idx, idx], Vc2[idx, idx] * (G - 1) / G)
aer_w <- survreg(Surv(ifelse(y2 >= 2, 2, ifelse(y2 <= 0, 0, y2)), time2 = rep(2, n),
                      event = ifelse(y2 >= 2, 0, ifelse(y2 <= 0, 2, 1)), type = "interval") ~ x1 + x2 + f1,
                 data = d, dist = "gaussian", weights = w, robust = TRUE)
cmp("a", "t_two_survreg", "b (weights)", coef(aer_w)[names_sr], fits$t_two_pw$theta[names_sr])
Vw2 <- fits$t_two_pw$V; dimnames(Vw2) <- dimnames(Vh)
cmpV("a", "t_two_survreg", "vcov (survreg, weights, robust = TRUE) vs robust x (n-1)/n", vcov(aer_w)[idx, idx], Vw2[idx, idx] * (n - 1) / n)
aer_vl <- survreg(Surv(ifelse(is.na(lo), -Inf, lo), ifelse(is.na(hi), Inf, hi), type = "interval2") ~ x1 + x2 + f1, data = transform(d, lo = lo, hi = hi), dist = "gaussian")
cmp("a", "t_var_survreg", "b (interval2, variable limits)", coef(aer_vl)[names_sr], fits$t_var$theta[names_sr])
cr <- censReg(y2 ~ x1 + x2 + f1, left = 0, right = 2, data = d)
cmp("a", "t_two_censReg", "b", coef(cr)[names_sr], th_r[names_sr])
cmp("a", "t_two_censReg", "logSigma", coef(cr)[["logSigma"]], th_r[["lnsigma"]])
cmp("a", "t_two_censReg", "ll", as.numeric(logLik(cr)), fits$t_two$ll)
Vcr <- vcov(cr); idc <- c(names_sr, "logSigma"); Vh2 <- fits$t_two$V; dimnames(Vh2) <- list(idc, idc)
cmpV("a", "t_two_censReg", "vcov vs OIM", Vcr[idc, idc], Vh2[idc, idc])
me <- catch(margEff(cr))
if (is.na(me$error)) {
  mem_st <- svec("a", "t_two_m_mem_ystar")
  mv <- me$value
  cmp("a", "t_two_censReg", "margEff vs Stata MEM of ystar(0,2)", mv[c("x1", "x2")], mem_st[c("x1", "x2")])
  beh("a", "t_two_censReg", "censReg", "margEff names; f12 f13 (derivative, not a discrete change)", c(paste(names(mv), collapse = " "), signif(mv[c("f12", "f13")], 6)))
} else beh("a", "t_two_censReg", "censReg", "margEff error", me$error)
beh("a", "t_two_censReg", "censReg", "arguments", paste(names(formals(censReg)), collapse = " "))
cr_l <- censReg(yl ~ x1 + x2 + f1, left = 0, right = Inf, data = d)
cmp("a", "t_left_censReg", "b", coef(cr_l)[names_sr], fits$t_left$theta[names_sr])
beh("a", "t_left_censReg", "censReg", "variable limits", fmtw(catch(censReg(yv ~ x1 + x2 + f1, left = d$lv, right = d$uv, data = d))$error))

# ================================================================ b  truncreg
cat("\n==== b  truncreg\n")
fit_case("tr_left", trunc_rows(d$yt, 0, Inf)); cmp_fit("b", "tr_left", fits$tr_left, "sigma")
fit_case("tr_left_rob", trunc_rows(d$yt, 0, Inf), vce = "robust"); cmp_fit("b", "tr_left_rob", fits$tr_left_rob, "sigma")
fit_case("tr_left_cl", trunc_rows(d$yt, 0, Inf), vce = "cluster", cl = cl); cmp_fit("b", "tr_left_cl", fits$tr_left_cl, "sigma")
fit_case("tr_left_pw", trunc_rows(d$yt, 0, Inf, w), vce = "robust"); cmp_fit("b", "tr_left_pw", fits$tr_left_pw, "sigma")
fit_case("tr_left_pw_cl", trunc_rows(d$yt, 0, Inf, w), vce = "cluster", cl = cl); cmp_fit("b", "tr_left_pw_cl", fits$tr_left_pw_cl, "sigma")
fit_case("tr_two", trunc_rows(d$yt2, 0, 2)); cmp_fit("b", "tr_two", fits$tr_two, "sigma"); cmp_fit("b", "tr_two_default", fits$tr_two, "sigma")
fit_case("tr_var", trunc_rows(d$ytv, d$lv, Inf)); cmp_fit("b", "tr_var", fits$tr_var, "sigma")
for (cs in c("tr_left", "tr_left_rob", "tr_two_default")) {
  slopes <- setdiff(colnames(X), "(Intercept)")
  f <- fits[[if (cs == "tr_two_default") "tr_two" else cs]]
  b <- f$theta[slopes]; V <- f$V[slopes, slopes]
  cmp("b", cs, "Wald chi2", drop(t(b) %*% solve(V, b)), sval("b", cs, "chi2"))
  beh("b", cs, "Stata", "chi2type; vcetype; rc; converged", c(sstr("b", cs, "chi2type"), sstr("b", cs, "vcetype"), sval("b", cs, "rc"), sval("b", cs, "converged")))
}
cmp_margins("b", "tr_left", fits$tr_left, 0, Inf)
cmp_margins("b", "tr_left_pw", fits$tr_left_pw, 0, Inf, w = w)
cmp_margins("b", "tr_two_default", fits$tr_two, 0, 2)
cmp_margins("b", "tr_var", fits$tr_var, d$lv, Inf, stats = "e")
st_ <- t0_stats(drop(X %*% fits$tr_left$theta[1:k]), exp(fits$tr_left$theta[k + 1]), 0, Inf)
for (v in c("xb", "ystar", "e", "pr")) beh("b", "tr_left_pred", "R", paste("max reldif over rows", v), signif(max(reldif(st_[[v]], d[[paste0("pt_", v)]])), 3))
# the truncreg package
tp <- truncreg(yt ~ x1 + x2 + f1, data = d, point = 0, direction = "left")
th_t <- fits$tr_left$theta
cmp("b", "tr_left_truncreg", "b", coef(tp)[names_sr], th_t[names_sr])
cmp("b", "tr_left_truncreg", "sigma", coef(tp)[["sigma"]], exp(th_t[["lnsigma"]]))
cmp("b", "tr_left_truncreg", "ll", as.numeric(logLik(tp)), fits$tr_left$ll)
sS <- to_stata(th_t, fits$tr_left$V, "sigma"); ids <- c(names_sr, "sigma"); VsS <- sS$V; dimnames(VsS) <- list(c(colnames(X), "sigma"), c(colnames(X), "sigma"))
cmpV("b", "tr_left_truncreg", "vcov vs OIM (in sigma)", vcov(tp)[ids, ids], VsS[ids, ids])
beh("b", "tr_left_truncreg", "truncreg", "arguments", paste(names(formals(truncreg)), collapse = " "))
tr_try <- function(fo, pt) {
  r <- catch(truncreg(fo, data = d, point = pt, direction = "left"))
  if (!is.na(r$error)) return(paste("error:", r$error))
  ll <- tryCatch(as.numeric(logLik(r$value)), error = function(e) NA)
  nn <- tryCatch(attr(logLik(r$value), "nobs"), error = function(e) NA)
  paste("ran: n", if (is.null(nn)) NA else nn, "ll", signif(ll, 10), "coef", paste(signif(coef(r$value), 5), collapse = " "), "warnings", fmtw(r$warnings))
}
beh("b", "tr_left_truncreg", "truncreg", "rows at the truncation point (yl, point 0)", tr_try(yl ~ x1 + x2 + f1, 0))
beh("b", "tr_left_truncreg", "truncreg", "rows below the truncation point (yt, point 0.5)", tr_try(yt ~ x1 + x2 + f1, 0.5))
# our likelihood on the rows above 0.5 only, as Stata's truncreg drops the rest
fb <- t0_fit(Xof(d[d$yt > 0.5, ]), trunc_rows(d$yt[d$yt > 0.5], 0.5, Inf))
cmp("d", "ed_trunc_beyond", "ll (rows above 0.5)", fb$ll, sval("d", "ed_trunc_beyond", "ll"))
cmp("d", "ed_trunc_beyond", "N", sum(d$yt > 0.5), sval("d", "ed_trunc_beyond", "N"))
fa <- t0_fit(Xof(d[d$yl > 0, ]), trunc_rows(d$yl[d$yl > 0], 0, Inf))
cmp("d", "ed_trunc_at", "ll (rows above 0)", fa$ll, sval("d", "ed_trunc_at", "ll"))

# ================================================================ c  existence
cat("\n==== c  existence\n")
ex_case <- function(case, rows, Xm, lp = TRUE, part = "c") {
  f <- t0_fit(Xm, rows, maxit = 400)
  beh(part, case, "R hand", "converged; iterations; ll; max |b|; ln sigma; max |gradient|",
      c(f$converged, f$iter, signif(f$ll, 12), signif(max(abs(f$theta[1:ncol(Xm)])), 6), signif(f$theta[ncol(Xm) + 1], 6), signif(max(abs(f$grad)), 3)))
  if (lp) {
    e <- t0_lp_exists(Xm, rows)
    beh(part, case, "LP", "status; objective; dh; direction (nonzero)", c(e$status, signif(e$objective, 6), signif(e$dh, 4),
        paste(names(e$d)[abs(e$d) > 1e-9], signif(e$d[abs(e$d) > 1e-9], 4), collapse = " ")))
  }
  pts <- rows$l == rows$u; fin <- is.finite(rows$l) & is.finite(rows$u) & !pts
  beh(part, case, "rows", "points; finite intervals; half-lines; rank of X on the points", c(sum(pts), sum(fin), sum(!pts & !fin), qr(Xm[pts, , drop = FALSE])$rank))
  beh(part, case, "Stata", "rc; converged; ll; max|b|; rank V; messages",
      c(sval(part, case, "rc"), sval(part, case, "converged"), signif(sval(part, case, "ll"), 12), signif(sval(part, case, "maxabsb"), 6), sval(part, case, "rank_V"), smsgs(part, case)))
  invisible(f)
}
Xflim <- Xof(d, fac = "f_lim"); Xfrare <- Xof(d, fac = "f_rare")
Xcint <- Xof(d, extra = "x_cint"); Xcpos <- Xof(d, extra = "x_cpos")
ex <- list(
  ex_pf = list(cens_rows(d$y_pf, 0, Inf), X), ex_allc = list(cens_rows(d$y_allc, 0, Inf), X),
  ex_both = list(cens_rows(d$y_both, 0, 2), X), ex_flim = list(cens_rows(d$yl, 0, Inf), Xflim),
  ex_frare = list(cens_rows(d$yl, 0, Inf), Xfrare), ex_xcint = list(cens_rows(d$yl, 0, Inf), Xcint),
  ex_xcpos = list(cens_rows(d$yl, 0, Inf), Xcpos))
for (cs in names(ex)) ex_case(cs, ex[[cs]][[1]], ex[[cs]][[2]])
# ex_both: no point and no finite interval; the boundary h = 1/sigma -> 0 is
# a probit of (y = 2) on x
pb <- glm(I(y_both == 2) ~ x1 + x2 + f1, family = binomial(link = "probit"), data = d)
beh("c", "ex_both", "R", "probit ll (the limit sigma -> infinity); Stata's ll at r(430)", c(signif(as.numeric(logLik(pb)), 12), signif(sval("c", "ex_both", "ll"), 12)))
prof <- sapply(c(0, 2, 4, 8, 12), function(s) { ff <- t0_fit(X, cens_rows(d$y_both, 0, 2), start = c(coef(pb) * exp(s), s), maxit = 0); ff$ll })
beh("c", "ex_both", "R", "ll at ln sigma 0, 2, 4, 8, 12 with b = sigma x probit b", signif(prof, 10))
# the other tools on the censored cases
for (cs in c("ex_pf", "ex_allc", "ex_both", "ex_flim", "ex_xcint")) {
  rows <- ex[[cs]][[1]]; Xm <- ex[[cs]][[2]]
  lo <- ifelse(is.finite(rows$l), rows$l, NA); hi <- ifelse(is.finite(rows$u), rows$u, NA)
  dd <- data.frame(lo = lo, hi = hi, Xm[, -1, drop = FALSE])
  r <- catch(survreg(Surv(lo, hi, type = "interval2") ~ ., data = dd, dist = "gaussian"))
  if (is.na(r$error)) beh("c", cs, "survreg", "iterations; ll; max |b|; log(scale); warnings",
                            c(r$value$iter, signif(r$value$loglik[2], 10), signif(max(abs(coef(r$value))), 6), signif(log(r$value$scale), 6), fmtw(r$warnings)))
  else beh("c", cs, "survreg", "error", r$error)
  yy <- ifelse(rows$l == rows$u, rows$l, ifelse(is.finite(rows$u), rows$u, rows$l))
  L <- if (cs == "ex_both") 0 else 0; U <- if (cs == "ex_both") 2 else Inf
  r2 <- catch(censReg(yy ~ ., left = L, right = U, data = data.frame(yy = yy, Xm[, -1, drop = FALSE])))
  if (is.na(r2$error)) beh("c", cs, "censReg", "code; message; ll; max |b|; logSigma; warnings",
                             c(r2$value$code, r2$value$message, signif(as.numeric(logLik(r2$value)), 10), signif(max(abs(coef(r2$value))), 6), signif(coef(r2$value)[["logSigma"]], 6), fmtw(r2$warnings)))
  else beh("c", cs, "censReg", "error", r2$error)
}
# truncated regression: intercept-only existence (del Castillo 1994) and the
# fits
cv_cond <- function(y, a) { z <- y - a; m <- mean(z); s <- sqrt(mean((z - m)^2)); c(cv = s / m) }
# doubly truncated: the two-parameter exponential family on (a, b),
# density proportional to exp(t1 y + t2 y^2); the normal family is t2 < 0
dt_family <- function(y, a, b) {
  nll <- function(t) { lz <- log(integrate(function(u) exp(t[1] * u + t[2] * u^2), a, b, rel.tol = 1e-12)$value); -(t[1] * mean(y) + t[2] * mean(y^2) - lz) }
  o <- optim(c(0, -0.1), nll, method = "BFGS", control = list(reltol = 1e-14, maxit = 1000))
  c(t1 = o$par[1], t2 = o$par[2], conv = o$convergence)
}
for (cs in c("ex_tln0", "ex_texp0")) {
  y <- if (cs == "ex_tln0") d$y_tln else d$y_texp
  beh("c", cs, "R", "CV of y - a (n denominator); exists if below 1", signif(cv_cond(y, 0), 6))
  ex_case(cs, trunc_rows(y, 0, Inf), X0, lp = FALSE)
}
beh("c", "ex_tbeta0", "R", "exponential-family fit on (0, 2): t1, t2 (normal MLE exists iff t2 < 0), optim code", signif(dt_family(d$y_tbeta, 0, 2), 6))
ex_case("ex_tbeta0", trunc_rows(d$y_tbeta, 0, 2), X0, lp = FALSE)
ex_case("ex_tbeta", trunc_rows(d$y_tbeta, 0, 2), X, lp = FALSE)
ex_case("ex_tln", trunc_rows(d$y_tln, 0, Inf), X, lp = FALSE)
beh("c", "tr_two", "R", "exponential-family fit of yt2 on (0, 2), intercept only: t1, t2, code", signif(dt_family(d$yt2, 0, 2), 6))
beh("c", "tr_left", "R", "CV of yt (intercept-only condition)", signif(cv_cond(d$yt, 0), 6))
for (cs in c("ex_tln0", "ex_texp0")) {
  y <- if (cs == "ex_tln0") d$y_tln else d$y_texp
  r <- catch(truncreg(y ~ 1, data = data.frame(y = y), point = 0, direction = "left"))
  if (is.na(r$error)) beh("c", cs, "truncreg", "code; message; ll; coefficients; warnings", c(r$value$code, r$value$message, signif(as.numeric(logLik(r$value)), 10), paste(signif(coef(r$value), 6), collapse = " "), fmtw(r$warnings)))
  else beh("c", cs, "truncreg", "error", r$error)
}

# ================================================================ d  edge cases
cat("\n==== d  edge cases\n")
ols <- lm(ystar ~ x1 + x2 + f1, data = d)
fno <- fit_case("ed_nolim", cens_rows(d$ystar, -Inf, Inf))
cmp("d", "ed_nolim", "b vs OLS", fno$theta[names_sr], coef(ols)[names_sr])
cmp("d", "ed_nolim", "sigma vs sqrt(RSS/n)", exp(fno$theta[["lnsigma"]]), sqrt(sum(resid(ols)^2) / n))
beh("d", "ed_nolim", "R", "OIM SE / OLS SE (each slope); sqrt((n-k)/n)", c(signif(sqrt(diag(fno$V))[names_sr] / sqrt(diag(vcov(ols)))[names_sr], 8), signif(sqrt((n - 5) / n), 8)))
cmp_fit("d", "ed_nolim", fno, "var")
cmp("d", "ed_ols", "ll (regress) vs Tobit without limits", sval("d", "ed_ols", "ll"), fno$ll)
fout <- fit_case("ed_outside", cens_rows(d$y2, -5, 10)); cmp_fit("d", "ed_outside", fout, "var")
ex_case("ed_above", cens_rows(d$y2, 5, Inf), X, part = "d")
fh <- t0_fit(Xof(d[d$yt > 2, ]), trunc_rows(d$yt[d$yt > 2], 2, Inf)); fh$V <- solve(-fh$H)
cmp_fit("d", "ed_heavy", fh, "sigma")
fh3 <- t0_fit(Xof(d[d$yt > 3, ]), trunc_rows(d$yt[d$yt > 3], 3, Inf)); fh3$V <- solve(-fh3$H)
cmp_fit("d", "ed_heavy3", fh3, "sigma")
beh("d", "ed_heavy", "R", "rows; share kept; sigma and its SE", c(sum(d$yt > 2), mean(d$yt > 2), signif(exp(fh$theta[["lnsigma"]]), 6), signif(exp(fh$theta[["lnsigma"]]) * sqrt(fh$V[k + 1, k + 1]), 6)))
beh("d", "ed_heavy3", "R", "rows; sigma and its SE; max |b| SE", c(sum(d$yt > 3), signif(exp(fh3$theta[["lnsigma"]]), 6), signif(exp(fh3$theta[["lnsigma"]]) * sqrt(fh3$V[k + 1, k + 1]), 6), signif(max(sqrt(diag(fh3$V))[1:k]), 6)))
for (cs in c("ed_collin", "ed_collin_tr", "ed_negw", "ed_lgtu", "ed_trunc_ul", "ed_fw"))
  beh("d", cs, "Stata", "rc; N; ll; messages", c(sval("d", cs, "rc"), sval("d", cs, "N"), signif(sval("d", cs, "ll"), 12), smsgs("d", cs)))
ftu <- t0_fit(Xof(d[d$yt < 1.5, ]), trunc_rows(d$yt[d$yt < 1.5], 0, 1.5))
cmp("d", "ed_trunc_ul", "ll (rows below 1.5, truncated to (0, 1.5))", ftu$ll, sval("d", "ed_trunc_ul", "ll"))
dfw <- d[rep(seq_len(n), d$cluster_id), ]
ffw <- t0_fit(Xof(dfw), cens_rows(dfw$y2, 0, 2))
cmp("d", "ed_fw", "ll (rows replicated)", ffw$ll, sval("d", "ed_fw", "ll"))

# ================================================================ e  statistics and tests
cat("\n==== e  statistics\n")
fs <- t0_fit(X, cens_rows(d$y_s, 0, 0.02)); fs0 <- t0_fit(X0, cens_rows(d$y_s, 0, 0.02))
cmp("e", "st_scaled", "ll", fs$ll, sval("e", "st_scaled", "ll"))
cmp("e", "st_scaled", "r2_p = 1 - ll/ll_0", 1 - fs$ll / fs0$ll, sval("e", "st_scaled", "r2_p"))
beh("e", "st_scaled", "R", "ll; ll_0; r2_p; LR (unchanged by the scale)", c(signif(fs$ll, 10), signif(fs0$ll, 10), signif(1 - fs$ll / fs0$ll, 8), signif(2 * (fs$ll - fs0$ll), 10)))
ic <- function(ll, kk, nn) c(AIC = -2 * ll + 2 * kk, BIC = -2 * ll + log(nn) * kk)
cmp("e", "st_ic", "AIC, BIC", ic(fits$t_two$ll, 6, n), c(sval("e", "st_ic", "S", "AIC"), sval("e", "st_ic", "S", "BIC")))
cmp("e", "st_ic_pw", "AIC, BIC (pseudolikelihood)", ic(fits$t_two_pw$ll, 6, n), c(sval("e", "st_ic_pw", "S", "AIC"), sval("e", "st_ic_pw", "S", "BIC")))
cmp("e", "st_ic_tr", "AIC, BIC (truncreg)", ic(fits$tr_left$ll, 6, n), c(sval("e", "st_ic_tr", "S", "AIC"), sval("e", "st_ic_tr", "S", "BIC")))
bw <- fits$t_two$theta[c("x1", "x2")]; Vw <- fits$t_two$V[c("x1", "x2"), c("x1", "x2")]
ww <- drop(t(bw) %*% solve(Vw, bw))
dfr <- sval("e", "st_wald", "r_df_r")
cmp("e", "st_wald", "test after tobit: F = Wald/2 with e(df_r), p", c(ww / 2, pf(ww / 2, 2, dfr, lower.tail = FALSE)), c(sval("e", "st_wald", "r_F"), sval("e", "st_wald", "r_p")))
beh("e", "st_wald", "Stata", "r(chi2); r(F); r(df); r(df_r) (e(df_r) = N - df_m)", c(sval("e", "st_wald", "r_chi2"), signif(sval("e", "st_wald", "r_F"), 10), sval("e", "st_wald", "r_df"), dfr))
# the coefficient tables' statistic: r(table)'s df row (missing for z)
for (cs in list(c("a", "t_two"), c("a", "t_two_rob"), c("a", "t_two_cl"), c("a", "t_two_pw"), c("a", "t_two_v14"), c("a", "i_var"), c("b", "tr_left"), c("b", "tr_left_cl"))) {
  tb <- sq(cs[1], cs[2], "table")
  dfrow <- tb$value[grepl("^df\\|", tb$term)]
  beh(cs[1], cs[2], "Stata", "r(table) df row (missing: z); e(df_r)", c(paste(unique(signif(dfrow, 8)), collapse = " "), sval(cs[1], cs[2], "df_r")))
}
for (cs in c("st_lrtest_rob", "st_gof")) beh("e", cs, "Stata", "rc; messages", c(sval("e", cs, "rc"), smsgs("e", cs)))
# Cragg's test: probit + truncated regression on the positive rows against Tobit
pr <- glm(ypos ~ x1 + x2 + f1, family = binomial(link = "probit"), data = d, control = glm.control(epsilon = 1e-14, maxit = 100))
cmp("e", "cragg_probit", "ll", as.numeric(logLik(pr)), sval("e", "cragg_probit", "ll"))
ftp <- t0_fit(Xof(d[d$yl > 0, ]), trunc_rows(d$yl[d$yl > 0], 0, Inf))
cmp("e", "cragg_trunc", "ll", ftp$ll, sval("e", "cragg_trunc", "ll"))
lr_cragg <- 2 * (as.numeric(logLik(pr)) + ftp$ll - fits$t_left$ll)
beh("e", "cragg", "R", "LR = 2(ll_probit + ll_trunc - ll_tobit); df; p", c(signif(lr_cragg, 10), 5, signif(pchisq(lr_cragg, 5, lower.tail = FALSE), 6)))
beh("e", "cragg", "R", "Stata's parts: LR from e(ll)", signif(2 * (sval("e", "cragg_probit", "ll") + sval("e", "cragg_trunc", "ll") - sval("a", "t_left", "ll")), 10))

# ================================================================ write
cmpd <- do.call(rbind, cmp_rows)
behd <- do.call(rbind, beh_rows)
write.csv(cmpd, file.path(out, "t0_r_compare.csv"), row.names = FALSE)
write.csv(behd, file.path(out, "t0_r_behavior.csv"), row.names = FALSE)
write.csv(der, file.path(out, "t0_r_derivs.csv"), row.names = FALSE)
cat("\ncomparisons:", nrow(cmpd), "; largest reldif by case and quantity (top 25):\n")
agg <- aggregate(reldif ~ part + case + quantity, data = cmpd, FUN = max)
print(head(agg[order(-agg$reldif), ], 25), row.names = FALSE)
validation_lib_check("t0_r_tobit.R")
