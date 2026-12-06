# m0_gap3.R (scratch, M0 part 1): jmv logRegMulti results classes (from the compiled .h.R)
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
jmv_home <- "C:/Program Files/jamovi 2.7.41.0/Resources/modules/jmv"
e <- new.env()
lazyLoad(file.path(jmv_home, "R/jmv/R/jmv"), envir = e)
nm <- grep("^logRegMulti", ls(e, all.names = TRUE), value = TRUE)
print(nm)
for (n in nm) {
  obj <- get(n, e)
  if (inherits(obj, "R6ClassGenerator") && !is.null(obj$public_methods$initialize)) {
    cat("\n####", n, "\n")
    print(body(obj$public_methods$initialize))
  }
}
cat("\n## logRegMulti() arguments\n"); print(formals(e$logRegMulti))
