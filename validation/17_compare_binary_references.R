# 17_compare_binary_references.R
#
# Compares the Stata references (script 15) with the R references (script 16)
# for the binary regression analysis, under the decision rule of
# CONVENTIONS.md, Section 7, and LOGIT_SPEC.md, Section 4. The rule is fixed
# here before the first run.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/17_compare_binary_references.R
#
# Reads  validation/reference/stata_binreg_<family>.dta (ten files) and
#        validation/reference/r_binreg_<model>_<case>.rds (ten files)
# Writes validation/output/17_compare_binary_references.csv (LF endings): every
#        compared value with both references, the differences, the rule
#        applied and the verdict; and the skipped values with the reason
#        With RAIDERMETRICS_REF_DIR set, it reads the reference files from that
#        folder and writes the CSV there too (a rerun, which leaves the
#        committed files untouched).
# Validation-only dependency: haven (not in DESCRIPTION).
#
# Decision rule (fixed before any comparison is run)
#   Relative: |R - Stata| / |Stata| <= 1e-6.
#   Absolute fallback, only when |Stata| < 1e-6: |R - Stata| <= 1e-8, or
#     <= 1e-10 for p-values (quantities pvalue and p).
#   Exact: counts and integers (N, N_clust, df_m, rank, df, the four
#     classification counts) must be equal.
#   A value missing in one reference and present in the other fails. A value
#     missing in both passes as "both missing".
#   Skipped, and counted: values one reference has by design and the other
#     does not. Stata's base-level rows (coefficient 0, SE missing), Stata's
#     convergence results and strings, Stata's margins variance matrices
#     (R compares their diagonals through the SEs), and Stata's return codes
#     for estat classification and lroc with weights. Anything else present in
#     only one reference fails as "unmatched".
#   Any failure is reported, and nothing is changed to make it pass: no
#   reference file is regenerated and the rule is not altered without the
#   owner's approval (CLAUDE.md, hard rule 1).

rel_tol <- 1e-6
near_zero <- 1e-6
abs_tol <- 1e-8
abs_tol_p <- 1e-10
exact_quantities <- c("N", "N_clust", "df_m", "rank", "df", "count_tp", "count_fn", "count_fp", "count_tn")
p_quantities <- c("pvalue", "p")

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ref_dir <- if (nzchar(refdir)) refdir else "validation/reference"
out_dir <- if (nzchar(refdir)) refdir else "validation/output"
families <- c("coef", "vcov", "fit", "or", "ame", "mem", "pm", "class", "roc", "ic")
key <- c("model", "se_type", "weights", "block", "term", "col", "quantity")

stata <- do.call(rbind, lapply(families, function(f) {
  x <- as.data.frame(haven::read_dta(file.path(ref_dir, paste0("stata_binreg_", f, ".dta"))))
  x <- x[x$case == "main", ]
  x$family <- f
  x[c("family", key, "value", "strvalue")]
}))
r_files <- file.path(ref_dir, paste0("r_binreg_", rep(c("logit", "probit"), each = 5), "_",
                                     c("oim", "robust", "cluster", "pw_robust", "pw_cluster"), ".rds"))
r_list <- lapply(r_files, readRDS)
versions <- attr(r_list[[1]], "versions")
r <- do.call(rbind, r_list)
r$family <- ifelse(r$block == "coef" & r$quantity == "V", "vcov", r$block)
cat("R reference versions:", paste(names(versions), versions, collapse = ", "), "\n")

# Stata's class and roc rows have no term; its fit block holds e() results
stata$term[is.na(stata$term)] <- ""
stata$col[is.na(stata$col)] <- ""

stata_skip_reason <- function(s) {
  ifelse(s$quantity %in% c("converged", "ic", "chi2type", "vce", "vcetype", "wtype"), "Stata convergence result or string",
  ifelse(s$family == "vcov" & s$block %in% c("ame", "mem", "pm"), "Stata margins r(V); R compares the SEs",
  ifelse(s$quantity == "rc", "Stata return code (not allowed with pweights)",
  ifelse(s$term == "1.f1" & s$block %in% c("coef", "or", "ame", "mem") & s$quantity != "at", "base level (Stata only)",
  ifelse(s$family == "vcov" & (s$term == "1.f1" | s$col == "1.f1"), "base level (Stata only)", NA_character_)))))
}
stata$skip <- stata_skip_reason(stata)

m <- merge(stata, r[c("family", key, "value")], by = c("family", key), all = TRUE, suffixes = c("_stata", "_r"))
m$in_r <- paste(m$family, m$model, m$se_type, m$weights, m$block, m$term, m$col, m$quantity) %in%
  paste(r$family, r$model, r$se_type, r$weights, r$block, r$term, r$col, r$quantity)
m$in_stata <- paste(m$family, m$model, m$se_type, m$weights, m$block, m$term, m$col, m$quantity) %in%
  paste(stata$family, stata$model, stata$se_type, stata$weights, stata$block, stata$term, stata$col, stata$quantity)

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
for (i in seq_len(nrow(res))) {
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

counts <- table(factor(res$status, levels = c("pass", "fail", "skip")))
cat("\nValues compared:", sum(res$status != "skip"), "\n")
cat("pass:", counts[["pass"]], " fail:", counts[["fail"]], " skip:", counts[["skip"]], "\n")
cat("\nSkipped, by reason:\n")
print(table(res$skip[res$status == "skip"]))

cat("\nLargest relative difference by quantity family (values judged on the relative rule):\n")
cmp <- res[res$status != "skip" & res$rule %in% c("relative", "absolute fallback") & is.finite(res$rel_diff), ]
for (f in families) {
  x <- cmp[cmp$family == f, ]
  if (!nrow(x)) {
    cat(sprintf("  %-6s (none)\n", f))
    next
  }
  i <- which.max(x$rel_diff)
  cat(sprintf("  %-6s %d values, max rel diff %.3e at %s %s %s, %s %s %s %s\n", f, nrow(x), x$rel_diff[i],
              x$model[i], x$se_type[i], x$weights[i], x$block[i], x$term[i], x$col[i], x$quantity[i]))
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
out <- res[order(res$family, res$model, res$se_type, res$weights, res$block, res$term, res$col, res$quantity),
           c("family", key, "value_stata", "value_r", "abs_diff", "rel_diff", "rule", "status", "skip")]
out$value_stata <- sprintf("%.17g", out$value_stata)
out$value_r <- sprintf("%.17g", out$value_r)
out$abs_diff <- sprintf("%.3e", out$abs_diff)
out$rel_diff <- sprintf("%.3e", out$rel_diff)
dir.create(out_dir, showWarnings = FALSE)
write_csv_lf(out, file.path(out_dir, "17_compare_binary_references.csv"))
cat("\nWrote", file.path(out_dir, "17_compare_binary_references.csv"), "\n")
if (nrow(fails)) stop(nrow(fails), " value(s) failed the decision rule")
cat("All compared values pass the decision rule.\n")
