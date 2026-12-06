# m0_cran_probit.R (scratch, M0 part 3): CRAN packages that fit a multinomial probit
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
db <- tools::CRAN_package_db()
cat("CRAN package database:", nrow(db), "packages, read", format(Sys.time()), "\n")
txt <- paste(db$Title, db$Description)
hit <- grepl("multinomial probit|multinomial-probit|\\bMNP\\b|mprobit|multinomial.{0,40}probit|probit.{0,40}multinomial", txt, ignore.case = TRUE)
for (i in which(hit)) cat(sprintf("\n%s %s: %s\n  %s\n", db$Package[i], db$Version[i], gsub("\\s+", " ", db$Title[i]),
                                  substr(gsub("\\s+", " ", db$Description[i]), 1, 600)))
