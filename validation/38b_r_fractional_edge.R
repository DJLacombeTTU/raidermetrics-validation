# 38b_r_fractional_edge.R
#
# The R references for the fractional regression analysis's edge cases
# (FRACTIONAL_SPEC.md, Section 4, "Edge cases"; Section 0, FD3): every case of
# script 38 whose estimate exists by the theory (Section 1, "Perfect prediction
# and nonexistence"), both links, at tight tolerances with a Newton polish.
# Also the theory's classification of every separation case, by linear
# programming, checked against the classification script 38 records. Run from
# the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/38b_r_fractional_edge.R
#
# Reads   validation/data/sim_fractional.dta (script 37)
#         <refdir>/stata_fracreg_edge_behavior.dta (script 38), for its
#         classification and its edge variables' counts and sums
# Writes  <refdir>/r_fracreg_edge_logit.rds, <refdir>/r_fracreg_edge_probit.rds,
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference; and <outdir>/38b_r_fractional_edge.csv
#         (LF line endings), one row per fit, <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The reference fit: glm(quasibinomial(link)) at epsilon = 1e-14 (the start),
# then Newton steps with the observed information (Section 1) until
# g'H^-1 g < 1e-24, with step-halving; the standardized gradient
# max_k |g_k| sqrt((H^-1)_kk) is asserted below 1e-9. Every term on the log
# scale (plogis and pnorm with log.p = TRUE), y ln G dropped at y = 0 and
# (1 - y) ln(1 - G) at y = 1. Collinear columns are dropped by pivoted QR,
# the later column of a set, as Stata's omitted terms (asserted: only x3, in
# collinear). The variances: model-based H^-1 (scale 1), robust
# n/(n - 1) H^-1 S'S H^-1, clustered G/(G - 1) H^-1 (sum_g S_g S_g') H^-1,
# n and G counting rows and clusters; each fit stores its own SE type's V and
# the model-based V (Stata's e(V_modelbased)). rank_V is the rank of V's
# correlation matrix (singular values above 1e-10 times the largest).
#
# The classification (step 5 of Section 1's derivation): the estimate fails
# to exist iff some d != 0 has X_I d = 0, X_Z d <= 0 and X_O d >= 0. With N a
# basis of the null space of X_I, d = N u; lpSolve maximizes sum t_i subject
# to t_i <= s_i z_i'u and 0 <= t_i <= 1 (z = X_B N, s = +1 at 1 and -1 at 0);
# a positive maximum is a separating direction.
#
# Each rds is list(link, fits = list(<id> = list(case, se_type, weights,
# cluster, link, N, N_clust, coef (data.frame term, b, se, se_mb, z, pvalue),
# V, V_mb, ll, ll_0, rank_V, omitted, standardized_gradient, gHg,
# polish_steps, rank_interior, k)), classification (data.frame case, rows,
# rank_interior, k, lp_exists, stata_exists), versions).

source("validation/r_validation_lib.R")
validation_lib_use("Script 38b", c("haven", "lpSolve"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
targets <- file.path(refdir, paste0("r_fracreg_edge_", c("logit", "probit"), ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))
stata_file <- file.path(refdir, "stata_fracreg_edge_behavior.dta")
stopifnot(file.exists(stata_file))
st <- as.data.frame(haven::read_dta(stata_file))

d0 <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_fractional.dta")))
d0$row <- seq_len(nrow(d0))
y <- d0$stock_share
d0$Z <- as.numeric(y == 0); d0$O <- as.numeric(y == 1); d0$I <- as.numeric(y > 0 & y < 1)
# rk: the position of a row among the rows with the same (Z, O), in row order
d0$rk <- ave(d0$row, d0$Z, d0$O, FUN = seq_along)
Zr <- d0$Z == 1; Or <- d0$O == 1; Ir <- d0$I == 1; rk <- d0$rk
d0$xz <- ifelse(Zr, 0, exp(d0$x1))
d0$xp <- ifelse(Zr, exp(d0$x2), 0)
d0$xs <- ifelse(Ir, 0, ifelse(Zr, -exp(d0$x1), exp(d0$x2)))
d0$xs1 <- ifelse(Ir & rk == 1, 0.5, d0$xs)
d0$fz <- ifelse(Zr & rk <= 40, 4, d0$f1)
d0$fo <- ifelse(Or & rk <= 30, 4, d0$f1)
d0$fm <- ifelse((Zr | Or) & rk <= 20, 4, d0$f1)
d0$fb <- ifelse(Zr & rk <= 20, 4, ifelse(Or & rk <= 20, 5, d0$f1))
d0$fr <- ifelse((Zr & rk <= 40) | (Ir & rk == 1), 4, d0$f1)
d0$s <- ifelse(Ir, 0, ifelse(Zr, -(1 + abs(d0$x2)), 1 + abs(d0$x2)))
d0$s1 <- ifelse(d0$I == 1 & d0$rk == 1, 0.5, d0$s)
d0$xa <- d0$x1 + 0.5 * d0$s; d0$xb <- d0$x1 - 0.5 * d0$s
d0$xa1 <- d0$x1 + 0.5 * d0$s1; d0$xb1 <- d0$x1 - 0.5 * d0$s1
d0$y_bin <- as.numeric(d0$stock_share >= 0.25)
d0$y_int <- 0.01 + 0.98 * d0$stock_share
d0$x1_miss <- ifelse(d0$row <= 25, NA, d0$x1)
d0$x3 <- d0$x1 + d0$x2
for (k in c(3, 5, 6)) d0[[paste0("g", k)]] <- 1 + d0$cluster_id %% k
d0$w_all <- ifelse(d0$row >= 26 & d0$row <= 45, NA, ifelse(d0$row >= 46 & d0$row <= 65, 0, ifelse(d0$row >= 66 & d0$row <= 85, -d0$w, d0$w)))

# The edge variables against Stata's data block (count and sum)
for (v in c("stock_share", "xz", "xp", "xs", "xs1", "fz", "fo", "fm", "fb", "fr", "s", "s1", "xa", "xb", "xa1", "xb1",
            "y_bin", "y_int", "x1_miss", "x3", "g3", "g5", "g6", "w_all")) {
  sv <- function(q) st$value[st$case == "data" & st$block == "data" & st$term == v & st$quantity == q]
  x <- d0[[v]]
  ok <- sum(!is.na(x)) == sv("n") && abs(sum(x, na.rm = TRUE) - sv("sum")) <= 1e-9 * max(1, abs(sv("sum")))
  if (!ok) stop("Edge variable ", v, " differs from script 38's")
}
nc <- d0[1, ]; nc$x1 <- -200; nc$stock_share <- 0
d_nc <- rbind(nc, d0); d_nc$x1e5 <- d_nc$x1 * 1e5

# Cases: id, case, data, outcome, covariates, factor, se type, weights, cluster
cases <- list(
  list("x_zero_at0", d0[d0$stock_share < 1, ], "stock_share", c("xz", "x2"), "f1"),
  list("x_split1", d0, "stock_share", c("xs1", "x1", "x2"), "f1"),
  list("f_zero_kept", d0[d0$fz != 4, ], "stock_share", c("x1", "x2"), "fz"),
  list("f_one_kept", d0[d0$fo != 4, ], "stock_share", c("x1", "x2"), "fo"),
  list("f_mixed01", d0, "stock_share", c("x1", "x2"), "fm"),
  list("f_both_kept", d0[d0$fb < 4, ], "stock_share", c("x1", "x2"), "fb"),
  list("f_rare", d0, "stock_share", c("x1", "x2"), "fr"),
  list("comb1", d0, "stock_share", c("xa1", "xb1", "x2"), "f1"),
  list("y_bin", d0, "y_bin", c("x1", "x2"), "f1"),
  list("y_int", d0, "y_int", c("x1", "x2"), "f1"),
  list("no_pred", d0, "stock_share", character(0), NULL),
  list("no_pred", d0, "stock_share", character(0), NULL, "cluster", NULL, "cluster_id"),
  list("no_pred", d0, "stock_share", character(0), NULL, "cluster", "w", "cluster_id"),
  list("collinear", d0, "stock_share", c("x1", "x2", "x3"), "f1"),
  list("few_clust", d0, "stock_share", c("x1", "x2"), "f1", "cluster", NULL, "g3"),
  list("few_clust", d0, "stock_share", c("x1", "x2"), "f1", "cluster", NULL, "g5"),
  list("few_clust", d0, "stock_share", c("x1", "x2"), "f1", "cluster", NULL, "g6"),
  list("x1_miss", d0[!is.na(d0$x1_miss), ], "stock_share", c("x1_miss", "x2"), "f1"),
  list("w_kept", d0[!is.na(d0$w_all) & d0$w_all > 0, ], "stock_share", c("x1", "x2"), "f1", "cluster", "w", "cluster_id"),
  list("nc1", d_nc, "stock_share", c("x1", "x2"), "f1"),
  list("nc2", d_nc, "stock_share", c("x1e5", "x2"), "f1")
)
# The separation cases of script 38, for the classification
sep_cases <- list(
  x_zero_at0 = list(d0[d0$stock_share < 1, ], c("xz", "x2"), "f1"), x_zero_int = list(d0, c("xp", "x1", "x2"), "f1"),
  x_split = list(d0, c("xs", "x1", "x2"), "f1"), x_split1 = list(d0, c("xs1", "x1", "x2"), "f1"),
  x_split_noint = list(d0[d0$I == 0, ], c("xs", "x1", "x2"), "f1"), f_zero = list(d0, c("x1", "x2"), "fz"),
  f_zero_kept = list(d0[d0$fz != 4, ], c("x1", "x2"), "fz"), f_one = list(d0, c("x1", "x2"), "fo"),
  f_one_kept = list(d0[d0$fo != 4, ], c("x1", "x2"), "fo"), f_mixed01 = list(d0, c("x1", "x2"), "fm"),
  f_both = list(d0, c("x1", "x2"), "fb"), f_both_kept = list(d0[d0$fb < 4, ], c("x1", "x2"), "fb"),
  f_rare = list(d0, c("x1", "x2"), "fr"), comb = list(d0, c("xa", "xb", "x2"), "f1"),
  comb1 = list(d0, c("xa1", "xb1", "x2"), "f1"), nc1 = list(d_nc, c("x1", "x2"), "f1"), nc2 = list(d_nc, c("x1e5", "x2"), "f1"))

# The design, with Stata's term names (_cons, the covariates, <level>.<factor>
# for every level but the first present), collinear columns dropped
design <- function(d, covs, fac) {
  X <- matrix(1, nrow(d), 1, dimnames = list(NULL, "_cons"))
  for (v in covs) { X <- cbind(X, as.numeric(d[[v]])); colnames(X)[ncol(X)] <- v }
  if (!is.null(fac)) {
    levs <- sort(unique(d[[fac]]))
    for (l in levs[-1]) { X <- cbind(X, as.numeric(d[[fac]] == l)); colnames(X)[ncol(X)] <- paste0(l, ".", fac) }
  }
  q <- qr(X, tol = 1e-10)
  keep <- sort(q$pivot[seq_len(q$rank)])
  list(X = X[, keep, drop = FALSE], omitted = colnames(X)[-keep])
}

lG <- function(e, link) if (link == "logit") plogis(e, log.p = TRUE) else pnorm(e, log.p = TRUE)
qsum <- function(e, y, w, link) sum(w * (ifelse(y > 0, y * lG(e, link), 0) + ifelse(y < 1, (1 - y) * lG(-e, link), 0)))
lam <- function(e, y, link) {
  if (link == "logit") return(y - plogis(e))
  r1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE)); r0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  ifelse(y > 0, y * r1, 0) - ifelse(y < 1, (1 - y) * r0, 0)
}
hw <- function(e, y, link) {
  if (link == "logit") return(exp(plogis(e, log.p = TRUE) + plogis(-e, log.p = TRUE)))
  r1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE)); r0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  pmin(pmax(ifelse(y > 0, y * r1 * (r1 + e), 0) + ifelse(y < 1, (1 - y) * r0 * (r0 - e), 0), 0), 1)
}

ref_fit <- function(X, y, w, link) {
  g0 <- suppressWarnings(glm.fit(X, y, weights = w, family = quasibinomial(link = link),
                                 control = glm.control(epsilon = 1e-14, maxit = 100)))
  b <- g0$coefficients
  b[is.na(b)] <- 0
  steps <- 0
  for (it in 1:200) {
    e <- drop(X %*% b)
    g <- colSums(X * (w * lam(e, y, link)))
    H <- crossprod(X, X * (w * hw(e, y, link)))
    d <- solve(H, g)
    gHg <- sum(g * d)
    if (gHg < 1e-24) break
    t <- 1; l0 <- qsum(e, y, w, link)
    while (qsum(drop(X %*% (b + t * d)), y, w, link) < l0 - 1e-12 * (1 + abs(l0)) && t > 2^-30) t <- t / 2
    b <- b + t * d
    steps <- steps + 1
  }
  e <- drop(X %*% b)
  g <- colSums(X * (w * lam(e, y, link)))
  H <- crossprod(X, X * (w * hw(e, y, link)))
  Hi <- solve(H)
  sg <- max(abs(g) * sqrt(diag(Hi)))
  stopifnot(sg < 1e-9)
  list(b = b, H = H, Hi = Hi, S = X * (w * lam(e, y, link)), ll = qsum(e, y, w, link), sg = sg, gHg = sum(g * solve(H, g)), steps = steps)
}

rank_corr <- function(V) {
  dg <- sqrt(diag(V)); if (any(dg == 0)) return(NA_integer_)
  sv <- svd(V / outer(dg, dg))$d
  sum(sv > 1e-10 * max(sv))
}

lp_exists <- function(X, y) {
  I <- y > 0 & y < 1; B <- !I
  if (!any(B)) return(list(exists = TRUE, rank_I = qr(X)$rank))
  rI <- if (any(I)) qr(X[I, , drop = FALSE])$rank else 0
  if (rI == ncol(X)) return(list(exists = TRUE, rank_I = rI))
  N <- if (any(I)) svd(X[I, , drop = FALSE], nv = ncol(X))$v[, (rI + 1):ncol(X), drop = FALSE] else diag(ncol(X))
  Z <- (X[B, , drop = FALSE] %*% N) * ifelse(y[B] == 1, 1, -1)
  nb <- nrow(Z); r <- ncol(Z)
  sol <- lpSolve::lp("max", c(rep(0, 2 * r), rep(1, nb)), rbind(cbind(-Z, Z, diag(nb)), cbind(matrix(0, nb, 2 * r), diag(nb))),
                     rep("<=", 2 * nb), c(rep(0, nb), rep(1, nb)))
  stopifnot(sol$status == 0)
  list(exists = sol$objval < 1e-7, rank_I = rI)
}

# The classification, against script 38's
cls <- do.call(rbind, lapply(names(sep_cases), function(cn) {
  s <- sep_cases[[cn]]; ds <- design(s[[1]], s[[2]], s[[3]])
  lp <- lp_exists(ds$X, s[[1]]$stock_share)
  se <- st$value[st$case == cn & st$model == "fracreg" & st$block == "fit" & st$quantity == "exists"]
  stopifnot(length(unique(se)) == 1)
  data.frame(case = cn, rows = nrow(s[[1]]), rank_interior = lp$rank_I, k = ncol(ds$X), lp_exists = lp$exists, stata_exists = se[1] == 1)
}))
print(cls, row.names = FALSE)
if (any(cls$lp_exists != cls$stata_exists)) stop("The LP classification differs from script 38's")

csv <- list()
for (link in c("logit", "probit")) {
  fits <- list()
  for (cs in cases) {
    id_case <- cs[[1]]; d <- cs[[2]]; yv <- cs[[3]]; covs <- cs[[4]]; fac <- cs[[5]]
    se_type <- if (length(cs) >= 6) cs[[6]] else "robust"
    wv <- if (length(cs) >= 7) cs[[7]] else NULL
    clv <- if (length(cs) >= 8) cs[[8]] else NULL
    ds <- design(d, covs, fac)
    if (length(ds$omitted)) stopifnot(id_case == "collinear", identical(ds$omitted, "x3"))
    X <- ds$X; yy <- d[[yv]]; w <- if (is.null(wv)) rep(1, nrow(d)) else d[[wv]]
    n <- nrow(X)
    f <- ref_fit(X, yy, w, link)
    Vmb <- f$Hi
    if (se_type == "robust") {
      V <- f$Hi %*% crossprod(f$S) %*% f$Hi * n / (n - 1); G <- NA_integer_
    } else {
      Sc <- rowsum(f$S, d[[clv]]); G <- nrow(Sc)
      V <- f$Hi %*% crossprod(Sc) %*% f$Hi * G / (G - 1)
    }
    dimnames(V) <- dimnames(Vmb) <- list(colnames(X), colnames(X))
    W <- sum(w); yb <- sum(w * yy) / W
    se <- sqrt(diag(V)); z <- f$b / se
    id <- paste(id_case, se_type, if (is.null(wv)) "none" else wv, if (is.null(clv)) "" else clv, sep = "|")
    fits[[id]] <- list(case = id_case, se_type = se_type, weights = if (is.null(wv)) "none" else wv, cluster = if (is.null(clv)) "" else clv,
                       link = link, N = n, N_clust = G,
                       coef = data.frame(term = colnames(X), b = unname(f$b), se = unname(se), se_mb = unname(sqrt(diag(Vmb))),
                                         z = unname(z), pvalue = unname(2 * pnorm(-abs(z)))),
                       V = V, V_mb = Vmb, ll = f$ll, ll_0 = W * (yb * log(yb) + (1 - yb) * log(1 - yb)), rank_V = rank_corr(V),
                       omitted = ds$omitted, standardized_gradient = f$sg, gHg = f$gHg, polish_steps = f$steps,
                       rank_interior = lp_exists(X, yy)$rank_I, k = ncol(X))
    csv[[length(csv) + 1]] <- data.frame(link = link, id = id, N = n, N_clust = G, k = ncol(X), ll = sprintf("%.17g", f$ll),
                                         max_abs_b = signif(max(abs(f$b)), 8), max_se = signif(max(se), 8), rank_V = rank_corr(V),
                                         standardized_gradient = signif(f$sg, 3), newton_steps = f$steps)
    cat(sprintf("%-6s %-48s N %4d  ll %20.12f  max|b| %9.4f  standardized gradient %.2e  (%d Newton steps)\n", link, id, n, f$ll,
                max(abs(f$b)), f$sg, f$steps))
  }
  assign(paste0("fits_", link), fits)
}

versions <- c(R = R.version.string, haven = as.character(packageVersion("haven")), lpSolve = as.character(packageVersion("lpSolve")))
validation_lib_check("Script 38b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (link in c("logit", "probit"))
  saveRDS(list(link = link, fits = get(paste0("fits_", link)), classification = cls, versions = versions),
          file.path(refdir, paste0("r_fracreg_edge_", link, ".rds")))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(do.call(rbind, csv), file.path(outdir, "38b_r_fractional_edge.csv"))
cat("Wrote", paste(file.path(refdir, paste0("r_fracreg_edge_", c("logit", "probit"), ".rds")), collapse = " and "),
    "and", file.path(outdir, "38b_r_fractional_edge.csv"), "\n")
