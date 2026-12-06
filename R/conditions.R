# conditions.R
#
# Rejections and notes returned by the plain estimators. Both carry a code and
# data, never user-facing text: the jamovi layer turns codes into translated
# messages (CLAUDE.md, hard rule 6 and jamovi decisions).

# Signal a rejection: a data problem that prevents estimation. The condition
# has class "raidermetrics_reject", a `code`, and a `data` list.
rm_reject <- function(code, ...) {
  cond <- structure(
    class = c("raidermetrics_reject", "error", "condition"),
    list(message = paste0("raidermetrics: ", code), call = NULL, code = code, data = list(...))
  )
  stop(cond)
}

# A non-fatal note: a code and the data the message needs.
rm_note <- function(code, ...) {
  list(code = code, data = list(...))
}
