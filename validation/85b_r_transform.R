# 85b_r_transform.R
#
# The R references for log and inverse hyperbolic sine (IHS) terms
# (INTERACTIONS_SPEC.md, Section 9.2, pipeline 85): every family, model, case
# and block of 85_stata_transform.do, computed independently of the module and
# of Stata (R2 rules), by hand from the definitions.
#   Part A: the transformed model x1 i.f1 lninc ihsw lnhrs c.lninc#c.x1
#     c.ihsw#c.ihsw c.lnhrs#c.lnhrs, the transformations inside the design
#     (terms_r_lib.R's tvars: ln(income), asinh(wealth), ln(hours)), so that
#     every effect is per unit of the base variable by the chain rule and
#     the MEM is at the transformation of the mean (Sections 2.2, 3.2, 3.4);
#     each family by the fits of pipelines 75 to 84 (terms_r_lib.R, and
#     count_r_lib.R, zi_r_lib.R, limreg_r_lib.R, panel_r_lib.R); the blocks
#     of tm_tr_blocks(). marginaleffects' slopes() is not used: X1 found its
#     finite difference short of 1e-8 (Section 9.5, item 1).
#   Part B: the log outcome's percentage effects (Section 3.10: 100 x the
#     AME on the log scale; the factor levels' average of 100 (exp(Delta_i) -
#     1); the elasticity of ln(income), its coefficient) and the IHS
#     outcome's elasticities at the means and units check (Section 3.11;
#     Bellemare and Wichman's formulas, mean(y) and mean(x) fixed), Linear
#     and Panel Regression, every case.
# Delta-method SEs from numDeriv's Richardson Jacobian (terms_r_lib.R).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/85b_r_transform.R
#
# Reads   <datadir>/sim_terms_<family>.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_transform.rds, a data frame of rows in the long
#         form of terms_r_lib.R; <refdir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/limreg_r_lib.R")
source("validation/panel_r_lib.R")
source("validation/terms_r_lib.R")
source("validation/mc_parallel.R")
validation_lib_use("Script 85b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_transform.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
rd <- function(f) as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, paste0("sim_terms_", f, ".dta")))))
se_type <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
TV <- tm_tr_tvars
TT <- tm_tr_terms
vars_tr <- c("x1", "f1", "income", "wealth", "hours")
prep <- function(d, yv, case, extra = character(0)) {
  wtd <- grepl("pw", case)
  d <- d[complete.cases(d[, unique(c(yv, vars_tr, "cluster_id", extra, if (wtd) "w"))]), , drop = FALSE]
  list(d = d, w = if (wtd) d$w else rep(1, nrow(d)))
}
design <- function(d, cons = TRUE) {
  spec <- tm_spec(TT, d, tvars = TV, cons = cons)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, if (cons) Xall else cbind(Xall, `_cons` = 1))
  keep <- if (cons) idn$keep else setdiff(idn$keep, "_cons")
  list(spec = spec, st = st, X = Xall[, keep, drop = FALSE], keep = keep, om = c(idn$empty, idn$collinear))
}
fitrows <- function(N, G, ll = NULL, df = NULL) {
  tm_put("fit", "", "", "", "N", N)
  if (!is.null(G)) tm_put("fit", "", "", "", "N_clust", G)
  if (!is.null(ll)) tm_put("fit", "", "", "", "ll", ll)
  if (!is.null(df)) tm_put("fit", "", "", "", "df_r", df)
}

# ============================================================== Part A
# linear (75)
d0 <- rd("ols")
for (cs in c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")) {
  p <- prep(d0, "y", cs); d <- p$d; w <- p$w; D <- design(d)
  f <- tm_ols_fit(D$X, d$y, w, cs, d$cluster_id)
  tm_key("linear", "ols", cs, "tr")
  tm_rows_coef("coef", f$b, f$V, df = f$df, omitted = D$om)
  fitrows(f$n, if (grepl("cluster", cs)) f$G, df = f$df)
  tm_tr_blocks(tm_lin_model(D$spec, D$keep, w), f$b, f$V, D$spec, D$st, D$keep, w, d, df = f$df, eqs = "")
}
cat("linear done\n")

# binary and fractional (76, 79)
for (fam in c("binary", "fractional")) {
  d0 <- rd(fam); yv <- if (fam == "binary") "ybin" else "yfrac"
  for (link in c("logit", "probit")) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    p <- prep(d0, yv, cs); d <- p$d; w <- p$w; D <- design(d)
    f <- tm_bern_fit(D$X, d[[yv]], w, link)
    V <- tm_ml_vcov(f$Hi, f$S, se_type(cs), d$cluster_id)
    tm_key(fam, link, cs, "tr")
    tm_rows_coef("coef", f$th, V, omitted = D$om)
    fitrows(nrow(d), if (se_type(cs) == "cluster") length(unique(d$cluster_id)), ll = f$ll)
    if (link == "logit") tm_rows_ratio("ratio", f$th, V, omitted = D$om)
    refit <- function(drop) tm_bern_fit(D$X[, setdiff(colnames(D$X), drop), drop = FALSE], d[[yv]], w, link)$ll
    tm_tr_blocks(tm_bern_model(D$spec, D$keep, w, link), f$th, V, D$spec, D$st, D$keep, w, d, eqs = "",
                 lr_refit = if (fam == "binary" && cs == "oim") refit, ll = f$ll)
  }
}
cat("binary, fractional done\n")

# ordered (77): proportional odds and the generalized model (x1 varying)
d0 <- rd("ordinal")
for (model in c("ologit", "oprobit", "genlogit", "genprobit")) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
  link <- if (grepl("logit", model)) "logit" else "probit"; po <- !startsWith(model, "gen")
  vary <- if (po) character(0) else "x1"
  p <- prep(d0, "yord", cs); d <- p$d; w <- p$w; D <- design(d, cons = FALSE)
  f <- tm_ord_fit(D$X, d$yord, w, link, po = po, vary = vary)
  V <- tm_ml_vcov(f$Hi, f$S, se_type(cs), d$cluster_id)
  tm_key("ordinal", model, cs, "tr")
  M <- f$mp$M
  if (po) {
    # the cutpoints as Stata names them, /cut1 .., with no statistic or
    # p-value (Stata reports none)
    thp <- f$th; names(thp) <- sub("^cut", "/cut", names(thp)); Vp <- V; dimnames(Vp) <- list(names(thp), names(thp))
    tm_rows_coef("coef", thp, Vp, omitted = D$om, nostat = grep("^/cut", names(thp), value = TRUE))
    if (link == "logit") {
      se <- sqrt(diag(V)); s <- tm_stat(f$th, se, NULL)
      for (nm in names(f$th)) {
        # the cutpoints as Stata names them (/cut1 ..), with no statistic
        cut <- startsWith(nm, "cut"); pn <- if (cut) sub("^cut", "/cut", nm) else nm
        tm_put("ratio", "", pn, "", "b", if (cut) f$th[[nm]] else exp(f$th[[nm]]))
        tm_put("ratio", "", pn, "", "se", if (cut) se[[nm]] else exp(f$th[[nm]]) * se[[nm]])
        if (!cut) { tm_put("ratio", "", nm, "", "stat", s$stat[[nm]]); tm_put("ratio", "", nm, "", "p", s$p[[nm]]) }
      }
    }
  } else {
    thf <- drop(M %*% f$th); names(thf) <- rownames(M)
    Vf <- M %*% V %*% t(M); dimnames(Vf) <- list(rownames(M), rownames(M))
    tm_rows_coef("coef", thf, Vf, keepeq = TRUE)
    if (link == "logit") {
      se <- sqrt(diag(Vf)); s <- tm_stat(thf, se, NULL)
      for (nm in names(thf)) {
        e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm)
        tm_put("ratio", e, t, "", "b", exp(thf[[nm]])); tm_put("ratio", e, t, "", "se", exp(thf[[nm]]) * se[[nm]])
        tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
      }
    }
  }
  fitrows(nrow(d), if (se_type(cs) == "cluster") length(unique(d$cluster_id)), ll = f$ll)
  wn <- if (po) NULL else function(cols) unlist(lapply(cols, function(c) if (c %in% vary) paste0("eq", 1:3, ":", c) else paste0("eq1:", c)))
  refit <- function(drop) tm_ord_fit(D$X[, setdiff(colnames(D$X), drop), drop = FALSE], d$yord, w, link, po = po, vary = setdiff(vary, drop))$ll
  tm_tr_blocks(tm_ord_model(D$spec, D$keep, w, link, f$mp), f$th, V, D$spec, D$st, D$keep, w, d, eqs = paste0("out", 1:4),
               wald_names = wn, lr_refit = if (cs == "oim") refit, ll = f$ll, tp = FALSE)
}
cat("ordered done\n")

# multinomial (78): the ten model-case jobs as the replications of
# validation/mc_parallel.R's mc_run(), each from its own data and fit, put
# back in the serial order, so the rows are byte-identical whatever the
# number of workers (the owner's decision 2 of 2026-11-15: the multinomial
# probit's margins take hours serially). Workers: RAIDERMETRICS_MC_WORKERS,
# or 8. The rows so far are kept aside while the jobs run (one worker runs
# them in this process) and the jobs' rows appended after them
d0 <- rd("multinomial")
mn_jobs <- expand.grid(cs = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"), model = c("mlogit", "mprobit"),
                       stringsAsFactors = FALSE)[, c("model", "cs")]
mn_job <- function(r) {
  tm_rows$out <- list()
  model <- mn_jobs$model[r]; cs <- mn_jobs$cs[r]
  link <- if (model == "mlogit") "logit" else "probit"
  p <- prep(d0, "ymn", cs); d <- p$d; w <- p$w; D <- design(d)
  f <- tm_mn_fit(D$X, d$ymn, w, link)
  V <- tm_ml_vcov(f$Hi, f$S, se_type(cs), d$cluster_id)
  tm_key("multinomial", model, cs, "tr")
  tm_rows_coef("coef", f$th, V, keepeq = TRUE)
  fitrows(nrow(d), if (se_type(cs) == "cluster") length(unique(d$cluster_id)), ll = f$ll)
  if (link == "logit") {
    se <- sqrt(diag(V)); s <- tm_stat(f$th, se, NULL)
    for (nm in names(f$th)) {
      e <- sub(":.*$", "", nm); t <- sub("^[^:]*:", "", nm)
      tm_put("ratio", e, t, "", "b", exp(f$th[[nm]])); tm_put("ratio", e, t, "", "se", exp(f$th[[nm]]) * se[[nm]])
      tm_put("ratio", e, t, "", "stat", s$stat[[nm]]); tm_put("ratio", e, t, "", "p", s$p[[nm]])
    }
  }
  refit <- function(drop) tm_mn_fit(D$X[, setdiff(colnames(D$X), drop), drop = FALSE], d$ymn, w, link)$ll
  tm_tr_blocks(tm_mn_model(D$spec, D$keep, w, link, 3), f$th, V, D$spec, D$st, D$keep, w, d, eqs = paste0("out", 1:3),
               wald_names = function(cols) tm_mn_names(cols, 3), lr_refit = if (cs == "oim") refit, ll = f$ll, tp = FALSE)
  list(rows = tm_collect())
}
mn_setup <- function() {
  source("validation/r_validation_lib.R")
  source("validation/terms_r_lib.R")
  validation_lib_use("Script 85b worker", c("haven", "numDeriv"))
}
kept <- tm_rows$out
mn_res <- mc_run(seq_len(nrow(mn_jobs)), mn_job, seed = function(r) 85000 + r, setup = mn_setup,
                 export = c("d0", "mn_jobs", "mn_job", "prep", "design", "fitrows", "se_type", "vars_tr", "TT", "TV"),
                 script = "Script 85b, multinomial")
tm_rows$out <- c(kept, list(mn_res$rows))
cat("multinomial done\n")

# count (80)
d0 <- rd("count")
for (model in c("poisson", "nb2", "poisson_ni")) {
  fam <- if (model == "nb2") "nb2" else "poisson"; yv <- if (model == "poisson_ni") "ynonint" else "ycnt"
  for (cs in if (model == "poisson_ni") c("oim", "robust") else c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    p <- prep(d0, yv, cs, "months"); d <- p$d; w <- p$w; D <- design(d); off <- log(d$months)
    f <- tm_cnt_fit(D$X, d[[yv]], off, w, fam)
    V <- cnt_vcov(f, se_type(cs), d$cluster_id)
    names(f$th)[names(f$th) == "lnalpha"] <- "/lnalpha"; dimnames(V) <- list(names(f$th), names(f$th))
    tm_key("count", model, cs, "tr")
    tm_rows_coef("coef", f$th, V, omitted = D$om, nostat = "/lnalpha")
    fitrows(nrow(d), if (se_type(cs) == "cluster") length(unique(d$cluster_id)), ll = f$ll)
    se <- sqrt(diag(V)); s <- tm_stat(f$th, se, NULL)
    for (nm in names(f$th)) {
      raw <- nm == "/lnalpha"
      tm_put("ratio", "", nm, "", "b", if (raw) f$th[[nm]] else exp(f$th[[nm]]))
      tm_put("ratio", "", nm, "", "se", if (raw) se[[nm]] else exp(f$th[[nm]]) * se[[nm]])
      if (!raw) { tm_put("ratio", "", nm, "", "stat", s$stat[[nm]]); tm_put("ratio", "", nm, "", "p", s$p[[nm]]) }
    }
    if ("/lnalpha" %in% names(f$th)) {
      la <- f$th[["/lnalpha"]]; sla <- sqrt(V["/lnalpha", "/lnalpha"])
      tm_put("ratio", "", "alpha", "", "b", exp(la)); tm_put("ratio", "", "alpha", "", "se", exp(la) * sla)
    }
    refit <- function(drop) tm_cnt_fit(D$X[, setdiff(colnames(D$X), drop), drop = FALSE], d[[yv]], off, w, fam)$ll
    tm_tr_blocks(tm_cnt_model(D$spec, D$keep, w, off), f$th, V, D$spec, D$st, D$keep, w, d, eqs = "",
                 lr_refit = if (cs == "oim") refit, ll = f$ll)
  }
}
cat("count done\n")

# zero inflation (81)
d0 <- rd("zi")
for (model in c("zip", "zinb")) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
  p <- prep(d0, "yzi", cs, c("months", "x2")); d <- p$d; w <- p$w; off <- log(d$months)
  spec <- tm_spec(TT, d, tvars = TV); specZ <- tm_spec(c("x2", "i.f1"), d)
  st <- tm_state_multi(list(spec, specZ), d)
  Xall <- tm_X(spec, st); keep <- tm_ident(spec, Xall)$keep
  Zall <- tm_X(specZ, st); keepZ <- tm_ident(specZ, Zall)$keep
  X <- Xall[, keep, drop = FALSE]; Z <- Zall[, keepZ, drop = FALSE]
  f <- tm_zi_fit(X, Z, d$yzi, off, w, model)
  V <- zi_vcov(f, se_type(cs), d$cluster_id)
  sn <- c(paste0("yzi:", keep), paste0("inflate:", keepZ), if (model == "zinb") ":/lnalpha")
  th <- setNames(f$theta, sn); dimnames(V) <- list(sn, sn)
  tm_key("zi", model, cs, "tr")
  tm_rows_coef("coef", th, V, keepeq = TRUE)
  fitrows(nrow(d), if (se_type(cs) == "cluster") length(unique(d$cluster_id)), ll = f$ll)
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
  m <- tm_zi_model(spec, keep, specZ, keepZ, w, off, eff_bases = union(spec$bases, specZ$bases))
  refit <- function(drop) tm_zi_fit(X[, setdiff(colnames(X), drop), drop = FALSE], Z, d$yzi, off, w, model)$ll
  tm_tr_blocks(m, th, V, spec, st, keep, w, d, eqs = "", wald_names = function(cols) paste0("yzi:", cols),
               lr_refit = if (cs == "oim") refit, ll = f$ll, pn = function(x) paste0("yzi:", x))
}
cat("zero inflation done\n")

# Tobit, truncated (82) and interval (83)
for (model in c("tobit", "truncated", "intreg")) {
  d0 <- rd(if (model == "intreg") "interval" else "tobit")
  cases <- switch(model, tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim"),
                  truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster"),
                  intreg = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))
  for (cs in cases) {
    yv <- switch(model, tobit = "ycens", truncated = "ytr", intreg = "yy")
    if (model == "intreg") { p <- prep(d0, "x1", cs); d <- p$d; w <- p$w } else { p <- prep(d0, yv, cs); d <- p$d; w <- p$w }
    lim <- sub("_.*$", "", cs)
    if (model == "tobit") {
      a <- if (lim == "upper") -Inf else 0; b <- if (lim == "lower") Inf else 4
      rows <- lim_rows(d$ycens, "tobit", lower = if (is.finite(a)) a, upper = if (is.finite(b)) b, w = w); stats <- c("xb", "pr", "e", "ystar")
    } else if (model == "truncated") {
      a <- 0; b <- Inf; rows <- lim_rows(d$ytr, "truncated", lower = 0, w = w); stats <- c("xb", "pr", "e")
    } else {
      a <- 0; b <- 4; rows <- lim_rows(NULL, "interval", w = w, lo = d$ylo, hi = d$yhi); stats <- c("xb", "pr", "e", "ystar")
    }
    D <- design(d)
    f <- tm_lim_fit(D$X, rows)
    V <- lim_vcov(f, se_type(cs), d$cluster_id)
    sn <- c(paste0(yv, ":", D$keep), ":/lnsigma")  # posted as Stata names it: eq "", /lnsigma
    th <- setNames(f$th, sn); dimnames(V) <- list(sn, sn)
    tm_key(if (model == "intreg") "interval" else "limreg", model, cs, "tr")
    tm_rows_coef("coef", th, V, keepeq = TRUE)
    fitrows(nrow(d), if (se_type(cs) == "cluster") length(unique(d$cluster_id)), ll = f$ll)
    pn <- function(x) paste0(yv, ":", x)
    refit <- function(drop) tm_lim_fit(D$X[, setdiff(colnames(D$X), drop), drop = FALSE], rows)$ll
    lr <- grepl("oim", cs) && !grepl("pw", cs)
    tm_tr_blocks(tm_lim_model(D$spec, D$keep, w, stats, a, b), th, V, D$spec, D$st, D$keep, w, d, eqs = stats,
                 wald_names = pn, lr_refit = if (lr) refit, ll = f$ll, pn = pn)
  }
}
cat("Tobit family done\n")

# panel (84)
d0 <- rd("panel"); d0 <- d0[order(d0$id, d0$t), ]
panel_fit <- function(est, cs, y, X, d, rows_all = TRUE) {
  se <- sub("^[^_]*_", "", cs); vt <- if (se == "model") "model" else "cluster"
  wv <- if (se == "pw") d$w else NULL; id <- d$id; G <- length(unique(id))
  if (est == "pool") { f <- pr_pool(y, X, id, wv); return(list(b = f$b, V = f$V[[vt]], om = f$omitted, df = if (vt == "model") f$N - f$K else G - 1,
                                                              rows = seq_len(nrow(d)), w = if (is.null(wv)) rep(1, nrow(d)) else wv, N = nrow(d), G = if (vt == "cluster") G)) }
  if (est == "fe") { f <- pr_fe(y, X[, colnames(X) != "_cons", drop = FALSE], id, wv)
    return(list(b = f$b, V = f$V[[vt]], om = f$omitted, df = if (vt == "model") f$df_r else G - 1, rows = seq_len(nrow(d)),
                w = if (is.null(wv)) rep(1, nrow(d)) else wv, N = nrow(d), G = if (vt == "cluster") G)) }
  if (est == "fd") {
    lc <- setdiff(colnames(X), "_cons")
    fdd <- pr_fd_data(y, X, id, d$t, 1, lc); wfd <- if (is.null(wv)) NULL else wv[fdd$keep]
    f <- pr_pool(fdd$y, fdd$X, fdd$id, wfd)
    b <- f$b; names(b) <- sub("^D\\.", "", names(b)); V <- f$V[[vt]]; dimnames(V) <- list(names(b), names(b))
    Gf <- length(unique(fdd$id))
    # the margins average over every row that enters a difference (a
    # differenced row and the row before it; the owner's decision 4 of
    # 2026-11-15, 84's ame_all and mem_all); N and df are the differences'
    kp <- which(fdd$keep)
    prev <- match(paste(id[kp], d$t[kp] - 1), paste(id, d$t))
    ent <- sort(unique(c(kp, prev[!is.na(prev)])))
    return(list(b = b, V = V, om = sub("^D\\.", "", f$omitted), df = if (vt == "model") f$N - f$K else Gf - 1, rows = ent,
                w = if (is.null(wv)) rep(1, length(ent)) else wv[ent], N = f$N, G = if (vt == "cluster") Gf))
  }
  if (est == "be") { f <- pr_be(y, X, id); return(list(b = f$b, V = f$V$model, om = f$omitted, df = f$n - f$K, rows = seq_len(nrow(d)),
                                                     w = rep(1, nrow(d)), N = nrow(d), G = NULL)) }
  f <- pr_re(y, X, id)
  list(b = f$b, V = f$V[[vt]], om = f$omitted, df = NULL, rows = seq_len(nrow(d)), w = rep(1, nrow(d)), N = nrow(d), G = if (vt == "cluster") G)
}
pcases <- c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw", "be_model", "re_model", "re_cluster")
D <- design(d0)
for (cs in pcases) {
  est <- sub("_.*$", "", cs)
  f <- panel_fit(est, cs, d0$y, D$X, d0)
  tm_key("panel", est, cs, "tr")
  tm_rows_coef("coef", f$b, f$V, df = f$df, omitted = f$om)
  fitrows(f$N, f$G, df = f$df)
  ds <- d0[f$rows, ]; sts <- tm_state(D$spec, ds)
  tm_tr_blocks(tm_lin_model(D$spec, names(f$b), f$w), f$b, f$V, D$spec, sts, names(f$b), f$w, ds, df = f$df, eqs = "", pm = est != "fd")
}
cat("panel done\n")

# ============================================================== Part B
logy_terms <- c("x1", "x2", "treat", "i.f1", "lninc", "ihsw", "c.x1#c.x2", "i.f1#c.x2")
ihsy_terms <- c("x1", "x2", "treat", "i.f1", "lninc", "ihsw", "c.x1#c.x2", "i.f1#c.x2")
outcome_blocks <- function(kind, b, V, df, spec, sts, keep, w, ds, yv) {
  m <- tm_lin_model(spec, keep, w)
  if (kind == "logy") {
    B <- tm_block(m, b, V, lapply(c("x1", "x2", "treat"), function(v) tm_item_cov(m, sts, v, v)))
    B$est <- 100 * B$est; B$V <- 10000 * B$V
    tm_rows_block("pct", B, "", df = df)
    for (l in 2:3) {
      X1 <- tm_X(spec, tm_set(sts, "f1", l), keep); X0 <- tm_X(spec, tm_set(sts, "f1", 1), keep)
      fn <- function(t) sum(w * 100 * (exp(drop((X1 - X0) %*% t[keep])) - 1)) / sum(w)
      dl <- tm_delta(fn, b, V)
      tm_put("pct", "", paste0(l, ".f1"), "", "b", fn(b)); tm_put("pct", "", paste0(l, ".f1"), "", "se", sqrt(dl$V[1, 1]))
    }
    tm_put("pct", "", "income", "", "b", b[["lninc"]]); tm_put("pct", "", "income", "", "se", sqrt(V["lninc", "lninc"]))
    # the IHS covariate: 100 x the AME per unit of wealth (Section 3.10)
    Bw <- tm_block(m, b, V, list(tm_item_cov(m, sts, "wealth", "wealth")))
    tm_put("pct", "", "wealth", "", "b", 100 * Bw$est[1]); tm_put("pct", "", "wealth", "", "se", 100 * sqrt(Bw$V[1, 1]))
    return(invisible(NULL))
  }
  # the IHS outcome's elasticities at the means (Section 3.11)
  W <- sum(w); mn <- function(x) sum(w * x) / W
  ym <- mn(ds[[yv]]); sy <- sqrt(ym^2 + 1) / ym
  m1 <- mn(ds$x1); m2 <- mn(ds$x2); mt <- mn(ds$treat); mw <- mn(ds$wealth); p2 <- mn(ds$f1 == 2); p3 <- mn(ds$f1 == 3)
  fn <- function(t) c(
    x1 = (t[["x1"]] + t[["c.x1#c.x2"]] * m2) * m1 * sy,
    x2 = (t[["x2"]] + t[["c.x1#c.x2"]] * m1 + t[["2.f1#c.x2"]] * p2 + t[["3.f1#c.x2"]] * p3) * m2 * sy,
    treat = t[["treat"]] * mt * sy,
    income = t[["lninc"]] * sy,
    wealth = t[["ihsw"]] * mw / sqrt(mw^2 + 1) * sy,
    `2.f1` = 100 * (sinh(asinh(ym) + t[["2.f1"]] + t[["2.f1#c.x2"]] * m2) / ym - 1),
    `3.f1` = 100 * (sinh(asinh(ym) + t[["3.f1"]] + t[["3.f1#c.x2"]] * m2) / ym - 1))
  e <- fn(b); dl <- tm_delta(fn, b, V)
  for (i in seq_along(e)) {
    tm_put("elas", "", names(e)[i], "", "b", e[[i]]); tm_put("elas", "", names(e)[i], "", "se", sqrt(dl$V[i, i]))
    for (j in seq_along(e)) tm_put("elas", "", paste0(names(e)[i], "|"), paste0(names(e)[j], "|"), "V", dl$V[i, j])
  }
  e
}
for (fam in c("linear", "panel")) {
  d0 <- if (fam == "linear") rd("ols") else { x <- rd("panel"); x[order(x$id, x$t), ] }
  d0$ly <- log(d0$ypos); d0$iy <- asinh(d0$yihs); d0$iy100 <- asinh(d0$yihs / 100); d0$yihs100 <- d0$yihs / 100
  cases <- if (fam == "linear") c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster") else pcases
  for (cs in cases) {
    est <- if (fam == "linear") "ols" else sub("_.*$", "", cs)
    E <- list()
    for (sp in c("logy", "ihsy", "ihsy100")) {
      terms <- if (sp == "logy") logy_terms else ihsy_terms
      yy <- switch(sp, logy = "ly", ihsy = "iy", ihsy100 = "iy100")
      spec <- tm_spec(terms, d0, tvars = TV)
      if (fam == "linear") {
        wtd <- grepl("pw", cs); w <- if (wtd) d0$w else rep(1, nrow(d0))
        X <- tm_X(spec, tm_state(spec, d0)); keep <- tm_ident(spec, X)$keep
        f0 <- tm_ols_fit(X[, keep, drop = FALSE], d0[[yy]], w, cs, d0$cluster_id)
        f <- list(b = f0$b, V = f0$V, df = f0$df, om = character(0), rows = seq_len(nrow(d0)), w = w, N = f0$n, G = if (grepl("cluster", cs)) f0$G)
      } else {
        X <- tm_X(spec, tm_state(spec, d0))
        f <- panel_fit(est, cs, d0[[yy]], X, d0)
      }
      tm_key(fam, est, cs, sp)
      tm_rows_coef("coef", f$b, f$V, df = f$df, omitted = f$om)
      fitrows(f$N, f$G, df = f$df)
      ds <- d0[f$rows, ]; sts <- tm_state(spec, ds)
      E[[sp]] <- outcome_blocks(if (sp == "logy") "logy" else "ihsy", f$b, f$V, f$df, spec, sts, names(f$b), f$w, ds,
                                if (sp == "ihsy100") "yihs100" else "yihs")
    }
    tm_key(fam, est, cs, "ihsy")
    for (nm in names(E$ihsy)) {
      e1 <- E$ihsy[[nm]]; e2 <- E$ihsy100[[nm]]
      tm_put("units", "", nm, "", "e1", e1); tm_put("units", "", nm, "", "e100", e2)
      tm_put("units", "", nm, "", "change", if (abs(e1) < 1e-8) e2 - e1 else 100 * (e2 - e1) / abs(e1))
    }
  }
}
cat("Part B done\n")

rows <- tm_collect()
validation_lib_check("Script 85b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
cat(sprintf("Wrote %s (%d rows)\n", target, nrow(rows)))
