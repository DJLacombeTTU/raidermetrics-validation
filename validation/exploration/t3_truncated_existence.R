# t3_truncated_existence.R (exploration, Phase T3)
#
# The calibration of limreg_fit()'s after-fit existence rule for truncated
# regression with predictors (TOBIT_SPEC.md, Section 1, "Existence", rule
# step 2), on T0's design B samples: the first n rows of sim_ols_pw (x1, x2,
# f1), y* = 0.3 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High + e, e ~ N(0, 1),
# kept when y* > c, c set so that 50%, 20% or 5% of rows are kept on average;
# n = 500 and 2,000. The seeds are T0's (48361027 + 1000 (k - 1) + r, k = 5
# to 10, t0_r_mc.R's design B), so the samples are exactly T0's.
#
# The yardstick: an exact condition, derived here (T3) and not in the
# specification. In t1_i = x_i'b / sigma^2 and t2 = -1 / (2 sigma^2) the
# truncated normal is an exponential family with natural parameters linear
# in (gamma, t2), gamma = b / sigma^2, so its log likelihood is concave in
# (gamma, t2) on t2 < 0. Its supremum is approached at t2 -> 0 (sigma ->
# infinity), where the model tends to an exponential regression on y - c
# with rate lambda_i = x_i'g linear in x (gamma = -g), whenever the score in
# t2 at that regression's maximum is not negative. Exponential regression's
# log likelihood, sum_i log lambda_i - lambda_i (y_i - c), is concave and
# has a maximum for full-rank data, so: the MLE exists if and only if
#   sum_i (y_i - c)^2 < sum_i 2 / lambda_i^2
# at that maximum (E (y - c)^2 = 2 / lambda^2 under the exponential). With
# the intercept only it is del Castillo's CV < 1. Computed here by Newton on
# g, with step-halving keeping every lambda_i > 0.
#
# For each sample: the yardstick's verdict and its margin; the package's
# verdict (limreg_fit(): truncated_no_maximum or a fit), with the fit's
# status, iterations and sigma over the outcome's SD; and the reference's
# lim_fit() verdict (validation/limreg_r_lib.R, diverged or not converged).
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# T3_OUT set to a folder outside the repository:
#   '--file=validation/exploration/t3_truncated_existence.R'
# Run at T3, before the owner's approval made the exact condition the primary
# check (TOBIT_SPEC.md, Section 0, "Settled at the T3 approval"); rerun with
# today's package, its pkg_* columns give the exact check's verdicts, and
# t3b_truncated_exact.R is the verification of record.
# Writes  <T3_OUT>/t3_truncated_existence.csv          one row per sample
#         <T3_OUT>/t3_truncated_existence_summary.csv  agreement by design

source("validation/r_validation_lib.R")
validation_lib_use("t3_truncated_existence.R", c("pkgload"))
source("validation/mc_parallel.R")
source("validation/limreg_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("t3_truncated_existence.R", c("pkgload"))
  source("validation/limreg_r_lib.R")
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}

out <- Sys.getenv("T3_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
base <- read.csv("validation/data/sim_ols_pw.csv")
base$f1 <- factor(base$f1, levels = c("Low income", "Middle income", "High income"))
XA <- cbind(`(Intercept)` = 1, x1 = base$x1, x2 = base$x2, f12 = as.numeric(base$f1 == "Middle income"),
            f13 = as.numeric(base$f1 == "High income"))
bA <- c(0.3, 0.5, -0.4, 0.3, 0.6)
xbA <- drop(XA %*% bA)
cut_for <- function(p) uniroot(function(cc) mean(pnorm(cc - xbA, lower.tail = FALSE)) - p, c(-10, 10), tol = 1e-12)$root
cuts <- c(`0.5` = cut_for(0.5), `0.2` = cut_for(0.2), `0.05` = cut_for(0.05))
seed_of <- function(k) { force(k); function(r) 48361027 + 1000 * (k - 1) + r }

# The yardstick: exponential regression on u = y - c, rate X g
exp_reg_exists <- function(X, u) {
  g <- c(1 / mean(u), rep(0, ncol(X) - 1))
  ll <- function(g) { lam <- drop(X %*% g); if (any(lam <= 0)) -Inf else sum(log(lam) - lam * u) }
  for (it in 1:200) {
    lam <- drop(X %*% g)
    sc <- colSums(X * (1 / lam - u))
    H <- crossprod(X, X / lam^2)
    d <- solve(H, sc)
    if (sum(sc * d) < 1e-24) break
    t <- 1
    while (ll(g + t * d) < ll(g) - 1e-12 * abs(ll(g)) && t > 1e-12) t <- t / 2
    g <- g + t * d
  }
  lam <- drop(X %*% g)
  margin <- (sum(u^2) - sum(2 / lam^2)) / sum(u^2)
  list(exists = margin < 0, margin = margin, steps = it)
}

rep_B <- function(r, nn, keep, cc) {
  X <- XA[1:nn, ]
  ys <- drop(X %*% bA) + rnorm(nn)
  kp <- ys > cc
  d <- data.frame(y = ys[kp], x1 = base$x1[1:nn][kp], x2 = base$x2[1:nn][kp], f1 = base$f1[1:nn][kp])
  Xk <- X[kp, , drop = FALSE]
  ok_rank <- qr(Xk)$rank == ncol(Xk)
  row <- data.frame(replication = r, n = nn, keep = keep, kept = sum(kp), full_rank = ok_rank,
                    exact_exists = NA, exact_margin = NA_real_, pkg_code = NA_character_, pkg_status = NA_character_,
                    pkg_iterations = NA_integer_, pkg_ratio = NA_real_, ref_exists = NA)
  if (!ok_rank) return(list(B = row))
  ex <- exp_reg_exists(Xk, d$y - cc)
  row$exact_exists <- ex$exists
  row$exact_margin <- ex$margin
  res <- tryCatch(limreg_fit(d, "y", c("x1", "x2"), "f1", "truncated", lower = cc),
                  raidermetrics_reject = function(e) e)
  if (inherits(res, "raidermetrics_reject")) {
    row$pkg_code <- res$code
    dg <- res$data$diagnostics
    if (!is.null(dg)) { row$pkg_status <- if (is.null(dg$status)) NA else dg$status; row$pkg_ratio <- dg$value }
  } else {
    row$pkg_code <- "ok"
    row$pkg_status <- res$fit$status
    row$pkg_iterations <- res$fit$iterations
    row$pkg_ratio <- res$fit$existence$value
  }
  f <- lim_fit(Xk, lim_rows(d$y, "truncated", cc, NULL), maxit = 400)
  row$ref_exists <- f$converged && !f$diverged
  list(B = row)
}

designs <- expand.grid(n = c(500, 2000), keep = c(0.5, 0.2, 0.05))
res <- list()
for (i in seq_len(nrow(designs))) {
  k <- 4 + i
  nn <- designs$n[i]; keep <- designs$keep[i]; cc <- cuts[[as.character(keep)]]
  fun <- function(r) rep_B(r, nn, keep, cc)
  o <- mc_run(1:500, fun, seed = seed_of(k), setup = setup,
              export = c("XA", "bA", "base", "rep_B", "exp_reg_exists", "nn", "keep", "cc"),
              script = sprintf("t3_truncated_existence design B%d (n %d, keep %.2f)", k, nn, keep))
  res[[i]] <- o$B
}
B <- do.call(rbind, res)
fr <- B[B$full_rank, ]
fr$pkg_exists <- fr$pkg_code == "ok"
summ <- do.call(rbind, lapply(split(fr, list(fr$n, fr$keep)), function(x) data.frame(
  n = x$n[1], keep = x$keep[1], full_rank = nrow(x), exact_none = sum(!x$exact_exists),
  pkg_none = sum(x$pkg_code == "truncated_no_maximum"), pkg_other = sum(!(x$pkg_code %in% c("ok", "truncated_no_maximum"))),
  pkg_agrees = sum(x$pkg_exists == x$exact_exists), ref_agrees = sum(x$ref_exists == x$exact_exists),
  min_margin_exists = suppressWarnings(min(abs(x$exact_margin[x$exact_exists]))),
  min_margin_none = suppressWarnings(min(x$exact_margin[!x$exact_exists])),
  max_ratio_fit = suppressWarnings(max(x$pkg_ratio[x$pkg_exists])),
  min_ratio_none = suppressWarnings(min(x$pkg_ratio[x$pkg_code == "truncated_no_maximum"])))))
write.csv(B, file.path(out, "t3_truncated_existence.csv"), row.names = FALSE)
write.csv(summ, file.path(out, "t3_truncated_existence_summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)
cat(sprintf("wall time %.1f s\n", as.numeric(Sys.time() - t_start, units = "secs")))
