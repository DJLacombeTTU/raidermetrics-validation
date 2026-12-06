# x11_r_data.R (exploration, phase X1 of version 1.1.0)
#
# Small simulated data for the behavior checks of INTERACTIONS_SPEC.md,
# Section 9.3 (x11_stata_behavior.do and x11_r_behavior.R). Nothing it writes
# is a reference file, and it writes only to the folder named by X11_OUT,
# which must be set and lie outside the repository.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/x11_r_data.R
# Writes  <X11_OUT>/x11_cs.dta, x11_cs.csv        cross-section, 600 rows
#         <X11_OUT>/x11_panel.dta, x11_panel.csv  panel, 60 units x 5 periods
#
# Cross-section (set.seed(11140102)): x1 ~ N(0.5, 1); x2 = 1 + 0.6 x1 + N(0, 1),
# so that mean(x1 x2) differs from mean(x1) mean(x2); x3 ~ N(2, 1); treat 0/1;
# f1 (1 Low, 2 Mid, 3 High) and f2 (1 A, 2 B, 3 C), f2 drawn with
# probabilities that depend on f1, so that a joint cell share differs from
# the product of the margins; income log-normal; wealth with zeros and
# negatives; cluster_id (30 clusters); w uniform on (0.5, 2.5). Outcomes:
#   ycont  linear with x1 x2, f1 x2, f1 f2 and x3^2 terms;
#   ybin   logit of an index with the same kinds of terms;
#   yord   four ordered categories of a logistic latent index;
#   yihs   max(0, ...), zeros in about 20% of rows, for the IHS outcome.
# Panel (set.seed(11140103)): id, t, x1 and x2 time-varying, z time-invariant,
# fac (1, 2, 3) time-varying, unit effects a_i correlated with x1;
# y = a_i + 0.5 x1 + 0.3 x2 + 0.4 x1 x2 + 0.6 x1 z + 0.2 (fac = 2) + e.

source("validation/r_validation_lib.R")
validation_lib_use("x11_r_data.R", c("haven"))
out <- Sys.getenv("X11_OUT")
stopifnot(nzchar(out), dir.exists(out))

set.seed(11140102)
n <- 600
x1 <- rnorm(n, 0.5, 1)
x2 <- 1 + 0.6 * x1 + rnorm(n)
x3 <- rnorm(n, 2, 1)
treat <- as.numeric(runif(n) < 0.4)
f1 <- sample(1:3, n, replace = TRUE, prob = c(0.3, 0.4, 0.3))
pf2 <- rbind(c(0.6, 0.3, 0.1), c(0.2, 0.5, 0.3), c(0.1, 0.3, 0.6))
f2 <- vapply(f1, function(k) sample(1:3, 1, prob = pf2[k, ]), 1L)
income <- round(exp(rnorm(n, 3, 0.6)), 3)
wealth <- round(20 * rnorm(n, 0.3, 1), 2)
wealth[sample.int(n, 60)] <- 0
cluster_id <- sample(rep(1:30, length.out = n))
w <- round(runif(n, 0.5, 2.5), 4)
idx <- 0.3 + 0.5 * x1 - 0.4 * x2 + 0.35 * x1 * x2 + 0.4 * (f1 == 2) - 0.3 * (f1 == 3) * x2 +
  0.5 * (f1 == 2) * (f2 == 2) - 0.4 * (f2 == 3) + 0.8 * x3 - 0.2 * x3^2 + 0.3 * treat + 0.3 * log(income) - 0.02 * asinh(wealth)
ycont <- round(1 + idx + rnorm(n), 5)
ybin <- as.numeric(runif(n) < plogis(idx - mean(idx)))
lat <- idx + rlogis(n)
yord <- as.integer(cut(lat, quantile(lat, c(0, 0.25, 0.55, 0.8, 1)), include.lowest = TRUE))
yihs <- round(pmax(0, 20 * (idx - quantile(idx, 0.2)) + rnorm(n, 0, 5)), 3)
d <- data.frame(id = 1:n, x1 = round(x1, 6), x2 = round(x2, 6), x3 = round(x3, 6), treat, f1, f2, income, wealth,
                cluster_id, w, ycont, ybin, yord, yihs)
stopifnot(mean(yihs == 0) > 0.1, mean(yihs == 0) < 0.35, all(table(yord) > 50), all(table(f1, f2) > 5))
dd <- d
dd$f1 <- haven::labelled(dd$f1, c(Low = 1, Mid = 2, High = 3))
dd$f2 <- haven::labelled(dd$f2, c(A = 1, B = 2, C = 3))
haven::write_dta(dd, file.path(out, "x11_cs.dta"))
con <- file(file.path(out, "x11_cs.csv"), open = "wb"); utils::write.csv(d, con, row.names = FALSE); close(con)

set.seed(11140103)
N <- 60; Tt <- 5
id <- rep(1:N, each = Tt); t <- rep(1:Tt, N)
a <- rnorm(N)
x1 <- round(0.7 * a[id] + rnorm(N * Tt), 6)
x2 <- round(rnorm(N * Tt, 1, 1), 6)
z <- round(rnorm(N, 0, 1)[id], 6)
fac <- sample(1:3, N * Tt, replace = TRUE)
y <- round(a[id] + 0.5 * x1 + 0.3 * x2 + 0.4 * x1 * x2 + 0.6 * x1 * z + 0.2 * (fac == 2) + rnorm(N * Tt), 6)
p <- data.frame(id, t, x1, x2, z, fac, y)
haven::write_dta(p, file.path(out, "x11_panel.dta"))
con <- file(file.path(out, "x11_panel.csv"), open = "wb"); utils::write.csv(p, con, row.names = FALSE); close(con)
cat("cross-section:", nrow(d), "rows; yihs zeros", sum(yihs == 0), "; yord", paste(table(yord), collapse = "/"),
    "; panel:", nrow(p), "rows\n")
validation_lib_check("x11_r_data.R")
