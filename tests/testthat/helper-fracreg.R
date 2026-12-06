# helper-fracreg.R
#
# Helpers for the fractional regression tests: the simulated data, the Stata
# references of scripts 38 and 39 (stata_fracreg_edge_behavior.dta,
# stata_fracreg_<family>.dta), the R references of scripts 38b and 40
# (r_fracreg_edge_<link>.rds, r_fracreg_<link>_<case>.rds), the edge
# variables of script 38, and the mapping between their names and
# fracreg_fit()'s keys. The decision rule is expect_parity()
# (helper-references.R, CONVENTIONS 7); edge_ref() is helper-mnreg.R's.

fr_f1_levels <- c("Low income", "Middle income", "High income")

read_sim_fr <- function() {
  d <- utils::read.csv(validation_path("data", "sim_fractional.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = fr_f1_levels)
  d
}

# Stata's names without the equation and with base levels as <n>.<factor>
fr_canon <- function(t) sub("^([0-9]+)(b|bn|o)?\\.", "\\1.", sub("^[^:]*:", "", t))

read_fr_stata <- function(family) {
  x <- as.data.frame(haven::read_dta(validation_path("reference", sprintf("stata_fracreg_%s.dta", family))))
  for (v in c("term", "col", "strvalue", "quantity")) x[[v]][is.na(x[[v]])] <- ""
  x$term <- fr_canon(x$term)
  x$col <- fr_canon(x$col)
  x$value <- as.numeric(x$value)
  x
}
read_fr_r <- function(link, case) readRDS(validation_path("reference", sprintf("r_fracreg_%s_%s.rds", link, case)))

fr_main_fit <- function(d, case, link, ...) {
  se <- sub("pw_", "", case)
  fracreg_fit(d, "stock_share", c("x1", "x2"), "f1", link = link, seType = se,
              cluster = if (se == "cluster") "cluster_id", weights = if (startsWith(case, "pw_")) "w", ...)
}

# A term key as Stata names it: intercept -> _cons, cov:x1 -> x1, a level of a
# factor -> <code>.<factor>, code the level's position in `levels`
fr_stata_term <- function(key, levels = fr_f1_levels) {
  vapply(key, function(k) {
    if (k == "intercept") return("_cons")
    if (startsWith(k, "cov:")) return(sub("^cov:", "", k))
    parts <- regmatches(k, regexec("^fac:([0-9]+):(.*)$", k))[[1]]
    nch <- as.integer(parts[2])
    rest <- parts[3]
    fac <- substr(rest, 1, nch)
    lev <- substr(rest, nch + 2, nchar(rest))
    paste0(if (fac == "f1") match(lev, levels) else lev, ".", fac)
  }, character(1), USE.NAMES = FALSE)
}

# The estimator's tables, named as the references name them
fr_cols <- c(b = "estimate", se = "se", z = "z", pvalue = "p", ll = "lower", ul = "upper")
fr_est <- function(tab, quantity) {
  tab <- tab[!tab$omitted, ]
  setNames(tab[[fr_cols[[quantity]]]], fr_stata_term(tab$key))
}
fr_est_vcov <- function(V) {
  nm <- fr_stata_term(rownames(V))
  setNames(as.vector(V), paste(rep(nm, times = ncol(V)), rep(nm, each = nrow(V)), sep = "|"))
}
fr_ref_vcov <- function(V) setNames(as.vector(V), paste(rep(rownames(V), times = ncol(V)), rep(colnames(V), each = nrow(V)), sep = "|"))
fr_stata_family <- function(x, link, case, quantity) {
  r <- x[x$link == link & x$case == case & x$quantity == quantity, ]
  setNames(r$value, if (quantity == "V") paste(r$term, r$col, sep = "|") else r$term)
}
fr_stata_scalar <- function(x, link, case, quantity) {
  v <- x$value[x$link == link & x$case == case & x$quantity == quantity]
  stopifnot(length(v) == 1)
  v
}
# Stata's coefficient-type rows without base levels (b = 0, se = 0 or missing)
fr_drop_base <- function(v, keep) v[names(v) %in% keep]

# ---- The edge cases (script 38) ----------------------------------------------

# Script 38's edge variables, rebuilt from the data and row order (no random
# numbers); the tests confirm each one's count and sum against Stata's
fr_edge_data <- function() {
  d <- read_sim_fr()
  d$row <- seq_len(nrow(d))
  y <- d$stock_share
  Z <- y == 0
  O <- y == 1
  I <- !Z & !O
  rk <- ave(d$row, Z, O, FUN = seq_along)
  f1c <- as.integer(d$f1)
  d$xz <- ifelse(Z, 0, exp(d$x1))
  d$xp <- ifelse(Z, exp(d$x2), 0)
  d$xs <- ifelse(I, 0, ifelse(Z, -exp(d$x1), exp(d$x2)))
  d$xs1 <- ifelse(I & rk == 1, 0.5, d$xs)
  d$fz <- factor(ifelse(Z & rk <= 40, 4, f1c))
  d$fo <- factor(ifelse(O & rk <= 30, 4, f1c))
  d$fm <- factor(ifelse((Z | O) & rk <= 20, 4, f1c))
  d$fb <- factor(ifelse(Z & rk <= 20, 4, ifelse(O & rk <= 20, 5, f1c)))
  d$fr <- factor(ifelse((Z & rk <= 40) | (I & rk == 1), 4, f1c))
  s <- ifelse(I, 0, ifelse(Z, -(1 + abs(d$x2)), 1 + abs(d$x2)))
  s1 <- ifelse(I & rk == 1, 0.5, s)
  d$xa <- d$x1 + 0.5 * s
  d$xb <- d$x1 - 0.5 * s
  d$xa1 <- d$x1 + 0.5 * s1
  d$xb1 <- d$x1 - 0.5 * s1
  d$y_hi <- ifelse(d$row == 1, 1.2, y)
  d$y_lo <- ifelse(d$row == 1, -0.1, y)
  d$y_pct <- 100 * y
  d$y_eps_hi <- ifelse(d$row == 1, 1 + 1e-9, y)
  d$y_eps_lo <- ifelse(d$row == 1, -1e-9, y)
  d$y_bin <- as.numeric(y >= 0.25)
  d$y_c0 <- 0
  d$y_c1 <- 1
  d$y_c03 <- 0.3
  d$y_int <- 0.01 + 0.98 * y
  d$x1_miss <- ifelse(d$row <= 25, NA, d$x1)
  d$x3 <- d$x1 + d$x2
  for (k in c(3, 5, 6)) d[[paste0("g", k)]] <- 1 + d$cluster_id %% k
  d$w_miss <- ifelse(d$row >= 26 & d$row <= 45, NA, d$w)
  d$w_zero <- ifelse(d$row >= 46 & d$row <= 65, 0, d$w)
  d$w_neg <- ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)
  d$w_all <- ifelse(d$row >= 26 & d$row <= 45, NA, ifelse(d$row >= 46 & d$row <= 65, 0, ifelse(d$row >= 66 & d$row <= 85, -d$w, d$w)))
  d$s_ <- s
  d$s1_ <- s1
  d
}
fr_edge_nc <- function(d) {
  nc <- d[1, ]
  nc$x1 <- -200
  nc$stock_share <- 0
  out <- rbind(nc, d)
  out$x1e5 <- out$x1 * 1e5
  out
}

read_fr_edge <- function() {
  x <- as.data.frame(haven::read_dta(validation_path("reference", "stata_fracreg_edge_behavior.dta")))
  for (v in c("term", "col", "strvalue", "model", "se_type", "weights", "cluster", "tol")) x[[v]][is.na(x[[v]])] <- ""
  x$value <- as.numeric(x$value)
  x
}
fr_edge_pick <- function(e, case, model, link, se_type = "robust", weights = "none", cluster = "", tol = "tight") {
  e[e$case == case & e$model == model & e$link == link & e$se_type == se_type & e$weights == weights &
      e$cluster == cluster & e$tol == tol, ]
}
fr_edge_scalar <- function(x, q) { v <- x$value[x$block == "fit" & x$quantity == q]; if (length(v)) v[1] else NA_real_ }
fr_edge_coef <- function(x, quantity) {
  r <- x[x$block == "coef" & x$quantity == quantity, ]
  setNames(r$value, r$term)
}
read_fr_edge_r <- function(link) readRDS(validation_path("reference", sprintf("r_fracreg_edge_%s.rds", link)))

# Script 38 records two "rc" rows in a fit's block fit: first the return code
# (_rc), then the estimator's e(rc) (fracreg's and ml's optimizer code). The
# second is renamed e_rc, so edge_ref() (helper-mnreg.R) reads the return code
fr_edge_ref <- function(x) {
  i <- which(x$block == "fit" & x$quantity == "rc")
  if (length(i) > 1) x$quantity[i[-1]] <- "e_rc"
  edge_ref(x)
}

# The cases whose judged Stata reference is the evaluator fracml (FD3):
# fracreg's fit does not reach the maximum
fr_fracml_judged <- list(logit = "x_split1", probit = c("x_split1", "nc1", "nc2"))
