# helper-panelreg.R
#
# Shared helpers for the Panel Regression tests (PANEL_SPEC.md, Section 5):
# the simulated panels of script 68, the references of scripts 69 to 71, the
# map from Stata's term names to panelreg_fit()'s keys, and a runner for the
# grid's cases.

pnl_emp <- c("Unemployed", "Part-time", "Full-time")
pnl_reg <- c("Northeast", "Midwest", "South", "West")

# A Stata file as a data frame: labelled columns as factors in value order
pnl_read_dta <- function(path) {
  x <- haven::read_dta(path)
  as.data.frame(lapply(x, function(v) {
    labs <- attr(v, "labels")
    if (inherits(v, "haven_labelled") && length(labs)) {
      labs <- sort(labs)
      factor(names(labs)[match(as.numeric(v), labs)], levels = names(labs))
    } else if (inherits(v, "haven_labelled")) {
      as.vector(v)
    } else v
  }), stringsAsFactors = FALSE)
}
pnl_data <- function(D) pnl_read_dta(validation_path("data", if (D == "b") "sim_panel.dta" else "sim_panel_unbal.dta"))
pnl_edge_data <- function(case) {
  d <- pnl_read_dta(validation_path("data", "sim_panel_edge.dta"))
  d$household_txt[d$household_txt == ""] <- NA
  d <- d[d$case == case, ]
  rownames(d) <- NULL
  d
}

pnl_stata <- function() {
  st <- as.data.frame(haven::read_dta(validation_path("reference", "stata_panel.dta")))
  st$strvalue <- as.character(st$strvalue)
  st
}
pnl_r <- function(D, case) readRDS(validation_path("reference", sprintf("r_panel_%s_%s.rds", D, case)))

# Stata's (and the R references') term names to keys; NA for base levels
# and omitted terms
pnl_key <- function(term) {
  vapply(term, function(x) {
    if (grepl("^([0-9]*)(b|o|bo|ob)\\.", x) || grepl("^o\\.", x)) return(NA_character_)
    if (startsWith(x, "mean:")) {
      inner <- pnl_key(sub("^mean:", "", x))
      return(if (is.na(inner)) NA_character_ else paste0("mean:", inner))
    }
    x <- sub("^D\\.", "", x)
    if (x == "_cons") return("intercept")
    if (x == "emp2") return(raidermetrics:::term_key_fac("employment", pnl_emp[2]))
    if (x == "emp3") return(raidermetrics:::term_key_fac("employment", pnl_emp[3]))
    m <- regmatches(x, regexec("^([0-9]+)\\.(employment|region|year)$", x))[[1]]
    if (length(m) == 3) {
      if (m[3] == "year") return(paste0("time:", m[2]))
      labs <- if (m[3] == "employment") pnl_emp else pnl_reg
      return(raidermetrics:::term_key_fac(m[3], labs[as.integer(m[2])]))
    }
    raidermetrics:::term_key_cov(x)
  }, character(1), USE.NAMES = FALSE)
}

# The grid's cases (script 70) as panelreg_fit() calls
pnl_case_args <- function(case) {
  est <- sub("2?_.*$", "", case)
  est <- c(pool = "pooled", fe = "fe", re = "re", cre = "re", be = "be", fd = "fd")[[est]]
  tv <- est %in% c("fe", "fd")
  list(covs = if (tv) c("income_k", "debt_ratio") else c("income_k", "debt_ratio", "educ_yrs"),
       factors = if (tv) "employment" else c("employment", "region"),
       estimator = est, timeEffects = grepl("2_", case), mundlak = startsWith(case, "cre"),
       hausman = case %in% c("re_model", "re2_model", "re_cluster", "re2_cluster"),
       seType = if (endsWith(case, "_model")) "model" else "cluster",
       weights = if (endsWith(case, "_pw")) "hh_weight" else NULL)
}
pnl_run_case <- function(d, case) {
  a <- pnl_case_args(case)
  panelreg_fit(d, "savings_pct", "household", "year", a$covs, a$factors, a$estimator, a$timeEffects, a$mundlak,
               a$hausman, a$seType, a$weights)
}

# The fit's coefficient-type values, all tables together, by key
pnl_est <- function(f, q) {
  tab <- rbind(f$coefs[, c("key", "estimate", "se", "stat", "p", "lower", "upper", "df", "omitted")],
               f$time_effects[, c("key", "estimate", "se", "stat", "p", "lower", "upper", "df", "omitted")],
               f$means[, c("key", "estimate", "se", "stat", "p", "lower", "upper", "df", "omitted")])
  tab <- tab[!tab$omitted, ]
  col <- c(b = "estimate", se = "se", stat = "stat", pvalue = "p", ll = "lower", ul = "upper", df = "df")[[q]]
  setNames(tab[[col]], tab$key)
}
pnl_est_vcov <- function(V) setNames(as.vector(V), paste(rep(rownames(V), times = ncol(V)), rep(colnames(V), each = nrow(V)), sep = "|"))
pnl_vcov_ref <- function(terms, cols, values) {
  k1 <- pnl_key(terms); k2 <- pnl_key(cols)
  ok <- !is.na(k1) & !is.na(k2)
  setNames(values[ok], paste(k1[ok], k2[ok], sep = "|"))
}
