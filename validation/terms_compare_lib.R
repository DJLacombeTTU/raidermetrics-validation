# terms_compare_lib.R
#
# The comparison of the 1.1.0 term pipelines (75c to 85c; INTERACTIONS_SPEC.md,
# Section 9), of 1.2.0's pipelines 87c to 93c (DIAGNOSTICS_SPEC.md,
# Section 11.2), and of 1.3.0's 95c, 96c and 97c (EXTENSIONS_SPEC.md,
# Section 7.1): Stata's long-form rows (terms_stata_lib.do) against the R
# reference's (terms_r_lib.R), joined on family, model, case, spec, block,
# eq, term, col and quantity, under CONVENTIONS 7's decision rule, fixed
# before any comparison runs and unchanged here:
#   - a value passes when its relative difference from the R reference is at
#     most 1e-6, or, when the R value is below 1e-6 in magnitude, when the
#     absolute difference is at most 1e-8 (1e-10 for a p-value, quantity p);
#   - an off-diagonal covariance element (quantity V, term != col) passes
#     when |Stata - R| / sqrt(V_R,ii V_R,jj) <= 1e-6, on the correlation
#     scale with R's diagonal (CONVENTIONS 7, amended 2026-11-04); the
#     diagonal by the rule above;
#   - counts, degrees of freedom, omitted columns and the kind of a turning
#     point must agree exactly (quantities N, N_clust, df, df_r, omitted,
#     kind, rank).
# Every R row must have its Stata row and every Stata row its R row, except
# Stata's behavior blocks (est_*, beh_*, x_*), which are reported, not judged.
# Validation-only; sourced from the repository root after r_validation_lib.R.

tmc_exact <- c("N", "N_clust", "df", "df_r", "omitted", "kind", "rank")
tmc_keys <- c("family", "model", "case", "spec", "block", "eq", "term", "col", "quantity")

tmc_compare <- function(s, r) {
  s <- s[!grepl("^(est_|beh_|x_)", s$block), ]
  for (k in tmc_keys) { s[[k]] <- as.character(s[[k]]); r[[k]] <- as.character(r[[k]]) }
  s$key <- do.call(paste, c(s[tmc_keys], sep = "\r"))
  r$key <- do.call(paste, c(r[tmc_keys], sep = "\r"))
  if (anyDuplicated(s$key)) stop("Stata rows repeated: ", paste(head(gsub("\r", " | ", s$key[duplicated(s$key)]), 5), collapse = "; "))
  if (anyDuplicated(r$key)) stop("R rows repeated: ", paste(head(gsub("\r", " | ", r$key[duplicated(r$key)]), 5), collapse = "; "))
  m <- merge(r[c(tmc_keys, "key", "value")], s[c("key", "value")], by = "key", all = TRUE, suffixes = c("_r", "_s"))
  # fill the keys of Stata-only rows
  so <- is.na(m$family)
  if (any(so)) {
    kk <- do.call(rbind, strsplit(m$key[so], "\r", fixed = TRUE))
    if (ncol(kk) < length(tmc_keys)) kk <- cbind(kk, matrix("", nrow(kk), length(tmc_keys) - ncol(kk)))
    for (i in seq_along(tmc_keys)) m[[tmc_keys[i]]][so] <- kk[, i]
  }
  # R's diagonal of each covariance block, for the off-diagonal rule
  rv <- r[r$quantity == "V" & r$term == r$col, ]
  diag_key <- function(fam, mod, cs, sp, bl, eq, t) paste(fam, mod, cs, sp, bl, eq, t, sep = "\r")
  dg <- setNames(rv$value, diag_key(rv$family, rv$model, rv$case, rv$spec, rv$block, rv$eq, rv$term))
  m$measure <- ""; m$diff <- NA_real_; m$pass <- FALSE
  for (i in seq_len(nrow(m))) {
    a <- m$value_s[i]; b <- m$value_r[i]; q <- m$quantity[i]
    if (is.na(a) || is.na(b)) { m$measure[i] <- if (is.na(b)) "missing in R" else "missing in Stata"; next }
    if (q %in% tmc_exact) { m$measure[i] <- "exact"; m$diff[i] <- abs(a - b); m$pass[i] <- isTRUE(a == b); next }
    if (q == "V" && m$term[i] != m$col[i]) {
      di <- dg[diag_key(m$family[i], m$model[i], m$case[i], m$spec[i], m$block[i], m$eq[i], m$term[i])]
      dj <- dg[diag_key(m$family[i], m$model[i], m$case[i], m$spec[i], m$block[i], m$eq[i], m$col[i])]
      sc <- sqrt(di * dj)
      m$measure[i] <- "corr"
      m$diff[i] <- if (is.finite(sc) && sc > 0) abs(a - b) / sc else NA
      m$pass[i] <- isTRUE(m$diff[i] <= 1e-6)
      next
    }
    if (abs(b) < 1e-6) {
      m$measure[i] <- "abs"; m$diff[i] <- abs(a - b)
      m$pass[i] <- m$diff[i] <= if (q == "p") 1e-10 else 1e-8
    } else {
      m$measure[i] <- "rel"; m$diff[i] <- abs(a - b) / abs(b)
      m$pass[i] <- m$diff[i] <= 1e-6
    }
  }
  m$key <- NULL
  m[order(m$model, m$case, m$spec, m$block, m$eq, m$term, m$col, m$quantity), c(tmc_keys, "value_s", "value_r", "measure", "diff", "pass")]
}

tmc_summary <- function(cmp, label) {
  cat(sprintf("\n==== %s: %d values, %d pass, %d fail\n", label, nrow(cmp), sum(cmp$pass), sum(!cmp$pass)))
  grp <- paste(cmp$model, cmp$spec, sub("_.*$", "", cmp$block))
  for (g in unique(grp)) {
    x <- cmp[grp == g, ]
    rl <- x$diff[x$measure == "rel"]
    cat(sprintf("  %-40s %6d values, %4d fail, largest rel %s\n", g, nrow(x), sum(!x$pass),
                if (length(rl)) sprintf("%.2e", max(rl)) else "-"))
  }
  rl <- cmp$diff[cmp$measure == "rel"]
  cat(sprintf("  largest relative difference over all: %s; largest correlation-scale difference: %s\n",
              if (length(rl)) sprintf("%.3e", max(rl)) else "-",
              if (any(cmp$measure == "corr")) sprintf("%.3e", max(cmp$diff[cmp$measure == "corr"], na.rm = TRUE)) else "-"))
  if (any(!cmp$pass)) {
    cat("FAILURES (first 40):\n")
    print(head(cmp[!cmp$pass, ], 40), row.names = FALSE)
  }
}

tmc_write <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }
