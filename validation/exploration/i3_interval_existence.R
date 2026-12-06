# i3_interval_existence.R (exploration, Phase I3)
#
# The verification of limreg_fit(model = "interval") on I0's 12,000 samples
# and on weighted designs (TOBIT_SPEC.md, Section 4, "The I3 verification";
# the owner's additions 1 and 3 at the I0 approval). For each sample:
#   package      limreg_fit(model = "interval"): its code ("exists" when it
#                fits; a level dropped by level_open counts as exists), its
#                status, Newton steps and the boundary test's D
#   reference    the R reference library's classification, as script 63b
#                makes it: levels open on one side dropped, then
#                lim_lp_exists(point_term = "if_points"), then lim_boundary()
#   independent  i0_indep() (validation/exploration/i0_lib.R): a fit on the
#                R reference's likelihood judged on the suprema at both
#                boundaries, on the sample after any level is dropped
# Agreement: the package's code equals the reference's; where both say a
# maximum exists, the package converges (or reports maximum_near_boundary or
# information_singular, counted) and the independent verdict agrees.
#
# The samples:
#   designs 1 to 12   I0's (i0_r_existence.R, its draw() copied unchanged),
#                     seeds 51361027 + 1000 (k - 1) + r, r <= 1,000
#   weighted designs  (seeds 52461027 + 1000 (k - 1) + r, r <= 1,000)
#     W1 to W4  I0's designs 4, 6, 7 and 12, then w ~ U(0.2, 5) drawn
#               independently of the outcome, weighted fits
#     W5        the sign flip: 400 rows of sim_ols_pw, 200 informative
#               current-status rows (c ~ N(5, 8^2), y* = sim_tobit's latent
#               mean + 7.03 N(0, 1)) and 200 whose side is drawn
#               independently of c; w = 0.001 on the informative rows and 1
#               on the others; fitted with and without the weights
#
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# I3_OUT set to a folder outside the repository:
#   '--file=validation/exploration/i3_interval_existence.R'
# Writes  <I3_OUT>/i3_samples.csv   one row per sample and fit
#         <I3_OUT>/i3_summary.csv   agreement and counts by design
#         <I3_OUT>/i3_looks.csv     the rows needing a look, examined

source("validation/r_validation_lib.R")
validation_lib_use("i3_interval_existence.R", c("pkgload", "lpSolve"))
source("validation/mc_parallel.R")
suppressMessages(pkgload::load_all(".", quiet = TRUE))
source("validation/limreg_r_lib.R")
source("validation/exploration/i0_lib.R")
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("i3_interval_existence.R", c("pkgload", "lpSolve"))
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  source("validation/limreg_r_lib.R")
  source("validation/exploration/i0_lib.R")
}

out <- Sys.getenv("I3_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
base <- read.csv("validation/data/sim_ols_pw.csv")
lev <- c("Low income", "Middle income", "High income")
base$fi <- match(base$f1, lev)

# I0's designs and draw(), copied unchanged from i0_r_existence.R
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
mu_flip <- 4.000325159466 + 2.0 * base$x1 - 1.6 * base$x2 + 1.2 * (base$fi == 2) + 2.4 * (base$fi == 3)

# The reference classification (script 63b's), with levels open on one side
# dropped first; returns the code and the rows and design left
ref_classify <- function(X, lo, hi, w, fi) {
  if (!is.null(fi)) repeat {
    hit <- FALSE
    for (l in sort(unique(fi))) {
      r <- fi == l
      if (length(unique(fi)) > 1 && (all(is.na(lo[r])) || all(is.na(hi[r])))) {
        keep <- !r
        X <- X[keep, , drop = FALSE]; lo <- lo[keep]; hi <- hi[keep]; w <- w[keep]; fi <- fi[keep]
        hit <- TRUE
        break
      }
    }
    if (!hit) break
  }
  # a dropped level's column, and, when the reference level was dropped, the
  # later column of the set left collinear with the intercept (the package
  # re-references instead; the column space, and so the likelihood, is the
  # same)
  X <- X[, apply(X, 2, function(v) any(v != 0)) | colnames(X) == "intercept", drop = FALSE]
  q <- qr(X)
  X <- X[, sort(q$pivot[seq_len(q$rank)]), drop = FALSE]
  rows <- lim_rows(NULL, "interval", lo = lo, hi = hi, w = w)
  e <- lim_lp_exists(X, rows, point_term = "if_points")
  code <- "exists"
  if (e$objective > 1e-7) {
    if (e$dh > 1e-8 * max(abs(c(e$d, e$dh)))) code <- if (any(rows$l == rows$u)) "perfect_fit" else "interval_fit"
    else {
      sl <- setdiff(names(e$d)[abs(e$d) > 1e-8 * max(abs(e$d))], "intercept")
      code <- if (length(sl) == 1 && startsWith(sl, "cov:")) "separation_split" else "separation_combination"
    }
  } else {
    bd <- lim_boundary(X, rows)
    if (!is.null(bd) && !(bd$D_rel > 1e-10)) code <- "scale_not_identified"
  }
  list(code = code, X = X, rows = rows)
}

one_fit <- function(design, r, s, weighted_fit, label) {
  n <- nrow(s$X)
  dat <- data.frame(lo = s$lo, hi = s$hi, x1 = s$x1, x2 = s$x2, w = s$w)
  has_x <- ncol(s$X) > 1
  if (!is.null(s$fi)) dat$f1 <- factor(s$fi)
  covs <- if (has_x) c("x1", "x2") else character(0)
  facs <- if (any(grepl("^fac:", colnames(s$X)))) "f1" else character(0)
  full <- qr(s$X)$rank == ncol(s$X)
  row <- data.frame(design = design, rep = r, fit = label, n = n, full_rank = full, pkg = NA_character_, pkg_status = NA_character_,
                    pkg_iter = NA_integer_, pkg_natural = NA_character_, pkg_D_rel = NA_real_, ref = NA_character_,
                    indep = NA, indep_reason = NA_character_)
  if (!full) return(row)
  w <- if (weighted_fit) s$w else rep(1, n)
  pk <- tryCatch(limreg_fit(dat, NULL, covs, facs, model = "interval", lowerBound = "lo", upperBound = "hi",
                            seType = if (weighted_fit) "robust" else "oim", weights = if (weighted_fit) "w", marginStats = character(0)),
                 error = function(e) e)
  if (inherits(pk, "raidermetrics_reject")) {
    row$pkg <- pk$code
    if (!is.null(pk$data$iterations)) row$pkg_iter <- pk$data$iterations
  } else if (inherits(pk, "error")) {
    row$pkg <- paste("error:", conditionMessage(pk))
  } else {
    row$pkg <- "exists"
    row$pkg_status <- pk$fit$status
    row$pkg_iter <- pk$fit$iterations
    row$pkg_natural <- pk$fit$natural
    if (!is.null(pk$fit$boundary)) row$pkg_D_rel <- pk$fit$boundary$D_rel
  }
  rc <- ref_classify(s$X, s$lo, s$hi, w, if (length(facs)) s$fi else NULL)
  row$ref <- rc$code
  if (!is.null(rc$rows)) {
    ind <- i0_indep(rc$X, rc$rows)
    row$indep <- ind$exists
    row$indep_reason <- ind$reason
  }
  row
}

# One sample of design k (1 to 17: I0's 1 to 12, then W1 to W5), drawn from
# the current RNG state
make_sample <- function(k) {
  if (k <= 12) return(draw(k))
  if (k <= 16) {
    s <- draw(c(4, 6, 7, 12)[k - 12])
    s$w <- runif(length(s$lo), 0.2, 5)
    return(s)
  }
  nn <- 400
  ys <- mu_flip[seq_len(nn)] + 7.032071931968 * rnorm(nn)
  cc <- rnorm(nn, 5, 8)
  side <- c(ys[1:200] > cc[1:200], runif(200) < 0.5)
  list(X = cbind(intercept = 1, "cov:x1" = base$x1[seq_len(nn)], "cov:x2" = base$x2[seq_len(nn)]),
       lo = ifelse(side, cc, NA), hi = ifelse(side, NA, cc), w = c(rep(0.001, 200), rep(1, 200)),
       x1 = base$x1[seq_len(nn)], x2 = base$x2[seq_len(nn)], fi = NULL)
}
design_label <- function(k) if (k <= 12) as.character(k) else paste0("W", k - 12)
seed_of <- function(k, r) (if (k <= 12) 51361027 + 1000 * (k - 1) else 52461027 + 1000 * (k - 13)) + r

rep_one <- function(r, k) {
  s <- make_sample(k)
  if (k == 17) return(rbind(one_fit("W5", r, s, TRUE, "weighted"), one_fit("W5", r, s, FALSE, "unweighted")))
  weighted <- k == 10 || k > 12
  one_fit(design_label(k), r, s, weighted, if (weighted) "weighted" else "unweighted")
}

res <- list()
for (k in 1:17) {
  t0 <- Sys.time()
  sb <- if (k <= 12) 51361027 + 1000 * (k - 1) else 52461027 + 1000 * (k - 13)
  res[[k]] <- mc_run(1:1000, function(r) list(samples = rep_one(r, k)), seed = function(r) sb + r, setup = setup,
                     export = c("designs", "base", "bands", "status", "draw", "mu_flip", "ref_classify", "one_fit", "make_sample",
                                "design_label", "rep_one", "k", "sb"),
                     script = "i3_interval_existence.R")$samples
  cat(sprintf("design %s: %.1f s\n", if (k <= 12) k else paste0("W", k - 12), as.numeric(Sys.time() - t0, units = "secs")))
}
smp <- do.call(rbind, res)
write.csv(smp, file.path(out, "i3_samples.csv"), row.names = FALSE)
fr <- smp[smp$full_rank, ]
fr$agree_code <- fr$pkg == fr$ref
fr$both_exist <- fr$pkg == "exists" & fr$ref == "exists"
fr$indep_agree <- ifelse(fr$ref == "exists", fr$indep %in% TRUE, fr$indep %in% FALSE)
summ <- do.call(rbind, lapply(split(fr, paste(fr$design, fr$fit)), function(d) data.frame(
  design = d$design[1], fit = d$fit[1], samples = nrow(d), exists = sum(d$ref == "exists"), codes_agree = sum(d$agree_code),
  converged = sum(d$both_exist & d$pkg_status %in% "converged"), maximum_near_boundary = sum(d$pkg == "maximum_near_boundary"),
  information_singular = sum(d$pkg == "information_singular"), not_converged = sum(d$pkg == "not_converged"),
  indep_agree = sum(d$indep_agree), scale_not_identified = sum(d$ref == "scale_not_identified"),
  iter_median = median(d$pkg_iter, na.rm = TRUE), iter_max = max(d$pkg_iter, na.rm = TRUE))))
summ <- summ[order(suppressWarnings(as.integer(summ$design)), summ$design), ]
write.csv(summ, file.path(out, "i3_summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)
cat(sprintf("\nunweighted I0 samples: %d full rank; package and reference codes agree on %d\n",
            sum(fr$design %in% as.character(1:12)), sum(fr$agree_code[fr$design %in% as.character(1:12)])))
dis <- fr[!fr$agree_code | (fr$ref == "exists" & !(fr$pkg_status %in% "converged")) | !fr$indep_agree, ]
cat(sprintf("rows needing a look: %d\n", nrow(dis)))
if (nrow(dis)) print(head(dis[, c("design", "rep", "fit", "pkg", "pkg_status", "pkg_iter", "pkg_D_rel", "ref", "indep", "indep_reason")], 60), row.names = FALSE)
# The rows needing a look, examined on the likelihood:
#   a code that differs (both say no maximum): two programs by lpSolve on the
#   sample, one with d_h fixed at 0 (is there a separation?), one maximizing
#   d_h (is there a direction to sigma -> 0?); both found means the sample
#   has both kinds of direction, and either code is right
#   a maximum by the rule and the package, but the independent verdict's
#   optimizer stopped: the R reference's Newton (lim_fit()) started at the
#   package's estimate, its convergence and log likelihood
directions <- function(X, rows) {
  k <- ncol(X)
  pt <- rows$l == rows$u
  lc <- !pt & !is.finite(rows$l); rc <- !pt & !is.finite(rows$u); iv <- !pt & !lc & !rc
  A <- NULL; dir <- NULL
  add <- function(cdh, xr, d) { A <<- rbind(A, c(-xr, xr, cdh)); dir <<- c(dir, d) }
  for (i in which(pt)) add(rows$l[i], X[i, ], "=")
  for (i in which(lc)) add(rows$u[i], X[i, ], ">=")
  for (i in which(rc)) add(rows$l[i], X[i, ], "<=")
  for (i in which(iv)) { add(rows$l[i], X[i, ], "<="); add(rows$u[i], X[i, ], ">=") }
  rhs <- rep(0, nrow(A))
  box <- diag(2 * k + 1)
  A2 <- rbind(A, box); dir2 <- c(dir, rep("<=", 2 * k + 1)); rhs2 <- c(rhs, rep(1, 2 * k + 1))
  ox <- -colSums(X[lc, , drop = FALSE]) + colSums(X[rc, , drop = FALSE])
  sep <- lpSolve::lp("max", c(ox, -ox, 0), rbind(A2, c(rep(0, 2 * k), 1)), c(dir2, "="), c(rhs2, 0))
  zero <- lpSolve::lp("max", c(rep(0, 2 * k), 1), A2, dir2, rhs2)
  c(separation = sep$objval > 1e-7, sigma_zero = zero$objval > 1e-9)
}
looks <- list()
for (i in seq_len(nrow(dis))) {
  k <- if (startsWith(dis$design[i], "W")) 12 + as.integer(sub("W", "", dis$design[i])) else as.integer(dis$design[i])
  set.seed(seed_of(k, dis$rep[i]))
  s <- make_sample(k)
  w <- if (dis$fit[i] == "weighted") s$w else rep(1, nrow(s$X))
  rc <- ref_classify(s$X, s$lo, s$hi, w, if (any(grepl("^fac:", colnames(s$X)))) s$fi else NULL)
  row <- data.frame(design = dis$design[i], rep = dis$rep[i], fit = dis$fit[i], pkg = dis$pkg[i], ref = dis$ref[i],
                    separation = NA, sigma_zero = NA, ref_from_pkg = NA_character_, ref_sg = NA_real_, ref_ll = NA_real_, pkg_ll = NA_real_)
  if (dis$pkg[i] != dis$ref[i] && dis$pkg[i] != "exists" && dis$ref[i] != "exists") {
    dd <- directions(rc$X, rc$rows)
    row$separation <- dd[["separation"]]; row$sigma_zero <- dd[["sigma_zero"]]
  }
  if (dis$pkg[i] == "exists" && dis$ref[i] == "exists") {
    dat <- data.frame(lo = s$lo, hi = s$hi, x1 = s$x1, x2 = s$x2, w = s$w)
    facs <- if (any(grepl("^fac:", colnames(s$X)))) "f1" else character(0)
    if (length(facs)) dat$f1 <- factor(s$fi)
    pk <- limreg_fit(dat, NULL, if (ncol(s$X) > 1) c("x1", "x2") else character(0), facs, model = "interval", lowerBound = "lo",
                     upperBound = "hi", seType = if (dis$fit[i] == "weighted") "robust" else "oim",
                     weights = if (dis$fit[i] == "weighted") "w", marginStats = character(0))
    th <- c(pk$coefs$estimate[!pk$coefs$omitted], pk$scale$estimate[1])
    f <- lim_fit(rc$X, rc$rows, start = th, maxit = 2000)
    row$ref_from_pkg <- if (f$converged) "converged" else if (f$diverged) "diverged" else "not converged"
    row$ref_sg <- f$sg; row$ref_ll <- f$ll; row$pkg_ll <- pk$fit$ll
  }
  looks[[i]] <- row
}
if (length(looks)) {
  looks <- do.call(rbind, looks)
  write.csv(looks, file.path(out, "i3_looks.csv"), row.names = FALSE)
  print(looks, row.names = FALSE, digits = 10)
}
w5 <- fr[fr$design == "W5", ]
flip <- w5[w5$fit == "weighted" & w5$ref == "scale_not_identified", "rep"]
flip <- intersect(flip, w5[w5$fit == "unweighted" & w5$ref == "exists", "rep"])
cat(sprintf("W5: %d of %d samples where the weights change D's sign (weighted: no maximum; unweighted: a maximum)\n", length(flip), length(unique(w5$rep))))
cat(sprintf("wall time %.1f s\n", as.numeric(Sys.time() - t_start, units = "secs")))
validation_lib_check("i3_interval_existence.R")
