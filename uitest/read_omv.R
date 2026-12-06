# read_omv.R
#
# Read the data of a jamovi .omv file (a zip of metadata.json, xdata.json and
# data.bin) into a data frame, without jmvReadWrite: data.bin holds the
# columns one after another, Decimal as 8-byte doubles and Integer and Text
# as 4-byte integers (codes into the labels in xdata.json for Text, and for
# Integer columns with value labels). Missing values are NaN (Decimal) or
# INT_MIN, which readBin() already returns as NA. Nominal and Ordinal columns
# become factors with their labels in the stored order, as jamovi passes them
# to an analysis. Base R and jsonlite only.

read_omv <- function(path) {
  dir <- tempfile("omv-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(path, files = c("metadata.json", "xdata.json", "data.bin"), exdir = dir)
  meta <- jsonlite::fromJSON(file.path(dir, "metadata.json"), simplifyVector = FALSE)$dataSet
  xdata <- jsonlite::fromJSON(file.path(dir, "xdata.json"), simplifyVector = FALSE)
  n <- meta$rowCount
  con <- file(file.path(dir, "data.bin"), "rb")
  on.exit(close(con), add = TRUE)
  out <- list()
  for (f in meta$fields) {
    if (identical(f$dataType, "Decimal")) {
      x <- readBin(con, "double", n = n, size = 8, endian = "little")
      x[is.nan(x)] <- NA
    } else {
      x <- readBin(con, "integer", n = n, size = 4, endian = "little")
    }
    if (f$measureType %in% c("Nominal", "Ordinal") && length(xdata[[f$name]]$labels)) {
      labels <- xdata[[f$name]]$labels
      codes <- vapply(labels, function(l) as.integer(l[[1]]), integer(1))
      text <- vapply(labels, function(l) l[[2]], character(1))
      x <- factor(text[match(x, codes)], levels = text)
    }
    out[[f$name]] <- x
  }
  as.data.frame(out, check.names = FALSE, stringsAsFactors = FALSE)
}
