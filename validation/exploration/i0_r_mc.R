# i0_r_mc.R (exploration, Phase I0)
#
# A short Monte Carlo of interval regression's confidence intervals and of
# the proposed existence rule (TOBIT_SPEC.md, Section 6, "I0 result"), run
# in parallel by validation/mc_parallel.R. 500 replications per design:
#   A  sim_tobit's generator with fresh draws (script 56's design: y* = a +
#      2.0 x1 - 1.6 x2 + 1.2 Middle + 2.4 High + sigma (0.5 a_g + sqrt(0.75)
#      u), a = 4.000325159466, sigma = 7.032071931968, on sim_ols_pw's 2,000
#      rows and 40 clusters), observed in sim_tobit's bands {<= 0}, (0, 3],
#      (3, 6], (6, 10], (10, 15), {>= 15}; fits with model-based, robust,
#      clustered and weighted clustered (w) SEs. The errors share a cluster
#      component, so the model-based and robust intervals of x2 (which varies
#      by cluster) and the intercept are expected to under-cover, as in
#      script 61's design A
#   B  the same design on the first 100 rows, with independent errors
#      (sigma u); model-based and robust SEs; the rule run first
#   C  current status on the first 500 rows: y* as B, each row's cut c ~
#      N(5, 8^2), observed only as y* <= c or y* > c; model-based and robust
#      SEs; the rule run first
# Each fit by the package's engine (i0_pkg_fit(), i0_pkg_vcov()) and by the
# R reference (limreg_r_lib.R's lim_fit(), lim_vcov()); indicators: whether
# each 95% interval covers the true coefficient or ln sigma, by both.
# Seeds: design A set.seed(51461027 + r), B 51561027 + r, C 51661027 + r,
# r <= 500 (TOBIT_SPEC.md, Section 4, "Seed blocks").
#
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# I0_OUT set to a folder outside the repository:
#   '--file=validation/exploration/i0_r_mc.R'
# Writes  <I0_OUT>/i0_mc_indicators.csv  one row per replication, fit and term
#         <I0_OUT>/i0_mc_summary.csv     coverage by design, fit and term;
#                                        the rule's rejections
# Validation-only dependencies: pkgload, lpSolve (validation library).

source("validation/r_validation_lib.R")
validation_lib_use("i0_r_mc.R", c("pkgload", "lpSolve"))
source("validation/mc_parallel.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE))
source("validation/limreg_r_lib.R")
source("validation/exploration/i0_lib.R")
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("i0_r_mc.R", c("pkgload", "lpSolve"))
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  source("validation/limreg_r_lib.R")
  source("validation/exploration/i0_lib.R")
}

out <- Sys.getenv("I0_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
base <- read.csv("validation/data/sim_ols_pw.csv")
lev <- c("Low income", "Middle income", "High income")
fi <- match(base$f1, lev)
stopifnot(!anyNA(fi), nrow(base) == 2000)
XA <- cbind(intercept = 1, "cov:x1" = base$x1, "cov:x2" = base$x2, "fac:2:f1:2" = as.numeric(fi == 2),
            "fac:2:f1:3" = as.numeric(fi == 3))
a_t <- 4.000325159466
sigma_t <- 7.032071931968
beta <- c(a_t, 2.0, -1.6, 1.2, 2.4)
truth <- c(beta, log(sigma_t))
keys <- c(colnames(XA), "lnsigma")
G <- sort(unique(base$cluster_id))
gi <- match(base$cluster_id, G)
bands <- function(y) {
  lo <- ifelse(y <= 0, NA, ifelse(y >= 15, 15, ifelse(y <= 3, 0, ifelse(y <= 6, 3, ifelse(y <= 10, 6, 10)))))
  hi <- ifelse(y <= 0, 0, ifelse(y >= 15, NA, ifelse(y <= 3, 3, ifelse(y <= 6, 6, ifelse(y <= 10, 10, 15)))))
  list(lo = lo, hi = hi)
}
zc <- qnorm(0.975)

cover <- function(design, r, fit_name, th, V) {
  se <- sqrt(pmax(diag(V), 0))
  data.frame(design = design, rep = r, fit = fit_name, term = keys, estimate = unname(th), se = unname(se),
             cover = abs(unname(th) - truth) <= zc * unname(se))
}

one <- function(r, design) {
  n <- switch(design, A = 2000, B = 100, C = 500)
  X <- XA[seq_len(n), , drop = FALSE]
  mu <- drop(X %*% beta)
  if (design == "A") {
    ag <- rnorm(length(G))
    u <- rnorm(n)
    ys <- mu + sigma_t * (0.5 * ag[gi] + sqrt(0.75) * u)
  } else {
    ys <- mu + sigma_t * rnorm(n)
  }
  if (design == "C") {
    cc <- rnorm(n, 5, 8)
    lo <- ifelse(ys > cc, cc, NA)
    hi <- ifelse(ys > cc, NA, cc)
  } else {
    b <- bands(ys)
    lo <- b$lo
    hi <- b$hi
  }
  fits <- switch(design, A = c("oim", "robust", "cluster", "pw_cluster"), B = c("oim", "robust"), C = c("oim", "robust"))
  rule_row <- data.frame(design = design, rep = r, rule = NA, code = NA_character_)
  ind <- list()
  if (design != "A") {
    ru <- i0_rule(X, i0_rows(lo, hi))
    rule_row$rule <- ru$exists
    rule_row$code <- ru$code
    if (!ru$exists) return(list(indicators = data.frame(), rules = rule_row))
  }
  for (fn in fits) {
    w <- if (fn == "pw_cluster") base$w[seq_len(n)] else rep(1, n)
    rows <- i0_rows(lo, hi, w)
    se_type <- switch(fn, oim = "oim", robust = "robust", cluster = "cluster", pw_cluster = "cluster")
    cl <- base$cluster_id[seq_len(n)]
    pf <- i0_pkg_fit(X, rows)
    if (pf$status != "converged") {
      ind[[length(ind) + 1]] <- data.frame(design = design, rep = r, fit = fn, term = keys, estimate = NA, se = NA, cover = NA,
                                           estimate_ref = NA, se_ref = NA, cover_ref = NA, status = pf$status)
      next
    }
    Vp <- i0_pkg_vcov(pf, se_type, cl)
    rf <- lim_fit(X, rows)
    Vr <- lim_vcov(rf, se_type, cl)
    cp <- cover(design, r, fn, pf$theta, Vp)
    cr <- cover(design, r, fn, rf$th, Vr)
    cp$estimate_ref <- cr$estimate
    cp$se_ref <- cr$se
    cp$cover_ref <- cr$cover
    cp$status <- if (rf$converged) "converged" else "ref_not_converged"
    ind[[length(ind) + 1]] <- cp
  }
  list(indicators = do.call(rbind, ind), rules = rule_row)
}

res <- list()
for (d in c("A", "B", "C")) {
  t0 <- Sys.time()
  sb <- switch(d, A = 51461027, B = 51561027, C = 51661027)
  res[[d]] <- mc_run(1:500, function(r) one(r, d), seed = function(r) sb + r, setup = setup,
                     export = c("base", "XA", "a_t", "sigma_t", "beta", "truth", "keys", "G", "gi", "bands", "zc", "cover", "one", "d", "sb"),
                     script = "i0_r_mc.R")
  cat(sprintf("design %s: %.1f s\n", d, as.numeric(Sys.time() - t0, units = "secs")))
}
ind <- do.call(rbind, lapply(res, `[[`, "indicators"))
rules <- do.call(rbind, lapply(res, `[[`, "rules"))
write.csv(ind, file.path(out, "i0_mc_indicators.csv"), row.names = FALSE)
ok <- ind[!is.na(ind$cover), ]
summ <- aggregate(cbind(cover = ok$cover, cover_ref = ok$cover_ref) ~ design + fit + term, data = ok, FUN = mean)
cnt <- aggregate(cbind(n = ok$cover) ~ design + fit + term, data = ok, FUN = length)
summ <- merge(summ, cnt)
agree <- aggregate(cbind(agree = ok$cover == ok$cover_ref) ~ design + fit, data = ok, FUN = sum)
write.csv(summ, file.path(out, "i0_mc_summary.csv"), row.names = FALSE)
print(summ[order(summ$design, summ$fit, summ$term), ], row.names = FALSE, digits = 4)
print(agree, row.names = FALSE)
cat(sprintf("indicators: %d; package and reference agree on %d; fits not converged: %d\n", nrow(ok), sum(ok$cover == ok$cover_ref),
            sum(is.na(ind$cover)) / length(keys)))
cat("the rule in designs B and C:\n")
print(table(rules$design, rules$code, useNA = "ifany"))
cat(sprintf("wall time %.1f s\n", as.numeric(Sys.time() - t_start, units = "secs")))
validation_lib_check("i0_r_mc.R")
