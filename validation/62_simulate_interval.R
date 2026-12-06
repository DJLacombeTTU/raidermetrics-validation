# 62_simulate_interval.R
#
# The validation data of the interval regression analysis (TOBIT_SPEC.md,
# Section 4, "Interval regression: scripts 62 to 67", "The validation
# data"; I1-D10), drawn in R so that Stata (scripts 63, 64) and R (63b, 65)
# read the same values. Validation-only: nothing here is bundled. Run from
# the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/62_simulate_interval.R
#
# Reads   validation/data/sim_ols_pw.csv and .dta (x1, x2, f1, cluster_id, w)
# Writes  validation/data/sim_interval.{dta,csv} and
#         validation/data/sim_interval_edge.{dta,csv}, or to the folder named
#         by RAIDERMETRICS_REF_DIR instead when it is set (a rerun)
#
# The latent outcome, sim_tobit's (script 56's design and constants):
#   y* = a + 2.0 x1 - 1.6 x2 + 1.2 Middle + 2.4 High + sigma e, e = 0.5 a_g
#   + sqrt(0.75) u, a_g ~ N(0, 1) per cluster, u ~ N(0, 1);
#   a = 4.000325159466, sigma = 7.032071931968.
# sim_interval (2,000 rows):
#   mix_lo, mix_hi  each row's kind by a uniform v: v < 0.15 exact (y*);
#                   v < 0.55 an interval of width sigma U(0.5, 3) holding y*
#                   at a uniform position; v < 0.775 no lower bound, the upper
#                   y* + sigma U(0, 1.5); otherwise no upper bound, the lower
#                   y* - sigma U(0, 1.5)
#   cs_lo, cs_hi    current status: a bound c ~ N(5, 8^2) per row, y* <= c
#                   (no lower bound, hi = c) or y* > c (no upper bound, lo = c)
#   x1, x2, f1 (Income group, labelled), cluster_id, w
#   From set.seed(seed): a_g (one per cluster), u, v, the widths, the
#   positions, the extensions, then c, each in row order.
# Seed rule (written before any draw; TOBIT_SPEC.md, Section 4): the first
#   seed from 51761027 upward (at most 51761100) at which every coefficient
#   of the mixed fit and of the current-status fit (model-based, x1, x2 and
#   the levels, the intercept included; ln sigma not) lies within 2 SD of its
#   design mean, the means and SDs from 300 redraws (51861027 + r). The
#   fits: lim_fit() of validation/limreg_r_lib.R.
# sim_interval_edge: the edge cases, one block of rows per case (column
#   case), from set.seed(52061027), one stream, in the order below. Unless
#   marked, a case takes the first rows of a fresh draw of the mixed design
#   (generate(52061027)'s y* and kinds); scaled to this outcome:
#   ed_missing  200 rows, rows 1 to 5 with both bounds missing
#   ed_order    200 rows, rows 6 to 8 with lo = 10 and hi = 5
#   ed_exact    200 rows, every row exact (lo = hi = y*)
#   ed_collin   300 rows and x3 = 2 x1 - x2
#   ed_xmiss    300 rows, x1 missing in rows 1 to 25
#   ed_wmiss    300 rows, w missing in rows 1 to 5
#   ed_wzero    300 rows, w = 0 in rows 1 to 5
#   ed_wneg     300 rows, w = -1 in row 1
#   ed_fewcl    the rows of clusters 1 to 3 (150 or so)
#   ed_nopred   300 rows (the intercept only)
#   ex_sig0     10 rows, each interval holding 5 + 2 x1 strictly: (5 + 2 x1)
#               -/+ sigma U(0.2, 1)
#   ex_const    200 rows, one bound, 5, for every row (current status)
#   ex_gap      the first 300 rows with y* <= 0 (no lower bound, hi = 0) or
#               y* >= 10 (no upper bound, lo = 10)
#   ex_cs       300 rows, current status with c ~ N(5, 8^2)
#   ex_cs2      300 rows, current status with c 0 or 10 at random
#   ex_lev      320 rows, f1 = 4 in rows 301 to 320, which have no lower
#               bound (hi = y* + sigma U(0, 1.5))
#   ex_lev_up   the same with no upper bound (lo = y* - sigma U(0, 1.5))
#   ex_split    300 rows and xc = exp(x2) on the rows with no lower bound, 0
#               elsewhere
#   ex_comb     300 rows, z ~ N(0, 1), xa = z + exp(x2) on the rows with no
#               lower bound (z elsewhere) and xb = z: xa - xb splits
#   ex_pf       100 rows: 30 exact on the plane 5 + 2 x1, 70 intervals
#               around it, (5 + 2 x1) -/+ sigma U(0.1, 2)
#   ex_pf_neg   ex_pf with row 100's interval moved off the plane
#   ex_wflip    400 rows of current status, 200 informative (c ~ N(5, 8^2),
#               the side from y*) and 200 whose side is drawn independently
#               of c (Bernoulli 1/2); w = 0.001 on the informative rows and 1
#               on the others. Drawn repeatedly from the stream until the
#               boundary test (lim_boundary()) gives D > 0 unweighted and
#               D <= 0 with the weights, at most 500 tries; its unweighted
#               twin is ex_wflip_unw (the same rows, w = 1)
#   ex_near     I0's sample at a maximum near sigma -> infinity (design 7,
#               replication 349 of i0_r_existence.R: 15 rows of sim_ols_pw,
#               y* = 0.3 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High + N(0, 1),
#               the bound 0 or 1 at random, from set.seed(51367376)),
#               re-drawn exactly; this case leaves the 52061027 stream alone
#   Columns: case, row, lo, hi, x1, x2, x3, xa, xb, xc, f1, cluster_id, w.

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 62", c("haven", "lpSolve"))

f1_levels <- c("Low income", "Middle income", "High income")
slopes <- c(x1 = 2.0, x2 = -1.6, Middle = 1.2, High = 2.4)
a_t <- 4.000325159466
sigma_t <- 7.032071931968
R <- 300

base <- read.csv("validation/data/sim_ols_pw.csv")
n <- nrow(base)
stopifnot(n == 2000, identical(names(base), c("y", "x1", "x2", "f1", "cluster_id", "w")))
f1_code <- match(base$f1, f1_levels)
stopifnot(!anyNA(f1_code))
G <- length(unique(base$cluster_id))
stopifnot(identical(sort(unique(base$cluster_id)), seq_len(G)))
Xs <- cbind(x1 = base$x1, x2 = base$x2, Middle = as.numeric(f1_code == 2), High = as.numeric(f1_code == 3))
mu <- a_t + drop(Xs %*% slopes)
sim_tobit_bytes <- readBin("data/sim_tobit.omv", "raw", file.info("data/sim_tobit.omv")$size)

generate <- function(seed) {
  set.seed(seed)
  a_g <- rnorm(G)
  u <- rnorm(n)
  v <- runif(n)
  wid <- sigma_t * runif(n, 0.5, 3)
  pos <- runif(n)
  ext <- sigma_t * runif(n, 0, 1.5)
  cc <- rnorm(n, 5, 8)
  ys <- mu + sigma_t * (0.5 * a_g[base$cluster_id] + sqrt(0.75) * u)
  kind <- ifelse(v < 0.15, 1L, ifelse(v < 0.55, 2L, ifelse(v < 0.775, 3L, 4L)))
  list(ys = ys, kind = kind,
       mix_lo = ifelse(kind == 1, ys, ifelse(kind == 2, ys - pos * wid, ifelse(kind == 3, NA, ys - ext))),
       mix_hi = ifelse(kind == 1, ys, ifelse(kind == 2, ys - pos * wid + wid, ifelse(kind == 3, ys + ext, NA))),
       cs_lo = ifelse(ys > cc, cc, NA), cs_hi = ifelse(ys > cc, NA, cc))
}

d_all <- data.frame(x1 = base$x1, x2 = base$x2, f1 = f1_code)
X <- lim_design(d_all, c("x1", "x2"), "f1")$X
fit_both <- function(s) {
  fm <- lim_fit(X, lim_rows(NULL, "interval", lo = s$mix_lo, hi = s$mix_hi))
  fc <- lim_fit(X, lim_rows(NULL, "interval", lo = s$cs_lo, hi = s$cs_hi))
  stopifnot(fm$converged, fc$converged)
  k <- ncol(X)
  c(setNames(fm$th[1:k], paste0("mix:", colnames(X))), setNames(fc$th[1:k], paste0("cs:", colnames(X))))
}
t0 <- Sys.time()
redraws <- t(vapply(seq_len(R), function(r) fit_both(generate(51861027 + r)), numeric(10)))
design_mean <- colMeans(redraws); design_sd <- apply(redraws, 2, sd)
cat(sprintf("300 redraws: %.1f s\n", as.numeric(Sys.time() - t0, units = "secs")))
seed <- 51761027
repeat {
  s <- generate(seed)
  th <- fit_both(s)
  z <- (th - design_mean) / design_sd
  if (all(abs(z) <= 2)) break
  cat(sprintf("seed %d rejected: largest |z| %.2f (%s)\n", seed, max(abs(z)), names(z)[which.max(abs(z))]))
  seed <- seed + 1
  stopifnot(seed <= 51761100)
}
cat(sprintf("\n==== seed %d\n", seed))
truth <- c(`_cons` = a_t, x1 = 2.0, x2 = -1.6, `2.f1` = 1.2, `3.f1` = 2.4)
for (j in seq_along(z))
  cat(sprintf("  %-12s estimate %10.5f  design mean %10.5f  (true %9.5f)  SD %.5f  z %6.2f\n", names(z)[j], th[j], design_mean[j],
              truth[[sub("^[a-z]+:", "", names(z)[j])]], design_sd[j], z[j]))
cat("mixed kinds (exact, interval, no lower, no upper):", tabulate(s$kind, 4), "\n")
cat("current status: no lower bound", sum(is.na(s$cs_lo)), ", no upper bound", sum(is.na(s$cs_hi)), "\n")

# The edge cases ------------------------------------------------------------------
# generate() sets the seed 52061027; every later draw continues its stream
e0 <- generate(52061027)
blocks <- list()
add <- function(case, d) {
  for (v in c("x3", "xa", "xb", "xc")) if (is.null(d[[v]])) d[[v]] <- 0
  blocks[[length(blocks) + 1]] <<- data.frame(case = case, row = seq_len(nrow(d)), lo = d$lo, hi = d$hi, x1 = d$x1, x2 = d$x2, x3 = d$x3,
                                              xa = d$xa, xb = d$xb, xc = d$xc, f1 = d$f1, cluster_id = d$cluster_id, w = d$w)
}
mixrows <- function(m) data.frame(lo = e0$mix_lo[1:m], hi = e0$mix_hi[1:m], x1 = base$x1[1:m], x2 = base$x2[1:m], f1 = f1_code[1:m],
                                  cluster_id = base$cluster_id[1:m], w = base$w[1:m], ys = e0$ys[1:m])
d <- mixrows(200); d$lo[1:5] <- NA; d$hi[1:5] <- NA; add("ed_missing", d)
d <- mixrows(200); d$lo[6:8] <- 10; d$hi[6:8] <- 5; add("ed_order", d)
d <- mixrows(200); d$lo <- d$ys; d$hi <- d$ys; add("ed_exact", d)
d <- mixrows(300); d$x3 <- 2 * d$x1 - d$x2; add("ed_collin", d)
d <- mixrows(300); d$x1[1:25] <- NA; add("ed_xmiss", d)
d <- mixrows(300); d$w[1:5] <- NA; add("ed_wmiss", d)
d <- mixrows(300); d$w[1:5] <- 0; add("ed_wzero", d)
d <- mixrows(300); d$w[1] <- -1; add("ed_wneg", d)
d <- mixrows(2000); d <- d[d$cluster_id <= 3, ]; add("ed_fewcl", d)
d <- mixrows(300); add("ed_nopred", d)
d <- mixrows(10); pl <- 5 + 2 * d$x1
d$lo <- pl - sigma_t * runif(10, 0.2, 1); d$hi <- pl + sigma_t * runif(10, 0.2, 1); add("ex_sig0", d)
d <- mixrows(200); d$lo <- ifelse(d$ys > 5, 5, NA); d$hi <- ifelse(d$ys > 5, NA, 5); add("ex_const", d)
d <- mixrows(2000); d <- d[d$ys <= 0 | d$ys >= 10, ][1:300, ]
d$lo <- ifelse(d$ys >= 10, 10, NA); d$hi <- ifelse(d$ys <= 0, 0, NA); add("ex_gap", d)
d <- mixrows(300); cc <- rnorm(300, 5, 8); d$lo <- ifelse(d$ys > cc, cc, NA); d$hi <- ifelse(d$ys > cc, NA, cc); add("ex_cs", d)
d <- mixrows(300); cc <- 10 * as.numeric(runif(300) < 0.5); d$lo <- ifelse(d$ys > cc, cc, NA); d$hi <- ifelse(d$ys > cc, NA, cc); add("ex_cs2", d)
d <- mixrows(320); d$f1[301:320] <- 4L; d$lo[301:320] <- NA; d$hi[301:320] <- d$ys[301:320] + sigma_t * runif(20, 0, 1.5); add("ex_lev", d)
d$hi[301:320] <- NA; d$lo[301:320] <- d$ys[301:320] - sigma_t * runif(20, 0, 1.5); add("ex_lev_up", d)
d <- mixrows(300); d$xc <- ifelse(is.na(d$lo), exp(d$x2), 0); add("ex_split", d)
d <- mixrows(300); zz <- rnorm(300); d$xa <- zz + ifelse(is.na(d$lo), exp(d$x2), 0); d$xb <- zz; add("ex_comb", d)
d <- mixrows(100); pl <- 5 + 2 * d$x1; ww <- sigma_t * runif(70, 0.1, 2); wu <- sigma_t * runif(70, 0.1, 2)
d$lo <- c(pl[1:30], pl[31:100] - ww); d$hi <- c(pl[1:30], pl[31:100] + wu); add("ex_pf", d)
d$lo[100] <- pl[100] + 0.5 * sigma_t; d$hi[100] <- pl[100] + 1.5 * sigma_t; add("ex_pf_neg", d)
# the weighted sign flip, from the stream
flip_try <- 0L
repeat {
  flip_try <- flip_try + 1L
  stopifnot(flip_try <= 500)
  ys <- mu[1:400] + sigma_t * rnorm(400)
  cc <- rnorm(400, 5, 8)
  side <- c(ys[1:200] > cc[1:200], runif(200) < 0.5)
  lo <- ifelse(side, cc, NA); hi <- ifelse(side, NA, cc)
  Xf <- lim_design(data.frame(x1 = base$x1[1:400], x2 = base$x2[1:400]), c("x1", "x2"), NULL)$X
  wf <- c(rep(0.001, 200), rep(1, 200))
  bu <- lim_boundary(Xf, lim_rows(NULL, "interval", lo = lo, hi = hi))
  bw <- lim_boundary(Xf, lim_rows(NULL, "interval", lo = lo, hi = hi, w = wf))
  if (bu$D_rel > 1e-3 && bw$D_rel < -1e-3) break
}
cat(sprintf("ex_wflip: try %d; D/scale %.4g unweighted, %.4g weighted\n", flip_try, bu$D_rel, bw$D_rel))
d <- data.frame(lo = lo, hi = hi, x1 = base$x1[1:400], x2 = base$x2[1:400], f1 = f1_code[1:400], cluster_id = base$cluster_id[1:400], w = wf)
add("ex_wflip", d)
d$w <- 1; add("ex_wflip_unw", d)
# I0's sample near sigma -> infinity, re-drawn from its own seed
set.seed(51361027 + 1000 * 6 + 349)
xb0 <- 0.3 + 0.5 * base$x1[1:15] - 0.4 * base$x2[1:15] + 0.3 * (f1_code[1:15] == 2) + 0.6 * (f1_code[1:15] == 3)
ys <- xb0 + rnorm(15)
cc <- as.numeric(runif(15) < 0.5)
d <- data.frame(lo = ifelse(ys > cc, cc, NA), hi = ifelse(ys > cc, NA, cc), x1 = base$x1[1:15], x2 = base$x2[1:15], f1 = f1_code[1:15],
                cluster_id = base$cluster_id[1:15], w = base$w[1:15])
add("ex_near", d)
edge <- do.call(rbind, blocks)
cat("edge cases:\n"); print(table(factor(edge$case, levels = unique(edge$case))))

# Files ------------------------------------------------------------------------
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ddir <- if (nzchar(refdir)) refdir else "validation/data"
dir.create(ddir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
lab <- c(mix_lo = "Lower bound, mixed rows (simulated)", mix_hi = "Upper bound, mixed rows (simulated)",
         cs_lo = "Lower bound, current status (simulated)", cs_hi = "Upper bound, current status (simulated)")
dta <- data.frame(mix_lo = haven::labelled(s$mix_lo, label = lab[["mix_lo"]]), mix_hi = haven::labelled(s$mix_hi, label = lab[["mix_hi"]]),
                  cs_lo = haven::labelled(s$cs_lo, label = lab[["cs_lo"]]), cs_hi = haven::labelled(s$cs_hi, label = lab[["cs_hi"]]),
                  x1 = base$x1, x2 = base$x2, f1 = haven::labelled(f1_code, labels = setNames(1:3, f1_levels), label = "Income group"),
                  cluster_id = base$cluster_id, w = haven::labelled(base$w, label = "Probability weight"))
haven::write_dta(dta, file.path(ddir, "sim_interval.dta"))
write_csv_lf(data.frame(mix_lo = num(s$mix_lo), mix_hi = num(s$mix_hi), cs_lo = num(s$cs_lo), cs_hi = num(s$cs_hi), x1 = num(base$x1),
                        x2 = num(base$x2), f1 = f1_levels[f1_code], cluster_id = base$cluster_id, w = num(base$w)),
             file.path(ddir, "sim_interval.csv"))
haven::write_dta(edge, file.path(ddir, "sim_interval_edge.dta"))
ec <- edge
for (v in c("lo", "hi", "x1", "x2", "x3", "xa", "xb", "xc", "w")) ec[[v]] <- num(ec[[v]])
write_csv_lf(ec, file.path(ddir, "sim_interval_edge.csv"))

# Read every file back ---------------------------------------------------------
same <- function(a, b) identical(is.na(a), is.na(b)) && identical(as.numeric(a[!is.na(a)]), as.numeric(b[!is.na(b)]))
bd <- haven::read_dta(file.path(ddir, "sim_interval.dta")); bc <- read.csv(file.path(ddir, "sim_interval.csv"))
ed <- haven::read_dta(file.path(ddir, "sim_interval_edge.dta")); ecr <- read.csv(file.path(ddir, "sim_interval_edge.csv"))
checks <- c(
  vapply(c("mix_lo", "mix_hi", "cs_lo", "cs_hi"), function(v) same(bd[[v]], s[[v]]) && same(bc[[v]], s[[v]]), TRUE),
  common = same(bd$x1, base$x1) && same(bd$x2, base$x2) && same(bd$w, base$w) && same(bd$cluster_id, base$cluster_id) &&
    identical(as.integer(bd$f1), f1_code) && same(bc$x1, base$x1) && identical(bc$f1, f1_levels[f1_code]),
  edge = all(vapply(c("lo", "hi", "x1", "x2", "x3", "xa", "xb", "xc", "w", "f1", "cluster_id", "row"),
                    function(v) same(ed[[v]], edge[[v]]) && same(ecr[[v]], edge[[v]]), TRUE)) && identical(as.character(ed$case), edge$case),
  csv_lf_only = !any(readBin(file.path(ddir, "sim_interval.csv"), "raw", 1e8) == as.raw(13)) &&
    !any(readBin(file.path(ddir, "sim_interval_edge.csv"), "raw", 1e8) == as.raw(13)),
  sim_tobit_omv_unchanged = identical(readBin("data/sim_tobit.omv", "raw", file.info("data/sim_tobit.omv")$size), sim_tobit_bytes))
cat("\nread-back checks:", sum(checks), "of", length(checks), "pass\n")
if (!all(checks)) { print(checks[!checks]); stop("A file does not read back exactly.") }
cat("Wrote", file.path(ddir, "sim_interval.{dta,csv}"), "and", file.path(ddir, "sim_interval_edge.{dta,csv}"), "\n")
validation_lib_check("Script 62")
