# i0_lib.R (exploration, Phase I0)
#
# Shared functions of the interval-regression exploration (TOBIT_SPEC.md,
# Section 6, "I0 result"), sourced after r_validation_lib.R,
# validation/limreg_r_lib.R and pkgload::load_all(). Base R and the package's
# own functions; nothing here is a reference.
#
#   i0_rows(lo, hi, w)        Section 1's rows from two bound variables: a
#                             missing bound infinite, lo = hi a point
#   i0_kind(rows)             "point", "interval", "left" (-Inf, u] or "right"
#                             [l, Inf)
#   i0_terms(X)               the terms frame limreg_existence() needs
#   i0_rule(X, rows)          the proposed exact existence rule: the package's
#                             program (limreg_existence(), shortcut on), then,
#                             when every row is a half-line, the test at the
#                             boundary sigma -> infinity (i0_boundary())
#   i0_boundary(X, rows)      the half-line likelihood at h = 1/sigma = 0 (a
#                             probit of the right-open rows), its maximum by
#                             Newton, and the derivative in h there:
#                             D = sum w (u r_left - l r_right)
#   i0_ref_fit(X, rows, ...)  an independent fit: Newton on the R reference's
#                             likelihood (limreg_r_lib.R's lim_eval(), no
#                             package code), from the midpoint least-squares
#                             start, with ln sigma free in both directions;
#                             stops as converged, s_high, s_low, b_large,
#                             stalled or maxit
#   i0_pkg_fit(X, rows, ...)  the package's engine as it stands (limreg_start(),
#                             limreg_newton(), the variances of limreg_fit())
#   i0_survreg(X, rows)       survival::survreg(Surv(lo, hi, type =
#                             "interval2")) with its warnings and status

i0_rows <- function(lo, hi, w = 1) {
  data.frame(l = ifelse(is.na(lo), -Inf, lo), u = ifelse(is.na(hi), Inf, hi), a = -Inf, b = Inf,
             w = rep_len(w, length(lo)))
}

i0_kind <- function(rows) {
  ifelse(rows$l == rows$u, "point",
         ifelse(is.finite(rows$l) & is.finite(rows$u), "interval", ifelse(is.finite(rows$u), "left", "right")))
}

i0_terms <- function(X) {
  data.frame(key = colnames(X), label = colnames(X), variable = sub("^(cov|fac):", "", colnames(X)),
             stringsAsFactors = FALSE)
}

# The boundary h = 0 for half-line data: f(delta, 0) = sum_left w log Phi(-x'd)
# + sum_right w log Phi(x'd), maximized by Newton; D its derivative in h
i0_boundary <- function(X, rows, maxit = 200) {
  k <- i0_kind(rows)
  yR <- as.numeric(k == "right")
  w <- rows$w
  cut <- ifelse(k == "right", rows$l, rows$u)
  d <- rep(0, ncol(X))
  q <- 2 * yR - 1
  ll_of <- function(d) sum(w * pnorm(q * drop(X %*% d), log.p = TRUE))
  ll <- ll_of(d)
  status <- "maxit"
  for (it in seq_len(maxit)) {
    eta <- drop(X %*% d)
    lam <- exp(dnorm(eta, log = TRUE) - pnorm(q * eta, log.p = TRUE))
    g <- colSums(X * (w * q * lam))
    wt <- w * lam * (lam + q * eta)
    H <- crossprod(X, X * wt)
    step <- tryCatch(solve(H, g), error = function(e) NULL)
    if (is.null(step)) { status <- "singular"; break }
    t <- 1
    repeat {
      cand <- d + t * step
      lc <- ll_of(cand)
      if (is.finite(lc) && lc >= ll - 1e-12 * (1 + abs(ll))) break
      t <- t / 2
      if (t < 1e-10) break
    }
    d <- cand
    crit <- sum(g * step)
    ll <- lc
    if (crit < 1e-20) { status <- "converged"; break }
  }
  eta <- drop(X %*% d)
  rL <- exp(dnorm(eta, log = TRUE) - pnorm(-eta, log.p = TRUE))
  rR <- exp(dnorm(eta, log = TRUE) - pnorm(eta, log.p = TRUE))
  D <- sum(w * ifelse(k == "left", cut * rL, -cut * rR))
  # relative to the size of the terms, so that the sign is judged on a scale
  scale <- sum(w * abs(cut) * ifelse(k == "left", rL, rR))
  list(status = status, ll = ll, D = D, D_rel = D / max(scale, .Machine$double.xmin), delta = d)
}

# limreg_existence() with one change: its objective's d_h term counts +1 for
# the points' log h terms whether or not there is a point. Without a point
# (half-line and interval data only) that +1 is an increase no term makes,
# and a direction along which every term is constant (every row's bound on
# one plane) reads as a perfect fit. Here the +1 is counted only when some
# row is a point (the line marked CHANGED); the rest is limreg_existence()'s
# code at release-0.9.0, copied, with its rejections returned as a list.
i0_existence <- function(X, rows, terms, shortcut = TRUE) {
  k <- ncol(X)
  point <- rows$l == rows$u
  Xp <- X[point, , drop = FALSE]
  yp <- rows$l[point]
  qp <- qr(Xp, tol = 1e-7, LAPACK = FALSE)
  if (shortcut && qp$rank == k && max(abs(qr.resid(qp, yp))) > 1e-8 * max(1, abs(yp))) {
    return(list(code = "exists", check = "rank_shortcut", value = 0, d_h = NA_real_))
  }
  left <- !point & !is.finite(rows$l)
  right <- !point & !is.finite(rows$u)
  inter <- !point & !left & !right
  A <- rbind(cbind(-Xp, yp), cbind(Xp, -yp),
             cbind(X[left | inter, , drop = FALSE], -rows$u[left | inter]),
             cbind(-X[right | inter, , drop = FALSE], rows$l[right | inter]),
             c(rep(0, k), -1))
  C <- c(colSums(X[right, , drop = FALSE]) - colSums(X[left, , drop = FALSE]),
         sum(rows$u[left]) - sum(rows$l[right]) + sum(rows$u[inter] - rows$l[inter]) + as.numeric(any(point)))  # CHANGED
  D <- apply(abs(A), 2, max)
  D[D == 0] <- 1
  sol <- lp_cone_support(sweep(A, 2, D, "/"), matrix(C / D, 1))
  h <- sol$h[1]
  z <- sol$d[1, ] / D
  out <- list(code = "exists", check = "lp", value = h, d_h = z[[k + 1]], d = setNames(z[seq_len(k)], colnames(X)))
  if (!(h > 1e-8 * max(1, sum(abs(C / D))))) return(out)
  if (z[[k + 1]] > 1e-8 * max(abs(z))) { out$code <- "perfect_fit"; return(out) }
  d <- z[seq_len(k)]
  support <- colnames(X)[abs(d) > 1e-8 * max(abs(d))]
  slopes <- setdiff(support, "intercept")
  out$code <- if (length(slopes) == 1 && startsWith(slopes, "cov:")) "separation_split" else "separation_combination"
  out$support <- paste(support, collapse = " ")
  out
}

# The proposed rule. Returns the verdict (TRUE: the MLE exists), the code of
# the first check that fails, the program's value and direction's d_h, and
# the boundary's D when it applies; pkg_code is the package's program as it
# stands (limreg_existence(), its +1 included)
i0_rule <- function(X, rows) {
  k <- i0_kind(rows)
  out <- list(exists = TRUE, code = "exists", lp = NA_real_, d_h = NA_real_, D = NA_real_, D_rel = NA_real_,
              check = NA_character_)
  pk <- tryCatch(limreg_existence(X, rows, i0_terms(X)), raidermetrics_reject = function(e) e)
  out$pkg_code <- if (inherits(pk, "raidermetrics_reject")) pk$code else "exists"
  ex <- i0_existence(X, rows, i0_terms(X))
  out$check <- ex$check
  out$lp <- ex$value
  out$d_h <- ex$d_h
  if (ex$code != "exists") {
    out$exists <- FALSE
    out$code <- if (ex$code == "perfect_fit" && !any(k == "point")) "sigma_zero" else ex$code
    out$support <- ex$support
    return(out)
  }
  if (!any(k %in% c("point", "interval"))) {
    b <- i0_boundary(X, rows)
    out$D <- b$D
    out$D_rel <- b$D_rel
    if (!(b$D_rel > 1e-10)) {
      out$exists <- FALSE
      out$code <- "sigma_infinite"
    }
  }
  out
}

# An independent Newton on the R reference's likelihood (limreg_r_lib.R),
# ln sigma free in both directions
i0_ref_fit <- function(X, rows, maxit = 2000, s_lim = 30, b_lim = 1e8, start = NULL) {
  k <- ncol(X)
  if (is.null(start)) {
    yy <- ifelse(rows$l == rows$u, rows$l, ifelse(is.finite(rows$l) & is.finite(rows$u), (rows$l + rows$u) / 2,
                 ifelse(is.finite(rows$l), rows$l, rows$u)))
    f0 <- lm.wfit(X, yy, rows$w)
    b0 <- f0$coefficients
    b0[is.na(b0)] <- 0
    start <- c(b0, log(max(sqrt(sum(rows$w * f0$residuals^2) / sum(rows$w)), 1e-3 * max(1, sd(yy)))))
  }
  th <- start
  ev <- lim_eval(th, X, rows)
  status <- "maxit"
  stall <- 0L
  steps <- 0L
  for (it in seq_len(maxit)) {
    step <- tryCatch(solve(-ev$H, ev$g), error = function(e) NULL)
    if (is.null(step) || any(!is.finite(step)) || sum(ev$g * step) <= 0) step <- ev$g / max(1, max(abs(ev$g)))
    gHg <- sum(ev$g * step)
    Hi <- tryCatch(solve(-ev$H), error = function(e) NULL)
    sg <- if (is.null(Hi)) Inf else max(abs(ev$g) * sqrt(pmax(diag(Hi), 0)))
    if (is.finite(gHg) && gHg < 1e-24 && sg < 1e-8) { status <- "converged"; break }
    t <- 1
    repeat {
      cand <- th + t * step
      ec <- tryCatch(lim_eval(cand, X, rows), error = function(e) NULL)
      if (!is.null(ec) && is.finite(ec$ll) && ec$ll >= ev$ll - 1e-12 * (1 + abs(ev$ll))) break
      t <- t / 2
      if (t < 1e-12) { ec <- NULL; break }
    }
    if (is.null(ec)) { stall <- stall + 1L; if (stall >= 3) { status <- "stalled"; break }; next }
    stall <- if (ec$ll <= ev$ll) stall + 1L else 0L
    th <- cand
    ev <- ec
    steps <- steps + 1L
    if (th[k + 1] >= s_lim) { status <- "s_high"; break }
    if (th[k + 1] <= -s_lim) { status <- "s_low"; break }
    if (max(abs(th[1:k])) > b_lim) { status <- "b_large"; break }
    if (stall >= 3) { status <- "stalled"; break }
  }
  list(status = status, ll = ev$ll, th = th, steps = steps, maxb = max(abs(th[1:k])), s = th[[k + 1]])
}

# The independent verdict, from i0_ref_fit() and the likelihood's own
# suprema at the two boundaries, with no use of the rule:
#   the fit must stop converged (the reference's own rule) with an
#   information matrix that is not numerically singular (smallest eigenvalue
#   of the equilibrated -H above 1e-7);
#   without a point, its log likelihood must lie below 0 by more than 1e-8:
#   the intervals' and half-lines' probabilities all tend to 1 at the
#   boundary sigma -> 0 when one plane lies inside every row's interval, and
#   their log likelihood then tends to its supremum 0;
#   with half-lines only, it must exceed the boundary sigma -> infinity's
#   supremum, the probit of the right-open rows on X (glm(), not
#   i0_boundary()), by more than 1e-9 relative.
i0_indep <- function(X, rows, maxit = 2000) {
  k <- i0_kind(rows)
  # Two routes, the better kept: Newton from the midpoint start, and optim()'s
  # BFGS from the same start polished by Newton. From the midpoint start
  # Newton alone can run toward sigma -> infinity on half-line data and stall
  # below an existing maximum (found in the trial runs: design 4, replication
  # 103; design 7, replication 11 of the first 40)
  f1 <- i0_ref_fit(X, rows, maxit = maxit)
  f0 <- i0_ref_fit(X, rows, maxit = 1)
  bf <- tryCatch(optim(f0$th, function(th) -lim_eval(th, X, rows)$ll, function(th) -lim_eval(th, X, rows)$g, method = "BFGS",
                       control = list(maxit = 5000, reltol = 1e-15)), error = function(e) NULL)
  f2 <- if (is.null(bf) || any(!is.finite(bf$par))) NULL else i0_ref_fit(X, rows, maxit = maxit, start = bf$par)
  f <- if (!is.null(f2) && f2$status == "converged" && !(f1$status == "converged" && f1$ll > f2$ll)) f2
       else if (f1$status == "converged" || is.null(f2) || f1$ll >= f2$ll) f1 else f2
  ev <- lim_eval(f$th, X, rows)
  mH <- -ev$H
  dg <- sqrt(pmax(abs(diag(mH)), .Machine$double.xmin))
  eig <- tryCatch(min(eigen(mH / outer(dg, dg), symmetric = TRUE, only.values = TRUE)$values), error = function(e) NA_real_)
  ll_probit <- NA_real_
  if (!any(k %in% c("point", "interval"))) {
    yR <- as.numeric(k == "right")
    g <- suppressWarnings(glm.fit(X, yR, weights = rows$w, family = binomial(link = "probit"),
                                  control = glm.control(epsilon = 1e-14, maxit = 200)))
    mu <- g$fitted.values
    ll_probit <- sum(rows$w * ifelse(yR == 1, log(mu), log1p(-mu)))
  }
  reason <- if (f$status != "converged") f$status
            else if (!isTRUE(eig > 1e-7)) "singular"
            else if (!any(k == "point") && f$ll > -1e-8) "ll_at_zero"
            else if (!is.na(ll_probit) && !(f$ll > ll_probit + 1e-9 * abs(ll_probit))) "ll_at_probit"
            else "exists"
  list(exists = reason == "exists", reason = reason, status = f$status, ll = f$ll, s = f$s, maxb = f$maxb,
       steps = f$steps, min_eigen = eig, ll_probit = ll_probit)
}

# The package's engine as it stands, on rows built here (limreg_fit() has no
# interval model yet): its start, its Newton, its variances
i0_pkg_fit <- function(X, rows, maxIter = 300) {
  keys <- c(colnames(X), "lnsigma")
  nr <- limreg_newton(limreg_start(X, rows, keys), X, rows, maxIter)
  list(nr = nr, theta = setNames(nr$theta, keys), status = nr$status, ll = nr$ll, iterations = nr$iterations)
}

i0_pkg_vcov <- function(fit, type = c("oim", "robust", "cluster"), cl = NULL) {
  type <- match.arg(type)
  Hinv <- fit$nr$Hinv
  S <- fit$nr$state$S
  n <- nrow(S)
  V <- switch(type,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = {
      G <- length(unique(cl))
      G / (G - 1) * (Hinv %*% crossprod(rowsum(S, cl)) %*% Hinv)
    })
  dimnames(V) <- list(names(fit$theta), names(fit$theta))
  V
}

# survreg on interval2 data; its warnings, its own convergence flag, and what
# it reports
i0_survreg <- function(X, rows) {
  lo <- ifelse(is.finite(rows$l), rows$l, NA)
  hi <- ifelse(is.finite(rows$u), rows$u, NA)
  Xs <- X[, colnames(X) != "intercept", drop = FALSE]
  warn <- character(0)
  # the intercept only: ~ 1 (a zero-column matrix in the formula is an error)
  fml <- if (ncol(Xs) == 0) survival::Surv(lo, hi, type = "interval2") ~ 1 else survival::Surv(lo, hi, type = "interval2") ~ Xs
  fit <- withCallingHandlers(
    tryCatch(survival::survreg(fml, weights = rows$w, dist = "gaussian"), error = function(e) e),
    warning = function(w) { warn <<- c(warn, conditionMessage(w)); invokeRestart("muffleWarning") })
  if (inherits(fit, "error")) {
    return(list(status = "error", message = conditionMessage(fit), warnings = paste(warn, collapse = " | "),
                ll = NA_real_, maxb = NA_real_, s = NA_real_, iter = NA_integer_))
  }
  list(status = if (length(warn)) "warning" else "ok", message = "", warnings = paste(unique(warn), collapse = " | "),
       ll = fit$loglik[2], maxb = max(abs(coef(fit))), s = log(fit$scale), iter = fit$iter[1])
}
