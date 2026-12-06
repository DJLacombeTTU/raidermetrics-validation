# m0_r_edge.R (scratch, M0 parts 3 and 4): the part (h) cases in R
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
#   1. nnet::multinom and VGAM::vglm on each case: warnings, convergence, coefficient sizes
#   2. the proposed rule, prototyped here (not package code): the pre-fit
#      single-column check (a two-group split of the outcomes by one column, and
#      empty level-by-outcome cells), then a Newton fit with the C1 / C2a / C2b /
#      C2c diagnostics extended to J - 1 equations
# Run from the repository root.
.libPaths(c(normalizePath("../tools/r_validation_lib", winslash = "/"), .libPaths()))
suppressPackageStartupMessages({ library(nnet); library(VGAM); library(haven) })
options(width = 220)
d0 <- as.data.frame(read_dta("validation/output/28_sim_multinomial.dta"))

# ---- the pre-fit check for one column: is there a split of the outcomes
# present into S and its complement with max(x | S) <= min(x | not S)?
split_check <- function(x, y) {
  ys <- sort(unique(y)); lo <- tapply(x, y, min)[as.character(ys)]; hi <- tapply(x, y, max)[as.character(ys)]
  best <- NULL
  for (t in sort(unique(c(lo, hi)))) {
    left <- hi <= t; right <- lo >= t
    if (all(left | right) && any(left & !right) && any(right & !left)) {
      S <- ys[left & !right]; strict <- max(hi[left & !right]) < min(lo[right & !left])
      # outcomes tied at t (both sides) go with whichever side; report them
      best <- list(t = t, S = S, Sc = ys[right & !left], tied = ys[left & right], complete = strict && !any(left & right))
      break
    }
  }
  best
}
# For a factor: every level's indicator, the reference level included
level_cells <- function(f, y) {
  tab <- table(f, y)
  z <- which(tab == 0, arr.ind = TRUE)
  if (!nrow(z)) return(NULL)
  data.frame(level = rownames(tab)[z[, 1]], outcome = colnames(tab)[z[, 2]], level_rows = rowSums(tab)[z[, 1]],
             level_outcomes = rowSums(tab > 0)[z[, 1]])
}

# ---- Newton with the diagnostics (logit), as the binary and ordered rules
mn_newton <- function(X, yp, J, w = rep(1, nrow(X)), maxit = 300, base = 1) {
  Y <- outer(yp, 1:J, "==") * 1; kp <- ncol(X); eqs <- setdiff(1:J, base); q <- kp * length(eqs)
  ll_of <- function(B) { E <- X %*% B; m <- apply(E, 1, max); sum(w * (rowSums(Y * E) - m - log(rowSums(exp(E - m))))) }
  B <- matrix(0, kp, J); kap <- numeric(0); conv <- FALSE; last_d <- NULL
  for (it in 1:maxit) {
    E <- X %*% B; P <- exp(E - apply(E, 1, max)); P <- P / rowSums(P)
    g <- as.vector(crossprod(X, w * (Y - P))[, eqs])
    H <- matrix(0, q, q)
    for (a in seq_along(eqs)) for (b in seq_along(eqs)) {
      v <- w * P[, eqs[a]] * ((eqs[a] == eqs[b]) - P[, eqs[b]])
      H[(a - 1) * kp + 1:kp, (b - 1) * kp + 1:kp] <- crossprod(X, v * X)
    }
    Dg <- sqrt(pmax(diag(H), 1e-300)); He <- H / outer(Dg, Dg)
    ch <- tryCatch(chol(He), error = function(e) NULL)
    kap <- c(kap, if (is.null(ch)) Inf else kappa(He, exact = TRUE))
    if (is.null(ch)) break
    step <- backsolve(ch, forwardsolve(t(ch), g / Dg)) / Dg
    last_d <- step
    se <- sqrt(diag(chol2inv(ch)) ) / Dg
    if (sum(g * step) <= 1e-20 && max(abs(step) / se) <= 1e-8) { conv <- TRUE; break }
    l0 <- ll_of(B); t <- 1
    repeat { Bn <- B; Bn[, eqs] <- Bn[, eqs] + t * matrix(step, kp); if (ll_of(Bn) >= l0 || t < 2^-30) break; t <- t / 2 }
    B <- Bn
  }
  E <- X %*% B; lse <- apply(E, 1, function(e) { m <- max(e); m + log(sum(exp(e - m))) })
  logP <- E - lse
  # C1: some row has a fitted probability below 2^-53 for an outcome it does not have
  off <- logP; off[cbind(seq_len(nrow(X)), yp)] <- 0
  c1_rows <- sum(apply(off, 1, min) < -53 * log(2)); c1_min <- min(off)
  # C2a: rise along the last Newton direction
  l0 <- ll_of(B); rise <- NA
  if (!is.null(last_d)) rise <- min(sapply(2^(1:20), function(t) { Bn <- B; Bn[, eqs] <- Bn[, eqs] + t * matrix(last_d, kp); ll_of(Bn) - l0 })) / abs(l0)
  # C2b: condition number growth over the last five iterations
  k5 <- tail(kap, 6); c2b <- any(!is.finite(k5)) || (length(k5) == 6 && all(k5[-1] >= 10 * k5[-6]) && tail(k5, 1) > 1e14)
  # C2c: relative information of each coefficient
  P <- exp(logP); relinf <- numeric(q)
  for (a in seq_along(eqs)) for (p in 1:kp) relinf[(a - 1) * kp + p] <- sum(w * P[, eqs[a]] * (1 - P[, eqs[a]]) * X[, p]^2) / sum(w * X[, p]^2)
  list(B = B, ll = ll_of(B), iter = it, converged = conv, kappa = tail(kap, 1), c1_rows = c1_rows, c1_min = c1_min,
       c2a = rise, c2b = c2b, c2c = min(relinf), c2c_which = which.min(relinf), maxb = max(abs(B)))
}
rule_verdict <- function(r) {
  c1 <- r$c1_rows > 0
  c2 <- (!is.na(r$c2a) && r$c2a > 1e-10) || r$c2b || r$c2c < 1e-10
  if (c1 && c2) "reject (separation_combination)" else if (!r$converged) "not_converged" else "fitted"
}

cases <- list(
  list(name = "x_rest", y = "y4", extra = "x_rest", f = "f1", expect = "infinite (Walk against the rest)"),
  list(name = "x_restq", y = "y4", extra = "x_restq", f = "f1", expect = "infinite (quasi)"),
  list(name = "x_block", y = "y4", extra = "x_block", f = "f1", expect = "infinite ({Car, Bus} against {Train, Walk})"),
  list(name = "x_pb", y = "y4", extra = "x_pb", f = "f1", expect = "finite (Bus against the base only)"),
  list(name = "x_pn", y = "y4", extra = "x_pn", f = "f1", expect = "finite (Bus against Train only)"),
  list(name = "f_one", y = "y4", extra = NULL, f = "f_one", expect = "infinite (level all Bus)"),
  list(name = "f_never", y = "y4", extra = NULL, f = "f_never", expect = "infinite (level never Walk)"),
  list(name = "f_nobase", y = "y4", extra = NULL, f = "f_nobase", expect = "infinite (level never the base)"),
  list(name = "f_refnw", y = "y4", extra = NULL, f = "f_refnw", expect = "infinite (reference level never Walk)"),
  list(name = "f_rare", y = "y4", extra = NULL, f = "f_rare", expect = "finite (Walk once)"),
  list(name = "f_single", y = "y4", extra = NULL, f = "f_single", expect = "infinite (one-row level)"),
  list(name = "comb", y = "y_comb", extra = NULL, f = "f1", expect = "infinite (x1 + x2, Walk against the rest)"),
  list(name = "cpair", y = "y_cpair", extra = NULL, f = "f1", expect = "finite (x1 + x2, Bus against the base only)"),
  list(name = "nc1", y = "y4", extra = NULL, f = "f1", expect = "finite (one row at P = 1)", nc = 1),
  list(name = "nc2", y = "y4", extra = NULL, f = "f1", expect = "finite (nc1, x1 x 1e5)", nc = 2)
)
rows <- list()
for (cs in cases) {
  d <- d0
  if (!is.null(cs$nc)) { r1 <- d[1, ]; r1$x1 <- 200; r1$y4 <- 4; d <- rbind(r1, d); if (cs$nc == 2) d$x1 <- d$x1 * 1e5 }
  yv <- d[[cs$y]]; ylev <- sort(unique(yv)); yp <- match(yv, ylev); J <- length(ylev)
  fv <- factor(d[[cs$f]]); covs <- c("x1", "x2", cs$extra)
  # pre-fit checks
  pre <- character(0)
  for (v in covs) { s <- split_check(d[[v]], yv); if (!is.null(s)) pre <- c(pre, sprintf("%s splits {%s} | {%s}%s, %s", v, paste(s$S, collapse = ","),
                                                                                   paste(s$Sc, collapse = ","), if (length(s$tied)) paste0(" tied {", paste(s$tied, collapse = ","), "}") else "",
                                                                                   if (s$complete) "complete" else "quasi")) }
  lc <- level_cells(fv, yv)
  if (!is.null(lc)) pre <- c(pre, paste0(cs$f, " level ", lc$level, " has no rows in outcome ", lc$outcome, " (", lc$level_rows, " rows in ", lc$level_outcomes, " outcomes)"))
  # the fit with the pre-fit checks off
  X <- model.matrix(as.formula(paste("~", paste(c(covs, "fv"), collapse = " + "))), cbind(d, fv = fv))
  r <- mn_newton(X, yp, J)
  # R's tools
  wn <- character(0)
  fn <- withCallingHandlers(tryCatch(multinom(factor(yv) ~ X - 1, trace = FALSE, maxit = 1000), error = function(e) { wn <<- c(wn, paste("error:", conditionMessage(e))); NULL }),
                            warning = function(w) { wn <<- c(wn, conditionMessage(w)); invokeRestart("muffleWarning") })
  wv <- character(0)
  fvg <- withCallingHandlers(tryCatch(vglm(factor(yv) ~ X[, -1], multinomial(refLevel = 1)), error = function(e) { wv <<- c(wv, paste("error:", conditionMessage(e))); NULL }),
                             warning = function(w) { wv <<- c(wv, conditionMessage(w)); invokeRestart("muffleWarning") })
  rows[[cs$name]] <- data.frame(case = cs$name, expect = cs$expect, prefit = if (length(pre)) paste(pre, collapse = "; ") else "passes",
                                newton_iter = r$iter, converged = r$converged, max_abs_b = signif(r$maxb, 4), c1_rows = r$c1_rows, c1_min_log = signif(r$c1_min, 4),
                                c2a = signif(r$c2a, 3), c2b = r$c2b, kappa = signif(r$kappa, 3), c2c = signif(r$c2c, 3), verdict = rule_verdict(r),
                                multinom = if (is.null(fn)) "error" else sprintf("conv %d, max|b| %.4g", fn$convergence, max(abs(coef(fn)))),
                                multinom_msgs = paste(unique(wn), collapse = " / "),
                                vglm = if (is.null(fvg)) "error" else sprintf("max|b| %.4g, iter %d", max(abs(coef(fvg))), fvg@iter),
                                vglm_msgs = paste(unique(substr(wv, 1, 120)), collapse = " / "))
  cat("done", cs$name, "\n")
}
res <- do.call(rbind, rows); rownames(res) <- NULL
for (i in seq_len(nrow(res))) { cat("\n----", res$case[i], "\n"); for (nm in names(res)[-1]) cat(sprintf("  %-14s %s\n", nm, res[i, nm])) }
write.csv(res, "../m0_work/m0_r_edge.csv", row.names = FALSE)
# Two categories, one category
cat("\n---- two categories, one category\n")
for (v in c("y2", "y_const")) {
  wn <- character(0)
  f <- withCallingHandlers(tryCatch(multinom(factor(d0[[v]]) ~ x1 + x2 + factor(f1), data = d0, trace = FALSE), error = function(e) { wn <<- c(wn, paste("error:", conditionMessage(e))); NULL }),
                           warning = function(w) { wn <<- c(wn, conditionMessage(w)); invokeRestart("muffleWarning") })
  cat(" ", v, "multinom:", if (is.null(f)) "no fit" else paste("coef", paste(signif(coef(f), 6), collapse = " ")), paste(wn, collapse = " / "), "\n")
  wv <- character(0)
  f <- withCallingHandlers(tryCatch(vglm(factor(d0[[v]]) ~ x1 + x2 + factor(f1), multinomial(refLevel = 1), data = d0), error = function(e) { wv <<- c(wv, paste("error:", conditionMessage(e))); NULL }),
                           warning = function(w) { wv <<- c(wv, conditionMessage(w)); invokeRestart("muffleWarning") })
  cat(" ", v, "vglm:", if (is.null(f)) "no fit" else paste("coef", paste(signif(coef(f), 6), collapse = " ")), paste(wv, collapse = " / "), "\n")
}
