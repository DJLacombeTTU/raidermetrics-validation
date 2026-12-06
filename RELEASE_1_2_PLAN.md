# raidermetrics 1.2.0 Plan: Diagnostics and Plots

Nov 21, 2026 · @Donald

Version 1.2.0 adds diagnostic tests, plots and general elasticities to all eleven analyses, built on 1.1.0's term engine, with every existing output unchanged. It revises the 14 November draft, which was written for a 1.1.0 that the interaction release displaced.

## Purpose and scope

Version 1.2.0 gives students the diagnostics they already run in other programs, plots that make 1.1.0's interactions readable, and elasticities for any variable. Every item is validated against Stata and an independent R computation, as in 1.0.0 and 1.1.0, and released under one gate.

**In scope:**

- **Linear Regression:** tests for heteroskedasticity, multicollinearity, functional form and normality of the residuals, and a normal Q-Q plot beside the existing residuals-versus-fitted plot.
- **The other models:** conditional-moment tests for the Tobit family; a classification table, ROC area and Hosmer–Lemeshow test for binary models; Wooldridge's serial-correlation test for panels; and a link test for the single-equation nonlinear models. Poisson's goodness-of-fit table already exists (since 0.7.0), so V0 only confirms it.
- **Plots, in all eleven analyses:**
  - a margins plot of a prediction across one covariate, optionally with a line per factor level or per moderator value;
  - an effect plot of a conditional marginal effect across a moderator, the standard picture of an interaction;
  - an observed-against-predicted counts plot for the count models;
  - the ROC curve for binary models;
  - a table of plotted values behind every plot.
- **General elasticities:** the average elasticity (`eyex`) and the two semi-elasticities (`dyex`, `eydx`) of any covariate, on each prediction scale the analysis offers.
- **The items 1.1.0 handed on:** the VIF footnote for terms, the counts plot suppressed for non-count Poisson outcomes, and the three gate items (G4).

**Out of scope** (the owner's decisions of 14 November, unchanged): influence diagnostics for OLS (leverage, studentized residuals, Cook's distance), IIA tests for the multinomial logit, and Pesaran's cross-sectional dependence test. Also out: the zero-inflation score test (1.3.0, S0's decisions), Johnson–Neyman regions, and any new estimator apart from one auxiliary fit inside the Tobit heteroskedasticity test. No dependencies are added.

Claude Code turns this plan into a repository specification in V0. The decisions table at the end lists what the owner settles first.

## What changed since the 14 November draft

The draft was written before 1.1.0 existed. Ten changes follow from the term engine, from what the released module already holds, and from 1.1.0's lessons.

| Item | Draft (14 Nov) | This plan | Why |
| --- | --- | --- | --- |
| Version | 1.1.0 | 1.2.0 | The interaction release took 1.1.0 |
| Margins plot in Linear and Panel Regression | Left out: a straight line | Included | With polynomial, log, IHS and interaction terms the line bends, and Linear Regression is where students first meet interactions |
| Lines on the margins plot | One factor | One factor, or a covariate moderator at 1.1.0's default values (mean and one SD either side) | Matches 1.1.0's conditional-effects table (decision 8), so plot and table agree |
| Effect plot | Not planned | A conditional marginal effect across a moderator, with its band | It is the picture of an interaction in a nonlinear model (Mize 2019); 1.1.0 has the table only |
| Elasticities | Not planned | `eyex`, `dyex`, `eydx` in every analysis | 1.1.0's plan put them in 1.2.0 |
| Residuals-versus-fitted plot | New companion plot | Already in Linear Regression (`residPlot`, 1.0.0); only the Q-Q plot is new | Found in the released code |
| Poisson goodness of fit | New test | Already shown (deviance and Pearson, on by default, since 0.7.0); V0 confirms it matches `estat gof` | Found in the released code |
| VIF | No terms | Footnote that x, x² and x·z are inflated by construction | 1.1.0's plan, Section 11 |
| Pipelines | From 74 | From 87 | 1.1.0 used 74 to 86 |
| Invariance | A combined tolerance for stated causes | Every existing output byte-identical; the R3 class is not expected | 1.2.0 adds outputs and changes no existing computation |

## Principles

Every item follows the rules that made 1.0.0 and 1.1.0 trustworthy. None is relaxed for diagnostics or plots.

- **The invariance rule for 1.2.0.** With every new option off, each analysis gives byte-identical output to 1.1.0: every test, pipeline, syntax round trip and UI check. 1.2.0 adds computations and changes none, so no tolerance class is expected. The grid engine for plots calls 1.1.0's prediction and Jacobian code; it does not modify it. A difference in an existing output stops the work.
- **Validation:** Stata and an independent R computation, under the decision rule (1e-6 relative, 1e-8 absolute, 1e-10 for p-values). New references are committed immutable under SHA256SUMS before the module code that uses them.
- **Stata's conventions,** stated in the README's "Relation to R defaults" wherever R's defaults differ.
- **No dependencies:** base R, stats, graphics, grDevices, jmvcore and R6. Plots use base R graphics.
- **Failure stays local:** an auxiliary fit (a link-test refit, the heteroskedastic Tobit fit, a bootstrap replicate) that fails blanks only its own row or table, with a footnote, never the analysis.
- **No spurious results:** a statistic built on residuals near zero (the exact-fit case) is blank, not reported.
- **Neutral messages:** notes say what a statistic is and its limits, never a verdict such as "heteroskedasticity is present". Module messages never name other software.
- **The terms rule:** every new item reads the term record. A plot's axis and an elasticity are in units of the original variable, and every column containing it is recomputed, as 1.1.0's margins do.
- **Every new option** gets an R-equivalent block in the README, edge-matrix rows, UI items in both jamovi series, and a syntax round-trip case.
- **Process rules from 1.1.0:** one agent per clone (rule 11), one full suite per phase (rule 12), the three-disputable-choices stop, and times read from the system clock, never estimated.

## Linear Regression diagnostics

Linear Regression gains a Diagnostics section with five tests in four groups. Each is computed from the OLS fit and matches a Stata command.

| Test | What it reports | Stata reference | Independent R reference |
| --- | --- | --- | --- |
| Breusch–Pagan, Koenker's LM form | n·R² of squared residuals on the fitted values (default) or on all regressors (option); χ², df, p | `estat hettest, iid`; `estat hettest, rhs iid` | `lmtest::bptest(studentize = TRUE)`, plus by hand |
| White's test | n·R² on regressors, squares and cross-products; χ², df, p | `estat imtest, white` | By hand |
| Variance inflation factors | VIF and 1/VIF per column, factor levels as their indicator columns, and the mean VIF | `estat vif` | By hand, from the auxiliary R²s |
| Ramsey RESET | F test that the 2nd to 4th powers of the fitted values add nothing; F, df, p | `estat ovtest` | `lmtest::resettest(power = 2:4, type = "fitted")` |
| Normality of the residuals | Skewness and kurtosis test (joint χ² with Royston's adjustment) and Shapiro–Wilk W, z, p | `sktest`, `swilk` on the residuals | By hand; `shapiro.test` |

**Rules V1 settles by running Stata, not by assumption:**

- **Weights:** which tests Stata defines under probability weights. Each test is shown, shown blank with a footnote, or disabled, as Stata behaves.
- **SE type:** the tests describe the OLS fit, not the variance estimator, so they should not change with robust or clustered SEs. V1 confirms this for each, RESET's F in particular.
- **Sample size:** Shapiro–Wilk's valid range of n (believed to be 4 to 2,000). Outside it, that row is blank with a footnote and the skewness and kurtosis test still reports.
- **Terms in White's test:** with x and x² in the model, the auxiliary regression's square of x² and its cross-products duplicate or nest columns, and squares of indicator columns duplicate them. V1 confirms that Stata drops them and that df matches.
- **Terms in the VIF table:** Stata reports the VIF of every column, so x, x² and x·z are large by construction. The table follows Stata, with a footnote that this inflation reflects the terms, not a data problem, and that centering a covariate lowers it without changing the fit.
- **A transformed outcome:** with a log or IHS outcome, every test uses the residuals of the transformed regression, which is the model fitted, and the table says so.

**Notes shown with the tests (neutral wording):**

- Heteroskedasticity: robust and clustered standard errors are valid whether or not this test rejects.
- VIF: describes how much collinearity inflates each variance; no cutoff is a test.
- RESET: a general check of functional form, not a test of any one alternative.
- Normality: in large samples, inference on the coefficients does not rely on normal errors.

## Tests for the other models

Four additions and one confirmation, ordered by how much they can change a conclusion. The Tobit-family tests come first because Tobit, unlike OLS, is inconsistent when its error assumptions fail.

### 1. Tobit, truncated and interval regression: normality and heteroskedasticity

- **Heteroskedasticity:** a likelihood-ratio test of the homoskedastic model against multiplicative heteroskedasticity, σᵢ = σ·exp(zᵢ′γ), with z the model's columns, products and transformed columns included. Wald under robust or clustered SEs and with weights. Reference: Stata's `intreg` with `het()`, given the same factor-variable list. This needs one auxiliary heteroskedastic fit inside the module, not offered as an estimator (decision 4).
- **Normality:** a conditional-moment test of the third and fourth moment conditions (Pagan and Vella 1989). The asymptotic version rejects far too often in samples of ordinary size (Skeels and Vella 1999), so p-values come from a parametric bootstrap, as in Drukker (2002): B = 499 by default, a fixed seed, both settable. Reference: `tobcm`, user-written, pinned by SHA-256 like gologit2.
- **Coverage:** Tobit gets both tests. Interval regression gets both if V1 confirms `intreg, het()` and a CM reference for interval data. Truncated regression gets them only with a verified reference, otherwise the specification records why not (decision 5).
- **The bootstrap and the owner's 10 November decision:** that decision excluded bootstrap standard errors. This bootstrap gives a test's p-value, the only valid one in ordinary samples, and the owner kept it on 21 November (decision 6).

### 2. Binary regression: classification, ROC area, Hosmer–Lemeshow

- **Classification table** at a cutoff of 0.5 (settable): counts, sensitivity, specificity, positive and negative predictive values, percent correctly classified. Reference: `estat classification`.
- **Area under the ROC curve** with its SE and confidence interval. Reference: `lroc` and `roctab`; R by hand (the Mann–Whitney form, DeLong's variance).
- **Hosmer–Lemeshow test** with 10 groups (settable) and the group table, matching Stata's handling of tied predictions. Reference: `estat gof, group(10) table`. Its note says the result depends on the number of groups and the test has low power.
- Logit and probit only; not fractional regression, whose outcome is not binary.

### 3. Panel regression: Wooldridge's test for serial correlation

- First-difference the model, regress the residual on its lag, and test that the coefficient is −0.5 with a cluster-robust F(1, N−1) (Wooldridge 2010, Section 10.6.3). Reference: `xtserial` (Drukker 2003, user-written, pinned); R: `plm::pwfdtest`.
- Shown in the Specification Tests table whatever the estimator, since it tests the idiosyncratic errors. Product columns are differenced as 1.1.0 differences them (the difference of the product). Units with fewer than three consecutive periods drop out; too few remaining units leave it blank with a footnote. Disabled with weights if V1 confirms `xtserial` has none.
- Its note says the default cluster-robust SEs are valid under serial correlation.

### 4. Poisson regression: goodness of fit (already present)

- Poisson Regression has shown a Goodness of Fit table (deviance and Pearson) by default since 0.7.0. V0 confirms that it reports the χ² statistics, n − k degrees of freedom and p-values as `estat gof` does, and what it does with a non-integer outcome (1.1.0, decision 7a). Anything missing is added; otherwise nothing changes.

### 5. Link test for the single-equation nonlinear models

- Refit the model on its linear predictor and its square, and report the test on the square (Pregibon 1980). Reference: `linktest`, whose refit uses the same estimation options; V1 confirms that the SE type carries over.
- Applies to binary, fractional, Poisson, negative binomial, Tobit, truncated and interval regression, and ordered regression if V1 confirms `linktest` supports it. Not to multinomial models, zero inflation or panel regression.
- Fractional Regression already has Papke and Wooldridge's functional-form tests. If one is the same auxiliary regression, the link test is left out there (V0 checks).
- The refit is an auxiliary fit: if it fails (separation, non-convergence), the row is blank with a footnote.

## Plots

Every analysis gains a collapsible Plots section, laid out as in the [margins plot mockup](https://claude.ai/artifact/3YrWdHHppWnwB3usEzkY91). Each plot uses the analysis's own fitted model and its own conventions, so a plot never disagrees with a table.

### The margins plot (a prediction across a covariate)

- **Analyses:** all eleven. In Linear and Panel Regression the curve is a straight line only for a main-effects model; with a square, a log, an IHS term or an interaction it bends, which is the point of drawing it.
- **Horizontal axis:** one covariate, in its original units. Every column containing it is recomputed at each grid point (1.1.0's rule), so a logged covariate is plotted against x, not log x. Factors are not allowed on the axis; they go in Lines by.
- **Lines by (optional):** one factor, a curve per level; or one covariate moderator, a curve at each of 1.1.0's default values (mean and one SD either side, or its two values) or at user-entered values. Not available in ordered and multinomial models, where lines times categories becomes unreadable.
- **Other variables:** averaged over the sample (predictive margins, the default) or held at their means, using 1.1.0's `atmeans` convention for products (Section 3.4 of INTERACTIONS\_SPEC), so the plot matches the Predictive Margins and MEM tables.
- **What is plotted:** the prediction scales the analysis offers (for Tobit: the latent mean, the probability of being uncensored, the conditional and the unconditional expectation; for ordered and multinomial: each category's probability). With a log or IHS outcome, Linear and Panel Regression plot the transformed outcome, labeled so, since 1.1.0 builds no predictions in levels.
- **Panel Regression:** the plotted value is the linear prediction as Stata's `margins` after `xtreg` computes it. Under fixed effects and first differences it excludes the unit effects, and a footnote says so. V1 confirms Stata's value for each estimator.
- **Range:** the observed minimum to maximum by default, or custom; 50 grid points.
- **Rug of observed values:** available, off by default; it shows where the curve runs through sparse data.
- **Confidence band:** the delta-method interval at the analysis's confidence level and SE type. On by default for single-curve models, off for ordered and multinomial.
- **Ordered and multinomial layout:** one panel with a curve per category by default; a checkbox gives one panel per category on a shared vertical scale, where bands are readable.

### The effect plot (a conditional marginal effect across a moderator)

- **What it shows:** the average marginal effect of a focal variable, plotted against a moderator, with its pointwise band. It is Stata's `margins, dydx(x) at(z = (grid))` followed by `marginsplot`, and the standard way to read an interaction in a nonlinear model, where the product's coefficient is not the interaction on the scale of the prediction.
- **Focal and moderator:** the same boxes as 1.1.0's Conditional Marginal Effects table. A covariate moderator gives a curve over 50 grid points with a band; a factor moderator gives a point and an interval at each level.
- **A focal factor:** one curve per non-reference level, each the discrete change against the reference, as the table reports.
- **A reference line at zero,** and a footnote that the band is pointwise: where it excludes zero, the effect at that moderator value differs from zero, not the curve as a whole.
- **Analyses:** all eleven. Ordered and multinomial models plot the effect on each category's probability, one panel per category.

### Observed against predicted counts

- Poisson, negative binomial and both zero-inflated models: bars of observed frequencies, with the model's predicted frequencies (summed over the sample) as a line with points.
- The last bin is "k or more", with k near the 99th percentile of the observed counts, so a long tail does not squash the rest.
- Weighted when the analysis is weighted. Suppressed for a non-integer Poisson outcome (1.1.0, decision 7a), with a footnote.

### Companion plots

- **Linear Regression:** a normal Q-Q plot of the residuals, beside the normality tests. The residuals-versus-fitted plot already exists (1.0.0) and stays where it is.
- **Binary Regression:** the ROC curve with the 45-degree reference line and the area in its caption, beside the ROC area.
- Each is a checkbox, off by default, and not offered for weighted fits where V1 finds the matching test undefined.

### The table of plotted values

- A checkbox under each plot, off by default, listing every grid point with its prediction or effect, SE and limits (for the counts plot, each bin's observed and predicted frequency).
- It lets students read exact values, gives the validation its comparison with Stata, and gives the UI suite numbers to check.

### Rendering

- Base R graphics, styled to sit with jamovi's own plots, and exportable like any jamovi plot.
- Curves are told apart by line style as well as color, as in the mockup.
- Plots are validated by their numbers, never by comparing images; the UI checks that each plot appears, changes with its options, and looks right in a screenshot.

## General elasticities

Every analysis gains an option for elasticities of its covariates, computed as Stata's `margins` computes them and read from the term record. This was promised for 1.2.0 in 1.1.0's plan.

For observation i, with ŷᵢ the prediction on the chosen scale and ∂ŷᵢ/∂xᵢ the derivative through every column containing x:

```latex
\text{eyex} = \frac{1}{W}\sum_i w_i \frac{\partial \hat y_i}{\partial x_i}\frac{x_i}{\hat y_i}, \quad \text{dyex} = \frac{1}{W}\sum_i w_i \frac{\partial \hat y_i}{\partial x_i}\, x_i, \quad \text{eydx} = \frac{1}{W}\sum_i w_i \frac{\partial \hat y_i}{\partial x_i}\frac{1}{\hat y_i}
```

- **Convention:** the average of observation-level elasticities, as `margins, eyex(x)` reports it, not the elasticity at the averages. An "at the means" choice matches `atmeans` and the MEM table, as the margins plot's choice does.
- **Kinds:** a checkbox per kind (`eyex`, `dyex`, `eydx`), each a row per covariate, with a delta-method SE at the analysis's SE type.
- **Scales:** each prediction scale the analysis offers, as for marginal effects (for ordered and multinomial models, each category's probability).
- **Covariates only:** a factor has no elasticity; Stata refuses it, and the table omits factors with a footnote.
- **Terms:** a covariate's derivative includes its squares, products and transformations. A logged covariate's elasticity is therefore in units of x, not log x.
- **A transformed outcome (Linear and Panel Regression):** 1.1.0 already reports elasticities for a log or IHS outcome (Bellemare and Wichman 2020). The new table would compute elasticities of the transformed outcome, which reads as a different and less useful number. The plan hides it with a transformed outcome and points to the existing table (decision 10).
- **Domain:** `eyex` and `eydx` divide by the prediction. Where a prediction is zero or negative (possible in Linear Regression), V1 records what Stata does and the module follows it, with a footnote. `eyex` and `dyex` with x at or below zero follow Stata likewise.
- **Panel under fixed effects:** the prediction excludes the unit effects, as in the margins plot, so V1 confirms the value against `margins, eyex()` after `xtreg, fe`, and a footnote states what the prediction holds.

## Validation plan

Every statistic is matched to Stata under the decision rule and to an independent R computation that never calls or copies module code. New references are committed immutable before the module code that uses them.

| Item | Stata reference | Independent R reference | Match |
| --- | --- | --- | --- |
| Breusch–Pagan, White | `estat hettest, iid`; `estat imtest, white` | `lmtest::bptest`; by hand | Exact |
| VIF | `estat vif` | By hand | Exact |
| RESET | `estat ovtest` | `lmtest::resettest` | Exact |
| Normality, and the Q-Q points | `sktest`, `swilk`; `qnorm` | By hand; `shapiro.test` | Exact |
| Tobit heteroskedasticity LR or Wald | `intreg ..., het()` | By hand (ML) | Exact |
| Tobit normality CM statistic | `tobcm` | By hand | Exact |
| Tobit normality bootstrap p-value | `tobcm` | By hand | Within Monte Carlo error |
| Classification, ROC area, ROC points, Hosmer–Lemeshow | `estat classification`; `lroc`, `roctab, detail`; `estat gof, group()` | By hand | Exact |
| Panel serial correlation | `xtserial` | `plm::pwfdtest` | Exact |
| Poisson goodness of fit (confirmation) | `estat gof` | By hand | Exact |
| Link test | `linktest` | `glm` and the R-equivalent fits | Exact |
| Margins plot values | `margins, at(x = (grid))`, with `atmeans` for the means choice, and `over()` or `at()` for lines | `marginaleffects::avg_predictions` on a counterfactual grid; by hand where 1.1.0 found package gaps | Exact |
| Effect plot values | `margins, dydx(v) at(u = (grid))` | `marginaleffects::avg_slopes` on a counterfactual grid; by hand | Exact |
| Elasticities | `margins, eyex() dyex() eydx()`, with `atmeans` | `marginaleffects::avg_slopes(slope = "eyex")` and its relatives; by hand | Exact |
| Predicted count frequencies | `predict, pr(k)` summed; `pr(k, .)` for the last bin | By hand | Exact |

**How the work is organized:**

- **New pipelines from 87,** one per family, each a do-file and an R script, run into a scratch folder and compared like the existing ones. The plot and elasticity pipelines include models with every 1.1.0 term kind, so the term record is exercised, not only main effects.
- **Bootstrap p-values** cannot match exactly, because Stata and R draw different random numbers. The statistic is matched exactly; the p-value within Monte Carlo error, with B = 9,999 in the validation run and a binomial bound fixed before the run.
- **User-written Stata references** (`tobcm`, `xtserial`) are pinned by SHA-256 in `tools\stata_ado` and documented as gologit2 is. V1 confirms both run unchanged under Stata 19 before any reference rests on them.
- **Validation references at tight tolerances.** S0 found that a user-written command at Stata's default convergence agrees with an exact computation to about five digits only. Any reference that refits a model in Stata uses tight tolerances, or computes the statistic in the do-file, as 1.1.0's Brant reference does.
- **Size and power checks:** a small Monte Carlo per new test (500 replications under the null and one alternative) confirms each rejects at about its nominal rate. This catches implementation errors a single data set cannot.
- **The invariance check:** at the end of every phase with code, every existing pipeline output that loads the package, script 27 and 74c are byte-identical to 1.1.0's.

## Edge cases and failure rules

Each new statistic gets edge-matrix rows before release, and every case ends in a result, a blank cell with a footnote, or the analysis's proper message, never an unhandled error.

| Case | Affected items | Expected behavior |
| --- | --- | --- |
| Intercept-only model, or one covariate | BP, White, RESET, VIF, link test, plots, elasticities | Tests needing regressors blank with a footnote; VIF of a single covariate is 1; no margins or effect plot without a covariate |
| Exact fit | Residual-based OLS tests, Q-Q plot | Blank with a footnote, as the SEs already are |
| Collinear or omitted columns | VIF, White's auxiliary regression | Omitted columns left out, as Stata does; df adjusted |
| n outside Shapiro–Wilk's range | Normality | That row blank with a footnote; the skewness and kurtosis test still reports |
| Separation, or one outcome class after filtering | Classification, ROC, Hosmer–Lemeshow, link test | ROC and HL blank with a footnote; a link-test refit that separates is blank |
| Few distinct predicted probabilities | Hosmer–Lemeshow | Groups collapse as Stata's do; fewer than three groups: blank |
| Bootstrap replicates that fail | Tobit normality test | Counted and reported; above a share fixed in V0, the p-value is blank |
| Heteroskedastic auxiliary fit fails | Tobit heteroskedasticity test | Blank with a footnote; the Tobit results stand |
| Panel with fewer than three periods, gaps, or too few usable units | Serial-correlation test | Blank with a footnote naming the units used |
| Weights where a test is undefined | Per V1's findings | Disabled or blank with a footnote, as Stata behaves |
| Axis variable with a log term, custom range reaching zero or below | Margins plot | Grid points outside the log's domain are left out, with a footnote; 1.1.0's domain rule otherwise |
| Axis or moderator variable that is time-invariant under fixed effects | Panel plots, elasticities | Its effect is absorbed: the effect plot and its elasticity are blank, with 1.1.0's `effect_not_identified` |
| A level or moderator value in an empty cell | Lines by, effect plot | That curve or point omitted, with a footnote |
| A prediction at or near zero | `eyex`, `eydx` | As Stata behaves (V1), with a footnote |
| A covariate scaled by 10⁸ or 10⁻⁸ | All tests, plots, elasticities | Invariant results (the R3 rule); the axis in the covariate's units |
| Custom range outside the data | Margins and effect plots | Allowed, with a footnote that the curve extrapolates |

The auxiliary-fit audit from 1.0.0's R3 is extended to every new refit (link test, heteroskedastic fit, bootstrap replicates), each tested through a mocked failure where no data reach it.

## Interface, defaults and performance

Everything new is off by default, so an analysis opens and runs exactly as in 1.1.0 until a student ticks a box.

- **Placement:** a collapsible Diagnostics section in each analysis that gains tests, below the existing sections, and a Plots section holding the margins plot, the effect plot and, for count models, the counts plot. Panel Regression's serial-correlation test joins its Specification Tests options. The elasticities sit with the marginal-effects options.
- **Results order:** diagnostic tables after the existing tables, then plots, each followed by its plotted-values table.
- **Settable values beside their test:** the classification cutoff, the Hosmer–Lemeshow groups, the bootstrap replicates and seed, Breusch–Pagan's variables (fitted values or regressors), each plot's range.
- **Recomputation:** jamovi reruns an analysis on every option change. Each new table and plot declares what clears it (jmvcore's `clearWith`), so changing, say, a plot's line style does not rerun a 499-replicate bootstrap. V0 states the clearing rule for every new item.
- **Plot state:** render functions read only `image$state`, set it only when absent, and size the image in `.init()` (CLAUDE.md's rule).
- **Run time:** the Tobit bootstrap is the only heavy item. V0 measures it on the bundled data; if 499 replicates exceed a few seconds there, the default B is reconsidered (decision 7). A 50-point grid costs 50 prediction passes, which V0 also times on the largest edge-matrix case.
- **Syntax mode:** every new option appears in the generated R code, and the syntax round-trip test covers the new options.
- **Analysis versions:** each analysis that gains options or results moves to 1.2.0, under CLAUDE.md's rule, and NEWS lists them.
- **The 1.1.0 file test:** a 1.1.0 `.omv` reopens with its options and results, the new options at their defaults and the new results hidden, as X8 checked for 1.0.0 files.

## Phases, stops, release and effort

Nine phases with two planned stops, about 14 to 19 working days of Claude Code's time, plus a gate of about 34 to 40 hours. The phases are named V to keep them apart from 1.1.0's X; V0 may rename them.

1. **Before V0 (one session):**
   - branch `dev-1.2` from `main` at `ade5ab7`;
   - stage this plan in `handoff\1.2.0\` with its hash, as 1.1.0's was;
   - the 1.1.0 lessons pass on CLAUDE.md, including the clock-time rule;
   - the three G4 items: `temp/` in `.gitignore`, the LF pin for `validation/bundled_data_SHA256SUMS`, and a timing of `test_local()` with and without VS Code's R extension processes, to find the gate's slowdown.
2. **V0, the specification:** inventory every existing test, plot and margin per analysis (which finds items like the existing Poisson goodness-of-fit table); settle the decisions below; state each item's clearing rule and failure behavior; time the Tobit bootstrap and the 50-point grid. **Stop 1:** the owner approves the specification. (0.5 to 1 day)
3. **V1, Stata behavior and references:** run Stata for each test under each setting (weights, SE types, sample sizes, terms) to fix the availability rules; pin `tobcm` and `xtserial`; build pipelines 87 onward and commit the references. (2 to 2.5 days)
4. **V2, Linear Regression diagnostics:** estimator code, the Q-Q plot data, R-equivalent blocks, tests. (about 1 day)
5. **V3, the other models' tests,** the Tobit tests first. (2 to 3 days)
6. **V4, plots:** the grid engine over 1.1.0's prediction and Jacobian code, the margins plot, the effect plot, the counts plot, the ROC curve, the plotted-values tables, base R rendering. (2.5 to 3 days)
7. **V5, elasticities and the jamovi layer:** the elasticity tables; options, results, visibility and clearing rules, headless tests, version bumps, the 1.1.0 file test. (2 to 2.5 days)
8. **V6, hardening:** edge-matrix rows, the auxiliary-fit audit, the size and power Monte Carlos, the full suite. **Stop 2:** one batched findings stop, only if something new appears. (1 to 1.5 days)
9. **V7 and V8, UI and release:** new UI items, the runner check on one file, both series at the console; README and NEWS; release step 1, the gate from a fresh clone, release step 3. (2 to 3 days, plus the gate)

**The gate's length:** 1.1.0's took about 32 hours, 23 of them pipelines. The new pipelines add about 2 to 4 hours (most of it the bootstrap validation at B = 9,999 and the size Monte Carlos), and the UI suite grows by an estimated 80 to 100 items, about an hour per series. The gate reruns every pipeline (decision 12).

Every phase after V0 runs with "continue if clean" clauses, so the only waits are the two stops and any DECISION NEEDED.

## What else I found

Revising the draft against the released 1.1.0 turned up eight things. Four are handled above; four need a check in V0.

**Handled in this plan:**

- **The plot's grid is a new computation.** 1.1.0's Predictive Margins table is computed at factor levels only, so predictions at covariate values have no existing reference. The margins plot gets its own references (pipelines from 87), not a borrowed check.
- **Two items already exist:** the residuals-versus-fitted plot (1.0.0) and Poisson's goodness-of-fit table (0.7.0). The draft would have rebuilt them.
- **The bootstrap and the 10 November decision** are put to the owner rather than assumed (decision 6).
- **References at tight tolerances,** from S0's finding that a command at Stata's default convergence matches to about five digits.

**Checks for V0:**

- **Base graphics and jamovi's themes.** jamovi passes a theme to plots, which ggplot2-based modules follow. Base graphics do not follow it automatically, so V0 checks how a base plot looks under each theme (including dark) and sets colors from the theme where jamovi exposes them.
- **Table names.** Linear Regression already has an Elasticities table (for a transformed outcome). The general table needs a name that cannot be confused with it, for example Average Elasticities.
- **Coverage gaps users may notice:** the multinomial models get none of the tests (IIA excluded by decision), zero inflation gets only the plots, and ordered regression gets only the link test besides its Brant test. The README should say so plainly, with the reason.
- **A README section on reading diagnostics,** one paragraph per test: its null hypothesis, what a rejection does and does not imply, and its Stata counterpart. It covers pre-testing: choosing the SE type after a heteroskedasticity test is not recommended when robust SEs are the default.

The student beta test, set on 14 November to test 1.1.0, now fits best close to the semester the module is first used (Spring or Fall 2027), on whatever release is then current.

## Decisions for the owner

Twelve decisions settle the specification: one was settled on 14 November, two on 21 November, and nine are open, with my recommendation in the last column. V0 records whatever you choose.

| # | Decision | Options | Recommendation |
| --- | --- | --- | --- |
| 1 | Scope of one release | (a) everything here in 1.2.0; (b) split diagnostics and plots across two releases | (a): time is not the constraint, and one gate is cheaper than two |
| 2 | Companion plots | (a) Q-Q plot and ROC curve; (b) leave them out | Decided (a), 14 November; only the Q-Q plot and ROC curve are new |
| 3 | Normality in large samples | (a) skewness/kurtosis and Shapiro–Wilk only; (b) add Shapiro–Francia beyond Shapiro–Wilk's range | (a): the skewness/kurtosis test covers any n |
| 4 | Tobit heteroskedasticity test | (a) LR or Wald via an auxiliary heteroskedastic fit, validated against `intreg, het()`; (b) a bootstrapped LM test needing no new fit, with no official Stata reference | (a): an official reference outweighs one auxiliary fit |
| 5 | Truncated regression's Tobit-family tests | (a) both, validated by independent R only; (b) leave them out and say why | (b), unless V1 finds a Stata reference |
| 6 | The bootstrap p-value of the Tobit normality test, given the 10 November decision against bootstrap SEs | (a) keep it, the only valid p in ordinary samples; (b) the asymptotic p with a warning; (c) drop the normality test | Decided (a), 21 November: the bootstrap p stays |
| 7 | Bootstrap replicates by default | 199, 499 or 999 | 499, revisited if V0 measures it as slow |
| 8 | Defaults | (a) everything new off; (b) the Linear Regression tests on | (a): output and run times stay as in 1.1.0 until asked for |
| 9 | User-written Stata references | (a) `tobcm` and `xtserial`, pinned; (b) official commands only, which drops two references | (a): the same standing as gologit2 and SPost13 |
| 10 | General elasticities with a log or IHS outcome | (a) hide the new table, pointing to 1.1.0's Elasticities; (b) show both | (a): two elasticity tables of different quantities would confuse |
| 11 | Margins plot in Linear and Panel Regression | (a) include; (b) leave out, as the draft did | (a): with terms the curve bends, and it is where students first meet interactions |
| 12 | The gate's scope | (a) rerun every pipeline, as 1.0.0 and 1.1.0 did; (b) rerun the new pipelines and every script that loads the package, since 1.2.0 changes no existing computation | Decided (a), 21 November: every pipeline is rerun. For the record, (b) would have saved about 8 of the gate's 23 hours of scripts, because the longest scripts (35, 54, 55) load the package and stay in. It is safe only with a rule: if any existing file under validation/ changed since release-1.1.0, that file's whole family is rerun |

**Settled 21 November:** the owner approved the plan, which settles decisions 1, 3, 4, 5, 7, 8, 9, 10 and 11 as recommended, alongside 6 and 12 above. The 14 November decision 9 (beta-test 1.1.0) is superseded by the note above on the beta test.

## References

The works the new tests and plots rest on, with how far each has been checked. V0 confirms the rest against their sources before any README text cites them.

**Checked against their bibliographic records (14 November draft):**

- Drukker, D. M. (2002). Bootstrapping a conditional moments test for normality after tobit estimation. *Stata Journal* 2(2): 125–139.
- Drukker, D. M. (2003). Testing for serial correlation in linear panel-data models. *Stata Journal* 3(2): 168–177.
- Pagan, A. and F. Vella (1989). Diagnostic tests for models based on individual data: a survey. *Journal of Applied Econometrics* 4(S1): S29–S59.
- Skeels, C. L. and F. Vella (1999). A Monte Carlo investigation of the sampling behavior of conditional moment tests in Tobit and Probit models. *Journal of Econometrics* 92(2): 275–294.

**Checked for the 1.1.0 plan (14 November):**

- Mize, T. D. (2019). Best practices for estimating, interpreting, and presenting nonlinear interaction effects. *Sociological Science* 6(4): 81–117.
- Bellemare, M. F. and C. J. Wichman (2020). Elasticities and the inverse hyperbolic sine transformation. *Oxford Bulletin of Economics and Statistics* 82(1): 50–61.

**To confirm in V0** (cited as far as I know):

- Breusch and Pagan (1979); Koenker (1981); White (1980); Ramsey (1969); Shapiro and Wilk (1965); D'Agostino, Belanger and D'Agostino (1990), with Royston's (1991) adjustment.
- Hosmer and Lemeshow (1980); DeLong, DeLong and Clarke-Pearson (1988); Pregibon (1980).
- Wooldridge (2010), *Econometric Analysis of Cross Section and Panel Data*, 2nd ed., Section 10.6.3.
- Stata manuals for the installed version: \[R\] margins (`eyex()`, `dyex()`, `eydx()`, `atmeans`), \[R\] marginsplot, \[R\] regress postestimation, \[R\] logistic postestimation, \[R\] linktest, \[R\] poisson postestimation, \[R\] intreg (`het()`).

**Design and history:** the [margins plot mockup](https://claude.ai/artifact/3YrWdHHppWnwB3usEzkY91) and the [14 November draft](https://claude.ai/artifact/9DJuidD7ZhWzTNBmxuUZF7), which this plan supersedes.
