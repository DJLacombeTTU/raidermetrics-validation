# 80b_r_count_terms.R
#
# The R references for Poisson and negative binomial regression with terms
# (INTERACTIONS_SPEC.md, Section 9.2, pipeline 80): every model, case and
# block of 80_stata_count_terms.do, computed independently of the module and
# of Stata (R2 rules), by hand from the definitions: the design from the term
# list (terms_r_lib.R); Poisson and NB2 by the hand-written likelihoods of
# validation/count_r_lib.R (cnt_fit(): Newton on the analytic information,
# MASS-free), with the offset ln(months); the variances by cnt_vcov() (oim
# H^-1, robust n/(n - 1) H^-1 S'S H^-1, cluster G/(G - 1)); Poisson on the
# non-integer outcome by the same likelihood (pseudo-maximum likelihood); the
# margins of Sections 3.2 to 3.7 on the expected count (each row's exposure;
# at the means, the exposure averaged, COUNT_SPEC CD10) by terms_r_lib.R,
# with delta-method SEs from numDeriv's Richardson Jacobian; the turning point
# (Section 3.8); the term and variable tests (Section 3.9): LR from the refit
# without the columns under oim, Wald otherwise; the incidence-rate ratios.
# Cross-checks, reported, not references: glm(poisson) with the term formula
# and the offset (coefficients); for the non-integer outcome, glm(quasipoisson)
# with sandwich's sandwich() x n/(n - 1) (Plan S7: the robust SEs).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/80b_r_count_terms.R
#
# Reads   <datadir>/sim_terms_count.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_count.rds, a data frame of rows in the long form
#         of terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference; and
#         <outdir>/80b_r_count_crosscheck.csv, the reported cross-checks
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 80b", c("haven", "numDeriv", "sandwich"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_count.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_count.dta"))))
xc <- list()
add_xc <- function(model, case, spec, item, value) xc[[length(xc) + 1]] <<- data.frame(model = model, case = case, spec = spec, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"

run <- function(model, spec_name, terms, case) {
  fam <- if (model == "nb2") "nb2" else "poisson"
  yv <- if (model == "poisson_ni") "ynonint" else "ycnt"
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c(yv, "months", tm_vars_of(terms), "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  off <- log(d$months)
  spec <- tm_spec(terms, d)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, Xall)
  keep <- idn$keep
  X <- Xall[, keep, drop = FALSE]
  y <- d[[yv]]
  f <- tm_cnt_fit(X, y, off, w, fam)
  V <- cnt_vcov(f, se_type(case), d$cluster_id)
  # NB2's ln alpha as Stata 19 names it
  names(f$th)[names(f$th) == "lnalpha"] <- "/lnalpha"; dimnames(V) <- list(names(f$th), names(f$th))
  th <- f$th
  tm_key("count", model, case, spec_name)
  om <- c(idn$empty, idn$collinear)
  tm_rows_coef("coef", th, V, omitted = om, nostat = "/lnalpha")
  tm_put("fit", "", "", "", "N", nrow(d))
  if (se_type(case) == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  se <- sqrt(diag(V)); s <- tm_stat(th, se, NULL)
  for (nm in names(th)) {
    raw <- nm == "/lnalpha"
    tm_put("ratio", "", nm, "", "b", if (raw) th[[nm]] else exp(th[[nm]]))
    tm_put("ratio", "", nm, "", "se", if (raw) se[[nm]] else exp(th[[nm]]) * se[[nm]])
    if (!raw) { tm_put("ratio", "", nm, "", "stat", s$stat[[nm]]); tm_put("ratio", "", nm, "", "p", s$p[[nm]]) }
  }
  if ("/lnalpha" %in% names(th)) {
    la <- th[["/lnalpha"]]; sla <- sqrt(V["/lnalpha", "/lnalpha"])
    tm_put("ratio", "", "alpha", "", "b", exp(la)); tm_put("ratio", "", "alpha", "", "se", exp(la) * sla)
  }
  for (o in om) tm_put("ratio", "", o, "", "omitted", 1)
  m <- tm_cnt_model(spec, keep, w, off)
  if (spec_name == "main") {
    refit <- function(drop) tm_cnt_fit(X[, setdiff(colnames(X), drop), drop = FALSE], y, off, w, fam)$ll
    tm_main_blocks(m, th, V, spec, st, keep, w, d$x2, eqs = "", lr_refit = if (case == "oim") refit else NULL, ll = f$ll)
    dd <- d; dd$f1 <- factor(dd$f1); dd$f2 <- factor(dd$f2); dd$wt_ <- w; dd$off_ <- off
    fmla <- y_ ~ x1 * x2 + treat * x1 + f1 * x2 + f1 * f2 + x3 + I(x3^2) + offset(off_)
    dd$y_ <- y
    if (fam == "poisson") {
      g <- suppressWarnings(glm(fmla, data = dd, weights = wt_, family = if (model == "poisson_ni") quasipoisson else poisson,
                                control = glm.control(epsilon = 1e-12, maxit = 100)))
      map <- c("(Intercept)" = "_cons", x1 = "x1", x2 = "x2", treat = "treat", f12 = "2.f1", f13 = "3.f1", f22 = "2.f2", f23 = "3.f2",
               x3 = "x3", "I(x3^2)" = "c.x3#c.x3", "x1:x2" = "c.x1#c.x2", "x1:treat" = "c.treat#c.x1", "x2:f12" = "2.f1#c.x2",
               "x2:f13" = "3.f1#c.x2", "f12:f22" = "2.f1#2.f2", "f13:f22" = "3.f1#2.f2", "f12:f23" = "2.f1#3.f2", "f13:f23" = "3.f1#3.f2")
      add_xc(model, case, spec_name, "max rel diff of b, glm() with the formula (epsilon 1e-12) against the reference", rel(coef(g), th[map[names(coef(g))]]))
      if (model == "poisson_ni" && case == "robust") {
        Vs <- sandwich::sandwich(g) * nrow(d) / (nrow(d) - 1)
        add_xc(model, case, spec_name, "non-integer outcome: SEs, sandwich() x n/(n - 1) on glm(quasipoisson) against the hand variance",
               rel(sqrt(diag(Vs)), sqrt(diag(V))[map[names(coef(g))]]))
      }
    }
  } else tm_edge_blocks(spec_name, m, th, V, spec, st, keep, w, d, eqs = "")
  cat(sprintf("%-10s %-5s %-10s n %d, k %d, ll %.10f, sg %.1e, omitted %s\n", model, spec_name, case, nrow(d), length(keep), f$ll, f$sg,
              paste(om, collapse = " ")))
}

t0 <- Sys.time()
for (model in c("poisson", "nb2", "poisson_ni")) {
  cases <- if (model == "poisson_ni") c("oim", "robust") else c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
  for (cs in cases) run(model, "main", tm_main_terms, cs)
  if (model != "poisson_ni")
    for (e in names(tm_edges)) for (cs in if (e == "t08") c("pw_robust", "pw_cluster") else c("oim", "cluster")) run(model, e, tm_edges[[e]], cs)
}
rows <- tm_collect()
validation_lib_check("Script 80b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(xcd, file.path(outdir, "80b_r_count_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) cat(sprintf("  %-110s %.3e\n", it, max(xcd$value[xcd$item == it])))
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
