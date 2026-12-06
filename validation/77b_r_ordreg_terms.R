# 77b_r_ordreg_terms.R
#
# The R references for Ordered Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 77): every model, case and block of
# 77_stata_ordreg_terms.do, computed independently of the module and of Stata
# (R2 rules), by hand from the definitions: the design from the term list
# (terms_r_lib.R); proportional odds and the generalized model (x2 varying,
# every other column one coefficient: decision 4) in gologit2's form,
# P(y > j) = F(x'b_j + c_j), by Newton on the analytic score and observed
# information (tm_ord_fit()); the variances oim -H^-1, robust n/(n - 1)
# H^-1 S'S H^-1, cluster G/(G - 1) H^-1 (sum_g S_g S_g') H^-1; the margins of
# Sections 3.2 to 3.7 on each category's probability by terms_r_lib.R, with
# delta-method SEs from numDeriv's Richardson Jacobian; the term and variable
# tests (Section 3.9): LR from the refit without the columns under oim, Wald
# otherwise; the odds ratios (logit links; the cutpoints of proportional odds
# as they are, as Stata's ologit, or shows them); the Brant test by its
# formula from the binary logits fitted to convergence (tm_brant(); X1-C).
# Cross-checks, reported, not references: ordinal::clm() with the term formula
# (proportional odds: its coefficients, and its log likelihood).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/77b_r_ordreg_terms.R
#
# Reads   <datadir>/sim_terms_ordinal.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_ordreg.rds, a data frame of rows in the long form
#         of terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference; and
#         <outdir>/77b_r_ordreg_crosscheck.csv, the reported cross-checks
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 77b", c("haven", "numDeriv", "ordinal"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_ordreg.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_ordinal.dta"))))
xc <- list()
add_xc <- function(model, case, spec, item, value) xc[[length(xc) + 1]] <<- data.frame(model = model, case = case, spec = spec, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"

run <- function(model, spec_name, terms, case) {
  link <- if (grepl("logit", model)) "logit" else "probit"
  po <- !startsWith(model, "gen")
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c("yord", tm_vars_of(terms), "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  spec <- tm_spec(terms, d, cons = FALSE)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, cbind(Xall, `_cons` = 1))
  keep <- setdiff(idn$keep, "_cons")
  X <- Xall[, keep, drop = FALSE]
  vary <- if (po) character(0) else "x2"
  f <- tm_ord_fit(X, d$yord, w, link, po = po, vary = vary)
  V <- tm_ml_vcov(f$Hi, f$S, se_type(case), d$cluster_id)
  tm_key("ordinal", model, case, spec_name)
  M <- f$mp$M
  if (po) {
    # the cutpoints as Stata names them, /cut1 .., with no statistic or
    # p-value (Stata reports none)
    thp <- f$th; names(thp) <- sub("^cut", "/cut", names(thp)); Vp <- V; dimnames(Vp) <- list(names(thp), names(thp))
    tm_rows_coef("coef", thp, Vp, omitted = c(idn$empty, idn$collinear), nostat = grep("^/cut", names(thp), value = TRUE))
  } else {
    thf <- drop(M %*% f$th); names(thf) <- rownames(M)
    Vf <- M %*% V %*% t(M); dimnames(Vf) <- list(rownames(M), rownames(M))
    tm_rows_coef("coef", thf, Vf, omitted = c(idn$empty, idn$collinear), keepeq = TRUE)
  }
  tm_put("fit", "", "", "", "N", nrow(d))
  if (se_type(case) == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  # the odds ratios: the main model only, as 77 posts them
  if (link == "logit" && spec_name == "main") {
    if (po) {
      se <- sqrt(diag(V)); s <- tm_stat(f$th, se, NULL)
      for (nm in names(f$th)) {
        # the cutpoints as Stata names them (/cut1 ..), with no statistic
        cut <- startsWith(nm, "cut"); pn <- if (cut) sub("^cut", "/cut", nm) else nm
        tm_put("ratio", "", pn, "", "b", if (cut) f$th[[nm]] else exp(f$th[[nm]]))
        tm_put("ratio", "", pn, "", "se", if (cut) se[[nm]] else exp(f$th[[nm]]) * se[[nm]])
        if (!cut) { tm_put("ratio", "", nm, "", "stat", s$stat[[nm]]); tm_put("ratio", "", nm, "", "p", s$p[[nm]]) }
      }
      for (o in c(idn$empty, idn$collinear)) tm_put("ratio", "", o, "", "omitted", 1)
    } else {
      se <- sqrt(diag(Vf)); s <- tm_stat(thf, se, NULL)
      for (nm in names(thf)) {
        e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm)
        tm_put("ratio", e, t, "", "b", exp(thf[[nm]])); tm_put("ratio", e, t, "", "se", exp(thf[[nm]]) * se[[nm]])
        tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
      }
    }
  }
  m <- tm_ord_model(spec, keep, w, link, f$mp)
  eqs <- paste0("out", 1:4)
  if (spec_name == "main") {
    wn <- if (po) NULL else function(cols) unlist(lapply(cols, function(c) if (c %in% vary) paste0("eq", 1:3, ":", c) else paste0("eq1:", c)))
    refit <- function(drop) tm_ord_fit(X[, setdiff(colnames(X), drop), drop = FALSE], d$yord, w, link, po = po, vary = setdiff(vary, drop))$ll
    tm_main_blocks(m, f$th, V, spec, st, keep, w, d$x2, eqs = eqs, wald_names = wn,
                   lr_refit = if (case == "oim") refit else NULL, ll = f$ll, tp_names = NULL)
    if (model == "ologit" && case == "oim") {
      br <- tm_brant(X, d$yord)
      for (i in seq_len(nrow(br))) for (q in c("stat", "df", "p")) tm_put("brant", "", br$term[i], "", q, br[[q]][i])
    }
    if (po) {
      dd <- d; dd$yf <- factor(dd$yord); dd$f1 <- factor(dd$f1); dd$f2 <- factor(dd$f2); dd$wt_ <- w
      cf <- ordinal::clm(yf ~ x1 * x2 + treat * x1 + f1 * x2 + f1 * f2 + x3 + I(x3^2), data = dd, weights = wt_, link = link,
                         control = ordinal::clm.control(gradTol = 1e-12, relTol = 1e-12, maxIter = 200))
      add_xc(model, case, spec_name, "clm(): rel diff of the log likelihood", abs(cf$logLik - f$ll) / abs(f$ll))
      add_xc(model, case, spec_name, "clm(): max rel diff of the cutpoints", rel(unname(cf$alpha), unname(f$th[paste0("cut", 1:3)])))
      add_xc(model, case, spec_name, "clm(): rel diff of the x1:x2 coefficient", abs(cf$beta[["x1:x2"]] / f$th[["c.x1#c.x2"]] - 1))
    }
  } else tm_edge_blocks(spec_name, m, f$th, V, spec, st, keep, w, d, eqs = eqs)
  cat(sprintf("%-9s %-5s %-10s n %d, k %d, ll %.10f, sg %.1e, omitted %s\n", model, spec_name, case, nrow(d), length(keep), f$ll, f$sg,
              paste(c(idn$empty, idn$collinear), collapse = " ")))
}

t0 <- Sys.time()
for (model in c("ologit", "oprobit", "genlogit", "genprobit")) {
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) run(model, "main", tm_main_terms, cs)
  if (!startsWith(model, "gen"))
    for (e in names(tm_edges)) for (cs in if (e == "t08") c("pw_robust", "pw_cluster") else c("oim", "cluster")) run(model, e, tm_edges[[e]], cs)
}
rows <- tm_collect()
validation_lib_check("Script 77b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(xcd, file.path(outdir, "77b_r_ordreg_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) cat(sprintf("  %-70s %.3e\n", it, max(xcd$value[xcd$item == it])))
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
