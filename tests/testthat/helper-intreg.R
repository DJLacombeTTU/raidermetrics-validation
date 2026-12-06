# helper-intreg.R
#
# Helpers for the interval regression tests (TOBIT_SPEC.md, Section 5, tests
# I-1 to I-12): the bands of sim_tobit (contrib_lo, contrib_hi) and
# sim_interval's mixed and current-status outcomes (script 62), the Stata
# references of scripts 63 and 64 (stata_limreg_interval_edge.dta,
# stata_limreg_interval.dta) and the R references of scripts 63b and 65
# (r_limreg_interval_edge.rds, r_limreg_interval_<data>_<case>.rds). Term
# names are mapped as in helper-fracreg.R, with the factor's own levels.

read_sim_interval <- function() {
  d <- utils::read.csv(validation_path("data", "sim_interval.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = fr_f1_levels)
  d
}
read_sim_interval_edge <- function() {
  d <- utils::read.csv(validation_path("data", "sim_interval_edge.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1)
  d
}

read_int_stata <- function(file = "stata_limreg_interval.dta") {
  x <- as.data.frame(haven::read_dta(validation_path("reference", file)))
  for (v in intersect(c("term", "col", "strvalue", "quantity", "family", "case", "model", "tool", "tol", "block"), names(x))) {
    x[[v]][is.na(x[[v]])] <- ""
  }
  x$term <- fr_canon(x$term)
  if ("col" %in% names(x)) x$col <- fr_canon(x$col)
  x$value <- as.numeric(x$value)
  x
}
read_int_r <- function(data, case) readRDS(validation_path("reference", sprintf("r_limreg_interval_%s_%s.rds", data, case)))

int_stata_family <- function(x, data, family, case, quantity) {
  r <- x[x$model == data & x$family == family & x$case == case & x$quantity == quantity, ]
  setNames(r$value, if (quantity == "V") paste(r$term, r$col, sep = "|") else r$term)
}
int_stata_scalar <- function(x, data, family, case, quantity, term = "") {
  r <- x[x$model == data & x$family == family & x$case == case & x$quantity == quantity & x$term == term, ]
  stopifnot(nrow(r) == 1)
  if (nzchar(r$strvalue)) r$strvalue else r$value
}

# The grid's data (scripts 64 and 65): the bands, or sim_interval's mixed or
# current-status outcome, as columns lo and hi
int_data <- function(data) {
  if (data == "band") {
    d <- read_sim_tobit()
    d$lo <- d$contrib_lo
    d$hi <- d$contrib_hi
  } else {
    d <- read_sim_interval()
    d$lo <- d[[paste0(data, "_lo")]]
    d$hi <- d[[paste0(data, "_hi")]]
  }
  d
}
int_lims <- list(two = c(0, 15), lower = c(0, NA), upper = c(NA, 15))
int_fit <- function(d, case, lims = NULL, ...) {
  se <- if (grepl("cluster", case)) "cluster" else if (grepl("robust", case)) "robust" else "oim"
  limreg_fit(d, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "lo", upperBound = "hi",
             lower = if (!is.null(lims) && !is.na(lims[1])) lims[1], upper = if (!is.null(lims) && !is.na(lims[2])) lims[2],
             seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (grepl("pw_", case)) "w", ...)
}

# Estimates named as the references name them, the factor's levels given
int_est <- function(fit, quantity, levels = fr_f1_levels) {
  tab <- fit$coefs[!fit$coefs$omitted, ]
  out <- setNames(tab[[fr_cols[[quantity]]]], fr_stata_term(tab$key, levels))
  if (quantity %in% c("b", "se", "ll", "ul")) {
    sr <- fit$scale[fit$scale$key == "lnsigma", ]
    out <- c(out, lnsigma = sr[[fr_cols[[quantity]]]])
  }
  out
}
int_est_vcov <- function(V, levels = fr_f1_levels) {
  nm <- rownames(V)
  b <- nm != "lnsigma"
  nm[b] <- fr_stata_term(nm[b], levels)
  setNames(as.vector(V), paste(rep(nm, times = ncol(V)), rep(nm, each = nrow(V)), sep = "|"))
}

# The band code of I1-D13's tests: sim_tobit's six bands as codes 1 to 6
# (cut points 0, 3, 6, 10, 15, both ends open)
int_band_code <- function(d) {
  ifelse(is.na(d$contrib_lo), 1L, ifelse(is.na(d$contrib_hi), 6L, match(d$contrib_lo, c(0, 3, 6, 10)) + 1L))
}

# The edge cases of script 63, by case: the data, the predictors, the SEs
int_edge_case <- function(e, st, case) {
  d <- e[e$case == case, ]
  d$f1 <- droplevels(factor(d$f1, levels = sort(unique(e$f1[e$case == case]))))
  spec <- function(q) st$strvalue[st$case == case & st$block == "spec" & st$quantity == q][1]
  preds <- strsplit(spec("predictors"), " ")[[1]]
  preds <- preds[nzchar(preds)]
  se <- spec("se_type")
  list(d = d, covs = setdiff(preds, "i.f1"), factors = if ("i.f1" %in% preds) "f1" else character(0),
       se = if (grepl("cluster", se)) "cluster" else if (grepl("robust", se)) "robust" else "oim",
       weighted = nzchar(spec("weights")), code = spec("code"),
       judged = isTRUE(st$value[st$case == case & st$block == "spec" & st$quantity == "judged"][1] == 1))
}
int_edge_fit <- function(x, ...) {
  limreg_fit(x$d, NULL, x$covs, x$factors, model = "interval", lowerBound = "lo", upperBound = "hi", seType = x$se,
             cluster = if (x$se == "cluster") "cluster_id", weights = if (x$weighted) "w", marginStats = character(0), ...)
}
