# helper-mnreg.R
#
# Helpers for the multinomial regression tests: the simulated data, the
# Stata references of scripts 30 and 31 (stata_mnreg_<family>.dta,
# stata_mnreg_edge_behavior.dta) and the R references of script 32
# (r_mnreg_<link>_<case>_<base>.rds), and the mapping between their names and
# mnreg_fit()'s keys. The decision rule is expect_parity() (helper-references.R,
# CONVENTIONS 7).

mn_labels <- c("Car", "Bus", "Train", "Walk")
mn_f1_levels <- c("Low income", "Middle income", "High income")

read_sim_mn <- function() {
  d <- utils::read.csv(validation_path("data", "sim_multinomial.csv"), stringsAsFactors = FALSE)
  d$mode <- factor(d$mode, levels = mn_labels)
  d$f1 <- factor(d$f1, levels = mn_f1_levels)
  d
}

read_mn_stata <- function(family) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", sprintf("stata_mnreg_%s.dta", family))))
  for (v in c("term", "strvalue", "weights", "base", "quantity")) x[[v]][is.na(x[[v]])] <- ""
  x$value <- as.numeric(x$value)
  x
}

read_mn_r <- function(case, base = 1, link = "logit") {
  readRDS(validation_path("reference", sprintf("r_mnreg_%s_%s_b%d.rds", link, case, base)))
}

mn_main_fit <- function(d, case, base = "Car", link = "logit", ...) {
  se <- sub("pw_", "", case)
  mnreg_fit(d, "mode", c("x1", "x2"), "f1", link = link, seType = se, cluster = if (se == "cluster") "cluster_id",
            weights = if (startsWith(case, "pw_")) "w", baseLevel = if (base == "Car") NULL else base, ...)
}

# A term key as Stata names the term: intercept -> _cons, cov:x1 -> x1, a level
# of f1 -> <code>.f1 (code = the level's position in `levels`)
mn_stata_term <- function(term_key, levels = mn_f1_levels, factor = "f1") {
  vapply(term_key, function(k) {
    if (k == "intercept") return("_cons")
    if (startsWith(k, "cov:")) return(sub("^cov:", "", k))
    lev <- sub(sprintf("^fac:%d:%s:", nchar(factor), factor), "", k)
    paste0(match(lev, levels), ".", factor)
  }, character(1), USE.NAMES = FALSE)
}

# The estimator's tables, named as the references name them
mn_cols <- c(b = "estimate", se = "se", z = "z", pvalue = "p", ll = "lower", ul = "upper")
mn_est_coef <- function(tab, quantity, labels = mn_labels, ...) {
  tab <- tab[!tab$omitted, ]
  setNames(tab[[mn_cols[[quantity]]]], paste0(labels[tab$outcome], ":", mn_stata_term(tab$term_key, ...)))
}
mn_est_margin <- function(tab, quantity, pm = FALSE, levels = mn_f1_levels) {
  tab <- tab[!tab$omitted, ]
  term <- if (pm) paste0(match(tab$level, levels), ".f1") else mn_stata_term(tab$term_key, levels)
  setNames(tab[[mn_cols[[quantity]]]], paste0(term, ":out", tab$outcome))
}
mn_est_vcov <- function(V, labels = mn_labels) {
  nm <- vapply(rownames(V), function(k) {
    j <- as.integer(sub("^eq:([0-9]+)\\|.*$", "\\1", k))
    paste0(labels[j], ":", mn_stata_term(sub("^eq:[0-9]+\\|", "", k)))
  }, character(1))
  setNames(as.vector(V), paste(rep(nm, times = ncol(V)), rep(nm, each = nrow(V)), sep = "|"))
}

# An R reference's variance matrix (dimnames already in Stata's names), flattened
mn_est_vcov_names <- function(V) {
  setNames(as.vector(V), paste(rep(rownames(V), times = ncol(V)), rep(colnames(V), each = nrow(V)), sep = "|"))
}

# A reference family as a named vector
mn_ref <- function(x, case, quantity) {
  r <- x[x$case == case & x$quantity == quantity, ]
  setNames(r$value, r$term)
}

# The edge file: one Stata fit's rows, its rc, messages and posted flag
read_mn_edge <- function() {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_mnreg_edge_behavior.dta")))
  for (v in c("term", "col", "strvalue", "model", "se_type", "weights")) x[[v]][is.na(x[[v]])] <- ""
  x$value <- as.numeric(x$value)
  x
}
mn_edge_fit <- function(e, case, model = "mlogit") e[e$case == case & e$model == model, ]
mn_edge_rc <- function(x) x$value[x$block == "fit" & x$quantity == "rc"]
mn_edge_posted <- function(x) any(x$block == "fit" & x$quantity == "posted_after_error")
mn_edge_msg <- function(x, q) x$strvalue[x$block == "msg" & x$quantity == q]
mn_edge_scalar <- function(x, q) x$value[x$block == "fit" & x$quantity == q]
# Stata's numbers are a reference only from a fit that completed: rc 0 and no
# estimates posted after an error (as test-ordreg-edge.R's edge_ref())
edge_ref <- function(x) {
  if (length(mn_edge_rc(x)) != 1 || mn_edge_rc(x) != 0 || mn_edge_posted(x)) {
    stop("Stata's fit ", x$case[1], " (", x$model[1], ") did not complete: not a numeric reference")
  }
  x
}
# A Stata coefficient table from the edge file: base equation and base or
# omitted columns dropped (o. or b. markers), named <Eq>:<term>
mn_edge_coef <- function(x, quantity) {
  r <- x[x$block == "coef" & x$quantity == quantity, ]
  keep <- !grepl("(^|:)[0-9]*[bo]+[a-z]*\\.", r$term) & !grepl("(^|:)o\\.", r$term)
  r <- r[keep, ]
  setNames(r$value, sub("^([^:]*):([0-9]+)[a-z]*\\.", "\\1:\\2.", r$term))
}

# Script 30b's R references for the edge cases (r_mnreg_edge_<link>.rds), and
# the entry for one Stata fit (its case, se_type and weights), NULL if 30b has
# none
read_mn_edge_r <- function(link) readRDS(validation_path("reference", sprintf("r_mnreg_edge_%s.rds", link)))
mn_edge_r_fit <- function(r, x) {
  hit <- vapply(r$fits, function(f) f$case == x$case[1] && f$se_type == x$se_type[1] && f$weights == x$weights[1], TRUE)
  if (!any(hit)) return(NULL)
  r$fits[[which(hit)]]
}
mn_edge_r_coef <- function(rf, quantity) setNames(rf$coef[[quantity]], rf$coef$term)

# Script 30b's R references against script 30's Stata fits, under the
# decision rule (CONVENTIONS 7): b, se, z and p for every term; the log
# likelihood; the model test Stata reports (LR or Wald, by e(chi2type)) and
# its p-value; exactly, N, the clusters, the number of categories, the base,
# df_m and the rank of V; and the terms omitted outside the base equation, as
# a set. One row per value, with pass.
mn_edge_compare <- function(e, r) {
  model <- c(logit = "mlogit", probit = "mprobit")[[r$link]]
  rows <- list()
  add <- function(id, quantity, term, stata, ref, kind = "value") {
    ok <- switch(kind, exact = identical(as.numeric(stata), as.numeric(ref)) || (is.na(stata) && is.na(ref)),
                 string = identical(stata, ref), parity_ok(ref, stata, p_rule = kind == "p")$ok)
    rows[[length(rows) + 1]] <<- data.frame(fit = id, quantity = quantity, term = term, stata = as.character(stata),
                                           r = as.character(ref), pass = ok, stringsAsFactors = FALSE)
  }
  for (id in names(r$fits)) {
    rf <- r$fits[[id]]
    x <- edge_ref(e[e$case == rf$case & e$model == model & e$se_type == rf$se_type & e$weights == rf$weights, ])
    for (q in c("b", "se", "z", "pvalue")) {
      s <- mn_edge_coef(x, q); a <- mn_edge_r_coef(rf, q)
      add(id, q, "(terms)", paste(sort(names(s)), collapse = " "), paste(sort(names(a)), collapse = " "), "string")
      for (tm in intersect(names(s), names(a))) add(id, q, tm, s[[tm]], a[[tm]], if (q == "pvalue") "p" else "value")
    }
    add(id, "N", "", mn_edge_scalar(x, "N"), rf$N, "exact")
    if (rf$se_type == "cluster") add(id, "N_clust", "", mn_edge_scalar(x, "N_clust"), rf$N_clust, "exact")
    add(id, "k_out", "", mn_edge_scalar(x, "k_out"), length(rf$categories), "exact")
    add(id, "baseout", "", mn_edge_scalar(x, "baseout"), rf$base, "exact")
    add(id, "df_m", "", mn_edge_scalar(x, "df_m"), rf$df_m, "exact")
    add(id, "rank_V", "", mn_edge_scalar(x, "rank_V"), rf$rank_V, "exact")
    add(id, "ll", "", mn_edge_scalar(x, "ll"), rf$ll)
    lr <- x$strvalue[x$block == "fit" & x$quantity == "chi2type"] == "LR"
    add(id, "chi2", "", mn_edge_scalar(x, "chi2"), if (lr) rf$lr_model else rf$wald_model)
    add(id, "p", "", mn_edge_scalar(x, "p"), if (lr) rf$lr_p else rf$wald_p, "p")
    om <- strsplit(x$strvalue[x$block == "fit" & x$quantity == "omitted"], " ", fixed = TRUE)[[1]]
    om <- sub(":([0-9]+)o\\.", ":\\1.", sub(":o\\.", ":", om[!startsWith(om, paste0(rf$categories[1], ":"))]))
    add(id, "omitted", "", paste(sort(om), collapse = " "), paste(sort(rf$omitted), collapse = " "), "string")
  }
  do.call(rbind, rows)
}

# The edge data saved by script 30 (validation/output/30_sim_multinomial_edge.dta)
read_mn_edge_data <- function() {
  e <- as.data.frame(haven::zap_labels(haven::read_dta(validation_path("output", "30_sim_multinomial_edge.dta"))))
  e$f1 <- factor(mn_f1_levels[e$f1], levels = mn_f1_levels)
  e
}

# Richardson extrapolation of central differences at h, h/2, h/4 and h/8 (as
# numDeriv's method "Richardson" with r = 4, v = 2): the Jacobian of f at x,
# one column per element of x, with step h[p] for element p
mn_richardson <- function(f, x, h) {
  cols <- lapply(seq_along(x), function(p) {
    A <- lapply(0:3, function(l) {
      e <- replace(numeric(length(x)), p, h[p] / 2^l)
      (f(x + e) - f(x - e)) / (2 * h[p] / 2^l)
    })
    for (m in 1:3) for (l in 1:(4 - m)) A[[l]] <- (4^m * A[[l + 1]] - A[[l]]) / (4^m - 1)
    A[[1]]
  })
  do.call(cbind, cols)
}
# The largest difference relative to the largest reference value, and the
# largest elementwise relative difference over the entries not structurally zero
mn_rel_diff <- function(a, r) {
  nz <- abs(r) > 1e-9 * max(abs(r))
  c(norm = max(abs(a - r)) / max(abs(r)), elem = max(abs(a - r)[nz] / abs(r)[nz]))
}
