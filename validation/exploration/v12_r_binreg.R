# v12_r_binreg.R
#
# Exploratory, for phase V1 of version 1.2.0: the R check of
# v12_stata_binreg.do (DIAGNOSTICS_SPEC.md Section 10, Q-B1, Q-B2), from
# Stata's own fitted probabilities (v12_binreg_p.csv):
#   Q-B1  the Hosmer-Lemeshow statistic, df and number of groups, with the
#         groups formed by the rule transcribed from Stata's lfit.ado
#         (version 3.4.7: HosLem, Quantile, Qportion; Section 10.1)
#   Q-B2  the area under the ROC curve (Mann-Whitney, ties 1/2) and DeLong's
#         SE and interval, transcribed from roctab.ado (_delongse_wrk,
#         MYDIspl: the interval clipped to [0, 1])
# Nothing it writes is a reference file; it writes only to V12_OUT.
# Run from the repository root after v12_stata_binreg.do, with V12_OUT set.
# Reads   <V12_OUT>/v12_stata_binreg.dta, v12_binreg_p.csv
# Writes  <V12_OUT>/v12_r_binreg.csv  (case, quantity, stata, r, reldiff)

source("validation/r_validation_lib.R")
validation_lib_use("v12_r_binreg.R", c("haven"))
out <- Sys.getenv("V12_OUT")
if (!nzchar(out)) stop("V12_OUT is not set")
st <- as.data.frame(haven::read_dta(file.path(out, "v12_stata_binreg.dta")))
sv <- function(case, q) { v <- st$value[st$case == case & st$quantity == q]; if (length(v) != 1) NA_real_ else v }
res <- list()
cmp <- function(case, q, stata, r) {
  rel <- abs(stata - r) / max(abs(stata), 1e-300)
  res[[length(res) + 1]] <<- data.frame(case = case, quantity = q, stata = stata, r = r, reldiff = rel)
}

# hl() removed in 1.4.1 (2026-12-05); this script is not run again (PATCH_1_4_1_SPEC.md, Section 7)
# DeLong (roctab's default)
delong <- function(y, p, level = 95) {
  a <- p[y == 1]; b <- p[y == 0]
  na <- length(a); nn <- length(b)
  psi <- function(x, z) (x > z) + 0.5 * (x == z)
  V10 <- vapply(a, function(x) sum(psi(x, b)) / nn, 0)
  V01 <- vapply(b, function(z) sum(psi(a, z)) / na, 0)
  area <- mean(V10)
  se <- sqrt(sum((V10 - area)^2) / (na - 1) / na + sum((V01 - area)^2) / (nn - 1) / nn)
  z <- qnorm(0.5 + level / 200)
  c(area = area, se = se, lb = max(area - z * se, 0), ub = min(area + z * se, 1))
}

d <- read.csv(file.path(out, "v12_binreg_p.csv"))
# the export holds two empty rows beyond the 2,000 (observations that estat gof's
# grouping added to the data during the do-file's run); they are not data
d <- d[!is.na(d$row) & !is.na(d$ybin), ]
stopifnot(nrow(d) == 2000)
for (cs in list(list("logit", "p_logit", c(10, 5)), list("probit", "p_probit", 10), list("f1only", "p_f1", c(10, 3)))) {
  for (G in cs[[3]]) {
    h <- hl(d$ybin, d[[cs[[2]]]], G)
    cmp(cs[[1]], paste0("g", G, "_chi2"), sv(cs[[1]], paste0("g", G, "_chi2")), h[["chi2"]])
    cmp(cs[[1]], paste0("g", G, "_df"), sv(cs[[1]], paste0("g", G, "_df")), h[["df"]])
    cmp(cs[[1]], paste0("g", G, "_m"), sv(cs[[1]], paste0("g", G, "_m")), h[["m"]])
  }
}
for (cs in list(c("logit", "p_logit"), c("probit", "p_probit"))) {
  r <- delong(d$ybin, d[[cs[2]]])
  for (q in names(r)) cmp(cs[1], q, sv(cs[1], q), r[[q]])
}
tab <- do.call(rbind, res)
write.csv(tab, file.path(out, "v12_r_binreg.csv"), row.names = FALSE)
print(tab, row.names = FALSE, digits = 12)
validation_lib_check("v12_r_binreg.R")
