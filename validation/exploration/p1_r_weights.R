# p1_r_weights.R (exploration, Phase P1)
#
# The weighted statistics for PANEL_SPEC.md, P1 (the owner's PD12 change):
# which statistics xtreg, fe and regress post under probability weights and
# how each is computed, checked by hand against p0_stata_panel.do's weighted
# fits (b_fe_pw, u_fe_pw, b_pool_pw, u_pool_pw, b_fd_pw, u_fd_pw); and what
# plm's weights argument and lm() with sandwich give, for the R equivalent.
# Definitions tried for each statistic (weights w normalized to sum to N):
#   rss      sum w e^2 over the within (fe) or OLS residuals
#   sigma_e  sqrt(rss / (N - n - k)) (fe)
#   rmse     sqrt(rss / (N - k - 1)) (fe: regress's own df) or (N - K)
#   r2_w     weighted, 1 - rss / sum w ytilde^2
#   r2_b, r2_o, corr, sigma_u   unweighted correlations and SD, as the
#            unweighted fit computes them (xtreg_fe.ado: summ and corr
#            without weights), from the weighted coefficients
#   r2       (regress) weighted, 1 - rss / sum w (y - ybar_w)^2
#   ll, ll_0 regress's -N/2 (1 + log(2 pi rss / N)) with the weighted rss,
#            of the fit and of the intercept-only (or within-only) model
#   F        the Wald F with the cluster-robust variance, numerator df the
#            slopes (e(df_b) for fe)
# Run from the repository root with P0_OUT (p0_r_data.R's panels and the
# Stata results) and P1_OUT set, both outside the repository:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/p1_r_weights.R
# Writes  <P1_OUT>/p1_weights_compare.csv   case, quantity, term, Stata's
#                                           value, R's, source, measure,
#                                           difference, verdict (the
#                                           decision rule of CONVENTIONS 7)
# Packages: haven, plm, sandwich from the validation library.

source("validation/r_validation_lib.R")
validation_lib_use("p1_r_weights.R", c("haven", "plm", "sandwich"))
source("validation/exploration/p0_panel_lib.R")
p0 <- Sys.getenv("P0_OUT"); out <- Sys.getenv("P1_OUT")
stopifnot(nzchar(p0), dir.exists(p0), nzchar(out), dir.exists(out))
st <- as.data.frame(haven::read_dta(file.path(p0, "p0_stata_results.dta")))
S <- function(case, q, term = "") { v <- st$value[st$case == case & st$quantity == q & st$term == term]; if (length(v)) v[1] else NA_real_ }
Sb <- function(case) { r <- st[st$case == case & st$quantity == "b", ]; setNames(r$value, r$term) }
SV <- function(case) {
  rb <- st[st$case == case & st$quantity == "b", ]; rv <- st[st$case == case & st$quantity == "V", ]
  matrix(rv$value, nrow(rb), nrow(rb), byrow = TRUE, dimnames = list(rb$term, rb$term))
}
rows <- list()
add <- function(case, q, term, s, r, src) {
  if (is.na(s) || is.na(r)) { rows[[length(rows) + 1]] <<- data.frame(case = case, quantity = q, term = term, stata = s, r = r, source = src, measure = "note", diff = NA, pass = NA); return(invisible()) }
  d <- abs(s - r); rel <- abs(s) >= 1e-6
  rows[[length(rows) + 1]] <<- data.frame(case = case, quantity = q, term = term, stata = s, r = r, source = src,
                                          measure = if (rel) "rel" else "abs", diff = if (rel) d / abs(s) else d,
                                          pass = if (rel) d / abs(s) <= 1e-6 else d <= 1e-8)
}
fac <- function(v, nm, levs) { M <- sapply(levs[-1], function(l) as.numeric(v == l)); colnames(M) <- paste0(levs[-1], ".", nm); M }

for (D in c("b", "u")) {
  d <- read.csv(file.path(p0, sprintf("p0_%s.csv", if (D == "b") "pb" else "pu"))); d <- d[order(d$id, d$year), ]
  N <- nrow(d); w <- d$w * N / sum(d$w); id <- d$id
  cs <- function(x) paste0(D, "_", x)
  # ---- fixed effects, pweights
  X <- cbind(x1 = d$x1, x2 = d$x2, fac(d$f, "f", 1:3))
  fe <- pl_fe(d$y, X, id, w = d$w)
  sb <- Sb(cs("fe_pw"))
  for (t in c("x1", "x2", "2.f", "3.f", "_cons")) add(cs("fe_pw"), "b", t, sb[[t]], fe$b[[t]], "hand")
  n <- length(unique(id)); k <- 4; G <- n
  Xd <- X - pl_means(X, id); yd <- d$y - ave(d$y, id)
  e <- drop(yd - Xd %*% fe$b[colnames(X)])
  rss <- sum(w * e^2)
  add(cs("fe_pw"), "rss", "", S(cs("fe_pw"), "rss"), rss, "hand: sum w e^2, w normalized to N")
  add(cs("fe_pw"), "sigma_e", "", S(cs("fe_pw"), "sigma_e"), sqrt(rss / (N - n - k)), "hand: sqrt(rss / (N - n - k))")
  add(cs("fe_pw"), "rmse", "", S(cs("fe_pw"), "rmse"), sqrt(rss / (N - k - 1)), "hand: sqrt(rss / (N - k - 1))")
  add(cs("fe_pw"), "r2_w", "", S(cs("fe_pw"), "r2_w"), 1 - rss / sum(w * yd^2), "hand: weighted within R2")
  xb <- drop(X %*% fe$b[colnames(X)]) + fe$b[["_cons"]]
  u <- tapply(d$y - xb, id, mean)
  add(cs("fe_pw"), "r2_o", "", S(cs("fe_pw"), "r2_o"), cor(d$y, xb)^2, "hand: unweighted corr^2")
  add(cs("fe_pw"), "r2_b", "", S(cs("fe_pw"), "r2_b"), cor(tapply(d$y, id, mean), tapply(xb, id, mean))^2, "hand: unweighted corr^2 of unit means")
  add(cs("fe_pw"), "sigma_u", "", S(cs("fe_pw"), "sigma_u"), sd(u), "hand: unweighted SD of u_i")
  add(cs("fe_pw"), "corr", "", S(cs("fe_pw"), "corr"), cor(xb, u[as.character(id)]), "hand: unweighted corr(xb, u_i)")
  add(cs("fe_pw"), "rho", "", S(cs("fe_pw"), "rho"), sd(u)^2 / (sd(u)^2 + rss / (N - n - k)), "hand")
  Vs <- fe$V$cluster[c("x1", "x2", "2.f", "3.f"), c("x1", "x2", "2.f", "3.f")]
  bs <- fe$b[c("x1", "x2", "2.f", "3.f")]
  add(cs("fe_pw"), "F", "", S(cs("fe_pw"), "F"), drop(t(bs) %*% solve(Vs, bs)) / 4, "hand: Wald F, 4 numerator df")
  ll <- function(r) -N / 2 * (1 + log(2 * pi * r / N))
  add(cs("fe_pw"), "ll", "", S(cs("fe_pw"), "ll"), ll(rss), "hand: -N/2 (1 + log(2 pi rss / N))")
  add(cs("fe_pw"), "ll_0", "", S(cs("fe_pw"), "ll_0"), ll(sum(w * yd^2)), "hand: the same with the within total sum of squares")
  # plm with weights
  pd <- plm::pdata.frame(transform(d, f = factor(f)), index = c("id", "year"))
  mw <- tryCatch(plm::plm(y ~ x1 + x2 + f, pd, model = "within", weights = w), error = function(e) e)
  if (inherits(mw, "error")) add(cs("fe_pw"), "plm_error", conditionMessage(mw), NA, NA, "plm within, weights")
  else {
    bp <- coef(mw); names(bp) <- sub("^f([23])$", "\\1.f", names(bp))
    for (t in names(bp)) add(cs("fe_pw"), "b", t, sb[[t]], bp[[t]], "plm within, weights")
    Vp <- tryCatch(plm::vcovHC(mw, method = "arellano", type = "sss", cluster = "group"), error = function(e) e)
    if (inherits(Vp, "error")) add(cs("fe_pw"), "plm_vcovHC_error", conditionMessage(Vp), NA, NA, "plm within, weights, vcovHC")
  }
  # lm with unit dummies and weights; sandwich's CR0 times Stata's factor
  dl <- transform(d, f = factor(f), idf = factor(id))
  lmw <- lm(y ~ x1 + x2 + f + idf, data = dl, weights = w)
  V0 <- sandwich::vcovCL(lmw, cluster = ~id, type = "HC0", cadjust = FALSE)
  q <- G / (G - 1) * (N - 1) / (N - k - 1)
  nm <- c(x1 = "x1", x2 = "x2", f2 = "2.f", f3 = "3.f")
  SVf <- SV(cs("fe_pw"))
  for (t in names(nm)) {
    add(cs("fe_pw"), "b", nm[[t]], sb[[nm[[t]]]], coef(lmw)[[t]], "lm + factor(id), weights")
    add(cs("fe_pw"), "V", paste0(nm[[t]], "|", nm[[t]]), SVf[nm[[t]], nm[[t]]], V0[t, t] * q, "lm + factor(id), weights; sandwich CR0 x G/(G-1) (N-1)/(N-k-1)")
  }
  # ---- pooled and first differences, pweights (regress)
  Xp <- cbind(x1 = d$x1, x2 = d$x2, z = d$z, fac(d$f, "f", 1:3), `_cons` = 1)
  po <- pl_pool(d$y, Xp, id, w = d$w)
  sp <- Sb(cs("pool_pw"))
  for (t in names(po$b)) add(cs("pool_pw"), "b", t, sp[[t]], po$b[[t]], "hand")
  e <- d$y - drop(Xp %*% po$b); rssp <- sum(w * e^2); K <- ncol(Xp)
  add(cs("pool_pw"), "rss", "", S(cs("pool_pw"), "rss"), rssp, "hand: sum w e^2, w normalized to N")
  add(cs("pool_pw"), "r2", "", S(cs("pool_pw"), "r2"), 1 - rssp / sum(w * (d$y - weighted.mean(d$y, w))^2), "hand: weighted R2")
  add(cs("pool_pw"), "rmse", "", S(cs("pool_pw"), "rmse"), sqrt(rssp / (N - K)), "hand: sqrt(rss / (N - K))")
  add(cs("pool_pw"), "F", "", S(cs("pool_pw"), "F"), pl_wald(po$b, po$V$cluster, setdiff(names(po$b), "_cons"))[["chi2"]] / (K - 1), "hand: Wald F")
  add(cs("pool_pw"), "ll", "", S(cs("pool_pw"), "ll"), ll(rssp), "hand")
  lmp <- lm(y ~ x1 + x2 + z + factor(f), data = d, weights = w)
  Vlp <- sandwich::vcovCL(lmp, cluster = ~id, type = "HC1")
  SVp <- SV(cs("pool_pw"))
  for (t in c("x1", "x2", "z")) add(cs("pool_pw"), "V", paste0(t, "|", t), SVp[t, t], Vlp[t, t], "lm, weights; sandwich vcovCL HC1")
  mpw <- tryCatch(plm::plm(y ~ x1 + x2 + z + f, pd, model = "pooling", weights = w), error = function(e) e)
  if (!inherits(mpw, "error")) {
    for (t in c("x1", "x2", "z")) add(cs("pool_pw"), "b", t, sp[[t]], coef(mpw)[[t]], "plm pooling, weights")
    Vq <- tryCatch(plm::vcovHC(mpw, method = "arellano", type = "sss", cluster = "group"), error = function(e) e)
    if (inherits(Vq, "error")) add(cs("pool_pw"), "plm_vcovHC_error", conditionMessage(Vq), NA, NA, "plm pooling, weights, vcovHC")
  }
  fd <- pl_fd_data(d, "y", c("x1", "x2", "f2", "f3"), cbind(x1 = d$x1, x2 = d$x2, f2 = d$f2, f3 = d$f3))
  wf <- d$w[fd$keep]; Nf <- length(fd$y); wfn <- wf * Nf / sum(wf)
  fdf <- pl_pool(fd$y, fd$X, fd$id, w = wf)
  sf <- Sb(cs("fd_pw")); SVd <- SV(cs("fd_pw"))
  for (t in names(fdf$b)) {
    add(cs("fd_pw"), "b", t, sf[[t]], fdf$b[[t]], "hand")
    add(cs("fd_pw"), "V", paste0(t, "|", t), SVd[t, t], fdf$V$cluster[t, t], "hand")
  }
  ef <- fd$y - drop(fd$X %*% fdf$b)
  add(cs("fd_pw"), "r2", "", S(cs("fd_pw"), "r2"), 1 - sum(wfn * ef^2) / sum(wfn * (fd$y - weighted.mean(fd$y, wfn))^2), "hand: weighted R2")
  add(cs("fd_pw"), "N", "", S(cs("fd_pw"), "N"), Nf, "hand")
  add(cs("fd_pw"), "N_clust", "", S(cs("fd_pw"), "N_clust"), length(unique(fd$id)), "hand")
  mfw <- tryCatch(plm::plm(y ~ x1 + x2 + f2 + f3, pd, model = "fd", weights = w), error = function(e) e)
  add(cs("fd_pw"), "plm_fd_weights", if (inherits(mfw, "error")) conditionMessage(mfw) else sprintf("fit, %d rows", nobs(mfw)), NA, NA, "plm fd, weights")
}
res <- do.call(rbind, rows)
write.csv(res, file.path(out, "p1_weights_compare.csv"), row.names = FALSE)
print(res[, c("case", "quantity", "term", "stata", "r", "source", "diff", "pass")], row.names = FALSE, digits = 10, right = FALSE)
validation_lib_check("p1_r_weights.R")
