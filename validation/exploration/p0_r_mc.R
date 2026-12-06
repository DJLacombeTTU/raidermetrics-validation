# p0_r_mc.R (exploration, Phase P0)
#
# A short Monte Carlo for PANEL_SPEC.md, Phase P0, item 10: the coverage of
# 95% intervals from fixed effects, random effects and random effects with
# the Mundlak means (CRE), when the unit effect is uncorrelated or
# correlated with the time-varying covariate, with the hand computations of
# p0_panel_lib.R, run in parallel by validation/mc_parallel.R (CLAUDE.md,
# "Monte Carlo in parallel").
#
# Design: n = 100 units, T = 5 years; a_i ~ N(0, 1), e_it ~ N(0, 1) iid;
#   x1_it = c a_i + N(0, 1), x2_it = N(0, 1), z_i = d a_i + N(0, 1)
#   y = 1 + 0.5 x1 - 0.3 x2 + 0.4 z + a_i + e
#   k 1  balanced,   c = 0,   d = 0    (RE's assumption holds)
#   k 2  balanced,   c = 0.6, d = 0    (a_i correlated with x1)
#   k 3  unbalanced, c = 0,   d = 0    (each row kept with probability 0.7)
#   k 4  unbalanced, c = 0.6, d = 0
#   k 5  balanced,   c = 0.6, d = 0.5  (a_i correlated with z as well)
# Fits: FE (x1, x2), RE (Stata's default components; x1, x2, z) and CRE
# (RE with the unit means of x1 and x2; x1, x2, z), each with conventional
# and cluster-robust (by unit) variances: FE t(N - n - k) and t(G - 1); RE
# and CRE z, as Stata's xtreg reports them. Also the Mundlak test
# (conventional and cluster) and the classic Hausman test (fe against re,
# conventional; plain and sigmamore, with how often each is negative) at 5%.
# Seeds: replication r of design k uses set.seed(53161027 + 1000 (k - 1) +
# r), r <= 500, k <= 5 (53161028 to 53165527; PANEL_SPEC.md, Section 4,
# "Seed blocks").
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# P0_OUT set to a folder outside the repository:
#   '--file=validation/exploration/p0_r_mc.R'
# Writes  <P0_OUT>/p0_mc_reps.csv      one row per replication, fit, SE type
#                                      and coefficient
#         <P0_OUT>/p0_mc_tests.csv     one row per replication: the tests
#         <P0_OUT>/p0_mc_summary.csv   bias, SD, mean SE, coverage
#         <P0_OUT>/p0_mc_tests_summary.csv  rejection rates
# Packages: none beyond the validation library's check (stats only).

source("validation/r_validation_lib.R")
validation_lib_use("p0_r_mc.R", character())
source("validation/mc_parallel.R")
source("validation/exploration/p0_panel_lib.R")
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("p0_r_mc.R", character())
  source("validation/exploration/p0_panel_lib.R")
}

out <- Sys.getenv("P0_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
designs <- data.frame(k = 1:5, balanced = c(TRUE, TRUE, FALSE, FALSE, TRUE), c = c(0, 0.6, 0, 0.6, 0.6), dz = c(0, 0, 0, 0, 0.5))
truth <- c(x1 = 0.5, x2 = -0.3, z = 0.4)
# k is forced here: an unforced promise would be sent to the workers unresolved
seed_of <- function(k) { force(k); function(r) 53161027 + 1000 * (k - 1) + r }

rep_one <- function(r, des) {
  n <- 100; TT <- 5
  a <- rnorm(n); z <- des$dz * a + rnorm(n)
  d <- data.frame(id = rep(seq_len(n), each = TT), year = rep(seq_len(TT), n))
  N <- nrow(d)
  d$x1 <- des$c * a[d$id] + rnorm(N); d$x2 <- rnorm(N); d$z <- z[d$id]
  d$y <- 1 + 0.5 * d$x1 - 0.3 * d$x2 + 0.4 * d$z + a[d$id] + rnorm(N)
  if (!des$balanced) d <- d[runif(N) < 0.7, ]
  id <- d$id
  Xt <- cbind(x1 = d$x1, x2 = d$x2)
  X <- cbind(Xt, z = d$z, `_cons` = 1)
  M <- pl_means(Xt, id); colnames(M) <- c("mean:x1", "mean:x2")
  fe <- pl_fe(d$y, Xt, id)
  re <- pl_re(d$y, X, id)
  cre <- pl_re(d$y, cbind(X, M), id)
  rows <- list()
  put <- function(fit, name, vt, df) {
    for (cf in intersect(names(truth), names(fit$b))) {
      se <- sqrt(fit$V[[vt]][cf, cf])
      q <- if (is.finite(df)) qt(0.975, df) else qnorm(0.975)
      rows[[length(rows) + 1]] <<- data.frame(r = r, fit = name, vce = vt, term = cf, b = fit$b[[cf]], se = se,
                                              cover = abs(fit$b[[cf]] - truth[[cf]]) <= q * se)
    }
  }
  put(fe, "FE", "conv", fe$df_r); put(fe, "FE", "cluster", fe$G - 1)
  put(re, "RE", "conv", Inf); put(re, "RE", "cluster", Inf)
  put(cre, "CRE", "conv", Inf); put(cre, "CRE", "cluster", Inf)
  mc <- pl_wald(cre$b, cre$V$conv, colnames(M)); ml <- pl_wald(cre$b, cre$V$cluster, colnames(M))
  h <- pl_hausman(fe$b, fe$V$conv, re$b, re$V$conv)
  hm <- pl_hausman(fe$b, fe$V$conv, re$b, re$V$conv, fe$sigma_e, re$rmse, "sigmamore")
  tests <- data.frame(r = r, N = nrow(d), sigma_u_zero = re$sigma_u == 0,
                      mundlak_conv = mc[["p"]] < 0.05, mundlak_cluster = ml[["p"]] < 0.05,
                      hausman = is.finite(h[["chi2"]]) && h[["chi2"]] >= 0 && h[["p"]] < 0.05, hausman_negative = h[["chi2"]] < 0,
                      hausman_more = is.finite(hm[["chi2"]]) && hm[["chi2"]] >= 0 && hm[["p"]] < 0.05, hausman_more_negative = hm[["chi2"]] < 0)
  list(reps = do.call(rbind, rows), tests = tests)
}

all_reps <- list(); all_tests <- list()
for (k in designs$k) {
  des <- designs[k, ]
  fun <- function(r) rep_one(r, des)
  o <- mc_run(1:500, fun, seed = seed_of(k), setup = setup, export = c("rep_one", "des", "truth"), script = "p0_r_mc.R")
  all_reps[[k]] <- cbind(k = k, o$reps); all_tests[[k]] <- cbind(k = k, o$tests)
  cat("design", k, "done\n")
}
reps <- do.call(rbind, all_reps); tests <- do.call(rbind, all_tests)
write.csv(reps, file.path(out, "p0_mc_reps.csv"), row.names = FALSE)
write.csv(tests, file.path(out, "p0_mc_tests.csv"), row.names = FALSE)
key <- interaction(reps$k, reps$fit, reps$vce, reps$term, drop = TRUE, lex.order = TRUE)
summ <- do.call(rbind, lapply(split(reps, key), function(s) data.frame(
  k = s$k[1], fit = s$fit[1], vce = s$vce[1], term = s$term[1], reps = nrow(s), mean_b = mean(s$b), bias = mean(s$b) - truth[[s$term[1]]],
  sd_b = sd(s$b), mean_se = mean(s$se), coverage = mean(s$cover))))
write.csv(summ, file.path(out, "p0_mc_summary.csv"), row.names = FALSE)
tsum <- aggregate(cbind(mundlak_conv, mundlak_cluster, hausman, hausman_negative, hausman_more, hausman_more_negative, sigma_u_zero, N) ~ k, data = tests, FUN = mean)
write.csv(tsum, file.path(out, "p0_mc_tests_summary.csv"), row.names = FALSE)
print(summ[summ$term == "x1" | summ$term == "z", ], row.names = FALSE, digits = 4)
print(tsum, row.names = FALSE, digits = 4)
cat("seconds", round(as.numeric(difftime(Sys.time(), t_start, units = "secs")), 1), "\n")
validation_lib_check("p0_r_mc.R")
