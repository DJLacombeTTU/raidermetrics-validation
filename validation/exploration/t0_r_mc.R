# t0_r_mc.R (exploration, Phase T0)
#
# Two small Monte Carlo studies for TOBIT_SPEC.md, Phase T0, with the
# hand-written likelihood of t0_tobit_lib.R, run in parallel by
# validation/mc_parallel.R (CLAUDE.md, "Monte Carlo in parallel").
#
# Design A, specification tests under Tobit (C0 e): on the first n rows of
# sim_ols_pw (x1, x2, f1), y* = xb + e with xb = 0.3 + 0.5 x1 - 0.4 x2 + 0.3
# Middle + 0.6 High (t0_stata_tobit.do's), left-censored at 0 (about 30%):
#   - the conditional moment test of normality (skewness and kurtosis), in
#     its outer-product form: n R^2 from regressing 1 on the scores and the
#     two moments E[z^3 | data] and E[z^4 - 3 | data] (Pagan and Vella
#     1989), chi-squared(2);
#   - Cragg's test of Tobit against the two-part model (a probit and a
#     truncated regression on the positive rows): LR = 2 (ll_probit +
#     ll_truncated - ll_Tobit), chi-squared(5);
#   errors: normal (the null) and a skewed standardized chi-squared(4)
#   (power for the normality test; Cragg's alternative is not true either);
#   n = 500 and 2,000.
# Design B, truncated regression with heavy truncation (C0 c, d): the same
# y* with normal errors, kept only when y* > c, with c set so that 50%, 20%
# or 5% of the rows are kept on average; n = 500 and 2,000 before
# truncation. Each fit is classified: converged with sigma below 100 times
# its true value, or not (no maximum found: sigma diverged or Newton
# stopped).
#
# Seeds: replication r of design k uses set.seed(48361027 + 1000 (k - 1) +
# r), r <= 500, k <= 10 (48361028 to 48370527; TOBIT_SPEC.md, Section 4,
# "Seed blocks").
# Run from the repository root, pinned (CLAUDE.md, "Common commands"), with
# T0_OUT set to a folder outside the repository:
#   '--file=validation/exploration/t0_r_mc.R'
# Writes  <T0_OUT>/t0_mc_A.csv, t0_mc_B.csv   one row per replication
#         <T0_OUT>/t0_mc_summary_A.csv        rejection rates
#         <T0_OUT>/t0_mc_summary_B.csv        kept rows, fits without a
#                                             maximum, sigma
# Packages: none beyond the validation library's check (stats only).

source("validation/r_validation_lib.R")
validation_lib_use("t0_r_mc.R", character())
source("validation/mc_parallel.R")
source("validation/exploration/t0_tobit_lib.R")
setup <- function() {
  source("validation/r_validation_lib.R")
  validation_lib_use("t0_r_mc.R", character())
  source("validation/exploration/t0_tobit_lib.R")
}

out <- Sys.getenv("T0_OUT")
stopifnot(nzchar(out), dir.exists(out))
t_start <- Sys.time()
base <- read.csv("validation/data/sim_ols_pw.csv")
f1 <- factor(base$f1, levels = c("Low income", "Middle income", "High income"))
XA <- cbind(`(Intercept)` = 1, x1 = base$x1, x2 = base$x2, f12 = as.numeric(f1 == "Middle income"), f13 = as.numeric(f1 == "High income"))
bA <- c(0.3, 0.5, -0.4, 0.3, 0.6)
# k is forced here: an unforced promise would be sent to the workers unresolved
seed_of <- function(k) { force(k); function(r) 48361027 + 1000 * (k - 1) + r }

rep_A <- function(r, nn, err) {
  X <- XA[1:nn, ]
  xb <- drop(X %*% bA)
  e <- if (err == "normal") rnorm(nn) else (rchisq(nn, 4) - 4) / sqrt(8)
  y <- pmax(xb + e, 0)
  cens <- y <= 0
  rows <- data.frame(l = ifelse(cens, -Inf, y), u = ifelse(cens, 0, y), a = -Inf, b = Inf, w = 1)
  f <- t0_fit(X, rows)
  k <- ncol(X)
  mu <- drop(X %*% f$theta[1:k]); sig <- exp(f$theta[k + 1])
  z <- (y - mu) / sig; al <- (0 - mu) / sig
  lam <- exp(dnorm(al, log = TRUE) - pnorm(al, log.p = TRUE))
  m3 <- ifelse(cens, -(al^2 + 2) * lam, z^3)
  m4 <- ifelse(cens, -(al^3 + 3 * al) * lam, z^4 - 3)
  S <- cbind(t0_scores(f$theta, X, rows), m3, m4)
  fit1 <- lm.fit(S, rep(1, nn))
  cm <- nn - sum(fit1$residuals^2)
  pos <- !cens
  pr <- glm.fit(X, as.numeric(pos), family = binomial(link = "probit"), control = list(epsilon = 1e-12, maxit = 100))
  llp <- sum(ifelse(pos, pnorm(drop(X %*% pr$coefficients), log.p = TRUE), pnorm(-drop(X %*% pr$coefficients), log.p = TRUE)))
  ft <- t0_fit(X[pos, ], data.frame(l = y[pos], u = y[pos], a = 0, b = Inf, w = 1))
  lr <- 2 * (llp + ft$ll - f$ll)
  list(A = data.frame(replication = r, n = nn, errors = err, censored = mean(cens), tobit_converged = f$converged,
                      cm = cm, cm_reject = cm > qchisq(0.95, 2), cragg_lr = lr, cragg_reject = lr > qchisq(0.95, k),
                      truncated_converged = ft$converged))
}

rep_B <- function(r, nn, keep, cc) {
  X <- XA[1:nn, ]
  ys <- drop(X %*% bA) + rnorm(nn)
  kp <- ys > cc
  Xk <- X[kp, , drop = FALSE]
  ok_rank <- qr(Xk)$rank == ncol(Xk)
  f <- if (ok_rank) t0_fit(Xk, data.frame(l = ys[kp], u = ys[kp], a = cc, b = Inf, w = 1), maxit = 100) else NULL
  k <- ncol(X)
  list(B = data.frame(replication = r, n = nn, keep = keep, kept = sum(kp), full_rank = ok_rank,
                      converged = if (ok_rank) f$converged else NA,
                      sigma = if (ok_rank) exp(f$theta[[k + 1]]) else NA,
                      b_x1 = if (ok_rank) f$theta[["x1"]] else NA,
                      exists = if (ok_rank) f$converged && exp(f$theta[[k + 1]]) < 100 else NA))
}

# the truncation points: the average share of rows kept, on all 2,000 rows
xbA <- drop(XA %*% bA)
cut_for <- function(p) uniroot(function(cc) mean(pnorm(cc - xbA, lower.tail = FALSE)) - p, c(-10, 10), tol = 1e-12)$root
cuts <- c(`0.5` = cut_for(0.5), `0.2` = cut_for(0.2), `0.05` = cut_for(0.05))
cat("truncation points:", paste(names(cuts), signif(cuts, 8), collapse = "; "), "\n")

designsA <- expand.grid(n = c(500, 2000), err = c("normal", "skewed"), stringsAsFactors = FALSE)
resA <- list(); k <- 0
for (i in seq_len(nrow(designsA))) {
  k <- k + 1
  nn <- designsA$n[i]; err <- designsA$err[i]
  fun <- function(r) rep_A(r, nn, err)
  o <- mc_run(1:500, fun, seed = seed_of(k), setup = setup, export = c("XA", "bA", "rep_A", "nn", "err"),
              script = sprintf("t0_r_mc design A%d (n %d, %s)", k, nn, err))
  resA[[i]] <- o$A
}
designsB <- expand.grid(n = c(500, 2000), keep = c(0.5, 0.2, 0.05))
resB <- list()
for (i in seq_len(nrow(designsB))) {
  k <- k + 1
  nn <- designsB$n[i]; keep <- designsB$keep[i]; cc <- cuts[[as.character(keep)]]
  fun <- function(r) rep_B(r, nn, keep, cc)
  o <- mc_run(1:500, fun, seed = seed_of(k), setup = setup, export = c("XA", "bA", "rep_B", "nn", "keep", "cc"),
              script = sprintf("t0_r_mc design B%d (n %d, keep %.2f)", k, nn, keep))
  resB[[i]] <- o$B
}
A <- do.call(rbind, resA); B <- do.call(rbind, resB)
write.csv(A, file.path(out, "t0_mc_A.csv"), row.names = FALSE)
write.csv(B, file.path(out, "t0_mc_B.csv"), row.names = FALSE)
sa <- aggregate(cbind(censored, tobit_converged, cm_reject, cragg_reject, truncated_converged) ~ n + errors, data = A, FUN = mean)
sb <- do.call(rbind, lapply(split(B, list(B$n, B$keep)), function(x) {
  fr <- x[x$full_rank, ]
  data.frame(n = x$n[1], keep = x$keep[1], replications = nrow(x), mean_kept = mean(x$kept), min_kept = min(x$kept),
             full_rank = sum(x$full_rank), no_maximum = sum(!fr$exists), not_converged = sum(!fr$converged),
             sigma_median = median(fr$sigma), sigma_q95 = unname(quantile(fr$sigma, 0.95)),
             b_x1_median = median(fr$b_x1[fr$exists]), b_x1_sd = sd(fr$b_x1[fr$exists]))
}))
print(sa); print(sb, row.names = FALSE)
write.csv(sa, file.path(out, "t0_mc_summary_A.csv"), row.names = FALSE)
write.csv(sb, file.path(out, "t0_mc_summary_B.csv"), row.names = FALSE)
validation_lib_check("t0_r_mc.R")
cat(sprintf("seconds %.0f\n", as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
