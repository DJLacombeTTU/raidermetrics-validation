# cite.R: the citation of the module and of the manual's edition, for
# Appendix A (MANUAL_SPEC.md, Sections 3.5 and 4.4, MD-15). Sourced by the
# appendix after setup.R.
#
# rm_citation() reads the repository's CITATION.cff once that file exists
# (it is created in phase D5, and gains the DOI after the first DOI is
# minted, MD-15); until then it builds the same fields from DESCRIPTION
# (title, authors, version, URL) and jamovi/0000.yaml (the release date).
# It never reads or prints an email address. It returns a list: authors (a
# list of given and family names), title, version, date (YYYY-MM-DD), year,
# url, doi (NULL until CITATION.cff holds one) and source (the file read).

rm_citation <- function() {
  cff <- file.path(rm_repo, "CITATION.cff")
  if (file.exists(cff)) {
    y <- yaml::read_yaml(cff)
    authors <- lapply(y$authors, function(a) list(given = a[["given-names"]], family = a[["family-names"]]))
    # D5b: CITATION.cff holds the version of the coming release, and its
    # date-released only from release step 1, which sets DESCRIPTION's version
    # and jamovi/0000.yaml's date with it. Until then the date is 0000.yaml's,
    # and a CITATION.cff version ahead of DESCRIPTION's gives way to it (the
    # edition is the package's version); one behind it stops the render.
    # The build check (tools/check_build.R) reports the two versions.
    desc_version <- unname(read.dcf(file.path(rm_repo, "DESCRIPTION"), fields = "Version")[1, 1])
    version <- as.character(y$version)
    if (!identical(version, desc_version)) {
      if (utils::compareVersion(version, desc_version) < 0)
        stop("CITATION.cff's version ", version, " is older than DESCRIPTION's ", desc_version, ".")
      version <- desc_version
    }
    date <- if (is.null(y[["date-released"]])) as.character(yaml::read_yaml(file.path(rm_repo, "jamovi", "0000.yaml"))$date)
            else as.character(y[["date-released"]])
    out <- list(authors = authors, title = y$title, version = version, date = date,
                url = y[["repository-code"]], doi = y$doi, source = "CITATION.cff", cff_version = as.character(y$version))
  } else {
    dcf <- read.dcf(file.path(rm_repo, "DESCRIPTION"), fields = c("Package", "Title", "Version", "Authors@R", "URL"))
    people <- eval(parse(text = dcf[1, "Authors@R"]), list(person = utils::person, c = c), baseenv())
    people <- people[vapply(seq_along(people), function(i) "aut" %in% people[[i]]$role, TRUE)]
    authors <- lapply(seq_along(people), function(i) list(given = paste(people[[i]]$given, collapse = " "),
                                                          family = paste(people[[i]]$family, collapse = " ")))
    date <- as.character(yaml::read_yaml(file.path(rm_repo, "jamovi", "0000.yaml"))$date)
    out <- list(authors = authors, title = paste0(dcf[1, "Package"], ": ", dcf[1, "Title"]),
                version = unname(dcf[1, "Version"]), date = date, url = unname(strsplit(dcf[1, "URL"], ",\\s*")[[1]][1]), doi = NULL,
                source = "DESCRIPTION and jamovi/0000.yaml")
  }
  if (!grepl("^\\d{4}-\\d{2}-\\d{2}$", out$date)) stop("The release date '", out$date, "' is not YYYY-MM-DD.")
  out$year <- substr(out$date, 1, 4)
  out
}

# An author list in APA style: "Family, G." joined with commas and "&"
rm_apa_authors <- function(authors) {
  one <- vapply(authors, function(a) paste0(a$family, ", ",
                                            paste0(substr(strsplit(a$given, " ")[[1]], 1, 1), ".", collapse = " ")), "")
  if (length(one) == 1) one else paste0(paste(one[-length(one)], collapse = ", "), ", & ", one[length(one)])
}

# An author list for BibTeX: "Family, Given" joined with " and "
rm_bib_authors <- function(authors) {
  paste(vapply(authors, function(a) paste0(a$family, ", ", a$given), ""), collapse = " and ")
}
