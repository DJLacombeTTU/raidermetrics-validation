# p0_r_panel.R (exploration, Phase P0)
#
# The R side of PANEL_SPEC.md, Phase P0: every case of p0_stata_panel.do
# computed again by hand (p0_panel_lib.R, base R) and, where plm has the
# estimator, by plm, and compared with Stata under the decision rule
# (CONVENTIONS 7: relative difference at most 1e-6, with an absolute
# fallback of 1e-8, or 1e-10 for p-values, when Stata's value is below 1e-6
# in magnitude; off-diagonal covariances on the correlation scale, the
# diagonal from the R value). Also records what plm and nlme do with the
# data problems, and which plm random.method and vcovHC type give Stata's
# numbers.
# Run from the repository root with P0_OUT set, after p0_r_data.R and
# p0_stata_panel.do:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/p0_r_panel.R
# Reads   <P0_OUT>/p0_<panel>.csv, p0_stata_results.dta
# Writes  <P0_OUT>/p0_r_compare.csv    one row per compared value: case,
#                                      quantity, term, Stata's value, R's,
#                                      the source (hand, plm, nlme, lm), the
#                                      measure (rel, abs, corr), the
#                                      difference and the verdict
#         <P0_OUT>/p0_r_behavior.csv   what each tool did on each case
# Packages: haven, plm 2.6-7 (and its imports), sandwich from the
# validation library; nlme and stats from R's own library.

source("validation/r_validation_lib.R")
validation_lib_use("p0_r_panel.R", c("haven", "plm", "sandwich"))
source("validation/exploration/p0_panel_lib.R")
out <- Sys.getenv("P0_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()

st <- as.data.frame(haven::read_dta(file.path(out, "p0_stata_results.dta")))
st$strvalue <- as.character(st$strvalue)
rd <- function(nm) { d <- read.csv(file.path(out, sprintf("p0_%s.csv", nm))); d[order(d$id, d$year), ] }

# ---------------------------------------------------------------- Stata side
S <- function(case, q, term = "") {
  v <- st$value[st$case == case & st$quantity == q & st$term == term]
  if (length(v)) v[1] else NA_real_
}
Sstr <- function(case, q) { v <- st$strvalue[st$case == case & st$quantity == q]; if (length(v)) v[1] else NA_character_ }
Smsgs <- function(case) paste(st$strvalue[st$case == case & st$quantity == "msg"], collapse = " | ")
# e(b) and e(V) without base levels and omitted terms (zero variance); CRE's
# equation names mapped: xit_vars:x -> x, xt_means:x -> mean:x
smap <- function(nm) sub("^y:", "", sub("^xit_vars:", "", sub("^xt_means:", "mean:", nm)))
Sbv <- function(case) {
  rb <- st[st$case == case & st$quantity == "b", ]
  if (!nrow(rb)) return(NULL)
  rv <- st[st$case == case & st$quantity == "V", ]
  nm <- rb$term
  V <- matrix(rv$value, length(nm), length(nm), byrow = TRUE, dimnames = list(smap(nm), smap(nm)))
  b <- setNames(rb$value, smap(nm))
  keep <- diag(V) > 0 & !grepl("(^|:)[0-9]*(b|o|bo|ob)\\.", nm)
  list(b = b[keep], V = V[keep, keep, drop = FALSE], dropped = smap(nm)[!keep])
}

# ---------------------------------------------------------------- recorders
cmp <- list(); beh <- list()
judge <- function(s, r, kind = "value") {
  s <- if (length(s)) as.numeric(s[1]) else NA_real_; r <- if (length(r)) as.numeric(r[1]) else NA_real_
  if (!is.finite(s) || !is.finite(r)) return(list(measure = "na", diff = NA_real_, pass = NA))
  d <- abs(s - r)
  if (abs(s) >= 1e-6) list(measure = "rel", diff = d / abs(s), pass = d / abs(s) <= 1e-6)
  else list(measure = "abs", diff = d, pass = d <= if (kind == "p") 1e-10 else 1e-8)
}
add <- function(case, quantity, term, s, r, source, kind = "value") {
  j <- judge(s, r, kind)
  s <- if (length(s)) as.numeric(s[1]) else NA_real_; r <- if (length(r)) as.numeric(r[1]) else NA_real_
  cmp[[length(cmp) + 1]] <<- data.frame(case = case, quantity = quantity, term = term, stata = s, r = r, source = source,
                                        measure = j$measure, diff = j$diff, pass = j$pass)
}
note <- function(case, tool, what) beh[[length(beh) + 1]] <<- data.frame(case = case, tool = tool, what = what)
# b and V against Stata's; Vr's names must be Stata's
addbv <- function(case, b, V, source, terms = NULL) {
  s <- Sbv(case)
  if (is.null(s)) { note(case, source, "no Stata fit to compare"); return(invisible()) }
  cm <- intersect(names(s$b), names(b))
  if (!is.null(terms)) cm <- intersect(cm, terms)
  miss <- setdiff(if (is.null(terms)) names(s$b) else intersect(names(s$b), terms), names(b))
  if (length(miss)) note(case, source, paste("terms not in R:", paste(miss, collapse = " ")))
  for (t in cm) add(case, "b", t, s$b[[t]], b[[t]], source)
  if (is.null(V)) return(invisible())
  for (i in seq_along(cm)) for (k in seq_along(cm)) {
    a <- cm[i]; c2 <- cm[k]
    if (k < i) next
    if (i == k) add(case, "V", paste0(a, "|", a), s$V[a, a], V[a, a], source)
    else {
      dd <- abs(s$V[a, c2] - V[a, c2]) / sqrt(V[a, a] * V[c2, c2])
      cmp[[length(cmp) + 1]] <<- data.frame(case = case, quantity = "V", term = paste0(a, "|", c2), stata = s$V[a, c2], r = V[a, c2],
                                            source = source, measure = "corr", diff = dd, pass = dd <= 1e-6)
    }
  }
}

# ---------------------------------------------------------------- designs
fac <- function(v, nm, levs = sort(unique(v))) {
  M <- sapply(levs[-1], function(l) as.numeric(v == l))
  if (is.null(dim(M))) M <- matrix(M, ncol = length(levs) - 1)
  colnames(M) <- paste0(levs[-1], ".", nm)
  M
}
mkX <- function(d, z = TRUE, year = FALSE, sector = FALSE, cons = TRUE, f = TRUE) {
  X <- cbind(x1 = d$x1, x2 = d$x2)
  if (z) X <- cbind(X, z = d$z)
  if (f) X <- cbind(X, fac(d$f, "f", 1:3))
  if (sector) X <- cbind(X, fac(d$sector, "sector", 1:3))
  if (year) X <- cbind(X, fac(d$year, "year"))
  if (cons) X <- cbind(X, `_cons` = 1)
  X
}
# plm names to Stata's
pmap <- function(nm, fd = FALSE) {
  nm <- sub("^\\(Intercept\\)$", "_cons", nm)
  nm <- sub("^factor\\(year\\)([0-9]+)$", "\\1.year", nm)
  if (fd) nm <- ifelse(nm %in% c("x1", "x2", "f2", "f3"), paste0("D.", nm), nm)
  else { nm <- sub("^f([23])$", "\\1.f", nm); nm <- sub("^sector([23])$", "\\1.sector", nm) }
  nm
}
pbv <- function(m, V = vcov(m), fd = FALSE) {
  b <- coef(m); names(b) <- pmap(names(b), fd)
  V <- as.matrix(V); dimnames(V) <- list(names(b), names(b))
  list(b = b, V = V)
}
pdat <- function(d) {
  if (!is.null(d$f)) d$f <- factor(d$f)
  if (!is.null(d$sector)) d$sector <- factor(d$sector)
  plm::pdata.frame(d, index = c("id", "year"), drop.index = FALSE)
}
vc_sss <- function(m) plm::vcovHC(m, method = "arellano", type = "sss", cluster = "group")
tryv <- function(expr) tryCatch(list(v = expr, err = NA_character_, warn = NA_character_),
                                warning = function(w) list(v = suppressWarnings(expr), err = NA_character_, warn = conditionMessage(w)),
                                error = function(e) list(v = NULL, err = conditionMessage(e), warn = NA_character_))

# ---------------------------------------------------------------- part a
for (D in c("b", "u")) {
  d <- rd(if (D == "b") "pb" else "pu")
  pd <- pdat(d)
  cs <- function(x) paste0(D, "_", x)
  id <- d$id
  note(cs("xtset"), "stata", sprintf("r(balanced) %s; r(gaps) %s; msgs: %s", Sstr(cs("xtset"), "r_balanced"), S(cs("xtset"), "r_gaps"), Smsgs(cs("xtset"))))

  # pooled OLS
  X <- mkX(d)
  po <- pl_pool(d$y, X, id)
  addbv(cs("pool_conv"), po$b, po$V$conv, "hand")
  addbv(cs("pool_rob"), po$b, po$V$robust, "hand")
  addbv(cs("pool_cl"), po$b, po$V$cluster, "hand")
  add(cs("pool_conv"), "r2", "", S(cs("pool_conv"), "r2"), po$r2, "hand")
  add(cs("pool_conv"), "F", "", S(cs("pool_conv"), "F"), po$F$conv[["F"]], "hand")
  add(cs("pool_cl"), "F", "", S(cs("pool_cl"), "F"), po$F$cluster[["F"]], "hand")
  add(cs("pool_cl"), "df_r", "", S(cs("pool_cl"), "df_r"), po$G - 1, "hand")
  mp <- plm::plm(y ~ x1 + x2 + z + f, pd, model = "pooling")
  addbv(cs("pool_conv"), pbv(mp)$b, pbv(mp)$V, "plm")
  addbv(cs("pool_cl"), pbv(mp)$b, pbv(mp, vc_sss(mp))$V, "plm")
  lmf <- lm(y ~ x1 + x2 + z + factor(f), d)
  Vlm <- sandwich::vcovCL(lmf, cluster = ~id, type = "HC1"); bl <- coef(lmf)
  names(bl) <- sub("factor\\(f\\)([23])", "\\1.f", pmap(names(bl))); dimnames(Vlm) <- list(names(bl), names(bl))
  addbv(cs("pool_cl"), bl, Vlm, "lm+sandwich")
  Vhc1 <- sandwich::vcovHC(lmf, type = "HC1"); dimnames(Vhc1) <- list(names(bl), names(bl))
  addbv(cs("pool_rob"), bl, Vhc1, "lm+sandwich")

  # fixed effects
  Xf <- mkX(d, z = FALSE, cons = FALSE)
  fe <- pl_fe(d$y, Xf, id)
  for (cc in c("fe_conv", "fe_cl", "fe_rob")) {
    addbv(cs(cc), fe$b, if (cc == "fe_conv") fe$V$conv else fe$V$cluster, "hand")
    for (q in c("sigma_u", "sigma_e", "rho", "corr", "r2_w", "r2_b", "r2_o")) add(cs(cc), q, "", S(cs(cc), q), fe[[q]], "hand")
    add(cs(cc), "N_g", "", S(cs(cc), "N_g"), fe$n, "hand")
  }
  add(cs("fe_conv"), "F_f", "", S(cs("fe_conv"), "F_f"), fe$F_f, "hand")
  add(cs("fe_conv"), "p_f", "", S(cs("fe_conv"), "p_f"), fe$p_f, "hand", "p")
  add(cs("fe_conv"), "df_r", "", S(cs("fe_conv"), "df_r"), fe$df_r, "hand")
  add(cs("fe_conv"), "F", "", S(cs("fe_conv"), "F"), fe$F$conv[["F"]], "hand")
  add(cs("fe_cl"), "F", "", S(cs("fe_cl"), "F"), fe$F$cluster[["F"]], "hand")
  add(cs("fe_cl"), "df_r", "", S(cs("fe_cl"), "df_r"), fe$G - 1, "hand")
  s_cl <- Sbv(cs("fe_cl"))
  note(cs("fe_cl"), "hand", sprintf("Stata V[x1,x1] / hand with G/(G-1)(N-1)/(N-k-1): %.12f; / hand with (N-1)/(N-n-k): %.12f",
                                    s_cl$V["x1", "x1"] / fe$V$cluster["x1", "x1"], s_cl$V["x1", "x1"] / fe$V$cluster_alt["x1", "x1"]))
  fer <- pl_fe(d$y, Xf, id, cl = d$region)
  addbv(cs("fe_clreg"), fer$b, fer$V$cluster, "hand")
  add(cs("fe_clreg"), "df_r", "", S(cs("fe_clreg"), "df_r"), fer$G - 1, "hand")
  mw <- plm::plm(y ~ x1 + x2 + f, pd, model = "within")
  addbv(cs("fe_conv"), pbv(mw)$b, pbv(mw)$V, "plm")
  addbv(cs("fe_cl"), pbv(mw)$b, pbv(mw, vc_sss(mw))$V, "plm")
  Vhc0 <- plm::vcovHC(mw, method = "arellano", type = "HC0", cluster = "group")
  note(cs("fe_cl"), "plm", sprintf("vcovHC(type='sss')[x1,x1] / Stata: %.12f; type HC0: %.12f; Stata/HC0 = %.12f, G/(G-1)(N-1)/(N-k-1) = %.12f",
                                   vc_sss(mw)[1, 1] / s_cl$V["x1", "x1"], Vhc0[1, 1] / s_cl$V["x1", "x1"], s_cl$V["x1", "x1"] / Vhc0[1, 1],
                                   fe$G / (fe$G - 1) * (fe$N - 1) / (fe$N - fe$k - 1)))
  wi <- tryv(plm::within_intercept(mw))
  if (!is.null(wi$v)) {
    add(cs("fe_conv"), "b", "_cons", Sbv(cs("fe_conv"))$b[["_cons"]], unname(wi$v[1]), "plm within_intercept")
    add(cs("fe_conv"), "V", "_cons|_cons", Sbv(cs("fe_conv"))$V["_cons", "_cons"], attr(wi$v, "se")^2, "plm within_intercept")
  }
  mpw <- plm::plm(y ~ x1 + x2 + f, pd, model = "pooling")
  pf <- plm::pFtest(mw, mpw)
  add(cs("fe_conv"), "F_f", "", S(cs("fe_conv"), "F_f"), unname(pf$statistic), "plm pFtest")
  add(cs("fe_conv"), "r2_w", "", S(cs("fe_conv"), "r2_w"), unname(plm::r.squared(mw)), "plm r.squared")
  note(cs("fe_conv"), "stata", sprintf("df_a %s, df_r %s, table df %s", S(cs("fe_conv"), "df_a"), S(cs("fe_conv"), "df_r"), S(cs("fe_conv"), "table", "df|x1")))
  note(cs("fe_cl"), "stata", sprintf("df_r %s, table df %s, N_clust %s", S(cs("fe_cl"), "df_r"), S(cs("fe_cl"), "table", "df|x1"), S(cs("fe_cl"), "N_clust")))
  # time-invariant covariates under fe
  fz <- pl_fe(d$y, mkX(d, cons = FALSE), id)
  addbv(cs("fe_z"), fz$b, fz$V$conv, "hand")
  note(cs("fe_z"), "stata", paste("omitted:", paste(Sbv(cs("fe_z"))$dropped, collapse = " "), "| msgs:", Smsgs(cs("fe_z"))))
  note(cs("fe_z"), "hand", paste("omitted:", paste(fz$omitted, collapse = " ")))
  mwz <- tryv(plm::plm(y ~ x1 + x2 + z + f, pd, model = "within"))
  note(cs("fe_z"), "plm", if (is.null(mwz$v)) paste("error:", mwz$err) else paste("coefficients:", paste(names(coef(mwz$v)), collapse = " "), "| aliased:", paste(names(which(mwz$v$aliased)), collapse = " "), "| warning:", mwz$warn))
  fs <- pl_fe(d$y, mkX(d, z = FALSE, sector = TRUE, cons = FALSE), id)
  addbv(cs("fe_sector"), fs$b, fs$V$conv, "hand")
  note(cs("fe_sector"), "stata", paste("omitted:", paste(Sbv(cs("fe_sector"))$dropped, collapse = " "), "| msgs:", Smsgs(cs("fe_sector"))))
  # two-way
  X2 <- mkX(d, z = FALSE, year = TRUE, cons = FALSE)
  fe2 <- pl_fe(d$y, X2, id)
  addbv(cs("fe2_conv"), fe2$b, fe2$V$conv, "hand")
  addbv(cs("fe2_cl"), fe2$b, fe2$V$cluster, "hand")
  for (q in c("sigma_u", "sigma_e", "r2_w", "r2_b", "r2_o")) add(cs("fe2_conv"), q, "", S(cs("fe2_conv"), q), fe2[[q]], "hand")
  add(cs("fe2_conv"), "F_f", "", S(cs("fe2_conv"), "F_f"), fe2$F_f, "hand")
  mw2 <- plm::plm(y ~ x1 + x2 + f, pd, model = "within", effect = "twoways")
  addbv(cs("fe2_conv"), pbv(mw2)$b, pbv(mw2)$V, "plm twoways")
  addbv(cs("fe2_cl"), pbv(mw2)$b, pbv(mw2, vc_sss(mw2))$V, "plm twoways")
  mw2d <- plm::plm(y ~ x1 + x2 + f + factor(year), pd, model = "within")
  addbv(cs("fe2_cl"), pbv(mw2d)$b, pbv(mw2d, vc_sss(mw2d))$V, "plm one-way + factor(year)")

  # random effects
  Xr <- mkX(d)
  for (meth in c("stata", "sa")) {
    re <- pl_re(d$y, Xr, id, method = meth)
    cc <- if (meth == "stata") "re_conv" else "re_sa"
    addbv(cs(cc), re$b, re$V$conv, "hand")
    for (q in c("sigma_u", "sigma_e", "rho", "r2_w", "r2_b", "r2_o", "Tbar", "rmse")) add(cs(cc), q, "", S(cs(cc), q), re[[q]], "hand")
    add(cs(cc), "chi2", "", S(cs(cc), "chi2"), re$chi2$conv[["chi2"]], "hand")
    if (re$balanced) add(cs(cc), "theta", "", S(cs(cc), "theta"), re$theta[1], "hand")
    else {
      add(cs(cc), "thta_min", "", S(cs(cc), "thta_min"), min(re$theta), "hand")
      add(cs(cc), "thta_max", "", S(cs(cc), "thta_max"), max(re$theta), "hand")
      qq <- quantile(re$theta, c(.05, .5, .95), type = 2, names = FALSE)
      add(cs(cc), "thta_5", "", S(cs(cc), "thta_5"), qq[1], "hand (one per unit, quantile type 2)")
      add(cs(cc), "thta_50", "", S(cs(cc), "thta_50"), qq[2], "hand (one per unit, quantile type 2)")
      add(cs(cc), "thta_95", "", S(cs(cc), "thta_95"), qq[3], "hand (one per unit, quantile type 2)")
    }
    ccl <- if (meth == "stata") "re_cl" else "re_sa_cl"
    addbv(cs(ccl), re$b, re$V$cluster, "hand")
    s_r <- Sbv(cs(ccl))
    note(cs(ccl), "hand", sprintf("Stata V[x1,x1] / hand G/(G-1)(N-1)/(N-K): %.12f; / hand G/(G-1): %.12f",
                                  s_r$V["x1", "x1"] / re$V$cluster["x1", "x1"], s_r$V["x1", "x1"] / re$V$cluster_g["x1", "x1"]))
    add(cs(ccl), "chi2", "", S(cs(ccl), "chi2"), re$chi2$cluster[["chi2"]], "hand")
    if (meth == "stata") { addbv(cs("re_rob"), re$b, re$V$cluster, "hand"); re_h <- re }
    else re_sa_h <- re
  }
  note(cs("re_conv"), "stata", sprintf("table df row %s (missing: z statistics); chi2type %s", S(cs("re_conv"), "table", "df|x1"), Sstr(cs("re_conv"), "chi2type")))
  for (meth in c("swar", "amemiya", "walhus", "nerlove")) {
    mr <- tryv(plm::plm(y ~ x1 + x2 + z + f, pd, model = "random", random.method = meth))
    if (is.null(mr$v)) { note(cs("re_conv"), paste("plm", meth), paste("error:", mr$err)); next }
    ec <- plm::ercomp(mr$v)
    for (cc in c("re_conv", "re_sa")) {
      addbv(cs(cc), pbv(mr$v)$b, pbv(mr$v)$V, paste("plm", meth))
      add(cs(cc), "sigma_u", "", S(cs(cc), "sigma_u"), sqrt(ec$sigma2[["id"]]), paste("plm", meth))
      add(cs(cc), "sigma_e", "", S(cs(cc), "sigma_e"), sqrt(ec$sigma2[["idios"]]), paste("plm", meth))
    }
    if (meth == "swar") {
      # plm's swar against the hand version of its formula (swar_w), plm's values in the stata column
      hs <- pl_re(d$y, Xr, id, method = "swar_w")
      pb_ <- pbv(mr$v)
      for (t in names(hs$b)) add(cs("plm_swar"), "b", t, pb_$b[[t]], hs$b[[t]], "hand swar_w vs plm swar")
      for (t in names(hs$b)) add(cs("plm_swar"), "V", paste0(t, "|", t), pb_$V[t, t], hs$V$conv[t, t], "hand swar_w vs plm swar")
      add(cs("plm_swar"), "sigma_u", "", sqrt(ec$sigma2[["id"]]), hs$sigma_u, "hand swar_w vs plm swar")
      add(cs("plm_swar"), "theta_max", "", max(ec$theta), max(hs$theta), "hand swar_w vs plm swar")
      add(cs("plm_swar"), "theta_min", "", min(ec$theta), min(hs$theta), "hand swar_w vs plm swar")
      addbv(cs("re_cl"), pbv(mr$v)$b, pbv(mr$v, vc_sss(mr$v))$V, "plm swar")
      addbv(cs("re_sa_cl"), pbv(mr$v)$b, pbv(mr$v, vc_sss(mr$v))$V, "plm swar")
      note(cs("re_conv"), "plm swar", sprintf("theta range %.10f to %.10f; hand (stata) %.10f to %.10f; hand (sa) %.10f to %.10f",
                                              min(ec$theta), max(ec$theta), min(re_h$theta), max(re_h$theta), min(re_sa_h$theta), max(re_sa_h$theta)))
    }
    if (!is.na(mr$warn)) note(cs("re_conv"), paste("plm", meth), paste("warning:", mr$warn))
  }
  # plm with the unweighted between model for the unit variance
  mrb <- tryv(plm::plm(y ~ x1 + x2 + z + f, pd, model = "random", random.models = c("within", "between")))
  if (is.null(mrb$v)) note(cs("re_sa"), "plm random.models within, between", paste("error:", mrb$err)) else {
    for (cc in c("re_conv", "re_sa")) {
      addbv(cs(cc), pbv(mrb$v)$b, pbv(mrb$v)$V, "plm random.models within, between")
      add(cs(cc), "sigma_u", "", S(cs(cc), "sigma_u"), sqrt(plm::ercomp(mrb$v)$sigma2[["id"]]), "plm random.models within, between")
    }
  }
  sm <- capture.output(summary(plm::plm(y ~ x1 + x2 + z + f, pd, model = "random")))
  note(cs("re_conv"), "plm summary", paste("coefficient table header:", trimws(grep("Estimate", sm, value = TRUE)[1])))
  sw <- capture.output(summary(mw))
  note(cs("fe_conv"), "plm summary", paste("coefficient table header:", trimws(grep("Estimate", sw, value = TRUE)[1]), "| test line:", trimws(grep("F-statistic|Chisq", sw, value = TRUE)[1])))
  # two-way random effects: time dummies as fixed regressors
  re2 <- pl_re(d$y, mkX(d, year = TRUE), id)
  addbv(cs("re2_conv"), re2$b, re2$V$conv, "hand")
  addbv(cs("re2_cl"), re2$b, re2$V$cluster, "hand")
  add(cs("re2_conv"), "sigma_u", "", S(cs("re2_conv"), "sigma_u"), re2$sigma_u, "hand")
  mr2 <- plm::plm(y ~ x1 + x2 + z + f + factor(year), pd, model = "random", random.method = "swar")
  addbv(cs("re2_conv"), pbv(mr2)$b, pbv(mr2)$V, "plm swar")
  # maximum likelihood
  dd <- d; dd$f <- factor(dd$f)
  ml <- nlme::lme(y ~ x1 + x2 + z + f, random = ~ 1 | id, data = dd, method = "ML",
                  control = nlme::lmeControl(tolerance = 1e-12, msTol = 1e-14, niterEM = 100, msMaxIter = 500, maxIter = 500))
  bm <- nlme::fixef(ml); names(bm) <- pmap(names(bm)); Vm <- as.matrix(vcov(ml)); dimnames(Vm) <- list(names(bm), names(bm))
  addbv(cs("re_mle"), bm, Vm, "nlme ML")
  add(cs("re_mle"), "ll", "", S(cs("re_mle"), "ll"), as.numeric(logLik(ml)), "nlme ML")
  vcp <- as.numeric(nlme::VarCorr(ml)[, "StdDev"])
  add(cs("re_mle"), "sigma_u", "", S(cs("re_mle"), "sigma_u"), vcp[1], "nlme ML")
  add(cs("re_mle"), "sigma_e", "", S(cs("re_mle"), "sigma_e"), vcp[2], "nlme ML")
  note(cs("re_mle"), "stata", sprintf("chi2_c (LR of sigma_u = 0) %s; ll_c %s; converged %s", S(cs("re_mle"), "chi2_c"), S(cs("re_mle"), "ll_c"), S(cs("re_mle"), "converged")))
  note(cs("re_mle_cl"), "stata", sprintf("rc %s; vce %s", S(cs("re_mle_cl"), "rc"), Sstr(cs("re_mle_cl"), "vce")))

  # between
  for (w in c(FALSE, TRUE)) {
    be <- pl_be(d$y, Xr, id, wls = w)
    cc <- if (w) "be_wls" else "be"
    addbv(cs(cc), be$b, be$V$conv, "hand")
    for (q in c("r2_w", "r2_b", "r2_o", "rmse")) add(cs(cc), q, "", S(cs(cc), q), be[[q]], "hand")
    add(cs(cc), "F", "", S(cs(cc), "F"), be$F[["F"]], "hand")
  }
  mb <- plm::plm(y ~ x1 + x2 + z + f, pd, model = "between")
  addbv(cs("be"), pbv(mb)$b, pbv(mb)$V, "plm")
  note(cs("be_rob"), "stata", sprintf("rc %s; %s", S(cs("be_rob"), "rc"), Sstr(cs("be_rob"), "last_line")))

  # first differences
  fdd <- pl_fd_data(d, "y", c("x1", "x2", "f2", "f3"), cbind(x1 = d$x1, x2 = d$x2, f2 = d$f2, f3 = d$f3))
  fd <- pl_pool(fdd$y, fdd$X, fdd$id)
  addbv(cs("fd_conv"), fd$b, fd$V$conv, "hand")
  addbv(cs("fd_cl"), fd$b, fd$V$cluster, "hand")
  add(cs("fd_conv"), "N", "", S(cs("fd_conv"), "N"), fd$N, "hand")
  add(cs("fd_cl"), "r2", "", S(cs("fd_cl"), "r2"), fd$r2, "hand")
  # the year dummies in levels, the base the first year with a difference (Stata's base is the lowest level in the sample)
  fyrs <- sort(unique(d$year[fdd$keep]))
  fdd2 <- pl_fd_data(d, "y", c("x1", "x2", "f2", "f3"), cbind(x1 = d$x1, x2 = d$x2, f2 = d$f2, f3 = d$f3, fac(d$year, "year", c(min(d$year), fyrs))),
                     lcols = paste0(fyrs[-1], ".year"))
  fd2 <- pl_pool(fdd2$y, fdd2$X, fdd2$id)
  addbv(cs("fd2_cl"), fd2$b, fd2$V$cluster, "hand")
  note(cs("fd2_cl"), "stata", paste("dropped:", paste(Sbv(cs("fd2_cl"))$dropped, collapse = " "), "| hand omitted:", paste(fd2$omitted, collapse = " ")))
  note(cs("fd_fv"), "stata", sprintf("rc %s; terms: %s", S(cs("fd_fv"), "rc"), paste(names(Sbv(cs("fd_fv"))$b), collapse = " ")))
  mfd <- plm::plm(y ~ x1 + x2 + f2 + f3, pd, model = "fd")
  note(cs("fd_conv"), "plm", sprintf("plm fd uses %d differences; Stata's D. %s; hand (adjacent periods only) %d", nobs(mfd), S(cs("fd_conv"), "N"), fd$N))
  addbv(cs("fd_conv"), pbv(mfd, fd = TRUE)$b, pbv(mfd, fd = TRUE)$V, "plm fd")
  # plm fd on the rows Stata keeps: drop the rows that follow a gap by making each run its own unit
  run <- cumsum(c(TRUE, d$id[-1] != d$id[-nrow(d)] | diff(d$year) != 1))
  dr <- d; dr$id <- run
  mfdr <- plm::plm(y ~ x1 + x2 + f2 + f3, pdat(dr), model = "fd")
  addbv(cs("fd_conv"), pbv(mfdr, fd = TRUE)$b, pbv(mfdr, fd = TRUE)$V, "plm fd, runs as units")
  addbv(cs("fd_cl"), pbv(mfdr, fd = TRUE)$b, NULL, "plm fd, runs as units")

  # correlated random effects: unit means of every covariate over the sample
  for (spec in c("cre", "cre2", "cre_sector")) {
    Xc <- switch(spec, cre = mkX(d), cre2 = mkX(d, year = TRUE), cre_sector = mkX(d, z = FALSE, sector = TRUE))
    vcols <- setdiff(colnames(Xc), "_cons")
    M <- pl_means(Xc[, vcols, drop = FALSE], id); colnames(M) <- paste0("mean:", vcols)
    XC <- cbind(Xc[, vcols, drop = FALSE], `_cons` = 1, M)
    for (meth in c("stata", "sa")) {
      cr <- pl_re(d$y, XC, id, method = meth)
      cc <- switch(spec, cre = if (meth == "stata") "cre_conv" else "cre_sa", cre2 = if (meth == "stata") "cre2_conv" else NA, cre_sector = if (meth == "stata") "cre_sector" else NA)
      if (is.na(cc)) next
      addbv(cs(cc), cr$b, cr$V$conv, "hand")
      mn <- grep("^mean:", names(cr$b), value = TRUE)
      wt <- pl_wald(cr$b, cr$V$conv, mn)
      add(cs(cc), "chi2_mundlak", "", S(cs(cc), "chi2_mundlak"), wt[["chi2"]], "hand")
      add(cs(cc), "df_mundlak", "", S(cs(cc), "df_mundlak"), wt[["df"]], "hand")
      add(cs(cc), "sigma_u", "", S(cs(cc), "sigma_u"), cr$sigma_u, "hand")
      note(cs(cc), "stata", paste("dropped:", paste(Sbv(cs(cc))$dropped, collapse = " "), "| hand omitted:", paste(cr$omitted, collapse = " "), "| msgs:", Smsgs(cs(cc))))
      ccl <- switch(spec, cre = if (meth == "stata") "cre_cl" else "cre_sa_cl", cre2 = "cre2_cl", cre_sector = NA)
      if (!is.na(ccl)) {
        addbv(cs(ccl), cr$b, cr$V$cluster, "hand")
        wc <- pl_wald(cr$b, cr$V$cluster, mn)
        add(cs(ccl), "chi2_mundlak", "", S(cs(ccl), "chi2_mundlak"), wc[["chi2"]], "hand")
      }
      if (spec == "cre" && meth == "stata") { cre_h <- cr; mund_conv <- wt; mund_cl <- pl_wald(cr$b, cr$V$cluster, mn) }
      if (spec == "cre" && meth == "sa") mund_sa <- wt
      # the Mundlak slopes against the within estimates
      fecmp <- if (spec == "cre2") fe2 else if (spec == "cre_sector") fs else fe
      sl <- intersect(names(fecmp$b), setdiff(names(cr$b), "_cons"))
      note(cs(cc), "hand", sprintf("max |b_CRE - b_FE| over %s: %.3e (FE SE of x1 conv %.6f cluster %.6f; CRE conv %.6f cluster %.6f)",
                                   paste(sl, collapse = " "), max(abs(cr$b[sl] - fecmp$b[sl])), sqrt(fecmp$V$conv["x1", "x1"]),
                                   sqrt(fecmp$V$cluster["x1", "x1"]), sqrt(cr$V$conv["x1", "x1"]), sqrt(cr$V$cluster["x1", "x1"])))
      sc <- Sbv(cs(cc)); sf <- Sbv(cs(switch(spec, cre2 = "fe2_conv", cre_sector = "fe_sector", "fe_conv")))
      sl2 <- intersect(names(sc$b), setdiff(names(sf$b), "_cons"))
      note(cs(cc), "stata", sprintf("max |b_cre - b_fe| in Stata over %s: %.3e", paste(sl2, collapse = " "), max(abs(sc$b[sl2] - sf$b[sl2]))))
      if (meth == "stata") {
        pols <- pl_pool(d$y, XC, id)
        note(cs(cc), "hand", sprintf("pooled OLS on the Mundlak equation: max |b - b_FE| %.3e", max(abs(pols$b[sl] - fecmp$b[sl]))))
      }
    }
  }
  # estat mundlak after re, fe and cre (conventional and cluster)
  # after fe the covariates are fe's own (no z): estat mundlak refits cre on them
  Xn <- mkX(d, z = FALSE); vn <- setdiff(colnames(Xn), "_cons")
  Mn <- pl_means(Xn[, vn], id); colnames(Mn) <- paste0("mean:", vn)
  crn <- pl_re(d$y, cbind(Xn[, vn], `_cons` = 1, Mn), id)
  mnn <- grep("^mean:", names(crn$b), value = TRUE)
  mund_fe_conv <- pl_wald(crn$b, crn$V$conv, mnn); mund_fe_cl <- pl_wald(crn$b, crn$V$cluster, mnn)
  for (cc in c("mund_re", "mund_fe", "mund_cre")) {
    mc <- if (cc == "mund_fe") mund_fe_conv else mund_conv
    add(cs(cc), "chi2_mundlak", "", S(cs(cc), "r_chi2_mundlak"), mc[["chi2"]], "hand (conventional)")
    add(cs(cc), "df_mundlak", "", S(cs(cc), "r_df_mundlak"), mc[["df"]], "hand (conventional)")
    add(cs(cc), "p_mundlak", "", S(cs(cc), "r_p_mundlak"), mc[["p"]], "hand (conventional)", "p")
  }
  add(cs("mund_resa"), "chi2_mundlak", "", S(cs("mund_resa"), "r_chi2_mundlak"), mund_sa[["chi2"]], "hand (sa, conventional)")
  for (cc in c("mund_recl", "mund_fecl", "mund_crecl")) {
    sv <- S(cs(cc), "r_chi2_mundlak")
    mcl <- if (cc == "mund_fecl") mund_fe_cl else mund_cl
    mcv <- if (cc == "mund_fecl") mund_fe_conv else mund_conv
    add(cs(cc), "chi2_mundlak", "", sv, mcl[["chi2"]], "hand (cluster)")
    note(cs(cc), "stata", sprintf("chi2 %.10f; hand on the same covariates: conventional %.10f, cluster %.10f; N_clust %s", sv, mcv[["chi2"]], mcl[["chi2"]], S(cs(cc), "r_N_clust")))
  }
  # plm's auxiliary-regression Hausman by hand (phtest.formula, method aux,
  # read in plm 2.6-7's source): theta of the RE model without the means
  # (plm swar), y and the covariates quasi-demeaned, an intercept of 1 (not
  # 1 - theta), and the within-demeaned time-varying columns. plm tests the
  # coefficients at positions (k + 2):(2k + 1), k the number of within
  # columns: the right ones only when no covariate is time-invariant ("plm's
  # indices"); "the right coefficients" are the within columns'
  rsw <- pl_re(d$y, Xr, id, method = if (D == "b") "stata" else "swar_w")
  ths <- rsw$theta[match(id, unique(id))]
  tv <- c("x1", "x2", "2.f", "3.f")
  Xv <- Xr[, colnames(Xr) != "_cons"]
  ZA <- cbind(`_one` = 1, Xv - ths * pl_means(Xv, id), Xr[, tv] - pl_means(Xr[, tv], id))
  colnames(ZA)[(ncol(Xv) + 2):ncol(ZA)] <- paste0("w:", tv)
  fa <- pl_ols(d$y - ths * ave(d$y, id), ZA)
  nA <- length(fa$e); kA <- length(fa$b)
  Va <- sum(fa$e^2) / (nA - kA) * fa$XtXi
  Vh0 <- pl_sandwich(fa$X, fa$e, id, fa$XtXi, 1)
  Vss <- pl_sandwich(fa$X, fa$e, id, fa$XtXi, fe$G / (fe$G - 1) * (nA - 1) / (nA - kA))
  bug_idx <- names(fa$b)[(length(tv) + 2):(2 * length(tv) + 1)]
  aux <- sapply(list(conv = Va, HC0 = Vh0, sss = Vss), function(V) pl_wald(fa$b, V, bug_idx)[["chi2"]])
  aux_right <- sapply(list(conv = Va, HC0 = Vh0, sss = Vss), function(V) pl_wald(fa$b, V, paste0("w:", tv))[["chi2"]])
  add(cs("mund_cre"), "chi2_mundlak", "", S(cs("mund_cre"), "r_chi2_mundlak"), aux_right[["conv"]], "hand auxiliary regression, the right coefficients")
  add(cs("mund_crecl"), "chi2_mundlak", "", S(cs("mund_crecl"), "r_chi2_mundlak"), aux_right[["sss"]], "hand auxiliary regression, the right coefficients, CR1")
  note(cs("plm_aux"), "hand", sprintf("plm's indices test %s; the right coefficients give conv %.10f, HC0 %.10f, CR1 %.10f",
                                      paste(bug_idx, collapse = " "), aux_right[["conv"]], aux_right[["HC0"]], aux_right[["sss"]]))
  note(cs("mund_fepw"), "stata", sprintf("rc %s; %s", S(cs("mund_fepw"), "rc"), Sstr(cs("mund_fepw"), "last_line")))
  # the fully robust Hausman: plm's auxiliary regression
  for (ty in c("HC0", "sss")) {
    ph <- tryv(plm::phtest(y ~ x1 + x2 + z + f, data = pd, method = "aux",
                           vcov = function(x) plm::vcovHC(x, method = "arellano", type = ty, cluster = "group")))
    if (is.null(ph$v)) note(cs("mund_crecl"), paste("plm phtest aux", ty), paste("error:", ph$err))
    else {
      note(cs("mund_crecl"), paste("plm phtest aux", ty), sprintf("statistic %.10f df %s; Stata's estat mundlak (cluster) %.10f", unname(ph$v$statistic), ph$v$parameter, S(cs("mund_crecl"), "r_chi2_mundlak")))
      add(cs("plm_aux"), "chi2", ty, unname(ph$v$statistic), aux[[ty]], "hand auxiliary regression vs plm phtest aux")
    }
  }
  pha <- plm::phtest(y ~ x1 + x2 + z + f, data = pd, method = "aux")
  note(cs("mund_cre"), "plm phtest aux conventional", sprintf("statistic %.10f; Stata's estat mundlak %.10f", unname(pha$statistic), S(cs("mund_cre"), "r_chi2_mundlak")))
  add(cs("plm_aux"), "chi2", "conv", unname(pha$statistic), aux[["conv"]], "hand auxiliary regression vs plm phtest aux")

  # Hausman
  for (v in c("plain", "sigmamore", "sigmaless")) {
    h <- pl_hausman(fe$b, fe$V$conv, re_h$b, re_h$V$conv, fe$sigma_e, re_h$rmse, v)
    cc <- c(plain = "haus", sigmamore = "haus_more", sigmaless = "haus_less")[[v]]
    add(cs(cc), "chi2", "", S(cs(cc), "r_chi2"), h[["chi2"]], "hand")
    add(cs(cc), "df", "", S(cs(cc), "r_df"), h[["df"]], "hand")
    add(cs(cc), "p", "", S(cs(cc), "r_p"), h[["p"]], "hand", "p")
  }
  h <- pl_hausman(fe$b, fe$V$conv, re_sa_h$b, re_sa_h$V$conv)
  add(cs("haus_sa"), "chi2", "", S(cs("haus_sa"), "r_chi2"), h[["chi2"]], "hand")
  re2h <- pl_re(d$y, mkX(d, year = TRUE), id)
  h <- pl_hausman(fe2$b, fe2$V$conv, re2h$b, re2h$V$conv)
  add(cs("haus2"), "chi2", "", S(cs("haus2"), "r_chi2"), h[["chi2"]], "hand")
  add(cs("haus2"), "df", "", S(cs("haus2"), "r_df"), h[["df"]], "hand")
  h <- pl_hausman(fe2$b, fe2$V$conv, re2h$b, re2h$V$conv, fe2$sigma_e, re2h$rmse, "sigmamore")
  add(cs("haus2_more"), "chi2", "", S(cs("haus2_more"), "r_chi2"), h[["chi2"]], "hand")
  mrs <- plm::plm(y ~ x1 + x2 + z + f, pd, model = "random", random.method = "swar")
  ph <- plm::phtest(mw, mrs)
  add(cs("haus"), "chi2", "", S(cs("haus"), "r_chi2"), unname(ph$statistic), "plm phtest (swar)")
  note(cs("haus"), "plm phtest", sprintf("statistic %.10f df %s; the random model's method swar", unname(ph$statistic), ph$parameter))
  for (cc in c("haus_cl", "haus_cl_force")) note(cs(cc), "stata", sprintf("rc %s; chi2 %s; %s; msgs %s", S(cs(cc), "rc"), S(cs(cc), "r_chi2"), Sstr(cs(cc), "last_line"), Smsgs(cs(cc))))

  # Breusch-Pagan
  bp <- pl_bp(po$e, id)
  for (cc in c("xttest0", "xttest0_sa")) {
    add(cs(cc), "lm", "", S(cs(cc), "r_lm"), bp[["lm"]], "hand")
    add(cs(cc), "p", "", S(cs(cc), "r_p"), bp[["p_chibar"]], "hand", "p")
  }
  for (ty in c("bp", "honda", "kw", "ghm")) {
    pt <- tryv(plm::plmtest(mp, type = ty))
    note(cs("xttest0"), paste("plm plmtest", ty), if (is.null(pt$v)) paste("error:", pt$err) else
      sprintf("statistic %.10f p %.10g; hand LM %.10f (chi2 p %.10g, chibar p %.10g), Honda %.10f", unname(pt$v$statistic), pt$v$p.value,
              bp[["lm"]], bp[["p_chi2"]], bp[["p_chibar"]], bp[["honda"]]))
  }
  pt <- plm::plmtest(mp, type = "bp")
  add(cs("xttest0"), "lm", "", S(cs("xttest0"), "r_lm"), unname(pt$statistic), "plm plmtest bp")

  # weights
  fpw <- pl_fe(d$y, Xf, id, w = d$w)
  addbv(cs("fe_pw"), fpw$b, fpw$V$cluster, "hand")
  ppw <- pl_pool(d$y, X, id, w = d$w)
  addbv(cs("pool_pw"), ppw$b, ppw$V$cluster, "hand")
  wfd <- d$w[fdd$keep]
  fdw <- pl_pool(fdd$y, fdd$X, fdd$id, w = wfd)
  addbv(cs("fd_pw"), fdw$b, fdw$V$cluster, "hand")
  for (cc in c("fe_pw", "fe_pwv", "fe_aw", "fe_fw", "re_pw", "be_pw", "cre_pw", "pool_pw", "fd_pw", "fe_clnn", "re_clnn", "fe_clnn_nonest", "re_clnn_nonest"))
    note(cs(cc), "stata", sprintf("rc %s; vce %s; vcetype %s; wtype %s; N_clust %s; last %s; msgs %s", S(cs(cc), "rc"), Sstr(cs(cc), "vce"), Sstr(cs(cc), "vcetype"),
                                  Sstr(cs(cc), "wtype"), S(cs(cc), "N_clust"), Sstr(cs(cc), "last_line"), Smsgs(cs(cc))))
  d$cl2 <- (d$id + d$year) %% 7
  fen <- pl_fe(d$y, Xf, id, cl = d$cl2)
  addbv(cs("fe_clnn_nonest"), fen$b, fen$V$cluster, "hand (N-k-1)")
  note(cs("fe_clnn_nonest"), "hand", sprintf("Stata V[x1,x1] / hand (N-1)/(N-k-1): %.12f; / hand (N-1)/(N-n-k): %.12f; G %d",
                                             Sbv(cs("fe_clnn_nonest"))$V["x1", "x1"] / fen$V$cluster["x1", "x1"],
                                             Sbv(cs("fe_clnn_nonest"))$V["x1", "x1"] / fen$V$cluster_alt["x1", "x1"], fen$G))
  ren <- pl_re(d$y, Xr, id, cl = d$cl2)
  addbv(cs("re_clnn_nonest"), ren$b, ren$V$cluster, "hand")
  # singleton units
  Ti <- table(d$id)
  note(cs("fe_conv"), "data", sprintf("units %d, singletons %d; Stata N_g %s, g_min %s, df_r %s; hand df_r %d", length(Ti), sum(Ti == 1),
                                      S(cs("fe_conv"), "N_g"), S(cs("fe_conv"), "g_min"), S(cs("fe_conv"), "df_r"), fe$df_r))
}

# ---------------------------------------------------------------- part b
# duplicates
d <- rd("pdup")
for (cc in c("dup_xtset", "dup_xtset_id", "dup_fe", "dup_re", "dup_fd"))
  note(cc, "stata", sprintf("rc %s; N %s; last %s; msgs %s", S(cc, "rc"), S(cc, "N"), Sstr(cc, "last_line"), Smsgs(cc)))
pdd <- tryv(pdat(d)); note("dup_xtset", "plm pdata.frame", if (is.null(pdd$v)) paste("error:", pdd$err) else paste("warning:", pdd$warn))
mdd <- tryv(plm::plm(y ~ x1 + x2, pdd$v, model = "within")); note("dup_fe", "plm within", if (is.null(mdd$v)) paste("error:", mdd$err) else sprintf("fit, n %d; warning %s", nobs(mdd$v), mdd$warn))
fdup <- pl_fe(d$y, cbind(x1 = d$x1, x2 = d$x2, fac(d$f, "f", 1:3)), d$id)
addbv("dup_fe", fdup$b, fdup$V$conv, "hand (id only)")

# a negative unit variance
d <- rd("pneg"); pd <- pdat(d)
X <- cbind(x1 = d$x1, x2 = d$x2, `_cons` = 1)
rn <- pl_re(d$y, X, d$id)
addbv("neg_re", rn$b, rn$V$conv, "hand")
pn <- pl_pool(d$y, X, d$id)
note("neg_re", "hand", sprintf("s_u^2 before truncation %.6g; sigma_u %g; theta %g; max |b_RE - b_pooled| %.3e", rn$su2_raw, rn$sigma_u, rn$theta[1], max(abs(rn$b - pn$b))))
note("neg_re", "stata", sprintf("sigma_u %s, theta %s, rho %s; msgs %s", S("neg_re", "sigma_u"), S("neg_re", "theta"), S("neg_re", "rho"), Smsgs("neg_re")))
note("neg_xttest0", "stata", sprintf("lm %s p %s", S("neg_xttest0", "r_lm"), S("neg_xttest0", "r_p")))
note("neg_xttest0", "hand", paste(sprintf("%s %.6g", names(pl_bp(pn$e, d$id)), pl_bp(pn$e, d$id)), collapse = "; "))
fn <- pl_fe(d$y, cbind(x1 = d$x1, x2 = d$x2), d$id)
hn <- pl_hausman(fn$b, fn$V$conv, rn$b, rn$V$conv)
add("neg_haus", "chi2", "", S("neg_haus", "r_chi2"), hn[["chi2"]], "hand")
note("neg_haus", "stata", sprintf("chi2 %s df %s rc %s; msgs %s", S("neg_haus", "r_chi2"), S("neg_haus", "r_df"), S("neg_haus", "rc"), Smsgs("neg_haus")))
for (cc in c("neg_re_sa", "neg_mle", "neg_cre", "neg_mund", "neg_be"))
  note(cc, "stata", sprintf("rc %s; sigma_u %s; chi2_mundlak %s; ll %s; msgs %s", S(cc, "rc"), S(cc, "sigma_u"), S(cc, if (cc == "neg_mund") "r_chi2_mundlak" else "chi2_mundlak"), S(cc, "ll"), Smsgs(cc)))
for (meth in c("swar", "amemiya", "walhus", "nerlove")) {
  mr <- tryv(plm::plm(y ~ x1 + x2, pd, model = "random", random.method = meth))
  note("neg_re", paste("plm", meth), if (is.null(mr$v)) paste("error:", mr$err) else
    sprintf("fit; sigma2 id %.6g idios %.6g; warning %s", plm::ercomp(mr$v)$sigma2[["id"]], plm::ercomp(mr$v)$sigma2[["idios"]], mr$warn))
}
mln <- tryv(nlme::lme(y ~ x1 + x2, random = ~ 1 | id, data = d, method = "ML"))
note("neg_mle", "nlme ML", if (is.null(mln$v)) paste("error:", mln$err) else sprintf("sigma_u %.6g, ll %.10f", as.numeric(nlme::VarCorr(mln$v)[1, "StdDev"]), as.numeric(logLik(mln$v))))

# a negative Hausman statistic
d <- rd("phaus"); pd <- pdat(d)
X <- cbind(x1 = d$x1, x2 = d$x2)
fh <- pl_fe(d$y, X, d$id); rh <- pl_re(d$y, cbind(X, `_cons` = 1), d$id)
addbv("hneg_fe", fh$b, fh$V$conv, "hand"); addbv("hneg_re", rh$b, rh$V$conv, "hand")
for (v in c("plain", "sigmamore", "sigmaless")) {
  h <- pl_hausman(fh$b, fh$V$conv, rh$b, rh$V$conv, fh$sigma_e, rh$rmse, v)
  cc <- c(plain = "hneg_haus", sigmamore = "hneg_haus_more", sigmaless = "hneg_haus_less")[[v]]
  add(cc, "chi2", "", S(cc, "r_chi2"), h[["chi2"]], "hand")
  note(cc, "hand", sprintf("chi2 %.6f df %d; smallest eigenvalue of V_FE - V_RE %.4g", h[["chi2"]], h[["df"]], h[["min_eig"]]))
  note(cc, "stata", sprintf("chi2 %s df %s p %s; msgs %s", S(cc, "r_chi2"), S(cc, "r_df"), S(cc, "r_p"), Smsgs(cc)))
}
note("hneg_re", "hand", sprintf("sigma_u %.6g (s_u^2 before truncation %.6g), theta %.6g", rh$sigma_u, rh$su2_raw, rh$theta[1]))
ph <- plm::phtest(plm::plm(y ~ x1 + x2, pd, model = "within"), plm::plm(y ~ x1 + x2, pd, model = "random"))
note("hneg_haus", "plm phtest", sprintf("statistic %.6f p %.6g", unname(ph$statistic), ph$p.value))
for (cc in c("hneg_mund", "hneg_cre_cl")) note(cc, "stata", sprintf("chi2_mundlak %s %s", S(cc, "r_chi2_mundlak"), S(cc, "chi2_mundlak")))
M <- pl_means(X, d$id); colnames(M) <- paste0("mean:", colnames(X))
ch <- pl_re(d$y, cbind(X, `_cons` = 1, M), d$id)
add("hneg_mund", "chi2_mundlak", "", S("hneg_mund", "r_chi2_mundlak"), pl_wald(ch$b, ch$V$conv, colnames(M))[["chi2"]], "hand")
add("hneg_cre_cl", "chi2_mundlak", "", S("hneg_cre_cl", "chi2_mundlak"), pl_wald(ch$b, ch$V$cluster, colnames(M))[["chi2"]], "hand")

# a unit whose covariates never change
d <- rd("pconst")
fc <- pl_fe(d$y, mkX(d, z = FALSE, cons = FALSE), d$id)
addbv("const_fe", fc$b, fc$V$conv, "hand")
for (cc in c("const_fe", "const_re", "const_cre", "const_fd")) note(cc, "stata", sprintf("rc %s; N %s; N_g %s; msgs %s", S(cc, "rc"), S(cc, "N"), S(cc, "N_g"), Smsgs(cc)))

# time spaced by 2; one unit; a covariate fixed in some units only
for (cc in c("delta2_xtset", "delta2_fd", "delta2_xtset2", "delta2_fd2", "tinv_fe", "tinv_cre", "one_fe", "one_re", "two_re", "none_cre", "part_fe"))
  note(cc, "stata", sprintf("rc %s; N %s; N_g %s; sigma_u %s; r_tdelta %s; last %s; msgs %s", S(cc, "rc"), S(cc, "N"), S(cc, "N_g"), S(cc, "sigma_u"),
                            S(cc, "r_tdelta"), Sstr(cc, "last_line"), Smsgs(cc)))
d <- rd("pb"); d$year <- 2001 + 2 * (d$year - 2001)
m2 <- tryv(plm::plm(y ~ x1 + x2 + f2 + f3, pdat(d), model = "fd"))
note("delta2_fd", "plm fd", if (is.null(m2$v)) paste("error:", m2$err) else sprintf("plm fd uses %d differences (Stata without delta(2): %s; with: %s)", nobs(m2$v), S("delta2_fd", "N"), S("delta2_fd2", "N")))

# ---------------------------------------------------------------- write
cmpd <- do.call(rbind, cmp); behd <- do.call(rbind, beh)
write.csv(cmpd, file.path(out, "p0_r_compare.csv"), row.names = FALSE)
write.csv(behd, file.path(out, "p0_r_behavior.csv"), row.names = FALSE)
cat("comparisons:", nrow(cmpd), " pass:", sum(cmpd$pass, na.rm = TRUE), " fail:", sum(!cmpd$pass, na.rm = TRUE), " NA:", sum(is.na(cmpd$pass)), "\n")
agg <- aggregate(cbind(n = 1, fail = !cmpd$pass, maxdiff = cmpd$diff) ~ case + source, data = transform(cmpd, pass = ifelse(is.na(pass), FALSE, pass)),
                 FUN = function(v) if (is.logical(v)) sum(v) else max(v), na.action = na.pass)
print(agg[agg$fail > 0, ], row.names = FALSE)
cat("seconds", round(as.numeric(difftime(Sys.time(), t_start, units = "secs")), 1), "\n")
validation_lib_check("p0_r_panel.R")
