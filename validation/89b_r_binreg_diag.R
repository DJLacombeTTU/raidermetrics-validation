# 89b_r_binreg_diag.R
#
# The R references for Binary Regression's new tests (DIAGNOSTICS_SPEC.md,
# Sections 4.3, 4.6 and 5.6; pipeline 89): every spec, case and block of
# 89_stata_binreg_diag.do, computed independently of the module and of Stata:
# the logit and probit fits by terms_r_lib.R's tm_bern_fit() (Newton on the
# observed information), the variances by tm_ml_vcov() (Stata's multipliers);
#   roc      the Mann-Whitney area (ties counted 1/2), DeLong, DeLong and
#            Clarke-Pearson's (1988) variance, the asymptotic normal interval
#            at 95%, clipped to [0, 1]
#   hl10, hl5, hltab10  Hosmer and Lemeshow's statistic, its df (groups - 2),
#            the number of groups and the groups table (n, obs1, exp1, cut),
#            the groups as PATCH_1_4_1_INTERFACE.md, Section 6 states them
#   rocpts   sensitivity and 1 - specificity at each distinct cutoff
#   link     the refit on [1, eta, eta^2], eta the linear index, with the
#            case's variance and weights (V1-F)
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/89b_r_binreg_diag.R
#
# Reads   validation/data/sim_binary.dta, sim_terms_binary.dta; <datadir>/
#         sim_diag_binary.dta (script 87a), <datadir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
# Writes  <refdir>/r_diag_binreg.rds (the long form of terms_r_lib.R),
#         <refdir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/reference

source("validation/r_validation_lib.R")
source("validation/terms_r_lib.R")
validation_lib_use("Script 89b", c("haven", "numDeriv"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_binreg.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
rd <- function(dir, f) as.data.frame(haven::zap_labels(haven::read_dta(file.path(dir, f))))

acc <- new.env(); acc$v <- list()
key <- list()
put <- function(block, term, quantity, value) acc$v[[length(acc$v) + 1]] <- c(key$model, key$case, key$spec, block, term, quantity, sprintf("%.17g", value))

delong <- function(y, p) {
  a <- p[y == 1]; b <- p[y == 0]; na <- length(a); nn <- length(b)
  ob <- sort(b); oa <- sort(a)
  # V10_i = (#b < a_i + 0.5 #b == a_i) / nn, by sorted counts
  lt_b <- findInterval(a, ob, left.open = TRUE); le_b <- findInterval(a, ob)
  V10 <- (lt_b + 0.5 * (le_b - lt_b)) / nn
  gt_a <- na - findInterval(b, oa); ge_a <- na - findInterval(b, oa, left.open = TRUE)
  V01 <- (gt_a + 0.5 * (ge_a - gt_a)) / na
  area <- mean(V10)
  se <- sqrt(sum((V10 - area)^2) / (na - 1) / na + sum((V01 - area)^2) / (nn - 1) / nn)
  z <- qnorm(0.975)
  c(area = area, se = se, lb = max(area - z * se, 0), ub = min(area + z * se, 1))
}
# Hosmer and Lemeshow's statistic and groups (Hosmer and Lemeshow 1980),
# step by step from the Stata 19 manual: the percentiles of the fitted
# probabilities at p_k = 100 k / G, k = 1, ..., G - 1, by [D] pctile's
# default definition ("Methods and formulas", p. 783: P = N p_k / 100, the
# first i with W_(i) > P, the average of x_(i-1) and x_(i) when W_(i-1) =
# P); each row in xtile's category (x_[p_(k-1)], x_[p_k]], the first open
# below and the last above; the non-empty categories are the groups, as in
# [R] estat gof, "Methods and formulas" (p. 759). W_(i) = i, so W_(i) > P is
# compared as i G > N k in whole numbers. Each group's cut is its upper
# percentile, the last group's the largest probability; chi2 sums
# (obs1 - exp1)^2 / (exp1 (1 - exp1 / n)) on m - 2 df. Rewritten in 1.4.1
# (phase Q1) from those sources. Script 94 evaluates this assignment alone,
# so everything it uses is defined inside it.
hl <- function(y, p, G) {
  N <- length(p)
  x <- sort(p)
  pct <- numeric(G - 1)
  for (k in seq_len(G - 1)) {
    i <- 1
    while (i * G <= N * k) i <- i + 1                       # the first i with W_(i) > P
    pct[k] <- if ((i - 1) * G == N * k) (x[i - 1] + x[i]) / 2 else x[i]
  }
  cat_of <- integer(N)
  for (j in seq_len(N)) {
    k <- 1
    while (k <= G - 1 && p[j] > pct[k]) k <- k + 1           # (x_[p_(k-1)], x_[p_k]]
    cat_of[j] <- k
  }
  n <- obs1 <- exp1 <- cut <- numeric(0)
  for (k in seq_len(G)) {
    inside <- cat_of == k
    if (!any(inside)) next                                   # an empty category is no group
    n <- c(n, sum(inside))
    obs1 <- c(obs1, sum(y[inside]))
    exp1 <- c(exp1, sum(p[inside]))
    cut <- c(cut, if (k < G) pct[k] else x[N])
  }
  m <- length(n)
  cut[m] <- x[N]
  chi2 <- 0
  for (g in seq_len(m)) chi2 <- chi2 + (obs1[g] - exp1[g])^2 / (exp1[g] * (1 - exp1[g] / n[g]))
  list(chi2 = chi2, df = m - 2, m = m, p = pchisq(chi2, m - 2, lower.tail = FALSE),
       n = n, obs1 = obs1, exp1 = exp1, cut = cut)
}
rocpts <- function(y, p) {
  n1 <- sum(y == 1); n0 <- sum(y == 0)
  u <- sort(unique(p), decreasing = TRUE)
  cbind(sens = vapply(u, function(c) sum(y == 1 & p >= c), 0) / n1, fpr = vapply(u, function(c) sum(y == 0 & p >= c), 0) / n0)
}
link_rows <- function(X, y, w, link, th, type, cl = NULL) {
  eta <- drop(X %*% th)
  X2 <- cbind(`_cons` = 1, `_hat` = eta, `_hatsq` = eta^2)
  f <- tm_bern_fit(X2, y, w, link)
  V <- tm_ml_vcov(f$Hi, f$S, type, cl)
  for (t in c("_hat", "_hatsq")) {
    b <- f$th[[t]]; se <- sqrt(V[t, t])
    put("link", t, "b", b); put("link", t, "se", se); put("link", t, "stat", b / se); put("link", t, "p", 2 * pnorm(-abs(b / se)))
  }
}
fit_blocks <- function(y, p) {
  r <- delong(y, p); for (q in names(r)) put("roc", "", q, r[[q]])
  for (G in c(10, 5)) {
    h <- hl(y, p, G)
    for (q in c("chi2", "df", "m", "p")) put(paste0("hl", G), "", q, h[[q]])
    if (G == 10) for (i in seq_along(h$n)) for (q in c("n", "obs1", "exp1", "cut")) put("hltab10", as.character(i), q, h[[q]][i])
  }
  rp <- rocpts(y, p)
  for (i in seq_len(nrow(rp))) { put("rocpts", as.character(i), "sens", rp[i, "sens"]); put("rocpts", as.character(i), "fpr", rp[i, "fpr"]) }
}
design <- function(d, extra = character(0)) {
  X <- cbind(`_cons` = 1, x1 = d$x1, x2 = d$x2)
  for (e in extra) X <- cbind(X, d[[e]])
  if (length(extra)) colnames(X)[3 + seq_along(extra)] <- extra
  cbind(X, f1_2 = as.numeric(d$f1 == 2), f1_3 = as.numeric(d$f1 == 3))
}

b <- rd("validation/data", "sim_binary.dta"); Xb <- design(b); one <- rep(1, nrow(b))
dg <- rd(datadir, "sim_diag_binary.dta"); Xd <- design(dg)
for (link in c("logit", "probit")) {
  Ff <- if (link == "logit") plogis else pnorm
  key <- list(model = link, case = "oim", spec = "bundled")
  f <- tm_bern_fit(Xb, b$ybin, one, link)
  fit_blocks(b$ybin, Ff(drop(Xb %*% f$th))); link_rows(Xb, b$ybin, one, link, f$th, "oim")
  for (cs in c("robust", "cluster")) { key$case <- cs; link_rows(Xb, b$ybin, one, link, f$th, cs, b$cluster_id) }
  key$case <- "pw"
  fw <- tm_bern_fit(Xb, b$ybin, b$w, link)
  link_rows(Xb, b$ybin, b$w, link, fw$th, "robust")
  key <- list(model = link, case = "oim", spec = "diag")
  f <- tm_bern_fit(Xd, dg$ybin, rep(1, nrow(dg)), link)
  fit_blocks(dg$ybin, Ff(drop(Xd %*% f$th))); link_rows(Xd, dg$ybin, rep(1, nrow(dg)), link, f$th, "oim")
}
t <- rd("validation/data", "sim_terms_binary.dta"); t$x1x2 <- t$x1 * t$x2; t$x1sq <- t$x1^2
Xt <- design(t, c("x1x2", "x1sq")); key <- list(model = "logit", case = "oim", spec = "terms")
f <- tm_bern_fit(Xt, t$ybin, rep(1, nrow(t)), "logit")
fit_blocks(t$ybin, plogis(drop(Xt %*% f$th))); link_rows(Xt, t$ybin, rep(1, nrow(t)), "logit", f$th, "oim")

mm <- do.call(rbind, acc$v)
out <- data.frame(family = "binary", model = mm[, 1], case = mm[, 2], spec = mm[, 3], block = mm[, 4], eq = "", term = mm[, 5], col = "",
                  quantity = mm[, 6], value = as.numeric(mm[, 7]), stringsAsFactors = FALSE)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(out, target)
cat("wrote", target, ":", nrow(out), "rows\n")
validation_lib_check("Script 89b")
