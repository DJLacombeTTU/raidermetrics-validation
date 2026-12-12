# INTERACTIONS_SPEC.md: interaction, polynomial, log and IHS terms (version 1.1.0)

Version 1.1.0 lets students declare interactions, squares, and log and inverse hyperbolic sine (IHS) transformations in every analysis of the `raidermetrics` module. Marginal effects, margins and tests then account for those terms correctly. The plan is [`RELEASE_1_1_PLAN.md`](RELEASE_1_1_PLAN.md), the owner's, settled 2026-11-14 and never edited here. This specification follows the plan. Where the plan and the 1.0.0 code disagree, the specification follows the plan and lists the disagreement in Section 15, "Decisions settled at Stop 1", where the owner settled each one.

**Status: phase X0, the specification, written 2026-11-14; approved by the owner at Stop 1 (2026-11-14), with the decisions of Section 15. Phase X1: the behavior checks run 2026-11-14 (Section 9.5); OD-7 settled differently after X1, with decisions X1-A to X1-E (Section 15); Part 2's Stage A stopped 2026-11-15, decisions X1-F to X1-J (Section 15), and decisions X1-K on pipeline 85's failures that afternoon; the references of pipelines 74a and 75 to 85 written in Stage B on 2026-11-16 (Section 9.5), with decisions X1-L (Section 15). Phase X2: the capture of 1.0.0's design matrices written and the term engine added (`R/terms_engine.R`, not yet called), 2026-11-16 (Section 10.4). Phase X3: the engine called by every analysis with no terms, the first invariance layer passed, and the UI suite passed in both series, 2026-11-16 (Section 10.5). Phase X4: effects and tests through the record in every analysis, against pipelines 75 to 84; the ±Inf rule, the Poisson Notice and the CONVENTIONS 4 amendment; and the second invariance layer passed after the owner's decisions on its stop, 2026-11-17 (Section 10.6). Phase X5: the owner's decision X5-A; log and IHS covariates in every family and the log and IHS outcomes, against all of pipeline 85; invariance rechecked, 2026-11-17 (Section 10.7). Phase X6: the suite in parallel; the squares probe (the power box); the jamovi layer in all eleven analyses, with the owner's X6 decisions; the README's examples; built and installed in 2.7.41; invariance rechecked and the full suite passed, 2026-11-17 (Section 10.8). Phase X7: CLAUDE.md amended; the edge rows T01 to T28; the auxiliary-fit audit, with one defect fixed; pipeline 86; the unused 1.0.0 helpers removed; the full suite passed; stopped at Stop 2, 2026-11-17 (Section 10.9). Phase X8: the owner's Stop 2 decisions; the eleven 1.0.0 files; two module defects found by the items and fixed on the owner's decisions, and two panel declarations under the widened rule; the click-through items X1 to X8 in every file; every item file passed in both series, and the full suite passed, 2026-11-19 (Section 10.10). Phase X9, release step 1: the README, NEWS and REVIEWERS.md; the cross-check against `marginaleffects` and `sandwich`; the rerun subsection for the gate (Section 9.6); version 1.1.0; the full suite passed, 2026-11-19 (Section 10.11).** 1.1.0's phases are named X0 to X9 (OD-14; Interval Regression's I0 to I7 keep their names). Branch `dev-1.1` from `main` at `5c2373b`. `release-1.0.0` stays at `44981d7`.

**Sources.**
- **The code** of the 1.0.0 module, read at `5c2373b`. Every reference `file:line` is to that commit (Section 13 holds the inventory).
- **Headless checks,** run on 2026-11-14 with R 4.5.3 and jmvcore 2.7.35 from scripts in `%USERPROFILE%\Desktop\jamovi_dev\i0_1_1_work\`, outside the repository. `b15_inf_nonint.R` (9.8 s) wrote `b15_results.csv`; `b15_truncated.R` reran the truncated-regression rows (Section 13.5).
- **jamovi's controls:** the installed jmvtools compiler's schemas, the jamovi 2.7.41 and 28.14 client code under `C:\Program Files` (read only), jmvcore 2.7.35's source and dev.jamovi.org (Section 13.6). Nothing was built, installed or launched.
- **No Stata run in X0.** Every Stata behavior stated here was the plan's, or was marked "X1 confirms". CONVENTIONS 7's exploratory do-file came in X1, after this specification (Section 1.3, exception 1); its results are in Section 9.5, and each mark now cites them.

**Marking.** Every jamovi or R behavior relied on is marked **[verified: source]**, **[verified: test]** (a run made in X0), **[verified: docs]** or **[inferred]**.

---

## 1. Decisions and conventions

### 1.1 Settled by the owner in the plan (2026-11-14)

The plan's decisions table (Plan S12) holds rows 1 to 12 and 7a. They are settled, and this specification implements them:

| # | Decision | Where |
|---|---|---|
| 1 | Two-way terms only | Section 2 |
| 2 | A product without its main effects is allowed, with a Notice | Section 2.6, Section 7 |
| 3 | The per-variable joint test is included | Section 3.9 |
| 4 | Generalized ordered models: terms with one coefficient; only main effects vary | Section 4 |
| 5 | Zero inflation: terms in the count equation only | Section 4 |
| 6 | Log and IHS: covariates everywhere; the outcome in linear and panel linear models | Sections 2, 3.10, 3.11 |
| 7, 7a | Poisson with non-integer outcomes: allowed, as pseudo-maximum likelihood, with a Notice; zero inflation refused | Section 5.2 |
| 8 | Conditional-effect defaults: mean ± 1 SD; two distinct values; every factor level | Section 3.6 |
| 9 | The difference between conditional effects, with a delta-method SE | Section 3.7 |
| 10 | Turning points in monotone-link analyses; a Notice in ordered and multinomial models | Section 3.8 |
| 11 | Negative binomial with non-integer outcomes refused | Section 5.2 |
| 12 | Inflation-equation terms and varying interactions in 1.3.0 | Out of scope |

### 1.2 The invariance guarantee (Plan S2)

A model with only main effects and no transformations gives 1.0.0's results. The protocol is in Section 10.

### 1.3 Conventions and exceptions

The specification follows CONVENTIONS.md: Sections 2 (choosing a convention), 3 (inference), 4 (data handling), 5 (messages and labels), 6 (bridges), 7 (validation) and 8 (shared building blocks). Exceptions and amendments:

1. **CONVENTIONS 7, "an exploratory Stata do-file settles Stata's behavior before the spec is written".** The plan puts Stata's behavior in X1, after this specification (Plan S10). The behaviors this specification takes from the plan are marked "X1 confirms". Any X1 finding that contradicts the specification stops with DECISION NEEDED, and the specification is changed only by the owner's decision. Reason: the plan's order, settled by the owner.
2. **CONVENTIONS 4 gains a rule for infinite values** (Plan S6, item 4): a value of ±Inf is treated as missing, with a Notice. 1.0.0 rejects it (Section 13.5). This changes a convention, so by CONVENTIONS 2.4 it is recorded in CONVENTIONS 9 with its date. The amendment's text is in Section 5.1, approved at Stop 1 (Section 15, OD-4), and it is written in X4.
3. **CONVENTIONS 4, "The module never recodes an outcome on its own".** A log or IHS outcome is a transformation the student asks for, not a recoding by the module, so this is not an exception. It is recorded here because a reader could take it for one.
4. **CONVENTIONS 6.1 and 6.2** (the Stata equivalence and "Relation to R defaults" tables). Transformed covariates and outcomes have no single Stata form (Plan S3). Their Stata equivalence rows name a generated variable plus the hand computation (`nlcom`, a `margins` expression, or a hand-set `at()`). The R rows name `log(x)` and `asinh(x)` in the formula.

---

## 2. The term engine

One shared builder, base R only (Plan S2: no new dependencies), replaces `prep_design()` (`R/ols_design.R:196`). It builds the design matrix from the data and a list of terms, and keeps a **record** of every column. Every other part of the module reads the record: marginal effects, margins, tests, labels, and the 1.2.0 plots and elasticities (Plan S3).

### 2.1 The five term kinds (Plan S3)

| Term | Columns | Reference form |
|---|---|---|
| Covariate × covariate | one column, $x_1 x_2$ | Stata `c.x1#c.x2` |
| Factor × covariate | one per non-reference level $l$ of $f$: $1(f = l)\,x$ | Stata `i.f#c.x` |
| Factor × factor | one per pair of non-reference levels $(l, m)$: $1(f_1 = l)\,1(f_2 = m)$ | Stata `i.f1#i.f2` |
| Square of a covariate | one column, $x^2$ | Stata `c.x#c.x` |
| Log or IHS of a covariate | one column, $\ln x$ or $\operatorname{asinh} x = \ln(x + \sqrt{x^2 + 1})$, **in place of** $x$ | a generated variable in Stata; `log(x)`, `asinh(x)` in an R formula |

**Terms combine:** a transformed covariate enters a product or a square as any covariate does. $\ln(\text{income}) \times \text{age}$ uses $\ln(\text{income})$, and the square of a log covariate is $(\ln x)^2$. A covariate is transformed everywhere it appears, or nowhere: its transformation is a property of the variable, not of one term.

### 2.2 The record

Every column $c$ of $X$ has:
- `key`: a unique character key (Section 2.4);
- `kind`: `intercept`, `covariate`, `level`, `product` or `square`;
- `components`: one or two entries, each `(variable, form, level)`, with `form` one of
  - `value`: the covariate's value on its transformed scale, $h = t_v(x_v)$, with $t_v$ the identity, $\ln$ or $\operatorname{asinh}$;
  - `indicator`: $h = 1(f_v = l)$;
- `transform`: for each covariate component, `none`, `log` or `ihs`;
- `term`: the term the column belongs to (a main effect or a declared term), so a joint test finds its columns;
- `omit_reason`: as in 1.0.0 (`reference`, `absent`, `perfect`, `collinear`, `dep_constant`, `time_invariant`), plus `cell_empty` (Section 2.7).

The column's value is the product of its components, $X_{ic} = \prod_k h_{ik}$. Its derivative with respect to a covariate $v$ (Section 3.2) is
$$\frac{\partial X_{ic}}{\partial x_v} = \sum_{k:\ \text{var}(k) = v} t_v'(x_{iv}) \prod_{l \ne k} h_{il},$$
with $t'(x) = 1$, $1/x$ and $1/\sqrt{x^2 + 1}$ for the identity, the log and the IHS. For a square this gives $2\,t_v(x)\,t_v'(x)$. A factor has no derivative: its effect is a discrete change (Section 3.3).

### 2.3 Coding (Plan S3)

Coding is 1.0.0's:
- treatment contrasts with the first level present in the estimation sample as the reference (CONVENTIONS 4, `R/ols_design.R:221-222`);
- Ordinal factors are made unordered first (`R/ols_design.R:18-20`).

A factor's level columns in a product use the same reference as its main effect. When a factor appears only in a product (Section 2.6), its reference is still its first present level.

**A departure from Stata** (settled after X1, X1-I). For a factor × covariate product without the factor's main effect, the module keeps this first-level coding: the product's columns are levels 2 to $L$ times $x$. Stata's `i.f#c.x` codes it the same way when `c.x` is in the model (level 1's column is then omitted as collinear), but without `c.x` it estimates a slope for every level, level 1 included (X1: `regress y x1 i.f1#c.x2` posts `1b.f1#c.x2`, `2.f1#c.x2` and `3.f1#c.x2`, all estimated). Without $x$'s main effect the module's reference level therefore has slope 0, a different model from Stata's default. The Stata equivalent of the module's model writes the levels out with `bn` (`2bn.f#c.x 3bn.f#c.x`). The X9 README records the departure (CONVENTIONS 2.3).

### 2.4 Keys and labels

**Keys.** The 1.0.0 keys stay (`R/ols_design.R:12-13`): `intercept`, `cov:<name>`, `fac:<nchar>:<name>:<level>` (CONVENTIONS 8). New keys, with every name and level length-prefixed so a key is unique whatever characters it holds:
- a transformed covariate: `log:<name>` or `ihs:<name>`, in place of `cov:<name>`;
- a square: `sq:<base key>`, for example `sq:cov:x1` or `sq:log:x1`;
- a product: `prod:<nchar(k1)>:<k1>:<k2>`, with $k_1$ and $k_2$ the component keys in the order the term lists them.

Keys are internal (not shown) and fall within the decision budget (CLAUDE.md, standing rule 4).

**Labels (Plan S3; OD-5, settled at Stop 1).** A factor level in a product keeps 1.0.0's form, `f1: High` (`R/ols_design.R:49`), so a product's label repeats its main effects' rows. The plan's `f1 = High × x2` became `f1: High × x2`. The plan's other labels stand:

| Column | Label | Plan's label |
|---|---|---|
| covariate × covariate | `x1 × x2` | the same |
| factor level × covariate | `f1: High × x2` | `f1 = High × x2` |
| factor × factor | `f1: High × f2: Low` | `f1 = High × f2 = Low` |
| square | `x1²` | the same |
| log, IHS | `ln(income)`, `asinh(wealth)` | the same |
| square of a log | `ln(income)²` | the same |

**Order (Plan S3; OD-6, settled at Stop 1):** main effects first, in 1.0.0's order (covariates in box order, then factors in box order; `R/ols_design.R:212-243`), whatever order the Model Builder lists them in. The declared terms follow in the order the student declares them. Within a factor term, levels go in level order, the first factor's levels varying slowest, as Stata lists `i.f1#i.f2`. With main effects in 1.0.0's order, the X3 design-matrix check (`identical()`, column order included) holds whatever order the Model Builder shows.

### 2.5 The log's domain (Plan S3)

A covariate set to log with any value at or below zero, among the rows used, stops the analysis (`log_domain`, Section 7.2). The message names the variable and the number of such rows, and recommends the IHS. The IHS accepts any value. The check runs after listwise deletion, so it counts only rows that would be used.

### 2.6 Hierarchy (Plan S3, decision 2)

A product or square whose base variable is not a main effect of the model is estimated as declared, as Stata does, with the WARNING `hierarchy` (Section 7.3). A square without its main effect counts the same way.

### 2.7 Omitted columns (Plan S3)

- **An empty cell.** A factor × factor column, or a factor-level × covariate column, that is zero in every row used, is omitted before the QR step with the WARNING `cell_empty`, which names the cell (Section 7.3). Without this step it would be omitted as collinear, under a message that names collinearity, which misleads.
- **Margins at an empty cell** (settled after X1, X1-I). A margin is blank, with the WARNING `effect_not_identified`, when a row of its counterfactual design falls in an empty cell: it has a nonzero value in an omitted empty-cell column, whose coefficient is not identified. These are exactly the margins Stata's `margins` reports as "not estimable" without `noestimcheck` (T03: the discrete change to a level of one factor, and the predictive margin at a level of the other, when the combination has no rows). The references keep both the `noestimcheck` values and Stata's estimability flags (`est_*` blocks, reported, not judged), so X4's tests check the blanking against the flags. Sections 3.3 to 3.7 apply the rule.
- **A collinear column** (a 0/1 covariate squared, a product equal to a main effect, two collinear products) is omitted by the existing QR rule (`collinear_columns()`, `R/ols_design.R:258-264`; lm()'s routine and tolerance), with the existing WARNING `collinear_omitted` naming its label. A later column is dropped before an earlier one, so a square or a product goes before the main effect it duplicates.
- **A repeated term** (the same term declared twice, in either order of its variables) is rejected (`term_repeated`, Section 7.2).
- **A term with the outcome** is rejected by 1.0.0's `variable_repeated` (`R/ols_design.R:86-87`), since a term's variables come from the covariate and factor boxes.

### 2.8 No automatic centering (Plan S3)

Covariates are used as given, as in Stata. The README recommends centering a covariate before interacting it. It says what centering changes (the main effects' meaning, and the VIFs once 1.2.0 shows them) and what it leaves unchanged (the fit, and every marginal effect, conditional effect, margin and test of a term).

### 2.9 Where the engine sits

`prep_sample()` stays as it is, apart from the ±Inf rule (Section 5.1). The engine replaces `prep_design()` and `ols_terms()` behind the same return value, `list(y, X, col_keys, terms, g, w, n, ..., reference_levels, notes)`, and adds `record`. The 1.0.0 callers are listed in Section 13.1. With no declared term and no transformation, the engine returns exactly what `prep_design()` returns: the same values, column names and order, checked with `identical()` at X3 (Section 10).

---

## 3. The computations

Notation:
- $X$: the $n \times p$ matrix of identified columns, labeled by key;
- $b$: the coefficients, with variance $V$ (the analysis's SE type);
- $w_i$: the weights (all 1 unweighted), $W = \sum_i w_i$;
- $\eta_i = X_i b$: the linear index (each equation's index in multi-equation models);
- $m(\cdot)$: the prediction (Section 3.1);
- $D_{iv}$: the row vector $(\partial X_{ic} / \partial x_v)_c$ of Section 2.2, and $d_{iv} = D_{iv} b$.

Every standard error is the delta method, $\widehat{\operatorname{Var}}(\hat\theta) = J V J'$ with $J = \partial\hat\theta/\partial b'$, analytic, with no numerical differentiation, as in 1.0.0 (`binreg_delta_table()`, `R/binreg_margins.R:94-104`). Statistics are $z$ in maximum-likelihood analyses and $t$ with the analysis's degrees of freedom in linear ones (CONVENTIONS 3).

### 3.1 The predictions (1.0.0's, unchanged)

| Analysis | $m$ | Code |
|---|---|---|
| Linear, panel | $\eta$ | new: 1.0.0 has no margins here (Section 15, OD-7) |
| Binary, fractional | $F(\eta)$, logit or probit | `R/binreg_margins.R` |
| Poisson, NB2 | $e^{\eta + \text{off}}$ | `R/countreg_margins.R` |
| ZIP, ZINB | $(1 - \pi(\zeta))\,e^{\eta + \text{off}}$, $\zeta = Z g$ | `R/countreg_zi.R:409-492` |
| Tobit, interval | $\mu = \eta$; $\Pr(a < y < b)$; $E(y \mid a < y < b)$; $E(y)$ | `R/limreg_margins.R:29-128` |
| Truncated | $\mu$; $\Pr(a < y^* < b)$; $E(y \mid a < y < b)$ | the same |
| Ordered (PO and generalized) | $P_j = F(\kappa_j - \eta) - F(\kappa_{j-1} - \eta)$ | `R/ordreg_margins.R` |
| Multinomial logit, probit | $P_j(\eta_1, \ldots, \eta_{J-1})$ | `R/mnreg_margins.R` |

### 3.2 Average marginal effect of a covariate (Plan S4)

One row per base variable, never one per column (as `margins, dydx(*)`):
$$\text{AME}_v = \frac{1}{W}\sum_i w_i\, m'(\eta_i)\, d_{iv}, \qquad d_{iv} = \sum_c b_c \frac{\partial X_{ic}}{\partial x_v}.$$
With $x_1$, $x_1 z$ and $x_1^2$ in the model, $d_{i,x_1} = b_1 + b_{1z} z_i + 2 b_{11} x_{1i}$. A factor-level × covariate term adds the coefficient of the row's own level. With a transformed covariate the chain rule's $t_v'(x)$ makes the effect **per unit of $x$**.

Jacobian:
$$J_v = \frac{1}{W}\sum_i w_i \left[ m''(\eta_i)\, d_{iv}\, X_i + m'(\eta_i)\, D_{iv} \right].$$

This is 1.0.0's formula with $b_j$ replaced by $d_{iv}$ and the unit vector $e_j$ replaced by $D_{iv}$. In a main-effects model, $D_{iv} = e_j$ and $d_{iv} = b_j$ for every row, so the formula reduces to 1.0.0's (`R/binreg_margins.R:49-56`). The same substitution carries each analysis's own $m'$ and $m''$:
- the Tobit family's $m_\mu$, $m_{\mu\mu}$ and $m_{\mu s}$ (`R/limreg_margins.R:75-82`; the $\ln\sigma$ column of $J$ is $\frac{1}{W}\sum_i w_i m_{\mu s,i} d_{iv}$);
- the ordered model's category densities (`R/ordreg_margins.R`);
- the multinomial logit's and probit's $p_{jr}$ (`R/mnreg_margins.R`), with $\beta_{rm}$ replaced by $\sum_c \beta_{rc} D_{ivc}$ per equation;
- ZIP and ZINB's two-equation slope (`R/countreg_zi.R:417`). Terms enter the count equation only (decision 5). A variable that is also in the inflation equation adds its inflation-equation derivative, as in 1.0.0.

### 3.3 The effect of a factor: the discrete change (Plan S4)

For factor $f$ and level $l$: $X^{(l)}$ is $X$ with **every column containing $f$** recomputed with $f = l$ in every row. That includes factor × covariate and factor × factor products, each with the row's own value of the other variable. $X^{(0)}$ sets the reference level. Then
$$\text{AME}_{f,l} = \frac{1}{W}\sum_i w_i \left[m(X^{(l)}_i b) - m(X^{(0)}_i b)\right], \qquad J = \frac{1}{W}\sum_i w_i\left[m'(\eta^{(l)}_i) X^{(l)}_i - m'(\eta^{(0)}_i) X^{(0)}_i\right].$$
A derivative is never used for a factor. In 1.0.0 only the factor's own level columns change (`binreg_set_level()`, `R/binreg_margins.R:32-36`), which is the same thing in a main-effects model. A discrete change whose counterfactual rows fall in an empty cell is blank, with `effect_not_identified` (Section 2.7, X1-I).

### 3.4 Marginal effects at the means (Plan S4)

**1.0.0** takes the weighted mean of every column of $X$ (`mem_at <- colSums(X1 * w) / sum(w)`; for example `R/binreg_fit.R:159`, `R/countreg_fit.R:277`, `R/countreg_zi.R:441`). For a product that is the mean of the product, which is not Stata's `atmeans` convention. **1.1.0** sets each base variable to its mean and recomputes every column from those means:
- a covariate: $\bar x_v = \sum_i w_i x_{iv} / W$, on the original scale;
- a transformed covariate: $t_v(\bar x_v)$, the log (or IHS) of the mean, not the mean of the logs (Plan S4; the convention of R's `marginaleffects`; Stata reproduces it with a hand-set `at()`, `at((mean) _all lnx = ln(x̄))`, while `atmeans` on a generated variable gives the mean of the logs; confirmed in X1, Section 9.5, item 2);
- a factor indicator: its weighted proportion $\bar p_{vl} = \sum_i w_i 1(f_{iv} = l) / W$;
- a column: the product of its components' values. A product of covariates is the product of the means; factor-level × covariate is $\bar p_{vl}\, t(\bar x)$; factor × factor is $\bar p_{1l}\,\bar p_{2m}$ (each confirmed in X1 against `margins, dydx(*) atmeans`, unweighted and weighted, Section 9.5, item 2).

The covariate and factor effects of Sections 3.2 and 3.3 are then evaluated at the one row $\bar X$, with weight 1. For a factor's discrete change at the means, the factor's own indicators are set to 0 or 1 and every other component keeps its mean. Count models keep 1.0.0's exposure rule: each row's $e^{\text{off}}$ averaged, $\bar e = \sum_i w_i e^{\text{off}_i} / W$ (CD10, `R/countreg_margins.R:46-50`).

A discrete change at the means that sets a factor into an empty cell is blank likewise (Section 2.7).

In a main-effects model, $\bar X$ equals 1.0.0's `mem_at` term by term. The arithmetic follows a different path (a base variable's mean, then the column), so the plan's second invariance layer allows the R3 numerics class here (Section 10.3).

### 3.5 Predictive margins (Plan S4)

As in 1.0.0, rows are factor levels (Section 15, OD-8): for each level $l$ of each factor, every column containing the factor is set to $l$, then the predictions are averaged:
$$\text{PM}_{f,l} = \frac{1}{W}\sum_i w_i\, m(X^{(l)}_i b), \qquad J = \frac{1}{W}\sum_i w_i\, m'(\eta^{(l)}_i)\, X^{(l)}_i.$$
A predictive margin at a level whose counterfactual rows fall in an empty cell is blank, with `effect_not_identified` (Section 2.7).

### 3.6 Conditional marginal effects (Plan S4, decision 8)

A focal variable $v$ (covariate or factor) and a moderator $u$ (covariate or factor), $u \ne v$. At each moderator value $u_0$, $X^{[u = u_0]}$ is $X$ with every column containing $u$ recomputed at $u_0$ in every row. The conditional effect $\text{CME}_v(u_0)$ is Section 3.2's AME (covariate $v$) or Section 3.3's discrete change (factor $v$), computed on $X^{[u = u_0]}$, averaging over the sample with every other variable at its observed value (Stata's `margins, dydx(v) at(u = (...))`, which averages without `atmeans`).

In a linear model with $x_1$ and $x_1 z$ only, $\text{CME}_{x_1}(z_0) = b_1 + b_{1z} z_0$ exactly (Plan S5).

**Moderator values:**
- **a covariate with more than two distinct values** (in the rows used): $\bar u - s_u$, $\bar u$, $\bar u + s_u$, with $\bar u$ the weighted mean and $s_u = \sqrt{\frac{n}{n-1}\sum_i w_i (u_i - \bar u)^2 / W}$. That is the ordinary SD when unweighted, and the analytic-weight SD that Stata's `summarize [aw=]` reports when weighted (confirmed in X1 for `summarize [aw = w]`, Section 9.5, item 5). The values are on the original scale of $u$ and are transformed in each column, so a log-transformed moderator is evaluated at $\ln(\bar u \pm s_u)$. A default value at or below 0 for a log moderator is left out, with the INFO `moderator_value_dropped` (Section 7.3);
- **a covariate with exactly two distinct values:** those two values, in increasing order;
- **a factor:** every level present in the rows used, in level order;
- **user-entered values** (a covariate moderator only): any list of numbers. A value outside the observed range of $u$ is computed, with the INFO `moderator_extrapolates` naming the values (decision 8). The default values never draw it.

A focal factor gives one row per non-reference level and moderator value: the discrete change. A conditional effect whose counterfactual rows fall in an empty cell is blank, with `effect_not_identified` (Section 2.7).

### 3.7 The difference between conditional effects (Plan S4, decision 9)

For two moderator values $a$ and $b$, $\Delta = \text{CME}_v(a) - \text{CME}_v(b)$, with $J_\Delta = J_a - J_b$ and $\widehat{\operatorname{Var}} = J_\Delta V J_\Delta'$. Rows compare each moderator value with the first one, as Stata's `r.` contrasts do (Section 15, OD-9): with the defaults, $(\bar u) - (\bar u - s)$ and $(\bar u + s) - (\bar u - s)$; with a factor moderator, each level against the reference. The footnote says that in a nonlinear model this difference, not the product's coefficient, is the test of the interaction on the scale of the prediction (Mize 2019). References: `margins r.f, dydx(x1)`, and a contrast of two `at()` values (Plan S7). A difference with a blank conditional effect in it is blank (Section 2.7).

### 3.8 The turning point of a squared term (Plan S4, decision 10)

For a covariate $x$ with coefficients $b_1$ on $t(x)$ and $b_2$ on $t(x)^2$:
$$\tau = -\frac{b_1}{2 b_2}, \qquad J_\tau = \left(-\frac{1}{2b_2},\ \frac{b_1}{2 b_2^2}\right) \text{ in } (b_1, b_2).$$
- $b_2 < 0$ is a maximum, $b_2 > 0$ a minimum, and the table says which.
- The turning point is always reported on the scale of the term, $\tau$ with its SE (settled after X1, X1-K). For a squared log term it is also reported in units of $x$: $e^\tau$, with SE $e^\tau\,\text{SE}(\tau)$. For a squared IHS term it is $\sinh\tau$, with SE $\cosh(\tau)\,\text{SE}(\tau)$ (Plan S4 names the log; the IHS follows by the same chain rule). **The value in units of $x$ is reported only when it is finite** (X1-K): when $e^\tau$ or $\sinh\tau$ (or its SE) overflows, those cells are blank, with the footnote `turning_point_units_blank`. Pipeline 85 meets it: binary probit, `pw_robust`, has $\tau = 905$ for wealth's IHS square, and neither reference posts the cells in units of $x$ there (Stata's are missing, R's not finite).
- **A turning point outside the data** (X1-K): every turning point is compared with the observed range of its term's variable over the rows used, on the term's scale ($\min t(x)$ to $\max t(x)$; for a monotone $t$ the same as comparing with $x$'s range in units of $x$). One outside it draws the footnote `turning_point_outside`. X4's tests compute the range from the data; the references carry no flag for it.
- Interval: $\tau \pm c\,\text{SE}(\tau)$, with $c$ the analysis's critical value. A footnote on every Turning Points table says the interval is unreliable when $b_2$ is near zero (OD-10 (b), settled at Stop 1).
- **Where it is reported:** analyses with an index monotone in the prediction (linear, binary, fractional, count and zero-inflated count equation, the Tobit family on every scale, panel). In ordered and multinomial models the table is not shown, and the INFO `turning_point_not_monotone` says why (decision 10).
- **Only when $x$ enters as $t(x)$ and $t(x)^2$ and in no other term** (OD-10 (a), settled at Stop 1). When $x$ also enters another term ($x \cdot z$, or a factor × $x$ product), the turning point depends on that variable. It is not shown, and the INFO `turning_point_depends` says why (Section 7.3).
- **Reference:** `nlcom (-_b[x]/(2*_b[c.x#c.x]))` (Plan S7).

### 3.9 Tests of model terms (Plan S4, decision 3)

Two tables, each with its own checkbox:
1. **each term**: all of its columns zero (for a factor main effect, all its level columns; for factor × covariate, all its level × covariate columns);
2. **each variable with all its terms**: its main effect and every column whose record contains it. "Does $x$ matter at all?"

The statistic follows the analysis's existing tests (CONVENTIONS 3):

| Analysis | Model-based SEs, no weights | Robust, clustered, or weighted |
|---|---|---|
| Linear | Wald $F = W/q$ on $(q, \text{df}_r)$ with the classical variance: the nested-model $F$ | Wald $F$ with the selected variance, df $(q, G - 1)$ when clustered |
| Panel (pooled, FE, FD, BE) | Wald $F$ on $(q, \text{df}_t)$, the model test's form (`panelreg_ftest()`) | the same, with the cluster variance |
| Panel RE | Wald $\chi^2(q)$ (`panelreg_wald()`) | the same |
| Binary, ordered, multinomial, count, ZI, Tobit family | **LR** $2(\ell - \ell_r)$ on $q$ df, from a restricted refit without the tested columns (the auxiliary-fit rule, below) | Wald $\chi^2(q)$ |
| Fractional | Wald $\chi^2(q)$ (QML: its model test is Wald, `fracreg.r.yaml` "Wald χ²") | Wald $\chi^2(q)$ |

**ZIP and ZINB** (settled after X1, X1-I): a variable's test takes its columns in both equations, the count equation's and the inflation equation's, wherever the variable appears (pipeline 81's `tvar_both`), and a footnote names the two equations (proposed wording, for the owner at Stop 2: "Tests of a variable include its columns in the count and inflation equations."). The term tests stay within the count equation, where the terms are.

$W = (R\hat b)'(R V R')^{-1}(R\hat b)$, with $R$ selecting the tested columns (in multi-equation models, the columns in every equation, as the multinomial predictor tests do: `mnreg_predictor_tests()`, `R/mnreg_tests.R:76-113`). A tested variance without full rank leaves the cell blank, with 1.0.0's rank footnote (`wald_rank`). An omitted column is not tested, and $q$ counts the identified columns.

**The auxiliary-fit rule** (CLAUDE.md, standing rule 9): a restricted fit that fails (not converged, or rejected by the existence rules) blanks only its own row, with the footnote `term_test_unavailable`, and never the analysis.

**Ratio tables** (odds ratios, relative risk ratios, incidence-rate ratios) keep showing $e^b$ for product and square columns, with the footnote `ratio_product` (Plan S4).

### 3.10 A log outcome (linear and panel linear only; Plan S6, item 1)

The model is $\ln y = X b + \varepsilon$. A zero or negative $y$ in the rows used stops the analysis (`log_domain_outcome`), with a message recommending the IHS or Poisson Regression.
- **The Percentage Effects table** (new):
  - a covariate in levels: $100\,\text{AME}_v$ on the log scale (equal to $100\,b_v$ without terms), labeled the approximate percentage change in $y$ per unit of $x$;
  - a factor level: the exact percentage change, $100(e^{b} - 1)$ without terms, SE $100\,e^{b}\,\text{SE}(b)$. With interactions (OD-11, settled at Stop 1), the average over rows of $100(e^{\Delta_i} - 1)$, with $\Delta_i$ the row's discrete change in $\ln y$ (Section 3.3), which equals $100(e^b - 1)$ without interactions, with a delta-method SE;
  - a log covariate entering only as $\ln x$: the elasticity, $b$ itself. The row is labeled an elasticity and the footnote says so ("in a log-log specification the elasticity is the coefficient");
  - an IHS covariate (allowed, settled after X1, X1-I): $100\,\text{AME}_v$ per unit of $x$, the chain rule's $1/\sqrt{x^2 + 1}$ inside the average (Section 3.2), labeled the approximate percentage change in $y$ per unit of $x$ as a covariate in levels is. Pipeline 85 references it (`pct`, row `wealth`).
- **Predictions** (saved values, margins) are on the log scale only, labeled so. No predictions in levels and no Duan smearing (decision 6).
- **The INFO `log_outcome_mean`:** "Effects on the mean of {dep} in its own units are not estimated from a model of ln({dep}). Poisson Regression with robust standard errors estimates them directly."

### 3.11 An IHS outcome (linear and panel linear only; Plan S6, item 1)

The model is $\operatorname{asinh}(y) = X b + \varepsilon$; any $y$ is accepted.
- **The Elasticities table** (new), Bellemare and Wichman (2020), evaluated at the means ($\bar y$ the weighted mean of $y$, $\bar x$ of $x$), with $\delta_v$ the marginal effect on $\operatorname{asinh}(y)$ at the means (Section 3.4):
  - a covariate in levels: $\xi = \delta_v\, \bar x_v\, \sqrt{\bar y^2 + 1} / \bar y$;
  - an IHS covariate: $\xi = \delta_v\, \frac{\bar x_v}{\sqrt{\bar x_v^2 + 1}}\, \frac{\sqrt{\bar y^2 + 1}}{\bar y}$, with $\delta_v$ per unit of $\operatorname{asinh}(x)$;
  - a log covariate: $\xi = \delta_v \sqrt{\bar y^2 + 1} / \bar y$, with $\delta_v$ per unit of $\ln x$;
  - a factor level: the percentage change $100\left[\sinh(\operatorname{asinh}(\bar y) + \Delta)/\bar y - 1\right]$, with $\Delta$ the level's discrete change in $\operatorname{asinh}(y)$ at the means. This is the paper's equation (10) with the reference level's prediction $\hat y(d = 0)$ set to $\bar y$ (the base point; settled after X1, Section 15, X1-B), and the Elasticities table's footnote names it;
  - SEs by the delta method in $b$, with $\bar y$ and $\bar x$ treated as fixed.
  
  **Confirmed in X1** (Section 9.5, item 5): the covariate in levels is the paper's equation (7), the IHS covariate its equation (16), each also its Appendix B `nlcom` line; the log covariate is not in the paper and follows by the same chain rule; the factor level is equation (10) with the base point $\bar y$. Every formula and its delta-method variance match Stata's `nlcom` within $2.0 \times 10^{-10}$. The paper read is the February 2019 working version on the first author's site; the published 2020 version could not be opened.
- **The units check** (Plan S6, item 1): the model is refitted with the outcome in hundreds, $\operatorname{asinh}(y/100)$, on the same rows and with the same options. The elasticities are recomputed, and the Units Check table reports, for each row, the elasticity with $y$ as given, with $y/100$, and the change $100\,(\xi_{100} - \xi_1)/|\xi_1|$ in percent. The change is **material** (OD-12, settled at Stop 1) when any elasticity changes by more than 10% of its value, or changes sign; when $|\xi_1| < 10^{-8}$, the absolute change is used instead. A material change draws the WARNING `ihs_units`. The refit is auxiliary: if it fails, only the table is blank, with a footnote (standing rule 9).
- **The INFO `ihs_outcome_poisson`:** "The inverse hyperbolic sine's results depend on the units of {dep}. For an outcome with zeros, Poisson Regression with robust standard errors gives effects that do not."

---

## 4. Analysis-specific rules (Plan S5)

Weights, clusters and every SE type work with terms unchanged: their code never sees how a column was made (`R/ols_fit.R:62-67`, `ols_vcov()`; the other fits likewise).

| Analysis | Rule in 1.1.0 | Code it touches |
|---|---|---|
| **Linear** | New AME, MEM and predictive-margins tables (OD-7, settled at Stop 1); conditional effects exact; log or IHS outcome (Sections 3.10, 3.11); turning points; term tests as Wald $F$ | `R/ols_fit.R`, `R/ols.b.R` |
| **Binary, fractional** | Sections 3.2 to 3.9 through `binreg_effects()`, generalized; the difference between conditional effects is the interaction test on the probability scale | `R/binreg_margins.R`, `R/binreg_fit.R:153-163`, `R/fracreg_fit.R:160-170` |
| **Tobit, truncated, interval** | Marginal effects, margins and differences on every scale the analysis already offers (Tobit and interval: $\mu$, Pr, E(y \| a<y<b), E(y); truncated: $\mu$, Pr, E(y \| a<y<b); `marginStats`, `R/limreg_fit.R:160-172`); a turning point on each scale (each is monotone in the index); the Comparison of Marginal Effects table gains the conditional-effect rows only if the owner wants (not proposed) | `R/limreg_margins.R`, `R/limreg_fit.R:362-368` |
| **Poisson** | Exposure and offset unaffected (they never enter a term; a variable used as exposure cannot be in a term, rejected as `variable_repeated`); non-integer outcomes allowed with the reworded Notice (Section 5.2) | `R/countreg_margins.R`, `R/countreg_fit.R:130-145, 271-280` |
| **Negative binomial** | Non-integer outcomes refused (1.0.0's `dep_not_integer`, unchanged; Section 5.2) | `R/countreg_checks.R:17-30` |
| **ZIP, ZINB** | Terms in the count equation only (decision 5); the inflation boxes take main effects as in 1.0.0; refused with a non-count outcome (1.0.0's rule, unchanged); a variable's test takes its columns in both equations (Section 3.9, X1-I) | `R/countreg_zi.R:409-492, 620-700` |
| **Ordered, proportional odds** | The Brant test per column, product columns included, and overall: 1.0.0's `ordreg_brant()` (`R/ordreg_tests.R:61-111`) works on the columns of $X$ and needs no change; SPost's `brant` accepts factor variables and products and tests each column (X1, Section 9.5, item 3); pipeline 77's Stata reference is Brant's formula computed in the do-file from binary logits at tolerance(1e-14), with `brant, detail` a cross-check, because `brant` fits its logits at `logit`'s default tolerance (X1-C, Section 15). Turning point: Notice | `R/ordreg_fit.R:205-229` |
| **Ordered, generalized** | Terms enter with one coefficient; only main effects may vary (decision 4). A term's variable may vary while its product does not. A term in the Vary box is rejected (`vary_term`, Section 7.2). gologit2 3.2.8 accepts products in its main list, `pl()` and `npl()`, and its `autofit` tests and constrains a product independently of its components (X1, Section 9.5, item 4; recorded for 1.3.0) | `R/ordreg_fit.R:98-102, 149-154, 400-413` |
| **Multinomial logit, probit** | Product columns enter every equation; the Tests of Each Predictor Across Outcomes and the combining tests include them (Section 15, OD-1); turning point: Notice | `R/mnreg_fit.R:215-259`, `R/mnreg_tests.R` |
| **Panel, fixed effects** | Products built from the raw data, then demeaned with every other column (Section 4.1). A product of two time-invariant variables is time-invariant and is omitted by 1.0.0's `time_invariant_omitted` (`R/panelreg_fit.R:234-240`). When a moderator is time-invariant, its main effect is absorbed: its AME, and any conditional effect with it as the focal variable, are blank, with the WARNING `effect_not_identified` (Plan S5). That is a departure from Stata, whose `margins, dydx(*)` reports the AME of an absorbed time-invariant variable with its main effect taken as 0 (X1, Section 9.5); the X9 README records it (CONVENTIONS 2.3). The conditional effects of another variable at values of a time-invariant moderator are identified and shown; Stata's `margins` reports them as "not estimable" unless `noestimcheck` is given, which pipeline 84 uses and the X9 README's Stata table says (X1). **Every margin is shown** (OD-7 as settled after X1, Section 15): AMEs, the MEM, Predictive Margins, conditional effects, their differences and turning points. The MEM is a derivative and needs no unit effects; it equals the AME when no covariate is transformed (a log or IHS covariate's derivative is not linear in it). Predictive Margins are levels for the average unit: the linear prediction with fixed effects' intercept, Stata's `_cons` $= \bar y - \bar x' b$, the average of the unit intercepts over the rows (X1: the estimated unit effects average to 0 over the rows), with the footnote `pmAverageUnit` (Section 6.3). Log or IHS outcome: percentage effects and elasticities only | `R/panelreg_fit.R:232-262` |
| **Panel, first differences** | The difference of the product, never the product of the differences (`DX <- Xc[pair, ] - Xc[prev, ]`, `R/panelreg_fit.R:271`, applied to the product columns of $X$); the same blanking rule. AMEs, the MEM, conditional effects, their differences and turning points are shown. **They average over the levels of every row that enters a difference** (a differenced row and the row before it; settled after X1, X1-I): pipeline 84's `ame_all` and `mem_all` are the references, and pipeline 85 uses those rows. **No Predictive Margins** (OD-7 as settled after X1): the intercept of the differenced model is a trend, the average change per time step (PANEL_SPEC PD15), so there is no level to predict. With the checkbox on, the INFO `panel_no_levels` says so (Section 7.3) | `R/panelreg_fit.R:263-311` |
| **Panel, pooled, between and random effects** | Unit means and quasi-demeaning applied to product and transformed columns as to any other (`panelreg_unit_means()`, `panelreg_re()`); the full set of margins (AME, MEM, Predictive Margins, conditional effects, differences, turning points; OD-7) | `R/panelreg_fit.R:312-357` |
| **Panel, Mundlak terms and tests** | Unit means of every time-varying column, products included, never products of means (`R/panelreg_fit.R:325-334` takes the means of the columns of `Xr`, which already holds the products); the Hausman and Mundlak tests count them. Each panel pipeline asserts that the Mundlak coefficients on time-varying terms equal the fixed-effects coefficients (Section 9). The Mundlak model's margins hold the unit means at their observed values, as Stata does (settled after X1, X1-I): the means are not moved when a covariate is, and at the means they take their own means | `R/panelreg_fit.R:321-357, 381-417` |

*Note (2026-11-27, Y1 of 1.3.0; EXTENSIONS_SPEC.md Section 12, slips 2 and 3).* The `file:line` citations in this table are to `5c2373b`, as the Sources paragraph says for the whole specification, and they are right at that commit. Against the code of 1.2.1 (`e3ce1c9`), the ZIP and ZINB row's are at `R/countreg_zi.R:400-427` (`countreg_zi_te_model()`, which replaced `countreg_zi_margins()`) and 561-642 (`countreg_zi_fit()`'s designs and checks, the inflation design at line 600); the generalized ordered row's are at `R/ordreg_fit.R:81-87` (`vary_term`), 109-113 (the Vary handling), 165-171 (`vary_keys` and the call to the generalized fit) and 333-340 (the generalized design). In the same row, "X1, Section 9.5, item 4" should read item 3: gologit2 is Section 9.3's item 3, and Section 9.5's row "3. gologit2 3.2.8".

### 4.1 Why the panel needs no new transformation code

`panelreg_fit()` builds the pooled design $X$ from the raw rows with `prep_design()` (`R/panelreg_fit.R:187`). It then applies each estimator's step to the columns of $X$:
- within demeaning (`panelreg_demean()`, line 242);
- first differences (line 271);
- unit means for between (line 215);
- Mundlak means (line 329);
- quasi-demeaning inside `panelreg_re()`.

When the engine builds the product columns into $X$, every estimator transforms the product, never multiplies transformed columns. That is the order the plan requires (Plan S5, Plan S11, "Panel transformations"). The panel pipelines check it (Section 9) **[verified: source]**.

---

## 5. Items folded in (Plan S6)

### 5.1 Infinite values (Plan S6, item 4)

**1.0.0** rejects an infinite value in two places **[verified: test, Section 13.5]**:
- jmvcore 2.7.35, before the module runs, for every `Variables` option. `OptionVariables` defaults to `rejectInf: TRUE`, and its `.check()` rejects with "Argument 'covs' specifies column 'x1' which contains (and must not) infinite values". That is English, not translated, and names the option **[verified: source]** (jmvcore's `OptionVariables$private_methods$.check`).
- the module, for the outcome, the weights, the panel's time, the count exposure and offset, and the fractional, ordered and count outcomes: `non_finite`, "The variable '{}' contains infinite values." (`R/ols_design.R:115-118, 127`; `R/countreg_checks.R:21`; `R/fracreg_outcome.R:26`; `R/ordreg_outcome.R:26`; `R/panelreg_fit.R:122`).

**1.1.0:** a value of ±Inf in any variable the analysis uses is treated as missing before listwise deletion and never reaches an estimator. For each variable that has them, the INFO `infinite_as_missing` names the variable and the number of rows (Section 7.3). The existing `rows_dropped` Notice still counts every row dropped.

**Implementation:**
- every `Variable` and `Variables` option in the eleven `.a.yaml` files sets `rejectInf: false`. The installed compiler's option schema accepts the key for both types (`jamovi-compiler/schemas/optionschemas.yaml:67, 129`) **[verified: source]**;
- `prep_sample()` and the outcome checks set ±Inf to NA and record the counts;
- `non_finite` remains for the values the guard cannot reach (none expected). Its message text and every copy of it are searched and updated in the same change (standing rule 3).

**Interval bounds** have their own rule, because a missing bound means an open interval in Interval Regression (OD-4 (b), settled at Stop 1):
- −∞ in a lower bound and +∞ in an upper bound are taken as open, the same as missing, with the INFO `infinite_as_missing`;
- +∞ in a lower bound or −∞ in an upper bound is rejected (`interval_bound_infinite`, Section 7.2), since taking it as open would reverse its meaning.

**jamovi's `LN(0)`** gives $-\infty$ in a computed column (Plan S6, item 4). **[inferred]**: X0 did not launch jamovi. X8's UI item checks it.

**The CONVENTIONS 4 bullet** (approved at Stop 1, OD-4 (a); written in X4, with its CONVENTIONS 9 entry): "An infinite value (±Inf), in any variable the analysis uses, is treated as missing: the row is dropped by listwise deletion, and an INFO Notice names each variable that held such values and the number of rows. jamovi's LN() of zero gives minus infinity."

### 5.2 Poisson with non-integer outcomes; negative binomial and zero inflation (decisions 7, 7a, 11)

**1.0.0 already does most of this** **[verified: source and test]**. `countreg_outcome()` (`R/countreg_checks.R:17-30`):
- Poisson allows a non-negative non-integer outcome with the INFO `dep_not_integer`: "{k} values of '{dep}' are not whole numbers. The estimates are still valid if the model for the mean is right; the model-based standard errors and the goodness-of-fit tests assume counts.";
- NB2 rejects it: "Negative binomial regression needs a count, but {k} values of '{dep}' are not whole numbers (for example {v}). Poisson Regression can fit an outcome that is not a count.";
- ZIP and ZINB reject it (`R/countreg_zi.R:638` calls the check with `"nb2"`), ZIP with "The zero-inflated model needs a count, but … Uncheck Zero-inflated model to fit Poisson regression, which allows them.";

  *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W24.
- the Observed and Predicted Frequencies table is not computed for a non-integer outcome (`R/countreg_fit.R:285`; `fit_ni$freq` NULL in the headless check). AIC, BIC, LR tests and the goodness-of-fit tests are shown.

**1.1.0** keeps every output, as the plan asks ("outputs are kept for parity"). It changes only the Poisson Notice's wording to the plan's content (Plan S6, item 2): "{k} values of '{dep}' are not whole numbers, so the model is fitted by Poisson pseudo-maximum likelihood. The coefficients are valid if the model for the mean is right, but the model-based standard errors, the likelihood-ratio tests, AIC, BIC and the goodness-of-fit tests assume counts. Use robust standard errors." That changes a message, so every copy is updated in the same change (standing rule 3): `R/countreg_layer.R:704-708`, `COUNT_SPEC.md:431`, the headless tests and the UI items that quote it (OD-3, approved at Stop 1). NB2, ZIP and ZINB: unchanged.

### 5.3 A Vuong test (Plan S6, item 5)

**No Vuong test exists in the zero-inflated output** **[verified: source]**. COUNT_SPEC decision ZD4 (`COUNT_SPEC.md:1139`) chose to show none, citing Wilson (2015) and Stata 19's refusal of `zip, vuong` (r(498)). The README's "Zero-inflated models" section says so ("No Vuong test.", `README.md:148`). The Zero Inflation table (`R/countreg_layer.R:625-649`) shows the LR statistic $2(\ell - \ell_{\text{without}})$ only under model-based SEs without weights. Its $p$-value is the $\bar\chi^2_{01}$ when the inflation equation holds the intercept alone; with inflation predictors no $p$-value is given, and a footnote says why. **No change is needed.** The plan's condition for a Stop 1 item ("If it does…") is not met.

### 5.4 README notes (Plan S6, item 6)

Written in X6 (the R-equivalent blocks) and X9 (the rest):
- hand-made products, squares and logged columns give correct coefficients but wrong marginal effects; use the terms instead;
- what a log or IHS term reports and why, with the outcome options and their limits;
- the IHS's dependence on units (Aihounton and Henningsen 2021; Chen and Roth 2024; Mullahy and Norton 2024), and Poisson as the recommended route for outcomes with zeros;
- centering (Section 2.8);
- **syntax mode's formulas** (OD-16 (d), X1-D): terms are written with `:` (`~ x1 + x2 + x1:x2`) and squares as `I(x^2)`, because jmvcore's `decomposeFormula()` loses every interaction written with `*` (`x1*x2`, `x1*x2*x3`, `x1*f1`), garbles `(x1 + x2 + x3)^2`, and reads `x1 + x1:x1` as a square (Section 16).

---

## 6. Options, panel and results

### 6.1 New options (every analysis unless noted)

Names are draft. Every new option's default reproduces 1.0.0 (Plan S9), so a 1.0.0 file reopens with 1.0.0's results.

| Option | Type | Default | Notes |
|---|---|---|---|
| `modelTerms` | Terms | the main effects of `covs` and `factors` | The Model Builder (Section 6.2) |
| `squares` | Variables | none | **Not used** (X6's probe, Section 10.8: the Model Builder's power box, `higherOrders: true`, passed the four checks in both series); squares come from `modelTerms` |
| `transforms` | Array of Group (`var`: Variable; `fn`: List `none`, `log`, `ihs`), the shape of jmv's ANOVA `contrasts` (OD-16 (c)) | every covariate `none` | Rows kept in step with Covariates by the JavaScript helper (OD-16 (a)); the `.b.R` treats NULL as `none` and rejects any other value with `bad_argument` |
| `depTransform` | List: `none`, `log`, `ihs` | `none` | Linear and Panel Regression only |
| `ame`, `mem`, `predMargins` | Bool | false | **New** in Linear and Panel Regression only (OD-7, settled at Stop 1, revised after X1); the others keep theirs. In Panel Regression under first differences, `predMargins` gives no table, only the INFO `panel_no_levels`; every other estimator, fixed effects included, gives all three |
| `cme` | Bool | false | Conditional marginal effects |
| `cmeFocal`, `cmeModerator` | Variable | null | Restricted to the model's covariates and factors |
| `cmeValues` | String | "" | User values for a covariate moderator, separated by commas or spaces; empty means the defaults |
| `cmeDiff` | Bool | false | The differences (Section 3.7) |
| `turningPoints` | Bool | false | Shown when the model has a squared term |
| `termTests` | Bool | false | Section 3.9, table 1 |
| `varTests` | Bool | false | Section 3.9, table 2 |

**Versions.** Every analysis's `version` becomes 1.1.0 (CLAUDE.md, "YAML": the module version in which its options or results last changed). `jamovi/0000.yaml` and `DESCRIPTION` move to 1.1.0 at release step 1.

### 6.2 The panel

Section 13.6 has the evidence on what the controls can do, and OD-16 (settled at Stop 1) the choices:
- **JavaScript:** one shared helper, plus one thin file per analysis that needs it, modeled on jmv's `linreg.js`. It refills the Model Builder's supplier from Covariates and Factors, drops the terms of a removed variable, appends new variables as main effects, and rebuilds the transformation rows. Each file is covered by UI items (CLAUDE.md, "YAML", as amended at Stop 1).
- **Squares:** a probe module at the start of X6 decides, in both series with jamovi closed by the owner. The Model Builder's power box (`higherOrders: true`) is used if it passes the four checks of Section 13.6; otherwise the "Squared terms" box (`squares`). **Result (X6, Section 10.8): the power box.**

The layout:
- **Variables:** the existing boxes, unchanged.
- **Model** (a new collapsible section, open by default): the Model Builder, with the chosen covariates and factors on the left and the model's terms on the right. It starts with the main effects, so the analysis opens and runs exactly as in 1.0.0 (Plan S9). Beneath it come the squares (the fallback box, if needed) and the transformations.
- **Outcome transformation** (Linear and Panel Regression): a dropdown beside the outcome: none, log, IHS.
- **Marginal Effects** (the existing section, or a new one in Linear and Panel Regression): the existing checkboxes, then Conditional marginal effects, with Focal variable, Moderator, Moderator values (a text box) and Differences between them; then Turning points.
- **Tests:** Tests of each term; Tests of each variable with all its terms.
- `enable:` rules switch the conditional-effect controls with `cme`, as CLAUDE.md's YAML rules allow (CheckBox, TextBox, ComboBox). A variable box cannot be disabled: an unused Focal or Moderator is ignored, with an INFO Notice (CLAUDE.md, "YAML").

### 6.3 Results (new tables)

Each table is hidden when it has no rows, and an INFO Notice explains why, given only when its checkbox is on (CONVENTIONS 5). Columns follow the existing marginal-effects tables (`binreg.r.yaml` `ame`): Term, Effect, SE, z (or t), p, Lower, Upper.

| Table | Rows | Extra columns | Footnotes (draft) |
|---|---|---|---|
| **Conditional Marginal Effects** | focal variable (factor: each level) × moderator value | `moderator` (text: "z = 1.25" or "f2: Low") | "The effect of {focal} at each value of {moderator}, averaged over the sample with {moderator} set to that value. {Default values: the mean of {moderator} and one standard deviation either side. / Its two values. / Each level.} Delta-method standard errors." + the SE-type note |
| **Differences Between Conditional Effects** | each moderator value against the first | `contrast` ("(z = 2.10) − (z = 0.40)") | "Each row is the difference between two conditional effects, with a delta-method standard error. In a nonlinear model this difference, not the coefficient of the product, tests whether {moderator} changes the effect of {focal} on {the predicted probability / the predicted count / …}." |
| **Turning Points** | each squared covariate | `kind` ("Maximum" / "Minimum"), `tpX` (in units of x, log and IHS only) | "−b₁ / (2 b₂), with a delta-method standard error. The interval is unreliable when the coefficient of the squared term is close to zero." |
| **Tests of Model Terms** | each term | `stat`, `df` (and `df2` linear), `p` | the test type ("Likelihood-ratio tests." / "Wald tests with {SE type}.") |
| **Tests of Each Variable** | each variable with a term | the same | "Each row tests {x}'s main effect and every term containing it, jointly." |
| **Percentage Effects** (log outcome) | covariates and factor levels | `kind` ("Approximate % per unit", "Exact %", "Elasticity") | "For a covariate, 100 × the coefficient: the approximate percentage change in {dep} per unit. For a factor level, the exact percentage change, 100 × (e^b − 1). For ln(x), the coefficient is the elasticity of {dep} with respect to x." |
| **Elasticities** (IHS outcome) | covariates and factor levels | | "Elasticities of {dep} for the inverse hyperbolic sine model (Bellemare and Wichman), at the means of {dep} and x. For a factor level, the percentage change from the mean of {dep}, taken as the value at the reference level." |
| **Units Check** (IHS outcome) | as Elasticities | `e1`, `e100`, `change` (%) | "The model refitted with {dep} divided by 100. Inverse hyperbolic sine results depend on the units of the outcome; a large change means the elasticities say more about the units than about the data." |
| **AME, MEM, Predictive Margins** (Linear, Panel; OD-7 as settled after X1) | as in the other analyses; in Panel Regression under first differences, the AME and MEM only (Predictive Margins give `panel_no_levels`) | | the other analyses' footnotes, with "the expected value of {dep}" for the probability; under fixed effects, Predictive Margins add `pmAverageUnit`: "Levels for the average unit: the intercept is the average of the unit intercepts over the rows." |

**Footnotes added to existing tables, only when the model has terms or transformations,** so a main-effects model shows 1.0.0's footnotes unchanged:
- AME tables: "A covariate's effect includes every term containing it{, per unit of x for a log or IHS covariate}." (`termsAme`)
- MEM tables: "Products are evaluated at the product of the means, and a log or IHS covariate at the log or IHS of its mean." (`termsMem`), added beside 1.0.0's `at` footnote ("Evaluated at the means of the covariates and at the proportions of each factor level in the sample.", `R/binreg.b.R:101-103`).
- Ratio tables (`ratio_product`): "For a product or squared term the ratio is a ratio of ratios, how one variable's ratio changes with the other; it is not an effect on its own."

---

## 7. Messages

The wording follows CONVENTIONS 5: plain American English, saying what happened and what to do, never naming other software. The estimator returns codes and data; the layer writes the text (hard rule 6). The final wording is fixed in X6's headless tests. Any later change updates every copy (standing rule 3). **Settled at Stop 2** (the owner, 2026-11-17; Section 15, "Stop 2"): every wording below, and those of Sections 6.3 and 10.8, as the layer shows them, with the changes the Stop 2 entry lists; the tables give the settled texts.

### 7.1 Codes reused unchanged

`collinear_omitted`, `levels_absent`, `reference_changed`, `factor_single_level`, `time_invariant_omitted`, `variable_repeated`, `exact_fit`, `wald_rank`, `rows_dropped`, NB2's and ZIP's `dep_not_integer`.

### 7.2 Rejections (new)

| Code | Message (settled at Stop 2) |
|---|---|
| `log_domain` | "ln({x}) needs values above 0, but {k} rows used have {x} at or below 0. Use the inverse hyperbolic sine (IHS), which accepts any value, or choose rows with {x} above 0." (one row: "1 row used has …") |
| `log_domain_outcome` | "ln({dep}) needs values above 0, but {k} rows used have {dep} at or below 0. Use the inverse hyperbolic sine (IHS), or model {dep} with Poisson Regression, which accepts zeros." (one row, added at Stop 2, X7-F7: "ln({dep}) needs values above 0, but 1 row used has {dep} at or below 0. Use the inverse hyperbolic sine (IHS), or model {dep} with Poisson Regression, which accepts zeros.") |
| `term_repeated` | "The term {term} is in the model twice. Remove one of them." |
| `cme_value_unreadable` | An entry of Moderator values that is not a finite number, the first such entry named (the owner, X6 decision 2 (a), 2026-11-17): "Under Marginal Effects, the moderator values must be numbers, but '{entry}' is not one. Enter numbers separated by commas or spaces, or leave the box empty for the defaults." |
| `vary_term` (ordered) | "Only main effects can vary across thresholds; {term} cannot. Remove it from Vary across thresholds." |
| `interval_bound_infinite` | Interval Regression (OD-4 (b)): "The lower bound '{v}' contains +∞ in {k} rows, which no value can lie above. Correct those rows, or leave the bound empty for an interval open below." (upper bound: "The upper bound '{v}' contains −∞ in {k} rows, which no value can lie below. Correct those rows, or leave the bound empty for an interval open above.") |

### 7.3 Notices and footnotes (new)

| Code | Kind | Text (settled at Stop 2) |
|---|---|---|
| `infinite_as_missing` | INFO | "{k} rows have an infinite value in '{v}' (for example ln(0) is −∞). They are treated as missing." (one row: "1 row has …") |
| `hierarchy` | WARNING | "{term} is in the model without the main effect of {x}. This is usually a mistake: the term's coefficient then also carries {x}'s own effect. Add {x} unless you mean to leave it out." |
| `cell_empty` | WARNING | "No rows used have {f1} = {l} and {f2} = {m}, so {label} cannot be estimated. Omitted." (factor × covariate: "No rows used have {f} = {l}, so {label} cannot be estimated. Omitted.") |
| `moderator_value_dropped` | INFO | "The default value {v} of {u} (its mean minus one standard deviation) is not above 0, so ln({u}) is not defined there. It is left out." A user-entered value at or below 0 is dropped the same way (the owner, X4 decision 2 (a), 2026-11-17; data `user = TRUE`): "The value {v} of {u} is not above 0, so ln({u}) is not defined there. It is left out." |
| `moderator_extrapolates` | INFO | One value: "The value {v} lies outside the observed range of {u} ({min} to {max}). Effects there extrapolate beyond the data." Several: "The values {v} lie outside the observed range of {u} ({min} to {max}). Effects there extrapolate beyond the data." |
| `turning_point_not_monotone` | INFO | "Turning points are not shown in {Ordered / Multinomial} Regression: the category probabilities do not rise or fall steadily with the linear predictor, so a turning point of the predictor is not a turning point of any probability." |
| `turning_point_none` | INFO | "Turning points need a covariate together with its square in the model." |
| `turning_point_depends` | INFO (OD-10 (a)) | "The turning point of {x} depends on {z}, because {x} also enters {term}; it is not shown." |
| `turning_point_units_blank` | footnote (X1-K) | "The turning point of {x} in units of {x} is too large to compute ({t}({x}) = {tau}); it is shown on the {log / inverse hyperbolic sine} scale only." |
| `turning_point_outside` | footnote (X1-K) | "The turning point of {x} ({tau}) lies outside the observed range of {t}({x}), {min} to {max}. It extrapolates beyond the data." |
| `panel_no_levels` | INFO (OD-7 as settled after X1; panel FD only, given when Predictive Margins is checked) | "Taking first differences removes the levels: the intercept of the differenced model is the average change per time step, a trend, so there is no predicted level and Predictive Margins are not shown. Average marginal effects, marginal effects at the means, conditional effects and turning points do not depend on the level and are shown." |
| `effect_not_identified` | WARNING (panel FE, FD; every analysis at an empty cell, X1-I) | "{z} does not vary within units, so {fixed effects / first differences} cannot estimate its own effect, and its average and conditional effects are not identified. They are left blank; the effect of {x} at each value of {z} is still estimated." At an empty cell (Section 2.7): "No rows used have {f1} = {l} and {f2} = {m}, so the margins that set rows into that combination are not identified. They are left blank." |
| `term_variable_missing` | INFO | "{term} was left out: {x} is not among the covariates or factors." (a stale term after a variable was removed, or from syntax mode; Section 13.6) |
| `cme_unused` | INFO | "Conditional marginal effects need a focal variable and a moderator from the model, different from each other." |
| `log_outcome_mean` | INFO | Section 3.10 |
| `ihs_outcome_poisson` | INFO | Section 3.11 |
| `ihs_mean_not_positive` | INFO (Linear, Panel; the owner, Stop 2, X7-F3) | "The elasticities are not computed: the mean of {dep} is not above 0, and an elasticity at the mean divides by it. The coefficients are shown." Given, in place of the Elasticities and Units Check tables (and so of `ihs_units`), when $\bar y \le 10^{-8}\,\mathrm{SD}(y)$, $\bar y$ the weighted mean of Section 3.11 and SD Section 3.6's weighted SD on the same rows; a negative mean included. The coefficients are shown |
| `ihs_units` | WARNING | "The elasticities change by up to {p}% when {dep} is measured in hundreds (Units Check table). Inverse hyperbolic sine results depend on the outcome's units; consider Poisson Regression with robust standard errors." |
| `term_test_unavailable` | footnote | "The likelihood-ratio test of {term} is not available: the model without it could not be estimated." A variable's test, in Tests of Each Variable (every analysis): "The likelihood-ratio test is not available: the model without {x} could not be estimated." (1.0.0's text in Multinomial Regression's Tests of Each Predictor, "… the model without {x} did not converge.", is unchanged.) |
| `var_tests_both_equations` | footnote (ZIP, ZINB; X1-I; the code from X4) | "Each row tests the variable's coefficients in both the count and the inflation equations, jointly." (the alternative of X4, chosen at Stop 2 over Section 3.9's proposed wording) |
| `units_check_unavailable` | footnote | "The units check is not available: the model with {dep} in hundreds could not be estimated." |
| `ratio_product`, `termsAme`, `termsMem` | footnotes | Section 6.3 |
| the prediction in the Differences footnote | footnote words (X6) | Section 6.3's "{the predicted probability / the predicted count / …}": "the predicted probability" (Binary), "the predicted mean" (Fractional), "the predicted count" (Poisson, Negative Binomial), "each category's probability" (Ordered, Multinomial), "the statistic of each row" (Tobit, Truncated, Interval, whose rows name the statistic in a Scale column; the owner, X6 decision 2 (b)) |
| predictive margins with no statistic ticked | INFO (Tobit, Truncated, Interval; X6) | "Predictive margins are computed for the statistics ticked under Marginal Effects. Tick at least one to see them." |
| `dep_not_integer` (Poisson) | INFO, reworded | Section 5.2 |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W1, W4, W14.

---

## 8. R equivalent blocks (CONVENTIONS 6.4) and the Stata equivalence

Each README "… in R" block gains two examples, run by its existing test (Plan S7: written independently of the module, under the R2 rules):
1. **an interaction:** `x1 * x2` (or `f1 * x2` where the analysis has a factor example), with the AME and one conditional effect by hand from the formula's coefficients, through the chain rule and the delta method of Sections 3.2 and 3.6, using only the block's own code and the packages the block already uses;
2. **a transformation:** `log(x)` or `asinh(x)` in the formula, with the effect per unit of $x$ by the chain rule.

| Analysis | Block (README) | Test | Interaction in the formula |
|---|---|---|---|
| Linear | "Linear regression in R" | `test-ols-r-equivalent.R` | `lm(y ~ x1 * x2 + f1)` |
| Binary | "Binary regression in R" | `test-binreg-r-equivalent.R` | `glm(ybin ~ x1 * f1 + x2, binomial)` |
| Ordered | "Ordered regression in R" | `test-ordreg-r-equivalent.R` | `ordinal::clm(y_ord_f ~ x1 * x2 + f1)` |
| Multinomial (logit) | "Multinomial regression in R" | `test-mnreg-r-equivalent.R` | the block's own fit, with `x1:x2` |
| Fractional | "Fractional regression in base R" | its test 7 | `glm(stock_share ~ x1 * x2 + f1, quasibinomial)` |
| Count | "Count regression in base R" | `test-countreg-r-equivalent.R` | `glm(late_payments ~ x1 * f1 + x2 + offset(log(months_observed)), poisson)` |
| Zero-inflated count | "Zero-inflated count regression in base R" | `test-countreg-zi-r-equivalent.R` | the count equation's design with `x1:x2` |
| Tobit, truncated | "Tobit and truncated regression in R" | `test-limreg-r-equivalent.R` | `x1 * x2` in the block's design |
| Interval | "Interval regression in R" | `test-limreg-interval-r-equivalent.R` | the same |
| Panel | "Panel regression in R" | `test-panelreg-r-equivalent.R` | `plm(savings_pct ~ income_k * educ_yrs, model = "within")` |

The multinomial probit has no block by design (MULTINOMIAL_SPEC, exception 1), and 1.1.0 keeps that.

**The Stata equivalence table** (README, each analysis) gains rows: `c.x1##c.x2`, `i.f##c.x`, `i.f1##i.f2`, `c.x##c.x`; `generate lnx = ln(x)` with the chain rule by `nlcom` or a `margins` expression; `margins, dydx(*)`, `margins, dydx(*) atmeans` (with a hand-set `at()` for a transformed covariate), `margins, dydx(x1) at(z = (…))`, `margins r.f, dydx(x1)`, `nlcom` for the turning point, `testparm` and `lrtest` for the term tests.

---

## 9. Validation (Plan S7)

**The decision rule** is CONVENTIONS 7's, unchanged: $10^{-6}$ relative, with the absolute fallback ($10^{-8}$, or $10^{-10}$ for $p$-values) when the reference is below $10^{-6}$; covariances on the correlation scale. New references are committed immutable and recorded in `SHA256SUMS` in the same commit (hard rule 1). Every pipeline follows the phase template's Stage A, in a scratch folder named by `RAIDERMETRICS_REF_DIR`, then Stage B.

**The packages.** `marginaleffects` 1.0.0 and `plm` 2.6-7 are already pinned in `validation/r_validation_packages.csv` **[verified: source]**, so no package is added. X1 checked whether `marginaleffects::slopes()` differentiates with respect to $x$, not $\ln x$, when the formula holds `log(x)` (Plan S10, X1). It does, but its finite difference does not reach $10^{-8}$ of the closed form on every row at any step (Section 9.5, item 1), so the R side of the transformed-covariate references is by hand only, with `slopes()` reported as a cross-check.

### 9.1 Simulated data (new, committed: hard rule 4 allows simulated data)

The existing data have two normal covariates and one factor (Section 13.1). Terms need more:
- a strictly positive skewed covariate, for the log (`income`, log-normal);
- a covariate with zeros and negatives, for the IHS (`wealth`);
- a 0/1 covariate (`treat`);
- a second factor (`f2`, 3 levels);
- a two-valued covariate moderator.

One script, `validation/74a_simulate_terms.R`, writes `sim_terms_<family>.csv` and `.dta` for each family, each with a data-generating process that **contains** interactions and a square, so the Monte Carlo has nonzero interaction effects. The bundled Data Library files in `data/` are not changed (hard rule 7, `validation/bundled_data_SHA256SUMS`).

### 9.2 Pipelines (numbered from 74; file names planned)

| No. | Pipeline | Stata | Independent R | Compare |
|---|---|---|---|---|
| 74 | **The invariance check** (Section 10) | | `74_capture_design.R` (captures 1.0.0's matrices); `74b_compare_design.R` (X3) | `identical()` |
| 74a | Simulated data | | `74a_simulate_terms.R` | |
| 75 | Linear | `75_stata_ols_terms.do` | `75b_r_ols_terms.R` (`lm()`, `sandwich`, `marginaleffects`) | `75c_compare_ols_terms.R` |
| 76 | Binary | `76_stata_binreg_terms.do` | `76b_r_binreg_terms.R` (`glm()`; by hand for the probit's observed information, as R2) | `76c_…` |
| 77 | Ordered (PO, the Brant per column, the generalized one-coefficient terms; the gologit2 test for 1.3.0, recorded only) | `77_stata_ordreg_terms.do` (the Brant test by Brant's formula, computed in the do-file from binary logits at tolerance(1e-14), with SPost13's `brant, detail` reported as a cross-check (X1-C, Section 15); gologit2 3.2.8 from the tools folder, CONVENTIONS 7) | `77b_r_ordreg_terms.R` (`ordinal::clm`; the generalized by hand, as R2 found) | `77c_…` |
| 78 | Multinomial logit and probit | `78_stata_mnreg_terms.do` (`mlogit`, `mprobit`) | `78b_r_mnreg_terms.R` (by hand for the weighted multinomial, as R2 found) | `78c_…` |
| 79 | Fractional | `79_stata_fracreg_terms.do` | `79b_r_fracreg_terms.R` | `79c_…` |
| 80 | Poisson and NB2, with Poisson on a non-integer outcome | `80_stata_count_terms.do` (`poisson`, `nbreg`; `poisson … vce(robust)` for the non-integer outcome) | `80b_r_count_terms.R` (`glm(poisson)`, `MASS`-free NB by hand as now; `quasipoisson` with sandwich SEs for the non-integer outcome, Plan S7) | `80c_…` |
| 81 | ZIP and ZINB, count-equation terms | `81_stata_zi_terms.do` | `81b_r_zi_terms.R` (by hand as `zi_r_lib.R`) | `81c_…` |
| 82 | Tobit and truncated | `82_stata_limreg_terms.do` | `82b_r_limreg_terms.R` (`limreg_r_lib.R`) | `82c_…` |
| 83 | Interval | `83_stata_intreg_terms.do` | `83b_r_intreg_terms.R` | `83c_…` |
| 84 | Panel (all five estimators, Mundlak and Hausman; the Mundlak-equals-FE assertion) | `84_stata_panel_terms.do` (`xtreg fe, re, be`; `regress` on differences; Mundlak means by hand, as now; `margins, … noestimcheck` for conditional effects at values of a time-invariant moderator, OD-7 as settled after X1; first differences' margins over the differenced rows and over every row that enters a difference, the latter the reference, X1-I) | `84b_r_panel_terms.R` (`plm` with interactions in the formula; `panel_r_lib.R`) | `84c_…` |
| 85 | Transformations: log and IHS covariates in every family, and the log and IHS outcome with percentage effects, elasticities and the units check (linear and panel) | `85_stata_transform.do` (generated `ln(x)`, `asinh(x)`; `nlcom` for the chain rule, the percentage effects and the elasticities; hand-set `at()` for the MEM) | `85b_r_transform.R` (`log(x)`, `asinh(x)` in the formula; by hand, with `marginaleffects::slopes()` reported as a cross-check, since it does not reach $10^{-8}$ (X1, Section 9.5, item 1)) | `85c_…` |
| 86 | The coverage Monte Carlo (Section 9.4) | | `86_coverage_mc_terms.R` (`mc_run()`) | in the script |

**What each pipeline references** (Plan S7), for every SE type and with weights, for each term kind:
- coefficients and SEs;
- AME, MEM and predictive margins;
- conditional effects at the default values, at user values, and with a factor moderator;
- the differences;
- turning points;
- the term and variable tests: `testparm`, with `lrtest` for the LR forms;
- the ratio rows of product columns;
- the edge cases of Section 12 that have a numeric result.

Each analysis's tests then compare the estimator with these references (Section 11).

**Rerun order before the gate:** 74a, then 75 to 85 (each family's do-file, its R script and its compare script), then 86. Pipeline 74 runs only at X3. Byte identity is expected on reruns (CONVENTIONS 7, "Rerun comparisons"). Each specification section "Rerunning the pipeline" is written at release step 1, as before.

### 9.3 What X1 must confirm before the references are committed

1. Stata's `atmeans` with products (product of the means), factor proportions in factor × covariate and factor × factor products, and the MEM of a transformed covariate by a hand-set `at()` (Plan S11, "The MEM conventions").
2. SPost's `brant` with factor variables and products (Plan S5).
3. gologit2 3.2.8 with products in its main list, `pl()`, `npl()` and `autofit` (recorded for 1.3.0; no 1.1.0 output depends on it).
4. `marginaleffects::slopes()` with `log(x)` and `asinh(x)` in the formula.
5. The Bellemare–Wichman formulas of Section 3.11, and the weighted SD of Section 3.6.
6. The labels and order Stata gives `i.f1#i.f2`, to match the table order of Section 2.4.
7. **What Stata's `margins` does after `xtreg, fe`** (OD-7 as settled at Stop 1): which prediction it uses by default (the linear prediction with or without the unit effects), what `margins, dydx(*)`, `margins, dydx(*) atmeans` and `margins f` report, and whether any of them needs the unit effects. Recorded so that X1 confirms Panel Regression's rule: under fixed effects and first differences, AMEs, conditional effects, their differences and turning points, but no MEM and no Predictive Margins (`panel_no_levels`). A Stata result that contradicts the rule stops with DECISION NEEDED (Section 1.3, exception 1). **Result:** it did. No margin after `xtreg, fe` uses the unit effects (`margins` refuses `predict(xbu)` and `predict(u)`), the MEM is reported and needs none, and `margins f` gives levels of the linear prediction with `_cons`. The rule was settled differently after X1 (Section 15, OD-7; Section 9.5, item 7).

The results of items 1 to 7, and of the `decomposeFormula()` check (Section 16), are in Section 9.5.

### 9.4 The coverage Monte Carlo (Plan S7)

`validation/86_coverage_mc_terms.R`, 500 replications per design, run through `mc_run()` (`validation/mc_parallel.R`; CLAUDE.md, "Monte Carlo in parallel"), seed `function(r) <base> + r`, pinned:
- **designs:** logit and Poisson, each with $x_1$, $z$ and $x_1 z$ (covariate moderator) and with $f \times x$ (factor moderator); every SE type each offers (OIM, robust, clustered), and weights;
- **indicators:** CIs of the conditional effects at the three default values and of their two differences, against the true values computed from the data-generating process at the same moderator values;
- **pass condition** (CONVENTIONS 7): the package and the R reference agree on every indicator. Nominal coverage is reported, not required. The indicator file must be byte-identical whatever the number of workers.

### 9.5 X1 result

**Part 1: the behavior checks** (2026-11-14). Exploration scripts in `validation/exploration/`, prefix `x11_`, run on small simulated data written by `x11_r_data.R` (seeds 11140102 and 11140103) into a folder outside the repository, named by `X11_OUT`: `x11_r_slopes.R` (item 4 of Section 9.3), `x11_r_decompose.R` (Section 16), `x11_stata_behavior.do` (items 1, 2, 3, 5, 6 and 7; Stata 19 SE in batch mode, 28 to 30 s; `brant.ado` and `gologit2.ado` read from the tools folder with their recorded SHA-256) and `x11_r_behavior.R`, which judges Stata's results against this specification under CONVENTIONS 7's decision rule. The numbers below are from those runs. The run stopped with DECISION NEEDED on item 7; the owner's decisions are X1-A to X1-E (Section 15).

| Item (Section 9.3) | Result | Evidence |
|---|---|---|
| 4. `marginaleffects::slopes()` with `log(x)`, `asinh(x)` | **With respect to $x$; not to $10^{-8}$.** The R side of the transformed-covariate references is by hand, `slopes()` a reported cross-check | The median ratio of `slopes()` to the closed form ($b/x$, $b/\sqrt{x^2+1}$, times the link's derivative) is 1 in every case, against $\bar x \approx 20$ for a derivative in $\ln x$: lm and logit, and with `log(x):z` and `I(log(x)^2)`. Its centered difference reaches $10^{-8}$ on every row at no step: the default step (1e-4 × the range) gives 5.6e-7 to 7.1e-6 per row; the best gives 8e-10 to 3.2e-7, and logit's `asinh(wealth)` stays at 8.5e-7 or more |
| 1. `atmeans` with products; a transformed covariate's MEM | **Confirmed** (Section 3.4) | 76 of 76 comparisons, largest 2.7e-7, unweighted and with `[pweight = w]`: `r(at)` holds the weighted means and factor proportions; every MEM is the value at the product of the means (mean of $x_1 x_2$ 1.290 against $\bar x_1 \bar x_2$ 0.754), at proportion × mean, and at the product of the proportions (joint share 0.2033 against 0.1694); a factor's discrete change sets its own indicators to 0 and 1. 1.0.0's column means move the MEM of $x_1$ by 2.0% to 2.1%. `at((mean) _all lninc = ln(x̄) ihsw = asinh(w̄))` runs, `r(at)` holds the log and IHS of the means, and the product `c.lninc#c.x2` is taken at $\ln\bar x \cdot \bar x_2$ (MEM within 1.8e-9); `atmeans` on the generated variable gives the mean of the logs (2.992 against 3.195) |
| 2. SPost13's `brant` | **Confirmed** (Sections 4, 13.3); the reference construction settled as X1-C | `brant` accepts factor variables and `c.x1#c.x2`, `i.f1#c.x2`, `i.f1#i.f2`: one row per column of $X$, products included, and the overall test on $2k$ df. On its own binary logits (fitted at `logit`'s default tolerance, `brant.ado` line 52) it equals Brant's formula within 2.5e-8, every column and the overall test. Against converged logits 37 of 38 statistics are within 1e-6 (largest 8.0e-7); the 38th, `2.f1#2.f2`, is 2.8e-6 away, the logits' convergence |
| 3. gologit2 3.2.8 (for 1.3.0) | **Recorded** | rc 0 with a product in the main list, `pl(c.x1#c.x2)`, `npl(c.x1#c.x2)`, `pl(x1)`, `npl(x1)`, `pl`, `npl` and `autofit`. A product is an ordinary column: `pl(x1)` leaves `c.x1#c.x2` varying, `npl(x1)` constrains it. `autofit` tests and constrains it independently of its components, with no hierarchy rule: here, in order, `3.f1`, `2.f1`, `c.x1#c.x2`, `x1`, `x2` (p 0.70, 0.91, 0.63, 0.73, 0.22) |
| 5. Bellemare–Wichman; the weighted SD | **Confirmed**; the factor's base point settled as X1-B | 42 of 42, largest 2.0e-10. `summarize [aw = w]`'s SD is $\sqrt{\frac{n}{n-1}\sum w (u - \bar u)^2 / W}$ (x2, wealth), and the unweighted SD is `sd()`. Section 3.11's elasticities and their delta-method variances, from Stata's $b$ and $V$, equal `nlcom`'s for a covariate in levels, an IHS and a log covariate and two factor levels, unweighted and weighted, without and with `c.x1#c.x2` and `i.f1#c.x2` (δ at the means). The paper: equations (7) and (16) and their Appendix B `nlcom` lines; the log covariate is not in it; the factor is equation (10) with $\hat y(d = 0) = \bar y$ (Section 3.11) |
| 6. Labels and order of `i.f1#i.f2` | **Confirmed** (Section 2.4) | 4 of 4: `2.f1#2.f2`, `2.f1#3.f2`, `3.f1#2.f2`, `3.f1#3.f2`, the first factor slowest; `i.f2#i.f1` puts f2 slowest; `i.f1#c.x2` in level order. Stata labels a cell "f1=Mid f2=B"; the module's `f1: Mid × f2: B` is OD-5's |
| 7. `margins` after `xtreg, fe` | **Contradicted the Stop 1 rule**; settled differently (OD-7, X1-A) | 32 of 32 numeric checks, largest 3.2e-9, on `xtreg y c.x1##c.x2 c.x1##c.z i.fac, fe` (60 units × 5 periods, z time-invariant). The default prediction is the linear prediction `xb`, without $u_i$; `margins` refuses `predict(xbu)` and `predict(u)` (r(322), "predict option xbu not appropriate with margins"). `dydx(*)` and `dydx(*) atmeans` equal the coefficient formulas ($b_1 + b_{12}\bar x_2 + b_{1z}\bar z$ …), so in this linear model the MEM equals the AME. `margins fac` equals the mean of `xb` with fac set, `_cons` included; the $u_i$ average to 0 over the rows (2.5e-17), so the mean of `xb` is $\bar y$. `dydx(x1) at(z = (-1 0 1))` is "(not estimable)" by default and $b_1 + b_{12}\bar x_2 + b_{1z} z_0$ exactly with `noestimcheck`. `dydx(z)` for the time-invariant z is reported as $b_{x_1 z}\bar x_1$ = 0.025769, its absorbed main effect taken as 0 |
| `decomposeFormula()` (Section 16) | **Recorded** (X1-D) | `~ x1*x2` and `~ x1*x2*x3` lose every interaction; `~ (x1+x2+x3)^2` is garbled; `~ x1 + x1:x1` is read as a square; the `:` forms and `I(x1^2)` are kept (Section 16) |

**Part 2: the references, Stages A and B** (2026-11-14 to 2026-11-16). Script 74a writes the simulated data (Section 9.1; seeds 74100001 to 74100010, one per family); pipelines 75 to 85 each have a Stata do-file, an independent R script and a compare script (Section 9.2). They share five libraries, unnumbered:
- `terms_stata_lib.do`: the long form both sides post (family, model, case, spec, block, eq, term, col, quantity, value), Stata's names made canonical, the margins, LR and Wald tests of every family;
- `terms_stata_mata.do`: the Tobit family's margins in Mata from the analytic formulas, as script 58;
- `terms_stata_mi.do`: the multi-index models' margins in Mata from their analytic derivatives (X1-F): ZIP and ZINB, the generalized ordered logit and probit, and the multinomial probit (its probabilities and their first and second derivatives by the composite Gauss-Legendre rule of `terms_r_lib.R`);
- `terms_r_lib.R`: the design from a list of terms with every column's derivative, the counterfactual states, the margins of Sections 3.2 to 3.7 with delta-method SEs from numDeriv's Richardson Jacobian in parameters scaled by their SEs, every step with an absolute part (`zero.tol = Inf`: $h = 10^{-4}(|u| + 1)$ SEs), and from analytic Jacobians for the multinomial probit (X1-G), the turning point, the tests, and each family's fit, reusing `count_r_lib.R`, `zi_r_lib.R`, `limreg_r_lib.R` and `panel_r_lib.R`;
- `terms_compare_lib.R`: CONVENTIONS 7's rule, unchanged.

Stage A's findings, each diagnosed and fixed in the new scripts (each pipeline rerun from its first step), or settled by the owner:
- **Stata's `margins` holds `at()` values in float temporaries** unless the default storage type is double. `margins, atmeans` (and `at((mean) _all)`, `at(x = #)`) after `regress` agreed with `lincom` at the double means to 1e-16 only under `set type double`; without it every MEM moved by about $10^{-8}$ in absolute terms (probes `x1_probe_mem*.do` in the X1 work folder). `terms_stata_lib.do` sets it (X1-H). **F1:** the 1.0.0 reference do-files that use `atmeans` (15, 22, 31, 39, 46, 51, 58, 64) do not set it, so their MEM references carry this rounding of about $10^{-8}$; they passed the 1.0.0 comparisons at $10^{-6}$, and nothing in them changes (X1-J; RELEASE_1_0_PLAN.md, Section 1.14).
- **Stata's numerical `dydx()`** (X1-F). Every remaining failure in 77 and 81 was a `dydx()` margin of a nonlinear model (ZIP's CME of x2 at f1 = 2, with p-values of 2.5e-6 to 3.6e-6; the generalized ordered models' outcome 2, |b| from 1.3e-5 to 3e-3), with absolute errors of at most 1.15e-8 that fail the relative rule on small values and in the tail. `x1_probe_zip.do` settled the cause: `margins f1, dydx(x2)` gives −0.23895832438 at f1 = 2, `margins f1, expression()` with the analytic derivative gives −0.23895833587, and the R reference is −0.238958335872, equal to the analytic value to every digit shown (likewise at f1 = 1 and 3). It is the class TOBIT_SPEC met in 1.0.0.
- **`margins` after `xtreg, fe` and `be` uses z**, while the linear analyses' statistics are t on the model's df (Section 3); the do-files pass `df(e(df_r))` there.
- **The multinomial probit in 78 shows the same class** (X1-F, which named 78 "if it shows it"). Once 78b first ran to the end (with the analytic Jacobians), 40 derivative margins of the multinomial probit failed by 1e-9 to 3e-9 in absolute terms, on effects of about $5 \times 10^{-4}$ and p-values in the tail. `x1_probe_mnp.do`: `margins, dydx(x3) predict(outcome(#3))` gives −0.000792145150730; the same derivative by hand from Stata's own `predict(outcome(3))` (central differences, Richardson-extrapolated) gives −0.000792144370165, and the R reference −0.000792144370164. Stata's probabilities (at `intpoints(100)`) are right and `margins`' step is not. 78's multinomial probit margins now come from `terms_stata_mi.do` (a trimmed trial: 4,086 of 4,086 values, largest 3.4e-10), with `margins`' blocks kept as `x_<block>`. 85's multinomial probit margins, a smaller set, passed under `margins` and stay there.
- **The R references' Jacobian step** (fixed in `tm_delta`, X1-K). numDeriv's step is $h = d\,|u| + \varepsilon\,1(|u| < \text{zero.tol})$ with $d = \varepsilon = 10^{-4}$ and zero.tol $= 1.8 \times 10^{-5}$. A parameter whose $z$ is near 0 but above zero.tol (85's two-limit Tobit: `_cons`, $u = 3.3 \times 10^{-4}$) got $h = 3.3 \times 10^{-8}$ SEs, and rounding swamped its column of the Jacobian (2.6e-2 relative); the MEM block's V then missed Stata's Mata values by 1.3e-6 on the correlation scale (`probe_tobit_mem.R`). With zero.tol $= \infty$ every step has the absolute part, and that block agrees to 2.2e-10 (correlation scale) and 4.2e-11 (SEs). Every pipeline was rerun after the fix; the largest differences fell (75 from 9.8e-8 to 6.7e-9, 82 from 3.2e-7 to 3.2e-8).
- **The analytic Jacobians of the multinomial probit** (X1-G) against numerical ones, 78b's main model (oim), AME block (8 items × 3 outcomes, 36 parameters) and MEM block: the estimates identical, the SEs within 3.7e-10 (AME) and 3.2e-10 (MEM) of the old numerical step's, the Jacobians within 8.6e-7 relative. With the fixed step the MEM block's Jacobians agree to 8.6e-8 relative and the SEs to 7.1e-11; with larger steps and more Richardson rounds (`eps = d = 1e-2`, `r = 8`) to 1.6e-8 relative and 1.1e-11 absolute, while `r = 6` at the default step moves away (2.9e-7). The numerical side converges to the analytic one, and no numerical Jacobian reaches 1e-8 relative on every element: the residual is its rounding on small elements. The SEs agree far inside 1e-8, and Stata's own analytic engine (above) agrees with the R values to 3.4e-10. The check's 1e-8 is met on the SEs (7.1e-11) and on the Jacobians' elements in absolute terms (1.1e-11), not element by element in relative terms (X1-L). The AME block took 51.1 s analytic and 5,790.6 s numerical; 78b's whole run now takes 883 to 903 s and 85b's 421 to 462 s (9,414 s before, with workers).
- **Pipeline 85, after the repeated rows.** 78 and 85 post the family `multinomial`, 11 characters, into the frame's `str10` column, so the once-only checks never matched and rows were posted again for every outcome (85c: "Stata rows repeated"); both do-files widen the column. Behind those rows, 119 failures, settled as X1-K: the generalized ordered models' margins (now from `terms_stata_mi.do`); truncated regression's LR refits (truncreg with `constraints()` ended in r(430): 82's `trlr`); first differences' `pm_f1` (`ttr_margins` posted it whatever `T_NOPM` said: dropped); the percentage effects after `xtreg, fe` and `be` (z: now `df(e(df_r))`); binary probit `pw_robust`'s turning point of wealth, $\tau = 905$, whose $\sinh\tau$ overflows (Stata missing, R `Inf`: now neither posts the cells in units of $x$; Section 3.8); and the two-limit Tobit's MEM (the Jacobian step, above).
- **78b's t24.** `tm_edge_blocks()` drew t24's turning point from the unprefixed names `x6`, `c.x6#c.x6`, which a multinomial model does not have ("subscript out of bounds"; no 78b run had reached t24 before). A multinomial model has no turning point (Section 3.8), and 78 posts none: 78b gives t24's blocks without it.
- Smaller ones: Mata evaluates both sides of `&` (a contrast read `grp[0]`); Mata's `range(1, 34, 17)` returns (1, 17.5, 34), which had shifted the Brant test's per-column rows (the overall test was right; the formula now equals SPost13's `brant, detail`); `capture drop` clears `r()`; Stata takes the lowest listed level as the base in an explicit list such as `2.f1 3.f1`, so `trlr` marks each level `bn`; nbreg's `/lnalpha` and ologit's `/cut*` carry no z or p (script 48's rule); the panel data gained `hours`, drawn last, for 85.

The last full Stage A pass (2026-11-15) had zero failures in all eleven pipelines: every pipeline from its first step after the shared libraries' last change, then, under the owner's Stage A rule (a fix that leaves the other step's inputs unchanged reruns only its own step and the comparison), 78b and 78c after the t24 fix, and the Stata step and comparison of 77, 78, 81 and 85 after the multinomial probit joined `terms_stata_mi.do`.

**Stage B** (2026-11-15 22:55 to 2026-11-16 02:59): script 74a (1.5 s; its ten CSV files byte-identical to Stage A's), then every pipeline from its first step, into `validation/reference/` (22 files: `stata_terms_<family>.dta` and `r_terms_<family>.rds`, recorded in `SHA256SUMS`), the logs and comparisons into `validation/output/`. Zero failures:

| Pipeline | Values | Fail | Largest relative difference | Largest correlation-scale difference | Stata, R, compare (s) |
|---|---|---|---|---|---|
| 75 Linear | 33,654 | 0 | 6.7e-9 | 1.0e-9 | 122.3, 55.4, 5.1 |
| 76 Binary | 66,556 | 0 | 2.6e-9 | 6.0e-10 | 222.3, 155.4, 17.9 |
| 77 Ordered | 175,596 | 0 | 1.1e-8 | 1.2e-9 | 1,358.2, 807.3, 138.7 |
| 78 Multinomial | 237,468 | 0 | 3.8e-9 | 4.8e-10 | 2,906.2, 903.3, 255.2 |
| 79 Fractional | 66,556 | 0 | 2.3e-7 | 1.7e-7 | 227.4, 159.6, 18.5 |
| 80 Count | 71,155 | 0 | 1.6e-9 | 3.5e-10 | 260.9, 166.6, 21.9 |
| 81 Zero inflation | 79,721 | 0 | 2.2e-9 | 4.4e-10 | 391.1, 269.9, 34.9 |
| 82 Tobit, truncated | 115,298 | 0 | 3.2e-8 | 2.5e-9 | 1,036.6, 1,950.5, 61.7 |
| 83 Interval | 59,230 | 0 | 6.3e-9 | 6.7e-10 | 160.7, 1,364.4, 14.3 |
| 84 Panel | 16,160 | 0 | 1.9e-9 | 7.7e-10 | 115.3, 18.2, 2.2 |
| 85 Log and IHS | 92,979 | 0 | 6.2e-8 | 5.1e-8 | 976.6, 421.1, 43.2 |
| **All** | **1,014,373** | **0** | 2.3e-7 | 1.7e-7 | 7,777.6, 6,271.7, 613.6 (4.07 h with 74a) |

Pipelines 74 (the invariance captures) and 86 (the coverage Monte Carlo) are not part of X1.

### 9.6 Rerunning the pipeline (X9 gate)

Written at release step 1 (X9, 2026-11-19), for the gate of 1.1.0 (CLAUDE.md, "Releasing a version", step 2). The gate reruns every pipeline of 1.0.0 first, as the 1.0.0 gate did (R0-D7; RELEASE_1_0_PLAN.md, Section 6, "R7 result", for the order and the classes), and then 1.1.0's, in the order below. Every R script and do-file of 74a and 75 to 86, and every library they source, is unchanged since Stage B wrote the references (commit `c6ed97d`; script 86 since `52697a3`). So a rerun on the same code expects byte identity, or the value classes of CONVENTIONS 7, item 2, everywhere (CONVENTIONS 7, "Rerun comparisons").

**How.** One script at a time, from the clone's root:
- `RAIDERMETRICS_REF_DIR` names one empty scratch folder outside the clone for all of 74a to 86. With it set, every output of 74a to 85 goes there: the references, the cross-check and comparison CSVs, and the Stata logs. Do-files 75 to 85 and scripts 75b to 85b read 74a's data from that folder (`T_DATADIR`, `datadir`), not from `validation/data/`, so 74a runs first, into the same folder. The do-files stop while their reference exists there.
- `RM_VALIDATION_LIB` names the clone's own validation library. Both variables are set in the command that starts each script (CLAUDE.md, "Set the environment variables").
- The do-files run in Stata batch mode (`Start-Process -Wait`). Only do-file 77 uses user-written commands: it reads `brant.ado` and `gologit2.ado` from the ado folder (`RAIDERMETRICS_STATA_ADO`, or the tools folder, through `validation/stata_ado_lib.do`) and stops unless their SHA-256 are the recorded ones. 85 fits the generalized ordered model with `ml`, not gologit2.
- The R references 75b to 85b, script 86 and 74c run pinned (CLAUDE.md's Rterm command); most take minutes (Section 9.5's table). 78b runs its probit cases through `mc_run()`, and 86 runs 500 replications through `mc_run()` (8 workers by default); their outputs do not depend on the number of workers.
- The Stata batch logs in the clone's root are scanned and deleted (CONVENTIONS 7).

**The order.**
1. **74a** (1.5 s at Stage B).
2. **75 to 85,** each family's three steps in turn: the do-file (`<n>_stata_*.do`), the R reference (`<n>b_r_*.R`), the comparison (`<n>c_compare_*.R`). For example 75, 75b, 75c, then 76, 76b, 76c, and so on to 85, 85b, 85c.
3. **86.**
4. **74c,** with `RAIDERMETRICS_74C_DIR` set to a new folder outside the clone. It exports `release-1.0.0` with `git archive`, so the clone must have its tags (`git clone` fetches them).

**Why 74 and 74b are not rerun.** Script 74 captured 1.0.0's design matrices once, at X2, into `%USERPROFILE%\Desktop\jamovi_dev\x3_capture_1_0_0\` (667 MB, outside the repository, read only). Script 74b compares a new capture with that one. Neither has an input in the repository: a fresh clone has no capture to compare with, and recapturing would need 1.0.0's code and the full test suite under a trace (about 80 min). Their results are recorded in Sections 10.4 to 10.6. At the gate, 74c checks the invariance that matters for release, the results of 115 cases, from the repository alone.

**What each output must meet** (the committed copies are in `validation/data/`, `validation/reference/` and `validation/output/`):

| Script | Output | Class | Why |
|---|---|---|---|
| 74a | `sim_terms_<family>.csv`, ten files | byte identity | Deterministic: fixed seeds, `%.17g` |
| 74a | `sim_terms_<family>.dta`, ten files | every value and label equal; the header's timestamp may differ | `haven::write_dta()` stamps the time of writing (COUNT_SPEC Section 4, "Rerunning the pipeline (C6)", script 44) |
| 75 to 85 | `stata_terms_<family>.dta`, eleven files | every value and string equal; the header's timestamp and Stata's padding may differ | CONVENTIONS 7, item 2. The do-files post no run times |
| 75 to 85 | `<n>_stata_*.log`, eleven files | every line equal but nine: the log's path (twice), "opened on", "closed on", the "run" and "Done" lines that print the date and time, and three lines that name the output folder: `reference folder <folder>`, `file <folder>/stata_terms_<family>.dta saved` and `wrote <folder>/stata_terms_<family>.dta: <N> rows`. Those three differ because a rerun's `RAIDERMETRICS_REF_DIR` names a scratch folder, where the committed run names `validation/reference`; the row counts and the rest of each line are equal. In 77's, also the ado-path lines when the ado folder or the user's profile differs. (Amended 2026-11-21, the owner's decision G2 on the gate: written at X9 with six lines, which undercounted.) | CONVENTIONS 7, item 2, the `log using` logs' path, time and save lines |
| 75b to 85b | `r_terms_<family>.rds`, eleven files | byte identity, and the SHA-256 of `validation/reference/SHA256SUMS` | Deterministic: numDeriv's fixed steps, `mc_run()`'s ordered results |
| 75b to 80b, 84b | `<n>b_r_*_crosscheck.csv`, seven files | byte identity | Deterministic |
| 75c to 85c | `<n>c_compare_*.csv`, eleven files | byte identity | Computed from the references alone |
| 86 | `86_coverage_mc_terms_indicators.csv`, `_summary.csv`, `_failures.csv` | byte identity | Checked at X7 with 8 and 3 workers (indicators SHA-256 `93109cf0…`) |
| 74c | its summary and RESULT (outside the repository) | 115 cases with the same status in both versions; 3,464 elements: 2,546 `identical()`, 918 within the R3 class, 0 outside; the largest difference per analysis as in Section 10.6's table | The X4 to X8 runs, unchanged |

Every compare script must report 0 failures, with the counts of Section 9.5's Stage B table; 86 must report 50,000 indicators, 0 disagreeing, and 0 failed fits.

**1.0.0's pipelines at this gate.** Their committed outputs are the 1.0.0 code's, regenerated at R8. 1.1.0 computes the average marginal effects and the marginal effects at the means by a new path (Sections 3.2 and 3.4), the known cause of Section 10.3. So, besides the classes of RELEASE_1_0_PLAN.md Section 6, a module-computed margin value in an output of a script that loads the package agrees within the R3 numerics class (CONVENTIONS 7, item 3; Section 10.3). Every other cell matches exactly: the indicators, coverage, counts, statistics and decisions. The outputs that hold such values:
- the indicator files of scripts 18, 25, 26, 34, 35, 42 and 43: the `package_lower` and `package_upper` cells of their `ame` rows;
- the `*_me_check.csv` files of 25, 34, 42 and 43 (the gaps between the module's AMEs and the reference's), and 35's `_int_check.csv` (`ame_rel`, `ame_jacobian_rel`);
- script 27's `27_r_readme_defaults.csv`: the two cells of Section 10.6 (rows 24 and 37). X5 to X9 reproduced it exactly (SHA-256 `48E18887…`).

*Note (2026-11-21, the owner's decision G3 on the gate).* The gate found 8 files in the R3 class: the indicator files of 18, 25, 26, 34, 35, 42 and 43, and script 27's file. The `me_check` and `int_check` files were byte-identical. Release step 3 committed the gate's copies of those 8 files into `validation/output/`, so they are now the 1.1.0 code's own outputs (Section 10.13). From the next gate on, a rerun on unchanged code expects byte identity, or the value classes, in every output. The R3 allowance of this paragraph applies again only when a phase changes how the margins are computed.

Scripts 04 and 11, rerun in full at X4, are byte-identical to the committed files. No other 1.0.0 output depends on a margin. X3 and X4 did not rerun the other Monte Carlo scripts in full (Section 10.5); this gate is their first full run on the 1.1.0 code. A difference outside these classes stops the gate (standing rule 8).

**Run times** (Stage B, the repository, 2026-11-15 and 2026-11-16; Section 9.5): the do-files 7,777.6 s, the R references 6,271.7 s, the comparisons 613.6 s; 4.07 h with 74a. Script 86 took 80.0 s with 8 workers (X7), and 74c 79.5 to 95.1 s (X4 to X8).

---

## 10. The invariance protocol (Plan S2; B3, item 2)

### 10.1 What is captured, and when

**When.** Before X2 changes anything in `R/`: at the start of X2, from `dev-1.1` with `git diff 5c2373b -- R/ tests/ uitest/` empty (X1 adds only new validation files and data).

**How, without changing the code.** `validation/74_capture_design.R` loads the package with `pkgload::load_all()` and wraps `prep_design()` and the panel's transformation steps with `trace(…, exit = …)`. Each call's return value is saved together with a key: the SHA-256 of its inputs (the data's bytes, the arguments) and the caller's file and case. Calls with the same key are stored once.

**Which cases:**
1. **every test case:** `testthat::test_dir("tests/testthat", load_package = "none")` after the trace is set. `test_local()` would reload the package and drop the trace, so it is not used here **[inferred]**: X2 confirms that every call is caught, with a count of the calls captured against the count expected;
2. **every validation pipeline's R scripts**, each started through a wrapper that sets the trace again from a `packageEvent("raidermetrics", "onLoad")` hook. The scripts call `load_all()` themselves **[inferred]**: `pkgload` runs the user's onLoad hooks; X2 confirms it. The Monte Carlo scripts are captured for their first 5 replications per design, enough to cover every code path at a fraction of the run time;
3. **every source of the UI suite's expected values,** `uitest/expected.R` evaluated for each item file. The UI suite itself, which runs jamovi, is compared at X3 by its own checks (Section 10.2).

**What is saved per call:**
- `prep_design()`: X, `col_keys`, `terms`, `y`, `w`, `g`, `reference_levels`, `notes`;
- the panel: the within, difference, between, Mundlak and quasi-demeaned matrices (`R/panelreg_fit.R:215, 242, 271-286, 329`, and `panelreg_re()`);
- ZIP and ZINB's inflation design $Z$ (`R/countreg_zi.R:659`);
- the ordered model's varying columns (`vary_keys`, `R/ordreg_fit.R:149`).

*Note (2026-11-27, Y1 of 1.3.0; EXTENSIONS_SPEC.md Section 12, slip 2).* These two citations are to `5c2373b`, the code the capture recorded, and are right there. In 1.2.1 (`e3ce1c9`) the inflation design is the second `terms_design()` call at `R/countreg_zi.R:600`, and the varying columns are chosen at `R/ordreg_fit.R:165`.

**Where.** Outside the repository, in `%USERPROFILE%\Desktop\jamovi_dev\x3_capture_1_0_0\`: one `.rds` per key, a `manifest.csv` (key, caller, case, file), and a `SHA256SUMS` over every file. The folder is written once and treated like a reference (read only, never regenerated), and its hash list goes into the X2 report.

### 10.2 The checks at X3

1. `74b_compare_design.R` reruns every captured case on the X3 code. It requires `identical()` on each saved object: values, column names, order and attributes, and the engine's return value with the new `record` element set aside.
2. Then the full `test_local()` (the 8 known skips exactly, standing rule 5), every pipeline rerun into a scratch folder with byte identity to the committed outputs (CONVENTIONS 7), and the full UI suite in both series, passing.
3. Any difference stops the work at X3 (Plan S10).

### 10.3 From X4 to the gate

Coefficients, SEs, fit statistics and tests stay byte-identical to 1.0.0. The marginal effects and margins of main-effects models agree within the R3 numerics class (CLAUDE.md, standing rule 8; CONVENTIONS 7, item 3), because Sections 3.2 and 3.4 compute them by a different path. Every other difference stops the work. The comparison is each pipeline's committed outputs and each test's expectation. Tests that compare margins exactly (`expect_identical`) get the R3 tolerance only for margins of main-effects models, each such change listed in the X4 report.

### 10.4 X2 result

**Part 1: the capture** (2026-11-16, from `dev-1.1` at `c6ed97d`, `git diff 5c2373b -- R/ tests/ uitest/` empty). `validation/74_capture_design.R` loads the package with `pkgload::load_all()` and traces, with `trace(…, where = <namespace>)` and no change to `R/`:
- `prep_design()` (which also builds ZIP and ZINB's inflation design, a second call: `R/countreg_zi.R:648-653`), `panelreg_demean()` (within), `panelreg_unit_means()` (between, and the Mundlak means), `panelreg_re()` (its quasi-demeaned `Xs` and `ys` read from its frame at exit);
- step tracers (`trace(at = )`) inside `panelreg_fit()` for the first differences (`DX` and, after the time dummies, `Xf`) and the Mundlak `M`, inside `countreg_zi_fit()` for the prefixed $Z$, and inside `ordreg_fit()` for `vary_keys`.

Each call's inputs are kept at entry and its value at exit. **The key** is the SHA-256 of the traced function's name and its inputs, serialized in format version 2: format 3 writes R's deferred string names (ALTREP) differently for `identical()` objects, which gave one key two values in a trial. A call repeated in several cases is stored once and listed in the manifest under each (key, caller, case), so the caller's file and case are columns of `manifest.csv`, not part of the key. The script has four modes (`RM_CAPTURE_MODE`): `tests`, `script`, `uitest` and `merge`, and a hook mode for child processes.

**The sources**, run one at a time, pinned (wall time 78.9 min, 09:36 to 10:55; the outputs into a scratch folder named by `RAIDERMETRICS_REF_DIR`; `git status` afterwards showed only the new script):
- **the tests:** `test_dir("tests/testthat", load_package = "none")` after `load_all()` (51.4 min): 1,210 tests, 82,606 expectations, 0 failed, 0 errors, 8 skipped, 0 warnings, the full suite's counts. A reporter sets the case (`<file> :: <test>`) and checks after each of the 76 files that every trace is still in place;
- **16 validation scripts,** the numbered scripts that load the package, each sourced after the `packageEvent("raidermetrics", "onLoad")` hook is set (25.8 min): 04 and 11 in full (500 replications; their indicator and summary files byte-identical to the committed ones), 27, and the Monte Carlo scripts 18, 25, 26, 34, 35, 35b, 42, 43 (through 42), 49, 54, 61, 67 and 73 with `RAIDERMETRICS_MC_REPS=5`; 61, 67 and 73 with `RAIDERMETRICS_MC_WORKERS=1`, mc_run's serial path. Script 35b reads the first 31 rows of script 35's committed indicators from `RAIDERMETRICS_REF_DIR`; a copy was put there. The stderr of 34 (one line, "There were 20 warnings") and 35b (two VGAM half-step warnings) are the VGAM warnings those scripts write by design, fewer at 5 replications;
- **`uitest/expected.R`** for each of the 11 item files (1.7 min).

**Processes other than the source's own.** Script 35 always fits in PSOCK workers, and `test-load-path.R` runs its analyses in a fresh `Rscript`. Both were captured through `R_PROFILE_USER`, set for child processes only, naming a profile outside the repository that sources the repository's `.Rprofile` and then sets the same hook. The counts confirm it: script 35's 5 workers each read the profile, loaded the namespace and set the trace; in the tests, 9 child processes read it, of which the `test-load-path.R` child loaded the namespace and captured its 3 `prep_design()` calls, two of the syntax round trip's `R CMD INSTALL` steps loaded it and called nothing, and six loaded none. The syntax round trip's user session (`Rscript --vanilla`, which reads no profile) runs the 35 analyses of `syntax_cases()`, outside the capture; the same settings' in-process runs are captured.

**The two inferred behaviors, confirmed by counting.** An entry counter runs beside the exit capture; the onLoad hook records every load of the namespace; a trace on `pkgload::load_all()` records every call; every source ends with a check that each traced binding is still traced in the loaded namespace. Across 42 processes: entries equal exits for every source and function; each of the 33 `load_all()` calls (one per source's own process, and one in each of script 35's 5 workers) was followed by a namespace load; every one of the 36 namespace loads set the trace (the other 3 are the installed copies loaded in the tests' children); and all 140 trace checks in processes with the namespace found every trace in place: 81 in the tests (after each of the 76 files, at the end of the tests, at the end of the main process and of the 3 children that loaded the namespace), 2 for each script and item file (at the end of the source and of the process), and one at the end of each of script 35's workers. The other 6 checks are the tests' children that never loaded the namespace. No call was missed:

| Source | `prep_design` | Panel steps¹ | ZI inflation | `vary_keys` | Keys² |
|---|---|---|---|---|---|
| Tests | 3,780 | 6,190 | 286 | 503 | |
| Scripts 04, 11 | 2,000, 1,000 | | | | |
| Scripts 18, 25, 26, 27 | 50, 50, 70, 17 | | | 50, 70, 7 (25, 26, 27) | |
| Scripts 34, 35, 35b | 75, 25, 25 | | | | |
| Scripts 42, 43, 49, 54 | 75, 75, 90, 97 | | 45 (54) | | |
| Scripts 61, 67, 73 | 75, 35, 220 | 2,110 (73) | | | |
| `expected.R`, 11 item files | 332 | 452 (panelreg) | 40 (nbreg, poissonreg) | 22 (ordreg 20, fracreg 1, mnreg 1) | |
| **All** | **8,091** | **8,752** | **371** | **652** | **5,284** |

¹ `panelreg_demean` 3,203, `panelreg_unit_means` 4,739, `panelreg_re` 364, first differences 163 and 163, Mundlak means 120. ² Distinct keys over all sources: `prep_design` 4,247, the panel steps 935, ZI 39, `vary_keys` 63. 17,866 calls in all, 8,443 manifest rows.

**Left out, with the evidence (the owner's decisions after the 09:01 stop):**
- **script 55,** which loads the package but calls only `lp_cone_support()` (`raidermetrics:::`, line 53) against its own `lpsolve_support()` (lines 60 to 75): no `prep_design()` and no traced step;
- **the 73 other R files in `validation/`** (91 without script 74: 16 run, 55, `mc_parallel_check.R` and these 73). A grep for `raidermetrics|pkgload|devtools|load_all` finds nothing in 69 of them; in the other 4 only comments (`00_setup_r_validation_lib.R:40`, `02_r_reference.R:5`, `09_r_pweight_reference.R:5`) and `r_validation_lib.R`'s check of the loaded namespaces (lines 26, 82, 96), which loads nothing. (The 09:01 report said 72: it left one out of the count.)
- **`mc_parallel_check.R`,** not a pipeline step: it reruns script 04's design with 1, 3 and 8 workers;
- **`validation/exploration/`,** phase-0 scripts, not pipeline steps: 12 of its 51 R files load the package (the `dbg293*`, `i0_*`, `i3_*`, `t3*` files and `margins_table.R`).

**The capture**, `%USERPROFILE%\Desktop\jamovi_dev\x3_capture_1_0_0\` (merge 25.4 s): 5,286 files, 667,139,024 bytes: 5,284 `.rds` (one per key: the function, key, inputs, value, status and the value's SHA-256), `manifest.csv` (key, caller, case, file, and fn, source, caller's file, calls) and `SHA256SUMS` (5,285 lines, every other file). SHA-256 of `SHA256SUMS`: `d9b0b2ae4f79499e3e39039a2294463980b7a11216c2caf3ade1baa1cef44c76`. `sha256sum -c` passed on every file, and all 5,284 `.rds` reloaded (6.2 s), each with its own key, every manifest key with a file and every file in the manifest. The files are set read-only.

**Part 2: the engine** (2026-11-16, after the capture's commit `33fedc5`). `R/terms_engine.R`, base R only, new; no other file in `R/` changes, and nothing calls it until X3 (Section 2.9). `terms_design(s, data, perfect, model_terms, transforms)` takes `prep_sample()`'s sample, as `prep_design()` does, and returns `prep_design()`'s list followed by `record`; `terms_rows()` gives the coefficient rows and the record's skeleton from names and levels alone, for `.init()` on zero rows. By section:
- **2.1:** the five kinds, from `model_terms`, a list of one- or two-variable terms (`c("x", "x")` a square; `NULL`, every covariate and factor as main effects, 1.0.0's model); `transforms` sets `none`, `log` or `ihs` per covariate, applied wherever the covariate appears (its main effect, products and square).
- **2.2:** the record: `columns` (key, label, kind, term, omit_reason, in_X), `components` (variable, form, level, transform, one row per component), `terms` (key, label, kind, variables), `transforms`, `x_keys`, `reference_levels`. `terms_values()` evaluates columns as the product of their components; `terms_derivative()` gives each column's derivative by Section 2.2's formula.
- **2.3:** treatment contrasts, the first level present as the reference, the same in products; a factor only in a product keeps its first present level as the reference and levels 2 to $L$ as its columns (X1-I).
- **2.4:** the keys `log:`, `ihs:`, `sq:`, `prod:<nchar(k1)>:<k1>:<k2>` beside 1.0.0's; the labels `f1: High × x2`, `x1²`, `ln(x)`, `asinh(x)`, `ln(x)²` (× and ² built with `intToUtf8()`, `test-ascii.R`); main effects in 1.0.0's order, then the declared terms in their order, the first factor's levels varying slowest.
- **2.5:** `log_domain` (variable, number of rows), on the rows used, for every covariate set to log.
- **2.6:** the WARNING `hierarchy` (term, its label, the variable), once for each variable of a declared term without its main effect.
- **2.7:** `cell_empty` before the QR step: a product with an indicator that is zero in every row used, omitted, with the note (key, label, factors, levels, covariate); a repeated term, in either order, rejected (`term_repeated`); collinear columns left to `collinear_columns()` unchanged, which drops the later one (tested). A product's other omissions follow 1.0.0's rule for its levels: `reference`, then `perfect`, then `absent`.
- Also: `term_variable_missing` (INFO) for a term naming a variable in neither box, which is left out; a malformed `model_terms` or `transforms`, or a factor crossed with itself, rejected with 1.0.0's `bad_argument`. The codes are Section 7's; their wordings stay the drafts of Section 7, for X6 and Stop 2. The engine writes no text but its labels.

**`tests/testthat/test-terms-engine.R`,** new: 13 tests, 208 expectations, no skip. With no terms, against `prep_design()` and `ols_terms()` (`identical()`); every term kind's columns, keys, labels and kinds; log and IHS everywhere a covariate appears; every column's derivative against central differences, for each transformation; the order; hierarchy; a changed reference, an absent level and perfect levels in products, and empty cells; collinear squares and products through `collinear_columns()`; repeated terms; malformed arguments and missing variables; the log's domain; the G15-style names (spaces, symbols, non-ASCII and long names, reserved words, and names shaped like keys, `cov:a` or `prod:3:x`, with a level containing ": "); zero rows.

**The dry run** (reported only): the engine with no terms and no transformations on the inputs of all 4,247 captured `prep_design()` keys, the record set aside: 4,247 of 4,247 `identical()` to the captured value (16.7 s). No captured call had ended in an error.

**The suite** (pinned, nothing edited during it): the full `test_local()` in 42.7 min: 1,223 tests (1,210 and the 13 new), 82,814 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped, the 8 known (standing rule 5).

### 10.5 X3 result

**Part 1: the term engine in every analysis** (2026-11-16, from `dev-1.1` at `96f564a`). Every estimator calls `terms_design()` with no declared terms in place of `prep_design()`, at the 10 call sites of Section 13.1:
- `R/binreg_fit.R:90`, `R/countreg_fit.R:139`, `R/countreg_zi.R:654` and `:659` (the inflation design), `R/fracreg_fit.R:89`, `R/limreg_fit.R:228`, `R/mnreg_fit.R:126`, `R/ordreg_fit.R:115`, `R/panelreg_fit.R:187`;
- `ols_prepare()` in `R/ols_design.R` (OLS).

No other code changed. The engine's extra element `record` is read by no caller yet. The panel steps, ZI's $Z$ and `vary_keys` are as they were. The `.b.R` files and `.init()` keep `ols_terms()` until X6 (Section 14.2, item 3). `prep_design()` stays in `R/ols_design.R`, its body unchanged since `5c2373b` and called by no analysis, as the 1.0.0 reference of `test-terms-engine.R`, `test-terms-invariance.R` and four limreg test files.

**The second capture** (`validation/74b_compare_design.R`, into a work folder outside the repository; the X2 capture was read only). It ran from the same sources and settings as X2's, with the same traces; `terms_design()` was traced in place of `prep_design()` and recorded under its name with its key arguments `(s, data, perfect)`. The sources ran one at a time, pinned, 12:15 to 13:17:
- **the tests:** the 76 files of X2's capture (`test-terms-engine.R` left out): 1,210 tests, 82,606 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips (39.9 min);
- **the same 16 scripts:** 04 and 11 in full, the others at 5 replications, 61, 67 and 73 with one worker. stderr was empty except 34's and 35b's VGAM warnings, word for word as in X2;
- **the 11 item files of `expected.R`.**

Afterwards `git status` showed only X3's changes.

**The comparison**:
- 17,866 calls in each capture; 34,555 events from 42 processes; no call with declared terms.
- 5,284 keys in X2's capture and 5,291 in the second. Of the second capture's keys:
  - 5,272 have the same key;
  - 17 are direct `prep_design()` calls;
  - 2 form pairs differing only in R's GROWABLE flag.
- All 5,284 X2 keys matched, none unmatched in either capture. 5,291 of 5,291 have `identical()` values, inputs and status. The calls per source and function are equal.
- By function: `prep_design` 4,254 (4,237 and the 17 direct calls), `panelreg_unit_means` 399, `panelreg_demean` 280, `panelreg_re` 100, `ordreg_vary_keys` 63, `panelreg_fd_diff` 61, `panelreg_fd_design` 56, `countreg_zi_inflation` 39, `panelreg_mundlak_means` 39.

**The first comparison stopped (13:25), and the owner's decisions on it.** The first, strict comparison required the same key set. It found 5,272 shared keys, all `identical()`, with 12 keys only in X2's capture and 19 only in the second. Every one was diagnosed, and none is a difference of value.
1. **Direct calls.** Four limreg test files call `prep_design()` directly (18 calls: `test-limreg-edge.R` 3, `test-limreg-interval-misc.R` 1, `test-limreg-lp.R` 10, `test-limreg-misc.R` 4). 74b recorded them as `prep_design_1_0_0`, and the key hashes the function's name. Rehashed under `prep_design`, all 17 are X2 keys, with `identical()` inputs, value and status.
2. **The GROWABLE flag.** Two `ordreg_vary_keys` calls in `test-edge-matrix.R`'s ordreg block (a 50-level factor) have `identical()` inputs and values, but different keys:
   - The step's key hashes `terms`. 1.0.0's `ols_terms()` builds `terms` with `do.call(rbind, rows)`, and `rbind.data.frame` enlarges each column by sub-assignment. From 20 rows (a factor of 18 levels beside two covariates), R keeps its GROWABLE flag (bit 5 of the vector's gp levels) on the key, label, type, variable and level columns. The engine builds them with one `data.frame()` call.
   - `identical()` ignores the flag and `serialize()` writes it, so 5 bytes differ.
   - Every other element of the two builders' lists is byte-equal, checked on factors of 3 to 50 levels.

   The owner chose to accept both as explained (decision A) and to extend the comparison, matching nothing loosely:
   - each `prep_design_1_0_0` call is rehashed under `prep_design` and must be an X2 key with `identical()` inputs, value and status;
   - each key left in one capture is paired one to one with a key of the other that has the same function, the same sources and cases, and `identical()` inputs. The pair's value and status must be `identical()`, and its serialized inputs must differ only in the GROWABLE flag: equal bytes once every vector is copied afresh, and every vector header differing in that bit alone;
   - anything unpaired stops.

   The rerun of the comparison alone, on the same second capture, gave the counts above (12.5 s).

**No committed output carries the flag from the design step** (the owner's decision 2; searched 2026-11-16). This covers every committed output of the 16 scripts and everything else the X9 gate compares byte for byte.
- The committed R-serialized files are the 208 `.rds` in `validation/reference/`. The other outputs (CSV, `.dta`, logs, the 10 `.omv` data sets) cannot carry an R vector flag.
- In the 208 files, every vector, attributes included, was read. None holds a coefficient-row table (columns key, label, type, variable, level). 386 vectors in 66 files carry the GROWABLE flag: the reference scripts' own long-format tables (`block`, `col`, `quantity`, `term`, `value`, …) and lists, built with their own `rbind()`.
- None of the scripts that write `.rds` (02, 09, 16, 23, 23a, 23b, 30b, 32, 38b, 40, 45b, 47, 50b, 52, 57b, 59, 63b, 65, 69b, 71, 75b to 85b) loads raidermetrics, directly or through a file it sources. Only 74 and 74b do both, and they write outside the repository.

**`tests/testthat/test-terms-invariance.R`** (new; Section 11): 10 tests, 200 expectations, no skip. On each of the 10 bundled data sets, read as jamovi passes it (`syntax_omv()`), `terms_design()` with no terms against `prep_design()`, `identical()`, with `record` the only element added. The variants are covariates only, factors only, the intercept alone, both, weights, clusters, missing values, a level absent, the reference level absent, and a level removed as perfect. The panel data sets include the household factor of 150 and 200 levels.

**The suite** (pinned, nothing edited during it): the full `test_local()` in 38.2 min: 1,233 tests (1,223 and the 10 new), 83,014 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips (standing rule 5).

**The pipelines:**
- **Script 27,** the only one of the 16 that is not a Monte Carlo, reran in full into a scratch folder (13 s): its `27_r_readme_defaults.csv` is byte-identical to the committed file.
- **Scripts 04 and 11** ran their full 500 replications within the second capture: their indicator and summary files are byte-identical to the committed ones, as is 27's output there.
- **The Monte Carlo scripts 18, 25, 26, 34, 35, 35b, 42, 43, 49, 54, 61, 67 and 73 were not rerun in full** (the X3 prompt). Their design-step calls were captured at 5 replications per design, and every key is `identical()` to 1.0.0's. Their full runs are the X9 gate's.
- `git status` afterwards showed only X3's changes.

**Part 2: the UI suite in both series** (2026-11-16, `dev-1.1` at `6470b77`, the Part 1 commit; the module's version stays 1.0.0). jamovi was closed throughout except the suite's own launches. `%APPDATA%\jamovi` outside `modules` was snapshotted before the first install (1,757 files) and restored at the end, identical byte for byte.
- **The session.** `hold_awake.ps1` ran from 12:09:38 to the end. The session moved to RDP at 13:39:20, after the Part 1 report and before any step of Part 2. Part 2 stopped with DECISION NEEDED (14:30), and the owner returned the session to the console (decision A). From 14:48:29 to the end, every row showed session 1, state 0 (Active), Console, desktop `Default`, LogonUI `False`: 4,464 rows. The longest interval between rows was 15 s in the 2.7.41 run and 9 s in the 28.14 run. Each coincided with a helper gap under the 15 s limit (12.53 s and 8.3 s), the machine-wide PowerShell stalls of the "UI suite" rules.
- **2.7.41.**
  - The build of `6470b77` was installed by `jmvtools::install()` (85.9 s). `Built:` changed from 2026-11-14 21:17:03 UTC (the 1.0.0 release build) to 2026-11-16 20:52:24 UTC. The `.jmo` holds 54 entries: the only package under `R/` is raidermetrics, and no development file is inside.
  - The full suite, 14:53:58 to 17:56:04 (182.1 min): **PASS**, 264 items, 4,531 of 4,531 checks.
  - No screenshot failure, revert, lost change or page error. 1,678 option changes were paced; the 2 without a request are the known refused text variables (ols item 9 step 4, fracreg item 10 step 7; CLAUDE.md and PANEL_SPEC call the second "item 7", but `uitest/clickthrough_fracreg.yaml` has it under id 10 since `4f0a11a`, 2026-11-01). The suite restored its AppData snapshot byte for byte.
- **28.14.**
  - The build was installed by `jmvtools::install(home = …28.14…)` (90.1 s). `Built:` changed to 2026-11-16 23:57:44 UTC (R 4.6.0). The `.jmo` holds 55 entries: 2.7.41's and `README.md`, which R 4.6 installs.
  - The full suite, 17:59:25 to 21:02:58 (183.6 min): **PASS**, 264 items, 4,531 of 4,531 checks, with the same clean record.
- 264 items and 4,531 checks per series are 1.0.0's counts (RELEASE_1_0_PLAN.md, Section 6, "R7 result").
- **Installed at the end:** the 2.7.41 build of `dev-1.1` at `6470b77` (version 1.0.0), reinstalled after the 28.14 run. `Built:` is 2026-11-17 03:04:05 UTC, and its listing equals the first 2.7.41 build's. The two series share one modules folder, so both open this build. Afterwards `git status` was clean.

### 10.6 X4 result

**Effects and tests through the record** (2026-11-16 and 2026-11-17, from `dev-1.1` at `dc097d3`; estimator side only, no change to `jamovi/`, any `.yaml` or `.b.R` file). The new arguments reach every `*_fit()`: `modelTerms`, `transforms`, `cme`, `cmeDiff`, `turningPoints`, `termTests` and `varTests`, and in Linear and Panel Regression `ame`, `mem` and `predMargins`; in the Tobit family `predMargins`. Every default gives 1.0.0's behavior. `R/terms_effects.R` holds the shared machinery (Sections 3.2 to 3.9): the counterfactual designs built from the record, AMEs, MEMs, predictive margins, discrete changes and their differences, conditional effects at the moderator's values, turning points and the term and variable tests, each with its delta-method variance. An effect whose counterfactual rows fall in an empty cell (a recomputed column that is `cell_empty` or collinear) is blank, with `effect_not_identified` (X1-I).

**Against the references** (CONVENTIONS 7's decision rule, `tmc_compare()` of `validation/terms_compare_lib.R`, against Stata and R, every SE type and weights, the edge blocks; no test skips):

| Pipeline, analysis | Test file (new) | Values compared | Failures | Largest rel. diff. | `effect_not_identified` blanks = Stata's not-estimable flags |
|---|---|---|---|---|---|
| 76 Binary | `test-binreg-terms.R` | 132,880 | 0 | 2.64e-9 | 12 = 12 |
| 79 Fractional | `test-fracreg-terms.R` | 132,880 | 0 | 2.29e-7 | 12 = 12 |
| 80 Poisson, NB2 | `test-countreg-terms.R` | 142,078 | 0 | 1.36e-9 | 12 = 12 |
| 81 ZIP, ZINB | `test-countreg-zi-terms.R` | 159,058 | 0 | 2.16e-9 | 12 = 12 |
| 82 Tobit, truncated | `test-limreg-terms.R` | 229,784 | 0 | 3.25e-8 | no `est_` blocks |
| 83 Interval | `test-intreg-terms.R` | 117,996 | 0 | 6.27e-9 | no `est_` blocks |
| 77 Ordered | `test-ordreg-terms.R` | 350,224 | 0 | 1.1e-8 | 48 = 48 |
| 78 Multinomial | `test-mnreg-terms.R` | 474,240 | 0 | 3.78e-9 | 36 = 36 |
| 75 Linear | `test-ols-terms.R` | 67,192 | 0 | 6.66e-9 | 6 = 6 |
| 84 Panel | `test-panelreg-terms.R` | 28,752 | 0 | 1.97e-9 | — |

Also new: `helper-terms.R` (the readers and parity helpers) and `test-terms-effects.R` (the machinery alone). **Not compared, each for its reason:** pipeline 81's `tvar` rows of x2 and f1 for the count equation only (X1-I took both equations; `tvar_both` is compared); 77's and 78's `tp_x6` (decision 10: no turning points in ordered and multinomial models); and under first differences pipeline 84's `ame`, `mem`, `mem_at`, `mod_x2`, `mod_z` and `cme`/`dif` blocks, which average over the differenced rows only, not over every row that enters a difference (Section 4; `ame_all` and `mem_all` are compared; T20's FD AME likewise). **First differences in pipeline 85** (the owner's X4 decision 3, checked 2026-11-17): both references, `r_terms_transform.rds` and `stata_terms_transform.dta`, hold first differences' `ame`, `mem`, `cme_income_x1`, `dif_income_x1`, `cme_x1_income`, `dif_x1_income` and `mod_income` for fd_model, fd_cluster and fd_pw, averaged over every row that enters a difference (`fdfit`'s `fdr` sample in the do-file, the `ent` rows in `85b_r_transform.R`). X5 compares them, so first differences' conditional effects, differences and moderator values have references under Section 4's rule.

**The ±Inf rule, the Poisson Notice and CONVENTIONS 4** (Section 5): an infinite value in any variable is treated as missing with `infinite_as_missing` (`R/ols_design.R`'s `prep_sample()`, the panel's time in `R/panelreg_fit.R`); interval bounds follow OD-4 (b) (`interval_bound_infinite`, `R/limreg_checks.R`); `tests/testthat/test-terms-guards.R` (new) checks every variable kind. Six existing expectations of `non_finite` became the INFO (`test-countreg-edge.R`, `test-edge-pweights.R`, `test-fracreg-headless.R`, `test-limreg-interval-headless.R`, `test-ordreg-misc.R`, `test-panelreg-headless.R`). The Poisson Notice has its new wording in `R/countreg_layer.R`, `COUNT_SPEC.md` and `test-countreg-headless.R`; poissonreg item 11 takes it from the source, so no `uitest/` file changes. CONVENTIONS 4's bullet and its CONVENTIONS 9 row were written.

**The owner's decisions on the X4 stop** (2026-11-17):
1. Option A for 74b (below).
2. (a) A user-entered log-moderator value at or below 0 is dropped with `moderator_value_dropped` (data `user = TRUE`). (b) `var_tests_both_equations` takes Section 3.9's wording (Section 7.3, with an alternative for Stop 2). (c) `limreg_fit()`'s `predMargins`, off by default; X6 carries it to syntax mode (standing rule 10).
3. Pipeline 85's first-differences blocks, above.

**The second invariance layer:**
1. **74b on a third capture** (07:30 to 08:54, 84.2 min, every piece exit 0; the X2 capture read only). The tests were the 76 files of X2's capture: 74b's inverted filter now leaves out every terms file (`test-terms-*.R`, `test-*-terms.R`), X3's `test-terms-invariance.R` among them. They gave 1,210 tests, 82,601 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips (55.7 min). The 5 expectations fewer than X3's 82,606 are the changed Inf tests (`expect_reject()` counts 2: `test-countreg-edge.R` 3 → 1 in each of its 2 model loops, `test-ordreg-misc.R` 2 → 1). Then the 16 scripts (04 and 11 in full) and the 11 item files of `expected.R`; stderr empty except 34's and 35b's VGAM warnings, byte-identical to X3's.
   - The first comparison stopped (08:58): every X2 key matched, but 10 keys were only in the third capture, with 18 more calls (`prep_design` +7, `panelreg_demean` +5, `panelreg_unit_means` +5, `ordreg_vary_keys` +1 on an existing key). All came from the six tests changed under Section 5.1: 1.0.0 rejected their inputs before the design step, and X4 fits them.
   - **The owner's decision A:** such a key passes when every call of it was made in one of those test cases and 1.0.0's own function (the `release-1.0.0` tree exported with `git archive`, `RM_CAPTURE_RELEASE`), called on its captured inputs, returns a value `identical()` to the captured one; any other unmatched key in either capture stops the work. The calls of those cases are counted apart, with none of X2's missing there. 74b's compare mode was extended so.
   - **The comparison, rerun on the same capture** (79.6 s): 34,590 events from 42 processes; 17,884 calls (X2 17,866). Keys: 5,284 in X2's capture and 5,301 in the third: 5,272 the same key, 17 rehashed direct `prep_design()` calls, 2 GROWABLE pairs, and 10 new keys in the Section 5.1 cases (`prep_design` 6, `panelreg_demean` 2, `panelreg_unit_means` 2), each `identical()` to 1.0.0's function on its inputs. Unmatched: 0 in either capture. All 5,284 X2 keys matched; 5,291 of 5,291 matched keys `identical()`. Calls in the Section 5.1 cases: X2 17, third 35, none of X2's missing; every other source and function has the same count. **RESULT: no difference.** X4 changed no design.
2. **`validation/74c_compare_results.R`** (new). `release-1.0.0` is exported with `git archive` into the work folder, and each version's `*_fit()` runs in its own R process with `pkgload::load_all()`, on a grid of 115 cases:
   - each analysis on its bundled data set, read as jamovi passes it;
   - every SE type, unweighted and weighted;
   - every link, distribution, exposure and zero inflation, the generalized ordered model and the multinomial probit;
   - every panel estimator on both panels, with time effects, Mundlak and Hausman;
   - Multinomial with every table on, and the Tobit family with every statistic.

   The return values are compared element by element: `identical()` for everything but the margin elements (`ame`, `mem`, `mem_at`, `pred_margins`, `pred_probs`, their three vcov matrices, and the Tobit family's `margins`), which pass within the R3 class number by number with every other column `identical()`. Result (92.7 s): 115 cases with the same status in both versions (112 fits; 3 rejected in both, ZINB unweighted, `inflation_not_identified`); 3,464 elements, 2,546 `identical()`, 918 in the R3 class, **0 outside**:

   | Analysis | Cases | Identical | R3 | Largest absolute difference in R3 |
   |---|---|---|---|---|
   | Linear | 6 | 36 | 0 | — |
   | Binary | 12 | 235 | 89 | 1.8e-15 |
   | Fractional | 10 | 196 | 76 | 3.6e-15 |
   | Poisson, NB2 | 12 | 298 | 110 | 7.1e-15 |
   | ZIP, ZINB | 8 | 106 | 28 | 2.7e-15 |
   | Ordered, proportional odds | 10 | 287 | 103 | 1.6e-14 |
   | Ordered, generalized | 4 | 135 | 45 | 1.1e-14 |
   | Multinomial | 7 | 196 | 59 | 3.6e-15 |
   | Tobit | 6 | 308 | 166 | 1.6e-14 |
   | Truncated | 5 | 206 | 106 | 6.4e-14 |
   | Interval | 5 | 273 | 136 | 1.4e-14 |
   | Panel | 30 | 270 | 0 | — |

   The elements in the class are the AME and MEM columns (estimate, SE, statistic, p, bounds) and their vcov matrices, and the Tobit family's margins on every scale. `pred_margins`, `pred_probs` and `mem_at` are `identical()` throughout.
3. **The existing tests:** no expectation needed the R3 tolerance. Every existing test file passed unchanged in each part's suite, except Part 4's six Inf expectations and the Notice's copy.
4. **The pipelines that load the package,** rerun in full into scratch folders, pinned: 04 (15.4 s) and 11 (8.8 s), indicator and summary files byte-identical to the committed ones; 27 (15.8 s), byte-identical except 2 cells of its `value` column, each the relative difference between the module's AMEs and `avg_slopes()`, a statistic of the margins. Row 24 (binary) moved from 5.60386654441895e-10 to 5.60386782641976e-10 and row 37 (ordered) from 6.1510176699952e-09 to 6.15101751891906e-09: changes of 1.3e-16 and 1.5e-16, within the R3 class. The README text of both rows is unchanged. `git status` afterwards showed only this part's two validation scripts.

**The suites** (pinned; nothing edited during a run; the 8 known skips each time; 0 failed, 0 errors):
- Part 1: 39.2 min, 1,283 tests, 83,625 expectations.
- Part 2: 47.9 min, 1,409 tests, 85,017 expectations.
- Part 3: 48.0 min, 1,438 tests, 85,248 expectations.
- Part 4: 48.2 min, 1,443 tests, 85,298 expectations, 0 warnings. Its first run had 6 warnings, from the recycling in `test-terms-guards.R`'s helper, fixed before the rerun.
- Part 5: 58.7 min, 1,443 tests, 85,298 expectations, 0 warnings, stderr empty. It is the Part 4 suite run again after this part's validation scripts and documents; it ran slower, as the third capture did (every piece 25 to 40 % slower than at X3 on the same machine), for a reason not investigated.

The new test files add about 9 minutes, the multinomial file 220 s and zero inflation 110 s.

**New message codes, for Stop 2** (the estimators return codes and data; the layer's text is X6's): `effect_not_identified` (its empty-cell wording proposed), `moderator_value_dropped` (the user value's wording proposed), `moderator_extrapolates`, `cme_unused`, `turning_point_none`, `turning_point_depends`, `turning_point_outside` and `turning_point_units_blank` (proposed), `turning_point_not_monotone`, `term_test_unavailable`, `ratio_product`, `var_tests_both_equations` (Section 3.9's wording, an alternative proposed), `panel_no_levels`, `infinite_as_missing`, `interval_bound_infinite`, `vary_term`, and the reworded Poisson `dep_not_integer`. Their wordings are in Sections 7.2 and 7.3.

**Left to later phases:** log and IHS outcomes (Sections 3.10 and 3.11) to X5; 1.0.0's helpers that no analysis calls now (`binreg_effects()` and the others replaced by `R/terms_effects.R`) stay in `R/` for X7 to remove or keep.

### 10.7 X5 result

**The owner's decision X5-A** (2026-11-17) is recorded in Section 15: the IHS outcome and IHS covariates stay as specified, the units check stays (the outcome divided by 100), and the X9 README gives guidance for outcomes with zeros and with negative values (Section 14.1, X9).

**Part 1: transformed covariates and the log outcome** (commit `a2596dd`).
- **Pipeline 85's covariate blocks** (spec `tr`), in every family, through X4's machinery, in the new `tests/testthat/test-terms-transform.R`:
  - the model x1, f1, ln(income), asinh(wealth), ln(hours), ln(income) × x1, asinh(wealth)² and ln(hours)², every SE type and weights;
  - coefficients and their variance, the fit, the ratios;
  - the AME (x1 and f1's levels; income, wealth and hours each per unit of itself, the chain rule), the MEM (a transformed covariate at the transformation of its mean), the predictive margins;
  - conditional effects of income at x1's values and of x1 at income's (a log moderator at $\ln(\bar u \pm s_u)$), their differences, income's moderator values;
  - the turning points of wealth and hours on the term's scale and in units of x, with T27 (binary probit `pw_robust`, $\tau = 905$: the cells in units of x blank, `turning_point_units_blank`);
  - the tests of each term and each variable.
  - **One X4 fault, fixed:** the tests of each variable covered only the variables of a declared term (X4's choice 5). Section 3.9 ("its main effect and every column whose record contains it") and 85's references test every variable of the model, f1 with its main effect alone among them. `te_var_sets()` now takes every variable of the model. No existing expectation changed: in 75 to 84 every tested variable is in a declared term.
- **The log outcome** (Section 3.10): `depTransform` (`"none"`, the default and 1.0.0's behavior, `"log"`, `"ihs"`) reaches `ols_fit()` and `panelreg_fit()`. The outcome is transformed on the rows used, before every estimator's step. `R/terms_outcome.R` (new) builds the Percentage Effects table (`percent_effects`, with its variance):
  - a covariate in levels or an IHS covariate: 100 × its AME per unit of x (`approx_pct`);
  - a log covariate: its elasticity (`elasticity`), the average over the rows of $x_i d_{iv}$, which is the coefficient when it enters only as ln x;
  - a factor level: the average of $100(e^{\Delta_i} - 1)$ with its analytic delta-method SE (`exact_pct`; OD-11). The test also checks that this equals $100(e^b - 1)$, with SE $100\,e^b\,\text{SE}(b)$, without interactions.
  - The rejection `log_domain_outcome` (variable, n), the INFO `log_outcome_mean`. Predictions and margins stay on the log scale; no smearing (decision 6).
- The suite (pinned, 63.9 min): 1,454 tests, 85,855 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips.

**Part 2: the IHS outcome** (Section 3.11 and Section 4's panel rows).
- **The Elasticities table** (`elasticities`, with its variance), at the means, from the MEM items: a covariate's $\delta_v \bar x_v \sqrt{\bar y^2 + 1}/\bar y$ with $\delta_v$ per unit of x. By the chain rule that is the paper's equation (7) for a covariate in levels, its equation (16) for an IHS covariate, and the same rule for a log one. A factor level's $100[\sinh(\operatorname{asinh}\bar y + \Delta)/\bar y - 1]$ (X1-B). Delta-method SEs with $\bar y$ and $\bar x$ fixed.
- **The units check** (`units_check`): the model refitted to $\operatorname{asinh}(y/100)$ through the same function, on the same rows with the same options. For each row it gives e1, e100 and the change, in percent, or absolute when $|e_1| < 10^{-8}$. Material when the change exceeds 10 or the sign changes, with the WARNING `ihs_units` (data: the largest percent change, the rows whose sign changed). A refit that fails leaves only the table blank, with `units_check_unavailable` (standing rule 9). The INFO `ihs_outcome_poisson`.
- **The panel:** percentage effects, elasticities and the units check on every estimator, over the rows the other effects use (first differences: every row that enters a difference). Pipeline 85 holds the panel's units check too.

**Pipeline 85, compared in full** (both references, CONVENTIONS 7's decision rule; `x_` blocks are cross-checks and are excluded as in X4):

| Part, spec | Block group | Values | Failures | Largest rel. diff. |
|---|---|---|---|---|
| A, `tr` | coefficients, fit, ratios | 64,840 | 0 | 5.5e-10 |
| A, `tr` | AME | 16,776 | 0 | 5.3e-8 |
| A, `tr` | MEM | 27,960 | 0 | 5.1e-8 |
| A, `tr` | predictive margins | 9,660 | 0 | 4.4e-10 |
| A, `tr` | conditional effects, differences, moderator values | 31,398 | 0 | 6.2e-8 |
| A, `tr` | turning points | 2,148 | 0 | 1.4e-8 |
| A, `tr` | tests | 8,702 | 0 | 1.5e-9 |
| B, `logy` | coefficients, fit | 6,026 | 0 | 1.2e-10 |
| B, `logy` | percentage effects | 1,044 | 0 | 3.2e-8 |
| B, `ihsy` | coefficients, fit | 6,026 | 0 | 7.9e-11 |
| B, `ihsy` | elasticities | 2,268 | 0 | 3.9e-9 |
| B, `ihsy` | units check | 756 | 0 | 3.6e-12 |
| B, `ihsy100` | coefficients, fit | 6,026 | 0 | 4.8e-11 |
| B, `ihsy100` | elasticities | 2,268 | 0 | 1.8e-9 |
| **All** | | **185,898** (92,949 per reference) | **0** | **6.2e-8** |

**Not compared:** zero inflation's `tvar` row of f1, 30 rows per reference. The references take it in the count equation only, and X1-I takes a variable's test in both equations, as X4 left 81's count-only rows. Every other row of both references is compared.

**Part 3: invariance.**
- `validation/74c_compare_results.R`, unchanged, on the X5 code (95.1 s): the 115 cases with the same status in both versions (112 fits, 3 rejected in both); 3,464 elements, 2,546 `identical()`, 918 within the R3 class, 0 outside. These are X4's counts, and the largest differences per analysis are X4's.
- Script 27, rerun into a scratch folder (14.7 s): byte-identical to X4's rerun, that is, to the committed output except the two margin-derived cells of Section 10.6, within the R3 class.
- No existing expectation changed in X5.
- The suite (pinned, nothing edited during it, 64.3 min): 1,456 tests, 86,078 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips (standing rule 5). Part 1's and Part 2's suites took 63.9 and 64.3 min against X4's last 58.7: the new file adds about 2 minutes, and the rest is the slower running this machine showed through X4's last day.

**New message codes, for Stop 2** (codes and data; the text is X6's, drafted in Section 7):
- `log_domain_outcome` (rejection; variable, n);
- `log_outcome_mean` (INFO);
- `ihs_outcome_poisson` (INFO);
- `ihs_units` (WARNING; max_change, sign_change);
- `units_check_unavailable` (footnote);
- `effect_not_identified` with the blocks `percent_effects` and `elasticities`;
- `bad_argument` for `depTransform`.

**Left to later phases:**
- X6: the jamovi layer, `depTransform` in syntax mode (standing rule 10), the tables' kinds as labels.
- X7: an IHS outcome whose weighted mean is 0, where the elasticities are not defined; the edge rows.
- X9: the README (X5-A).

### 10.8 X6 result

**The jamovi layer of 1.1.0 in all eleven analyses,** 2026-11-17, from `8e0d5c4`. Six commits; the full suite ran once, on the code of the last (`1624ee7`; the last commit changes this specification only).

**Part 0: the suite in parallel** (commit `edcebfa`).
- **The mechanism** (testthat 3.3.2, `vignette("parallel")`): `Config/testthat/parallel: true` in `DESCRIPTION`. The number of workers is `getOption("Ncpus")`, else `TESTTHAT_CPUS`, else 2. `Config/testthat/start-first` names the files started first, by their names without `test-` and `.R`. Each worker runs `load_all()` (`load_package = "source"`), then the helpers and `setup.R`; its state persists across the files it runs.
- **The audit** of every test file and helper found nothing unsafe across processes:
  - every file written goes under `tempfile()`;
  - no `options()` or `Sys.setenv()` is left set (`withr::local_libpaths()` restores);
  - every `set.seed()` comes before its own draws;
  - the helpers' caches are per worker, in memory;
  - the temporary libraries of `test-syntax-roundtrip.R` and `test-load-path.R` read the source only;
  - `setup.R` checks jmvcore only.
- **BLAS:** R 4.5.3's reference `Rblas.dll` (203,776 bytes, single-threaded); `La_library()` is internal. Nothing to set.
- **The workers:** 16 (`TESTTHAT_CPUS=16`), one per performance thread. The main `Rterm.exe` is pinned (`0xFFFF`, High). The workers inherit the affinity (65535) but not the priority class (Normal), so their priority is set to High by hand after the start (`Get-CimInstance Win32_Process`, by parent process).
- **The run on `8e0d5c4` with these settings** reproduces X5's serial baseline exactly: 1,456 tests, 86,078 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips. Wall time 24.4 min, against 64.3 min serially. Peak working set 5,237 MB for the main process and the workers together (292 MB main; per worker 290 to 537 MB, median 360). stderr holds only testthat's own line, "Starting 16 test processes."
- **Per-file times are not available from a parallel run.** The results' `real` column holds only the main process's share: it summed to 0.4 min in Part 0 and to 0.3 min in Part 4, against 24.4 and 21.8 min of wall time. So the ten slowest files and the floor could not be read from it. **Inferred, not measured:** the edge matrix (`test-edge-matrix.R`, about 16 min serially at R3 of 1.0.0) likely sets the floor. It is started first.
- `start-first`: edge-matrix, mnreg-edge, mnreg-probit, mnreg-terms, mnreg-headless, countreg-zi-terms, mnreg-ondemand, terms-transform, ordreg-terms. No file was split (the X6 prompt).

**Part 1: the squares probe** (OD-16 (b); 14:28 to about 15:20, no commit).
- **The probe module** was a module of its own (`x6probe`, built in the work folder, jus 3.0): a supplier with `higherOrders: true`, `modelTerms` as Terms, and `transforms` as an Array of Group. It was installed, run and uninstalled in each series.
- **Both series gave the same results:**
  - Interaction alone is disabled at power 2.
  - Main Effects gives `c("x1", "x1")`, the plain arrow `c("x2", "x2")`, and drag-and-drop `c("w", "w")`.
  - Interaction of x at power 2 with z gives `c("x", "x", "z")`, a three-variable term, which the engine rejects with `bad_argument` (decision 1, Section 10.4).
  - A square displays as x² (`x<sup> 2</sup>`), the same after saving and reopening.
  - A transformation row whose function the JavaScript left empty arrives as NULL, and the panel shows None. Log arrives as `"log"` and survives saving and reopening.
  - Renaming x1 to x1r carries over to the terms and the transformation rows. Deleting x2 gives jamovi's "Argument 'covs' contains 'x2' which is not present in the dataset", as for main effects (T11).
- **The branch: the power box.** It passes all four checks in both series. `squares` is not used (Section 6.1).
- 28.14 needed a runner of its own: X3's 2.7.41 build of raidermetrics does not load in 28.14, so the driver never saw the Econometrics menu.
- The session stayed on the console throughout (357 rows). `%APPDATA%\jamovi` was restored identical (1,757 files), and `x6probe` was removed from `modules`. The installed raidermetrics was untouched: `Built:` read 2026-11-17 03:04:05 UTC before and after.

**Part 2: the layer.**
- **Shared pieces:**
  - `R/terms_layer.R` (new) holds the options read into the `*_fit()` arguments, the rows `.init()` builds from the engine (`terms_rows()`, so they also build on zero rows), the new tables and their footnotes, and the 1.1.0 Notice and rejection texts.
  - `layer_reject_message()` falls through to `tl_reject_message()`.
  - `jamovi/js/terms_helper.js` (new) keeps the Model Builder's supplier, the terms of a removed variable, new variables as main effects, the transformation rows and the conditional effects' variables in step with Covariates and Factors (OD-16 (a)). Each analysis has a thin `jamovi/js/<analysis>.js`; `ordreg.js` runs the shared handlers, then refills Vary across thresholds. The compiler browserifies `require('./terms_helper')` into each file (jamovi-compiler 0.3.5).
  - `rejectInf: false` is set on every Variable and Variables option of all eleven `.a.yaml` files (`test-terms-guards.R`), and every analysis's `version` is 1.1.0.
  - Syntax mode writes neither `modelTerms` nor `transforms` for a main-effects model with every row None, so its syntax is 1.0.0's (standing rule 10).
- **Linear and Panel Regression** (commit `dad0746`):
  - Section 6.1's options: `depTransform`, `ame`, `mem` and `predMargins`, the Model Builder, the transformations, `cme`, `cmeFocal`, `cmeModerator`, `cmeValues`, `cmeDiff`, `turningPoints`, `termTests` and `varTests`.
  - Section 6.3's tables: AME, MEM and Predictive Margins (`panel_no_levels` under first differences), Conditional Marginal Effects, Differences Between Conditional Effects, Turning Points, Tests of Model Terms, Tests of Each Variable, Percentage Effects, Elasticities and Units Check.
  - The footnotes of Section 6.3 and the Notices of Section 7.
- **Binary, Fractional, Poisson and Negative Binomial Regression** (commit `ee04b25`): the same options and the effect and test tables. With zero inflation, terms are in the count equation only (decision 5), and Tests of Each Variable carries `var_tests_both_equations`. A ratio table with products carries `ratio_product`.
- **Ordered and Multinomial Regression** (commit `cc5dc4f`):
  - Ordered Regression keeps its user order in every table, the new ones included.
  - The conditional effects carry an Outcome column with each category's label.
  - Turning Points gives `turning_point_not_monotone` in place of the table.
  - In Multinomial Regression, Tests of Each Predictor Across Outcomes carries the term tests (OD-1). Tests of Each Variable is new; a test that cannot be computed gets its footnote in that table.
- **Tobit, Truncated and Interval Regression** (commit `cc5dc4f`):
  - Conditional effects, their differences and Predictive Margins (new here, X4 decision 2 (c)) are one table each, with a Scale column naming the statistic: for example `E(ycens*)`, `E(ycens | 0 < ycens < 4)` or `Pr(ytr* > 0)`, the marginal-effects tables' titles (the owner, X6 decision 2 (b)).
  - Their rows are the ticked statistics (`limreg_fit(marginStats = ticked)`), so the statistic checkboxes, and in Interval Regression the margins' limits, are in their `clearWith`.
  - Predictive Margins with no statistic ticked is hidden, with an INFO Notice.
- **The owner's X6 decisions** (2026-11-17), on the stop of 16:54:
  1. (A): `test-limreg-interval-headless.R`'s clearWith check leaves the three new tables out of its loop and checks positively that their `clearWith` lists the outcome, the terms, the statistic checkboxes, the margins' limits and their own options, but not `meType`, `ci`, `boundSummary` or `scale`. It is unchanged for every 1.0.0 table. `test-limreg-headless.R` gains the same check for Tobit and Truncated Regression.
  2. (a) `cme_value_unreadable` (Section 7.2), naming the first entry that is not a finite number; (b) accepted; (c) accepted (below).
- **Existing expectations changed:** the clearWith check of decision 1, at the owner's decision. Also one X6 expectation of its own (`test-terms-headless.R`, the Linear Regression rejections, committed in `dad0746`): `"1, two"` gave the general "The model could not be estimated." and now gives `cme_value_unreadable`'s text. The search for the old behavior (`argument = "cmeValues"`, `"1, two"`) over `R/`, `tests/`, `uitest/`, `validation/`, the README and the specifications found only that line.
- **New tests:**
  - in `test-terms-headless.R`, per analysis: the tables, rows, footnotes, Notices and rejections word for word, and the moderator-value rejection;
  - in `test-terms-guards.R`, `rejectInf: false` across the `.a.yaml` files;
  - `.init()` on zero rows with terms, in every analysis;
  - a 1.1.0 case per analysis in `helper-syntax-roundtrip.R`, with every new option, user moderator values, IHS and log covariates, an IHS outcome, and the Tobit family's `predMargins`;
  - the clearWith checks above.
- **The README (Section 8; X6 decision 2 (c))** (commit `1624ee7`):
  - Each "… in R" section gains a block under its own markers (`r-equivalent-<x>-terms`), run after the section's block with its settings. It holds an interaction (`x1 * x2`; `x1 * f1` in Binary and Count Regression; `income_k * educ_yrs` under fixed effects, with moderator values 12 and 16) with its AME and conditional effects, and an IHS covariate with its AME. Both use the chain rule by hand and the delta method (the gradient by central differences outside Linear and Panel Regression).
  - The zero-inflated example's transformation is `asinh(x2)`, in the count equation only, so its effect adds the inflation equation's part. With `asinh(x1)` the weighted negative binomial model has no maximum: the analysis's ridge search finds the log likelihood 0.027 higher with f1 High income's inflation coefficient at +40 (1.0.0's rule, COUNT_SPEC Z1, step 6). The block's own Newton run stops at the interior local maximum.
  - `tests/testthat/helper-readme-terms.R` (new), and one test in each of the ten `test-*-r-equivalent.R` files, cover every SE and weight case under the decision rule. In the prototypes the largest relative difference was 2.6e-8 (Truncated, clustered, a conditional effect).

**Messages.** Section 7 holds the codes and their texts, with its Stop 2 marks. X6 added `cme_value_unreadable` (7.2), the Differences footnote's prediction words and the Tobit family's Predictive Margins Notice (7.3), each proposed for the owner at Stop 2. **X6's other new wordings,** all proposed for the owner at Stop 2:
- **Kind labels:** "Approximate % per unit", "Exact %", "Elasticity", "% change from the mean"; turning points "Maximum", "Minimum".
- **Row footnotes:**
  - "Not identified: computing it would set rows into a combination of levels with no observations, or would move a variable that does not vary within units. Left blank." (`effect_not_identified`, per row);
  - "Omitted: no rows used have this combination of levels." (`cell_empty`, per row);

    *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W2, W3.
  - "Omitted." (the fallback for an omission reason without a text of its own).
- **Tests that cannot be computed:**
  - "Not available."
  - "Not available: the dependent variable is constant."
  - "Not available: the model fits exactly, so the test is not defined."
  - "Not available: the variance of the tested coefficients is not of full rank."
  - "The likelihood-ratio test is not available: the model without {x} did not converge." (a variable's test; a term's is Section 7.3's `term_test_unavailable`)
- **The tests' type note:** "Likelihood-ratio tests." or "Wald tests with {words}.", with the words "classical standard errors", "robust (HC1) standard errors", "robust (HC3) standard errors", "cluster-robust standard errors", "robust standard errors", "model-based standard errors" or "the selected standard errors".
- **Tests of Each Variable:** "Each row tests a variable's main effect and every term containing it, jointly." (Section 6.3's "{x}'s", made general for one note per table).
- **Conditional effects' note:**
  - "The values entered." for user moderator values;
  - "Its two values." for a binary covariate;
  - "Each level." for a factor;
  - otherwise Section 6.3's default-values sentence.
- **`effect_not_identified`:** "the variables it interacts with" in the panel's sentence (Section 7.3) when no product names the other variable; the single-factor empty-cell form, "No rows used have {f} = {l}, so the margins that set rows into that level are not identified. They are left blank."; and the fallback, "Some margins set rows into a combination of levels that is not identified. They are left blank."

  *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W1.
- **Units check:** "The elasticity is close to 0, so the change is the difference itself, not a percentage."
- **Titles:**
  - tables: Conditional Marginal Effects, Differences Between Conditional Effects, Turning Points, Tests of Model Terms, Tests of Each Variable, Predictive Margins, Percentage Effects, Elasticities, Units Check;
  - columns: Effect of, At, Difference, Kind, Turning point, In units of x, Scale, Outcome, Predicted value, As given, In hundreds, Change (%);
  - options: Model Terms, Transformations (None, Log, IHS), Outcome transformation, Conditional marginal effects, Focal variable, Moderator, Moderator values, Differences between them, Turning points, Tests of each term, Tests of each variable with all its terms.

**Part 3: the build in 2.7.41** (jamovi closed; `%APPDATA%\jamovi` snapshotted outside `modules` first).
- `jmvtools::install()` took 85.6 s and wrote `raidermetrics_1.0.0.jmo` (3,677,168 bytes; `DESCRIPTION` stays at 1.0.0 until release step 1). The full output has no error. Its only warning is the known `DeprecationWarning` of jamovi's own server.
- `Built:` moved from 2026-11-17 03:04:05 UTC to 2026-11-18 01:07:32 UTC (hard rule 2).
- **The `.jmo`** holds 54 entries (hard rule 7):
  - raidermetrics is the only package under `R/` (`DESCRIPTION`, `LICENSE`, `NEWS.md`, `NAMESPACE`, `Meta/`, the lazy-load database, `data/`'s ten `.omv` files);
  - `ui/` holds the eleven analyses' JavaScript with the shared helper bundled, plus `jamovi.yaml` and `jamovi-full.yaml`;
  - no development-only file is inside (no `uitest/`, `validation/`, `tests/`, `x6_work`, specification or `.claude`).
- The restore was `"identical": true` over 1,757 files, none written back and none removed; `modulesChanged` lists only the install's own files.
- No UI suite in X6. The 28.14 build is X8's.

**Part 4: the final checks.**
- **74c** (`validation/74c_compare_results.R`, unchanged, on the final code; 79.5 s): 115 cases, 2,546 elements `identical()`, 918 within the R3 class, 0 outside. These are X4's and X5's counts, with the same largest differences per analysis.
- **Script 27,** rerun into a scratch folder (12.7 s, stderr empty), is byte-identical to X5's rerun (SHA-256 `48E18887…`). That is the committed output except the two margin-derived cells of Section 10.6, within the R3 class.
- **The suite** (parallel, 16 workers, pinned, High, nothing edited during it; 19:12:01 to 19:33:50, wall 21.8 min) on `1624ee7`: 1,486 tests, 89,687 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips (standing rule 5). stderr holds only testthat's line.

**The commits and their runs** (one full suite per phase, on the last code):

| Commit | Content | Run |
|---|---|---|
| `edcebfa` | the suite in parallel | the full suite, parallel (Part 0) |
| `dad0746` | shared pieces; Linear, Panel | targeted: ols, panelreg, layer, messages, ascii, load-path, init-zero, syntax-roundtrip, headless, edge-matrix (248 tests, 0 failed); 74c; 27 |
| `ee04b25` | Binary, Fractional, Poisson, Negative Binomial | targeted: binreg, fracreg, countreg, poissonreg, nbreg, edge-matrix, terms-headless, init-zero, syntax-roundtrip, messages, headless, layer, load-path, ascii (641 tests, 31,863 expectations, 0 failed, 4 known skips); 74c; 27 |
| `cc5dc4f` | Ordered, Multinomial, Tobit, Truncated, Interval; the owner's X6 decisions | targeted: terms-headless, terms-guards, ordreg, mnreg, limreg, tobit, truncated, intreg, edge-matrix, ascii, init-zero, syntax-roundtrip, messages, headless, layer, load-path (631 tests, 50,414 expectations, 0 failed, 4 known skips); 74c; 27 |
| `1624ee7` | the README's examples | targeted: the ten `*-r-equivalent.R` files (28 tests, 13,244 expectations; the zero-inflated file again after its change, 3 tests, 608 expectations; 0 failed); then 74c, 27 and the full suite (Part 4) |
| this commit | Section 10.8, the status line, Section 6.1's `squares` row | documentation only |

**Left to later phases:**
- X7: the edge rows; an IHS outcome with a weighted mean of 0. Per-file test times, if wanted, need a run that records each file's start and end.
- X8: the click-through items for the new controls and tables, the 28.14 build.
- Stop 2: the wordings above.


### 10.9 X7 result

**Hardening, then Stop 2** (2026-11-17, from `dev-1.1` at `a729d0c`). Five commits. The full suite ran once, on the code of the last (standing rule 12, added in Part 0).

**Part 0: CLAUDE.md** (commit `d327bc9`, the owner's amendment, word for word):
- standing rules 11 (no parallel agents for phase work) and 12 (one full suite per phase);
- "Common commands": the suite runs in parallel;
- release step 2: the parallel suite's counts;
- "Version 1.1.0", Stops: Stop 2 is one batched stop.

**Part 1: the edge rows** (commit `c876a82`; Section 12 gives each row's outcome as found).
- **The cells.** `em_terms_cases()` in `tests/testthat/helper-edge-matrix.R` runs T01 to T28: Section 12's 27 rows, with T08 and T11 each split in two, and T28, X7's own (an IHS outcome whose mean is 0, left to X7 by Sections 10.7 and 10.8). They run in all 18 columns and both runs: **800 cells** (RESULT 655, REJECT 145, none ERROR, WARNING or EMPTY), and every check passes.
- **What each cell records:**
  - the R3 outcome and the rejection code;
  - the codes of the analysis's own fit's notes. `em_tcall()` wraps the eight `*_fit()` functions to record the outermost fit, so an auxiliary refit is not recorded;
  - its check (`em_check_t()`).
- **The checks:**
  - **T03:** in the ten columns whose references carry Stata's estimability flags (pipelines 75 to 81), the row runs the references' own `t03` setting, and the blank AMEs and predictive margins equal the flags. In the other eight it runs the column's data with a second factor whose cell with the factor's third level is empty, and the blanks follow the same pattern.
  - **T04:** one finite discrete change per non-reference level of the focal factor, level of the moderator, and outcome or statistic.
  - **T05:** 49 identified product columns.
  - **T06:** `em_check()`'s rescaling check against the same model unscaled.
  - **T07:** the exactly collinear product omitted, the nearly collinear one estimated.
  - **T11a:** the same numbers under new names.
  - **T12:** the same numbers as the complete rows.
  - **T13 and T14:** the same numbers with each infinite value missing.
  - **T21:** the moderator's own AME and every conditional effect of it blank.
  - **T22:** the moderator's two values.
  - **T24:** the turning point shown.
  - **T26:** Predictive Margins under fixed effects and none under first differences.
  - **T27:** the turning point on the term's scale, blank in units of x, and outside the data.
- **The files:**
  - Ten new `test-edge-terms-*.R` files: 19 tests, 5,545 expectations.
  - `fixtures/edge_matrix_terms_expected.csv`.
  - `test-edge-matrix.R` and `edge_matrix_expected.csv` are unchanged.
  - Each file run alone (all ten at once, pinned) took 43 s (binary) to 346 s (the multinomial probit's first run).
  - `DESCRIPTION`'s `start-first` gains the four slowest files.
- **Provisional cells, for Stop 2:** 37. X7-F1 (19 cells): T08 where 1.0.0's G15i and G15j reject. X7-F2 (6 cells): T10 as G15h. X7-F3 (12 cells): T28.
- **T05's times**, in one quiet process, the shorter of two runs against 1.0.0's G10 (the 50-level factor without products) in the same column and run:
  - 1.05 to 2.66 times G10;
  - the longest is the multinomial probit, 66.1 s (G10 57.4 s) and 58.5 s clustered (G10 48.6 s);
  - then ZIP and ZINB, 8.6 to 10.3 s; every other column at most 17.0 s.
  - The specification states no numeric limit (X7-F4).

**Part 2: the auxiliary-fit audit** (commit `ae91607`; standing rule 9). `tests/testthat/test-terms-auxfit.R` holds one test per auxiliary fit, 14 in all.

| Auxiliary fit | Where | Forced to fail by |
|---|---|---|
| Binary: the LR tests' restricted fit | `binreg_fit()` | non-convergence; the combination check (separation) rejecting it; a rejection; an error |
| Poisson | `countreg_fit()` | non-convergence; a rejection; an error |
| Negative binomial | `countreg_fit()` | the same, and α at the boundary (ln α ≤ −20) |
| ZIP, ZINB | `countreg_zi_fit()` | the zero-inflated fit not converged or not identified (condition number above 10¹⁴); a rejection or an error in it or in the fit without inflation that starts it |
| Ordered, proportional odds | `ordreg_fit()` | non-convergence; the combination check rejecting it; a rejection; an error |
| Ordered, generalized | `ordreg_fit()` | non-convergence; a rejection; an error |
| Multinomial logit, probit | `mnreg_predictor_tests()` (Tests of Each Predictor's term rows, Tests of Each Variable) | non-convergence; a rejection; an error |
| Tobit, truncated, interval | `limreg_fit()` | non-convergence; a rejection; an error |
| Units check of an IHS outcome | `ols_fit()`, `panelreg_fit()` (five estimators) | a rejection; an error (OLS-type fits do not iterate) |

- **How each is forced.** Only the restricted fit without the product x1 × x2 is made to fail, so the rows that drop the product must be blank with `term_test_unavailable`'s footnote (the term, and the variables x1 and x2), every other row and table and every Notice unchanged, and the analysis shown. A failed units check must leave the Units Check table empty with `units_check_unavailable`'s footnote, the rest unchanged but the `ihs_units` WARNING, which reads the check.
- **Defect X7-D1, fixed.** Non-convergence and every existence rule were already local. A rejection or an R error inside a restricted LR fit took down the whole analysis, in 21 cases:
  - a rejection: Binary, Poisson, NB2, ZIP and ZINB (through the fit without inflation), both ordered models, and Multinomial logit and probit;
  - an R error: all of those, and Tobit, Truncated and Interval.

  The fix counts both as the fit's failure (`te_test_table()` in `R/terms_effects.R`, `mnreg_predictor_tests()` in `R/mnreg_tests.R`), as 1.0.0's N3 does for the Hausman test's fits. With it the audit passes (14 tests, 0 failed). No output changes when no fit fails (74c and script 27 unchanged).

**Part 3: pipeline 86, the coverage Monte Carlo** (commit `52697a3`; Section 9.4). `validation/86_coverage_mc_terms.R`, through `mc_run()`, seed 86100000 + 1000 (k − 1) + r.
- **The designs:** logit and Poisson, each with x1, z and x1 z (a covariate moderator) and with f × x1 (a factor moderator of three levels). Each has five fits: oim, robust, cluster (50 clusters of 10), and weighted with robust and with cluster SEs. Each fit has 500 replications of 500 rows.
- **The items:** the conditional effect of x1 at the moderator's three default values, and the two differences. Each is judged against its true value: the same quantity with the true coefficients, on the replication's rows and weights at the same moderator values.
- **The reference** (`terms_r_lib.R`, independent of the module) agrees on all **50,000 indicators**: 0 disagree, 0 failed fits. The largest relative difference between the two implementations' interval bounds is 3.2e-7, and their moderator values are identical.
- **Nominal coverage** is 0.902 to 0.964 (reported, not required). The lowest are weighted clustered intervals with 50 clusters.
- **Run time:** 80.0 s with the default 8 workers.
- **Determinism:** the full 500 replications were rerun with 3 workers (136.7 s), and the indicator, summary and failure files are byte-identical (indicators SHA-256 `93109cf0…`). Since the full run took about a minute, the whole script was rerun, not a subset. The three files are committed in `validation/output/`, as scripts 54 and 73 commit theirs.

**Part 4: cleanup, timing, the suite** (this commit).
- **The helpers X4 left unused** (X4's choice 12). An analysis of the namespace's call graph from its roots (the exports, the R6 classes' methods, `.onLoad`) found 18 functions unreachable. The searches covered `R/`, `tests/`, `validation/`, `uitest/` and `README.md`.
  - **Removed, 13** (442 lines in five files), with no caller anywhere searched: `binreg_effects`, `binreg_factor_columns`, `binreg_level_rows`, `binreg_predictive_margins`, `countreg_ame`, `countreg_mem`, `countreg_predictive_margins`, `countreg_zi_margins`, `countreg_zi_set_level`, `ordreg_effects`, `ordreg_effects_gen`, `ordreg_predicted_probs`, `ordreg_predicted_probs_gen`. The specifications' mentions of them describe 1.0.0's code and are unchanged.
  - **Kept, 5:**
    - `prep_design()` (X9 decides);
    - `terms_derivative()` (`test-terms-engine.R` calls it);
    - `limreg_margins()` (`validation/exploration/i0_r_intreg.R` calls it), with `limreg_effects()` and `binreg_set_level()`, which it calls.
  - `countreg_margins.R`'s header was reworded.
  - Targeted run: 865 tests, 0 failed, the 8 known skips.
- **The per-file timing runner**, outside the repository (`x7_work\suite_timed.R`). testthat 3.3.2 hands each file to a worker in its task queue's private `schedule()`. The runner wraps that method, in its own process only, to stamp each file's start, end and worker. Nothing in the repository changes.
- **The full suite** (parallel, 16 workers, pinned, every worker at High, with the timing runner; nothing edited during it): 22:45:15 to 23:07:56, wall **22.7 min**: **1,519 tests, 96,432 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8 (four in `test-binreg-parity-stata.R` and four in `test-ordreg-parity-stata.R`, standing rule 5); stderr holds only testthat's line, "Starting 16 test processes." Against X6's 1,486 tests and 89,687 expectations, 33 tests more (the 19 edge-row tests and the 14 audit tests) and 6,745 expectations more. The timing runner recorded all 103 files, on 16 workers.

**The ten slowest files** (each file's wall time inside the parallel run, start to end on its worker; sixteen workers share the sixteen performance threads, so a file runs slower than alone):

| File | Seconds |
|---|---|
| `test-edge-matrix.R` | 1,350.8 |
| `test-mnreg-edge.R` | 557.8 |
| `test-edge-terms-mnreg-probit-1.R` | 548.1 |
| `test-mnreg-probit.R` | 500.6 |
| `test-mnreg-terms.R` | 458.1 |
| `test-edge-terms-zinb.R` | 383.8 |
| `test-edge-terms-mnreg-probit-2.R` | 343.7 |
| `test-ordreg-r-equivalent.R` | 338.4 |
| `test-mnreg-headless.R` | 301.6 |
| `test-edge-terms-zip.R` | 285.8 |

**One file sets the floor.**
- **Measured, no longer inferred (Section 10.8):** `test-edge-matrix.R` ran from the start to 22.6 min, on its own worker, against the suite's 22.7 min.
- **The next busiest worker** carried 11.9 min of files, and the other fourteen 6.8 to 9.6 min.
- **Splitting it** by column, as the new rows are, would bring the suite to about 12 minutes. X7 kept it whole (the prompt); the choice is the owner's at Stop 2 (X7-F6).

**Each commit and its run** (standing rule 12):

| Commit | Content | Run |
|---|---|---|
| `d327bc9` | CLAUDE.md | documentation only |
| `c876a82` | edge rows T01 to T28 | targeted (`edge|headless|^terms-`, 645 tests, 33,921 expectations, 0 failed); 74c; 27 |
| `ae91607` | the auxiliary-fit audit; X7-D1 | targeted (`^terms-|-terms$|mnreg|edge-terms`, 428 tests, 18,028 expectations, 0 failed); 74c; 27 |
| `52697a3` | pipeline 86 | pipeline 86 with 8 and 3 workers; targeted (the hash checks, `test-terms-effects.R`: 9 tests, 0 failed); 74c; 27 |
| this commit | cleanup; Section 10.9; the Stop 2 list | targeted (the analyses whose helpers were removed, the terms and edge-terms files: 865 tests, 48,028 expectations, 0 failed, 8 known skips); 74c; 27; then the full suite |

At every commit, 74c gave 115 cases, 2,546 elements `identical()`, 918 within the R3 class and 0 outside, X4's counts with the same largest differences per analysis. Script 27 was byte-identical to X5's and X6's reruns (SHA-256 `48E18887…`).

**Stop 2.** The list is in `jamovi_dev\reports\2026-11-17_2308_X7-stop2.md`, in two parts:
- every wording the specification marks for the owner (Sections 6.3, 7.2, 7.3 and 10.8, and X1-L), as the layer shows it, with its code, kind, analyses and any alternative proposed: 6 rejections, 18 Notices, 24 footnotes, 4 kinds of label and the titles;
- X7's findings: X7-D1 (fixed), X7-F1 to X7-F7.

X7 changed no wording.

**Left to later phases:**
- the owner's Stop 2 decisions, with their code changes (X7-F3, X7-F7) and the provisional cells' status;
- X9: Sections 11 and 14.1 (X7-F5).

---

### 10.10 X8 result

**The click-through items, in both series** (2026-11-17 to 2026-11-19, from `dev-1.1` at `133e25e`). Five commits. X8 stopped once, on two module defects (2026-11-18, 01:00), and the owner decided them the same morning. The full suite ran once, on the code of the last commit (standing rule 12). No Stata, nothing pushed, and `validation/reference/` unchanged. The version stays 1.0.0 in `DESCRIPTION` and `jamovi/0000.yaml`.

**Part A: the Stop 2 decisions** (commit `2881931`; Section 15, "Stop 2").
- **The wordings,** in `R/terms_layer.R` and `R/mnreg.b.R`:
  - `hierarchy`, `moderator_extrapolates` (one value, several values), `panel_no_levels`, `var_tests_both_equations` and `term_test_unavailable` changed;
  - Tests of Each Variable's footnote changed;
  - `log_domain_outcome` has a one-row form;
  - 1.0.0's multinomial predictor-test text is unchanged.

  Every copy was updated (standing rule 3). The old texts survive only in records: Section 3.9's proposal, Section 10.8's list, and `RELEASE_1_1_PLAN.md`.
- **X7-F3:** `te_outcome_tables()` gives no elasticities and no units check when $\bar y \le 10^{-8}\,\mathrm{SD}(y)$. The new INFO `ihs_mean_not_positive` explains why. SD(y) is Section 3.6's weighted SD on the rows and weights $\bar y$ uses. T28's 12 cells are no longer provisional. X7-F1's 19 cells and X7-F2's 6 keep their mark.
- **X7-F6:** `test-edge-matrix.R` is split into nine files by column. Before and after, there are 18 tests, 7,266 expectations and the 1,208 cells, byte-identical. Multinomial probit's file stays whole, since splitting it by run would change the expectation count.

**Part B: the eleven 1.0.0 files.**
- **The build:** the `release-1.0.0` build (`Built:` 2026-11-14 21:17:03 UTC), installed in 2.7.41 through the compiler's installer.
- **The files:** `legacy_1_0_0_<analysis>.omv`, saved by `uitest/probe.mjs` from each bundled data set with its results computed. They are kept in `jamovi_dev\`, outside the repository, beside `count_070.omv` and `clickthrough_test.omv`.
- **The X8 build** (`Built:` 2026-11-18 06:37:47 UTC) was then installed in their place.

| File | Options besides the model | SHA-256 |
|---|---|---|
| `legacy_1_0_0_ols.omv` | clustered SEs on `cluster_id` | `e1fafa90…` |
| `legacy_1_0_0_binreg.omv` | robust SEs, MEM, classification table | `47cc811b…` |
| `legacy_1_0_0_ordreg.omv` | robust SEs, MEM, predictive margins | `820bb76c…` |
| `legacy_1_0_0_mnreg.omv` | robust SEs, MEM, tests for combining outcomes | `033459fd…` |
| `legacy_1_0_0_fracreg.omv` | model-based SEs, MEM, predictive margins | `c4183f15…` |
| `legacy_1_0_0_poissonreg.omv` | model-based SEs, MEM, observed and predicted frequencies | `48364a0b…` |
| `legacy_1_0_0_nbreg.omv` | robust SEs, MEM, observed and predicted frequencies | `a3c53005…` |
| `legacy_1_0_0_tobitreg.omv` | upper limit 15, robust SEs, E(y) | `d46a1337…` |
| `legacy_1_0_0_truncatedreg.omv` | lower limit 250, robust SEs, E(y*) | `df0c9bc2…` |
| `legacy_1_0_0_intreg.omv` | robust SEs, the margins' limits 0 and 15, E(y) | `2b066590…` |
| `legacy_1_0_0_panelreg.omv` | fixed effects with two-way time effects, the Hausman test, model-based SEs | `06ca9a9a…` |

**The stop: two module defects, found by Linear Regression's item X5,** and the owner's decisions (2026-11-18):
- **D1.** In all eleven analyses, the Focal variable and Moderator boxes refused the model's variables. Each option had `permitted: [numeric, factor]`, and the shared helper's items in "Variables in the model" carry no data type. **Fixed as recommended** (commit `f6fca79`): `permitted` removed from `cmeFocal` and `cmeModerator` in the eleven `.a.yaml` files, headers regenerated. Item X5's second step checks both boxes in every file.
- **D2.** Ticking "Conditional marginal effects" before choosing either variable gave the R error "$ operator is invalid for atomic vectors". **Fixed as recommended** (`f6fca79`): `te_cme_tables()` treats a specification as one specification whenever it has any of the names `focal`, `moderator` or `values`, so the empty one gives the INFO `cme_unused`.
  - Headless: a test in all eleven analyses and `ols_fit()`.
  - UI: item X5's first step, in every file.
- **Why X6 did not see them:** X6 ran no UI items, and the headless tests set the options directly.
- **The widened stop rule,** for the rest of X8 (the owner): "a defect an item finds in the panel's declarations or wiring (YAML, the JavaScript helpers) or in handling an incomplete option state may be fixed within X8 without stopping, when the fix changes no computed result, comes with a headless or UI test, and is followed by a targeted run, 74c and script 27 within their classes." Anything else still stops.

**Fixed under the widened rule** (commit `e6c13d6`). Two panel declarations; no computed result changes:
- **`jamovi/intreg.u.yaml`:** the Model section (the Model Builder and the transformations) came before the variable boxes. X6 had placed it after the panel's first LayoutBox, which in Interval Regression is the "Outcome entered as" dropdown. The runner's main list was then the empty Predictors supplier, and every intreg item failed. The section now follows the variables, as in the other ten panels (Section 6.2). Every intreg item tests it.
- **`jamovi/mnreg.u.yaml`:** X6 had added a second collapse box labelled Tests for "Tests of each variable with all its terms". The checkbox now sits in the existing Tests section, after the tests for combining outcomes (Section 6.2's one Tests section). Item X7 tests it.

**Part C: the items** (commit `bfd0096`; Section 14.4).
- **The runner** (`uitest/lib/jamovi.mjs`, `uitest/run.mjs`):
  - three new actions, `interaction`, `square` (through the power box) and `transform` (a covariate's row of Transformations), each paced and read back by the option guard;
  - `assignFrom()` accepts the arrow label of a box that takes one variable;
  - `arrowFor()` takes the nearest arrow directly left of the box. The count panels' collapsed Zero Inflation arrows lie level with the Focal variable box;
  - `openLibrary()`, when the window already shows the same data set, waits for jamovi's new window, its title and its data. Multinomial item 21's second open raced the old window.
- **The items:** each file gains X1 to X8, and its syntax item a step with an interaction, run in R. Every number comes from the fits `x8_*` through `expected.R`.
  - X1: an interaction from the Model Builder, covariate × covariate, then factor × covariate (Part D);
  - X2: a square through the power box;
  - X3: Log rejected where the data have values at or below 0, then IHS, and the outcome's transformation in Linear and Panel Regression;
  - X4: a main effect removed, giving `hierarchy`;
  - X5: conditional effects, first ticked before the variables (`cme_unused`), then both boxes filled, at the default and at the user's moderator values, with the differences;
  - X6: turning points (Ordered and Multinomial: the Notice);
  - X7: both term-test tables;
  - X8: the 1.0.0 file reopened, with its options and results, the new options at their defaults and the new tables hidden.
- **Two item details:**
  - Multinomial's predictor tests read the column "LR χ²".
  - Panel Regression's syntax step compares the product's SE, because under fixed effects the absorbed rows' Estimate cells read "omitted", which makes the syntax run's estimate column text.
- **The count files:** Zero Inflation's variables come from supplier 3, since from 1.1.0 the Model Builder's Predictors list is the panel's second supplier. This fixed poissonreg and nbreg item Z8.
- **Totals:** 88 items and 451 checks more than 1.0.0's 264 items and 4,531 checks per series.

**Part D: both series, the suite.**
- **2.7.41,** the build of `e6c13d6` (`Built:` 19:41:31 UTC; the module's code is the same at `bfd0096`). The full UI suite ran 14:21:13 to 18:19:50 (240.1 min): **PASS**, 352 items, 4,982 of 4,982 checks, no screenshot failure, no page error. The restore was byte-identical, with the modules folder unchanged.
- **28.14** (`Built:` 2026-11-19 00:20:55 UTC; 55 entries, `README.md` the only addition, as R 4.6 installs it). The full suite ran 18:23:32 to 22:24:14 (242.2 min): **PASS**, 352 items, 4,982 of 4,982 checks, with the same clean record.
  - *Note (2026-11-21).* The gate (2026-11-21) ran 5,014 checks per series, after X1's factor step at `908501b`, 32 checks (below, "X1's factor step"; the owner's decision G1). Of the 483 checks over 1.0.0's 4,531, 461 are in the 88 new items and 22 in the syntax items' new step, so Part C's 451 became 483.
- **Pacing:** 2,211 option changes in each series (2,244.2 s and 2,256.4 s), none lost. Two went without a request, the known ones: ols item 9 step 4 and fracreg item 10 step 7.
- **Helper gaps over 2 s:** 36 (2.7.41) and 40 (28.14).
  - **Finding X8-F1:** the longest, in 2.7.41, lasted **21.05 s**, from 22:13:20 to 22:13:41 UTC. It began inside ols item 11's step 2 and ended during the item's quit (18.5 s against about 7). `hold_awake.ps1` stalled over the same 21 s, so the stall was machine-wide in PowerShell, as in the P6 gate and finding D7 of the R7 gate (18.38 s). The runner checks the session before a launch and before and after each step. No check fell inside the silence, and the helper resumed with the session unchanged, so the run went on.
  - That is the behavior CLAUDE.md records ("UI suite", "When the check runs"), where the owner left the runner unchanged (R8). Every row of `monitor.csv` and of the hold log shows the console session, Active, desktop `Default`, LogonUI `False`.
  - The longest in 28.14 lasted 10.57 s.
- **X1's factor step.** Section 14.4's first item asks for factor × covariate where the file has a factor, and every file has one. Part C's X1 built only covariate × covariate. Each X1 gains a second step: x1 × f1 (Panel: income_k × employment) by Interaction. It checks the Model Terms box and the first level's product (Multinomial: its predictor-test row) against a new fit `x8_fint`. X1 was rerun in all eleven files in both series, each series on its own build. **PASS** in every file: 64 checks per series, each run's restore identical, no page error, every option change paced and none without a request. 2.7.41 ran 22:41 to 22:56 and 28.14 (`Built:` 04:57:07 UTC, the same 55 entries) 22:58 to 23:12. The other items and the fits they use are unchanged, so each file's other items keep the full runs' result.
- **2.7.41 reinstalled** after each 28.14 run: last at 2026-11-19 05:13:40 UTC, with 54 entries, the same listing as the `e6c13d6` build, and only the known `DeprecationWarning` in the log. `%APPDATA%\jamovi` was restored to the snapshot taken before the first launch after the stop: `"identical": true`.
- **The full suite** (parallel, 16 workers, pinned, every worker at High, with the timing runner; nothing edited during it): 22:26:55 to 22:39:58, wall **13.1 min**.
  - **1,522 tests, 96,528 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8 (standing rule 5).
  - stderr holds only "Starting 16 test processes."
  - Against X7's 1,519 tests and 96,432 expectations: three tests more, all in `test-terms-headless.R` (the Stop 2 wordings, X7-F3 and D2), and 96 expectations more.
  - The timing runner recorded all 111 files on 16 workers. The slowest was `test-edge-matrix-mnreg-probit.R`, at 775.7 s; then `test-mnreg-edge.R` (577.0 s), `test-edge-terms-mnreg-probit-1.R` (570.2 s) and `test-mnreg-probit.R` (522.5 s).
  - Against X7's 22.7 min, the split of `test-edge-matrix.R` removed the floor that one file set, as X7 estimated: the multinomial probit's file now sets it.

**Each commit and its run** (standing rule 12):

| Commit | Content | Run |
|---|---|---|
| `2881931` | the Stop 2 decisions | targeted (`edge|headless|^terms-|mnreg`, 759 tests, 41,201 expectations, 0 failed); 74c; 27 |
| `f6fca79` | D1, D2 | targeted (`edge|headless|^terms-|mnreg|syntax|init-zero`, 763 tests, 41,529 expectations, 0 failed); 74c; 27; Linear Regression's X5 in 2.7.41 |
| `e6c13d6` | the two panel declarations | the same targeted run (763 tests, 41,529 expectations, 0 failed); 74c; 27 |
| `bfd0096` | the items, the runner | targeted UI runs in 2.7.41 (every new item and syntax step, all eleven files) |
| this commit | X1's factor step; Section 10.10; CLAUDE.md's counts | the full UI suite in both series (on `bfd0096`'s items); X1 in both series; the full suite (on this commit's code: the commit changes only item files, which no test reads, and documents) |

At every commit with code, 74c gave X7's summary exactly (2,546 elements `identical()`, 918 within the R3 class, 0 outside), and script 27 was byte-identical to X5's to X7's reruns (SHA-256 `48E18887…`).

**Left to X9:** the gate; Sections 11 and 14.1 (X7-F5).

### 10.11 X9 result

**Release step 1** (2026-11-19, from `dev-1.1` at `908501b`; CLAUDE.md, "Releasing a version", step 1). One commit. No Stata, no build, no install, no jamovi launch, no UI suite; nothing pushed, and `validation/reference/` unchanged. Before starting: no other Claude Code session in the clone, the tree clean, jamovi closed, `validation_lib_check()` passing on all 59 pinned packages, and `hold_awake.ps1` logging.

**Part 1: the README.**
- **"Interactions, squares and transformations"** (new, under "What it does now"): the Model section, the Model Builder's Interaction and power box, the Transformations list, labels and order, the missing main effect and the empty cell; what the effects report (AME, MEM, predictive margins, ratio tables); conditional effects, their differences and the interaction test in nonlinear models (Ai and Norton 2003; Mize 2019); turning points; the two tests; centering (Section 2.8); the warning against hand-made products and logs (Section 5.4); infinite values.
- **Each analysis's section** gains its 1.1.0 paragraph. Linear Regression has the outcome transformation (Percentage Effects, Elasticities, Units Check); Panel Regression has the panel rules of Section 4, with `effect_not_identified`, `pmAverageUnit` and `panel_no_levels`. The Notices are quoted from the layer, with the examples computed on the bundled data (`x9_work\examples.R`): 1016 rows with x1 ≤ 0, 369 with y ≤ 0, and an IHS units check that moves by 11.32%.
- **"Outcomes with zeros or negative values"** (new; X5-A): Poisson Regression with robust standard errors for $y \ge 0$; for net worth, the percentile rank (jamovi's `RANK()`, found in the compute functions of both series), the components with Poisson Regression, the probability of a positive value, and the IHS across several scales; what the Units Check and `ihs_mean_not_positive` say (Aihounton and Henningsen 2021; Chen and Roth 2024; Mullahy and Norton 2024).
- **"Using the syntax in R"** gains the syntax-mode form of the terms (checked with `asSource()`), and the `decomposeFormula()` warning (Section 16; X1-D).
- **"Stata equivalence"** gains a table for the terms (Section 8's rows, with the commands of the do-files) and the departures (CONVENTIONS 2.3): the absorbed time-invariant variable's effect, `noestimcheck`, first differences' margins and no predictive margins, the first-level coding, the MEM of a transformed covariate, the IHS factor elasticity's base point, turning points in ordered and multinomial models.
- **"Relation to R defaults"** gains a table for the terms, each entry run in X9 or X1.
- **"Conventions"** (new): where the module follows Stata and where it departs from Stata and from common R defaults. No other jamovi module is described.
- **"How it was validated"** keeps its heading (script 27 reads up to it). It has a table for each analysis, with the Stata commands, the R references, the values compared, the decision rule and the largest relative difference. It also has the invariance checks (74b, 74c), the fifteen Monte Carlo studies (86's lowest coverage, 0.902, said plainly), and the test and UI suites' counts. Every number comes from the committed comparison outputs (`x9_work\val_table.R`), and an HTML comment names its files.
- **Smaller changes:** the version; the `.jmo` name; the syntax round trip's 46 settings; the known behaviors (hand-made terms, `:` in syntax, the first-level coding); "Out of scope"; the developers' section (nine specifications, `RELEASE_1_1_PLAN.md`, `REVIEWERS.md`, the term engine and the JavaScript). The README's 22 R blocks are unchanged.

**Part 2: NEWS.md and REVIEWERS.md.**
- **NEWS:** the 1.1.0 entry: what is new, the changes for existing users (infinite values, the Poisson Notice, Multinomial's predictor tests, the Tobit family's new tables, the 1.0.0 files), the departures from Stata, the validation and the other changes.
- **REVIEWERS.md** (new, 1,105 words; linked from the top of the README; `^REVIEWERS\.md$` in `.Rbuildignore`). It covers the module, the dependencies and license, why its own estimators, the validation, the conventions, the input checks, what was tested, and two observed jamovi behaviors: `decomposeFormula()`, and the option-change race of PANEL_SPEC Section 6. It ends with maintenance.

**Part 3: the cross-check against standard R packages.** `tests/testthat/test-crosscheck-marginaleffects.R` (new): 3 tests, 58 expectations, about 4.5 s alone.
- **The cases:** Linear Regression `y ~ x1 * x2 + f1` (HC1), Binary Regression (logit) with `x1²` and `x1 × x2` (robust), and Poisson Regression with `x1 × f1` and the exposure (robust).
- **What it compares:** the AMEs (covariates and factor levels), the conditional effects of x1 at the moderator's default values and their differences from the first, against `marginaleffects::avg_slopes()` (on a counterfactual `datagrid()` by the moderator, and with `hypothesis = difference ~ reference`); and the coefficients' robust SEs against `sandwich`.
- **The tolerance:** 7.1e-6 relative for `marginaleffects`, X1's widest measured error of `slopes()` at its default step (Section 9.5, item 1), which is wider than CONVENTIONS 7's 1e-6. CONVENTIONS 7's rule applies for `sandwich`, which is analytic. The Jacobian uses `numderiv = "richardson"`: with the default forward difference the Poisson SEs differed by up to 1.9e-5. With it every value agreed within 3.6e-8.
- **The packages** come from the validation library at their pinned versions. A missing package is an error: with `RM_VALIDATION_LIB` naming an empty folder, all three tests errored and none skipped.

**Part 4: the specification and the deferred cleanup.**
- **X7-F5:** Section 11 names the ten `test-edge-terms-*.R` files and their fixture, the split of `test-edge-matrix.R`, and the test files added since X0. Section 14.1's X7 row reads T01 to T28.
- **X4's choice 12, settled:** `prep_design()` stays in `R/ols_design.R`. Its callers are `test-terms-engine.R` and `test-terms-invariance.R` (as the 1.0.0 reference), four 1.0.0 limreg tests (`test-limreg-edge.R`, `test-limreg-lp.R`, `test-limreg-interval-misc.R`, `test-limreg-misc.R`), and `validation/74b_compare_design.R`'s rehash. A comment above the function names them; it is the only change in `R/`, and a comment only.
- **Section 9.6, "Rerunning the pipeline (X9 gate)":** the order (74a; 75 to 85, each family's do-file, R script and comparison; 86; 74c), why 74 and 74b are not rerun, and the class each output must meet. It also covers the 1.0.0 Monte Carlo outputs that hold module-computed margins (the R3 class, the known cause of Section 10.3).

**Part 5: release step 1.**
- **The version:** 1.1.0 in `DESCRIPTION` and `jamovi/0000.yaml`, date 2026-11-19. `jmvtools::prepare()` changed no generated header; the analyses were already 1.1.0 (X6).
- **The full suite:** parallel, 16 workers, pinned, the main process and every worker at High, with the timing runner; nothing edited during either run.
  - **The first run** (09:40:16 to 09:53:22) had one failure: `test-ascii.R`'s "every file under tests/ is ASCII". The new file held × and ² as characters, where the test files write them as escapes. Fixed with R's escapes `×` and `²`; the two files then ran alone (6 tests, 65 expectations, 0 failed). That run does not count.
  - **The second run** (09:54:10 to 10:07, wall **13.0 min**): **1,525 tests, 96,586 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8 (standing rule 5); stderr holds only "Starting 16 test processes."; all 112 files timed on 16 workers. Against X8's 1,522 and 96,528: the new file's 3 tests and 58 expectations (3.3 s inside the run).
- **74c** (on the final code): 83.1 s, pinned: 115 cases with the same status in both versions (112 fits, 3 rejected in both); 3,464 elements, 2,546 `identical()`, 918 within the R3 class, 0 outside. Its summary and leaves files are byte-identical to X8's three runs.
- **Script 27** (into a scratch folder): 12.9 s, stderr empty, 43 of 43 entries found in the README's tables (the README's new sections leave them intact); SHA-256 `48E18887…`, as at X5 to X8.

**Findings** (reported to the owner; none changes a result):
- **X9-F1.** Section 16 says `decomposeFormula(~ (x1 + x2 + x3)^2)` "returns one term named `(x1 + x2 + x3)^2`". Run in X9 on jmvcore 2.7.35, it returns three names, `(x1`, `x2` and `x3)^2`. An analysis given that formula fits x2 alone and leaves out the other two, each with the INFO `term_variable_missing`. The README and REVIEWERS.md give the observed behavior. Section 16 is unchanged, because X9's prompt lists the sections it may edit.
- **X9-F2.** `.Rbuildignore` has no line for `INTERACTIONS_SPEC.md` or `RELEASE_1_1_PLAN.md` (since X0). The `.jmo` is unaffected, since the jamovi compiler ignores `.Rbuildignore` and `R CMD INSTALL` installs only the package's parts. `R CMD build` would include both. X9 added only `REVIEWERS.md`, as its prompt says.
- **X9-F3.** `validation/r_validation_lib.R`'s header lists the scripts that source it only up to 72. Scripts 74a, 74c, 75b to 85c and 86 source it too, and `terms_r_lib.R`, which 75b to 85b source after it, uses its numDeriv.

**The three findings were fixed before the push** (the owner, 2026-11-19), in the commit "1.1.0: X9, documentation fixes before the gate": Section 16 gives the observed behavior; `.Rbuildignore` lists `INTERACTIONS_SPEC.md` and `RELEASE_1_1_PLAN.md`; the library's header names its 1.1.0 users. The same commit puts X9's suite counts and time in CLAUDE.md. It changes no code and no test, so the suite above stands.

**Each commit and its run** (standing rule 12):

| Commit | Content | Run |
|---|---|---|
| this commit | README, NEWS, REVIEWERS.md, `.Rbuildignore`, the new test file, the comment on `prep_design()`, this specification, version 1.1.0 | the full suite (its second run; the first failed on the ASCII test, above); 74c; 27; no Stata ran, so no serial-number scan |

**Left to the gate** (release step 2) and release step 3.

### 10.12 Gate result (release step 2, 2026-11-19 to 2026-11-21)

**Status: passed**, once the owner accepted its two decisions (G1, G2, below). The gate was a fresh clone of the pushed `dev-1.1` at `aed1dc5a8a4157cd04ab015db8c6ec604f9cb25e` (HEAD verified, tags `release-0.6.0` to `release-1.0.0` present), in `%USERPROFILE%\Desktop\jamovi_dev\gate_1_1_0\raidermetrics`. The folder was empty before the clone. Scratch folder: `gate_1_1_0_scratch\` (one subfolder per 1.0.0 pipeline, `terms` for 74a to 86, `74c`, `test_local`); validation library: `gate_1_1_0_lib` (75 packages, 99.2 s, jmvcore 2.7.35). Only jamovi 2.7.41.0 and 28.14.0.0 were installed. `hold_awake.ps1` ran from 16:33:53 on 2026-11-19 to 00:29:59 on 2026-11-21. Every one of its 22,779 rows shows one session (sid 1, Console, state 0, desktop `Default`, LogonUI `False`). The gate took about 32 h. VS Code's R extension processes ran throughout.

**`test_local()`** (pinned, 16 workers, all read back High / 65535): 16:37:43 to 16:57:03, **19.3 min**. **1,525 tests, 96,586 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8. stderr held only "Starting 16 test processes."

**The UI suite** (the owner off the computer; `%APPDATA%\jamovi` snapshot of 1,757 files):

| Series | Build | Run | Items, checks | Record |
|---|---|---|---|---|
| 2.7.41 | `Built:` 2026-11-19 22:59:01 UTC; 54 entries, only `raidermetrics` under `R/`, nothing development-only; install 62.7 s | 17:00:15 to 21:00:20, **240.1 min, PASS** | 352, **5,014 of 5,014** | 0 page errors, 0 screenshot failures, 0 reverts; 2,222 changes paced, 2 without a request (the known two); 24 helper gaps over 2 s, the longest 9.07 s |
| 28.14 | `Built:` 2026-11-20 03:02:00 UTC (R 4.6.0); 55 entries, `README.md` the only addition; install 76.0 s | 21:03:19 to 01:07:58, **244.7 min, PASS** | 352, **5,014 of 5,014** | the same; 34 helper gaps, two over 10 s (10.86 and 10.07 s), with `hold_awake.ps1` stalled at both; the session never changed |

Each run's restore was identical. 2.7.41 was reinstalled at the end (`Built:` 2026-11-20 07:08:42 UTC, the same 54 entries, 68.3 s). The final restore of `%APPDATA%\jamovi` was `"identical": true`.

**The pipelines.** 123 steps, one at a time, from 01:15:22 on 2026-11-20 to 00:18:14 on 2026-11-21: 23.0 h of steps, 18.4 h for 1.0.0's pipelines and 4.6 h for 1.1.0's. Every step's verdict was ok, with `git status` clean after it and the namespace check passing. Do-file 19 had its one `r(2000)`, as on the committed side. 30b, 34 and 35b wrote only R's warning summary line to stderr. Each output was compared with its committed copy (`git archive` of HEAD with `core.autocrlf=false`):

| Pipeline | Files | identical | value | R3 | logs | outside a class |
|---|---|---|---|---|---|---|
| linear | 32 | 15 | 13 | 0 | 4 | 0 |
| binary | 36 | 14 | 17 | 1 | 4 | 0 |
| ordered | 73 | 47 | 18 | 3 | 5 | 0 |
| multinomial | 52 | 30 | 17 | 2 | 3 | 0 |
| fractional | 47 | 28 | 14 | 2 | 3 | 0 |
| count | 33 | 26 | 5 | 0 | 2 | 0 |
| zi | 41 | 36 | 3 | 0 | 2 | 0 |
| tobit | 36 | 27 | 7 | 0 | 2 | 0 |
| interval | 32 | 26 | 4 | 0 | 2 | 0 |
| panel | 72 | 63 | 7 | 0 | 2 | 0 |
| terms (74a to 86) | 74 | 42 | 21 | 0 | 11 | 0 |
| **All** | **528** | **354** | **126** | **8** | **40** | **0** |

The R3 cells are all in Section 9.6's scope: the `package_lower` and `package_upper` cells of `ame` rows, and script 27's two cells.

| File | Cells | Largest absolute difference | Largest share of the bound |
|---|---|---|---|
| 18 indicators | 2,657 | 1.05e-15 | 9.1e-5 |
| 25 indicators | 94,825 | 1.11e-16 | 9.6e-5 |
| 26 indicators | 102,275 | 1.04e-16 | 7.5e-5 |
| 27 `r_readme_defaults` (lines 24 and 37) | 2 | 1.51e-16 | 1.5e-4 |
| 34 indicators | 29,957 | 1.25e-16 | 8.5e-5 |
| 35 indicators | 30,587 | 1.11e-16 | 7.6e-5 |
| 42 indicators | 11,752 | 1.11e-16 | 5.8e-5 |
| 43 indicators | 11,933 | 1.11e-16 | 5.4e-5 |

Every coverage indicator and count matched exactly, so no indicator flipped. The `me_check` and `int_check` files and every `fits`, `summary`, `tests`, `size` and `failures` file were byte-identical, as were all outputs of 04, 11, 49, 54, 55, 61, 67 and 73. Script 27's file has SHA-256 `48E18887…`, as at X5 to X9.

**The terms checks (Section 9.6).**
- 74a's CSVs: byte-identical. Its `.dta` files and the eleven `stata_terms_<family>.dta`: equal in value.
- The eleven `r_terms_<family>.rds`: byte-identical, each equal to its `SHA256SUMS` line.
- The cross-check and compare CSVs: byte-identical.
- **75c to 85c: 1,014,373 comparisons, 0 failures,** with exactly Stage B's counts per family (Section 9.5).
- **86:** 50,000 indicators, 0 disagreeing, 0 failed fits; indicators SHA-256 `93109cf0…`.
- **74c:** 115 cases (112 fits, 3 rejected in both), status differs 0; 3,464 elements, 2,546 `identical()`, 918 within R3, 0 outside; each analysis's largest difference as in Section 10.6's table.

**The serial-number scan** (CONVENTIONS 7) covered the clone's working tree, the scratch folder, the reports folder, every blob of 282 revisions, the commit messages and the identities. The serial number, its banner line and the licensee banner line had **0 hits**. The 40 batch logs were then deleted.

**The owner's decisions on the gate (2026-11-21):**
- **G1.** 5,014 checks per series is the expected UI count. The 32 checks over 4,982 are X1's factor step, added at `908501b` after X8's full runs (Section 10.10).
- **G2.** The terms logs differ in nine lines, not six; the three extra lines name the output folder (path and save lines, CONVENTIONS 7, item 2). Section 9.6's log row is amended.
- **G3.** The 8 R3 files are committed into `validation/output/` (Section 10.13).
- **G4.** Deferred to 1.2.0's first phase, since none is Markdown: `temp/` in `.gitignore`, `validation/bundled_data_SHA256SUMS` pinned to LF in `.gitattributes`, and the cause of the slower runs.
- **G5.** `reports\status.md` archived (outside the repository).

**The gate's findings:**
1. **The UI count 4,982 was stale.** G1. REVIEWERS.md, README.md, NEWS.md and CLAUDE.md now give 5,014, and Section 10.10's record has a dated note (Section 10.13).
2. **Section 9.6's log row undercounted.** G2; amended.
3. **The gate prompt said "one new subfolder per 1.0.0 pipeline, as the 1.0.0 gate did"**, but R7 used one folder for all its pipelines. Recorded only: it was the prompt's wording, and no repository document repeats it. Section 9.6's "as the 1.0.0 gate did" refers to rerunning every pipeline, which R7 did. Per-pipeline folders are safe, since pipelines read each other's data from the committed `validation/data/`.
4. **The compiler can leave `temp/` behind.** After the third build, an untracked `temp/validation/exploration/z0_r_zi.R` remained. It was a byte-identical copy of the tracked file, from the compiler's temporary staging, and the gate removed it. CLAUDE.md, hard rule 7, now says so. `.gitignore` is deferred (G4).
5. **Run times were longer than recorded.** `test_local()` took 19.3 min against 13.0; the UI runs 240.1 and 244.7 min against about 3 h; the 1.0.0 pipelines 1,105.6 min against R7's 883.9 (each 20 to 33% longer); 74a to 85c 4.6 h against Stage B's 4.07 h. CLAUDE.md now gives the gate's times. The cause is not known; the terms R references ran the same code as at Stage B and took 20% longer, which points to the environment (VS Code's R extension processes are one candidate). Deferred (G4).
6. **`reports\status.md` was over 50 lines.** G5.
7. **`validation/bundled_data_SHA256SUMS` checks out with CRLF** under `core.autocrlf=true`. Deferred (G4).

### 10.13 Release step 3 result (2026-11-21)

**Status: done.** One commit on `dev-1.1`, "1.1.0: release step 3 (gate recorded, documentation, R3 outputs regenerated)". `main` was fast-forwarded to it and tagged `release-1.1.0` (annotated, "raidermetrics 1.1.0"), and `main`'s 2.7.41 build was installed. `release-1.0.0` stays at `44981d7`. As at R8, the pushes are recorded in the report, not here.

**The regenerated outputs (G3).** The gate's copies of the 8 R3 files were copied byte for byte into `validation/output/`. Each copy's SHA-256 equals the gate's file, and all are LF:

| File | SHA-256 |
|---|---|
| `18_coverage_mc_binary_indicators.csv` | `c3183fefd22e83a59ae23cdb9405edcf9f6b6bbc8697ca709237849343c1831d` |
| `25_coverage_mc_ordinal_indicators.csv` | `99cac80b45767b84fb8864b78422c8c84744746efbc85d73a46178d455adad0e` |
| `26_mc_ordinal_npo_indicators.csv` | `9891ad1923a8bc9b64ef66240f71f3a0aae4e583322bbed28839ceb66200371e` |
| `27_r_readme_defaults.csv` | `48e18887c386479fd53c9af678f75de1c2055df6b605a13dac2182def585be11` |
| `34_coverage_mc_multinomial_indicators.csv` | `a499b58605703d69e628cf391daf55a325edab442800d24794046239289b0c6b` |
| `35_mc_multinomial_probit_indicators.csv` | `1560db186b14cbefff5d9a765c28c45293acdd5cf41218126dca5cd598c09fb7` |
| `42_coverage_mc_fractional_indicators.csv` | `80a7a495dbae0c7f0860d403a910e8ea3c1caa0c3a171fc76bf65ca19f05bb02` |
| `43_mc_fractional_probit_indicators.csv` | `e57a21573a884e39950b797b0dc1572c4054bd765f8e5989794944a2c5ed3cd1` |

No test, no file under `R/` or `uitest/`, and no hash list reads them. **One validation script other than a writer reads one of them:** `validation/35b_mc_multinomial_logit_b.R` reads `35_mc_multinomial_probit_indicators.csv`, but only the `true_value` cells of its first 31 coefficient rows, which did not change. At the gate, 35b ran against the new file: its check passed, and its tests output was byte-identical. No reference, data or other output changed.

**The documents.**
- Section 9.6: the log row amended (G2), and a note on the 8 files (G3).
- Section 10.10: a dated note after Part D's 4,982 (G1).
- This section and Section 10.12.
- REVIEWERS.md, README.md ("How it was validated", after the part script 27 reads) and NEWS.md (the 1.1.0 entry): 5,014 checks, of which 1.1.0 added 483: 461 in the 88 new items and 22 in the syntax items' new step. The earlier wording, "88 of the items, with 451 checks", predated X1's factor step and also put the syntax steps' 22 checks in the items.
- CLAUDE.md: the gate's times, the present counts, the `temp/` leftover, and 1.1.0 released.

**The full suite** (standing rule 12; parallel, 16 workers, pinned, the main process and every worker read back at High / 65535; nothing edited during the run): 09:47:56 to 10:00:37, **12.7 min**. **1,525 tests, 96,586 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8; stderr holds only "Starting 16 test processes." This section's suite paragraph was written after the run, and the commit changes only Markdown files and the 8 outputs, which no test reads. No Stata ran, so no serial-number scan was needed: the 8 files come from the gate's scratch folder, which the gate's scan covered.

---

## 11. Tests (`tests/testthat/`)

| File (new unless noted) | What it checks |
|---|---|
| `test-terms-engine.R` | The engine alone (X2): every term kind, keys, labels and order; the record's components and derivatives against finite differences; collinear, empty-cell and repeated terms; the log's domain; names with any characters (the G15 cases); zero rows (`.init()`) |
| `test-terms-invariance.R` | At X3: the engine with no terms against `prep_design()`'s 1.0.0 output, `identical()`, on every bundled data set |
| `test-<analysis>-terms.R`, one per analysis | Coefficients, SEs, AME, MEM, predictive margins, conditional effects, differences, turning points and term tests against the references of pipelines 75 to 85, under the decision rule; every SE type and weights |
| `test-terms-transform.R` | Log and IHS covariates in every analysis; the log and IHS outcome; percentage effects, elasticities and the units check, against pipeline 85 |
| `test-terms-headless.R` | The jamovi layer: every new table, footnote, Notice and rejection word for word; `.init()` on zero rows with terms; hidden empty tables and their Notices |
| `test-terms-guards.R` | ±Inf as missing in every variable type of every analysis; the Poisson Notice; the NB, ZIP and ZINB refusals; `rejectInf: false` present on every Variable(s) option of every `.a.yaml` |
| `test-syntax-roundtrip.R` (extended) | Every new option (standing rule 10): settings with an interaction, a square, a transformation, an outcome transformation, conditional effects with user values, turning points and both test tables, in every analysis, in a fresh session |
| `test-edge-terms-*.R` (ten files) and `fixtures/edge_matrix_terms_expected.csv` | The rows of Section 12, T01 to T28, in all 18 columns (`em_terms_cases()` in `helper-edge-matrix.R`; X7). 1.0.0's `test-edge-matrix.R` and `edge_matrix_expected.csv` were not extended: X7 kept them unchanged, and X8 split `test-edge-matrix.R` by column into nine `test-edge-matrix-*.R` files, the fixture one file (Section 15, Stop 2, X7-F6) |
| `test-terms-effects.R`, `helper-terms.R` | The effects machinery alone (`R/terms_effects.R`), and the readers and parity helpers of the `test-<analysis>-terms.R` files (X4) |
| `test-terms-auxfit.R` | The auxiliary-fit audit: every restricted fit and the units-check refit made to fail, blanking only its row (X7; standing rule 9) |
| `helper-readme-terms.R` and the ten `test-*-r-equivalent.R` files (extended) | The README's "Interactions and transformations" blocks (Section 8), every SE type and weights (X6) |
| `test-crosscheck-marginaleffects.R` | A cross-check against standard packages (X9): the AMEs, a conditional effect and a difference against `marginaleffects`, and the robust SEs against `sandwich`, in Linear, Binary (logit) and Poisson Regression (Section 10.11) |
| the existing files | Unchanged until X4, then only as Section 10.3 says |

**Skips.** No new test may skip, unless the change that adds it updates CLAUDE.md's count and list in the same commit (standing rule 5).

---

## 12. Edge-matrix rows (Plan S8)

Added to `tests/testthat/helper-edge-matrix.R` in X7 as cases T01 to T28 (`em_terms_cases()`), in every column that accepts terms (all 18), at the analysis's SEs and clustered (Panel Regression: model-based). Each ends in a result, an omission with a Notice, or the analysis's message. They run apart from 1.0.0's rows (X7: `test-edge-matrix.R` and `edge_matrix_expected.csv` unchanged), from the ten `test-edge-terms-*.R` files, against `tests/testthat/fixtures/edge_matrix_terms_expected.csv`: each cell's outcome, rejection code, the codes of the estimator's notes, and its check (`em_check_t()`). The Notices' and footnotes' texts are the layer's (Section 7), settled at Stop 2. "As found (X7)" gives each outcome; a cell that differs from the expected one, or that the specification does not settle, is marked provisional in the fixture, with its finding (Section 10.9), for the owner at Stop 2.

| Case | Description | Expected | As found (X7) |
|---|---|---|---|
| T01 | an interaction without one of its main effects | RESULT, `hierarchy` | as expected |
| T02 | a 0/1 covariate squared | RESULT, the square omitted, `collinear_omitted` | as expected (the check: the square's row omitted) |
| T03 | factor × factor with an empty cell | RESULT, `cell_empty`; the margins whose counterfactual rows fall in the empty cell blank, with `effect_not_identified` (Section 2.7, X1-I), checked against Stata's estimability flags (the references' `est_*` blocks) | as expected. In the ten columns whose references carry the flags (pipelines 75 to 81: Linear, Binary, Ordered, Multinomial logit and probit, Fractional, Poisson, NB2, ZIP, ZINB), the row runs the references' own `t03` setting and its blank AMEs and predictive margins equal the flags; in the other eight (Tobit, Truncated, Interval, the five panel estimators) it runs the column's data with a second factor whose cell with the factor's third level is empty, and the blanks follow the same pattern |
| T04 | factor × factor, a factor as the focal variable | RESULT, the discrete change with every product recomputed | as expected (the check: one finite discrete change per non-reference level, level of the moderator, and outcome or statistic) |
| T05 | a 50-level factor × covariate | RESULT, 49 product columns, within the run-time limits (X7 times it, Plan S11) | RESULT, 49 identified product columns in every column; the clustered runs carry 1.0.0's rank notes (about 100 parameters, 50 clusters). The specification states no numeric limit; the times against 1.0.0's G10 are in Section 10.9 (finding X7-F4) |
| T06 | a covariate × 1e8 inside a product | RESULT, invariant under the R3 rule (em_check) | as expected (`em_check()`'s rescaling check against the same model unscaled) |
| T07 | products of nearly collinear variables | RESULT, the identified terms estimated, the collinear ones omitted | as expected: x × 2 inside a product omitted (`collinear_omitted`, and `hierarchy` for its missing main effect), x + 0.01 SD of noise estimated |
| T08 | an interaction with the cluster or weight variable (also a covariate) | RESULT | split into T08a (the cluster variable) and T08b (the weight variable, weighted). RESULT where 1.0.0's G15i and G15j give one; where they reject, the same rejection: Panel Regression's unit as a covariate (`variable_repeated`), its weight rules (`weights_se_not_allowed`, `weights_estimator_not_allowed`), and weighted ZINB (`inflation_not_identified`). Accepted as found at Stop 2 (X7-F1): T08 is as for main effects, 1.0.0's G15i and G15j. The 19 cells keep the fixture's provisional mark and finding (X8 changed only T28's cells) |
| T09 | the same term declared twice | REJECT `term_repeated` | as expected |
| T10 | an interaction involving the outcome | REJECT `variable_repeated` | `variable_repeated` in 15 columns; Multinomial (logit and probit): jmvcore's rejection of a non-numeric covariate ('mode'); Interval: `interval_fit` (the lower bound as a covariate lies within every row's bounds); each as 1.0.0's G15h. Accepted as found at Stop 2 (X7-F2): T10 is as the outcome in a covariate box, 1.0.0's G15h. The 6 cells keep the fixture's provisional mark and finding |
| T11 | a variable in a term deleted or renamed | as for main effects (R3 part 2) | split into T11a (the variables of a term renamed: the same numbers) and T11b (a term naming a variable no longer among the covariates, as syntax mode can leave it: RESULT, `term_variable_missing`); a deleted column is jmvcore's own check before the module, as for main effects |
| T12 | missing values in either variable of a product | RESULT, listwise deletion | as expected (the check: the same numbers as the complete rows) |
| T13 | ±Inf in a covariate | RESULT, `infinite_as_missing` | as expected (the check: the same numbers with each infinite value missing) |
| T14 | ±Inf in the outcome | RESULT, `infinite_as_missing` | as expected; Interval Regression's −∞ in a lower bound and +∞ in an upper bound are taken as open (OD-4 (b)); not in Multinomial, whose outcome is categorical |
| T15 | log of a covariate with values at or below 0 | REJECT `log_domain` | as expected |
| T16 | log outcome with values at or below 0 (linear, panel) | REJECT `log_domain_outcome` | as expected |
| T17 | an IHS outcome whose effects move materially with its units (linear, panel) | RESULT, `ihs_units` | as expected |
| T18 | NB2 with a non-integer outcome | REJECT `dep_not_integer` | as expected (NB2 and ZINB) |
| T19 | zero inflation with a non-count Poisson outcome | REJECT `dep_not_integer` | as expected |
| T20 | panel: two time-invariant variables interacted, FE or FD | RESULT, `time_invariant_omitted` | as expected |
| T21 | panel: a time-invariant moderator, FE or FD | RESULT, `effect_not_identified`, its cells blank | as expected (the moderator's own AME and every conditional effect of it blank) |
| T22 | a covariate with two distinct values as moderator | RESULT, its two values used | as expected |
| T23 | a user moderator value outside the data | RESULT, `moderator_extrapolates` | as expected |
| T24 | a turning point with $b_2$ near zero | RESULT, with the footnote | as expected; where the turning point lies outside the data, also `turning_point_outside` |
| T25 | a turning point in an ordered or multinomial model | RESULT, `turning_point_not_monotone` | as expected |
| T26 | panel, fixed effects and first differences, with MEM and Predictive Margins checked (OD-7 as settled after X1) | RESULT: under fixed effects, the AME, MEM and Predictive Margins shown, the last with `pmAverageUnit`; under first differences, the AME and MEM shown, no Predictive Margins table, the INFO `panel_no_levels` | as expected |
| T27 | a squared log or IHS term whose turning point lies far outside the data, so that $e^\tau$ or $\sinh\tau$ overflows (X1-K; pipeline 85's binary probit, `pw_robust`: $\tau = 905$) | RESULT: $\tau$, its SE, statistic and interval on the term's scale; the cells in units of $x$ blank, with `turning_point_units_blank`; `turning_point_outside` | as expected, in the 15 columns with turning points; the covariate is $\sinh(k z)$, $z$ the standardized covariate and $k$ spreading it over $(-700, 700)$ on the IHS scale (under the between estimator, from each unit's mean) |
| T28 | (X7) an IHS outcome whose mean is 0 (linear, panel; Section 10.7 left it to X7) | RESULT, `ihs_mean_not_positive` (the owner, Stop 2, X7-F3): no Elasticities or Units Check table and no `ihs_units` when $\bar y \le 10^{-8}\,\mathrm{SD}(y)$; the coefficients shown | as expected since X8 (`ihs_mean_not_positive` and `ihs_outcome_poisson` in all 12 cells, no longer provisional). In X7, before the guard: Linear (the mean 1e-19 after rounding) gave elasticities of 1e17 to 1e21 and `ihs_units`, Panel (the mean exactly 0) ±∞ with blank SEs, with no Notice |

The auxiliary-fit rule (Plan S8; standing rule 9): the restricted fits behind the LR term tests and the units-check refit fail locally, blanking only their row. X7's auxiliary-fit audit (`tests/testthat/test-terms-auxfit.R`, Section 10.9) tests each.

---

## 13. X0 findings: the inventory of the 1.0.0 code (B1, B2)

### 13.1 The design matrix (B1, item 1)

**One builder for all eleven analyses** **[verified: source]**. `R/ols_design.R` holds:
- `prep_sample()` (lines 76-176): argument checks, type conversion, `non_finite` (lines 115-118, 127), listwise deletion, the weight steps and the cluster renumbering;
- `prep_design()` (lines 196-252): the factor levels, the reference level (the first level present, line 222), the `levels_absent`, `reference_changed` and `factor_single_level` notes, and $X$ built column by column, never from a formula (lines 209-245);
- `ols_terms()` (lines 35-57): the table rows and labels, `v` and `v: level`, shared with every `.init()`;
- `collinear_columns()` (lines 258-264): pivoted QR with lm()'s tolerance 1e-7.

| Analysis | Builds $X$ | Collinear columns | Weights, clusters | Specifics |
|---|---|---|---|---|
| Linear | `ols_prepare()` (`R/ols_fit.R:53`) | `R/ols_fit.R:71-76` | $\sqrt{w}X$ (lines 62-67); `ols_vcov()` | exact fit (lines 126-138) |
| Binary | `prep_sample()` raw outcome, perfect-prediction subset, `prep_design()` (`R/binreg_fit.R:85-90`) | line 101 | $\sqrt w X$ in the QR | separation (`R/binreg_separation.R`) |
| Ordered | `R/ordreg_fit.R:105-115` | line 128 | the same | Vary columns (lines 98-102, 149-154); generalized fit at 400-413 |
| Multinomial | `R/mnreg_fit.R:112-126` | line 137 | the same | each non-base equation uses all of $X$ |
| Fractional | `R/fracreg_fit.R:84-89` | line 101 | the same | |
| Poisson, NB2 | `R/countreg_fit.R:130-139`; the exposure enters `prep_sample()` as an extra covariate (line 130) | line 149 | the same | offset (lines 135, 145) |
| ZIP, ZINB | `R/countreg_zi.R:634-659`: two designs, $X$ (count) and $Z$ (inflation) | lines 676-677 | the same | keys `eq:inflate|…` |
| Tobit, truncated, interval | `R/limreg_fit.R:194-228` | line 238 | the same | `at_limit` levels (line 228); exact fit rejected as `perfect_fit` (lines 266-276) |
| Panel | `prep_design()` on the pooled rows (`R/panelreg_fit.R:187`) | per estimator (lines 215, 243, 294, 331, 383, 404) | weights rescaled to sum to N (line 199) | order: pooled $X$ → time dummies (lines 192-199) → FE: time-invariant columns dropped on raw $X$, then demeaned (lines 232-246); FD: raw columns differenced (line 271); BE: unit means (line 215); RE: Mundlak means of time-varying raw columns (lines 325-334), then quasi-demeaning in `panelreg_re()` |

Every `.b.R` builds its table rows in `.init()` from `ols_terms()`. `.init()` sees zero rows (`R/ols.b.R:25`, `R/binreg.b.R:29-30`, `R/ordreg.b.R:99-100`, `R/mnreg.b.R:54-55`, `R/fracreg.b.R:29-30`, `R/countreg_layer.R:38-51`, `R/limreg_layer.R:104-105`, `R/panelreg_layer.R:37-38`). The engine's labels must therefore come from names and levels alone, as `ols_terms()`'s do.

### 13.2 Marginal effects and margins (B1, item 2)

**Every derivative is analytic, and each covariate is assumed to be one column** **[verified: source]**. A covariate's effect is $m'(\eta)\,b_j$ with Jacobian built on $e_j$; a factor's is the discrete change of its own level columns:

| Analysis | AME | MEM | Predictive margins | Scales |
|---|---|---|---|---|
| Binary, fractional | `binreg_effects()` (`R/binreg_margins.R:42-67`) | the same at `mem_at = colSums(X1*w)/sum(w)` (`R/binreg_fit.R:159-160`; `R/fracreg_fit.R:166-167`) | `binreg_predictive_margins()` (lines 72-91), factor levels only | probability |
| Poisson, NB2 | `countreg_ame()` (`R/countreg_margins.R:17-44`) | `countreg_mem()` (lines 51-79): column means, exposure averaged | lines 82-101 | count |
| ZIP, ZINB | `countreg_zi_margins()` (`R/countreg_zi.R:409-492`), both equations | column means of $X$ and $Z$ (line 441) | the same function | $E(y) = (1-\pi)\mu$ |
| Tobit family | `limreg_effects()` (`R/limreg_margins.R:65-97`) | the same at column means (line 117) | `limreg_average()` (overall average prediction, lines 101-108); no factor margins | Tobit and interval: xb, pr, e, ystar; truncated: xb, pr, e (`*.r.yaml`, `meXb`, `mePr`, `meE`, `meYstar`) |
| Ordered | `ordreg_effects()` (`R/ordreg_margins.R:53`); generalized `ordreg_effects_gen()` (line 196) | column means (`R/ordreg_fit.R:207-209, 409-411`) | `ordreg_predicted_probs()` (line 99), `_gen` (line 256) | each category |
| Multinomial | `mnreg_effects()` (`R/mnreg_margins.R:43`), logit and probit | column means (`R/mnreg_fit.R:224-228`) | `mnreg_predictive_margins()` (line 107) | each category |
| Linear, panel | none | none | none | |

**The MEM** sets factor indicators to their weighted proportions, through the column means. The footnote is "Evaluated at the means of the covariates and at the proportions of each factor level in the sample." (`R/binreg.b.R:101-103`). **The SEs** come from the delta method $J V J'$ (`binreg_delta_table()`). Every AME and MEM loop over covariates (`for (v in covs) { key <- term_key_cov(v) …`) is the place Sections 3.2 and 3.4 generalize. Six files change: `binreg_margins.R`, `countreg_margins.R`, `countreg_zi.R`, `limreg_margins.R`, `ordreg_margins.R` and `mnreg_margins.R`. Linear and panel margins are new.

### 13.3 Tables that act one column at a time (B1, item 3; Plan S11)

1.0.0 has **no** standardized coefficients, elasticities, VIFs or partial correlations **[verified: source]** (every `jamovi/*.r.yaml` listed). The tables that transform or test coefficients one column at a time, and the rule recommended for each:

| Table | Analyses | 1.0.0 | Rule for product, square and transformed columns (OD-1, approved at Stop 1) |
|---|---|---|---|
| Odds ratios, RRR, IRR | binary, fractional, ordered, multinomial, count, ZI | $e^b$ per column (`binreg_odds_ratios()`) | **Keep** $e^b$, with the `ratio_product` footnote (the plan's rule) |
| Brant test | ordered | one row per column and the overall test (`ordreg_brant()`) | **Keep per column**, product columns as their own rows; the overall test counts them (Plan S5) |
| Tests of Each Predictor Across Outcomes | multinomial | one row per covariate or factor, every equation (`mnreg_predictor_tests()`) | **Rows become the model's terms** (identical to 1.0.0 for main effects); the variable-with-all-terms rows go in the new table 2 (Section 15, OD-1) |
| Unit Means (Mundlak) | panel RE | one row per time-varying column | **Keep per column**, products included (Plan S5) |
| Comparison of Marginal Effects | Tobit family | one row per term, each scale | **Rows become base variables**, as the AME tables (Section 3.2) |
| Marginal-effects tables | all with margins | one row per column | **Rows become base variables** (Plan S4) |

For 1.2.0 (Plan S11): a VIF table must rebuild from base variables or footnote the inflation of $x$, $z$ and $xz$; general elasticities read the record.

### 13.4 A Vuong test (B1, item 4)

None (Section 5.3) **[verified: source]**.

### 13.5 Infinite values and non-integer outcomes (B1, item 5)

`b15_inf_nonint.R` loaded the package from the clone with `pkgload::load_all()`. It called each plain estimator and each analysis function headless on a simulated data set (300 rows) with one infinite value in row 7 **[verified: test]**:

| Case | Plain estimator | Analysis function's message |
|---|---|---|
| ±Inf in a covariate, every analysis | `reject: non_finite (variable x1)` | "Argument 'covs' specifies column 'x1' which contains (and must not) infinite values" (jmvcore's check, before the module) |
| ±Inf in the outcome: linear, fractional, Poisson, NB2, ZIP, ZINB, Tobit, truncated (+Inf), interval (a bound), panel | `reject: non_finite` | "The variable '{y}' contains infinite values." |
| ±Inf in a 0/1 binary outcome | `reject: dep_not_binary` | "The dependent variable 'yb' must be coded 0 and 1, or have exactly two levels. It has the values 0, 1, Inf." |
| Poisson, 1 and 3 non-integer values | estimated, `integer` FALSE, frequency table NULL, AIC and BIC computed | INFO: "1 value of 'ynonint' is not a whole number. The estimates are still valid if the model for the mean is right; the model-based standard errors and the goodness-of-fit tests assume counts." (3 values: "3 values of 'ynonint3' are not whole numbers. …") |
| NB2, non-integer | `reject: dep_not_integer` | "Negative binomial regression needs a count, but 1 value of 'ynonint' is not a whole number (0.5). Poisson Regression can fit an outcome that is not a count." |
| ZIP, non-integer | `reject: dep_not_integer` | "The zero-inflated model needs a count, but 3 values of 'ynonint3' are not whole numbers (for example 0.25). Uncheck Zero-inflated model to fit Poisson regression, which allows them." |
| ZINB, non-integer | `reject: dep_not_integer` | the NB2 message |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W24.

The first run's truncated-regression rows were invalid: the script dropped row 7 with the $y > 0$ subset. `b15_truncated.R` reran them with the infinite value in a kept row, and they agree with the table.

### 13.6 The jamovi controls (B2; Plan S9)

**Where the evidence comes from.** Read only, nothing launched:
- the client bundles `Resources\client\assets\analysisui-BQUVIpBr.js` (2.7.41) and `analysisui-eUnxGp-o.js` (28.14);
- jmv 2.8.0's compiled UI files, identical in both series;
- the compiler, jamovi-compiler 0.3.5 in the installed jmvtools, and its schemas;
- jmvcore 2.7.35's R source.

A scratch probe was compiled with the compiler's own header and UI functions, without making a `.jmo`, in `%USERPROFILE%\Desktop\jamovi_dev\i0_1_1_work\b2\`. That folder also holds the full report, `b2_report.md`. GAMLj is not installed here, so its pattern could not be read; jmv's own analyses supplied the equivalent controls. dev.jamovi.org documents neither list columns nor powers.

**Question 1: can the Model Builder make a square?**
- **Not as jmv uses it.** **[verified: source, both series]** The Interaction action joins the selected items into one term, so one variable gives `["x"]`. The supplier lists each variable once, and the "All n way" actions skip a variable already in a term. jmv's linReg therefore cannot build $x^2$.
- **The client has a hidden supplier property, `higherOrders: true`.** **[verified: source, both bundles, and `uictrlschemas.yaml:466` in the compiler]**
  - It adds a power box (1 to 5) to a selected variable.
  - $x$ at power 2 then gives the term `["x","x"]`, labeled x² in the panel.
  - No jmv UI file sets it. The probe compiled with it in tame mode.
  - **[inferred]** Whether the plain arrow and drag-and-drop keep the power was not traced.
- **The R side accepts `c("x","x")`.** **[verified: test]** jmvcore keeps the repeat, and `decomposeFormula(~ I(x1^2))` gives `c("x1","x1")`.

**Question 2: a per-row dropdown (none, log, IHS).**
- **(a) It is valid YAML in tame mode.** **[verified: the probe compiled]** The shape is an `Array` of `Group` (a `Variable` and a `List`) shown by a `ListBox` with `columns` holding a `VariableLabel` and a `ComboBox` template. jmv's ANOVA and ANCOVA `contrasts` use exactly this, and linReg's `refLevels` is close. The compiler does not check column templates, so a typo there compiles.
- **(b) Keeping the rows in step with the Covariates box needs JavaScript.** **[verified: source]** jmv fills `contrasts` and `refLevels` from JS events, and no schema property ties one option's rows to another's.
  - **The only route without JS** is to make the list a drop target inside the VariableSupplier. A dropped covariate creates a row, and its dropdown takes the template's `default`.
  - **[verified: the probe's generated header]** On the R side a missing value becomes the default, an explicit NULL stays NULL, and an unknown string is not rejected. So the `.b.R` must treat NULL as none and validate the value itself.
- **(c) Both series** have the same controls and the same row, drop and `persistentItems` logic **[verified: source]**.

**Question 3: how a Terms option reaches R, and what syntax mode prints.**
- **The value is a list of character vectors,** one per term, for example `list("x1", c("x1","x2"), c("x1","x1"))` **[verified: source; dev.jamovi.org, `api/option-terms`]**.
- **jmvcore validates nothing in it.** **[verified: source]** `OptionArray`'s check is empty. The analysis must check that each term's variables are in the model.
- **Syntax mode prints a formula.** jmvcore's `composeFormula()` gives `modelTerms = ~ x1 + x1:x2 + I(x1^2) + \`my var\`` **[verified: test]**. Interactions use `:`, a repeat prints as `I(x^2)`, and names that are not syntactic are backquoted. A value equal to the default prints nothing (`Analysis$.sourcifyOption`).
- **The generated analysis function accepts a formula** for every Terms option (`if (inherits(x, "formula")) x <- jmvcore::decomposeFormula(x)`, emitted by the installed compiler) **[verified: source]**.
- **`~ x1*x2` decomposes to `list("x1","x2")`: the interaction is silently dropped** **[verified: test]**. An R user must write `~ x1 + x2 + x1:x2`. The README's syntax section says so, and the round-trip test uses the `:` form.
- **jmvcore puts a term's variables in canonical order** (`c("x1","x2","x1")` comes back as `c("x1","x1","x2")`), and the client treats `x:z` and `z:x` as the same term. So the engine compares terms as sorted sets (`term_repeated`).

**Other findings:**
- **jmv's linReg keeps its Model Builder in step only through JavaScript** (`ui\linreg.js`) **[verified: source]**:
  - it refills the supplier from Covariates and Factors;
  - it removes every term containing a removed variable;
  - it appends new variables as main effects;
  - it sorts the terms by length.

  Without JS, a removed covariate's interactions stay in the option **[inferred]**. The `.b.R` must then leave such a term out, with the INFO `term_variable_missing` (Section 7.3).
- **The module's VariableSuppliers set `persistentItems: false`,** so a variable placed in Covariates disappears from the supplier **[verified: source]**. A model-terms box in the same supplier would need `persistentItems: true`, or a separate supplier.
- **Not new: `OptionVariables` prints names with spaces unquoted,** as `vars(x1, my var)` **[verified by the agent's run]**. That is 1.0.0 behavior for every Variables option, unlike the Terms formula, which quotes. Section 15, OD-16 (d).

**What stays inferred** is settled by a probe module in both series (Section 15, OD-16):
1. the power box, and what Interaction, Main Effects, the arrow and drag-and-drop produce for $x$ at power 2;
2. a saved or default $x^2$ displaying as x²;
3. whether a dropped transformation row arrives as `none` or NULL, and survives saving;
4. terms and transformations surviving the renaming and deletion of a column.

---

## 14. Phases (B3, item 3)

### 14.1 The phases, stops and effort

The phases are the plan's (Plan S10; CLAUDE.md, "Version 1.1.0"), named X0 to X9 at Stop 1 (OD-14). Effort is in Claude Code working days. The plan's original estimate is next to the revised one, which the owner accepted at Stop 1 (OD-15); the plan's Section 10 total now gives the revised total.

| Phase | Work | Done when | Stops | Plan | Revised |
|---|---|---|---|---|---|
| L1 | The lessons pass: CLAUDE.md and the plan (done, commit `7221334`) | committed | | ~1 | done |
| X0 | This specification; the inventory; the control and outcome checks | the owner approves | **Stop 1** | ~1 | 1 |
| X1 | Stata behavior (Section 9.3) and references: 74a, 75 to 85 (Stage A, then Stage B); the `marginaleffects` check first | every grid and edge case agrees under the decision rule | the report; DECISION NEEDED for any finding against this specification | 2 to 2.5 | 3 to 4 |
| X2 | First the capture (Section 10.1); then the engine, its record and `test-terms-engine.R` | the engine's tests pass | the report | 1.5 to 2 | 1.5 to 2 |
| X3 | The engine in every analysis (`prep_design()` replaced); the invariance checkpoint (Section 10.2) | `identical()` everywhere; the suite, every pipeline and the UI suite byte-identical | the report; **any difference stops the work** | 2 to 3 | 2 to 3 |
| X4 | Effects and tests through the record (Sections 3.2 to 3.9) in six margins files, plus new linear and panel margins; the Poisson Notice; the ±Inf guard and the CONVENTIONS 4 amendment | the tests pass; margins of main-effects models within the R3 class | the report | 3 to 4 | 4 to 5.5 |
| X5 | Log and IHS outcomes (Sections 3.10, 3.11) | the tests pass against pipeline 85 | the report | 1.5 to 2 | 1.5 to 2 |
| X6 | The jamovi layer: Model Builder, transformations, options, results, Notices, versions, headless tests, the syntax round trip, the README's R-equivalent blocks; build and install in 2.7.41 | the tests pass; the module builds and installs (hard rules 2 and 7) | the report | 1.5 to 2 | 2.5 to 3.5 |
| X7 | Hardening: edge rows T01 to T28 (run from ten new files, Section 11), the auxiliary-fit audit, pipeline 86, the full suite | the suite passes with the 8 known skips | **Stop 2** (one batched findings stop, only if something new appears) | 1 to 1.5 | 1 to 1.5 |
| X8 | UI items (Section 14.4), the 1.0.0 files, both series | the item files pass in both series | the report | 2 to 3 (with X9) | 2 to 2.5 |
| X9 | README and NEWS, the README's guidance for outcomes with zeros and with negative values included (Section 15, X5-A); release step 1; the gate from a fresh clone; release step 3 | `release-1.1.0` on `main`, pushed when the owner says | the owner approves the release | (with X8) | 1 to 1.5, plus the gate |
| **Total** | | | | **16 to 22** (the phases add to 16.5 to 22) | **20 to 26.5**, plus the gate (accepted at Stop 1) |

**The gate** reruns every pipeline (as R0-D7 did at 1.0.0): about 15 h of scripts plus the new pipelines 74a to 86 (estimated 3 to 5 h, Stata included). It also runs `test_local()`, about 47 min plus the new tests (estimated 15 to 25 min), and the UI suite, about 3 h per series plus the new items (about 30 to 40 min per series). Expect about 28 to 32 h, against the plan's original 24 (accepted at Stop 1, OD-15).

### 14.2 The correspondence with the phase template (CLAUDE.md, "Version 1.1.0")

| Template phase | 1.1.0 | Departure and reason |
|---|---|---|
| 0. Feasibility and exploration | X0's code checks (this section) and X1's Stata behavior (Section 9.3) | Split: the code side before the specification, Stata after it (Section 1.3, exception 1) |
| 1. Specification | X0 | |
| 2. References (Stage A, Stage B) | X1 | Pipeline 74, the capture, runs in X2 and X3, not X1, because it captures the unchanged code just before it changes |
| 3. Estimator | X2, X3, X4, X5 | Split into four, with X3's invariance checkpoint inside it, because 1.1.0 changes every analysis at once. The template's Monte Carlo moves to X7 |
| 4. jamovi layer | X6 | |
| 5. Click-through items | X8 | |
| 6. Fresh-clone check | X9 (the gate) | |
| 7. Release | X9 | |
| (none) | X3's checkpoint; X7's hardening | No counterpart: the template adds one model, where 1.1.0 rebuilds the core under all eleven |

**What the code suggests** (B3, item 3):
1. **X3 is narrower than eleven rewrites.** All eleven analyses build $X$ through one function (Section 13.1), so X3 replaces one function and checks eleven callers. The cost is in the callers' assumptions about keys: `term_key_cov()` and `term_key_fac()` patterns in `binreg_factor_columns()` (`R/binreg_margins.R:19-27`), `slope_rows`, the ordered model's `vary_keys`, the ZI `eq:inflate|` prefix, and the panel's `time:` and `mean:` keys. With no terms those keys are 1.0.0's, so X3 stays invariant. X4 meets them when products appear.
2. **X4 is the largest phase.** Six margins files share one pattern (Section 13.2), and the multinomial probit's derivative and the ZI two-equation slope are the hardest cases. Linear and panel margins are new tables, and the LR term tests need restricted refits in nine analyses (the generalized ordered model's and ZINB's included).
3. **The `.init()` rows** of every layer come from `ols_terms()`. In X6 they must come from the engine's labels, computed from names and levels alone (Section 13.1).
4. **The phase names collided.** "I0" to "I7" already named Interval Regression's phases (TOBIT_SPEC, and CLAUDE.md's "I6 gate"), and `validation/exploration/` already holds `i0_*.R` and `i0_stata_*.do` from that work. At Stop 1 the owner renamed 1.1.0's phases X0 to X9, in the plan, CLAUDE.md and this specification (OD-14). Interval Regression's I0 to I7 and the existing history keep their names. 1.1.0's exploration files take the prefix `x11_` (for example `x11_stata_margins.do`), and its work folders are named `x<n>_work`. The X0 work folder of this specification's checks was created before the rename, as `i0_1_1_work`, and keeps that name.

### 14.3 The revised estimate (B3, item 4)

Nothing in the plan is impossible with this code. Three phases are costlier than the plan's estimate:
- **X1:** eleven analyses × five term kinds × every SE type and weights × MEM, conditional effects, differences, turning points and tests, plus pipeline 85's transformations. 1.0.0 took a phase per analysis for less. Revised to 3 to 4 days.
- **X4:** as Section 14.2, item 2. Revised to 4 to 5.5 days.
- **X6:** new tables in all eleven layers, two new tables of margins in two analyses, the outcome tables, the `.init()` rows from the engine, and ten README blocks with tests. Revised to 2.5 to 3.5 days.

One phase is cheaper: **the Poisson and negative binomial changes in X4.** 1.0.0 already allows non-integer Poisson outcomes and refuses them for NB2, ZIP and ZINB (Section 5.2). Only the Poisson Notice's wording changes.

### 14.4 Click-through items (Plan S9)

In each of the eleven item files, both series. Every number is checked against an `expected.R` source, an estimator call or a reference; no number is written into an item file (CLAUDE.md, "UI suite"):
1. build an interaction in the Model Builder (covariate × covariate; factor × covariate where the file has a factor);
2. add a square (through the Model Builder or the fallback box, Section 13.6);
3. transform a covariate (log, then IHS) and, in Linear and Panel Regression, the outcome;
4. remove a main effect that a term uses: the `hierarchy` Notice;
5. conditional marginal effects at the defaults and at user values, with the differences;
6. turning points (ordered and multinomial: the `turning_point_not_monotone` Notice);
7. both term-test tables;
8. **a file saved with 1.0.0,** reopened. Eleven files, one per analysis, saved at X8 from the `release-1.0.0` build in a scratch install, kept outside the repository beside the existing legacy files (`../count_070.omv`, `../clickthrough_test.omv`), and named in each item file's `legacy:` block. The item checks that the file opens with its 1.0.0 options and results and that the new options sit at their defaults.

About 8 items per file, 88 in all. Each item file's syntax-mode item gains a setting with terms (`uitest/run_syntax.R`).

---

## 15. Decisions settled at Stop 1 (the owner, 2026-11-14)

X0 left sixteen decisions to the owner (OD-1 to OD-16), plus OD-17 on CLAUDE.md's wording. The owner settled them at Stop 1. Each is listed with the decision, and the body of this specification has been brought into line with it.

**OD-1 (B1, item 3). Tables that act one column at a time.** **Approved as recommended:** Section 13.3's rules.
- Ratio tables keep $e^b$, with the `ratio_product` footnote.
- The Brant test and the Mundlak means stay per column, products included.
- The multinomial predictor tests' rows become the model's terms.
- The marginal-effects tables and the Tobit comparison table get one row per base variable.

**OD-2 (B1, item 4). The Vuong test.** **Approved as recommended:** none exists (Section 5.3), so nothing changes.

**OD-3 (B1, item 5; Plan S6, item 2). The Poisson Notice for a non-integer outcome.** **Approved as recommended:** every output is kept, and the Notice is reworded to the plan's content (Section 5.2), with every copy updated in the same change (standing rule 3).

**OD-4 (B1, item 5; Plan S6, item 4). Infinite values.** **Approved as recommended:**
- (a) ±Inf is treated as missing in every variable: `rejectInf: false` on every Variable(s) option, NA in `prep_sample()`, the INFO `infinite_as_missing`. The CONVENTIONS 4 and 9 amendment of Section 5.1 is written in X4;
- (b) Interval bounds: −∞ in a lower bound and +∞ in an upper bound are taken as open, the same as missing. +∞ in a lower bound or −∞ in an upper bound is rejected (`interval_bound_infinite`; Section 5.1).

**OD-5 (plan against the code). Labels of factor products.** **Approved as recommended:** `f1: High × x2` and `f1: High × f2: Low`, in place of the plan's `f1 = High × x2` (Section 2.4).

**OD-6 (plan against the code). The order of main effects.** **Approved as recommended:** main effects in 1.0.0's order (covariates in box order, then factors in box order), whatever the Model Builder's order, and the declared terms after them in declared order (Section 2.4).

**OD-7 (plan silent). Marginal effects in Linear and Panel Regression.** **Approved with one change at Stop 1; settled differently after X1** (the owner, 2026-11-14).
- **At Stop 1:** Linear Regression, and Panel Regression's pooled, between and random-effects estimators, get the full set: AME, MEM, Predictive Margins, conditional effects, their differences and turning points, off by default. Under fixed effects and first differences, Panel Regression was to show AMEs, conditional effects, their differences and turning points, but no Predictive Margins and no MEM, on the ground that those need the unit effects that FE and FD remove. Added with the decision: edge-matrix row T26 (Section 12), and X1's check of what Stata's `margins` does after `xtreg, fe` (Section 9.3, item 7).
- **X1 contradicted the ground** (Section 9.5, item 7): no margin after `xtreg, fe` uses the unit effects; the MEM is a derivative and needs none; `margins f` reports levels of the linear prediction with `_cons`, the average of the unit intercepts over the rows.
- **Settled after X1:**
  - the MEM is shown under fixed effects and first differences. It is a derivative and needs no unit effects; it equals the AME only when no covariate is transformed;
  - Predictive Margins are shown under fixed effects, as Stata does, with the footnote `pmAverageUnit`: "Levels for the average unit: the intercept is the average of the unit intercepts over the rows.";
  - Predictive Margins are withheld under first differences only, where the intercept is a trend and there is no level; `panel_no_levels` says that and names only first differences;
  - pipeline 84 uses `noestimcheck` for conditional effects at values of a time-invariant moderator, which Stata's `margins` otherwise calls not estimable, and the X9 README's Stata table says so;
  - the AME of an absorbed time-invariant variable stays blank (`effect_not_identified`), a departure from Stata, whose `margins, dydx(*)` reports it with the absorbed main effect taken as 0. The X9 README records the departure (CONVENTIONS 2.3).
- Sections 4, 6.1, 6.3, 7.3, 9.2, 9.3 (item 7) and 12 (T26) follow the settled rule.

**OD-8 (plan silent). Predictive margins for covariates.** **Approved as recommended:** factor levels only in 1.1.0 (Section 3.5).

**OD-9 (plan says "two of them"). Which differences between conditional effects.** **Approved as recommended:** each moderator value against the first, as Stata's `r.` contrasts (Section 3.7).

**OD-10 (plan silent). Turning points.** **Approved as recommended:**
- (a) a turning point only when $x$ enters as $t(x)$ and $t(x)^2$ and in no other term; otherwise the INFO `turning_point_depends`;
- (b) the "unreliable near zero" footnote on every Turning Points table (Section 3.8).

**OD-11 (plan silent). A log outcome's percentage effect for a factor level with interactions.** **Approved as recommended:** the average over rows of $100(e^{\Delta_i} - 1)$, which equals $100(e^b - 1)$ without interactions (Section 3.10).

**OD-12 (B3, item 1). The units-check threshold.** **Approved as recommended:** material when any elasticity changes by more than 10% of its value, or changes sign, with the outcome in hundreds; an absolute change when $|\xi_1| < 10^{-8}$ (Section 3.11).

**OD-13 (B3, item 2). The capture of 1.0.0's design matrices.** **Approved as recommended:** Section 10.1, kept in `%USERPROFILE%\Desktop\jamovi_dev\x3_capture_1_0_0\` with a `SHA256SUMS`. X2 confirms the two inferred behaviors by counting the calls captured.

**OD-14 (B3, item 3). Phase correspondence and names.** **Settled differently from the recommendation.**
- 1.1.0's phases are renamed **X0 to X9** wherever they refer to 1.1.0: the plan (a mechanical rename of the phase names, approved for the Stop 1 commit), CLAUDE.md's "Version 1.1.0" section, and this specification.
- Exploration files take the prefix `x11_`, and work folders for 1.1.0 are named `x<n>_work`.
- Interval Regression's I0 to I7 and the existing history are untouched.
- The correspondence table of Section 14.2 is kept, with the new names.

**OD-15 (B3, item 4). The revised effort.** **Accepted:** 20 to 26.5 working days plus a gate of about 28 to 32 h. The plan's Section 10 total and Section 14 match.

**OD-16 (B2). The controls.** **Approved as recommended:**
- (a) **The JavaScript rule is changed:** one shared helper plus one thin file per analysis that needs it, modeled on jmv's `linreg.js`, each covered by UI items. CLAUDE.md's "No JavaScript" bullet says so (Section 6.2).
- (b) Squares: the probe module at the start of X6 decides between the power box (`higherOrders: true`) and the "Squared terms" box.
- (c) Transformations: the `contrasts` shape, NULL treated as none, unknown values rejected (Section 6.1).
- (d) Syntax mode:
  - the README says terms are written `x1:x2`, because `~ x1*x2` loses the interaction;
  - the formula decomposition is recorded as a candidate upstream report (Section 16);
  - the unquoted names with spaces in `vars()` are recorded and not worked around in 1.1.0.

**OD-17 (Part A of X0). CLAUDE.md's wording.** **Approved, with the owner's texts:**
- standing rule 5's last sentence names the three skip paths of `test-syntax-roundtrip.R`;
- standing rule 9 limits N1's exact-fit rule to OLS-type and panel estimators, and keeps the Tobit family's `perfect_fit` rejection;
- release step 2's `tscon` lesson is attributed to the owner, from the planning of the 1.0.0 gate (RELEASE_1_0_PLAN.md Section 4).

**Decisions after X1** (the owner, 2026-11-14, on the X1 stop of that date; Section 9.5):
- **X1-A.** OD-7 as settled after X1 (above).
- **X1-B. The base point of the IHS factor percentage effect.** $\bar y$ is kept: the reference level's prediction in the paper's equation (10) is set to $\bar y$, and the Elasticities table's footnote names the base (Sections 3.11, 6.3).
- **X1-C. The Brant test's Stata reference in pipeline 77.** Brant's formula, computed in the do-file from binary logits fitted at tolerance(1e-14); `brant, detail` is reported as a cross-check. SPost13's `brant` fits its logits at `logit`'s default tolerance (`brant.ado`, line 52), which moved one statistic by $2.8 \times 10^{-6}$ in X1. The decision rule is unchanged.
- **X1-D. `decomposeFormula()`.** Every finding of the X1 check is recorded in Section 16 and goes into the README warning planned for X9 (Section 5.4).
- **X1-E. CLAUDE.md** ("Common commands"): `hold_awake.ps1` is started by the repository root's absolute path, never `$PWD`, and its log is checked for a new row within 10 s. Committed on its own ("CLAUDE.md: hold_awake started by absolute path").

**Decisions after X1's Part 2 stop** (the owner, 2026-11-15, on the stop of 07:52 that day; Section 9.5):
- **X1-F. Stata's numerical `dydx()`** (pipelines 77 and 81, and 78 or 85 if they show it): 82's precedent, fully. In those blocks the Stata side computes each margin and its Jacobian from the analytic derivatives in Mata (`validation/terms_stata_mi.do`, alongside `terms_stata_mata.do`) and posts `margins`' own result as a cross-check (`x_<block>`), not as the reference. The decision rule is unchanged.
- **X1-G. The multinomial probit's R reference** runs its cases in worker processes (`mc_run()`, `validation/mc_parallel.R`), with output byte-identical whatever the number of workers, checked on one probit block with 1 worker and with 8. Then (the owner, 2026-11-15, when 78b's probit cases still needed more than a day): its margins' delta method takes **analytic Jacobians**, built from the derivatives `tm_mnp_rows()` returns (`tm_mnp_jac_avg()`, `tm_mnp_jac_cov()` in `terms_r_lib.R`), the R side still independent of the module's code; checked against the numerical Jacobians on one block before use (Section 9.5).
- **X1-H. The decision budget.** The four choices of the stop are accepted as made: the R references' delta method by numerical Jacobians in SE-scaled parameters; `set type double` in `terms_stata_lib.do`; `trlr`, truncated regression's LR refit by dropping the tested columns and polishing with limml; script 74a's design, x3's turning point kept at 3. The budget restarted at zero.
- **X1-I. The specification questions:**
  - margins at an empty cell (T03 and every empty-cell case): the module blanks exactly the margins Stata reports as not estimable, with `effect_not_identified`; the references keep the `noestimcheck` values and Stata's estimability flags (Sections 2.7, 3.3 to 3.7; T03);
  - ZIP and ZINB: a variable's test takes both equations (`tvar_both`), with a footnote naming them (Section 3.9);
  - first differences: the AME and MEM average over the levels of every row that enters a difference (`ame_all`, `mem_all`; Section 4);
  - the Mundlak model's margins hold the unit means fixed, as Stata does (Section 4);
  - an IHS covariate under a log outcome is allowed, and pipeline 85 references it (Section 3.10);
  - a factor in a product without its own main effect keeps Section 2.3's first-level coding; the departure from Stata's default is recorded for the X9 README (Section 2.3);
  - T07 (a variable whose every column is omitted) as posted: its effects posted as omitted.
- **X1-J. 1.0.0's `atmeans` references carry float rounding of about $10^{-8}$** (Section 9.5, F1): recorded here and in RELEASE_1_0_PLAN.md (Section 1.14) as a known property. Nothing in those references changes (hard rule 1).

**Decisions on pipeline 85's failures** (the owner, 2026-11-15, on the report of that afternoon; Section 9.5):
- **X1-K.**
  - the generalized ordered models' margins in 85 come from `terms_stata_mi.do`, as in 77 (X1-F);
  - truncated regression's LR refits in 85 use 82's `trlr`;
  - first differences' Predictive Margins are neither posted nor compared (OD-7 as settled after X1; Section 4);
  - the percentage effects' p-values in the linear analyses are t on the residual df, as Section 3 says (85 had z after `xtreg, fe` and `be`);
  - the R references' Jacobian step is fixed in the R code (`terms_r_lib.R`'s `tm_delta`; Section 9.5);
  - turning points: always on the term's scale; in units of $x$ only when finite, otherwise blank with a footnote; a footnote when the turning point lies outside the observed range of its variable (Section 3.8; footnotes `turning_point_units_blank` and `turning_point_outside`, Section 7.3; edge row T27).

**Decisions on the X1 stop of 2026-11-16, 03:48** (the owner, 2026-11-16; the three choices of that report, all accepted):
- **X1-L.**
  - the multinomial probit's analytic Jacobians (X1-G) are accepted. The check's 1e-8 is met on the SEs (7.1e-11) and on the Jacobians' elements in absolute terms (1.1e-11); the evidence is the numerical Jacobians' convergence to the analytic ones as they get more accurate, and Stata's independent analytic engine agreeing with the R values to 3.4e-10 (Section 9.5). An element-by-element relative 1e-8 was the owner's error in the instruction, not a failure;
  - the Jacobian step's fix in the shared `tm_delta` (`terms_r_lib.R`), with every pipeline rerun, is accepted;
  - the percentage effect of an IHS covariate under a log outcome (85's `pct` block, row `wealth`) is 100 times its AME per unit of the variable, $100\,\hat b\,\overline{1/\sqrt{x^2+1}}$ (weighted mean over the rows used), with its estimate and SE; its wording in the module is settled at Stop 2.

**The decision at the start of X5** (the owner, 2026-11-17):
- **X5-A. The IHS stays.** The owner considered removing the IHS outcome in favor of Poisson Regression with robust standard errors, and decided to keep both the IHS outcome and IHS covariates as specified, because students will use the module in their own research.
  - The IHS outcome (Section 3.11) and IHS covariates stay as specified.
  - The units check stays as specified: the outcome divided by 100 (Section 3.11).
  - The X9 README gives guidance for outcomes with zeros and with negative values (Section 14.1, X9):
    - for $y \ge 0$, Poisson Regression with robust standard errors;
    - for an outcome with negative values, such as net worth: the percentile rank of the outcome; the components modeled separately with Poisson Regression; the probability of a positive value; and IHS results compared across several scales of the outcome.


**Stop 2** (the owner, 2026-11-17, on X7's Stop 2 list, `jamovi_dev\reports\2026-11-17_2308_X7-stop2.md`; Section 10.9):
- **Accepted as found:**
  - X7-D1, the fix (a rejection or an error inside a restricted LR fit blanks only its row);
  - X7's three choices (T03 in the eight columns without estimability flags; pipeline 86's design values; its target, the true value on each replication's own rows) and its commits `52697a3` and `133e25e`;
  - X7-F1 and X7-F2 (T08 and T10 as for main effects; Section 12);
  - X7-F4 (no numeric run-time limit);
  - X7-F5 (Sections 11 and 14.1 are updated at X9).
- **Accepted as drafted:** every wording of the Stop 2 list but those below. Their Stop 2 marks in Section 7 are removed: they are settled.
- **Changed:**
  - **X7-F3:** the Elasticities and Units Check tables are blank whenever the mean of the outcome is not clearly above 0, $\bar y \le 10^{-8}\,\mathrm{SD}(y)$, a negative mean included. The coefficient table stays, `ihs_units` does not fire, and a new INFO, `ihs_mean_not_positive`, says why (Section 7.3).
  - **X7-F6:** `tests/testthat/test-edge-matrix.R` split by column, as X7's edge-terms files are; `edge_matrix_expected.csv` unchanged.
  - **R2, `log_domain_outcome`:** the one-row form (X7-F7), "ln({dep}) needs values above 0, but 1 row used has {dep} at or below 0. Use the inverse hyperbolic sine (IHS), or model {dep} with Poisson Regression, which accepts zeros."
  - **N2, `hierarchy`:** "This is almost always a mistake" becomes "This is usually a mistake".
  - **N6, `moderator_extrapolates`:** one value, "The value {v} lies outside the observed range of {u} ({min} to {max}). Effects there extrapolate beyond the data."; several, "The values {v} lie outside …".
  - **N10, `panel_no_levels`:** "First differences removes every level:" becomes "Taking first differences removes the levels:".
  - **F12, `var_tests_both_equations`:** "Each row tests the variable's coefficients in both the count and the inflation equations, jointly."
  - **F13, `term_test_unavailable`:** "The likelihood-ratio test of {term} is not available: the model without it could not be estimated."
  - **F14, a variable's test unavailable, Tests of Each Variable only:** "The likelihood-ratio test is not available: the model without {x} could not be estimated." 1.0.0's multinomial predictor-test text is unchanged, so 1.0.0's output stays the same.

---

## 16. Candidate upstream reports (recorded for the owner; nobody has been contacted)

In the style of RELEASE_1_0_PLAN.md Section 1.13, problems in other software found in 1.1.0's work, recorded with no report sent:
- **jmvcore 2.7.35's `decomposeFormula()` drops interactions written with `*`.**
  - `jmvcore::decomposeFormula(~ x1*x2)` returns `list("x1", "x2")`. The interaction `x1:x2` that R's formula notation implies is silently lost, while `~ x1 + x2 + x1:x2` returns the three terms **[verified: test, 2026-11-14]**.
  - Every analysis function the jamovi compiler generates passes a formula for a Terms option through `decomposeFormula()` (Section 13.6). So an R user who writes `modelTerms = ~ x1*x2` in syntax mode gets a model without the interaction, and no message.
  - **X1's check** (`validation/exploration/x11_r_decompose.R`, 2026-11-14; X1-D), against the terms R's own `terms()` expands each formula to **[verified: test]**:
    - `~ x1*x2*x3` returns `x1 + x2 + x3`: all four interactions are lost;
    - `~ (x1 + x2 + x3)^2` returns the three names `(x1`, `x2` and `x3)^2`, which `composeFormula()` writes back as `` ~ `(x1` + x2 + `x3)^2` ``: the model is garbled. An analysis given that formula fits x2 alone and leaves out the other two, each with the INFO `term_variable_missing` ("(x1 was left out: (x1 is not among the covariates or factors."). Corrected at X9 (finding X9-F1, Section 10.11) from "one term named `(x1 + x2 + x3)^2`", after a run on jmvcore 2.7.35;
    - `~ x1*f1 + x2` returns `x1 + f1 + x2`, and `` ~ x1*`my var` `` returns `x1 + my var`: the product is lost whatever the variables' types or names;
    - `~ x1 + x1:x1` returns `x1 + x1:x1`, a square, where R's `terms()` reads `x1:x1` as `x1`;
    - kept as written: `~ x1 + x2 + x1:x2`, `~ x1:x2`, `~ x1 + x2 + x2:x1` (the variables in the order written), `~ x1 + I(x1^2)` (as `x1:x1`, a square), `` ~ x1 + `my var` + x1:`my var` ``, and `~ x1 + log(x2)`, which keeps `log(x2)` as the name of a variable.
  - 1.1.0 works around it in the README (OD-16 (d); Section 5.4).
  - Not sent.

## References

The plan's references (Plan S13), cited here: Ai and Norton (2003); Bellemare and Wichman (2020); Aihounton and Henningsen (2021); Chen and Roth (2024); Mullahy and Norton (2024); Mize (2019); Wilson (2015). Those the plan lists as "to confirm in X0" (Duan 1983; Manning 1998; Brant 1990; Williams 2006; Croissant and Millo 2008; Arel-Bundock, Greifer and Heiss 2024; the Stata manuals) were **not** confirmed in X0: no source was opened. They stay unconfirmed until X1, which reads each one it relies on. X1 read Bellemare and Wichman in the February 2019 working version on the first author's site (the published 2020 version could not be opened; Section 3.11) and relied on Stata 19's own `margins`, `nlcom`, `summarize`, `xtreg` and SPost13's `brant.ado` source.
