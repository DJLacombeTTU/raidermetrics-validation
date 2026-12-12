# markers.R: annotated screenshots (MANUAL_SPEC.md, Section 3.4, MD-11).
# Sourced by setup.R.
#
# A screenshot is never edited. Its numbered markers are drawn at build time
# as an SVG that embeds the untouched PNG and draws each marker over it, so
# the numbers stay sharp in the web book and in the PDF. The list that goes
# with the markers is generated from the same table, so a number on the image
# and its line in the list cannot drift.
#
# rm_shot(id) does it all for a shot of shots.yaml: it reads the shot's
# entry, the raw PNG (images/raw/<id>.png) and the boxes of its marked
# elements that the screenshot driver read from jamovi (images/raw/<id>.json),
# writes images/<id>.svg, and prints the figure, with its caption and alt
# text, and the list. Call it from a chunk with `results: asis`.

rm_shots_file <- "shots.yaml"

# The markers' positions: a marker names an element's selector, whose box
# comes from the driver's JSON, and an anchor on that box (center, left,
# right, top, bottom, or a corner such as top-left), moved by dx and dy; or
# it gives x and y in the screenshot's pixels directly
rm_marker_positions <- function(markers, boxes) {
  anchor_xy <- function(b, a) {
    x <- switch(sub("^(top|bottom)-?", "", a), left = b$x, right = b$x + b$width, b$x + b$width / 2)
    y <- switch(sub("-?(left|right)$", "", a), top = b$y, bottom = b$y + b$height, b$y + b$height / 2)
    c(x, y)
  }
  t(vapply(markers, function(m) {
    if (!is.null(m$x) && !is.null(m$y)) return(c(m$x, m$y))
    b <- boxes[[m$selector]]
    if (is.null(b)) stop("No box for the selector '", m$selector, "' in the shot's JSON.")
    xy <- anchor_xy(b, if (is.null(m$anchor)) "center" else m$anchor)
    xy + c(if (is.null(m$dx)) 0 else m$dx, if (is.null(m$dy)) 0 else m$dy)
  }, numeric(2)))
}

# The SVG: the PNG embedded, each marker a blue disc with a gold ring and a
# white numeral (the colors of _brand.yml). `xy` is a two-column matrix of
# marker centers; `crop` (x, y, width, height) shows only a region
annotate_png <- function(png, xy, svg, width, height, crop = NULL) {
  b64 <- gsub("\n", "", jsonlite::base64_enc(readBin(png, "raw", file.info(png)$size)))
  vb <- if (is.null(crop)) c(0, 0, width, height) else c(crop$x, crop$y, crop$width, crop$height)
  m <- vapply(seq_len(nrow(xy)), function(i) sprintf(paste0(
    '<g><circle cx="%.1f" cy="%.1f" r="22" fill="#3E6DA9" stroke="#E6AC40" stroke-width="5"/>',
    '<text x="%.1f" y="%.1f" font-family="Noto Sans, Arial, sans-serif" font-size="24" font-weight="bold" ',
    'fill="#FFFFFF" text-anchor="middle" dominant-baseline="central">%d</text></g>'),
    xy[i, 1], xy[i, 2], xy[i, 1], xy[i, 2], i), "")
  writeLines(c(
    sprintf('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="%g" height="%g" viewBox="%s">',
            vb[3], vb[4], paste(vb, collapse = " ")),
    sprintf('<image width="%d" height="%d" xlink:href="data:image/png;base64,%s"/>', width, height, b64),
    m, "</svg>"), svg, useBytes = TRUE)
  invisible(svg)
}

# The list that goes with the markers: a Markdown ordered list in a
# ::: {.markers} div, drawn with the same discs on the web (manual.scss) and
# in the PDF (filters/markers.lua). `labels` are Markdown
marker_list <- function(labels) {
  cat("", "::: {.markers}", sprintf("%d. %s", seq_along(labels), labels), ":::", "", sep = "\n")
}

# A shot of shots.yaml, with its figure and its list. `caption` and `alt`
# replace the shot's own until the retake run corrects them in shots.yaml
# (MANUAL_SPEC.md Section 15, "Caption fixes for the retake run")
# `max_height` (inches) caps the figure's height in the PDF, where a figure
# is drawn at the text width (6.5 in on US Letter) unless that makes it
# taller: its width is then cut in proportion. The web is unchanged. The
# manual passes none; the Quick Start Guide caps every shot, so that its
# pages stay short (R/guide.R, rm_guide_max_height).
rm_shot <- function(id, caption = NULL, alt = NULL, max_height = NULL) {
  if (is.null(max_height) && exists("rm_doc") && rm_doc() == "guide") max_height <- rm_guide_max_height
  shots <- yaml::read_yaml(rm_shots_file)
  if (!identical(as.character(shots$version), rm_edition))
    stop("shots.yaml was taken with raidermetrics ", shots$version, ", not this edition's ", rm_edition,
         ": retake the shots.")
  s <- Filter(function(z) identical(z$id, id), shots$shots)
  if (length(s) != 1) stop("shots.yaml has ", length(s), " shots with the id '", id, "'.")
  s <- s[[1]]
  if (is.null(s$alt) || nchar(s$alt) < 20) stop("The shot '", id, "' has no alt text.")
  png <- file.path("images", "raw", paste0(id, ".png"))
  info <- jsonlite::fromJSON(file.path("images", "raw", paste0(id, ".json")), simplifyVector = FALSE)
  xy <- rm_marker_positions(s$markers, info$boxes)
  # A marker must lie inside the region shown (MANUAL_SPEC.md Section
  # 12.1): a marker outside the crop is fixed in shots.yaml, never by
  # editing the image
  if (!is.null(s$crop)) {
    # R's YAML reader reads a bare y key as TRUE (YAML 1.1), so shots.yaml
    # quotes it; a crop without its four numbers stops the build
    if (!all(vapply(c("x", "y", "width", "height"), function(k) is.numeric(s$crop[[k]]), TRUE)))
      stop("The shot '", id, "' has a crop without x, \"y\", width and height (quote the y key).")
    out <- xy[, 1] < s$crop$x | xy[, 1] > s$crop$x + s$crop$width |
      xy[, 2] < s$crop$y | xy[, 2] > s$crop$y + s$crop$height
    if (any(out)) stop("The shot '", id, "' has marker(s) ", paste(which(out), collapse = ", "),
                       " outside its crop; fix the crop or the marker in shots.yaml.")
  }
  svg <- file.path("images", paste0(id, ".svg"))
  annotate_png(png, xy, svg, info$size$width, info$size$height, s$crop)
  cap <- if (is.null(caption)) s$caption else caption
  alt <- gsub('"', "'", if (is.null(alt)) s$alt else alt)
  # The figure and its list in one div, which the PDF keeps on one page
  # (filters/markers.lua; Section 12.1)
  size <- ""
  if (!is.null(max_height) && rm_format() == "typst") {
    w <- if (is.null(s$crop)) info$size$width else s$crop$width
    h <- if (is.null(s$crop)) info$size$height else s$crop$height
    pct <- min(100, floor(100 * max_height / (6.5 * h / w)))
    if (pct < 100) size <- sprintf(' width="%d%%"', pct)
  }
  cat("", "::: {.rm-shot}", sprintf('![%s](/%s){#fig-%s fig-alt="%s"%s}', cap, svg, id, alt, size), sep = "\n")
  marker_list(vapply(s$markers, function(m) m$label, ""))
  cat(":::", "", sep = "\n")
  invisible(NULL)
}

# A shot on the retake list (MANUAL_SPEC.md Section 15) that does not exist
# yet: a Note in its place, saying what the shot will show, until the retake
# run takes it. The render stops once shots.yaml has the shot, so that the
# chapter then calls rm_shot(id) instead. `what` is Markdown.
rm_shot_pending <- function(id, what) {
  shots <- yaml::read_yaml(rm_shots_file)
  if (any(vapply(shots$shots, function(z) identical(z$id, id), TRUE)))
    stop("The shot '", id, "' is now in shots.yaml: replace rm_shot_pending('", id, "') with rm_shot('", id, "').")
  cat("", "::: {.callout-note}", "## Screenshot to come",
      paste0("A screenshot will appear here after the next screenshot run: ", what), ":::", "", sep = "\n")
  invisible(NULL)
}

# A stand-in for a jamovi screenshot, for the design sample only (the
# screenshot run is phase D2)
placeholder_png <- function(file, width = 1280, height = 800) {
  grDevices::png(file, width = width, height = height)
  op <- graphics::par(mar = c(0, 0, 0, 0))
  graphics::plot.new(); graphics::plot.window(c(0, width), c(height, 0), xaxs = "i", yaxs = "i")
  graphics::rect(0, 0, width, height, col = "#F2F2F2", border = NA)
  graphics::rect(0, 0, width, 46, col = "#DADADA", border = NA)
  graphics::text(20, 23, "Placeholder for a jamovi 2.7.41 screenshot (1280 \u00d7 800)", adj = c(0, .5), cex = 1.3)
  graphics::rect(16, 62, 560, 784, col = "white", border = "#BBBBBB")
  graphics::text(36, 92, "Options panel", adj = c(0, .5), cex = 1.5, font = 2)
  for (k in 0:3) graphics::rect(36, 130 + k * 80, 540, 190 + k * 80, col = "#EEF2F8", border = "#C9D3E3")
  graphics::text(48, 160, "Dependent variable", adj = c(0, .5), cex = 1.2)
  graphics::text(48, 240, "Covariates", adj = c(0, .5), cex = 1.2)
  graphics::text(48, 320, "Factors", adj = c(0, .5), cex = 1.2)
  graphics::text(48, 400, "Standard errors", adj = c(0, .5), cex = 1.2)
  graphics::rect(580, 62, 1264, 784, col = "white", border = "#BBBBBB")
  graphics::text(600, 92, "Results", adj = c(0, .5), cex = 1.5, font = 2)
  graphics::rect(600, 130, 1244, 260, col = "#FAFAFA", border = "#DDDDDD")
  graphics::text(616, 150, "Model Fit", adj = c(0, .5), cex = 1.2, font = 2)
  graphics::rect(600, 290, 1244, 520, col = "#FAFAFA", border = "#DDDDDD")
  graphics::text(616, 310, "Coefficients", adj = c(0, .5), cex = 1.2, font = 2)
  graphics::par(op)
  grDevices::dev.off()
  invisible(file)
}
