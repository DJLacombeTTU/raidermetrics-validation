# test-plot-flags-clearwith.R
#
# V7-F1 (DIAGNOSTICS_SPEC.md Section 16.7; fixed in V7b, the owner's option
# A): jmvcore 2.7.35 never draws an image again while its file path is set,
# and jamovi keeps the path unless a changed option is in the image's
# clearWith. So every display flag of the margins and effect plots must be
# in its image's clearWith, or toggling it leaves the old picture on screen.
# This file reads each analysis's results definition two ways, the
# .r.yaml text and the generated header's results (the results object an
# analysis builds when it is created), and checks that each image's clearWith holds every display
# flag the analysis has; and that every flag dl_plot_state() is given in
# R/diag_layer.R is one of those flags, so a new flag cannot be added
# without its clearWith entry.

pf_root <- function() normalizePath(file.path(testthat::test_path(), "..", ".."), winslash = "/")
pf_analyses <- c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg",
                 "panelreg")
pf_data <- c(ols = "sim_ols", binreg = "sim_binary", ordreg = "sim_ordinal", mnreg = "sim_multinomial", fracreg = "sim_fractional",
             poissonreg = "sim_count", nbreg = "sim_count", tobitreg = "sim_tobit", truncatedreg = "sim_truncated", intreg = "sim_tobit",
             panelreg = "sim_panel")
pf_flags <- list(marginsPlot = c("mpBand", "mpRug", "mpPanels"), effectPlot = "epBand")

# An item's clearWith list in an .r.yaml file, read from its text: the
# "- name: <item>" block's "clearWith:" list, up to the next key
pf_yaml_clear <- function(lines, item) {
  start <- grep(paste0("^    - name: ", item, "\\s*$"), lines)
  if (length(start) != 1) stop("item ", item, " not found once")
  nxt <- grep("^    - name: ", lines)
  end <- c(nxt[nxt > start], length(lines) + 1)[1] - 1
  block <- lines[start:end]
  cw <- grep("^      clearWith:\\s*$", block)
  if (length(cw) != 1) stop("no clearWith for ", item)
  out <- character(0)
  for (ln in block[-seq_len(cw)]) {
    if (!grepl("^        - ", ln)) break
    out <- c(out, sub("^        - ", "", trimws(ln, "right")))
  }
  out
}

pf_options <- function(an) {
  a <- readLines(file.path(pf_root(), "jamovi", paste0(an, ".a.yaml")), encoding = "UTF-8")
  sub("^\\s*- name: ", "", trimws(grep("^    - name: ", a, value = TRUE), "right"))
}

test_that("every margins and effect image's clearWith holds its display flags, in the .r.yaml and the generated header", {
  for (an in pf_analyses) {
    opts <- pf_options(an)
    r_lines <- readLines(file.path(pf_root(), "jamovi", paste0(an, ".r.yaml")), encoding = "UTF-8")
    # the results object is built with the analysis (its clearWith fixed by
    # the generated header); no variable assigned, so no .init()
    a <- get(paste0(an, "Class"))$new(options = get(paste0(an, "Options"))$new(), data = syntax_omv(pf_root(), pf_data[[an]])$data)
    for (img in names(pf_flags)) {
      flags <- intersect(pf_flags[[img]], opts)
      expect_true(length(flags) >= 1, info = paste(an, img))
      from_yaml <- pf_yaml_clear(r_lines, img)
      from_header <- unlist(a$results[[img]]$.__enclos_env__$private$.clearWith)
      expect_true(all(flags %in% from_yaml), info = paste(an, img, "r.yaml"))
      expect_true(all(flags %in% from_header), info = paste(an, img, "header"))
      expect_identical(from_header, from_yaml, info = paste(an, img))
    }
    # the panels option exists only where there are categories
    expect_identical("mpPanels" %in% opts, an %in% c("ordreg", "mnreg"), info = an)
  }
})

test_that("every flag dl_plot_state() is given is a display flag in its image's clearWith", {
  src <- readLines(file.path(pf_root(), "R", "diag_layer.R"))
  # the calls (dl_margins(), dl_effect()), not the function's definition
  calls <- grep("flags = list\\(.*dl_on\\(", src, value = TRUE)
  expect_length(calls, 2)
  given <- unique(unlist(regmatches(calls, gregexpr('dl_on\\(self, "[A-Za-z]+"\\)', calls))))
  given <- gsub('^dl_on\\(self, "|"\\)$', "", given)
  expect_setequal(given, unlist(pf_flags, use.names = FALSE))
})
