# terms_engine.R
#
# The term engine (INTERACTIONS_SPEC.md, Section 2): the shared builder of
# the design matrix from the data and a list of model terms, with a record
# of every column. With no declared term and no transformation it returns
# exactly what prep_design() (R/ols_design.R) returns, plus `record`. Since
# X3 every analysis's estimator calls it in place of prep_design(), with no
# declared terms; the layers' .init() rows still come from ols_terms() until
# X6 (INTERACTIONS_SPEC.md, Section 14.2, item 3). Base R only (Plan S2).
#
# The terms (Section 2.1). `model_terms` is a list of character vectors:
#   "x"            a main effect (a covariate or a factor)
#   c("x1", "x2")  a product: covariate x covariate, factor x covariate (in
#                  either order) or factor x factor
#   c("x", "x")    the square of a covariate
# NULL means the main effect of every covariate and every factor, as in
# 1.0.0. `transforms` names, for covariates, "none", "log" or "ihs"; a
# covariate is transformed everywhere it appears (its main effect, products
# and square) or nowhere. NULL means none.
#
# Order (Section 2.4): the intercept, then the main effects in 1.0.0's order
# (covariates in box order, then factors in box order) whatever the order of
# `model_terms`, then the declared terms in the order given. Within a factor
# term, levels in level order, the first factor's levels varying slowest.
#
# Keys (Section 2.4; CONVENTIONS 8): intercept, cov:<name>,
# fac:<nchar>:<name>:<level>; log:<name> and ihs:<name> in place of
# cov:<name>; sq:<base key>; prod:<nchar(k1)>:<k1>:<k2>, k1 and k2 the
# component keys in the order the term lists its variables. A term's own key
# (record$terms) is the column key for a covariate term, fac:<nchar>:<name>
# for a factor's main effect, and the prod: or sq: form of its variables'
# keys (the factor's key fac:<nchar>:<name>) for a declared term.
#
# Labels: x1, f1: High, ln(x1), asinh(x1), x1 (times) x2, f1: High (times)
# x2, f1: High (times) f2: Low, x1 (squared), in the order the term lists its
# variables. The labels and the rows come from names and levels alone
# (terms_rows()), so the jamovi .init() builds them on zero rows.
#
# The record (Section 2.2), one entry per row of the coefficient table:
#   record$columns     key, label, kind (intercept, covariate, level,
#                      product, square), term (the term's key), omit_reason
#                      (as in 1.0.0, plus cell_empty), in_X
#   record$components  for each key: variable, form (value, indicator),
#                      level, transform (none, log, ihs; NA for an
#                      indicator), one row per component
#   record$terms       each term: key, label, kind (intercept, main,
#                      product, square), variables
#   record$transforms  each covariate's transformation
# terms_values() evaluates columns from the record at given covariate values
# and factor levels; terms_derivative() gives each column's derivative with
# respect to a covariate by Section 2.2's formula.
#
# Messages are codes and data (R/conditions.R); the layer writes the text
# (hard rule 6). Rejections: bad_argument (model_terms, transforms),
# term_too_many (1.5.0), factor_square (1.5.0), term_repeated, log_domain.
# Notes: term_variable_missing (INFO), hierarchy
# (WARNING), cell_empty (WARNING), and 1.0.0's factor notes. Their wordings
# are drafts in INTERACTIONS_SPEC.md, Section 7, settled at Stop 2.

term_key_log <- function(name) paste0("log:", name)
term_key_ihs <- function(name) paste0("ihs:", name)
term_key_sq <- function(key) paste0("sq:", key)
term_key_prod <- function(k1, k2) paste0("prod:", nchar(k1), ":", k1, ":", k2)
term_key_factor <- function(name) paste0("fac:", nchar(name), ":", name)

terms_times <- paste0(" ", intToUtf8(0xD7), " ")  # " (times) ", U+00D7
terms_squared <- intToUtf8(0xB2)  # superscript two, U+00B2

# A covariate's key and label on its transformed scale
terms_cov_key <- function(v, tr) switch(tr, none = term_key_cov(v), log = term_key_log(v), ihs = term_key_ihs(v))
terms_cov_label <- function(v, tr) switch(tr, none = v, log = paste0("ln(", v, ")"), ihs = paste0("asinh(", v, ")"))

# The checked terms: main effects in 1.0.0's order, the declared terms in
# their order, each covariate's transformation, and the notes that need no
# data (term_variable_missing, hierarchy). Rejects malformed arguments and
# repeated terms.
terms_spec <- function(covs, factors, model_terms = NULL, transforms = NULL) {
  if (is.null(covs)) covs <- character(0)
  if (is.null(factors)) factors <- character(0)
  # Transformations: covariates only, each none, log or ihs
  tr <- stats::setNames(rep("none", length(covs)), covs)
  if (length(transforms) > 0) {
    tv <- unlist(transforms)
    if (!is.character(tv) || is.null(names(tv)) || anyNA(tv) || anyDuplicated(names(tv)) ||
        !all(tv %in% c("none", "log", "ihs")) || !all(names(tv) %in% covs)) {
      rm_reject("bad_argument", argument = "transforms")
    }
    tr[names(tv)] <- tv
  }
  if (is.null(model_terms)) model_terms <- as.list(c(covs, factors))
  if (!is.list(model_terms) || !all(vapply(model_terms, function(t) is.character(t) && length(t) >= 1 && !anyNA(t), TRUE))) {
    rm_reject("bad_argument", argument = "model_terms")
  }
  # A term holds at most two variables: a product of three or more, or a
  # power of 3 or more, which jamovi's Model Builder can make, stops with its
  # own message (D5e-F-05), before any other check of the terms
  for (t in model_terms) terms_check_size(t, covs, tr)
  notes <- list()
  known <- c(covs, factors)
  kept <- list()
  for (t in model_terms) {
    gone <- setdiff(t, known)
    if (length(gone) > 0) {
      notes[[length(notes) + 1]] <- rm_note("term_variable_missing", variables = t, missing = gone)
      next
    }
    # A variable twice is a square, which only a covariate has
    if (length(t) == 2 && t[1] == t[2] && !(t[1] %in% covs)) rm_reject("factor_square", variable = t[1])
    kept[[length(kept) + 1]] <- t
  }
  # A term is the same term whatever the order of its variables
  sig <- vapply(kept, function(t) paste(sort(t), collapse = "\r"), "")
  if (anyDuplicated(sig)) {
    t <- kept[[anyDuplicated(sig)]]
    rm_reject("term_repeated", variables = t, label = terms_term_label(t, covs, tr))
  }
  mains <- unlist(kept[lengths(kept) == 1])
  declared <- kept[lengths(kept) == 2]
  main_covs <- covs[covs %in% mains]
  main_factors <- factors[factors %in% mains]
  # Hierarchy (Section 2.6): each variable of a declared term without its
  # main effect, once per term
  for (t in declared) {
    for (v in unique(t[!(t %in% mains)])) {
      notes[[length(notes) + 1]] <- rm_note("hierarchy", variables = t, label = terms_term_label(t, covs, tr), variable = v)
    }
  }
  in_model <- unique(c(mains, unlist(declared)))
  list(covs = covs, factors = factors, main_covs = main_covs, main_factors = main_factors, declared = declared,
       transforms = tr, model_covs = covs[covs %in% in_model], model_factors = factors[factors %in% in_model],
       notes = notes)
}

# A term's own key and label
terms_var_key <- function(v, covs, tr) if (v %in% covs) terms_cov_key(v, tr[[v]]) else term_key_factor(v)
terms_var_label <- function(v, covs, tr) if (v %in% covs) terms_cov_label(v, tr[[v]]) else v
terms_term_key <- function(t, covs, tr) {
  k <- vapply(t, terms_var_key, "", covs = covs, tr = tr, USE.NAMES = FALSE)
  if (length(t) == 1) k else if (t[1] == t[2]) term_key_sq(k[1]) else term_key_prod(k[1], k[2])
}
terms_term_label <- function(t, covs, tr) {
  l <- vapply(t, terms_var_label, "", covs = covs, tr = tr, USE.NAMES = FALSE)
  if (length(t) == 2 && t[1] == t[2]) paste0(l[1], terms_squared) else paste(l, collapse = terms_times)
}

# Superscript digits 0 to 9 (U+2070, U+00B9, U+00B2, U+00B3, U+2074 to U+2079)
terms_superscripts <- intToUtf8(c(0x2070, 0xB9, 0xB2, 0xB3, 0x2074:0x2079), multiple = TRUE)

# The label of a term of more than two variables, as the Model Builder makes
# it: each variable once, in the order it first appears, with its power as a
# superscript when it appears more than once ("x1\u00b3", "x1\u00b2 \u00d7 x2")
terms_long_label <- function(t, covs, tr) {
  v <- unique(t)
  k <- vapply(v, function(x) sum(t == x), 0L, USE.NAMES = FALSE)
  l <- vapply(v, terms_var_label, "", covs = covs, tr = tr, USE.NAMES = FALSE)
  sup <- vapply(k, function(n) if (n == 1) "" else paste(terms_superscripts[as.integer(strsplit(as.character(n), "")[[1]]) + 1], collapse = ""), "")
  paste(paste0(l, sup), collapse = terms_times)
}

# A term of more than two variables is rejected (term_too_many), naming it
terms_check_size <- function(t, covs, tr) {
  if (length(t) > 2) rm_reject("term_too_many", variables = t, label = terms_long_label(t, covs, tr))
  invisible(TRUE)
}

# The coefficient-table rows and the record's skeleton, from names and
# levels alone (shared with the jamovi .init(), which sees zero rows).
# Returns list(rows = data.frame(key, label, type, variable, level) as
# ols_terms() builds it, record). With no declared term and no
# transformation, rows is identical() to ols_terms(covs, factors,
# factor_levels).
terms_rows <- function(covs, factors, factor_levels, model_terms = NULL, transforms = NULL, spec = NULL) {
  if (is.null(spec)) spec <- terms_spec(covs, factors, model_terms, transforms)
  tr <- spec$transforms
  covs <- spec$covs
  key <- "intercept"; label <- "Intercept"; type <- "intercept"; variable <- NA_character_; level <- NA_character_
  kind <- "intercept"; term <- "intercept"
  comps <- list(intercept = data.frame(variable = character(0), form = character(0), level = character(0),
                                       transform = character(0), stringsAsFactors = FALSE))
  tkey <- "intercept"; tlabel <- "Intercept"; tkind <- "intercept"; tvars <- list(character(0))
  add <- function(k, lab, ty, va, le, ki, te, comp) {
    key <<- c(key, k); label <<- c(label, lab); type <<- c(type, ty); variable <<- c(variable, va)
    level <<- c(level, le); kind <<- c(kind, ki); term <<- c(term, te)
    comps[[k]] <<- comp
  }
  add_term <- function(k, lab, ki, vars) {
    tkey <<- c(tkey, k); tlabel <<- c(tlabel, lab); tkind <<- c(tkind, ki); tvars[[length(tvars) + 1]] <<- vars
  }
  comp_cov <- function(v) data.frame(variable = v, form = "value", level = NA_character_, transform = tr[[v]],
                                     stringsAsFactors = FALSE)
  comp_lev <- function(v, lev) data.frame(variable = v, form = "indicator", level = lev, transform = NA_character_,
                                          stringsAsFactors = FALSE)
  # One factor's levels after its first (the coefficient rows), with each
  # level's key, label and component
  lev_parts <- function(v) {
    levs <- factor_levels[[v]][-1]
    list(levels = levs, keys = vapply(levs, function(l) term_key_fac(v, l), "", USE.NAMES = FALSE),
         labels = paste0(v, ": ", levs))
  }

  # Main effects, 1.0.0's order
  for (v in spec$main_covs) {
    k <- terms_cov_key(v, tr[[v]])
    add(k, terms_cov_label(v, tr[[v]]), "covariate", v, NA_character_, "covariate", k, comp_cov(v))
    add_term(k, terms_cov_label(v, tr[[v]]), "main", v)
  }
  for (v in spec$main_factors) {
    tk <- term_key_factor(v)
    p <- lev_parts(v)
    for (i in seq_along(p$levels)) add(p$keys[i], p$labels[i], "factor", v, p$levels[i], "level", tk, comp_lev(v, p$levels[i]))
    add_term(tk, v, "main", v)
  }
  # Declared terms, in their order
  for (t in spec$declared) {
    tk <- terms_term_key(t, covs, tr)
    tl <- terms_term_label(t, covs, tr)
    if (t[1] == t[2]) {
      add(tk, tl, "square", NA_character_, NA_character_, "square", tk, rbind(comp_cov(t[1]), comp_cov(t[1])))
      add_term(tk, tl, "square", t)
      next
    }
    add_term(tk, tl, "product", t)
    # Each variable's columns: (key, label, component) per column
    parts <- lapply(t, function(v) {
      if (v %in% covs) list(keys = terms_cov_key(v, tr[[v]]), labels = terms_cov_label(v, tr[[v]]), comps = list(comp_cov(v)))
      else {
        p <- lev_parts(v)
        list(keys = p$keys, labels = p$labels, comps = lapply(p$levels, function(l) comp_lev(v, l)))
      }
    })
    # The first variable's columns vary slowest
    for (i in seq_along(parts[[1]]$keys)) {
      for (j in seq_along(parts[[2]]$keys)) {
        add(term_key_prod(parts[[1]]$keys[i], parts[[2]]$keys[j]),
            paste0(parts[[1]]$labels[i], terms_times, parts[[2]]$labels[j]),
            "product", NA_character_, NA_character_, "product", tk,
            rbind(parts[[1]]$comps[[i]], parts[[2]]$comps[[j]]))
      }
    }
  }
  # Keys are length-prefixed, so two rows cannot share one (an internal fault)
  if (anyDuplicated(key)) stop("terms_rows(): the key ", key[anyDuplicated(key)], " is repeated")

  rows <- data.frame(key = key, label = label, type = type, variable = variable, level = level, stringsAsFactors = FALSE)
  record <- list(
    columns = data.frame(key = key, label = label, kind = kind, term = term, omit_reason = NA_character_,
                         in_X = FALSE, stringsAsFactors = FALSE),
    components = comps[key],
    terms = data.frame(key = tkey, label = tlabel, kind = tkind, stringsAsFactors = FALSE),
    transforms = tr
  )
  record$terms$variables <- tvars
  list(rows = rows, record = record)
}

# A column's components evaluated at covariate values `xcov` (a named list
# of numeric vectors, on the raw scale) and factor values `xfac` (a named
# list of factors): the values h of Section 2.2
terms_component_values <- function(comp, xcov, xfac) {
  lapply(seq_len(nrow(comp)), function(k) {
    v <- comp$variable[k]
    if (comp$form[k] == "indicator") return(as.numeric(xfac[[v]] == comp$level[k]))
    x <- xcov[[v]]
    switch(comp$transform[k], none = x, log = log(x), ihs = asinh(x))
  })
}

# The columns `keys` (default: those in X) at the values `xcov` and `xfac`,
# as an n x p matrix: each column the product of its components, the
# intercept 1. A single component is used as it is, so a covariate's column
# is its vector unchanged.
terms_values <- function(record, xcov, xfac, keys = record$x_keys, n = NULL) {
  if (is.null(n)) n <- length(c(xcov, xfac)[[1]])
  cols <- lapply(keys, function(k) {
    comp <- record$components[[k]]
    if (nrow(comp) == 0) return(rep(1, n))
    h <- terms_component_values(comp, xcov, xfac)
    if (length(h) == 1) h[[1]] else h[[1]] * h[[2]]
  })
  matrix(unlist(cols, use.names = FALSE), nrow = n, dimnames = list(NULL, keys))
}

# Each column's derivative with respect to the covariate `v` (Section 2.2):
# the sum over the components on v of t'(x_v) times the other components,
# with t'(x) = 1, 1/x, 1/sqrt(x^2 + 1) for none, log, ihs. A column without
# v, and every indicator, has derivative 0
terms_derivative <- function(record, xcov, xfac, v, keys = record$x_keys, n = NULL) {
  if (is.null(n)) n <- length(c(xcov, xfac)[[1]])
  x <- xcov[[v]]
  tr <- record$transforms[[v]]
  dt <- switch(tr, none = rep(1, n), log = 1 / x, ihs = 1 / sqrt(x^2 + 1))
  cols <- lapply(keys, function(k) {
    comp <- record$components[[k]]
    on_v <- which(comp$form == "value" & comp$variable == v)
    if (length(on_v) == 0) return(rep(0, n))
    h <- terms_component_values(comp, xcov, xfac)
    d <- rep(0, n)
    for (kk in on_v) {
      others <- setdiff(seq_len(nrow(comp)), kk)
      d <- d + dt * Reduce(`*`, h[others], rep(1, n))
    }
    d
  })
  matrix(unlist(cols, use.names = FALSE), nrow = n, dimnames = list(NULL, keys))
}

# The engine: prep_design()'s work (R/ols_design.R) for any model terms.
# `s` is prep_sample()'s sample (its covs and factors the variables in the
# boxes), `data` gives each factor's levels, `perfect` the levels removed
# because they predict the outcome perfectly (omitted as "perfect"). Returns
# prep_design()'s list, then `record`.
terms_design <- function(s, data, perfect = list(), model_terms = NULL, transforms = NULL) {
  spec <- terms_spec(s$covs, s$factors, model_terms, transforms)
  factors <- spec$model_factors
  y <- s$y
  xcov <- s$xcov
  xfac <- s$xfac
  n <- s$n
  notes <- s$notes
  factor_levels <- ols_factor_levels(data, spec$factors)

  # The log's domain (Section 2.5): the rows used, after listwise deletion; a
  # value within 1.5.1's boundary tolerance of 0 is 0 (R/tolerance.R, tier 2)
  for (v in names(spec$transforms)[spec$transforms == "log"]) {
    k <- sum(rm_snap_boundary(xcov[[v]], 0) <= 0)
    if (k > 0) rm_reject("log_domain", variable = v, n = k)
  }

  tr <- terms_rows(spec$covs, spec$factors, factor_levels, spec = spec)
  terms <- tr$rows
  record <- tr$record
  terms$omit_reason <- NA_character_

  # The factors in the model: levels, reference, and 1.0.0's notes
  reference_levels <- character(0)
  present_of <- list()
  for (v in factors) {
    f <- xfac[[v]]
    all_levels <- levels(f)
    present <- levels(droplevels(f))
    reference <- present[1]
    reference_levels[v] <- reference
    present_of[[v]] <- present
    if (length(present) == 1) notes[[length(notes) + 1]] <- rm_note("factor_single_level", factor = v)
    perfect_v <- perfect[[v]]
    gone <- setdiff(all_levels, c(present, perfect_v))
    if (length(gone) > 0) notes[[length(notes) + 1]] <- rm_note("levels_absent", factor = v, levels = gone)
    if (!identical(reference, all_levels[1])) {
      notes[[length(notes) + 1]] <- rm_note("reference_changed", factor = v, level = reference)
    }
  }
  notes <- c(notes, spec$notes)

  # Each row's omission: a level that is the reference, predicts perfectly
  # or is absent, as in 1.0.0, for main effects and products alike; then a
  # product whose column is zero in every row used (an empty cell)
  level_reason <- function(v, lev) {
    if (identical(lev, reference_levels[[v]])) "reference" else if (lev %in% present_of[[v]]) NA_character_ else
      if (lev %in% perfect[[v]]) "perfect" else "absent"
  }
  reasons <- rep(NA_character_, nrow(terms))
  for (i in seq_len(nrow(terms))) {
    comp <- record$components[[terms$key[i]]]
    ind <- which(comp$form == "indicator")
    r <- vapply(ind, function(k) level_reason(comp$variable[k], comp$level[k]), "")
    # reference before perfect before absent, whichever factor it concerns
    for (why in c("reference", "perfect", "absent")) if (why %in% r) { reasons[i] <- why; break }
  }
  in_x <- is.na(reasons)
  col_keys <- terms$key[in_x]
  X <- if (length(col_keys) > 0) terms_values(record, xcov, xfac, col_keys, n) else matrix(numeric(0), n, 0)
  empty <- col_keys[vapply(col_keys, function(k) record$columns$kind[record$columns$key == k] == "product" &&
                             any(record$components[[k]]$form == "indicator") && all(X[, k] == 0), TRUE)]
  for (k in empty) {
    i <- match(k, terms$key)
    reasons[i] <- "cell_empty"
    comp <- record$components[[k]]
    ind <- comp$form == "indicator"
    notes[[length(notes) + 1]] <- rm_note("cell_empty", key = k, label = terms$label[i], factors = comp$variable[ind],
                                          levels = comp$level[ind], covariate = comp$variable[!ind])
  }
  if (length(empty) > 0) {
    col_keys <- setdiff(col_keys, empty)
    X <- X[, col_keys, drop = FALSE]
  }
  terms$omit_reason <- reasons
  record$columns$omit_reason <- reasons
  record$columns$in_X <- record$columns$key %in% col_keys
  record$x_keys <- col_keys
  record$reference_levels <- reference_levels

  list(
    y = y, X = X, col_keys = col_keys, terms = terms, g = s$g, w = s$w,
    n = n, n_dropped = s$n_dropped, n_negative_weights = s$n_negative_weights,
    n_zero_weights = s$n_zero_weights, reference_levels = reference_levels, notes = notes,
    record = record
  )
}
