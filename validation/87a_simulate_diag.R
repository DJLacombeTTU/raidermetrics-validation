# 87a_simulate_diag.R
#
# The simulated data of 1.2.0's diagnostic pipelines (DIAGNOSTICS_SPEC.md,
# Section 11.1): data with a known departure for the references' non-null
# cases, which the bundled data and 1.1.0's terms data do not have.
#   ols       n = 300: y with heteroskedastic, skewed errors (pipeline 87)
#   ols_big   n = 6,000: normal errors, for Shapiro-Wilk above R's 5,000 limit
#             (V1-B; pipeline 87)
#   tobit     n = 1,000: ynorm (normal errors), yhet (sigma varying with x1),
#             yskew (skewed errors), each censored at 0 and 10 (pipelines 88,
#             88d)
#   binary    n = 1,500: ybin from a probit with a square of x1 omitted from
#             the fitted model (a misspecified index; pipelines 89, 91)
#   panel     120 households over 2019 to 2024 with AR(1) idiosyncratic
#             errors (rho = 0.5) and a unit effect; 20 households miss 2021
#             (gaps; pipeline 90)
# Every data set has x1, x2 (normal), f1 (Low, Mid, High), cluster_id and a
# probability weight w (the panel: hh_weight, constant within a household).
# Seeds: set.seed(87100000 + k) for the data set in position k of `sets`.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/87a_simulate_diag.R
#
# Writes  <ddir>/sim_diag_<set>.dta and .csv (factors as value-labelled
#         integers in the .dta, as labels in the .csv; numbers with 17
#         significant digits), <ddir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/data
#         (committed: hard rule 4 allows simulated data)

source("validation/r_validation_lib.R")
validation_lib_use("Script 87a", c("haven"))

ddir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
if (!nzchar(ddir)) ddir <- "validation/data"
dir.create(ddir, showWarnings = FALSE, recursive = TRUE)
f1_lab <- c("Low", "Mid", "High")
sets <- c("ols", "ols_big", "tobit", "binary", "panel")

cs_base <- function(n, G) {
  cl <- sort(rep_len(seq_len(G), n))
  x1 <- rnorm(n); x2 <- rnorm(n)
  f1 <- sample(1:3, n, replace = TRUE, prob = c(0.3, 0.4, 0.3))
  w <- round(runif(n, 0.5, 2.5), 6)
  data.frame(x1 = x1, x2 = x2, f1 = f1, cluster_id = cl, w = w)
}
fx <- function(f1) 0.4 * (f1 == 2) + 0.9 * (f1 == 3)

out <- list()
for (k in seq_along(sets)) {
  set.seed(87100000 + k)
  s <- sets[k]
  if (s == "ols") {
    d <- cs_base(300, 20)
    e <- (1 + 0.8 * abs(d$x1)) * (rchisq(300, 3) - 3) / sqrt(6)
    d$y <- 1 + 0.5 * d$x1 - 0.3 * d$x2 + fx(d$f1) + e
  } else if (s == "ols_big") {
    d <- cs_base(6000, 60)
    d$y <- 1 + 0.5 * d$x1 - 0.3 * d$x2 + fx(d$f1) + rnorm(6000)
  } else if (s == "tobit") {
    d <- cs_base(1000, 40)
    m <- 2 + 1.5 * d$x1 - 1 * d$x2 + 1.2 * fx(d$f1)
    cens <- function(ys) pmin(pmax(ys, 0), 10)
    d$ynorm <- cens(m + 3 * rnorm(1000))
    d$yhet <- cens(m + 3 * exp(0.35 * d$x1) * rnorm(1000))
    d$yskew <- cens(m + 3 * (rchisq(1000, 3) - 3) / sqrt(6))
  } else if (s == "binary") {
    d <- cs_base(1500, 30)
    d$ybin <- as.integer(runif(1500) < pnorm(-0.5 + 0.8 * d$x1 + 0.4 * d$x1^2 - 0.5 * d$x2 + 0.5 * fx(d$f1)))
  } else if (s == "panel") {
    N <- 120; Tt <- 6
    a <- rnorm(N)
    hh <- rep(seq_len(N), each = Tt); yr <- rep(2019:2024, N)
    inc <- 40 + 10 * a[hh] + rnorm(N * Tt, sd = 8)
    debt <- pmax(0.05, 0.4 + 0.1 * rnorm(N * Tt))
    e <- numeric(N * Tt)
    for (i in seq_len(N)) {
      r <- which(hh == i)
      u <- rnorm(Tt)
      e[r[1]] <- u[1] / sqrt(1 - 0.25)
      for (t in 2:Tt) e[r[t]] <- 0.5 * e[r[t - 1]] + u[t]
    }
    sav <- 5 + 0.1 * inc - 3 * debt + 2 * a[hh] + 2 * e
    d <- data.frame(household = hh, year = yr, savings_pct = sav, income_k = inc, debt_ratio = debt,
                    hh_weight = round(runif(N, 0.5, 2.5), 6)[hh])
    d <- d[!(d$household %in% 1:20 & d$year == 2021), ]
  }
  out[[s]] <- d
}
stopifnot(mean(out$tobit$yskew == 0) > 0.1, mean(out$tobit$yskew == 10) > 0.02, mean(out$tobit$yhet == 0) > 0.1,
          mean(out$binary$ybin) > 0.3, mean(out$binary$ybin) < 0.7, nrow(out$panel) == 700)

num <- function(x) ifelse(is.na(x), "", sprintf("%.17g", x))
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
for (s in sets) {
  d <- out[[s]]
  dta <- d; csv <- d
  for (v in names(d)) {
    if (v == "f1") {
      dta[[v]] <- haven::labelled(as.integer(d[[v]]), labels = setNames(seq_along(f1_lab), f1_lab))
      csv[[v]] <- f1_lab[d[[v]]]
    } else if (is.numeric(d[[v]]) && !all(d[[v]] == round(d[[v]]), na.rm = TRUE)) csv[[v]] <- num(d[[v]])
    else csv[[v]] <- ifelse(is.na(d[[v]]), "", as.character(d[[v]]))
  }
  haven::write_dta(dta, file.path(ddir, paste0("sim_diag_", s, ".dta")))
  write_csv_lf(csv, file.path(ddir, paste0("sim_diag_", s, ".csv")))
  cat(sprintf("%-8s %5d rows, %2d columns\n", s, nrow(d), ncol(d)))
}
validation_lib_check("Script 87a")
cat("Wrote", 2 * length(sets), "files in", ddir, "\n")
