# 23_r_ordinal_reference.R
#
# The independent R references for the ordered regression analysis
# (ORDINAL_SPEC.md, Section 4): the proportional odds model, and the
# generalized model with x2 varying or with every predictor varying, each for
# logit and probit under model-based (OIM), robust and clustered standard
# errors, unweighted and with probability weights. Built on ordinal::clm()
# and sandwich, with scores, margins, the Brant test and the constraint tests
# written in base R for this script. It shares no code with the package.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/23_r_ordinal_reference.R
# Sourcing the file (source("validation/23_r_ordinal_reference.R")) defines
# its functions and writes nothing; the main part runs only under Rscript.
#
# Reads  validation/data/sim_ordinal.dta and validation/data/sim_ordinal_npo.dta
#        (written by script 20)
# Writes validation/reference/r_ordreg_<data>_<model>_<link>_<case>.rds,
#        32 files:
#          data ord (sim_ordinal): model po, links logit and probit, cases
#            oim, robust, cluster, pw_robust, pw_cluster (10 files)
#          data npo (sim_ordinal_npo): model po under oim only, the null of
#            the constraint tests and the Brant test (2 files); models npl
#            (x2 varies) and full (every predictor varies), every link and
#            case (20 files)
#        Each is a data frame in the long form of script 22's files (case,
#        data, model, link, se_type, weights, block, term, col, quantity,
#        value), with the package versions in attr(, "versions"). Existing
#        files are never overwritten (CLAUDE.md, hard rule 1);
#        RAIDERMETRICS_REF_DIR redirects the output for a dry run outside the
#        repository.
# Validation-only dependencies (not in DESCRIPTION): haven, sandwich,
# ordinal, VGAM, brant and marginaleffects, all from the R validation
# library at the versions in validation/r_validation_packages.csv
# (built by validation/00_setup_r_validation_lib.R): the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root. A missing package or version stops the script.
# At the end, every loaded namespace is checked against the library's rules
# (validation_lib_check(), in validation/r_validation_lib.R).
#
# Method (ORDINAL_SPEC.md, Sections 1, 2 and 4)
#   Model: P(y <= j) = F(kappa_j - x'b_j), b_j = beta for every j in the
#     proportional odds model. psi = (b_1, kappa_1, ..., b_{J-1}, kappa_{J-1})
#     holds the coefficients threshold by threshold; the e(b) of script 22's
#     ml reference (and of gologit2) is psi with each kappa_j negated (its
#     _cons_j), and ologit's is (beta, kappa).
#   Estimates: clm(), Newton-Raphson, clm.control(gradTol = 1e-12,
#     relTol = 1e-12, maxIter = 200, convergence = "stop"); the gradient of
#     the log likelihood written here must then be below 1e-9 in every
#     element. Proportional odds: clm(y ~ x1 + x2 + f1). Generalized:
#     clm(y ~ x1 + f1, nominal = ~ x2), and clm(y ~ 1, nominal = ~ x1 + x2 +
#     f1). clm's nominal effects enter as theta_j + x'delta_j, so
#     b_j = -delta_j for a varying predictor (verified in O0 against
#     gologit2, ORDINAL_SPEC.md, Section 1). With weights, clm(weights = w):
#     its estimates are the pseudo-ML estimates and its Hessian the weighted
#     observed information, the sandwich's bread.
#   Model-based SEs: vcov(clm), the inverse observed information (unweighted
#     only; Stata refuses pweights under OIM).
#   Scores: s_i = w_i dlog P_i / dtheta, written here from the unified form
#     (sandwich::estfun() does not support nominal effects). For the
#     proportional odds model they must equal sandwich::estfun() within 1e-9.
#   Robust: vcov(clm) (sum s_i s_i') vcov(clm) x n/(n - 1). For the
#     proportional odds model this must equal sandwich::sandwich(fit) x
#     n/(n - 1) within 1e-10 (relative).
#   Clustered: the same with cluster sums of the scores, x G/(G - 1). For the
#     proportional odds model this must equal sandwich::vcovCL(fit,
#     cluster = ~cluster_id, type = "HC0") within 1e-10.
#   Inference: z, p = 2 pnorm(-|z|), 95% intervals b +- qnorm(0.975) se.
#     Thresholds have no z or p (Stata leaves them missing in r(table)).
#   Model test: LR = 2 (ll - ll0) under OIM, Wald on the free slope
#     parameters otherwise, on their number of df. ll0 = sum_j W_j
#     log(W_j / W). ll is computed here and checked against logLik(clm).
#   Odds ratios (logit): proportional odds, the slopes exponentiated and the
#     thresholds untransformed (ologit, or); generalized, every coefficient
#     exponentiated, constants included (script 22's ml display, eform()
#     over every equation, as gologit2, or).
#   AMEs, MEMs and predicted probabilities (ORDINAL_SPEC.md, Section 1,
#     Marginal effects): factor levels as discrete changes from the base
#     level; MEMs at the weighted means of the design columns, factor
#     indicators at their proportions; predicted probabilities with f1 set
#     to each level for every row. Delta-method SEs.
#     Proportional odds AMEs and predicted probabilities:
#       marginaleffects::avg_slopes() and avg_predictions() with
#       numderiv = "richardson", given the reference variance. On the O0 data
#       their SEs are within 1.6e-8 of Stata's margins (the default forward
#       differences: 9.0e-6). They must agree with the analytic values below
#       within 1e-6 (relative; 1e-9 absolute near zero).
#     The generalized models' margins, and every MEM: analytic, with
#       analytic Jacobians, written here. marginaleffects cannot be used on a
#       clm(nominal = ) fit (it drops the varying predictor), and it sets
#       factors to their mode rather than their proportions at the means.
#   Brant test (logit, OIM, unweighted): Brant's (1990) formula, with the
#     J - 1 binary logits fit by glm.fit() at epsilon = 1e-14 and refined to
#     a gradient below 1e-10. On the O0 data it is within 8.1e-10 (overall)
#     and 1.6e-9 (per predictor) of SPost13's brant, detail. brant::brant()
#     is reported only: its per-predictor rows are 1.1e-4 from the formula
#     and its overall statistic 2.6e-3, so neither meets the 1e-6 rule
#     (ORDINAL_SPEC.md, Section 2).
#   Constraint tests (generalized models): LR = 2 (ll - ll_po) under OIM
#     (the proportional odds model fit to the same data); Wald on the
#     contrasts b_vj - b_v1 under every case.
#   Information criteria: AIC = -2 ll + 2 k, BIC = -2 ll + k ln N, k the
#     number of free parameters, from the pseudo-likelihood with weights.
#   Cross-check of the generalized estimates (unweighted, OIM): VGAM::vglm(
#     cumulative(parallel = FALSE ~ ...)) at epsilon = 1e-14 must agree with
#     clm within 1e-6 (relative), and its log likelihood within 1e-10.

source("validation/r_validation_lib.R")
validation_lib_use("Script 23", c("ordinal", "VGAM", "brant", "marginaleffects"))
for (p in c("haven", "sandwich", "ordinal", "VGAM", "brant", "marginaleffects"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 23 needs the ", p, " package.")
versions <- c(R = paste(R.version$major, R.version$minor, sep = "."),
              ordinal = as.character(packageVersion("ordinal")),
              sandwich = as.character(packageVersion("sandwich")),
              marginaleffects = as.character(packageVersion("marginaleffects")),
              VGAM = as.character(packageVersion("VGAM")),
              brant = as.character(packageVersion("brant")),
              haven = as.character(packageVersion("haven")))

f1_levels <- c("Low income", "Middle income", "High income")
# The design columns, under their canonical names (script 22's)
xcols <- c(x1 = "x1", x2 = "x2", "f1Middle income" = "2.f1", "f1High income" = "3.f1")
zc <- qnorm(0.975)

# Data ---------------------------------------------------------------------------
# A data frame with y (integer category 1..J), yf (its factor), x1, x2, f1,
# cluster_id and w
read_ordinal <- function(path) {
  raw <- haven::read_dta(path)
  y <- as.integer(raw$y_ord)
  d <- data.frame(y = y, yf = factor(y), x1 = as.numeric(raw$x1), x2 = as.numeric(raw$x2),
                  f1 = factor(as.integer(raw$f1), 1:3, f1_levels),
                  cluster_id = as.integer(raw$cluster_id), w = as.numeric(raw$w))
  stopifnot(!anyNA(d), identical(sort(unique(d$y)), seq_len(max(d$y))))
  d
}
design <- function(d) {
  X <- cbind(x1 = d$x1, x2 = d$x2, "f1Middle income" = as.numeric(d$f1 == f1_levels[2]),
             "f1High income" = as.numeric(d$f1 == f1_levels[3]))
  colnames(X) <- xcols[colnames(X)]
  X
}

# Links: F, f = F', f'
link_fns <- function(link) {
  if (link == "logit") list(F = plogis, f = dlogis, df = function(z) { p <- plogis(z); p * (1 - p) * (1 - 2 * p) })
  else list(F = pnorm, f = dnorm, df = function(z) -z * dnorm(z))
}

# Fits ---------------------------------------------------------------------------
# The varying predictors of each model, as design columns
varying <- list(po = character(0), npl = "x2", full = unname(xcols))
fit_clm <- function(d, model, link, weighted) {
  ctl <- ordinal::clm.control(gradTol = 1e-12, relTol = 1e-12, maxIter = 200, convergence = "stop")
  fml <- switch(model, po = yf ~ x1 + x2 + f1, npl = yf ~ x1 + f1, full = yf ~ 1)
  nom <- switch(model, po = NULL, npl = ~ x2, full = ~ x1 + x2 + f1)
  args <- list(formula = fml, data = d, link = link, control = ctl)
  if (!is.null(nom)) args$nominal <- nom
  if (weighted) args$weights <- d$w
  do.call(ordinal::clm, args)
}

# A, with psi = A theta: theta the clm parameter vector (coef(fit)), psi as
# above. Built from clm's parameter names: "j|j+1" (a threshold, proportional
# odds), "j|j+1.(Intercept)" (a threshold, nominal model), "j|j+1.<column>"
# (a nominal effect delta_j), "<column>" (a location effect beta).
psi_map <- function(fit, J) {
  th <- names(coef(fit))
  k <- length(xcols)
  A <- matrix(0, (J - 1) * (k + 1), length(th), dimnames = list(NULL, th))
  ib <- function(j, v) (j - 1) * (k + 1) + match(v, xcols)
  ik <- function(j) (j - 1) * (k + 1) + k + 1
  cut_names <- paste0(seq_len(J - 1), "|", seq_len(J - 1) + 1)
  for (p in th) {
    if (p %in% cut_names) {
      A[ik(match(p, cut_names)), p] <- 1
    } else if (grepl("^[0-9]+\\|[0-9]+\\.", p)) {
      j <- match(sub("\\..*$", "", p), cut_names)
      v <- sub("^[0-9]+\\|[0-9]+\\.", "", p)
      if (v == "(Intercept)") A[ik(j), p] <- 1
      else for (jj in j) A[ib(jj, xcols[[v]]), p] <- -1
    } else {
      for (j in seq_len(J - 1)) A[ib(j, xcols[[p]]), p] <- 1
    }
  }
  stopifnot(all(rowSums(abs(A)) == 1))
  A
}
psi_parts <- function(psi, J) {
  k <- length(xcols)
  M <- matrix(psi, nrow = k + 1)            # column j: (b_j, kappa_j)
  list(B = t(M[1:k, , drop = FALSE]), kappa = M[k + 1, ])
}

# lambda_ij = kappa_j - x_i'b_j, an n x (J - 1) matrix
lambda <- function(pp, X) matrix(pp$kappa, nrow(X), length(pp$kappa), byrow = TRUE) - X %*% t(pp$B)

# The log likelihood and the scores dlog P_i / dpsi (n x length(psi)), weighted
loglik_scores <- function(psi, d, link, wv) {
  J <- max(d$y)
  X <- design(d)
  k <- ncol(X)
  lf <- link_fns(link)
  pp <- psi_parts(psi, J)
  L <- lambda(pp, X)
  Fc <- cbind(0, lf$F(L), 1)
  fc <- cbind(0, lf$f(L), 0)
  n <- nrow(X)
  P <- Fc[cbind(1:n, d$y + 1)] - Fc[cbind(1:n, d$y)]
  stopifnot(all(P > 0))
  S <- matrix(0, n, (J - 1) * (k + 1))
  for (j in seq_len(J - 1)) {
    g <- (fc[, j + 1] * (d$y == j) - fc[, j + 1] * (d$y == j + 1)) / P   # dlog P_i / dkappa_j
    S[, (j - 1) * (k + 1) + 1:k] <- -X * g
    S[, (j - 1) * (k + 1) + k + 1] <- g
  }
  list(ll = sum(wv * log(P)), S = S * wv)
}

# The variance of theta (clm's parameters) for an SE type
vcov_theta <- function(fit, A, d, link, se_type, wv) {
  V0 <- vcov(fit)[names(coef(fit)), names(coef(fit))]
  if (se_type == "oim") return(V0)
  S <- loglik_scores(drop(A %*% coef(fit)), d, link, wv)$S %*% A     # scores in theta
  n <- nrow(d)
  if (se_type == "robust") return(V0 %*% crossprod(S) %*% V0 * n / (n - 1))
  Sg <- rowsum(S, d$cluster_id)
  G <- nrow(Sg)
  V0 %*% crossprod(Sg) %*% V0 * G / (G - 1)
}

# Stata's parameter names and the map from psi: ologit/oprobit (beta, cuts);
# the generalized model equation by equation (b_j, _cons_j = -kappa_j)
stata_map <- function(model, J) {
  k <- length(xcols)
  if (model == "po") {
    nm <- c(unname(xcols), paste0("cut", seq_len(J - 1)))
    S <- matrix(0, length(nm), (J - 1) * (k + 1), dimnames = list(nm, NULL))
    for (v in seq_len(k)) S[v, v] <- 1
    for (j in seq_len(J - 1)) S[k + j, (j - 1) * (k + 1) + k + 1] <- 1
  } else {
    nm <- unlist(lapply(seq_len(J - 1), function(j) paste0("eq", j, ":", c(unname(xcols), "_cons"))))
    S <- diag((J - 1) * (k + 1))
    dimnames(S) <- list(nm, NULL)
    for (j in seq_len(J - 1)) S[(j - 1) * (k + 1) + k + 1, (j - 1) * (k + 1) + k + 1] <- -1
  }
  S
}

# Margins ------------------------------------------------------------------------
# For rows X0 (n x k), the probability of category m averaged with weights
# wv, and its gradient in psi
avg_prob <- function(pp, X0, m, lf, wv) {
  J <- length(pp$kappa) + 1
  k <- ncol(X0)
  L <- lambda(pp, X0)
  W <- sum(wv)
  g <- numeric((J - 1) * (k + 1))
  val <- 0
  for (j in c(m, m - 1)) {
    if (j < 1 || j > J - 1) next
    s <- if (j == m) 1 else -1
    val <- val + s * sum(wv * lf$F(L[, j])) / W
    fj <- lf$f(L[, j])
    g[(j - 1) * (k + 1) + 1:k] <- g[(j - 1) * (k + 1) + 1:k] - s * colSums(wv * fj * X0) / W
    g[(j - 1) * (k + 1) + k + 1] <- g[(j - 1) * (k + 1) + k + 1] + s * sum(wv * fj) / W
  }
  if (m == J) val <- val + 1
  list(value = val, grad = g)
}
# The average derivative of P(y = m) in continuous column v, and its gradient
avg_deriv <- function(pp, X0, m, v, lf, wv) {
  J <- length(pp$kappa) + 1
  k <- ncol(X0)
  iv <- match(v, colnames(X0))
  L <- lambda(pp, X0)
  W <- sum(wv)
  g <- numeric((J - 1) * (k + 1))
  val <- 0
  for (j in c(m, m - 1)) {
    if (j < 1 || j > J - 1) next
    s <- if (j == m) -1 else 1                 # dP_m/dx_v = -b_vm f(l_m) + b_v,m-1 f(l_m-1)
    b <- pp$B[j, iv]
    fj <- lf$f(L[, j])
    dfj <- lf$df(L[, j])
    val <- val + s * b * sum(wv * fj) / W
    blk <- (j - 1) * (k + 1)
    g[blk + 1:k] <- g[blk + 1:k] + s * (sum(wv * fj) / W * (seq_len(k) == iv) - b * colSums(wv * dfj * X0) / W)
    g[blk + k + 1] <- g[blk + k + 1] + s * b * sum(wv * dfj) / W
  }
  list(value = val, grad = g)
}
set_level <- function(X, level) {
  X[, c("2.f1", "3.f1")] <- 0
  if (level > 1) X[, paste0(level, ".f1")] <- 1
  X
}
# AMEs (at = "average") or MEMs (at = "means"), and predicted probabilities;
# a data frame of term, value and gradient rows
margins_psi <- function(psi, d, link, wv, J, at = c("average", "means", "pm")) {
  at <- match.arg(at)
  lf <- link_fns(link)
  pp <- psi_parts(psi, J)
  X <- design(d)
  if (at == "means") {
    X <- matrix(colSums(wv * X) / sum(wv), nrow = 1, dimnames = list(NULL, colnames(X)))
    wv <- 1
  }
  out <- list()
  for (m in seq_len(J)) {
    if (at == "pm") {
      for (l in 1:3) out[[paste0(l, ".f1:out", m)]] <- avg_prob(pp, set_level(X, l), m, lf, wv)
      next
    }
    for (v in c("x1", "x2")) out[[paste0(v, ":out", m)]] <- avg_deriv(pp, X, m, v, lf, wv)
    base <- avg_prob(pp, set_level(X, 1), m, lf, wv)
    for (l in 2:3) {
      lv <- avg_prob(pp, set_level(X, l), m, lf, wv)
      out[[paste0(l, ".f1:out", m)]] <- list(value = lv$value - base$value, grad = lv$grad - base$grad)
    }
  }
  list(term = names(out), value = vapply(out, `[[`, 0, "value"),
       G = do.call(rbind, lapply(out, `[[`, "grad")), at = if (at == "means") X[1, ] else NULL)
}

# marginaleffects for the proportional odds model: AMEs (avg_slopes) or
# predicted probabilities by f1 level (avg_predictions), given the reference
# variance Vt of clm's parameters, under script 22's term names. Not used for
# the generalized models: on a clm(nominal = ) fit avg_slopes() silently
# omits the varying predictor and predict() fails on new data (O2 checks).
me_margins <- function(fit, d, blk, Vt, weighted) {
  wts <- if (weighted) d$w else FALSE
  if (blk == "ame") {
    a <- as.data.frame(marginaleffects::avg_slopes(fit, vcov = Vt, wts = wts, numderiv = "richardson"))
    lev <- ifelse(a$term == "f1", ifelse(startsWith(a$contrast, f1_levels[2]), "2.f1", "3.f1"), a$term)
    stopifnot(all(a$term != "f1" | startsWith(a$contrast, f1_levels[2]) | startsWith(a$contrast, f1_levels[3])))
  } else {
    a <- as.data.frame(marginaleffects::avg_predictions(fit, variables = "f1", vcov = Vt, wts = wts, numderiv = "richardson"))
    lev <- paste0(as.integer(a$f1), ".f1")
  }
  data.frame(term = paste0(lev, ":out", a$group), estimate = a$estimate, std.error = a$std.error)
}

# The Brant test ------------------------------------------------------------------
# Binary logits of 1(y > j) on (1, X), refined until the gradient is below 1e-10
binary_logit <- function(Z, yb) {
  fit <- glm.fit(Z, yb, family = binomial(), control = list(epsilon = 1e-14, maxit = 100))
  for (rerun in 1:20) {
    grad <- max(abs(crossprod(Z, yb - fit$fitted.values)))
    if (grad < 1e-10) break
    fit <- glm.fit(Z, yb, start = fit$coefficients, family = binomial(), control = list(epsilon = 1e-14, maxit = 100))
  }
  stopifnot(fit$converged, grad < 1e-10)
  fit
}
brant_test <- function(d) {
  X <- design(d)
  Z <- cbind("_cons" = 1, X)
  J <- max(d$y)
  k <- ncol(X)
  fits <- lapply(seq_len(J - 1), function(j) binary_logit(Z, as.numeric(d$y > j)))
  P <- sapply(fits, `[[`, "fitted.values")              # P(y > j) from each binary fit
  B <- sapply(fits, `[[`, "coefficients")               # (k + 1) x (J - 1)
  inv <- lapply(seq_len(J - 1), function(j) solve(crossprod(Z, Z * (P[, j] * (1 - P[, j])))))
  V <- matrix(0, (J - 1) * (k + 1), (J - 1) * (k + 1))
  for (j in seq_len(J - 1)) for (l in seq_len(J - 1)) {
    a <- min(j, l)
    b <- max(j, l)
    V[(j - 1) * (k + 1) + 1:(k + 1), (l - 1) * (k + 1) + 1:(k + 1)] <-
      inv[[j]] %*% crossprod(Z, Z * (P[, b] * (1 - P[, a]))) %*% inv[[l]]
  }
  keep <- as.vector(sapply(seq_len(J - 1), function(j) (j - 1) * (k + 1) + 1 + 1:k))
  bs <- as.vector(B[-1, ])
  Vs <- V[keep, keep]
  D <- do.call(rbind, lapply(2:(J - 1), function(j) {
    m <- matrix(0, k, (J - 1) * k)
    m[, 1:k] <- diag(k)
    m[, (j - 1) * k + 1:k] <- -diag(k)
    m
  }))
  wald <- function(Dm) drop(t(Dm %*% bs) %*% solve(Dm %*% Vs %*% t(Dm), Dm %*% bs))
  chi2 <- c("_all" = wald(D), setNames(vapply(seq_len(k), function(v) wald(D[seq(v, nrow(D), by = k), , drop = FALSE]), 0), colnames(X)))
  df <- c((J - 2) * k, rep(J - 2, k))
  data.frame(term = names(chi2), chi2 = unname(chi2), df = df, p = pchisq(unname(chi2), df, lower.tail = FALSE))
}

# Long-form rows ------------------------------------------------------------------
rows <- function(block, term, quantity, value, col = "")
  data.frame(block = block, term = term, col = col, quantity = quantity, value = as.numeric(value), stringsAsFactors = FALSE)
table_rows <- function(block, term, est, se, test = rep(TRUE, length(est))) {
  z <- ifelse(test, est / se, NA)
  rbind(rows(block, term, "b", est), rows(block, term, "se", se), rows(block, term, "z", z),
        rows(block, term, "pvalue", ifelse(test, 2 * pnorm(-abs(z)), NA)),
        rows(block, term, "ll", est - zc * se), rows(block, term, "ul", est + zc * se))
}
vcov_rows <- function(block, V) {
  g <- expand.grid(i = seq_len(nrow(V)), j = seq_len(ncol(V)))
  rows(block, rownames(V)[g$i], "V", V[cbind(g$i, g$j)], col = colnames(V)[g$j])
}

# One reference fit: every block, as a long-form data frame
reference_fit <- function(d, data_name, model, link, case, po_ll = NULL) {
  weighted <- startsWith(case, "pw_")
  se_type <- sub("pw_", "", case)
  wv <- if (weighted) d$w else rep(1, nrow(d))
  J <- max(d$y)
  n <- nrow(d)
  fit <- fit_clm(d, model, link, weighted)
  A <- psi_map(fit, J)
  psi <- drop(A %*% coef(fit))
  ls <- loglik_scores(psi, d, link, wv)
  gradient <- max(abs(colSums(ls$S %*% A)))
  stopifnot(gradient < 1e-9, abs(ls$ll - as.numeric(logLik(fit))) < 1e-9 * abs(ls$ll))
  Vt <- vcov_theta(fit, A, d, link, se_type, wv)
  if (model == "po") {
    # Checks of the hand-written scores and sandwich against sandwich's
    ef <- sandwich::estfun(fit)[, names(coef(fit))]
    stopifnot(max(abs(ef - ls$S %*% A)) < 1e-9)
    if (se_type == "robust") {
      Vs <- sandwich::sandwich(fit)[names(coef(fit)), names(coef(fit))] * n / (n - 1)
      stopifnot(max(abs(Vs - Vt) / abs(Vt)) < 1e-10)
    }
    if (se_type == "cluster") {
      Vs <- sandwich::vcovCL(fit, cluster = ~cluster_id, type = "HC0")[names(coef(fit)), names(coef(fit))]
      stopifnot(max(abs(Vs - Vt) / abs(Vt)) < 1e-10)
    }
  }
  Vp <- A %*% Vt %*% t(A)
  Sm <- stata_map(model, J)
  b <- drop(Sm %*% psi)
  V <- Sm %*% Vp %*% t(Sm)
  dimnames(V) <- list(names(b), names(b))
  se <- sqrt(diag(V))
  is_cut <- grepl("^cut|:_cons$", names(b)) & model == "po"

  # Fit statistics
  W <- sum(wv)
  Wj <- tapply(wv, factor(d$y, seq_len(J)), sum)
  ll0 <- sum(Wj * log(Wj / W))
  slope_par <- !grepl("^[0-9]+\\|[0-9]+(\\.\\(Intercept\\))?$", names(coef(fit)))
  bs <- coef(fit)[slope_par]
  chi2 <- if (se_type == "oim") 2 * (ls$ll - ll0) else drop(bs %*% solve(Vt[slope_par, slope_par], bs))
  G <- length(unique(d$cluster_id))
  kp <- length(coef(fit))
  out <- rbind(
    table_rows("coef", names(b), b, se, test = !is_cut),
    vcov_rows("coef", V),
    rows("fit", "", c("N", "N_clust", "ll", "ll_0", "chi2", "df_m", "p", "r2_p", "rank", "k_cat", "sum_w"),
         c(n, if (se_type == "cluster") G else NA, ls$ll, ll0, chi2, sum(slope_par),
           pchisq(chi2, sum(slope_par), lower.tail = FALSE), 1 - ls$ll / ll0, kp, J, W)),
    rows("ic", "", c("N", "ll0", "ll", "df", "AIC", "BIC"), c(n, ll0, ls$ll, kp, -2 * ls$ll + 2 * kp, -2 * ls$ll + kp * log(n))))

  # Odds ratios
  if (link == "logit") {
    tr <- if (model == "po") !is_cut else rep(TRUE, length(b))
    lo <- b - zc * se
    hi <- b + zc * se
    out <- rbind(out,
      rows("or", names(b), "b", ifelse(tr, exp(b), b)), rows("or", names(b), "se", ifelse(tr, exp(b) * se, se)),
      rows("or", names(b), "z", ifelse(is_cut, NA, b / se)), rows("or", names(b), "pvalue", ifelse(is_cut, NA, 2 * pnorm(-abs(b / se)))),
      rows("or", names(b), "ll", ifelse(tr, exp(lo), lo)), rows("or", names(b), "ul", ifelse(tr, exp(hi), hi)))
  }

  # Margins: analytic everywhere; for the proportional odds AMEs and
  # predicted probabilities the reference values are marginaleffects'
  # (numderiv = "richardson"), which must agree with the analytic ones
  for (blk in c("ame", "mem", "pm")) {
    mg <- margins_psi(psi, d, link, wv, J, at = c(ame = "average", mem = "means", pm = "pm")[[blk]])
    val <- mg$value
    mse <- sqrt(diag(mg$G %*% Vp %*% t(mg$G)))
    if (model == "po" && blk != "mem") {
      me <- me_margins(fit, d, blk, Vt, weighted)
      m <- match(mg$term, me$term)
      close <- function(a, b) all(abs(a - b) <= pmax(1e-6 * abs(b), 1e-9))
      stopifnot(!anyNA(m), close(me$estimate[m], val), close(me$std.error[m], mse))
      val <- me$estimate[m]
      mse <- me$std.error[m]
    }
    out <- rbind(out, table_rows(blk, mg$term, val, mse))
    if (blk == "mem") out <- rbind(out, rows("mem", c("x1", "x2", "1.f1", "2.f1", "3.f1"), "at",
                                             c(mg$at[c("x1", "x2")], 1 - sum(mg$at[c("2.f1", "3.f1")]), mg$at[c("2.f1", "3.f1")])))
  }

  # The Brant test: proportional odds, logit, OIM, unweighted
  brant_gap <- NA_real_
  if (model == "po" && link == "logit" && case == "oim") {
    bt <- brant_test(d)
    out <- rbind(out, rows("brant", bt$term, "chi2", bt$chi2), rows("brant", bt$term, "df", bt$df),
                 rows("brant", bt$term, "p", bt$p), rows("brant", "_all", "chi2_oparallel", bt$chi2[1]))
    # Reported, not a reference: brant::brant()'s per-predictor rows sit
    # about 1e-4 from the formula (1.1e-4 on the O0 data), so they fail the
    # 1e-6 rule; a gap above 1e-3 would mean a different statistic
    d_b <- data.frame(yo = factor(d$y, ordered = TRUE), design(d))
    names(d_b) <- c("yo", "x1", "x2", "d2", "d3")
    pf <- MASS::polr(yo ~ x1 + x2 + d2 + d3, data = d_b, Hess = TRUE)
    bb <- utils::capture.output(bm <- brant::brant(pf))
    gap <- max(abs(bm[-1, "X2"] - bt$chi2[-1]) / bt$chi2[-1])
    stopifnot(gap < 1e-3)
    brant_gap <- gap
  }

  # Constraint tests: generalized models
  if (model != "po") {
    vv <- varying[[model]]
    k <- length(xcols)
    R <- do.call(rbind, lapply(vv, function(v) {
      t(vapply(2:(J - 1), function(j) {
        r <- numeric((J - 1) * (k + 1))
        r[match(v, xcols)] <- 1
        r[(j - 1) * (k + 1) + match(v, xcols)] <- -1
        r
      }, numeric((J - 1) * (k + 1))))
    }))
    wald <- drop(t(R %*% psi) %*% solve(R %*% Vp %*% t(R), R %*% psi))
    out <- rbind(out, rows("ctest", "wald", c("chi2", "df", "p"), c(wald, nrow(R), pchisq(wald, nrow(R), lower.tail = FALSE))))
    if (se_type == "oim") {
      lr <- 2 * (ls$ll - po_ll)
      out <- rbind(out, rows("ctest", "lr", c("chi2", "df", "p"), c(lr, nrow(R), pchisq(lr, nrow(R), lower.tail = FALSE))))
    }
    # Cross-check against VGAM (unweighted, OIM)
    # vglm fits logit P(y <= j) = alpha_j + x'beta_j, so kappa_j = alpha_j
    # and b_j = -beta_j; a parallel term has one coefficient, named without
    # ":j"
    if (case == "oim") {
      fam <- VGAM::cumulative(link = if (link == "logit") "logitlink" else "probitlink",
                              parallel = if (model == "npl") FALSE ~ x2 else FALSE)
      vg <- suppressWarnings(VGAM::vglm(yf ~ x1 + x2 + f1, family = fam, data = d,
                                        control = VGAM::vglm.control(epsilon = 1e-14, maxit = 200)))
      stopifnot(abs(as.numeric(logLik(vg)) - ls$ll) < 1e-10 * abs(ls$ll))
      cv <- VGAM::coef(vg)
      pp <- psi_parts(psi, J)
      vk <- cv[paste0("(Intercept):", seq_len(J - 1))]
      vB <- sapply(names(xcols), function(v) {
        nm <- paste0(v, ":", seq_len(J - 1))
        -(if (all(nm %in% names(cv))) cv[nm] else rep(cv[[v]], J - 1))
      })
      stopifnot(max(abs(c(vk - pp$kappa, vB - pp$B)) / abs(c(pp$kappa, pp$B))) < 1e-6)
    }
  }

  out <- cbind(data.frame(case = "main", data = data_name, model = model, link = link, se_type = se_type,
                          weights = if (weighted) "w" else "none", stringsAsFactors = FALSE), out)
  attr(out, "versions") <- versions
  attr(out, "convergence") <- c(gradient = gradient, clm_max_gradient = fit$maxGradient, iterations = fit$niter[[1]],
                                brant_pkg_gap = brant_gap)
  out
}

# Main ---------------------------------------------------------------------------
main <- function() {
  cat("Versions:", paste(names(versions), versions, collapse = ", "), "\n")
  # RAIDERMETRICS_REF_DIR redirects the output for a dry run outside the repository
  ref_dir <- Sys.getenv("RAIDERMETRICS_REF_DIR", "validation/reference")
  cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
  plan <- rbind(
    expand.grid(data = "ord", model = "po", link = c("logit", "probit"), case = cases, stringsAsFactors = FALSE),
    expand.grid(data = "npo", model = "po", link = c("logit", "probit"), case = "oim", stringsAsFactors = FALSE),
    expand.grid(data = "npo", model = c("npl", "full"), link = c("logit", "probit"), case = cases, stringsAsFactors = FALSE))
  files <- file.path(ref_dir, sprintf("r_ordreg_%s_%s_%s_%s.rds", plan$data, plan$model, plan$link, plan$case))
  if (any(file.exists(files)))
    stop("Reference files exist and are never overwritten: ", paste(files[file.exists(files)], collapse = ", "))
  # Every namespace loaded so far, before any file is written; again at the end
  validation_lib_check("Script 23")
  dat <- list(ord = read_ordinal("validation/data/sim_ordinal.dta"),
              npo = read_ordinal("validation/data/sim_ordinal_npo.dta"))
  stopifnot(nrow(dat$ord) == 2000, nrow(dat$npo) == 2000)
  po_ll <- list()
  for (i in seq_len(nrow(plan))) {
    p <- plan[i, ]
    out <- reference_fit(dat[[p$data]], p$data, p$model, p$link, p$case, po_ll = po_ll[[p$link]])
    if (p$data == "npo" && p$model == "po") po_ll[[p$link]] <- out$value[out$block == "fit" & out$quantity == "ll"]
    saveRDS(out, files[i])
    cv <- attr(out, "convergence")
    x1 <- out[out$block == "coef" & out$term %in% c("x1", "eq1:x1") & out$quantity %in% c("b", "se"), "value"]
    cat(sprintf("%-3s %-4s %-6s %-10s wrote %s (%d rows); gradient %.1e, %d iterations; x1: b %.10f, se %.10f\n",
                p$data, p$model, p$link, p$case, basename(files[i]), nrow(out), cv[["gradient"]], as.integer(cv[["iterations"]]),
                x1[1], x1[2]))
  }
}
if (sys.nframe() == 0L) {
  main()
  validation_lib_check("Script 23")
}
