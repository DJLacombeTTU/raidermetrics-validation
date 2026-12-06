# 50b_r_zi_edge.R
#
# The R references for the zero-inflated models' edge cases (COUNT_SPEC.md,
# Section 9, Z1, "The validation pipeline"): every case of script 50 whose
# estimate exists, ZIP and ZINB, by the hand-written likelihood of
# validation/zi_r_lib.R, and the classification of every case, each checked
# against the code script 50 records. Run from the repository root with
# R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/50b_r_zi_edge.R
#
# Reads   validation/data/sim_count.dta
#         <refdir>/stata_zi_edge_behavior.dta (script 50), for its codes, its
#         edge variables' counts and sums, and the draws y_pois, y_zip, y_few
# Writes  <refdir>/r_zi_edge_zip.rds, <refdir>/r_zi_edge_zinb.rds, <refdir> the
#         folder named by RAIDERMETRICS_REF_DIR when it is set, otherwise
#         validation/reference; and <outdir>/50b_r_zi_edge.csv (LF line
#         endings), one row per classified case, <outdir> the same folder when
#         RAIDERMETRICS_REF_DIR is set, otherwise validation/output
#
# The classification (COUNT_SPEC.md, Section 9, Z0 d), by linear programming
# (lpSolve) on each equation, then by the fit:
#   inflation equation separated: some d != 0 with Z+ d <= 0 and Z0 d >= 0,
#     not all zero (maximize sum(Z0 d) - sum(Z+ d) over -1 <= d <= 1);
#   count equation separated: some d != 0 with X+ d = 0 and X0 d <= 0, not
#     all zero (maximize -sum(X0 d));
#   either: code 0 (no estimate). Otherwise zi_fit(): the boundary pi -> 0
#   for every row (zi_boundary()) is code 3; for ZINB, alpha -> 0 (ZINB's ll
#   not above the ZIP fit's by more than 1e-8 relative, with ln alpha below
#   -20 or the fit not converged) is code 2, whose reference is the ZIP fit
#   with the ZINB analysis's SEs; a converged fit is code 1; a fit that does
#   not converge, with the condition number of its information above 1e14
#   (C2b's threshold), is code 5: no maximum without separation, inflation
#   coefficients diverging so that pi -> 0 for some rows only. Script 50's
#   codes must agree.
#
# Each rds is list(model, fits = list(<id> = list(case, model, se_type,
# weights, cluster, N, N_clust, alpha_boundary, coef (data.frame term, b, se,
# z, pvalue), V, ll, omitted, standardized_gradient, gIg, newton_steps,
# start, starts_differ)), classification (data.frame case, model, code,
# theory, lp_inflate, lp_count, r_result), versions). Term names as script
# 50's: the count equation's plain, the inflation equation's inflate:<term>,
# lnalpha.

source("validation/r_validation_lib.R")
source("validation/count_r_lib.R")
source("validation/zi_r_lib.R")
validation_lib_use("Script 50b", c("haven", "lpSolve"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
if (!nzchar(refdir)) refdir <- "validation/reference"
targets <- file.path(refdir, paste0("r_zi_edge_", c("zip", "zinb"), ".rds"))
if (any(file.exists(targets))) stop("A reference file exists; reference files are never overwritten: ", paste(targets[file.exists(targets)], collapse = ", "))
stata_file <- file.path(refdir, "stata_zi_edge_behavior.dta")
stopifnot(file.exists(stata_file))
st <- as.data.frame(haven::read_dta(stata_file))

d <- as.data.frame(haven::zap_labels(haven::read_dta("validation/data/sim_count.dta")))
d$row <- seq_len(nrow(d))
d$y <- d$late_payments_zi
dr <- st[st$block == "draws", ]
for (v in c("y_pois", "y_zip", "y_few")) {
  x <- dr[dr$quantity == v, ]
  x <- x[order(as.integer(x$term)), ]
  stopifnot(nrow(x) == nrow(d), identical(as.integer(x$term), d$row))
  d[[v]] <- x$value
}
d$dpos <- as.numeric(d$row %% 10 == 0 & d$y > 0)
d$dzero <- as.numeric(d$row %% 10 == 0 & d$y == 0)
d$x_zint <- ifelse(d$y == 0, exp(d$x2), 0)
d$x_zpos <- ifelse(d$y == 0, 0, exp(d$x1))
d$f4 <- ifelse(d$dzero == 1, 4, d$f1)
d$f4p <- ifelse(d$dpos == 1, 4, d$f1)
d$y_nozero <- d$y + 1
d$y_half <- d$y / 2
d$y_neg <- ifelse(d$row == 1, -1, d$y)
d$x2_miss <- ifelse(d$row <= 25, NA, d$x2)
d$fsingle <- 1
d$xconst <- 5
for (k in c(3, 5, 6)) d[[paste0("g", k)]] <- 1 + d$cluster_id %% k
d$w10 <- 10 * d$w
d$lnm <- log(d$months_observed)
for (v in c("y", "late_payments", "y_pois", "y_zip", "y_few", "dpos", "dzero", "x_zint", "x_zpos", "f4", "f4p", "y_nozero", "y_half",
            "y_neg", "x2_miss", "g3", "g5", "g6", "w10")) {
  sv <- function(q) st$value[st$case == "data" & st$block == "data" & st$term == v & st$quantity == q]
  x <- d[[v]]
  ok <- sum(!is.na(x)) == sv("n") && abs(sum(x, na.rm = TRUE) - sv("sum")) <= 1e-9 * max(1, abs(sv("sum")))
  if (!ok) stop("Edge variable ", v, " differs from script 50's")
}

lp_sep <- function(A_pos, A_zero, type) {
  k <- ncol(A_pos)
  if (type == "inflate") {
    cvec <- colSums(A_zero) - colSums(A_pos)
    con <- rbind(cbind(A_pos, -A_pos), cbind(A_zero, -A_zero), diag(2 * k))
    dir <- c(rep("<=", nrow(A_pos)), rep(">=", nrow(A_zero)), rep("<=", 2 * k))
  } else {
    cvec <- -colSums(A_zero)
    con <- rbind(cbind(A_pos, -A_pos), cbind(A_zero, -A_zero), diag(2 * k))
    dir <- c(rep("=", nrow(A_pos)), rep("<=", nrow(A_zero)), rep("<=", 2 * k))
  }
  r <- lpSolve::lp("max", c(cvec, -cvec), con, dir, c(rep(0, nrow(A_pos) + nrow(A_zero)), rep(1, 2 * k)))
  stopifnot(r$status == 0)
  r$objval > 1e-7
}
stata_code <- function(case, family) {
  v <- unique(st$value[st$case == case & st$family == family & st$model == family & st$block == "fit" & st$quantity == "exists"])
  stopifnot(length(v) == 1)
  v
}

# Cases: id, data, outcome, count covariates, count factors, inflation
# covariates, inflation factors, se ("default": robust for ZIP, oim for
# ZINB), weights, cluster, models (with script 50's codes checked)
cs <- function(id, dd, yv, xc, zc, zf = "f1", xf = "f1", se = "default", wv = NULL, clv = NULL, models = c("zip", "zinb"))
  list(id = id, d = dd, yv = yv, xc = xc, xf = xf, zc = zc, zf = zf, se = se, wv = wv, clv = clv, models = models)
X2 <- c("x1", "x2")
cases <- list(
  cs("dpos_inf", d, "y", X2, c("x2", "dpos")),
  cs("dzero_inf", d, "y", X2, c("x2", "dzero")),
  cs("dzero_both", d, "y", c(X2, "dzero"), c("x2", "dzero"), models = c("zip", "zinb")),
  cs("xzint_inf", d, "y", X2, c("x2", "x_zint")),
  cs("xzpos_inf", d, "y", X2, c("x2", "x_zpos")),
  cs("f4_inf", d, "y", X2, "x2", zf = "f4"),
  cs("f4_inf_kept", d[d$f4 != 4, ], "y", X2, "x2", zf = "f4"),
  cs("f4p_inf", d, "y", X2, "x2", zf = "f4p"),
  cs("dpos_cnt", d, "y", c(X2, "dpos"), "x2"),
  cs("xzpos_cnt", d, "y", c(X2, "x_zpos"), "x2"),
  cs("ypois_icons", d, "y_pois", X2, character(0), zf = character(0), models = "zip"),
  cs("lp_icons", d, "late_payments", X2, character(0), zf = character(0), models = "zinb"),
  cs("lp_inf", d, "late_payments", X2, "x2"),
  cs("yzip_inf", d, "y_zip", X2, "x2"),
  cs("ypois_inf", d, "y_pois", X2, "x2", models = "zip"),
  cs("yfew_inf", d, "y_few", X2, "x2"),
  cs("x2miss_inf", d[!is.na(d$x2_miss), ], "y", X2, "x2_miss"),
  cs("fsingle_inf", d, "y", X2, "x2", zf = "fsingle"),
  cs("xconst_inf", d, "y", X2, c("x2", "xconst")),
  cs("few_clust", d, "y", X2, "x2", se = "cluster", clv = "g3"),
  cs("few_clust", d, "y", X2, "x2", se = "cluster", clv = "g5"),
  cs("few_clust", d, "y", X2, "x2", se = "cluster", clv = "g6"),
  cs("w10", d, "y", X2, "x2", se = "robust", wv = "w10")
)
theory <- c(`0` = "no estimate (separation)", `1` = "exists", `2` = "ZINB at alpha = 0: the ZIP fit", `3` = "pi -> 0 for every row: rejected",
            `5` = "no estimate without separation (pi -> 0 for some rows): rejected")
c2b <- function(f) f$status != "converged" && isTRUE(f$kappa > 1e14)

cls <- list(); fits <- list(zip = list(), zinb = list()); csv <- list()
for (c in cases) {
  dd <- c$d
  dx <- zi_design(dd, c$xc, c$xf); dz <- zi_design(dd, c$zc, c$zf)
  X <- dx$X; Z <- dz$X
  yy <- dd[[c$yv]]
  w <- if (is.null(c$wv)) rep(1, nrow(dd)) else dd[[c$wv]]
  pos <- yy > 0
  lpi <- lp_sep(Z[pos, , drop = FALSE], Z[!pos, , drop = FALSE], "inflate")
  lpc <- lp_sep(X[pos, , drop = FALSE], X[!pos, , drop = FALSE], "count")
  fzip <- NULL
  for (model in c$models) {
    code <- stata_code(c$id, model)
    se_type <- if (c$se == "default") (if (model == "zip") "robust" else "oim") else c$se
    sp <- zi_spec(yy, X, Z, dd$lnm, w, model, "logit")
    rcode <- NA; res <- ""
    f <- NULL
    if (lpi || lpc) {
      rcode <- 0; res <- sprintf("LP: inflation %s, count %s", if (lpi) "separated" else "not", if (lpc) "separated" else "not")
    } else {
      f <- zi_fit(sp)
      if (zi_boundary(f, sp)) {
        rcode <- 3; res <- sprintf("pi -> 0: largest pi below 1e-8, ll %.6f, without inflation %.6f", f$ll, f$plain$ll)
      } else if (model == "zinb") {
        if (is.null(fzip)) fzip <- zi_fit(zi_spec(yy, X, Z, dd$lnm, w, "zip", "logit"))
        la <- f$theta[["lnalpha"]]
        if ((f$status != "converged" || la < -20) && f$ll <= fzip$ll + 1e-8 * abs(fzip$ll)) {
          rcode <- 2; res <- sprintf("alpha -> 0: ln alpha %.2f, ll %.6f, ZIP %.6f", la, f$ll, fzip$ll)
          f <- fzip
        } else if (f$status == "converged") { rcode <- 1; res <- sprintf("converged: ll %.6f", f$ll) }
        else if (c2b(f)) { rcode <- 5; res <- sprintf("no maximum: %s, kappa %.2g, ll %.6f, without inflation %.6f", f$status, f$kappa, f$ll, f$plain$ll) }
        else { res <- paste("not converged:", f$status) }
      } else if (f$status == "converged") { rcode <- 1; res <- sprintf("converged: ll %.6f", f$ll) }
      else if (c2b(f)) { rcode <- 5; res <- sprintf("no maximum: %s, kappa %.2g, ll %.6f, without inflation %.6f", f$status, f$kappa, f$ll, f$plain$ll) }
      else { res <- paste("not converged:", f$status) }
      if (model == "zip" && is.null(fzip) && rcode %in% c(1, 3)) fzip <- f
    }
    cls[[length(cls) + 1]] <- data.frame(case = c$id, model = model, code = code, theory = theory[as.character(code)], lp_inflate = lpi,
                                         lp_count = lpc, r_code = rcode, r_result = res, stringsAsFactors = FALSE)
    if (!isTRUE(rcode == code)) stop(sprintf("Classification of %s (%s): R %s, script 50 %s (%s)", c$id, model, rcode, code, res))
    if (rcode %in% c(1, 2)) {
      spf <- if (rcode == 2) zi_spec(yy, X, Z, dd$lnm, w, "zip", "logit") else sp
      V <- zi_vcov(f, se_type, if (se_type == "cluster") dd[[c$clv]] else NULL)
      G <- if (se_type == "cluster") length(unique(dd[[c$clv]])) else NA_integer_
      th <- f$theta; se <- sqrt(diag(V)); z <- th / se
      id <- paste(c$id, se_type, if (is.null(c$wv)) "none" else c$wv, if (is.null(c$clv)) "" else c$clv, sep = "|")
      fits[[model]][[id]] <- list(case = c$id, model = model, se_type = se_type, weights = if (is.null(c$wv)) "none" else c$wv,
                                  cluster = if (is.null(c$clv)) "" else c$clv, N = nrow(X), N_clust = G, alpha_boundary = rcode == 2,
                                  coef = data.frame(term = names(th), b = unname(th), se = unname(se), z = unname(z), pvalue = unname(2 * pnorm(-abs(z)))),
                                  V = V, ll = f$ll, omitted = c(dx$omitted, if (length(dz$omitted)) paste0("inflate:", dz$omitted)),
                                  standardized_gradient = f$sg, gIg = f$gIg, newton_steps = f$steps, start = f$start, starts_differ = f$starts_differ)
      csv[[length(csv) + 1]] <- data.frame(model = model, id = id, code = rcode, N = nrow(X), ll = sprintf("%.17g", f$ll),
                                           max_abs_b = signif(max(abs(th)), 8), max_se = signif(max(se), 8),
                                           standardized_gradient = signif(f$sg, 3), start = f$start, starts_differ = f$starts_differ)
    }
    cat(sprintf("%-5s %-12s %-6s code %s (Stata %s)  %s\n", model, c$id, if (is.null(c$clv)) "" else c$clv, rcode, code, res))
  }
}
cls <- do.call(rbind, cls)
# the outcome rejections: behavior only (script 50 runs them)
for (id in c("nozero", "allzero", "y_half", "y_neg")) for (model in c("zip", "zinb"))
  cls <- rbind(cls, data.frame(case = id, model = model, code = NA, theory = "rejected by the module (the outcome)", lp_inflate = NA,
                               lp_count = NA, r_code = NA, r_result = "not fitted", stringsAsFactors = FALSE))
cls <- cls[!duplicated(cls[, c("case", "model", "r_result")]), ]

versions <- c(R = R.version.string, haven = as.character(packageVersion("haven")), lpSolve = as.character(packageVersion("lpSolve")))
validation_lib_check("Script 50b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
for (model in c("zip", "zinb"))
  saveRDS(list(model = model, fits = fits[[model]], classification = cls, versions = versions),
          file.path(refdir, paste0("r_zi_edge_", model, ".rds")))
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(do.call(rbind, csv), file.path(outdir, "50b_r_zi_edge.csv"))
cat("Wrote", paste(targets, collapse = " and "), "and", file.path(outdir, "50b_r_zi_edge.csv"), "\n")
