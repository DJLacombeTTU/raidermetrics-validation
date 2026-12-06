# 24_compare_ordinal_references.R
#
# Compares the Stata references (script 22) with the R references (script 23)
# for the ordered regression analysis, under the decision rule of
# CONVENTIONS.md, Section 7, and ORDINAL_SPEC.md, Section 4. The rule is fixed
# here before the first run.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/24_compare_ordinal_references.R
#
# Reads  validation/reference/stata_ordreg_<family>.dta (ten files) and
#        validation/reference/r_ordreg_<data>_<model>_<link>_<case>.rds (32 files)
# Writes validation/output/24_compare_ordinal_references.csv (LF endings): every
#        compared value with both references, the differences, the rule
#        applied and the verdict; and the skipped values with the reason
#        validation/output/24_compare_ordinal_gologit2.csv (LF endings): the
#        reported-only gologit2 cross-check, against the ml reference and R
#        validation/output/24_compare_ordinal_mem_margins.csv (LF endings):
#        the ml reference's margins MEMs (reported only), against its nlcom
#        MEMs and R
#        With RAIDERMETRICS_REF_DIR set, it reads the reference files from that
#        folder and writes the three CSVs there too (a rerun, which leaves the
#        committed files untouched).
# Validation-only dependency: haven (not in DESCRIPTION).
#
# Decision rule (fixed before any comparison is run)
#   Relative: |R - Stata| / |Stata| <= 1e-6.
#   Absolute fallback, only when |Stata| < 1e-6: |R - Stata| <= 1e-8, or
#     <= 1e-10 for p-values (quantities pvalue and p).
#   Exact: counts and integers (N, N_clust, df_m, rank, k_cat, df) must be
#     equal.
#   A value missing in one reference and present in the other fails. A value
#     missing in both passes as "both missing" (the thresholds' z and p, which
#     Stata leaves missing in r(table)).
#   Skipped, and counted: values one reference has by design and the other
#     does not. Stata's base-level rows (f1's first level: coefficient 0, SE
#     missing; in e(V), zero rows and columns), Stata's convergence results
#     and strings, and Stata's margins variance matrices (R compares their
#     diagonals through the SEs). Anything else present in only one reference
#     fails as "unmatched".
#   Reported, not judged: oparallel's overall Brant statistic (quantity
#     chi2_oparallel). It is a cross-check only: SPost13's brant, detail is
#     the Stata reference for the Brant test, and oparallel sits 7.9e-7 from
#     it on the O0 data (ORDINAL_SPEC.md, OD1), because its binary logits
#     stop at Stata's default tolerance. Its differences from the R formula
#     and from brant, detail are printed and written to the CSV with status
#     "reported".
#   Reported, not judged: the ml reference's margins, dydx(*) atmeans (block
#     mem_margins in script 22's mem file). The ml reference's MEMs are
#     nlcom's, on closed-form expressions at the means (block mem, judged);
#     margins nests two numerical derivatives, which left its MEM SEs up to
#     7e-7 from R's in the O2 dry run (ORDINAL_SPEC.md, exception 3). Its
#     differences from nlcom and from R are printed, by quantity, and written
#     to validation/output/24_compare_ordinal_mem_margins.csv.
#   Reported, not judged: gologit2 (models npl_gologit2 and full_gologit2 in
#     script 22's files), a cross-check of the generalized model's Stata
#     reference, which is Stata's ml with an analytic (lf2) evaluator
#     (models npl and full). gologit2 fits with numerical derivatives
#     (ml model lf), which leave it about 5e-7 from the maximum; that grows
#     to about 1e-5 in off-diagonal covariances, z values and p-values (O2 dry
#     run). With weights it also divides ll, ll_0, AIC and BIC by the mean
#     weight (gologit2.ado, lines 386-392). Its differences from the ml
#     reference and from R are printed, by family, and written to
#     validation/output/24_compare_ordinal_gologit2.csv.
#   Any failure is reported, and nothing is changed to make it pass: no
#   reference file is regenerated and the rule is not altered without the
#   owner's approval (CLAUDE.md, hard rule 1).

rel_tol <- 1e-6
near_zero <- 1e-6
abs_tol <- 1e-8
abs_tol_p <- 1e-10
exact_quantities <- c("N", "N_clust", "df_m", "rank", "k_cat", "df")
p_quantities <- c("pvalue", "p")

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ref_dir <- if (nzchar(refdir)) refdir else "validation/reference"
out_dir <- if (nzchar(refdir)) refdir else "validation/output"
families <- c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "ic", "brant", "ctest")
key <- c("data", "model", "link", "se_type", "weights", "block", "term", "col", "quantity")

stata <- do.call(rbind, lapply(families, function(f) {
  x <- as.data.frame(haven::read_dta(file.path(ref_dir, paste0("stata_ordreg_", f, ".dta"))))
  x <- x[x$case == "main", ]
  x$family <- f
  x[c("family", key, "value", "strvalue")]
}))
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
plan <- rbind(
  expand.grid(data = "ord", model = "po", link = c("logit", "probit"), case = cases, stringsAsFactors = FALSE),
  expand.grid(data = "npo", model = "po", link = c("logit", "probit"), case = "oim", stringsAsFactors = FALSE),
  expand.grid(data = "npo", model = c("npl", "full"), link = c("logit", "probit"), case = cases, stringsAsFactors = FALSE))
r_files <- file.path(ref_dir, sprintf("r_ordreg_%s_%s_%s_%s.rds", plan$data, plan$model, plan$link, plan$case))
r_list <- lapply(r_files, readRDS)
versions <- attr(r_list[[1]], "versions")
r <- do.call(rbind, r_list)
r$family <- ifelse(r$block == "coef" & r$quantity == "V", "vcov", r$block)
cat("R reference versions:", paste(names(versions), versions, collapse = ", "), "\n")

stata$term[is.na(stata$term)] <- ""
stata$col[is.na(stata$col)] <- ""
# The ml reference's margins MEMs and gologit2, both reported only, are set
# aside before any comparison
mmg <- stata[stata$block == "mem_margins", ]
stata <- stata[stata$block != "mem_margins", ]
mmg$block <- "mem"
gol <- stata[stata$model %in% c("npl_gologit2", "full_gologit2"), ]
stata <- stata[stata$model %in% c("po", "npl", "full"), ]
gol$model <- sub("_gologit2$", "", gol$model)

# Base level: f1's first level, alone (1.f1), in a gologit2 equation
# (eq<j>:1.f1) or in a margin (1.f1:out<m>)
is_base <- function(x) grepl("(^|:)1\\.f1(:|$)", x)
stata_skip_reason <- function(s) {
  ifelse(s$quantity %in% c("converged", "ic", "max_gradient", "polish_steps", "chi2type", "vce", "vcetype", "wtype"), "Stata convergence result or string",
  ifelse(s$family == "vcov" & s$block %in% c("ame", "mem", "pm"), "Stata margins or nlcom r(V); R compares the SEs",
  ifelse(is_base(s$term) & s$block %in% c("coef", "or", "ame", "mem") & s$quantity != "at", "base level (Stata only)",
  ifelse(s$family == "vcov" & (is_base(s$term) | is_base(s$col)), "base level (Stata only)", NA_character_))))
}
stata$skip <- stata_skip_reason(stata)

m <- merge(stata, r[c("family", key, "value")], by = c("family", key), all = TRUE, suffixes = c("_stata", "_r"))
id <- function(x) do.call(paste, c(x[c("family", key)], sep = "\r"))
m$in_r <- id(m) %in% id(r)
m$in_stata <- id(m) %in% id(stata)

judge <- function(s, x, q) {
  if (is.na(s) && is.na(x)) return(list(rule = "both missing", pass = TRUE, abs = NA, rel = NA))
  if (is.na(s) || is.na(x)) return(list(rule = "missing in one", pass = FALSE, abs = NA, rel = NA))
  ad <- abs(x - s)
  rd <- if (s == 0) (if (x == 0) 0 else Inf) else ad / abs(s)
  if (q %in% exact_quantities) return(list(rule = "exact", pass = x == s, abs = ad, rel = rd))
  if (abs(s) < near_zero) {
    tol <- if (q %in% p_quantities) abs_tol_p else abs_tol
    if (rd <= rel_tol) return(list(rule = "relative", pass = TRUE, abs = ad, rel = rd))
    return(list(rule = "absolute fallback", pass = ad <= tol, abs = ad, rel = rd))
  }
  list(rule = "relative", pass = rd <= rel_tol, abs = ad, rel = rd)
}

res <- m
res$rule <- NA_character_
res$pass <- NA
res$abs_diff <- NA_real_
res$rel_diff <- NA_real_
res$status <- NA_character_
reported_quantities <- "chi2_oparallel"
for (i in seq_len(nrow(res))) {
  if (res$quantity[i] %in% reported_quantities) {
    res$status[i] <- "reported"
    res$rule[i] <- "reported, not judged"
    res$abs_diff[i] <- abs(res$value_r[i] - res$value_stata[i])
    res$rel_diff[i] <- res$abs_diff[i] / abs(res$value_stata[i])
    next
  }
  if (!is.na(res$skip[i]) && !res$in_r[i]) {
    res$status[i] <- "skip"
    next
  }
  if (!res$in_stata[i] || !res$in_r[i]) {
    res$status[i] <- "fail"
    res$rule[i] <- if (res$in_stata[i]) "unmatched: Stata only" else "unmatched: R only"
    res$pass[i] <- FALSE
    next
  }
  j <- judge(res$value_stata[i], res$value_r[i], res$quantity[i])
  res$rule[i] <- j$rule
  res$pass[i] <- j$pass
  res$abs_diff[i] <- j$abs
  res$rel_diff[i] <- j$rel
  res$status[i] <- if (j$pass) "pass" else "fail"
}

counts <- table(factor(res$status, levels = c("pass", "fail", "skip", "reported")))
cat("\nValues compared:", sum(res$status %in% c("pass", "fail")), "\n")
cat("pass:", counts[["pass"]], " fail:", counts[["fail"]], " skip:", counts[["skip"]],
    " reported, not judged:", counts[["reported"]], "\n")

cat("\noparallel's overall Brant statistic (reported, not judged):\n")
op <- res[res$status == "reported", ]
for (i in seq_len(nrow(op))) {
  bs <- stata$value[stata$family == "brant" & stata$data == op$data[i] & stata$term == "_all" & stata$quantity == "chi2"]
  cat(sprintf("  %s: oparallel %.12f; R formula %.12f (rel diff %.3e); brant, detail %.12f (rel diff %.3e)\n",
              op$data[i], op$value_stata[i], op$value_r[i], op$rel_diff[i], bs, abs(bs - op$value_stata[i]) / abs(op$value_stata[i])))
}
cat("\nSkipped, by reason:\n")
print(table(res$skip[res$status == "skip"]))

cat("\nLargest relative difference by quantity family and model (values judged on the relative rule):\n")
cmp <- res[res$status != "skip" & res$rule %in% c("relative", "absolute fallback") & is.finite(res$rel_diff), ]
for (f in families) for (md in c("po", "npl", "full")) {
  x <- cmp[cmp$family == f & cmp$model == md, ]
  if (!nrow(x)) next
  i <- which.max(x$rel_diff)
  cat(sprintf("  %-6s %-4s %5d values, max rel diff %.3e at %s %s %s %s, %s %s %s %s\n", f, md, nrow(x), x$rel_diff[i],
              x$data[i], x$link[i], x$se_type[i], x$weights[i], x$block[i], x$term[i], x$col[i], x$quantity[i]))
}

cat("
MEMs by quantity (nlcom for npl and full, margins for po): largest relative difference
")
for (md in c("po", "npl", "full")) for (q in c("b", "se", "z", "pvalue", "ll", "ul", "at")) {
  x <- cmp[cmp$family == "mem" & cmp$model == md & cmp$quantity == q, ]
  if (!nrow(x)) next
  i <- which.max(x$rel_diff)
  cat(sprintf("  %-4s %-6s %4d values, max rel diff %.3e at %s %s %s %s; %d by the absolute fallback
", md, q, nrow(x), x$rel_diff[i],
              x$link[i], x$se_type[i], x$weights[i], x$term[i], sum(x$rule == "absolute fallback")))
}

fb <- res[res$rule %in% "absolute fallback", ]
cat("\nValues judged by the absolute fallback:", nrow(fb), "\n")
if (nrow(fb)) print(fb[c("family", key, "value_stata", "value_r", "abs_diff", "pass")], row.names = FALSE)
ex <- res[res$rule %in% "exact", ]
cat("Exact comparisons:", nrow(ex), ", all equal:", all(ex$pass), "\n")

fails <- res[res$status == "fail", ]
if (nrow(fails)) {
  cat("\nFAILURES:\n")
  print(fails[c("family", key, "value_stata", "value_r", "rule", "rel_diff")], row.names = FALSE)
}

# Write a CSV with LF line endings on every platform (as in script 07)
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
out <- res[order(res$family, res$data, res$model, res$link, res$se_type, res$weights, res$block, res$term, res$col, res$quantity),
           c("family", key, "value_stata", "value_r", "abs_diff", "rel_diff", "rule", "status", "skip")]
out$value_stata <- sprintf("%.17g", out$value_stata)
out$value_r <- sprintf("%.17g", out$value_r)
out$abs_diff <- sprintf("%.3e", out$abs_diff)
out$rel_diff <- sprintf("%.3e", out$rel_diff)
dir.create(out_dir, showWarnings = FALSE)
write_csv_lf(out, file.path(out_dir, "24_compare_ordinal_references.csv"))
cat("\nWrote", file.path(out_dir, "24_compare_ordinal_references.csv"), "\n")

# gologit2: reported, not judged --------------------------------------------------
# Each gologit2 value against the ml reference (the same quantity in models
# npl and full) and against R; skipped values as for the references.
gm <- merge(gol[c("family", key, "value")], stata[c("family", key, "value")], by = c("family", key),
            all.x = TRUE, suffixes = c("", "_ml"))
gm <- merge(gm, r[c("family", key, "value")], by = c("family", key), all.x = TRUE, suffixes = c("", "_r"))
names(gm)[names(gm) == "value"] <- "value_gologit2"
gm$skip <- stata_skip_reason(gm)
reld <- function(a, b) ifelse(is.na(a) | is.na(b), NA, ifelse(b == 0, ifelse(a == 0, 0, Inf), abs(a - b) / abs(b)))
gm$rel_vs_ml <- reld(gm$value_gologit2, gm$value_ml)
gm$rel_vs_r <- reld(gm$value_gologit2, gm$value_r)
gq <- gm[is.na(gm$skip), ]
cat("\ngologit2 (reported, not judged): largest relative difference from the ml reference and from R, by family and model\n")
for (f in families) for (md in c("npl", "full")) {
  x <- gq[gq$family == f & gq$model == md & is.finite(gq$rel_vs_ml), ]
  if (!nrow(x)) next
  i <- which.max(x$rel_vs_ml)
  cat(sprintf("  %-6s %-4s %5d values: vs ml %.3e (at %s %s %s %s %s %s %s), vs R %.3e\n", f, md, nrow(x), x$rel_vs_ml[i],
              x$link[i], x$se_type[i], x$weights[i], x$block[i], x$term[i], x$col[i], x$quantity[i],
              max(x$rel_vs_r, na.rm = TRUE)))
}
wll <- gq[gq$weights == "w" & ((gq$family == "fit" & gq$quantity %in% c("ll", "ll_0")) | (gq$family == "ic" & gq$quantity %in% c("ll", "ll0", "AIC", "BIC"))), ]
if (nrow(wll)) cat(sprintf("  weighted ll, ll_0, AIC, BIC (gologit2 divides by the mean weight): ml / gologit2 for ll and ll_0 from %.6f to %.6f\n",
                           min((wll$value_ml / wll$value_gologit2)[wll$quantity %in% c("ll", "ll0", "ll_0")]),
                           max((wll$value_ml / wll$value_gologit2)[wll$quantity %in% c("ll", "ll0", "ll_0")])))
gout <- gm[order(gm$family, gm$model, gm$link, gm$se_type, gm$weights, gm$block, gm$term, gm$col, gm$quantity),
           c("family", key, "value_gologit2", "value_ml", "value_r", "rel_vs_ml", "rel_vs_r", "skip")]
for (v in c("value_gologit2", "value_ml", "value_r")) gout[[v]] <- sprintf("%.17g", gout[[v]])
for (v in c("rel_vs_ml", "rel_vs_r")) gout[[v]] <- sprintf("%.3e", gout[[v]])
write_csv_lf(gout, file.path(out_dir, "24_compare_ordinal_gologit2.csv"))
cat("Wrote", file.path(out_dir, "24_compare_ordinal_gologit2.csv"), "\n")

# The ml reference's margins MEMs: reported, not judged ---------------------------
# Each against the nlcom MEM (block mem, same fit) and against R
mm <- merge(mmg[c("family", key, "value")], stata[c("family", key, "value")], by = c("family", key),
            all.x = TRUE, suffixes = c("", "_nlcom"))
mm <- merge(mm, r[c("family", key, "value")], by = c("family", key), all.x = TRUE, suffixes = c("", "_r"))
names(mm)[names(mm) == "value"] <- "value_margins"
mm$skip <- stata_skip_reason(mm)
mm$rel_vs_nlcom <- reld(mm$value_margins, mm$value_nlcom)
mm$rel_vs_r <- reld(mm$value_margins, mm$value_r)
mq <- mm[is.na(mm$skip), ]
cat("
The ml reference's margins MEMs (reported, not judged): largest relative difference from nlcom and from R, by quantity
")
for (md in c("npl", "full")) for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
  x <- mq[mq$model == md & mq$quantity == q & is.finite(mq$rel_vs_nlcom), ]
  if (!nrow(x)) next
  i <- which.max(x$rel_vs_nlcom)
  cat(sprintf("  %-4s %-6s %4d values: vs nlcom %.3e (at %s %s %s %s), vs R %.3e
", md, q, nrow(x), x$rel_vs_nlcom[i],
              x$link[i], x$se_type[i], x$weights[i], x$term[i], max(x$rel_vs_r, na.rm = TRUE)))
}
mout <- mm[order(mm$model, mm$link, mm$se_type, mm$weights, mm$term, mm$quantity),
           c("family", key, "value_margins", "value_nlcom", "value_r", "rel_vs_nlcom", "rel_vs_r", "skip")]
for (v in c("value_margins", "value_nlcom", "value_r")) mout[[v]] <- sprintf("%.17g", mout[[v]])
for (v in c("rel_vs_nlcom", "rel_vs_r")) mout[[v]] <- sprintf("%.3e", mout[[v]])
write_csv_lf(mout, file.path(out_dir, "24_compare_ordinal_mem_margins.csv"))
cat("Wrote", file.path(out_dir, "24_compare_ordinal_mem_margins.csv"), "\n")

if (nrow(fails)) stop(nrow(fails), " value(s) failed the decision rule")
cat("All compared values pass the decision rule.\n")
