# 48_compare_count_references.R
#
# Stata against R for the count regression analyses, under the decision rule
# of CONVENTIONS 7 (COUNT_SPEC.md, Section 4, "Decision rule"): the reference
# grid (script 46 against script 47) and the edge cases (script 45 against
# script 45b), the edge cases judged as FD3 decided for fractional regression.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/48_compare_count_references.R
#
# Reads   <refdir>/stata_countreg_{poisson,nb2}.dta, <refdir>/r_countreg_<model>_<case>.rds,
#         <refdir>/stata_countreg_edge_behavior.dta, <refdir>/r_countreg_edge_{poisson,nb2}.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/48_compare_count_grid.csv, <outdir>/48_compare_count_edge.csv
#         and <outdir>/48_count_edge_table.csv (LF line endings); <outdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/output
#
# The rule: a value passes when its relative difference from the R reference
# is at most 1e-6, or, when the reference is below 1e-6 in magnitude, when
# the absolute difference is at most 1e-8 (1e-10 for p-values); counts (N,
# the clusters, df, K) must agree exactly. Off-diagonal elements of a
# covariance matrix pass when |Stata - R| / sqrt(V_ii V_jj) <= 1e-6, on the
# correlation scale with R's diagonal (CONVENTIONS 7, amended 2026-11-04;
# the diagonal is judged by the rule above). Stata's base levels (b = 0) and
# omitted terms are not values; the omitted terms must be the same. ln alpha
# has no z or p: Stata reports none for /lnalpha, nor does the module's
# Dispersion table (COUNT_SPEC.md, D4).
#
# The edge cases: for every case whose estimate exists, Stata's reference is
# the command's tight fit where it reaches the maximum (rc 0, converged,
# every SE present and positive, and its ll within 1e-10 relative of the R
# reference's), and cntml's fit otherwise; the command's result is then
# behavior only, reported in the edge table. cntml is also compared with R in
# every case, whichever is judged. NB2 at alpha = 0 (CD9): the reference is
# the Poisson fit with the NB2 analysis's SEs (script 45's rows with model
# poisson or cntml and family nb2).

source("validation/r_validation_lib.R")
validation_lib_use("Script 48", c("haven"))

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
canon <- function(t) sub("^([0-9]+)(b|bn|o)?\\.", "\\1.", sub("^[^:]*:", "", t))
p_quantities <- c("pvalue", "test_p", "gof_p_d", "gof_p_p", "lr_alpha_p")

rows <- list()
addr <- function(part, model, case, family, quantity, term, s, r, exact = FALSE) {
  pass <- if (exact) isTRUE(s == r) else parity_ok(s, r, p_value = quantity %in% p_quantities)
  rows[[length(rows) + 1]] <<- data.frame(part = part, model = model, case = case, family = family, quantity = quantity, term = term,
                                          stata = s, r = r, rel = if (exact) NA_real_ else reldiff(s, r), pass = pass)
}
# An off-diagonal covariance element (CONVENTIONS 7, amended 2026-11-04): it
# passes when |s - r| / sqrt(V_ii V_jj) <= 1e-6, the diagonal from the R
# reference; rel holds that ratio, and the quantity is "V (off-diagonal)"
addr_offdiag <- function(part, model, case, family, term, s, r, scale) {
  d <- if (is.na(s) || is.na(r) || !is.finite(scale) || scale <= 0) NA_real_ else abs(s - r) / scale
  rows[[length(rows) + 1]] <<- data.frame(part = part, model = model, case = case, family = family, quantity = "V (off-diagonal)",
                                          term = term, stata = s, r = r, rel = d, pass = isTRUE(d <= 1e-6))
}

# ---- The grid ---------------------------------------------------------------
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", "noexp_oim", "offset_oim")
for (model in c("poisson", "nb2")) {
  sf <- rd(paste0("stata_countreg_", model, ".dta"))
  sf$term <- canon(sf$term); sf$col <- canon(sf$col)
  sval <- function(f, case, q, term = "", col = "") {
    v <- sf$value[sf$family == f & sf$case == case & sf$quantity == q & sf$term == term & sf$col == col]
    if (length(v) != 1) stop(sprintf("Stata value missing or repeated: %s %s %s %s %s %s", model, f, case, q, term, col))
    v
  }
  for (cs in cases) {
    r <- readRDS(file.path(refdir, paste0("r_countreg_", model, "_", cs, ".rds")))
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
      exact <- q %in% c("N", "N_clust", "test_df", "ic_df", "gof_df")
      if (q == "N_clust" && is.na(ft[[q]])) next
      addr("grid", model, cs, "fit", q, "", sval("fit", cs, q), ft[[q]], exact = exact)
    }
    addr("grid", model, cs, "prk", "K", "", sval("prk", cs, "K"), r$K, exact = TRUE)
    for (i in seq_len(nrow(r$prk))) for (q in c("observed", "b", "se"))
      addr("grid", model, cs, "prk", q, r$prk$term[i], sval("prk", cs, q, r$prk$term[i]), r$prk[[q]][i])
  }
}
grid <- do.call(rbind, rows)

# ---- The edge cases ---------------------------------------------------------
rows <- list()
se <- rd("stata_countreg_edge_behavior.dta")
se$term <- canon(se$term)
pick <- function(case, model, family, se_type, wt, cl, tol) se[se$case == case & se$model == model & se$family == family & se$se_type == se_type &
                                                                se$weights == wt & se$cluster == cl & se$tol == tol, ]
fv <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
cv <- function(x, q, t) { v <- x$value[x$block == "coef" & x$quantity == q & x$term == t]; if (length(v)) v[1] else NA_real_ }
msgs <- function(x) paste(unique(x$strvalue[x$block == "msg" & grepl("^line|last_line", x$quantity)]), collapse = " | ")
desc <- function(x) if (!nrow(x)) "not run" else sprintf("rc %s, converged %s, %s iterations, ll %.6f, max SE %.4g", fv(x, "rc"), fv(x, "converged"),
                                                         fv(x, "ic"), fv(x, "ll"), fv(x, "max_se"))
etab <- list()
for (model in c("poisson", "nb2")) {
  re <- readRDS(file.path(refdir, paste0("r_countreg_edge_", model, ".rds")))
  cmd <- if (model == "poisson") "poisson" else "nbreg"
  for (id in names(re$fits)) {
    f <- re$fits[[id]]
    ccmd <- if (isTRUE(f$boundary)) "poisson" else cmd
    fd <- pick(f$case, cmd, model, f$se_type, f$weights, f$cluster, "default")
    ft <- pick(f$case, ccmd, model, f$se_type, f$weights, f$cluster, "tight")
    fm <- pick(f$case, "cntml", model, f$se_type, f$weights, f$cluster, "tight")
    stopifnot(nrow(ft) > 0, nrow(fm) > 0)
    terms <- f$coef$term[is.finite(f$coef$b)]
    ses <- vapply(terms, function(t) cv(ft, "se", t), 0)
    reached <- isTRUE(fv(ft, "rc") == 0) && isTRUE(fv(ft, "converged") == 1) && all(is.finite(ses) & ses > 0) &&
      isTRUE(abs(fv(ft, "ll") - f$ll) <= 1e-10 * abs(f$ll))
    jname <- if (reached) ccmd else "cntml"
    for (who in unique(c(jname, "cntml"))) {
      x <- if (who == "cntml") fm else ft
      part <- if (who == jname) "edge (judged)" else "edge (cntml, also)"
      for (t in terms) for (q in c("b", "se", "z", "pvalue")) {
        if (t == "lnalpha" && q %in% c("z", "pvalue")) next
        addr(part, model, id, who, q, t, cv(x, q, t), f$coef[[q]][f$coef$term == t])
      }
      addr(part, model, id, who, "ll", "", fv(x, "ll"), f$ll)
      addr(part, model, id, who, "N", "", fv(x, "N"), f$N, exact = TRUE)
      if (f$se_type == "cluster") addr(part, model, id, who, "N_clust", "", fv(x, "N_clust"), f$N_clust, exact = TRUE)
      om_s <- x$strvalue[x$block == "fit" & x$quantity == "omitted"][1]
      om_s <- if (is.na(om_s) || om_s == "") character(0) else sub("^o\\.", "", canon(strsplit(om_s, " ")[[1]]))
      rows[[length(rows) + 1]] <- data.frame(part = part, model = model, case = id, family = who, quantity = "omitted", term = "",
                                             stata = NA, r = NA, rel = NA, pass = identical(sort(om_s), sort(f$omitted)))
    }
    etab[[length(etab) + 1]] <- data.frame(
      model = model, id = id, theory = if (isTRUE(f$boundary)) "NB2 at alpha = 0" else "exists",
      command_default = desc(fd), command_tight = desc(pick(f$case, cmd, model, f$se_type, f$weights, f$cluster, "tight")),
      command_messages = msgs(pick(f$case, cmd, model, f$se_type, f$weights, f$cluster, "tight")),
      cntml = sprintf("converged %s, %s iterations + %s polish, standardized gradient %.1e, ll %.6f", fv(fm, "converged"), fv(fm, "ic"),
                      fv(fm, "polish_steps"), fv(fm, "std_gradient"), fv(fm, "ll")),
      r = sprintf("ll %.6f, max |b| %.4g, standardized gradient %.1e%s", f$ll, max(abs(f$coef$b[is.finite(f$coef$b)])), f$standardized_gradient,
                  if (model == "nb2" && !isTRUE(f$boundary)) sprintf(", alpha %.6g", f$alpha) else ""),
      command_reaches_max = reached, judged = jname)
  }
}
# the cases without an estimate, and the rejections: the commands' behavior only
st_cases <- unique(se$case[se$block == "fit" & se$quantity == "exists" & (is.na(se$value) | se$value == 0)])
for (cs in st_cases) for (model in c("poisson", "nb2")) {
  cmd <- if (model == "poisson") "poisson" else "nbreg"
  x <- se[se$case == cs & se$model == cmd & se$family == model, ]
  if (!nrow(x)) next
  for (tl in c("default", "tight")) {
    xx <- x[x$tol == tl, ]
    if (!nrow(xx)) next
    ex <- unique(xx$value[xx$block == "fit" & xx$quantity == "exists"])
    if (!is.na(ex[1]) && ex[1] != 0) next
    etab[[length(etab) + 1]] <- data.frame(
      model = model, id = paste(cs, unique(xx$se_type)[1], unique(xx$weights)[1], unique(xx$cluster)[1], tl, sep = "|"),
      theory = if (is.na(ex[1])) "rejected by the module" else "infinite",
      command_default = if (tl == "default") desc(xx) else "", command_tight = if (tl == "tight") desc(xx) else "",
      command_messages = msgs(xx), cntml = "not fitted", r = "not fitted", command_reaches_max = NA, judged = "")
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
write_csv_lf(grid, file.path(outdir, "48_compare_count_grid.csv"))
write_csv_lf(edge, file.path(outdir, "48_compare_count_edge.csv"))
write_csv_lf(et, file.path(outdir, "48_count_edge_table.csv"))
summ <- function(x, label) {
  cat(sprintf("\n==== %s: %d of %d pass, %d fail\n", label, sum(x$pass), nrow(x), sum(!x$pass)))
  for (md in c("poisson", "nb2")) for (q in unique(paste(x$family, x$quantity))) {
    xx <- x[x$model == md & paste(x$family, x$quantity) == q, ]
    if (!nrow(xx)) next
    cat(sprintf("  %-7s %-26s %5d values, %3d fail, largest rel %s\n", md, q, nrow(xx), sum(!xx$pass),
                if (all(is.na(xx$rel))) "-" else sprintf("%.2e", max(xx$rel, na.rm = TRUE))))
  }
  if (any(!x$pass)) { cat("FAILURES:\n"); print(x[!x$pass, ], row.names = FALSE) }
}
summ(grid, "The reference grid (script 46 against script 47)")
summ(edge[edge$part == "edge (judged)", ], "The edge cases, judged Stata against R")
summ(edge[edge$part == "edge (cntml, also)", ], "The edge cases, cntml against R where the command is judged")
cat("\n==== The edge-case table\n")
print(et, row.names = FALSE, right = FALSE)
cat("\ncases judged against cntml (the command does not reach the maximum):\n")
print(et[et$judged == "cntml", c("model", "id")], row.names = FALSE)
validation_lib_check("Script 48")
if (any(!grid$pass) || any(!edge$pass)) stop("A comparison failed")
