# 90b_r_panel_serial.R
#
# The R references for Panel Regression's test for serial correlation
# (DIAGNOSTICS_SPEC.md, Section 4.4; pipeline 90): every spec of
# 90_stata_panel_serial.do, by hand, independently of the module and of Stata
# (the owner's decision of 2026-11-21: the by-hand regressions are the
# independent R reference). For each unit, with the time step delta,
# Delta v_it = v_it - v_i,t-delta where both rows exist; OLS without an
# intercept of Delta y on Delta X; its residuals e; OLS without an intercept
# of e_it on e_i,t-delta where both exist; the cluster-robust variance by
# unit with Stata's G/(G - 1)(N - 1)/(N - k) (k = 1); F = ((rho + 0.5)/se)^2
# on (1, G - 1). Cross-check, reported, not a reference:
# plm::pwfdtest(h0 = "fe") on the balanced panel (it differs by about 4%,
# Section 10.1, Q-PN1).
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/90b_r_panel_serial.R
#
# Reads   validation/data/sim_panel.dta, sim_panel_unbal.dta,
#         sim_terms_panel.dta; <datadir>/sim_diag_panel.dta (script 87a),
#         <datadir> the folder named by RAIDERMETRICS_REF_DIR when it is set,
#         otherwise validation/data
# Writes  <refdir>/r_diag_panel.rds (the long form of terms_r_lib.R), <refdir>
#         the folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; <outdir>/90b_r_panel_crosscheck.csv
#         (validation/output, or the same folder when RAIDERMETRICS_REF_DIR is
#         set)

source("validation/r_validation_lib.R")
validation_lib_use("Script 90b", c("haven", "plm"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_diag_panel.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
rd <- function(dir, f) as.data.frame(haven::zap_labels(haven::read_dta(file.path(dir, f))))

wooldridge <- function(d, unit, time, y, xs, step = 1) {
  d <- d[order(d[[unit]], d[[time]]), ]
  key <- paste(d[[unit]], d[[time]])
  prev <- match(paste(d[[unit]], d[[time]] - step), key)
  ok <- !is.na(prev)
  D <- as.matrix(d[ok, c(y, xs)]) - as.matrix(d[prev[ok], c(y, xs)])
  f <- lm.fit(D[, -1, drop = FALSE], D[, 1])
  e <- rep(NA_real_, nrow(d)); e[ok] <- f$residuals
  lag <- ifelse(is.na(prev), NA, e[ifelse(is.na(prev), 1, prev)])
  use <- !is.na(e) & !is.na(lag)
  ee <- e[use]; el <- lag[use]; g <- d[[unit]][use]
  rho <- sum(ee * el) / sum(el^2)
  u <- ee - rho * el
  N <- length(ee); G <- length(unique(g))
  sg <- tapply(el * u, g, sum)
  V <- G / (G - 1) * (N - 1) / (N - 1) * sum(sg^2) / sum(el^2)^2
  Fst <- (rho + 0.5)^2 / V
  c(rho = rho, se = sqrt(V), N = N, G = G, F = Fst, df = 1, df_r = G - 1, p = pf(Fst, 1, G - 1, lower.tail = FALSE))
}
out <- list()
add <- function(spec, r) out[[length(out) + 1]] <<- data.frame(family = "panel", model = "serial", case = "cluster", spec = spec,
  block = "serial", eq = "", term = "", col = "", quantity = names(r), value = unname(r), stringsAsFactors = FALSE)

pv <- c("income_k", "debt_ratio")
bal <- rd("validation/data", "sim_panel.dta")
add("balanced", wooldridge(bal, "household", "year", "savings_pct", pv))
bal$incdebt <- bal$income_k * bal$debt_ratio
add("product", wooldridge(bal, "household", "year", "savings_pct", c(pv, "incdebt")))
for (yr in 2020:2024) bal[[paste0("yd", yr - 2018)]] <- as.numeric(bal$year == yr)
add("timedummies", wooldridge(bal, "household", "year", "savings_pct", c(pv, paste0("yd", 2:6))))
add("unbal", wooldridge(rd("validation/data", "sim_panel_unbal.dta"), "household", "year", "savings_pct", pv))
bie <- rd("validation/data", "sim_panel.dta"); bie <- bie[bie$year %% 2 == 0, ]
add("biennial", wooldridge(bie, "household", "year", "savings_pct", pv, step = 2))
tp <- rd("validation/data", "sim_terms_panel.dta"); tp$x1x2 <- tp$x1 * tp$x2; tp$lninc <- log(tp$income)
add("terms", wooldridge(tp, "id", "t", "y", c("x1", "x2", "x1x2", "lninc")))
add("diag", wooldridge(rd(datadir, "sim_diag_panel.dta"), "household", "year", "savings_pct", pv))

res <- do.call(rbind, out)
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(res, target)
fdm <- plm::plm(savings_pct ~ income_k + debt_ratio, data = plm::pdata.frame(rd("validation/data", "sim_panel.dta"), index = c("household", "year")), model = "fd")
pw <- plm::pwfdtest(fdm, h0 = "fe")
Fb <- res$value[res$spec == "balanced" & res$quantity == "F"]
x <- data.frame(spec = "balanced", item = "F against plm::pwfdtest(h0 = 'fe')", reference = Fb, crosscheck = unname(pw$statistic),
                reldiff = abs(Fb - unname(pw$statistic)) / Fb)
con <- file(file.path(outdir, "90b_r_panel_crosscheck.csv"), open = "wb"); utils::write.csv(x, con, row.names = FALSE); close(con)
cat("wrote", target, ":", nrow(res), "rows; pwfdtest cross-check (reported):\n"); print(x, row.names = FALSE)
validation_lib_check("Script 90b")
