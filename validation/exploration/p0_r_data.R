# p0_r_data.R (exploration, Phase P0)
#
# The exploration panels for PANEL_SPEC.md, Phase P0, drawn in R and written
# as Stata files for p0_stata_panel.do and as CSV for p0_r_panel.R. They are
# not the module's simulated data (PD9). One stream, R seed 53061027
# (PANEL_SPEC.md, Section 4, "Seed blocks"), drawn in this order:
#
#   pb     balanced: 100 units x 6 years (2001 to 2006), 20 regions of 5
#          units. a_i ~ N(0, 1), the unit effect;
#            z_i   = 0.3 a_i + N(0, 1)       time-invariant
#            x1_it = 0.6 a_i + N(0, 1)       correlated with a_i
#            x2_it = N(0, 1)
#            f_it  = 1, 2, 3 as 0.4 a_i + N(0, 1) is below -0.5, between,
#                    above 0.5 (a factor that varies within units)
#            sector_i = 1, 2, 3 (a time-invariant factor), uniform
#            e_it  AR(1) within unit, rho 0.5, variance 1
#          y = 1 + 0.5 x1 - 0.3 x2 + 0.4 z + 0.3 [f=2] + 0.6 [f=3]
#              + 0.1 (year - 2001) + a_i + e_it
#          w_i ~ U(0.5, 2) (constant within unit), wv_it = w_i U(0.8, 1.2)
#   pu     unbalanced: the same design with 150 units x 6 years, each row
#          kept with probability 0.7 (gaps and singleton units arise); units
#          with no row left are dropped
#   pneg   30 units x 4 years whose between regression fits exactly: e_it is
#          centered within each unit and there is no unit effect, so the
#          between residuals are 0 and s_u^2 = -s_e^2 / T < 0
#   phaus  the first of up to 500 small balanced panels (20 units x 3 years,
#          a_i ~ N(0, 0.3^2) independent of x1, x2) whose Hausman statistic
#          (fe against re, both conventional, Stata's default components)
#          is negative; the candidate's index is written to p0_phaus_index.csv
#   pdup   pb with row 1 (unit 1, 2001) repeated, its y plus 0.1
#   pconst pb with unit 1's x1, x2 and f held at their 2001 values
#
# Run from the repository root with P0_OUT set to a folder outside it:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/p0_r_data.R
# Writes  <P0_OUT>/p0_<name>.dta and p0_<name>.csv for each panel above,
#         <P0_OUT>/p0_phaus_index.csv
# Packages: haven from the validation library.

source("validation/r_validation_lib.R")
validation_lib_use("p0_r_data.R", "haven")
source("validation/exploration/p0_panel_lib.R")
out <- Sys.getenv("P0_OUT")
stopifnot(nzchar(out), dir.exists(out))

draw_panel <- function(n, Tn = 6, keep = 1) {
  a <- rnorm(n)
  z <- 0.3 * a + rnorm(n)
  sector <- sample(1:3, n, replace = TRUE)
  w <- runif(n, 0.5, 2)
  d <- expand.grid(year = 2001:(2000 + Tn), id = seq_len(n))[, c("id", "year")]
  N <- nrow(d)
  ai <- a[d$id]
  d$region <- ceiling(d$id / 5)
  d$z <- z[d$id]
  d$sector <- sector[d$id]
  d$x1 <- 0.6 * ai + rnorm(N)
  d$x2 <- rnorm(N)
  s <- 0.4 * ai + rnorm(N)
  d$f <- ifelse(s < -0.5, 1L, ifelse(s > 0.5, 3L, 2L))
  u <- rnorm(N)
  e <- numeric(N)
  for (i in seq_len(N)) e[i] <- if (d$year[i] == 2001) u[i] else 0.5 * e[i - 1] + sqrt(0.75) * u[i]
  d$y <- 1 + 0.5 * d$x1 - 0.3 * d$x2 + 0.4 * d$z + 0.3 * (d$f == 2) + 0.6 * (d$f == 3) + 0.1 * (d$year - 2001) + ai + e
  d$w <- w[d$id]
  d$wv <- d$w * runif(N, 0.8, 1.2)
  if (keep < 1) d <- d[runif(N) < keep, ]
  d$f2 <- as.numeric(d$f == 2); d$f3 <- as.numeric(d$f == 3)
  rownames(d) <- NULL
  d
}

set.seed(53061027)
pb <- draw_panel(100)
pu <- draw_panel(150, keep = 0.7)

# pneg: exact between fit, no unit effect
nn <- 30; TT <- 4
pneg <- expand.grid(year = 2001:(2000 + TT), id = seq_len(nn))[, c("id", "year")]
pneg$x1 <- rnorm(nrow(pneg)); pneg$x2 <- rnorm(nrow(pneg))
ee <- rnorm(nrow(pneg)); ee <- ee - ave(ee, pneg$id)
pneg$y <- 1 + 0.5 * pneg$x1 - 0.3 * pneg$x2 + ee
pneg$region <- ceiling(pneg$id / 5)

# phaus: first small panel with a negative Hausman statistic
hidx <- NA
for (j in 1:500) {
  dd <- expand.grid(year = 2001:2003, id = 1:20)[, c("id", "year")]
  a <- rnorm(20, sd = 0.3)
  dd$x1 <- rnorm(60); dd$x2 <- rnorm(60)
  dd$y <- 1 + 0.5 * dd$x1 - 0.3 * dd$x2 + a[dd$id] + rnorm(60)
  X <- cbind(x1 = dd$x1, x2 = dd$x2)
  fe <- pl_fe(dd$y, X, dd$id)
  re <- pl_re(dd$y, cbind(X, `_cons` = 1), dd$id)
  h <- pl_hausman(fe$b, fe$V$conv, re$b, re$V$conv)
  if (h["chi2"] < 0) { hidx <- j; phaus <- dd; break }
}
stopifnot(!is.na(hidx))
phaus$region <- ceiling(phaus$id / 5)

pdup <- rbind(pb[1, ], pb)
pdup$y[1] <- pdup$y[1] + 0.1
pconst <- pb
r1 <- which(pconst$id == 1)
for (v in c("x1", "x2", "f", "f2", "f3")) pconst[[v]][r1] <- pconst[[v]][r1[1]]

for (nm in c("pb", "pu", "pneg", "phaus", "pdup", "pconst")) {
  d <- get(nm)
  write.csv(d, file.path(out, sprintf("p0_%s.csv", nm)), row.names = FALSE)
  haven::write_dta(d, file.path(out, sprintf("p0_%s.dta", nm)))
}
write.csv(data.frame(index = hidx, chi2 = unname(h["chi2"])), file.path(out, "p0_phaus_index.csv"), row.names = FALSE)
cat("pb", nrow(pb), "rows,", length(unique(pb$id)), "units\n")
Ti <- table(pu$id)
cat("pu", nrow(pu), "rows,", length(Ti), "units; T_i:", paste(names(table(Ti)), table(Ti), sep = ":", collapse = " "), "\n")
cat("pu units with a gap:", sum(tapply(pu$year, pu$id, function(v) any(diff(v) > 1))), "\n")
cat("phaus: candidate", hidx, "chi2", unname(h["chi2"]), "\n")
validation_lib_check("p0_r_data.R")
