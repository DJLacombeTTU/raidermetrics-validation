# v12_r_panel.R
#
# Exploratory, for phase V1 of version 1.2.0: the R check of
# v12_stata_panel.do (DIAGNOSTICS_SPEC.md Section 10, Q-PN1 to Q-PN3).
#   Q-PN1 Wooldridge's test by Section 4.4's two regressions, by hand (OLS
#         without an intercept on the first differences, then the residual on
#         its lag, the cluster-robust variance by unit with Stata's
#         G/(G-1)(N-1)/(N-k)), against xtserial; and plm::pwfdtest(h0 = "fe")
#   Q-PN2 the margins at income_k = 20, 40, 60 after fe, re, be and pooled,
#         as averages of the linear prediction with _cons (Stata's b)
#   Q-PN3 eyex, dyex, eydx of income_k from the same prediction
# Nothing it writes is a reference file; it writes only to V12_OUT.
# Run from the repository root after v12_stata_panel.do, with V12_OUT set.
# Reads   <V12_OUT>/v12_stata_panel.dta, v12_panel_biennial.csv;
#         validation/data/sim_panel.csv, sim_panel_unbal.csv
# Writes  <V12_OUT>/v12_r_panel.csv  (section, case, quantity, stata, r, reldiff)

source("validation/r_validation_lib.R")
validation_lib_use("v12_r_panel.R", c("haven", "plm"))
out <- Sys.getenv("V12_OUT")
if (!nzchar(out)) stop("V12_OUT is not set")
st <- as.data.frame(haven::read_dta(file.path(out, "v12_stata_panel.dta")))
sv <- function(case, q) { v <- st$value[st$case == case & st$quantity == q]; if (length(v) != 1) NA_real_ else v }
res <- list()
cmp <- function(sec, case, q, stata, r) {
  rel <- abs(stata - r) / max(abs(stata), 1e-300)
  res[[length(res) + 1]] <<- data.frame(section = sec, case = case, quantity = q, stata = stata, r = r, reldiff = rel)
}

# Section 4.4 by hand; d sorted by unit and time, step the time step
wooldridge <- function(d, y, xs, step = 1) {
  d <- d[order(d$household, d$year), ]
  prev <- match(paste(d$household, d$year - step), paste(d$household, d$year))
  ok <- !is.na(prev)
  D <- as.matrix(d[ok, c(y, xs)] - d[prev[ok], c(y, xs)])
  f <- lm.fit(D[, -1, drop = FALSE], D[, 1])
  e <- rep(NA_real_, nrow(d)); e[ok] <- f$residuals
  prev2 <- prev
  ok2 <- ok & !is.na(prev) & !is.na(e[ifelse(is.na(prev), 1, prev)]) & !is.na(e)
  ok2[is.na(ok2)] <- FALSE
  ee <- e[ok2]; el <- e[prev[ok2]]; g <- d$household[ok2]
  rho <- sum(ee * el) / sum(el^2)
  u <- ee - rho * el
  N <- length(ee); G <- length(unique(g)); k <- 1
  s <- tapply(el * u, g, sum)
  V <- G / (G - 1) * (N - 1) / (N - k) * sum(s^2) / sum(el^2)^2
  c(F = (rho + 0.5)^2 / V, rho = rho, se = sqrt(V), N = N, G = G, df_r = G - 1)
}
bal <- read.csv("validation/data/sim_panel.csv")
unb <- read.csv("validation/data/sim_panel_unbal.csv")
bie <- read.csv(file.path(out, "v12_panel_biennial.csv"))
bal$incdebt <- bal$income_k * bal$debt_ratio
for (yr in 2020:2024) bal[[paste0("yd", yr - 2018)]] <- as.numeric(bal$year == yr)
cases <- list(
  list("balanced", bal, c("income_k", "debt_ratio"), 1),
  list("product", bal, c("income_k", "debt_ratio", "incdebt"), 1),
  list("timedummies", bal, c("income_k", "debt_ratio", paste0("yd", 2:6)), 1),
  list("unbalanced", unb, c("income_k", "debt_ratio"), 1),
  list("biennial", bie, c("income_k", "debt_ratio"), 2))
for (cs in cases) {
  w <- wooldridge(cs[[2]], "savings_pct", cs[[3]], cs[[4]])
  cmp("ser", cs[[1]], "F", sv(cs[[1]], "F"), w[["F"]])
  cmp("ser", cs[[1]], "corr", sv(cs[[1]], "corr"), w[["rho"]])
  cmp("ser", cs[[1]], "df_r", sv(cs[[1]], "df_r"), w[["df_r"]])
  cmp("ser", cs[[1]], "hand_N", sv(cs[[1]], "hand_N"), w[["N"]])
}
fdm <- plm::plm(savings_pct ~ income_k + debt_ratio, data = plm::pdata.frame(bal, index = c("household", "year")), model = "fd")
pw <- plm::pwfdtest(fdm, h0 = "fe")
cmp("ser", "balanced", "F_pwfdtest", sv("balanced", "F"), unname(pw$statistic))

# ---- Q-PN2, Q-PN3 -----------------------------------------------------------
for (case in c("fe", "re", "be", "pooled")) {
  b1 <- sv(case, "b_1"); b2 <- sv(case, "b_2"); b0 <- sv(case, "b_3")
  for (j in 1:3) cmp("mp", case, paste0("pm_", j), sv(case, paste0("pm_", j)), mean(b0 + b1 * c(20, 40, 60)[j] + b2 * bal$debt_ratio))
  yh <- b0 + b1 * bal$income_k + b2 * bal$debt_ratio
  cmp("el", case, "dyex", sv(case, "dyex"), mean(b1 * bal$income_k))
  if (all(yh > 0)) {
    cmp("el", case, "eyex", sv(case, "eyex"), mean(b1 * bal$income_k / yh))
    cmp("el", case, "eydx", sv(case, "eydx"), mean(b1 / yh))
  } else {
    cat(case, ": ", sum(yh <= 0), " predictions at or below 0 (Stata's eyex and eydx stop with r(459))\n", sep = "")
  }
}
tab <- do.call(rbind, res)
write.csv(tab, file.path(out, "v12_r_panel.csv"), row.names = FALSE)
print(tab, row.names = FALSE, digits = 12)
validation_lib_check("v12_r_panel.R")
