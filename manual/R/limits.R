# limits.R: the module's limitations and what is out of scope, from
# limits.yaml, written once and printed in three places (MANUAL_SPEC.md,
# MD-24 and Section 26.11; phase D5c). Sourced by setup.R.
#  - rm_limits(a): the "Limitations" paragraph near the end of each analysis
#    chapter of the Reference Manual: that analysis's limitations, then those
#    of every analysis, then one sentence on what it does not offer (MD-22:
#    the chapter stands alone);
#  - rm_limits_shared() and rm_out_of_scope(): Chapter 3's sections on the
#    limitations every analysis shares and on what is out of scope;
#  - rm_guide_limits(): the Quick Start Guide's page "Limits, and what is out
#    of scope", one paragraph for every analysis and one for each analysis,
#    from each limitation's short form, each ending with a link to its place
#    in the Reference Manual.
# The file is checked when it is first read: every analysis named exists,
# every message code is in the catalog (messages/catalog.json), and every
# option named is in its analysis's .a.yaml.

rm_limits_cfg <- local({
  cache <- NULL
  function() {
    if (!is.null(cache)) return(cache)
    cfg <- yaml::read_yaml("limits.yaml")
    analyses <- names(rm_qs("catalog"))
    keys <- rm_catalog()$keys
    ids <- character()
    for (part in c("limitations", "out_of_scope")) {
      if (!length(cfg[[part]])) stop("limits.yaml has no ", part, ".")
      for (e in cfg[[part]]) {
        if (is.null(e$id) || !nzchar(e$id)) stop("limits.yaml: an entry of ", part, " has no id.")
        ids <- c(ids, e$id)
        if (is.null(e$text) || !nzchar(trimws(e$text))) stop("limits.yaml: ", e$id, " has no text.")
        if (part == "limitations" && (is.null(e$short) || !nzchar(trimws(e$short))))
          stop("limits.yaml: ", e$id, " has no short form for the guide.")
        if (part == "out_of_scope" && grepl("[,;()]", e$text))
          stop("limits.yaml: ", e$id, "'s text holds a comma, semicolon or parenthesis; put the aside in its note.")
        a <- unlist(e$analyses)
        if (!identical(a, "all") && (!length(a) || !all(a %in% analyses)))
          stop("limits.yaml: ", e$id, " names an analysis that does not exist: ", paste(setdiff(a, analyses), collapse = ", "), ".")
        miss <- setdiff(unlist(e$codes), keys)
        if (length(miss)) stop("limits.yaml: ", e$id, " names messages that are not in the catalog: ", paste(miss, collapse = ", "), ".")
        for (o in unlist(e$options)) {
          ao <- strsplit(o, "/", fixed = TRUE)[[1]]
          tryCatch(rm_qs_option(ao[1], ao[2]), error = function(err)
            stop("limits.yaml: ", e$id, " names the option ", o, ", which ", ao[1], ".a.yaml does not have."))
        }
      }
    }
    if (anyDuplicated(ids)) stop("limits.yaml: the id ", ids[anyDuplicated(ids)], " is used twice.")
    cache <<- cfg
    cache
  }
})

# The entries of a part that concern analysis a: those of every analysis
# ("all") or those of a alone (shared = FALSE), in the file's order
rm_limits_of <- function(part, a = NULL, shared = TRUE) {
  Filter(function(e) {
    all_ <- identical(unlist(e$analyses), "all")
    if (is.null(a)) all_ else (shared && all_) || (!all_ && a %in% unlist(e$analyses))
  }, rm_limits_cfg()[[part]])
}
rm_limits_text <- function(entries, field = "text") vapply(entries, function(e) trimws(gsub("[[:space:]]+", " ", e[[field]])), "")
# A list joined in the usual way, "A, B and C". The out-of-scope items hold no
# comma, semicolon or parenthesis (checked when the file is read), and their
# notes are sentences of their own (the owner's change to D5f, 2026-12-08)
rm_limits_list <- function(x) {
  if (length(x) < 2) return(x)
  paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])
}
# Whether a list of out-of-scope items is printed as bullets: when it has more
# than one item and an item holds "and" of its own, which would read as the
# list's own "and" in a sentence
rm_limits_bullets <- function(x) length(x) > 1 && any(grepl("\\band\\b", x))
# The notes of the out-of-scope entries, each a sentence, without repeats
rm_limits_notes <- function(entries) unique(unlist(lapply(entries, function(e)
  if (!is.null(e$note)) trimws(gsub("[[:space:]]+", " ", e$note)))))

# Markdown for prose and out-of-scope lists, in order. Each part is either a
# sentence (a string) or a list: list(lead, inline, entries), printed as
# "<inline> A, B and C." when it reads well in a sentence, or as "<lead>"
# followed by a bulleted list otherwise, its notes after it. Sentences run on
# in one paragraph until a bulleted list ends it.
rm_limits_md <- function(parts) {
  out <- character(); buf <- character()
  flush <- function() {
    if (length(buf)) out <<- c(out, "", paste(buf, collapse = " "))
    buf <<- character()
  }
  for (p in parts) {
    if (is.character(p)) { buf <- c(buf, p); next }
    items <- rm_limits_text(p$entries)
    if (!length(items)) next
    notes <- rm_limits_notes(p$entries)
    if (rm_limits_bullets(items)) {
      buf <- c(buf, p$lead); flush()
      out <- c(out, "", paste0("- ", items))
      buf <- notes
    } else buf <- c(buf, paste0(p$inline, " ", rm_limits_list(items), "."), notes)
  }
  flush()
  c(out, "")
}

# Each analysis's own name, without the menu's parenthesis
rm_limits_name <- function(a) rm_msg_names[[a]]

# The analysis chapter's paragraph: its own limitations, then those of every
# analysis, then what it does not offer
rm_limits <- function(a) {
  own <- rm_limits_text(rm_limits_of("limitations", a, shared = FALSE))
  shared <- rm_limits_text(rm_limits_of("limitations"))
  name <- rm_limits_name(a)
  cat("", paste(c(own, shared), collapse = " "), sep = "\n")
  cat(rm_limits_md(list(
    list(lead = paste(name, "does not offer the following:"), inline = paste(name, "does not offer"),
         entries = rm_limits_of("out_of_scope", a, shared = FALSE)),
    list(lead = "No analysis of the module offers the following:", inline = "No analysis of the module offers",
         entries = rm_limits_of("out_of_scope")))), sep = "\n")
  invisible(NULL)
}

# Chapter 3: the limitations every analysis shares, and what is out of scope
rm_limits_shared <- function() {
  cat("", paste(rm_limits_text(rm_limits_of("limitations")), collapse = " "), "", sep = "\n")
  invisible(NULL)
}
rm_out_of_scope <- function() {
  cat(rm_limits_md(list(list(lead = "No analysis of the module offers the following:",
                             inline = "No analysis of the module offers",
                             entries = rm_limits_of("out_of_scope")))), sep = "\n")
  for (a in names(rm_qs("catalog"))) {
    name <- rm_limits_name(a)
    cat(rm_limits_md(list(list(lead = paste0("**", name, "** does not offer the following:"),
                               inline = paste0("**", name, "** does not offer"),
                               entries = rm_limits_of("out_of_scope", a, shared = FALSE)))), sep = "\n")
  }
  invisible(NULL)
}

# The guide's page: one paragraph for every analysis, then one for each
# analysis, in the menu's order, each ending with a link to its place in the
# Reference Manual (a reference to the manual's section, which
# filters/manual-links.lua makes a link)
rm_guide_limits <- function() {
  cat(rm_limits_md(c(list("**Every analysis.**"), as.list(rm_limits_text(rm_limits_of("limitations"), "short")),
    list(list(lead = "No analysis offers the following:", inline = "No analysis offers",
              entries = rm_limits_of("out_of_scope"))),
    list("*More: @sec-how-limits and @sec-how-scope.*"))), sep = "\n")
  for (a in names(rm_qs("catalog"))) {
    own <- rm_limits_text(rm_limits_of("limitations", a, shared = FALSE), "short")
    so <- rm_limits_of("out_of_scope", a, shared = FALSE)
    if (!length(own) && !length(so)) next
    cat(rm_limits_md(c(list(paste0("**", rm_limits_name(a), ".**")), as.list(own),
      list(list(lead = "Not offered:", inline = "Not offered:", entries = so)),
      list(paste0("*More: @sec-", a, "-limitations.*")))), sep = "\n")
  }
  invisible(NULL)
}
