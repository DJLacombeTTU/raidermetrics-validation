# 16_r_binary_reference.R
#
# The independent R references for the binary regression analysis
# (LOGIT_SPEC.md, Section 4): logit and probit under model-based (OIM),
# robust and clustered standard errors, unweighted and with probability
# weights, built on glm(), sandwich and marginaleffects. It shares no code
# with the package.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/16_r_binary_reference.R
#
# Reads  validation/data/sim_binary.dta (written by script 14)
# Writes validation/reference/r_binreg_<model>_<case>.rds, ten files, case in
#        oim, robust, cluster, pw_robust, pw_cluster. Each is a data frame in
#        the long form of script 15's files (case, model, se_type, weights,
#        block, term, col, quantity, value), with the package versions in
#        attr(, "versions"). Existing files are never overwritten (CLAUDE.md,
#        hard rule 1).
# Validation-only dependencies (not in DESCRIPTION): haven, sandwich and
# marginaleffects (with insight, data.table and Formula), all from the R
# validation library at the versions in
# validation/r_validation_packages.csv (built by
# validation/00_setup_r_validation_lib.R): the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root. A missing package or version stops the script.
# At the end, every loaded namespace is checked against the library's rules
# (validation_lib_check(), in validation/r_validation_lib.R).
#
# Method (LOGIT_SPEC.md, Sections 1, 2 and 4)
#   Estimates: glm(), family binomial(link), glm.control(epsilon = 1e-14,
#     maxit = 100), rerun from its own estimate until the exact gradient is
#     below 1e-10 (see fit_glm() below). With weights, binomial with prior
#     weights w; its one warning, "non-integer #successes in a binomial glm!", is expected and
#     muffled (LOGIT_SPEC.md, Section 2), and no other warning is allowed.
#     binomial rather than quasibinomial keeps the dispersion at 1, so the
#     sandwich meat from estfun() is the score itself and combines with a
#     hand-computed bread.
#   Model-based SEs: logit vcov(fit) (observed and expected information
#     coincide); probit the inverse of the observed information
#     H = sum_i w_i h_i x_i x_i', h_i = lambda_i (lambda_i + eta_i), computed
#     directly.
#   Robust: HC0 x n/(n - 1). Logit vcovHC(type = "HC0"); probit
#     sandwich(bread. = n H^-1, meat. = meat()). No vcovHC type gives
#     n/(n - 1) for a glm (LOGIT_SPEC.md, Section 2).
#   Clustered: vcovCL's defaults for a glm, type "HC0" and cadjust = TRUE,
#     that is G/(G - 1) (verified, LOGIT_SPEC.md, Section 2; checked again
#     below). Probit: sandwich(bread. = n H^-1, meat. = meatCL()).
#   For logit the hand-bread route is also computed and must agree with
#     vcovHC and vcovCL within 1e-10, a check on the bread.
#   Inference: z, p = 2 pnorm(-|z|), 95% intervals b +- qnorm(0.975) se.
#   Model test: LR = 2 (ll - ll0) under OIM, Wald b_s' V_ss^-1 b_s otherwise,
#     on 4 df. ll is computed directly (logLik() on a weighted binomial fit
#     uses rounded weights, LOGIT_SPEC.md, Section 2).
#   Odds ratios (logit): exp(b), exp(b) se, exp of the interval bounds.
#   AMEs: marginaleffects::avg_slopes(), given the reference V and the weights.
#   Predictive margins: marginaleffects::avg_predictions(variables = "f1").
#   MEMs: analytic, at the weighted means of every column of the design
#     matrix, factor indicators at their sample proportions, with
#     delta-method SEs.
#   Classification (unweighted): positive when the fitted probability is at
#     least the cutoff, at 0.5 and 0.3; the four counts and Stata's nine
#     percentages.
#   AUC (unweighted): the trapezoid rule over the empirical ROC curve.
#   Information criteria: AIC = -2 ll + 2 k, BIC = -2 ll + k ln N, from AIC()
#     and BIC() unweighted, and from the pseudo-likelihood with weights.

source("validation/r_validation_lib.R")
validation_lib_use("Script 16", c("marginaleffects", "insight", "data.table", "Formula"))
for (p in c("haven", "sandwich", "marginaleffects"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 16 needs the ", p, " package.")
versions <- c(R = paste(R.version$major, R.version$minor, sep = "."),
              sandwich = as.character(packageVersion("sandwich")),
              marginaleffects = as.character(packageVersion("marginaleffects")),
              haven = as.character(packageVersion("haven")))
cat("Versions:", paste(names(versions), versions, collapse = ", "), "\n")

# RAIDERMETRICS_REF_DIR redirects the output for a dry run outside the repository
ref_dir <- Sys.getenv("RAIDERMETRICS_REF_DIR", "validation/reference")
f1_levels <- c("Low income", "Middle income", "High income")
raw <- haven::read_dta("validation/data/sim_binary.dta")
d <- data.frame(ybin = as.integer(raw$ybin), x1 = as.numeric(raw$x1), x2 = as.numeric(raw$x2),
                f1 = factor(as.integer(raw$f1), 1:3, f1_levels),
                cluster_id = as.integer(raw$cluster_id), w = as.numeric(raw$w))
stopifnot(nrow(d) == 2000, sum(d$ybin) == 587, !anyNA(d))

canon <- c("(Intercept)" = "_cons", x1 = "x1", x2 = "x2", "f1Middle income" = "2.f1", "f1High income" = "3.f1")
level_term <- c("Low income" = "1.f1", "Middle income" = "2.f1", "High income" = "3.f1")
slopes <- c("x1", "x2", "2.f1", "3.f1")
zc <- qnorm(0.975)

out_files <- file.path(ref_dir, paste0("r_binreg_", rep(c("logit", "probit"), each = 5), "_",
                                       c("oim", "robust", "cluster", "pw_robust", "pw_cluster"), ".rds"))
if (any(file.exists(out_files)))
  stop("Reference files exist and are never overwritten: ", paste(out_files[file.exists(out_files)], collapse = ", "))
# Every namespace loaded so far, before any file is written; again at the end
validation_lib_check("Script 16")

# The exact score of each row, w_i lambda_i x_i, at the fit's estimates
exact_score <- function(fit, link, wv) {
  X <- model.matrix(fit)
  eta <- drop(X %*% coef(fit))
  lam <- if (link == "logit") fit$y - plogis(eta) else
    ifelse(fit$y == 1, dnorm(eta) / pnorm(eta), -dnorm(eta) / (1 - pnorm(eta)))
  X * (wv * lam)
}

# glm() stops when the deviance changes by less than epsilon, and the
# deviance is flat at the maximum, so its estimate can stop short of the
# MLE: in a dry run the probit gradient was still 2.6e-6 at epsilon = 1e-14,
# and the estimate 9.1e-9 (relative) from the MLE. glm() also keeps the
# working weights and residuals of its last iteration, computed before that
# iteration's update, and sandwich's bread() and estfun() read them. So the
# fit is rerun from its own estimate until the exact gradient is below
# 1e-10 in every element (in the dry run logit needed one rerun and probit
# three; each rerun is one Fisher-scoring step). The estimator is still glm().
fit_glm <- function(link, weighted, wv) {
  ctrl <- glm.control(epsilon = 1e-14, maxit = 100)
  run <- function(start) withCallingHandlers(
    if (weighted) glm(ybin ~ x1 + x2 + f1, data = d, family = binomial(link), weights = w, control = ctrl, start = start)
    else glm(ybin ~ x1 + x2 + f1, data = d, family = binomial(link), control = ctrl, start = start),
    warning = function(cnd) {
      if (weighted && conditionMessage(cnd) == "non-integer #successes in a binomial glm!") invokeRestart("muffleWarning")
    })
  fit <- run(NULL)
  stopifnot(fit$converged)
  for (rerun in 1:20) {
    fit <- run(coef(fit))
    stopifnot(fit$converged)
    gradient <- max(abs(colSums(exact_score(fit, link, wv))))
    if (gradient < 1e-10) break
  }
  stopifnot(gradient < 1e-10)
  attr(fit, "reruns") <- rerun
  attr(fit, "gradient") <- gradient
  fit
}

# Link functions: F, f = F', and f'
link_fns <- function(link) {
  if (link == "logit") list(F = plogis, f = dlogis, df = function(z) { p <- plogis(z); p * (1 - p) * (1 - 2 * p) })
  else list(F = pnorm, f = dnorm, df = function(z) -z * dnorm(z))
}

# Observed information, sum_i w_i h_i x_i x_i'
observed_info <- function(fit, link, wv) {
  X <- model.matrix(fit)
  eta <- drop(X %*% coef(fit))
  y <- fit$y
  if (link == "logit") {
    p <- plogis(eta)
    h <- p * (1 - p)
  } else {
    P <- pnorm(eta)
    lam <- ifelse(y == 1, dnorm(eta) / P, -dnorm(eta) / (1 - P))
    h <- lam * (lam + eta)
  }
  crossprod(X, wv * h * X)
}

rows <- function(block, term, quantity, value, col = "")
  data.frame(block = block, term = term, col = col, quantity = quantity, value = as.numeric(value), stringsAsFactors = FALSE)

# A coefficient-style table from estimates and SEs
table_rows <- function(block, term, est, se) {
  z <- est / se
  rbind(rows(block, term, "b", est), rows(block, term, "se", se), rows(block, term, "z", z),
        rows(block, term, "pvalue", 2 * pnorm(-abs(z))),
        rows(block, term, "ll", est - zc * se), rows(block, term, "ul", est + zc * se))
}

vcov_rows <- function(block, V) {
  g <- expand.grid(i = seq_len(nrow(V)), j = seq_len(ncol(V)))
  rows(block, rownames(V)[g$i], "V", V[cbind(g$i, g$j)], col = colnames(V)[g$j])
}

# Area under the empirical ROC curve by the trapezoid rule
auc_trapezoid <- function(p, y) {
  th <- sort(unique(p), decreasing = TRUE)
  tpr <- c(0, vapply(th, function(t) mean(p[y == 1] >= t), 0))
  fpr <- c(0, vapply(th, function(t) mean(p[y == 0] >= t), 0))
  sum(diff(fpr) * (head(tpr, -1) + tail(tpr, -1)) / 2)
}

for (link in c("logit", "probit")) {
  for (case in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    weighted <- startsWith(case, "pw_")
    se_type <- sub("pw_", "", case)
    wv <- if (weighted) d$w else rep(1, nrow(d))
    fit <- fit_glm(link, weighted, wv)
    # The score sandwich reads must be the exact score at the estimates
    estfun_gap <- max(abs(sandwich::estfun(fit) - exact_score(fit, link, wv)))
    stopifnot(estfun_gap < 1e-9)
    X <- model.matrix(fit)
    n <- nrow(X)
    k <- ncol(X)
    G <- length(unique(d$cluster_id))
    W <- sum(wv)
    lf <- link_fns(link)
    H <- observed_info(fit, link, wv)
    Hinv <- solve(H)
    bread_obs <- n * Hinv

    V_hand <- switch(se_type,
      oim = Hinv,
      robust = sandwich::sandwich(fit, bread. = bread_obs, meat. = sandwich::meat(fit)) * n / (n - 1),
      cluster = sandwich::sandwich(fit, bread. = bread_obs, meat. = sandwich::meatCL(fit, cluster = ~cluster_id)))
    if (link == "logit") {
      V <- switch(se_type,
        oim = vcov(fit),
        robust = sandwich::vcovHC(fit, type = "HC0") * n / (n - 1),
        cluster = sandwich::vcovCL(fit, cluster = ~cluster_id))
      stopifnot(max(abs(V - V_hand) / abs(V)) < 1e-10)
      if (se_type == "cluster")
        stopifnot(identical(V, sandwich::vcovCL(fit, cluster = ~cluster_id, type = "HC0", cadjust = TRUE)))
    } else {
      V <- V_hand
    }
    dimnames(V) <- list(canon[colnames(X)], canon[colnames(X)])
    b <- setNames(coef(fit), canon[names(coef(fit))])
    se <- sqrt(diag(V))

    # Fit statistics
    p_hat <- fitted(fit)
    ll <- sum(wv * (d$ybin * log(p_hat) + (1 - d$ybin) * log(1 - p_hat)))
    ybar <- sum(wv * d$ybin) / W
    ll0 <- W * (ybar * log(ybar) + (1 - ybar) * log(1 - ybar))
    chi2 <- if (se_type == "oim") 2 * (ll - ll0) else drop(b[slopes] %*% solve(V[slopes, slopes], b[slopes]))
    out <- rbind(
      table_rows("coef", names(b), b, se),
      vcov_rows("coef", V),
      rows("fit", "", c("N", "N_clust", "ll", "ll_0", "chi2", "df_m", "p", "r2_p", "rank", "sum_w"),
           c(n, if (se_type == "cluster") G else NA, ll, ll0, chi2, length(slopes),
             pchisq(chi2, length(slopes), lower.tail = FALSE), 1 - ll / ll0, k, W)))

    # Odds ratios
    if (link == "logit") {
      out <- rbind(out, rows("or", names(b), "b", exp(b)), rows("or", names(b), "se", exp(b) * se),
                   rows("or", names(b), "z", b / se), rows("or", names(b), "pvalue", 2 * pnorm(-abs(b / se))),
                   rows("or", names(b), "ll", exp(b - zc * se)), rows("or", names(b), "ul", exp(b + zc * se)))
    }

    # AMEs and predictive margins with marginaleffects, given V in glm's term order
    Vg <- V[canon[colnames(X)], canon[colnames(X)]]
    dimnames(Vg) <- list(colnames(X), colnames(X))
    wts <- if (weighted) d$w else FALSE
    a <- as.data.frame(marginaleffects::avg_slopes(fit, vcov = Vg, wts = wts))
    a_term <- ifelse(a$term == "f1", level_term[sub(" - .*$", "", sub("^mean\\((.*)\\) - mean\\((.*)\\)$", "\\1 - \\2", a$contrast))], a$term)
    stopifnot(setequal(a_term, slopes))
    out <- rbind(out, table_rows("ame", a_term, a$estimate, a$std.error))
    pm <- as.data.frame(marginaleffects::avg_predictions(fit, variables = "f1", vcov = Vg, wts = wts))
    pm_term <- level_term[as.character(pm$f1)]
    stopifnot(setequal(pm_term, level_term))
    out <- rbind(out, table_rows("pm", pm_term, pm$estimate, pm$std.error))

    # MEMs, analytic, at the weighted column means (factor indicators at their proportions)
    xbar <- colSums(wv * X) / W
    bg <- coef(fit)
    eta_bar <- sum(xbar * bg)
    mem_est <- numeric(0)
    J <- matrix(0, 0, k, dimnames = list(NULL, colnames(X)))
    for (v in c("x1", "x2")) {
      e_j <- as.numeric(colnames(X) == v)
      mem_est[v] <- lf$f(eta_bar) * bg[[v]]
      J <- rbind(J, lf$f(eta_bar) * e_j + bg[[v]] * lf$df(eta_bar) * xbar)
    }
    x0 <- xbar
    x0[c("f1Middle income", "f1High income")] <- 0
    for (lv in c("f1Middle income", "f1High income")) {
      xl <- x0
      xl[lv] <- 1
      mem_est[canon[[lv]]] <- lf$F(sum(xl * bg)) - lf$F(sum(x0 * bg))
      J <- rbind(J, lf$f(sum(xl * bg)) * xl - lf$f(sum(x0 * bg)) * x0)
    }
    mem_se <- sqrt(diag(J %*% Vg %*% t(J)))
    at <- c(x1 = xbar[["x1"]], x2 = xbar[["x2"]], "1.f1" = 1 - xbar[["f1Middle income"]] - xbar[["f1High income"]],
            "2.f1" = xbar[["f1Middle income"]], "3.f1" = xbar[["f1High income"]])
    out <- rbind(out, table_rows("mem", names(mem_est), mem_est, mem_se), rows("mem", names(at), "at", at))

    # Information criteria
    ic_ll <- if (weighted) ll else as.numeric(logLik(fit))
    aic <- if (weighted) -2 * ll + 2 * k else AIC(fit)
    bic <- if (weighted) -2 * ll + k * log(n) else BIC(fit)
    if (!weighted) stopifnot(abs(ic_ll - ll) < 1e-9 * abs(ll))
    out <- rbind(out, rows("ic", "", c("N", "ll0", "ll", "df", "AIC", "BIC"), c(n, ll0, ic_ll, k, aic, bic)))

    # Classification and AUC, unweighted only (Stata refuses them with pweights)
    if (!weighted) {
      y <- d$ybin
      for (cut in c(0.5, 0.3)) {
        pos <- p_hat >= cut
        tp <- sum(y == 1 & pos); fn <- sum(y == 1 & !pos); fp <- sum(y == 0 & pos); tn <- sum(y == 0 & !pos)
        pct <- 100 * c(P_corr = (tp + tn) / n, P_p1 = tp / (tp + fn), P_n0 = tn / (tn + fp),
                       P_p0 = fp / (tn + fp), P_n1 = fn / (tp + fn), P_1p = tp / (tp + fp),
                       P_0n = tn / (tn + fn), P_0p = fp / (tp + fp), P_1n = fn / (tn + fn))
        out <- rbind(out, rows("class", "", c("count_tp", "count_fn", "count_fp", "count_tn", names(pct)),
                               c(tp, fn, fp, tn, pct), col = format(cut)))
      }
      out <- rbind(out, rows("roc", "", c("area", "N"), c(auc_trapezoid(p_hat, y), n)))
    }

    out <- cbind(data.frame(case = "main", model = link, se_type = se_type, weights = if (weighted) "w" else "none",
                            stringsAsFactors = FALSE), out)
    attr(out, "versions") <- versions
    attr(out, "convergence") <- c(reruns = attr(fit, "reruns"), gradient = attr(fit, "gradient"), estfun_gap = estfun_gap)
    file <- file.path(ref_dir, paste0("r_binreg_", link, "_", case, ".rds"))
    saveRDS(out, file)
    cat(sprintf("%-7s %-10s wrote %s (%d rows); reruns %d, gradient %.1e, estfun gap %.1e; x1: b %.10f, se %.10f; chi2 %.6f\n",
                link, case, file, nrow(out), attr(fit, "reruns"), attr(fit, "gradient"), estfun_gap,
                b[["x1"]], se[["x1"]], chi2))
  }
}
validation_lib_check("Script 16")
