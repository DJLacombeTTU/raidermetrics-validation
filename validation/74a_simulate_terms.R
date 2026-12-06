# 74a_simulate_terms.R
#
# The simulated data for the 1.1.0 term pipelines, 75 to 85
# (INTERACTIONS_SPEC.md, Section 9.1). Run from the repository root with
# R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/74a_simulate_terms.R
#
# Reads   nothing (the bundled files in data/ are not read or changed)
# Writes  validation/data/sim_terms_<family>.dta and .csv (LF line endings),
#         <family> ols, binary, ordinal, multinomial, fractional, count, zi,
#         tobit, interval and panel; in the folder named by
#         RAIDERMETRICS_REF_DIR instead when it is set (a rerun, which leaves
#         the committed files untouched). The .dta holds the factors as codes
#         with value labels; the .csv holds their labels, numbers written with
#         %.17g and a missing value as "".
#
# Seeds: set.seed(74100000 + k) for the family in position k of `families`
# below (ols 1, binary 2, ..., panel 10), set once, before that family's
# first draw. Each family draws its covariates with sim_covariates() and then
# its outcome, in the order written; nothing else draws.
#
# The cross-section families (n = 2000 rows each) share the covariates of
# sim_covariates():
#   x1 ~ N(0.5, 1); x2 = 1 + 0.5 x1 + N(0, 1), so that mean(x1 x2) differs
#     from mean(x1) mean(x2); x3 ~ N(2, 1), entered with its square (a turning
#     point inside the data, at 3 in the index, away from the mean of x3, so
#     that its marginal effect at the means is not near 0); x4 = x1 + N(0, 0.05^2), nearly collinear with x1,
#     and x5 = 2 x1, exactly collinear (edge case T07); x6 ~ N(0, 1), whose
#     square has no effect (T24); treat ~ Bernoulli(0.4), a 0/1 covariate (the
#     two-valued moderator, T22, and T02's square);
#   f1 (1 Low, 2 Mid, 3 High; shares 0.3, 0.4, 0.3) and f2 (1 A, 2 B, 3 C),
#     drawn with probabilities that depend on f1, so that a joint share
#     differs from the product of the margins; f3 (1 No, 2 Yes), Yes with
#     probability 0.4 except that it is never Yes when f1 is High: the empty
#     cell of T03; g50, 50 levels with 40 rows each (T05);
#   income = exp(N(3, 0.6^2)) (positive, for the log), wealth = 20 N(0.3, 1),
#     with 10% of the rows set to 0 (zeros and negatives, for the IHS), hours
#     = exp(N(2, 0.5^2)) (positive, for a squared log);
#   big1 = 1e8 x1 (T06); x2m = x2 with 100 rows missing (T12; T13 and T14 use
#     the same rows, an infinite value being treated as missing);
#   cluster_id 1 to 40 (50 rows each, in random order), w ~ U(0.5, 2.5).
# Every outcome's index contains interactions and squares:
#   eta = 0.5 x1 - 0.4 x2 + 0.3 x1 x2 + 0.4 [f1 = 2] - 0.3 [f1 = 3]
#         + 0.2 [f2 = 2] - 0.3 [f2 = 3] - 0.25 [f1 = 3] x2 + 0.35 [f1 = 2][f2 = 2]
#         + 0.3 treat + 0.25 treat x1 + 1.2 x3 - 0.2 x3^2
#         + 0.3 ln(income) - 0.05 asinh(wealth) + 0.6 ln(hours) - 0.15 ln(hours)^2
#   with es = (eta - mean(eta)) / sd(eta), the standardized index.
# Outcomes:
#   ols          y = 2 + eta + (1 + 0.5 |x1|) N(0, 1); ypos = exp(1 + 0.3 es +
#                N(0, 0.4^2)) (the log outcome); yihs = max(0, 10 + 8 es +
#                N(0, 6^2)) (the IHS outcome, with zeros)
#   binary       ybin = 1(U < logistic(es - 0.2))
#   ordinal      yord 1 to 4: es + logistic noise cut at its 25th, 55th and
#                80th percentiles
#   multinomial  ymn 1 to 3, multinomial logit with u1 = 0,
#                u2 = 0.2 + 0.6 x1 - 0.3 x2 + 0.3 x1 x2 + 0.4 [f1 = 2]
#                     + 0.3 [f1 = 2][f2 = 2] - 0.2 x3^2 + 0.8 x3 - 0.6,
#                u3 = -0.2 - 0.4 x1 + 0.5 x2 - 0.25 x1 x2 + 0.3 [f2 = 3]
#                     - 0.3 [f1 = 3] x2 + 0.3 treat x1
#   fractional   yfrac = logistic(es + N(0, 0.5^2)), with 3% of the rows set
#                to 0 and 3% to 1 (U-chosen)
#   count        months ~ 6 to 36 (integers); ycnt ~ NB2 with mean months
#                exp(-3.4 + 0.5 es) and alpha 0.8 (qnbinom of a uniform);
#                ynonint = ycnt + U(0, 1) on 30% of the rows (a non-integer,
#                non-negative outcome for Poisson pseudo-ML)
#   zi           yzi = 0 with probability logistic(-1 + 0.6 x2 - 0.5 [f1 = 3]),
#                otherwise an NB2 count of mean months exp(-3 + 0.5 es) and
#                alpha 0.5 (qnbinom of a uniform), so that ZINB's maximum is
#                interior (with Poisson counts its alpha runs to the boundary
#                0, X1 Stage A, edge case T05)
#   tobit        ystar = 1 + 0.8 eta - 0.8 mean(eta) + N(0, 1.5^2); ycens =
#                ystar censored below at 0 and above at 4 (two limits);
#                ytr = ystar where ystar > 0, missing otherwise (truncation
#                from below at 0)
#   interval     the same latent ystar; ylo and yhi the bounds of its interval
#                of width 1 on the grid of integers, with ylo missing below
#                -1 (open below), yhi missing above 4 (open above), and 10% of
#                the rows exact (ylo = yhi = ystar)
#   panel        200 units x 6 periods: id, t; a_i ~ N(0, 1); x1 = 0.6 a_i +
#                N(0, 1), x2 ~ N(1, 1) and x3 ~ N(2, 1) time-varying; z ~
#                N(0, 1) and z2 ~ N(0, 1) time-invariant (T20, T21); treat
#                0/1 time-varying; f1 1 to 3 time-varying (labels Low, Mid,
#                High); income = exp(N(3, 0.6^2)), wealth as above, both
#                time-varying; cluster_id = id; w ~ U(0.5, 2.5) per unit,
#                constant within it;
#                y = a_i + 0.5 x1 + 0.3 x2 + 0.4 x1 x2 + 0.6 x1 z + 0.2 [f1 =
#                2] + 0.8 x3 - 0.2 x3^2 + 0.3 treat x1 + N(0, 1); ypos = exp(1 +
#                0.3 (y - mean y) / sd(y) + N(0, 0.3^2)); yihs = max(0, 10 + 8
#                (y - mean y) / sd(y) + N(0, 6^2)); then f2 (1 A, 2 B, 3 C),
#                time-varying, uniform, drawn last (it does not enter y), for
#                the factor x factor term; after the edge cases' variables,
#                hours = exp(N(2, 0.5^2)), time-varying, last (pipeline 85)

source("validation/r_validation_lib.R")
validation_lib_use("Script 74a", c("haven"))

families <- c("ols", "binary", "ordinal", "multinomial", "fractional", "count", "zi", "tobit", "interval", "panel")
n <- 2000
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ddir <- if (nzchar(refdir)) refdir else "validation/data"
dir.create(ddir, showWarnings = FALSE, recursive = TRUE)
f1_lab <- c("Low", "Mid", "High"); f2_lab <- c("A", "B", "C"); f3_lab <- c("No", "Yes")

sim_covariates <- function(n) {
  x1 <- rnorm(n, 0.5, 1)
  x2 <- 1 + 0.5 * x1 + rnorm(n)
  x3 <- rnorm(n, 2, 1)
  x4 <- x1 + rnorm(n, 0, 0.05)
  x6 <- rnorm(n)
  treat <- as.numeric(runif(n) < 0.4)
  f1 <- sample(1:3, n, replace = TRUE, prob = c(0.3, 0.4, 0.3))
  pf2 <- rbind(c(0.6, 0.3, 0.1), c(0.2, 0.5, 0.3), c(0.1, 0.3, 0.6))
  f2 <- vapply(f1, function(k) sample(1:3, 1, prob = pf2[k, ]), 1L)
  f3 <- ifelse(f1 == 3, 1L, 1L + as.integer(runif(n) < 0.4))
  g50 <- sample(rep(1:50, length.out = n))
  income <- exp(rnorm(n, 3, 0.6))
  wealth <- 20 * rnorm(n, 0.3, 1)
  wealth[sample.int(n, n / 10)] <- 0
  hours <- exp(rnorm(n, 2, 0.5))
  x2m <- x2
  x2m[sample.int(n, 100)] <- NA
  cluster_id <- sample(rep(1:40, length.out = n))
  w <- runif(n, 0.5, 2.5)
  data.frame(x1, x2, x3, x4, x5 = 2 * x1, x6, treat, f1, f2, f3, g50, income, wealth, hours, big1 = 1e8 * x1, x2m,
             cluster_id, w)
}
index <- function(d) with(d, 0.5 * x1 - 0.4 * x2 + 0.3 * x1 * x2 + 0.4 * (f1 == 2) - 0.3 * (f1 == 3) + 0.2 * (f2 == 2) -
  0.3 * (f2 == 3) - 0.25 * (f1 == 3) * x2 + 0.35 * (f1 == 2) * (f2 == 2) + 0.3 * treat + 0.25 * treat * x1 + 1.2 * x3 -
  0.2 * x3^2 + 0.3 * log(income) - 0.05 * asinh(wealth) + 0.6 * log(hours) - 0.15 * log(hours)^2)
stdz <- function(e) (e - mean(e)) / sd(e)

out <- list()
for (k in seq_along(families)) {
  fam <- families[k]
  set.seed(74100000 + k)
  if (fam != "panel") {
    d <- sim_covariates(n)
    eta <- index(d); es <- stdz(eta)
  }
  if (fam == "ols") {
    d$y <- 2 + eta + (1 + 0.5 * abs(d$x1)) * rnorm(n)
    d$ypos <- exp(1 + 0.3 * es + rnorm(n, 0, 0.4))
    d$yihs <- pmax(0, 10 + 8 * es + rnorm(n, 0, 6))
  } else if (fam == "binary") {
    d$ybin <- as.numeric(runif(n) < plogis(es - 0.2))
  } else if (fam == "ordinal") {
    lat <- es + rlogis(n)
    d$yord <- as.integer(cut(lat, quantile(lat, c(0, 0.25, 0.55, 0.8, 1)), include.lowest = TRUE))
  } else if (fam == "multinomial") {
    u2 <- with(d, 0.2 + 0.6 * x1 - 0.3 * x2 + 0.3 * x1 * x2 + 0.4 * (f1 == 2) + 0.3 * (f1 == 2) * (f2 == 2) - 0.2 * x3^2 + 0.8 * x3 - 0.6)
    u3 <- with(d, -0.2 - 0.4 * x1 + 0.5 * x2 - 0.25 * x1 * x2 + 0.3 * (f2 == 3) - 0.3 * (f1 == 3) * x2 + 0.3 * treat * x1)
    P <- cbind(1, exp(u2), exp(u3)); P <- P / rowSums(P)
    U <- runif(n)
    d$ymn <- 1L + as.integer(U > P[, 1]) + as.integer(U > P[, 1] + P[, 2])
  } else if (fam == "fractional") {
    yf <- plogis(es + rnorm(n, 0, 0.5))
    U <- runif(n)
    yf[U < 0.03] <- 0; yf[U > 0.97] <- 1
    d$yfrac <- yf
  } else if (fam == "count") {
    d$months <- sample.int(31, n, replace = TRUE) + 5
    mu <- d$months * exp(-3.4 + 0.5 * es)
    d$ycnt <- qnbinom(runif(n), size = 1 / 0.8, mu = mu)
    U <- runif(n); A <- runif(n)
    d$ynonint <- d$ycnt + ifelse(U < 0.3, A, 0)
  } else if (fam == "zi") {
    d$months <- sample.int(31, n, replace = TRUE) + 5
    pz <- plogis(with(d, -1 + 0.6 * x2 - 0.5 * (f1 == 3)))
    mu <- d$months * exp(-3 + 0.5 * es)
    M <- runif(n); U <- runif(n)
    d$yzi <- ifelse(M < pz, 0, qnbinom(U, size = 1 / 0.5, mu = mu))
  } else if (fam == "tobit") {
    ystar <- 1 + 0.8 * (eta - mean(eta)) + rnorm(n, 0, 1.5)
    d$ycens <- pmin(pmax(ystar, 0), 4)
    d$ytr <- ifelse(ystar > 0, ystar, NA)
  } else if (fam == "interval") {
    ystar <- 1 + 0.8 * (eta - mean(eta)) + rnorm(n, 0, 1.5)
    lo <- floor(ystar); hi <- lo + 1
    lo[ystar < -1] <- NA; hi[ystar < -1] <- -1
    hi[ystar >= 4] <- NA; lo[ystar >= 4] <- 4
    ex <- runif(n) < 0.1
    lo[ex] <- ystar[ex]; hi[ex] <- ystar[ex]
    d$ylo <- lo; d$yhi <- hi
  } else if (fam == "panel") {
    N <- 200; Tt <- 6
    id <- rep(1:N, each = Tt); t <- rep(1:Tt, N)
    a <- rnorm(N)
    x1 <- 0.6 * a[id] + rnorm(N * Tt)
    x2 <- rnorm(N * Tt, 1, 1)
    x3 <- rnorm(N * Tt, 2, 1)
    z <- rnorm(N)[id]
    z2 <- rnorm(N)[id]
    treat <- as.numeric(runif(N * Tt) < 0.4)
    f1 <- sample(1:3, N * Tt, replace = TRUE)
    income <- exp(rnorm(N * Tt, 3, 0.6))
    wealth <- 20 * rnorm(N * Tt, 0.3, 1)
    wealth[sample.int(N * Tt, N * Tt / 10)] <- 0
    w <- runif(N, 0.5, 2.5)[id]
    y <- a[id] + 0.5 * x1 + 0.3 * x2 + 0.4 * x1 * x2 + 0.6 * x1 * z + 0.2 * (f1 == 2) + 0.8 * x3 - 0.2 * x3^2 + 0.3 * treat * x1 + rnorm(N * Tt)
    ys <- stdz(y)
    ypos <- exp(1 + 0.3 * ys + rnorm(N * Tt, 0, 0.3))
    yihs <- pmax(0, 10 + 8 * ys + rnorm(N * Tt, 0, 6))
    f2 <- sample(1:3, N * Tt, replace = TRUE)
    # the edge cases' variables (Section 12), drawn last, as the
    # cross-section's: x4 nearly collinear with x1, x5 = 2 x1, x6 (a square
    # without curvature), f3 (never Yes when f1 is High: an empty cell), g50
    # (50 levels, 24 rows each), big1 = 1e8 x1, x2m (x2 missing in 60 rows)
    x4 <- x1 + rnorm(N * Tt, 0, 0.05)
    x6 <- rnorm(N * Tt)
    f3 <- ifelse(f1 == 3, 1L, 1L + as.integer(runif(N * Tt) < 0.4))
    g50 <- sample(rep(1:50, length.out = N * Tt))
    x2m <- x2
    x2m[sample.int(N * Tt, 60)] <- NA
    # hours, for pipeline 85's transformed model (ln hours), drawn after
    # everything else so that no other column changes
    hours <- exp(rnorm(N * Tt, 2, 0.5))
    d <- data.frame(id, t, x1, x2, x3, x4, x5 = 2 * x1, x6, z, z2, treat, f1, f2, f3, g50, income, wealth, hours, big1 = 1e8 * x1, x2m,
                    cluster_id = id, w, y, ypos, yihs)
  }
  out[[fam]] <- d
}

# Checks of the designs the pipelines rely on
cs <- out[setdiff(families, "panel")]
for (fam in names(cs)) {
  d <- cs[[fam]]
  stopifnot(nrow(d) == n, all(table(d$f1, d$f2) >= 30), sum(d$f1 == 3 & d$f3 == 2) == 0, all(table(d$f1[d$f3 == 1]) > 0),
            all(table(d$g50) == 40), min(d$income) > 0, min(d$hours) > 0, any(d$wealth < 0), sum(d$wealth == 0) == n / 10,
            sum(is.na(d$x2m)) == 100, length(unique(d$cluster_id)) == 40)
}
stopifnot(mean(out$ols$yihs == 0) > 0.05, mean(out$ols$yihs == 0) < 0.3, min(out$ols$ypos) > 0,
          mean(out$binary$ybin) > 0.3, mean(out$binary$ybin) < 0.7, all(table(out$ordinal$yord) > 300),
          all(table(out$multinomial$ymn) > 300), all(table(out$multinomial$ymn, out$multinomial$g50) > 0),
          all(table(out$ordinal$yord, out$ordinal$g50) > 0),
          mean(out$count$ycnt == 0) > 0.2, mean(out$count$ynonint != round(out$count$ynonint)) > 0.2,
          mean(out$zi$yzi == 0) > 0.35, mean(out$tobit$ycens == 0) > 0.1, mean(out$tobit$ycens == 4) > 0.03,
          sum(!is.na(out$tobit$ytr)) > 1000, sum(is.na(out$interval$ylo)) > 50, sum(is.na(out$interval$yhi)) > 30,
          length(unique(out$panel$id)) == 200, mean(out$panel$yihs == 0) > 0.05, all(table(out$panel$f1, out$panel$f2) > 50))

num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
for (fam in families) {
  d <- out[[fam]]
  dta <- d; csv <- d
  facs <- intersect(c("f1", "f2", "f3"), names(d))
  for (v in names(d)) {
    if (v %in% facs) {
      lab <- switch(v, f1 = f1_lab, f2 = f2_lab, f3 = f3_lab)
      dta[[v]] <- haven::labelled(as.integer(d[[v]]), labels = setNames(seq_along(lab), lab))
      csv[[v]] <- lab[d[[v]]]
    } else if (is.numeric(d[[v]]) && !all(d[[v]] == round(d[[v]]), na.rm = TRUE)) csv[[v]] <- num(d[[v]])
    else csv[[v]] <- ifelse(is.na(d[[v]]), "", as.character(d[[v]]))
  }
  haven::write_dta(dta, file.path(ddir, paste0("sim_terms_", fam, ".dta")))
  write_csv_lf(csv, file.path(ddir, paste0("sim_terms_", fam, ".csv")))
  cat(sprintf("%-11s %5d rows, %2d columns\n", fam, nrow(d), ncol(d)))
}
validation_lib_check("Script 74a")
cat("Wrote", 2 * length(families), "files in", ddir, "\n")
