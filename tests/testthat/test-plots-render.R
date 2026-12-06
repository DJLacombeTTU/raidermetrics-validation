# test-plots-render.R
#
# The render functions of 1.2.0's plots (DIAGNOSTICS_SPEC.md, Section 5.8;
# R/plot_render.R): each draws its plot from a stored state into a
# temporary PNG device, without an error or a warning, under the default
# theme, the black-and-white theme, no theme at all, and a theme from
# jmvcore's getGlobalTheme() with each palette; it returns TRUE with a state
# and FALSE without one or with another plot's. Also the image sizes, the
# colors a theme gives, and the plot-state rule: a state holds every value
# drawn, so a render reads nothing else.

# A stand-in for jmvcore's Image: only its state is read
rd_image <- function(state) list(state = state)

# Render into a temporary PNG; returns the render function's value, failing
# on any warning
rd_draw <- function(fun, state, theme) {
  f <- tempfile(fileext = ".png")
  grDevices::png(f, width = 500, height = 400, bg = "transparent")
  on.exit({ grDevices::dev.off(); unlink(f) }, add = TRUE)
  expect_no_warning(v <- fun(rd_image(state), theme = theme, ggtheme = NULL))
  v
}

# One state of each kind, from the bundled data
rd_states <- function() {
  rd <- function(f) {
    d <- haven::read_dta(validation_path("data", paste0("sim_", f, ".dta")))
    labs <- sort(attr(d$f1, "labels"))
    d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
    as.data.frame(haven::zap_labels(d))
  }
  c2 <- c("x1", "x2")
  b <- rd("binary")
  fb <- binreg_fit(b, "ybin", c2, "f1", eventLevel = "1")
  pb <- binreg_plot_context(fb, b, "ybin", c2, "f1", eventLevel = "1")
  od <- rd("ordinal")
  fo <- ordreg_fit(od, "y_ord", c2, "f1")
  po <- ordreg_plot_context(fo, od, "y_ord", c2, "f1")
  cn <- rd("count")
  fc <- countreg_fit(cn, "late_payments", c2, "f1", exposure = "months_observed")
  d <- read_sim_pw()
  fl <- ols_fit(d, "y", c2, "f1", seType = "classical")
  dl <- ols_diag_design(fl, d, "y", c2, "f1", seType = "classical")
  db <- binreg_diag_design(fb, b, "ybin", c2, "f1", eventLevel = "1")
  list(
    margins = plot_margins_state(pb, "x1", ylab = "Pr", rug = TRUE)$state,
    margins_lines = plot_margins_state(pb, "x1", lines = "f1", rug = TRUE)$state,
    margins_cats = plot_margins_state(po, "x1")$state,
    margins_panels = plot_margins_state(po, "x1", panels = TRUE, band = TRUE)$state,
    margins_means = plot_margins_state(pb, "x1", at = "means", band = FALSE)$state,
    effect = plot_effect_state(pb, "x1", "x2")$state,
    effect_factor_mod = plot_effect_state(pb, "x2", "f1")$state,
    effect_factor_focal = plot_effect_state(pb, "f1", "x2")$state,
    effect_cats = plot_effect_state(po, "x1", "x2")$state,
    counts = plot_counts_state(fc),
    counts_labeled = plot_counts_state(fc, "Count", "Share of rows", c("Observed", "Predicted")),
    qq = plot_qq_state(dl),
    roc = c(plot_roc_state(db)[setdiff(names(plot_roc_state(db)), "caption")], list(caption = "Area 0.8"))
  )
}
# The ordered model's plot context, as rd_states() builds it
rd_states_ordered_context <- function() {
  d <- haven::read_dta(validation_path("data", "sim_ordinal.dta"))
  labs <- sort(attr(d$f1, "labels"))
  d$f1 <- factor(names(labs)[match(as.numeric(d$f1), labs)], levels = names(labs))
  od <- as.data.frame(haven::zap_labels(d))
  fo <- ordreg_fit(od, "y_ord", c("x1", "x2"), "f1")
  ordreg_plot_context(fo, od, "y_ord", c("x1", "x2"), "f1")
}
rd_fun <- function(kind) switch(kind, margins = plot_render_margins, effect = plot_render_effect, counts = plot_render_counts,
                                qq = plot_render_qq, roc = plot_render_roc)

test_that("every render function draws every plot kind from its state, under every theme, with no warning", {
  states <- rd_states()
  themes <- list(default = NULL, empty = list(), bw = list(color = c("#333333", "#333333"), fill = c("#FFFFFF", "#FFFFFF"),
                                                          palette = "jmv", bw = TRUE))
  # jmvcore's own themes (getGlobalTheme() is internal; it loads ggplot2,
  # whose deprecation warning about jmvcore's element_line() is not ours)
  for (nm in c("default", "minimal", "iheartspss", "hadley")) for (pal in c("jmv", "hadley", "spss", "Set1", "Blues")) {
    th <- tryCatch(suppressWarnings(jmvcore:::getGlobalTheme(nm, pal)$theme), error = function(e) NULL)
    if (!is.null(th)) themes[[paste(nm, pal)]] <- th
  }
  expect_true(length(themes) >= 8)
  for (nm in names(states)) {
    st <- states[[nm]]
    expect_false(is.null(st), label = paste(nm, "has a state"))
    for (th in names(themes)) {
      expect_true(rd_draw(rd_fun(st$kind), st, themes[[th]]), label = paste(nm, "under", th))
    }
  }
})

test_that("a render function returns FALSE without a state, or with another plot's", {
  states <- rd_states()
  for (kind in c("margins", "effect", "counts", "qq", "roc")) {
    expect_false(rd_draw(rd_fun(kind), NULL, NULL), label = paste(kind, "no state"))
    other <- if (kind == "qq") states$roc else states$qq
    expect_false(rd_draw(rd_fun(kind), other, NULL), label = paste(kind, "another plot's state"))
  }
})

test_that("the image sizes, the colors a theme gives, and the state holding every value drawn (Section 5.8)", {
  expect_identical(plot_image_size(), c(width = 500L, height = 400L))
  expect_identical(plot_image_size(1L), c(width = 500L, height = 400L))
  expect_identical(plot_image_size(5L), c(width = 500L, height = 1100L))
  p0 <- plot_colors(NULL, 1)
  expect_identical(p0$fg, "#333333")
  p3 <- plot_colors(list(color = c("#111111", "#222222"), fill = c("#FFFFFF", "#AABBCC"), palette = "jmv"), 3)
  expect_identical(p3$fg, "#111111")
  expect_length(unique(p3$cols), 3)
  expect_identical(p3$lty, c(1, 2, 3))
  pb <- plot_colors(list(color = c("#333333", "#333333"), bw = TRUE), 4)
  expect_true(all(pb$cols == "#000000"))
  expect_length(unique(pb$lty), 4)
  # the state carries the rug's values and the display flags (set when the
  # state is computed; the flags are in the image's clearWith, V7-F1)
  st <- rd_states()$margins
  expect_true(all(c("rows", "rug_x", "band", "rug", "panels", "xlab", "ylab") %in% names(st)))
  expect_true(all(c("line", "x", "scale", "estimate", "se", "lower", "upper", "ok") %in% names(st$rows)))
  # the labels are the state's (V5 writes them with .()): the counts plot's
  # axes and legend, the effect plot's and the panels' y-axes
  cl <- rd_states()$counts_labeled
  expect_identical(c(cl$xlab, cl$ylab), c("Count", "Share of rows"))
  expect_identical(cl$legend, c("Observed", "Predicted"))
  expect_identical(plot_counts_state(NULL), NULL)
  # the effect plot's pointwise-band note
  pb2 <- rd_states()
  expect_identical(pb2$effect$kind, "effect")
})

test_that("panel text at full size, legends below the data, the images sized for them (V6 Part 0)", {
  # the sizes: the legend's strip of three entries a row (two above 14
  # characters, one above 30), 18 pixels a row and a title row, 14 pixels of
  # padding
  expect_identical(plot_image_size(1L, 0L), c(width = 500L, height = 400L))
  expect_identical(plot_image_size(1L, 1L, TRUE), c(width = 500L, height = 400L))
  expect_identical(plot_image_size(1L, 2L, FALSE, 9L), c(width = 500L, height = 432L))
  expect_identical(plot_image_size(1L, 3L, TRUE, 13L), c(width = 500L, height = 450L))
  expect_identical(plot_image_size(1L, 4L, FALSE, 12L), c(width = 500L, height = 450L))
  expect_identical(plot_image_size(1L, 5L, FALSE, 27L), c(width = 500L, height = 468L))
  expect_identical(plot_image_size(1L, 3L, FALSE, 31L), c(width = 500L, height = 468L))
  expect_identical(plot_image_size(5L, 2L, FALSE, 13L), c(width = 500L, height = 1132L))
  expect_identical(plot_legend_rows(50L), 17L)
  # each legend is drawn in a cell below the plot's: the figure region it is
  # drawn in lies wholly below the one before it (the plot or the last
  # panel); and every panel's text is at cex 1 at its .init() size
  st <- rd_states()
  st$margins_cats$scale_labels <- paste("y_ord =", 1:5)
  st$margins_panels$scale_labels <- paste("y_ord =", 1:5)
  st$effect_cats$scale_labels <- paste("y_ord =", 1:5)
  seen <- list()
  real_strip <- plot_legend_strip
  real_panel <- plot_panel_frame
  local_mocked_bindings(
    plot_legend_strip = function(labels, ...) {
      before <- graphics::par("fig")
      real_strip(labels, ...)
      seen$strip[[length(seen$strip) + 1]] <<- list(labels = labels, before = before, after = graphics::par("fig"))
    },
    plot_panel_frame = function(...) {
      real_panel(...)
      seen$cex <<- c(seen$cex, graphics::par("cex"))
    })
  draw_at <- function(state, size) {
    f <- tempfile(fileext = ".png")
    grDevices::png(f, width = size[["width"]], height = size[["height"]], bg = "transparent")
    on.exit({ grDevices::dev.off(); unlink(f) }, add = TRUE)
    expect_no_warning(v <- rd_fun(state$kind)(rd_image(state), theme = NULL))
    expect_true(v)
  }
  cases <- list(
    list(st$margins_lines, plot_image_size(1L, 3L, TRUE, max(nchar(st$margins_lines$lines))), 3L),
    list(st$margins_cats, plot_image_size(1L, 5L, FALSE, 7L), 5L),
    list(st$effect_factor_focal, plot_image_size(1L, 2L, FALSE, 13L), length(unique(st$effect_factor_focal$rows$line))),
    list(st$counts_labeled, plot_image_size(1L, 2L, FALSE, 9L), 2L))
  for (cs in cases) {
    seen$strip <- list()
    draw_at(cs[[1]], cs[[2]])
    expect_length(seen$strip, 1L)
    s <- seen$strip[[1]]
    expect_length(s$labels, cs[[3]])
    expect_true(s$after[4] <= s$before[3] + 1e-9, label = paste(cs[[1]]$kind, "legend below the plot"))
  }
  # the panels: five of 220 pixels, the text at cex 1, no legend
  seen <- list(strip = list(), cex = numeric(0))
  draw_at(st$margins_panels, plot_image_size(5L))
  expect_length(seen$strip, 0L)
  expect_identical(seen$cex, rep(1, 5))
  # the effect plot per category, with a focal factor's lines: the legend's
  # strip below the last panel
  po <- rd_states_ordered_context()
  ef <- plot_effect_state(po, "f1", "x2")$state
  ef$scale_labels <- paste("y_ord =", 1:5)
  seen <- list(strip = list(), cex = numeric(0))
  draw_at(ef, plot_image_size(5L, length(unique(ef$rows$line)), FALSE, max(nchar(unique(ef$rows$line)))))
  expect_identical(seen$cex, rep(1, 5))
  expect_length(seen$strip, 1L)
  expect_true(seen$strip[[1]]$after[4] <= seen$strip[[1]]$before[3] + 1e-9)
  # panels drawn into a smaller image still draw their text at cex 1 (the
  # owner's decision on V6's A.2: a numeric outcome's image is sized for five
  # categories in .init(), and the text is never shrunk)
  seen <- list(strip = list(), cex = numeric(0))
  draw_at(st$margins_panels, plot_image_size(3L))
  expect_identical(seen$cex, rep(1, 5))
  # a single plot: R's 4.1 lines above the plotting region trimmed (A.1)
  f <- tempfile(fileext = ".png")
  grDevices::png(f, width = 500, height = 400)
  plot_single_mar()
  expect_identical(graphics::par("mar"), c(5.1, 4.1, 1.2, 2.1))
  grDevices::dev.off()
  unlink(f)
})
