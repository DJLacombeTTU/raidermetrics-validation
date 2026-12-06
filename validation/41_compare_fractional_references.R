# 41_compare_fractional_references.R
#
# Stata against R for the fractional regression analysis, under the decision
# rule of CONVENTIONS 7 (FRACTIONAL_SPEC.md, Section 4, "Decision rules"):
# the reference grid (script 39 against script 40) and the edge cases
# (script 38 against script 38b), the edge cases judged as FD3 decides.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/41_compare_fractional_references.R
#
# Reads   <refdir>/stata_fracreg_<family>.dta, <refdir>/r_fracreg_<link>_<case>.rds,
#         <refdir>/stata_fracreg_edge_behavior.dta, <refdir>/r_fracreg_edge_<link>.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/41_compare_fractional_grid.csv,
#         <outdir>/41_compare_fractional_edge.csv and
#         <outdir>/41_fractional_edge_table.csv (LF line endings); <outdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/output
#
# The rule: a value passes when its relative difference from the R reference
# is at most 1e-6, or, when the reference is below 1e-6 in magnitude, when
# the absolute difference is at most 1e-8 (1e-10 for p-values); counts (N,
# the clusters, df) must agree exactly. Stata's base levels (b = 0) and
# omitted terms are not values; the omitted terms must be the same.
#
# The edge cases (FD3): for every case whose estimate exists, Stata's
# reference is fracreg's tight fit where it reaches the maximum (converged,
# every SE present and positive, and its ll within 1e-10 relative of the R
# reference's), and the evaluator fracml's fit otherwise; fracreg's result
# is then behavior only, reported in the edge table. fracml is also compared
# with R in every case, whichever is judged.

source("validation/r_validation_lib.R")
validation_lib_use("Script 41", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
rd <- function(f) as.data.frame(haven::read_dta(file.path(refdir, f)))

parity_ok <- function(s, r, p_value = FALSE) {
  if (is.na(s) || is.na(r)) return(FALSE)
  if (abs(r) < 1e-6) return(abs(s - r) <= (if (p_value) 1e-10 else 1e-8))
  abs(s - r) / abs(r) <= 1e-6
}
reldiff <- function(s, r) if (abs(r) < 1e-6) NA_real_ else abs(s - r) / abs(r)
canon <- function(t) sub("^([0-9]+)(b|bn|o)?\\.", "\\1.", sub("^[^:]*:", "", t))

rows <- list()
addr <- function(part, link, case, family, quantity, term, s, r, exact = FALSE) {
  pass <- if (exact) isTRUE(s == r) else parity_ok(s, r, p_value = quantity %in% c("pvalue", "wald_p", "p"))
  rows[[length(rows) + 1]] <<- data.frame(part = part, link = link, case = case, family = family, quantity = quantity, term = term,
                                          stata = s, r = r, rel = if (exact) NA_real_ else reldiff(s, r), pass = pass)
}

# ---- The grid ---------------------------------------------------------------
fam <- setNames(lapply(c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "mlcheck"), function(f) rd(paste0("stata_fracreg_", f, ".dta"))),
                c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "mlcheck"))
for (k in names(fam)) { fam[[k]]$term <- canon(fam[[k]]$term); fam[[k]]$col <- canon(fam[[k]]$col) }
sval <- function(f, link, case, q, term = "", col = "") {
  v <- fam[[f]]$value[fam[[f]]$link == link & fam[[f]]$case == case & fam[[f]]$quantity == q & fam[[f]]$term == term & fam[[f]]$col == col]
  if (length(v) != 1) stop(sprintf("Stata value missing or repeated: %s %s %s %s %s %s", f, link, case, q, term, col))
  v
}
for (link in c("logit", "probit")) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
  r <- readRDS(file.path(refdir, paste0("r_fracreg_", link, "_", cs, ".rds")))
  tabs <- list(coef = r$coef, or = r$or, ame = r$ame$est, mem = r$mem$est, pm = r$pm$est)
  for (f in names(tabs)) {
    tb <- tabs[[f]]
    if (is.null(tb)) next
    for (i in seq_len(nrow(tb))) for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
      if (f %in% c("ame", "mem", "pm") && q == "z") next
      addr("grid", link, cs, f, q, tb$term[i], sval(f, link, cs, q, tb$term[i]), tb[[q]][i])
    }
  }
  for (f in c("vcov", "ame", "mem", "pm")) {
    Vr <- switch(f, vcov = r$V, ame = r$ame$V, mem = r$mem$V, pm = r$pm$V)
    for (a in rownames(Vr)) for (b in colnames(Vr))
      addr("grid", link, cs, f, "V", paste(a, b, sep = "|"), sval(f, link, cs, "V", a, b), Vr[a, b])
  }
  for (a in names(r$mem$at)) addr("grid", link, cs, "mem", "at", a, sval("mem", link, cs, "at", a), r$mem$at[[a]])
  ft <- r$fit
  addr("grid", link, cs, "fit", "N", "", sval("fit", link, cs, "N"), ft[["N"]], exact = TRUE)
  if (grepl("cluster", cs)) addr("grid", link, cs, "fit", "N_clust", "", sval("fit", link, cs, "N_clust"), ft[["N_clust"]], exact = TRUE)
  for (q in c("ll", "ll_sat", "deviance", "deviance_0", "r2_dev", "wald_chi2", "wald_p", "sum_w"))
    addr("grid", link, cs, "fit", q, "", sval("fit", link, cs, q), ft[[q]])
  addr("grid", link, cs, "fit", "ll_0 (e(ll_0))", "", sval("fit", link, cs, "ll_0"), ft[["ll_0"]])
  addr("grid", link, cs, "fit", "ll_0 (closed form)", "", sval("fit", link, cs, "ll_0_closed"), ft[["ll_0"]])
  addr("grid", link, cs, "fit", "deviance (glm)", "", sval("fit", link, cs, "deviance_glm"), ft[["deviance"]])
  addr("grid", link, cs, "fit", "deviance_0 (glm)", "", sval("fit", link, cs, "deviance_0_glm"), ft[["deviance_0"]])
  addr("grid", link, cs, "fit", "wald_df", "", sval("fit", link, cs, "wald_df"), ft[["wald_df"]], exact = TRUE)
  if (cs != "oim") addr("grid", link, cs, "fit", "chi2 (e(chi2))", "", sval("fit", link, cs, "chi2"), ft[["wald_chi2"]])
}
grid <- do.call(rbind, rows)

# ---- The edge cases ---------------------------------------------------------
rows <- list()
se <- rd("stata_fracreg_edge_behavior.dta")
se$term <- canon(se$term)
pick <- function(case, model, link, se_type, wt, cl, tol) se[se$case == case & se$model == model & se$link == link & se$se_type == se_type &
                                                            se$weights == wt & se$cluster == cl & se$tol == tol, ]
fv <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
cv <- function(x, q, t) { v <- x$value[x$block == "coef" & x$quantity == q & x$term == t]; if (length(v)) v[1] else NA_real_ }
msgs <- function(x) paste(unique(x$strvalue[x$block == "msg" & grepl("^line|last_line", x$quantity)]), collapse = " | ")
etab <- list()
for (link in c("logit", "probit")) {
  re <- readRDS(file.path(refdir, paste0("r_fracreg_edge_", link, ".rds")))
  for (id in names(re$fits)) {
    f <- re$fits[[id]]
    fd <- pick(f$case, "fracreg", link, f$se_type, f$weights, f$cluster, "default")
    ft <- pick(f$case, "fracreg", link, f$se_type, f$weights, f$cluster, "tight")
    fm <- pick(f$case, "fracml", link, f$se_type, f$weights, f$cluster, "tight")
    stopifnot(nrow(ft) > 0, nrow(fm) > 0)
    terms <- f$coef$term
    ses <- vapply(terms, function(t) cv(ft, "se", t), 0)
    reached <- isTRUE(fv(ft, "rc") == 0) && isTRUE(fv(ft, "converged") == 1) && all(is.finite(ses) & ses > 0) &&
      isTRUE(abs(fv(ft, "ll") - f$ll) <= 1e-10 * abs(f$ll))
    judged <- if (reached) ft else fm
    jname <- if (reached) "fracreg" else "fracml"
    for (who in unique(c(jname, "fracml"))) {
      x <- if (who == "fracreg") ft else fm
      part <- if (who == jname) "edge (judged)" else "edge (fracml, also)"
      for (i in seq_along(terms)) for (q in c("b", "se", "z", "pvalue"))
        addr(part, link, id, who, q, terms[i], cv(x, q, terms[i]), f$coef[[q]][i])
      if (who == "fracreg" && f$weights == "none")
        for (i in seq_along(terms)) addr(part, link, id, who, "se_mb", terms[i], cv(x, "se_mb", terms[i]), f$coef$se_mb[i])
      addr(part, link, id, who, "ll", "", fv(x, "ll"), f$ll)
      addr(part, link, id, who, "N", "", fv(x, "N"), f$N, exact = TRUE)
      if (f$se_type == "cluster") addr(part, link, id, who, "N_clust", "", fv(x, "N_clust"), f$N_clust, exact = TRUE)
      om_s <- x$strvalue[x$block == "fit" & x$quantity == "omitted"][1]
      om_s <- if (is.na(om_s) || om_s == "") character(0) else sub("^o\\.", "", canon(strsplit(om_s, " ")[[1]]))
      rows[[length(rows) + 1]] <- data.frame(part = part, link = link, case = id, family = who, quantity = "omitted", term = "",
                                             stata = NA, r = NA, rel = NA, pass = identical(sort(om_s), sort(f$omitted)))
    }
    etab[[length(etab) + 1]] <- data.frame(
      link = link, id = id, theory = "exists",
      fracreg_default = sprintf("rc %s, converged %s, %s iterations, ll %.6f, max SE %.4g", fv(fd, "rc"), fv(fd, "converged"), fv(fd, "ic"),
                                fv(fd, "ll"), fv(fd, "max_se")),
      fracreg_tight = sprintf("rc %s, converged %s, %s iterations, ll %.6f, max SE %.4g", fv(ft, "rc"), fv(ft, "converged"), fv(ft, "ic"),
                              fv(ft, "ll"), fv(ft, "max_se")),
      fracreg_messages = msgs(ft),
      fracml = sprintf("converged %s, %s iterations + %s polish, standardized gradient %.1e, ll %.6f", fv(fm, "converged"), fv(fm, "ic"),
                       fv(fm, "polish_steps"), fv(fm, "std_gradient"), fv(fm, "ll")),
      r = sprintf("ll %.6f, max |b| %.4g, standardized gradient %.1e", f$ll, max(abs(f$coef$b)), f$standardized_gradient),
      fracreg_reaches_max = reached, judged = jname)
  }
}
# the cases without an estimate: fracreg's behavior only
for (link in c("logit", "probit")) for (cs in c("x_zero_int", "x_split", "x_split_noint", "f_zero", "f_one", "f_both", "comb")) {
  fd <- pick(cs, "fracreg", link, "robust", "none", "", "default")
  ft <- pick(cs, "fracreg", link, "robust", "none", "", "tight")
  etab[[length(etab) + 1]] <- data.frame(
    link = link, id = cs, theory = "infinite",
    fracreg_default = sprintf("rc %s, converged %s, %s iterations, ll %.6f, max SE %.4g", fv(fd, "rc"), fv(fd, "converged"), fv(fd, "ic"),
                              fv(fd, "ll"), fv(fd, "max_se")),
    fracreg_tight = sprintf("rc %s, converged %s, %s iterations, ll %.6f, max SE %.4g", fv(ft, "rc"), fv(ft, "converged"), fv(ft, "ic"),
                            fv(ft, "ll"), fv(ft, "max_se")),
    fracreg_messages = msgs(fd), fracml = "not fitted (no estimate)", r = "not fitted (no estimate)", fracreg_reaches_max = NA, judged = "")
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
write_csv_lf(grid, file.path(outdir, "41_compare_fractional_grid.csv"))
write_csv_lf(edge, file.path(outdir, "41_compare_fractional_edge.csv"))
write_csv_lf(et, file.path(outdir, "41_fractional_edge_table.csv"))
summ <- function(x, label) {
  cat(sprintf("\n==== %s: %d of %d pass, %d fail\n", label, sum(x$pass), nrow(x), sum(!x$pass)))
  for (lk in c("logit", "probit")) for (q in unique(paste(x$family, x$quantity))) {
    xx <- x[x$link == lk & paste(x$family, x$quantity) == q, ]
    if (!nrow(xx)) next
    cat(sprintf("  %-6s %-26s %5d values, %3d fail, largest rel %s\n", lk, q, nrow(xx), sum(!xx$pass),
                if (all(is.na(xx$rel))) "-" else sprintf("%.2e", max(xx$rel, na.rm = TRUE))))
  }
  if (any(!x$pass)) { cat("FAILURES:\n"); print(x[!x$pass, ], row.names = FALSE) }
}
summ(grid, "The reference grid (script 39 against script 40)")
summ(edge[edge$part == "edge (judged)", ], "The edge cases, judged Stata against R (FD3)")
summ(edge[edge$part == "edge (fracml, also)", ], "The edge cases, fracml against R where fracreg is judged")
cat("\n==== The edge-case table\n")
print(et, row.names = FALSE, right = FALSE)
cat("\ncases judged against fracml (fracreg does not reach the maximum):\n")
print(et[et$judged == "fracml", c("link", "id")], row.names = FALSE)
validation_lib_check("Script 41")
if (any(!grid$pass) || any(!edge$pass)) stop("A comparison failed")
