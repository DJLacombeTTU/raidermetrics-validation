# countreg_zi.R
#
# The zero-inflated Poisson (ZIP) and NB2 (ZINB) models of countreg_fit()
# (COUNT_SPEC.md, Section 9, Z1): the likelihood with a logit or probit
# inflation equation, its analytic score and observed information, the two
# starts, the existence checks of both equations, the fit statistics and the
# margins on E(y) = (1 - pi) mu. Base R only; no jmvcore (CLAUDE.md, hard
# rule 6), no numerical derivatives.
#
# Row i: eta = x'b + off (count), zeta = z'g (inflation), a = ln(alpha)
# (ZINB); mu = exp(eta), pi = F(zeta), F the logistic or the normal cdf;
# c = ln P(y), the count model's log probability of the row's own y, with its
# derivatives from countreg_rows() (at y = 0 it is ln p0):
#   y = 0:  ln L, L = F + (1 - F) exp(c), as a log-sum-exp; with A = f / L,
#           B = (1 - F) exp(c) / L and p = exp(c):
#           l_e = B c_e, l_a = B c_a, l_z = A (1 - p),
#           l_ee = B (c_ee + c_e^2) - l_e^2, and the same pattern in (e, a)
#           and (a, a); l_zz = A r (1 - p) - l_z^2, r = f'/f;
#           l_ez = -A p c_e - l_e l_z, l_za = -A p c_a - l_a l_z;
#   y > 0:  ln(1 - F) + c, with no cross terms between zeta and (eta, a).
# Parameters theta = (b, g[, ln alpha]), Stata's order.
#
# Since 1.3.0 (EXTENSIONS_SPEC.md, Section 4) the inflation equation takes
# terms as the count equation does (inflModelTerms: products, squares), and a
# covariate's transformation applies in both equations (E1). Both designs
# come from one builder, countreg_zi_designs(); the split check covers every
# inflation column that holds a covariate's value; the margins go through
# both equations' terms; Tests of Each Variable has a row for an
# inflation-only variable (E2) and Tests of Model Terms the inflation
# equation's terms (E4).

# The inflation link's pieces at zeta: log F, log(1 - F), log f, r = f'/f,
# and the first and second derivatives of log(1 - F)
countreg_zi_link <- function(zeta, link) {
  if (link == "logit") {
    lF <- stats::plogis(zeta, log.p = TRUE)
    l1F <- stats::plogis(zeta, lower.tail = FALSE, log.p = TRUE)
    cdf <- exp(lF)
    lf <- lF + l1F
    list(lF = lF, l1F = l1F, lf = lf, r = 1 - 2 * cdf, d1 = -cdf, d2 = -exp(lf))
  } else {
    lF <- stats::pnorm(zeta, log.p = TRUE)
    l1F <- stats::pnorm(zeta, lower.tail = FALSE, log.p = TRUE)
    lf <- stats::dnorm(zeta, log = TRUE)
    h <- exp(lf - l1F)
    list(lF = lF, l1F = l1F, lf = lf, r = -zeta, d1 = -h, d2 = -h * (h - zeta))
  }
}

# Per row, before the weights: the log likelihood and its derivatives in
# (eta, zeta, a), as a list of vectors (ll, e, z, a, ee, zz, aa, ez, ea, za)
countreg_zi_rows <- function(y, eta, zeta, a, model, link) {
  cr <- countreg_rows(y, eta, a, if (model == "zip") "poisson" else "nb2")
  n <- length(y)
  ce <- cr$se
  cee <- cr$hee
  if (model == "zip") {
    ca <- caa <- cea <- rep(0, n)
  } else {
    ca <- cr$sa
    caa <- cr$haa
    cea <- cr$hea
  }
  L <- countreg_zi_link(zeta, link)
  z0 <- y == 0
  out <- list(ll = numeric(n), e = ce, z = L$d1, a = ca, ee = cee, zz = L$d2, aa = caa, ez = rep(0, n), ea = cea,
              za = rep(0, n), mu = cr$mu)
  out$ll[!z0] <- L$l1F[!z0] + cr$ll[!z0]
  if (any(z0)) {
    c0 <- cr$ll[z0]
    lF <- L$lF[z0]
    l1F <- L$l1F[z0]
    mx <- pmax(lF, l1F + c0)
    logL <- mx + log(exp(lF - mx) + exp(l1F + c0 - mx))
    A <- exp(L$lf[z0] - logL)
    B <- exp(l1F + c0 - logL)
    p <- exp(c0)
    q <- -expm1(c0)
    le <- B * ce[z0]
    la <- B * ca[z0]
    lz <- A * q
    out$ll[z0] <- logL
    out$e[z0] <- le
    out$a[z0] <- la
    out$z[z0] <- lz
    out$ee[z0] <- B * (cee[z0] + ce[z0]^2) - le^2
    out$aa[z0] <- B * (caa[z0] + ca[z0]^2) - la^2
    out$ea[z0] <- B * (cea[z0] + ce[z0] * ca[z0]) - le * la
    out$zz[z0] <- A * L$r[z0] * q - lz^2
    out$ez[z0] <- -A * p * ce[z0] - le * lz
    out$za[z0] <- -A * p * ca[z0] - la * lz
  }
  out
}

# The log likelihood, score and observed information (minus the Hessian) at
# theta; S holds the rows' weighted scores
countreg_zi_eval <- function(theta, X, Z, y, off, w, model, link) {
  kx <- ncol(X)
  kz <- ncol(Z)
  eta <- drop(X %*% theta[seq_len(kx)]) + off
  zeta <- drop(Z %*% theta[kx + seq_len(kz)])
  a <- if (model == "zinb") theta[[kx + kz + 1]] else NA_real_
  r <- countreg_zi_rows(y, eta, zeta, a, model, link)
  S <- cbind(X * (w * r$e), Z * (w * r$z))
  H11 <- crossprod(X, X * (w * r$ee))
  H12 <- crossprod(X, Z * (w * r$ez))
  H22 <- crossprod(Z, Z * (w * r$zz))
  H <- rbind(cbind(H11, H12), cbind(t(H12), H22))
  if (model == "zinb") {
    S <- cbind(S, w * r$a)
    h3 <- c(colSums(X * (w * r$ea)), colSums(Z * (w * r$za)))
    H <- rbind(cbind(H, h3), c(h3, sum(w * r$aa)))
  }
  list(ll = sum(w * r$ll), g = colSums(S), H = -H, S = S, rows = r, eta = eta, zeta = zeta)
}

countreg_zi_loglik <- function(theta, X, Z, y, off, w, model, link) {
  ll <- countreg_zi_eval(theta, X, Z, y, off, w, model, link)$ll
  if (is.finite(ll)) ll else -Inf
}

# The fit without inflation on the same rows (Poisson, or NB2 with its alpha
# boundary, CD9): theta, ll, the per-row probability of 0, the number of
# parameters, and whether NB2 is at alpha = 0
countreg_plain_fit <- function(X, y, off, w, model, maxIter) {
  np <- countreg_newton(countreg_poisson_start(X, y, off, w), X, y, off, w, "poisson", maxIter)
  mu <- np$state$rows$mu
  out <- list(theta = np$theta, ll = np$ll, p0 = exp(-mu), n_params = ncol(X), boundary = FALSE,
              converged = np$status == "converged", lnalpha = NA_real_)
  if (model == "zinb") {
    score0 <- countreg_alpha_score0(y, mu, w)
    a_mom <- sum(w * ((y - mu)^2 - y)) / sum(w * mu^2)
    start <- c(np$theta, lnalpha = log(if (score0 > 0) max(a_mom, 1e-4) else 0.1))
    nb <- countreg_newton(start, X, y, off, w, "nb2", maxIter)
    k <- ncol(X)
    if (nb$status == "converged" && nb$theta[[k + 1]] > -20 && nb$ll > np$ll + 1e-10 * abs(np$ll)) {
      al <- exp(nb$theta[[k + 1]])
      out <- list(theta = nb$theta, ll = nb$ll, p0 = (1 + al * nb$state$rows$mu)^(-1 / al), n_params = k + 1,
                  boundary = FALSE, converged = TRUE, lnalpha = nb$theta[[k + 1]])
    } else {
      out$boundary <- TRUE
    }
  }
  out
}

# The two starts (COUNT_SPEC.md, Z1): b (and ln alpha) from the fit without
# inflation; A: g from the logit or probit of 1(y = 0) on Z, its constant
# lowered by 1; B: slopes 0, the constant F^-1(s), s the share of excess
# zeros over the fit without inflation, held in [0.01, 0.5]. Z's first
# column is the constant.
countreg_zi_starts <- function(X, Z, y, w, link, plain, model) {
  kx <- ncol(X)
  kz <- ncol(Z)
  b <- plain$theta[seq_len(kx)]
  la <- if (model == "zinb") (if (is.na(plain$lnalpha)) log(0.1) else plain$lnalpha) else NULL
  zero <- as.numeric(y == 0)
  gA <- tryCatch(binreg_newton(Z, zero, w, link, max_iter = 100)$beta, error = function(e) rep(0, kz))
  gA[!is.finite(gA)] <- 0
  gA[1] <- gA[1] - 1
  W <- sum(w)
  s <- min(max((sum(w * zero) - sum(w * plain$p0)) / W, 0.01), 0.5)
  gB <- c(if (link == "logit") stats::qlogis(s) else stats::qnorm(s), rep(0, kz - 1))
  list(A = c(b, gA, la), B = c(b, gB, la))
}

# Newton from both starts (ml_newton()); the converged fit with the higher ll
# is kept, else the higher ll. starts_differ: both converged, their ll more
# than 1e-6 apart (relative). At the kept estimate: the equilibrated
# information's condition number (kappa_end, C2b) and each parameter's
# relative information H_pp / sum_i w_i d_ip^2, d_p its design column (1 for
# ln alpha; rel_info, C2c). C2c is the check that sees a coefficient running
# to infinity on a ridge where the equilibrated information stays well
# conditioned (Z3: ZINB with dpos in the count equation, which ml_newton()
# reports converged at a relative information of 1.6e-23).
countreg_zi_newton <- function(X, Z, y, off, w, model, link, starts, maxIter) {
  ev <- function(th) countreg_zi_eval(th, X, Z, y, off, w, model, link)
  lk <- function(th) countreg_zi_loglik(th, X, Z, y, off, w, model, link)
  fits <- lapply(starts, function(s) {
    nr <- ml_newton(unname(s), ev, lk, max_iter = maxIter)
    # A start where the information is not positive definite (ZINB with the
    # probit link, Z3's Monte Carlo): ml_newton() stops there, so climb out
    # with eigen-modified steps and resume
    if (nr$status %in% c("singular", "no_ascent") && maxIter > 0) {
      nr2 <- ml_newton(countreg_zi_climb(nr$theta, ev, lk), ev, lk, max_iter = maxIter)
      if (nr2$ll >= nr$ll) nr <- nr2
    }
    nr
  })
  conv <- vapply(fits, function(f) f$status == "converged", TRUE)
  lls <- vapply(fits, function(f) f$ll, 0)
  pick <- if (any(conv)) which(conv)[which.max(lls[conv])] else which.max(lls)
  nr <- fits[[pick]]
  nr$start <- names(starts)[pick]
  nr$theta_start <- unname(starts[[pick]])
  nr$ll_starts <- lls
  nr$status_starts <- vapply(fits, function(f) f$status, "")
  nr$starts_differ <- all(conv) && abs(lls[1] - lls[2]) > 1e-6 * abs(nr$ll)
  eq <- binreg_equilibrate(nr$H)
  nr$kappa_end <- eq$kappa
  nr$eq <- eq
  nr$norms <- c(colSums(X^2 * w), colSums(Z^2 * w), if (model == "zinb") sum(w))
  nr$rel_info <- diag(nr$H) / nr$norms
  nr
}

# Ascent steps out of a region where the information H is not positive
# definite: the Newton step with each eigenvalue of H replaced by its absolute
# value (floored at 1e-8 of the largest), with step-halving, until H can be
# equilibrated and factored (binreg_equilibrate()), at most 50 steps
countreg_zi_climb <- function(theta, ev, lk, max_steps = 50) {
  for (i in seq_len(max_steps)) {
    st <- ev(theta)
    if (all(is.finite(st$H)) && binreg_equilibrate(st$H)$ok) return(theta)
    if (!all(is.finite(st$H)) || !all(is.finite(st$g))) return(theta)
    e <- eigen((st$H + t(st$H)) / 2, symmetric = TRUE)
    vals <- pmax(abs(e$values), 1e-8 * max(abs(e$values)))
    step <- drop(e$vectors %*% (crossprod(e$vectors, st$g) / vals))
    t <- 1
    repeat {
      ln <- lk(theta + t * step)
      if (is.finite(ln) && ln > st$ll) break
      t <- t / 2
      if (t < 1e-10) return(theta)
    }
    theta <- theta + t * step
  }
  theta
}

# The ridge search after an identified fit (COUNT_SPEC.md, Z1, step 6; the
# owner, after Z3's Monte Carlo): Newton restarted from the estimate with one
# inflation coefficient at -40 and then +40, for each inflation coefficient
# in turn. A run that ends more than 1e-6 (relative) above the fit's ll shows
# that the fit is a local maximum below a supremum it does not attain, as
# some inflation coefficients diverge (script 54, design B, replications 168,
# 293 and 443). Returns the highest such run, with the coefficient and value
# it started from, or NULL.
countreg_zi_ridge <- function(nr, X, Z, y, off, w, model, link, maxIter) {
  best <- NULL
  for (j in ncol(X) + seq_len(ncol(Z))) {
    for (v in c(-40, 40)) {
      th <- nr$theta
      th[j] <- v
      f <- tryCatch(countreg_zi_newton(X, Z, y, off, w, model, link, list(A = th), maxIter), error = function(e) NULL)
      if (is.null(f) || !is.finite(f$ll) || !(f$ll > nr$ll + 1e-6 * abs(nr$ll))) next
      if (is.null(best) || f$ll > best$ll) {
        best <- f
        best$from <- c(j = j, value = v)
      }
    }
  }
  best
}

# The separation search after the ridge search (COUNT_SPEC.md, Z1, step 6;
# the owner, after script 54's rerun): a direction d with z'd <= 0 for every
# positive count and z'd > 0 for some zeros (the other zeros unrestricted)
# sends those zeros to pi = 1 and the rest to pi = 0, and the likelihood can
# keep rising along it (Z0 d, condition 2; replication 293 of design B).
# For each zero, the LP max z'd over {d : Z_+ d <= 0, |d_l| <= 1}
# (lp_cone_support(), on Z scaled by its columns' largest absolute values, so
# that the box does not depend on a covariate's units); a zero is separated
# when that maximum exceeds 1e-8, and a zero that an earlier vertex already
# separates is not solved again. Newton is restarted along each distinct
# vertex, the one separating the most zeros first, from the estimate with g
# moved by t d, t such that the largest z'(t d) is 40. Returns the highest
# run more than 1e-6 (relative) above the fit's ll, with its direction (in
# Z's units, scaled to a largest absolute component of 1) and the number of
# zeros it separates, or NULL. Rows of zero weight are left out.
#
# Not sped up in 1.3.0 (the owner, after Y6; EXTENSIONS_SPEC.md, Sections
# 16.3 and 16.7). An inflation square gives one vertex per run of zeros
# between adjacent positive counts, each with a full restart, so such a fit
# can take half a minute. The bound Y3b proposed, skipping a vertex whose
# limit along it is bounded at or below the fit (fix 1) or below the best
# restart so far (prototype 2), is not sound: a restart started along one
# vertex can climb to a limit along another direction, above its own
# vertex's bound. Y6's trace of 643 searches found 4 such restarts in one
# search (test-nbreg-ziscore-edge.R's D-8 case); the highest, from vertex 15,
# ended 2.85 above its bound, and prototype 2, skipping it, reported another
# limit. A sound speed-up is deferred to the speed work.
countreg_zi_separation <- function(nr, X, Z, y, off, w, model, link, maxIter) {
  use <- w > 0
  sc <- apply(abs(Z[use, , drop = FALSE]), 2, max)
  sc[!(sc > 0)] <- 1
  Zs <- sweep(Z[use, , drop = FALSE], 2, sc, "/")
  pos <- y[use] > 0
  Z0 <- Zs[!pos, , drop = FALSE]
  if (!nrow(Z0) || !any(pos)) return(NULL)
  lp <- lp_cone_support(Zs[pos, , drop = FALSE], Z0, skip_covered = TRUE)
  found <- which(!lp$covered & lp$h > 1e-8)
  if (!length(found)) return(NULL)
  dirs <- unique(lp$d[found, , drop = FALSE])
  n_sep <- apply(dirs, 1, function(v) sum(drop(Z0 %*% v) > 1e-8))
  kx <- ncol(X)
  best <- NULL
  for (q in order(n_sep, decreasing = TRUE)) {
    v <- dirs[q, ]
    th <- nr$theta
    th[kx + seq_along(v)] <- th[kx + seq_along(v)] + 40 / max(drop(Z0 %*% v)) * v / sc
    f <- tryCatch(countreg_zi_newton(X, Z, y, off, w, model, link, list(A = th), maxIter), error = function(e) NULL)
    if (is.null(f) || !is.finite(f$ll) || !(f$ll > nr$ll + 1e-6 * abs(nr$ll))) next
    if (is.null(best) || f$ll > best$ll) {
      best <- f
      dz <- v / sc
      best$direction <- dz / max(abs(dz))
      best$n_separated <- n_sep[[q]]
    }
  }
  best
}

# The inflation equation's checks before fitting (COUNT_SPEC.md, Z1, "The
# checks", step 4), on the indicator of y = 0. Factor levels all at 0 are
# dropped with their rows (inflate_level_all_zero), until none is left; a
# level all positive is rejected (inflate_level_all_positive).
countreg_zi_levels <- function(s, factors, dep) {
  perfect <- list()
  n_perfect <- 0L
  repeat {
    found <- FALSE
    for (v in factors) {
      f <- s$xfac[[v]]
      present <- levels(droplevels(f))
      if (length(present) < 2) next
      for (lev in present) {
        yl <- s$y[f == lev]
        if (all(yl > 0)) rm_reject("inflate_level_all_positive", factor = v, level = lev, n = length(yl), variable = dep)
        if (all(yl == 0)) {
          s$notes[[length(s$notes) + 1]] <- rm_note("inflate_level_all_zero", factor = v, level = lev, n = length(yl),
                                                    variable = dep)
          perfect[[v]] <- c(perfect[[v]], lev)
          n_perfect <- n_perfect + length(yl)
          s <- prep_subset(s, f != lev)
          found <- TRUE
          break
        }
      }
      if (found) break
    }
    if (!found) break
    if (all(s$y == 0)) rm_reject("dep_all_zero", variable = dep)
    if (all(s$y > 0)) rm_reject("zi_no_zeros", variable = dep)
  }
  list(s = s, perfect = perfect, n_perfect = n_perfect)
}

# A column of the identified inflation design that holds a covariate's value
# and separates the zeros from the positive counts, completely or
# quasi-completely: with a = the largest (smallest) value among the zeros and
# b = the smallest (largest) among the positive counts, every zero at or
# above (below) a value and every positive count at or below (above) it
# (inflate_separation_split). Since 1.3.0 every such column is checked, in
# the design's order (EXTENSIONS_SPEC.md, Section 4.4): a covariate's main
# effect on its scale, a product, a square and a level x covariate column.
# An untransformed main effect is named by its covariate, as since 1.0.0;
# any other column also by its label and key (the term form, Section 14,
# W24). Indicator columns are left to the level scan, countreg_zi_levels().
countreg_zi_covariate_split <- function(y, Z, record, labels, dep) {
  zero <- y == 0
  for (key in colnames(Z)) {
    comp <- record$components[[sub("^eq:inflate\\|", "", key)]]
    if (is.null(comp) || !any(comp$form == "value")) next
    x <- Z[, key]
    if (length(unique(x)) < 2) next
    id <- if (nrow(comp) == 1 && comp$transform == "none") list(variable = comp$variable) else
      list(variable = labels[[key]], term = labels[[key]], key = key)
    if (min(x[zero]) >= max(x[!zero])) {
      do.call(rm_reject, c(list("inflate_separation_split"), id,
                           list(direction = "zeros_above", value = max(x[!zero]), dep = dep)))
    }
    if (max(x[zero]) <= min(x[!zero])) {
      do.call(rm_reject, c(list("inflate_separation_split"), id,
                           list(direction = "zeros_below", value = min(x[!zero]), dep = dep)))
    }
  }
  invisible(NULL)
}

# One transformation per covariate, applied in both equations
# (EXTENSIONS_SPEC.md, Sections 4.1 and 4.5; E1): the transformations of the
# count equation's covariates and those of the inflation equation's. When
# every row names a count covariate, the count part is `transforms` itself
# (1.2.1's argument, unchanged). A row whose covariate is in neither
# equation, or a malformed `transforms`, is passed whole to both, so that the
# engine rejects it (bad_argument), as before.
countreg_split_transforms <- function(transforms, covs, inflCovs) {
  if (length(transforms) == 0) return(list(count = transforms, infl = NULL))
  tv <- unlist(transforms)
  nm <- names(tv)
  if (!is.character(tv) || is.null(nm) || anyNA(nm) || !all(nm %in% c(covs, inflCovs))) {
    return(list(count = transforms, infl = transforms))
  }
  list(count = if (all(nm %in% covs)) transforms else as.list(tv[nm %in% covs]), infl = as.list(tv[nm %in% inflCovs]))
}

# The two designs of the zero-inflated model, built in one place for
# countreg_zi_fit() and countreg_zi_plot_context() (EXTENSIONS_SPEC.md,
# Section 4.4): the count equation from covs, factors and modelTerms, then
# the inflation equation from inflCovs, inflFactors and inflModelTerms (NULL:
# the main effects of both boxes, 1.2.1's design), each with the
# transformations of its own covariates. The count design comes first, so a
# log's domain is checked there first (E1-5). `s` is the sample after the
# level scans, `perfect` and `perfect_z` the levels they removed. The
# inflation design's columns and terms are keyed eq:inflate|<key>. Its
# notes of a term (hierarchy, term_variable_missing, cell_empty) carry
# equation = "inflate", so that the layer can name the equation (Section 14,
# W21 to W23); each of its other notes (the factors') joins the count
# design's once, as before. transforms: every covariate's transformation,
# the count equation's first (one per covariate).
countreg_zi_designs <- function(s, data, perfect, perfect_z, covs, factors, inflCovs, inflFactors, modelTerms = NULL,
                                inflModelTerms = NULL, transforms = NULL) {
  tr <- countreg_split_transforms(transforms, covs, inflCovs)
  s$covs <- covs
  s$factors <- factors
  prep <- terms_design(s, data, perfect, modelTerms, tr$count)
  si <- s
  si$covs <- inflCovs
  si$factors <- inflFactors
  si$notes <- list()
  prep_z <- terms_design(si, data, perfect_z, inflModelTerms, tr$infl)
  prep_z$notes <- lapply(prep_z$notes, function(nt) {
    if (nt$code %in% c("hierarchy", "term_variable_missing", "cell_empty")) nt$data$equation <- "inflate"
    nt
  })
  Z <- prep_z$X
  colnames(Z) <- paste0("eq:inflate|", colnames(Z))
  terms_z <- prep_z$terms
  terms_z$key <- paste0("eq:inflate|", terms_z$key)
  notes <- prep$notes
  for (nt in prep_z$notes) {
    if (!any(vapply(notes, identical, TRUE, nt))) notes[[length(notes) + 1]] <- nt
  }
  trx <- prep$record$transforms
  trz <- prep_z$record$transforms
  list(prep = prep, prep_z = prep_z, X = prep$X, Z = Z, terms = prep$terms, terms_z = terms_z, notes = notes,
       transforms = c(trx, trz[setdiff(names(trz), names(trx))]), transforms_count = tr$count)
}

# The terms that carry the diverging direction (COUNT_SPEC.md, Z3, the
# owner's rule): the eigenvector of the smallest eigenvalue of the
# information, scaled by the design's column norms (so that a covariate's
# units do not matter, while a coefficient whose information vanishes keeps
# its small diagonal); the fewest terms whose squared components sum to at
# least 0.9. They are named when there are at most three of them.
# Where several eigenvalues of the scaled information are below 1e-10 (C2c's
# bound), the eigenvector of the smallest is an arbitrary member of that null
# space, which also holds coefficients that are merely flat (those of rows
# already at pi = 0); the direction is then the path from the start to the
# estimate, projected onto the null space, which picks the coefficients that
# diverged. With a one-dimensional null space the two are the same.
countreg_zi_direction <- function(H, norms, keys, delta = NULL) {
  if (is.null(H) || any(!is.finite(H)) || any(!(norms > 0))) return(character(0))
  sc <- 1 / sqrt(norms)
  Hs <- H * outer(sc, sc)
  e <- eigen((Hs + t(Hs)) / 2, symmetric = TRUE)
  null <- which(e$values < 1e-10)
  if (length(null) >= 2 && !is.null(delta) && all(is.finite(delta))) {
    N <- e$vectors[, null, drop = FALSE]
    v <- drop(N %*% crossprod(N, delta / sc))^2
  } else {
    v <- e$vectors[, ncol(Hs)]^2
  }
  if (!(sum(v) > 0)) return(character(0))
  v <- v / sum(v)
  o <- order(v, decreasing = TRUE)
  m <- which(cumsum(v[o]) >= 0.9)[1]
  sel <- keys[o[seq_len(m)]]
  if (length(sel) > 3) character(0) else sel
}

# Per-row E(y) = (1 - pi) mu and its Jacobian rows in theta (no column for
# ln alpha, in which E(y) does not move)
countreg_zi_EJ <- function(X, Z, b, g, off, link, nb) {
  mu <- exp(drop(X %*% b) + off)
  zeta <- drop(Z %*% g)
  pi <- binreg_cdf(zeta, link)
  f <- binreg_pdf(zeta, link)
  E <- (1 - pi) * mu
  list(E = E, J = cbind(X * E, Z * (-f * mu), if (nb) 0), mu = mu, pi = pi, f = f,
       r = if (link == "logit") 1 - 2 * pi else -zeta)
}

# The prediction of the zero-inflated fit for the effects machinery
# (R/terms_effects.R): E(y) = (1 - pi(Z g)) exp(X b + off), the exposure
# averaged at the means (CD10); a variable's derivative takes both
# equations: (1 - pi) mu D_x b - f mu D_z g (1.0.0's two-equation slope with
# D_x b for b_j and D_z g for g_j), its Jacobian in (b, g, ln alpha)
countreg_zi_te_model <- function(theta, kx, kz, off, ebar, link, nb) {
  b <- theta[seq_len(kx)]
  g <- theta[kx + seq_len(kz)]
  offs <- function(st) if (isTRUE(st$means)) log(ebar) else off
  list(
    S = 1L, scales = "",
    pred = function(Xs, w, st = NULL) {
      P <- countreg_zi_EJ(Xs$x, Xs$z, b, g, offs(st), link, nb)
      W <- sum(w)
      list(est = sum(w * P$E) / W, J = matrix(colSums(P$J * w) / W, 1))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      X <- Xs$x
      Z <- Xs$z
      P <- countreg_zi_EJ(X, Z, b, g, offs(st), link, nb)
      dx <- if (is.null(Ds$x)) 0 else drop(Ds$x %*% b)
      dz <- if (is.null(Ds$z)) 0 else drop(Ds$z %*% g)
      d <- (1 - P$pi) * P$mu * dx - P$f * P$mu * dz
      Jb <- X * d
      if (!is.null(Ds$x)) Jb <- Jb + Ds$x * ((1 - P$pi) * P$mu)
      Jg <- Z * (-P$f * P$mu * (dx + P$r * dz))
      if (!is.null(Ds$z)) Jg <- Jg - Ds$z * (P$f * P$mu)
      Jm <- cbind(Jb, Jg, if (nb) 0)
      W <- sum(w)
      list(est = sum(w * d) / W, J = matrix(colSums(Jm * w) / W, 1))
    }
  )
}

# The frequency table under the zero-inflated model (CD5's cap): the average
# Pr(y = k), k < K, and Pr(y >= K) = 1 - their sum, with delta-method SEs
countreg_zi_freq_table <- function(X, Z, theta, off, y, w, model, link, V) {
  kx <- ncol(X)
  kz <- ncol(Z)
  b <- theta[seq_len(kx)]
  g <- theta[kx + seq_len(kz)]
  nb <- model == "zinb"
  mu <- exp(drop(X %*% b) + off)
  zeta <- drop(Z %*% g)
  pi <- binreg_cdf(zeta, link)
  f <- binreg_pdf(zeta, link)
  W <- sum(w)
  K <- countreg_freq_cap(y, w)
  if (nb) {
    alpha <- exp(theta[[kx + kz + 1]])
    m <- 1 / alpha
  }
  rows <- list()
  p_sum <- 0
  J_sum <- 0
  for (j in 0:K) {
    if (j < K) {
      if (nb) {
        pc <- stats::dnbinom(j, size = m, mu = mu)
        de <- (j - mu) / (1 + alpha * mu)
        da <- (log1p(alpha * mu) - (digamma(j + m) - digamma(m))) / alpha + de
      } else {
        pc <- stats::dpois(j, mu)
        de <- j - mu
        da <- 0 * mu
      }
      if (j == 0) {
        pk <- pi + (1 - pi) * pc
        jb <- (1 - pi) * pc * de
        jg <- f * (1 - pc)
        ja <- (1 - pi) * pc * da
      } else {
        pk <- (1 - pi) * pc
        jb <- (1 - pi) * pc * de
        jg <- -f * pc
        ja <- (1 - pi) * pc * da
      }
      Jj <- c(colSums(X * (w * jb)), colSums(Z * (w * jg)), if (nb) sum(w * ja)) / W
      pj <- sum(w * pk) / W
      p_sum <- p_sum + pj
      J_sum <- J_sum + Jj
      obs <- sum(w[y == j]) / W
      label <- as.character(j)
    } else {
      pj <- 1 - p_sum
      Jj <- -J_sum
      obs <- sum(w[y >= j]) / W
      label <- paste0(j, "+")
    }
    rows[[length(rows) + 1]] <- data.frame(count = label, k = j, or_more = j == K, observed = obs,
                                           n = sum(if (j < K) y == j else y >= j), predicted = pj,
                                           se = sqrt(max(drop(t(Jj) %*% V %*% Jj), 0)), stringsAsFactors = FALSE)
  }
  list(table = do.call(rbind, rows), K = K)
}

# The full boundary pi -> 0 (COUNT_SPEC.md, Section 9, Z1, step 6, as
# settled after Z3): the fit without zero inflation, reported as CD9 reports
# the Poisson fit at alpha = 0. It is phase 1's countreg_fit() on the rows of
# the zero-inflated sample (`rows`, after listwise deletion over both
# equations' variables and the weight steps; phase 1 drops the count
# equation's levels all at 0 itself), with that sample's row counts and
# notes, the inflation equation's rows blank (omit_reason "pi_boundary"),
# and the Zero Inflation statistics at pi = 0: LR 0, its chi-bar-squared(01)
# p 1 for intercept-only inflation and NA otherwise. lr_alpha is the reported
# model's own, NB2 against Poisson. The note inflation_boundary is INFO.
countreg_zi_boundary_fit <- function(data, rows, dep, covs, factors, exposure, offset, model, fit_model, seType, cluster,
                                     weights, ciWidth, maxIter, sample_notes, s, terms_z, inflLink, kz,
                                     modelTerms = NULL, transforms = NULL, opts = list()) {
  out <- countreg_fit(data[rows, , drop = FALSE], dep, covs, factors, exposure = exposure, offset = offset,
                      model = if (model == "zip") "poisson" else "nb2", seType = seType, cluster = cluster,
                      weights = weights, ciWidth = ciWidth, maxIter = maxIter, modelTerms = modelTerms,
                      transforms = transforms, cme = opts$cme, cmeDiff = isTRUE(opts$cmeDiff),
                      turningPoints = isTRUE(opts$turningPoints), termTests = isTRUE(opts$termTests),
                      varTests = isTRUE(opts$varTests))
  icons <- kz == 1
  f <- out$fit
  f$n_dropped <- s$n_dropped
  f$n_negative_weights <- s$n_negative_weights
  f$n_zero_weights <- s$n_zero_weights
  f$zero_inflated <- TRUE
  f$inflation_boundary <- TRUE
  f$link <- inflLink
  f$k_inflate <- kz
  f$n_perfect_inflate <- 0L
  f$ll0_source <- 2L
  f$ll_plain <- f$ll
  f$n_params_plain <- f$n_params
  f$aic_plain <- f$aic
  f$bic_plain <- f$bic
  f$zeros_obs <- out$freq$table$observed[1]
  f$zeros_plain <- out$freq$table$predicted[1]
  f$zeros_zi <- out$freq$table$predicted[1]
  f$pi_bar <- 0
  f$pi_bar_se <- NA_real_
  f$lr_zi <- 0
  f$lr_zi_p <- if (icons) 1 else NA_real_
  f$inflate_intercept_only <- icons
  f$kappa <- NA_real_
  f$start <- NA_character_
  f$ll_starts <- c(A = NA_real_, B = NA_real_)
  f$status_starts <- c(A = NA_character_, B = NA_character_)
  f$starts_differ <- FALSE
  out$fit <- f

  coefs <- out$coefs
  coefs$equation <- "count"
  tz <- terms_z
  zrows <- data.frame(key = tz$key, label = tz$label, type = tz$type, variable = tz$variable, level = tz$level,
                      equation = "inflate", estimate = NA_real_, se = NA_real_, z = NA_real_, p = NA_real_,
                      lower = NA_real_, upper = NA_real_, omitted = TRUE,
                      omit_reason = ifelse(is.na(tz$omit_reason), "pi_boundary", tz$omit_reason), stringsAsFactors = FALSE)
  coefs <- rbind(coefs[names(zrows)], zrows)
  rownames(coefs) <- NULL
  out$coefs <- coefs

  out$notes <- c(sample_notes, out$notes,
                 list(rm_note("inflation_boundary", variable = dep, model = fit_model, predictors = kz > 1)))
  # the fit's positions index data[rows, ]: mapped back to data's
  # (IMPROVEMENTS_SPEC.md, Section 5.5, ambiguous mapping 2)
  out$positions <- as.integer(rows[out$positions])
  out
}

# The zero-inflated fit (COUNT_SPEC.md, Section 9, Z1), called by
# countreg_fit() with its checked arguments. Returns the object of
# countreg_fit(), its coefficient table with both equations (column
# equation: "count" or "inflate"; the inflation rows keyed eq:inflate|<key>)
# and the fit's zero-inflation statistics.
countreg_zi_fit <- function(data, dep, covs, factors, exposure, offset, model, seType, cluster, weights, ciWidth,
                            maxIter, inflCovs, inflFactors, inflLink, modelTerms = NULL, transforms = NULL, opts = list(),
                            inflModelTerms = NULL, ziScore = FALSE) {
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  ev <- if (!is.null(exposure)) exposure else offset
  all_covs <- unique(c(covs, inflCovs))
  all_factors <- unique(c(factors, inflFactors))
  extra <- if (!is.null(ev) && !(ev %in% all_covs)) ev else character(0)
  # The data's row numbers ride through the listwise deletion as one more
  # extra column, for the fit without inflation at the full boundary
  rid <- ".rm_zi_row"
  while (rid %in% names(data)) rid <- paste0(rid, "_")
  data_r <- data
  data_r[[rid]] <- seq_len(nrow(data))
  s <- prep_sample(data_r, dep, c(all_covs, extra, rid), all_factors, cluster, clustered, weights, dep_type = "raw")
  rows_sample <- s$xcov[[rid]]
  # the same deletion, so the same rows as the sample's data positions
  # (IMPROVEMENTS_SPEC.md, Section 5.5, ambiguous mapping 2)
  stopifnot(identical(rows_sample, as.numeric(s$rows)))
  s$xcov[[rid]] <- NULL
  sample_notes <- s$notes
  outcome <- countreg_outcome(s$y, dep, "nb2")
  s$y <- outcome$y
  if (all(s$y > 0)) rm_reject("zi_no_zeros", variable = dep)
  if (!is.null(exposure)) countreg_offset(s$xcov[[exposure]], exposure, NULL, s$n)

  # The count equation's factor levels all at 0 (CD6, step 1), then the
  # inflation equation's (Z1, step 4)
  s$covs <- covs
  s$factors <- factors
  pl <- countreg_perfect_levels(s, dep)
  s <- pl$s
  if (all(s$y > 0)) rm_reject("zi_no_zeros", variable = dep)
  zl <- countreg_zi_levels(s, inflFactors, dep)
  s <- zl$s

  # The designs (EXTENSIONS_SPEC.md, Section 4.4)
  dz <- countreg_zi_designs(s, data, pl$perfect, zl$perfect, covs, factors, inflCovs, inflFactors, modelTerms,
                            inflModelTerms, transforms)
  prep <- dz$prep
  prep_z <- dz$prep_z
  y <- prep$y
  n <- prep$n
  X <- dz$X
  Z <- dz$Z
  terms <- dz$terms
  terms_z <- dz$terms_z
  notes <- dz$notes
  off <- countreg_offset(if (!is.null(ev)) s$xcov[[ev]] else NULL, exposure, offset, n)
  w <- if (weighted) prep$w else rep(1, n)
  sum_w <- if (weighted) sum(w) else NA_real_

  cc <- collinear_columns(X * sqrt(w), prep$col_keys)
  cz <- collinear_columns(Z * sqrt(w), colnames(Z))
  collinear <- c(cc$collinear, cz$collinear)
  if (length(cc$collinear) > 0) terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
  if (length(cz$collinear) > 0) terms_z$omit_reason[match(cz$collinear, terms_z$key)] <- "collinear"
  if (length(collinear) > 0) notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = collinear)
  kx <- cc$k
  kz <- cz$k
  k_all <- kx + kz + (model == "zinb")
  if (n - k_all < 1) rm_reject("too_few_observations", n = n, k = k_all)

  G <- NA_integer_
  if (clustered) {
    G <- length(unique(prep$g))
    if (G < 2) rm_reject("too_few_clusters", G = G)
    if (G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)
  }
  X1 <- X[, sort(cc$idx), drop = FALSE]
  Z1 <- Z[, sort(cz$idx), drop = FALSE]
  id_x <- colnames(X1)
  id_z <- colnames(Z1)

  # The count equation's null space (CD6, steps 0 and 2), then the
  # inflation equation's covariate splits (Z1, step 4), on every column that
  # holds a covariate's value
  dim <- countreg_nullspace_check(X1, y, terms)
  countreg_zi_covariate_split(y, Z1, prep_z$record, stats::setNames(terms_z$label, terms_z$key), dep)

  # The fits: without inflation, ZIP (for ZINB also the model at alpha = 0
  # and the comparison of the LR test of alpha), and ZINB
  fit_zi <- function(mdl, Xm, Zm, pl) {
    countreg_zi_newton(Xm, Zm, y, off, w, mdl, inflLink, countreg_zi_starts(Xm, Zm, y, w, inflLink, pl, mdl), maxIter)
  }
  identified <- function(f) f$status == "converged" && is.finite(f$kappa_end) && f$kappa_end <= 1e14 &&
    all(is.finite(f$rel_info)) && min(f$rel_info) >= 1e-10
  pi_max <- function(f, Zm, kxm) max(binreg_cdf(drop(Zm %*% f$theta[kxm + seq_len(ncol(Zm))]), inflLink))
  plain_zip <- countreg_plain_fit(X1, y, off, w, "zip", maxIter)
  zip <- fit_zi("zip", X1, Z1, plain_zip)
  alpha_boundary <- FALSE
  if (model == "zip") {
    nr <- zip
    plain <- plain_zip
  } else {
    plain <- countreg_plain_fit(X1, y, off, w, "zinb", maxIter)
    nr <- fit_zi("zinb", X1, Z1, plain)
    la <- nr$theta[[kx + kz + 1]]
    if ((nr$status != "converged" || la < -20 || !identified(nr)) &&
        zip$status == "converged" && nr$ll <= zip$ll + 1e-10 * abs(zip$ll)) {
      alpha_boundary <- TRUE
      nr <- zip
      plain <- plain_zip
      notes[[length(notes) + 1]] <- rm_note("alpha_boundary", variable = dep, zero_inflated = TRUE)
    }
  }
  fit_model <- if (alpha_boundary) "zip" else model

  # After the fit (Z1, step 6): pi -> 0 for every row, where no inflation
  # level was omitted as all at 0 (whose rows have pi = 1): the fit without
  # inflation is reported, as CD9's alpha boundary; then a direction along
  # which the likelihood keeps rising (C2b: the equilibrated information's
  # condition number above 1e14 or the information singular; C2c: some
  # parameter's relative information below 1e-10), named by
  # countreg_zi_direction(); then the Hessian check; then the ridge search
  # and the separation search
  th_keys <- c(id_x, id_z, if (fit_model == "zinb") "lnalpha")
  lab <- function(k) {
    if (k == "lnalpha") return("ln alpha")
    if (startsWith(k, "eq:inflate|")) return(terms_z$label[match(k, terms_z$key)])
    terms$label[match(k, terms$key)]
  }
  if (zl$n_perfect == 0 && pi_max(nr, Z1, kx) < 1e-8 && nr$ll <= plain$ll + 1e-8 * abs(plain$ll)) {
    out <- countreg_zi_boundary_fit(data, rows_sample, dep, covs, factors, exposure, offset, model, fit_model, seType,
                                    cluster, weights, ciWidth, maxIter, sample_notes, s, terms_z, inflLink, kz,
                                    modelTerms, dz$transforms_count, opts)
    if (ziScore) {
      zs <- countreg_ziscore_zi(weighted, seType, y, X1, off, Z1, prep_z$record, terms_z, maxIter, dep)
      out$notes <- c(out$notes, zs$notes)
      out$ziscore <- zs$ziscore
    }
    return(out)
  }
  if (!identified(nr)) {
    # C2c at the estimate however Newton stopped, or C2b where Newton
    # converged; an information that is singular or not positive definite
    # where Newton stopped short (at the start, with maxIter = 0) is not
    # evidence of a diverging direction, and gives not_converged
    c2c <- any(is.finite(nr$rel_info) & abs(nr$rel_info) < 1e-10)
    if (c2c || (nr$status == "converged" && !(is.finite(nr$kappa_end) && nr$kappa_end <= 1e14))) {
      dirn <- countreg_zi_direction(nr$H, nr$norms, th_keys, nr$theta - nr$theta_start)
      count_only <- length(dirn) > 0 && !any(startsWith(dirn, "eq:inflate|") | dirn == "lnalpha")
      if (count_only && dim >= 2) {
        rm_reject("separation_combination", keys = dirn, labels = terms$label[match(dirn, terms$key)], n = NA_integer_,
                  equation = "count")
      }
      rm_reject("inflation_not_identified", keys = dirn, labels = unname(vapply(dirn, lab, "")), variable = dep,
                kappa = nr$kappa_end, min_rel_info = min(nr$rel_info), status = nr$status)
    }
    rm_reject("not_converged", iterations = nr$iterations, status = nr$status)
  }
  min_eigen <- min(eigen(nr$H * outer(nr$eq$s, nr$eq$s), symmetric = TRUE, only.values = TRUE)$values)
  if (!(min_eigen > 0)) rm_reject("not_converged", iterations = nr$iterations, status = "singular")
  # A higher point than the identified fit: the supremum lies where some
  # inflation coefficients diverge, so no maximum is attained, named by the
  # same rule on the path from the fit to that point
  rg <- countreg_zi_ridge(nr, X1, Z1, y, off, w, fit_model, inflLink, maxIter)
  if (!is.null(rg)) {
    dirn <- countreg_zi_direction(rg$H, rg$norms, th_keys, rg$theta - nr$theta)
    rm_reject("inflation_not_identified", keys = dirn, labels = unname(vapply(dirn, lab, "")), variable = dep,
              kappa = rg$kappa_end, min_rel_info = min(rg$rel_info), status = rg$status, ll = nr$ll, ll_ridge = rg$ll,
              ridge_key = th_keys[[rg$from[["j"]]]], ridge_value = rg$from[["value"]], search = "ridge")
  }
  # The same along a direction that separates some zeros from every
  # positive count
  sp <- countreg_zi_separation(nr, X1, Z1, y, off, w, fit_model, inflLink, maxIter)
  if (!is.null(sp)) {
    dirn <- countreg_zi_direction(sp$H, sp$norms, th_keys, sp$theta - nr$theta)
    rm_reject("inflation_not_identified", keys = dirn, labels = unname(vapply(dirn, lab, "")), variable = dep,
              kappa = sp$kappa_end, min_rel_info = min(sp$rel_info), status = sp$status, ll = nr$ll, ll_ridge = sp$ll,
              search = "separation", n_separated = sp$n_separated, direction = setNames(sp$direction, id_z))
  }

  # The variance of theta = (b, g[, ln alpha])
  theta <- setNames(nr$theta, th_keys)
  Hinv <- nr$Hinv
  S <- nr$state$S
  V <- switch(seType,
    oim = Hinv,
    robust = n / (n - 1) * (Hinv %*% crossprod(S) %*% Hinv),
    cluster = G / (G - 1) * (Hinv %*% crossprod(rowsum(S, prep$g)) %*% Hinv)
  )
  dimnames(V) <- list(th_keys, th_keys)
  z_crit <- stats::qnorm(1 - (1 - ciWidth / 100) / 2)

  # The coefficient table: the count equation's rows, then the inflation
  # equation's (equation "count" or "inflate")
  coef_table <- function(tm, ids, eqn) {
    tm$omitted <- !is.na(tm$omit_reason)
    est <- match(tm$key, ids)
    est[tm$omitted] <- NA
    bb <- theta[ids][est]
    se <- sqrt(diag(V))[ids][est]
    zz <- bb / se
    data.frame(key = tm$key, label = tm$label, type = tm$type, variable = tm$variable, level = tm$level,
               equation = eqn, estimate = unname(bb), se = unname(se), z = unname(zz),
               p = unname(2 * stats::pnorm(-abs(zz))), lower = unname(bb - z_crit * se), upper = unname(bb + z_crit * se),
               omitted = tm$omitted, omit_reason = tm$omit_reason, stringsAsFactors = FALSE)
  }
  coefs_x <- coef_table(terms, id_x, "count")
  coefs <- rbind(coefs_x, coef_table(terms_z, id_z, "inflate"))
  rownames(coefs) <- NULL

  # The dispersion (ZINB), as phase 1's (D4)
  dispersion <- NULL
  alpha <- NA_real_
  if (model == "zinb") {
    if (alpha_boundary) {
      alpha <- 0
      dispersion <- data.frame(key = c("lnalpha", "alpha"), estimate = c(NA, 0), se = NA_real_, lower = NA_real_,
                               upper = NA_real_, stringsAsFactors = FALSE)
    } else {
      la <- theta[["lnalpha"]]
      sla <- sqrt(V["lnalpha", "lnalpha"])
      alpha <- exp(la)
      dispersion <- data.frame(key = c("lnalpha", "alpha"), estimate = c(la, alpha), se = c(sla, alpha * sla),
                               lower = c(la - z_crit * sla, exp(la - z_crit * sla)),
                               upper = c(la + z_crit * sla, exp(la + z_crit * sla)), stringsAsFactors = FALSE)
    }
  }

  # Margins on E(y) through the records of both designs, each with its terms
  # (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9; R/terms_effects.R;
  # EXTENSIONS_SPEC.md, Section 4.6): the model's variables are those of
  # either equation's terms, the count equation's first; the transformations
  # are both equations' (one per covariate)
  factor_levels <- ols_factor_levels(data, all_factors)
  ref_levels <- c(prep$reference_levels, prep_z$reference_levels[setdiff(names(prep_z$reference_levels), names(prep$reference_levels))])
  ids_plain <- c(id_x, sub("^eq:inflate\\|", "", id_z))
  zplain <- function(k) sub("^eq:inflate\\|", "", k)
  mvx <- te_model_vars(prep$record, covs, factors)
  mvz <- te_model_vars(prep_z$record, inflCovs, inflFactors)
  m_covs <- c(mvx$covs, setdiff(mvz$covs, mvx$covs))
  m_factors <- all_factors[all_factors %in% c(mvx$factors, mvz$factors)]
  has_terms <- te_has_terms(prep$record) || te_has_terms(prep_z$record)
  rec_x <- prep$record
  rec_x$transforms <- dz$transforms
  rec_eff <- list(terms = rbind(prep$record$terms[c("key", "kind")], prep_z$record$terms[c("key", "kind")]),
                  transforms = dz$transforms)
  Z1p <- Z1
  colnames(Z1p) <- zplain(id_z)
  ctx <- te_context(list(x = list(record = prep$record, keys = id_x, X = X1),
                         z = list(record = prep_z$record, keys = zplain(id_z), X = Z1p)),
                    s$xcov, s$xfac, w, nonid = list(x = te_nonid(terms), z = zplain(te_nonid(terms_z))))
  ebar <- sum(w * exp(off)) / sum(w)
  zmodel <- countreg_zi_te_model(theta, kx, kz, off, ebar, inflLink, fit_model == "zinb")
  finfo <- te_factor_info(ctx, m_factors, ref_levels)
  present <- lapply(finfo, function(fi) fi$present)
  st_data <- te_state_data(ctx)
  st_means <- te_state_means(ctx)
  Vt <- V
  K <- length(theta)
  ame <- te_items_scale(te_effect_items(ctx, zmodel, st_data, m_covs, finfo), 1, K)
  mem <- te_items_scale(te_effect_items(ctx, zmodel, st_means, m_covs, finfo), 1, K)
  pm <- te_items_scale(te_pm_items(ctx, zmodel, st_data, finfo), 1, K)
  ame_t <- binreg_delta_table(ame$est, ame$J, Vt, z_crit)
  mem_t <- binreg_delta_table(mem$est, mem$J, Vt, z_crit)
  pm_t <- binreg_delta_table(pm$est, pm$J, Vt, z_crit)
  des_m <- te_design(ctx, st_means)
  mem_at <- c(des_m$x[1, ], setNames(des_m$z[1, ], id_z))
  terms_zp <- terms_z
  terms_zp$key <- zplain(terms_zp$key)
  terms_all <- rbind(terms, terms_zp[!(terms_zp$key %in% terms$key), ])
  slope_rows <- te_effect_rows(terms_all, rec_eff, m_covs, m_factors, factor_levels, present, ref_levels, NULL)
  perfect_all <- pl$perfect
  for (v in names(zl$perfect)) perfect_all[[v]] <- c(perfect_all[[v]], zl$perfect[[v]])
  pm_rows <- te_level_rows(m_factors, factor_levels, terms_all, ref_levels, perfect_all, ids_plain, present)
  for (blk in list(list("ame", ame$blank), list("mem", mem$blank), list("pred_margins", pm$blank))) {
    if (length(blk[[2]])) notes[[length(notes) + 1]] <- rm_note("effect_not_identified", block = blk[[1]], items = blk[[2]])
  }
  # The conditional effects, turning points (in the count equation) and the
  # tests: a term's columns in the count equation, a variable's in both
  # (X1-I); LR under oim from the restricted zero-inflated fit, failing
  # locally (standing rule 9), Wald otherwise
  lr_refit <- function(idx) {
    keep <- setdiff(seq_along(theta), idx)
    Xr <- X1[, keep[keep <= kx], drop = FALSE]
    Zr <- Z1[, keep[keep > kx & keep <= kx + kz] - kx, drop = FALSE]
    plain_r <- countreg_plain_fit(Xr, y, off, w, fit_model, maxIter)
    f <- tryCatch(fit_zi(fit_model, Xr, Zr, plain_r), error = function(e) NULL)
    if (is.null(f) || !identified(f)) NULL else f$ll
  }
  # The conditional effects and the count equation's turning points
  # (te_extras(), with both equations' transformations for a moderator's
  # values); then the tests, here, since they take both equations
  opts_x <- opts
  opts_x$termTests <- FALSE
  opts_x$varTests <- FALSE
  ex <- te_extras(ctx, zmodel, rec_x, opts_x, m_covs, m_factors, finfo, theta, V, z_crit,
                  tp_b = theta[id_x], tp_V = V[id_x, id_x, drop = FALSE])
  notes <- c(notes, ex$notes)
  extra <- ex$extra
  # An inflation-equation square has no turning point (decision 5; D-13)
  if (isTRUE(opts$turningPoints)) {
    zt <- prep_z$record$terms
    for (i in which(zt$kind == "square")) {
      notes[[length(notes) + 1]] <- rm_note("turning_point_inflation", variable = zt$variables[[i]][1], label = zt$label[i])
    }
  }
  test_type <- if (seType == "oim") "lr" else "wald"
  zk <- zplain(id_z)
  # Tests of Model Terms (Section 4.7; E4): the count equation's terms, then
  # every term of the inflation equation, its main effects included, keyed
  # eq:inflate|<term key>, with the column equation ("count", "inflate")
  if (isTRUE(opts$termTests)) {
    sets <- lapply(te_term_sets(prep$record, id_x), function(k) match(k, names(theta)))
    # (an inflation equation of the intercept alone has no term: no row;
    # Y4 found the empty case unguarded)
    zsets <- lapply(te_term_sets(prep_z$record, zk), function(k) match(paste0("eq:inflate|", k), names(theta)))
    if (length(zsets) > 0) names(zsets) <- paste0("eq:inflate|", names(zsets))
    zlabels <- te_term_labels(prep_z$record)
    if (length(zlabels) > 0) names(zlabels) <- paste0("eq:inflate|", names(zlabels))
    tt <- te_test_table(c(sets, zsets), c(te_term_labels(prep$record), zlabels), theta, V, test_type, lr_refit, nr$ll,
                        block = "terms")
    if (!is.null(tt$table)) tt$table$equation <- ifelse(startsWith(tt$table$key, "eq:inflate|"), "inflate", "count")
    extra$term_tests <- tt$table
    notes <- c(notes, tt$notes)
  }
  # Tests of Each Variable (Section 4.7; E2): every variable of either
  # equation's terms, in the AME tables' order, on all its identified
  # columns in both equations (X1-I); an inflation-only variable on its
  # inflation columns
  vars_of <- function(rec) unique(unlist(rec$terms$variables[rec$terms$kind != "intercept"]))
  cols_of <- function(rec, keys, v) keys[vapply(keys, function(k) v %in% rec$components[[k]]$variable, TRUE)]
  if (isTRUE(opts$varTests)) {
    vt_vars <- c(m_covs, m_factors)
    vt_vars <- vt_vars[vt_vars %in% c(vars_of(prep$record), vars_of(prep_z$record))]
    sets <- lapply(vt_vars, function(v) {
      kz <- cols_of(prep_z$record, zk, v)
      c(match(cols_of(prep$record, id_x, v), names(theta)), if (length(kz)) match(paste0("eq:inflate|", kz), names(theta)))
    })
    names(sets) <- vt_vars
    vt <- te_test_table(sets, stats::setNames(as.list(vt_vars), vt_vars), theta, V, test_type, lr_refit, nr$ll,
                        block = "variables")
    extra$var_tests <- vt$table
    notes <- c(notes, vt$notes)
  }
  if (has_terms) extra$mem_means <- te_mem_means(ctx, m_covs, m_factors)
  if (te_has_products(prep$record)) notes[[length(notes) + 1]] <- rm_note("ratio_product")
  # The variables tests' footnotes, from the two records: a variable with
  # columns in both equations, and one with columns in the inflation
  # equation only (W19)
  if (isTRUE(opts$varTests) && !is.null(extra$var_tests)) {
    colvars <- function(rec) unique(unlist(lapply(rec$components[rec$columns$kind != "intercept"], `[[`, "variable")))
    vx <- colvars(prep$record)
    vz <- colvars(prep_z$record)
    both <- extra$var_tests$key %in% intersect(vx, vz)
    if (any(both)) notes[[length(notes) + 1]] <- rm_note("var_tests_both_equations", variables = extra$var_tests$key[both])
    only <- extra$var_tests$key %in% setdiff(vz, vx)
    if (any(only)) notes[[length(notes) + 1]] <- rm_note("var_tests_inflation_only", variables = extra$var_tests$key[only])
  }
  # The frequency table and the average pi
  freq <- countreg_zi_freq_table(X1, Z1, theta, off, y, w, fit_model, inflLink, V)
  W <- sum(w)
  zeta <- drop(Z1 %*% theta[id_z])
  pi_i <- binreg_cdf(zeta, inflLink)
  J_pi <- c(rep(0, kx), colSums(Z1 * (w * binreg_pdf(zeta, inflLink))) / W, if (fit_model == "zinb") 0)
  pi_bar <- sum(w * pi_i) / W
  pi_bar_se <- sqrt(max(drop(t(J_pi) %*% V %*% J_pi), 0))

  # ll_0: the count equation's constant only and the same inflation equation;
  # the constant-only fit without inflation where that fit fails or is lower
  X0 <- X1[, "intercept", drop = FALSE]
  plain0 <- countreg_plain_fit(X0, y, off, w, fit_model, maxIter)
  zi0 <- tryCatch(fit_zi(fit_model, X0, Z1, plain0), error = function(e) NULL)
  ok0 <- !is.null(zi0) && identified(zi0) && !(pi_max(zi0, Z1, 1) < 1e-8 && zi0$ll <= plain0$ll + 1e-8 * abs(plain0$ll))
  if (ok0 && zi0$ll >= plain0$ll) {
    ll0 <- zi0$ll
    ll0_source <- 1L
  } else {
    # the fallback without inflation, used only when it converged (R3, N7)
    ll0 <- if (isTRUE(plain0$converged)) plain0$ll else NA_real_
    ll0_source <- 2L
    if (is.na(ll0)) notes[[length(notes) + 1]] <- rm_note("ll0_unavailable")
  }
  ll <- nr$ll
  b_count <- theta[id_x]
  mt <- binreg_model_test(seType, b_count, V[id_x, id_x, drop = FALSE], ll, ll0)
  if (!is.null(mt$note)) notes[[length(notes) + 1]] <- mt$note
  # Z1's Choices 6, decided by Z3's Monte Carlo (at most 0.4% of the fits of
  # any design): an INFO note when both starts converged to different maxima
  if (isTRUE(nr$starts_differ)) {
    notes[[length(notes) + 1]] <- rm_note("starts_differ", ll = nr$ll, ll_starts = unname(nr$ll_starts), start = nr$start)
  }
  n_params <- length(theta)
  # The LR test against the model without inflation needs that fit to have
  # converged (R3, N7); otherwise it is blank, with a footnote
  lr_zi <- if (isTRUE(plain$converged)) max(2 * (ll - plain$ll), 0) else NA_real_
  if (is.na(lr_zi)) notes[[length(notes) + 1]] <- rm_note("zi_lr_unavailable")
  icons <- kz == 1
  lr_zinb_zip <- NA_real_
  if (model == "zinb") lr_zinb_zip <- if (alpha_boundary) 0 else if (identified(zip)) max(2 * (ll - zip$ll), 0) else NA_real_
  E <- (1 - pi_i) * exp(drop(X1 %*% theta[id_x]) + off)

  fit <- list(
    n = n, n_dropped = prep$n_dropped, n_negative_weights = prep$n_negative_weights,
    n_zero_weights = prep$n_zero_weights, n_perfect = pl$n_perfect, n_perfect_inflate = zl$n_perfect, k = kx, k_inflate = kz,
    model = if (model == "zip") "poisson" else "nb2", se_type = seType, zero_inflated = TRUE, link = inflLink,
    ll = ll, ll0 = ll0, ll0_source = ll0_source, r2_mcfadden = 1 - ll / ll0,
    chi2 = mt$chi2, chi2_df = mt$df, chi2_p = mt$p, chi2_type = mt$type,
    aic = -2 * ll + 2 * n_params, bic = -2 * ll + n_params * log(n), n_params = n_params,
    deviance = NA_real_, pearson = NA_real_, gof_df = NA_real_, deviance_p = NA_real_, pearson_p = NA_real_,
    ll_plain = plain$ll, n_params_plain = plain$n_params,
    aic_plain = -2 * plain$ll + 2 * plain$n_params, bic_plain = -2 * plain$ll + plain$n_params * log(n),
    zeros_obs = sum(w * (y == 0)) / W, zeros_plain = sum(w * plain$p0) / W, zeros_zi = freq$table$predicted[1],
    pi_bar = pi_bar, pi_bar_se = pi_bar_se,
    lr_zi = lr_zi, lr_zi_p = if (!icons || is.na(lr_zi)) NA_real_ else if (lr_zi == 0) 1 else stats::pchisq(lr_zi, 1, lower.tail = FALSE) / 2,
    inflate_intercept_only = icons,
    lr_alpha = lr_zinb_zip,
    lr_alpha_p = if (is.na(lr_zinb_zip)) NA_real_ else if (lr_zinb_zip == 0) 1 else stats::pchisq(lr_zinb_zip, 1, lower.tail = FALSE) / 2,
    alpha = alpha, boundary = alpha_boundary, alpha_score0 = NA_real_,
    n_clusters = G, sum_w = sum_w, weighted = weighted, ci_width = ciWidth, z_crit = z_crit,
    exposure = if (is.null(exposure)) NA_character_ else exposure, offset = if (is.null(offset)) NA_character_ else offset,
    integer = TRUE, reference_levels = ref_levels,
    iterations = nr$iterations, criterion = nr$criterion, roundoff = FALSE, min_eigen = min_eigen,
    kappa = nr$kappa_end, nullspace_dim = dim, separation = NULL,
    start = nr$start, ll_starts = nr$ll_starts, status_starts = nr$status_starts, starts_differ = nr$starts_differ
  )

  # The score test (EXTENSIONS_SPEC.md, Sections 6.3 and 6.5): this
  # analysis's rows, its identified inflation design and its fit without
  # inflation; a rejected zero-inflated fit has stopped above (D-8)
  zs <- if (ziScore) countreg_ziscore_zi(weighted, seType, y, X1, off, Z1, prep_z$record, terms_z, maxIter, dep)
  if (ziScore) notes <- c(notes, zs$notes)

  structure(
    c(list(
      coefs = coefs,
      irr = binreg_odds_ratios(coefs_x),
      dispersion = dispersion,
      ame = te_mark_blank(binreg_fill_rows(slope_rows, ame_t$table), ame$blank),
      mem = te_mark_blank(binreg_fill_rows(slope_rows, mem_t$table), mem$blank),
      mem_at = mem_at,
      pred_margins = te_mark_blank(binreg_fill_rows(pm_rows, pm_t$table), pm$blank),
      freq = freq,
      outcome_summary = countreg_outcome_summary(y, w, weighted, if (!is.null(exposure)) exp(off) else NULL),
      fit = fit,
      vcov = V, ame_vcov = ame_t$vcov, mem_vcov = mem_t$vcov, pm_vcov = pm_t$vcov,
      fitted = unname(E), notes = notes
    ), extra, if (ziScore) list(ziscore = zs$ziscore), list(positions = s$rows)),
    class = "raidermetrics_countreg"
  )
}
