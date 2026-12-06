# 68_simulate_panel.R
#
# The simulated data for the Panel Regression analysis (version 0.11;
# PANEL_SPEC.md, Section 4, "The validation data"; P1-D12). Run from the
# repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/68_simulate_panel.R
#
# Reads   data/sim_ols.omv (only to confirm it is unchanged)
# Writes  validation/data/sim_panel.{dta,csv}, sim_panel_unbal.{dta,csv},
#         sim_panel_edge.{dta,csv} (CSV with LF line endings), and
#         data/sim_panel.omv and data/sim_panel_unbal.omv (bundled with the
#         module); all in the folder named by RAIDERMETRICS_REF_DIR instead
#         when it is set (a rerun, which leaves the committed files untouched)
#
# A household savings panel, years 2019 to 2024. For household i and year t:
#   a_i ~ N(0, 3^2)                                    the household effect
#   income_k   = 50 + 2 a_i + 12 v_it                 time-varying, correlated
#   debt_ratio = min(max(0.3 + 0.1 u_it, 0), 1)       time-varying
#   educ_yrs   = 14 + round(0.3 a_i + 2 g_i)          time-invariant
#   region     Northeast, Midwest, South, West, each 1/4, time-invariant
#   employment Unemployed, Part-time, Full-time as s_it = 0.3 a_i + h_it is
#              below -1.2, below -0.2, or above: changes within households
#   e_it       AR(1) within households: e_i1 = 4 m_i1, e_it = 0.5 e_i,t-1 +
#              4 sqrt(0.75) m_it, so SD 4 in every year
#   savings_pct = 6 + 0.08 income_k - 5 debt_ratio + 0.3 educ_yrs
#              + 1.5 [Part-time] + 3 [Full-time] + (0, 0.5, -0.5, 1)[region]
#              + 0.3 (year - 2019) + a_i + e_it
#   hh_weight  ~ U(0.5, 3) per household, constant within it
# v, u, g, h, m standard normal. sim_panel: 150 households x 6 years. Then,
# from the same stream, sim_panel_unbal: 200 households, each row kept with
# probability 0.7 (households with no row left are dropped). Draw order
# within a panel: per household a, g, region, hh_weight; then per row, in
# household-year order, v, u, h, m; then (unbalanced) the keep uniforms.
# generate_panels(seed) does all of this.
#
# Seed rule (written before any draw; PANEL_SPEC.md, Section 4)
#   The first seed from 53261027 upward (at most 53261100) at which every
#   coefficient of the fixed-effects fit (income_k, debt_ratio, the two
#   employment levels) and of the random-effects fit (Swamy-Arora; those,
#   educ_yrs, the three region levels and the intercept) on both panels lies
#   within 2 SD of its design mean, and sim_panel_unbal has at least 2
#   singleton households and at least 20% of households with a gap. The
#   design means and SDs come from 300 redraws, generate_panels(53361027 + r).
#   The fits: pr_fe() and pr_re() of validation/panel_r_lib.R.
#
# The edge cases (sim_panel_edge.*, column `case`), from R seed 53461027, one
# stream, in this order (PANEL_SPEC.md, Section 4): dup, noninteger, step2,
# nopairs, singletons, oneunit, negsu, hneg, tinv, wvary, wzero, wneg,
# constunit, textunit, fewunits, missing, collinear, constcov, absentlevel.
# Each is a small panel by the same generator (30 households x 4 years unless
# said); `extra` is a covariate used by collinear (2 income_k - 1) and
# constcov (5); `household_txt` is the household id as text ("HH-001").

source("validation/r_validation_lib.R")
source("validation/panel_r_lib.R")
validation_lib_use("Script 68", c("haven", "jmvReadWrite", "zip"))

emp_levels <- c("Unemployed", "Part-time", "Full-time")
reg_levels <- c("Northeast", "Midwest", "South", "West")
years <- 2019:2024
R <- 300
sim_ols_omv_bytes <- readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size)

draw_panel <- function(n, yrs = years, keep = 1, sd_a = 3, unit_effect = TRUE) {
  TT <- length(yrs)
  a <- rnorm(n, sd = sd_a); g <- rnorm(n)
  region <- sample.int(4, n, replace = TRUE)
  w <- runif(n, 0.5, 3)
  d <- data.frame(household = rep(seq_len(n), each = TT), year = rep(yrs, n))
  N <- nrow(d); ai <- a[d$household]
  v <- rnorm(N); u <- rnorm(N); h <- rnorm(N); m <- rnorm(N)
  d$income_k <- 50 + 2 * ai + 12 * v
  d$debt_ratio <- pmin(pmax(0.3 + 0.1 * u, 0), 1)
  d$educ_yrs <- (14 + round(0.3 * a + 2 * g))[d$household]
  d$region <- region[d$household]
  s <- 0.3 * ai + h
  d$employment <- ifelse(s < -1.2, 1L, ifelse(s < -0.2, 2L, 3L))
  e <- numeric(N)
  for (r in seq_len(N)) e[r] <- if (d$year[r] == yrs[1]) 4 * m[r] else 0.5 * e[r - 1] + 4 * sqrt(0.75) * m[r]
  d$savings_pct <- 6 + 0.08 * d$income_k - 5 * d$debt_ratio + 0.3 * d$educ_yrs + 1.5 * (d$employment == 2) +
    3 * (d$employment == 3) + c(0, 0.5, -0.5, 1)[d$region] + 0.3 * (d$year - 2019) + (if (unit_effect) ai else 0) + e
  d$hh_weight <- w[d$household]
  if (keep < 1) d <- d[runif(N) < keep, ]
  rownames(d) <- NULL
  d[, c("household", "year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "employment", "region", "hh_weight")]
}
generate_panels <- function(seed) {
  set.seed(seed)
  list(b = draw_panel(150), u = draw_panel(200, keep = 0.7))
}

fac <- function(v, nm, k) { M <- sapply(2:k, function(l) as.numeric(v == l)); colnames(M) <- paste0(2:k, ".", nm); M }
design <- function(d) cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, educ_yrs = d$educ_yrs,
                            fac(d$employment, "employment", 3), fac(d$region, "region", 4), `_cons` = 1)
fit_both <- function(p) {
  out <- c()
  for (nm in c("b", "u")) {
    d <- p[[nm]]; X <- design(d)
    fe <- pr_fe(d$savings_pct, X[, c("income_k", "debt_ratio", "2.employment", "3.employment")], d$household)
    re <- pr_re(d$savings_pct, X, d$household)
    out <- c(out, setNames(fe$b[c("income_k", "debt_ratio", "2.employment", "3.employment")], paste0(nm, ":fe:", c("income_k", "debt_ratio", "2.employment", "3.employment"))),
             setNames(re$b[colnames(X)], paste0(nm, ":re:", colnames(X))))
  }
  out
}

# Every earlier block (TOBIT_SPEC.md and COUNT_SPEC.md seed tables, script 56's list) and P0's
forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527), c(23261027, 23261100), c(24261028, 24261327),
                   c(25261028, 25261527), c(26261028, 26261527), c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100),
                   c(30261028, 30261327), c(31261027, 31261100), c(32261028, 32261327), c(33261028, 33261527), c(33761028, 33761527),
                   c(33861028, 33861527), c(34261028, 34261527), c(36261027, 36261099), c(37261027, 37261100), c(38261028, 38261327),
                   c(38761028, 38781027), c(39261028, 39261527), c(39761028, 39761527), c(39861028, 39861527), c(40261028, 40261527),
                   c(40761028, 40761527), c(40861028, 40861527), c(41261027, 41261099), c(42261027, 42261100), c(43261028, 43261327),
                   c(43761028, 43781027), c(44261028, 44261527), c(44761028, 44761527), c(44861028, 44861527), c(45261028, 45261527),
                   c(46261028, 46261527), c(46761028, 46761527), c(46861028, 46861527), c(46961028, 46961527), c(47261027, 47261027),
                   c(47361028, 47364527), c(47461028, 47461527), c(47561028, 47562027), c(48261027, 48261099), c(48361028, 48370527),
                   c(49261027, 49261100), c(49361028, 49361327), c(49761028, 49781027), c(50261028, 50261527), c(50361028, 50461527),
                   c(50761028, 50761527), c(50961027, 50961027), c(51061028, 51073027), c(51261027, 51261027), c(51361028, 51373027),
                   c(51461028, 51661527), c(51761027, 51761100), c(51861028, 51861327), c(52061027, 52061027), c(52161028, 52361527),
                   c(52461028, 52465027), c(52561027, 52561029), c(52661027, 52661029), c(52761027, 53061026),
                   c(53061027, 53061027), c(53161028, 53165527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

redraws <- t(vapply(seq_len(R), function(r) { check_seed(53361027 + r); fit_both(generate_panels(53361027 + r)) }, numeric(length(fit_both(generate_panels(53361028))))))
design_mean <- colMeans(redraws); design_sd <- apply(redraws, 2, sd)
seed <- 53261027
repeat {
  check_seed(seed)
  p <- generate_panels(seed)
  th <- fit_both(p)
  z <- (th - design_mean) / design_sd
  su <- pr_summary(p$u$household, p$u$year)
  if (all(abs(z) <= 2) && su[["singletons"]] >= 2 && su[["gaps"]] >= 0.2 * su[["units"]]) break
  cat(sprintf("seed %d rejected: largest |z| %.2f (%s); singletons %d, units with a gap %d of %d\n", seed, max(abs(z)),
              names(z)[which.max(abs(z))], su[["singletons"]], su[["gaps"]], su[["units"]]))
  seed <- seed + 1
  stopifnot(seed <= 53261100)
}
cat(sprintf("\n==== seed %d\n", seed))
for (j in seq_along(z)) cat(sprintf("  %-26s estimate %10.5f  design mean %10.5f  SD %.5f  z %6.2f\n", names(z)[j], th[j], design_mean[j], design_sd[j], z[j]))
for (nm in c("b", "u")) { cat("panel", nm, ":\n"); print(pr_summary(p[[nm]]$household, p[[nm]]$year)) }

# The edge cases ----------------------------------------------------------------
set.seed(53461027)
edge <- list()
small <- function(n = 30, yrs = 2019:2022, ...) draw_panel(n, yrs, ...)
d <- small(); d <- rbind(d[1, ], d); d$savings_pct[1] <- d$savings_pct[1] + 0.1; edge$dup <- d
d <- small(); d$year[6] <- 2020.5; edge$noninteger <- d
edge$step2 <- small(yrs = c(2019, 2021, 2023, 2025))
d <- small(yrs = 2019:2024); keep <- d$year == 2019 | d$year == 2021 + (d$household %% 3); edge$nopairs <- d[keep, ]
d <- small(yrs = 2019:2024); d <- d[d$year == 2019 + (d$household %% 6), ]; edge$singletons <- d
edge$oneunit <- small(n = 1, yrs = 2019:2024)
d <- small(unit_effect = FALSE)
X <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, `_cons` = 1)
r <- d$savings_pct - drop(X %*% pr_ols(d$savings_pct, X)$b)
d$savings_pct <- d$savings_pct - ave(r, d$household)
edge$negsu <- d
hidx <- NA
for (j in 1:500) {
  d <- small(n = 20, yrs = 2019:2021, sd_a = 0.5)
  X <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio)
  fe <- pr_fe(d$savings_pct, X, d$household); re <- pr_re(d$savings_pct, cbind(X, `_cons` = 1), d$household)
  if (pr_hausman(fe$b, fe$V$model, re$b, re$V$model, variant = "plain")[["chi2"]] < 0) { hidx <- j; edge$hneg <- d; break }
}
stopifnot(!is.na(hidx))
edge$tinv <- small()
d <- small(); for (hh in 1:3) d$hh_weight[d$household == hh & d$year == 2020] <- d$hh_weight[d$household == hh & d$year == 2020] + 0.25; edge$wvary <- d
d <- small(); d$hh_weight[d$household == 2] <- 0; edge$wzero <- d
d <- small(); d$hh_weight[d$household == 2] <- -1; edge$wneg <- d
d <- small(); r1 <- d$household == 1; for (v in c("income_k", "debt_ratio", "employment")) d[[v]][r1] <- d[[v]][r1][1]; edge$constunit <- d
edge$textunit <- small()
edge$fewunits <- small(n = 12, yrs = 2019:2024)
d <- small(); d$savings_pct[3] <- NA; d$income_k[7] <- NA; d$year[11] <- NA; d$household[15] <- NA; edge$missing <- d
edge$collinear <- small(); edge$constcov <- small()
d <- small(); d$employment[d$employment == 1] <- 2L; edge$absentlevel <- d
for (nm in names(edge)) edge[[nm]]$case <- nm
edge$collinear$extra <- 2 * edge$collinear$income_k - 1
edge$constcov$extra <- 5
ed <- do.call(rbind, lapply(edge, function(x) { if (is.null(x$extra)) x$extra <- NA_real_; x }))
rownames(ed) <- NULL
ed$household_txt <- ifelse(is.na(ed$household), NA, sprintf("HH-%03d", ed$household))
ed <- ed[, c("case", "household", "household_txt", "year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "employment", "region", "hh_weight", "extra")]
cat(sprintf("edge cases: %d, %d rows; hneg candidate %d\n", length(edge), nrow(ed), hidx))
print(table(ed$case)[names(edge)])

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ddir <- if (nzchar(refdir)) refdir else "validation/data"
odir <- if (nzchar(refdir)) refdir else "data"
dir.create(ddir, showWarnings = FALSE, recursive = TRUE); dir.create(odir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
lab <- c(household = "Household", year = "Survey year", savings_pct = "Savings rate, percent of income (simulated)",
         income_k = "Household income, thousands of dollars (simulated)", debt_ratio = "Debt-to-income ratio (simulated)",
         educ_yrs = "Years of education of the household head (simulated)", employment = "Employment status of the household head",
         region = "Census region", hh_weight = "Longitudinal survey weight, constant within household")
num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
to_dta <- function(d) {
  o <- data.frame(household = haven::labelled(d$household, label = lab[["household"]]), year = haven::labelled(d$year, label = lab[["year"]]))
  for (v in c("savings_pct", "income_k", "debt_ratio", "educ_yrs")) o[[v]] <- haven::labelled(d[[v]], label = lab[[v]])
  o$employment <- haven::labelled(d$employment, labels = setNames(1:3, emp_levels), label = lab[["employment"]])
  o$region <- haven::labelled(d$region, labels = setNames(1:4, reg_levels), label = lab[["region"]])
  o$hh_weight <- haven::labelled(d$hh_weight, label = lab[["hh_weight"]])
  o
}
to_csv <- function(d) data.frame(household = d$household, year = num(d$year), savings_pct = num(d$savings_pct), income_k = num(d$income_k),
                                 debt_ratio = num(d$debt_ratio), educ_yrs = num(d$educ_yrs), employment = emp_levels[d$employment],
                                 region = reg_levels[d$region], hh_weight = num(d$hh_weight))
to_omv <- function(d) {
  o <- data.frame(household = factor(d$household), year = d$year, savings_pct = d$savings_pct, income_k = d$income_k, debt_ratio = d$debt_ratio,
                  educ_yrs = d$educ_yrs, employment = factor(emp_levels[d$employment], levels = emp_levels),
                  region = factor(reg_levels[d$region], levels = reg_levels), hh_weight = d$hh_weight)
  for (v in names(o)) attr(o[[v]], "jmv-desc") <- lab[[v]]
  attr(o$household, "measureType") <- "Nominal"; attr(o$household, "dataType") <- "Integer"
  for (v in c("year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "hh_weight")) attr(o[[v]], "measureType") <- "Continuous"
  o
}
for (nm in c("b", "u")) {
  f <- c(b = "sim_panel", u = "sim_panel_unbal")[[nm]]
  haven::write_dta(to_dta(p[[nm]]), file.path(ddir, paste0(f, ".dta")))
  write_csv_lf(to_csv(p[[nm]]), file.path(ddir, paste0(f, ".csv")))
  jmvReadWrite::write_omv(to_omv(p[[nm]]), file.path(odir, paste0(f, ".omv")), frcWrt = TRUE)
}
ed_dta <- cbind(data.frame(case = ed$case), to_dta(ed))
ed_dta$household_txt <- ed$household_txt; ed_dta$extra <- ed$extra
ed_dta <- ed_dta[, c("case", "household", "household_txt", "year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "employment", "region", "hh_weight", "extra")]
haven::write_dta(ed_dta, file.path(ddir, "sim_panel_edge.dta"))
ed_csv <- cbind(data.frame(case = ed$case), to_csv(ed)); ed_csv$household_txt <- ifelse(is.na(ed$household_txt), "", ed$household_txt); ed_csv$extra <- num(ed$extra)
ed_csv$household <- ifelse(is.na(ed$household), "", ed$household)
write_csv_lf(ed_csv[, names(ed_dta)], file.path(ddir, "sim_panel_edge.csv"))

# Read every file back and confirm it holds exactly these values ---------------
same <- function(a, b) identical(is.na(a), is.na(b)) && identical(as.numeric(a[!is.na(a)]), as.numeric(b[!is.na(b)]))
cols <- c("household", "year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "hh_weight")
checks <- c()
for (nm in c("b", "u")) {
  f <- c(b = "sim_panel", u = "sim_panel_unbal")[[nm]]; d <- p[[nm]]
  bd <- haven::read_dta(file.path(ddir, paste0(f, ".dta"))); bc <- read.csv(file.path(ddir, paste0(f, ".csv")))
  bo <- jmvReadWrite::read_omv(file.path(odir, paste0(f, ".omv")), getSyn = FALSE)
  bo_num <- bo; bo_num$household <- as.integer(as.character(bo$household))
  for (v in cols) checks[paste(f, v, c("dta", "csv", "omv"), sep = ":")] <- c(same(bd[[v]], d[[v]]), same(bc[[v]], d[[v]]), same(bo_num[[v]], d[[v]]))
  checks[paste0(f, ":factors:dta")] <- identical(as.integer(bd$employment), d$employment) && identical(as.integer(bd$region), d$region)
  checks[paste0(f, ":factors:csv")] <- identical(bc$employment, emp_levels[d$employment]) && identical(bc$region, reg_levels[d$region])
  checks[paste0(f, ":factors:omv")] <- identical(as.character(bo$employment), emp_levels[d$employment]) && identical(levels(bo$employment), emp_levels) &&
    identical(as.character(bo$region), reg_levels[d$region]) && identical(levels(bo$region), reg_levels)
  checks[paste0(f, ":omv:names")] <- identical(names(bo), c("household", "year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "employment", "region", "hh_weight"))
  checks[paste0(f, ":omv:measures")] <- identical(attr(bo$household, "measureType"), "Nominal") && identical(attr(bo$household, "dataType"), "Integer") &&
    all(vapply(c("year", "savings_pct", "income_k", "debt_ratio", "educ_yrs", "hh_weight"), function(v) identical(attr(bo[[v]], "measureType"), "Continuous"), TRUE))
  checks[paste0(f, ":csv_lf_only")] <- !any(readBin(file.path(ddir, paste0(f, ".csv")), "raw", 1e8) == as.raw(13))
}
be <- haven::read_dta(file.path(ddir, "sim_panel_edge.dta")); bce <- read.csv(file.path(ddir, "sim_panel_edge.csv"), stringsAsFactors = FALSE)
for (v in c(cols, "extra")) checks[paste0("edge:", v, c(":dta", ":csv"))] <- c(same(be[[v]], ed[[v]]), same(bce[[v]], ed[[v]]))
checks["edge:case"] <- identical(as.character(be$case), ed$case) && identical(bce$case, ed$case)
checks["edge:household_txt"] <- identical(ifelse(be$household_txt == "", NA, be$household_txt), ed$household_txt)
checks["sim_ols_omv_unchanged"] <- identical(readBin("data/sim_ols.omv", "raw", file.info("data/sim_ols.omv")$size), sim_ols_omv_bytes)
cat("\nread-back checks:", sum(checks), "of", length(checks), "pass\n")
if (!all(checks)) { print(checks[!checks]); stop("A file does not read back exactly.") }
cat("Wrote", file.path(ddir, "sim_panel{,_unbal,_edge}.{dta,csv}"), file.path(odir, "sim_panel{,_unbal}.omv"), "\n")
validation_lib_check("Script 68")
