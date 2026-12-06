# 97a_simulate_zi_score.R
#
# The simulated data for the score test for zero inflation (EXTENSIONS_SPEC.md,
# Section 7.1, pipeline 97; D-12). Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/97a_simulate_zi_score.R
#
# Reads   nothing
# Writes  validation/data/sim_zi_score.dta and .csv (LF line endings); in the
#         folder named by RAIDERMETRICS_REF_DIR instead when it is set (a
#         rerun, which leaves the committed files untouched). The factors are
#         codes 1 to 3 (no value labels); the .csv writes numbers with %.17g
#         and a missing value as "".
#
# Seed: set.seed(97100001), set once; the draws follow in the order written.
# n = 1000 rows:
#   x1, x2 ~ N(0, 1); f, 3 levels, equally likely; months ~ uniform on 6..36
#     (the exposure);
#   the candidates: z1, z2 ~ N(0, 1); zb ~ Bernoulli(0.4); zf, 3 levels,
#     equally likely; zpos = exp(N(1, 0.5^2)) (positive, for a log
#     candidate); zmiss = z1 with 30 rows missing (the test's rows then
#     differ from the count model's); zcol = 2 z1 + 1 (collinear with the
#     constant and z1);
#   the count mean: ln mu = ln(months / 21) + 0.9 + 0.5 x1 - 0.4 x2
#     + 0.3 [f = 2] + 0.6 [f = 3] (mean about 2.5, as the guard's base cell);
#   the outcomes, none of them zero-inflated except y_zinb:
#     y_nb2   NB2, alpha = 0.8 (the size 1 / alpha)
#     y_nb1   NB1, delta = 2: size mu / delta, probability 1 / (1 + delta)
#     y_few   NB2, alpha = 0.1, the mean times 2.4 (about 6): few zeros
#     y_big   NB2, alpha = 0.8, on months_big = months, times 1000 in the
#             first 10 rows (means near 2,500 there: NB1's P(y = 0)
#             underflows, S0, Section 3.3)
#     y_zinb  y_nb2 with each row set to 0 with probability
#             plogis(-1 + 1.2 z1) (real inflation along z1)
#   zdeg: 3 levels, level 3 only on rows with y_nb2 > 0 (15% of them),
#     levels 1 and 2 equally likely elsewhere: a candidate level whose rows
#     are all positive (S0, Section 3.3, case 4)

source("validation/r_validation_lib.R")
validation_lib_use("Script 97a", c("haven"))
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ddir <- if (nzchar(refdir)) refdir else "validation/data"
set.seed(97100001)
n <- 1000
x1 <- rnorm(n); x2 <- rnorm(n)
f <- sample(1:3, n, replace = TRUE)
months <- sample(6:36, n, replace = TRUE)
z1 <- rnorm(n); z2 <- rnorm(n)
zb <- rbinom(n, 1, 0.4)
zf <- sample(1:3, n, replace = TRUE)
zpos <- exp(rnorm(n, 1, 0.5))
zmiss <- z1
zmiss[sample.int(n, 30)] <- NA
zcol <- 2 * z1 + 1
mu <- exp(log(months / 21) + 0.9 + 0.5 * x1 - 0.4 * x2 + 0.3 * (f == 2) + 0.6 * (f == 3))
y_nb2 <- rnbinom(n, size = 1 / 0.8, mu = mu)
y_nb1 <- rnbinom(n, size = mu / 2, prob = 1 / 3)
y_few <- rnbinom(n, size = 1 / 0.1, mu = 2.4 * mu)
months_big <- months
months_big[1:10] <- months_big[1:10] * 1000
y_big <- rnbinom(n, size = 1 / 0.8, mu = mu * months_big / months)
infl <- rbinom(n, 1, plogis(-1 + 1.2 * z1))
y_zinb <- ifelse(infl == 1, 0L, y_nb2)
zdeg <- sample(1:2, n, replace = TRUE)
pos <- which(y_nb2 > 0)
zdeg[pos[runif(length(pos)) < 0.15]] <- 3L

d <- data.frame(y_nb2 = y_nb2, y_nb1 = y_nb1, y_few = y_few, y_big = y_big, y_zinb = y_zinb,
                x1 = x1, x2 = x2, f = as.integer(f), months = months, months_big = months_big,
                z1 = z1, z2 = z2, zb = as.integer(zb), zf = as.integer(zf), zpos = zpos, zmiss = zmiss, zcol = zcol,
                zdeg = as.integer(zdeg))
num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
csv <- d
for (v in names(csv)) csv[[v]] <- num(csv[[v]])
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(ddir, showWarnings = FALSE, recursive = TRUE)
haven::write_dta(d, file.path(ddir, "sim_zi_score.dta"))
write_csv_lf(csv, file.path(ddir, "sim_zi_score.csv"))
validation_lib_check("Script 97a")
cat(sprintf("Wrote %s/sim_zi_score.dta and .csv: %d rows; zeros: y_nb2 %d, y_nb1 %d, y_few %d, y_big %d, y_zinb %d\n", ddir, n,
            sum(y_nb2 == 0), sum(y_nb1 == 0), sum(y_few == 0), sum(y_big == 0), sum(y_zinb == 0)))
