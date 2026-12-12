# R_EQUIVALENTS.md: the raidermetrics analyses in R

This file holds the R code that reproduces each raidermetrics analysis without the module, with R's own functions and packages (`lm()`, `glm()`, sandwich, lmtest, marginaleffects, ordinal, VGAM, plm and others), and how to run the module's own functions in R. Its sections were moved word for word from the package README in version 1.5.0, when the README became a short front page and the [raidermetrics Quick Start Guide](https://djlacombettu.github.io/raidermetrics/) and the [raidermetrics Reference Manual](https://djlacombettu.github.io/raidermetrics/reference/) took over its other sections; only the sentences about a private repository were removed. The test suite runs each block exactly as printed here, between its markers (`<!-- name:begin -->` and `<!-- name:end -->`), and checks that it reproduces the analysis's tables. Paths are relative to the root of this repository. Where the text names a section that is not in this file, such as "Zero-inflated models" or "How it was validated", it means the section of that name in the [README of release 1.4.1](https://github.com/DJLacombeTTU/raidermetrics-validation/blob/release-1.4.1/README.md), whose ground the two documents now cover.

## Contents

- [Running an analysis in R](#running-an-analysis-in-r): installing the package, copying the code from syntax mode, the data import, and saved values
- [Using the syntax in R](#using-the-syntax-in-r), with R code that reproduces each analysis without the module:
  - [linear regression](#linear-regression-in-r);
  - [binary regression](#binary-regression-in-r);
  - [ordered regression](#ordered-regression-in-r);
  - [multinomial regression](#multinomial-regression-in-r);
  - [fractional regression](#fractional-regression-in-base-r);
  - [count regression](#count-regression-in-base-r) and its [zero-inflated models](#zero-inflated-count-regression-in-base-r);
  - [Tobit and truncated regression](#tobit-and-truncated-regression-in-r);
  - [interval regression](#interval-regression-in-r);
  - [panel regression](#panel-regression-in-r).
- [Relation to R defaults](#relation-to-r-defaults): where R's usual functions give the same numbers and where they differ
- [For developers](#for-developers)

## Running an analysis in R

Every analysis also runs in R, from the code jamovi's syntax mode shows.

**1. Install the package.** It needs R 4.1 or later and two packages besides base R: `jmvcore` and `R6`, which bring `rlang`, `jsonlite` and `base64enc` with them.
- `remotes::install_github("DJLacombeTTU/raidermetrics")`, after `install.packages("remotes")` (more in the next section).

The checks below used jmvcore 2.7.35, the version jamovi 2.7.41 bundles. `install.packages()` gives CRAN's current jmvcore, which is newer and has not been checked with this module in R.

**2. Copy the code.** In jamovi, open the **⋮** application menu at the top right of the window and turn on **Syntax mode**. Each analysis then shows its R call above its results; select the call and copy it.

**3. Write the data import by hand.** The call analyzes a data frame named `data`, and syntax mode leaves out the step that loads it. Read the same data into `data`, and give every Nominal or Ordinal variable the factor levels jamovi shows, in jamovi's order: `factor()` alone sorts them alphabetically, which changes the reference level. An Ordinal variable becomes `factor(..., ordered = TRUE)`.

**A worked example.** It uses the bundled "Simulated binary data" as a CSV file:
- open it from jamovi's Data Library and export it as CSV, or take `validation/data/sim_binary.csv` from this repository, which holds the same data;
- its two text variables are Nominal, so both become factors;
- the call is what syntax mode shows for Binary Regression with `ybin_f` as the outcome, `x1` and `x2` as covariates, `f1` as a factor, and every other option at its default.

```r
data <- read.csv("sim_binary.csv")
data$f1 <- factor(data$f1, levels = c("Low income", "Middle income", "High income"))
data$ybin_f <- factor(data$ybin_f, levels = c("No", "Yes"))

raidermetrics::binreg(
    data = data,
    dep = ybin_f,
    eventLevel = NULL,
    covs = vars(x1, x2),
    factors = f1)
```

**The result:**
- **It prints the jamovi tables.** The Model Fit table gives N 2000 and log likelihood −1136.152, and the coefficient of x1 is 0.3398430 (SE 0.05170969).
- **Each table is also a data frame:** `res <- raidermetrics::binreg(...)`, then `res$coefs$asDF`.

**Saved values in R.** The Save options are not arguments of the R functions (jamovi's compiler leaves them out), so a call copied from syntax mode does not save columns. The values are in the result of the estimator behind each analysis: `fit$fitted` (and `fit$residuals` in Linear and Panel Regression), and `fit$positions`, the rows of the data they belong to. Rows outside the sample stay `NA`:

<!-- outputs-r:begin -->
```r
fit <- raidermetrics::ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1")
d$pred <- NA_real_
d$pred[fit$positions] <- fit$fitted
```
<!-- outputs-r:end -->

The estimators are `ols_fit()`, `binreg_fit()`, `fracreg_fit()`, `ordreg_fit()`, `mnreg_fit()`, `countreg_fit()`, `limreg_fit()` and `panelreg_fit()`. Ordered and Multinomial Regression's `fit$fitted` is a matrix with one column per category; Fractional Regression's residuals are `d$y[fit$positions] - fit$fitted`.

**How this is checked:** `tests/testthat/test-syntax-roundtrip.R` does this for all eleven analyses, in 72 settings:
- defaults with every optional table on, a weighted setting and a clustered one, and the zero-inflated count models;
- in each analysis, a setting with an interaction, a square, a log or IHS covariate, conditional effects at typed values with their differences, turning points and both tests (and in Linear and Panel Regression an IHS outcome);
- in each analysis, a setting with 1.2.0's tests, both plots with their tables of plotted values, and the elasticities;
- four settings with 1.3.0's options: terms in the inflation equation of each zero-inflated model, the score test with and without zero inflation, and varying terms in Ordered Regression;
- in each analysis, 1.2.0's plot setting right after a click on both **Open plotted values as data** buttons (`mpOpen = TRUE`, `epOpen = TRUE`): in R the call gives every table, with a Notice that the values open as data only in jamovi;
- each setting's code is generated as syntax mode generates it;
- that code runs in a fresh R library holding only raidermetrics, `jmvcore`, `R6` and their dependencies, on data read with `read.csv()`;
- every table must equal the module's own.

The next section has more on the calls: `vars()`, the arguments without defaults, and reading `.omv` files with `jmvReadWrite`.

## Using the syntax in R

In syntax mode (the **⋮** application menu at the top right of the jamovi window, then **Syntax mode**), jamovi shows the R call behind each analysis. Running that call in R, with the package installed and the data loaded as `data`, reproduces the jamovi results.

**Installing the package in R.** The package installs from GitHub:

```r
install.packages("remotes")
remotes::install_github("DJLacombeTTU/raidermetrics")
```

It also updates the packages the module depends on, `jmvcore` among them, to their current versions (in an interactive session it asks first). The module runs with jamovi's own `jmvcore`, so this does not affect jamovi; to keep an R library's packages as they are, add `upgrade = "never"`.

**Loading the data.** In R, read the same data you analyzed in jamovi into a data frame called `data`. The bundled datasets are installed with the package, and `jmvReadWrite` reads a jamovi `.omv` file with its factor levels in jamovi's order:

```r
install.packages("jmvReadWrite")
data <- jmvReadWrite::read_omv(system.file("data", "sim_binary.omv", package = "raidermetrics"))
```

A dataset read from a CSV file needs its factors set up by hand, because `read.csv()` reads text as character, and `factor()` sorts the levels alphabetically, which changes the reference level. For example, `data$f1 <- factor(data$f1, levels = c("Low income", "Middle income", "High income"))`.

**The calls.** For a binary logit with clustered standard errors and probability weights, syntax mode shows:

```r
raidermetrics::binreg(
    data = data,
    dep = ybin,
    eventLevel = NULL,
    covs = vars(x1, x2),
    factors = f1,
    seType = "cluster",
    cluster = cluster_id,
    weights = w)
```

for an ordered logit in which x2 varies across thresholds:

```r
data <- jmvReadWrite::read_omv(system.file("data", "sim_ordinal.omv", package = "raidermetrics"))
raidermetrics::ordreg(
    data = data,
    dep = y_ord,
    covs = vars(x1, x2),
    factors = f1,
    vary = x2,
    seType = "cluster",
    cluster = cluster_id,
    weights = w)
```

and for a Poisson regression with an exposure, at its defaults:

```r
data <- jmvReadWrite::read_omv(system.file("data", "sim_count.omv", package = "raidermetrics"))
raidermetrics::poissonreg(
    data = data,
    dep = late_payments,
    covs = vars(x1, x2),
    factors = f1,
    exposure = months_observed,
    seType = "robust")
```

The count analyses' calls always name `seType`, even at its default, because the two defaults differ: `"robust"` for `poissonreg()` and `"oim"` (model-based) for `nbreg()`. Tobit and truncated regression's calls always write the limits, which define the model, for example:

```r
data <- jmvReadWrite::read_omv(system.file("data", "sim_tobit.omv", package = "raidermetrics"))
raidermetrics::tobitreg(
    data = data,
    dep = contrib_pct,
    covs = vars(x1, x2),
    factors = f1,
    lowerOn = TRUE,
    lower = 0,
    upperOn = TRUE,
    upper = 15,
    meYstar = TRUE)
```

Four points matter when writing these calls by hand:

- **`vars()`** lists several variables. It is not a function of its own: no package defines it, and the analysis functions read it as part of the call without evaluating it. So the calls above run as shown, with no other package loaded, but `covs <- vars(x1, x2)` on a line of its own stops with "could not find function "vars"". Variable names can also be given as character vectors, `covs = c("x1", "x2")`. To pass a list built beforehand, unquote it with `!!`: after `covs <- c("x1", "x2")`, write `covs = !!covs`, because a plain `covs = covs` is read as a column named covs.
- **`eventLevel = NULL`** asks for the default event in `binreg()`. The argument has no default, so a call without it stops with "argument "eventLevel" is missing, with no default". To model the other level, name it: `eventLevel = "No"` with `dep = ybin_f`.
- **`vary =`** names the predictors that vary across thresholds in `ordreg()`. Each must also be in `covs` or `factors`, as in the call above; otherwise the call stops with a message saying so. Since 1.3.0, **`varyTerms =`** names the products and squares that vary, as a formula written like `modelTerms` (below), for example `varyTerms = ~ x1:x2`. Each must also be a term of `modelTerms`, and a main effect belongs in `vary`; otherwise the call stops with a message saying so.
- **`baseLevel = NULL`** asks for the default base outcome in `mnreg()`, as `eventLevel = NULL` does in `binreg()`: the argument has no default. To choose the base, name it: `baseLevel = "Train"` with `dep = mode`.

**Terms and transformations in syntax mode (1.1.0).** A model with terms shows them as a formula, and the transformations as a list, for example:

```r
raidermetrics::ols(
    data = data,
    dep = y,
    covs = vars(x1, x2),
    factors = f1,
    modelTerms = ~ x1 + x2 + f1 + x1:x2 + I(x1^2),
    transforms = list(
        list(
            var="x1",
            fn="none"),
        list(
            var="x2",
            fn="ihs")),
    cme = TRUE,
    cmeFocal = x1,
    cmeModerator = x2,
    cmeValues = "-1, 1")
```

A model of main effects with every transformation None writes neither argument, so its call is the same as in 1.0.0. **When you write `modelTerms` by hand, write every term out with `:`, and a square as `I(x^2)`:** `~ x1 + x2 + x1:x2`, not `~ x1*x2`. jmvcore's `decomposeFormula()`, which reads the formula, does not expand R's shorthand. On jmvcore 2.7.35:
- `~ x1*x2` becomes `x1 + x2`, and `~ x1*x2*x3` becomes `x1 + x2 + x3`: every interaction is silently lost;
- `~ x1*f1 + x2` loses its product the same way;
- `~ (x1 + x2 + x3)^2` becomes the three names `(x1`, `x2` and `x3)^2`: the analysis fits x2 alone, and leaves the other two out, each with a Notice such as "(x1 was left out: (x1 is not among the covariates or factors.";
- `~ x1 + x1:x1` is read as a square of x1, where R's own `terms()` would read it as x1.

The forms with `:` and `I(x1^2)` are kept as written. The analysis gives no message when a term is lost, so check the Coefficients table's rows.

**Diagnostics, plots and elasticities in syntax mode (1.2.0).** Each new option is an argument whose default is off, and syntax mode writes only those that are set. For Linear Regression with Breusch–Pagan's test, the variance inflation factors, the margins plot of x1 and ey/ex, it shows:

```r
raidermetrics::ols(
    data = data,
    dep = y,
    covs = vars(x1, x2),
    factors = f1,
    bpTest = TRUE,
    vif = TRUE,
    marginsPlot = TRUE,
    mpVar = x1,
    eyex = TRUE)
```

A call without the new options is the same as in 1.1.0. In R, the tests and the elasticities are tables like any other (`res$hetTests$asDF`, `res$genElas$asDF`). A plot's numbers are in its table of plotted values: add `mpTable = TRUE` and read `res$mpTable$asDF` (`epTable` for the effect plot). The bootstrap of the Tobit family's normality test restores R's random-number state when it ends, so running it does not change your own random stream.

**1.3.0's options in syntax mode.** The inflation equation's terms are a formula, `inflModelTerms`, written as `modelTerms` is, with `:` and `I(x^2)`; the varying terms of Ordered Regression are `varyTerms`; and the score test is `ziScore = TRUE`. For a zero-inflated negative binomial model with the product of x2 and w in the inflation equation, syntax mode shows:

```r
raidermetrics::nbreg(
    data = data,
    dep = late_payments_zi,
    covs = vars(x1, x2),
    factors = f1,
    exposure = months_observed,
    seType = "oim",
    zeroInflated = TRUE,
    inflCovs = vars(x2, w),
    inflFactors = f1,
    inflModelTerms = ~ x2 + w + f1 + x2:w,
    inflLink = "logit")
```

and for the score test of the README's example (under "Zero-inflated models"), with Zero-inflated model unchecked:

```r
raidermetrics::nbreg(
    data = data,
    dep = late_payments_zi,
    covs = vars(x1, x2),
    factors = f1,
    exposure = months_observed,
    seType = "oim",
    inflCovs = vars(x1, x2, w),
    inflFactors = f1,
    ziScore = TRUE)
```

An inflation equation of main effects writes no `inflModelTerms`, so a call without the new options is the same as in 1.2.1.

The result prints as the jamovi tables do. Each table is also available as a data frame, for example `res <- raidermetrics::binreg(...)`, then `res$coefs$asDF`.

### Linear regression in R

The code below reproduces Linear Regression's Coefficients and Model Fit tables for the bundled Simulated OLS data: `y` on `x1` and `x2`, with `f1` in Factors. Load the data first, as above, with `system.file("data", "sim_ols.omv", package = "raidermetrics")`, and set the three settings at the top to match the analysis. It uses `lm()` with the sandwich and lmtest packages (`install.packages(c("sandwich", "lmtest"))`), and names every setting those packages would otherwise take by default: `vcovCL()`'s adjustment, and the degrees of freedom of the $t$ tests, which are $G - 1$ with clustered standard errors (see "Relation to R defaults"). The $F$ test of the slopes is computed by hand with the same variance and degrees of freedom, because neither package computes it as the analysis does with clustered standard errors. Under probability weights the root MSE is rescaled by $\sqrt{N/W}$, as Stata reports it. One case differs: under Robust (HC3), a row with leverage 1 gives `vcovHC()` non-finite values where the analysis leaves the cells blank. The test suite runs this block exactly as printed here, for the four standard-error types unweighted and the two allowed with weights, at another confidence level, with missing values, with zero, negative and missing weights, with an Ordinal factor and with too few clusters for the $F$ test, and checks that it reproduces the analysis's tables ([`tests/testthat/test-ols-r-equivalent.R`](tests/testthat/test-ols-r-equivalent.R)).

<!-- r-equivalent-ols:begin -->
```r
# R equivalent: Linear Regression (Robust SE) with lm(), sandwich and lmtest,
# for the bundled data ("Simulated OLS data"), y on x1 and x2 with f1 in
# Factors. `data` is the data frame. Set the three settings to match the
# analysis.
library(sandwich)
library(lmtest)
se      <- "hc1"  # "classical", "hc1" (Robust (HC1)), "hc3" (Robust (HC3)) or "cluster" (Clustered (CR1))
weights <- FALSE  # TRUE: w in Probability Weights (with "hc1" or "cluster" only)
level   <- 0.95   # the confidence level

# Listwise deletion over the model's variables; the cluster variable counts
# only with clustered SEs, and zero and negative weights are dropped
used <- c("y", "x1", "x2", "f1", if (se == "cluster") "cluster_id", if (weights) "w")
d <- data[complete.cases(data[used]), ]
if (weights) d <- d[d$w > 0, ]
# Treatment contrasts, the first level present as the reference (an Ordinal
# factor too)
d$f1 <- factor(d$f1, ordered = FALSE)
fit <- if (weights) lm(y ~ x1 + x2 + f1, data = d, weights = w) else lm(y ~ x1 + x2 + f1, data = d)

# The variance and the degrees of freedom of the t tests: n - k, or G - 1
# with clustered SEs. vcovCL()'s type = "HC1" is Stata's
# G/(G - 1) x (n - 1)/(n - k)
V <- switch(se,
  classical = vcov(fit),
  hc1 = vcovHC(fit, type = "HC1"),
  hc3 = vcovHC(fit, type = "HC3"),
  cluster = vcovCL(fit, cluster = ~cluster_id, type = "HC1", cadjust = TRUE))
dfr <- if (se == "cluster") length(unique(d$cluster_id)) - 1 else fit$df.residual

# Coefficients: estimate, SE, t and p, and the confidence interval
coefs <- coeftest(fit, vcov. = V, df = dfr)
ci <- coefci(fit, vcov. = V, df = dfr, level = level)

# Model Fit: the Wald F test of the slopes with the same variance (blank
# when the variance is not of full rank, on its rank - 1 degrees of freedom,
# as Stata reports it), R2, adjusted R2 and the root MSE, rescaled by
# sqrt(N / sum of weights) under weights
s <- setdiff(names(which(!is.na(coef(fit)))), "(Intercept)")
full <- qr(V)$rank == ncol(V)
Fstat <- if (full) drop(coef(fit)[s] %*% solve(V[s, s], coef(fit)[s])) / length(s) else NA
df1 <- if (full) length(s) else max(qr(V)$rank - 1, 0)
modelTest <- c(F = Fstat, df1 = df1, df2 = dfr, p = pf(Fstat, df1, dfr, lower.tail = FALSE))
fitStats <- c(N = nobs(fit), R2 = summary(fit)$r.squared, adjR2 = summary(fit)$adj.r.squared,
              rootMSE = summary(fit)$sigma * if (weights) sqrt(nobs(fit) / sum(weights(fit))) else 1)
if (se == "cluster") fitStats["clusters"] <- length(unique(d$cluster_id))

coefs
ci
modelTest
fitStats
```
<!-- r-equivalent-ols:end -->

**Interactions and transformations.** The block below adds two examples, run after the block above with the same settings, and uses its `d`. The first fits `y ~ x1 * x2 + f1`. There the effect of `x1` is $b_{x1} + b_{x1:x2} x2$ (the chain rule). Its average over the rows is the AME of `x1`, and its value at chosen values of `x2` gives the conditional effects (Moderator values `-1 1`). Each is a linear combination $g'b$ of the coefficients, with standard error $\sqrt{g'Vg}$. The second example fits `y ~ asinh(x1) + x2 + f1`, with `x1` in the inverse hyperbolic sine (IHS). The effect of `x1` there is $b/\sqrt{1 + x1^2}$, averaged over the rows. The test suite runs both blocks for every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-ols-terms:begin -->
```r
# Interactions and transformations in Linear Regression, after the block
# above (its settings and d). Each effect is a linear combination g'b of the
# coefficients, with SE sqrt(g'Vg) and the t test on the fit's own degrees of
# freedom (G - 1 with clustered SEs)
vc <- function(f) switch(se,
  classical = vcov(f),
  hc1 = vcovHC(f, type = "HC1"),
  hc3 = vcovHC(f, type = "HC3"),
  cluster = vcovCL(f, cluster = ~cluster_id, type = "HC1", cadjust = TRUE))
lincom <- function(f, g) {
  df <- if (se == "cluster") length(unique(d$cluster_id)) - 1 else f$df.residual
  est <- sum(g * coef(f))
  s <- sqrt(drop(g %*% vc(f) %*% g))
  q <- qt((1 + level) / 2, df)
  c(est = est, se = s, t = est / s, p = 2 * pt(-abs(est / s), df), lower = est - q * s, upper = est + q * s)
}
wmean <- function(x) if (weights) weighted.mean(x, d$w) else mean(x)

# 1. An interaction. The effect of x1 is b_x1 + b_x1:x2 * x2: averaged over
# the rows, the AME; at x2 = -1 and 1, the conditional effects
fit1 <- if (weights) lm(y ~ x1 * x2 + f1, data = d, weights = w) else lm(y ~ x1 * x2 + f1, data = d)
g1 <- function(v) (names(coef(fit1)) == "x1") + v * (names(coef(fit1)) == "x1:x2")
ameInteraction <- lincom(fit1, g1(wmean(d$x2)))
cmeInteraction <- rbind(`x2 = -1` = lincom(fit1, g1(-1)), `x2 = 1` = lincom(fit1, g1(1)))

# 2. A transformation. With asinh(x1) in the model the effect of x1 is
# b / sqrt(1 + x1^2), averaged over the rows
fit2 <- if (weights) lm(y ~ asinh(x1) + x2 + f1, data = d, weights = w) else lm(y ~ asinh(x1) + x2 + f1, data = d)
ameTransformation <- lincom(fit2, (names(coef(fit2)) == "asinh(x1)") * wmean(1 / sqrt(1 + d$x1^2)))

ameInteraction
cmeInteraction
ameTransformation
```
<!-- r-equivalent-ols-terms:end -->

**Diagnostics (new in 1.2.0).** The block below, run after the first block above with the same settings, reproduces Linear Regression's diagnostic tests and the points of its normal Q-Q plot. Each test describes the fitted model, not the variance estimator, so none changes with the standard errors. With a log or IHS outcome, each is computed on the transformed regression, the model fitted. What each shows, and does not:
- **Breusch-Pagan** (Koenker's $nR^2$ form, on the fitted values or on the predictors) and **White's test** (on the predictors, their squares and their products) test whether the variance of the errors changes with the predictors. Robust and clustered standard errors are valid whether or not this test rejects.
- **Variance inflation factors.** Each VIF is how much collinearity inflates that coefficient's variance. No cutoff is a test. Products, squares and factor-by-covariate terms are correlated with their own main effects, so their VIFs are large by construction.
- **RESET** adds the 2nd to 4th powers of the standardized fitted values to the model and tests them together. It is a general check of functional form, not a test of any one alternative.
- **Skewness and kurtosis** (D'Agostino, Belanger and D'Agostino, with Royston's adjustment, as Stata's `sktest` computes it) and **Shapiro-Wilk** test whether the residuals look normal. In large samples, inference on the coefficients does not rely on normal errors.

Two departures from Stata. First, Stata refuses `estat hettest` after robust and clustered standard errors and `estat imtest` after clustered ones. The analysis shows both tests under every robust type, since their values do not depend on the standard errors, and leaves them blank under clustered standard errors, where the test's assumption of independent errors is denied. Second, Shapiro-Wilk is computed for any number of rows from 3, as Stata computes it, with a note outside 4 to 2,000 rows, the range of its normal approximation. R's `shapiro.test()` stops above 5,000 rows, so there the analysis uses Royston's algorithm, the one behind `shapiro.test()`. At 3 rows it gives the exact p-value, which Stata's `swilk` approximates, so the two differ there by about 1 part in 100,000. Under probability weights Breusch-Pagan, White, both normality tests and the Q-Q plot are blank, as Stata refuses them, and RESET is the robust Wald $F$ test that Stata's `estat ovtest` gives. The test suite runs this block for the four standard-error types unweighted and the two allowed with weights, and checks it against the analysis's own computations ([`tests/testthat/test-ols-r-equivalent.R`](tests/testthat/test-ols-r-equivalent.R)).

<!-- r-equivalent-ols-diag:begin -->
```r
# Diagnostics in Linear Regression (new in 1.2.0), after the first block
# above (its settings, d and fit). Clustered SEs leave Breusch-Pagan and
# White blank (NA); probability weights leave Breusch-Pagan, White, the
# normality tests and the Q-Q points blank, as Stata does
e <- residuals(fit)
n <- length(e)
X <- model.matrix(fit)[, -1, drop = FALSE]
wt <- if (weights) d$w else NULL
het <- !weights && se != "cluster"
chi2 <- function(stat, df) c(chi2 = unname(stat), df = unname(df), p = pchisq(unname(stat), unname(df), lower.tail = FALSE))
blank <- c(chi2 = NA, df = NA, p = NA)

# Breusch-Pagan, Koenker's n R^2 (studentize = TRUE), on the fitted values
# and on the predictors
d$yhat <- fitted(fit)
bpFitted <- if (het) with(bptest(fit, ~ yhat, data = d, studentize = TRUE), chi2(statistic, parameter)) else blank
bpRhs <- if (het) with(bptest(fit, studentize = TRUE), chi2(statistic, parameter)) else blank

# White: n R^2 of e^2 on the predictors, their squares and pairwise
# products (duplicates removed; lm() drops collinear columns), df its rank - 1
P <- do.call(cbind, lapply(seq_len(ncol(X)), function(i) X[, i] * X[, seq_len(i), drop = FALSE]))
Z <- cbind(X, P)
Z <- Z[, !duplicated(t(Z)), drop = FALSE]
aux <- lm(e^2 ~ Z)
white <- if (het) chi2(n * summary(aux)$r.squared, aux$rank - 1) else blank

# Variance inflation factors: 1 / (1 - R^2) of each column on the others,
# weighted as the fit
vif <- sapply(colnames(X), function(j) 1 / (1 - summary(lm(X[, j] ~ X[, colnames(X) != j], weights = wt))$r.squared))
meanVIF <- mean(vif)

# RESET: the 2nd to 4th powers of the standardized fitted values. Unweighted,
# lmtest's resettest(); under weights, the Wald F with the HC1 variance
z <- drop(scale(fitted(fit)))
fit4 <- lm(update(formula(fit), . ~ . + I(z^2) + I(z^3) + I(z^4)), data = d, weights = wt)
reset <- if (weights) {
  wtst <- waldtest(fit, fit4, vcov = vcovHC(fit4, type = "HC1"), test = "F")
  c(F = wtst$F[2], df1 = abs(wtst$Df[2]), df2 = fit4$df.residual, p = wtst$`Pr(>F)`[2])
} else {
  rt <- resettest(fit, power = 2:4, type = "fitted")
  c(F = unname(rt$statistic), df1 = unname(rt$parameter[1]), df2 = unname(rt$parameter[2]), p = rt$p.value)
}

# Skewness and kurtosis (n >= 8): D'Agostino, Belanger and D'Agostino's
# test with Royston's adjustment, from the formulas in Stata's manual,
# [R] sktest, "Methods and formulas"
sktest <- function(x) {
  n <- length(x)
  m <- function(r) mean((x - mean(x))^r)          # moments about the mean
  g1 <- m(3) / m(2)^1.5                           # skewness
  b2 <- m(4) / m(2)^2                             # kurtosis
  # skewness: Z1
  Y <- g1 * sqrt((n + 1) * (n + 3) / (6 * (n - 2)))
  B <- 3 * (n^2 + 27 * n - 70) * (n + 1) * (n + 3) / ((n - 2) * (n + 5) * (n + 7) * (n + 9))
  W2 <- sqrt(2 * (B - 1)) - 1
  Z1 <- asinh(Y / sqrt(2 / (W2 - 1))) / sqrt(log(W2) / 2)
  # kurtosis: Z2
  X <- (b2 - 3 * (n - 1) / (n + 1)) / sqrt(24 * n * (n - 2) * (n - 3) / ((n + 1)^2 * (n + 3) * (n + 5)))
  rb <- 6 * (n^2 - 5 * n + 2) / ((n + 7) * (n + 9)) * sqrt(6 * (n + 3) * (n + 5) / (n * (n - 2) * (n - 3)))
  A <- 6 + 8 / rb * (2 / rb + sqrt(1 + 4 / rb^2))
  Z2 <- (1 - 2 / (9 * A) - ((1 - 2 / A) / (1 + X * sqrt(2 / (A - 4))))^(1 / 3)) / sqrt(2 / (9 * A))
  # Royston's adjustment of K2 = Z1^2 + Z2^2
  Zc <- -qnorm(pchisq(Z1^2 + Z2^2, 2, lower.tail = FALSE))
  Zt <- 0.55 * n^0.2 - 0.21
  a1 <- (-5 + 3.46 * log(n)) * n^-1.37
  b1 <- 1 + (0.854 - 0.148 * log(n)) * n^-0.55
  k <- 2.13 / (1 - 2.37 * log(n))
  Z <- if (Zc < -1) Zc else if (Zc < Zt) a1 + b1 * Zc else a1 - k * Zt + (k + b1) * Zc
  chi2 <- -2 * pnorm(Z, lower.tail = FALSE, log.p = TRUE)
  c(pSkew = 2 * pnorm(-abs(Z1)), pKurt = 2 * pnorm(-abs(Z2)), chi2 = chi2, df = 2,
    p = pchisq(chi2, 2, lower.tail = FALSE))
}
skTest <- if (!weights) sktest(e) else c(pSkew = NA, pKurt = NA, chi2 = NA, df = NA, p = NA)

# Shapiro-Wilk: W, z = -qnorm(p) and p (shapiro.test() takes 3 to 5,000 rows)
sw <- if (!weights) shapiro.test(e)
swTest <- if (!weights) c(W = unname(sw$statistic), z = -qnorm(sw$p.value), p = sw$p.value) else c(W = NA, z = NA, p = NA)

# The normal Q-Q points, as Stata's qnorm: the sorted residuals (y) against
# mean + SD qnorm(i / (n + 1)) (x)
qq <- if (!weights) data.frame(x = mean(e) + sd(e) * qnorm(seq_len(n) / (n + 1)), y = sort(e))

rbind(bpFitted, bpRhs, white)
vif
meanVIF
reset
skTest
swTest
```
<!-- r-equivalent-ols-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data. The margins plot: the prediction, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-ols-r-equivalent.R`](tests/testthat/test-ols-r-equivalent.R)).

<!-- r-equivalent-ols-grids:begin -->
```r
# The plots' grids in Linear Regression (new in 1.2.0), after the blocks above
# (their settings, d, fit, lincom() and wmean()). Each value is a linear
# combination g'b of the coefficients
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
X0 <- function(dd) model.matrix(delete.response(terms(fit)), dd)
marginsGrid <- t(sapply(grid("x1"), function(g) lincom(fit, apply(X0(at("x1", g)), 2, wmean))))
effectGrid <- t(sapply(grid("x2"), function(g) lincom(fit, names(coef(fit)) == "x1")))
head(marginsGrid)
head(effectGrid)
```
<!-- r-equivalent-ols-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2` on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Where any prediction is at or below 0, the analysis leaves ey/ex and ey/dx blank and shows dy/ex; this block, like Stata's `margins` after `regress`, computes them anyway, so blanking them is a departure from Stata. A log or IHS outcome gives no general elasticities: they are in 1.1.0's Percentage Effects or Elasticities table. Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-ols-r-equivalent.R`](tests/testthat/test-ols-r-equivalent.R)).

<!-- r-equivalent-ols-elas:begin -->
```r
# Elasticities in Linear Regression (new in 1.2.0), after the blocks above
# (their settings, d, fit and vc())
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
ew <- if (weights) d$w else rep(1, nrow(d))
X0 <- function(dd) model.matrix(delete.response(terms(fit)), dd)
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X
  if (means) { X <- mrow(X, ew); D <- mrow(D, ew) }
  function(b) list(y = X %*% b, s = D %*% b)
}
elasticities <- elas_of(parts, coef(fit), vc(fit), c("x1", "x2"), ew)
elasticities
```
<!-- r-equivalent-ols-elas:end -->

### Binary regression in R

The code below reproduces every table of Binary Regression: Coefficients, Odds Ratios, Model Fit, Average Marginal Effects, Marginal Effects at the Means, Predictive Margins and Classification. It runs on the bundled Simulated binary data: `ybin` (1 is the event) on `x1` and `x2`, with `f1` in Factors. Load the data first, as above, with `system.file("data", "sim_binary.omv", package = "raidermetrics")`, and set the five settings at the top to match the analysis. It uses `glm()` with the sandwich, lmtest and marginaleffects packages (`install.packages(c("sandwich", "lmtest", "marginaleffects"))`). The rest is short base R where those packages do not match the analysis (see "Relation to R defaults"):
- **Probit's variance.** R's tools use the expected information, so the block computes the observed information by hand.
- **The log likelihood.** It is computed from the fitted probabilities: `logLik()` would count a probability weight as a number of trials.
- **The marginal effects at the means.** marginaleffects sets a factor to its most frequent level, where the analysis sets each level's indicator to its sample share.
- **Weighted fits.** They use the quasibinomial family, which gives the same estimates as binomial without its warning about non-integer counts.

**The one known difference: `glm()` does not detect separation.** The analysis leaves out a factor level that predicts the outcome perfectly, with its rows, and rejects a model in which covariates do. On such data `glm()` only warns that fitted probabilities are numerically 0 or 1, and reports estimates that do not exist.

The test suite runs this block exactly as printed here, for both links, every standard-error and weight case the analysis allows, another confidence level and cutoff, missing values, zero, negative and missing weights, an Ordinal factor, and 10 and 3 clusters. It checks that the block reproduces the analysis's tables. It also checks the separation difference on both kinds of data ([`tests/testthat/test-binreg-r-equivalent.R`](tests/testthat/test-binreg-r-equivalent.R)).

<!-- r-equivalent-binreg:begin -->
```r
# R equivalent: Binary Regression (logit or probit) with glm(), sandwich,
# lmtest and marginaleffects, for the bundled data ("Simulated binary data"),
# ybin (1 = the event) on x1 and x2 with f1 in Factors. `data` is the data
# frame. Set the five settings to match the analysis.
library(sandwich)
library(lmtest)
library(marginaleffects)
link    <- "logit"  # "logit" or "probit"
se      <- "oim"    # "oim" (Model-based), "robust" or "cluster" (Clustered)
weights <- FALSE    # TRUE: w in Probability Weights (with "robust" or "cluster" only)
level   <- 0.95     # the confidence level
cutoff  <- 0.5      # the classification cutoff

# Listwise deletion over the model's variables; the cluster variable counts
# only with clustered SEs, and zero and negative weights are dropped
used <- c("ybin", "x1", "x2", "f1", if (se == "cluster") "cluster_id", if (weights) "w")
d <- data[complete.cases(data[used]), ]
if (weights) d <- d[d$w > 0, ]
# Treatment contrasts, the first level present as the reference (an Ordinal
# factor too)
d$f1 <- factor(d$f1, ordered = FALSE)
d$wt <- if (weights) d$w else 1
n <- nrow(d)
G <- if (se == "cluster") length(unique(d$cluster_id)) else NA

# The fit, at the analysis's precision. With probability weights the
# quasibinomial family gives the same estimates as binomial without its
# warning about non-integer counts; glm()'s own variance and likelihood are
# not used under weights
fo <- ybin ~ x1 + x2 + f1
ctl <- glm.control(epsilon = 1e-14, maxit = 100)
fit <- if (weights) {
  glm(fo, family = quasibinomial(link), data = d, weights = wt, control = ctl)
} else {
  glm(fo, family = binomial(link), data = d, control = ctl)
}
# glm() stops on the relative change in the deviance, which moves with the
# square of the coefficients' error, so even epsilon = 1e-14 leaves them good
# only to about sqrt(1e-14) = 1e-7: alone, that fit left x2's clustered SE
# with 3 clusters 1.06e-6 (relative) from the analysis's. One more fit from
# its own estimates brings them to full precision
fit <- update(fit, start = coef(fit))
X <- model.matrix(fit)
b <- coef(fit)
eta <- drop(X %*% b)
y <- d$ybin
p <- fitted(fit)

# The variance (Model-based, Robust or Clustered). Logit: R's tools match the
# analysis, with Stata's n/(n - 1) for Robust. Probit: they use the expected
# information, so the observed information H and the rows' scores S are
# computed by hand, and V is H^-1 or the sandwich around it
if (link == "logit") {
  V <- switch(se,
    oim = vcov(fit),
    robust = vcovHC(fit, type = "HC0") * n / (n - 1),
    cluster = vcovCL(fit, cluster = ~cluster_id))
} else {
  m <- ifelse(y == 1, dnorm(eta) / pnorm(eta), -dnorm(eta) / pnorm(-eta))
  H <- crossprod(X * (d$wt * m * (eta + m)), X)
  S <- X * (d$wt * m)
  Hinv <- solve(H)
  V <- switch(se,
    oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv,
    cluster = G / (G - 1) * Hinv %*% crossprod(rowsum(S, d$cluster_id)) %*% Hinv)
}

# Coefficients (z tests under every SE type) and, for logit, Odds Ratios
coefs <- coeftest(fit, vcov. = V, df = Inf)
ci <- coefci(fit, vcov. = V, df = Inf, level = level)
oddsRatios <- if (link == "logit") {
  cbind(OR = exp(b), SE = exp(b) * coefs[, 2], z = coefs[, 3], p = coefs[, 4],
        lower = exp(ci[, 1]), upper = exp(ci[, 2]))
}

# Model Fit: the log (pseudo)likelihood and the intercept-only one, McFadden's
# R2, the test of the slopes (LR with Model-based SEs, Wald otherwise, blank
# when the variance is not of full rank, on its rank - 1 degrees of freedom),
# AIC, BIC and the AUC (not shown under weights)
ll <- sum(d$wt * (y * log(p) + (1 - y) * log(1 - p)))
ybar <- sum(d$wt * y) / sum(d$wt)
ll0 <- sum(d$wt) * (ybar * log(ybar) + (1 - ybar) * log(1 - ybar))
s <- setdiff(names(b), "(Intercept)")
full <- se == "oim" || qr(V)$rank == ncol(V)
chi2 <- if (se == "oim") 2 * (ll - ll0) else if (full) drop(b[s] %*% solve(V[s, s], b[s])) else NA
df <- if (full) length(s) else max(qr(V)$rank - 1, 0)
r <- rank(p)
n1 <- sum(y == 1)
auc <- (sum(r[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * (n - n1))
modelFit <- c(N = n, logLik = ll, pseudoR2 = 1 - ll / ll0, chi2 = chi2, df = df,
              p = pchisq(chi2, df, lower.tail = FALSE),
              AIC = if (weights) NA else AIC(fit), BIC = if (weights) NA else BIC(fit),
              AUC = if (weights) NA else auc, clusters = G)

# Average marginal effects (a factor level's: the change from the reference
# level) and predictive margins, with the same variance; weighted averages
# under weights
wts <- if (weights) "wt" else FALSE
ame <- avg_slopes(fit, newdata = d, vcov = V, conf_level = level, wts = wts)
predMargins <- avg_predictions(fit, newdata = d, variables = "f1", vcov = V, conf_level = level, wts = wts)

# Marginal effects at the means: every column at its (weighted) mean, so each
# of f1's indicators at its sample share; delta-method SEs
Fn <- if (link == "logit") plogis else pnorm
fn <- if (link == "logit") dlogis else dnorm
dfn <- if (link == "logit") function(e) dlogis(e) * (1 - 2 * plogis(e)) else function(e) -e * dnorm(e)
xbar <- colSums(X * d$wt) / sum(d$wt)
fcols <- grep("^f1", colnames(X), value = TRUE)
x0 <- replace(xbar, fcols, 0)
e0 <- sum(x0 * b)
est <- c(); J <- NULL
for (j in c("x1", "x2")) {
  e <- sum(xbar * b)
  est[j] <- fn(e) * b[[j]]
  J <- rbind(J, fn(e) * (names(b) == j) + b[[j]] * dfn(e) * xbar)
}
for (l in fcols) {
  xl <- replace(x0, l, 1)
  el <- sum(xl * b)
  est[l] <- Fn(el) - Fn(e0)
  J <- rbind(J, fn(el) * xl - fn(e0) * x0)
}
seM <- sqrt(diag(J %*% V %*% t(J)))
q <- qnorm((1 + level) / 2)
mem <- cbind(est = est, se = seM, z = est / seM, p = 2 * pnorm(-abs(est / seM)),
             lower = est - q * seM, upper = est + q * seM)

# Classification at the cutoff (not shown under weights), in percent
pred <- p >= cutoff
classCounts <- rbind(event = c(predEvent = sum(pred & y == 1), predNonEvent = sum(!pred & y == 1)),
                     nonEvent = c(sum(pred & y == 0), sum(!pred & y == 0)))
classStats <- 100 * c(sensitivity = classCounts[1, 1] / sum(classCounts[1, ]),
                      specificity = classCounts[2, 2] / sum(classCounts[2, ]),
                      ppv = classCounts[1, 1] / sum(classCounts[, 1]),
                      npv = classCounts[2, 2] / sum(classCounts[, 2]),
                      correct = (classCounts[1, 1] + classCounts[2, 2]) / n)

coefs
ci
oddsRatios
modelFit
ame
mem
predMargins
classCounts
classStats
```
<!-- r-equivalent-binreg:end -->

**Interactions and transformations.** The block below adds two examples, run after the block above with the same settings. It uses the block's `d`, `n`, `G`, `y`, `ctl` and the five settings. The first fits `ybin ~ x1 * f1 + x2`. The effect of `x1` on a row's probability is $f(\eta) \partial\eta/\partial x1$ (the chain rule), with $f$ the density of the link and $\partial\eta/\partial x1$ the coefficient of `x1` plus the product's coefficient at the row's level of `f1`. It is computed by hand from the design matrices. Averaged over the rows, it is the AME. With every row set to one level of `f1`, it is the conditional effect at that level. The second example fits `ybin ~ asinh(x1) + x2 + f1`, where the effect of `x1` is $f(\eta) b/\sqrt{1 + x1^2}$. Standard errors use the delta method with the block's variance. The gradient of each effect with respect to the coefficients is taken by central differences, which agree with the exact gradient far within the decision rule. The test suite runs both blocks for both links, every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-binreg-terms:begin -->
```r
# Interactions and transformations in Binary Regression, after the block above
# (its settings, d, n, G, y and ctl)
refit <- function(f) {
  m <- if (weights) {
    glm(f, family = quasibinomial(link), data = d, weights = wt, control = ctl)
  } else {
    glm(f, family = binomial(link), data = d, control = ctl)
  }
  update(m, start = coef(m))
}
# The variance of a fit, as the block above computes it
vc <- function(m) {
  if (link == "logit") return(switch(se,
    oim = vcov(m),
    robust = vcovHC(m, type = "HC0") * n / (n - 1),
    cluster = vcovCL(m, cluster = ~cluster_id)))
  Xm <- model.matrix(m)
  e <- drop(Xm %*% coef(m))
  r <- ifelse(y == 1, dnorm(e) / pnorm(e), -dnorm(e) / pnorm(-e))
  Hinv <- solve(crossprod(Xm * (d$wt * r * (e + r)), Xm))
  S <- Xm * (d$wt * r)
  switch(se,
    oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv,
    cluster = G / (G - 1) * Hinv %*% crossprod(rowsum(S, d$cluster_id)) %*% Hinv)
}
# The delta method: an effect g(b) with its SE from V, the gradient by
# central differences
delta <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k]))
  est <- g(b)
  s <- sqrt(drop(J %*% V %*% J))
  q <- qnorm((1 + level) / 2)
  c(est = est, se = s, z = est / s, p = 2 * pnorm(-abs(est / s)), lower = est - q * s, upper = est + q * s)
}
dens <- if (link == "logit") dlogis else dnorm

# 1. An interaction. On rows dd, the effect of x1 is dens(eta) times
# d eta / d x1, the change in the design per unit of x1 (x1 enters linearly)
# times b; averaged over the rows, the AME; with every row at one level of
# f1, the conditional effect at that level
fo1 <- ybin ~ x1 * f1 + x2
fit1 <- refit(fo1)
effect_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  function(b) weighted.mean(dens(drop(Xd %*% b)) * drop(D %*% b), d$wt)
}
ameInteraction <- delta(effect_x1(d), coef(fit1), vc(fit1))
cmeInteraction <- t(sapply(levels(d$f1), function(l)
  delta(effect_x1(transform(d, f1 = factor(l, levels = levels(d$f1)))), coef(fit1), vc(fit1))))

# 2. A transformation. With asinh(x1) in the model the effect of x1 is
# dens(eta) * b / sqrt(1 + x1^2), averaged over the rows
fit2 <- refit(ybin ~ asinh(x1) + x2 + f1)
X2 <- model.matrix(fit2)
ameTransformation <- delta(function(b) weighted.mean(dens(drop(X2 %*% b)) * b[["asinh(x1)"]] / sqrt(1 + d$x1^2), d$wt),
                           coef(fit2), vc(fit2))

ameInteraction
cmeInteraction
ameTransformation
```
<!-- r-equivalent-binreg-terms:end -->

**Diagnostics (new in 1.2.0).** The block below, run after the two blocks above with the same settings, reproduces Binary Regression's area under the ROC curve with its standard error, the Hosmer-Lemeshow test and the link test.
- **The ROC area.** Its standard error is DeLong, DeLong and Clarke-Pearson's, as Stata's `roctab` reports it, and its interval is clipped to [0, 1].
- **Hosmer-Lemeshow.** The rows are grouped by their predicted probability as Stata's `estat gof, group()` groups them, with tied predictions kept together. The result depends on the number of groups, and the test has low power: a large p-value is weak evidence of fit.
- **The link test** refits the model on its linear predictor and its square. A small p-value for the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. The analysis refits with its own standard errors and weights. Stata's `linktest` carries the weights but refits with model-based standard errors unless `vce()` is typed on it.

Under probability weights the ROC area and Hosmer-Lemeshow are blank (NA here), as Stata refuses them. The test suite runs this block for both links and every standard-error and weight case, and checks it against the analysis's own computations ([`tests/testthat/test-binreg-r-equivalent.R`](tests/testthat/test-binreg-r-equivalent.R)).

<!-- r-equivalent-binreg-diag:begin -->
```r
# Diagnostics in Binary Regression (new in 1.2.0), after the two blocks above
# (their settings, d, refit() and vc())
m0 <- refit(ybin ~ x1 + x2 + f1)
p <- fitted(m0)
yy <- d$ybin

# The ROC area (ties counted 1/2), DeLong's SE and the interval at the
# confidence level, clipped to [0, 1]
pa <- p[yy == 1]; pb <- p[yy == 0]
V10 <- sapply(pa, function(a) mean((pb < a) + 0.5 * (pb == a)))
V01 <- sapply(pb, function(b) mean((pa > b) + 0.5 * (pa == b)))
area <- mean(V10)
seA <- sqrt(var(V10) / length(pa) + var(V01) / length(pb))
qz <- qnorm((1 + level) / 2)
rocArea <- if (weights) c(area = NA, se = NA, lower = NA, upper = NA) else
  c(area = area, se = seA, lower = max(area - qz * seA, 0), upper = min(area + qz * seA, 1))

# Hosmer-Lemeshow, the groups as Stata's estat gof, group() forms them: cut
# at the percentiles of p at 100 k / G by the default definition in Stata's
# manual ([D] pctile, "Methods and formulas"; [R] estat gof), with tied
# predictions in one group and empty groups dropped
hosmer <- function(y, p, G = 10) {
  N <- length(p); ps <- sort(p)
  cuts <- sapply(seq_len(G - 1), function(k) {
    i <- (N * k) %/% G + 1                        # the first position past N k / G
    if ((N * k) %% G == 0) (ps[i - 1] + ps[i]) / 2 else ps[i]
  })
  group <- factor(findInterval(p, cuts, left.open = TRUE))
  O <- tapply(y, group, sum); E <- tapply(p, group, sum); n <- tapply(p, group, length)
  m <- nlevels(group)
  if (m < 3) return(c(chi2 = NA, df = NA, p = NA, groups = m))
  chi2 <- sum((O - E)^2 / (E * (1 - E / n)))
  c(chi2 = chi2, df = m - 2, p = pchisq(chi2, m - 2, lower.tail = FALSE), groups = m)
}
hlTest <- if (weights) c(chi2 = NA, df = NA, p = NA, groups = NA) else hosmer(yy, p, 10)

# The link test: the model refitted on [1, eta, eta^2], eta the linear
# predictor, with the same SE type and weights
d$hat <- predict(m0, type = "link"); d$hatsq <- d$hat^2
m1 <- refit(ybin ~ hat + hatsq)
b1 <- coef(m1)[c("hat", "hatsq")]; s1 <- sqrt(diag(vc(m1)))[c("hat", "hatsq")]
linkTest <- cbind(estimate = b1, se = s1, z = b1 / s1, p = 2 * pnorm(-abs(b1 / s1)))

rocArea
hlTest
linkTest
```
<!-- r-equivalent-binreg-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data. The margins plot: the predicted probability, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-binreg-r-equivalent.R`](tests/testthat/test-binreg-r-equivalent.R)).

<!-- r-equivalent-binreg-grids:begin -->
```r
# The plots' grids in Binary Regression (new in 1.2.0), after the blocks above
# (their settings, d, refit(), vc() and delta())
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
f0 <- ybin ~ x1 + x2 + f1
m0 <- refit(f0)
cdf <- if (link == "logit") plogis else pnorm
dens <- if (link == "logit") dlogis else dnorm
pred <- function(dd) { X <- model.matrix(f0, dd); function(b) weighted.mean(cdf(drop(X %*% b)), d$wt) }
eff <- function(dd) {
  X <- model.matrix(f0, dd); D <- model.matrix(f0, transform(dd, x1 = x1 + 1)) - X
  function(b) weighted.mean(dens(drop(X %*% b)) * drop(D %*% b), d$wt)
}
marginsGrid <- t(sapply(grid("x1"), function(g) delta(pred(at("x1", g)), coef(m0), vc(m0))))
effectGrid <- t(sapply(grid("x2"), function(g) delta(eff(at("x2", g)), coef(m0), vc(m0))))
head(marginsGrid)
head(effectGrid)
```
<!-- r-equivalent-binreg-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on the predicted probability, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-binreg-r-equivalent.R`](tests/testthat/test-binreg-r-equivalent.R)).

<!-- r-equivalent-binreg-elas:begin -->
```r
# Elasticities in Binary Regression (new in 1.2.0), after the blocks above
# (their settings, d, f0, m0, cdf, dens and vc())
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- model.matrix(f0, d); D <- model.matrix(f0, dv) - X
  if (means) { X <- mrow(X, d$wt); D <- mrow(D, d$wt) }
  function(b) { e <- drop(X %*% b); list(y = cbind(cdf(e)), s = cbind(dens(e) * drop(D %*% b))) }
}
elasticities <- elas_of(parts, coef(m0), vc(m0), c("x1", "x2"), d$wt)
elasticities
```
<!-- r-equivalent-binreg-elas:end -->

### Ordered regression in R

The blocks below reproduce every table of Ordered Regression, for the bundled Simulated ordinal data: `y_ord` (1 to 5) on `x1` and `x2`, with `f1` in Factors.
- Model Fit, Coefficients, Thresholds and Odds Ratios;
- Average Marginal Effects and Marginal Effects at the Means, for every category;
- Predictive Margins;
- the Brant test;
- with `x2` in Vary across thresholds, the Test of the Proportional Odds Constraints.

**To run them:**
1. Load the data first, as above, with `system.file("data", "sim_ordinal.omv", package = "raidermetrics")`.
2. Set the four settings in the first block and run it.
3. Run the proportional odds block, or the block with `x2` in Vary across thresholds.

They use ordinal's `clm()` with the sandwich, lmtest and marginaleffects packages (`install.packages(c("ordinal", "sandwich", "lmtest", "marginaleffects"))`). The rest is base R where those packages do not match the analysis (see "Relation to R defaults"):
- **The marginal effects at the means:** marginaleffects sets `f1` to its most frequent level, where the analysis sets each indicator to its sample share.
- **The Brant test:** written out, because `brant::brant()` differs from it in two ways.
  - Its binary logits are fitted at `glm()`'s default tolerance, which moves each term's statistic slightly.
  - It fills the lower off-diagonal blocks of the slopes' covariance without transposing them, which changes its overall statistic. On these data that is 11.174 against the analysis's 11.164.
- **With `x2` in Vary across thresholds:** `clm()`'s nominal coefficients of `x2` are minus the analysis's. `sandwich::estfun()` stops on them, and `marginaleffects::avg_slopes()` silently leaves `x2` out. So the scores, the marginal effects and the predictive margins are written out.
- **A text outcome:** R orders a text outcome's levels alphabetically, so the order must be set by hand to match the data's. The first block shows how for `y_ord_f`.

**The one known difference:** `clm()` does not detect a factor level whose rows all lie in the lowest, or the highest, category. The analysis leaves out the level and its rows. `clm()` warns that the Hessian is numerically singular, and reports a coefficient that does not exist.

The test suite runs these blocks exactly as printed here, and checks that they reproduce the analysis's tables:
- for both links and every standard-error and weight case the analysis allows, for both models;
- at another confidence level;
- with missing values; with zero, negative and missing weights;
- with an Ordinal factor; with 10 and 3 clusters;
- with a category that has no rows;
- with the text outcome.

It also checks the known difference ([`tests/testthat/test-ordreg-r-equivalent.R`](tests/testthat/test-ordreg-r-equivalent.R)).

<!-- r-equivalent-ordreg:begin -->
```r
# R equivalent: Ordered Regression (logit or probit) with ordinal's clm(),
# sandwich, lmtest, marginaleffects and base R, for the bundled data
# ("Simulated ordinal data"): y_ord on x1 and x2 with f1 in Factors. `data`
# is the data frame. Set the four settings to match the analysis, run this
# block, then the block of the model: proportional odds, or x2 in Vary across
# thresholds.
library(ordinal)
library(sandwich)
library(lmtest)
library(marginaleffects)
link    <- "logit"  # "logit" or "probit"
se      <- "oim"    # "oim" (Model-based), "robust" or "cluster" (Clustered)
weights <- FALSE    # TRUE: w in Probability Weights (with "robust" or "cluster" only)
level   <- 0.95     # the confidence level

# One complete-cases step over every variable the analysis uses (the cluster
# variable only with clustered SEs, the weight only when set), before any fit
# or margin; zero and negative weights are dropped
used <- c("y_ord", "x1", "x2", "f1", if (se == "cluster") "cluster_id", if (weights) "w")
d <- data[complete.cases(data[used]), ]
if (weights) d <- d[d$w > 0, ]
d$f1 <- factor(d$f1, ordered = FALSE)  # treatment contrasts, an Ordinal factor too
# The outcome's categories: a numeric outcome's codes in value order, a
# category with no rows dropped. R orders a text outcome's levels
# alphabetically, so give them in the data's order by hand, for example
# (with y_ord_f in place of y_ord in `used` above):
# d$y <- droplevels(factor(d$y_ord_f, levels = c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")))
d$y <- droplevels(factor(d$y_ord))
d$wt <- if (weights) d$w else 1
n <- nrow(d)
W <- sum(d$wt)
ncat <- nlevels(d$y)
G <- if (se == "cluster") length(unique(d$cluster_id)) else NA
X <- model.matrix(~ x1 + x2 + f1, data = d)[, -1]  # the design, without an intercept
xbar <- colSums(X * d$wt) / W                       # its (weighted) means
fcols <- grep("^f1", colnames(X), value = TRUE)     # f1's indicators
ctl <- clm.control(gradTol = 1e-12, relTol = 1e-12) # the analysis's precision

# The link's distribution function, density and the density's derivative
Fn <- if (link == "logit") plogis else pnorm
fn <- if (link == "logit") dlogis else dnorm
dfn <- if (link == "logit") function(e) dlogis(e) * (1 - 2 * plogis(e)) else function(e) -e * dnorm(e)

# The thresholds-only log likelihood, sum_j W_j ln(W_j / W)
Wj <- tapply(d$wt, d$y, sum)
ll0 <- sum(Wj * log(Wj / W))

# Model Fit: the log (pseudo)likelihood (clm's logLik() is sum w ln P),
# McFadden's R2, the test of the slopes (LR with Model-based SEs, Wald
# otherwise, blank when the variance is not of full rank), AIC and BIC (not
# shown under weights)
fit_stats <- function(fit, V, slopes) {
  ll <- as.numeric(logLik(fit))
  b <- coef(fit)[slopes]
  r <- qr(V)$rank
  full <- se == "oim" || r == ncol(V)
  chi2 <- if (se == "oim") 2 * (ll - ll0) else if (full) drop(b %*% solve(V[slopes, slopes], b)) else NA
  df <- if (full) length(slopes) else max(r - (ncat - 1), 0)
  c(N = n, logLik = ll, pseudoR2 = 1 - ll / ll0, chi2 = chi2, df = df,
    p = pchisq(chi2, df, lower.tail = FALSE), AIC = if (weights) NA else AIC(fit),
    BIC = if (weights) NA else BIC(fit), clusters = G)
}

# A table of estimates with delta-method SEs, z tests and CIs, from the
# estimates, their Jacobian in the parameters and the parameters' variance
delta_table <- function(est, jac, V, z = TRUE) {
  s <- sqrt(diag(jac %*% V %*% t(jac)))
  q <- qnorm((1 + level) / 2)
  out <- cbind(est = est, se = s, z = est / s, p = 2 * pnorm(-abs(est / s)), lower = est - q * s, upper = est + q * s)
  if (z) out else out[, c("est", "se", "lower", "upper")]
}

# The margins, from the model's lambda_j(x) = a_j(x)' theta, with
# P(y <= j) = F(lambda_j): lam(Xr, j) gives the rows' lambda_j (value) and
# its gradient in theta (A); slope(v, j) gives the gradient of
# d lambda_j / d x_v, which is linear in theta. Category j's probability is
# F(lambda_j) - F(lambda_(j-1)), with lambda_0 = -Inf and lambda_ncat = Inf.
prob_j <- function(lam, Xr, j) {
  up <- if (j < ncat) lam(Xr, j)
  lo <- if (j > 1) lam(Xr, j - 1)
  P <- (if (j < ncat) Fn(up$value) else 1) - (if (j > 1) Fn(lo$value) else 0)
  g <- (if (j < ncat) fn(up$value) * up$A else 0) - (if (j > 1) fn(lo$value) * lo$A else 0)
  list(P = P, grad = g)
}
# The effect of covariate v on category j's probability, and its gradient
eff_j <- function(lam, slope, theta, Xr, v, j) {
  part <- function(m) {
    if (m == 0 || m == ncat) return(list(E = 0, grad = 0))
    L <- lam(Xr, m)
    g <- slope(v, m)
    b <- sum(g * theta)
    list(E = fn(L$value) * b, grad = dfn(L$value) * b * L$A + outer(fn(L$value), g))
  }
  u <- part(j)
  l <- part(j - 1)
  list(E = u$E - l$E, grad = u$grad - l$grad)
}
# Average marginal effects (at_means = FALSE) or marginal effects at the
# means (TRUE): a covariate's derivative, a factor level's change from the
# reference level, for every category
margins <- function(lam, slope, theta, V, at_means) {
  Xa <- if (at_means) matrix(xbar, 1, dimnames = list(NULL, names(xbar))) else X
  wa <- if (at_means) 1 else d$wt / W
  avg <- function(v) if (is.matrix(v)) colSums(v * wa) else sum(v * wa)
  est <- c()
  jac <- NULL
  for (v in setdiff(colnames(X), fcols)) for (j in 1:ncat) {
    e <- eff_j(lam, slope, theta, Xa, v, j)
    est[paste(v, j)] <- avg(e$E)
    jac <- rbind(jac, avg(e$grad))
  }
  X0 <- Xa
  X0[, fcols] <- 0
  for (l in fcols) {
    Xl <- X0
    Xl[, l] <- 1
    for (j in 1:ncat) {
      a <- prob_j(lam, Xl, j)
      b <- prob_j(lam, X0, j)
      est[paste(l, j)] <- avg(a$P - b$P)
      jac <- rbind(jac, avg(a$grad - b$grad))
    }
  }
  delta_table(est, jac, V)
}
# Predictive margins: each category's average probability with every row set
# to each level of f1
pred_margins <- function(lam, V) {
  X0 <- X
  X0[, fcols] <- 0
  est <- c()
  jac <- NULL
  for (l in c(levels(d$f1)[1], fcols)) {
    Xl <- X0
    if (l %in% fcols) Xl[, l] <- 1
    for (j in 1:ncat) {
      a <- prob_j(lam, Xl, j)
      est[paste(sub("^f1", "", l), j)] <- sum(a$P * d$wt) / W
      jac <- rbind(jac, colSums(a$grad * d$wt) / W)
    }
  }
  delta_table(est, jac, V, z = FALSE)
}

# The Brant test, shown for logit with Model-based SEs, unweighted. It uses
# only the binary logits of y > j, not the ordered model, so both model
# blocks call it: the logits fitted to full precision (glm(), then once more
# from its own estimates, as in the binary analysis's block), and Brant's
# covariance of their slopes. brant::brant() fits the logits at glm()'s
# default tolerance and leaves the covariance's lower off-diagonal blocks
# untransposed, which changes its overall statistic
brant_test <- function() {
  Z <- cbind(1, X)
  k <- ncol(X)
  bfit <- lapply(1:(ncat - 1), function(m) {
    z <- as.integer(as.integer(d$y) > m)
    f <- glm(z ~ Z - 1, family = binomial, control = glm.control(epsilon = 1e-14, maxit = 100))
    update(f, start = coef(f))
  })
  Pi <- sapply(bfit, fitted)
  B <- unlist(lapply(bfit, function(f) coef(f)[-1]))
  Hinv <- lapply(1:(ncat - 1), function(m) solve(crossprod(Z * (Pi[, m] * (1 - Pi[, m])), Z)))
  Vb <- matrix(0, (ncat - 1) * k, (ncat - 1) * k)
  for (m in 1:(ncat - 1)) for (l in m:(ncat - 1)) {
    blk <- (Hinv[[m]] %*% crossprod(Z * (Pi[, l] * (1 - Pi[, m])), Z) %*% Hinv[[l]])[-1, -1]
    Vb[(m - 1) * k + 1:k, (l - 1) * k + 1:k] <- blk
    Vb[(l - 1) * k + 1:k, (m - 1) * k + 1:k] <- t(blk)
  }
  D <- do.call(rbind, lapply(2:(ncat - 1), function(j) {
    R <- matrix(0, k, (ncat - 1) * k)
    R[, 1:k] <- diag(k)
    R[, (j - 1) * k + 1:k] <- -diag(k)
    R
  }))
  wald <- function(R) {
    v <- R %*% B
    s <- drop(t(v) %*% solve(R %*% Vb %*% t(R), v))
    c(chi2 = s, df = nrow(R), p = pchisq(s, nrow(R), lower.tail = FALSE))
  }
  rbind(Overall = wald(D), t(sapply(setNames(1:k, colnames(X)), function(v) wald(D[seq(v, nrow(D), by = k), , drop = FALSE]))))
}
```

```r
# Proportional odds: clm()'s thresholds and slopes have the analysis's signs,
# P(y <= j) = F(threshold_j - x'b)
fit <- clm(y ~ x1 + x2 + f1, link = link, data = d, weights = wt, control = ctl)
theta <- coef(fit)
th <- names(fit$alpha)
sl <- names(fit$beta)

# The variance. Model-based: clm's Hessian is the observed information.
# Robust: sandwich() has no finite-sample factor; the analysis, as Stata,
# multiplies by n / (n - 1). Clustered: type = "HC0" with cadjust = TRUE is
# Stata's G / (G - 1), with no (n - 1) / (n - k) factor
V <- switch(se,
  oim = vcov(fit),
  robust = sandwich(fit) * n / (n - 1),
  cluster = vcovCL(fit, cluster = d$cluster_id, type = "HC0", cadjust = TRUE))

# Coefficients and Thresholds: z tests (df = Inf), whatever clm reports
ct <- coeftest(fit, vcov. = V, df = Inf)
ci <- coefci(fit, vcov. = V, df = Inf, level = level)
coefs <- cbind(ct[sl, , drop = FALSE], ci[sl, , drop = FALSE])
thresholds <- cbind(est = fit$alpha, se = ct[th, 2], ci[th, , drop = FALSE])
oddsRatios <- if (link == "logit") {
  cbind(OR = exp(fit$beta), SE = exp(fit$beta) * ct[sl, 2], z = ct[sl, 3], p = ct[sl, 4],
        lower = exp(ci[sl, 1]), upper = exp(ci[sl, 2]))
}
modelFit <- fit_stats(fit, V, sl)

# Average marginal effects and predictive margins, with the same variance and,
# under weights, weighted averages. marginaleffects' default derivative step
# is too coarse to match the analysis; Richardson's extrapolation is not
wts <- if (weights) "wt" else FALSE
ame <- avg_slopes(fit, newdata = d, vcov = V, conf_level = level, numderiv = "richardson", wts = wts)
predMargins <- avg_predictions(fit, newdata = d, variables = "f1", vcov = V, conf_level = level,
                               numderiv = "richardson", wts = wts)

# Marginal effects at the means (marginaleffects sets f1 to its most frequent
# level; the analysis sets each indicator to its share): lambda_j = a_j' theta
lam <- function(Xr, j) {
  A <- cbind(matrix(rep(seq_along(th) == j, each = nrow(Xr)), nrow(Xr)), -Xr[, sl, drop = FALSE])
  colnames(A) <- names(theta)
  list(value = drop(A %*% theta), A = A)
}
slope <- function(v, j) -(names(theta) == v)
mem <- margins(lam, slope, theta, V, at_means = TRUE)


# The Brant test (logit, Model-based, unweighted)
brant <- if (link == "logit" && se == "oim" && !weights) brant_test()

coefs
thresholds
oddsRatios
modelFit
ame
mem
predMargins
brant
```

```r
# x2 in Vary across thresholds (the generalized model): clm()'s nominal
# effects fit P(y <= j) = F(threshold_j + x2 d_j - x'b), so the analysis's
# coefficients of x2 are g_j = -d_j
fit <- clm(y ~ x1 + f1, nominal = ~ x2, link = link, data = d, weights = wt, control = ctl)
theta <- coef(fit)
nm <- names(theta)
ia <- grep("\\.\\(Intercept\\)$", nm)  # the thresholds
id <- grep("\\.x2$", nm)               # x2's d_j
ib <- setdiff(seq_along(nm), c(ia, id)) # the parallel slopes
lam <- function(Xr, j) {
  A <- matrix(0, nrow(Xr), length(theta), dimnames = list(NULL, nm))
  A[, ia[j]] <- 1
  A[, id[j]] <- Xr[, "x2"]
  A[, ib] <- -Xr[, nm[ib], drop = FALSE]
  list(value = drop(A %*% theta), A = A)
}
slope <- function(v, j) if (v == "x2") as.numeric(seq_along(nm) == id[j]) else -(nm == v)

# The variance. sandwich::estfun() does not handle nominal effects, so each
# row's score is written out: s_i = w_i (f(u) a_u - f(l) a_l) / P_i, at its
# own category's bounds. vcov() is the observed information's inverse, the
# bread; Robust multiplies by n / (n - 1) and Clustered by G / (G - 1), as
# the analysis does
S <- matrix(0, n, length(theta), dimnames = list(NULL, nm))
for (j in 1:ncat) {
  r <- as.integer(d$y) == j
  pj <- prob_j(lam, X[r, , drop = FALSE], j)
  S[r, ] <- pj$grad / pj$P
}
S <- S * d$wt
Bread <- vcov(fit)
V <- switch(se,
  oim = Bread,
  robust = n / (n - 1) * Bread %*% crossprod(S) %*% Bread,
  cluster = G / (G - 1) * Bread %*% crossprod(rowsum(S, d$cluster_id)) %*% Bread)
dimnames(V) <- list(nm, nm)

# Coefficients (the parallel slopes, then x2 at each threshold, sign turned
# to the analysis's), Thresholds and Odds Ratios: z tests and CIs
sgn <- ifelse(seq_along(nm) %in% id, -1, 1)
est <- sgn * theta
sev <- sqrt(diag(V))
q <- qnorm((1 + level) / 2)
ztab <- function(i) cbind(est = est[i], se = sev[i], z = est[i] / sev[i], p = 2 * pnorm(-abs(est[i] / sev[i])),
                          lower = est[i] - q * sev[i], upper = est[i] + q * sev[i])
coefs <- ztab(c(ib, id))
thresholds <- ztab(ia)[, c("est", "se", "lower", "upper")]
oddsRatios <- if (link == "logit") {
  z <- ztab(c(ib, id))
  cbind(OR = exp(z[, "est"]), SE = exp(z[, "est"]) * z[, "se"], z = z[, "z"], p = z[, "p"],
        lower = exp(z[, "lower"]), upper = exp(z[, "upper"]))
}
modelFit <- fit_stats(fit, V, nm[c(ib, id)])

# The test of the proportional odds constraints, g_1 = ... = g_(ncat-1): LR
# against the proportional odds fit with Model-based SEs, Wald on the
# contrasts g_j - g_1 otherwise (blank when their variance is not of full
# rank)
po <- clm(y ~ x1 + x2 + f1, link = link, data = d, weights = wt, control = ctl)
R <- t(sapply(2:(ncat - 1), function(j) (seq_along(nm) == id[j]) - (seq_along(nm) == id[1])))
qc <- nrow(R)
constraints <- if (se == "oim") {
  lr <- 2 * (as.numeric(logLik(fit)) - as.numeric(logLik(po)))
  c(chi2 = lr, df = qc, p = pchisq(lr, qc, lower.tail = FALSE))
} else {
  RV <- R %*% V %*% t(R)
  wd <- if (qr(RV)$rank < qc) NA else drop(t(R %*% theta) %*% solve(RV, R %*% theta))
  c(chi2 = wd, df = qc, p = pchisq(wd, qc, lower.tail = FALSE))
}

# Average marginal effects, marginal effects at the means and predictive
# margins, with delta-method SEs: marginaleffects leaves x2 out of a fit with
# nominal effects, so they are computed here
ame <- margins(lam, slope, theta, V, at_means = FALSE)
mem <- margins(lam, slope, theta, V, at_means = TRUE)
predMargins <- pred_margins(lam, V)


# The Brant test (logit, Model-based, unweighted)
brant <- if (link == "logit" && se == "oim" && !weights) brant_test()

coefs
thresholds
oddsRatios
modelFit
constraints
ame
mem
predMargins
brant
```
<!-- r-equivalent-ordreg:end -->

**Interactions and transformations.** The block below adds three examples, run after the first block above with the same settings: two for the proportional-odds model, and one with a product that varies across thresholds. It uses its `d`, `n`, `W`, `ncat`, `ctl`, `fn` and `level`. The first example fits `y ~ x1 * x2 + f1` with `clm()`. With $P(y \le j) = F(\alpha_j - \eta)$, the effect of `x1` on category $j$'s probability is $[f(\alpha_{j-1} - \eta) - f(\alpha_j - \eta)] \partial\eta/\partial x1$ (the chain rule), with $f(\alpha_0 - \eta) = f(\alpha_J - \eta) = 0$. Here $\partial\eta/\partial x1$ is the coefficient of `x1` plus the product's coefficient times `x2`. Averaged over the rows, it is the AME for each category. With every row's `x2` set to a value, it is the conditional effect there (Moderator values `-1 1`). The second example fits `y ~ asinh(x1) + x2 + f1`, where $\partial\eta/\partial x1 = b/\sqrt{1 + x1^2}$. The third (new in 1.3.0) lets the product `x1:x2` vary across thresholds, with `x1` and `x2` parallel, as Vary across thresholds (terms) does: `clm()` takes the product in its `nominal` formula, which puts its effect on each threshold, $P(y \le j) = F(\alpha_j + g_j x1 x2 - \eta)$, so the analysis's coefficient of the product at threshold $j$ is $-g_j$. The effect of `x1` on category $j$'s probability is then $f(\lambda_j) \partial\lambda_j/\partial x1 - f(\lambda_{j-1}) \partial\lambda_{j-1}/\partial x1$, with $\lambda_j = \alpha_j + g_j x1 x2 - \eta$ and $\partial\lambda_j/\partial x1 = g_j x2 - b_{x1}$. Standard errors use the delta method with the block's variance, the gradient taken by central differences. The test suite runs both blocks for both links, every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-ordreg-terms:begin -->
```r
# Interactions and transformations in the proportional-odds model, after the
# first block above (its settings, d, n, W, ncat, ctl and fn)
refit <- function(f) {
  m <- clm(f, link = link, data = d, weights = wt, control = ctl)
  V <- switch(se,
    oim = vcov(m),
    robust = sandwich(m) * n / (n - 1),
    cluster = vcovCL(m, cluster = d$cluster_id, type = "HC0", cadjust = TRUE))
  list(fit = m, theta = coef(m), V = V[names(coef(m)), names(coef(m))])
}
# The delta method: effects g(theta) with their SEs from V, the gradient by
# central differences
delta_se <- function(g, theta, V) {
  h <- 1e-6 * pmax(abs(theta), 1)
  J <- sapply(seq_along(theta), function(k)
    (g(theta + h[k] * (seq_along(theta) == k)) - g(theta - h[k] * (seq_along(theta) == k))) / (2 * h[k]))
  est <- g(theta)
  s <- sqrt(diag(J %*% V %*% t(J)))
  q <- qnorm((1 + level) / 2)
  cbind(est = est, se = s, z = est / s, p = 2 * pnorm(-abs(est / s)), lower = est - q * s, upper = est + q * s)
}
# Each category's effect, averaged over the rows, from the rows' linear
# predictor eta(beta) and d eta / d x1, dx(beta): category j's is
# f(alpha_(j-1) - eta) - f(alpha_j - eta) times dx
category_effects <- function(eta, dx) function(theta) {
  a <- theta[seq_len(ncat - 1)]
  beta <- theta[-seq_len(ncat - 1)]
  e <- eta(beta)
  dens <- cbind(0, sapply(a, function(aj) fn(aj - e)), 0)
  colSums((dens[, 1:ncat] - dens[, 2:(ncat + 1)]) * dx(beta) * d$wt) / W
}

# 1. An interaction. d eta / d x1 is the change in the design per unit of x1
# (x1 enters linearly) times beta; averaged over the rows, the AME; with every
# row's x2 at -1 or 1, the conditional effects there
fo1 <- y ~ x1 * x2 + f1
m1 <- refit(fo1)
effects_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)[, names(m1$fit$beta)]
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1))[, names(m1$fit$beta)] - Xd
  category_effects(function(beta) drop(Xd %*% beta), function(beta) drop(D %*% beta))
}
ameInteraction <- delta_se(effects_x1(d), m1$theta, m1$V)
cmeInteraction <- list(`x2 = -1` = delta_se(effects_x1(transform(d, x2 = -1)), m1$theta, m1$V),
                       `x2 = 1` = delta_se(effects_x1(transform(d, x2 = 1)), m1$theta, m1$V))

# 2. A transformation. With asinh(x1) in the model, d eta / d x1 is
# b / sqrt(1 + x1^2)
fo2 <- y ~ asinh(x1) + x2 + f1
m2 <- refit(fo2)
X2 <- model.matrix(fo2, d)[, names(m2$fit$beta)]
ameTransformation <- delta_se(category_effects(function(beta) drop(X2 %*% beta),
                                               function(beta) beta[["asinh(x1)"]] / sqrt(1 + d$x1^2)),
                              m2$theta, m2$V)

# 3. A product that varies across thresholds, x1 and x2 parallel. clm()'s
# nominal formula puts the product's effect on each threshold,
# P(y <= j) = F(alpha_j + g_j x1 x2 - eta), so the analysis's coefficient of
# the product at threshold j is -g_j; category j's probability is
# F(lambda_j) - F(lambda_(j-1)), and its derivative in x1 is
# f(lambda_j) (g_j x2 - b_x1) - f(lambda_(j-1)) (g_(j-1) x2 - b_x1)
m3 <- clm(y ~ x1 + x2 + f1, nominal = ~ x1:x2, link = link, data = d, weights = wt, control = ctl)
th3 <- coef(m3)
nm3 <- names(th3)
ia3 <- grep("\\.\\(Intercept\\)$", nm3)  # the thresholds
id3 <- grep("\\.x1:x2$", nm3)               # the product's g_j
ib3 <- setdiff(seq_along(nm3), c(ia3, id3))  # the parallel slopes
# The variance: sandwich::estfun() does not handle nominal effects, so each
# row's score is written out, as in the generalized model's block, from
# lambda_j and its gradient in theta
lam3 <- function(Xr, j) {
  A <- matrix(0, nrow(Xr), length(th3), dimnames = list(NULL, nm3))
  A[, ia3[j]] <- 1
  A[, id3[j]] <- Xr[, "x1"] * Xr[, "x2"]
  A[, ib3] <- -Xr[, nm3[ib3], drop = FALSE]
  list(value = drop(A %*% th3), A = A)
}
S3 <- matrix(0, n, length(th3), dimnames = list(NULL, nm3))
for (j in 1:ncat) {
  r <- as.integer(d$y) == j
  pj <- prob_j(lam3, X[r, , drop = FALSE], j)
  S3[r, ] <- pj$grad / pj$P
}
S3 <- S3 * d$wt
B3 <- vcov(m3)[nm3, nm3]
V3 <- switch(se,
  oim = B3,
  robust = n / (n - 1) * B3 %*% crossprod(S3) %*% B3,
  cluster = G / (G - 1) * B3 %*% crossprod(rowsum(S3, d$cluster_id)) %*% B3)
effects_vary <- function(dd) function(theta) {
  a <- theta[ia3]
  g <- theta[id3]
  beta <- theta[ib3]
  e <- drop(model.matrix(~ x1 + x2 + f1, dd)[, nm3[ib3]] %*% beta)
  dens <- cbind(0, sapply(seq_len(ncat - 1), function(j) fn(a[j] + g[j] * dd$x1 * dd$x2 - e) * (g[j] * dd$x2 - beta[["x1"]])), 0)
  colSums((dens[, 2:(ncat + 1)] - dens[, 1:ncat]) * d$wt) / W
}
ameVary <- delta_se(effects_vary(d), th3, V3)
cmeVary <- list(`x2 = -1` = delta_se(effects_vary(transform(d, x2 = -1)), th3, V3),
                `x2 = 1` = delta_se(effects_vary(transform(d, x2 = 1)), th3, V3))

ameInteraction
cmeInteraction
ameTransformation
ameVary
cmeVary
```
<!-- r-equivalent-ordreg-terms:end -->

**The link test (new in 1.2.0).** The block below, run after the blocks above with the same settings, refits the model on its linear predictor and its square, keeping its thresholds, with the same standard errors and weights. A small p-value for the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. The generalized ordered model (Vary across thresholds) has no link test, since it has a linear predictor per threshold. Ordered Regression has no other new test: a test of heteroskedastic or non-normal latent errors would need a model this release does not add. The test suite runs this block for both links and every standard-error and weight case ([`tests/testthat/test-ordreg-r-equivalent.R`](tests/testthat/test-ordreg-r-equivalent.R)).

<!-- r-equivalent-ordreg-diag:begin -->
```r
# The link test in Ordered Regression (new in 1.2.0), after the blocks above
# (their settings, d and refit())
m0 <- refit(y ~ x1 + x2 + f1)
Xo <- model.matrix(~ x1 + x2 + f1, data = d)[, names(m0$fit$beta), drop = FALSE]
d$hat <- drop(Xo %*% m0$fit$beta); d$hatsq <- d$hat^2
m1 <- refit(y ~ hat + hatsq)
b1 <- m1$theta[c("hat", "hatsq")]; s1 <- sqrt(diag(m1$V))[c("hat", "hatsq")]
linkTest <- cbind(estimate = b1, se = s1, z = b1 / s1, p = 2 * pnorm(-abs(b1 / s1)))
linkTest
```
<!-- r-equivalent-ordreg-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data, one curve per category. The margins plot: each category's probability, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-ordreg-r-equivalent.R`](tests/testthat/test-ordreg-r-equivalent.R)).

<!-- r-equivalent-ordreg-grids:begin -->
```r
# The plots' grids in Ordered Regression (new in 1.2.0), after the blocks
# above (their settings, d, W, ncat, Fn, fn, refit(), delta_se() and
# category_effects()); one column per category
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
m0 <- refit(y ~ x1 + x2 + f1)
X0 <- function(dd) model.matrix(~ x1 + x2 + f1, data = dd)[, names(m0$fit$beta), drop = FALSE]
pred <- function(dd) { X <- X0(dd); function(theta) {
  a <- theta[seq_len(ncat - 1)]; e <- drop(X %*% theta[-seq_len(ncat - 1)])
  cdf <- cbind(0, sapply(a, function(aj) Fn(aj - e)), 1)
  setNames(colSums((cdf[, 2:(ncat + 1)] - cdf[, 1:ncat]) * d$wt) / W, levels(d$y))
} }
eff <- function(dd) {
  X <- X0(dd); D <- X0(transform(dd, x1 = x1 + 1)) - X
  category_effects(function(beta) drop(X %*% beta), function(beta) drop(D %*% beta))
}
marginsGrid <- lapply(grid("x1"), function(g) delta_se(pred(at("x1", g)), m0$theta, m0$V))
effectGrid <- lapply(grid("x2"), function(g) delta_se(eff(at("x2", g)), m0$theta, m0$V))
marginsGrid[[1]]
effectGrid[[1]]
```
<!-- r-equivalent-ordreg-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on each category's probability, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-ordreg-r-equivalent.R`](tests/testthat/test-ordreg-r-equivalent.R)).

<!-- r-equivalent-ordreg-elas:begin -->
```r
# Elasticities in Ordered Regression (new in 1.2.0), after the blocks above
# (their settings, d, ncat, Fn, fn, m0 and X0()); one row per category
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X
  if (means) { X <- mrow(X, d$wt); D <- mrow(D, d$wt) }
  function(theta) {
    a <- c(-Inf, theta[seq_len(ncat - 1)], Inf)
    beta <- theta[-seq_len(ncat - 1)]
    e <- drop(X %*% beta); db <- drop(D %*% beta)
    u <- matrix(sapply(2:(ncat + 1), function(j) a[j] - e), nrow(X))
    l <- matrix(sapply(1:ncat, function(j) a[j] - e), nrow(X))
    list(y = Fn(u) - Fn(l), s = (fn(l) - fn(u)) * db)
  }
}
elasticities <- elas_of(parts, m0$theta, m0$V, c("x1", "x2"), d$wt, levels(d$y))
elasticities
```
<!-- r-equivalent-ordreg-elas:end -->

### Multinomial regression in R

The block below reproduces every table of Multinomial Regression with the logit link, for the bundled Simulated multinomial data: `mode` (Car, Bus, Train, Walk) on `x1` and `x2`, with `f1` in Factors.
- Model Fit, Coefficients and Relative Risk Ratios;
- Average Marginal Effects and Marginal Effects at the Means, for every outcome;
- Predictive Margins;
- the Tests of Each Predictor Across Outcomes and the Tests for Combining Outcomes.

**To run it:** load the data first, as above, with `system.file("data", "sim_multinomial.omv", package = "raidermetrics")`, set the four settings at the top, and run the block.

It uses nnet's `multinom()`, which comes with R, with the sandwich and marginaleffects packages (`install.packages(c("sandwich", "marginaleffects"))`). The rest is base R where those packages do not match the analysis (see "Relation to R defaults"):
- **The fit:** `multinom()` stops short of the maximum: about $5 \times 10^{-5}$ from it at its default tolerances, and on the weighted data still about $10^{-6}$ at the tightest, where a new search from its estimates does not move. One Newton step finishes it.
- **`model = TRUE`:** without it, sandwich's `estfun()` finds no weights in a `multinom()` fit, and the robust and clustered standard errors of a weighted fit are wrong, with no message.
- **The base outcome:** set with `relevel()`, because `multinom()` compares every category with the first level and R orders a text outcome's levels alphabetically. With Base outcome at None, the analysis's base is the first category present: for a text outcome the first level listed in jamovi, for a numeric outcome such as `mode_code` the smallest code (see "The default base outcome").
- **An Ordinal factor:** given treatment contrasts, as in the ordered regression block, because R gives an ordered factor polynomial contrasts.
- **The coefficients' $z$ tests:** written out, because lmtest's `coeftest()` does not take `multinom()`'s matrix of coefficients.
- **The marginal effects at the means:** marginaleffects sets `f1` to its most frequent level, where the analysis sets each indicator to its sample share.
- **The tests for combining outcomes:** with Model-based standard errors the test is a likelihood-ratio test against the model in which the two outcomes' slopes are equal, a constraint `multinom()` cannot impose. That model is the multinomial logit with the two outcomes merged into one category, split between them in fixed shares, so its log likelihood comes from a `multinom()` fit to the merged outcome. Otherwise the test is the Wald test of the two outcomes' slope contrasts (with the base outcome, of the other outcome's slopes).
- **The probit:** no R package fits the multinomial probit with independent errors by maximum likelihood, so there is no block for it ("Relation to R defaults").

**The one known difference:** `multinom()` does not detect separation. When the rows of a level of `f1` are all one outcome, it reports convergence code 0 with no warning. On the bundled data, with every High income row set to Bus, the level's coefficient for Bus is 23.4, and `vcov()` gives all three of the level's coefficients standard errors near zero (at most $2.4 \times 10^{-10}$). Those standard errors are near zero because `vcov()` inverts the nearly singular Hessian with a generalized inverse, which drops the direction that cannot be estimated (`solve()` of the same Hessian gives standard errors in the thousands). The analysis leaves out the level and its rows, with a warning. To spot separation in R, look for a coefficient far larger than the others with a standard error near zero, and check `table(d$f1, d$y)` for a level with no rows in some outcome.

The test suite runs this block exactly as printed here, and checks that it reproduces the analysis's tables:
- for every standard-error and weight case the analysis allows;
- at another confidence level;
- with missing values; with zero, negative and missing weights;
- with an Ordinal factor; with 10 and 3 clusters;
- with Train as the base outcome; with a category that has no rows;
- with a text outcome, and with the numeric outcome `mode_code`.

It also checks the known difference ([`tests/testthat/test-mnreg-r-equivalent.R`](tests/testthat/test-mnreg-r-equivalent.R)).

<!-- r-equivalent-mnreg:begin -->
```r
# R equivalent: Multinomial Regression (logit) with nnet's multinom(),
# sandwich, marginaleffects and base R, for the bundled data
# ("Simulated multinomial data"): mode on x1 and x2 with f1 in Factors.
# `data` is the data frame. Set the four settings to match the analysis and
# run the block. The multinomial probit has no R equivalent: no R package
# fits it by maximum likelihood.
library(nnet)
library(sandwich)
library(marginaleffects)
se      <- "oim"    # "oim" (Model-based), "robust" or "cluster" (Clustered)
weights <- FALSE    # TRUE: w in Probability Weights (with "robust" or "cluster" only)
level   <- 0.95     # the confidence level
base    <- "Car"    # the base outcome: the one chosen in Base outcome; at None, the first category

# One complete-cases step over every variable the analysis uses (the cluster
# variable only with clustered SEs, the weight only when set), before any fit
# or margin, the null model's included; zero and negative weights are dropped
used <- c("mode", "x1", "x2", "f1", if (se == "cluster") "cluster_id", if (weights) "w")
d <- data[complete.cases(data[used]), ]
if (weights) d <- d[d$w > 0, ]
d$f1 <- factor(d$f1, ordered = FALSE)  # treatment contrasts, an Ordinal factor too
# The outcome's categories with rows (a category with no rows is dropped),
# with the base set explicitly: multinom() compares every category with the
# first level, and R orders a text outcome's levels alphabetically. For a
# numeric outcome, such as mode_code, the analysis's base is its smallest
# code: base <- "1"
d$y <- relevel(droplevels(factor(d$mode)), ref = base)
d$wt <- if (weights) d$w else 1
n <- nrow(d)
W <- sum(d$wt)
J <- nlevels(d$y)
G <- if (se == "cluster") length(unique(d$cluster_id)) else NA

# The fit. multinom()'s default tolerances stop about 5e-5 from the maximum.
# model = TRUE keeps the weights in the fit's model frame: without it,
# sandwich's estfun() finds no weights and the robust and clustered SEs of a
# weighted fit are silently wrong. Its log likelihood is sum w ln P
mfit <- multinom(y ~ x1 + x2 + f1, data = d, weights = wt, model = TRUE, reltol = 1e-16, abstol = 1e-300,
                 maxit = 1000, trace = FALSE)
# Even at these tolerances its search stops about 1e-6 from the maximum on
# the weighted data, and a new search from there does not move. So one
# Newton step finishes it, with the logit's score sum_i w_i (y_ij - P_ij) x_i
# and information H_jm = sum_i w_i P_ij (1[j = m] - P_im) x_i x_i', and
# multinom() is rerun at the result with no iterations, so that every
# function below works from it
X <- model.matrix(~ x1 + x2 + f1, data = d)
k <- ncol(X)
P <- fitted(mfit)
score <- as.vector(crossprod(X, d$wt * (outer(d$y, levels(d$y), "==") - P))[, -1])
H <- matrix(0, (J - 1) * k, (J - 1) * k)
for (j in 2:J) for (m in 2:J) {
  H[(j - 2) * k + 1:k, (m - 2) * k + 1:k] <- crossprod(X * (d$wt * P[, j] * ((j == m) - P[, m])), X)
}
theta <- as.vector(t(coef(mfit))) + solve(H, score)  # by outcome, then term, as vcov() orders them
start <- as.vector(rbind(0, t(rbind(0, matrix(theta, ncol = k, byrow = TRUE)))))  # multinom()'s layout
fit <- update(mfit, Wts = start, maxit = 0)
nm <- colnames(vcov(fit))         # "Bus:(Intercept)", "Bus:x1", ...
terms <- colnames(coef(fit))      # "(Intercept)", "x1", "x2", "f1Middle income", ...
ll <- as.numeric(logLik(fit))

# The variance. Model-based: multinom's Hessian is the observed information.
# Robust: sandwich() has no finite-sample factor; the analysis, as Stata,
# multiplies by n / (n - 1). Clustered: type = "HC0" with cadjust = TRUE is
# Stata's G / (G - 1), with no (n - 1) / (n - k) factor
V <- switch(se,
  oim = vcov(fit),
  robust = sandwich(fit) * n / (n - 1),
  cluster = vcovCL(fit, cluster = d$cluster_id, type = "HC0", cadjust = TRUE))

# Coefficients and Relative Risk Ratios: z tests and normal CIs. lmtest's
# coeftest() does not take multinom()'s matrix of coefficients, so they are
# written out
sev <- sqrt(diag(V))
zq <- qnorm((1 + level) / 2)
coefs <- cbind(est = theta, se = sev, z = theta / sev, p = 2 * pnorm(-abs(theta / sev)),
               lower = theta - zq * sev, upper = theta + zq * sev)
rownames(coefs) <- nm
rrr <- cbind(RRR = exp(theta), SE = exp(theta) * sev, coefs[, c("z", "p")],
             lower = exp(coefs[, "lower"]), upper = exp(coefs[, "upper"]))

# A Wald test of R theta = 0, blank when R V R' is not of full rank
wald <- function(R) {
  RV <- R %*% V %*% t(R)
  if (qr(RV)$rank < nrow(R)) NA else drop(t(R %*% theta) %*% solve(RV, R %*% theta))
}
test_row <- function(chi2, df) c(chi2 = chi2, df = df, p = pchisq(chi2, df, lower.tail = FALSE))

# Model Fit: the null model's log likelihood is the closed form
# sum_j W_j ln(W_j / W), on the same rows; McFadden's R2; the test of every
# slope in every equation, LR with Model-based SEs, Wald otherwise (blank
# when the variance is not of full rank); AIC and BIC (not shown under
# weights)
Wj <- tapply(d$wt, d$y, sum)
ll0 <- sum(Wj * log(Wj / W))
slopes <- grep(":\\(Intercept\\)$", nm, invert = TRUE)
r <- qr(V)$rank
full <- se == "oim" || r == ncol(V)
chi2 <- if (se == "oim") 2 * (ll - ll0) else if (full) wald(diag(length(nm))[slopes, ]) else NA
q <- length(theta)
modelFit <- c(N = n, logLik = ll, pseudoR2 = 1 - ll / ll0,
              test_row(chi2, if (full) length(slopes) else max(r - (J - 1), 0)),
              AIC = if (weights) NA else -2 * ll + 2 * q, BIC = if (weights) NA else -2 * ll + q * log(n),
              clusters = G)

# Average marginal effects and predictive margins, with the same variance and,
# under weights, weighted averages. marginaleffects' default derivative step
# is too coarse to match the analysis; Richardson's extrapolation is not
wts <- if (weights) "wt" else FALSE
ame <- avg_slopes(fit, newdata = d, vcov = V, conf_level = level, numderiv = "richardson", wts = wts)
predMargins <- avg_predictions(fit, newdata = d, variables = "f1", vcov = V, conf_level = level,
                               numderiv = "richardson", wts = wts)

# Marginal effects at the means (marginaleffects sets f1 to its most frequent
# level; the analysis sets each indicator to its share), with delta-method
# SEs. B holds every outcome's coefficients, the base's zero. At a design row
# x, P_j = exp(x'b_j) / sum_m exp(x'b_m), dP_j/db_r = P_j (1[j = r] - P_r) x,
# and covariate v's effect is P_j (b_jv - sum_m P_m b_mv)
xbar <- colSums(X * d$wt) / W
fcols <- grep("^f1", terms, value = TRUE)
B <- rbind(0, coef(fit))
probs <- function(x) exp(drop(B %*% x)) / sum(exp(drop(B %*% x)))
dP <- function(x, p) do.call(cbind, lapply(2:J, function(r) outer(p * ((1:J == r) - p[r]), x)))
est <- c()
jac <- NULL
pbar <- probs(xbar)
for (v in setdiff(terms[-1], fcols)) {
  bb <- sum(pbar * B[, v])
  ev <- as.numeric(terms == v)
  inner <- do.call(cbind, lapply(2:J, function(r) {
    outer(pbar * ((1:J == r) - pbar[r]), ev) - outer(pbar * pbar[r] * (B[r, v] - bb), xbar)
  }))
  est[paste(v, levels(d$y))] <- pbar * (B[, v] - bb)
  jac <- rbind(jac, (B[, v] - bb) * dP(xbar, pbar) + inner)
}
x0 <- xbar
x0[fcols] <- 0
for (l in fcols) {
  x1 <- x0
  x1[l] <- 1
  est[paste(l, levels(d$y))] <- probs(x1) - probs(x0)
  jac <- rbind(jac, dP(x1, probs(x1)) - dP(x0, probs(x0)))
}
s <- sqrt(diag(jac %*% V %*% t(jac)))
mem <- cbind(est = est, se = s, z = est / s, p = 2 * pnorm(-abs(est / s)), lower = est - zq * s, upper = est + zq * s)

# Tests of each predictor across outcomes: LR against the fit without it
# with Model-based SEs, Wald on its coefficients in every equation otherwise
predTests <- t(sapply(c("x1", "x2", "f1"), function(v) {
  cols <- if (v == "f1") fcols else v
  idx <- which(sub("^[^:]*:", "", nm) %in% cols)
  chi2 <- if (se == "oim") {
    2 * (ll - as.numeric(logLik(update(mfit, as.formula(paste(". ~ . -", v))))))
  } else {
    wald(diag(length(nm))[idx, , drop = FALSE])
  }
  test_row(chi2, length(idx))
}))

# Tests for combining outcomes, every pair: their slopes equal (with the
# base, the other's slopes zero). With Model-based SEs, LR against the model
# with those slopes equal, which multinom() cannot fit directly. That model
# is exactly the multinomial logit with the two outcomes merged, times a
# constant split of the merged outcome between them, W_a / (W_a + W_b)
# and W_b / (W_a + W_b), so its log likelihood is the merged fit's plus that
# split's. Otherwise, Wald on the contrasts of the two outcomes' slopes
combineTests <- t(apply(combn(levels(d$y), 2), 2, function(ab) {
  a <- ab[1]
  b <- ab[2]
  chi2 <- if (se == "oim") {
    dm <- d
    dm$y <- droplevels(replace(d$y, d$y == b, a))
    Wa <- Wj[[a]]
    Wb <- Wj[[b]]
    llc <- as.numeric(logLik(update(mfit, data = dm))) +
      Wa * log(Wa / (Wa + Wb)) + Wb * log(Wb / (Wa + Wb))
    2 * (ll - llc)
  } else {
    wald(t(sapply(terms[-1], function(v) (nm == paste0(a, ":", v)) - (nm == paste0(b, ":", v)))))
  }
  test_row(chi2, length(terms) - 1)
}))
rownames(combineTests) <- apply(combn(levels(d$y), 2), 2, paste, collapse = " and ")

coefs
rrr
modelFit
ame
mem
predMargins
predTests
combineTests
```
<!-- r-equivalent-mnreg:end -->

**Interactions and transformations.** The block below adds two examples, run after the block above with the same settings. It uses its `d`, `n`, `W`, `J`, `G` and `level`. Each example refits the model with the block's own steps (`multinom()`, then one Newton step), for `y ~ x1 * x2 + f1` and for `y ~ asinh(x1) + x2 + f1`. With $P_j = \exp(\eta_j)/\sum_m \exp(\eta_m)$, the effect of `x1` on outcome $j$'s probability is $P_j (\partial\eta_j/\partial x1 - \sum_m P_m \partial\eta_m/\partial x1)$ (the chain rule). In the first model, $\partial\eta_m/\partial x1$ is outcome $m$'s coefficient of `x1` plus its product's coefficient times `x2`. In the second it is $b_m/\sqrt{1 + x1^2}$. Averaged over the rows, it is the AME for each outcome. With every row's `x2` set to a value, it is the conditional effect there (Moderator values `-1 1`). Standard errors use the delta method with the block's variance, the gradient taken by central differences. The test suite runs both blocks for every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-mnreg-terms:begin -->
```r
# Interactions and transformations in the multinomial logit, after the block
# above (its settings, d, n, W, J and G)
# The block's fit and variance for another formula f
refit <- function(f) {
  m <- multinom(f, data = d, weights = wt, model = TRUE, reltol = 1e-16, abstol = 1e-300, maxit = 1000, trace = FALSE)
  Xf <- model.matrix(f, d)
  kf <- ncol(Xf)
  Pf <- fitted(m)
  sc <- as.vector(crossprod(Xf, d$wt * (outer(d$y, levels(d$y), "==") - Pf))[, -1])
  Hf <- matrix(0, (J - 1) * kf, (J - 1) * kf)
  for (j in 2:J) for (r in 2:J) {
    Hf[(j - 2) * kf + 1:kf, (r - 2) * kf + 1:kf] <- crossprod(Xf * (d$wt * Pf[, j] * ((j == r) - Pf[, r])), Xf)
  }
  th <- as.vector(t(coef(m))) + solve(Hf, sc)
  m <- update(m, Wts = as.vector(rbind(0, t(rbind(0, matrix(th, ncol = kf, byrow = TRUE))))), maxit = 0)
  V <- switch(se,
    oim = vcov(m),
    robust = sandwich(m) * n / (n - 1),
    cluster = vcovCL(m, cluster = d$cluster_id, type = "HC0", cadjust = TRUE))
  list(theta = th, V = V, k = kf)
}
# The delta method: effects g(theta) with their SEs from V, the gradient by
# central differences
delta_se <- function(g, theta, V) {
  h <- 1e-6 * pmax(abs(theta), 1)
  Jac <- sapply(seq_along(theta), function(i)
    (g(theta + h[i] * (seq_along(theta) == i)) - g(theta - h[i] * (seq_along(theta) == i))) / (2 * h[i]))
  est <- g(theta)
  s <- sqrt(diag(Jac %*% V %*% t(Jac)))
  q <- qnorm((1 + level) / 2)
  cbind(est = est, se = s, z = est / s, p = 2 * pnorm(-abs(est / s)), lower = est - q * s, upper = est + q * s)
}
# Each outcome's effect, averaged over the rows: B holds every outcome's
# coefficients (the base's zero), eta = X B, and dx(B) the rows' d eta / d x1
outcome_effects <- function(Xd, dx, k) function(theta) {
  B <- cbind(0, matrix(theta, nrow = k, dimnames = list(colnames(Xd), NULL)))
  E <- Xd %*% B
  P <- exp(E - apply(E, 1, max))
  P <- P / rowSums(P)
  Dm <- dx(B)
  setNames(colSums(P * (Dm - rowSums(P * Dm)) * d$wt) / W, levels(d$y))
}

# 1. An interaction. d eta / d x1 is the change in the design per unit of x1
# (x1 enters linearly) times B; averaged over the rows, the AME; with every
# row's x2 at -1 or 1, the conditional effects there
fo1 <- y ~ x1 * x2 + f1
m1 <- refit(fo1)
effects_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  outcome_effects(Xd, function(B) D %*% B, m1$k)
}
ameInteraction <- delta_se(effects_x1(d), m1$theta, m1$V)
cmeInteraction <- list(`x2 = -1` = delta_se(effects_x1(transform(d, x2 = -1)), m1$theta, m1$V),
                       `x2 = 1` = delta_se(effects_x1(transform(d, x2 = 1)), m1$theta, m1$V))

# 2. A transformation. With asinh(x1) in the model, d eta_m / d x1 is
# b_m / sqrt(1 + x1^2)
fo2 <- y ~ asinh(x1) + x2 + f1
m2 <- refit(fo2)
X2 <- model.matrix(fo2, d)
ameTransformation <- delta_se(outcome_effects(X2, function(B) outer(1 / sqrt(1 + d$x1^2), B["asinh(x1)", ]), m2$k),
                              m2$theta, m2$V)

ameInteraction
cmeInteraction
ameTransformation
```
<!-- r-equivalent-mnreg-terms:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data, one curve per category. The margins plot: each category's probability, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-mnreg-r-equivalent.R`](tests/testthat/test-mnreg-r-equivalent.R)).

<!-- r-equivalent-mnreg-grids:begin -->
```r
# The plots' grids in Multinomial Regression (logit; new in 1.2.0), after
# the blocks above (their settings, d, W, refit(), delta_se() and
# outcome_effects()); one column per category. The probit has no R
# equivalent (see above)
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
f0 <- y ~ x1 + x2 + f1
m0 <- refit(f0)
pred <- function(dd) { X <- model.matrix(f0, dd); function(theta) {
  E <- X %*% cbind(0, matrix(theta, nrow = m0$k)); P <- exp(E - apply(E, 1, max)); P <- P / rowSums(P)
  setNames(colSums(P * d$wt) / W, levels(d$y))
} }
eff <- function(dd) {
  X <- model.matrix(f0, dd); D <- model.matrix(f0, transform(dd, x1 = x1 + 1)) - X
  outcome_effects(X, function(B) D %*% B, m0$k)
}
marginsGrid <- lapply(grid("x1"), function(g) delta_se(pred(at("x1", g)), m0$theta, m0$V))
effectGrid <- lapply(grid("x2"), function(g) delta_se(eff(at("x2", g)), m0$theta, m0$V))
marginsGrid[[1]]
effectGrid[[1]]
```
<!-- r-equivalent-mnreg-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on each category's probability (logit), on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-mnreg-r-equivalent.R`](tests/testthat/test-mnreg-r-equivalent.R)).

<!-- r-equivalent-mnreg-elas:begin -->
```r
# Elasticities in Multinomial Regression (logit; new in 1.2.0), after the
# blocks above (their settings, d, f0 and m0); one row per category
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- model.matrix(f0, d); D <- model.matrix(f0, dv) - X
  if (means) { X <- mrow(X, d$wt); D <- mrow(D, d$wt) }
  function(theta) {
    B <- cbind(0, matrix(theta, nrow = m0$k)); E <- X %*% B
    P <- exp(E - apply(E, 1, max)); P <- P / rowSums(P)
    db <- D %*% B
    list(y = P, s = P * (db - rowSums(P * db)))
  }
}
elasticities <- elas_of(parts, m0$theta, m0$V, c("x1", "x2"), d$wt, levels(d$y))
elasticities
```
<!-- r-equivalent-mnreg-elas:end -->

### Fractional regression in base R

The code below reproduces the Coefficients, Odds Ratios, Model Fit, Outcome Summary and Average Marginal Effects tables of Fractional Regression in base R, with no other package, for the bundled Simulated stock shares: `stock_share` on `x1` and `x2`, with `f1` in Factors. Load the data first, as above, with `system.file("data", "sim_fractional.omv", package = "raidermetrics")`, and set the three settings at the top to match the analysis. It also shows what R's defaults leave out (see "Relation to R defaults"): `vcov()` of a `quasibinomial` fit is not the model-based variance, the robust variance needs the factor $n/(n-1)$, and for the probit the observed information. The test suite runs this block exactly as printed here, for both links and every standard-error and weight case, and checks that it reproduces the analysis's tables ([`tests/testthat/test-fracreg-r-equivalent.R`](tests/testthat/test-fracreg-r-equivalent.R)).

<!-- r-equivalent:begin -->
```r
# R equivalent: fractional logit or probit in base R, for the bundled data
# ("Simulated stock shares"), stock_share on x1 and x2 with f1 in Factors.
# `data` is the data frame, with f1 a factor whose first level is the
# reference. Set the three settings to match the analysis.
link    <- "logit"   # "logit" or "probit"
se      <- "robust"  # "robust", "cluster" or "oim" (model-based)
weights <- FALSE     # TRUE to weight by the probability weight w

d <- na.omit(data[c("stock_share", "x1", "x2", "f1", "cluster_id", "w")])
y <- d$stock_share
n <- nrow(d)
wt <- if (weights) d$w else rep(1, n)
W <- sum(wt)
cdf  <- function(e) if (link == "logit") plogis(e) else pnorm(e)
dens <- function(e) if (link == "logit") dlogis(e) else dnorm(e)
ddens <- function(e) if (link == "logit") dlogis(e) * (1 - 2 * plogis(e)) else -e * dnorm(e)

# The estimates: glm() at a tight tolerance, then Newton steps with the
# observed information until the change is negligible
fit <- glm(stock_share ~ x1 + x2 + f1, family = quasibinomial(link = link), data = d,
           weights = wt, control = glm.control(epsilon = 1e-14, maxit = 100))
X <- model.matrix(fit)
b <- coef(fit)
# Each row's score (r) and observed-information weight (h) in the index x'b
score_info <- function(e) {
  if (link == "logit") {
    p <- plogis(e)
    list(r = y - p, h = p * (1 - p))
  } else {
    l1 <- dnorm(e) / pnorm(e)   # derivative of log F(e)
    l0 <- dnorm(e) / pnorm(-e)  # minus the derivative of log(1 - F(e))
    list(r = y * l1 - (1 - y) * l0, h = y * l1 * (e + l1) + (1 - y) * l0 * (l0 - e))
  }
}
for (step in 1:20) {
  s <- score_info(drop(X %*% b))
  g <- crossprod(X, wt * s$r)
  H <- crossprod(X, X * (wt * s$h))
  delta <- drop(solve(H, g))
  b <- b + delta
  if (sum(g * delta) < 1e-24) break
}

# The variance: the observed information for the bread, the rows' (or the
# clusters') score outer products for the meat
eta <- drop(X %*% b)
s <- score_info(eta)
Hinv <- solve(crossprod(X, X * (wt * s$h)))
S <- X * (wt * s$r)
V <- switch(se,
  oim = Hinv,
  robust = n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv,
  cluster = {
    Sg <- rowsum(S, d$cluster_id)
    G <- nrow(Sg)
    G / (G - 1) * Hinv %*% crossprod(Sg) %*% Hinv
  })
zc <- qnorm(0.975)
z_table <- function(est, sd) data.frame(estimate = est, se = sd, z = est / sd, p = 2 * pnorm(-abs(est / sd)),
                                        lower = est - zc * sd, upper = est + zc * sd)
coefs <- z_table(b, sqrt(diag(V)))
odds_ratios <- if (link == "logit")
  data.frame(estimate = exp(b), se = exp(b) * coefs$se, lower = exp(coefs$lower), upper = exp(coefs$upper))

# Model Fit: the log pseudolikelihood, the deviance R2 and the Wald test of
# the slopes
lp1 <- if (link == "logit") plogis(eta, log.p = TRUE) else pnorm(eta, log.p = TRUE)
lp0 <- if (link == "logit") plogis(-eta, log.p = TRUE) else pnorm(-eta, log.p = TRUE)
ll <- sum(wt * (ifelse(y > 0, y * lp1, 0) + ifelse(y < 1, (1 - y) * lp0, 0)))
ybar <- sum(wt * y) / W
ll0 <- W * (ybar * log(ybar) + (1 - ybar) * log(1 - ybar))
ll_sat <- sum(wt * (ifelse(y > 0, y * log(y), 0) + ifelse(y < 1, (1 - y) * log(1 - y), 0)))
chi2 <- drop(b[-1] %*% solve(V[-1, -1], b[-1]))
model_fit <- data.frame(n = n, ll = ll, r2_dev = 1 - (ll_sat - ll) / (ll_sat - ll0), chi2 = chi2,
                        df = length(b) - 1, p = pchisq(chi2, length(b) - 1, lower.tail = FALSE))

# The outcome summary
groups <- list(y == 0, y > 0 & y < 1, y == 1)
outcome_summary <- data.frame(value = c("0", "Between 0 and 1", "1"), n = sapply(groups, sum),
                              pct = 100 * sapply(groups, sum) / n,
                              wpct = 100 * sapply(groups, function(k) sum(wt[k])) / W)

# Average marginal effects, by formula, with delta-method standard errors:
# for a covariate the average derivative, for a factor level the average
# change from the reference level with every row set to that level
ame_rows <- list()
for (v in c("x1", "x2")) {
  J <- (colnames(X) == v) * sum(wt * dens(eta)) / W + b[[v]] * colSums(X * (wt * ddens(eta))) / W
  ame_rows[[v]] <- c(est = b[[v]] * sum(wt * dens(eta)) / W, sd = sqrt(drop(J %*% V %*% J)))
}
at_level <- function(level) {
  dl <- d
  dl$f1 <- factor(level, levels = levels(d$f1))
  model.matrix(delete.response(terms(fit)), dl)
}
X0 <- at_level(levels(d$f1)[1])
e0 <- drop(X0 %*% b)
for (l in levels(d$f1)[-1]) {
  Xl <- at_level(l)
  el <- drop(Xl %*% b)
  J <- colSums(Xl * (wt * dens(el)) - X0 * (wt * dens(e0))) / W
  ame_rows[[paste0("f1", l)]] <- c(est = sum(wt * (cdf(el) - cdf(e0))) / W, sd = sqrt(drop(J %*% V %*% J)))
}
ame <- z_table(sapply(ame_rows, `[[`, "est"), sapply(ame_rows, `[[`, "sd"))

coefs; odds_ratios; model_fit; outcome_summary; ame
```
<!-- r-equivalent:end -->

**Interactions and transformations.** The block below adds two examples, run after the block above with the same settings. It uses the block's `d`, `y`, `n`, `wt`, `dens` and `score_info()`. Each example refits the model with the block's own steps, for `stock_share ~ x1 * x2 + f1` and for `stock_share ~ asinh(x1) + x2 + f1`. The effect of `x1` on a row's predicted share is $f(\eta) \partial\eta/\partial x1$ (the chain rule). In the first model that is the coefficient of `x1` plus the product's coefficient times `x2`. In the second it is $b/\sqrt{1 + x1^2}$. Averaged over the rows, it is the AME. With every row's `x2` set to a value, it is the conditional effect at that value (Moderator values `-1 1`). Standard errors use the delta method with the block's variance, the gradient taken by central differences. The test suite runs both blocks for both links, every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-terms:begin -->
```r
# Interactions and transformations in Fractional Regression, after the block
# above (its settings, d, y, n, wt, dens and score_info())
# The block's fit and variance for another formula f
refit <- function(f) {
  m <- glm(f, family = quasibinomial(link = link), data = d, weights = wt,
           control = glm.control(epsilon = 1e-14, maxit = 100))
  Xf <- model.matrix(m)
  bf <- coef(m)
  for (step in 1:20) {
    s <- score_info(drop(Xf %*% bf))
    g <- crossprod(Xf, wt * s$r)
    dlt <- drop(solve(crossprod(Xf, Xf * (wt * s$h)), g))
    bf <- bf + dlt
    if (sum(g * dlt) < 1e-24) break
  }
  s <- score_info(drop(Xf %*% bf))
  Hinv <- solve(crossprod(Xf, Xf * (wt * s$h)))
  S <- Xf * (wt * s$r)
  Vf <- switch(se,
    oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv,
    cluster = {
      Sg <- rowsum(S, d$cluster_id)
      nrow(Sg) / (nrow(Sg) - 1) * Hinv %*% crossprod(Sg) %*% Hinv
    })
  list(b = bf, V = Vf)
}
# The delta method: an effect g(b) with its SE from V, the gradient by
# central differences
delta_se <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k]))
  est <- g(b)
  sd <- sqrt(drop(J %*% V %*% J))
  data.frame(estimate = est, se = sd, z = est / sd, p = 2 * pnorm(-abs(est / sd)), lower = est - zc * sd,
             upper = est + zc * sd)
}

# 1. An interaction. On rows dd, the effect of x1 is dens(eta) times
# d eta / d x1, the change in the design per unit of x1 (x1 enters linearly)
# times b; averaged over the rows, the AME; with every row's x2 at a value,
# the conditional effect there
fo1 <- stock_share ~ x1 * x2 + f1
f1t <- refit(fo1)
effect_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  function(b) sum(wt * dens(drop(Xd %*% b)) * drop(D %*% b)) / W
}
ame_interaction <- delta_se(effect_x1(d), f1t$b, f1t$V)
cme_interaction <- rbind(delta_se(effect_x1(transform(d, x2 = -1)), f1t$b, f1t$V),
                         delta_se(effect_x1(transform(d, x2 = 1)), f1t$b, f1t$V))

# 2. A transformation. With asinh(x1) in the model the effect of x1 is
# dens(eta) * b / sqrt(1 + x1^2), averaged over the rows
fo2 <- stock_share ~ asinh(x1) + x2 + f1
f2t <- refit(fo2)
X2 <- model.matrix(fo2, d)
ame_transformation <- delta_se(function(b) sum(wt * dens(drop(X2 %*% b)) * b[["asinh(x1)"]] / sqrt(1 + d$x1^2)) / W,
                               f2t$b, f2t$V)

ame_interaction
cme_interaction
ame_transformation
```
<!-- r-equivalent-terms:end -->

**The link test (new in 1.2.0).** The block below, run after the two blocks above with the same settings, refits the model on its linear predictor and its square, with the same standard errors and weights. A small p-value for the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. Stata's `linktest` refuses to run after `fracreg`, so the analysis's Stata reference is this refit written out, `fracreg logit y _hat _hatsq, vce(...)`. Papke and Wooldridge's RESET-type tests are not offered. The test suite runs this block for both links and every standard-error and weight case ([`tests/testthat/test-fracreg-r-equivalent.R`](tests/testthat/test-fracreg-r-equivalent.R)).

<!-- r-equivalent-fracreg-diag:begin -->
```r
# The link test in Fractional Regression (new in 1.2.0), after the two blocks
# above (their settings, d and refit())
m0 <- refit(stock_share ~ x1 + x2 + f1)
d$hat <- drop(model.matrix(~ x1 + x2 + f1, data = d) %*% m0$b); d$hatsq <- d$hat^2
m1 <- refit(stock_share ~ hat + hatsq)
b1 <- m1$b[c("hat", "hatsq")]; s1 <- sqrt(diag(m1$V))[c("hat", "hatsq")]
linkTest <- cbind(estimate = b1, se = s1, z = b1 / s1, p = 2 * pnorm(-abs(b1 / s1)))
linkTest
```
<!-- r-equivalent-fracreg-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data. The margins plot: the predicted mean, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-fracreg-r-equivalent.R`](tests/testthat/test-fracreg-r-equivalent.R)).

<!-- r-equivalent-fracreg-grids:begin -->
```r
# The plots' grids in Fractional Regression (new in 1.2.0), after the blocks
# above (their settings, d, wt, W, refit() and delta_se())
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
f0 <- stock_share ~ x1 + x2 + f1
m0 <- refit(f0)
cdf <- if (link == "logit") plogis else pnorm
dens <- if (link == "logit") dlogis else dnorm
pred <- function(dd) { X <- model.matrix(f0, dd); function(b) sum(wt * cdf(drop(X %*% b))) / W }
eff <- function(dd) {
  X <- model.matrix(f0, dd); D <- model.matrix(f0, transform(dd, x1 = x1 + 1)) - X
  function(b) sum(wt * dens(drop(X %*% b)) * drop(D %*% b)) / W
}
marginsGrid <- do.call(rbind, lapply(grid("x1"), function(g) delta_se(pred(at("x1", g)), m0$b, m0$V)))
effectGrid <- do.call(rbind, lapply(grid("x2"), function(g) delta_se(eff(at("x2", g)), m0$b, m0$V)))
head(marginsGrid)
head(effectGrid)
```
<!-- r-equivalent-fracreg-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on the mean of the fraction, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-fracreg-r-equivalent.R`](tests/testthat/test-fracreg-r-equivalent.R)).

<!-- r-equivalent-fracreg-elas:begin -->
```r
# Elasticities in Fractional Regression (new in 1.2.0), after the blocks above
# (their settings, d, wt, f0, m0, cdf and dens)
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- model.matrix(f0, d); D <- model.matrix(f0, dv) - X
  if (means) { X <- mrow(X, wt); D <- mrow(D, wt) }
  function(b) { e <- drop(X %*% b); list(y = cbind(cdf(e)), s = cbind(dens(e) * drop(D %*% b))) }
}
elasticities <- elas_of(parts, m0$b, m0$V, c("x1", "x2"), wt)
elasticities
```
<!-- r-equivalent-fracreg-elas:end -->

### Count regression in base R

The code below reproduces the Coefficients, Incidence-Rate Ratios, Dispersion, Model Fit and Average Marginal Effects tables of Poisson Regression and Negative Binomial Regression in base R, with no other package, for the bundled Simulated late payments: `late_payments` on `x1` and `x2`, with `f1` in Factors and `months_observed` as the Exposure. For the negative binomial model it also computes the likelihood-ratio test of $\alpha = 0$ in the Overdispersion Test table. Load the data first, as above, with `system.file("data", "sim_count.omv", package = "raidermetrics")`, and set the three settings at the top to match the analysis. It also shows what R's defaults leave out: `vcov()` of a `MASS::glm.nb` fit is the expected information of the coefficients with $\alpha$ held fixed, not the observed information of the coefficients and $\ln\alpha$ together, and `sandwich` on a `glm.nb` fit treats $\alpha$ as known; the robust variance needs the factor $n/(n-1)$. The test suite runs this block exactly as printed here, for both models and every standard-error and weight case, and checks that it reproduces the analysis's tables ([`tests/testthat/test-countreg-r-equivalent.R`](tests/testthat/test-countreg-r-equivalent.R)).

<!-- r-equivalent-count:begin -->
```r
# R equivalent: Poisson or negative binomial (NB2) regression in base R, for
# the bundled data ("Simulated late payments"), late_payments on x1 and x2
# with f1 in Factors and months_observed as the Exposure. `data` is the data
# frame, with f1 a factor whose first level is the reference. Set the three
# settings to match the analysis.
model   <- "poisson"  # "poisson" or "nb2"
se      <- "robust"   # "robust", "cluster" or "oim" (model-based)
weights <- FALSE      # TRUE to weight by the probability weight w

d <- na.omit(data[c("late_payments", "x1", "x2", "f1", "months_observed", "cluster_id", "w")])
y <- d$late_payments
off <- log(d$months_observed)  # the exposure enters as the offset ln(e)
n <- nrow(d)
wt <- if (weights) d$w else rep(1, n)
W <- sum(wt)

# Each row's log likelihood, its scores in eta = x'b + offset and in
# a = ln(alpha), and their second derivatives. th is b for Poisson and
# c(b, ln alpha) for NB2
rows <- function(X, th) {
  mu <- exp(drop(X %*% th[seq_len(ncol(X))]) + off)
  if (length(th) == ncol(X))
    return(list(mu = mu, ll = y * log(mu) - mu - lgamma(y + 1), se = y - mu, hee = -mu))
  alpha <- exp(th[[ncol(X) + 1]])
  m <- 1 / alpha
  q <- 1 + alpha * mu
  L <- log(q) - (digamma(y + m) - digamma(m))
  r <- (y - mu) / q
  list(mu = mu, ll = lgamma(y + m) - lgamma(m) - lgamma(y + 1) - m * log(q) + y * log(alpha * mu / q),
       se = r, sa = L / alpha + r, hee = -mu * (1 + alpha * y) / q^2, hea = -r * alpha * mu / q,
       haa = mu / q + m^2 * (trigamma(y + m) - trigamma(m)) - L / alpha - r * alpha * mu / q)
}
# The log likelihood, the rows' scores S and the observed information H
evaluate <- function(X, th) {
  r <- rows(X, th)
  if (length(th) == ncol(X))
    return(list(ll = sum(wt * r$ll), S = X * (wt * r$se), H = crossprod(X, X * (-wt * r$hee)), mu = r$mu))
  hea <- colSums(X * (wt * r$hea))
  list(ll = sum(wt * r$ll), S = cbind(X * (wt * r$se), wt * r$sa), mu = r$mu,
       H = -rbind(cbind(crossprod(X, X * (wt * r$hee)), hea), c(hea, sum(wt * r$haa))))
}
# Newton-Raphson with step-halving from th, until the change is negligible
newton <- function(X, th) {
  for (step in 1:200) {
    e <- evaluate(X, th)
    delta <- drop(solve(e$H, colSums(e$S)))
    if (sum(colSums(e$S) * delta) < 1e-20) break
    h <- 1
    while (evaluate(X, th + h * delta)$ll < e$ll && h > 1e-8) h <- h / 2
    th <- th + h * delta
  }
  th
}
# The fit: the Poisson estimates from glm() at its default tolerance (its QR
# also finds collinear columns), polished by Newton; for NB2 these and the
# method-of-moments ln(alpha) are the start
fit_model <- function(X, nb2 = model == "nb2") {
  pois <- glm.fit(X, y, weights = wt, offset = off, family = poisson())
  b <- setNames(pois$coefficients, colnames(X))
  if (!nb2) return(newton(X, b))
  mu <- exp(drop(X %*% b) + off)
  newton(X, c(b, lnalpha = log(sum(wt * ((y - mu)^2 - y)) / sum(wt * mu^2))))
}

fit <- glm(late_payments ~ x1 + x2 + f1, family = poisson, data = d)  # for the design matrix only
X <- model.matrix(fit)
k <- ncol(X)
th <- fit_model(X)
e <- evaluate(X, th)

# The variance: the observed information for the bread, the rows' (or the
# clusters') score outer products for the meat
Hinv <- solve(e$H)
V <- switch(se,
  oim = Hinv,
  robust = n / (n - 1) * Hinv %*% crossprod(e$S) %*% Hinv,
  cluster = {
    Sg <- rowsum(e$S, d$cluster_id)
    G <- nrow(Sg)
    G / (G - 1) * Hinv %*% crossprod(Sg) %*% Hinv
  })
b <- th[1:k]
Vb <- V[1:k, 1:k]
zc <- qnorm(0.975)
z_table <- function(est, sd) data.frame(estimate = est, se = sd, z = est / sd, p = 2 * pnorm(-abs(est / sd)),
                                        lower = est - zc * sd, upper = est + zc * sd)
coefs <- z_table(b, sqrt(diag(Vb)))
irr <- data.frame(estimate = exp(b), se = exp(b) * coefs$se, lower = exp(coefs$lower), upper = exp(coefs$upper))

# The dispersion (NB2): ln(alpha), and alpha by the delta method
dispersion <- NULL
if (model == "nb2") {
  sa <- sqrt(V[k + 1, k + 1])
  la <- th[[k + 1]]
  dispersion <- data.frame(estimate = c(la, exp(la)), se = c(sa, exp(la) * sa),
                           lower = c(la - zc * sa, exp(la - zc * sa)), upper = c(la + zc * sa, exp(la + zc * sa)),
                           row.names = c("ln alpha", "alpha"))
}

# Model Fit: the log likelihood, McFadden's R2 against the intercept-only
# model of the same kind (for NB2 with alpha estimated again), AIC and BIC,
# and the test of the slopes: likelihood ratio with model-based SEs, Wald
# otherwise. For NB2, the likelihood-ratio test of alpha = 0 against the
# Poisson fit, its p-value half the chi-squared(1) upper tail
ll <- e$ll
ll0 <- evaluate(X[, 1, drop = FALSE], fit_model(X[, 1, drop = FALSE]))$ll
p_count <- k + (model == "nb2")
slopes <- 2:k
chi2 <- if (se == "oim") 2 * (ll - ll0) else drop(b[slopes] %*% solve(Vb[slopes, slopes], b[slopes]))
model_fit <- list(n = n, ll = ll, r2 = 1 - ll / ll0, aic = -2 * ll + 2 * p_count, bic = -2 * ll + p_count * log(n),
                  chi2 = chi2, df = k - 1, p = pchisq(chi2, k - 1, lower.tail = FALSE))
if (model == "nb2") {
  lr <- max(2 * (ll - evaluate(X, fit_model(X, nb2 = FALSE))$ll), 0)
  model_fit$lr_alpha <- lr
  model_fit$lr_alpha_p <- if (lr == 0) 1 else pchisq(lr, 1, lower.tail = FALSE) / 2
}

# Average marginal effects on the expected count, at each row's exposure,
# with delta-method standard errors: for a covariate the average derivative,
# for a factor level the average change from the reference level with every
# row set to that level
mu <- e$mu
ame_rows <- list()
for (v in c("x1", "x2")) {
  J <- (colnames(X) == v) * sum(wt * mu) / W + b[[v]] * colSums(X * (wt * mu)) / W
  ame_rows[[v]] <- c(est = b[[v]] * sum(wt * mu) / W, sd = sqrt(drop(J %*% Vb %*% J)))
}
fcols <- grep("^f1", colnames(X), value = TRUE)
X0 <- X
X0[, fcols] <- 0
mu0 <- exp(drop(X0 %*% b) + off)
for (j in fcols) {
  Xl <- X0
  Xl[, j] <- 1
  mul <- exp(drop(Xl %*% b) + off)
  J <- colSums(Xl * (wt * mul) - X0 * (wt * mu0)) / W
  ame_rows[[j]] <- c(est = sum(wt * (mul - mu0)) / W, sd = sqrt(drop(J %*% Vb %*% J)))
}
ame <- z_table(sapply(ame_rows, `[[`, "est"), sapply(ame_rows, `[[`, "sd"))

coefs; irr; dispersion; model_fit; ame
```
<!-- r-equivalent-count:end -->

**Interactions and transformations.** The block below adds two examples, run after the block above with the same settings. It uses the block's `d`, `off`, `n`, `wt`, `W`, `zc`, `fit_model()` and `evaluate()`, which take any design matrix. The first example builds the design of `x1 * f1 + x2`. The effect of `x1` on a row's expected count $\mu$ is $\mu \partial\eta/\partial x1$ (the chain rule), with $\partial\eta/\partial x1$ the coefficient of `x1` plus the product's coefficient at the row's level of `f1`. Averaged over the rows, it is the AME. With every row set to one level of `f1`, it is the conditional effect at that level. The second example builds the design of `asinh(x1) + x2 + f1`, where the effect of `x1` is $\mu b/\sqrt{1 + x1^2}$. Standard errors use the delta method with the block's variance, the gradient taken by central differences. The test suite runs both blocks for both models, every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-count-terms:begin -->
```r
# Interactions and transformations in count regression, after the block above
# (its settings, d, off, n, wt, W, zc, fit_model() and evaluate())
# The block's fit and variance (of the coefficients) for a design X
refit <- function(X) {
  th <- fit_model(X)
  e <- evaluate(X, th)
  Hinv <- solve(e$H)
  V <- switch(se,
    oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(e$S) %*% Hinv,
    cluster = {
      Sg <- rowsum(e$S, d$cluster_id)
      nrow(Sg) / (nrow(Sg) - 1) * Hinv %*% crossprod(Sg) %*% Hinv
    })
  k <- ncol(X)
  list(b = th[1:k], V = V[1:k, 1:k, drop = FALSE])
}
# The delta method: an effect g(b) with its SE from V, the gradient by
# central differences
delta_se <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- sapply(seq_along(b), function(j) (g(b + h[j] * (seq_along(b) == j)) - g(b - h[j] * (seq_along(b) == j))) / (2 * h[j]))
  est <- g(b)
  sd <- sqrt(drop(J %*% V %*% J))
  data.frame(estimate = est, se = sd, z = est / sd, p = 2 * pnorm(-abs(est / sd)), lower = est - zc * sd,
             upper = est + zc * sd)
}

# 1. An interaction. On rows dd, the effect of x1 is mu times d eta / d x1,
# the change in the design per unit of x1 (x1 enters linearly) times b;
# averaged over the rows, the AME; with every row at one level of f1, the
# conditional effect at that level
fo1 <- ~ x1 * f1 + x2
f1t <- refit(model.matrix(fo1, d))
effect_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  function(b) sum(wt * exp(drop(Xd %*% b) + off) * drop(D %*% b)) / W
}
ame_interaction <- delta_se(effect_x1(d), f1t$b, f1t$V)
cme_interaction <- do.call(rbind, lapply(levels(d$f1), function(l)
  delta_se(effect_x1(transform(d, f1 = factor(l, levels = levels(d$f1)))), f1t$b, f1t$V)))

# 2. A transformation. With asinh(x1) in the model the effect of x1 is
# mu * b / sqrt(1 + x1^2), averaged over the rows
X2 <- model.matrix(~ asinh(x1) + x2 + f1, d)
f2t <- refit(X2)
ame_transformation <- delta_se(function(b) sum(wt * exp(drop(X2 %*% b) + off) * b[["asinh(x1)"]] / sqrt(1 + d$x1^2)) / W,
                               f2t$b, f2t$V)

ame_interaction
cme_interaction
ame_transformation
```
<!-- r-equivalent-count-terms:end -->

**The link test (new in 1.2.0).** The block below, run after the two blocks above with the same settings, refits the model on its linear predictor and its square.
- **The linear predictor** includes the log exposure, as Stata's `predict, xb` does, and the refit has none.
- **NB2's dispersion** is estimated again.
- **What it shows.** A small p-value for the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative.
- **Against Stata.** The analysis refits with its own standard errors and weights. Stata's `linktest` carries the weights, but not `vce()` or the exposure unless they are typed on it.
- **Zero-inflated models** have no link test: there is no single linear predictor to test.

The test suite runs this block for both models and every standard-error and weight case ([`tests/testthat/test-countreg-r-equivalent.R`](tests/testthat/test-countreg-r-equivalent.R)).

<!-- r-equivalent-count-diag:begin -->
```r
# The link test in count regression (new in 1.2.0), after the two blocks
# above (their settings, d, n, off and refit())
X0 <- model.matrix(~ x1 + x2 + f1, data = d)
eta <- drop(X0 %*% refit(X0)$b) + off  # the linear predictor with the log exposure
off_model <- off
off <- rep(0, n)  # the refit has no exposure
m1 <- refit(cbind(`(Intercept)` = 1, hat = eta, hatsq = eta^2))
off <- off_model
s1 <- sqrt(diag(m1$V))[2:3]
linkTest <- cbind(estimate = m1$b[2:3], se = s1, z = m1$b[2:3] / s1, p = 2 * pnorm(-abs(m1$b[2:3] / s1)))
linkTest
```
<!-- r-equivalent-count-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data. The margins plot: the expected count, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-countreg-r-equivalent.R`](tests/testthat/test-countreg-r-equivalent.R)).

<!-- r-equivalent-count-grids:begin -->
```r
# The plots' grids in count regression (new in 1.2.0), after the blocks above
# (their settings, d, wt, W, off, refit() and delta_se()); the expected
# count exp(x'b + offset), the exposure kept
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
X0 <- function(dd) model.matrix(~ x1 + x2 + f1, data = dd)
m0 <- refit(X0(d))
pred <- function(dd) { X <- X0(dd); function(b) sum(wt * exp(drop(X %*% b) + off)) / W }
eff <- function(dd) {
  X <- X0(dd); D <- X0(transform(dd, x1 = x1 + 1)) - X
  function(b) sum(wt * exp(drop(X %*% b) + off) * drop(D %*% b)) / W
}
marginsGrid <- do.call(rbind, lapply(grid("x1"), function(g) delta_se(pred(at("x1", g)), m0$b, m0$V)))
effectGrid <- do.call(rbind, lapply(grid("x2"), function(g) delta_se(eff(at("x2", g)), m0$b, m0$V)))
head(marginsGrid)
head(effectGrid)
```
<!-- r-equivalent-count-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on the expected count, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-countreg-r-equivalent.R`](tests/testthat/test-countreg-r-equivalent.R)).

<!-- r-equivalent-count-elas:begin -->
```r
# Elasticities in count regression (new in 1.2.0), after the blocks above
# (their settings, d, wt, off, m0 and X0()); at the means the exposure is
# averaged, as for the marginal effects at the means
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X; o <- off
  if (means) { X <- mrow(X, wt); D <- mrow(D, wt); o <- log(sum(wt * exp(off)) / sum(wt)) }
  function(b) { mu <- exp(drop(X %*% b) + o); list(y = cbind(mu), s = cbind(mu * drop(D %*% b))) }
}
elasticities <- elas_of(parts, m0$b, m0$V, c("x1", "x2"), wt)
elasticities
```
<!-- r-equivalent-count-elas:end -->

### Zero-inflated count regression in base R

The code below reproduces the Coefficients (both equations), Incidence-Rate Ratios, Dispersion and Model Fit tables of Poisson Regression and Negative Binomial Regression with Zero-inflated model checked, and the Zero Inflation table's log likelihoods, AIC, BIC, zeros, average π and likelihood-ratio statistic, in base R with no other package, for the bundled Simulated late payments: `late_payments_zi` on `x1` and `x2`, with `f1` in Factors and `months_observed` as the Exposure, and `x2` and `f1` as the inflation covariates and factors with the logit link. Load the data first, as above, and set the three settings at the top to match the analysis. The usual R tool is `pscl::zeroinfl()`, which maximizes the likelihood with `optim()` and takes its variance from a numerical Hessian; this block uses the analytic observed information, as the analysis does. The test suite runs this block exactly as printed here, for both models and every standard-error and weight case, and checks that it reproduces the analysis's tables ([`tests/testthat/test-countreg-zi-r-equivalent.R`](tests/testthat/test-countreg-zi-r-equivalent.R)).

<!-- r-equivalent-countzi:begin -->
```r
# R equivalent: zero-inflated Poisson (ZIP) or negative binomial (ZINB)
# regression in base R, for the bundled data ("Simulated late payments"),
# late_payments_zi on x1 and x2 with f1 in Factors and months_observed as the
# Exposure, and x2 and f1 in the inflation equation with the logit link.
# `data` is the data frame, with f1 a factor whose first level is the
# reference. Set the three settings to match the analysis.
model   <- "poisson"  # "poisson" (ZIP) or "nb2" (ZINB)
se      <- "robust"   # "robust", "cluster" or "oim" (model-based)
weights <- FALSE      # TRUE to weight by the probability weight w

d <- na.omit(data[c("late_payments_zi", "x1", "x2", "f1", "months_observed", "cluster_id", "w")])
y <- d$late_payments_zi
off <- log(d$months_observed)  # the exposure enters as the offset ln(e)
n <- nrow(d)
wt <- if (weights) d$w else rep(1, n)
W <- sum(wt)
X <- model.matrix(~ x1 + x2 + f1, d)  # the count equation
Z <- model.matrix(~ x2 + f1, d)       # the inflation equation
nb2 <- model == "nb2"
z0 <- y == 0

# The count part: each row's log probability of its own y (c), its first
# and second derivatives in eta = x'b + offset (e) and in a = ln(alpha), and
# its probability of 0 (p0)
count_rows <- function(eta, a) {
  mu <- exp(eta)
  if (!nb2) return(list(c = y * eta - mu - lgamma(y + 1), ce = y - mu, cee = -mu, ca = 0, cea = 0, caa = 0, p0 = exp(-mu)))
  alpha <- exp(a)
  m <- 1 / alpha
  q <- 1 + alpha * mu
  L <- log(q) - (digamma(y + m) - digamma(m))
  r <- (y - mu) / q
  list(c = lgamma(y + m) - lgamma(m) - lgamma(y + 1) - m * log(q) + y * log(alpha * mu / q),
       ce = r, cee = -mu * (1 + alpha * y) / q^2, ca = L / alpha + r, cea = -r * alpha * mu / q,
       caa = mu / q + m^2 * (trigamma(y + m) - trigamma(m)) - L / alpha - r * alpha * mu / q, p0 = q^(-m))
}
# The log likelihood, the rows' scores S and the observed information H at
# th = c(b, g) (ZIP) or c(b, g, ln alpha) (ZINB), for the count design Xc;
# with Zc = NULL the model without inflation, th = b or c(b, ln alpha)
evaluate <- function(th, Xc, Zc = Z) {
  kx <- ncol(Xc)
  kz <- if (is.null(Zc)) 0 else ncol(Zc)
  cr <- count_rows(drop(Xc %*% th[1:kx]) + off, if (nb2) th[[kx + kz + 1]] else 0)
  # Without inflation B = 1 (and A = 0), so the rows are the count part's
  B <- 1
  ll <- cr$c
  pr0 <- cr$p0
  if (!is.null(Zc)) {
    zeta <- drop(Zc %*% th[kx + 1:kz])
    pi <- plogis(zeta)
    lp <- plogis(zeta, log.p = TRUE)
    l1p <- plogis(zeta, lower.tail = FALSE, log.p = TRUE)
    # A zero is an excess zero or a count of 0: log(pi + (1 - pi) p0)
    mx <- pmax(lp, l1p + cr$c)
    logL0 <- mx + log(exp(lp - mx) + exp(l1p + cr$c - mx))
    A <- ifelse(z0, exp(lp + l1p - logL0), 0)
    B <- ifelse(z0, exp(l1p + cr$c - logL0), 1)
    p <- exp(cr$c)
    ll <- ifelse(z0, logL0, l1p + cr$c)
    pr0 <- pi + (1 - pi) * cr$p0
  }
  le <- B * cr$ce
  la <- B * cr$ca
  lee <- B * (cr$cee + cr$ce^2) - le^2
  lea <- B * (cr$cea + cr$ce * cr$ca) - le * la
  laa <- B * (cr$caa + cr$ca^2) - la^2
  if (!is.null(Zc)) {
    lz <- ifelse(z0, A * (1 - p), -pi)
    lzz <- ifelse(z0, A * (1 - 2 * pi) * (1 - p) - lz^2, -pi * (1 - pi))
    lez <- ifelse(z0, -A * p * cr$ce - le * lz, 0)
    lza <- ifelse(z0, -A * p * cr$ca - la * lz, 0)
  }
  S <- Xc * (wt * le)
  H <- crossprod(Xc, Xc * (wt * lee))
  if (!is.null(Zc)) {
    S <- cbind(S, Zc * (wt * lz))
    Hxz <- crossprod(Xc, Zc * (wt * lez))
    H <- rbind(cbind(H, Hxz), cbind(t(Hxz), crossprod(Zc, Zc * (wt * lzz))))
  }
  if (nb2) {
    h <- c(colSums(Xc * (wt * lea)), if (!is.null(Zc)) colSums(Zc * (wt * lza)))
    S <- cbind(S, wt * la)
    H <- rbind(cbind(H, h), c(h, sum(wt * laa)))
  }
  list(ll = sum(wt * ll), S = S, H = -H, zeros = sum(wt * pr0) / W, pi = if (!is.null(Zc)) sum(wt * pi) / W)
}
# Newton-Raphson with step-halving from th, until the change is negligible
# or no step raises the log likelihood (the maximum, to rounding)
newton <- function(th, ...) {
  for (step in 1:200) {
    e <- evaluate(th, ...)
    g <- colSums(e$S)
    delta <- drop(solve(e$H, g))
    if (abs(sum(g * delta)) < 1e-20) break
    h <- 1
    while (evaluate(th + h * delta, ...)$ll < e$ll && h > 1e-8) h <- h / 2
    if (h <= 1e-8) break
    th <- th + h * delta
  }
  th
}
# The model without inflation: Poisson from glm(), polished by Newton; for
# NB2 these and the method-of-moments ln(alpha) are the start
fit_plain <- function(Xc) {
  b <- glm.fit(Xc, y, weights = wt, offset = off, family = poisson())$coefficients
  if (!nb2) return(newton(b, Xc, NULL))
  mu <- exp(drop(Xc %*% b) + off)
  newton(c(b, log(sum(wt * ((y - mu)^2 - y)) / sum(wt * mu^2))), Xc, NULL)
}
# The zero-inflated model, from the model without inflation for the count
# part and the logit of 1(y = 0) for the inflation equation, its intercept
# lowered by 1
fit_zi <- function(Xc) {
  b <- fit_plain(Xc)
  g <- glm.fit(Z, as.numeric(z0), weights = wt, family = quasibinomial())$coefficients
  g[1] <- g[1] - 1
  newton(c(b[1:ncol(Xc)], g, if (nb2) b[[ncol(Xc) + 1]]), Xc)
}

kx <- ncol(X)
kz <- ncol(Z)
th <- fit_zi(X)
e <- evaluate(th, X)

# The variance: the observed information for the bread, the rows' (or the
# clusters') score outer products for the meat
Hinv <- solve(e$H)
V <- switch(se,
  oim = Hinv,
  robust = n / (n - 1) * Hinv %*% crossprod(e$S) %*% Hinv,
  cluster = {
    Sg <- rowsum(e$S, d$cluster_id)
    G <- nrow(Sg)
    G / (G - 1) * Hinv %*% crossprod(Sg) %*% Hinv
  })
zc <- qnorm(0.975)
z_table <- function(est, sd) data.frame(estimate = est, se = sd, z = est / sd, p = 2 * pnorm(-abs(est / sd)),
                                        lower = est - zc * sd, upper = est + zc * sd)
kb <- kx + kz
coefs <- z_table(th[1:kb], sqrt(diag(V)[1:kb]))
rownames(coefs) <- c(colnames(X), paste0("inflate:", colnames(Z)))
irr <- data.frame(estimate = exp(th[1:kx]), se = exp(th[1:kx]) * coefs$se[1:kx],
                  lower = exp(coefs$lower[1:kx]), upper = exp(coefs$upper[1:kx]))

# The dispersion (ZINB): ln(alpha), and alpha by the delta method
dispersion <- NULL
if (nb2) {
  sa <- sqrt(V[kb + 1, kb + 1])
  la <- th[[kb + 1]]
  dispersion <- data.frame(estimate = c(la, exp(la)), se = c(sa, exp(la) * sa),
                           lower = c(la - zc * sa, exp(la - zc * sa)), upper = c(la + zc * sa, exp(la + zc * sa)),
                           row.names = c("ln alpha", "alpha"))
}

# Model Fit: McFadden's R2 against the model with the count equation's
# intercept only and the same inflation equation (for ZINB with alpha
# estimated again); AIC and BIC count both equations' coefficients (and
# alpha); the test of the count equation's slopes: likelihood ratio with
# model-based SEs, Wald otherwise
ll <- e$ll
X0 <- X[, 1, drop = FALSE]
ll0 <- evaluate(fit_zi(X0), X0)$ll
p_count <- length(th)
slopes <- 2:kx
chi2 <- if (se == "oim") 2 * (ll - ll0) else drop(th[slopes] %*% solve(V[slopes, slopes], th[slopes]))
model_fit <- list(n = n, ll = ll, r2 = 1 - ll / ll0, aic = -2 * ll + 2 * p_count, bic = -2 * ll + p_count * log(n),
                  chi2 = chi2, df = kx - 1, p = pchisq(chi2, kx - 1, lower.tail = FALSE))

# The Zero Inflation table: the observed share of zeros, and each model's
# log likelihood, AIC, BIC and average predicted probability of 0; the LR
# statistic of zero inflation (no p-value: the inflation equation has
# predictors)
plain <- fit_plain(X)
ep <- evaluate(plain, X, NULL)
zero_inflation <- data.frame(
  ll = c(NA, ll, ep$ll), aic = c(NA, model_fit$aic, -2 * ep$ll + 2 * length(plain)),
  bic = c(NA, model_fit$bic, -2 * ep$ll + length(plain) * log(n)),
  zeros = 100 * c(sum(wt * z0) / W, e$zeros, ep$zeros), pi = c(NA, e$pi, NA),
  lr = c(NA, max(2 * (ll - ep$ll), 0), NA), row.names = c("Observed", "Zero-inflated", "Without zero inflation"))

coefs; irr; dispersion; model_fit; zero_inflation
```
<!-- r-equivalent-countzi:end -->

**Interactions and transformations.** The block below adds three examples, run after the block above with the same settings. It uses its `d`, `off`, `n`, `wt`, `W`, `kz`, `zc`, `z0`, `Z`, `fit_plain()`, `newton()` and `evaluate()`, which take any count and inflation designs. The first example's interaction enters the count equation and the third's the inflation equation; a covariate's transformation applies in both equations, as in the analysis. The first example builds the count design of `x1 * x2 + f1`, the second that of `x1 + asinh(x2) + f1`, with `asinh(x2) + f1` in the inflation equation. A row's expected count is $(1 - \pi)\mu$. In the first, the effect of `x1` there is $(1 - \pi)\mu \partial\eta/\partial x1$ (the chain rule), since `x1` is not in the inflation equation, and $\partial\eta/\partial x1$ is the coefficient of `x1` plus the product's coefficient times `x2`. Averaged over the rows, it is the AME. With every row's `x2` set to a value, it is the conditional effect there (Moderator values `-1 1`); `x2` is also in the inflation equation, so $\pi$ moves with it. In the second, `x2` enters both equations as $\text{asinh}(x2)$, as in the analysis, so its effect has both parts, each with asinh's derivative: $(1 - \pi)\mu b/\sqrt{1 + x2^2} - \pi(1 - \pi) g \mu/\sqrt{1 + x2^2}$, with $b$ and $g$ the coefficients of $\text{asinh}(x2)$ in the count and inflation equations (the logit link). Standard errors use the delta method with the block's variance, the gradient taken by central differences. The third example (new in 1.3.0) keeps the count design `x1 + x2 + f1` and puts the product of `f1` and `x2` in the inflation equation, `x2 + f1 + f1:x2`. `x2` then enters both equations, and its effect on $(1 - \pi)\mu$ is $\mu\left[(1 - \pi) \partial\eta/\partial x2 - \pi(1 - \pi) \partial\zeta/\partial x2\right]$ (the logit link), where $\partial\zeta/\partial x2$ is the coefficient of `x2` plus that of the row's level of `f1` times `x2`. Averaged over the rows, it is the AME; with every row's `f1` set to each level, in both equations, it is the conditional effect at that level. The test suite runs both blocks for both models, every standard-error type and with weights, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-countzi-terms:begin -->
```r
# Interactions and transformations in zero-inflated count regression, after
# the block above (its settings, d, off, n, wt, W, kz, zc, z0, Z, fit_plain(),
# newton() and evaluate()); an interaction in the count equation, a
# transformation in both equations, an interaction in the inflation equation
# The block's fit and variance for a count design Xc and an inflation design
# Zc (the block above's Z unless given), from fit_zi()'s starts
refit <- function(Xc, Zc = Z) {
  b <- fit_plain(Xc)
  g <- glm.fit(Zc, as.numeric(z0), weights = wt, family = quasibinomial())$coefficients
  g[1] <- g[1] - 1
  th <- newton(c(b[1:ncol(Xc)], g, if (nb2) b[[ncol(Xc) + 1]]), Xc, Zc)
  e <- evaluate(th, Xc, Zc)
  Hinv <- solve(e$H)
  V <- switch(se,
    oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(e$S) %*% Hinv,
    cluster = {
      Sg <- rowsum(e$S, d$cluster_id)
      nrow(Sg) / (nrow(Sg) - 1) * Hinv %*% crossprod(Sg) %*% Hinv
    })
  list(th = th, V = V, kx = ncol(Xc))
}
# The delta method: an effect g(th) with its SE from V, the gradient by
# central differences
delta_se <- function(g, th, V) {
  h <- 1e-6 * pmax(abs(th), 1)
  J <- sapply(seq_along(th), function(j) (g(th + h[j] * (seq_along(th) == j)) - g(th - h[j] * (seq_along(th) == j))) / (2 * h[j]))
  est <- g(th)
  sd <- sqrt(drop(J %*% V %*% J))
  data.frame(estimate = est, se = sd, z = est / sd, p = 2 * pnorm(-abs(est / sd)), lower = est - zc * sd,
             upper = est + zc * sd)
}
# The effect of x1 on the expected count (1 - pi) mu, averaged over the rows
# dd, from the count design Xd, the inflation design Zd and the rows'
# d eta / d x1, dx(b)
effect_x1 <- function(m, Xd, Zd, dx) function(th) {
  b <- th[1:m$kx]
  g <- th[m$kx + 1:kz]
  sum(wt * (1 - plogis(drop(Zd %*% g))) * exp(drop(Xd %*% b) + off) * dx(b)) / W
}

# 1. An interaction. d eta / d x1 is the change in the count design per unit
# of x1 (x1 enters linearly) times b; averaged over the rows, the AME; with
# every row's x2 at -1 or 1 (in both equations), the conditional effects
fo1 <- ~ x1 * x2 + f1
m1 <- refit(model.matrix(fo1, d))
at_rows <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  effect_x1(m1, Xd, model.matrix(~ x2 + f1, dd), function(b) drop(D %*% b))
}
ame_interaction <- delta_se(at_rows(d), m1$th, m1$V)
cme_interaction <- rbind(delta_se(at_rows(transform(d, x2 = -1)), m1$th, m1$V),
                         delta_se(at_rows(transform(d, x2 = 1)), m1$th, m1$V))

# 2. A transformation. asinh(x2) replaces x2 in both designs (a covariate's
# transformation applies in every equation it enters, as in the analysis),
# so d eta / d x2 is b / sqrt(1 + x2^2) and d zeta / d x2 is
# g / sqrt(1 + x2^2), and the effect of x2 on (1 - pi) mu is
# ((1 - pi) mu b - pi (1 - pi) g mu) / sqrt(1 + x2^2) (the logit link)
X2 <- model.matrix(~ x1 + asinh(x2) + f1, d)
Z2 <- model.matrix(~ asinh(x2) + f1, d)
m2 <- refit(X2, Z2)
effect_x2 <- function(th) {
  b <- th[1:m2$kx]
  g <- th[m2$kx + 1:ncol(Z2)]
  p <- plogis(drop(Z2 %*% g))
  mu <- exp(drop(X2 %*% b) + off)
  sum(wt * mu * ((1 - p) * b[["asinh(x2)"]] - p * (1 - p) * g[[which(colnames(Z2) == "asinh(x2)")]]) / sqrt(1 + d$x2^2)) / W
}
ame_transformation <- delta_se(effect_x2, m2$th, m2$V)

# 3. An interaction in the inflation equation. x2 enters both equations, so
# its effect on (1 - pi) mu is mu ((1 - pi) d eta / d x2 - pi (1 - pi)
# d zeta / d x2) (the logit link), each derivative the change in its design
# per unit of x2 times its coefficients; averaged over the rows, the AME;
# with every row's f1 at each level (in both equations), the conditional
# effects
fx3 <- ~ x1 + x2 + f1
fz3 <- ~ x2 + f1 + f1:x2
m3 <- refit(model.matrix(fx3, d), model.matrix(fz3, d))
effect_both <- function(dd) function(th) {
  Xd <- model.matrix(fx3, dd)
  Zd <- model.matrix(fz3, dd)
  b <- th[1:m3$kx]
  g <- th[m3$kx + 1:ncol(Zd)]
  deta <- drop((model.matrix(fx3, transform(dd, x2 = x2 + 1)) - Xd) %*% b)
  dzeta <- drop((model.matrix(fz3, transform(dd, x2 = x2 + 1)) - Zd) %*% g)
  p <- plogis(drop(Zd %*% g))
  sum(wt * exp(drop(Xd %*% b) + off) * ((1 - p) * deta - p * (1 - p) * dzeta)) / W
}
ame_inflation_product <- delta_se(effect_both(d), m3$th, m3$V)
cme_inflation_product <- do.call(rbind, lapply(levels(d$f1), function(l)
  delta_se(effect_both(transform(d, f1 = factor(l, levels = levels(d$f1)))), m3$th, m3$V)))

ame_interaction
cme_interaction
ame_transformation
ame_inflation_product
cme_inflation_product
```
<!-- r-equivalent-countzi-terms:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data. The margins plot: the expected count (1 - pi) mu, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values, `x2` set in both equations. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The test suite runs this block for both models and every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-countreg-zi-r-equivalent.R`](tests/testthat/test-countreg-zi-r-equivalent.R)).

<!-- r-equivalent-countzi-grids:begin -->
```r
# The plots' grids in the zero-inflated models (new in 1.2.0), after the
# blocks above (their settings, d, wt, W, off, kz, refit(), delta_se() and
# effect_x1()); the expected count (1 - pi) mu, the exposure kept
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
X0 <- function(dd) model.matrix(~ x1 + x2 + f1, data = dd)
Z0 <- function(dd) model.matrix(~ x2 + f1, data = dd)
m0 <- refit(X0(d))
pred <- function(dd) { X <- X0(dd); Z <- Z0(dd); function(th) {
  b <- th[1:m0$kx]; g <- th[m0$kx + 1:kz]
  sum(wt * (1 - plogis(drop(Z %*% g))) * exp(drop(X %*% b) + off)) / W
} }
eff <- function(dd) {
  X <- X0(dd); D <- X0(transform(dd, x1 = x1 + 1)) - X
  effect_x1(m0, X, Z0(dd), function(b) drop(D %*% b))
}
marginsGrid <- do.call(rbind, lapply(grid("x1"), function(g) delta_se(pred(at("x1", g)), m0$th, m0$V)))
effectGrid <- do.call(rbind, lapply(grid("x2"), function(g) delta_se(eff(at("x2", g)), m0$th, m0$V)))
head(marginsGrid)
head(effectGrid)
```
<!-- r-equivalent-countzi-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on the expected count $(1 - \pi)\mu$, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-countreg-zi-r-equivalent.R`](tests/testthat/test-countreg-zi-r-equivalent.R)).

<!-- r-equivalent-countzi-elas:begin -->
```r
# Elasticities in the zero-inflated models (new in 1.2.0), after the blocks
# above (their settings, d, wt, off, kz, m0, X0() and Z0()); x2 enters both
# equations
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X; Z <- Z0(d); Dz <- Z0(dv) - Z; o <- off
  if (means) {
    X <- mrow(X, wt); D <- mrow(D, wt); Z <- mrow(Z, wt); Dz <- mrow(Dz, wt)
    o <- log(sum(wt * exp(off)) / sum(wt))
  }
  function(th) {
    b <- th[1:m0$kx]; g <- th[m0$kx + 1:kz]
    zeta <- drop(Z %*% g); mu <- exp(drop(X %*% b) + o)
    list(y = cbind((1 - plogis(zeta)) * mu),
         s = cbind((1 - plogis(zeta)) * mu * drop(D %*% b) - dlogis(zeta) * mu * drop(Dz %*% g)))
  }
}
elasticities <- elas_of(parts, m0$th, m0$V, c("x1", "x2"), wt)
elasticities
```
<!-- r-equivalent-countzi-elas:end -->

**The score test for zero inflation (new in 1.3.0).** The block below computes Negative Binomial Regression's score test for zero inflation with base R alone, on its own; its first five lines are the settings, here the README's example on the bundled `sim_count`: the outcome `y`, the count design `X`, the exposure's log `off`, the candidates `Z` (the intercept first, then the inflation predictors' columns) and each factor's columns in `Z` for its joint $\chi^2$. It fits the negative binomial model two ways, NB2 ($\text{Var} = \mu + \alpha\mu^2$, the analysis's model) and NB1 ($\text{Var} = (1 + \delta)\mu$), each by Newton's method on its analytic derivatives, and uses the one with the larger log likelihood. At the null of no zero inflation each row's score is $s_i = 1\lbrace y_i = 0\rbrace/f_{0i} - 1$, with $f_{0i}$ the model's probability of a zero; $U = \sum_i z_i s_i$. Every block of the information is expected information; the dispersion's sums $E[S_2]$ run over $y = 0, 1, \dots$ until the tail beyond is below $10^{-17}$. With $V = I_{gg} - I_{g\theta} I_{\theta\theta}^{-1} I_{\theta g}$, the joint statistic is $U'V^{-1}U \sim \chi^2(q)$, the intercept's $z$ is $U_1/\sqrt{V_{11}}$, each column's $z$ is the one-step estimate $V^{-1}U$ over its standard error, and a factor's joint $\chi^2$ is the one-step Wald statistic on its columns. The test suite runs the block on this example and on a case where NB1 fits better, and checks every row of the analysis's Score Test for Zero Inflation table ([`tests/testthat/test-countreg-zi-r-equivalent.R`](tests/testthat/test-countreg-zi-r-equivalent.R)).

<!-- r-equivalent-countzi-score:begin -->
```r
# The score test for zero inflation in base R. The settings: the outcome, the
# count design, the exposure's log, the candidates (the intercept first) and
# each factor's columns in Z
y      <- data$late_payments_zi
X      <- model.matrix(~ x1 + x2 + f1, data)
off    <- log(data$months_observed)
Z      <- model.matrix(~ x1 + x2 + w + f1, data)
groups <- list(f1 = 5:6)

# Per row, the sum over j = 0, ..., y - 1 of fun(base, j)
seq_sum <- function(base, fun) {
  idx <- rep.int(seq_along(y), y)
  out <- numeric(length(y))
  if (length(idx)) {
    s <- rowsum(fun(if (length(base) == 1) base else base[idx], sequence(y) - 1), idx)
    out[as.integer(rownames(s))] <- s[, 1]
  }
  out
}
# NB2 (nb2 TRUE) or NB1: the log likelihood, gradient and Hessian in
# (b, ln alpha) or (b, ln delta)
nb_eval <- function(th, nb2) {
  k <- ncol(X); a <- exp(th[k + 1])
  eta <- drop(X %*% th[1:k]) + off; mu <- exp(eta)
  if (nb2) {
    m <- 1 / a; q <- 1 + a * mu
    L <- log1p(a * mu) - seq_sum(m, function(m, j) 1 / (m + j))
    S2 <- seq_sum(m, function(m, j) 1 / (m + j)^2)
    ll <- sum(seq_sum(a, function(a, j) log1p(j * a)) + y * eta - lgamma(y + 1) - (m + y) * log1p(a * mu))
    ue <- (y - mu) / q; ut <- L / a + ue
    hee <- -mu * (1 + a * y) / q^2; het <- -(y - mu) * a * mu / q^2; htt <- mu / q - m^2 * S2 - L / a + het
  } else {
    r <- mu / a; cc <- log1p(a)
    D1 <- seq_sum(r, function(r, j) 1 / (r + j)); S2 <- seq_sum(r, function(r, j) 1 / (r + j)^2)
    ll <- sum(seq_sum(r, function(r, j) log(r + j)) - lgamma(y + 1) - r * cc + y * th[k + 1] - y * cc)
    ue <- r * (D1 - cc); ut <- -ue + (y - mu) / (1 + a)
    hee <- ue - r^2 * S2; het <- -hee - r * a / (1 + a); htt <- hee + r * a / (1 + a) - (y - mu) * a / (1 + a)^2
  }
  list(ll = ll, g = c(colSums(X * ue), sum(ut)), mu = mu,
       H = rbind(cbind(crossprod(X, X * hee), colSums(X * het)), c(colSums(X * het), sum(htt))))
}
# Newton's method from the Poisson fit, halving a step that lowers the
# likelihood
fit_nb <- function(nb2) {
  b <- c(log(sum(y) / sum(exp(off))), rep(0, ncol(X) - 1))
  for (it in 1:200) {
    mu <- exp(drop(X %*% b) + off)
    step <- solve(crossprod(X, X * mu), colSums(X * (y - mu))); b <- b + step
    if (max(abs(step)) < 1e-12) break
  }
  mu <- exp(drop(X %*% b) + off)
  th <- c(b, log(max(if (nb2) sum((y - mu)^2 - y) / sum(mu^2) else sum((y - mu)^2 - mu) / sum(mu), 0.05)))
  e <- nb_eval(th, nb2)
  for (it in 1:300) {
    step <- solve(-e$H, e$g); t <- 1
    repeat {
      e2 <- nb_eval(th + t * step, nb2)
      if ((is.finite(e2$ll) && e2$ll >= e$ll - 1e-12 * abs(e$ll)) || t < 1e-10) break
      t <- t / 2
    }
    th <- th + t * step; e <- e2
    if (sum(e$g * solve(-e$H, e$g)) < 1e-24) break
  }
  c(e, list(a = exp(th[ncol(X) + 1]), nb2 = nb2))
}
fits <- list(nb2 = fit_nb(TRUE), nb1 = fit_nb(FALSE))
f <- if (fits$nb1$ll > fits$nb2$ll) fits$nb1 else fits$nb2   # the baseline: the larger log likelihood
mu <- f$mu; a <- f$a

# Each row's log f0 and its derivatives in eta and in the dispersion's log,
# and the negative binomial's size and prob for the expected sums
if (f$nb2) {
  m <- 1 / a; logf0 <- -m * log1p(a * mu)
  dl_e <- -mu / (1 + a * mu); dl_t <- m * (log1p(a * mu) - a * mu / (1 + a * mu))
  size <- rep(m, length(mu)); prob <- m / (m + mu)
} else {
  r <- mu / a; cc <- log1p(a); logf0 <- -r * cc
  dl_e <- -r * cc; dl_t <- r * cc - mu / (1 + a)
  size <- r; prob <- rep(1 / (1 + a), length(mu))
}
ES2 <- vapply(seq_along(mu), function(i) {
  Y <- ceiling(mu[i] + 10 * sqrt(mu[i] / prob[i]) + 10)
  while (pnbinom(Y, size[i], prob[i], lower.tail = FALSE) > 1e-17) Y <- ceiling(1.5 * Y + 10)
  sum(dnbinom(0:Y, size[i], prob[i]) * c(0, cumsum(1 / (size[i] + 0:(Y - 1))^2)))
}, 0)
odds <- expm1(-logf0)                     # (1 - f0) / f0
U <- colSums(Z * ifelse(y == 0, odds, -1))
Igg <- crossprod(Z, Z * odds)
Igt <- cbind(crossprod(Z, X * dl_e), colSums(Z * dl_t))
if (f$nb2) {
  iee <- mu / (1 + a * mu); iet <- 0 * mu; itt <- m^2 * ES2 - mu / (1 + a * mu)
} else {
  J <- r^2 * ES2; iee <- J; iet <- r * a / (1 + a) - J; itt <- J - r * a / (1 + a)
}
Itt <- rbind(cbind(crossprod(X, X * iee), colSums(X * iet)), c(colSums(X * iet), sum(itt)))
V <- Igg - Igt %*% solve(Itt, t(Igt)); V <- (V + t(V)) / 2
Vi <- solve(V)
LM <- drop(U %*% Vi %*% U)
z1 <- drop(Vi %*% U) / sqrt(diag(Vi))     # each column's one-step z
z_int <- U[1] / sqrt(V[1, 1])
joint <- sapply(groups, function(J) { g <- drop(Vi %*% U)[J]; drop(g %*% solve(Vi[J, J], g)) })

baseline <- if (f$nb2) "NB2" else "NB1"
score_table <- data.frame(
  term = c("All inflation predictors", "Intercept", colnames(Z)[-1], names(groups)),
  z    = c(NA, z_int, z1[-1], rep(NA, length(groups))),
  chi2 = c(LM, NA, rep(NA, ncol(Z) - 1), joint),
  df   = c(ncol(Z), NA, rep(NA, ncol(Z) - 1), lengths(groups)),
  row.names = NULL)
score_table$p <- ifelse(is.na(score_table$chi2), 2 * pnorm(-abs(score_table$z)),
                        pchisq(score_table$chi2, score_table$df, lower.tail = FALSE))
baseline; c(NB2 = fits$nb2$ll, NB1 = fits$nb1$ll); score_table
```
<!-- r-equivalent-countzi-score:end -->

### Tobit and truncated regression in R

The first block below reproduces the Coefficients, Scale and Model Fit tables of Tobit Regression and its average marginal effects on all four statistics, for the bundled Simulated 401(k) contributions: `contrib_pct` on `x1` and `x2`, with `f1` in Factors, censored at 0 and 15. It fits the model with `survival::survreg()`, which ships with R, in the call that `AER::tobit()` makes. It also shows what that call leaves out (see "Relation to R defaults"): its robust variance lacks the factor $n/(n-1)$ and its clustered variance $G/(G-1)$. The second block reproduces the same tables of Truncated Regression, for the bundled Simulated advisory clients (`assets_k` on `x1` and `x2`, with `f1` in Factors, truncated below at 250), with a short Newton loop in base R, since no package shipped with R fits it. Load the data first, as above, and set the two settings at the top of each block to match the analysis. Both compute the delta-method standard errors of the marginal effects with a numerical Jacobian, which agrees with the analyses' analytic one to about $10^{-8}$. The test suite runs both blocks exactly as printed here, for every standard-error and weight case, and checks that they reproduce the analyses' tables ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-tobit:begin -->
```r
# R equivalent: Tobit regression with survival::survreg(), the call AER::tobit()
# makes, for the bundled data ("Simulated 401(k) contributions"), contrib_pct
# on x1 and x2 with f1 in Factors, censored at 0 and 15. `data` is the data
# frame, with f1 a factor whose first level is the reference. Set the two
# settings to match the analysis.
se      <- "oim"   # "oim" (model-based), "robust" or "cluster"
weights <- FALSE   # TRUE to weight by the probability weight w
library(survival)

L <- 0; U <- 15
d <- na.omit(data[c("contrib_pct", "x1", "x2", "f1", "cluster_id", "w")])
n <- nrow(d)
d$wt <- if (weights) d$w else rep(1, n)
# AER::tobit()'s response: a value at a limit is censored there
d$lo <- ifelse(d$contrib_pct <= L, NA, d$contrib_pct)
d$hi <- ifelse(d$contrib_pct >= U, NA, d$contrib_pct)
ctl <- survreg.control(rel.tolerance = 1e-12, iter.max = 100)
fit <- survreg(Surv(lo, hi, type = "interval2") ~ x1 + x2 + f1, data = d, dist = "gaussian", weights = wt,
               robust = se != "oim", cluster = if (se == "cluster") cluster_id, control = ctl)
fit0 <- survreg(Surv(lo, hi, type = "interval2") ~ 1, data = d, dist = "gaussian", weights = wt, control = ctl)
# vcov() is the observed information of the coefficients and ln(sigma); the
# robust and clustered variances lack Stata's n/(n - 1) and G/(G - 1)
G <- length(unique(d$cluster_id))
V <- vcov(fit) * switch(se, oim = 1, robust = n / (n - 1), cluster = G / (G - 1))
theta <- c(coef(fit), lnsigma = log(fit$scale))
k <- length(coef(fit))
z_crit <- qnorm(0.975)

est_table <- function(est, se_) data.frame(estimate = est, se = se_, z = est / se_, p = 2 * pnorm(-abs(est / se_)),
                                          lower = est - z_crit * se_, upper = est + z_crit * se_)
coefs <- est_table(theta[1:k], sqrt(diag(V))[1:k])
sl <- sqrt(V[k + 1, k + 1])
lo_s <- theta[[k + 1]] - z_crit * sl
hi_s <- theta[[k + 1]] + z_crit * sl
scale <- data.frame(estimate = c(theta[[k + 1]], fit$scale), se = c(sl, fit$scale * sl),
                    lower = c(lo_s, exp(lo_s)), upper = c(hi_s, exp(hi_s)), row.names = c("ln sigma", "sigma"))
ll <- fit$loglik[2]
slopes <- 2:k
chi2 <- if (se == "oim" && !weights) 2 * (ll - fit0$loglik[2]) else
  drop(t(theta[slopes]) %*% solve(V[slopes, slopes], theta[slopes]))
model_fit <- list(n = n, ll = ll, aic = -2 * ll + 2 * (k + 1), bic = -2 * ll + (k + 1) * log(n), chi2 = chi2, df = k - 1,
                  p = pchisq(chi2, k - 1, lower.tail = FALSE))

# The four statistics at each row and their derivatives in mu (TOBIT_SPEC.md,
# Section 1): the latent mean xb, E(y) ("ystar"), E(y | L < y < U) ("e") and
# Pr(L < y < U) ("pr")
stat <- function(s, mu, sigma, deriv = FALSE) {
  aa <- (L - mu) / sigma; bb <- (U - mu) / sigma
  P <- pnorm(bb) - pnorm(aa)
  lam <- (dnorm(aa) - dnorm(bb)) / P
  if (deriv)
    return(switch(s, xb = rep(1, length(mu)), pr = (dnorm(aa) - dnorm(bb)) / sigma, ystar = P,
                  e = 1 + (aa * dnorm(aa) - bb * dnorm(bb)) / P - lam^2))
  switch(s, xb = mu, pr = P, e = mu + sigma * lam,
         ystar = L * pnorm(aa) + U * pnorm(bb, lower.tail = FALSE) + P * (mu + sigma * lam))
}
X <- model.matrix(~ x1 + x2 + f1, data = d)
# Average marginal effects: a covariate's average derivative, a factor
# level's average change from the reference level
ame <- function(s, th) {
  b <- th[1:k]; sigma <- exp(th[[k + 1]]); W <- sum(d$wt)
  avg <- function(XX, deriv = FALSE) sum(d$wt * stat(s, drop(XX %*% b), sigma, deriv)) / W
  out <- c(x1 = avg(X, TRUE) * b[["x1"]], x2 = avg(X, TRUE) * b[["x2"]])
  X0 <- X; X0[, c("f1Middle income", "f1High income")] <- 0
  for (lev in c("f1Middle income", "f1High income")) {
    X1 <- X0; X1[, lev] <- 1
    out[lev] <- avg(X1) - avg(X0)
  }
  out
}
# Delta-method standard errors with a central-difference Jacobian in theta
ames <- lapply(setNames(nm = c("xb", "ystar", "e", "pr")), function(s) {
  est <- ame(s, theta)
  J <- sapply(seq_along(theta), function(j) {
    h <- 1e-6 * max(1, abs(theta[[j]]))
    (ame(s, replace(theta, j, theta[[j]] + h)) - ame(s, replace(theta, j, theta[[j]] - h))) / (2 * h)
  })
  est_table(est, sqrt(diag(J %*% V %*% t(J))))
})
```
<!-- r-equivalent-tobit:end -->

<!-- r-equivalent-truncated:begin -->
```r
# R equivalent: truncated regression in base R, for the bundled data
# ("Simulated advisory clients"), assets_k on x1 and x2 with f1 in Factors,
# truncated below at 250. `data` is the data frame, with f1 a factor whose
# first level is the reference. Set the two settings to match the analysis.
se      <- "oim"   # "oim" (model-based), "robust" or "cluster"
weights <- FALSE   # TRUE to weight by the probability weight w

L <- 250; U <- Inf
d <- na.omit(data[c("assets_k", "x1", "x2", "f1", "cluster_id", "w")])
y <- d$assets_k
n <- nrow(d)
wt <- if (weights) d$w else rep(1, n)
X <- model.matrix(~ x1 + x2 + f1, data = d)

# Each row's log likelihood log phi(z) - ln sigma - log P(L < y* < U), and its
# derivatives in mu = x'b and s = ln sigma
rows <- function(X, th) {
  k <- ncol(X); mu <- drop(X %*% th[1:k]); sigma <- exp(th[[k + 1]])
  z <- (y - mu) / sigma
  a <- (L - mu) / sigma; b <- (U - mu) / sigma
  P <- pnorm(b) - pnorm(a)
  ra <- dnorm(a) / P; rb <- ifelse(is.finite(b), dnorm(b) / P, 0)
  a0 <- ifelse(is.finite(a), a, 0); b0 <- ifelse(is.finite(b), b, 0)
  gm <- -(rb - ra) / sigma; gs <- -(b0 * rb - a0 * ra)          # log P's derivatives
  list(ll = dnorm(z, log = TRUE) - th[[k + 1]] - log(P),
       m = z / sigma - gm, s = z^2 - 1 - gs,
       mm = -1 / sigma^2 + (b0 * rb - a0 * ra) / sigma^2 + gm^2,
       ms = -2 * z / sigma - ((rb - ra) / sigma - (b0^2 * rb - a0^2 * ra) / sigma - gm * gs),
       ss = -2 * z^2 - ((1 - b0^2) * b0 * rb - (1 - a0^2) * a0 * ra - gs^2))
}
# The log likelihood, the rows' scores S and the observed information H
evaluate <- function(X, th) {
  r <- rows(X, th)
  hms <- colSums(X * (wt * r$ms))
  list(ll = sum(wt * r$ll), S = cbind(X * (wt * r$m), wt * r$s),
       H = -rbind(cbind(crossprod(X, X * (wt * r$mm)), hms), c(hms, sum(wt * r$ss))))
}
# Newton-Raphson with step-halving, from least squares
fit_model <- function(X) {
  ls <- lm.wfit(X, y, wt)
  th <- c(ls$coefficients, lnsigma = log(sqrt(sum(wt * ls$residuals^2) / sum(wt))))
  for (step in 1:300) {
    e <- evaluate(X, th)
    delta <- drop(solve(e$H, colSums(e$S)))
    if (sum(colSums(e$S) * delta) < 1e-20) break
    h <- 1
    while (evaluate(X, th + h * delta)$ll < e$ll && h > 1e-8) h <- h / 2
    th <- th + h * delta
  }
  th
}
theta <- fit_model(X)
k <- ncol(X)
e <- evaluate(X, theta)
Hinv <- solve(e$H)
G <- length(unique(d$cluster_id))
V <- switch(se,
  oim = Hinv,
  robust = n / (n - 1) * Hinv %*% crossprod(e$S) %*% Hinv,
  cluster = G / (G - 1) * Hinv %*% crossprod(rowsum(e$S, d$cluster_id)) %*% Hinv)
z_crit <- qnorm(0.975)

est_table <- function(est, se_) data.frame(estimate = est, se = se_, z = est / se_, p = 2 * pnorm(-abs(est / se_)),
                                          lower = est - z_crit * se_, upper = est + z_crit * se_)
coefs <- est_table(theta[1:k], sqrt(diag(V))[1:k])
sl <- sqrt(V[k + 1, k + 1])
lo_s <- theta[[k + 1]] - z_crit * sl
hi_s <- theta[[k + 1]] + z_crit * sl
scale <- data.frame(estimate = c(theta[[k + 1]], exp(theta[[k + 1]])), se = c(sl, exp(theta[[k + 1]]) * sl),
                    lower = c(lo_s, exp(lo_s)), upper = c(hi_s, exp(hi_s)), row.names = c("ln sigma", "sigma"))
ll <- e$ll
ll0 <- evaluate(X[, 1, drop = FALSE], fit_model(X[, 1, drop = FALSE]))$ll
slopes <- 2:k
chi2 <- if (se == "oim" && !weights) 2 * (ll - ll0) else
  drop(t(theta[slopes]) %*% solve(V[slopes, slopes], theta[slopes]))
model_fit <- list(n = n, ll = ll, aic = -2 * ll + 2 * (k + 1), bic = -2 * ll + (k + 1) * log(n), chi2 = chi2, df = k - 1,
                  p = pchisq(chi2, k - 1, lower.tail = FALSE))

# The three statistics at each row and their derivatives in mu (TOBIT_SPEC.md,
# Section 1): the latent mean xb, E(y | L < y < U) ("e") and the probability
# of being in the sample, Pr(L < y* < U) ("pr")
stat <- function(s, mu, sigma, deriv = FALSE) {
  aa <- (L - mu) / sigma; bb <- (U - mu) / sigma
  P <- pnorm(bb) - pnorm(aa)
  da <- dnorm(aa); db <- ifelse(is.finite(bb), dnorm(bb), 0); b0 <- ifelse(is.finite(bb), bb, 0)
  lam <- (da - db) / P
  if (deriv)
    return(switch(s, xb = rep(1, length(mu)), pr = (da - db) / sigma, e = 1 + (aa * da - b0 * db) / P - lam^2))
  switch(s, xb = mu, pr = P, e = mu + sigma * lam)
}
# Average marginal effects: a covariate's average derivative, a factor
# level's average change from the reference level
ame <- function(s, th) {
  b <- th[1:k]; sigma <- exp(th[[k + 1]]); W <- sum(wt)
  avg <- function(XX, deriv = FALSE) sum(wt * stat(s, drop(XX %*% b), sigma, deriv)) / W
  out <- c(x1 = avg(X, TRUE) * b[["x1"]], x2 = avg(X, TRUE) * b[["x2"]])
  X0 <- X; X0[, c("f1Middle income", "f1High income")] <- 0
  for (lev in c("f1Middle income", "f1High income")) {
    X1 <- X0; X1[, lev] <- 1
    out[lev] <- avg(X1) - avg(X0)
  }
  out
}
# Delta-method standard errors with a central-difference Jacobian in theta
ames <- lapply(setNames(nm = c("xb", "e", "pr")), function(s) {
  est <- ame(s, theta)
  J <- sapply(seq_along(theta), function(j) {
    h <- 1e-6 * max(1, abs(theta[[j]]))
    (ame(s, replace(theta, j, theta[[j]] + h)) - ame(s, replace(theta, j, theta[[j]] - h))) / (2 * h)
  })
  est_table(est, sqrt(diag(J %*% V %*% t(J))))
})
```
<!-- r-equivalent-truncated:end -->

**Interactions and transformations in Tobit Regression.** The block below adds two examples, run after the Tobit block above with the same settings. It uses its `d`, `n`, `G`, `ctl`, `z_crit`, `est_table()` and `stat()`. Each example refits the model with `survreg()`, for `x1 * x2 + f1` and for `asinh(x1) + x2 + f1` in the design. The effect of `x1` on each statistic at a row is the statistic's derivative in $\mu$ times $\partial\mu/\partial x1$ (the chain rule). In the first model, $\partial\mu/\partial x1$ is the coefficient of `x1` plus the product's coefficient times `x2`. In the second it is $b/\sqrt{1 + x1^2}$. Averaged over the rows, it is the AME on each statistic. With every row's `x2` set to a value, it is the conditional effect there (Moderator values `-1 1`). Standard errors use the delta method with the block's central-difference Jacobian. The test suite runs both blocks for every standard-error type and with weights, and checks the four Marginal Effects tables and the Conditional Marginal Effects table of the same models in the analysis.

<!-- r-equivalent-tobit-terms:begin -->
```r
# Interactions and transformations in Tobit regression, after the block above
# (its settings, d, n, G, ctl, z_crit, est_table() and stat())
# The block's fit and variance for another design f
refit <- function(f) {
  m <- survreg(update(f, Surv(lo, hi, type = "interval2") ~ .), data = d, dist = "gaussian", weights = wt,
               robust = se != "oim", cluster = if (se == "cluster") cluster_id, control = ctl)
  list(theta = c(coef(m), lnsigma = log(m$scale)), k = length(coef(m)),
       V = vcov(m) * switch(se, oim = 1, robust = n / (n - 1), cluster = G / (G - 1)))
}
# Each statistic's effect, averaged over the rows, from the design Xd and the
# rows' d mu / d x1, dx(b); with its delta-method SE
effects <- function(m, Xd, dx) {
  lapply(setNames(nm = c("xb", "ystar", "e", "pr")), function(s) {
    g <- function(th) {
      b <- th[1:m$k]
      sum(d$wt * stat(s, drop(Xd %*% b), exp(th[[m$k + 1]]), deriv = TRUE) * dx(b)) / sum(d$wt)
    }
    J <- sapply(seq_along(m$theta), function(j) {
      h <- 1e-6 * max(1, abs(m$theta[[j]]))
      (g(replace(m$theta, j, m$theta[[j]] + h)) - g(replace(m$theta, j, m$theta[[j]] - h))) / (2 * h)
    })
    est_table(g(m$theta), sqrt(drop(J %*% m$V %*% J)))
  })
}

# 1. An interaction. d mu / d x1 is the change in the design per unit of x1
# (x1 enters linearly) times b; averaged over the rows, the AME; with every
# row's x2 at -1 or 1, the conditional effects there
fo1 <- ~ x1 * x2 + f1
m1 <- refit(fo1)
effects_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  effects(m1, Xd, function(b) drop(D %*% b))
}
ame_interaction <- effects_x1(d)
cme_interaction <- list(`x2 = -1` = effects_x1(transform(d, x2 = -1)), `x2 = 1` = effects_x1(transform(d, x2 = 1)))

# 2. A transformation. With asinh(x1) in the design, d mu / d x1 is
# b / sqrt(1 + x1^2)
fo2 <- ~ asinh(x1) + x2 + f1
m2 <- refit(fo2)
ame_transformation <- effects(m2, model.matrix(fo2, d), function(b) b[["asinh(x1)"]] / sqrt(1 + d$x1^2))

ame_interaction
cme_interaction
ame_transformation
```
<!-- r-equivalent-tobit-terms:end -->

**Diagnostics (new in 1.2.0).** The block below, run after the two Tobit blocks above with the same settings, reproduces Tobit regression's heteroskedasticity test, its normality test and the link test. Unlike linear regression, Tobit estimates are inconsistent when the errors are not normal or sigma is not constant, so these tests matter more than their linear-regression counterparts.
- **The heteroskedasticity test** fits sigma_i = sigma exp(z_i' gamma), z the predictors, from the analysis's estimate. It reports the likelihood ratio under model-based standard errors without weights, otherwise the Wald test of gamma with the robust or clustered variance. The heteroskedastic model is an auxiliary fit, never an estimator.
- **The normality test** is the conditional-moment test of the third and fourth moments (Pagan and Vella; Skeels and Vella). Its p-value comes from a parametric bootstrap, because the asymptotic chi-squared p-value rejects too often in samples of ordinary size. The block draws as the analysis does: the seed 12345 and one `rnorm(n)` per replicate in row order, 499 replicates by default. So it reproduces the analysis's p-value exactly; another seed gives a slightly different p-value. Under clustered standard errors and probability weights the test is blank (NA here): the bootstrap draws each row independently.
- **Against Stata.** Stata's `tobcm` gives the same statistic. It runs only after `version 12: tobit ..., ll(0)`, for censoring at 0 from below, and it reports bootstrap critical values, not a p-value.
- **The link test** refits the model on its linear predictor and its square with the same limits. Stata's default `linktest` after `tobit` refits without the limits; the analysis's matches `linktest, ll(0) ul(15)` with the analysis's `vce()`.

The test suite runs this block for every standard-error and weight case ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-tobit-diag:begin -->
```r
# Diagnostics in Tobit regression (new in 1.2.0), after the two blocks above
# (their settings, d, n, L, U, theta, k, G, ctl and refit()). The
# heteroskedastic fit's Hessian is numDeriv's (install.packages("numDeriv"))
library(numDeriv)
X <- model.matrix(~ x1 + x2 + f1, data = d)
bnd <- function(lo, hi) list(l = ifelse(is.na(lo), -Inf, lo), u = ifelse(is.na(hi), Inf, hi))
b0 <- bnd(d$lo, d$hi)
# Each row's log likelihood, its derivatives in mu and ln sigma, and the
# third and fourth moment contributions: a value (l = u) or the interval [l, u]
rows <- function(mu, ls, l, u) {
  s <- exp(ls); pt <- l == u
  zl <- (l - mu) / s; zu <- (u - mu) / s
  P <- ifelse(zl > 0, pnorm(-zl) - pnorm(-zu), pnorm(zu) - pnorm(zl))
  fl <- ifelse(is.finite(zl), dnorm(zl), 0); fu <- ifelse(is.finite(zu), dnorm(zu), 0)
  a <- ifelse(is.finite(zl), zl, 0); b <- ifelse(is.finite(zu), zu, 0)
  list(ll = ifelse(pt, dnorm(zl, log = TRUE) - ls, log(P)),
       dm = ifelse(pt, zl / s, (fl - fu) / (s * P)), ds = ifelse(pt, zl^2 - 1, (a * fl - b * fu) / P),
       m3 = ifelse(pt, zl^3, ((a^2 + 2) * fl - (b^2 + 2) * fu) / P),
       m4 = ifelse(pt, zl^4 - 3, ((a^3 + 3 * a) * fl - (b^3 + 3 * b) * fu) / P))
}

# 1. Heteroskedasticity: ln sigma_i = s + z_i' gamma, by Newton from
# (b, ln sigma, 0)
Z <- cbind(1, X[, -1]); q <- ncol(Z) - 1
het_rows <- function(th) rows(drop(X %*% th[1:k]), drop(Z %*% th[-(1:k)]), b0$l, b0$u)
het_score <- function(th) { r <- het_rows(th); cbind(X * r$dm, Z * r$ds) * d$wt }
het_ll <- function(th) sum(d$wt * het_rows(th)$ll)
hess <- function(th) { H <- jacobian(function(t) colSums(het_score(t)), th); (H + t(H)) / 2 }
th <- c(theta, rep(0, q))
for (it in 1:100) {
  step <- solve(-hess(th), colSums(het_score(th)))
  st <- 1
  while (het_ll(th + st * step) < het_ll(th) - 1e-10 && st > 1e-8) st <- st / 2
  th <- th + st * step
  if (max(abs(st * step)) < 1e-10) break
}
Hinv <- solve(-hess(th))
gi <- (k + 2):(k + 1 + q)
hetTest <- if (se == "oim" && !weights) {
  lr <- 2 * (het_ll(th) - het_ll(c(theta, rep(0, q))))  # the likelihood ratio
  c(stat = lr, df = q, p = pchisq(lr, q, lower.tail = FALSE))
} else {
  S <- het_score(th)
  Vh <- if (se == "cluster") G / (G - 1) * Hinv %*% crossprod(rowsum(S, d$cluster_id)) %*% Hinv else
    n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv
  W <- drop(th[gi] %*% solve(Vh[gi, gi], th[gi]))  # the Wald test of gamma
  c(stat = W, df = q, p = pchisq(W, q, lower.tail = FALSE))
}

# 2. Normality: CM = n R^2 (uncentered) of 1 on [the scores in (b, ln sigma),
# m3, m4], and its bootstrap p-value (1 + #{CM* >= CM}) / (B_ok + 1): each
# draw censored at the limits and refitted by survreg(). This sets R's
# random-number generator
cm_stat <- function(th, bb) {
  r <- rows(drop(X %*% th[1:k]), th[[k + 1]], bb$l, bb$u)
  Gm <- cbind(X * r$dm, r$ds, r$m3, r$m4)
  sum(qr.fitted(qr(Gm), rep(1, n))^2)
}
B <- 499
cmTest <- c(CM = NA, B = B, p = NA)
if (se != "cluster" && !weights) {
  cm <- cm_stat(theta, b0)
  mu <- drop(X %*% theta[1:k]); sigma <- exp(theta[[k + 1]])
  set.seed(12345, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  cms <- rep(NA, B); db <- d
  for (r in 1:B) {
    ys <- mu + sigma * rnorm(n)
    db$lo <- ifelse(ys <= L, NA, pmin(ys, U)); db$hi <- ifelse(ys >= U, NA, pmax(ys, L))  # censored at the limits
    mb <- survreg(Surv(lo, hi, type = "interval2") ~ x1 + x2 + f1, data = db, dist = "gaussian", control = ctl)
    if (mb$iter < ctl$iter.max) cms[r] <- cm_stat(c(coef(mb), log(mb$scale)), bnd(db$lo, db$hi))
  }
  cmTest <- c(CM = cm, B = B, p = (1 + sum(cms >= cm, na.rm = TRUE)) / (sum(!is.na(cms)) + 1))
}

# 3. The link test: the model refitted on [1, eta, eta^2] with the same
# limits, SE type and weights
d$hat <- drop(X %*% theta[1:k]); d$hatsq <- d$hat^2
m1 <- refit(~ hat + hatsq)
s1 <- sqrt(diag(m1$V))[2:3]
linkTest <- cbind(estimate = m1$theta[2:3], se = s1, z = m1$theta[2:3] / s1, p = 2 * pnorm(-abs(m1$theta[2:3] / s1)))

hetTest
cmTest
linkTest
```
<!-- r-equivalent-tobit-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data, for each statistic. The margins plot: each statistic, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-tobit-grids:begin -->
```r
# The plots' grids in Tobit regression (new in 1.2.0), after the blocks above
# (their settings, d, stat(), est_table() and refit()); every statistic
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
m0 <- refit(~ x1 + x2 + f1)
X0 <- function(dd) model.matrix(~ x1 + x2 + f1, data = dd)
stats_of <- function(g) lapply(setNames(nm = c("xb", "ystar", "e", "pr")), function(s) {
  J <- sapply(seq_along(m0$theta), function(j) {
    h <- 1e-6 * max(1, abs(m0$theta[[j]]))
    (g(s, replace(m0$theta, j, m0$theta[[j]] + h)) - g(s, replace(m0$theta, j, m0$theta[[j]] - h))) / (2 * h)
  })
  est_table(g(s, m0$theta), sqrt(drop(J %*% m0$V %*% J)))
})
pred <- function(dd) { X <- X0(dd); function(s, th) sum(d$wt * stat(s, drop(X %*% th[1:m0$k]), exp(th[[m0$k + 1]]))) / sum(d$wt) }
eff <- function(dd) {
  X <- X0(dd); D <- X0(transform(dd, x1 = x1 + 1)) - X
  function(s, th) sum(d$wt * stat(s, drop(X %*% th[1:m0$k]), exp(th[[m0$k + 1]]), deriv = TRUE) * drop(D %*% th[1:m0$k])) / sum(d$wt)
}
marginsGrid <- lapply(grid("x1"), function(g) stats_of(pred(at("x1", g))))
effectGrid <- lapply(grid("x2"), function(g) stats_of(eff(at("x2", g))))
marginsGrid[[1]]
effectGrid[[1]]
```
<!-- r-equivalent-tobit-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on each statistic, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Where any latent mean is at or below 0, the analysis leaves the latent mean's ey/ex and ey/dx blank and shows dy/ex; this block, like Stata's `margins` after `tobit` with `predict(xb)`, computes them anyway, so blanking them is a departure from Stata. The analysis shows one table for each statistic ticked under Marginal Effects. Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-tobit-elas:begin -->
```r
# Elasticities in Tobit regression (new in 1.2.0), after the blocks above
# (their settings, d, stat(), m0 and X0()); one row per statistic
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
tst <- c("xb", "ystar", "e", "pr")
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X
  if (means) { X <- mrow(X, d$wt); D <- mrow(D, d$wt) }
  function(th) {
    mu <- drop(X %*% th[1:m0$k]); sg <- exp(th[[m0$k + 1]]); db <- drop(D %*% th[1:m0$k])
    list(y = matrix(sapply(tst, function(s) stat(s, mu, sg)), length(mu)),
         s = matrix(sapply(tst, function(s) stat(s, mu, sg, deriv = TRUE) * db), length(mu)))
  }
}
elasticities <- elas_of(parts, m0$theta, m0$V, c("x1", "x2"), d$wt, tst)
elasticities
```
<!-- r-equivalent-tobit-elas:end -->

**Interactions and transformations in Truncated Regression.** The block below adds two examples, run after the truncated regression block above with the same settings. It uses its `d`, `n`, `wt`, `G`, `fit_model()`, `evaluate()`, `est_table()` and `stat()`, which take any design matrix. The first example builds the design of `x1 * x2 + f1`, the second that of `asinh(x1) + x2 + f1`. The effect of `x1` on each statistic at a row is the statistic's derivative in $\mu$ times $\partial\mu/\partial x1$ (the chain rule). In the first model, $\partial\mu/\partial x1$ is the coefficient of `x1` plus the product's coefficient times `x2`. In the second it is $b/\sqrt{1 + x1^2}$. Averaged over the rows, it is the AME on each statistic. With every row's `x2` set to a value, it is the conditional effect there (Moderator values `-1 1`). Standard errors use the delta method with the block's central-difference Jacobian. The test suite runs both blocks for every standard-error type and with weights, and checks the three Marginal Effects tables and the Conditional Marginal Effects table of the same models in the analysis.

<!-- r-equivalent-truncated-terms:begin -->
```r
# Interactions and transformations in truncated regression, after the block
# above (its settings, d, n, wt, G, fit_model(), evaluate(), est_table() and
# stat())
# The block's fit and variance for a design Xd
refit <- function(Xd) {
  th <- fit_model(Xd)
  e <- evaluate(Xd, th)
  Hinv <- solve(e$H)
  list(theta = th, k = ncol(Xd), V = switch(se,
    oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(e$S) %*% Hinv,
    cluster = G / (G - 1) * Hinv %*% crossprod(rowsum(e$S, d$cluster_id)) %*% Hinv))
}
# Each statistic's effect, averaged over the rows, from the design Xd and the
# rows' d mu / d x1, dx(b); with its delta-method SE
effects <- function(m, Xd, dx) {
  lapply(setNames(nm = c("xb", "e", "pr")), function(s) {
    g <- function(th) {
      b <- th[1:m$k]
      sum(wt * stat(s, drop(Xd %*% b), exp(th[[m$k + 1]]), deriv = TRUE) * dx(b)) / sum(wt)
    }
    J <- sapply(seq_along(m$theta), function(j) {
      h <- 1e-6 * max(1, abs(m$theta[[j]]))
      (g(replace(m$theta, j, m$theta[[j]] + h)) - g(replace(m$theta, j, m$theta[[j]] - h))) / (2 * h)
    })
    est_table(g(m$theta), sqrt(drop(J %*% m$V %*% J)))
  })
}

# 1. An interaction. d mu / d x1 is the change in the design per unit of x1
# (x1 enters linearly) times b; averaged over the rows, the AME; with every
# row's x2 at -1 or 1, the conditional effects there
fo1 <- ~ x1 * x2 + f1
m1 <- refit(model.matrix(fo1, d))
effects_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  effects(m1, Xd, function(b) drop(D %*% b))
}
ame_interaction <- effects_x1(d)
cme_interaction <- list(`x2 = -1` = effects_x1(transform(d, x2 = -1)), `x2 = 1` = effects_x1(transform(d, x2 = 1)))

# 2. A transformation. With asinh(x1) in the design, d mu / d x1 is
# b / sqrt(1 + x1^2)
X2 <- model.matrix(~ asinh(x1) + x2 + f1, d)
m2 <- refit(X2)
ame_transformation <- effects(m2, X2, function(b) b[["asinh(x1)"]] / sqrt(1 + d$x1^2))

ame_interaction
cme_interaction
ame_transformation
```
<!-- r-equivalent-truncated-terms:end -->

**The link test (new in 1.2.0).** The block below, run after the two truncated-regression blocks above with the same settings, refits the model on its linear predictor and its square, with the same truncation limits, standard errors and weights. Stata's default `linktest` after `truncreg` refits without the limits; the analysis's matches `linktest, ll(250)` with the analysis's `vce()`. Truncated Regression has no heteroskedasticity or normality test: no Stata reference exists to validate them against. The test suite runs this block for every standard-error and weight case ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-truncated-diag:begin -->
```r
# The link test in truncated regression (new in 1.2.0), after the two blocks
# above (their settings, X and refit())
eta <- drop(X %*% refit(X)$theta[1:ncol(X)])
m1 <- refit(cbind(`(Intercept)` = 1, hat = eta, hatsq = eta^2))
s1 <- sqrt(diag(m1$V))[2:3]
linkTest <- cbind(estimate = m1$theta[2:3], se = s1, z = m1$theta[2:3] / s1, p = 2 * pnorm(-abs(m1$theta[2:3] / s1)))
linkTest
```
<!-- r-equivalent-truncated-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data, for each statistic. The margins plot: each statistic, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-truncated-grids:begin -->
```r
# The plots' grids in truncated regression (new in 1.2.0), after the blocks
# above (their settings, d, wt, stat(), est_table() and refit()); every
# statistic
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
X0 <- function(dd) model.matrix(~ x1 + x2 + f1, data = dd)
m0 <- refit(X0(d))
stats_of <- function(g) lapply(setNames(nm = c("xb", "e", "pr")), function(s) {
  J <- sapply(seq_along(m0$theta), function(j) {
    h <- 1e-6 * max(1, abs(m0$theta[[j]]))
    (g(s, replace(m0$theta, j, m0$theta[[j]] + h)) - g(s, replace(m0$theta, j, m0$theta[[j]] - h))) / (2 * h)
  })
  est_table(g(s, m0$theta), sqrt(drop(J %*% m0$V %*% J)))
})
pred <- function(dd) { X <- X0(dd); function(s, th) sum(wt * stat(s, drop(X %*% th[1:m0$k]), exp(th[[m0$k + 1]]))) / sum(wt) }
eff <- function(dd) {
  X <- X0(dd); D <- X0(transform(dd, x1 = x1 + 1)) - X
  function(s, th) sum(wt * stat(s, drop(X %*% th[1:m0$k]), exp(th[[m0$k + 1]]), deriv = TRUE) * drop(D %*% th[1:m0$k])) / sum(wt)
}
marginsGrid <- lapply(grid("x1"), function(g) stats_of(pred(at("x1", g))))
effectGrid <- lapply(grid("x2"), function(g) stats_of(eff(at("x2", g))))
marginsGrid[[1]]
effectGrid[[1]]
```
<!-- r-equivalent-truncated-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on each statistic, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Where any latent mean is at or below 0, the analysis leaves the latent mean's ey/ex and ey/dx blank and shows dy/ex. The analysis shows one table for each statistic ticked under Marginal Effects. Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-limreg-r-equivalent.R`](tests/testthat/test-limreg-r-equivalent.R)).

<!-- r-equivalent-truncated-elas:begin -->
```r
# Elasticities in truncated regression (new in 1.2.0), after the blocks above
# (their settings, d, wt, stat(), m0 and X0()); one row per statistic
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
tst <- c("xb", "e", "pr")
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X
  if (means) { X <- mrow(X, wt); D <- mrow(D, wt) }
  function(th) {
    mu <- drop(X %*% th[1:m0$k]); sg <- exp(th[[m0$k + 1]]); db <- drop(D %*% th[1:m0$k])
    list(y = matrix(sapply(tst, function(s) stat(s, mu, sg)), length(mu)),
         s = matrix(sapply(tst, function(s) stat(s, mu, sg, deriv = TRUE) * db), length(mu)))
  }
}
elasticities <- elas_of(parts, m0$theta, m0$V, c("x1", "x2"), wt, tst)
elasticities
```
<!-- r-equivalent-truncated-elas:end -->

### Interval regression in R

The first block below reproduces the Coefficients, Scale and Model Fit tables of Interval Regression and its average marginal effects on all four statistics, for the bundled Simulated 401(k) contributions in its survey bands: `contrib_lo` and `contrib_hi` as the bounds (a missing bound means no bound on that side) on `x1` and `x2`, with `f1` in Factors, and the limits 0 and 15 set under Marginal Effects. It fits the model with `survival::survreg()`, which ships with R, and takes the model-based variance from `vcov()`. **The robust and clustered variances are computed by hand,** from each row's score, because `survreg()`'s own `robust = TRUE` and `cluster()` give wrong variances for rows with both bounds: the dfbeta residuals the sandwich is built from are not those rows' influence (see "Relation to R defaults"). The limits of the marginal effects are in variables named `me_lower` and `me_upper`, so that they cannot be mistaken for the rows' bounds. Load the data first, as above, and set the two settings at the top to match the analysis. The test suite runs this block exactly as printed here, for every standard-error and weight case, and checks that it reproduces the analysis's tables ([`tests/testthat/test-limreg-interval-r-equivalent.R`](tests/testthat/test-limreg-interval-r-equivalent.R)).

<!-- r-equivalent-intreg:begin -->
```r
# R equivalent: interval regression with survival::survreg(), for the bundled
# data ("Simulated 401(k) contributions"), the bands contrib_lo and
# contrib_hi (a missing bound means no bound on that side) on x1 and x2 with
# f1 in Factors, and the marginal effects at the limits 0 and 15 set under
# Marginal Effects. `data` is the data frame, with f1 a factor whose first
# level is the reference. Set the two settings to match the analysis.
se      <- "oim"   # "oim" (model-based), "robust" or "cluster"
weights <- FALSE   # TRUE to weight by the probability weight w
library(survival)

me_lower <- 0; me_upper <- 15
# a row with both bounds missing carries no information and is left out
d <- data[!(is.na(data$contrib_lo) & is.na(data$contrib_hi)), ]
d <- d[complete.cases(d[c("x1", "x2", "f1", "cluster_id", "w")]), ]
n <- nrow(d)
d$wt <- if (weights) d$w else rep(1, n)
ctl <- survreg.control(rel.tolerance = 1e-12, iter.max = 100)
fit <- survreg(Surv(contrib_lo, contrib_hi, type = "interval2") ~ x1 + x2 + f1, data = d, dist = "gaussian",
               weights = wt, control = ctl)
fit0 <- survreg(Surv(contrib_lo, contrib_hi, type = "interval2") ~ 1, data = d, dist = "gaussian",
                weights = wt, control = ctl)
theta <- c(coef(fit), lnsigma = log(fit$scale))
k <- length(coef(fit))
X <- model.matrix(~ x1 + x2 + f1, data = d)

# Each row's score in (b, ln sigma), from its bounds l and u (infinite where
# missing): an exact value (l = u) by the normal density, any other row by
# P = Phi(b) - Phi(a), with a = (l - mu)/sigma and b = (u - mu)/sigma
mu <- drop(X %*% theta[1:k]); sigma <- fit$scale
l <- ifelse(is.na(d$contrib_lo), -Inf, d$contrib_lo)
u <- ifelse(is.na(d$contrib_hi), Inf, d$contrib_hi)
exact <- l == u
a <- (l - mu) / sigma; b <- (u - mu) / sigma
P <- ifelse(b < 0, pnorm(b) - pnorm(a), pnorm(-a) - pnorm(-b))
xphi <- function(t) ifelse(is.finite(t), t * dnorm(t), 0)
g_mu <- ifelse(exact, a / sigma, (dnorm(a) - dnorm(b)) / (sigma * P))
g_s <- ifelse(exact, a^2 - 1, (xphi(a) - xphi(b)) / P)
S <- cbind(X * g_mu, g_s) * d$wt

# The variance: vcov() is the observed information of the coefficients and
# ln(sigma); the robust and clustered sandwiches use it as the bread, with
# Stata's n/(n - 1) and G/(G - 1)
Hinv <- vcov(fit)
G <- length(unique(d$cluster_id))
V <- switch(se, oim = Hinv,
            robust = n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv,
            cluster = G / (G - 1) * Hinv %*% crossprod(rowsum(S, d$cluster_id)) %*% Hinv)
z_crit <- qnorm(0.975)

est_table <- function(est, se_) data.frame(estimate = est, se = se_, z = est / se_, p = 2 * pnorm(-abs(est / se_)),
                                          lower = est - z_crit * se_, upper = est + z_crit * se_)
coefs <- est_table(theta[1:k], sqrt(diag(V))[1:k])
sl <- sqrt(V[k + 1, k + 1])
lo_s <- theta[[k + 1]] - z_crit * sl
hi_s <- theta[[k + 1]] + z_crit * sl
scale <- data.frame(estimate = c(theta[[k + 1]], fit$scale), se = c(sl, fit$scale * sl),
                    lower = c(lo_s, exp(lo_s)), upper = c(hi_s, exp(hi_s)), row.names = c("ln sigma", "sigma"))
ll <- fit$loglik[2]
slopes <- 2:k
chi2 <- if (se == "oim" && !weights) 2 * (ll - fit0$loglik[2]) else
  drop(t(theta[slopes]) %*% solve(V[slopes, slopes], theta[slopes]))
model_fit <- list(n = n, ll = ll, aic = -2 * ll + 2 * (k + 1), bic = -2 * ll + (k + 1) * log(n), chi2 = chi2, df = k - 1,
                  p = pchisq(chi2, k - 1, lower.tail = FALSE))

# The four statistics at each row and their derivatives in mu, at the limits
# me_lower and me_upper (TOBIT_SPEC.md, Section 1): the latent mean xb, E(y)
# ("ystar"), E(y | me_lower < y < me_upper) ("e") and the probability
# between the limits ("pr")
stat <- function(s, mu, sigma, deriv = FALSE) {
  aa <- (me_lower - mu) / sigma; bb <- (me_upper - mu) / sigma
  P <- pnorm(bb) - pnorm(aa)
  lam <- (dnorm(aa) - dnorm(bb)) / P
  if (deriv)
    return(switch(s, xb = rep(1, length(mu)), pr = (dnorm(aa) - dnorm(bb)) / sigma, ystar = P,
                  e = 1 + (aa * dnorm(aa) - bb * dnorm(bb)) / P - lam^2))
  switch(s, xb = mu, pr = P, e = mu + sigma * lam,
         ystar = me_lower * pnorm(aa) + me_upper * pnorm(bb, lower.tail = FALSE) + P * (mu + sigma * lam))
}
# Average marginal effects: a covariate's average derivative, a factor
# level's average change from the reference level
ame <- function(s, th) {
  b <- th[1:k]; sigma <- exp(th[[k + 1]]); W <- sum(d$wt)
  avg <- function(XX, deriv = FALSE) sum(d$wt * stat(s, drop(XX %*% b), sigma, deriv)) / W
  out <- c(x1 = avg(X, TRUE) * b[["x1"]], x2 = avg(X, TRUE) * b[["x2"]])
  X0 <- X; X0[, c("f1Middle income", "f1High income")] <- 0
  for (lev in c("f1Middle income", "f1High income")) {
    X1 <- X0; X1[, lev] <- 1
    out[lev] <- avg(X1) - avg(X0)
  }
  out
}
# Delta-method standard errors with a central-difference Jacobian in theta
ames <- lapply(setNames(nm = c("xb", "ystar", "e", "pr")), function(s) {
  est <- ame(s, theta)
  J <- sapply(seq_along(theta), function(j) {
    h <- 1e-6 * max(1, abs(theta[[j]]))
    (ame(s, replace(theta, j, theta[[j]] + h)) - ame(s, replace(theta, j, theta[[j]] - h))) / (2 * h)
  })
  est_table(est, sqrt(diag(J %*% V %*% t(J))))
})
```
<!-- r-equivalent-intreg:end -->

**Bracket codes.** When the outcome is a bracket code, as in the analysis's "Bracket codes with cut points" mode, two lines make the bounds, and the block above then runs on them unchanged. Level $j$ of the code is bracket $j$, lowest first: `factor()` orders numeric codes by value and text codes alphabetically, so check the order, as the analysis's Brackets table lets you do. For the six bands as codes 1 to 6 in a variable `contrib_band`, with the cut points 0, 3, 6, 10 and 15 and both ends open ($m$ cut points give $m + 1$ brackets):

<!-- r-equivalent-intreg-brackets:begin -->
```r
cuts <- c(0, 3, 6, 10, 15); j <- as.integer(factor(data$contrib_band))
data$contrib_lo <- c(NA, cuts)[j]; data$contrib_hi <- c(cuts, NA)[j]
```
<!-- r-equivalent-intreg-brackets:end -->

With only the highest bracket open (the analysis's default; $m$ brackets), the second line takes `cuts[j]` and `c(cuts[-1], NA)[j]`; with only the lowest open, `c(NA, cuts[-length(cuts)])[j]` and `cuts[j]`; with both ends closed ($m - 1$ brackets), `cuts[-length(cuts)][j]` and `cuts[-1][j]`.

**Interactions and transformations.** The block below adds two examples, run after the first block above with the same settings. It uses its `d`, `n`, `G`, `ctl`, `l`, `u`, `exact`, `xphi()`, `est_table()` and `stat()`. Each example refits the model with `survreg()`, for `x1 * x2 + f1` and for `asinh(x1) + x2 + f1` in the design, with the block's scores and variance. The effect of `x1` on each statistic at a row is the statistic's derivative in $\mu$ times $\partial\mu/\partial x1$ (the chain rule). In the first model, $\partial\mu/\partial x1$ is the coefficient of `x1` plus the product's coefficient times `x2`. In the second it is $b/\sqrt{1 + x1^2}$. Averaged over the rows, it is the AME on each statistic. With every row's `x2` set to a value, it is the conditional effect there (Moderator values `-1 1`). Standard errors use the delta method with the block's central-difference Jacobian. The test suite runs both blocks for every standard-error type and with weights, and checks the four Marginal Effects tables and the Conditional Marginal Effects table of the same models in the analysis.

<!-- r-equivalent-intreg-terms:begin -->
```r
# Interactions and transformations in interval regression, after the block
# above (its settings, d, n, G, ctl, l, u, exact, xphi(), est_table() and
# stat())
# The block's fit, scores and variance for another design f
refit <- function(f) {
  m <- survreg(update(f, Surv(contrib_lo, contrib_hi, type = "interval2") ~ .), data = d, dist = "gaussian",
               weights = wt, control = ctl)
  th <- c(coef(m), lnsigma = log(m$scale))
  Xm <- model.matrix(f, d)
  mu <- drop(Xm %*% coef(m)); sigma <- m$scale
  a <- (l - mu) / sigma; b <- (u - mu) / sigma
  P <- ifelse(b < 0, pnorm(b) - pnorm(a), pnorm(-a) - pnorm(-b))
  S <- cbind(Xm * ifelse(exact, a / sigma, (dnorm(a) - dnorm(b)) / (sigma * P)),
             ifelse(exact, a^2 - 1, (xphi(a) - xphi(b)) / P)) * d$wt
  Hinv <- vcov(m)
  list(theta = th, k = length(coef(m)), V = switch(se, oim = Hinv,
    robust = n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv,
    cluster = G / (G - 1) * Hinv %*% crossprod(rowsum(S, d$cluster_id)) %*% Hinv))
}
# Each statistic's effect, averaged over the rows, from the design Xd and the
# rows' d mu / d x1, dx(b); with its delta-method SE
effects <- function(m, Xd, dx) {
  lapply(setNames(nm = c("xb", "ystar", "e", "pr")), function(s) {
    g <- function(th) {
      b <- th[1:m$k]
      sum(d$wt * stat(s, drop(Xd %*% b), exp(th[[m$k + 1]]), deriv = TRUE) * dx(b)) / sum(d$wt)
    }
    J <- sapply(seq_along(m$theta), function(j) {
      h <- 1e-6 * max(1, abs(m$theta[[j]]))
      (g(replace(m$theta, j, m$theta[[j]] + h)) - g(replace(m$theta, j, m$theta[[j]] - h))) / (2 * h)
    })
    est_table(g(m$theta), sqrt(drop(J %*% m$V %*% J)))
  })
}

# 1. An interaction. d mu / d x1 is the change in the design per unit of x1
# (x1 enters linearly) times b; averaged over the rows, the AME; with every
# row's x2 at -1 or 1, the conditional effects there
fo1 <- ~ x1 * x2 + f1
m1 <- refit(fo1)
effects_x1 <- function(dd) {
  Xd <- model.matrix(fo1, dd)
  D <- model.matrix(fo1, transform(dd, x1 = x1 + 1)) - Xd
  effects(m1, Xd, function(b) drop(D %*% b))
}
ame_interaction <- effects_x1(d)
cme_interaction <- list(`x2 = -1` = effects_x1(transform(d, x2 = -1)), `x2 = 1` = effects_x1(transform(d, x2 = 1)))

# 2. A transformation. With asinh(x1) in the design, d mu / d x1 is
# b / sqrt(1 + x1^2)
fo2 <- ~ asinh(x1) + x2 + f1
m2 <- refit(fo2)
ame_transformation <- effects(m2, model.matrix(fo2, d), function(b) b[["asinh(x1)"]] / sqrt(1 + d$x1^2))

ame_interaction
cme_interaction
ame_transformation
```
<!-- r-equivalent-intreg-terms:end -->

**Diagnostics (new in 1.2.0).** The block below, run after the two blocks above with the same settings, reproduces Interval Regression's heteroskedasticity test, normality test and link test. They are Tobit regression's, on the rows' intervals; see "Tobit and truncated regression in R" for what each shows.
- **The normality test's bootstrap** needs each draw mapped to an interval the data could have produced. With the bundled bands every row is one cell of the grid of the bounds (0, 3, 6, 10, 15), so a draw takes the cell it falls in. With bracket codes the cut points are the grid. When the rows of two bound variables do not form one grid, the test is blank.
- **The link test.** Stata's `linktest` refuses to run after `intreg`, so the analysis's Stata reference is the refit written out, `intreg lo hi _hat _hatsq`.

The test suite runs this block for every standard-error and weight case ([`tests/testthat/test-limreg-interval-r-equivalent.R`](tests/testthat/test-limreg-interval-r-equivalent.R)).

<!-- r-equivalent-intreg-diag:begin -->
```r
# Diagnostics in interval regression (new in 1.2.0), after the two blocks
# above (their settings, d, n, X, l, u, theta, k, ctl and refit()). The
# heteroskedastic fit's Hessian is numDeriv's (install.packages("numDeriv"))
library(numDeriv)
G <- length(unique(d$cluster_id))
# Each row's log likelihood, its derivatives in mu and ln sigma, and the
# third and fourth moment contributions: a value (l = u) or the interval [l, u]
rows <- function(mu, ls, l, u) {
  s <- exp(ls); pt <- l == u
  zl <- (l - mu) / s; zu <- (u - mu) / s
  P <- ifelse(zl > 0, pnorm(-zl) - pnorm(-zu), pnorm(zu) - pnorm(zl))
  fl <- ifelse(is.finite(zl), dnorm(zl), 0); fu <- ifelse(is.finite(zu), dnorm(zu), 0)
  a <- ifelse(is.finite(zl), zl, 0); b <- ifelse(is.finite(zu), zu, 0)
  list(ll = ifelse(pt, dnorm(zl, log = TRUE) - ls, log(P)),
       dm = ifelse(pt, zl / s, (fl - fu) / (s * P)), ds = ifelse(pt, zl^2 - 1, (a * fl - b * fu) / P),
       m3 = ifelse(pt, zl^3, ((a^2 + 2) * fl - (b^2 + 2) * fu) / P),
       m4 = ifelse(pt, zl^4 - 3, ((a^3 + 3 * a) * fl - (b^3 + 3 * b) * fu) / P))
}

# 1. Heteroskedasticity: ln sigma_i = s + z_i' gamma, by Newton from
# (b, ln sigma, 0)
Z <- cbind(1, X[, -1]); q <- ncol(Z) - 1
het_rows <- function(th) rows(drop(X %*% th[1:k]), drop(Z %*% th[-(1:k)]), l, u)
het_score <- function(th) { r <- het_rows(th); cbind(X * r$dm, Z * r$ds) * d$wt }
het_ll <- function(th) sum(d$wt * het_rows(th)$ll)
hess <- function(th) { H <- jacobian(function(t) colSums(het_score(t)), th); (H + t(H)) / 2 }
th <- c(theta, rep(0, q))
for (it in 1:100) {
  step <- solve(-hess(th), colSums(het_score(th)))
  st <- 1
  while (het_ll(th + st * step) < het_ll(th) - 1e-10 && st > 1e-8) st <- st / 2
  th <- th + st * step
  if (max(abs(st * step)) < 1e-10) break
}
Hinv <- solve(-hess(th))
gi <- (k + 2):(k + 1 + q)
hetTest <- if (se == "oim" && !weights) {
  lr <- 2 * (het_ll(th) - het_ll(c(theta, rep(0, q))))  # the likelihood ratio
  c(stat = lr, df = q, p = pchisq(lr, q, lower.tail = FALSE))
} else {
  S <- het_score(th)
  Vh <- if (se == "cluster") G / (G - 1) * Hinv %*% crossprod(rowsum(S, d$cluster_id)) %*% Hinv else
    n / (n - 1) * Hinv %*% crossprod(S) %*% Hinv
  W <- drop(th[gi] %*% solve(Vh[gi, gi], th[gi]))  # the Wald test of gamma
  c(stat = W, df = q, p = pchisq(W, q, lower.tail = FALSE))
}

# 2. Normality: CM and its bootstrap p-value, each draw mapped to the cell of
# the grid of the bounds it falls in, (-Inf, 0], (0, 3], ..., (15, Inf), and
# refitted by survreg(). This sets R's random-number generator
cm_stat <- function(th, l, u) {
  r <- rows(drop(X %*% th[1:k]), th[[k + 1]], l, u)
  Gm <- cbind(X * r$dm, r$ds, r$m3, r$m4)
  sum(qr.fitted(qr(Gm), rep(1, n))^2)
}
grid <- sort(unique(c(d$contrib_lo, d$contrib_hi)))
B <- 499
cmTest <- c(CM = NA, B = B, p = NA)
if (se != "cluster" && !weights) {
  cm <- cm_stat(theta, l, u)
  mu <- drop(X %*% theta[1:k]); sigma <- exp(theta[[k + 1]])
  set.seed(12345, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  cms <- rep(NA, B); db <- d
  for (r in 1:B) {
    j <- findInterval(mu + sigma * rnorm(n), grid, left.open = TRUE) + 1
    db$contrib_lo <- c(NA, grid)[j]; db$contrib_hi <- c(grid, NA)[j]
    mb <- survreg(Surv(contrib_lo, contrib_hi, type = "interval2") ~ x1 + x2 + f1, data = db, dist = "gaussian", control = ctl)
    if (mb$iter < ctl$iter.max) cms[r] <- cm_stat(c(coef(mb), log(mb$scale)), c(-Inf, grid)[j], c(grid, Inf)[j])
  }
  cmTest <- c(CM = cm, B = B, p = (1 + sum(cms >= cm, na.rm = TRUE)) / (sum(!is.na(cms)) + 1))
}

# 3. The link test: the model refitted on [1, eta, eta^2] with the same
# bounds, SE type and weights
d$hat <- drop(X %*% theta[1:k]); d$hatsq <- d$hat^2
m1 <- refit(~ hat + hatsq)
s1 <- sqrt(diag(m1$V))[2:3]
linkTest <- cbind(estimate = m1$theta[2:3], se = s1, z = m1$theta[2:3] / s1, p = 2 * pnorm(-abs(m1$theta[2:3] / s1)))

hetTest
cmTest
linkTest
```
<!-- r-equivalent-intreg-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled data, for each statistic (the limits 0 and 15). The margins plot: each statistic, averaged over the rows, with `x1` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `x1` with `x2` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `x2` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-limreg-interval-r-equivalent.R`](tests/testthat/test-limreg-interval-r-equivalent.R)).

<!-- r-equivalent-intreg-grids:begin -->
```r
# The plots' grids in interval regression (new in 1.2.0), after the blocks
# above (their settings, d, stat(), est_table() and refit()); every
# statistic, with the Marginal Effects limits 0 and 15
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
m0 <- refit(~ x1 + x2 + f1)
X0 <- function(dd) model.matrix(~ x1 + x2 + f1, data = dd)
stats_of <- function(g) lapply(setNames(nm = c("xb", "ystar", "e", "pr")), function(s) {
  J <- sapply(seq_along(m0$theta), function(j) {
    h <- 1e-6 * max(1, abs(m0$theta[[j]]))
    (g(s, replace(m0$theta, j, m0$theta[[j]] + h)) - g(s, replace(m0$theta, j, m0$theta[[j]] - h))) / (2 * h)
  })
  est_table(g(s, m0$theta), sqrt(drop(J %*% m0$V %*% J)))
})
pred <- function(dd) { X <- X0(dd); function(s, th) sum(d$wt * stat(s, drop(X %*% th[1:m0$k]), exp(th[[m0$k + 1]]))) / sum(d$wt) }
eff <- function(dd) {
  X <- X0(dd); D <- X0(transform(dd, x1 = x1 + 1)) - X
  function(s, th) sum(d$wt * stat(s, drop(X %*% th[1:m0$k]), exp(th[[m0$k + 1]]), deriv = TRUE) * drop(D %*% th[1:m0$k])) / sum(d$wt)
}
marginsGrid <- lapply(grid("x1"), function(g) stats_of(pred(at("x1", g))))
effectGrid <- lapply(grid("x2"), function(g) stats_of(eff(at("x2", g))))
marginsGrid[[1]]
effectGrid[[1]]
```
<!-- r-equivalent-intreg-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `x1` and `x2`, on each statistic with the Marginal Effects limits 0 and 15, on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Where any latent mean is at or below 0, the analysis leaves the latent mean's ey/ex and ey/dx blank and shows dy/ex. The analysis shows one table for each statistic ticked under Marginal Effects. Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-limreg-interval-r-equivalent.R`](tests/testthat/test-limreg-interval-r-equivalent.R)).

<!-- r-equivalent-intreg-elas:begin -->
```r
# Elasticities in interval regression (new in 1.2.0), after the blocks above
# (their settings, d, stat(), m0 and X0()); one row per statistic
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
tst <- c("xb", "ystar", "e", "pr")
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X
  if (means) { X <- mrow(X, d$wt); D <- mrow(D, d$wt) }
  function(th) {
    mu <- drop(X %*% th[1:m0$k]); sg <- exp(th[[m0$k + 1]]); db <- drop(D %*% th[1:m0$k])
    list(y = matrix(sapply(tst, function(s) stat(s, mu, sg)), length(mu)),
         s = matrix(sapply(tst, function(s) stat(s, mu, sg, deriv = TRUE) * db), length(mu)))
  }
}
elasticities <- elas_of(parts, m0$theta, m0$V, c("x1", "x2"), d$wt, tst)
elasticities
```
<!-- r-equivalent-intreg-elas:end -->

### Panel regression in R

The blocks below reproduce Panel Regression's Coefficients, Time Effects, Unit Means, Model Fit, Variance Components and Specification Tests tables for the bundled Simulated household panel and Simulated unbalanced household panel: `savings_pct` on `income_k`, `debt_ratio` and `educ_yrs`, with `employment` and `region` in Factors, `household` as the Unit and `year` as the Time. Load the data first, as above, with `system.file("data", "sim_panel.omv", package = "raidermetrics")`, run the first block with its three settings set to match the analysis, then the block of the estimator. They use `lm()`, sandwich, and plm (2.6-7) for between estimation, with the rest in base R where plm does not match the analysis: its random effects stops with time effects on a balanced panel and with the Mundlak means, and `within_intercept()` does not give fixed effects' clustered intercept SE (see "Relation to R defaults"). The tests are computed by hand: the $F$ test of the unit effects, the LM test, the Mundlak test, the classic Hausman test with Stata's `sigmamore` and the generalized inverse, and, as the Mundlak test with clustered standard errors, the robust Hausman test. The test suite runs these blocks exactly as printed here, on both panels, for every estimator, standard-error, weight and time-effects case, and checks that they reproduce the analysis's tables ([`tests/testthat/test-panelreg-r-equivalent.R`](tests/testthat/test-panelreg-r-equivalent.R)).

<!-- r-equivalent-panelreg:begin -->
```r
# R equivalent: Panel Regression with plm, sandwich and base R, for the
# bundled "Simulated household panel" or "Simulated unbalanced household
# panel": savings_pct on income_k, debt_ratio and educ_yrs, with employment
# and region in Factors, household as the Unit and year as the Time. `data`
# is the data frame. Set the three settings to match the analysis, run this
# block, then the block of the estimator.
library(plm)
library(sandwich)
se      <- "cluster"  # "cluster" (Cluster-robust (by unit)) or "model"
weights <- FALSE      # TRUE: hh_weight in Probability Weights (Pooled OLS, FE and FD)
two_way <- FALSE      # TRUE: Time effects (two-way)

d <- data[order(data$household, data$year), ]
d$household <- factor(d$household)
d$yr <- factor(d$year)  # the time effects, relative to the first year
# the weights normalized to sum to N, as Stata does with probability weights
d$w <- if (weights) d$hh_weight / mean(d$hh_weight) else 1
fo <- savings_pct ~ income_k + debt_ratio + educ_yrs + employment + region
if (two_way) fo <- update(fo, . ~ . + yr)
y <- d$savings_pct
id <- d$household
N <- nrow(d); n <- nlevels(id); G <- n  # the clusters are the units
Ti <- as.vector(table(id))

# The coefficient table: t tests with df degrees of freedom, z tests with
# df = Inf; the confidence level is the analysis's (95%)
coef_table <- function(b, V, df, level = 0.95) {
  s <- sqrt(diag(V))[names(b)]
  q <- qt(1 - (1 - level) / 2, df)
  data.frame(est = b, se = s, stat = b / s, p = 2 * pt(-abs(b / s), df), lower = b - q * s, upper = b + q * s)
}
# A Wald test of the coefficients `which`
wald <- function(b, V, which) {
  chi2 <- drop(b[which] %*% solve(V[which, which], b[which]))
  c(chi2 = chi2, df = length(which), p = pchisq(chi2, length(which), lower.tail = FALSE))
}
# The F test of the coefficients `which`, with df2 denominator degrees of
# freedom
ftest <- function(b, V, which, df2) {
  w <- wald(b, V, which)
  c(F = w[["chi2"]] / w[["df"]], df1 = w[["df"]], df2 = df2, p = pf(w[["chi2"]] / w[["df"]], w[["df"]], df2, lower.tail = FALSE))
}
# Least squares on the columns of Xv, a column collinear with earlier ones
# dropped (as Stata drops it)
ls_fit <- function(yv, Xv) {
  Xv <- Xv[, !is.na(coef(lm(yv ~ 0 + Xv))), drop = FALSE]
  fit <- lm(yv ~ 0 + Xv)
  names(fit$coefficients) <- colnames(Xv)
  fit
}
# Columns that vary within some unit (the time-varying ones)
varies <- function(X) apply(X, 2, function(v) max(abs(v - ave(v, id))) > 1e-10 * max(1, abs(v)))
# Squared correlation, 0 when either side is constant
r2corr <- function(a, b) if (sd(a) < 1e-8 || sd(b) < 1e-8) 0 else cor(a, b)^2
```

```r
# Pooled OLS: lm(), with the clustered variance by vcovCL(type = "HC1"),
# which is Stata's G/(G - 1) x (N - 1)/(N - K)
fit <- lm(fo, d, weights = w)
b <- coef(fit)[!is.na(coef(fit))]
V <- if (se == "cluster") vcovCL(fit, cluster = id, type = "HC1") else vcov(fit)
df <- if (se == "cluster") G - 1 else fit$df.residual
coefs <- coef_table(b, V, df)
model_fit <- c(N = N, units = n, r2 = summary(fit)$r.squared, ftest(b, V, names(b)[-1], df))
coefs; model_fit
```

```r
# Fixed effects: the regression on deviations from the unit means, with the
# grand means added back, so that the intercept is the average of the unit
# intercepts (Stata's _cons). The time-invariant columns (educ_yrs, region)
# drop out. plm(model = "within") gives the same slopes, and its
# vcovHC(method = "arellano", type = "sss", cluster = "group") times
# (N - k)/(N - k - 1) the same clustered variance; within_intercept() does
# not give this intercept's clustered standard error.
X <- model.matrix(fo, d)[, -1]
X <- X[, varies(X), drop = FALSE]
k <- ncol(X)
within <- function(v) v - ave(v, id) + sum(d$w * v) / sum(d$w)
Z <- cbind("(Intercept)" = 1, apply(X, 2, within))
fit <- lm(within(y) ~ 0 + Z, weights = d$w)
b <- setNames(coef(fit), colnames(Z))
V <- if (se == "cluster")
    vcovCL(fit, cluster = id, type = "HC0", cadjust = FALSE) * G / (G - 1) * (N - 1) / (N - k - 1) else
    vcov(fit) * (N - k - 1) / (N - n - k)
dimnames(V) <- list(names(b), names(b))
df <- if (se == "cluster") G - 1 else N - n - k
coefs <- coef_table(b, V, df)
# R-squared within (weighted), between and overall (from the fitted values
# without the unit effects); sigma_u, sigma_e and rho
e <- residuals(fit)
rss <- sum(d$w * e^2)
xb <- drop(X %*% b[-1]) + b[[1]]
u <- tapply(y - xb, id, mean)
sigma_e <- sqrt(rss / (N - n - k))
model_fit <- c(N = N, units = n, r2_within = 1 - rss / sum(d$w * (y - ave(y, id))^2),
               r2_between = cor(tapply(y, id, mean), tapply(xb, id, mean))^2, r2_overall = cor(y, xb)^2,
               ftest(b, V, names(b)[-1], df))
var_comp <- c(sigma_u = sd(u), sigma_e = sigma_e, rho = var(u) / (var(u) + sigma_e^2))
# The F test that all unit effects are zero (model-based, unweighted): the
# pooled regression on the same columns against the fixed-effects one
rss_pooled <- sum(residuals(lm(y ~ X))^2)
F_units <- (rss_pooled - rss) / (n - 1) / (rss / (N - n - k))
spec_tests <- c(F = F_units, df1 = n - 1, df2 = N - n - k, p = pf(F_units, n - 1, N - n - k, lower.tail = FALSE))
fe <- list(b = b, V = V, sigma_e = sigma_e)  # for the Hausman test
coefs; model_fit; var_comp; spec_tests
```

```r
# Random effects: GLS with Swamy and Arora's variance components, in Baltagi
# and Chang's form on unbalanced panels (Stata's xtreg, re sa); z tests.
# plm(fo, pdata.frame(d, index = c("household", "year")), model = "random",
# random.models = c("within", "between")) gives the same fit, and
# plm::vcovHC(method = "arellano", type = "sss", cluster = "group") the same
# clustered variance, without time effects; with them on a balanced panel it
# stops, because its between regression keeps the time dummies' unit means,
# which are constant. plm's default components differ on unbalanced panels.
X <- model.matrix(fo, d)
# sigma_e from the within regression on the time-varying columns
Xw <- X[, -1][, varies(X[, -1]), drop = FALSE]
fw <- ls_fit(y - ave(y, id), apply(Xw, 2, function(v) v - ave(v, id)))
sigma_e2 <- sum(residuals(fw)^2) / (N - n - fw$rank)
# sigma_u from the between regression on the unit means
Xm <- rowsum(X, id) / Ti
fb <- ls_fit(drop(rowsum(y, id)) / Ti, Xm)
Xm <- Xm[, names(coef(fb)), drop = FALSE]
eb <- residuals(fb)
sigma_u2 <- if (length(unique(Ti)) == 1) sum(eb^2) / (n - fb$rank) - sigma_e2 / Ti[1] else
  (sum(Ti * eb^2) - (n - fb$rank) * sigma_e2) / (N - sum(diag(solve(crossprod(Xm * sqrt(Ti)), crossprod(Xm * Ti)))))
sigma_u2_raw <- sigma_u2
sigma_u2 <- max(sigma_u2, 0)  # a negative estimate is set to 0
theta_unit <- 1 - sqrt(sigma_e2 / (Ti * sigma_u2 + sigma_e2))
theta <- theta_unit[as.integer(id)]  # one value per row
# GLS: OLS on the quasi-demeaned data, each row less theta times its unit's mean
qd <- function(v) v - theta * ave(v, id)
fit <- ls_fit(qd(y), apply(X, 2, qd))
b <- coef(fit)
V <- if (se == "cluster") vcovCL(fit, cluster = id, type = "HC1") else vcov(fit)
dimnames(V) <- list(names(b), names(b))
coefs <- coef_table(b, V, Inf)
test <- wald(b, V, names(b)[-1])
xb <- drop(X[, names(b)] %*% b)
model_fit <- c(N = N, units = n, r2_within = r2corr(xb - ave(xb, id), y - ave(y, id)),
               r2_between = r2corr(tapply(xb, id, mean), tapply(y, id, mean)), r2_overall = r2corr(xb, y), test)
var_comp <- c(sigma_u = sqrt(sigma_u2), sigma_e = sqrt(sigma_e2), rho = sigma_u2 / (sigma_u2 + sigma_e2),
              theta_min = min(theta_unit), theta_median = unname(quantile(theta_unit, 0.5, type = 2)),
              theta_max = max(theta_unit))
# Breusch and Pagan's LM test from the pooled OLS residuals (Baltagi and Li's
# form for unbalanced panels), its p-value half the chi-squared(1) tail; 0
# with p = 1 when sigma_u is estimated at 0
e <- residuals(lm(fo, d))
A <- 1 - sum(tapply(e, id, sum)^2) / sum(e^2)
LM <- if (sigma_u2 > 0) N^2 / 2 * A^2 / (sum(Ti^2) - N) else 0
spec_tests <- c(LM = LM, df = 1, p = if (LM > 0) pchisq(LM, 1, lower.tail = FALSE) / 2 else 1)
re <- list(b = b, V = V, rmse = sqrt(sum(residuals(fit)^2) / (N - fit$rank)))  # for the Hausman test
coefs; model_fit; var_comp; spec_tests
```

```r
# Random effects with the Mundlak correction (correlated random effects):
# the unit means of the time-varying columns added. Run after the
# random-effects block, whose theta it uses: the means do not change the
# variance components. (plm's random effects on the augmented formula stops,
# because its between regression keeps the means beside the covariates' own
# means.)
M <- apply(X[, -1][, varies(X[, -1]), drop = FALSE], 2, ave, id)
colnames(M) <- paste("Mean of", colnames(M))
fit <- ls_fit(qd(y), apply(cbind(X, M), 2, qd))  # a mean equal to another column drops
b <- coef(fit)
V <- if (se == "cluster") vcovCL(fit, cluster = id, type = "HC1") else vcov(fit)
dimnames(V) <- list(names(b), names(b))
coefs <- coef_table(b, V, Inf)
means <- grep("^Mean of", names(b), value = TRUE)
test <- wald(b, V, setdiff(names(b)[-1], means))  # the model test leaves out the means
# The Mundlak test: the means jointly zero. With se <- "cluster" it is also
# the fully robust Hausman test
mundlak <- wald(b, V, means)
coefs; test; mundlak
```

```r
# Between: plm, OLS on the unit means; model-based standard errors only
p <- pdata.frame(d, index = c("household", "year"))
fit <- plm(fo, p, model = "between")
b <- coef(fit)
V <- vcov(fit)
coefs <- coef_table(b, V, n - length(b))
xb <- drop(model.matrix(fo, d)[, names(b)] %*% b)
model_fit <- c(N = N, units = n, r2_within = r2corr(xb - ave(xb, id), y - ave(y, id)),
               r2_between = summary(fit)$r.squared[["rsq"]], r2_overall = r2corr(xb, y),
               ftest(b, V, names(b)[-1], n - length(b)))
coefs; model_fit
```

```r
# First differences: each row less the row of the same unit one time step
# earlier, the step the greatest common divisor of the steps within units.
# A row after a gap has no previous row (plm's model = "fd" differences
# across gaps). The time effects enter in levels, relative to the first
# year with a difference
gcd <- function(a, b) if (b < 0.5) a else gcd(b, a %% b)
steps <- unlist(tapply(d$year, id, diff))
step <- Reduce(gcd, steps[steps > 0])
prev <- match(paste(id, d$year - step), paste(id, d$year))
ok <- !is.na(prev)
X <- model.matrix(update(fo, . ~ . - yr), d)[, -1]
DX <- X[ok, , drop = FALSE] - X[prev[ok], , drop = FALSE]
DX <- DX[, apply(abs(DX), 2, max) > 1e-10 * pmax(1, apply(abs(X), 2, max)), drop = FALSE]
dy <- y[ok] - y[prev[ok]]
fd <- data.frame(dy, DX, check.names = FALSE)
if (two_way) fd$yr <- factor(d$year[ok])
fit <- lm(dy ~ ., fd, weights = d$w[ok])
b <- coef(fit)
# the clusters are the units with a difference: droplevels(), because
# vcovCL() counts a factor's unused levels as clusters
V <- if (se == "cluster") vcovCL(fit, cluster = droplevels(id[ok]), type = "HC1") else vcov(fit)
G_fd <- length(unique(id[ok]))
df <- if (se == "cluster") G_fd - 1 else fit$df.residual
coefs <- coef_table(b, V, df)
model_fit <- c(N = sum(ok), units = G_fd, r2 = summary(fit)$r.squared, ftest(b, V, names(b)[-1], df))
coefs; model_fit
```

```r
# The classic Hausman test (model-based standard errors): fixed against
# random effects over the coefficients they share, both variances scaled to
# the random-effects sigma (Stata's sigmamore), the generalized inverse by
# svd(), df the rank. The difference is scaled by the fixed-effects
# variance's diagonal first, so that the rank does not depend on the
# covariates' units (hausman.ado does not scale). Run the fixed-effects and
# random-effects blocks first, with se <- "model". With cluster-robust
# standard errors the robust form is the Mundlak test of the block above
common <- intersect(names(fe$b)[-1], names(re$b)[-1])
Vfe <- (re$rmse / fe$sigma_e)^2 * fe$V[common, common]
sc <- sqrt(diag(Vfe))
D <- (Vfe - re$V[common, common]) / outer(sc, sc)
dif <- (fe$b[common] - re$b[common]) / sc
s <- svd(D)
keep <- s$d > max(s$d) * length(common) * 1e-9
H <- drop(dif %*% s$v[, keep] %*% diag(1 / s$d[keep], sum(keep)) %*% t(s$u[, keep]) %*% dif)
hausman <- c(chi2 = H, df = sum(keep), p = pchisq(H, sum(keep), lower.tail = FALSE))
hausman
```
<!-- r-equivalent-panelreg:end -->

**Interactions and transformations.** The block below adds two examples for fixed effects, run after the first block above with the same settings. It uses its `d`, `y`, `id`, `N`, `n`, `G`, `varies()` and `coef_table()`. The first example is `savings_pct ~ income_k * educ_yrs`. `educ_yrs` does not vary within a household, so fixed effects absorb its own effect, but its product with `income_k` varies and is estimated. The effect of `income_k` is `b[income_k] + b[income_k:educ_yrs] * educ_yrs`. Its average over the rows is the AME. At chosen years of education (Moderator values `12 16`), it gives the conditional effects. Each is a linear combination $g'b$ with standard error $\sqrt{g'Vg}$. The second example fits `asinh(income_k)`, the inverse hyperbolic sine, which accepts the unbalanced panel's one non-positive income. Its effect per unit of `income_k` is `b / sqrt(1 + income_k^2)`, averaged over the rows. `plm(savings_pct ~ income_k * educ_yrs, model = "within")` gives the same slopes. The test suite runs the blocks for both standard-error types, with weights and with time effects, and checks the AME and Conditional Marginal Effects tables of the same models in the analysis.

<!-- r-equivalent-panelreg-terms:begin -->
```r
# Interactions and transformations under fixed effects, after the first block
# above (its settings, d, y, id, N, n, G, varies() and coef_table()), with
# that block's fixed-effects steps for the formula f
fe_fit <- function(f) {
  if (two_way) f <- update(f, . ~ . + yr)
  X <- model.matrix(f, d)[, -1]
  X <- X[, varies(X), drop = FALSE]  # educ_yrs drops out; its product does not
  k <- ncol(X)
  within <- function(v) v - ave(v, id) + sum(d$w * v) / sum(d$w)
  Z <- cbind("(Intercept)" = 1, apply(X, 2, within))
  fit <- lm(within(y) ~ 0 + Z, weights = d$w)
  b <- setNames(coef(fit), colnames(Z))
  V <- if (se == "cluster")
      vcovCL(fit, cluster = id, type = "HC0", cadjust = FALSE) * G / (G - 1) * (N - 1) / (N - k - 1) else
      vcov(fit) * (N - k - 1) / (N - n - k)
  dimnames(V) <- list(names(b), names(b))
  list(b = b, V = V, df = if (se == "cluster") G - 1 else N - n - k)
}
# A linear combination g'b with its SE, t test and 95% interval
lincom <- function(m, g) {
  t <- coef_table(c(est = sum(g * m$b)), matrix(drop(g %*% m$V %*% g), 1, 1, dimnames = list("est", "est")), m$df)
  unlist(t)
}
wmean <- function(v) sum(d$w * v) / sum(d$w)

# 1. An interaction. The effect of income_k is b_income_k +
# b_income_k:educ_yrs * educ_yrs: averaged over the rows, the AME; at 12 and
# 16 years of education, the conditional effects
m1 <- fe_fit(savings_pct ~ income_k * educ_yrs + debt_ratio + employment)
g1 <- function(v) (names(m1$b) == "income_k") + v * (names(m1$b) == "income_k:educ_yrs")
ame_interaction <- lincom(m1, g1(wmean(d$educ_yrs)))
cme_interaction <- rbind(`educ_yrs = 12` = lincom(m1, g1(12)), `educ_yrs = 16` = lincom(m1, g1(16)))

# 2. A transformation. With asinh(income_k) in the model the effect of
# income_k is b / sqrt(1 + income_k^2), averaged over the rows
m2 <- fe_fit(savings_pct ~ asinh(income_k) + debt_ratio + employment)
ame_transformation <- lincom(m2, (names(m2$b) == "asinh(income_k)") * wmean(1 / sqrt(1 + d$income_k^2)))

ame_interaction
cme_interaction
ame_transformation
```
<!-- r-equivalent-panelreg-terms:end -->

**Wooldridge's test (new in 1.2.0).** The block below, run after the first block above with the same settings, reproduces the serial-correlation row of Specification Tests. It tests the idiosyncratic errors for first-order serial correlation, so it is the same whatever the estimator. The steps:
1. Regress the first differences of the outcome on those of the predictors, without an intercept.
2. Regress the residuals on their own lag, also without an intercept, with the cluster-robust variance by unit.
3. Test the slope against -0.5, its value with no serial correlation.

A unit needs three consecutive times to enter step 2. Cluster-robust standard errors, the analysis's default, are valid whether or not there is serial correlation. The result equals Stata's `xtserial`, and the R reference is this by-hand computation: `plm::pwfdtest()` reports a statistic about 4% different on the bundled panel. Under probability weights the test is blank (NA here), as `xtserial` takes no weights. The test suite runs this block on the balanced and unbalanced panels with and without time effects ([`tests/testthat/test-panelreg-r-equivalent.R`](tests/testthat/test-panelreg-r-equivalent.R)).

<!-- r-equivalent-panelreg-diag:begin -->
```r
# Wooldridge's test for serial correlation in Panel Regression (new in
# 1.2.0), after the first block above (its settings, d and fo)
Xp <- model.matrix(fo, d)[, -1, drop = FALSE]
key <- paste(d$household, d$year)
prev <- match(paste(d$household, d$year - 1), key)  # the row one year earlier
ok <- !is.na(prev)
dy <- d$savings_pct[ok] - d$savings_pct[prev[ok]]
DX <- Xp[ok, , drop = FALSE] - Xp[prev[ok], , drop = FALSE]
DX <- DX[, colSums(DX != 0) > 0, drop = FALSE]  # columns that never change drop out
e <- rep(NA, nrow(d)); e[ok] <- residuals(lm(dy ~ DX - 1))
lag <- e[prev]
use <- !is.na(e) & !is.na(lag)
rho <- sum(e[use] * lag[use]) / sum(lag[use]^2)
sg <- rowsum(lag[use] * (e[use] - rho * lag[use]), as.character(d$household[use]))
Gs <- nrow(sg)
seRho <- sqrt(Gs / (Gs - 1) * sum(sg^2) / sum(lag[use]^2)^2)
Fs <- ((rho + 0.5) / seRho)^2
serialTest <- if (weights) c(F = NA, df1 = NA, df2 = NA, p = NA) else
  c(F = Fs, df1 = 1, df2 = Gs - 1, p = pf(Fs, 1, Gs - 1, lower.tail = FALSE))
serialTest
```
<!-- r-equivalent-panelreg-diag:end -->

**The plots' grids (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the values the margins plot and the effect plot draw on the bundled panel, fixed effects. The margins plot: the prediction for the average unit, averaged over the rows, with `income_k` set to each of 50 values from its minimum to its maximum. The effect plot: the average marginal effect of `income_k` with `debt_ratio` set to each of 50 values. Each comes with its delta-method standard error and interval at the confidence level. The band is pointwise: where it excludes zero, the effect at that value of `debt_ratio` differs from zero; it is not a band for the curve as a whole. The plot's other choice, at the means, puts every row at the means row instead (each factor level's indicator at its share, as 1.1.0's Marginal Effects at the Means do). The test suite runs this block for every standard-error and weight case and checks every value against the analysis's ([`tests/testthat/test-panelreg-r-equivalent.R`](tests/testthat/test-panelreg-r-equivalent.R)).

<!-- r-equivalent-panelreg-grids:begin -->
```r
# The plots' grids in Panel Regression (fixed effects; new in 1.2.0), after
# the blocks above (their settings, d, fe_fit(), lincom() and wmean()). The
# prediction uses the average unit's intercept; first differences draw no
# margins plot
grid <- function(v) min(d[[v]]) + (0:49) * (max(d[[v]]) - min(d[[v]])) / 49
at <- function(v, value) { dd <- d; dd[[v]] <- value; dd }
m0 <- fe_fit(savings_pct ~ income_k + debt_ratio + educ_yrs + employment + region)
X0 <- function(dd) {
  X <- model.matrix(if (two_way) ~ income_k + debt_ratio + educ_yrs + employment + region + yr else
                      ~ income_k + debt_ratio + educ_yrs + employment + region, dd)
  colnames(X)[1] <- "(Intercept)"
  X[, names(m0$b), drop = FALSE]
}
marginsGrid <- t(sapply(grid("income_k"), function(g) lincom(m0, apply(X0(at("income_k", g)), 2, wmean))))
effectGrid <- t(sapply(grid("debt_ratio"), function(g) lincom(m0, names(m0$b) == "income_k")))
head(marginsGrid)
head(effectGrid)
```
<!-- r-equivalent-panelreg-grids:end -->

**Elasticities (new in 1.2.0).** The block below, run after the blocks above with the same settings, reproduces the Average Elasticities and the Elasticities at the Means of `income_k` and `debt_ratio` under fixed effects on the bundled data. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative in the covariate, ey/ex is the average of $s x/\hat y$ over the rows, dy/ex the average of $s x$, and ey/dx the average of $s/\hat y$. At the means, each is taken at the means row, with $x$ at its mean. The standard errors are by the delta method, here with the gradient by central differences (the analysis's is analytic). Where any prediction is at or below 0, the analysis leaves ey/ex and ey/dx blank and shows dy/ex. Stata's `margins` computes them after `xtreg, fe`, `xtreg, re` and `regress`, and refuses them after `xtreg, be`, so the analysis departs from Stata in the first three. `educ_yrs`, which does not vary within households, has no elasticity under fixed effects: the analysis leaves its rows blank. Under first differences there is no predicted level, so the analysis shows dy/ex only. A log or IHS outcome gives no general elasticities. Factors have no elasticity. The test suite runs this block for the same cases as the grids and checks every value the analysis shows ([`tests/testthat/test-panelreg-r-equivalent.R`](tests/testthat/test-panelreg-r-equivalent.R)).

<!-- r-equivalent-panelreg-elas:begin -->
```r
# Elasticities in Panel Regression (fixed effects; new in 1.2.0), after the
# blocks above (their settings, d, m0 and X0()); the prediction uses the
# average unit's intercept, as the margins plot does
delta_el <- function(g, b, V) {
  h <- 1e-6 * pmax(abs(b), 1)
  J <- matrix(sapply(seq_along(b), function(k) (g(b + h[k] * (seq_along(b) == k)) - g(b - h[k] * (seq_along(b) == k))) / (2 * h[k])),
              ncol = length(b))
  cbind(est = g(b), se = sqrt(pmax(rowSums((J %*% V) * J), 0)))
}
# parts(dv, means) gives, for the data with v moved by 1 (dv), a function of
# the parameters returning each row's prediction y and its derivative s in v
# (one column per scale); at the means, the one means row
elas_of <- function(parts, theta, V, vars, wt, scales = "") {
  out <- list()
  for (at in c("average", "means")) for (v in vars) {
    dv <- d
    dv[[v]] <- dv[[v]] + 1
    p <- parts(dv, at == "means")
    x <- if (at == "means") sum(wt * d[[v]]) / sum(wt) else d[[v]]
    w <- if (at == "means") 1 else wt
    for (kind in c("eyex", "dyex", "eydx")) {
      g <- function(b) {
        r <- p(b)
        colSums(w * switch(kind, eyex = r$s * x / r$y, dyex = r$s * x, eydx = r$s / r$y)) / sum(w)
      }
      out[[length(out) + 1]] <- data.frame(at = at, variable = v, kind = kind, scale = scales, delta_el(g, theta, V))
    }
  }
  do.call(rbind, out)
}
mrow <- function(M, wt) matrix(colSums(M * wt) / sum(wt), 1, dimnames = list(NULL, colnames(M)))
parts <- function(dv, means) {
  X <- X0(d); D <- X0(dv) - X
  if (means) { X <- mrow(X, d$w); D <- mrow(D, d$w) }
  function(b) list(y = X %*% b, s = D %*% b)
}
elasticities <- elas_of(parts, m0$b, m0$V, c("income_k", "debt_ratio"), d$w)
elasticities
```
<!-- r-equivalent-panelreg-elas:end -->

## Relation to R defaults

Common R tools give different standard errors and tests by default. The tables show what each default gives and how to reproduce the module's results. "Rel. diff." is the largest relative difference from the module's value; the module's values agree with Stata's references within $10^{-6}$ (see "How it was validated").

### Linear regression

Every entry was checked by running R 4.5.3 on the simulated data (sandwich 3.1.3, lmtest 0.9.40, estimatr 2.0.1, fixest 0.14.2). Where an entry names one of the module's standard-error types, R's SEs and $p$-values agree with the module's within $10^{-12}$ (relative).

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `sandwich::vcovHC(fit)` | `type = "HC3"` | Robust (HC3). For Robust (HC1), its SEs differ by up to 0.26% | `type = "HC1"` for Robust (HC1). The default for Robust (HC3) |
| `sandwich::vcovCL(fit, cluster = ~g)` | for an `lm` fit, `type = "HC1"` and `cadjust = TRUE`, i.e. $\frac{G}{G-1}\frac{n-1}{n-k}$ | Clustered (CR1), with and without weights | The default |
| `lmtest::coeftest(fit, vcov = V)` and `lmtest::coefci()` | $t$ on the model's residual degrees of freedom, $n-k$ | With a clustered `V`, $p$-values and intervals that are too narrow. For x2, $p$ = 8.3e-08 instead of 3.7e-06. For x1, the lower bound is 0.3923 instead of 0.3890 | `df = G - 1` with clustered SEs. The default otherwise |
| `estimatr::lm_robust()` | `se_type = "HC2"` with $n-k$ degrees of freedom; with `clusters`, `"CR2"` with Bell–McCaffrey degrees of freedom for each coefficient (23.5 to 28.0 here) | HC2, which is neither HC1 nor HC3 (up to 0.07% and 0.19% apart). CR2 SEs up to 3.1% from CR1's, and its $F$ is 37.79 against the module's 38.20 | `se_type = "stata"`, which gives HC1, or CR1 with $G-1$ degrees of freedom |
| `fixest::feols()` | IID SEs; with `cluster = ~g`, `ssc(K.adj = TRUE, G.adj = TRUE, t.df = "min")` | Classical, and Clustered (CR1) with $t$ on $G-1$ degrees of freedom. `vcov = "hetero"` gives HC1 | The defaults. Its Wald test (`fitstat(fit, "wald")`) has the same statistic, 38.199, but uses $(q, n-k)$ degrees of freedom, not $(q, G-1)$ |
| `summary(lm(...))` | Classical inference | "F-statistic: 94.29 on 4 and 1995 DF", the classical $F$, which is unchanged by any robust `V` computed afterwards. "Residual standard error: 1.542", equal to the module's root MSE without weights | The module's $F$ equals it only with Classical SEs (HC1 gives 73.42, CR1 38.20) |
| `summary(lm(..., weights = w))` | Weighted classical inference | "Residual standard error: 2.402" and "F-statistic: 87.32" | Root MSE is `sigma * sqrt(n / sum(w))` = 1.578. $F$ is the Wald test with the robust or clustered `V` (58.96 with HC1) |
| `lmtest::bptest(fit)` (1.2.0) | `studentize = TRUE`, Koenker's form, on the model's regressors | Breusch–Pagan with **Breusch–Pagan variables** at Predictors: 15.907 on 4 df, the module's value | `bptest(fit, ~ fitted(fit), data = d)` for Fitted values, the module's default: 6.149 on 1 df. `studentize = FALSE` gives the original statistic, 34.06, which assumes normal errors |
| `lmtest::resettest(fit)` (1.2.0) | `power = 2:3`, `type = "fitted"` | $F$ = 0.840 on (2, 1993) | `power = 2:4`: $F$ = 0.743 on (3, 1992), the module's (the 2nd to 4th powers, as `estat ovtest`) |
| `shapiro.test(resid(fit))` (1.2.0) | | W and $p$ equal to the module's (W = 0.97705 on 2,000 rows) | The default. It stops above 5,000 rows ("sample size must be between 3 and 5000"); the module computes Shapiro–Wilk from 3 rows up, with a footnote outside 4 to 2,000, as `swilk` does |
| `qqnorm(resid(fit))` (1.2.0) | positions `ppoints(n)`, $(i - 1/2)/n$ for $n > 10$, on the standard normal | The same shape on another horizontal scale: −3.48 to 3.48 here | `mean(e) + sd(e) * qnorm((1:n) / (n + 1))` against `sort(e)`: Stata's `qnorm`, the module's Q-Q plot (−5.07 to 5.07 here) |

### Binary regression

Every entry was checked by running R 4.5.3 on the simulated binary data (sandwich 3.1.3, marginaleffects 1.0.0, fixest 0.14.2), with `fit <- glm(ybin ~ x1 + x2 + f1, family = binomial, data = d)` and `n` = 2,000. The separation rows use variables built from the data for the purpose. [`validation/27_r_readme_defaults.R`](validation/27_r_readme_defaults.R) recomputes every entry of this table and the next, and stops if either shows a number or message other than R's.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `glm(family = binomial)`, outcome coded 1/2 or 0/1/2 | stops | "y values must be 0 <= y <= 1" | The module rejects these outcomes too, with a message saying what form is required |
| `glm(family = binomial)`, outcome a factor with three levels | runs, with no warning | The first level against all the others: the coefficients are identical to those of the collapsed outcome | The module rejects an outcome with three or more categories; use Ordered Regression |
| `glm(family = binomial)`, outcome a factor with two levels | the second level is the event | For `ybin_f` (No, Yes): the event is Yes, and the coefficients equal those of `ybin` exactly | The module's default is the same; the Event level box can choose the other level |
| `vcov(fit)` with `binomial("probit")` | the expected information | SEs 0.9929 to 1.0001 times the module's model-based SEs. For logit the two informations coincide: the SEs agree within $2.6 \times 10^{-8}$, and within $1.4 \times 10^{-12}$ after refitting from `glm()`'s own estimate (`start = coef(fit)`), because `vcov()` uses the weights of `glm()`'s last iteration but one | The observed information, computed by hand (probit). For logit, the default, or the refit for full precision |
| `sandwich::vcovHC(fit)` | `type = "HC3"` | SEs 1.0018 to 1.0033 times the module's robust SEs (logit). `type = "HC1"` gives $\frac{n}{n-k}$, 1.0010 times. No type gives Stata's $\frac{n}{n-1}$ | `vcovHC(fit, type = "HC0") * n / (n - 1)`: rel. diff. $1.9 \times 10^{-9}$ (logit). For probit the bread is the expected information as well, 0.9861 to 1.0005 times, so the bread must be computed by hand |
| `sandwich::vcovCL(fit, cluster = ~cluster_id)` | for a `glm` fit, `type = "HC0"` with `cadjust = TRUE`, i.e. $\frac{G}{G-1}$ | Clustered SEs, rel. diff. $6.1 \times 10^{-9}$ (logit). For probit, 0.9859 to 1.0016 times, from the expected-information bread | The default (logit); the bread by hand (probit) |
| `fixest::feglm(…, cluster = ~cluster_id)` | `ssc(K.adj = TRUE, G.adj = TRUE)` | The clustered variance times $\frac{n-1}{n-k}$ = 1.0020 | Stata's logit has no $\frac{n-1}{n-k}$ factor |
| `glm(family = binomial, weights = w)` | treats `w` as frequency weights | The warning "non-integer #successes in a binomial glm!". The estimates equal the module's (rel. diff. $3.1 \times 10^{-15}$), but `vcov()` gives SEs 0.545 to 0.624 times the module's weighted robust SEs | `vcovHC(fit, type = "HC0") * n / (n - 1)` or `vcovCL(fit, cluster = ~cluster_id)` on the weighted fit: rel. diff. $1.1 \times 10^{-9}$ and $1.3 \times 10^{-9}$ |
| `AIC()` on a weighted `glm` | each row as `round(w)` trials | 5407.80, with no warning; the pseudo-likelihood gives 5443.51 | Hidden, with a footnote: neither is a valid information criterion under probability weights. Unweighted, `AIC()` and `BIC()` equal the module's (2282.303 and 2310.308) |
| `glm()` with a factor level whose 60 rows all have $y = 1$ | no warning | "Converged" after 15 iterations, with the level's coefficient 17.93 (SE 302.6) for logit and 6.37 (SE 75.6) for probit | The module omits the level and its rows, with a WARNING Notice, as Stata does |
| `glm()` with a covariate that separates the outcome completely | a warning | "glm.fit: algorithm did not converge", and estimates anyway: 53.98 (SE 18,169) after 25 iterations | Rejected: the estimates do not exist |
| `marginaleffects::avg_slopes(fit)` | model-based `vcov(fit)` | The AMEs of a logit fit: rel. diff. $5.6 \times 10^{-10}$ (estimates) and $2.7 \times 10^{-8}$ (SEs) | The default for logit with model-based SEs. Its `datagrid()` sets f1 to its most frequent level, Low income, so it cannot reproduce marginal effects at the means, which set each factor indicator to its sample proportion |

### Ordered regression

Every entry was checked by running R 4.5.3 on the simulated ordinal data (MASS 7.3.65, ordinal 2026.7-26, sandwich 3.1.3, marginaleffects 1.0.0, brant 0.3-0), with `fit <- ordinal::clm(factor(y_ord) ~ x1 + x2 + f1, data = d)`. Where an entry uses a tight fit, it is `clm.control(gradTol = 1e-12, relTol = 1e-12)`. `clm`'s thresholds have the module's signs and values; `MASS::polr` uses the same form.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `MASS::polr()` and `ordinal::clm()`, numeric outcome | stop | "response must be a factor"; "response in 'formula' needs to be a factor" | `factor(y_ord)`, which sorts numeric codes, as the module orders them |
| `MASS::polr(…, Hess = TRUE)` | `optim()` and its numerical Hessian | Estimates within $2.8 \times 10^{-5}$ (logit) and $5.0 \times 10^{-6}$ (probit) of the module's, SEs within $1.1 \times 10^{-5}$ and $1.4 \times 10^{-6}$. `summary()` labels the statistic "t value", though it is a normal $z$ | `clm()`, which uses Newton's method and the analytic Hessian |
| `ordinal::clm()` | `method = "Newton"`, `gradTol = 1e-06`, `relTol = 1e-06` | Estimates within $4.1 \times 10^{-10}$ and SEs within $1.1 \times 10^{-10}$ | The default |
| `sandwich::sandwich(fit)` | multiplier 1 | SEs 0.9997 times the module's robust SEs | `sandwich(fit) * n / (n - 1)`: rel. diff. $1.1 \times 10^{-15}$ |
| `sandwich::vcovCL(fit, cluster = ~cluster_id)` | `type = "HC0"` with `cadjust = TRUE`, i.e. $\frac{G}{G-1}$ | Clustered SEs, rel. diff. $2.8 \times 10^{-15}$ | The default |
| `clm(…, weights = w)` | `vcov()` treats `w` as frequency weights | The estimates equal the module's ($1.9 \times 10^{-15}$), but the model-based SE of x1 is 0.0267 against the module's weighted robust 0.0484 | `sandwich(fit) * n / (n - 1)` on the weighted fit: rel. diff. $1.4 \times 10^{-15}$ |
| `marginaleffects::avg_slopes(fit)` | `numderiv = "fdforward"` | One row per term and outcome. The AMEs agree ($6.2 \times 10^{-9}$), but their SEs are up to $4.6 \times 10^{-6}$ from the module's | `numderiv = "richardson"`: SEs within $1.2 \times 10^{-8}$ |
| `clm(…, nominal = ~ x2)` (x2 varying) | $P(y \le j) = F(\theta_j + x_2\delta_j - \dots)$ | x2's coefficients are minus the module's (rel. diff. $1.4 \times 10^{-16}$). **Warning:** `marginaleffects::avg_slopes()` on this fit silently leaves out x2, with no message: it returns the effects of x1 and f1 only. Separately, on any `clm()` fit, `predict(type = "prob")` stops with "non-conformable arguments" when the new data hold the outcome and its values there do not cover every category: leave the outcome out of the new data (ordinal 2026.7-26, marginaleffects 1.0.0). `sandwich::estfun()` stops: "estimating functions for scale regression not implemented yet" | Negate $\delta_j$. Robust and clustered SEs and the AMEs need scores and margins written by hand (the README's "Ordered regression in R" does so) |
| `brant::brant(polr_fit)` | Brant's test on `polr` | Omnibus 11.174 against the module's 11.164 (rel. diff. $9.1 \times 10^{-4}$), and the per-predictor statistics up to $2.4 \times 10^{-4}$ off. It is not `polr()`'s precision: on a `polr()` fit within $3 \times 10^{-13}$ of `clm()`'s the numbers are the same. It has two causes. (1) Its binary logits are fitted at `glm()`'s default tolerance; fitted to convergence, the per-predictor statistics match the module's within $10^{-7}$. (2) It fills the lower off-diagonal blocks of the slopes' covariance without transposing them; that changes only the overall statistic, to 11.172 with converged logits | Brant's formula with the binary logits fitted to convergence, as the module and SPost13's `brant` compute it. The module's Brant test matches its Stata reference from SPost13's `brant` (`tests/testthat/test-ordreg-parity-stata.R`) |
| `polr()` and `clm()`, two categories | | `polr()` stops: "response must have 3 or more levels"; `clm()` fits the binary model | The module rejects an outcome with two categories and points to Binary Regression |
| `polr()` and `clm()`, a level of the outcome with no rows | | `polr()` keeps the empty level silently and fits four thresholds; `clm()` drops it (thresholds 1\|2, 2\|4, 4\|5) | The module drops it, as `clm()` and Stata do, with an INFO Notice |
| A factor level whose 60 rows are all in the lowest category | | `polr()`: −16.59 (SE $4 \times 10^{-8}$), with no warning. `clm()`: −25.58, with "Hessian is numerically singular" | The module omits the level and its rows, with a WARNING Notice (the coefficient does not exist) |

### Multinomial regression

Every entry was checked by running R 4.5.3 (nnet 7.3-20, VGAM 1.1-14, sandwich 3.1-3, lmtest 0.9-40, marginaleffects 1.0.0) on the data of [`validation/28_stata_multinomial_behavior.do`](validation/28_stata_multinomial_behavior.do): the bundled data's predictors with another draw of a four-category outcome, so the numbers differ slightly from the bundled data's. The entries marked "bundled data" were checked on the bundled data, for the block above ("Multinomial regression in R"). `fit <- nnet::multinom(y ~ x1 + x2 + f1, data = d)`; the full comparison is in [`MULTINOMIAL_SPEC.md`](MULTINOMIAL_SPEC.md), Section 2.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `nnet::multinom()` | the first level is the base | The module's default base, for a factor | The default |
| `VGAM::vglm(…, family = multinomial)` | the **last** level is the base | Coefficients against the last category | `multinomial(refLevel = 1)` |
| `nnet::multinom()` | `maxit = 100`, `abstol = 1e-4`, `reltol = 1e-8` | Convergence code 0, but coefficients $4.9 \times 10^{-5}$ from the maximum | `reltol = 1e-16, abstol = 1e-300`: within $8.7 \times 10^{-11}$. Bundled data, weighted: still $1.1 \times 10^{-6}$ at those tolerances, and a new search from its estimates does not move; one Newton step brings it within $4.2 \times 10^{-14}$ |
| `sandwich::sandwich(fit)` | multiplier 1 | Robust SEs without Stata's $n/(n-1)$ | `sandwich(fit) * n / (n - 1)`: rel. diff. $1.4 \times 10^{-9}$ from Stata |
| `sandwich::vcovCL(fit, cluster = ~cluster_id)` | $\frac{G}{G-1}$ | Clustered SEs, rel. diff. $1.7 \times 10^{-9}$ from Stata | The default |
| `multinom(…, weights = w)` | treats `w` as frequency weights | The module's estimates (within `multinom`'s convergence error), but the model-based SE of [Bus]x1 is 0.0409 against the weighted robust 0.0726 | The sandwich above, on the weighted fit made with `model = TRUE` (next row) |
| `sandwich(fit)`, `vcovCL(fit)` on a weighted `multinom()` fit | `multinom(…, model = FALSE)` | **Silently wrong.** sandwich's `estfun()` reads the weights from `model.frame(fit)`, and nnet rebuilds that frame without them unless the fit kept its own, so the scores are unweighted. Bundled data: robust and clustered SEs up to 65% from the analysis's, with no message | `multinom(…, weights = w, model = TRUE)`: then equal to the sandwich written out, to the last digit |
| `lmtest::coeftest(fit)` | — | Stops: "length of 'dimnames' [2] not equal to array extent", because `coef()` of a `multinom()` fit is a matrix (bundled data) | The $z$ tests written out from `coef()` and the variance |
| `marginaleffects::avg_slopes(fit)` | `numderiv = "fdforward"` | Every outcome's AMEs, but SEs up to $8.7 \times 10^{-6}$ from Stata's | `numderiv = "richardson"`: within $5.9 \times 10^{-9}$. Its `datagrid()` sets factors to their most frequent level, so it cannot reproduce marginal effects at the means |
| `multinom()`, two categories | runs | The binary logit | The module rejects an outcome with two categories and points to Binary Regression |
| `multinom()` with a separated outcome | convergence code 0, no warning | **Warning:** large coefficients reported as converged, for every separation case tried, with no message. Bundled data, with every High income row set to Bus: the level's coefficient for Bus is 23.4, and `vcov()` gives all three of its coefficients standard errors near zero (at most $2.4 \times 10^{-10}$), because it inverts the nearly singular Hessian with a generalized inverse (`solve()` gives 3,378 to 14,940). To spot it: a coefficient far larger than the others with a standard error near zero, or an empty cell in `table(f1, y)` | Rejected, or a level all in one outcome omitted (see the known behaviors) |
| The multinomial probit | no CRAN package fits it by maximum likelihood | MNP, bayesm and the others are Bayesian, or, like `mlogit(probit = TRUE)`, estimate correlated errors, a different model | The module's probit; Stata's `mprobit` |

### Fractional regression

Every entry was checked by running R 4.5.3 (sandwich 3.1-3, marginaleffects 1.0.0) on the data of [`validation/36_stata_fractional_behavior.do`](validation/36_stata_fractional_behavior.do), the bundled data's predictors with another draw of a fractional outcome, with `fit <- glm(y ~ x1 + x2 + f1, family = quasibinomial(link), data = d)`. The code under "Fractional regression in base R" reproduces the module on the bundled data; the full comparison is in [`FRACTIONAL_SPEC.md`](FRACTIONAL_SPEC.md), Section 2.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `glm(family = quasibinomial(link))` | `epsilon = 1e-8` | The module's estimator; coefficients within $3.0 \times 10^{-9}$ (logit) of the maximum, but $8.7 \times 10^{-7}$ (probit) | `glm.control(epsilon = 1e-14)`, then Newton steps, as in the base-R code |
| `glm(family = binomial(link))` | | The same estimates, with the warning "non-integer #successes in a binomial glm!" | `quasibinomial` |
| `vcov(fit)` | the expected information times the Pearson dispersion (0.350 here) | Neither the robust SEs nor the model-based ones | Robust: below. Model-based: the inverse observed information at scale 1 |
| `sandwich::sandwich(fit)` | multiplier 1; the expected information as the bread | Logit: robust SEs without $n/(n-1)$ (rel. diff. $2.5 \times 10^{-4}$). Probit: $8.2 \times 10^{-3}$ off, from the bread | `sandwich(fit) * n / (n - 1)` (logit); the observed-information bread by hand (probit) |
| `sandwich::vcovCL(fit, cluster = ~cluster_id)` | $\frac{G}{G-1}$; the expected information as the bread | Logit: the module's clustered SEs ($2.3 \times 10^{-10}$). Probit: $8.4 \times 10^{-3}$ off | The default (logit); the bread by hand (probit) |
| `summary(fit)` | $t$ tests, with the estimated dispersion | | $z$ tests with the robust or clustered SEs |
| `logLik(fit)`, `AIC(fit)` | | `NA` for `quasibinomial` | The module reports the log pseudolikelihood, and no AIC or BIC |
| `marginaleffects::avg_predictions(fit, by = "f1")` | averages the predictions within each observed level | A different quantity from `margins f1`, $1.7 \times 10^{-2}$ apart | `variables = "f1"`, which sets every row to each level |
| `glm(quasibinomial)` with a separated outcome | | `converged = TRUE` and no warning, at a tight tolerance, in every separation case tried but one | Rejected, or a level all at 0 or all at 1 omitted (see the known behaviors) |
| The CRAN packages fracreg 1.1.0 and frm 1.2.2 (archived) | `glm`'s tolerance; the expected-information bread; no $G/(G-1)$ | Stata's robust SEs only with non-default options | Not used as references |

### Count regression

Every entry was checked by running R 4.5.3 (MASS 7.3.65, sandwich 3.1-3) on the data of [`validation/exploration/c0_stata_count.do`](validation/exploration/c0_stata_count.do): the bundled data's predictors, an exposure and other draws of a count outcome, so the numbers differ from the bundled data's. Unless an entry says otherwise, the outcome is overdispersed (its variance 6.0 times its mean), with `fit <- glm(y ~ x1 + x2 + f1 + offset(log(e)), family = poisson, data = d)` and `nb <- MASS::glm.nb(y ~ x1 + x2 + f1 + offset(log(e)), data = d)`. The code under "Count regression in base R" reproduces the module on the bundled data; the full comparison is in [`COUNT_SPEC.md`](COUNT_SPEC.md), Section 2.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `vcov(fit)` (Poisson) | the working weights of `glm()`'s last iteration | Model-based SEs within $6.3 \times 10^{-9}$ | The inverse observed information at the estimate, as in the base-R code |
| `sandwich::vcovHC(fit, type = "HC1")` | $\frac{n}{n-k}$ | Robust SEs 0.10% from the module's | `sandwich(fit) * n / (n - 1)`: rel. diff. $8.3 \times 10^{-9}$ |
| `sandwich::vcovCL(fit, cluster = ~cluster_id)` | $\frac{G}{G-1}$ | Clustered SEs, rel. diff. $8.0 \times 10^{-9}$ | The default |
| `glm(family = poisson)` with `glm.control(epsilon = 1e-14)` | the rank tolerance `min(1e-07, epsilon/1000)` | An exactly collinear column is kept: "did not converge", with coefficients up to $3.4 \times 10^{12}$ | Find collinear columns at the default tolerance first; the base-R code fits at the default and polishes by Newton steps |
| `MASS::glm.nb()` | `epsilon = 1e-8` | Coefficients $2.2 \times 10^{-8}$ from the maximum ($1.6 \times 10^{-8}$ at `epsilon = 1e-14`) | Newton steps on the joint likelihood, as in the base-R code |
| `vcov(nb)` | the expected information of the coefficients, with $\theta = 1/\alpha$ held fixed | SEs up to 1.64% from the module's model-based SEs (x1), almost all from the expected rather than the observed information | The observed information of the coefficients and $\ln\alpha$ together, as in the base-R code |
| `sandwich::sandwich(nb)`, `sandwich::vcovCL(nb, cluster = ~cluster_id)` | $\theta$ treated as known | Robust and clustered SEs up to 3.5% and 4.0% from the module's | The scores of the coefficients and $\ln\alpha$ together, as in the base-R code |
| `summary(nb)` | $\theta = 1/\alpha$ and `SE.theta` | The dispersion as $\theta$, not $\alpha$ or $\ln\alpha$ | $\ln\alpha$ and $\alpha$, as Stata reports them |
| The test of $\alpha = 0$ | none built in | | $2(\ell_{\text{NB}} - \ell_{\text{P}})$, with the $p$-value half the $\chi^2(1)$ upper tail |
| `glm.nb()` on data with no overdispersion | | On an underdispersed outcome, $\theta = 33{,}184$, with the warning "iteration limit reached" | The Poisson estimates, with $\alpha = 0$ and a Notice |
| `AIC(fit)` on a weighted fit | the weights as frequencies | A number with no warning (21,166.63 here); for `glm.nb`, $\theta$ is counted as a parameter | Hidden with weights. Unweighted, `AIC()` and `BIC()` equal the module's |
| `glm()` and `glm.nb()`, an outcome that is not a whole number | | One warning for each distinct non-integer value, such as "non-integer x = 1.500000", from the AIC computation; the fit is kept | Poisson: fitted, with a Notice. Negative binomial: rejected |
| `offset(log(e))`, an exposure at or below 0 | | A 0 stops `glm()` with the misleading "NA/NaN/Inf in 'y'"; a negative value gives the warning "NaNs produced", and the row is dropped silently | Rejected, with the number of rows |
| `glm(family = poisson)` with a factor level whose 40 rows are all 0 | no warning | `converged = TRUE`, with coefficients up to 15.3 in absolute value (29.3 at `epsilon = 1e-14`) | The level is omitted with its rows, with a WARNING Notice |

**Zero-inflated models.** Every entry was checked by running R 4.5.3 with pscl 1.5.9 on the bundled Simulated late payments, `late_payments_zi` on x1, x2 and f1 with the exposure and with x2 and f1 in the inflation equation, and, for the last two rows, on edge-case variables built from it ([`validation/exploration/z0_r_zi.R`](validation/exploration/z0_r_zi.R); the full comparison is in [`COUNT_SPEC.md`](COUNT_SPEC.md), Section 9, Z0 a and d). `fit <- pscl::zeroinfl(late_payments_zi ~ x1 + x2 + f1 + offset(log(months_observed)) | x2 + f1, dist = "poisson", data = d)`, or `dist = "negbin"`.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `pscl::zeroinfl()` | `optim()`'s BFGS with its own tolerance | ZIP coefficients within $1.0 \times 10^{-5}$ of the maximum, but ZINB's up to $3.6 \times 10^{-3}$ away, though its log likelihood is only $5.7 \times 10^{-8}$ short | `zeroinfl.control(reltol = 1e-15)`: within $1.4 \times 10^{-8}$ (ZIP) and $4.8 \times 10^{-7}$ (ZINB). The base-R code uses Newton's method on the analytic information |
| `zeroinfl(y ~ x1 + x2)` | with no `\|` in the formula, the count predictors are also the inflation predictors | | `y ~ x \| z` for other inflation predictors, `y ~ x \| 1` for the intercept alone |
| `vcov(fit)` | the inverse of `optim()`'s finite-difference Hessian | Model-based SEs within $7.5 \times 10^{-7}$ (ZIP) and $2.4 \times 10^{-5}$ (ZINB; $1.0 \times 10^{-6}$ at the tight tolerance) | The analytic observed information, as in the base-R code |
| `sandwich::sandwich(fit)`, `sandwich::vcovCL(fit, cluster = ~cluster_id)` | the numerical Hessian as the bread; for ZINB, $\theta$'s row and column left out | ZIP: `sandwich(fit) * n / (n - 1)` and `vcovCL(fit, type = "HC0", cadjust = TRUE)` within $1.5 \times 10^{-6}$ and $1.9 \times 10^{-6}$. **ZINB: robust SEs up to 56% and clustered up to 59% from the module's** | The scores of both equations' coefficients and $\ln\alpha$ together, as in the base-R code |
| `summary(fit)`, ZINB | $\theta = 1/\alpha$ and `Log(theta)` | The dispersion as $\theta$ | $\ln\alpha = -\ln\theta$, and $\alpha$ |
| `zeroinfl(…, weights = w)` | frequency weights | The probability-weighted point estimates (within $2.4 \times 10^{-6}$), with the warning "non-integer #successes in a binomial glm!" from its starting `glm()` | Robust or clustered SEs on the weighted fit, as above |
| `pscl::vuong()` | Vuong's statistic, with normal $p$-values | Not valid for zero inflation (see "Zero-inflated models" above) | The Zero Inflation table |
| `zeroinfl()`, an outcome with no zeros | stops | "invalid dependent variable, minimum count is not zero" | Rejected, with a message that there are no zeros to model |
| `zeroinfl()` where the estimates do not exist | `converged = TRUE` | In every separation and boundary case tried, largest coefficients of 11.9 to 1,045 and largest SEs of 30.9 to 31,468; warnings only from its starting `glm()`, or from `solve()` | Rejected, or reported as the model without zero inflation (see above) |

### Tobit and truncated regression

Every entry was checked by running R 4.5.3 (survival 3.8-6, censReg 0.5-40, truncreg 0.2-5) on the bundled data or on T0's exploration data ([`validation/exploration/t0_r_tobit.R`](validation/exploration/t0_r_tobit.R) and [`validation/59_r_tobit_reference.R`](validation/59_r_tobit_reference.R); the full comparison is in [`TOBIT_SPEC.md`](TOBIT_SPEC.md), Section 2). `AER::tobit()` is a wrapper of `survival::survreg(Surv(…), dist = "gaussian")`, with a value at a limit counted as censored there.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `survreg(…, dist = "gaussian")` (`AER::tobit()`) | `rel.tolerance = 1e-9` | Coefficients within $2.9 \times 10^{-9}$ of the maximum, and `vcov()` the observed information of the coefficients and $\log$(scale) | `survreg.control(rel.tolerance = 1e-12)`: within $3.6 \times 10^{-15}$ |
| `survreg(…, robust = TRUE)`, `survreg(…, cluster = g)` | no finite-sample multiplier | Robust SEs without $n/(n-1)$, clustered without $G/(G-1)$ | `vcov(fit) * n / (n - 1)` and `* G / (G - 1)`, as in the R code above |
| `survreg(…, weights = w)` | frequency weights | The probability-weighted estimates, with model-based SEs that treat $w$ as counts | `robust = TRUE` (or `cluster =`) with the multiplier |
| `censReg::censReg()` | limits as single numbers only | Model-based SEs within $8.8 \times 10^{-9}$ | No robust or clustered SEs and no weights. Its `margEff()` gives marginal effects at the means on $E(y)$, with a derivative, not a discrete change, for a factor level |
| `truncreg::truncreg()` | one limit (`direction = "left"` or `"right"`), its own tolerance | On the bundled data, coefficients $1.0 \times 10^{-2}$ (relative) from the maximum | The R code above, with Newton's method on the analytic information |
| `truncreg::truncreg()`, a value at the truncation point | | Fits anyway, with only "NaNs produced" | The module rejects values at or beyond a limit |
| The four statistics and their marginal effects | none built in for `survreg` | | The formulas in the R code above |
| Existence | not checked | `survreg` and censReg report a factor level all at a limit as converged with no warning (coefficients 5.9 and 5.5), and `survreg` reports an exact fit of the uncensored values as converged with a log likelihood of 17,040 | Rejected, or the level omitted with its rows (see "When the estimates do not exist" above) |

### Interval regression

Every entry was checked by running R 4.5.3 (survival 3.8-6) on the bundled bands and on the validation data ([`validation/exploration/i0_r_intreg.R`](validation/exploration/i0_r_intreg.R) and [`validation/65_r_interval_reference.R`](validation/65_r_interval_reference.R); [`TOBIT_SPEC.md`](TOBIT_SPEC.md), Section 6, "I0 result").

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `survreg(Surv(lo, hi, type = "interval2") ~ …, dist = "gaussian")` | `rel.tolerance = 1e-9` | Near the maximum, with `vcov()` the observed information of the coefficients and $\log$(scale) | `survreg.control(rel.tolerance = 1e-12)`: the coefficients within $1.5 \times 10^{-15}$ on the bands |
| `survreg(…, robust = TRUE)`, `survreg(…, cluster = g)` | the dfbeta residuals | **Wrong variances for rows with both bounds:** the residuals of those rows are not their influence, and do not sum to zero at the maximum. With Stata's multipliers, the robust variance is off by up to 11.8% on the bands and the clustered variance by up to 639% | The sandwich by hand from each row's score, as in the R code above |
| `survreg(…, weights = w)` | frequency weights | The probability-weighted estimates, with model-based SEs that treat $w$ as counts | The robust or clustered sandwich by hand |
| The four statistics and their marginal effects | none built in | | The formulas in the R code above, at the limits `me_lower` and `me_upper` |
| Existence | not checked | No warning on a factor level whose rows are all open on one side, or on a covariate that predicts the open rows (coefficients 5.9 and 62.8) | Rejected, or the level omitted with its rows (see "When the estimates do not exist" above) |

### Panel regression

Every entry was checked by running R 4.5.3 with plm 2.6-7 and sandwich on the validation panels ([`validation/71_r_panel_reference.R`](validation/71_r_panel_reference.R), and the exploration scripts of [`PANEL_SPEC.md`](PANEL_SPEC.md), Section 2).

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `plm(model = "random")` | `random.method = "swar"` | On unbalanced panels, other variance components than Stata's `xtreg, re sa` or its default `xtreg, re` ($\hat\sigma_u$ 0.7387, against 0.7402 with `sa` and 0.7732 without, on P0's unbalanced panel) | `random.models = c("within", "between")`, or the components by hand, as in the R code above |
| `plm(model = "random")` with `factor(year)` on a balanced panel, or with the Mundlak means | | Stops: its between regression keeps the time dummies' or the means' constant columns | The GLS step by hand, as in the R code above |
| `plm(model = "within")` with `vcovHC(type = "sss", cluster = "group")` | | The clustered variance off by the factor $(N-k-1)/(N-k)$ (0.17% on P0's panel) | Multiply by $(N-k)/(N-k-1)$ |
| `within_intercept()` | | Stata's intercept and its model-based SE, but not its clustered SE (off by $6 \times 10^{-4}$ relative) | The regression on the demeaned data plus the grand means, as in the R code above |
| `plm(model = "fd")` | | Differences across gaps: 470 rows where Stata's `D.` gives 353 on P0's unbalanced panel | The differences by hand, from the row one time step earlier |
| `pdata.frame()` with a repeated unit-time pair | a warning | The data are used | The module rejects them, as `xtset` does |
| `phtest(fe, re)` | | The absolute value of the statistic, with `solve()` and df the number of coefficients: a difference of the variances that is not positive definite gives a positive statistic with a small p-value (+55.88 where Stata reports −55.88) | `sigmamore` and the generalized inverse by hand, as in the R code above |
| `phtest(method = "aux")` | | **The wrong coefficients tested** when a covariate is time-invariant, because it takes them by position (65.15 instead of 48.93 on P0's panel). It also builds the regression with an intercept of 1 and plm's own $\theta$, so on an unbalanced panel it differs from Stata's `estat mundlak` even without time-invariant covariates (90.61 against 85.48 on P0's panel): the difference P0 saw between the robust Hausman and Mundlak tests came from this construction, not from the tests | The Mundlak test with clustered SEs by hand, as in the R code above |
| `plmtest(type = "bp")` | | The LM statistic, with the two-sided p-value | Half the $\chi^2(1)$ tail, as `xttest0` |
| `vcovHC()` on a weighted plm fit | | Refuses | `lm()` with `weights =` and `sandwich::vcovCL()`, as in the R code above |
| `sandwich::vcovCL(cluster = f)` with a factor `f` | | Counts unused levels as clusters (after first differences, the units with no difference) | `droplevels(f)` |
| `plm::pwfdtest(f, data = pdata)` (1.2.0) | `h0 = "fd"`: serial correlation in the differenced errors | plm calls it Wooldridge's first-difference test, but it tests the first-difference estimator's own assumption, not the null of `xtserial` and the module (no serial correlation in the errors in levels): $F$ = 58.31 on (1, 598) on the bundled panel, with `savings_pct` on `income_k`, `debt_ratio`, `educ_yrs`, `employment` and `region` | `h0 = "fe"` tests that null, but with another variance and other degrees of freedom: $F$ = 41.51 on (1, 598), against the module's 43.55 on (1, 149), Stata's `xtserial`. The two regressions by hand, as the R code above does |

### Interactions, squares and transformations

<!-- Source: X9's runs of 2026-11-19 (R 4.5.3, marginaleffects 1.0.0, sandwich 3.1-3, jmvcore 2.7.35; tests/testthat/test-crosscheck-marginaleffects.R and the X9 work folder's checks), and INTERACTIONS_SPEC.md Section 9.5, item 1, and Section 16 for slopes() with log(x) and for decomposeFormula(). -->

Every entry was checked by running R 4.5.3 (marginaleffects 1.0.0, sandwich 3.1-3, jmvcore 2.7.35) on the bundled data, in [`tests/testthat/test-crosscheck-marginaleffects.R`](tests/testthat/test-crosscheck-marginaleffects.R) and in the checks of [`INTERACTIONS_SPEC.md`](INTERACTIONS_SPEC.md), Sections 9.5 and 16.

| R tool | Its default | What the default gives | To match the module |
|---|---|---|---|
| `lm()`, `glm()` with `x1 * x2`, `x1 * f1` or `I(x1^2)` | `*` expands to the main effects and the product | The module's coefficients; the README's "… in R" blocks reproduce its effects by hand | The formula as is |
| `marginaleffects::avg_slopes(fit)` on such a fit | each variable's slope by a finite difference in the data, every term included; the delta method's Jacobian by `numderiv = "fdforward"` | The module's average and conditional effects within $6.7 \times 10^{-9}$ (logit, Poisson), but their SEs up to $1.9 \times 10^{-5}$ off (Poisson, robust) | `numderiv = "richardson"`: every estimate and SE within $3.6 \times 10^{-8}$ |
| `slopes()` with `log(x)` or `asinh(x)` in the formula | the slope per unit of $x$, as the module's | Per row, $5.6 \times 10^{-7}$ to $7.1 \times 10^{-6}$ from the exact $b/x$ or $b/\sqrt{x^2+1}$ at its default step | The chain rule by hand, as the README's blocks do |
| `marginaleffects::datagrid()` | covariates at their means, factors at their most frequent level | Not the marginal effects at the means, which set each factor indicator to its share of the sample | By hand |
| `model.matrix(~ x1 + f1:x2)` | a slope of x2 for every level of f1 | Not the module's model, which codes levels 2 to $L$ (see the departures above) | `~ x1 + x2 + f1:x2`, or the level columns by hand |
| `jmvcore::decomposeFormula(~ x1*x2)` | | `x1 + x2`: the interaction is lost (see "Using the syntax in R") | `~ x1 + x2 + x1:x2` |
| `lm()` with $-\infty$ in a covariate | stops | "NA/NaN/Inf in 'x'" | The module treats the row as missing |

## For developers

Besides the package, the repository holds the records and tools behind it. None of them is in the module that jamovi installs: a `.jmo` holds only the package (`DESCRIPTION`, `NAMESPACE`, `LICENSE`, `NEWS.md`, `R/`, `inst/`, `data/`, and, when built with R 4.6, `README.md`), the analyses' definitions from `jamovi/`, and the bundled datasets.

- **`R/`** holds two layers:
  - the estimators, plain R functions with no jamovi dependency (`ols_fit()`, `binreg_fit()`, `ordreg_fit()`, `mnreg_fit()`, `fracreg_fit()`, `countreg_fit()`, `limreg_fit()` and `panelreg_fit()`);
  - the jamovi layer: each analysis's `*.b.R`, and the `*.h.R` that `jmvtools::prepare()` generates from the YAML.
- **`jamovi/`** holds each analysis's options (`*.a.yaml`), results (`*.r.yaml`) and panel (`*.u.yaml`), and the module definition (`0000.yaml`). **`data/`** holds the bundled datasets.
- **`tests/testthat/`** is the test suite, run with `testthat::test_local()` against jmvcore 2.7.35, the version jamovi 2.7.41 bundles.
- **`validation/`** holds the evidence for every number:
  - the numbered pipeline scripts, as Stata do-files and R scripts;
  - the reference values, which are never edited: each is checked against `validation/reference/SHA256SUMS`;
  - the scripts' outputs.

  The R scripts use packages pinned in `validation/r_validation_packages.csv`, which `validation/00_setup_r_validation_lib.R` installs into a library of their own. The do-files need Stata 19, and the ordered and multinomial regression ones also need gologit2, oparallel and SPost13, at the versions [`ORDINAL_SPEC.md`](ORDINAL_SPEC.md) records ("Installing the commands on a new machine"). Version 1.2.0's do-files 88 and 90 also need `tobcm` (D. Drukker's page at StataCorp) and `xtserial` (the Stata Journal 3(2), `st0039`), at the versions and SHA-256 [`DIAGNOSTICS_SPEC.md`](DIAGNOSTICS_SPEC.md), Section 10.0, records. Version 1.3.0's do-file 97 also needs the user-written `zinbscore` 1.0.2, at the SHA-256 [`EXTENSIONS_SPEC.md`](EXTENSIONS_SPEC.md), Section 7.1, records. Each do-file stops unless the `.ado` file it uses has its recorded SHA-256.
  - **Where to get gologit2 and oparallel:** SSC serves only the latest version of a package; on 2026-11-13 that was still gologit2 3.2.8 and oparallel 1.0.9, the recorded ones.
    - **When SSC moves on,** install the recorded versions from the dated snapshots of SSC kept on GitHub by [`ssc-ng/archive`](https://github.com/ssc-ng/archive), at tag `2026-11-12`, with the two `net install` commands in ORDINAL_SPEC.md.
    - **Those commands were run on 2026-11-13** into a scratch ado folder, and all 11 `.ado` files they installed had the recorded SHA-256.
    - **Check each `.ado` file** against the SHA-256 that ORDINAL_SPEC.md lists.
  - **Where to get SPost13 4.0.0** (`brant`, `mlogtest`): its own site, `https://spost.su.domains/`, which serves only its latest version. It is not on SSC.
    - On 2026-11-13 the site still served the recorded files.
    - The Internet Archive holds copies from 11 June 2026 with the same hashes (ORDINAL_SPEC.md gives the addresses).
  - **None of these `.ado` files is in this repository.**
  - **Without the exact files the do-files cannot be rerun, but the references still stand.** Rerunning do-files 19, 21, 21a, 21b, 22 and 28 needs those exact files. Their version checks stop them on any other gologit2, oparallel or `brant.ado`; do-file 28 checks only where `mlogtest` is read from. The committed references and outputs remain valid without a rerun: the R tests compare against those committed files.

  The do-files read these from one ado folder: the folder named by the environment variable `RAIDERMETRICS_STATA_ADO`, or, when it is unset, `%USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado` ([`validation/stata_ado_lib.do`](validation/stata_ado_lib.do)). Set the variable in the command that starts Stata, so the batch process inherits it. Each do-file stops unless every user-written command it uses is read from that folder, and unless gologit2's, oparallel's and `brant`'s `.ado` files have the recorded SHA-256. The exploration scripts behind each specification's first phase are in [`validation/exploration/`](validation/exploration/).
- **`uitest/`** is the click-through suite. It drives jamovi on Windows and checks every table against values computed from the estimators or the references (see [`uitest/README.md`](uitest/README.md)).
- **The design documents:**
  - eight specifications record each analysis's design, every decision and the full results of its validation: `PILOT_SPEC.md`, `LOGIT_SPEC.md`, `ORDINAL_SPEC.md`, `MULTINOMIAL_SPEC.md`, `FRACTIONAL_SPEC.md`, `COUNT_SPEC.md`, `TOBIT_SPEC.md` and `PANEL_SPEC.md`; a ninth, `INTERACTIONS_SPEC.md`, records version 1.1.0's interactions, squares and transformations across all eleven analyses, a tenth, `DIAGNOSTICS_SPEC.md`, version 1.2.0's diagnostic tests, plots and elasticities, an eleventh, `EXTENSIONS_SPEC.md`, version 1.3.0's inflation-equation terms, varying terms and score test, and a twelfth, `IMPROVEMENTS_SPEC.md`, version 1.4.0's saved values, plotted values as data and plot sizing;
  - [`CONVENTIONS.md`](CONVENTIONS.md) holds the conventions they share;
  - [`RELEASE_1_0_PLAN.md`](RELEASE_1_0_PLAN.md) is the plan to version 1.0.0, [`RELEASE_1_1_PLAN.md`](RELEASE_1_1_PLAN.md) the plan to 1.1.0, and [`RELEASE_1_2_PLAN.md`](RELEASE_1_2_PLAN.md) the plan to 1.2.0;
  - [`REVIEWERS.md`](REVIEWERS.md) answers a library reviewer's questions.
- **`R/terms_engine.R`** builds every analysis's design from its terms and keeps a record of each column, which the marginal effects, margins and tests read (`R/terms_effects.R`). **`jamovi/js/`** holds the panel's JavaScript: one shared helper, `terms_helper.js`, that keeps the Model Builder, the transformation rows and the conditional effects' boxes in step with Covariates and Factors, and one short file per analysis.
- **[`CLAUDE.md`](CLAUDE.md)** holds the instructions the AI assistant worked under (see "How it was developed" on the validation repository's front page, [`.github/README.md`](.github/README.md)). It is kept as the record of the rules the work followed. It is not a setup guide: its commands and absolute paths are those of the author's Windows machine.
