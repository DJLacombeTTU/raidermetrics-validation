# guide.R: the raidermetrics Quick Start Guide (MANUAL_SPEC.md, MD-23, the
# owner's decision of 2026-12-08; D5d). Sourced by setup.R.
#
# The guide is a second document of the manual's project, rendered through
# Quarto's profiles `quick` (web) and `quickpdf` (PDF). Nothing in it is
# written twice: the quick starts, the "Which analysis?" table, Chapter 23
# and the messages come from the files the manual uses, and the passages of
# Chapters 1 to 3 and Appendix A that both documents print come from
# fragments/ (listed in fragments/README.md). This file holds:
#  - rm_doc(): which document is being rendered, from the active profile,
#    and the few values that a fragment prints in both (rm_doc_noun(),
#    rm_min_app(), rm_release(), rm_jmo());
#  - the links to the manual: rm_guide_links_write() writes
#    _guide_links.json, the list filters/manual-links.lua reads (the
#    manual's sections, numbered as the rendered manual numbers them, and the
#    guide's own ids);
#  - each analysis's two pages (rm_guide_analysis()) and the messages page
#    (rm_guide_problems()), from quick/guide.yaml.

rm_doc <- function() if (grepl("quick", Sys.getenv("QUARTO_PROFILE"), fixed = TRUE)) "guide" else "manual"
# The document's name, for text that both print (fragments/, the License page)
rm_doc_noun <- function() if (rm_doc() == "guide") "guide" else "manual"

# Values that the manual's Chapter 1 and the guide's Installing share, through
# fragments/install-*.qmd: the oldest jamovi the module runs in (0000.yaml's
# minApp), the release tag of this edition, and the name of a release's .jmo
# file for one series of jamovi
rm_min_app <- function() yaml::read_yaml(file.path(rm_repo, "jamovi", "0000.yaml"))$minApp
rm_release <- function() paste0("release-", rm_edition)
rm_jmo <- function(series) sprintf("raidermetrics_%s_jamovi-%s_windows.jmo", rm_edition, series)

# The site (MD-24): the guide is its root, the front door, and the Reference
# Manual is served under reference/ (render.ps1). The manual's Preface is
# index.reference.html there; reference/ itself redirects to it
rm_site <- "https://djlacombettu.github.io/raidermetrics/"
rm_guide_site <- rm_site
rm_manual_site <- paste0(rm_site, "reference/")
rm_guide_pdf <- "raidermetrics_quick_start_guide.pdf"
rm_manual_pdf <- "raidermetrics_reference_manual.pdf"
# The documents' names, as the text prints them
rm_guide_name <- "raidermetrics Quick Start Guide"
rm_manual_name <- "raidermetrics Reference Manual"
# The tallest a screenshot is drawn in the guide's PDF, in inches (rm_shot()'s
# max_height), and on each analysis's second page, which holds two
rm_guide_max_height <- 3.0
rm_guide_pair_height <- 2.7

rm_guide_cfg <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) cache <<- yaml::read_yaml("quick/guide.yaml")
    cache
  }
})

# ---- links to the manual ----------------------------------------------------

rm_strip_tags <- function(x) {
  x <- gsub("<span class=\"(header-section-number|chapter-number)\">[^<]*</span>", "", x)
  x <- gsub("<[^>]+>", "", x)
  x <- gsub("&nbsp;", " ", x, fixed = TRUE)
  x <- gsub("&amp;", "&", x, fixed = TRUE)
  x <- gsub("&#39;|&rsquo;", "’", x)
  trimws(gsub("[[:space:]]+", " ", x))
}

# Every section of the Reference Manual's rendered web book (_reference,
# served at the site's reference/): its address and the link's text, from
# the page's own markup, so that the numbers are those the manual shows. A chapter's id is on its title; a section's on its
# <section>, with its number in data-number. The messages' anchors of
# Chapter 24 are listed too (msg_ids).
rm_manual_targets <- local({
  cache <- NULL
  function(book = "_reference") {
    if (!is.null(cache)) return(cache)
    if (!file.exists(file.path(book, "chapters", "24-messages.html")))
      stop("The guide links to the manual's web book, and ", book, " holds none: render the manual's web book first (render.ps1).")
    pages <- c("index.reference.html", file.path("chapters", sort(list.files(file.path(book, "chapters"), pattern = "\\.html$"))))
    out <- list()
    msg <- character()
    for (p in pages) {
      h <- paste(readLines(file.path(book, p), warn = FALSE, encoding = "UTF-8"), collapse = "\n")
      url <- paste0(rm_manual_site, p)
      m <- regmatches(h, regexec("<span id=\"(sec-[^\"]+)\" class=\"quarto-section-identifier\">(.*?)</span></h1>", h, perl = TRUE))[[1]]
      if (length(m)) {
        n <- regmatches(m[3], regexec("<span class=\"chapter-number\">([^<]+)</span>", m[3]))[[1]]
        title <- rm_strip_tags(m[3])
        text <- if (length(n)) paste("Chapter", n[2], "of the Reference Manual") else
          if (grepl("^Appendix [A-Z]\\b", title)) paste(sub("^(Appendix [A-Z]).*$", "\\1", title), "of the Reference Manual") else
            paste0("“", title, "” in the Reference Manual")
        out[[m[2]]] <- list(url = url, text = text)
      }
      s <- gregexpr("<section id=\"(sec-[^\"]+)\" class=\"level[0-9][^\"]*\"( data-number=\"([^\"]+)\")?>\\s*<h[0-9][^>]*>(.*?)</h[0-9]>", h, perl = TRUE)
      for (x in regmatches(h, s)[[1]]) {
        f <- regmatches(x, regexec("<section id=\"(sec-[^\"]+)\" class=\"level[0-9][^\"]*\"( data-number=\"([^\"]+)\")?>\\s*<h[0-9][^>]*>(.*?)</h[0-9]>", x, perl = TRUE))[[1]]
        text <- if (nzchar(f[4])) paste("Section", f[4], "of the Reference Manual") else paste0("“", rm_strip_tags(f[5]), "” in the Reference Manual")
        out[[f[2]]] <- list(url = paste0(url, "#", f[2]), text = text)
      }
      if (p == "chapters/24-messages.html")
        msg <- regmatches(h, gregexpr("id=\"msg-[^\"]+\"", h))[[1]]
    }
    cache <<- list(sections = out, msg_ids = sub("^id=\"(.*)\"$", "\\1", msg))
    cache
  }
})

# The files of the guide, from _quarto-quick.yml's list and the files they
# include, and the ids of the sections they define
rm_guide_files <- function() {
  ch <- unlist(yaml::read_yaml("_quarto-quick.yml")$book$chapters)
  seen <- character()
  add <- function(f) {
    f <- sub("^/", "", f)
    if (f %in% seen) return()
    if (!file.exists(f)) stop("The guide includes ", f, ", which does not exist.")
    seen <<- c(seen, f)
    txt <- readLines(f, warn = FALSE, encoding = "UTF-8")
    inc <- regmatches(txt, regexpr("\\{\\{< include ([^ ]+) >\\}\\}", txt))
    for (i in sub("^\\{\\{< include ([^ ]+) >\\}\\}$", "\\1", inc)) add(i)
  }
  for (f in ch) add(f)
  seen
}
rm_guide_local_ids <- function() {
  ids <- unlist(lapply(rm_guide_files(), function(f) {
    txt <- readLines(f, warn = FALSE, encoding = "UTF-8")
    regmatches(txt, gregexpr("\\{#(sec-[A-Za-z0-9_-]+)", txt))
  }))
  unique(sub("^\\{#", "", ids))
}

# The list that filters/manual-links.lua reads. Written by every guide
# chapter's setup, so that it is always the current render's
rm_guide_links_write <- function() {
  t <- rm_manual_targets()
  writeLines(jsonlite::toJSON(list(local = I(rm_guide_local_ids()), manual = t$sections), auto_unbox = TRUE),
             "_guide_links.json", useBytes = TRUE)
  invisible(TRUE)
}

# A link to a message's entry in the manual's Chapter 24: its anchor is
# msg-<code>, or msg-<code>-<kind> for the second kind of a code that is both
rm_manual_msg_link <- function(key) {
  kind <- sub(" .*$", "", key)
  code <- sub("^[^ ]+ ", "", key)
  ids <- rm_manual_targets()$msg_ids
  a <- if (paste0("msg-", code, "-", kind) %in% ids) paste0("msg-", code, "-", kind) else paste0("msg-", code)
  if (!a %in% ids) stop("The manual's Chapter 24 has no entry ", a, ".")
  paste0("[", rm_manual_targets()$sections[["sec-messages"]]$text, "](", rm_manual_site, "chapters/24-messages.html#", a, ")")
}

# ---- the guide's pages ------------------------------------------------------

# The title of one choice of a List option, from its .a.yaml, in bold
rm_qs_choice <- function(analysis, name, value) {
  for (v in rm_qs_option(analysis, name)$options) if (identical(v$name, value)) return(paste0("**", v$title, "**"))
  stop("quickstart: ", analysis, " option '", name, "' has no choice '", value, "'.")
}

# The analyses in which a Bool option starts ticked, by their titles (an
# analysis without the option, such as the Tobit family without `ame`, is
# not among them)
rm_qs_ticked_in <- function(name) {
  a <- Filter(function(a) isTRUE(tryCatch(rm_qs_option(a, name)$default, error = function(e) FALSE)),
              names(rm_qs("catalog")))
  vapply(a, rm_qs_title, "")
}
# The analyses that have the Bool option unticked at the start, and those
# without the option (D5e-F-01: the Tobit family has no `ame`)
rm_qs_unticked_in <- function(name) {
  a <- Filter(function(a) identical(tryCatch(rm_qs_option(a, name)$default, error = function(e) NULL), FALSE),
              names(rm_qs("catalog")))
  vapply(a, rm_qs_title, "")
}
rm_qs_without <- function(name) {
  a <- Filter(function(a) is.null(tryCatch(rm_qs_option(a, name), error = function(e) NULL)), names(rm_qs("catalog")))
  vapply(a, rm_qs_title, "")
}

# The front page's list of the analyses, a sentence each: its title (from
# its .a.yaml) and the outcome it suits (quickstart.yaml's `outcome`, which
# the "Which analysis?" table prints too)
rm_guide_analyses <- function() {
  cat_ <- rm_qs("catalog")
  for (a in names(cat_)) {
    o <- cat_[[a]]$outcome
    # The title itself links to the analysis's page, so that the web, whose
    # cross-references print a chapter's number and title, does not repeat
    # the title (D5e-F-50)
    cat(sprintf("- **[%s](#sec-qs-%s)**, for %s.", rm_qs_title(a), a, paste0(tolower(substr(o, 1, 1)), substring(o, 2))), "\n", sep = "")
  }
  cat("\n")
  invisible(NULL)
}

# A shot of shots.yaml, or the Note of a shot to come (guide.yaml's pending)
rm_guide_shot <- function(id, caption = NULL, max_height = NULL) {
  ids <- vapply(yaml::read_yaml(rm_shots_file)$shots, function(z) z$id, "")
  what <- rm_guide_cfg()$pending[[id]]
  # Once the retake has taken a pending shot, its entry in guide.yaml goes,
  # as rm_shot_pending() asks of the manual's chapters
  if (id %in% ids && !is.null(what))
    stop("The shot '", id, "' is now in shots.yaml: remove it from quick/guide.yaml's pending list.")
  if (id %in% ids) rm_shot(id, caption = caption, max_height = max_height) else {
    if (is.null(what)) stop("quick/guide.yaml: the shot '", id, "' is neither in shots.yaml nor among the pending shots.")
    rm_shot_pending(id, what)
  }
}

# The markers of a shot that mark a table, by the table's name
rm_shot_marker_of <- function(id, table) {
  s <- Filter(function(z) identical(z$id, id), yaml::read_yaml(rm_shots_file)$shots)[[1]]
  which(vapply(s$markers, function(m) identical(m$selector, paste0("table:", table)), TRUE))
}

# An analysis's two pages: its quick start, as in the manual's chapter and
# Chapter 25, set at 9 pt in the PDF so that it fits a page; then the
# options panel filled in and the results, side by side, with the table to
# read first named by its marker in the caption (both computed: the tables
# from quickstart.yaml's read_first, the markers from shots.yaml)
rm_guide_analysis <- function(a) {
  g <- rm_guide_cfg()$analyses[[a]]
  if (is.null(g)) stop("quick/guide.yaml has no analysis '", a, "'.")
  # The page's heading is typed in its file, since a book reads its chapters'
  # titles before R runs: it must be the analysis's title in its .a.yaml
  f <- Filter(function(f) any(grepl(paste0("rm_guide_analysis(\"", a, "\")"), readLines(f, warn = FALSE), fixed = TRUE)),
              rm_guide_files())
  if (length(f) != 1) stop("The guide has ", length(f), " pages for '", a, "'.")
  h <- sub("^# (.*) \\{#sec-qs-[a-z]+\\}$", "\\1", readLines(f, n = 1, warn = FALSE, encoding = "UTF-8"))
  if (!identical(h, rm_qs_title(a))) stop(f, "'s heading is '", h, "', not the analysis's title '", rm_qs_title(a), "'.")
  typst <- rm_format() == "typst"
  # At 8.5 pt the longest quick start fits under the chapter's heading on one
  # page (Chapter 25 sets them at 9 pt under a smaller heading)
  if (typst) cat("", "```{=typst}", "#set text(size: 8.5pt)", "```", sep = "\n")
  rm_quickstart(a)
  if (typst) cat("", "```{=typst}", "#set text(size: 10.5pt)", "#pagebreak(weak: true)", "```", "", sep = "\n")
  title <- rm_qs_title(a)
  cat("", paste0("## In jamovi {#sec-qs-", a, "-shots .unnumbered .unlisted}"), "",
      paste0("The panel filled in for the Reference Manual's worked example, and its results. ",
             "*For more, see @", rm_qs_chapter_id(rm_qs_entry(a)$chapter), ".*"), "", sep = "\n")
  # The tables to read first, and the results shot's markers on them
  e <- rm_qs_entry(a)
  tabs <- sub("^\\{table:(.*)\\}$", "\\1", regmatches(e$read_first, gregexpr("\\{table:[A-Za-z0-9_]+\\}", e$read_first))[[1]])
  ids <- vapply(yaml::read_yaml(rm_shots_file)$shots, function(z) z$id, "")
  rcap <- if (g$results %in% ids) {
    mk <- unlist(lapply(tabs, function(t) rm_shot_marker_of(g$results, t)))
    if (!length(mk)) stop("quick/guide.yaml: the shot '", g$results, "' marks none of the tables to read first of '", a, "'.")
    titles <- vapply(tabs[vapply(tabs, function(t) length(rm_shot_marker_of(g$results, t)) > 0, TRUE)],
                     function(t) gsub("\\*\\*", "", rm_qs_fill(paste0("{table:", t, "}"), a)), "")
    paste0("The results; ", if (length(mk) == 1) paste0("marker ", mk, " marks ", titles, ", the table") else
      paste0("markers ", rm_qs_and(as.character(mk)), " mark ", rm_qs_and(titles), ", the tables"), " to read first.")
  } else NULL
  # Side by side: on the web through Quarto's layout; in the PDF through a
  # Typst grid of two cells, each holding a whole shot, since Quarto's
  # layout splits a shot's figure from its marker list, whose Typst
  # (filters/markers.lua) must stay in one piece
  panel_cap <- paste0("The options panel of ", title, ", filled in.")
  if (typst) {
    # One above the other, each capped so that both fit the page
    rm_guide_shot(g$panel, caption = panel_cap, max_height = rm_guide_pair_height)
    rm_guide_shot(g$results, caption = rcap, max_height = rm_guide_pair_height)
  } else {
    cat("", "::: {layout-ncol=\"2\"}", sep = "\n")
    rm_guide_shot(g$panel, caption = panel_cap)
    rm_guide_shot(g$results, caption = rcap)
    cat(":::", "", sep = "\n")
  }
  invisible(NULL)
}

# "When something goes wrong": each message of guide.yaml's list, as the
# user sees it (the wording the analysis chapters show, R/messages.R), its
# one-line fix (explanations.yaml's `fix`), and a link to its entry in the
# manual's Chapter 24
rm_guide_problems <- function() {
  ex <- rm_catalog()$expl
  for (p in rm_guide_cfg()$problems) {
    k <- p$key
    if (!k %in% rm_catalog()$keys) stop("quick/guide.yaml: the message '", k, "' is not in the catalog.")
    fix <- ex[[k]]$fix
    if (is.null(fix) || !nzchar(trimws(fix))) stop("The message '", k, "' has no `fix` in explanations.yaml.")
    what <- if (rm_msg_stops(k)) "Stops the analysis." else "Shown with the results."
    cat(sprintf("- “%s” (%s) %s More: %s.", rm_message_shown(k, p$analysis), what,
                trimws(gsub("[[:space:]]+", " ", fix)), rm_manual_msg_link(k)), "\n", sep = "")
  }
  cat("\n")
  invisible(NULL)
}
