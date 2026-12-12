# format.R: numbers and results tables as jamovi shows them by default
# (MANUAL_SPEC.md, Section 3.3), for the web book and the PDF. Sourced by
# setup.R.

# A number with a fixed number of decimals (3 by default) and a true minus
# sign (U+2212)
num <- function(x, digits = 3) {
  s <- formatC(x, format = "f", digits = digits)
  sub("^-", "\u2212", s)
}

# A column of numbers as jamovi's results tables show it by default: every
# value with the same number of decimals, enough to give the smallest
# nonzero absolute value three significant figures (an SE column of 0.0527
# and 0.0246, a t column of 18.16 and 4.70; checked against the D2
# screenshots), whole numbers without decimals, and a true minus sign.
# `digits` forces a number of decimals instead. NA gives "".
jmv_col <- function(x, digits = NULL) {
  out <- rep("", length(x))
  ok <- !is.na(x)
  if (!any(ok)) return(out)
  if (is.null(digits)) {
    nz <- abs(x[ok & x != 0])
    digits <- if (all(x[ok] == round(x[ok]))) 0 else
      if (!length(nz)) 3 else max(0, min(8, 2 - floor(log10(min(nz)))))
  }
  out[ok] <- sub("^-", "−", formatC(x[ok], format = "f", digits = digits))
  out
}

# One value formatted as it appears in its jamovi column: the value at
# position `i` of the column `x`, so that the text and the table agree
jmv <- function(x, i = 1, digits = NULL) jmv_col(x, digits)[i]

# A count with a thousands separator
count <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)

# A p-value: "< .001", or three decimals without the leading zero
pval <- function(p) ifelse(is.na(p), "", ifelse(p < .001, "< .001", sub("^0", "", formatC(p, format = "f", digits = 3))))

# The cells of a coefficient-style table (Coefficients, Odds Ratios, Average
# Marginal Effects and the like) from its results data frame, with the
# columns jamovi shows: Term, the estimate (titled `est`), SE, the test
# statistic (`stat`, "t" or "z"), p and the interval's Lower and Upper
rm_coef_cells <- function(df, stat = "t", est = "Estimate", ci = TRUE) {
  out <- data.frame(Term = df$term, check.names = FALSE, stringsAsFactors = FALSE)
  out[[est]] <- jmv_col(df$est)
  out$SE <- jmv_col(df$se)
  out[[stat]] <- jmv_col(df[[stat]])
  out$p <- pval(df$p)
  if (ci) {
    out$Lower <- jmv_col(df$lower)
    out$Upper <- jmv_col(df$upper)
  }
  out
}

# The output format of the render: "html", "typst" or another Pandoc format
rm_format <- function() {
  to <- knitr::pandoc_to()
  if (is.null(to)) "html" else sub("[+-].*$", "", to)
}

# A results table, in the manual's one rule for both formats: natural width,
# left-aligned, its caption above, three horizontal rules (manual.scss and
# rm-table in rm-header.typ). `df` holds the cells already formatted as text;
# the first column is left-aligned and the others right-aligned, as in
# jamovi. Call it from a chunk with `results: asis`.
# `left` (D3b) is the number of leading columns that are left-aligned, as
# jamovi aligns its label columns: 2 for a table whose first column names an
# outcome or an equation and whose second names the term. On the web the
# table sits in a region that scrolls sideways when the table is wider than
# the text column (manual.scss), so that it never runs under the page's
# contents list; the region is labeled with the caption and can take the
# keyboard focus, so that it can be scrolled without a mouse.
# D5b, from the axe check (tools/check_build.mjs): each region's label is
# unique on its page, a second table of the same caption labeled "<caption>
# (2)" and so on (landmark-unique; each chapter renders in its own R
# session, so the count starts again in each); and a header cell left blank,
# as jamovi leaves the label column's, holds the visually hidden text "Term"
# for screen readers (empty-table-header).
rm_table_labels <- new.env()
rm_table <- function(df, caption, left = 1) {
  align <- c(rep("l", left), rep("r", ncol(df) - left))
  fmt <- rm_format()
  if (fmt == "html") {
    n <- (if (is.null(rm_table_labels[[caption]])) 0 else rm_table_labels[[caption]]) + 1
    assign(caption, n, envir = rm_table_labels)
    label <- if (n == 1) caption else sprintf("%s (%d)", caption, n)
    cat(sprintf('<div class="rm-table-wrap" role="region" tabindex="0" aria-label="%s">',
                gsub('"', "&quot;", gsub("&", "&amp;", label, fixed = TRUE), fixed = TRUE)), sep = "\n")
    html <- knitr::kable(df, format = "html", caption = caption, align = align,
                         table.attr = 'class="rm-table"', escape = TRUE, row.names = FALSE)
    html <- gsub("(<th[^>]*>)[[:space:]]*(</th>)", '\\1<span class="visually-hidden">Term</span>\\2', html)
    cat(html, sep = "\n")
    cat("</div>", sep = "\n")
  } else if (fmt == "typst") {
    str <- function(x) paste0('"', gsub('"', '\\\\"', gsub("\\\\", "\\\\\\\\", x)), '"')
    cells <- as.vector(t(as.matrix(df)))
    cells[is.na(cells)] <- ""
    cat("```{=typst}",
        "#figure(kind: table, supplement: none, numbering: none, outlined: false,",
        sprintf("  caption: figure.caption(position: top)[#%s],", str(caption)),
        "  rm-table(",
        sprintf("    columns: %d,", ncol(df)),
        sprintf("    align: (%s),", paste(ifelse(align == "l", "left", "right"), collapse = ", ")),
        sprintf("    header: (%s,),", paste(str(names(df)), collapse = ", ")),
        sprintf("    rows: (%s,),", paste(str(cells), collapse = ", ")),
        "  ))",
        "```", sep = "\n")
  } else {
    cat(knitr::kable(df, caption = caption, align = align, row.names = FALSE), sep = "\n")
  }
  invisible(NULL)
}

# A p-value after the letter p in running text (D3c): "< .001", or "= " and
# three decimals without the leading zero, so that a reading says "p = .011"
# and "p < .001"
peq <- function(p) ifelse(is.na(p), "", ifelse(p < .001, "< .001", paste("=", pval(p))))
