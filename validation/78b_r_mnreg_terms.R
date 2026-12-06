# 78b_r_mnreg_terms.R
#
# The R references for Multinomial Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 78): every model, case and block of
# 78_stata_mnreg_terms.do, computed independently of the module and of Stata
# (R2 rules), by hand from the definitions: the design from the term list
# (terms_r_lib.R), every column in both non-base equations; the multinomial
# logit by Newton on the analytic score and observed information; the
# multinomial probit with independent standard normal errors (mprobit's
# default normalization) by Newton on its score and observed information,
# every probability and derivative integral by the composite Gauss-Legendre
# rule of script 32 (by hand, as R2 found for the weighted multinomial); the
# variances oim -H^-1, robust n/(n - 1) H^-1 S'S H^-1, cluster G/(G - 1)
# H^-1 (sum_g S_g S_g') H^-1; the margins of Sections 3.2 to 3.7 on each
# outcome's probability by terms_r_lib.R, with delta-method SEs from
# numDeriv's Richardson Jacobian; the term and variable tests across both
# equations (Section 3.9): LR from the refit without the columns under oim,
# Wald otherwise; the relative risk ratios (logit). Cross-checks, reported,
# not references: the probit's log likelihood by stats::integrate() at
# rel.tol 1e-12 at the reference's estimate (the main model, oim), against
# the Gauss-Legendre rule's; nnet::multinom() with the term formula (logit,
# unweighted): its log likelihood.
# The models, specifications and cases are independent jobs, run as the
# replications of validation/mc_parallel.R's mc_run(), each from its own
# data and fit (no state carried from one to the next) and put back in the
# serial order, so the output is byte-identical whatever the number of
# workers (the owner's decision 2 of 2026-11-15: the multinomial probit's
# margins take hours serially). Workers: RAIDERMETRICS_MC_WORKERS, or 8.
# Run from the repository root with R 4.5.3, pinned (CLAUDE.md, "Common
# commands"):
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/78b_r_mnreg_terms.R
#
# Reads   <datadir>/sim_terms_multinomial.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_mnreg.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference; and
#         <outdir>/78b_r_mnreg_crosscheck.csv, the reported cross-checks
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
source("validation/mc_parallel.R")
validation_lib_use("Script 78b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_mnreg.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_multinomial.dta"))))
# the reported cross-checks of one job, collected as tm_rows collects the rows
xc_env <- new.env()
xc_env$rows <- list()
add_xc <- function(model, case, spec, item, value)
  xc_env$rows[[length(xc_env$rows) + 1]] <- data.frame(model = model, case = case, spec = spec, item = item, value = value)
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
J <- 3

run <- function(model, spec_name, terms, case) {
  link <- if (model == "mlogit") "logit" else "probit"
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c("ymn", tm_vars_of(terms), "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  spec <- tm_spec(terms, d)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, Xall)
  keep <- idn$keep
  X <- Xall[, keep, drop = FALSE]
  f <- tm_mn_fit(X, d$ymn, w, link)
  V <- tm_ml_vcov(f$Hi, f$S, se_type(case), d$cluster_id)
  tm_key("multinomial", model, case, spec_name)
  om <- c(idn$empty, idn$collinear)
  tm_rows_coef("coef", f$th, V, omitted = if (length(om)) tm_mn_names(om, J) else character(0), keepeq = TRUE)
  tm_put("fit", "", "", "", "N", nrow(d))
  if (se_type(case) == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  if (link == "logit") {
    se <- sqrt(diag(V)); s <- tm_stat(f$th, se, NULL)
    for (nm in names(f$th)) {
      e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm)
      tm_put("ratio", e, t, "", "b", exp(f$th[[nm]])); tm_put("ratio", e, t, "", "se", exp(f$th[[nm]]) * se[[nm]])
      tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
    }
    if (length(om)) for (o in tm_mn_names(om, J)) tm_put("ratio", sub(":.*$", "", o), sub("^[^:]*:", "", o), "", "omitted", 1)
  }
  m <- tm_mn_model(spec, keep, w, link, J)
  eqs <- paste0("out", 1:J)
  if (spec_name == "main") {
    refit <- function(drop) tm_mn_fit(X[, setdiff(colnames(X), drop), drop = FALSE], d$ymn, w, link)$ll
    tm_main_blocks(m, f$th, V, spec, st, keep, w, d$x2, eqs = eqs, wald_names = function(cols) tm_mn_names(cols, J),
                   lr_refit = if (case == "oim") refit else NULL, ll = f$ll, tp_names = NULL)
    if (case == "oim" && link == "probit") {
      B <- tm_mn_B(f$th, ncol(X), J); E <- X %*% B
      lli <- vapply(seq_len(nrow(X)), function(i) {
        j <- d$ymn[i]; D <- E[i, j] - E[i, -j]
        log(integrate(function(z) { r <- dnorm(z); for (dm in D) r <- r * pnorm(z + dm); r }, -Inf, Inf, rel.tol = 1e-12)$value)
      }, 0)
      add_xc(model, case, spec_name, "probit: ll by integrate() against the Gauss-Legendre rule, rel diff", abs(sum(w * lli) / f$ll - 1))
    }
    if (case == "oim" && link == "logit") {
      dd <- d; dd$yf <- factor(dd$ymn); dd$f1 <- factor(dd$f1); dd$f2 <- factor(dd$f2)
      mf <- nnet::multinom(yf ~ x1 * x2 + treat * x1 + f1 * x2 + f1 * f2 + x3 + I(x3^2), data = dd, reltol = 1e-16, maxit = 1000, trace = FALSE)
      add_xc(model, case, spec_name, "logit: nnet::multinom() ll against the reference, rel diff", abs(as.numeric(logLik(mf)) / f$ll - 1))
    }
  } else {
    # a multinomial model has no turning point (INTERACTIONS_SPEC.md, Section
    # 3.8, turning_point_not_monotone) and 78 posts none: t24's blocks
    # without it (tm_edge_blocks draws the turning point only for "t24", from
    # unprefixed names a multinomial model does not have)
    tm_edge_blocks(if (spec_name == "t24") "t24, no turning point" else spec_name, m, f$th, V, spec, st, keep, w, d, eqs = eqs)
  }
  sprintf("%-7s %-5s %-10s n %d, k %d, ll %.10f, sg %.1e, omitted %s", model, spec_name, case, nrow(d), length(keep), f$ll, f$sg,
          paste(om, collapse = " "))
}

# the jobs, in the order of the serial loops: each model's main cases, then
# its edge cases
jobs <- do.call(rbind, lapply(c("mlogit", "mprobit"), function(model) rbind(
  data.frame(model = model, spec = "main", case = c("oim", "robust", "cluster", "pw_robust", "pw_cluster")),
  do.call(rbind, lapply(names(tm_edges), function(e)
    data.frame(model = model, spec = e, case = if (e == "t08") c("pw_robust", "pw_cluster") else c("oim", "cluster")))))))
# one job: its rows, its cross-checks and its line, from fresh collectors
one_job <- function(r) {
  tm_rows$out <- list()
  xc_env$rows <- list()
  j <- jobs[r, ]
  line <- run(j$model, j$spec, if (j$spec == "main") tm_main_terms else tm_edges[[j$spec]], j$case)
  xcj <- if (length(xc_env$rows)) do.call(rbind, xc_env$rows) else
    data.frame(model = character(), case = character(), spec = character(), item = character(), value = numeric())
  list(rows = tm_collect(), xc = xcj, log = data.frame(line = line))
}
mn_setup <- function() {
  source("validation/r_validation_lib.R")
  source("validation/terms_r_lib.R")
  validation_lib_use("Script 78b worker", c("haven", "numDeriv"))
}
mn_export <- c("d0", "J", "se_type", "run", "add_xc", "xc_env", "jobs", "one_job")
# ---- the run (a check of the parallel run reads the script up to this line)
t0 <- Sys.time()
res <- mc_run(seq_len(nrow(jobs)), one_job, seed = function(r) 78000 + r, setup = mn_setup, export = mn_export,
              script = "Script 78b")
cat(res$log$line, sep = "\n")
rows <- res$rows
validation_lib_check("Script 78b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
xcd <- res$xc
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(xcd, file.path(outdir, "78b_r_mnreg_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) cat(sprintf("  %-70s %.3e\n", it, max(xcd$value[xcd$item == it])))
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
