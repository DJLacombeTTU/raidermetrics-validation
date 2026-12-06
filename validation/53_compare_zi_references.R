# 53_compare_zi_references.R
#
# Stata against R for the zero-inflated count models, under the decision rule
# of CONVENTIONS 7 (COUNT_SPEC.md, Section 9, Z1, "The validation pipeline"):
# the reference grid (script 51 against script 52, the MEM check included)
# and the edge cases (script 50 against script 50b), the edge cases judged as
# script 48 judges phase 1's. pscl::zeroinfl is reported beside the grid's R
# references, unjudged (COUNT_SPEC.md, Section 9, Z0 a: a reported
# comparison only). Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/53_compare_zi_references.R
#
# Reads   <refdir>/stata_zi_{zip,zinb}.dta, <refdir>/r_zi_<model>_<case>.rds,
#         <refdir>/stata_zi_edge_behavior.dta, <refdir>/r_zi_edge_{zip,zinb}.rds,
#         validation/data/sim_count.dta (for pscl); <refdir> the folder named
#         by RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference
# Writes  <outdir>/53_compare_zi_grid.csv, 53_compare_zi_edge.csv,
#         53_zi_edge_table.csv and 53_pscl_report.csv (LF line endings);
#         <outdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/output
#
# The rule: a value passes when its relative difference from the R reference
# is at most 1e-6, or, when the reference is below 1e-6 in magnitude, when the
# absolute difference is at most 1e-8 (1e-10 for p-values); counts (N, the
# clusters, df, K, ll_0's source) must agree exactly. Off-diagonal elements of
# a covariance matrix pass on the correlation scale with R's diagonal
# (CONVENTIONS 7, amended 2026-11-04). Base levels (b = 0) and omitted terms
# are not values. ln alpha has no z or p (Stata reports none for /lnalpha).
# The MEM check: script 51's case infonly_oim (x2 in the inflation equation
# only) passes only if Stata's margins, atmeans evaluates both equations'
# predictors at their means, as the R reference does (COUNT_SPEC.md, Z1,
# Choices 3); its r(at) must hold x2.
#
# The edge cases: for every case whose estimate exists, Stata's reference is
# the command's tight fit where it reaches the maximum (rc 0, converged,
# every SE present and positive, its ll within 1e-10 relative of the R
# reference's), and ziml's fit otherwise; ziml is also compared with R in
# every such case. ZINB at alpha = 0 (code 2): the reference is the ZIP fit
# with the ZINB analysis's SEs. The cases without an estimate (codes 0 and
# 3) and the rejections are behavior only, tabulated with the LP and R
# classification of script 50b.

source("validation/r_validation_lib.R")
validation_lib_use("Script 53", c("haven", "sandwich", "pscl"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
rd <- function(f) as.data.frame(haven::read_dta(file.path(refdir, f)))

parity_ok <- function(s, r, p_value = FALSE) {
  if (is.na(s) || is.na(r)) return(FALSE)
  if (abs(r) < 1e-6) return(abs(s - r) <= (if (p_value) 1e-10 else 1e-8))
  abs(s - r) / abs(r) <= 1e-6
}
reldiff <- function(s, r) if (is.na(s) || is.na(r) || abs(r) < 1e-6) NA_real_ else abs(s - r) / abs(r)
canon <- function(t) {
  out <- character(length(t))
  for (i in seq_along(t)) {
    x <- t[i]
    pre <- if (startsWith(x, "inflate:")) "inflate:" else ""
    x <- sub("^[^:]*:", "", x)
    out[i] <- paste0(pre, sub("^([0-9]+)(b|bn|o)?\\.", "\\1.", x))
  }
  out
}
p_quantities <- c("pvalue", "test_p", "lr_zi_p", "lr_zinb_zip_p")

rows <- list()
addr <- function(part, model, case, family, quantity, term, s, r, exact = FALSE) {
  pass <- if (exact) isTRUE(s == r) else parity_ok(s, r, p_value = quantity %in% p_quantities)
  rows[[length(rows) + 1]] <<- data.frame(part = part, model = model, case = case, family = family, quantity = quantity, term = term,
                                          stata = s, r = r, rel = if (exact) NA_real_ else reldiff(s, r), pass = pass)
}
addr_offdiag <- function(part, model, case, family, term, s, r, scale) {
  d <- if (is.na(s) || is.na(r) || !is.finite(scale) || scale <= 0) NA_real_ else abs(s - r) / scale
  rows[[length(rows) + 1]] <<- data.frame(part = part, model = model, case = case, family = family, quantity = "V (off-diagonal)",
                                          term = term, stata = s, r = r, rel = d, pass = isTRUE(d <= 1e-6))
}

# ---- The grid ---------------------------------------------------------------
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "prb_oim", "prb_robust", "icons_oim", "offset_oim",
           "same_oim", "infonly_oim")
memcheck <- list()
for (model in c("zip", "zinb")) {
  sf <- rd(paste0("stata_zi_", model, ".dta"))
  sf$term <- canon(sf$term); sf$col <- canon(sf$col)
  sval <- function(f, case, q, term = "", col = "") {
    v <- sf$value[sf$family == f & sf$case == case & sf$quantity == q & sf$term == term & sf$col == col]
    if (length(v) != 1) stop(sprintf("Stata value missing or repeated: %s %s %s %s %s %s", model, f, case, q, term, col))
    v
  }
  for (cs in cases) {
    r <- readRDS(file.path(refdir, paste0("r_zi_", model, "_", cs, ".rds")))
    tabs <- list(coef = r$coef, irr = r$irr, ame = r$ame$est, mem = r$mem$est, pm = r$pm$est)
    for (f in names(tabs)) {
      tb <- tabs[[f]]
      for (i in seq_len(nrow(tb))) for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
        if (f %in% c("ame", "mem", "pm") && q == "z") next
        if (tb$term[i] == "lnalpha" && q %in% c("z", "pvalue")) next
        addr("grid", model, cs, f, q, tb$term[i], sval(f, cs, q, tb$term[i]), tb[[q]][i])
      }
    }
    for (f in c("vcov", "ame", "mem", "pm")) {
      Vr <- switch(f, vcov = r$V, ame = r$ame$V, mem = r$mem$V, pm = r$pm$V)
      for (a in rownames(Vr)) for (b in colnames(Vr)) {
        if (a == b) addr("grid", model, cs, f, "V", paste(a, b, sep = "|"), sval(f, cs, "V", a, b), Vr[a, b])
        else addr_offdiag("grid", model, cs, f, paste(a, b, sep = "|"), sval(f, cs, "V", a, b), Vr[a, b], sqrt(Vr[a, a] * Vr[b, b]))
      }
    }
    for (a in names(r$mem$at)) addr("grid", model, cs, "mem", "at", a, sval("mem", cs, "at", a), r$mem$at[[a]])
    ft <- r$fit
    for (q in names(ft)) {
      exact <- q %in% c("N", "N_clust", "test_df", "ic_df", "ll_0_source")
      if (q == "N_clust" && is.na(ft[[q]])) next
      addr("grid", model, cs, "fit", q, "", sval("fit", cs, q), ft[[q]], exact = exact)
    }
    addr("grid", model, cs, "prk", "K", "", sval("prk", cs, "K"), r$K, exact = TRUE)
    for (i in seq_len(nrow(r$prk))) for (q in c("observed", "b", "se"))
      addr("grid", model, cs, "prk", q, r$prk$term[i], sval("prk", cs, q, r$prk$term[i]), r$prk[[q]][i])
    for (q in c("b", "se")) addr("grid", model, cs, "pibar", q, "", sval("pibar", cs, q), r$pibar[[q]])
    if (cs == "infonly_oim") {
      at_s <- sf[sf$family == "mem" & sf$case == cs & sf$quantity == "at", ]
      memcheck[[model]] <- data.frame(model = model, stata_at_terms = paste(at_s$term, collapse = " "),
                                      stata_at_x2 = if ("x2" %in% at_s$term) at_s$value[at_s$term == "x2"] else NA,
                                      r_at_x2 = r$mem$at[["x2"]])
    }
  }
}
grid <- do.call(rbind, rows)

# ---- pscl::zeroinfl, reported (unjudged) ------------------------------------
d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_count.dta")))
d$f1f <- factor(d$f1); d$lnm <- log(d$months_observed)
pr <- list()
form_inf <- late_payments_zi ~ x1 + x2 + f1f + offset(lnm) | x2 + f1f
form_icons <- late_payments_zi ~ x1 + x2 + f1f + offset(lnm) | 1
nm_pscl <- function(fit, model) {
  cn <- function(v, eq) { v <- sub("^f1f", "", v); v <- sub("^\\(Intercept\\)$", "_cons", v)
                          v <- ifelse(grepl("^[0-9]+$", v), paste0(v, ".f1"), v); paste0(eq, v) }
  c(cn(names(fit$coefficients$count), ""), cn(names(fit$coefficients$zero), "inflate:"))
}
for (model in c("zip", "zinb")) for (cs in c("oim", "robust", "cluster", "prb_oim", "icons_oim")) {
  r <- readRDS(file.path(refdir, paste0("r_zi_", model, "_", cs, ".rds")))
  form <- if (cs == "icons_oim") form_icons else form_inf
  fit <- pscl::zeroinfl(form, data = d, dist = if (model == "zip") "poisson" else "negbin", link = if (startsWith(cs, "prb")) "probit" else "logit",
                  control = pscl::zeroinfl.control(reltol = 1e-15, maxit = 1e5))
  b <- c(fit$coefficients$count, fit$coefficients$zero); nb <- nm_pscl(fit, model)
  if (model == "zinb") { b <- c(b, -log(fit$theta)); nb <- c(nb, "lnalpha") }
  names(b) <- nb
  rb <- setNames(r$coef$b, r$coef$term); rs <- setNames(r$coef$se, r$coef$term)
  se_type <- if (cs %in% c("robust", "cluster")) cs else "oim"
  Vp <- switch(se_type, oim = vcov(fit), robust = sandwich::sandwich(fit) * nrow(d) / (nrow(d) - 1),
               cluster = sandwich::vcovCL(fit, cluster = d$cluster_id, type = "HC0", cadjust = TRUE))
  sp <- sqrt(diag(Vp)); names(sp) <- nm_pscl(fit, model)
  if (model == "zinb" && se_type == "oim") sp <- c(sp, lnalpha = fit$SE.logtheta)
  common <- intersect(names(rb), names(b))
  pr[[length(pr) + 1]] <- data.frame(model = model, case = cs, converged = fit$converged, ll_minus_r = as.numeric(logLik(fit)) - r$fit[["ll"]],
                                     max_rel_b = max(abs(b[common] - rb[common]) / abs(rb[common])),
                                     max_rel_se = max(abs(sp[intersect(names(sp), common)] - rs[intersect(names(sp), common)]) / rs[intersect(names(sp), common)]),
                                     se_terms_missing = paste(setdiff(common, names(sp)), collapse = " "))
}
pr <- do.call(rbind, pr)

# ---- The edge cases ---------------------------------------------------------
rows <- list()
se <- rd("stata_zi_edge_behavior.dta")
se$term <- canon(se$term)
pick <- function(case, model, family, se_type, wt, cl, tol) se[se$case == case & se$model == model & se$family == family & se$se_type == se_type &
                                                                se$weights == wt & se$cluster == cl & se$tol == tol, ]
fv <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
cv <- function(x, q, t) { v <- x$value[x$block == "coef" & x$quantity == q & x$term == t]; if (length(v)) v[1] else NA_real_ }
msgs <- function(x) paste(unique(x$strvalue[x$block == "msg" & grepl("^line|last_line", x$quantity)]), collapse = " | ")
desc <- function(x) if (!nrow(x)) "not run" else sprintf("rc %s, converged %s, %s iterations, ll %.6f, max |b| %.4g, max SE %.4g, rank %s",
                                                         fv(x, "rc"), fv(x, "converged"), fv(x, "ic"), fv(x, "ll"), fv(x, "max_abs_b"),
                                                         fv(x, "max_se"), fv(x, "rank_V"))
etab <- list()
for (model in c("zip", "zinb")) {
  re <- readRDS(file.path(refdir, paste0("r_zi_edge_", model, ".rds")))
  for (id in names(re$fits)) {
    f <- re$fits[[id]]
    ccmd <- if (isTRUE(f$alpha_boundary)) "zip" else model
    ft <- pick(f$case, ccmd, model, f$se_type, f$weights, f$cluster, "tight")
    fm <- pick(f$case, "ziml", model, f$se_type, f$weights, f$cluster, "tight")
    stopifnot(nrow(ft) > 0, nrow(fm) > 0)
    terms <- f$coef$term[is.finite(f$coef$b)]
    ses <- vapply(terms, function(t) cv(ft, "se", t), 0)
    reached <- isTRUE(fv(ft, "rc") == 0) && isTRUE(fv(ft, "converged") == 1) && all(is.finite(ses) & ses > 0) &&
      isTRUE(abs(fv(ft, "ll") - f$ll) <= 1e-10 * abs(f$ll))
    jname <- if (reached) ccmd else "ziml"
    for (who in unique(c(jname, "ziml"))) {
      x <- if (who == "ziml") fm else ft
      part <- if (who == jname) "edge (judged)" else "edge (ziml, also)"
      for (t in terms) for (q in c("b", "se", "z", "pvalue")) {
        if (t == "lnalpha" && q %in% c("z", "pvalue")) next
        addr(part, model, id, who, q, t, cv(x, q, t), f$coef[[q]][f$coef$term == t])
      }
      addr(part, model, id, who, "ll", "", fv(x, "ll"), f$ll)
      addr(part, model, id, who, "N", "", fv(x, "N"), f$N, exact = TRUE)
      if (f$se_type == "cluster") addr(part, model, id, who, "N_clust", "", fv(x, "N_clust"), f$N_clust, exact = TRUE)
      om_s <- x$strvalue[x$block == "fit" & x$quantity == "omitted"][1]
      om_s <- if (is.na(om_s) || om_s == "") character(0) else
        canon(sub("(^|:)([0-9]+)o\\.", "\\1\\2.", sub("(^|:)o\\.", "\\1", strsplit(om_s, " ")[[1]])))
      rows[[length(rows) + 1]] <- data.frame(part = part, model = model, case = id, family = who, quantity = "omitted", term = "",
                                             stata = NA, r = NA, rel = NA, pass = identical(sort(om_s), sort(f$omitted)))
    }
    etab[[length(etab) + 1]] <- data.frame(
      model = model, id = id, theory = if (isTRUE(f$alpha_boundary)) "ZINB at alpha = 0: the ZIP fit" else "exists",
      command_default = desc(pick(f$case, model, model, f$se_type, f$weights, f$cluster, "default")),
      command_tight = desc(pick(f$case, model, model, f$se_type, f$weights, f$cluster, "tight")),
      command_messages = msgs(pick(f$case, model, model, f$se_type, f$weights, f$cluster, "tight")),
      ziml = sprintf("converged %s, %s iterations + %s polish, standardized gradient %.1e, ll %.6f", fv(fm, "converged"), fv(fm, "ic"),
                     fv(fm, "polish_steps"), fv(fm, "std_gradient"), fv(fm, "ll")),
      r = sprintf("ll %.6f, max |b| %.4g, standardized gradient %.1e", f$ll, max(abs(f$coef$b[is.finite(f$coef$b)])), f$standardized_gradient),
      command_reaches_max = reached, judged = jname)
  }
}
cls <- readRDS(file.path(refdir, "r_zi_edge_zip.rds"))$classification
for (i in seq_len(nrow(cls))) {
  if (cls$code[i] %in% c(1, 2)) next
  for (tl in c("default", "tight")) {
    x <- se[se$case == cls$case[i] & se$model == cls$model[i] & se$family == cls$model[i] & se$tol == tl, ]
    if (!nrow(x)) next
    etab[[length(etab) + 1]] <- data.frame(
      model = cls$model[i], id = paste(cls$case[i], tl, sep = "|"), theory = cls$theory[i],
      command_default = if (tl == "default") desc(x) else "", command_tight = if (tl == "tight") desc(x) else "",
      command_messages = msgs(x), ziml = "not fitted", r = cls$r_result[i], command_reaches_max = NA, judged = "")
  }
}
edge <- do.call(rbind, rows)
et <- do.call(rbind, etab)

# ---- Report -----------------------------------------------------------------
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(grid, file.path(outdir, "53_compare_zi_grid.csv"))
write_csv_lf(edge, file.path(outdir, "53_compare_zi_edge.csv"))
write_csv_lf(et, file.path(outdir, "53_zi_edge_table.csv"))
write_csv_lf(pr, file.path(outdir, "53_pscl_report.csv"))
summ <- function(x, label) {
  cat(sprintf("\n==== %s: %d of %d pass, %d fail\n", label, sum(x$pass), nrow(x), sum(!x$pass)))
  for (md in c("zip", "zinb")) for (q in unique(paste(x$family, x$quantity))) {
    xx <- x[x$model == md & paste(x$family, x$quantity) == q, ]
    if (!nrow(xx)) next
    cat(sprintf("  %-5s %-26s %5d values, %3d fail, largest rel %s\n", md, q, nrow(xx), sum(!xx$pass),
                if (all(is.na(xx$rel))) "-" else sprintf("%.2e", max(xx$rel, na.rm = TRUE))))
  }
  if (any(!x$pass)) { cat("FAILURES:\n"); print(head(x[!x$pass, ], 60), row.names = FALSE) }
}
summ(grid, "The reference grid (script 51 against script 52)")
cat("\n==== The MEM check (infonly_oim: x2 only in the inflation equation)\n")
print(do.call(rbind, memcheck), row.names = FALSE)
mc <- grid[grid$case == "infonly_oim" & grid$family == "mem", ]
cat(sprintf("  MEM values and SEs of infonly_oim: %d of %d pass\n", sum(mc$pass), nrow(mc)))
cat("\n==== pscl::zeroinfl at reltol = 1e-15 against the R reference (reported, unjudged)\n")
print(pr, row.names = FALSE, digits = 4)
summ(edge[edge$part == "edge (judged)", ], "The edge cases, judged Stata against R")
summ(edge[edge$part == "edge (ziml, also)", ], "The edge cases, ziml against R where the command is judged")
cat("\n==== The edge-case table\n")
print(et, row.names = FALSE, right = FALSE)
validation_lib_check("Script 53")
if (any(!grid$pass) || any(!edge$pass)) stop("A comparison failed")
