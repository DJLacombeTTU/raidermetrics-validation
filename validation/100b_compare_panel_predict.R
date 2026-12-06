# 100b_compare_panel_predict.R
#
# Pipeline 100, second script (1.4.0, phase U3; IMPROVEMENTS_SPEC.md,
# Section 10.1, D-4 as settled at Stop 1): Panel Regression's per-row values
# (panelreg_fit()'s fitted, residuals and positions; Section 5.4, D-3)
# against Stata's predict after the same fits (script 100), under the
# decision rule of CONVENTIONS 7, fixed before the comparison ran. Run from
# the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/100b_compare_panel_predict.R
#
# Reads   <refdir>/stata_panel_predict.dta (script 100); <datadir>/sim_panel.dta
#         and sim_panel_unbal.dta (script 68); <refdir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
#         <datadir> the same folder when it is set, otherwise validation/data
# Writes  <outdir>/100b_compare_panel_predict.csv and
#         100b_panel_predict_info.csv (LF line endings); <outdir> the folder
#         named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/output
#
# The module (this repository's R/, by pkgload): panelreg_fit() on the
# default model of script 70's grid (savings_pct on income_k, debt_ratio,
# educ_yrs, employment and region, the factors with their first levels as
# the base; no time effects, model-based SEs), pooled, FE (which omits the
# time-invariant educ_yrs and region itself) and RE. Each per-row value is
# placed in its data row by `positions` and matched to Stata's row by
# household and year. Judged, per data (b = sim_panel, u = sim_panel_unbal):
#   pool  the linear prediction against xb; the residual against residuals;
#   fe    the linear prediction against xb (Stata's xb includes _cons, the
#         average of the unit intercepts: this settles the module's FE
#         intercept convention); the residual against e; the unit effect
#         implied by the columns, y - (linear prediction) - (residual),
#         against u;
#   re    (xtreg, re sa, the module's components) the same three;
# and the fits' sigma_u and sigma_e (FE, RE), theta (RE, balanced) or its
# minimum and maximum over units (RE, unbalanced), and _cons against the
# module's intercept. Every data row must be matched once on both sides.
# The rule: a value passes when |module - Stata| / |Stata| <= 1e-6, or, where
# |Stata| < 1e-6, when |module - Stata| <= 1e-8 (as every panel reference
# since P2; PANEL_SPEC.md, Section 4). Reported, not judged
# (100b_panel_predict_info.csv): Stata's thta_5, thta_50 and thta_95 beside
# the module's median, and plain xtreg, re (Stata's default components) on
# the balanced panel against re sa: its sigma_u, sigma_e and theta, and the
# largest differences of its xb, e and u per row.

source("validation/r_validation_lib.R")
validation_lib_use("Script 100b", c("haven", "pkgload"))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"

st <- as.data.frame(haven::read_dta(file.path(refdir, "stata_panel_predict.dta")))
for (v in c("family", "data", "case", "quantity")) st[[v]] <- as.character(st[[v]])

# the decision rule, vectorized: the difference (relative, or absolute
# where |Stata| < 1e-6) and whether it passes
rule <- function(s, m) {
  small <- abs(s) < 1e-6
  d <- ifelse(small, abs(m - s), abs(m - s) / abs(s))
  list(diff = d, pass = !is.na(d) & ifelse(small, d <= 1e-8, d <= 1e-6))
}
rows <- list()
add <- function(data, case, quantity, kind, n, n_pass, stata, module, diff, where, pass) {
  rows[[length(rows) + 1]] <<- data.frame(data = data, case = case, quantity = quantity, kind = kind, n = n, n_pass = n_pass,
                                          stata = stata, module = module, max_diff = diff, where = where, pass = pass)
}
sfit <- function(D, cs, q) {
  v <- st$value[st$family == "fit" & st$data == D & st$case == cs & st$quantity == q]
  if (length(v) == 1) v else NA_real_
}

covs <- c("income_k", "debt_ratio", "educ_yrs")
factors <- c("employment", "region")
for (D in c("b", "u")) {
  raw <- haven::read_dta(file.path(datadir, if (D == "b") "sim_panel.dta" else "sim_panel_unbal.dta"))
  d <- data.frame(household = as.integer(raw$household), year = as.numeric(raw$year), savings_pct = as.numeric(raw$savings_pct),
                  income_k = as.numeric(raw$income_k), debt_ratio = as.numeric(raw$debt_ratio), educ_yrs = as.numeric(raw$educ_yrs),
                  employment = factor(as.integer(raw$employment), levels = 1:3),
                  region = factor(as.integer(raw$region), levels = 1:4))
  for (cs in c("pool", "fe", "re")) {
    est <- c(pool = "pooled", fe = "fe", re = "re")[[cs]]
    f <- panelreg_fit(d, "savings_pct", "household", "year", covs, factors, estimator = est, seType = "model")
    p <- f$positions
    stopifnot(length(p) == nrow(d), !anyDuplicated(p), length(f$fitted) == length(p), length(f$residuals) == length(p))
    key_m <- paste(d$household[p], d$year[p])
    vals <- list(xb = f$fitted, e = f$residuals)
    if (cs != "pool") vals$u <- d$savings_pct[p] - f$fitted - f$residuals
    for (q in names(vals)) {
      s <- st[st$family == "row" & st$data == D & st$case == cs & st$quantity == q, ]
      key_s <- paste(s$household, s$year)
      m <- match(key_m, key_s)
      ok_match <- !anyNA(m) && !anyDuplicated(m) && nrow(s) == length(p)
      r <- if (ok_match) rule(s$value[m], vals[[q]]) else list(diff = NA_real_, pass = FALSE)
      i <- if (ok_match) which.max(r$diff) else NA_integer_
      add(D, cs, q, "row", length(p), sum(r$pass), if (ok_match) s$value[m][i] else NA_real_,
          if (ok_match) vals[[q]][i] else NA_real_, if (ok_match) max(r$diff) else NA_real_,
          if (ok_match) paste("household", d$household[p][i], "year", d$year[p][i]) else "rows not matched one to one",
          ok_match && all(r$pass))
    }
    fq <- c(`_cons` = f$coefs$estimate[f$coefs$key == "intercept"])
    if (cs != "pool") fq <- c(fq, sigma_u = f$varcomp$sigma_u, sigma_e = f$varcomp$sigma_e)
    if (cs == "re") {
      fq <- c(fq, if (D == "b") c(theta = f$varcomp$theta) else c(thta_min = f$varcomp$theta_min, thta_max = f$varcomp$theta_max))
    }
    for (q in names(fq)) {
      s <- sfit(D, cs, q)
      r <- rule(s, fq[[q]])
      add(D, cs, q, "fit", 1L, sum(r$pass), s, fq[[q]], r$diff, "", isTRUE(r$pass))
    }
    if (cs == "re") {
      for (q in c("thta_5", "thta_50", "thta_95")) {
        if (D == "u") add(D, cs, q, "information", NA_integer_, NA_integer_, sfit(D, cs, q),
                          if (q == "thta_50") f$varcomp$theta_median else NA_real_, NA_real_,
                          if (q == "thta_50") "the module's median over units (quantile type 2)" else "", NA)
      }
    }
  }
}

# Plain xtreg, re on the balanced panel against re sa, both Stata's
# (information): `stata` holds plain re's value, `where` re sa's
for (q in c("sigma_u", "sigma_e", "theta", "_cons")) {
  a <- sfit("b", "re_plain", q); b <- sfit("b", "re", q)
  add("b", "re_plain vs re", q, "information", 1L, NA_integer_, a, NA_real_, abs(a - b) / abs(b),
      sprintf("Stata's re sa: %.12g; relative difference", b), NA)
}
for (q in c("xb", "e", "u")) {
  a <- st[st$family == "row" & st$data == "b" & st$case == "re_plain" & st$quantity == q, ]
  b <- st[st$family == "row" & st$data == "b" & st$case == "re" & st$quantity == q, ]
  m <- match(paste(b$household, b$year), paste(a$household, a$year))
  stopifnot(!anyNA(m), nrow(a) == nrow(b))
  dd <- abs(a$value[m] - b$value)
  add("b", "re_plain vs re", q, "information", nrow(b), NA_integer_, NA_real_, NA_real_, max(dd),
      "largest |plain re - re sa| per row, absolute, both Stata's", NA)
}

cmp <- do.call(rbind, rows)
w <- function(x, f) { con <- file(file.path(outdir, f), open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
judged <- cmp[cmp$kind %in% c("row", "fit"), ]
w(judged, "100b_compare_panel_predict.csv")
w(cmp[cmp$kind == "information", ], "100b_panel_predict_info.csv")

for (i in seq_len(nrow(cmp))) {
  x <- cmp[i, ]
  cat(sprintf("%-2s %-15s %-9s %-11s n %4s pass %4s  max diff %-10s %s%s%s\n", x$data, x$case, x$quantity, x$kind,
              format(x$n), format(x$n_pass), formatC(x$max_diff, format = "g", digits = 3),
              if (is.na(x$pass)) "" else if (x$pass) "PASS " else "FAIL ",
              if (x$kind == "information" && !is.na(x$stata)) sprintf("Stata %.12g; module %s; ", x$stata,
                                                                        if (is.na(x$module)) "-" else sprintf("%.12g", x$module)) else "",
              x$where))
}
fe_xb <- judged[judged$case == "fe" & judged$quantity == "xb", ]
cat(sprintf("\nFE intercept convention: the module's linear prediction with b0 = ybar - xbar'b (the average of the unit intercepts) %s Stata's xb with _cons on both panels\n",
            if (all(fe_xb$pass)) "matches" else "does NOT match"))
cat(sprintf("\n%d judged values (%d per-row quantities, %d fit values): %d pass, %d fail\n", nrow(judged),
            sum(judged$kind == "row"), sum(judged$kind == "fit"), sum(judged$pass), sum(!judged$pass)))
cat(if (all(judged$pass)) "RESULT: PASS\n" else "RESULT: FAIL\n")
validation_lib_check("Script 100b")
