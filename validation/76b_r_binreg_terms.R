# 76b_r_binreg_terms.R
#
# The R references for Binary Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 76): every model, case and block of
# 76_stata_binreg_terms.do, computed independently of the module and of Stata
# (R2 rules), by hand from the definitions: the design from the term list
# (terms_r_lib.R); logit and probit by Newton on the analytic score and
# observed information (tm_bern_fit(): the probit's observed, not expected,
# information, as R2 found); the variances oim -H^-1, robust n/(n - 1)
# H^-1 S'S H^-1, cluster G/(G - 1) H^-1 (sum_g S_g S_g') H^-1
# (CONVENTIONS 3; LOGIT_SPEC.md); the margins of Sections 3.2 to 3.7 on
# Pr(y = 1) by terms_r_lib.R, with delta-method SEs from numDeriv's
# Richardson Jacobian; the turning point (Section 3.8); the term and variable
# tests (Section 3.9): likelihood ratio from the refit without the columns
# under oim, Wald chi2 otherwise; the odds ratios (logit). Cross-checks,
# reported, not references: glm() with the term formula (coefficients), and
# sandwich's vcovCL() on it for the logit's clustered SEs; marginaleffects'
# avg_slopes() on a glm object holding the reference's b and V.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/76b_r_binreg_terms.R
#
# Reads   <datadir>/sim_terms_binary.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_binreg.rds, a data frame of rows in the long form
#         of terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference; and
#         <outdir>/76b_r_binreg_crosscheck.csv, the reported cross-checks
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 76b", c("haven", "numDeriv", "sandwich", "marginaleffects"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_binreg.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_binary.dta"))))
xc <- list()
add_xc <- function(model, case, spec, item, value) xc[[length(xc) + 1]] <<- data.frame(model = model, case = case, spec = spec, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"

run <- function(link, spec_name, terms, case) {
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c("ybin", tm_vars_of(terms), "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  spec <- tm_spec(terms, d)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, Xall)
  keep <- idn$keep
  X <- Xall[, keep, drop = FALSE]
  f <- tm_bern_fit(X, d$ybin, w, link)
  V <- tm_ml_vcov(f$Hi, f$S, se_type(case), d$cluster_id)
  tm_key("binary", link, case, spec_name)
  tm_rows_coef("coef", f$th, V, omitted = c(idn$empty, idn$collinear))
  tm_put("fit", "", "", "", "N", nrow(d))
  if (se_type(case) == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  if (link == "logit") tm_rows_ratio("ratio", f$th, V, omitted = c(idn$empty, idn$collinear))
  m <- tm_bern_model(spec, keep, w, link)
  if (spec_name == "main") {
    refit <- function(drop) tm_bern_fit(X[, setdiff(colnames(X), drop), drop = FALSE], d$ybin, w, link)$ll
    tm_main_blocks(m, f$th, V, spec, st, keep, w, d$x2, eqs = "",
                   lr_refit = if (case == "oim") refit else NULL, ll = f$ll)
    # cross-checks
    dd <- d; dd$f1 <- factor(dd$f1); dd$f2 <- factor(dd$f2); dd$wt_ <- w
    g <- suppressWarnings(glm(ybin ~ x1 * x2 + treat * x1 + f1 * x2 + f1 * f2 + x3 + I(x3^2), data = dd, weights = wt_,
                              family = binomial(link), control = glm.control(epsilon = 1e-12, maxit = 100)))
    map <- c("(Intercept)" = "_cons", x1 = "x1", x2 = "x2", treat = "treat", f12 = "2.f1", f13 = "3.f1", f22 = "2.f2", f23 = "3.f2",
             x3 = "x3", "I(x3^2)" = "c.x3#c.x3", "x1:x2" = "c.x1#c.x2", "x1:treat" = "c.treat#c.x1", "x2:f12" = "2.f1#c.x2",
             "x2:f13" = "3.f1#c.x2", "f12:f22" = "2.f1#2.f2", "f13:f22" = "3.f1#2.f2", "f12:f23" = "2.f1#3.f2", "f13:f23" = "3.f1#3.f2")
    stopifnot(setequal(names(coef(g)), names(map)))
    add_xc(link, case, spec_name, "max rel diff of b, glm() with the formula (epsilon 1e-12) against the reference", rel(coef(g), f$th[map[names(coef(g))]]))
    if (link == "logit" && se_type(case) == "cluster") {
      Vs <- sandwich::vcovCL(g, cluster = ~ cluster_id, type = "HC0")
      add_xc(link, case, spec_name, "max rel diff of SEs, vcovCL() on glm() (logit) against the hand variance", rel(sqrt(diag(Vs)), sqrt(diag(V))[map[names(coef(g))]]))
    }
    g$coefficients[] <- f$th[map[names(coef(g))]]
    Vg <- V[map[names(coef(g))], map[names(coef(g))]]; dimnames(Vg) <- list(names(coef(g)), names(coef(g)))
    me <- marginaleffects::avg_slopes(g, variables = c("x1", "x2", "treat", "x3"), vcov = Vg, numderiv = "richardson", wts = if (wtd) "wt_" else FALSE)
    me <- me[match(c("x1", "x2", "treat", "x3"), me$term), ]
    B <- tm_block(m, f$th, V, lapply(c("x1", "x2", "treat", "x3"), function(v) tm_item_cov(m, st, v, v)))
    add_xc(link, case, spec_name, "avg_slopes() against the AME, max rel diff, estimates", rel(me$estimate, B$est))
    add_xc(link, case, spec_name, "avg_slopes() against the AME, max rel diff, SEs", rel(me$std.error, sqrt(diag(B$V))))
  } else tm_edge_blocks(spec_name, m, f$th, V, spec, st, keep, w, d, eqs = "")
  cat(sprintf("%-6s %-5s %-10s n %d, k %d, ll %.10f, sg %.1e, omitted %s\n", link, spec_name, case, nrow(d), length(keep), f$ll, f$sg,
              paste(c(idn$empty, idn$collinear), collapse = " ")))
}

t0 <- Sys.time()
for (link in c("logit", "probit")) {
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) run(link, "main", tm_main_terms, cs)
  for (e in names(tm_edges)) for (cs in if (e == "t08") c("pw_robust", "pw_cluster") else c("oim", "cluster")) run(link, e, tm_edges[[e]], cs)
}
rows <- tm_collect()
validation_lib_check("Script 76b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(xcd, file.path(outdir, "76b_r_binreg_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) cat(sprintf("  %-95s %.3e\n", it, max(xcd$value[xcd$item == it])))
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
