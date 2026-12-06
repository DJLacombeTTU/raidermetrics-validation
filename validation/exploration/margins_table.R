# margins_table.R (exploration, F3): the separation rule's margins, each case of
# script 38 and its negative controls, both links, with the package's code:
#   the pre-fit checks (step 1, factor levels; step 2, covariates) as
#   fracreg_fit() runs them, and then, from a fit with both pre-fit checks
#   switched off (the package's internal functions, called directly), the
#   rank shortcut (step 0) and step 3's diagnostics: C1 (rows at the
#   boundary, min log value), C2a (rise over |ll|), C2b (kappa max, status),
#   C2c (min relative information), and whether step 3 applies and rejects.
# Exploration code (FRACTIONAL_SPEC.md, Phase F3): written in jamovi_dev\f2_work
# on 2026-11-01 and added to the repository unchanged but for its paths. Run
# from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/margins_table.R
# It writes margins_table.csv to a temporary folder (its path is printed).
source("validation/r_validation_lib.R"); validation_lib_use("margins", c("pkgload", "testthat", "haven"))
pkgload::load_all(".", quiet = TRUE)
source("tests/testthat/helper-references.R")
validation_path <- function(...) file.path("validation", ...)
source("tests/testthat/helper-fracreg.R")
d <- fr_edge_data(); dnc <- fr_edge_nc(d)
cases <- list(
  x_zero_at0 = list(d[d$stock_share < 1, ], c("xz", "x2"), "f1", "finite"),
  x_zero_int = list(d, c("xp", "x1", "x2"), "f1", "infinite"),
  x_split = list(d, c("xs", "x1", "x2"), "f1", "infinite"),
  x_split1 = list(d, c("xs1", "x1", "x2"), "f1", "finite"),
  x_split_noint = list(d[d$stock_share %in% c(0, 1), ], c("xs", "x1", "x2"), "f1", "infinite"),
  f_zero = list(d, c("x1", "x2"), "fz", "infinite"), f_one = list(d, c("x1", "x2"), "fo", "infinite"),
  f_mixed01 = list(d, c("x1", "x2"), "fm", "finite"), f_both = list(d, c("x1", "x2"), "fb", "infinite"),
  f_rare = list(d, c("x1", "x2"), "fr", "finite"), comb = list(d, c("xa", "xb", "x2"), "f1", "infinite"),
  comb1 = list(d, c("xa1", "xb1", "x2"), "f1", "finite"), nc1 = list(dnc, c("x1", "x2"), "f1", "finite"),
  nc2 = list(dnc, c("x1e5", "x2"), "f1", "finite"))
rows <- list()
for (cn in names(cases)) for (link in c("logit", "probit")) {
  cs <- cases[[cn]]
  # The package as it runs
  res <- tryCatch(fracreg_fit(cs[[1]], "stock_share", cs[[2]], cs[[3]], link = link), raidermetrics_reject = function(e) e)
  verdict <- if (inherits(res, "raidermetrics_reject")) paste("rejected:", res$code) else {
    pp <- Filter(function(n) n$code == "level_predicts_perfectly", res$notes)
    if (length(pp)) paste("fitted after omitting", paste(vapply(pp, function(n) paste0(n$data$factor, "=", n$data$level), ""), collapse = ", ")) else "fitted"
  }
  # Step 3's diagnostics with the pre-fit checks off
  s <- raidermetrics:::prep_sample(cs[[1]], "stock_share", cs[[2]], cs[[3]], NULL, FALSE, NULL, dep_type = "raw")
  pr <- raidermetrics:::prep_design(s, cs[[1]])
  w <- rep(1, pr$n)
  cc <- raidermetrics:::collinear_columns(pr$X, pr$col_keys)
  X1 <- pr$X[, sort(cc$idx), drop = FALSE]
  rI <- raidermetrics:::fracreg_interior_rank(X1, pr$y)
  nr <- raidermetrics:::fracreg_newton(X1, pr$y, w, link)
  sp <- raidermetrics:::fracreg_combination_check(nr, X1, pr$y, w, link, rI)
  rows[[length(rows) + 1]] <- data.frame(case = cn, link = link, theory = cs[[4]], package = verdict,
    rank_I = sprintf("%d/%d", rI, ncol(X1)), status = nr$status, C1_rows = sp$n_boundary, min_log = sp$min_log_min,
    C2a_rise = sp$rise, C2a = sp$c2a, kappa_max = sp$kappa_max, C2b = sp$c2b, min_rel_info = sp$min_rel_info, C2c = sp$c2c,
    step3_applies = sp$applied, step3_rejects = sp$applied && sp$c1 && (sp$c2a || sp$c2b || sp$c2c), stringsAsFactors = FALSE)
}
tab <- do.call(rbind, rows)
options(width = 250)
print(within(tab, { min_log <- signif(min_log, 3); C2a_rise <- signif(C2a_rise, 3); kappa_max <- signif(kappa_max, 3); min_rel_info <- signif(min_rel_info, 3) }), row.names = FALSE)
write.csv(tab, file.path(tempdir(), "margins_table.csv"), row.names = FALSE)
cat("wrote", file.path(tempdir(), "margins_table.csv"), "\n")
fin <- tab$theory == "finite"
cat(sprintf("\nfinite cases: smallest min_rel_info %.3g, largest kappa %.3g, largest rise %.3g; infinite cases with step 3 applying: min_rel_info up to %.3g\n",
            min(tab$min_rel_info[fin]), max(tab$kappa_max[fin & is.finite(tab$kappa_max)]), max(tab$C2a_rise[fin], na.rm = TRUE),
            max(tab$min_rel_info[!fin])))
# correct: a finite case fitted with nothing omitted; an infinite case
# rejected, or fitted after omitting its level with its rows
correct <- ifelse(tab$theory == "finite", tab$package == "fitted", tab$package != "fitted")
cat("misclassified (package verdict against theory):", sum(!correct), "of", nrow(tab), "\n")
cat("step 3 alone, pre-fit checks off: rejects every infinite case:", all(tab$step3_rejects[tab$theory == "infinite"]),
    "; rejects no finite case:", !any(tab$step3_rejects[tab$theory == "finite"]), "\n")
