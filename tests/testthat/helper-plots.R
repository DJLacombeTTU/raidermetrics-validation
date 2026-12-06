# helper-plots.R
#
# Shared by test-plots-grid.R (and test-plots-grid-mnp-1.R and -2.R): pipeline 92's
# cases as module arguments, and the module's plot data in the long form of
# pipeline 92's references (validation/92b_r_plot_grids.R, 92d_r_mnprobit.R;
# DIAGNOSTICS_SPEC.md, Section 11.2): the terms data with every term kind
# (x1 x2 f1 f2 ln(income) asinh(wealth), x1*x2, f1*x2, f1*f2, ln(income)*x1,
# asinh(wealth)^2), each family's cases, and the bundled-data cases.

pl_covs <- c("x1", "x2", "income", "wealth")
pl_factors <- c("f1", "f2")
pl_terms <- list("x1", "x2", "f1", "f2", "income", "wealth", c("x1", "x2"), c("f1", "x2"), c("f1", "f2"),
                 c("income", "x1"), c("wealth", "wealth"))
pl_tr <- list(income = "log", wealth = "ihs")

# A terms data set with labeled factors as factors (labels in value order),
# its rows complete in the variables pipeline 92 keeps (dg_prep())
pl_terms_data <- function(fam, yv, case, extra = character(0)) {
  d <- terms_read_data(fam)
  keep <- unique(c(yv, "x1", "x2", "f1", "f2", "income", "wealth", "cluster_id", extra, if (grepl("pw", case)) "w"))
  d[stats::complete.cases(d[, keep]), , drop = FALSE]
}
pl_se <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
pl_ref_cache <- new.env()
pl_ref <- function() {
  if (is.null(pl_ref_cache$s)) {
    pl_ref_cache$s <- rbind(terms_read_ref("stata_diag_grids.dta"))
    pl_ref_cache$r <- rbind(terms_read_ref("r_diag_grids.rds"), terms_read_ref("r_diag_grids_mnp.rds"))
  }
  pl_ref_cache
}

# The module's blocks for one case in pipeline 92's long form (block, eq,
# term, col, quantity, value). eqs maps the module's scales to the
# references' eq names; f1 the factor's levels in value order; bundled TRUE
# for the bundled-data blocks (mp, mpm, ep on c1 and c2)
pl_blocks <- function(pc, eqs, f1 = NULL, bundled = FALSE, c1 = "x1", c2 = "x2") {
  out <- list()
  put <- function(block, rows, term, col) {
    rows$eq <- eqs[match(rows$scale, pc$scales)]
    out[[length(out) + 1]] <<- rbind(
      data.frame(block = block, eq = rows$eq, term = term, col = col, quantity = "b", value = rows$estimate, stringsAsFactors = FALSE),
      data.frame(block = block, eq = rows$eq, term = term, col = col, quantity = "se", value = rows$se, stringsAsFactors = FALSE))
  }
  g <- function(k) sprintf("g%02d", k)
  S <- length(pc$scales)
  gt <- function(n) rep(g(seq_len(n)), each = S)
  if (bundled) {
    for (v in c(c1, c2)) {
      gr <- plot_grid(pc, v)$values
      out[[length(out) + 1]] <- data.frame(block = "grid", eq = "", term = g(seq_along(gr)), col = v, quantity = "x", value = gr)
    }
    if (!pc$nolev) {
      put("mp", plot_margins_data(pc, c1)$rows, gt(50), "")
      put("mpm", plot_margins_data(pc, c1, "means")$rows, gt(50), "")
    }
    put("ep", plot_effect_data(pc, c1, c2)$rows, gt(50), "")
    return(do.call(rbind, out))
  }
  for (v in c("x1", "x2", "income")) {
    gr <- plot_grid(pc, v)$values
    out[[length(out) + 1]] <- data.frame(block = "grid", eq = "", term = g(seq_along(gr)), col = v, quantity = "x", value = gr)
  }
  lv <- plot_lines(pc, "x2")
  out[[length(out) + 1]] <- data.frame(block = "mod_x2", eq = "", term = "x2", col = paste0("at", seq_along(lv$values)),
                                       quantity = "value", value = unlist(lv$values))
  fcode <- function(l) paste0(match(l, f1), ".f1")
  if (!pc$nolev) {
    put("mp_x1", plot_margins_data(pc, "x1")$rows, gt(50), "")
    put("mpm_x1", plot_margins_data(pc, "x1", "means")$rows, gt(50), "")
    r <- plot_margins_data(pc, "x1", lines = "f1")$rows
    put("mpf_x1", r, sprintf("g%02d", match(r$x, unique(r$x))), fcode(r$line))
    r <- plot_margins_data(pc, "x1", lines = "x2")$rows
    put("mpz_x1", r, sprintf("g%02d", match(r$x, unique(r$x))), paste0("at", match(r$line, unique(r$line))))
    put("mp_inc", plot_margins_data(pc, "income")$rows, gt(50), "")
  }
  put("ep_x1_x2", plot_effect_data(pc, "x1", "x2")$rows, gt(50), "")
  put("ep_x1_inc", plot_effect_data(pc, "x1", "income")$rows, gt(50), "")
  r <- plot_effect_data(pc, "f1", "x2")$rows
  put("ep_f1_x2", r, sprintf("g%02d", match(r$x, unique(r$x))), fcode(r$line))
  r <- plot_effect_data(pc, "x2", "f1")$rows
  put("ep_x2_f1", r, "x2", fcode(r$x))
  do.call(rbind, out)
}

# Compare a case's blocks with both references under the decision rule;
# returns the largest relative difference against Stata's
pl_expect <- function(mod, family, model, case, spec, label) {
  refs <- pl_ref()
  worst <- 0
  for (src in c("s", "r")) {
    x <- refs[[src]]
    r <- x[x$family == family & x$model == model & x$case == case & x$spec == spec & !startsWith(x$block, "x_") & x$block != "cnt", ]
    key <- function(d) paste(d$block, d$eq, d$term, d$col, d$quantity, sep = "|")
    ref <- stats::setNames(r$value, key(r))
    act <- stats::setNames(mod$value, key(mod))
    testthat::expect_true(length(ref) > 0, label = paste(label, src, "has reference rows"))
    testthat::expect_setequal(names(act), names(ref))
    common <- intersect(names(ref), names(act))
    a <- act[common]
    e <- ref[common]
    expect_parity(a, e, paste(label, if (src == "s") "Stata" else "R"))
    if (src == "s") {
      big <- abs(e) >= 1e-6
      worst <- max(c(abs(a - e)[big] / abs(e)[big], abs(a - e)[!big], 0), na.rm = TRUE)
    }
  }
  invisible(worst)
}
