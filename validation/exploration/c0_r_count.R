# c0_r_count.R (exploration, Phase C0)
#
# The R side of COUNT_SPEC.md, Phase C0, on the data that
# validation/exploration/c0_stata_count.do draws: glm(family = poisson),
# MASS::glm.nb, and hand-written likelihoods (NB2 in (b, ln alpha) with its
# joint observed information; NB1, which no standard R package fits), each
# compared with Stata's results; the existence of the MLE (an exact
# classification by linear programming, and a scratch prototype of pre-fit
# and after-fit checks, not package code); the edge cases; and the fit
# statistics. Packages: haven 2.5.5, sandwich 3.1-3, numDeriv 2016.8-1.1 and
# lpSolve 5.6.23 from the validation library; MASS and stats from R's own
# library.
# Run from the repository root, after the do-file, with C0_OUT set to the
# do-file's folder (outside the repository):
#   $env:C0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\c0_work"
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/c0_r_count.R
# Reads   <C0_OUT>/c0_data.dta, <C0_OUT>/c0_stata_results.dta
# Writes  <C0_OUT>/c0_r_compare.csv   every R value against Stata's: part,
#                                     case, quantity, term, r, stata, reldif
#         <C0_OUT>/c0_r_behavior.csv  what each R fit did: part, case, tool,
#                                     quantity, value
#
# The comparison uses the decision rule of CONVENTIONS 7 only as a yardstick
# (relative difference, with an absolute fallback below 1e-6); nothing here
# is a reference.

source("validation/r_validation_lib.R")
validation_lib_use("c0_r_count.R", c("haven", "sandwich", "numDeriv", "lpSolve"))

out <- Sys.getenv("C0_OUT")
stopifnot(nzchar(out), dir.exists(out))
d <- as.data.frame(haven::read_dta(file.path(out, "c0_data.dta")))
st <- as.data.frame(haven::read_dta(file.path(out, "c0_stata_results.dta")))
for (v in names(d)) if (inherits(d[[v]], "haven_labelled")) d[[v]] <- as.numeric(d[[v]])
d$f1 <- factor(d$f1, levels = 1:3)
n <- nrow(d)
stopifnot(n == 2000)
cat(sprintf("%s; MASS %s; data %d rows; Stata results %d rows\n", R.version.string, packageVersion("MASS"), n, nrow(st)))

CTL <- glm.control(epsilon = 1e-14, maxit = 100)
cmp_rows <- list()
beh_rows <- list()

reldif <- function(r, s) ifelse(abs(s) < 1e-6, abs(r - s), abs(r - s) / abs(s))
cmp <- function(part, case, quantity, r, s) {
  stopifnot(length(r) == length(s))
  nm <- names(s)
  if (is.null(nm)) nm <- names(r)
  if (is.null(nm)) nm <- rep("", length(r))
  cmp_rows[[length(cmp_rows) + 1]] <<- data.frame(part = part, case = case, quantity = quantity, term = nm,
                                                 r = as.numeric(r), stata = as.numeric(s), reldif = reldif(as.numeric(r), as.numeric(s)))
  invisible(max(reldif(as.numeric(r), as.numeric(s))))
}
beh <- function(part, case, tool, quantity, value) {
  beh_rows[[length(beh_rows) + 1]] <<- data.frame(part = part, case = case, tool = tool, quantity = quantity, value = as.character(value))
}

# Stata's terms in R's names: "y:x1" -> x1, "_cons" -> (Intercept),
# "2.f1" -> f12, "/:lnalpha" or "lnalpha:_cons" -> lnalpha; base and omitted
# terms (1b.f1, o.x3) -> NA
skey <- function(t) {
  eq <- ifelse(grepl(":", t), sub(":.*$", "", t), "")
  nm <- sub("^[^:]*:", "", t)
  nm[eq %in% c("lnalpha", "lndelta")] <- eq[eq %in% c("lnalpha", "lndelta")]
  nm <- sub("^/", "", nm)
  nm[nm == "_cons"] <- "(Intercept)"
  base <- grepl("^[0-9]+b\\.|^[0-9]*o\\.|^o\\.|^[0-9]+bn\\.", nm)
  nm <- sub("^([0-9]+)n?\\.([A-Za-z_][A-Za-z0-9_]*)$", "\\2\\1", nm)
  nm[base] <- NA
  nm
}
sq <- function(part, case, quantity) st[st$part == part & st$case == case & st$quantity == quantity, ]
sval <- function(part, case, quantity, term = "") {
  x <- sq(part, case, quantity)
  x <- x[x$term == term, ]
  if (nrow(x) == 0) return(NA_real_)
  x$value[1]
}
sstr <- function(part, case, quantity, term = "") {
  x <- sq(part, case, quantity)
  x <- x[x$term == term, ]
  if (nrow(x) == 0) return(NA_character_)
  x$strvalue[1]
}
svec <- function(part, case, quantity, keep_base = FALSE) {
  x <- sq(part, case, quantity)
  k <- skey(x$term)
  v <- x$value
  names(v) <- if (keep_base) x$term else k
  if (!keep_base) v <- v[!is.na(k)]
  v
}
smat <- function(part, case, quantity = "V") {
  x <- sq(part, case, quantity)
  rr <- skey(sub("\\|.*$", "", x$term))
  cc <- skey(sub("^.*\\|", "", x$term))
  keep <- !is.na(rr) & !is.na(cc)
  x <- x[keep, ]; rr <- rr[keep]; cc <- cc[keep]
  lv <- unique(cc)
  M <- matrix(NA_real_, length(lv), length(lv), dimnames = list(lv, lv))
  M[cbind(rr, cc)] <- x$value
  M
}
smsgs <- function(part, case) {
  x <- st[st$part == part & st$case == case & st$quantity == "msg", ]
  paste(x$strvalue, collapse = " || ")
}
# Run an expression, keeping its value, warnings and error
catch <- function(expr) {
  w <- character(0)
  val <- withCallingHandlers(tryCatch(expr, error = function(e) structure(conditionMessage(e), class = "c0_error")),
                             warning = function(m) { w <<- c(w, conditionMessage(m)); invokeRestart("muffleWarning") })
  list(value = val, warnings = unique(w), error = if (inherits(val, "c0_error")) as.character(val) else NA_character_)
}
fmtw <- function(w) if (length(w)) paste(w, collapse = " | ") else "none"

# ===================================================================== a  Poisson
cat("\n==== a  Poisson\n")
fo <- y_nb2 ~ x1 + x2 + f1 + offset(log(expo))
fp <- glm(fo, family = poisson, data = d, control = CTL)
X <- model.matrix(fp)
k <- ncol(X)
b <- coef(fp)
mu <- fitted(fp)
off <- log(d$expo)
sb <- svec("a", "pois_oim", "b")[names(b)]
cmp("a", "pois_oim", "b", b, sb)
Voim <- vcov(fp)
cmp("a", "pois_oim", "V", Voim, smat("a", "pois_oim")[names(b), names(b)])
# vcov(glm) uses the working weights of the last IRLS iteration, computed
# before its final update; H^-1 at the estimate itself:
Hinv <- solve(crossprod(X, X * mu))
cmp("a", "pois_oim", "V (H^-1 at the estimate)", Hinv, smat("a", "pois_oim")[names(b), names(b)])
Voim <- Hinv
cmp("a", "pois_oim", "ll", as.numeric(logLik(fp)), sval("a", "pois_oim", "ll"))
cmp("a", "pois_offset", "b", b, svec("a", "pois_offset", "b")[names(b)])
# Robust: sandwich() is HC0 (1/n scaled); Stata multiplies by n/(n - 1)
Vrob <- sandwich::sandwich(fp) * n / (n - 1)
cmp("a", "pois_rob", "V", Vrob, smat("a", "pois_rob")[names(b), names(b)])
Vhc1 <- sandwich::vcovHC(fp, type = "HC1")
beh("a", "pois_rob", "vcovHC HC1", "max SE ratio to Stata - 1", max(abs(sqrt(diag(Vhc1)) / sqrt(diag(Vrob)) - 1)))
Vcl <- sandwich::vcovCL(fp, cluster = ~cluster_id)
cmp("a", "pois_cl", "V", Vcl, smat("a", "pois_cl")[names(b), names(b)])
beh("a", "pois_cl", "Stata Mata check", "mreldif rob, cl, oim", paste(sval("a", "pois_rob", "mreldif_mata"), sval("a", "pois_cl", "mreldif_mata"), sval("a", "pois_oim", "mreldif_mata")))
# IRRs
tab <- sq("a", "pois_irr", "table")
irr_b <- tab[grepl("^b\\|", tab$term), ]
irr_se <- tab[grepl("^se\\|", tab$term), ]
kb <- skey(sub("^[^|]*\\|", "", irr_b$term)); ks <- skey(sub("^[^|]*\\|", "", irr_se$term))
sirr <- setNames(irr_b$value, kb)[names(b)]
sirr_se <- setNames(irr_se$value, ks)[names(b)]
cmp("a", "pois_irr", "irr", exp(b), sirr)
cmp("a", "pois_irr", "irr_se", exp(b) * sqrt(diag(Voim)), sirr_se)
# Predictions (Stata's predict, xb includes the offset; checked against
# eta0 alone below)
eta0 <- drop(X %*% b)
ir <- exp(eta0)
pr <- list(p_n = mu, p_ir = ir, p_xb = eta0 + off, p_pr0 = dpois(0, mu), p_pr1 = dpois(1, mu), p_pr2 = dpois(2, mu), p_ge3 = ppois(2, mu, lower.tail = FALSE))
beh("a", "pois_pred", "R", "Stata xb row 1 - (x'b) row 1; ln expo row 1", paste(signif(sval("a", "pois_pred", "row1", "p_xb") - eta0[1], 10), signif(off[1], 10)))
for (v in names(pr)) {
  cmp("a", "pois_pred", paste0("mean ", v), mean(pr[[v]]), sval("a", "pois_pred", "mean", v))
  cmp("a", "pois_pred", paste0("rows 1-2 ", v), pr[[v]][1:2], c(sval("a", "pois_pred", "row1", v), sval("a", "pois_pred", "row2", v)))
}

# Margins by formula, with delta-method variances. off: the log exposure.
# The mean function m(X, b, off) = exp(Xb + off); f1 enters as f12, f13.
marg <- function(b, V, mfun, dmfun, X, off, cont = c("x1", "x2"), fac = c("f12", "f13")) {
  est <- c(); J <- NULL
  for (v in cont) {
    m <- mfun(X, b, off); dm <- dmfun(X, b, off)   # dm: n x k, dm/db of m
    est[v] <- b[v] * mean(m)
    g <- b[v] * colMeans(dm); g[v] <- g[v] + mean(m)
    J <- rbind(J, g)
  }
  X0 <- X; X0[, fac] <- 0
  for (f in fac) {
    X1 <- X0; X1[, f] <- 1
    est[f] <- mean(mfun(X1, b, off)) - mean(mfun(X0, b, off))
    J <- rbind(J, colMeans(dmfun(X1, b, off)) - colMeans(dmfun(X0, b, off)))
  }
  rownames(J) <- names(est)
  list(est = est, V = J %*% V %*% t(J))
}
mexp <- function(X, b, off) exp(drop(X %*% b) + off)
dmexp <- function(X, b, off) X * exp(drop(X %*% b) + off)
off <- log(d$expo)
ame <- marg(b, Voim, mexp, dmexp, X, off)
sm <- svec("a", "pois_oim_m_ame", "b")
cmp("a", "pois_oim_m_ame", "b", ame$est, sm[names(ame$est)])
cmp("a", "pois_oim_m_ame", "V", ame$V, smat("a", "pois_oim_m_ame")[names(ame$est), names(ame$est)])
ame_r <- marg(b, Vrob, mexp, dmexp, X, off)
cmp("a", "pois_rob_m_ame", "V", ame_r$V, smat("a", "pois_rob_m_ame")[names(ame$est), names(ame$est)])
# AME of the incidence rate exp(xb) (without exposure): predict(ir)
ame_ir <- marg(b, Voim, mexp, dmexp, X, rep(0, n))
cmp("a", "pois_oim_m_ame_ir", "b", ame_ir$est, svec("a", "pois_oim_m_ame_ir", "b")[names(ame_ir$est)])
# MEMs: covariates at their means; the exposure? Two candidates
xbar <- colMeans(X)
atS <- sq("a", "pois_oim_m_mem", "at")
beh("a", "pois_oim_m_mem", "Stata r(at)", "terms", paste(atS$term, signif(atS$value, 8), collapse = "; "))
mem_try <- function(offv) {
  # at the means: one row, every column at its mean; f12, f13 contrasts from base
  Xm <- matrix(xbar, 1, dimnames = list(NULL, names(xbar)))
  m <- function(Xr) exp(drop(Xr %*% b)) * offv
  est <- c(x1 = b[["x1"]] * m(Xm), x2 = b[["x2"]] * m(Xm))
  X0 <- Xm; X0[, c("f12", "f13")] <- 0
  for (f in c("f12", "f13")) { X1 <- X0; X1[, f] <- 1; est[f] <- m(X1) - m(X0) }
  est
}
smem <- svec("a", "pois_oim_m_mem", "b")
c1 <- mem_try(mean(d$expo)); c2 <- mem_try(exp(mean(off)))
r1 <- max(reldif(c1, smem[names(c1)])); r2 <- max(reldif(c2, smem[names(c2)]))
beh("a", "pois_oim_m_mem", "formula", "reldif: exposure averaged (mean expo) / at mean log exposure", paste(signif(r1, 3), signif(r2, 3)))
cmp("a", "pois_oim_m_mem", "b (exposure averaged over rows)", c1, smem[names(c1)])
# Predictive margins by level, and the average Pr(y = 0), Pr(y = 1)
pm <- sapply(1:3, function(l) { Xl <- X; Xl[, c("f12", "f13")] <- 0; if (l > 1) Xl[, paste0("f1", l)] <- 1; mean(mexp(Xl, b, off)) })
spm <- sq("a", "pois_oim_m_pm_f1", "b")$value
cmp("a", "pois_oim_m_pm_f1", "b", pm, spm)
apr0 <- mean(dpois(0, mu)); g0 <- colMeans(-X * mu * exp(-mu))
apr1 <- mean(dpois(1, mu)); g1 <- colMeans(X * (1 - mu) * mu * exp(-mu))
cmp("a", "pois_oim_m_apr0", "b", apr0, sval("a", "pois_oim_m_apr0", "b", "_cons"))
cmp("a", "pois_oim_m_apr0", "V", drop(t(g0) %*% Voim %*% g0), sq("a", "pois_oim_m_apr0", "V")$value)
cmp("a", "pois_oim_m_apr1", "b", apr1, sq("a", "pois_oim_m_apr1", "b")$value)
cmp("a", "pois_rob_m_apr0", "V", drop(t(g0) %*% Vrob %*% g0), sq("a", "pois_rob_m_apr0", "V")$value)
# The observed share of zeros against the average Pr(y = 0)
beh("a", "pois_oim", "zeros", "observed share / average Pr(y = 0) Poisson", paste(mean(d$y_nb2 == 0), signif(apr0, 6)))

# A non-integer outcome
ph <- catch(glm(y_half ~ x1 + x2 + f1 + offset(log(expo)), family = poisson, data = d, control = CTL))
beh("a", "pois_half", "glm poisson", "warnings", fmtw(ph$warnings))
beh("a", "pois_half", "glm poisson", "error", ph$error)
if (is.na(ph$error)) cmp("a", "pois_half", "b", coef(ph$value), svec("a", "pois_half", "b")[names(b)])
nh <- catch(MASS::glm.nb(y_half ~ x1 + x2 + f1 + offset(log(expo)), data = d))
beh("a", "nb2_half", "glm.nb", "warnings", fmtw(nh$warnings))
beh("a", "nb2_half", "glm.nb", "error", nh$error)
for (cs in c("pois_half", "nb2_half", "glm_pois_half")) beh("a", cs, "Stata", "rc; messages", paste(sval("a", cs, "rc"), smsgs("a", cs), sep = "; "))

# ===================================================================== b  NB2 and NB1
cat("\n==== b  NB2 and NB1\n")
y <- d$y_nb2
# NB2 in (b, a = ln alpha): log likelihood, row scores
nb2_ll_i <- function(th, X, y, off, w = 1) {
  k <- ncol(X); bb <- th[1:k]; al <- exp(th[k + 1]); m <- 1 / al
  mu <- exp(drop(X %*% bb) + off)
  w * (lgamma(y + m) - lgamma(m) - lgamma(y + 1) - m * log1p(al * mu) + y * (log(al) + log(mu)) - y * log1p(al * mu))
}
nb2_scores <- function(th, X, y, off, w = 1) {
  k <- ncol(X); bb <- th[1:k]; al <- exp(th[k + 1]); m <- 1 / al
  mu <- exp(drop(X %*% bb) + off)
  ge <- (y - mu) / (1 + al * mu)
  ga <- (log1p(al * mu) - digamma(y + m) + digamma(m)) / al + (y - mu) / (1 + al * mu)
  w * cbind(X * ge, lnalpha = ga)
}
nb2_fit <- function(X, y, off, start, w = 1) {
  th <- start
  for (it in 1:100) {
    g <- colSums(nb2_scores(th, X, y, off, w))
    H <- numDeriv::jacobian(function(t) colSums(nb2_scores(t, X, y, off, w)), th)
    H <- (H + t(H)) / 2
    step <- -solve(H, g)
    crit <- sum(g * step)   # -g'H^-1 g, positive while H is negative definite
    if (crit < 0) step <- 0.1 * g / max(1, max(abs(g)))
    th <- th + step
    if (abs(crit) < 1e-22) break
  }
  g <- colSums(nb2_scores(th, X, y, off, w))
  H <- numDeriv::jacobian(function(t) colSums(nb2_scores(t, X, y, off, w)), th); H <- (H + t(H)) / 2
  names(th) <- c(colnames(X), "lnalpha")
  list(th = th, H = H, g = g, ll = sum(nb2_ll_i(th, X, y, off, w)), it = it, crit = crit)
}
# The analytic score against numDeriv, at a point away from the optimum
th_test <- c(b, lnalpha = log(0.7))
gnum <- numDeriv::grad(function(t) sum(nb2_ll_i(t, X, y, off)), th_test)
beh("b", "nb2_score_check", "numDeriv", "max rel. diff. analytic score", max(abs(colSums(nb2_scores(th_test, X, y, off)) - gnum) / pmax(1, abs(gnum))))

gnb <- catch(MASS::glm.nb(y_nb2 ~ x1 + x2 + f1 + offset(log(expo)), data = d, control = glm.control(maxit = 100)))
beh("b", "nb2_oim", "glm.nb default", "warnings", fmtw(gnb$warnings))
gnb <- gnb$value
gnbt <- catch(MASS::glm.nb(y_nb2 ~ x1 + x2 + f1 + offset(log(expo)), data = d, control = glm.control(epsilon = 1e-14, maxit = 100)))
beh("b", "nb2_oim", "glm.nb 1e-14", "warnings", fmtw(gnbt$warnings))
gnbt <- gnbt$value
nb <- nb2_fit(X, y, off, c(coef(gnbt), lnalpha = -log(gnbt$theta)))
beh("b", "nb2_oim", "hand NB2", "iterations; g'H^-1g; max |g|", paste(nb$it, signif(nb$crit, 3), signif(max(abs(nb$g)), 3)))
nm2 <- names(nb$th)
s_nb <- svec("b", "nb2_oim", "b")[nm2]
cmp("b", "nb2_oim", "b (hand)", nb$th, s_nb)
Vj <- solve(-nb$H); dimnames(Vj) <- list(nm2, nm2)
S_nb2V <- smat("b", "nb2_oim")[nm2, nm2]
cmp("b", "nb2_oim", "V joint OIM (hand)", Vj, S_nb2V)
cmp("b", "nb2_oim", "ll", nb$ll, sval("b", "nb2_oim", "ll"))
cmp("b", "nb2_oim", "alpha", exp(nb$th[["lnalpha"]]), sval("b", "nb2_oim", "alpha"))
# glm.nb against the joint MLE
cmp("b", "nb2_oim", "b (glm.nb default)", c(coef(gnb), lnalpha = -log(gnb$theta)), s_nb)
cmp("b", "nb2_oim", "b (glm.nb 1e-14)", c(coef(gnbt), lnalpha = -log(gnbt$theta)), s_nb)
cmp("b", "nb2_oim", "ll (glm.nb 1e-14)", as.numeric(logLik(gnbt)), sval("b", "nb2_oim", "ll"))
# Theta's SE: glm.nb's SE.theta against the delta method from Stata's lnalpha
se_la <- sqrt(S_nb2V["lnalpha", "lnalpha"])
cmp("b", "nb2_oim", "SE theta (glm.nb vs delta from Stata)", gnbt$SE.theta, se_la / exp(s_nb[["lnalpha"]]))
# The coefficient SEs: Stata's joint OIM against
#   (1) vcov(glm.nb): the expected information for b at fixed theta;
#   (2) the observed information's b block, inverted alone (no cross terms);
#   (3) the expected information at the hand MLE (to separate the two effects)
se_st <- sqrt(diag(S_nb2V))[names(b)]
se1 <- sqrt(diag(vcov(gnbt)))[names(b)]
Hbb <- -nb$H[1:k, 1:k]
se2 <- sqrt(diag(solve(Hbb)))
al <- exp(nb$th[["lnalpha"]]); mu_nb <- exp(drop(X %*% nb$th[1:k]) + off)
se3 <- sqrt(diag(solve(crossprod(X, X * (mu_nb / (1 + al * mu_nb))))))
se_j <- sqrt(diag(Vj))[names(b)]
for (s in list(list("vcov(glm.nb)", se1), list("observed b block alone", se2), list("expected info b block (hand)", se3), list("joint OIM (hand)", se_j))) {
  r <- s[[2]] / se_st - 1
  beh("b", "nb2_se_compare", s[[1]], "SE / Stata joint OIM SE - 1, by term", paste(names(b), sprintf("%+.3e", r), collapse = "; "))
  beh("b", "nb2_se_compare", s[[1]], "max |SE ratio - 1|", signif(max(abs(r)), 4))
}
# The cross terms themselves: correlation of each b with ln alpha
cc <- Vj[names(b), "lnalpha"] / sqrt(diag(Vj)[names(b)] * Vj["lnalpha", "lnalpha"])
beh("b", "nb2_se_compare", "joint OIM", "corr(b_j, ln alpha)", paste(names(b), sprintf("%+.4f", cc), collapse = "; "))
# The LR test of alpha = 0
lr <- 2 * (nb$ll - as.numeric(logLik(fp)))
cmp("b", "nb2_oim", "LR chibar2", lr, sval("b", "nb2_oim", "chi2_c"))
cmp("b", "nb2_oim", "LR p (boundary, 0.5 x upper tail)", 0.5 * pchisq(lr, 1, lower.tail = FALSE), sval("b", "nb2_oim", "lr_alpha_p_boundary"))
beh("b", "nb2_oim", "LR", "naive p (upper tail) vs boundary p", paste(signif(pchisq(lr, 1, lower.tail = FALSE), 4), signif(0.5 * pchisq(lr, 1, lower.tail = FALSE), 4)))
# Robust and cluster, joint (b, ln alpha)
Sc <- nb2_scores(nb$th, X, y, off)
Hi <- solve(-nb$H)
Vr <- n / (n - 1) * Hi %*% crossprod(Sc) %*% Hi; dimnames(Vr) <- list(nm2, nm2)
cmp("b", "nb2_rob", "V (hand, n/(n-1))", Vr, smat("b", "nb2_rob")[nm2, nm2])
Sg <- rowsum(Sc, d$cluster_id); G <- nrow(Sg)
Vc <- G / (G - 1) * Hi %*% crossprod(Sg) %*% Hi; dimnames(Vc) <- list(nm2, nm2)
cmp("b", "nb2_cl", "V (hand, G/(G-1))", Vc, smat("b", "nb2_cl")[nm2, nm2])
# sandwich on glm.nb treats theta as known
Vsw <- sandwich::sandwich(gnbt) * n / (n - 1)
beh("b", "nb2_rob", "sandwich(glm.nb) x n/(n-1)", "max |SE ratio to Stata - 1| (theta fixed)", signif(max(abs(sqrt(diag(Vsw))[names(b)] / sqrt(diag(smat("b", "nb2_rob")))[names(b)] - 1)), 4))
Vswc <- sandwich::vcovCL(gnbt, cluster = ~cluster_id)
beh("b", "nb2_cl", "vcovCL(glm.nb)", "max |SE ratio to Stata - 1| (theta fixed)", signif(max(abs(sqrt(diag(Vswc))[names(b)] / sqrt(diag(smat("b", "nb2_cl")))[names(b)] - 1)), 4))
# NB2 margins: E(y|x) is the same exp(xb + off); Pr(y = 0) = (1 + alpha mu)^(-1/alpha)
ame_nb <- marg(nb$th[1:k], Vj[1:k, 1:k], mexp, dmexp, X, off)
cmp("b", "nb2_oim_m_ame", "b", ame_nb$est, svec("b", "nb2_oim_m_ame", "b")[names(ame_nb$est)])
cmp("b", "nb2_oim_m_ame", "V", ame_nb$V, smat("b", "nb2_oim_m_ame")[names(ame_nb$est), names(ame_nb$est)])
p0nb <- (1 + al * mu_nb)^(-1 / al)
cmp("b", "nb2_oim_m_apr0", "b", mean(p0nb), sq("b", "nb2_oim_m_apr0", "b")$value)
# its gradient in (b, ln alpha), by numDeriv
gp0 <- numDeriv::grad(function(t) { a <- exp(t[k + 1]); m <- exp(drop(X %*% t[1:k]) + off); mean((1 + a * m)^(-1 / a)) }, nb$th)
cmp("b", "nb2_oim_m_apr0", "V", drop(t(gp0) %*% Vj %*% gp0), sq("b", "nb2_oim_m_apr0", "V")$value)
beh("b", "nb2_oim", "zeros", "observed share / average Pr(y = 0) NB2", paste(mean(y == 0), signif(mean(p0nb), 6)))
# The constant-only NB2 (Stata's ll_0 for nbreg) and the pseudo R2
X1 <- X[, 1, drop = FALSE]
nb0 <- nb2_fit(X1, y, off, c(log(mean(y) / mean(d$expo)), lnalpha = 0))
cmp("b", "nb2_cons", "ll", nb0$ll, sval("b", "nb2_cons", "ll"))
cmp("e", "nb2_oim", "ll_0 (constant-only NB2)", nb0$ll, sval("e", "nb2_oim", "ll_0"))
cmp("e", "nb2_oim", "r2_p = 1 - ll/ll_0", 1 - nb$ll / nb0$ll, sval("e", "nb2_oim", "r2_p"))
# glm(family = nbinomial ml) in Stata against nbreg
cmp("b", "glm_nbml", "b (Stata glm nbinomial ml vs R hand NB2)", nb$th[names(b)], svec("b", "glm_nbml", "b")[names(b)])
beh("b", "glm_nbml", "Stata", "rc; messages", paste(sval("b", "glm_nbml", "rc"), smsgs("b", "glm_nbml"), sep = "; "))
cmp("b", "nb2_default", "b (hand vs Stata at its default tolerances)", nb$th, svec("b", "nb2_default", "b")[nm2])
for (sc in c("pois_oim", "pois_rob", "pois_cl", "nb2_oim", "nb2_rob", "nb2_cl")) {
  pt <- if (startsWith(sc, "pois")) "a" else "b"
  beh(pt, sc, "Stata", "crittype; vcetype; chi2type", paste(sstr(pt, sc, "crittype"), sstr(pt, sc, "vcetype"), sstr(pt, sc, "chi2type"), sep = "; "))
}
# Stata's default tolerances against its tight fits
for (cs in c("nb2_default", "pois_default")) {
  ref <- if (cs == "nb2_default") s_nb else sb
  dv <- svec("b", cs, "b")[names(ref)]
  beh("b", cs, "Stata default vs tight", "max rel. diff. b; iterations", paste(signif(max(reldif(dv, ref)), 3), sval("b", cs, "ic")))
}

# NB1: y ~ NB(r = mu/delta, p = 1/(1 + delta)), Var = mu (1 + delta); no
# standard R package fits it, so by hand
nb1_ll_i <- function(th, X, y, off, w = 1) {
  k <- ncol(X); de <- exp(th[k + 1]); mu <- exp(drop(X %*% th[1:k]) + off); r <- mu / de
  w * (lgamma(y + r) - lgamma(r) - lgamma(y + 1) - r * log1p(de) + y * (log(de) - log1p(de)))
}
nb1_scores <- function(th, X, y, off, w = 1) {
  k <- ncol(X); de <- exp(th[k + 1]); mu <- exp(drop(X %*% th[1:k]) + off); r <- mu / de
  dpsi <- digamma(y + r) - digamma(r)
  w * cbind(X * (r * (dpsi - log1p(de))), lndelta = -r * dpsi + r * log1p(de) + (y - mu) / (1 + de))
}
nb1_fit <- function(X, y, off, start, w = 1) {
  th <- start
  for (it in 1:200) {
    g <- colSums(nb1_scores(th, X, y, off, w))
    H <- numDeriv::jacobian(function(t) colSums(nb1_scores(t, X, y, off, w)), th); H <- (H + t(H)) / 2
    step <- -solve(H, g)
    if (any(eigen(H, symmetric = TRUE, only.values = TRUE)$values >= 0)) step <- 0.1 * g / max(1, max(abs(g)))
    crit <- abs(sum(g * step))
    th <- th + step
    if (crit < 1e-22) break
  }
  H <- numDeriv::jacobian(function(t) colSums(nb1_scores(t, X, y, off, w)), th); H <- (H + t(H)) / 2
  names(th) <- c(colnames(X), "lndelta")
  list(th = th, H = H, ll = sum(nb1_ll_i(th, X, y, off, w)), it = it, crit = crit, g = colSums(nb1_scores(th, X, y, off, w)))
}
# y_nb1 is missing in the rows where the gamma draw fell below 1e-6, the
# smallest mean Stata's rpoisson() accepts; Stata drops them, and so does R
d1 <- d[!is.na(d$y_nb1), ]
beh("b", "nb1_oim", "data", "rows with y_nb1 missing; Stata N", paste(sum(is.na(d$y_nb1)), sval("b", "nb1_oim", "N")))
Xn1 <- model.matrix(~ x1 + x2 + f1, d1); off1 <- log(d1$expo); n1 <- nrow(d1)
th1 <- c(b, lndelta = 0)
gn1 <- numDeriv::grad(function(t) sum(nb1_ll_i(t, Xn1, d1$y_nb1, off1)), th1)
beh("b", "nb1_score_check", "numDeriv", "max rel. diff. analytic score", max(abs(colSums(nb1_scores(th1, Xn1, d1$y_nb1, off1)) - gn1) / pmax(1, abs(gn1))))
fp1 <- glm(y_nb1 ~ x1 + x2 + f1 + offset(log(expo)), family = poisson, data = d1, control = CTL)
nb1 <- nb1_fit(Xn1, d1$y_nb1, off1, c(coef(fp1), lndelta = 0))
beh("b", "nb1_oim", "hand NB1", "iterations; criterion; max |g|", paste(nb1$it, signif(nb1$crit, 3), signif(max(abs(nb1$g)), 3)))
nm1 <- names(nb1$th)
cmp("b", "nb1_oim", "b (hand)", nb1$th, svec("b", "nb1_oim", "b")[nm1])
V1 <- solve(-nb1$H); dimnames(V1) <- list(nm1, nm1)
cmp("b", "nb1_oim", "V (hand)", V1, smat("b", "nb1_oim")[nm1, nm1])
cmp("b", "nb1_oim", "ll", nb1$ll, sval("b", "nb1_oim", "ll"))
cmp("b", "nb1_oim", "delta", exp(nb1$th[["lndelta"]]), sval("b", "nb1_oim", "delta"))
lr1 <- 2 * (nb1$ll - as.numeric(logLik(fp1)))
cmp("b", "nb1_oim", "LR chibar2", lr1, sval("b", "nb1_oim", "chi2_c"))
S1 <- nb1_scores(nb1$th, Xn1, d1$y_nb1, off1)
Vr1 <- n1 / (n1 - 1) * V1 %*% crossprod(S1) %*% V1
cmp("b", "nb1_rob", "V (hand)", Vr1, smat("b", "nb1_rob")[nm1, nm1])
# NB2 and NB1 on each other's data: the log likelihoods (which fits better)
for (cs in c("nb2_on_nb1", "nb1_on_nb2", "pois_on_nb1")) beh("b", cs, "Stata", "ll; alpha; delta", paste(sval("b", cs, "ll"), sval("b", cs, "alpha"), sval("b", cs, "delta")))
beh("b", "nb1_oim", "Stata", "ll on y_nb1", sval("b", "nb1_oim", "ll"))
beh("b", "nb2_oim", "Stata", "ll on y_nb2", sval("b", "nb2_oim", "ll"))

# ===================================================================== c  existence of the MLE
cat("\n==== c  existence\n")
# The exact classification: the MLE fails to exist iff some d has X_+ d = 0,
# X_0 d <= 0 and X_0 d != 0 (X of full column rank). By LP: maximize
# -sum(X_0 d) subject to those constraints and -1 <= d <= 1.
lp_infinite <- function(X, y) {
  q <- qr(X); X <- X[, q$pivot[seq_len(q$rank)], drop = FALSE]
  Xp <- X[y > 0, , drop = FALSE]; X0 <- X[y == 0, , drop = FALSE]
  k <- ncol(X)
  A <- rbind(cbind(Xp, -Xp), cbind(X0, -X0), cbind(diag(k), matrix(0, k, k)), cbind(matrix(0, k, k), diag(k)))
  dir <- c(rep("=", nrow(Xp)), rep("<=", nrow(X0)), rep("<=", 2 * k))
  rhs <- c(rep(0, nrow(Xp) + nrow(X0)), rep(1, 2 * k))
  obj <- -colSums(X0); obj <- c(obj, -obj)
  s <- lpSolve::lp("max", obj, A, dir, rhs)
  stopifnot(s$status == 0)
  list(infinite = s$objval > 1e-9, objval = s$objval, rankXp = qr(Xp)$rank, k = k)
}
# The prototype pre-fit checks (scratch, not package code):
#   R1 a factor level with no row y > 0 (all its rows at 0): omitted with its rows
#   R2 a covariate whose rows with y > 0 all take one value c0 (or none) and
#      whose rows at 0 lie on one side of c0, not all at c0
proto_r1 <- function(f, y) { lv <- levels(droplevels(f)); lv[vapply(lv, function(l) all(y[f == l] == 0), TRUE)] }
proto_r2 <- function(x, y) {
  xp <- unique(x[y > 0]); x0 <- x[y == 0]
  if (length(xp) > 1) return(FALSE)
  c0 <- if (length(xp)) xp else median(x0)
  (all(x0 <= c0) || all(x0 >= c0)) && any(x0 != c0)
}
# After the fit: C1 some row at 0 with mu numerically 0 (exp(-mu) rounds to
# 1: mu < 2^-53); C2c the smallest relative information H_pp / sum x_p^2.
# mu from the linear predictor: fitted() is clamped below at
# .Machine$double.eps by poisson()$linkinv, which would hide C1.
after_fit <- function(X, mu, y) {
  H <- crossprod(X, X * mu)
  list(c1 = sum(y == 0 & mu < 2^-53), c2c = min(diag(H) / colSums(X^2)), kappa = kappa(H, exact = TRUE))
}
# An exact check without LP when the null space of X_+ has dimension 1: with
# v spanning it, a separating direction exists iff X_0 v is one-signed and
# not all zero (d = v or -v). Dimension 0 is the rank shortcut (finite).
nullspace_check <- function(X, y) {
  q <- qr(X); X <- X[, q$pivot[seq_len(q$rank)], drop = FALSE]
  Xp <- X[y > 0, , drop = FALSE]; X0 <- X[y == 0, , drop = FALSE]
  sv <- svd(Xp, nv = ncol(Xp))
  tol <- max(dim(Xp)) * max(sv$d) * .Machine$double.eps
  r <- sum(sv$d <= tol) + max(0, ncol(Xp) - length(sv$d))
  if (r == 0) return("dim 0: finite (rank shortcut)")
  if (r > 1) return(sprintf("dim %d: needs LP or the after-fit rule", r))
  v <- sv$v[, ncol(Xp)]
  a <- drop(X0 %*% v); a[abs(a) < 1e-9 * max(abs(a))] <- 0
  inf <- (all(a <= 0) || all(a >= 0)) && any(a != 0)
  sprintf("dim 1: %s (X_0 v: %d negative, %d positive, %d zero)", if (inf) "infinite" else "finite", sum(a < 0), sum(a > 0), sum(a == 0))
}
cases <- list(
  f_zero = list(fo = ~ x1 + x2 + factor(f_zero), fac = "f_zero"),
  f_two = list(fo = ~ x1 + x2 + factor(f_two), fac = "f_two"),
  f_rare = list(fo = ~ x1 + x2 + factor(f_rare), fac = "f_rare"),
  x_zint = list(fo = ~ x1 + x2 + f1 + x_zint, cov = "x_zint"),
  x_zpos = list(fo = ~ x1 + x2 + f1 + x_zpos, cov = "x_zpos"),
  x_two = list(fo = ~ x1 + x2 + f1 + x_two, cov = "x_two"),
  comb = list(fo = ~ xa + xb + x2 + f1, cov = c("xa", "xb")),
  comb1 = list(fo = ~ xa1 + xb + x2 + f1, cov = c("xa1", "xb"))
)
dd <- d
nc <- d[1, ]; nc$y_nb2 <- 0; nc$x1 <- -2000
cases$nc1 <- list(fo = ~ x1 + x2 + f1, data = rbind(d, nc), cov = "x1")
nc$x1 <- 2000
cases$nc2 <- list(fo = ~ x1 + x2 + f1, data = rbind(d, nc), cov = "x1")
for (cn in names(cases)) {
  cs <- cases[[cn]]
  dat <- if (is.null(cs$data)) d else cs$data
  Xc <- model.matrix(cs$fo, dat); yc <- dat$y_nb2; oc <- log(dat$expo)
  lp <- lp_infinite(Xc, yc)
  r1 <- if (!is.null(cs$fac)) paste(proto_r1(factor(dat[[cs$fac]]), yc), collapse = ",") else ""
  r2 <- if (!is.null(cs$cov)) paste(cs$cov[vapply(cs$cov, function(v) proto_r2(dat[[v]], yc), TRUE)], collapse = ",") else ""
  beh("c", cn, "LP", "infinite; objective; rank X+ / k", paste(lp$infinite, signif(lp$objval, 4), paste0(lp$rankXp, "/", lp$k)))
  beh("c", cn, "prototype", "R1 levels omitted; R2 covariates rejected", paste0("R1 [", r1, "] R2 [", r2, "]"))
  beh("c", cn, "null-space check", "result", nullspace_check(Xc, yc))
  ff <- update(cs$fo, y_nb2 ~ . + offset(log(expo)))
  for (tol in c("default", "1e-14")) {
    ctl <- if (tol == "default") glm.control() else CTL
    g <- catch(glm(ff, family = poisson, data = dat, control = ctl))
    if (is.na(g$error)) {
      gm <- g$value
      af <- after_fit(model.matrix(gm)[, !is.na(coef(gm)), drop = FALSE], exp(predict(gm, type = "link")), yc)
      beh("c", cn, paste("glm poisson", tol), "converged; iter; max|b|; ll; warnings",
          paste(gm$converged, gm$iter, signif(max(abs(coef(gm)), na.rm = TRUE), 5), signif(as.numeric(logLik(gm)), 10), fmtw(g$warnings), sep = "; "))
      beh("c", cn, paste("glm poisson", tol), "C1 rows; min rel. info (C2c); kappa", paste(af$c1, signif(af$c2c, 3), signif(af$kappa, 3), sep = "; "))
    } else beh("c", cn, paste("glm poisson", tol), "error", g$error)
  }
  g <- catch(MASS::glm.nb(ff, data = dat))
  if (is.na(g$error)) beh("c", cn, "glm.nb default", "converged; max|b|; theta; ll; warnings",
                          paste(g$value$converged, signif(max(abs(coef(g$value)), na.rm = TRUE), 5), signif(g$value$theta, 5), signif(as.numeric(logLik(g$value)), 10), fmtw(g$warnings), sep = "; "))
  else beh("c", cn, "glm.nb default", "error", g$error)
  for (sc in c(paste0("p_", cn), paste0("p_", cn, "_tight"), paste0("nb_", cn), paste0("nb_", cn, "_tight"))) {
    if (!nrow(st[st$part == "c" & st$case == sc, ])) next
    beh("c", cn, paste("Stata", sc), "rc; converged; iter; max|b|; bad var; rank V; ll; seconds",
        paste(sval("c", sc, "rc"), sval("c", sc, "converged"), sval("c", sc, "ic"), signif(sval("c", sc, "maxabsb"), 5),
              sval("c", sc, "n_bad_var"), sval("c", sc, "rank_V"), signif(sval("c", sc, "ll"), 10), signif(sval("c", sc, "seconds"), 3), sep = "; "))
    beh("c", cn, paste("Stata", sc), "messages; backed up; not concave", paste(smsgs("c", sc), sval("c", sc, "n_backed_up"), sval("c", sc, "n_not_concave"), sep = "; "))
  }
}
for (sc in c("glm_f_zero", "glm_x_zint", "glm_comb", "p_f_zero_drop", "nb_f_zero_drop"))
  beh("c", sc, "Stata", "rc; converged; iter; max|b|; ll; messages", paste(sval("c", sc, "rc"), sval("c", sc, "converged"), sval("c", sc, "ic"), signif(sval("c", sc, "maxabsb"), 5), signif(sval("c", sc, "ll"), 10), smsgs("c", sc), sep = "; "))
# f_zero with level 4 dropped: the finite fit the module would report
dz <- d[d$f_zero != 4, ]
gz <- glm(y_nb2 ~ x1 + x2 + factor(f_zero) + offset(log(expo)), family = poisson, data = dz, control = CTL)
cmp("c", "p_f_zero_drop", "b", coef(gz)[c("x1", "x2")], svec("c", "p_f_zero_drop", "b")[c("x1", "x2")])

# ===================================================================== d  edge cases
cat("\n==== d  edge cases\n")
edge_r <- function(case, fo, data = d, nbtoo = TRUE) {
  g <- catch(glm(fo, family = poisson, data = data, control = CTL))
  if (is.na(g$error)) beh("d", case, "glm poisson", "n; converged; max|b|; ll; warnings",
                          paste(nobs(g$value), g$value$converged, signif(max(abs(coef(g$value)), na.rm = TRUE), 6), signif(as.numeric(logLik(g$value)), 10), fmtw(g$warnings), sep = "; "))
  else beh("d", case, "glm poisson", "error; warnings", paste(g$error, fmtw(g$warnings), sep = "; "))
  if (nbtoo) {
    g2 <- catch(MASS::glm.nb(fo, data = data))
    if (is.na(g2$error)) beh("d", case, "glm.nb", "n; converged; max|b|; theta; ll; warnings",
                             paste(nobs(g2$value), g2$value$converged, signif(max(abs(coef(g2$value)), na.rm = TRUE), 6), signif(g2$value$theta, 6), signif(as.numeric(logLik(g2$value)), 10), fmtw(g2$warnings), sep = "; "))
    else beh("d", case, "glm.nb", "error; warnings", paste(g2$error, fmtw(g2$warnings), sep = "; "))
  }
  invisible(g)
}
st_edge <- function(case, sc) for (s in sc) if (nrow(st[st$case == s, ]))
  beh("d", case, paste("Stata", s), "rc; N; converged; iter; max|b|; ll; alpha; messages",
      paste(sval("d", s, "rc"), sval("d", s, "N"), sval("d", s, "converged"), sval("d", s, "ic"), signif(sval("d", s, "maxabsb"), 6), signif(sval("d", s, "ll"), 10), signif(sval("d", s, "alpha"), 6), smsgs("d", s), sstr("d", s, "last_line"), sep = "; "))
edge_r("allzero", y_zero ~ x1 + x2 + f1 + offset(log(expo))); st_edge("allzero", c("p_allzero", "nb_allzero"))
edge_r("neg", y_neg ~ x1 + x2 + f1 + offset(log(expo))); st_edge("neg", c("p_neg", "nb_neg"))
edge_r("bin", y_bin ~ x1 + x2 + f1 + offset(log(expo))); st_edge("bin", c("p_bin", "nb_bin"))
edge_r("y012", pmin(y_nb2, 2) ~ x1 + x2 + f1 + offset(log(expo))); st_edge("y012", c("p_012", "nb_012"))
edge_r("big", y_big ~ x1 + x2 + f1 + offset(log(expo))); st_edge("big", c("p_big", "nb_big"))
edge_r("huge", y_huge ~ x1 + x2 + f1 + offset(log(expo))); st_edge("huge", c("p_huge", "nb_huge"))
edge_r("x1k", y_nb2 ~ x1k + x2 + f1 + offset(log(expo)), nbtoo = FALSE); st_edge("x1k", "p_x1k")
edge_r("expo0", y_nb2 ~ x1 + x2 + f1 + offset(log(expo0))); st_edge("expo0", c("p_expo0", "nb_expo0", "p_offset_lnexpo0"))
beh("d", "expo0", "data", "row 1: y_nb2, expo0", paste(d$y_nb2[1], d$expo0[1]))
edge_r("exponeg", y_nb2 ~ x1 + x2 + f1 + offset(log(exponeg))); st_edge("exponeg", "p_exponeg")
st_edge("expo_and_offset", "p_expo_and_offset")
edge_r("collin", y_nb2 ~ x1 + x2 + x3 + f1 + offset(log(expo))); st_edge("collin", c("p_collin", "nb_collin"))
for (s in c("p_collin", "nb_collin")) beh("d", "collin", paste("Stata", s), "terms of e(b)", paste(st$term[st$case == s & st$quantity == "b"], collapse = " "))
# alpha near 0: NB2 on Poisson data; NB2 and NB1 on underdispersed data
edge_r("nb2_on_pois", y_p ~ x1 + x2 + f1 + offset(log(expo))); st_edge("nb2_on_pois", c("nb2_on_pois", "nb2_on_pois_default"))
beh("d", "nb2_on_pois", "Stata", "chi2_c; boundary p; lnalpha; its SE", paste(sval("d", "nb2_on_pois", "chi2_c"), sval("d", "nb2_on_pois", "lr_alpha_p_boundary"),
    svec("d", "nb2_on_pois", "b")[["lnalpha"]], sqrt(smat("d", "nb2_on_pois")["lnalpha", "lnalpha"]), sep = "; "))
fpp <- glm(y_p ~ x1 + x2 + f1 + offset(log(expo)), family = poisson, data = d, control = CTL)
nbp <- nb2_fit(X, d$y_p, off, c(coef(fpp), lnalpha = -2))
beh("d", "nb2_on_pois", "hand NB2", "lnalpha; ll - ll(Poisson); max |g|", paste(signif(nbp$th[["lnalpha"]], 6), signif(nbp$ll - as.numeric(logLik(fpp)), 6), signif(max(abs(nbp$g)), 3), sep = "; "))
edge_r("under", y_und ~ x1 + x2 + f1 + offset(log(expo))); st_edge("under", c("nb2_under", "nb2_under_tight", "nb1_under", "p_under"))
fpu <- glm(y_und ~ x1 + x2 + f1 + offset(log(expo)), family = poisson, data = d, control = CTL)
beh("d", "under", "glm poisson", "deviance; Pearson; df; Pearson/df", paste(signif(deviance(fpu), 8), signif(sum(residuals(fpu, "pearson")^2), 8), df.residual(fpu), signif(sum(residuals(fpu, "pearson")^2) / df.residual(fpu), 4), sep = "; "))
beh("d", "under", "Stata p_under", "gof chi2_d; chi2_p; df", paste(sval("d", "p_under", "gof_chi2_d"), sval("d", "p_under", "gof_chi2_p"), sval("d", "p_under", "gof_df"), sep = "; "))
# the NB2 profile in ln alpha on underdispersed data: does it increase to the boundary?
prof <- sapply(c(-1, -3, -6, -10, -20), function(la) {
  th <- c(coef(fpu), lnalpha = la)
  for (it in 1:50) { S <- nb2_scores(th, X, d$y_und, off)[, 1:k]; g <- colSums(S); Hb <- -crossprod(X, X * (exp(drop(X %*% th[1:k]) + off) * (1 + exp(la) * d$y_und) / (1 + exp(la) * exp(drop(X %*% th[1:k]) + off))^2)); th[1:k] <- th[1:k] - solve(Hb, g) }
  sum(nb2_ll_i(th, X, d$y_und, off))
})
beh("d", "under", "hand NB2 profile", "ll at ln alpha = -1, -3, -6, -10, -20; Poisson ll", paste(paste(signif(prof, 12), collapse = ", "), signif(as.numeric(logLik(fpu)), 12), sep = "; "))

# The same profile with a stable form of the NB2 log likelihood:
# lnG(y + m) - lnG(m) + y ln(alpha) = sum_{j < y} log1p(j alpha), so
# l_i = sum_{j < y} log1p(j alpha) + y ln(mu) - ln y! - (m + y) log1p(alpha mu),
# with no difference of two lgamma values of size m ln m
nb2_ll_stable <- function(th, X, y, off) {
  k <- ncol(X); al <- exp(th[k + 1]); mu <- exp(drop(X %*% th[1:k]) + off)
  sj <- vapply(y, function(yi) if (yi > 0) sum(log1p((0:(yi - 1)) * al)) else 0, 0)
  sum(sj + y * log(mu) - lgamma(y + 1) - (1 / al + y) * log1p(al * mu))
}
prof2 <- sapply(c(-1, -3, -6, -10, -20, -30), function(la) {
  th <- c(coef(fpu), lnalpha = la)
  for (it in 1:50) { mu_u <- exp(drop(X %*% th[1:k]) + off); g <- colSums(X * ((d$y_und - mu_u) / (1 + exp(la) * mu_u)))
    Hb <- -crossprod(X, X * (mu_u * (1 + exp(la) * d$y_und) / (1 + exp(la) * mu_u)^2)); th[1:k] <- th[1:k] - solve(Hb, g) }
  c(naive = sum(nb2_ll_i(th, X, d$y_und, off)), stable = nb2_ll_stable(th, X, d$y_und, off))
})
beh("d", "under", "NB2 profile, naive and stable", "ll - Poisson ll at ln alpha = -1, -3, -6, -10, -20, -30 (naive | stable)",
    paste(paste(signif(prof2["naive", ] - as.numeric(logLik(fpu)), 4), collapse = ", "), "|", paste(signif(prof2["stable", ] - as.numeric(logLik(fpu)), 4), collapse = ", ")))
beh("d", "under", "Stata nb2_under_tight", "ll - Poisson ll", signif(sval("d", "nb2_under_tight", "ll") - as.numeric(logLik(fpu)), 4))
# The stable form against the naive one at the NB2 estimate of part b (alpha 0.93)
beh("b", "nb2_oim", "stable vs naive ll", "difference", signif(nb2_ll_stable(nb$th, X, y, off) - nb$ll, 4))
# y_huge = y_nb2 x 10^6: where is the NB2 maximum?
fph <- glm(y_huge ~ x1 + x2 + f1 + offset(log(expo)), family = poisson, data = d, control = CTL)
nbh <- catch(nb2_fit(X, d$y_huge, off, c(coef(fph), lnalpha = log(var(d$y_huge) / mean(d$y_huge)^2))))
if (is.na(nbh$error)) beh("d", "huge", "hand NB2", "lnalpha; ll; max |g|; iterations", paste(signif(nbh$value$th[["lnalpha"]], 8), signif(nbh$value$ll, 12), signif(max(abs(nbh$value$g)), 3), nbh$value$it, sep = "; ")) else beh("d", "huge", "hand NB2", "error", nbh$error)

# ===================================================================== e  fit statistics and tests
cat("\n==== e  fit statistics\n")
ll <- as.numeric(logLik(fp))
f0 <- glm(y_nb2 ~ 1 + offset(log(expo)), family = poisson, data = d, control = CTL)
ll0 <- as.numeric(logLik(f0))
cmp("e", "pois_oim", "ll_0 (constant-only Poisson)", ll0, sval("e", "pois_oim", "ll_0"))
cmp("e", "pois_oim", "r2_p", 1 - ll / ll0, sval("e", "pois_oim", "r2_p"))
S <- sq("e", "pois_oim", "estat_ic"); Sv <- setNames(S$value, sub("^.*\\|", "", S$term))
cmp("e", "pois_oim", "AIC", AIC(fp), Sv[["AIC"]])
cmp("e", "pois_oim", "BIC", BIC(fp), Sv[["BIC"]])
S <- sq("e", "nb2_oim", "estat_ic"); Svn <- setNames(S$value, sub("^.*\\|", "", S$term))
cmp("e", "nb2_oim", "AIC (glm.nb, theta counted)", AIC(gnbt), Svn[["AIC"]])
cmp("e", "nb2_oim", "BIC (glm.nb)", BIC(gnbt), Svn[["BIC"]])
beh("e", "nb2_oim", "glm.nb", "df of logLik (k + theta)", attr(logLik(gnbt), "df"))
dev <- deviance(fp); pear <- sum(residuals(fp, "pearson")^2); dfr <- df.residual(fp)
cmp("e", "pois_oim", "gof deviance", dev, sval("e", "pois_oim", "gof_chi2_d"))
cmp("e", "pois_oim", "gof Pearson", pear, sval("e", "pois_oim", "gof_chi2_p"))
cmp("e", "pois_oim", "gof df", dfr, sval("e", "pois_oim", "gof_df"))
cmp("e", "pois_oim", "gof p deviance", pchisq(dev, dfr, lower.tail = FALSE), sval("e", "pois_oim", "gof_p_d"))
cmp("e", "pois_oim", "gof p Pearson", pchisq(pear, dfr, lower.tail = FALSE), sval("e", "pois_oim", "gof_p_p"))
# glm.nb's deviance: the NB2 deviance at the fitted theta
beh("e", "nb2_oim", "glm.nb", "deviance; df; Pearson", paste(signif(deviance(gnbt), 8), df.residual(gnbt), signif(sum(residuals(gnbt, "pearson")^2), 8), sep = "; "))
# Probability weights: point estimates and the sandwich
fw <- glm(fo, family = poisson, data = d, weights = w, control = CTL)
beh("e", "pois_pw", "glm poisson weights", "warnings", "(none expected for numeric weights)")
cmp("e", "pois_pw", "b", coef(fw), svec("e", "pois_pw", "b")[names(b)])
cmp("e", "pois_pw", "V (sandwich x n/(n-1))", sandwich::sandwich(fw) * n / (n - 1), smat("e", "pois_pw")[names(b), names(b)])
cmp("e", "pois_pw", "ll (pseudo)", as.numeric(logLik(fw)), sval("e", "pois_pw", "ll"))
cmp("e", "pois_pw", "V cluster (vcovCL)", sandwich::vcovCL(fw, cluster = ~cluster_id), smat("e", "pois_pw_cl")[names(b), names(b)])
beh("e", "pois_pw", "R", "AIC(glm, weights) treats them as frequencies; AIC; Stata estat ic AIC", paste(signif(AIC(fw), 10), signif(sval("e", "pw_estat_ic", "S", "AIC"), 10)))
nbw <- nb2_fit(X, y, off, nb$th, w = d$w)
cmp("e", "nb2_pw", "b (hand weighted NB2)", nbw$th, svec("e", "nb2_pw", "b")[nm2])
Hw <- solve(-nbw$H); Sw <- nb2_scores(nbw$th, X, y, off, d$w)
cmp("e", "nb2_pw", "V (hand, n/(n-1))", n / (n - 1) * Hw %*% crossprod(Sw) %*% Hw, smat("e", "nb2_pw")[nm2, nm2])
gnw <- catch(MASS::glm.nb(fo, data = d, weights = w, control = glm.control(epsilon = 1e-14, maxit = 100)))
if (is.na(gnw$error)) {
  beh("e", "nb2_pw", "glm.nb weights", "warnings", fmtw(gnw$warnings))
  cmp("e", "nb2_pw", "b (glm.nb weights)", c(coef(gnw$value), lnalpha = -log(gnw$value$theta)), svec("e", "nb2_pw", "b")[nm2])
} else beh("e", "nb2_pw", "glm.nb weights", "error", gnw$error)
# What Stata does after weights and robust SEs
for (sc in unique(st$case[st$part == "e" & grepl("estat|lrtest", st$case)]))
  beh("e", sc, "Stata", "rc; r(chi2); r(p); r(chi2_d); messages", paste(sval("e", sc, "rc"), sval("e", sc, "r_chi2"), sval("e", sc, "r_p"), sval("e", sc, "r_chi2_d"), smsgs("e", sc), sep = "; "))
for (sc in c("pois_pw", "nb2_pw", "nb2_pw_cl", "pois_pw_cl")) beh("e", sc, "Stata", "chi2_c (LR of alpha); chi2type; crittype; vce", paste(sval("e", sc, "chi2_c"), sstr("e", sc, "chi2type"), sstr("e", sc, "crittype"), sstr("e", sc, "vce"), sep = "; "))
for (sc in c("nb2_rob", "nb2_cl")) beh("b", sc, "Stata", "chi2_c (LR of alpha); chi2type", paste(sval("b", sc, "chi2_c"), sstr("b", sc, "chi2type"), sep = "; "))
beh("e", "lr_nb_pois", "Stata lrtest", "rc; messages; last line", paste(sval("e", "lr_nb_pois", "rc"), smsgs("e", "lr_nb_pois"), sstr("e", "lr_nb_pois", "last_line"), sep = "; "))
cmp("e", "lr_nb_pois_force", "lrtest nbreg vs poisson, force = chibar2", lr, sval("e", "lr_nb_pois_force", "r_chi2"))
beh("e", "lr_nb_pois_force", "Stata lrtest, force", "p (naive, df 1); df", paste(sval("e", "lr_nb_pois_force", "r_p"), sval("e", "lr_nb_pois_force", "r_df"), sep = "; "))
# estat gof and estat ic after weights and robust SEs: what they compute
devw <- sum(d$w * 2 * ifelse(d$y_nb2 > 0, d$y_nb2 * log(d$y_nb2 / fitted(fw)), 0) - d$w * 2 * (d$y_nb2 - fitted(fw)))
cmp("e", "pw_estat_gof", "deviance (weighted, R)", deviance(fw), sval("e", "pw_estat_gof", "r_chi2_d"))
beh("e", "pw_estat_gof", "R", "deviance(glm with weights); by hand", paste(signif(deviance(fw), 10), signif(devw, 10)))
cmp("e", "pw_estat_ic", "AIC (glm with weights as frequencies)", AIC(fw), sval("e", "pw_estat_ic", "S", "AIC"))
for (sc in c("pois_rob_estat_gof", "pois_cl_estat_gof")) cmp("e", sc, "deviance (same as OIM)", dev, sval("e", sc, "r_chi2_d"))
for (sc in c("pw_estat_ic", "pois_rob_estat_ic", "pois_cl_estat_ic")) beh("e", sc, "Stata", "S: N ll0 ll df AIC BIC", paste(signif(sq("e", sc, "S")$value, 10), collapse = " "))

# ===================================================================== write
cm <- do.call(rbind, cmp_rows)
bh <- do.call(rbind, beh_rows)
write.csv(cm, file.path(out, "c0_r_compare.csv"), row.names = FALSE)
write.csv(bh, file.path(out, "c0_r_behavior.csv"), row.names = FALSE)
summ <- aggregate(reldif ~ part + case + quantity, cm, max)
cat(sprintf("\ncomparisons: %d values in %d groups; max rel. diff. %.2e; groups above 1e-6: %d\n", nrow(cm), nrow(summ), max(cm$reldif, na.rm = TRUE), sum(summ$reldif > 1e-6)))
cat(sprintf("missing comparisons (NA): %d\n", sum(is.na(cm$reldif))))
validation_lib_check("c0_r_count.R")
cat("done\n")
