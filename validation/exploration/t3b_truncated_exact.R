# t3b_truncated_exact.R (exploration, Phase T3, after the owner's T3 approval)
#
# The verification of the exact existence check for truncated regression
# (limreg_truncated_exists(); TOBIT_SPEC.md, Section 1, "Existence of the
# truncated-regression MLE") on 12,000 new samples, and a likelihood profile
# in five cases without a maximum.
#
# Part 1, the samples. On the first n rows of sim_ols_pw (x1, x2, f1), y* =
# 0.3 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High + e, kept when y* is within
# the design's truncation limits (cut points from the expected share kept
# over all 2,000 rows, as t0_r_mc.R sets them). 12 designs x 1,000 samples:
#   1-4   normal e, truncated below: n 500 keeping 5%, n 1,000 keeping 5%,
#         n 500 keeping 10%, n 2,000 keeping 2%
#   5     normal e, truncated above, n 500 keeping 5%
#   6-7   normal e, truncated to a band: n 500 keeping 5% (the band's lower
#         end at the 95% point), n 500 keeping 30% between the 40% and 70%
#         points
#   8     normal e, truncated below, n 500 keeping 5%, weighted by w
#   9     lognormal e (exp(N(0, 1)) - exp(1/2)), truncated below, n 500
#         keeping 50%
#   10    t(3) e, truncated below, n 500 keeping 20%
#   11    uniform e on (-2, 2), truncated to a band, n 500 keeping 50%
#   12    normal e, truncated below, n 200 keeping 10%
# Replication r of design k uses set.seed(51061027 + 1000 (k - 1) + r), r <=
# 1,000 (51061028 to 51073027; TOBIT_SPEC.md, Section 4, "Seed blocks").
#
# For each full-rank sample, the check's verdict and an independent test of
# it on the likelihood itself. With no maximum, the supremum of the
# truncated-normal log likelihood is the boundary family's maximum (the
# t2 = 0 fit of the check, on the y scale); with a maximum, the maximum lies
# strictly above it. So the package's Newton fit (limreg_newton_truncated(),
# in the natural parameters and then in (b, ln sigma), up to 2,000 steps
# each, the check bypassed) is run and its log likelihood compared with the
# boundary's:
#   exists:    the fit stops at a stationary point (converged, or the
#              information singular with limreg_stationarity() <= 1e-6) and
#              its log likelihood exceeds the boundary's by more than 1e-9
#              relative;
#   no maximum: the fit's log likelihood does not exceed the boundary's by
#              more than 1e-9 relative.
#
# Part 2, the profiles: in five cases without a maximum (script 57's t_ln_x
# and t_beta_x, and the first three samples of part 1 whose check value
# exceeds 0.01), the log likelihood maximized over b at ln sigma = ln(SD of y)
# + 0, 1, ..., 5: it must rise at every step and stay below the boundary's
# supremum, the gap shrinking. (At + 6 the first run's inner Newton failed
# in three cases: with sigma some 400 SDs out, the terms log phi(z) and
# log P are each about 10^5 in size, and their difference is no longer
# accurate to the gap, about 10^-5.)
#
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# T3_OUT set to a folder outside the repository:
#   '--file=validation/exploration/t3b_truncated_exact.R'
# Writes  <T3_OUT>/t3b_samples.csv   one row per sample
#         <T3_OUT>/t3b_summary.csv   agreement by design
#         <T3_OUT>/t3b_profiles.csv  the five profiles

source("validation/r_validation_lib.R")
validation_lib_use("t3b_truncated_exact.R", c("pkgload", "haven"))
source("validation/mc_parallel.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("t3b_truncated_exact.R", c("pkgload", "haven"))
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
}

out <- Sys.getenv("T3_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
base <- read.csv("validation/data/sim_ols_pw.csv")
base$f1 <- factor(base$f1, levels = c("Low income", "Middle income", "High income"))
XA <- cbind(intercept = 1, x1 = base$x1, x2 = base$x2, mid = as.numeric(base$f1 == "Middle income"),
            high = as.numeric(base$f1 == "High income"))
bA <- c(0.3, 0.5, -0.4, 0.3, 0.6)
xbA <- drop(XA %*% bA)
# the cut c with the expected share above it p, for errors with survival function sf
cut_above <- function(p, sf) uniroot(function(cc) mean(sf(cc - xbA)) - p, c(-30, 30), tol = 1e-12)$root
sf_norm <- function(z) pnorm(z, lower.tail = FALSE)
sf_lnorm <- function(z) plnorm(z + exp(0.5), lower.tail = FALSE)
sf_t3 <- function(z) pt(z, 3, lower.tail = FALSE)
sf_unif <- function(z) punif(z, -2, 2, lower.tail = FALSE)
designs <- list(
  list(n = 500, err = "normal", L = cut_above(0.05, sf_norm), U = Inf, w = FALSE),
  list(n = 1000, err = "normal", L = cut_above(0.05, sf_norm), U = Inf, w = FALSE),
  list(n = 500, err = "normal", L = cut_above(0.10, sf_norm), U = Inf, w = FALSE),
  list(n = 2000, err = "normal", L = cut_above(0.02, sf_norm), U = Inf, w = FALSE),
  list(n = 500, err = "normal", L = -Inf, U = cut_above(0.95, sf_norm), w = FALSE),
  list(n = 500, err = "normal", L = cut_above(0.05, sf_norm), U = cut_above(0.002, sf_norm), w = FALSE),
  list(n = 500, err = "normal", L = cut_above(0.60, sf_norm), U = cut_above(0.30, sf_norm), w = FALSE),
  list(n = 500, err = "normal", L = cut_above(0.05, sf_norm), U = Inf, w = TRUE),
  list(n = 500, err = "lognormal", L = cut_above(0.50, sf_lnorm), U = Inf, w = FALSE),
  list(n = 500, err = "t3", L = cut_above(0.20, sf_t3), U = Inf, w = FALSE),
  list(n = 500, err = "uniform", L = cut_above(0.75, sf_unif), U = cut_above(0.25, sf_unif), w = FALSE),
  list(n = 200, err = "normal", L = cut_above(0.10, sf_norm), U = Inf, w = FALSE))
seed_of <- function(k) { force(k); function(r) 51061027 + 1000 * (k - 1) + r }

# the boundary family's maximum on the y scale: the check's log likelihood
# was fitted on d / mean(d) (one limit) or (y - L) / (U - L) (two)
boundary_ll <- function(ex, y, w, lim) {
  W <- sum(w)
  if (ex$condition == "one_limit") {
    d <- if (is.finite(lim[["lower"]])) y - lim[["lower"]] else lim[["upper"]] - y
    return(ex$ll_boundary - W * log(sum(w * d) / W))
  }
  ex$ll_boundary - W * log(lim[["upper"]] - lim[["lower"]])
}

rep_one <- function(r, k, dz) {
  X <- XA[1:dz$n, ]
  e <- switch(dz$err, normal = rnorm(dz$n), lognormal = exp(rnorm(dz$n)) - exp(0.5), t3 = rt(dz$n, 3),
              uniform = runif(dz$n, -2, 2))
  ys <- drop(X %*% bA) + e
  kp <- ys > dz$L & ys < dz$U
  Xk <- X[kp, , drop = FALSE]
  y <- ys[kp]
  w <- if (dz$w) base$w[1:dz$n][kp] else rep(1, sum(kp))
  row <- data.frame(design = k, replication = r, kept = sum(kp), full_rank = FALSE, check_value = NA_real_,
                    check_exists = NA, check_status = NA_character_, fit_status = NA_character_, fit_iterations = NA_integer_,
                    stationarity = NA_real_, ll_fit = NA_real_, ll_boundary = NA_real_, gap = NA_real_, verified = NA,
                    package_code = NA_character_)
  if (sum(kp) <= ncol(X) + 1 || qr(Xk)$rank < ncol(X)) return(list(samples = row))
  row$full_rank <- TRUE
  lim <- c(lower = dz$L, upper = dz$U)
  ex <- limreg_truncated_exists(Xk, y, w, lim)
  row$check_value <- ex$value
  row$check_exists <- ex$exists
  row$check_status <- ex$status
  rows <- limreg_rows(y, "truncated", lim, w)
  keys <- c(colnames(Xk), "lnsigma")
  nr <- limreg_newton_truncated(limreg_start(Xk, rows, keys), Xk, rows, 2000)
  row$fit_status <- nr$status
  row$fit_iterations <- nr$iterations
  row$stationarity <- limreg_stationarity(nr)
  row$ll_fit <- nr$ll
  row$ll_boundary <- boundary_ll(ex, y, w, lim)
  row$gap <- (nr$ll - row$ll_boundary) / abs(row$ll_boundary)
  stationary <- nr$status == "converged" || (nr$status == "singular" && row$stationarity <= 1e-6)
  row$verified <- if (isTRUE(ex$exists)) stationary && row$gap > 1e-9 else if (isFALSE(ex$exists)) row$gap <= 1e-9 else NA
  dd <- data.frame(y = y, x1 = Xk[, "x1"], x2 = Xk[, "x2"], f1 = base$f1[1:dz$n][kp], w = w)
  pk <- tryCatch(limreg_fit(dd, "y", c("x1", "x2"), "f1", "truncated", lower = if (is.finite(dz$L)) dz$L,
                            upper = if (is.finite(dz$U)) dz$U, seType = if (dz$w) "robust" else "oim", weights = if (dz$w) "w"),
                 raidermetrics_reject = function(err) err)
  row$package_code <- if (inherits(pk, "raidermetrics_reject")) pk$code else "ok"
  list(samples = row)
}

res <- list()
for (k in seq_along(designs)) {
  dz <- designs[[k]]
  fun <- function(r) rep_one(r, k, dz)
  o <- mc_run(1:1000, fun, seed = seed_of(k), setup = setup,
              export = c("XA", "bA", "base", "rep_one", "boundary_ll", "k", "dz"),
              script = sprintf("t3b design %d (n %d, %s errors, limits %.4g %.4g%s)", k, dz$n, dz$err, dz$L, dz$U,
                               if (dz$w) ", weighted" else ""))
  res[[k]] <- o$samples
}
S <- do.call(rbind, res)
fr <- S[S$full_rank, ]
summ <- do.call(rbind, lapply(split(fr, fr$design), function(x) data.frame(
  design = x$design[1], samples = 1000, full_rank = nrow(x), mean_kept = mean(x$kept),
  no_maximum = sum(x$check_exists %in% FALSE), check_failed = sum(is.na(x$check_exists)),
  verified = sum(x$verified %in% TRUE), not_verified = sum(x$verified %in% FALSE),
  information_singular = sum(x$package_code == "information_singular"),
  package_matches_check = sum((x$package_code == "truncated_no_maximum") == (x$check_exists %in% FALSE)),
  min_abs_value = min(abs(x$check_value)),
  max_gap_no_maximum = suppressWarnings(max(x$gap[x$check_exists %in% FALSE])),
  min_gap_exists = suppressWarnings(min(x$gap[x$check_exists %in% TRUE])))))
write.csv(S, file.path(out, "t3b_samples.csv"), row.names = FALSE)
write.csv(summ, file.path(out, "t3b_summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)
cat(sprintf("all designs: %d full-rank samples, %d without a maximum, %d verified, %d not verified, %d check failures\n",
            nrow(fr), sum(fr$check_exists %in% FALSE), sum(fr$verified %in% TRUE), sum(fr$verified %in% FALSE),
            sum(is.na(fr$check_exists))))

# ---- Part 2: the profiles ------------------------------------------------------
profile_case <- function(label, X, y, lim) {
  w <- rep(1, length(y))
  ex <- limreg_truncated_exists(X, y, w, lim)
  stopifnot(isFALSE(ex$exists))
  llb <- boundary_ll(ex, y, w, lim)
  rows <- limreg_rows(y, "truncated", lim, w)
  k <- ncol(X)
  b <- stats::lm.fit(X, y)$coefficients
  out <- NULL
  for (step in 0:5) {
    s <- log(stats::sd(y)) + step
    # maximize over b at fixed ln sigma: Newton on the b block, step-halving
    for (it in 1:500) {
      ev <- limreg_eval(c(b, s), X, rows)
      g <- ev$g[1:k]
      H <- ev$H[1:k, 1:k]
      d <- solve(H, g)
      if (sum(g * d) < 1e-22) break
      t <- 1
      while (limreg_loglik(c(b + t * d, s), X, rows) < ev$ll && t > 1e-12) t <- t / 2
      b <- b + t * d
    }
    ll <- limreg_eval(c(b, s), X, rows)$ll
    out <- rbind(out, data.frame(case = label, step = step, lnsigma = s, ll = ll, ll_boundary = llb, gap = llb - ll,
                                 newton_criterion = sum(g * d)))
  }
  out
}
e <- as.data.frame(haven::read_dta("validation/reference/stata_limreg_edge_behavior.dta"))
dr <- read.csv("validation/data/sim_truncated.csv")
dr$f1 <- factor(dr$f1, levels = levels(base$f1))
for (v in c("t_ln", "t_beta")) {
  x <- e[e$block == "draws" & e$quantity == v, ]
  dr[[v]] <- x$value[order(as.integer(x$term))]
}
Xr <- cbind(intercept = 1, x1 = dr$x1, x2 = dr$x2, mid = as.numeric(dr$f1 == "Middle income"), high = as.numeric(dr$f1 == "High income"))
prof <- rbind(profile_case("t_ln_x", Xr, dr$t_ln, c(lower = 250, upper = Inf)),
              profile_case("t_beta_x", Xr, dr$t_beta, c(lower = 250, upper = 1000)))
picks <- head(fr[fr$check_exists %in% FALSE & fr$check_value > 0.01, ], 3)
for (i in seq_len(nrow(picks))) {
  k <- picks$design[i]
  r <- picks$replication[i]
  dz <- designs[[k]]
  set.seed(seed_of(k)(r))
  X <- XA[1:dz$n, ]
  e2 <- switch(dz$err, normal = rnorm(dz$n), lognormal = exp(rnorm(dz$n)) - exp(0.5), t3 = rt(dz$n, 3), uniform = runif(dz$n, -2, 2))
  ys <- drop(X %*% bA) + e2
  kp <- ys > dz$L & ys < dz$U
  prof <- rbind(prof, profile_case(sprintf("design %d replication %d", k, r), X[kp, ], ys[kp], c(lower = dz$L, upper = dz$U)))
}
write.csv(prof, file.path(out, "t3b_profiles.csv"), row.names = FALSE)
print(prof, row.names = FALSE, digits = 10)
ok <- tapply(seq_len(nrow(prof)), prof$case, function(i) all(diff(prof$ll[i]) > 0) && all(prof$gap[i] > 0) && all(diff(prof$gap[i]) < 0))
print(ok)
cat(sprintf("wall time %.1f s\n", as.numeric(Sys.time() - t_start, units = "secs")))
