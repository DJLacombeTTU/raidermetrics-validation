# 88e_r_cm_boot.R
#
# R's parametric bootstrap of the Tobit family's CM statistic
# (DIAGNOSTICS_SPEC.md, Sections 4.2 and 11.3; pipeline 88e), at B = 9,999
# replicates per case, with the draws Section 4.2 specifies for the module:
# set.seed(12345, kind = "Mersenne-Twister", normal.kind = "Inversion",
# sample.kind = "Rejection"), then for r = 1 .. B one rnorm(n) in row order,
# y* = xb + sigma e, mapped to the case's observation intervals (Tobit:
# censored at the limits; the bands: the cell of the grid of the bounds'
# finite values, V0-D (a)), refitted from the estimate by limreg_r_lib.R's
# Newton fit (independent of the module and of Stata), a refit that does not
# converge left out; the CM statistic of each, n R^2 (uncentered) of 1 on the
# scores in (b, ln sigma) and the moment contributions; p = (1 + x)/(B_ok + 1)
# (V1-D). Same cases as 88_stata_cm_boot.do: tobit, band, dskew, dnorm.
# The module, drawing the same way, gives this p-value exactly (Section 11.3).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/88e_r_cm_boot.R
# The environment variable D_REPS, when set, replaces B: for timing only
# (rule 16 from 1.1.0), never for a reference.
#
# Reads   validation/data/sim_tobit.dta; <datadir>/sim_diag_tobit.dta (script
#         87a), <datadir> the folder named by RAIDERMETRICS_REF_DIR when it is
#         set, otherwise validation/data
# Writes  <refdir>/r_diag_cmboot.rds (the long form of terms_r_lib.R), <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 88e", c("haven"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
B <- 9999L
target <- file.path(refdir, "r_diag_cmboot.rds")
if (nzchar(Sys.getenv("D_REPS"))) { B <- as.integer(Sys.getenv("D_REPS")); target <- file.path(refdir, paste0("timing_88e_", B, ".rds")) }
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
rd <- function(dir, f) as.data.frame(haven::zap_labels(haven::read_dta(file.path(dir, f))))

# the moment contributions of rows (l, u: -Inf/Inf open; l == u a point)
moments <- function(mu, sg, l, u) {
  pt <- l == u
  m3 <- m4 <- numeric(length(mu))
  z <- (u[pt] - mu[pt]) / sg; m3[pt] <- z^3; m4[pt] <- z^4 - 3
  zl <- (l[!pt] - mu[!pt]) / sg; zu <- (u[!pt] - mu[!pt]) / sg
  P <- ifelse(zl > 0, pnorm(zl, lower.tail = FALSE) - pnorm(zu, lower.tail = FALSE), pnorm(zu) - pnorm(zl))
  fl <- ifelse(is.finite(zl), dnorm(zl), 0); fu <- ifelse(is.finite(zu), dnorm(zu), 0)
  zl0 <- ifelse(is.finite(zl), zl, 0); zu0 <- ifelse(is.finite(zu), zu, 0)
  m3[!pt] <- ((zl0^2 + 2) * fl - (zu0^2 + 2) * fu) / P
  m4[!pt] <- ((zl0^3 + 3 * zl0) * fl - (zu0^3 + 3 * zu0) * fu) / P
  list(m3 = m3, m4 = m4)
}
cm_of <- function(f, X, rows) {
  k <- ncol(X)
  m <- moments(drop(X %*% f$th[1:k]), exp(f$th[[k + 1]]), rows$l, rows$u)
  G <- cbind(f$S, m$m3, m$m4)
  sum(qr.fitted(qr(G), rep(1, nrow(G)))^2)
}
band_rows <- function(ys) {
  lo <- ifelse(ys <= 0, NA, ifelse(ys <= 3, 0, ifelse(ys <= 6, 3, ifelse(ys <= 10, 6, ifelse(ys <= 15, 10, 15)))))
  hi <- ifelse(ys <= 0, 0, ifelse(ys <= 3, 3, ifelse(ys <= 6, 6, ifelse(ys <= 10, 10, ifelse(ys <= 15, 15, NA)))))
  lim_rows(NULL, "interval", lo = lo, hi = hi)
}

out <- list()
boot <- function(spec, model, X, rows0, rowfun) {
  f0 <- lim_fit(X, rows0)
  stopifnot(f0$converged)
  cm0 <- cm_of(f0, X, rows0)
  k <- ncol(X); xb <- drop(X %*% f0$th[1:k]); sg <- exp(f0$th[[k + 1]])
  set.seed(12345, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  cms <- rep(NA_real_, B)
  t0 <- proc.time()[["elapsed"]]
  for (r in seq_len(B)) {
    ys <- xb + sg * rnorm(length(xb))
    rows <- rowfun(ys)
    fr <- tryCatch(lim_fit(X, rows, start = f0$th), error = function(e) NULL)
    if (!is.null(fr) && fr$converged) cms[r] <- cm_of(fr, X, rows)
  }
  secs <- proc.time()[["elapsed"]] - t0
  ok <- sum(!is.na(cms)); x <- sum(cms >= cm0, na.rm = TRUE)
  cat(sprintf("%-6s B = %d, converged %d, x = %d, p = %.6f, %.1f s\n", spec, B, ok, x, (1 + x) / (ok + 1), secs))
  vals <- c(cm = cm0, B = B, B_ok = ok, x = x, p = (1 + x) / (ok + 1))
  out[[length(out) + 1]] <<- data.frame(family = "limreg", model = model, case = "oim", spec = spec, block = "boot", eq = "", term = "",
                                        col = "", quantity = names(vals), value = unname(vals), stringsAsFactors = FALSE)
}
design <- function(d) cbind(`_cons` = 1, x1 = d$x1, x2 = d$x2, f1_2 = as.numeric(d$f1 == 2), f1_3 = as.numeric(d$f1 == 3))

tb <- rd("validation/data", "sim_tobit.dta")
X <- design(tb)
boot("tobit", "tobit", X, lim_rows(tb$contrib_pct, "tobit", 0, 15), function(ys) lim_rows(ys, "tobit", 0, 15))
# the bands: every row's interval one cell of the grid 0, 3, 6, 10, 15 (V0-D (a))
fin <- sort(unique(c(tb$contrib_lo, tb$contrib_hi)))
stopifnot(identical(fin, c(0, 3, 6, 10, 15)))
cell_ok <- with(tb, (is.na(contrib_lo) & contrib_hi == 0) | (is.na(contrib_hi) & contrib_lo == 15) |
                  (!is.na(contrib_lo) & !is.na(contrib_hi) & match(contrib_hi, fin) == match(contrib_lo, fin) + 1))
stopifnot(all(cell_ok))
boot("band", "interval", X, lim_rows(NULL, "interval", lo = tb$contrib_lo, hi = tb$contrib_hi), band_rows)
dg <- rd(datadir, "sim_diag_tobit.dta")
Xd <- design(dg)
boot("dskew", "tobit", Xd, lim_rows(dg$yskew, "tobit", 0, 10), function(ys) lim_rows(ys, "tobit", 0, 10))
boot("dnorm", "tobit", Xd, lim_rows(dg$ynorm, "tobit", 0, 10), function(ys) lim_rows(ys, "tobit", 0, 10))

res <- do.call(rbind, out)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(res, target)
cat("wrote", target, ":", nrow(res), "rows\n")
validation_lib_check("Script 88e")
