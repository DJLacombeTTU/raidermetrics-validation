# plot_render.R
#
# 1.2.0's plots (DIAGNOSTICS_SPEC.md, Sections 5.2 to 5.8; phase V4): the
# plot states, which the jamovi layer (V5) stores in image$state from
# .run(), only when absent, and the base-graphics render functions, which
# read only image$state (CLAUDE.md, "R code"). The images are sized in
# .init() with plot_image_size(). Base graphics and grDevices only; the
# colors from jmvcore's theme (Section 5.8): theme$color[1] the axes, text
# and reference lines, theme$color[2] and theme$fill[2] a single curve and
# its band, jmvcore::colorPalette() several curves, told apart by line
# style as well; under theme$bw black with line styles only. A missing or
# incomplete theme falls back to jmvcore's defaults. The background stays
# transparent (Section 5.8; V4's dark-mode check, Section 16.3).
#
# States: list(kind, ...) with kind "margins", "effect", "counts", "qq" or
# "roc"; every value a render function draws is in it, with the display
# flags (band, rug, panels) that V5 sets from the options, and every label
# (the axes, the legend, the ROC caption), which V5 writes with .() (hard
# rule 6). The owner's labels (2026-11-22; Section 8): the effect plot's
# y-axis names the focal variable and the scale ("Effect of x2 on
# Pr(ybin = 1)"); the counts plot's axes "Count" and "Share of rows", with a
# legend for the observed bars and the predicted line; the margins plot's
# y-axis, on each panel of Ordered and Multinomial, the probability.

# ------------------------------------------------------------------ states

# The margins plot's state (Section 5.2): the rows of plot_margins_data()
# for the statistic or categories shown, the axis variable's observed
# values for the rug, the labels and the display flags. NULL with the
# reason in `notes` when the plot is not drawn.
plot_margins_state <- function(pc, x, at = "average", lines = NULL, lineValues = numeric(0), range = "data", min = NULL,
                               max = NULL, scales = NULL, band = TRUE, rug = FALSE, panels = FALSE, xlab = x, ylab = "",
                               lineLabel = lines) {
  d <- plot_margins_data(pc, x, at, lines, lineValues, range, min, max)
  if (is.null(d$rows)) return(list(state = NULL, notes = d$notes))
  rows <- d$rows
  if (!is.null(scales)) rows <- rows[rows$scale %in% scales, , drop = FALSE]
  list(state = list(kind = "margins", rows = rows, scales = unique(rows$scale), lines = d$lines, lineLabel = lineLabel,
                    xlab = xlab, ylab = ylab, rug_x = pc$ctx$xcov[[x]], band = band, rug = rug, panels = panels),
       notes = d$notes)
}

# The effect plot's state (Section 5.3)
plot_effect_state <- function(pc, focal, moderator, range = "data", min = NULL, max = NULL, scales = NULL, band = TRUE,
                              xlab = moderator, ylab = "") {
  d <- plot_effect_data(pc, focal, moderator, range, min, max)
  if (is.null(d$rows)) return(list(state = NULL, notes = d$notes))
  rows <- d$rows
  if (!is.null(scales)) rows <- rows[rows$scale %in% scales, , drop = FALSE]
  list(state = list(kind = "effect", rows = rows, scales = unique(rows$scale), moderator_factor = d$moderator_factor,
                    xlab = xlab, ylab = ylab, band = band),
       notes = c(d$notes, list(rm_note("effect_band_pointwise", moderator = moderator))))
}

# The counts plot's state (Section 5.4; V0-C): the fit's Observed and
# Predicted Frequencies table, read only, so the plot draws exactly that
# table; NULL when there is none (a non-integer Poisson outcome). The axis
# labels and the legend's two entries (the observed bars, the predicted
# line) are V5's words, written with .() (hard rule 6)
plot_counts_state <- function(fit, xlab = "", ylab = "", legend = NULL) {
  if (is.null(fit$freq)) return(NULL)
  list(kind = "counts", table = fit$freq$table, K = fit$freq$K, xlab = xlab, ylab = ylab, legend = legend)
}

# The Q-Q plot's state (Section 5.5): V2's points; NULL where they are
# blank (weights, an exact fit)
plot_qq_state <- function(dd) {
  q <- ols_diag_qq(dd)
  if (length(q$x) == 0) return(NULL)
  list(kind = "qq", x = q$x, y = q$y)
}

# The ROC curve's state (Section 5.6): V3's points and area; NULL under
# weights
plot_roc_state <- function(dd) {
  r <- binreg_diag_roc(dd)
  if (is.na(r$area)) return(NULL)
  list(kind = "roc", sens = r$points$sens, fpr = r$points$fpr, area = r$area, caption = NULL)
}

# The image's size for .init() (Section 5.8): 500 x 400, or taller for one
# panel per category (n panels, at least 220 pixels each); taller again by
# the legend's strip below the plot when the legend has k > 1 entries (and
# a title row), so a legend never covers the data (V6 Part 0, the owner's
# decision 2 (b), 2026-11-23)
plot_image_size <- function(panels = 1L, legend = 0L, title = FALSE, chars = 0L) {
  c(width = 500L, height = as.integer(max(400L, 220L * panels) + plot_legend_px(legend, title, chars)))
}

# The legend's strip: three entries a row, two when the longest label has
# more than 14 characters, one above 30; its height in pixels at 72 ppi
# (jmvcore's device scales pixels and resolution together, so the strip's
# height in inches is the same at any ppi)
plot_legend_ncol <- function(k, chars = 0L) min(as.integer(k), if (chars <= 14) 3L else if (chars <= 30) 2L else 1L)
plot_legend_rows <- function(k, chars = 0L) if (k <= 1) 0L else as.integer(ceiling(k / plot_legend_ncol(k, chars)))
plot_legend_px <- function(k, title = FALSE, chars = 0L) {
  r <- plot_legend_rows(k, chars)
  if (r == 0L) 0L else as.integer(14L + 18L * (r + isTRUE(title)))
}

# ----------------------------------------------------------------- theming

# The colors of a render: the foreground, a single curve's color and band,
# and k curves' colors and line styles (Section 5.8)
plot_colors <- function(theme, k = 1L) {
  fg <- "#333333"
  col1 <- "#79A6EA"
  fill1 <- "#79A6EA"
  palette <- "jmv"
  bw <- FALSE
  if (is.list(theme)) {
    if (length(theme$color) >= 1 && is.character(theme$color[1]) && !is.na(theme$color[1])) fg <- theme$color[1]
    if (length(theme$color) >= 2 && is.character(theme$color[2]) && !is.na(theme$color[2])) col1 <- theme$color[2]
    if (length(theme$fill) >= 2 && is.character(theme$fill[2]) && !is.na(theme$fill[2])) fill1 <- theme$fill[2]
    if (is.character(theme$palette) && length(theme$palette) == 1 && !is.na(theme$palette)) palette <- theme$palette
    bw <- isTRUE(theme$bw)
  }
  cols <- if (k <= 1) col1 else tryCatch(jmvcore::colorPalette(k, palette, "color"), error = function(e) NULL)
  if (is.null(cols) || length(cols) < k) cols <- rep_len(c(col1, "#A8A8A8", "#E8B453", "#4CA552", "#D25050"), k)
  if (bw) {
    cols <- rep("#000000", k)
    col1 <- "#000000"
    fill1 <- "#000000"
    fg <- "#000000"
  }
  list(fg = fg, cols = cols, lty = rep_len(c(1, 2, 3, 4, 5), k), band = grDevices::adjustcolor(if (k <= 1) fill1 else "grey50",
                                                                                                  alpha.f = 0.25),
       bands = grDevices::adjustcolor(cols, alpha.f = 0.18), bw = bw)
}

# An empty plotting region with the theme's axes
plot_frame <- function(xlim, ylim, xlab, ylab, pal, main = NULL, xaxt = "s") {
  graphics::plot(NA, xlim = xlim, ylim = ylim, xlab = xlab, ylab = ylab, main = main, bty = "l", las = 1, xaxt = xaxt,
                 col.axis = pal$fg, col.lab = pal$fg, col.main = pal$fg, fg = pal$fg)
}

# A label from the state, or none
plot_label <- function(v) if (is.character(v) && length(v) == 1) v else ""

# The i-th scale's label: the state's scale_labels (a category's label, a
# statistic's name, written by V5), or the scale's code
plot_scale_label <- function(st, i) if (length(st$scale_labels) >= i) st$scale_labels[[i]] else st$scales[[i]]

# The device's layout (V6 Part 0): S panels stacked, then the legend's strip
# below them (k entries, the longest of `chars` characters), each in a cell
# of its own, so the legend never covers the data. The cells' heights are in
# inches: the strip's from plot_legend_px(), the panels sharing the rest
# equally. par(mfrow) and layout() shrink text to 0.66 from three rows
# (checked in V6); cex is set back to 1. Returns the strip's and each
# panel's height in inches. The caller saves and restores par().
plot_layout <- function(S, k, title = FALSE, chars = 0L) {
  strip <- plot_legend_px(k, title, chars) / 72
  n <- S + (strip > 0)
  din <- graphics::par("din")[2]
  p <- max((din - strip) / S, 0.1)
  if (n > 1) {
    heights <- c(rep(p, S), if (strip > 0) strip)
    graphics::layout(matrix(seq_len(n), ncol = 1), heights = heights)
  }
  graphics::par(cex = 1)
  invisible(list(strip = strip, panel = p))
}

# A single plot's margins (V6, the owner's decision on A.1): R's default
# 4.1 lines above the plotting region trimmed to `top` (1.2, or room for the
# ROC curve's caption), the others R's defaults
plot_single_mar <- function(top = 1.2) graphics::par(mar = c(5.1, 4.1, top, 2.1))

# The legend in its strip: its entries in rows as plot_legend_rows() counts
# them, the text shrunk (not below 0.7) only when the rows are wider than the
# image
plot_legend_strip <- function(labels, pal, title = NULL, ...) {
  graphics::par(mar = c(0, 1, 0, 1))
  graphics::plot.new()
  graphics::plot.window(c(0, 1), c(0, 1))
  ncol <- ceiling(length(labels) / plot_legend_rows(length(labels), max(nchar(labels))))
  args <- list(x = "top", legend = labels, ncol = ncol, bty = "n", text.col = pal$fg, title = title, title.col = pal$fg,
               xpd = NA, ...)
  w <- do.call(graphics::legend, c(args, list(cex = 1, plot = FALSE)))$rect$w
  do.call(graphics::legend, c(args, list(cex = if (w > 1) max(0.7, 1 / w) else 1)))
  invisible()
}

# One panel of several (V6 Part 0): text at cex 1, tight margins, the
# panel's title above it in plain type; both axes' titles on every panel
# (the vertical one by Section 8, the owner's decision at V4), the vertical
# one shrunk only when it is longer than the panel is high
plot_panel_frame <- function(xlim, ylim, xlab, ylab, pal, main, xaxt = "s") {
  graphics::par(mar = c(3.2, 3.8, 1.5, 0.8), mgp = c(2.1, 0.6, 0), tcl = -0.35, cex = 1)
  plot_frame(xlim, ylim, xlab, "", pal, xaxt = xaxt)
  graphics::title(main = main, line = 0.4, cex.main = 1, font.main = 1, col.main = pal$fg)
  ylab <- plot_label(ylab)
  w <- graphics::strwidth(ylab, units = "inches")
  graphics::title(ylab = ylab, line = 2.7, col.lab = pal$fg, cex.lab = if (w > graphics::par("pin")[2]) graphics::par("pin")[2] / w else 1)
}

plot_range <- function(v) {
  v <- v[is.finite(v)]
  if (!length(v)) return(c(0, 1))
  r <- range(v)
  if (r[1] == r[2]) r + c(-0.5, 0.5) else r
}

# ---------------------------------------------------------------- renders

# The margins plot (Section 5.2): one curve per line, or per category in
# one panel or one panel per category on a shared vertical scale; the
# pointwise band; the rug
plot_render_margins <- function(image, theme = NULL, ggtheme = NULL, ...) {
  st <- image$state
  if (is.null(st) || !identical(st$kind, "margins")) return(FALSE)
  rows <- st$rows
  groups <- if (length(st$scales) > 1) st$scales else st$lines
  key <- if (length(st$scales) > 1) rows$scale else rows$line
  pal <- plot_colors(theme, length(groups))
  ylim <- plot_range(if (isTRUE(st$band)) c(rows$lower, rows$upper) else rows$estimate)
  xlim <- range(rows$x)
  draw <- function(sub, i) {
    ok <- sub$ok
    if (isTRUE(st$band) && any(ok)) {
      graphics::polygon(c(sub$x[ok], rev(sub$x[ok])), c(sub$lower[ok], rev(sub$upper[ok])),
                        col = if (length(groups) > 1) pal$bands[i] else pal$band, border = NA)
    }
    graphics::lines(sub$x, ifelse(ok, sub$estimate, NA), col = pal$cols[i], lty = pal$lty[i], lwd = 2)
  }
  panels <- isTRUE(st$panels) && length(st$scales) > 1
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  if (panels) {
    S <- length(st$scales)
    plot_layout(S, 0L)
    for (i in seq_len(S)) {
      plot_panel_frame(xlim, ylim, st$xlab, st$ylab, pal, main = plot_scale_label(st, i))
      draw(rows[rows$scale == st$scales[i], ], i)
      if (isTRUE(st$rug)) graphics::rug(st$rug_x, col = pal$fg)
    }
    return(TRUE)
  }
  k <- if (length(groups) > 1) length(groups) else 0L
  title <- if (length(st$scales) > 1) NULL else st$lineLabel
  labels <- if (length(st$scales) > 1) vapply(seq_along(groups), function(i) plot_scale_label(st, i), "") else as.character(groups)
  plot_layout(1L, k, title = is.character(title) && length(title) == 1, chars = max(nchar(labels), 0L))
  plot_single_mar()
  plot_frame(xlim, ylim, st$xlab, st$ylab, pal)
  for (i in seq_along(groups)) draw(rows[key == groups[i], ], i)
  if (isTRUE(st$rug)) graphics::rug(st$rug_x, col = pal$fg)
  if (k > 1) plot_legend_strip(labels, pal, title = title, col = pal$cols, lty = pal$lty, lwd = 2)
  TRUE
}

# The effect plot (Section 5.3): a curve per focal level with its band
# across a covariate moderator, or a point and interval per level of a
# factor moderator; the line at 0; one panel per category
plot_render_effect <- function(image, theme = NULL, ggtheme = NULL, ...) {
  st <- image$state
  if (is.null(st) || !identical(st$kind, "effect")) return(FALSE)
  rows <- st$rows
  lines <- unique(rows$line)
  pal <- plot_colors(theme, length(lines))
  ylim <- plot_range(c(0, if (isTRUE(st$band)) c(rows$lower, rows$upper) else rows$estimate))
  S <- length(st$scales)
  k <- if (length(lines) > 1) length(lines) else 0L
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  plot_layout(S, k, chars = max(nchar(as.character(lines)), 0L))
  if (S == 1) plot_single_mar()
  frame <- function(xlim, s, xaxt = "s") {
    if (S > 1) plot_panel_frame(xlim, ylim, st$xlab, st$ylab, pal, main = plot_scale_label(st, s), xaxt = xaxt)
    else plot_frame(xlim, ylim, st$xlab, st$ylab, pal, xaxt = xaxt)
  }
  for (s in seq_len(S)) {
    rs <- rows[rows$scale == st$scales[s], ]
    if (isTRUE(st$moderator_factor)) {
      lev <- unique(rs$x)
      at <- seq_along(lev)
      frame(c(0.5, length(lev) + 0.5), s, xaxt = "n")
      graphics::axis(1, at = at, labels = lev, col.axis = pal$fg, col = pal$fg)
      off <- if (length(lines) > 1) seq(-0.15, 0.15, length.out = length(lines)) else 0
      for (i in seq_along(lines)) {
        r <- rs[rs$line == lines[i], ]
        xx <- at[match(r$x, lev)] + off[i]
        graphics::segments(xx, r$lower, xx, r$upper, col = pal$cols[i], lty = pal$lty[i])
        graphics::points(xx, r$estimate, pch = 19, col = pal$cols[i])
      }
    } else {
      frame(range(rs$x), s)
      for (i in seq_along(lines)) {
        r <- rs[rs$line == lines[i], ]
        ok <- r$ok
        if (isTRUE(st$band) && any(ok)) {
          graphics::polygon(c(r$x[ok], rev(r$x[ok])), c(r$lower[ok], rev(r$upper[ok])),
                            col = if (length(lines) > 1) pal$bands[i] else pal$band, border = NA)
        }
        graphics::lines(r$x, ifelse(ok, r$estimate, NA), col = pal$cols[i], lty = pal$lty[i], lwd = 2)
      }
    }
    graphics::abline(h = 0, col = pal$fg, lty = 2)
  }
  if (k > 1) plot_legend_strip(as.character(lines), pal, col = pal$cols, lty = pal$lty, lwd = 2)
  TRUE
}

# Observed against predicted counts (Section 5.4): the observed shares as
# bars, the predicted shares as a line with points, the frequency table's
# bins
plot_render_counts <- function(image, theme = NULL, ggtheme = NULL, ...) {
  st <- image$state
  if (is.null(st) || !identical(st$kind, "counts")) return(FALSE)
  tb <- st$table
  pal <- plot_colors(theme, 2)
  legend <- is.character(st$legend) && length(st$legend) == 2
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  plot_layout(1L, if (legend) 2L else 0L, chars = if (legend) max(nchar(st$legend)) else 0L)
  plot_single_mar()
  ylim <- c(0, max(c(tb$observed, tb$predicted), na.rm = TRUE) * 1.08)
  mids <- graphics::barplot(tb$observed, names.arg = tb$count, ylim = ylim, col = pal$bands[1], border = pal$cols[1],
                            las = 1, col.axis = pal$fg, col.lab = pal$fg, xlab = plot_label(st$xlab), ylab = plot_label(st$ylab),
                            axes = TRUE)
  graphics::lines(mids, tb$predicted, col = pal$cols[2], lty = pal$lty[2], lwd = 2)
  graphics::points(mids, tb$predicted, pch = 19, col = pal$cols[2])
  graphics::box(bty = "l", col = pal$fg)
  if (legend) {
    plot_legend_strip(st$legend, pal, fill = c(pal$bands[1], NA), border = c(pal$cols[1], NA),
                      col = c(NA, pal$cols[2]), lty = c(NA, pal$lty[2]), lwd = c(NA, 2), pch = c(NA, 19))
  }
  TRUE
}

# The normal Q-Q plot (Section 5.5): the ordered residuals against the
# normal quantiles in the residuals' units, the line y = x
plot_render_qq <- function(image, theme = NULL, ggtheme = NULL, ...) {
  st <- image$state
  if (is.null(st) || !identical(st$kind, "qq")) return(FALSE)
  pal <- plot_colors(theme, 1)
  r <- plot_range(c(st$x, st$y))
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  plot_single_mar()
  plot_frame(r, r, plot_label(st$xlab), plot_label(st$ylab), pal)
  graphics::abline(0, 1, col = pal$fg, lty = 2)
  graphics::points(st$x, st$y, pch = 19, cex = 0.5, col = grDevices::adjustcolor(pal$cols[1], alpha.f = 0.6))
  TRUE
}

# The ROC curve (Section 5.6): sensitivity against 1 - specificity from
# (0, 0) to (1, 1), the points joined as lroc joins them, the 45-degree
# line, and the caption V5 writes (the area, translated) from the state
plot_render_roc <- function(image, theme = NULL, ggtheme = NULL, ...) {
  st <- image$state
  if (is.null(st) || !identical(st$kind, "roc")) return(FALSE)
  pal <- plot_colors(theme, 1)
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  plot_single_mar(1.8)
  plot_frame(c(0, 1), c(0, 1), plot_label(st$xlab), plot_label(st$ylab), pal)
  graphics::abline(0, 1, col = pal$fg, lty = 2)
  graphics::lines(c(0, st$fpr, 1), c(0, st$sens, 1), col = pal$cols[1], lwd = 2)
  if (is.character(st$caption) && length(st$caption) == 1) graphics::mtext(st$caption, side = 3, adj = 1, col = pal$fg, cex = 0.9)
  TRUE
}
