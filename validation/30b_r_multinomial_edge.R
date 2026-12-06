# 30b_r_multinomial_edge.R
#
# The R references for the multinomial regression analysis's edge cases
# (MULTINOMIAL_SPEC.md, Section 4, script 30b; Section 5, test 4): every case
# of script 30 that Stata fits to a finite, identified estimate, for the logit
# and the probit, on script 30's data (validation/output/30_sim_multinomial_edge.dta):
#   the six finite separation cases   x_pb, x_pn, f_rare, cpair, nc1, nc2
#   the two omitted-level fits        f_one_drop, f_single_drop (the rows
#                                     without the level, as Stata fits them)
#   the outcome, rows and weights     empty, collinear, x1_miss, w_zero,
#                                     w_kept, few_clust3, few_clust5
#   no predictors                     no_pred under OIM, robust, clustered and
#                                     weighted clustered SEs
# Each fit is script 30's model: the same outcome, terms, rows, weights,
# clusters and SE type, with base outcome code 1 (Car) and the factor's
# lowest code as its reference level. A term collinear with the others is
# dropped as R's pivoted QR decomposition drops it (lm()'s rule), in every
# equation, and recorded as omitted. Rows with a missing value or a zero
# weight are dropped, as Stata drops them.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/30b_r_multinomial_edge.R
#
# Reads  validation/output/30_sim_multinomial_edge.dta (written by script 30),
#        checked against the row counts and sums script 30 recorded in
#        validation/reference/stata_mnreg_edge_behavior.dta
# Writes r_mnreg_edge_logit.rds and r_mnreg_edge_probit.rds in
#        validation/reference, or in the folder named by RAIDERMETRICS_REF_DIR
#        when it is set (a dry run or a verification); it stops if either
#        exists there (CLAUDE.md, hard rule 1). Each is a list with link,
#        fits (one entry per case and SE type: case, se_type, weights as
#        script 30 names them, categories, base, N, N_clust, the coefficient
#        table, V, ll, ll_0, both model tests, df_m, rank_V, omitted and the
#        convergence diagnostics) and versions.
#        validation/output/30b_r_multinomial_edge.csv: the convergence
#        diagnostics, one row per fit (LF line endings)
#        With RAIDERMETRICS_REF_DIR set, it reads script 30's two files from
#        that folder and writes all three files there (a rerun, which leaves
#        the committed files untouched).
#
# The logit: VGAM::vglm(multinomial(refLevel = 1)) at epsilon = 1e-14, then
#   Newton steps with the analytic observed information until
#   g'H^-1 g < 1e-24 (script 32's method).
# The probit: script 32's integrate() reference (MULTINOMIAL_SPEC.md, MD4):
#   Newton steps on the composite Gauss-Legendre rule from the logit's
#   estimates scaled by sqrt(6)/pi, then Newton steps with every probability
#   and derivative integral by stats::integrate() at rel.tol = 1e-12 until
#   g'H^-1 g < 1e-24. Every quantity is the integrate() one.
# Convergence: every fit's standardized gradient, max_k |g_k| sqrt((H^-1)_kk),
#   is asserted below 1e-9 (Section 4's criterion for script 30b).
# Variances: OIM, the inverse observed information; robust, the sandwich
#   with n/(n - 1); clustered, with G/(G - 1), G the clusters among the rows
#   used; the scores and information weighted by the probability weight.
# The model test, on the slopes of every equation: LR, 2 (ll - ll_0) with the
#   closed-form null log likelihood sum W_j ln(W_j / W), and Wald,
#   b_S' V_S^-1 b_S. When V is not of full rank (few clusters) the Wald
#   statistic is missing on max(rank(V) - (J - 1), 0) df (MULTINOMIAL_SPEC.md,
#   Section 3, the model test with few clusters). The rank of V is that of
#   its correlation matrix, singular values above 1e-10 times the largest, so
#   that it does not depend on the scale of the predictors (nc2).
#
# Validation-only dependencies (not in DESCRIPTION): VGAM and haven from the
# R validation library at the versions in validation/r_validation_packages.csv.
# The loaded namespaces are checked before the files are written
# (validation_lib_check()).

source("validation/r_validation_lib.R")
validation_lib_use("Script 30b", c("VGAM", "haven"))
suppressPackageStartupMessages(library(VGAM))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_dir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
links <- c("logit", "probit")
outfiles <- sprintf("r_mnreg_edge_%s.rds", links)
exists_ <- file.exists(file.path(refdir, outfiles))
if (any(exists_)) stop("Reference files exist in ", refdir, ": ", paste(outfiles[exists_], collapse = ", "))
started <- Sys.time()

labs <- c("Car", "Bus", "Train", "Walk")
ed <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(out_dir, "30_sim_multinomial_edge.dta"))))
stopifnot(nrow(ed) == 2000)
# The data are script 30's: its recorded row count and sum for every edge
# variable this script uses
st <- as.data.frame(haven::read_dta(file.path(refdir, "stata_mnreg_edge_behavior.dta")))
for (v in c("x_pb", "x_pn", "f_one", "f_rare", "f_single", "y_cpair", "y_empty", "x1_miss", "w_zero", "w_neg", "g3", "g5", "x3")) {
  r <- st[st$block == "data" & st$term == v, ]
  x <- as.numeric(ed[[v]])
  stopifnot(sum(!is.na(x)) == r$value[r$quantity == "n"],
            abs(sum(x, na.rm = TRUE) - r$value[r$quantity == "sum"]) <= 1e-12 * max(1, abs(r$value[r$quantity == "sum"])))
}

# ============================================================ the cases
# A case: the outcome codes y (1 to 4, labels Car to Walk), the covariates,
# the factor (its codes; the lowest is the reference level), the rows used,
# the weights and the clusters. Terms are named as Stata names them.
make_case <- function(data, y, covs, fac = NULL, keep = TRUE, w = NULL, cluster = NULL) {
  cols <- c(y, covs, fac, w, cluster)
  keep <- keep & stats::complete.cases(data[, cols, drop = FALSE])
  if (!is.null(w)) keep <- keep & data[[w]] > 0
  d <- data[keep, , drop = FALSE]
  X <- cbind("_cons" = 1, as.matrix(d[, covs, drop = FALSE]))
  if (!is.null(fac)) {
    lev <- sort(unique(d[[fac]]))
    for (l in lev[-1]) {
      X <- cbind(X, as.numeric(d[[fac]] == l))
      colnames(X)[ncol(X)] <- paste0(l, ".", fac)
    }
  }
  # a column collinear with the others: dropped as R's pivoted QR drops it
  qx <- qr(X)
  kept <- sort(qx$pivot[seq_len(qx$rank)])
  omitted <- colnames(X)[-kept]
  X <- X[, kept, drop = FALSE]
  codes <- sort(unique(d[[y]]))
  yi <- match(d[[y]], codes)
  list(X = X, yi = yi, J = length(codes), categories = labs[codes], base = codes[1], Y = outer(yi, seq_along(codes), "==") * 1,
       w = if (is.null(w)) rep(1, nrow(d)) else d[[w]], weighted = !is.null(w),
       cl = if (is.null(cluster)) NULL else d[[cluster]], n = nrow(d), omitted_cols = omitted)
}
nc <- rbind(ed, ed[1, ])
nc$x1[nrow(nc)] <- 200
nc$mode[nrow(nc)] <- 4
nc$x1e5 <- nc$x1 * 1e5
cases <- list(
  x_pb = make_case(ed, "mode", c("x1", "x2", "x_pb"), "f1"),
  x_pn = make_case(ed, "mode", c("x1", "x2", "x_pn"), "f1"),
  f_rare = make_case(ed, "mode", c("x1", "x2"), "f_rare"),
  cpair = make_case(ed, "y_cpair", c("x1", "x2"), "f1"),
  nc1 = make_case(nc, "mode", c("x1", "x2"), "f1"),
  nc2 = make_case(nc, "mode", c("x1e5", "x2"), "f1"),
  f_one_drop = make_case(ed, "mode", c("x1", "x2"), "f_one", keep = ed$f_one != 4),
  f_single_drop = make_case(ed, "mode", c("x1", "x2"), "f_single", keep = ed$f_single != 4),
  empty = make_case(ed, "y_empty", c("x1", "x2"), "f1"),
  collinear = make_case(ed, "mode", c("x1", "x2", "x3"), "f1"),
  x1_miss = make_case(ed, "mode", c("x1_miss", "x2"), "f1"),
  w_zero = make_case(ed, "mode", c("x1", "x2"), "f1", w = "w_zero", cluster = "cluster_id"),
  w_kept = make_case(ed, "mode", c("x1", "x2"), "f1", keep = ed$w_zero > 0 & ed$w_neg > 0, w = "w", cluster = "cluster_id"),
  few_clust3 = make_case(ed, "mode", c("x1", "x2"), "f1", cluster = "g3"),
  few_clust5 = make_case(ed, "mode", c("x1", "x2"), "f1", cluster = "g5"),
  no_pred = make_case(ed, "mode", character(0), cluster = "cluster_id"),
  no_pred_w = make_case(ed, "mode", character(0), w = "w", cluster = "cluster_id"))
stopifnot(identical(cases$collinear$omitted_cols, "x3"), all(lengths(lapply(cases[names(cases) != "collinear"], `[[`, "omitted_cols")) == 0))
# The fits: case (script 30's name), the case's data, se_type, weights
fits <- rbind(
  data.frame(case = c("x_pb", "x_pn", "f_rare", "cpair", "nc1", "nc2", "f_one_drop", "f_single_drop", "empty", "collinear", "x1_miss"),
             data = NA, se_type = "oim", weights = ""),
  data.frame(case = c("w_zero", "w_kept", "few_clust3", "few_clust5"), data = NA, se_type = "cluster", weights = c("w_zero", "w", "", "")),
  data.frame(case = "no_pred", data = c("no_pred", "no_pred", "no_pred", "no_pred_w"), se_type = c("oim", "robust", "cluster", "cluster"),
             weights = c("", "", "", "w")))
fits$data <- ifelse(is.na(fits$data), fits$case, fits$data)

B_of <- function(th, kp, J) { B <- matrix(0, kp, J); B[, -1] <- matrix(th, kp); B }
qform <- function(g, H) sum(g * solve(H, g))
std_grad <- function(g, H) max(abs(g) * sqrt(diag(solve(H))))

# ============================================================ the logit
lg_P <- function(B, X) { E <- X %*% B; E <- exp(E - apply(E, 1, max)); E / rowSums(E) }
lg_parts <- function(th, cs) {
  X <- cs$X; kp <- ncol(X); J <- cs$J; w <- cs$w; q <- length(th)
  P <- lg_P(B_of(th, kp, J), X)
  S <- do.call(cbind, lapply(2:J, function(j) X * (w * (cs$Y[, j] - P[, j]))))
  H <- matrix(0, q, q)
  for (a in 2:J) for (b in 2:J) {
    v <- w * P[, a] * ((a == b) - P[, b])
    H[(a - 2) * kp + 1:kp, (b - 2) * kp + 1:kp] <- crossprod(X, v * X)
  }
  list(ll = sum(w * log(rowSums(cs$Y * P))), S = S, g = colSums(S), H = H)
}
fit_logit <- function(cs) {
  kp <- ncol(cs$X); J <- cs$J
  vd <- data.frame(y_ = factor(cs$yi, levels = 1:J), w_ = cs$w)
  for (k in seq_len(kp - 1)) vd[[paste0("v", k)]] <- cs$X[, k + 1]
  fml <- as.formula(paste("y_ ~", if (kp > 1) paste0("v", seq_len(kp - 1), collapse = " + ") else "1"))
  f <- vglm(fml, multinomial(refLevel = 1), data = vd, weights = w_, control = vglm.control(epsilon = 1e-14, maxit = 100))
  th0 <- as.vector(matrix(coef(f), ncol = J - 1, byrow = TRUE))   # by equation, then term
  th <- th0; steps <- 0
  repeat {
    p <- lg_parts(th, cs); d <- solve(p$H, p$g)
    if (sum(p$g * d) < 1e-24 || steps >= 10) break
    th <- th + d; steps <- steps + 1
  }
  list(th = th, parts = p, diag = list(vglm_iterations = f@iter, polish_steps = steps, vglm_to_polished_rel = max(abs(th0 - th) / pmax(abs(th), 1e-300))))
}

# ============================================================ the probit
int1 <- function(f, scale = 1) {
  for (at in c(0, 1e-16, 1e-15, 1e-14, 1e-13) * scale) {
    r <- tryCatch(integrate(f, -Inf, Inf, rel.tol = 1e-12, abs.tol = at, subdivisions = 2000L)$value, error = function(e) NULL)
    if (!is.null(r)) return(r)
  }
  stop("integrate() failed at every tolerance")
}
pr_row_int <- function(D, need_H = TRUE) {
  m <- length(D)
  P <- int1(function(z) { r <- dnorm(z); for (dm in D) r <- r * pnorm(z + dm); r })
  g <- vapply(1:m, function(a) int1(function(z) { r <- dnorm(z) * dnorm(z + D[a]); for (l in setdiff(1:m, a)) r <- r * pnorm(z + D[l]); r }, P), 0)
  H <- NULL
  if (need_H) {
    H <- matrix(0, m, m)
    for (a in 1:m) {
      H[a, a] <- int1(function(z) { r <- -dnorm(z) * (z + D[a]) * dnorm(z + D[a]); for (l in setdiff(1:m, a)) r <- r * pnorm(z + D[l]); r }, P)
      if (a < m) for (b in (a + 1):m)
        H[a, b] <- H[b, a] <- int1(function(z) { r <- dnorm(z) * dnorm(z + D[a]) * dnorm(z + D[b]); for (l in setdiff(1:m, c(a, b))) r <- r * pnorm(z + D[l]); r }, P)
    }
  }
  list(P = P, g = g, H = H)
}
gl20 <- local({ K <- 20; i <- seq_len(K - 1); b <- i / sqrt(4 * i^2 - 1); Jm <- matrix(0, K, K)
  Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- b; e <- eigen(Jm, symmetric = TRUE); list(t = e$values, w = 2 * e$vectors[1, ]^2) })
gl_rule <- function(Dmat) {
  hi <- 14 + ceiling(max(0, -min(Dmat)))
  edges <- seq(-14, hi, by = 1)
  list(z = unlist(lapply(edges[-length(edges)], function(a) a + (gl20$t + 1) / 2)), w = rep(gl20$w / 2, length(edges) - 1))
}
pr_rows_gl <- function(Dmat, need_H = TRUE) {
  r <- gl_rule(Dmat); nr <- nrow(Dmat); m <- ncol(Dmat); K <- length(r$z)
  Z <- matrix(r$z, nr, K, byrow = TRUE); W <- matrix(r$w * dnorm(r$z), nr, K, byrow = TRUE)
  Fm <- lapply(1:m, function(a) pnorm(Z + Dmat[, a])); fm <- lapply(1:m, function(a) dnorm(Z + Dmat[, a]))
  others <- function(ex) { o <- W; for (l in setdiff(1:m, ex)) o <- o * Fm[[l]]; o }
  P <- rowSums(others(integer(0)))
  g <- matrix(sapply(1:m, function(a) rowSums(others(a) * fm[[a]])), nr, m)
  H <- NULL
  if (need_H) {
    H <- array(0, c(nr, m, m))
    for (a in 1:m) {
      H[, a, a] <- rowSums(others(a) * (-(Z + Dmat[, a])) * fm[[a]])
      if (a < m) for (b in (a + 1):m) H[, a, b] <- H[, b, a] <- rowSums(others(c(a, b)) * fm[[a]] * fm[[b]])
    }
  }
  list(P = P, g = g, H = H)
}
pr_outcome <- function(B, Xm, j, rule, need_H = TRUE) {
  E <- Xm %*% B; Dmat <- E[, j] - E[, -j, drop = FALSE]; m <- ncol(Dmat)
  if (rule == "gl") return(pr_rows_gl(Dmat, need_H))
  rs <- lapply(seq_len(nrow(Dmat)), function(i) pr_row_int(Dmat[i, ], need_H))
  list(P = vapply(rs, `[[`, 0, "P"), g = matrix(t(vapply(rs, `[[`, numeric(m), "g")), ncol = m),
       H = if (need_H) aperm(array(unlist(lapply(rs, `[[`, "H")), c(m, m, length(rs))), c(3, 1, 2)) else NULL)
}
# d D_m / d theta for outcome j: one block per other outcome; theta stacks the
# columns of outcomes 2 to J
dD <- function(Xm, j, J) {
  others <- setdiff(1:J, j)
  lapply(others, function(o) do.call(cbind, lapply(2:J, function(r) Xm * ((r == j) - (r == o)))))
}
pr_parts <- function(th, cs, rule) {
  X <- cs$X; kp <- ncol(X); J <- cs$J; w <- cs$w; q <- length(th); B <- B_of(th, kp, J)
  S <- matrix(0, cs$n, q); H <- matrix(0, q, q); ll <- 0
  for (j in 1:J) {
    rows <- which(cs$yi == j)
    o <- pr_outcome(B, X[rows, , drop = FALSE], j, rule)
    M <- dD(X[rows, , drop = FALSE], j, J)
    ll <- ll + sum(w[rows] * log(o$P))
    s <- o$g / o$P
    for (a in seq_along(M)) S[rows, ] <- S[rows, ] + w[rows] * s[, a] * M[[a]]
    for (a in seq_along(M)) for (b in seq_along(M)) {
      hab <- o$H[, a, b] / o$P - s[, a] * s[, b]
      H <- H - crossprod(M[[a]], w[rows] * hab * M[[b]])
    }
  }
  list(ll = ll, S = S, g = colSums(S), H = H)
}
pr_ll_gl <- function(th, cs) {
  B <- B_of(th, ncol(cs$X), cs$J); ll <- 0
  for (j in 1:cs$J) {
    rows <- which(cs$yi == j)
    ll <- ll + sum(cs$w[rows] * log(pr_outcome(B, cs$X[rows, , drop = FALSE], j, "gl", need_H = FALSE)$P))
  }
  ll
}
fit_probit <- function(cs, th_logit) {
  th <- th_logit * sqrt(6) / pi
  it <- c(gl = 0, int = 0)
  for (rule in c("gl", "int")) repeat {
    p <- pr_parts(th, cs, rule)
    d <- solve(p$H, p$g)
    if (sum(p$g * d) < 1e-24 || it[rule] >= if (rule == "gl") 50 else 20) break
    t <- 1
    if (rule == "gl") repeat { if (pr_ll_gl(th + t * d, cs) >= p$ll - 1e-12 * abs(p$ll) || t < 1e-8) break; t <- t / 2 }
    th <- th + t * d; it[rule] <- it[rule] + 1
  }
  pg <- pr_parts(th, cs, "gl")
  list(th = th, parts = p, diag = list(newton_iterations_gl = unname(it["gl"]), newton_iterations_integrate = unname(it["int"]),
                                       gl_ll_rel = abs(pg$ll / p$ll - 1)))
}

# ============================================================ the references
corr_rank <- function(V) {
  s <- 1 / sqrt(diag(V)); d <- svd(V * outer(s, s), nu = 0, nv = 0)$d
  sum(d > 1e-10 * max(d))
}
reference <- function(link, est, cs, se_type) {
  X <- cs$X; kp <- ncol(X); J <- cs$J; th <- est$th; p <- est$parts
  eqs <- cs$categories[-1]
  nm <- as.vector(t(outer(eqs, colnames(X), paste, sep = ":")))
  Hinv <- solve(p$H)
  V <- switch(se_type,
    oim = Hinv,
    robust = Hinv %*% crossprod(p$S) %*% Hinv * cs$n / (cs$n - 1),
    cluster = { G <- length(unique(cs$cl)); Sg <- rowsum(p$S, cs$cl); Hinv %*% crossprod(Sg) %*% Hinv * G / (G - 1) })
  dimnames(V) <- list(nm, nm)
  se <- sqrt(diag(V)); z <- th / se
  coef <- data.frame(term = nm, b = th, se = unname(se), z = unname(z), pvalue = 2 * pnorm(-abs(z)))
  Wj <- tapply(cs$w, factor(cs$yi, levels = 1:J), sum)
  ll0 <- sum(Wj * log(Wj / sum(cs$w)))
  slopes <- which(!endsWith(nm, ":_cons")); q <- length(slopes)
  rk <- corr_rank(V)
  full <- q > 0 && corr_rank(V[slopes, slopes, drop = FALSE]) == q
  wald <- if (full) drop(th[slopes] %*% solve(V[slopes, slopes], th[slopes])) else NA_real_
  df_m <- if (rk == length(th)) q else max(rk - (J - 1), 0)
  lr <- 2 * (p$ll - ll0)
  list(case = NA_character_, se_type = se_type, weights = NA_character_, link = link,
       categories = cs$categories, base = cs$base, N = cs$n, N_clust = if (se_type == "cluster") length(unique(cs$cl)) else NA_integer_,
       coef = coef, V = V, ll = p$ll, ll_0 = ll0,
       lr_model = lr, lr_p = if (q > 0) pchisq(lr, q, lower.tail = FALSE) else NA_real_,
       wald_model = wald, wald_p = if (is.na(wald)) NA_real_ else pchisq(wald, df_m, lower.tail = FALSE),
       df_m = df_m, k = length(th), rank_V = rk,
       omitted = as.vector(outer(eqs, cs$omitted_cols, paste, sep = ":")),
       max_abs_gradient = max(abs(p$g)), standardized_gradient = std_grad(p$g, p$H), gHg = qform(p$g, p$H))
}

out <- list(); diags <- list()
for (link in links) out[[link]] <- list(link = link, fits = list(),
  versions = c(R = R.version.string, VGAM = as.character(packageVersion("VGAM")), haven = as.character(packageVersion("haven"))))
for (key in unique(fits$data)) {
  cs <- cases[[key]]
  lf <- fit_logit(cs)
  t1 <- Sys.time()
  pf <- fit_probit(cs, lf$th)
  t2 <- Sys.time()
  for (link in links) {
    est <- if (link == "logit") lf else pf
    sg <- std_grad(est$parts$g, est$parts$H)
    if (!(sg < 1e-9)) stop(sprintf("%s, %s: standardized gradient %.3g is not below 1e-9", link, key, sg))
    for (i in which(fits$data == key)) {
      r <- reference(link, est, cs, fits$se_type[i])
      r$case <- fits$case[i]; r$weights <- fits$weights[i]
      r$diagnostics <- est$diag
      id <- if (fits$case[i] == "no_pred") paste0("no_pred_", if (fits$weights[i] == "w") "pw_" else "", fits$se_type[i]) else fits$case[i]
      out[[link]]$fits[[id]] <- r
      diags[[length(diags) + 1]] <- data.frame(link = link, fit = id, case = r$case, se_type = r$se_type, weights = r$weights, N = r$N,
        J = cs$J, k = r$k, ll = sprintf("%.17g", r$ll), max_abs_gradient = r$max_abs_gradient, standardized_gradient = r$standardized_gradient,
        gHg = r$gHg, convergence = paste(names(est$diag), format(unlist(est$diag), digits = 3), sep = " = ", collapse = "; "))
    }
  }
  cat(sprintf("%-13s N %4d: logit ll %.10f (std gradient %.1e), probit ll %.10f (std gradient %.1e), probit %.0f s\n", key, cs$n,
              lf$parts$ll, std_grad(lf$parts$g, lf$parts$H), pf$parts$ll, std_grad(pf$parts$g, pf$parts$H), as.numeric(t2 - t1, units = "secs")))
}
stopifnot(all(lengths(lapply(out, `[[`, "fits")) == nrow(fits)))
validation_lib_check("Script 30b")
for (link in links) saveRDS(out[[link]], file.path(refdir, sprintf("r_mnreg_edge_%s.rds", link)))

# Write a CSV with LF line endings on every platform. On Windows, write.csv()
# to a file name writes CRLF, even when eol is set to a line feed, while
# .gitattributes stores CSVs with LF; a binary connection writes the bytes
# unchanged.
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(out_dir, showWarnings = FALSE)
write_csv_lf(do.call(rbind, diags), file.path(out_dir, "30b_r_multinomial_edge.csv"))
cat(sprintf("\nwrote %s to %s in %.1f minutes\n", paste(outfiles, collapse = " and "), refdir, as.numeric(Sys.time() - started, units = "mins")))
