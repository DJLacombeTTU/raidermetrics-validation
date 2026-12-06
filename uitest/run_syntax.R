# run_syntax.R
#
# Run the R call that jamovi's syntax mode shows, as a user would: the
# package loaded with pkgload::load_all() and the bundled data read into
# `data`, with any columns renamed as they were in jamovi. jmvcore is not
# attached: the call's vars() is not a function (no package defines it), and
# the analysis functions read it without evaluating it. Writes each results
# table (asDF) as JSON, at full precision, for the runner to compare with the
# expected values.
#
# Usage, from the repository root:
#   Rscript uitest/run_syntax.R <call.R> <data.omv> <renames.json> <out.json>

args <- commandArgs(trailingOnly = TRUE)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
source("uitest/read_omv.R")

data <- read_omv(args[2])
renames <- jsonlite::fromJSON(args[3])
for (from in names(renames)) names(data)[names(data) == from] <- renames[[from]]

call <- paste(readLines(args[1], encoding = "UTF-8", warn = FALSE), collapse = "\n")
res <- eval(parse(text = call, encoding = "UTF-8"))

tables <- list()
for (nm in c("modelFit", "coefs", "ame", "mem", "oddsRatios", "predMargins", "thresholds", "brantTest", "constraints",
              "rrr", "predTests", "combineTests", "outcomeSummary", "irr", "dispersion", "odTest", "gof", "freqTable",
              "zeroInflation", "censSummary", "boundSummary", "brackets", "scale", "meXb", "meYstar", "meE", "mePr", "meCompare",
              "panelSummary", "varComp", "unitMeans", "timeTable", "specTests",
              # 1.1.0's tables, and 1.2.0's (V7)
              "cme", "cmeDiff", "termTests", "varTests", "turningPoints",
              "hetTests", "vifTable", "resetTable", "normTable", "rocArea", "hlTest", "hlGroupsTable", "linkTest", "hetTest", "cmTest",
              "mpTable", "epTable", "genElas", "elXb", "elYstar", "elE", "elPr")) {
  el <- tryCatch(res[[nm]], error = function(e) NULL)
  if (!is.null(el) && inherits(el, "Table")) {
    df <- el$asDF
    df$.row <- rownames(df)
    tables[[nm]] <- df
  }
}
writeLines(jsonlite::toJSON(tables, digits = NA, na = "null", dataframe = "rows"), args[4], useBytes = TRUE)
cat("run_syntax.R: ran", nchar(call), "characters of syntax;", length(tables), "tables written\n")
