# c1_nb2_hessian.R (exploration, Phase C1)
#
# Checks the analytic NB2 score and observed information of COUNT_SPEC.md,
# Section 1 ("Negative binomial 2", the stable forms), against numerical
# derivatives (numDeriv, Richardson) on the data of
# validation/exploration/c0_stata_count.do: y_nb2 on x1, x2 and f1 with the
# log exposure as offset, at the NB2 estimate and at ln alpha = -1, -10 and
# -25. The stable forms replace psi(y + m) - psi(m) by sum_{j < y} 1/(m + j)
# and psi'(y + m) - psi'(m) by -sum_{j < y} 1/(m + j)^2, m = 1/alpha.
# Packages: haven 2.5.5 and numDeriv 2016.8-1.1 from the validation library.
# Run from the repository root, with C0_OUT set to the do-file's folder:
#   $env:C0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\c0_work"
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/c1_nb2_hessian.R
# Reads   <C0_OUT>/c0_data.dta
# Writes  <C0_OUT>/c1_nb2_hessian.csv: ln alpha, the largest relative
#         difference of the score and of the information from numDeriv's

source("validation/r_validation_lib.R")
validation_lib_use("c1_nb2_hessian.R", c("haven", "numDeriv"))

out <- Sys.getenv("C0_OUT")
stopifnot(nzchar(out), dir.exists(out))
d <- as.data.frame(haven::read_dta(file.path(out, "c0_data.dta")))
X <- cbind(1, d$x1, d$x2, as.numeric(d$f1 == 2), as.numeric(d$f1 == 3))
y <- d$y_nb2
off <- log(d$expo)
k <- ncol(X)

# sum_{j < y} f(j) for each row, f vectorized over j
rowsum_j <- function(y, f) vapply(y, function(yi) if (yi > 0) sum(f(0:(yi - 1))) else 0, 0)

ll <- function(th) {
  al <- exp(th[k + 1]); mu <- exp(drop(X %*% th[1:k]) + off)
  sum(rowsum_j(y, function(j) log1p(j * al)) + y * log(mu) - lgamma(y + 1) - (1 / al + y) * log1p(al * mu))
}
score <- function(th) {
  al <- exp(th[k + 1]); m <- 1 / al; mu <- exp(drop(X %*% th[1:k]) + off)
  dpsi <- rowsum_j(y, function(j) 1 / (m + j))
  ge <- (y - mu) / (1 + al * mu)
  ga <- (log1p(al * mu) - dpsi) / al + (y - mu) / (1 + al * mu)
  c(colSums(X * ge), sum(ga))
}
hess <- function(th) {
  al <- exp(th[k + 1]); m <- 1 / al; mu <- exp(drop(X %*% th[1:k]) + off)
  dpsi <- rowsum_j(y, function(j) 1 / (m + j))
  dtri <- -rowsum_j(y, function(j) 1 / (m + j)^2)
  L <- log1p(al * mu) - dpsi
  hee <- -mu * (1 + al * y) / (1 + al * mu)^2
  hea <- -(y - mu) * al * mu / (1 + al * mu)^2
  haa <- mu / (1 + al * mu) + m^2 * dtri - L / al - (y - mu) * al * mu / (1 + al * mu)^2
  H <- matrix(0, k + 1, k + 1)
  H[1:k, 1:k] <- crossprod(X, X * hee)
  H[1:k, k + 1] <- H[k + 1, 1:k] <- colSums(X * hea)
  H[k + 1, k + 1] <- sum(haa)
  H
}
# the NB2 estimate, by Newton with the analytic derivatives
th <- c(log(mean(y) / mean(d$expo)), 0, 0, 0, 0, 0)
for (it in 1:100) {
  g <- score(th); H <- hess(th)
  step <- -solve(H, g)
  if (sum(g * step) < 0) step <- 0.1 * g / max(1, max(abs(g)))
  th <- th + step
  if (abs(sum(g * step)) < 1e-24) break
}
cat(sprintf("NB2 estimate: ln alpha %.10f, ll %.10f, %d Newton steps, max |g| %.2e\n", th[k + 1], ll(th), it, max(abs(score(th)))))

rows <- list()
for (la in c(th[k + 1], -1, -10, -25)) {
  t0 <- c(th[1:k], la)
  gn <- numDeriv::grad(ll, t0)
  Hn <- numDeriv::jacobian(score, t0)
  rows[[length(rows) + 1]] <- data.frame(
    ln_alpha = la,
    score_reldif = max(abs(score(t0) - gn) / pmax(1, abs(gn))),
    hessian_reldif = max(abs(hess(t0) - Hn) / pmax(1, abs(Hn))))
}
res <- do.call(rbind, rows)
write.csv(res, file.path(out, "c1_nb2_hessian.csv"), row.names = FALSE)
print(res, row.names = FALSE, digits = 4)
validation_lib_check("c1_nb2_hessian.R")
