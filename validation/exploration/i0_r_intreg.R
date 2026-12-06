# i0_r_intreg.R (exploration, Phase I0)
#
# R's side of the interval-regression exploration (TOBIT_SPEC.md, Section 6,
# "I0 result"), run after i0_r_data.R and i0_stata_intreg.do, from the
# repository root, with I0_OUT set as for them:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/i0_r_intreg.R
# Nothing it writes is a reference; it writes only to I0_OUT.
#
# For every Stata fit of parts a and b (the bands of sim_tobit and the mixed
# data; model-based, robust, clustered, weighted and weighted clustered), the
# same fit by
#   pkg      the package's engine as it stands (i0_pkg_fit(): limreg_start(),
#            limreg_newton(), limreg_fit()'s variances), on rows built from
#            the two bounds (limreg_fit() has no interval model yet)
#   ref      the R reference (validation/limreg_r_lib.R: lim_fit(), lim_vcov())
#   survreg  survival::survreg(Surv(lo, hi, type = "interval2"),
#            dist = "gaussian") at its defaults, with robust = TRUE and
#            cluster = (reported, as in T0); and, on the band fit, its dfbeta
#            residuals by row kind against the reference's S H^-1
# compared with Stata under the decision rule (CONVENTIONS 7): b, ln sigma,
# V (diagonal relative; off-diagonal on the correlation scale), ll, ll_0
# (the intercept-only model, sigma estimated again) and the model test (LR
# under model-based SEs without weights, Wald otherwise).
# Part c: every existence and edge case, by the proposed rule (i0_rule()),
# the package as it stands (its step 0 limreg_no_uncensored(), its program
# limreg_existence(), its Newton), the independent verdict (i0_indep()),
# survreg and Stata.
# Part d: the marginal effects after the band fit at fixed limits (0, 15),
# by the package's limreg_margins(), against Stata's margins; with the band
# variables as limits, Stata's MEMs against those at row 1's limits and at
# each row's own; Stata's row-level predictions with missing limits.
# Part e: the teaching comparison: interval regression on the bands, OLS on
# the band midpoints (0 and 15 for the open bands), Tobit and OLS on
# contrib_pct.
#
# Reads   <I0_OUT>/i0_stata_results.dta, i0_stata_pred.dta, i0_mixed.dta,
#         i0_edge.dta; validation/data/sim_tobit.dta
# Writes  <I0_OUT>/i0_r_compare.csv    one row per compared value
#         <I0_OUT>/i0_r_behavior.csv   one row per case and tool
#         <I0_OUT>/i0_r_margins.csv    the margins comparisons
#         <I0_OUT>/i0_r_teaching.csv   the teaching comparison
# Validation-only dependencies: haven, pkgload, lpSolve (validation library);
# survival (R's own).

source("validation/r_validation_lib.R")
validation_lib_use("i0_r_intreg.R", c("haven", "pkgload", "lpSolve"))
suppressMessages(pkgload::load_all(".", quiet = TRUE))
source("validation/limreg_r_lib.R")
source("validation/exploration/i0_lib.R")

out <- Sys.getenv("I0_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
st <- as.data.frame(haven::read_dta(file.path(out, "i0_stata_results.dta")))
sval <- function(cs, q) { v <- st$value[st$case == cs & st$quantity == q & st$term == ""]; if (length(v)) v[1] else NA_real_ }
sstr <- function(cs, q) { v <- st$strvalue[st$case == cs & st$quantity == q & st$term == ""]; if (length(v)) v[1] else NA_character_ }

# Stata's term names to the X columns used here
stata_key <- function(t) {
  t <- sub("^(model|lnsigma|[^:]*):", "", t)
  t <- ifelse(t == "_cons", "intercept", t)
  t
}
rel <- function(a, b) ifelse(abs(b) < 1e-6, abs(a - b), abs(a - b) / abs(b))
pass_rule <- function(a, b, q) {
  d <- abs(a - b)
  if (q %in% c("p")) return(ifelse(abs(b) < 1e-6, d <= 1e-10, d / abs(b) <= 1e-6))
  ifelse(abs(b) < 1e-6, d <= 1e-8, d / abs(b) <= 1e-6)
}

design <- function(d, covs, fac = NULL, nlev = 3) {
  X <- cbind(intercept = rep(1, nrow(d)))
  for (v in covs) X <- cbind(X, d[[v]])
  colnames(X) <- c("intercept", covs)
  if (!is.null(fac)) for (l in 2:nlev) { X <- cbind(X, as.numeric(d[[fac]] == l)); colnames(X)[ncol(X)] <- paste0(l, ".", fac) }
  X
}
pkg_names <- function(X) {
  nm <- colnames(X)
  ifelse(nm == "intercept", "intercept", ifelse(grepl("^[0-9]+\\.", nm), paste0("fac:2:f1:", sub("\\..*", "", nm)), paste0("cov:", nm)))
}

cmp <- list()
addc <- function(...) cmp[[length(cmp) + 1]] <<- data.frame(..., stringsAsFactors = FALSE)

compare_fit <- function(cs, d, lo, hi, covs, fac, se, wvar = NULL, cl = NULL) {
  X <- design(d, covs, fac)
  w <- if (is.null(wvar)) rep(1, nrow(d)) else d[[wvar]]
  rows <- i0_rows(d[[lo]], d[[hi]], w)
  keys <- c(colnames(X), "lnsigma")
  # pkg
  Xp <- X; colnames(Xp) <- pkg_names(X)
  pf <- i0_pkg_fit(Xp, rows)
  Vp <- i0_pkg_vcov(pf, se, if (se == "cluster") d[[cl]])
  th_p <- setNames(pf$theta, keys); dimnames(Vp) <- list(keys, keys)
  # ref
  rf <- lim_fit(X, rows)
  Vr <- lim_vcov(rf, se, if (se == "cluster") d[[cl]])
  th_r <- setNames(rf$th, keys); dimnames(Vr) <- list(keys, keys)
  # intercept-only (ll_0)
  X0 <- X[, 1, drop = FALSE]; colnames(X0) <- "intercept"
  ll0_p <- i0_pkg_fit(X0, rows)$ll
  # the model test
  slopes <- setdiff(colnames(X), "intercept")
  oim_unw <- se == "oim" && is.null(wvar)
  wald <- function(th, V) { b <- th[slopes]; drop(t(b) %*% solve(V[slopes, slopes], b)) }
  chi2_p <- if (oim_unw) 2 * (pf$ll - ll0_p) else wald(th_p, Vp)
  # Stata
  sb <- st[st$case == cs & st$quantity == "b", ]
  sb$key <- stata_key(sb$term)
  sb <- sb[!grepl("^1b\\.", sb$key), ]
  sV <- st[st$case == cs & st$quantity == "V", ]
  parts <- do.call(rbind, strsplit(sV$term, "|", fixed = TRUE))
  sV$k1 <- stata_key(parts[, 1]); sV$k2 <- stata_key(parts[, 2])
  sV$k1[sV$k1 == "intercept" & grepl("^lnsigma:", parts[, 1])] <- "lnsigma"
  sV$k2[sV$k2 == "intercept" & grepl("^lnsigma:", parts[, 2])] <- "lnsigma"
  sb$key[sb$key == "intercept" & grepl("^lnsigma:", sb$term)] <- "lnsigma"
  sV <- sV[!grepl("^1b\\.", sV$k1) & !grepl("^1b\\.", sV$k2), ]
  for (i in seq_len(nrow(sb))) {
    k <- sb$key[i]
    addc(case = cs, quantity = "b", term = k, stata = sb$value[i], pkg = th_p[[k]], ref = th_r[[k]],
         rel_pkg = rel(th_p[[k]], sb$value[i]), rel_ref = rel(th_r[[k]], sb$value[i]),
         pass_pkg = pass_rule(th_p[[k]], sb$value[i], "b"), pass_ref = pass_rule(th_r[[k]], sb$value[i], "b"))
  }
  for (i in seq_len(nrow(sV))) {
    a <- sV$k1[i]; b <- sV$k2[i]
    if (a == b) {
      addc(case = cs, quantity = "V", term = paste(a, b, sep = "|"), stata = sV$value[i], pkg = Vp[a, b], ref = Vr[a, b],
           rel_pkg = rel(Vp[a, b], sV$value[i]), rel_ref = rel(Vr[a, b], sV$value[i]),
           pass_pkg = pass_rule(Vp[a, b], sV$value[i], "V"), pass_ref = pass_rule(Vr[a, b], sV$value[i], "V"))
    } else {
      cp <- abs(Vp[a, b] - sV$value[i]) / sqrt(Vr[a, a] * Vr[b, b])
      cr <- abs(Vr[a, b] - sV$value[i]) / sqrt(Vr[a, a] * Vr[b, b])
      addc(case = cs, quantity = "V_corr", term = paste(a, b, sep = "|"), stata = sV$value[i], pkg = Vp[a, b], ref = Vr[a, b],
           rel_pkg = cp, rel_ref = cr, pass_pkg = cp <= 1e-6, pass_ref = cr <= 1e-6)
    }
  }
  for (q in c("ll", "ll_0", "chi2")) {
    sv <- sval(cs, q)
    pv <- switch(q, ll = pf$ll, ll_0 = ll0_p, chi2 = chi2_p)
    rv <- switch(q, ll = rf$ll, ll_0 = NA_real_, chi2 = NA_real_)
    if (q == "ll_0" && !oim_unw && !is.null(wvar)) pv <- i0_pkg_fit(X0, rows)$ll
    addc(case = cs, quantity = q, term = "", stata = sv, pkg = pv, ref = rv, rel_pkg = rel(pv, sv), rel_ref = rel(rv, sv),
         pass_pkg = pass_rule(pv, sv, q), pass_ref = if (is.na(rv)) NA else pass_rule(rv, sv, q))
  }
  addc(case = cs, quantity = "chi2type", term = sstr(cs, "chi2type"), stata = NA, pkg = NA, ref = NA, rel_pkg = NA,
       rel_ref = NA, pass_pkg = (sstr(cs, "chi2type") == "LR") == oim_unw, pass_ref = NA)
  # survreg, reported
  lo_s <- ifelse(is.finite(rows$l), rows$l, NA); hi_s <- ifelse(is.finite(rows$u), rows$u, NA)
  Xs <- X[, -1, drop = FALSE]
  sv_fit <- if (se == "cluster") {
    cc <- d[[cl]]
    survival::survreg(survival::Surv(lo_s, hi_s, type = "interval2") ~ Xs + cluster(cc), weights = w, dist = "gaussian")
  } else survival::survreg(survival::Surv(lo_s, hi_s, type = "interval2") ~ Xs, weights = w, dist = "gaussian",
                           robust = se == "robust")
  vs <- vcov(sv_fit)
  mult <- switch(se, oim = 1, robust = nrow(d) / (nrow(d) - 1), cluster = { G <- length(unique(d[[cl]])); G / (G - 1) })
  sk <- c(colnames(X), "lnsigma")
  th_s <- setNames(c(coef(sv_fit), log(sv_fit$scale)), sk)
  dv_s <- setNames(diag(vs), sk)
  for (k in sk) {
    addc(case = cs, quantity = "survreg_b", term = k, stata = sb$value[sb$key == k], pkg = th_s[[k]], ref = NA,
         rel_pkg = rel(th_s[[k]], sb$value[sb$key == k]), rel_ref = NA, pass_pkg = NA, pass_ref = NA)
    sd_k <- sV$value[sV$k1 == k & sV$k2 == k]
    addc(case = cs, quantity = "survreg_Vdiag_raw", term = k, stata = sd_k, pkg = dv_s[[k]], ref = NA,
         rel_pkg = rel(dv_s[[k]], sd_k), rel_ref = NA, pass_pkg = NA, pass_ref = NA)
    addc(case = cs, quantity = "survreg_Vdiag_mult", term = k, stata = sd_k, pkg = dv_s[[k]] * mult, ref = NA,
         rel_pkg = rel(dv_s[[k]] * mult, sd_k), rel_ref = NA, pass_pkg = NA, pass_ref = NA)
  }
  invisible(list(pf = pf, Vp = Vp, X = Xp, rows = rows, w = w))
}

# ---- a and b: the fits
band <- as.data.frame(haven::read_dta("validation/data/sim_tobit.dta"))
band$f1 <- as.integer(band$f1)
mixed <- as.data.frame(haven::read_dta(file.path(out, "i0_mixed.dta")))
cv <- c("x1", "x2")
fits <- list()
for (dd in list(list(p = "i_band", d = band, lo = "contrib_lo", hi = "contrib_hi"),
                list(p = "i_mix", d = mixed, lo = "lo", hi = "hi"))) {
  fits[[dd$p]] <- compare_fit(dd$p, dd$d, dd$lo, dd$hi, cv, "f1", "oim")
  fits[[paste0(dd$p, "_rob")]] <- compare_fit(paste0(dd$p, "_rob"), dd$d, dd$lo, dd$hi, cv, "f1", "robust")
  compare_fit(paste0(dd$p, "_cl"), dd$d, dd$lo, dd$hi, cv, "f1", "cluster", cl = "cluster_id")
  fits[[paste0(dd$p, "_pw")]] <- compare_fit(paste0(dd$p, "_pw"), dd$d, dd$lo, dd$hi, cv, "f1", "robust", wvar = "w")
  compare_fit(paste0(dd$p, "_pw_cl"), dd$d, dd$lo, dd$hi, cv, "f1", "cluster", wvar = "w", cl = "cluster_id")
}
# Why survreg's robust and clustered variances differ: its dfbeta residuals
# (the per-row influence, S H^-1 in the module's terms) by row kind, against
# the reference's score and information at the same maximum (the band fit,
# model-based), and their column sums, which are 0 at a maximum
X <- design(band, cv, "f1")
rows <- i0_rows(band$contrib_lo, band$contrib_hi)
rf <- lim_fit(X, rows)
inf_ref <- rf$S %*% rf$Hinv
sv_fit <- survival::survreg(survival::Surv(band$contrib_lo, band$contrib_hi, type = "interval2") ~ X[, -1], dist = "gaussian")
dfb <- residuals(sv_fit, type = "dfbeta")
kind <- i0_kind(rows)
for (kk in c("left", "right", "interval")) {
  addc(case = "i_band", quantity = "survreg_dfbeta", term = kk, stata = NA, pkg = max(abs(dfb[kind == kk, ] - inf_ref[kind == kk, ])),
       ref = max(abs(inf_ref[kind == kk, ])), rel_pkg = NA, rel_ref = NA, pass_pkg = NA, pass_ref = NA)
}
for (j in seq_len(ncol(dfb))) {
  addc(case = "i_band", quantity = "survreg_dfbeta_colsum", term = c(colnames(X), "lnsigma")[j], stata = NA, pkg = sum(dfb[, j]),
       ref = sum(inf_ref[, j]), rel_pkg = NA, rel_ref = NA, pass_pkg = NA, pass_ref = NA)
}

cmp <- do.call(rbind, cmp)
write.csv(cmp, file.path(out, "i0_r_compare.csv"), row.names = FALSE)
print(cmp[cmp$quantity %in% c("survreg_dfbeta", "survreg_dfbeta_colsum"), c("quantity", "term", "pkg", "ref")], row.names = FALSE)
judged <- cmp[cmp$quantity %in% c("b", "V", "V_corr", "ll", "ll_0", "chi2"), ]
cat(sprintf("parts a and b: %d judged values; package %d pass (largest %.2e), reference %d of %d pass (largest %.2e)\n",
            nrow(judged), sum(judged$pass_pkg), max(judged$rel_pkg),
            sum(judged$pass_ref, na.rm = TRUE), sum(!is.na(judged$pass_ref)), max(judged$rel_ref, na.rm = TRUE)))
for (q in c("b", "V", "V_corr", "ll", "ll_0", "chi2")) {
  j <- judged[judged$quantity == q, ]
  cat(sprintf("  %-7s %3d: package largest %.2e, reference largest %.2e\n", q, nrow(j), max(j$rel_pkg), max(j$rel_ref, na.rm = TRUE)))
}
sv <- cmp[grepl("^survreg", cmp$quantity), ]
for (q in unique(sv$quantity)) {
  for (cs in unique(sv$case)) {
    j <- sv[sv$quantity == q & sv$case == cs, ]
    cat(sprintf("  %-20s %-14s largest %.2e\n", q, cs, max(j$rel_pkg)))
  }
}

# ---- c: existence and edge cases
edge <- as.data.frame(haven::read_dta(file.path(out, "i0_edge.dta")))
spec <- list(ed_missing = list(cv, "f1"), ed_order = list(cv, "f1"), ex_sig0 = list("x1", NULL),
             ex_const = list(cv, NULL), ex_gap = list(cv, NULL), ex_cs = list(cv, NULL), ex_cs2 = list(cv, NULL),
             ex_pf = list(cv, NULL), ex_pf_neg = list(cv, NULL), ex_lev = list(cv, "f1"), ex_split = list(c(cv, "xc"), NULL))
beh <- list()
addb <- function(case, tool, verdict, detail) beh[[length(beh) + 1]] <<- data.frame(case = case, tool = tool, verdict = verdict, detail = detail)
for (cs in names(spec)) {
  d <- edge[edge$case == cs, ]
  both <- is.na(d$lo) & is.na(d$hi)
  order_bad <- !is.na(d$lo) & !is.na(d$hi) & d$lo > d$hi
  addb(cs, "data", "", sprintf("rows %d; both bounds missing %d; lo > hi %d; lo = hi %d", nrow(d), sum(both), sum(order_bad),
                               sum(!is.na(d$lo) & !is.na(d$hi) & d$lo == d$hi)))
  if (any(order_bad)) addb(cs, "rule", "reject", sprintf("bounds_order: %d rows with the lower bound above the upper", sum(order_bad)))
  d <- d[!both & !order_bad, ]
  nlev <- if (cs == "ex_lev") 4 else 3
  X <- design(d, spec[[cs]][[1]], spec[[cs]][[2]], nlev)
  colnames(X) <- pkg_names(X)
  colnames(X) <- sub("fac:2:f1:", "fac:2:f1:", colnames(X))
  q <- qr(X)
  if (q$rank < ncol(X)) X <- X[, sort(q$pivot[seq_len(q$rank)]), drop = FALSE]
  rows <- i0_rows(d$lo, d$hi)
  kinds <- table(factor(i0_kind(rows), levels = c("point", "interval", "left", "right")))
  addb(cs, "kinds", "", paste(names(kinds), kinds, sep = " ", collapse = ", "))
  ru <- i0_rule(X, rows)
  if (!any(order_bad)) addb(cs, "rule", if (ru$exists) "exists" else "reject",
                            sprintf("%s; program %.4g (d_h %.3g)%s", ru$code, ru$lp, ru$d_h,
                                    if (is.na(ru$D_rel)) "" else sprintf("; boundary D/scale %.4g", ru$D_rel)))
  s0 <- tryCatch({ limreg_no_uncensored(rows, "y"); "passes" }, raidermetrics_reject = function(e) e$code)
  pf <- tryCatch(i0_pkg_fit(X, rows), error = function(e) list(status = paste("error:", conditionMessage(e)), ll = NA, theta = NA))
  addb(cs, "package as it stands", if (s0 != "passes") s0 else if (ru$pkg_code != "exists") ru$pkg_code else pf$status,
       sprintf("step 0 %s; program %s; Newton %s, ll %.8g, max|b| %.4g, ln sigma %.4g", s0, ru$pkg_code, pf$status, pf$ll,
               max(abs(head(pf$theta, -1))), tail(pf$theta, 1)))
  ind <- i0_indep(X, rows)
  addb(cs, "independent", if (ind$exists) "exists" else "no maximum",
       sprintf("%s; ll %.8g, ln sigma %.4g, max|b| %.4g, smallest eigenvalue %.3g, probit ll %.8g", ind$reason, ind$ll, ind$s,
               ind$maxb, ind$min_eigen, ind$ll_probit))
  sv <- i0_survreg(X, rows)
  addb(cs, "survreg", sv$status, sprintf("%s%s; ll %.8g, ln scale %.4g, max|b| %.4g, iterations %s", sv$message, sv$warnings,
                                         sv$ll, sv$s, sv$maxb, sv$iter))
  for (tag in c("", "_def")) {
    c2 <- paste0(cs, tag)
    msgs <- st$strvalue[st$case == c2 & st$quantity %in% c("msg", "last_line")]
    msgs <- unique(msgs[!grepl("censored|Uncensored", msgs)])
    addb(cs, paste0("Stata", if (tag == "") " (tight)" else " (defaults)"),
         sprintf("rc %s", sval(c2, "rc")),
         sprintf("N %s, converged %s, iterations %s, ll %.8g, max|b| %.4g, rank(V) %s; %s", sval(c2, "N"), sval(c2, "converged"),
                 sval(c2, "ic"), sval(c2, "ll"), sval(c2, "maxabsb"), sval(c2, "rank_V"), paste(msgs, collapse = " | ")))
  }
}
beh <- do.call(rbind, beh)
write.csv(beh, file.path(out, "i0_r_behavior.csv"), row.names = FALSE)

# ---- d: margins after the band fit
mg <- list()
addm <- function(...) mg[[length(mg) + 1]] <<- data.frame(..., stringsAsFactors = FALSE)
smarg <- function(cs, q = "b") {
  m <- st[st$case == cs & st$quantity == q, ]
  m
}
mkey <- function(t) { t <- sub("^[^:]*:", "", t); ifelse(t == "_cons", "average", t) }
stat_names <- c(xb = "xb", ystar = "ystar", e = "e", pr = "pr")
for (est in c("i_band", "i_band_rob", "i_band_pw")) {
  f <- fits[[est]]
  X <- f$X
  fc <- list(f1 = c(`2` = "fac:2:f1:2", `3` = "fac:2:f1:3"))
  sr <- data.frame(key = colnames(X)[-1], label = colnames(X)[-1], type = "x", variable = "", level = "", omit_reason = NA_character_)
  mm <- limreg_margins(names(stat_names), X, f$pf$theta, f$Vp, f$w, c(lower = 0, upper = 15), c("x1", "x2"), fc, sr, qnorm(0.975))
  for (s in names(stat_names)) for (ty in c("ame", "mem", "avg")) {
    cs <- paste0(est, "_m_", ty, "_", s)
    sb <- smarg(cs)
    if (!nrow(sb)) next
    tab <- if (ty == "avg") mm[[s]]$average else mm[[s]][[ty]]
    Vt <- if (ty == "avg") NULL else mm[[s]][[paste0(ty, "_vcov")]]
    keyof <- function(t) { t <- mkey(t); ifelse(t %in% c("x1", "x2"), paste0("cov:", t), ifelse(grepl("^[23]\\.f1$", t), paste0("fac:2:f1:", substr(t, 1, 1)), t)) }
    sb$key <- keyof(sb$term)
    sb <- sb[sb$key %in% tab$key, ]
    sV <- smarg(cs, "V")
    for (i in seq_len(nrow(sb))) {
      k <- sb$key[i]
      ev <- tab$estimate[tab$key == k]
      addm(est = est, type = ty, stat = s, term = k, quantity = "estimate", stata = sb$value[i], r = ev,
           rel = rel(ev, sb$value[i]), pass = pass_rule(ev, sb$value[i], "b"))
      vv <- tab$se[tab$key == k]^2
      sv <- sV$value[sV$term == paste(sb$term[i], sb$term[i], sep = "|") | (nrow(sb) == 1 & sV$term == sb$term[i])]
      if (length(sv) == 1) addm(est = est, type = ty, stat = s, term = k, quantity = "variance", stata = sv, r = vv,
                                rel = rel(vv, sv), pass = pass_rule(vv, sv, "V"))
    }
  }
}
# variable limits: Stata's MEMs with the band variables as limits, against
# Stata's own MEMs at row 1's limits (3, 6), and the per-row computation
f <- fits[["i_band"]]
k <- ncol(f$X)
th <- f$pf$theta
mu <- drop(f$X %*% th[1:k]); sig <- exp(th[[k + 1]])
a_v <- ifelse(is.na(band$contrib_lo), -Inf, band$contrib_lo); b_v <- ifelse(is.na(band$contrib_hi), Inf, band$contrib_hi)
stat_rows <- function(s, mu, a, b) {
  out <- numeric(length(mu)); dmu <- numeric(length(mu))
  g <- paste(a, b)
  for (key in unique(g)) { i <- g == key; z <- limreg_stat(s, mu[i], sig, a[i][1], b[i][1]); out[i] <- z$m; dmu[i] <- z$m_mu }
  list(m = out, m_mu = dmu)
}
xbar <- colMeans(f$X)
for (s in c("ystar", "e", "pr")) {
  mem_var <- smarg(paste0("i_band_m_mem_", s, "_var"))
  mem_row1 <- smarg(paste0("i_band_m_mem_", s, "_row1"))
  ame_var <- smarg(paste0("i_band_m_ame_", s, "_var"))
  avg_var <- smarg(paste0("i_band_m_avg_", s, "_var"))
  for (t in c("x1", "x2")) {
    v1 <- mem_var$value[mkey(mem_var$term) == t]; v2 <- mem_row1$value[mkey(mem_row1$term) == t]
    addm(est = "i_band", type = "mem", stat = s, term = t, quantity = "stata_var_vs_stata_row1", stata = v1, r = v2, rel = rel(v1, v2), pass = NA)
    mu_bar <- sum(xbar * th[1:k])
    own <- mean(stat_rows(s, rep(mu_bar, length(a_v)), a_v, b_v)$m_mu) * th[[paste0("cov:", t)]]
    addm(est = "i_band", type = "mem", stat = s, term = t, quantity = "stata_var_vs_each_rows_limits", stata = v1, r = own, rel = rel(own, v1), pass = NA)
    sr <- stat_rows(s, mu, a_v, b_v)
    av <- mean(sr$m_mu) * th[[paste0("cov:", t)]]
    v3 <- ame_var$value[mkey(ame_var$term) == t]
    addm(est = "i_band", type = "ame", stat = s, term = t, quantity = "stata_var_vs_each_rows_limits", stata = v3, r = av, rel = rel(av, v3), pass = NA)
  }
  v4 <- avg_var$value[mkey(avg_var$term) == "average"]
  av4 <- mean(stat_rows(s, mu, a_v, b_v)$m)
  addm(est = "i_band", type = "avg", stat = s, term = "average", quantity = "stata_var_vs_each_rows_limits", stata = v4, r = av4, rel = rel(av4, v4), pass = NA)
}
# row-level predictions with missing limits
pr <- as.data.frame(haven::read_dta(file.path(out, "i0_stata_pred.dta")))
for (s in c("e", "ystar", "pr")) {
  m <- stat_rows(s, mu, a_v, b_v)$m
  sv <- pr[[paste0("p_", s, "_var")]]
  ok <- !is.na(sv)
  addm(est = "i_band", type = "predict", stat = s, term = "rows", quantity = sprintf("missing limit as infinite (%d of %d rows predicted)", sum(ok), length(sv)),
       stata = NA, r = NA, rel = max(rel(m[ok], sv[ok])), pass = NA)
}
mg <- do.call(rbind, mg)
write.csv(mg, file.path(out, "i0_r_margins.csv"), row.names = FALSE)
j <- mg[!is.na(mg$pass), ]
cat(sprintf("part d: %d margins values at (0, 15); %d pass; largest estimate %.2e, largest variance %.2e\n", nrow(j), sum(j$pass),
            max(j$rel[j$quantity == "estimate"]), max(j$rel[j$quantity == "variance"])))
for (s in names(stat_names)) for (q in c("estimate", "variance")) {
  jj <- j[j$stat == s & j$quantity == q, ]
  if (nrow(jj)) cat(sprintf("  %-6s %-9s %3d values, largest %.2e (%s)\n", s, q, nrow(jj), max(jj$rel), paste(unique(jj$type[jj$rel > 1e-6]), collapse = ",")))
}
print(mg[is.na(mg$pass), c("type", "stat", "term", "quantity", "stata", "r", "rel")], row.names = FALSE)

# ---- e: teaching comparison
tch <- list()
addt <- function(model, term, est, se) tch[[length(tch) + 1]] <<- data.frame(model = model, term = term, estimate = est, se = se)
fb <- fits[["i_band"]]
seb <- sqrt(diag(fb$Vp))
for (i in seq_along(fb$pf$theta)) addt("intreg on the bands (model-based)", names(fb$pf$theta)[i], fb$pf$theta[[i]], seb[[i]])
mid <- ifelse(is.na(band$contrib_lo), 0, ifelse(is.na(band$contrib_hi), 15, (band$contrib_lo + band$contrib_hi) / 2))
Xo <- fb$X
lm_mid <- lm.fit(Xo, mid)
res <- lm_mid$residuals; n <- nrow(Xo); kk <- ncol(Xo)
XtXi <- solve(crossprod(Xo))
V_cl <- XtXi * sum(res^2) / (n - kk)
V_hc1 <- n / (n - kk) * XtXi %*% crossprod(Xo * res) %*% XtXi
for (i in seq_len(kk)) addt("OLS on midpoints (classical)", colnames(Xo)[i], lm_mid$coefficients[[i]], sqrt(V_cl[i, i]))
for (i in seq_len(kk)) addt("OLS on midpoints (HC1)", colnames(Xo)[i], lm_mid$coefficients[[i]], sqrt(V_hc1[i, i]))
addt("OLS on midpoints (classical)", "sigma (RMSE)", sqrt(sum(res^2) / (n - kk)), NA)
yp <- band$contrib_pct
tf <- limreg_fit(data.frame(y = yp, x1 = band$x1, x2 = band$x2, f1 = factor(band$f1)), "y", c("x1", "x2"), "f1",
                 model = "tobit", lower = 0, upper = 15, marginStats = character(0))
for (i in seq_len(nrow(tf$coefs))) if (!tf$coefs$omitted[i]) addt("Tobit on contrib_pct (model-based)", tf$coefs$key[i], tf$coefs$estimate[i], tf$coefs$se[i])
addt("Tobit on contrib_pct (model-based)", "lnsigma", tf$scale$estimate[1], tf$scale$se[1])
lm_pct <- lm.fit(Xo, yp)
rp2 <- lm_pct$residuals
V2 <- XtXi * sum(rp2^2) / (n - kk)
for (i in seq_len(kk)) addt("OLS on contrib_pct (classical)", colnames(Xo)[i], lm_pct$coefficients[[i]], sqrt(V2[i, i]))
tch <- do.call(rbind, tch)
write.csv(tch, file.path(out, "i0_r_teaching.csv"), row.names = FALSE)
print(tch, row.names = FALSE, digits = 5)

cat(sprintf("wall time %.1f s\n", as.numeric(Sys.time() - t_start, units = "secs")))
validation_lib_check("i0_r_intreg.R")
