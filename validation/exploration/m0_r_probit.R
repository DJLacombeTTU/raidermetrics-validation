# m0_r_probit.R (scratch, M0 part 3): a base-R reference for the multinomial probit
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
# with independent standard normal errors (Stata's mprobit, default normalization),
# against Stata's mprobit at each intpoints(); Gauss-Hermite rules against
# stats::integrate(); timing and the Monte Carlo projection.
# Run from the repository root.
.libPaths(c(normalizePath("../tools/r_validation_lib", winslash = "/"), .libPaths()))
suppressPackageStartupMessages(library(haven))
options(width = 200)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

d <- as.data.frame(read_dta("validation/output/28_sim_multinomial.dta"))
labs <- c("Car", "Bus", "Train", "Walk")
st <- as.data.frame(read_dta("validation/output/28_stata_multinomial_results.dta"))
sv <- function(case, q, term = "") {
  r <- st[st$case == case & st$quantity == q & st$term == term, "value"]
  if (length(r) != 1) stop("no unique Stata value: ", case, " ", q, " ", term)
  r
}
X <- unname(cbind(1, as.numeric(d$x1), as.numeric(d$x2), as.numeric(d$f1 == 2), as.numeric(d$f1 == 3)))
yp <- as.integer(unclass(d$y4)); attributes(yp) <- NULL
n <- nrow(X); kp <- ncol(X); J <- 4; base <- 1; eqs <- 2:4
snames <- as.vector(t(outer(labs[-1], c("_cons", "x1", "x2", "2.f1", "3.f1"), paste, sep = ":")))
theta_of <- function(case) sapply(snames, function(t) sv(case, "b", t))
B_of <- function(th) cbind(0, matrix(th, kp))       # kp x J, base column zero

# ---- the integrand and its derivative integrands, for one row and its own outcome j:
# P = int phi(z) prod_m Phi(z + D_m) dz, D_m = eta_j - eta_m (m != j)
# rel.tol 1e-12; a derivative integrand can change sign, so its integral gets an
# absolute floor scaled to the row's probability (the derivatives enter as g/P, h/P)
int1 <- function(f, scale = 1) {
  for (at in c(0, 1e-16, 1e-15, 1e-14, 1e-13) * scale) {
    r <- tryCatch(integrate(f, -Inf, Inf, rel.tol = 1e-12, abs.tol = at, subdivisions = 2000L)$value, error = function(e) NULL)
    if (!is.null(r)) return(r)
  }
  stop("integrate() failed at every tolerance")
}
prob_int <- function(D) int1(function(z) { r <- dnorm(z); for (dm in D) r <- r * pnorm(z + dm); r })
# all derivative integrals for one row: P, g (J-1), H (J-1 x J-1) in D
derivs_int <- function(D) {
  m <- length(D)
  P <- prob_int(D)
  g <- numeric(m); H <- matrix(0, m, m)
  for (a in 1:m) {
    g[a] <- int1(function(z) { r <- dnorm(z) * dnorm(z + D[a]); for (l in setdiff(1:m, a)) r <- r * pnorm(z + D[l]); r }, P)
    H[a, a] <- int1(function(z) { r <- -dnorm(z) * (z + D[a]) * dnorm(z + D[a]); for (l in setdiff(1:m, a)) r <- r * pnorm(z + D[l]); r }, P)
    if (a < m) for (b in (a + 1):m) {
      H[a, b] <- H[b, a] <- int1(function(z) { r <- dnorm(z) * dnorm(z + D[a]) * dnorm(z + D[b]); for (l in setdiff(1:m, c(a, b))) r <- r * pnorm(z + D[l]); r }, P)
    }
  }
  list(P = P, g = g, H = H)
}
# The same by a fixed rule: nodes z, weights wz (for int over the real line of
# phi(z) * h(z) dz written as sum wz * phi(z) * h(z)), vectorized over rows
derivs_rule <- function(Dm, z, wz, need = c("P", "g", "H")) {
  # Dm: n x m matrix of differences; returns P (n), g (n x m), H (n x m x m)
  n <- nrow(Dm); m <- ncol(Dm); K <- length(z)
  Z <- matrix(z, n, K, byrow = TRUE)
  Fm <- lapply(1:m, function(a) pnorm(Z + Dm[, a]))
  fm <- lapply(1:m, function(a) dnorm(Z + Dm[, a]))
  W <- matrix(wz * dnorm(z), n, K, byrow = TRUE)
  prodF <- Reduce(`*`, Fm)
  P <- rowSums(W * prodF)
  out <- list(P = P)
  if ("g" %in% need || "H" %in% need) {
    others <- function(ex) { r <- W; for (l in setdiff(1:m, ex)) r <- r * Fm[[l]]; r }
    g <- sapply(1:m, function(a) rowSums(others(a) * fm[[a]]))
    out$g <- matrix(g, n, m)
  }
  if ("H" %in% need) {
    H <- array(0, c(n, m, m))
    for (a in 1:m) {
      H[, a, a] <- rowSums(others(a) * (-(Z + Dm[, a])) * fm[[a]])
      if (a < m) for (b in (a + 1):m) H[, a, b] <- H[, b, a] <- rowSums(others(c(a, b)) * fm[[a]] * fm[[b]])
    }
    out$H <- H
  }
  out
}
# Gauss-Hermite (weight exp(-x^2)) by Golub-Welsch, mapped to phi: z = sqrt(2) x,
# int phi(z) h(z) dz = sum w_k / sqrt(pi) h(sqrt(2) x_k), i.e. wz = w / sqrt(pi) / phi(z)
gh_rule <- function(K) {
  i <- seq_len(K - 1); Jm <- matrix(0, K, K); Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- sqrt(i / 2)
  e <- eigen(Jm, symmetric = TRUE); x <- e$values; w <- sqrt(pi) * e$vectors[1, ]^2
  z <- sqrt(2) * x; list(z = z, wz = w / sqrt(pi) / dnorm(z))
}
# Composite Gauss-Legendre on [lo, hi] in panels of width 1, 20 nodes each
gl_nodes <- function(K) {
  i <- seq_len(K - 1); b <- i / sqrt(4 * i^2 - 1); Jm <- matrix(0, K, K); Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- b
  e <- eigen(Jm, symmetric = TRUE); list(t = e$values, w = 2 * e$vectors[1, ]^2)
}
gl_rule <- function(lo, hi, K = 20) {
  g <- gl_nodes(K); edges <- seq(lo, hi, by = 1)
  z <- unlist(lapply(edges[-length(edges)], function(a) a + (g$t + 1) / 2))
  w <- rep(g$w / 2, length(edges) - 1)
  list(z = z, wz = w)
}

# Row-wise differences for the own outcome: Dm[i, ] = eta_{y_i} - eta_m, m != y_i
diffs_own <- function(B, X, yp) {
  E <- X %*% B
  t(sapply(seq_len(nrow(E)), function(i) E[i, yp[i]] - E[i, -yp[i]]))
}
# Chain rule: for row i with own outcome j, d D_m / d theta (theta = non-base
# columns of B stacked): x (e_j - e_m) restricted to eqs
dD_dtheta <- function(x, j) {
  others <- setdiff(1:J, j)
  M <- matrix(0, length(others), kp * length(eqs))
  for (r in seq_along(others)) {
    for (q in seq_along(eqs)) {
      coefq <- (eqs[q] == j) - (eqs[q] == others[r])
      if (coefq != 0) M[r, (q - 1) * kp + 1:kp] <- coefq * x
    }
  }
  M
}
fit_parts <- function(th, method = c("rule", "integrate"), rule = NULL, w = rep(1, n)) {
  method <- match.arg(method)
  B <- B_of(th); Dm <- diffs_own(B, X, yp)
  if (method == "rule") {
    r <- derivs_rule(Dm, rule$z, rule$wz)
    P <- r$P; G <- r$g; Ha <- r$H
  } else {
    P <- numeric(n); G <- matrix(0, n, J - 1); Ha <- array(0, c(n, J - 1, J - 1))
    for (i in 1:n) { r <- derivs_int(Dm[i, ]); P[i] <- r$P; G[i, ] <- r$g; Ha[i, , ] <- r$H }
  }
  S <- matrix(0, n, length(th)); H <- matrix(0, length(th), length(th))
  for (i in 1:n) {
    M <- dD_dtheta(X[i, ], yp[i])
    s <- G[i, ] / P[i]
    Hl <- Ha[i, , ] / P[i] - tcrossprod(s)
    S[i, ] <- w[i] * drop(crossprod(M, s))
    H <- H - w[i] * crossprod(M, Hl %*% M)
  }
  list(ll = sum(w * log(P)), S = S, g = colSums(S), H = H, P = P)
}

# ---- Stata's mprobit at each point count
cat("==== Stata's mprobit by intpoints()\n")
pts <- c(15, 30, 60, 100, 150, 200, 300, 500)
pts <- pts[sapply(pts, function(p) any(st$case == paste0("k_p", p) & st$quantity == "b"))]
th_st <- lapply(pts, function(p) sapply(snames, function(t) sv(paste0("k_p", p), "b", t)))
names(th_st) <- pts
t0 <- Sys.time()
ll_int_at <- sapply(th_st, function(th) { Dm <- diffs_own(B_of(th), X, yp); sum(log(apply(Dm, 1, prob_int))) })
t_ll <- as.numeric(Sys.time() - t0, units = "secs") / length(pts)
for (k in seq_along(pts)) cat(sprintf("  intpoints(%3d): Stata ll %.15f; integrate() at Stata's b %.15f; reldif %.3g\n", pts[k],
                                      sv(paste0("k_p", pts[k]), "ll"), ll_int_at[k], abs(sv(paste0("k_p", pts[k]), "ll") / ll_int_at[k] - 1)))
cat(sprintf("  time of one integrate() log likelihood (%d integrals): %.1f s\n", n, t_ll))

# ---- the reference: Newton polish with integrate() derivatives, from Stata's highest point count
cat("\n==== the integrate() reference: Newton polish\n")
th <- th_st[[length(th_st)]]
for (it in 1:6) {
  t0 <- Sys.time()
  fp <- fit_parts(th, "integrate")
  tit <- as.numeric(Sys.time() - t0, units = "secs")
  step <- solve(fp$H, fp$g)
  dec <- sum(fp$g * step)
  cat(sprintf("  iteration %d: ll %.15f, max |g| %.3g, g'H^-1 g %.3g, %.1f s\n", it, fp$ll, max(abs(fp$g)), dec, tit))
  if (dec < 1e-24) break
  th <- th + step
}
th_ref <- th; fp_ref <- fp; V_ref <- solve(fp_ref$H); se_ref <- sqrt(diag(V_ref))
names(th_ref) <- snames
for (k in seq_along(pts)) {
  cs <- paste0("k_p", pts[k])
  se_st <- sapply(snames, function(t) sv(cs, "se", t))
  cat(sprintf("  intpoints(%3d) against the reference: b %.3g, se %.3g, ll %.3g\n", pts[k], rel(th_st[[k]], th_ref), rel(se_st, se_ref),
              abs(sv(cs, "ll") / fp_ref$ll - 1)))
}
se_def <- sapply(snames, function(t) sv("j_default", "se", t)); b_def <- sapply(snames, function(t) sv("j_default", "b", t))
cat(sprintf("  mprobit at its defaults (15 points, default tolerances) against the reference: b %.3g, se %.3g\n", rel(b_def, th_ref), rel(se_def, se_ref)))
# robust and clustered, from the reference's scores
Vr <- V_ref %*% crossprod(fp_ref$S) %*% V_ref * n / (n - 1)
Sg <- rowsum(fp_ref$S, d$cluster_id); G <- nrow(Sg); Vc <- V_ref %*% crossprod(Sg) %*% V_ref * G / (G - 1)
for (cs in c("j_robust", "j_cluster")) {
  se_st <- sapply(snames, function(t) sv(cs, "se", t))
  cat(sprintf("  %s (15 points): se against the reference's %s: %.3g\n", cs, if (cs == "j_robust") "n/(n-1) sandwich" else "G/(G-1) sandwich",
              rel(se_st, sqrt(diag(if (cs == "j_robust") Vr else Vc)))))
}

# ---- Gauss-Hermite orders against integrate(), at the reference estimate
cat("\n==== Gauss-Hermite rules against integrate(), every row and outcome, at the reference estimate\n")
E <- X %*% B_of(th_ref)
Dall <- lapply(1:J, function(j) E[, j] - E[, -j, drop = FALSE])
t0 <- Sys.time()
Pint <- sapply(1:J, function(j) apply(Dall[[j]], 1, prob_int))
cat(sprintf("  integrate(): %d integrals, %.1f s; probabilities sum to 1 within %.3g\n", n * J, as.numeric(Sys.time() - t0, units = "secs"), max(abs(rowSums(Pint) - 1))))
lli <- sum(log(Pint[cbind(1:n, yp)]))
for (K in c(10, 15, 20, 30, 40, 60, 80, 100, 150, 200)) {
  r <- gh_rule(K)
  Pk <- sapply(1:J, function(j) derivs_rule(Dall[[j]], r$z, r$wz, need = "P")$P)
  llk <- sum(log(Pk[cbind(1:n, yp)]))
  cat(sprintf("  Gauss-Hermite %3d: ll rel. error %.3g; max |P - P_int| %.3g; max rel. error of P %.3g; min P %.3g\n", K,
              abs(llk / lli - 1), max(abs(Pk - Pint)), max(abs(Pk / Pint - 1)), min(Pint)))
}
for (spec in list(c(-12, 12), c(-14, 14))) {
  r <- gl_rule(spec[1], spec[2])
  t0 <- Sys.time()
  Pk <- sapply(1:J, function(j) derivs_rule(Dall[[j]], r$z, r$wz, need = "P")$P)
  tg <- as.numeric(Sys.time() - t0, units = "secs")
  llk <- sum(log(Pk[cbind(1:n, yp)]))
  cat(sprintf("  composite Gauss-Legendre on [%g, %g], %d nodes: ll rel. error %.3g; max |P - P_int| %.3g; max rel. error of P %.3g; %.2f s\n",
              spec[1], spec[2], length(r$z), abs(llk / lli - 1), max(abs(Pk - Pint)), max(abs(Pk / Pint - 1)), tg))
}
# The derivative integrals by the fixed rules, against integrate (gradient and Hessian at the reference)
for (lab in c("GH 60", "GH 100", "GL [-14, 14]")) {
  r <- switch(lab, "GH 60" = gh_rule(60), "GH 100" = gh_rule(100), "GL [-14, 14]" = gl_rule(-14, 14))
  t0 <- Sys.time(); fr <- fit_parts(th_ref, "rule", r); tf <- as.numeric(Sys.time() - t0, units = "secs")
  cat(sprintf("  %s: score sum against integrate's %.3g (max |g| %.3g); Hessian %.3g; ll %.3g; one score-and-Hessian evaluation %.2f s\n", lab,
              rel(fr$g, fp_ref$g + 1e-300) , max(abs(fr$g)), rel(fr$H, fp_ref$H), abs(fr$ll / fp_ref$ll - 1), tf))
}
# ---- the null model: intercepts only; the closed form sum n_j ln(n_j / n)
nj <- tabulate(yp, J)
nll0 <- function(a) { eta <- c(0, a); -sum(nj * log(sapply(1:J, function(j) prob_int(eta[j] - eta[-j])))) }
o0 <- optim(c(0, 0, 0), nll0, method = "BFGS", control = list(reltol = 1e-16, maxit = 1000))
cat(sprintf("\nnull probit (intercepts only): ll %.12f against the closed form %.12f: reldif %.3g; intercepts %s\n", -o0$value,
            sum(nj * log(nj / n)), abs(-o0$value / sum(nj * log(nj / n)) - 1), paste(signif(o0$par, 8), collapse = " ")))

# ---- mlogit::mlogit(probit = TRUE) with case-specific variables only
cat("\n==== mlogit(probit = TRUE), case-specific variables only\n")
.libPaths(c(normalizePath("../m0_work/rlib", winslash = "/"), .libPaths()))
suppressPackageStartupMessages(library(mlogit))
cat("mlogit", as.character(packageVersion("mlogit")), "dfidx", as.character(packageVersion("dfidx")), "\n")
dw <- data.frame(choice = factor(labs[yp], levels = labs), x1 = d$x1, x2 = d$x2, f = factor(d$f1))
t0 <- Sys.time()
r <- tryCatch({
  setTimeLimit(elapsed = 900)
  dl <- dfidx(dw, choice = "choice", shape = "wide")
  fm <- mlogit(choice ~ 0 | x1 + x2 + f, data = dl, probit = TRUE)
  setTimeLimit()
  fm
}, error = function(e) { setTimeLimit(); paste("error:", conditionMessage(e)) })
cat("time", format(Sys.time() - t0), "\n")
if (is.character(r)) cat(r, "\n") else {
  print(summary(r)$CoefTable[, 1:2])
  cat("log likelihood", as.numeric(logLik(r)), "against the reference", fp_ref$ll, "\n")
}

save(th_ref, se_ref, V_ref, fp_ref, file = "../m0_work/m0_r_probit.RData")
cat("\ndone\n")
