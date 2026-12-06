# helper-countreg-zi.R
#
# Helpers for the zero-inflated count tests (COUNT_SPEC.md, Section 9, Z1,
# "Tests"): the Stata references of scripts 50 and 51
# (stata_zi_edge_behavior.dta, stata_zi_<model>.dta), the R references of
# scripts 50b and 52 (r_zi_edge_<model>.rds, r_zi_<model>_<case>.rds), the
# edge variables of script 50, and the mapping between the estimator's keys
# and the references' names: the count equation's terms plain (_cons, x1,
# 2.f1), the inflation equation's inflate:<term>, and lnalpha.

zi_canon <- function(t) paste0(ifelse(startsWith(t, "inflate:"), "inflate:", ""), fr_canon(t))

read_zi_stata <- function(model) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", sprintf("stata_zi_%s.dta", model))))
  for (v in c("term", "col", "strvalue", "quantity", "family", "case")) x[[v]][is.na(x[[v]])] <- ""
  x$term <- zi_canon(x$term)
  x$col <- zi_canon(x$col)
  x$value <- as.numeric(x$value)
  x
}
read_zi_r <- function(model, case) readRDS(validation_path("reference", sprintf("r_zi_%s_%s.rds", model, case)))

zi_stata_family <- function(x, family, case, quantity) {
  r <- x[x$family == family & x$case == case & x$quantity == quantity, ]
  setNames(r$value, if (quantity == "V") paste(r$term, r$col, sep = "|") else r$term)
}
zi_stata_scalar <- function(x, family, case, quantity, term = "") {
  v <- x$value[x$family == family & x$case == case & x$quantity == quantity & x$term == term]
  stopifnot(length(v) == 1)
  v
}

# An estimator key as the references name it
zi_name <- function(key) {
  vapply(key, function(k) {
    if (k == "lnalpha") return("lnalpha")
    if (startsWith(k, "eq:inflate|")) return(paste0("inflate:", fr_stata_term(sub("^eq:inflate\\|", "", k))))
    fr_stata_term(k)
  }, character(1), USE.NAMES = FALSE)
}

# A fit's coefficients of both equations (and ln alpha), named as the
# references name them
zi_est <- function(fit, quantity) {
  tab <- fit$coefs[!fit$coefs$omitted, ]
  out <- setNames(tab[[fr_cols[[quantity]]]], zi_name(tab$key))
  if (!is.null(fit$dispersion) && !fit$fit$boundary && quantity %in% c("b", "se", "ll", "ul")) {
    dr <- fit$dispersion[fit$dispersion$key == "lnalpha", ]
    out <- c(out, lnalpha = dr[[c(b = "estimate", se = "se", ll = "lower", ul = "upper")[[quantity]]]])
  }
  out
}
zi_est_vcov <- function(V) {
  nm <- zi_name(rownames(V))
  setNames(as.vector(V), paste(rep(nm, times = ncol(V)), rep(nm, each = nrow(V)), sep = "|"))
}
zi_est_tab <- function(tab, quantity) {
  tab <- tab[!tab$omitted, ]
  setNames(tab[[fr_cols[[quantity]]]], zi_name(tab$key))
}

# The package's fit for a grid case of scripts 51 and 52
zi_grid_fit <- function(d, model, case) {
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  countreg_fit(d, "late_payments_zi", if (case == "infonly_oim") "x1" else c("x1", "x2"), "f1",
               exposure = if (case == "offset_oim") NULL else "months_observed", offset = if (case == "offset_oim") "lnmonths" else NULL,
               model = model, seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w",
               zeroInflated = TRUE, inflCovs = switch(case, icons_oim = NULL, same_oim = c("x1", "x2"), "x2"),
               inflFactors = if (case == "icons_oim") NULL else "f1", inflLink = if (startsWith(case, "prb_")) "probit" else "logit")
}

# ---- The edge cases (script 50) ----------------------------------------------

read_zi_edge <- function() {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_zi_edge_behavior.dta")))
  for (v in c("term", "col", "strvalue", "model", "family", "se_type", "weights", "cluster", "tol")) x[[v]][is.na(x[[v]])] <- ""
  x$value <- as.numeric(x$value)
  x
}
read_zi_edge_r <- function(model) readRDS(validation_path("reference", sprintf("r_zi_edge_%s.rds", model)))

# Script 50's edge variables, rebuilt from the data and row order; Stata's
# draws (y_pois, y_zip, y_few) are read from the results file (block draws)
zi_edge_data <- function(e) {
  d <- read_sim_count()
  d$row <- seq_len(nrow(d))
  d$y <- d$late_payments_zi
  for (v in c("y_pois", "y_zip", "y_few")) {
    x <- e[e$block == "draws" & e$quantity == v, ]
    d[[v]] <- x$value[order(as.integer(x$term))]
  }
  f1c <- as.integer(d$f1)
  d$dpos <- as.numeric(d$row %% 10 == 0 & d$y > 0)
  d$dzero <- as.numeric(d$row %% 10 == 0 & d$y == 0)
  d$x_zint <- ifelse(d$y == 0, exp(d$x2), 0)
  d$x_zpos <- ifelse(d$y == 0, 0, exp(d$x1))
  d$f4 <- factor(ifelse(d$dzero == 1, 4, f1c))
  d$f4p <- factor(ifelse(d$dpos == 1, 4, f1c))
  d$y_nozero <- d$y + 1
  d$y_allzero <- 0
  d$y_half <- d$y / 2
  d$y_neg <- ifelse(d$row == 1, -1, d$y)
  d$x2_miss <- ifelse(d$row <= 25, NA, d$x2)
  d$fsingle <- factor(rep(1, nrow(d)))
  d$xconst <- 5
  for (k in c(3, 5, 6)) d[[paste0("g", k)]] <- 1 + d$cluster_id %% k
  d$w10 <- 10 * d$w
  d
}

zi_edge_pick <- function(e, case, model, family, se_type, weights = "none", cluster = "", tol = "tight") {
  e[e$case == case & e$model == model & e$family == family & e$se_type == se_type & e$weights == weights &
      e$cluster == cluster & e$tol == tol, ]
}
zi_edge_scalar <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
zi_edge_coef <- function(x, quantity) {
  r <- x[x$block == "coef" & x$quantity == quantity, ]
  setNames(r$value, r$term)
}
