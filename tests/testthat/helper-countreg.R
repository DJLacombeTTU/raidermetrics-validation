# helper-countreg.R
#
# Helpers for the count regression tests: the simulated data sim_count, the
# Stata references of scripts 45 and 46 (stata_countreg_edge_behavior.dta,
# stata_countreg_<model>.dta), the R references of scripts 45b and 47
# (r_countreg_edge_<model>.rds, r_countreg_<model>_<case>.rds), the edge
# variables of script 45, and the covariance rule of CONVENTIONS 7 as
# amended on 2026-11-04 (expect_parity_vcov()). Term names are mapped with
# fr_stata_term() (helper-fracreg.R: f1 has the same levels here).

read_sim_count <- function() {
  d <- utils::read.csv(validation_path("data", "sim_count.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = fr_f1_levels)
  d
}

read_cnt_stata <- function(model) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", sprintf("stata_countreg_%s.dta", model))))
  for (v in c("term", "col", "strvalue", "quantity", "family", "case")) x[[v]][is.na(x[[v]])] <- ""
  x$term <- fr_canon(x$term)
  x$col <- fr_canon(x$col)
  x$value <- as.numeric(x$value)
  x
}
read_cnt_r <- function(model, case) readRDS(validation_path("reference", sprintf("r_countreg_%s_%s.rds", model, case)))

# Stata's values of one family and case, named by term (or term|col for V)
cnt_stata_family <- function(x, family, case, quantity) {
  r <- x[x$family == family & x$case == case & x$quantity == quantity, ]
  setNames(r$value, if (quantity == "V") paste(r$term, r$col, sep = "|") else r$term)
}
cnt_stata_scalar <- function(x, family, case, quantity, term = "") {
  v <- x$value[x$family == family & x$case == case & x$quantity == quantity & x$term == term]
  stopifnot(length(v) == 1)
  v
}

# The package's fit for a grid case (script 46's and 47's seven cases)
cnt_main_fit <- function(d, model, case, ...) {
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  countreg_fit(d, "late_payments", c("x1", "x2"), "f1",
               exposure = if (case %in% c("noexp_oim", "offset_oim")) NULL else "months_observed",
               offset = if (case == "offset_oim") "lnmonths" else NULL,
               model = model, seType = se, cluster = if (se == "cluster") "cluster_id",
               weights = if (startsWith(case, "pw_")) "w", ...)
}

# A fit's coefficients with, for NB2, ln alpha, named as the references name
# them (_cons, x1, x2, 2.f1, 3.f1, lnalpha)
cnt_est <- function(fit, quantity) {
  out <- fr_est(fit$coefs, quantity)
  if (!is.null(fit$dispersion) && !fit$fit$boundary && quantity %in% c("b", "se", "ll", "ul")) {
    dr <- fit$dispersion[fit$dispersion$key == "lnalpha", ]
    out <- c(out, lnalpha = dr[[c(b = "estimate", se = "se", ll = "lower", ul = "upper")[[quantity]]]])
  }
  out
}
cnt_est_vcov <- function(V) {
  nm <- rownames(V)
  b <- nm != "lnalpha"
  nm[b] <- fr_stata_term(nm[b])
  setNames(as.vector(V), paste(rep(nm, times = ncol(V)), rep(nm, each = nrow(V)), sep = "|"))
}

# CONVENTIONS 7 for covariance matrices (amended 2026-11-04): diagonal
# elements by expect_parity(); an off-diagonal element passes when
# |a - e| / sqrt(e_ii e_jj) <= 1e-6, the diagonal from the reference compared
# against. actual and expected are named "a|b"
expect_parity_vcov <- function(actual, expected, label) {
  same <- setequal(names(actual), names(expected)) && length(actual) == length(expected)
  testthat::expect(same, sprintf("%s: elements differ", label))
  if (!same) return(invisible(FALSE))
  a <- actual[names(expected)]
  ij <- strsplit(names(expected), "|", fixed = TRUE)
  ri <- vapply(ij, `[`, "", 1)
  ci <- vapply(ij, `[`, "", 2)
  diag_e <- setNames(expected[ri == ci], ri[ri == ci])
  on_diag <- ri == ci
  expect_parity(a[on_diag], expected[on_diag], paste(label, "(diagonal)"))
  off <- which(!on_diag)
  if (length(off) == 0) return(invisible(TRUE))
  d <- abs(a[off] - expected[off]) / sqrt(diag_e[ri[off]] * diag_e[ci[off]])
  worst <- which.max(d)
  testthat::expect(all(is.finite(d) & d <= 1e-6), sprintf(
    "%s (off-diagonal): %d of %d elements outside 1e-6 on the correlation scale. Worst, %s: %s.",
    label, sum(!(is.finite(d) & d <= 1e-6)), length(d), names(expected)[off][worst], format(d[worst], digits = 3)))
  invisible(all(d <= 1e-6))
}

# ---- The edge cases (script 45) ----------------------------------------------

# Script 45's edge variables, rebuilt from the data and row order; y_pois,
# Stata's draw, is read from the results file (block ypois)
cnt_edge_data <- function(e) {
  d <- read_sim_count()
  d$y <- d$late_payments
  d$row <- seq_len(nrow(d))
  Z <- d$y == 0
  P <- d$y > 0
  rk <- ave(d$row, Z, FUN = seq_along)
  f1c <- as.integer(d$f1)
  d$fz <- factor(ifelse(Z & rk <= 40, 4, f1c))
  d$ft <- factor(ifelse(Z & rk <= 40, 4, ifelse(Z & rk > 40 & rk <= 80, 5, f1c)))
  d$f0 <- factor(ifelse(Z & rk <= 40, 0, f1c))
  d$fr <- factor(ifelse((Z & rk <= 40) | (P & rk == 1), 4, f1c))
  d$xp <- ifelse(Z, exp(d$x2), 0)
  d$xz <- ifelse(Z, 0, exp(d$x1))
  d$xt <- ifelse(Z, d$x2, 0)
  d$xa <- d$x1 + ifelse(Z, exp(d$x2), 0)
  d$xb <- d$x1
  d$xa1 <- d$xa + ifelse(P & rk == 1, 0.5, 0)
  d$y_neg <- ifelse(d$row == 1, -1, d$y)
  d$y_zero <- 0
  d$y_half <- d$y / 2
  d$y_bin <- as.numeric(d$y > 0)
  d$y_012 <- pmin(d$y, 2)
  d$y_big <- d$y + 1e9
  d$y_huge <- d$y * 1e6
  es <- exp(0.5 * d$x1 - 0.4 * d$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3))
  d$mu_d <- d$months_observed * exp(log(2 / (21 * mean(es)))) * es
  d$y_det <- floor(d$mu_d + 0.5)
  yp <- e[e$block == "ypois", ]
  d$y_pois <- yp$value[order(as.integer(yp$term))]
  d$expo0 <- ifelse(d$row == 1, 0, d$months_observed)
  d$exponeg <- ifelse(d$row == 1, -1, d$months_observed)
  d$expo_miss <- ifelse(d$row <= 25, NA, d$months_observed)
  d$lnmonths <- log(d$months_observed)
  d$lnexpo0 <- log(d$expo0)
  d$x1_miss <- ifelse(d$row <= 25, NA, d$x1)
  d$x3 <- d$x1 + d$x2
  for (k in c(3, 5, 6)) d[[paste0("g", k)]] <- 1 + d$cluster_id %% k
  d$w_miss <- ifelse(d$row >= 26 & d$row <= 45, NA, d$w)
  d$w_zero <- ifelse(d$row >= 46 & d$row <= 65, 0, d$w)
  d$w_neg <- ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)
  d$w_all <- ifelse(d$row >= 26 & d$row <= 45, NA, ifelse(d$row >= 46 & d$row <= 65, 0, ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)))
  d
}
# nc1 and nc2: row 1 repeated last with y = 0 and x1 = -2000 (+2000)
cnt_edge_nc <- function(d, x1) {
  nc <- d[1, ]
  nc$y <- 0
  nc$late_payments <- 0
  nc$x1 <- x1
  rbind(d, nc)
}

read_cnt_edge <- function() {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_countreg_edge_behavior.dta")))
  for (v in c("term", "col", "strvalue", "model", "family", "se_type", "weights", "cluster", "tol")) x[[v]][is.na(x[[v]])] <- ""
  x$value <- as.numeric(x$value)
  x
}
cnt_edge_pick <- function(e, case, model, family, se_type, weights = "none", cluster = "", tol = "tight") {
  e[e$case == case & e$model == model & e$family == family & e$se_type == se_type & e$weights == weights &
      e$cluster == cluster & e$tol == tol, ]
}
cnt_edge_scalar <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
cnt_edge_coef <- function(x, quantity) {
  r <- x[x$block == "coef" & x$quantity == quantity, ]
  setNames(r$value, fr_canon(sub("^.*lnalpha.*$", "lnalpha", r$term)))
}
read_cnt_edge_r <- function(model) readRDS(validation_path("reference", sprintf("r_countreg_edge_%s.rds", model)))
# Script 45 records two "rc" rows per fit, as script 38 does: the return code,
# then e(rc); fr_edge_ref() renames the second and applies edge_ref()
cnt_edge_ref <- function(x) fr_edge_ref(x)
