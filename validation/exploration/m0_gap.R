# m0_gap.R (scratch, M0 part 1): jmv's multinomial logistic regression in jamovi 2.7.41
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
jmv_home <- "C:/Program Files/jamovi 2.7.41.0/Resources/modules/jmv"
y <- yaml::read_yaml(file.path(jmv_home, "jamovi-full.yaml"))
a <- Filter(function(x) identical(x$name, "logRegMulti"), y$analyses)[[1]]
cat("menu:", a$menuGroup, ">", a$menuSubgroup, ">", a$menuTitle, "\n")
cat("weightsSupport:", if (is.null(a$weightsSupport)) "(not set)" else a$weightsSupport, "\n\n")
for (o in a$options) {
  o$description <- NULL
  cat(yaml::as.yaml(list(o)), sep = "")
}
cat("\n---- results ----\n")
show_items <- function(items, depth = 0) {
  for (r in items) {
    cat(strrep("  ", depth), r$name, " [", r$type, "] ", if (!is.null(r$title)) r$title else "",
        if (!is.null(r$visible)) paste0("  visible: ", r$visible) else "", "\n", sep = "")
    if (!is.null(r$columns)) for (cl in r$columns)
      cat(strrep("  ", depth + 1), "col ", cl$name, ": ", if (!is.null(cl$title)) cl$title else "",
          if (!is.null(cl$visible)) paste0("  visible: ", cl$visible) else "", "\n", sep = "")
    if (!is.null(r$items)) show_items(r$items, depth + 1)
    if (!is.null(r$template)) show_items(list(r$template), depth + 1)
  }
}
show_items(a$results)

cat("\n---- R code ----\n")
e <- new.env()
lazyLoad(file.path(jmv_home, "R/jmv/R/jmv"), envir = e)
cls <- e$logRegMultiClass
for (nm in names(cls$private_methods)) {
  cat("\n## private$", nm, "\n", sep = "")
  print(cls$private_methods[[nm]])
}
for (nm in names(cls$active)) {
  cat("\n## active$", nm, "\n", sep = "")
  print(cls$active[[nm]])
}
