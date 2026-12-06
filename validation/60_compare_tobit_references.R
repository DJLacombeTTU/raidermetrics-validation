# 60_compare_tobit_references.R
#
# Stata against R for the Tobit and truncated regression analyses, under the
# decision rule of CONVENTIONS 7 (TOBIT_SPEC.md, Section 4, "Decision
# rule"): the reference grid (script 58 against script 59) and the edge cases
# (script 57 against script 57b). Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/60_compare_tobit_references.R
#
# Reads   <refdir>/stata_limreg_{tobit,truncated}.dta, <refdir>/r_limreg_<model>_<case>.rds,
#         <refdir>/stata_limreg_edge_behavior.dta, <refdir>/r_limreg_edge.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/60_compare_tobit_grid.csv, <outdir>/60_compare_tobit_edge.csv,
#         <outdir>/60_tobit_edge_table.csv and <outdir>/60_tobit_behavior.csv
#         (LF line endings); <outdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/output
#
# The rule: a value passes when its relative difference from the R reference
# is at most 1e-6, or, when the reference is below 1e-6 in magnitude, when
# the absolute difference is at most 1e-8 (1e-10 for p-values); counts (N,
# the clusters, df) must agree exactly. Off-diagonal elements of a covariance
# matrix pass when |Stata - R| / sqrt(V_ii V_jj) <= 1e-6, on the correlation
# scale with R's diagonal (CONVENTIONS 7). Stata's base levels (b = 0) and
# omitted terms are not values; the omitted terms must be the same.
#
# The grid: Stata's reference is limml's polished fit and the margins
# computed in Mata (script 58). The edge cases: Stata's judged reference is
# limml's fit in every case whose estimate exists; the command's own tight
# fit is compared too where it reaches the maximum (rc 0, converged, its ll
# within 1e-10 relative of R's), for the coefficients of x'b only (its scale
# parameter is var(e.y) or sigma), and reported, not judged: truncreg stops
# short of the maximum (TOBIT_SPEC.md, Section 4, "Notes on references").
# Reported, not judged: Stata's margins command on the command's own fit
# (numerical derivatives; T0) against the R margins, and the command's b
# against the polished b (60_tobit_behavior.csv).

source("validation/r_validation_lib.R")
validation_lib_use("Script 60", c("haven"))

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
addV <- function(part, model, case, family, Vr, sv) {
  for (a in rownames(Vr)) for (b in colnames(Vr)) {
    s <- sv(a, b)
    if (a == b) addr(part, model, case, family, "V", paste(a, b, sep = "|"), s, Vr[a, b])
    else addr_offdiag(part, model, case, family, paste(a, b, sep = "|"), s, Vr[a, b], sqrt(Vr[a, a] * Vr[b, b]))
  }
}

# ---- The grid ---------------------------------------------------------------
cases <- list(tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
              truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster", "two_oim", "two_robust"))
beh <- list()
for (model in names(cases)) {
  sf <- rd(paste0("stata_limreg_", model, ".dta"))
  sf$term <- canon(sf$term); sf$col <- canon(sf$col)
  sval <- function(f, case, q, term = "", col = "") {
    v <- sf$value[sf$family == f & sf$case == case & sf$quantity == q & sf$term == term & sf$col == col]
    if (length(v) != 1) stop(sprintf("Stata value missing or repeated: %s %s %s %s %s %s", model, f, case, q, term, col))
    v
  }
  for (cs in cases[[model]]) {
    r <- readRDS(file.path(refdir, paste0("r_limreg_", model, "_", cs, ".rds")))
    tb <- r$coef
    for (i in seq_len(nrow(tb))) for (q in c("b", "se", "z", "pvalue", "ll", "ul"))
      addr("grid", model, cs, "coef", q, tb$term[i], sval("coef", cs, q, tb$term[i]), tb[[q]][i])
    addV("grid", model, cs, "vcov", r$V, function(a, b) sval("vcov", cs, "V", a, b))
    for (q in names(r$scale)) addr("grid", model, cs, "scale", q, "sigma", sval("scale", cs, q, "sigma"), r$scale[[q]])
    for (q in names(r$fit)) {
      if (q == "N_clust" && is.na(r$fit[[q]])) next
      addr("grid", model, cs, "fit", q, "", sval("fit", cs, q), r$fit[[q]], exact = q %in% c("N", "N_clust", "test_df", "ic_df"))
    }
    if (model == "tobit") {
      for (g in c("left", "uncensored", "right")) {
        addr("grid", model, cs, "summary", "n", g, sval("summary", cs, "n", g), r$summary[[paste0(g, "_n")]], exact = TRUE)
        addr("grid", model, cs, "summary", "wshare", g, sval("summary", cs, "wshare", g), r$summary[[paste0(g, "_wshare")]])
      }
    } else for (q in names(r$summary)) addr("grid", model, cs, "summary", q, "", sval("summary", cs, q), r$summary[[q]], exact = q == "N")
    for (mn in names(r$margins)) {
      m <- r$margins[[mn]]; fam <- paste0("m_", mn)
      for (i in seq_len(nrow(m$est))) for (q in c("b", "se"))
        addr("grid", model, cs, fam, q, m$est$term[i], sval(fam, cs, q, m$est$term[i]), m$est[[q]][i])
      addV("grid", model, cs, fam, m$V, function(a, b) sval(fam, cs, "V", a, b))
      if (!is.null(m$at)) for (a in names(m$at)) addr("grid", model, cs, fam, "at", a, sval(fam, cs, "at", a), m$at[[a]])
      # Stata's margins command, as behavior
      bf <- paste0("mbeh_", mn)
      if (endsWith(mn, "_avg")) next
      for (i in seq_len(nrow(m$est))) for (q in c("b", "se")) {
        v <- sf$value[sf$family == bf & sf$case == cs & sf$quantity == q & sf$term == m$est$term[i]]
        if (length(v) == 1) beh[[length(beh) + 1]] <- data.frame(model = model, case = cs, item = paste("margins command", mn, q), term = m$est$term[i],
                                                                 stata = v, r = m$est[[q]][i], rel = abs(v - m$est[[q]][i]) / max(abs(m$est[[q]][i]), 1e-300))
      }
    }
    for (q in c("mreldif_b_command", "reldif_ll_command", "command_rc", "command_converged", "std_gradient", "polish_steps"))
      beh[[length(beh) + 1]] <- data.frame(model = model, case = cs, item = q, term = "", stata = sval("behavior", cs, q), r = NA, rel = NA)
  }
}
grid <- do.call(rbind, rows)
behd <- do.call(rbind, beh)

# ---- The edge cases ---------------------------------------------------------
rows <- list()
se <- rd("stata_limreg_edge_behavior.dta")
se$term <- canon(se$term)
re <- readRDS(file.path(refdir, "r_limreg_edge.rds"))
pick <- function(case, model, cmd, se_type, wt, cl, tol) se[se$case == case & se$model == model & se$cmd == cmd & se$se_type == se_type &
                                                             se$weights == wt & se$cluster == cl & se$tol == tol, ]
fv <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
cv <- function(x, q, t) { v <- x$value[x$block == "coef" & x$quantity == q & x$term == t]; if (length(v)) v[1] else NA_real_ }
msgs <- function(x) paste(unique(x$strvalue[x$block == "msg" & grepl("^line|last_line", x$quantity)]), collapse = " | ")
desc <- function(x) if (!nrow(x)) "not run" else sprintf("rc %s, converged %s, ll %.6f, max |b| %.4g, rank V %s", fv(x, "rc"), fv(x, "converged"),
                                                         fv(x, "ll"), fv(x, "max_abs_b"), fv(x, "rank_V"))
etab <- list()
for (id in names(re$fits)) {
  f <- re$fits[[id]]
  cmd <- if (f$model == "tobit") "tobit" else "truncreg"
  fm <- pick(f$case, f$model, "limml", f$se_type, f$weights, f$cluster, "tight")
  ft <- pick(f$case, f$model, cmd, f$se_type, f$weights, f$cluster, "tight")
  fd <- pick(f$case, f$model, cmd, f$se_type, f$weights, f$cluster, "default")
  stopifnot(nrow(fm) > 0)
  terms <- f$coef$term
  for (t in terms) for (q in c("b", "se", "z", "pvalue")) addr("edge (judged)", f$model, id, "limml", q, t, cv(fm, q, t), f$coef[[q]][f$coef$term == t])
  addr("edge (judged)", f$model, id, "limml", "ll", "", fv(fm, "ll"), f$ll)
  addr("edge (judged)", f$model, id, "limml", "N", "", fv(fm, "N"), f$N, exact = TRUE)
  if (f$se_type == "cluster") addr("edge (judged)", f$model, id, "limml", "N_clust", "", fv(fm, "N_clust"), f$N_clust, exact = TRUE)
  om_s <- fm$strvalue[fm$block == "fit" & fm$quantity == "omitted"][1]
  om_s <- if (is.na(om_s) || om_s == "") character(0) else sub("^o\\.", "", canon(strsplit(om_s, " ")[[1]]))
  rows[[length(rows) + 1]] <- data.frame(part = "edge (judged)", model = f$model, case = id, family = "limml", quantity = "omitted", term = "",
                                         stata = NA, r = NA, rel = NA, pass = identical(sort(om_s), sort(f$omitted)))
  reached <- nrow(ft) > 0 && isTRUE(fv(ft, "rc") == 0) && isTRUE(fv(ft, "converged") == 1) && isTRUE(abs(fv(ft, "ll") - f$ll) <= 1e-10 * abs(f$ll))
  if (reached) for (t in setdiff(terms, "lnsigma")) for (q in c("b", "se"))
    addr("edge (command, reported)", f$model, id, cmd, q, t, cv(ft, q, t), f$coef[[q]][f$coef$term == t])
  etab[[length(etab) + 1]] <- data.frame(model = f$model, id = id, theory = "exists", command_default = desc(fd), command_tight = desc(ft),
                                         command_messages = msgs(ft), limml = sprintf("converged %s, std gradient %.1e, ll %.6f", fv(fm, "converged"),
                                         fv(fm, "std_gradient"), fv(fm, "ll")), r = sprintf("ll %.6f, sigma %.6g, std gradient %.1e", f$ll,
                                         exp(f$coef$b[f$coef$term == "lnsigma"]), f$standardized_gradient), command_reaches_max = reached)
}
# the cases without an estimate and the rejections: the commands' behavior only
nonex <- unique(se[se$block == "fit" & se$quantity == "exists" & (is.na(se$value) | se$value == 0), c("case", "model")])
for (i in seq_len(nrow(nonex))) {
  x <- se[se$case == nonex$case[i] & se$model == nonex$model[i] & se$cmd != "limml", ]
  for (tl in c("default", "tight")) {
    xx <- x[x$tol == tl, ]
    if (!nrow(xx)) next
    for (key in unique(paste(xx$se_type, xx$weights, xx$cluster))) {
      xk <- xx[paste(xx$se_type, xx$weights, xx$cluster) == key, ]
      ex <- unique(xk$value[xk$block == "fit" & xk$quantity == "exists"])[1]
      etab[[length(etab) + 1]] <- data.frame(model = nonex$model[i], id = paste(nonex$case[i], key, tl, sep = "|"),
                                             theory = if (is.na(ex)) "rejected by the module" else "no maximum",
                                             command_default = if (tl == "default") desc(xk) else "", command_tight = if (tl == "tight") desc(xk) else "",
                                             command_messages = msgs(xk), limml = "not fitted", r = "not fitted", command_reaches_max = NA)
    }
  }
}
edge <- do.call(rbind, rows)
et <- do.call(rbind, etab)

# ---- Report -----------------------------------------------------------------
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(grid, file.path(outdir, "60_compare_tobit_grid.csv"))
write_csv_lf(edge, file.path(outdir, "60_compare_tobit_edge.csv"))
write_csv_lf(et, file.path(outdir, "60_tobit_edge_table.csv"))
write_csv_lf(behd, file.path(outdir, "60_tobit_behavior.csv"))
summ <- function(x, label) {
  cat(sprintf("\n==== %s: %d of %d pass, %d fail\n", label, sum(x$pass), nrow(x), sum(!x$pass)))
  for (md in unique(x$model)) for (q in unique(paste(x$family, x$quantity))) {
    xx <- x[x$model == md & paste(x$family, x$quantity) == q, ]
    if (!nrow(xx)) next
    cat(sprintf("  %-9s %-30s %5d values, %3d fail, largest rel %s\n", md, q, nrow(xx), sum(!xx$pass),
                if (all(is.na(xx$rel))) "-" else sprintf("%.2e", max(xx$rel, na.rm = TRUE))))
  }
  if (any(!x$pass)) { cat("FAILURES:\n"); print(head(x[!x$pass, ], 40), row.names = FALSE) }
}
summ(grid, "The reference grid (script 58 against script 59)")
summ(edge[edge$part == "edge (judged)", ], "The edge cases, limml against R")
summ(edge[edge$part == "edge (command, reported)", ], "The edge cases, the command against R where it reaches the maximum (reported)")
cat("\n==== Behavior (reported): Stata's margins command against the R margins, and the command against limml\n")
bm <- behd[grepl("^margins command", behd$item), ]
if (nrow(bm)) {
  agg <- aggregate(rel ~ model + item, data = bm, FUN = max)
  print(agg[order(-agg$rel), ][1:min(20, nrow(agg)), ], row.names = FALSE, digits = 3)
}
print(behd[behd$item %in% c("mreldif_b_command", "command_rc"), c("model", "case", "item", "stata")], row.names = FALSE)
cat("\n==== The classification (script 57b, asserted there)\n")
print(re$classification, row.names = FALSE)
cat("\n==== The edge-case table\n")
print(et, row.names = FALSE, right = FALSE)
validation_lib_check("Script 60")
if (any(!grid$pass) || any(!edge$pass[edge$part == "edge (judged)"])) stop("A comparison failed")
