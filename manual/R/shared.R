# shared.R: the text of the options and tables every analysis shares
# (MANUAL_SPEC.md, MD-22 and Section 16). Sourced by setup.R.
#
# rm_shared(id, ...) prints the entry `id` of options/shared.yaml, a prose
# paragraph written once for every analysis, with each slot {{name}} filled
# from the named arguments, so that eleven chapters explain a shared option
# or table in the same words (the owner's decision 3 on D3a). The render
# stops on an id that is not in the catalog, a slot of the text that is not
# given, a value given for a slot the text does not have, a slot that the
# catalog's `slots` does not describe, and any {{ left after filling. A slot
# may be given as "" when the analysis has nothing to add, or as "@name" for
# the catalog's fragment `name` (below). Call it from a chunk with
# `results: asis`.

rm_shared_catalog <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) cache <<- yaml::read_yaml("options/shared.yaml")
    cache
  }
})

# A chapter's own rm_shared(): `slots` holds the analysis's value for every
# slot its entries use, written once at the top of the chapter, and each
# call passes an entry only the slots its text has (a slot the entry needs
# and `slots` lacks still stops the render)
rm_shared_for <- function(slots) {
  function(id, ...) {
    e <- rm_shared_catalog()$entries[[id]]
    if (is.null(e)) stop("options/shared.yaml has no entry '", id, "'.")
    want <- gsub("[{}]", "", unique(regmatches(e$text, gregexpr("\\{\\{[a-z_]+\\}\\}", e$text))[[1]]))
    given <- list(...)
    do.call(rm_shared, c(list(id), slots[setdiff(intersect(want, names(slots)), names(given))], given))
  }
}

rm_shared <- function(id, ...) {
  cat_ <- rm_shared_catalog()
  e <- cat_$entries[[id]]
  if (is.null(e) || is.null(e$text)) stop("options/shared.yaml has no entry '", id, "'.")
  text <- e$text
  values <- list(...)
  if (length(values) && (is.null(names(values)) || any(!nzchar(names(values)))))
    stop("rm_shared('", id, "'): every slot value must be named.")
  wanted <- unique(regmatches(text, gregexpr("\\{\\{[a-z_]+\\}\\}", text))[[1]])
  wanted <- gsub("[{}]", "", wanted)
  undescribed <- setdiff(wanted, names(cat_$slots))
  if (length(undescribed)) stop("options/shared.yaml: the slot(s) ", paste(undescribed, collapse = ", "),
                                " of '", id, "' are not described under `slots`.")
  missing <- setdiff(wanted, names(values))
  if (length(missing)) stop("rm_shared('", id, "'): no value for the slot(s) ", paste(missing, collapse = ", "), ".")
  extra <- setdiff(names(values), wanted)
  if (length(extra)) stop("rm_shared('", id, "'): '", id, "' has no slot ", paste(extra, collapse = ", "), ".")
  # A value "@name" is the catalog's fragment `name` (D3b): a passage written
  # once that only some analyses use, such as the margins plot's Lines by or
  # One panel per category. A fragment has no slots of its own.
  for (s in wanted) {
    v <- as.character(values[[s]])
    if (length(v) == 1 && startsWith(v, "@")) {
      fr <- cat_$fragments[[substring(v, 2)]]
      if (is.null(fr)) stop("rm_shared('", id, "'): options/shared.yaml has no fragment '", substring(v, 2), "'.")
      if (grepl("{{", fr, fixed = TRUE)) stop("options/shared.yaml: the fragment '", substring(v, 2), "' has a slot.")
      values[[s]] <- fr
    }
  }
  for (s in wanted) text <- gsub(paste0("{{", s, "}}"), as.character(values[[s]]), text, fixed = TRUE)
  if (grepl("{{", text, fixed = TRUE) || grepl("}}", text, fixed = TRUE))
    stop("rm_shared('", id, "'): a slot is left unfilled: ", text)
  # An empty slot may leave a double space or a space before a period
  text <- gsub(" +", " ", trimws(text))
  text <- gsub(" ([.,;:])", "\\1", text)
  cat("", text, "", sep = "\n")
  invisible(NULL)
}
