# i0_r_data.R (exploration, Phase I0)
#
# The exploration data of interval regression (TOBIT_SPEC.md, Section 6, "I0
# result"), drawn in R so that Stata and R read the same values. Nothing it
# writes is a reference. It writes only to the folder named by I0_OUT, which
# must be set and lie outside the repository. Run first, from the repository
# root:
#   $env:I0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\i0_work"
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/i0_r_data.R
#
# Reads   validation/data/sim_ols_pw.csv (x1, x2, f1, cluster_id, w)
# Writes  <I0_OUT>/i0_mixed.dta  2,000 rows: lo, hi and the design
#         <I0_OUT>/i0_edge.dta   the existence and edge cases, one block of
#                                rows per case (variable case)
#
# The mixed data: y* = 1 + 0.5 x1 - 0.4 x2 + 0.3 Middle + 0.6 High + e, e =
# 0.5 a_g + sqrt(0.75) u (a_g per cluster): e ~ N(0, 1) in every row,
# correlated within clusters. Each row's type by a uniform v:
#   v < 0.15          a point, lo = hi = y*
#   0.15 <= v < 0.55  an interval of width U(0.5, 3) holding y* at a uniform
#                     position
#   0.55 <= v < 0.775 left-open: lo missing, hi = y* + U(0, 1.5)
#   otherwise         right-open: lo = y* - U(0, 1.5), hi missing
# The edge cases (each on its own rows; Section 6, "I0 result", lists them):
#   ed_missing   the mixed data's first 200 rows, rows 1 to 5 with both bounds
#                missing
#   ed_order     the same 200 rows, rows 6 to 8 with lo = 2 and hi = 1 (lo > hi)
#   ex_sig0      10 rows: every interval holds 0.5 + x1 strictly (sigma -> 0)
#   ex_const     200 rows, half-lines only, one cut 0.6 for every row
#   ex_gap       half-lines only: y* <= 0 left-open at 0, y* >= 1 right-open
#                at 1, the rows between left out (Tobit with no uncensored row)
#   ex_cs        300 rows, half-lines only, each row's cut c ~ N(1, 1): current
#                status data, a maximum expected
#   ex_cs2       300 rows, half-lines only, the cut 0 or 1 at random
#   ex_lev       300 mixed rows and a fourth level (f = 4) of 20 rows, all
#                left-open
#   ex_split     the mixed data's first 300 rows and xc = exp(x2) on the
#                left-open rows, 0 elsewhere
#   ex_pf        30 points on the plane 1 + 0.5 x1 and 70 intervals holding it
#   ex_pf_neg    ex_pf with one interval moved off the plane
# Seed: set.seed(51261027) (TOBIT_SPEC.md, Section 4, "Seed blocks": interval
# regression from 51261027); draws in the order above.
# Validation-only dependencies: haven, from the R validation library.

source("validation/r_validation_lib.R")
validation_lib_use("i0_r_data.R", c("haven"))

out <- Sys.getenv("I0_OUT")
stopifnot(nzchar(out))
dir.create(out, showWarnings = FALSE, recursive = TRUE)
base <- read.csv("validation/data/sim_ols_pw.csv")
stopifnot(nrow(base) == 2000)
lev <- c("Low income", "Middle income", "High income")
f <- match(base$f1, lev)
stopifnot(!anyNA(f))

set.seed(51261027)
G <- sort(unique(base$cluster_id))
ag <- rnorm(length(G))[match(base$cluster_id, G)]
u <- rnorm(2000)
xb <- 1 + 0.5 * base$x1 - 0.4 * base$x2 + 0.3 * (f == 2) + 0.6 * (f == 3)
ys <- xb + 0.5 * ag + sqrt(0.75) * u
v <- runif(2000)
wid <- runif(2000, 0.5, 3)
pos <- runif(2000)
ext <- runif(2000, 0, 1.5)
type <- ifelse(v < 0.15, 1L, ifelse(v < 0.55, 2L, ifelse(v < 0.775, 3L, 4L)))
lo <- ifelse(type == 1, ys, ifelse(type == 2, ys - pos * wid, ifelse(type == 3, NA, ys - ext)))
hi <- ifelse(type == 1, ys, ifelse(type == 2, ys - pos * wid + wid, ifelse(type == 3, ys + ext, NA)))
mixed <- data.frame(row = 1:2000, lo = lo, hi = hi, ystar = ys, type = type, x1 = base$x1, x2 = base$x2, f1 = f,
                    cluster_id = base$cluster_id, w = base$w)

blocks <- list()
add <- function(case, d) blocks[[length(blocks) + 1]] <<- data.frame(case = case, d[, c("lo", "hi", "x1", "x2", "f1", "xc", "cluster_id", "w")])
m200 <- mixed[1:200, ]
m200$xc <- 0
d <- m200; d$lo[1:5] <- NA; d$hi[1:5] <- NA; add("ed_missing", d)
d <- m200; d$lo[6:8] <- 2; d$hi[6:8] <- 1; add("ed_order", d)
# sigma -> 0: 10 rows, each interval strictly around 0.5 + x1
d <- mixed[1:10, ]; d$xc <- 0
pl <- 0.5 + d$x1
d$lo <- pl - runif(10, 0.2, 1); d$hi <- pl + runif(10, 0.2, 1); add("ex_sig0", d)
# one cut for every row
d <- mixed[1:200, ]; d$xc <- 0
d$lo <- ifelse(d$ystar > 0.6, 0.6, NA); d$hi <- ifelse(d$ystar > 0.6, NA, 0.6); add("ex_const", d)
# left-open at 0 or right-open at 1, nothing between
d <- mixed[mixed$ystar <= 0 | mixed$ystar >= 1, ][1:300, ]; d$xc <- 0
d$lo <- ifelse(d$ystar >= 1, 1, NA); d$hi <- ifelse(d$ystar <= 0, 0, NA); add("ex_gap", d)
# current status: cut per row
d <- mixed[1:300, ]; d$xc <- 0
cc <- rnorm(300, 1, 1)
d$lo <- ifelse(d$ystar > cc, cc, NA); d$hi <- ifelse(d$ystar > cc, NA, cc); add("ex_cs", d)
d <- mixed[1:300, ]; d$xc <- 0
cc <- as.numeric(runif(300) < 0.5)
d$lo <- ifelse(d$ystar > cc, cc, NA); d$hi <- ifelse(d$ystar > cc, NA, cc); add("ex_cs2", d)
# a fourth level, all left-open
d <- mixed[1:320, ]; d$xc <- 0
d$f1[301:320] <- 4L
d$lo[301:320] <- NA; d$hi[301:320] <- d$ystar[301:320] + runif(20, 0, 1.5); add("ex_lev", d)
# a covariate positive only on the left-open rows
d <- mixed[1:300, ]
d$xc <- ifelse(is.na(d$lo), exp(d$x2), 0); add("ex_split", d)
# points on a plane and intervals around it
d <- mixed[1:100, ]; d$xc <- 0
pl <- 1 + 0.5 * d$x1
d$lo <- c(pl[1:30], pl[31:100] - runif(70, 0.1, 2)); d$hi <- c(pl[1:30], pl[31:100] + runif(70, 0.1, 2)); add("ex_pf", d)
d$lo[100] <- pl[100] + 0.5; d$hi[100] <- pl[100] + 1.5; add("ex_pf_neg", d)

edge <- do.call(rbind, blocks)
edge$f1 <- as.integer(edge$f1)
haven::write_dta(mixed, file.path(out, "i0_mixed.dta"))
haven::write_dta(edge, file.path(out, "i0_edge.dta"))
cat(sprintf("mixed: %d points, %d intervals, %d left-open, %d right-open\n",
            sum(type == 1), sum(type == 2), sum(type == 3), sum(type == 4)))
print(table(edge$case))
validation_lib_check("i0_r_data.R")
