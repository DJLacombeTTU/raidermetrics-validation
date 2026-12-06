# 71_r_panel_reference.R
#
# The R references for the Panel Regression analysis (PANEL_SPEC.md,
# Section 4, "The reference grid"): script 70's 25 cases on each of
# sim_panel and sim_panel_unbal, by validation/panel_r_lib.R (base R, no code
# shared with the package). Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/71_r_panel_reference.R
#
# Reads   validation/data/sim_panel.dta and sim_panel_unbal.dta (script 68),
#         or those in the folder named by RAIDERMETRICS_REF_DIR when it is set
# Writes  <refdir>/r_panel_<data>_<case>.rds (50 files; data b = sim_panel,
#         u = sim_panel_unbal), <refdir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
#         and <outdir>/71_r_panel_crosscheck.csv (LF line endings): the
#         reported cross-checks, <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The cases and the model are script 70's. Each rds is list(data, case,
# coef (data.frame term, b, se, stat, pvalue, ll, ul, df), V, fit (named
# numeric, Stata's e() names), test (named numeric, script 70's test names),
# panel (named numeric), omitted, versions). Term names as Stata's: _cons,
# income_k, 2.employment, 2020.year, D.income_k, D.emp2, mean:income_k.
# The CRE model test covers the covariates without the means, as
# xtreg, cre's e(chi2). Distributions: t with the case's df for regress, fe and be (N - K, N - n - k
# or n - K model-based; G - 1 clustered), z for re and cre; 95% intervals.
# Cross-checks, reported and not references (PANEL_SPEC.md, Section 2): plm
# 2.6-7 (within, between, random with random.models = c("within",
# "between"), vcovHC "sss" with FE's correction (N - k)/(N - k - 1)); lm()
# with sandwich::vcovCL (pooled and FD: HC1; weighted FE: HC0 without the
# cluster adjustment, times Stata's factor).

source("validation/r_validation_lib.R")
source("validation/panel_r_lib.R")
validation_lib_use("Script 71", c("haven", "plm", "sandwich"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
cases <- c("pool_model", "pool_cluster", "pool_pw", "pool2_cluster", "pool2_pw", "fe_model", "fe_cluster", "fe_pw", "fe2_model",
           "fe2_cluster", "fe2_pw", "re_model", "re_cluster", "re2_model", "re2_cluster", "cre_model", "cre_cluster", "cre2_model",
           "cre2_cluster", "be_model", "fd_model", "fd_cluster", "fd_pw", "fd2_cluster", "fd2_pw")
targets <- file.path(refdir, paste0("r_panel_", rep(c("b", "u"), each = length(cases)), "_", cases, ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))

fac <- function(v, nm, levs) { M <- sapply(levs[-1], function(l) as.numeric(v == l)); colnames(M) <- paste0(levs[-1], ".", nm); M }
coef_table <- function(b, V, df) {
  se <- sqrt(diag(V)[names(b)])
  st <- b / se
  q <- if (is.finite(df)) qt(0.975, df) else qnorm(0.975)
  p <- if (is.finite(df)) 2 * pt(-abs(st), df) else 2 * pnorm(-abs(st))
  data.frame(term = names(b), b = unname(b), se = unname(se), stat = unname(st), pvalue = unname(p),
             ll = unname(b - q * se), ul = unname(b + q * se), df = if (is.finite(df)) df else NA_real_)
}
cross <- list()
xadd <- function(data, case, tool, quantity, term, r, x) cross[[length(cross) + 1]] <<- data.frame(
  data = data, case = case, tool = tool, quantity = quantity, term = term, reference = r, crosscheck = x,
  rel = if (abs(r) < 1e-6) NA_real_ else abs(x - r) / abs(r))

for (D in c("b", "u")) {
  raw <- haven::read_dta(file.path(datadir, if (D == "b") "sim_panel.dta" else "sim_panel_unbal.dta"))
  d <- data.frame(household = as.integer(raw$household), year = as.numeric(raw$year), y = as.numeric(raw$savings_pct),
                  income_k = as.numeric(raw$income_k), debt_ratio = as.numeric(raw$debt_ratio), educ_yrs = as.numeric(raw$educ_yrs),
                  employment = as.integer(raw$employment), region = as.integer(raw$region), w = as.numeric(raw$hh_weight))
  d <- d[order(d$household, d$year), ]
  id <- d$household; y <- d$y
  yrs <- sort(unique(d$year))
  XA <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, educ_yrs = d$educ_yrs, fac(d$employment, "employment", 1:3),
              fac(d$region, "region", 1:4), `_cons` = 1)
  YD <- fac(d$year, "year", yrs)
  tv <- c("income_k", "debt_ratio", "2.employment", "3.employment")
  XT <- XA[, tv]
  XA2 <- cbind(XA[, colnames(XA) != "_cons"], YD, `_cons` = 1)
  panel <- pr_summary(id, d$year)
  per <- panel[["period"]]
  XF <- cbind(income_k = d$income_k, debt_ratio = d$debt_ratio, emp2 = as.numeric(d$employment == 2), emp3 = as.numeric(d$employment == 3))
  fdd <- pr_fd_data(y, XF, id, d$year, per, colnames(XF))
  fyrs <- sort(unique(fdd$t))
  fdd2 <- pr_fd_data(y, cbind(XF, fac(d$year, "year", c(min(yrs) - 1, fyrs))), id, d$year, per, colnames(XF), paste0(fyrs[-1], ".year"))
  Ti <- as.vector(table(id))
  gstats <- c(N_g = length(Ti), g_min = min(Ti), g_avg = mean(Ti), g_max = max(Ti))
  out <- list()
  put <- function(case, fit, Vt, df, fitv, testv = c()) {
    out[[case]] <<- list(data = D, case = case, coef = coef_table(fit$b, Vt, df), V = Vt, fit = fitv, test = testv,
                         panel = panel, omitted = fit$omitted)
  }
  # pooled and first differences
  for (cs in c("pool_model", "pool_cluster", "pool_pw", "pool2_cluster", "pool2_pw", "fd_model", "fd_cluster", "fd_pw", "fd2_cluster", "fd2_pw")) {
    fd <- startsWith(cs, "fd"); two <- grepl("2_", cs); wt <- endsWith(cs, "_pw"); vt <- if (endsWith(cs, "_model")) "model" else "cluster"
    if (fd) { dd <- if (two) fdd2 else fdd; yy <- dd$y; XX <- dd$X; ii <- dd$id; ww <- if (wt) d$w[dd$keep] else NULL }
    else { yy <- y; XX <- if (two) XA2 else XA; ii <- id; ww <- if (wt) d$w else NULL }
    f <- pr_pool(yy, XX, ii, ww)
    tst <- f$test[[vt]]
    put(cs, f, f$V[[vt]], tst[["df2"]],
        c(N = f$N, N_clust = if (vt == "cluster") f$G else NA, df_r = tst[["df2"]], F = tst[["F"]], df_m = tst[["df1"]], r2 = f$r2, rmse = f$rmse, rss = f$rss))
  }
  # fixed effects
  for (cs in c("fe_model", "fe_cluster", "fe_pw", "fe2_model", "fe2_cluster", "fe2_pw")) {
    two <- grepl("2_", cs); wt <- endsWith(cs, "_pw"); vt <- if (endsWith(cs, "_model")) "model" else "cluster"
    f <- pr_fe(y, if (two) cbind(XT, YD) else XT, id, if (wt) d$w else NULL)
    tst <- f$test[[vt]]
    fv <- c(N = f$N, gstats, N_clust = if (vt == "cluster") f$G else NA, df_r = tst[["df2"]], F = tst[["F"]], df_b = tst[["df1"]], p = tst[["p"]],
            r2_w = f$r2_w, r2_b = f$r2_b, r2_o = f$r2_o, sigma_u = f$sigma_u, sigma_e = f$sigma_e, rho = f$rho, corr = f$corr,
            df_a = f$n - 1, rss = f$rss)
    if (vt == "model") fv <- c(fv, F_f = f$F_f[["F"]], p_f = f$F_f[["p"]])
    put(cs, f, f$V[[vt]], tst[["df2"]], fv)
    if (cs == "fe_model") fe1 <- f
    if (cs == "fe2_model") fe2 <- f
  }
  # random effects and correlated random effects
  re_fits <- list()
  for (cs in c("re_model", "re_cluster", "re2_model", "re2_cluster", "cre_model", "cre_cluster", "cre2_model", "cre2_cluster")) {
    two <- grepl("2_", cs); vt <- if (endsWith(cs, "_model")) "model" else "cluster"
    X <- if (two) XA2 else XA
    f <- if (startsWith(cs, "cre")) pr_cre(y, X, id, c(tv, if (two) colnames(YD))) else pr_re(y, X, id)
    # the model test: the slopes; under the Mundlak correction the covariates'
    # slopes without the means (xtreg_cre.ado's test of its covariates)
    mt <- if (startsWith(cs, "cre")) pr_wald(f$b, f$V[[vt]], setdiff(names(f$b), c("_cons", grep("^mean:", names(f$b), value = TRUE)))) else f$test[[vt]]
    fv <- c(N = f$N, gstats, N_clust = if (vt == "cluster") f$G else NA, chi2 = mt[["chi2"]], p = mt[["p"]],
            r2_w = f$r2_w, r2_b = f$r2_b, r2_o = f$r2_o, sigma_u = f$sigma_u, sigma_e = f$sigma_e, rho = f$rho, Tbar = length(Ti) / sum(1 / Ti))
    fv <- c(fv, if (f$balanced) c(theta = f$theta[1]) else c(thta_min = f$theta_q[["min"]], thta_50 = f$theta_q[["p50"]], thta_max = f$theta_q[["max"]]))
    if (startsWith(cs, "cre")) fv <- c(fv, chi2_mundlak = f$mundlak[[vt]][["chi2"]], df_mundlak = f$mundlak[[vt]][["df"]], p_mundlak = f$mundlak[[vt]][["p"]])
    tests <- c()
    if (cs %in% c("re_model", "re2_model")) {
      fe <- if (two) fe2 else fe1
      h <- pr_hausman(fe$b, fe$V$model, f$b, f$V$model, fe$sigma_e, f$rmse, "sigmamore")
      tests <- c(haus_chi2 = h[["chi2"]], haus_df = h[["df"]], haus_p = h[["p"]], haus_rank = h[["df"]])
      if (!two) {
        bp <- pr_bp(pr_pool(y, XA, id)$e, id, f$sigma_u)
        tests <- c(tests, lm = bp[["lm"]], lm_p = bp[["p"]])
      }
    }
    if (cs %in% c("re_cluster", "re2_cluster")) {
      hr <- pr_hausman_robust(y, X, id, c(tv, if (two) colnames(YD)))
      tests <- c(hr_chi2 = hr$chi2[["chi2"]], hr_df = hr$chi2[["df"]], hr_p = hr$chi2[["p"]])
    }
    put(cs, f, f$V[[vt]], Inf, fv, tests)
    re_fits[[cs]] <- f
  }
  # between
  f <- pr_be(y, XA, id)
  put("be_model", f, f$V$model, f$n - f$K, c(N = length(y), gstats, df_r = f$n - f$K, F = f$test$model[["F"]], p = f$test$model[["p"]],
                                             r2_b = f$r2_b, r2_w = f$r2_w, r2_o = f$r2_o, rmse = f$rmse))
  for (cs in names(out)) {
    r <- out[[cs]]
    r$versions <- c(R = as.character(getRversion()))
    saveRDS(r, file.path(refdir, paste0("r_panel_", D, "_", cs, ".rds")))
  }
  cat(sprintf("data %s: %d references written\n", D, length(out)))

  # Cross-checks (reported) ---------------------------------------------------
  pd <- plm::pdata.frame(transform(d, employment = factor(employment), region = factor(region)), index = c("household", "year"))
  pm <- function(nm) sub("^employment([23])$", "\\1.employment", sub("^region([234])$", "\\1.region", sub("^\\(Intercept\\)$", "_cons", nm)))
  chk <- function(case, tool, b, V) {
    r <- out[[case]]; names(b) <- pm(names(b)); dimnames(V) <- list(names(b), names(b))
    for (t in intersect(names(b), r$coef$term)) {
      xadd(D, case, tool, "b", t, r$coef$b[r$coef$term == t], b[[t]])
      xadd(D, case, tool, "V", t, r$V[t, t], V[t, t])
    }
  }
  mw <- plm::plm(y ~ income_k + debt_ratio + employment, pd, model = "within")
  N <- nrow(d); k <- 4
  chk("fe_model", "plm within", coef(mw), vcov(mw))
  chk("fe_cluster", "plm within, vcovHC sss x (N-k)/(N-k-1)", coef(mw), plm::vcovHC(mw, method = "arellano", type = "sss", cluster = "group") * (N - k) / (N - k - 1))
  mr <- plm::plm(y ~ income_k + debt_ratio + educ_yrs + employment + region, pd, model = "random", random.models = c("within", "between"))
  chk("re_model", "plm random, random.models within, between", coef(mr), vcov(mr))
  chk("re_cluster", "plm random, vcovHC sss", coef(mr), plm::vcovHC(mr, method = "arellano", type = "sss", cluster = "group"))
  xadd(D, "re_model", "plm ercomp", "sigma_u", "", out$re_model$fit[["sigma_u"]], sqrt(plm::ercomp(mr)$sigma2[["id"]]))
  mb <- plm::plm(y ~ income_k + debt_ratio + educ_yrs + employment + region, pd, model = "between")
  chk("be_model", "plm between", coef(mb), vcov(mb))
  dl <- transform(d, employment = factor(employment), region = factor(region), hh = factor(household))
  lp <- lm(y ~ income_k + debt_ratio + educ_yrs + employment + region, dl)
  chk("pool_cluster", "lm + vcovCL HC1", coef(lp), sandwich::vcovCL(lp, cluster = ~household, type = "HC1"))
  lpw <- lm(y ~ income_k + debt_ratio + educ_yrs + employment + region, dl, weights = w)
  chk("pool_pw", "lm weights + vcovCL HC1", coef(lpw), sandwich::vcovCL(lpw, cluster = ~household, type = "HC1"))
  lfw <- lm(y ~ income_k + debt_ratio + employment + hh, dl, weights = w)
  q <- length(Ti) / (length(Ti) - 1) * (N - 1) / (N - k - 1)
  Vf <- sandwich::vcovCL(lfw, cluster = ~household, type = "HC0", cadjust = FALSE) * q
  keep <- c("income_k", "debt_ratio", "employment2", "employment3")
  chk("fe_pw", "lm + factor(unit), weights; vcovCL HC0 x Stata's factor", coef(lfw)[keep], Vf[keep, keep])
  fdf <- data.frame(dy = fdd$y, fdd$X[, colnames(fdd$X) != "_cons"], hh = fdd$id, w = d$w[fdd$keep], check.names = FALSE)
  names(fdf) <- c("dy", "D.income_k", "D.debt_ratio", "D.emp2", "D.emp3", "hh", "w")
  lf <- lm(dy ~ ., data = fdf[, c("dy", "D.income_k", "D.debt_ratio", "D.emp2", "D.emp3")])
  bf <- coef(lf); names(bf) <- gsub("`", "", names(bf)); Vlf <- sandwich::vcovCL(lf, cluster = fdf$hh, type = "HC1"); dimnames(Vlf) <- list(names(bf), names(bf))
  chk("fd_cluster", "lm on the differences + vcovCL HC1", bf, Vlf)
  mc <- re_fits$cre_model
  dm <- transform(dl, m_inc = ave(income_k, household), m_debt = ave(debt_ratio, household),
                  m_e2 = ave(as.numeric(employment == "2"), household), m_e3 = ave(as.numeric(employment == "3"), household))
  pdm <- plm::pdata.frame(dm, index = c("household", "year"))
  # plm's between regression keeps the means beside xbar, so it is singular:
  # recorded, not compared (Stata's _rmcoll drops them)
  mcre <- tryCatch(plm::plm(y ~ income_k + debt_ratio + educ_yrs + employment + region + m_inc + m_debt + m_e2 + m_e3, pdm, model = "random",
                            random.models = c("within", "between")), error = function(e) e)
  if (inherits(mcre, "error")) {
    cross[[length(cross) + 1]] <- data.frame(data = D, case = "cre_model", tool = "plm random on the Mundlak formula", quantity = "error",
                                             term = conditionMessage(mcre), reference = NA_real_, crosscheck = NA_real_, rel = NA_real_)
  } else {
    bc <- coef(mcre); names(bc) <- sub("^m_inc$", "mean:income_k", sub("^m_debt$", "mean:debt_ratio", sub("^m_e2$", "mean:2.employment", sub("^m_e3$", "mean:3.employment", names(bc)))))
    chk("cre_model", "plm random on the Mundlak formula", bc, vcov(mcre))
  }
}
cr <- do.call(rbind, cross)
con <- file(file.path(outdir, "71_r_panel_crosscheck.csv"), open = "wb"); utils::write.csv(cr, con, row.names = FALSE); close(con)
cat(sprintf("cross-checks: %d values; largest relative difference %.3g (%s, %s)\n", nrow(cr), max(cr$rel, na.rm = TRUE),
            cr$case[which.max(cr$rel)], cr$tool[which.max(cr$rel)]))
validation_lib_check("Script 71")
