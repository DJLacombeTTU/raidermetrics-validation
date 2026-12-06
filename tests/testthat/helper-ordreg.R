# helper-ordreg.R
#
# Shared helpers for the ordered regression tests (ORDINAL_SPEC.md, Section
# 5): the simulated ordinal data and script 21's edge-case constructions, the
# Stata and R references of scripts 21, 22 and 23, and the estimator's output
# keyed by the references' canonical names (x1, 2.f1, cut1, x1:out2,
# 1.f1:out3). The decision rule is parity_ok() in helper-references.R.

f1_levels_ord <- c("Low income", "Middle income", "High income")
y_levels_ord <- c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")

# validation/data/sim_ordinal.csv or sim_ordinal_npo.csv, written at full
# precision by script 20 (identical to the .dta values)
read_sim_ordinal <- function(name = "sim_ordinal") {
  d <- utils::read.csv(validation_path("data", paste0(name, ".csv")), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = f1_levels_ord)
  d$y_ord_f <- factor(d$y_ord_f, levels = y_levels_ord)
  d
}

# Stata's round(): halves away from zero (R's round() takes halves to even)
stata_round <- function(x) sign(x) * floor(abs(x) + 0.5)

# A factor from Stata codes, with the labels of script 21's value label fedge
fedge_factor <- function(code) {
  labs <- c("Edge base", f1_levels_ord, "Edge only")
  codes <- sort(unique(code))
  factor(labs[code + 1], levels = labs[codes + 1])
}

# Script 21's edge variables on sim_ordinal, built exactly as the do-file
# builds them (validation/21_stata_ordinal_edge_behavior.do)
ordreg_edge_data <- function(d = read_sim_ordinal()) {
  i <- seq_len(nrow(d))
  f1c <- as.integer(d$f1)
  d$y2 <- 1 + (d$y_ord >= 4)
  d$y_const <- 1
  d$y_half <- d$y_ord / 2 + 0.25
  d$y_gap <- d$y_ord^2
  d$y_neg <- d$y_ord - 3
  d$y25 <- 5 * (d$y_ord - 1) + 1 + (i - 1) %% 5
  d$y120 <- 24 * (d$y_ord - 1) + 1 + (i - 1) %% 24
  codes <- list(
    f_low = ifelse(d$y_ord == 1 & d$x1 > 0, 4L, f1c), f_high = ifelse(d$y_ord == 5 & d$x1 < 0, 4L, f1c),
    f_low0 = ifelse(d$y_ord == 1 & d$x1 > 0, 0L, f1c), f_high0 = ifelse(d$y_ord == 5 & d$x1 < 0, 0L, f1c),
    f_mid = ifelse(d$y_ord == 3 & d$x1 > 1, 4L, f1c))
  for (v in names(codes)) {
    d[[paste0(v, "_code")]] <- codes[[v]]
    d[[v]] <- fedge_factor(codes[[v]])
  }
  d$fm2 <- as.numeric(codes$f_mid == 2)
  d$fm3 <- as.numeric(codes$f_mid == 3)
  d$fm4 <- as.numeric(codes$f_mid == 4)
  d$x_low <- ifelse(d$y_ord == 1, -10 + d$x1 / 10, d$x1)
  d$x_high <- ifelse(d$y_ord == 5, 10 + d$x1 / 10, d$x1)
  d$x_ord <- 10 * d$y_ord + d$x1 / 10
  d$x_quasi <- ifelse((d$y_ord == 2 & d$x1 > 2) | (d$y_ord == 3 & d$x1 < -2), 25, 10 * d$y_ord + d$x1 / 10)
  d$s_comb <- d$x1 + d$x2
  d$y_comb <- 1 + (d$s_comb > -1) + (d$s_comb > -0.3) + (d$s_comb > 0.3) + (d$s_comb > 1)
  d$xa <- stata_round(d$x1)
  d$xb <- stata_round(d$x2)
  d$y_qc <- ifelse(d$xa + d$xb < 0, 1, ifelse(d$xa + d$xb > 0, 5, pmin(pmax(d$y_ord, 2), 4)))
  d$x3 <- d$x1 + d$x2
  d$x1_miss <- ifelse(i <= 25, NA, d$x1)
  d$w_miss <- ifelse(i >= 26 & i <= 45, NA, d$w)
  d$w_zero <- ifelse(i >= 46 & i <= 65, 0, d$w)
  d$w_neg <- ifelse(i >= 66 & i <= 85, -1, d$w)
  d$w_all <- ifelse(i >= 26 & i <= 45, NA, ifelse(i >= 46 & i <= 65, 0, ifelse(i >= 66 & i <= 85, -1, d$w)))
  d$w_times10 <- 10 * d$w
  d$w_one <- 1
  for (g in c(3, 5, 6)) d[[paste0("g", g)]] <- (d$cluster_id - 1) %% g + 1
  d$one_clust <- 1
  d
}

# The negative controls nc1 and nc2: row 1 duplicated and placed first, with
# x1 = 120 and y_ord = 5 (and y_ord_f its label); x1e5 = 1e5 x1
ordreg_nc_data <- function(d = read_sim_ordinal()) {
  nc <- rbind(d[1, ], d)
  nc$x1[1] <- 120
  nc$y_ord[1] <- 5
  nc$y_ord_f[1] <- y_levels_ord[5]
  nc$x1e5 <- nc$x1 * 1e5
  rownames(nc) <- NULL
  nc
}

# The crossing outcome of script 21 on sim_ordinal_npo
ordreg_cross_data <- function(d = read_sim_ordinal("sim_ordinal_npo")) {
  u <- stats::pnorm(d$x1)
  q1 <- stats::plogis(2.2 + 1.5 * d$x2)
  q2 <- pmin(q1, stats::plogis(1.0 + 0.5 * d$x2))
  q3 <- pmin(q2, stats::plogis(-0.5 - 0.5 * d$x2))
  q4 <- pmin(q3, stats::plogis(-2.2 - 1.5 * d$x2))
  d$y_cross <- 1 + (u < q1) + (u < q2) + (u < q3) + (u < q4)
  d
}

# The references ------------------------------------------------------------------
read_ordreg_stata <- function(family) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", paste0("stata_ordreg_", family, ".dta"))))
  x$term[is.na(x$term)] <- ""
  x$col[is.na(x$col)] <- ""
  x
}
read_ordreg_r <- function(data, link, case, model = "po") {
  readRDS(validation_path("reference", sprintf("r_ordreg_%s_%s_%s_%s.rds", data, model, link, case)))
}
read_ordreg_edge <- function() {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_ordreg_edge_behavior.dta")))
  for (v in c("term", "col", "strvalue", "model", "link", "se_type", "weights", "tol")) x[[v]][is.na(x[[v]])] <- ""
  x
}
# The rows of one fit in a reference file
pick_ord <- function(x, data, link, case, model = "po") {
  x[x$data == data & x$model == model & x$link == link & x$se_type == sub("pw_", "", case) &
      x$weights == if (startsWith(case, "pw_")) "w" else "none", ]
}
ordreg_cases <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")

# A reference block as a named vector: names are the canonical terms, or
# "row|col" for variance matrices, or the quantity for scalars. Base levels
# (code `base` of factor `fac`) are dropped except in the predicted
# probabilities and the evaluation point.
ord_ref_vec <- function(x, block, quantity, fac = "f1", base = 1) {
  r <- x[x$block == block & x$quantity == quantity, ]
  pat <- sprintf("(^|:)%d\\.%s(:|$)", base, fac)
  if (block != "pm" && quantity != "at") r <- r[!grepl(pat, r$term) & !grepl(pat, r$col), ]
  nm <- if (quantity == "V") paste(r$term, r$col, sep = "|") else if (all(r$term == "")) r$quantity else r$term
  setNames(as.numeric(r$value), nm)
}

# The canonical name of an estimator key: cov:x1 -> x1; a level of factor v
# -> <code>.v, coded from code_base; thr:j -> cutj; out:j:<key> ->
# <canonical key>:outj
ord_canon <- function(key, d, code_base = c(f1 = 1)) {
  vapply(key, function(k) {
    if (startsWith(k, "out:")) {
      parts <- regmatches(k, regexec("^out:([0-9]+):(.*)$", k))[[1]]
      return(paste0(ord_canon(parts[3], d, code_base), ":out", parts[2]))
    }
    if (startsWith(k, "thr:")) return(paste0("cut", sub("^thr:", "", k)))
    if (startsWith(k, "cov:")) return(sub("^cov:", "", k))
    parts <- regmatches(k, regexec("^fac:([0-9]+):(.*)$", k))[[1]]
    len <- as.integer(parts[2])
    v <- substr(parts[3], 1, len)
    lev <- substr(parts[3], len + 2, nchar(parts[3]))
    base <- if (v %in% names(code_base)) code_base[[v]] else 1
    paste0(match(lev, levels(d[[v]])) - 1 + base, ".", v)
  }, character(1), USE.NAMES = FALSE)
}

ord_cols <- c(b = "estimate", se = "se", z = "z", pvalue = "p", ll = "lower", ul = "upper")

# The coefficient table and the thresholds as one named vector per quantity;
# the thresholds have no z or p (NA, as Stata leaves them missing)
ord_est_coef <- function(fit, quantity, d, code_base = c(f1 = 1)) {
  cf <- fit$coefs[!fit$coefs$omitted, ]
  col <- ord_cols[[quantity]]
  thr <- if (quantity %in% c("z", "pvalue")) rep(NA_real_, nrow(fit$thresholds)) else fit$thresholds[[col]]
  c(setNames(cf[[col]], ord_canon(cf$key, d, code_base)), setNames(thr, ord_canon(fit$thresholds$key, d)))
}
# A margins table (ame, mem, pred_probs) or the odds ratios
ord_est_tab <- function(tab, quantity, d, code_base = c(f1 = 1)) {
  tab <- tab[!tab$omitted, ]
  setNames(tab[[ord_cols[[quantity]]]], ord_canon(tab$key, d, code_base))
}
ord_est_vcov <- function(V, d, code_base = c(f1 = 1)) {
  keys <- ord_canon(rownames(V), d, code_base)
  setNames(as.vector(V), paste(rep(keys, times = ncol(V)), rep(keys, each = nrow(V)), sep = "|"))
}
# The fit scalars under the references' names
ord_est_fit <- function(fit) {
  f <- fit$fit
  c(N = f$n, N_clust = if (is.na(f$n_clusters)) NA_real_ else f$n_clusters, ll = f$ll, ll_0 = f$ll0,
    chi2 = f$chi2, df_m = f$chi2_df, p = f$chi2_p, r2_p = f$r2_p, rank = f$n_params, k_cat = f$k_cat,
    sum_w = if (f$weighted) f$sum_w else f$n)
}
# The evaluation point of the MEMs, with the base level's proportion
ord_est_at <- function(fit) {
  at <- fit$mem_at
  out <- c(x1 = at[["cov:x1"]], x2 = at[["cov:x2"]],
           "2.f1" = at[[raidermetrics:::term_key_fac("f1", "Middle income")]],
           "3.f1" = at[[raidermetrics:::term_key_fac("f1", "High income")]])
  out["1.f1"] <- 1 - out[["2.f1"]] - out[["3.f1"]]
  out
}
# The Brant table as named vectors per quantity
ord_est_brant <- function(fit, quantity, d) {
  tb <- fit$brant$table
  setNames(as.numeric(tb[[quantity]]), c("_all", ord_canon(tb$term[-1], d)))
}

# The main fit of one reference model
ordreg_main_fit <- function(d, link, case, dep = "y_ord_f", ...) {
  se <- sub("pw_", "", case)
  ordreg_fit(d, dep, c("x1", "x2"), "f1", link = link, seType = se,
             cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w", ...)
}

# Compare a table's quantities with a reference block
expect_ord_table <- function(est_fun, ref, block, label, quantities = c("b", "se", "z", "pvalue", "ll", "ul")) {
  for (q in quantities) {
    expect_parity(est_fun(q), ord_ref_vec(ref, block, q), paste(label, block, q), p_rule = (q == "pvalue"))
  }
}

# The generalized model in script 22's equation form ------------------------------
# Equation j holds b_j for every slope column (a parallel term repeated in
# every equation, a varying term's coefficient at threshold j) and
# eq<j>:_cons = -kappa_j. Names eq<j>:<canonical term>.

# A coefficient-like table (coefs, odds_ratios) by equation, without _cons
ord_eq_tab <- function(tab, quantity, d, E, code_base = c(f1 = 1)) {
  tab <- tab[!tab$omitted, ]
  base <- if (is.null(tab$term_key)) tab$key else tab$term_key
  cn <- ord_canon(base, d, code_base)
  thr <- if (is.null(tab$threshold)) rep(NA_integer_, nrow(tab)) else tab$threshold
  out <- c()
  for (i in seq_len(nrow(tab))) {
    js <- if (is.na(thr[i])) seq_len(E) else thr[i]
    out[paste0("eq", js, ":", cn[i])] <- tab[[ord_cols[[quantity]]]][i]
  }
  out
}
# The thresholds as eq<j>:_cons = -kappa_j (b, se, ll, ul)
ord_eq_cons <- function(fit, quantity) {
  t <- fit$thresholds
  v <- switch(quantity, b = -t$estimate, se = t$se, ll = -t$upper, ul = -t$lower)
  setNames(v, paste0("eq", seq_len(nrow(t)), ":_cons"))
}
# The variance A V A' in the equation form, A mapping theta to it
ord_eq_vcov <- function(fit, d, code_base = c(f1 = 1)) {
  V <- fit$vcov
  th <- rownames(V)
  E <- fit$fit$k_cat - 1
  thr <- paste0("thr:", seq_len(E))
  cols <- unique(sub("\\|thr:[0-9]+$", "", setdiff(th, thr)))
  cn <- ord_canon(cols, d, code_base)
  rn <- character(0)
  A <- matrix(0, E * (length(cols) + 1), length(th))
  r <- 0
  for (j in seq_len(E)) {
    for (c in seq_along(cols)) {
      r <- r + 1
      vk <- paste0(cols[c], "|thr:", j)
      A[r, if (vk %in% th) match(vk, th) else match(cols[c], th)] <- 1
      rn <- c(rn, paste0("eq", j, ":", cn[c]))
    }
    r <- r + 1
    A[r, match(thr[j], th)] <- -1
    rn <- c(rn, paste0("eq", j, ":_cons"))
  }
  W <- A %*% V %*% t(A)
  setNames(as.vector(W), paste(rep(rn, times = length(rn)), rep(rn, each = length(rn)), sep = "|"))
}
# The generalized fits of the reference grid: npl (x2 varies) or full
ordreg_gen_fit <- function(d, model, link, case, dep = "y_ord", ...) {
  se <- sub("pw_", "", case)
  args <- list(data = d, dep = dep, link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
               weights = if (startsWith(case, "pw_")) "w", ...)
  if (model == "npl") {
    args$covs <- "x1"
    args$factors <- "f1"
    args$vary <- "x2"
  } else {
    args$vary <- c("x1", "x2", "f1")
  }
  do.call(ordreg_fit, args)
}

# Script 21b's constructions on the edge data: y_c2 (x1 + x2 separates the
# split y > 1, neither alone) and y_cross2 (cross's construction with x1 and
# x2 swapped)
ordreg_gen_edge_data <- function(e) {
  e$y_c2 <- ifelse(e$x1 + e$x2 < -2.2, 1, pmax(e$y_ord, 2))
  u2 <- stats::pnorm(e$x2)
  r1 <- stats::plogis(2.2 + 1.5 * e$x1)
  r2 <- pmin(r1, stats::plogis(1.0 + 0.5 * e$x1))
  r3 <- pmin(r2, stats::plogis(-0.5 - 0.5 * e$x1))
  r4 <- pmin(r3, stats::plogis(-2.2 - 1.5 * e$x1))
  e$y_cross2 <- 1 + (u2 < r1) + (u2 < r2) + (u2 < r3) + (u2 < r4)
  e
}
