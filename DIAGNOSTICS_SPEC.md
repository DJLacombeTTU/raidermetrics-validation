# DIAGNOSTICS_SPEC.md: diagnostic tests, plots and general elasticities (version 1.2.0)

Version 1.2.0 adds diagnostic tests, plots and general elasticities to the eleven analyses of the `raidermetrics` module, built on 1.1.0's term engine, with every existing output unchanged. The plan is [`RELEASE_1_2_PLAN.md`](RELEASE_1_2_PLAN.md), the owner's, approved on 2026-11-21 with all twelve of its decisions settled, and never edited here. This specification follows the plan. Where the plan and the released 1.1.0 code disagree, the specification says so and puts the choice to the owner in Section 17, "Decisions for Stop 1".

**Status: phase V0, the specification, written 2026-11-21; approved by the owner at Stop 1 (2026-11-21), with V0-A to V0-H and proposals 1 to 10 settled as recommended, the size rule of Section 11.4 changed, and CLAUDE.md's phase flow confirmed (Section 17). Released as 1.2.0 on 2026-11-26 (Sections 16.9 and 16.10). Version 1.2.1, metadata and documentation only, released on 2026-11-27 (Sections 16.11 to 16.13).** Branch `dev-1.2` from `main` at `ade5ab7` (`release-1.1.0`). Phases V0 to V8 (CLAUDE.md, "Version 1.2.0"); work folders `v<n>_work`, exploration files prefixed `v12_`, pipelines numbered from 87.

**Sources.**
- **The code** of 1.1.0, read at `af115b9` (the setup commit plus CLAUDE.md's rules 7 to 16; `git diff release-1.1.0 af115b9` touches only `.Rbuildignore`, `.gitattributes`, `.gitignore`, `CLAUDE.md` and `RELEASE_1_2_PLAN.md`). Every `file:line` is to that tree. Section 2 holds the inventory.
- **Measurements** (Section 9), run on 2026-11-21 with R 4.5.3 and jmvcore 2.7.35 from scripts in `%USERPROFILE%\Desktop\jamovi_dev\v0_work\`, outside the repository; the package was loaded read only with `pkgload::load_all()`.
- **No Stata and no jamovi in V0.** Every Stata behavior stated here is the plan's or is marked "V1 confirms" (Section 1.3, exception 1). Section 10 lists the questions V1 settles in Stata.

**Marking.** Every jamovi or R behavior relied on is marked **[verified: source]**, **[verified: test]** (a run made in V0), **[verified: docs]** or **[inferred]**.

---

## 1. Decisions and conventions

### 1.1 Settled by the owner in the plan (2026-11-14 and 2026-11-21)

The plan's decisions table (Plan, "Decisions for the owner") is settled in full; this specification implements it.

| # | Decision (as settled) | Where |
|---|---|---|
| 1 | Everything in one release, 1.2.0 | the whole specification |
| 2 | Companion plots: the Q-Q plot and the ROC curve | Sections 5.5, 5.6 |
| 3 | Normality: skewness and kurtosis, and Shapiro–Wilk only | Section 3.5 |
| 4 | Tobit heteroskedasticity: LR or Wald from an auxiliary heteroskedastic fit, validated against `intreg, het()` | Section 4.1 |
| 5 | Truncated regression: no Tobit-family tests unless V1 finds a Stata reference | Sections 4.1, 4.2, 10 |
| 6 | The Tobit normality test keeps its bootstrap p-value | Section 4.2 |
| 7 | 499 bootstrap replicates by default, revisited if V0 measures it as slow (it does not: Section 9.1) | Sections 4.2, 9.1 |
| 8 | Everything new off by default | Section 7 |
| 9 | User-written Stata references `tobcm` and `xtserial`, pinned by SHA-256 | Sections 10, 11 |
| 10 | No general elasticities with a log or IHS outcome; 1.1.0's tables instead | Section 6 |
| 11 | The margins plot in Linear and Panel Regression | Section 5.2 |
| 12 | The gate reruns every pipeline | Section 16 |

### 1.2 The invariance rule (Plan, "Principles")

With every new option off, every existing output is byte-identical to 1.1.0: every test, pipeline, syntax round trip and UI check. No tolerance class is expected, the R3 numerics class included; a difference stops the work (CLAUDE.md, "Version 1.2.0"; standing rule 8). The plan's means:
- **New computations only.** The grid engine, the elasticities and the tests call 1.1.0's code (the term engine's record, `te_design()`, `te_deriv()`, each analysis's `model$pred` and `model$slope`, the fits) and never modify it. Where an analysis's model object has to expose a per-row value it now averages (the elasticities, Section 6.3), the new function sits beside the old one; the averaging path is not touched.
- **No existing table gains a column or a row.** Where the plan would extend an existing table, the new values go in a new table (Section 17, V0-B, the ROC area).
- **The checks:** at the end of every phase with code, every existing pipeline output that loads the package, script 27 and `validation/74c_compare_results.R` are byte-identical to 1.1.0's (Plan, "Validation plan"); the comparison's expected differences are written down before it runs (rule 7 from 1.1.0): none. (Amended 2026-11-22 by the owner for the phases V2 to V5: Section 11.5. The gate reruns every pipeline.)

### 1.3 Conventions and exceptions

The specification follows CONVENTIONS.md, Sections 2 to 8. Exceptions and notes:
1. **CONVENTIONS 7, "an exploratory Stata do-file settles Stata's behavior before the spec is written".** As in 1.1.0 (INTERACTIONS_SPEC.md Section 1.3, exception 1), the plan puts Stata's behavior in V1, after this specification. Behaviors marked "V1 confirms" are the plan's or this specification's expectation. Any V1 finding that contradicts the specification stops with DECISION NEEDED, and only the owner's decision changes the specification. Reason: the plan's order, settled by the owner.
2. **CONVENTIONS 3, test statistics.** A diagnostic test reports its own statistic and reference distribution, as its literature and Stata define it (χ² for the LM, LR, CM, Hosmer–Lemeshow and Wald tests, F for RESET and Wooldridge's test, z for the link test's coefficients), not the analysis's t-or-z rule, which concerns coefficients. Each table's footnote names the distribution and its degrees of freedom (CONVENTIONS 3, last bullets).
3. **CONVENTIONS 4, weights.** Under probability weights a diagnostic is shown, shown blank with a footnote, or not offered, as Stata behaves (Plan, "Rules V1 settles"); Section 10 lists each case. Statistics that need a true likelihood (the LR heteroskedasticity test) follow CONVENTIONS 4 and are replaced by their Wald form.
4. **CONVENTIONS 5, messages.** Notes say what a statistic is and its limits, never a verdict (Plan, "Neutral messages"). Every proposed wording in Section 8 is for the owner at Stop 1, and V5's headless tests fix the final text (standing rule 3 applies to any later change).
5. **CONVENTIONS 6.4, R equivalent blocks.** Each analysis's README block gains the new items it can reproduce with base R and the packages it already uses (Section 11.6). The parametric bootstrap is reproduced with the same seed and draw order (Section 4.2), so the block matches exactly.
6. **CONVENTIONS 7, Monte Carlo pass condition.** The size and power studies (Section 11.4) keep CONVENTIONS 7's pass condition, agreement between the package and the R reference on every indicator. The rejection rates are reported against a binomial band, and a size outside it stops the phase with DECISION NEEDED (the owner, Stop 1, 2026-11-21; Section 11.4 gives the rule and its exception) (Plan, "Size and power checks", "confirms each rejects at about its nominal rate").

### 1.4 Three premises of the plan that the code does not bear out

The inventory (Section 2) confirms the plan's two findings and finds three more pre-existing or missing items. Each is put to the owner in Section 17.
1. **Fractional Regression has no functional-form tests.** The plan says it "already has Papke and Wooldridge's functional-form tests" (Plan, Section "5. Link test"). It has none: `jamovi/fracreg.r.yaml` holds Model Fit, Outcome Summary, Coefficients, Odds Ratios, the margins and 1.1.0's tables; the only mention of Papke and Wooldridge in `R/` is the estimator's citation (`R/fracreg_fit.R:5`); FRACTIONAL_SPEC.md:251 lists the RESET-type tests as out of scope, and RELEASE_1_0_PLAN.md item F4 deferred them **[verified: source]**. So no auxiliary regression duplicates the link test, and by the plan's own rule the link test applies (Section 4.6; Section 17, V0-A).
2. **Binary Regression already has the classification table and the AUC.** `classTable` (default false, `cutoff` 0.5) gives Stata's `estat classification` counts and percentages (`R/binreg_stats.R:41`), and `auc` (default false) adds the area under the ROC curve to Model Fit (`R/binreg_stats.R:60`, the Mann–Whitney form), both hidden under weights **[verified: source]**. What is new for binary models is the AUC's SE and interval, Hosmer–Lemeshow, the link test and the ROC curve (Section 4.3; Section 17, V0-B).
3. **The count models already have an Observed and Predicted Frequencies table** (`freqTable`, default false; `R/countreg_margins.R:55`), with its own cap: the smallest $k \ge 1$ at which at most 5% of the rows have $y \ge k$, never above $\max y$ or 20 (CD5, `R/countreg_margins.R:39-47`) **[verified: source]**. The plan's counts plot caps "near the 99th percentile". A plot with other bins would disagree with the table (Plan, "Plots": "a plot never disagrees with a table"; Section 5.4; Section 17, V0-C).

---

## 2. The inventory (Plan, V0)

### 2.1 What exists, per analysis

From the `.a.yaml`, `.r.yaml`, `.b.R` files and the estimators **[verified: source]**. The full table, with every compute and populate location, is in `v0_work\inventory.md`; the items 1.2.0 touches are here. "1.1.0 tables" are, in every analysis, Conditional Marginal Effects (`cme`), Differences Between Conditional Effects (`cmeDiff`), Turning Points (`turningPoints`), Tests of Model Terms (`termTests`, not in Multinomial) and Tests of Each Variable (`varTests`), all default false (`R/terms_effects.R:472-703`, `R/terms_layer.R:209-456`).

| Analysis | Tests (option = default; code) | Plots | Margins (default) | Fit statistics (Model Fit) |
|---|---|---|---|---|
| Linear | none | `residPlot` = false (`ols.r.yaml:95`; `R/ols.b.R:199-217`) | `ame`, `mem`, `predMargins` = false (`R/ols_fit.R:223`); log outcome: Percentage Effects; IHS outcome: Elasticities and Units Check (`R/terms_outcome.R:123-266`) | N, R², adjusted R², root MSE, Wald F, clusters (`R/ols_fit.R:195-205`) |
| Binary | none (separation by rejection) | none | `ame` = true, `mem`, `predMargins` = false (`R/binreg_margins.R:29`); `classTable` = false, `cutoff` = 0.5 (`R/binreg_stats.R:41`) | N, ℓ, McFadden R², LR or Wald χ², AIC, BIC, AUC (`auc` = false; `R/binreg_stats.R:60`) |
| Ordered | `brant` = false: Brant Test (logit, model-based, unweighted; `R/ordreg_tests.R:61`); the proportional-odds constraints test with Vary (`R/ordreg_tests.R:148`) | none | `ame` = true, `mem`, `predMargins` = false (`R/ordreg_margins.R:204`) | N, ℓ, pseudo-R², χ², AIC, BIC |
| Multinomial | `predTests` = true (`R/mnreg_tests.R:81`); `combineTests` = false (`R/mnreg_tests.R:157`) | none | `ame` = true, `mem`, `predMargins` = false (`R/mnreg_margins.R:45-52`) | N, ℓ, pseudo-R², χ², AIC, BIC |
| Fractional | **none** (Section 1.4, item 1) | none | `ame` = true, `mem`, `predMargins` = false | N, log pseudolikelihood, deviance R², Wald χ²; Outcome Summary (`outcomeSummary` = true) |
| Poisson | `gof` = **true**: Goodness of Fit (`R/countreg_fit.R:331-345`); Zero Inflation (`ziTable` = true, with `zeroInflated`) | none | `irr` = true, `ame` = true, `mem`, `predMargins` = false; `freqTable` = false (`R/countreg_margins.R:55`; ZI `R/countreg_zi.R:431`) | N, ℓ, McFadden R², AIC, BIC, χ²; Outcome Summary |
| Negative binomial | Overdispersion Test (always; blank unless model-based and unweighted; `R/countreg_fit.R:334-347`); Zero Inflation | none | as Poisson, with Dispersion (always) | as Poisson |
| Tobit | none | none | `meXb`, `meYstar`, `meE`, `mePr` = false, `meType` = ame (`R/limreg_margins.R:167`); Comparison of Marginal Effects; `predMargins` = false | N, ℓ, AIC, BIC, LR or Wald χ²; Censoring Summary; Scale |
| Truncated | none | none | `meXb`, `meE`, `mePr`; as Tobit | as Tobit; Outcome Summary |
| Interval | none | none | as Tobit, with `meLowerOn`, `meLower`, `meUpperOn`, `meUpper` | as Tobit; Brackets; Bound Summary |
| Panel | `specTests` = **true**: F test of the unit effects, Breusch–Pagan LM (RE), Mundlak, Hausman (`hausman` = false), the robust Mundlak (`R/panelreg_layer.R:400-466`) | none | `ame`, `mem`, `predMargins` = false (`R/panelreg_fit.R:513`); log and IHS outcome tables as Linear | N, R² (within, between, overall), F or Wald χ²; Panel Summary; Variance Components |

**Only one plot exists in the module,** Linear Regression's `residPlot`. No analysis has a link test, RESET, heteroskedasticity, VIF, normality, Hosmer–Lemeshow or serial-correlation test **[verified: source]**.

### 2.2 The plan's first finding: the residuals-versus-fitted plot

Confirmed **[verified: source]**:
- **Option** `residPlot`, Bool, default false, "Residuals vs fitted plot" (`jamovi/ols.a.yaml:129-134`); a CheckBox outside any CollapseBox (`jamovi/ols.u.yaml:123-124`).
- **Result** an Image "Residuals vs Fitted", 500 × 400, `renderFun: .residPlot`, `requiresData: false`, `visible: (residPlot)`, `clearWith` dep, depTransform, covs, modelTerms, transforms, factors, seType, cluster, weights (`jamovi/ols.r.yaml:95-112`). `.init()` does not size it; the size is the YAML's.
- **State** `list(fitted, residuals)` from `ols_fit()` (`R/ols.b.R:199-203`): `qr.fitted`/`qr.resid` unweighted, `X1 %*% b` and `y - fitted` weighted (`R/ols_fit.R:129-135`), on the transformed scale with a log or IHS outcome.
- **Render** `(image, ...)`: base `graphics::plot()` of the residuals on the fitted values, `pch = 19`, `cex = 0.5`, `las = 1`, `bty = "l"`, points `#2A6EBB` at alpha 0.5, a dashed grey40 line at 0; translated axis labels; no title; nothing read from jamovi's theme (`R/ols.b.R:205-217`).

1.2.0 leaves it where it is (Plan, "Companion plots") and adds the Q-Q plot beside the new normality tests (Section 5.5). It also shows the gap the theme check addresses (Section 5.8): the existing plot ignores the theme.

### 2.3 The plan's second finding: Poisson's Goodness of Fit table

Confirmed, and nothing is missing **[verified: source]**:
- **Option** `gof`, default **true**, "Goodness of fit (deviance and Pearson)" (`jamovi/poissonreg.a.yaml:242`); Poisson only (`nbreg` has no such option or table; NB2's deviance and Pearson are NA, `R/countreg_fit.R:342-345`).
- **Table** `gof` (`jamovi/poissonreg.r.yaml:153-174`): Statistic ("Deviance", "Pearson χ²"), Value, df, Value/df, p. Hidden with zero inflation, with the INFO `gof_zero_inflated`.
- **Computation** (`R/countreg_fit.R:331-345`): $\mu_i = e^{x_i'b + \text{off}_i}$, $D = 2\sum_i w_i [y_i \ln(y_i/\mu_i) - (y_i - \mu_i)]$ (the first term 0 at $y_i = 0$), $X^2 = \sum_i w_i (y_i - \mu_i)^2/\mu_i$, df $= n - k$ ($n$ the estimation rows, $k$ the identified columns, intercept included), $p$ the upper χ²(df) tail of each. Independent of the SE type; blank under weights, with "Not shown with probability weights: the statistics need a true likelihood." (CD4).
- **Against `estat gof`.** `estat gof` returns `r(chi2_d)`, `r(p_d)`, `r(chi2_p)`, `r(p_p)` and `r(df)`: the same two statistics, df and p-values. Do-file 46 posts all five for every unweighted Poisson case (`validation/46_stata_count_reference.do:303-307`), and `tests/testthat/test-countreg-parity.R:88-104` compares the module's deviance, Pearson statistic, both p-values and df with them under the decision rule (COUNT_SPEC.md:270: within $9.1 \times 10^{-15}$). The module's Value/df column has no `estat gof` counterpart; it is the ratio of two compared values.
- **A non-integer outcome.** The table is computed and shown; the deviance formula accepts a non-integer $y$. The INFO `dep_not_integer` (1.1.0's wording, `R/countreg_layer.R:723-727`) says the goodness-of-fit tests assume counts. No reference covers `estat gof` on a non-integer outcome (pipeline 80's `ynonint` case posts no `estat gof`), so V1 adds one (Section 10, Q-P1). Only the frequency table is withheld for such an outcome (`R/countreg_fit.R:304`).

**For V1:** the `estat gof` reference on a non-integer outcome. If it agrees, nothing changes; if it does not, DECISION NEEDED.

### 2.4 What 1.2.0 adds, per analysis

| Analysis | Tests | Plots | Elasticities |
|---|---|---|---|
| Linear | Breusch–Pagan (fitted or regressors), White, VIF, RESET, normality (skewness–kurtosis, Shapiro–Wilk) | Q-Q; margins; effect | eyex, dyex, eydx of E(y) (none with a log or IHS outcome) |
| Binary | ROC area SE and interval (V0-B), Hosmer–Lemeshow, link test | ROC curve; margins; effect | of Pr(y = 1) |
| Ordered | link test, if V1 confirms `linktest` after `ologit` and `oprobit` | margins (curve per category); effect | of each category's probability |
| Multinomial | none (IIA out of scope) | margins (curve per category); effect | of each category's probability |
| Fractional | link test (V0-A) | margins; effect | of E(y) |
| Poisson | link test; goodness of fit unchanged | counts (V0-C); margins; effect (ZIP too) | of E(y) (ZIP: of $(1-\pi)\mu$) |
| Negative binomial | link test | counts; margins; effect (ZINB too) | as Poisson |
| Tobit | heteroskedasticity (LR or Wald), normality (CM, bootstrap p), link test | margins (per statistic); effect | of each statistic ticked |
| Truncated | link test (no Tobit-family tests: decision 5) | margins; effect | of each statistic |
| Interval | heteroskedasticity, normality (V0-D), link test | margins; effect | of each statistic |
| Panel | Wooldridge's serial correlation (in Specification Tests' options) | margins (not under first differences, V0-E); effect | (V0-E for first differences) |

Not for zero inflation's inflation equation, ordered regression's Brant or constraints test, or Multinomial's existing tests: they are unchanged.

---

## 3. Linear Regression diagnostics

A new collapsible **Diagnostics** section (Plan, "Interface"). Notation as INTERACTIONS_SPEC.md Section 3: $X$ the $n \times p$ identified columns (intercept first), $\hat e_i$ the OLS residuals of the model fitted (the transformed outcome with a log or IHS outcome, Plan, "A transformed outcome"), $\hat y_i$ the fitted values, $w_i$ the weights. Every auxiliary regression is OLS by QR with `lm()`'s pivoting tolerance, as `collinear_columns()` uses (`R/ols_design.R:258-264`); an auxiliary column found collinear is dropped and the df counts the identified columns (Plan, "Edge cases": "Omitted columns left out, as Stata does; df adjusted"). **The tests describe the fit, not the variance estimator:** none changes with the SE type (Plan; confirmed in V1, Q-L2: Stata's values are the classical fit's wherever it computes them). **Availability (V1-A, Q-L1):** Breusch–Pagan and White are shown under classical and every heteroskedasticity-robust SE type (HC1, HC3), and blank with the footnote `diag_cluster` under clustered SEs; under probability weights Breusch–Pagan, White and both normality rows are blank with `diag_weights` (Stata refuses them), while VIF and RESET are computed with the weights as Stata computes them (each auxiliary regression weighted; RESET's refit weighted, its F the robust Wald F with the weights' HC1 variance). Stata refuses `estat hettest` after `vce(robust)` and `estat imtest` after `vce(cluster)`; showing them under robust SEs is a departure, recorded in the README (CONVENTIONS 2.3).

### 3.1 Breusch–Pagan, Koenker's LM form

$$\hat e_i^2 = a_0 + z_i'a + u_i, \qquad \text{LM} = n R^2_{\text{aux}} \sim \chi^2(q),$$
with $z_i = \hat y_i$ (the default, `bpVars = fitted`, $q = 1$) or $z_i$ the identified non-intercept columns of $X$ (`bpVars = rhs`, $q$ their number after the auxiliary regression's own collinearity check). Stata: `estat hettest, iid` and `estat hettest, rhs iid` (Koenker 1981's $nR^2$, which does not assume normal errors). R: `lmtest::bptest(studentize = TRUE)` with the matching right-hand side, and by hand.

### 3.2 White's test

The auxiliary regressors are the identified non-intercept columns of $X$, their squares and their pairwise products, with duplicates removed before the regression (the square of an indicator is the indicator; the square of $x$ when $x^2$ is already a column of $X$ duplicates the product $x \cdot x$) and collinear columns dropped by the QR step:
$$\hat e_i^2 = a_0 + \tilde z_i'a + u_i, \qquad \text{LM} = n R^2_{\text{aux}} \sim \chi^2(\operatorname{rank}(\tilde Z)).$$
Stata: `estat imtest, white`; R: by hand. **V1 confirms** that Stata drops the same columns and gives the same df with $x$, $x^2$ and $x \cdot z$ in the model and with factor indicators (Q-L4).

### 3.3 Variance inflation factors

For each identified non-intercept column $j$: $R^2_j$ from the OLS regression of column $j$ on the other identified columns (intercept included), $\text{VIF}_j = 1/(1 - R^2_j)$, and $1/\text{VIF}_j$. Factor levels are their indicator columns; products, squares and transformed columns are columns like any other. The mean VIF is the last row. Stata: `estat vif`; R: by hand from the auxiliary $R^2$s. A model with one non-intercept column has VIF 1 (Plan, "Edge cases"). **Weights:** V1 confirms whether `estat vif` uses them (Q-L1). The terms footnote (Plan, "Terms in the VIF table"; Section 8) is shown when the model has a product, square or a factor-by-covariate term.

### 3.4 Ramsey's RESET

With $\hat y$ standardized to mean 0 and SD 1 before its powers are taken (the test is invariant to an affine change of $\hat y$, since $1$ and $\hat y$ lie in the span of $X$; standardizing avoids overflow at $10^8$ scales, edge row D16):
$$y = Xb + c_2 \tilde y^2 + c_3 \tilde y^3 + c_4 \tilde y^4 + u, \qquad F = \frac{(\text{RSS}_r - \text{RSS}_u)/q}{\text{RSS}_u/(n - p - q)} \sim F(q, n - p - q),$$
$q = 3$ less any power dropped as collinear. Stata: `estat ovtest`; R: `lmtest::resettest(power = 2:4, type = "fitted")`. **V1 confirms** whether `estat ovtest` standardizes, and that its F ignores robust and clustered SEs and how it handles weights (Q-L2, Q-L1).

### 3.5 Normality of the residuals (decision 3)

Two rows, on the residuals $\hat e$ (unweighted; weights per Q-L1):
- **Skewness and kurtosis** (D'Agostino, Belanger and D'Agostino 1990, with Royston's 1991 adjustment): $\sqrt{b_1} = m_3/m_2^{3/2}$, $b_2 = m_4/m_2^2$, $m_r = \frac1n\sum_i(\hat e_i - \bar e)^r$. $Z_1$ is D'Agostino's normalizing transformation of $\sqrt{b_1}$ and $Z_2$ Anscombe and Glynn's of $b_2$; the joint statistic is $Z_1^2 + Z_2^2$ with Royston's adjustment, χ²(2). The table shows the two $p$-values and the adjusted joint χ² and $p$, as `sktest` does. **The exact formulas, including Royston's adjustment, are transcribed in V1 from [R] sktest, "Methods and formulas", and checked against `sktest`** (Q-L3); this specification fixes only the statistic's identity.
- **Shapiro–Wilk** W, its normalizing $z$ and $p$ (Royston 1992 and 1995, the algorithm of R's `shapiro.test`). Stata: `swilk`. **Range (V1-B, Q-L3):** computed for every $n \ge 3$, as Stata computes it; outside $4 \le n \le 2000$, the range Stata names for the normal approximation, the footnote `sw_range` says so. R's `shapiro.test()` stops at 5,000, so pipeline 87's case above 5,000 rows has a by-hand Royston reference. The bundled OLS data have $n = 2000$, at the limit. **At $n = 3$ the p-value is the exact one,** $p = \frac{6}{\pi}\left(\arcsin\sqrt{W} - \arcsin\sqrt{3/4}\right)$, as `shapiro.test()` computes it; Stata's `swilk` approximates the arcsine by a polynomial and differs by about $1.2 \times 10^{-5}$ relative (pipeline 87's `x_sw`, reported). A departure from Stata, recorded in the README (the owner, 2026-11-21).
- **The skewness and kurtosis row** is blank for $n < 8$, with the footnote `sk_range` (Stata's `sktest` gives missing values there, Q-L3). The exact formulas, transcribed from `sktest.ado` 3.2.0, are in Section 10.1, Q-L3. *Note (Q0 of 1.4.1, 2026-12-05): the copying audit of 2026-12-05 found that the code this statement describes followed Stata's code. 1.4.1 removes it, and phase Q1 rewrites the function from the published method alone, without reading the old code or Stata's (PATCH_1_4_1_SPEC.md and PATCH_1_4_1_INTERFACE.md). The statement records what V1 did and is not rewritten.*
- *Note (Q2 of 1.4.1, 2026-12-05; the owner's decision on Q2's Part 2): **a departure from Stata where a probability falls below 2.2251e-308.** Stata's `exp()` and `normal()` return 0 below the smallest normal double, 2.2251e-308: Q2's probe gave `exp(-721.8)` = 0 and `normal(-38)` = 0, while `invnormal()` accepted subnormal inputs and `invnormal(0)` is missing. R's `exp()` and `pnorm()` return subnormal numbers down to 4.9e-324. There are two bands:*
  - *The adjusted joint χ² and its p. Royston's Z_c is −Φ⁻¹(exp(−K²/2)). When 1416.79 < K² ≤ 1489.05, `sktest` shows "." for both, and the module shows the computed values. On Q2's input with two symmetric outliers at n = 2,600, the module shows χ² 1127.11 and p 1.78e-245.*
  - *A single p-value of the skewness or of the kurtosis. When 37.52 < |Z| ≤ 38.46, `sktest` gives 0, and the module a subnormal number. jamovi shows both as "< .001", and they agree under the decision rule.*

  *Beyond the bands the module and `sktest` agree, the blanks included. **The module's values are the mathematically correct ones.** The departure was already in 1.4.0, which gives the same cells and blanks on Q2's three inputs: 1.4.1's behavior is class B against 1.4.0. A test that fixes it is added in Q3 (PATCH_1_4_1_SPEC.md, Section 5.4).*

### 3.6 Results and options

| Option | Type | Default | Notes |
|---|---|---|---|
| `bpTest` | Bool | false | Breusch–Pagan |
| `bpVars` | List: `fitted`, `rhs` | `fitted` | enabled with `bpTest` |
| `whiteTest` | Bool | false | |
| `vif` | Bool | false | |
| `reset` | Bool | false | |
| `normTests` | Bool | false | both rows |
| `qqPlot` | Bool | false | Section 5.5 |

**Tables** (each hidden when its checkbox is off; CONVENTIONS 5 for an empty table):
- **Heteroskedasticity Tests** (`hetTests`): rows Breusch–Pagan, White; columns Test, χ², df, p. Footnotes: the auxiliary variables ("Breusch–Pagan on the fitted values." / "... on the predictors."), "LM form, n R² of the squared residuals: it does not assume normal errors.", and the plan's note (Section 8).
- **Variance Inflation Factors** (`vifTable`): Term, VIF, 1/VIF; last row "Mean VIF". Footnotes: the plan's VIF note; the terms note when it applies.
- **RESET** (`resetTable`): one row; F, df1, df2, p. Footnote: "Powers 2 to 4 of the fitted values added to the model." and the plan's note.
- **Normality of the Residuals** (`normTable`): rows "Skewness and kurtosis" (columns p skewness, p kurtosis, χ², df, p) and "Shapiro–Wilk" (W, z, p); two tables if one table's columns would be mostly blank (V5 decides by layout, within the decision budget). Footnotes: the plan's note; the transformed-outcome note when `depTransform` is not none.

**clearWith** (every table): the analysis's model list (dep, depTransform, covs, modelTerms, transforms, factors, weights) plus its own option (`bpVars` for Heteroskedasticity Tests). Heteroskedasticity Tests also lists `seType`, since clustered SEs blank its rows (V1-A); the others do not list `seType`, `cluster` or `ciWidth`, which change none of their values (CLAUDE.md, "YAML", clearWith; Q-L2).

**Failure behavior** (standing rule 9; the exact-fit rule):
- **Exact fit** (N1's rule, the shared WARNING `exact_fit`): every residual-based test and the Q-Q plot are blank, with the footnote `diag_exact_fit` (Section 8). VIF still reports (it does not use residuals).
- **Intercept-only model:** Breusch–Pagan on regressors, White, VIF and RESET need a regressor: blank with `diag_no_regressors`; Breusch–Pagan on the fitted values is blank too (constant fitted values); normality reports.
- An auxiliary regression that cannot be computed blanks its own row with a footnote, never the analysis.

---

## 4. Tests for the other models

### 4.1 Tobit and interval regression: heteroskedasticity (decisions 4, 5)

The heteroskedastic model replaces $\sigma$ by
$$\sigma_i = \exp(s + z_i'\gamma),$$
$z_i$ the identified non-intercept columns of $X$, products and transformed columns included (Plan). It is fitted by Newton's method in $(b, s, \gamma)$ from $(\hat b, \hat s, 0)$, with the same rows, limits, weights and convergence rule as the analysis (`ml_newton()`), as an auxiliary fit: never offered as an estimator (decision 4).
- **Model-based SEs, no weights:** $\text{LR} = 2(\ell_{\text{het}} - \ell) \sim \chi^2(q)$, $q$ the identified columns of $z$.
- **Robust or clustered SEs, or weights:** Wald $W = \hat\gamma'\hat V_{\gamma\gamma}^{-1}\hat\gamma \sim \chi^2(q)$, $\hat V$ the heteroskedastic fit's own robust or clustered variance with Stata's multipliers $n/(n-1)$ and $G/(G-1)$ (CONVENTIONS 3, 4).
- **Reference:** Stata's `intreg` with `het()` given the same factor-variable list, censored rows as open intervals, at tight tolerances (rule 5 from 1.1.0); `lrtest` against the homoskedastic `intreg`, `test` on the `lnsigma` equation for the Wald form. R: the heteroskedastic likelihood by hand (Newton), independent of the module.
- **Coverage:** Tobit and interval regression. Truncated regression: none (decision 5 (b)); V1 records whether any Stata reference exists (Q-T3), and if one does, DECISION NEEDED.
- **Table** "Heteroskedasticity Test" (`hetTest`), one row: Test ("Likelihood ratio" or "Wald"), χ², df, p. Footnote: "Against σ varying with the predictors, σᵢ = σ exp(zᵢ′γ). Unlike linear regression, Tobit estimates are inconsistent when σ is not constant." (Section 8).
- **Failure:** a heteroskedastic fit that does not converge, or that the existence rules reject, blanks the row with the footnote `het_fit_failed`; the Tobit results stand (standing rule 9). No regressor: blank with `diag_no_regressors`.
- **Option** `hetTest` (Bool, false). **clearWith:** the analysis's model list (with the limits and bounds), `seType`, `cluster`, `weights`, `hetTest`.

### 4.2 Tobit and interval regression: normality, the conditional-moment test (decisions 5, 6, 7)

**The statistic** (Pagan and Vella 1989; Skeels and Vella 1999). For row $i$ with $\mu_i = x_i'\hat b$, $\hat\sigma$, and its observation interval $[l_i, u_i]$ (a point when $l_i = u_i$; open ends infinite), $z_{li} = (l_i - \mu_i)/\hat\sigma$, $z_{ui} = (u_i - \mu_i)/\hat\sigma$, $P_i = \Phi(z_{ui}) - \Phi(z_{li})$, the third- and fourth-moment contributions are
$$m_{3i} = \begin{cases} v_i^3 \\ \dfrac{(z_{li}^2 + 2)\phi(z_{li}) - (z_{ui}^2 + 2)\phi(z_{ui})}{P_i} \end{cases} \quad m_{4i} = \begin{cases} v_i^4 - 3 & \text{a point, } v_i = (y_i - \mu_i)/\hat\sigma \\ \dfrac{(z_{li}^3 + 3z_{li})\phi(z_{li}) - (z_{ui}^3 + 3z_{ui})\phi(z_{ui})}{P_i} & \text{an interval} \end{cases}$$
with the terms of an infinite bound 0. For Tobit, a row at or below the lower limit $a$ is the interval $(-\infty, a]$, so $m_{3i} = -(z^2 + 2)\lambda$ and $m_{4i} = -(z^3 + 3z)\lambda$ with $z = (a - \mu_i)/\hat\sigma$, $\lambda = \phi(z)/\Phi(z)$. With $G = [S, m_3, m_4]$, $S$ the rows' scores in $(b, \ln\sigma)$ at the estimate (`limreg_eval()$S`, `R/limreg_ml.R:77-86`),
$$\text{CM} = \mathbf 1'G(G'G)^{-1}G'\mathbf 1 = n R^2_{\text{u}},$$
the uncentered $nR^2$ of the regression of 1 on $G$, asymptotically χ²(2). **[verified: test]**: the prototype (Section 9.1) gives CM on the bundled 401(k) data; V1 matches it to Stata.

**The p-value: a parametric bootstrap** (Drukker 2002; decision 6). For $r = 1, \ldots, B$: draw $y^*_i = \mu_i + \hat\sigma e_{ri}$, $e_{ri}$ standard normal, map each draw to the row's observation (Tobit: censored at the limits; interval: Section 17, V0-D), refit by the analysis's own Newton fit from $(\hat b, \hat s)$, and compute $\text{CM}^*_r$. Then
$$p = \frac{1 + \#\{r : \text{CM}^*_r \ge \text{CM}\}}{B_{\text{ok}} + 1},$$
$B_{\text{ok}}$ the replicates whose refit converged (V1-D, settled 2026-11-21: `tobcm` reports bootstrap critical values, not a p-value, Q-T2, so this usual Monte Carlo p-value is used; it is never 0).
- **The Stata references (V1-C):** `tobcm` does not run after Stata 19's `tobit` (`r(109)`); it runs after `version 12: tobit …, ll(0)`, for left-censoring at 0 only. The references are computed in the do-file: the statistic from the fit's analytic scores in $(b, \ln\sigma)$ and the moment contributions (agreeing with `tobcm` within $4 \times 10^{-15}$, Q-T2), and the bootstrap of pipeline 88d at tight tolerance. `tobcm` stays pinned (Section 10.0) as a cross-check of the statistic, after `version 12: tobit …, ll(0)`.
- **Replicates and seed:** `cmReps` (Integer, default 499, decision 7; min 99, max 9999) and `cmSeed` (Integer, default 12345). The draws are specified exactly so that the R reference reproduces them: `set.seed(cmSeed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")`, then for $r = 1, \ldots, B$ one `rnorm(n)` in row order. The module saves the caller's RNG kind and `.Random.seed` and restores them on exit, so a syntax-mode call does not change the user's random stream.
- **Failed replicates** are counted and reported in a footnote. **If more than 5% fail, the p-value is blank** (Plan, "Edge cases": "above a share fixed in V0"; Section 17, V0-F).
- **A draw beyond a closed end bracket** (bracket mode, the lowest bracket closed below or the highest closed above) becomes an open-ended interval, $(-\infty, c_1]$ or $[c_m, \infty)$: the grid is the cut points with open cells beyond its ends, as with two bound variables (the owner, 2026-11-22, accepting V3's choice 1; Section 16.2). No Stata reference covers this case: the bundled data's end brackets are open, so pipelines 88 and 88d never meet it.
- **No asymptotic p-value** is shown: it rejects far too often at ordinary n (Skeels and Vella 1999; Plan). The statistic, B, the failures and the bootstrap p are shown.
- **Under clustered SEs** the row is blank with the footnote `cm_cluster`: the bootstrap draws rows independently, which a clustered design denies (Section 17.2, item 1). Under robust SEs it is shown (the test does not use the variance estimator). **Under weights** V1 decides (Q-T2: `tobcm` takes none, then blank with `diag_weights`).
- **Coverage:** Tobit; interval regression as V0-D; not truncated (decision 5).
- **Table** "Normality Test" (`cmTest`): Test ("Conditional moment: skewness and kurtosis"), CM, B, p (bootstrap). Footnote: "Third and fourth moments of the errors against the normal model. The p-value is from a parametric bootstrap with {B} replicates (seed {seed}); the asymptotic χ² p-value rejects too often in samples of ordinary size." and "Unlike linear regression, Tobit estimates are inconsistent when the errors are not normal."
- **Options** `cmTest` (Bool, false), `cmReps`, `cmSeed` (enabled with `cmTest`). **clearWith:** the model list, `weights`, `seType` (the cluster rule), `cmTest`, `cmReps`, `cmSeed`. Not `ciWidth`. Changing any other option does not rerun the bootstrap (Plan, "Recomputation").

### 4.3 Binary regression: ROC area, Hosmer–Lemeshow, ROC curve

**Existing and unchanged** (Section 1.4, item 2): the Classification table and statistics (`classTable`, `cutoff`) and the AUC column of Model Fit (`auc`).

**The ROC area's SE and interval** (Section 17, V0-B, recommended (a)): a new table "Area Under the ROC Curve" (`rocArea`), from a new option `rocArea` (Bool, false): Area, SE, Lower, Upper; footnote rows count events and non-events. With $\hat p$ the fitted probabilities, $n_1$ events and $n_0$ non-events, the area is the existing Mann–Whitney form (ties counted $\frac12$). DeLong, DeLong and Clarke-Pearson's (1988) variance: $V_{10,i} = \frac1{n_0}\sum_{j: y_j = 0} \psi(\hat p_i, \hat p_j)$ for each event $i$, $V_{01,j} = \frac1{n_1}\sum_{i: y_i = 1}\psi(\hat p_i, \hat p_j)$ for each non-event $j$, $\psi(a, b) = 1$ if $a > b$, $\frac12$ if equal, 0 otherwise;
$$\widehat{\operatorname{Var}}(\text{AUC}) = \frac{s^2_{10}}{n_1} + \frac{s^2_{01}}{n_0},$$
$s^2$ the sample variances ($n - 1$ divisor). Interval: AUC $\pm z_{1-\alpha/2}\,\text{SE}$ at the analysis's confidence level. Stata: `roctab ybin phat, detail` (its default SE is DeLong's; the interval "asymptotic normal"; V1 confirms both, and whether `roctab` clips the interval at 1, Q-B2). Hidden under weights, as the AUC is.

**Hosmer–Lemeshow** (Hosmer and Lemeshow 1980): rows sorted by $\hat p$, split into $G$ groups (`hlGroups`, Integer, default 10, min 3, max 100) at the quantiles of $\hat p$, tied predictions kept in one group, as `estat gof, group(G)` forms them (V1 transcribes Stata's grouping rule exactly, Q-B1). For group $g$ with $n_g$ rows, $O_g$ observed and $E_g = \sum_{i \in g}\hat p_i$ expected events, *Note (Q0 of 1.4.1, 2026-12-05): the copying audit of 2026-12-05 found that the code this statement describes followed Stata's code. 1.4.1 removes it, and phase Q1 rewrites the function from the published method alone, without reading the old code or Stata's (PATCH_1_4_1_SPEC.md and PATCH_1_4_1_INTERFACE.md). The statement records what V1 did and is not rewritten.*
$$\text{HL} = \sum_g \frac{(O_g - E_g)^2}{E_g(1 - E_g/n_g)} \sim \chi^2(G' - 2),$$
$G'$ the groups formed. Tables: "Hosmer–Lemeshow Test" (`hlTest`: χ², df, p, groups) and "Hosmer–Lemeshow Groups" (`hlGroupsTable`, a checkbox `hlTable`, false: group, upper cutoff of $\hat p$, observed and expected events and non-events, total; Stata's `estat gof, group(G) table`). Footnote: "The result depends on the number of groups, and the test has low power: a large p-value is weak evidence of fit." Fewer than three groups formed: blank with `hl_few_groups`. Under weights: as Stata behaves (Q-B1); expected: blank with `diag_weights`, if V1 finds that `estat gof` refuses probability weights **[inferred]**.

**The ROC curve** (Section 5.6) and **the link test** (Section 4.6).

**clearWith:** the model list; `rocArea` adds `ciWidth`; `hlTest` and `hlTable` add `hlGroups`. Logit and probit only; not fractional (Plan).

### 4.4 Panel regression: Wooldridge's test for serial correlation

For each unit, with the time step $\delta$ the analysis infers (PANEL_SPEC), $\Delta v_{it} = v_{it} - v_{i,t-\delta}$ where both rows exist. First, OLS without an intercept of $\Delta y_{it}$ on $\Delta X_{it}$, $X$ the identified non-intercept columns of the pooled design (time dummies included when `timeEffects`, product columns differenced as 1.1.0 differences them: the difference of the product, `R/panelreg_fit.R:271`; a column with zero differences everywhere is omitted). Its residuals $\hat\varepsilon_{it}$. Second, OLS without an intercept of $\hat\varepsilon_{it}$ on $\hat\varepsilon_{i,t-\delta}$, over the rows where both exist (a unit needs three consecutive times), with the cluster-robust variance by unit (Stata's regress multiplier, $\frac{G}{G-1}\frac{N-1}{N-k}$). With $\hat\rho$ and its SE,
$$F = \left(\frac{\hat\rho + 0.5}{\text{SE}(\hat\rho)}\right)^2 \sim F(1, G - 1),$$
$G$ the units in the second regression (Wooldridge 2010, Section 10.6.3; Drukker 2003). Reference: `xtserial` (user-written, pinned, decision 9), and in the do-file by `regress D.y D.(x), noconstant` and `regress e L.e, noconstant cluster(unit)`; R: `plm::pwfdtest()` and by hand. **V1 confirms** `xtserial`'s regressions (intercept or not, the first stage's SEs), its handling of time dummies given as variables, of gaps and of the time step, and that it has no weights (Q-PN1).
- **Shown whatever the estimator** (it tests the idiosyncratic errors), as a row of Specification Tests: "Wooldridge test: no serial correlation", F, df1, df2, p. Note: "Tests the idiosyncratic errors for first-order serial correlation. Cluster-robust standard errors, the default, are valid whether or not there is serial correlation."
- **Option** `serialTest` (Bool, false), under the Specification Tests options (Plan, "Placement"). `specTests` must be on for the table to show (its existing visibility); with `specTests` off the row is not computed. **clearWith:** `specTests` already lists the model options; it gains `serialTest`. The existing rows' values do not depend on `serialTest`, so a 1.1.0 table is byte-identical with it off (the row is not added).
- **Failure:** fewer than 2 units with three consecutive times: blank, with the footnote `serial_few_units` naming the units used; units without three consecutive times drop out, counted in the footnote. **Weights:** disabled (blank with `diag_weights`) if V1 confirms `xtserial` has none.

### 4.5 Poisson regression: goodness of fit (confirmation)

Section 2.3: nothing missing; V1 adds the non-integer reference (Q-P1). No option, table or wording changes.

### 4.6 The link test (Pregibon 1980)

With $\hat\eta_i = x_i'\hat b + \text{off}_i$ the linear prediction **including** any offset or log exposure (Stata's `predict, xb`, which `linktest` uses; Q-K2), refit the same model on $[1, \hat\eta, \hat\eta^2]$ with the same rows, weights, SE type, cluster and limits, **with no offset or exposure in the refit**, and for NB2 the dispersion re-estimated (V1-F (a), settled 2026-11-21). Report the coefficients of $\hat\eta$ (`_hat`) and $\hat\eta^2$ (`_hatsq`) with SE, z, p; the test is the `_hatsq` row.
- **The Stata reference (V1-F, V1-G):** `linktest` carries the weights but not the SE type, limits or exposure (Q-K1), so the reference is `linktest, <the analysis's vce() and limits typed>`, which is the refit above. After `fracreg` (`r(131)`) and `intreg` (`r(198)`) `linktest` refuses, and the reference is that refit written in the do-file (`fracreg logit y _hat _hatsq, vce(…)`; `intreg lo hi _hat _hatsq, …`). The README says that Stata's default `linktest` refits with model-based SEs after `vce(robust)` and without the limits after `tobit` and `truncreg`.
- **Analyses:** binary, fractional (V0-A, V1-G), Poisson, negative binomial, Tobit, truncated, interval (V1-G), and ordered logit and probit (confirmed in V1, Q-K3), whose refit keeps its thresholds. Not multinomial, zero inflation or panel (Plan).
- **Not the generalized ordered model** (Vary across thresholds; the owner, 2026-11-22, accepting V3's choice 2): with thresholds that vary there is no single linear predictor to refit on. When the link test is ticked there, V5 shows the INFO `link_vary_thresholds` (Section 8) in place of an empty table.
- **Table** "Link Test" (`linkTest`): rows `_hat` and `_hatsq` labeled "Linear predictor" and "Linear predictor²"; Estimate, SE, z, p. Footnote: "The model refitted on its linear predictor and its square. A nonzero coefficient on the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative."

  *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W7.
- **Failure:** a refit that separates, does not converge or is rejected by the existence rules blanks both rows with `link_fit_failed` (standing rule 9). An intercept-only model: blank with `diag_no_regressors` ($\hat\eta$ constant).
- **Option** `linkTest` (Bool, false). **clearWith:** the model list, `seType`, `cluster`, `weights`, `linkTest`.

---

## 5. Plots

Each analysis gains a collapsible **Plots** section (Plan, "Plots"), laid out as the plan's mockup. Base R graphics only (no dependency), validated by their numbers, never by images (Plan, "Rendering").

### 5.1 The grid engine

One shared function family over 1.1.0's effects machinery (`R/terms_effects.R`), new and read only with respect to it:
- a **grid** $g_1 < \cdots < g_{50}$ of 50 equally spaced values on the axis variable's original scale (Plan, "Range"): the observed minimum to maximum over the rows used, or the custom `min` and `max`;
- for each grid point and each line, a **state** of 1.1.0: `te_set(te_state_data(ctx), x, g)` (the average over the sample, the default) or `te_set(te_state_means(ctx), x, g)` (at the means, 1.1.0's `atmeans` convention, INTERACTIONS_SPEC Section 3.4), with the line's variable also set;
- the **prediction** of the margins plot: `model$pred(te_design(ctx, st), w, st)`; the **effect** of the effect plot: `te_item_cov()` or `te_item_dc()` on that state; each with its Jacobian $J$, SE $\sqrt{JVJ'}$ and interval at the analysis's critical value;
- 1.1.0's **identification rule** (a counterfactual row in an empty cell blanks the point, `effect_not_identified`) and **log domain rule** (a grid point at or below 0 for a log axis is left out, with `grid_log_domain`).

Its cost was measured on the largest edge-matrix case of every analysis (Section 9.2).

### 5.2 The margins plot (decision 11)

The predictive margin at each grid point,
$$\text{PM}(g) = \frac1W\sum_i w_i\, m\!\left(X_i^{[x = g,\ u = u_0]} b\right), \qquad J(g) = \frac1W\sum_i w_i\, m'\!\left(\eta_i^{[x=g, u=u_0]}\right) X_i^{[x=g, u=u_0]}$$
(single-index form; each analysis's own $m$ and Jacobian through `model$pred`), or at the means row. Every column containing $x$ is recomputed (INTERACTIONS_SPEC Section 2.2), so a logged covariate is plotted against $x$.

| Option | Type | Default | Notes |
|---|---|---|---|
| `marginsPlot` | Bool | false | |
| `mpVar` | Variable | null | a covariate of the model (factors go in Lines by) |
| `mpLines` | Variable | null | a factor or a covariate of the model, not `mpVar`; not offered in Ordered and Multinomial (Plan) |
| `mpLineValues` | String | "" | a covariate's values, as 1.1.0's `cmeValues`; empty: 1.1.0's defaults (mean ± 1 SD, or its two values) |
| `mpAt` | List: `average`, `means` | `average` | predictive margins or at the means |
| `mpRange` | List: `data`, `custom` | `data` | |
| `mpMin`, `mpMax` | Number | 0, 1 | used with `custom` |
| `mpBand` | Bool | true (Ordered, Multinomial: false) | the pointwise delta-method band |
| `mpRug` | Bool | false | |
| `mpPanels` | Bool | false | Ordered and Multinomial: one panel per category on a shared vertical scale |
| `mpStat` | List | the analysis's first scale | Tobit family: the statistic (latent mean, observed mean, mean between the limits, probability between the limits; truncated: its three); Interval Regression's last three need its Marginal Effects limits (1.0.0's rule, Notice `me_limits_none`) |
| `mpTable` | Bool | false | the plotted values (Section 5.7) |

- **What is plotted:** the analysis's prediction: E(y) in Linear and Panel (the transformed outcome with a log or IHS outcome, labeled so; 1.1.0 builds no predictions in levels), Pr(y = 1) in Binary, E(y) in Fractional, the expected count (ZIP, ZINB: $(1 - \pi)\mu$) in the count models, the chosen statistic in the Tobit family, each category's probability in Ordered and Multinomial.
- **Panel Regression:** the linear prediction with fixed effects' average-unit intercept (1.1.0's `pmAverageUnit`); pooled, between and random effects their own. **First differences: not drawn** (Section 17, V0-E), with the INFO `panel_no_levels`' reason.
- **Notes under the plot** (jamovi draws an Image's title, not footnotes; the notes go in the plotted-values table's footnotes and in a Notice when they warn): a custom range outside the data (`grid_extrapolates`), grid points left out of a log's domain, an omitted line (empty cell).
- **clearWith:** the model list, `seType`, `cluster`, `weights`, `ciWidth` (the band), and every `mp*` option except `mpRug`, `mpPanels`, `mpBand` and `mpTable`, which only redraw or show (they are read by the render function from the state, Section 5.8; CLAUDE.md, "YAML", clearWith).

### 5.3 The effect plot

The conditional marginal effect of a focal variable across a moderator (Plan): 1.1.0's Section 3.6 computation at the 50 grid points of a covariate moderator, or at each level of a factor moderator. **It uses 1.1.0's own Focal and Moderator boxes** (`cmeFocal`, `cmeModerator`; Plan: "the same boxes as 1.1.0's Conditional Marginal Effects table"), so the plot and the table always describe the same pair; ticking the plot does not require the table.
- A focal covariate: one curve with its band; a focal factor: one curve per non-reference level, the discrete change against the reference; a factor moderator: a point and interval per level.
- A horizontal line at 0. Footnote (in the table and as an INFO when drawn): "The band is pointwise: where it excludes zero, the effect at that value of {moderator} differs from zero. It is not a band for the curve as a whole."

  *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W21.
- Ordered and Multinomial: one panel per category.
- **Options:** `effectPlot` (Bool, false), `epRange` (`data`, `custom`), `epMin`, `epMax`, `epBand` (true), `epStat` (as `mpStat`), `epTable` (false). **clearWith:** the model list, SEs, weights, `ciWidth`, `cmeFocal`, `cmeModerator`, `epRange`, `epMin`, `epMax`, `epStat`. A focal or moderator not in the model: the plot is not drawn, with 1.1.0's `cme_unused`.

### 5.4 Observed against predicted counts

Poisson, negative binomial and both zero-inflated models (Plan): bars of the observed shares, with the predicted shares (averaged over the rows) as a line with points.
- **Bins (Section 17, V0-C, recommended (a)):** those of the existing Observed and Predicted Frequencies table, $0, \ldots, K - 1$ and "$K$ or more", with its cap $K$ (CD5) and its values (`countreg_freq_table()`, `countreg_zi_freq_table()`), so the plot draws exactly that table; its plotted-values table is that table (`freqTable`).
- Weighted when the analysis is weighted (the table already is). Suppressed for a non-integer Poisson outcome, with the existing Notice (`R/countreg_layer.R:568-570`).
- **Option** `countsPlot` (Bool, false). **clearWith:** as `freqTable`.

### 5.5 The normal Q-Q plot (Linear Regression; decision 2)

The ordered residuals $\hat e_{(i)}$ against the normal quantiles $\bar e + s\,\Phi^{-1}(i/(n+1))$, $s$ the residuals' SD, with the line $y = x$ (Stata's `qnorm` convention: its plotting positions $i/(n+1)$ and the normal with the variable's mean and SD; V1 confirms, Q-L3). Blank under an exact fit. **Option** `qqPlot` (Bool, false); **clearWith** as the normality tests. With weights: as the normality tests (Q-L1).

### 5.6 The ROC curve (Binary Regression; decision 2)

Sensitivity against 1 − specificity at every distinct cutoff of $\hat p$ (an event when $\hat p \ge c$, the classification table's rule), from (0, 0) to (1, 1), with the 45-degree line; the area in the caption. Stata: `lroc` (and `roctab, detail` for the points). **Option** `rocPlot` (Bool, false); hidden under weights, as the AUC is. **clearWith:** the model list.

### 5.7 The tables of plotted values

A checkbox under each plot, off by default (Plan):
- margins plot (`mpTable`): one row per grid point and line (and category or statistic): the axis value, the line, the estimate, SE, Lower, Upper;
- effect plot (`epTable`): the same, with the effect;
- counts plot: the existing Observed and Predicted Frequencies table (V0-C);
- Q-Q and ROC: Section 17, V0-G (the plan's "every plot" against tables of $n$ rows).

A table's rows are the plot's values exactly, read from the same state.

### 5.8 Rendering, the plot state and jamovi's themes

- **The plot state** (CLAUDE.md, "R code"): `.run()` stores the grid's values (or the Q-Q points, the ROC points, the bins) in `image$state`, only when absent; the render function reads only `image$state`; the image is sized in `.init()` (500 × 400, or taller for one panel per category, from the number of categories, which `.init()` knows from the levels; a numeric Ordered or Multinomial outcome, which has no levels on zero rows, is sized for five categories, the owner's decision of 2026-11-23 on V6's A.2), and taller again by the legend's strip below the plot (V6 Part 0).
  - *Note added 2026-11-24 (V7b; V7-F1, Section 16.7):* a plot's display flags (`mpBand`, `mpRug`, `mpPanels`, `epBand`) are in its image's `clearWith`, not its table's, so a toggle clears the image and `.run()` computes its state again. Until then they were rewritten in a stored state, which jmvcore 2.7.35 never redraws while the image's file path is set (the owner's option A).
- **What a render function receives** (V0's check; Section 9.3 gives the evidence) **[verified: source, jmvcore 2.7.35]**: jmvcore calls it as `render(image, theme = t$theme, ggtheme = t$ggtheme, ...)`, with `t <- getGlobalTheme(options$theme, options$palette)`, into a PNG device with a **transparent background** (`Analysis$.createImage`). `theme` is a list: `color` (the foreground `#333333` and the palette's first line color), `fill` (the background `#FFFFFF` and the palette's first fill), `palette` (the palette's name) and `bw` (TRUE for the black-and-white theme). `ggtheme` is a ggplot2 theme, of no use to base graphics. Only the "iheartspss" theme changes `theme`'s colors; the others, a dark one included, return the defaults.
- **How a base plot takes its colors:** the axes, labels and reference lines from `theme$color[1]`; a single curve and its band from `theme$color[2]` and `theme$fill[2]` (the band at partial transparency); several curves from `jmvcore::colorPalette(k, theme$palette, "color")` (exported; `"jmv"` gives `#79A6EA`, `#A8A8A8`, `#E8B453`, `#4CA552`, `#D25050`); with `theme$bw`, black lines told apart by style alone. Render functions declare `theme` as an argument and fall back to these defaults when it is absent or incomplete (whether syntax mode's printing passes a complete theme is not checked in V0 **[inferred]**; V4's headless tests call each render function both ways).
- **Line styles** as well as colors (Plan): solid, dashed, dotted, dot-dash, long-dash, then repeated.
- **The existing `residPlot` ignores the theme** (Section 2.2). It is left unchanged: its look is part of 1.1.0's output, and the invariance rule covers it.
- **Dark mode:** with a transparent background and the default foreground `#333333`, a base plot may be hard to read on a dark results pane. Whether jamovi 2.7.41 and 28.14 draw a background behind plots in dark mode is V4's visual check in both series (Plan); if neither does, V4 stops with DECISION NEEDED (an opaque white background is the obvious remedy, at the cost of not matching jamovi's own plots).
  - **V4's finding (2026-11-22, jamovi 2.7.41, the installed 1.1.0 build, the session on the console; Section 16.3):** jamovi 2.7.41 has no dark appearance. Its Preferences menu offers zoom, the results' number formats, syntax mode, the plot theme (Default, Minimal, I ♥ SPSS, Hadley, Black & white) and the color palette, and nothing for the window's appearance.
    - The residuals plot's image element and every element behind it up to the results group have a transparent background (`rgba(0, 0, 0, 0)`), so a base plot is drawn over the results panel's white.
    - Changing the plot theme did not redraw `residPlot`, which ignores the theme (Section 2.2).
    - So there is nothing to decide for 2.7.41, and no DECISION NEEDED arises; the transparent background stays.
    - 28.14 was not checked in V4 (the owner's scope, Section 16). Whether it offers a dark appearance, and how a base plot reads there, is V7's check in both series.
  - *Note added 2026-11-24 (V7, Section 16.7):* jamovi 28.14 has no dark appearance either: its app menu offers zoom, the results' formats, syntax mode, the plot theme and color palette, import, language and developer mode, and nothing for the window's appearance. Every plot read well on the white results pane, and nothing was left to decide.
- **The visual check** under each theme, the dark one included, is V4's, in jamovi (Plan).

---

## 6. General elasticities

### 6.1 The formulas (Plan, "General elasticities")

For observation $i$, with $\hat y_i$ the prediction on the chosen scale and $s_i = \partial\hat y_i/\partial x_i$ the derivative through every column containing $x$ (INTERACTIONS_SPEC Section 3.2: $s_i = m'(\eta_i)\,d_{iv}$ in a single-index model, each analysis's own derivative otherwise):
$$\text{eyex} = \frac1W\sum_i w_i\, s_i\frac{x_i}{\hat y_i}, \qquad \text{dyex} = \frac1W\sum_i w_i\, s_i x_i, \qquad \text{eydx} = \frac1W\sum_i w_i\, \frac{s_i}{\hat y_i},$$
with $x$ on its original scale (a logged covariate's elasticity is in units of $x$). At the means (`elasAt = means`): each at the one row $\bar X$ of 1.1.0's `atmeans` convention, with $\bar x$ in the ratio. Stata: `margins, eyex(x)`, `dyex(x)`, `eydx(x)`, with `atmeans` for the means.

**Jacobians** (delta method, analytic; INTERACTIONS_SPEC Section 3): with $\nabla s_i$ and $\nabla\hat y_i$ the row's gradients in the parameters,
$$\nabla\,\text{eyex} = \frac1W\sum_i w_i\, x_i\left(\frac{\nabla s_i}{\hat y_i} - \frac{s_i\,\nabla\hat y_i}{\hat y_i^2}\right), \quad \nabla\,\text{dyex} = \frac1W\sum_i w_i\, x_i\nabla s_i, \quad \nabla\,\text{eydx} = \frac1W\sum_i w_i\left(\frac{\nabla s_i}{\hat y_i} - \frac{s_i\,\nabla\hat y_i}{\hat y_i^2}\right).$$
In a single-index model $\nabla\hat y_i = m'(\eta_i)X_i$ and $\nabla s_i = m''(\eta_i)d_{iv}X_i + m'(\eta_i)D_{iv}$.

### 6.2 Rules

- **Covariates only:** a factor has no elasticity; the table omits factors, with the footnote `elas_factors` (Stata refuses factors in `eyex()`; V1 confirms).
- **Scales:** each prediction scale the analysis offers, as for marginal effects: the Tobit family's ticked statistics (one table per statistic, as its marginal effects), each category of Ordered and Multinomial, ZIP and ZINB's $(1-\pi)\mu$.
- **A log or IHS outcome** (Linear, Panel; decision 10): the table is not shown; the INFO `elas_transformed_outcome` points to 1.1.0's Percentage Effects (log) or Elasticities (IHS).
- **Domain (V1-E (b), settled 2026-11-21):** when any prediction $\hat y_i$ over the rows averaged (or the one prediction at the means) is at or below 0 (possible in Linear and Panel, and for Tobit's latent mean), eyex and eydx are blank, with the footnote `elas_domain`; dyex, which does not divide by the prediction, is always shown. Stata computes eyex and eydx after `regress` and `tobit, predict(xb)` whatever the sign, and refuses them after `xtreg, be` (`r(459)`; Q-E1, Q-PN3): blanking them is a departure where Stata computes them, recorded in the README. A covariate taking values at or below 0 changes nothing (Stata computes, and so does the module).
- **Panel:** the prediction is the one of the margins plot (fixed effects: the average-unit intercept, footnote `pmAverageUnit`); first differences: Section 17, V0-E (dyex needs no level; eyex and eydx do).
- **Table name** (Plan, "Table names"): **"Average Elasticities"**, or **"Elasticities at the Means"** with `elasAt = means`; never "Elasticities", which is 1.1.0's IHS table. Columns: Variable, Kind ("ey/ex", "dy/ex", "ey/dx", with a footnote spelling each out), [Outcome or Statistic], Estimate, SE, z (t in Linear and Panel, with the analysis's df), p, Lower, Upper. In Ordered and Multinomial Regression, Variable and Kind are one column, "x1, ey/ex", so the table fits the results pane beside Outcome (the owner's decision of 2026-11-23 on V6's Part 0 (c)).
- **Options:** `eyex`, `dyex`, `eydx` (Bool, false each; Plan: "a checkbox per kind"), `elasAt` (`average`, `means`), placed with the Marginal Effects options. **clearWith:** the model list, SEs, weights, `ciWidth`, the three kinds, `elasAt`, and the Tobit family's statistic options.

### 6.3 Per-row values

1.1.0's `model$pred` and `model$slope` return weighted averages. The elasticities need per-row $\hat y_i$, $s_i$ and their gradients. Each analysis's model gains a `rows` method beside the two (or the averaging is factored so both share one per-row computation, provided the averages stay byte-identical: rule 8, checked by script 27 and 74c at V5). Which of the two is a structure choice within the decision budget.

---

## 7. Options, panel and results

### 7.1 Every new option, per analysis

All default to off (decision 8), so a 1.1.0 file reopens with its results unchanged and the new results hidden (Plan, "The 1.1.0 file test").

| Option | Linear | Binary | Ordered | Multinomial | Fractional | Poisson | NB | Tobit | Truncated | Interval | Panel |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `bpTest`, `bpVars`, `whiteTest`, `vif`, `reset`, `normTests`, `qqPlot` | ✓ | | | | | | | | | | |
| `rocArea`, `hlTest`, `hlGroups`, `hlTable`, `rocPlot` | | ✓ | | | | | | | | | |
| `linkTest` | | ✓ | (Q-K3) | | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | |
| `hetTest`, `cmTest`, `cmReps`, `cmSeed` | | | | | | | | ✓ | | ✓ (V0-D) | |
| `serialTest` | | | | | | | | | | | ✓ |
| `countsPlot` | | | | | | ✓ | ✓ | | | | |
| `marginsPlot`, `mpVar`, `mpLines`, `mpLineValues`, `mpAt`, `mpRange`, `mpMin`, `mpMax`, `mpBand`, `mpRug`, `mpTable` | ✓ | ✓ | ✓ (no Lines) | ✓ (no Lines) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `mpPanels` | | | ✓ | ✓ | | | | | | | |
| `mpStat`, `epStat` | | | | | | | | ✓ | ✓ | ✓ | |
| `effectPlot`, `epRange`, `epMin`, `epMax`, `epBand`, `epTable` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `eyex`, `dyex`, `eydx`, `elasAt` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |

Names are draft (internal names are within the decision budget; titles are user-visible and listed in Section 8). Every new option gets a syntax round-trip case (standing rule 10), an R-equivalent block where CONVENTIONS 6.4 allows, edge-matrix rows and UI items (Plan, "Principles").

**Versions:** every analysis gains options, so every `version` moves to 1.2.0 (CLAUDE.md, "YAML"); `jamovi/0000.yaml` and `DESCRIPTION` at release step 1.

### 7.2 The panel

- **Diagnostics** (a new CollapseBox, closed by default) in the analyses with tests: the test checkboxes with their settings beside them (`bpVars`, `hlGroups`, `cmReps`, `cmSeed`), enabled by `enable:` rules (CheckBox, ComboBox and TextBox only; CLAUDE.md, "YAML").
- **Plots** (a new CollapseBox, closed): Margins plot with its boxes (`mpVar`, `mpLines`: VariablesListBoxes restricted to the model's variables, which cannot be disabled; an unused box is ignored with an INFO, as 1.1.0's), Effect plot (using the existing Focal and Moderator boxes), the counts plot, the Q-Q plot and the ROC curve.
- **Elasticities** with the Marginal Effects options.
- **Panel Regression's** `serialTest` beside `hausman` under the Specification Tests options.
- Rule 8 from 1.1.0: each new control gets a targeted UI item in 2.7.41 before V5's report, and the headless tests cover incomplete option states (a plot ticked with no variable, a moderator equal to the axis variable).

### 7.3 Results order

Diagnostic tables after the existing tables, then the plots, each followed by its plotted-values table (Plan, "Results order").

---

## 8. Messages (proposed wording; CONVENTIONS 5)

Codes reused unchanged: `exact_fit`, `effect_not_identified`, `cme_unused`, `panel_no_levels`, `pmAverageUnit`, `dep_not_integer`, `me_limits_none`, `moderator_value_dropped`, `moderator_extrapolates`.

| Code | Kind | Proposed text |
|---|---|---|
| plan note: heteroskedasticity | footnote | "Robust and clustered standard errors are valid whether or not this test rejects." |
| plan note: VIF | footnote | "Each VIF is how much collinearity inflates that coefficient's variance. No cutoff is a test." |
| `vif_terms` | footnote | "Products, squares and factor-by-covariate terms are correlated with their own main effects, so their VIFs are large by construction. This reflects the terms, not a data problem; centering a covariate lowers them without changing the fit." |
| plan note: RESET | footnote | "A general check of functional form, not a test of any one alternative." |
| plan note: normality | footnote | "In large samples, inference on the coefficients does not rely on normal errors." |
| `diag_transformed_outcome` | footnote | "Computed from the residuals of {ln / asinh}({dep}), the model fitted." |
| `diag_exact_fit` | footnote | "Not computed: the model fits the data exactly, so the residuals are all zero." |
| `diag_no_regressors` | footnote | "Not computed: the test needs at least one predictor." |
| `sw_range` | footnote | (V1-B) "The normal approximation behind the Shapiro–Wilk p-value is reliable for 4 to 2,000 observations; this model has {n}." |
| `sk_range` | footnote | (Q-L3) "The skewness and kurtosis test needs at least 8 observations; this model has {n}." |
| `diag_cluster` | footnote | (V1-A; changed 2026-11-22, see the note below) "Not shown with clustered standard errors: the test assumes the observations are independent." |
| `diag_weights` | footnote | "Not shown with probability weights: {the test} is defined for unweighted data." (the cases of Q-L1, Q-T2, Q-B1, Q-PN1: Breusch–Pagan, White, both normality rows and the Q-Q plot, the CM test, Hosmer–Lemeshow, the ROC area and curve, Wooldridge's test) |
| `het_fit_failed` | footnote | "The test is not available: the model with σ varying with the predictors could not be estimated. The results above are unaffected." |
| `cm_failures` | footnote | "{k} of {B} bootstrap replicates could not be estimated and were left out." / above 5%: "The p-value is not shown: {k} of {B} bootstrap replicates could not be estimated." |
| `cm_cluster` | footnote | "Not shown with clustered standard errors: the bootstrap draws each row independently." |
| `hl_few_groups` | footnote | "Not computed: the predicted probabilities form fewer than three groups." |
| `serial_few_units` | footnote | "Not computed: {k} units have three consecutive times; the test needs at least two." / when computed with units left out: "{k} units without three consecutive times were left out." |
| `link_fit_failed` | footnote | "The link test is not available: the model on the linear predictor and its square could not be estimated." |
| `link_vary_thresholds` | INFO | (V3's choice 2, settled 2026-11-22) "The link test is not available when coefficients vary across thresholds: the model has no single linear predictor." |
| `grid_extrapolates` | INFO and footnote | "The range {min} to {max} extends beyond the observed values of {x} ({a} to {b}). The curve there extrapolates beyond the data." |
| `grid_log_domain` | footnote | "Points of the range at or below 0 are left out: ln({x}) is not defined there." |
| `elas_factors` | footnote | "Factors have no elasticity and are not listed." |
| `elas_transformed_outcome` | INFO | "With {ln / asinh}({dep}) as the outcome, elasticities are in the {Percentage Effects / Elasticities} table; general elasticities of the transformed outcome are not shown." |
| `elas_domain` | footnote | (V1-E) "Elasticities that divide by the prediction (ey/ex, ey/dx) are not shown: {k} predictions are at or below 0. dy/ex is shown." |
| effect plot band | footnote and INFO | Section 5.3 |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W13.

Titles (user-visible): Diagnostics, Heteroskedasticity Tests, Variance Inflation Factors, RESET, Normality of the Residuals, Normal Q-Q Plot, Heteroskedasticity Test, Normality Test, Area Under the ROC Curve, Hosmer–Lemeshow Test, Hosmer–Lemeshow Groups, ROC Curve, Link Test, Plots, Margins Plot, Effect Plot, Observed and Predicted Counts, Average Elasticities, Elasticities at the Means, Plotted Values.

**Note added 2026-11-22 (V5b Part 0): the owner's decisions on V5a's review document** (`jamovi_dev\reports\2026-11-22_2229_V5a_review.md`). Its twelve open points were accepted as recommended, and every wording it marked "proposed" stands, except these five changes, applied in V5b:
1. **The elasticity options' labels:** "Elasticity (ey/ex)", "Semi-elasticity (dy/ex)", "Semi-elasticity (ey/dx)" (V5a: "ey/ex", "dy/ex", "ey/dx"); the elasticities' "Elasticities evaluated" and the margins plot's "Evaluated" become "Other variables", with the choices "Averaged over the rows" and "At the means". The tables' Kind column keeps "ey/ex", "dy/ex", "ey/dx".
2. **The elasticity tables' kinds note:** "ey/ex: the percentage change in the prediction for a 1% change in x. dy/ex: divided by 100, the change in the prediction for a 1% change in x. ey/dx: times 100, the percentage change in the prediction for a one-unit change in x. Delta-method standard errors."
3. **RESET's option title:** "Ramsey RESET (functional form)"; the table's title stays "RESET".
4. **`diag_cluster`:** as in the table above (V5a: "... the test assumes independent errors, which clustering denies.").
5. **The "not drawn" Notices,** one sentence each: "The ROC curve is not drawn with probability weights: it is defined for unweighted data."; "The normal Q-Q plot is not drawn with probability weights: it is defined for unweighted data."; "The normal Q-Q plot is not drawn: the model fits the data exactly, so the residuals are all zero."

The README's sentence on the Multinomial coverage gap is still the owner's, at V8. The plot-state exception of the review's point 1 is recorded in CLAUDE.md ("R code"). *Note added 2026-11-24 (V7b):* that exception was removed from CLAUDE.md on 2026-11-24, the owner's decision on V7-F1 (Section 16.7); a dated note there records why.

**Axis labels and legends** (the owner, 2026-11-22, at V4; the words written by V5 with `.()`, the render functions drawing them from the plot's state):
- **The effect plot's y-axis** names the focal variable and the scale, for example "Effect of x2 on Pr(ybin = 1)".
- **The counts plot's axes** are "Count" and "Share of rows", and it has a legend for the observed bars and the predicted line ("Observed", "Predicted").
- **The margins plot's y-axis** names the probability, on each panel of Ordered and Multinomial Regression.

---

## 9. Measurements (V0)

Run on 2026-11-21 after Part 2's timing runs, with R 4.5.3 started normally (not pinned), from `v0_work\`. The package was loaded read only (`pkgload::load_all()`); nothing in the repository changed.

### 9.1 The Tobit CM test's bootstrap (decision 7)

`v0_work\tobit_cm_proto.R`: Section 4.2's statistic written outside the package; the fit and each refit by the module's `limreg_newton()`; the bundled 401(k) data (`contrib_pct` on x1, x2 and f1, censored at 0 and 15; $n = 2000$, 583 rows at 0 and 171 at 15). **[verified: test]**
- The fit converged in 0.060 s; x1's coefficient 1.8045 is the README's 1.805.
- **CM = 0.832** (asymptotic χ²(2) p = 0.660, not shown by the module).
- **B = 499: 4.26 s,** 8.5 ms per replicate (refit 7.2 ms, statistic 1.6 ms); **0 failed replicates;** bootstrap p = 0.711; the mean of CM* was 2.33.
- **Decision 7 stands at 499.** 4.3 s is "a few seconds", and the bootstrap reruns only when its own `clearWith` options change (Section 4.2). By linear projection B = 199 takes about 1.7 s and B = 999 about 8.5 s. The run time grows with $n$ and the number of parameters (each refit is a Newton fit). The validation's B = 9,999 takes about 85 s in R per case.
- **The size Monte Carlo** (pipeline 94) at B = 199 inside: about 1.7 s per replicate, so 500 replicates × 2 designs about 28 min serial, about 4 min on 8 workers, before rule 16's own timing.

### 9.2 The 50-point grids

`v0_work\grid_timing.R`: T05 (a 50-level factor × covariate, 49 product columns, the largest edge-matrix case) in all 18 columns, at each column's first SE type; one fit with `te_cme_tables()` wrapped to capture its context, model and variance; then 50 calls of `model$pred` (the margins grid) and of `te_item_cov()` (the effect grid), each with its delta-method SE; the median of three repeats. **[verified: test]**

| Column | n | Parameters | Scales | Fit (s) | Margins grid (s) | Effect grid (s) |
|---|---|---|---|---|---|---|
| Linear | 2000 | 101 | 1 | 1.59 | 0.10 | 0.10 |
| Binary | 2000 | 101 | 1 | 1.84 | 0.11 | 0.15 |
| Ordered | 2000 | 104 | 5 | 8.94 | 0.63 | 0.78 |
| Multinomial logit | 2000 | 303 | 4 | 16.94 | 0.37 | 0.81 |
| **Multinomial probit** | 2000 | 303 | 4 | 66.59 | **13.78** | **16.78** |
| Fractional | 2000 | 101 | 1 | 1.38 | 0.11 | 0.16 |
| Poisson | 2000 | 101 | 1 | 1.66 | 0.09 | 0.13 |
| ZIP | 2000 | 104 | 1 | 8.53 | 0.12 | 0.18 |
| NB2 | 2000 | 101 | 1 | 1.58 | 0.09 | 0.14 |
| ZINB | 2000 | 105 | 1 | 10.06 | 0.13 | 0.18 |
| Tobit | 2000 | 102 | 4 | 1.94 | 0.39 | 0.46 |
| Truncated | 2000 | 102 | 3 | 1.99 | 0.24 | 0.30 |
| Interval | 2000 | 102 | 4 | 2.11 | 0.39 | 0.47 |
| Panel FE | 900 | 106 | 1 | 0.95 | 0.06 | 0.06 |
| Panel pooled | 900 | 106 | 1 | 1.27 | 0.06 | 0.06 |
| Panel RE | 900 | 206 | 1 | 1.33 | 0.09 | 0.10 |
| Panel BE | 900 | 101 | 1 | 0.87 | 0.06 | 0.06 |
| Panel FD | 900 | 105 | 1 | 0.79 | 0.05 | 0.06 |

"Fit" is the whole analysis call with T05's options. Every grid is under a second except the **multinomial probit's**, whose prediction integrates each row's probabilities: on the bundled main-effects model (15 parameters, `v0_work\grid_mnprobit_main.R`) the margins grid took 14.05 s and the effect grid 16.53 s, against an 11.89 s fit. So its cost is the probability integral times $50n$, not the parameters. A margins plot with lines multiplies a grid's cost by the number of lines (Lines by is not offered in Multinomial, Section 5.2). Section 17, V0-H.

### 9.3 Base graphics and jamovi's themes

`v0_work\jmv_render2.R` and `jmv_theme.R` deparsed jmvcore 2.7.35's `Analysis$.createImage`, `.createPlotObject`, `getGlobalTheme`, `getTheme` and `colorPalette`. The findings are in Section 5.8 **[verified: source]**. Not checked in V0: jmvcore in jamovi 28.14 (V4's visual check covers both series).

### 9.4 The size of the UI work (rule 9 from 1.1.0)

From the 1.1.0 gate's 2.7.41 `results.csv` (`gate_1_1_0\raidermetrics\uitest\results\2.7.41_2026-11-19\`; rule 2 from 1.1.0: the counts come from the suite): 352 items and 5,014 checks, all passing.

| Item file | Items at 1.1.0 | Checks | Checks per item | New items (Section 14) |
|---|---|---|---|---|
| ols | 31 | 329 | 10.6 | 15 |
| binreg | 26 | 296 | 11.4 | 9 |
| ordreg | 33 | 446 | 13.5 | 6 |
| mnreg | 34 | 514 | 15.1 | 5 |
| fracreg | 31 | 433 | 14.0 | 5 |
| poissonreg | 40 | 689 | 17.2 | 8 |
| nbreg | 41 | 675 | 16.5 | 7 |
| tobitreg | 26 | 393 | 15.1 | 9 |
| truncatedreg | 25 | 273 | 10.9 | 5 |
| intreg | 32 | 473 | 14.8 | 7 |
| panelreg | 33 | 493 | 14.9 | 8 |
| **Total** | **352** | **5,014** | 14.2 | **84** |

At each file's checks per item, the 84 items add about 1,150 checks per series (about 6,170 in all). 1.1.0's 88 items added about 60 min per series (180.5 to 240.1 min in 2.7.41), 0.68 min per item, so 84 items add about 57 min per series, as the plan's "about an hour".

*Note (release step 3, 2026-11-26):* 1.2.0 added 86 items, for 438 items and 5,640 checks per series. The gate's UI suite, run file by file, took 259.7 and 262.1 min, about 20 min more per series than the 1.1.0 gate's (Section 16.9).

---

## 10. The questions V1 settles in Stata

Each names the command and the setting; each answer fixes an availability rule or a formula before references are written. A finding against this specification stops with DECISION NEEDED (Section 1.3, exception 1).

### 10.0 The user-written commands, pinned (V1, 2026-11-21)

Installed on 2026-11-21 into the tools folder (`%USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado`, the folder of `validation/stata_ado_lib.do`), from Stata 19 SE in batch mode, by a setup do-file outside the repository (`v1_work\install\sj_install.do`), as ORDINAL_SPEC.md's setup installs gologit2: `net set ado "<tools folder>"`, the two installs below, then `net set ado PLUS`. Both reported "installation complete".

| Command | Source (`net install`) | Version line (`which`) | File (under the ado folder) | SHA-256 |
|---|---|---|---|---|
| `xtserial` | `net install st0039, from("http://www.stata-journal.com/software/sj3-2")`: the Stata Journal 3(2) package of Drukker (2003) | `*! version 1.1.0  22apr2003  (SJ3-2: st0039)` | `x/xtserial.ado` | `2bc97e5e67748a1dc10b1ac4e4871541e7b4b129eb387df3a45bec8d32dbebdb` |
| | | | `x/xtserial.hlp` (help) | `b59a7d1a5a804403d2a816f728ff929c11876ae2513b5a05fb6c4e6ef5786a3a` |
| `tobcm` | `net from "http://www.stata.com/users/ddrukker"`, `net install tobcm`: the author's StataCorp page, package dated "Updated statalist distribution, 05 November 2002" | `*!version 1.0.4  01may2006` | `t/tobcm.ado` | `124f3ba2d4d15b4c15f596c9dca99678e0341f828807dfafdd0e9c4f8d619641` |
| | | `*!version 1.0.3  03may2006` | `_/_tobsimdta.ado` (its bootstrap's data generator) | `2169594e69587c8bfffaea47d0dd409395057d624e32b4d0e560d16ba6569467` |
| | | | `t/tobcm.hlp` (help) | `879842c93260afe693a5a89798bedd437bfe3cd47c2e8da3617358c42ac39c8d` |

- **`tobcm` is not a Stata Journal package.** The Stata Journal 2(2) software page lists no `tobcm` (`net sj 2-2`: st0001_1, st0012 to st0015), and `net search tobcm` finds one package, the author's page above. That page also offers an `xtserial`; the Stata Journal's `st0039` was used for it.
- **The SHA-256 values** are of the installed files (PowerShell's `Get-FileHash`, the value `certutil -hashfile` gives). Every do-file that uses a command checks its `.ado` files with `rm_check_ado` (`validation/stata_ado_lib.do`), with the values above defined in the do-file itself, so that `stata_ado_lib.do` and the do-files that include it are unchanged.
- **The `.ado` files are not committed,** for the licensing reason of ORDINAL_SPEC.md. If neither source serves these exact files, the do-files cannot be rerun, but the references stand.
- **What the code shows** (read in V1, before any run): `tobcm` refuses any fit but `tobit, ll(0)` with no upper limit (`r(198)`); its moment and score columns are Section 4.2's, up to the scale factors $\sigma^3$, $\sigma^4$ and the $(b, \sigma)$ parameterization, which leave $nR^2$ unchanged; with `pbs` it refits `tobit, ll(0)` at Stata's default tolerance on draws from `uniform()`, keeps only the refits that succeed, and reports the bootstrap's 90th, 95th and 99th percentiles of CM* (`r(cval10)`, `r(cval5)`, `r(cval1)`), with no bootstrap p-value; it ignores weights. `xtserial` runs `regress d.(y x…), nocons cluster(unit)`, then `regress res L.res, nocons cluster(unit)` and `test L.res = -.5`; it takes no weights and no factor variables. Section 10.1 records what Stata does when run.

### 10.0a The questions

All in Stata 19 SE, batch mode, from exploration do-files `validation/exploration/v12_stata_*.do` (prefix `v12_`), at tight tolerances (rule 5 from 1.1.0), on the bundled data, `sim_terms_*` data and small constructed cases.

**Linear Regression** (after `regress`):

| Q | Command | Settings | Settles |
|---|---|---|---|
| Q-L1 | `estat hettest, iid` and `, rhs iid`; `estat imtest, white`; `estat vif`; `estat ovtest`; `sktest` and `swilk` on the residuals; `qnorm` | `[pw = w]`, `[aw = w]` | which are defined under probability weights, and what each computes with them: shown, blank with `diag_weights`, or not offered (Plan, "Weights") |
| Q-L2 | the same | `vce(robust)`, `vce(cluster cluster_id)`, `vce(hc3)` | that no statistic changes with the SE type; RESET's F in particular |
| Q-L3 | `sktest`, `swilk`, `qnorm` | n = 3, 4, 7, 8, 19, 20, 2000, 2001, 5000 | Shapiro–Wilk's and the skewness test's valid ranges; Royston's adjustment in `sktest` (transcribe [R] sktest "Methods and formulas"); `swilk`'s W against `shapiro.test()`; `qnorm`'s plotting positions and scale |
| Q-L4 | `estat imtest, white`; `estat vif` | $x$, $x^2$, $x \cdot z$, factor × covariate and a 3-level factor in the model; an omitted collinear column | which auxiliary columns Stata drops, and the df; the VIF of every column |
| Q-L5 | `estat ovtest` | fitted values with few distinct values; a covariate scaled by $10^8$ | whether `ovtest` standardizes $\hat y$; collinear powers |
| Q-L6 | all of Q-L1's | a log and an IHS outcome (generated variable) | the tests on the transformed regression |

**Tobit family:**

| Q | Command | Settings | Settles |
|---|---|---|---|
| Q-T1 | `intreg lo hi x..., het(x...)`; `lrtest`; `test [lnsigma]` | model-based, robust, clustered, `[pw = w]`; Tobit rows as open intervals; interval data; with products and logs | the heteroskedastic model's parameterization ($\ln\sigma_i = s + z'\gamma$), its LR and Wald forms, and convergence at tight tolerances |
| Q-T2 | `tobcm` (Drukker 2002), pinned by SHA-256 in `tools\stata_ado` | after `tobit, ll(0)`; after `tobit, ll(0) ul(15)`; nonzero limits; `[pw]`; `vce(robust)`; `vce(cluster)` | whether `tobcm` runs under Stata 19 unchanged; which limits it supports (believed: left-censoring at 0 only); its statistic against Section 4.2's (computed also in the do-file); its bootstrap p convention ($\#/B$ or $(1 + \#)/(B + 1)$) and its refit; weights and SE types |
| Q-T3 | `truncreg`; any `het()` | | whether any official Stata reference exists for heteroskedasticity or the CM test after truncated regression (decision 5) |
| Q-T4 | the do-file computation of CM | interval data, bracket codes and two bound variables | a Stata reference for interval data (Section 17, V0-D) |

**Binary Regression:**

| Q | Command | Settings | Settles |
|---|---|---|---|
| Q-B1 | `estat gof, group(10) table`; `estat gof, group(g)` | tied predictions; few distinct predictions; `[pw = w]`; robust and clustered SEs | Stata's grouping rule exactly (quantile cut points, ties); df; availability under weights and SE types |
| Q-B2 | `roctab ybin phat, detail`; `lroc`; `lroc, nograph` after `logit` and `probit` | `[pw]`; robust | DeLong's SE, the interval's form and clipping; the ROC points; weights |
| Q-B3 | `estat classification` | | unchanged; already referenced (1.0.0) |

**Panel Regression:**

| Q | Command | Settings | Settles |
|---|---|---|---|
| Q-PN1 | `xtserial` (Drukker 2003), pinned; and by hand `regress D.y D.(x...), noconstant` then `regress e L.e, noconstant cluster(unit)` | balanced and unbalanced panels with gaps; a time step of 2; time dummies as variables; products; `[pw]` | that `xtserial` runs under Stata 19; its two regressions (intercept, SEs); gaps; weights |
| Q-PN2 | `margins, at(x = (grid))` after `xtreg fe`, `xtreg re sa`, `xtreg be`, `regress` (pooled), `regress` on differences | | each estimator's plotted prediction (Plan, "Panel Regression"); under first differences, V0-E |
| Q-PN3 | `margins, eyex(x) dyex(x) eydx(x)` after the same | | the elasticities' prediction under each estimator |

**Elasticities, plots and the link test:**

| Q | Command | Settings | Settles |
|---|---|---|---|
| Q-E1 | `margins, eyex(x)`, `eydx(x)`, `dyex(x)` | predictions at or below 0 (Linear; Tobit's latent mean); $x$ at or below 0; a factor in `eyex()`; `atmeans` | Stata's domain behavior (Section 6.2) and the means convention |
| Q-E2 | `margins, at(x = (grid)) [atmeans]`, `over()` and `at(f = (levels))` for lines; `margins, dydx(v) at(u = (grid))` | every family with every 1.1.0 term kind; `predict(outcome(j))`; the Tobit statistics `ystar(a,b)`, `e(a,b)`, `pr(a,b)`; ZIP and ZINB `predict(n)` | the grid references (pipeline 92) |
| Q-E3 | `predict, pr(k)` summed; `pr(k, .)` | Poisson, NB2, ZIP, ZINB, weighted | the counts plot's last bin (pipeline 92; the existing table's references cover its other bins) |
| Q-K1 | `linktest` | after `logit`, `probit`, `fracreg`, `poisson`, `nbreg`, `tobit`, `truncreg`, `intreg`; `vce(robust)`, `vce(cluster)`, `[pw]` | that the refit carries the SE type and weights |
| Q-K2 | `linktest` | `poisson, exposure()` and `offset()` | whether `_hat` includes the offset and the refit keeps it |
| Q-K3 | `linktest` | after `ologit`, `oprobit` | whether Stata supports it (Plan) |
| Q-P1 | `estat gof` | after `poisson` on pipeline 80's non-integer `ynonint` | the non-integer reference (Section 2.3) |

**The count.** Section 10 holds 23 questions (Q-L1 to Q-L6, Q-T1 to Q-T4, Q-B1 to Q-B3, Q-PN1 to Q-PN3, Q-E1 to Q-E3, Q-K1 to Q-K3, Q-P1). The V0 report's "30 questions" was wrong (rule 2 from 1.1.0).

### 10.1 V1 answers (2026-11-21)

Run on 2026-11-21 in Stata 19 SE (batch mode, from the repository root) by six exploration do-files, each judged by an R script, in `validation/exploration/`: `v12_stata_ols.do` and `v12_r_ols.R` (Q-L1 to Q-L6), `v12_stata_limreg.do` and `v12_r_limreg.R` (Q-T1 to Q-T4), `v12_stata_binreg.do` and `v12_r_binreg.R` (Q-B1 to Q-B3), `v12_stata_panel.do` and `v12_r_panel.R` (Q-PN1 to Q-PN3), `v12_stata_margins.do` and `v12_r_margins.R` (Q-E1 to Q-E3, Q-K1 to Q-K3, Q-P1). Their outputs went to a folder outside the repository (`V12_OUT`, `v1_work\explore`), with the ado source of the Stata commands whose formulas the specification transcribes (`sktest`, `swilk`, `qnorm`, `ovtest`, `hettest`, `imtest`, `vif`, `lfit`, `roctab`, `lroc`, `linktest`, typed to text files). Data: the bundled `sim_*` data and the 1.1.0 terms data; no random numbers except Q-L3's two samples and `tobcm`'s bootstrap. "Agrees" means with the specification as written; a **contradiction** is put to the owner in Section 17.3. *Note (Q0 of 1.4.1, 2026-12-05): 1.4.1 removed two blocks that followed Stata's code, `sk()` from `v12_r_ols.R` and `hl()` from `v12_r_binreg.R` (the copying audit, D4). Each is replaced by a one-line comment; the two scripts are not rewritten and are not run again, so they no longer run as committed. The results in the table below are V1's (PATCH_1_4_1_SPEC.md, Section 7).*

| Q | Command and setting | Result in Stata | Agrees? |
|---|---|---|---|
| Q-L1 | the tests after `regress … [pw = w]` and `[aw = w]` | `[pw]`: `estat hettest` refused, "not appropriate with pweighted data" (`r(101)`); `estat imtest` refused, "does not support weights" (`r(101)`, also `[aw]`); `swilk` takes no weights (`r(101)`); `sktest` takes `[aw]` and `[fw]`, not `[pw]` (its syntax); `qnorm` takes none (`r(101)`). Computed: `estat vif` (each auxiliary regression weighted as the fit; `[pw]` = `[aw]` values) and `estat ovtest` (the refit carries the weights, so under `[pw]` its F is the robust Wald F with the weights' HC1 variance). R by hand agrees within float precision (VIF 5.8e-8, RESET 1.0e-6) | Agrees: Section 3's rule is "as Stata behaves". Under probability weights: Breusch–Pagan, White, both normality rows and the Q-Q plot blank with `diag_weights`; VIF and RESET shown, computed as Stata computes them |
| Q-L2 | the tests after `vce(robust)`, `vce(cluster cluster_id)`, `vce(hc3)` | `estat hettest` refused after `vce(robust)` and `vce(cluster)`, "not appropriate after estimation using robust or clustered VCE" (`r(498)`; its test is `e(vcetype) == "Robust"`, so `vce(hc3)`, whose vcetype differs, passes); `estat imtest` refused after `vce(cluster)` (`r(498)`), computed after `vce(robust)`. Every value Stata computes equals the classical fit's (BP 6.148790, White 250.609, VIF, RESET 0.742696) | **Contradiction** (an availability rule): Section 3 shows every test whatever the SE type. Section 17.3, V1-A |
| Q-L3 | `sktest` (and `, noadjust`), `swilk`, `qnorm` at n = 3, 4, 7, 8, 19, 20, 2000, 2001, 5000 | `sktest` gives missing values for n < 8 (its code); computed from 8 up. `swilk` computes at every n tried, 3 to 5,000, and outside 4 ≤ n ≤ 2000 adds "The normal approximation to the sampling distribution of W' is valid for 4<=n<=2000." Its W agrees with R's `shapiro.test()` within 1.3e-8 and its p within 5.1e-7 (n ≥ 4; at n = 3, 9.3e-5, R using an exact p). `sktest`'s formulas transcribed from its source (version 3.2.0): D'Agostino's $Z_1$, Anscombe and Glynn's $Z_2$, $K^2 = Z_1^2 + Z_2^2$ and Royston's piecewise-linear correction of $\Phi^{-1}$-scaled $K^2$, $p = \Phi(-Z)$, adjusted χ² $= -2\ln\Phi(-Z)$; the moments those of `summarize, detail` ($1/n$, weighted under `[aw]`); R by hand agrees within 2.1e-12. `qnorm`: positions $i/(N+1)$ and the normal with the residuals' mean and SD (`summarize`), held as float | `sktest` and `qnorm`: agree (Sections 3.5, 5.5), and the skewness–kurtosis row is blank for n < 8 (Section 13, D05). Shapiro–Wilk: **contradiction** (Stata shows W outside 4 to 2,000 with a note; Section 3.5 blanks it). Section 17.3, V1-B. At $n = 3$ the module and pipeline 87 keep the exact p-value of `shapiro.test()`; `swilk`'s polynomial differs by about $1.2 \times 10^{-5}$ relative, a departure from Stata (the owner, 2026-11-21; Section 3.5) *Note (Q0 of 1.4.1, 2026-12-05): the copying audit of 2026-12-05 found that the code this statement describes followed Stata's code. 1.4.1 removes it, and phase Q1 rewrites the function from the published method alone, without reading the old code or Stata's (PATCH_1_4_1_SPEC.md and PATCH_1_4_1_INTERFACE.md). The statement records what V1 did and is not rewritten.* |
| Q-L4 | `estat imtest, white`, `estat vif` with x1, x2, x1², x1·x2, f1, f1·x2; and with a collinear `x1dup = 2 x1` | White: 159.536 on **27** df, Section 3.2's rule exactly (R: the products and squares of the identified columns, collinear ones dropped; 1.1e-8, Stata holding them as float); VIF of every column, products and factor-by-covariate columns included, in Stata's column order (R within 4.1e-8); the collinear column omitted from both, df 11 | Agrees (Sections 3.2, 3.3) |
| Q-L5 | `estat ovtest` with one two-valued regressor; with x1 scaled by $10^8$ | two-valued: refused, "powers of fitted values collinear with explanatory variables … test not possible" (`r(499)`); scaled: the same F as unscaled (0.597606). Its code rescales ŷ to [0, 1] and **holds the powers as float**, so its F agrees with an exact double computation only within about 2e-6 (1.86e-6 measured) | Agrees: Section 3.4 (standardizing changes nothing; with every power collinear the row is blank). For the references: RESET is computed in the do-file in double (rule 5 from 1.1.0), `estat ovtest` reported beside it |
| Q-L6 | every test on ln(ypos) and asinh(yihs) | computed on the transformed regression; R agrees as above | Agrees (Section 3) |
| Q-T1 | `intreg lo hi x1 x2 i.f1, het(x1 x2 i.f1)`: the 401(k) data as Tobit intervals, the survey bands, and the terms data with c.x1#c.x2 and ln(income); model-based, robust, clustered, `[pw]` | ln σᵢ = s + zᵢ′γ: R's log likelihood at Stata's estimates equals `e(ll)` within 3e-16 (homoskedastic and heteroskedastic, Tobit and bands, weighted). LR (model-based) 12.789 on 4 df (Tobit), 13.119 (bands), 11.122 on **6** df with the product and the log; `lrtest` refused after robust, clustered and weighted fits (`r(498)`), where `test [lnsigma]…` gives the Wald χ² (13.25, 11.16, 11.84 on 4 df) | Agrees (Section 4.1) |
| Q-T2 | `tobcm` after `tobit, ll(0)` (indicators and `i.f1`), `ll(0) ul(15)`, `ll(1)`, `[pw]`, `vce(robust)`; `tobcm, pbs` | **After every `tobit` fit of Stata 19, `tobcm` stops with "type mismatch" (`r(109)`)**: its check `e(llopt) != 0` meets the modern `tobit`'s `e()`. After `version 12: tobit …, ll(0)` it runs: CM 187.4770, equal to R's CM by Section 4.2's formulas within 4e-15; `pbs reps(25)` ran in 0.6 s and kept all 25. Its code: left-censoring at 0 only, no upper limit (`r(198)`); the bootstrap refits at `tobit`'s default tolerance and reports the 90th, 95th and 99th percentiles of CM\*, **no bootstrap p-value**; weights ignored | **Contradiction**: decision 9 and Section 10 expected `tobcm` to run unchanged, and Section 4.2 a p-value convention to follow. Section 17.3, V1-C and V1-D |
| Q-T3 | `truncreg …, ll(250) het(x1 x2)` | refused (`r(198)`): `truncreg` has no `het()` | Agrees: decision 5 (b) stands, no Tobit-family tests in Truncated Regression |
| Q-T4 | Section 4.2's CM computed in the do-file for the bands (interval data) and for Tobit at 0 and 15 | bands 1.789970, Tobit 0.832150 (the V0 prototype's value); R by the formulas within 7.7e-8, the do-file using `predict, scores`. Built from analytic scores, as `tobcm` builds them, the agreement is 4e-15 (Q-T2) | Agrees: the do-file computation is the Stata reference for the CM statistic (pipeline 88 builds the scores analytically) |
| Q-B1 | `estat gof, group(10) table`, `group(5)` after logit and probit; a model with three distinct predictions; `vce(robust)`, `vce(cluster)`, `[pw]` | HL 8.1768 on 8 df (logit, 10 groups), 7.7196 on 3 (5 groups), 7.8079 on 8 (probit); three distinct predictions: 3 groups whatever G, df 1. Same values after robust and clustered fits; refused with `[pw]` (`r(101)`). Grouping transcribed from `lfit.ado` (version 3.4.7): one row per distinct p̂, cumulative weight W, $k = \lfloor G W/N\rfloor$ (or the nearest integer within $G \cdot 10^{-8}$), a group closes at the first value whose k reaches a new nonzero integer, ties kept in one group, df = groups formed − 2; R agrees within 1.6e-14 | Agrees (Section 4.3): under weights blank with `diag_weights`; three groups or fewer gives df ≤ 1, and Section 4.3 blanks fewer than three *Note (Q0 of 1.4.1, 2026-12-05): the copying audit of 2026-12-05 found that the code this statement describes followed Stata's code. 1.4.1 removes it, and phase Q1 rewrites the function from the published method alone, without reading the old code or Stata's (PATCH_1_4_1_SPEC.md and PATCH_1_4_1_INTERFACE.md). The statement records what V1 did and is not rewritten.* |
| Q-B2 | `roctab ybin phat, detail`, `lroc, nograph` after logit and probit; `[pw]`, `vce(robust)` | DeLong's SE is `roctab`'s default (R within 1.6e-15); the interval is area ± z·SE, **clipped to [0, 1]**; the area within 2.3e-9 of the Mann–Whitney form. `roctab` and `lroc` refuse `[pw]` (`r(101)`) | Agrees (Section 4.3; the interval clipped at 0 and 1; the ROC area, curve and its table hidden under weights) |
| Q-B3 | `estat classification` | computed (71.7% correctly classified), as in 1.0.0 | Agrees (unchanged) |
| Q-PN1 | `xtserial`; by hand `regress d.(y x…), noconstant cluster(unit)`, `regress e L.e, noconstant cluster(unit)`, `test L.e = -.5`; balanced, unbalanced with gaps, `delta(2)`, time dummies as variables, a product, `[pw]`, `i.employment` | `xtserial` equals the by-hand regressions exactly (both without an intercept, both clustered), F(1, G − 1): 36.811 balanced, 20.554 unbalanced (267 rows, 132 units), 4.269 with a time step of 2 under `xtset …, delta(2)` (without `delta(2)`: no observations, `r(2000)`), 35.676 with time dummies, 37.778 with the product. R by Section 4.4 within 5e-15. `[pw]` and factor variables refused (`r(101)`). `plm::pwfdtest(h0 = "fe")` gives 35.36 against 36.81: a variance that differs, cause not established | Agrees (Section 4.4): weights disable the test; the R reference is the by-hand computation, `pwfdtest` a reported cross-check |
| Q-PN2 | `margins, at(income_k = (20 40 60))` after `xtreg fe`, `xtreg re sa`, `xtreg be`, `regress`, `regress` on differences | "Linear prediction", with `_cons` and without the unit effects, after every estimator (R from Stata's b within 4e-16). On differences, `margins` predicts the change | Agrees (Sections 5.2, 6.2; V0-E, settled: no margins plot under first differences) |
| Q-PN3 | `margins, eyex() dyex() eydx()` of income_k after the same | fe, re, pooled: computed from that prediction (R within 2e-9, Stata differentiating numerically); **be: `eyex` and `eydx` stop with "could not calculate numerical derivatives -- discontinuous region with missing values encountered" (`r(459)`)**: 9 of its predictions are at or below 0; `dyex` computed | See Q-E1 |
| Q-E1 | `margins, eyex(x1)`, `eydx()`, `dyex()`, `atmeans`, after `regress` with 49 and with 1,998 of 2,000 predictions at or below 0; with x1 taking values below 0; `eyex(f1)`; after `tobit` with `predict(xb)` (188 latent predictions at or below 0) | after `regress` and `tobit`: computed in every case, by Section 6.1's formulas (R within 3.1e-15; at the means 3.2e-8), with very large SEs where predictions approach 0 (9.10 for eyex = −0.45). After `xtreg, be`: refused (Q-PN3). A factor: refused (`r(198)`) | **Contradiction**: Section 6.2 follows "what Stata does", and Stata computes after `regress` and `tobit` but refuses after `xtreg, be`. Section 17.3, V1-E. Factors: agrees |
| Q-E2 | `margins, at(x1 = (-2(1)2))` (average and `atmeans`), `at(x1 = … f1 = (1 2 3))`, `dydx(x1) at(x2 = …)`, `eyex(x1)` after logit with c.x1#c.x2; ologit `predict(outcome(1))`, `outcome(5)`; tobit `ystar(0,15)`, `e(0,15)`, `pr(0,15)` | every value equals Section 5's computation from Stata's b: the average with x set (R within 6e-15), `atmeans` with x2 at its mean, the product x1·mean(x2) and the factor at its shares, 1.1.0's convention (within 7e-9), lines with the factor set in every row (`_at` ordered with x1 slowest), the effect with the moderator set; the ordered and Tobit statistics within 6e-16 | Agrees (Sections 5.1 to 5.3, 6.1). Every family and term kind is pipeline 92's |
| Q-E3 | `predict, pr(k)` averaged, `pr(4, .)`, after poisson, nbreg, zip, zinb (with exposure, inflation on x2 and f1); a weighted average | each equals R's average of the model's probabilities (within 1.8e-15; ZIP's and ZINB's include the inflation) | Agrees (Section 5.4) |
| Q-K1 | `linktest` after logit and probit (model-based, `vce(robust)`, `vce(cluster)`, `[pw]`), poisson, nbreg, tobit, truncreg, intreg, fracreg; the refit by hand | **The refit carries the weights but not the SE type, limits or exposure**: its code runs `cmd y _hat _hatsq [e(wtype) e(wexp)] if e(sample), <options typed on linktest>`. After `vce(robust)` or `vce(cluster)` the default t is the model-based refit's (−0.38571 for logit; by hand −0.38571), and the robust one only with `linktest, vce(robust)` (−0.40621); `[pw]` carried (−0.22323, by hand the same). After `tobit` and `truncreg` the default refit has no limits (t 3.127 and 4.188), with `linktest, ll(0) ul(15)` / `ll(250)` 1.565 and 0.501. **`fracreg`: "not possible after fracreg" (`r(131)`); `intreg`: refused (`r(198)`)** | **Contradiction**: Section 4.6 refits with the analysis's SE type and limits and cites `linktest` as the reference for every family listed. Section 17.3, V1-F and V1-G |
| Q-K2 | `linktest` after `poisson …, exposure(months_observed)` | `_hat` is `predict, xb`, which **includes** the offset (its mean less `xb nooffset`'s is the mean log exposure exactly); the default refit has no exposure (t 1.480, by hand the same); `linktest, exposure()` adds it again (t 4.807) | **Contradiction**: Section 4.6 takes $\hat\eta$ without the offset and refits with it. Section 17.3, V1-F |
| Q-K3 | `linktest` after `ologit`, `oprobit` | computed (t −1.476 and −1.244) | Agrees: Ordered Regression gets the link test (Section 4.6's condition met) |
| Q-P1 | `estat gof` after `poisson` on `ynonint` | deviance 2817.789, Pearson 3202.458, df 1995: Section 2.3's formulas from Stata's b within 2.5e-13 | Agrees: nothing changes in the Goodness of Fit table |

**Settled.** Each contradiction above was settled by the owner on 2026-11-21 (Section 17.3: V1-A to V1-G), and Sections 3, 4.2, 4.6, 6.2, 8, 11 and 13 follow the decisions.

**Artifacts of the do-files, not answers:** in `v12_stata_binreg.do`, after two `estat gof, group() table` calls, `lroc` and `estat classification` found "no observations" (`r(2000)`), and the exported data held two empty rows (the R check drops them); the same commands ran in a fresh state. `truncreg` did not converge at `tolerance(1e-14)` here (`r(430)`), so Q-K1 used its defaults; pipeline 91 needs its own convergence plan for truncated regression, as 1.1.0's pipeline 82 had.

**Note added 2026-11-22: Q-E1, how `margins` treats a covariate at or below 0** (the owner's decision of 2026-11-22, which asked for it after 93c's report of `margins`' own elasticities disagreed; the disagreement was a defect in 93c's report, Section 11.2). `validation/exploration/v12_stata_eyex_margins.do` (run in Stata 19 SE, batch mode, into `V12_OUT`) computes `margins, eyex() dyex() eydx()` of x1 and x2 and pipeline 93's Mata engine on the same fits, after `regress` on the 1.1.0 terms data (`sim_terms_ols`), for seven models: A, pipeline 93's model with every term kind, x1 (−2.61 to 3.80) and x2 (−2.56 to 5.09) as they are; B, the same with x1 shifted to be positive in every row (1 to 7.41); C and D, main effects, x1 as it is and shifted; E, F and G, one `c.x1#c.x2`, one `c.lninc#c.x1`, one `c.x1#c.x1`, x1 and x2 as they are.
- In all 84 values (b and se of eyex, dyex and eydx of x1 and x2, in the seven models), `margins` equals the engine within $5.1 \times 10^{-15}$ relative, for the covariate positive in every row and for those with values at or below 0 alike.
- [R] margins (Methods and formulas) defines eyex $= \partial \ln f/\partial \ln x$, dyex $= \partial f/\partial \ln x$ and eydx $= \partial \ln f/\partial x$, computed numerically, for continuous covariates, and says nothing of $x \le 0$. Its values are $x \cdot (\partial f/\partial x)/f$, $x \cdot \partial f/\partial x$ and $(\partial f/\partial x)/f$ whatever the sign of $x$: computed, never refused or blanked. That is inferred from these results, not read in Stata's source.
- This agrees with Q-E1's row above ("with x1 taking values below 0 … computed in every case, … R within 3.1e-15"), and Section 6.2's rule for a covariate at or below 0 ("changes nothing") stands as written (the owner, 2026-11-22).

---

## 11. Validation

**The decision rule** is CONVENTIONS 7's, unchanged: $10^{-6}$ relative, with the absolute fallback ($10^{-8}$, or $10^{-10}$ for $p$-values) when the reference is below $10^{-6}$; covariances on the correlation scale. New references are committed immutable and recorded in `SHA256SUMS` in the same commit (hard rule 1), before the module code that uses them (Plan). Every pipeline follows the phase template's Stage A, into a scratch folder named by `RAIDERMETRICS_REF_DIR`, then Stage B. **Rerun comparison classes are not fixed here:** V1 derives each from a trial rerun into a scratch folder (rule 10 from 1.1.0). **Before launching** any new reference or Monte Carlo script, its slowest block is timed on one case and the full run projected (rule 16 from 1.1.0).

**Packages:** `lmtest` 0.9-40, `sandwich` 3.1-3, `marginaleffects` 1.0.0, `plm` 2.6-7 and `censReg` 0.5-40 are already pinned in `validation/r_validation_packages.csv` **[verified: source]**, so no package is added, to the manifest or to `DESCRIPTION` (Plan, "No dependencies").

### 11.1 Data

- **Bundled data** (`validation/data/sim_*.csv`, the Data Library's): every new item on the analysis's own example, so the README's numbers and the UI items come from the references.
- **1.1.0's terms data** (`validation/data/sim_terms_*.csv`, pipeline 74a): every plot, elasticity and test with every 1.1.0 term kind (covariate × covariate, factor × covariate, factor × factor, square, log, IHS), so the term record is exercised (Plan, "How the work is organized").
- **New simulated data, `validation/87a_simulate_diag.R`** (committed; hard rule 4), each with a known departure, for the references' non-null cases: `sim_diag_ols.csv` (heteroskedastic and skewed errors, $n = 300$; and a 2,001-row copy for Shapiro–Wilk's range), `sim_diag_tobit.csv` (latent errors heteroskedastic in x1, and a second outcome with skewed errors), `sim_diag_binary.csv` (a misspecified link, for Hosmer–Lemeshow and the link test), `sim_diag_panel.csv` (AR(1) idiosyncratic errors, $\rho = 0.5$, gaps in 20 units). The bundled `data/` files are not changed (hard rule 7).

### 11.2 Pipelines (numbered from 87; file names planned)

| No. | Pipeline | Stata | Independent R | Compare |
|---|---|---|---|---|
| 87a | Simulated data | | `87a_simulate_diag.R` | |
| 87 | Linear diagnostics and the Q-Q points | `87_stata_ols_diag.do` (`estat hettest`, `sktest`, `swilk`; White, VIF and RESET **computed in the do-file in double** (rule 5 from 1.1.0: `estat imtest`, `estat vif` and `estat ovtest` hold their intermediates as float, Q-L4, Q-L5), the `estat` values reported beside them; `qnorm`'s points generated in double; a case above 5,000 rows (V1-B)) | `87b_r_ols_diag.R` (`lmtest::bptest`, `resettest`, `shapiro.test`; by hand; **Royston's algorithm by hand** for the case above 5,000 rows, where `shapiro.test()` stops) | `87c_compare_ols_diag.R` |
| 88 | Tobit and interval: heteroskedasticity and the CM statistic | `88_stata_limreg_diag.do` (`intreg, het()`; the CM statistic computed in the do-file; `tobcm` for the cases it supports, pinned) | `88b_r_limreg_diag.R` (`limreg_r_lib.R`; the heteroskedastic ML and the CM statistic by hand) | `88c_compare_limreg_diag.R` |
| 88d | The bootstrap validation, B = 9,999 (Section 11.3) | `88d_stata_cm_boot.do` (its own bootstrap) | `88e_r_cm_boot.R` (Section 4.2's draws) | `88f_compare_cm_boot.R` (the binomial bound) |
| 89 | Binary: ROC area, Hosmer–Lemeshow, the ROC points, the link test | `89_stata_binreg_diag.do` (`roctab, detail`; `estat gof, group() table`; `lroc`; `linktest`) | `89b_r_binreg_diag.R` (by hand; `glm`) | `89c_…` |
| 90 | Panel serial correlation | `90_stata_panel_serial.do` (`xtserial`, pinned; the two regressions by hand) | `90b_r_panel_serial.R` (**by hand**, Section 4.4, the independent reference; `plm::pwfdtest(h0 = "fe")` reported as a cross-check only: it differs by about 4% on the bundled panel, Q-PN1) | `90c_…` |
| 91 | Link tests of the other families; Poisson's `estat gof` on a non-integer outcome | `91_stata_linktest.do` (`linktest, <vce and limits typed>`; the refit written out for `fracreg` and `intreg`, V1-G). **Truncated regression's convergence plan:** `truncreg` does not converge at `tolerance(1e-14)` on the bundled data (`r(430)`, Section 10.1); its fits run at `tolerance(1e-10) ltolerance(1e-12) nrtolerance(1e-10)`, then `ml` with the truncated log likelihood from that estimate (1.1.0's pipeline 82 method), and the do-file checks that the gradient's largest element is below $10^{-8}$; a fit that misses it stops the do-file | `91b_r_linktest.R` (`glm`, the R-equivalent fits) | `91c_…` |
| 92 | The plot grids: margins (average and at the means; lines by factor and by moderator; each scale), effects, and the counts plot's bins | `92_stata_plot_grids.do`: the grids and their delta-method SEs **computed in Mata from the analytic derivatives** (`diag_stata_mata.do`, on 1.1.0's `terms_stata_mata.do` and `terms_stata_mi.do`; 1.1.0's X1-F: `margins`' numerical `dydx()` is about $10^{-8}$ off), `margins, at()` and `dydx() at()` kept as reported cross-checks (`x_` blocks); `predict, pr(k)` and `pr(k, .)` for the counts | `92b_r_plot_grids.R`: **by hand from the 1.1.0 R library** (`terms_r_lib.R` with the 1.0.0 and 1.1.0 fits, through `diag_r_lib.R`), the judged reference; `marginaleffects` a reported cross-check where it applies (the owner, 2026-11-21) | `92c_…` |
| 93 | Elasticities | `93_stata_elasticities.do`: eyex, dyex and eydx, averaged and at the means, computed in Mata from the analytic derivatives (as 92), `margins, eyex() dyex() eydx()` kept as reported cross-checks | `93b_r_elasticities.R`: by hand from the 1.1.0 R library, the judged reference; `marginaleffects` a reported cross-check where it applies | `93c_…` |
| 94 | Size and power (Section 11.4) | | `94_mc_diag_size_power.R` (`mc_run()`) | in the script |

*Note (Q3 of 1.4.1, 2026-12-05):* since Q2 of 1.4.1, `87_stata_ols_diag.do` includes the library `validation/sw_n3_stata_lib.do` (`sw_n3`: Shapiro-Wilk's exact p-value and z at n = 3, from `swilk`'s W), and takes W, z and p from `swilk` for every other n; its restated block was removed (Section 11.7; PATCH_1_4_1_SPEC.md Section 4).

**Pipelines 92 and 93: the design** (V1; accepted by the owner on 2026-11-21, with the bundled-data cases the owner added that day):
- **The terms data, every family, model and case of pipeline 85's Part A** (`diag_stata_fits.do`, `diag_r_lib.R`), with one model holding every term kind of Section 11.1: `x1 x2 i.f1 i.f2 lninc ihsw c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.lninc#c.x1 c.ihsw#c.ihsw` (covariate × covariate, factor × covariate, factor × factor, a square, a log and an IHS covariate; lninc = ln(income), ihsw = asinh(wealth)). The Tobit cases are 85's (both limits, 0 and 4, under every SE and weight case; the lower limit 0 only; the upper limit 4 only) and two more: `nzlow_oim`, a nonzero lower limit with an upper one (max(ycens, 1) censored at 1 and 4), and `nzlower_oim`, a nonzero lower limit only (the same outcome censored at 1).
- **The grids** (Section 5.1): 50 points from the minimum to the maximum over the estimation sample. Margins plot (92): on x1, averaged (`mp_x1`) and at the means (`mpm_x1`); lines by the factor f1 (`mpf_x1`) and by the covariate x2 at its default values (`mpz_x1`); on income, **a log-term axis variable** (`mp_inc`). Effect plot: x1 across x2's grid (`ep_x1_x2`) and across income's (`ep_x1_inc`, a log moderator); the factor f1's discrete changes across x2 (`ep_f1_x2`, a focal factor); x2 at each level of f1 (`ep_x2_f1`, **a factor moderator**). Every scale: the Tobit family's xb, pr, e and ystar (truncated: xb, pr, e), each category of Ordered and Multinomial. Under first differences only the effect blocks (V0-E).
- **The counts plot** (92): for the count models, the average $\Pr(y = k)$ and $\Pr(y \ge k)$ for $k = 0, \ldots, 20$, so the last bin, "$K$ or more", is referenced for any cap $K$ (CD5's cap is at most 20).
- **Elasticities** (93): eyex, dyex and eydx of x1, x2, income and wealth (income and wealth in their own units, through the chain rule), averaged (`el_avg`) and at the means (`el_means`), every scale; under first differences dyex only (V0-E).
- **The bundled-data cases** (spec `bundled`; the owner, 2026-11-21): each analysis's README example (main effects, its default model and link: Linear; Binary logit; Ordered logit; Multinomial logit; Fractional logit; Poisson, NB2, ZIP, ZINB; Tobit, Truncated, Interval; Panel fixed effects), at the model-based SEs and at the analysis's default SE type where that differs (Linear HC1, Fractional robust, Poisson and ZIP robust, Panel clustered). The margins plot on its first covariate, averaged and at the means (`mp`, `mpm`); the effect plot of its first covariate across its second (`ep`), the pair the README's syntax example uses; the counts (`cnt`); and the elasticities of every covariate (`el_avg`, `el_means`).
- **Judged:** b and se of every block, Stata's Mata engine against the R reference, under the decision rule; the `x_` blocks reported.
- **The `x_` blocks are matched by spec as well** (family, model, case, spec, eq, term, col, quantity; the owner, 2026-11-22). Stata writes them for the terms data only, and several bundled cases share family, model and case with a terms-data case; 93c's first Stage A report matched without spec and paired 216 terms-data rows with bundled rows of other covariates, a largest difference of 163 times. With spec, Stage A reported (V1, 2026-11-22): `x_mp_x1` 15,000 values, largest relative difference $1.03 \times 10^{-9}$; `x_ep_x1_x2` 15,300, $5.22 \times 10^{-8}$; `x_el_avg` (`margins`' own eyex, dyex and eydx of x1 and x2) 1,764, $1.48 \times 10^{-6}$ (genprobit; genlogit $2.5 \times 10^{-7}$, the others at or below $5.6 \times 10^{-8}$), `margins`' numerical derivative (1.1.0's X1-F). They stay reported, not judged.
- **The Tobit family's analytic Jacobians** (the owner, 2026-11-22). Every Tobit, truncated and interval case of 92b and 93b uses `diag_r_lib.R`'s `dg_lim_model()`: 1.1.0's `tm_lim_model()` (`terms_r_lib.R`, not edited, so 1.1.0's pipelines keep their code path) with analytic Jacobians of the averages, the effects and the elasticities, from `limreg_r_lib.R`'s derivatives of each statistic in $\mu$ and $\ln\sigma$, by the chain and quotient rules. numDeriv's Jacobian, which 92b and 93b used first, failed 93c at 16 xb-scale elasticity SEs of the weighted Tobit cases (5.4e-3 and 1.05e-2 relative): those divide by a prediction as small as $6.8 \times 10^{-5}$, near the pole at xb = 0. The check before use, on V1's Stage A fits:
  - against Stata's Mata engine, an independent analytic computation: 48,067 Tobit-family SEs, largest relative difference $2.04 \times 10^{-10}$ ($2.90 \times 10^{-11}$ in the weighted cases); every b identical;
  - against numDeriv, the 17 cases other than the two weighted Tobit cases (away from the pole): at or below $2.4 \times 10^{-9}$ in 13; intreg `oim` $4.46 \times 10^{-9}$, `robust` $5.03 \times 10^{-9}$ and `cluster` $1.21 \times 10^{-8}$; tobit `upper_oim` $6.66 \times 10^{-7}$, on pr-scale SEs of order $10^{-7}$ (about $2 \times 10^{-13}$ absolute). numDeriv's own value moves by more than the analytic one's distance from Stata as its step changes (tobit `two_oim`, `mpm_x1`: $1.2 \times 10^{-9}$ at the default steps, $4.9 \times 10^{-8}$ smaller, $3.0 \times 10^{-10}$ larger). The owner accepted the check on 2026-11-22;
  - the weighted cases near the pole: numDeriv up to $1.06 \times 10^{-2}$ off, the analytic values equal to Stata's as above.

  With it, 92b's serial run fell from 177.0 to 43.8 min (Stage A), so the Tobit family stays in 92b. Every row outside the Tobit family, and the Tobit family's keys and b, are `identical()` to the first Stage A run's.
- **The multinomial probit's R part** (both pipelines) runs in a script of its own, `92d_r_mnprobit.R`: its grids take about 38 minutes a case in R, so its five cases run as `mc_run()` replications (the owner, 2026-11-21: a split script when the probit's run projects at 6 hours or less). 92c and 93c read its files with 92b's and 93b's.

**Every pipeline do-file reloads its data before each command block** (`use …, clear` at the start of every block that fits a model; the owner, 2026-11-21, after the artifact of Section 10.1, where `estat gof … table` added rows to the data in memory). Estimates are posted to the reference file from that block alone.

**What each references:** every new statistic of Sections 3 to 6, for every SE type and with weights where defined (Q-L1 to Q-PN3), on the bundled data, the terms data and the new data; and the numeric edge cases of Section 13.

**Rerun order before the gate** (decision 12 reruns every pipeline; these after 1.1.0's): 87a, then 87 to 93 (each family's do-file, R script and compare script; 88d to 88f after 88), then 94.

### 11.3 The bootstrap validation (fixed before any run; Plan)

Stata's and R's random numbers differ, so bootstrap p-values cannot match exactly. The **statistic** CM is matched exactly under the decision rule. The **p-value** is judged as follows, for each case (the bundled 401(k) data with the analysis's limits; `sim_diag_tobit.csv`'s normal and skewed outcomes; an interval case if V0-D allows it):
- **Module against the R reference: exact.** Both draw $y^*$ by Section 4.2's specification (seed, RNG kinds, one `rnorm(n)` per replicate in row order), so their replicate statistics agree under the decision rule and their p-values are identical, at B = 499 and at B = 9,999.
- **R reference against Stata: within Monte Carlo error.** With B = 9,999 replicates in each, $x_R$ and $x_S$ the counts of $\text{CM}^* \ge \text{CM}$, $\hat p_R = x_R/B$, $\hat p_S = x_S/B$, and $\tilde p = (x_R + x_S + 1)/(2B + 2)$, the case passes when
$$|\hat p_R - \hat p_S| \le 3.29\sqrt{\frac{2\,\tilde p(1 - \tilde p)}{B}} + \frac1B.$$
3.29 is the normal quantile for a two-sided 0.001 test, so a correct implementation fails one case in a thousand. The $1/B$ term covers the discreteness at small $p$. With $\tilde p = 0.5$ the bound is 0.0234; with $\tilde p = 0.05$, 0.0103; with $\tilde p = 0.01$, 0.0047. If Stata's convention is $(1 + x)/(B + 1)$ (Q-T2), both sides use it.
- A failure stops with DECISION NEEDED; the bound is not widened after a run.

### 11.4 The size and power Monte Carlo (Plan)

`validation/94_mc_diag_size_power.R`, run through `mc_run()` (CLAUDE.md, "Monte Carlo in parallel"), seed `function(r) <base> + r`, 500 replications per design, pinned:
- **designs, each under its null and one alternative:** Breusch–Pagan (both forms) and White (homoskedastic; variance in x1); RESET (linear; a square omitted); skewness–kurtosis and Shapiro–Wilk (normal; $\chi^2_3$ errors); Tobit heteroskedasticity LR and Wald (constant σ; σ in x1); the Tobit CM test (normal; skewed errors), with B = 199 inside the Monte Carlo (timed first, rule 16; the projection is in Section 9.1); Hosmer–Lemeshow and the binary link test (logit data; a probit-generated or squared-omitted alternative); the Poisson and Tobit link tests; Wooldridge's test (independent errors; AR(1) $\rho = 0.5$); and the AUC interval's coverage;
- **indicators:** each test's rejection at 5% (and the AUC interval's coverage), from the package and from the R reference;
- **pass condition** (CONVENTIONS 7): the package and the R reference agree on every indicator, and the indicator file is byte-identical whatever the number of workers. **Reported:** the rejection rates, against the binomial band for 500 replications at 5%, [0.018, 0.082] (±3.29 SE).
- **The size rule** (the owner, Stop 1, 2026-11-21; it replaces "A size outside it is a finding for Stop 2 (V6), not a failure"): **a new test whose size falls outside [0.018, 0.082] in pipeline 94 stops the phase with DECISION NEEDED.** The exception is a test named below, before pipeline 94 is run, as known in its literature to be off-size at the design's sample size, with the citation. A power or coverage figure outside its expectation is reported, not a stop.
- **Tests known to be off-size** (added in V1, before pipeline 94 exists; each with its citation): **none as of Stop 1.** The asymptotic CM test, which the literature shows to over-reject (Skeels and Vella 1999), is not one of the module's tests: the module's p-value is the bootstrap's (Section 4.2). Any test added here in V1 carries its citation and is added before `validation/94_mc_diag_size_power.R` exists.

### 11.5 The invariance check

At the end of V2, V3, V4 and V5 (every phase with code): every existing pipeline output that loads the package, script 27 and `validation/74c_compare_results.R`, rerun into scratch folders, byte-identical to 1.1.0's; the expected differences written down first (rule 7 from 1.1.0: none). The full suite then runs once on the phase's final commit (standing rule 12).

**Amended 2026-11-22 (the owner's decision 2 for V2), to match 1.1.0's practice.** Rerunning every pipeline that loads the package at the end of each of V2 to V5 would cost about 15 hours a phase (scripts 35 and 54 alone take about 10), for no added assurance in a phase that changes no existing function. **At the end of each phase with code, the check is:**
- **(a)** `git diff --name-status` against the phase's starting commit lists every changed file, against the expected differences written down first (rule 7 from 1.1.0);
- **(b)** scripts 04, 11, 27 and `74c_compare_results.R`, rerun into scratch folders, byte-identical to their committed outputs (74c: its fixed result, 115 cases, 2,546 elements `identical()` and 918 within the R3 class, 0 outside);
- **(c)** if the phase changes any existing function in `R/`, every pipeline that loads the package and reaches that function, found by searching the call graph and listed, rerun and byte-identical;
- **(d)** the full suite once, on the phase's final commit (standing rule 12).

The gate still reruns every pipeline (decision 12). The paragraph above is kept as written at V0 (rule 3 from 1.1.0).

### 11.6 R equivalent blocks (CONVENTIONS 6.4)

Each README "… in R" block gains the new items of its analysis that base R and its existing packages reproduce: Linear's tests (`lmtest`, by hand), the Q-Q points, the binary ROC area and Hosmer–Lemeshow (by hand), the link test (`glm()` refits), the Tobit heteroskedastic fit and CM statistic with its bootstrap (by hand, Section 4.2's draws), Wooldridge's test (by hand, Section 4.4; not `plm::pwfdtest()`, which differs, Q-PN1), the grids and elasticities (by hand from the block's fit, through the chain rule and the delta method, as 1.1.0's blocks do). Each is run by its existing `test-*-r-equivalent.R` (Section 12). The multinomial probit keeps its exception (no R fit).

### 11.7 Rerunning the pipelines (V1, 2026-11-22)

Written at V1 for the gate of 1.2.0, which reruns every pipeline (the plan's decision 12; CLAUDE.md, "Releasing a version", step 2). Stage B wrote the committed outputs of 87a to 93 on 2026-11-22 (commit "1.2.0: V1, pipelines 87a to 93 and their references"). The classes below come from trial reruns (rule 10 from 1.1.0), not from reading the scripts.

**The trial reruns** (the owner, 2026-11-22: Stage A serves as the trial for every pipeline whose files and inputs were byte-identical between its Stage A run and Stage B; a fresh trial rerun, into `v1_work\trialB`, for the others):

| Pipeline | Trial | Why |
|---|---|---|
| 87a; 87, 87b; 88, 88b; 88d; 89, 89b, 89c; 90, 90b, 90c; 91, 91b, 91c; the do-files 92 and 93 | Stage A (`v1_work\stageA`) | every script, every library and do-file it sources or includes, and its data unchanged since its Stage A run (by modification time against the Stage A outputs', and 87a's data byte for byte) |
| 87c, 88c, 88e | a fresh trial | they source `terms_compare_lib.R` or `limreg_r_lib.R`, whose header comments changed (V1's library-list lines) after their Stage A run; no code changed |
| 88f | a fresh trial | it reads 88e's output |
| 92b, 93b, 92d | a fresh trial | `diag_r_lib.R` changed after Stage A (`dg_lim_model()`, Section 11.2) |
| 92c, 93c | a fresh trial | their `x_` report's merge key changed (Section 11.2) |

The fresh trials read Stage B's Stata outputs and 87a's data, copied into the trial folder; every one reported what Stage B reported (0 failures; 88f all 4 cases within the bound).

**What each output must meet** (the committed copies are in `validation/data/`, `validation/reference/` and `validation/output/`):

| Script | Output | Class | Why |
|---|---|---|---|
| 87a | `sim_diag_<name>.csv`, five files | byte identity | Deterministic: fixed seeds |
| 87a | `sim_diag_<name>.dta`, five files | every value, label and format equal; the header's timestamp differs | `haven::write_dta()` stamps the time of writing (as 74a's) |
| 87 to 93, 88d | `stata_diag_<name>.dta`, eight files | every value, label and format equal; the header's timestamp differs | CONVENTIONS 7, item 2 |
| 87 to 91 | `<n>_stata_*.log`, five files | every line equal but eight: the log's path (twice), "opened on", "closed on", the "run" line with the date and time, and three lines that name the output folder: `reference folder <folder>`, `file <folder>/stata_diag_<name>.dta saved` and `wrote <folder>/stata_diag_<name>.dta: <N> rows` (the row count equal) | the `log using` logs' path, time and save lines; a rerun's `RAIDERMETRICS_REF_DIR` names a scratch folder, where the committed run names `validation/reference` |
| 92, 93 | `92_stata_plot_grids.log`, `93_stata_elasticities.log` | the same eight lines, and a ninth: `elapsed <s> s` | the do-file prints its own run time |
| 88d | `88d_stata_cm_boot.log` | the same eight lines (its `reference folder` line ends `; B = 9999`), and four more: each case's `<case>: B = 9999, converged <n>, x = <x>, <s> s`, where only the seconds differ (the converged and exceedance counts equal) | the do-file prints each bootstrap's run time |
| 87b to 93b, 88e, 92d | `r_diag_<name>.rds`, ten files | byte identity, and the SHA-256 of `validation/reference/SHA256SUMS` | Deterministic: analytic Jacobians or numDeriv's fixed steps; 88e's draws seeded (Section 4.2); `mc_run()`'s ordered results (92b, 93b and 92d) |
| 87b, 90b | `87b_r_ols_crosscheck.csv`, `90b_r_panel_crosscheck.csv` | byte identity | Deterministic |
| 87c to 93c, 88f | `<n>c_compare_*.csv` and `88f_compare_cm_boot.csv`, eight files | byte identity | Computed from the references alone |

Every compare script must report 0 failures: 87c 4,792 values, 88c 98, 88f all 4 cases within Section 11.3's bound, 89c 18,348, 90c 56, 91c 277, 92c 338,597, 93c 12,192; and the reported `x_` lines of 92c and 93c as in Section 11.2. Every R script's stderr is empty. Every do-file's log has no `r(###)`. The trials met these classes exactly: no output differed in any other way.

**The order** (Section 11.2): 87a; then each do-file, its R reference and its comparison, 87 to 93 (88d to 88f after 88), with 92d after 92b; the R scripts and do-files run pinned and in batch mode as for 1.1.0's pipelines (INTERACTIONS_SPEC.md Section 9.6, "How"), `RAIDERMETRICS_REF_DIR` naming one scratch folder for all of them, so 87a's data go there and the scripts that read them (do-files and R scripts) read them from it. Do-files 88 and 90 read `tobcm` and `xtserial` from the ado folder (Section 10.0) and stop unless their SHA-256 are the recorded ones.

**Run times** (Stage B, the repository, 2026-11-22; the do-files ran one at a time, alongside the R scripts, as in Stage A): 87a 1 s; the do-files 87 0.4 min, 88 0.4, 89 1.0, 90 0.1, 91 0.9, 92 104.2, 93 7.1, 88d 165.6 (279.7 min); the R scripts 87b to 91b 3.3 min (88e 3.0 of them), 92b 46.3, 93b 1.9, 92d 47.6 (8 workers) (99.1 min); the comparisons 0.5 min. Run one at a time, as a gate runs them, about 6.3 h. At Stage A, 92 took 85.9 min and 88d 147.0; the cause of Stage B's longer times was not investigated.

**Pipeline 94** (added in V6, 2026-11-23; Section 11.4). Its trial is V6's worker-count check (rule 10 from 1.1.0): 50 replications of every design at 3 workers and at 8, into scratch folders, gave byte-identical indicator and summary files. The full run (500 replications, 8 workers, 9.3 min) wrote the committed outputs.

| Script | Output | Class | Why |
|---|---|---|---|
| 94 | `94_mc_diag_size_power_indicators.csv`, `94_mc_diag_size_power_summary.csv` | byte identity | Deterministic: each replication's seed, `mc_run()`'s ordered results, the population ROC area from its own seed; the files do not depend on the number of workers |

It must report every design-test row agreeing (29 of 29) and every null rate in [0.018, 0.082] (14 of 14); its stderr is empty. It runs after 87b, 88b, 88e, 89b and 90b exist (it reads their function definitions, not their outputs), so last in the order above.

*Note (Q2 of 1.4.1, 2026-12-05; the owner's decision): **do-file 89's cluster-robust results depend on Stata's sort state.** Stata breaks ties in a sort with its own random-number state, `c(sortrngstate)`, which every sort advances. The link test's `vce(cluster cluster_id)` fits on the bundled data, logit and probit (blocks `link` and `x_link`, case `cluster`), run after the Hosmer–Lemeshow grouping block. When `vce(cluster)` sorts by `cluster_id`, the order it gives the tied rows moves their SEs in the last bits.*
- *Q2's first trial rerun, whose new grouping block (`xtile`, `_pctile`) sorted differently from the old one, moved 10 of those values by up to 1.12e-12 relative.*
- *Q2's probes:*
  - *the committed do-file, rerun, is bit-identical to the committed reference;*
  - *setting the old sort state before the cluster fits removes the difference.*
- *The fix: the grouping block (`dhltab`) sorts the kept rows by phat once, as the block did before, saves `c(sortrngstate)`, and puts it back with `set sortrngstate` after `xtile`, `_pctile` and the sums.*

*So **any future edit to do-file 89 above the cluster fits must leave the sort state as the reference run had it**, or those values move. The same mechanism can affect any do-file in which a `vce(cluster)` fit follows an edited block (inferred from this case, not tested elsewhere).*

*Note (Q2 of 1.4.1, 2026-12-05; QD-3 (a) of PATCH_1_4_1_SPEC.md): **the classes after 1.4.1's rewrite.***
- *1.4.1 rewrote the skewness and kurtosis test and the Hosmer–Lemeshow grouping in 87b and 89b (Q1), and in do-files 87 and 89 replaced the restated blocks by Stata's commands (Q2: `swilk` with `sw_n3_stata_lib.do` at n = 3; `xtile`, `_pctile` and `summarize`).*
- *The four reference files stay as committed (hard rule 1), so their rows above no longer hold as written.*
- *Q2's two reruns (trial A2 and run B, into scratch folders) were byte-identical to each other, apart from the `.dta` header timestamps and the logs' eight lines. Those reruns give the classes below.*

| Script | Output | Class from 1.4.1 on |
|---|---|---|
| 87 | `stata_diag_ols.dta` | every value, label and format equal, the header's timestamp aside, except block `sw` at specs n7 and n8: W equal, z and p within the R3 numerics class (largest 2.02e-14 relative). n3 and every n ≥ 12 spec are equal |
| 87b | `r_diag_ols.rds` | every value identical except blocks `sk` (24 of 32 values) and `sk_na` (14 of 16), within the R3 class (largest 1.92e-14). The file's byte identity, `identical()` and its `SHA256SUMS` line no longer hold for a rerun; the committed file's hash still does |
| 89 | `stata_diag_binreg.dta` | every value equal, the header's timestamp aside, except block `hltab10`'s exp1 (47 of 50 values), within the R3 class (largest 6.07e-15). n, obs1 and cut are equal, and so are blocks `link` and `x_link`, under the sort-state rule above |
| 89b | `r_diag_binreg.rds` | blocks `hl10` and `hl5`: chi2 and p within the R3 class, df and m identical. Block `hltab10`: exp1 within the R3 class (largest 2.8e-14 over the three blocks); n, obs1 and cut identical. Every other value identical; byte identity as for 87b |
| 87, 89 | `87_stata_ols_diag.log`, `89_stata_binreg_diag.log` | replaced by run B's logs, their home folder written `%USERPROFILE%` on the five path lines; the class above (every line equal but eight) |
| 87b, 87c, 89c, 94 | `87b_r_ols_crosscheck.csv` (unchanged), `87c_compare_ols_diag.csv`, `89c_compare_binreg_diag.csv`, `94_mc_diag_size_power_indicators.csv`, `94_mc_diag_size_power_summary.csv` | byte identity. The last four were replaced by run B's (QD-3 (a)), after a search found no reader but their writers |

*The R3 class is used here for the references, though CONVENTIONS 7 names it for module-computed values only: the references were written by the earlier code, and the cause is known, a rewrite of the same formulas. The owner's QD-3 (a) settles it, and every count, df, group and indicator matches exactly.*

*Run B against the committed files:*
- *87c: 4,792 of 4,792 pass;*
- *89c: 18,348 of 18,348 pass;*
- *script 94:*
  - *every indicator identical (14,500 rows), and 29 of 29 rows agreeing;*
  - *14 of 14 null rates in their band;*
  - *`largest_p_reldiff` of the four changed rows at most 9.24e-14 (`sk`) and 7.06e-11 (`hl`);*
  - *`bin_alt link_binary`'s 3.86e-6 unchanged, as committed.*

*Q2's run times:*
- *87a 0.9 s;*
- *do-file 87 4.3 s;*
- *87b 1.1 s;*
- *87c 0.7 s;*
- *do-file 89 6.1 s;*
- *89b 2.5 s;*
- *89c 1.9 s;*
- *94 480.8 s (8 workers).*

---

## 12. Tests (`tests/testthat/`)

| File (new unless noted) | What it checks |
|---|---|
| `test-diag-ols.R` | Section 3's tests and the Q-Q points against pipeline 87, every SE type and weights (Q-L1, Q-L2); the exact-fit and intercept-only rules; Shapiro–Wilk's range |
| `test-diag-limreg.R` | Sections 4.1 and 4.2 against pipeline 88: the LR and Wald forms, the CM statistic, the bootstrap p against the R reference exactly (same draws), the failure share, the RNG state restored after the call |
| `test-diag-binreg.R` | Section 4.3 against pipeline 89 |
| `test-diag-panel.R` | Section 4.4 against pipeline 90: balanced, unbalanced with gaps, a time step of 2, time effects, products |
| `test-diag-linktest.R` | Section 4.6 against pipelines 89 and 91, every family that has it |
| `test-plots-grid.R` | Section 5's grids against pipeline 92: every family, both `mpAt` choices, lines by factor and by moderator, every scale; the identification and log-domain rules; the counts plot equal to the frequency table |
| `test-plots-grid-ord.R`, `test-plots-grid-mnp-1.R`, `test-plots-grid-mnp-2.R` (V4) | Section 5's grids for Ordered Regression (with the generalized model), multinomial logit and the multinomial probit, split from `test-plots-grid.R` (the probit takes about 2 minutes a case) |
| `test-plots-render.R` (V4) | Section 5.8: every render function draws every plot kind from its state, under no theme, `bw` and jmvcore's themes and palettes, with no warning; FALSE without a state or with another plot's; the image sizes, the theme's colors, the labels from the state |
| `test-elasticities.R` | Section 6 against pipeline 93; factors omitted; the transformed-outcome INFO; the domain rule (Q-E1) |
| `test-diag-headless-1.R`, `test-diag-headless-2.R` (V5a: one file planned, split in two parts) | The jamovi layer: every new table, footnote, Notice and plot state word for word; visibility and `clearWith` (a cosmetic option does not clear a table); `.init()` on zero rows with every new option on; incomplete option states (rule 8 from 1.1.0); the render functions return TRUE from a state and FALSE without one. Part 1: the tables against the internal functions, with their footnotes and titles; part 2: the Notices, visibility, `clearWith`, recomputation (a stored CM bootstrap and plot values used, the display flags refreshed), `.init()` on zero rows, incomplete option states and the render functions |
| `test-legacy-1-1.R` (V5a) | The 1.1.0 file test, headless (Section 14; X8's legacy method): each 1.0.0 and 1.1.0 setting of the syntax round trip, run by 1.2.0 and by release-1.1.0's own package (the tag's source installed into a temporary library); every 1.1.0 table identical in values, every table 1.2.0 adds hidden |
| `test-diag-auxfit.R` | The auxiliary-fit audit extended (Plan): the link-test refit, the heteroskedastic fit, a bootstrap replicate and the units of Wooldridge's test, each made to fail by a mock, blanking only its own row (standing rule 9) |
| `test-plot-flags-clearwith.R` (V7b) | V7-F1 (Section 16.7): every margins and effect image's `clearWith`, read from the `.r.yaml` text and from the generated header's results, holds each display flag its analysis has, the two equal; every flag `dl_plot_state()` is given in `R/diag_layer.R` is one of them |
| `test-edge-diag-*.R` and `fixtures/edge_matrix_diag_expected.csv` | Section 13's rows in every column that has the item |
| `test-syntax-roundtrip.R` (extended) | Every new option (standing rule 10) in a fresh session: a setting per analysis with its tests, both plots with their tables, and the elasticities |
| the ten `test-*-r-equivalent.R` (extended) | Section 11.6's README additions |
| `test-invariance-1-2.R` | Every analysis with every new option at its default gives `identical()` results to the same call without the new arguments (the R objects, rule 7 from 1.1.0), on every bundled data set |
| the existing files | Unchanged (the invariance rule) |

**Skips.** No new test may skip, unless the change that adds it updates CLAUDE.md's count and list in the same commit (standing rule 5). Before the phase's one full suite, each new or changed file runs alone with `test-ascii.R` and 0 warnings (rule 11 from 1.1.0).

---

## 13. Edge-matrix rows (Plan, "Edge cases and failure rules")

Added to `tests/testthat/helper-edge-matrix.R` in V6 as `em_diag_cases()`, D01 to D20, run from new `test-edge-diag-*.R` files against `fixtures/edge_matrix_diag_expected.csv`, in every column that has the item (of the 18), at the analysis's default SEs and clustered. 1.0.0's and 1.1.0's rows and fixtures are not changed. Each cell ends in a result, a blank cell with its footnote, or the analysis's proper message, never an unhandled error.

| Case | Description | Items | Expected |
|---|---|---|---|
| D01 | intercept-only model | BP, White, RESET, VIF, link test, plots, elasticities | the tests needing regressors blank with `diag_no_regressors`; normality reports; no margins or effect plot (no covariate), with `cme_unused` or the plot's INFO; no elasticity rows |
| D02 | one covariate | VIF, White, plots | VIF 1; White on x and x²; the margins plot drawn; the effect plot needs a moderator (`cme_unused`). (Amended 2026-11-23, the owner's decision on V6-F2: the row first said "both plots drawn", which one covariate cannot give: the effect plot needs a moderator other than its focal variable.) |
| D03 | exact fit (linear, panel) | residual-based tests, Q-Q | blank with `diag_exact_fit` beside 1.0.0's `exact_fit`; VIF reports |
| D04 | a collinear or omitted column | VIF, White's auxiliary regression | the omitted column left out, df adjusted (Q-L4) |
| D05 | n outside Shapiro–Wilk's approximation range (3; 2,001; above 5,000) and below the skewness test's 8 | normality | Shapiro–Wilk shown with `sw_range` (V1-B); the skewness and kurtosis row blank below 8 with `sk_range` |
| D06 | quasi-separation handled by the binary rules; one outcome class after filtering | ROC area, HL, link test | the analysis's own rejection (1.0.0's `dep_constant` for one class, `separation_quasi` for quasi-separation); a link-test refit that separates blank with `link_fit_failed` (by a mock, `test-diag-auxfit.R`). (Amended 2026-11-23, the owner's decision on V6-F3: the row first said "ROC area and HL blank with a footnote (one class)", which never arises: 1.0.0's rule rejects one class before any diagnostic.) |
| D07 | few distinct predicted probabilities (a single binary predictor) | HL | groups collapse as Stata's do (Q-B1); fewer than three: blank with `hl_few_groups` |
| D08 | bootstrap replicates that fail (mocked) | Tobit CM | counted in `cm_failures`; above 5%, the p-value blank |
| D09 | the heteroskedastic auxiliary fit fails (mocked; and a real case: a variance predictor that separates) | Tobit heteroskedasticity | blank with `het_fit_failed`; the Tobit results unchanged |
| D10 | panel with two periods; with gaps; one usable unit | serial correlation | blank with `serial_few_units`, naming the units used |
| D11 | weights where a test is undefined | per Q-L1, Q-T2, Q-B1, Q-PN1 | blank with `diag_weights`, or the option disabled, as Stata behaves |
| D12 | an axis variable with a log term and a custom range reaching 0 or below | margins plot | the grid points at or below 0 left out, with `grid_log_domain` |
| D13 | an axis, Lines by, focal or moderator variable that does not vary within units, fixed effects and first differences | panel plots, elasticities | its effect absorbed. The effect plot follows 1.1.0's Conditional Marginal Effects table for the same Focal and Moderator: an absorbed focal drawn with every point blank, with 1.1.0's `effect_not_identified`; an absorbed moderator identified and drawn, equal to the table. The margins plot with an absorbed axis or Lines by variable drawn blank, with `effect_not_identified`. Its elasticity blank. (Amended 2026-11-23, the owner's decision in V5b: the row first blanked the effect plot for an absorbed moderator too, which 1.1.0's table identifies; the code hid all three plots with `cme_unused`.) |
| D14 | a line level or moderator value in an empty cell | Lines by, effect plot | that curve or point omitted, with `effect_not_identified` |
| D15 | predictions at or near zero (linear with a mean near 0; Tobit's latent mean) | eyex, eydx | blank with `elas_domain` when any prediction is at or below 0; dyex shown (V1-E) |
| D16 | a covariate scaled by $10^8$ and by $10^{-8}$ | every test, plot and elasticity | invariant results (the R3 rule's `em_check()` rescaling check; the axis in the covariate's units; RESET's standardized powers) |
| D17 | a custom range outside the data | margins and effect plots | drawn, with `grid_extrapolates` |
| D18 | a non-integer Poisson outcome | counts plot, link test, GoF | the counts plot suppressed with the existing Notice; the link test and GoF shown (1.1.0's parity rule) |
| D19 | a 50-level factor in Lines by, and as a factor moderator (T05's data) | margins and effect plots | 50 curves or points, within the run-time limits of Section 9.2 |
| D20 | every new option on at once, T05's model | every item | a result in every column; the time recorded against Section 9.2 |

The auxiliary-fit audit (Plan; standing rule 9) covers each new refit through a mocked failure where no data reach it (`test-diag-auxfit.R`).

---

## 14. The UI items

In each item file, both series. Every number is checked against an `expected.R` source, an estimator call or a reference, never written into an item file (CLAUDE.md, "UI suite"). Rule 9 from 1.1.0 checks the item files against this list before the full runs; rule 8 from 1.1.0 runs a targeted item for each new control in 2.7.41 during V5.

**Plots in the runner.** The runner checks tables and option states; it has no check for an Image **[verified: source: `uitest/run.mjs` names images only for its own screenshots]**. V7 adds one (a plot is present, has drawn, and its image changes when an option that clears it changes), checked first on one item file (CLAUDE.md, "UI suite": a change to the runner). The plot's numbers are checked through its plotted-values table.

*Note added 2026-11-24 (V7, Section 16.7):* the runner now has `image_drawn`, `image_changed` and `image_absent`, 92 checks a series. Its first runs found V7-F1: the display flags did not redraw the plot.

| Item file | Items (new) | Count |
|---|---|---|
| `clickthrough_ols.yaml` | V1 Breusch–Pagan, fitted then regressors; V2 White; V3 VIF with a product (the terms footnote); V4 RESET; V5 normality and the Q-Q plot; V6 weights: each test's availability (Q-L1); V7 exact fit: the blanks; V8 margins plot, one curve, band and rug, its table; V9 margins plot, lines by a factor, then by a covariate moderator with user values; V10 custom range outside the data (`grid_extrapolates`); V11 effect plot, covariate moderator, its table, then the band toggled alone (its redraw, added at V7b); V12 effect plot, factor moderator and focal factor; V13 elasticities, the three kinds, then at the means; V14 a log outcome: the elasticities' INFO (decision 10); V15 a 1.1.0 file reopened | 15 |
| `clickthrough_binreg.yaml` | V1 ROC area; V2 Hosmer–Lemeshow with its groups table, then 5 groups; V3 ROC curve; V4 link test, logit then probit; V5 margins plot, lines by f1; V6 effect plot with an interaction; V7 elasticities; V8 weights: the hidden items; V9 a 1.1.0 file | 9 |
| `clickthrough_ordreg.yaml` | V1 link test (if Q-K3); V2 margins plot, one panel then a panel per category; V3 effect plot per category; V4 elasticities per category; V5 Lines by not offered (the box absent); V6 a 1.1.0 file; V7 a numeric five-category outcome, one panel per category (the V5a review, point 6; added at V5b) | 7 |
| `clickthrough_mnreg.yaml` | V1 margins plot per category; V2 effect plot per category; V3 elasticities; V4 the probit link; V5 a 1.1.0 file; V6 the display flags (Rug, then Band) redraw the probit's margins plot, each toggle timed (the V5a review, point 1; added at V5b; since V7b, V7-F1, each toggle computes the grid again, the owner's option A) | 6 |
| `clickthrough_fracreg.yaml` | V1 link test; V2 margins plot; V3 effect plot; V4 elasticities; V5 a 1.1.0 file | 5 |
| `clickthrough_poissonreg.yaml` | V1 link test, with an exposure; V2 counts plot equal to the frequency table; V3 non-integer outcome: the counts plot suppressed, GoF shown; V4 margins plot; V5 effect plot; V6 elasticities; V7 ZIP: counts plot and margins plot; V8 a 1.1.0 file | 8 |
| `clickthrough_nbreg.yaml` | V1 link test; V2 counts plot; V3 margins plot; V4 effect plot; V5 elasticities; V6 ZINB: counts and margins plots; V7 a 1.1.0 file | 7 |
| `clickthrough_tobitreg.yaml` | V1 heteroskedasticity, LR then Wald (robust); V2 normality, bootstrap at the default B and seed; V3 a changed seed and B (the table clears, the other tables do not); V4 clustered SEs: the CM row blank; V5 link test; V6 margins plot, each statistic; V7 effect plot; V8 elasticities per statistic; V9 a 1.1.0 file | 9 |
| `clickthrough_truncatedreg.yaml` | V1 link test; V2 margins plot per statistic; V3 effect plot; V4 elasticities; V5 a 1.1.0 file | 5 |
| `clickthrough_intreg.yaml` | V1 heteroskedasticity; V2 normality (as V0-D settles: bracket codes, and the two-variable mode); V3 link test; V4 margins plot with the Marginal Effects limits, and its Notice without them; V5 effect plot; V6 elasticities; V7 a 1.1.0 file | 7 |
| `clickthrough_panelreg.yaml` | V1 serial-correlation test, each estimator; V2 unbalanced panel with gaps (units left out); V3 weights (Q-PN1); V4 margins plot under FE (the average-unit footnote), then FD (V0-E); V5 effect plot; V6 a time-invariant variable under FE (D13, amended 2026-11-23): as the focal (blank, `effect_not_identified`), as the moderator (drawn, equal to the CME table), on the margins plot's axis (blank, `effect_not_identified`); V7 elasticities, FE then FD; V8 a 1.1.0 file | 8 |
| **Total** | | **86** |

**The 1.1.0 files** (Plan, "The 1.1.0 file test"): eleven `.omv` files saved at V7 from the `release-1.1.0` build in a scratch install, kept outside the repository beside the 1.0.0 legacy files and named in each item file's `legacy:` block. Each item checks that the file opens with its 1.1.0 options and results and the new options at their defaults. Each item file's syntax-mode item gains a setting with the new options (`uitest/run_syntax.R`).

Section 9.4 gives the size of this work against the 1.1.0 gate's counts.

---

## 15. The README

Written at V8 (release step 1), from these items:
- **"What it does now"**, per analysis: the new tests, plots and elasticities, as "New in 1.2.0" lists, as 1.1.0's sections did.
- **Coverage gaps, said plainly with the reason** (Plan, "Coverage gaps users may notice"; V0's check):
  - *Multinomial Regression* gets no diagnostic test: the IIA tests (Hausman–McFadden, Small–Hsiao) are out of scope by the owner's decision of 14 November (Plan, "Out of scope"; the plan records no reason, so the README's wording of the reason is for the owner at V8); the link test does not apply to a model with several linear predictors. It gets both plots and the elasticities.
  - *Zero-inflated models* get the plots and the elasticities only: the link test and the Tobit-style tests have no single linear predictor to test, and the zero-inflation score test is planned for 1.3.0 (S0's decisions).
  - *Ordered Regression* gets the link test (if Q-K3 confirms it) besides its existing Brant test, and no other: a heteroskedasticity or normality test of the latent errors would need a model this release does not add.
  - *Truncated Regression* gets the link test but not the heteroskedasticity and normality tests (decision 5): no Stata reference exists to validate them against.
  - *Fractional Regression* gets the link test; Papke and Wooldridge's RESET-type tests remain out of scope (FRACTIONAL_SPEC.md:251; Section 1.4).
- **A section on reading diagnostics** (Plan, "A README section on reading diagnostics"): one paragraph per test, giving its null hypothesis, what a rejection does and does not imply, and its Stata counterpart. It covers pre-testing: choosing the SE type after a heteroskedasticity test is not recommended when robust SEs are the default; the Tobit tests matter more than OLS's because Tobit's estimates, not only its SEs, depend on the error assumptions.
- **The Stata equivalence and "Relation to R defaults" tables** (CONVENTIONS 6.1, 6.2), each new row verified by running R: `bptest(studentize = TRUE)` is Koenker's form; `shapiro.test()`'s range (3 to 5,000) differs from Stata's; `qqnorm()`'s plotting positions differ from `qnorm`'s; `resettest()`'s default powers (2:3) differ from `estat ovtest`'s (2 to 4); `pwfdtest()`'s default is Wooldridge's test.
- **The bootstrap**: the default B and seed, that the p-value varies slightly with the seed, and how to reproduce it in R (Section 11.6).

*Note (2026-11-24, V8):* written at V8 (release step 1): README.md's "Diagnostics, plots and elasticities" and "Reading the diagnostics" sections, a "New in 1.2.0" list in each analysis's section, and additions to "Using the syntax in R", "Stata equivalence", "Relation to R defaults" and "How it was validated" (Section 16.8). The Multinomial sentence is the owner's wording (2026-11-24): it names the IIA tests and gives Cheng and Long's (2007) finding as the reason, and the module's messages name no software and no paper. One item above was wrong: `pwfdtest()`'s default is not the test the module and `xtserial` compute. plm names both of its hypotheses Wooldridge's first-difference test; the default `h0 = "fd"` tests serial correlation in the first-differenced errors, and `h0 = "fe"` tests the module's null (no serial correlation in the errors in levels) with another variance and other df (Section 16.8, finding 1). The README's row says so.

---

## 16. Phases V1 to V8

The plan's phases (Plan, "Phases, stops, release and effort"), kept with their names; V0 does not rename them. Effort in Claude Code working days. Every phase after V0 runs with "continue if clean" clauses (Plan) **within the phase**: from one commit or stage to the next when every condition the clause names holds (standing rule 1 reads each clause literally). **Between phases CLAUDE.md governs** (it takes precedence over the plan): every phase ends with its report, and the next starts when the owner says so ("Phase template"; "Version 1.2.0", "Stops"). So the waits are Stop 1, Stop 2, every phase's report and any DECISION NEEDED. Where the plan's "the only waits are the two stops" reads otherwise, CLAUDE.md's rule is the one followed. **Settled at Stop 1 (the owner, 2026-11-21): CLAUDE.md's phase flow stands; every phase ends with its report, and the next starts on the owner's word. The plan's "only the two stops" does not apply.**

| Phase | Work | Done when | Continue if clean | Plan | Revised |
|---|---|---|---|---|---|
| V0 | This specification; the inventory; the measurements; Parts 0 to 2 of its prompt | the owner approves | **Stop 1** | 0.5 to 1 | 0.5 (done) |
| V1 | Section 10's questions (exploration do-files `v12_*`), `tobcm` and `xtserial` installed and pinned in `tools\stata_ado` with their SHA-256 recorded as gologit2's; pipelines 87a to 93 (Stage A, then Stage B), each timed first (rule 16); the trial reruns for the comparison classes (rule 10) | every grid and edge case agrees under the decision rule; 88d passes Section 11.3's bound | from Stage A to Stage B when Stage A has no failure and no DECISION NEEDED (the phase template's standing rule); any answer against this specification stops | 2 to 2.5 | 3 to 3.5 |
| V2 | Linear diagnostics (Section 3), the Q-Q data, their tests and R-equivalent additions | the new tests pass; the invariance check (Section 11.5) byte-identical | from commit to commit when its targeted test files (alone, with `test-ascii.R`, 0 warnings: rule 11) and the invariance scripts are clean (standing rule 12); any difference in an existing output stops | about 1 | 1 to 1.5 |
| V3 | The other models' tests (Section 4), the Tobit tests first; the auxiliary-fit mocks | the tests pass against 88 to 91; invariance byte-identical | as V2 | 2 to 3 | 2.5 to 3 |
| V4 | The grid engine (Section 5.1), both plots, the counts plot, the ROC curve, the tables of plotted values, base-graphics rendering, the theme check in jamovi | the tests pass against 92; invariance byte-identical; the theme screenshots taken under CLAUDE.md's screenshot rules | as V2 | 2.5 to 3 | 3 to 3.5 |
| V5 | Elasticities (Section 6) with the per-row methods; the whole jamovi layer (options, results, visibility, `clearWith`, Notices, versions), headless tests, the syntax round trip, the 1.1.0 file test, build and install in 2.7.41 | the tests pass; built and installed (hard rules 2 and 7); a targeted UI item for each new control in 2.7.41 (rule 8); invariance byte-identical; the full suite once | as V2 | 2 to 2.5 | 3 to 3.5 |
| V6 | Edge rows D01 to D20, the auxiliary-fit audit, pipeline 94, the full suite | the suite passes with the 8 known skips | **Stop 2** only if something new appears; otherwise the report | 1 to 1.5 | 1.5 |
| V7 | The runner's image check (on one item file first), the 84 UI items, the 1.1.0 files, rule 9's check of the item files against Section 14, both series at the console | every item file passes in both series | the report; rule 12's console reminder before any stop that precedes a UI run | 2 to 3 (with V8) | 2 to 2.5 |
| V8 | README and NEWS (Section 15); release step 1; the gate from a fresh clone (every pipeline, decision 12); release step 3 | `release-1.2.0` on `main`, pushed when the owner says | the owner approves the release | (with V7) | 1, plus the gate |
| **Total** | | | | **14 to 19** | **17.5 to 20.5**, plus the gate |

**The in-jamovi visual check, rescoped** (the owner, 2026-11-22, the V4 prompt's decision 3). The new plots have no options until V5, so V4 cannot show them in jamovi. V4 answers Section 5.8's open question instead: whether jamovi draws a background behind a base-graphics plot in dark mode. It checks with the existing `residPlot`, which is base graphics on a transparent background like the new plots, in 2.7.41 with the installed 1.1.0 build. V4 also renders every new plot headless, to PNG files under each jmvcore theme, for the owner to look at. The full in-jamovi check of the new plots moves to V5 (2.7.41) and V7 (both series).

**The V5 split** (the owner, 2026-11-22, the V5a prompt). V5 runs as two phases, each ending with its report:
- **V5a, headless:** the elasticities (Section 6) with their tests and the README's R equivalents, and the whole jamovi layer of all eleven analyses as Section 7 sets it (options, results, panels, wiring; Section 8's footnotes and Notices; visibility, `clearWith` and the versions), with the headless tests, the syntax round trip, the 1.1.0 file test (headless), the invariance test and a review document for the owner. No build, install or jamovi.
- **V5b:** the build and install in 2.7.41 (hard rules 2 and 7), the targeted UI item for each new control (rule 8 from 1.1.0), and the first look at the new plots in jamovi.

**Why the revision:** V1 has eight pipelines and about thirty Stata questions, more than 1.1.0's X1, which took 3 to 4 days; V4 and V5 each touch all eleven analyses, with the Tobit family's scales and the ordered and multinomial categories; the runner's image check is new work in V7.

**The gate:** 1.1.0's took about 32 h, 23 of them pipelines (CLAUDE.md, "Version 1.2.0"). The new pipelines add about 2 to 4 h (Section 9.1's bootstrap projection; pipeline 94's projection is made in V6 before it runs, rule 16), `test_local()` about 3 to 6 min, and the UI suite about 84 items at 1.1.0's rate of 0.68 min per item, about 57 min per series (Section 9.4). Expect about 36 to 40 h.

*Note (release step 3, 2026-11-26):* the gate ran in two runs (Section 16.9). The first took about 26 h 24 min: 24.5 h of pipelines, `test_local()` 20.5 min, and a UI suite that machine-wide stalls stopped. The second took about 10 h 5 min: the one-hour stall check and both UI series, 259.7 and 262.1 min of file time.

### 16.1 V2 result (2026-11-22)

Linear Regression's diagnostics (Section 3) and the Q-Q points (Section 5.5), as internal functions with their tests and the README's R equivalent, on `dev-1.2` from `2467110`. No jamovi layer (V5) and no rendering (V4).

**Files.** New: `R/ols_diag.R`, `tests/testthat/test-diag-ols.R`. Changed: `README.md` (a paragraph and the block `r-equivalent-ols-diag` after the Linear Regression terms block), `tests/testthat/test-ols-r-equivalent.R` (one new `test_that()` block) and this specification. No existing function, export or registration changes; `NAMESPACE` and `DESCRIPTION` are unchanged (the functions are internal).

**Functions** (`R/ols_diag.R`; base R and `stats` only):
- `ols_diag_design(fit, data, dep, …)`: the arguments of the `ols_fit()` call and its result, read only. It rebuilds the identified columns with `ols_prepare()` and `collinear_columns()` as `ols_fit()` finds them, the outcome on the scale fitted, the weights and the term record. It takes the residuals, fitted values and the exact-fit and constant-outcome notes from the fit. `ols_fit()` returns no design matrix, and adding one would change its result (Section 1.2).
- `ols_diag_bp(dd, vars)`, `ols_diag_white(dd)`, `ols_diag_vif(dd)`, `ols_diag_reset(dd)`, `ols_diag_normality(dd)` (skewness and kurtosis from `sktest.ado` 3.2.0's Mata code, and Shapiro–Wilk from `stats::shapiro.test()` for 3 to 5,000 rows and Royston's algorithm above) and `ols_diag_qq(dd)`. *Note (Q0 of 1.4.1, 2026-12-05): the copying audit of 2026-12-05 found that the code this statement describes followed Stata's code. 1.4.1 removes it, and phase Q1 rewrites the function from the published method alone, without reading the old code or Stata's (PATCH_1_4_1_SPEC.md and PATCH_1_4_1_INTERFACE.md). The statement records what V1 did and is not rewritten.*
- Each returns values, df, p and footnote codes (`rm_note()`), no text. The codes: `diag_weights`, `diag_cluster`, `diag_exact_fit`, `diag_no_regressors`, `sw_range`, `sk_range`, `vif_terms` and `diag_transformed_outcome` (Section 8). Two more, for rows that cannot be computed, have no Section 8 wording yet (V5): `reset_powers_collinear` (every power of the fitted values collinear with the columns, Q-L5) and `sw_too_few` (fewer than 3 residuals).

**Tests.**
- **`test-diag-ols.R`:** 12 tests, 844 expectations. It checks against both of pipeline 87's references:
  - the bundled data under every SE type, with and without weights;
  - the simulated data;
  - the terms model, including a collinear column (Q-L4);
  - the log and IHS outcomes (Q-L6);
  - x1 scaled by $10^8$ (Q-L5);
  - $n$ = 3, 7, 8, 20 and 6,000. $n$ = 4 and 2,001, which pipeline 87 does not reference, are checked against `shapiro.test()`;
  - the exact-fit, constant-outcome and intercept-only rules;
  - the clustered and weighted blanks, `reset_powers_collinear` and `sw_too_few`.

  4,776 values against each reference:

  | Item | Values | Largest relative difference against Stata | against the R reference |
  |---|---|---|---|
  | Breusch–Pagan, fitted | 15 | $1.6 \times 10^{-12}$ | $1.1 \times 10^{-13}$ |
  | Breusch–Pagan, predictors | 15 | $1.0 \times 10^{-12}$ | 0 |
  | White | 15 | $1.5 \times 10^{-12}$ | $1.6 \times 10^{-13}$ |
  | VIF | 41 | $2.4 \times 10^{-14}$ | $7.0 \times 10^{-16}$ |
  | RESET | 28 | $2.4 \times 10^{-13}$ | $1.3 \times 10^{-13}$ |
  | Skewness and kurtosis | 32 | $3.4 \times 10^{-13}$ | 0 |
  | Shapiro–Wilk | 30 | $5.2 \times 10^{-11}$ (6,000 rows) | $1.7 \times 10^{-11}$ |
  | Q-Q points | 4,600 | $2.4 \times 10^{-11}$ | 0 |

- **`test-ols-r-equivalent.R`:** one new test, 154 expectations. The README block, run after the first block for the four SE types unweighted and the two weighted, reproduces every item of `R/ols_diag.R` under the decision rule. Under clustered SEs or weights, the items blank in the analysis are NA in the block.

**The invariance check** (Section 11.5, as amended):
- **(a)** `git diff --name-status 2467110` lists exactly the files above, the expected differences written before any edit.
- **(b)** Scripts 04, 11, 27 and 74c, rerun pinned into scratch folders:
  - 04's and 11's indicator and summary files and 27's CSV are byte-identical to the committed ones (`04_coverage_mc_indicators.csv` SHA-256 `7a36fe08…`, `27_r_readme_defaults.csv` `48e18887…`);
  - 74c gave 115 cases, 2,546 elements `identical()`, 918 within the R3 class and 0 outside (76.8 s);
  - every stderr was empty.
- **(c)** Does not apply: no existing function changed.
- **(d)** The full suite once, pinned with 16 workers, on the phase's final code (2026-11-22, 16:56 to 17:08, 12.6 min):
  - 1,538 tests and 97,584 expectations (1,525 and 96,586 at V1, plus 13 tests and 998 expectations);
  - 0 failed, 0 errors, 0 warnings;
  - 8 skipped, the known 8 (standing rule 5);
  - stderr held only the start line.

  Before it, each new or changed test file ran alone with `test-ascii.R`: 18 tests, 1,378 expectations, 0 failures and 0 warnings (rule 11 from 1.1.0). This paragraph was written after the suite; the suite reads no specification.

**The owner's decisions on V2's three choices (2026-11-22, the V3 prompt).** V2 reached three choices a careful reader could have made differently and reported them after its commit (standing rule 4).
1. **The two new codes are accepted:** `reset_powers_collinear` and `sw_too_few`. V5 words them. Suggested: "RESET not computed: the powers of the fitted values are collinear with the model's predictors." and "Shapiro–Wilk needs at least 3 residuals."
2. **The transformed-outcome note is changed.** With a log or IHS outcome, `diag_transformed_outcome` goes on every residual-based Linear Regression item: Breusch–Pagan (both forms), White, RESET, both normality rows and the Q-Q points. It does not go on the VIF, which does not use the outcome. The note goes with the item's values: a row blanked by another rule (clustered SEs, weights, an exact fit) carries only its blanking code.
   - This changes Section 3.6, which named the note for Normality of the Residuals only.
   - Applied in V3 Part 0: `R/ols_diag.R`, with `test-diag-ols.R` extended. White's auxiliary regression with no identified column now carries `diag_no_regressors`, as Breusch–Pagan's did; no current case reaches it.
3. **Both notes are accepted** when weights and clustered SEs occur together (`diag_weights` and `diag_cluster`). V5 may merge them into one sentence.

### 16.2 V3 result (2026-11-22)

The other models' tests (Section 4) as internal functions with their tests, the auxiliary-fit mocks and the README's R equivalents, on `dev-1.2` from `856910f`. Part 0 (V2's decisions, Section 16.1) was committed first as `a4ba8d3`. No jamovi layer (V5) and no rendering (V4).

**Files.** New in `R/`: `limreg_diag.R`, `diag_link.R`, `binreg_diag.R`, `panelreg_diag.R`. New tests: `test-diag-limreg.R`, `test-diag-binreg.R`, `test-diag-panel.R`, `test-diag-linktest.R`, `test-diag-auxfit.R`. Changed: `README.md` (eight paragraphs and marked blocks), the seven `test-*-r-equivalent.R` files of Binary, Fractional, Count, Ordered, Tobit and truncated, Interval and Panel Regression (one `test_that()` each), and this specification. No 1.0.0 or 1.1.0 function changed. `NAMESPACE` and `DESCRIPTION` are unchanged.

**Design.** As in V2 (Section 16.1), each analysis's diagnostics rebuild the design read only:
- **The rebuilds:** `limreg_diag_design()`, `binreg_diag_design()`, `fracreg_diag_design()`, `countreg_diag_design()`, `ordreg_diag_design()` and `panelreg_diag_design()`. Each repeats its estimator's own preparation steps (the sample, the outcome, the factor levels it drops, the term engine, the identified columns), in its order.
- **The check:** each rebuild stops unless it reproduces the fit's fitted values, or for panels its row count and time step.
- **The link test's refit** is each analysis's own `*_fit()`, run on the estimation rows with `_hat` and `_hatsq` as covariates. So its existence rules, convergence rule and SE types are the analysis's.

**Functions and results** (each returns values and footnote codes, no text):

| Function | Section | Compared with | Values | Largest relative difference |
|---|---|---|---|---|
| `limreg_diag_het()`: LR, or Wald with Stata's multipliers | 4.1 | pipeline 88, six specs × oim, robust, cluster, pw | 72 | $3.8 \times 10^{-12}$ |
| `limreg_cm_stat()` | 4.2 | pipeline 88, seven specs, `ll0` included | 7 | $1.8 \times 10^{-13}$ |
| `limreg_diag_cm()`: the bootstrap p-value | 4.2, 11.3 | 88e's R reference, the same draws | see below | identical |
| `binreg_diag_roc()`: the area, DeLong's SE, the clipped interval, the ROC points | 4.3 | pipeline 89 | area 4 per case; points 4,000 | $7.9 \times 10^{-16}$; points $5.4 \times 10^{-14}$ |
| `binreg_diag_hl()`: the statistic and the groups table | 4.3 | pipeline 89, 10 and 5 groups | 4 + 40 per case | $2.2 \times 10^{-11}$ |
| `panelreg_diag_serial()` | 4.4 | pipeline 90, seven specs | 56 | $1.1 \times 10^{-13}$ |
| the link test, eight analyses | 4.6 | pipelines 89 and 91, every SE and weight case | 8 per case | $1.9 \times 10^{-9}$ (interval, pw) |

**The bootstrap identity** (Section 11.3), the module against the R reference:
- **At B = 499:** in four cases (Tobit, the bands, `dskew`, `dnorm`), and three more limit combinations (a lower limit of 1 only, 1 and 15, an upper limit of 15 only), `limreg_diag_cm()` gives the replicates converged, the count exceeding CM and the p-value `identical()` to 88e's computation. That computation was run in the test with `validation/limreg_r_lib.R`'s Newton fit.
- **At B = 9,999:** the Tobit case equals the committed `r_diag_cmboot.rds` (9,999 converged, x = 6,684, p = 0.6685).
- **The caller's RNG:** its kind and `.Random.seed` are restored, including a non-default kind and no stream at all.

**Codes added in V3** (Section 8 words them in V5): `het_fit_failed`, `cm_failures` (k, B, and whether the p-value is blank), `cm_cluster`, `cm_no_grid` (V0-D's footnote), `hl_few_groups`, `serial_few_units` (units used, units left out, blank), `link_fit_failed`, and `diag_weights` and `diag_no_regressors` as in V2.

**Two choices a careful reader could have made differently** (the report's "Choices I made"):
1. **In bracket mode, the bootstrap grid is the cut points with open cells beyond the ends,** as with two bound variables. A draw below a closed lowest bracket becomes an open interval rather than being clamped into that bracket.
2. **No link test for the generalized ordered model,** which has a linear predictor per threshold.

**The auxiliary-fit mocks** (`test-diag-auxfit.R`): a link-test refit that is rejected, errs or leaves out a column; a heteroskedastic fit that stops at its iteration limit, at a singular information or with an error; bootstrap replicates that fail (3 of 99, the p-value shown; 9 of 99, blank); and Wooldridge's units reduced to one or none. Each blanks only its own row with its code; the fit object and the other tests are `identical()` to their values without the mock (standing rule 9).

**README** (Section 11.6): one block per analysis, run after its terms block and reusing that block's `refit()`:
- Binary: the ROC area, Hosmer–Lemeshow and the link test;
- Fractional, Count, Ordered and Truncated: the link test;
- Tobit and Interval: the heteroskedasticity test, the CM statistic with its bootstrap (`survreg()` refits, the same draws) and the link test;
- Panel: Wooldridge's test, by hand.

Each block is checked against the module in every SE and weight case, the bootstrap p-value `identical()`. The paragraphs give what each test shows, Stata's `linktest` defaults and refusals (V1-F, V1-G), `tobcm`'s limits (V1-C), and the coverage gaps for Fractional, zero inflation, Ordered and Truncated. The Multinomial gap is left for V8 (Section 15).

**The invariance check** (Section 11.5, as amended):
- **(a)** `git diff --name-status 856910f` lists exactly the files above. The expected list was written after the code but before any comparison: Part 0 of the V3 prompt asked for it first, and that step was missed.
- **(b)** Scripts 04, 11, 27 and 74c, rerun pinned into scratch folders:
  - 04's, 11's and 27's outputs are byte-identical to the committed ones;
  - 74c gave 115 cases, 2,546 elements `identical()`, 918 within R3 and 0 outside;
  - every stderr was empty.
- **(c)** Does not apply: `R/ols_diag.R`, changed in Part 0, is 1.2.0's own code and no pipeline reaches it.
- **(d)** The full suite once, pinned with 16 workers, on the phase's final code (2026-11-22, 18:03 to 18:17, 13.3 min):
  - 1,571 tests and 99,339 expectations (V2's 1,538 and 97,584, plus 33 tests and 1,755 expectations);
  - 0 failed, 0 errors, 0 warnings;
  - 8 skipped, the known 8;
  - stderr held only the start line.

  Before it, every new or changed test file ran alone or in small groups with `test-ascii.R`, with 0 failures and 0 warnings (rule 11 from 1.1.0). This paragraph was written after the suite, which reads no specification.

### 16.3 V4 result (2026-11-22)

The plots' engine, data, states and render functions, their tests and the README's grids, on `dev-1.2` from `4966af3`. Part 0 (V3's decisions recorded) was committed first, as `0683541`. No jamovi options or wiring (V5).

**Files.**
- **New in `R/`:** `plot_grid.R` and `plot_render.R`.
- **Changed in `R/`:** V3's design rebuilds `diag_link.R` and `limreg_diag.R`. Each return list gained the field `te`, the effects-context parts, from the new `diag_te_parts()`; their other fields are unchanged.
- **New tests:** `test-plots-grid.R`, `test-plots-grid-ord.R`, `test-plots-grid-mnp-1.R`, `test-plots-grid-mnp-2.R`, `test-plots-render.R`, and the helpers `helper-plots.R` and `helper-readme-grids.R`.
- **Changed:**
  - `README.md`: eleven grid blocks;
  - the ten `test-*-r-equivalent.R` files whose analyses have a block: one test each;
  - this specification.
- **No 1.0.0 or 1.1.0 function changed.**

**The engine** (`R/plot_grid.R`): `plot_grid()`, `plot_margins_data()` and `plot_effect_data()`, over 1.1.0's effects machinery, read only, and one context builder per analysis. Each builder rebuilds the context that the analysis's own `te_single_effects()` or `te_setup()` call builds, through V2's and V3's design rebuilds:
- `ols_`, `binreg_`, `fracreg_`, `countreg_`, `countreg_zi_`, `limreg_`, `ordreg_`, `ordreg_gen_`, `mnreg_` and `panelreg_plot_context()`;
- Panel: fixed effects' average-unit intercept; no margins plot under first differences (V0-E).

Lines by a factor or a moderator are computed in every analysis, as pipeline 92 references them in Ordered and Multinomial too; V5 offers them where Section 5.2 does.

**Against pipelines 92 and 92d** (Stata and R, the decision rule), every family and case, and the bundled-data cases:
- **Coverage:** the margins plot averaged and at the means, lines by f1 and by x2, a log-term axis, the four effect blocks, every scale and category.
- **The four grid files:** 14 tests, 1,059 expectations, 13.4 min serially.
- **Largest relative difference against Stata,** by family, from the trial runs:

  | Family | Largest difference |
  |---|---|
  | Linear | $5.4 \times 10^{-12}$ |
  | Binary | $3.9 \times 10^{-13}$ |
  | Poisson | $4.6 \times 10^{-14}$ |
  | NB2 | $2.8 \times 10^{-11}$ |
  | ZIP | $6.7 \times 10^{-11}$ |
  | ZINB | $6.5 \times 10^{-11}$ |
  | Tobit | $5.2 \times 10^{-13}$ |
  | truncated | $3.3 \times 10^{-9}$ |
  | interval | $1.9 \times 10^{-12}$ |
  | ordered logit | $6.7 \times 10^{-13}$ |
  | ordered probit | $5.4 \times 10^{-13}$ |
  | generalized ordered logit | $1.2 \times 10^{-11}$ |
  | multinomial logit | $1.9 \times 10^{-11}$ |
  | multinomial probit | $1.3 \times 10^{-10}$ |

- **Also tested:**
  - the counts plot is the frequency table, and its predicted shares are pipeline 92's;
  - the Q-Q and ROC points against pipelines 87 and 89, with none under weights;
  - the identification rule (an empty f1 × f2 cell);
  - the log-domain rule and a custom range;
  - `cme_unused`.

**Rendering** (`R/plot_render.R`, Section 5.8):
- **Parts:** the states, `plot_image_size()` (220 pixels a panel, at least 400; the owner accepted V4's choice 1), and the five base-graphics render functions.
- **Colors** come from jmvcore's theme, with line styles for several curves.
- **Labels:** every label comes from the state, written by V5 (Section 8's axis labels, the owner's, 2026-11-22), as do the panels' category titles.
- **The render test:** 3 tests, 647 expectations.
- **For the owner:** 30 headless PNGs (six plots × five themes) in `jamovi_dev\v4_work\renders\`, drawn with the labels. The owner accepted the visual details as V4's choice 2.

**README** (Section 11.6): eleven grid blocks, `marginsGrid` and `effectGrid`, each run after its analysis's main and terms blocks and reusing their helpers:
- Linear, Binary, Fractional, Count, zero inflation, Ordered, Multinomial (logit), Tobit, Truncated, Interval, Panel (fixed effects);
- the multinomial probit keeps its exception.

Each is checked against `plot_margins_data()` and `plot_effect_data()` in its test file.

**The dark-mode check** (Section 5.8, as the owner rescoped it in Section 16): in 2.7.41, at 20:27 to 20:38, with the session on the console throughout:
- jamovi 2.7.41 has no dark appearance;
- the plot image is transparent over the white results panel;
- `%APPDATA%\jamovi` was restored identical to its snapshot.

**The invariance check** (Section 11.5, as amended):
- **(a)** `git diff --name-status 4966af3` lists the expected files, with the addendum written before the check (the two rebuilds and five more test files).
- **(b)** Scripts 04, 11, 27 and 74c, rerun pinned into scratch folders (20:40 to 20:42):
  - 04's, 11's and 27's outputs are byte-identical to the committed ones, 27 with the README changed;
  - 74c gave 115 cases, 2,546 elements `identical()`, 918 within R3 and 0 outside;
  - every stderr was empty.
- **(c)** Does not apply: no 1.0.0 or 1.1.0 function changed.
- **(d)** The full suite once, pinned with 16 workers, on the phase's final code (2026-11-22, 20:42 to 20:58, 15.7 min):
  - 1,598 tests and 101,789 expectations (V3's 1,571 and 99,339, plus 27 tests and 2,450 expectations);
  - 0 failed, 0 errors, 0 warnings;
  - 8 skipped, the known 8;
  - stderr held only the start line.

  Before it, every new or changed test file ran alone or in small groups with `test-ascii.R`, with 0 failures and 0 warnings (rule 11 from 1.1.0). This paragraph was written after the suite, which reads no specification.

### 16.4 V5a result (2026-11-22)

The elasticities (Section 6) and the whole jamovi layer of the eleven analyses (Section 7), headless, on `dev-1.2` from `f5dce68` (the V5 split, Section 16). Part 1 was committed first, as `df8b998`. No build, install or jamovi (V5b).

**The elasticities** (`R/elasticities.R`): eyex, dyex and eydx of every covariate, averaged and at the means, on every scale, with analytic Jacobians.
- **Per-row parts** (Section 6.3): each family's per-row prediction, slope and their gradients (`el_rows_*()`), beside 1.1.0's `*_te_model()`, which are not changed. The plot contexts carry them (`pc$rows`). A test checks that their weighted averages equal 1.1.0's own predictions and slopes, and their Jacobians, within $10^{-12}$, in seven families.
- **Against pipeline 93** (`test-elasticities.R`): every family, model and case of the terms data and the bundled data, 121 cases, both references. Largest relative difference from Stata $4.6 \times 10^{-11}$ (NB2). Where the module blanks eyex and eydx for a prediction at or below 0 (V1-E), the references are not compared; a covariate absorbed by fixed effects is blank (edge row D13), where the references post 0.
- **The rules:** factors omitted (`elas_factors`); no table with a log or IHS outcome (`elas_transformed_outcome`); the domain rule (`elas_domain`, with the count); dyex only under first differences (`elas_no_levels`, a new code); a covariate taking values at or below 0 changes nothing.
- **README:** an elasticity block after each of the eleven grid blocks, run by the ten R-equivalent tests: every value the module shows, both evaluations.

**The jamovi layer** (`R/diag_layer.R`, shared; each analysis calls `dl_init()` and `dl_run()`):
- **YAML:** the options of Section 7.1 in the 33 files, every analysis's `version` 1.2.0. The panels: the elasticities at the end of Marginal Effects; a Diagnostics section; a Plots section, last; Panel Regression's `serialTest` under Hausman.
- **Wiring:** the five `.b.R` files of their own and the three shared layers (`countreg_layer.R`, `limreg_layer.R`, `panelreg_layer.R`), and render methods in the six thin `.b.R` files. Each design rebuild and plot context is built once a run, only when an option needs it.
- **`terms_helper.js`:** the margins plot's supplier lists the model's variables, and its boxes clear when their variable leaves the model.
- **Recomputation:** the CM bootstrap is kept in its table's state and each plot's values in its image's state, while no option of the item's `clearWith` changes. A plot's display flags (band, rug, panels), which are not in its `clearWith`, are refreshed in the stored state when they change, and the values are not computed again (the review document's item 1).
  - *Note added 2026-11-24 (V7b):* the refresh of the flags in the stored state did not redraw the plot in jamovi (V7-F1, Section 16.7). The flags are now in each plot image's `clearWith`, and the values are computed again when one changes (the owner's option A).
- **Wording:** Section 8's, with the owner's suggestions for `reset_powers_collinear` and `sw_too_few`; the wordings Section 8 lacks were proposed in the review document (`jamovi_dev\reports\2026-11-22_2229_V5a_review.md`).

**Tests** (each new or changed file run alone with `test-ascii.R`, 0 failures, 0 warnings; rule 11 from 1.1.0):
- `test-elasticities.R`: 12 tests, 1,529 expectations;
- the ten R-equivalent files with the elasticity blocks: 49 tests, 15,052 expectations;
- `test-diag-headless-1.R` and `-2.R`: 17 tests, 986 expectations;
- `test-invariance-1-2.R` and `test-legacy-1-1.R` (the 1.1.0 file test, headless, against release-1.1.0's own package): 5 tests, 1,250 expectations;
- `test-syntax-roundtrip.R` with eleven 1.2.0 settings, every new option of each analysis set away from its default: 5 tests, 638 expectations;
- the existing headless files, unchanged, after two fixes in the layer (the Tobit family's elasticity tables had listed their statistic's checkbox in `clearWith`; and 74 non-ASCII bytes the writing tool had made of escapes).

**The invariance check** (Section 11.5, as amended):
- **(a)** `git diff --name-status f5dce68` lists the expected files and two test helpers not on the list, `helper-readme-grids.R` and `test-syntax-roundtrip.R`. No estimator, `*_te_model()`, `terms_*.R` or `*_diag.R` file changed.
- **(b)** Scripts 04, 11, 27 and 74c, rerun pinned into scratch folders (22:30 to 22:32): 04's, 11's and 27's outputs byte-identical to the committed ones; 74c 115 cases, 2,546 elements `identical()`, 918 within R3 and 0 outside; every stderr empty.
- **(c)** Does not apply: no validation script reaches a changed function (the call graph searched before any code; the expected-differences list in `jamovi_dev\v5_work\`).
- **(d)** The full suite once, pinned with 16 workers, on the phase's final code (2026-11-22, 22:32 to 22:48, 16.5 min):
  - 1,624 tests and 106,380 expectations (V4's 1,598 and 101,789, plus 26 tests and 4,591 expectations);
  - 0 failed, 0 errors, 0 warnings;
  - 8 skipped, the known 8;
  - stderr held only the start line.

  This subsection was written after the suite, which reads no specification.

### 16.5 V5b result (2026-11-23)

The owner's wording decisions, the build, the new UI items in 2.7.41, and the first look, on `dev-1.2` from `4b1f46d` (V5a). Only 2.7.41 was opened; 28.14 is V7's.

**Part 0, the owner's wordings** (commit `a9d4e17`): the elasticity labels and "Other variables" in the eleven `.a.yaml` files (the generated headers carry no option titles and were unchanged); RESET's option title; the kinds note, `diag_cluster` and the three not-drawn Notices in `R/diag_layer.R`, with every test copy (standing rule 3); Section 8's note; CLAUDE.md's stated exception to the plot-state rule.

**Two code fixes, each in its own commit:**
- `1c4b7c7`: under fixed effects with clustered SEs (the default) the Wooldridge row was added to a hidden Specification Tests table; `dl_serial()` now shows the table (found while writing panelreg V1).
- `9cde12f`: a covariate absorbed by fixed effects or first differences was refused by the plots' gates, so the effect and margins plots were hidden with `cme_unused`'s Notice (found by panelreg V6). The owner's decision of 2026-11-23 amended edge row D13 (Section 13): the effect plot follows 1.1.0's Conditional Marginal Effects table for the same Focal and Moderator (an absorbed focal drawn blank with `effect_not_identified`; an absorbed moderator identified, equal to the table); the margins plot with an absorbed axis or Lines by variable drawn blank, with `effect_not_identified`.

**The builds** (hard rules 2 and 7; `%APPDATA%\jamovi` snapshotted before and restored after each session, identical outside `modules`): three builds and installs into 2.7.41, the last of `9cde12f` (2026-11-23, 1.5 min, `Built` 15:26:27 UTC). Each `.jmo` has 54 entries, the same names as 1.1.0's (the terms helper is bundled into `ui/*.js`); the only package under `R/` is raidermetrics; no development-only file; no `temp/` left behind. The development build stays installed.

**The items** (Section 14, as updated): 75 new items in the eleven files, Section 14's items less the eleven 1.1.0-file items (V7's), plus ordreg V7 and mnreg V6. Rule 9 from 1.1.0: the files were checked against Section 14 item by item; rule 8: every new control is exercised:

| Control | Items |
|---|---|
| `bpTest`, `bpVars` | ols V1 |
| `whiteTest` | ols V2 |
| `vif` | ols V3 (and V6, V7) |
| `reset` | ols V4 (and V6) |
| `normTests`, `qqPlot` | ols V5, V6 (weights), V7 (exact fit) |
| `rocArea`, `rocPlot` | binreg V1, V3, V8 |
| `hlTest`, `hlGroups`, `hlTable` | binreg V2 (and V8) |
| `linkTest` | binreg V4, ordreg V1, fracreg V1, poissonreg V1, nbreg V1, tobitreg V5, truncatedreg V1, intreg V3 |
| `hetTest` | tobitreg V1, V3; intreg V1 |
| `cmTest` | tobitreg V2, V3, V4; intreg V2 (both modes) |
| `cmReps`, `cmSeed` | tobitreg V3 |
| `serialTest` | panelreg V1, V2, V3 |
| `countsPlot` | poissonreg V2, V3, V7; nbreg V2, V6 |
| `marginsPlot`, `mpVar`, `mpTable` | ols V8 to V10, binreg V5, ordreg V2, V5, V7, mnreg V1, V4, V6, fracreg V2, poissonreg V4, V7, nbreg V3, V6, tobitreg V6, truncatedreg V2, intreg V4, panelreg V4, V6 |
| `mpLines`, `mpLineValues` | ols V9 (a factor, then a covariate at user values), binreg V5 |
| `mpAt` | ols V8, fracreg V2 |
| `mpRange`, `mpMin`, `mpMax` | ols V10 |
| `mpBand`, `mpRug` | ols V8, mnreg V6 |
| `mpPanels` | ordreg V2, V7; mnreg V1 |
| `mpStat` | tobitreg V6, truncatedreg V2, intreg V4 |
| `effectPlot`, `epTable` | ols V11, V12, binreg V6, ordreg V3, mnreg V2, fracreg V3, poissonreg V5, nbreg V4, tobitreg V7, truncatedreg V3, intreg V5, panelreg V5, V6 |
| `epRange`, `epMin`, `epMax`, `epBand` | ols V11 |
| `epStat` | tobitreg V7, truncatedreg V3, intreg V5 |
| `eyex`, `dyex`, `eydx` | ols V13, V14, binreg V7, ordreg V4, mnreg V3, fracreg V4, poissonreg V6, nbreg V5, tobitreg V8, truncatedreg V4, intreg V6, panelreg V7 |
| `elasAt` | ols V13, fracreg V4 |
| the margins plot's supplier (`terms_helper.js`) | every item that assigns from it |

The runner gained one thing: a label suffix `#n` for the n-th control of a repeated label ("Table of plotted values", "Range", "Other variables", the Tobit family's "Statistic"), in `uitest/lib/jamovi.mjs`; it was checked on the whole ols file.

**The runs in 2.7.41** (the session on the console throughout each run; `hold_awake.ps1` logging):

| Item file | Items | Checks | Time |
|---|---|---|---|
| ols (the whole file, the runner change's check) | all | 428 | 27.9 min |
| binreg | V1 to V8 | 42 | 5.0 min |
| ordreg | V1 to V5, V7 | 24 | 4.3 min |
| mnreg | V1 to V4, V6 | 27 | 7.5 min |
| fracreg | V1 to V4 | 12 | 3.3 min |
| poissonreg | V1 to V7 | 22 | 5.0 min |
| nbreg | V1 to V6 | 17 | 4.7 min |
| tobitreg | V1 to V8 | 41 | 6.6 min |
| truncatedreg | V1 to V4 | 16 | 3.1 min |
| intreg | V1 to V6 | 22 | 5.8 min |
| panelreg | V1 to V7 | 37 | 6.6 min |

Every file passed, every check. Two files failed first and were rerun from their start: ordreg (V2 checked that the plotted-values table never blanks, but a table whose rows `.run()` adds is rebuilt at every rerun; the check was removed in ordreg and mnreg, the values still checked) and panelreg (V3, a label's comma split an unquoted key; V6, the D13 fix above). 0 page errors, 0 reverts, no screenshot timeout; one helper gap (ols, 9.02 s) and, in mnreg, the runner held 59.4 s with the helper's clock unbroken.

**The display flags** (mnreg V6, the V5a review, point 1): the multinomial probit's margins plot took 37.3 s to draw; ticking and unticking Rug, then Band, took 11.5 to 12.4 s each, with the plotted values unchanged. The probit fit alone takes 10.6 s headless, so each toggle is jamovi's `.run()` refitting and redrawing from the stored state; the grid is not computed again.

*Note added 2026-11-24 (V7b):* the plot was not redrawn by those toggles: jamovi kept the old picture (V7-F1, found by V7's image check, Section 16.7). The times above measure `.run()` without a redraw. Since V7b each toggle clears the image and computes the grid again.

**The first look:** 84 screenshots of the eleven analyses (`jamovi_dev\v5_work\screens`), 1600 by 1000 pixels each, no two alike (SHA-256), every image opened and described. The one normality table reads well (two rows, each test's columns plain), so it stays one table (the V5a review, point 3). Findings for V6: the multinomial margins plot's legend sits over the curves at the top left; the panelled plots' tick labels are very small; Ordered's elasticity table is wider than the results pane.

**The invariance check:**
- **(a)** `git diff --name-status 4b1f46d` lists the expected files, with `R/plot_grid.R` (the D13 fix, with its own expected-differences list written before the code) and `uitest/lib/jamovi.mjs` (the `#n` suffix), which the list did not name; the generated headers did not change.
- **(b)** Scripts 04, 11, 27 and 74c after each code fix (the last on 2026-11-23, 09:20 to 09:22): 04's, 11's and 27's outputs byte-identical to the committed ones; 74c 115 cases, 2,546 elements `identical()`, 918 within R3 and 0 outside; every stderr empty.
- **(c)** No estimator, `*_te_model()`, `terms_*.R` or `*_diag.R` file changed.
- **(d)** The full suite once, pinned with 16 workers, on the phase's final code (2026-11-23, 10:30 to 10:47, 17.2 min): 1,625 tests and 106,405 expectations (V5a's 1,624 and 106,380, plus Part 0's 1, the Wooldridge test's 2, and the D13 test, 1 test and 22 expectations); 0 failed, 0 errors, 0 warnings; 8 skipped, the known 8; stderr held only the start line.

  This subsection was written after the suite, which reads no specification.

### 16.6 V6 result (2026-11-23)

Hardening, on `dev-1.2` from `4d4c3b1` (V5b), pushed first (the owner's decision 1). No jamovi and no Stata.

**Part 0, the owner's visual fixes** (decision 2; commit `3227ac6`; `R/plot_render.R` and `dl_init()`'s sizes only):
- **(a)** `par(mfrow)` with three or more rows sets `cex` to 0.66 (checked; `layout()` too). Each panel of Ordered and Multinomial's plots now draws at cex 1, with tighter margins and both axis titles and its panel title on every panel (the vertical one per panel, Section 8's V4 decision). Panels squeezed into the one-panel size (a numeric outcome, the V5a review's point 6) keep a smaller text, not below 0.66.
- **(b)** The margins, effect and counts plots draw their legend in a strip below the plot, in a layout cell of its own, never over the data; `.init()` sizes the image for it from what it knows (the categories, a Lines by factor's levels or a covariate's values, a focal factor's levels, the counts plot's two entries): three entries a row, two when the longest label has more than 14 characters, one above 30.
- **(c)** Ordered's elasticity table: nothing plainly harmless to change; a proposal is in the report.
- No computed value changed: the states, tables and plotted values come from functions not touched; 34 headless renders in `jamovi_dev\v6_work\renders`.

**Part 1, the edge rows** (Section 13): `em_diag_cases()` in `tests/testthat/helper-edge-matrix.R`, D01 to D20 (D05, D06, D08, D09, D10, D13 and D16 in two or four parts), in every column that has the row's items, at the default SEs and clustered (panel: model-based): 430 cells, every new item on, each with a check that encodes this section's expected behavior; `fixtures/edge_matrix_diag_expected.csv` (written from the rules, not from the output), run by fifteen `test-edge-diag-*.R` files, none above about 3.3 minutes serially. The outcomes: 417 results, every check passing; 13 rejections, each 1.0.0's own rule (D05 with three or seven rows in one cluster, `too_few_clusters`; D06 one class, `dep_constant`, and quasi-separation, `separation_quasi`; D11 Panel Regression's weights rules); no unhandled error, no escaping warning.

The first run found four defects, each fixed in its own commit with a test, its files run alone with `test-ascii.R` (0 failures, 0 warnings) and check (b) identical:
- `d915789`: a zero-inflated model's covariate of the inflation equation only stopped both plots (D01, D02): `plot_grid()` and `plot_lines()` now read its transformation as 1.1.0 does ("none" outside the count equation's record). The effect plot then equals 1.1.0's Conditional Marginal Effects table.
- `8f1f2b4`: the heteroskedasticity test's Wald form solved its covariance matrix itself, which stopped the Tobit and interval analyses with clustered SEs under a rescaled predictor (D16) and with more variance coefficients than clusters (D19, D20): it now follows the package's Wald rule (`vcov_rank()`, `wald_quad()`), blank with `wald_rank` below full rank.
- `099b547`: Wooldridge's test was computed from rounding under an exact fit (D03): blank with `diag_exact_fit`, by N1's criterion on its first-difference residuals.
- `57d4f45`: a zero-inflated NB model at the inflation boundary (pi -> 0) stopped the plots and the elasticities (D12): the plain model's context, as 1.1.0 reports the plain fit there.

The run times of D19 and D20 (each run): from 1.2 s (Panel FD) to 95 s (the multinomial probit, against Section 9.2's 66.6 s fit and 16.8 s grid), in line with Section 9.2's grids. The plotted-values table of 50 lines (2,500 rows) takes about 2 minutes to fill (finding V6-F1 below), so D19's cells run without it.

**Part 2, the auxiliary-fit audit** (standing rule 9; `test-diag-auxfit.R`). Every refit path of 1.2.0, each made to fail by a mock, blanking only its own row with its code, the fit, the design and the other tests `identical()` to the run without it:
1. the link test's refit in Binary (rejected, errs, a column left out; V3);
2. in Fractional, Poisson, NB2 and Ordered Regression (rejected, errs, `_hatsq` left out, its SE missing; V6);
3. in Tobit (rejected; V3), truncated and interval regression (the four; V6);
4. the heteroskedastic fit (no convergence, singular, an error, the robust Wald's no ascent; V3), and since V6 its Wald form's rank rule (`test-diag-limreg.R`);
5. the CM bootstrap's replicates (3 and 9 of 99, one; V3);
6. Wooldridge's units (one, none; V3).

No refit was added after V3: the plots and the elasticities rebuild designs read only.

**Part 3, pipeline 94** (Section 11.4; `validation/94_mc_diag_size_power.R`): fourteen designs on 87a's generators, each test under its null and one alternative, 500 replications each, the package against the R references of pipelines 87b to 90b (their function definitions read from those scripts) and `glm()`. Timed first (rule 16): one replication of every design about 7.6 s, so about 63 minutes serially and about 10 on 8 workers. The worker-count check (50 replications at 3 and 8 workers): byte-identical files. The full run: 9.3 minutes on 8 workers; every indicator agrees (29 of 29 design-test rows); every size in the band:

| Test | Size | Power (alternative) |
|---|---|---|
| Breusch–Pagan, fitted values | 0.056 | 0.156 (variance in \|x1\|) |
| Breusch–Pagan, predictors | 0.044 | 0.146 |
| White | 0.066 | 0.974 |
| RESET | 0.044 | 0.934 (a square omitted) |
| Skewness and kurtosis | 0.054 | 1.000 (chi2(3) errors) |
| Shapiro–Wilk | 0.058 | 1.000 |
| Tobit heteroskedasticity, LR | 0.052 | 1.000 (sigma in x1) |
| Tobit heteroskedasticity, Wald (robust) | 0.058 | 1.000 |
| Tobit CM test (B = 199) | 0.048 | 1.000 (skewed errors) |
| Tobit link test | 0.052 | 0.936 (a square omitted) |
| Hosmer–Lemeshow | 0.044 | 0.960 (a probit with a square) |
| Binary link test | 0.056 | 1.000 |
| Poisson link test | 0.044 | 1.000 (a square omitted) |
| Wooldridge | 0.066 | 1.000 (AR(1), rho 0.5) |

The ROC area interval covers the population area (0.7324691978) in 0.950 of the replications. Breusch–Pagan's low power is the design's: its variance grows with \|x1\|, symmetric in x1, which a test linear in the predictors barely sees and White's squares catch. Section 11.7 records the pipeline's comparison class.

**The invariance check** (Section 11.5):
- **(a)** `git diff --name-status 4d4c3b1` lists `R/diag_layer.R`, `R/limreg_diag.R`, `R/panelreg_diag.R`, `R/plot_grid.R`, `R/plot_render.R`; eight test files changed and fifteen added with the fixture; `validation/94_mc_diag_size_power.R` and its two outputs; and the library-list comments of `validation/limreg_r_lib.R` and `validation/mc_parallel.R` (rule 15 from 1.1.0). Part 0's expected differences were written before its code; Part 1's plan before the D rows; the four fixes' expected differences are their commit messages, written after their code.
- **(b)** Scripts 04, 11, 27 and 74c after each commit with code and on the final tree: 04's, 11's and 27's outputs byte-identical to the committed ones; 74c 115 cases, 2,546 elements `identical()`, 918 within R3 and 0 outside; every stderr empty.
- **(c)** Does not apply: every function changed is 1.2.0's own; no 1.0.0 or 1.1.0 function changed.
- **(d)** The full suite once, pinned with 16 workers (each read back at High priority, affinity 65535), on the phase's final code (2026-11-23, 13:59 to 14:20, 20.8 min):
  - 1,653 tests and 108,311 expectations (V5b's 1,625 and 106,405, plus 28 tests and 1,906 expectations);
  - 0 failed, 0 errors, 0 warnings;
  - 8 skipped, the known 8;
  - stderr held only the start line.

  Before it, every new or changed test file ran alone or in small groups with `test-ascii.R`, 0 failures and 0 warnings (rule 11 from 1.1.0). This subsection was written after the suite, which reads no specification.

**Findings for Stop 2** (new, not settled by this specification; the cells concerned have status "finding" in the fixture, recorded as they are): V6-F1, the 2,500-row plotted-values table's fill time; V6-F2, D02's effect plot with one covariate; V6-F3, D06's one class, rejected before any diagnostic; V6-F4, the wording of the heteroskedasticity row's `wald_rank` blank. The report gives each with options and a recommendation.

  *Note added 2026-11-23, the owner's decisions on the V6 report.* A.1 (the legend strip) and A.3 (pipeline 94's parameters; no rerun) accepted. A.2 rejected: a numeric Ordered or Multinomial outcome now gets an image sized for five categories in `.init()`, and panels always draw at cex 1 (the squeezed-panel text above is withdrawn). With A.2, the single plots' empty space above the plotting region is trimmed (R's 4.1 lines to 1.2; the ROC curve 1.8, for its caption). The numeric render without bands was made with `mpBand` at its default, off in Ordered and Multinomial (Section 5.2): not a defect. Part 0 (c): option 1, Variable and Kind in one column in Ordered and Multinomial's elasticity tables (Section 6.2). V6-F1: accepted as it is, with a sentence in the README. V6-F2 and V6-F3: D02 and D06 amended (Section 13), their fixture cells set to "ok". V6-F4: both kept; its cells set to "ok". Committed after `69ee5ef`, with its own targeted tests, check (b) and one full suite (the report's counts).

### 16.7 V7 result (2026-11-24)

The runner's image check, the eleven 1.1.0 files, and the full runs of all eleven item files in both series, with the session on the console. Branch `dev-1.2` from `3136936`, pushed first (the owner's decision 1). Nothing under `R/`, `tests/`, `validation/`, `jamovi/`, `inst/`, `data/` or `DESCRIPTION` changed. The expected differences were written before any edit (`jamovi_dev\v7_work\expected_differences_v7.md`).

**The image check** (`uitest/lib/jamovi.mjs`, `uitest/run.mjs`; `uitest/README.md` describes it):
- `image(name)` finds the plot's `jmv-results-image` element by its base64 name, as tables are found. It reads the element's visibility, its busy state (status inited or running), its error state, and its image's CSS background URL. It then fetches the PNG from jamovi's server, from Node, not drawn to a canvas in the page as the expected differences said. `pngInfo()` decodes it, giving the SHA-256, the size, and the number of pixels whose alpha is above 0. The decoder handles zlib inflate, filters 0 to 4, color types 0, 2, 3, 4 and 6, and palettes at 1, 2, 4 and 8 bits with tRNS.
- **Three checks:**
  - `image_drawn`: the element is found and visible, neither busy nor in error, HTTP 200, a positive size, and at least one inked pixel. It polls every 500 ms for up to 60 s.
  - `image_changed`: the PNG's SHA-256 differs from the one read at the step's start, before its actions.
  - `image_absent`: the element is not found, or not visible.

  `summary.json` counts them (`image_checks`).
- **92 image checks a series**, in the 1.2.0 plot items and the 1.1.0-file items.
- **Their times**, from the check's detail in the final runs:
  - `image_drawn` 39 checks, median 72 ms (largest 95 ms in 2.7.41, 104 ms in 28.14);
  - `image_changed` 21 checks, median 54 and 57 ms (largest 61 and 62 ms).
- **The check sees both a real change and the lack of one:**
  - it passed every redraw that follows an option in the plot's `clearWith` (15 a series);
  - it caught V7-F1 (below), where a probe's element screenshots confirmed the picture had not changed.

  *Note (V7b, 2026-11-24):* one of those 15 passes, ols V8.2.1 (`image_changed` after Other variables is set to At the means), rested on V7-F1. Step 1 ticks the rug after the plot first draws. That tick did not redraw, so step 1's picture had no rug (SHA-256 `4083497a8700`, 18,581 px drawn), and step 2's redraw was the first with it (`8d7d5b944042`, 22,387 px). Once V7b fixed V7-F1, step 1 draws the rug, and step 2's redraw is pixel-identical: for a linear main-effects model the margins at the means equal the averaged margins. The check failed in V7b's first 2.7.41 run, and it is now `image_drawn` (the owner's option A); step 2's two table checks prove the recomputation.

**The 1.1.0 files** (Section 14):
- **How they were saved:** `release-1.1.0` (`ade5ab7`) was built from a scratch clone and installed in 2.7.41: Built `2026-11-24 00:29:24 UTC`, `.jmo` SHA-256 `DAB532802290C0C95807703A1F6BC3DA20F706EEAA209ECF58D25EFF255E79B8`. Its 54 entries have the same names as 1.1.0's `.jmo`, and `raidermetrics` is the only package under `R/`. Each file was saved there through `uitest/probe.mjs`, every option change waiting for jamovi's answer, and kept outside the repository as `jamovi_dev\legacy_1_1_0_<analysis>.omv`. The scratch clone was deleted afterwards.
- **Their options:** each file has its 1.0.0 file's options, then 1.1.0's additions:
  - the product c1 × c2 (x1 × x2; Panel: income_k × debt_ratio);
  - Conditional marginal effects, focal c1 and moderator c2;
  - Tests of each term (not Multinomial, which has none);
  - Tests of each variable with all its terms.

  The Tobit family keeps the latent mean only (the owner's choice (a), 2026-11-23).

| File | 1.0.0 options kept | SHA-256 |
|---|---|---|
| `legacy_1_1_0_ols.omv` | y on x1, x2, f1; clustered SEs by cluster_id; CI | `87981EE89DB0B15D67309CF1B52A1CA6CAF96910781843427EBAE80F7DA9874A` |
| `legacy_1_1_0_binreg.omv` | ybin; robust; MEM; classification table | `3D168E1D783A0048B18786B4634239ECB613E305638A67683612845092D559F0` |
| `legacy_1_1_0_ordreg.omv` | y_ord_f; robust; MEM; margins by factor level | `E8E08BAE93676D295970C4B5D2AEC622FD9FAE7E19C59A3F42D0798BCB136ED7` |
| `legacy_1_1_0_mnreg.omv` | mode; robust; MEM; tests for combining outcomes | `A520162341CBB75CD567A20F449FD1169ABCE4AC49CD7C014E242CCABA558BC5` |
| `legacy_1_1_0_fracreg.omv` | stock_share; OIM; MEM; margins by factor level | `B61DBDCAA9E6DFD58B691CE2EB9894B0CF59072DC66A462775378C1A7B789BEE` |
| `legacy_1_1_0_poissonreg.omv` | late_payments, exposure months_observed; OIM; MEM; frequencies | `BBB16FE0714B10CF7B1EBE812E38219316F6D2448DD90837FDFAA72BA41C4965` |
| `legacy_1_1_0_nbreg.omv` | late_payments, exposure months_observed; robust; MEM; frequencies | `886D5700A019E5B1F0B8F852D3C7CA4FBF1188B87BD8C75933DC82D0BD26EADC` |
| `legacy_1_1_0_tobitreg.omv` | contrib_pct; upper limit 15; robust | `0B2BCFF51A97F657C280D41FB50840320592F36103621E5401C9B4F95CD49E28` |
| `legacy_1_1_0_truncatedreg.omv` | assets_k; lower limit 250; robust | `3EB371026ADC84A5A615305EF9D16C6EE041726160E1A32C09870FD0592B1A3C` |
| `legacy_1_1_0_intreg.omv` | contrib_lo, contrib_hi; robust | `4E88DADE82B4B5B1C0FC1F0DDB2C238C4529BD3E7B52B89D66056B5860A70827` |
| `legacy_1_1_0_panelreg.omv` | savings_pct; household, year; model-based SEs; Hausman; time effects | `0F0A526E4017CDB1C89B3E235023BBB0D408DE9615CA72BA2BC72AFB0F6C3DFF` |

- **What each item checks** (ols V15, binreg V9, ordreg V6, mnreg V5, fracreg V5, poissonreg V8, nbreg V7, tobitreg V9, truncatedreg V5, intreg V7, panelreg V8). Each opens its file and checks, against a `v_legacy` source evaluated on the file's own data:
  - the coefficients of c1 and c1 × c2;
  - the conditional effects (Effect, SE);
  - the variable test of c1;
  - Tests of each term shown (not Multinomial);
  - the new tables hidden and the plots absent;
  - Other variables at "Averaged over the rows".

  Every one passed in both series.
- **Syntax mode:**
  - **The new step:** each item file's syntax item gained a step, "1.2.0 options in syntax mode (V7)", that ticks one new test and one elasticity kind, then checks that the syntax names the test and runs it through `uitest/run_syntax.R`. The kind is dy/ex for Linear, Tobit and Interval, and ey/ex for the others. Panel Regression ticks Wooldridge's test only, on V1's model (the owner's choices (b) and (c), 2026-11-23).
  - **`run_syntax.R`:** its table list gained the 22 tables of 1.1.0 and 1.2.0.
  - **Headless:** the same eleven settings through `jmvcore`'s `asSource()` gave tables equal to the module's, the largest difference 5e-15.
- **Rule 9 from 1.1.0:** the item files match Section 14's table item by item. The counts are unchanged (86).

**The runs** (whole files, one at a time with `--only`, in the full run's order):
- Each series has 438 items and 5,637 checks, 92 of them image checks.

  *Note (V7b, 2026-11-24):* V7b's new ols V11 step 3 adds 3 checks, one of them an image check: each series now has 5,640 checks, 93 of them image checks, and ols has 464 (below, "V7b result").
- Page errors, reverts, option changes lost or unanswered, and screenshot timeouts were 0 in every final run.
- ols and fracreg had one change without a request each in each series: the documented two (CLAUDE.md, "UI suite").

| File (checks) | 2.7.41 failed | 2.7.41 min | 2.7.41 gaps > 2 s | 28.14 failed | 28.14 min | 28.14 gaps > 2 s |
|---|---|---|---|---|---|---|
| truncatedreg (311) | 0 | 21.1 | 3 | 0 | 21.0 | 2 |
| tobitreg (459) | 0 | 25.7 | 4 | 0 | 25.9 | 7 |
| poissonreg (735) | 0 | 35.5 | 3 | 0 | 36.6 | 5 |
| panelreg (552) | 0 | 29.9 | 2 | 0 | 30.3 | 3 |
| ordreg (492) | 1 (V7-F1) | 28.7 | 5 | 1 (V7-F1) | 28.4 | 4 |
| ols (461) | 0 | 29.6 | 3 | 0 | 29.8 | 2 |
| nbreg (715) | 0 | 35.7 | 7 | 0 | 35.6 | 3 |
| mnreg (565) | 5 (V7-F1) | 32.5 | 7 | 5 (V7-F1) | 32.8 | 2 |
| intreg (518) | 0 | 28.8 | 3 | 0 | 29.0 | 2 |
| fracreg (465) | 0 | 26.0 | 5 | 0 | 25.5 | 3 |
| binreg (364) | 0 | 23.9 | 2 | 0 | 23.9 | 4 |
| **Total** | **6** | **317.4** | | **6** | **318.8** | |

- **The builds** (hard rules 2 and 7):
  - **2.7.41:** dev-1.2 was built and installed (Built `2026-11-24 00:41:53 UTC`, 54 entries).
  - **28.14:** Built `07:53:59 UTC` under R 4.6.0. It has 55 entries; the one extra, `raidermetrics/R/raidermetrics/README.md`, is the one R 4.6 adds.
  - **At the end:** the 2.7.41 build was reinstalled (Built `13:34:11 UTC`, the same 54 names).
  - There was no `temp/` after any build. `%APPDATA%\jamovi` was restored identical to the snapshot taken before the first install (1,757 files).
  - `hold_awake.ps1` logged 9,302 rows, every one on one session: 1, Console, state 0, desktop Default, LogonUI False.
- **The syntax steps' fix.** The first 2.7.41 runs of truncatedreg and tobitreg each failed one check, in the new syntax step: `elXb` was empty because `Latent mean, E(y*)` defaults to off, and these two steps (unlike intreg's) did not tick it. The two steps were fixed, and both files were rerun from their start. truncatedreg passed.
- **The tobitreg NOT RUN.** The first tobitreg rerun stopped as NOT RUN at 01:26:29 local, after 408 checks recorded, all passing. The session helper had been silent for 47.78 s, and `hold_awake.ps1` wrote no row from 01:25:33 to 01:26:23. The session stayed the same throughout: the console, Active, desktop Default, LogonUI False. The System and Application logs have no event in that window, and the PowerShell Operational log has 220. This is the machine-wide PowerShell stall recorded since the P6 gate; its cause is inferred, not observed. The second rerun passed.

**V7-F1, found by the image check: the display flags did not redraw the plot.**
- **The failures:** in both series, six `image_changed` checks failed, and nothing else:
  - mnreg V1.2 (One panel per category);
  - mnreg V6.2 to V6.5 (Rug on, Rug off, Band on, Band off);
  - ordreg V2.2 (One panel per category).
- **The probe** (2.7.41, `jamovi_dev\v7_work\probe_v6\`):
  - After Rug and then Band were ticked, the plot kept the same resource file and PNG SHA-256, and jamovi's element screenshots were byte-identical, with no band and no rug.
  - Changing the confidence level, which is in `clearWith`, gave a new file with both drawn. The inked pixels rose from 10,679 to 75,768.
- **The cause** (jmvcore 2.7.35's source **[verified: source]**):
  - `Analysis$.createImage()` returns at once when the image's `filePath` is set;
  - `ResultsElement$setState()` stores the state and never clears that path;
  - the flags were not in the image's `clearWith`.

  So `dl_plot_state()`'s rewrite of the flags in an existing state (Section 16.4, "Recomputation"; CLAUDE.md's stated exception) changed the state, but jamovi kept showing the old picture until an option in `clearWith` changed. V5b's timing items had shown only that the grid was not computed again.
- **The owner's decision (2026-11-24): option A.** The flags go into each plot image's `clearWith`, the rewrite is removed, and the stated exception leaves CLAUDE.md. Fixed in V7b (below).

**The 28.14 look** (decision 4; probe screenshots in `jamovi_dev\v7_work\screens\`, 30 images, no two with the same SHA-256):
- **The drawing order:** every plot was drawn with Band and Rug set before its first draw, because of V7-F1.
- **What the images show:**
  - every margins, effect, Q-Q, ROC and counts plot reads well on the white results pane;
  - Ordered's five panels and Multinomial's four;
  - the Multinomial four-curve plot with its two-column legend;
  - the Multinomial elasticity table at 1280 px, all eight columns, with the merged "x1, ey/ex" cells.
- **No dark appearance in 28.14.** Its app menu offers zoom, the results' formats, syntax mode, the plot theme and color palette, import, language and developer mode, and nothing for the window's appearance (the menu screenshot, and the installed client's code). So, as for 2.7.41 at V4, there is nothing to decide, and no plot reads badly.

**Choices** (the owner accepted all three, 2026-11-24): the drawing order for the look; the shots set aside in `screens\extra\` (probe byproducts, element shots cut off at the pane's bottom, and the ordreg window opened with the data grid); decoding in Node.

#### V7b result (2026-11-24)

V7's commit, the fix of V7-F1 by the owner's option A, and the three affected item files (ordreg, mnreg, ols) rerun whole in both series, with the session on the console. Branch `dev-1.2`. The expected differences were written before any edit (`jamovi_dev\v7b_work\expected_differences_v7b.md`).

**The commits** (not pushed):
- `e31b9bf`, V7's work, as recorded above.
- `e41226b`, the fix:
  - `marginsPlot`'s `clearWith` gains `mpBand` and `mpRug` in all eleven `.r.yaml` files, and `mpPanels` in ordreg and mnreg; `effectPlot`'s gains `epBand`; no other result's list changed. The eleven `R/*.h.R` were regenerated, and their only change is those vectors.
  - `dl_plot_state()` (`R/diag_layer.R`) returns a stored state as is and sets the flags only on a fresh computation; the rewrite of Section 16.4's "Recomputation" is gone, and so is CLAUDE.md's stated exception (its dated note, the only CLAUDE.md edit).
  - New test `test-plot-flags-clearwith.R` (2 tests, 101 expectations). In all eleven analyses every display flag is in its image's `clearWith`, in the `.r.yaml` text and in the generated results object, and the two lists agree. The flags `dl_margins()` and `dl_effect()` pass are exactly the four.
  - `test-diag-headless-2.R` (now 6 tests, 699 expectations). The `clearWith` test allows the flags on the two images only. The recomputation test drives jmvcore 2.7.35's own `Image$fromProtoBuf()` with a stand-in for the protobuf (RProtoBuf is not installed): a change of mpRug, mpBand or epBand leaves no state and no file path, the recomputed state is `identical()` to a fresh run's, and a change outside `clearWith` (mpTable) keeps both.
  - The item files: ols V11 gains step 3, the band ticked again alone, with `image_changed: effectPlot` and two `kept` table checks; mnreg V6's title no longer says "not computed again". The ordreg file is unchanged.
- `7416514`, ols V8.2.1 checks the redraw by `image_drawn` (the owner's option A; the note above, under "The image check"). Backed by the expected-values dry run (0 source errors), the item file read by `expected.R` and `yaml::read_yaml()`, and `test-ascii.R` (the owner's decision 2). Its message begins with a UTF-8 byte-order mark, left in place by the owner's decision.

**The image checks for each flag's redraw:** mpRug and mpBand, mnreg V6.2 to V6.5; mpPanels, ordreg V2.2 and mnreg V1.2; epBand, ols V11.3 (new). Each series now has 93 image checks.

**Invariance and the suite** (on `e41226b`):
- The diff matched the expected list.
- Scripts 04, 11 and 27 were rerun into a scratch folder; their outputs are byte-identical to the committed ones. Script 74c: 115 cases, every element `identical()`, the margins within the R3 class. No validation script reads `dl_plot_state()` or the plot items.
- Each changed test file ran alone with `test-ascii.R`: 0 failures, 0 warnings. The syntax round trip, headless: 11 of 11.
- The full suite (08:01:18 to 08:29:29, 28.2 min, 16 workers): 1,655 tests, 108,465 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped (the known 8).

**The runs** (whole files, `--only`). Page errors, reverts, option changes lost or unanswered, and screenshot timeouts were 0 in every passing run. ols had the documented change without a request (item 9 step 4) in each series.

| File (checks) | Series | Run | Result | Image checks | Min | Gaps > 2 s (largest) |
|---|---|---|---|---|---|---|
| mnreg (565) | 2.7.41 | first | PASS | 11 | 34.5 | 9 (9.07 s) |
| ordreg (492) | 2.7.41 | first | PASS | 7 | 29.0 | 5 (6.3 s) |
| ols (464) | 2.7.41 | first | FAIL, V8.2.1 (fixed by `7416514`) | | 30.4 | 6 (19.37 s) |
| ols | 2.7.41 | rerun 1 | NOT RUN at item 19, 184 checks recorded, all passing | | 12.8 | 1 (25.51 s) |
| ols | 2.7.41 | rerun 2 | FAIL, V14.1.1, V14.1.2, V14.2.2 (below) | | 31.9 | 8 (20.57 s) |
| ols | 2.7.41 | rerun 3 | PASS | 16 | 31.2 | 3 (5.9 s) |
| mnreg | 28.14 | first | NOT RUN, 502 checks recorded, all passing | | 26.1 | 5 (32.81 s) |
| mnreg | 28.14 | rerun 1 | PASS | 11 | 33.8 | 1 (2.05 s) |
| ordreg | 28.14 | rerun 1 | did not start: the session helper did not start | | 0.8 | |
| ordreg | 28.14 | rerun 2 | PASS | 7 | 27.8 | 3 (6.43 s) |
| ols | 28.14 | rerun 1 | PASS | 16 | 30.6 | 8 (27.33 s) |

- **Each NOT RUN** came with a machine-wide PowerShell stall: the session helper was silent (25.51 s in 2.7.41, 32.81 s in 28.14), and `hold_awake.ps1` wrote no row for 29 and 36 s. The session never changed. Each file was rerun from its start. ordreg's first 28.14 rerun stopped before jamovi was launched, inside a 63 s stall of `hold_awake.ps1` (15:13:10 to 15:14:13 local). The passing 28.14 ols run went on through silences of 20.24 and 27.33 s, each inside a step, where the runner does not check (D7 of the 1.0.0 gate).
- **The probit's toggle times** (mnreg V6, from the step's last action to settled and Ready):

  | Series | First draw | Rug on | Rug off | Band on | Band off |
  |---|---|---|---|---|---|
  | 2.7.41 | 21.9 s | 21.5 s | 21.6 s | 22.0 s | 21.7 s |
  | 28.14 | 22.8 s | 22.5 s | 24.4 s | 23.3 s | 22.1 s |

  Each toggle now recomputes the grid, as option A accepts.

**An unexplained event: V14's oscillation** (ols rerun 2 in 2.7.41, `jamovi_dev\v7b_work\ui\2.7.41\ols_rerun2\`). V14 step 1 computes `ypos = EXP(y)`, opens Linear Regression and moves ypos into Dependent Variable (a click on ypos, then on the box's arrow). At 17:44:03.811 UTC the options panel sent `dep: "ypos"`, 21 ms later `dep: "w"`, and then alternated about every 30 ms, 2,740 changes in all, each sent by the panel itself (`messages.csv`), until the step ended at 17:45:34. The pacing failed the step after 93.2 s ("option change lost by jamovi"). The oscillation began inside a machine-wide PowerShell stall: the session helper was silent 20.57 s, ending 17:44:13.005 UTC, and `hold_awake.ps1` wrote no row from 11:43:51 to 11:44:12 local. The session never changed. V14 tests the elasticities' Notice for a log outcome, and V7b changed no `.u.yaml` and nothing in `jamovi/js`. V14 passed in every other run that reached it, in both series, in V7 and V7b. The cause is not known, nor how a stall could set off the panel's oscillation. The file was rerun unchanged (the owner's option A), and it passed. Recorded as a candidate jamovi report; a recurrence stops the work.

**The machine's stalls** (evidence only, the owner's decision 3; `jamovi_dev\v7b_work\silences_table.csv`):
- 31 helper silences over 10 s were logged from the start of V7's runs (2026-11-23 18:27 local) to the end of V7b, 21 of them on 2026-11-24; ordreg's failed start makes 32 windows. `hold_awake.ps1` stalled across each, for 11 to 63 s.
- 12 of the 31 began at xx:13:5x or xx:43:5x local, as did the 63 s stall at 15:13:10.
- From 13:38 local, `v0_work\sampler.ps1` ran alongside `hold_awake.ps1` (the owner's decision 2). Its steady top three were System, WmiPrvSE and Adobe Desktop Service, about 15 s of CPU each per 15 s row. It covered five windows. At four, the row at the window's start showed Adobe Desktop Service at 29.7 to 68.8 s, and the next row was stretched to 34 to 72 s, with System at 37 to 76 s. At the fifth, a 13.13 s silence after the ols run had ended, MsMpEng (16.4 s) and Adobe Desktop Service (16.2 s) led, and the next row took 16.8 s.
- The Windows Defender Operational log has no event in any of the 32 windows. The PowerShell Operational log, circular and full, reached back only to 16:03:53 when it was read, so no window's count survives. The only count is the one read during the V14 stall: 135 events from 11:43:40 to 11:44:20 local.
- No system setting or event log was changed (the owner's decision 2).

**The builds and the state at the end** (hard rules 2 and 7):
- 2.7.41, `e41226b`: Built `2026-11-24 14:33:16 UTC`, 54 entries, the same names as V7's.
- 28.14: Built `20:11:23 UTC` under R 4.6.0, 55 entries (the extra is the `README.md` R 4.6 adds).
- At the end, the 2.7.41 build was reinstalled: Built `22:14:06 UTC`, the same 54 names. `7416514` changes nothing that ships.
- Each build: `raidermetrics` the only package under `R/`, nothing development-only, no `temp/`, no error in the output.
- `%APPDATA%\jamovi` was restored identical to the snapshot taken before the first install (1,757 files).
- `hold_awake.ps1` logged 3,555 rows over the three sittings, every one on one session: 1, Console, state 0, desktop Default, LogonUI False.

### 16.8 V8, release step 1 (2026-11-24)

Release step 1 (CLAUDE.md, "Releasing a version", step 1), on `dev-1.2`. The expected differences were written before any edit (`jamovi_dev\v8_work\expected_differences_v8.md`); the diff matched them.

**The push of V7b's commits.** `dev-1.2` at `41ba1b6` was pushed (`3136936..41ba1b6`), and `git ls-remote` showed `41ba1b6b0e7aea13a97aae41eb9dee6716aaed56`. Installed jamovi: 2.7.41.0 and 28.14.0.0 only.

**The stall test** (the owner's decision 3; `jamovi_dev\v8_work\stall_test\`). `hold_awake.ps1` and `v0_work\sampler.ps1` (every 15 s, the top 20 processes) ran from 16:59:06 to 18:59:46 local, with no jamovi, no UI suite and no build; the document work of this phase ran alongside. No process or setting was changed.
- `hold_awake.ps1` wrote 1,439 rows, every one on one session (1, RDP-Tcp#0, state 0, desktop Default, LogonUI False). **No gap over 10 s.** One gap reached 10 s exactly, 18:59:11 to 18:59:21, as the two hours ended. The sampler's 480 rows had no interval over 20 s (the longest 17.2 s, at 18:59:36).
- The sampler's top three were steady: System (477 rows first), Adobe Desktop Service and WmiPrvSE, each about 15 s of CPU per 15 s row (3.0 to 3.4% of the machine). Nothing else passed 2% in the first or last row.
- Adobe and Creative Cloud processes ran throughout: Adobe Desktop Service (running since 2026-10-27, about 2.27 million CPU-seconds), AdobeIPCBroker, AdobeNotificationClient, AdobeUpdateService, CoreSync, Creative Cloud Helper, CCXProcess and its node process. CCXProcess and its node process restarted at 18:42:36 with new process IDs, with no gap in either log.
- **Against V7 and V7b** (`v7b_work\silences_table.csv`): there, 31 helper silences over 10 s in about 13 h of UI runs, `hold_awake.ps1` stalled across each, and 12 began at xx:13 or xx:43; V7b's 28.14 sitting alone had five in about 70 min. Here, none in 2 h, with 17:13, 17:43, 18:13 and 18:43 inside the test. So the stalls did not recur with the machine idle apart from the document work. That points to the UI runs (jamovi, Playwright, the runner) as a condition for them. It does not show a cause: Adobe Desktop Service ran as before, and the session was RDP here, the console in V7b.

**The version.** `DESCRIPTION` 1.2.0; `jamovi/0000.yaml` version 1.2.0, date 2026-11-24. `jmvtools::prepare()` rewrote the generated files with no change in Git. Every analysis's `.a.yaml` was already at 1.2.0 (V5a), and each analysis changed in 1.2.0, so none needed a change.

**NEWS.md:** the 1.2.0 entry, with every count from a record: every analysis's new plots, elasticities and redraw; each analysis's new tests; changes for existing users (none to a default); the departures from Stata; the validation (374,360 values compared at 87c to 93c, the bootstrap within its bound in 4 of 4 cases, pipeline 94's 14,500 indicators, 20 edge kinds, the suite's counts); the UI suite (86 new items, 438 items and 5,640 checks per series).

**README.md** (prose only; the 53 `r-equivalent` blocks byte-identical, and the Binary and Ordered "Relation to R defaults" tables, which script 27 reads, unchanged):
- the contents list and "Version 1.2.0 provides";
- a new "Diagnostics, plots and elasticities" section: the two plots and the others, the tables of plotted values (V6-F1's 2,500-row sentence moved here from Linear Regression's grid paragraph), the redraw note, the elasticities with the footnote's scaling text, and the coverage gaps, Multinomial's in the owner's words;
- a new "Reading the diagnostics" section: pre-testing, one bullet per test, weights and clustering;
- a "New in 1.2.0" list in each of the ten analysis sections;
- "Running an analysis in R" (57 settings) and "Using the syntax in R" (the syntax-mode call of a 1.2.0 setting, from `asSource()`, and how to read its tables);
- "Stata equivalence": a new subsection, a table of the Stata command for each new output and the departures;
- "Relation to R defaults": four Linear rows (`bptest()`, `resettest()`, `shapiro.test()`, `qqnorm()`) and one Panel row (`pwfdtest()`), each value computed by running R with the pinned lmtest and plm (`jamovi_dev\v8_work\r_defaults_v12.R`);
- "How it was validated": 1.2.0's pipelines (87 to 93, 374,360 values, the largest relative difference 1.3e-7), the bootstrap, the invariance tests, pipeline 94, the suite's counts;
- "Out of scope": the IIA tests; "For developers": the tenth specification, the plan, and `tobcm` and `xtserial`.

**REVIEWERS.md:** the present-tense counts (1.46 million values compared, sixteen Monte Carlo studies, the edge kinds, 438 items and 5,640 checks, 1,655 tests and 108,465 expectations, 57 settings) and the versioning sentence.

**CLAUDE.md** (the owner's decision 5 only): the "Version 1.2.0" section's status, and the gate's expected times in "Releasing a version" (the 1.2.0 pipelines, the UI suite, `test_local()`) and in "The gate reruns every pipeline".

**The checks:**
- Script 27, rerun into a scratch folder (15 s): byte-identical (SHA-256 `48E18887…`); 43 entries, all found in the README's tables.
- The 15 test files that read README.md, with `test-ascii.R` (16 workers, 5.7 min): 122 tests, 18,801 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings.
- **The `.jmo`** (2.7.41, built with the compiler's `--build` and `--assume-app-version 2.7.41`, which neither starts jamovi nor installs; nothing is installed in this phase): `raidermetrics_1.2.0.jmo`, SHA-256 `265EEEF5…08BA125`, Built `2026-11-25 01:09:51 UTC`, 54 entries, the same names as V7b's 2.7.41 build. `DESCRIPTION` says 1.2.0, `NEWS.md` is in and byte-identical to the working copy, `README.md` is not (R 4.5 does not install it; R 4.6 does), `raidermetrics` is the only package under `R/`, nothing development-only, no `temp/`, no error in the output.
- **The full suite** (19:11:11 to 19:32:07, **20.9 min**, pinned, 16 workers read back High with affinity 65535, the sampler running): **1,655 tests, 108,465 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8; stderr held only "Starting 16 test processes.". The counts equal V7b's: no test reads the version or the README's prose.
- After the suite, NEWS.md (finding 6), one row of README.md's Panel "Relation to R defaults" table (finding 1), CLAUDE.md and this specification changed. No test reads NEWS.md, CLAUDE.md or this file; the README's readers were rerun on the final text: script 27 (byte-identical, `48E18887…`, 43 of 43 entries found) and the 15 README test files with `test-ascii.R` (19:36:03 to 19:41:49): 122 tests, 18,801 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings. The full suite was not run again (standing rule 12). The `.jmo` was rebuilt for NEWS.md: `raidermetrics_1.2.0.jmo`, SHA-256 `44F16C50…60756703`, Built `2026-11-25 01:34:01 UTC`, the same 54 names, `NEWS.md` byte-identical to the committed copy, no error in the output, no `temp/`.

**Findings** (documentation; listed, not fixed, unless said):
1. Section 15's premise "`pwfdtest()`'s default is Wooldridge's test" was wrong in the sense that matters: the default `h0 = "fd"` (which plm also names Wooldridge's first-difference test) tests the differenced errors, F 58.31 on (1, 598); `h0 = "fe"` tests the module's and `xtserial`'s null, F 41.51 on (1, 598), where the module gives 43.55 on (1, 149). The README's row states this. A dated note in Section 15.
2. CLAUDE.md's "What this project is" still says `DIAGNOSTICS_SPEC.md` is "awaiting the owner's approval at Stop 1". It is outside decision 5's scope, so it is not changed.
3. The V8 prompt's 5,637 UI checks per series is stale: 5,640 since V7b's ols V11.3 (rule 2 from 1.1.0). The documents give 5,640.
4. The V8 prompt asks for `README.md` in the 2.7.41 `.jmo`. R 4.5 does not install it (CLAUDE.md, hard rule 7); it appears only in 28.14's build, as at V7b.
5. REVIEWERS.md's "Did you find anything in jamovi itself?" does not mention jmvcore 2.7.35's no-redraw behavior (V7-F1's cause) or V14's oscillation (Section 16.7, V7b result), both candidate upstream reports. Not added: outside step 1's present-tense updates.
6. NEWS.md first gave the probit's redraw as about 22 seconds, the README as about 20 (the V8 prompt's figure). V7b's toggle times were 21.5 to 24.4 s. NEWS.md now says about 20, so the README, which the suite had tested, did not change after it.

*Note (release step 3, 2026-11-26):* findings 2 and 5 were taken up in release step 3. CLAUDE.md's opening paragraph now records the approval at Stop 1, and REVIEWERS.md now names V7-F1, V14's oscillation and V6-F1's slow fill (Section 16.10).

**Choices** (two a careful reader could have made differently, marked *):
- *NEWS.md's redraw time brought to the README's "about 20 seconds" (the prompt's figure), not the README to 22 (V7b's 21.5 to 24.4 s): it left the README as the suite tested it.
- *The IIA tests added to the README's "Out of scope" list, beside the coverage-gap sentence: the plan's "Out of scope" and decision 1 put them there.
- The Multinomial gap bullet also says the link test does not apply to a model with several linear predictors (Section 15's item).
- The Panel row of "Relation to R defaults" states `pwfdtest()`'s real default, not Section 15's premise (finding 1).
- The `.jmo` built with the compiler's `--build`, not `jmvtools::install()`: the phase installs nothing and starts no jamovi.
- Script 27 and the README's test files run after the stall test, not during it, to keep the measurement clean.
- The README's `pwfdtest()` row corrected after the full suite (finding 1), with the README's readers rerun on the final text instead of a second full suite (standing rule 12).

### 16.9 Gate result (release step 2, 2026-11-24 to 2026-11-26)

**Status: passed, in two runs** (the owner's decision H1, below). Both runs used one fresh clone of the pushed `dev-1.2` at `a57bb3e69561eec924ee7319b104e83a567690fa`, in `%USERPROFILE%\Desktop\jamovi_dev\gate_1_2_0\raidermetrics`. The folder was empty before the clone, and HEAD was verified after the clone, after 74c and at the end of each run. Scratch folder: `gate_1_2_0_scratch\` (the second run in its `ui2\`). Validation library: `gate_1_2_0_lib\` (75 packages, jmvcore 2.7.35). Stata ado hashes: 21 of 21. Only jamovi 2.7.41.0 and 28.14.0.0 were installed. The clone committed and pushed nothing. The reports are `jamovi_dev\reports\2026-11-25_2221_gate_1_2_0.md` and `2026-11-26_0928_gate_1_2_0_ui.md`.
- **The first run** (19:57 on 2026-11-24 to 22:21 on 2026-11-25, about 26 h 24 min): the pipelines, `test_local()` and the serial-number scan, all passing. Its UI suite stopped NOT RUN three times, on machine-wide PowerShell stalls.
- **The second run** (23:23 on 2026-11-25 to 09:27 on 2026-11-26, about 10 h 5 min), after the owner's machine changes and a reboot: the one-hour stall check and both UI series, all passing.

**The pipelines** (first run, 20:03 on 2026-11-24 to 20:57 on 2026-11-25). Each group ran into its own new folder named by `RAIDERMETRICS_REF_DIR`, with `RM_VALIDATION_LIB` set in the same command. Every R step ran pinned (High / 65535, read back). Every R stderr was empty, except 30b, 34 and 35b, which held only R's one-line warning summary. No do-file log has an `r(###)` except do-file 19's allowed `r(2000)`, on both sides. Every step left `git status` clean. The R3 class was expected nowhere, and nothing fell in it.

| Group | Steps | Wall (min) | 1.1.0 gate (min) | Files | Identical | Equal in value | Logs | Outside a class |
|---|---|---|---|---|---|---|---|---|
| linear | 12 | 0.95 | 0.9 | 32 | 15 | 13 | 4 | 0 |
| binary | 8 | 7.6 | 9.0 | 36 | 15 | 17 | 4 | 0 |
| ordered | 13 | 116.6 | 134.2 | 73 | 50 | 18 | 5 | 0 |
| multinomial | 10 | 322.5 | 427.4 | 52 | 32 | 17 | 3 | 0 |
| fractional | 9 | 42.5 | 47.0 | 47 | 30 | 14 | 3 | 0 |
| count (rerun) | 7 | 14.5 | 17.4 | 33 | 26 | 5 | 2 | 0 |
| zi | 7 | 363.6 | 450.0 | 41 | 36 | 3 | 2 | 0 |
| tobit | 7 | 11.7 | 12.8 | 36 | 27 | 7 | 2 | 0 |
| interval | 7 | 3.4 | 3.6 | 32 | 26 | 4 | 2 | 0 |
| panel | 7 | 2.8 | 3.3 | 72 | 63 | 7 | 2 | 0 |
| terms (rerun) | 36 | 260.4 | 277.2 | 74 | 42 | 21 | 11 | 0 |
| diag (87a to 94) | 27 | 325.5 | about 390 (Stage B and V6) | 48 | 27 | 13 | 8 | 0 |
| **Total** | **150** | **1,472 (24.5 h)** | **about 1,773** | **576** | **389** | **139** | **48** | **0** |

- **Every group ran faster than at the 1.1.0 gate.** The pipelines took 24.5 h, against the 29.5 to 31 h projected at V8. For example, 35 took 199.4 min (287.3), 54 280.2 (351.0) and 88d 132.9 (165.6).
- **The 8 files that hold module-computed margins are byte-identical,** as G3 predicted (INTERACTIONS_SPEC.md Section 10.13). They are the indicators of 18, 25, 26, 34, 35, 42 and 43, and script 27's file (SHA-256 `48e18887…`).
- **The files equal in value** differ only in the `.dta` header's timestamp and slot padding. Seven Stata edge `.dta` files also differ in Stata's own timing cells (`seconds*`), 21 to 212 cells each, as at the 1.1.0 gate. No other cell differs.
- **The logs** differ only in known kinds of line: path, date and time, the log header, the ado listing, echoed code, save and use lines, and printed run times differing only in the seconds.
- **Terms** (INTERACTIONS_SPEC.md Section 9.6, with G2): every log differs in 9 lines on each side. 75c to 85c: 1,014,373 values compared, 0 failures. 86: 50,000 indicators, 0 disagreeing, 0 failed fits, SHA-256 `93109cf0…`. 74c: 115 cases, 2,546 elements `identical()`, 918 within R3, 0 outside.
- **Diagnostics** (Section 11.7):
  - 87a's CSVs are byte-identical, and its five `.dta` files and the eight `stata_diag_*.dta` are equal in value (timestamp only).
  - The logs differ in 8 lines per side (87 to 91), 9 (92 and 93) and 12 (88d, its case lines differing only in the seconds).
  - The 10 `r_diag_*.rds` are byte-identical and match `SHA256SUMS`.
  - The compare scripts: 87c 4,792 values, 88c 98, 88f all 4 cases within the bound, 89c 18,348, 90c 56, 91c 277, 92c 338,597 and 93c 12,192, all with 0 failures.
  - 94: byte-identical; 29 of 29 rows agree, and 14 of 14 null rates fall in [0.018, 0.082].
- **The two stopped attempts** (the owner accepted both reruns, H1). Each stopped on the gate tooling's own pinning check during a machine-wide stall, with every file compared so far in class. Each group was rerun whole into a new folder, and the attempts are kept as `count_attempt1\` and `terms_attempt1\`.
  - **count**, at step 48 (04:25:51 on 2026-11-25): `Get-Process` read back empty fields while `hold_awake.ps1` was silent for 21 s. The read-back was made to retry for up to 5 s, with the requirement unchanged.
  - **terms**, at 75c (11:08:15): `Get-Process` could not read the process during an 8 s stall, and 75c, a 5.2 s step, exited before any read succeeded. The read-back was moved to the tooling's own process handle (`$p.Refresh()`), still passing only on High / 65535.

**`test_local()`** (first run, 20:58:54 to 21:19:23 on 2026-11-25, **20.5 min**): pinned, `TESTTHAT_CPUS=16`, the main process and all 16 workers read back High / 65535. **1,655 tests, 108,465 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8. stderr held only "Starting 16 test processes."

**The serial-number scan** (CONVENTIONS 7; first run) read the 48 batch logs. It covered the clone's working tree, the scratch folder, the reports folder, every blob of 312 revisions, the commit messages and the identities. The serial number, its banner line and the licensee banner line had **0 hits**. The 48 logs were then deleted. One slip: the count and terms reruns overwrote the batch logs of 45, 46 and 75 from the stopped attempts before they were scanned (rule 6 from 1.1.0). Those logs never left the git-ignored clone root.

**The first run's UI suite** (21:22 to 22:15 on 2026-11-25). The 2.7.41 build was installed (Built `2026-11-26 03:23:28 UTC`, 54 entries, SHA-256 `3EA4B976…`). The first item file, truncatedreg, ended NOT RUN on all three attempts allowed:

| Attempt | Items | Checks (passed) | The helper silence that stopped it |
|---|---|---|---|
| 1 | 12 | 171 (171) | 32.92 s |
| 2 | 27 | 289 (289) | 61.11 s |
| 3 | 21 | 246 (246) | 28.96 s |

- **Nothing failed.** The session never changed, and there were no reverts and no screenshot timeouts. Each run's restore was identical. 28.14 was not started.
- **An earlier start (attempt 0) was aborted** before any item by the gate tooling itself: under `$ErrorActionPreference = 'Stop'`, a `*>` redirection made the first stderr line of `expected.R` a terminating error in PowerShell 5.1. It exposed the missing legacy files: the item files reopen 25 files from `../`, and `../` was `gate_1_2_0\`, not `jamovi_dev\`. They were copied there, each matching its recorded hash (`gate_1_2_0_scratch\legacy_hashes.txt`).
- **The stalls.** For the whole first run, every PowerShell process stalled at the same moments. `hold_awake.ps1` logged 121 silences over 10 s and 99 over 15 s, the largest 85 s, ending 22:30:37 on 2026-11-24. They began an hour into the gate and came about every 6 minutes in its last hour. During them WmiPrvSE ran at a full core, while the System process and Adobe Desktop Service each held about one core throughout. What drove the WMI load was not proven.

**The owner's decisions on the gate** (2026-11-25 and 2026-11-26):
- **H1.** The two runs are one gate: the pipelines, `test_local()` and the scan from the first, and the UI suite from the second, at the same commit in the same clone. Both pipeline reruns are accepted.
- **H2.** Record, don't file: REVIEWERS.md's "Did you find anything in jamovi itself?" gains V7-F1, V14's oscillation and V6-F1's slow fill. Nothing is sent to the jamovi developers until all the work is done.
- **H3.** The first report's finding 4 is not checked, only recorded; release step 3's install supersedes it.
- **H4.** The stall pre-check becomes a standing gate step (CLAUDE.md, "Releasing a version", step 2).
- **H5.** The machine finding goes into CLAUDE.md as fact, with its uncertainty, and a gate's preflight checks the services, processes and scheduled tasks.

**The machine changes and the second run's preflight** (23:23:49 on 2026-11-25). Before the second run, the owner stopped Adobe Creative Cloud and Intel Killer Performance Suite, set their services to Manual and rebooted (last boot 23:01:27). The seven services AdobeARMservice, AdobeUpdateService, KAPSService, Killer Analytics Service, Killer Network Service, Killer Provider Data Helper Service and KNDBWM all read Manual and Stopped, and no Killer process ran. No Creative Cloud process (Adobe Desktop Service, CCXProcess, CoreSync) appeared at any time. Four Acrobat DC helpers were running, started after boot by the scheduled task `\Adobe Acrobat Update Task`, and the owner chose to go on with them recorded. All 25 legacy files matched their hashes, and `expected.R` run alone reported 0 source errors. After the reboot the session id was 2, not 1, and the console was confirmed at 23:34:16.

**The stall check** (H4; 23:34:41 to 00:34:41): **passed.** `hold_awake.ps1` wrote 717 rows, all on the console; its largest gap was 6 s, with none over 7 s. The sampler's longest interval was 15.1 s. A pinned `test_local()` ran as load from 23:34:41 to 23:52:51 (18.2 min) and gave the gate's counts. The System process averaged 0.074 cores, against about 1.1 in the first run.

**The UI suite** (second run; each item file run alone with `--only`, in `run.mjs`'s full-run order):

| Series | Time | File time (min) | Items | Checks (passed) | Image checks | Helper gaps over 2 s |
|---|---|---|---|---|---|---|
| 2.7.41 | 00:37:41 to 04:59:41 | 259.7 | 438 | 5,640 (5,640) | 93 | 2 (2.00 and 2.02 s) |
| 28.14 | 05:01:06 to 09:25:13 | 262.1 | 438 | 5,640 (5,640) | 93 | 2 (2.02 and 2.92 s) |

- **Every file passed on its first attempt**, in both series: `RESULT: PASS`, node's stderr empty, and 0 screenshot failures, page errors, reverts, lost or unanswered option changes, or focus failures.
- The only changes without a request were the two known ones per series (ols item 9 step 4, fracreg item 10 step 7).
- V14 passed in both series, and its oscillation did not recur.
- The runner's snapshot and restore held it for up to 51.1 s in binreg; these counted as lines read late, not gaps, as designed.
- Every `monitor.csv` row shows Console, state 0, desktop `Default`, not locked.
- At 09:26 the snapshot of `%APPDATA%\jamovi` was restored: `"identical": true`, 1,757 files.

**The builds** (second run; hard rules 2 and 7). Each had only `raidermetrics` under `R/`, nothing development-only, no `temp/`, `git status` clean and stderr empty:

| Build | `Built:` after | Entries | SHA-256 | install() |
|---|---|---|---|---|
| 2.7.41 | `2026-11-26 06:37:00 UTC` | 54 | `A9F43DCA…` | 41.9 s |
| 28.14 | `2026-11-26 11:00:22 UTC` (R 4.6.0) | 55 (`README.md` the only addition) | `C8C905F7…` | 44.7 s |
| 2.7.41 reinstall | `2026-11-26 15:25:45 UTC` | 54, the same listing | `BCDCC63E…` | 44.4 s |

The reinstall differs from the first 2.7.41 build only in its build-time stamps (`jamovi.yaml`, `jamovi-full.yaml`, `DESCRIPTION`, `Meta/package.rds`).

**The stalls before and after the machine changes** (H5). In the first run, `hold_awake.ps1` had 121 silences over 10 s. In the second, over about 10 h from the console on (7,153 rows, 8.7 h of them UI runs, with a `test_local()` load), it had none over 7 s; the largest gap was 6 s. The System process fell from about 1.1 cores to 0.06, and WmiPrvSE from about 0.8 to 0.2. The changes and the reboot came together, so their effects are not separated. Those two figures come from the sampler, whose per-process attribution is not reliable (the second run's finding 10a, below), so the comparison rests on `hold_awake.ps1`.

**The documentation findings,** with what release step 3 did (Section 16.10):
- **First run** (`2026-11-25_2221_gate_1_2_0.md`, Section 7):
  1. The gate's instructions omit the legacy files. CLAUDE.md, "Releasing a version", step 2, now names the copy and its hash check.
  2. The stalls, and a pre-UI check. H4, in CLAUDE.md's step 2.
  3. The PowerShell 5.1 trap of `$ErrorActionPreference = 'Stop'` with `*>`. CLAUDE.md's "Common commands".
  4. The module installed before the gate differed from `a57bb3e`'s build in NEWS.md and `jamovi.yaml`. Recorded only (H3); release step 3 installs `main`'s build.
  5. stdout also holds "Loading required namespace: ggplot2" from `test-plots-render.R`. Recorded only: CLAUDE.md's statement is about stderr, which held only the start line.
  - Its Section 6 slip (batch logs overwritten before the scan) and Section 9's read-back through the process handle: CLAUDE.md's step 2.
- **Second run** (`2026-11-26_0928_gate_1_2_0_ui.md`, Sections 9 and 10):
  - 1 to 4 repeat the first run's 1 to 4, with the same dispositions.
  - 5. The stalls ended with the machine changes. H5: CLAUDE.md's "UI suite" and step 2's preflight check.
  - 6. `expected.R` run alone needs a `files` folder beside its plan file. CLAUDE.md's step 2.
  - 7. The session id changes after a reboot. CLAUDE.md's step 2: the `tscon` id comes from `hold_awake.ps1`'s log.
  - 8. Adobe may still start on its own (`\Launch Adobe CCXProcess`, the Run keys, `\Adobe Acrobat Update Task`). H5's preflight reports both scheduled tasks. Nothing was disabled; that is the owner's choice.
  - 10a. The sampler misattributes CPU between process instances (inferred: `Get-Counter`'s instance names renumbering). CLAUDE.md's "UI suite": its per-process figures are not evidence.
  - 10b. The runner's snapshot and restore can hold it for about 50 s. Recorded only: they count as lines read late, as designed.
  - 10c. `reports\status.md` was appended past 50 lines, as in the earlier gates. Recorded only.

### 16.10 Release step 3 result (2026-11-26)

**Status: done.** One commit on `dev-1.2`, "1.2.0: release step 3 (gate recorded, documentation)". `main` was fast-forwarded to it and tagged `release-1.2.0` (annotated, "raidermetrics 1.2.0"), and `main`'s 2.7.41 build was installed. `release-1.1.0` stays at `ade5ab7` and `release-1.0.0` at `44981d7`. As at 1.1.0, the pushes are recorded in the report, not here.

**No output was regenerated.** The gate found no file in the R3 class, and every output was identical or equal in value (Section 16.9), so nothing from the gate was copied in. The commit changes Markdown files only.

**The documents:**
- **This specification:** Sections 16.9 and 16.10; the status line; dated notes after the projections of Section 9.4 and Section 16, and after Section 16.8's findings.
- **REVIEWERS.md** (H2): "Did you find anything in jamovi itself?" names five behaviors. The three new ones are V7-F1's missing redraw, V14's oscillation and V6-F1's slow fill. The present-tense counts were checked against the gate: 438 items, 5,640 checks, 1,655 tests and 108,465 expectations.
- **CLAUDE.md:**
  - the opening paragraph: the specification approved at Stop 1, and 1.2.0 released;
  - "Common commands": the PowerShell 5.1 trap;
  - "Releasing a version", step 2: the 1.2.0 gate's times, its two runs, and six standing items (H4's stall check, H5's preflight, the legacy files, the `tscon` id, batch logs before a rerun, read-backs through the process handle);
  - "UI suite": the 1.2.0 gate's stalls, H5's finding, and the sampler's limits;
  - "Version 1.2.0": released, the gate's times, and the carried-forward list in the owner's order.
- **README.md and NEWS.md** are unchanged: neither states anything the gate showed to be stale.
- **`RELEASE_1_2_PLAN.md`** is unchanged (CLAUDE.md, "Version 1.2.0").

**The full suite** (standing rule 12): parallel, 16 workers, pinned, with the main process and every worker read back High / 65535, and nothing edited during the run. It ran from 09:58:12 to 10:25:07, **26.9 min**; the snapshot of `%APPDATA%\jamovi` for the install ran alongside it for 88.6 s. **1,655 tests, 108,465 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8. stderr held only "Starting 16 test processes." This paragraph was written after the run. The commit changes only Markdown files, and of these no test reads anything but README.md, which is unchanged. No Stata ran, so no serial-number scan was needed.

### 16.11 Version 1.2.1 (release step 1, 2026-11-26)

Release step 1 (CLAUDE.md, "Releasing a version", step 1) of a metadata and documentation release, on `dev-1.2` from `0ff5bb4` (`release-1.2.0`). The step stopped twice for the owner (below, J5 and J3); the reports are `jamovi_dev\reports\2026-11-26_1723_release-1.2.1-step1.md`, `2026-11-26_1803_release-1.2.1-step1b.md` and the final one.

**The owner's decisions** (2026-11-26):
- **J1.** Version 1.2.1, on `dev-1.2`, after the owner's own test of 1.2.0 on a second machine.
- **J2.** Every analysis stays at version 1.2.0: no options or results change.
- **J3.** One module description, word for word in `DESCRIPTION` and `jamovi/0000.yaml`. Its weights sentence was corrected at the second stop: the first wording ("Every analysis accepts probability weights and clustered standard errors") and a proposed correction both misstated panel regression, whose between estimator has model-based standard errors only (`R/panelreg_fit.R:126-131`; PANEL_SPEC.md PD4 and PD14) and whose random-effects and between estimators take no weights (`R/panelreg_fit.R:118`; PD12). The text now says: "All analyses offer clustered standard errors and probability weights, with two exceptions in panel regression: the random-effects estimator takes no weights, and the between estimator takes neither." The README's overview (the paragraph after "What it does now") now says the same. The rule that panel weights need cluster-robust standard errors stays out of the description.
- **J4.** Shorter descriptions of the ten datasets, at most 141 characters, because jamovi 2.7.41's Data Library gives an entry about a title and two lines, and longer descriptions ran into the entry below. The full descriptions stay in the README's "Example datasets".
- **J5. Dataset tags: withdrawn** (the owner's option A, at the first stop). See the Data Library check below.
- **J6.** The README's formulas, in four classes of expression that GitHub's Markdown parser broke.
- **J7.** The gate reruns no validation pipeline: the fresh-clone setup, `test_local()`, the stall check and the full UI suite in both series, about 11 h.

**The expected differences** were written before any edit (`jamovi_dev\v121_work\expected_differences_1.2.1.md`, 16:43:35; the first edit 16:43:41). The read-throughs: no test reads the current module version except `test-syntax-roundtrip.R`'s comparison of the temporary library's raidermetrics with the installed one (`test-legacy-1-1.R` reads release-1.1.0's own DESCRIPTION); only intreg's and panelreg's `library_description` checks read the dataset descriptions, and `uitest/lib/jamovi.mjs` finds entries by their titles, which do not change. The result departed from the list in one place, the `.jmo` (below).

**The files:**
- `DESCRIPTION`: Version 1.2.1; Description, J3.
- `jamovi/0000.yaml`: version 1.2.1, date 2026-11-26, description J3, and the ten dataset descriptions J4. Written with the compiler's own js-yaml 4.1.0 and its dump call (jmvtools 28.4, `jamovi-compiler/index.js`), so `jmvtools::prepare()` left the file byte-identical and `R/` unchanged. Parsed with R's `yaml` against 1.2.0's: 13 fields differ (version, date, description, 10 dataset descriptions); the key order, `analyses`, and the datasets' names and paths are identical.
- `README.md`: J6; "Version 1.2.1 provides"; the install step's `.jmo` name (it still said 1.1.0); the overview's standard errors and weights (J3); the suite's counts.
- `NEWS.md`: the 1.2.1 entry.
- `uitest/clickthrough_intreg.yaml` and `uitest/clickthrough_panelreg.yaml`: one `contains:` each, now "Tobit and interval regression: 401(k) contributions" and "Panel regression: 150 households". `uitest/expected.R` run alone over the eleven item files: 0 source errors.
- `tests/testthat/test-library-metadata.R` (new): the datasets are the files in `data/`; each description is at most 141 characters; no dataset has tags; the two descriptions are equal after whitespace is normalized; the two versions are equal. Its negative controls failed as they should, on 1.2.0's files and on the withdrawn tagged file.
- This section, CLAUDE.md's "Version 1.2.1", standing rule 5's skip-path sentence and the note in "Carried forward" item 3, and REVIEWERS.md's counts and patch-version sentence.

**The README's formulas** (J6), found by a tokenizer of fenced code, code spans and math (every match was inside `$…$`, none in code or plain text): `\,` 39 in 21 lines, replaced by a space; `y^*` 10 in 8 lines, now `y^{\ast}`; `\{ \}` 2 on one line, now `\lbrace \rbrace`; `\_` 5 in two expressions of one line (the panel R-equivalent paragraph), each now code formatting, `` `b[income_k] + b[income_k:educ_yrs] * educ_yrs` `` and `` `b / sqrt(1 + income_k^2)` ``. KaTeX 0.19.1 parsed 845 of 845 expressions before and 843 of 843 after. No match remains, and no expression begins or ends with a space. The changed table row (Binary's odds ratios) is outside "Relation to R defaults", so script 27's input is unchanged. `gh` is not installed on this machine, so the README's rendering on GitHub is checked after the push.

**Whether 2.7.41 accepts dataset tags** [verified: source, from the bytecode of the installed server, disassembled with jamovi's own Python]: `Modules._parse_module_defn` reads each dataset's `name`, `path` and `description`, and `tags` when present, and no other key, so an unknown key is ignored. `Instance._on_fs_request` sends the tags with each Data Library entry, and the client draws them as pills and matches them in the library's search.

**The suite** (standing rule 12; pinned, `TESTTHAT_CPUS=16`, the main process and all 16 workers read back High / 65535, nothing edited during the run): 18:24:52 to 18:43:04, **18.2 min**; **1,660 tests, 108,522 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8. stderr held only "Starting 16 test processes." The new file: 5 tests and 57 expectations. A first full run with the tags (16:55:32 to 17:16:03, 20.5 min) gave 1,660 tests and 108,542 expectations, the same otherwise.

**The build** (`jmvtools::install()`, 2.7.41; hard rules 2 and 7): 65.9 s, "Module installed successfully", the known `DeprecationWarning` only, stderr empty; `Built:` `2026-11-26 23:17:06 UTC` (the first 1.2.1 build) before and `2026-11-27 00:44:39 UTC` after. `raidermetrics_1.2.1.jmo`, 4,039,316 bytes, SHA-256 `47730BE2B0F39B1BD3614AA94A36594D37B909519F4FA53E68F4B0E950FFBD54`: 54 entries, the same names as 1.2.0's 2.7.41 build; `raidermetrics` the only package under `R/`; nothing development-only; no `temp/`. Against 1.2.0's build, 7 files differ: `DESCRIPTION` (Version, Description, Built), `Meta/package.rds`, `NEWS.md` (byte-identical to the working copy), `jamovi.yaml` and `jamovi-full.yaml` (14 fields: the 13 above and `build-time`; no tags), and `R/raidermetrics.rdb` and `.rdx`. The last two were expected to be identical. Compared object by object, their 626 objects agree (580 `identical()`, 44 R6 generators equal member by member, the S3 methods table and the exports equal), and only `.__NAMESPACE__.$spec` differs, its version: the lazy-load database records the package version. The other 47 files are byte-identical. `%APPDATA%\jamovi` was snapshotted before each install and restored after (`"identical": true`, 1,757 files).

**The Data Library check** (2.7.41; a probe built on `uitest/lib/jamovi.mjs`, at jamovi's own 1280 × 800 and at 1024 × 800, display scale 1.25; screenshots in `jamovi_dev\v121_work\`):
- **With the tags (J5), the first build.** No description or tag row reached the next entry's title: each description's bottom lay 9.8 px (OLS 15.1) above the next title, each tag row's 10.3 px. But 2.7.41 draws the pills over the description. Its stylesheet makes each entry's meta row a grid (`1fr max-content max-content`), with the description in columns 1 to 2 and the tags in column 2 of the same row. Testing each character's box against each pill's, the pills hid **32 to 75 characters of every description** (OLS 38 of 98, late payments 75 of 137, 401(k) 62 of 130). 28.14 puts tags beside the title and clamps the description to two lines [inferred: its client code and stylesheet, not run]. The owner withdrew J5 (option A).
- **Without the tags, the final build.** All ten displayed descriptions equal J4's text, and every entry's description ends 9.8 px (OLS 15.1) above the next title, at both sizes. No pills are drawn, and **0 characters are hidden in every entry**. The list panel has the same width at both sizes. The screenshots show the ten entries with their full descriptions, OLS on one line and the others on two (`probe2\library_default_1.png`, 1600 × 1000 px; `probe2\library_w1024_1.png`, 1280 × 1000 px; their hashes differ).

No Stata ran, so no serial-number scan was needed.

*Note (release step 3, 2026-11-27):* the gate passed (Section 16.12). Without pipelines it took about 10 h from the preflight's rerun, against J7's about 11 h. On GitHub, the README's `\operatorname` was refused, although the KaTeX check above had accepted it; K7 replaced it (Section 16.13).

### 16.12 Gate result (release step 2, 2026-11-26 to 2026-11-27)

**Status: PASSED** (the owner's K1, 2026-11-27), within J7's scope: no pipeline reran. The gate cloned `dev-1.2` at `b262f6c` afresh into `jamovi_dev\gate_1_2_1`, with the scratch folder `gate_1_2_1_scratch` and the validation library `gate_1_2_1_lib`. The clone committed nothing and pushed nothing. The reports are `jamovi_dev\reports\2026-11-26_1950_gate_1_2_1.md` (the preflight stop) and `2026-11-27_0557_gate_1_2_1.md`. It took about 10 h 3 min from the preflight's rerun (19:52 on 2026-11-26) to GATE DONE (05:55 on 2026-11-27), with jamovi in use from 21:03 to 05:54.

**The preflight stop and its rerun.**
- **The first preflight** (19:48 to 19:50) stopped at standing item (b). The daily scheduled task `\Launch Adobe CCXProcess` had started `CCXProcess.exe`, its `node.exe` and `AdobeIPCBroker.exe` at 19:24. Nothing had been cloned.
- **The owner's option (a):** the owner ended CCXProcess's process tree, disabled `\Launch Adobe CCXProcess` permanently, and disabled `\Adobe Acrobat Update Task` for the gate.
- **The rerun** (19:52:02) passed:
  - the gate folder was empty, no jamovi was running, and no other Claude Code session was open;
  - only jamovi 2.7.41.0 and 28.14.0.0 were installed, and `origin/dev-1.2` was `b262f6c`;
  - no Creative Cloud or Killer process was running, the seven services read Manual and stopped, and both tasks read Disabled.
- **The Acrobat DC helpers** (AdobeCollabSync twice, AcrobatNotificationClient, acrotray) ran throughout, recorded, as at 1.2.0.
- **One gate.** The stop and its rerun count as one gate (K1).

**The setup.**
- The clone took 8.1 s. HEAD was `b262f6c` after the clone and at the end.
- `hold_awake.ps1` (the clone's own, SHA-256 `A7904923…`) ran from 19:53:11.
- The clone got its own `.Rprofile`, and `npm ci` exited 0 in 12.1 s.
- `00_setup_r_validation_lib.R`, pinned, took 64.2 s: all 75 packages at their versions, jmvcore 2.7.35.
- **Standing item (c):** the 25 legacy files were copied into the gate folder, and every SHA-256 equals its record. `uitest/expected.R`, run alone over the eleven item files, read 438 items with 0 source errors in 150.4 s.

**The console.**
- Standing item (d): the session id, 2, came from `hold_awake.ps1`'s log, and `tscon` came at 20:01:13.
- From then to 05:54:56, `hold_awake.ps1` logged 7,100 rows. All show session 2, state 0, `Default` and LogonUI False. All show Console except the `tscon` moment's one row, whose station is empty.
- There was one station change in all, RDP-Tcp#0 to Console, before any UI file.

**The stall check** (standing item (a)), 20:01:31 to 21:01:31: **passed.**
- `hold_awake.ps1`'s largest gap was 6 s, with none over 7 s. The sampler's longest interval was 15.1 s.
- **Its load was the gate's `test_local()`.** It ran pinned with `TESTTHAT_CPUS=16`, and the main process and all 16 workers read back High / 65535 through their own handles (standing item (f)).
  - It ran from 20:01:31 to 20:19:24, **17.9 min**.
  - **1,660 tests, 108,522 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8.
  - stderr held only "Starting 16 test processes."

**The UI suite** ran file by file (`--only`) in `run.mjs`'s order, and each file was judged from its own outputs before the next started:

| Series | Time | Minutes | Items | Checks (passed) | Image checks | Helper gaps over 2 s |
|---|---|---|---|---|---|---|
| 2.7.41 | 21:04:04 to 01:26:25 | 259.2 | 438 | 5,640 (5,640) | 93 | 1 (2.80 s) |
| 28.14 | 01:27:48 to 05:53:17 | 263.0 | 438 | 5,640 (5,640) | 93 | 1 (2.83 s) |

- **Every file passed on its first attempt:** `RESULT: PASS`, with no NOT RUN and no rerun.
- There were 0 screenshot failures, 0 page errors, 0 reverts and 0 lost or unanswered option changes. Each series had only the two known changes without a request (ols item 9 step 4, fracreg item 10 step 7).
- `hold_awake.ps1`'s largest gap within each file's window was 6 s.
- Both `library_description` checks (intreg item 19, panelreg item 23) passed with J4's text in both series.
- V14 passed, and its oscillation did not recur.
- The 1.2.0 gate took 259.7 and 262.1 min.

**The builds** (hard rules 2 and 7):

| Build | `Built:` after | Entries | SHA-256 | install() |
|---|---|---|---|---|
| 2.7.41 | 2026-11-27 03:03:15 UTC | 54 | `14FAE2F5…` | 40.4 s |
| 28.14 | 2026-11-27 07:27:09 UTC | 55 (`README.md` added) | `D5F25A5F…` | 42.5 s |
| 2.7.41 reinstall | 2026-11-27 11:53:45 UTC | 54, the same listing | `3F256B35…` | 43.7 s |

- **Every build:** the `.jmo` was present, and the output, read in full, said "Module installed successfully" with stderr empty. Only `raidermetrics` is under `R/`, nothing development-only is inside, and no `temp/` was left.
- **The reinstall** differs from the first 2.7.41 build only in its four build-time files (`jamovi.yaml`, `jamovi-full.yaml`, `DESCRIPTION`, `Meta/package.rds`), as at 1.2.0.

**The restore** of `%APPDATA%\jamovi` (05:54, 3.2 s): `"identical": true`, 1,757 files. `modulesChanged` lists six files. They are the differences between the installed reinstall and release step 1's build, which was installed when the snapshot was taken.

**The observations** (K5, recorded, not acted on):
- **PickerHost in the foreground.** In 28.14's panelreg, `PickerHost.exe` (the File Picker UI Host) held the foreground in 157 of the file's 268 monitor rows. It took the foreground at item 15, step 1 (08:45:10 UTC), and kept it to the end of the file.
  - The session was unchanged, every check passed, and no step reported a focus failure. The foreground does not affect a run (CLAUDE.md, "UI suite").
  - What opened it is not known. It is to be looked at if it recurs.
- **`.rdb` and `.rdx` across clones.** They differ between release step 1's build (the main clone) and the gate's builds of the same code. The gate's own two 2.7.41 builds agree. The cause is inferred only: probably the build folder, which 1.2.0's release step 3 found in `.__NAMESPACE__.$path`.
- **The runner held by its own snapshot or restore.** It was held for 42 to 48 s at four files (2.7.41 fracreg; 28.14 tobitreg, ordreg and fracreg), with the helper's clock steady. These counted as lines read late, not gaps, as designed.

**The gate's documentation findings:**
- 1 and 2: `\Launch Adobe CCXProcess` fires daily at 19:24, and `\Adobe Acrobat Update Task` at 22:00, inside an evening gate. K3.
- 3: the preflight's top 10 by CPU, taken from `Get-Process` without elevation, missed protected processes. K4.
- 4: "its hash check" after the clone was undefined. K4.
- 5: `RAIDERMETRICS_REF_DIR` for `test_local()`. K4.
- 6: the gate's times. K4.
- 7: the prompt and step 1's report were otherwise clear. Recorded.
- Section 9, item 5: `reports\status.md` had 80 lines. K6.

**The owner's decisions** (2026-11-27):
- **K1.** The gate is accepted as PASSED, within J7's scope. The preflight stop and its rerun are one gate: the owner ended Creative Cloud's process tree, and nothing was cloned before the rerun.
- **K2.** The gate's two choices are accepted: the two analysis scripts (`silences.R`, `judge_ui.R`) copied from the 1.2.0 gate's tooling, unchanged but for their first comment line; and going on after the PickerHost foreground.
- **K3.** The machine changes are recorded as fact. The owner disabled `\Launch Adobe CCXProcess` on 2026-11-26. From now on:
  - a gate's preflight expects that task Disabled, and treats Enabled as a finding to raise with the owner before going on;
  - the owner disables `\Adobe Acrobat Update Task` before an evening gate and re-enables it after GATE DONE, one of the owner's start steps in every gate prompt;
  - the Acrobat DC helpers stay allowed and recorded. CLAUDE.md, standing item (b).
- **K4.** Findings 3 to 6 are taken as written, in CLAUDE.md's "Releasing a version", step 2:
  - the preflight's top 10 by CPU comes from `Get-Counter '\Process(*)\% Processor Time'`;
  - "its hash check" becomes "its HEAD check";
  - `test_local()` in a gate sets `RAIDERMETRICS_REF_DIR` to the gate's scratch folder itself;
  - a gate without pipelines takes about 10 h from the preflight, and the UI suite about 4.3 to 4.5 h per series.
- **K5.** The three observations above are recorded, not acted on.
- **K6.** `reports\status.md` (80 lines, outside the repository) is archived as `status_through_1.2.1.md`, and a new `status.md` starts under the 50-line limit.

### 16.13 Release step 3 result (2026-11-27)

**Status: done.** One commit on `dev-1.2`, "1.2.1: release step 3 (gate recorded, documentation)". `main` was fast-forwarded to it and tagged `release-1.2.1` (annotated, "raidermetrics 1.2.1"), and `main`'s 2.7.41 build was installed. `release-1.2.0` stays at `0ff5bb4`, `release-1.1.0` at `ade5ab7` and `release-1.0.0` at `44981d7`. As at 1.1.0 and 1.2.0, the pushes are recorded in the report, not here.

**No output was regenerated.** No pipeline reran (J7), and nothing from the gate was copied in. The commit changes Markdown files only.

**The documents:**
- **This specification:** Sections 16.12 and 16.13, the status line, and a dated note after Section 16.11.
- **CLAUDE.md:**
  - "Releasing a version", step 2: the HEAD check, `RAIDERMETRICS_REF_DIR` for `test_local()`, the 1.2.1 gate's times with "about 4.3 to 4.5 h per series", and standing item (b) with K3 and the `Get-Counter` list (K4);
  - "UI suite": the PickerHost observation (K5);
  - "Version 1.2.1": released, and the gate's actual time.
- **README.md and NEWS.md, for K7 only.** GitHub's math renderer refuses `\operatorname` ("The following macros are not allowed: operatorname"). KaTeX accepts it, which is why release step 1's check passed.
  - The five occurrences, four in the README and one in NEWS.md's 1.1.0 entry, are now written with `\text{...}`, with the function's argument in parentheses: `\text{asinh}(x)` (twice, once in each file), `\text{asinh}(y)`, `\text{Var}(y \mid x)` and `\text{asinh}(x2)`.
  - The 1.1.0 entry's markup changed, not its wording.
  - No `\operatorname` remains in README.md, NEWS.md or REVIEWERS.md. KaTeX 0.19.1 parses all 843 of the README's math expressions and all 25 of NEWS.md's, and the two files now use 41 distinct macros.
- **REVIEWERS.md** is unchanged: its present-tense counts are the gate's (438 items, 5,640 checks, 1,660 tests, 108,522 expectations).
- **`RELEASE_1_2_PLAN.md`** is unchanged (CLAUDE.md, "Version 1.2.0").

**The full suite** (standing rule 12): parallel, 16 workers, pinned, with the main process and every worker read back High / 65535, jmvcore 2.7.35, and nothing edited during the run. It ran from 10:05:28 to 10:23:21, **17.9 min**. **1,660 tests, 108,522 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." This paragraph was written after the run. The commit changes only Markdown files; of these, the tests read only README.md, whose R-equivalent code blocks K7 did not touch. No Stata ran, so no serial-number scan was needed.

---

## 17. Decisions for Stop 1

### 17.1 DECISION NEEDED (settled at Stop 1)

**Settled on 2026-11-21 by the owner: V0-A to V0-H, each as recommended, option (a) in every case.** The table keeps the questions as they were put.

Each is where the plan and the released code disagree, or where the plan leaves the choice to V0 and the choice changes user-visible output. The recommendation is first.

| # | Question | Options | Recommendation |
|---|---|---|---|
| V0-A | Fractional Regression has no Papke–Wooldridge tests (Section 1.4, item 1), so the plan's condition for leaving out the link test cannot hold | (a) the link test in Fractional Regression, as the plan's list of analyses gives it; (b) (a) plus Papke and Wooldridge's RESET-type test, a scope addition; (c) no link test there | **(a)**: it follows the plan's own rule; (b) adds an item the plan did not scope and 1.0.0 deferred (F4) |
| V0-B | Binary Regression already shows the AUC in Model Fit (Section 1.4, item 2); the plan's SE and interval would extend it | (a) a new table, Area Under the ROC Curve (Area, SE, Lower, Upper), with its own option; Model Fit's AUC unchanged; (b) leave the AUC as it is, with no SE or interval; (c) add the SE and interval as columns of Model Fit | **(a)**: (c) changes an existing table when `auc` is on, against the invariance rule; (b) drops a plan item |
| V0-C | The counts plot's bins (Section 1.4, item 3) | (a) the existing frequency table's bins (the 5% cap, at most 20), so the plot draws that table and the table is its plotted values; (b) the plan's cap near the 99th percentile, with a new table | **(a)**: plot and table agree (Plan, "a plot never disagrees with a table"), and the table is already validated; a long tail is already folded into "K or more" |
| V0-D | The normality test's bootstrap in Interval Regression needs each draw mapped to an observed interval, which two bound variables do not define | (a) with bracket codes (the cut points define the bands); with two bound variables, when every row's interval is one cell of the grid of all the finite bounds (exact values kept exact), the bands are that grid; otherwise the row is blank with a footnote; (b) bracket codes only; (c) no normality test in Interval Regression (heteroskedasticity only) | **(a)**: the bundled bands qualify, and the rule is checkable; V1 confirms a Stata reference by the do-file computation (Q-T4) |
| V0-E | Panel Regression under first differences: the plan says the margins plot "excludes the unit effects" under FE and FD, but 1.1.0's settled OD-7 gives FD no predicted levels (the intercept is a trend) | (a) under FD, no margins plot and no eyex or eydx (they need a level), with `panel_no_levels`' reason; the effect plot and dyex shown; (b) plot the differenced model's linear prediction, and compute every elasticity from it | **(a)**: consistent with OD-7 and with Predictive Margins under FD; (b) would plot a change as if it were a level |
| V0-F | The share of failed bootstrap replicates above which the p-value is blank (the plan leaves it to V0) | (a) 5%; (b) 1%; (c) 10% | **(a)**: under the fitted model failures should be rare (Section 9.1: none in 499 on the bundled data); 5% bounds their effect on p at ±0.05 in the worst case |
| V0-G | The plotted-values tables of the Q-Q plot and the ROC curve, whose points number $n$ (the plan: "a checkbox under each plot") | (a) none for these two; their points are validated through pipelines 87 and 89 and their tests' tables carry the UI's numbers; (b) full tables of $n$ rows; (c) summary tables (Q-Q: the residuals' 1, 5, 10, 25, 50, 75, 90, 95, 99% quantiles against the normal's; ROC: sensitivity and specificity at cutoffs 0.1 to 0.9) | **(a)**: a 2,000-row table helps no student; (c) is a reasonable middle course if the owner wants a table |
| V0-H | The multinomial probit's 50-point grids take about 14 s (margins) and 17 s (effects) on the bundled data, more than its 12 s fit (Section 9.2) | (a) keep 50 points everywhere; the cost is paid only when the plot is ticked and again only when its `clearWith` options change; (b) 25 points for the multinomial probit only, halving it; (c) (a) with an INFO when the plot is ticked in the multinomial probit, saying it takes longer | **(a)**: one grid size everywhere keeps the plots and their references alike, and the plan's 50 points apply; (c) if the owner wants students warned |

### 17.2 Proposals a careful reader could have made differently

**Settled on 2026-11-21 by the owner: proposals 1 to 10 stand as written.**
1. **The CM row is blank under clustered SEs** (Section 4.2): the bootstrap draws rows independently. The alternative: shown with a footnote.
2. **`cmSeed` default 12345; `cmReps` from 99 to 9999** (Section 4.2).
3. **No asymptotic CM p-value** is shown beside the bootstrap one (Section 4.2).
4. **The Q-Q plot in the residuals' units** with `qnorm`'s plotting positions $i/(n+1)$ (Section 5.5), rather than standardized residuals against $\Phi^{-1}$ with R's `ppoints()`.
5. **The effect plot reuses 1.1.0's Focal and Moderator boxes** (Section 5.3), as the plan's "the same boxes" reads, rather than boxes of its own.
6. **RESET standardizes $\hat y$ before its powers** (Section 3.4; the test is invariant to it); V1 confirms `ovtest`.
7. **Wooldridge's test is a row of Specification Tests,** computed only with `specTests` on (Section 4.4), rather than a table of its own.
8. **Table names:** "Average Elasticities" and "Elasticities at the Means" (Section 6.2); "Heteroskedasticity Tests" for Linear (two rows) and "Heteroskedasticity Test" for the Tobit family (one row).
9. **`hlGroups` from 3 to 100,** and a separate checkbox for the groups table (Section 4.3).
10. **The link test reports both `_hat` and `_hatsq`** (Section 4.6), as `linktest` does, rather than the square alone.

### 17.3 DECISION NEEDED: V1's contradictions (2026-11-21)

Section 10.1's answers that contradict the specification. No reference was written (V1, Part 2). The recommendation is first.

**Settled by the owner on 2026-11-21** (the sections named are changed to match):
- **V1-A:** Breusch–Pagan and White are shown under classical and heteroskedasticity-robust SEs (every HC type), and blank with a footnote under clustered SEs (and under probability weights, per Q-L1); the departure from Stata (which refuses them after `vce(robust)`) is recorded in the README. Section 3.
- **V1-B:** (a), and pipeline 87 adds a case above 5,000 rows with a by-hand Royston reference (R's `shapiro.test()` stops at 5,000). Sections 3.5, 11.2.
- **V1-C:** (a). **V1-D:** (a). Section 4.2.
- **V1-E:** (b) for eyex and eydx: blank, with a footnote, when any prediction is at or below 0; dyex always shown; the departure from Stata (which computes them after `regress` and `tobit`) is recorded in the README. Section 6.2.
- **V1-F:** (a). **V1-G:** (a). Section 4.6.
- **Also:** Wooldridge's test's independent R reference is the by-hand regression, with `plm::pwfdtest()` a cross-check only (Sections 11.2, 11.6); pipeline 91 has an explicit convergence plan for truncated regression (Section 11.2); every pipeline do-file reloads its data before each command block (Section 11.2, after the artifact of Section 10.1); `x11_r_behavior.R` is added to `validation/r_validation_lib.R`'s header (with V1's scripts).

| # | Contradiction (Section 10.1) | Options | Recommendation |
|---|---|---|---|
| V1-A | **Breusch–Pagan and White under robust and clustered SEs** (Q-L2). Stata refuses `estat hettest` after `vce(robust)` and `vce(cluster)`, and `estat imtest` after `vce(cluster)`. Its values, where it computes them, do not depend on the SE type. Section 3 shows them whatever the SE type, and the module's default SE is HC1 | (a) show both under every SE type, as Section 3 says, and record the departure from Stata in the README (CONVENTIONS 2.3); (b) follow Stata: Breusch–Pagan blank under HC1 and clustered SEs (not HC3, which Stata's string test lets through), White blank under clustered SEs; (c) blank both under any SE type but classical | **(a)**: the statistic describes the OLS residuals, and Stata gives the same value where it allows it; (b) would blank Breusch–Pagan at the default SE and keep an inconsistency (HC3) |
| V1-B | **Shapiro–Wilk outside 4 ≤ n ≤ 2000** (Q-L3). Stata computes W, z and p for any n from 3 (5,000 checked) with the note "The normal approximation … is valid for 4<=n<=2000". Section 3.5 (from the plan) blanks the row there | (a) show the row for n ≥ 3, as Stata does, with a footnote giving Stata's range; (b) blank it outside 4 to 2,000, as the plan and Section 3.5 say, and record the departure | **(a)**: Stata's convention (Plan, "Principles"), and the footnote carries the caution; the skewness–kurtosis row still reports from n = 8 |
| V1-C | **`tobcm` does not run unchanged under Stata 19** (Q-T2): `r(109)` after any modern `tobit`; it runs only after `version 12: tobit …, ll(0)`, and only for left-censoring at 0 | (a) keep `tobcm` pinned as a cross-check of the CM statistic (after `version 12: tobit`, left-censoring at 0), and compute the Stata references in the do-file: the statistic with analytic scores (agreeing with `tobcm` within 4e-15) and the bootstrap (88d) at tight tolerance; (b) drop `tobcm` and its pin, with the do-file computation only | **(a)**: the references rest on the do-file computation either way (rule 5 from 1.1.0); `tobcm` still independently confirms the statistic's formula |
| V1-D | **The bootstrap p-value's convention** (Q-T2). `tobcm` reports critical values, not a p-value, so Section 4.2's "the module follows `tobcm`'s convention" has nothing to follow | (a) $p = (1 + \#\{\text{CM}^*_r \ge \text{CM}\})/(B_{\text{ok}} + 1)$; (b) $p = \#\{\text{CM}^*_r \ge \text{CM}\}/B_{\text{ok}}$, as Section 4.2's formula is written | **(a)**: the usual Monte Carlo p-value (it is never 0 and gives an exact-level test); Section 11.3's bound applies to either, both sides using the same |
| V1-E | **Elasticities with predictions at or below 0** (Q-E1, Q-PN3). Stata computes `eyex` and `eydx` after `regress` and `tobit, predict(xb)` whatever the sign of the predictions, but refuses them after `xtreg, be` (`r(459)`). Section 6.2 follows "what Stata does", which differs by command | (a) always compute them, with the footnote `elas_domain` when any prediction is at or below 0 (Between: a departure from Stata's refusal, recorded); (b) blank eyex and eydx whenever any prediction is at or below 0 (Stata's Between behavior everywhere); (c) follow each command exactly (Between blank, the others computed) | **(a)**: one rule for all eleven analyses, matching Stata in all but one estimator, and the footnote warns where the ratio is unstable |
| V1-F | **The link test's refit** (Q-K1, Q-K2). `linktest` carries the weights but not the SE type, the limits or the exposure, and its `_hat` includes the offset. So after `vce(robust)` its default refit is model-based, and after `tobit` or `truncreg` it silently drops the censoring or truncation. Section 4.6 refits with the analysis's SE type and limits, $\hat\eta$ without the offset and the refit with it | (a) the refit uses the analysis's SE type, cluster, weights and limits, as Section 4.6 says, with $\hat\eta$ **including** the offset and **no** offset in the refit (Stata's offset convention); the reference is `linktest, <those options typed>`; the README says Stata's default `linktest` does not carry them; (b) follow `linktest`'s defaults exactly (model-based SEs whatever the analysis's; no limits in the Tobit family's refit); (c) Section 4.6 as written ($\hat\eta$ without the offset, the refit with it), referenced by the refit written in the do-file | **(a)**: the refit is then the analysis's own model, which is what the test is about; (b) would refit Tobit as linear regression |
| V1-G | **No `linktest` after `fracreg` (`r(131)`) or `intreg` (`r(198)`)** (Q-K1). V0-A put the link test in Fractional Regression, and Section 4.6 in Interval Regression, both with `linktest` as the reference | (a) keep both, with the Stata reference written in the do-file as exactly the refit `linktest` would run (`fracreg logit y _hat _hatsq, vce(…)`; `intreg lo hi _hat _hatsq, …`); (b) leave the link test out of Fractional and Interval Regression, and say why | **(a)**: the do-file refit is the same computation, and V0-A already chose the link test for Fractional Regression |

---

## References

**Checked in the plan (14 November):** Drukker (2002), Drukker (2003), Pagan and Vella (1989), Skeels and Vella (1999), Mize (2019), Bellemare and Wichman (2020), as the plan lists them.

**Confirmed in V0 (2026-11-21) against publisher, RePEc or library catalogue records** (the plan's "to confirm" list, plus the three papers behind Sections 3.5 and the Shapiro–Wilk algorithm). The full texts were not read; the records confirm authors, title, journal, volume, issue, pages and DOI.

- Anscombe, F. J. and W. J. Glynn (1983). Distribution of the kurtosis statistic b₂ for normal samples. *Biometrika* 70(1): 227–234. doi:10.2307/2335960.
- Breusch, T. S. and A. R. Pagan (1979). A simple test for heteroscedasticity and random coefficient variation. *Econometrica* 47(5): 1287–1294. doi:10.2307/1911963 (the Econometric Society's page).
- D'Agostino, R. B., A. Belanger and R. B. D'Agostino Jr. (1990). A suggestion for using powerful and informative tests of normality. *The American Statistician* 44(4): 316–321. doi:10.2307/2684359.
- DeLong, E. R., D. M. DeLong and D. L. Clarke-Pearson (1988). Comparing the areas under two or more correlated receiver operating characteristic curves: a nonparametric approach. *Biometrics* 44(3): 837–845. doi:10.2307/2531595.
- Hosmer, D. W. and S. Lemeshow (1980). Goodness of fit tests for the multiple logistic regression model. *Communications in Statistics – Theory and Methods* 9(10): 1043–1069.
- Koenker, R. (1981). A note on studentizing a test for heteroscedasticity. *Journal of Econometrics* 17(1): 107–112. doi:10.1016/0304-4076(81)90062-2.
- Pregibon, D. (1980). Goodness of link tests for generalized linear models. *Journal of the Royal Statistical Society, Series C (Applied Statistics)* 29(1): 15–24. doi:10.2307/2346405 (RePEc; one citing list gives 15–23, so V8 checks the end page against JSTOR before the README cites it).
- Ramsey, J. B. (1969). Tests for specification errors in classical linear least-squares regression analysis. *Journal of the Royal Statistical Society, Series B* 31(2): 350–371. doi:10.1111/j.2517-6161.1969.tb00796.x.
- Royston, P. (1991). sg3.5: Comment on sg3.4 and an improved D'Agostino test. *Stata Technical Bulletin* 3: 23–24. (RePEc dates the issue 1992, vol. 1(3); Stata's manuals cite 1991. The README follows the manual, with RePEc's record named.)
- Royston, P. (1992). Approximating the Shapiro–Wilk W-test for non-normality. *Statistics and Computing* 2: 117–119. doi:10.1007/BF01891203.
- Royston, P. (1995). Remark AS R94: A remark on Algorithm AS 181: the W-test for normality. *Applied Statistics* 44(4): 547–551. doi:10.2307/2986146.
- Shapiro, S. S. and M. B. Wilk (1965). An analysis of variance test for normality (complete samples). *Biometrika* 52(3–4): 591–611. doi:10.1093/biomet/52.3-4.591.
- White, H. (1980). A heteroskedasticity-consistent covariance matrix estimator and a direct test for heteroskedasticity. *Econometrica* 48(4): 817–838. doi:10.2307/1912934.
- Wooldridge, J. M. (2010). *Econometric Analysis of Cross Section and Panel Data*, 2nd ed. MIT Press. Section 10.6.3 (pp. 319–320, as cited by the `plm` documentation of `pwfdtest`; the book's text was not read, so V1 confirms the section against a copy).

**Unconfirmed in V0, for V1:** the Stata 19 manuals the plan names ([R] margins, [R] marginsplot, [R] regress postestimation, [R] logistic postestimation, [R] linktest, [R] poisson postestimation, [R] intreg, [R] sktest, [R] swilk, [R] roctab, [R] lroc), read from the installed Stata 19 documentation in V1, with each "Methods and formulas" the specification relies on (Section 10).

**Design and history:** the plan, its [margins plot mockup](https://claude.ai/artifact/3YrWdHHppWnwB3usEzkY91) and the [14 November draft](https://claude.ai/artifact/9DJuidD7ZhWzTNBmxuUZF7), as the plan links them.
