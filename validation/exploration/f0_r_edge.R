# f0_r_edge.R (exploration, F0 parts 3 and 4)
#
# Exploration code, kept for the record of FRACTIONAL_SPEC.md, Phase F0: written
# in jamovi_dev\f0_work on 2026-11-01 and added to the repository on 2026-11-02
# unchanged but for its paths. Packages: haven 2.5.5, sandwich 3.1-3 and
# lpSolve 5.6.23, all from the validation library since F2 added lpSolve to
# it; at F0 lpSolve 5.6.23 loaded from the scratch library ../f0_work/rlib,
# whose path the script still adds after the validation library (its
# packages and how it was built: f0_r_part3.R's header).
#
# The part 2 (h) cases in R: glm(quasibinomial) at its defaults and at
# epsilon = 1e-14 (warnings, convergence, coefficient and SE sizes), and a
# scratch prototype of the proposed separation rule (not package code):
#   the theory's exact classification, by linear programming: the MLE fails
#     to exist iff some d != 0 has X_I d = 0, X_0 d <= 0 and X_1 d >= 0
#     (I, 0, 1: the interior rows and the rows at 0 and at 1);
#   R0 the rank of the interior rows' design (full rank: the MLE exists);
#   R1 a factor level with no interior row, all of whose rows are at 0 (or
#      all at 1): omitted with its rows, repeated until none is left;
#   R2 a covariate whose interior rows all take one value c0 (or that has no
#      interior row) and that splits the rows at 0 from those at 1 around c0;
#   R3 after Newton-Raphson (prototype, 300 iterations), C1 with C2a, C2b or
#      C2c, as binreg and mnreg.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/f0_r_edge.R
# Reads   validation/output/36_sim_fractional.dta,
#         validation/output/36_stata_fractional_edge.dta (when present)
# Writes  edge_r.csv and edge_compare.csv in a temporary folder (their paths
#         are printed)

source("validation/r_validation_lib.R")
validation_lib_use("F0 edge", c("haven", "sandwich"))
.libPaths(c(.libPaths()[1], normalizePath("../f0_work/rlib", winslash = "/"), .libPaths()[-1]))
suppressPackageStartupMessages({
  library(sandwich)
  library(lpSolve)
})
out_dir <- tempdir()
d0 <- as.data.frame(haven::zap_labels(haven::read_dta("validation/output/36_sim_fractional.dta")))
d0 <- d0[order(d0$row), ]
nc <- d0[1, ]
nc$x1 <- -200
nc$y_frac <- 0
d_nc <- rbind(nc, d0)
d_nc$x1e5 <- d_nc$x1 * 1e5

cases <- list(
  x_zero_at0 = list(data = d0[d0$y_frac < 1, ], f = ~ xz + x2 + factor(f1)),
  x_zero_int = list(data = d0, f = ~ xp + x1 + x2 + factor(f1)),
  x_split = list(data = d0, f = ~ xs + x1 + x2 + factor(f1)),
  x_split1 = list(data = d0, f = ~ xs1 + x1 + x2 + factor(f1)),
  x_split_noint = list(data = d0[d0$I == 0, ], f = ~ xs + x1 + x2 + factor(f1)),
  f_zero = list(data = d0, f = ~ x1 + x2 + factor(fz)),
  f_one = list(data = d0, f = ~ x1 + x2 + factor(fo)),
  f_mixed01 = list(data = d0, f = ~ x1 + x2 + factor(fm)),
  f_both = list(data = d0, f = ~ x1 + x2 + factor(fb)),
  f_rare = list(data = d0, f = ~ x1 + x2 + factor(fr)),
  comb = list(data = d0, f = ~ xa + xb + x2 + factor(f1)),
  comb1 = list(data = d0, f = ~ xa1 + xb1 + x2 + factor(f1)),
  nc1 = list(data = d_nc, f = ~ x1 + x2 + factor(f1)),
  nc2 = list(data = d_nc, f = ~ x1e5 + x2 + factor(f1))
)

lG <- function(e, link) if (link == "logit") plogis(e, log.p = TRUE) else pnorm(e, log.p = TRUE)
qfun <- function(e, y, link) y * lG(e, link) + (1 - y) * lG(-e, link)
qd <- function(e, y, link) {
  if (link == "logit") return(y - plogis(e))
  l1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE))
  l0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  y * l1 - (1 - y) * l0
}
hobs <- function(e, y, link) {
  if (link == "logit") return(plogis(e) * plogis(-e))
  l1 <- exp(dnorm(e, log = TRUE) - pnorm(e, log.p = TRUE))
  l0 <- exp(dnorm(e, log = TRUE) - pnorm(-e, log.p = TRUE))
  pmax(y * l1 * (l1 + e) + (1 - y) * l0 * (l0 - e), 0)
}

# The exact classification: is there d != 0 with X_I d = 0, s_i x_i'd >= 0
# on the boundary rows (s = +1 at 1, -1 at 0)? With N a basis of the null
# space of X_I, d = N u; maximize sum_i t_i subject to t_i <= s_i z_i'u,
# 0 <= t_i <= 1, z = X_B N, u free. A positive maximum means a separating
# direction (the rows with t_i > 0 are the ones it separates).
exists_lp <- function(X, y) {
  I <- y > 0 & y < 1
  B <- !I
  if (!any(B)) return(list(exists = TRUE, n_sep = 0, rank_I = qr(X)$rank))
  XI <- X[I, , drop = FALSE]
  rI <- if (any(I)) qr(XI)$rank else 0
  if (rI == ncol(X)) return(list(exists = TRUE, n_sep = 0, rank_I = rI))
  N <- if (any(I)) { s <- svd(XI, nv = ncol(X)); s$v[, (rI + 1):ncol(X), drop = FALSE] } else diag(ncol(X))
  Z <- (X[B, , drop = FALSE] %*% N) * ifelse(y[B] == 1, 1, -1)
  nb <- nrow(Z); r <- ncol(Z)
  # variables: u+ (r), u- (r), t (nb); constraints t - Z u <= 0, t <= 1
  obj <- c(rep(0, 2 * r), rep(1, nb))
  A1 <- cbind(-Z, Z, diag(nb))
  A2 <- cbind(matrix(0, nb, 2 * r), diag(nb))
  sol <- lp("max", obj, rbind(A1, A2), rep("<=", 2 * nb), c(rep(0, nb), rep(1, nb)))
  list(exists = sol$objval < 1e-7, n_sep = sum(sol$solution[2 * r + seq_len(nb)] > 1e-7), rank_I = rI)
}

# R1, the factor levels, and R2, the covariates (the design's columns with
# their roles); returns the reduced data and the findings
prefit <- function(data, f) {
  tl <- attr(terms(f), "term.labels")
  facs <- sub("^factor\\((.*)\\)$", "\\1", grep("^factor\\(", tl, value = TRUE))
  covs <- setdiff(tl, grep("^factor\\(", tl, value = TRUE))
  notes <- character(0)
  repeat {
    found <- FALSE
    y <- data$y_frac
    for (v in facs) {
      for (lev in sort(unique(data[[v]]))) {
        yl <- y[data[[v]] == lev]
        if (all(yl == 0) || all(yl == 1)) {
          notes <- c(notes, sprintf("R1: %s = %s, %d rows, all at %g: omitted", v, lev, length(yl), yl[1]))
          data <- data[data[[v]] != lev, ]
          found <- TRUE
          break
        }
      }
      if (found) break
    }
    if (!found) break
  }
  y <- data$y_frac
  I <- y > 0 & y < 1
  for (v in covs) {
    x <- data[[v]]
    ux <- unique(x[I])
    if (length(ux) >= 2) next
    if (length(ux) == 1) {
      c0 <- ux
      lo0 <- all(x[y == 0] <= c0); hi1 <- all(x[y == 1] >= c0)
      hi0 <- all(x[y == 0] >= c0); lo1 <- all(x[y == 1] <= c0)
      if ((lo0 && hi1) || (hi0 && lo1)) notes <- c(notes, sprintf("R2: %s, every interior row at %g, splits the rows at 0 from those at 1: rejected", v, c0))
    } else {
      if (max(x[y == 0]) <= min(x[y == 1]) || min(x[y == 0]) >= max(x[y == 1]))
        notes <- c(notes, sprintf("R2: %s splits the rows at 0 from those at 1 (no interior rows): rejected", v))
    }
  }
  list(data = data, notes = notes, reject = any(grepl("rejected", notes)))
}

# The prototype Newton fit with the separation diagnostics (C1, C2a, C2b,
# C2c), with the start and step rules of ml_newton()
newton_diag <- function(X, y, link, maxit = 300) {
  w <- rep(1, length(y))
  ll <- function(b) sum(w * qfun(drop(X %*% b), y, link))
  b <- c(if (link == "logit") qlogis(mean(y)) else qnorm(mean(y)), rep(0, ncol(X) - 1))
  kappas <- numeric(0)
  status <- "max_iter"
  d <- NULL
  for (it in 1:maxit) {
    e <- drop(X %*% b)
    g <- colSums(X * (w * qd(e, y, link)))
    H <- crossprod(X, X * (w * hobs(e, y, link)))
    D <- sqrt(diag(H))
    if (any(!is.finite(D)) || any(D <= 0)) { status <- "singular"; break }
    He <- H / outer(D, D)
    ev <- eigen(He, symmetric = TRUE, only.values = TRUE)$values
    kappas <- c(kappas, if (min(ev) > 0) max(ev) / min(ev) else Inf)
    ch <- tryCatch(chol(He), error = function(e) NULL)
    if (is.null(ch)) { status <- "singular"; break }
    d <- backsolve(ch, forwardsolve(t(ch), g / D)) / D
    crit <- sum(g * d)
    if (crit <= 1e-20) { status <- "converged"; break }
    t <- 1; l0 <- ll(b)
    while (ll(b + t * d) < l0 - 1e-12 * (1 + abs(l0)) && t > 2^-30) t <- t / 2
    if (ll(b + t * d) < l0 - 1e-12 * (1 + abs(l0))) { status <- "no_ascent"; break }
    b <- b + t * d
  }
  e <- drop(X %*% b)
  l <- ll(b)
  logb <- pmin(lG(e, link), lG(-e, link))
  n_bound <- sum(logb < -53 * log(2))
  gains <- if (!is.null(d)) vapply(2^(1:20), function(t) ll(b + t * d) - l, 0) else NA
  rise <- min(gains) / abs(l)
  c2a <- all(is.finite(gains)) && rise > 1e-10
  m <- length(kappas)
  ratios <- if (m >= 6) kappas[(m - 4):m] / kappas[(m - 5):(m - 1)] else numeric(0)
  c2b <- status == "singular" || max(kappas) > 1e14 || (length(ratios) == 5 && all(is.finite(ratios)) && all(ratios >= 10))
  H <- crossprod(X, X * (w * hobs(e, y, link)))
  relinfo <- diag(H) / colSums(w * X^2)
  c2c <- min(relinfo) < 1e-10
  list(b = b, status = status, iterations = it, ll = l, n_boundary = n_bound, min_logb = min(logb),
       rise = rise, c2a = c2a, kappa_max = max(kappas), c2b = c2b, min_relinfo = min(relinfo), c2c = c2c,
       reject = n_bound > 0 && (c2a || c2b || c2c), max_abs_b = max(abs(b)))
}

rows <- list()
for (cn in names(cases)) {
  cs <- cases[[cn]]
  for (link in c("logit", "probit")) {
    data <- cs$data
    X <- model.matrix(cs$f, data)
    q <- qr(X)
    X <- X[, q$pivot[seq_len(q$rank)], drop = FALSE]
    y <- data$y_frac
    th <- exists_lp(X, y)
    pf <- prefit(data, cs$f)
    # glm at defaults and at 1e-14
    gl <- list()
    for (tol in c("default", "tight")) {
      ws <- character(0)
      ctl <- if (tol == "tight") glm.control(epsilon = 1e-14, maxit = 100) else glm.control()
      fit <- withCallingHandlers(glm(update(cs$f, y_frac ~ .), family = quasibinomial(link = link), data = data, control = ctl),
                                 warning = function(w) { ws <<- c(ws, conditionMessage(w)); invokeRestart("muffleWarning") })
      se <- tryCatch(sqrt(diag(sandwich(fit))) * sqrt(nrow(X) / (nrow(X) - 1)), error = function(e) NA)
      gl[[tol]] <- list(conv = fit$converged, iter = fit$iter, maxb = max(abs(coef(fit)), na.rm = TRUE),
                        maxse = max(se, na.rm = TRUE), warn = paste(unique(ws), collapse = " | "))
    }
    nd <- newton_diag(X, y, link)
    # after R1, the fit on the rows kept
    nd1 <- NULL
    if (any(grepl("^R1", pf$notes)) && !pf$reject) {
      X1 <- model.matrix(cs$f, pf$data)
      X1 <- X1[, colSums(abs(X1)) > 0, drop = FALSE]
      q1 <- qr(X1); X1 <- X1[, q1$pivot[seq_len(q1$rank)], drop = FALSE]
      nd1 <- newton_diag(X1, pf$data$y_frac, link)
      th1 <- exists_lp(X1, pf$data$y_frac)
    }
    rows[[length(rows) + 1]] <- data.frame(
      case = cn, link = link, n = nrow(X), k = ncol(X), rank_interior = th$rank_I,
      theory = if (th$exists) "finite" else "infinite", lp_rows_separated = th$n_sep,
      prefit = if (length(pf$notes)) paste(pf$notes, collapse = "; ") else "passes",
      glm_default = sprintf("converged %s, %d iterations, max |b| %.4g, max SE %.4g", gl$default$conv, gl$default$iter, gl$default$maxb, gl$default$maxse),
      glm_default_warn = gl$default$warn,
      glm_tight = sprintf("converged %s, %d iterations, max |b| %.4g, max SE %.4g", gl$tight$conv, gl$tight$iter, gl$tight$maxb, gl$tight$maxse),
      glm_tight_warn = gl$tight$warn,
      newton = sprintf("%s after %d, max |b| %.4g", nd$status, nd$iterations, nd$max_abs_b),
      C1_rows = nd$n_boundary, min_logb = nd$min_logb, C2a_rise = nd$rise, C2a = nd$c2a, kappa_max = nd$kappa_max,
      C2b = nd$c2b, min_relinfo = nd$min_relinfo, C2c = nd$c2c, rule_C = nd$reject,
      after_R1 = if (is.null(nd1)) "" else sprintf("%s after %d, max |b| %.4g, C1 %d, C2a %s, C2b %s, C2c %s (min rel info %.3g), theory %s",
                                                   nd1$status, nd1$iterations, nd1$max_abs_b, nd1$n_boundary, nd1$c2a, nd1$c2b, nd1$c2c,
                                                   nd1$min_relinfo, if (th1$exists) "finite" else "infinite"),
      ll = nd$ll)
    cat(sprintf("%-14s %-6s theory %-8s rank_I %d/%d | prefit: %s | newton %s | C1 %d C2a %s C2b %s C2c %s -> %s\n",
                cn, link, rows[[length(rows)]]$theory, th$rank_I, ncol(X), rows[[length(rows)]]$prefit,
                rows[[length(rows)]]$newton, nd$n_boundary, nd$c2a, nd$c2b, nd$c2c, nd$reject))
  }
}
er <- do.call(rbind, rows)
write.csv(er, file.path(out_dir, "edge_r.csv"), row.names = FALSE)
cat("Wrote", file.path(out_dir, "edge_r.csv"), "\n")

# Stata's side (script 36, part h), when its file exists
f <- "validation/output/36_stata_fractional_edge.dta"
if (file.exists(f)) {
  se <- as.data.frame(haven::read_dta(f))
  g <- function(cs, lk, tl, q) {
    v <- se[se$case == cs & se$link == lk & se$tol == tl & se$block == "fit" & se$quantity == q, ]
    if (!nrow(v)) return(NA)
    if (q %in% c("omitted")) v$strvalue[1] else v$value[1]
  }
  msgs <- function(cs, lk, tl) {
    v <- se[se$case == cs & se$link == lk & se$tol == tl & se$block == "msg" & grepl("^line|last_line", se$quantity), "strvalue"]
    paste(unique(v), collapse = " | ")
  }
  cmp <- list()
  for (i in seq_len(nrow(er))) {
    for (tl in c("default", "tight")) {
      cs <- er$case[i]; lk <- er$link[i]
      cmp[[length(cmp) + 1]] <- data.frame(case = cs, link = lk, tol = tl, theory = er$theory[i],
        rc = g(cs, lk, tl, "rc"), converged = g(cs, lk, tl, "converged"), iterations = g(cs, lk, tl, "ic"),
        max_abs_b = g(cs, lk, tl, "max_abs_b"), max_se = g(cs, lk, tl, "max_se"), N = g(cs, lk, tl, "N"),
        rank_V = g(cs, lk, tl, "rank_V"), seconds = g(cs, lk, tl, "seconds"), n_backed_up = se$value[se$case == cs & se$link == lk & se$tol == tl & se$quantity == "n_backed_up"][1],
        n_not_concave = se$value[se$case == cs & se$link == lk & se$tol == tl & se$quantity == "n_not_concave"][1],
        messages = msgs(cs, lk, tl))
    }
  }
  cmp <- do.call(rbind, cmp)
  write.csv(cmp, file.path(out_dir, "edge_compare.csv"), row.names = FALSE)
  cat("Wrote", file.path(out_dir, "edge_compare.csv"), "\n")
  print(cmp[, c("case", "link", "tol", "theory", "rc", "converged", "iterations", "max_abs_b", "max_se", "seconds")], row.names = FALSE)
}
