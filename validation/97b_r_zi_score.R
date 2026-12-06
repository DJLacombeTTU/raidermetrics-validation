# 97b_r_zi_score.R
#
# The R references for the score test for zero inflation (EXTENSIONS_SPEC.md,
# Sections 6 and 7.1, pipeline 97): every case and block of
# 97_stata_zi_score.do, computed independently of the module and of Stata
# (R2 rules), from S0's derivation by a different route: the NB2 fit by
# validation/count_r_lib.R's hand-written Newton (cnt_fit()), the NB1 fit by
# Newton on its analytic score (written here; the Hessian by numDeriv's
# Richardson Jacobian of the score), and the expected information as
# E[u u'] of the full score vector (the zero-inflated score at g = 0 and the
# baseline's scores in eta and in ln alpha or ln delta), its expectation
# summed over y = 0 .. Y for every row with the negative binomial pmf, Y
# where the upper tail falls below 1e-17 (the information equality, where
# the do-file uses S0's closed forms). Then V, LM, z(_cons), the one-step z
# of each column, each term's joint statistic (S0-7), and the guard's
# statistics, at the baseline with the larger log likelihood (NB2 on a tie,
# or when NB1's ln P(y = 0) falls below -709 in some row).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/97b_r_zi_score.R
#
# Reads   <datadir>/sim_zi_score.dta (script 97a); <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data; and
#         validation/data/sim_count.dta (script 44)
# Writes  <refdir>/r_zi_score.rds, a data frame of rows in the long form of
#         terms_r_lib.R; <refdir> the folder named by RAIDERMETRICS_REF_DIR
#         when it is set, otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 97b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_zi_score.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
datadir <- if (nzchar(Sys.getenv("RAIDERMETRICS_REF_DIR"))) Sys.getenv("RAIDERMETRICS_REF_DIR") else "validation/data"
dsc <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_zi_score.dta"))))
dsc$lnzpos <- log(dsc$zpos)
dct <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_count.dta")))

# NB1, Var(y) = (1 + delta) mu: r = mu/delta, ln f = lgamma(y + r) - lgamma(r)
# - lgamma(y + 1) - r ln(1 + delta) + y ln(delta/(1 + delta)); parameters
# (b, d = ln delta)
nb1_ll <- function(th, X, y, off) {
  k <- ncol(X); dl <- exp(th[k + 1]); mu <- exp(drop(X %*% th[1:k]) + off); r <- mu / dl
  sum(lgamma(y + r) - lgamma(r) - lgamma(y + 1) - r * log1p(dl) + y * (log(dl) - log1p(dl)))
}
nb1_score <- function(th, X, y, off) {
  k <- ncol(X); dl <- exp(th[k + 1]); mu <- exp(drop(X %*% th[1:k]) + off); r <- mu / dl
  a <- digamma(y + r) - digamma(r) - log1p(dl)
  c(colSums(X * (r * a)), sum(-r * a - r * dl / (1 + dl) + y / (1 + dl)))
}
nb1_fit <- function(X, y, off) {
  g <- glm.fit(X, y, family = poisson(), offset = off)
  th <- c(g$coefficients, 0)
  for (it in 1:200) {
    s <- nb1_score(th, X, y, off)
    H <- numDeriv::jacobian(function(t) nb1_score(t, X, y, off), th)
    H <- (H + t(H)) / 2
    step <- solve(-H, s)
    lam <- 1
    l0 <- nb1_ll(th, X, y, off)
    repeat {
      tn <- th + lam * step
      if (is.finite(nb1_ll(tn, X, y, off)) && nb1_ll(tn, X, y, off) >= l0 - 1e-12) break
      lam <- lam / 2
      if (lam < 1e-10) break
    }
    th <- tn
    if (max(abs(nb1_score(th, X, y, off))) < 1e-9) break
  }
  sg <- max(abs(nb1_score(th, X, y, off)))
  list(th = th, ll = nb1_ll(th, X, y, off), converged = sg < 1e-6, sg = sg)
}

# The per-row expectation of v v', v = (s, u_eta, u_theta), over y = 0 .. Y
row_info <- function(mu, th, disp) {
  if (disp == "nb2") {
    al <- exp(th); m <- 1 / al
    Y <- max(qnbinom(1e-17, size = m, mu = mu, lower.tail = FALSE), ceiling(mu)) + 20
    yy <- 0:Y; p <- dnbinom(yy, size = m, mu = mu)
    f0 <- p[1]
    s <- (yy == 0) / f0 - 1
    ue <- (yy - mu) / (1 + al * mu)
    ut <- (log1p(al * mu) - (digamma(yy + m) - digamma(m))) / al + (yy - mu) / (1 + al * mu)
    lf0 <- -m * log1p(al * mu)
  } else {
    dl <- exp(th); r <- mu / dl; pr <- 1 / (1 + dl)
    Y <- max(qnbinom(1e-17, size = r, prob = pr, lower.tail = FALSE), ceiling(mu)) + 20
    yy <- 0:Y; p <- dnbinom(yy, size = r, prob = pr)
    f0 <- p[1]
    a <- digamma(yy + r) - digamma(r) - log1p(dl)
    s <- (yy == 0) / f0 - 1
    ue <- r * a
    ut <- -r * a - r * dl / (1 + dl) + yy / (1 + dl)
    lf0 <- -r * log1p(dl)
  }
  v <- rbind(s, ue, ut)
  list(M = (v * rep(p, each = 3)) %*% t(v), lf0 = lf0, mass = sum(p))
}

# The test at a baseline: X with the constant, Z with the constant first,
# b and th (ln alpha or ln delta)
zs_test <- function(y, X, Z, off, b, th, disp) {
  n <- length(y); mu <- exp(drop(X %*% b) + off)
  Mi <- lapply(mu, row_info, th = th, disp = disp)
  mss <- vapply(Mi, function(x) x$mass, 0)
  if (min(mss) < 1 - 1e-12) stop("the summation over y is incomplete: ", min(mss))
  lf0 <- vapply(Mi, function(x) x$lf0, 0)
  m11 <- vapply(Mi, function(x) x$M[1, 1], 0); m12 <- vapply(Mi, function(x) x$M[1, 2], 0)
  m13 <- vapply(Mi, function(x) x$M[1, 3], 0); m22 <- vapply(Mi, function(x) x$M[2, 2], 0)
  m23 <- vapply(Mi, function(x) x$M[2, 3], 0); m33 <- vapply(Mi, function(x) x$M[3, 3], 0)
  Igg <- crossprod(Z, Z * m11)
  Ign <- cbind(crossprod(Z, X * m12), crossprod(Z, m13))
  Inn <- rbind(cbind(crossprod(X, X * m22), crossprod(X, m23)), cbind(t(crossprod(X, m23)), sum(m33)))
  V <- Igg - Ign %*% solve(Inn, t(Ign)); V <- (V + t(V)) / 2
  s <- (y == 0) * exp(-lf0) - 1
  U <- drop(crossprod(Z, s))
  Vi <- solve(V)
  gt <- drop(Vi %*% U)
  h <- expm1(-lf0) * rowSums((Z %*% solve(Igg)) * Z)
  list(LM = drop(t(U) %*% Vi %*% U), q = length(U), zint = U[1] / sqrt(V[1, 1]), z = gt / sqrt(diag(Vi)), gt = gt, Vi = Vi,
       n0 = sum(y == 0), E0 = sum(exp(lf0)), hmax = max(h), neff = sum(h)^2 / sum(h^2), minlf0 = min(lf0))
}

post <- function(block, t, znames, terms, cols_of, full) {
  tm_put(block, "", "all", "", "stat", t$LM); tm_put(block, "", "all", "", "df", t$q)
  tm_put(block, "", "all", "", "p", pchisq(t$LM, t$q, lower.tail = FALSE))
  tm_put(block, "", "_cons", "", "z", t$zint); tm_put(block, "", "_cons", "", "p", 2 * pnorm(-abs(t$zint)))
  if (!full) return(invisible())
  for (j in seq_along(znames)) { tm_put(block, "", znames[j], "", "z", t$z[j + 1]); tm_put(block, "", znames[j], "", "p", 2 * pnorm(-abs(t$z[j + 1]))) }
  for (tn in terms) {
    idx <- match(cols_of(tn), znames) + 1
    if (length(idx) < 2) next
    g <- t$gt[idx]; W <- drop(t(g) %*% solve(t$Vi[idx, idx], g))
    tm_put(block, "", tn, "", "stat", W); tm_put(block, "", tn, "", "df", length(idx))
    tm_put(block, "", tn, "", "p", pchisq(W, length(idx), lower.tail = FALSE))
  }
  tm_put("zsg", "", "", "", "n0", t$n0); tm_put("zsg", "", "", "", "E0", t$E0)
  tm_put("zsg", "", "", "", "hmax", t$hmax); tm_put("zsg", "", "", "", "neff", t$neff)
}

run <- function(spec_name, d0, y, xterms, expo, zterms) {
  vars <- unique(c(y, tm_vars_of(xterms), expo, if (length(zterms)) tm_vars_of(zterms)))
  d <- d0[complete.cases(d0[, vars]), , drop = FALSE]
  off <- log(d[[expo]])
  sx <- tm_spec(xterms, d)
  X <- tm_X(sx, tm_state(sx, d)); X <- X[, tm_ident(sx, X)$keep, drop = FALSE]
  X <- cbind(X[, setdiff(colnames(X), "_cons"), drop = FALSE], `_cons` = 1)
  if (length(zterms)) {
    sz <- tm_spec(zterms, d)
    Zall <- tm_X(sz, tm_state(sz, d)); idz <- tm_ident(sz, Zall)
    keepz <- setdiff(idz$keep, "_cons")
    Z <- cbind(`_cons` = 1, Zall[, keepz, drop = FALSE])
    znames <- keepz
    cols_of <- function(tn) tm_term_cols(sz, tn, keepz)
  } else {
    Z <- matrix(1, nrow(d), 1, dimnames = list(NULL, "_cons")); znames <- character(0); cols_of <- function(tn) character(0)
  }
  tm_key("nbreg", "zscore", "oim", spec_name)
  yv <- d[[y]]
  f2 <- cnt_fit(X, yv, off, rep(1, nrow(d)), "nb2")
  f1 <- nb1_fit(X, yv, off)
  k <- ncol(X)
  mu1 <- exp(drop(X %*% f1$th[1:k]) + off)
  nb1ok <- f1$converged && min(-(mu1 / exp(f1$th[k + 1])) * log1p(exp(f1$th[k + 1]))) >= -709
  chosen <- if (nb1ok && f1$ll > f2$ll) 2 else 1
  tm_put("fit", "", "", "", "N", nrow(d)); tm_put("fit", "", "", "", "ll_nb2", f2$ll)
  tm_put("fit", "", "", "", "ll_nb1", f1$ll); tm_put("fit", "", "", "", "nb1_ok", as.numeric(nb1ok)); tm_put("fit", "", "", "", "chosen", chosen)
  t2 <- zs_test(yv, X, Z, off, f2$th[1:k], f2$th[k + 1], "nb2")
  post("zs_nb2", t2, znames, zterms, cols_of, FALSE)
  if (chosen == 1) post("zs", t2, znames, zterms, cols_of, TRUE)
  if (nb1ok) {
    t1 <- zs_test(yv, X, Z, off, f1$th[1:k], f1$th[k + 1], "nb1")
    post("zs_nb1", t1, znames, zterms, cols_of, FALSE)
    if (chosen == 2) post("zs", t1, znames, zterms, cols_of, TRUE)
  }
  cat(sprintf("%-7s n %4d, q %d, ll NB2 %.8f, NB1 %.8f (ok %s, sg %.1e), chosen %s, LM %.8f, n0 %d\n", spec_name, nrow(d), ncol(Z),
              f2$ll, f1$ll, nb1ok, f1$sg, c("NB2", "NB1")[chosen], if (chosen == 1) t2$LM else t1$LM, t2$n0))
}

t0 <- Sys.time()
run("readme", dct, "late_payments_zi", c("x1", "x2", "i.f1"), "months_observed", c("x1", "x2", "i.f1", "w"))
run("lp", dct, "late_payments", c("x1", "x2", "i.f1"), "months_observed", c("x1", "x2", "i.f1", "w"))
zc <- c("z1", "z2", "zb", "i.zf")
run("nb2", dsc, "y_nb2", c("x1", "x2", "i.f"), "months", zc)
run("nb1", dsc, "y_nb1", c("x1", "x2", "i.f"), "months", zc)
run("few", dsc, "y_few", c("x1", "x2", "i.f"), "months", zc)
run("none", dsc, "y_nb2", c("x1", "x2", "i.f"), "months", character(0))
run("terms", dsc, "y_nb2", c("x1", "x2", "i.f"), "months", c("z1", "z2", "c.z1#c.z2", "c.z1#c.z1", "i.zf", "i.zf#c.z2", "lnzpos"))
run("miss", dsc, "y_nb2", c("x1", "x2", "i.f"), "months", c("zmiss", "z2"))
run("col", dsc, "y_nb2", c("x1", "x2", "i.f"), "months", c("z1", "zcol", "z2"))
run("deg", dsc, "y_nb2", c("x1", "x2", "i.f"), "months", c("z1", "i.zdeg"))
run("big", dsc, "y_big", c("x1", "x2", "i.f"), "months_big", c("z1", "z2"))
run("zinb", dsc, "y_zinb", c("x1", "x2", "i.f"), "months", zc)
rows <- tm_collect()
validation_lib_check("Script 97b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(rows, target)
cat(sprintf("Wrote %s (%d rows) in %.1f s\n", target, nrow(rows), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
