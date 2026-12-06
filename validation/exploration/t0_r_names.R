# t0_r_names.R (exploration, Phase T0)
#
# The name check for the Tobit, truncated and interval regression analyses
# (TOBIT_SPEC.md, Section 0, f): for each candidate name, whether a CRAN
# package has that name (available.packages(), case-insensitive) and which
# packages export a function of that name (R-universe's search,
# https://r-universe.dev/api/search?q=exports:<name>, as COUNT_SPEC CD11 did
# in C4). It reads live databases, so it is not exactly reproducible; the
# run's date is written with the results.
# Run from the repository root with T0_OUT set:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/t0_r_names.R
# Writes  <T0_OUT>/t0_names.csv   name, CRAN package match, exporting packages
# Packages: jsonlite from the validation library.

source("validation/r_validation_lib.R")
validation_lib_use("t0_r_names.R", "jsonlite")
out <- Sys.getenv("T0_OUT")
stopifnot(nzchar(out), dir.exists(out))

cand <- c("tobit", "tobitreg", "censreg", "censoredreg", "censreg2", "truncreg", "truncnreg", "truncatedreg", "trunreg",
          "intreg", "intervalreg", "intreg2", "censnormreg", "tobreg")
ap <- tryCatch(rownames(available.packages(repos = "https://cloud.r-project.org")), error = function(e) character())
cat("CRAN packages listed:", length(ap), "\n")
rows <- lapply(cand, function(nm) {
  url <- sprintf("https://r-universe.dev/api/search?q=exports:%s&limit=100", nm)
  res <- tryCatch(jsonlite::fromJSON(url), error = function(e) list(error = conditionMessage(e)))
  pk <- if (!is.null(res$results) && length(res$results) && NROW(res$results)) paste(sort(unique(res$results$Package)), collapse = " ") else ""
  data.frame(name = nm, cran_package = paste(ap[tolower(ap) == tolower(nm)], collapse = " "),
             exported_by = pk, total = if (!is.null(res$total)) res$total else NA, error = if (!is.null(res$error)) res$error else "")
})
tab <- do.call(rbind, rows)
tab$checked <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
print(tab[, c("name", "cran_package", "total", "exported_by", "error")], row.names = FALSE, right = FALSE)
write.csv(tab, file.path(out, "t0_names.csv"), row.names = FALSE)
validation_lib_check("t0_r_names.R")
