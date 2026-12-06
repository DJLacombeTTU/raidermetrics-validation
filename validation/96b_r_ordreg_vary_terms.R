# 96b_r_ordreg_vary_terms.R
#
# The R references for products and squares that vary across thresholds in
# the generalized ordered model (EXTENSIONS_SPEC.md, Section 7.1, pipeline
# 96): every model, case, spec and block of 96_stata_ordreg_vary_terms.do,
# computed independently of the module and of Stata (R2 rules), by hand from
# the definitions: the design from the term list (terms_r_lib.R), the
# generalized model in gologit2's form P(y > j) = F(x'b_j + c_j) with the
# varying columns' coefficients per threshold and every other column's one
# (tm_ord_fit(): Newton on the analytic information, logit or probit), the
# variances (oim, robust n/(n - 1), cluster G/(G - 1)); the margins of each
# category (terms_r_lib.R's items, delta-method SEs from numDeriv's
# Richardson Jacobian); the test of the constraints (LR against the
# proportional odds fit under oim, Wald on the differences of each varying
# column's coefficients otherwise); the term and variable tests (LR from the
# refit without the columns under oim, Wald otherwise); and edge row Y12's
# negative fitted probabilities.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/96b_r_ordreg_vary_terms.R
#
# Reads   <datadir>/sim_terms_ordinal.dta (script 74a); <datadir> the folder named
#         by RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data;
#         and validation/data/sim_ordinal.dta (script 20; edge row Y12)
# Writes  <refdir>/r_ordreg_vary_terms.rds, a data frame of rows in the long
#         form of terms_r_lib.R; <refdir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 96b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_ordreg_vary_terms.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_ordinal.dta"))))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"

specs <- list(
  g1 = list(terms = c("x1", "x2", "c.x1#c.x2", "i.f1"), vary = "c.x1#c.x2", cme = "cme_x1_x2"),
  g2 = list(terms = c("x1", "x2", "c.x1#c.x2", "i.f1"), vary = c("x1", "x2"), cme = "cme_x1_x2"),
  g3 = list(terms = c("x1", "x2", "c.x1#c.x2", "i.f1"), vary = c("x1", "x2", "c.x1#c.x2"), cme = "cme_x1_x2"),
  g4 = list(terms = c("x1", "x2", "i.f1", "i.f1#c.x2"), vary = c("2.f1#c.x2", "3.f1#c.x2"), cme = "cme_x2_f1"),
  g5 = list(terms = c("x1", "c.x1#c.x1", "x2", "i.f1"), vary = "c.x1#c.x1", cme = ""))

# the refit without some columns; NA when it does not converge (no
# maximum: Stata's tlr posts its return code, which 96c reads as
# unavailable = 1)
fit_ll <- function(X, y, w, link, vary) {
  r <- tryCatch(tm_ord_fit(X, y, w, link, po = FALSE, vary = vary), error = function(e) NULL)
  if (is.null(r)) NA_real_ else r$ll
}

run <- function(model, spec_name, sp, case) {
  link <- if (model == "genlogit") "logit" else "probit"
  sec <- se_type(case)
  wtd <- startsWith(case, "pw_")
  d <- d0[complete.cases(d0[, unique(c("yord", tm_vars_of(sp$terms), "cluster_id", if (wtd) "w"))]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  spec <- tm_spec(sp$terms, d, cons = FALSE)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, cbind(Xall, `_cons` = 1))
  keep <- setdiff(idn$keep, "_cons")
  X <- Xall[, keep, drop = FALSE]
  vary <- intersect(sp$vary, keep)
  f <- tm_ord_fit(X, d$yord, w, link, po = FALSE, vary = vary)
  V <- tm_ml_vcov(f$Hi, f$S, sec, d$cluster_id)
  tm_key("ordinal", model, case, spec_name)
  M <- f$mp$M
  thf <- drop(M %*% f$th); names(thf) <- rownames(M)
  Vf <- M %*% V %*% t(M); dimnames(Vf) <- list(rownames(M), rownames(M))
  tm_rows_coef("coef", thf, Vf, omitted = c(idn$empty, idn$collinear), keepeq = TRUE)
  tm_put("fit", "", "", "", "N", nrow(d))
  if (sec == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  if (link == "logit") {
    se <- sqrt(diag(Vf)); s <- tm_stat(thf, se, NULL)
    for (nm in names(thf)) {
      e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm)
      tm_put("ratio", e, t, "", "b", exp(thf[[nm]])); tm_put("ratio", e, t, "", "se", exp(thf[[nm]]) * se[[nm]])
      tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
    }
  }
  m <- tm_ord_model(spec, keep, w, link, f$mp)
  J <- f$mp$E + 1
  eqs <- paste0("out", seq_len(J))
  blk <- function(name, items) tm_rows_block(name, tm_block(m, f$th, V, items), eqs, df = NULL)
  covs <- c("x1", "x2")
  fl <- spec$facs
  blk("ame", tm_ame_items(m, spec, st, covs))
  sm <- tm_means(spec, st, w)
  blk("mem", tm_ame_items(m, spec, sm, covs))
  for (v in covs) tm_put("mem_at", "", v, "", "at", sm$cov[[v]])
  for (fc in names(fl)) for (l in fl[[fc]]) tm_put("mem_at", "", paste0(l, ".", fc), "", "at", sm$fac[[fc]][1, as.character(l)])
  blk("pm_f1", lapply(fl$f1, function(l) tm_item_pm(m, st, "f1", l, paste0(l, ".f1"))))
  difs <- function(items, lab) lapply(seq_along(items)[-1], function(j)
    tm_item_diff(items[[j]], items[[1]], items[[j]]$term, if (lab == "at") paste0("at", j, "vs1") else paste0(j, "vs1.", lab)))
  if (sp$cme == "cme_x1_x2") {
    dv <- tm_moderator(d$x2, w)
    for (j in 1:3) tm_put("mod_x2", "", "x2", paste0("at", j), "value", dv[j])
    a <- lapply(1:3, function(j) tm_item_cov(m, tm_set(st, "x2", dv[j]), "x1", "x1", paste0("at", j)))
    blk("cme_x1_x2", a); blk("dif_x1_x2", difs(a, "at"))
  }
  if (sp$cme == "cme_x2_f1") {
    a <- lapply(fl$f1, function(l) tm_item_cov(m, tm_set(st, "f1", l), "x2", "x2", paste0(l, ".f1")))
    blk("cme_x2_f1", a); blk("dif_x2_f1", difs(a, "f1"))
  }
  # the test of the constraints
  E <- f$mp$E
  if (sec == "oim") {
    llpo <- tm_ord_fit(X, d$yord, w, link, po = TRUE)$ll
    lr <- 2 * (f$ll - llpo); q <- length(vary) * (E - 1)
    tm_rows_test("ctest", "constraints", c(stat = lr, df = q, p = pchisq(lr, q, lower.tail = FALSE)))
  } else {
    C <- do.call(rbind, unlist(lapply(vary, function(cl) lapply(2:E, function(e) {
      r <- setNames(rep(0, length(thf)), names(thf)); r[paste0("eq1:", cl)] <- 1; r[paste0("eq", e, ":", cl)] <- -1; r })), recursive = FALSE))
    cb <- drop(C %*% thf); Wd <- drop(t(cb) %*% solve(C %*% Vf %*% t(C), cb))
    tm_rows_test("ctest", "constraints", c(stat = Wd, df = nrow(C), p = pchisq(Wd, nrow(C), lower.tail = FALSE)))
  }
  # the term and variable tests: a varying column's coefficients in every
  # equation, a parallel column's once (its eq1 entry)
  wn <- function(cols) unlist(lapply(cols, function(cl) if (cl %in% vary) paste0("eq", seq_len(E), ":", cl) else paste0("eq1:", cl)))
  test <- function(cols) {
    if (sec == "oim") {
      llr <- fit_ll(X[, setdiff(colnames(X), cols), drop = FALSE], d$yord, w, link, setdiff(vary, cols))
      if (is.na(llr)) return(c(unavailable = 1))
      q <- length(wn(cols)); lr <- 2 * (f$ll - llr)
      c(stat = lr, df = q, p = pchisq(lr, q, lower.tail = FALSE))
    } else tm_wald(thf, Vf, wn(cols))
  }
  for (t in sp$terms) tm_rows_test("tterm", t, test(tm_term_cols(spec, t, keep)))
  for (v in c("x1", "x2", "f1")) tm_rows_test("tvar", v, test(tm_var_cols(spec, v, keep)))
  cat(sprintf("%-9s %-3s %-10s n %d, k %d, vary %s, ll %.10f, sg %.1e\n", model, spec_name, case, nrow(d), length(keep),
              paste(vary, collapse = " "), f$ll, f$sg))
}

t0 <- Sys.time()
for (model in c("genlogit", "genprobit")) {
  for (s in names(specs)) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) run(model, s, specs[[s]], cs)
}

# edge row Y12: the first 300 rows of sim_ordinal, every column varying
d1 <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_ordinal.dta")))[1:300, ]
d1$yord <- d1$y_ord
spec <- tm_spec(c("x1", "x2", "c.x1#c.x2", "i.f1"), d1, cons = FALSE)
st <- tm_state(spec, d1)
X <- tm_X(spec, st)
f <- tm_ord_fit(X, d1$yord, rep(1, nrow(d1)), "logit", po = FALSE, vary = colnames(X))
V <- tm_ml_vcov(f$Hi, f$S, "oim")
tm_key("ordinal", "genlogit", "oim", "y12")
M <- f$mp$M
thf <- drop(M %*% f$th); names(thf) <- rownames(M)
Vf <- M %*% V %*% t(M); dimnames(Vf) <- list(rownames(M), rownames(M))
tm_rows_coef("coef", thf, Vf, keepeq = TRUE)
tm_put("fit", "", "", "", "N", nrow(d1))
tm_put("fit", "", "", "", "ll", f$ll)
P <- tm_ord_model(spec, colnames(X), rep(1, nrow(d1)), "logit", f$mp)$P(f$th, list(X = X))
mn <- apply(P, 1, min)
tm_put("negp", "", "", "", "n_neg", sum(mn < 0))
tm_put("negp", "", "", "", "min_p", min(mn))
cat(sprintf("y12: n %d, ll %.10f, rows with a negative probability %d, smallest %.6g\n", nrow(d1), f$ll, sum(mn < 0), min(mn)))

rows <- tm_collect()
validation_lib_check("Script 96b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
