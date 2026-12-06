# mnreg_tests.R
#
# Tests for mnreg_fit() (MULTINOMIAL_SPEC.md, Section 1, Inference and The two
# tests): the model test on every slope of every equation; test (a), each
# predictor's coefficients in every equation; test (b), combining each pair of
# outcomes (their slopes equal, or, with the base, the other outcome's slopes
# zero). Each is a likelihood-ratio test under model-based SEs without
# weights and a Wald test with the selected variance otherwise (CONVENTIONS
# 3); a Wald test whose tested variance lacks full rank is missing, with a
# note (the other analyses' rank rule, vcov_rank()). The restricted fits of
# the LR tests use the model's link. Also the relative information of C2c
# across the J - 1 equations. Base R only.
#
# theta is laid out as in mnreg_ml.R: the non-base categories' coefficient
# vectors, k = ncol(X) each, in category order; `cols` is a column position
# within each vector.

# The positions in theta of columns `cols` in every non-base equation
mnreg_index <- function(cols, k, n_eq) as.vector(outer(cols, (seq_len(n_eq) - 1) * k, "+"))

# A Wald test of R theta = 0 with variance V: missing with the rank note
# when R V R' lacks full rank
mnreg_wald <- function(R, theta, V, G, note_code) {
  q <- nrow(R)
  Vr <- R %*% V %*% t(R)
  r <- vcov_rank(Vr)
  if (r < q) {
    return(list(chi2 = NA_real_, df = q, p = NA_real_,
                note = rm_note(note_code, G = G, rank = r, q = q)))
  }
  rb <- drop(R %*% theta)
  chi2 <- wald_quad(rb, Vr)
  list(chi2 = chi2, df = q, p = stats::pchisq(chi2, q, lower.tail = FALSE), note = NULL)
}

# The model test on every slope of every equation: LR = 2 (ll - ll0) under
# OIM, the Wald test otherwise, on (J - 1)(k - 1) df. With no slopes: LR 0 on
# 0 df under OIM, a missing Wald statistic otherwise, note no_slopes.
mnreg_model_test <- function(seType, theta, V, ll, ll0, k, n_eq, G) {
  slopes <- mnreg_index(seq_len(k)[-1], k, n_eq)
  type <- if (seType == "oim") "LR" else "Wald"
  q <- length(slopes)
  if (q == 0) {
    return(list(chi2 = if (type == "LR") 0 else NA_real_, df = 0L, p = NA_real_, type = type,
                note = rm_note("no_slopes")))
  }
  if (type == "LR") {
    chi2 <- 2 * (ll - ll0)
    return(list(chi2 = chi2, df = q, p = stats::pchisq(chi2, q, lower.tail = FALSE), type = type, note = NULL))
  }
  r <- vcov_rank(V)
  if (r < nrow(V)) {
    return(list(chi2 = NA_real_, df = max(r - n_eq, 0L), p = NA_real_, type = type,
                note = rm_note("wald_unavailable_rank", rank = r, k = nrow(V))))
  }
  chi2 <- wald_quad(theta[slopes], V[slopes, slopes, drop = FALSE])
  list(chi2 = chi2, df = q, p = stats::pchisq(chi2, q, lower.tail = FALSE), type = type, note = NULL)
}

# The warm start of a restricted fit theta = A phi: the least-squares
# projection of the full estimate onto the constraint. For test (a) it is the
# full estimate with the tested coefficients zero; for test (b) the pair's
# slopes are set equal at their average (or, with the base, the other
# outcome's slopes zero), every other coefficient as estimated.
mnreg_restricted_start <- function(A, theta) qr.solve(A, theta)

# A restricted fit for an LR test: theta = A phi, from the warm start. Its log
# likelihood, or NA when it does not converge.
mnreg_restricted_ll <- function(A, theta, X, y, w, J, base, max_iter, link = "logit") {
  phi0 <- mnreg_restricted_start(A, theta)
  nr <- mnreg_newton(X, y, w, J, base, max_iter, A = A, phi0 = phi0, link = link)
  if (nr$status != "converged") return(NA_real_)
  nr$ll
}

# Test (a): for each predictor (each covariate; each factor, all its
# identified level columns), every one of its coefficients in every equation
# is zero. terms_cols: a list of column positions per predictor, named by the
# predictor's key ("cov:<name>" or "factor:<name>"). Returns the table (key,
# variable, type, chi2, df, p) and the notes.
mnreg_predictor_tests <- function(type, terms_cols, theta, V, ll, X, y, w, J, base, G, max_iter, link = "logit") {
  k <- ncol(X)
  n_eq <- J - 1
  rows <- list()
  notes <- list()
  for (key in names(terms_cols)) {
    idx <- mnreg_index(terms_cols[[key]], k, n_eq)
    if (type == "LR") {
      A <- diag(length(theta))[, -idx, drop = FALSE]
      # A rejection or an error inside the restricted fit counts as its
      # failure (NA), so it blanks only this row: 1.1.0's Tests of Each
      # Variable and the term rows use this function (X7's auxiliary-fit
      # audit; tests/testthat/test-terms-auxfit.R)
      llr <- tryCatch(mnreg_restricted_ll(A, theta, X, y, w, J, base, max_iter, link),
                      raidermetrics_reject = function(e) NA_real_, error = function(e) NA_real_)
      chi2 <- 2 * (ll - llr)
      # A guard: no data reach it in exact arithmetic (a restricted model is
      # the full model on a subspace, so its MLE exists whenever the full
      # one does); it guards against a numerical failure of the restricted
      # fit (RELEASE_1_0_PLAN.md, R3; tested with a mocked fit in
      # test-mnreg-headless.R)
      if (is.na(llr)) notes[[length(notes) + 1]] <- rm_note("pred_test_unavailable", key = key)
      res <- list(chi2 = chi2, df = length(idx), p = stats::pchisq(chi2, length(idx), lower.tail = FALSE))
    } else {
      R <- diag(length(theta))[idx, , drop = FALSE]
      res <- mnreg_wald(R, theta, V, G, "pred_test_rank")
      if (!is.null(res$note)) {
        res$note$data$key <- key
        notes[[length(notes) + 1]] <- res$note
      }
    }
    rows[[length(rows) + 1]] <- data.frame(key = key, chi2 = res$chi2, df = as.integer(res$df), p = res$p,
                                           stringsAsFactors = FALSE)
  }
  table <- if (length(rows)) do.call(rbind, rows) else
    data.frame(key = character(0), chi2 = numeric(0), df = integer(0), p = numeric(0), stringsAsFactors = FALSE)
  list(table = table, notes = notes)
}

# The constraint matrices of test (b) for outcomes a < b: the contrasts R
# (Wald) and the restricted parameterization A (LR, theta = A phi). The slope
# columns of the two equations are equal; when one of the two is the base,
# the other's slope columns are zero. Intercepts are free.
mnreg_pair_matrices <- function(a, b, base, k, J) {
  eqs <- setdiff(seq_len(J), base)
  q <- length(eqs) * k
  slopes <- seq_len(k)[-1]
  pos <- function(j, c) (match(j, eqs) - 1) * k + c
  R <- t(vapply(slopes, function(c) {
    r <- numeric(q)
    if (a != base) r[pos(a, c)] <- 1
    if (b != base) r[pos(b, c)] <- -1
    r
  }, numeric(q)))
  if (length(slopes) == 1) R <- matrix(R, nrow = 1)
  A <- diag(q)
  drop_cols <- integer(0)
  for (c in slopes) {
    if (a == base) {
      drop_cols <- c(drop_cols, pos(b, c))
    } else if (b == base) {
      drop_cols <- c(drop_cols, pos(a, c))
    } else {
      A[pos(b, c), ] <- A[pos(a, c), ]
      drop_cols <- c(drop_cols, pos(b, c))
    }
  }
  if (a == base || b == base) {
    other <- if (a == base) b else a
    A[sapply(slopes, function(c) pos(other, c)), ] <- 0
  }
  list(R = R, A = A[, -drop_cols, drop = FALSE])
}

# Test (b) for every pair of outcomes a < b. Returns the table (a, b, labels,
# chi2, df, p) and the notes.
mnreg_combine_tests <- function(type, theta, V, ll, X, y, w, J, base, labels, G, max_iter, link = "logit") {
  k <- ncol(X)
  rows <- list()
  notes <- list()
  if (k < 2) {
    return(list(table = data.frame(a = integer(0), b = integer(0), label_a = character(0), label_b = character(0),
                                   chi2 = numeric(0), df = integer(0), p = numeric(0), stringsAsFactors = FALSE),
                notes = notes))
  }
  for (a in seq_len(J - 1)) {
    for (b in (a + 1):J) {
      m <- mnreg_pair_matrices(a, b, base, k, J)
      if (type == "LR") {
        llr <- mnreg_restricted_ll(m$A, theta, X, y, w, J, base, max_iter, link)
        chi2 <- 2 * (ll - llr)
        # A guard, as pred_test_unavailable above: no data reach it in exact
        # arithmetic; it guards against a numerical failure of the
        # restricted fit
        if (is.na(llr)) notes[[length(notes) + 1]] <- rm_note("combine_test_unavailable", a = labels[a], b = labels[b])
        res <- list(chi2 = chi2, df = k - 1, p = stats::pchisq(chi2, k - 1, lower.tail = FALSE))
      } else {
        res <- mnreg_wald(m$R, theta, V, G, "combine_test_rank")
        if (!is.null(res$note)) {
          res$note$data$a <- labels[a]
          res$note$data$b <- labels[b]
          notes[[length(notes) + 1]] <- res$note
        }
      }
      rows[[length(rows) + 1]] <- data.frame(a = a, b = b, label_a = labels[a], label_b = labels[b],
                                             chi2 = res$chi2, df = as.integer(res$df), p = res$p, stringsAsFactors = FALSE)
    }
  }
  list(table = do.call(rbind, rows), notes = notes)
}

# C2c across the J - 1 equations: each coefficient's relative information
# H_pp / sum_i w_i x_ip^2 (MULTINOMIAL_SPEC.md, Section 1, "The rule"), the
# intercepts included, through ordreg_c2c() with the column matrix of every
# equation as its bound matrix.
mnreg_c2c <- function(sep, H, X, w, J) {
  A <- list(Au = do.call(cbind, rep(list(X), J - 1)), Al = matrix(0, nrow(X), ncol(X) * (J - 1)))
  ordreg_c2c(sep, H, A, w, ncol(X) * (J - 1), always = TRUE)
}
