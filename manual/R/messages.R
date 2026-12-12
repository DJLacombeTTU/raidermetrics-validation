# messages.R: an analysis chapter's Messages section (MANUAL_SPEC.md,
# "The chapter pattern"), from the messages catalog (MD-19). Sourced by
# setup.R.
#
# rm_messages(keys, analysis) prints, for each key "<kind> <code>" of
# messages/catalog.json, one list item that leads with the message as the
# user sees it in jamovi, then whether it stops the analysis, then its
# hand-written explanation from messages/explanations.yaml (the owner's
# decision 1 on D3a, choice 5). The internal code is not shown: it is only
# the item's hidden anchor, so that other chapters and Chapter 24 can link
# to the entry. On the web the anchor is `msg-<code>` (one chapter per page);
# in the PDF, which is one document, it is `msg-<analysis>-<code>`, so that
# no label occurs twice.
#
# The wording shown comes from the entry's `shown` field in
# explanations.yaml, a list of items, the first that applies to the analysis
# being used (an item without `analyses` applies to every analysis):
#   wording: n         the catalog's n-th message for the code (from its
#                      `messages` field); optional when the catalog has
#                      exactly one;
#   text: "..."        instead of `wording`, the message as the jamovi layer
#                      writes it, for a code whose catalog entry lacks it or
#                      whose shown text is a footnote of the layer's own
#                      (its `from` names the file and line);
#   slots: [...]       a short description for each {} of the message, in
#                      order, shown in italics (*the variable's name*);
#   analyses: [...]    the analyses the item applies to.
# A long message (more than 40 words) is shown by its first sentence and an
# ellipsis. The render stops on a key the catalog does not have, an empty
# explanation, a code with several wordings and no `shown` item for the
# analysis, a catalog without a message and no `text`, a `text` without
# `from`, a count of slots that differs from the message's {}, and a layer
# code whose entry lacks `stops` (below, rm_msg_stops()).
# Call it from a chunk with `results: asis`.

rm_catalog <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) {
      j <- jsonlite::fromJSON("messages/catalog.json", simplifyVector = FALSE)
      keys <- vapply(j$codes, function(c) paste(c$kind, c$code), "")
      cache <<- list(keys = keys, codes = j$codes,
                     expl = yaml::read_yaml("messages/explanations.yaml"))
    }
    cache
  }
})

# Whether a key's message stops the analysis (D3g). A rejection does. A layer
# code, raised with a computed code or through do.call(), so that the catalog
# cannot tell, must say so in explanations.yaml: `stops: true` or `stops:
# false`. The build stops on a layer code without it.
rm_msg_stops <- function(k) {
  kind <- sub(" .*$", "", k)
  s <- rm_catalog()$expl[[k]]$stops
  if (kind == "layer" && !is.logical(s))
    stop("The layer code '", k, "' needs `stops: true` or `stops: false` in explanations.yaml.")
  if (is.logical(s)) isTRUE(s) else kind == "rejection"
}

# The message of one key as the user sees it, for one analysis: its wording
# with each {} replaced by its slot description in italics, shortened when long
rm_message_shown <- function(key, analysis, shorten = TRUE) {
  cat_ <- rm_catalog()
  entry <- cat_$codes[[match(key, cat_$keys)]]
  msgs <- unlist(entry$messages)
  shown <- cat_$expl[[key]]$shown
  item <- NULL
  for (s in shown) {
    if (is.null(s$analyses) || analysis %in% unlist(s$analyses)) { item <- s; break }
  }
  if (is.null(item)) {
    if (length(msgs) != 1)
      stop("The message code '", key, "' has ", length(msgs), " wordings in the catalog and no `shown` item for ",
           analysis, " in explanations.yaml.")
    item <- list(wording = 1)
  }
  if (!is.null(item$text)) {
    if (is.null(item$from)) stop("The message code '", key, "' has a `text` without `from` in explanations.yaml.")
    msg <- item$text
  } else {
    n <- if (is.null(item$wording)) 1L else as.integer(item$wording)
    if (n < 1 || n > length(msgs))
      stop("The message code '", key, "' has no wording ", n, " in the catalog (it has ", length(msgs), ").")
    msg <- msgs[n]
  }
  slots <- unlist(item$slots)
  holes <- gregexpr("{}", msg, fixed = TRUE)[[1]]
  n_holes <- if (holes[1] == -1) 0L else length(holes)
  if (length(slots) != n_holes)
    stop("The message code '", key, "' (", analysis, ") has ", n_holes, " {} in its wording and ",
         length(slots), " slot descriptions in explanations.yaml.")
  # Shorten a long message to its first sentence, before the slots go in
  words <- length(strsplit(trimws(msg), "\\s+")[[1]])
  if (shorten && words > 40) {
    first <- regmatches(msg, regexpr("^.*?[.!?](\\s|$)", msg, perl = TRUE))
    if (length(first) == 1 && nzchar(first) && nchar(first) < nchar(msg)) {
      kept <- gregexpr("{}", first, fixed = TRUE)[[1]]
      slots <- slots[seq_len(if (kept[1] == -1) 0L else length(kept))]
      msg <- paste0(trimws(first), " …")
    }
  }
  # Markdown: escape the characters that would be read as markup, then put
  # each slot in, in italics
  esc <- function(x) gsub("([*_`\\[\\]<>])", "\\\\\\1", x, perl = TRUE)
  parts <- strsplit(msg, "{}", fixed = TRUE)[[1]]
  if (length(parts) < length(slots) + 1) parts <- c(parts, rep("", length(slots) + 1 - length(parts)))
  out <- esc(parts[1])
  for (i in seq_along(slots)) out <- paste0(out, "*", esc(slots[i]), "*", esc(parts[i + 1]))
  out
}

rm_msg_seen <- new.env()

rm_messages <- function(keys, analysis) {
  cat_ <- rm_catalog()
  missing <- setdiff(keys, cat_$keys)
  if (length(missing)) stop("Not in the messages catalog: ", paste(missing, collapse = ", "))
  # One anchor per code in a chapter: a code may not be listed twice, even
  # as two kinds (dep_constant is both a rejection and a note)
  codes <- sub("^[^ ]+ ", "", keys)
  input <- if (is.null(knitr::current_input())) "" else knitr::current_input()
  seen <- c(if (identical(rm_msg_seen$input, input)) rm_msg_seen$codes, codes)
  if (anyDuplicated(seen)) stop("Listed twice in this chapter: ", paste(unique(seen[duplicated(seen)]), collapse = ", "))
  rm_msg_seen$input <- input
  rm_msg_seen$codes <- seen
  pdf <- rm_format() == "typst"
  lines <- character()
  for (k in keys) {
    e <- cat_$expl[[k]]$explanation
    if (is.null(e) || !nzchar(trimws(e))) stop("The message code '", k, "' has no explanation in explanations.yaml.")
    kind <- sub(" .*$", "", k)
    code <- sub("^[^ ]+ ", "", k)
    what <- if (rm_msg_stops(k)) "Stops the analysis." else "Shown with the results."
    anchor <- if (pdf) paste0("msg-", analysis, "-", code) else paste0("msg-", code)
    lines <- c(lines, sprintf("- []{#%s}“%s” (%s) %s", anchor, rm_message_shown(k, analysis), what,
                              trimws(gsub("\\s+", " ", e))))
  }
  cat("", lines, "", sep = "\n")
  invisible(NULL)
}

# ---------------------------------------------------------------- Chapter 24
# (D3d) The catalog of every message, from the same two files, grouped by
# topic for the codes that several families of analyses share and by
# analysis for the others. Each entry gives the message in full (not
# shortened), whether it stops the analysis, the explanation, the internal
# code (which an estimator called from R returns), and links to the entries
# of the analysis chapters that list it, so that each chapter's hidden
# anchor resolves to an entry here and back.

# The analysis chapters, in menu order, their short names, and the families
# whose shared codes Chapter 24 groups by topic
rm_msg_chapters <- c(ols = "04-ols", binreg = "05-binreg", ordreg = "06-ordreg", mnreg = "07-mnreg",
                     fracreg = "08-fracreg", poissonreg = "09-poissonreg", nbreg = "10-nbreg",
                     tobitreg = "11-tobitreg", truncatedreg = "12-truncatedreg", intreg = "13-intreg",
                     panelreg = "14-panelreg")
rm_msg_names <- c(ols = "Linear Regression", binreg = "Binary Regression", ordreg = "Ordered Regression",
                  mnreg = "Multinomial Regression", fracreg = "Fractional Regression",
                  poissonreg = "Poisson Regression", nbreg = "Negative Binomial Regression",
                  tobitreg = "Tobit Regression", truncatedreg = "Truncated Regression",
                  intreg = "Interval Regression", panelreg = "Panel Regression")
rm_msg_families <- c(ols = "ols", binreg = "binreg", ordreg = "ordreg", mnreg = "mnreg", fracreg = "fracreg",
                     poissonreg = "count", nbreg = "count", tobitreg = "limited", truncatedreg = "limited",
                     intreg = "limited", panelreg = "panelreg")
rm_msg_family_names <- c(ols = "Linear Regression", binreg = "Binary Regression", ordreg = "Ordered Regression",
                         mnreg = "Multinomial Regression", fracreg = "Fractional Regression",
                         count = "Poisson and Negative Binomial Regression",
                         limited = "Tobit, Truncated and Interval Regression", panelreg = "Panel Regression")

# The topics, in the order Chapter 24 gives them, from the chapters' bold
# labels before their lists
rm_msg_topics <- c(stop = "Messages that stop the analysis", sample = "The sample and the model",
                   transform = "The outcome transformation", own = "The analysis's own features",
                   effects = "Ratios, marginal effects, tests and elasticities", diagnostics = "Diagnostics",
                   plots = "Plots")
rm_msg_topic_of <- function(label) {
  l <- tolower(label)
  if (grepl("stop the analysis", l)) "stop"
  else if (grepl("sample and the model", l)) "sample"
  else if (grepl("outcome transformation", l)) "transform"
  else if (grepl("plots", l)) "plots"
  else if (grepl("diagnostic|link test|classification|specification test", l)) "diagnostics"
  else if (grepl("marginal effects|ratios", l)) "effects"
  else "own"
}

# Every code each analysis chapter lists: a data frame of analysis, key and
# topic, read from the rm_messages() calls of chapters/04 to 14 and the bold
# label above each
rm_msg_listings <- function() {
  out <- list()
  for (a in names(rm_msg_chapters)) {
    lines <- readLines(file.path("chapters", paste0(rm_msg_chapters[[a]], ".qmd")), encoding = "UTF-8", warn = FALSE)
    label <- ""; in_chunk <- FALSE; buf <- character()
    for (l in lines) {
      if (!in_chunk && grepl("^\\*\\*[^*]+:\\*\\*$", l)) label <- gsub("\\*", "", l)
      if (!in_chunk && grepl("^```\\{r", l)) { in_chunk <- TRUE; buf <- character(); next }
      if (in_chunk && grepl("^```\\s*$", l)) {
        in_chunk <- FALSE
        code <- paste(buf[!grepl("^#\\|", buf)], collapse = "\n")
        if (grepl("rm_messages(", code, fixed = TRUE)) {
          for (e in as.list(parse(text = code))) {
            if (is.call(e) && identical(e[[1]], as.name("rm_messages"))) {
              keys <- eval(e[[2]], baseenv())
              if (!identical(eval(e[[3]], baseenv()), a)) stop("rm_messages() in ", rm_msg_chapters[[a]], " names another analysis.")
              out[[length(out) + 1]] <- data.frame(analysis = a, key = keys, topic = rm_msg_topic_of(label),
                                                   stringsAsFactors = FALSE)
            }
          }
        }
        next
      }
      if (in_chunk) buf <- c(buf, l)
    }
  }
  do.call(rbind, out)
}

# The message of a key in full, for the first of the analyses given whose
# wording the catalog or explanations.yaml can give
rm_message_full <- function(key, analyses) {
  for (a in analyses) {
    m <- tryCatch(rm_message_shown(key, a, shorten = FALSE), error = function(e) NULL)
    if (!is.null(m)) return(m)
  }
  stop("No wording of the message code '", key, "' for ", paste(analyses, collapse = ", "), ".")
}

# Chapter 24's entries for the keys given, each with its links to the
# analysis chapters that list it (`listings`, from rm_msg_listings()). On the
# web the anchor is msg-<code> on this page and each link goes to the
# chapter's page; in the PDF, one document, the anchor is msg-<code> and each
# link goes to msg-<analysis>-<code>. Stops on an empty explanation.
rm_messages_catalog <- function(keys, listings) {
  cat_ <- rm_catalog()
  pdf <- rm_format() == "typst"
  lines <- character()
  for (k in keys) {
    e <- cat_$expl[[k]]$explanation
    if (is.null(e) || !nzchar(trimws(e))) stop("The message code '", k, "' has no explanation in explanations.yaml.")
    kind <- sub(" .*$", "", k)
    code <- sub("^[^ ]+ ", "", k)
    where <- unique(listings$analysis[listings$key == k])
    entry <- cat_$codes[[match(k, cat_$keys)]]
    fallback <- c(where, intersect(names(rm_msg_chapters), unlist(entry$analyses)),
                  if ("countreg" %in% unlist(entry$analyses)) c("poissonreg", "nbreg"),
                  if ("limreg" %in% unlist(entry$analyses)) c("tobitreg", "truncatedreg", "intreg"),
                  names(rm_msg_chapters))
    what <- if (rm_msg_stops(k)) "Stops the analysis." else "Shown with the results."
    links <- if (length(where)) {
      targets <- if (pdf) paste0("#msg-", where, "-", code) else paste0(rm_msg_chapters[where], ".qmd#msg-", code)
      paste0(" Listed in ", paste0("[", rm_msg_names[where], "](", targets, ")", collapse = ", "), ".")
    } else " Not listed in an analysis chapter."
    # A code that is both a rejection and a note has two entries: the
    # second's anchor adds its kind, so that each anchor occurs once
    anchor <- if (code %in% rm_cat_seen$codes) paste0(code, "-", kind) else code
    rm_cat_seen$codes <- c(rm_cat_seen$codes, code)
    lines <- c(lines, sprintf("- []{#msg-%s}“%s” (%s) %s Code: `%s`.%s", anchor, rm_message_full(k, unique(fallback)),
                              what, trimws(gsub("\\s+", " ", e)), code, links))
  }
  cat("", lines, "", sep = "\n")
  invisible(NULL)
}
rm_cat_seen <- new.env()
rm_cat_seen$codes <- character()
