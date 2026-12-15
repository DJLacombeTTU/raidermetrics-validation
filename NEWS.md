# raidermetrics 1.5.1

A value computed in jamovi, such as a count rebuilt from a rate or a bound computed from two others, can land a hair away from the whole number, the equal value or the limit it stands for, in the last of its digits: 29 can come out as 29.000000000000004, and 0.1 + 0.2 is not exactly 0.3. Several analyses treated such a value as different, and gave a different result than the same data typed in, sometimes an R error. They now treat it as the value it stands for. On data with no such values, the bundled data sets included, every result is unchanged to the last digit.

- **Panel Regression:** a time variable computed so that some rows held 3.0000000000000004 where others held 3 stopped with an R error ("Lapack routine dgesv: system is exactly singular") when time effects were on, called a balanced panel unbalanced, and missed a unit with two rows for the same time. Weights that differed within a unit only in their last digits stopped the analysis. A covariate that does not change within units, computed this way, changed Wooldridge's test for serial correlation. Each now gives the result of the exact data.
- **Poisson and Negative Binomial Regression:** a count rebuilt from a rate read as not a whole number, although the message showed it as 29: Negative Binomial Regression and the zero-inflated models stopped, and Poisson Regression switched to pseudo-maximum likelihood with two Notices and no frequency table. A count of 0 computed as a tiny negative number stopped the analysis. Both are now whole numbers.
- **Interval Regression:** an exact value whose upper bound was computed (0.1 + 0.2 against a lower bound of 0.3) stopped with an R error, "missing value where TRUE/FALSE needed", or, the other way round, with a message that the lower bound was above the upper one. A numeric bracket code computed a hair off a whole number counted as a bracket of its own. Both now give the exact data's result.
- **Ordered and Multinomial Regression:** a numeric outcome value computed a hair off a whole number was a category of its own (a note listed the categories as "1, 2, 3, 3, 4, 5"). It is now that whole number.
- **Fractional, Tobit and Truncated Regression, and the log transformation:** a value that misses 0, 1, a limit or a truncation point only by rounding error is now treated as being there. A share of 0 or 1 computed a hair outside the range no longer stops Fractional Regression, a Tobit outcome computed at a limit is censored there instead of stopping the analysis or counting as uncensored, a truncated outcome computed at the truncation point stops the analysis as the exact value does, and a value under a log that should be 0 stops the analysis as 0 does. A genuine value near a boundary, such as a share of 0.0000000001, is used as given.
- The two rules are stated in the Reference Manual where each analysis describes the decision. The Quick Start Guide and the Reference Manual are edition 1.5.1.
- No option, table or message changes, and every analysis stays version 1.5.0, so files saved under 1.5.0 and earlier open as before. Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 1.5.0

Two documents for the module, the raidermetrics Quick Start Guide and the raidermetrics Reference Manual, and fixes to messages, footnotes and a few results, found while the documents were written and checked against the module. Results are otherwise unchanged.

## New

- **The raidermetrics Quick Start Guide,** the place to start: installing the module, a first analysis, how every analysis works, which analysis to choose, two pages for each analysis, common tasks, jamovi's formula syntax for computed variables, transformations and filters, and what to do when a message appears. It is at <https://djlacombettu.github.io/raidermetrics/>.
- **The raidermetrics Reference Manual,** for the details: a chapter for each analysis, with its options, results, footnotes, messages, limitations and a worked example; chapters on terms, marginal effects, standard errors and weights, diagnostic tests, plots, saving predictions, plotted values, syntax mode and R, and jamovi's formula syntax; an explanation of every message; and appendices on citing the module, how it was validated and the bundled data sets. It is at <https://djlacombettu.github.io/raidermetrics/reference/>.
- **Both documents are also PDFs,** attached to each release from 1.5.0 on, and each edition matches its release: every number in them is computed from the module when they are built.
- **References in every analysis.** The results end with a References section that lists the Quick Start Guide and the Reference Manual, with links.

## Fixes

- **New messages instead of "The model could not be estimated."** A term of more than two variables, such as a product of three variables or a covariate with a power of 3, now stops with a message that names the term. A factor given a power above 1 stops with its own message. Values typed in **Moderator values** for a factor moderator are now ignored with a Notice. Before 1.5.0, the analysis stopped.
- **Panel Regression's predictive margins:** under fixed effects, a factor that does not vary within units is shown as omitted at every level, its reference level included. Its reference level showed a margin with a standard error of about 1e-8.
- **A standard error that is zero to numerical precision** in a marginal-effects, margins or conditional-effects table now leaves its test and p-value blank, with a footnote.
- **Panel Regression's Breusch–Pagan test:** a Notice when the pooled residuals are negatively correlated within units, where the test's one-sided p-value does not apply. The statistic is unchanged.
- **Footnotes:** Linear and Panel Regression's marginal-effects and margins tables now have the footnotes the other analyses' have, and every Conditional Marginal Effects table names its standard errors. Differences between conditional effects that are exactly 0, because the model has no product of the two variables, have a footnote saying why they are not tested. The Hausman test's footnote names the step that failed, and the heteroskedasticity test of Tobit and Interval Regression has its own footnote when the variance it needs is not of full rank.
- **Ordered Regression:** the Test of the Proportional Odds Constraints is shown when only **Vary across thresholds (terms)** is in use.
- **Binary Regression:** McFadden's R² is exactly 0 for a model with no slopes, where it showed a tiny negative number.
- **The R usage examples:** Binary Regression's first example now sets `eventLevel = NULL`, and Interval Regression's third builds its band variable in the call; both stopped. A new test runs every usage example of every analysis on its bundled data.

## Changes for existing users

- **Reworded messages and footnotes,** so that each says what happened and reads the results correctly. Linear Regression's weights box is now labeled **Probability Weights (HC1 or CR1 only)**, since HC3 standard errors take no weights. The other analyses' weights boxes are labeled **Probability Weights (Robust/Clustered only)**, and Panel Regression's **Probability Weights (Pooled, FE or FD only)**, so that jamovi shows each label whole. Every old and new wording is listed in `MODULE_1_5_0_SPEC.md`, in the validation repository.
- **All eleven analyses are version 1.5.0.** Files saved under 1.4.1 and earlier open with their options and results.
- **The README is short:** what the module does, how to install it, where the documents are, and how it was validated. The sections that moved went to the two documents, and the R code that reproduces each analysis with other R packages went to `R_EQUIVALENTS.md`, in the validation repository.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 1.4.1

- **Linear Regression:** the skewness and kurtosis test is rewritten from its published method (D'Agostino, Belanger and D'Agostino 1990, with Royston's 1991 adjustment). Shapiro–Wilk above 5,000 observations now credits R's own implementation, which it follows (`swilk.c`, the R Core Team; Royston 1995).
- **Binary Regression:** the grouping of the Hosmer–Lemeshow test is rewritten from its published definition (groups at the percentiles of the predicted probabilities).
- Results agree with 1.4.0's except in the last digits, and every comparison with the reference results passes as before. No option, table or note changes, and files saved under earlier versions open as before.

# raidermetrics 1.4.0

Three improvements to how results are delivered, in all eleven analyses, and two fixes. No estimate changes, and every new option is off by default.

## New in every analysis

- **Save predictions to the spreadsheet.** A new Save section saves, row by row, the predicted values and residuals (Linear, Fractional and Panel Regression), the predicted probability (Binary), the predicted probability of each category (Ordered and Multinomial), the predicted mean (Poisson and Negative Binomial) or the linear prediction (Tobit, Truncated and Interval). Rows the model did not use are left empty. Panel Regression saves them for the pooled, fixed-effects and random-effects estimators.
- **Open plotted values as data.** A button beside each Table of plotted values opens the plot's values as a new data set in a second window, in under a second where the table can take minutes.
- **Plots resize better.** A plot with a legend below it or one panel per category scales its panels when resized and keeps its legend's size.

## Fixes

- **The plot of observed and predicted counts** (Poisson and Negative Binomial Regression) now redraws when the model changes. In 1.2.0, 1.2.1 and 1.3.0 it kept the first model's predicted line after a change to the predictors, exposure, standard errors, weights or zero inflation; the frequency table beside it was always right.
- **The Normal Q-Q Plot** (Linear Regression) **and the ROC Curve** (Binary Regression) now redraw when Standard Errors is switched to or from Clustered, or the cluster variable is changed. In 1.2.0, 1.2.1 and 1.3.0, when the cluster variable had missing values, they kept the picture of the rows used before the change; the tables beside them were always right.

## Changes for existing users

- All eleven analyses are version 1.4.0. Files saved under 1.3.0 and earlier open with their options and results. In R, the analysis functions gain the arguments mpOpen and epOpen (default FALSE), which open data only in jamovi. The estimators `ols_fit()`, `binreg_fit()`, `fracreg_fit()`, `ordreg_fit()`, `mnreg_fit()`, `countreg_fit()`, `limreg_fit()` and `panelreg_fit()` return a new element, `positions`, the rows of the data their fitted values belong to.

# raidermetrics 1.3.0

Three extensions to existing analyses: terms in the zero-inflation equation of Poisson and Negative Binomial Regression, products and squares that vary across thresholds in Ordered Regression's generalized model, and a score test for zero inflation in Negative Binomial Regression. Every new option is off by default.

## New in Poisson and Negative Binomial Regression

- **Terms in the inflation equation.** With **Zero-inflated model** checked, a second Model Builder, **Inflation model**, in the Zero Inflation section, takes interactions and squares of the inflation covariates and factors, as the Model section does for the count equation. An inflation covariate that is not a count covariate gets its own row in the Transformations list. The marginal effects, margins, conditional effects and their differences go through both equations, on the expected count. Tests of Model Terms lists the inflation equation's terms under an Equation column, and Tests of Each Variable has a row for each variable that is in the inflation equation only.
- **A square in the inflation equation is slow:** about half a minute for each run of the analysis on 2,000 rows, against 2 to 3 seconds without one. In Negative Binomial Regression such models often have no maximum, and the analysis then stops with a message saying so (see the README).

## New in Negative Binomial Regression

- **A score test for zero inflation** (**Score test for zero inflation**, in the Zero Inflation section). It tests the model without zero inflation against a zero-inflated model whose probability of an excess zero depends on the inflation predictors, without fitting that model, whether or not Zero-inflated model is checked. It gives a joint $\chi^2$ test, the intercept's $z$, each predictor's $z$ given the others, and a joint test of each factor or term. It uses whichever negative binomial model fits better, this analysis's or the one with variance proportional to the mean. It is not shown with probability weights or with robust or clustered standard errors, and gives no p-values when fewer than 10 rows are 0.

## New in Ordered Regression

- **Products and squares that vary across thresholds,** in a new box, **Vary across thresholds (terms)**, filled from the model's products and squares. A Notice says when a varying term's variable does not vary itself.

## Changes for existing users

- **A correction for zero-inflated models.** A covariate with a log or IHS transformation that is also an inflation covariate is now transformed in the inflation equation too. The README has always said that a transformed covariate is used transformed everywhere it appears, but until 1.2.1 the inflation equation used it untransformed. A file saved under 1.1.0 to 1.2.1 with such a covariate reopens with the corrected results.
- **Three additions to existing tables.** In a zero-inflated model, Tests of Model Terms now also lists the inflation equation's terms, main effects included, and Tests of Each Variable has a row for each variable that is in the inflation equation only. In Negative Binomial Regression, the Notice for inflation covariates that are ignored now names both checkboxes.
- **Files saved under 1.2.1** open with their options and results, the new options off, apart from the correction and the additions above.
- **Poisson, Negative Binomial and Ordered Regression are version 1.3.0.** The other eight analyses stay at 1.2.0.

## Validation

- **Stata and R references** for the inflation-equation terms (pipeline 95), the varying terms (96) and the score test (97), under every standard-error type and weights: 79,117 compared values, none failing, the largest relative difference $8.7 \times 10^{-8}$.
- **A coverage study** of the new terms (pipeline 99, 500 replications per design): 94,000 interval indicators, the module agreeing with the R reference on every one.
- **A study of the score test's size** (pipeline 98, 2,000 samples without zero inflation in each of 23 designs), which set its guard of 10 zeros.
- **Edge cases:** 20 new kinds of awkward data for the new items, and an audit of every new auxiliary fit.
- **The test suite:** 1,768 tests and 112,584 expectations.

## Other changes

- **The README** describes the new items, the score test's example and what it does not show, a jamovi defect that refuses a square in a Model Builder and how to avoid it, and the R code for each new item, run by the tests.
- **The UI suite** (part of the repository, not of the module) has 30 new click-through items, among them a file saved under 1.2.1 reopened in each of the three analyses: 468 items and 5,979 checks in each jamovi series.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 1.2.1

No analysis or result changes. Every analysis stays at version 1.2.0, and files saved under 1.2.0 open as before.

- The module's description in the jamovi library now covers the terms added in 1.1.0 and the diagnostics and plots added in 1.2.0.
- The ten example datasets have shorter descriptions, which fit in the Data Library's list.
- The README's formulas display correctly on GitHub.

# raidermetrics 1.2.0

Diagnostic tests, plots and general elasticities in all eleven analyses. Every new option is off by default, so an analysis runs as in 1.1.0 until you tick one.

## New in every analysis

- **A Plots section** with a **margins plot**: the prediction against a covariate on the horizontal axis, averaged over the rows or with the other variables at their means, over the observed range or a custom one, with a pointwise confidence band and a rug of observed values. **Lines by** draws one curve per level of a factor or per value of a covariate (not in Ordered and Multinomial Regression, which draw one curve per category, or one panel per category). It also has an **effect plot**: the conditional marginal effect of the Focal variable across the Moderator set under Marginal Effects. Each plot has a **Table of plotted values** with every point's estimate, standard error and interval.
- **General elasticities**, with the Marginal Effects options: ey/ex (the elasticity), dy/ex and ey/dx (the semi-elasticities), averaged over the rows or at the means, with delta-method standard errors. Covariates only; for each statistic or category the analysis predicts.
- **Ticking Confidence band, Rug of observed values or One panel per category** redraws the plot by computing it again. That takes as long as the plot's first drawing: about 20 seconds for the multinomial probit's margins plot on its example data.

## New in each analysis

- **Linear Regression:** a Diagnostics section with Breusch–Pagan's test (Koenker's $nR^2$ form, on the fitted values or on the predictors), White's test, variance inflation factors, Ramsey's RESET, and the skewness–kurtosis and Shapiro–Wilk tests of the residuals; a normal Q-Q plot.
- **Binary Regression:** the area under the ROC curve with DeLong's standard error and interval, the Hosmer–Lemeshow test with its groups table, the ROC curve, and the link test.
- **Ordered Regression:** the link test (not when coefficients vary across thresholds).
- **Multinomial Regression:** the plots and elasticities; no new test (see the README's coverage gaps).
- **Fractional Regression:** the link test.
- **Poisson and Negative Binomial Regression:** the link test, and a plot of the observed and predicted counts, drawn from the Observed and Predicted Frequencies table. The zero-inflated models get the plots and elasticities only.
- **Tobit Regression:** a heteroskedasticity test (likelihood ratio under model-based standard errors, Wald otherwise), a conditional-moment test of normality with a parametric bootstrap p-value (499 replicates and seed 12345 by default), and the link test.
- **Truncated Regression:** the link test.
- **Interval Regression:** the heteroskedasticity and normality tests, as in Tobit Regression, and the link test.
- **Panel Regression:** Wooldridge's test for serial correlation, under Specification Tests. No margins plot under first differences, which has no level.

## Changes for existing users

- **No default changes.** Files saved under 1.1.0 open with their options and results, the new options off and the new tables and plots hidden; every existing output is unchanged.
- **All eleven analyses are version 1.2.0.**

## Departures from Stata

Each is explained in the README ("Stata equivalence"):
- Breusch–Pagan's and White's tests are shown under robust standard errors, where Stata's `estat hettest` refuses them; they describe the fit, not the variance estimator. Both are blank under clustered standard errors.
- ey/ex and ey/dx are blank when any prediction is at or below 0, where Stata's `margins` computes them after `regress` and `tobit`.
- The link test refits the model with the analysis's standard errors and limits. Stata's `linktest` does so only when they are typed on it, and refuses after `fracreg` and `intreg`.
- The Tobit normality test's p-value is a parametric bootstrap. Stata's `tobcm` reports bootstrap critical values, and runs only for left-censoring at 0.
- Shapiro–Wilk's p-value at 3 observations is the exact one, as R's `shapiro.test()` gives it.

## Validation

- **Stata and R references** for every new test, plot and elasticity, every standard-error type and weights, on the bundled data, 1.1.0's terms data and new simulated data with known departures (pipelines 87a to 93): 374,360 compared values, none failing, the largest relative difference $1.3 \times 10^{-7}$.
- **The bootstrap**, with 9,999 replicates in Stata and in R: the p-values agree within Monte Carlo error in all 4 cases.
- **A size and power study** of the new tests (pipeline 94, 500 replications per design): 14,500 indicators, the module agreeing with the R reference on every one, and every test's size within the binomial band.
- **Edge cases:** 20 new kinds of awkward data for the new items, in every analysis, and an audit of every new auxiliary fit.
- **The test suite:** 1,655 tests and 108,465 expectations.

## Other changes

- **The README** describes the new tests, plots and elasticities, how to read each test, the coverage gaps and the departures from Stata. Each "… in R" section reproduces the new items, run by the tests.
- **The UI suite** (part of the repository, not of the module) has 86 new click-through items and checks each plot as it draws and redraws: 438 items and 5,640 checks in each jamovi series.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 1.1.0

## New in every analysis

- **Interactions and squares.** A new **Model** section holds jamovi's Model Builder. Select two predictors and choose **Interaction** for a product: covariate × covariate, factor × covariate, or factor × factor. Set a covariate's power box to 2 for its square. The section opens with the main effects, so an analysis without terms runs as in 1.0.0.
- **Log and IHS transformations** of covariates, in the **Transformations** list (None, Log, IHS). A transformed covariate is used as $\ln x$ or $\text{asinh}(x)$ wherever it appears, its products and square included, and its effects are reported per unit of $x$.
- **Marginal effects, margins and tests that account for the terms.** A covariate's average marginal effect includes every term that contains it. Marginal effects at the means rebuild each column from the variables' means, as Stata's `atmeans` does (a product at the product of the means, a log covariate at the log of its mean). A factor's effects and predictive margins recompute every product that contains it.
- **Conditional marginal effects:** the effect of a focal variable at values of a moderator. The values are the mean and one standard deviation either side, a binary covariate's two values, each level of a factor, or values you type. **Differences between them** are given with delta-method standard errors; in a nonlinear model they, not the product's coefficient, test the interaction on the scale of the prediction.
- **Turning points** of a covariate with its square, with delta-method standard errors, and in units of $x$ for a log or IHS square. Ordered and Multinomial Regression show a Notice instead.
- **Two tests:** each term, and each variable with all its terms. They are likelihood-ratio tests under model-based standard errors in the maximum-likelihood analyses, and Wald tests otherwise.
- **New Notices and footnotes** for a term without its main effect, an empty cell of two factors, the log of a value at or below 0, a moderator value outside the data, and margins that the data do not identify.
- **Linear Regression and Panel Regression** gain average marginal effects, marginal effects at the means and predictive margins, and an **outcome transformation**:
  - **Log**, with a Percentage Effects table;
  - **IHS**, with Bellemare and Wichman's elasticities and a Units Check table that refits the model with the outcome in hundreds and warns when the elasticities move by more than 10%.
- **Syntax mode** writes the terms as a formula (`modelTerms = ~ x1 + x2 + x1:x2 + I(x1^2)`) and the transformations as a list. A model without terms writes neither, so its call is unchanged.

## Changes for existing users

- **Infinite values are treated as missing,** with a Notice naming the variable and the number of rows, in every variable an analysis uses; 1.0.0 stopped the analysis. In Interval Regression, −∞ in a lower bound and +∞ in an upper bound are taken as open, and +∞ in a lower bound or −∞ in an upper bound is rejected.
- **Poisson Regression's Notice for an outcome that is not a whole number** now says that the model is fitted by Poisson pseudo-maximum likelihood, that the model-based standard errors, likelihood-ratio tests, AIC, BIC and goodness-of-fit tests assume counts, and to use robust standard errors. The results are unchanged.
- **Multinomial Regression's Tests of Each Predictor Across Outcomes** has one row per term of the model; a model of main effects has the same rows as before.
- **Tobit, Truncated and Interval Regression** gain conditional effects, their differences and predictive margins by factor level, for each statistic ticked under Marginal Effects.
- **Files saved under 1.0.0** open with their options and results, the new options at their defaults and the new tables hidden. A model without terms gives 1.0.0's results: its design matrices are identical, and its coefficients, standard errors and tests are unchanged. Its average marginal effects and marginal effects at the means agree with 1.0.0's within $10^{-13}$, because they are now computed by another path.
- **All eleven analyses are version 1.1.0.**

## Departures from Stata

Each is explained in the README ("Stata equivalence", "Conventions"):
- Panel Regression under fixed effects or first differences leaves the effect of a variable that does not vary within units blank. Stata's `margins` reports it with its absorbed main effect taken as 0.
- The effects at the values of such a moderator are reported, where Stata needs `noestimcheck`.
- First differences' margins average over every row that enters a difference, and first differences has no predictive margins.
- A factor in a product without its own main effect keeps its first level as the reference, with that level's slope 0, where Stata's `i.f#c.x` without `c.x` gives every level a slope.
- Marginal effects at the means put a log or IHS covariate at the log of its mean, where `atmeans` on a generated variable takes the mean of the logs.
- The IHS outcome's factor elasticities take the mean of the outcome as the reference level's value.

## Validation

- **Stata and R references** for every analysis, every standard-error type and weights, and every kind of term and transformation (pipelines 75 to 85): 1,014,373 compared values, none failing, the largest relative difference $2.3 \times 10^{-7}$.
- **A Monte Carlo study** of the conditional effects and their differences in logit and Poisson models (50,000 interval indicators, all agreeing between the module and the R reference). Nominal coverage ran from 90.2% to 96.4%, lowest for clustered intervals with 50 clusters.
- **Invariance:** every design matrix of 1.0.0, in every test, validation script and expected UI value, is rebuilt identically.
- **Edge cases:** 28 new kinds of awkward data with terms, in every analysis.
- **Other checks:** an audit of every auxiliary fit, and a cross-check of the marginal effects against `marginaleffects` and `sandwich`.
- **The test suite** runs in parallel: 1,525 tests and 96,586 expectations, in about 13 minutes with 16 workers.

## Other changes

- **The README** describes the Model section, the transformations, conditional effects, turning points and the tests. It gives guidance for outcomes with zeros or negative values: Poisson Regression with robust standard errors for $y \ge 0$, and for net worth and the like, the percentile rank, the components, the probability of a positive value, and IHS results across several scales. It also adds a conventions table, a validation table for each analysis, and a warning that syntax-mode formulas must write interactions with `:`, because jmvcore's `decomposeFormula()` drops those written with `*`. Each "… in R" section gains an interaction and a transformation, run by the tests.
- **`REVIEWERS.md`** answers the questions of a jamovi library reviewer.
- **The UI suite** (part of the repository, not of the module) has 88 new click-through items, 8 in each analysis: an interaction, a square, the transformations, a missing main effect, conditional effects, turning points, the tests, and a file saved under 1.0.0. It runs 5,014 checks in each jamovi series. 1.1.0 added 483 of the checks: 461 in the 88 new items, and 22 in a new step of each analysis's syntax item.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 1.0.0

## Edge cases

- **Awkward data, in every analysis:** every analysis was run on 47 kinds of awkward data, each twice, with two different types of standard error. The kinds include:
  - 0 rows, 1 row, and every row filtered out;
  - an outcome or covariate that is all missing or constant;
  - perfectly collinear covariates;
  - a factor with one level or with 50;
  - more parameters than rows;
  - covariates rescaled by $10^8$ or $10^{-8}$;
  - text in a numeric role;
  - an outcome that is an exact linear function of the predictors.

  Each case now ends with the analysis's own rejection or Notice, or with a correct result, and never with an unhandled R error. **No result on the validated data changed:** every comparison with the Stata and R references passes as before.
- **Extreme magnitudes:**
  - A covariate on a very large or very small scale no longer stops the analysis with "system is computationally singular". This covers the Wald tests of every analysis, Panel Regression's estimators and Interval Regression's existence check.
  - When an odds ratio, relative risk ratio or incidence-rate ratio, or one of its confidence limits, is too large or too close to 0 to display, a Notice says so. An infinite ratio, or a standard error of 0, is then not read as a result.
- **Exact fits:** when the outcome is an exact linear function of the predictors, Linear Regression and Panel Regression keep the estimates and leave the standard errors, tests and confidence intervals blank, with a Notice. Before, they reported standard errors of about $10^{-16}$ and spurious significance. Truncated Regression rejects that case.
- **Panel Regression:**
  - A constant outcome is rejected under every estimator. An outcome that never varies within a unit is rejected under fixed effects, first differences and random effects.
  - A test whose clustered variance has too low a rank (with three units, for example) is left blank with a footnote, instead of stopping the analysis.
  - When random effects cannot be estimated, fixed effects' results are still shown. The Hausman and Mundlak rows are then blank, with a footnote giving the reason.
  - The Hausman test's generalized inverse is taken on the standardized difference, so rescaling a covariate no longer changes the test.
- **Ordered and Multinomial Regression:** when leaving out factor levels leaves too few categories of the outcome, the message names the levels left out and the categories that remain.
- **Poisson, Negative Binomial and the zero-inflated models:**
  - The intercept-only fit behind the model test and McFadden's $R^2$ is checked against its closed form. If the two disagree, those are left blank with a footnote.
  - The negative binomial fit has a fallback start, and its likelihood-ratio test of $\alpha = 0$ is left blank with a footnote when the Poisson fit fails.
  - The likelihood-ratio test of zero inflation is left blank with a footnote when the fit without inflation did not converge.
  - Every term in a zero-inflated model's Notices names its equation.
- **Truncated and Interval Regression:**
  - Truncated Regression rejects a constant outcome.
  - Interval Regression rejects data in which every row is open on the same side, and reports 0 rows as such.
- **Weights:** when no row has a usable probability weight, the message names the weight variable and says that probability weights must be positive and non-missing.
- **Wording:** counts of 1 are singular ("1 coefficient", "1 complete row").

## Analysis versions

- **All eleven analyses are now version 1.0.0.** The edge-case changes above change each analysis's results for some input: blank standard errors on an exact fit, rejections in place of spurious significance, results where there was an error, the ratio Notices, and reworded messages. None of them changes a result on the validated data.

## Other changes

- **The README's "R equivalent" blocks** now cover every analysis. Linear, Binary, Ordered and Multinomial Regression gained theirs, each run by its own test. The multinomial probit has none, because no R package fits it.
- **The README** has a table of contents, a section for developers, and the license notice. DESCRIPTION's title is now "Applied Econometrics for jamovi", the module's title.
- **The README and `ORDINAL_SPEC.md` say where to get the user-written Stata commands** that the ordered and multinomial validation needs, at the recorded versions: gologit2, oparallel and SPost13. They also say that the committed references stand without a rerun.
- **The validation do-files read those commands from one ado folder**, set by the environment variable `RAIDERMETRICS_STATA_ADO` or a default. They stop on any other version of gologit2, oparallel or `brant`. The exploration scripts behind the multinomial analysis's first phase are in `validation/exploration/`.
- **The UI suite** (part of the repository, not of the module):
  - every item file has a new item that edits the data while the analysis is open: adding rows, deleting a variable in use, and adding, switching off and removing a filter;
  - it runs 4,531 checks in each jamovi series;
  - errors raised in jamovi's pages are logged with the window and the step.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.11.0

## New analysis

- **Panel Regression** (`panelreg()`), for panel data in long format, one row per unit and time, on a new estimator (`panelreg_fit()`): pooled OLS, fixed effects (one-way, or two-way with time effects), random effects with Swamy and Arora's variance components (Baltagi and Chang's form on unbalanced panels, Stata's `xtreg, re sa`), random effects with the Mundlak correction (correlated random effects), between, and first differences. The equivalents of Stata's `xtreg` (`fe`, `re sa`, `cre sa`, `be`), `regress`, and `regress` on `D.` variables.
- **Cluster-robust standard errors by unit are the default,** with Stata's adjustment for each estimator; model-based standard errors are the alternative (Between has model-based only). A Monte Carlo study with errors that persist within units shows why: model-based 95% intervals covered the truth 69% to 94% of the time, cluster-robust ones 92% to 96%.
- **The panel is checked:** a repeated unit-time pair, a time variable that is not whole numbers, and weights that vary within a unit are rejected with counts and the first case. The time step is inferred from the data (1 for annual data, 2 for biennial waves) and stated under the Panel Summary, which also counts the units, the observations per unit, the units with a gap and the units observed once.
- **Specification tests:** the $F$ test of the unit effects (model-based standard errors, no weights), Breusch and Pagan's LM test, the Mundlak test, and the Hausman test with Stata's `sigmamore` and the generalized inverse under model-based standard errors; under cluster-robust standard errors one row, the Mundlak test, which is also the fully robust Hausman test.
- **Probability weights,** constant within units, for pooled OLS, fixed effects and first differences with cluster-robust standard errors; random effects and between estimation are rejected with weights. With fixed effects and weights, $R^2$ between and overall, $\sigma_u$ and $\rho$ are left blank, since they have no consistent weighted form.
- Validated against Stata's `xtreg`, `regress`, `hausman`, `estat mundlak` and `xttest0` and an independent R reference on two simulated panels, balanced and unbalanced (10,236 compared values, 907 in the edge cases), with a Monte Carlo study of 120,000 interval indicators and 51,000 statistics.
- Two example datasets in jamovi's Data Library: **Simulated household panel** (balanced) and **Simulated unbalanced household panel**.

## Other changes

- The README describes panel data in long format (and jamovi's jReshape module for wide data), the estimators, why cluster-robust standard errors are the default, Swamy and Arora's components and Stata's `sa` option, the Mundlak correction and its limit for time-invariant covariates, the Hausman and Mundlak rows, and the weights, with the Stata equivalents, the R defaults (plm's `phtest()`, its first differences across gaps, its random effects on unbalanced panels) and the known behaviors. Its "Panel regression in R" blocks reproduce every table with `lm()`, sandwich, plm and base R, the tests by hand, and the test suite runs them.
- The other analyses are unchanged: their analysis versions stay 0.2.0, 0.7.0, 0.8.0 and 0.10.0.
- **The UI suite** (part of the repository, not of the module) has click-through items for Panel Regression and runs 4,033 checks of the eleven analyses in each jamovi series. Its runner can check whether a radio button is enabled, and its syntax-mode check writes Panel Regression's own tables.
- **The UI suite's runner waits for jamovi's answer to each option change** before making the next one, and fails a step whose change jamovi's answer lost. In the first release gate of 0.11.0, two checkboxes clicked 138 ms apart in jamovi 2.7.41 lost the second: the answer to the first change arrived after the second was sent and set it back. A new probe, `uitest/race_probe.mjs`, reproduces that race outside the click-throughs.
- **The runner's session check now allows the session helper up to 15 s of silence** (5 s before), and logs every gap over 2 s. In that gate every PowerShell process on the machine stalled for 5.15 s while the runner kept time, and the run stopped as not run.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.10.0

## New analysis

- **Interval Regression** (`intreg()`), for an outcome known only to lie between a lower and an upper bound in each row, such as survey bands, the equivalent of Stata's `intreg`, on the estimator Tobit and truncated regression share (`limreg_fit(model = "interval")`). Each row can be an exact value, an interval, or open on one side. Model-based (the default), robust and clustered standard errors, probability weights, the scale, a Bound Summary (exact values, intervals, no lower bound, no upper bound), the likelihood-ratio or Wald model test, and AIC and BIC.
- **Two ways to enter the outcome:** two bound variables, a missing bound meaning no bound on that side; or a bracket code with cut points (Outcome entered as: Bracket codes with cut points), with an open lowest or highest bracket by a checkbox and a Brackets table that shows each code's bounds and count. Integer codes are taken by value, text codes in their levels' order, with a warning to check it. A code that is not a bracket, such as "don't know", stops the analysis with a message that lists the levels and says to set such codes as missing.
- **Marginal effects** on the latent mean, and, at a lower limit, an upper limit or both set under Marginal Effects, on the observed mean, the mean between the limits and the probability between the limits, as averages over the rows or at the means, with a comparison table. Without a valid limit those three are not shown, with a Notice.
- **The estimates are checked for existence.** A factor level whose rows all have no lower bound, or all no upper bound, is omitted with its rows, with a warning; a covariate or combination that predicts the open rows, one plane within every row's bounds ($\sigma \to 0$), and data with one bound per row that do not identify $\sigma$ ($\sigma \to \infty$, tested exactly with a probit at the boundary, weighted with probability weights) are rejected, each with a message saying why. Current status data whose bounds vary enough are fitted. Bounds in the wrong order are rejected, naming the number of rows and the first.
- Validated against Stata's `intreg` and `margins`, polished by Stata's `ml` with an analytic evaluator, and an independent R reference (6,048 compared values, 358 in the edge cases, and the existence classification in 24 cases), with a Monte Carlo study of 84,000 interval indicators and 3,000 statistics; the existence rule was checked on 18,000 fits of simulated data (5,000 weighted) against an independent search of the likelihood, which agreed in 17,992, the other 8 being maxima the module reached and the independent optimizer stopped short of. The README gives R code that reproduces the analysis's tables (`survival::survreg()` for the fit, the robust and clustered variances by hand, since `survreg()`'s are wrong for rows with both bounds), which the test suite runs as printed.

## Other changes

- The README describes interval data and open bands, the two ways to enter the outcome, the Bound Summary, existence, the marginal effects at limits you set, and a teaching table: interval regression on the bands against OLS on the band midpoints and OLS on the exact values, with the Stata equivalents, the R defaults and the known behaviors.
- The Data Library's Simulated 401(k) contributions is described as data for Tobit and interval regression; the file is unchanged.
- **Tobit and Truncated Regression:** the footnote of the Comparison of Marginal Effects table now says that "the other effects respond less", instead of naming every statistic, which read wrongly when only some are ticked; so their analysis versions become 0.10.0. The estimator's existence program counts the exact values' term only when there are exact values, which changes no Tobit or truncated regression result.
- The other analyses are unchanged: their analysis versions stay 0.2.0, 0.7.0 and 0.8.0.
- **The UI suite** (part of the repository, not of the module) has click-through items for Interval Regression and runs 3,633 checks of the ten analyses in each jamovi series. Its runner can set a value as missing in a column's setup (as a "refused" code would be) and check a Data Library entry's description.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.9.0

## New analyses

- **Tobit Regression** (`tobitreg()`) and **Truncated Regression** (`truncatedreg()`), for a continuous outcome observed only within limits, on one estimator for censored and truncated normal regression (`limreg_fit()`): Tobit for data censored at a lower limit, an upper limit or both, the equivalent of Stata's `tobit`, and truncated regression for data with no units beyond the limits, Stata's `truncreg`. Each limit is a checkbox with a number. Model-based (the default), robust and clustered standard errors, probability weights, the scale ($\ln\sigma$ and $\sigma$), a censoring summary or an outcome summary, the likelihood-ratio or Wald model test, and AIC and BIC.
- **Marginal effects on each statistic:** a checkbox for each, with a table for each ticked statistic and a table comparing their effects. Tobit offers the latent mean, the observed mean $E(y)$, the mean between the limits and the probability between the limits; truncated regression the latent mean, the mean in the truncated population and the probability of being in the sample, as averages over the rows or at the means, with analytic delta-method standard errors. One coefficient gives several different effects, and the tables show why.
- **The limits and the data are checked.** Without a limit, or with the limits in the wrong order, the analysis stops with a message. A Tobit value beyond a limit, which censored data cannot hold, and a truncated value at or beyond a limit, which a truncated sample cannot hold, are rejected, each message pointing to the other analysis where the data suggest it. Tobit with no value at a limit is fitted, with a Notice that it equals ordinary least squares.
- **The estimates are checked for existence.** In Tobit, a factor level whose rows are all at one limit is omitted with its rows, with a warning, and a covariate or combination of covariates that predicts censoring, or an exact fit of the uncensored values, is rejected; a small linear program in base R finds them. In truncated regression, an exact check before the fit, from the concavity of the likelihood in its natural parameters, finds data more spread out than a truncated normal distribution allows. Messages also say when a maximum exists but lies too near $\sigma \to \infty$ to reach, or its standard errors cannot be computed, and a warning flags heavy truncation (under 10% of the population within the limits).
- Validated against Stata's `tobit`, `truncreg` and the analytic margins, polished by Stata's `ml` with an analytic evaluator where `truncreg` stops short, and an independent R reference (4,017 compared values, 637 in the edge cases, and the existence classification in 18 cases), with a Monte Carlo study of 103,000 interval indicators and 7,500 statistics; the exact existence check was verified on 12,000 further samples. The README gives R code that reproduces both analyses' tables (`survival::survreg()` for Tobit, a Newton loop in base R for truncated regression), which the test suite runs as printed.
- Two example datasets in jamovi's Data Library: **Simulated 401(k) contributions** and **Simulated advisory clients**.

## Other changes

- The README describes the two analyses: censored and truncated data, the limits and their messages, the marginal effects and why they differ, existence and the messages near the boundary, with the Stata equivalents, the R defaults (`survreg`, censReg, the truncreg package) and the known behaviors.
- The seven earlier analyses are unchanged: their analysis versions stay 0.2.0, 0.7.0 and 0.8.0.
- **The UI suite** (part of the repository, not of the module) has click-through items for the two analyses and runs 3,250 checks of the nine analyses in each jamovi series. An item file can generate its data at run time from R code (the heavy-truncation and no-maximum items), and a check reads a table's title.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.8.0

## New in Poisson and Negative Binomial Regression

- **Zero-inflated models**: the zero-inflated Poisson model (ZIP) in Poisson Regression and the zero-inflated negative binomial model (ZINB) in Negative Binomial Regression, the equivalents of Stata's `zip` and `zinb`, for counts with excess zeros. A new **Zero Inflation** section holds the Zero-inflated model checkbox, the Inflation covariates and Inflation factors boxes, with their own variable list (both empty for an inflation equation of the intercept alone), and the inflation link, logit or probit. The coefficient table gains an Equation column with the inflation rows; the marginal effects, predictive margins and frequencies are on the expected count (1 − π)μ; in Negative Binomial Regression the overdispersion test compares ZINB with ZIP. A new **Zero Inflation** table compares the model with the same model without inflation on the same rows: log likelihood, AIC, BIC, observed and predicted zeros, the average π, and the likelihood-ratio statistic, with its χ̄²(01) p-value when the inflation equation is the intercept alone and none otherwise. There is no Vuong test, which Stata 19 also refuses for zero inflation.
- **The estimates are checked for existence.** An inflation level whose rows are all 0 is omitted with its rows, with a warning; a level whose rows are all positive, or a covariate that separates the zeros, is rejected. After every fit, restarts along each inflation coefficient and along every direction that separates some zeros from the positive counts (a small linear program for each zero, in base R) look for a higher point; a fit they climb above has no maximum and is rejected, naming the terms that carry the direction and what to remove. When the data show no zero inflation, the model without zero inflation is reported, with a Notice, and when ZINB's maximum lies at α = 0, the ZIP estimates are.
- Validated against Stata's `zip`, `zinb` and `margins`, polished by Stata's `ml` with an analytic evaluator, and an independent R reference (7,109 compared values, and 889 in the edge cases), with a Monte Carlo study of 53,192 interval indicators and 12,945 statistics, and the package's linear programs checked against `lpSolve` on 2,000 data sets. The README gives base-R code that reproduces the zero-inflated tables, which the test suite runs as printed.
- With the checkbox off, every option and result is that of 0.7.0, and a file saved under 0.7.0 opens unchanged. The options of both analyses changed, so their analysis versions become 0.8.0.

## Other changes

- The README describes the zero-inflated models: what they model, the inflation equation, the Zero Inflation table and why there is no Vuong test, the messages when the estimates do not exist or the data show no zero inflation, with the Stata equivalents, the R defaults (`pscl::zeroinfl()`) and the known behaviors.
- Linear, Binary, Ordered, Multinomial and Fractional Regression are unchanged: their analysis versions stay 0.2.0 and 0.7.0.
- **The UI suite** (part of the repository, not of the module) has click-through items for the zero-inflated models and runs 2,764 checks of the seven analyses in each jamovi series. Its runner stops on silence from its session helper only while the runner itself is responsive, and `uitest/lib/hold_awake.ps1` holds the display awake for a whole task.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.7.0

## New analyses

- **Poisson Regression** (`poissonreg()`) and **Negative Binomial Regression** (`nbreg()`), for a count outcome, on one estimator (`countreg_fit()`): Poisson quasi-maximum likelihood and the negative binomial (NB2) model, with an exposure or an offset, robust (the Poisson default), clustered and model-based (the negative binomial default) standard errors, probability weights, incidence-rate ratios, an outcome summary, average marginal effects, marginal effects at the means, predictive margins, and observed and predicted frequencies; for Poisson, the deviance and Pearson goodness-of-fit tests, and for the negative binomial, the dispersion and the likelihood-ratio test of α = 0. The existence of the estimates is checked before fitting: a factor level whose rows are all 0 is omitted with its rows, with a warning, and a covariate or combination of covariates that predicts the zeros perfectly is rejected. When the data show no overdispersion, Negative Binomial Regression reports the Poisson estimates with α = 0, with a Notice. Validated against Stata's `poisson`, `nbreg` and `margins`, polished by Stata's `ml` where `nbreg` stops short of the maximum, and an independent R reference (3,372 compared values, and 1,213 in the edge cases), with Monte Carlo studies of 32,500 interval indicators.
- An example dataset in jamovi's Data Library: **Simulated late payments**.

## Other changes

- **Tables with nothing to show are hidden, with a Notice that says why.** jamovi shows no footnotes on a table with no rows, so a footnote that explained an empty table was never seen. Now, when the table's checkbox is on, the table is hidden and the same explanation appears as a Notice: Predictive Margins with no factors (Binary, Ordered, Multinomial, Fractional, Poisson and Negative Binomial Regression), and Multinomial Regression's Tests of Each Predictor Across Outcomes and Tests for Combining Outcomes with no predictors. Tables that would be shown empty with no explanation are treated the same way, with a new Notice: Average Marginal Effects and Marginal Effects at the Means with no predictors (all six analyses; one Notice for the two tables, "With no predictors there are no marginal effects."), and Ordered Regression's Coefficients and Odds Ratios with no predictors (one Notice: the model has only its thresholds). The Coefficients table has no checkbox, so that Notice is always given. The results of Binary, Ordered, Multinomial and Fractional Regression change in these cases only, so their analysis versions become 0.7.0. Linear Regression (Robust SE) is unchanged, and its analysis version stays 0.2.0.
- The README covers all seven analyses, and gives base-R code that reproduces Poisson and Negative Binomial Regression's tables, beside Fractional Regression's; the test suite runs both blocks as printed.
- **The UI suite** (part of the repository, not of the module) has click-through files for the two count analyses, and four new safeguards: a run needs one unbroken, unlocked, active session, on the console or over Remote Desktop, and stops as not run when the session changes, locks or stops drawing jamovi's window; the runner brings the jamovi window to the front before every action; every save waits for jamovi's own confirmation; and the count items save in a step of their own, once the analysis has finished. It runs 2,187 checks of the seven analyses in each jamovi series.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.6.0

Version 0.5.0, which added multinomial regression, was never released on its own; its work is part of this release.

## New analyses

- **Multinomial Regression (Logit/Probit)** (`mnreg()`): the multinomial logit, and the multinomial probit with independent errors, for an outcome with three or more unordered categories, with model-based, robust and clustered standard errors, probability weights, a Base outcome option (by default the first category present), relative risk ratios, average marginal effects, marginal effects at the means and predictive margins for every outcome, tests of each predictor across outcomes, and tests for combining outcomes. Validated against Stata's `mlogit`, `mprobit` and `margins` and an independent R reference (8,111 compared values), with Monte Carlo studies of 77,500 interval indicators for each link.
- **Fractional Regression (Logit/Probit)** (`fracreg()`): the fractional logit and probit for an outcome between 0 and 1, exact zeros and ones included, with robust (the default), clustered and model-based standard errors, probability weights, an outcome summary, the deviance R², odds ratios, average marginal effects, marginal effects at the means and predictive margins. Validated against Stata's `fracreg`, `glm` and `margins` and an independent R reference (1,862 compared values, and 1,074 in the edge cases), with Monte Carlo studies of 22,500 interval indicators for each link.
- Two example datasets in jamovi's Data Library: **Simulated multinomial data** and **Simulated stock shares**.

## Other changes

- The README covers all five analyses, and gives base-R code that reproduces Fractional Regression's tables; the test suite runs that code as printed.
- Linear, Binary and Ordered Regression are unchanged: their options and results are those of 0.4.0, so their analysis versions stay 0.2.0, 0.3.0 and 0.4.0. Multinomial Regression's is 0.5.0, the version in which its options and results last changed, and Fractional Regression's 0.6.0.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.4.0

Version 0.3.0, which added binary regression, was never released on its own; its work is part of this release.

## New analyses

- **Binary Regression (Logit/Probit)** (`binreg()`): logit and probit by maximum likelihood, with model-based (observed information), robust and clustered standard errors, probability weights, odds ratios, average marginal effects, marginal effects at the means, predictive margins by factor level, a classification table and the AUC. The outcome is numeric 0/1 or a two-level factor with a chosen event level. Validated against Stata's `logit`, `probit` and `margins` and an independent R reference (1,738 compared values), with a Monte Carlo study of 40,000 interval indicators.
- **Ordered Regression (Logit/Probit)** (`ordreg()`): the proportional odds logit and probit, and the generalized ordered model through the Vary across thresholds box, with the same standard-error and weight options, odds ratios for the slopes, marginal effects and predicted probabilities for every category, the Brant test, and a test of the constraints of the generalized model. Validated against Stata's `ologit`, `oprobit`, `margins` and `brant`, Stata's `ml` for the generalized model, and an independent R reference (24,598 compared values), with Monte Carlo studies of 120,000 and 155,000 interval indicators.
- Two example datasets in jamovi's Data Library: **Simulated binary data** and **Simulated ordinal data**.

## Other changes

- The README covers all three analyses: Stata equivalences, the relation to R defaults, known behaviors, and a new section on running jamovi's syntax in R.
- Linear Regression (Robust SE) is unchanged: its results are identical to those of 0.2.0, and files saved under 0.1.0 and 0.2.0 reopen with the same results.
- Tested in jamovi 2.7.41 and 28.14.

# raidermetrics 0.2.0

- Probability weights for Linear Regression (Robust SE), with HC1 and CR1 standard errors, matching Stata's `[pweight=]`.

# raidermetrics 0.1.0

- First version: Linear Regression (Robust SE), ordinary least squares with classical, HC1, HC3 and CR1 standard errors, and the Simulated OLS data.
