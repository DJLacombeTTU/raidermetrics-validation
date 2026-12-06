# y13_zi_misspec_sim.R
#
# 1.3.0, phase Y0 (feasibility), Part 3, A4: the misspecification simulation
# (the owner, 2026-11-27). An exploration script: it writes no reference and
# calls no module code. Its own ZIP and ZINB (NB2) likelihoods are below.
#
# Question: when the true zero (inflation) process has a square or a product,
# how far does a main-effects inflation equation (x1 + x2, what the module
# allows today) move what a student reports: the count-equation coefficients,
# the average marginal effects (AMEs) on the expected count (1 - pi) mu and on
# Pr(y = 0), their 95% coverage, and the sign or 5% significance of an AME?
#
# The decision rule, fixed before the run (jamovi_dev\y0_work\misspec\
# decision_rule.md): the delta is material if, in any moderate-strength D1 or
# D2 cell (ZIP or ZINB, n = 2,000 or 500, x1 or x2), the main-effects fit's
# AME on the expected count has relative bias above 0.10 or 95% coverage below
# 0.90; otherwise it is not material. D0 is the noise floor; the strong
# designs and the Pr(y = 0) AMEs are reported but do not decide alone.
#
# Designs. x1, x2 ~ N(0, 1) independent; f1 three equiprobable levels (Low,
# Middle, High), as in sim_count. Count equation, as sim_count's slopes:
#   log mu = 0.7 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High
# Inflation equation (logit of pi, the probability of a structural zero):
#   D0  g0 + s x1 + s x2                (control: main effects are correct)
#   D1  g0 + 0.3 x1 + g2 x1^2           (a square)
#   D2  g0 + 0.3 x1 - 0.3 x2 + g3 x1 x2 (a product)
# The free pair (g0, s), (g0, g2) or (g0, g3) is solved so that the 5th and
# 95th percentiles of pi are 0.10 and 0.50 (moderate; D0 too) or 0.05 and
# 0.80 (strong), on 10^6 draws with a fixed seed (calibrate() below).
# Distributions: ZIP (Poisson count) and ZINB (NB2, alpha = 0.5). n = 2,000
# and 500.
#
# Two fits per replication, the count equation correct in both: the correct
# inflation equation, and the main-effects one (1, x1, x2). Each is BFGS with
# the analytic score from a Poisson start, then Newton steps on the
# numerically differentiated score; converged when max |score| < 1e-5 and the
# Hessian is positive definite. Model-based variance: the inverse Hessian.
# AMEs and their delta-method SEs (Jacobian by central differences); the true
# AME is computed from the true parameters and design on the replication's
# own rows.
#
# Runs its replications with mc_run() (validation/mc_parallel.R; setup NULL,
# so no worker loads the package), in RAIDERMETRICS_MC_WORKERS workers
# (default 8). Replication k of cell c is task (c - 1) * R + k, seed
# 20261127 + task.
#
# Environment:
#   Y13_MODE  "time" (default): check the score against finite differences,
#             then time one replication of the slowest cell (ZINB, n = 2,000,
#             D2 strong) and project the run; "run": the full run
#   Y13_REPS  replications per cell (run mode; default 200)
#   Y13_OUT   output folder (default ..\y0_work\misspec from the repository
#             root)
# Outputs (run mode): calibration.txt, results_raw.csv, summary.csv,
# summary.txt in Y13_OUT. Run from the repository root.

source("validation/mc_parallel.R")

mode <- Sys.getenv("Y13_MODE", "time")
R_per <- as.integer(Sys.getenv("Y13_REPS", "200"))
out_dir <- Sys.getenv("Y13_OUT", file.path("..", "y0_work", "misspec"))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

beta_true <- c(b0 = 0.7, x1 = 0.5, x2 = -0.4, Middle = 0.3, High = 0.6)
alpha_true <- 0.5

# ---- inflation specifications: design and its derivatives in x1 and x2 ----
zspec <- list(
  main = list(Z = function(x1, x2) cbind(1, x1, x2),
              dZ1 = function(x1, x2) cbind(0, 1 + 0 * x1, 0),
              dZ2 = function(x1, x2) cbind(0, 0, 1 + 0 * x1)),
  square = list(Z = function(x1, x2) cbind(1, x1, x1^2),
                dZ1 = function(x1, x2) cbind(0, 1 + 0 * x1, 2 * x1),
                dZ2 = function(x1, x2) cbind(0, 0 * x1, 0)),
  product = list(Z = function(x1, x2) cbind(1, x1, x2, x1 * x2),
                 dZ1 = function(x1, x2) cbind(0, 1 + 0 * x1, 0, x2),
                 dZ2 = function(x1, x2) cbind(0, 0, 1 + 0 * x1, x1))
)

# ---- calibration of the inflation coefficients ----
calibrate <- function(design, lo, hi) {
  set.seed(20261127)
  x1 <- rnorm(1e6); x2 <- rnorm(1e6)
  lin <- function(p) switch(design,
    D0 = p[1] + p[2] * x1 + p[2] * x2,
    D1 = p[1] + 0.3 * x1 + p[2] * x1^2,
    D2 = p[1] + 0.3 * x1 - 0.3 * x2 + p[2] * x1 * x2)
  obj <- function(p) { q <- quantile(plogis(lin(p)), c(0.05, 0.95), names = FALSE); sum((qlogis(q) - qlogis(c(lo, hi)))^2) }
  start <- c(qlogis(sqrt(lo * hi)), 0.3)
  o <- optim(start, obj, method = "Nelder-Mead", control = list(reltol = 1e-14, maxit = 5000))
  q <- quantile(plogis(lin(o$par)), c(0.01, 0.05, 0.5, 0.95, 0.99), names = FALSE)
  list(par = o$par, q = q, meanpi = mean(plogis(lin(o$par))), obj = o$value)
}
gamma_of <- function(design, p) switch(design,
  D0 = c(p[1], p[2], p[2]), D1 = c(p[1], 0.3, p[2]), D2 = c(p[1], 0.3, -0.3, p[2]))
true_spec <- c(D0 = "main", D1 = "square", D2 = "product")

# ---- the ZI likelihood: negative log-likelihood and its score ----
lse <- function(a, b) { m <- pmax(a, b); m + log1p(exp(-abs(a - b))) }
zi_parts <- function(th, y, X, Z, dist) {
  px <- ncol(X); pz <- ncol(Z)
  eta <- drop(X %*% th[seq_len(px)]); mu <- exp(eta)
  zg <- drop(Z %*% th[px + seq_len(pz)])
  lpi <- plogis(zg, log.p = TRUE); l1pi <- plogis(-zg, log.p = TRUE)
  if (dist == "zip") {
    al <- 0; m <- Inf
    logf0 <- -mu
    lpos <- dpois(y, mu, log = TRUE)
  } else {
    al <- exp(th[px + pz + 1]); m <- 1 / al
    l1am <- log1p(al * mu)
    logf0 <- -m * l1am
    lpos <- lgamma(y + m) - lgamma(m) - lgamma(y + 1) - m * l1am + y * (log(al * mu) - l1am)
  }
  ll0 <- lse(lpi, l1pi + logf0)
  list(px = px, pz = pz, mu = mu, al = al, m = m, lpi = lpi, l1pi = l1pi, logf0 = logf0, lpos = lpos, ll0 = ll0, y0 = y == 0)
}
zi_nll <- function(th, y, X, Z, dist) {
  p <- zi_parts(th, y, X, Z, dist)
  -sum(ifelse(p$y0, p$ll0, p$l1pi + p$lpos))
}
zi_score <- function(th, y, X, Z, dist) {
  p <- zi_parts(th, y, X, Z, dist)
  mu <- p$mu; s0 <- exp(p$l1pi + p$logf0 - p$ll0)            # share of a zero that is not structural
  dz0 <- exp(p$lpi + p$l1pi + log(-expm1(p$logf0)) - p$ll0)  # pi (1 - pi) (1 - f0) / L0
  if (dist == "zip") {
    dlf_eta <- -mu; dpos_eta <- y - mu
  } else {
    al <- p$al; m <- p$m; d1 <- 1 + al * mu
    dlf_eta <- -mu / d1; dpos_eta <- (y - mu) / d1
    dlf_a <- -m * (-log1p(al * mu) + al * mu / d1)
    dpos_a <- -m * (digamma(y + m) - digamma(m) - log1p(al * mu) + al * (mu - y) / d1)
  }
  d_eta <- ifelse(p$y0, s0 * dlf_eta, dpos_eta)
  d_zg <- ifelse(p$y0, dz0, -exp(p$lpi))
  g <- c(crossprod(X, d_eta), crossprod(Z, d_zg))
  if (dist == "zinb") g <- c(g, sum(ifelse(p$y0, s0 * dlf_a, dpos_a)))
  -g
}

zi_fit <- function(y, X, Z, dist) {
  px <- ncol(X); pz <- ncol(Z)
  b0 <- suppressWarnings(glm.fit(X, y, family = poisson())$coefficients)
  p0 <- mean(exp(-exp(drop(X %*% b0))))
  e0 <- min(max((mean(y == 0) - p0) / (1 - p0), 0.02), 0.9)
  th <- c(b0, qlogis(e0), rep(0, pz - 1), if (dist == "zinb") 0)
  o <- optim(th, zi_nll, zi_score, y = y, X = X, Z = Z, dist = dist, method = "BFGS",
             control = list(maxit = 2000, reltol = 1e-14))
  th <- o$par
  H <- NULL
  for (it in 1:20) {
    g <- zi_score(th, y, X, Z, dist)
    H <- optimHess(th, zi_nll, zi_score, y = y, X = X, Z = Z, dist = dist)
    if (max(abs(g)) < 1e-9) break
    st <- tryCatch(solve(H, g), error = function(e) NULL)
    if (is.null(st)) break
    f <- zi_nll(th, y, X, Z, dist)
    fnew <- function(l) { v <- zi_nll(th - l * st, y, X, Z, dist); if (is.finite(v)) v else Inf }
    lam <- 1
    while (lam > 1e-4 && fnew(lam) > f + 1e-10) lam <- lam / 2
    if (fnew(lam) > f + 1e-10) break
    th <- th - lam * st
  }
  g <- zi_score(th, y, X, Z, dist)
  ev <- tryCatch(eigen(H, symmetric = TRUE, only.values = TRUE)$values, error = function(e) -1)
  ok <- all(is.finite(th)) && max(abs(g)) < 1e-5 && all(ev > 0)
  V <- if (ok) solve(H) else matrix(NA_real_, length(th), length(th))
  list(th = th, V = V, ok = ok, maxg = max(abs(g)))
}

# AMEs of x1 and x2 on E = (1 - pi) mu and on P0 = Pr(y = 0)
zi_ame <- function(th, x1, x2, X, zs, dist) {
  px <- ncol(X); Z <- zs$Z(x1, x2); pz <- ncol(Z)
  b <- th[seq_len(px)]; g <- th[px + seq_len(pz)]
  mu <- exp(drop(X %*% b)); pi <- plogis(drop(Z %*% g))
  dz1 <- drop(zs$dZ1(x1, x2) %*% g); dz2 <- drop(zs$dZ2(x1, x2) %*% g)
  if (dist == "zip") { f0 <- exp(-mu); dlf <- -mu } else {
    al <- exp(th[px + pz + 1]); f0 <- (1 + al * mu)^(-1 / al); dlf <- -mu / (1 + al * mu) }
  c(E_x1 = mean((1 - pi) * mu * b[2] - pi * (1 - pi) * mu * dz1),
    E_x2 = mean((1 - pi) * mu * b[3] - pi * (1 - pi) * mu * dz2),
    P0_x1 = mean(pi * (1 - pi) * (1 - f0) * dz1 + (1 - pi) * f0 * dlf * b[2]),
    P0_x2 = mean(pi * (1 - pi) * (1 - f0) * dz2 + (1 - pi) * f0 * dlf * b[3]))
}
zi_ame_se <- function(th, V, x1, x2, X, zs, dist) {
  J <- sapply(seq_along(th), function(j) {
    h <- 1e-6 * max(1, abs(th[j])); e <- replace(numeric(length(th)), j, h)
    (zi_ame(th + e, x1, x2, X, zs, dist) - zi_ame(th - e, x1, x2, X, zs, dist)) / (2 * h)
  })
  sqrt(pmax(diag(J %*% V %*% t(J)), 0))
}

# ---- one replication of one cell ----
draw <- function(cell) {
  n <- cell$n
  x1 <- rnorm(n); x2 <- rnorm(n); f <- sample.int(3, n, replace = TRUE)
  X <- cbind(1, x1, x2, as.numeric(f == 2), as.numeric(f == 3))
  mu <- exp(drop(X %*% beta_true))
  zs <- zspec[[true_spec[[cell$design]]]]
  pi <- plogis(drop(zs$Z(x1, x2) %*% cell$gamma))
  ycount <- if (cell$dist == "zip") rpois(n, mu) else rnbinom(n, size = 1 / alpha_true, mu = mu)
  y <- ifelse(runif(n) < pi, 0L, ycount)
  list(y = y, x1 = x1, x2 = x2, X = X)
}
one_rep <- function(task) {
  ci <- (task - 1) %/% R_per + 1; k <- (task - 1) %% R_per + 1
  cell <- cells[[ci]]
  d <- draw(cell)
  ts <- zspec[[true_spec[[cell$design]]]]
  th_true <- c(beta_true, cell$gamma, if (cell$dist == "zinb") log(alpha_true))
  truth <- zi_ame(th_true, d$x1, d$x2, d$X, ts, cell$dist)
  rows <- lapply(c("correct", "main"), function(fit) {
    zs <- if (fit == "correct") ts else zspec$main
    Z <- zs$Z(d$x1, d$x2)
    f <- tryCatch(zi_fit(d$y, d$X, Z, cell$dist), error = function(e) list(ok = FALSE, th = rep(NA_real_, 5 + ncol(Z) + (cell$dist == "zinb")), maxg = NA_real_))
    ame <- if (f$ok) zi_ame(f$th, d$x1, d$x2, d$X, zs, cell$dist) else rep(NA_real_, 4)
    se <- if (f$ok) zi_ame_se(f$th, f$V, d$x1, d$x2, d$X, zs, cell$dist) else rep(NA_real_, 4)
    data.frame(cell = ci, design = cell$design, strength = cell$strength, dist = cell$dist, n = cell$n,
               rep = k, fit = fit, ok = f$ok, maxg = f$maxg, zeros = mean(d$y == 0),
               b0 = f$th[1], b_x1 = f$th[2], b_x2 = f$th[3], b_Middle = f$th[4], b_High = f$th[5],
               ame_E_x1 = ame[1], ame_E_x2 = ame[2], ame_P0_x1 = ame[3], ame_P0_x2 = ame[4],
               se_E_x1 = se[1], se_E_x2 = se[2], se_P0_x1 = se[3], se_P0_x2 = se[4],
               true_E_x1 = truth[[1]], true_E_x2 = truth[[2]], true_P0_x1 = truth[[3]], true_P0_x2 = truth[[4]])
  })
  list(results = do.call(rbind, rows))
}

# ---- the cells ----
t_cal <- system.time({
  cal <- list(D0_moderate = calibrate("D0", 0.10, 0.50),
              D1_moderate = calibrate("D1", 0.10, 0.50), D1_strong = calibrate("D1", 0.05, 0.80),
              D2_moderate = calibrate("D2", 0.10, 0.50), D2_strong = calibrate("D2", 0.05, 0.80))
})[["elapsed"]]
cal_lines <- c(sprintf("calibration (%.1f s; 10^6 draws, seed 20261127): pi's 1st, 5th, 50th, 95th and 99th percentiles, and its mean", t_cal),
  vapply(names(cal), function(k) {
    d <- sub("_.*", "", k); g <- gamma_of(d, cal[[k]]$par)
    sprintf("%-12s gamma = (%s); pi quantiles %s; mean pi %.3f; objective %.1e", k,
            paste(sprintf("%.4f", g), collapse = ", "), paste(sprintf("%.3f", cal[[k]]$q), collapse = " "), cal[[k]]$meanpi, cal[[k]]$obj)
  }, ""))
cat(cal_lines, sep = "\n")
cells <- list()
for (k in names(cal)) for (dist in c("zip", "zinb")) for (n in c(2000L, 500L)) {
  d <- sub("_.*", "", k)
  cells[[length(cells) + 1]] <- list(design = d, strength = sub(".*_", "", k), dist = dist, n = n, gamma = gamma_of(d, cal[[k]]$par))
}
cat(length(cells), "cells\n")

if (mode == "time") {
  # score check against central differences, on one draw of the slowest cell
  set.seed(1)
  ci <- which(vapply(cells, function(c) c$design == "D2" && c$strength == "strong" && c$dist == "zinb" && c$n == 2000L, TRUE))
  d <- draw(cells[[ci]])
  for (dist in c("zip", "zinb")) for (sp in names(zspec)) {
    Z <- zspec[[sp]]$Z(d$x1, d$x2)
    th <- c(beta_true, rnorm(ncol(Z), 0, 0.3), if (dist == "zinb") log(0.7))
    num <- sapply(seq_along(th), function(j) { h <- 1e-6; e <- replace(numeric(length(th)), j, h)
      (zi_nll(th + e, d$y, d$X, Z, dist) - zi_nll(th - e, d$y, d$X, Z, dist)) / (2 * h) })
    cat(sprintf("score check %s %-7s max |analytic - numeric| = %.2e (max |score| %.1f)\n", dist, sp,
                max(abs(zi_score(th, d$y, d$X, Z, dist) - num)), max(abs(num))))
  }
  R_per <- 1L
  tasks <- (ci - 1) * R_per + 1
  tt <- system.time(res <- one_rep(tasks))[["elapsed"]]
  print(res$results[, c("fit", "ok", "maxg", "b_x1", "ame_E_x1", "se_E_x1", "true_E_x1")])
  tt2 <- system.time(for (i in 1:3) one_rep(tasks))[["elapsed"]] / 3
  cat(sprintf("one replication of the slowest cell (ZINB, n = 2000, D2 strong, both fits): %.2f s, then %.2f s on average of 3\n", tt, tt2))
  w <- mc_workers()
  for (R in c(200L, 300L, 400L, 500L))
    cat(sprintf("projection, %d per cell: %d tasks, at most %.1f min with %d workers (every task as slow as the slowest)\n",
                R, R * length(cells), R * length(cells) * tt2 / w / 60, w))
} else {
  t0 <- Sys.time()
  res <- mc_run(seq_len(R_per * length(cells)), one_rep, seed = function(r) 20261127 + r,
                setup = NULL, export = c("R_per", "cells", "zspec", "true_spec", "beta_true", "alpha_true", "draw",
                                         "zi_parts", "zi_nll", "zi_score", "zi_fit", "zi_ame", "zi_ame_se", "lse", "one_rep"),
                script = "y13_zi_misspec_sim.R")
  raw <- res$results
  writeLines(cal_lines, file.path(out_dir, "calibration.txt"))
  write.csv(raw, file.path(out_dir, "results_raw.csv"), row.names = FALSE)
  elapsed <- as.numeric(difftime(Sys.time(), t0, units = "mins"))

  # ---- summary ----
  key <- c("design", "strength", "dist", "n")
  summ <- list()
  for (ci in seq_along(cells)) {
    a <- raw[raw$cell == ci, ]
    cr <- a[a$fit == "correct", ]; mn <- a[a$fit == "main", ]
    both <- cr$ok & mn$ok[match(cr$rep, mn$rep)]
    for (fit in c("correct", "main")) {
      s <- a[a$fit == fit & a$ok, ]
      row <- data.frame(cells[[ci]][key], fit = fit, reps = sum(a$fit == fit), converged = nrow(s), zeros = mean(a$zeros[a$fit == fit]))
      for (b in names(beta_true)) {
        est <- s[[if (b == "b0") "b0" else paste0("b_", b)]]
        row[[paste0("bias_", b)]] <- mean(est) - beta_true[[b]]
        row[[paste0("rmse_", b)]] <- sqrt(mean((est - beta_true[[b]])^2))
      }
      for (q in c("E_x1", "E_x2", "P0_x1", "P0_x2")) {
        est <- s[[paste0("ame_", q)]]; se <- s[[paste0("se_", q)]]; tr <- s[[paste0("true_", q)]]
        row[[paste0("true_", q)]] <- mean(tr)
        row[[paste0("bias_", q)]] <- mean(est - tr)
        row[[paste0("relbias_", q)]] <- abs(mean(est - tr)) / abs(mean(tr))
        row[[paste0("cover_", q)]] <- mean(abs(est - tr) <= qnorm(0.975) * se)
      }
      if (fit == "main") {
        p <- merge(cr[, c("rep", "ok", grep("^(ame|se)_", names(cr), value = TRUE))],
                   mn[, c("rep", "ok", grep("^(ame|se)_", names(mn), value = TRUE))], by = "rep", suffixes = c(".c", ".m"))
        p <- p[p$ok.c & p$ok.m, ]
        for (q in c("E_x1", "E_x2", "P0_x1", "P0_x2")) {
          ec <- p[[paste0("ame_", q, ".c")]]; em <- p[[paste0("ame_", q, ".m")]]
          zc <- abs(ec / p[[paste0("se_", q, ".c")]]) > qnorm(0.975); zm <- abs(em / p[[paste0("se_", q, ".m")]]) > qnorm(0.975)
          row[[paste0("signchg_", q)]] <- mean(sign(ec) != sign(em))
          row[[paste0("sigchg_", q)]] <- mean(zc != zm)
        }
      }
      summ[[length(summ) + 1]] <- row
    }
  }
  allnames <- unique(unlist(lapply(summ, names)))
  summ <- do.call(rbind, lapply(summ, function(r) { for (m in setdiff(allnames, names(r))) r[[m]] <- NA_real_; r[allnames] }))
  write.csv(summ, file.path(out_dir, "summary.csv"), row.names = FALSE)

  # ---- the decision rule ----
  dec <- summ[summ$fit == "main" & summ$design %in% c("D1", "D2") & summ$strength == "moderate", ]
  breach <- with(dec, relbias_E_x1 > 0.10 | relbias_E_x2 > 0.10 | cover_E_x1 < 0.90 | cover_E_x2 < 0.90)
  floor_rows <- summ[summ$design == "D0", ]
  floor_breach <- with(floor_rows, relbias_E_x1 > 0.10 | relbias_E_x2 > 0.10 | cover_E_x1 < 0.90 | cover_E_x2 < 0.90)
  fmt <- function(d, cols) { d[cols] <- lapply(d[cols], function(v) sprintf("%.3f", v)); d }
  show <- c("design", "strength", "dist", "n", "fit", "converged", "zeros",
            "true_E_x1", "relbias_E_x1", "cover_E_x1", "true_E_x2", "relbias_E_x2", "cover_E_x2")
  sink(file.path(out_dir, "summary.txt"))
  cat(sprintf("y13_zi_misspec_sim.R: %d cells x %d replications x 2 fits, %.1f min with %d workers\n\n", length(cells), R_per, elapsed, mc_workers()))
  cat(cal_lines, sep = "\n"); cat("\n")
  print(fmt(summ[, show], show[6:13]), row.names = FALSE)
  cat("\nnoise floor (D0) breaches:", sum(floor_breach, na.rm = TRUE), "of", nrow(floor_rows), "rows\n")
  cat("decision cells (moderate D1, D2, main-effects fit) breaching the rule:", sum(breach, na.rm = TRUE), "of", nrow(dec), "\n")
  cat("VERDICT:", if (any(floor_breach, na.rm = TRUE)) "the noise floor breaks a threshold; the rule cannot be applied" else if (any(breach, na.rm = TRUE)) "MATERIAL" else "NOT MATERIAL", "\n")
  sink()
  cat(readLines(file.path(out_dir, "summary.txt")), sep = "\n")
}
