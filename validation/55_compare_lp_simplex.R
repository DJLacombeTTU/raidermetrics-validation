# 55_compare_lp_simplex.R
#
# The package's simplex, lp_cone_support() (R/lp_simplex.R), against lpSolve
# (COUNT_SPEC.md, Section 9, Z1, step 6, the separation search). Run from the
# repository root, pinned to the performance cores at high priority, with
# CLAUDE.md's Rterm command ("Common commands", "Run test_local(), and any
# long R script, pinned") and '--file=validation/55_compare_lp_simplex.R';
# it takes about 70 minutes pinned. Unpinned, the same script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/55_compare_lp_simplex.R
#
# The problem, for every zero of a data set: max z'd subject to z'd <= 0 for
# every positive count and -1 <= d_l <= 1, on the inflation design scaled as
# countreg_zi_separation() scales it (each column divided by its largest
# absolute value). The data sets, all with n = 2,000:
#   design A   script 54's 500 replications (set.seed(46261027 + r)), with
#              its inflation design (1, x2, x4, Middle, High); replication
#              463 had a dual pivot element of rounding size (R/lp_simplex.R)
#   design B   script 54's 500 replications (set.seed(46761027 + r)), whose
#              zeros and inflation design (1, x2, Middle, High) the links and
#              SE types share;
#   random     1,000 problems of the same shape (set.seed(47561027 + p),
#              p = 1..1000): x ~ N(0, s^2), s on [0.5, 3]; f1 with three
#              levels of random shares; the zeros from a logit index that
#              cycles through four kinds: like design B (a slope in x on
#              [0, 1.5] and level effects), zeros in the middle of x (few or
#              no separated zeros), a steep slope (many), and zeros at random.
# Agreement, per data set:
#   objective    every zero's maximum, under the decision rule (relative 1e-6,
#                absolute 1e-8 where lpSolve's value is below 1e-6 in
#                magnitude; CONVENTIONS.md, Section 7);
#   feasibility  the same zeros separated (maximum above 1e-8), so the same
#                answer to whether a separating direction exists;
#   the package's maximizing points lie in the polytope (z'd <= 1e-9 for the
#                positive counts, |d_l| <= 1 + 1e-9).
# Pass condition: agreement on every data set; the script stops otherwise.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   55_compare_lp_simplex.csv   one row per data set: its source and number,
#                               the kind (random problems), the numbers of
#                               zeros and positive counts, the zeros
#                               separated by each solver, the largest
#                               difference in the maximum (absolute, and
#                               relative where lpSolve's value is at least
#                               1e-6), the largest z'd over the positive
#                               counts, and whether everything agrees
# Validation-only dependencies: pkgload and lpSolve, from the R validation
# library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 55", c("pkgload", "lpSolve"))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
lp_cone_support <- raidermetrics:::lp_cone_support

t_start <- Sys.time()
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
n <- 2000

lpsolve_support <- function(Zp, c) {
  k <- ncol(Zp)
  A <- rbind(cbind(Zp, -Zp), cbind(diag(k), -diag(k)), cbind(-diag(k), diag(k)))
  s <- lpSolve::lp("max", c(c, -c), A, rep("<=", nrow(A)), c(rep(0, nrow(Zp)), rep(1, 2 * k)))
  if (s$status != 0) stop("lpSolve status ", s$status)
  s$objval
}
rows <- list()
compare <- function(source, id, kind, Z, zero) {
  sc <- apply(abs(Z), 2, max)
  sc[!(sc > 0)] <- 1
  Zs <- sweep(Z, 2, sc, "/")
  Zp <- Zs[!zero, , drop = FALSE]
  Z0 <- Zs[zero, , drop = FALSE]
  pk <- lp_cone_support(Zp, Z0)
  ref <- vapply(seq_len(nrow(Z0)), function(i) lpsolve_support(Zp, Z0[i, ]), 0)
  small <- abs(ref) < 1e-6
  ok_obj <- ifelse(small, abs(pk$h - ref) <= 1e-8, abs(pk$h - ref) <= 1e-6 * abs(ref))
  feas <- max(Zp %*% t(pk$d))
  ok <- all(ok_obj) && identical(pk$h > 1e-8, ref > 1e-8) && feas <= 1e-9 && max(abs(pk$d)) <= 1 + 1e-9
  rows[[length(rows) + 1]] <<- data.frame(source = source, id = id, kind = kind, zeros = nrow(Z0), positives = nrow(Zp),
                                          separated_pkg = sum(pk$h > 1e-8), separated_lpsolve = sum(ref > 1e-8),
                                          max_abs_diff = max(abs(pk$h - ref)),
                                          max_rel_diff = if (any(!small)) max(abs(pk$h - ref)[!small] / abs(ref[!small])) else NA_real_,
                                          max_positive_zd = feas, agree = ok)
}

# Script 54's design B
f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv")
stopifnot(nrow(base) == n)
base$f1 <- factor(base$f1, levels = f1_levels)
f1c <- as.integer(base$f1)
eta0 <- -2.934827518208 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * (f1c == 2) + 0.6 * (f1c == 3)
pi_true <- plogis(-1.2 + 0.6 * base$x2 - 0.5 * (f1c == 3))
ZB <- cbind(1, base$x2, as.numeric(f1c == 2), as.numeric(f1c == 3))

# Script 54's design A (its weighted fits drop no row: every weight is
# positive)
G <- length(unique(base$cluster_id))
for (r in 1:500) {
  set.seed(46261027 + r)
  months <- sample.int(31, n, replace = TRUE) + 5L
  a_g <- rnorm(G)
  V <- runif(n)
  U <- runif(n)
  y <- ifelse(V < pi_true, 0, qpois(U, months * exp(eta0) * exp(0.3 * a_g[base$cluster_id] - 0.045)))
  c3 <- rnorm(G)
  x3 <- c3[base$cluster_id] + rnorm(n)
  x4 <- rnorm(n)
  compare("design A", r, "", cbind(1, base$x2, x4, as.numeric(f1c == 2), as.numeric(f1c == 3)), y == 0)
  if (r %% 50 == 0) cat(sprintf("design A: %d of 500, %.1f min\n", r, as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}

for (r in 1:500) {
  set.seed(46761027 + r)
  months <- sample.int(31, n, replace = TRUE) + 5L
  V <- runif(n)
  g <- qgamma(runif(n), shape = 1, scale = 1)
  U <- runif(n)
  y <- ifelse(V < pi_true, 0, qpois(U, months * exp(eta0) * g))
  compare("design B", r, "", ZB, y == 0)
  if (r %% 50 == 0) cat(sprintf("design B: %d of 500, %.1f min\n", r, as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}

# The random problems
kinds <- c("like design B", "zeros in the middle", "steep slope", "zeros at random")
for (p in 1:1000) {
  set.seed(47561027 + p)
  kind <- (p - 1) %% 4 + 1
  x <- rnorm(n, 0, runif(1, 0.5, 3))
  f <- sample.int(3, n, replace = TRUE, prob = runif(3, 0.2, 1))
  lev <- rnorm(3)
  a <- runif(1, -2, 1)
  eta <- switch(kind,
    a + runif(1, 0, 1.5) * x + lev[f],
    runif(1, 0, 2) - runif(1, 0.5, 2) * x^2,
    a + runif(1, 2, 6) * x + 2 * lev[f],
    rep(qlogis(runif(1, 0.2, 0.8)), n))
  zero <- runif(n) < plogis(eta)
  if (all(zero) || !any(zero)) zero[1:2] <- c(TRUE, FALSE)
  compare("random", p, kinds[kind], cbind(1, x, as.numeric(f == 2), as.numeric(f == 3)), zero)
  if (p %% 100 == 0) cat(sprintf("random: %d of 1000, %.1f min\n", p, as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}

res <- do.call(rbind, rows)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
con <- file(file.path(outdir, "55_compare_lp_simplex.csv"), open = "wb")
utils::write.csv(res, con, row.names = FALSE)
close(con)
cat("\nby source and kind: data sets, with separated zeros, zeros separated (total), largest differences, agreement\n")
summ <- do.call(rbind, lapply(split(res, paste(res$source, res$kind)), function(x) {
  data.frame(source = x$source[1], kind = x$kind[1], sets = nrow(x), with_separation = sum(x$separated_lpsolve > 0),
             separated = sum(x$separated_lpsolve), max_abs_diff = max(x$max_abs_diff),
             max_rel_diff = suppressWarnings(max(x$max_rel_diff, na.rm = TRUE)), max_positive_zd = max(x$max_positive_zd),
             agree = sum(x$agree))
}))
print(summ, row.names = FALSE)
validation_lib_check("Script 55")
cat(sprintf("seconds %.0f\n", as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
if (!all(res$agree)) stop("The package's simplex and lpSolve disagree on ", sum(!res$agree), " data sets")
