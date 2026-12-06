# 81b_r_zi_terms.R
#
# The R references for the zero-inflated count models with terms
# (INTERACTIONS_SPEC.md, Section 9.2, pipeline 81): every model, case and
# block of 81_stata_zi_terms.do, computed independently of the module and of
# Stata (R2 rules), by hand from the definitions: the count equation's design
# from the term list and the inflation equation's main effects
# (terms_r_lib.R); ZIP and ZINB by the hand-written likelihoods of
# validation/zi_r_lib.R (zi_fit(): both starts, Newton on the analytic
# information; logit inflation), on columns scaled to unit norm and unscaled
# exactly (tm_zi_fit()); the variances by the same rules (oim, robust n/(n -
# 1), cluster G/(G - 1)); the margins of Sections 3.2 to 3.7 on E(y) = (1 -
# pi) mu (a variable in both equations through both indices; each row's
# exposure, averaged at the means) by terms_r_lib.R, with delta-method SEs
# from numDeriv's Richardson Jacobian; the turning point (Section 3.8); the
# term and variable tests on the count equation (Section 3.9), and each
# variable in both equations with its columns in both (tvar_both): LR from
# the refit without the columns under oim, Wald otherwise; the
# incidence-rate ratios of the count equation.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/81b_r_zi_terms.R
#
# Reads   <datadir>/sim_terms_zi.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_zi.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 81b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_zi.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_zi.dta"))))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"

run <- function(model, spec_name, terms, case) {
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c("yzi", "months", tm_vars_of(terms), "x2", "f1", "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  off <- log(d$months)
  spec <- tm_spec(terms, d)
  specZ <- tm_spec(c("x2", "i.f1"), d)
  st <- tm_state_multi(list(spec, specZ), d)
  Xall <- tm_X(spec, st); idn <- tm_ident(spec, Xall); keep <- idn$keep
  Zall <- tm_X(specZ, st); keepZ <- tm_ident(specZ, Zall)$keep
  X <- Xall[, keep, drop = FALSE]; Z <- Zall[, keepZ, drop = FALSE]
  f <- tm_zi_fit(X, Z, d$yzi, off, w, model)
  V <- zi_vcov(f, se_type(case), d$cluster_id)
  # Stata's names: yzi:<column>, inflate:<column>, :/lnalpha (eq "", /lnalpha)
  sn <- c(paste0("yzi:", keep), paste0("inflate:", keepZ), if (model == "zinb") ":/lnalpha")
  th <- setNames(f$theta, sn); dimnames(V) <- list(sn, sn)
  tm_key("zi", model, case, spec_name)
  om <- c(idn$empty, idn$collinear)
  tm_rows_coef("coef", th, V, omitted = if (length(om)) paste0("yzi:", om) else character(0), keepeq = TRUE)
  tm_put("fit", "", "", "", "N", nrow(d))
  if (se_type(case) == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  se <- sqrt(diag(V)); s <- tm_stat(th, se, NULL)
  for (nm in sn) {
    e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm); ex <- e == "yzi"
    tm_put("ratio", e, t, "", "b", if (ex) exp(th[[nm]]) else th[[nm]]); tm_put("ratio", e, t, "", "se", if (ex) exp(th[[nm]]) * se[[nm]] else se[[nm]])
    tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
  }
  # the ratio table's alpha (Stata's _diparm1): exp(ln alpha), delta-method SE
  if (model == "zinb") {
    la <- th[[":/lnalpha"]]; sla <- se[[":/lnalpha"]]
    tm_put("ratio", "_diparm1", "alpha", "", "b", exp(la)); tm_put("ratio", "_diparm1", "alpha", "", "se", exp(la) * sla)
  }
  for (o in om) tm_put("ratio", "yzi", o, "", "omitted", 1)
  m <- tm_zi_model(spec, keep, specZ, keepZ, w, off, eff_bases = union(spec$bases, specZ$bases))
  # the parameters of design columns, count equation (and inflation, where named)
  pn <- function(cols) paste0("yzi:", cols)
  if (spec_name == "main") {
    refit <- function(drop, dropz = character(0)) tm_zi_fit(X[, setdiff(colnames(X), drop), drop = FALSE], Z[, setdiff(colnames(Z), dropz), drop = FALSE],
                                                             d$yzi, off, w, model)$ll
    tm_main_blocks(m, th, V, spec, st, keep, w, d$x2, eqs = "", wald_names = pn,
                   lr_refit = if (case == "oim") function(drop) refit(drop) else NULL, ll = f$ll, tp_names = c("yzi:x3", "yzi:c.x3#c.x3"))
    for (v in c("x2", "f1")) {
      cx <- tm_var_cols(spec, v, keep); cz <- tm_var_cols(specZ, v, keepZ)
      nm <- c(paste0("yzi:", cx), paste0("inflate:", cz))
      tst <- if (case == "oim") { llr <- refit(cx, cz); lr <- 2 * (f$ll - llr); c(stat = lr, df = length(nm), p = pchisq(lr, length(nm), lower.tail = FALSE)) }
             else tm_wald(th, V, nm)
      tm_rows_test("tvar_both", v, tst)
    }
  } else tm_edge_blocks(spec_name, m, th, V, spec, st, keep, w, d, eqs = "", tp_names = c("yzi:x6", "yzi:c.x6#c.x6"))
  cat(sprintf("%-5s %-5s %-10s n %d, kx %d, kz %d, ll %.10f, sg %.1e, start %s, omitted %s\n", model, spec_name, case, nrow(d), length(keep),
              length(keepZ), f$ll, f$sg, f$start, paste(om, collapse = " ")))
}

t0 <- Sys.time()
for (model in c("zip", "zinb")) {
  for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) run(model, "main", tm_main_terms, cs)
  for (e in names(tm_edges)) for (cs in if (e == "t08") c("pw_robust", "pw_cluster") else c("oim", "cluster")) run(model, e, tm_edges[[e]], cs)
}
rows <- tm_collect()
validation_lib_check("Script 81b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
