# fd2.R (exploration, F0): the pseudo R2 candidates on script 36's data, with
# and without weights, and for the binary draw (where they must coincide)
# Exploration code (FRACTIONAL_SPEC.md, Phase F0): written in
# jamovi_dev\f0_work on 2026-11-01 and added to the repository unchanged.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/fd2.R
source("validation/r_validation_lib.R"); validation_lib_use("fd2", "haven")
d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/output/36_sim_fractional.dta")))
d$f1f <- factor(d$f1)
for (yv in c("y_frac", "y_bern")) for (link in c("logit", "probit")) for (wt in c(FALSE, TRUE)) {
  d$yy <- d[[yv]]; w <- if (wt) d$w else rep(1, nrow(d)); d$wt_ <- w
  f <- suppressWarnings(glm(yy ~ x1 + x2 + f1f, family = quasibinomial(link), data = d, weights = wt_,
                            control = glm.control(epsilon = 1e-14, maxit = 100)))
  mu <- fitted(f); y <- d$yy; W <- sum(w); yb <- sum(w * y) / W
  ll <- sum(w * (y * log(mu) + (1 - y) * log(1 - mu)))
  ll0 <- W * (yb * log(yb) + (1 - yb) * log(1 - yb))
  lls <- sum(w * (ifelse(y > 0, y * log(y), 0) + ifelse(y < 1, (1 - y) * log(1 - y), 0)))
  cat(sprintf("%-6s %-6s weights %-5s: McFadden 1 - ll/ll0 %.4f | ceiling 1 - ll_sat/ll0 %.4f | deviance R2 %.4f (R: %.4f) | sq. corr(y, mu) %.4f\n",
              yv, link, wt, 1 - ll / ll0, 1 - lls / ll0, 1 - (lls - ll) / (lls - ll0), 1 - deviance(f) / f$null.deviance,
              cov.wt(cbind(y, mu), wt = w / W, cor = TRUE)$cor[1, 2]^2))
}
