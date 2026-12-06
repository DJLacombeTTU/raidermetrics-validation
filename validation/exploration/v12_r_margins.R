# v12_r_margins.R
#
# Exploratory, for phase V1 of version 1.2.0: the R check of
# v12_stata_margins.do (DIAGNOSTICS_SPEC.md Section 10, Q-E1 to Q-E3, Q-P1),
# from Stata's own coefficients:
#   Q-E1  eyex, eydx and dyex after regress (predictions above and at or
#         below 0, the average and at the means) by Section 6.1's formulas
#   Q-E2  the margins grid (average, at the means, lines by a factor), the
#         effect grid and eyex after logit with c.x1#c.x2, by Sections 5.2,
#         5.3 and 6.1 (1.1.0's atmeans convention: x2 at its mean, the
#         product x1 * mean(x2), the factor indicators at their shares); the
#         ordered logit's outcome probabilities on a grid; the Tobit
#         statistics ystar(0,15), e(0,15), pr(0,15) on a grid
#   Q-E3  the Poisson and NB2 average predicted Pr(y = k) and Pr(y >= 4)
#   Q-P1  the deviance and Pearson statistics on a non-integer outcome
# Nothing it writes is a reference file; it writes only to V12_OUT.
# Run from the repository root after v12_stata_margins.do, with V12_OUT set.
# Reads   <V12_OUT>/v12_stata_margins.dta; validation/data/sim_ols_pw.csv,
#         sim_terms_binary.csv, sim_ordinal.csv, sim_tobit.csv, sim_count.csv,
#         sim_terms_count.csv
# Writes  <V12_OUT>/v12_r_margins.csv  (case, quantity, stata, r, reldiff)

source("validation/r_validation_lib.R")
validation_lib_use("v12_r_margins.R", c("haven"))
out <- Sys.getenv("V12_OUT")
if (!nzchar(out)) stop("V12_OUT is not set")
st <- as.data.frame(haven::read_dta(file.path(out, "v12_stata_margins.dta")))
sv <- function(case, q) { v <- st$value[st$case == case & st$quantity == q]; if (length(v) != 1) NA_real_ else v }
sb <- function(case, name) { v <- st$value[st$case == case & st$strvalue == name & grepl("^b_", st$quantity)]; stopifnot(length(v) == 1); v }
res <- list()
cmp <- function(case, q, r) {
  s <- sv(case, q)
  rel <- abs(s - r) / max(abs(s), 1e-300)
  res[[length(res) + 1]] <<- data.frame(case = case, quantity = q, stata = s, r = r, reldiff = rel)
}
lev_inc <- c("Low income", "Middle income", "High income")

# ---- Q-E1 -------------------------------------------------------------------
d <- read.csv("validation/data/sim_ols_pw.csv")
f1 <- factor(d$f1, levels = lev_inc)
for (case in c("ols", "olsneg")) {
  b <- function(n) sb(case, n)
  yh <- b("_cons") + b("x1") * d$x1 + b("x2") * d$x2 + b("2.f1") * (f1 == lev_inc[2]) + b("3.f1") * (f1 == lev_inc[3])
  cmp(paste0(case, "_eyex_x1"), "est_1", mean(b("x1") * d$x1 / yh))
  cmp(paste0(case, "_eydx_x1"), "est_1", mean(b("x1") / yh))
  cmp(paste0(case, "_dyex_x1"), "est_1", mean(b("x1") * d$x1))
  ybar <- b("_cons") + b("x1") * mean(d$x1) + b("x2") * mean(d$x2) + b("2.f1") * mean(f1 == lev_inc[2]) + b("3.f1") * mean(f1 == lev_inc[3])
  cmp(paste0(case, "_eyex_x1_atmeans"), "est_1", b("x1") * mean(d$x1) / ybar)
}

# ---- Q-E2: logit with c.x1#c.x2 ----------------------------------------------
t <- read.csv("validation/data/sim_terms_binary.csv")
tf <- factor(t$f1, levels = c("Low", "Mid", "High"))
lb <- function(n) sb("logit", paste0("ybin:", n))
eta <- function(x1, x2, i2, i3) lb("_cons") + lb("x1") * x1 + lb("x2") * x2 + lb("c.x1#c.x2") * x1 * x2 + lb("2.f1") * i2 + lb("3.f1") * i3
i2 <- as.numeric(tf == "Mid"); i3 <- as.numeric(tf == "High")
g <- -2:2
for (j in seq_along(g)) {
  cmp("logit_grid", paste0("est_", j), mean(plogis(eta(g[j], t$x2, i2, i3))))
  cmp("logit_grid_atmeans", paste0("est_", j), plogis(eta(g[j], mean(t$x2), mean(i2), mean(i3))))
  e <- eta(t$x1, g[j], i2, i3)
  cmp("logit_dydx_grid", paste0("est_", j), mean(dlogis(e) * (lb("x1") + lb("c.x1#c.x2") * g[j])))
}
k <- 0
for (j in seq_along(g)) for (l in 1:3) {     # Stata's order: x1 slowest, f1 fastest
  k <- k + 1
  cmp("logit_grid_f1", paste0("est_", k), mean(plogis(eta(g[j], t$x2, rep(l == 2, nrow(t)), rep(l == 3, nrow(t))))))
}
e <- eta(t$x1, t$x2, i2, i3)
cmp("logit_eyex", "est_1", mean(dlogis(e) * (lb("x1") + lb("c.x1#c.x2") * t$x2) * t$x1 / plogis(e)))

# ---- Q-E2: ordered logit and Tobit --------------------------------------------
o <- read.csv("validation/data/sim_ordinal.csv")
of <- factor(o$f1, levels = lev_inc)
ob <- function(n) sb("ologit", n)
for (j in 1:3) {
  x <- c(-1, 0, 1)[j]
  et <- ob("y_ord:x1") * x + ob("y_ord:x2") * o$x2 + ob("y_ord:2.f1") * (of == lev_inc[2]) + ob("y_ord:3.f1") * (of == lev_inc[3])
  cmp("ologit_grid_o1", paste0("est_", j), mean(plogis(ob("/cut1") - et)))
  cmp("ologit_grid_o5", paste0("est_", j), mean(1 - plogis(ob("/cut4") - et)))
}
tb <- read.csv("validation/data/sim_tobit.csv")
tf1 <- factor(tb$f1, levels = lev_inc)
tbb <- function(n) sb("tobit", n)
s <- sqrt(tbb("/var(e.contrib_pct)"))
for (j in 1:3) {
  x <- c(-1, 0, 1)[j]
  mu <- tbb("contrib_pct:_cons") + tbb("contrib_pct:x1") * x + tbb("contrib_pct:x2") * tb$x2 +
    tbb("contrib_pct:2.f1") * (tf1 == lev_inc[2]) + tbb("contrib_pct:3.f1") * (tf1 == lev_inc[3])
  za <- (0 - mu) / s; zb <- (15 - mu) / s
  pr <- pnorm(zb) - pnorm(za)
  e_ab <- mu + s * (dnorm(za) - dnorm(zb)) / pr
  ystar <- 0 * pnorm(za) + 15 * (1 - pnorm(zb)) + pr * e_ab
  cmp("tobit_grid_ystar", paste0("est_", j), mean(ystar))
  cmp("tobit_grid_e", paste0("est_", j), mean(e_ab))
  cmp("tobit_grid_pr", paste0("est_", j), mean(pr))
}

# ---- Q-E3 ----------------------------------------------------------------------
cn <- read.csv("validation/data/sim_count.csv")
cf <- factor(cn$f1, levels = lev_inc)
mu_c <- function(case) exp(sb(case, "late_payments:_cons") + sb(case, "late_payments:x1") * cn$x1 + sb(case, "late_payments:x2") * cn$x2 +
  sb(case, "late_payments:2.f1") * (cf == lev_inc[2]) + sb(case, "late_payments:3.f1") * (cf == lev_inc[3]) + log(cn$months_observed))
mp <- mu_c("poisson")
for (k in 0:3) cmp("poisson", paste0("pr_", k), mean(dpois(k, mp)))
cmp("poisson", "pr_ge4", mean(ppois(3, mp, lower.tail = FALSE)))
mn <- mu_c("nbreg"); a <- exp(sb("nbreg", "/lnalpha"))
pn4 <- pnbinom(3, size = 1 / a, mu = mn, lower.tail = FALSE)
cmp("nbreg", "pr_ge4", mean(pn4))
cmp("nbreg", "pr_ge4_w", sum(cn$w * pn4) / sum(cn$w))
for (m in c("zip", "zinb")) {
  bz <- function(n) sb(m, n)
  muz <- exp(bz("late_payments_zi:_cons") + bz("late_payments_zi:x1") * cn$x1 + bz("late_payments_zi:x2") * cn$x2 +
    bz("late_payments_zi:2.f1") * (cf == lev_inc[2]) + bz("late_payments_zi:3.f1") * (cf == lev_inc[3]) + log(cn$months_observed))
  piz <- plogis(bz("inflate:_cons") + bz("inflate:x2") * cn$x2 + bz("inflate:2.f1") * (cf == lev_inc[2]) + bz("inflate:3.f1") * (cf == lev_inc[3]))
  if (m == "zip") { p0 <- dpois(0, muz); pge4 <- ppois(3, muz, lower.tail = FALSE) } else {
    az <- exp(bz("/lnalpha")); p0 <- dnbinom(0, size = 1 / az, mu = muz); pge4 <- pnbinom(3, size = 1 / az, mu = muz, lower.tail = FALSE) }
  cmp(m, "pr_0", mean(piz + (1 - piz) * p0))
  cmp(m, "pr_ge4", mean((1 - piz) * pge4))
}

# ---- Q-P1 ----------------------------------------------------------------------
tc <- read.csv("validation/data/sim_terms_count.csv")
tcf <- factor(tc$f1, levels = c("Low", "Mid", "High"))
gb <- function(n) sb("poisson_ni", paste0("ynonint:", n))
mu <- exp(gb("_cons") + gb("x1") * tc$x1 + gb("x2") * tc$x2 + gb("2.f1") * (tcf == "Mid") + gb("3.f1") * (tcf == "High"))
y <- tc$ynonint
dev <- 2 * sum(ifelse(y > 0, y * log(y / mu), 0) - (y - mu))
pear <- sum((y - mu)^2 / mu)
cmp("poisson_ni", "chi2_d", dev)
cmp("poisson_ni", "chi2_p", pear)
cmp("poisson_ni", "df", length(y) - 5)
cmp("poisson_ni", "p_d", pchisq(dev, length(y) - 5, lower.tail = FALSE))
cmp("poisson_ni", "p_p", pchisq(pear, length(y) - 5, lower.tail = FALSE))

tab <- do.call(rbind, res)
write.csv(tab, file.path(out, "v12_r_margins.csv"), row.names = FALSE)
print(tab, row.names = FALSE, digits = 12)
cat("largest relative difference:", max(tab$reldiff), "\n")
validation_lib_check("v12_r_margins.R")
