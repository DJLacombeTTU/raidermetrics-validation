# m0_gap2.R (scratch, M0 part 1): jmv logRegMulti results, reference-level rule, emmeans call
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
jmv_home <- "C:/Program Files/jamovi 2.7.41.0/Resources/modules/jmv"
y <- yaml::read_yaml(file.path(jmv_home, "jamovi-full.yaml"))
a <- Filter(function(x) identical(x$name, "logRegMulti"), y$analyses)[[1]]
cat("keys:", names(a), "\n")
res <- a$results
if (is.null(res)) res <- a$resultsDef
str(res, max.level = 1)
walk <- function(x, d = 0) {
  if (is.list(x) && !is.null(x$name) && !is.null(x$type)) {
    cat(strrep("  ", d), x$name, " [", x$type, "] ", if (!is.null(x$title)) x$title else "",
        if (!is.null(x$visible)) paste0("  visible: ", x$visible) else "", "\n", sep = "")
    if (!is.null(x$columns)) for (cl in x$columns)
      cat(strrep("  ", d + 1), "col ", cl$name, ": ", if (!is.null(cl$title)) cl$title else "",
          if (!is.null(cl$visible)) paste0("  visible: ", cl$visible) else "", "\n", sep = "")
  }
  if (is.list(x)) for (el in x[intersect(names(x), c("items", "template"))]) {
    if (!is.null(el$name)) walk(el, d + 1) else for (z in el) walk(z, d + 1)
  }
  if (is.list(x) && is.null(names(x))) for (z in x) walk(z, d)
}
walk(res)
e <- new.env()
lazyLoad(file.path(jmv_home, "R/jmv/R/jmv"), envir = e)
cat("\n## getReferenceLevels\n"); print(e$getReferenceLevels)
cls <- e$logRegMultiClass
cat("\n## .prepareEmmPlots\n"); print(cls$private_methods$.prepareEmmPlots)
cat("\nnnet version bundled: ", read.dcf(file.path(jmv_home, "R/nnet/DESCRIPTION"), "Version"), "\n")
