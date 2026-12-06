# 84b_r_panel_terms.R
#
# The R references for Panel Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 84): every estimator, case and block of
# 84_stata_panel_terms.do, computed independently of the module and of Stata
# (R2 rules), by hand from the definitions: the pooled design from the term
# list (terms_r_lib.R), every product built from the raw rows; then each
# estimator's step on its columns by validation/panel_r_lib.R (pr_pool(),
# pr_fe(), pr_fd_data() with pr_pool(), pr_be(), pr_re(), pr_cre(): the
# within demeaning, the differences, the unit means, the quasi-demeaning, all
# applied to the product columns as to any other; Section 4.1); the
# margins of Sections 3.2 to 3.7 on the linear prediction by terms_r_lib.R,
# with delta-method SEs from numDeriv's Richardson Jacobian, over the rows of
# each fit (for first differences, the differenced rows, at their current
# period); under fixed effects and first differences, no effect of z (not
# identified) and, for first differences, no predictive margins (X1-A); the
# turning point (Section 3.8); the Wald tests of each term and each variable
# (Section 3.9): F on (q, df_r), chi2 for random effects; the Mundlak model,
# its test, and the assertion that its time-varying coefficients equal fixed
# effects'; the Hausman test (sigmamore). Cross-check, reported, not a
# reference: plm's within estimator with the interactions in its formula.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/84b_r_panel_terms.R
#
# Reads   <datadir>/sim_terms_panel.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_panel.rds, a data frame of rows in the long form
#         of terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference; and
#         <outdir>/84b_r_panel_crosscheck.csv, the reported cross-checks
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
source("validation/panel_r_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 84b", c("haven", "numDeriv", "plm"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_panel.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_panel.dta"))))
d0 <- d0[order(d0$id, d0$t), ]
xc <- list()
add_xc <- function(case, item, value) xc[[length(xc) + 1]] <<- data.frame(case = case, item = item, value = value)

pterms <- c(tm_main_terms, "z", "c.x1#c.z")
pvars <- c(tm_main_vars, "z")
lin_model <- function(spec, keep, w) list(
  spec = spec, keep = keep, w = w,
  designs = function(st) list(X = tm_X(spec, st, keep)),
  ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
  P = function(th, Xs) matrix(drop(Xs$X %*% th[keep]), ncol = 1, dimnames = list(NULL, "")),
  dP = function(th, Xs) list(matrix(1, nrow(Xs$X), 1)),
  idx = function(th, Xs, Ds) list(drop(Ds$X %*% th[keep])))

d <- d0
spec <- tm_spec(pterms, d)
st <- tm_state(spec, d)
Xall <- tm_X(spec, st)
stopifnot(identical(colnames(Xall)[ncol(Xall)], "_cons"))
y <- d$y; id <- d$id

res <- list()
blocks <- function(est, case, b, V, df, w, rows = seq_len(nrow(d)), withz = TRUE) {
  keep <- names(b)
  ds <- d[rows, ]
  sts <- tm_state(spec, ds)
  m <- lin_model(spec, keep, w)
  tl <- setdiff(pterms, if (!withz) "z")
  tm_main_blocks(m, b, V, spec, sts, keep, w, ds$x2, df = df, eqs = "", pm = est != "fd",
                 drop_eff = if (!withz) "z" else character(0), terms = tl, vars = pvars)
  if (est == "fd") {
    # the AME and MEM over every row (X4 chooses; both referenced)
    wa <- if (length(w) == nrow(d)) w else if (!is.null(d$w) && grepl("pw", case)) d$w else rep(1, nrow(d))
    sta <- tm_state(spec, d); ma <- lin_model(spec, keep, wa)
    covs <- setdiff(spec$bases, "z")
    tm_rows_block("ame_all", tm_block(ma, b, V, tm_ame_items(ma, spec, sta, covs)), "", df = df)
    tm_rows_block("mem_all", tm_block(ma, b, V, tm_ame_items(ma, spec, tm_means(spec, sta, wa), covs)), "", df = df)
  }
  dz <- tm_moderator(ds$z, w)
  for (j in 1:3) tm_put("mod_z", "", "z", paste0("at", j), "value", dz[j])
  a <- lapply(1:3, function(j) tm_item_cov(m, tm_set(sts, "z", dz[j]), "x1", "x1", paste0("at", j)))
  tm_rows_block("cme_x1_z", tm_block(m, b, V, a), "", df = df)
  tm_rows_block("dif_x1_z", tm_block(m, b, V, lapply(2:3, function(j) tm_item_diff(a[[j]], a[[1]], "x1", paste0("at", j, "vs1")))), "", df = df)
}
post_fit <- function(b, V, omitted, N, G, df) {
  tm_rows_coef("coef", b, V, df = df, omitted = omitted)
  tm_put("fit", "", "", "", "N", N)
  if (!is.null(G)) tm_put("fit", "", "", "", "N_clust", G)
  if (!is.null(df)) tm_put("fit", "", "", "", "df_r", df)
}

for (cs in c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw", "be_model", "re_model", "re_cluster")) {
  est <- sub("_.*$", "", cs); se <- sub("^[^_]*_", "", cs)
  wv <- if (se == "pw") d$w else NULL
  vt <- if (se == "model") "model" else "cluster"
  tm_key("panel", est, cs, "main")
  N <- nrow(d); G <- length(unique(id))
  if (est == "pool") {
    f <- pr_pool(y, Xall, id, wv)
    V <- f$V[[vt]]; df <- if (vt == "model") f$N - f$K else G - 1
    post_fit(f$b, V, f$omitted, N, if (vt == "cluster") G, df)
    blocks(est, cs, f$b, V, df, if (is.null(wv)) rep(1, N) else wv)
  }
  if (est == "fe") {
    f <- pr_fe(y, Xall[, colnames(Xall) != "_cons", drop = FALSE], id, wv)
    V <- f$V[[vt]]; df <- if (vt == "model") f$df_r else G - 1
    post_fit(f$b, V, f$omitted, N, if (vt == "cluster") G, df)
    blocks(est, cs, f$b, V, df, if (is.null(wv)) rep(1, N) else wv, withz = FALSE)
    if (cs == "fe_model") { bfe <- f$b; Vfe <- f$V$model; sfe <- f$sigma_e }
  }
  if (est == "fd") {
    lc <- setdiff(colnames(Xall), c("_cons", "z"))
    fdd <- pr_fd_data(y, Xall, id, d$t, 1, lc)
    wfd <- if (is.null(wv)) NULL else wv[fdd$keep]
    f <- pr_pool(fdd$y, fdd$X, fdd$id, wfd)
    b <- f$b; names(b) <- sub("^D\\.", "", names(b))
    V <- f$V[[vt]]; dimnames(V) <- list(names(b), names(b))
    Gf <- length(unique(fdd$id)); df <- if (vt == "model") f$N - f$K else Gf - 1
    post_fit(b, V, sub("^D\\.", "", f$omitted), f$N, if (vt == "cluster") Gf, df)
    blocks(est, cs, b, V, df, if (is.null(wfd)) rep(1, f$N) else wfd, rows = which(fdd$keep), withz = FALSE)
  }
  if (est == "be") {
    f <- pr_be(y, Xall, id)
    df <- f$n - f$K
    post_fit(f$b, f$V$model, f$omitted, N, NULL, df)
    blocks(est, cs, f$b, f$V$model, df, rep(1, N))
  }
  if (est == "re") {
    f <- pr_re(y, Xall, id)
    V <- f$V[[vt]]
    post_fit(f$b, V, f$omitted, N, if (vt == "cluster") G, NULL)
    blocks(est, cs, f$b, V, NULL, rep(1, N))
    # sigmamore's efficient sigma: RE's rmse, as script 71
    if (cs == "re_model") { bre <- f$b; Vre <- f$V$model; sre <- f$rmse }
  }
  cat(sprintf("%-13s k %d, omitted %s\n", cs, length(f$b), paste(f$omitted, collapse = " ")))
}

# the Mundlak model: the unit means of every time-varying column
tv <- setdiff(colnames(Xall), c("_cons", "z"))
for (cs in c("cre_model", "cre_cluster")) {
  vt <- if (cs == "cre_model") "model" else "cluster"
  f <- pr_cre(y, Xall, id, tv)
  tm_key("panel", "cre", cs, "main")
  se <- sqrt(diag(f$V[[vt]]))
  for (nm in names(f$b)) { tm_put("coef", "", nm, "", "b", f$b[[nm]]); tm_put("coef", "", nm, "", "se", se[[nm]]) }
  for (o in f$omitted) tm_put("coef", "", o, "", "omitted", 1)
  tm_put("fit", "", "", "", "N", nrow(d))
  if (vt == "cluster") tm_put("fit", "", "", "", "N_clust", length(unique(id)))
  mw <- f$mundlak[[vt]]
  tm_put("mundlak", "", "_all", "", "stat", mw[["chi2"]]); tm_put("mundlak", "", "_all", "", "df", mw[["df"]]); tm_put("mundlak", "", "_all", "", "p", mw[["p"]])
  # its margins, as Stata's: the unit means held at their observed values
  # (a one-row state: their means), no effect of their own
  M <- pr_means(Xall[, tv, drop = FALSE], id); colnames(M) <- paste0("mean:", tv)
  keepx <- intersect(colnames(Xall), names(f$b)); keepm <- intersect(colnames(M), names(f$b))
  mc <- list(spec = spec, keep = c(keepx, keepm), w = rep(1, nrow(d)),
    designs = function(s1) list(X = cbind(tm_X(spec, s1, keepx), if (s1$n == 1) matrix(colMeans(M[, keepm, drop = FALSE]), 1) else M[, keepm, drop = FALSE])),
    ders = function(s1, v) list(X = cbind(tm_D(spec, s1, v, keepx), matrix(0, s1$n, length(keepm)))),
    P = function(th, Xs) matrix(drop(Xs$X %*% th[c(keepx, keepm)]), ncol = 1, dimnames = list(NULL, "")),
    dP = function(th, Xs) list(matrix(1, nrow(Xs$X), 1)),
    idx = function(th, Xs, Ds) list(drop(Ds$X %*% th[c(keepx, keepm)])))
  tm_main_blocks(mc, f$b, f$V[[vt]], spec, st, keepx, rep(1, nrow(d)), d$x2, df = NULL, eqs = "", terms = pterms, vars = pvars)
  # the MEM's values of the unit means (Stata's mem_at): their means
  for (v in tv) tm_put("mem_at", "", paste0("mean:", v), "", "at", mean(M[, paste0("mean:", v)]))
  dz <- tm_moderator(d$z, rep(1, nrow(d)))
  for (j in 1:3) tm_put("mod_z", "", "z", paste0("at", j), "value", dz[j])
  a <- lapply(1:3, function(j) tm_item_cov(mc, tm_set(st, "z", dz[j]), "x1", "x1", paste0("at", j)))
  tm_rows_block("cme_x1_z", tm_block(mc, f$b, f$V[[vt]], a), "", df = NULL)
  tm_rows_block("dif_x1_z", tm_block(mc, f$b, f$V[[vt]], lapply(2:3, function(j) tm_item_diff(a[[j]], a[[1]], "x1", paste0("at", j, "vs1")))), "", df = NULL)
  dmax <- max(abs(f$b[tv] - bfe[tv]) / abs(bfe[tv]))
  cat(sprintf("Mundlak (%s) against fixed effects: largest relative difference %.3e\n", cs, dmax))
  stopifnot(dmax < 1e-10)
  add_xc(cs, "Mundlak's time-varying coefficients against fixed effects', largest relative difference", dmax)
}
# Hausman, fe against re, sigmamore
h <- pr_hausman(bfe, Vfe, bre, Vre, s1 = sfe, s2 = sre, variant = "sigmamore")
tm_key("panel", "fe", "fe_model", "main")
tm_put("hausman", "", "", "", "stat", h[["chi2"]]); tm_put("hausman", "", "", "", "df", h[["df"]]); tm_put("hausman", "", "", "", "p", h[["p"]])

# edge T20: fe_model and fd_model
e20 <- c("x1", "x2", "z", "z2", "c.z#c.z2", "c.x1#c.z")
spec20 <- tm_spec(e20, d); st20 <- tm_state(spec20, d); X20 <- tm_X(spec20, st20)
for (cs in c("fe_model", "fd_model")) {
  tm_key("panel", substr(cs, 1, 2), cs, "t20")
  if (cs == "fe_model") {
    f <- pr_fe(y, X20[, colnames(X20) != "_cons", drop = FALSE], id)
    b <- f$b; V <- f$V$model; df <- f$df_r; om <- f$omitted; rows <- seq_len(nrow(d)); N <- nrow(d)
  } else {
    lc <- setdiff(colnames(X20), "_cons")
    fdd <- pr_fd_data(y, X20, id, d$t, 1, lc)
    f <- pr_pool(fdd$y, fdd$X, fdd$id)
    b <- f$b; names(b) <- sub("^D\\.", "", names(b)); V <- f$V$model; dimnames(V) <- list(names(b), names(b))
    df <- f$N - f$K; om <- sub("^D\\.", "", f$omitted); rows <- which(fdd$keep); N <- f$N
  }
  post_fit(b, V, om, N, NULL, df)
  m <- lin_model(spec20, names(b), rep(1, length(rows)))
  sts <- tm_state(spec20, d[rows, ])
  tm_rows_block("ame", tm_block(m, b, V, lapply(c("x1", "x2"), function(v) tm_item_cov(m, sts, v, v))), "", df = df)
}

# cross-check: plm's within estimator with the interactions in its formula
pd <- plm::pdata.frame(transform(d, f1 = factor(f1), f2 = factor(f2)), index = c("id", "t"))
pw <- plm::plm(y ~ x1 * x2 + treat * x1 + f1 * x2 + f1 * f2 + x3 + I(x3^2) + x1:z, data = pd, model = "within")
cp <- coef(pw)
map <- c(x1 = "x1", x2 = "x2", treat = "treat", f12 = "2.f1", f13 = "3.f1", f22 = "2.f2", f23 = "3.f2", x3 = "x3", "I(x3^2)" = "c.x3#c.x3",
         "x1:x2" = "c.x1#c.x2", "x1:treat" = "c.treat#c.x1", "x2:f12" = "2.f1#c.x2", "x2:f13" = "3.f1#c.x2", "f12:f22" = "2.f1#2.f2",
         "f13:f22" = "3.f1#2.f2", "f12:f23" = "2.f1#3.f2", "f13:f23" = "3.f1#3.f2", "x1:z" = "c.x1#c.z")
add_xc("fe_model", "plm within (formula) against the fixed-effects reference, max rel diff of b", max(abs(cp - bfe[map[names(cp)]]) / abs(bfe[map[names(cp)]])))

rows <- tm_collect()
validation_lib_check("Script 84b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(xcd, file.path(outdir, "84b_r_panel_crosscheck.csv"))
cat("\nreported cross-checks:\n"); print(xcd, row.names = FALSE)
cat(sprintf("Wrote %s (%d rows)\n", target, nrow(rows)))
