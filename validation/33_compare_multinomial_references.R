# 33_compare_multinomial_references.R
#
# Compares the Stata references (script 31, stata_mnreg_<family>.dta) with
# the R references (script 32, r_mnreg_<link>_<case>_<base>.rds) under the
# decision rule of CONVENTIONS 7 (MULTINOMIAL_SPEC.md, Section 4, "Decision
# rules"): a relative difference of at most 1e-6; when the Stata value is
# below 1e-6 in magnitude, an absolute difference of at most 1e-8, or 1e-10
# for p-values; exact agreement for N, the number of clusters and degrees of
# freedom.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/33_compare_multinomial_references.R
# Reads the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
# validation/reference. Writes validation/output/33_compare_multinomial_references.csv,
# or the CSV in that folder when RAIDERMETRICS_REF_DIR is set
# (one row per compared value) and prints the pass and fail counts and the
# largest relative difference for each link, family and quantity. Exits with
# an error if any value fails, and before comparing anything unless the R
# references it finds are exactly script 32's 13 grid files.
#
# The pairs compared:
#   coef, rrr, ame, mem, pm: b, se, z, pvalue, ll, ul by term;
#   mem: the evaluation point (x1, x2, 2.f1, 3.f1);
#   vcov: every element;
#   fit: N, N_clust, ll, the null log likelihood (Stata's constant-only fit),
#     the LR model test, McFadden's pseudo R2, df_m, and e(chi2) (the logit's
#     is LR under unweighted OIM and Wald otherwise; the probit's is Wald
#     under every vce, so it is compared with R's Wald test);
#   ic: AIC and BIC, unweighted fits only (hidden with weights);
#   ptest, ctest: chi2, df, p (Wald), and lr_chi2, lr_df, lr_p (LR, unweighted
#     OIM).

source("validation/r_validation_lib.R")
validation_lib_use("Script 33", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
families <- c("coef", "vcov", "fit", "rrr", "ame", "mem", "pm", "ic", "ptest", "ctest")
st <- do.call(rbind, lapply(families, function(f) as.data.frame(haven::read_dta(file.path(refdir, sprintf("stata_mnreg_%s.dta", f))))))
st$case <- as.character(st$case)

rows <- list()
add <- function(link, case, family, term, quantity, stata, r, kind = "value") {
  rows[[length(rows) + 1]] <<- data.frame(link = link, case = case, family = family, term = term, quantity = quantity,
                                         stata = stata, r = r, kind = kind)
}
sget <- function(case, family, term, quantity) {
  v <- st$value[st$case == case & st$family == family & st$term == term & st$quantity == quantity]
  if (length(v) != 1) stop(sprintf("Stata value not unique: %s %s %s %s (%d)", case, family, term, quantity, length(v)))
  v
}
mem_at_map <- c(x1 = "x1", x2 = "x2", "2.f1" = "f1Middle income", "3.f1" = "f1High income")

# The R references compared are exactly script 32's 13 grid files, named here.
# The folder holds other r_mnreg_*.rds files (script 30b's edge references,
# compared by the tests), and a file this list does not name must never enter
# the comparison unnoticed, so the script stops unless the grid files it
# finds are exactly these.
links <- c("logit", "probit")
cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
grid_files <- c(as.vector(outer(links, cases, function(l, c) sprintf("r_mnreg_%s_%s_b1.rds", l, c))),
                "r_mnreg_logit_oim_b3.rds", "r_mnreg_logit_cluster_b3.rds", "r_mnreg_probit_oim_b3.rds")
found <- list.files(refdir, pattern = "^r_mnreg_(logit|probit)_.*_b[0-9]+\\.rds$")
if (length(found) != length(grid_files) || !setequal(found, grid_files)) {
  listed <- function(x) if (length(x)) paste(x, collapse = ", ") else "none"
  stop(sprintf("Expected the %d grid reference files of script 32 in %s; found %d. Missing: %s. Not expected: %s.",
               length(grid_files), refdir, length(found),
               listed(setdiff(grid_files, found)), listed(setdiff(found, grid_files))))
}

for (f in found) {
  r <- readRDS(file.path(refdir, f))
  case <- sprintf("%s_%s_b%d", r$link, r$case, if (r$base == "Car") 1 else 3)
  stopifnot(any(st$case == case))
  # Script 31 computes margins at base Train for the logit's OIM fit only
  # (margins do not depend on the base), so a family is compared where Stata has it
  tabfam <- c("coef", "ame", "mem", "pm", if (r$link == "logit") "rrr")
  tabfam <- tabfam[vapply(tabfam, function(fam) any(st$case == case & st$family == fam), TRUE)]
  for (fam in tabfam) {
    tb <- r[[fam]]
    for (i in seq_len(nrow(tb))) for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
      sv <- st$value[st$case == case & st$family == fam & st$term == tb$term[i] & st$quantity == q]
      if (length(sv) != 1) stop(sprintf("Stata value not unique: %s %s %s %s (%d)", case, fam, tb$term[i], q, length(sv)))
      add(r$link, case, fam, tb$term[i], q, sv, tb[[q]][i], if (q == "pvalue") "p" else "value")
    }
    # every Stata term of the family has an R counterpart
    stopifnot(all(unique(st$term[st$case == case & st$family == fam & !startsWith(st$term, "at:")]) %in% tb$term))
  }
  if ("mem" %in% tabfam) for (a in names(mem_at_map)) add(r$link, case, "mem", paste0("at:", a), "at", sget(case, "mem", paste0("at:", a), "at"), r$mem_at[[mem_at_map[[a]]]])
  nm <- rownames(r$vcov)
  for (a in nm) for (b in nm) add(r$link, case, "vcov", paste0(a, "|", b), "V", sget(case, "vcov", paste0(a, "|", b), "V"), r$vcov[a, b])
  fit <- r$fit
  add(r$link, case, "fit", "", "N", sget(case, "fit", "", "N"), fit$N, "exact")
  if (r$se_type == "cluster") add(r$link, case, "fit", "", "N_clust", sget(case, "fit", "", "N_clust"), fit$N_clust, "exact")
  add(r$link, case, "fit", "", "ll", sget(case, "fit", "", "ll"), fit$ll)
  add(r$link, case, "fit", "", "ll_0", sget(case, "fit", "", "ll0_null_fit"), fit$ll_0)
  add(r$link, case, "fit", "", "lr_model", sget(case, "fit", "", "lr_model"), fit$lr_model)
  add(r$link, case, "fit", "", "r2_mcfadden", sget(case, "fit", "", "r2_mcfadden"), fit$r2_mcfadden)
  add(r$link, case, "fit", "", "df_m", sget(case, "fit", "", "df_m"), fit$df_m, "exact")
  add(r$link, case, "fit", "", "chi2", sget(case, "fit", "", "chi2"), if (r$link == "probit") fit$wald_model else fit$chi2)
  if (r$weights == "unw") {
    add(r$link, case, "ic", "", "AIC", sget(case, "ic", "", "AIC"), fit$aic)
    add(r$link, case, "ic", "", "BIC", sget(case, "ic", "", "BIC"), fit$bic)
  }
  for (fam in c("ptest", "ctest")) {
    if (is.null(r[[fam]])) next
    for (tm in names(r[[fam]])) {
      add(r$link, case, fam, tm, "chi2", sget(case, fam, tm, "chi2"), r[[fam]][[tm]][["chi2"]])
      add(r$link, case, fam, tm, "df", sget(case, fam, tm, "df"), r[[fam]][[tm]][["df"]], "exact")
      add(r$link, case, fam, tm, "p", sget(case, fam, tm, "p"), r[[fam]][[tm]][["p"]], "p")
    }
    lr <- r[[paste0(fam, "_lr")]]
    if (!is.null(lr)) for (tm in names(lr)) {
      add(r$link, case, fam, tm, "lr_chi2", sget(case, fam, tm, "lr_chi2"), lr[[tm]][["chi2"]])
      add(r$link, case, fam, tm, "lr_df", sget(case, fam, tm, "lr_df"), lr[[tm]][["df"]], "exact")
      add(r$link, case, fam, tm, "lr_p", sget(case, fam, tm, "lr_p"), lr[[tm]][["p"]], "p")
    }
  }
}
cmp <- do.call(rbind, rows)
cmp$absdiff <- abs(cmp$r - cmp$stata)
cmp$reldiff <- ifelse(cmp$stata == 0, ifelse(cmp$r == 0, 0, Inf), cmp$absdiff / abs(cmp$stata))
cmp$pass <- with(cmp, ifelse(kind == "exact", stata == r,
                       ifelse(abs(stata) < 1e-6, absdiff <= ifelse(kind == "p", 1e-10, 1e-8), reldiff <= 1e-6)))
cmp$pass[is.na(cmp$pass)] <- FALSE
dir.create(out_dir, showWarnings = FALSE)
# Write a CSV with LF line endings on every platform. On Windows, write.csv()
# to a file name writes CRLF, even when eol is set to a line feed, while
# .gitattributes stores CSVs with LF; a binary connection writes the bytes
# unchanged.
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
write_csv_lf(cmp, file.path(out_dir, "33_compare_multinomial_references.csv"))

summ <- aggregate(cbind(n = 1, fail = !cmp$pass) ~ link + family + quantity, cmp, sum)
mx <- aggregate(reldiff ~ link + family + quantity, cmp[is.finite(cmp$reldiff) & abs(cmp$stata) >= 1e-6, ], max)
summ <- merge(summ, mx, all.x = TRUE)
summ <- summ[order(summ$link, match(summ$family, families), summ$quantity), ]
cat(sprintf("%-7s %-6s %-12s %6s %5s %12s\n", "link", "family", "quantity", "n", "fail", "max reldiff"))
for (i in seq_len(nrow(summ))) cat(sprintf("%-7s %-6s %-12s %6d %5d %12.3g\n", summ$link[i], summ$family[i], summ$quantity[i],
                                           summ$n[i], summ$fail[i], summ$reldiff[i]))
cat(sprintf("\n%d values compared: %d pass, %d fail\n", nrow(cmp), sum(cmp$pass), sum(!cmp$pass)))
for (lk in unique(cmp$link)) cat(sprintf("  %s: %d values, %d fail, largest relative difference %.3g (references at or above 1e-6)\n", lk,
                                         sum(cmp$link == lk), sum(!cmp$pass[cmp$link == lk]),
                                         max(cmp$reldiff[cmp$link == lk & abs(cmp$stata) >= 1e-6 & is.finite(cmp$reldiff)])))
if (any(!cmp$pass)) { print(head(cmp[!cmp$pass, ], 40), digits = 10); stop(sum(!cmp$pass), " values fail the decision rule.") }
validation_lib_check("Script 33")
