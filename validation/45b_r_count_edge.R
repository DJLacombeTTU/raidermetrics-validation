# 45b_r_count_edge.R
#
# The R references for the count regression analyses' edge cases
# (COUNT_SPEC.md, Section 4, "Edge cases"): every case of script 45 whose
# estimate exists, Poisson and NB2, by the hand-written likelihoods of
# validation/count_r_lib.R (not glm.nb; COUNT_SPEC.md, Section 4, "Notes on
# references"). Also the existence classification of every existence case by
# linear programming, and NB2's alpha boundary (CD9) for every NB2 case, each
# checked against the classification script 45 records. Run from the
# repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/45b_r_count_edge.R
#
# Reads   validation/data/sim_count.dta (script 44)
#         <refdir>/stata_countreg_edge_behavior.dta (script 45), for its
#         classification, its edge variables' counts and sums, and y_pois
# Writes  <refdir>/r_countreg_edge_poisson.rds, <refdir>/r_countreg_edge_nb2.rds,
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference; and <outdir>/45b_r_count_edge.csv
#         (LF line endings), one row per fit, <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The classification (COUNT_SPEC.md, Section 1): the estimate fails to exist
# iff some d != 0 has X_+ d = 0 and X_0 d <= 0, X_0 d != 0. With N a basis of
# the null space of X_+, d = N u; lpSolve maximizes sum t_i subject to
# t_i <= -z_i'u and 0 <= t_i <= 1 (z = X_0 N); a positive maximum is a
# separating direction. NB2's boundary: cnt_nb2_boundary(); where it holds,
# the NB2 reference is the Poisson fit with alpha = 0 (boundary = TRUE), the
# module's result (CD9).
#
# Each rds is list(model, fits = list(<id> = list(case, model, se_type,
# weights, cluster, N, N_clust, boundary, coef (data.frame term, b, se, z,
# pvalue), V, ll, alpha, omitted, standardized_gradient, gHg, newton_steps,
# stable, rank_pos, k)), classification (data.frame case, rows, rank_pos, k,
# lp_exists, stata_exists), boundary (data.frame case, s0, the profile gaps,
# boundary, stata_code), versions).

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
validation_lib_use("Script 45b", c("haven", "lpSolve"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
targets <- file.path(refdir, paste0("r_countreg_edge_", c("poisson", "nb2"), ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))
stata_file <- file.path(refdir, "stata_countreg_edge_behavior.dta")
stopifnot(file.exists(stata_file))
st <- as.data.frame(haven::read_dta(stata_file))

d0 <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_count.dta")))
d0$y <- d0$late_payments
d0$row <- seq_len(nrow(d0))
Zr <- d0$y == 0; Pr <- d0$y > 0
d0$rk <- ave(d0$row, Zr, FUN = seq_along)
rk <- d0$rk
d0$fz <- ifelse(Zr & rk <= 40, 4, d0$f1)
d0$ft <- ifelse(Zr & rk <= 40, 4, ifelse(Zr & rk > 40 & rk <= 80, 5, d0$f1))
d0$f0 <- ifelse(Zr & rk <= 40, 0, d0$f1)
d0$fr <- ifelse((Zr & rk <= 40) | (Pr & rk == 1), 4, d0$f1)
d0$xp <- ifelse(Zr, exp(d0$x2), 0)
d0$xz <- ifelse(Zr, 0, exp(d0$x1))
d0$xt <- ifelse(Zr, d0$x2, 0)
d0$xa <- d0$x1 + ifelse(Zr, exp(d0$x2), 0)
d0$xb <- d0$x1
d0$xa1 <- d0$xa + ifelse(Pr & rk == 1, 0.5, 0)
d0$y_neg <- ifelse(d0$row == 1, -1, d0$y)
d0$y_half <- d0$y / 2
d0$y_bin <- as.numeric(d0$y > 0)
d0$y_012 <- pmin(d0$y, 2)
d0$y_big <- d0$y + 1e9
d0$y_huge <- d0$y * 1e6
es <- exp(0.5 * d0$x1 - 0.4 * d0$x2 + 0.3 * (d0$f1 == 2) + 0.6 * (d0$f1 == 3))
d0$mu_d <- d0$months_observed * exp(log(2 / (21 * mean(es)))) * es
d0$y_det <- floor(d0$mu_d + 0.5)
yp <- st[st$block == "ypois", ]
yp <- yp[order(as.integer(yp$term)), ]
stopifnot(nrow(yp) == nrow(d0), identical(as.integer(yp$term), d0$row))
d0$y_pois <- yp$value
d0$expo0 <- ifelse(d0$row == 1, 0, d0$months_observed)
d0$exponeg <- ifelse(d0$row == 1, -1, d0$months_observed)
d0$expo_miss <- ifelse(d0$row <= 25, NA, d0$months_observed)
d0$lnmonths <- log(d0$months_observed)
d0$x1_miss <- ifelse(d0$row <= 25, NA, d0$x1)
d0$x3 <- d0$x1 + d0$x2
for (k in c(3, 5, 6)) d0[[paste0("g", k)]] <- 1 + d0$cluster_id %% k
d0$w_miss <- ifelse(d0$row >= 26 & d0$row <= 45, NA, d0$w)
d0$w_zero <- ifelse(d0$row >= 46 & d0$row <= 65, 0, d0$w)
d0$w_neg <- ifelse(d0$row >= 66 & d0$row <= 85, -d0$w, d0$w)
d0$w_all <- ifelse(d0$row >= 26 & d0$row <= 45, NA, ifelse(d0$row >= 46 & d0$row <= 65, 0, ifelse(d0$row >= 66 & d0$row <= 85, -d0$w, d0$w)))

# The edge variables against Stata's data block (count and sum)
for (v in c("y", "fz", "ft", "f0", "fr", "xp", "xz", "xt", "xa", "xb", "xa1", "y_neg", "y_half", "y_bin", "y_012", "y_big", "y_huge",
            "mu_d", "y_det", "y_pois", "expo0", "exponeg", "expo_miss", "lnmonths", "x1_miss", "x3", "g3", "g5", "g6",
            "w_miss", "w_zero", "w_neg", "w_all")) {
  sv <- function(q) st$value[st$case == "data" & st$block == "data" & st$term == v & st$quantity == q]
  x <- d0[[v]]
  ok <- sum(!is.na(x)) == sv("n") && abs(sum(x, na.rm = TRUE) - sv("sum")) <= 1e-9 * max(1, abs(sv("sum")))
  if (!ok) stop("Edge variable ", v, " differs from script 45's")
}
nc1 <- d0[1, ]; nc1$y <- 0; nc1$x1 <- -2000
nc2 <- nc1; nc2$x1 <- 2000
d_nc1 <- rbind(d0, nc1); d_nc2 <- rbind(d0, nc2)

# Cases: id, data, outcome, covariates, factor, se type ("default": robust
# for Poisson, oim for NB2), weights, cluster, offset column (log exposure),
# models
cs <- function(id, d, yv, covs, fac, se = "default", wv = NULL, clv = NULL, offv = "lnm", models = c("poisson", "nb2"))
  list(id = id, d = d, yv = yv, covs = covs, fac = fac, se = se, wv = wv, clv = clv, offv = offv, models = models)
d0$lnm <- log(d0$months_observed); d_nc1$lnm <- log(d_nc1$months_observed); d_nc2$lnm <- log(d_nc2$months_observed)
d_em <- d0[!is.na(d0$expo_miss), ]; d_em$lnm <- log(d_em$expo_miss)
cases <- list(
  cs("f_zero_kept", d0[d0$fz != 4, ], "y", c("x1", "x2"), "fz"),
  cs("f_two_kept", d0[d0$ft < 4, ], "y", c("x1", "x2"), "ft"),
  cs("f_ref_kept", d0[d0$f0 != 0, ], "y", c("x1", "x2"), "f0"),
  cs("f_rare", d0, "y", c("x1", "x2"), "fr"),
  cs("x_zpos", d0, "y", c("xz", "x1", "x2"), "f1"),
  cs("x_two", d0, "y", c("xt", "x1", "x2"), "f1"),
  cs("comb1", d0, "y", c("xa1", "xb", "x2"), "f1"),
  cs("y_half", d0, "y_half", c("x1", "x2"), "f1", models = "poisson"),
  cs("y_bin", d0, "y_bin", c("x1", "x2"), "f1"),
  cs("y_012", d0, "y_012", c("x1", "x2"), "f1"),
  cs("y_big", d0, "y_big", c("x1", "x2"), "f1"),
  cs("y_huge", d0, "y_huge", c("x1", "x2"), "f1"),
  cs("y_det", d0, "y_det", c("x1", "x2"), "f1"),
  cs("y_pois", d0, "y_pois", c("x1", "x2"), "f1"),
  cs("expo_miss", d_em, "y", c("x1", "x2"), "f1"),
  cs("offset_lnmonths", d0, "y", c("x1", "x2"), "f1", offv = "lnmonths"),
  cs("no_pred", d0, "y", character(0), NULL),
  cs("no_pred", d0, "y", character(0), NULL, "cluster", NULL, "cluster_id"),
  cs("no_pred", d0, "y", character(0), NULL, "cluster", "w", "cluster_id"),
  cs("collinear", d0, "y", c("x1", "x2", "x3"), "f1"),
  cs("few_clust", d0, "y", c("x1", "x2"), "f1", "cluster", NULL, "g3"),
  cs("few_clust", d0, "y", c("x1", "x2"), "f1", "cluster", NULL, "g5"),
  cs("few_clust", d0, "y", c("x1", "x2"), "f1", "cluster", NULL, "g6"),
  cs("x1_miss", d0[!is.na(d0$x1_miss), ], "y", c("x1_miss", "x2"), "f1"),
  cs("w_kept", d0[!is.na(d0$w_all) & d0$w_all > 0, ], "y", c("x1", "x2"), "f1", "cluster", "w", "cluster_id"),
  cs("nc1", d_nc1, "y", c("x1", "x2"), "f1"),
  cs("nc2", d_nc2, "y", c("x1", "x2"), "f1")
)
# The existence cases of script 45, for the classification
sep_cases <- list(
  f_zero = list(d0, c("x1", "x2"), "fz"), f_zero_kept = list(d0[d0$fz != 4, ], c("x1", "x2"), "fz"),
  f_two = list(d0, c("x1", "x2"), "ft"), f_two_kept = list(d0[d0$ft < 4, ], c("x1", "x2"), "ft"),
  f_ref = list(d0, c("x1", "x2"), "f0"), f_ref_kept = list(d0[d0$f0 != 0, ], c("x1", "x2"), "f0"),
  f_rare = list(d0, c("x1", "x2"), "fr"), x_zint = list(d0, c("xp", "x1", "x2"), "f1"),
  x_zpos = list(d0, c("xz", "x1", "x2"), "f1"), x_two = list(d0, c("xt", "x1", "x2"), "f1"),
  comb = list(d0, c("xa", "xb", "x2"), "f1"), comb1 = list(d0, c("xa1", "xb", "x2"), "f1"),
  nc1 = list(d_nc1, c("x1", "x2"), "f1"), nc2 = list(d_nc2, c("x1", "x2"), "f1"))

lp_exists <- function(X, y) {
  P <- y > 0; Z <- !P
  rP <- qr(X[P, , drop = FALSE])$rank
  if (rP == ncol(X) || !any(Z)) return(list(exists = TRUE, rank_pos = rP))
  N <- svd(X[P, , drop = FALSE], nv = ncol(X))$v[, (rP + 1):ncol(X), drop = FALSE]
  Zm <- -(X[Z, , drop = FALSE] %*% N)
  nb <- nrow(Zm); r <- ncol(Zm)
  sol <- lpSolve::lp("max", c(rep(0, 2 * r), rep(1, nb)), rbind(cbind(-Zm, Zm, diag(nb)), cbind(matrix(0, nb, 2 * r), diag(nb))),
                     rep("<=", 2 * nb), c(rep(0, nb), rep(1, nb)))
  stopifnot(sol$status == 0)
  list(exists = sol$objval < 1e-7, rank_pos = rP)
}
stata_code <- function(case, family) {
  v <- unique(st$value[st$case == case & st$family == family & st$block == "fit" & st$quantity == "exists"])
  stopifnot(length(v) == 1)
  v
}

# The classification, against script 45's
cls <- do.call(rbind, lapply(names(sep_cases), function(cn) {
  s <- sep_cases[[cn]]; ds <- cnt_design(s[[1]], s[[2]], s[[3]])
  lp <- lp_exists(ds$X, s[[1]]$y)
  data.frame(case = cn, rows = nrow(s[[1]]), rank_pos = lp$rank_pos, k = ncol(ds$X), lp_exists = lp$exists,
             stata_exists_poisson = stata_code(cn, "poisson") == 1, stata_exists_nb2 = stata_code(cn, "nb2") == 1)
}))
print(cls, row.names = FALSE)
if (any(cls$lp_exists != cls$stata_exists_poisson | cls$lp_exists != cls$stata_exists_nb2)) stop("The LP classification differs from script 45's")

csv <- list()
bnd <- list()
fits <- list(poisson = list(), nb2 = list())
for (c in cases) {
  ds <- cnt_design(c$d, c$covs, c$fac)
  if (length(ds$omitted)) stopifnot(c$id == "collinear", identical(ds$omitted, "x3"))
  X <- ds$X; yy <- c$d[[c$yv]]; off <- c$d[[c$offv]]
  w <- if (is.null(c$wv)) rep(1, nrow(c$d)) else c$d[[c$wv]]
  for (model in c$models) {
    se_type <- if (c$se == "default") (if (model == "poisson") "robust" else "oim") else c$se
    boundary <- FALSE
    if (model == "nb2") {
      b <- cnt_nb2_boundary(X, yy, off, w)
      boundary <- b$boundary
      code <- stata_code(c$id, "nb2")
      bnd[[length(bnd) + 1]] <- data.frame(case = c$id, se_type = se_type, s0 = b$s0, gap_m1 = b$profile_gap[1], gap_m10 = b$profile_gap[4],
                                           gap_m30 = b$profile_gap[6], boundary = boundary, stata_code = code)
      if (code %in% c(1, 2) && boundary != (code == 2)) stop(sprintf("NB2 boundary of %s: R %s, script 45 %s", c$id, boundary, code))
    }
    f <- if (boundary) b$poisson else cnt_fit(X, yy, off, w, model)
    V <- cnt_vcov(f, se_type, if (se_type == "cluster") c$d[[c$clv]] else NULL)
    G <- if (se_type == "cluster") length(unique(c$d[[c$clv]])) else NA_integer_
    th <- f$th
    se <- sqrt(diag(V)); z <- th / se
    if (boundary) { th <- c(th, lnalpha = -Inf); se <- c(se, lnalpha = NA); z <- c(z, lnalpha = NA) }
    id <- paste(c$id, se_type, if (is.null(c$wv)) "none" else c$wv, if (is.null(c$clv)) "" else c$clv, sep = "|")
    fits[[model]][[id]] <- list(case = c$id, model = model, se_type = se_type, weights = if (is.null(c$wv)) "none" else c$wv,
                                cluster = if (is.null(c$clv)) "" else c$clv, N = nrow(X), N_clust = G, boundary = boundary,
                                coef = data.frame(term = names(th), b = unname(th), se = unname(se), z = unname(z),
                                                  pvalue = unname(2 * pnorm(-abs(z)))),
                                V = V, ll = f$ll, alpha = if (model == "nb2") (if (boundary) 0 else exp(th[["lnalpha"]])) else NA,
                                omitted = ds$omitted, standardized_gradient = f$sg, gHg = f$gHg, newton_steps = f$steps,
                                stable = f$stable, rank_pos = lp_exists(X, yy)$rank_pos, k = ncol(X))
    csv[[length(csv) + 1]] <- data.frame(model = model, id = id, N = nrow(X), N_clust = G, k = ncol(X), boundary = boundary,
                                         ll = sprintf("%.17g", f$ll), max_abs_b = signif(max(abs(f$th)), 8), max_se = signif(max(sqrt(diag(V))), 8),
                                         alpha = if (model == "nb2" && !boundary) signif(exp(f$th[["lnalpha"]]), 8) else NA,
                                         standardized_gradient = signif(f$sg, 3), newton_steps = f$steps)
    cat(sprintf("%-7s %-38s N %4d  ll %22.12f  max|b| %10.4f  sg %.2e  (%d steps)%s\n", model, id, nrow(X), f$ll,
                max(abs(f$th)), f$sg, f$steps, if (boundary) "  [NB2 at alpha = 0: the Poisson fit]" else ""))
  }
}
bnd <- do.call(rbind, bnd)
cat("\nNB2 boundary checks:\n")
print(bnd, row.names = FALSE, digits = 4)

versions <- c(R = R.version.string, haven = as.character(packageVersion("haven")), lpSolve = as.character(packageVersion("lpSolve")))
validation_lib_check("Script 45b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (model in c("poisson", "nb2"))
  saveRDS(list(model = model, fits = fits[[model]], classification = cls, boundary = bnd, versions = versions),
          file.path(refdir, paste0("r_countreg_edge_", model, ".rds")))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(do.call(rbind, csv), file.path(outdir, "45b_r_count_edge.csv"))
cat("Wrote", paste(targets, collapse = " and "), "and", file.path(outdir, "45b_r_count_edge.csv"), "\n")
