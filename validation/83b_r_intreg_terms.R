# 83b_r_intreg_terms.R
#
# The R references for Interval Regression with terms
# (INTERACTIONS_SPEC.md, Section 9.2, pipeline 83): every model, case and
# block of 83_stata_intreg_terms.do, computed independently of the module and
# of Stata (R2 rules), by hand from the definitions: the design from the term
# list (terms_r_lib.R); the interval-censored normal likelihood of
# validation/limreg_r_lib.R (lim_fit(): Newton on the analytic information,
# in (b, ln sigma)), on columns scaled to unit norm and unscaled exactly; the
# variances by lim_vcov() (oim, robust n/(n - 1), cluster G/(G - 1)); the
# margins of Sections 3.2 to 3.7 on each statistic (lim_stat(): xb, and pr,
# e, ystar at the limits 0 and 4) by terms_r_lib.R, with delta-method SEs from
# numDeriv's Richardson Jacobian; the turning point (Section 3.8, the
# index's); the term and variable tests (Section 3.9): LR from the refit
# without the columns under oim, Wald otherwise.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/83b_r_intreg_terms.R
#
# Reads   <datadir>/sim_terms_interval.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_intreg.rds, a data frame of rows in the long form
#         of terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 83b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_intreg.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_interval.dta"))))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"

run <- function(model, spec_name, terms, case) {
  yv <- "yy"   # the do-file's limml outcome, its equation's name
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c(tm_vars_of(terms), "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  a <- 0; b <- 4
  rows <- lim_rows(NULL, "interval", w = w, lo = d$ylo, hi = d$yhi)
  stats <- c("xb", "pr", "e", "ystar")
  spec <- tm_spec(terms, d)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st); idn <- tm_ident(spec, Xall); keep <- idn$keep
  X <- Xall[, keep, drop = FALSE]
  f <- tm_lim_fit(X, rows)
  V <- lim_vcov(f, se_type(case), d$cluster_id)
  sn <- c(paste0(yv, ":", keep), ":/lnsigma")  # posted as Stata names it: eq "", /lnsigma
  th <- setNames(f$th, sn); dimnames(V) <- list(sn, sn)
  tm_key("interval", model, case, spec_name)
  om <- c(idn$empty, idn$collinear)
  tm_rows_coef("coef", th, V, omitted = if (length(om)) paste0(yv, ":", om) else character(0), keepeq = TRUE)
  tm_put("fit", "", "", "", "N", nrow(d))
  if (se_type(case) == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  m <- tm_lim_model(spec, keep, w, stats, a, b)
  pn <- function(cols) paste0(yv, ":", cols)
  if (spec_name == "main") {
    refit <- function(drop) tm_lim_fit(X[, setdiff(colnames(X), drop), drop = FALSE], rows)$ll
    tm_main_blocks(m, th, V, spec, st, keep, w, d$x2, eqs = stats, wald_names = pn,
                   lr_refit = if (case == "oim") refit else NULL, ll = f$ll,
                   tp_names = pn(c("x3", "c.x3#c.x3")))
  } else tm_edge_blocks(spec_name, m, th, V, spec, st, keep, w, d, eqs = stats, tp_names = pn(c("x6", "c.x6#c.x6")))
  cat(sprintf("%-9s %-5s %-15s n %d, k %d, ll %.10f, sg %.1e, omitted %s\n", model, spec_name, case, nrow(d), length(keep), f$ll, f$sg,
              paste(om, collapse = " ")))
}

t0 <- Sys.time()
for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) run("intreg", "main", tm_main_terms, cs)
for (e in names(tm_edges)) for (cs in if (e == "t08") c("pw_robust", "pw_cluster") else c("oim", "cluster")) run("intreg", e, tm_edges[[e]], cs)
rows <- tm_collect()
validation_lib_check("Script 83b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
