# 63b_r_interval_edge.R
#
# The R references for the interval regression analysis's edge cases
# (TOBIT_SPEC.md, Section 4, "Interval regression: scripts 62 to 67", "The
# edge cases"): every case of script 63 whose estimate exists, by the
# hand-written likelihood of validation/limreg_r_lib.R; and the
# classification of every case by the existence rule of TOBIT_SPEC.md
# Section 1 ("Existence of the interval-regression MLE"; ID5, ID6), from the
# R reference library alone:
#   bounds_order          a row with the lower bound above the upper
#   level_open            a level of f1 whose rows all lack a lower bound (or
#                         all lack an upper one): the level and its rows
#                         dropped, repeated, then the rest of the rule
#   the program           lim_lp_exists(point_term = "if_points") (lpSolve):
#                         a positive optimum is perfect_fit (d_h > 0 with a
#                         point), interval_fit (d_h > 0 without one),
#                         separation_split (d_h = 0, one covariate besides
#                         the intercept) or separation_combination
#   scale_not_identified  half-lines only and lim_boundary()'s D, relative to
#                         its terms, at most 1e-10 (glm()'s weighted probit)
#   exists                otherwise
# The script stops with an error on any disagreement with the code script 63
# records for the case, so a run that completes means every case agrees.
# Run from the repository root with R 4.5.3:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/63b_r_interval_edge.R
#
# Reads   validation/data/sim_interval_edge.dta (script 62) and
#         <refdir>/stata_limreg_interval_edge.dta (script 63), for its codes
#         and specifications; the data from the folder named by
#         RAIDERMETRICS_REF_DIR when it is set
# Writes  <refdir>/r_limreg_interval_edge.rds, <refdir> the folder named by
#         RAIDERMETRICS_REF_DIR when it is set, otherwise validation/reference;
#         and <outdir>/63b_r_interval_edge.csv (LF line endings), one row per
#         case, <outdir> the same folder when RAIDERMETRICS_REF_DIR is set,
#         otherwise validation/output
#
# The rows used are the module's (TOBIT_SPEC.md, Section 3, "Interval
# Regression (I1)"): both bounds missing, a predictor missing, or (weighted
# cases) a weight missing or not positive leave a row out. The rds is
# list(fits = list(<case> = list(case, se_type, weighted, N, N_clust, coef
# (data.frame term, b, se, z, pvalue), V, ll, omitted, dropped_level,
# standardized_gradient, newton_steps, converged)), classification
# (data.frame), versions). n_used counts the rows after any level is
# dropped. Where Newton from the midpoint start does not converge, the fit
# is repeated from optim()'s BFGS on the same likelihood (as I0's
# independent verdict did). ex_near (not judged) has its fit recorded with
# its convergence, whatever it is.

source("validation/r_validation_lib.R")
source("validation/limreg_r_lib.R")
validation_lib_use("Script 63b", c("haven", "lpSolve"))

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
outdir <- if (nzchar(refdir)) refdir else "validation/output"
datadir <- if (nzchar(refdir)) refdir else "validation/data"
if (!nzchar(refdir)) refdir <- "validation/reference"
target <- file.path(refdir, "r_limreg_interval_edge.rds")
if (file.exists(target)) stop("A reference file exists; reference files are never overwritten: ", target)
st <- as.data.frame(haven::read_dta(file.path(refdir, "stata_limreg_interval_edge.dta")))
edge <- as.data.frame(haven::zap_labels(haven::read_dta(file.path(datadir, "sim_interval_edge.dta"))))
spec <- function(cs, q) st$strvalue[st$case == cs & st$block == "spec" & st$quantity == q][1]
specv <- function(cs, q) st$value[st$case == cs & st$block == "spec" & st$quantity == q][1]
zq <- qnorm(0.975)

classify <- function(X, rows) {
  pt <- rows$l == rows$u
  e <- lim_lp_exists(X, rows, point_term = "if_points")
  out <- list(code = "exists", lp = e$objective, dh = e$dh, D_rel = NA_real_)
  if (e$objective > 1e-7) {
    if (e$dh > 1e-8 * max(abs(c(e$d, e$dh)))) {
      out$code <- if (any(pt)) "perfect_fit" else "interval_fit"
    } else {
      d <- e$d
      support <- names(d)[abs(d) > 1e-8 * max(abs(d))]
      slopes <- setdiff(support, "_cons")
      out$code <- if (length(slopes) == 1 && !grepl("\\.", slopes)) "separation_split" else "separation_combination"
    }
    return(out)
  }
  b <- lim_boundary(X, rows)
  if (!is.null(b)) {
    out$D_rel <- b$D_rel
    if (!(b$D_rel > 1e-10)) out$code <- "scale_not_identified"
  }
  out
}

fits <- list()
cls <- list()
for (cs in unique(edge$case)) {
  d <- edge[edge$case == cs, ]
  preds <- strsplit(spec(cs, "predictors"), " ")[[1]]
  preds <- preds[nzchar(preds)]
  covs <- setdiff(preds, "i.f1")
  fac <- if ("i.f1" %in% preds) "f1" else NULL
  weighted <- nzchar(spec(cs, "weights"))
  se_type <- if (grepl("cluster", spec(cs, "se_type"))) "cluster" else if (grepl("robust", spec(cs, "se_type"))) "robust" else "oim"
  n_case <- nrow(d)
  keep <- !(is.na(d$lo) & is.na(d$hi))
  for (v in c(covs, fac)) keep <- keep & !is.na(d[[v]])
  if (weighted) keep <- keep & !is.na(d$w) & d$w > 0
  d <- d[keep, ]
  bad <- !is.na(d$lo) & !is.na(d$hi) & d$lo > d$hi
  row <- data.frame(case = cs, stata_code = spec(cs, "code"), n_case = n_case, n_used = nrow(d), dropped_level = "", code = NA_character_,
                    lp = NA_real_, dh = NA_real_, D_rel = NA_real_, n_exact = NA, n_interval = NA, n_no_lower = NA, n_no_upper = NA,
                    ll = NA_real_, converged = NA, standardized_gradient = NA_real_)
  if (any(bad)) {
    row$code <- "bounds_order"
    cls[[length(cls) + 1]] <- row
    next
  }
  dropped <- character(0)
  if (!is.null(fac)) repeat {
    hit <- FALSE
    for (l in sort(unique(d$f1))) {
      r <- d$f1 == l
      if (all(is.na(d$lo[r])) || all(is.na(d$hi[r]))) { dropped <- c(dropped, as.character(l)); d <- d[!r, ]; hit <- TRUE; break }
    }
    if (!hit) break
  }
  row$n_used <- nrow(d)
  w <- if (weighted) d$w else rep(1, nrow(d))
  ds <- lim_design(d, covs, fac)
  X <- ds$X
  rows <- lim_rows(NULL, "interval", lo = d$lo, hi = d$hi, w = w)
  kind <- ifelse(rows$l == rows$u, "exact", ifelse(is.finite(rows$l) & is.finite(rows$u), "interval", ifelse(is.finite(rows$u), "no_lower", "no_upper")))
  cl <- classify(X, rows)
  row$code <- if (cl$code == "exists" && length(dropped)) "level_open" else cl$code
  row$lp <- cl$lp; row$dh <- cl$dh; row$D_rel <- cl$D_rel
  row$dropped_level <- paste(dropped, collapse = " ")
  row$n_exact <- sum(kind == "exact"); row$n_interval <- sum(kind == "interval")
  row$n_no_lower <- sum(kind == "no_lower"); row$n_no_upper <- sum(kind == "no_upper")
  if (cl$code == "exists") {
    f <- lim_fit(X, rows, maxit = 2000)
    if (!f$converged) {
      # from the midpoint start Newton can stall on half-line data (I0); BFGS
      # on the same likelihood, then Newton from its point
      bf <- optim(lim_fit(X, rows, maxit = 0)$th, function(th) -lim_eval(th, X, rows)$ll,
                  function(th) -lim_eval(th, X, rows)$g, method = "BFGS", control = list(maxit = 10000, reltol = 1e-15))
      f2 <- lim_fit(X, rows, start = bf$par, maxit = 2000)
      if (f2$converged || f2$ll > f$ll) f <- f2
    }
    row$ll <- f$ll; row$converged <- f$converged; row$standardized_gradient <- f$sg
    k <- ncol(X)
    V <- lim_vcov(f, se_type, d$cluster_id)
    th <- f$th; names(th)[k + 1] <- "lnsigma"
    dimnames(V) <- list(names(th), names(th))
    se <- sqrt(diag(V))
    fits[[cs]] <- list(case = cs, se_type = se_type, weighted = weighted, N = nrow(d),
                       N_clust = if (se_type == "cluster") length(unique(d$cluster_id)) else NA_integer_,
                       coef = data.frame(term = names(th), b = unname(th), se = unname(se), z = unname(th / se),
                                         pvalue = unname(2 * pnorm(-abs(th / se)))),
                       V = V, ll = f$ll, omitted = ds$omitted, dropped_level = dropped, standardized_gradient = f$sg,
                       newton_steps = f$steps, converged = f$converged)
    if (as.logical(specv(cs, "judged")) && !f$converged) stop("The R reference did not converge on a judged case: ", cs)
  }
  cls[[length(cls) + 1]] <- row
}
cls <- do.call(rbind, cls)
print(cls, row.names = FALSE, digits = 6)
bad <- cls$code != cls$stata_code
if (any(bad)) stop("The R classification differs from script 63's codes: ", paste(cls$case[bad], collapse = ", "))
cat(sprintf("classification: %d of %d cases agree with script 63's codes\n", sum(!bad), nrow(cls)))

validation_lib_check("Script 63b")
dir.create(refdir, showWarnings = FALSE, recursive = TRUE)
saveRDS(list(fits = fits, classification = cls, versions = c(R = R.version.string, lpSolve = as.character(packageVersion("lpSolve")))), target)
write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
dir.create(outdir, showWarnings = FALSE)
write_csv_lf(cls, file.path(outdir, "63b_r_interval_edge.csv"))
cat("Wrote", target, "and", file.path(outdir, "63b_r_interval_edge.csv"), "\n")
