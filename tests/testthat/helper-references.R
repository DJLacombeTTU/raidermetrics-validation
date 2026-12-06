# helper-references.R
#
# Shared helpers for the parity and edge-case tests: locating validation/,
# reading the simulated data and the Stata and R reference files, mapping
# their term names to the estimator's keys, and the PILOT_SPEC.md Section 3
# decision rule. haven is a validation-only dependency (not in DESCRIPTION):
# if it is missing, the tests stop rather than skip.

if (!requireNamespace("haven", quietly = TRUE)) {
  stop("The tests need the haven package to read the Stata reference files. ",
       "Install it into R 4.5.3 with install.packages(\"haven\"). It is a ",
       "validation-only dependency and is deliberately not in DESCRIPTION.", call. = FALSE)
}

validation_path <- function(...) {
  path <- testthat::test_path("..", "..", "validation", ...)
  if (!file.exists(path)) stop("Validation file not found: ", path, call. = FALSE)
  path
}

# f1's labels in value order (1 = Low income, 2 = Middle income, 3 = High income)
f1_labels <- function() {
  labs <- attr(haven::read_dta(validation_path("data", "sim_ols.dta"))$f1, "labels")
  names(sort(labs))
}

# The simulated data, from the CSV (written at full precision by 00_simulate_data.R)
read_sim <- function() {
  d <- utils::read.csv(validation_path("data", "sim_ols.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = f1_labels())
  d
}

# The simulated data with the probability weight w, from the CSV written at
# full precision by 07_simulate_pweights.R
read_sim_pw <- function() {
  d <- utils::read.csv(validation_path("data", "sim_ols_pw.csv"), stringsAsFactors = FALSE)
  d$f1 <- factor(d$f1, levels = f1_labels())
  d
}

# Map a Stata term name (x1, 2.f1, 2b.f1, o.x3, _cons) to the estimator's key.
# Returns key, base (a base level, no estimator row) and omitted (Stata's o.).
stata_term <- function(term, labels = f1_labels(), factors = "f1") {
  m <- regmatches(term, regexec("^(?:([0-9]*)([bo]*)\\.)?(.+)$", term, perl = TRUE))
  out <- lapply(m, function(x) {
    num <- x[2]
    flags <- x[3]
    var <- x[4]
    key <- if (var == "_cons") {
      "intercept"
    } else if (var %in% factors) {
      raidermetrics:::term_key_fac(var, labels[as.integer(num)])
    } else {
      raidermetrics:::term_key_cov(var)
    }
    data.frame(term = x[1], key = key, base = grepl("b", flags), omitted = grepl("o", flags))
  })
  do.call(rbind, out)
}

# Map an R reference term name ((Intercept), x1, f1Middle income) to a key
r_term <- function(term, labels = f1_labels()) {
  vapply(term, function(x) {
    if (x == "(Intercept)") return("intercept")
    lev <- labels[paste0("f1", labels) == x]
    if (length(lev) == 1) return(raidermetrics:::term_key_fac("f1", lev))
    raidermetrics:::term_key_cov(x)
  }, character(1), USE.NAMES = FALSE)
}

# A reference as named vectors: b, V (named "row|col"), se, t, pvalue, ll, ul,
# df, crit, and scalars N, r2, r2_a, rmse, F, df_m, df_r (and N_clust)
read_stata_ref <- function(se) {
  st <- as.data.frame(haven::read_dta(validation_path("reference", paste0("stata_ols_", se, ".dta"))))
  st$value <- as.numeric(st$value)
  terms <- stata_term(st$row[st$quantity == "b"])
  key_of <- setNames(terms$key, terms$term)
  keep <- terms$term[!terms$base]
  vec <- function(rows, names) setNames(rows$value, names)

  b <- st[st$quantity == "b" & st$row %in% keep, ]
  V <- st[st$quantity == "V" & st$row %in% keep & st$col %in% keep, ]
  ref <- list(
    b = vec(b, key_of[b$row]),
    V = vec(V, paste(key_of[V$row], key_of[V$col], sep = "|"))
  )
  for (q in c("se", "t", "pvalue", "ll", "ul", "df", "crit")) {
    rows <- st[st$quantity == "table" & st$row == q & st$col %in% keep, ]
    ref[[q]] <- vec(rows, key_of[rows$col])
  }
  sc <- st[!(st$quantity %in% c("b", "V", "table")), ]
  ref$scalars <- setNames(sc$value, sc$quantity)
  ref
}

read_r_ref <- function(se) {
  r <- readRDS(validation_path("reference", paste0("r_ols_", se, ".rds")))
  keys <- r_term(r$terms)
  V <- r$V
  dimnames(V) <- list(keys, keys)
  ref <- list(b = setNames(unname(r$b), keys), V = flatten_vcov(V))
  for (q in c("se", "t", "pvalue", "ll", "ul", "df", "crit")) {
    ref[[q]] <- setNames(unname(r$table[q, ]), keys)
  }
  ref$scalars <- r$scalars
  ref
}

flatten_vcov <- function(V) {
  setNames(as.vector(V), paste(rep(rownames(V), times = ncol(V)), rep(colnames(V), each = nrow(V)), sep = "|"))
}

# The estimator's output in the same shape as a reference
fit_as_ref <- function(fit) {
  cf <- fit$coefs[!fit$coefs$omitted, ]
  v <- function(col) setNames(cf[[col]], cf$key)
  scalars <- c(
    N = fit$fit$n, r2 = fit$fit$r2, r2_a = fit$fit$r2_adj, rmse = fit$fit$rmse,
    F = fit$fit$F, df_m = fit$fit$F_df1, df_r = fit$fit$df_r
  )
  if (!is.na(fit$fit$n_clusters)) scalars["N_clust"] <- fit$fit$n_clusters
  if (isTRUE(fit$fit$weighted)) scalars["sum_w"] <- fit$fit$sum_w
  list(
    b = v("estimate"), V = flatten_vcov(fit$vcov),
    se = v("se"), t = v("t"), pvalue = v("p"), ll = v("lower"), ul = v("upper"),
    df = v("df"), crit = setNames(rep(fit$fit$t_crit, nrow(cf)), cf$key),
    scalars = scalars
  )
}

# The Section 3 decision rule, as in validation/03_compare_references.R:
# pass if relative difference <= 1e-6; only when |reference| < 1e-6, also pass
# if absolute difference <= 1e-8 (1e-10 for p-values). Both missing agree.
parity_ok <- function(actual, expected, p_rule = FALSE) {
  abs_d <- abs(actual - expected)
  rel_d <- ifelse(expected == 0, ifelse(actual == 0, 0, Inf), abs_d / abs(expected))
  near_zero <- !is.na(expected) & abs(expected) < 1e-6
  ok <- (rel_d <= 1e-6) | (near_zero & abs_d <= if (p_rule) 1e-10 else 1e-8)
  ok[is.na(ok)] <- FALSE
  ok[is.na(actual) & is.na(expected)] <- TRUE
  list(ok = ok, rel = rel_d, abs = abs_d)
}

expect_parity <- function(actual, expected, label, p_rule = FALSE) {
  same_names <- setequal(names(actual), names(expected)) && length(actual) == length(expected)
  testthat::expect(same_names, sprintf(
    "%s: terms differ. Estimator: %s. Reference: %s.", label,
    paste(names(actual), collapse = ", "), paste(names(expected), collapse = ", ")
  ))
  if (!same_names) return(invisible(FALSE))
  a <- actual[names(expected)]
  res <- parity_ok(a, expected, p_rule)
  worst <- which.max(ifelse(is.na(res$rel), Inf, res$rel))
  testthat::expect(all(res$ok), sprintf(
    "%s: %d of %d values outside the Section 3 rule. Worst, %s: estimator %s, reference %s (relative difference %s).",
    label, sum(!res$ok), length(res$ok), names(expected)[worst],
    format(a[worst], digits = 17), format(expected[worst], digits = 17), format(res$rel[worst], digits = 3)
  ))
  invisible(all(res$ok))
}

# Compare every quantity of a fit with a reference
expect_matches_reference <- function(fit, ref, label, scalars = names(ref$scalars)) {
  act <- fit_as_ref(fit)
  for (q in c("b", "V", "se", "t", "pvalue", "ll", "ul", "df", "crit")) {
    expect_parity(act[[q]], ref[[q]], paste(label, q), p_rule = (q == "pvalue"))
  }
  for (s in scalars) {
    expect_parity(setNames(unname(act$scalars[s]), s), setNames(unname(ref$scalars[s]), s), paste(label, s))
  }
}

# Compare a fit with one case of 05_stata_edge_behavior.do: the same terms
# omitted for collinearity, and b, se, t, p and the scalars under the Section
# 3 rule (both missing agree). Stata's e(df_m) is compared with F_df1.
expect_matches_edge <- function(fit, edge, label) {
  stata_omitted <- edge$terms$key[edge$terms$omitted]
  our_omitted <- fit$coefs$key[fit$coefs$omitted & fit$coefs$omit_reason %in% "collinear"]
  testthat::expect_setequal(our_omitted, stata_omitted)
  keep <- edge$terms$key[!edge$terms$base & !edge$terms$omitted]
  act <- fit_as_ref(fit)
  for (q in c("b", "se", "t", "pvalue")) {
    expect_parity(act[[q]], edge_values(edge, q)[keep], paste(label, q), p_rule = (q == "pvalue"))
  }
  ours <- c(N = fit$fit$n, r2 = fit$fit$r2, r2_a = fit$fit$r2_adj, rmse = fit$fit$rmse,
            F = fit$fit$F, df_m = fit$fit$F_df1, df_r = fit$fit$df_r, N_clust = fit$fit$n_clusters)
  if (isTRUE(fit$fit$weighted)) ours["sum_w"] <- fit$fit$sum_w
  for (s in names(ours)) {
    expect_parity(ours[s], setNames(unname(edge$scalars[s]), s), paste(label, s))
  }
}

# The Stata edge-case reference from validation/05_stata_edge_behavior.do, or,
# with file = "stata_pw_edge_behavior.dta", from 08_stata_pweight_reference.do
read_edge <- function(case, labels = f1_labels(), file = "stata_edge_behavior.dta") {
  e <- as.data.frame(haven::read_dta(validation_path("reference", file)))
  e <- e[e$case == case, ]
  if (nrow(e) == 0) stop("No rows for case ", case, " in ", file, call. = FALSE)
  e$value <- as.numeric(e$value)
  tab <- e[e$quantity %in% c("b", "se", "t", "pvalue"), ]
  terms <- stata_term(unique(tab$term), labels)
  sc <- e[!(e$quantity %in% c("b", "se", "t", "pvalue")), ]
  list(table = tab, terms = terms, scalars = setNames(sc$value, sc$quantity))
}

# One quantity of an edge case, for the non-base terms, named by key
edge_values <- function(edge, quantity) {
  keep <- edge$terms[!edge$terms$base, ]
  rows <- edge$table[edge$table$quantity == quantity, ]
  setNames(rows$value[match(keep$term, rows$term)], keep$key)
}

# Expect a rejection with the given code
expect_reject <- function(expr, code) {
  err <- tryCatch({
    force(expr)
    NULL
  }, raidermetrics_reject = function(e) e)
  testthat::expect(!is.null(err), sprintf("Expected a rejection with code %s, but the fit succeeded.", code))
  if (!is.null(err)) testthat::expect_identical(err$code, code)
  invisible(err)
}

note_codes <- function(fit) vapply(fit$notes, function(x) x$code, character(1))
get_note <- function(fit, code) fit$notes[[match(code, note_codes(fit))]]

# The numbers of a fit, without names or labels, for invariance checks
fit_numbers <- function(fit) {
  list(
    coefs = fit$coefs[c("estimate", "se", "t", "df", "p", "lower", "upper", "omitted", "omit_reason")],
    fit = fit$fit[c("n", "k", "df_m", "df_r", "r2", "r2_adj", "rmse", "F", "F_df1", "F_df2", "F_p", "t_crit", "n_clusters")],
    vcov = unname(fit$vcov),
    fitted = fit$fitted,
    residuals = fit$residuals
  )
}

baseline_fit <- function(d, se, ...) {
  ols_fit(d, "y", c("x1", "x2"), "f1", seType = se, cluster = if (se == "cluster") "cluster_id", ...)
}
