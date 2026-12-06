# terms_r_lib.R
#
# The R references' shared machinery for the 1.1.0 term pipelines, 75 to 85
# (INTERACTIONS_SPEC.md, Section 9.2), and for 1.2.0's 89b, 91b, 92b, 92d and
# 93b (through diag_r_lib.R; DIAGNOSTICS_SPEC.md, Section 11.2), and for 1.3.0's
# 95b, 96b and 97b (EXTENSIONS_SPEC.md, Section 7.1): the design built from a list of terms,
# with Stata's column names; the counterfactual data (a covariate set to a
# value, a factor to a level, every variable at its mean); the derivative of
# every column with respect to a covariate; the margins of Sections 3.2 to
# 3.7 for any model that gives its predictions and their derivatives in the
# linear indices; the delta method; the turning point (Section 3.8); the term
# and variable tests (Section 3.9); and the long-form rows the compare
# scripts read. Validation-only; sourced from the repository root after
# r_validation_lib.R. Base R and numDeriv. Written from the definitions in
# INTERACTIONS_SPEC.md; it shares no code with the package (R2 rules) and no
# code with Stata.
#
# Terms are written as Stata writes them: "x1" (a covariate), "i.f1" (a
# factor), "c.x1#c.x2", "i.f1#c.x2", "i.f1#i.f2", "c.x3#c.x3", and
# "i(2 3).f1#c.x2" for a factor's levels named explicitly. A covariate may be
# a transformation of a base variable, declared in tvars:
# list(lninc = list(base = "income", fn = "log")) makes "lninc" ln(income),
# with fn "log" or "ihs"; its derivative and every value set are on the base
# variable's own scale (Sections 2.2, 3.4, 3.6).
#
# tm_spec(terms, d, tvars, cons)  the columns: one per covariate term; one
#     per level of a factor but its first (or the levels named); the products
#     of their components' columns, the first component's levels varying
#     slowest (Stata's order); "_cons" last when cons = TRUE. Names as Stata's:
#     "x1", "2.f1", "c.x1#c.x2", "2.f1#c.x2", "2.f1#3.f2", "c.x3#c.x3".
# tm_state(spec, d)  the data as the design reads them: every base covariate
#     on its own scale, every factor as its indicator matrix
# tm_set(st, v, value)  a covariate (its base variable) set to a value, or a
#     factor set to a level, in every row
# tm_means(spec, st, w)  one row: each base covariate at its weighted mean,
#     each factor's indicators at their weighted shares (Section 3.4)
# tm_X(spec, st)  the design matrix of a state (every column)
# tm_D(spec, st, v)  the derivative of every column with respect to the base
#     covariate v, by the product rule and the transformation's derivative
#     (Section 2.2): exact, no differencing
# tm_ident(spec, X)  the omitted columns: a column with a factor component
#     that is 0 in every row (an empty cell, Section 2.7), then the columns a
#     pivoted QR (tolerance 1e-7, lm's) finds collinear with the constant and
#     the earlier columns, the later column of a set
# tm_moderator(x, w)  Section 3.6's default values: the weighted mean and one
#     SD either side, s = sqrt(n/(n-1) sum w (x - m)^2 / W), or the two values
#     when x has two
# tm_effects(model, th, items)  the estimates of a list of margins, each an
#     item list(term, col, fun), fun(th) a vector over the model's scales
# tm_delta(f, th, V)  the Jacobian of f at th by numDeriv's Richardson
#     extrapolation, in each parameter scaled by its SE, and J V J'
# tm_rows_*()  the long-form rows: family, model, case, spec, block, eq, term,
#     col, quantity, value, as terms_stata_lib.do writes them

tm_fns <- list(
  id = list(f = function(x) x, d = function(x) rep(1, length(x))),
  log = list(f = log, d = function(x) 1 / x),
  ihs = list(f = asinh, d = function(x) 1 / sqrt(x^2 + 1)))

tm_parse <- function(term) {
  lapply(strsplit(term, "#", fixed = TRUE)[[1]], function(tok) {
    if (grepl("^i\\(", tok)) {
      lv <- as.numeric(strsplit(sub("^i\\(([^)]*)\\)\\..*$", "\\1", tok), " ")[[1]])
      list(type = "i", var = sub("^i\\([^)]*\\)\\.", "", tok), levels = lv)
    } else if (startsWith(tok, "i.")) list(type = "i", var = substring(tok, 3), levels = NULL)
    else list(type = "c", var = sub("^c\\.", "", tok))
  })
}

tm_spec <- function(terms, d, tvars = list(), cons = TRUE) {
  covinfo <- function(v) if (!is.null(tvars[[v]])) tvars[[v]] else list(base = v, fn = "id")
  facs <- list()
  cols <- list()
  for (tm in terms) {
    comps <- tm_parse(tm)
    atoms <- lapply(comps, function(cp) {
      if (cp$type == "c") {
        ci <- covinfo(cp$var)
        list(list(name = if (length(comps) == 1) cp$var else paste0("c.", cp$var), type = "c", var = cp$var, base = ci$base, fn = ci$fn))
      } else {
        if (is.null(facs[[cp$var]])) facs[[cp$var]] <<- sort(unique(d[[cp$var]][!is.na(d[[cp$var]])]))
        lv <- if (is.null(cp$levels)) facs[[cp$var]][-1] else cp$levels
        lapply(lv, function(l) list(name = paste0(l, ".", cp$var), type = "i", var = cp$var, level = l))
      }
    })
    # every combination, the first component varying slowest
    idx <- rev(expand.grid(rev(lapply(atoms, seq_along)), KEEP.OUT.ATTRS = FALSE))
    for (r in seq_len(nrow(idx))) {
      at <- lapply(seq_along(atoms), function(k) atoms[[k]][[idx[r, k]]])
      cols[[length(cols) + 1]] <- list(name = paste(vapply(at, `[[`, "", "name"), collapse = "#"), atoms = at, term = tm)
    }
  }
  if (cons) cols[[length(cols) + 1]] <- list(name = "_cons", atoms = list(), term = "_cons")
  names(cols) <- vapply(cols, `[[`, "", "name")
  bases <- unique(unlist(lapply(cols, function(cl) unlist(lapply(cl$atoms, function(a) if (a$type == "c") a$base)))))
  list(cols = cols, facs = facs, bases = bases, terms = terms, tvars = tvars)
}

tm_state <- function(spec, d) {
  st <- list(n = nrow(d), cov = list(), fac = list())
  for (b in spec$bases) st$cov[[b]] <- as.numeric(d[[b]])
  for (f in names(spec$facs)) {
    lv <- spec$facs[[f]]
    st$fac[[f]] <- vapply(lv, function(l) as.numeric(d[[f]] == l), numeric(nrow(d)))
    if (!is.matrix(st$fac[[f]])) st$fac[[f]] <- matrix(st$fac[[f]], nrow = nrow(d))
    colnames(st$fac[[f]]) <- as.character(lv)
  }
  st
}

tm_set <- function(st, v, value) {
  if (!is.null(st$fac[[v]])) {
    M <- st$fac[[v]] * 0
    M[, as.character(value)] <- 1
    st$fac[[v]] <- M
  } else {
    stopifnot(!is.null(st$cov[[v]]))
    st$cov[[v]] <- rep(value, st$n)
  }
  st
}

tm_means <- function(spec, st, w) {
  W <- sum(w)
  m <- list(n = 1, cov = list(), fac = list())
  for (b in names(st$cov)) m$cov[[b]] <- sum(w * st$cov[[b]]) / W
  for (f in names(st$fac)) m$fac[[f]] <- matrix(colSums(w * st$fac[[f]]) / W, 1, dimnames = list(NULL, colnames(st$fac[[f]])))
  m
}

tm_atom <- function(a, st, deriv = FALSE) {
  if (a$type == "c") {
    x <- st$cov[[a$base]]
    if (deriv) tm_fns[[a$fn]]$d(x) else tm_fns[[a$fn]]$f(x)
  } else st$fac[[a$var]][, as.character(a$level)]
}

tm_X <- function(spec, st, cols = names(spec$cols)) {
  X <- vapply(spec$cols[cols], function(cl) {
    v <- rep(1, st$n)
    for (a in cl$atoms) v <- v * tm_atom(a, st)
    v
  }, numeric(st$n))
  if (!is.matrix(X)) X <- matrix(X, nrow = st$n, dimnames = list(NULL, cols))
  X
}

tm_D <- function(spec, st, v, cols = names(spec$cols)) {
  D <- vapply(spec$cols[cols], function(cl) {
    tot <- rep(0, st$n)
    for (k in seq_along(cl$atoms)) {
      a <- cl$atoms[[k]]
      if (a$type != "c" || a$base != v) next
      p <- tm_atom(a, st, deriv = TRUE)
      for (l in seq_along(cl$atoms)) if (l != k) p <- p * tm_atom(cl$atoms[[l]], st)
      tot <- tot + p
    }
    tot
  }, numeric(st$n))
  if (!is.matrix(D)) D <- matrix(D, nrow = st$n, dimnames = list(NULL, cols))
  D
}

tm_ident <- function(spec, X) {
  nm <- colnames(X)
  hasfac <- vapply(spec$cols[nm], function(cl) any(vapply(cl$atoms, function(a) a$type == "i", TRUE)), TRUE)
  empty <- nm[hasfac & colSums(X != 0) == 0]
  rest <- setdiff(nm, empty)
  ord <- c(intersect("_cons", rest), setdiff(rest, "_cons"))
  q <- qr(X[, ord, drop = FALSE], tol = 1e-7)
  keep <- ord[q$pivot[seq_len(q$rank)]]
  list(keep = nm[nm %in% keep], empty = empty, collinear = setdiff(rest, keep))
}

tm_moderator <- function(x, w) {
  u <- sort(unique(x))
  if (length(u) == 2) return(u)
  n <- length(x); W <- sum(w); m <- sum(w * x) / W
  s <- sqrt(n / (n - 1) * sum(w * (x - m)^2) / W)
  c(m - s, m, m + s)
}

tm_delta <- function(f, th, V) {
  # each parameter scaled by its own SE before differencing: numDeriv's step
  # is relative to the parameter, and an absolute 1e-4 when the parameter is
  # below about 1.8e-5 in magnitude, which for a coefficient of order 1e-9
  # (T06's c.big1#c.x2) moves the index by order 1e4. In u = th / se every
  # parameter is of the order of its z statistic; J = J_u / se, exactly.
  # zero.tol = Inf gives every step numDeriv's absolute part, h = 1e-4
  # (|u| + 1) SEs: with the default a parameter whose z is near 0 (85's
  # Tobit _cons, u = 3.3e-4) got h = 3.3e-8 SEs, and rounding swamped its
  # column (X1 Stage A, 2026-11-15)
  sc <- sqrt(diag(V)); sc[!is.finite(sc) | sc <= 0] <- 1
  Ju <- numDeriv::jacobian(function(u) f(u * sc), th / sc, method = "Richardson",
                           method.args = list(zero.tol = Inf))
  J <- sweep(Ju, 2, sc, "/")
  list(J = J, V = J %*% V %*% t(J))
}

# ---------------------------------------------------------------- the model
# A model is a list:
#   spec, keep         the term spec and the identified columns of X
#   designs(st)        the design matrices of a state, a list (X, and Z for
#                      zero inflation), each with the identified columns
#   ders(st, v)        the derivatives of those matrices in the base
#                      covariate v, the same list (NULL where v is absent)
#   P(th, Xs)          the predictions, an n x S matrix, one column per scale
#                      or outcome (colnames: the scales' names, Stata's eq)
#   dP(th, Xs)         their derivatives in each linear index, a list (one
#                      n x S matrix per index)
#   idx(th, Xs, Ds)    the indices' derivatives in v: a list, one vector per
#                      index, D_v beta for each (Section 3.2)
#   w                  the weights (all 1 without)
#   df                 NULL (z statistics) or the t distribution's df
#   jac_avg, jac_cov   optional (the multinomial probit only): the analytic
#                      Jacobians in th of tm_avg() and tm_ame_cov(), an
#                      S x length(th) matrix each; when every item of a
#                      block has one, tm_block() uses them instead of
#                      numDeriv's (the owner's decision of 2026-11-15: the
#                      probit's numerical Jacobians took hours per case)
tm_design_list <- function(model, st) model$designs(st)

# The average marginal effect of covariate v in state st (Section 3.2): a
# vector over the scales
tm_ame_cov <- function(model, th, st, v, Xs = model$designs(st), Ds = model$ders(st, v)) {
  dP <- model$dP(th, Xs)
  di <- model$idx(th, Xs, Ds)
  tot <- 0
  for (k in seq_along(dP)) if (!is.null(di[[k]])) tot <- tot + dP[[k]] * di[[k]]
  w <- if (st$n == 1) 1 else model$w
  colSums(w * tot) / sum(w)
}
# The average prediction in a state
tm_avg <- function(model, th, st, Xs = model$designs(st)) {
  w <- if (st$n == 1) 1 else model$w
  colSums(w * model$P(th, Xs)) / sum(w)
}

# The margins of a block: items, each list(term, col, fun(th) -> S-vector);
# returns list(est (items x scales), V (the full covariance), names)
tm_block <- function(model, th, V, items) {
  f <- function(t) unlist(lapply(items, function(it) it$fun(t)))
  est <- f(th)
  # the items' analytic Jacobians when every item has one (rows in f's
  # order: item by item, the scales within each), numDeriv's otherwise
  if (length(items) && all(vapply(items, function(it) !is.null(it$jac), TRUE))) {
    J <- do.call(rbind, lapply(items, function(it) it$jac(th)))
    dl <- list(J = J, V = J %*% V %*% t(J))
  } else dl <- tm_delta(f, th, V)
  S <- length(est) / length(items)
  list(est = est, V = dl$V, J = dl$J, S = S, items = items)
}

# Items: a covariate's AME, a factor level's discrete change, a predictive
# margin, each in a state (the data, the means, or a moderator set). The
# designs are built once, here; fun(th) only multiplies.
# Each item carries jac(th), its analytic Jacobian, when the model has
# jac_avg and jac_cov (NULL otherwise)
tm_item_cov <- function(model, st, v, term, col = "") {
  Xs <- model$designs(st); Ds <- model$ders(st, v)
  w <- if (st$n == 1) 1 else model$w
  list(term = term, col = col, fun = function(th) tm_ame_cov(model, th, st, v, Xs, Ds),
       jac = if (!is.null(model$jac_cov)) function(th) model$jac_cov(th, Xs, Ds, w))
}
tm_item_dc <- function(model, st, f, l, ref, term, col = "") {
  X1 <- model$designs(tm_set(st, f, l)); X0 <- model$designs(tm_set(st, f, ref))
  s1 <- tm_set(st, f, l)
  w <- if (s1$n == 1) 1 else model$w
  list(term = term, col = col, fun = function(th) tm_avg(model, th, s1, X1) - tm_avg(model, th, s1, X0),
       jac = if (!is.null(model$jac_avg)) function(th) model$jac_avg(th, X1, w) - model$jac_avg(th, X0, w))
}
tm_item_pm <- function(model, st, f, l, term, col = "") {
  s1 <- tm_set(st, f, l); X1 <- model$designs(s1)
  w <- if (s1$n == 1) 1 else model$w
  list(term = term, col = col, fun = function(th) tm_avg(model, th, s1, X1),
       jac = if (!is.null(model$jac_avg)) function(th) model$jac_avg(th, X1, w))
}
# The difference of two items (Section 3.7)
tm_item_diff <- function(a, b, term, col) list(term = term, col = col, fun = function(th) a$fun(th) - b$fun(th),
                                               jac = if (!is.null(a$jac) && !is.null(b$jac)) function(th) a$jac(th) - b$jac(th))

# ------------------------------------------------------------------ rows
tm_rows <- new.env()
tm_rows$keys <- list(family = "", model = "", case = "", spec = "")
tm_rows$out <- list()
tm_key <- function(family, model, case, spec) tm_rows$keys <- list(family = family, model = model, case = case, spec = spec)
tm_put <- function(block, eq, term, col, quantity, value) {
  k <- tm_rows$keys
  tm_rows$out[[length(tm_rows$out) + 1]] <- data.frame(family = k$family, model = k$model, case = k$case, spec = k$spec,
    block = block, eq = eq, term = term, col = col, quantity = quantity, value = unname(value), stringsAsFactors = FALSE)
}
tm_collect <- function() { x <- do.call(rbind, tm_rows$out); tm_rows$out <- list(); x }

tm_stat <- function(b, se, df) {
  z <- b / se
  p <- if (is.null(df)) 2 * pnorm(-abs(z)) else 2 * pt(-abs(z), df)
  list(stat = z, p = p)
}

# A coefficient table: b, se, stat, p; V; omitted columns; eqnames a
# function giving each parameter's eq (or "" for all)
# nostat: parameters posted without a statistic or p-value (NB2's /lnalpha:
# Stata reports none, nor does the module; script 48)
tm_rows_coef <- function(block, th, V, df = NULL, omitted = character(0), keepeq = FALSE, nostat = character(0)) {
  se <- sqrt(diag(V))
  s <- tm_stat(th, se, df)
  nm <- names(th)
  sp <- function(x) if (keepeq && grepl(":", x)) c(sub(":.*$", "", x), sub("^[^:]*:", "", x)) else c("", x)
  for (i in seq_along(th)) {
    e <- sp(nm[i])
    tm_put(block, e[1], e[2], "", "b", th[[i]]); tm_put(block, e[1], e[2], "", "se", se[[i]])
    if (!(nm[i] %in% nostat)) { tm_put(block, e[1], e[2], "", "stat", s$stat[[i]]); tm_put(block, e[1], e[2], "", "p", s$p[[i]]) }
  }
  for (o in omitted) { e <- sp(o); tm_put(block, e[1], e[2], "", "omitted", 1) }
  for (i in seq_along(th)) for (j in seq_along(th)) tm_put(block, "", nm[i], nm[j], "V", V[i, j])
}
# The rows of a margins block, one eq per scale; V within a scale
tm_rows_block <- function(block, B, eqs, df = NULL) {
  nI <- length(B$items); S <- B$S
  se <- sqrt(pmax(diag(B$V), 0))
  for (s in seq_len(S)) {
    ix <- (seq_len(nI) - 1) * S + s
    for (i in seq_len(nI)) {
      it <- B$items[[i]]; k <- ix[i]
      st <- tm_stat(B$est[k], se[k], df)
      tm_put(block, eqs[s], it$term, it$col, "b", B$est[k]); tm_put(block, eqs[s], it$term, it$col, "se", se[k])
      tm_put(block, eqs[s], it$term, it$col, "stat", st$stat); tm_put(block, eqs[s], it$term, it$col, "p", st$p)
    }
    for (i in seq_len(nI)) for (j in seq_len(nI)) {
      a <- B$items[[i]]; b <- B$items[[j]]
      tm_put(block, eqs[s], paste0(a$term, "|", a$col), paste0(b$term, "|", b$col), "V", B$V[ix[i], ix[j]])
    }
  }
}

# The turning point of x with coefficients b1 (on t(x)) and b2 (on t(x)^2):
# tau = -b1 / (2 b2) with its delta-method SE (Section 3.8); for a squared
# log or IHS term also exp(tau) or sinh(tau) (quantity bx, sex), each only
# when it is finite (an overflow; Section 3.8, X1-K)
tm_rows_tp <- function(block, term, th, V, n1, n2, fn = "id", df = NULL) {
  b1 <- th[[n1]]; b2 <- th[[n2]]
  tau <- -b1 / (2 * b2)
  g <- c(-1 / (2 * b2), b1 / (2 * b2^2))
  se <- sqrt(drop(t(g) %*% V[c(n1, n2), c(n1, n2)] %*% g))
  s <- tm_stat(tau, se, df)
  tm_put(block, "", term, "", "b", tau); tm_put(block, "", term, "", "se", se)
  tm_put(block, "", term, "", "stat", s$stat); tm_put(block, "", term, "", "p", s$p)
  tm_put(block, "", term, "", "kind", if (b2 < 0) 1 else 0)
  bx <- switch(fn, log = exp(tau), ihs = sinh(tau), NULL)
  sex <- switch(fn, log = exp(tau) * se, ihs = cosh(tau) * se, NULL)
  if (!is.null(bx) && is.finite(bx)) tm_put(block, "", term, "", "bx", bx)
  if (!is.null(sex) && is.finite(sex)) tm_put(block, "", term, "", "sex", sex)
}

# The Wald test of the parameters named (Section 3.9): chi2, or F = W/q on
# (q, df_r) when df_r is given
tm_wald <- function(th, V, names_, df_r = NULL) {
  b <- th[names_]
  Wd <- drop(t(b) %*% solve(V[names_, names_, drop = FALSE], b))
  q <- length(names_)
  if (is.null(df_r)) c(stat = Wd, df = q, p = pchisq(Wd, q, lower.tail = FALSE))
  else c(stat = Wd / q, df = q, p = pf(Wd / q, q, df_r, lower.tail = FALSE), df_r = df_r)
}
tm_rows_test <- function(block, name, tst) {
  for (q in names(tst)) tm_put(block, "", name, "", q, tst[[q]])
}

# The columns of a term, and of a variable with all its terms (Section 3.9);
# among the identified columns keep
tm_term_cols <- function(spec, term, keep) intersect(names(spec$cols)[vapply(spec$cols, function(cl) identical(cl$term, term), TRUE)], keep)
tm_var_cols <- function(spec, var, keep) {
  intersect(names(spec$cols)[vapply(spec$cols, function(cl) any(vapply(cl$atoms, function(a) identical(a$var, var), TRUE)), TRUE)], keep)
}

tm_var_cols_base <- function(spec, base, keep) {
  intersect(names(spec$cols)[vapply(spec$cols, function(cl) any(vapply(cl$atoms, function(a) identical(a$base, base), TRUE)), TRUE)], keep)
}

write_csv_lf <- function(x, path) { con <- file(path, open = "wb"); on.exit(close(con)); utils::write.csv(x, con, row.names = FALSE) }

# ------------------------------------------------- the main model's blocks
# The blocks of the main model (spec main) that every family references, as
# the do-files' tmain_margins and tests post them: ame, mem, mem_at, pm_f1,
# pm_f2, mod_x2, cme_x1_x2, cmeu_x1_x2, cme_x1_treat, cme_x2_f1, cme_f1_f2,
# cme_f1_x2 and their dif_ blocks, tp_x3, tterm and tvar. The model's scales
# (the columns of its predictions) are the eq of each margins row. Tests:
# Wald (chi2, or F on (q, df_r) when df_r is given), or likelihood ratio when
# lr_refit is given: lr_refit(drop) refits the model without the columns
# named and returns its log likelihood; LR = 2 (ll - ll_r) on q df.
tm_main_terms <- c("x1", "x2", "treat", "i.f1", "i.f2", "x3", "c.x1#c.x2", "i.f1#c.x2", "i.f1#i.f2", "c.treat#c.x1", "c.x3#c.x3")
tm_main_vars <- c("x1", "x2", "treat", "f1", "f2", "x3")

tm_eff_bases <- function(m, spec) if (!is.null(m$eff_bases)) m$eff_bases else spec$bases
tm_eff_facs <- function(m, spec) if (!is.null(m$facs_levels)) m$facs_levels else spec$facs
tm_has_cols <- function(m, spec, keep, v) if (!is.null(m$has_cols)) m$has_cols(v) else length(tm_var_cols_base(spec, v, keep)) > 0
tm_ame_items <- function(m, spec, stt, covs) {
  fl <- tm_eff_facs(m, spec)
  c(lapply(covs, function(v) tm_item_cov(m, stt, v, v)),
    unlist(lapply(names(fl), function(fc) { lv <- fl[[fc]]
      lapply(lv[-1], function(l) tm_item_dc(m, stt, fc, l, lv[1], paste0(l, ".", fc))) }), recursive = FALSE))
}

tm_main_blocks <- function(m, th, V, spec, st, keep, w, x2, df = NULL, eqs = colnames(m$P(th, m$designs(st))),
                           wald_names = NULL, lr_refit = NULL, ll = NULL, tp_names = c("x3", "c.x3#c.x3"), mem = TRUE,
                           pm = TRUE, drop_eff = character(0), terms = tm_main_terms, vars = tm_main_vars) {
  blk <- function(name, items) tm_rows_block(name, tm_block(m, th, V, items), eqs, df = df)
  eb <- tm_eff_bases(m, spec); fl <- tm_eff_facs(m, spec)
  covs <- eb[vapply(eb, function(v) tm_has_cols(m, spec, keep, v), TRUE)]
  covs <- setdiff(covs, drop_eff)
  blk("ame", tm_ame_items(m, spec, st, covs))
  if (mem) {
    sm <- tm_means(spec, st, w)
    blk("mem", tm_ame_items(m, spec, sm, covs))
    for (v in eb) tm_put("mem_at", "", v, "", "at", sm$cov[[v]])
    for (fc in names(fl)) for (l in fl[[fc]]) tm_put("mem_at", "", paste0(l, ".", fc), "", "at", sm$fac[[fc]][1, as.character(l)])
  }
  if (pm) for (fc in c("f1", "f2")) blk(paste0("pm_", fc), lapply(spec$facs[[fc]], function(l) tm_item_pm(m, st, fc, l, paste0(l, ".", fc))))
  dv <- tm_moderator(x2, w)
  for (j in 1:3) tm_put("mod_x2", "", "x2", paste0("at", j), "value", dv[j])
  cme_at <- function(focal, mod, vals, ff = NULL) lapply(seq_along(vals), function(j) {
    s1 <- tm_set(st, mod, vals[j])
    if (is.null(ff)) tm_item_cov(m, s1, focal, focal, paste0("at", j))
    else tm_item_dc(m, s1, ff$f, ff$l, ff$ref, paste0(ff$l, ".", ff$f), paste0("at", j))
  })
  difs <- function(items, lab) lapply(seq_along(items)[-1], function(j)
    tm_item_diff(items[[j]], items[[1]], items[[j]]$term, if (lab == "at") paste0("at", j, "vs1") else paste0(j, "vs1.", lab)))
  a <- cme_at("x1", "x2", dv); blk("cme_x1_x2", a); blk("dif_x1_x2", difs(a, "at"))
  a <- cme_at("x1", "x2", c(-1, 0.5, 2, 9)); blk("cmeu_x1_x2", a); blk("difu_x1_x2", difs(a, "at"))
  a <- cme_at("x1", "treat", c(0, 1)); blk("cme_x1_treat", a); blk("dif_x1_treat", difs(a, "at"))
  lv1 <- spec$facs$f1; lv2 <- spec$facs$f2
  a <- lapply(lv1, function(l) tm_item_cov(m, tm_set(st, "f1", l), "x2", "x2", paste0(l, ".f1")))
  blk("cme_x2_f1", a); blk("dif_x2_f1", difs(a, "f1"))
  fl <- lapply(lv1[-1], function(l1) lapply(lv2, function(l2) tm_item_dc(m, tm_set(st, "f2", l2), "f1", l1, lv1[1], paste0(l1, ".f1"), paste0(l2, ".f2"))))
  blk("cme_f1_f2", unlist(fl, recursive = FALSE))
  blk("dif_f1_f2", unlist(lapply(fl, function(a) difs(a, "f2")), recursive = FALSE))
  fx <- lapply(lv1[-1], function(l1) cme_at(NULL, "x2", dv, list(f = "f1", l = l1, ref = lv1[1])))
  blk("cme_f1_x2", unlist(fx, recursive = FALSE))
  blk("dif_f1_x2", unlist(lapply(fx, function(a) difs(a, "at")), recursive = FALSE))
  if (!is.null(tp_names)) tm_rows_tp("tp_x3", "x3", th, V, tp_names[1], tp_names[2], df = df)
  # the parameters of a set of design columns (multi-equation models name
  # theirs: wald_names(cols) gives them)
  pn <- if (is.null(wald_names)) function(cols) cols else wald_names
  test <- function(cols) {
    if (!is.null(lr_refit)) {
      llr <- lr_refit(cols)
      q <- length(pn(cols))
      lr <- 2 * (ll - llr)
      c(stat = lr, df = q, p = pchisq(lr, q, lower.tail = FALSE))
    } else tm_wald(th, V, pn(cols), df_r = df)
  }
  for (t in terms) tm_rows_test("tterm", t, test(tm_term_cols(spec, t, keep)))
  for (v in vars) tm_rows_test("tvar", v, test(tm_var_cols(spec, v, keep)))
}

# ------------------------------------------------------- the edge cases
# The edge cases' terms (Section 12), as the do-files' e_<case> locals
tm_edges <- list(t01 = c("x1", "i.f1", "c.x1#c.x2"), t01f = c("x1", "x2", "i.f1#c.x2"), t02 = c("x1", "treat", "c.treat#c.treat"),
                 t03 = c("x1", "i.f1", "i.f3", "i.f1#i.f3"), t05 = c("x1", "i.g50", "i.g50#c.x1"), t06 = c("x2", "big1", "c.big1#c.x2"),
                 t07 = c("x1", "x2", "x4", "c.x1#c.x2", "c.x4#c.x2", "c.x5#c.x2"), t08 = c("x1", "w", "c.x1#c.w"),
                 t12 = c("x1", "x2m", "c.x1#c.x2m"), t24 = c("x1", "x6", "c.x6#c.x6"))
tm_vars_of <- function(terms) unique(unlist(lapply(terms, function(t) vapply(tm_parse(t), `[[`, "", "var"))))

# The blocks of an edge case, as tedge_margins posts them: ame (a variable
# whose every column is omitted posted as omitted, as margins marks it); t01
# cme_x1_x2; t03 pm_f1; t24 the turning point of x6 (tp_names, the
# parameters' names)
tm_edge_blocks <- function(e, m, th, V, spec, st, keep, w, d, df = NULL, eqs = colnames(m$P(th, m$designs(st))),
                           tp_names = c("x6", "c.x6#c.x6")) {
  blk <- function(name, items) tm_rows_block(name, tm_block(m, th, V, items), eqs, df = df)
  eb <- tm_eff_bases(m, spec)
  covs <- eb[vapply(eb, function(v) tm_has_cols(m, spec, keep, v), TRUE)]
  blk("ame", tm_ame_items(m, spec, st, covs))
  for (v in setdiff(eb, covs)) for (q in eqs) tm_put("ame", q, v, "", "omitted", 1)
  if (e == "t01") {
    dv <- tm_moderator(d$x2, w)
    blk("cme_x1_x2", lapply(1:3, function(j) tm_item_cov(m, tm_set(st, "x2", dv[j]), "x1", "x1", paste0("at", j))))
  }
  if (e == "t03") blk("pm_f1", lapply(spec$facs$f1, function(l) tm_item_pm(m, st, "f1", l, paste0(l, ".f1"))))
  if (e == "t24") tm_rows_tp("tp_x6", "x6", th, V, tp_names[1], tp_names[2], df = df)
}

# ------------------------------------------- binary and fractional fits
# The Bernoulli log likelihood, sum w {y ln F(eta) + (1 - y) ln(1 - F(eta))},
# F the logistic or normal cdf; y in [0, 1] (fractional regression's
# quasi-likelihood is the same function). Per row: the score g (in eta) and
# the observed information's h = -d2 ll / d eta2, analytic:
#   logit   g = y - p, h = p (1 - p)
#   probit  g = y l1 - (1 - y) l0, h = y l1 (l1 + eta) + (1 - y) l0 (l0 - eta),
#           l1 = phi/Phi, l0 = phi/(1 - Phi), in logs
tm_bern_rows <- function(eta, y, link) {
  if (link == "logit") {
    p <- plogis(eta)
    list(ll = y * plogis(eta, log.p = TRUE) + (1 - y) * plogis(-eta, log.p = TRUE), g = y - p, h = p * (1 - p))
  } else {
    lP <- pnorm(eta, log.p = TRUE); lQ <- pnorm(-eta, log.p = TRUE); ld <- dnorm(eta, log = TRUE)
    l1 <- exp(ld - lP); l0 <- exp(ld - lQ)
    list(ll = y * lP + (1 - y) * lQ, g = y * l1 - (1 - y) * l0, h = y * l1 * (l1 + eta) + (1 - y) * l0 * (l0 - eta))
  }
}
# Newton with step-halving on columns scaled to unit norm (the scale of a
# column never affects convergence), from glm.fit's estimate; stops when
# g'H^-1 g < 1e-24 (scaled), and asserts the standardized gradient below 1e-9.
# Returns th, ll, H (the Hessian of the weighted log likelihood), Hi = -H^-1,
# S (the weighted scores, n x k)
tm_bern_fit <- function(X, y, w, link) {
  sc <- sqrt(colSums(X^2)); Xs <- sweep(X, 2, sc, "/")
  fam <- if (link == "logit") quasibinomial("logit") else quasibinomial("probit")
  b <- suppressWarnings(glm.fit(Xs, y, weights = w, family = fam, control = list(epsilon = 1e-10, maxit = 100)))$coefficients
  ev <- function(b) {
    r <- tm_bern_rows(drop(Xs %*% b), y, link)
    list(ll = sum(w * r$ll), g = colSums(Xs * (w * r$g)), H = -crossprod(Xs, Xs * (w * r$h)))
  }
  e <- ev(b)
  for (it in 1:200) {
    dd <- solve(-e$H, e$g)
    gHg <- sum(e$g * dd)
    if (gHg < 1e-24) break
    t <- 1
    repeat { en <- ev(b + t * dd); if (en$ll >= e$ll - 1e-12 * abs(e$ll) || t < 1e-10) break; t <- t / 2 }
    b <- b + t * dd; e <- en
  }
  Hi_s <- solve(-e$H)
  sg <- max(abs(e$g) * sqrt(diag(Hi_s)))
  if (!(sg < 1e-9)) stop(sprintf("tm_bern_fit (%s): standardized gradient %.3g", link, sg))
  r <- tm_bern_rows(drop(Xs %*% b), y, link)
  th <- setNames(b / sc, colnames(X))
  S <- X * (w * r$g)
  H <- -crossprod(X, X * (w * r$h))
  Hi <- Hi_s / outer(sc, sc)
  dimnames(H) <- dimnames(Hi) <- list(colnames(X), colnames(X)); colnames(S) <- colnames(X)
  list(th = th, ll = e$ll, H = H, Hi = Hi, S = S, sg = sg)
}
# The variance of an ML fit: oim -H^-1; robust n/(n - 1) H^-1 S'S H^-1;
# cluster G/(G - 1) H^-1 (sum_g S_g S_g') H^-1 (Stata's multipliers for ML)
tm_ml_vcov <- function(Hi, S, type, cl = NULL) {
  n <- nrow(S)
  V <- switch(type, oim = Hi, robust = n / (n - 1) * Hi %*% crossprod(S) %*% Hi,
              cluster = { Sg <- rowsum(S, cl); G <- nrow(Sg); G / (G - 1) * Hi %*% crossprod(Sg) %*% Hi })
  dimnames(V) <- dimnames(Hi)
  V
}
# The binary (or fractional) model for the margins: one index, P = F(eta)
tm_bern_model <- function(spec, keep, w, link) {
  Ff <- if (link == "logit") plogis else pnorm
  ff <- if (link == "logit") dlogis else dnorm
  list(spec = spec, keep = keep, w = w,
       designs = function(st) list(X = tm_X(spec, st, keep)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
       P = function(th, Xs) matrix(Ff(drop(Xs$X %*% th)), ncol = 1, dimnames = list(NULL, "")),
       dP = function(th, Xs) list(matrix(ff(drop(Xs$X %*% th)), ncol = 1)),
       idx = function(th, Xs, Ds) list(drop(Ds$X %*% th)))
}
# Ratio rows (odds ratios and the like): exp(b), exp(b) se, z and p of b
tm_rows_ratio <- function(block, th, V, omitted = character(0)) {
  for (o in omitted) tm_put(block, "", o, "", "omitted", 1)
  se <- sqrt(diag(V)); s <- tm_stat(th, se, NULL)
  for (i in seq_along(th)) {
    nm <- names(th)[i]
    tm_put(block, "", nm, "", "b", exp(th[[i]])); tm_put(block, "", nm, "", "se", exp(th[[i]]) * se[[i]])
    tm_put(block, "", nm, "", "stat", s$stat[[i]]); tm_put(block, "", nm, "", "p", s$p[[i]])
  }
}

# ------------------------------------------------------- ordered models
# In gologit2's form: P(y > j) = F(theta_j), theta_j = x'b_j + c_j, j = 1 ..
# E = J - 1. Proportional odds (ologit, oprobit) is b_j = beta, c_j = -cut_j;
# the generalized model (decision 4) has the columns in vary with their own
# b_j and every other column one coefficient. The free parameters phi map to
# (b_1, c_1, ..., b_E, c_E) through M (tm_ord_map); Stata's names:
#   po    the columns of X (no constant) and cut1 .. cutE
#   gen   eq<e>:<column> for every column and eq<e>:_cons (the full vector,
#         as ordgen posts it); the free vector names a parallel column by its
#         eq1 entry
tm_ord_map <- function(cols, E, po = TRUE, vary = character(0)) {
  k <- length(cols)
  full <- unlist(lapply(seq_len(E), function(e) paste0("eq", e, ":", c(cols, "_cons"))))
  free <- if (po) c(cols, paste0("cut", seq_len(E))) else
    c(if (length(setdiff(cols, vary))) paste0("eq1:", setdiff(cols, vary)),
      if (length(vary)) unlist(lapply(seq_len(E), function(e) paste0("eq", e, ":", vary))), paste0("eq", seq_len(E), ":_cons"))
  M <- matrix(0, length(full), length(free), dimnames = list(full, free))
  for (e in seq_len(E)) {
    for (cl in cols) {
      fr <- if (po) cl else if (cl %in% vary) paste0("eq", e, ":", cl) else paste0("eq1:", cl)
      M[paste0("eq", e, ":", cl), fr] <- 1
    }
    if (po) M[paste0("eq", e, ":_cons"), paste0("cut", e)] <- -1 else M[paste0("eq", e, ":_cons"), paste0("eq", e, ":_cons")] <- 1
  }
  MB <- lapply(seq_len(E), function(e) M[paste0("eq", e, ":", cols), , drop = FALSE])
  Mc <- lapply(seq_len(E), function(e) M[paste0("eq", e, ":_cons"), , drop = FALSE])
  list(M = M, MB = MB, Mc = Mc, E = E, po = po, cols = cols, free = free, full = full)
}
tm_ord_links <- function(link) {
  if (link == "logit") list(F = plogis, f = dlogis, d = function(z) { p <- plogis(z); p * (1 - p) * (1 - 2 * p) })
  else list(F = pnorm, f = dnorm, d = function(z) -z * dnorm(z))
}
# theta (n x E) from phi
tm_ord_theta <- function(phi, X, mp) vapply(seq_len(mp$E), function(e) drop(X %*% (mp$MB[[e]] %*% phi)) + drop(mp$Mc[[e]] %*% phi), numeric(nrow(X)))
tm_ord_eval <- function(phi, X, y, w, mp, lk, need = TRUE) {
  n <- nrow(X); E <- mp$E
  TH <- matrix(tm_ord_theta(phi, X, mp), n, E)
  Fv <- lk$F(TH); fv <- lk$f(TH); dv <- lk$d(TH)
  ia <- cbind(seq_len(n), pmax(y - 1, 1)); ic <- cbind(seq_len(n), pmin(y, E))
  Fa <- ifelse(y == 1, 1, Fv[ia]); Fc <- ifelse(y == E + 1, 0, Fv[ic])
  P <- Fa - Fc
  ll <- sum(w * log(P))
  if (!need) return(list(ll = ll))
  G <- matrix(0, n, E); D2 <- matrix(0, n, E)
  for (e in seq_len(E)) {
    a <- y == e + 1; cc <- y == e
    G[, e] <- (fv[, e] * a - fv[, e] * cc) / P
    D2[, e] <- (dv[, e] * a - dv[, e] * cc) / P
  }
  A <- lapply(seq_len(E), function(e) X %*% mp$MB[[e]] + matrix(1, n, 1) %*% mp$Mc[[e]])
  S <- Reduce(`+`, lapply(seq_len(E), function(e) A[[e]] * (w * G[, e])))
  H <- 0
  for (e in seq_len(E)) for (m in seq_len(E)) {
    h <- if (e == m) D2[, e] - G[, e]^2 else -G[, e] * G[, m]
    H <- H + crossprod(A[[e]], A[[m]] * (w * h))
  }
  colnames(S) <- mp$free; dimnames(H) <- list(mp$free, mp$free)
  list(ll = ll, g = colSums(S), S = S, H = H, P = P)
}
# Newton with step-halving, the columns scaled to unit norm while iterating;
# from slopes 0 and the constants of the marginal shares
tm_ord_fit <- function(X, y, w, link, po = TRUE, vary = character(0)) {
  E <- max(y) - 1; lk <- tm_ord_links(link)
  sc <- sqrt(colSums(X^2)); Xs <- sweep(X, 2, sc, "/")
  mp <- tm_ord_map(colnames(X), E, po, vary)
  phi <- setNames(rep(0, length(mp$free)), mp$free)
  sh <- vapply(seq_len(E), function(e) sum(w * (y > e)) / sum(w), 0)
  q <- if (link == "logit") qlogis(sh) else qnorm(sh)
  if (po) phi[paste0("cut", seq_len(E))] <- -q else phi[paste0("eq", seq_len(E), ":_cons")] <- q
  ev <- tm_ord_eval(phi, Xs, y, w, mp, lk)
  for (it in 1:300) {
    dd <- solve(-ev$H, ev$g)
    gHg <- sum(ev$g * dd)
    if (gHg < 1e-24) break
    t <- 1
    repeat {
      cand <- phi + t * dd
      ok <- tryCatch({ en <- tm_ord_eval(cand, Xs, y, w, mp, lk); is.finite(en$ll) && all(en$P > 0) }, error = function(e) FALSE, warning = function(e) FALSE)
      if ((ok && en$ll >= ev$ll - 1e-12 * abs(ev$ll)) || t < 1e-12) break
      t <- t / 2
    }
    phi <- cand; ev <- en
  }
  # unscale: a slope of column j is divided by its scale
  scale <- rep(1, length(phi)); names(scale) <- mp$free
  for (j in seq_along(mp$cols)) {
    cl <- mp$cols[j]
    hit <- if (po) cl else c(paste0("eq1:", cl), paste0("eq", seq_len(E), ":", cl))
    scale[intersect(hit, mp$free)] <- sc[j]
  }
  # the inverse information in the scaled parameters, then unscaled: exact,
  # and well conditioned whatever the columns' scales (T06's 1e8 x1)
  Hi_s <- solve(-tm_ord_eval(phi, Xs, y, w, mp, lk)$H)
  phi <- phi / scale
  ev <- tm_ord_eval(phi, X, y, w, mp, lk)
  Hi <- Hi_s / outer(scale, scale)
  sg <- max(abs(ev$g) * sqrt(diag(Hi)))
  if (!(sg < 1e-9)) stop(sprintf("tm_ord_fit (%s): standardized gradient %.3g", link, sg))
  list(th = phi, ll = ev$ll, H = ev$H, Hi = Hi, S = ev$S, mp = mp, sg = sg)
}
# The ordered model for the margins: the J probabilities (eq out1 .. outJ)
tm_ord_model <- function(spec, keep, w, link, mp) {
  lk <- tm_ord_links(link); E <- mp$E
  list(spec = spec, keep = keep, w = w,
       designs = function(st) list(X = tm_X(spec, st, keep)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
       P = function(th, Xs) {
         TH <- matrix(tm_ord_theta(th, Xs$X, mp), nrow(Xs$X), E)
         Fv <- cbind(1, lk$F(TH), 0)
         P <- Fv[, 1:(E + 1), drop = FALSE] - Fv[, 2:(E + 2), drop = FALSE]
         colnames(P) <- paste0("out", seq_len(E + 1)); P
       },
       dP = function(th, Xs) {
         TH <- matrix(tm_ord_theta(th, Xs$X, mp), nrow(Xs$X), E)
         fv <- lk$f(TH)
         lapply(seq_len(E), function(e) { D <- matrix(0, nrow(TH), E + 1); D[, e + 1] <- fv[, e]; D[, e] <- -fv[, e]; D })
       },
       idx = function(th, Xs, Ds) lapply(seq_len(E), function(e) drop(Ds$X %*% (mp$MB[[e]] %*% th))))
}
# The Brant test (Brant 1990) by its formula, from the J - 1 binary logits of
# 1(y > j) on X fitted to convergence (glm.fit at epsilon 1e-14, then
# asserted at a gradient below 1e-10): every column, and all together
tm_brant <- function(X, y) {
  Z <- cbind(X, `_cons` = 1)
  J <- max(y); k <- ncol(X)
  fits <- lapply(seq_len(J - 1), function(j) {
    f <- glm.fit(Z, as.numeric(y > j), family = binomial(), control = list(epsilon = 1e-14, maxit = 100))
    stopifnot(f$converged, max(abs(crossprod(Z, as.numeric(y > j) - f$fitted.values))) < 1e-8)
    f })
  P <- sapply(fits, `[[`, "fitted.values"); B <- sapply(fits, `[[`, "coefficients")
  inv <- lapply(seq_len(J - 1), function(j) solve(crossprod(Z, Z * (P[, j] * (1 - P[, j])))))
  V <- matrix(0, (J - 1) * (k + 1), (J - 1) * (k + 1))
  for (j in seq_len(J - 1)) for (l in seq_len(J - 1)) {
    a <- min(j, l); bq <- max(j, l)
    V[(j - 1) * (k + 1) + 1:(k + 1), (l - 1) * (k + 1) + 1:(k + 1)] <- inv[[j]] %*% crossprod(Z, Z * (P[, bq] * (1 - P[, a]))) %*% inv[[l]]
  }
  keep <- as.vector(sapply(seq_len(J - 1), function(j) (j - 1) * (k + 1) + 1:k))
  bs <- as.vector(B[1:k, ]); Vs <- V[keep, keep]
  D <- do.call(rbind, lapply(2:(J - 1), function(j) { m <- matrix(0, k, (J - 1) * k); m[, 1:k] <- diag(k); m[, (j - 1) * k + 1:k] <- -diag(k); m }))
  wald <- function(Dm) drop(t(Dm %*% bs) %*% solve(Dm %*% Vs %*% t(Dm), Dm %*% bs))
  st <- c(`_all` = wald(D), setNames(vapply(seq_len(k), function(v) wald(D[seq(v, nrow(D), by = k), , drop = FALSE]), 0), colnames(X)))
  df <- c((J - 2) * k, rep(J - 2, k))
  data.frame(term = names(st), stat = unname(st), df = df, p = pchisq(unname(st), df, lower.tail = FALSE))
}

# ---------------------------------------------------- multinomial models
# Outcomes 1 .. J, the first the base (b_1 = 0); eta_j = x'b_j. The free
# parameters stack the non-base equations, Stata's names "<j>:<column>".
#   logit   P_j = exp(eta_j) / sum_k exp(eta_k); the score and observed
#           information analytic (script 32's lg_parts, on any design)
#   probit  U_j = eta_j + e_j, e_j independent N(0, 1) (mprobit's default
#           normalization): P_j = int phi(z) prod_{m != j} Phi(z + eta_j -
#           eta_m) dz, by the composite Gauss-Legendre rule of script 32
#           (20 nodes per unit panel on [-14, 14 + max(0, -min D)]),
#           vectorized; its derivatives in the differences D likewise
tm_mn_names <- function(cols, J) unlist(lapply(2:J, function(j) paste0(j, ":", cols)))
tm_mn_B <- function(th, k, J) cbind(0, matrix(th, k, J - 1))
tm_mnl_P <- function(B, X) { E <- X %*% B; E <- exp(E - apply(E, 1, max)); E / rowSums(E) }
tm_mnl_eval <- function(th, X, Y, w) {
  k <- ncol(X); J <- ncol(Y); B <- tm_mn_B(th, k, J); P <- tm_mnl_P(B, X)
  S <- do.call(cbind, lapply(2:J, function(j) X * (w * (Y[, j] - P[, j]))))
  H <- matrix(0, length(th), length(th))
  for (a in 2:J) for (b in 2:J) {
    v <- w * P[, a] * ((a == b) - P[, b])
    H[(a - 2) * k + 1:k, (b - 2) * k + 1:k] <- -crossprod(X, v * X)
  }
  list(ll = sum(w * log(rowSums(Y * P))), S = S, g = colSums(S), H = H)
}
tm_gl20 <- local({ K <- 20; i <- seq_len(K - 1); b <- i / sqrt(4 * i^2 - 1); Jm <- matrix(0, K, K)
  Jm[cbind(i, i + 1)] <- Jm[cbind(i + 1, i)] <- b; e <- eigen(Jm, symmetric = TRUE); list(t = e$values, w = 2 * e$vectors[1, ]^2) })
tm_gl_rule <- function(Dmat) {
  hi <- 14 + ceiling(max(0, -min(Dmat)))
  edges <- seq(-14, hi, by = 1)
  list(z = unlist(lapply(edges[-length(edges)], function(a) a + (tm_gl20$t + 1) / 2)), w = rep(tm_gl20$w / 2, length(edges) - 1))
}
# For the rows of Dmat (n x m, the differences D for one outcome): P, g = dP/dD
# (n x m), and H = d2P/dD dD' (n x m x m) when need_H
tm_mnp_rows <- function(Dmat, need_H = TRUE) {
  r <- tm_gl_rule(Dmat); nr <- nrow(Dmat); m <- ncol(Dmat); K <- length(r$z)
  Z <- matrix(r$z, nr, K, byrow = TRUE); W <- matrix(r$w * dnorm(r$z), nr, K, byrow = TRUE)
  Fm <- lapply(1:m, function(a) pnorm(Z + Dmat[, a])); fm <- lapply(1:m, function(a) dnorm(Z + Dmat[, a]))
  others <- function(ex) { o <- W; for (l in setdiff(1:m, ex)) o <- o * Fm[[l]]; o }
  P <- rowSums(others(integer(0)))
  g <- matrix(sapply(1:m, function(a) rowSums(others(a) * fm[[a]])), nr, m)
  H <- NULL
  if (need_H) {
    H <- array(0, c(nr, m, m))
    for (a in 1:m) {
      H[, a, a] <- rowSums(others(a) * (-(Z + Dmat[, a])) * fm[[a]])
      if (a < m) for (b in (a + 1):m) H[, a, b] <- H[, b, a] <- rowSums(others(c(a, b)) * fm[[a]] * fm[[b]])
    }
  }
  list(P = P, g = g, H = H)
}
# All outcomes' probabilities (n x J) and dP_j/d eta_k for k = 2 .. J
tm_mnp_all <- function(B, X, need_d = TRUE) {
  E <- X %*% B; J <- ncol(B); n <- nrow(X)
  P <- matrix(0, n, J); dP <- lapply(2:J, function(k) matrix(0, n, J))
  for (j in 1:J) {
    oth <- setdiff(1:J, j)
    o <- tm_mnp_rows(E[, j] - E[, oth, drop = FALSE], need_H = FALSE)
    P[, j] <- o$P
    if (need_d) for (k in 2:J) {
      # D_m = eta_j - eta_m: dD_m/d eta_k = 1(k = j) - 1(k = m)
      dP[[k - 1]][, j] <- rowSums(sweep(o$g, 2, (k == j) - (oth == k), "*"))
    }
  }
  list(P = P, dP = dP)
}
tm_mnp_eval <- function(th, X, Y, w) {
  k <- ncol(X); J <- ncol(Y); B <- tm_mn_B(th, k, J); n <- nrow(X); q <- length(th)
  S <- matrix(0, n, q); H <- matrix(0, q, q); ll <- 0
  y <- max.col(Y)
  for (j in 1:J) {
    rows <- which(y == j); if (!length(rows)) next
    oth <- setdiff(1:J, j); Xr <- X[rows, , drop = FALSE]
    E <- Xr %*% B
    o <- tm_mnp_rows(E[, j] - E[, oth, drop = FALSE])
    # dD_a/d theta: the columns of equation r get X (r == j) - X (r == oth[a])
    M <- lapply(seq_along(oth), function(a) do.call(cbind, lapply(2:J, function(r) Xr * ((r == j) - (r == oth[a])))))
    ll <- ll + sum(w[rows] * log(o$P))
    s <- o$g / o$P
    for (a in seq_along(M)) S[rows, ] <- S[rows, ] + w[rows] * s[, a] * M[[a]]
    for (a in seq_along(M)) for (b in seq_along(M)) {
      hab <- o$H[, a, b] / o$P - s[, a] * s[, b]
      H <- H + crossprod(M[[a]], w[rows] * hab * M[[b]])
    }
  }
  list(ll = ll, S = S, g = colSums(S), H = H)
}
# Newton with step-halving on columns scaled to unit norm; the logit from 0
# but the intercepts (the shares), the probit from the logit's estimate times
# sqrt(6)/pi (mprobit.ado's start)
tm_mn_fit <- function(X, y, w, link, start = NULL) {
  J <- max(y); k <- ncol(X); Y <- outer(y, 1:J, "==") * 1
  sc <- sqrt(colSums(X^2)); Xs <- sweep(X, 2, sc, "/")
  ev <- function(t) if (link == "logit") tm_mnl_eval(t, Xs, Y, w) else tm_mnp_eval(t, Xs, Y, w)
  if (is.null(start)) {
    if (link == "logit") {
      th <- rep(0, k * (J - 1)); ic <- which(colnames(X) == "_cons")
      sh <- vapply(1:J, function(j) sum(w * (y == j)), 0)
      for (j in 2:J) th[(j - 2) * k + ic] <- log(sh[j] / sh[1]) * sc[ic]
    } else {
      th <- tm_mn_fit(X, y, w, "logit")$th * sqrt(6) / pi
      th <- th * rep(sc, J - 1)
    }
  } else th <- start * rep(sc, J - 1)
  e <- ev(th)
  for (it in 1:200) {
    dd <- solve(-e$H, e$g); gHg <- sum(e$g * dd)
    if (gHg < 1e-24) break
    t <- 1
    repeat { en <- ev(th + t * dd); if ((is.finite(en$ll) && en$ll >= e$ll - 1e-12 * abs(e$ll)) || t < 1e-12) break; t <- t / 2 }
    th <- th + t * dd; e <- en
  }
  # the inverse information in the scaled parameters, then unscaled
  Hi <- solve(-ev(th)$H) / outer(rep(sc, J - 1), rep(sc, J - 1))
  th <- th / rep(sc, J - 1)
  e <- if (link == "logit") tm_mnl_eval(th, X, Y, w) else tm_mnp_eval(th, X, Y, w)
  sg <- max(abs(e$g) * sqrt(diag(Hi)))
  if (!(sg < 1e-9)) stop(sprintf("tm_mn_fit (%s): standardized gradient %.3g", link, sg))
  nm <- tm_mn_names(colnames(X), J)
  names(th) <- nm; dimnames(Hi) <- dimnames(e$H) <- list(nm, nm); colnames(e$S) <- nm
  list(th = th, ll = e$ll, H = e$H, Hi = Hi, S = e$S, sg = sg)
}
# The multinomial model for the margins: J probabilities (eq out1 .. outJ),
# indices eta_2 .. eta_J
# The multinomial probit's probabilities' first and second derivatives in
# the indices eta_2 .. eta_J (eta_1 = 0): dP[[k - 1]] = dP/d eta_k and
# d2P[[k - 1]][[l - 1]] = d2P/d eta_k d eta_l, each n x J (a column per
# outcome j), from tm_mnp_rows()'s g = dP_j/dD and H = d2P_j/dD dD' for the
# differences D_a = eta_j - eta_{oth_a}, by the chain rule with dD_a/d eta_k =
# 1(k = j) - 1(k = oth_a)
tm_mnp_d2 <- function(B, X) {
  E <- X %*% B; J <- ncol(B); n <- nrow(X)
  dP <- lapply(2:J, function(k) matrix(0, n, J))
  d2P <- lapply(2:J, function(k) lapply(2:J, function(l) matrix(0, n, J)))
  for (j in 1:J) {
    oth <- setdiff(1:J, j)
    o <- tm_mnp_rows(E[, j] - E[, oth, drop = FALSE], need_H = TRUE)
    C <- matrix(vapply(2:J, function(k) (k == j) - (oth == k), numeric(length(oth))), length(oth), J - 1)
    for (kk in seq_len(J - 1)) {
      dP[[kk]][, j] <- drop(o$g %*% C[, kk])
      for (ll in seq_len(J - 1)) {
        s2 <- numeric(n)
        for (a in seq_along(oth)) for (b in seq_along(oth))
          if (C[a, kk] != 0 && C[b, ll] != 0) s2 <- s2 + o$H[, a, b] * (C[a, kk] * C[b, ll])
        d2P[[kk]][[ll]][, j] <- s2
      }
    }
  }
  list(dP = dP, d2P = d2P)
}
# The analytic Jacobians of the probit's margins (the rows the outcomes, the
# columns th's, equation by equation): the average probability,
# d mean(P_j) / d b_{l,c} = mean(dP_j/d eta_l X_c); a covariate's AME, with
# d_k = D_v b_k, d mean(sum_k dP_j/d eta_k d_k) / d b_{l,c} = mean((sum_k
# d2P_j/d eta_k d eta_l d_k) X_c + dP_j/d eta_l D_{v,c})
tm_mnp_jac_avg <- function(th, X, w, k, J) {
  dd <- tm_mnp_d2(tm_mn_B(th, k, J), X); W <- sum(w)
  do.call(cbind, lapply(seq_len(J - 1), function(ll)
    t(vapply(1:J, function(j) colSums(w * dd$dP[[ll]][, j] * X) / W, numeric(k)))))
}
tm_mnp_jac_cov <- function(th, X, D, w, k, J) {
  B <- tm_mn_B(th, k, J); dd <- tm_mnp_d2(B, X); W <- sum(w)
  dk <- lapply(2:J, function(kk) drop(D %*% B[, kk]))
  do.call(cbind, lapply(seq_len(J - 1), function(ll)
    t(vapply(1:J, function(j) {
      a <- numeric(nrow(X))
      for (kk in seq_len(J - 1)) a <- a + dd$d2P[[kk]][[ll]][, j] * dk[[kk]]
      colSums(w * (a * X + dd$dP[[ll]][, j] * D)) / W
    }, numeric(k)))))
}
tm_mn_model <- function(spec, keep, w, link, J) {
  k <- length(keep)
  list(spec = spec, keep = keep, w = w,
       jac_avg = if (link == "probit") function(th, Xs, wv) tm_mnp_jac_avg(th, Xs$X, wv, k, J),
       jac_cov = if (link == "probit") function(th, Xs, Ds, wv) tm_mnp_jac_cov(th, Xs$X, Ds$X, wv, k, J),
       designs = function(st) list(X = tm_X(spec, st, keep)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
       P = function(th, Xs) {
         B <- tm_mn_B(th, k, J)
         P <- if (link == "logit") tm_mnl_P(B, Xs$X) else tm_mnp_all(B, Xs$X, need_d = FALSE)$P
         colnames(P) <- paste0("out", 1:J); P
       },
       dP = function(th, Xs) {
         B <- tm_mn_B(th, k, J)
         if (link == "logit") {
           P <- tm_mnl_P(B, Xs$X)
           lapply(2:J, function(kk) P * (outer(rep(1, nrow(P)), (1:J) == kk) - P[, kk]))
         } else tm_mnp_all(B, Xs$X)$dP
       },
       idx = function(th, Xs, Ds) { B <- tm_mn_B(th, k, J); lapply(2:J, function(kk) drop(Ds$X %*% B[, kk])) })
}

# --------------------------------------------------------- count models
# Poisson and NB2 by validation/count_r_lib.R (cnt_fit(), cnt_vcov()), which
# the pipeline script sources. The model for the margins: E(y) = exp(x'b +
# off), each row's own offset; at the means (a one-row state) the exposure
# is averaged, ebar = sum w exp(off) / W, as the 1.0.0 references do
# (COUNT_SPEC CD10): exp(xbar'b) ebar. lnalpha (NB2) does not enter E(y).
tm_cnt_model <- function(spec, keep, w, off) {
  ebar <- sum(w * exp(off)) / sum(w)
  offs <- function(n) if (n == 1) log(ebar) else off
  list(spec = spec, keep = keep, w = w,
       designs = function(st) list(X = tm_X(spec, st, keep), off = offs(st$n)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
       P = function(th, Xs) matrix(exp(drop(Xs$X %*% th[keep]) + Xs$off), ncol = 1, dimnames = list(NULL, "")),
       dP = function(th, Xs) list(matrix(exp(drop(Xs$X %*% th[keep]) + Xs$off), ncol = 1)),
       idx = function(th, Xs, Ds) list(drop(Ds$X %*% th[keep])))
}
# cnt_fit() on the columns scaled to unit norm, the result unscaled exactly:
# th = th_s / s, Hi = Hi_s / (s s'), S = S_s s, H = H_s (s s'), s the
# columns' norms (1 for lnalpha); well conditioned whatever the columns'
# scales (T06's 1e8 x1)
tm_cnt_fit <- function(X, y, off, w, model) {
  sc <- sqrt(colSums(X^2)); Xs <- sweep(X, 2, sc, "/")
  f <- cnt_fit(Xs, y, off, w, model)
  s <- c(sc, if (model == "nb2") 1)
  f$th <- f$th / s; f$Hi <- f$Hi / outer(s, s); f$S <- sweep(f$S, 2, s, "*"); f$H <- f$H * outer(s, s)
  f
}

# ------------------------------------------------- zero-inflated models
# ZIP and ZINB by validation/zi_r_lib.R (zi_spec(), zi_fit(), zi_vcov()),
# which the pipeline script sources. Terms in the count equation only
# (decision 5); the inflation equation's main effects (specZ) as in 1.0.0.
# One state holds both designs' variables (tm_state_multi()). The model for
# the margins: E(y) = (1 - F(zeta)) exp(eta + off), F the logistic cdf; each
# row's own offset, the exposure averaged at the means (COUNT_SPEC CD10 and
# Z1, as 1.0.0's zi_margins); two indices, eta (count) and zeta (inflation),
# so a variable in both equations has both derivatives (Section 3.2).
# Parameter names as Stata's: <depvar>:<column>, inflate:<column>,
# /:lnalpha.
tm_state_multi <- function(specs, d) {
  st <- list(n = nrow(d), cov = list(), fac = list())
  for (sp in specs) { s1 <- tm_state(sp, d); st$cov[names(s1$cov)] <- s1$cov; st$fac[names(s1$fac)] <- s1$fac }
  st
}
tm_zi_fit <- function(X, Z, y, off, w, model) {
  sx <- sqrt(colSums(X^2)); sz <- sqrt(colSums(Z^2))
  sp <- zi_spec(y, sweep(X, 2, sx, "/"), sweep(Z, 2, sz, "/"), off, w, model, "logit")
  f <- zi_fit(sp)
  stopifnot(f$status == "converged")
  s <- c(sx, sz, if (model == "zinb") 1)
  f$theta <- f$theta / s; f$Hi <- f$Hi / outer(s, s); f$S <- sweep(f$S, 2, s, "*")
  f
}
tm_zi_model <- function(spec, keep, specZ, keepZ, w, off, eff_bases) {
  ebar <- sum(w * exp(off)) / sum(w)
  offs <- function(n) if (n == 1) log(ebar) else off
  kx <- length(keep); kz <- length(keepZ)
  bx <- function(th) th[seq_len(kx)]; gz <- function(th) th[kx + seq_len(kz)]
  list(spec = spec, keep = keep, w = w, eff_bases = eff_bases, eff_facs = union(names(spec$facs), names(specZ$facs)),
       facs_levels = c(spec$facs, specZ$facs[setdiff(names(specZ$facs), names(spec$facs))]),
       has_cols = function(v) length(tm_var_cols_base(spec, v, keep)) + length(tm_var_cols_base(specZ, v, keepZ)) > 0,
       designs = function(st) list(X = tm_X(spec, st, keep), Z = tm_X(specZ, st, keepZ), off = offs(st$n)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep), Z = tm_D(specZ, st, v, keepZ)),
       P = function(th, Xs) {
         mu <- exp(drop(Xs$X %*% bx(th)) + Xs$off); p <- plogis(drop(Xs$Z %*% gz(th)))
         matrix((1 - p) * mu, ncol = 1, dimnames = list(NULL, ""))
       },
       dP = function(th, Xs) {
         mu <- exp(drop(Xs$X %*% bx(th)) + Xs$off); zt <- drop(Xs$Z %*% gz(th))
         list(matrix((1 - plogis(zt)) * mu, ncol = 1), matrix(-dlogis(zt) * mu, ncol = 1))
       },
       idx = function(th, Xs, Ds) list(drop(Ds$X %*% bx(th)), drop(Ds$Z %*% gz(th))))
}

# ----------------------------------------------- the Tobit family's models
# Censored, truncated and interval normal regression by validation/
# limreg_r_lib.R (lim_rows(), lim_fit(), lim_vcov(), lim_stat()), which the
# pipeline script sources. tm_lim_fit(): lim_fit() on the columns scaled to
# unit norm, unscaled exactly (ln sigma unscaled). The model for the margins:
# the statistics of TOBIT_SPEC Section 1 (xb, pr, e, ystar) at the limits a
# and b, one column (eq) per statistic; one index, mu = x'b; sigma =
# exp(ln sigma) enters through the parameters.
tm_lim_fit <- function(X, rows) {
  sc <- sqrt(colSums(X^2)); Xs <- sweep(X, 2, sc, "/")
  f <- lim_fit(Xs, rows)
  stopifnot(f$converged)
  s <- c(sc, 1)
  f$th <- f$th / s; f$Hinv <- f$Hinv / outer(s, s); f$S <- sweep(f$S, 2, s, "*")
  names(f$th) <- c(colnames(X), "lnsigma")
  f
}
tm_lim_model <- function(spec, keep, w, stats, a, b) {
  k <- length(keep)
  list(spec = spec, keep = keep, w = w,
       designs = function(st) list(X = tm_X(spec, st, keep)),
       ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
       P = function(th, Xs) {
         mu <- drop(Xs$X %*% th[seq_len(k)]); sig <- exp(th[[k + 1]])
         P <- vapply(stats, function(s) lim_stat(s, mu, sig, a, b)$m, numeric(length(mu)))
         if (!is.matrix(P)) P <- matrix(P, nrow = length(mu), dimnames = list(NULL, stats))
         P
       },
       dP = function(th, Xs) {
         mu <- drop(Xs$X %*% th[seq_len(k)]); sig <- exp(th[[k + 1]])
         D <- vapply(stats, function(s) lim_stat(s, mu, sig, a, b)$m_mu, numeric(length(mu)))
         if (!is.matrix(D)) D <- matrix(D, nrow = length(mu))
         list(D)
       },
       idx = function(th, Xs, Ds) list(drop(Ds$X %*% th[seq_len(k)])))
}

# --------------------------------------------------------- linear models
# Least squares by the normal equations on columns scaled to unit norm, and
# the variances of Linear Regression (75b's, moved here for 85b):
#   classical   s^2 (X'X)^-1, s^2 = e'e / (n - k)
#   hc1         n/(n - k) B (sum w_i^2 e_i^2 x_i x_i') B, B = (X'WX)^-1
#   hc3         B (sum e_i^2 / (1 - h_i)^2 x_i x_i') B (unweighted only)
#   cluster     G/(G - 1) (n - 1)/(n - k) B (sum_g s_g s_g') B
# with df n - k, or G - 1 when clustered
tm_ols_fit <- function(X, y, w, case, cl) {
  n <- nrow(X); k <- ncol(X)
  sc <- sqrt(colSums(X^2)); Xs <- sweep(X, 2, sc, "/")
  Bs <- solve(crossprod(Xs * sqrt(w)))
  B <- Bs / outer(sc, sc)
  b <- drop(Bs %*% crossprod(Xs, w * y)) / sc
  e <- y - drop(X %*% b)
  V <- switch(case,
    classical = sum(e^2) / (n - k) * B,
    hc1 = , pw_hc1 = n / (n - k) * B %*% crossprod(X * (w * e)) %*% B,
    hc3 = { h <- rowSums((X %*% B) * X); B %*% crossprod(X * (e / (1 - h))) %*% B },
    cluster = , pw_cluster = { Sg <- rowsum(X * (w * e), cl); G <- nrow(Sg); G / (G - 1) * (n - 1) / (n - k) * B %*% crossprod(Sg) %*% B })
  G <- length(unique(cl))
  df <- if (grepl("cluster", case)) G - 1 else n - k
  dimnames(V) <- list(colnames(X), colnames(X)); names(b) <- colnames(X)
  list(b = b, V = V, df = df, G = G, n = n)
}
# The linear model for the margins: one index, the prediction; th may hold
# further parameters, only the design's columns (keep) are read
tm_lin_model <- function(spec, keep, w) list(
  spec = spec, keep = keep, w = w,
  designs = function(st) list(X = tm_X(spec, st, keep)),
  ders = function(st, v) list(X = tm_D(spec, st, v, keep)),
  P = function(th, Xs) matrix(drop(Xs$X %*% th[keep]), ncol = 1, dimnames = list(NULL, "")),
  dP = function(th, Xs) list(matrix(1, nrow(Xs$X), 1)),
  idx = function(th, Xs, Ds) list(drop(Ds$X %*% th[keep])))

# ------------------------------------------- transformed covariates (85)
# The transformed model of pipeline 85, x1 i.f1 lninc ihsw lnhrs
# c.lninc#c.x1 c.ihsw#c.ihsw c.lnhrs#c.lnhrs, with lninc = ln(income),
# ihsw = asinh(wealth), lnhrs = ln(hours) (tm_tr_tvars); its blocks, as the
# do-file's ttr_margins posts them: ame (x1, f1's levels), ame_income,
# ame_wealth, ame_hours (each base variable per unit of itself, Section 3.2),
# mem (every variable at the means, the generated ones at the transformation
# of the mean, Section 3.4), pm_f1, cme_income_x1 and dif_income_x1,
# mod_income, cme_x1_income and dif_x1_income (income set on its own scale,
# Section 3.6), tp_wealth and tp_hours (sinh and exp of tau, Section 3.8),
# tterm and tvar.
tm_tr_terms <- c("x1", "i.f1", "lninc", "ihsw", "lnhrs", "c.lninc#c.x1", "c.ihsw#c.ihsw", "c.lnhrs#c.lnhrs")
tm_tr_tvars <- list(lninc = list(base = "income", fn = "log"), ihsw = list(base = "wealth", fn = "ihs"), lnhrs = list(base = "hours", fn = "log"))
tm_tr_blocks <- function(m, th, V, spec, st, keep, w, d, df = NULL, eqs = colnames(m$P(th, m$designs(st))),
                         wald_names = NULL, lr_refit = NULL, ll = NULL, pn = function(x) x, tp = TRUE, pm = TRUE) {
  blk <- function(name, items) tm_rows_block(name, tm_block(m, th, V, items), eqs, df = df)
  lv <- spec$facs$f1
  fl <- lapply(lv[-1], function(l) tm_item_dc(m, st, "f1", l, lv[1], paste0(l, ".f1")))
  blk("ame", c(list(tm_item_cov(m, st, "x1", "x1")), fl))
  for (x in c("income", "wealth", "hours")) blk(paste0("ame_", x), list(tm_item_cov(m, st, x, x)))
  sm <- tm_means(spec, st, w)
  blk("mem", c(lapply(c("x1", "income", "wealth", "hours"), function(v) tm_item_cov(m, sm, v, v)),
               lapply(lv[-1], function(l) tm_item_dc(m, sm, "f1", l, lv[1], paste0(l, ".f1")))))
  if (pm) blk("pm_f1", lapply(lv, function(l) tm_item_pm(m, st, "f1", l, paste0(l, ".f1"))))
  difs <- function(items) lapply(seq_along(items)[-1], function(j) tm_item_diff(items[[j]], items[[1]], items[[j]]$term, paste0("at", j, "vs1")))
  dx <- tm_moderator(d$x1, w)
  a <- lapply(1:3, function(j) tm_item_cov(m, tm_set(st, "x1", dx[j]), "income", "income", paste0("at", j)))
  blk("cme_income_x1", a); blk("dif_income_x1", difs(a))
  di <- tm_moderator(d$income, w)
  for (j in 1:3) tm_put("mod_income", "", "income", paste0("at", j), "value", di[j])
  a <- lapply(1:3, function(j) tm_item_cov(m, tm_set(st, "income", di[j]), "x1", "x1", paste0("at", j)))
  blk("cme_x1_income", a); blk("dif_x1_income", difs(a))
  if (tp) {
    tm_rows_tp("tp_wealth", "wealth", th, V, pn("ihsw"), pn("c.ihsw#c.ihsw"), fn = "ihs", df = df)
    tm_rows_tp("tp_hours", "hours", th, V, pn("lnhrs"), pn("c.lnhrs#c.lnhrs"), fn = "log", df = df)
  }
  pnw <- if (is.null(wald_names)) function(cols) cols else wald_names
  test <- function(cols) {
    if (!is.null(lr_refit)) { llr <- lr_refit(cols); q <- length(pnw(cols)); lr <- 2 * (ll - llr); c(stat = lr, df = q, p = pchisq(lr, q, lower.tail = FALSE)) }
    else tm_wald(th, V, pnw(cols), df_r = df)
  }
  for (t in tm_tr_terms) tm_rows_test("tterm", t, test(tm_term_cols(spec, t, keep)))
  vt <- list(x1 = c("x1", "c.lninc#c.x1"), f1 = "i.f1", income = c("lninc", "c.lninc#c.x1"), wealth = c("ihsw", "c.ihsw#c.ihsw"),
             hours = c("lnhrs", "c.lnhrs#c.lnhrs"))
  for (v in names(vt)) tm_rows_test("tvar", v, test(unlist(lapply(vt[[v]], function(t) tm_term_cols(spec, t, keep)))))
}
