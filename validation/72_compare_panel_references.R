# 72_compare_panel_references.R
#
# Stata against R for the Panel Regression analysis, under the decision rule
# of CONVENTIONS 7 (PANEL_SPEC.md, Section 4): the reference grid (script 70
# against script 71) and the edge cases (script 69 against script 69b). Run
# from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/72_compare_panel_references.R
#
# Reads   <refdir>/stata_panel.dta, <refdir>/r_panel_<data>_<case>.rds,
#         <refdir>/stata_panel_edge_behavior.dta, <refdir>/r_panel_edge.rds;
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference
# Writes  <outdir>/72_compare_panel_grid.csv, 72_compare_panel_edge.csv and
#         72_panel_behavior.csv (LF line endings); <outdir> the folder named
#         by RAIDERMETRICS_REF_DIR when it is set, otherwise validation/output
#
# The rule: a value passes when its relative difference from the R reference
# is at most 1e-6, or, when the reference is below 1e-6 in magnitude, when
# the absolute difference is at most 1e-8 (1e-10 for p-values); counts (N,
# units, clusters, df, ranks, the panel summary's counts) must agree
# exactly. Off-diagonal covariances pass when |Stata - R| / sqrt(V_ii V_jj)
# <= 1e-6, R's diagonal (CONVENTIONS 7). Stata's base levels and omitted
# terms are not values; R's omitted terms must be among Stata's. Reported,
# not judged (72_panel_behavior.csv): the edge cases' return codes, hausman
# plain and sigmaless, xtreg, re without sa, and the robust Hausman test
# beside the clustered Mundlak test (PANEL_SPEC.md, P1-D7).

source("validation/r_validation_lib.R")
validation_lib_use("Script 72", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
rd <- function(f) { x <- as.data.frame(haven::read_dta(file.path(refdir, f))); x$strvalue <- as.character(x$strvalue); x }

counts <- c("N", "N_g", "N_clust", "df_r", "df_m", "df_b", "df_a", "df", "g_min", "g_max", "units", "gaps", "singletons", "T_min", "T_max",
            "haus_df", "haus_rank", "hr_df", "df_mundlak")
pq <- c("pvalue", "p", "p_f", "p_mundlak", "haus_p", "hr_p", "lm_p")
rows <- list()
judge <- function(part, data, case, family, quantity, term, s, r) {
  exact <- quantity %in% counts
  if (is.na(s) || is.na(r)) { pass <- FALSE; rel <- NA_real_ }
  else if (exact) { pass <- isTRUE(abs(s - r) < 1e-9); rel <- abs(s - r) }
  else if (abs(r) < 1e-6) { rel <- abs(s - r); pass <- rel <= (if (quantity %in% pq) 1e-10 else 1e-8) }
  else { rel <- abs(s - r) / abs(r); pass <- rel <= 1e-6 }
  rows[[length(rows) + 1]] <<- data.frame(part = part, data = data, case = case, family = family, quantity = quantity, term = term,
                                          stata = s, r = r, diff = rel, pass = pass)
}
judgeV <- function(part, data, case, Vr, sv) {
  for (a in rownames(Vr)) for (b in colnames(Vr)) {
    s <- sv(a, b)
    if (a == b) judge(part, data, case, "vcov", "V", paste(a, b, sep = "|"), s, Vr[a, b])
    else {
      dd <- if (is.na(s)) NA_real_ else abs(s - Vr[a, b]) / sqrt(Vr[a, a] * Vr[b, b])
      rows[[length(rows) + 1]] <<- data.frame(part = part, data = data, case = case, family = "vcov", quantity = "V (off-diagonal)",
                                              term = paste(a, b, sep = "|"), stata = s, r = Vr[a, b], diff = dd, pass = isTRUE(dd <= 1e-6))
    }
  }
}

# The grid ----------------------------------------------------------------------
st <- rd("stata_panel.dta")
cases <- c("pool_model", "pool_cluster", "pool_pw", "pool2_cluster", "pool2_pw", "fe_model", "fe_cluster", "fe_pw", "fe2_model",
           "fe2_cluster", "fe2_pw", "re_model", "re_cluster", "re2_model", "re2_cluster", "cre_model", "cre_cluster", "cre2_model",
           "cre2_cluster", "be_model", "fd_model", "fd_cluster", "fd_pw", "fd2_cluster", "fd2_pw")
beh <- list()
for (D in c("b", "u")) {
  sp <- st[st$data == D & st$case == "panel", ]
  for (cs in cases) {
    r <- readRDS(file.path(refdir, sprintf("r_panel_%s_%s.rds", D, cs)))
    s <- st[st$data == D & st$case == cs, ]
    sc <- s[s$family == "coef", ]
    sval <- function(q, t) { v <- sc$value[sc$quantity == q & sc$term == t]; if (length(v)) v[1] else NA_real_ }
    dropped <- unique(sc$term[sc$quantity == "b" & grepl("^[0-9]*(b|o|bo|ob)\\.|^o\\.", sc$term)])
    stat_q <- if (any(sc$quantity == "z")) "z" else "t"
    for (i in seq_len(nrow(r$coef))) {
      t <- r$coef$term[i]
      for (q in c("b", "se", "pvalue", "ll", "ul")) judge("grid", D, cs, "coef", q, t, sval(q, t), r$coef[[q]][i])
      judge("grid", D, cs, "coef", stat_q, t, sval(stat_q, t), r$coef$stat[i])
      if (stat_q == "t") judge("grid", D, cs, "coef", "df", t, sval("df", t), r$coef$df[i])
    }
    sv <- s[s$family == "vcov", ]
    judgeV("grid", D, cs, r$V, function(a, b) { v <- sv$value[sv$term == a & sv$col == b]; if (length(v)) v[1] else NA_real_ })
    sf <- s[s$family %in% c("fit", "test"), ]
    for (q in names(r$fit)) if (!is.na(r$fit[[q]])) judge("grid", D, cs, "fit", q, "", { v <- sf$value[sf$quantity == q]; if (length(v)) v[1] else NA_real_ }, r$fit[[q]])
    for (q in names(r$test)) judge("grid", D, cs, "test", q, "", { v <- sf$value[sf$quantity == q]; if (length(v)) v[1] else NA_real_ }, r$test[[q]])
    beh[[length(beh) + 1]] <- data.frame(part = "grid", data = D, case = cs, what = "omitted terms",
                                         value = paste0("Stata: ", paste(dropped, collapse = " "), "; R: ", paste(r$omitted, collapse = " ")))
    if (cs == "fe_model") for (q in c("units", "N", "T_min", "T_mean", "T_max", "gaps", "singletons"))
      judge("grid", D, "panel", "panel", q, "", { v <- sp$value[sp$quantity == q]; if (length(v)) v[1] else NA_real_ }, r$panel[[q]])
  }
  g <- function(cs, q, fam = c("fit", "test", "behavior")) { v <- st$value[st$data == D & st$case == cs & st$quantity == q & st$family %in% fam]; if (length(v)) v[1] else NA_real_ }
  beh[[length(beh) + 1]] <- data.frame(part = "grid", data = D, case = "re_cluster / cre_cluster", what = "robust Hausman and clustered Mundlak (P1-D7)",
                                       value = sprintf("one-way %.10f (df %g) and %.10f (df %g); two-way %.10f (df %g) and %.10f (df %g)",
                                                       g("re_cluster", "hr_chi2"), g("re_cluster", "hr_df"), g("cre_cluster", "chi2_mundlak"), g("cre_cluster", "df_mundlak"),
                                                       g("re2_cluster", "hr_chi2"), g("re2_cluster", "hr_df"), g("cre2_cluster", "chi2_mundlak"), g("cre2_cluster", "df_mundlak")))
  beh[[length(beh) + 1]] <- data.frame(part = "grid", data = D, case = "re_model", what = "hausman fe re: plain, sigmamore, sigmaless",
                                       value = sprintf("%.10f, %.10f, %.10f", g("re_model", "haus_plain_chi2"), g("re_model", "haus_chi2"), g("re_model", "haus_less_chi2")))
  beh[[length(beh) + 1]] <- data.frame(part = "grid", data = D, case = "re_model", what = "sigma_u: xtreg, re sa; xtreg, re (default)",
                                       value = sprintf("%.10f; %.10f", g("re_model", "sigma_u"), g("re_model", "default_sigma_u")))
  beh[[length(beh) + 1]] <- data.frame(part = "grid", data = D, case = "re_model / cre_model", what = "sigma_u: re sa and cre sa",
                                       value = sprintf("%.10f and %.10f", g("re_model", "sigma_u"), g("cre_model", "sigma_u")))
}

# The edge cases ----------------------------------------------------------------
se <- rd("stata_panel_edge_behavior.dta")
re <- readRDS(file.path(refdir, "r_panel_edge.rds"))
for (key in names(re$fits)) {
  cf <- strsplit(key, ":")[[1]]; s <- se[se$case == cf[1] & se$fit == cf[2], ]
  x <- re$fits[[key]]
  if (!is.null(x$b)) {
    for (t in names(x$b)) judge("edge", "", key, "coef", "b", t, { v <- s$value[s$quantity == "b" & s$term == t]; if (length(v)) v[1] else NA_real_ }, x$b[[t]])
    judgeV("edge", "", key, x$V, function(a, b) { v <- s$value[s$quantity == "V" & s$term == a & s$col == b]; if (length(v)) v[1] else NA_real_ })
  }
  for (q in names(x$stats)) {
    if (q %in% c("su2_raw", "period", "lm_formula")) next
    sq <- if (cf[2] == "xttest0") q else q
    judge("edge", "", key, "stats", q, "", { v <- s$value[s$quantity == sq]; if (length(v)) v[1] else NA_real_ }, x$stats[[q]])
  }
}
for (k in unique(paste(se$case, se$fit, sep = ":"))) {
  cf <- strsplit(k, ":")[[1]]; s <- se[se$case == cf[1] & se$fit == cf[2], ]
  rc <- s$value[s$quantity == "rc"]; n <- s$value[s$quantity == "N"]
  beh[[length(beh) + 1]] <- data.frame(part = "edge", data = "", case = k, what = "return code, N",
                                       value = sprintf("rc %s; N %s", if (length(rc)) rc[1] else "", if (length(n)) n[1] else ""))
}

cmp <- do.call(rbind, rows); bh <- do.call(rbind, beh)
w <- function(x, f) { con <- file(file.path(outdir, f), open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
w(cmp[cmp$part == "grid", ], "72_compare_panel_grid.csv"); w(cmp[cmp$part == "edge", ], "72_compare_panel_edge.csv"); w(bh, "72_panel_behavior.csv")
for (pt in c("grid", "edge")) {
  x <- cmp[cmp$part == pt, ]
  cat(sprintf("%s: %d values, %d pass, %d fail; largest relative difference %.3g\n", pt, nrow(x), sum(x$pass), sum(!x$pass),
              max(x$diff[x$quantity != "V (off-diagonal)" & !(x$quantity %in% counts)], na.rm = TRUE)))
  if (any(!x$pass)) print(utils::head(x[!x$pass, ], 30), row.names = FALSE)
}
cat("\nbehavior:\n"); for (i in seq_len(nrow(bh))) cat(sprintf("  %-4s %-2s %-26s %-44s %s\n", bh$part[i], bh$data[i], bh$case[i], bh$what[i], bh$value[i]))
validation_lib_check("Script 72")
