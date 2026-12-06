# 03_compare_references.R
#
# Compares the Stata and R reference values for the OLS pilot
# (PILOT_SPEC.md, Section 3) against the Section 3 decision rules.
# Run from the repository root, after 01_stata_reference.do and 02_r_reference.R:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/03_compare_references.R
#
# Reads   validation/reference/stata_ols_<se>.dta and r_ols_<se>.rds
#         validation/data/sim_ols.dta (for the f1 value labels)
# Writes  validation/output/03_compare_references.csv (never validation/reference/)
# With RAIDERMETRICS_REF_DIR set, it reads the reference files from that folder
# and writes the CSV there too (a rerun, which leaves the committed files
# untouched).
# Validation-only dependency: haven (not in DESCRIPTION).
#
# Terms are matched by name. Stata's names map to R's as follows:
#   _cons  -> (Intercept)
#   x1, x2 -> x1, x2
#   k.f1   -> "f1" followed by the label of value k (for example 2.f1 -> f1Middle income)
# Stata's base-level column for i.f1 (1b.f1: coefficient 0, SE missing) has no
# R counterpart. It is checked to be exactly that, excluded, and reported.
#
# Quantities compared for each SE type:
#   b; every element of V; from r(table) the se, t, pvalue, ll, ul, df and crit
#   rows (b is compared once, as e(b); eform is not a reported quantity and is
#   excluded); and the scalars N, r2, r2_a, rmse, F, df_m, df_r, and N_clust
#   when clustered.
#
# Decision rules (Section 3), for each value with Stata as the reference s and
# R as r, relative difference |r - s| / |s| and absolute difference |r - s|:
#   pass if relative <= 1e-6.
#   Only when |s| < 1e-6 (a value near zero), it also passes if absolute
#   <= 1e-8, or absolute <= 1e-10 for p-values.
#   Both values missing counts as agreement; one missing is a failure.
#
# Output: one row per SE type and quantity (with the number of values that
# passed only through the absolute fallback), then the overall maximum
# relative difference for each quantity across all SE types.
#
# Intercept-only fit: there are no slopes, so the model F is undefined. The R
# reference stores it as NA. Stata's e(F) is printed for the record and is
# excluded from pass/fail; every other quantity is compared as above.

refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
ref_dir <- if (nzchar(refdir)) refdir else "validation/reference"
out_dir <- if (nzchar(refdir)) refdir else "validation/output"
out_file <- file.path(out_dir, "03_compare_references.csv")
stopifnot(normalizePath(out_dir, mustWork = FALSE) != normalizePath("validation/reference", mustWork = FALSE))

se_types <- c("classical", "hc1", "hc3", "cluster", "interceptonly")
stata_files <- file.path(ref_dir, paste0("stata_ols_", se_types, ".dta"))
r_files <- file.path(ref_dir, paste0("r_ols_", se_types, ".rds"))
missing <- c(stata_files, r_files)[!file.exists(c(stata_files, r_files))]
if (length(missing) > 0) stop("Missing reference files: ", paste(missing, collapse = ", "))

f1_labels <- attr(haven::read_dta("validation/data/sim_ols.dta")$f1, "labels")

# Map a Stata term name to R's name. Returns NA for a base-level term.
map_term <- function(x) {
  out <- x
  out[x == "_cons"] <- "(Intercept)"
  fac <- regmatches(x, regexec("^([0-9]+)(b?)\\.f1$", x))
  for (i in seq_along(x)) {
    m <- fac[[i]]
    if (length(m) == 0) next
    if (m[3] == "b") {
      out[i] <- NA_character_
    } else {
      out[i] <- paste0("f1", names(f1_labels)[f1_labels == as.numeric(m[2])])
    }
  }
  out
}

diffs <- function(s, r) {
  abs_d <- abs(r - s)
  rel_d <- ifelse(s == 0, ifelse(r == 0, 0, Inf), abs_d / abs(s))
  both_na <- is.na(s) & is.na(r)
  one_na <- xor(is.na(s), is.na(r))
  abs_d[both_na] <- 0
  rel_d[both_na] <- 0
  abs_d[one_na] <- Inf
  rel_d[one_na] <- Inf
  list(abs = abs_d, rel = rel_d)
}

compare_one <- function(se) {
  st <- as.data.frame(haven::read_dta(file.path(ref_dir, paste0("stata_ols_", se, ".dta"))))
  st$value <- as.numeric(st$value)
  rr <- readRDS(file.path(ref_dir, paste0("r_ols_", se, ".rds")))
  rows <- list()
  add <- function(quantity, s, r, p_rule = FALSE) {
    d <- diffs(s, r)
    rel_tol <- 1e-6
    abs_tol <- if (p_rule) 1e-10 else 1e-8
    near_zero <- !is.na(s) & abs(s) < 1e-6
    rel_ok <- d$rel <= rel_tol
    abs_ok <- near_zero & d$abs <= abs_tol
    ok <- rel_ok | abs_ok
    rows[[length(rows) + 1]] <<- data.frame(
      se_type = se, quantity = quantity, n_values = length(s),
      max_abs_diff = max(d$abs), max_rel_diff = max(d$rel),
      n_abs_fallback = sum(abs_ok & !rel_ok),
      rule = if (p_rule) "rel 1e-6; abs 1e-10 if |s| < 1e-6" else "rel 1e-6; abs 1e-8 if |s| < 1e-6",
      pass = all(ok)
    )
  }

  # Terms
  b_st <- st[st$quantity == "b", ]
  stata_terms <- b_st$row
  r_names <- map_term(stata_terms)
  base <- stata_terms[is.na(r_names)]
  keep <- stata_terms[!is.na(r_names)]
  name_of <- setNames(r_names, stata_terms)
  if (!setequal(name_of[keep], rr$terms) || length(keep) != length(rr$terms)) {
    stop(se, ": terms do not match. Stata: ", paste(name_of[keep], collapse = ", "),
         "; R: ", paste(rr$terms, collapse = ", "))
  }

  # Base level: coefficient 0, SE missing, V row and column 0
  base_note <- character(0)
  for (bt in base) {
    b0 <- b_st$value[b_st$row == bt]
    se0 <- st$value[st$quantity == "table" & st$row == "se" & st$col == bt]
    v0 <- st$value[st$quantity == "V" & (st$row == bt | st$col == bt)]
    as_expected <- identical(b0, 0) && is.na(se0) && all(v0 == 0)
    base_note <- c(base_note, sprintf("%s: %s excluded (coefficient %s, SE %s, V entries all zero: %s)",
                                      se, bt, format(b0), format(se0), all(v0 == 0)))
    if (!as_expected) {
      rows[[length(rows) + 1]] <- data.frame(
        se_type = se, quantity = paste("base level", bt), n_values = 1,
        max_abs_diff = NA_real_, max_rel_diff = NA_real_, n_abs_fallback = 0L,
        rule = "coefficient 0, SE missing, V zero", pass = FALSE
      )
    }
  }

  # b
  s_b <- setNames(b_st$value, name_of[b_st$row])[rr$terms]
  add("b", s_b, rr$b[rr$terms])

  # V
  v_st <- st[st$quantity == "V" & st$row %in% keep & st$col %in% keep, ]
  s_v <- v_st$value
  r_v <- rr$V[cbind(name_of[v_st$row], name_of[v_st$col])]
  add("V", s_v, r_v)

  # r(table) rows
  for (q in c("se", "t", "pvalue", "ll", "ul", "df", "crit")) {
    t_st <- st[st$quantity == "table" & st$row == q & st$col %in% keep, ]
    s_t <- t_st$value
    r_t <- rr$table[q, name_of[t_st$col]]
    add(q, s_t, r_t, p_rule = (q == "pvalue"))
  }

  # Scalars
  scal <- c("N", "r2", "r2_a", "rmse", "F", "df_m", "df_r")
  if (se == "cluster") scal <- c(scal, "N_clust")
  f_note <- character(0)
  for (q in scal) {
    s_q <- st$value[st$quantity == q]
    if (length(s_q) != 1) stop(se, ": Stata file has ", length(s_q), " values for ", q)
    r_q <- unname(rr$scalars[q])
    if (se == "interceptonly" && q == "F") {
      f_note <- sprintf("interceptonly: F excluded from pass/fail. Stata e(F) = %s; R reference = %s",
                        format(s_q, digits = 17), format(r_q))
      next
    }
    add(q, s_q, r_q)
  }

  list(table = do.call(rbind, rows), notes = c(base_note, f_note))
}

results <- lapply(se_types, compare_one)
tab <- do.call(rbind, lapply(results, `[[`, "table"))
notes <- unlist(lapply(results, `[[`, "notes"))

# Write a CSV with LF line endings on every platform. On Windows, write.csv()
# to a file name writes CRLF, even when eol is set to a line feed, while
# .gitattributes stores CSVs with LF; a binary connection writes the bytes
# unchanged.
write_csv_lf <- function(x, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  utils::write.csv(x, con, row.names = FALSE)
}

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
write_csv_lf(tab, out_file)

shown <- tab
shown$max_abs_diff <- formatC(shown$max_abs_diff, format = "e", digits = 2)
shown$max_rel_diff <- formatC(shown$max_rel_diff, format = "e", digits = 2)
shown$pass <- ifelse(shown$pass, "pass", "FAIL")
print(shown, row.names = FALSE, right = FALSE)

cat("\nOverall maximum relative difference for each quantity, across all SE types:\n")
compared <- tab[!is.na(tab$max_rel_diff), ]
overall <- do.call(rbind, lapply(split(compared, factor(compared$quantity, levels = unique(compared$quantity))), function(x) {
  data.frame(quantity = x$quantity[1], max_rel_diff = max(x$max_rel_diff),
             n_abs_fallback = sum(x$n_abs_fallback), pass = all(x$pass))
}))
overall$max_rel_diff <- formatC(overall$max_rel_diff, format = "e", digits = 2)
overall$pass <- ifelse(overall$pass, "pass", "FAIL")
print(overall, row.names = FALSE, right = FALSE)

cat("\nExcluded from the comparison:\n")
cat(paste0("  ", notes), sep = "\n")
cat("  eform row of r(table): not a reported quantity\n")

cat("\nWrote", out_file, "\n")
n_fail <- sum(!tab$pass)
cat(if (n_fail == 0) "OVERALL: PASS\n" else sprintf("OVERALL: FAIL (%d of %d checks failed)\n", n_fail, nrow(tab)))
