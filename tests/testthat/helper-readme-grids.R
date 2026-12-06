# helper-readme-grids.R
#
# The README's "plots' grids" blocks (DIAGNOSTICS_SPEC.md, Section 11.6;
# phase V4): their marginsGrid and effectGrid in one shape, and the
# comparison with the module's plot data (R/plot_grid.R) under the decision
# rule. A block's grid is a matrix (one row per grid point), a list of
# matrices (one per grid point, a row per category) or a list of lists of
# data frames (one per grid point, a data frame per statistic).

# The values of a grid as a data frame k, scale (position), est, se,
# lower, upper
rg_long <- function(g) {
  pick <- function(x, nm) {
    x <- as.data.frame(x)
    col <- intersect(nm, names(x))[1]
    as.numeric(x[[col]])
  }
  one <- function(x, k) {
    # one grid point per row (k a vector), or one category per row
    r <- data.frame(k = k, scale = if (length(k) > 1) 1L else seq_len(nrow(as.data.frame(x))), est = pick(x, c("estimate", "est")),
                    se = pick(x, "se"),
                    lower = pick(x, "lower"), upper = pick(x, "upper"))
    # a row per category named by its label (Multinomial's blocks)
    if (is.matrix(x) && !is.null(rownames(x)) && length(k) == 1) r$scale_name <- rownames(x)
    r
  }
  if (is.matrix(g) || is.data.frame(g)) return(one(g, seq_len(nrow(g))))
  do.call(rbind, lapply(seq_along(g), function(k) {
    x <- g[[k]]
    if (is.list(x) && !is.data.frame(x)) {
      r <- do.call(rbind, lapply(seq_along(x), function(s) transform(one(x[[s]], k), scale = s)))
      r$scale_name <- names(x)
      r
    } else one(x, k)
  }))
}

# Compare a block's grid with the module's rows (plot_margins_data() or
# plot_effect_data()); `scales` maps the block's statistics (by name) or
# categories (by position, or by_name FALSE) to the module's scales
rg_expect <- function(rows, grid, label, scales = NULL, by_name = TRUE) {
  b <- rg_long(grid)
  if (by_name && !is.null(b$scale_name)) {
    b$scale <- match(b$scale_name, scales)
    b <- b[!is.na(b$scale), ]
  }
  sc <- unique(rows$scale)
  rows$k <- match(rows$x, unique(rows$x))
  rows$s <- match(rows$scale, sc)
  key_m <- paste(rows$k, rows$s)
  key_b <- paste(b$k, b$scale)
  testthat::expect_setequal(key_b, key_m)
  i <- match(key_b, key_m)
  for (q in c("est", "se", "lower", "upper")) {
    col <- if (q == "est") "estimate" else q
    expect_parity(stats::setNames(rows[[col]][i], key_b), stats::setNames(b[[q]], key_b), paste(label, q))
  }
}

# 1.2.0 (V5a): the README's elasticity blocks. `el` the block's data frame
# (at, variable, kind, scale, est, se); every value the module shows (the
# rows el_compute() computes, averaged and at the means) is reproduced under
# the decision rule; `scales` maps the block's scale labels to the module's
# scale names (NULL: the same names)
re_elas_expect <- function(pc, el, label, scales = NULL) {
  for (at in c("average", "means")) {
    m <- el_compute(pc, at = at, df = pc$df)$table
    m <- m[m$ok, ]
    r <- el[el$at == at, ]
    rs <- if (is.null(scales)) r$scale else unname(scales[r$scale])
    km <- paste(m$variable, m$kind, m$scale)
    kr <- paste(r$variable, r$kind, rs)
    testthat::expect_true(nrow(m) > 0, label = paste(label, at, "has values"))
    testthat::expect_true(all(km %in% kr), label = paste(label, at, "every value reproduced"))
    i <- match(km, kr)
    expect_parity(stats::setNames(m$estimate, km), stats::setNames(r$est[i], km), paste(label, at, "elasticity"))
    expect_parity(stats::setNames(m$se, km), stats::setNames(r$se[i], km), paste(label, at, "elasticity SE"))
  }
}
