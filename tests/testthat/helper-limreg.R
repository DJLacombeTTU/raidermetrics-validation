# helper-limreg.R
#
# Helpers for the Tobit and truncated regression tests: the simulated data
# sim_tobit and sim_truncated (script 56), the Stata references of scripts 57
# and 58 (stata_limreg_edge_behavior.dta, stata_limreg_<model>.dta), the R
# references of scripts 57b and 59 (r_limreg_edge.rds,
# r_limreg_<model>_<case>.rds), and the edge variables of script 57. Term
# names are mapped with fr_stata_term() and fr_canon() (helper-fracreg.R: f1
# has the same levels here).

read_sim_tobit <- function() {
  d <- utils::read.csv(validation_path("data", "sim_tobit.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = fr_f1_levels)
  d
}
read_sim_truncated <- function() {
  d <- utils::read.csv(validation_path("data", "sim_truncated.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = fr_f1_levels)
  d
}

read_lim_stata <- function(model) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", sprintf("stata_limreg_%s.dta", model))))
  for (v in c("term", "col", "strvalue", "quantity", "family", "case")) x[[v]][is.na(x[[v]])] <- ""
  x$term <- fr_canon(x$term)
  x$col <- fr_canon(x$col)
  x$value <- as.numeric(x$value)
  x
}
read_lim_r <- function(model, case) readRDS(validation_path("reference", sprintf("r_limreg_%s_%s.rds", model, case)))

# Stata's values of one family and case, named by term (or term|col for V)
lim_stata_family <- function(x, family, case, quantity) {
  r <- x[x$family == family & x$case == case & x$quantity == quantity, ]
  setNames(r$value, if (quantity == "V") paste(r$term, r$col, sep = "|") else r$term)
}
lim_stata_scalar <- function(x, family, case, quantity, term = "") {
  r <- x[x$family == family & x$case == case & x$quantity == quantity & x$term == term, ]
  stopifnot(nrow(r) == 1)
  if (nzchar(r$strvalue)) r$strvalue else r$value
}

# The grid's limits and sample (scripts 58 and 59): Tobit on contrib_pct at
# 0 and 15, or one of them; truncated regression on assets_k at 250, or at
# 250 and 700 on the rows below 700
lim_case_limits <- function(model, case) {
  if (model == "tobit") {
    return(list(lower = if (startsWith(case, "two") || startsWith(case, "lower")) 0,
                upper = if (startsWith(case, "two") || startsWith(case, "upper")) 15))
  }
  list(lower = 250, upper = if (startsWith(case, "two")) 700)
}
lim_main_fit <- function(d, model, case, ...) {
  lim <- lim_case_limits(model, case)
  if (model == "truncated" && !is.null(lim$upper)) d <- d[d$assets_k < lim$upper, ]
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  limreg_fit(d, if (model == "tobit") "contrib_pct" else "assets_k", c("x1", "x2"), "f1", model = model,
             lower = lim$lower, upper = lim$upper, seType = se, cluster = if (se == "cluster") "cluster_id",
             weights = if (grepl("_pw_", case)) "w", ...)
}

# A fit's coefficients and ln sigma, named as the references name them (_cons,
# x1, x2, 2.f1, 3.f1, lnsigma); z and p for the coefficients only
lim_est <- function(fit, quantity) {
  out <- fr_est(fit$coefs, quantity)
  if (quantity %in% c("b", "se", "ll", "ul")) {
    sr <- fit$scale[fit$scale$key == "lnsigma", ]
    out <- c(out, lnsigma = sr[[fr_cols[[quantity]]]])
  }
  out
}
lim_est_vcov <- function(V) {
  nm <- rownames(V)
  b <- nm != "lnsigma"
  nm[b] <- fr_stata_term(nm[b])
  setNames(as.vector(V), paste(rep(nm, times = ncol(V)), rep(nm, each = nrow(V)), sep = "|"))
}

# z, p and the 95% interval of reference margins from their b and se
lim_ref_inference <- function(b, se) {
  z <- b / se
  list(b = b, se = se, z = z, pvalue = 2 * stats::pnorm(-abs(z)), ll = b - stats::qnorm(0.975) * se,
       ul = b + stats::qnorm(0.975) * se)
}

# ---- The edge cases (scripts 57 and 57b) ----------------------------------------

read_lim_edge <- function() {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_limreg_edge_behavior.dta")))
  for (v in c("term", "col", "strvalue", "model", "cmd", "se_type", "weights", "tol", "cluster", "block", "quantity")) {
    x[[v]][is.na(x[[v]])] <- ""
  }
  x$term <- fr_canon(x$term)
  x$value <- as.numeric(x$value)
  x
}
lim_edge_value <- function(e, case, model, cmd, quantity, block = "fit", se_type = NULL, weights = NULL, cluster = NULL,
                           tol = "tight") {
  r <- e[e$case == case & e$model == model & e$cmd == cmd & e$block == block & e$quantity == quantity, ]
  if (!is.null(tol)) r <- r[r$tol == tol, ]
  if (!is.null(se_type)) r <- r[r$se_type == se_type, ]
  if (!is.null(weights)) r <- r[r$weights == weights, ]
  if (!is.null(cluster)) r <- r[r$cluster == cluster, ]
  r
}

# The edge variables of script 57, rebuilt from the data and row order (the
# random draws read from its results file); the tests confirm each one's count
# and sum against Stata's
lim_edge_wedges <- function(d) {
  d$x1_miss <- ifelse(d$row <= 25, NA, d$x1)
  d$x3 <- d$x1 + d$x2
  for (k in c(3, 5, 6)) d[[paste0("g", k)]] <- 1 + d$cluster_id %% k
  d$w_miss <- ifelse(d$row >= 26 & d$row <= 45, NA, d$w)
  d$w_zero <- ifelse(d$row >= 46 & d$row <= 65, 0, d$w)
  d$w_neg <- ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)
  d$w_all <- ifelse(d$row >= 26 & d$row <= 45, NA, ifelse(d$row >= 46 & d$row <= 65, 0, ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)))
  d
}
lim_edge_tobit <- function() {
  d <- read_sim_tobit()
  d$c <- d$contrib_pct
  d$row <- seq_len(nrow(d))
  grp <- ifelse(d$c <= 0, 0, ifelse(d$c >= 15, 2, 1))
  rk <- ave(d$row, grp, FUN = seq_along)
  f1c <- as.integer(d$f1)
  d$fl <- factor(ifelse(grp == 0 & rk <= 40, 4, f1c))
  d$flu <- factor(ifelse(grp == 2 & rk <= 40, 4, f1c))
  d$fr <- factor(ifelse((grp == 0 & rk <= 40) | (grp == 1 & rk == 1), 4, f1c))
  d$xc <- ifelse(grp == 0, exp(d$x2), 0)
  d$xa <- d$x1 + ifelse(grp == 0, exp(d$x2), 0)
  d$xb <- d$x1
  d$xcp <- ifelse(grp == 0, 0, exp(d$x1))
  d$y_pf <- pmin(pmax(1 + 2 * d$x1 - 1.6 * d$x2 + 1.2 * (f1c == 2) + 2.4 * (f1c == 3), 0), 15)
  d$y_both <- ifelse(d$c < 7.5, 0, 15)
  d$y_allc <- 0
  lim_edge_wedges(d)
}
lim_edge_truncated <- function(e) {
  d <- read_sim_truncated()
  d$a <- d$assets_k
  d$row <- seq_len(nrow(d))
  for (v in c("t_ln", "t_gam", "t_beta", "y_lr")) {
    x <- e[e$block == "draws" & e$quantity == v, ]
    d[[v]] <- x$value[order(as.integer(x$term))]
  }
  d$y_at <- ifelse(d$row == 1, 250, d$a)
  lim_edge_wedges(d)
}
# The cut points of the heavy truncation cases: the 301st and 61st largest
# assets_k
lim_heavy_cut <- function(d, rank) sort(d$a, decreasing = TRUE)[rank]
