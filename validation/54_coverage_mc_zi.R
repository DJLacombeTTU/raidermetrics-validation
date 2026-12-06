# 54_coverage_mc_zi.R
#
# Monte Carlo interval indicators and statistics for the zero-inflated count
# models (COUNT_SPEC.md, Section 9, Z1, "The validation pipeline", the Monte
# Carlo). Run from the repository root, pinned to the performance cores at
# high priority, with CLAUDE.md's Rterm command ("Common commands", "Run
# test_local(), and any long R script, pinned") and
# '--file=validation/54_coverage_mc_zi.R'; it takes about 4.5 hours pinned.
# Unpinned, the same script runs with
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/54_coverage_mc_zi.R
#
# 500 replications of each design, on the fixed x1, x2, f1, cluster_id and w
# of sim_ols_pw (2,000 rows, 40 clusters), with sim_count's design (script 44,
# COUNT_SPEC.md Section 4): mu = months exp(-2.934827518208 + 0.5 x1 - 0.4 x2
# + 0.3 Middle + 0.6 High), pi = invlogit(-1.2 + 0.6 x2 - 0.5 High). Each
# replication draws months_observed on 6..36 first, as script 49 does.
#   Design A (ZIP, set.seed(46261027 + r)): months, a_g (one per cluster), the
#     inflation uniforms V and the count uniforms U: y = 0 when V < pi,
#     otherwise qpois(U, mu c_g), c_g = exp(0.3 a_g - 0.045) (mean 1), so
#     clustered and robust SEs matter. A null covariate in each equation:
#     x3 = c3_g + e3 in the count equation and x4 ~ N(0, 1) in the inflation
#     equation (drawn after U). ZIP fits, logit: robust, clustered, and
#     clustered with w.
#   Design B (ZINB, set.seed(46761027 + r)): months, V, the gamma mixing g
#     (alpha = 1) and U: y = 0 when V < pi, otherwise qpois(U, mu g), exactly
#     ZINB. ZINB fits: logit and probit, each model-based and robust.
#   Design C (the LR test of intercept-only inflation): Poisson data
#     (set.seed(46861027 + r): months, U; y = qpois(U, mu)) for ZIP against
#     Poisson, and NB2 data (set.seed(46961027 + r): months, g, U; y = qpois(U,
#     mu g)) for ZINB against NB2, both with intercept-only inflation and
#     model-based SEs. Where the likelihood is largest at pi -> 0, the module
#     reports the fit without inflation (inflation_boundary, LR = 0) and the
#     reference finds the boundary (LR = 0). The size is over all 500
#     replications, a boundary fit counted as not rejected.
# Two implementations, sharing no code:
#   package    countreg_fit() from this repository's R/ (pkgload)
#   reference  validation/zi_r_lib.R (zi_fit(), zi_vcov(), zi_margins()) and
#              validation/count_r_lib.R, the R reference of scripts 50b and 52
# Indicators: whether each 95% interval covers its target: the design's
# coefficients (the null covariates' 0, ln alpha 0 in design B; the design
# values also for the probit fits and for ZIP under the cluster factor, where
# they are not the pseudo-true values, so their coverage is not 95%), and for
# an AME on E(y) the sample AME at the design's parameters given that
# replication's X and months (weighted by w in the weighted fit).
# Statistics: the model test, the null covariates' Wald statistics (design
# A), the LR test of zero inflation (all designs) and ZINB against ZIP
# (design B, model-based).
#
# Pass condition (CONVENTIONS.md, Section 7): the package and the reference
# agree on every interval indicator and on every statistic under the decision
# rule; a fit that fails in one implementation and not in the other is a
# failure (in designs A and B a fit at the full boundary pi -> 0 counts as
# failed in each implementation that finds it). The package runs its own
# ridge and separation searches (Z1, step 6) and rejects a fit either moves.
# The reference runs three searches on every converged fit, once per link and
# weighting: the same +/-40 search (ridge_search()), 10 random starts
# (random_search()), and the separation limits (sep_search(): lpSolve's
# separation directions and the fit without inflation on the rows not
# separated, with no Newton). A point above a fit by more than 1e-6 relative
# makes a reference fit a failure, recorded with that point; a converged
# package fit that any of the three moves is a package defect, which stops
# the script after its outputs are written. A rejection by the package's
# separation search is checked by the reference (sep_confirm(): lpSolve
# confirms that one direction separates the zeros the package names, and the
# limit is computed as in sep_search()); a confirmed limit above the
# reference's fit fails that fit too, so the two searches, neither of them
# exhaustive, need not find the same vertices. Nominal coverage is reported,
# not required. Also reported,
# for Z1's Choices 6: for each design and each link and weighting, the share
# of replications in which the package's starts_differ fires (both starts
# converged to maxima more than 1e-6 apart), among the fits both
# implementations completed; and the package's mean time per fit (printed
# only).
#
# Writes, in validation/output (or the folder named by RAIDERMETRICS_REF_DIR
# when it is set), with LF line endings:
#   54_coverage_mc_zi_indicators.csv   one row per replication, fit and
#                                      quantity: both indicators
#   54_coverage_mc_zi_stats.csv        per replication and fit: the statistics
#   54_coverage_mc_zi_summary.csv      coverage by design, fit and quantity;
#                                      the starts_differ rate by design and
#                                      fit; the design C rejection rates; the
#                                      reference searches' counts
#   54_coverage_mc_zi_failures.csv     failed fits, by implementation
#   54_coverage_mc_zi_ridge.csv        every reference search: both fits' ll,
#                                      the highest point reached, from where,
#                                      and whether it moves each fit (search
#                                      pkg_separation: sep_confirm())
# RAIDERMETRICS_MC_REPS runs fewer replications, for timing only; the outputs
# then go to a temporary folder.
# Validation-only dependencies: pkgload, haven and lpSolve, from the R
# validation library.

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
validation_lib_use("Script 54", c("pkgload", "haven", "lpSolve"))
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))

R <- as.integer(Sys.getenv("RAIDERMETRICS_MC_REPS", "500"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (R < 500) tempdir() else if (nzchar(refdir)) refdir else "validation/output"

f1_levels <- c("Low income", "Middle income", "High income")
base <- read.csv("validation/data/sim_ols_pw.csv")
n <- nrow(base)
stopifnot(n == 2000)
base$f1 <- factor(base$f1, levels = f1_levels)
f1c <- as.integer(base$f1)
G <- length(unique(base$cluster_id))
mid <- as.numeric(f1c == 2)
high <- as.numeric(f1c == 3)
a0 <- -2.934827518208
eta0 <- a0 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * mid + 0.6 * high
pi_true <- plogis(-1.2 + 0.6 * base$x2 - 0.5 * high)

forbidden <- rbind(c(20261027, 20261527), c(21261027, 21261527), c(22261028, 22261527),
                   c(23261027, 23261100), c(24261028, 24261327), c(25261028, 25261527), c(26261028, 26261527),
                   c(27261027, 27261100), c(28261028, 28261327), c(29261027, 29261100), c(30261028, 30261327),
                   c(31261027, 31261100), c(32261028, 32261327), c(33261028, 33261527), c(33761028, 33761527),
                   c(33861028, 33861527), c(34261028, 34261527), c(36261027, 36261099),
                   c(37261027, 37261100), c(38261028, 38261327), c(38761028, 38781027),
                   c(39261028, 39261527), c(39761028, 39761527), c(39861028, 39861527),
                   c(40261028, 40261527), c(40761028, 40761527), c(40861028, 40861527),
                   c(41261027, 41261099), c(42261027, 42261100), c(43261028, 43261327), c(43761028, 43781027),
                   c(44261028, 44261527), c(44761028, 44761527), c(44861028, 44861527), c(45261028, 45261527),
                   c(47261027, 47261027), c(47361028, 47364527))
check_seed <- function(s) stopifnot(!any(s >= forbidden[, 1] & s <= forbidden[, 2]))

zq <- qnorm(0.975)
ind_rows <- list(); stat_rows <- list(); fail_rows <- list(); start_rows <- list(); time_rows <- list()
# the package's time per fit (with its own searches), by design and fit
timed_fit <- function(design, fit, expr) {
  t0 <- proc.time()[["elapsed"]]
  out <- try_fit(expr)
  time_rows[[length(time_rows) + 1]] <<- data.frame(design = design, fit = fit, sec = proc.time()[["elapsed"]] - t0)
  out
}
add_ind <- function(design, r, fit, q, target, pkg, ref) {
  ind_rows[[length(ind_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, quantity = q, target = target, pkg = pkg, ref = ref)
}
add_stat <- function(design, r, fit, stat, pkg, ref) {
  stat_rows[[length(stat_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, stat = stat, pkg = pkg, ref = ref)
}
add_fail <- function(design, r, fit, who, msg) fail_rows[[length(fail_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, who = who, msg = msg)
covers <- function(est, se, target) (est - zq * se <= target) & (target <= est + zq * se)
# The package's keys as the reference names them
pkg_name <- function(k) {
  pre <- ifelse(startsWith(k, "eq:inflate|"), "inflate:", "")
  k <- sub("^eq:inflate\\|", "", k)
  out <- ifelse(k == "intercept", "_cons", ifelse(startsWith(k, "cov:"), sub("^cov:", "", k),
                ifelse(k == "lnalpha", "lnalpha", paste0(match(sub("^fac:2:f1:", "", k), f1_levels), ".f1"))))
  paste0(pre, out)
}
pkg_theta <- function(f) {
  tab <- f$coefs[!f$coefs$omitted, ]
  out <- setNames(tab$estimate, pkg_name(tab$key))
  se <- setNames(tab$se, pkg_name(tab$key))
  if (!is.null(f$dispersion) && !f$fit$boundary) {
    out <- c(out, lnalpha = f$dispersion$estimate[1])
    se <- c(se, lnalpha = f$dispersion$se[1])
  }
  list(b = out, se = se)
}
try_fit <- function(expr) tryCatch(expr, error = function(e) e)
# The package's message for a failed fit; for the rejection of its own ridge
# or separation search, the point it found
pkg_fail_msg <- function(pf) {
  if (identical(pf$data$search, "separation")) {
    return(sprintf("inflation_not_identified (the package's separation search): %d zeros separated along (%s), %s at ll %.7f against %.7f",
                   pf$data$n_separated, paste(sprintf("%.4f", pf$data$direction), collapse = ", "), pf$data$status,
                   pf$data$ll_ridge, pf$data$ll))
  }
  if (!is.null(pf$data$ll_ridge)) {
    return(sprintf("inflation_not_identified (the package's ridge search): from %s = %+d, %s at ll %.7f against %.7f",
                   pf$data$ridge_key, pf$data$ridge_value, pf$data$status, pf$data$ll_ridge, pf$data$ll))
  }
  conditionMessage(pf)
}
# The reference's two searches (the owner, after Z3), on every converged
# reference fit, once per link and weighting. The highest log likelihood
# reached by the reference's own Newton (zi_newton()) restarted from its
# estimate:
#   pm40    with one inflation coefficient at -40 or +40, for each inflation
#           coefficient in turn (the package's own search, Z1 step 6);
#   random  from 10 starts with every inflation coefficient drawn uniformly
#           on [-40, 40] and the others at the reference's estimate
#           (set.seed(47461027 + 6 (r - 1) + slot), slot 1 to 6: design A
#           unweighted and weighted, B logit and probit, C ZIP and ZINB), so
#           that the reference does not share the package's blind spots.
# A point above a fit's by more than 1e-6 relative "moves" it: a local
# maximum below a ridge along which the likelihood keeps rising (Z3:
# replication 284 of design B, probit; script 54 after Z3: replications 168,
# 293 and 443). A moved reference fit is failed; a converged package fit
# that either search, or the separation search below, moves is a package
# defect, and the script stops.
ridge_moved <- function(ll_fit, ll_ridge) is.finite(ll_fit) && is.finite(ll_ridge) && ll_ridge > ll_fit + 1e-6 * abs(ll_fit)
random_search <- function(rf, sp, seed) {
  check_seed(seed)
  set.seed(seed)
  j <- grep("^inflate:", names(rf$theta))
  U <- matrix(runif(10 * length(j), -40, 40), 10, length(j), byrow = TRUE)
  best <- list(ll = -Inf, term = "", value = 0L, status = "")
  for (s in 1:10) {
    th <- rf$theta
    th[j] <- U[s, ]
    f <- try_fit(zi_newton(th, sp))
    if (!inherits(f, "error") && is.finite(f$ll) && f$ll > best$ll) {
      best <- list(ll = f$ll, term = sprintf("random start %d", s), value = 0L, status = f$status)
    }
  }
  best
}
ridge_search <- function(rf, sp) {
  best <- list(ll = -Inf, term = "", value = 0L, status = "")
  for (j in grep("^inflate:", names(rf$theta))) {
    for (v in c(-40L, 40L)) {
      th <- rf$theta
      th[j] <- v
      f <- try_fit(zi_newton(th, sp))
      if (!inherits(f, "error") && is.finite(f$ll) && f$ll > best$ll) {
        best <- list(ll = f$ll, term = names(rf$theta)[j], value = v, status = f$status)
      }
    }
  }
  best
}
# The reference's separation directions (the owner, after script 54's
# rerun; COUNT_SPEC.md, Z0 d, condition 2): for every zero (of positive
# weight), lpSolve's maximum of z'd subject to z'd <= 0 for every positive
# count and -1 <= d_l <= 1, on Z in its own units; the distinct maximizing
# vertices where that maximum exceeds 1e-8, each with the rows it sends to
# pi = 1 (z'd > 1e-8). Computed once per design and replication, since the
# links and weightings share Z and the zeros.
sep_directions <- function(Z, y, w) {
  use <- w > 0
  Zp <- Z[use & y > 0, , drop = FALSE]
  Z0 <- Z[use & y == 0, , drop = FALSE]
  k <- ncol(Z)
  A <- rbind(cbind(Zp, -Zp), cbind(diag(k), -diag(k)), cbind(-diag(k), diag(k)))
  rhs <- c(rep(0, nrow(Zp)), rep(1, 2 * k))
  dirs <- list()
  for (i in seq_len(nrow(Z0))) {
    s <- lpSolve::lp("max", c(Z0[i, ], -Z0[i, ]), A, rep("<=", nrow(A)), rhs)
    if (s$status != 0) stop("lpSolve status ", s$status)
    if (s$objval > 1e-8) dirs[[length(dirs) + 1]] <- s$solution[1:k] - s$solution[k + 1:k]
  }
  if (!length(dirs)) return(list())
  D <- unique(round(do.call(rbind, dirs), 9))
  lapply(seq_len(nrow(D)), function(q) {
    v <- D[q, ]
    sep <- use & drop(Z %*% v) > 1e-8
    if (any(y[sep] > 0)) stop("a separation direction sends a positive count to pi = 1")
    sep
  })
}
# The supremum along each direction, without Newton: the rows sent to pi = 1
# contribute 0 and every other row tends to pi = 0 (the inflation design has
# a constant, so a small shift of the constant puts the positive counts on
# the boundary hyperplane below it as well), so the limit is the fit without
# inflation (zi_plain(): Poisson, or NB2 with its own alpha boundary) on the
# rows not sent to pi = 1. The highest such limit.
sep_search <- function(rf, sp, seps) {
  best <- list(ll = -Inf, term = "", value = 0L, status = "")
  for (sep in seps) {
    keep <- !sep
    sp2 <- zi_spec(sp$y[keep], sp$X[keep, , drop = FALSE], sp$Z[keep, , drop = FALSE], sp$off[keep], sp$w[keep], sp$model, sp$link)
    pf <- try_fit(zi_plain(sp2))
    if (!inherits(pf, "error") && is.finite(pf$ll) && pf$ll > best$ll) {
      best <- list(ll = pf$ll, term = sprintf("separation of %d zeros", sum(sep)), value = 0L, status = "limit")
    }
  }
  best
}
# The reference's check of a rejection by the package's separation search
# (after script 54's rerun with that search: design B, replication 404,
# logit, whose 27 zeros the package separates and no vertex of the
# reference's own LPs separates, since which zeros a vertex separates
# depends on the units of Z; neither search is exhaustive). The zeros the
# package's direction sends to pi = 1 (z'd > 1e-8, on Z in its own units)
# must be as many as it reports, and lpSolve confirms that one direction
# separates them all: the maximum of t subject to z'd <= 0 for every
# positive count, z'd >= t for each of those zeros, -1 <= d_l <= 1 and
# t <= 1 exceeds 1e-8. The limit is then the fit without inflation on the
# other rows, as in sep_search(). Anything unconfirmed returns no point, so
# the package's rejection stays one-sided and the script stops.
sep_confirm <- function(sp, Z, y, w, pf) {
  none <- list(ll = -Inf, term = "", value = 0L, status = "")
  dv <- pf$data$direction
  names(dv) <- pkg_name(names(dv))
  dv <- dv[paste0("inflate:", colnames(Z))]
  if (anyNA(dv)) return(none)
  use <- w > 0
  sep <- use & y == 0 & drop(Z %*% dv) > 1e-8
  if (sum(sep) != pf$data$n_separated) return(none)
  Zp <- Z[use & y > 0, , drop = FALSE]
  Zs <- Z[sep, , drop = FALSE]
  k <- ncol(Z)
  A <- rbind(cbind(Zp, -Zp, 0), cbind(-Zs, Zs, 1), cbind(diag(k), -diag(k), 0), cbind(-diag(k), diag(k), 0),
             c(rep(0, 2 * k), 1))
  s <- lpSolve::lp("max", c(rep(0, 2 * k), 1), A, rep("<=", nrow(A)), c(rep(0, nrow(Zp) + nrow(Zs)), rep(1, 2 * k + 1)))
  if (s$status != 0 || !(s$objval > 1e-8)) return(none)
  keep <- !sep
  sp2 <- zi_spec(sp$y[keep], sp$X[keep, , drop = FALSE], sp$Z[keep, , drop = FALSE], sp$off[keep], sp$w[keep], sp$model, sp$link)
  pf2 <- try_fit(zi_plain(sp2))
  if (inherits(pf2, "error") || !is.finite(pf2$ll)) return(none)
  list(ll = pf2$ll, term = sprintf("the package's separation of %d zeros, confirmed (t = %.3g)", sum(sep), s$objval),
       value = 0L, status = "limit")
}
# The three searches on a converged reference fit; ref_moved when any moves
# it
ref_searches <- function(rf, sp, seed, seps) {
  list(pm40 = ridge_search(rf, sp), random = random_search(rf, sp, seed), separation = sep_search(rf, sp, seps))
}
ridge_rows <- list()
# One row per search: the reference's ll and the package's (NA where the
# package did not complete the fit), the highest point, and whether it moves
# each
add_ridge <- function(design, r, fit, ll_ref, ll_pkg, rss) {
  for (s in names(rss)) {
    rs <- rss[[s]]
    ridge_rows[[length(ridge_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fit, search = s, ll_ref = ll_ref, ll_pkg = ll_pkg,
                                                        ridge_ll = rs$ll, term = rs$term, value = rs$value, status = rs$status,
                                                        ref_moved = ridge_moved(ll_ref, rs$ll), pkg_moved = ridge_moved(ll_pkg, rs$ll))
  }
}
any_moved <- function(ll, rss) any(vapply(rss, function(rs) ridge_moved(ll, rs$ll), TRUE))
moved_msg <- function(ll, rss) {
  rs <- rss[[which.max(vapply(rss, function(x) x$ll, 0))]]
  sprintf("ridge above its maximum: from %s%s, %s at ll %.7f against %.7f", rs$term,
          if (rs$value != 0) sprintf(" = %+d", rs$value) else "", rs$status, rs$ll, ll)
}
wald <- function(b, V, terms) drop(t(b[terms]) %*% solve(V[terms, terms, drop = FALSE], b[terms]))

# One design's fits: the package (one call per SE type) and the reference
# (one fit per weighting, its variances by type); indicators and statistics
fit_design <- function(design, r, slot0, d, y, covs, icovs, model, links, types, theta_true, ame_cov, stats_extra = NULL) {
  d$y <- y
  d$lnm <- log(d$months)
  wts <- unique(vapply(types, `[`, "", 2))
  seps_cache <- list()
  for (li in seq_along(links)) {
    link <- links[li]
    for (wi in seq_along(wts)) {
      wt <- wts[wi]
      seed <- 47461027 + 6 * (r - 1) + slot0 + (li - 1) * length(wts) + (wi - 1)
      w <- if (wt == "w") d$w else rep(1, n)
      # the reference's designs name factor columns by code (2.f1, 3.f1)
      dc <- d
      dc$f1 <- f1c
      X <- zi_design(dc, covs, "f1")$X
      Z <- zi_design(dc, icovs, "f1")$X
      sp <- zi_spec(y, X, Z, d$lnm, w, if (model == "poisson") "zip" else "zinb", link)
      rf <- try_fit(zi_fit(sp))
      ref_b <- !inherits(rf, "error") && zi_boundary(rf, sp)
      ref_ok <- !inherits(rf, "error") && rf$status == "converged" && !ref_b && rf$kappa <= 1e14
      ref_msg <- if (inherits(rf, "error")) conditionMessage(rf) else if (ref_b) "inflation_boundary" else rf$status
      ty_wt <- types[vapply(types, `[`, "", 2) == wt]
      fname1 <- paste(link, ty_wt[[1]][1], if (wt == "w") "w" else "", sep = "_")
      # The reference's three searches, once per link and weighting
      rss <- NULL
      if (ref_ok) {
        ll_ref <- rf$ll
        sk <- if (all(w > 0)) "all" else wt
        if (is.null(seps_cache[[sk]])) seps_cache[[sk]] <- sep_directions(Z, y, w)
        rss <- ref_searches(rf, sp, seed, seps_cache[[sk]])
        if (any_moved(rf$ll, rss)) {
          ref_ok <- FALSE
          ref_msg <- moved_msg(rf$ll, rss)
        }
      }
      for (ty in ty_wt) {
        fname <- paste(link, ty[1], if (wt == "w") "w" else "", sep = "_")
        pf <- timed_fit(design, fname, countreg_fit(d, "y", covs, "f1", exposure = "months", model = model, seType = ty[1],
                                   cluster = if (ty[1] == "cluster") "cluster_id", weights = if (wt == "w") "w",
                                   zeroInflated = TRUE, inflCovs = icovs, inflFactors = "f1", inflLink = link))
        pkg_ok <- !inherits(pf, "error")
        pkg_msg <- if (pkg_ok) "" else pkg_fail_msg(pf)
        # the full boundary: the fit without inflation is reported
        if (pkg_ok && isTRUE(pf$fit$inflation_boundary)) {
          pkg_ok <- FALSE
          pkg_msg <- "inflation_boundary"
        }
        # A rejection by the package's separation search, checked by the
        # reference (sep_confirm()); a confirmed limit above the reference's
        # fit fails the reference fit too
        if (!is.null(rss) && identical(ty, ty_wt[[1]]) && !pkg_ok && inherits(pf, "error") &&
            identical(pf$data$search, "separation")) {
          rss$pkg_separation <- sep_confirm(sp, Z, y, w, pf)
          if (ref_ok && ridge_moved(ll_ref, rss$pkg_separation$ll)) {
            ref_ok <- FALSE
            ref_msg <- moved_msg(ll_ref, rss)
          }
        }
        # The reference's searches against the package's fit, once per link
        # and weighting (the SE types share the estimate)
        if (!is.null(rss) && identical(ty, ty_wt[[1]])) add_ridge(design, r, fname1, ll_ref, if (pkg_ok) pf$fit$ll else NA_real_, rss)
        if (!pkg_ok) add_fail(design, r, fname, "package", pkg_msg)
        if (!ref_ok) add_fail(design, r, fname, "reference", ref_msg)
        if (!pkg_ok || !ref_ok) next
        # starts_differ: once per link and weighting (the SE types share the fit)
        if (identical(ty, ty_wt[[1]])) {
          start_rows[[length(start_rows) + 1]] <<- data.frame(design = design, rep = r, fit = fname, start = pf$fit$start,
                                                              starts_differ = pf$fit$starts_differ,
                                                              ref_starts_differ = rf$starts_differ)
        }
        V <- zi_vcov(rf, ty[1], if (ty[1] == "cluster") d$cluster_id else NULL)
        rb <- rf$theta
        rse <- sqrt(diag(V))
        pt <- pkg_theta(pf)
        for (q in names(theta_true)) {
          add_ind(design, r, fname, q, theta_true[[q]], covers(pt$b[[q]], pt$se[[q]], theta_true[[q]]), covers(rb[[q]], rse[[q]], theta_true[[q]]))
        }
        # AMEs on E(y): the target is the sample AME at the design's parameters
        th0 <- c(theta_true[colnames(X)], setNames(theta_true[paste0("inflate:", colnames(Z))], paste0("inflate:", colnames(Z))),
                 if (model == "nb2") c(lnalpha = 0))
        tgt <- zi_margins(unname(th0), sp, ame_cov, "f1", list(f1 = 1:3))$ame$est
        mg <- zi_margins(rb, sp, ame_cov, "f1", list(f1 = 1:3))$ame
        rse_a <- setNames(sqrt(diag(mg$J %*% V %*% t(mg$J))), names(mg$est))
        pa <- pf$ame[!pf$ame$omitted, ]
        pa_b <- setNames(pa$estimate, pkg_name(pa$key))
        pa_se <- setNames(pa$se, pkg_name(pa$key))
        for (q in names(tgt)) {
          add_ind(design, r, fname, paste0("ame:", q), tgt[[q]], covers(pa_b[[q]], pa_se[[q]], tgt[[q]]), covers(mg$est[[q]], rse_a[[q]], tgt[[q]]))
        }
        # statistics
        slopes <- setdiff(colnames(X), "_cons")
        rt <- if (ty[1] == "oim") NA_real_ else wald(rb, V, slopes)
        if (ty[1] != "oim") add_stat(design, r, fname, "model_wald", pf$fit$chi2, rt)
        add_stat(design, r, fname, "lr_zi", pf$fit$lr_zi, max(2 * (rf$ll - rf$plain$ll), 0))
        if (!is.null(stats_extra)) stats_extra(design, r, fname, pf, rf, sp, V, ty[1])
      }
    }
  }
}

t_start <- Sys.time()
for (r in seq_len(R)) {
  # ---------------- design A: ZIP with the cluster factor
  check_seed(46261027 + r)
  set.seed(46261027 + r)
  d <- base
  d$months <- sample.int(31, n, replace = TRUE) + 5L
  a_g <- rnorm(G)
  V <- runif(n)
  U <- runif(n)
  mu <- d$months * exp(eta0)
  y <- ifelse(V < pi_true, 0, qpois(U, mu * exp(0.3 * a_g[base$cluster_id] - 0.045)))
  c3 <- rnorm(G)
  d$x3 <- c3[base$cluster_id] + rnorm(n)
  d$x4 <- rnorm(n)
  thA <- c(`_cons` = a0, x1 = 0.5, x2 = -0.4, x3 = 0, `2.f1` = 0.3, `3.f1` = 0.6,
           `inflate:_cons` = -1.2, `inflate:x2` = 0.6, `inflate:x4` = 0, `inflate:2.f1` = 0, `inflate:3.f1` = -0.5)
  fit_design("A", r, 1, d, y, c("x1", "x2", "x3"), c("x2", "x4"), "poisson", "logit",
             list(c("robust", ""), c("cluster", ""), c("cluster", "w")), thA, c("x1", "x2", "x3", "x4"),
             stats_extra = function(design, r, fname, pf, rf, sp, V, ty) {
               pv <- pf$vcov
               dimnames(pv) <- list(pkg_name(rownames(pv)), pkg_name(colnames(pv)))
               pb <- pkg_theta(pf)$b
               add_stat(design, r, fname, "wald_x3", wald(pb, pv, "x3"), wald(rf$theta, V, "x3"))
               add_stat(design, r, fname, "wald_inflate_x4", wald(pb, pv, "inflate:x4"), wald(rf$theta, V, "inflate:x4"))
             })

  # ---------------- design B: ZINB, exact
  check_seed(46761027 + r)
  set.seed(46761027 + r)
  d <- base
  d$months <- sample.int(31, n, replace = TRUE) + 5L
  V <- runif(n)
  g <- qgamma(runif(n), shape = 1, scale = 1)
  U <- runif(n)
  mu <- d$months * exp(eta0)
  y <- ifelse(V < pi_true, 0, qpois(U, mu * g))
  thB <- c(`_cons` = a0, x1 = 0.5, x2 = -0.4, `2.f1` = 0.3, `3.f1` = 0.6,
           `inflate:_cons` = -1.2, `inflate:x2` = 0.6, `inflate:2.f1` = 0, `inflate:3.f1` = -0.5, lnalpha = 0)
  fit_design("B", r, 3, d, y, c("x1", "x2"), "x2", "nb2", c("logit", "probit"), list(c("oim", ""), c("robust", "")), thB,
             c("x1", "x2"),
             stats_extra = function(design, r, fname, pf, rf, sp, V, ty) {
               if (ty != "oim") return(invisible())
               spz <- sp
               spz$model <- "zip"
               fz <- zi_fit(spz)
               add_stat(design, r, fname, "lr_zinb_zip", pf$fit$lr_alpha, max(2 * (rf$ll - fz$ll), 0))
               sp0 <- sp
               sp0$X <- sp$X[, "_cons", drop = FALSE]
               f0 <- try_fit(zi_fit(sp0))
               pl0 <- zi_plain(sp0)$ll
               ll0 <- if (!inherits(f0, "error") && f0$status == "converged" && !zi_boundary(f0, sp0) && f0$ll >= pl0) f0$ll else pl0
               add_stat(design, r, fname, "model_lr", pf$fit$chi2, 2 * (rf$ll - ll0))
             })

  # ---------------- design C: the LR test of intercept-only inflation
  for (cc in list(list(seed = 46861027, model = "poisson", mix = FALSE, slot = 5), list(seed = 46961027, model = "nb2", mix = TRUE, slot = 6))) {
    check_seed(cc$seed + r)
    set.seed(cc$seed + r)
    d <- base
    d$months <- sample.int(31, n, replace = TRUE) + 5L
    g <- if (cc$mix) qgamma(runif(n), shape = 1, scale = 1) else 1
    U <- runif(n)
    d$y <- qpois(U, d$months * exp(eta0) * g)
    fname <- paste0("C_", cc$model)
    pf <- timed_fit("C", fname, countreg_fit(d, "y", c("x1", "x2"), "f1", exposure = "months", model = cc$model, seType = "oim",
                               zeroInflated = TRUE))
    dc <- d
    dc$f1 <- f1c
    X <- zi_design(dc, c("x1", "x2"), "f1")$X
    Z <- zi_design(dc, character(0), character(0))$X
    sp <- zi_spec(d$y, X, Z, log(d$months), rep(1, n), if (cc$model == "poisson") "zip" else "zinb", "logit")
    rf <- try_fit(zi_fit(sp))
    pkg_b <- !inherits(pf, "error") && isTRUE(pf$fit$inflation_boundary)
    ref_b <- !inherits(rf, "error") && (zi_boundary(rf, sp) || (rf$status != "converged" && rf$ll <= rf$plain$ll + 1e-8 * abs(rf$plain$ll)))
    pkg_lr <- if (inherits(pf, "error")) NA_real_ else pf$fit$lr_zi
    ref_lr <- if (ref_b) 0 else if (inherits(rf, "error") || rf$status != "converged") NA_real_ else max(2 * (rf$ll - rf$plain$ll), 0)
    ref_msg <- if (inherits(rf, "error")) conditionMessage(rf) else rf$status
    # the reference's three searches on each interior converged fit, against
    # both implementations' fits; with the constant alone in the inflation
    # equation no separation direction exists (z'd <= 0 for the positive
    # counts means d <= 0, so z'd <= 0 for every zero as well)
    if (!is.na(ref_lr) && !ref_b) {
      rss <- ref_searches(rf, sp, 47461027 + 6 * (r - 1) + cc$slot, list())
      add_ridge("C", r, fname, rf$ll, if (!is.na(pkg_lr) && !pkg_b) pf$fit$ll else NA_real_, rss)
      if (any_moved(rf$ll, rss)) {
        ref_lr <- NA_real_
        ref_msg <- moved_msg(rf$ll, rss)
      }
    }
    if (is.na(pkg_lr)) add_fail("C", r, fname, "package", if (inherits(pf, "error")) pkg_fail_msg(pf) else "")
    if (is.na(ref_lr)) add_fail("C", r, fname, "reference", ref_msg)
    add_stat("C", r, fname, "lr_zi_icons", pkg_lr, ref_lr)
    add_stat("C", r, fname, "boundary", as.numeric(pkg_b), as.numeric(ref_b))
    if (!inherits(pf, "error") && !pkg_b) {
      start_rows[[length(start_rows) + 1]] <- data.frame(design = fname, rep = r, fit = fname, start = pf$fit$start,
                                                         starts_differ = pf$fit$starts_differ,
                                                         ref_starts_differ = if (inherits(rf, "error")) NA else rf$starts_differ)
    }
  }
  if (r %% 25 == 0 || r == R) cat(sprintf("replication %d of %d, %.1f min\n", r, R, as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}

ind <- do.call(rbind, ind_rows)
stt <- do.call(rbind, stat_rows)
fails <- if (length(fail_rows)) do.call(rbind, fail_rows) else data.frame(design = character(0), rep = integer(0), fit = character(0),
                                                                            who = character(0), msg = character(0))
starts <- do.call(rbind, start_rows)

# The decision rule (CONVENTIONS 7) on the statistics; indicators exactly
rule_ok <- function(a, b) {
  both_na <- is.na(a) & is.na(b)
  ok <- !is.na(a) & !is.na(b) & ifelse(abs(b) < 1e-6, abs(a - b) <= 1e-8, abs(a - b) / abs(b) <= 1e-6)
  ok | both_na
}
stt$pass <- rule_ok(stt$pkg, stt$ref)
ind$agree <- ind$pkg == ind$ref
# a fit that failed in one implementation only
mismatched_fail <- 0
if (nrow(fails)) {
  both <- aggregate(who ~ design + rep + fit, data = fails, FUN = function(x) paste(sort(unique(x)), collapse = "+"))
  mismatched_fail <- sum(both$who != "package+reference")
}

summ <- aggregate(cbind(pkg = as.numeric(ind$pkg), ref = as.numeric(ind$ref), agree = as.numeric(ind$agree)) ~ design + fit + quantity,
                  data = ind, FUN = mean)
summ$n <- aggregate(pkg ~ design + fit + quantity, data = ind, FUN = length)$pkg
# design C: the size over all R replications, the 5% critical value of the
# chi-bar-squared(01) being qchisq(0.9, 1); a boundary fit has LR = 0 and is
# not rejected; a failed fit is counted apart (and fails the run if it is
# one-sided)
cc <- stt[stt$stat == "lr_zi_icons", ]
cc$boundary <- stt$pkg[stt$stat == "boundary"]
rej <- do.call(rbind, lapply(split(cc, cc$fit), function(x) {
  data.frame(fit = x$fit[1], n = nrow(x), pkg = sum(x$pkg > qchisq(0.9, 1), na.rm = TRUE) / nrow(x),
             ref = sum(x$ref > qchisq(0.9, 1), na.rm = TRUE) / nrow(x), boundary = mean(x$boundary == 1, na.rm = TRUE),
             failed_pkg = sum(is.na(x$pkg)), failed_ref = sum(is.na(x$ref)))
}))
# The reference's searches: reference fits searched and moved, and the
# package fits that converged among them and were moved, by design, fit and
# search; the package fits its own search rejected
ridge <- do.call(rbind, ridge_rows)
ridge_n <- aggregate(cbind(searched = 1, ref_moved = as.numeric(ridge$ref_moved), pkg_converged = as.numeric(!is.na(ridge$ll_pkg)),
                           pkg_moved = as.numeric(ridge$pkg_moved)) ~ design + fit + search, data = ridge, FUN = sum)
pkg_moved <- ridge[ridge$pkg_moved, ]
pkg_own <- fails[fails$who == "package" & grepl("the package's (ridge|separation) search", fails$msg), ]
pkg_own <- pkg_own[!duplicated(pkg_own[c("design", "rep", "msg")]), ]
sd_rate <- aggregate(cbind(starts_differ = as.numeric(starts$starts_differ), ref_starts_differ = as.numeric(starts$ref_starts_differ),
                           start_B = as.numeric(starts$start == "B")) ~ design + fit, data = starts,
                     FUN = function(x) mean(x, na.rm = TRUE), na.action = na.pass)
sd_rate$n <- aggregate(starts_differ ~ design + fit, data = starts, FUN = length)$starts_differ

write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(ind, file.path(outdir, "54_coverage_mc_zi_indicators.csv"))
write_csv_lf(stt, file.path(outdir, "54_coverage_mc_zi_stats.csv"))
write_csv_lf(fails, file.path(outdir, "54_coverage_mc_zi_failures.csv"))
write_csv_lf(ridge, file.path(outdir, "54_coverage_mc_zi_ridge.csv"))
summary_out <- rbind(
  data.frame(part = "reference ridge search", design = ridge_n$design, fit = ridge_n$fit,
             quantity = paste0(ridge_n$search, ": fits searched / package converged and moved / reference moved / package converged"),
             n = ridge_n$searched, pkg = ridge_n$pkg_moved, ref = ridge_n$ref_moved, agree = ridge_n$pkg_converged),
  data.frame(part = "coverage", design = summ$design, fit = summ$fit, quantity = summ$quantity, n = summ$n,
             pkg = summ$pkg, ref = summ$ref, agree = summ$agree),
  data.frame(part = "starts_differ", design = sd_rate$design, fit = sd_rate$fit, quantity = "starts_differ / ref / start B", n = sd_rate$n,
             pkg = sd_rate$starts_differ, ref = sd_rate$ref_starts_differ, agree = sd_rate$start_B),
  data.frame(part = "design C rejections at 5% (chibar2 01)", design = "C", fit = rej$fit, quantity = "LR > 2.706 / boundary share",
             n = rej$n, pkg = rej$pkg, ref = rej$ref, agree = rej$boundary))
write_csv_lf(summary_out, file.path(outdir, "54_coverage_mc_zi_summary.csv"))
cat("\nthe reference's searches: fits searched, reference moved, package converged, package moved, by design, fit and search:\n")
print(ridge_n, row.names = FALSE)
cat(sprintf("\nthe package's own ridge and separation searches rejected %d fits (per link and weighting):\n", nrow(pkg_own)))
if (nrow(pkg_own)) print(pkg_own[c("design", "rep", "fit", "msg")], row.names = FALSE)
# printed only: times vary between runs, so they stay out of the outputs
cat("\nthe package's mean seconds per fit (its own searches included), by design and fit:\n")
print(aggregate(sec ~ design + fit, data = do.call(rbind, time_rows), FUN = function(x) round(mean(x), 3)), row.names = FALSE)

cat(sprintf("\nindicators: %d, the package and the reference disagree on %d\n", nrow(ind), sum(!ind$agree)))
cat(sprintf("statistics: %d, outside the decision rule %d\n", nrow(stt), sum(!stt$pass)))
cat(sprintf("failed fits: package %d, reference %d; one-sided %d\n", sum(fails$who == "package"), sum(fails$who == "reference"), mismatched_fail))
cat("\nstarts_differ by design and fit (package, reference) and the share of start B:\n")
print(sd_rate, row.names = FALSE)
cat("\ndesign C: rejections at 5% over all replications (boundary fits LR = 0) and the boundary share:\n")
print(rej, row.names = FALSE)
cat("\ncoverage (package) by design and fit, coefficients and AMEs:\n")
print(aggregate(pkg ~ design + fit, data = summ, FUN = function(x) round(range(x), 3)), row.names = FALSE)
if (any(!stt$pass)) print(head(stt[!stt$pass, ], 20), row.names = FALSE)
if (any(!ind$agree)) print(head(ind[!ind$agree, ], 20), row.names = FALSE)
validation_lib_check("Script 54")
cat(sprintf("seconds %.0f\n", as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
if (nrow(pkg_moved)) {
  cat("\nPACKAGE DEFECT: a reference search found a point above these converged package fits:\n")
  print(pkg_moved, row.names = FALSE)
  stop("The reference's searches moved ", nrow(pkg_moved), " converged package fits")
}
if (any(!ind$agree) || any(!stt$pass) || mismatched_fail > 0) stop("The package and the reference disagree")
