# 99_coverage_mc_extensions.R
#
# The coverage Monte Carlo of 1.3.0's extensions (EXTENSIONS_SPEC.md, Section
# 7.5), run in parallel by validation/mc_parallel.R (CLAUDE.md, "Monte Carlo
# in parallel"): item 1, terms in the zero-inflation equation (phase Y3a),
# and item 2, products that vary across thresholds in the generalized ordered
# model (phase Y3b). Run from the repository root, pinned
# to the performance cores at high priority, with CLAUDE.md's Rterm command
# and '--file=validation/99_coverage_mc_extensions.R'. Unpinned, the same
# script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/99_coverage_mc_extensions.R
#
# Item 1: 500 replications of each of six designs, ZIP and ZINB (NB2, alpha =
# 0.5), each with an inflation product, an inflation square, or an IHS
# covariate in both equations (E1). Each replication draws n = 2,000 rows:
# x1 ~ N(0, 1); x2 ~ N(0, 1) (designs product and square) or x2 = sinh(N(0,
# 1)) (design ihs, so that asinh(x2) ~ N(0, 1)); f1 with three equiprobable
# levels 1, 2, 3, in the draw order x1, the normal behind x2, f1, then the
# counts and the structural zeros. The count equation is Y0's (A4,
# sim_count's slopes), with asinh(x2) in place of x2 in design ihs:
#   ln mu = 0.7 + 0.5 x1 - 0.4 t(x2) + 0.3 [f1 = 2] + 0.6 [f1 = 3]
# and the inflation equation (the logit of pi, the probability of a
# structural zero), Y0's moderate designs, calibrated there so that pi's
# 5th and 95th percentiles are 0.10 and 0.50:
#   product (Y0's D2):  -0.9552 + 0.3 x1 - 0.3 x2 + 0.5392 x1 x2
#   square (Y0's D1):   -2.1570 + 0.3 x1 + 0.5285 x1^2
#   ihs (Y0's D0, x2 as asinh(x2)): -1.0976 + 0.4719 x1 + 0.4719 asinh(x2)
# y is 0 with probability pi, otherwise the Poisson or NB2 count. Each
# replication is fitted with the true specification, model-based (oim) and
# robust standard errors, no exposure.
# Seeds: replication r of design k uses set.seed(99100000 + 1000 (k - 1) + r),
# set by mc_run().
# The items (95% intervals): every coefficient of both equations and, for
# ZINB, ln alpha; the AMEs of x1 and x2 on E(y) = (1 - pi) mu (x2 per unit
# of x2, through asinh's derivative in design ihs); and the conditional
# effects of x1 at x2 = -1 and 1 (x2 set in both equations). The target of
# each is its true value: the true parameter, or the same margin with the
# true parameters on the replication's own rows (Y0's convention, A4).
# Two implementations, sharing no code:
#   package    countreg_fit() from this repository's R/ (pkgload), with
#              zeroInflated, inflCovs, inflModelTerms, transforms and cme
#   reference  validation/zi_r_lib.R's likelihood and zi_fit() (both starts,
#              Newton on the analytic information) on columns scaled to unit
#              norm, the variances by zi_vcov(), the designs and margins by
#              validation/terms_r_lib.R (tm_spec(), tm_item_cov(), with
#              numDeriv's delta method), written independently of the
#              module (R2 rules)
#
# Item 2: 500 replications of one design, Y0's G1: the generalized ordered
# logit with x1 x x2 varying across thresholds and x1, x2 parallel, J = 5
# categories, n = 2,000 rows: x1 ~ N(0, 1), x2 ~ N(0, 1), f1 with three
# equiprobable levels, in that draw order, then y from one uniform per row.
# In gologit2's form P(y > j) = F(x'b + g_j x1 x2 + c_j), F the logistic, the
# true values are G1 fitted to sim_ordinal (n = 2,000) by terms_r_lib.R's
# tm_ord_fit(), rounded to four decimals (Y3b, y3b_work/g1_truth.R):
#   b: x1 0.4700, x2 -0.3989, [f1 = 2] 0.3942, [f1 = 3] 1.0723
#   g_j: 0.0884, 0.0198, 0.0184, -0.0419
#   c_j: 2.0345, 0.3653, -1.3655, -3.2021 (the thresholds kappa_j = -c_j)
# Adjacent indices cross only where |x1 x2| exceeds 24; a draw where they
# cross stops the replication (it would be a failure on both sides). Each
# replication is fitted with the true specification, model-based (oim) and
# robust standard errors. Seeds: set.seed(99106000 + r), design k = 7 in item
# 1's formula. The items (95% intervals): every coefficient (the parallel
# ones, the product's at each threshold), the thresholds, and the AME of x1
# on each category's probability, against the true parameters and the true
# AMEs on the replication's rows. The implementations:
#   package    ordreg_fit() with modelTerms and varyTerms
#   reference  terms_r_lib.R's tm_ord_fit() (Newton on the analytic
#              information), tm_ml_vcov(), tm_ord_model(), tm_item_cov()
#              and tm_block() (numDeriv's delta method), written
#              independently of the module (R2 rules)
#
# Pass condition (CONVENTIONS.md, Section 7), for each item: the package and the reference
# agree on every interval indicator; a fit that fails in one and not the
# other is a failure. Nominal coverage is reported, not required. The script
# stops after writing its outputs if either fails.
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   99_coverage_mc_zi_indicators.csv  one row per replication, fit and item:
#                                     both indicators
#   99_coverage_mc_zi_summary.csv     coverage by design, fit and item
#   99_coverage_mc_zi_failures.csv    failed fits, by implementation
#   99_coverage_mc_ord_indicators.csv, 99_coverage_mc_ord_summary.csv and
#   99_coverage_mc_ord_failures.csv   the same for item 2
# RAIDERMETRICS_99_PART runs one item only ("zi" or "ord"; both when unset).
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder. RAIDERMETRICS_MC_WORKERS sets the number of
# workers (8 by default); the outputs do not depend on it.
# Validation-only dependencies: pkgload and numDeriv, from the R validation
# library.

source("validation/r_validation_lib.R")
validation_lib_use("Script 99", c("pkgload", "numDeriv"))
source("validation/mc_parallel.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
source("validation/terms_r_lib.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("Script 99", c("pkgload", "numDeriv"))
  source("validation/count_r_lib.R")
  source("validation/zi_r_lib.R")
  source("validation/terms_r_lib.R")
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
}

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"
t_start <- Sys.time()
part <- Sys.getenv("RAIDERMETRICS_99_PART", "all")
if (!(part %in% c("all", "zi", "ord"))) stop("RAIDERMETRICS_99_PART must be zi or ord")
zi_run <- part %in% c("all", "zi")
fkey <- function(x) paste(x$k, x$rep, x$fit)

zi_designs <- data.frame(k = 1:6, model = rep(c("zip", "zinb"), each = 3), infl = rep(c("product", "square", "ihs"), 2),
                         stringsAsFactors = FALSE)
fits <- c("oim", "robust")
n_rows <- 2000
alpha_true <- 0.5
beta_true <- c(0.7, 0.5, -0.4, 0.3, 0.6)
gamma_true <- list(product = c(-0.9552, 0.3, -0.3, 0.5392), square = c(-2.1570, 0.3, 0.5285),
                   ihs = c(-1.0976, 0.4719, 0.4719))
cme_at <- c(-1, 1)
# Each design's terms as the reference names them (terms_r_lib.R; ihsx2 is
# asinh(x2)), and the module's arguments
ref_terms <- list(
  product = list(c = c("x1", "x2", "i.f1"), z = c("x1", "x2", "c.x1#c.x2")),
  square = list(c = c("x1", "x2", "i.f1"), z = c("x1", "c.x1#c.x1")),
  ihs = list(c = c("x1", "ihsx2", "i.f1"), z = c("x1", "ihsx2")))
ref_tvars <- list(ihsx2 = list(base = "x2", fn = "ihs"))
pkg_args <- list(
  product = list(inflCovs = c("x1", "x2"), inflModelTerms = list("x1", "x2", c("x1", "x2"))),
  square = list(inflCovs = "x1", inflModelTerms = list("x1", c("x1", "x1"))),
  ihs = list(inflCovs = c("x1", "x2"), transforms = list(x2 = "ihs")))
# The items, in this order: the coefficients (count, inflation, ln alpha),
# then the margins
coef_items <- function(des) {
  zc <- switch(des$infl, product = c("x1", "x2", "x1x2"), square = c("x1", "x1sq"), ihs = c("x1", "ihsx2"))
  c(paste0("b_", c("cons", "x1", if (des$infl == "ihs") "ihsx2" else "x2", "f1_2", "f1_3")),
    paste0("g_", c("cons", zc)), if (des$model == "zinb") "lnalpha")
}
margin_items <- c("ame_x1", "ame_x2", "cme_x1_at1", "cme_x1_at2")

draw <- function(des) {
  n <- n_rows
  x1 <- rnorm(n)
  u <- rnorm(n)
  x2 <- if (des$infl == "ihs") sinh(u) else u
  f1 <- sample.int(3, n, replace = TRUE)
  t2 <- if (des$infl == "ihs") asinh(x2) else x2
  mu <- exp(beta_true[1] + beta_true[2] * x1 + beta_true[3] * t2 + beta_true[4] * (f1 == 2) + beta_true[5] * (f1 == 3))
  g <- gamma_true[[des$infl]]
  zeta <- switch(des$infl, product = g[1] + g[2] * x1 + g[3] * x2 + g[4] * x1 * x2,
                 square = g[1] + g[2] * x1 + g[3] * x1^2, ihs = g[1] + g[2] * x1 + g[3] * t2)
  pi <- plogis(zeta)
  ycount <- if (des$model == "zip") rpois(n, mu) else rnbinom(n, size = 1 / alpha_true, mu = mu)
  y <- ifelse(runif(n) < pi, 0, ycount)
  data.frame(y = y, x1 = x1, x2 = x2, f1 = f1)
}

# The true values of the items on the rows of a replication
true_items <- function(d, des) {
  g <- gamma_true[[des$infl]]
  cf <- c(beta_true, g, if (des$model == "zinb") log(alpha_true))
  ame <- function(x1, x2, v) {
    t2 <- if (des$infl == "ihs") asinh(x2) else x2
    dt2 <- if (des$infl == "ihs") 1 / sqrt(1 + x2^2) else 1
    mu <- exp(beta_true[1] + beta_true[2] * x1 + beta_true[3] * t2 + beta_true[4] * (d$f1 == 2) + beta_true[5] * (d$f1 == 3))
    zeta <- switch(des$infl, product = g[1] + g[2] * x1 + g[3] * x2 + g[4] * x1 * x2,
                   square = g[1] + g[2] * x1 + g[3] * x1^2, ihs = g[1] + g[2] * x1 + g[3] * t2)
    pi <- plogis(zeta)
    deta <- if (v == "x1") beta_true[2] else beta_true[3] * dt2
    dzeta <- switch(des$infl,
      product = if (v == "x1") g[2] + g[4] * x2 else g[3] + g[4] * x1,
      square = if (v == "x1") g[2] + 2 * g[3] * x1 else 0,
      ihs = if (v == "x1") g[2] else g[3] * dt2)
    mean((1 - pi) * mu * deta - pi * (1 - pi) * mu * dzeta)
  }
  n <- nrow(d)
  c(cf, ame(d$x1, d$x2, "x1"), ame(d$x1, d$x2, "x2"), ame(d$x1, rep(cme_at[1], n), "x1"), ame(d$x1, rep(cme_at[2], n), "x1"))
}

# The package's intervals, in the items' order
pkg_ci <- function(d, des, fit) {
  dd <- transform(d, f1 = factor(f1, levels = 1:3))
  a <- c(list(dd, "y", c("x1", "x2"), "f1", model = if (des$model == "zip") "poisson" else "nb2", seType = fit,
              zeroInflated = TRUE, cme = list(focal = "x1", moderator = "x2", values = cme_at)), pkg_args[[des$infl]])
  f <- do.call(countreg_fit, a)
  cf <- f$coefs
  lo <- cf$lower
  hi <- cf$upper
  if (des$model == "zinb") {
    la <- f$dispersion[f$dispersion$key == "lnalpha", ]
    lo <- c(lo, la$lower)
    hi <- c(hi, la$upper)
  }
  am <- f$ame[match(c("cov:x1", "cov:x2"), f$ame$key), ]
  cm <- f$cme
  stopifnot(nrow(cm) == 2, !any(cf$omitted), !any(am$omitted), !any(cm$omitted))
  list(lower = c(lo, am$lower, cm$lower), upper = c(hi, am$upper, cm$upper))
}

# The reference's intervals, in the items' order: est +- z(0.975) se
ref_fit <- function(d, des) {
  tr <- ref_terms[[des$infl]]
  spec <- tm_spec(tr$c, d, tvars = ref_tvars)
  specZ <- tm_spec(tr$z, d, tvars = ref_tvars)
  st <- tm_state_multi(list(spec, specZ), d)
  # the constant first, as the module orders its columns
  ordc <- function(s) c("_cons", setdiff(names(s$cols), "_cons"))
  X <- tm_X(spec, st)[, ordc(spec), drop = FALSE]
  Z <- tm_X(specZ, st)[, ordc(specZ), drop = FALSE]
  w <- rep(1, nrow(d))
  off <- rep(0, nrow(d))
  sx <- sqrt(colSums(X^2)); sz <- sqrt(colSums(Z^2))
  sp <- zi_spec(d$y, sweep(X, 2, sx, "/"), sweep(Z, 2, sz, "/"), off, w, des$model, "logit")
  f <- zi_fit(sp)
  if (f$status != "converged") stop("reference: not converged")
  s <- c(sx, sz, if (des$model == "zinb") 1)
  f$theta <- f$theta / s; f$Hi <- f$Hi / outer(s, s); f$S <- sweep(f$S, 2, s, "*")
  kx <- ncol(X); kz <- ncol(Z)
  m <- list(spec = spec, keep = colnames(X), w = w, eff_bases = union(spec$bases, specZ$bases),
            designs = function(st) list(X = tm_X(spec, st, colnames(X)), Z = tm_X(specZ, st, colnames(Z))),
            ders = function(st, v) list(X = tm_D(spec, st, v, colnames(X)), Z = tm_D(specZ, st, v, colnames(Z))),
            P = function(th, Xs) {
              mu <- exp(drop(Xs$X %*% th[seq_len(kx)])); p <- plogis(drop(Xs$Z %*% th[kx + seq_len(kz)]))
              matrix((1 - p) * mu, ncol = 1, dimnames = list(NULL, ""))
            },
            dP = function(th, Xs) {
              mu <- exp(drop(Xs$X %*% th[seq_len(kx)])); zt <- drop(Xs$Z %*% th[kx + seq_len(kz)])
              list(matrix((1 - plogis(zt)) * mu, ncol = 1), matrix(-dlogis(zt) * mu, ncol = 1))
            },
            idx = function(th, Xs, Ds) list(if (is.null(Ds$X)) NULL else drop(Ds$X %*% th[seq_len(kx)]),
                                            if (is.null(Ds$Z)) NULL else drop(Ds$Z %*% th[kx + seq_len(kz)])))
  its <- list(tm_item_cov(m, st, "x1", "x1"), tm_item_cov(m, st, "x2", "x2"),
              tm_item_cov(m, tm_set(st, "x2", cme_at[1]), "x1", "x1", "at1"),
              tm_item_cov(m, tm_set(st, "x2", cme_at[2]), "x1", "x1", "at2"))
  list(f = f, m = m, its = its)
}
ref_ci <- function(rf, fit) {
  V <- zi_vcov(rf$f, fit)
  bl <- tm_block(rf$m, rf$f$theta, V, rf$its)
  est <- c(rf$f$theta, bl$est)
  se <- c(sqrt(diag(V)), sqrt(diag(bl$V)))
  q <- qnorm(0.975)
  list(lower = est - q * se, upper = est + q * se)
}

rep_one <- function(r, des) {
  d <- draw(des)
  items <- c(coef_items(des), margin_items)
  tv <- true_items(d, des)
  ind <- list()
  gap <- list()
  fails <- list()
  rf <- tryCatch(ref_fit(d, des), error = function(e) e)
  for (fit in fits) {
    p <- tryCatch(pkg_ci(d, des, fit), error = function(e) e)
    q <- if (inherits(rf, "error")) rf else tryCatch(ref_ci(rf, fit), error = function(e) e)
    if (inherits(p, "error") || inherits(q, "error")) {
      fails[[length(fails) + 1]] <- data.frame(k = des$k, rep = r, fit = fit,
                                               who = c(if (inherits(p, "error")) "package", if (inherits(q, "error")) "reference"),
                                               message = c(if (inherits(p, "error")) conditionMessage(p), if (inherits(q, "error")) conditionMessage(q)))
      next
    }
    ind[[length(ind) + 1]] <- data.frame(
      k = des$k, model = des$model, infl = des$infl, rep = r, fit = fit, item = items,
      pkg = as.integer(p$lower <= tv & tv <= p$upper), ref = as.integer(q$lower <= tv & tv <= q$upper),
      stringsAsFactors = FALSE)
    gap[[length(gap) + 1]] <- data.frame(k = des$k, rep = r, fit = fit,
                                         bounds = max(abs(c(p$lower, p$upper) - c(q$lower, q$upper)) / pmax(abs(c(q$lower, q$upper)), 1e-300)))
  }
  list(indicators = do.call(rbind, ind), gaps = do.call(rbind, gap),
       failures = if (length(fails)) do.call(rbind, fails) else
         data.frame(k = integer(0), rep = integer(0), fit = character(0), who = character(0), message = character(0)))
}

exports <- c("des", "draw", "true_items", "pkg_ci", "ref_fit", "ref_ci", "rep_one", "fits", "n_rows", "alpha_true",
             "beta_true", "gamma_true", "cme_at", "ref_terms", "ref_tvars", "pkg_args", "coef_items", "margin_items")
zi_bad <- FALSE
if (zi_run) {
  res <- list()
  for (k in zi_designs$k) {
    des <- zi_designs[k, ]
    fun <- function(r) rep_one(r, des)
    seed_k <- (function(kk) { force(kk); function(r) 99100000 + 1000 * (kk - 1) + r })(k)
    res[[k]] <- mc_run(seq_len(R), fun, seed = seed_k, setup = setup, export = exports, script = "Script 99")
    cat(sprintf("design %d (%s, %s) done, %.1f s\n", k, des$model, des$infl, as.numeric(Sys.time() - t_start, units = "secs")))
  }
  ind <- do.call(rbind, lapply(res, `[[`, "indicators"))
  fails <- do.call(rbind, lapply(res, `[[`, "failures"))

  # The pass condition
  ind_bad <- ind[ind$pkg != ind$ref, ]
  fail_asym <- if (nrow(fails)) {
    fp <- fkey(fails[fails$who == "package", ]); fr <- fkey(fails[fails$who == "reference", ])
    c(setdiff(fp, fr), setdiff(fr, fp))
  } else character(0)

  # The summary
  summ <- aggregate(cbind(pkg, ref) ~ k + model + infl + fit + item, data = ind, FUN = mean)
  names(summ)[6:7] <- c("pkg_coverage", "ref_coverage")
  all_items <- unique(c(unlist(lapply(seq_len(nrow(zi_designs)), function(k) coef_items(zi_designs[k, ]))), margin_items))
  summ <- summ[order(summ$k, match(summ$fit, fits), match(summ$item, all_items)), ]
  nrep <- aggregate(rep ~ k + fit, data = ind[ind$item == "ame_x1", ], FUN = length)

  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  write_csv_lf(ind, file.path(outdir, "99_coverage_mc_zi_indicators.csv"))
  write_csv_lf(summ, file.path(outdir, "99_coverage_mc_zi_summary.csv"))
  write_csv_lf(fails, file.path(outdir, "99_coverage_mc_zi_failures.csv"))

  gaps <- do.call(rbind, lapply(res, `[[`, "gaps"))
  cat(sprintf("\n%d replications per design: %d indicators (%d disagree), %d failed fits (%d in one implementation only)\n",
              R, nrow(ind), nrow(ind_bad), nrow(fails), length(fail_asym)))
  cat(sprintf("largest relative difference between the implementations' interval bounds: %.2e\n", max(gaps$bounds)))
  cat("\nreplications with both fits, by design and SE type:\n")
  print(nrep, row.names = FALSE)
  cat("\ncoverage of the margins by design and fit (package; the reference's is the same where they agree):\n")
  sm <- summ[summ$item %in% margin_items, c("k", "model", "infl", "fit", "item", "pkg_coverage")]
  print(stats::reshape(sm, idvar = c("k", "model", "infl", "fit"), timevar = "item", direction = "wide"), row.names = FALSE)
  cat("\ncoverage of the coefficients by design and fit (package): smallest and largest over the coefficients\n")
  sc <- summ[!(summ$item %in% margin_items), ]
  print(aggregate(pkg_coverage ~ k + model + infl + fit, data = sc, FUN = function(v) c(min = min(v), max = max(v))), row.names = FALSE)
  zi_bad <- nrow(ind_bad) > 0 || length(fail_asym) > 0
}
# ------------------------------------------------- item 2 (phase Y3b)
# The generalized ordered logit with x1 x x2 varying and x1, x2 parallel (Y0's
# G1): ordreg_fit() with varyTerms against the reference's tm_ord_fit() and
# tm_ord_model() (terms_r_lib.R, gologit2's form P(y > j) = F(x'b + g_j x1 x2
# + c_j)), the margins by tm_item_cov() and tm_block()
ord_run <- part %in% c("all", "ord")
ord_bad <- FALSE
if (ord_run) {
  ord_k <- 7L
  ord_J <- 5L
  ord_b <- c(x1 = 0.4700, x2 = -0.3989, f1_2 = 0.3942, f1_3 = 1.0723)
  ord_g <- c(0.0884, 0.0198, 0.0184, -0.0419)
  ord_c <- c(2.0345, 0.3653, -1.3655, -3.2021)
  ord_items <- c(paste0("b_", names(ord_b)), paste0("g_x1x2_thr", 1:4), paste0("cut", 1:4), paste0("ame_x1_out", 1:ord_J))

  ord_index <- function(d) {
    lin <- ord_b[["x1"]] * d$x1 + ord_b[["x2"]] * d$x2 + ord_b[["f1_2"]] * (d$f1 == 2) + ord_b[["f1_3"]] * (d$f1 == 3)
    vapply(1:4, function(j) lin + ord_g[j] * d$x1 * d$x2 + ord_c[j], numeric(nrow(d)))
  }
  ord_draw <- function() {
    n <- n_rows
    d <- data.frame(x1 = rnorm(n), x2 = rnorm(n), f1 = sample.int(3, n, replace = TRUE))
    TH <- ord_index(d)
    if (any(TH[, 2:4] >= TH[, 1:3])) stop("the true probabilities cross")
    u <- runif(n)
    d$y <- 1L + as.integer(rowSums(u < plogis(TH)))
    d
  }
  # The true values: the parameters (the thresholds kappa_j = -c_j), and the
  # AME of x1 on each category with the true parameters on the replication's
  # rows
  ord_true <- function(d) {
    TH <- ord_index(d)
    f <- dlogis(TH)
    dth <- vapply(1:4, function(j) ord_b[["x1"]] + ord_g[j] * d$x2, numeric(nrow(d)))
    Fd <- cbind(0, f * dth, 0)
    ame <- colMeans(Fd[, 1:ord_J, drop = FALSE] - Fd[, 2:(ord_J + 1), drop = FALSE])
    c(ord_b, ord_g, -ord_c, ame)
  }
  ord_pkg <- function(d, fit) {
    dd <- transform(d, f1 = factor(f1, levels = 1:3))
    f <- ordreg_fit(dd, "y", c("x1", "x2"), "f1", modelTerms = list("x1", "x2", c("x1", "x2"), "f1"),
                    varyTerms = list(c("x1", "x2")), seType = fit)
    cf <- f$coefs
    stopifnot(!any(cf$omitted), nrow(f$thresholds) == 4)
    par <- cf[is.na(cf$threshold), ]
    vr <- cf[!is.na(cf$threshold), ]
    vr <- vr[order(vr$threshold), ]
    am <- f$ame[f$ame$term_key == "cov:x1", ]
    am <- am[order(am$outcome), ]
    stopifnot(nrow(par) == 4, nrow(vr) == 4, nrow(am) == ord_J, !any(am$omitted))
    list(lower = c(par$lower, vr$lower, f$thresholds$lower, am$lower), upper = c(par$upper, vr$upper, f$thresholds$upper, am$upper))
  }
  ord_ref_fit <- function(d) {
    spec <- tm_spec(c("x1", "x2", "c.x1#c.x2", "i.f1"), d, cons = FALSE)
    st <- tm_state(spec, d)
    Xall <- tm_X(spec, st)
    idn <- tm_ident(spec, cbind(Xall, `_cons` = 1))
    keep <- setdiff(idn$keep, "_cons")
    X <- Xall[, keep, drop = FALSE]
    w <- rep(1, nrow(d))
    f <- tm_ord_fit(X, d$y, w, "logit", po = FALSE, vary = "c.x1#c.x2")
    m <- tm_ord_model(spec, keep, w, "logit", f$mp)
    list(f = f, m = m, st = st)
  }
  ord_ref_ci <- function(rf, fit) {
    f <- rf$f
    V <- tm_ml_vcov(f$Hi, f$S, fit)
    M <- f$mp$M
    thf <- drop(M %*% f$th)
    names(thf) <- rownames(M)
    Vf <- M %*% V %*% t(M)
    dimnames(Vf) <- list(rownames(M), rownames(M))
    nm <- c("eq1:x1", "eq1:x2", "eq1:2.f1", "eq1:3.f1", paste0("eq", 1:4, ":c.x1#c.x2"))
    cn <- paste0("eq", 1:4, ":_cons")
    bl <- tm_block(rf$m, f$th, V, list(tm_item_cov(rf$m, rf$st, "x1", "x1")))
    q <- qnorm(0.975)
    est <- c(thf[nm], -thf[cn], bl$est)
    se <- c(sqrt(diag(Vf))[nm], sqrt(diag(Vf))[cn], sqrt(diag(bl$V)))
    list(lower = unname(est - q * se), upper = unname(est + q * se))
  }
  ord_rep <- function(r) {
    d <- ord_draw()
    tv <- ord_true(d)
    ind <- list()
    gap <- list()
    fails <- list()
    rf <- tryCatch(ord_ref_fit(d), error = function(e) e)
    for (fit in fits) {
      p <- tryCatch(ord_pkg(d, fit), error = function(e) e)
      q <- if (inherits(rf, "error")) rf else tryCatch(ord_ref_ci(rf, fit), error = function(e) e)
      if (inherits(p, "error") || inherits(q, "error")) {
        fails[[length(fails) + 1]] <- data.frame(k = ord_k, rep = r, fit = fit,
                                                 who = c(if (inherits(p, "error")) "package", if (inherits(q, "error")) "reference"),
                                                 message = c(if (inherits(p, "error")) conditionMessage(p), if (inherits(q, "error")) conditionMessage(q)))
        next
      }
      ind[[length(ind) + 1]] <- data.frame(k = ord_k, model = "genlogit", design = "g1", rep = r, fit = fit, item = ord_items,
                                           pkg = as.integer(p$lower <= tv & tv <= p$upper), ref = as.integer(q$lower <= tv & tv <= q$upper),
                                           stringsAsFactors = FALSE)
      gap[[length(gap) + 1]] <- data.frame(k = ord_k, rep = r, fit = fit,
                                           bounds = max(abs(c(p$lower, p$upper) - c(q$lower, q$upper)) / pmax(abs(c(q$lower, q$upper)), 1e-300)))
    }
    list(indicators = do.call(rbind, ind), gaps = do.call(rbind, gap),
         failures = if (length(fails)) do.call(rbind, fails) else
           data.frame(k = integer(0), rep = integer(0), fit = character(0), who = character(0), message = character(0)))
  }
  ord_exports <- c("ord_k", "ord_J", "ord_b", "ord_g", "ord_c", "ord_items", "ord_index", "ord_draw", "ord_true", "ord_pkg",
                   "ord_ref_fit", "ord_ref_ci", "ord_rep", "fits", "n_rows")
  ores <- mc_run(seq_len(R), ord_rep, seed = function(r) 99106000 + r, setup = setup, export = ord_exports, script = "Script 99")
  cat(sprintf("design %d (genlogit, g1) done, %.1f s\n", ord_k, as.numeric(Sys.time() - t_start, units = "secs")))
  oind <- ores$indicators
  ofails <- ores$failures
  oind_bad <- oind[oind$pkg != oind$ref, ]
  ofail_asym <- if (nrow(ofails)) {
    fp <- fkey(ofails[ofails$who == "package", ]); fr <- fkey(ofails[ofails$who == "reference", ])
    c(setdiff(fp, fr), setdiff(fr, fp))
  } else character(0)
  osumm <- aggregate(cbind(pkg, ref) ~ k + model + design + fit + item, data = oind, FUN = mean)
  names(osumm)[6:7] <- c("pkg_coverage", "ref_coverage")
  osumm <- osumm[order(osumm$k, match(osumm$fit, fits), match(osumm$item, ord_items)), ]
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  write_csv_lf(oind, file.path(outdir, "99_coverage_mc_ord_indicators.csv"))
  write_csv_lf(osumm, file.path(outdir, "99_coverage_mc_ord_summary.csv"))
  write_csv_lf(ofails, file.path(outdir, "99_coverage_mc_ord_failures.csv"))
  cat(sprintf("\nitem 2, %d replications: %d indicators (%d disagree), %d failed fits (%d in one implementation only)\n",
              R, nrow(oind), nrow(oind_bad), nrow(ofails), length(ofail_asym)))
  cat(sprintf("largest relative difference between the implementations' interval bounds: %.2e\n", max(ores$gaps$bounds)))
  cat("\ncoverage by fit and item (package; the reference's is the same where they agree):\n")
  print(stats::reshape(osumm[, c("fit", "item", "pkg_coverage")], idvar = "item", timevar = "fit", direction = "wide"), row.names = FALSE)
  ord_bad <- nrow(oind_bad) > 0 || length(ofail_asym) > 0
}
validation_lib_check("Script 99")
cat(sprintf("wall time %.1f s; wrote %d files in %s\n", as.numeric(Sys.time() - t_start, units = "secs"),
            3L * (zi_run + ord_run), outdir))
if (zi_bad) stop("Script 99: the package and the reference disagree (above)")
if (ord_bad) stop("Script 99, item 2: the package and the reference disagree (above)")
