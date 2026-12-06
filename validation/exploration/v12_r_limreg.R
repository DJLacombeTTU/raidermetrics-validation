# v12_r_limreg.R
#
# Exploratory, for phase V1 of version 1.2.0: the R check of
# v12_stata_limreg.do (DIAGNOSTICS_SPEC.md Section 10, Q-T1, Q-T2, Q-T4).
#   Q-T1  the heteroskedastic interval log likelihood with ln sigma_i = s +
#         z_i' gamma (Section 4.1), evaluated at Stata's intreg, het()
#         estimates, against Stata's e(ll); the LR statistic from the two
#         log likelihoods
#   Q-T2, Q-T4  the CM statistic of Section 4.2, from the rows' scores in
#         (b, ln sigma) and the moment contributions, computed here at
#         Stata's homoskedastic estimates, against the do-file's statistic
#         and tobcm's
# Nothing it writes is a reference file; it writes only to V12_OUT.
# Run from the repository root after v12_stata_limreg.do, with V12_OUT set.
# Reads   <V12_OUT>/v12_stata_limreg.dta; validation/data/sim_tobit.csv,
#         sim_terms_tobit.csv
# Writes  <V12_OUT>/v12_r_limreg.csv  (case, quantity, stata, r, reldiff)

source("validation/r_validation_lib.R")
validation_lib_use("v12_r_limreg.R", c("haven"))
out <- Sys.getenv("V12_OUT")
if (!nzchar(out)) stop("V12_OUT is not set")
st <- as.data.frame(haven::read_dta(file.path(out, "v12_stata_limreg.dta")))
sv <- function(case, q) { v <- st$value[st$case == case & st$quantity == q]; if (length(v) != 1) NA_real_ else v }
sb <- function(case) {                       # the estimates of a fit, named by Stata's column names
  r <- st[st$case == case & grepl("^b_[0-9]+$", st$quantity), ]
  r <- r[order(as.integer(sub("b_", "", r$quantity))), ]
  stats::setNames(r$value, r$strvalue)
}
res <- list()
cmp <- function(case, q, stata, r) {
  rel <- abs(stata - r) / max(abs(stata), 1e-300)
  res[[length(res) + 1]] <<- data.frame(case = case, quantity = q, stata = stata, r = r, reldiff = rel)
}

# rows: lo, hi (NA = open; lo == hi a point)
ll_rows <- function(mu, lnsig, lo, hi) {
  sig <- exp(lnsig)
  pt <- !is.na(lo) & !is.na(hi) & lo == hi
  out <- numeric(length(mu))
  out[pt] <- dnorm((hi[pt] - mu[pt]) / sig[pt], log = TRUE) - lnsig[pt]
  zl <- ifelse(is.na(lo), -Inf, (lo - mu) / sig); zu <- ifelse(is.na(hi), Inf, (hi - mu) / sig)
  iv <- !pt
  out[iv] <- log(pnorm(zu[iv]) - pnorm(zl[iv]))
  out
}
# the scores in (mu, ln sigma) and the moment contributions, homoskedastic
cm_rows <- function(mu, sig, lo, hi) {
  pt <- !is.na(lo) & !is.na(hi) & lo == hi
  dmu <- ds <- m3 <- m4 <- numeric(length(mu))
  z <- (hi[pt] - mu[pt]) / sig
  dmu[pt] <- z / sig; ds[pt] <- z^2 - 1; m3[pt] <- z^3; m4[pt] <- z^4 - 3
  iv <- !pt
  zl <- ifelse(is.na(lo[iv]), -Inf, (lo[iv] - mu[iv]) / sig); zu <- ifelse(is.na(hi[iv]), Inf, (hi[iv] - mu[iv]) / sig)
  P <- pnorm(zu) - pnorm(zl)
  fl <- ifelse(is.finite(zl), dnorm(zl), 0); fu <- ifelse(is.finite(zu), dnorm(zu), 0)
  zl0 <- ifelse(is.finite(zl), zl, 0); zu0 <- ifelse(is.finite(zu), zu, 0)
  dmu[iv] <- (fl - fu) / (sig * P); ds[iv] <- (zl0 * fl - zu0 * fu) / P
  m3[iv] <- ((zl0^2 + 2) * fl - (zu0^2 + 2) * fu) / P
  m4[iv] <- ((zl0^3 + 3 * zl0) * fl - (zu0^3 + 3 * zu0) * fu) / P
  list(dmu = dmu, ds = ds, m3 = m3, m4 = m4)
}
cm_stat <- function(X, mu, sig, lo, hi) {
  r <- cm_rows(mu, sig, lo, hi)
  G <- cbind(X * r$dmu, r$ds, r$m3, r$m4)
  sum(qr.fitted(qr(G), rep(1, nrow(G)))^2)
}

d <- read.csv("validation/data/sim_tobit.csv")
f1 <- factor(d$f1, levels = c("Low income", "Middle income", "High income"))
X <- cbind(1, d$x1, d$x2, f1 == "Middle income", f1 == "High income")
Z <- X[, -1]
lo_t <- ifelse(d$contrib_pct <= 0, NA, d$contrib_pct); hi_t <- ifelse(d$contrib_pct >= 15, NA, d$contrib_pct)

# ---- Q-T1: the heteroskedastic model's parameterization -------------------
het_ll <- function(case, X, Z, lo, hi) {
  b <- sb(case)
  bm <- b[c("model:_cons", setdiff(grep("^model:", names(b), value = TRUE), "model:_cons"))]
  bm <- b[grep("^model:", names(b))]; bm <- c(bm[length(bm)], bm[-length(bm)])   # _cons last in Stata
  bs <- b[grep("^lnsigma:", names(b))]; bs <- c(bs[length(bs)], bs[-length(bs)])
  keep_m <- !grepl("b\\.", names(bm)); keep_s <- !grepl("b\\.", names(bs))
  mu <- drop(X %*% bm[keep_m])
  lnsig <- if (length(bs) == 1) rep(bs[[1]], nrow(X)) else drop(cbind(1, Z) %*% bs[keep_s])
  sum(ll_rows(mu, lnsig, lo, hi))
}
for (case in c("tobit_hom", "tobit_het")) cmp(case, "ll", sv(case, "ll"), het_ll(case, X, Z, lo_t, hi_t))
cmp("tobit_het", "lr", sv("tobit_het", "lr"), 2 * (het_ll("tobit_het", X, Z, lo_t, hi_t) - het_ll("tobit_hom", X, Z, lo_t, hi_t)))
for (case in c("band_hom", "band_het")) cmp(case, "ll", sv(case, "ll"), het_ll(case, X, Z, d$contrib_lo, d$contrib_hi))
cmp("tobit_het_pw", "ll_weighted", sv("tobit_het_pw", "ll"),
    { b <- sb("tobit_het_pw"); bm <- b[grep("^model:", names(b))]; bm <- c(bm[length(bm)], bm[-length(bm)])
      bs <- b[grep("^lnsigma:", names(b))]; bs <- c(bs[length(bs)], bs[-length(bs)])
      mu <- drop(X %*% bm[!grepl("b\\.", names(bm))]); ls <- drop(cbind(1, Z) %*% bs[!grepl("b\\.", names(bs))])
      sum(d$w * ll_rows(mu, ls, lo_t, hi_t)) })

# ---- Q-T2, Q-T4: the CM statistic ------------------------------------------
cm_case <- function(case, lo, hi, scase = case) {
  b <- sb(case)
  bm <- b[grep("^model:", names(b))]; bm <- c(bm[length(bm)], bm[-length(bm)])
  bm <- bm[!grepl("b\\.", names(bm))]
  sig <- exp(b[["lnsigma:_cons"]])
  cm_stat(X, drop(X %*% bm), sig, lo, hi)
}
cmp("tobit_two", "cm", sv("tobit_two", "cm"), cm_case("tobit_hom", lo_t, hi_t))
cmp("band", "cm", sv("band", "cm"), cm_case("band_hom", d$contrib_lo, d$contrib_hi))
b0 <- sb("tobit_ll0")                        # tobit, ll(0): model x1 x2 fd2 fd3 _cons, var(e.)
bm0 <- b0[grep("^contrib_pct:", names(b0))]; bm0 <- c(bm0[length(bm0)], bm0[-length(bm0)])
sig0 <- sqrt(b0[[grep("var\\(e", names(b0))]])
lo0 <- ifelse(d$contrib_pct <= 0, NA, d$contrib_pct); hi0 <- ifelse(d$contrib_pct <= 0, 0, d$contrib_pct)
cm0 <- cm_stat(X, drop(X %*% bm0), sig0, lo0, hi0)
cmp("tobit_ll0", "cm", sv("tobit_ll0", "cm"), cm0)
cmp("tobcm_v12", "cm", sv("tobcm_v12", "cm"), cm0)

tab <- do.call(rbind, res)
write.csv(tab, file.path(out, "v12_r_limreg.csv"), row.names = FALSE)
print(tab, row.names = FALSE, digits = 12)
validation_lib_check("v12_r_limreg.R")
