# 23a_r_brant_omitted.R
#
# The R reference for the Brant test when a predictor is omitted for
# collinearity (ORDINAL_SPEC.md, OD2): Brant's formula, script 23's
# brant_test(), on script 21's collinear model (y_ord on x1 x2 f1 x3, with
# x3 = x1 + x2 placed last), using the identified slopes. The aliased column
# is the one R's pivoted QR decomposition drops, as lm() would: x3. Stata's
# brant returns incorrect statistics on this model; its reference is the
# model refit without x3 (script 21a). It shares no code with the package.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/23a_r_brant_omitted.R
#
# Reads  validation/data/sim_ordinal.dta (written by script 20)
# Writes validation/reference/r_ordreg_brant_omitted.rds: a data frame (case,
#        data, model, link, se_type, weights, block, term, col, quantity,
#        value) with block brant (chi2, df and p for _all and each identified
#        term) and block omitted (the dropped column), and the package
#        versions in attr(, "versions"). An existing file is never
#        overwritten (CLAUDE.md, hard rule 1); RAIDERMETRICS_REF_DIR
#        redirects the output for a dry run outside the repository.
# Validation-only dependencies: those of script 23, whose functions it
# sources (and whose library check it runs).

ref <- new.env()
sys.source("validation/23_r_ordinal_reference.R", envir = ref)
target <- Sys.getenv("RAIDERMETRICS_REF_DIR", "validation/reference")
target <- file.path(target, "r_ordreg_brant_omitted.rds")
if (file.exists(target)) stop("Reference file exists and is never overwritten: ", target)

d <- ref$read_ordinal("validation/data/sim_ordinal.dta")
# The collinear design, x3 last; the identified columns are those R's pivoted
# QR keeps, with the intercept first as in brant_test()
X_full <- cbind(ref$design(d), x3 = d$x1 + d$x2)
q <- qr(cbind("_cons" = 1, X_full))
kept <- sort(q$pivot[seq_len(q$rank)])
dropped <- setdiff(colnames(X_full), colnames(cbind("_cons" = 1, X_full))[kept])
stopifnot(identical(dropped, "x3"))
cat("Identified columns:", paste(setdiff(colnames(X_full), dropped), collapse = ", "), "; dropped:", dropped, "\n")

# brant_test() takes its design from design(d): give it the identified columns
ref$design <- function(d) X_full[, setdiff(colnames(X_full), dropped), drop = FALSE]
bt <- ref$brant_test(d)
print(bt, digits = 15)

out <- rbind(ref$rows("brant", bt$term, "chi2", bt$chi2), ref$rows("brant", bt$term, "df", bt$df),
             ref$rows("brant", bt$term, "p", bt$p), ref$rows("omitted", dropped, "omitted", 1))
out <- cbind(case = "collinear", data = "ord", model = "po", link = "logit", se_type = "oim", weights = "none",
             out, stringsAsFactors = FALSE)
attr(out, "versions") <- ref$versions
validation_lib_check("Script 23a")
saveRDS(out, target)
cat("Wrote", target, "(", nrow(out), "rows ); versions:", paste(names(ref$versions), ref$versions, collapse = ", "), "\n")
