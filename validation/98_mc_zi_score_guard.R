# 98_mc_zi_score_guard.R
#
# The guard's Monte Carlo for the score test for zero inflation
# (EXTENSIONS_SPEC.md, Section 7.4; decision 12; S0-1 and S0 carried item 1),
# run in parallel by validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in
# parallel"): the size of the joint test under the null (no inflation) in 23
# cells, and the choice of the guard (the statistic and threshold below which
# the test shows no p-values) under the criterion that Section 7.4 fixed
# before the run. The test is the module's own (countreg_fit() with ziScore,
# R/countreg_ziscore.R). Run from the repository root, pinned to the
# performance cores at high priority, with CLAUDE.md's Rterm command and
# '--file=validation/98_mc_zi_score_guard.R'.
#
# The cells (Section 7.4; each factor varied around a base cell; every
# outcome drawn without inflation, so a rejection at 5% is a size error):
#   1 base       NB2, n = 1,000, mean about 2.5, alpha = 0.8, candidates z1,
#                z2 (normal), zb (binary) and zf (three levels): 5 columns
#   2-4 mean     about 0.5, 8 and 18, alpha 0.8
#   5-7 alpha    0.1, 0.4 and 2, mean 2.5
#   8-11 n       150, 300, 500 and 2,000
#   12-15 cand.  1 column (z1), 3 (zb, zf), 6 (z1 to z3, zb, zf) and 10 (z1
#                to z7, zb, zf)
#   16-19 zeros  mean 8, alpha 0.1, n = 300, 1,000, 3,000 and 8,000
#   20-21 NB1    delta 0.5 and 2 (Var = (1 + delta) mu), mean 2.5, n = 1,000
#   22-23 clust. script 44's sim_count process on sim_ols_pw's x1, x2, f1,
#                cluster_id and w (2,000 rows, 40 clusters): months uniform on
#                6 to 36, NB2 with alpha 1, with (22) and without (23) the
#                cluster factor exp(0.3 a_g - 0.045); count equation x1, x2,
#                f1 with exposure months; candidates x1, x2, f1 and w
# Cells 1 to 21: x1, x2 ~ N(0, 1), ln mu = b0 + 0.3 x1 - 0.25 x2 with b0 =
# ln(mean) - 0.07625, so that the mean of mu is the cell's (E exp(0.3 x1 -
# 0.25 x2) = exp(0.07625)). The slopes give the linear predictor a variance
# of 0.1525, so that the zeros series has Section 7.4's P(y = 0) of about
# 0.01 (0.0093: about 3 to 74 zeros over its four n); sim_count's slopes,
# 0.5 and -0.4 (variance 0.41), would give 0.028. The analysis is NB2 on x1
# and x2, no exposure. The
# draw order: x1, x2, z1 to z7, zb, zf, then y (cells 22-23: months, a_g, g,
# U, as script 44). Each replication is fitted with ziScore TRUE and the
# default (model-based) SEs.
# Seeds: replication r of cell k uses set.seed(98000000 + 10000 k + r), set
# by mc_run(). 2,000 replications per cell (RAIDERMETRICS_MC_REPS runs fewer,
# for timing only, and the outputs then go to a temporary folder;
# RAIDERMETRICS_98_CELLS, a comma-separated list, runs some cells only, for
# timing).
#
# Each replication records the test's status, the baseline, LM, q and its
# p-value (from LM and q, so that the guard set in the module does not
# change the outputs), z(intercept), each candidate column's z and p, and the
# guard statistics n0, E0, h_max and n_eff (Section 6.7).
#
# The criterion (Section 7.4, fixed at Stop 1):
#   58 candidate guards: n0 < t and E0 < t for t in 10, 20, 30, 40, 50, 60,
#   80, 100; h_max > t for t in 0.3, 0.5, 0.7, 0.9; n_eff < t for t in 10,
#   20, 30, 50, 80, 100; and each pair of an n0 and an h_max threshold (the
#   guard fires when either does).
#   1. Size is the rejection rate at 5% of the joint chi2 test among the
#      replications the guard lets through.
#   2. A guard passes when, in every decisive cell, its size lies within 0.03
#      to 0.07. A decisive cell is a cell other than the two clustering cells
#      in which the guard lets through at least 1,000 of the 2,000
#      replications. In a cell where it lets through fewer, the size is
#      reported with its Wilson 95% interval and the share blanked, and does
#      not decide.
#   3. Among the guards that pass, the one that blanks the fewest
#      replications over the sim_count-like cells (the base cell, the n
#      series, the candidates series and the two clustering cells) is
#      chosen. Ties go to the simpler statistic (n0, then E0, h_max, n_eff,
#      the pairs), then to the guard that fires less often.
#   4. The clustering cells are reported (size with and without the guard)
#      and decide only the README's clustering caveat: a size outside 0.03
#      to 0.07 in the cell with the cluster factor draws the caveat.
#   5. If no guard passes, there is no release without a guard (S0-1).
#   6. A failed decisive cell is reported with its distance from the nearer
#      bound in Monte Carlo SEs, sqrt(p (1 - p) / n_let_through) at its size.
# Replications whose test is hidden (the chosen baseline at its boundary) or
# unavailable are let through by no guard and are reported.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR),
# with LF line endings:
#   98_mc_zi_score_guard_indicators.csv  one row per replication
#   98_mc_zi_score_guard_columns.csv     one row per cell and candidate
#                                        column: the replications with the
#                                        column's z, its rejections at 5%
#                                        (two-sided) and their rate
#   98_mc_zi_score_guard_guards.csv      one row per guard and cell: let
#                                        through, size, Wilson interval,
#                                        decisive, within the bounds
# and prints the decision. Validation-only dependency: pkgload.

source("validation/r_validation_lib.R")
validation_lib_use("Script 98", c("pkgload"))
source("validation/mc_parallel.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 98", c("pkgload"))
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "2000"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 2000) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
t_start <- Sys.time()

cells <- data.frame(
  k = 1:23,
  series = c("base", rep("mean", 3), rep("alpha", 3), rep("n", 4), rep("candidates", 4), rep("zeros", 4), rep("nb1", 2),
             rep("clustering", 2)),
  family = c(rep("nb2", 19), "nb1", "nb1", "sim_count", "sim_count"),
  mean = c(2.5, 0.5, 8, 18, rep(2.5, 3), rep(2.5, 4), rep(2.5, 4), rep(8, 4), 2.5, 2.5, NA, NA),
  disp = c(0.8, 0.8, 0.8, 0.8, 0.1, 0.4, 2, rep(0.8, 4), rep(0.8, 4), rep(0.1, 4), 0.5, 2, 1, 1),
  n = c(1000, 1000, 1000, 1000, 1000, 1000, 1000, 150, 300, 500, 2000, rep(1000, 4), 300, 1000, 3000, 8000, 1000, 1000,
        2000, 2000),
  cand = c("base", rep("base", 10), "c1", "c3", "c6", "c10", rep("base", 6), "sim_count", "sim_count"),
  cluster = c(rep(NA, 21), TRUE, FALSE),
  stringsAsFactors = FALSE)
sel <- Sys.getenv("RAIDERMETRICS_98_CELLS")
run_cells <- if (nzchar(sel)) as.integer(strsplit(sel, ",")[[1]]) else cells$k
cand_sets <- list(base = list(covs = c("z1", "z2", "zb"), factors = "zf"), c1 = list(covs = "z1", factors = character(0)),
                  c3 = list(covs = "zb", factors = "zf"), c6 = list(covs = c("z1", "z2", "z3", "zb"), factors = "zf"),
                  c10 = list(covs = c(paste0("z", 1:7), "zb"), factors = "zf"))
pw <- utils::read.csv("validation/data/sim_ols_pw.csv", stringsAsFactors = FALSE)
pw$f1 <- factor(pw$f1, levels = c("Low income", "Middle income", "High income"))
# script 44's linear predictor: the intercept from the covariates (mean of mu
# 2 with months at its expectation, 21)
pw_X <- cbind(1, pw$x1, pw$x2, as.numeric(pw$f1 == "Middle income"), as.numeric(pw$f1 == "High income"))
pw_slopes <- c(0.5, -0.4, 0.3, 0.6)
pw_beta <- c(log(2 / (21 * mean(exp(drop(pw_X[, -1] %*% pw_slopes))))), pw_slopes)

draw <- function(cell) {
  if (cell$family == "sim_count") {
    n <- nrow(pw)
    G <- length(unique(pw$cluster_id))
    months <- sample.int(31, n, replace = TRUE) + 5L
    a_g <- stats::rnorm(G)
    g <- stats::qgamma(stats::runif(n), shape = 1 / cell$disp, scale = cell$disp)
    U <- stats::runif(n)
    cg <- if (cell$cluster) exp(0.3 * a_g[pw$cluster_id] - 0.045) else 1
    mu <- months * exp(drop(pw_X %*% pw_beta))
    d <- pw[, c("x1", "x2", "f1", "w")]
    d$months <- months
    d$y <- as.integer(stats::qpois(U, mu * g * cg))
    return(d)
  }
  n <- cell$n
  d <- data.frame(x1 = stats::rnorm(n), x2 = stats::rnorm(n))
  for (j in 1:7) d[[paste0("z", j)]] <- stats::rnorm(n)
  d$zb <- stats::rbinom(n, 1, 0.5)
  d$zf <- factor(sample.int(3, n, replace = TRUE), levels = 1:3)
  mu <- exp(log(cell$mean) - 0.07625 + 0.3 * d$x1 - 0.25 * d$x2)
  d$y <- if (cell$family == "nb2") stats::rnbinom(n, size = 1 / cell$disp, mu = mu) else
    stats::rnbinom(n, size = mu / cell$disp, prob = 1 / (1 + cell$disp))
  d
}

rep_one <- function(r, cell) {
  d <- draw(cell)
  sc <- cell$family == "sim_count"
  cs <- if (sc) list(covs = c("x1", "x2", "w"), factors = "f1") else cand_sets[[cell$cand]]
  f <- tryCatch(countreg_fit(d, "y", c("x1", "x2"), if (sc) "f1" else character(0), exposure = if (sc) "months", model = "nb2",
                             inflCovs = cs$covs, inflFactors = cs$factors, ziScore = TRUE),
                raidermetrics_reject = function(e) e, error = function(e) e)
  ind <- data.frame(k = cell$k, rep = r, status = NA_character_, reason = NA_character_, baseline = NA_character_,
                    lm = NA_real_, q = NA_integer_, p = NA_real_, zint = NA_real_, n0 = sum(d$y == 0), E0 = NA_real_,
                    hmax = NA_real_, neff = NA_real_, stringsAsFactors = FALSE)
  cols <- data.frame(k = integer(0), rep = integer(0), column = character(0), z = numeric(0), p = numeric(0),
                     stringsAsFactors = FALSE)
  if (inherits(f, "condition")) {
    ind$status <- "error"
    ind$reason <- if (!is.null(f$code)) f$code else conditionMessage(f)
    return(list(indicators = ind, columns = cols))
  }
  zs <- f$ziscore
  ind$status <- zs$status
  if (zs$status != "ok") {
    ind$reason <- zs$reason
    return(list(indicators = ind, columns = cols))
  }
  g <- zs$guard
  ind$baseline <- zs$baseline
  ind$lm <- zs$lm
  ind$q <- zs$q
  ind$p <- stats::pchisq(zs$lm, zs$q, lower.tail = FALSE)
  ind$zint <- zs$z_intercept
  ind$E0 <- g$E0
  ind$hmax <- g$hmax
  ind$neff <- g$neff
  cl <- zs$table[zs$table$type == "column" & !zs$table$omitted, ]
  cols <- data.frame(k = rep(cell$k, nrow(cl)), rep = rep(r, nrow(cl)), column = sub("^eq:inflate\\|", "", cl$key), z = cl$z,
                     p = 2 * stats::pnorm(-abs(cl$z)), stringsAsFactors = FALSE)
  list(indicators = ind, columns = cols)
}

exports <- c("cell", "draw", "rep_one", "cand_sets", "pw", "pw_X", "pw_beta")
res <- list()
for (k in run_cells) {
  cell <- cells[k, ]
  fun <- function(r) rep_one(r, cell)
  seed_k <- (function(kk) { force(kk); function(r) 98000000 + 10000 * kk + r })(k)
  res[[length(res) + 1]] <- mc_run(seq_len(R), fun, seed = seed_k, setup = setup, export = exports, script = "Script 98")
  cat(sprintf("cell %d (%s) done, %.1f s\n", k, cell$series, as.numeric(Sys.time() - t_start, units = "secs")))
}
ind <- do.call(rbind, lapply(res, `[[`, "indicators"))
colz <- do.call(rbind, lapply(res, `[[`, "columns"))

# ---- the guards and the criterion ------------------------------------------
grid <- c(10, 20, 30, 40, 50, 60, 80, 100)
hgrid <- c(0.3, 0.5, 0.7, 0.9)
guards <- c(
  lapply(grid, function(t) list(id = paste0("n0<", t), stat = "n0", rank = 1, fire = function(x) x$n0 < t)),
  lapply(grid, function(t) list(id = paste0("E0<", t), stat = "E0", rank = 2, fire = function(x) x$E0 < t)),
  lapply(hgrid, function(t) list(id = paste0("hmax>", t), stat = "hmax", rank = 3, fire = function(x) x$hmax > t)),
  lapply(c(10, 20, 30, 50, 80, 100), function(t) list(id = paste0("neff<", t), stat = "neff", rank = 4, fire = function(x) x$neff < t)),
  unlist(lapply(grid, function(a) lapply(hgrid, function(b) list(id = paste0("n0<", a, "|hmax>", b), stat = "pair", rank = 5,
                                                                    fire = function(x) x$n0 < a | x$hmax > b))), recursive = FALSE))
stopifnot(length(guards) == 58)
wilson <- function(x, n) {
  if (n == 0) return(c(NA_real_, NA_real_))
  z <- stats::qnorm(0.975); ph <- x / n
  c((ph + z^2 / (2 * n) - z * sqrt(ph * (1 - ph) / n + z^2 / (4 * n^2))) / (1 + z^2 / n),
    (ph + z^2 / (2 * n) + z * sqrt(ph * (1 - ph) / n + z^2 / (4 * n^2))) / (1 + z^2 / n))
}
ok <- ind$status == "ok"
eval_guard <- function(gd) {
  do.call(rbind, lapply(run_cells, function(k) {
    x <- ind[ind$k == k & ok, ]
    fired <- gd$fire(x)
    let <- x[!fired, ]
    rej <- sum(let$p < 0.05)
    wi <- wilson(rej, nrow(let))
    size <- if (nrow(let)) rej / nrow(let) else NA_real_
    decisive <- cells$series[k] != "clustering" && nrow(let) >= 1000
    data.frame(guard = gd$id, stat = gd$stat, rank = gd$rank, k = k, series = cells$series[k], reps = sum(ind$k == k),
               ok = nrow(x), blanked = sum(fired), let_through = nrow(let), rejections = rej, size = size,
               wilson_lo = wi[1], wilson_hi = wi[2], decisive = decisive,
               within = if (decisive) size >= 0.03 && size <= 0.07 else NA,
               mcse_from_bound = if (decisive && !(size >= 0.03 && size <= 0.07))
                 min(abs(size - 0.03), abs(size - 0.07)) / sqrt(size * (1 - size) / nrow(let)) else NA_real_,
               stringsAsFactors = FALSE)
  }))
}
none <- list(id = "none", stat = "none", rank = 0, fire = function(x) rep(FALSE, nrow(x)))
gtab <- do.call(rbind, lapply(c(list(none), guards), eval_guard))
like <- cells$k[cells$series %in% c("base", "n", "candidates", "clustering")]
summ <- do.call(rbind, lapply(split(gtab[gtab$guard != "none", ], gtab$guard[gtab$guard != "none"]), function(g) {
  data.frame(guard = g$guard[1], stat = g$stat[1], rank = g$rank[1], passes = all(g$within[g$decisive]),
             decisive_cells = sum(g$decisive), failed_cells = sum(!g$within[g$decisive]),
             blanked_like = sum(g$blanked[g$k %in% like]), blanked_all = sum(g$blanked), stringsAsFactors = FALSE)
}))
summ <- summ[order(!summ$passes, summ$blanked_like, summ$rank, summ$blanked_all, summ$guard), ]
rownames(summ) <- NULL
# each candidate column's z rejection rate at 5%, per cell
colz$rej <- colz$p < 0.05
csum <- do.call(rbind, lapply(split(colz, list(colz$k, colz$column), drop = TRUE), function(x)
  data.frame(k = x$k[1], series = cells$series[x$k[1]], column = x$column[1], reps = nrow(x),
             rejections = sum(x$rej), rate = mean(x$rej), stringsAsFactors = FALSE)))
csum <- csum[order(csum$k, csum$column), ]
rownames(csum) <- NULL

dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(outdir, "98_mc_zi_score_guard_indicators.csv"))
write_csv_lf(csum, file.path(outdir, "98_mc_zi_score_guard_columns.csv"))
write_csv_lf(gtab, file.path(outdir, "98_mc_zi_score_guard_guards.csv"))

cat(sprintf("\n%d replications per cell, %d cells: status ok %d, hidden %d, unavailable %d, error %d\n", R, length(run_cells),
            sum(ind$status == "ok"), sum(ind$status == "hidden"), sum(ind$status == "unavailable"), sum(ind$status == "error")))
cat("\nper cell, without a guard: size, zeros and the guard statistics (medians), NB1 chosen\n")
pc <- do.call(rbind, lapply(run_cells, function(k) {
  x <- ind[ind$k == k, ]; o <- x[x$status == "ok", ]
  data.frame(k = k, series = cells$series[k], ok = nrow(o), not_ok = nrow(x) - nrow(o), size = mean(o$p < 0.05),
             n0 = stats::median(x$n0), E0 = stats::median(o$E0), hmax = stats::median(o$hmax), neff = stats::median(o$neff),
             nb1_share = mean(o$baseline == "nb1"))
}))
print(pc, row.names = FALSE, digits = 3)
cat("\nthe guards, passing first, by blanks over the sim_count-like cells:\n")
print(summ, row.names = FALSE)
chosen <- if (any(summ$passes)) summ$guard[1] else NA_character_
cat(sprintf("\nchosen guard: %s\n", if (is.na(chosen)) "NONE PASSES (S0-1: no release without a guard)" else chosen))
if (!is.na(chosen)) {
  cat("\nthe chosen guard, per cell:\n")
  print(gtab[gtab$guard == chosen, c("k", "series", "ok", "blanked", "let_through", "size", "wilson_lo", "wilson_hi", "decisive", "within")],
        row.names = FALSE, digits = 4)
}
cl <- gtab[gtab$series == "clustering" & gtab$guard %in% c("none", chosen), c("guard", "k", "let_through", "size", "wilson_lo", "wilson_hi")]
cat("\nthe clustering cells (22: with the cluster factor; 23: without):\n")
print(cl, row.names = FALSE, digits = 4)
rc <- if (!is.na(chosen) && any(gtab$k == 22)) gtab$size[gtab$guard == chosen & gtab$k == 22] else NA
cat(sprintf("README clustering caveat: %s\n", if (is.na(rc)) "undetermined" else if (rc < 0.03 || rc > 0.07) "NEEDED" else "not needed"))
cat("\neach candidate column's z rejection rate at 5% (reported):\n")
print(csum, row.names = FALSE, digits = 3)
validation_lib_check("Script 98")
cat(sprintf("wall time %.1f s; wrote 3 files in %s\n", as.numeric(Sys.time() - t_start, units = "secs"), outdir))
