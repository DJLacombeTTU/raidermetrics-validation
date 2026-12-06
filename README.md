# raidermetrics: Applied Econometrics for jamovi

Reviewing the module for the jamovi library? [`REVIEWERS.md`](REVIEWERS.md) answers the usual questions in two pages.

## Contents

- [Purpose](#purpose)
- [What it does now](#what-it-does-now): the eleven analyses, [interactions, squares and transformations](#interactions-squares-and-transformations), [diagnostics, plots and elasticities](#diagnostics-plots-and-elasticities) with [what each test tells you](#reading-the-diagnostics), [saving predicted values and residuals](#saving-predicted-values-and-residuals), [opening plotted values as data](#opening-plotted-values-as-data), and the [example datasets](#example-datasets)
- [Outcomes with zeros or negative values](#outcomes-with-zeros-or-negative-values)
- [Installation](#installation)
- [Running an analysis in R](#running-an-analysis-in-r): installing the package, copying the code from syntax mode, and the data import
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
- [Stata equivalence](#stata-equivalence): the Stata command behind each analysis
- [Relation to R defaults](#relation-to-r-defaults): where R's usual functions give the same numbers and where they differ
- [Conventions](#conventions-where-raidermetrics-follows-stata-and-where-it-differs): where raidermetrics follows Stata, and where it deliberately differs from Stata and from common R defaults
- [How it was validated](#how-it-was-validated), with a table for each analysis
- [Known behaviors and limitations](#known-behaviors-and-limitations)
- [How it was developed](#how-it-was-developed)
- [For developers](#for-developers)
- [License](#license)
- [Contact](#contact)

## Purpose

raidermetrics is an econometrics module for [jamovi](https://www.jamovi.org), written for PhD courses at Texas Tech University. Its aim is to help students move from Stata to R. Each analysis is menu-driven, its results match those of the corresponding Stata command, and jamovi's syntax mode shows the equivalent R call, so a student can reproduce the analysis in R and see how the menu choices map to code.

## What it does now

Version 1.4.1 provides eleven analyses under the **Econometrics** menu:

- **Linear Regression (Robust SE)**, ordinary least squares;
- **Binary Regression (Logit/Probit)**, for an outcome with two categories;
- **Ordered Regression (Logit/Probit)**, for an outcome with three or more ordered categories, including the generalized ordered model;
- **Multinomial Regression (Logit/Probit)**, for an outcome with three or more unordered categories;
- **Fractional Regression (Logit/Probit)**, for an outcome between 0 and 1, such as a share or a proportion, exact zeros and ones included;
- **Poisson Regression** and **Negative Binomial Regression**, for a count outcome, with an exposure or an offset, and each with an optional zero-inflated model for excess zeros;
- **Tobit Regression** and **Truncated Regression**, for a continuous outcome observed only within limits: censored at a limit (Tobit) or missing beyond it (truncated);
- **Interval Regression**, for an outcome known only to lie between a lower and an upper bound in each row, such as survey bands, entered as two bound variables or as bracket codes with cut points;
- **Panel Regression**, for units observed at several times: pooled OLS, fixed effects, random effects (with the Mundlak correction), between and first differences.

Every analysis takes numeric covariates and categorical factors (treatment contrasts, with the first level present as the reference), offers model-based, heteroskedasticity-robust and cluster-robust standard errors (Panel Regression: model-based and cluster-robust by unit, Between model-based only), and accepts probability weights (Panel Regression: with pooled, fixed effects and first differences), the equivalent of Stata's `[pweight=]`, in its own **Probability Weights** box. Every table says in a footnote which standard errors and which distribution it uses. Since version 1.1.0, every analysis also takes interactions, squares, and log and inverse hyperbolic sine (IHS) transformations of its covariates, and its marginal effects, margins and tests account for them (next section). Since version 1.2.0, every analysis also offers diagnostic tests, plots and general elasticities, all off by default ([Diagnostics, plots and elasticities](#diagnostics-plots-and-elasticities)). Version 1.3.0 extends three analyses: the zero-inflated models take terms in their inflation equation, Ordered Regression's generalized model lets products and squares vary across thresholds, and Negative Binomial Regression offers a score test for zero inflation (each analysis's section below). Version 1.4.0 adds to every analysis a Save section, which writes predicted values or residuals to the spreadsheet, and a button that opens a plot's values as data (sections below).

### Interactions, squares and transformations

Version 1.1.0 adds a **Model** section to every analysis, below the variable boxes. It opens with the main effects of the Covariates and Factors already in place, so an analysis without terms runs exactly as in version 1.0.0, and a file saved under 1.0.0 opens with its options and results unchanged.

- **An interaction.** In **Predictors**, the list of the model's covariates and factors, select two variables (click one, then Ctrl-click the other) and choose **Interaction** from the arrow's menu. The term appears in **Model Terms** as `x1 ✻ x2`, and in the tables as `x1 × x2`. A factor crossed with a covariate gives one column for each level other than the reference, labeled `f1: High income × x2`, and two factors give one column for each pair of such levels, `f1: High income × f2: B`. Interactions are two-way only.
- **A square.** Select a covariate in Predictors, set its power box to 2, and move it with the arrow. It appears as x² in Model Terms, and as `x1²` in the tables. Set the power back to 1 before building an interaction of the variable itself.
- **A square after a product: a jamovi defect.** jamovi's Model Builder silently refuses a square once a product with the same variable in second place is in Model Terms: with `x1 ✻ x2` in the list, x2² does not appear when you move it, and nothing says why, while x1² can still be added. Add the square before the product, or select its variable first when you build the product (`x2 ✻ x1`). It happens in every analysis's Model Builder, and in the inflation equation's (1.3.0), in jamovi 2.7.41 and 28.14.
- **Removing a term.** Remove it from Model Terms. A variable removed from Covariates or Factors takes its terms with it. A term whose variable is not in the model (possible from syntax mode) is left out, with a Notice.
- **Log and IHS transformations.** The **Transformations** list has a row for each covariate, with **None** (the default), **Log** or **IHS**. A transformed covariate is used as $\ln x$ or $\text{asinh}(x) = \ln(x + \sqrt{x^2 + 1})$ everywhere it appears: in its main effect, its products and its square, labeled `ln(income)`, `asinh(wealth)` or `ln(income)²`. The log needs every value above 0 in the rows used. Otherwise the analysis stops, as with x1 in the bundled Simulated OLS data: "ln(x1) needs values above 0, but 1016 rows used have x1 at or below 0. Use the inverse hyperbolic sine (IHS), which accepts any value, or choose rows with x1 above 0." The IHS accepts any value, and is close to $\ln(2x)$ for large $x$.
- **The order of the rows:** the main effects first, covariates and then factors in the order of their boxes, and then the terms in the order you added them.
- **A term without its main effect** is estimated as declared, as Stata does, with a warning: "x1 × x2 is in the model without the main effect of x2. This is usually a mistake: the term's coefficient then also carries x2's own effect. Add x2 unless you mean to leave it out."
- **An empty cell.** When no row used has a combination of two factors' levels, that product column cannot be estimated: it is omitted, with a warning naming the combination, and the margins that would set rows into it are left blank (Stata's "not estimable").

**What the effects report.** A covariate's effect includes every term that contains it. With $x_1$, $x_1 x_2$ and $x_1^2$ in a linear model, the effect of $x_1$ on a row is $b_1 + b_{12} x_2 + 2 b_{11} x_1$, so it varies from row to row; in a nonlinear model it is multiplied by the derivative of the prediction. The marginal-effects tables keep one row per variable, never one per column:

- **Average marginal effects (AME)** average each row's effect over the sample. For a log or IHS covariate the effect is per unit of $x$ itself, by the chain rule ($b/x$ for the log, $b/\sqrt{x^2 + 1}$ for the IHS), not per unit of $\ln x$. A factor level's effect is the discrete change from the reference level, with every product containing the factor recomputed at that level.
- **Marginal effects at the means (MEM)** set each variable to its mean and rebuild every column from those means: a product at the product of the means, a log covariate at the log of its mean (not the mean of the logs), and each factor indicator at its share of the sample. This is Stata's `atmeans`. A footnote says so when the model has terms.
- **Predictive margins** set every row to each level of a factor, products included, and average the predictions, as before.
- **Ratio tables** (odds ratios, relative risk ratios, incidence-rate ratios) still show $e^b$ for a product or squared column, with the footnote "For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own."

**Conditional marginal effects** (in the Marginal Effects section) show how the effect of one variable changes with another. Tick **Conditional marginal effects**, and drag a variable from **Variables in the model** into **Focal variable** and another into **Moderator**. Each row is the effect of the focal variable averaged over the sample with the moderator set to one value, Stata's `margins, dydx(x1) at(x2 = (…))`. In a linear model with $x_1$ and $x_1 x_2$ only, it is exactly $b_1 + b_{12} x_2$. The moderator's values are:

- for a covariate with more than two distinct values, its mean and one standard deviation either side (with weights, the weighted mean and the analytic-weight standard deviation that Stata's `summarize [aw = w]` reports);
- for a covariate with two distinct values, those two values;
- for a factor, each of its levels;
- or the numbers typed in **Moderator values**, separated by commas or spaces (`-1, 0, 1`). A value outside the data's range is computed, with a Notice that it extrapolates.

A focal factor gives one row for each level other than the reference. With the box ticked but the variables missing, the Notice says "Conditional marginal effects need a focal variable and a moderator from the model, different from each other." **Differences between them** adds a table of each conditional effect minus the first, with a delta-method standard error, as Stata's `r.` contrasts. In a logit, probit or any other nonlinear model, this difference, not the product's coefficient, is the test of the interaction on the scale of the prediction: the product's coefficient can be zero while the effect on the probability changes with the moderator, and the reverse (Ai and Norton 2003, *Economics Letters* 80(1), 123–129; Mize 2019, *Sociological Science* 6(4), 81–117).

**Turning points** (in the Marginal Effects section) are shown for a covariate that enters with its square and in no other term: $-b_1/(2 b_2)$, a maximum when $b_2 < 0$ and a minimum when $b_2 > 0$, with a delta-method standard error. The interval is unreliable when $b_2$ is close to zero, as its footnote says. For a squared log or IHS term the turning point is also given in units of $x$ ($e^\tau$ or $\sinh\tau$). A footnote says when it lies outside the observed range. When the covariate also enters another term, its turning point depends on that variable, and a Notice says so. In Ordered and Multinomial Regression no table is shown: "Turning points are not shown in Ordered Regression: the category probabilities do not rise or fall steadily with the linear predictor, so a turning point of the predictor is not a turning point of any probability."

**Tests** (a new section): **Tests of each term** tests that all of a term's columns are zero (a factor's levels together, or a factor × covariate product's levels together). **Tests of each variable with all its terms** tests a variable's main effect and every term containing it together: does $x$ matter at all? Each analysis uses its usual tests. In Linear Regression it is a Wald $F$ with the selected standard errors, which with classical standard errors is the nested-model $F$. In Panel Regression it is the model test's $F$ ($\chi^2$ under random effects). In Fractional Regression it is a Wald $\chi^2$. The other analyses use a likelihood-ratio test under model-based standard errors without weights, and a Wald $\chi^2$ otherwise. When the model without a term cannot be estimated, only that row is blank, with a footnote.

**Centering.** Covariates are used as you give them, as in Stata and R; nothing is centered for you. Centering a covariate before interacting it (for example `x2 - 30`, computed in jamovi) changes what the main effects mean: $b_1$ is then the effect of $x_1$ at $x_2 = 30$ instead of at $x_2 = 0$, which may lie outside the data. It does not change the fit, or any average or conditional marginal effect, margin or test of a term. Those are the same with or without centering.

**Do not build products, squares or logs as new variables for these analyses.** A column computed in jamovi, such as `x1sq = x1^2` or `lninc = LN(income)`, gives correct coefficients. But the module cannot tell that it moves with `x1` or `income`, so their marginal effects, margins and tests are wrong. Use the Model section instead.

**Infinite values.** Since 1.1.0, a value of $\pm\infty$ in any variable an analysis uses is treated as missing, with a Notice naming the variable and the number of rows: "3 rows have an infinite value in 'x1' (for example ln(0) is −∞). They are treated as missing." Earlier versions stopped the analysis. jamovi's `LN(0)` gives −∞, so a column computed as `LN(x)` from an `x` with zeros has such values.

### Diagnostics, plots and elasticities

Version 1.2.0 adds three things to every analysis: diagnostic tests in a **Diagnostics** section (in the analyses that have new tests), a **Plots** section, and general **Elasticities** with the Marginal Effects options. Every new option is off by default, so an analysis runs exactly as in version 1.1.0 until you tick one, and a file saved under 1.1.0 opens with its options and results unchanged. Each analysis's own section below lists what it gains, and [Reading the diagnostics](#reading-the-diagnostics) says what each test tells you.

**The margins plot** draws the analysis's prediction against a covariate of the model, chosen in **Horizontal axis**: the expected value of the outcome, the probability of the event, the expected count, each category's probability in Ordered and Multinomial Regression, or the statistic chosen in the Tobit family. Each point sets the covariate to one of 50 values, every term containing it included, and averages the prediction over the rows, or, with **Other variables** at **At the means**, takes it at the means row (each factor level's indicator at its share, as the Marginal Effects at the Means do). The range is the observed one or a custom one; a custom range beyond the data is drawn, with a Notice that the curve extrapolates there, and for a log covariate the points at or below 0 are left out. **Lines by** draws one curve per level of a factor, or per value of a covariate (its mean and one standard deviation either side, or the values typed in **Line values**). Ordered and Multinomial Regression draw one curve per category instead, or, with **One panel per category**, one panel per category on a shared vertical scale. In Panel Regression under fixed effects the curve is for the average unit (Stata's `_cons`), and under first differences, which has no level, there is no margins plot.

**The effect plot** draws the conditional marginal effect of the **Focal variable** across the **Moderator**, the two boxes of Conditional Marginal Effects under Marginal Effects, so the plot and that table always describe the same pair. A covariate moderator gives a curve over 50 values, a factor moderator a point and interval per level, and a focal factor one curve per level other than the reference. A horizontal line marks zero. The band is pointwise: where it excludes zero, the effect at that value of the moderator differs from zero; it is not a band for the curve as a whole.

**The other plots** are a normal Q-Q plot of the residuals (Linear Regression), the ROC curve (Binary Regression), and the observed and predicted counts (Poisson and Negative Binomial Regression, with or without zero inflation), which draws the Observed and Predicted Frequencies table. The plots take their colors from jamovi's plot theme and color palette.

**The tables of plotted values.** Under each margins and effect plot, **Table of plotted values** lists every point the plot draws: the axis value, the line or category, the estimate, its delta-method standard error and the interval at the confidence level. It has a row for each point of each curve, so with Lines by a factor of many levels it grows long: 50 lines give 2,500 rows, which jamovi takes about two minutes to fill, while the plot itself takes seconds. Leave it off while you explore.

**Redrawing.** Ticking **Confidence band**, **Rug of observed values** or **One panel per category** redraws the plot by computing it again. That takes as long as drawing the plot did: about 20 seconds for the multinomial probit's margins plot on its example data.

**The elasticities.** Tick **Elasticity (ey/ex)**, **Semi-elasticity (dy/ex)** or **Semi-elasticity (ey/dx)**, and choose **Other variables**: **Averaged over the rows** gives the **Average Elasticities** table, and **At the means** the **Elasticities at the Means** table. With $\hat y$ the prediction and $s = \partial\hat y/\partial x$ its derivative, every term containing $x$ included, ey/ex averages $s x/\hat y$, dy/ex averages $s x$, and ey/dx averages $s/\hat y$, over the rows or at the means row, with delta-method standard errors. The table's footnote gives the scaling: "ey/ex: the percentage change in the prediction for a 1% change in x. dy/ex: divided by 100, the change in the prediction for a 1% change in x. ey/dx: times 100, the percentage change in the prediction for a one-unit change in x."
- **Covariates only.** A factor has no elasticity and is not listed, with a footnote.
- **The scale** is each prediction the analysis offers: each category in Ordered and Multinomial Regression, each statistic ticked under Marginal Effects in the Tobit family, the expected count $(1 - \pi)\mu$ in the zero-inflated models. A log or IHS covariate's elasticity is per unit of $x$ itself.
- **When ey/ex and ey/dx are blank.** They divide by the prediction, so when any prediction over the rows (or the one prediction at the means) is at or below 0, which can happen in Linear and Panel Regression and for Tobit's latent mean, they are blank, with a footnote giving the number of such predictions. dy/ex is always shown. Stata's `margins` computes them after `regress` and `tobit` whatever the sign, so this is a departure from Stata.
- **A log or IHS outcome** (Linear and Panel Regression) gives no general elasticities, with a Notice: they are in 1.1.0's Percentage Effects table (log) or Elasticities table (IHS).

**Coverage gaps.** Not every analysis gets every test:
- *Multinomial Regression* gets both plots and the elasticities, and no new test. Multinomial Regression offers no test of the independence of irrelevant alternatives: simulation studies find that the Hausman–McFadden and Small–Hsiao tests perform poorly even in large samples (Cheng and Long 2007, *Sociological Methods & Research* 35(4): 583–600). The tests that each predictor is zero across all outcomes, and that two outcomes can be combined, are reported as before. The link test does not apply to a model with several linear predictors.
- *Zero-inflated models* get the plots and the elasticities only: the link test and the Tobit-style tests have no single linear predictor to test. Version 1.3.0 adds a score test for zero inflation to Negative Binomial Regression (see [Zero-inflated models](#zero-inflated-models-poisson-and-negative-binomial-regression)).
- *Ordered Regression* gets the link test besides its existing Brant test, and no other: a heteroskedasticity or normality test of the latent errors would need a model this release does not add.
- *Truncated Regression* gets the link test but not the heteroskedasticity and normality tests: no Stata reference exists to validate them against (Stata's `truncreg` has no `het()`).
- *Fractional Regression* gets the link test; Papke and Wooldridge's RESET-type tests remain out of scope.

### Reading the diagnostics

Each test below states its null hypothesis, what a rejection does and does not tell you, and its Stata counterpart. The tables' footnotes repeat the main points.

**Do not choose the standard errors by a test.** The robust standard errors are the default in Linear Regression because they are valid whether or not the errors are heteroskedastic. Testing first and switching to classical standard errors when the test does not reject makes the later inference depend on the pre-test, and the intervals then cover less often than they claim. The heteroskedasticity tests describe the data; they are not a step before the standard errors. In the Tobit family it is different: Tobit's estimates, not only its standard errors, depend on the error assumptions, so its tests matter more than Linear Regression's.

- **Breusch–Pagan** (Linear). Null: the error variance does not change with the fitted values (or, with **Breusch–Pagan variables** set to **Predictors**, with the predictors). It is Koenker's $nR^2$ form of the regression of the squared residuals, which does not assume normal errors. A rejection says the variance changes; it does not make the coefficients biased, and robust and clustered standard errors are valid either way. Stata: `estat hettest, iid` (fitted values) and `estat hettest, rhs iid`.
- **White's test** (Linear). Null: the error variance does not change with the predictors, their squares and their products. It also reacts to a misspecified mean, so a rejection can mean either. Stata: `estat imtest, white`.
- **Variance inflation factors** (Linear). Not a test: each VIF, $1/(1 - R^2_j)$, says how much collinearity with the other columns inflates that coefficient's variance. No cutoff is a test, and products, squares and factor-by-covariate terms have large VIFs by construction (their footnote says so). Stata: `estat vif`.
- **RESET** (Linear). Null: the mean is linear in the model's terms; the test adds the 2nd to 4th powers of the fitted values and tests them with an $F$ test. A rejection suggests a missing term or nonlinearity, but not which; it is a general check of functional form, not a test of any one alternative. Stata: `estat ovtest`.
- **Normality of the residuals** (Linear): the skewness and kurtosis test (with Royston's adjustment) and Shapiro–Wilk. Null: normal errors. In large samples both reject small departures that do not matter, because inference on the coefficients does not rely on normal errors there; in small samples they have little power. Shapiro–Wilk's normal approximation is reliable for 4 to 2,000 observations, and a footnote says when the model is outside that range. Stata: `sktest` and `swilk`. **The normal Q-Q plot** shows the same thing: the sorted residuals against normal quantiles, Stata's `qnorm`.
- **Heteroskedasticity test** (Tobit, Interval). Null: $\sigma$ is constant, against $\sigma_i = \sigma\exp(z_i'\gamma)$ with $z$ the predictors. A likelihood-ratio test under model-based standard errors without weights, a Wald test otherwise. A rejection matters: unlike linear regression, the Tobit model's estimates are inconsistent when $\sigma$ is not constant. Stata: `intreg …, het()` with `lrtest`, or `test` on the `lnsigma` equation for the Wald form.
- **Normality test** (Tobit, Interval): the conditional-moment test of the errors' third and fourth moments (Pagan and Vella 1989; Skeels and Vella 1999). Null: normal errors, which the model's estimates also depend on. Its p-value is a parametric bootstrap: by default 499 replicates with seed 12345, set beside the test. The asymptotic $\chi^2$ p-value rejects too often in samples of ordinary size, so it is not shown. Another seed gives a slightly different p-value, and more replicates a steadier one. The R code under "Tobit and truncated regression in R" reproduces the p-value exactly, with the same draws. Under clustered standard errors and with probability weights the test is blank: the bootstrap draws each row independently. Stata's `tobcm` gives the same statistic, after `version 12: tobit …, ll(0)` only, and reports bootstrap critical values, not a p-value.
- **Area under the ROC curve** (Binary). Not a test of fit: the probability that a random event gets a higher predicted probability than a random non-event, with DeLong's standard error and an interval clipped to [0, 1]. A high area says the model separates events from non-events, not that its probabilities are right. Stata: `roctab ybin phat, detail` and `lroc`. **The ROC curve** draws sensitivity against 1 − specificity at every cutoff.
- **Hosmer–Lemeshow** (Binary). Null: the predicted probabilities match the observed event rates in groups of rows sorted by their prediction (10 groups by default). The result depends on the number of groups, and the test has low power: a large p-value is weak evidence of fit. Stata: `estat gof, group(10) table`.
- **Link test** (Binary, Ordered, Fractional, Poisson, Negative Binomial, Tobit, Truncated, Interval). The model refitted on its linear predictor and its square, with the analysis's standard errors, weights and limits; an exposure or offset is already in the linear predictor, so the refit has none. In Ordered Regression it is not available when coefficients vary across thresholds, which leaves no single linear predictor. Null: the square's coefficient is zero. A nonzero coefficient suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. Stata: `linktest`, with the analysis's `vce()` and limits typed on it.
- **Wooldridge's test for serial correlation** (Panel, under Specification Tests). Null: no first-order serial correlation in the idiosyncratic errors, from the regression in first differences; $F(1, G - 1)$ with $G$ the units used. It is computed whatever the estimator. Clustered standard errors, the default, are valid whether or not there is serial correlation. Stata: `xtserial` (user-written).

**Weights and clustering.** With probability weights, Breusch–Pagan, White, both normality tests and the Q-Q plot, the Tobit-family normality test, Hosmer–Lemeshow, the ROC area and curve, and Wooldridge's test are not shown, with a footnote: Stata refuses them too. Under clustered standard errors, Breusch–Pagan, White and the normality test of the Tobit family are blank, because they assume independent rows. The variance inflation factors, RESET, the link test and the Tobit family's heteroskedasticity test are computed with weights.

### Saving predicted values and residuals

Version 1.4.0 adds a **Save** section, the last of each analysis's options, as in jamovi's own Linear Regression. Each checkbox in it writes a new column to the spreadsheet, row by row:

| Analysis | Save | The column holds |
|---|---|---|
| Linear Regression | **Predicted values**, **Residuals** | $\hat y_i = x_i'b$ and $y_i - \hat y_i$, on the scale fitted: with **Outcome transformation** at Log or IHS, those of $\ln(y)$ or $\text{asinh}(y)$ |
| Fractional Regression | **Predicted values**, **Residuals** | the predicted mean $G(x_i'b)$, a fraction, and $y_i - G(x_i'b)$ |
| Binary Regression | **Predicted probability** | $\Pr(y_i = \text{event})$, the event that **Event level** sets |
| Ordered and Multinomial Regression | **Predicted probabilities** | one column per category, $\Pr(y_i = j)$; in Ordered Regression's generalized model the values as the model computes them, negative ones included (the Notice about negative probabilities says when) |
| Poisson and Negative Binomial Regression | **Predicted mean** | the expected count $\exp(x_i'b)$ at the row's own exposure, or $\exp(x_i'b + \text{offset})$; in a zero-inflated model $(1 - \pi_i)\mu_i$ |
| Tobit, Truncated and Interval Regression | **Linear prediction** | $x_i'b$: the mean of the latent outcome (Tobit, Interval), or of the outcome without truncation (Truncated) |
| Panel Regression | **Linear prediction**, **Residuals** | $x_{it}'b$ and $y_{it} - x_{it}'b$ under pooled OLS; under fixed effects $x_{it}'b$ with the average of the unit intercepts, and the within residual; under random effects $x_{it}'b$, and $y_{it} - x_{it}'b - \hat u_i$ with $\hat u_i$ the unit's predicted effect |

- **Rows the model did not use are left empty:** rows with a missing value, a zero or negative weight, a level dropped because it predicts the outcome perfectly, and rows a filter excludes. A row a filter brings back is filled when the analysis runs again.
- **When the analysis stops with an error**, its saved columns are emptied, and a single column shows the checkbox's label, for example "Predicted values", until the analysis runs again.
- **Each column's title names the outcome**, for example "Predicted values (y)", and its description names the analysis. The column is refilled when an option that changes the fit changes (the outcome, the predictors and their terms, the standard errors, the weights), and kept as it is when another option changes. Unticking the checkbox removes the column.
- **Panel Regression** saves them for the pooled, fixed-effects and random-effects estimators only. Under between effects and first differences there is no value per row, so the columns are left empty, with a Notice.
- **In R**, the Save options are not arguments of the analysis functions, because jamovi's compiler leaves options of this kind out. The values are in the estimator's result (see [Running an analysis in R](#running-an-analysis-in-r)).

### Opening plotted values as data

Beside each **Table of plotted values**, a button, **Open plotted values as data**, opens the plot's values as a new data set in a second jamovi window, in under a second, where the table can take minutes to fill. It needs the plot drawn, and is greyed out while the plot is off.

The data set has one row for each point the plot draws, in the table's order, and these columns:
- the **Lines by** variable (or, in the effect plot, the focal variable's level), when the plot has lines;
- the variable on the horizontal axis;
- **Outcome**, the category, in Ordered and Multinomial Regression;
- **Estimate** (the margins plot) or **Effect** (the effect plot), with its delta-method **SE** and the interval's **Lower** and **Upper** bounds at the confidence level; a point that cannot be computed is left empty.

Each column's description says what it holds, and the window's title names the plot and the analysis. The button works only in jamovi. In R, jamovi's syntax for an analysis right after a click shows `mpOpen = TRUE` (or `epOpen = TRUE`): run in R, the call gives the analysis's results with a Notice, and the values are in the table of plotted values (`mpTable = TRUE` or `epTable = TRUE`).

### Linear Regression (Robust SE)

It estimates a linear model by ordinary least squares and reports a model-fit table ($N$, $R^2$, adjusted $R^2$, root MSE, the model $F$ test and, when clustered, the number of clusters), a coefficient table with confidence intervals, and an optional plot of residuals against fitted values. The standard errors can be:

- Classical;
- heteroskedasticity-robust, HC1 (the default) or HC3;
- cluster-robust, CR1, with a cluster variable.

Probability weights are available with HC1 and CR1 standard errors.

**New in 1.1.0.** A **Marginal Effects** section, all off by default: average marginal effects, marginal effects at the means and predictive margins by factor level (the expected value of the outcome), conditional marginal effects and their differences, and turning points, as described above. In a model without terms a covariate's average marginal effect is its coefficient; with terms it combines them. The term tests are Wald $F$ tests with the selected standard errors, on $(q, G - 1)$ degrees of freedom when clustered.

**The outcome transformation** (beside Dependent Variable; Linear and Panel Regression only): **None** (the default), **Log** or **IHS**.

- **Log** fits $\ln y$. A zero or negative $y$ in the rows used stops the analysis, as on the bundled Simulated OLS data: "ln(y) needs values above 0, but 369 rows used have y at or below 0. Use the inverse hyperbolic sine (IHS), or model y with Poisson Regression, which accepts zeros." A **Percentage Effects** table gives each effect as a percentage of $y$. For a covariate in levels (or an IHS covariate) it is 100 times its average marginal effect, the approximate percentage change in $y$ per unit of $x$. For a factor level it is the exact percentage change, $100(e^b - 1)$ without interactions (with interactions, the average of the rows' exact changes). For a covariate entering only as $\ln x$ it is the elasticity, which is its coefficient. Predictions and margins stay on the log scale; there is no retransformation to levels. A Notice says so: "Effects on the mean of y in its own units are not estimated from a model of ln(y). Poisson Regression with robust standard errors estimates them directly."
- **IHS** fits $\text{asinh}(y)$, which accepts any value. An **Elasticities** table gives the elasticities of Bellemare and Wichman (2020, *Oxford Bulletin of Economics and Statistics* 82(1), 50–61) at the means of $y$ and $x$. For a factor level it gives the percentage change from the mean of $y$, taken as the reference level's value. A **Units Check** table refits the model with $y$ divided by 100 and shows how far each elasticity moves. When any moves by more than 10%, or changes sign, a warning says so. On the bundled data, `y` on x1, x2 and f1 gives: "The elasticities change by up to 11.32% when y is measured in hundreds (Units Check table). Inverse hyperbolic sine results depend on the outcome's units; consider Poisson Regression with robust standard errors." The largest change there is f1's Middle income level, from 32.0% to 28.4%. When the mean of $y$ is not above 0, the elasticities are not defined, and only the coefficients are shown, with the Notice "The elasticities are not computed: the mean of y is not above 0, and an elasticity at the mean divides by it. The coefficients are shown." See [Outcomes with zeros or negative values](#outcomes-with-zeros-or-negative-values) before choosing the IHS.

**New in 1.2.0** (see [Diagnostics, plots and elasticities](#diagnostics-plots-and-elasticities) and [Reading the diagnostics](#reading-the-diagnostics)):
- **Diagnostics:** Breusch–Pagan's test (Koenker's $nR^2$ form, on the fitted values or on the predictors), White's test, variance inflation factors, Ramsey's RESET, and the normality of the residuals (the skewness and kurtosis test, and Shapiro–Wilk). The tests describe the fit, not the variance estimator, so they do not change with the standard errors. Breusch–Pagan and White are blank under clustered standard errors; with probability weights only the variance inflation factors and RESET are shown. With a log or IHS outcome the tests use that model's residuals, as a footnote says. When the model fits the data exactly, the tests that use the residuals are blank.
- **Plots:** the normal Q-Q plot of the residuals, the margins plot and the effect plot.
- **Elasticities** of the expected value of the outcome; none with a log or IHS outcome.

### Binary Regression (Logit/Probit)

It fits the logit or probit model by maximum likelihood. The outcome is either numeric with only the values 0 and 1, where 1 is the event, or a factor with exactly two levels, where the **Event level** box chooses the event (by default the larger value when both levels are numbers, otherwise the second level as listed). The options are:

- **Link:** logit (the default) or probit.
- **Standard errors:** model-based (the observed information, the default), robust, or clustered on a cluster variable. Probability weights require robust or clustered standard errors.
- **Model fit:** $N$, the log likelihood (the log pseudolikelihood with weights), the model test (likelihood ratio under model-based standard errors, Wald otherwise), McFadden's pseudo $R^2$, AIC and BIC, and the number of clusters.
- **Coefficients**, with $z$ tests and confidence intervals, and **odds ratios** (logit only).
- **Marginal effects:** average marginal effects (on by default), marginal effects at the means, and predictive margins by factor level, all with delta-method standard errors. A factor level's effect is the discrete change from the reference level.
- **Classification:** a classification table at a chosen cutoff (default 0.5), and the area under the ROC curve.

With probability weights, AIC, BIC, the classification table and the AUC are hidden, each with a footnote saying why, and the pseudo $R^2$ is marked as computed from the pseudo-likelihood.

**New in 1.1.0:** the Model section, conditional marginal effects, turning points and the two tests, as described above. Here the **differences between conditional effects** are the test of an interaction on the probability scale, which the product's coefficient is not.

**New in 1.2.0:**
- **Diagnostics:** the area under the ROC curve with DeLong's standard error and an interval at the confidence level (Model Fit's AUC column is unchanged), the Hosmer–Lemeshow test with its **Groups** (10 by default) and an optional groups table, and the link test. With probability weights the ROC area, the ROC curve and Hosmer–Lemeshow are hidden, as the AUC is.
- **Plots:** the ROC curve, the margins plot of the probability of the event, and the effect plot.
- **Elasticities** of the probability of the event.

### Ordered Regression (Logit/Probit)

It fits the ordered logit or probit model, $P(y \le j \mid x) = F(\kappa_j - x'\beta)$ for thresholds $\kappa_1 < \dots < \kappa_{J-1}$, so a positive coefficient moves probability toward higher categories. The outcome is numeric with at least three distinct values, in value order, or a factor with at least three levels, in the order listed (see the known behaviors below). The options are:

- **Link:** logit (the default) or probit.
- **Standard errors:** model-based (the default), robust or clustered, and probability weights with robust or clustered standard errors, as in binary regression.
- **Vary across thresholds:** a predictor placed here, as well as in Covariates or Factors, gets a coefficient for each threshold, which gives the generalized ordered model: some predictors give the partial proportional odds model, all of them the fully generalized model. The box offers only the predictors in the model. A **test of the constraints** that the varying coefficients are equal across thresholds is then shown (likelihood ratio under model-based standard errors without weights, Wald otherwise).
- **Model fit:** as in binary regression; the **thresholds** with their standard errors and confidence intervals; the coefficients, with an extra Threshold column for a varying predictor.
- **Odds ratios** (logit only), for the slopes. Thresholds are never exponentiated.
- **Marginal effects** on the probability of every category, in one table with an Outcome column: average marginal effects, marginal effects at the means, and predicted probabilities of each category by factor level.
- **Brant test** of proportional odds, overall and for each predictor (logit, model-based standard errors and no weights).

With probability weights, AIC and BIC are hidden, and the constraint test is always the Wald test.

**New in 1.1.0:**
- **Terms** enter with one coefficient, unless they vary across thresholds. Vary across thresholds takes main effects (variables) only; since 1.3.0, products and squares vary through their own box, Vary across thresholds (terms), filled from the model's terms. The panel's Vary across thresholds box holds variables only, so a term can reach it only from R (`ordreg_fit()` with a two-name entry in `vary`), which rejects it with "Vary across thresholds takes main effects only; x1 × x2 is a term. Put it in Vary across thresholds (terms)." A variable can vary while its products do not, and a product can vary while its variables do not.
- **The Brant test** keeps one row per column, products included, and its overall test counts them, as SPost13's `brant` does.
- **The conditional effects** have an Outcome column, one row per category.
- **Turning points** are not shown, with the Notice quoted above.

**New in 1.2.0:**
- **The link test,** refitted with its thresholds. It is not available when coefficients vary across thresholds, which leaves no single linear predictor; a Notice says so. The Brant test and the test of the constraints are unchanged.
- **Plots:** the margins plot and the effect plot, with a curve for each category, or one panel per category. There is no Lines by.
- **Elasticities** of each category's probability, in one table with an Outcome column.

**New in 1.3.0:**
- **Products and squares that vary across thresholds.** **Vary across thresholds (terms)**, below Vary across thresholds, lists the products and squares of Model Terms. A term moved into it gets a coefficient for each threshold, as a variable in Vary across thresholds does, and a term removed from Model Terms leaves it. The two boxes are independent: a product can vary while its variables do not, and the reverse. When a varying term's variable is in the model but does not vary, a Notice says so: "x1 × x2 varies across thresholds but x1 does not. The effect of x1 then differs across thresholds only through x1 × x2. Add x1 to Vary across thresholds if its own effect should vary."
- **What counts the varying columns.** The marginal effects, margins and conditional effects on each category, the tests of each term and of each variable, and the test of the constraints all use the varying term's coefficient at every threshold. The Brant test is unchanged, and the warning on negative fitted probabilities applies as before.

### Multinomial Regression (Logit/Probit)

It fits the multinomial logit, $P(y = j \mid x) = \exp(x'\beta_j)/\sum_m \exp(x'\beta_m)$, or the multinomial probit with independent standard normal errors, the model of Stata's `mprobit`. Each outcome other than the base outcome has its own coefficients, which compare it with the base, and the base's are zero. The outcome is a factor with at least three categories (Nominal, or Ordinal, whose order is then not used) or a numeric variable with at least three distinct values. The options are:

- **Base outcome:** None (the default) uses the first category present; or choose one of the outcome's categories. How the default is found is described below.
- **Link:** logit (the default) or probit.
- **Standard errors:** model-based (the default), robust or clustered, and probability weights with robust or clustered standard errors, as in binary regression.
- **Model fit:** as in binary regression.
- **Coefficients** by outcome, with $z$ tests and confidence intervals, and **relative risk ratios** (logit only), $e^{\hat\beta}$, the factor by which a one-unit increase multiplies $P(y = j)/P(y = \text{base})$.
- **Marginal effects** on the probability of every outcome, in one table with an Outcome column: average marginal effects (on by default), marginal effects at the means, and predictive margins by factor level. Each predictor's effects sum to zero across the outcomes, because the probabilities sum to one.
- **Tests of each predictor across outcomes** (on by default): that all of a predictor's coefficients are zero, in every outcome's equation at once. Unlike the coefficients' own $z$ tests, they do not depend on the base outcome.
- **Tests for combining outcomes** (off by default): for every pair of outcomes, that their coefficients are equal apart from the intercepts, so that the two could be merged into one category.

Both tests are likelihood-ratio tests under model-based standard errors without weights, and Wald tests otherwise. With probability weights, AIC and BIC are hidden. Choosing another base outcome changes the coefficients and the relative risk ratios, but not the predicted probabilities, the marginal effects, the fit or the tests.

**The default base outcome.** With Base outcome at None, the base is the first category present among the rows used, in the order the analysis gives the categories:

- **An outcome with numeric codes** (a Continuous variable, or an Integer variable set to Nominal or Ordinal) is ordered by its codes, lowest first, whatever order jamovi lists its levels in. Its default base is the smallest code, and reordering the levels in the variable's setup does not change it; when the listed order differs from the codes' order, a Notice says so and names the base. To use another base, choose it in Base outcome; a Continuous outcome has no levels to choose from, so set it to Nominal first.
- **A Text outcome** is used in the order its levels are listed in the variable's setup, so its default base is the first level listed, and reordering the levels there changes it. A CSV file's text levels are imported in alphabetical order.

The coefficient table's footnote names the base. Stata's default base is the most frequent outcome instead, so set `baseoutcome()` when comparing.

**New in 1.1.0:**
- **Product columns** enter every outcome's equation.
- **Tests of each predictor across outcomes** gets one row per term of the model: the same rows as before for a model of main effects, and a row for each interaction or square.
- **Tests of each variable with all its terms** is a new table. It sits in the Tests section, after the tests for combining outcomes.
- **The conditional effects** have an Outcome column.
- **Turning points** are not shown, with a Notice, as in Ordered Regression.

**New in 1.2.0:** the margins plot and the effect plot, with a curve for each category or one panel per category, and the elasticities of each category's probability, as in Ordered Regression. There is no new test, and the existing tests are unchanged (see the coverage gaps under [Diagnostics, plots and elasticities](#diagnostics-plots-and-elasticities)).

### Fractional Regression (Logit/Probit)

It fits the fractional response model of Papke and Wooldridge (1996) for an outcome between 0 and 1, such as the share of a budget, a participation rate or a proportion, exact zeros and ones included. The model is for the mean, $E(y \mid x) = F(x'\beta)$, with $F$ the logistic (logit) or standard normal (probit) distribution function, so every prediction lies between 0 and 1. It is estimated by Bernoulli quasi-maximum likelihood: the binary model's log likelihood, applied to the fractional outcome. The estimates are consistent whenever the mean is correctly specified, whatever else the distribution of $y$ looks like, and the outcome is used as it is, with no transformation and no split into zeros and ones. The options are:

- **Link:** logit (the default) or probit.
- **Standard errors:** robust (the default), clustered on a cluster variable, or model-based. **Robust is the default here, unlike the other analyses,** because the estimator is valid when only the mean is correct, and so is the robust variance; the model-based variance is not. It assumes that the variance of $y$ given the predictors is $\mu(1 - \mu)$, with $\mu$ its predicted mean, as for a 0/1 outcome, which rarely holds for a fractional outcome, and its footnote says so. Probability weights require robust or clustered standard errors.
- **Model fit:** $N$, the log pseudolikelihood (so labeled in every fit, as Stata's `fracreg` does), the deviance $R^2$, the Wald test of the slopes (under every standard-error type) and the number of clusters. There are no likelihood-ratio tests, AIC or BIC: for a fractional outcome the objective is not a likelihood.
- **Outcome summary** (on by default): the number and percentage of the rows used at 0, between 0 and 1, and at 1 (with weights, also the weighted shares), and the mean of the outcome.
- **Coefficients**, with $z$ tests and confidence intervals, and **odds ratios** (logit only): $e^{\hat\beta}$ is the factor by which a one-unit increase multiplies $E(y \mid x)/\lbrace1 - E(y \mid x)\rbrace$, the odds of the mean.
- **Marginal effects** on $E(y \mid x)$: average marginal effects (on by default), marginal effects at the means, and predictive margins by factor level, all with delta-method standard errors. For a share, an average marginal effect of 0.02 is two percentage points.

**A variable measured from 0 to 100.** The outcome is never rescaled. A percentage is rejected with a message giving the range of the values found, and when every value lies between 0 and 100 and more than half of the nonzero values exceed 1, the message adds "If 'y' is a percentage, divide it by 100." Compute the share as a new variable in jamovi (for example, `pct / 100`) and use that. The base-R code that reproduces this analysis's tables is under "Using the syntax in R".

**New in 1.1.0:** the Model section, conditional marginal effects, turning points and the two tests, as described above. The tests are Wald $\chi^2$ tests under every standard-error type, because the fractional model's objective is not a likelihood.

**New in 1.2.0:** the link test, refitted with the analysis's standard errors (Stata's `linktest` refuses after `fracreg`, so the validation's reference is that refit written out); the margins plot and the effect plot of $E(y \mid x)$; and its elasticities.

### Count Regression: Poisson and Negative Binomial

Two analyses fit regression models for a count outcome, $y = 0, 1, 2, \dots$, such as a number of doctor visits, insurance claims or late payments: **Poisson Regression** and **Negative Binomial Regression**, the equivalents of Stata's `poisson` and `nbreg`. Both model the mean, $E(y \mid x) = \exp(x'\beta + o)$, where $o$ is the log of an exposure or a given offset. They are two analyses rather than one so that each has its own default standard errors, as in Stata. The outcome is a numeric variable with no negative values, not 0 in every row. The options are:

- **The model.** Poisson Regression is estimated by Poisson quasi-maximum likelihood: its estimates are consistent whenever the mean is correctly specified, whatever the variance of $y$, so it is valid for overdispersed counts, and it also fits an outcome that is not a whole number, with a Notice. Negative Binomial Regression fits the NB2 model, $\text{Var}(y \mid x) = \mu + \alpha\mu^2$ with $\mu$ the mean, by maximum likelihood, and requires whole numbers.
- **Exposure or offset.** An **Exposure** variable, such as the months each account was observed, enters as $\ln(\text{exposure})$ with its coefficient fixed at 1, so the model describes the rate per unit of exposure. It must be greater than 0 in every row used. An **Offset** enters as given. Set one or the other: both together are rejected, because an exposure $e$ is the same as the offset $\ln e$.
- **Standard errors:** robust, clustered on a cluster variable, or model-based (the observed information). **Robust is the Poisson default,** as in Fractional Regression, because the model-based variance assumes that the variance of $y$ given the predictors equals its mean, which counts rarely satisfy; on overdispersed data the model-based standard errors are too small, and their footnote says so. **Model-based is the negative binomial default,** from the observed information of the coefficients and $\ln\alpha$ together, as `nbreg` computes it, because that model has a variance of its own. Probability weights require robust or clustered standard errors.
- **Model fit:** $N$, the log likelihood (the log pseudolikelihood with weights), McFadden's pseudo $R^2$, AIC and BIC (counting $\alpha$ for the negative binomial), the model test (likelihood ratio under model-based standard errors, Wald otherwise), and the number of clusters.
- **Outcome summary** (on by default): the number and percentage of zeros, the mean, the variance and their ratio, the maximum and, with an exposure, the count per unit of exposure. A variance far above the mean suggests overdispersion, though these figures do not condition on the predictors.
- **Goodness of fit** (Poisson, on by default): the deviance and Pearson $\chi^2$ statistics on $N - k$ degrees of freedom, which test the Poisson assumption that the variance equals the mean. A value per degree of freedom well above 1 indicates overdispersion.
- **Dispersion and the overdispersion test** (negative binomial): $\ln\alpha$ and $\alpha$ with their standard errors, and the likelihood-ratio test of $\alpha = 0$, the Poisson model. Because $\alpha$ cannot be negative, $\alpha = 0$ lies on the boundary, and the $p$-value is half the $\chi^2(1)$ upper tail, as `nbreg` reports it. The test is shown only with model-based standard errors and no weights, because it assumes that the negative binomial model holds exactly.
- **Coefficients**, with $z$ tests and confidence intervals, and **incidence-rate ratios** (on by default): $e^{\hat\beta}$, the factor by which a one-unit increase multiplies the expected count, per unit of exposure when one is set.
- **Marginal effects** on the expected count, at each row's exposure: average marginal effects (on by default), marginal effects at the means (the covariates at their means, with each row's exposure kept and averaged, as Stata's `margins, atmeans` does), and predictive margins by factor level, all with delta-method standard errors.
- **Observed and predicted frequencies** (off by default): for each count from 0 up to a cap $K$, and a last row "$K$ or more", the observed share of the rows and the average predicted probability under the fitted model. $K$ is the smallest count with at most 5% of the rows at or above it, and at most the largest count and 20. It is the plainest check of how well a model fits the zeros: on overdispersed data the Poisson model predicts far fewer zeros than are observed.

With probability weights, AIC, BIC and the goodness-of-fit statistics are hidden, each with a footnote saying why, and the pseudo $R^2$ is marked as computed from the pseudolikelihood.

**When the estimates do not exist.** A factor level whose rows all have $y = 0$ has a coefficient of minus infinity, and so does a covariate, or a combination of covariates, that takes one value on every row with $y > 0$ and moves the rows at 0 in one direction only. Both analyses check for these cases before fitting. Such a factor level is omitted with its rows, with a warning naming the level and the number of rows; such a covariate or combination is rejected, with a message naming it. Stata's `poisson` and `nbreg` check neither (see the known behaviors below).

**$\alpha$ at the boundary.** When the data show no overdispersion, the negative binomial likelihood is largest at $\alpha = 0$, the Poisson model. Negative Binomial Regression then reports the Poisson estimates, with $\alpha = 0$ and the test statistic 0 ($p = 1$), and a Notice; `nbreg` instead reports that it did not converge. The base-R code that reproduces both analyses' tables is under "Using the syntax in R".

**New in 1.1.0:**
- **The terms,** as described above. An exposure or offset never enters a term, and a variable used as the exposure cannot also be a covariate.
- **The Notice for an outcome that is not a whole number** in Poisson Regression now says what changes. With $k$ such values in the outcome `y` it reads: "k values of 'y' are not whole numbers, so the model is fitted by Poisson pseudo-maximum likelihood. The coefficients are valid if the model for the mean is right, but the model-based standard errors, the likelihood-ratio tests, AIC, BIC and the goodness-of-fit tests assume counts. Use robust standard errors." Every result is shown as before.
- **Negative Binomial Regression** still rejects such an outcome.

**New in 1.2.0:**
- **The link test.** The linear predictor includes the log exposure or the offset, as Stata's `predict, xb` does, so the refit has none; Negative Binomial Regression estimates $\alpha$ again in the refit.
- **Observed and predicted counts,** a plot of the Observed and Predicted Frequencies table: bars for the observed shares and a line for the predicted ones, with the table's bins, $0$ to $K - 1$ and "$K$ or more". It is not drawn for a Poisson outcome that is not a whole number, with the existing Notice. The Goodness of Fit table is unchanged.
- **Plots:** the margins plot and the effect plot of the expected count, at each row's exposure.
- **Elasticities** of the expected count.

### Zero-inflated models (Poisson and Negative Binomial Regression)

Some data have more zeros than a count model predicts, because some rows are always 0: households that never pay late, people who never visit a doctor. A **zero-inflated model** treats each row as such an excess zero with probability $\pi$, given by a second equation, and otherwise as a draw from the count model, so that $P(y = 0) = \pi + (1 - \pi)p_0$, with $p_0$ the count model's probability of 0, and $E(y \mid x, z) = (1 - \pi)\mu$. Check **Zero-inflated model** in the **Zero Inflation** section: Poisson Regression then fits the zero-inflated Poisson model (ZIP), the equivalent of Stata's `zip`, and Negative Binomial Regression the zero-inflated negative binomial model (ZINB), Stata's `zinb`, both by maximum likelihood. With the checkbox off, every option and result is that of version 0.7.0.

- **The inflation equation.** The predictors of $\pi$ go in **Inflation covariates** and **Inflation factors**, from the section's own variable list; they can be the count equation's predictors, some of them, or others. With both boxes empty, $\pi$ is one constant for every row (Stata's `inflate(_cons)`). **Inflation link:** logit (the default) or probit, $\pi = F(z'\gamma)$; a positive inflation coefficient raises the probability of an excess zero. The boxes are used only when the checkbox is on (in Negative Binomial Regression, also when **Score test for zero inflation** is checked); otherwise they are ignored, with a Notice.
- **The results.** The coefficient table gains an Equation column, the count rows first and then the inflation rows. The incidence-rate ratios are for the count part, among rows that are not excess zeros. The marginal effects, predictive margins and frequencies are on the expected count $(1 - \pi)\mu$, so an effect includes the change in $\pi$, and a factor level is set in both equations. The model test and McFadden's $R^2$ compare the model with the one with the count equation's intercept only and the same inflation equation, as `zip` and `zinb` do. The default standard errors are those of the analysis without inflation: robust for ZIP and model-based for ZINB. In Negative Binomial Regression the overdispersion test compares ZINB with ZIP, as `zinb, zip` does. Poisson Regression's Goodness of Fit table, which tests the Poisson model without inflation, is not shown, with a Notice.
- **The Zero Inflation table** (on by default) compares the zero-inflated model with the same model without inflation, fitted to the same rows: the log likelihood, AIC and BIC of each, the observed share of zeros and each model's predicted share, the average $\pi$, and the likelihood-ratio statistic $2(\ell - \ell_{\text{without}})$. With the inflation equation's intercept alone, its $p$-value is half the $\chi^2(1)$ upper tail ($\bar\chi^2_{01}$), because no zero inflation means $\pi = 0$, the edge of the possible values. With inflation predictors the statistic has no $p$-value: without zero inflation their coefficients are not identified, so the statistic has no standard distribution, and the footnote suggests comparing AIC and BIC or testing with the intercept alone. The test is shown only with model-based standard errors and no weights, and AIC and BIC are hidden with weights. In Poisson Regression a footnote warns that excess zeros against the Poisson model can also come from overdispersion; ZINB against NB2 separates the two.
- **No Vuong test.** Stata 19 refuses `zip, vuong` and `zinb, vuong` ("Vuong test is not appropriate for testing zero inflation"). Stata's note on it says only that recent work has shown the test to be inappropriate, and names no one. Wilson (2015, *Economics Letters* 127, 51–53) shows why. The model without inflation is the zero-inflated model at $\pi = 0$, nested in it and on the boundary, so a test for non-nested models does not apply and Vuong's statistic is not standard normal. In this module's Monte Carlo study (1,000 rows, 500 replications per process; [`COUNT_SPEC.md`](COUNT_SPEC.md), Section 9, Z0 c), the Vuong test rejected in 0.0% to 11.0% of replications at the 5% level when there was no zero inflation, and in 3.8% against a modest ZINB inflation, where the likelihood-ratio test rejected in 43.6%. The module shows the likelihood-ratio test and the information criteria instead.
- **No zero inflation in the data.** When the data show no excess zeros beyond the count model's, the likelihood is largest at $\pi = 0$. The analysis then reports the model without zero inflation, fitted to the same rows, with the inflation rows blank, $\pi = 0$, the statistic 0 and a Notice: "The estimated probability of an excess zero is 0: the data show no zero inflation beyond the count model's, so the model without zero inflation is reported." On such data Stata's `zip` and `zinb` either stop with "convergence not achieved" or report "converged" with inflation coefficients near $\pm 40$. Likewise, when ZINB's likelihood is largest at $\alpha = 0$, Negative Binomial Regression reports the ZIP estimates, with a Notice.
- **When the estimates do not exist.** The inflation equation has its own ways to fail. A factor level whose rows are all 0 is omitted with its rows, with a warning. A level whose rows are all positive, or a covariate that separates the zeros from the positive counts, is rejected, with a message naming it. After fitting, the likelihood can keep rising as some inflation coefficients go to plus or minus infinity, so that $\pi$ is exactly 0 or 1 for some rows: when the inflation predictors separate some zeros from the positive counts, or when some groups show no excess zeros. The analysis checks for this after every fit, by restarting from the estimate along each inflation coefficient and along each direction that separates some zeros (found by a small linear program for each zero), and rejects the fit when a restart climbs above it, naming the terms that carry the direction. On the bundled `late_payments`, which has no excess zeros beyond the negative binomial model, ZINB with x2 and f1 in the inflation equation gives: "Inflation equation: the likelihood keeps rising as the coefficients of Intercept and f1: Middle income go to plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows. This happens when the inflation predictors separate the zeros of 'late_payments' from the other counts, or when some rows show no excess zeros beyond the count model's. Remove f1 from the inflation equation, or fit the model without zero inflation." Even a correctly specified model can have no maximum in a given sample: in the validation's Monte Carlo study of ZINB (2,000 rows), 6 of 500 data sets drawn from the model itself had none for at least one link. An outcome with no zeros is rejected, and so, for ZIP as for ZINB, is an outcome that is not a whole number.
- **Files saved under 0.7.0** open with the new options at their defaults, so with zero inflation off and the same results.
- **Terms (1.1.0).** The Model section's terms enter the count equation; since 1.3.0 the inflation equation has terms of its own (below). A variable's test in **Tests of each variable with all its terms** takes its columns in both equations, with the footnote "Each row tests the variable's coefficients in both the count and the inflation equations, jointly."

**New in 1.2.0:** the plots (observed and predicted counts, margins and effect) and the elasticities, on the expected count $(1 - \pi)\mu$. There is no link test: the model has two linear predictors (see the coverage gaps).

**New in 1.3.0:**
- **Terms in the inflation equation.** Below Inflation covariates and Inflation factors, the **Inflation model** builder works as the Model section does: select variables in **Inflation predictors** and choose **Interaction**, or set a covariate's power box to 2 for its square. **Inflation Model Terms** opens with the main effects of the inflation boxes, so a model without inflation terms runs as before. The Transformations list also has a row for each inflation covariate that is not a count covariate. The inflation rows of the coefficient table are labeled as the count equation's are (`x2 × w`, `w²`). The marginal effects, margins, conditional effects and their differences go through both equations: the focal variable and the moderator can come from either equation, and a product in either equation gives its interaction on the expected count $(1 - \pi)\mu$. A square in the inflation equation has no turning point, and a Notice says so when Turning points is checked. **Tests of Model Terms** lists the inflation equation's terms too, main effects included, under an **Equation** column (Count, Inflation), and **Tests of each variable with all its terms** has a row for each variable that is in the inflation equation only, with a footnote. If the builder refuses a square, see "A square after a product" under [Interactions, squares and transformations](#interactions-squares-and-transformations).
- **Transformations in both equations (1.3.0).** A covariate's log or IHS transformation applies in both equations, as everywhere else in the module. Until 1.2.1 the inflation equation used it untransformed, so a file saved before 1.3.0 with a transformed covariate in the inflation boxes reopens with different, corrected results.
- **A square in the inflation equation is slow.** On the bundled Simulated late payments (2,000 rows), Poisson Regression's zero-inflated model with x1² or x2² in the inflation equation takes 26 to 29 seconds for each run of the analysis, against about 2 seconds without a square, and every change of an option runs it again; on 500 rows it takes 2 to 3 seconds. Almost all of the time is the check for directions in which the likelihood keeps rising (under "When the estimates do not exist" above): with a square, it examines every run of zeros between two neighboring positive counts along the squared covariate. Set the other options before adding the square.
- **The zero-inflated negative binomial model often has no maximum with an inflation square.** On the bundled data, every such model tried (with x1², x2² or w² in the inflation equation) has none, and the analysis stops with the message on a likelihood that keeps rising, after about half a minute for x2². Some sets of inflation covariates without a square do the same: on `late_payments`, with x2, w and x2 × w in the inflation equation. That message is the expected result on such data, not a fault: remove the square or the term it names, or fit the model without zero inflation.

**The score test for zero inflation** (Negative Binomial Regression, 1.3.0). Check **Score test for zero inflation**, in the Zero Inflation section, to screen the inflation predictors without fitting the zero-inflated model. It tests the model without zero inflation against a zero-inflated negative binomial model in which the probability of an excess zero depends on the inflation predictors: the Inflation covariates and factors, with the terms of Inflation Model Terms. It runs whether or not Zero-inflated model is checked, and turning it on never changes the other tables. The **Score Test for Zero Inflation** table gives a joint $\chi^2$ test of all the inflation predictors, the intercept's $z$ (the test of a constant probability of an excess zero), each predictor's $z$ given the others, and a joint $\chi^2$ test of each factor or term with two or more columns.
- **The model it uses.** The test is computed under whichever negative binomial model has the larger likelihood: this analysis's, with variance $\mu + \alpha\mu^2$, or the one with variance $(1 + \delta)\mu$. A footnote names it and gives both log likelihoods; the second model's estimates are not shown.
- **What a flag means.** A significant result says that the zeros are not where the model puts them along those predictors. It does not show that some rows are always 0: a group with low counts, a dispersion that changes with a predictor, or a wrong count equation gives the same result, as the table's footnote says. With several predictors, some are flagged by chance.
- **When it is not shown.** With probability weights, or with robust or clustered standard errors, the table is not shown, with a Notice: the test relies on the model's likelihood and its model-based variance. With fewer than 10 rows at 0 it shows the statistics without $p$-values, because its $\chi^2$ approximation then fails. When an inflation predictor has missing values, the test uses the rows where every one is observed, and a footnote gives both numbers of rows.
- **An example.** On the bundled Simulated late payments, with `late_payments_zi` on x1, x2 and f1, `months_observed` as the Exposure, and x1, x2, w and f1 as the inflation covariates and factors, the test uses this analysis's model (log likelihood −2887.80, against −2943.57). It gives a joint $\chi^2(6) = 13.10$, $p = 0.042$; the intercept's $z = 2.22$; x2, $z = 2.42$ ($p = 0.015$); x1, $z = 0.78$; w, $z = -0.19$; and f1, $\chi^2(2) = 0.20$, $p = 0.91$. On `late_payments`, drawn without zero inflation, it flags nothing: $\chi^2(6) = 2.09$, $p = 0.91$. Three points about reading the example:
  - **A variable not flagged may still affect the probability of an excess zero.** `late_payments_zi` was drawn with that probability depending on x2 and on High income. The test flags x2, but not High income ($z = -0.27$), whose effect these data barely show.
  - **The joint $p$ of 0.042 is borderline,** not a firm result; x2's own $z$ is the clearer signal.
  - **The test assumes independent rows.** The bundled data were drawn in 40 clusters with a cluster effect. In the validation's Monte Carlo study, on data drawn that way without zero inflation, the joint test at the 5% level rejected in 7.75% of 2,000 samples, against 5.45% without the cluster effect. So on clustered data its $p$-values run somewhat small, and the example's $p = 0.042$ is weaker evidence still. The module offers no clustered form of the test.

The base-R code that reproduces the zero-inflated tables is under "Using the syntax in R" ("Zero-inflated count regression in base R").

### Tobit and Truncated Regression

Two analyses fit a regression for a continuous outcome that is observed only within limits: **Tobit Regression** and **Truncated Regression**, the equivalents of Stata's `tobit` and `truncreg`. Both start from the same latent model, $y^{\ast} = x'\beta + e$ with $e$ normal, mean 0 and standard deviation $\sigma$, and differ in what the data hold beyond a limit.

- **Censored or truncated is a fact about the data, not a choice of model.** In **censored** data, a unit beyond a limit is in the sample, recorded at the limit: an employee who would contribute less than nothing to a 401(k) plan contributes 0, and one who would contribute more than the plan allows contributes the limit. That is Tobit Regression. In **truncated** data, a unit beyond a limit is not in the sample at all: an advisory firm that takes only clients with at least $250,000 has no record of anyone below it. That is Truncated Regression. Fitting a censored sample as truncated, or a truncated sample as censored, gives wrong estimates, and each analysis's messages point to the other where the data suggest it.
- **The limits.** Each limit is a checkbox with a number: **Lower limit** (on by default, at 0) and **Upper limit** (off), or **Lower truncation limit** and **Upper truncation limit** in Truncated Regression; the number is ignored while its checkbox is off. In Tobit Regression a value at a limit is censored there, as Stata and `AER::tobit()` count it. The limits are checked before anything else:
  - with neither set: "Set a lower limit, an upper limit or both. Without a limit nothing is censored, and the model is linear regression." (Truncated Regression's message is the same in its own terms);
  - in the wrong order: "The lower limit (15) must be below the upper limit (0).";
  - **Tobit, a value beyond a limit** is rejected, because in censored data it cannot occur: "677 values of 'contrib_pct' are below the lower limit 1 (the smallest is 0). In censored data a value beyond a limit is recorded at the limit, so check the limit." Stata's `tobit` counts such values as censored without comment;
  - **truncated regression, a value at or beyond a limit** is rejected, because a truncated sample cannot contain it: "380 observations have values of 'assets_k' at or beyond a truncation limit (380 at or below 300). A truncated sample cannot contain them. If those values were recorded at the limit, the data are censored: use Tobit Regression." Stata's `truncreg` drops such rows with only a note;
  - **Tobit, no value at a limit** is fitted, with a Notice: the coefficients then equal ordinary least squares, the standard errors are smaller than OLS's by $\sqrt{(n-k)/n}$ because $\sigma$ is the maximum likelihood estimate, and "If units beyond the limit are missing from the data, rather than recorded at it, use truncated regression."
- **Standard errors:** model-based (the default; the observed information of the coefficients and $\ln\sigma$ together), robust, or clustered on a cluster variable, with Stata's multipliers $n/(n-1)$ and $G/(G-1)$. **Model-based is the default because robust standard errors do not rescue a wrong Tobit:** the estimates themselves need the normal model with a constant variance, and if it fails they are biased whichever standard errors are chosen. The robust footnote says so. Probability weights require robust or clustered standard errors.
- **Model fit:** $N$, the log likelihood (the log pseudolikelihood with weights), AIC and BIC (counting $\sigma$; hidden with weights), and the model test: the likelihood ratio against the model with the intercept only, $\sigma$ estimated again, under model-based standard errors, and the Wald test otherwise. There is no pseudo $R^2$: with a density in the likelihood it depends on the outcome's units (Stata's `e(r2_p)` is 0.165 for one fit and −0.196 for the same fit with the outcome divided by 100).
- **The summary** (on by default): Tobit's **Censoring Summary** gives the number and percentage of rows at or below the lower limit, between the limits, and at or above the upper limit; Truncated Regression's **Outcome Summary** gives the outcome's $N$, mean, SD, minimum and maximum, weighted too with weights.
- **Coefficients**, with $z$ tests and confidence intervals, are effects on the latent $y^{\ast}$. **Scale** (on by default) gives $\ln\sigma$ and $\sigma$, $\sigma$'s standard error by the delta method and its interval exp() of $\ln\sigma$'s.
- **Marginal effects: one coefficient, several effects.** In the **Marginal Effects** section, a checkbox for each statistic, all off by default, and the choice of averaging over the rows (AME, the default) or evaluating at the means (MEM). Each ticked statistic has its own table, with the effect, its delta-method standard error, $z$, $p$ and the interval; with two or more ticked, a **Comparison of Marginal Effects** table puts the effects side by side. Tobit Regression offers four statistics, Stata's `margins` predictions:
  - the **latent mean** $E(y^{\ast}) = x'\beta$ (`xb`), whose effects are the coefficients;
  - the **observed mean** $E(y)$, with censored values counted at their limits (`ystar(a,b)`);
  - the **mean between the limits** $E(y \mid a < y < b)$, the mean among the uncensored (`e(a,b)`);
  - the **probability between the limits** $\Pr(a < y < b)$, the chance of being uncensored (`pr(a,b)`).

  Truncated Regression offers the latent mean, the **mean in the truncated population** $E(y \mid a < y < b)$, the mean among units like those sampled, and the **probability of being in the sample** $\Pr(a < y^{\ast} < b)$. **Why they differ:** each answers a different question about the same model. The latent mean moves one for one with the coefficient; the others respond less, because only part of the distribution lies between the limits, and each is in its own units (a probability, or the outcome's units). On the bundled 401(k) data, x1's coefficient is 1.80: its average effect is 1.12 percentage points on the observed contribution, 0.54 on the contribution of those who contribute below the cap, and 0.042 on the probability of contributing below the cap. McDonald and Moffitt (1980) split the effect on $E(y)$ into the change in the probability of being uncensored and the change in the mean of the uncensored.

**When the estimates do not exist.** Both analyses check before fitting, and say why when no estimate exists:

- **Tobit.** With every value at a limit there is nothing to estimate from: "Every observation of 'y' is at a censoring limit, so the model cannot be estimated: no value between the limits is observed." A factor level whose rows are all at the same limit has a coefficient of minus or plus infinity: it is omitted with its rows, with a warning naming the level and its rows. A covariate, or a combination of covariates, that takes one value on every uncensored row and moves the censored rows toward their limits only also has an infinite coefficient, and the uncensored values can lie exactly on a plane, which sends $\sigma$ to 0. A small linear program in base R finds each of these cases (the Tobit log likelihood is concave in Olsen's parameters $\beta/\sigma$ and $1/\sigma$), and the model is rejected with a message naming the predictors: for example, "xc predicts censoring of 'contrib_pct' perfectly: every uncensored row has xc = 0, and all 583 rows with xc above 0 are at the lower limit. Its coefficient would be infinite, so the model cannot be estimated. Remove xc from the model." Stata's `tobit`, `survreg` and censReg report such fits as converged with no message (see the known behaviors).
- **Truncated regression and the boundary $\sigma \to \infty$.** A truncated sample can be more spread out than any truncated normal distribution allows; the likelihood then has no maximum, and rises toward its supremum as $\sigma$ grows without bound. The analysis checks this exactly, before fitting: in the natural parameters $\beta/\sigma^2$ and $-1/(2\sigma^2)$ the truncated likelihood is concave, so a maximum exists exactly when, at the best model on the boundary (an exponential regression of the distance to the limit), the likelihood still falls toward $\sigma \to \infty$. With the intercept only and one limit, it reduces to a condition on the coefficient of variation of the distance to the limit: it must be below 1, the coefficient of variation of the exponential distribution at the boundary. del Castillo (1994) gives the conditions for a maximum in terms of the coefficient of variation; the threshold of 1 is from this module's own derivation. The check was verified on 12,000 simulated samples, and its derivation is in [`TOBIT_SPEC.md`](TOBIT_SPEC.md), Section 1. Without a maximum: "The values of 'y' are more spread out than a truncated normal distribution allows, so the likelihood has no maximum (σ grows without bound) and the model cannot be estimated." Near the boundary, three more messages can appear:
  - "The likelihood has a maximum, but it lies close to the boundary σ → ∞ (σ about 44 times the standard deviation of 'y'), and the estimates did not converge to the required precision after 2006 iterations. …": the maximum exists, but Newton's method cannot reach it in double precision;
  - "The maximum exists, but its standard errors cannot be computed: the information matrix is singular at the estimate.": for example when a factor level has a single row in a small truncated sample;
  - with model-based standard errors, the likelihood-ratio test is blank, with a footnote, when the model with the intercept only has no maximum, or lies too close to the boundary to fit, even though the full model has one.
- **Heavy truncation.** When the fitted model puts on average less than 10% of the population within the limits, a warning says so: "The fitted model puts on average only 5.4% of the population within the truncation limits. With so little of the distribution observed, the estimates are imprecise and depend heavily on the normal model." In the validation's Monte Carlo study, with 5% of the population kept, the median estimate of a slope of 0.5 was 0.24.

**New in 1.1.0:**
- **The terms,** as described above.
- **Conditional effects, their differences and predictive margins** by factor level are new here. Each is one table, with a Scale column that names the statistic of each row, for every statistic ticked under Marginal Effects. With no statistic ticked, Predictive Margins is hidden, with the Notice "Predictive margins are computed for the statistics ticked under Marginal Effects. Tick at least one to see them."
- **Turning points** are given on every scale, since each statistic rises or falls steadily with $x'\beta$.

**New in 1.2.0:**
- **Tobit Regression's diagnostics:** the heteroskedasticity test, the normality test with its bootstrap (**Bootstrap replicates**, 499 by default, from 99 to 9,999, and **Seed**, 12345 by default), and the link test, refitted with the limits. Changing the replicates or the seed reruns the normality test only.
- **Truncated Regression** gets the link test only (see the coverage gaps).
- **Plots:** the margins plot and the effect plot, each for the **Statistic** chosen beside it: Latent mean, Observed mean, Mean between the limits or Probability between the limits (truncated regression: its three).
- **Elasticities** for each statistic ticked under Marginal Effects, one table each. ey/ex and ey/dx of the latent mean are blank when any latent prediction is at or below 0.

The R code that reproduces both analyses' tables, with `survival::survreg()` for Tobit and a short Newton loop in base R for truncated regression, is under "Using the syntax in R" ("Tobit and truncated regression in R").

### Interval Regression

**Interval Regression** fits the same latent model as Tobit Regression, $y^{\ast} = x'\beta + e$ with $e$ normal, mean 0 and standard deviation $\sigma$, when each row's $y^{\ast}$ is known only to lie between a lower and an upper bound: the equivalent of Stata's `intreg`. Survey questions often ask for a band rather than a number: "Do you contribute nothing, less than 3% of your salary, 3 to 6%, 6 to 10%, 10 to 15%, or the plan's limit?" Each answer gives two bounds. The bands can include exact values (the lower bound equal to the upper) and **open bands**, with no bound on one side: "nothing" is known only to be at most 0, and "at the limit" at least 15.

- **The outcome, in two variables.** By default the outcome is entered as two variables, **Lower Bound** and **Upper Bound**. A missing bound means no bound on that side, and equal bounds an exact value. A row with both bounds missing carries no information: it is left out, and counted in the Notice on excluded rows. A lower bound above the upper is rejected, for example "In 1246 rows the lower bound 'contrib_hi' is above the upper bound 'contrib_lo' (the first is row 1: contrib_hi = 6, contrib_lo = 3). Check that each variable is in the right box."
- **The outcome as bracket codes.** Survey data often hold the answer as a code, 1 to 6, rather than as two bounds. Set **Outcome entered as** to **Bracket codes with cut points**, put the code in **Bracket Code**, and type the bracket boundaries in **Cut points**, in increasing order and separated by commas: for the bands above, `0, 3, 6, 10, 15`. $m$ cut points make $m - 1$ brackets between them, plus an open bracket below the first when **Lowest bracket has no lower bound** is ticked (off by default) and above the last when **Highest bracket has no upper bound** is ticked (on by default). So the six bands are `0, 3, 6, 10, 15` with both boxes ticked. Each level of the code is one bracket, lowest first, and a **Brackets** table shows each code with its bounds and its count, so the order can be checked.
  - **Integer codes** are taken in increasing order of their values, whatever their labels.
  - **A text variable** is taken in the order of its levels in the variable's setup. A CSV file's text levels are imported in alphabetical order, which is rarely the order of the brackets ("10-15" sorts before "3-6"), so a warning asks to check the order in the Brackets table; reorder the levels in the variable's setup, and the analysis updates.
  - **Codes for "don't know" or "refused"** (often 98, 99 or -1) are not brackets. Set them as missing values in the variable's setup, and those rows are left out. Otherwise the number of levels does not match the brackets, and the analysis stops with a message that lists the levels found: "'band' has 7 levels (1, 2, 3, 4, 5, 6, 99), but the cut points and open ends give 6 brackets. Each level must be one bracket: codes such as 'don't know' or 'refused' should be set as missing values in the data."
- **Standard errors, model fit, coefficients and scale** are as in Tobit Regression: model-based (the default), robust or clustered standard errors with Stata's multipliers, probability weights with robust or clustered standard errors, the likelihood-ratio or Wald test of the slopes, AIC and BIC (hidden with weights), and $\ln\sigma$ and $\sigma$. The coefficients are effects on $y^{\ast}$.
- **The Bound Summary** (on by default) counts the rows of each kind: an exact value, an interval (both bounds), no lower bound, and no upper bound, with zeros shown. On the bundled bands there is no exact value, 1,246 rows (62.3%) have both bounds, 583 (29.2%) have no lower bound and 171 (8.6%) no upper bound.
- **Marginal effects.** The latent mean $E(y^{\ast}) = x'\beta$, whose effects are the coefficients, is always available. The observed mean $E(y)$, the mean between the limits $E(y \mid a < y < b)$ and the probability between the limits $\Pr(a < y < b)$ need limits $a$ and $b$, which interval data do not have: each row's bounds describe what is known about that row, not a limit on $y^{\ast}$. So the Marginal Effects section has its own **Lower limit** and **Upper limit**, each a checkbox with a number, both off by default (`meLowerOn`, `meLower`, `meUpperOn` and `meUpper` in syntax mode); the three statistics' checkboxes are enabled once either is on. With the limits 0 and 15 on the bands, the effects describe the contribution counted at 0 below 0 and at 15 above 15, as in Tobit Regression. A statistic ticked with no limit, or with the lower limit above the upper, is not shown, with a Notice; the other tables are unchanged. Limits that vary by row are not offered: Stata's `margins, atmeans` with the bound variables as limits evaluates every statistic at the first row's limits, silently.

**When the estimates do not exist.** The analysis checks before fitting, and says why when no estimate exists:

- **$\sigma \to 0$.** When one linear function of the predictors lies within every row's bounds, the likelihood keeps rising as $\sigma$ shrinks: "A linear function of the predictors lies within every row's bounds, so the likelihood rises as σ shrinks toward 0 and has no maximum. The bounds are too wide for this sample to estimate the model: more rows, or narrower bounds, are needed." With exact values, it means that they lie exactly on a plane that every other row's bounds contain.
- **Open levels and separation.** A factor level whose rows all have no lower bound (or all no upper bound) has a coefficient of minus (or plus) infinity: it is omitted with its rows, with a warning naming the level and its rows. A covariate, or a combination of covariates, that predicts which rows are open is rejected, with a message naming it, as in Tobit Regression.
- **$\sigma \to \infty$, with one bound per row.** When every row has only a lower or only an upper bound (current status data), the likelihood can rise without limit as $\sigma$ grows, because such bounds say nothing about the spread of $y^{\ast}$ unless they vary enough from row to row. The analysis tests this exactly, with a probit at the boundary (weighted with probability weights): "Every row has only a lower or only an upper bound, and these bounds do not vary enough with y* to estimate its spread: the likelihood has no maximum (σ grows without bound). …" When the maximum exists but lies so close to that boundary that the fit cannot reach it, a message says so.
- Stata's `intreg` reports "converged" with no message on some separated data and stops with r(459) when every row's single bound is the same, and `survreg()` gives no warning on separated data (see the known behaviors). The checks agreed with an independent verdict on the likelihood in 18,000 fits of simulated data ([`TOBIT_SPEC.md`](TOBIT_SPEC.md), Section 1, "Existence of the interval-regression MLE").

**Banding, open bands and OLS on midpoints.** A common shortcut is to replace each band by its midpoint and run OLS. On the bundled data, with 0 for "nothing" and 15 for "at the limit", it gives slopes about 40% smaller than interval regression's:

| Estimate (SE) | x1 | x2 | f1: Middle income | f1: High income | $\sigma$ |
|---|---|---|---|---|---|
| Interval regression on the bands | 1.786 (0.171) | −1.853 (0.130) | 1.630 (0.395) | 2.969 (0.435) | 7.15 |
| OLS on the band midpoints | 1.083 (0.108) | −1.127 (0.080) | 0.971 (0.251) | 1.604 (0.278) | 4.86 (root MSE) |
| OLS on the exact `contrib_pct` | 1.114 (0.107) | −1.138 (0.080) | 0.964 (0.250) | 1.628 (0.277) | |

OLS on the midpoints gives nearly the same slopes as OLS on the exact values, so banding the interior costs little. The difference from interval regression comes from the open bands: counting 'no contribution' as 0 and 'at the limit' as 15 treats 38% of the rows as known values, when they are only known to lie beyond them. (Interval regression on the bands gives nearly what Tobit Regression gives on the exact `contrib_pct`, 1.805 for x1, with standard errors under 1% larger.) Data made only of half-lines, each row known only to lie above or below one value that differs from row to row, is the current status design, in economics single-bounded contingent valuation ('would you pay $X?'); the module fits it, because varying bounds identify σ, and rejects data whose bounds do not.

**New in 1.1.0:** the terms, conditional effects, differences, predictive margins and turning points, as in Tobit Regression. An infinite bound is read by its meaning. −∞ in a lower bound and +∞ in an upper bound are taken as open, the same as a missing bound, with a Notice. +∞ in a lower bound, or −∞ in an upper bound, is rejected: no value can lie above +∞, or below −∞. With $k$ such rows in the lower bound `lo` the message reads "The lower bound 'lo' contains +∞ in k rows, which no value can lie above. Correct those rows, or leave the bound empty for an interval open below."

**New in 1.2.0:** the heteroskedasticity test, the normality test with its bootstrap, and the link test, as in Tobit Regression (Stata's `linktest` refuses after `intreg`; the validation's reference is the refit written out). In bracket mode, a bootstrap draw beyond a closed end bracket is taken as open-ended beyond the last cut point. The margins plot and the effect plot, and the elasticities, are for each statistic as in Tobit Regression; the statistics other than the latent mean need the limits set under Marginal Effects, as before, and a Notice says so.

The R code that reproduces the analysis's tables, with `survival::survreg()` for the fit and the robust variances by hand, is under "Using the syntax in R" ("Interval regression in R").

### Panel Regression

**Panel Regression** fits linear models to panel data: units such as households, firms or states, each observed at several times. It is the equivalent of Stata's `xtreg` (`fe`, `re` with `sa`, `be`), `regress`, and `regress` on first differences.

- **The data are in long format: one row per unit and time,** with the unit in **Unit** (any type) and the time in **Time** (whole numbers, such as years). A unit can have only one row per time; a repeated pair is rejected, naming the first unit and time. Data in wide format, one row per unit with a column for each year, can be converted with jamovi's **jReshape** module, from the jamovi library (**Modules > jamovi library**).
- **The time step is inferred** from the data: the greatest common divisor of the steps within units, so 1 for annual data and 2 for biennial waves. A note under the **Panel Summary** gives it ("Time step: 1, inferred from the time variable."), and the table counts the units, the observations, the minimum, mean and maximum number of observations per unit ($T_i$), the units with a gap and the units observed once.
- **Estimators.** **Fixed effects** (the default) uses deviations from each unit's means; its intercept is the average of the unit intercepts over the rows (Stata's `_cons`), and covariates that do not vary within any unit (in the bundled panels `educ_yrs` and `region`) are omitted, with a warning. **Pooled OLS** ignores the panel structure in the estimates. **Random effects** is GLS with the unit effects uncorrelated with the covariates, with $z$ tests. **Between** is OLS on the unit means. **First differences** uses each row less the row of the same unit one time step earlier; a row after a gap has no previous row.
- **Time effects (two-way)** add a dummy for each time as fixed regressors, shown in a **Time Effects** table relative to the first time; for first differences they enter in levels, relative to the first time with a difference.
- **Model Fit** gives $N$, $R^2$ within, between and overall (one $R^2$ for pooled OLS and first differences), and the $F$ test of the slopes (Wald $\chi^2$ for random effects). **Variance Components** gives $\sigma_u$, $\sigma_e$, $\rho$ and, for random effects, $\theta$ (its minimum, median and maximum over units when the units have different numbers of observations).

**Cluster-robust standard errors are the default.** They are clustered by unit, with Stata's adjustment for each estimator, and they allow any correlation of a unit's errors over time. Model-based standard errors assume independent errors with a constant variance, which panel data rarely have: a household's shocks persist from year to year. In a simulation with errors that persist within units (AR(1) with $\rho = 0.5$, plus a unit effect unrelated to the covariates, and covariates that also persist), the 95% confidence intervals covered the true slopes at these rates, model-based against cluster-robust (500 replications, 100 units over 5 years; [`PANEL_SPEC.md`](PANEL_SPEC.md), Section 6, "P3 result", the paragraph "P3-D1 as settled"):

| Estimator | `income_k` | `debt_ratio` | `educ_yrs` (time-invariant) |
|---|---|---|---|
| Pooled OLS | 0.856 against 0.956 | 0.858 against 0.946 | 0.694 against 0.922 |
| Fixed effects | 0.928 against 0.948 | 0.934 against 0.960 | (omitted) |
| Random effects | 0.930 against 0.946 | 0.944 against 0.956 | 0.936 against 0.924 |

Model-based intervals are too narrow for pooled OLS, which leaves the whole unit effect in its errors, and somewhat too narrow for fixed and random effects, which remove the unit effect but not the persistence. The cluster-robust intervals are close to 95% throughout.

**Random effects uses Swamy and Arora's variance components,** in Baltagi and Chang's form when the units have different numbers of observations: Stata's `xtreg, re sa`. Stata's default `xtreg, re` (without `sa`) uses another formula on unbalanced panels; the two agree on balanced panels. A negative estimate of $\sigma_u^2$ is set to 0, with a Notice: $\theta$ is then 0, and random effects equals pooled OLS.

**The Mundlak correction** (correlated random effects; the **Mundlak correction** checkbox, with random effects) adds the unit means of the time-varying covariates. With them, the slopes of the time-varying covariates equal fixed effects' slopes, while time-invariant covariates keep a coefficient, and the means' coefficients, in a **Unit Means (Mundlak)** table, measure how the unit effect moves with the covariates. Its limit: the correction does not protect a time-invariant covariate. If `educ_yrs` is correlated with the unit effect, its coefficient is biased with or without the correction; in P0's simulation the correction's 95% intervals for such a covariate covered the truth in 33% of replications ([`PANEL_SPEC.md`](PANEL_SPEC.md), Section 1).

**Specification Tests** (on by default) shows the tests that apply:
- **The $F$ test that all unit effects are zero** (fixed effects), only with model-based standard errors and no weights, because it assumes independent errors with a constant variance.
- **Breusch and Pagan's LM test** (random effects) of $\sigma_u^2 = 0$ against $\sigma_u^2 > 0$, from the pooled OLS residuals, with the one-sided p-value, as Stata's `xttest0`.
- **Under model-based standard errors, two rows:** "Mundlak test: unit means jointly zero" (with the correction), and "Hausman test: fixed vs random effects" (the **Hausman test** checkbox, with fixed or random effects). The Hausman row is the classic test over the coefficients the two estimators share, with both variances scaled to the random-effects $\sigma$ (Stata's `hausman fe re, sigmamore`) and the generalized inverse, df its rank. Unlike `hausman`, the module scales the difference of the variances by the fixed-effects variance's diagonal before the inverse, so that the rank, and the test, do not depend on the covariates' units; the statistic is the same whenever the difference has full rank. Without the scaling the classic test can be negative and over-rejects: in P0's simulation it was negative in up to 9.4% of replications, and rejected 8% of the time at the 5% level when random effects was right, against 5.8% with the scaling.
- **Under cluster-robust standard errors, one row,** "Mundlak test (robust Hausman)": the Wald test of the unit means with cluster-robust standard errors. It is both the fully robust Hausman test (Wooldridge's auxiliary regression) and the Mundlak test: the two give the same statistic, so one row serves both checkboxes. Stata's `hausman` refuses clustered fits; `estat mundlak` after a clustered `xtreg, re` gives this statistic.

A small p-value in the Mundlak or Hausman test is evidence that the unit effects are correlated with the covariates, so random effects without the correction is inconsistent; fixed effects and the correction are consistent either way.

**Probability weights** (the **Probability Weights** box) must be the same in every row of a unit, as longitudinal survey weights are; weights that vary within a unit are rejected, with the number of such units and the first. They are accepted by pooled OLS, fixed effects and first differences, with cluster-robust standard errors. Random effects and between estimation have no sound weighted form, so they are rejected with weights, and the Hausman test is not shown. With fixed effects and weights, $R^2$ between, $R^2$ overall, $\sigma_u$ and $\rho$ are left blank, with a footnote: Stata's `xtreg, fe [pw = w]` prints them, but computed without the weights from the weighted coefficients, beside a weighted $R^2$ within and $\sigma_e$.

**New in 1.1.0:**
- **The Model section, the outcome transformation and every margin.** The Model section, and the outcome transformation of Linear Regression (None, Log, IHS), with its Percentage Effects, Elasticities and Units Check. A **Marginal Effects** section with average marginal effects, marginal effects at the means, predictive margins, conditional effects, their differences and turning points. The **Tests** section.
- **Products are built from the raw data, then transformed** by each estimator, as any other column. Fixed effects demeans the product, and first differences differences it, never multiplying demeaned or differenced columns. The Mundlak correction adds the unit means of the product columns. A product of two variables that do not vary within units does not vary either, and fixed effects omits it, with the usual warning.
- **A moderator that does not vary within units, under fixed effects or first differences.** Its own main effect is absorbed, so its average marginal effect, and every conditional effect with it as the focal variable, is left blank, with the warning "educ_yrs does not vary within units, so fixed effects cannot estimate its own effect, and its average and conditional effects are not identified. They are left blank; the effect of income_k at each value of educ_yrs is still estimated." The effect of another variable at its values is identified, and shown.
- **Fixed effects' predictive margins** are levels for the average unit: the intercept is the average of the unit intercepts over the rows, as Stata's `_cons`, and a footnote says so.
- **First differences has no predictive margins.** Its intercept is the average change per time step, so there is no level to predict. With the box ticked, a Notice says "Taking first differences removes the levels: the intercept of the differenced model is the average change per time step, a trend, so there is no predicted level and Predictive Margins are not shown. Average marginal effects, marginal effects at the means, conditional effects and turning points do not depend on the level and are shown." Its margins average over every row that enters a difference: each differenced row and the row before it.
- **Departures from Stata** are listed under "Stata equivalence".

**New in 1.2.0:**
- **Wooldridge's test for serial correlation,** a row of the Specification Tests table (tick **Wooldridge test for serial correlation** with the specification tests on), whatever the estimator. Units without three consecutive times are left out, and a footnote counts them. It is not shown with probability weights.
- **Plots:** the margins plot of the linear prediction (under fixed effects for the average unit, with a footnote; none under first differences, which has no level) and the effect plot. A variable that does not vary within units, under fixed effects or first differences, follows the Conditional Marginal Effects table: as the focal variable or on the margins plot's axis it is drawn blank, and as the moderator it is drawn.
- **Elasticities** of the same prediction. Under first differences only dy/ex is computed: ey/ex and ey/dx need a level.

The R code that reproduces the analysis's tables, with the tests by hand, is under "Using the syntax in R" ("Panel regression in R").

### Example datasets

The module bundles ten simulated datasets, which open from jamovi's Data Library. The first eight each have 2,000 observations in 40 clusters of unequal size, two covariates `x1` and `x2`, a three-level factor `f1` (Low, Middle and High income), a cluster identifier `cluster_id`, and a probability weight `w`; the two panels are described last. Every number in the 1.0.0 validation below can be reproduced from them. Version 1.1.0's references use simulated data of their own, whose models contain interactions and squares (`validation/data/sim_terms_*.csv`).

- **Simulated OLS data:** a continuous outcome `y` with heteroskedastic errors.
- **Simulated binary data:** the outcome as `ybin` (0/1) and as `ybin_f` (No/Yes), with about 30% events.
- **Simulated ordinal data:** a five-category outcome as `y_ord` (1 to 5) and as `y_ord_f` (Strongly disagree to Strongly agree), drawn from an ordered logit model in which proportional odds holds.
- **Simulated multinomial data:** a four-category outcome, a mode of transport, as `mode` (Car, Bus, Train, Walk) and as `mode_code` (1 to 4), drawn from a multinomial logit model.
- **Simulated stock shares:** `stock_share`, the share of a household's financial assets held in stocks, drawn from a fractional logit model: 14.8% of the rows at 0, 5.25% at 1, and the rest in between.
- **Simulated late payments:** `late_payments`, the number of late payments on a household's credit accounts over `months_observed` (6 to 36 months, the exposure), drawn from a Poisson model mixed over a gamma (the negative binomial) with a cluster effect: 45.4% of the rows at 0, a mean of 1.94 and a variance of 13.5. It also holds `late_payments_zi`, for the zero-inflated models, in which some households never pay late, with the probability of an excess zero depending on x2 and income: 55.6% of its rows are at 0.
- **Simulated 401(k) contributions:** `contrib_pct`, an employee's 401(k) contribution in percent of salary, drawn from a Tobit model with a cluster effect and censored at 0 (non-contributors, 29.2% of the rows) and at the plan's limit of 15 (8.6%); and the same contribution in survey bands, `contrib_lo` and `contrib_hi`, for Interval Regression.
- **Simulated advisory clients:** `assets_k`, the investable assets of an advisory firm's clients in thousands of dollars, drawn from a normal regression truncated below at 250, because the firm takes only clients with at least $250,000: from 250.7 to 872.0, with a mean of 406.0.
- **Simulated household panel:** 150 households observed every year from 2019 to 2024 (900 rows, balanced), with `savings_pct`, the share of income saved; `income_k` and `debt_ratio`, which vary over time; `educ_yrs` and `region`, which do not; `employment` (Unemployed, Part-time, Full-time), which changes for some households; and `hh_weight`, a probability weight constant within each household. The unit effect is correlated with income, so fixed and random effects differ.
- **Simulated unbalanced household panel:** 200 households from 2019 to 2024, observed for different numbers of years (829 rows): 136 have a gap in their years and 5 are observed only once. The variables are those of the balanced panel.

## Outcomes with zeros or negative values

Household finance outcomes often have many zeros (debt, contributions, transfers) or negative values (net worth). The log cannot take them, and the common fixes, $\ln(y + 1)$ and the inverse hyperbolic sine, give effects that depend on the units of $y$. Chen and Roth (2024, *Quarterly Journal of Economics* 139(2), 891–936) show that with zeros in the outcome, effects estimated from $\ln(y + 1)$ or the IHS can be made almost any size by changing the units of $y$. Aihounton and Henningsen (2021, *Econometrics Journal* 24(2), 334–351) show how IHS estimates change with the units of measurement, and Mullahy and Norton (2024, *Oxford Bulletin of Economics and Statistics* 86(2), 417–447) set out the pitfalls of such transformed regressions when the outcome has a mass at zero. The module offers the IHS, because students meet it in published work, and checks its units for you. For your own research, start here:

- **An outcome that is zero or positive** (spending, debt, hours, a count): **Poisson Regression with robust standard errors.** Poisson pseudo-maximum likelihood estimates $E(y \mid x) = \exp(x'\beta)$ consistently whenever that mean is right, for any non-negative outcome, whole numbers or not. The coefficients are proportional effects on the mean (an incidence-rate ratio of 1.10 is 10% higher), and the marginal effects are in the units of $y$. Neither depends on the units of $y$. For an outcome that is not a whole number, the module says it fitted the model by pseudo-maximum likelihood and asks for robust standard errors (Notice under "Count Regression" above).
- **An outcome with negative values, such as net worth.** No single model gives a proportional effect, so look at the outcome from several sides:
  - its **percentile rank**, a computed variable in jamovi (jamovi's `RANK()` gives the ranks; divide by the number of rows), modeled with Linear Regression: the effect on a household's position in the distribution, which no rescaling changes;
  - its **components, each modeled with Poisson Regression**: net worth is assets minus debts, both zero or positive, so each has a proportional effect of its own;
  - the **probability of a positive value**, with Binary Regression on a 0/1 variable that is 1 when net worth is above 0;
  - the **IHS, compared across several scales of the outcome**: fit Linear Regression with the IHS outcome on net worth in dollars, in hundreds and in thousands (computed variables), and report the elasticities only if they agree.
- **What the IHS output tells you.** The Units Check table refits the model with $y$ in hundreds. A warning when an elasticity moves by more than 10%, or changes sign, means the estimate says more about the units than about the data. With an outcome whose mean is not above 0, as net worth can be, the elasticities at the mean are not defined: the analysis shows the coefficients only, with the Notice "The elasticities are not computed: the mean of networth is not above 0, and an elasticity at the mean divides by it. The coefficients are shown." Every IHS outcome also carries the Notice "The inverse hyperbolic sine's results depend on the units of networth. For an outcome with zeros, Poisson Regression with robust standard errors gives effects that do not."

## Installation

The module requires **jamovi 2.7.41 or later in the solid series**. It has been tested on jamovi 2.7.41 and on jamovi 28.14 for Windows.

### From the jamovi library

<!-- OWNER DECISION: replace this paragraph once the module is accepted into the jamovi library. -->
The module has not yet been submitted to the jamovi library. Once it is accepted, it will install from within jamovi through **Modules > jamovi library**, and these instructions will be updated.

### Side-loading a .jmo file (Windows)

Until then, the module can be installed from a `.jmo` file, the packaged form of a jamovi module. A `.jmo` file works only on the operating system and the jamovi series it was built for.

1. Obtain `raidermetrics_1.4.1.jmo` from your instructor, or build it from source as described below.
2. Open jamovi 2.7.41 or later.
3. In the **Analyses** tab, click **Modules** (the plus sign at the right of the toolbar) and choose **jamovi library**.
4. Open the **Sideload** tab, click the button to browse for a file, and select the downloaded `.jmo` file.
5. Close the library window. An **Econometrics** menu appears in the Analyses tab, containing the eleven analyses.

To open an example dataset, choose **Open > Data Library** from jamovi's main menu, then the **raidermetrics** folder, then the dataset.

The module can also be built from source. With R 4.5, Rtools and the `jmvtools` package installed, run `jmvtools::install()` in the repository root. jamovi can be open or closed: with it closed, `install()` starts jamovi without a window to install the module, and the module is there at the next start.

## Running an analysis in R

Every analysis also runs in R, from the code jamovi's syntax mode shows.

**1. Install the package.** It needs R 4.1 or later and two packages besides base R: `jmvcore` and `R6`, which bring `rlang`, `jsonlite` and `base64enc` with them.
- **Once this repository is public:** `remotes::install_github("DJLacombeTTU/raidermetrics")`, after `install.packages("remotes")` (more in the next section).
- **Until then, from a copy of the repository's source folder:**

  ```r
  install.packages(c("jmvcore", "R6"))
  install.packages("path/to/raidermetrics", repos = NULL, type = "source")
  ```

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

**Installing the package in R.** Once this repository is public, the package installs from GitHub:

```r
install.packages("remotes")
remotes::install_github("DJLacombeTTU/raidermetrics")
```

While the repository is private, this command fails for anyone without access to it. It also updates the packages the module depends on, `jmvcore` among them, to their current versions (in an interactive session it asks first). The module runs with jamovi's own `jmvcore`, so this does not affect jamovi; to keep an R library's packages as they are, add `upgrade = "never"`.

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
- **The link test** refits the model on its linear predictor and its square. A nonzero coefficient on the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. The analysis refits with its own standard errors and weights. Stata's `linktest` carries the weights but refits with model-based standard errors unless `vce()` is typed on it.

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

**The link test (new in 1.2.0).** The block below, run after the blocks above with the same settings, refits the model on its linear predictor and its square, keeping its thresholds, with the same standard errors and weights. A nonzero coefficient on the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. The generalized ordered model (Vary across thresholds) has no link test, since it has a linear predictor per threshold. Ordered Regression has no other new test: a test of heteroskedastic or non-normal latent errors would need a model this release does not add. The test suite runs this block for both links and every standard-error and weight case ([`tests/testthat/test-ordreg-r-equivalent.R`](tests/testthat/test-ordreg-r-equivalent.R)).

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

**The link test (new in 1.2.0).** The block below, run after the two blocks above with the same settings, refits the model on its linear predictor and its square, with the same standard errors and weights. A nonzero coefficient on the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. Stata's `linktest` refuses to run after `fracreg`, so the analysis's Stata reference is this refit written out, `fracreg logit y _hat _hatsq, vce(...)`. Papke and Wooldridge's RESET-type tests are not offered. The test suite runs this block for both links and every standard-error and weight case ([`tests/testthat/test-fracreg-r-equivalent.R`](tests/testthat/test-fracreg-r-equivalent.R)).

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
- **What it shows.** A nonzero coefficient on the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative.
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

## Stata equivalence

### Linear regression

The model is $y = X\beta + u$, with $n$ observations, $k$ coefficients including the intercept, residuals $\hat u_i$, leverages $h_{ii}$ (the diagonal of $X(X'X)^{-1}X'$) and $G$ clusters. With probability weights $w_i > 0$, $W$ is the diagonal matrix of weights, $\hat\beta = (X'WX)^{-1}X'Wy$, and $s_g = \sum_{i \in g} w_i \hat u_i x_i$.

| Option | Variance estimator | Stata | R reference |
|---|---|---|---|
| Classical | $s^2 (X'X)^{-1}$, with $s^2 = \hat u'\hat u/(n-k)$ | `regress y x` | `vcov(fit)` |
| Robust (HC1) | $\frac{n}{n-k}(X'X)^{-1}\left(\sum_i \hat u_i^2 x_i x_i'\right)(X'X)^{-1}$ | `regress y x, vce(robust)` | `sandwich::vcovHC(fit, type = "HC1")` |
| Robust (HC3) | $(X'X)^{-1}\left(\sum_i \frac{\hat u_i^2}{(1-h_{ii})^2} x_i x_i'\right)(X'X)^{-1}$ | `regress y x, vce(hc3)` | `sandwich::vcovHC(fit, type = "HC3")` |
| Clustered (CR1) | $\frac{G}{G-1}\frac{n-1}{n-k}(X'X)^{-1}\left(\sum_g X_g'\hat u_g \hat u_g' X_g\right)(X'X)^{-1}$ | `regress y x, vce(cluster g)` | `sandwich::vcovCL(fit, cluster = ~g, type = "HC1", cadjust = TRUE)` |
| Robust (HC1), weighted | $\frac{n}{n-k}(X'WX)^{-1}\left(\sum_i w_i^2 \hat u_i^2 x_i x_i'\right)(X'WX)^{-1}$ | `regress y x [pweight=w], vce(robust)` | `sandwich::vcovHC(fitw, type = "HC1")` |
| Clustered (CR1), weighted | $\frac{G}{G-1}\frac{n-1}{n-k}(X'WX)^{-1}\left(\sum_g s_g s_g'\right)(X'WX)^{-1}$ | `regress y x [pweight=w], vce(cluster g)` | `sandwich::vcovCL(fitw, cluster = ~g, type = "HC1", cadjust = TRUE)` |

Here `fit <- lm(y ~ x, data = d)` and `fitw <- lm(y ~ x, data = d, weights = w)`, fitted on the rows with a positive weight. Factors entered as `i.f1` in Stata correspond to the module's Factors box, with the first level as the reference.

Inference follows Stata. The $t$ statistics use $n-k$ degrees of freedom, or $G-1$ when clustered. The model test is the Wald statistic $F = \frac{1}{q}\hat\beta_s'\hat V_s^{-1}\hat\beta_s$ for the $q$ slopes, computed with the selected variance estimator. With robust or clustered standard errors, $F$ is reported as unavailable whenever the variance matrix has rank below $k$, as Stata does; with clustering this happens whenever $q \ge G-1$.

With probability weights, $R^2 = 1 - \sum_i w_i \hat u_i^2 / \sum_i w_i (y_i - \bar y_w)^2$, where $\bar y_w$ is the weighted mean of $y$, and the root MSE is $\sqrt{(n/W_{+})\sum_i w_i \hat u_i^2/(n-k)}$, with $W_{+} = \sum_i w_i$, so the weights are rescaled to sum to $n$. The degrees of freedom count observations, not the sum of weights. Rows with a zero, negative or missing weight are excluded, as Stata excludes them, and the module reports how many. Stata does not allow Classical or HC3 standard errors with probability weights, and neither does the module.

### Binary regression

$H$ is the observed information (minus the Hessian of the log likelihood), $g_i$ the score of row $i$, $n$ the number of rows used and $G$ the number of clusters, with $s_g = \sum_{i \in g} g_i$. With weights the same formulas use the weighted scores and information, and $n$ still counts rows.

| Module output | Variance estimator, or what it is | Stata | R reference |
|---|---|---|---|
| Model-based (OIM) SEs | $H^{-1}$ | `logit y x1 x2 i.f1`, `probit …` | logit: `vcov(fit)`. probit: $H^{-1}$ by hand, since `vcov()` uses the expected information |
| Robust SEs | $\frac{n}{n-1} H^{-1}\left(\sum_i g_i g_i'\right) H^{-1}$ | `…, vce(robust)` | logit: `sandwich::vcovHC(fit, type = "HC0") * n / (n - 1)`. probit: by hand, with $H$ as the bread |
| Clustered SEs | $\frac{G}{G-1} H^{-1}\left(\sum_g s_g s_g'\right) H^{-1}$ | `…, vce(cluster g)` | logit: `sandwich::vcovCL(fit, cluster = ~g)`. probit: by hand, with $H$ as the bread |
| Probability weights | pseudo-maximum likelihood | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | `glm(…, weights = w)` for the estimates, with the sandwich above |
| Odds ratios | $e^{\hat\beta}$, SE $e^{\hat\beta} \text{se}$ | `logit …, or` | `exp(coef(fit))` |
| Average marginal effects | factor levels as discrete changes from the reference | `margins, dydx(*)` | `marginaleffects::avg_slopes(fit)` (logit, model-based) |
| Marginal effects at the means | factor indicators at their sample proportions | `margins, dydx(*) atmeans` | by hand (see the R table below) |
| Predictive margins | by factor level | `margins f1` | `marginaleffects::avg_predictions(fit, variables = "f1")` |
| Classification table, AUC | positive when $\hat p \ge$ cutoff | `estat classification`, `lroc` | no built-in |
| AIC, BIC | $-2\ell + 2k$, $-2\ell + k \ln n$ | `estat ic` | `AIC(fit)`, `BIC(fit)` (unweighted) |

Here `fit <- glm(ybin ~ x1 + x2 + f1, family = binomial, data = d)`, or `binomial("probit")`. Coefficient tests are $z$ tests under every standard-error type, clustered included. The model test is the likelihood-ratio test under model-based standard errors and the Wald test otherwise, as in Stata. Stata labels the fit "Log pseudolikelihood" under any robust or clustered fit; the module does so only when probability weights are set, because without weights it is a true log likelihood.

### Ordered regression

| Module output | Stata (proportional odds) | Stata (generalized model) | Notes |
|---|---|---|---|
| Coefficients and thresholds | `ologit y x1 x2 i.f1` or `oprobit …`; `/cut1` … | `gologit2 y x1 x2 i.f1, npl(x2)` (x2 varies), or with no `npl()` (every predictor varies); `link(probit)` for probit | The module's threshold $\kappa_j$ is `cut`$_j$, and minus gologit2's `_cons`$_j$ |
| Model-based, robust, clustered SEs | the default, `vce(robust)`, `vce(cluster g)` | the same | The multipliers are $n/(n-1)$ (robust) and $G/(G-1)$ (clustered), with the observed information as the bread |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | the same | |
| Odds ratios | `ologit, or`: slopes exponentiated, cuts not | `gologit2, or` exponentiates every coefficient, the constants included | The module never exponentiates thresholds, so it matches gologit2's slopes only |
| Average marginal effects | `margins, dydx(*)` | the same | All outcomes; factor levels as discrete changes |
| Marginal effects at the means | `margins, dydx(*) atmeans` | the same | |
| Predicted probabilities | `margins f1` | the same | |
| Fit statistics, AIC, BIC | `e(ll)`, `e(ll_0)`, `e(chi2)`, `e(r2_p)`; `estat ic` | the same, except with probability weights | With probability weights gologit2 divides its log likelihoods by the mean weight, and so its AIC and BIC; `ologit` and the module do not |
| Brant test | `brant, detail` (SPost13) | | Logit, model-based and unweighted fits only |
| Test of the constraints | | LR: `lrtest po gen, force`, with `po` stored from `ologit`; Wald: `test [#1]x2 = [#2]x2 = [#3]x2 = [#4]x2` | `force` is required, because the two models come from different commands |
| Products and squares that vary across thresholds (1.3.0) | | `gologit2 y x1 x2 c.x1#c.x2 i.f1, npl(c.x1#c.x2)`; a factor product by its levels, `npl(2.f1#c.x2 3.f1#c.x2)` | `npl(i.f1#c.x2)` stops with r(198), and gologit2's `autofit` fails on factor products, so spell such a product out by level |

The validation reference for the generalized model is Stata's `ml` with an analytic evaluator rather than gologit2, whose numerical derivatives leave it about $10^{-7}$ from the maximum; gologit2 agrees with it to that precision and is the command a Stata user would run.

### Multinomial regression

| Module output | Stata (logit) | Stata (probit) | Notes |
|---|---|---|---|
| Coefficients | `mlogit y x1 x2 i.f1, baseoutcome(#)` | `mprobit y x1 x2 i.f1, baseoutcome(#)` | Stata's default base is the most frequent outcome; set `baseoutcome()` to the module's base. The probit uses `mprobit`'s default normalization (each error's variance 1) |
| Model-based, robust, clustered SEs | the default, `vce(robust)`, `vce(cluster g)` | the same | The multipliers are $n/(n-1)$ (robust) and $G/(G-1)$ (clustered), with the observed information as the bread |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | the same | |
| Relative risk ratios | `mlogit, rrr` | | The intercept row is the baseline relative risk, as Stata's note says |
| Marginal effects, predictive margins | `margins, dydx(*)`, `margins, dydx(*) atmeans`, `margins f1` | the same | Every outcome, as Stata's `margins` gives by default |
| Model test | `e(chi2)`: LR under model-based SEs, Wald otherwise | `e(chi2)` is a Wald test even under model-based SEs; the module's LR test is $2(\ell - \ell_0)$, with $\ell_0$ the intercepts-only fit | |
| AIC, BIC | `estat ic` | the same | Not with weights |
| Tests of each predictor | `test x1`, `testparm i.f1`; `lrtest` against the model without the term | the same | SPost13's `mlogtest, wald lr` gives both, but for continuous predictors only |
| Tests for combining outcomes | `test [Bus = Train]`; `lrtest` against the fit with `constraints()` equating the two outcomes' slopes | the same | SPost13's `mlogtest, combine lrcomb` (after `mlogit` only) |

At its defaults (15 integration points), Stata's `mprobit` stops $1.6 \times 10^{-8}$ from the maximum in the coefficients, so the validation reference uses `intpoints(100)`, whose coefficients agree with an independent R computation of the likelihood within $3 \times 10^{-15}$.

### Fractional regression

| Module output | Stata (logit) | Stata (probit) | Notes |
|---|---|---|---|
| Coefficients, robust SEs (the default) | `fracreg logit y x1 x2 i.f1` | `fracreg probit y x1 x2 i.f1` | `vce(robust)` is `fracreg`'s default. Both use the observed information as the bread, with the multiplier $n/(n-1)$ |
| Clustered SEs | `fracreg logit ..., vce(cluster g)` | the same | The multiplier $G/(G-1)$ |
| Model-based SEs | `glm y x1 x2 i.f1, family(binomial) link(logit)` | `..., link(probit)` | `fracreg` refuses `vce(oim)`; `glm`'s default is the inverse observed information |
| Probability weights | `[pweight = w]`, with the default or `vce(cluster g)` | the same | |
| Odds ratios | `fracreg logit ..., or` | | |
| Marginal effects, predictive margins | `margins, dydx(*)`, `margins, dydx(*) atmeans`, `margins f1` | the same | |
| Model test | `e(chi2)` (Wald), or `test x1 x2 2.f1 3.f1` | the same | After `glm`, `test` |
| Log pseudolikelihood | `e(ll)`, `fracreg`'s header line | the same | `glm` prints "Log likelihood", a different number: it adds a constant of the data, $\sum_i \ln\binom{1}{y_i}$ |
| Deviance $R^2$ | `1 - e(deviance)/D0` after `glm`, with `D0` the deviance of `glm y, family(binomial) link()` | the same | Not `fracreg`'s "Pseudo R2" (see the known behaviors) |

### Count regression

| Module output | Stata (Poisson) | Stata (negative binomial) | Notes |
|---|---|---|---|
| Coefficients | `poisson y x1 x2 i.f1, exposure(e)` | `nbreg y x1 x2 i.f1, exposure(e)` | `offset(o)` for an offset. `nbreg`'s default model is NB2, the module's |
| Robust SEs (the Poisson default) | `…, vce(robust)` | the same | The multiplier $n/(n-1)$, with the observed information as the bread, over every parameter ($\ln\alpha$ included) |
| Clustered SEs | `…, vce(cluster g)` | the same | The multiplier $G/(G-1)$ |
| Model-based SEs (the negative binomial default) | `poisson`'s default | `nbreg`'s default | The observed information, for the negative binomial of the coefficients and $\ln\alpha$ together |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | the same | |
| Incidence-rate ratios | `poisson, irr` | `nbreg, irr` | |
| Dispersion | | `/lnalpha` and `alpha` in `nbreg`'s output | $\alpha$'s SE by the delta method |
| Overdispersion test | | "LR test of alpha=0", `chibar2(01)`, in `nbreg`'s output | Only with model-based SEs and no weights, as in `nbreg`. `lrtest` refuses to compare `nbreg` with `poisson` ("test involves different estimators"), and with `force` gives the same statistic with a $p$-value twice as large |
| Goodness of fit | `estat gof` | | Not with weights |
| AIC, BIC | `estat ic` | the same | Not with weights |
| Marginal effects, predictive margins | `margins, dydx(*)`, `margins, dydx(*) atmeans`, `margins f1` | the same | On the expected count with each row's exposure, `margins`' default |
| Observed and predicted frequencies | `margins, predict(pr(k))` for each $k < K$, and `margins, predict(pr(K, .))` | the same | |
| Model test | `e(chi2)`: LR under model-based SEs, Wald otherwise | the same | |
| Score test for zero inflation (1.3.0) | | no official command | The user-written `zinbscore` computes the same test. It fits `nbreg` at Stata's default tolerances, so its statistics agree with the module's to about five significant digits; the validation's reference computes the test in Mata, from fits at tight tolerances |

`nbreg` stops about $10^{-8}$ (relative) short of the maximum even at tight tolerances, so the validation references polish its estimates with Stata's `ml` and an analytic evaluator, which is also the reference for the edge cases where `nbreg` misses the maximum (see the known behaviors).

**Zero-inflated models** (Zero-inflated model checked):

| Module output | Stata (ZIP) | Stata (ZINB) | Notes |
|---|---|---|---|
| Coefficients, both equations | `zip y x1 x2 i.f1, exposure(e) inflate(x2 i.f1)` | `zinb y x1 x2 i.f1, exposure(e) inflate(x2 i.f1)` | `inflate()` is required: `inflate(_cons)` for an inflation equation of the intercept alone. The option `probit` for the probit link |
| Standard errors | `vce(robust)` (the ZIP default), `vce(cluster g)`, or the default OIM (the ZINB default) | the same | Over every parameter of both equations and $\ln\alpha$, with the multipliers of the count analyses |
| Model test, McFadden's $R^2$ | `e(chi2)`, `e(ll_0)` | the same | The count equation's slopes, against the model with the count equation's intercept and the same inflation equation |
| Overdispersion test | | `zinb …, zip` | ZINB against ZIP, $\bar\chi^2_{01}$ |
| Zero Inflation table: the model without inflation | `poisson` on the same rows, `estat ic` | `nbreg` on the same rows | |
| Zero Inflation table: the likelihood-ratio statistic | $2(\ell_{\text{zip}} - \ell_{\text{poisson}})$ | $2(\ell_{\text{zinb}} - \ell_{\text{nbreg}})$ | The $p$-value only with `inflate(_cons)`: half the $\chi^2(1)$ upper tail |
| Average $\pi$; predicted zeros | `margins, predict(pr)`; `margins, predict(pr(0))` | the same | |
| Marginal effects, predictive margins | `margins, dydx(*)`, `margins, dydx(*) atmeans`, `margins f1` | the same | On the expected count, `predict(n)`, `margins`' default; `atmeans` sets both equations' predictors to their means |
| Vuong test | `vuong` refused, r(498); `forcevuong` computes it | the same | Not shown (see "Zero-inflated models" above) |
| Terms in the inflation equation (1.3.0) | `inflate(x2 w c.x2#c.w i.f1)`, `inflate(x2 c.x2#c.x2 i.f1)`, `inflate(x2 i.f1 i.f1#c.x2)` | the same | A log or IHS covariate is a generated variable, the same one in both equations: `generate ihsx2 = asinh(x2)`, then `ihsx2` in the count list and in `inflate()` |
| Marginal effects through both equations (1.3.0) | `margins, dydx(*)` | the same | Correct for factor-variable terms in `inflate()`. With a generated log or IHS variable, `margins` cannot tell that it moves with $x$, so it gives the effect per unit of the generated variable; the module's is per unit of $x$, through both equations, which the validation computes in Mata from the chain rule |

`zip` and `zinb` stop short of the decision rule at their default tolerances, so the references are fitted at tight tolerances and polished by Stata's `ml` with an analytic evaluator of both equations, which is also the reference where `zinb` misses the maximum.

### Tobit and truncated regression

| Module output | Stata (Tobit) | Stata (truncated) | Notes |
|---|---|---|---|
| Coefficients | `tobit y x1 x2 i.f1, ll(0) ul(15)` | `truncreg y x1 x2 i.f1, ll(250)` | `ll()` and `ul()` are the lower and upper limits; the module's checkboxes and numbers |
| Robust SEs | `…, vce(robust)` | the same | The multiplier $n/(n-1)$, with the observed information as the bread, over the coefficients and $\ln\sigma$ |
| Clustered SEs | `…, vce(cluster g)` | the same | The multiplier $G/(G-1)$ |
| Model-based SEs (the default) | the default | the default | The observed information of the coefficients and $\ln\sigma$ together |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | the same | |
| Coefficient tests | $t$ with $N - \text{df}_m$ degrees of freedom (1,996 for 2,000 rows) | $z$ | The module reports $z$, as for every maximum-likelihood model |
| Scale | `/var(e.y)`, $\sigma^2$ | `/sigma` | The module reports $\ln\sigma$ and $\sigma$ |
| Model test | `e(chi2)`: LR under model-based SEs, Wald otherwise | `e(chi2)`: Wald, even with model-based SEs | The module: LR under model-based SEs without weights, against the intercept-only model with $\sigma$ estimated again; Wald otherwise |
| AIC, BIC | `estat ic` | the same | Not with weights; $\sigma$ is counted |
| Marginal effects | `margins, dydx(*) predict(xb)`, `predict(ystar(0,15))`, `predict(e(0,15))`, `predict(pr(0,15))`, each also with `atmeans` | `predict(xb)`, `predict(e(250,.))`, `predict(pr(250,.))` | The module's Jacobians are analytic; `margins` differentiates numerically (see the known behaviors) |
| Pseudo $R^2$ | `e(r2_p)` | | Not shown: it depends on the outcome's units |

`truncreg` stops short of the maximum at tight tolerances (and reports r(430) on some data where the maximum exists), so the validation references polish its estimates with Stata's `ml` and an analytic evaluator of the general censored and truncated likelihood, `limml`, which is also the reference for the edge cases. `tobit` reaches the maximum; `limml` agrees with it within $1.9 \times 10^{-11}$.

### Interval regression

| Module output | Stata | Notes |
|---|---|---|
| Coefficients | `intreg contrib_lo contrib_hi x1 x2 i.f1` | The two bound variables, a missing bound open on that side, as in the module |
| Bracket codes | no option | Build the two bounds from the code first, as the R code above does |
| Robust and clustered SEs | `…, vce(robust)`, `…, vce(cluster g)` | The multipliers $n/(n-1)$ and $G/(G-1)$, with the observed information as the bread |
| Model-based SEs (the default) | the default | The observed information of the coefficients and $\ln\sigma$ together |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | |
| Coefficient tests | $z$ | |
| Scale | `/lnsigma` and `sigma` | The module reports $\ln\sigma$ and $\sigma$ |
| Model test | `e(chi2)`: LR under model-based SEs, Wald under robust SEs and weights | The module: LR under model-based SEs without weights, Wald otherwise |
| AIC, BIC | `estat ic` | Not with weights; $\sigma$ is counted |
| Bound Summary | the header's "Uncensored", "Left-censored", "Right-censored" and "Interval" counts | The module's exact values, no lower bound, no upper bound and intervals |
| Marginal effects | `margins, dydx(*) predict(xb)`, `predict(ystar(0,15))`, `predict(e(0,15))`, `predict(pr(0,15))`, each also with `atmeans` | At the limits set under Marginal Effects, numbers only (see the known behaviors) |

### Panel regression

| Module output | Stata | Notes |
|---|---|---|
| Unit and Time | `xtset household year` | Stata rejects a repeated unit-time pair at `xtset`, as the module does. A time step of 2 needs `xtset household year, delta(2)` for `D.`; the module infers the step |
| Pooled OLS | `regress savings_pct income_k debt_ratio educ_yrs i.employment i.region, vce(cluster household)` | |
| Fixed effects | `xtreg …, fe vce(cluster household)` | The intercept is Stata's `_cons` |
| Random effects | `xtreg …, re sa vce(cluster household)` | `sa` matters on unbalanced panels (see above) |
| Mundlak correction | `xtreg …, cre sa vce(cluster household)` | The model test leaves out the means, as `e(chi2)` of `xtreg, cre` does |
| Between | `xtreg …, be` | Model-based standard errors only |
| First differences | `regress D.savings_pct D.income_k D.debt_ratio D.i.employment, vce(cluster household)` | A row after a gap has no difference, as with `D.` |
| Time effects | `i.year` | In first differences, `i.year` in levels on the differenced rows |
| Model-based SEs | without `vce()` | |
| Probability weights | `[pw = hh_weight]` | Pooled OLS, fixed effects and first differences, with clustered SEs only |
| $F$ test that all unit effects are zero | `e(F_f)` after `xtreg, fe` | Model-based SEs, no weights |
| Breusch–Pagan LM test | `xttest0` after `xtreg, re` | |
| Hausman test (model-based SEs) | `hausman fe re, sigmamore` | Stata's `hausman` refuses clustered fits |
| Mundlak test | `estat mundlak` after `xtreg, cre` | After a clustered fit it is the robust Hausman test |

### Interactions, squares and transformations (every analysis)

<!-- Source: INTERACTIONS_SPEC.md, Sections 2, 3, 4 and 8, and the do-files of pipelines 75 to 85 (validation/75_stata_ols_terms.do, validation/terms_stata_lib.do, validation/84_stata_panel_terms.do, validation/85_stata_transform.do), which compute every reference below with these commands. -->

| Module output | Stata | Notes |
|---|---|---|
| `x1 ✻ x2` in Model Terms | `c.x1##c.x2` (or `x1 x2 c.x1#c.x2`) | The product's coefficient is `c.x1#c.x2` |
| A factor × covariate | `i.f1##c.x2` | One column per level other than the reference, `2.f1#c.x2` … |
| Two factors | `i.f1##i.f2` | `f1: Mid × f2: B` is Stata's `2.f1#2.f2`; the first factor's levels vary slowest, as in Stata |
| A square | `c.x1##c.x1` | |
| Log or IHS covariate | `generate lnx = ln(x)` or `generate ihsx = asinh(x)`, then `lnx` in the model | `margins, dydx(lnx)` is the effect per unit of $\ln x$. The module's is per unit of $x$: $b/x$ averaged over the rows, by `nlcom` or a `margins, expression()` |
| Average marginal effects | `margins, dydx(*)` | One row per variable, every term included |
| Marginal effects at the means | `margins, dydx(*) atmeans` | With a generated log or IHS covariate, `atmeans` puts it at the mean of the logs; the module, at the log of the mean: `margins, dydx(*) at((mean) _all lnx = ln(x̄))` |
| Predictive margins | `margins f1` | |
| Conditional marginal effects | `margins, dydx(x1) at(x2 = (a b c))`; a factor moderator, `margins f2, dydx(x1)` | The default values are the mean and one SD either side, Stata's `summarize x2 [aw = w]` with weights |
| Differences between them | `margins, dydx(x1) at(x2 = (a b c)) contrast(atcontrast(r))`; a factor moderator, `margins r.f2, dydx(x1)` | Each value against the first |
| Turning points | `nlcom -_b[x1] / (2 * _b[c.x1#c.x1])` | In units of $x$ for a log square: `nlcom exp(-_b[lnx] / (2 * _b[c.lnx#c.lnx]))` |
| Tests of each term | `testparm c.x1#c.x2`, `testparm i.f1#c.x2`; the likelihood-ratio form, `lrtest` against the fit without the term | Wald $F$ after `regress` and `xtreg, fe`; $\chi^2$ after maximum likelihood |
| Tests of each variable | `testparm x2 c.x1#c.x2 i.f1#c.x2` (the main effect and every term containing it) | Zero-inflated models: the variable's columns in both equations |
| Percentage Effects (log outcome) | `generate lny = ln(y)`, `regress lny …`; `nlcom 100 * (exp(_b[2.f1]) - 1)` for a factor level | A covariate's row is `100 * _b[x1]` without terms |
| Elasticities, Units Check (IHS outcome) | `generate ihsy = asinh(y)`, `regress ihsy …`; `nlcom` of Bellemare and Wichman's formulas at the means; the units check, the same with `asinh(y / 100)` | |

**Where the module departs from Stata** (CONVENTIONS 2.3; [`INTERACTIONS_SPEC.md`](INTERACTIONS_SPEC.md), Sections 2.3, 4 and 15):

- **The effect of a variable absorbed by fixed effects or first differences.** A variable that does not vary within units has its main effect absorbed. Stata's `margins, dydx(*)` after `xtreg, fe` still reports its average marginal effect, with the absorbed main effect taken as 0, so the number is the interaction's part alone. The module leaves that effect, and the conditional effects with that variable as the focal variable, blank, with a warning.
- **Conditional effects at the values of such a moderator** are identified. Stata's `margins` calls them "not estimable" unless `noestimcheck` is added: `margins, dydx(x1) at(z = (…)) noestimcheck`. The module reports them.
- **First differences' margins** average over every row that enters a difference: each differenced row and the row before it. After `regress D.y D.x1 …`, Stata's `margins` averages over the differenced rows only. The module's validation computes Stata's reference over the same rows as the module. First differences also has no predictive margins (see "Panel Regression").
- **A factor in a product without its own main effect** keeps the module's first-level coding: `x1 x2 i.f1#c.x2` without `c.x2` estimates, in Stata, a slope of x2 for every level of f1, the first included. The module estimates levels 2 to $L$ only, so the first level's slope is 0; Stata's equivalent is `x1 x2 2bn.f1#c.x2 3bn.f1#c.x2`.
- **Marginal effects at the means of a log or IHS covariate** use the log (or IHS) of the mean, as R's `marginaleffects` does, not `atmeans`' mean of the logs; the hand-set `at()` in the table reproduces it.
- **The IHS factor elasticity** is Bellemare and Wichman's equation (10) with the reference level's prediction set to the mean of $y$ (the Elasticities footnote says so). A different base point gives a different percentage.
- **Turning points in ordered and multinomial models** are not shown, though `nlcom` computes $-b_1/(2b_2)$ in any model: there it is not a turning point of any probability.
- **Infinite values** do not arise in Stata, where `ln(0)` is missing. The module treats $\pm\infty$ as missing, which gives Stata's result.

### Diagnostics, plots and elasticities (every analysis; 1.2.0)

<!-- Source: DIAGNOSTICS_SPEC.md, Sections 3 to 6 and 10.1 (V1's answers, Q-L1 to Q-P1), and the do-files of pipelines 87 to 93 (validation/87_stata_ols_diag.do to validation/93_stata_elasticities.do), which compute every reference with these commands. -->

| Module output | Stata | Notes |
|---|---|---|
| Breusch–Pagan | `estat hettest, iid` (fitted values); `estat hettest, rhs iid` (predictors) | Koenker's $nR^2$. Stata refuses it after `vce(robust)` and `vce(cluster)`; its values are the classical fit's |
| White's test | `estat imtest, white` | The same columns dropped and the same df |
| Variance inflation factors | `estat vif` | Each auxiliary regression weighted as the fit |
| RESET | `estat ovtest` | Stata holds the powers as float, so its $F$ agrees with the module's (computed in double) to about $2 \times 10^{-6}$; the references compute it in double in the do-file |
| Skewness and kurtosis; Shapiro–Wilk | `sktest`; `swilk` | `sktest` gives missing values below 8 observations, as the module leaves the row blank |
| Normal Q-Q plot | `qnorm` of the residuals | Positions $i/(n + 1)$, the normal with the residuals' mean and SD |
| Heteroskedasticity test (Tobit, Interval) | `intreg lo hi x1 x2 i.f1, het(x1 x2 i.f1)`, then `lrtest` against `intreg` without `het()`; Wald: `test` on the `lnsigma` equation | Tobit data enter `intreg` as intervals open at the limits. `lrtest` refuses robust, clustered and weighted fits, where the module gives the Wald test |
| Normality test (Tobit, Interval) | `tobcm`, after `version 12: tobit …, ll(0)` only | The same statistic. `tobcm` reports bootstrap critical values, not a p-value; the references compute the statistic and the bootstrap in the do-file |
| Area under the ROC curve, its SE and interval | `roctab ybin phat, detail` | DeLong's SE; the interval clipped to [0, 1] |
| ROC curve | `lroc` | |
| Hosmer–Lemeshow | `estat gof, group(10) table` | The same groups; refused with probability weights |
| Link test | `linktest, vce(robust)` (with the analysis's `vce()`), `linktest, ll(0) ul(15)` (with the limits) | `linktest` alone refits with model-based SEs and without the limits. After `fracreg` and `intreg` it refuses; the references write the refit out |
| Wooldridge's test | `xtserial savings_pct income_k debt_ratio` (user-written) | Factor variables and weights refused; time dummies as variables |
| Margins plot | `margins, at(x1 = (…))`, with `atmeans` for At the means; `marginsplot` | Lines by a factor: `margins f1, at(x1 = (…))`; by a covariate: `at(x1 = (…) x2 = (…))` |
| Effect plot | `margins, dydx(x1) at(x2 = (…))`; a factor moderator, `margins f2, dydx(x1)` | As the Conditional Marginal Effects table |
| Observed and predicted counts | `margins, predict(pr(k))` for each $k < K$, `margins, predict(pr(K, .))` | As the Observed and Predicted Frequencies table |
| Elasticities | `margins, eyex(x1)`, `dyex(x1)`, `eydx(x1)`, with `atmeans` for At the means | Covariates only, as Stata (factors refused) |

**Where the module departs from Stata** (CONVENTIONS 2.3; [`DIAGNOSTICS_SPEC.md`](DIAGNOSTICS_SPEC.md), Sections 3 to 6 and 17.3):
- **Breusch–Pagan and White under robust standard errors** are shown: the tests describe the fit, not the variance estimator, and their values are the classical fit's, which is what Stata computes wherever it computes them. Stata's `estat hettest` refuses after `vce(robust)`. Under clustered standard errors both are blank, as Stata refuses them.
- **ey/ex and ey/dx when a prediction is at or below 0** are blank; Stata's `margins` computes them after `regress` and `tobit` whatever the sign, with very large standard errors near zero.
- **The link test's refit** carries the analysis's standard errors and limits, as `linktest` does only when they are typed on it.
- **The Tobit normality test's p-value** is a parametric bootstrap, where `tobcm` gives critical values, and it covers upper limits and interval data, which `tobcm` does not.
- **Shapiro–Wilk at 3 observations** uses the exact p-value, as R's `shapiro.test()` does; `swilk`'s approximation differs by about $1.2 \times 10^{-5}$ (relative).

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

## Conventions: where raidermetrics follows Stata and where it differs

<!-- Source: CONVENTIONS.md (Sections 2 to 4), INTERACTIONS_SPEC.md (Sections 2.3, 2.8, 3.4, 3.6, 3.7, 3.11, 4, 5.1 and 15), and the R checks of X9 (see "Relation to R defaults", "Interactions, squares and transformations"). -->

The module follows Stata where Stata and common R practice agree, matches Stata where R has no single default, and departs from both where a default would mislead (CONVENTIONS.md, Section 2). Each departure is also in the messages the module gives.

| Convention | raidermetrics | Stata | Common R default |
|---|---|---|---|
| Finite-sample multipliers of robust and clustered SEs | Stata's for each estimator (HC1, CR1; $n/(n-1)$ and $G/(G-1)$ in maximum likelihood) | The same | `sandwich::vcovHC()` defaults to HC3; no type gives $n/(n-1)$ for maximum likelihood |
| Reference level of a factor | The first level present in the rows used | The lowest level (`ib#.` to change it) | The first level, as `lm()` |
| Probability weights | Their own box; AIC, BIC and likelihood-ratio tests hidden; "Log pseudolikelihood" only with weights | `[pweight = w]`; "Log pseudolikelihood" under any robust fit | `weights =` treated as frequency weights by `glm()` and others |
| Marginal effects at the means with terms | Each variable at its mean, every column rebuilt from the means: a product at the product of the means, factor indicators at their shares | `margins, dydx(*) atmeans`: the same | `marginaleffects::datagrid()` puts factors at their most frequent level |
| …of a log or IHS covariate | At the log (or IHS) of its mean | `atmeans` on a generated `lnx` gives the mean of the logs; a hand-set `at()` reproduces the module | `marginaleffects` uses the log of the mean, as the module |
| Moderator values by default | The mean and one SD either side; with weights, the analytic-weight SD | `summarize x [aw = w]`'s SD | `sd()` takes no weights |
| Centering | None: covariates are used as given | None | None |
| A factor in a product without its own main effect | Levels 2 to $L$, the first level's slope 0, with a warning | `i.f#c.x` without `c.x` gives every level a slope | `f:x` without `x` gives every level a slope |
| Differences between conditional effects | Each value against the first | `r.` contrasts, the same | `hypothesis = difference ~ reference` in `marginaleffects`, the same |
| The test of an interaction in a nonlinear model | The difference between conditional effects, on the scale of the prediction | The product's coefficient is the default output; `margins` gives the difference | The product's coefficient is the default output |
| Panel, fixed effects or first differences: the effect of a variable that does not vary within units | Blank, with a warning: its main effect is absorbed | Reported, with the absorbed main effect taken as 0 | |
| Panel: effects at the values of such a moderator | Reported | "Not estimable" without `noestimcheck` | |
| Panel, first differences: the rows margins average over | Every row that enters a difference | The differenced rows | |
| Panel, fixed effects: predictive margins | Levels for the average unit (Stata's `_cons`), with a footnote | The same | |
| Panel, first differences: predictive margins | None: the differenced model has no level | | |
| IHS outcome: a factor level's elasticity | Bellemare and Wichman's equation (10) at the mean of $y$ as the reference level's value | No built-in; `nlcom` by hand | No built-in |
| $\pm\infty$ in a variable | Missing, with a Notice | Cannot occur (`ln(0)` is missing) | `lm()` stops |
| Separation and perfect prediction | Rejected, or the level omitted with its rows, with a message | Some cases reported as converged | Most fits reported as converged |

## How it was validated

<!-- Every count and difference below is computed from the committed comparison outputs in validation/output/ (named in each table's comment), as the X9 work folder's val_table.R reads them: "Values" counts the values judged under the decision rule (rows marked skipped or reported only are left out); "Largest relative difference" is the largest |Stata - R| / |R| among the values judged on the relative scale (|R| >= 1e-6; exact quantities and off-diagonal covariances on the correlation scale left out). Each agrees with the results section of its specification (PILOT_SPEC, LOGIT_SPEC, ORDINAL_SPEC, MULTINOMIAL_SPEC, FRACTIONAL_SPEC, COUNT_SPEC, TOBIT_SPEC, PANEL_SPEC, and INTERACTIONS_SPEC Section 9.5). -->

Every analysis was checked against three independent implementations: Stata 19 SE, an R reference built on standard packages, and the module's own estimator, which is written in base R and shares no code with either. The reference values were computed once from the simulated data, saved at full double precision, and never edited afterwards. Version 1.1.0's terms were checked the same way, on new simulated data whose models contain interactions and squares (`validation/74a_simulate_terms.R`), against new Stata and R references (pipelines 75 to 85). Version 1.2.0's diagnostic tests, plots and elasticities were checked the same way, on the bundled data, 1.1.0's terms data and new simulated data with known departures (`validation/87a_simulate_diag.R`), against new Stata and R references (pipelines 87 to 93; the table under "Diagnostics, plots and elasticities (1.2.0)" below). Version 1.3.0's inflation-equation terms, varying terms and score test were checked the same way, on 1.1.0's terms data, the bundled data and new simulated count data (`validation/97a_simulate_zi_score.R`), against new Stata and R references (pipelines 95 to 97, in the Ordered Regression and Zero-inflated models tables below).

**The decision rule**, fixed before any comparison was run: values agree if their relative difference is at most $10^{-6}$. Only when the reference value is itself below $10^{-6}$ in absolute value may it pass on an absolute difference of $10^{-8}$ ($10^{-10}$ for $p$-values). Since the count analyses (2026-11-04), an off-diagonal element of a covariance matrix is judged on the correlation scale, $|V_{ij} - V^{\text{ref}}_{ij}| / \sqrt{V^{\text{ref}}_{ii}V^{\text{ref}}_{jj}} \le 10^{-6}$, because Stata's `margins` computes some covariances by numerical derivatives, about $10^{-11}$ from the exact value; the earlier analyses had passed the stricter rule. In the tables, "relative" is the rule without that amendment, and "relative, covariances on the correlation scale" with it, with the largest correlation-scale difference in brackets.

**No compared value failed.** In each table, "Values" counts the values judged, and the last column gives the largest relative difference between Stata and the R reference among the values judged on the relative scale. The module itself is then tested against both references under the same rule (the test suite, below). The 1.0.0 edge cases of linear, binary, ordered and multinomial regression were judged case by case in their specifications, and are not counted here. The 1.1.0 rows count every standard-error type, weights, every term kind and the edge cases with a numeric result.

### Linear Regression

<!-- validation/output/03_compare_references.csv, 10_compare_pweight_references.csv, 75c_compare_ols_terms.csv, 85c_compare_transform.csv (family "linear") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0, four SE types (pipeline 01 to 03) | `regress` | `lm()`, `sandwich` | 304 | relative | $2.7 \times 10^{-12}$ |
| 1.0.0, probability weights (08 to 10) | `regress [pweight = w]` | `lm(weights =)`, `sandwich` | 147 | relative | $2.5 \times 10^{-12}$ |
| 1.1.0, terms (75) | `regress`, `margins`, `testparm`, `nlcom` | `lm()`, `sandwich`, the margins by hand (`validation/terms_r_lib.R`) | 33,654 | relative, covariances on the correlation scale ($1.0 \times 10^{-9}$) | $6.7 \times 10^{-9}$ |
| 1.1.0, log and IHS covariates and outcomes (85) | the same, with generated variables | the same, with `log()` and `asinh()` in the formula | 6,434 | the same ($3.6 \times 10^{-10}$) | $1.2 \times 10^{-9}$ |

### Binary Regression

<!-- validation/output/17_compare_binary_references.csv, 76c_compare_binreg_terms.csv, 85c_compare_transform.csv (family "binary") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 15 to 17) | `logit`, `probit`, `margins` | `glm()`, `sandwich`, `marginaleffects`; the probit's observed information by hand | 1,738 | relative | $2.9 \times 10^{-9}$ |
| 1.1.0, terms (76) | the same, `testparm`, `lrtest`, `nlcom` | `glm()`; the margins by hand | 66,556 | relative, covariances on the correlation scale ($6.0 \times 10^{-10}$) | $2.6 \times 10^{-9}$ |
| 1.1.0, log and IHS (85) | the same | the same | 4,010 | the same ($3.0 \times 10^{-10}$) | $2.9 \times 10^{-9}$ |

### Ordered Regression

<!-- validation/output/24_compare_ordinal_references.csv, 77c_compare_ordreg_terms.csv, 85c_compare_transform.csv (family "ordinal"), 96c_compare_ordreg_vary_terms.csv -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 22 to 24) | `ologit`, `oprobit`, `margins`, SPost13's `brant`; `ml` with an analytic evaluator for the generalized model | `ordinal::clm()`, `sandwich`; the Brant test and the margins in base R | 24,598 | relative | $2.2 \times 10^{-7}$ |
| 1.1.0, terms (77) | the same, with the Brant test by Brant's formula and the generalized models' margins in Mata | `clm()`; the generalized model and the margins by hand | 175,596 | relative, covariances on the correlation scale ($1.2 \times 10^{-9}$) | $1.1 \times 10^{-8}$ |
| 1.1.0, log and IHS (85) | the same | the same | 28,398 | the same ($1.8 \times 10^{-9}$) | $9.2 \times 10^{-9}$ |
| 1.3.0, products and squares varying across thresholds (96) | `ml` with the analytic evaluator of the generalized model, the margins in Mata; gologit2 and `margins` reported beside it | the generalized model and the margins by hand | 47,566 | the same ($1.2 \times 10^{-9}$) | $7.1 \times 10^{-9}$ |

### Multinomial Regression

<!-- validation/output/33_compare_multinomial_references.csv, 78c_compare_mnreg_terms.csv, 85c_compare_transform.csv (family "multinomial") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 31 to 33) | `mlogit`, `mprobit` at 100 integration points, `margins` | `nnet::multinom()` polished to the maximum, checked against `VGAM::vglm()`, `sandwich`, `marginaleffects`; the probit's likelihood by `integrate()` | 8,111 | relative | $1.5 \times 10^{-7}$ |
| 1.1.0, terms (78) | the same; the probit's margins in Mata from their analytic derivatives | the likelihoods and margins by hand, with analytic Jacobians for the probit | 237,468 | relative, covariances on the correlation scale ($4.8 \times 10^{-10}$) | $3.8 \times 10^{-9}$ |
| 1.1.0, log and IHS (85) | the same | the same | 11,134 | the same ($1.3 \times 10^{-8}$) | $1.4 \times 10^{-8}$ |

### Fractional Regression

<!-- validation/output/41_compare_fractional_grid.csv, 41_compare_fractional_edge.csv ("edge (judged)"), 79c_compare_fracreg_terms.csv, 85c_compare_transform.csv (family "fractional") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 39 to 41) | `fracreg`, `glm` for the model-based SEs, `margins`; `ml` where `fracreg` stops short | `glm(quasibinomial)` polished to the maximum; the variances by hand | 1,862 | relative | $4.3 \times 10^{-7}$ (an element of a MEM covariance matrix) |
| 1.0.0, edge cases | the same | the same | 1,074 | relative | $1.4 \times 10^{-8}$ |
| 1.1.0, terms (79) | the same, `testparm`, `nlcom` | the margins by hand | 66,556 | relative, covariances on the correlation scale ($1.7 \times 10^{-7}$) | $2.3 \times 10^{-7}$ |
| 1.1.0, log and IHS (85) | the same | the same | 4,014 | the same ($6.6 \times 10^{-9}$) | $1.8 \times 10^{-8}$ |

### Count Regression: Poisson and Negative Binomial

<!-- validation/output/48_compare_count_grid.csv, 48_compare_count_edge.csv ("edge (judged)"), 80c_compare_count_terms.csv, 85c_compare_transform.csv (family "count") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 46 to 48) | `poisson`, `nbreg`, `margins`, polished by `ml` with an analytic evaluator | the likelihoods and variances by hand, checked against `sandwich` | 3,372 | relative, covariances on the correlation scale ($1.3 \times 10^{-8}$) | $7.6 \times 10^{-9}$ |
| 1.0.0, edge cases | the same | the same | 1,213 | the same | $1.7 \times 10^{-7}$ |
| 1.1.0, terms (80), with Poisson on an outcome that is not a whole number | the same, `poisson … vce(robust)` | `glm(poisson)`, NB by hand; `quasipoisson` with sandwich SEs | 71,155 | the same ($3.5 \times 10^{-10}$) | $1.6 \times 10^{-9}$ |
| 1.1.0, log and IHS (85) | the same | the same | 5,191 | the same ($4.1 \times 10^{-10}$) | $2.3 \times 10^{-9}$ |

### Zero-inflated models

<!-- validation/output/53_compare_zi_grid.csv, 53_compare_zi_edge.csv ("edge (judged)"), 81c_compare_zi_terms.csv, 85c_compare_transform.csv (family "zi"), 95c_compare_zi_infl_terms.csv, 97c_compare_zi_score.csv -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 51 to 53) | `zip`, `zinb`, `margins`, polished by `ml` with an analytic evaluator of both equations | the likelihoods and variances by hand | 7,109 | relative, covariances on the correlation scale ($3.1 \times 10^{-8}$) | $1.9 \times 10^{-7}$ |
| 1.0.0, edge cases | the same | the same | 889 | the same | $3.7 \times 10^{-10}$ |
| 1.1.0, terms in the count equation (81) | the same; the margins in Mata from their analytic derivatives | by hand | 79,721 | the same ($4.4 \times 10^{-10}$) | $2.2 \times 10^{-9}$ |
| 1.1.0, log and IHS (85) | the same | the same | 5,689 | the same ($5.1 \times 10^{-8}$) | $6.2 \times 10^{-8}$ |
| 1.3.0, terms in the inflation equation, transformations in both equations (95) | `zip`, `zinb` with terms in `inflate()`, polished by `ml`; the margins in Mata from their analytic derivatives | by hand | 31,145 | the same ($1.5 \times 10^{-8}$) | $8.7 \times 10^{-8}$ |
| 1.3.0, the score test for zero inflation (97) | `nbreg` with both variance forms, polished by `ml`; the test in Mata; the user-written `zinbscore` reported beside it | the fits and the test by hand | 406 | relative | $1.7 \times 10^{-8}$ |

### Tobit and Truncated Regression

<!-- validation/output/60_compare_tobit_grid.csv, 60_compare_tobit_edge.csv ("edge (judged)"), 82c_compare_limreg_terms.csv, 85c_compare_transform.csv (family "limreg") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 58 to 60) | `tobit`, `truncreg`, polished by `ml` with an analytic evaluator; the margins in Mata from the analytic formulas | the likelihood by hand; `survreg`, censReg and truncreg reported beside it | 4,017 | relative, covariances on the correlation scale ($6.1 \times 10^{-12}$) | $8.3 \times 10^{-12}$ |
| 1.0.0, edge cases | the same | the same | 637 | the same | $6.6 \times 10^{-11}$ |
| 1.1.0, terms (82) | the same | by hand (`validation/limreg_r_lib.R`) | 115,298 | the same ($2.5 \times 10^{-9}$) | $3.2 \times 10^{-8}$ |
| 1.1.0, log and IHS (85) | the same | the same | 10,549 | the same ($7.2 \times 10^{-10}$) | $1.6 \times 10^{-8}$ |

### Interval Regression

<!-- validation/output/66_compare_interval_grid.csv, 66_compare_interval_edge.csv ("edge (judged)"), 83c_compare_intreg_terms.csv, 85c_compare_transform.csv (family "interval") -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 64 to 66) | `intreg`, polished by `ml`; the margins in Mata | the likelihood by hand; `survreg` reported beside it | 6,048 | relative, covariances on the correlation scale ($1.3 \times 10^{-12}$) | $3.7 \times 10^{-12}$ |
| 1.0.0, edge cases | the same | the same | 358 | the same | $5.2 \times 10^{-13}$ |
| 1.1.0, terms (83) | the same | by hand | 59,230 | the same ($6.7 \times 10^{-10}$) | $6.3 \times 10^{-9}$ |
| 1.1.0, log and IHS (85) | the same | the same | 4,777 | the same ($5.0 \times 10^{-10}$) | $5.0 \times 10^{-9}$ |

### Panel Regression

<!-- validation/output/72_compare_panel_grid.csv, 72_compare_panel_edge.csv, 84c_compare_panel_terms.csv, 85c_compare_transform.csv (family "panel"), 100b_compare_panel_predict.csv -->

| Comparison | Stata | R reference | Values | Decision rule | Largest relative difference |
|---|---|---|---|---|---|
| 1.0.0 (pipeline 70 to 72) | `xtreg` (`fe`, `re sa`, `cre sa`, `be`), `regress` on `D.` variables, `hausman`, `estat mundlak`, `xttest0` | the estimators and tests by hand; plm and `sandwich` as a third check | 10,236 | relative, covariances on the correlation scale ($1.4 \times 10^{-12}$) | $5.0 \times 10^{-11}$ |
| 1.0.0, edge cases | the same | the same | 907 | the same ($2.2 \times 10^{-13}$) | $5.3 \times 10^{-12}$ |
| 1.1.0, terms (84), every estimator, Mundlak and Hausman | the same, `margins` (with `noestimcheck` at a time-invariant moderator) | `plm` with the interactions in the formula; the margins by hand | 16,160 | the same ($7.7 \times 10^{-10}$) | $2.0 \times 10^{-9}$ |
| 1.1.0, log and IHS (85) | the same | the same | 12,783 | the same ($1.2 \times 10^{-9}$) | $3.2 \times 10^{-8}$ |
| 1.4.0, per-row values (100) | `regress`, `xtreg, fe`, `xtreg, re sa`, `predict` with `xb`, `e` and `u` | none (Stata only) | 13,849 | relative | $1.2 \times 10^{-10}$ |

In all, 1.1.0's references hold 1,014,373 compared values, none failing, 1.3.0's three pipelines hold 79,117, none failing, and 1.4.0's pipeline 100 holds 13,849, none failing.

### Diagnostics, plots and elasticities (1.2.0)

<!-- Counts from the committed comparison outputs validation/output/87c_compare_ols_diag.csv to 93c_compare_elasticities.csv and 88f_compare_cm_boot.csv: "Values" counts every row (each judged under the decision rule, all passing); the last column is the largest diff among the rows judged on the relative scale. DIAGNOSTICS_SPEC.md, Section 11.7, gives the same counts. -->

Each new test, plot and elasticity, under every standard-error type and with weights where it is defined, on the bundled data, the terms data (every term kind) and the new data:

| Pipeline | What it references | Values | Largest relative difference |
|---|---|---|---|
| 87 | Linear Regression's tests and the Q-Q points | 4,792 | $5.2 \times 10^{-11}$ |
| 88 | The Tobit and interval heteroskedasticity test and the conditional-moment statistic | 98 | $5.7 \times 10^{-10}$ |
| 89 | Binary Regression's ROC area, Hosmer–Lemeshow, the ROC points and the link test | 18,348 | $4.6 \times 10^{-12}$ |
| 90 | Wooldridge's test | 56 | $1.2 \times 10^{-13}$ |
| 91 | The link tests of the other analyses | 277 | $3.6 \times 10^{-10}$ |
| 92 | The grids of the margins and effect plots, and the counts plot | 338,597 | $2.7 \times 10^{-9}$ |
| 93 | The elasticities | 12,192 | $1.3 \times 10^{-7}$ |
| **Total** | | **374,360** | |

**The bootstrap (pipelines 88d to 88f).** Stata and R each drew 9,999 bootstrap replicates of the conditional-moment test, on the 401(k) data, the survey bands, and normal and skewed simulated outcomes. Their random numbers differ, so the p-values cannot match exactly; they agreed within the Monte Carlo bound fixed before the run in all 4 cases. The statistic itself agreed within $6.2 \times 10^{-14}$, and the module's p-value equals the R reference's exactly, from the same draws.

### Invariance: a model without terms gives 1.0.0's results

<!-- INTERACTIONS_SPEC.md, Sections 10.5, 10.6 and 10.10 (74b's and 74c's results; the X3 UI runs) -->

| Check | What it compares | Result |
|---|---|---|
| The design matrices (`validation/74b_compare_design.R`) | Every design matrix 1.0.0 built in every test, validation script and expected UI value (17,866 calls), against 1.1.0's with no terms, with `identical()` | 5,291 of 5,291 identical |
| The results (`validation/74c_compare_results.R`) | 1.0.0's and 1.1.0's estimators, run side by side on 115 cases (every analysis, standard-error type and weight), element by element | Of 3,464 elements, 2,546 identical; the other 918, the average marginal effects, the marginal effects at the means and their variances, now computed by a different path, within $6.4 \times 10^{-14}$; none outside |
| The test suite and the UI suite on the 1.1.0 engine with no terms | Every test, and the 264 click-through items of 1.0.0 in both jamovi series | All passed unchanged |

**1.2.0** leaves every existing output unchanged while its new options are off: `tests/testthat/test-invariance-1-2.R` checks that every analysis with every new option at its default gives results `identical()` to the same call without the new arguments, on every bundled dataset, and `tests/testthat/test-legacy-1-1.R` runs each 1.1.0 setting of the syntax round trip with 1.2.0 and with 1.1.0's own package and finds every 1.1.0 table identical.

**1.3.0** leaves every existing output unchanged while its new options are off, apart from four stated exceptions: the correction of a transformed inflation covariate (under "Zero-inflated models"), the row of an inflation-only variable in Tests of Each Variable, the inflation equation's terms in Tests of Model Terms, and the wording of Negative Binomial Regression's Notice on ignored inflation covariates. [`EXTENSIONS_SPEC.md`](EXTENSIONS_SPEC.md), Section 3, lists every output they change, and `tests/testthat/test-legacy-1-2.R` runs each 1.0.0 to 1.2.0 setting of the syntax round trip with 1.3.0 and with 1.2.1's own package and finds every table identical.

**1.4.0** leaves every existing output unchanged while its new options are off, apart from three stated exceptions: the analysis functions' two new arguments for the buttons that open plotted values as data, the row positions the estimators now return beside their results, and the plot of observed and predicted counts, the Normal Q-Q Plot and the ROC Curve, which now redraw when an option they are computed from changes. [`IMPROVEMENTS_SPEC.md`](IMPROVEMENTS_SPEC.md), Section 3, lists every output they change. The 21 validation scripts that call the module's estimators were rerun with 1.4.0 and reproduced 1.3.0's outputs byte for byte, and `tests/testthat/test-legacy-1-3.R` runs each 1.0.0 to 1.3.0 setting of the syntax round trip with 1.4.0 and with 1.3.0's own package and finds every table identical.

### Monte Carlo studies

<!-- The indicator files in validation/output/ (04, 11, 18, 25, 26, 34, 35, 42, 43, 49, 54, 61, 67, 73, 86 and 99: their rows are the indicators) and each specification's Monte Carlo result; pipeline 86's coverage from validation/output/86_coverage_mc_terms_summary.csv; pipeline 99's from 99_coverage_mc_zi_summary.csv and 99_coverage_mc_ord_summary.csv; pipeline 98's sizes from 98_mc_zi_score_guard_guards.csv (EXTENSIONS_SPEC.md, Sections 16.2 to 16.4) -->

Sixteen Monte Carlo studies, each with 500 replications, computed 95% confidence intervals with the module and with the R reference on the same samples, and required the two to agree on every interval. All agreed:

| Analysis | Scripts | Interval indicators | Test statistics |
|---|---|---|---|
| Linear | 04, 11 | 12,000 | |
| Binary | 18 | 40,000 | |
| Ordered (proportional odds; generalized) | 25; 26 | 120,000; 155,000 | |
| Multinomial (logit; probit) | 34; 35 | 77,500; 77,500 | |
| Fractional (logit; probit) | 42; 43 | 22,500; 22,500 | |
| Poisson and negative binomial | 49 | 32,500 | |
| Zero-inflated | 54 | 53,192 | 12,945 |
| Tobit and truncated | 61 | 103,000 | 7,500 |
| Interval | 67 | 84,000 | 3,000 |
| Panel | 73 | 120,000 | 51,000 |
| Conditional effects and their differences, logit and Poisson (1.1.0) | 86 | 50,000 | |
| Terms in the inflation equation, and a product varying across thresholds (1.3.0) | 99 | 94,000 | |

The coverage rates themselves are reported for teaching, not required. For the cluster-level regressor `x2`, linear regression's HC1 intervals covered the true value in 62.8% of replications and CR1 intervals in 91.8%; in binary regression, clustered intervals covered 92% to 96% of the time for every slope and marginal effect, against 53% to 60% for x2 under model-based and robust standard errors; in the multinomial logit, clustered intervals covered 89% to 97% of the time for every coefficient and marginal effect, against as little as 50% under model-based and robust standard errors. For a fractional outcome with rows independent of one another, the model-based Wald test of a predictor with no effect rejected at the 5% level in 0.2% (logit) and 0.0% (probit) of replications, against 5.0% and 5.2% for the robust test, because the variance it assumes is about three times the true one. For overdispersed counts in clusters, Poisson regression's model-based intervals covered the true coefficients in only 43% to 62% of replications, robust intervals in 80% to 95%, and clustered intervals in 89% to 93%. On Poisson data the negative binomial's maximum lay at $\alpha = 0$ in 57.2% of replications, and the likelihood-ratio test of $\alpha = 0$ rejected at the 5% level in 2.8%: in samples of this size the test on the boundary is conservative. The likelihood-ratio test of zero inflation with an intercept-only inflation equation rejected in 3.6% of replications for ZIP on Poisson data and 6.0% for ZINB on negative binomial data, where the maximum lay at $\pi = 0$ in 71.2% and 47.4% of replications. For Tobit data in clusters, clustered intervals covered 90% to 95% of the time, against as little as 44% under model-based and robust standard errors, and a predictor with no effect that varies only between clusters was rejected at the 5% level in 53% to 54% of replications under model-based and robust standard errors, against 10% to 11% clustered. On the same data in survey bands, interval regression's clustered intervals covered 90% to 95% of the time, against 52% to 53% for x2 under model-based and robust standard errors. For panel data whose errors persist within units, model-based intervals covered the true slopes in 69% to 94% of replications and cluster-robust intervals in 92% to 96%; when the unit effect is correlated with a covariate, the intervals for its slope covered the true value in 92% to 97% of replications under fixed effects, the Mundlak correction and first differences, against 14% to 26% under random effects and 3% to 12% under pooled OLS.

**1.1.0's study (pipeline 86)** drew logit and Poisson data with an interaction of $x_1$ with a covariate $z$, and with a three-level factor, in 500 rows (50 clusters of 10), and fitted each with model-based, robust and clustered standard errors, unweighted, and with robust and clustered standard errors under probability weights. The 95% intervals of the conditional effects of $x_1$ at the moderator's three default values, and of their two differences, covered the true values in 90.2% to 96.4% of replications. **The lowest, 90.2%, is below the nominal 95%:** the logit with the factor moderator, under weighted clustered standard errors, for the effect at the second level. In every design the lowest coverage was under clustered standard errors, weighted or not (90.2% to 92.8%), a reminder that cluster-robust intervals run somewhat narrow with 50 clusters. The module and the R reference agreed on all 50,000 indicators.

**1.2.0's study (pipeline 94)** drew data under each new test's null hypothesis and under one alternative (500 replications per design): homoskedastic and heteroskedastic linear models, a linear model with a square omitted, normal and $\chi^2_3$ errors, Tobit data with constant and varying $\sigma$ and with skewed errors, logit data and a misspecified link, Poisson data with a square omitted, and panel errors without and with first-order serial correlation ($\rho = 0.5$). The module and the R reference agreed on all 14,500 indicators. Every test's size lay within the binomial band for 500 replications at 5%, [0.018, 0.082], from 0.044 to 0.066, and the power against the alternatives ranged from 0.146 (Breusch–Pagan on the predictors, against a variance in $x_1$) to 1.000. The interval of the area under the ROC curve covered its population value in 95.0% of replications.

**1.3.0's studies.** Pipeline 99 drew ZIP and ZINB data, 2,000 rows each, with a product, a square or an IHS covariate in the inflation equation, and generalized ordered logit data with a product varying across thresholds, and fitted each with model-based and robust standard errors (500 replications per design). The 95% intervals of the average marginal effects covered their true values in 93.4% to 96.6% of replications in the zero-inflated designs and 94.2% to 96.2% in the ordered one, and those of the conditional effects in 92.8% to 96.0%. The module and the R reference agreed on all 94,000 indicators. Pipeline 98 set the score test's guard: it drew 2,000 samples without zero inflation in each of 23 designs, varying the mean, the dispersion, the number of rows, of candidates and of zeros, with NB1 data and with clustered data. With the guard of 10 zeros, the joint test's size at 5% lay within 3.45% to 6.40% in every design in which at least 1,000 samples had 10 zeros or more. On data drawn as the bundled data are, in clusters with a cluster effect, it was 7.75% (see the clustering point under "Zero-inflated models").

### The test suite and the click-through suite

The test suite (testthat, 1,822 tests with 116,300 expectations) runs the parity checks against every reference above, the edge cases (every analysis on 47 kinds of awkward data, 28 more with terms, 20 more for the diagnostics, plots and elasticities, 20 more for 1.3.0's extensions, and 9 more for 1.4.0's saved values, with 9 cases in which an analysis that stops with an error must save nothing), the jamovi analyses called from R, the syntax-mode round trip, a cross-check of the marginal effects with `marginaleffects` and `sandwich`, and the R code for every analysis printed above. A UI suite drives jamovi itself, in both jamovi 2.7.41 and 28.14, through 497 click-through items with 6,138 checks of the eleven analyses in each series, with expected values computed from the estimators or the references; 1.1.0 added 483 of the checks: 461 in 88 new items, among them a file saved under 1.0.0 reopened in each analysis, and 22 in a new step of each analysis's syntax item; 1.2.0 added 86 items, among them a file saved under 1.1.0 reopened in each analysis, and checks that each plot draws, and redraws when an option that changes it is set; 1.3.0 added 30 items, among them a file saved under 1.2.1 reopened in each of the three analyses it changes; 1.4.0 added 29 items, among them checks of each saved column, row by row, of the data set each new button opens, of a resized plot's panels and legend, and of the three plots that now redraw. For each version, a separate session given only the repository cloned it fresh, reran the test suite and, for each version that added validation scripts, those scripts (1.4.0's scripts, including the invariance check, ran before its release instead), built and tested the module in both jamovi series, and obtained identical results, apart from run times and file timestamps.

The scripts, reference values and outputs are in [`validation/`](validation/). The specifications, decision rules and full results are in [`PILOT_SPEC.md`](PILOT_SPEC.md) (linear regression), [`LOGIT_SPEC.md`](LOGIT_SPEC.md) (binary regression), [`ORDINAL_SPEC.md`](ORDINAL_SPEC.md) (ordered regression), [`MULTINOMIAL_SPEC.md`](MULTINOMIAL_SPEC.md) (multinomial regression), [`FRACTIONAL_SPEC.md`](FRACTIONAL_SPEC.md) (fractional regression), [`COUNT_SPEC.md`](COUNT_SPEC.md) (count regression), [`TOBIT_SPEC.md`](TOBIT_SPEC.md) (Tobit, truncated and interval regression), [`PANEL_SPEC.md`](PANEL_SPEC.md) (panel regression), [`INTERACTIONS_SPEC.md`](INTERACTIONS_SPEC.md) (version 1.1.0's interactions, squares and transformations), [`DIAGNOSTICS_SPEC.md`](DIAGNOSTICS_SPEC.md) (version 1.2.0's diagnostic tests, plots and elasticities) [`EXTENSIONS_SPEC.md`](EXTENSIONS_SPEC.md) (version 1.3.0's inflation-equation terms, varying terms and score test) and [`IMPROVEMENTS_SPEC.md`](IMPROVEMENTS_SPEC.md) (version 1.4.0's saved values, plotted values as data and plot sizing), and the conventions all eleven follow are in [`CONVENTIONS.md`](CONVENTIONS.md).

## Known behaviors and limitations

### Every analysis

- **Factor level order.** jamovi's importers can reorder factor levels: a CSV file's text levels are sorted alphabetically, and a Stata `.dta` file's levels follow the order of the data rather than the value labels. The reference level is the first level present, so it can differ from Stata's base level. The coefficient table's footnote names the reference level; check it, and reorder the levels in jamovi's variable setup if needed.
- **An integer column changed to Nominal.** When a column of whole numbers is set to Nominal (or Ordinal), jamovi may order its levels from highest to lowest. In jamovi 2.7.41 the levels were sorted by value, ascending when the second distinct value from the top of the column is larger than the first, and descending when it is smaller; this was observed in jamovi, not taken from its documentation. In the Factors box the first level is the reference category, so check the order in the variable's setup and change it there if needed. The outcome is not affected: in Binary, Ordered, Multinomial and Fractional Regression an integer outcome is used by its numeric codes (the larger code is the default event, and the categories are ordered by code), whatever order jamovi lists its levels in. The two rules differ: an outcome coded in integers is ordered by its codes, so Multinomial Regression's default base outcome is the lowest code, while a Nominal predictor's reference category follows jamovi's level order.
- **Weights.** jamovi's data-level Weights button applies frequency weights, which these analyses do not use. If it is set, jamovi shows a warning and the module adds a note; the results are unweighted. For probability weights, put the weight variable in the analysis's **Probability Weights** box. Rows with a zero, negative or missing weight are dropped, each with a Notice giving the count; Stata's `logit`, `probit` and `ologit` stop on a negative weight instead. Probability weights with model-based standard errors are rejected, as Stata rejects them.
- **Few clusters.** With fewer than 30 clusters, a warning says that clustered standard errors may understate uncertainty.
- **An exact fit** (linear and panel regression). When the outcome is an exact linear function of the predictors, the residuals are zero up to rounding: the estimates are shown, and the standard errors, tests and confidence intervals are left blank, with a warning. Residual-based standard errors near $10^{-17}$ would otherwise give enormous or random $t$ statistics.
- **Ratios too large to display.** An odds ratio, relative risk ratio or incidence-rate ratio is exp(coefficient), so a covariate measured in very small units (a coefficient of about 710 or more) gives a ratio, SE or confidence limit beyond the largest number a computer can represent. The value is kept as computed, and a warning names the term and suggests rescaling the covariate, for example dividing it by a power of 10. A coefficient of about -745 or less makes the ratio 0 (too close to 0 to represent), with its own warning.
- **"Log likelihood" or "Log pseudolikelihood".** The fit table says "Log pseudolikelihood" only when probability weights are set. Stata says so under any robust or clustered fit, even unweighted, where the value is a true log likelihood.
- **Squared and product terms computed as new variables.** A squared or product term computed in jamovi (for example, `x1sq` = x1²) gives correct coefficients and standard errors. But the module treats it as a variable of its own, so the marginal effects, margins and tests of x1 leave it out: the effect of x1 is $b_1 + 2b_2 x_1$ in a linear model, not $b_1$. Build such terms in the Model section instead (see "Interactions, squares and transformations"), which accounts for them; a log computed with `LN()` has the same problem, and the Transformations list solves it.
- **Interactions written in syntax mode** must use `:` (`x1 + x2 + x1:x2`), because `~ x1*x2` silently loses the interaction (see "Using the syntax in R").
- **A factor in a product without its own main effect** is coded with its first level as the reference, as when the main effect is present: `x2` interacted with `f1`, without `x2` itself, gives slopes for the second and third levels only, and the first level's slope is 0. Stata's `i.f1#c.x2` and R's `f1:x2` without `x2` instead give every level a slope of its own. Such a model draws the warning on a missing main effect; add `x2` unless you mean to fix the first level's slope at 0.

### Binary regression

- **The outcome is never recoded.** It must be numeric 0/1 or a factor with two levels. A numeric outcome with other values (1/2, or 0/1/2) is rejected with a message, where Stata treats every nonzero value as the event. A two-level variable coded 1/2 can be used by setting it to Nominal in jamovi, which makes it a factor whose default event is 2.
- **The event level.** The Event level box keeps a level chosen for an earlier outcome. A level that is not a level of the current outcome falls back to the default event, with a Notice.
- **A factor level that predicts the outcome perfectly** is omitted with its rows, with a warning naming the level and the row count, as Stata does. When this is the reference level, the next level present becomes the reference, where Stata keeps the empty level as the base and drops the last level; only that factor's coefficients differ.
- **Separation by a covariate** is rejected, both complete separation (as Stata does) and quasi-complete separation, where Stata instead drops the covariate and fits only the boundary rows. **Separation by a combination of covariates**, which Stata reports as converged with only a note, is rejected too: the estimates do not exist.

### Ordered regression

- **The order of the outcome's categories.** An Integer outcome is ordered by its numeric codes, whatever order jamovi lists its levels in. jamovi can list an integer variable's levels in the order they were typed: typing 3, 1, 5, 2, 4 lists them 5, 4, 3, 2, 1. When the listed order differs, a Notice says "'y' is ordered by its numeric codes, from lowest to highest: 1, 2, 3, 4, 5. Reordering its levels in the data setup does not change this; recode the values to change the order." A Text outcome is used in its listed order, and a CSV file's text levels are imported alphabetically; when three or more categories are in exact alphabetical (Unicode codepoint) order, a Notice says "The categories of 'y' are in alphabetical order, which is how text values are ordered when data are imported: … If that is not their natural order, reorder the levels in the variable's setup." The Thresholds table's footnote lists the categories from lowest to highest on every fit.
- **The number of categories.** An outcome with two categories is rejected, with a message pointing to Binary Regression. With more than 20 categories the model is fitted with a warning, and with more than 100 it is rejected. A category with no rows among those used is dropped, with a Notice, and the thresholds are relabeled (for example, "2|4").
- **Perfect prediction.** A factor level whose rows all lie in the lowest category, or all in the highest, has an infinite coefficient: it is omitted with its rows, with a warning, where Stata reports a huge coefficient as converged. A covariate that orders every category is rejected. A covariate that separates only one extreme category has a finite estimate under proportional odds and is fitted.
- **Separation in the generalized model.** A predictor in Vary across thresholds that on its own separates the categories at some threshold, or a combination of predictors that does so after fitting, is rejected, with the predictors and thresholds named. Stata's fits of these cases either do not converge or report convergence with a variance matrix that is not of full rank.
- **Negative probabilities.** The generalized model does not constrain the cumulative probabilities to stay ordered, so a row can have a negative predicted probability for a category it is not in. Such fits are reported, with a warning giving the number of rows affected; letting fewer predictors vary can avoid them. gologit2 reports the same rows.
- **The Brant test** is shown for logit fits with model-based standard errors and no weights, because its variance assumes independent, unweighted rows. When a predictor is omitted for collinearity, the test uses the identified slopes; SPost13's `brant` (a user-written Stata command) returns incorrect statistics in this case, so the reference is SPost13's `brant` on the model refit without the omitted term (`validation/21a_stata_brant_omitted.do`).
- **Tests of proportional odds with clustered data.** The Brant test and the likelihood-ratio test of the constraints assume independent observations, and the clustered Wald test of the constraints can reject too often with few clusters. In a Monte Carlo study in which proportional odds is true (design A of `validation/25_coverage_mc_ordinal.R` and `validation/26_mc_ordinal_npo.R`: 40 clusters with within-cluster correlation, 500 replications, x2 in Vary across thresholds), the tests rejected at the 5% level in this share of replications: Brant 0.162 (overall; logit), likelihood ratio 0.214 (logit) and 0.178 (probit), clustered Wald 0.168 (logit) and 0.130 (probit). When x2 truly varies (design B), the clustered Wald test rejected in 0.886 (logit) and 0.998 (probit) of replications. The footnotes of the Brant and constraint tables say what each test assumes.

### Multinomial regression

- **The base outcome.** By default it is the first category present, as in R's `multinom()` (see "The default base outcome" above for the order); Stata's default is the most frequent outcome. The Base outcome box keeps a category chosen for an earlier outcome; one that is not a category of the current outcome, or has no rows among those used, falls back to the default, with a Notice.
- **The number of categories.** An outcome with two categories is rejected, with a message pointing to Binary Regression, where Stata and R fit a binary logit. With more than 10 categories the model is fitted with a warning, and with more than 30 it is rejected. A category with no rows among those used is left out, with a Notice.
- **Perfect prediction.** A factor level whose rows are all one outcome is omitted with its rows, with a warning. A factor level that has rows in two or more outcomes but none in some outcome is rejected, with a message naming the level and the missing outcome and suggesting merging levels or outcomes: no estimate exists, and dropping its rows would discard information. A covariate that splits the outcomes into two groups is rejected, as is a combination of covariates that separates them after fitting. A covariate that separates only two outcomes, or one outcome from the base, has finite estimates and is fitted. Stata reports many of the rejected cases as converged, some with no message.
- **The probit's normalization.** The probit uses `mprobit`'s default, in which each error has variance 1. Stata's `probitparam` option describes the same model with every coefficient divided by $\sqrt2$, but in Stata 19 its standard errors are $2^{-1/4}$ times the default's rather than $2^{-1/2}$, so its $z$ statistics differ from the default's for the same hypothesis; compare the module with `mprobit`'s default.
- **The probit with weights.** Probability weights with model-based standard errors are rejected for both links. Stata's `mlogit` refuses them too, but `mprobit` accepts them and reports model-based standard errors 44% too small.
- **The probit's model test** is the likelihood-ratio test under model-based standard errors, as for the logit; `mprobit` reports a Wald test even then.
- **The probit takes a few seconds:** on the bundled data, about 5 seconds with model-based standard errors and the default tables, and about 9 with every table on.
- **Tests of independence of irrelevant alternatives** (Hausman, Small–Hsiao and suest-based tests) are not offered. Cheng and Long (2007, *Sociological Methods & Research* 35(4), 583–600) conclude that "tests of the IIA assumption that are based on the estimation of a restricted choice set are unsatisfactory for applied work."
- **The tests of each predictor include factors,** which SPost13's `mlogtest, wald lr` leaves out.

### Fractional regression

- **Robust standard errors are the default,** and model-based standard errors assume the 0/1 variance $\mu(1 - \mu)$ (see the analysis's description above). In Stata the model-based fit is `glm, family(binomial) link()`, because `fracreg` refuses `vce(oim)`.
- **"Log pseudolikelihood" in every fit,** the label `fracreg` prints. `glm, family(binomial)` labels a different number "Log likelihood": it adds $\sum_i \ln\binom{1}{y_i}$, a constant of the data, so its value matches neither the module's nor `fracreg`'s.
- **The deviance $R^2$ is not Stata's pseudo $R^2$.** `fracreg`'s "Pseudo R2" is $1 - \ell/\ell_0$, which for an outcome between 0 and 1 cannot reach 1: even a perfect fit leaves $\ell < 0$ (on the data of `validation/36_stata_fractional_behavior.do` its ceiling is 0.379, and the model scores 0.078). The module's deviance $R^2$, $1 - D/D_0 = (\ell - \ell_0)/(\ell_{\text{sat}} - \ell_0)$, runs from 0 to 1 and equals McFadden's for a 0/1 outcome (0.207 on the same data). In R it is `1 - deviance(fit) / fit$null.deviance`; in Stata, see the table under "Stata equivalence".
- **`fracreg`'s silent failures.** Each of these returns code 0, so a script that checks only `_rc` does not see it:
  - **no separation check:** when a covariate or a combination of covariates separates the zeros from the ones, the logit runs all 16,000 iterations (`fracreg`'s own default, minutes for 2,000 rows), ends with "convergence not achieved", and posts estimates with finite standard errors that look like ordinary results;
  - **a factor level all at 0 or all at 1:** "converged", with no message and a coefficient that grows as the tolerance tightens;
  - **wrong estimates on data where the estimates exist:** under the logit, a fit that stalls short of the maximum; under the probit, "converged" after a few iterations with every standard error missing and the coefficients wrong. In each case the module, R and a separate Stata `ml` evaluator agree on the maximum;
  - **what to look for in Stata:** `e(converged)`, `e(ic)` against 16,000, missing standard errors or a "Wald chi2(0) = ." header, and rows whose predicted value is within about $10^{-16}$ of 0 or 1.
- **The range of the outcome** is checked exactly. `fracreg` checks the value rounded to single precision, so it accepts $1 + 10^{-9}$; the module and R's `quasibinomial()` reject it, and the message gives the range found.
- **Separation** is rejected, or a factor level all at 0 or all at 1 is omitted with its rows, with a warning, where `fracreg` and `glm(quasibinomial)` report converged fits. A level with rows at both 0 and 1 but none in between, or one row in between, has finite estimates and is fitted.
- **A 0/1 outcome** is fitted, with a Notice: the estimates then equal those of a binary logit or probit with the same standard errors, and Binary Regression also offers likelihood-ratio tests and a classification table.

### Count regression

- **The default standard errors differ between the two analyses:** robust for Poisson Regression, whose model-based standard errors assume that the variance equals the mean, and model-based for Negative Binomial Regression. Stata's `poisson` and `nbreg` both default to model-based.
- **Existence is checked; Stata does not check it.** On the bundled data's edge cases ([`validation/45_stata_count_edge.do`](validation/45_stata_count_edge.do)), for a factor level whose rows are all 0, `poisson` reports "converged" with no message and a coefficient that grows as the tolerance tightens (17.6, then 36.0), and `nbreg` returns code 0, at tight tolerances after printing "convergence not achieved". For a covariate positive only on rows at 0, `poisson` reports "converged" with a coefficient of 640 (1,557 at tight tolerances), and `nbreg` stops with "convergence not achieved". R's `glm(family = poisson)` reports such a factor level as converged with no warning. Its warning "fitted rates numerically 0 occurred" appears on some fits whose estimates exist and is missing on some whose estimates do not, so it is no evidence either way. The module omits the level with its rows, with a warning, or rejects the covariate.
- **`nbreg` can miss the maximum where the estimates exist.** On the same edge cases it stopped with "convergence not achieved" after 300 iterations at a log likelihood 92.35 below the maximum in one case and 27.19 in another, and with the intercept only it stops so at the maximum. With counts near $10^9$ it reports "converged" with a log likelihood 0.0075 above the maximum, an error of rounding in its formula. The module, R and a separate Stata `ml` evaluator agree on the maximum in each case.
- **$\alpha$ at the boundary.** On an underdispersed outcome, `nbreg` ends with "convergence not achieved" and still prints a likelihood-ratio test of $\alpha = 0$ with a positive statistic ($2.7 \times 10^{-3}$, $p = 0.479$), because rounding leaves its log likelihood above the Poisson one, which is impossible; `glm.nb()` returns $\theta = 33{,}184$ with "iteration limit reached". Negative Binomial Regression reports the Poisson estimates with $\alpha = 0$, the statistic 0 and $p = 1$, with a Notice.
- **The overdispersion test's $p$-value** is half the $\chi^2(1)$ upper tail, as `nbreg`'s "Prob >= chibar2". `lrtest` with `force`, comparing `nbreg` with `poisson`, gives the same statistic with the naive $p$-value, twice as large.
- **Exposure and offset.** Stata's `exposure()` stops on a value at or below 0, and the module rejects it too, giving the number of rows; `offset(ln(e))` with $e = 0$ drops the row silently in Stata. In R, `offset(log(e))` stops on a 0 with "NA/NaN/Inf in 'y'", and drops a row with a negative value after the warning "NaNs produced". After a fit with an exposure, Stata's `predict, xb` includes $\ln e$; the module's marginal effects and predictions are on the expected count at each row's exposure, as `margins` gives by default.
- **"Log likelihood" without weights,** under every standard-error type. Stata prints "Log pseudolikelihood" under robust or clustered standard errors, for the same number.
- **Fit statistics with weights.** Stata's `estat ic` and `estat gof` run after a weighted fit without comment, counting the weights as frequencies (R's `AIC()` on a weighted `glm` gives the same AIC). The module hides AIC, BIC and the goodness-of-fit statistics with weights. After `vce(robust)` both commands report the model-based fit's values, the same numbers the module shows.
- **The outcome.** Negative values, and an outcome that is 0 in every row, are rejected, as Stata rejects them; R's `glm()` reports an all-zero outcome as converged, and `glm.nb()` stops with "missing value where TRUE/FALSE needed". An outcome that is not a whole number is fitted by Poisson Regression, with a Notice (Stata's `poisson` notes "noncount dependent variable encountered", and R warns once for each distinct value), and rejected by Negative Binomial Regression, whose likelihood is for counts, where `nbreg` fits it with only a note.

### Zero-inflated count models

- **Stata's silent fits where the estimates do not exist.** On the bundled data's edge cases ([`validation/50_stata_zi_edge.do`](validation/50_stata_zi_edge.do)), `zip` and `zinb` never say that an estimate does not exist: they either report "converged" with no message, with inflation coefficients near $\pm 40$, standard errors near $10^8$ and "p = 1.000", or stop with "convergence not achieved", r(430). At the default tolerances, as a student runs them, every separation case tried reports "converged" (a covariate positive only off the zeros, in the inflation equation, with a coefficient of 797). `pscl::zeroinfl()` reports `converged = TRUE` in every such case. The module omits an inflation level whose rows are all 0, rejects the other cases with a message naming the terms, and reports the model without zero inflation where the data show none.
- **`zinb` can report a converged fit below a higher point.** With an offset in the inflation equation, `zinb` returned code 0 and "converged" with no message at a log likelihood 0.842 below the maximum, with the High-income inflation coefficient at $-42.7$ (SE $6.4 \times 10^{8}$): a ridge on which $\pi \to 0$ for those rows. In one of the validation's Monte Carlo data sets, `zinb` at tight tolerances reported a converged interior fit, with ordinary-looking coefficients and standard errors, 0.80 (logit) and 0.92 (probit) below the supremum along a direction that sends 30 zeros to $\pi = 1$ and every positive count to $\pi \to 0$. The module searches for such directions after every fit and rejects the fit when it finds one that climbs higher.
- **The Vuong test is refused by Stata.** `zip, vuong` and `zinb, vuong` stop with r(498); `forcevuong` computes the statistic, only with model-based standard errors. See "Zero-inflated models" above for why the module does not show it.
- **ZIP takes overdispersion for zero inflation.** Against the Poisson model, every test finds inflation in overdispersed data that has none: on the bundled `late_payments`, which has no excess zeros beyond the negative binomial model, ZIP against Poisson gives a likelihood-ratio statistic of 678, and ZINB against NB2 gives 2.2. Test zero inflation with Negative Binomial Regression.
- **`pscl::zeroinfl()`'s robust and clustered standard errors for ZINB** leave out $\theta$'s row and column, and are off by up to 56% and 59% (see "Relation to R defaults").
- **No zeros.** `zip` and `zinb` print "note: … never equal to zero; use poisson instead." and fit anyway, reporting "converged" with the inflation constant at $-45.9$; the module rejects such an outcome.
- **ZINB with no overdispersion.** On zero-inflated Poisson data, `zinb` ends with "convergence not achieved" after 300 iterations at a log likelihood $8.5 \times 10^{-5}$ above the ZIP maximum, which is impossible, and prints a likelihood-ratio test against ZIP with a positive statistic. Negative Binomial Regression reports the ZIP estimates with $\alpha = 0$, with a Notice.
- **ZIP is not a quasi-maximum-likelihood estimator.** Unlike Poisson Regression's estimates, ZIP's need the whole model to be right, so an outcome that is not a whole number is rejected, and the robust standard errors protect the inference about the fitted model, not the model itself; their footnote says so.
- **Time.** A zero-inflated fit of the bundled data takes about 1 second, its searches for a higher point included; with every table on, jamovi shows the results after about 5 seconds. A square in the inflation equation makes it about half a minute (see "Zero-inflated models" above).

### Tobit and truncated regression

- **Existence is checked; Stata does not check it.** On the bundled data's edge cases ([`validation/57_stata_tobit_edge.do`](validation/57_stata_tobit_edge.do)), `tobit` reports "converged" with no message for a factor level whose rows are all at 0 or all at 15, and for a covariate positive only on the rows at 0, with a variance matrix of rank 3, 3 and 1; it stops with r(430) for a combination of covariates and for an exact fit; with every row at 0 it stops with "initial values not feasible", and with every row at 0 or 15 with r(430) and coefficients up to $7.4 \times 10^{9}$. `truncreg` stops with r(430) wherever no maximum exists, with "cannot compute an improvement -- discontinuous region encountered" for a lognormal outcome. The module omits a level at a limit with its rows, with a warning, and rejects the other cases with a message (see "When the estimates do not exist" above).
- **`truncreg` can miss the maximum where it exists.** At tight tolerances it ends with r(430) "backed up" in every one-limit case of the validation grid, $2.7 \times 10^{-7}$ to $5.6 \times 10^{-7}$ (relative) from the maximum, and on an exponential-like outcome whose maximum exists it stops with r(430) at the maximum's log likelihood. The module, R and a separate Stata `ml` evaluator agree on the maximum.
- **Values beyond a limit.** `tobit` with `ll(1)` counts the values below 1 as censored, without a message; `truncreg` drops rows at or beyond a truncation limit with a note such as "(380 obs truncated)". The module rejects both, with a message that explains the difference between censored and truncated data.
- **`margins` differentiates numerically.** For the non-linear statistics (`ystar()`, `e()` and `pr()`), the variances of Stata's marginal effects differ from the analytic delta method by up to $4.5 \times 10^{-5}$ unweighted and $8.2 \times 10^{-4}$ with probability weights, and the continuous effects on `pr()` by up to $1.05 \times 10^{-4}$ weighted; the estimates of the discrete changes and the predictions agree. The module's Jacobians are analytic.
- **Limits that vary by row** are not offered: Tobit Regression's limits are numbers. Stata 15 and later accept variables in `tobit`'s `ll()` and `ul()`, but `margins, atmeans` then evaluates the statistics at the first row's limits, silently, and its results change with the order of the rows. Interval Regression takes each row's bounds in two variables, and its marginal effects, too, use limits that are numbers.
- **$t$ or $z$.** `tobit` reports $t$ statistics with $N - \text{df}_m$ degrees of freedom; `truncreg` and the module report $z$. `tobit` reports $\sigma^2$ as `var(e.y)`, `truncreg` $\sigma$; the module reports $\ln\sigma$ and $\sigma$, and no pseudo $R^2$.
- **Specification tests are not offered.** In a Monte Carlo study (500 replications per design; [`TOBIT_SPEC.md`](TOBIT_SPEC.md), Section 9), the conditional-moment test of normality over-rejected under a correct Tobit (13.4% at $n$ = 500 and 9.2% at $n$ = 2,000, at a nominal 5%), and a likelihood-ratio test of Tobit against Cragg's (1971, *Econometrica* 39(5), 829–844) two-part model (probit for whether $y$ is above the limit, truncated regression above it), which had the right size, rejected in every replication with skewed errors, where neither model holds: a rejection says that Tobit fails, not that the two-part model is right.
- **A constant outcome** is rejected in truncated regression, which has no truncated-normal fit for it.
- **Heavy truncation costs precision.** With 5% of the population kept (about 20 of 500 rows), 8 of 496 samples (1.6%) had no maximum by the exact check, and a slope of 0.5 had a median estimate of 0.24 and an SD of 0.92. The warning at under 10% within the limits is about this.

### Interval regression

- **Existence is checked; Stata does not check it.** On the validation's edge cases ([`validation/63_stata_interval_edge.do`](validation/63_stata_interval_edge.do)), `intreg` reports "converged", with return code 0 and no message, for a factor level whose rows all have no lower bound (coefficients up to 8.05) and for a covariate that predicts the open rows (96.3, with a variance matrix of rank 1). It stops with r(430) where one plane lies within every row's bounds, and with r(459) "lo and hi collinear with independent variables" when every row's single bound is the same. The module omits an open level with its rows, with a warning, and rejects the other cases with a message (see "When the estimates do not exist" above).
- **Rows with both bounds missing** are dropped by `intreg` without a message (N 195 of 200 rows with 5 such rows); the module drops them too, and counts them in the Notice on excluded rows.
- **A lower bound above the upper:** `intreg` stops with "observations with lo > hi not allowed", r(498); the module gives the number of such rows and the first, and asks to check that each variable is in the right box.
- **Few clusters.** With 3 clusters and 6 parameters, `intreg, vce(cluster g)` posts a variance matrix of rank 2, with the slopes' standard errors missing and an intercept SE of 2.64 where the sandwich gives 0.78. The module shows the sandwich's standard errors with the warning on few clusters, and leaves the Wald test blank, with a footnote giving the rank.
- **`margins, atmeans` with variable limits.** With the bound variables as limits, `margins, dydx(*) predict(e(contrib_lo, contrib_hi)) atmeans` (and the same with `ystar()` and `pr()`) evaluates the statistics at the first row's limits, 3 and 6, silently; the effects averaged over each row's own limits differ from them by 14%, 593% and 1,266%. The module takes the limits as numbers set under Marginal Effects.
- **`survreg()`'s robust and clustered variances** are wrong for rows with both bounds (see "Relation to R defaults"), so the R code above computes them by hand.
- **$z$ statistics,** as `intreg` reports.
- **Every row open on the same side** (no row with a lower bound, or none with an upper bound) is rejected: the likelihood has no maximum, since the intercept would go to minus or plus infinity.

### Panel regression

- **The time step is inferred,** as the greatest common divisor of the steps within units. With biennial waves (2019, 2021, …) first differences pair each wave with the one before, where Stata's `D.` needs `xtset …, delta(2)` and finds no pairs without it.
- **The Hausman test's fits are auxiliary.** When random effects cannot be estimated (for example with as many units as terms), the Hausman row is blank with the reason, and fixed effects is still reported. With few clusters, a Wald test whose cluster-robust variance is not of full rank is blank, with a footnote giving the rank, as in the other analyses.
- **Repeated unit-time pairs are rejected,** as Stata's `xtset` rejects them; plm only warns.
- **An outcome with no variation** is rejected by every estimator, and an outcome that varies between units but not within any of them is rejected by fixed effects, first differences and random effects (pooled OLS and between estimation use the differences between units). Without these checks the residuals are zero up to rounding, and slopes that are zero up to rounding were reported with large $t$ statistics.
- **First differences skip gaps:** a row whose previous time is missing has no difference, with a Notice counting such rows; plm's `model = "fd"` differences across the gap.
- **Units observed once** count among the units, and contribute nothing to fixed effects (a Notice counts them) or to first differences.
- **Weights:** what Stata prints and the module leaves blank after `xtreg, fe [pw]`, $R^2$ between and overall, $\sigma_u$ and $\rho$, is computed by Stata without the weights.
- **Random effects without `sa`:** Stata's default `xtreg, re` differs from the module on unbalanced panels (see above); plm's default differs from both.
- **A negative $\hat\sigma_u^2$** is set to 0, as Stata does: $\theta$ is 0, random effects equals pooled OLS, and the LM test is reported as 0 with $p = 1$.
- **$t$ statistics** for pooled OLS, fixed effects, between and first differences, with $G - 1$ degrees of freedom under cluster-robust SEs; **$z$ statistics** for random effects, as Stata reports.

### Out of scope

Survey design (strata and primary sampling units), frequency and analytic weights, other links (complementary log-log, cauchit), interactions of three or more variables, tests of the independence of irrelevant alternatives in Multinomial Regression (see the coverage gaps), predictions of a log outcome in its own units (smearing), instrumental variables, nonlinear and dynamic panel models, bootstrap standard errors, penalized estimation for separated data, and multiway clustering are not supported. Neither are limits that vary by row, in Tobit Regression or in Interval Regression's marginal effects, truncation in Interval Regression, sample-selection models (Heckman), Tobit models with heteroskedastic or non-normal errors, the negative binomial model with constant dispersion (NB1, `nbreg, dispersion(constant)`), an offset in the inflation equation of a zero-inflated model, hurdle models, the multinomial probit with correlated errors, models with alternative-specific variables (conditional, mixed and nested logit), the heteroskedastic fractional probit, two-part and beta regression models, and Papke and Wooldridge's functional-form tests. They are candidates for later analyses.

## How it was developed

The module was written by Donald Lacombe with the assistance of Claude, an AI model developed by Anthropic. The author directed the design and approved every substantive decision, and every reported result was verified against Stata and against an independent R implementation, as described above. The development process, including the rules the work followed and the record of each decision, is documented in [`CLAUDE.md`](CLAUDE.md), [`CONVENTIONS.md`](CONVENTIONS.md) and the eleven specifications.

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
- **[`CLAUDE.md`](CLAUDE.md)** holds the instructions the AI assistant worked under (see [How it was developed](#how-it-was-developed)). It is kept as the record of the rules the work followed. It is not a setup guide: its commands and absolute paths are those of the author's Windows machine.

## License

Copyright (C) 2026 Donald Lacombe.

raidermetrics is free software: you can redistribute it and modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 2 of the License or (at your option) any later version (GPL (>= 2)). It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See [`LICENSE`](LICENSE) for the full text.

## Contact

Donald Lacombe, Texas Tech University, [donald.lacombe@ttu.edu](mailto:donald.lacombe@ttu.edu). To report a problem or ask a question, open an issue in the repository's [issue tracker](https://github.com/DJLacombeTTU/raidermetrics/issues).
