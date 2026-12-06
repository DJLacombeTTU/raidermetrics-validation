# 69b_r_panel_edge.R
#
# The R references for the edge cases of the Panel Regression analysis
# (PANEL_SPEC.md, Section 4, "The edge cases"): every fit script 69 judges,
# by validation/panel_r_lib.R, and the codes the module must give for each
# case by the rules of PANEL_SPEC.md, Section 3, "Rejections and Notices".
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/69b_r_panel_edge.R
#
# Reads   validation/data/sim_panel_edge.dta (script 68), or the one in the
#         folder named by RAIDERMETRICS_REF_DIR when it is set
# Writes  <refdir>/r_panel_edge.rds; <outdir>/69b_r_panel_edge.csv (LF line
#         endings): the codes by case. <refdir> and <outdir> as script 71's
#
# The rds: list(fits = list(<case>:<fit> = list(b, V, stats)), codes =
# data.frame(case, estimator, codes, note), versions). The fits and their
# covariates are script 69's; names as Stata's (the base level of a factor
# the first level present, as Stata's i. and the module's treatment
# contrasts). The module's sample rule: listwise over the outcome, the
# covariates, the unit and the time, and rows with zero weights dropped.

source("validation/r_validation_lib.R")
source("validation/panel_r_lib.R")
validation_lib_use("Script 69b", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_panel_edge.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)

raw <- haven::read_dta(file.path(datadir, "sim_panel_edge.dta"))
E <- data.frame(case = as.character(raw$case), household = as.numeric(raw$household), household_txt = as.character(raw$household_txt),
                year = as.numeric(raw$year), y = as.numeric(raw$savings_pct), income_k = as.numeric(raw$income_k),
                debt_ratio = as.numeric(raw$debt_ratio), educ_yrs = as.numeric(raw$educ_yrs), employment = as.integer(raw$employment),
                region = as.integer(raw$region), w = as.numeric(raw$hh_weight), extra = as.numeric(raw$extra))
fac <- function(v, nm) { levs <- sort(unique(v)); if (length(levs) < 2) return(NULL)
  M <- sapply(levs[-1], function(l) as.numeric(v == l)); if (is.null(dim(M))) M <- matrix(M, ncol = 1); colnames(M) <- paste0(levs[-1], ".", nm); M }
get_case <- function(cs, cols = c("y", "income_k", "debt_ratio", "employment", "household", "year")) {
  d <- E[E$case == cs, ]
  d <- d[stats::complete.cases(d[, cols]), ]
  d[order(d$household, d$year), ]
}
XT <- function(d) cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, fac(d$employment, "employment"))
XA <- function(d) cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, educ_yrs = d$educ_yrs, fac(d$employment, "employment"),
                        fac(d$region, "region"), `_cons` = 1)
fits <- list()
keep_fit <- function(key, f, Vt, stats) fits[[key]] <<- list(b = f$b, V = Vt, stats = stats, omitted = f$omitted)
fe_stats <- function(f) c(N = f$N, N_g = f$n, sigma_u = f$sigma_u, sigma_e = f$sigma_e, rho = f$rho, r2_w = f$r2_w)
re_stats <- function(f) c(N = f$N, N_g = f$n, sigma_u = f$sigma_u, sigma_e = f$sigma_e, rho = f$rho)

d <- get_case("dup"); f <- pr_fe(d$y, XT(d), d$household); keep_fit("dup:fe", f, f$V$model, fe_stats(f))
d <- get_case("step2")
per <- pr_period(d$household, d$year)
XF <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, emp2 = as.numeric(d$employment == 2), emp3 = as.numeric(d$employment == 3))
fd <- pr_fd_data(d$y, XF, d$household, d$year, per, colnames(XF)); f <- pr_pool(fd$y, fd$X, fd$id)
keep_fit("step2:fd_d2", f, f$V$model, c(N = f$N, period = per))
f <- pr_fe(d$y, XT(d), d$household); keep_fit("step2:fe", f, f$V$model, fe_stats(f))
d <- get_case("negsu")
X <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, `_cons` = 1)
f <- pr_re(d$y, X, d$household); keep_fit("negsu:re", f, f$V$model, c(re_stats(f), su2_raw = f$su2_raw))
po <- pr_pool(d$y, X, d$household); keep_fit("negsu:pool", po, po$V$model, c(N = po$N))
bp <- pr_bp(po$e, d$household, f$sigma_u); fits[["negsu:xttest0"]] <- list(stats = c(lm = bp[["lm"]], lm_p = bp[["p"]], lm_formula = bp[["lm_formula"]]))
d <- get_case("hneg")
X <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio)
fe <- pr_fe(d$y, X, d$household); re <- pr_re(d$y, cbind(X, `_cons` = 1), d$household)
keep_fit("hneg:fe", fe, fe$V$model, fe_stats(fe)); keep_fit("hneg:re", re, re$V$model, re_stats(re))
for (v in c("plain", "sigmamore", "sigmaless")) {
  h <- pr_hausman(fe$b, fe$V$model, re$b, re$V$model, fe$sigma_e, re$rmse, v)
  fits[[paste0("hneg:haus_", v)]] <- list(stats = c(chi2 = h[["chi2"]], df = h[["df"]], p = h[["p"]]))
}
d <- get_case("wzero"); d <- d[d$w > 0, ]; f <- pr_fe(d$y, XT(d), d$household, d$w)
keep_fit("wzero:fe", f, f$V$cluster, c(N = f$N, N_g = f$n, N_clust = f$G, sigma_u = f$sigma_u, sigma_e = f$sigma_e, r2_w = f$r2_w))
d <- get_case("constunit"); f <- pr_fe(d$y, XT(d), d$household); keep_fit("constunit:fe", f, f$V$model, fe_stats(f))
f <- pr_re(d$y, XA(d), d$household); keep_fit("constunit:re", f, f$V$model, re_stats(f))
d <- get_case("textunit"); ids <- match(d$household_txt, sort(unique(d$household_txt)))
f <- pr_fe(d$y, XT(d), ids); keep_fit("textunit:fe", f, f$V$model, fe_stats(f))
d <- get_case("fewunits"); f <- pr_fe(d$y, XT(d), d$household)
keep_fit("fewunits:fe", f, f$V$cluster, c(fe_stats(f), N_clust = f$G))
d <- get_case("missing", c("y", "income_k", "debt_ratio", "educ_yrs", "employment", "region", "household", "year"))
f <- pr_fe(d$y, XT(d), d$household); keep_fit("missing:fe", f, f$V$model, fe_stats(f))
f <- pr_re(d$y, XA(d), d$household); keep_fit("missing:re", f, f$V$model, re_stats(f))
for (cs in c("collinear", "constcov")) {
  d <- get_case(cs)
  f <- pr_fe(d$y, cbind(XT(d), extra = d$extra), d$household); keep_fit(paste0(cs, ":fe"), f, f$V$model, fe_stats(f))
  po <- pr_pool(d$y, cbind(XA(d), extra = d$extra), d$household); keep_fit(paste0(cs, ":pool"), po, po$V$model, c(N = po$N))
}
d <- get_case("absentlevel"); f <- pr_fe(d$y, XT(d), d$household); keep_fit("absentlevel:fe", f, f$V$model, fe_stats(f))
f <- pr_re(d$y, XA(d), d$household); keep_fit("absentlevel:re", f, f$V$model, re_stats(f))

# The codes the module must give (PANEL_SPEC.md, Section 3, "Rejections and Notices")
codes <- data.frame(
  case = c("dup", "noninteger", "step2", "nopairs", "singletons", "singletons", "oneunit", "negsu", "hneg", "tinv", "tinv", "wvary",
           "wzero", "wneg", "constunit", "textunit", "fewunits", "missing", "collinear", "constcov", "constcov", "absentlevel"),
  estimator = c("any", "any", "fd", "fd", "fe", "re", "any", "re", "fe, re", "fe", "re (Mundlak)", "fe, pooled, fd", "fe", "fe", "fe, re", "fe",
                "fe (cluster-robust)", "fe, re", "fe, pooled", "fe", "pooled", "fe, re"),
  codes = c("duplicate_unit_time", "time_not_integer", "", "fd_no_pairs", "fe_no_df", "re_no_within_df", "too_few_units", "sigma_u_zero",
            "", "time_invariant_omitted, no_time_varying", "mundlak_none", "weights_vary_within_unit", "zero_weights_dropped",
            "negative_weights_dropped", "", "", "few_clusters", "rows_dropped", "collinear_omitted", "time_invariant_omitted", "collinear_omitted", ""),
  note = c("1 unit, the first unit 1 at 2019", "2020.5 in row 6", "the note: Time step: 2", "", "", "no within-unit degrees of freedom",
           "1 unit", "", "the classic test with sigmamore is positive", "", "", "3 units, the first unit 1", "unit 2's 4 rows",
           "unit 2's 4 rows", "", "the same fit as the numeric id", "12 units", "4 rows", "extra", "extra", "extra",
           "employment's base level is the first present (Part-time)"))
codes$period <- vapply(codes$case, function(cs) { d <- E[E$case == cs & !is.na(E$household) & !is.na(E$year), ]; pr_period(d$household, d$year) }, 0)
out <- list(fits = fits, codes = codes, versions = c(R = as.character(getRversion())))
saveRDS(out, target)
con <- file(file.path(outdir, "69b_r_panel_edge.csv"), open = "wb"); utils::write.csv(codes, con, row.names = FALSE); close(con)
cat(sprintf("edge references: %d fits; %d code rows\n", length(fits), nrow(codes)))
print(codes, row.names = FALSE)
validation_lib_check("Script 69b")
