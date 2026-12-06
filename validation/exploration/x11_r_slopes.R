# x11_r_slopes.R (exploration, phase X1 of version 1.1.0)
#
# INTERACTIONS_SPEC.md, Section 9.3, item 4 (the X1 prompt's Part 1, item 1):
# does marginaleffects::slopes() return the derivative with respect to x when
# the formula holds log(x) or asinh(x)? Each slope is checked, row by row and
# averaged, against its closed form, to 1e-8 relative:
#   identity link   d E(y)/dx = b / x              (log)
#                               b / sqrt(x^2 + 1)  (IHS)
#   logit link      the same times dlogis(eta)
# and, for the terms that combine (Section 2.1), log(x):z gives
# (b + b_xz z) / x, I(log(x)^2) gives 2 b2 log(x) / x. A derivative with
# respect to log(x) instead would differ from the closed form by the factor x,
# so the check also reports the ratio of slopes() to the closed form.
#
# slopes() differentiates numerically: dY/dX = (f(X + e/2) - f(X - e/2)) / e,
# with e = eps, by default 1e-4 times the range of the variable (its help
# page, marginaleffects 1.0.0). The script runs the default step and three
# smaller ones, and reports the largest relative difference of each.
#
# Data: drawn here, set.seed(11140101), n = 500: income log-normal (strictly
# positive), wealth with zeros and negatives, z normal.
# Run from the repository root with X11_OUT set to a folder outside the
# repository:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/x11_r_slopes.R
# Writes  <X11_OUT>/x11_r_slopes.csv  one row per model, variable and step:
#         the largest relative difference of the row-level slopes and of the
#         average slope from the closed form, the median ratio slopes() /
#         closed form, and the verdict at 1e-8.
# Packages: marginaleffects 1.0.0 (and its imports) from the validation
# library; stats from R's own library.

source("validation/r_validation_lib.R")
validation_lib_use("x11_r_slopes.R", c("marginaleffects"))
out <- Sys.getenv("X11_OUT")
stopifnot(nzchar(out), dir.exists(out))

set.seed(11140101)
n <- 500
income <- exp(rnorm(n, 3, 0.6))
wealth <- round(20 * rnorm(n, 0.3, 1), 2)
wealth[sample.int(n, 50)] <- 0
z <- rnorm(n)
eta_true <- -0.5 + 0.4 * log(income) - 0.05 * asinh(wealth) + 0.3 * z + 0.2 * log(income) * z
yb <- as.numeric(runif(n) < plogis(eta_true - mean(eta_true)))
yc <- 2 + 0.8 * log(income) + 0.3 * asinh(wealth) + 0.5 * z + rnorm(n)
d <- data.frame(yb, yc, income, wealth, z)
stopifnot(min(income) > 0, any(wealth < 0), any(wealth == 0))

rows <- list()
rel <- function(a, b) abs(a - b) / pmax(abs(b), 1e-300)
check <- function(model_name, fit, variable, closed) {
  rng <- diff(range(d[[variable]]))
  steps <- list(default = NULL, `1e-6 x range` = 1e-6 * rng, `1e-7 x range` = 1e-7 * rng, `1e-8 x range` = 1e-8 * rng)
  for (s in names(steps)) {
    sl <- if (is.null(steps[[s]])) marginaleffects::slopes(fit, variables = variable, vcov = FALSE)
          else marginaleffects::slopes(fit, variables = variable, vcov = FALSE, eps = steps[[s]])
    sl <- sl[order(sl$rowid), ]
    stopifnot(nrow(sl) == n)
    av <- marginaleffects::avg_slopes(fit, variables = variable, vcov = FALSE, eps = steps[[s]])$estimate
    rows[[length(rows) + 1]] <<- data.frame(
      model = model_name, variable = variable, step = s,
      max_rel_rows = max(rel(sl$estimate, closed)), rel_average = rel(av, mean(closed)),
      median_ratio = median(sl$estimate / closed),
      verdict = if (max(rel(sl$estimate, closed)) <= 1e-8 && rel(av, mean(closed)) <= 1e-8) "within 1e-8" else "outside 1e-8")
  }
}

# identity link
f1 <- lm(yc ~ log(income) + asinh(wealth) + z, data = d)
b <- coef(f1)
check("lm: log(income) + asinh(wealth) + z", f1, "income", rep(b[["log(income)"]], n) / income)
check("lm: log(income) + asinh(wealth) + z", f1, "wealth", rep(b[["asinh(wealth)"]], n) / sqrt(wealth^2 + 1))
# logit link
f2 <- glm(yb ~ log(income) + asinh(wealth) + z, family = binomial, data = d)
b <- coef(f2); g <- dlogis(predict(f2, type = "link"))
check("logit: log(income) + asinh(wealth) + z", f2, "income", g * b[["log(income)"]] / income)
check("logit: log(income) + asinh(wealth) + z", f2, "wealth", g * b[["asinh(wealth)"]] / sqrt(wealth^2 + 1))
# terms that combine: log(income) x z, and the square of log(income)
f3 <- glm(yb ~ log(income) * z + I(log(income)^2) + asinh(wealth), family = binomial, data = d)
b <- coef(f3); g <- dlogis(predict(f3, type = "link"))
check("logit: log(income) * z + I(log(income)^2) + asinh(wealth)", f3, "income",
      g * (b[["log(income)"]] + b[["log(income):z"]] * z + 2 * b[["I(log(income)^2)"]] * log(income)) / income)
check("logit: log(income) * z + I(log(income)^2) + asinh(wealth)", f3, "z", g * (b[["z"]] + b[["log(income):z"]] * log(income)))

res <- do.call(rbind, rows)
con <- file(file.path(out, "x11_r_slopes.csv"), open = "wb")
utils::write.csv(res, con, row.names = FALSE)
close(con)
options(width = 200)
print(res, row.names = FALSE, digits = 4)
validation_lib_check("x11_r_slopes.R")
