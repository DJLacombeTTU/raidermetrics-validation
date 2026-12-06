# z0_r_zi.R
#
# Exploratory, for zero inflation (COUNT_SPEC.md, Phase Z0). Run after
# z0_stata_zi.do, from the repository root, with Z0_OUT set to the same
# folder:
#   $env:Z0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\z0_work"
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/z0_r_zi.R
#
# It fits every Stata case again with the hand-written zero-inflated
# likelihood of z0_zi_lib.R (the main reference: analytic score and observed
# information, Newton to g'I^-1 g < 1e-24) and with pscl::zeroinfl, and
# compares estimates, variances, margins, log likelihoods and the tests. It
# classifies the existence cases by linear programming and records what each
# tool does with them. Nothing it writes is a reference file; it writes only
# to Z0_OUT:
#   z0_r_compare.csv   case, quantity, term, stata, r, diff (relative, or on
#                      the correlation scale for an off-diagonal element)
#   z0_r_behavior.csv  case, tool, item, value, text
#
# Packages from the validation library: haven, sandwich, numDeriv, lpSolve
# and pscl (validation/r_validation_packages.csv).

source("validation/r_validation_lib.R")
validation_lib_use("z0_r_zi.R", c("haven", "sandwich", "numDeriv", "lpSolve", "pscl"))
source("validation/exploration/z0_zi_lib.R")
suppressPackageStartupMessages({
  library(haven); library(sandwich); library(numDeriv); library(lpSolve); library(pscl)
})

out <- Sys.getenv("Z0_OUT")
if (!nzchar(out)) stop("Z0_OUT is not set")
d <- as.data.frame(zap_labels(read_dta(file.path(out, "z0_data.dta"))))
st <- as.data.frame(zap_labels(read_dta(file.path(out, "z0_stata_results.dta"))))
cat("data", nrow(d), "rows; Stata results", nrow(st), "rows\n")

cmp <- list(); beh <- list()
add_cmp <- function(case, quantity, term, s, r, diff) {
  cmp[[length(cmp) + 1]] <<- data.frame(case = case, quantity = quantity, term = term, stata = s, r = r, diff = diff)
}
add_beh <- function(case, tool, item, value = NA_real_, text = "") {
  beh[[length(beh) + 1]] <<- data.frame(case = case, tool = tool, item = item, value = as.numeric(value), text = as.character(text))
}
rel <- function(s, r) ifelse(abs(r) < 1e-6, abs(s - r), abs(s - r) / abs(r))

# Stata's named vector for one case and quantity, base and omitted levels out
st_vec <- function(case, q) {
  x <- st[st$case == case & st$quantity == q, ]
  v <- setNames(x$value, x$term)
  v
}
st_scalar <- function(case, q) { v <- st_vec(case, q); if (length(v)) unname(v[1]) else NA_real_ }
is_base <- function(nm) grepl("(^|:|\\|)[0-9]+[bo]\\.|(^|:|\\|)o\\.", nm)
st_b <- function(case) { b <- st_vec(case, "b"); b[!is_base(names(b))] }
st_V <- function(case) {
  v <- st_vec(case, "V")
  nm <- strsplit(names(v), "|", fixed = TRUE)
  rn <- vapply(nm, `[`, "", 1); cn <- vapply(nm, `[`, "", 2)
  keep <- !is_base(rn) & !is_base(cn)
  u <- unique(rn[keep])
  M <- matrix(NA, length(u), length(u), dimnames = list(u, u))
  M[cbind(rn[keep], cn[keep])] <- v[keep]
  M
}
# Stata's names against ours: the variable part after the equation
check_names <- function(case, snm, rnm) {
  sv <- sub("^.*:", "", snm); rv <- sub("^.*:", "", rnm)
  ok <- length(sv) == length(rv) && all(sv == rv | (grepl("lnalpha", snm) & rnm == "lnalpha"))
  if (!ok) {
    cat("NAME MISMATCH", case, "\n  Stata:", snm, "\n  R:    ", rnm, "\n")
    stop("names differ for ", case)
  }
}

compare_fit <- function(case, fit, V, rnm) {
  sb <- st_b(case)
  if (!length(sb)) { cat("no Stata e(b) for", case, "\n"); return(invisible()) }
  check_names(case, names(sb), rnm)
  add_cmp(case, "b", rnm, unname(sb), fit$theta, rel(unname(sb), fit$theta))
  SV <- st_V(case)
  ds <- diag(SV); dr <- diag(V)
  add_cmp(case, "V_diag", rnm, ds, dr, rel(ds, dr))
  cs <- (SV - V) / sqrt(outer(dr, dr))
  ut <- upper.tri(V)
  add_cmp(case, "V_offdiag", paste(rnm[row(V)[ut]], rnm[col(V)[ut]], sep = "|"), SV[ut], V[ut], abs(cs[ut]))
  sl <- st_scalar(case, "ll")
  add_cmp(case, "ll", "", sl, fit$ll, rel(sl, fit$ll))
}

lnm <- log(d$months_observed)
CNT <- c("x1", "x2", "f1"); INF <- c("x2", "f1")

# ---------------------------------------------------------------- part a
cases <- list(
  list(id = "oim", vce = "oim"), list(id = "rob", vce = "robust"), list(id = "cl", vce = "cluster"),
  list(id = "pw", vce = "robust", w = TRUE), list(id = "pwcl", vce = "cluster", w = TRUE),
  list(id = "prb_oim", vce = "oim", link = "probit"), list(id = "prb_rob", vce = "robust", link = "probit"),
  list(id = "off", vce = "oim"), list(id = "ioff", vce = "oim", offz = TRUE),
  list(id = "icons", vce = "oim", inf = character(0)),
  list(id = "icons_prb", vce = "oim", inf = character(0), link = "probit"),
  list(id = "default", vce = "oim"),
  list(id = "same", vce = "oim", inf = CNT), list(id = "b", vce = "oim", cnt = c("x1", "f1"))
)
fits <- list(); specs <- list()
for (m in c("zip", "zinb")) {
  for (cs in cases) {
    case <- paste0(m, "_", cs$id)
    link <- if (is.null(cs$link)) "logit" else cs$link
    inf <- if (is.null(cs$inf)) INF else cs$inf
    cnt <- if (is.null(cs$cnt)) CNT else cs$cnt
    sp <- zi_spec(d, "late_payments_zi", cnt, inf, model = if (m == "zip") "poisson" else "nb2", link = link,
                  off = lnm, offz = if (isTRUE(cs$offz)) d$oz else NULL, w = if (isTRUE(cs$w)) d$w else NULL)
    sp$fac_values <- d$f1
    key <- paste(m, link, paste(cnt, collapse = "+"), paste(inf, collapse = "+"), isTRUE(cs$offz), isTRUE(cs$w))
    t0 <- proc.time()[["elapsed"]]
    if (is.null(fits[[key]])) fits[[key]] <- zi_newton(zi_start(sp), sp)
    fit <- fits[[key]]
    specs[[case]] <- sp
    V <- zi_vce(fit, d$cluster_id)[[cs$vce]]
    fits[[case]] <- fit
    rnm <- zi_names(sp)
    add_beh(case, "hand", "status", NA, fit$status)
    add_beh(case, "hand", "iterations", fit$iterations)
    add_beh(case, "hand", "crit", fit$crit)
    add_beh(case, "hand", "std_grad", fit$std_grad)
    add_beh(case, "hand", "seconds", proc.time()[["elapsed"]] - t0)
    compare_fit(case, fit, V, rnm)
    # from Stata's estimates as the start: the same maximum
    sb <- st_b(case)
    if (length(sb) == length(rnm)) {
      f2 <- zi_newton(unname(sb), sp)
      add_beh(case, "hand_from_stata", "ll_minus_hand", f2$ll - fit$ll)
      add_beh(case, "hand_from_stata", "max_rel_theta", max(rel(f2$theta, fit$theta)))
      add_beh(case, "stata", "ll_gap_below_max", fit$ll - st_scalar(case, "ll"))
      add_beh(case, "stata", "converged", st_scalar(case, "converged"))
      add_beh(case, "stata", "iterations", st_scalar(case, "ic"))
    }
    cat(sprintf("%-16s %-9s it %3d  ll %.10f  max rel b %.2e\n", case, fit$status, fit$iterations, fit$ll,
                if (length(sb)) max(rel(unname(sb), fit$theta)) else NA))
  }
}

# The analytic observed information against numerical derivatives of the
# analytic score, at the estimate and at a point away from it
for (case in c("zip_oim", "zinb_oim", "zip_prb_oim", "zinb_prb_oim", "zinb_ioff")) {
  sp <- specs[[case]]; fit <- fits[[case]]
  for (where in c("estimate", "shifted")) {
    th <- fit$theta
    if (where == "shifted") th <- th + 0.1 * sin(seq_along(th))
    E <- zi_eval(th, sp)
    Hn <- jacobian(function(t) zi_eval(t, sp)$g, th)
    gn <- grad(function(t) zi_eval(t, sp)$ll, th)
    add_beh(case, "hand", paste0("info_vs_numderiv_", where), max(abs(Hn - E$H)) / max(abs(E$H)))
    add_beh(case, "hand", paste0("score_vs_numderiv_", where), max(abs(gn - E$g)) / max(1, max(abs(E$g))))
  }
}

# ---------------------------------------------------------------- part b
for (case in c("zip_oim", "zinb_oim", "zip_rob", "zip_prb_oim", "zip_b", "zinb_b")) {
  sp <- specs[[case]]; fit <- fits[[case]]
  V <- zi_vce(fit, d$cluster_id)[[if (grepl("rob", case)) "robust" else "oim"]]
  covs <- intersect(c("x1", "x2"), union(colnames(sp$X), colnames(sp$Z)))
  mf <- function(t) zi_margins(t, sp, covs, "f1")
  M <- mf(fit$theta)
  J <- jacobian(mf, fit$theta)
  VM <- J %*% V %*% t(J)
  names_r <- names(M)
  for (q in c("n", "p0", "pi", "mu", "n_ame", "p0_ame", "pi_ame", "mu_ame", "n_pm")) {
    sb <- st_vec(paste0(case, "_m_", q), "b")
    sb <- sb[!is_base(names(sb))]
    sV <- st_vec(paste0(case, "_m_", q), "V")
    if (!length(sb)) next
    if (q %in% c("n", "p0", "pi", "mu")) {
      k <- match(q, names_r)
      add_cmp(case, paste0("margin_", q), "", unname(sb), M[k], rel(unname(sb), M[k]))
      add_cmp(case, paste0("margin_", q, "_se"), "", sqrt(unname(sV[1])), sqrt(VM[k, k]), rel(sqrt(unname(sV[1])), sqrt(VM[k, k])))
    } else {
      for (tm in names(sb)) {
        k <- match(paste0(q, ":", sub("bn\\.", ".", tm)), names_r)
        if (is.na(k)) { cat("no R margin for", case, q, tm, "\n"); next }
        se_s <- sqrt(sV[paste0(tm, "|", tm)])
        add_cmp(case, paste0("margin_", q), tm, unname(sb[tm]), M[k], rel(unname(sb[tm]), M[k]))
        add_cmp(case, paste0("margin_", q, "_se"), tm, unname(se_s), sqrt(VM[k, k]), rel(unname(se_s), sqrt(VM[k, k])))
      }
    }
  }
}

# ---------------------------------------------------------------- pscl
d$f1f <- factor(d$f1); d$lnm <- lnm
pscl_case <- function(case, form, dist, link, w = NULL, tight = FALSE) {
  ctrl <- if (tight) zeroinfl.control(reltol = 1e-15, maxit = 1e5) else zeroinfl.control()
  t0 <- proc.time()[["elapsed"]]
  msgs <- character()
  fit <- withCallingHandlers(
    tryCatch(if (is.null(w)) zeroinfl(form, data = d, dist = dist, link = link, control = ctrl)
             else zeroinfl(form, data = d, dist = dist, link = link, weights = w, control = ctrl),
             error = function(e) { msgs <<- c(msgs, paste("ERROR:", conditionMessage(e))); NULL }),
    warning = function(wn) { msgs <<- c(msgs, paste("WARNING:", conditionMessage(wn))); invokeRestart("muffleWarning") })
  tool <- if (tight) "pscl_tight" else "pscl_default"
  add_beh(case, tool, "seconds", proc.time()[["elapsed"]] - t0)
  for (mm in msgs) add_beh(case, tool, "message", NA, mm)
  fit
}
pscl_compare <- function(case, fit, tool, vce = "oim") {
  if (is.null(fit)) return(invisible())
  hf <- fits[[case]]; sp <- specs[[case]]
  b <- c(fit$coefficients$count, fit$coefficients$zero)
  # pscl orders the count terms as the formula, intercept first
  reorder <- function(nmv, eq) {
    v <- sub("^f1f", "", nmv); v <- sub("^\\(Intercept\\)$", "_cons", v)
    v <- ifelse(grepl("^[0-9]+$", v), paste0(v, ".f1"), v)
    paste0(eq, ":", v)
  }
  nb <- c(reorder(names(fit$coefficients$count), "count"), reorder(names(fit$coefficients$zero), "inflate"))
  if (sp$model == "nb2") { b <- c(b, -log(fit$theta)); nb <- c(nb, "lnalpha") }
  rnm <- zi_names(sp)
  k <- match(rnm, nb)
  b <- b[k]
  add_beh(case, tool, "max_rel_b_vs_hand", max(rel(b, hf$theta)))
  add_beh(case, tool, "ll_minus_hand", as.numeric(logLik(fit)) - hf$ll)
  add_beh(case, tool, "converged", fit$converged)
  add_beh(case, tool, "optim_iterations", fit$optim$count[1])
  Vh <- zi_vce(hf, d$cluster_id)
  se_h <- sqrt(diag(Vh[[vce]]))
  V <- if (vce == "oim") vcov(fit) else NULL
  if (vce == "oim") {
    se <- sqrt(diag(V))
    se <- se[match(rnm, c(reorder(names(fit$coefficients$count), "count"), reorder(names(fit$coefficients$zero), "inflate")))]
    if (sp$model == "nb2") se[length(se)] <- fit$SE.logtheta
    add_beh(case, tool, "max_rel_se_vs_hand", max(rel(se, se_h), na.rm = TRUE))
  }
  for (ty in c("robust", "cluster")) {
    Vs <- tryCatch(if (ty == "robust") sandwich(fit) * nrow(d) / (nrow(d) - 1)
                   else vcovCL(fit, cluster = ~cluster_id, type = "HC0", cadjust = TRUE),
                   error = function(e) { add_beh(case, tool, paste0(ty, "_error"), NA, conditionMessage(e)); NULL })
    if (!is.null(Vs)) {
      nV <- c(reorder(names(fit$coefficients$count), "count"), reorder(names(fit$coefficients$zero), "inflate"))
      if (sp$model == "nb2") nV <- c(nV, "lnalpha")
      se <- sqrt(diag(Vs))[match(rnm, nV)]
      if (sp$model == "nb2" && ncol(Vs) < length(rnm)) add_beh(case, tool, paste0(ty, "_no_theta"), NA, "theta's row and column are missing")
      add_beh(case, tool, paste0("max_rel_se_", ty, "_vs_hand"),
              max(rel(se, sqrt(diag(Vh[[ty]]))), na.rm = TRUE))
    }
  }
}
fz <- late_payments_zi ~ x1 + x2 + f1f + offset(lnm) | x2 + f1f
for (tight in c(FALSE, TRUE)) {
  tool <- if (tight) "pscl_tight" else "pscl_default"
  pscl_compare("zip_oim", pscl_case("zip_oim", fz, "poisson", "logit", tight = tight), tool)
  pscl_compare("zinb_oim", pscl_case("zinb_oim", fz, "negbin", "logit", tight = tight), tool)
  pscl_compare("zip_prb_oim", pscl_case("zip_prb_oim", fz, "poisson", "probit", tight = tight), tool)
  pscl_compare("zip_ioff", pscl_case("zip_ioff", late_payments_zi ~ x1 + x2 + f1f + offset(lnm) | x2 + f1f + offset(oz), "poisson", "logit", tight = tight), tool)
  pscl_compare("zinb_ioff", pscl_case("zinb_ioff", late_payments_zi ~ x1 + x2 + f1f + offset(lnm) | x2 + f1f + offset(oz), "negbin", "logit", tight = tight), tool)
  pscl_compare("zip_icons", pscl_case("zip_icons", late_payments_zi ~ x1 + x2 + f1f + offset(lnm) | 1, "poisson", "logit", tight = tight), tool)
  pscl_compare("zip_pw", pscl_case("zip_pw", fz, "poisson", "logit", w = d$w, tight = tight), tool, "robust")
}
add_beh("pscl", "pscl", "control_defaults", NA, paste(names(formals(zeroinfl.control)), vapply(formals(zeroinfl.control), function(x) paste(deparse(x), collapse = ""), ""), sep = "=", collapse = "; "))
add_beh("pscl", "pscl", "version", NA, as.character(packageVersion("pscl")))

# ---------------------------------------------------------------- part c
test_block <- function(label, yv, model) {
  spz <- zi_spec(d, yv, CNT, INF, model = model, off = lnm)
  spi <- zi_spec(d, yv, CNT, character(0), model = model, off = lnm)
  fz <- zi_newton(zi_start(spz), spz)
  fi <- zi_newton(zi_start(spi), spi)
  pl <- zi_plain(spz)
  n <- nrow(d)
  for (nm in c("inf", "icons")) {
    f <- if (nm == "inf") fz else fi
    sp <- if (nm == "inf") spz else spi
    k <- length(f$theta)
    lr <- 2 * (f$ll - pl$ll)
    add_beh(label, nm, "status", NA, f$status)
    add_beh(label, nm, "ll_zi", f$ll)
    add_beh(label, nm, "ll_plain", pl$ll)
    add_beh(label, nm, "LR", lr)
    add_beh(label, nm, "LR_p_chibar_if_icons", if (nm == "icons") 0.5 * pchisq(max(lr, 0), 1, lower.tail = FALSE) else NA)
    add_beh(label, nm, "vuong_z", zi_vuong(f$lli, pl$lli)[["z"]])
    add_beh(label, nm, "AIC_zi", -2 * f$ll + 2 * k)
    add_beh(label, nm, "AIC_plain", -2 * pl$ll + 2 * pl$k)
    add_beh(label, nm, "BIC_zi", -2 * f$ll + log(n) * k)
    add_beh(label, nm, "BIC_plain", -2 * pl$ll + log(n) * pl$k)
    P <- zi_pred(f$theta, sp)
    add_beh(label, nm, "pred_zeros_zi", sum(P$P0))
    add_beh(label, nm, "max_abs_theta", f$max_abs_theta)
    add_beh(label, nm, "inflate_cons", f$theta[ncol(sp$X) + ncol(sp$Z)])
  }
  pzero <- if (model == "poisson") sum(exp(-pl$mu)) else {
    a <- pl$theta[length(pl$theta)]; sum((1 + exp(a) * pl$mu)^(-exp(-a)))
  }
  add_beh(label, "plain", "pred_zeros", pzero)
  add_beh(label, "data", "obs_zeros", sum(d[[yv]] == 0))
  if (model == "poisson") {
    s <- zi_score_test(d[[yv]], spz$X, pl$mu)
    add_beh(label, "score_vdB", "stat", s[["stat"]])
    add_beh(label, "score_vdB", "z", s[["z"]])
    add_beh(label, "score_vdB", "p", s[["p"]])
  }
  list(fz = fz, fi = fi, pl = pl)
}
tb <- list()
tb$zi_zip <- test_block("tests_lpzi_zip", "late_payments_zi", "poisson")
tb$zi_zinb <- test_block("tests_lpzi_zinb", "late_payments_zi", "nb2")
tb$pois_zip <- test_block("tests_ypois_zip", "y_pois", "poisson")
tb$lp_zip <- test_block("tests_lp_zip", "late_payments", "poisson")
tb$lp_zinb <- test_block("tests_lp_zinb", "late_payments", "nb2")
tb$yzip_zip <- test_block("tests_yzip_zip", "y_zip", "poisson")
# Stata's forcevuong against the hand-computed statistic
for (pr in list(c("zip_forcev", "tests_lpzi_zip", "inf"), c("zip_forcev_icons", "tests_lpzi_zip", "icons"),
                c("zinb_forcev", "tests_lpzi_zinb", "inf"), c("pz_forcev", "tests_ypois_zip", "inf"),
                c("pz_forcev_icons", "tests_ypois_zip", "icons"), c("nbz_forcev", "tests_lp_zip", "inf"))) {
  b <- do.call(rbind, beh)
  rz <- b$value[b$case == pr[2] & b$tool == pr[3] & b$item == "vuong_z"]
  sz <- st_scalar(pr[1], "vuong")
  add_cmp(pr[1], "vuong", "", sz, rz, rel(sz, rz))
}
# pscl's vuong() on the same pair
pv <- capture.output(vuong(glm(late_payments_zi ~ x1 + x2 + f1f + offset(lnm), family = poisson, data = d),
                           zeroinfl(fz, data = d, dist = "poisson")))
add_beh("tests_lpzi_zip", "pscl_vuong", "output", NA, paste(trimws(pv[nzchar(trimws(pv))]), collapse = " / "))

# ---------------------------------------------------------------- part d, e
# Exact classification by linear programming:
#   inflation equation: some d != 0 with Z+ d <= 0 and Z0 d >= 0, not all 0
#   count equation:     some d != 0 with X+ d = 0 and X0 d <= 0, not all 0
lp_sep <- function(A_pos, A_zero, type) {
  k <- ncol(A_pos)
  # d = u - v, 0 <= u, v <= 1
  if (type == "inflate") {
    obj <- c(colSums(A_zero) - colSums(A_pos), -(colSums(A_zero) - colSums(A_pos)))
    con <- rbind(cbind(A_pos, -A_pos), cbind(A_zero, -A_zero), diag(2 * k))
    dir <- c(rep("<=", nrow(A_pos)), rep(">=", nrow(A_zero)), rep("<=", 2 * k))
    rhs <- c(rep(0, nrow(A_pos) + nrow(A_zero)), rep(1, 2 * k))
  } else {
    obj <- c(-colSums(A_zero), colSums(A_zero))
    con <- rbind(cbind(A_pos, -A_pos), cbind(A_zero, -A_zero), diag(2 * k))
    dir <- c(rep("=", nrow(A_pos)), rep("<=", nrow(A_zero)), rep("<=", 2 * k))
    rhs <- c(rep(0, nrow(A_pos) + nrow(A_zero)), rep(1, 2 * k))
  }
  r <- lp("max", obj, con, dir, rhs)
  c(status = r$status, objective = r$objval)
}
edge <- list(
  list(case = "dpos_inf", y = "late_payments_zi", cnt = CNT, inf = c(INF, "dpos")),
  list(case = "dpos_inf_nb", y = "late_payments_zi", cnt = CNT, inf = c(INF, "dpos"), model = "nb2"),
  list(case = "dzero_inf", y = "late_payments_zi", cnt = CNT, inf = c(INF, "dzero")),
  list(case = "dzero_inf_nb", y = "late_payments_zi", cnt = CNT, inf = c(INF, "dzero"), model = "nb2"),
  list(case = "dzero_cnt", y = "late_payments_zi", cnt = c(CNT, "dzero"), inf = INF),
  list(case = "dzero_both", y = "late_payments_zi", cnt = c(CNT, "dzero"), inf = c(INF, "dzero")),
  list(case = "dpos_cnt", y = "late_payments_zi", cnt = c(CNT, "dpos"), inf = INF),
  list(case = "xzint_inf", y = "late_payments_zi", cnt = CNT, inf = c(INF, "x_zint")),
  list(case = "xzpos_inf", y = "late_payments_zi", cnt = CNT, inf = c(INF, "x_zpos")),
  list(case = "xzpos_cnt", y = "late_payments_zi", cnt = c(CNT, "x_zpos"), inf = INF),
  list(case = "f4_inf", y = "late_payments_zi", cnt = CNT, inf = c("x2", "f4")),
  list(case = "f4p_inf", y = "late_payments_zi", cnt = CNT, inf = c("x2", "f4p")),
  list(case = "ypois_icons", y = "y_pois", cnt = CNT, inf = character(0)),
  list(case = "ypois_inf", y = "y_pois", cnt = CNT, inf = INF),
  list(case = "lp_zinb_icons", y = "late_payments", cnt = CNT, inf = character(0), model = "nb2"),
  list(case = "lp_zinb_inf", y = "late_payments", cnt = CNT, inf = INF, model = "nb2"),
  list(case = "lp_zip_inf", y = "late_payments", cnt = CNT, inf = INF),
  list(case = "yfew_zip", y = "y_few", cnt = CNT, inf = INF),
  list(case = "yfew_zinb", y = "y_few", cnt = CNT, inf = INF, model = "nb2"),
  list(case = "yzip_zip", y = "y_zip", cnt = CNT, inf = INF),
  list(case = "yzip_zinb", y = "y_zip", cnt = CNT, inf = INF, model = "nb2"),
  list(case = "nozero_zip", y = "y_nozero", cnt = CNT, inf = INF),
  list(case = "nozero_zip_icons", y = "y_nozero", cnt = CNT, inf = character(0)),
  list(case = "allzero_zip", y = "y_allzero", cnt = CNT, inf = INF)
)
for (e in edge) {
  model <- if (is.null(e$model)) "poisson" else e$model
  sp <- zi_spec(d, e$y, e$cnt, e$inf, model = model, off = lnm)
  sp$fac_values <- d$f1
  pos <- sp$y > 0
  if (any(pos) && any(!pos)) {
    li <- lp_sep(sp$Z[pos, , drop = FALSE], sp$Z[!pos, , drop = FALSE], "inflate")
    lc <- lp_sep(sp$X[pos, , drop = FALSE], sp$X[!pos, , drop = FALSE], "count")
    add_beh(e$case, "lp", "inflate_separated", as.numeric(li[["objective"]] > 1e-7), sprintf("status %d, objective %.3g", li[["status"]], li[["objective"]]))
    add_beh(e$case, "lp", "count_separated", as.numeric(lc[["objective"]] > 1e-7), sprintf("status %d, objective %.3g", lc[["status"]], lc[["objective"]]))
    add_beh(e$case, "lp", "rank_Xpos", qr(sp$X[pos, , drop = FALSE])$rank, paste("of", ncol(sp$X)))
  }
  add_beh(e$case, "data", "zeros", sum(!pos))
  t0 <- proc.time()[["elapsed"]]
  fit <- tryCatch(zi_newton(zi_start(sp), sp, maxit = 300), error = function(err) { add_beh(e$case, "hand", "error", NA, conditionMessage(err)); NULL })
  if (!is.null(fit)) {
    add_beh(e$case, "hand", "status", NA, fit$status)
    add_beh(e$case, "hand", "iterations", fit$iterations)
    add_beh(e$case, "hand", "ll", fit$ll)
    add_beh(e$case, "hand", "max_abs_theta", fit$max_abs_theta)
    add_beh(e$case, "hand", "min_eig_I", fit$min_eig_I)
    add_beh(e$case, "hand", "kappa_I", fit$kappa_I)
    add_beh(e$case, "hand", "std_grad", fit$std_grad)
    add_beh(e$case, "hand", "seconds", proc.time()[["elapsed"]] - t0)
    se <- sqrt(pmax(diag(fit$V_oim), 0))
    add_beh(e$case, "hand", "max_se", max(se, na.rm = TRUE))
    nm <- zi_names(sp)
    add_beh(e$case, "hand", "theta", NA, paste(sprintf("%s=%.4g(%.3g)", nm, fit$theta, se), collapse = " "))
    if (model == "nb2") add_beh(e$case, "hand", "lnalpha", fit$theta[length(fit$theta)])
  }
  for (q in c("rc", "ll", "converged", "maxabsb", "rank_V", "n_bad_var", "ic", "seconds"))
    add_beh(e$case, "stata", q, st_scalar(e$case, q))
  m <- st[st$case == e$case & st$quantity %in% c("msg", "last_line"), ]
  for (i in seq_len(nrow(m))) add_beh(e$case, "stata", m$quantity[i], NA, m$strvalue[i])
  # pscl
  rhs_c <- paste(c(sub("^f1$", "f1f", e$cnt), "offset(lnm)"), collapse = " + ")
  rhs_z <- if (length(e$inf)) paste(sub("^f1$", "f1f", sub("^(f4p?)$", "factor(\\1)", e$inf)), collapse = " + ") else "1"
  form <- as.formula(paste(e$y, "~", rhs_c, "|", rhs_z))
  pf <- pscl_case(e$case, form, if (model == "poisson") "poisson" else "negbin", "logit")
  if (!is.null(pf)) {
    cf <- c(pf$coefficients$count, pf$coefficients$zero)
    se <- suppressWarnings(sqrt(diag(vcov(pf))))
    add_beh(e$case, "pscl_default", "converged", pf$converged)
    add_beh(e$case, "pscl_default", "ll", as.numeric(logLik(pf)))
    add_beh(e$case, "pscl_default", "max_abs_coef", max(abs(cf)))
    add_beh(e$case, "pscl_default", "max_se", max(se, na.rm = TRUE))
    add_beh(e$case, "pscl_default", "n_nan_se", sum(!is.finite(se)))
    if (model == "nb2") add_beh(e$case, "pscl_default", "lnalpha", -log(pf$theta))
  }
  cat("edge", e$case, "done\n")
}

# ---------------------------------------------------------------- part f
# late_payments_zi: the inflation equation's estimates and SEs (design:
# _cons -1.2, x2 0.6, Middle 0, High -0.5)
for (case in c("zip_oim", "zip_rob", "zip_cl", "zinb_oim", "zinb_rob", "zinb_cl", "zip_prb_oim", "zinb_prb_oim", "zip_icons", "zinb_icons")) {
  fit <- fits[[case]]; sp <- specs[[case]]
  vce <- if (grepl("_rob", case)) "robust" else if (grepl("_cl", case)) "cluster" else "oim"
  V <- zi_vce(fit, d$cluster_id)[[vce]]
  se <- sqrt(diag(V)); nm <- zi_names(sp)
  for (j in seq_along(nm)) add_beh(case, "precision", nm[j], fit$theta[j], sprintf("se %.4f z %.2f", se[j], fit$theta[j] / se[j]))
  C <- cov2cor(V)
  ic <- grep("^count:", nm); iz <- grep("^inflate:", nm)
  add_beh(case, "precision", "max_abs_corr_count_inflate", max(abs(C[ic, iz])))
  add_beh(case, "precision", "max_abs_corr_within_inflate", max(abs(C[iz, iz][upper.tri(C[iz, iz])])))
}

validation_lib_check("z0_r_zi.R")
cmp <- do.call(rbind, cmp); beh <- do.call(rbind, beh)
write.csv(cmp, file.path(out, "z0_r_compare.csv"), row.names = FALSE)
write.csv(beh, file.path(out, "z0_r_behavior.csv"), row.names = FALSE)
cat("compare rows", nrow(cmp), "; behavior rows", nrow(beh), "\n")
agg <- aggregate(diff ~ quantity, data = cmp[is.finite(cmp$diff), ], FUN = max)
print(agg)
