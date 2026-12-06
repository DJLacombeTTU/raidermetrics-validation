# countreg_ziscore.R
#
# The score test for zero inflation in Negative Binomial Regression
# (EXTENSIONS_SPEC.md, Section 6; the owner's S0-1 to S0-8 and S0-e,
# 2026-11-21; decision 17), from S0's derivation (S0 report, Section 1.1):
# the model without inflation tested against a zero-inflated model whose
# probability of an excess zero is linear in the inflation predictors, pi_i =
# z_i'g (an identity link, so g = 0 is interior and the test two-sided).
# Only the model without inflation is fitted. Base R only: no jmvcore
# (CLAUDE.md, hard rule 6); codes and numbers, never text.
#
# Row i, with the baseline's P(y = 0) f0_i: the score at g = 0 is
# s_i = 1{y_i = 0}/f0_i - 1, U = sum z_i s_i (z_i the candidate row, a
# leading 1); every information block is expected:
#   I_gg = sum (1 - f0_i)/f0_i z_i z_i'
#   I_gt = sum z_i (d log f0_i / d(eta, theta))', with x_i in the eta part
#   I_tt the baseline's expected information:
#     NB2 (theta = ln alpha, m = 1/alpha): I_bb = sum mu/(1 + alpha mu) x x',
#       I_ba = 0, I_aa,i = m^2 E[S2] - mu/(1 + alpha mu), S2 = sum_{j<y} (m + j)^-2
#     NB1 (Var = (1 + delta) mu, theta = ln delta, r = mu/delta, c = log(1 + delta)):
#       J_i = r^2 E[S2] with S2 = sum_{j<y} (r + j)^-2; I_ee = J,
#       I_ed = r delta/(1 + delta) - J, I_dd = J - r delta/(1 + delta)
#   E[S2] in Lawless's survival form, sum_j (size + j)^-2 P(Y > j), over j
#   up to where the upper tail is below 1e-17 (S0, Section 3.3)
# V = I_gg - I_gt I_tt^-1 I_tg; LM = U'V^-1 U ~ chi2(q), q the candidate
# columns with the intercept; z(intercept) = U_1/sqrt(V_11); the one-step
# g~ = V^-1 U, its z = g~/sqrt(diag(V^-1)); a term with columns S has
# W_S = g~_S' [(V^-1)_SS]^-1 g~_S ~ chi2(|S|) (S0-7).
# The baseline (S0-2): NB2, the analysis's model, and NB1, fitted here by
# Newton on its analytic derivatives from the Poisson fit; the one with the
# larger log likelihood (NB2 on a tie). The guard's statistics (Section
# 6.7): n0, E0 = sum f0, the largest leverage h_max (h_i = (1 - f0_i)/f0_i
# z_i' I_gg^-1 z_i) and n_eff = (sum h)^2 / sum h^2.
#
# countreg_ziscore_plain() serves countreg_fit()'s NB2 path (Zero-inflated
# model off) and countreg_ziscore_zi() countreg_zi_fit() (on). Each returns
# list(ziscore, notes): ziscore is the test's result (status "ok",
# "hidden" or "unavailable"; with "ok" the table, the baseline, the rows and
# the guard's statistics), notes the codes for the layer (the footnotes
# ziscore_test, ziscore_baseline, ziscore_multiple,
# ziscore_negative_intercept, ziscore_guard, ziscore_rows,
# ziscore_nb1_unavailable; the INFOs ziscore_weights, ziscore_se,
# ziscore_boundary, ziscore_level_degenerate; and, for an auxiliary
# computation that fails, ziscore_unavailable, standing rule 9).

# ---- NB1, Var(y) = (1 + delta) mu ------------------------------------------

# Per row: sum_{j<y} log(r + j), 1/(r + j) and 1/(r + j)^2, by sums when they
# are short (no cancellation for large r) and by lgamma, digamma and trigamma
# otherwise
countreg_nb1_sums <- function(y, r) {
  n <- length(y)
  L <- D1 <- D2 <- numeric(n)
  tot <- sum(y)
  if (tot > 5e6) {
    return(list(L = lgamma(y + r) - lgamma(r), D1 = digamma(y + r) - digamma(r), D2 = trigamma(r) - trigamma(y + r)))
  }
  if (tot > 0) {
    id <- rep.int(seq_len(n), y)
    v <- r[id] + (sequence(y) - 1)
    at <- sort(unique(id))
    L[at] <- rowsum(log(v), id, reorder = TRUE)[, 1]
    D1[at] <- rowsum(1 / v, id, reorder = TRUE)[, 1]
    D2[at] <- rowsum(1 / v^2, id, reorder = TRUE)[, 1]
  }
  list(L = L, D1 = D1, D2 = D2)
}

# The NB1 log likelihood, score and observed information (minus the
# Hessian) at theta = c(b, ln delta)
countreg_nb1_eval <- function(theta, X, y, off) {
  k <- ncol(X)
  d <- theta[[k + 1]]
  dl <- exp(d)
  mu <- exp(drop(X %*% theta[seq_len(k)]) + off)
  r <- mu / dl
  cc <- log1p(dl)
  p1 <- dl / (1 + dl)
  sm <- countreg_nb1_sums(y, r)
  A <- sm$D1 - cc
  B <- -sm$D2
  ll <- sm$L - lgamma(y + 1) - r * cc + y * (d - cc)
  se <- r * A
  sd <- -r * A - r * p1 + y / (1 + dl)
  hee <- r * A + r^2 * B
  hed <- -r * A - r^2 * B - r * p1
  hdd <- r * A + r^2 * B + 2 * r * p1 - (r + y) * dl / (1 + dl)^2
  hb <- colSums(X * hed)
  H <- -rbind(cbind(crossprod(X, X * hee), hb), c(hb, sum(hdd)))
  list(ll = sum(ll), g = c(colSums(X * se), sum(sd)), H = H, mu = mu)
}

# NB1 for the test (Section 6.4): Newton (ml_newton(), CONVENTIONS 3's rule)
# from the Poisson fit, ln delta from the method of moments. "boundary" when
# the score in delta at 0, sum ((y - mu)^2 - y)/mu, is not positive, or the
# fit runs to ln delta <= -20 or no higher than the Poisson fit; "interior"
# when converged above it; "unavailable" otherwise
countreg_nb1_fit <- function(X, y, off, pois, maxIter) {
  mu <- pois$state$rows$mu
  if (sum(((y - mu)^2 - y) / mu) <= 0) return(list(status = "boundary", ll = pois$ll))
  dmom <- sum((y - mu)^2 - y) / sum(mu)
  start <- c(pois$theta, lndelta = log(max(dmom, 1e-4)))
  nr <- tryCatch(ml_newton(unname(start), function(th) countreg_nb1_eval(th, X, y, off),
                           function(th) {
                             v <- tryCatch(countreg_nb1_eval(th, X, y, off)$ll, error = function(e) -Inf)
                             if (is.finite(v)) v else -Inf
                           }, max_iter = maxIter), error = function(e) NULL)
  if (is.null(nr) || nr$status != "converged") return(list(status = "unavailable", reason = "not_converged"))
  k <- ncol(X)
  if (nr$theta[[k + 1]] <= -20 || nr$ll <= pois$ll + 1e-10 * abs(pois$ll)) return(list(status = "boundary", ll = pois$ll))
  list(status = "interior", theta = nr$theta, ll = nr$ll)
}

# ---- the expected information -----------------------------------------------

# E[S2] = sum_{j >= 0} (size + j)^-2 P(Y > j) for each row, Y negative
# binomial (size, prob); j runs to the 1e-17 upper quantile, plus 20. A row
# whose grid would exceed 5e6 points takes the limit trigamma(size) (the
# large-mean limit of S0, Section 3.3)
countreg_zs_es2 <- function(size, prob) {
  n <- max(length(size), length(prob))
  size <- rep_len(size, n)
  prob <- rep_len(prob, n)
  top <- pmax(stats::qnbinom(1e-17, size = size, prob = prob, lower.tail = FALSE), 0) + 20
  out <- numeric(n)
  big <- top > 5e6
  out[big] <- trigamma(size[big])
  if (any(!big)) {
    ii <- which(!big)
    lens <- top[ii] + 1
    id <- rep.int(seq_along(ii), lens)
    j <- sequence(lens) - 1
    tail <- stats::pnbinom(j, size = size[ii][id], prob = prob[ii][id], lower.tail = FALSE)
    out[ii] <- rowsum(tail / (size[ii][id] + j)^2, id, reorder = TRUE)[, 1]
  }
  out
}

# At the baseline (family "nb2" with theta = c(b, ln alpha), or "nb1" with
# c(b, ln delta)): each row's log f0 and its derivatives in eta and in the
# dispersion, and the expected information in (b, dispersion)
countreg_zs_info <- function(X, off, theta, family) {
  k <- ncol(X)
  mu <- exp(drop(X %*% theta[seq_len(k)]) + off)
  if (family == "nb2") {
    al <- exp(theta[[k + 1]])
    m <- 1 / al
    q <- 1 + al * mu
    lf0 <- -m * log1p(al * mu)
    deta <- -mu / q
    dth <- m * (log1p(al * mu) - al * mu / q)
    es2 <- countreg_zs_es2(m, 1 / q)
    Itt <- rbind(cbind(crossprod(X, X * (mu / q)), 0), c(rep(0, k), sum(m^2 * es2 - mu / q)))
  } else {
    dl <- exp(theta[[k + 1]])
    r <- mu / dl
    cc <- log1p(dl)
    lf0 <- -r * cc
    deta <- -r * cc
    dth <- r * cc - mu / (1 + dl)
    J <- r^2 * countreg_zs_es2(r, 1 / (1 + dl))
    ed <- r * dl / (1 + dl) - J
    hb <- colSums(X * ed)
    Itt <- rbind(cbind(crossprod(X, X * J), hb), c(hb, sum(J - r * dl / (1 + dl))))
  }
  list(lf0 = lf0, deta = deta, dth = dth, Itt = Itt)
}

# The statistics (Section 6.3) and the guard's (Section 6.7) at a baseline:
# y, the count design X, the offset, the candidates Z (the intercept first)
countreg_zs_stats <- function(y, X, off, Z, theta, family) {
  inf <- countreg_zs_info(X, off, theta, family)
  wgt <- expm1(-inf$lf0)
  s <- (y == 0) * exp(-inf$lf0) - 1
  U <- drop(crossprod(Z, s))
  Igg <- crossprod(Z, Z * wgt)
  Igt <- cbind(crossprod(Z, X * inf$deta), crossprod(Z, inf$dth))
  V <- Igg - Igt %*% solve(inf$Itt, t(Igt))
  V <- (V + t(V)) / 2
  Vi <- solve(V)
  gt <- drop(Vi %*% U)
  h <- wgt * rowSums((Z %*% solve(Igg)) * Z)
  list(U = U, V = V, Vi = Vi, LM = sum(U * gt), q = length(U), zint = U[[1]] / sqrt(V[1, 1]), gt = gt,
       z = gt / sqrt(diag(Vi)), n0 = sum(y == 0), E0 = sum(exp(inf$lf0)), hmax = max(h), neff = sum(h)^2 / sum(h^2),
       min_lf0 = min(inf$lf0))
}

# ---- the guard ----------------------------------------------------------------

# The guard's statistic and threshold, from pipeline 98's Monte Carlo under
# Section 7.4's criterion (Y3c, 2026-11-27): fewer than 10 observed zeros.
# It passed in all 19 decisive cells (size 0.0345 to 0.064) and blanked no
# replication of the sim_count-like cells; four other guards tied at 0
# there, and the criterion's tie rule (the simpler statistic, then the guard
# that fires less often) chose this one (EXTENSIONS_SPEC.md, Section 16.4)
countreg_ziscore_guard_rule <- list(statistic = "n0", threshold = 10)

# Whether the guard fires, from the guard statistics (n0, E0, hmax, neff) and
# a rule list(statistic, threshold): n0, E0 and neff fire below their
# threshold, hmax above it
countreg_ziscore_guard <- function(stats, rule = countreg_ziscore_guard_rule) {
  if (is.null(rule)) return(FALSE)
  v <- stats[[rule$statistic]]
  if (rule$statistic == "hmax") v > rule$threshold else v < rule$threshold
}

# ---- the table -------------------------------------------------------------

# The table (S0-e; Section 6.2): the joint row (key "all"), the intercept, then
# each term of the candidate design in its order: a term with two or more
# columns a joint row (type "term"; chi2 over its identified columns when
# there are two or more), then one row per column (type "column", z and p);
# a term with one column its column's row. Columns left out of the
# identified design (collinear, or omitted by the engine) are rows with
# omitted TRUE. Keys and term keys are the inflation design's,
# eq:inflate|<key>.
countreg_zs_table <- function(st, record, terms_z, id_z) {
  pre <- function(k) paste0("eq:inflate|", k)
  pz <- function(z) 2 * stats::pnorm(-abs(z))
  row <- function(key, label, type, term_key, z = NA_real_, chi2 = NA_real_, df = NA_integer_, omit = NA_character_) {
    data.frame(key = key, label = label, type = type, term_key = term_key, z = z, chi2 = chi2, df = as.integer(df),
               p = if (!is.na(chi2)) stats::pchisq(chi2, df, lower.tail = FALSE) else if (!is.na(z)) pz(z) else NA_real_,
               omitted = !is.na(omit), omit_reason = omit, stringsAsFactors = FALSE)
  }
  out <- list(row("all", "All inflation predictors", "joint", NA_character_, chi2 = st$LM, df = st$q),
              row(pre("intercept"), "Intercept", "intercept", pre("intercept"), z = st$zint))
  rt <- record$terms
  cols <- record$columns
  lab <- stats::setNames(terms_z$label, terms_z$key)
  omit_of <- stats::setNames(terms_z$omit_reason, terms_z$key)
  colrow <- function(k, tk) {
    j <- match(k, id_z)
    if (is.na(j)) return(row(k, lab[[k]], "column", tk, omit = if (is.na(omit_of[[k]])) "collinear" else omit_of[[k]]))
    row(k, lab[[k]], "column", tk, z = st$z[[j]])
  }
  for (i in which(rt$kind != "intercept")) {
    tk <- pre(rt$key[i])
    ck <- pre(cols$key[cols$term == rt$key[i]])
    ck <- ck[ck %in% terms_z$key]
    if (length(ck) >= 2) {
      j <- match(ck[ck %in% id_z], id_z)
      if (length(j) >= 2) {
        g <- st$gt[j]
        out[[length(out) + 1]] <- row(tk, rt$label[i], "term", tk, chi2 = drop(t(g) %*% solve(st$Vi[j, j, drop = FALSE], g)),
                                      df = length(j))
      } else {
        out[[length(out) + 1]] <- row(tk, rt$label[i], "term", tk, omit = "too_few_columns")
      }
    }
    for (k in ck) out[[length(out) + 1]] <- colrow(k, tk)
  }
  tab <- do.call(rbind, out)
  rownames(tab) <- NULL
  tab
}

# ---- the test --------------------------------------------------------------

# The test on its rows, given the count design X1, the offset, the
# candidates Z1 (identified, the intercept first, keyed eq:inflate|<key>),
# the candidate design's record and rows (terms_z, keyed), and NB2's fit on
# these rows (theta, ll, boundary, converged). Returns list(ziscore, notes).
countreg_ziscore_core <- function(y, X1, off, Z1, record, terms_z, nb2, maxIter, dep, n_tables = NA_integer_) {
  notes <- list()
  unavailable <- function(reason) list(ziscore = list(status = "unavailable", reason = reason),
                                       notes = c(notes, list(rm_note("ziscore_unavailable", reason = reason))))
  # An auxiliary fit that fails by a rejection or an R error raised inside it
  # fails locally, as its non-convergence does, with its own reason value
  # (CLAUDE.md, standing rule 9; the Y6 audit, EXTENSIONS_SPEC.md, Section
  # 16.7): the Poisson fit and NB2's fits leave the test unavailable, NB1's
  # leaves NB2 the baseline
  if (isTRUE(nb2$failed)) return(unavailable("nb2_failed"))
  if (!isTRUE(nb2$converged)) return(unavailable("nb2_not_converged"))
  k <- ncol(X1)
  pois <- tryCatch(countreg_newton(countreg_poisson_start(X1, y, off, rep(1, length(y))), X1, y, off, rep(1, length(y)),
                                   "poisson", maxIter),
                   raidermetrics_reject = function(e) NULL, error = function(e) NULL)
  if (is.null(pois)) return(unavailable("poisson_failed"))
  if (pois$status != "converged") return(unavailable("poisson_not_converged"))
  nb1 <- tryCatch(countreg_nb1_fit(X1, y, off, pois, maxIter),
                  raidermetrics_reject = function(e) list(status = "unavailable", reason = "nb1_failed"),
                  error = function(e) list(status = "unavailable", reason = "nb1_failed"))
  nb1_ok <- nb1$status == "interior"
  if (nb1_ok) {
    mu1 <- exp(drop(X1 %*% nb1$theta[seq_len(k)]) + off)
    if (min(-(mu1 / exp(nb1$theta[[k + 1]])) * log1p(exp(nb1$theta[[k + 1]]))) < -709) {
      nb1_ok <- FALSE
      nb1$status <- "unavailable"
      nb1$reason <- "underflow"
    }
  }
  ll2 <- nb2$ll
  # NB1's log likelihood when it is known (its fit converged, even where its
  # P(y = 0) underflows); NB1 is a candidate baseline only when interior
  ll1 <- if (is.null(nb1$ll)) NA_real_ else nb1$ll
  if (nb1$status == "unavailable") notes[[length(notes) + 1]] <- rm_note("ziscore_nb1_unavailable", reason = nb1$reason)
  baseline <- if (nb1_ok && ll1 > ll2) "nb1" else "nb2"
  at_boundary <- if (baseline == "nb2") isTRUE(nb2$boundary) else nb1$status == "boundary"
  if (at_boundary) {
    return(list(ziscore = list(status = "hidden", reason = "boundary", baseline = baseline, ll_nb2 = ll2, ll_nb1 = ll1),
                notes = c(notes, list(rm_note("ziscore_boundary", baseline = baseline, variable = dep)))))
  }
  theta <- if (baseline == "nb2") nb2$theta else nb1$theta
  st <- tryCatch(countreg_zs_stats(y, X1, off, Z1, unname(theta), baseline), error = function(e) NULL)
  if (is.null(st) || !all(is.finite(c(st$LM, st$zint, st$z)))) return(unavailable("information_singular"))
  tab <- countreg_zs_table(st, record, terms_z, colnames(Z1))
  gstats <- list(n0 = st$n0, E0 = st$E0, hmax = st$hmax, neff = st$neff)
  fires <- countreg_ziscore_guard(gstats)
  if (fires) tab$p <- NA_real_
  n_cand <- ncol(Z1) - 1L
  notes <- c(list(rm_note("ziscore_test"), rm_note("ziscore_baseline", baseline = baseline, ll_nb2 = ll2, ll_nb1 = ll1)), notes)
  if (n_cand >= 2) notes[[length(notes) + 1]] <- rm_note("ziscore_multiple", k = n_cand)
  if (st$zint < 0) notes[[length(notes) + 1]] <- rm_note("ziscore_negative_intercept", z = st$zint)
  if (fires) {
    rule <- countreg_ziscore_guard_rule
    notes[[length(notes) + 1]] <- rm_note("ziscore_guard", statistic = rule$statistic, value = gstats[[rule$statistic]],
                                          threshold = rule$threshold, n0 = st$n0, variable = dep)
  }
  if (!is.na(n_tables) && n_tables != length(y)) notes[[length(notes) + 1]] <- rm_note("ziscore_rows", n = length(y), N = n_tables)
  list(ziscore = list(status = "ok", table = tab, baseline = baseline, ll_nb2 = ll2, ll_nb1 = ll1, nb1_status = nb1$status, nb1_ok = nb1_ok,
                      n = length(y), q = st$q, lm = st$LM, z_intercept = st$zint, guard = c(gstats, list(fires = fires))),
       notes = notes)
}

# Hidden with probability weights or robust or clustered SEs (S0-5; Section
# 6.6): the reason, or NULL
countreg_ziscore_hidden <- function(weighted, seType) {
  if (weighted) return(list(ziscore = list(status = "hidden", reason = "weights"), notes = list(rm_note("ziscore_weights"))))
  if (seType != "oim") {
    return(list(ziscore = list(status = "hidden", reason = "se"), notes = list(rm_note("ziscore_se", seType = seType))))
  }
  NULL
}

# Zero-inflated model on (Section 6.5): the zero-inflated analysis's rows,
# its identified inflation design and its fit without inflation (NB2, refitted
# here as countreg_plain_fit() made it)
countreg_ziscore_zi <- function(weighted, seType, y, X1, off, Z1, record, terms_z, maxIter, dep) {
  hid <- countreg_ziscore_hidden(weighted, seType)
  if (!is.null(hid)) return(hid)
  pl <- countreg_zs_nb2_fit(X1, y, off, maxIter)
  countreg_ziscore_core(y, X1, off, Z1, record, terms_z, pl, maxIter, dep)
}

# NB2 without inflation on the test's rows, for the test only (countreg_plain_
# fit()): theta, ll, boundary and converged, or, when the fit raises a
# rejection or an R error, list(converged = FALSE, failed = TRUE), which
# leaves the test unavailable (reason nb2_failed)
countreg_zs_nb2_fit <- function(X1, y, off, maxIter) {
  pl <- tryCatch(countreg_plain_fit(X1, y, off, rep(1, length(y)), "zinb", maxIter),
                 raidermetrics_reject = function(e) NULL, error = function(e) NULL)
  if (is.null(pl)) return(list(converged = FALSE, failed = TRUE))
  list(theta = pl$theta, ll = pl$ll, boundary = pl$boundary, converged = pl$converged)
}

# Zero-inflated model off (Section 6.5): the NB2 tables keep their rows; the
# test's rows are theirs less any row with a candidate missing. On the same
# rows the analysis's own NB2 fit is used; otherwise NB2 is refitted on the
# test's rows, for the test only (ziscore_rows). The candidates are the
# inflation design as Y3a's builder makes it (decision 17), its collinear
# columns dropped (collinear_omitted); a level of an inflation factor whose
# rows are all 0, or all positive, draws ziscore_level_degenerate. `an`:
# the analysis's X1, y, off, theta, ll and boundary; `notes`: its notes, so
# that a design note is not repeated.
countreg_ziscore_plain <- function(data, dep, covs, factors, exposure, offset, modelTerms, transforms, inflCovs, inflFactors,
                                   inflModelTerms, seType, weights, cluster, maxIter, an, notes) {
  hid <- countreg_ziscore_hidden(!is.null(weights), seType)
  if (!is.null(hid)) return(hid)
  ev <- if (!is.null(exposure)) exposure else offset
  rid <- ".rm_zs_row"
  while (rid %in% names(data)) rid <- paste0(rid, "_")
  data_r <- data
  data_r[[rid]] <- seq_len(nrow(data))
  samp <- function(cv, fc) {
    extra <- if (!is.null(ev) && !(ev %in% cv)) ev else character(0)
    s <- prep_sample(data_r, dep, c(cv, extra, rid), fc, cluster, FALSE, NULL, dep_type = "raw")
    s$y <- countreg_outcome(s$y, dep, "nb2")$y
    s$covs <- covs
    s$factors <- factors
    pl <- countreg_perfect_levels(s, dep)
    pl$rows <- pl$s$xcov[[rid]]
    pl$s$xcov[[rid]] <- NULL
    pl
  }
  tab <- samp(covs, factors)
  tst <- samp(unique(c(covs, inflCovs)), unique(c(factors, inflFactors)))
  same <- identical(tab$rows, tst$rows)
  s <- tst$s
  # the analysis already reports the sample's notes; the test's rows have
  # their own footnote (ziscore_rows)
  s$notes <- list()
  dz <- countreg_zi_designs(s, data, tst$perfect, list(), covs, factors, inflCovs, inflFactors, modelTerms, inflModelTerms,
                            transforms)
  y <- dz$prep$y
  new <- list()
  for (nt in dz$notes) {
    if (!any(vapply(c(notes, new), identical, TRUE, nt))) new[[length(new) + 1]] <- nt
  }
  cz <- collinear_columns(dz$Z, colnames(dz$Z))
  terms_z <- dz$terms_z
  if (length(cz$collinear) > 0) {
    terms_z$omit_reason[match(cz$collinear, terms_z$key)] <- "collinear"
    new[[length(new) + 1]] <- rm_note("collinear_omitted", keys = cz$collinear)
  }
  Z1 <- dz$Z[, sort(cz$idx), drop = FALSE]
  for (v in inflFactors) {
    f <- s$xfac[[v]]
    present <- levels(droplevels(f))
    if (length(present) < 2) next
    for (lev in present) {
      yl <- y[f == lev]
      kind <- if (all(yl == 0)) "all_zero" else if (all(yl > 0)) "all_positive" else NA_character_
      if (!is.na(kind)) new[[length(new) + 1]] <- rm_note("ziscore_level_degenerate", factor = v, level = lev, kind = kind,
                                                          n = length(yl), variable = dep)
    }
  }
  if (same) {
    X1 <- an$X1
    off <- an$off
    nb2 <- list(theta = an$theta, ll = an$ll, boundary = an$boundary, converged = TRUE)
  } else {
    cc <- collinear_columns(dz$X, dz$prep$col_keys)
    X1 <- dz$X[, sort(cc$idx), drop = FALSE]
    off <- countreg_offset(if (!is.null(ev)) s$xcov[[ev]] else NULL, exposure, offset, length(y))
    nb2 <- countreg_zs_nb2_fit(X1, y, off, maxIter)
  }
  res <- countreg_ziscore_core(y, X1, off, Z1, dz$prep_z$record, terms_z, nb2, maxIter, dep, n_tables = length(tab$rows))
  res$notes <- c(new, res$notes)
  res
}
