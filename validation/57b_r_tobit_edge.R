# 57b_r_tobit_edge.R
#
# The R references for the Tobit and truncated regression analyses' edge
# cases (TOBIT_SPEC.md, Section 4, "Edge cases"): every case of script 57
# whose estimate exists, by the hand-written likelihood of
# validation/limreg_r_lib.R; and the existence classification of every
# existence case, checked against the code script 57 records:
#   Tobit       the linear program of TOBIT_SPEC.md Section 1 (lpSolve), and
#               the rule that the rows must not all be at a limit;
#   truncated   intercept only: the CV of y - L below 1 (one limit) or t2 < 0
#               in the family exp(t1 y + t2 y^2) on (L, U) (two limits; del
#               Castillo 1994); with predictors: the fit, which diverges
#               (ln sigma reaches its cap) where no maximum exists.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/57b_r_tobit_edge.R
#
# Reads   validation/data/sim_tobit.dta and sim_truncated.dta (script 56), or
#         those in the folder named by RAIDERMETRICS_REF_DIR when it is set;
#         <refdir>/stata_limreg_edge_behavior.dta (script 57), for its codes,
#         its edge variables' counts and sums, its cuts and its draws
# Writes  <refdir>/r_limreg_edge.rds, <refdir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
#         and <outdir>/57b_r_tobit_edge.csv (LF line endings), one row per
#         fit, <outdir> the same folder when RAIDERMETRICS_REF_DIR is set,
#         otherwise validation/output
#
# The script stops with an error on any disagreement between its existence
# classification and script 57's codes. The log prints the classification
# table but no count, so a run that completes means that every case agrees
# (18 of 18 at T2 and at T6).
#
# The rds is list(fits = list(<id> = list(case, model, se_type, weights,
# cluster, N, N_clust, coef (data.frame term, b, se, z, pvalue), V, ll,
# omitted, standardized_gradient, newton_steps)), classification
# (data.frame case, model, rule, value, r_exists, stata_exists), versions).
# The fit ids are case|se_type|weights|cluster, as script 60 matches them.

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 57b", c("haven", "lpSolve"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_limreg_edge.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
stata_file <- file.path(refdir, "stata_limreg_edge_behavior.dta")
stopifnot(file.exists(stata_file))
st <- as.data.frame(haven::read_dta(stata_file))

sval <- function(model, term, q) st$value[st$case == "data" & st$model == model & st$block == "data" & st$term == term & st$quantity == q]
check_vars <- function(d, model, vars) for (v in vars) {
  x <- d[[v]]
  ok <- sum(!is.na(x)) == sval(model, v, "n") && abs(sum(x, na.rm = TRUE) - sval(model, v, "sum")) <= 1e-9 * max(1, abs(sval(model, v, "sum")))
  if (!ok) stop("Edge variable ", v, " differs from script 57's")
}
stata_code <- function(case, model) {
  v <- unique(st$value[st$case == case & st$model == model & st$block == "fit" & st$quantity == "exists"])
  stopifnot(length(v) == 1)
  v
}

# ---- Tobit data -------------------------------------------------------------
dt <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_tobit.dta"))))
dt$c <- dt$contrib_pct; dt$row <- seq_len(nrow(dt))
dt$grp <- ifelse(dt$c <= 0, 0, ifelse(dt$c >= 15, 2, 1))
dt$rk <- ave(dt$row, dt$grp, FUN = seq_along)
dt$fl <- ifelse(dt$grp == 0 & dt$rk <= 40, 4, dt$f1)
dt$flu <- ifelse(dt$grp == 2 & dt$rk <= 40, 4, dt$f1)
dt$fr <- ifelse((dt$grp == 0 & dt$rk <= 40) | (dt$grp == 1 & dt$rk == 1), 4, dt$f1)
dt$xc <- ifelse(dt$grp == 0, exp(dt$x2), 0)
dt$xa <- dt$x1 + ifelse(dt$grp == 0, exp(dt$x2), 0)
dt$xb <- dt$x1
dt$xcp <- ifelse(dt$grp == 0, 0, exp(dt$x1))
dt$y_pf <- pmin(pmax(1 + 2 * dt$x1 - 1.6 * dt$x2 + 1.2 * (dt$f1 == 2) + 2.4 * (dt$f1 == 3), 0), 15)
dt$y_both <- ifelse(dt$c < 7.5, 0, 15)
wedges <- function(d) {
  d$x1_miss <- ifelse(d$row <= 25, NA, d$x1); d$x3 <- d$x1 + d$x2
  for (k in c(3, 5, 6)) d[[paste0("g", k)]] <- 1 + d$cluster_id %% k
  d$w_miss <- ifelse(d$row >= 26 & d$row <= 45, NA, d$w)
  d$w_zero <- ifelse(d$row >= 46 & d$row <= 65, 0, d$w)
  d$w_neg <- ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)
  d$w_all <- ifelse(d$row >= 26 & d$row <= 45, NA, ifelse(d$row >= 46 & d$row <= 65, 0, ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)))
  d
}
dt <- wedges(dt)
check_vars(dt, "tobit", c("c", "fl", "flu", "fr", "xc", "xa", "xb", "xcp", "y_pf", "y_both", "x1_miss", "x3", "g3", "g5", "g6", "w_miss", "w_zero", "w_neg", "w_all"))

# ---- truncated data ---------------------------------------------------------
dr <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_truncated.dta"))))
dr$a <- dr$assets_k; dr$row <- seq_len(nrow(dr))
for (v in c("t_ln", "t_gam", "t_beta", "y_lr")) {
  x <- st[st$block == "draws" & st$quantity == v, ]
  x <- x[order(as.integer(x$term)), ]
  stopifnot(nrow(x) == nrow(dr), identical(as.integer(x$term), dr$row))
  dr[[v]] <- x$value
}
dr$y_at <- ifelse(dr$row == 1, 250, dr$a)
dr <- wedges(dr)
check_vars(dr, "truncated", c("a", "t_ln", "t_gam", "t_beta", "y_lr", "y_at", "x1_miss", "x3", "g3", "g5", "g6", "w_miss", "w_zero", "w_neg", "w_all"))
cut85 <- sort(dr$a, decreasing = TRUE)[301]; cut97 <- sort(dr$a, decreasing = TRUE)[61]
stopifnot(cut85 == sval("truncated", "cut85", "value"), cut97 == sval("truncated", "cut97", "value"))

# ---- the classification -------------------------------------------------------
cls <- list()
addc <- function(case, model, rule, value, r_exists)
  cls[[length(cls) + 1]] <<- data.frame(case = case, model = model, rule = rule, value = value, r_exists = r_exists, stata_exists = stata_code(case, model))
tobit_exist <- function(d, yv, covs, fac, L = 0, U = 15) {
  ds <- lim_design(d, covs, fac); rows <- lim_rows(d[[yv]], "tobit", L, U)
  if (!any(rows$l == rows$u)) return(list(rule = "no row between the limits", value = 0, exists = NA))
  e <- lim_lp_exists(ds$X, rows)
  list(rule = sprintf("LP objective (dh %.3g; direction %s)", e$dh, paste(names(e$d)[abs(e$d) > 1e-9], collapse = " ")), value = e$objective, exists = e$exists)
}
tcases <- list(f_lim = list(dt, "c", c("x1", "x2"), "fl"), f_lim_kept = list(dt[dt$fl != 4, ], "c", c("x1", "x2"), "fl"),
               f_lim_up = list(dt, "c", c("x1", "x2"), "flu"), f_lim_up_kept = list(dt[dt$flu != 4, ], "c", c("x1", "x2"), "flu"),
               f_rare = list(dt, "c", c("x1", "x2"), "fr"), x_cint = list(dt, "c", c("xc", "x1", "x2"), "f1"),
               comb = list(dt, "c", c("xa", "xb", "x2"), "f1"), x_cpos = list(dt, "c", c("xcp", "x1", "x2"), "f1"),
               y_pf = list(dt, "y_pf", c("x1", "x2"), "f1"), y_both = list(dt, "y_both", c("x1", "x2"), "f1"))
for (cn in names(tcases)) {
  s <- tcases[[cn]]; e <- tobit_exist(s[[1]], s[[2]], s[[3]], s[[4]])
  addc(cn, "tobit", e$rule, e$value, e$exists)
}
addc("y_allc", "tobit", "no row between the limits", 0, NA)
for (cn in c("t_ln0", "t_gam0", "y_lr0")) {
  v <- c(t_ln0 = "t_ln", t_gam0 = "t_gam", y_lr0 = "y_lr")[[cn]]
  cv <- lim_cv(dr[[v]], 250)
  stopifnot(abs(cv - sval("truncated", v, "cv")) < 1e-12)
  addc(cn, "truncated", "CV of y - 250 (exists below 1)", cv, cv < 1)
}
tf <- lim_dt_family(dr$t_beta, 250, 1000)
addc("t_beta0", "truncated", "t2 of exp(t1 y + t2 y^2) on (250, 1000) (exists below 0)", tf[["t2"]], tf[["t2"]] < 0)
for (cn in c("t_beta_x", "t_ln_x", "y_lr")) {
  yv <- c(t_beta_x = "t_beta", t_ln_x = "t_ln", y_lr = "y_lr")[[cn]]; U <- if (cn == "t_beta_x") 1000 else NULL
  ds <- lim_design(dr, c("x1", "x2"), "f1")
  f <- lim_fit(ds$X, lim_rows(dr[[yv]], "truncated", 250, U), maxit = 400)
  addc(cn, "truncated", "the fit: ln sigma (diverged when it reaches 25)", f$th[["lnsigma"]], !f$diverged && f$converged)
}
cls <- do.call(rbind, cls)
print(cls, row.names = FALSE)
bad <- !is.na(cls$r_exists) & cls$r_exists != (cls$stata_exists == 1)
bad <- bad | (is.na(cls$r_exists) & !is.na(cls$stata_exists))
if (any(bad)) stop("The R classification differs from script 57's: ", paste(cls$case[bad], collapse = ", "))

# ---- the fits ---------------------------------------------------------------
cs <- function(id, model, d, yv, covs, fac, L, U, se = "oim", wv = NULL, clv = NULL)
  list(id = id, model = model, d = d, yv = yv, covs = covs, fac = fac, L = L, U = U, se = se, wv = wv, clv = clv)
kept_w <- function(d) d[!is.na(d$w_all) & d$w_all > 0, ]
cases <- list(
  cs("f_lim_kept", "tobit", dt[dt$fl != 4, ], "c", c("x1", "x2"), "fl", 0, 15),
  cs("f_lim_up_kept", "tobit", dt[dt$flu != 4, ], "c", c("x1", "x2"), "flu", 0, 15),
  cs("f_rare", "tobit", dt, "c", c("x1", "x2"), "fr", 0, 15),
  cs("x_cpos", "tobit", dt, "c", c("xcp", "x1", "x2"), "f1", 0, 15),
  cs("no_cens", "tobit", dt, "c", c("x1", "x2"), "f1", -10, 100),
  cs("collinear", "tobit", dt, "c", c("x1", "x2", "x3"), "f1", 0, 15),
  cs("x1_miss", "tobit", dt[!is.na(dt$x1_miss), ], "c", c("x1_miss", "x2"), "f1", 0, 15),
  cs("few_clust", "tobit", dt, "c", c("x1", "x2"), "f1", 0, 15, "cluster", NULL, "g3"),
  cs("few_clust", "tobit", dt, "c", c("x1", "x2"), "f1", 0, 15, "cluster", NULL, "g5"),
  cs("few_clust", "tobit", dt, "c", c("x1", "x2"), "f1", 0, 15, "cluster", NULL, "g6"),
  cs("w_kept", "tobit", kept_w(dt), "c", c("x1", "x2"), "f1", 0, 15, "cluster", "w", "cluster_id"),
  cs("no_pred", "tobit", dt, "c", character(0), NULL, 0, 15),
  cs("no_pred", "tobit", dt, "c", character(0), NULL, 0, 15, "cluster", NULL, "cluster_id"),
  cs("no_pred", "tobit", dt, "c", character(0), NULL, 0, 15, "cluster", "w", "cluster_id"),
  cs("y_lr", "truncated", dr, "y_lr", c("x1", "x2"), "f1", 250, NA),
  cs("heavy85", "truncated", dr[dr$a > cut85, ], "a", c("x1", "x2"), "f1", cut85, NA),
  cs("heavy97", "truncated", dr[dr$a > cut97, ], "a", c("x1", "x2"), "f1", cut97, NA),
  cs("collinear", "truncated", dr, "a", c("x1", "x2", "x3"), "f1", 250, NA),
  cs("x1_miss", "truncated", dr[!is.na(dr$x1_miss), ], "a", c("x1_miss", "x2"), "f1", 250, NA),
  cs("few_clust", "truncated", dr, "a", c("x1", "x2"), "f1", 250, NA, "cluster", NULL, "g3"),
  cs("few_clust", "truncated", dr, "a", c("x1", "x2"), "f1", 250, NA, "cluster", NULL, "g5"),
  cs("few_clust", "truncated", dr, "a", c("x1", "x2"), "f1", 250, NA, "cluster", NULL, "g6"),
  cs("w_kept", "truncated", kept_w(dr), "a", c("x1", "x2"), "f1", 250, NA, "cluster", "w", "cluster_id"),
  cs("no_pred", "truncated", dr, "a", character(0), NULL, 250, NA),
  cs("no_pred", "truncated", dr, "a", character(0), NULL, 250, NA, "cluster", NULL, "cluster_id"),
  cs("no_pred", "truncated", dr, "a", character(0), NULL, 250, NA, "cluster", "w", "cluster_id"))
for (cn in c("t_ln0", "t_gam0", "y_lr0")) if (isTRUE(cls$r_exists[cls$case == cn])) {
  v <- c(t_ln0 = "t_ln", t_gam0 = "t_gam", y_lr0 = "y_lr")[[cn]]
  cases[[length(cases) + 1]] <- cs(cn, "truncated", dr, v, character(0), NULL, 250, NA)
}
fits <- list(); csv <- list()
for (c in cases) {
  ds <- lim_design(c$d, c$covs, c$fac)
  if (length(ds$omitted)) stopifnot(c$id == "collinear", identical(ds$omitted, "x3"))
  X <- ds$X
  w <- if (is.null(c$wv)) rep(1, nrow(c$d)) else c$d[[c$wv]]
  rows <- lim_rows(c$d[[c$yv]], c$model, c$L, c$U, w)
  f <- lim_fit(X, rows)
  stopifnot(f$converged)
  V <- lim_vcov(f, c$se, if (c$se == "cluster") c$d[[c$clv]] else NULL)
  th <- f$th; names(th)[length(th)] <- "lnsigma"; dimnames(V) <- list(names(th), names(th))
  se <- sqrt(diag(V)); z <- th / se
  G <- if (c$se == "cluster") length(unique(c$d[[c$clv]])) else NA_integer_
  id <- paste(c$id, c$se, if (is.null(c$wv)) "none" else c$wv, if (is.null(c$clv)) "" else c$clv, sep = "|")
  fits[[paste(c$model, id, sep = "|")]] <- list(case = c$id, model = c$model, se_type = c$se, weights = if (is.null(c$wv)) "none" else c$wv,
                         cluster = if (is.null(c$clv)) "" else c$clv, N = nrow(X), N_clust = G,
                         coef = data.frame(term = names(th), b = unname(th), se = unname(se), z = unname(z), pvalue = unname(2 * pnorm(-abs(z)))),
                         V = V, ll = f$ll, omitted = ds$omitted, standardized_gradient = f$sg, newton_steps = f$steps)
  csv[[length(csv) + 1]] <- data.frame(model = c$model, id = id, N = nrow(X), N_clust = G, k = ncol(X), ll = sprintf("%.17g", f$ll),
                                       sigma = signif(exp(th[["lnsigma"]]), 10), max_abs_b = signif(max(abs(th)), 8),
                                       max_se = signif(max(se), 8), standardized_gradient = signif(f$sg, 3), newton_steps = f$steps)
  cat(sprintf("%-9s %-36s N %4d  ll %20.10f  sigma %12.6f  sg %.2e  (%d steps)\n", c$model, id, nrow(X), f$ll, exp(th[["lnsigma"]]), f$sg, f$steps))
}
# no_cens: the coefficients equal OLS, and the SEs OLS's times sqrt((n - k)/n)
f_nc <- fits[["tobit|no_cens|oim|none|"]]
ols <- lm(c ~ x1 + x2 + factor(f1), data = dt)
nc_b <- max(abs(f_nc$coef$b[1:5] - coef(ols)) / abs(coef(ols)))
nc_se <- max(abs(f_nc$coef$se[1:5] / sqrt(diag(vcov(ols))) - sqrt((nrow(dt) - 5) / nrow(dt))))
cat(sprintf("\nno_cens: max rel diff of b from OLS %.2e; max |SE ratio - sqrt((n - k)/n)| %.2e\n", nc_b, nc_se))
stopifnot(nc_b < 1e-9, nc_se < 1e-9)

versions <- c(R = R.version.string, haven = as.character(packageVersion("haven")), lpSolve = as.character(packageVersion("lpSolve")))
validation_lib_check("Script 57b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(list(fits = fits, classification = cls, no_cens = c(b_rel = nc_b, se_ratio = nc_se), versions = versions), target)
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(do.call(rbind, csv), file.path(outdir, "57b_r_tobit_edge.csv"))
cat("Wrote", target, "and", file.path(outdir, "57b_r_tobit_edge.csv"), "\n")
