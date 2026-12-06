# i0_r_existence.R (exploration, Phase I0)
#
# The verification of the proposed exact existence rule for interval
# regression (TOBIT_SPEC.md, Section 6, "I0 result") on 12,000 samples:
# 12 designs x 1,000. For each sample with a full-rank design:
#   rule         i0_rule(): the existence program (limreg_existence() with
#                its objective's +1 counted only when some row is a point),
#                then, when every row is a half-line, the derivative in
#                h = 1/sigma at the boundary sigma -> infinity
#   independent  i0_indep(): a Newton fit on the R reference's likelihood
#                (limreg_r_lib.R) with ln sigma free both ways, judged on the
#                likelihood's suprema at sigma -> 0 (0 without a point) and
#                sigma -> infinity (glm()'s probit, with half-lines only)
#   package      the package as it stands: its step 0
#                (limreg_no_uncensored()), its program (limreg_existence()),
#                its Newton (limreg_newton(), 300 steps)
#   survreg      survival::survreg(..., type = "interval2") at its defaults
# Disagreements are refitted with 20,000 Newton steps, with optim()'s BFGS on
# (b, ln sigma), and with the package's Newton at 2,000 steps, and their
# profile likelihood (maximized over b at ln sigma = -6, -4, ..., 8) is
# recorded; they are listed.
#
# The designs, on the first n rows of sim_ols_pw (x1, x2, f1, w): y* = 0.3 +
# 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High + e, e ~ N(0, 1) unless stated;
# predictors x1 and x2, with f1 where marked:
#   1   six bands, cuts -0.5, 0, 0.5, 1, 1.5 (open below and above), n 8
#   2   the same bands, n 15, with f1
#   3   three bands, cuts -1 and 1, n 15
#   4   current status: one cut per row, c ~ N(0.6, 1), y* <= c or y* > c,
#       n 12
#   5   current status as 4, n 25, with f1
#   6   current status with nearly one cut, c = 0.6 + 0.05 N(0, 1), n 200
#   7   current status with the cut 0 or 1 at random, n 15
#   8   mixed rows as i0_r_data.R's (15% points, 40% intervals of width
#       U(0.5, 3), 22.5% left-open, 22.5% right-open), n 8
#   9   intervals only, of width U(0, 4) holding y*, n 8
#   10  current status as 4, n 15, weighted by w
#   11  three bands, cuts 0 and 1.2, with f1, High's mean raised by 1.5, n 24
#   12  current status, c ~ N(0.3, 1), the intercept only, n 8
# Replication r of design k uses set.seed(51361027 + 1000 (k - 1) + r), r <=
# 1,000 (51361028 to 51373027; TOBIT_SPEC.md, Section 4, "Seed blocks").
#
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# I0_OUT set to a folder outside the repository:
#   '--file=validation/exploration/i0_r_existence.R'
# Writes  <I0_OUT>/i0_exist_samples.csv  one row per sample
#         <I0_OUT>/i0_exist_summary.csv  verdicts by design
#         <I0_OUT>/i0_exist_disagree.csv the disagreements, refitted
#         <I0_OUT>/i0_exist_fail.dta     up to 3 samples per design and
#                                        code the rule rejects, for Stata
#                                        (i0_stata_fail.do)
# Validation-only dependencies: pkgload, haven, lpSolve (validation library);
# survival (R's own).

source("validation/r_validation_lib.R")
validation_lib_use("i0_r_existence.R", c("pkgload", "haven", "lpSolve"))
source("validation/mc_parallel.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE))
source("validation/limreg_r_lib.R")
source("validation/exploration/i0_lib.R")
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("i0_r_existence.R", c("pkgload", "haven", "lpSolve"))
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  source("validation/limreg_r_lib.R")
  source("validation/exploration/i0_lib.R")
}

out <- Sys.getenv("I0_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
base <- read.csv("validation/data/sim_ols_pw.csv")
lev <- c("Low income", "Middle income", "High income")
base$fi <- match(base$f1, lev)
stopifnot(!anyNA(base$fi))

designs <- data.frame(k = 1:12, n = c(8, 15, 15, 12, 25, 200, 15, 8, 8, 15, 24, 8),
                      f1 = c(FALSE, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE))

bands <- function(ys, cuts) {
  i <- findInterval(ys, cuts)
  lo <- ifelse(i == 0, NA, cuts[pmax(i, 1)])
  hi <- ifelse(i == length(cuts), NA, cuts[pmin(i + 1, length(cuts))])
  list(lo = lo, hi = hi)
}
status <- function(ys, cc) list(lo = ifelse(ys > cc, cc, NA), hi = ifelse(ys > cc, NA, cc))

draw <- function(k) {
  n <- designs$n[k]
  d <- base[seq_len(n), ]
  xb <- 0.3 + 0.5 * d$x1 - 0.4 * d$x2 + 0.3 * (d$fi == 2) + 0.6 * (d$fi == 3) + if (k == 11) 1.5 * (d$fi == 3) else 0
  ys <- xb + rnorm(n)
  b <- switch(as.character(k),
    "1" = bands(ys, c(-0.5, 0, 0.5, 1, 1.5)), "2" = bands(ys, c(-0.5, 0, 0.5, 1, 1.5)), "3" = bands(ys, c(-1, 1)),
    "4" = status(ys, rnorm(n, 0.6, 1)), "5" = status(ys, rnorm(n, 0.6, 1)), "6" = status(ys, 0.6 + 0.05 * rnorm(n)),
    "7" = status(ys, as.numeric(runif(n) < 0.5)),
    "8" = {
      v <- runif(n); wid <- runif(n, 0.5, 3); pos <- runif(n); ext <- runif(n, 0, 1.5)
      ty <- ifelse(v < 0.15, 1, ifelse(v < 0.55, 2, ifelse(v < 0.775, 3, 4)))
      list(lo = ifelse(ty == 1, ys, ifelse(ty == 2, ys - pos * wid, ifelse(ty == 3, NA, ys - ext))),
           hi = ifelse(ty == 1, ys, ifelse(ty == 2, ys - pos * wid + wid, ifelse(ty == 3, ys + ext, NA))))
    },
    "9" = { wid <- runif(n, 0, 4); pos <- runif(n); list(lo = ys - pos * wid, hi = ys - pos * wid + wid) },
    "10" = status(ys, rnorm(n, 0.6, 1)), "11" = bands(ys, c(0, 1.2)), "12" = status(ys, rnorm(n, 0.3, 1)))
  X <- if (k == 12) cbind(intercept = rep(1, n)) else cbind(intercept = 1, "cov:x1" = d$x1, "cov:x2" = d$x2)
  if (designs$f1[k]) X <- cbind(X, "fac:2:f1:2" = as.numeric(d$fi == 2), "fac:2:f1:3" = as.numeric(d$fi == 3))
  w <- if (k == 10) d$w else rep(1, n)
  list(X = X, lo = b$lo, hi = b$hi, w = w, fi = d$fi, x1 = d$x1, x2 = d$x2)
}

one <- function(r, k) {
  s <- draw(k)
  rows <- i0_rows(s$lo, s$hi, s$w)
  kind <- i0_kind(rows)
  base_row <- data.frame(design = k, rep = r, n = nrow(s$X), n_point = sum(kind == "point"), n_interval = sum(kind == "interval"),
                         n_left = sum(kind == "left"), n_right = sum(kind == "right"))
  full <- qr(s$X)$rank == ncol(s$X)
  # a level whose rows are all open on one side
  lev_open <- NA
  if (designs$f1[k]) {
    lev_open <- any(vapply(1:3, function(l) { kk <- kind[s$fi == l]; length(kk) > 0 && (all(kk == "left") || all(kk == "right")) }, logical(1)))
  }
  if (!full) {
    res <- cbind(base_row, full_rank = FALSE, level_open = lev_open, rule = NA, code = "rank_deficient", lp = NA, d_h = NA, D_rel = NA,
                 indep = NA, indep_reason = NA, indep_ll = NA, indep_s = NA, indep_maxb = NA, ll_probit = NA,
                 pkg_step0 = NA, pkg_program = NA, pkg_newton = NA, pkg_ll = NA, pkg_s = NA,
                 sv_status = NA, sv_message = NA, sv_ll = NA, sv_s = NA, sv_maxb = NA)
    return(list(samples = res, fail = data.frame()))
  }
  ru <- i0_rule(s$X, rows)
  ind <- i0_indep(s$X, rows)
  s0 <- tryCatch({ limreg_no_uncensored(rows, "y"); "passes" }, raidermetrics_reject = function(e) e$code)
  pf <- tryCatch(i0_pkg_fit(s$X, rows), error = function(e) list(status = "error", ll = NA_real_, theta = NA_real_))
  sv <- i0_survreg(s$X, rows)
  res <- cbind(base_row, full_rank = TRUE, level_open = lev_open, rule = ru$exists, code = ru$code, lp = ru$lp, d_h = ru$d_h,
               D_rel = ru$D_rel, indep = ind$exists, indep_reason = ind$reason, indep_ll = ind$ll, indep_s = ind$s,
               indep_maxb = ind$maxb, ll_probit = ind$ll_probit, pkg_step0 = s0, pkg_program = ru$pkg_code, pkg_newton = pf$status,
               pkg_ll = pf$ll, pkg_s = tail(pf$theta, 1), sv_status = sv$status,
               sv_message = substr(paste0(sv$message, sv$warnings), 1, 120), sv_ll = sv$ll, sv_s = sv$s, sv_maxb = sv$maxb)
  fail <- data.frame()
  if (!ru$exists) fail <- data.frame(design = k, rep = r, code = ru$code, lo = s$lo, hi = s$hi, x1 = s$x1, x2 = s$x2, f1 = s$fi, w = s$w)
  list(samples = res, fail = fail)
}

reps <- 1:1000
res <- list()
for (k in designs$k) {
  t0 <- Sys.time()
  res[[k]] <- mc_run(reps, function(r) one(r, k), seed = function(r) 51361027 + 1000 * (k - 1) + r, setup = setup,
                     export = c("designs", "base", "bands", "status", "draw", "one", "k"), script = "i0_r_existence.R")
  cat(sprintf("design %d: %.1f s\n", k, as.numeric(Sys.time() - t0, units = "secs")))
}
samples <- do.call(rbind, lapply(res, `[[`, "samples"))
fails <- do.call(rbind, lapply(res, `[[`, "fail"))
write.csv(samples, file.path(out, "i0_exist_samples.csv"), row.names = FALSE)

fr <- samples[samples$full_rank, ]
summ <- do.call(rbind, lapply(split(fr, fr$design), function(d) data.frame(
  design = d$design[1], full_rank = nrow(d), exists = sum(d$rule), no_maximum = sum(!d$rule),
  sigma_zero = sum(d$code == "sigma_zero"), sigma_infinite = sum(d$code == "sigma_infinite"),
  separation = sum(grepl("^separation", d$code)), perfect_fit = sum(d$code == "perfect_fit"),
  agree = sum(d$rule == d$indep), level_open = sum(d$level_open, na.rm = TRUE),
  level_open_rejected = sum(d$level_open & !d$rule, na.rm = TRUE),
  pkg_step0_rejects = sum(d$pkg_step0 != "passes"), pkg_step0_wrong = sum(d$pkg_step0 != "passes" & d$rule),
  pkg_program_wrong = sum(d$pkg_program != "exists" & d$rule),
  pkg_converged_no_max = sum(d$pkg_newton == "converged" & !d$rule),
  pkg_failed_with_max = sum(d$pkg_newton != "converged" & d$rule),
  sv_ok_no_max = sum(d$sv_status == "ok" & !d$rule), sv_flag_no_max = sum(d$sv_status != "ok" & !d$rule),
  sv_flag_with_max = sum(d$sv_status != "ok" & d$rule))))
write.csv(summ, file.path(out, "i0_exist_summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)

# disagreements: refit with 20,000 Newton steps and with BFGS
dis <- fr[fr$rule != fr$indep, ]
cat(sprintf("disagreements: %d of %d full-rank samples\n", nrow(dis), nrow(fr)))
dd <- list()
for (i in seq_len(nrow(dis))) {
  k <- dis$design[i]; r <- dis$rep[i]
  set.seed(51361027 + 1000 * (k - 1) + r)
  s <- draw(k)
  rows <- i0_rows(s$lo, s$hi, s$w)
  long <- i0_indep(s$X, rows, maxit = 20000)
  f0 <- i0_ref_fit(s$X, rows, maxit = 1)
  bf <- optim(f0$th, function(th) -lim_eval(th, s$X, rows)$ll, function(th) -lim_eval(th, s$X, rows)$g, method = "BFGS",
              control = list(maxit = 20000, reltol = 1e-15))
  # the profile: the log likelihood maximized over b at fixed ln sigma, and
  # the package's Newton with 2,000 steps
  sg <- c(-6, -4, -3, -2, -1, 0, 1, 2, 3, 4, 6, 8)
  prof <- vapply(sg, function(s0) -optim(f0$th[1:ncol(s$X)], function(b) -lim_eval(c(b, s0), s$X, rows)$ll, method = "BFGS",
                                           control = list(maxit = 10000, reltol = 1e-15))$value, numeric(1))
  pk <- i0_pkg_fit(s$X, rows, maxIter = 2000)
  dd[[i]] <- data.frame(dis[i, c("design", "rep", "code", "lp", "D_rel", "indep_reason", "indep_ll", "indep_s")],
                        long_reason = long$reason, long_ll = long$ll, long_s = long$s, long_steps = long$steps,
                        bfgs_ll = -bf$value, bfgs_s = bf$par[length(bf$par)], bfgs_conv = bf$convergence,
                        profile_max_ln_sigma = sg[which.max(prof)], profile_max_ll = max(prof),
                        profile_end_ll = prof[length(prof)], ll_probit = long$ll_probit,
                        pkg2000_status = pk$status, pkg2000_ll = pk$ll, pkg2000_s = tail(pk$theta, 1),
                        pkg2000_stationarity = limreg_stationarity(pk$nr))
}
if (length(dd)) {
  dd <- do.call(rbind, dd)
  write.csv(dd, file.path(out, "i0_exist_disagree.csv"), row.names = FALSE)
  print(dd, row.names = FALSE)
}

# up to 3 rejected samples per design and code, for Stata
if (nrow(fails)) {
  key <- paste(fails$design, fails$code)
  first <- unlist(lapply(split(seq_len(nrow(fails)), key), function(i) {
    reps_in <- unique(fails$rep[i])[1:min(3, length(unique(fails$rep[i])))]
    i[fails$rep[i] %in% reps_in]
  }))
  fx <- fails[sort(first), ]
  fx$sample <- as.integer(factor(paste(fx$design, fx$rep), levels = unique(paste(fx$design, fx$rep))))
  haven::write_dta(fx, file.path(out, "i0_exist_fail.dta"))
  cat(sprintf("samples written for Stata: %d\n", max(fx$sample)))
}
cat(sprintf("wall time %.1f s\n", as.numeric(Sys.time() - t_start, units = "secs")))
validation_lib_check("i0_r_existence.R")
