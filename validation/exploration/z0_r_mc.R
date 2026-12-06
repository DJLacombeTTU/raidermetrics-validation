# z0_r_mc.R
#
# Exploratory, for zero inflation (COUNT_SPEC.md, Phase Z0, question c): how
# often each statistic offered for "is zero inflation needed?" says yes, on
# data with and without zero inflation. Run from the repository root with
# Z0_OUT set (outside the repository):
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/z0_r_mc.R
#
# Data, n = 1000 rows per replication: x1, x2 ~ N(0, 1), f1 with shares
# 0.41/0.34/0.25 (sim_count's), months uniform on 6..36, and sim_count's design
# mu = months exp(-2.934827518208 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High),
# pi = invlogit(-1.2 + 0.6 x2 - 0.5 High). Four processes:
#   P     Poisson(mu)
#   ZIP   0 with probability pi, Poisson(mu) otherwise
#   NB    NB2(mu, alpha = 1)
#   ZINB  0 with probability pi, NB2(mu, alpha = 1) otherwise
# Each replication fits, by the hand-written likelihood of z0_zi_lib.R:
#   Poisson family (P, ZIP, NB data): Poisson; ZIP with inflate(_cons)
#     ("icons"); ZIP with inflate(x2 f1) ("inf")
#   NB family (NB and ZINB data): NB2; ZINB icons; ZINB inf
# and records, for each pair, the forced Vuong z (one-sided at 5%, z > 1.645,
# as Stata's forcevuong p-value), the LR statistic (icons: against the
# boundary mixture, LR > 2.706), AIC and BIC choices, and for the Poisson
# family van den Broek's score test (chi2(1) > 3.841; one-sided z > 1.645) and
# the ratio of observed to predicted zeros.
# Seeds: 47361027 + 1000 (k - 1) + r for process k = 1..4 and replication
# r = 1..R, R = 500 as run (Z0_MC_R; block 47361028 to 47364527; COUNT_SPEC
# Section 4, "Seed blocks"). Writes <Z0_OUT>/z0_mc_reps.csv and
# z0_mc_summary.csv. Uses no package beyond base R and stats.

source("validation/exploration/z0_zi_lib.R")
out <- Sys.getenv("Z0_OUT")
if (!nzchar(out)) stop("Z0_OUT is not set")
R <- as.integer(Sys.getenv("Z0_MC_R", "300"))
n <- 1000
a0 <- -2.934827518208
procs <- c("P", "ZIP", "NB", "ZINB")

draw <- function(k, r) {
  set.seed(47361027 + 1000 * (k - 1) + r)
  x1 <- rnorm(n); x2 <- rnorm(n)
  f1 <- sample(1:3, n, replace = TRUE, prob = c(825, 688, 487) / 2000)
  months <- sample(6:36, n, replace = TRUE)
  mu <- months * exp(a0 + 0.5 * x1 - 0.4 * x2 + 0.3 * (f1 == 2) + 0.6 * (f1 == 3))
  pi <- plogis(-1.2 + 0.6 * x2 - 0.5 * (f1 == 3))
  u <- runif(n)
  g <- rgamma(n, shape = 1, scale = 1)
  base <- if (procs[k] %in% c("P", "ZIP")) rpois(n, mu) else rpois(n, mu * g)
  y <- if (procs[k] %in% c("ZIP", "ZINB")) ifelse(u < pi, 0, base) else base
  data.frame(y = y, x1 = x1, x2 = x2, f1 = f1, lnm = log(months))
}

one <- function(k, r) {
  d <- draw(k, r)
  res <- list(proc = procs[k], rep = r, zeros = mean(d$y == 0))
  fam <- c(if (procs[k] %in% c("P", "ZIP", "NB")) "poisson", if (procs[k] %in% c("NB", "ZINB")) "nb2")
  for (model in fam) {
    pre <- if (model == "poisson") "pois" else "nb"
    spz <- zi_spec(d, "y", c("x1", "x2", "f1"), c("x2", "f1"), model = model, off = d$lnm)
    spi <- zi_spec(d, "y", c("x1", "x2", "f1"), character(0), model = model, off = d$lnm)
    pl <- zi_plain(spz)
    for (nm in c("icons", "inf")) {
      sp <- if (nm == "icons") spi else spz
      f <- tryCatch(zi_newton(zi_start(sp), sp, maxit = 150), error = function(e) NULL)
      key <- paste0(pre, "_", nm)
      if (is.null(f)) { res[[paste0(key, "_status")]] <- "error"; next }
      k_zi <- length(f$theta)
      lr <- max(2 * (f$ll - pl$ll), 0)
      res[[paste0(key, "_status")]] <- f$status
      res[[paste0(key, "_lr")]] <- lr
      res[[paste0(key, "_vuong")]] <- zi_vuong(f$lli, pl$lli)[["z"]]
      res[[paste0(key, "_aic_prefers")]] <- (-2 * f$ll + 2 * k_zi) < (-2 * pl$ll + 2 * pl$k)
      res[[paste0(key, "_bic_prefers")]] <- (-2 * f$ll + log(n) * k_zi) < (-2 * pl$ll + log(n) * pl$k)
    }
    if (model == "poisson") {
      s <- zi_score_test(d$y, spz$X, pl$mu)
      res$pois_score_stat <- s[["stat"]]
      res$pois_score_z <- s[["z"]]
      res$pois_zero_ratio <- sum(d$y == 0) / sum(exp(-pl$mu))
    } else {
      al <- exp(pl$theta[length(pl$theta)])
      res$nb_zero_ratio <- sum(d$y == 0) / sum((1 + al * pl$mu)^(-1 / al))
      res$nb_lnalpha <- log(al)
    }
  }
  as.data.frame(res, stringsAsFactors = FALSE)
}

t0 <- proc.time()[["elapsed"]]
reps <- list()
for (k in seq_along(procs)) {
  for (r in seq_len(R)) reps[[length(reps) + 1]] <- one(k, r)
  cat(procs[k], "done at", round(proc.time()[["elapsed"]] - t0), "s\n")
}
cols <- unique(unlist(lapply(reps, names)))
reps <- do.call(rbind, lapply(reps, function(x) { x[setdiff(cols, names(x))] <- NA; x[cols] }))
write.csv(reps, file.path(out, "z0_mc_reps.csv"), row.names = FALSE)

rate <- function(x) if (all(is.na(x))) NA else mean(x, na.rm = TRUE)
summ <- do.call(rbind, lapply(procs, function(p) {
  s <- reps[reps$proc == p, ]
  data.frame(
    proc = p, R = nrow(s), zeros = mean(s$zeros),
    pois_vuong_icons = rate(s$pois_icons_vuong > 1.645), pois_vuong_inf = rate(s$pois_inf_vuong > 1.645),
    pois_lr_icons = rate(s$pois_icons_lr > 2.706), pois_lr_inf_chi2df = rate(s$pois_inf_lr > qchisq(0.95, 4)),
    pois_score_2s = rate(s$pois_score_stat > 3.841), pois_score_1s = rate(s$pois_score_z > 1.645),
    pois_aic_icons = rate(s$pois_icons_aic_prefers), pois_aic_inf = rate(s$pois_inf_aic_prefers),
    pois_bic_icons = rate(s$pois_icons_bic_prefers), pois_bic_inf = rate(s$pois_inf_bic_prefers),
    pois_zero_ratio = rate(s$pois_zero_ratio),
    nb_vuong_icons = rate(s$nb_icons_vuong > 1.645), nb_vuong_inf = rate(s$nb_inf_vuong > 1.645),
    nb_lr_icons = rate(s$nb_icons_lr > 2.706), nb_lr_inf_chi2df = rate(s$nb_inf_lr > qchisq(0.95, 4)),
    nb_aic_icons = rate(s$nb_icons_aic_prefers), nb_aic_inf = rate(s$nb_inf_aic_prefers),
    nb_bic_icons = rate(s$nb_icons_bic_prefers), nb_bic_inf = rate(s$nb_inf_bic_prefers),
    nb_zero_ratio = rate(s$nb_zero_ratio),
    not_converged = sum(unlist(s[, grep("_status$", names(s))]) != "converged", na.rm = TRUE))
}))
write.csv(summ, file.path(out, "z0_mc_summary.csv"), row.names = FALSE)
options(width = 250)
print(t(summ))
cat("seconds", round(proc.time()[["elapsed"]] - t0), "\n")
