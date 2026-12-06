# 86_coverage_mc_terms.R
#
# The coverage Monte Carlo of 1.1.0's conditional marginal effects and their
# differences (INTERACTIONS_SPEC.md, Section 9.4; Plan S7), run in parallel
# by validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in parallel"). Run from
# the repository root, pinned to the performance cores at high priority, with
# CLAUDE.md's Rterm command and '--file=validation/86_coverage_mc_terms.R'.
# Unpinned, the same script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/86_coverage_mc_terms.R
#
# 500 replications of each design. Each replication draws n = 500 rows in
# G = 50 clusters of 10: a cluster effect c_g ~ N(0, 1); x1 = 0.5 c_g + N(0, 1);
# z = 0.3 x1 + N(0, 1); a factor f (A, B, C) with probabilities 0.4, 0.3,
# 0.3; a probability weight w ~ U(0.5, 3); and the outcome from the true
# model given the covariates (independent across rows), in the draw order
# c, x1, z, f, w, the outcome:
#   k 1  logit, covariate moderator:  eta = -0.3 + 0.8 x1 + 0.5 z + 0.6 x1 z
#   k 2  logit, factor moderator:     eta = -0.2 + 0.7 x1 + 0.4 [B] - 0.3 [C]
#                                           + 0.5 x1 [B] - 0.6 x1 [C]
#   k 3  Poisson, covariate moderator: ln mu = 0.2 + 0.3 x1 + 0.2 z + 0.25 x1 z
#   k 4  Poisson, factor moderator:   ln mu = 0.3 + 0.3 x1 + 0.2 [B] - 0.2 [C]
#                                           + 0.25 x1 [B] - 0.3 x1 [C]
# Each design is fitted five ways, every SE type the two analyses offer and
# weights: oim, robust, cluster (on the 50 clusters), and weighted by w with
# robust and with cluster SEs (pw_robust, pw_cluster; weights need robust or
# cluster SEs in both analyses).
# Seeds: replication r of design k uses set.seed(86100000 + 1000 (k - 1) + r),
# set by mc_run().
# The items (95% intervals): the conditional effect of x1 (Section 3.6) at
# the moderator's three default values (z: its weighted mean and one weighted
# SD either side, Section 3.6's s; f: its three levels), and the two
# differences, each value against the first (Section 3.7). The target of
# each is its true value: the same quantity with the true coefficients, on
# the replication's own rows and weights at the same moderator values,
#   CME(u0) = sum_i w_i m'(eta_i(u0)) d eta_i(u0) / d x1 / sum_i w_i,
# m' = p (1 - p) (logit) or mu (Poisson), and the differences of those.
# Two implementations, sharing no code:
#   package    binreg_fit() and countreg_fit() from this repository's R/
#              (pkgload), with modelTerms, cme and cmeDiff
#   reference  validation/terms_r_lib.R (the design from the term list, the
#              logit by tm_bern_fit(), the Poisson by tm_cnt_fit() of
#              validation/count_r_lib.R, the variances by tm_ml_vcov(), the
#              margins by tm_item_cov() and tm_item_diff() with numDeriv's
#              delta method), written independently of the module (R2 rules)
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator; a fit that fails in one and not the
# other is a failure. Nominal coverage is reported, not required. The script
# stops after writing its outputs if any of these fails.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   86_coverage_mc_terms_indicators.csv  one row per replication, fit and
#                                        item: both indicators
#   86_coverage_mc_terms_summary.csv     coverage by design, fit and item
#   86_coverage_mc_terms_failures.csv    failed fits, by implementation
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder. RAIDERMETRICS_MC_WORKERS sets the number of
# workers (8 by default); the outputs do not depend on it.
# Validation-only dependencies: pkgload and numDeriv, from the R validation
# library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 86", c("pkgload", "numDeriv"))
source("validation/mc_parallel.R")
source("validation/count_r_lib.R")
source("validation/terms_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 86", c("pkgload", "numDeriv"))
  source("validation/count_r_lib.R")
  source("validation/terms_r_lib.R")
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
t_start <- Sys.time()

designs <- data.frame(k = 1:4, family = c("logit", "logit", "poisson", "poisson"), moderator = c("z", "f", "z", "f"),
                      stringsAsFactors = FALSE)
fits <- c("oim", "robust", "cluster", "pw_robust", "pw_cluster")
items <- c("cme_at1", "cme_at2", "cme_at3", "dif_at2vs1", "dif_at3vs1")
# the true coefficients, named by the reference's columns
truth_b <- list(
  `1` = c(`_cons` = -0.3, x1 = 0.8, z = 0.5, `c.x1#c.z` = 0.6),
  `2` = c(`_cons` = -0.2, x1 = 0.7, `2.f` = 0.4, `3.f` = -0.3, `2.f#c.x1` = 0.5, `3.f#c.x1` = -0.6),
  `3` = c(`_cons` = 0.2, x1 = 0.3, z = 0.2, `c.x1#c.z` = 0.25),
  `4` = c(`_cons` = 0.3, x1 = 0.3, `2.f` = 0.2, `3.f` = -0.2, `2.f#c.x1` = 0.25, `3.f#c.x1` = -0.3))
ref_terms <- list(z = c("x1", "z", "c.x1#c.z"), f = c("x1", "i.f", "i.f#c.x1"))
f_levels <- c("A", "B", "C")

draw <- function(des) {
  n <- 500
  g <- rep(seq_len(50), each = 10)
  cg <- rnorm(50)
  x1 <- 0.5 * cg[g] + rnorm(n)
  z <- 0.3 * x1 + rnorm(n)
  fcode <- findInterval(runif(n), c(0.4, 0.7)) + 1L
  w <- runif(n, 0.5, 3)
  d <- data.frame(cluster_id = g, x1 = x1, z = z, fcode = fcode, f = factor(f_levels[fcode], levels = f_levels), w = w)
  b <- truth_b[[as.character(des$k)]]
  eta <- if (des$moderator == "z") {
    b[["_cons"]] + b[["x1"]] * x1 + b[["z"]] * z + b[["c.x1#c.z"]] * x1 * z
  } else {
    fb <- as.numeric(fcode == 2); fc <- as.numeric(fcode == 3)
    b[["_cons"]] + b[["x1"]] * x1 + b[["2.f"]] * fb + b[["3.f"]] * fc + b[["2.f#c.x1"]] * x1 * fb + b[["3.f#c.x1"]] * x1 * fc
  }
  d$y <- if (des$family == "logit") rbinom(n, 1, plogis(eta)) else rpois(n, exp(eta))
  d
}

# The moderator's values of a fit: z's defaults (weighted by w in the
# weighted fits), or f's levels (as their codes)
mod_values <- function(d, des, wtd) {
  if (des$moderator == "f") return(1:3)
  tm_moderator(d$z, if (wtd) d$w else rep(1, nrow(d)))
}

# The true values of the items, from the true coefficients on the rows and
# weights of the fit
true_items <- function(d, des, wtd, vals) {
  spec <- tm_spec(ref_terms[[des$moderator]], transform(d, f = fcode))
  b <- truth_b[[as.character(des$k)]]
  w <- if (wtd) d$w else rep(1, nrow(d))
  cme <- vapply(vals, function(u0) {
    st <- tm_set(tm_state(spec, transform(d, f = fcode)), des$moderator, u0)
    X <- tm_X(spec, st)[, names(b), drop = FALSE]
    D <- tm_D(spec, st, "x1")[, names(b), drop = FALSE]
    eta <- drop(X %*% b)
    mp <- if (des$family == "logit") plogis(eta) * (1 - plogis(eta)) else exp(eta)
    sum(w * mp * drop(D %*% b)) / sum(w)
  }, 0)
  c(cme, cme[2] - cme[1], cme[3] - cme[1])
}

# The reference's intervals: est +- z(0.975) se, in the items' order
ref_ci <- function(d, des, fit) {
  wtd <- startsWith(fit, "pw_")
  se <- sub("^pw_", "", fit)
  dd <- transform(d, f = fcode)
  spec <- tm_spec(ref_terms[[des$moderator]], dd)
  st <- tm_state(spec, dd)
  X <- tm_X(spec, st)
  keep <- tm_ident(spec, X)$keep
  X <- X[, keep, drop = FALSE]
  w <- if (wtd) d$w else rep(1, nrow(d))
  if (des$family == "logit") {
    f <- tm_bern_fit(X, d$y, w, "logit")
    m <- tm_bern_model(spec, keep, w, "logit")
  } else {
    f <- tm_cnt_fit(X, d$y, rep(0, nrow(d)), w, "poisson")
    m <- tm_cnt_model(spec, keep, w, rep(0, nrow(d)))
  }
  V <- tm_ml_vcov(f$Hi, f$S, se, d$cluster_id)
  vals <- mod_values(d, des, wtd)
  a <- lapply(seq_along(vals), function(j) tm_item_cov(m, tm_set(st, des$moderator, vals[j]), "x1", "x1", paste0("at", j)))
  its <- c(a, list(tm_item_diff(a[[2]], a[[1]], "x1", "at2vs1"), tm_item_diff(a[[3]], a[[1]], "x1", "at3vs1")))
  bl <- tm_block(m, f$th, V, its)
  s <- sqrt(diag(bl$V))
  q <- qnorm(0.975)
  list(lower = bl$est - q * s, upper = bl$est + q * s, est = bl$est, vals = vals)
}

# The package's intervals, in the items' order
pkg_ci <- function(d, des, fit) {
  wtd <- startsWith(fit, "pw_")
  se <- sub("^pw_", "", fit)
  covs <- if (des$moderator == "z") c("x1", "z") else "x1"
  factors <- if (des$moderator == "f") "f" else character(0)
  terms <- c(as.list(c(covs, factors)), list(c("x1", des$moderator)))
  a <- list(d, "y", covs, factors, seType = se, cluster = if (se == "cluster") "cluster_id", weights = if (wtd) "w",
            modelTerms = terms, cme = list(focal = "x1", moderator = des$moderator), cmeDiff = TRUE)
  f <- if (des$family == "logit") do.call(binreg_fit, c(a, list(link = "logit"))) else
    do.call(countreg_fit, c(a, list(model = "poisson")))
  cm <- f$cme
  df <- f$cme_diff
  list(lower = c(cm$lower, df$lower), upper = c(cm$upper, df$upper), est = c(cm$estimate, df$estimate),
       vals = if (des$moderator == "z") cm$at_value else seq_len(nrow(cm)))
}

rep_one <- function(r, des) {
  d <- draw(des)
  ind <- list()
  gap <- list()
  fails <- list()
  for (fit in fits) {
    p <- tryCatch(pkg_ci(d, des, fit), error = function(e) e)
    q <- tryCatch(ref_ci(d, des, fit), error = function(e) e)
    if (inherits(p, "error") || inherits(q, "error")) {
      fails[[length(fails) + 1]] <- data.frame(k = des$k, rep = r, fit = fit,
                                               who = c(if (inherits(p, "error")) "package", if (inherits(q, "error")) "reference"),
                                               message = c(if (inherits(p, "error")) conditionMessage(p), if (inherits(q, "error")) conditionMessage(q)))
      next
    }
    tv <- true_items(d, des, startsWith(fit, "pw_"), q$vals)
    ind[[length(ind) + 1]] <- data.frame(
      k = des$k, family = des$family, moderator = des$moderator, rep = r, fit = fit, item = items,
      pkg = as.integer(p$lower <= tv & tv <= p$upper), ref = as.integer(q$lower <= tv & tv <= q$upper),
      stringsAsFactors = FALSE)
    rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
    gap[[length(gap) + 1]] <- data.frame(k = des$k, rep = r, fit = fit, bounds = rel(c(p$lower, p$upper), c(q$lower, q$upper)),
                                         values = rel(p$vals, q$vals))
  }
  list(indicators = do.call(rbind, ind), gaps = do.call(rbind, gap),
       failures = if (length(fails)) do.call(rbind, fails) else
         data.frame(k = integer(0), rep = integer(0), fit = character(0), who = character(0), message = character(0)))
}

res <- list()
for (k in designs$k) {
  des <- designs[k, ]
  fun <- function(r) rep_one(r, des)
  seed_k <- (function(kk) { force(kk); function(r) 86100000 + 1000 * (kk - 1) + r })(k)
  res[[k]] <- mc_run(seq_len(R), fun, seed = seed_k, setup = setup,
                     export = c("des", "draw", "mod_values", "true_items", "ref_ci", "pkg_ci", "rep_one", "fits", "items",
                                "truth_b", "ref_terms", "f_levels"),
                     script = "Script 86")
  cat(sprintf("design %d (%s, %s) done\n", k, des$family, des$moderator))
}
ind <- do.call(rbind, lapply(res, `[[`, "indicators"))
fails <- do.call(rbind, lapply(res, `[[`, "failures"))

# The pass condition
ind_bad <- ind[ind$pkg != ind$ref, ]
fkey <- function(x) paste(x$k, x$rep, x$fit)
fail_asym <- if (nrow(fails)) {
  fp <- fkey(fails[fails$who == "package", ]); fr <- fkey(fails[fails$who == "reference", ])
  c(setdiff(fp, fr), setdiff(fr, fp))
} else character(0)

# The summary
summ <- aggregate(cbind(pkg, ref) ~ k + family + moderator + fit + item, data = ind, FUN = mean)
names(summ)[6:7] <- c("pkg_coverage", "ref_coverage")
summ <- summ[order(summ$k, match(summ$fit, fits), match(summ$item, items)), ]

dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(outdir, "86_coverage_mc_terms_indicators.csv"))
write_csv_lf(summ, file.path(outdir, "86_coverage_mc_terms_summary.csv"))
write_csv_lf(fails, file.path(outdir, "86_coverage_mc_terms_failures.csv"))

gaps <- do.call(rbind, lapply(res, `[[`, "gaps"))
cat(sprintf("\n%d replications per design: %d indicators (%d disagree), %d failed fits (%d in one implementation only)\n",
            R, nrow(ind), nrow(ind_bad), nrow(fails), length(fail_asym)))
cat(sprintf("largest relative difference between the implementations: interval bounds %.2e, moderator values %.2e\n",
            max(gaps$bounds), max(gaps$values)))
cat("\ncoverage by design and fit (package; the reference's is the same where they agree):\n")
print(stats::reshape(summ[, c("k", "family", "moderator", "fit", "item", "pkg_coverage")], idvar = c("k", "family", "moderator", "fit"),
                     timevar = "item", direction = "wide"), row.names = FALSE)
validation_lib_check("Script 86")
cat(sprintf("wall time %.1f s; wrote 3 files in %s\n", as.numeric(Sys.time() - t_start, units = "secs"), outdir))
if (nrow(ind_bad) > 0 || length(fail_asym) > 0) stop("Script 86: the package and the reference disagree (above)")
