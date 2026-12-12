# options_map.R: the manual's coverage of the module's options, tables and
# plots (MANUAL_SPEC.md, "The chapter pattern" and "Coverage"). Run from the
# repository root, with the manual's R library (it uses only yaml):
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" manual/tools/options_map.R [--check] [analysis ...]
#
# It reads, for each of the eleven analyses:
#   - jamovi/<analysis>.a.yaml: every option, with its name and title;
#   - jamovi/<analysis>.u.yaml: whether the option has a control in jamovi's
#     options panel (a control's name, or a radio button's optionName), the
#     control's label as the panel shows it, and the panel section it sits in
#     (the CollapseBox's label; "Top of the panel" for the variable boxes
#     and the controls outside any section);
#   - jamovi/<analysis>.r.yaml: every table and plot (Image), groups opened,
#     an array's template counted once. Outputs are options and are counted
#     there; notes and Notices are covered by the messages catalog instead
#     (manual/messages/).
# and, from the chapters (index.reference.qmd, the Reference Manual's
# Preface, and chapters/*.qmd), the cover marks:
# HTML comments of the form
#   <!-- cover: ols/option/seType ols/table/coefs binreg/plot/rocPlot -->
# placed in the section that explains each item. A mark's chapter is its
# file, and its section the nearest heading above it.
#
# It writes manual/coverage.csv (generated; never edit it by hand), one row
# per item, with: analysis, kind (option, table, plot), name, label,
# panel_section, shown (TRUE when a user can see it: an option with a control
# in the panel, and every table and plot), excluded (the reason an item is
# not shown, for an option without a control), chapter and section (every
# place that explains it, separated by "; "). It prints each analysis's
# coverage in its own chapter, and lists every shown item that its own
# chapter does not explain, for the analyses named on the command line (all
# eleven when none is named).
#
# It stops on a cover mark that names no item, or names an excluded one.
#
# The per-chapter check (the owner's MD-22, 2026-12-06): each analysis
# chapter is self-contained, so an analysis's item counts as covered only by
# a mark in that analysis's own chapter (own_chapters below); a mark
# elsewhere, in Part III for example, is listed but does not count for it.
# The file's own_chapter column names that chapter and in_own_chapter says
# whether a mark there covers the item. With --check (D5's build check), it
# stops when any shown item has no mark in its analysis's own chapter, for
# the analyses named on the command line (all eleven when none is named;
# D3b, so that a phase can check its own chapters while later ones are stubs).

lib <- Sys.getenv("RM_MANUAL_LIB")
if (nzchar(lib)) .libPaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
stopifnot(file.exists("DESCRIPTION"), dir.exists("jamovi"), dir.exists("manual/chapters"))

args <- commandArgs(trailingOnly = TRUE)
check <- "--check" %in% args
wanted <- setdiff(args, "--check")

# The analyses in menu order (the book's order)
analyses <- c("ols", "binreg", "ordreg", "mnreg", "fracreg", "poissonreg", "nbreg",
              "tobitreg", "truncatedreg", "intreg", "panelreg")
if (length(wanted) && !all(wanted %in% analyses))
  stop("Unknown analysis: ", paste(setdiff(wanted, analyses), collapse = ", "))
if (!length(wanted)) wanted <- analyses

# Each analysis's own chapter (MD-22), in menu order
own_chapters <- setNames(paste0("chapters/", c("04-ols", "05-binreg", "06-ordreg", "07-mnreg", "08-fracreg",
                                               "09-poissonreg", "10-nbreg", "11-tobitreg", "12-truncatedreg",
                                               "13-intreg", "14-panelreg"), ".qmd"), analyses)
stopifnot(all(file.exists(file.path("manual", own_chapters))))

# Options that have no control in the panel, and why. Each must be listed
# here, so that a new option without a control stops the script until its
# reason is written.
excluded_reasons <- c(
  data = "The data set itself, which jamovi passes to every analysis; not a control in the panel."
)

# The panel's controls: name -> label and section
panel_controls <- function(u) {
  out <- list()
  walk <- function(node, section, label_above) {
    if (is.list(node) && !is.null(node$type)) {
      lab <- if (!is.null(node$label)) node$label else NULL
      sec <- if (identical(node$type, "CollapseBox")) node$label else section
      nm <- if (!is.null(node$optionName)) node$optionName else node$name
      if (!is.null(nm) && !(node$type %in% c("CollapseBox", "LayoutBox", "Label", "TargetLayoutBox",
                                                "VariableSupplier", "Supplier"))) {
        # The label the panel shows: the control's own; a variable box's
        # box label; a radio button's group label; otherwise NULL, and the
        # option's title in the .a.yaml is used (a checkbox's text)
        shown_label <- if (!is.null(lab)) lab else
          if (node$type %in% c("VariablesListBox", "RadioButton")) label_above else NULL
        if (is.null(out[[nm]])) out[[nm]] <<- list(label = shown_label, section = sec)
      }
      # A box's or a group's label names the controls inside it
      above <- if (node$type %in% c("TargetLayoutBox", "Label") && !is.null(lab)) lab else label_above
      for (ch in node$children) walk(ch, sec, above)
      # A ListBox's columns may hold option-bearing templates; they belong
      # to the ListBox's own option, so they are not walked
    } else if (is.list(node)) {
      for (ch in node) walk(ch, section, label_above)
    }
  }
  walk(u$children, "Top of the panel", NULL)
  out
}

# The results' tables and plots
result_items <- function(r) {
  out <- list()
  walk <- function(items, prefix) {
    for (it in items) {
      type <- it$type
      if (identical(type, "Group")) {
        walk(it$items, paste0(prefix, it$name, "/"))
      } else if (identical(type, "Array")) {
        walk(list(it$template), prefix)
      } else if (type %in% c("Table", "Image")) {
        out[[length(out) + 1]] <<- data.frame(
          kind = if (type == "Table") "table" else "plot",
          name = paste0(prefix, if (is.null(it$name)) "" else it$name),
          label = if (is.null(it$title)) "" else it$title,
          stringsAsFactors = FALSE)
      }
    }
  }
  walk(r$items, "")
  do.call(rbind, out)
}

rows <- list()
for (a in analyses) {
  ay <- yaml::read_yaml(file.path("jamovi", paste0(a, ".a.yaml")))
  uy <- yaml::read_yaml(file.path("jamovi", paste0(a, ".u.yaml")))
  ry <- yaml::read_yaml(file.path("jamovi", paste0(a, ".r.yaml")))
  ctl <- panel_controls(uy)
  for (o in ay$options) {
    c1 <- ctl[[o$name]]
    shown <- !is.null(c1)
    if (!shown && is.na(excluded_reasons[o$name]))
      stop("The option ", a, "/", o$name, " has no control in the panel and no reason in excluded_reasons.")
    lab <- if (shown && !is.null(c1$label)) c1$label else if (!is.null(o$title)) o$title else o$name
    rows[[length(rows) + 1]] <- data.frame(
      analysis = a, kind = "option", name = o$name, label = lab,
      panel_section = if (shown) c1$section else "",
      shown = shown, excluded = if (shown) "" else unname(excluded_reasons[o$name]),
      stringsAsFactors = FALSE)
  }
  ri <- result_items(ry)
  rows[[length(rows) + 1]] <- data.frame(
    analysis = a, kind = ri$kind, name = ri$name, label = ri$label, panel_section = "",
    shown = TRUE, excluded = "", stringsAsFactors = FALSE)
}
cov <- do.call(rbind, rows)
cov$key <- paste(cov$analysis, cov$kind, cov$name, sep = "/")
if (anyDuplicated(cov$key)) stop("Duplicate items: ", paste(cov$key[duplicated(cov$key)], collapse = ", "))

# The cover marks
files <- c("manual/index.reference.qmd", sort(list.files("manual/chapters", pattern = "\\.qmd$", full.names = TRUE)))
marks <- list()
for (f in files) {
  lines <- readLines(f, encoding = "UTF-8", warn = FALSE)
  heading <- ""; in_code <- FALSE
  for (i in seq_along(lines)) {
    ln <- lines[i]
    if (grepl("^```", ln)) in_code <- !in_code
    if (in_code) next
    if (grepl("^#{1,6} ", ln)) heading <- sub("\\s*\\{[^}]*\\}\\s*$", "", sub("^#{1,6} ", "", ln))
    for (m in regmatches(ln, gregexpr("<!--\\s*cover:[^>]*-->", ln))[[1]]) {
      toks <- strsplit(trimws(sub("-->$", "", sub("^<!--\\s*cover:", "", m))), "\\s+")[[1]]
      for (t in toks) marks[[length(marks) + 1]] <- data.frame(
        key = t, chapter = sub("^manual/", "", f), section = heading, line = i, stringsAsFactors = FALSE)
    }
  }
}
marks <- if (length(marks)) do.call(rbind, marks) else
  data.frame(key = character(), chapter = character(), section = character(), line = integer())
bad <- marks[!(marks$key %in% cov$key), ]
if (nrow(bad)) stop("Cover marks that name no item:\n",
                    paste(sprintf("  %s (%s, line %d)", bad$key, bad$chapter, bad$line), collapse = "\n"))
excl <- marks[marks$key %in% cov$key[!cov$shown], ]
if (nrow(excl)) stop("Cover marks that name an excluded item: ", paste(unique(excl$key), collapse = ", "))

cov$chapter <- vapply(cov$key, function(k) paste(unique(marks$chapter[marks$key == k]), collapse = "; "), "")
cov$section <- vapply(cov$key, function(k) {
  m <- unique(marks[marks$key == k, c("chapter", "section")])
  paste(m$section, collapse = "; ")
}, "")

cov$own_chapter <- unname(own_chapters[cov$analysis])
cov$in_own_chapter <- cov$shown & vapply(seq_len(nrow(cov)), function(i)
  any(marks$key == cov$key[i] & marks$chapter == cov$own_chapter[i]), TRUE)

out <- cov[, c("analysis", "kind", "name", "label", "panel_section", "shown", "excluded", "chapter", "section",
               "own_chapter", "in_own_chapter")]
utils::write.csv(out, "manual/coverage.csv", row.names = FALSE, fileEncoding = "UTF-8", na = "")

# The summary: each analysis's items covered in its own chapter (MD-22)
cat("manual/coverage.csv:", nrow(out), "items;", sum(!out$shown), "excluded

")
cat("Covered in the analysis's own chapter:
")
cat(sprintf("%-13s %-28s %12s %12s %12s
", "analysis", "own chapter", "options", "tables", "plots"))
missing_all <- 0
for (a in analyses) {
  s <- out[out$analysis == a & out$shown, ]
  f <- function(k) { x <- s[s$kind == k, ]; sprintf("%d of %d", sum(x$in_own_chapter), nrow(x)) }
  cat(sprintf("%-13s %-28s %12s %12s %12s
", a, own_chapters[[a]], f("option"), f("table"), f("plot")))
  if (a %in% wanted) missing_all <- missing_all + sum(!s$in_own_chapter)
}
for (a in wanted) {
  s <- out[out$analysis == a & out$shown & !out$in_own_chapter, ]
  cat("
Not yet explained in ", own_chapters[[a]], " (", a, "): ", nrow(s), "
", sep = "")
  if (nrow(s)) cat(sprintf("  %-7s %-26s %s%s%s
", s$kind, s$name, s$label,
                           ifelse(nzchar(s$panel_section), paste0(" [", s$panel_section, "]"), ""),
                           ifelse(nzchar(s$chapter), paste0(" (marked only in ", s$chapter, ")"), "")), sep = "")
}
if (check && missing_all > 0)
  stop(missing_all, " user-visible options, tables and plots are not explained in their analysis's own chapter.")
