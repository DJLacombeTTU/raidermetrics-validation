# examples/syntax.R: the worked examples of Chapter 22 (Syntax mode and
# running the analyses in R) (MANUAL_SPEC.md, Section 5). Each piece of code
# is written once, as the text the chapter shows, and the chapter runs that
# same text, so that what is shown is what ran; the test suite runs it
# too (tests/testthat/test-manual-examples.R, phase D5).
#
#   csv_code      the CSV example (the package README's up to 1.4.1): the bundled Simulated binary data
#                 read from its CSV copy, the factors given jamovi's levels,
#                 and the call syntax mode writes for Binary Regression with
#                 every option at its default. The CSV is the copy in the
#                 validation repository's validation/data/ (read only); the
#                 code names the file alone, as a reader's working folder
#                 would hold it, and syntax_run() reads it from there.
#   factor_code   what factor() does to text levels.
#   formula_code  how jmvcore reads a formula of terms.
#   fit_code      an estimator and its row positions.

csv_code <- 'data <- read.csv("sim_binary.csv")
data$f1 <- factor(data$f1, levels = c("Low income", "Middle income", "High income"))
data$ybin_f <- factor(data$ybin_f, levels = c("No", "Yes"))
res <- raidermetrics::binreg(
    data = data,
    dep = ybin_f,
    eventLevel = NULL,
    covs = vars(x1, x2),
    factors = f1)
res$coefs$asDF'

factor_code <- 'levels(factor(c("Low income", "Middle income", "High income")))'

formula_code <- 'jmvcore::decomposeFormula(~ x1 * x2)
jmvcore::decomposeFormula(~ x1 + x2 + x1:x2 + I(x1^2))'

fit_code <- 'fit <- raidermetrics::binreg_fit(data, "ybin_f", c("x1", "x2"), "f1")
head(fit$positions)
names(fit)'

# Runs a piece of code in an environment of its own, with read.csv() reading
# the named file from the validation repository's data folder; returns the
# environment and the printed output of the code's last line
syntax_run <- function(code, env = new.env()) {
  env$read.csv <- function(file, ...) utils::read.csv(file.path(rm_repo, "validation", "data", file), ...)
  exprs <- parse(text = code)
  for (e in exprs[-length(exprs)]) eval(e, envir = env)
  out <- utils::capture.output(print(eval(exprs[[length(exprs)]], envir = env)))
  list(env = env, out = out)
}
