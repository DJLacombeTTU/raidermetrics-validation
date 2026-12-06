# x11_r_decompose.R (exploration, phase X1 of version 1.1.0)
#
# INTERACTIONS_SPEC.md, Section 16 (the X1 prompt's Part 1, item 8): what
# jmvcore 2.7.35's decomposeFormula() returns for the formulas a student or an
# R user may write for a Terms option, recorded for the README's warning. The
# generated analysis functions pass a formula for a Terms option through
# decomposeFormula() (INTERACTIONS_SPEC.md, Section 13.6). For each formula
# the script prints the terms that come back, and compares them with the terms
# R's own terms() expands the formula to (attr(terms(f), "term.labels")).
# composeFormula() of the result is printed too, since syntax mode writes the
# option back with it.
# Run from the repository root with X11_OUT set to a folder outside the
# repository:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/x11_r_decompose.R
# Writes  <X11_OUT>/x11_r_decompose.csv  one row per formula: the formula,
#         the terms decomposeFormula() returns, the terms R expands it to,
#         whether they are the same set, and composeFormula() of the result.
# Packages: jmvcore 2.7.35 from the main library (CLAUDE.md); stats from R's
# own library. No random numbers.

source("validation/r_validation_lib.R")
validation_lib_use("x11_r_decompose.R", character(0))
out <- Sys.getenv("X11_OUT")
stopifnot(nzchar(out), dir.exists(out))
stopifnot(as.character(packageVersion("jmvcore")) == "2.7.35")

forms <- list(
  ~ x1 * x2,
  ~ x1 + x2 + x1:x2,
  ~ x1:x2,
  ~ x1 * x2 * x3,
  ~ (x1 + x2 + x3)^2,
  ~ x1 * f1 + x2,
  ~ x1 + I(x1^2),
  ~ x1 + x1:x1,
  ~ x1 + x2 + x2:x1,
  ~ x1 + log(x2),
  ~ x1 + `my var` + x1:`my var`,
  ~ x1 * `my var`
)
fmt <- function(terms) paste(vapply(terms, function(t) paste(t, collapse = ":"), ""), collapse = " + ")
rows <- list()
for (f in forms) {
  dec <- jmvcore::decomposeFormula(f)
  r_terms <- attr(terms(f, keep.order = TRUE), "term.labels")
  # R's labels with the variables split, in canonical (sorted) order, as sets
  r_sets <- vapply(strsplit(gsub("`", "", r_terms), ":", fixed = TRUE), function(v) paste(sort(v), collapse = ":"), "")
  d_sets <- vapply(dec, function(v) paste(sort(v), collapse = ":"), "")
  comp <- tryCatch(paste(deparse(jmvcore::composeFormula(dec)), collapse = " "), error = function(e) paste("error:", conditionMessage(e)))
  rows[[length(rows) + 1]] <- data.frame(
    formula = paste(deparse(f), collapse = " "),
    decomposeFormula = fmt(dec),
    r_expands_to = paste(r_terms, collapse = " + "),
    same_terms = setequal(r_sets, d_sets) && length(r_sets) == length(d_sets),
    lost = paste(setdiff(r_sets, d_sets), collapse = " + "),
    composeFormula = comp)
}
res <- do.call(rbind, rows)
con <- file(file.path(out, "x11_r_decompose.csv"), open = "wb")
utils::write.csv(res, con, row.names = FALSE)
close(con)
options(width = 250)
print(res, row.names = FALSE, right = FALSE)
validation_lib_check("x11_r_decompose.R")
