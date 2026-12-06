# p0_r_names.R (exploration, Phase P0)
#
# The name check for the panel analyses (PANEL_SPEC.md, Section 0, PD8), as
# TOBIT_SPEC's TD7: for each candidate name, whether a CRAN package has that
# name (available.packages(), case-insensitive) and which packages export a
# function of that name (R-universe's search,
# https://r-universe.dev/api/search?q=exports:<name>). It reads live
# databases, so it is not exactly reproducible; the run's date is written
# with the results. R-universe's search is not exhaustive (TD7: it missed
# AER's tobit()).
# Run from the repository root with P0_OUT set:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/p0_r_names.R
# Writes  <P0_OUT>/p0_names.csv   name, CRAN package match, exporting packages
# Packages: jsonlite from the validation library.

source("validation/r_validation_lib.R")
validation_lib_use("p0_r_names.R", "jsonlite")
out <- Sys.getenv("P0_OUT")
stopifnot(nzchar(out), dir.exists(out))

cand <- c("panelreg", "panreg", "panelregression", "linpanel", "panellm", "plmreg", "xtreg", "xtlinreg",
          "fereg", "rereg", "fdreg", "bereg", "crereg", "fixedreg", "randomreg", "mundlak", "panelfit", "panelreg_fit",
          "panreg_fit", "pooledreg")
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
write.csv(tab, file.path(out, "p0_names.csv"), row.names = FALSE)
validation_lib_check("p0_r_names.R")
