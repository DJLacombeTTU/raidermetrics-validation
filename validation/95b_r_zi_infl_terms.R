# 95b_r_zi_infl_terms.R
#
# The R references for terms in the inflation equation of the zero-inflated
# count models (EXTENSIONS_SPEC.md, Section 7.1, pipeline 95): every model,
# case, spec and block of 95_stata_zi_infl_terms.do, computed independently
# of the module and of Stata (R2 rules), by hand from the definitions: both
# equations' designs from their term lists, the transformed covariates
# ln(income), asinh(wealth) and ln(hours) through terms_r_lib.R's tvars, the
# same column in both equations (E1); ZIP and ZINB by the hand-written
# likelihoods of validation/zi_r_lib.R (zi_fit(): both starts, Newton on the
# analytic information), logit or probit inflation, on columns scaled to
# unit norm and unscaled exactly; the variances (oim, robust n/(n - 1),
# cluster G/(G - 1)); the margins on E(y) = (1 - pi) mu through both
# equations (terms_r_lib.R's items, with delta-method SEs from numDeriv's
# Richardson Jacobian), each row's exposure, averaged at the means; the term
# tests of both equations (E4) and each variable's test with its columns in
# both equations (an inflation-only variable's in the inflation equation:
# E2): LR from the refit without the columns under oim, Wald otherwise.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/95b_r_zi_infl_terms.R
#
# Reads   <datadir>/sim_terms_zi.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_zi_infl_terms.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 95b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_zi_infl_terms.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_zi.dta"))))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
TV <- tm_tr_tvars

# terms_r_lib.R's tm_zi_fit() and tm_zi_model() with the inflation link as
# an argument (the library's take the logit)
zi95_fit <- function(X, Z, y, off, w, model, link) {
  sx <- sqrt(colSums(X^2)); sz <- sqrt(colSums(Z^2))
  sp <- zi_spec(y, sweep(X, 2, sx, "/"), sweep(Z, 2, sz, "/"), off, w, model, link)
  f <- zi_fit(sp)
  stopifnot(f$status == "converged")
  s <- c(sx, sz, if (model == "zinb") 1)
  f$theta <- f$theta / s; f$Hi <- f$Hi / outer(s, s); f$S <- sweep(f$S, 2, s, "*")
  f
}
zi95_model <- function(spec, keep, specZ, keepZ, w, off, link) {
  Fz <- if (link == "logit") plogis else pnorm
  fz <- if (link == "logit") dlogis else dnorm
  ebar <- sum(w * exp(off)) / sum(w)
  offs <- function(n) if (n == 1) log(ebar) else off
  kx <- length(keep); kz <- length(keepZ)
  bx <- function(th) th[seq_len(kx)]; gz <- function(th) th[kx + seq_len(kz)]
  list(spec = spec, keep = keep, w = w, eff_bases = union(spec$bases, specZ$bases),
       eff_facs = union(names(spec$facs), names(specZ$facs)),
       facs_levels = c(spec$facs, specZ$facs[setdiff(names(specZ$facs), names(spec$facs))]),
       has_cols = function(v) length(tm_var_cols_base(spec, v, keep)) + length(tm_var_cols_base(specZ, v, keepZ)) > 0,
       designs = function(st) list(X = tm_X(spec, st, keep), Z = tm_X(specZ, st, keepZ), off = offs(st$n)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep), Z = tm_D(specZ, st, v, keepZ)),
       P = function(th, Xs) {
         mu <- exp(drop(Xs$X %*% bx(th)) + Xs$off); p <- Fz(drop(Xs$Z %*% gz(th)))
         matrix((1 - p) * mu, ncol = 1, dimnames = list(NULL, ""))
       },
       dP = function(th, Xs) {
         mu <- exp(drop(Xs$X %*% bx(th)) + Xs$off); zt <- drop(Xs$Z %*% gz(th))
         list(matrix((1 - Fz(zt)) * mu, ncol = 1), matrix(-fz(zt) * mu, ncol = 1))
       },
       idx = function(th, Xs, Ds) list(drop(Ds$X %*% bx(th)), drop(Ds$Z %*% gz(th))))
}

# The specs (count equation, inflation equation, conditional effects), as
# the do-file's
specs <- list(
  infl_prod = list(c = c("x1", "x2", "i.f1"), z = c("x1", "x2", "c.x1#c.x2", "i.f1"), cme = "cme_x1_x2"),
  infl_fxc = list(c = c("x1", "x2", "i.f1"), z = c("x2", "i.f1", "i.f1#c.x2"), cme = "cme_x2_f1"),
  infl_fxf = list(c = c("x1", "x2", "i.f1"), z = c("x2", "i.f1", "i.f2", "i.f1#i.f2"), cme = "cme_f1_f2"),
  infl_sq = list(c = c("x1", "x2", "i.f1"), z = c("x1", "c.x1#c.x1", "x2", "i.f1"), cme = ""),
  e1 = list(c = c("x1", "ihsw", "lninc", "i.f1"), z = c("ihsw", "lninc", "lnhrs", "x2"), cme = ""),
  diff = list(c = c("x1", "x2", "c.x1#c.x2", "i.f1"), z = c("x2", "c.x2#c.x2", "x3", "i.f1"), cme = "cme_x1_x2"))
edges <- list(
  y02 = list(c = c("x1", "x2", "i.f1"), z = c("x2", "i.f1", "i.f2", "i.f1#i.f2")),
  y03 = list(c = c("x1", "x2", "i.f1"), z = c("x2", "c.x1#c.x2", "i.f1")),
  y06 = list(c = c("x1", "x2", "i.f1"), z = c("treat", "c.treat#c.treat", "x2", "i.f1")))
base_of <- function(v) if (!is.null(TV[[v]])) TV[[v]]$base else v

run <- function(model, spec_name, sp, case, edge = FALSE) {
  link <- if (case == "oim_probit") "probit" else "logit"
  sec <- se_type(sub("_probit", "", case))
  wtd <- startsWith(case, "pw_")
  d <- d0
  if (spec_name == "y02") d <- d[!(d$f1 == 3 & d$f2 == 3), , drop = FALSE]
  vars <- unique(c("yzi", "months", vapply(tm_vars_of(c(sp$c, sp$z)), base_of, ""), "cluster_id", if (wtd) "w"))
  d <- d[complete.cases(d[, vars]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  off <- log(d$months)
  spec <- tm_spec(sp$c, d, tvars = TV)
  specZ <- tm_spec(sp$z, d, tvars = TV)
  st <- tm_state_multi(list(spec, specZ), d)
  Xall <- tm_X(spec, st); idn <- tm_ident(spec, Xall); keep <- idn$keep
  Zall <- tm_X(specZ, st); idz <- tm_ident(specZ, Zall); keepZ <- idz$keep
  X <- Xall[, keep, drop = FALSE]; Z <- Zall[, keepZ, drop = FALSE]
  f <- zi95_fit(X, Z, d$yzi, off, w, model, link)
  V <- zi_vcov(f, sec, d$cluster_id)
  sn <- c(paste0("yzi:", keep), paste0("inflate:", keepZ), if (model == "zinb") ":/lnalpha")
  th <- setNames(f$theta, sn); dimnames(V) <- list(sn, sn)
  tm_key("zi", model, case, spec_name)
  om <- c(idn$empty, idn$collinear); omz <- c(idz$empty, idz$collinear)
  tm_rows_coef("coef", th, V, omitted = c(if (length(om)) paste0("yzi:", om), if (length(omz)) paste0("inflate:", omz)),
               keepeq = TRUE)
  tm_put("fit", "", "", "", "N", nrow(d))
  if (sec == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(d$cluster_id)))
  tm_put("fit", "", "", "", "ll", f$ll)
  se <- sqrt(diag(V)); s <- tm_stat(th, se, NULL)
  for (nm in sn) {
    e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm); ex <- e == "yzi"
    tm_put("ratio", e, t, "", "b", if (ex) exp(th[[nm]]) else th[[nm]]); tm_put("ratio", e, t, "", "se", if (ex) exp(th[[nm]]) * se[[nm]] else se[[nm]])
    tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
  }
  if (model == "zinb") {
    la <- th[[":/lnalpha"]]; sla <- se[[":/lnalpha"]]
    tm_put("ratio", "_diparm1", "alpha", "", "b", exp(la)); tm_put("ratio", "_diparm1", "alpha", "", "se", exp(la) * sla)
  }
  for (o in om) tm_put("ratio", "yzi", o, "", "omitted", 1)
  for (o in omz) tm_put("ratio", "inflate", o, "", "omitted", 1)
  m <- zi95_model(spec, keep, specZ, keepZ, w, off, link)
  blk <- function(name, items) tm_rows_block(name, tm_block(m, th, V, items), "", df = NULL)
  eb <- m$eff_bases
  covs <- eb[vapply(eb, function(v) m$has_cols(v), TRUE)]
  fl <- m$facs_levels
  blk("ame", tm_ame_items(m, spec, st, covs))
  if (spec_name == "y02") {
    for (fc in c("f1", "f2")) blk(paste0("pm_", fc), lapply(fl[[fc]], function(l) tm_item_pm(m, st, fc, l, paste0(l, ".", fc))))
  }
  if (!edge) {
    sm <- tm_means(spec, st, w)
    smz <- tm_means(specZ, st, w)
    sm$cov[names(smz$cov)] <- smz$cov; sm$fac[names(smz$fac)] <- smz$fac
    blk("mem", tm_ame_items(m, spec, sm, covs))
    for (v in covs) tm_put("mem_at", "", v, "", "at", sm$cov[[v]])
    for (fc in names(fl)) for (l in fl[[fc]]) tm_put("mem_at", "", paste0(l, ".", fc), "", "at", sm$fac[[fc]][1, as.character(l)])
    for (fc in names(fl)) blk(paste0("pm_", fc), lapply(fl[[fc]], function(l) tm_item_pm(m, st, fc, l, paste0(l, ".", fc))))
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
    if (sp$cme == "cme_f1_f2") {
      lv1 <- fl$f1; lv2 <- fl$f2
      a <- lapply(lv1[-1], function(l1) lapply(lv2, function(l2) tm_item_dc(m, tm_set(st, "f2", l2), "f1", l1, lv1[1], paste0(l1, ".f1"), paste0(l2, ".f2"))))
      blk("cme_f1_f2", unlist(a, recursive = FALSE))
      blk("dif_f1_f2", unlist(lapply(a, function(x) difs(x, "f2")), recursive = FALSE))
    }
    # the tests (Section 4.7): LR under oim from the refit without the
    # columns, Wald otherwise
    # a restricted fit that does not converge (no maximum: Stata's tlr posts
    # its return code, r(430)) gives the test as unavailable, quantity
    # unavailable = 1, which 95c compares with Stata's rc row
    refit <- function(drop, dropz) {
      r <- tryCatch(zi95_fit(X[, setdiff(colnames(X), drop), drop = FALSE], Z[, setdiff(colnames(Z), dropz), drop = FALSE],
                             d$yzi, off, w, model, link), error = function(e) NULL)
      if (is.null(r)) NA_real_ else r$ll
    }
    test <- function(cx, cz) {
      nm <- c(if (length(cx)) paste0("yzi:", cx), if (length(cz)) paste0("inflate:", cz))
      if (sec == "oim") {
        llr <- refit(cx, cz)
        if (is.na(llr)) return(c(unavailable = 1))
        lr <- 2 * (f$ll - llr); c(stat = lr, df = length(nm), p = pchisq(lr, length(nm), lower.tail = FALSE))
      } else tm_wald(th, V, nm)
    }
    for (t in sp$c) tm_rows_test("tterm", t, test(tm_term_cols(spec, t, keep), character(0)))
    for (t in sp$z) tm_rows_test("tterm", paste0("inflate:", t), test(character(0), tm_term_cols(specZ, t, keepZ)))
    for (v in covs) tm_rows_test("tvar", v, test(tm_var_cols_base(spec, v, keep), tm_var_cols_base(specZ, v, keepZ)))
    for (fc in names(fl)) tm_rows_test("tvar", fc, test(tm_var_cols(spec, fc, keep), tm_var_cols(specZ, fc, keepZ)))
  }
  cat(sprintf("%-5s %-10s %-11s n %d, kx %d, kz %d, ll %.10f, start %s, omitted %s\n", model, spec_name, case, nrow(d), length(keep),
              length(keepZ), f$ll, f$start, paste(c(om, paste0("inflate:", omz)), collapse = " ")))
}

t0 <- Sys.time()
for (model in c("zip", "zinb")) {
  for (s in names(specs)) {
    cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster", if (s == "infl_prod") "oim_probit")
    for (cs in cases) run(model, s, specs[[s]], cs)
  }
  for (e in names(edges)) for (cs in c("oim", "cluster")) run(model, e, edges[[e]], cs, edge = TRUE)
}
rows <- tm_collect()
validation_lib_check("Script 95b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
