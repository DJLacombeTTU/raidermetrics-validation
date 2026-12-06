# cran_search.R (exploration, F0 part 3): CRAN packages for fractional responses
# Exploration code (FRACTIONAL_SPEC.md, Section 2, "The fractional packages on
# CRAN"): written in jamovi_dev\f0_work on 2026-11-01 and added to the
# repository on 2026-11-02 unchanged. It queries CRAN's live package database,
# which changes daily, so it is not exactly reproducible: the spec cites the
# run of 2026-11-01 (25,623 packages, 34 hits). Base R only; needs the
# internet. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/cran_search.R
db <- tools::CRAN_package_db()
cat("CRAN packages:", nrow(db), "on", format(Sys.Date()), "\n")
txt <- paste(db$Title, db$Description)
pat <- "fractional (response|regression|outcome|logit|probit|dependent)|fractional-response|proportion(s)? (data|outcome|response)|Papke|quasi-binomial|quasibinomial|beta regression|zero-one inflated|0-1 inflated|ordered beta|bounded (outcome|response)"
hit <- grepl(pat, txt, ignore.case = TRUE)
out <- db[hit, c("Package", "Version", "Title")]
out <- out[!duplicated(out$Package), ]
print(out, row.names = FALSE, right = FALSE)
