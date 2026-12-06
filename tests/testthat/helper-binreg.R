# helper-binreg.R
#
# Shared helpers for the binary regression tests (LOGIT_SPEC.md, Section 5):
# the simulated binary data and its edge-case constructions, the Stata and R
# references of scripts 15 and 16 in one long form, and the estimator's
# output in that form, keyed by the references' canonical term names (x1,
# 2.f1, _cons). The decision rule is parity_ok() in helper-references.R.

f1_levels_bin <- c("Low income", "Middle income", "High income")

# validation/data/sim_binary.csv, written at full precision by script 14
read_sim_binary <- function() {
  d <- utils::read.csv(validation_path("data", "sim_binary.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = f1_levels_bin)
  d$ybin_f <- factor(d$ybin_f, levels = c("No", "Yes"))
  d
}

# The deterministic edge-case variables of scripts 14b and 15, and each
# factor's levels in the order of Stata's codes (code_base is the first code)
binreg_edge_data <- function(d = read_sim_binary()) {
  newlev <- function(cond, lab, first) {
    f <- as.character(d$f1)
    f[cond] <- lab
    factor(f, levels = if (first) c(lab, f1_levels_bin) else c(f1_levels_bin, lab))
  }
  d$fa <- newlev(d$ybin == 1 & d$x1 > 1.5, "Events only", FALSE)
  d$fg <- newlev(d$ybin == 0 & d$x1 < -1.5, "Non-events only", FALSE)
  d$fh1 <- newlev(d$ybin == 1 & d$x1 > 1.2, "Events only", TRUE)
  d$fh2 <- newlev(d$ybin == 0 & d$x1 < -1.2, "Non-events only", TRUE)
  d$yconst <- 1
  d$y012 <- d$ybin + as.numeric(d$ybin == 1 & d$x1 > 1)
  d$y12 <- d$ybin + 1
  d$ycomb <- as.numeric(d$x1 + d$x2 > 0.5)
  d$xa <- round(d$x1)
  d$xb <- round(d$x2)
  s <- d$xa + d$xb
  d$yq <- ifelse(s > 0, 1, ifelse(s < 0, 0, d$ybin))
  d$x3 <- d$x1 + d$x2
  for (g in c(3, 5, 6)) d[[paste0("g", g)]] <- (d$cluster_id - 1) %% g + 1
  d$one <- 1
  d
}
binreg_code_base <- c(f1 = 1, fa = 1, fg = 1, fh1 = 0, fh2 = 0)

# A Stata or R reference as a named vector per (block, quantity): names are
# the canonical terms, or "row|col" for variance matrices, or the quantity
# itself for scalars. `case` selects main or edge rows; filters are exact.
read_binreg_stata <- function(family, case = "main") {
  x <- as.data.frame(haven::read_dta(validation_path("reference", paste0("stata_binreg_", family, ".dta"))))
  x$term[is.na(x$term)] <- ""
  x$col[is.na(x$col)] <- ""
  x[x$case == case, ]
}
read_binreg_edge <- function(case, model) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_binary_edge_behavior.dta")))
  x$term[is.na(x$term)] <- ""
  x$col[is.na(x$col)] <- ""
  x[x$case == case & x$model == model, ]
}
read_binreg_r <- function(model, case) {
  readRDS(validation_path("reference", paste0("r_binreg_", model, "_", case, ".rds")))
}
ref_vec <- function(x, block, quantity, col = NULL, drop_base = TRUE, terms = NULL) {
  r <- x[x$block == block & x$quantity == quantity, ]
  if (!is.null(col)) r <- r[r$col == col, ]
  # f1's base level has no estimate except in the predictive margins
  if (drop_base && block != "pm") r <- r[r$term != "1.f1" & r$col != "1.f1", ]
  if (!is.null(terms)) r <- r[r$term %in% terms, ]
  nm <- if (quantity == "V") paste(r$term, r$col, sep = "|") else if (all(r$term == "")) r$quantity else r$term
  setNames(as.numeric(r$value), nm)
}

# Canonical term name of an estimator key, for factor `fac` coded from base
canon_key <- function(key, d, fac = "f1") {
  vapply(key, function(k) {
    if (k == "intercept") return("_cons")
    if (startsWith(k, "cov:")) return(sub("^cov:", "", k))
    parts <- regmatches(k, regexec("^fac:([0-9]+):(.*)$", k))[[1]]
    len <- as.integer(parts[2])
    v <- substr(parts[3], 1, len)
    lev <- substr(parts[3], len + 2, nchar(parts[3]))
    paste0(match(lev, levels(d[[v]])) - 1 + binreg_code_base[[v]], ".", v)
  }, character(1), USE.NAMES = FALSE)
}

# A table of the estimator (coefs, ame, ...) as named vectors per quantity
est_vec <- function(tab, quantity, d, fac = "f1") {
  tab <- tab[!tab$omitted, ]
  col <- c(b = "estimate", se = "se", z = "z", pvalue = "p", ll = "lower", ul = "upper")[[quantity]]
  setNames(tab[[col]], canon_key(tab$key, d, fac))
}
est_vcov <- function(V, d, fac = "f1") {
  keys <- canon_key(rownames(V), d, fac)
  setNames(as.vector(V), paste(rep(keys, times = ncol(V)), rep(keys, each = nrow(V)), sep = "|"))
}

# The estimator's fit scalars under the references' names
est_fit <- function(fit) {
  f <- fit$fit
  c(N = f$n, N_clust = if (is.na(f$n_clusters)) NA_real_ else f$n_clusters, ll = f$ll, ll_0 = f$ll0,
    chi2 = f$chi2, df_m = f$chi2_df, p = f$chi2_p, r2_p = f$r2_p, rank = f$k,
    sum_w = if (f$weighted) f$sum_w else f$n)
}
est_class <- function(cl) {
  c(count_tp = cl$tp, count_fn = cl$fn, count_fp = cl$fp, count_tn = cl$tn,
    P_corr = cl$correct, P_p1 = cl$sensitivity, P_n0 = cl$specificity, P_p0 = cl$false_pos_true_neg,
    P_n1 = cl$false_neg_true_pos, P_1p = cl$ppv, P_0n = cl$npv, P_0p = cl$false_pos_classified_pos,
    P_1n = cl$false_neg_classified_neg)
}

# Compare a table's six columns with a reference block
expect_table_parity <- function(tab, ref, block, label, d, fac = "f1") {
  for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
    expect_parity(est_vec(tab, q, d, fac), ref_vec(ref, block, q), paste(label, block, q), p_rule = (q == "pvalue"))
  }
}

# The main fit of one reference model
binreg_main_fit <- function(d, model, case, ...) {
  se <- sub("pw_", "", case)
  binreg_fit(d, "ybin", c("x1", "x2"), "f1", link = model, seType = se,
             cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w", ...)
}
binreg_cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")

# glm() on the same data, for the checks that compare with an R fit. The
# expected warning for non-integer weights is muffled, and, with
# boundary = TRUE (a negative control, built to have a row at a fitted
# probability numerically 0 or 1), glm()'s warning that says so
glm_coef <- function(formula, data, link, weights = NULL, boundary = FALSE) {
  data$.w <- if (is.null(weights)) 1 else data[[weights]]
  expected <- c("non-integer #successes", if (boundary) "fitted probabilities numerically 0 or 1")
  fit <- withCallingHandlers(
    stats::glm(formula, data = data, family = stats::binomial(link), weights = .w,
               control = stats::glm.control(epsilon = 1e-14, maxit = 100)),
    warning = function(w) {
      if (any(vapply(expected, grepl, logical(1), x = conditionMessage(w), fixed = TRUE))) invokeRestart("muffleWarning")
    })
  stats::coef(fit)
}
