# generate_catalog.R
#
# Generates the data of the manual's messages catalog (MANUAL_SPEC.md, MD-19)
# from the package's own code. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" manual/messages/generate_catalog.R
# with RM_MANUAL_LIB set as for the book (manual/00_setup_manual_lib.R); it
# uses only jsonlite and yaml from that library.
#
# It reads every file in R/ except the generated *.h.R with R's own parser,
# so nothing is matched in comments or inside strings:
#   - the codes the estimators raise: the first argument of each rm_reject()
#     ("rejection") and rm_note() ("note") call, a string literal, with its
#     file and line. A call whose first argument is not a literal is listed
#     under "dynamic", for the explanations to cover by hand;
#   - the messages: in the jamovi layer, each switch() whose subject ends in
#     "code" (err$code, note$code, code) maps codes to text. For each named
#     branch, every .("...") string inside it is one of the code's messages,
#     with jamovi's {} placeholders left in place. So is every .() string in
#     the body of an if() whose condition tests a code against a literal
#     (n$code == "ratio_product", identical(fit$code, "...")). A call from
#     either into one of the package's own functions (a top-level function or
#     an R6 method) is followed, to depth 3, so a helper's strings count too;
#     a helper shared by several codes can give a code a few strings that
#     belong to the others, which the explanations sort out by hand. Codes
#     that appear only in the layer are raised by it or forwarded from
#     another code; they are kept, with kind "layer". Codes for which no
#     string is found are counted, for the explanations to cover by hand.
#
# It writes two files in manual/messages/:
#   - catalog.json, generated: one entry per code, with its kind, the files
#     and lines that raise it, the analyses it belongs to, and its messages.
#     Never edit it by hand; rerun this script.
#   - explanations.yaml, hand-written: one entry per code, with an
#     explanation field. The script adds an entry with an empty explanation
#     for each new code, never changes an explanation already written, and
#     lists the entries whose code no longer exists. The build check of D5
#     fails on an empty explanation or an orphaned entry.

lib <- Sys.getenv("RM_MANUAL_LIB")
if (nzchar(lib)) .libPaths(c(normalizePath(lib, winslash = "/"), .libPaths()))
stopifnot(file.exists("DESCRIPTION"), dir.exists("R"), dir.exists("manual/messages"))

files <- sort(list.files("R", pattern = "\\.R$", full.names = TRUE))
files <- files[!grepl("\\.h\\.R$", files)]

# The analysis a file belongs to, from its name; shared files say "shared"
analysis_of <- function(f) {
  b <- sub("\\.(b\\.)?R$", "", basename(f))
  pre <- sub("_.*$", "", b)
  known <- c("ols", "binreg", "ordreg", "mnreg", "fracreg", "countreg", "poissonreg",
             "nbreg", "limreg", "tobitreg", "truncatedreg", "intreg", "panelreg")
  if (pre %in% known) pre else "shared"
}

# 1. Raised codes, from the parse data (line numbers come with the tokens)
raised <- list(); dynamic <- list()
for (f in files) {
  pd <- utils::getParseData(parse(f, keep.source = TRUE), includeText = TRUE)
  pd <- pd[pd$terminal, ]
  pd <- pd[order(pd$line1, pd$col1), ]
  hits <- which(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% c("rm_reject", "rm_note"))
  for (h in hits) {
    kind <- if (pd$text[h] == "rm_reject") "rejection" else "note"
    nxt <- pd[(h + 1):min(h + 2, nrow(pd)), ]
    if (nrow(nxt) == 2 && nxt$token[1] == "'('" && nxt$token[2] == "STR_CONST") {
      code <- gsub("^[\"']|[\"']$", "", nxt$text[2])
      raised[[length(raised) + 1]] <- data.frame(kind = kind, code = code, file = f, line = pd$line1[h])
    } else {
      dynamic[[length(dynamic) + 1]] <- data.frame(kind = kind, file = f, line = pd$line1[h])
    }
  }
  # do.call(rm_reject, ...) and do.call(rm_note, ...) pass the function as an
  # argument, so the parser marks it SYMBOL, not SYMBOL_FUNCTION_CALL; such a
  # call's code is computed, so it is dynamic too (D3f-S1-03, D5a)
  dc <- which(pd$token == "SYMBOL" & pd$text %in% c("rm_reject", "rm_note"))
  for (h in dc) {
    if (h < 3 || pd$text[h - 2] != "do.call" || pd$token[h - 1] != "'('") next
    kind <- if (pd$text[h] == "rm_reject") "rejection" else "note"
    dynamic[[length(dynamic) + 1]] <- data.frame(kind = kind, file = f, line = pd$line1[h])
  }
}
raised <- do.call(rbind, raised)
dynamic <- if (length(dynamic)) do.call(rbind, dynamic) else data.frame(kind = character(), file = character(), line = integer())

# 2. Messages, from the jamovi layer
# The package's own functions by name: top-level `name <- function` and the
# named functions of R6 classes (`.name = function`), so that a branch that
# calls a helper (tl_not_identified_text(), private$.separationVaryText())
# gets the helper's strings too
exprs_of <- lapply(files, parse, keep.source = FALSE)
fun_bodies <- list()
collect_funs <- function(x) {
  if (!is.call(x)) return(invisible())
  xs <- as.list(x); nm <- names(xs)
  if ((identical(xs[[1]], as.name("<-")) || identical(xs[[1]], as.name("="))) && length(xs) == 3 &&
      is.name(xs[[2]]) && is.call(xs[[3]]) && identical(xs[[3]][[1]], as.name("function")))
    fun_bodies[[as.character(xs[[2]])]] <<- c(fun_bodies[[as.character(xs[[2]])]], list(xs[[3]]))
  for (i in seq_along(xs)[-1]) {
    if (!is.null(nm) && nzchar(nm[i]) && is.call(xs[[i]]) && identical(xs[[i]][[1]], as.name("function")))
      fun_bodies[[nm[i]]] <<- c(fun_bodies[[nm[i]]], list(xs[[i]]))
    if (is.call(xs[[i]])) collect_funs(xs[[i]])
  }
}
for (ex in exprs_of) for (e in ex) collect_funs(e)
called_name <- function(x) {
  f <- x[[1]]
  if (is.name(f)) return(as.character(f))
  if (is.call(f) && identical(f[[1]], as.name("$")) && is.name(f[[3]])) return(as.character(f[[3]]))
  NA_character_
}
# The .("...") strings inside an expression, following calls into the
# package's functions (cycle-guarded, to depth 3)
strings_in <- function(e) {
  out <- character(); seen <- character()
  rec <- function(x, depth) {
    if (!is.call(x)) return(invisible())
    if (identical(x[[1]], as.name(".")) && length(x) >= 2 && is.character(x[[2]])) out <<- c(out, x[[2]])
    fn <- called_name(x)
    if (!is.na(fn) && !is.null(fun_bodies[[fn]]) && !(fn %in% seen) && depth < 3) {
      seen <<- c(seen, fn)
      for (b in fun_bodies[[fn]]) rec(b, depth + 1)
    }
    xs <- as.list(x)[-1]; for (i in seq_along(xs)) if (is.call(xs[[i]])) rec(xs[[i]], depth)
  }
  rec(e, 0)
  unique(out)
}
# The code literals a condition tests: <x>code == "lit", "lit" == <x>code,
# identical(<x>code, "lit")
codes_tested <- function(cond) {
  out <- character()
  ends_code <- function(z) grepl("code$", paste(deparse(z), collapse = ""))
  rec <- function(x) {
    if (!is.call(x)) return(invisible())
    if ((identical(x[[1]], as.name("==")) || identical(x[[1]], as.name("identical"))) && length(x) >= 3) {
      a <- x[[2]]; b <- x[[3]]
      if (is.character(b) && length(b) == 1 && ends_code(a)) out <<- c(out, b)
      if (is.character(a) && length(a) == 1 && ends_code(b)) out <<- c(out, a)
    }
    xs <- as.list(x)[-1]; for (i in seq_along(xs)) if (is.call(xs[[i]])) rec(xs[[i]])
  }
  rec(cond)
  unique(out)
}
messages <- list()
add_messages <- function(code, f, via, txt)
  if (length(txt)) messages[[length(messages) + 1]] <<- data.frame(code = code, file = f, via = via, text = txt)
for (k in seq_along(files)) {
  f <- files[k]
  walk <- function(x) {
    if (!is.call(x)) return(invisible())
    if (identical(x[[1]], as.name("switch")) && length(x) >= 3) {
      subject <- paste(deparse(x[[2]]), collapse = "")
      if (grepl("code$", subject)) {
        args <- as.list(x)[-(1:2)]
        nm <- names(args)
        for (i in seq_along(args)) {
          if (is.null(nm) || !nzchar(nm[i]) || identical(args[[i]], quote(expr = ))) next
          add_messages(nm[i], f, "switch", strings_in(args[[i]]))
        }
      }
    }
    if (identical(x[[1]], as.name("if"))) {
      for (cd in codes_tested(x[[2]])) add_messages(cd, f, "if", strings_in(x[[3]]))
    }
    xs <- as.list(x)[-1]; for (i in seq_along(xs)) if (is.call(xs[[i]])) walk(xs[[i]])
  }
  for (e in exprs_of[[k]]) walk(e)
}
messages <- unique(do.call(rbind, messages))

# 3. The catalog: one entry per code
codes <- unique(rbind(raised[c("kind", "code")],
                      data.frame(kind = "layer", code = setdiff(unique(messages$code), raised$code))))
codes <- codes[order(match(codes$kind, c("rejection", "note", "layer")), codes$code), ]
key <- paste(codes$kind, codes$code)
if (any(duplicated(codes$code)))
  message("Codes raised both as a rejection and as a note: ",
          paste(unique(codes$code[duplicated(codes$code)]), collapse = ", "))
entries <- lapply(seq_len(nrow(codes)), function(i) {
  k <- codes$kind[i]; cd <- codes$code[i]
  r <- raised[raised$code == cd & (k == "layer" | raised$kind == k), ]
  m <- messages[messages$code == cd, ]
  list(code = cd, kind = k,
       raised_in = if (nrow(r)) unname(apply(r, 1, function(z) sprintf("%s:%s", z[["file"]], trimws(z[["line"]])))) else list(),
       analyses = sort(unique(c(vapply(r$file, analysis_of, ""), vapply(m$file, analysis_of, "")))),
       messages = if (nrow(m)) unname(unique(m$text)) else list(),
       message_in = sort(unique(m$file)))
})
names(entries) <- key
catalog <- list(
  generated_by = "manual/messages/generate_catalog.R",
  source_files = length(files),
  counts = list(rejection = sum(codes$kind == "rejection"), note = sum(codes$kind == "note"),
                layer = sum(codes$kind == "layer"),
                without_message = sum(vapply(entries, function(e) length(e$messages) == 0, NA)),
                dynamic_calls = nrow(dynamic)),
  dynamic = if (nrow(dynamic)) unname(apply(dynamic, 1, function(z) sprintf("%s %s:%s", z[["kind"]], z[["file"]], trimws(z[["line"]])))) else list(),
  codes = unname(entries))
writeLines(jsonlite::toJSON(catalog, auto_unbox = TRUE, pretty = TRUE), "manual/messages/catalog.json", useBytes = TRUE)

# 4. The explanations: add an empty entry for each new code, keep the rest
ex_file <- "manual/messages/explanations.yaml"
ex <- if (file.exists(ex_file)) yaml::read_yaml(ex_file) else list()
if (is.null(ex)) ex <- list()
# read_yaml() simplifies a one-item list to a scalar; keep each shown item's
# slots and analyses as lists, so that a run that adds nothing rewrites the
# file byte for byte (D5a)
for (k in names(ex)) for (i in seq_along(ex[[k]]$shown)) for (fld in c("slots", "analyses"))
  if (!is.null(ex[[k]]$shown[[i]][[fld]])) ex[[k]]$shown[[i]][[fld]] <- as.list(ex[[k]]$shown[[i]][[fld]])
new <- setdiff(key, names(ex))
for (k in new) ex[[k]] <- list(explanation = "")
orphans <- setdiff(names(ex), key)
ex <- ex[c(key, orphans)]
header <- c("# explanations.yaml: the hand-written explanation of each message code, for",
            "# the manual's messages catalog (MANUAL_SPEC.md, MD-19). Keys are \"<kind> <code>\",",
            "# kind one of rejection, note or layer, as manual/messages/catalog.json gives them.",
            "# generate_catalog.R adds an empty entry for each new code and never changes an",
            "# explanation; the build fails on an empty explanation or an orphaned key.",
            "# A layer code's entry also says whether it stops the analysis: stops: yes or no.",
            "# An entry may also hold fix, a one-line fix, which the Quick Start Guide prints",
            "# under \"When something goes wrong\" (R/guide.R; MD-23).")
writeLines(c(header, yaml::as.yaml(ex, indent.mapping.sequence = TRUE)), ex_file, useBytes = TRUE)

cat(sprintf("Files read: %d. Codes: %d rejection, %d note, %d layer-only. Without a message: %d. Dynamic calls: %d.\n",
            length(files), catalog$counts$rejection, catalog$counts$note, catalog$counts$layer,
            catalog$counts$without_message, catalog$counts$dynamic_calls))
cat(sprintf("Explanations: %d entries, %d added, %d orphaned%s.\n", length(ex), length(new), length(orphans),
            if (length(orphans)) paste0(" (", paste(orphans, collapse = ", "), ")") else ""))
