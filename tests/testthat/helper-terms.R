# helper-terms.R
#
# Shared helpers for the 1.1.0 term tests (INTERACTIONS_SPEC.md, Section 11):
# the simulated data of script 74a, the references of pipelines 75 to 85, the
# estimator's output in the references' long form (family, model, case,
# spec, block, eq, term, col, quantity, value; validation/terms_stata_lib.do,
# validation/terms_r_lib.R), and the comparison under CONVENTIONS 7's
# decision rule, by validation/terms_compare_lib.R's own tmc_compare() (the
# code that judged the references), unchanged. haven is a validation-only
# dependency, as in helper-references.R.

source(validation_path("terms_compare_lib.R"), local = TRUE)

# script 74a's data, labeled factors as factors with their labels in value
# order; numeric variables named in `factors` as factors of their values
terms_read_data <- function(family, factors = character(0)) {
  d <- haven::read_dta(validation_path("data", paste0("sim_terms_", family, ".dta")))
  codes <- list()
  for (v in names(d)) {
    labs <- attr(d[[v]], "labels")
    if (!is.null(labs)) {
      labs <- sort(labs)
      d[[v]] <- factor(names(labs)[match(as.numeric(d[[v]]), labs)], levels = names(labs))
      codes[[v]] <- stats::setNames(as.character(labs), names(labs))
    }
  }
  d <- as.data.frame(haven::zap_labels(d))
  for (v in factors) {
    if (is.factor(d[[v]])) next
    vals <- sort(unique(d[[v]][!is.na(d[[v]])]))
    d[[v]] <- factor(d[[v]], levels = vals)
    codes[[v]] <- stats::setNames(as.character(vals), as.character(vals))
  }
  attr(d, "codes") <- codes
  d
}

# The references of one pipeline, read once per file
terms_ref_cache <- new.env()
terms_read_ref <- function(file) {
  if (is.null(terms_ref_cache[[file]])) {
    path <- validation_path("reference", file)
    x <- if (grepl("[.]dta$", file)) as.data.frame(haven::read_dta(path)) else readRDS(path)
    for (k in c("family", "model", "case", "spec", "block", "eq", "term", "col", "quantity")) {
      x[[k]] <- as.character(x[[k]])
      x[[k]][is.na(x[[k]])] <- ""
    }
    x$value <- as.numeric(x$value)
    terms_ref_cache[[file]] <- x
  }
  terms_ref_cache[[file]]
}
terms_ref_rows <- function(file, model, case, spec) {
  x <- terms_read_ref(file)
  x[x$model == model & x$case == case & x$spec == spec, ]
}

# ------------------------------------------- the models every family uses

# The main model (terms_stata_lib.do's local main) and the conditional
# effects of tmain_margins, as module arguments, each with its blocks
tt_main_covs <- c("x1", "x2", "treat", "x3")
tt_main_factors <- c("f1", "f2")
tt_main_terms <- list("x1", "x2", "treat", "x3", "f1", "f2", c("x1", "x2"), c("f1", "x2"), c("f1", "f2"),
                      c("treat", "x1"), c("x3", "x3"))
tt_cme <- list(
  list(block = "cme_x1_x2", dblock = "dif_x1_x2", spec = list(focal = "x1", moderator = "x2")),
  list(block = "cmeu_x1_x2", dblock = "difu_x1_x2", spec = list(focal = "x1", moderator = "x2", values = c(-1, 0.5, 2, 9))),
  list(block = "cme_x1_treat", dblock = "dif_x1_treat", spec = list(focal = "x1", moderator = "treat")),
  list(block = "cme_x2_f1", dblock = "dif_x2_f1", spec = list(focal = "x2", moderator = "f1")),
  list(block = "cme_f1_f2", dblock = "dif_f1_f2", spec = list(focal = "f1", moderator = "f2")),
  list(block = "cme_f1_x2", dblock = "dif_f1_x2", spec = list(focal = "f1", moderator = "x2"))
)
tt_cme_specs <- lapply(tt_cme, `[[`, "spec")
# The edge cases (terms_stata_lib.do's e_<case>)
tt_edges <- list(
  t01 = list(covs = c("x1", "x2"), factors = "f1", terms = list("x1", "f1", c("x1", "x2"))),
  t01f = list(covs = c("x1", "x2"), factors = "f1", terms = list("x1", "x2", c("f1", "x2"))),
  t02 = list(covs = c("x1", "treat"), factors = character(0), terms = list("x1", "treat", c("treat", "treat"))),
  t03 = list(covs = "x1", factors = c("f1", "f3"), terms = list("x1", "f1", "f3", c("f1", "f3"))),
  t05 = list(covs = "x1", factors = "g50", terms = list("x1", "g50", c("g50", "x1"))),
  t06 = list(covs = c("x2", "big1"), factors = character(0), terms = list("x2", "big1", c("big1", "x2"))),
  t07 = list(covs = c("x1", "x2", "x4", "x5"), factors = character(0),
             terms = list("x1", "x2", "x4", c("x1", "x2"), c("x4", "x2"), c("x5", "x2"))),
  t08 = list(covs = c("x1", "w"), factors = character(0), terms = list("x1", "w", c("x1", "w"))),
  t12 = list(covs = c("x1", "x2m"), factors = character(0), terms = list("x1", "x2m", c("x1", "x2m"))),
  t24 = list(covs = c("x1", "x6"), factors = character(0), terms = list("x1", "x6", c("x6", "x6")))
)
# A spec's variables, terms and options for the fit
tt_args <- function(spec) {
  main <- spec == "main"
  e <- if (main) NULL else tt_edges[[spec]]
  list(covs = if (main) tt_main_covs else e$covs, factors = if (main) tt_main_factors else e$factors,
       modelTerms = if (main) tt_main_terms else e$terms,
       cme = if (main) tt_cme_specs else if (spec == "t01") list(focal = "x1", moderator = "x2"),
       cmeDiff = main, turningPoints = main || spec == "t24", termTests = main, varTests = main)
}
# The cases of a spec (each family's do-file: the main model under every SE
# type, the edges under the model-based SE and clustered, t08 weighted)
tt_cases <- function(spec, main_cases, edge_cases = c("oim", "cluster"), t08_cases = c("pw_robust", "pw_cluster")) {
  if (spec == "main") main_cases else if (spec == "t08") t08_cases else edge_cases
}

# The rows of a single-index fit with 1.0.0-style margins tables (ame, mem,
# pred_margins and their variances, mem_means, cme, turning_points,
# term_tests, var_tests): every block of tmain_margins, tmain_tests and
# tedge_margins that the spec has. Returns the blank items.
tt_put_effects <- function(fit, spec, codes, stat_col = "z", eq = "", pm = TRUE, mem = TRUE) {
  main <- spec == "main"
  blank <- terms_put_margins("ame", fit$ame, fit$ame_vcov, codes, stat_col, eq)
  if (main) {
    if (mem) {
      blank <- rbind(blank, terms_put_margins("mem", fit$mem, fit$mem_vcov, codes, stat_col, eq))
      mm <- fit$mem_means
      terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
    }
    if (pm) {
      for (f in c("f1", "f2")) {
        p <- fit$pred_margins[fit$pred_margins$variable == f, ]
        ids <- p$key[!p$omitted]
        blank <- rbind(blank, terms_put_margins(paste0("pm_", f), p, fit$pm_vcov[ids, ids, drop = FALSE], codes, stat_col, eq))
      }
    }
    mx <- fit$cme[fit$cme$spec == 1, ]
    mx <- mx[!duplicated(mx$at), ]
    terms_put("mod_x2", "", "x2", paste0("at", mx$at), "value", mx$at_value)
    for (i in seq_along(tt_cme)) blank <- rbind(blank, terms_put_cme(fit, i, tt_cme[[i]]$block, tt_cme[[i]]$dblock, codes, "stat"))
    terms_put_tp("tp_x3", fit$turning_points, "x3")
    terms_put_tests("tterm", fit$term_tests, terms_canon_all(fit$term_tests$key, codes))
    terms_put_tests("tvar", fit$var_tests, fit$var_tests$key)
  }
  if (spec == "t01") blank <- rbind(blank, terms_put_cme(fit, 1, "cme_x1_x2", NULL, codes, "stat"))
  if (spec == "t03" && pm) {
    p <- fit$pred_margins[fit$pred_margins$variable == "f1", ]
    ids <- p$key[!p$omitted]
    blank <- rbind(blank, terms_put_margins("pm_f1", p, fit$pm_vcov[ids, ids, drop = FALSE], codes, stat_col, eq))
  }
  if (spec == "t24") terms_put_tp("tp_x6", fit$turning_points, "x6")
  blank
}

# The rows of a limreg_fit() (Tobit, truncated, interval): its coefficients
# and ln sigma under the outcome's equation name dep, the fit, and each
# statistic's margins as the scale (eq) of every margins block. Returns the
# blank items.
tt_put_limreg <- function(fit, dep, codes, spec, se) {

  cf <- fit$coefs
  ok <- !cf$omitted
  nm <- terms_canon_all(cf$key, codes)
  terms_put_table("coef", dep, nm[ok], "", cf[ok, ], "z")
  om <- cf$omitted & cf$omit_reason %in% c("cell_empty", "collinear")
  terms_put("coef", dep, nm[om], "", "omitted", rep(1, sum(om)))
  ls <- fit$scale[fit$scale$key == "lnsigma", ]
  ls$z <- ls$estimate / ls$se
  ls$p <- 2 * stats::pnorm(-abs(ls$z))
  terms_put_table("coef", "", "/lnsigma", "", ls, "z")
  vn <- ifelse(rownames(fit$vcov) == "lnsigma", ":/lnsigma", paste0(dep, ":", terms_canon_all(rownames(fit$vcov), codes)))
  terms_put("coef", "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(fit$vcov))
  terms_put("fit", "", "", "", "N", fit$fit$n)
  if (se == "cluster") terms_put("fit", "", "", "", "N_clust", fit$fit$n_clusters)
  terms_put("fit", "", "", "", "ll", fit$fit$ll)
  blank <- NULL
  for (st in names(fit$margins)) {
    mg <- fit$margins[[st]]
    f <- list(ame = mg$ame, ame_vcov = mg$ame_vcov, mem = mg$mem, mem_vcov = mg$mem_vcov,
              pred_margins = mg$pred_margins, pm_vcov = mg$pm_vcov)
    blank <- rbind(blank, terms_put_margins("ame", f$ame, f$ame_vcov, codes, "z", st))
    if (spec == "main") blank <- rbind(blank, terms_put_margins("mem", f$mem, f$mem_vcov, codes, "z", st))
    pfs <- if (spec == "main") c("f1", "f2") else if (spec == "t03") "f1" else character(0)
    for (fc in pfs) {
      p <- f$pred_margins[f$pred_margins$variable == fc, ]
      ids <- p$key[!p$omitted]
      blank <- rbind(blank, terms_put_margins(paste0("pm_", fc), p, f$pm_vcov[ids, ids, drop = FALSE], codes, "z", st))
    }
  }
  if (spec == "main") {
    mm <- fit$mem_means
    terms_put("mem_at", "", terms_canon_all(names(mm), codes), "", "at", mm)
    mx <- fit$cme[fit$cme$spec == 1, ]
    mx <- mx[!duplicated(mx$at), ]
    terms_put("mod_x2", "", "x2", paste0("at", mx$at), "value", mx$at_value)
    for (i in seq_along(tt_cme)) blank <- rbind(blank, terms_put_cme(fit, i, tt_cme[[i]]$block, tt_cme[[i]]$dblock, codes, "stat"))
    terms_put_tp("tp_x3", fit$turning_points, "x3")
    terms_put_tests("tterm", fit$term_tests, terms_canon_all(fit$term_tests$key, codes))
    terms_put_tests("tvar", fit$var_tests, fit$var_tests$key)
  }
  if (spec == "t01") blank <- rbind(blank, terms_put_cme(fit, 1, "cme_x1_x2", NULL, codes, "stat"))
  if (spec == "t24") terms_put_tp("tp_x6", fit$turning_points, "x6")
  blank
}

# Compare one case with both references, and the blanks with Stata's flags
tt_expect_case <- function(r, stata_file, r_file, model, case, spec) {
  lab <- paste(model, spec, case)
  st <- terms_ref_rows(stata_file, model, case, spec)
  testthat::expect_gt(nrow(st), 0)
  terms_expect_parity(r$rows, st, r$blank, paste(lab, "(Stata)"))
  if (!is.null(r_file)) {
    rr <- terms_ref_rows(r_file, model, case, spec)
    testthat::expect_gt(nrow(rr), 0)
    terms_expect_parity(r$rows, rr, r$blank, paste(lab, "(R)"))
  }
  terms_expect_blanks(r$blank, st, lab)
}

# ------------------------------------------------------- canonical names

# Split a key "prod:<n>:<k1>:<k2>" into k1 and k2
terms_split_prod <- function(key) {
  rest <- substring(key, 6)
  n <- as.integer(sub(":.*$", "", rest))
  rest <- substring(rest, nchar(n) + 2)
  c(substr(rest, 1, n), substring(rest, n + 2))
}

# A column key's (or a term key's) canonical name, as Stata's: x1, 2.f1,
# c.x1#c.x2, 2.f1#c.x2, 2.f1#2.f2, c.x3#c.x3, _cons; a factor's term i.f1.
# codes maps each factor's levels to Stata's codes; tnames maps a
# transformed covariate's key (log:x, ihs:x) to the reference's name.
terms_canon <- function(key, codes, tnames = list(), inner = FALSE) {
  if (key == "intercept") return("_cons")
  if (startsWith(key, "prod:")) {
    k <- terms_split_prod(key)
    return(paste(terms_canon(k[1], codes, tnames, TRUE), terms_canon(k[2], codes, tnames, TRUE), sep = "#"))
  }
  if (startsWith(key, "sq:")) {
    c1 <- terms_canon(substring(key, 4), codes, tnames, TRUE)
    return(paste(c1, c1, sep = "#"))
  }
  if (startsWith(key, "fac:")) {
    rest <- substring(key, 5)
    n <- as.integer(sub(":.*$", "", rest))
    rest <- substring(rest, nchar(n) + 2)
    v <- substr(rest, 1, n)
    if (nchar(rest) == n) return(paste0("i.", v))
    lev <- substring(rest, n + 2)
    return(paste0(codes[[v]][[lev]], ".", v))
  }
  v <- if (!is.null(tnames[[key]])) tnames[[key]] else sub("^(cov|log|ihs):", "", key)
  if (inner) paste0("c.", v) else v
}
terms_canon_all <- function(keys, codes, tnames = list()) vapply(keys, terms_canon, "", codes = codes, tnames = tnames, USE.NAMES = FALSE)

# --------------------------------------------------- the long form

terms_rows_env <- new.env()
terms_put <- function(block, eq, term, col, quantity, value) {
  n <- length(value)
  if (n == 0) return(invisible())
  terms_rows_env$out[[length(terms_rows_env$out) + 1]] <- data.frame(
    block = block, eq = rep(eq, length.out = n), term = rep(term, length.out = n), col = rep(col, length.out = n),
    quantity = quantity, value = unname(as.numeric(value)), stringsAsFactors = FALSE)
}
terms_collect <- function(family, model, case, spec) {
  x <- do.call(rbind, terms_rows_env$out)
  terms_rows_env$out <- list()
  data.frame(family = family, model = model, case = case, spec = spec, x, stringsAsFactors = FALSE)
}

# A table of estimates (estimate, se, and the statistic named stat_col, p) as
# b, se, stat, p; omitted rows by reason
terms_put_table <- function(block, eq, term, col, tab, stat_col) {
  terms_put(block, eq, term, col, "b", tab$estimate)
  terms_put(block, eq, term, col, "se", tab$se)
  terms_put(block, eq, term, col, "stat", tab[[stat_col]])
  terms_put(block, eq, term, col, "p", tab$p)
}
# A variance matrix within a block: names a|b of its rows' (term, col)
terms_put_vcov <- function(block, eq, V, ids) {
  if (length(ids) == 0) return(invisible())
  terms_put(block, eq, rep(ids, times = length(ids)), rep(ids, each = length(ids)), "V", as.vector(V))
}

# The coefficient table (block coef, or ratio), its variance, and the
# omitted columns (an empty cell or collinear: Stata's o. columns)
terms_put_coefs <- function(block, coefs, V, codes, stat_col, tnames = list(), eq = "", keep = rep(TRUE, nrow(coefs))) {
  cf <- coefs[keep, ]
  est <- cf[!cf$omitted, ]
  nm <- terms_canon_all(est$key, codes, tnames)
  terms_put_table(block, eq, nm, "", est, stat_col)
  om <- cf[cf$omitted & cf$omit_reason %in% c("cell_empty", "collinear"), ]
  terms_put(block, eq, terms_canon_all(om$key, codes, tnames), "", "omitted", rep(1, nrow(om)))
  if (!is.null(V)) {
    vn <- terms_canon_all(rownames(V), codes, tnames)
    terms_put(block, "", rep(vn, times = length(vn)), rep(vn, each = length(vn)), "V", as.vector(V))
  }
}

# A margins block from a 1.0.0-style table (ame, mem, pred_margins rows by
# key, with the variance by key): the identified rows, the omitted ones
# (collinear: no identified column) posted as omitted, the blank ones
# (effect_not_identified) left out and returned
terms_put_margins <- function(block, tab, V, codes, stat_col, eq = "", tnames = list()) {
  ok <- !tab$omitted
  nm <- terms_canon_all(tab$key, codes, tnames)
  x <- tab[ok, ]
  terms_put_table(block, eq, nm[ok], "", x, stat_col)
  om <- tab$omitted & tab$omit_reason %in% "collinear"
  terms_put(block, eq, nm[om], "", "omitted", rep(1, sum(om)))
  if (!is.null(V) && nrow(V) > 0) {
    ids <- paste0(terms_canon_all(rownames(V), codes, tnames), "|")
    terms_put_vcov(block, eq, V, ids)
  }
  b <- tab$omitted & tab$omit_reason %in% "effect_not_identified"
  terms_blank(block, eq, nm[b], "")
}

# Blank items: a data frame (block, eq, term, col)
terms_blank <- function(block, eq, term, col) {
  n <- length(term)
  data.frame(block = rep(block, n), eq = rep(eq, length.out = n), term = term, col = rep(col, length.out = n),
             stringsAsFactors = FALSE)
}

# The conditional effects of one specification (spec number i) as block
# `block`, and their differences as `dblock`; covariate moderators' columns
# at1, at2, ... (differences at2vs1, ...), factor moderators' <code>.f
# (differences <code>vs<code1>.f). Returns the blank items' term|col names.
terms_put_cme <- function(fit, i, block, dblock, codes, stat_col, tnames = list()) {
  blank <- terms_blank(character(0), character(0), character(0), character(0))
  tab <- fit$cme[fit$cme$spec == i, ]
  for (eq in unique(tab$eq)) {
    t <- tab[tab$eq == eq, ]
    term <- terms_canon_all(t$key, codes, tnames)
    col <- ifelse(is.na(t$at_level), paste0("at", t$at), paste0(vapply(seq_len(nrow(t)), function(r)
      if (is.na(t$at_level[r])) "" else codes[[t$moderator[r]]][[t$at_level[r]]], ""), ".", t$moderator))
    ok <- !t$omitted
    terms_put_table(block, eq, term[ok], col[ok], t[ok, ], "stat")
    blank <- rbind(blank, terms_blank(block, eq, term[!ok], col[!ok]))
    vl <- fit$cme_vcov[[as.character(i)]]
    V <- vl[[match(eq, names(vl))]]
    if (nrow(V)) terms_put_vcov(block, eq, V, paste(term[ok], col[ok], sep = "|")[match(rownames(V), t$id[ok])])
  }
  if (!is.null(dblock) && !is.null(fit$cme_diff)) {
    tab <- fit$cme_diff[fit$cme_diff$spec == i, ]
    for (eq in unique(tab$eq)) {
      t <- tab[tab$eq == eq, ]
      term <- terms_canon_all(t$key, codes, tnames)
      col <- vapply(seq_len(nrow(t)), function(r) {
        if (is.na(t$at_level[r])) paste0("at", t$at[r], "vs", t$vs[r])
        else paste0(codes[[t$moderator[r]]][[t$at_level[r]]], "vs", codes[[t$moderator[r]]][[t$vs_level[r]]], ".", t$moderator[r])
      }, "")
      ok <- !t$omitted
      terms_put_table(dblock, eq, term[ok], col[ok], t[ok, ], "stat")
      blank <- rbind(blank, terms_blank(dblock, eq, term[!ok], col[!ok]))
      vl <- fit$cme_diff_vcov[[as.character(i)]]
      V <- vl[[match(eq, names(vl))]]
      if (nrow(V)) terms_put_vcov(dblock, eq, V, paste(term[ok], col[ok], sep = "|")[match(rownames(V), t$id[ok])])
    }
  }
  blank
}

# A turning-point row (block tp_<x>)
terms_put_tp <- function(block, tp, x, tnames = list()) {
  r <- tp[tp$variable == x, ]
  nm <- if (!is.null(tnames[[r$key]])) tnames[[r$key]] else x
  terms_put(block, "", nm, "", "b", r$estimate)
  terms_put(block, "", nm, "", "se", r$se)
  terms_put(block, "", nm, "", "stat", r$stat)
  terms_put(block, "", nm, "", "p", r$p)
  terms_put(block, "", nm, "", "kind", as.numeric(r$kind == "maximum"))
  if (!is.na(r$tpx)) terms_put(block, "", nm, "", "bx", r$tpx)
  if (!is.na(r$tpx_se)) terms_put(block, "", nm, "", "sex", r$tpx_se)
}

# A test table (tterm, tvar): stat, df, p, and df_r for F
terms_put_tests <- function(block, tab, names_) {
  ok <- is.na(tab$omit_reason)
  terms_put(block, "", names_[ok], "", "stat", tab$stat[ok])
  terms_put(block, "", names_[ok], "", "df", tab$df[ok])
  terms_put(block, "", names_[ok], "", "p", tab$p[ok])
  f <- ok & tab$type == "F"
  terms_put(block, "", names_[f], "", "df_r", tab$df2[f])
}

# ----------------------------------------------------- the comparison

# Compare the estimator's rows with a reference's under the decision rule:
# every reference row needs the estimator's row and every estimator row the
# reference's, except the reference's rows of blank items (the estimator's
# effect_not_identified, judged against Stata's estimability flags by
# terms_expect_blanks()) and its behavior blocks. Returns the comparison.
terms_expect_parity <- function(mod, ref, blank, label) {
  cmp <- terms_parity(mod, ref, blank)
  bad <- cmp[!cmp$pass, ]
  testthat::expect(nrow(bad) == 0, sprintf(
    "%s: %d of %d values outside the decision rule. First: %s", label, nrow(bad), nrow(cmp),
    if (nrow(bad)) paste(utils::capture.output(print(utils::head(bad[, c("block", "eq", "term", "col", "quantity", "value_s", "value_r", "measure", "diff")], 8), row.names = FALSE)), collapse = "\n") else ""))
  invisible(cmp)
}
terms_parity <- function(mod, ref, blank) {
  ref <- ref[!grepl("^(est_|beh_|x_)", ref$block), ]
  if (!is.null(blank) && nrow(blank)) {
    k <- function(...) paste(..., sep = "\r")
    item <- k(blank$block, blank$eq, blank$term, blank$col)
    drop <- k(ref$block, ref$eq, ref$term, ref$col) %in% item
    # the variance rows of a blank item, in either position
    vi <- k(blank$block, blank$eq, paste(blank$term, blank$col, sep = "|"))
    vrow <- ref$quantity == "V" & (k(ref$block, ref$eq, ref$term) %in% vi | k(ref$block, ref$eq, ref$col) %in% vi)
    ref <- ref[!(drop | vrow), ]
  }
  tmc_compare(mod, ref)
}

# The blank items of a block against Stata's estimability flags (block
# est_<block>): the estimator leaves blank exactly the items Stata marks not
# estimable. Returns c(blank, not_estimable, disagree)
terms_expect_blanks <- function(blank, ref, label) {
  r <- terms_blank_check(blank, ref)
  testthat::expect(length(r$dis) == 0, sprintf("%s: blank items and Stata's estimability flags disagree: %s", label,
                                              paste(r$dis, collapse = ", ")))
  r$counts
}
terms_blank_check <- function(blank, ref) {
  est <- ref[startsWith(ref$block, "est_"), ]
  flagged <- paste(sub("^est_", "", est$block), est$eq, est$term, est$col, sep = "|")[est$value == 0]
  checked <- unique(sub("^est_", "", est$block))
  b <- if (is.null(blank)) NULL else blank[blank$block %in% checked, ]
  ours <- if (is.null(b) || !nrow(b)) character(0) else paste(b$block, b$eq, b$term, b$col, sep = "|")
  dis <- union(setdiff(ours, flagged), setdiff(flagged, ours))
  list(dis = dis, counts = c(blank = length(ours), not_estimable = length(flagged), disagree = length(dis)))
}
