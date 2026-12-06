# rchecks.R (exploration, F0): R's quasibinomial on out-of-range outcomes, and its printed statistics
# Exploration code (FRACTIONAL_SPEC.md, Phase F0): written in
# jamovi_dev\f0_work on 2026-11-01 and added to the repository unchanged.
# Run from the repository root (it reads no file):
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/rchecks.R
set.seed(5); x <- rnorm(200); y <- plogis(0.5 * x + rnorm(200, sd = 0.5)); y[1:20] <- 0
f <- glm(y ~ x, family = quasibinomial)
cat("summary column names:", colnames(coef(summary(f))), "\n")
cat("logLik:", tryCatch(format(logLik(f)), error = function(e) conditionMessage(e)), "; AIC:", AIC(f), "\n")
for (v in c(1.2, -0.1, 1 + 1e-9, -1e-9, 1 + 1e-15)) {
  yy <- y; yy[2] <- v
  r <- tryCatch({ g <- glm(yy ~ x, family = quasibinomial); sprintf("fitted, coef %s", paste(signif(coef(g), 6), collapse = " ")) },
                error = function(e) paste("error:", conditionMessage(e)), warning = function(w) paste("warning:", conditionMessage(w)))
  cat(sprintf("y[2] = %.17g: %s\n", v, r))
}
yy <- 100 * y; cat("y x 100:", tryCatch({ glm(yy ~ x, family = quasibinomial); "fitted" }, error = function(e) conditionMessage(e)), "\n")
