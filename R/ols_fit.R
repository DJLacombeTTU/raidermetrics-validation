# ols_fit.R
#
# The plain OLS estimator (PILOT_SPEC.md, Sections 1, 2 and 8): classical,
# HC1, HC3 and CR1 standard errors, and probability weights with HC1 or CR1,
# matching Stata's regress. Base R only: no jmvcore (CLAUDE.md, hard rule 6),
# no sandwich, no lm(), no formulas.
#
# Arguments
#   data     a data frame; variables are named by their exact column names
#   dep      the dependent variable (numeric)
#   covs     numeric predictors
#   factors  categorical predictors (treatment contrasts on the first level
#            present in the estimation sample; ordered factors are unordered)
#   seType   "hc1", "classical", "hc3" or "cluster"
#   cluster  the cluster variable, used only when seType is "cluster"
#   weights  an optional probability-weight variable, Stata's [pweight=];
#            allowed only with seType "hc1" or "cluster"
#   ciWidth  confidence level in percent
#   modelTerms, transforms, ame, mem, predMargins, cme, cmeDiff,
#            turningPoints, termTests, varTests   1.1.0's terms and effects
#            (INTERACTIONS_SPEC.md, Section 6.1; R/terms_effects.R)
#   depTransform  "none" (1.0.0), "log" or "ihs": the outcome's
#            transformation (Sections 3.10, 3.11; R/terms_outcome.R), which
#            adds percent_effects (log) or elasticities and units_check (ihs),
#            each table with its variance; .unitsCheck is internal (FALSE in
#            the units check's own refit)
#
# With weights w, the fit is computed on sqrt(w) X and sqrt(w) y, so the HC1
# and CR1 code of ols_vcov() gives the Section 8 formulas unchanged. Residuals
# and fitted values are on the original scale; R-squared uses the weighted
# mean of y, and root MSE rescales the weights to sum to n, as Stata does.
#
# Returns a list of class "raidermetrics_ols":
#   coefs      one row per term: key, label, type, variable, level, estimate,
#              se, t, df, p, lower, upper, omitted, omit_reason
#   fit        n, n_dropped, k, df_m, df_r, r2, r2_adj, rmse, F, F_df1, F_df2,
#              F_p, t_crit, n_clusters, se_type, ci_width, reference_levels,
#              weighted, sum_w (NA unweighted), n_negative_weights, n_zero_weights
#   vcov       variance matrix of the identified terms, labeled by key
#   fitted, residuals   over the estimation sample
#   notes      list of list(code, data)
# Data problems that prevent estimation signal a "raidermetrics_reject"
# condition with a code (conditions.R).

ols_fit <- function(data, dep, covs = character(0), factors = character(0),
                    seType = c("hc1", "classical", "hc3", "cluster"),
                    cluster = NULL, weights = NULL, ciWidth = 95, modelTerms = NULL, transforms = NULL,
                    ame = FALSE, mem = FALSE, predMargins = FALSE, cme = NULL, cmeDiff = FALSE,
                    turningPoints = FALSE, termTests = FALSE, varTests = FALSE, depTransform = "none",
                    .unitsCheck = TRUE) {
  te_check_args(cme, cmeDiff, turningPoints, termTests, varTests)
  depTransform <- te_dep_transform_arg(depTransform)
  for (a in c("ame", "mem", "predMargins")) {
    v <- get(a)
    if (!is.logical(v) || length(v) != 1 || is.na(v)) rm_reject("bad_argument", argument = a)
  }
  se_types <- c("hc1", "classical", "hc3", "cluster")
  if (missing(seType)) seType <- se_types[1]
  if (!is.character(seType) || length(seType) != 1 || !(seType %in% se_types)) {
    rm_reject("bad_argument", argument = "seType")
  }
  if (!is.numeric(ciWidth) || length(ciWidth) != 1 || is.na(ciWidth) || ciWidth <= 0 || ciWidth >= 100) {
    rm_reject("bad_argument", argument = "ciWidth")
  }
  clustered <- seType == "cluster"
  weighted <- !is.null(weights)
  # Stata allows pweights only with vce(robust) and vce(cluster)
  if (weighted && !(seType %in% c("hc1", "cluster"))) rm_reject("weights_se_not_allowed", seType = seType)

  prep <- ols_prepare(data, dep, covs, factors, cluster, clustered, weights, modelTerms, transforms)
  # the outcome's transformation (Sections 3.10, 3.11): the model is fitted
  # to ln(y) or asinh(y); y in its own units is kept for the elasticities
  y_raw <- prep$y
  y <- te_dep_apply(prep$y, depTransform, dep)
  X <- prep$X
  n <- prep$n
  terms <- prep$terms
  notes <- prep$notes
  w <- prep$w
  sum_w <- if (weighted) sum(w) else NA_real_

  # The weighted fit is ordinary least squares on sqrt(w) X and sqrt(w) y
  Xq <- X
  yq <- y
  if (weighted) {
    Xq <- X * sqrt(w)
    yq <- y * sqrt(w)
  }

  # QR with lm()'s routine and tolerance, so the same collinear term is dropped
  cc <- collinear_columns(Xq, prep$col_keys)
  qrX <- cc$qr
  k <- cc$k
  idx <- cc$idx
  if (length(cc$collinear) > 0) {
    terms$omit_reason[match(cc$collinear, terms$key)] <- "collinear"
    notes[[length(notes) + 1]] <- rm_note("collinear_omitted", keys = cc$collinear)
  }
  if (n - k < 1) rm_reject("too_few_observations", n = n, k = k)

  G <- NA_integer_
  if (clustered) {
    G <- length(unique(prep$g))
    if (G < 2) rm_reject("too_few_clusters", G = G)
    if (G < 30) notes[[length(notes) + 1]] <- rm_note("few_clusters", G = G)
  }
  df_r <- if (clustered) G - 1L else n - k

  # Identified columns in their original order
  o <- order(idx)
  A <- chol2inv(qr.R(qrX)[seq_len(k), seq_len(k), drop = FALSE])[o, o, drop = FALSE]
  idx <- idx[o]
  id_keys <- prep$col_keys[idx]
  X1 <- X[, idx, drop = FALSE]

  constant_dep <- all(y == y[1])
  if (constant_dep) {
    # Stata omits every slope, reports the intercept as the constant with a
    # missing SE, R-squared missing, root MSE 0, and F missing
    b <- c(y[1], rep(0, k - 1))
    fitted <- rep(y[1], n)
    u <- rep(0, n)
    V <- matrix(NA_real_, k, k)
    terms$omit_reason[match(id_keys[-1], terms$key)] <- "dep_constant"
    notes[[length(notes) + 1]] <- rm_note("dep_constant")
  } else if (weighted) {
    # Weights are allowed only with HC1 and CR1, which use no leverages
    b <- qr.coef(qrX, yq)[idx]
    fitted <- drop(X1 %*% b)
    u <- y - fitted
    V <- ols_vcov(seType, Xq[, idx, drop = FALSE], sqrt(w) * u, A, NULL, prep$g)
  } else {
    b <- qr.coef(qrX, y)[idx]
    fitted <- qr.fitted(qrX, y)
    u <- qr.resid(qrX, y)
    h <- rowSums(qr.Q(qrX)[, seq_len(k), drop = FALSE]^2)
    if (seType == "hc3" && any(h >= 1 - leverage_one_tol)) {
      notes[[length(notes) + 1]] <- rm_note("hc3_leverage_one", n = sum(h >= 1 - leverage_one_tol))
    }
    V <- ols_vcov(seType, X1, u, A, h, prep$g)
  }
  # An exact fit (RELEASE_1_0_PLAN.md, R3, N1): the residuals are zero up to
  # rounding, so residual-based standard errors would turn rounding noise
  # into significant coefficients. The estimates are kept; the SEs, tests,
  # CIs and the F test are blank, with a Notice
  exact_fit <- FALSE
  if (!constant_dep) {
    ybar <- if (weighted) sum(w * y) / sum_w else mean(y)
    tss <- if (weighted) sum(w * (y - ybar)^2) else sum((y - ybar)^2)
    rss0 <- if (weighted) sum(w * u^2) else sum(u^2)
    exact_fit <- rss0 <= 1e-24 * tss
  }
  if (exact_fit) {
    V <- matrix(NA_real_, k, k)
    notes[[length(notes) + 1]] <- rm_note("exact_fit")
  }
  dimnames(V) <- list(id_keys, id_keys)
  names(b) <- id_keys

  # Coefficient table
  level <- ciWidth / 100
  t_crit <- stats::qt(1 - (1 - level) / 2, df_r)
  se <- sqrt(diag(V))
  tstat <- b / se
  p <- 2 * stats::pt(-abs(tstat), df_r)

  terms$omitted <- !is.na(terms$omit_reason)
  est <- match(terms$key, id_keys)
  est[terms$omitted] <- NA
  coefs <- data.frame(
    key = terms$key, label = terms$label, type = terms$type,
    variable = terms$variable, level = terms$level,
    estimate = unname(b[est]), se = unname(se[est]), t = unname(tstat[est]),
    df = ifelse(terms$omitted, NA_real_, df_r), p = unname(p[est]),
    lower = unname(b[est] - t_crit * se[est]), upper = unname(b[est] + t_crit * se[est]),
    omitted = terms$omitted, omit_reason = terms$omit_reason,
    stringsAsFactors = FALSE
  )

  # Fit statistics
  rss <- if (weighted) sum(w * u^2) else sum(u^2)
  if (constant_dep) {
    r2 <- NA_real_
    r2_adj <- NA_real_
    ftest <- list(F = NA_real_, df1 = if (seType == "classical") k - 1L else 0L,
                  df2 = df_r, p = NA_real_, note = NULL)
  } else {
    mss <- if (k == 1) {
      0
    } else if (weighted) {
      sum(w * (fitted - sum(w * y) / sum_w)^2)
    } else {
      sum((fitted - mean(y))^2)
    }
    r2 <- mss / (mss + rss)
    r2_adj <- 1 - (1 - r2) * (n - 1) / (n - k)
    ftest <- if (exact_fit) list(F = NA_real_, df1 = k - 1L, df2 = df_r, p = NA_real_, note = NULL) else
      ols_f_test(seType, b, V, df_r)
  }
  if (!is.null(ftest$note)) notes[[length(notes) + 1]] <- ftest$note

  fit <- list(
    n = n, n_dropped = prep$n_dropped, k = k, df_m = k - 1L, df_r = df_r,
    r2 = r2, r2_adj = r2_adj,
    rmse = if (weighted) sqrt(n / sum_w * rss / (n - k)) else sqrt(rss / (n - k)),
    F = ftest$F, F_df1 = ftest$df1, F_df2 = ftest$df2, F_p = ftest$p,
    t_crit = t_crit, n_clusters = G, se_type = seType, ci_width = ciWidth,
    reference_levels = prep$reference_levels,
    weighted = weighted, sum_w = sum_w,
    n_negative_weights = prep$n_negative_weights, n_zero_weights = prep$n_zero_weights
  )

  # Marginal effects, margins, conditional effects, turning points and the
  # tests of model terms (INTERACTIONS_SPEC.md, Sections 3.2 to 3.9, and 4:
  # new in Linear Regression, OD-7), each only when asked for: the
  # prediction is X b, its derivative D b, t on df_r; the tests Wald F on
  # (q, df_r) with the analysis's variance (the classical one: the nested
  # model's F)
  extra <- list()
  opts <- list(cme = cme, cmeDiff = cmeDiff, turningPoints = turningPoints, termTests = termTests, varTests = varTests)
  if (ame || mem || predMargins || !is.null(cme) || turningPoints || termTests || varTests || depTransform != "none") {
    w1 <- if (weighted) w else rep(1, n)
    eff <- te_single_effects(prep, terms, prep$sample, prep$sample, data, list(), id_keys, X1, b, V, w1, ols_te_model(b),
                             t_crit, opts, test_type = "F", df = df_r, df_r = df_r,
                             delta = function(est, J, V, crit) ols_delta_table(est, J, V, crit, df_r), pm = predMargins)
    if (ame) {
      extra$ame <- te_mark_blank(ols_fill_rows(eff$slope_rows, eff$ame_t$table), eff$ame$blank)
      extra$ame_vcov <- eff$ame_t$vcov
    }
    if (mem) {
      extra$mem <- te_mark_blank(ols_fill_rows(eff$slope_rows, eff$mem_t$table), eff$mem$blank)
      extra$mem_vcov <- eff$mem_t$vcov
      extra$mem_at <- eff$mem_at
    }
    if (predMargins) {
      extra$pred_margins <- te_mark_blank(ols_fill_rows(eff$pm_rows, eff$pm_t$table), eff$pm$blank)
      extra$pm_vcov <- eff$pm_t$vcov
    }
    ex <- eff$extra
    # an exact fit or a constant outcome: the tests are blank with the fit's
    # own Notice, not a rank footnote (standing rule 9, N1)
    if (exact_fit || constant_dep) {
      for (nm in c("term_tests", "var_tests")) {
        if (!is.null(ex[[nm]])) {
          ex[[nm]]$stat <- NA_real_
          ex[[nm]]$p <- NA_real_
          ex[[nm]]$omit_reason <- if (exact_fit) "exact_fit" else "dep_constant"
        }
      }
      eff$notes <- Filter(function(nt) nt$code != "wald_rank", eff$notes)
    }
    extra <- c(extra, ex)
    shown <- c(if (ame) "ame", if (mem) "mem", if (predMargins) "pred_margins")
    notes <- c(notes, Filter(function(nt) !(nt$code == "effect_not_identified" && nt$data$block %in%
                                            setdiff(c("ame", "mem", "pred_margins"), shown)), eff$notes))
    # a log or IHS outcome: the Percentage Effects or Elasticities table and
    # the units check (R/terms_outcome.R)
    if (depTransform != "none") {
      refit <- if (depTransform == "ihs" && .unitsCheck) te_units_refit(data, dep, function(d2) {
        ols_fit(d2, dep, covs, factors, seType = seType, cluster = cluster, weights = weights, ciWidth = ciWidth,
                modelTerms = modelTerms, transforms = transforms, depTransform = "ihs", .unitsCheck = FALSE)
      })
      oc <- te_outcome_tables(eff, ols_te_model(b), prep$record, depTransform, y_raw, b, V, t_crit, df_r, refit)
      extra <- c(extra, oc$extra)
      notes <- c(notes, oc$notes)
    }
  }

  structure(
    c(list(coefs = coefs, fit = fit, vcov = V, fitted = unname(fitted), residuals = unname(u), notes = notes), extra,
      list(positions = prep$sample$rows)),
    class = "raidermetrics_ols"
  )
}

# The prediction of ols_fit() and panelreg_fit() for the effects machinery
# (R/terms_effects.R): the linear prediction X b, its weighted average over a
# design (Jacobian the column means) and, given the derivative rows D, the
# weighted average of D b (Jacobian the means of D)
ols_te_model <- function(b) {
  list(
    S = 1L, scales = "",
    pred = function(Xs, w, st = NULL) {
      X <- Xs$x
      W <- sum(w)
      list(est = sum(w * drop(X %*% b)) / W, J = matrix(colSums(X * w) / W, 1))
    },
    slope = function(Xs, Ds, w, st = NULL) {
      D <- Ds$x
      W <- sum(w)
      list(est = sum(w * drop(D %*% b)) / W, J = matrix(colSums(D * w) / W, 1))
    }
  )
}

# t inference on df for estimates with Jacobian J against V
ols_delta_table <- function(est, J, V, crit, df) {
  Vm <- J %*% V %*% t(J)
  se <- sqrt(pmax(diag(Vm), 0))
  tstat <- est / se
  # a standard error zero to numerical precision: no test (R/terms_effects.R)
  tstat[se_zero_numerical(J, V, diag(Vm))] <- NA_real_
  dimnames(Vm) <- list(names(est), names(est))
  list(table = data.frame(key = names(est), estimate = unname(est), se = unname(se), t = unname(tstat),
                          df = rep(df, length(est)), p = unname(2 * stats::pt(-abs(tstat), df)),
                          lower = unname(est - crit * se), upper = unname(est + crit * se), stringsAsFactors = FALSE),
       vcov = Vm)
}

# Rows of a margins table with t inference (binreg_fill_rows() with t, df)
ols_fill_rows <- function(rows, table) {
  m <- match(rows$key, table$key)
  out <- rows[c("key", "label", "type", "variable", "level")]
  for (col in c("estimate", "se", "t", "df", "p", "lower", "upper")) out[[col]] <- table[[col]][m]
  out$omitted <- is.na(m)
  out$omit_reason <- ifelse(is.na(m), ifelse(is.na(rows$omit_reason), "collinear", rows$omit_reason), NA_character_)
  rownames(out) <- NULL
  out
}