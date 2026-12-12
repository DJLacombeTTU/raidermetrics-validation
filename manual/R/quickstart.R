# quickstart.R: the quick starts (MANUAL_SPEC.md, Section 16, "The quick
# start"). Sourced by setup.R.
#
# rm_quickstart(analysis) prints the analysis's quick start, from
# quickstart.yaml, as a Tip callout: at the top of its chapter, and again in
# the Quick reference chapter with rm_quickref(), one PDF page each. Nothing
# the module's YAML holds is typed in quickstart.yaml: the menu path comes
# from the .a.yaml, each option's label and panel section from the .u.yaml,
# its default from the .a.yaml, and each table's title from the .r.yaml. The
# render stops on an option, table or @sec- reference that does not exist,
# and on an R call that fails on its bundled data set. Call both from a chunk
# with `results: asis`.

rm_qs <- local({
  cache <- list()
  function(what, analysis = NULL) {
    key <- paste(what, analysis)
    if (is.null(cache[[key]])) {
      cache[[key]] <<- switch(what,
        catalog = yaml::read_yaml("quickstart.yaml")$analyses,
        a = , u = , r = {
          f <- file.path(rm_repo, "jamovi", paste0(analysis, ".", what, ".yaml"))
          if (!file.exists(f)) stop("quickstart: no ", f, ".")
          yaml::read_yaml(f)
        },
        sections = {
          files <- c("index.reference.qmd", list.files("chapters", pattern = "\\.qmd$", full.names = TRUE))
          ids <- unlist(lapply(files, function(f)
            regmatches(readLines(f, warn = FALSE, encoding = "UTF-8"),
                       gregexpr("\\{#(sec-[A-Za-z0-9_-]+)", readLines(f, warn = FALSE, encoding = "UTF-8")))))
          sub("^\\{#", "", ids)
        })
    }
    cache[[key]]
  }
})

rm_qs_entry <- function(analysis) {
  e <- rm_qs("catalog")[[analysis]]
  if (is.null(e)) stop("quickstart.yaml has no analysis '", analysis, "'.")
  e
}

# The option `name` of the .a.yaml
rm_qs_option <- function(analysis, name) {
  for (o in rm_qs("a", analysis)$options) if (identical(o$name, name)) return(o)
  stop("quickstart: ", analysis, ".a.yaml has no option '", name, "'.")
}

# The control of the .u.yaml that shows the option, with its ancestors
# (outermost first): the control named after it, or the radio buttons that
# set it (optionName)
rm_qs_control <- function(analysis, name) {
  found <- NULL
  walk <- function(node, path) {
    if (!is.null(found)) return()
    if (identical(node$name, name) || identical(node$optionName, name)) { found <<- list(node = node, path = path); return() }
    for (ch in node$children) walk(ch, c(path, list(node)))
  }
  for (ch in rm_qs("u", analysis)$children) walk(ch, list())
  if (is.null(found)) stop("quickstart: ", analysis, ".u.yaml shows no option '", name, "'.")
  found
}

# The label the panel shows: the control's own label; for radio buttons,
# the Label that holds them; for a variable box, its box's label without a
# closing note in parentheses ("Cluster Variable (Clustered SEs only)"),
# which the .a.yaml title equals; otherwise the .a.yaml title
rm_qs_label <- function(analysis, name) {
  o <- rm_qs_option(analysis, name)
  ctl <- rm_qs_control(analysis, name)
  parent <- if (length(ctl$path)) ctl$path[[length(ctl$path)]] else list()
  if (!is.null(ctl$node$label)) return(ctl$node$label)
  if (identical(ctl$node$type, "RadioButton") && identical(parent$type, "Label")) return(parent$label)
  if (identical(ctl$node$type, "VariablesListBox") && !is.null(parent$label)) return(sub(" \\([^)]*\\)$", "", parent$label))
  if (is.null(o$title)) stop("quickstart: ", analysis, " option '", name, "' has no title.")
  o$title
}

# The collapsible section of the panel that holds the option, or NULL
rm_qs_section <- function(analysis, name) {
  for (p in rev(rm_qs_control(analysis, name)$path)) if (identical(p$type, "CollapseBox")) return(p$label)
  NULL
}

rm_qs_where <- function(analysis, name) {
  s <- rm_qs_section(analysis, name)
  l <- paste0("**", rm_qs_label(analysis, name), "**")
  if (is.null(s)) l else paste0("**", s, "** > ", l)
}

# An option's default as the panel shows it
rm_qs_default <- function(analysis, name) {
  o <- rm_qs_option(analysis, name)
  d <- o$default
  switch(o$type,
    Bool = if (isTRUE(d)) "ticked" else "unticked",
    List = {
      for (v in o$options) if (identical(v$name, d)) return(v$title)
      stop("quickstart: ", analysis, " option '", name, "' has no choice '", d, "'.")
    },
    Number = , Integer = paste0(format(d), rm_qs_control(analysis, name)$node$suffix %||% ""),
    # a Level option (Multinomial's Base outcome, D3b): jamovi shows - None -
    # until a level is chosen, and the analysis then uses its default level
    Level = if (is.null(d)) "- None -, the analysis's default level" else d,
    stop("quickstart: the default of ", analysis, " option '", name, "' (", o$type, ") is not described."))
}

# The closed sections and the checkboxes in them that start ticked: those
# that act alone, and those that act only once another option is ticked
# (an `enable:` rule naming it), each with the options it waits for
rm_qs_closed <- function(analysis) {
  secs <- character(); ticked <- character(); dep <- list()
  walk <- function(node, sec) {
    if (identical(node$type, "CollapseBox") && isTRUE(node$collapsed)) { sec <- node$label; secs <<- c(secs, sec) }
    if (!is.null(sec) && identical(node$type, "CheckBox") && isTRUE(rm_qs_option(analysis, node$name)$default)) {
      l <- rm_qs_label(analysis, node$name)
      if (is.null(node$enable)) ticked <<- c(ticked, l) else {
        # Only a rule naming one option reads as "once it is ticked" (D3g)
        if (!grepl("^\\([A-Za-z0-9_]+\\)$", node$enable))
          stop("quickstart: the enable rule of '", node$name, "' in ", analysis, " is not a single option: ", node$enable)
        on <- sub("^\\(([A-Za-z0-9_]+).*$", "\\1", node$enable)
        dep[[l]] <<- unique(c(dep[[l]], rm_qs_label(analysis, on)))
      }
    }
    for (ch in node$children) walk(ch, sec)
  }
  for (ch in rm_qs("u", analysis)$children) walk(ch, NULL)
  list(sections = secs, ticked = ticked, dep = dep)
}

rm_qs_and <- function(x) if (length(x) < 2) x else paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])

# Fills {opt:}, {label:} and {table:}, and checks every @sec- reference
rm_qs_fill <- function(text, analysis) {
  repl <- function(text, kind, f) {
    m <- gregexpr(paste0("\\{", kind, ":([A-Za-z0-9_]+)\\}"), text)
    hits <- regmatches(text, m)[[1]]
    for (h in unique(hits)) text <- gsub(h, f(sub(paste0("^\\{", kind, ":(.*)\\}$"), "\\1", h)), text, fixed = TRUE)
    text
  }
  text <- repl(text, "opt", function(n) rm_qs_where(analysis, n))
  text <- repl(text, "label", function(n) paste0("**", rm_qs_label(analysis, n), "**"))
  text <- repl(text, "table", function(n) {
    for (it in rm_qs("r", analysis)$items) if (identical(it$name, n)) return(paste0("**", it$title, "**"))
    stop("quickstart: ", analysis, ".r.yaml has no results item '", n, "'.")
  })
  if (grepl("\\{[a-z]+:", text)) stop("quickstart: an unknown placeholder in: ", text)
  refs <- sub("^@", "", regmatches(text, gregexpr("@sec-[A-Za-z0-9_-]*[A-Za-z0-9]", text))[[1]])
  bad <- setdiff(refs, rm_qs("sections"))
  if (length(bad)) stop("quickstart: ", analysis, " links to a section that does not exist: ", paste(bad, collapse = ", "), ".")
  text
}

# The quick start's text, without the callout
rm_qs_body <- function(analysis) {
  e <- rm_qs_entry(analysis)
  if (!identical(e$status, "ready")) stop("quickstart: the quick start of '", analysis, "' is not ready.")
  for (k in c("data", "steps", "defaults", "often", "read_first", "r_call", "r_note", "avoid"))
    if (is.null(e[[k]])) stop("quickstart.yaml: '", analysis, "' has no ", k, ".")
  a <- rm_qs("a", analysis)
  fill <- function(x) rm_qs_fill(x, analysis)
  # The call runs on the bundled data set, so that it cannot go stale
  res <- tryCatch(eval(parse(text = e$r_call)[[1]], list(data = bundled(e$data)), globalenv()),
                  error = function(err) stop("quickstart: the R call of '", analysis, "' fails on ", e$data, ": ", conditionMessage(err)))
  closed <- rm_qs_closed(analysis)
  # A checkbox ticked by default that acts only once another option is
  # ticked is named among the exceptions, with the option it waits for (D3g)
  # in parentheses; with three or more exceptions and such a clause among
  # them, they are joined with semicolons, so that each reads apart (D5e-F-46)
  dep_items <- vapply(names(closed$dep), function(l) {
    on <- closed$dep[[l]]
    paste0("**", l, "** (under ", paste0("**", on, "**", collapse = " and "), "), which takes effect once ",
           if (length(on) == 1) paste0("**", on, "** is ticked") else "the option it sits under is ticked")
  }, "")
  ex_items <- c(if (length(closed$ticked)) paste0("**", closed$ticked, "**"), unname(dep_items))
  ex_join <- if (length(ex_items) >= 3 && length(dep_items))
    paste0(paste(ex_items[-length(ex_items)], collapse = "; "), "; and ", ex_items[length(ex_items)]) else rm_qs_and(ex_items)
  closed_txt <- paste0("The sections ", rm_qs_and(paste0("**", closed$sections, "**")), " start closed, with every checkbox unticked",
                       if (length(ex_items)) paste0(" except ", ex_join), ".")
  menu <- paste0("**Analyses** > **", a$menuGroup, "** > ", if (!is.null(a$menuSubgroup)) paste0("**", a$menuSubgroup, "** > "),
                 "**", a$menuTitle %||% a$title, "**")
  c(paste0("**Where:** ", menu, "."), "",
    "**Minimum steps:**", "", paste0(seq_along(e$steps), ". ", vapply(e$steps, fill, "")), "",
    "**Defaults:**", "",
    paste0("- ", vapply(e$defaults, function(n) paste0(rm_qs_where(analysis, n), ": ", rm_qs_default(analysis, n)), ""), "."),
    paste0("- ", closed_txt), "",
    "**Often changed:**", "", paste0("- ", vapply(e$often, function(o) fill(o$text), "")), "",
    paste0("**Read first:** ", fill(e$read_first)), "",
    "**In R:**", "", "```r", e$r_call, "```", "", fill(e$r_note), "",
    paste0("**A misreading to avoid:** ", fill(e$avoid)))
}

rm_quickstart <- function(analysis) {
  cat("", "::: {.callout-tip}", "## Quick start", "", rm_qs_body(analysis), ":::", "", sep = "\n")
  invisible(NULL)
}

# The analyses in the order of the book's chapters, and each chapter's
# number, read from the manual's chapter list in _quarto-manual.yml (the
# parts' chapters, after the Preface)
rm_qs_chapters <- function() {
  q <- yaml::read_yaml("_quarto-manual.yml")$book$chapters
  files <- unlist(lapply(q, function(x) if (is.list(x)) unlist(x$chapters) else character()))
  stats::setNames(seq_along(files), files)
}

# The id of a chapter's first heading, the chapter being in the book's list
rm_qs_chapter_id <- function(file) {
  if (!file %in% names(rm_qs_chapters())) stop("quickstart.yaml: ", file, " is not in _quarto-manual.yml's chapter list.")
  id <- sub("^.*\\{#(sec-[A-Za-z0-9_-]+)\\}.*$", "\\1", readLines(file, n = 1, warn = FALSE, encoding = "UTF-8"))
  if (!startsWith(id, "sec-")) stop("quickstart: the first heading of ", file, " has no id.")
  id
}

rm_qs_title <- function(analysis) {
  a <- rm_qs("a", analysis)
  a$menuTitle %||% a$title
}

# The Quick reference chapter: the "Which analysis?" table, every ready
# quick start on a page of its own, and the list of those to come
rm_quickref_which <- function() {
  cat_ <- rm_qs("catalog")
  # In the Quick Start Guide (R/guide.R) the table names the guide's page on
  # each analysis and the Reference Manual's chapter, which
  # filters/manual-links.lua makes a link to the manual's pages
  guide <- rm_doc() == "guide"
  rows <- vapply(names(cat_), function(a) {
    e <- cat_[[a]]
    paste0("| ", e$outcome, " | ", rm_qs_title(a), " | ", if (guide) paste0("@sec-qs-", a, " | "),
           "@", rm_qs_chapter_id(e$chapter), " |")
  }, "")
  # The dashes set the columns' relative widths: 50, 35 and 15%; in the
  # guide 40, 28, 12 and 20%
  if (guide) cat("", "| Outcome | Analysis | Quick start | Reference Manual |", "|:----------|:-------|:---|:-----|", rows, "", sep = "\n")
  else cat("", "| Outcome | Analysis | Chapter |", "|:----------|:-------|:---|", rows, "", sep = "\n")
  invisible(NULL)
}

rm_quickref_pages <- function() {
  cat_ <- rm_qs("catalog")
  typst <- rm_format() == "typst"
  # In the PDF each quick start has a page of its own with its heading: at the
  # body's 10.5 pt the longest callouts do not fit under the heading, so this
  # chapter's quick starts are set at 9 pt, and the size is restored after (D3g)
  if (typst) cat("", "```{=typst}", "#set text(size: 9pt)", "```", sep = "\n")
  on.exit(if (typst) cat("", "```{=typst}", "#set text(size: 10.5pt)", "```", "", sep = "\n"), add = TRUE)
  for (a in names(cat_)[vapply(cat_, function(e) identical(e$status, "ready"), TRUE)]) {
    if (typst) cat("", "```{=typst}", "#pagebreak(weak: true)", "```", sep = "\n")
    cat("", paste0("## ", rm_qs_title(a), " {#sec-quickref-", a, "}"), sep = "\n")
    rm_quickstart(a)
  }
  todo <- names(cat_)[!vapply(cat_, function(e) identical(e$status, "ready"), TRUE)]
  if (length(todo)) {
    if (typst) cat("", "```{=typst}", "#pagebreak(weak: true)", "```", sep = "\n")
    cat("", "## Quick starts to come {#sec-quickref-to-come}", "",
        "The quick starts of the other analyses come with their chapters in this edition:", "",
        paste0("- ", vapply(todo, rm_qs_title, ""), " (@", vapply(todo, function(a) rm_qs_chapter_id(cat_[[a]]$chapter), ""), ")"),
        "", sep = "\n")
  }
  invisible(NULL)
}
