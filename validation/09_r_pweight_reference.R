# 09_r_pweight_reference.R
#
# R reference values for probability weights (PILOT_SPEC.md, Section 8).
# An independent computation with lm() and sandwich. It shares no code with the
# raidermetrics package, which computes its variance matrices without sandwich.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/09_r_pweight_reference.R
#
# Reads   validation/data/sim_ols_pw.dta (the same file Stata reads)
# Writes  validation/reference/r_ols_pw_hc1.rds
#         validation/reference/r_ols_pw_cluster.rds
#         (both in the folder named by RAIDERMETRICS_REF_DIR instead when it is
#         set: a rerun, which leaves the committed files untouched)
# Validation-only dependencies: haven, sandwich (not in DESCRIPTION).
#
# Each file is a list in the form of 02_r_reference.R:
#   se       the SE type
#   terms    term names as lm() gives them
#   b        named coefficient vector
#   V        variance matrix with term names
#   table    matrix shaped like Stata's r(table): rows b, se, t, pvalue, ll,
#            ul, df, crit; one column per term
#   scalars  N, sum_w, r2, r2_a, rmse, F, df_m, df_r, plus N_clust when clustered
#   info     R, sandwich and haven versions, and the data file's MD5 sum
#
# Fit: lm(y ~ x1 + x2 + f1, weights = w) on the rows with w > 0. Rows with a
# zero weight would have to be removed first, because sandwich counts them in
# n and in the number of clusters (Section 8); every weight in sim_ols_pw is
# positive, and the script checks that.
# Variance estimators (Section 8):
#   hc1      sandwich::vcovHC(fit, type = "HC1")
#   cluster  sandwich::vcovCL(fit, cluster = ~cluster_id, type = "HC1", cadjust = TRUE)
# Inference: t with n - k degrees of freedom, or G - 1 when clustered. The model
# F is the Wald statistic for the slopes using the selected variance matrix.
# Root MSE is Stata's, with the weights rescaled to sum to n:
#   summary(fit)$sigma * sqrt(n / sum(w)).
#
# Reference files are immutable (CLAUDE.md, hard rule 1): the script stops if
# any output file already exists.

data_file <- "validation/data/sim_ols_pw.dta"
ref_dir <- Sys.getenv("RAIDERMETRICS_REF_DIR", "validation/reference")
level <- 0.95

d <- haven::read_dta(data_file)
d <- data.frame(
  y = as.numeric(d$y),
  x1 = as.numeric(d$x1),
  x2 = as.numeric(d$x2),
  f1 = haven::as_factor(d$f1, levels = "labels"),
  cluster_id = as.integer(d$cluster_id),
  w = as.numeric(d$w)
)
d$f1 <- factor(d$f1, levels = c("Low income", "Middle income", "High income"))
stopifnot(nrow(d) == 2000, !anyNA(d), all(d$w > 0))

reference <- function(fit, se) {
  b <- coef(fit)
  n <- nobs(fit)
  k <- length(b)
  w <- weights(fit)
  stopifnot(n == length(w), all(w > 0))
  V <- switch(se,
    hc1 = sandwich::vcovHC(fit, type = "HC1"),
    cluster = sandwich::vcovCL(fit, cluster = ~cluster_id, type = "HC1", cadjust = TRUE)
  )
  G <- if (se == "cluster") length(unique(d$cluster_id)) else NA_integer_
  df_r <- if (se == "cluster") G - 1 else n - k

  s <- sqrt(diag(V))
  t <- b / s
  p <- 2 * pt(abs(t), df_r, lower.tail = FALSE)
  crit <- qt(1 - (1 - level) / 2, df_r)
  table <- rbind(
    b = b, se = s, t = t, pvalue = p,
    ll = b - crit * s, ul = b + crit * s,
    df = rep(df_r, k), crit = rep(crit, k)
  )

  slopes <- setdiff(names(b), "(Intercept)")
  q <- length(slopes)
  F <- if (q > 0) {
    bs <- b[slopes]
    as.numeric(t(bs) %*% solve(V[slopes, slopes, drop = FALSE], bs)) / q
  } else {
    NA_real_
  }

  sm <- summary(fit)
  scalars <- c(
    N = n,
    sum_w = sum(w),
    r2 = sm$r.squared,
    r2_a = sm$adj.r.squared,
    rmse = sm$sigma * sqrt(n / sum(w)),
    F = F,
    df_m = q,
    df_r = df_r
  )
  if (se == "cluster") scalars <- c(scalars, N_clust = G)

  list(
    se = se,
    terms = names(b),
    b = b,
    V = V,
    table = table,
    scalars = scalars,
    info = list(
      r = R.version.string,
      sandwich = as.character(packageVersion("sandwich")),
      haven = as.character(packageVersion("haven")),
      data_md5 = unname(tools::md5sum(data_file))
    )
  )
}

fit <- lm(y ~ x1 + x2 + f1, data = d, weights = w)

refs <- list(
  pw_hc1 = reference(fit, "hc1"),
  pw_cluster = reference(fit, "cluster")
)

files <- file.path(ref_dir, paste0("r_ols_", names(refs), ".rds"))
existing <- files[file.exists(files)]
if (length(existing) > 0) {
  stop("Reference files already exist and are immutable: ", paste(existing, collapse = ", "))
}

dir.create(ref_dir, showWarnings = FALSE, recursive = TRUE)
for (i in seq_along(refs)) {
  saveRDS(refs[[i]], files[i])
  cat("saved", files[i], "\n")
}

cat("\nR reference summary (SE type: coefficient (SE))\n")
for (r in refs) {
  cat("\n", r$se, "\n", sep = "")
  print(round(t(r$table[c("b", "se", "t", "pvalue"), , drop = FALSE]), 6))
  print(signif(r$scalars, 8))
}
