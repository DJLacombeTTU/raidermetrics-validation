# make_fixtures.R
#
# Writes the UI suite's fixtures. uitest/fixtures/likert_text.csv (ORDINAL_SPEC
# Section 7, item 23): the outcome of data/sim_ordinal.omv as text labels
# (y_text, Strongly disagree to Strongly agree) with x1 and x2, so that
# jamovi imports y_text as a Text variable with its levels in alphabetical
# order. Numbers are written with 17 significant digits, so jamovi and R read
# the same doubles. Simulated data (CLAUDE.md, hard rule 4); never shipped
# (uitest/ is outside the module).
#
# Usage, from the repository root:
#   Rscript uitest/make_fixtures.R

source("uitest/read_omv.R")
d <- read_omv("data/sim_ordinal.omv")
out <- data.frame(y_text = as.character(d$y_ord_f),
                  x1 = sprintf("%.17g", d$x1), x2 = sprintf("%.17g", d$x2), stringsAsFactors = FALSE)
con <- file("uitest/fixtures/likert_text.csv", "wb")
utils::write.csv(out, con, row.names = FALSE, quote = 1)
close(con)
back <- utils::read.csv("uitest/fixtures/likert_text.csv", stringsAsFactors = FALSE)
stopifnot(identical(back$x1, d$x1), identical(back$x2, d$x2), identical(back$y_text, as.character(d$y_ord_f)))
cat("make_fixtures.R: wrote uitest/fixtures/likert_text.csv,", nrow(out), "rows; x1 and x2 read back identical\n")

# uitest/fixtures/mode_text.csv (MULTINOMIAL_SPEC Section 7, item 18): the
# outcome of data/sim_multinomial.omv as text (mode: Car, Bus, Train, Walk)
# with x1 and x2, so that jamovi imports mode as a Text variable with its
# levels in alphabetical order (Bus, Car, Train, Walk). f1 is left out: as
# text it too would be imported in alphabetical order.
m <- read_omv("data/sim_multinomial.omv")
out <- data.frame(mode = as.character(m$mode), x1 = sprintf("%.17g", m$x1), x2 = sprintf("%.17g", m$x2), stringsAsFactors = FALSE)
con <- file("uitest/fixtures/mode_text.csv", "wb")
utils::write.csv(out, con, row.names = FALSE, quote = 1)
close(con)
back <- utils::read.csv("uitest/fixtures/mode_text.csv", stringsAsFactors = FALSE)
stopifnot(identical(back$x1, m$x1), identical(back$x2, m$x2), identical(back$mode, as.character(m$mode)))
cat("make_fixtures.R: wrote uitest/fixtures/mode_text.csv,", nrow(out), "rows; x1 and x2 read back identical
")
