# raidermetrics 1.1.0 Plan: Interaction Terms

2026-11-14 · Donald

## Purpose and scope

Version 1.1.0 lets students declare interaction, polynomial, log and IHS terms in every analysis, and makes the marginal effects, margins and tests account for them correctly. The diagnostics and plots plan becomes 1.2.0 and is built on top.

**Why native terms instead of hand-made columns:** a product, square or logged column made in jamovi gives correct coefficients, but the module cannot tell that it moves with its parent variable. The marginal effect of that variable is then wrong, and in logit and probit the interaction effect on the probability is not the product's coefficient at all (Ai and Norton 2003). Stata's factor-variable notation (`c.x1#c.x2`, `i.f#c.x`, `c.age#c.age`) exists for exactly this reason, and it is the validation reference.

**In scope:**

- Two-way interactions of covariates and factors in all three combinations, and squares of covariates, in all eleven analyses.
- Log and inverse hyperbolic sine (IHS) transformations of covariates in all analyses, with marginal effects per unit of the original variable; and of the outcome in linear and panel linear models, with percentage effects, elasticities and a units check (Section 6).
- Marginal effects, predictive margins and marginal effects at the means that include every term containing a variable.
- Conditional marginal effects, the difference between two of them with its SE, and the turning point of a squared term.
- Joint tests of each model term, and of each variable with all its terms.
- Small items folded in (Section 6): an infinite-value guard, README notes, Poisson with non-integer outcomes, and two refusals.

**Out of scope for 1.1.0:** splines; the Ai–Norton cross-partial statistic (the difference between conditional marginal effects serves its purpose); predictions in levels of a transformed outcome (Duan's smearing is not built, and Poisson is the route to effects on the mean); general elasticities, diagnostics and plots (1.2.0); inflation-equation terms and varying interactions in generalized ordered models (1.3.0); three-way terms (later). Section 12 lists the roadmap.

## The invariance guarantee and principles

The central rule of 1.1.0: a model with only main effects and no transformations gives the same results as 1.0.0, so nothing a student already gets can change.

**How it is proved, in two layers:**

- **At X3**, right after the term engine replaces each analysis's design-matrix code: `identical()` on every analysis's design matrix (values, column names, order) for every pipeline and test case, which finds a fault at its source; then the full `test_local()`, every pipeline and the UI suite, byte-identical to 1.0.0.
- **From X4 to the gate**, the marginal-effects code reads the term record, so results fall in two classes. Coefficients, SEs, fit statistics and tests stay byte-identical to 1.0.0. Marginal effects and margins of main-effects models match 1.0.0 within the R3 numerics rule (absolute difference at most 1e-12 + 1e-10 times the reference). A difference outside its class stops the work.

**Principles:**

- Validated against Stata and independent R, under the decision rule (10⁻⁶ relative, 10⁻⁸ absolute), with new references committed immutable.
- No new dependencies: the term engine is base R. The R packages used only for validation (`marginaleffects`, `plm`) are pinned in the validation environment and are never module dependencies.
- Failure stays local: a term that cannot be estimated (an empty cell, a collinear product) is omitted with a Notice, as collinear terms are now, never an error.
- Neutral messages that never name other software.
- Every new option gets R-equivalent README blocks, edge-matrix rows, UI items in both series and syntax round-trip coverage.
- The lessons pass first: 1.0.0's corrections are written into CLAUDE.md as standing rules before X0 begins (stop means stop, no edits during test runs, update every expected message, the decision budget, the patch-release rule, and the exact count of known test skips, any other count being a failure).

## How terms are specified

Five kinds of terms are built by one shared engine that records which base variables every column came from and how.

| Term | Columns it creates | Reference form |
|---|---|---|
| Covariate × covariate | One column, x1·x2 | Stata `c.x1#c.x2` |
| Factor × covariate | One column per non-reference level of the factor, its indicator times x | Stata `i.f#c.x` |
| Factor × factor | One column per combination of non-reference levels | Stata `i.f1#i.f2` |
| Square of a covariate | One column, x² | Stata `c.x#c.x` |
| Log or IHS of a covariate | One column, ln(x) or asinh(x), in place of x | No Stata form (a generated variable); R `log(x)`, `asinh(x)` in the formula |

- **The record is the point:** every column carries the base variables it depends on and how (product, square, level indicator, log, IHS), with the derivative each implies. Marginal effects, margins, tests and the later plots and elasticities all read that record, so no part of the module has to guess.
- **Terms combine:** a transformed covariate can enter a product or a square like any covariate, so ln(income) × age and a squared log both work.
- **The log's domain:** if a covariate set to log has values of zero or below, the analysis does not run; a message names the variable and the number of such values and recommends the IHS. The IHS accepts any value.
- **Coding stays as in 1.0.0:** treatment contrasts with the first level as reference (Ordinal factors included), Stata's default base level.
- **Hierarchy:** an interaction without one of its main effects is allowed, as in Stata, with a Notice, since it is almost always a mistake in coursework (decision 2).
- **Labels:** "x1 × x2", "f1 = High × x2", "x1²", "ln(income)", "asinh(wealth)", in the order the student declares them, interactions after main effects.
- **Omitted terms:** an empty factor cell, or a product identical to a main effect (a 0/1 variable squared), is omitted with a Notice naming it, as collinear terms are now.
- **No automatic centering,** matching Stata. The README recommends centering covariates before interacting them and says what it changes (the main effects' meaning and the VIFs) and what it does not (the fit and every marginal effect).

## Marginal effects, margins and tests

Every effect is computed from the engine's record, so a variable's marginal effect always includes every term it appears in, exactly as Stata's `margins` does with factor variables.

**Marginal effects:**

- **Rows:** one per base variable, never one per column, as `margins, dydx(*)` shows them.
- **A covariate:** the derivative of the linear index includes every column containing it. With x1, x1·z and x1² in the model it is b1 + b1z·z + 2·b11·x1; a factor-by-covariate term adds the coefficient of the observation's own level. For a transformed covariate the chain rule adds the transformation's derivative, 1/x for the log and 1/sqrt(x² + 1) for the IHS, so the effect is per unit of x. The prediction's derivative follows observation by observation, then averages (AME).
- **A factor:** the discrete change switches the level in every column containing the factor, factor-by-factor products included, then averages. A plain derivative is never used for a factor.
- **At the means (MEM):** each base variable is set to its mean and every column is recomputed from those means. A product is evaluated at the product of the means, not the mean of the product, which is Stata's convention under `atmeans`. Factor indicators are set to their sample proportions, so a factor-by-covariate column is evaluated at proportion × mean (X1 confirms this against Stata). A transformed covariate is evaluated at the log (or IHS) of its mean, not the mean of its logs, the convention of R's `marginaleffects`; Stata reproduces it with a hand-set `at()`.
- **Standard errors:** the delta method through the same Jacobian, with the analysis's SE type.

**Predictive margins:** set a variable's value, recompute every column that contains it, predict, average. The same computation will drive the 1.2.0 margins plot.

**Conditional marginal effects (new table):** the marginal effect of a focal variable at chosen values of a moderator. Defaults: the moderator's mean and one SD either side; a covariate with two distinct values uses those two values; a factor uses every level; user-entered values are available, with an extrapolation Notice only for user-entered values outside the data (decision 8). A factor as the focal variable gives the discrete change. Reference: `margins, dydx(x1) at(z = (...))`.

**Difference between conditional marginal effects (new, decision 9):** the difference between the focal variable's effects at two moderator values, or between two levels of a factor, with a delta-method SE. In nonlinear models this, not the product's coefficient, is the test of an interaction on the probability or mean scale (Mize 2019). References: `margins r.f, dydx(x1)` and a contrast of two `at()` values.

**Turning point of a squared term (new, decision 10):** for x and x², the turning point −b1/(2·b2) with a delta-method SE (reference: `nlcom`). It is reported in analyses with a monotone link (linear, binary, fractional, count, Tobit family, panel); ordered and multinomial models show a Notice instead, since their category probabilities are not monotone. For a squared log term the turning point is also reported in units of x. A footnote says the interval is unreliable when b2 is near zero.

**Tests of model terms (new table):**

- Each term tested jointly (all its columns zero): Wald under robust or clustered SEs and with weights, LR under model-based SEs where the analysis already uses LR, as its other tests do. Reference: `testparm`.
- Each variable together with its main effect and every term it enters ("does x matter at all?"), decision 3.
- Ratio tables (odds ratios, IRRs) keep showing exp(b) for product columns, with a footnote that for a product it is a ratio of ratios, not an effect.

## Analysis-specific cases

Most analyses need only the shared engine; the rest have rules of their own, set out below and confirmed against Stata in phase X1.

| Analysis | What is special | Plan for 1.1.0 |
|---|---|---|
| Linear | The outcome may be log or IHS (Section 6) | Conditional marginal effects are exact (b1 + b1z·z) |
| Binary (logit, probit), fractional | Effects on the probability scale | Standard; the difference between conditional marginal effects is the interaction test on that scale |
| Tobit, truncated, interval | Several prediction scales | Marginal effects, margins and differences on every scale the analysis already offers; turning points valid on each, since each is monotone in the index |
| Poisson | Exposure; non-integer outcomes | Exposure unaffected. Non-negative, non-integer outcomes allowed with a Notice (decisions 7, 7a) |
| Negative binomial | Non-integer outcomes | Refused with a message, since the dispersion parameter assumes counts (decision 11) |
| Zero-inflated Poisson and negative binomial | Separate inflation equation | Terms in the count equation only (decision 5); refused with a non-count outcome (7a). Inflation-equation terms come in 1.3.0 |
| Ordered, proportional odds | Brant test; category probabilities | Brant per column and overall if X1 confirms SPost's `brant` accepts factor variables, otherwise built from the binary fits as now and validated by R. Turning point: Notice |
| Ordered, generalized (vary across thresholds) | Whether a term may vary across thresholds | Terms enter with one coefficient; only main effects may vary (decision 4). gologit2 documents factor variables in its main list; X1 tests products in `pl()`, `npl()` and `autofit`. Varying interactions come in 1.3.0 if that test passes |
| Multinomial logit and probit | Interaction columns enter each outcome's equation | Standard; the combining-outcomes and predictor tests include them. Turning point: Notice |
| Panel, fixed effects | The within transformation | Products built first, then demeaned. An interaction of two time-invariant variables drops with a Notice. When a time-invariant moderator's main effect is absorbed, its AME, MEM and any conditional effect with it as the focal variable are blanked with a Notice, since they are not identified. The outcome may be log or IHS, with percentage effects only |
| Panel, first differences | Differencing | The difference of the product, never the product of differences; the same blanking rule as fixed effects |
| Panel, between and random effects | Unit means and quasi-demeaning | Applied to the product and transformed columns as to any other |
| Panel, Mundlak terms and tests | Unit means of covariates | Unit means of every time-varying column, products included, never products of means; the Hausman and Mundlak tests count them. Each panel pipeline asserts that the Mundlak coefficients on time-varying terms equal the fixed-effects coefficients |

Weights, clusters and every SE type work with terms unchanged; their code never sees how a column was made.

## Items folded in

The transformations, the Poisson changes, two refusals and two guards ride along; all are decided.

1. **Log and IHS transformations (decision 6).**
   - **Covariates, all analyses:** a dropdown per covariate (none, log, IHS), built as a term kind (Section 3), with marginal effects per unit of the original variable (Section 4).
   - **Outcome, linear and panel linear only:** the other analyses get no outcome option, since their link already plays that role and logging their outcome would be a different model.
   - **Log outcome:** coefficients as approximate percentage effects, with 100(e^b − 1) for indicators; in a log-log specification the elasticity is the coefficient, and the table says so; predictions on the log scale only. A zero or negative outcome value stops the analysis with a message recommending the IHS or Poisson.
   - **IHS outcome:** the Bellemare–Wichman elasticities; an automatic units check that refits with the outcome in hundreds and reports how far each effect moves, with a Notice when the movement is material (the threshold is set in X0); a Notice pointing to Poisson.
   - **No predictions or marginal effects in levels of a transformed outcome.** Duan's smearing is not built: it is biased under heteroskedasticity and has no built-in Stata reference outside `boxcox`. A Notice says that effects on the mean of y come from Poisson with robust SEs.
2. **Poisson with non-negative, non-integer outcomes (decisions 7, 7a).** Poisson pseudo-maximum likelihood, not quasi-Poisson. The outputs are kept for parity with Stata's `poisson`, with a Notice that model-based SEs, LR tests, AIC, BIC and goodness-of-fit tests lose their usual meaning for a non-count outcome and that robust SEs are recommended. Zero inflation is refused for a non-count outcome. In 1.2.0 the observed-versus-predicted counts plot is suppressed for it.
3. **Negative binomial with non-integer outcomes is refused** with a message (decision 11).
4. **Infinite values.** jamovi's LN() of zero gives minus infinity. A value of ±Inf in any variable is treated as missing, with a Notice naming the variable and the number of rows dropped; it never reaches an estimator. A new edge-matrix row covers it in every analysis.
5. **A Vuong check.** X0 checks whether the zero-inflated output reports a Vuong test as a test for zero inflation, a use Wilson (2015) shows is invalid. If it does, the finding goes to the owner at Stop 1 with a footnote or removal as the options.
6. **README notes on transformed variables:**
   - hand-made products, squares and logged columns give correct coefficients but wrong marginal effects; use the new terms instead;
   - what a log or IHS term reports and why, with the outcome options and their limits;
   - the IHS's dependence on units (Aihounton and Henningsen 2021; Chen and Roth 2024; Mullahy and Norton 2024), and Poisson as the recommended route for outcomes with zeros.

## Validation plan

Every model family is refit with each kind of term and matched under the decision rule, and every new quantity is matched to Stata and to independent R code. Transformations have no single reference, so theirs is assembled from Stata runs on generated variables, R and hand code.

| Item | Stata reference | Independent R reference |
|---|---|---|
| Coefficients and SEs with each term kind, every family, every SE type and weights | The family's command with `c.x1##c.x2`, `i.f##c.x`, `i.f1##i.f2`, `c.x#c.x`, and generated ln(x) or asinh(x) | The R formula (`x1*x2`, `f*x`, `I(x^2)`, `log(x)`, `asinh(x)`) in the packages R2 already pins |
| AME, MEM, predictive margins | `margins, dydx(*)`; `margins, dydx(*) atmeans`; `margins, at()`, with a hand-set `at()` for the MEM of a transformed covariate | `marginaleffects`; by hand where R2 found package gaps (generalized ordered, weighted multinomial) |
| Marginal effects of a transformed covariate per unit of x | The fit on generated ln(x) or asinh(x), with the chain rule applied by hand (`nlcom` or a `margins` expression) | `marginaleffects::slopes()` with `log(x)` or `asinh(x)` in the formula, once X1 confirms it differentiates with respect to x; by hand |
| Conditional marginal effects | `margins, dydx(x1) at(z = (...))` | `marginaleffects::slopes()` on a grid; by hand |
| Difference between conditional marginal effects | `margins r.f, dydx(x1)`; a contrast of two `at()` values | `marginaleffects` hypothesis tests; by hand |
| Turning point | `nlcom` | By hand, with the delta method |
| Joint tests of terms | `testparm`; `lrtest` for the LR forms | By hand (Wald, LR) |
| Log and IHS outcome | `regress` on the generated outcome; percentage effects and Bellemare–Wichman elasticities by `nlcom`; the units check refit by hand | `lm()` with `log(y)` or `asinh(y)`; by hand |
| Panel estimators with terms | `xtreg fe, re, be`; `regress` on differences; Mundlak means built by hand in the do-file, as now | `plm` with interactions in the formula; the Mundlak-equals-FE assertion |
| Poisson with non-integer outcomes | `poisson` with robust SEs | `glm()` with `quasipoisson` and sandwich SEs (the same robust SEs) |
| Refusals and infinite values | None (behavior tests) | Module tests |

**How the work is organized:**

- New pipelines numbered from 74, one per family, run and compared like the existing ones. The 1.2.0 plan's pipeline numbers move up accordingly.
- The invariance check is a pipeline step of its own (Section 2).
- One coverage Monte Carlo of conditional marginal effects and their differences in logit and Poisson models with an interaction (500 replications, as scripts 25 and 26), to catch a delta-method error that no single data set reveals.
- README: each R-equivalent block gains an interaction and a transformation example run by its test, written independently of the module, under the R2 rules.

## Edge cases

The edge matrix gains these rows in every analysis that accepts terms; each must end in a result, an omission with a Notice, or the analysis's proper message.

| Case | Expected behavior |
|---|---|
| An interaction without one of its main effects | Estimated, with the hierarchy Notice (decision 2) |
| A 0/1 covariate squared | The square is identical to the variable: omitted with a Notice |
| Factor × factor with an empty cell | That column omitted with a Notice naming the cell |
| Factor × factor, a factor as the focal variable | Discrete change with every product recomputed at the new level |
| A 50-level factor × covariate | 49 product columns; correct results, within the existing run-time limits |
| A covariate × 1e8 inside a product | The product scales by 10¹⁶; results invariant under the R3 rule (correlation-scale solves) |
| Products of nearly collinear variables | Identified terms estimated; truly collinear ones omitted, never a crash |
| An interaction with the cluster or weight variable | Allowed where the variable is also a covariate, as now |
| The same term declared twice | Rejected with a message naming it |
| An interaction involving the outcome | Rejected, as the outcome in a covariate box is now |
| A variable in a term deleted or renamed in jamovi | Same behavior as for main effects (the R3 part 2 items) |
| Missing values in either variable of a product | Listwise deletion as now; the product is missing where either is |
| ±Inf in a variable | Treated as missing with a Notice (Section 6) |
| Log of a covariate or outcome with values of zero or below | The analysis does not run; the message names the variable and count and recommends the IHS (or Poisson, for the outcome) |
| An IHS outcome whose effects move materially with its units | Results shown, with the units Notice |
| Negative binomial with a non-integer outcome | Refused with a message (decision 11) |
| Zero inflation with a non-count Poisson outcome | Refused with a message (7a) |
| Panel: two time-invariant variables interacted under FE or FD | Dropped with a Notice |
| Panel: a time-invariant moderator under FE or FD | Its AME, MEM and conditional effects as the focal variable blanked with a Notice |
| A covariate with two distinct values as moderator | Its two values used as the defaults |
| A user-entered moderator value outside the data | Computed, with a Notice that it extrapolates |
| Turning point with b2 near zero | Computed, with the footnote on its interval |
| Turning point in an ordered or multinomial model | Not computed; Notice |

The auxiliary-fit rule carries over: the restricted fits behind the LR term tests and the units check fail locally, blanking only their row.

## Interface

Terms are declared in jamovi's standard Model Builder, the same control jamovi's own regression uses, and it starts filled with the main effects and no transformations, so an analysis opens and runs exactly as in 1.0.0.

- **Model Builder:** the chosen covariates and factors on the left, the model's terms on the right; select two variables and add their interaction. Removing a main effect that an interaction uses triggers the hierarchy Notice.
- **Squares:** X0 checks whether the Model Builder lets a variable be interacted with itself. If not, a small "Squared terms" box beside it holds covariates to square.
- **Transformations:** a list of the chosen covariates, each with a dropdown (none, log, IHS), the per-row control GAMLj uses for covariate scaling. X0 confirms the control; the fallback is one box per transformation.
- **Outcome transformation (linear and panel linear only):** a dropdown beside the outcome (none, log, IHS).
- **Conditional marginal effects:** a focal variable, a moderator, and the moderator's values (defaults as in decision 8; custom values allowed), with a checkbox for the difference between two of them. Off by default.
- **Turning points:** a checkbox, shown when the model has a squared term. Off by default.
- **Tests of model terms:** a checkbox for each term, and a second for each variable with all its terms. Off by default.
- **Syntax mode:** terms and transformations appear in the generated R code, and the syntax round-trip test from R8b covers them.
- **Saved analyses:** every analysis gains options and moves to 1.1.0; new options default to 1.0.0's behavior, and a test loads a .omv file saved with 1.0.0 and checks its output. NEWS lists the changes.
- **UI items in each file, both series:** build an interaction, add a square, transform a covariate and an outcome, remove a main effect, show the conditional marginal effects with a difference, a turning point and the term tests, each checked by its numbers against the validated expected values.

## Phases, stops, release and effort

Ten phases, two planned stops and one invariance checkpoint: about 20 to 26.5 working days of Claude Code's time including the lessons pass, plus the gate (about 28 to 32 hours), roughly five to six calendar weeks at the 1.0.0 pace. The total was revised at Stop 1 (the owner, 2026-11-14); the phase estimates below are the original ones, and INTERACTIONS_SPEC.md, Section 14.1, holds the revised estimate of each phase.

1. **Before X0, the lessons pass:** 1.0.0's corrections into CLAUDE.md as standing rules, including the decision budget, the patch-release rule and the exact count of known skips. (about 1 day)
2. **X0, the spec:** inventory how each analysis builds its design matrix and computes its margins; list every table that transforms coefficients one column at a time (standardized coefficients, elasticities and the like) with a rule for each; check for a Vuong test in the zero-inflated output; check the Model Builder's handling of squares and the per-row dropdown control; check how Poisson and negative binomial treat non-integer outcomes; set the units-check threshold. **Stop 1: owner approval.** (about 1 day)
3. **X1, Stata behavior and references:** fit every family with each term kind; the gologit2 test (products in `pl()`, `npl()` and `autofit`) and the `brant` test; the MEM conventions (factor proportions, transformed covariates); a test case confirming `marginaleffects` differentiates through `log(x)`; build pipelines 74 onward; commit the references. (2 to 2.5 days)
4. **X2, the term engine:** the shared builder, its five term kinds and its record, with its own unit tests. (1.5 to 2 days)
5. **X3, the engine in every analysis, then the checkpoint:** replace each analysis's design-matrix code with the engine; then the first invariance layer (Section 2). **Any difference stops the work here,** before effects are built on top. (2 to 3 days)
6. **X4, effects and tests:** marginal effects, MEM and predictive margins through the record; conditional marginal effects and their differences; turning points; tests of terms; the Poisson and negative binomial changes; the guards. (3 to 4 days)
7. **X5, outcome transformations:** log and IHS outcomes in linear and panel linear models, the percentage effects, the elasticities and the units check. (1.5 to 2 days)
8. **X6, the jamovi layer:** Model Builder, transformation controls, options, results, Notices, version bumps, the 1.0.0 .omv test, headless tests. (1.5 to 2 days)
9. **X7, hardening:** edge-matrix rows, the auxiliary-fit audit, the coverage Monte Carlo, the full suite. **Stop 2: one batched findings stop,** only if something new appears. (1 to 1.5 days)
10. **X8 and X9, UI and release:** new UI items, the runner check, both series at the console; README and NEWS; release step 1, the full gate (fragile parts first, resumption rule) and release step 3. (2 to 3 days, plus the gate)

After X0, phases run with "continue if clean" clauses. The 1.2.0 diagnostics and plots plan starts from the released 1.1.0.

## Risks, and what else I found

**Risks**

- **The work touches the validated core.** Every analysis's design matrix is rebuilt by the engine. The mitigation is the two-layer invariance proof (Section 2); nothing proceeds on a difference.
- **The MEM conventions.** Stata's `atmeans` evaluates a product at the product of the means, and factor indicators at their proportions. Getting either wrong passes every AME check and fails only the MEM pipelines, so X1 builds an MEM reference for every family with each term kind. For a transformed covariate, Stata on a generated variable gives the mean of the logs while the plan uses the log of the mean; this is a stated convention, checked against `marginaleffects` and a hand-set `at()`.
- **Model Builder and control limits.** If the builder cannot express a square, or the per-row dropdown is unavailable, the fallback boxes are second paths into the same engine, and the syntax output must come out the same either way.
- **Panel transformations.** Building the product after demeaning is a silent error: the estimates look plausible and are wrong. The engine builds every product from raw data before any within, difference or Mundlak step, the `xtreg` and `plm` pipelines check each estimator, and the Mundlak-equals-FE assertion checks them against each other.
- **Factor-variable support in the ordered add-ons.** If `brant` or gologit2 mishandle factor variables, X1 says so, and the fallback is a Notice that the test or option is unavailable with terms.
- **The validation load for transformations.** No program offers this output as a single table, so its references are assembled from Stata runs on generated variables, `marginaleffects` and hand code. X1's `marginaleffects` test case comes first because the R side rests on it.
- **Run time.** Many columns lengthen the delta-method Jacobians, the conditional-effect grid and the units-check refit. X7 times the largest edge-matrix case and caps the grid if needed.
- **1.2.0 depends on the engine record.** The margins plot, the specification tests and the elasticities read each column's base variables and transformation. A shortcut in the record now becomes a rewrite later.

**What else I found while writing this**

- **The syntax round trip.** The R8b round-trip test must cover formulas with interactions, squares and transformations, so the code jamovi shows still runs and still matches.
- **Saved output variables.** Predictions and residuals saved to the data set come from the full model with terms; with a transformed outcome they are on the transformed scale and labeled so. X4 checks one per family.
- **Labels in long models.** A many-level factor interacted with another factor fills the table. Rows stay in Stata's order; no collapsing in 1.1.0.
- **Items the 1.2.0 plan inherits:** VIFs for x, z and x·z are inflated by construction, so the multicollinearity table needs a footnote or main-effects-only rows; the counts plot is suppressed for non-count outcomes; the elasticity output builds on the transformation record.

## Decisions and roadmap

Every decision is settled; X0 can start once the lessons pass is done.

| # | Decision | Choice |
|---|---|---|
| 1 | Three-way terms | Two-way only in 1.1.0; three-way terms on the later list |
| 2 | Hierarchy | A product without its main effects is allowed, with a Notice |
| 3 | Per-variable joint test | Included |
| 4 | Generalized ordered terms | Terms enter with one coefficient in 1.1.0; varying interactions in 1.3.0 if the gologit2 test passes |
| 5 | Zero-inflation equation | Terms in the count equation only in 1.1.0; inflation-equation terms in 1.3.0 |
| 6 | Log and IHS transformations | In 1.1.0: covariates in all analyses, with effects per unit of x; outcome in linear and panel linear models, with percentage effects, elasticities and the units check. No Duan's smearing and no predictions in levels |
| 7 | Poisson with non-negative, non-integer outcomes | Allowed, as Poisson pseudo-maximum likelihood, with a Notice |
| 7a | What changes for a non-count Poisson outcome | Outputs kept for parity with Stata, with a Notice recommending robust SEs; zero inflation refused; the 1.2.0 counts plot suppressed |
| 8 | Default values for conditional marginal effects | Mean and one SD either side; a covariate with two distinct values uses those values; extrapolation Notice for user-entered values only |
| 9 | Difference between conditional marginal effects | Included, with a delta-method SE |
| 10 | Turning point of a squared term | Included, with a delta-method SE, in monotone-link analyses; Notice in ordered and multinomial models |
| 11 | Negative binomial with non-integer outcomes | Refused |
| 12 | Timing of the two extensions | Both in 1.3.0, so 1.2.0 does not grow |

**Roadmap:**

- **1.2.0:** the diagnostics and plots plan, general elasticities (`eyex` and relatives) for any variable in any analysis, and the items Section 11 says it inherits.
- **1.3.0:** terms in the zero-inflation equation; interactions that vary across thresholds in the generalized ordered model, if the X1 test supports them.
- **Later:** three-way interactions.

## References

Verified this session (journal, volume, pages, or the source page):

- Ai, C. and E. C. Norton (2003). Interaction terms in logit and probit models. *Economics Letters* 80(1): 123–129. [IDEAS record](https://ideas.repec.org/a/eee/ecolet/v80y2003i1p123-129.html)
- Bellemare, M. F. and C. J. Wichman (2020). Elasticities and the inverse hyperbolic sine transformation. *Oxford Bulletin of Economics and Statistics* 82(1): 50–61.
- Aihounton, G. B. D. and A. Henningsen (2021). Units of measurement and the inverse hyperbolic sine transformation. *Econometrics Journal* 24(2): 334–351.
- Chen, J. and J. Roth (2024). Logs with zeros? Some problems and solutions. *Quarterly Journal of Economics* 139(2): 891–936.
- Mullahy, J. and E. C. Norton (2024). Why transform Y? The pitfalls of transformed regressions with a mass at zero. *Oxford Bulletin of Economics and Statistics* 86(2): 417–447.
- Mize, T. D. (2019). Best practices for estimating, interpreting, and presenting nonlinear interaction effects. *Sociological Science* 6(4): 81–117. [DOAJ record](https://doaj.org/article/9548906d8e5d4a0fbdbfd29311b45e92)
- Wilson, P. (2015). The misuse of the Vuong test for non-nested models to test for zero-inflation. *Economics Letters* 127: 51–53. [RePEc record](https://econpapers.repec.org/RePEc:eee:ecolet:v:127:y:2015:i:c:p:51-53)
- Williams, R. gologit2 and oglm troubleshooting FAQ (factor-variable support from version 3.2.8). [Source](https://academicweb.nd.edu/~rwilliam/gologit2/tsfaq.html)
- Stata, boxcox postestimation (smearing and back-transformed predictions). [Manual](https://www.stata.com/manuals/rboxcoxpostestimation.pdf)

To confirm in X0 (cited as far as I know, not yet checked against the source):

- Duan, N. (1983). Smearing estimate: a nonparametric retransformation method. *Journal of the American Statistical Association* 78(383): 605–610.
- Manning, W. G. (1998). The logged dependent variable, heteroscedasticity, and the retransformation problem. *Journal of Health Economics* 17(3): 283–295.
- Brant, R. (1990). Assessing proportionality in the proportional odds model for ordinal logistic regression. *Biometrics* 46(4): 1171–1178.
- Williams, R. (2006). Generalized ordered logit/partial proportional odds models for ordinal dependent variables. *Stata Journal* 6(1): 58–82.
- Croissant, Y. and G. Millo (2008). Panel data econometrics in R: the plm package. *Journal of Statistical Software* 27(2).
- Arel-Bundock, V., N. Greifer and A. Heiss (2024). How to interpret statistical models using marginaleffects for R and Python. *Journal of Statistical Software* 111(9).
- Stata manuals for the installed version: factor variables in [U] 11.4.3; [R] margins (including `atmeans` with product terms); [R] test for `testparm`; [R] nlcom; [XT] xtreg.
