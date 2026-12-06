# 75b_r_ols_terms.R
#
# The R references for Linear Regression with terms (INTERACTIONS_SPEC.md,
# Section 9.2, pipeline 75): every model, case and block of
# 75_stata_ols_terms.do, computed independently of the module and of Stata
# (R2 rules), by hand from the definitions: the design from the term list
# (terms_r_lib.R), least squares by the normal equations on sqrt(w) X, and
# the variances
#   classical   s^2 (X'X)^-1, s^2 = e'e / (n - k)
#   hc1         n/(n - k) B (sum w_i^2 e_i^2 x_i x_i') B, B = (X'WX)^-1
#   hc3         B (sum e_i^2 / (1 - h_i)^2 x_i x_i') B (unweighted only)
#   cluster     G/(G - 1) (n - 1)/(n - k) B (sum_g s_g s_g') B, s_g the
#               cluster sums of w_i e_i x_i
# with t statistics on n - k df, or G - 1 when clustered (CONVENTIONS 3). The
# margins of Sections 3.2 to 3.7 by terms_r_lib.R, with delta-method SEs from
# numDeriv's Richardson Jacobian (exact here: every margin of a linear model
# is linear in b); the turning point (Section 3.8) and the F tests of each
# term and each variable (Section 3.9) by hand. Cross-checks, reported, not
# references: lm() with the term formula and sandwich's vcovHC(HC1, HC3) and
# vcovCL(HC1); marginaleffects' avg_slopes() and slopes() at the defaults on
# the lm() fit.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/75b_r_ols_terms.R
#
# Reads   <datadir>/sim_terms_ols.dta (script 74a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_terms_ols.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference; and
#         <outdir>/75b_r_ols_crosscheck.csv, the reported cross-checks
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 75b", c("haven", "numDeriv", "sandwich", "marginaleffects"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_terms_ols.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

# script 74a's data: in the folder named by RAIDERMETRICS_REF_DIR when it is set
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
d0 <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_terms_ols.dta"))))
xc <- list()
add_xc <- function(case, spec, item, value) xc[[length(xc) + 1]] <<- data.frame(case = case, spec = spec, item = item, value = value)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

ols_fit <- function(X, y, w, case, cl) {
  n <- nrow(X); k <- ncol(X)
  # the normal equations on columns scaled to unit norm, then unscaled: B is
  # (X'WX)^-1 whatever the columns' scales (T06's 1e8 x1)
  sc <- sqrt(colSums(X^2))
  Xs <- sweep(X, 2, sc, "/")
  Bs <- solve(crossprod(Xs * sqrt(w)))
  B <- Bs / outer(sc, sc)
  b <- drop(Bs %*% crossprod(Xs, w * y)) / sc
  e <- y - drop(X %*% b)
  V <- switch(case,
    classical = sum(e^2) / (n - k) * B,
    hc1 = , pw_hc1 = n / (n - k) * B %*% crossprod(X * (w * e)) %*% B,
    hc3 = { h <- rowSums((X %*% B) * X); B %*% crossprod(X * (e / (1 - h))) %*% B },
    cluster = , pw_cluster = { Sg <- rowsum(X * (w * e), cl); G <- nrow(Sg); G / (G - 1) * (n - 1) / (n - k) * B %*% crossprod(Sg) %*% B })
  G <- length(unique(cl))
  df <- if (grepl("cluster", case)) G - 1 else n - k
  dimnames(V) <- list(colnames(X), colnames(X)); names(b) <- colnames(X)
  list(b = b, V = V, df = df, G = G, n = n)
}

# The linear model as terms_r_lib.R reads it: one index, the prediction
lin_model <- function(spec, keep, w) list(
  spec = spec, keep = keep, w = w, df = NULL,
  designs = function(st) list(X = tm_X(spec, st, keep)),
  ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
  P = function(th, Xs) matrix(drop(Xs$X %*% th), ncol = 1, dimnames = list(NULL, "")),
  dP = function(th, Xs) list(matrix(1, nrow(Xs$X), 1)),
  idx = function(th, Xs, Ds) list(drop(Ds$X %*% th)))

main_terms <- tm_main_terms
edges <- tm_edges
vars_of <- tm_vars_of

# One fit and its blocks
run <- function(spec_name, terms, case) {
  wtd <- startsWith(case, "pw_")
  vs <- c("y", vars_of(terms), "cluster_id", if (wtd) "w")
  d <- d0[complete.cases(d0[, unique(vs)]), , drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  spec <- tm_spec(terms, d)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, Xall)
  keep <- idn$keep
  f <- ols_fit(Xall[, keep, drop = FALSE], d$y, w, case, d$cluster_id)
  tm_key("linear", "ols", case, spec_name)
  tm_rows_coef("coef", f$b, f$V, df = f$df, omitted = c(idn$empty, idn$collinear))
  tm_put("fit", "", "", "", "N", f$n)
  if (grepl("cluster", case)) tm_put("fit", "", "", "", "N_clust", f$G)
  tm_put("fit", "", "", "", "df_r", f$df)
  m <- lin_model(spec, keep, w)
  if (spec_name == "main") {
    tm_main_blocks(m, f$b, f$V, spec, st, keep, w, d$x2, df = f$df, eqs = "")
    covs <- spec$bases
    # cross-checks: lm() and sandwich, marginaleffects
    dd <- d; dd$f1 <- factor(dd$f1); dd$f2 <- factor(dd$f2); dd$wt_ <- w
    lf <- lm(y ~ x1 * x2 + treat * x1 + f1 * x2 + f1 * f2 + x3 + I(x3^2), data = dd, weights = wt_)
    add_xc(case, spec_name, "max rel diff of the fitted values, lm() with the formula against the term design", rel(fitted(lf), drop(Xall[, keep] %*% f$b)))
    Vs <- switch(case, classical = vcov(lf), hc1 = , pw_hc1 = sandwich::vcovHC(lf, type = "HC1"), hc3 = sandwich::vcovHC(lf, type = "HC3"),
                 cluster = , pw_cluster = sandwich::vcovCL(lf, cluster = ~ cluster_id, type = "HC1"))
    add_xc(case, spec_name, "SE of the x1:x2 coefficient, sandwich on lm() against the hand variance", abs(sqrt(Vs["x1:x2", "x1:x2"]) / sqrt(f$V["c.x1#c.x2", "c.x1#c.x2"]) - 1))
    me <- marginaleffects::avg_slopes(lf, variables = c("x1", "x2", "treat", "x3"), vcov = Vs, wts = if (wtd) "wt_" else FALSE)
    me <- me[match(c("x1", "x2", "treat", "x3"), me$term), ]
    B <- tm_block(m, f$b, f$V, lapply(covs, function(v) tm_item_cov(m, st, v, v)))
    add_xc(case, spec_name, "avg_slopes() against the AME, max rel diff, estimates", rel(me$estimate, B$est[match(c("x1", "x2", "treat", "x3"), covs)]))
    add_xc(case, spec_name, "avg_slopes() against the AME, max rel diff, SEs", rel(me$std.error, sqrt(diag(B$V))[match(c("x1", "x2", "treat", "x3"), covs)]))
  } else tm_edge_blocks(spec_name, m, f$b, f$V, spec, st, keep, w, d, df = f$df, eqs = "")
  cat(sprintf("%-5s %-10s n %d, k %d, omitted %s\n", spec_name, case, f$n, length(keep), paste(c(idn$empty, idn$collinear), collapse = " ")))
}

t0 <- Sys.time()
for (cs in c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")) run("main", main_terms, cs)
for (e in names(edges)) for (cs in if (e == "t08") c("pw_hc1", "pw_cluster") else c("classical", "cluster")) run(e, edges[[e]], cs)
rows <- tm_collect()
validation_lib_check("Script 75b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
xcd <- do.call(rbind, xc)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(xcd, file.path(outdir, "75b_r_ols_crosscheck.csv"))
cat("\nreported cross-checks (largest over the cases):\n")
for (it in unique(xcd$item)) cat(sprintf("  %-95s %.3e\n", it, max(xcd$value[xcd$item == it])))
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
