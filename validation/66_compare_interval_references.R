# 66_compare_interval_references.R
#
# Stata against R for the interval regression analysis (TOBIT_SPEC.md,
# Section 4, "Interval regression: scripts 62 to 67"), under the decision
# rule of CONVENTIONS 7 (relative difference at most 1e-6, with the absolute
# fallback 1e-8, or 1e-10 for p-values, when the R value is below 1e-6 in
# magnitude; counts exactly; off-diagonal covariances on the correlation
# scale, |V_Stata,ij - V_R,ij| / sqrt(V_R,ii V_R,jj) <= 1e-6). Run from the
# repository root with R 4.5.3 after scripts 62 to 65:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/66_compare_interval_references.R
#
# Reads   <refdir>/stata_limreg_interval.dta, <refdir>/r_limreg_interval_<data>_<case>.rds,
#         <refdir>/stata_limreg_interval_edge.dta, <refdir>/r_limreg_interval_edge.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/66_compare_interval_grid.csv, 66_compare_interval_edge.csv,
#         66_interval_edge_table.csv and 66_interval_behavior.csv (LF line
#         endings); <outdir> the folder named by RAIDERMETRICS_REF_DIR when it
#         is set, otherwise validation/output
#
# Parts:
#   the grid   every quantity of every case of scripts 64 and 65: coef (b,
#              se, z, pvalue, ll, ul), V, the scale, the fit statistics, the
#              Bound Summary, and every margin (b, se, V, at)
#   the edges  every judged case of script 63: limml against 63b's R
#              reference (b, se, z, pvalue, ll, N, N_clust, omitted terms);
#              intreg where it reaches the maximum, reported; ex_near (not
#              judged), reported
#   behavior   Stata's margins command against the analytic margins, and
#              intreg against limml (reported); the tools on every case
#              (the edge table), with 63b's classification
# The script stops after writing its outputs if a judged comparison fails.

source("validation/r_validation_lib.R")
validation_lib_use("Script 66", c("haven"))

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
p_quantities <- c("pvalue", "test_p")

rows <- list()
addr <- function(part, data, case, family, quantity, term, s, r, exact = FALSE) {
  pass <- if (exact) isTRUE(s == r) else parity_ok(s, r, p_value = quantity %in% p_quantities)
  rows[[length(rows) + 1]] <<- data.frame(part = part, data = data, case = case, family = family, quantity = quantity, term = term,
                                          stata = s, r = r, rel = if (exact) NA_real_ else reldiff(s, r), pass = pass)
}
addr_offdiag <- function(part, data, case, family, term, s, r, scale) {
  d <- if (is.na(s) || is.na(r) || !is.finite(scale) || scale <= 0) NA_real_ else abs(s - r) / scale
  rows[[length(rows) + 1]] <<- data.frame(part = part, data = data, case = case, family = family, quantity = "V (off-diagonal)",
                                          term = term, stata = s, r = r, rel = d, pass = isTRUE(d <= 1e-6))
}
addV <- function(part, data, case, family, Vr, sv) {
  for (a in rownames(Vr)) for (b in colnames(Vr)) {
    s <- sv(a, b)
    if (a == b) addr(part, data, case, family, "V", paste(a, b, sep = "|"), s, Vr[a, b])
    else addr_offdiag(part, data, case, family, paste(a, b, sep = "|"), s, Vr[a, b], sqrt(Vr[a, a] * Vr[b, b]))
  }
}

# ---- The grid ---------------------------------------------------------------
cases <- list(band = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"),
              mix = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"),
              cs = c("oim", "robust"))
sf <- rd("stata_limreg_interval.dta")
sf$term <- canon(sf$term); sf$col <- canon(sf$col)
beh <- list()
for (dn in names(cases)) {
  sval <- function(f, case, q, term = "", col = "") {
    v <- sf$value[sf$family == f & sf$model == dn & sf$case == case & sf$quantity == q & sf$term == term & sf$col == col]
    if (length(v) != 1) stop(sprintf("Stata value missing or repeated: %s %s %s %s %s %s", dn, f, case, q, term, col))
    v
  }
  for (cs in cases[[dn]]) {
    r <- readRDS(file.path(refdir, paste0("r_limreg_interval_", dn, "_", cs, ".rds")))
    tb <- r$coef
    for (i in seq_len(nrow(tb))) for (q in c("b", "se", "z", "pvalue", "ll", "ul"))
      addr("grid", dn, cs, "coef", q, tb$term[i], sval("coef", cs, q, tb$term[i]), tb[[q]][i])
    addV("grid", dn, cs, "vcov", r$V, function(a, b) sval("vcov", cs, "V", a, b))
    for (q in names(r$scale)) addr("grid", dn, cs, "scale", q, "sigma", sval("scale", cs, q, "sigma"), r$scale[[q]])
    for (q in names(r$fit)) {
      if (q == "N_clust" && is.na(r$fit[[q]])) next
      addr("grid", dn, cs, "fit", q, "", sval("fit", cs, q), r$fit[[q]], exact = q %in% c("N", "N_clust", "test_df", "ic_df"))
    }
    for (g in c("exact", "interval", "no_lower", "no_upper")) {
      addr("grid", dn, cs, "summary", "n", g, sval("summary", cs, "n", g), r$summary[[paste0(g, "_n")]], exact = TRUE)
      addr("grid", dn, cs, "summary", "wshare", g, sval("summary", cs, "wshare", g), r$summary[[paste0(g, "_wshare")]])
    }
    for (mn in names(r$margins)) {
      m <- r$margins[[mn]]; fam <- paste0("m_", mn)
      for (i in seq_len(nrow(m$est))) for (q in c("b", "se"))
        addr("grid", dn, cs, fam, q, m$est$term[i], sval(fam, cs, q, m$est$term[i]), m$est[[q]][i])
      addV("grid", dn, cs, fam, m$V, function(a, b) sval(fam, cs, "V", a, b))
      if (!is.null(m$at)) for (a in names(m$at)) addr("grid", dn, cs, fam, "at", a, sval(fam, cs, "at", a), m$at[[a]])
      if (!startsWith(mn, "two_") || endsWith(mn, "_avg")) next
      bf <- paste0("mbeh_", mn)
      for (i in seq_len(nrow(m$est))) for (q in c("b", "se")) {
        v <- sf$value[sf$family == bf & sf$model == dn & sf$case == cs & sf$quantity == q & sf$term == m$est$term[i]]
        if (length(v) == 1) beh[[length(beh) + 1]] <- data.frame(data = dn, case = cs, item = paste("margins command", mn, q), term = m$est$term[i],
                                                                 stata = v, r = m$est[[q]][i], rel = abs(v - m$est[[q]][i]) / max(abs(m$est[[q]][i]), 1e-300))
      }
    }
    for (q in c("mreldif_b_command", "reldif_ll_command", "command_rc", "command_converged", "command_chi2type", "command_N_unc", "command_N_lc",
                "command_N_rc", "command_N_int", "std_gradient", "polish_steps")) {
      v <- sf[sf$family == "behavior" & sf$model == dn & sf$case == cs & sf$quantity == q, ]
      beh[[length(beh) + 1]] <- data.frame(data = dn, case = cs, item = q, term = v$strvalue[1], stata = v$value[1], r = NA, rel = NA)
    }
  }
}
grid <- do.call(rbind, rows)
behd <- do.call(rbind, beh)

# ---- The edge cases ---------------------------------------------------------
rows <- list()
se <- rd("stata_limreg_interval_edge.dta")
se$term <- canon(se$term)
re <- readRDS(file.path(refdir, "r_limreg_interval_edge.rds"))
cls <- re$classification
fv <- function(cs, tool, tol, q) { v <- se$value[se$case == cs & se$tool == tool & se$tol == tol & se$block == "fit" & se$quantity == q]; if (length(v)) v[1] else NA_real_ }
cv <- function(cs, tool, tol, q, t) { v <- se$value[se$case == cs & se$tool == tool & se$tol == tol & se$block == "coef" & se$quantity == q & se$term == t]; if (length(v)) v[1] else NA_real_ }
spec <- function(cs, q) se[se$case == cs & se$block == "spec" & se$quantity == q, ]
msgs <- function(cs, tol) paste(unique(se$strvalue[se$case == cs & se$tool == "intreg" & se$tol == tol & se$block == "msg"]), collapse = " | ")
desc <- function(cs, tol) if (is.na(fv(cs, "intreg", tol, "rc"))) "not run" else
  sprintf("rc %s, converged %s, ll %.8g, max |b| %.4g, rank V %s", fv(cs, "intreg", tol, "rc"), fv(cs, "intreg", tol, "converged"),
          fv(cs, "intreg", tol, "ll"), fv(cs, "intreg", tol, "max_abs_b"), fv(cs, "intreg", tol, "rank_V"))
etab <- list()
for (cs in cls$case) {
  judged <- isTRUE(spec(cs, "judged")$value[1] == 1)
  f <- re$fits[[cs]]
  part <- if (judged) "edge (judged)" else "edge (reported)"
  if (!is.null(f) && !is.na(fv(cs, "limml", "tight", "rc")) && fv(cs, "limml", "tight", "rc") == 0) {
    for (t in f$coef$term) for (q in c("b", "se", "z", "pvalue")) addr(part, "edge", cs, "limml", q, t, cv(cs, "limml", "tight", q, t), f$coef[[q]][f$coef$term == t])
    addr(part, "edge", cs, "limml", "ll", "", fv(cs, "limml", "tight", "ll"), f$ll)
    addr(part, "edge", cs, "limml", "N", "", fv(cs, "limml", "tight", "N"), f$N, exact = TRUE)
    if (f$se_type == "cluster") addr(part, "edge", cs, "limml", "N_clust", "", fv(cs, "limml", "tight", "N_clust"), f$N_clust, exact = TRUE)
    om_s <- se$strvalue[se$case == cs & se$tool == "limml" & se$quantity == "omitted"][1]
    om_s <- if (is.na(om_s) || om_s == "") character(0) else sub("^o\\.", "", canon(strsplit(om_s, " ")[[1]]))
    rows[[length(rows) + 1]] <- data.frame(part = part, data = "edge", case = cs, family = "limml", quantity = "omitted", term = "",
                                           stata = NA, r = NA, rel = NA, pass = identical(sort(om_s), sort(f$omitted)))
    reached <- isTRUE(fv(cs, "intreg", "tight", "rc") == 0) && isTRUE(fv(cs, "intreg", "tight", "converged") == 1) &&
      isTRUE(abs(fv(cs, "intreg", "tight", "ll") - f$ll) <= 1e-10 * abs(f$ll))
    if (reached) for (t in setdiff(f$coef$term, "lnsigma")) for (q in c("b", "se"))
      addr("edge (intreg, reported)", "edge", cs, "intreg", q, t, cv(cs, "intreg", "tight", q, t), f$coef[[q]][f$coef$term == t])
  }
  cr <- cls[cls$case == cs, ]
  etab[[length(etab) + 1]] <- data.frame(case = cs, code = cr$code, judged = judged, intreg_tight = desc(cs, "tight"), intreg_default = desc(cs, "default"),
                                         intreg_messages = msgs(cs, "tight"),
                                         limml = if (is.na(fv(cs, "limml", "tight", "rc"))) "not fitted" else
                                           sprintf("converged %s, std gradient %.1e, ll %.10g", fv(cs, "limml", "tight", "converged"),
                                                   fv(cs, "limml", "tight", "std_gradient"), fv(cs, "limml", "tight", "ll")),
                                         r = if (is.null(f)) "not fitted" else sprintf("converged %s, ll %.10g, std gradient %.1e", f$converged, f$ll,
                                                                                       f$standardized_gradient),
                                         program = cr$lp, d_h = cr$dh, D_rel = cr$D_rel)
}
edge <- do.call(rbind, rows)
et <- do.call(rbind, etab)

# ---- Report -----------------------------------------------------------------
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(grid, file.path(outdir, "66_compare_interval_grid.csv"))
write_csv_lf(edge, file.path(outdir, "66_compare_interval_edge.csv"))
write_csv_lf(et, file.path(outdir, "66_interval_edge_table.csv"))
write_csv_lf(behd, file.path(outdir, "66_interval_behavior.csv"))
summ <- function(x, label) {
  cat(sprintf("\n==== %s: %d of %d pass, %d fail\n", label, sum(x$pass), nrow(x), sum(!x$pass)))
  for (dn in unique(x$data)) for (q in unique(paste(sub("^m_(two|lower|upper)_.*", "m_\\1", x$family), x$quantity))) {
    xx <- x[x$data == dn & paste(sub("^m_(two|lower|upper)_.*", "m_\\1", x$family), x$quantity) == q, ]
    if (!nrow(xx)) next
    cat(sprintf("  %-5s %-28s %5d values, %3d fail, largest rel %s\n", dn, q, nrow(xx), sum(!xx$pass),
                if (all(is.na(xx$rel))) "-" else sprintf("%.2e", max(xx$rel, na.rm = TRUE))))
  }
  if (any(!x$pass)) { cat("FAILURES:\n"); print(head(x[!x$pass, ], 40), row.names = FALSE) }
}
summ(grid, "The reference grid (script 64 against script 65)")
summ(edge[edge$part == "edge (judged)", ], "The edge cases, limml against R (judged)")
summ(edge[edge$part != "edge (judged)", ], "The edge cases, reported (intreg where it reaches the maximum; ex_near)")
cat("\n==== Behavior (reported): Stata's margins command against the analytic margins\n")
bm <- behd[grepl("^margins command", behd$item), ]
if (nrow(bm)) {
  agg <- aggregate(rel ~ data + item, data = bm, FUN = max)
  print(agg[order(-agg$rel), ][1:min(12, nrow(agg)), ], row.names = FALSE, digits = 3)
}
print(behd[behd$item %in% c("mreldif_b_command", "command_rc", "command_chi2type"), c("data", "case", "item", "term", "stata")], row.names = FALSE)
cat("\n==== The classification (script 63b, asserted there)\n")
print(cls[, c("case", "stata_code", "code", "n_used", "lp", "dh", "D_rel")], row.names = FALSE)
cat("\n==== The edge-case table\n")
print(et[, c("case", "code", "intreg_tight", "intreg_default", "limml")], row.names = FALSE, right = FALSE)
validation_lib_check("Script 66")
if (any(!grid$pass) || any(!edge$pass[edge$part == "edge (judged)"])) stop("A comparison failed")
