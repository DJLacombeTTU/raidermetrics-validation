# LOGIT_SPEC.md: Binary Regression (Logit/Probit)

The second analysis in the `raidermetrics` module, for version 0.3. It gives students logit and probit with the standard-error choices, probability weights and marginal effects that Stata's `logit`, `probit` and `margins` provide, which jamovi's built-in logistic regression lacks (Section 1, "Relation to jamovi's Binomial Logistic Regression").

Status: approved by the owner (Phase L1), 2026-10-28. It records the owner's decisions from the L0 and L1 instructions and from the reviews of the first and second drafts. No owner decision is open. The behaviors still to be explored in L2, and the jamovi checks due in L4, are marked where they arise.

Every Stata behavior cited here comes from `validation/12_stata_binary_behavior.do` (exploratory, committed at `bbae928`; log in `validation/output/12_stata_binary_behavior.log`), run in Stata 19 SE. The do-file builds the binary outcome `ybin` from `sim_ols_pw.dta`, with 600 events in 2,000 rows (30.00%). Findings are cited by their letter, for example (L0 b). Behavior that L0 did not explore is marked "not explored in L0", and L2 explores it before anything is implemented. The convergence check of Stata's default fits is `validation/13_stata_binary_convergence.do` (L1; log in `validation/output/`).

### Conventions and exceptions

This analysis follows `CONVENTIONS.md`, cited below as "CONVENTIONS n":
- Section 1, "The model": inference and convergence follow CONVENTIONS 3, and data handling and weights follow CONVENTIONS 4.
- Section 2 follows CONVENTIONS 6.2, with every R entry verified by running R.
- Section 3 follows CONVENTIONS 5 (messages and labels), 6 (bridges) and 8 (shared building blocks).
- Section 4 follows CONVENTIONS 7 (validation).

Departures from Stata and R are made under CONVENTIONS 2.3, and each is recorded in Section 2, in the README's known behaviors (L7) and in the message the user sees:
- the outcome-coding rule;
- the rejection of quasi-complete separation;
- the rejection of weights with model-based SEs;
- the rejection of separation by a combination of covariates, which Stata fits with a note (L2 case i);
- the reference level when it predicts perfectly: the next level present, where Stata uses the last level (L2 case h);
- dropping negative weights with a Notice, where Stata's `logit` stops with r(402) (L2 case m).

The log-likelihood label departs from Stata under CONVENTIONS 5 instead (Section 1, "Inference").

Exceptions and additions to CONVENTIONS, each with its reason:

1. **Classification and AUC are also hidden with weights.** CONVENTIONS 4 hides only the likelihood statistics used for inference or model comparison (AIC, BIC, LR tests). This spec also hides the classification table and AUC, which need no likelihood. Reason: they describe the unweighted sample rather than the population the weights represent, Stata refuses both after a pweighted fit (L0 k), and a weighted version would match neither Stata nor R.
2. **The "R equivalent" block (CONVENTIONS 6.4)** was planned but not designed here. It was built in R2a's form in R2b of version 1.0.0, on 2026-11-12 (Section 3, "R equivalent"; RELEASE_1_0_PLAN.md).

---

## 1. The model

$y_i \in \{0, 1\}$ is the outcome, $x_i$ the $k$ columns of the design matrix including the intercept, $\eta_i = x_i'\beta$ the index, and $F$ the link's distribution function: $\Lambda(\eta) = 1/(1+e^{-\eta})$ for logit and $\Phi$ for probit, with density $f$. $w_i > 0$ is the probability weight, with $w_i = 1$ when unweighted. $n$ is the number of rows used, $W = \sum_i w_i$, and $G$ is the number of clusters. The log likelihood, or pseudo-likelihood with weights, is

$$\ell(\beta) = \sum_i w_i \left[ y_i \ln F(\eta_i) + (1-y_i) \ln\{1-F(\eta_i)\} \right].$$

Write $\lambda_i$ for the derivative of row $i$'s term with respect to $\eta_i$, and $h_i$ for minus its second derivative:

- Logit: $\lambda_i = y_i - \Lambda(\eta_i)$ and $h_i = \Lambda(\eta_i)\{1-\Lambda(\eta_i)\}$.
- Probit: $\lambda_i = \phi(\eta_i)/\Phi(\eta_i)$ if $y_i = 1$ and $-\phi(\eta_i)/\{1-\Phi(\eta_i)\}$ if $y_i = 0$, and $h_i = \lambda_i(\lambda_i + \eta_i)$.

The score of row $i$ is $g_i = w_i \lambda_i x_i$, and the observed information is $H = \sum_i w_i h_i x_i x_i'$. For logit, $H$ equals the expected information. For probit it does not, and the difference matters (L0 b).

### Estimation

Newton–Raphson on $\ell$ with the observed information $H$, as implemented in L3 (`R/binreg_ml.R`; owner decisions of the L3 design review):
- **Start:** $\beta = 0$, with the intercept set to $F^{-1}(\bar y_w)$.
- **Step-halving:** the step $d = H^{-1}g$ is halved, up to 30 times, until $\ell(\beta + td) \ge \ell(\beta) - 10^{-12}(1 + |\ell|)$.
- **Equilibration:** every factorization and inverse of $H$ is computed on $D^{-1/2} H D^{-1/2}$, with $D = \operatorname{diag}(H)$, and the step and $H^{-1}$ are mapped back to the original scale. So the iteration, and the condition number used by `separation_combination`, are unchanged when a covariate is rescaled.
- **Numerical stability:** the log likelihood, the probit inverse Mills ratio and the probit Hessian weights are computed on the log scale (`plogis` and `pnorm` with `log.p = TRUE`), so they stay finite at $|\eta| > 37$. The probit weights $\lambda(\lambda + \eta)$ are clamped to $[0, 1]$, their true range.

**The convergence rule.** The fit has converged at the current $\beta$ when both of the following hold, with $d$ evaluated at that $\beta$:
- $g'H^{-1}g \le 10^{-20}$ (Stata's `nrtolerance()` default bounds the same quantity at $10^{-5}$);
- $\max_j |d_j| / \sqrt{(H^{-1})_{jj}} \le 10^{-8}$.

The estimate is that $\beta$, and the model-based variance is $H^{-1}$ there. By Cauchy–Schwarz, $|d_j| \le \sqrt{g'H^{-1}g}\,\sqrt{(H^{-1})_{jj}}$, so the first condition alone bounds every remaining step by $10^{-10}$ model-based SEs. The second condition is therefore implied, and is kept as a guard. Section 5, test 6, checks that three further Newton steps move no coefficient by more than $10^{-9}$ of its SE.

**The limit:** 300 iterations, Stata's `c(maxiter)`. A fit that has not converged by then, and does not meet the `separation_combination` conditions, is rejected with `not_converged`.

These thresholds are far tighter than Stata's (owner decision; CONVENTIONS 3). Stata's defaults are Newton–Raphson (`technique = nr`), `tolerance(1e-6)`, `ltolerance(1e-7)` and `nrtolerance(1e-5)`, with `c(maxiter) = 300` (L0 j).

`13_stata_binary_convergence.do` measured how far Stata's default fit is from a fit at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`. It did this for each of the ten reference models (logit and probit × OIM, robust, clustered, weighted robust and weighted clustered). Every tight fit converged (`e(converged) = 1`), in one iteration more than the default (5 for logit, 4 for probit).

| Quantity | Largest relative difference, default against tight | Model |
|---|---|---|
| $\hat\beta$ | $2.31 \times 10^{-9}$ | probit, unweighted |
| SEs | $6.65 \times 10^{-10}$ | probit clustered |
| $\ell$ | 0 to the precision shown | all |
| Model $\chi^2$ | $2.06 \times 10^{-9}$ | probit weighted robust |
| AMEs | $1.85 \times 10^{-9}$ | probit, unweighted |
| AME SEs | $4.13 \times 10^{-10}$ | probit OIM |
| Single elements of $\hat V$ | $1.27 \times 10^{-6}$ | probit weighted clustered |

The logit models are all within $6.5 \times 10^{-9}$ for every quantity. Three probit models fail the 1e-8 criterion, each only on single elements of $\hat V$ (the largest relative differences come from small off-diagonal elements):
- clustered, $1.25 \times 10^{-8}$;
- weighted robust, $3.30 \times 10^{-8}$;
- weighted clustered, $1.27 \times 10^{-6}$.

CONVENTIONS 3 requires reference fits whose convergence error is below 1e-8. So every Stata reference fit in L2 uses `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)` (owner decision), and the R reference uses `glm.control(epsilon = 1e-14, maxit = 100)`.

The parity rule is unchanged (PILOT_SPEC Section 3): a relative difference of $10^{-6}$, with the same near-zero fallback. Against Stata's default fit, the coefficients, SEs, test statistics and AMEs of the module would still agree within $2.4 \times 10^{-9}$. Single elements of $\hat V$ would not, which is why the references are tight.

### Standard-error options

| Option | Variance estimator | Stata equivalent | R reference (Section 4) |
|---|---|---|---|
| Model-based (OIM), the default | $H^{-1}$ | `logit` and `probit` (default `vce(oim)`) | logit: `vcov(glm_fit)`. probit: $H^{-1}$ computed by hand |
| Robust | $\frac{n}{n-1} H^{-1}\left(\sum_i g_i g_i'\right) H^{-1}$ | `vce(robust)` | logit: `sandwich::vcovHC(type = "HC0")` $\times\, n/(n-1)$. probit: by hand, with $H$ as the bread |
| Clustered | $\frac{G}{G-1} H^{-1}\left(\sum_g s_g s_g'\right) H^{-1}$, with $s_g = \sum_{i \in g} g_i$ | `vce(cluster g)` | logit: `sandwich::vcovCL(type = "HC0", cadjust = TRUE)`. probit: by hand, with $H$ as the bread |

Every estimator uses the observed-information Hessian, including as the bread (CONVENTIONS 3). The multipliers follow Stata (CONVENTIONS 3; Section 2 gives the R defaults). All three were confirmed in L0 by recomputing Stata's `e(V)` in Mata (L0 b):
- **Robust:** the multiplier is $n/(n-1)$, with mreldif $3.19 \times 10^{-17}$ (logit) and $1.73 \times 10^{-17}$ (probit). The rejected alternatives were a multiplier of 1 ($8.12 \times 10^{-6}$) and $n/(n-k)$ ($3.26 \times 10^{-5}$).
- **Clustered:** the multiplier is $G/(G-1)$ alone, with mreldif $6.49 \times 10^{-17}$. Unlike `regress`, there is no $(n-1)/(n-k)$ factor: including it gives $3.86 \times 10^{-5}$.
- **Probit:** every estimator uses the observed information, both as the OIM variance and as the sandwich bread. The expected information misses by $2.63 \times 10^{-5}$ (OIM), $6.12 \times 10^{-5}$ (robust) and $8.93 \times 10^{-5}$ (clustered).
- **With probability weights:** the same rules hold, and $n$ counts rows, not $W$. Weighted robust gives $1.74 \times 10^{-16}$ and weighted clustered $4.96 \times 10^{-17}$.

Default: model-based (OIM), as in Stata (owner decision). The plain estimator uses the same default.

### Inference

This section follows CONVENTIONS 3.

- **Coefficient tests:** $z = \hat\beta_j/\text{se}_j$, $p = 2\{1 - \Phi(|z|)\}$, and CI $\hat\beta_j \pm z_{(1+c)/2}\,\text{se}_j$. This applies under every SE type, clustered included, which differs from `regress`'s $t$ with $G-1$ degrees of freedom (L0 a: "df row: ., e(df_r) = .").
- **Model test, on $q$ degrees of freedom** ($q$ = the number of identified slope coefficients):
  - under OIM, the likelihood-ratio test $\text{LR} = 2(\ell - \ell_0)$;
  - under robust and clustered SEs, with or without weights, the Wald test $\hat\beta_s'\hat V_{ss}^{-1}\hat\beta_s$.
  - $p$ comes from $\chi^2_q$. On the L0 data, logit OIM gives $\chi^2(4) = 193.083$ and logit robust $166.031$ (L0 c).
- **The null model:** $\ell_0$ is the intercept-only log likelihood, $W\{\bar y_w \ln \bar y_w + (1-\bar y_w)\ln(1-\bar y_w)\}$ with $\bar y_w = \sum_i w_i y_i/W$. It is the same for logit and probit: $-1221.7286$ on the L0 data.
- **Pseudo $R^2$** (McFadden): $1 - \ell/\ell_0$. Stata shows it with weights too (L0 d, Pseudo R2 = 0.0908), and so does the module, as a descriptive ratio (owner decision; CONVENTIONS 4). With weights, a footnote says it is computed from the pseudo-likelihood.
- **Header label:** the fit table labels $\ell$ "Log likelihood" unless weights are set, and "Log pseudolikelihood" with weights, whatever the SE type (owner decision; CONVENTIONS 5). This departs from Stata, which writes "Log pseudolikelihood" under any robust or clustered fit, even unweighted (L0 d). Unweighted, $\ell$ is a true log likelihood whatever variance estimator is chosen afterwards.

Two cases were explored in L2 (`14b_stata_binary_edge_behavior.do`, cases j and k), and the module follows Stata in both, as `ols` follows `regress` (PILOT_SPEC Section 1; owner decision):
- **No predictors ($q = 0$):**
  - **Model-based:** Stata reports "LR chi2(0) = 0.00" with a blank $p$, storing $4.5 \times 10^{-13}$ as rounding noise. The module shows LR $\chi^2 = 0$ on 0 degrees of freedom with a blank $p$.
  - **Robust, clustered and weighted:** Stata reports "Wald chi2(0) = ." with a blank $p$. The module leaves the Wald $\chi^2$ and $p$ blank, on 0 degrees of freedom.
  - Both cases add the `no_slopes` footnote.
- **A clustered $\hat V$ that is not of full rank:**
  - **Stata's rule:** with 3, 5 and 6 clusters and 4 slopes, Stata reports "Wald chi2(1) = .", "Wald chi2(3) = ." and "Wald chi2(4) = 722.51". So the test is blank whenever the rank of $\hat V$ is below $k$, and the degrees of freedom shown are $\max(\text{rank}(\hat V) - 1, 0)$.
  - **The module:** follows the same rule as `ols`, with the `wald_unavailable_rank` footnote.
  - **Rank tolerance:** the rank is read from the sorted eigenvalues of $\hat V$, which script 15 stores for each edge case (Section 4). Mata's `rank()` at its default tolerance counted 3 for the 3-cluster case, where the eigenvalues show 2.

### Odds ratios (logit only)

These form a separate table, matching `logit, or` (L0 g, all exact, $0.00$ mreldif):
- OR $= e^{\hat\beta_j}$, $\text{SE(OR)} = e^{\hat\beta_j}\,\text{se}_j$, and CI $= (e^{\text{lower}}, e^{\text{upper}})$.
- $z$ and $p$ are those of $\hat\beta_j$.
- The intercept row is the baseline odds, with a footnote, as Stata notes "_cons estimates baseline odds."
- The option is disabled under probit, and the table is hidden.

### Marginal effects

All marginal effects use the model's variance matrix $\hat V$ (the chosen SE type) and delta-method SEs, with $z$ tests and CIs as for coefficients (L0 e).
- **Weights:** averages use the weights when they are set (L0 e).
- **Factor-level settings:** $x_i^{(l)}$ is row $i$'s design row with factor $m$'s indicators set to level $l$, and $x_i^{(0)}$ the same with factor $m$ at its reference level.

**Average marginal effects (AMEs)**, core. They match `margins, dydx(*)`.
- For a covariate $x_j$: $\text{AME}_j = \frac{1}{W}\sum_i w_i f(\eta_i)\hat\beta_j$, with Jacobian $\frac{1}{W}\sum_i w_i \{f(\eta_i) e_j + \hat\beta_j f'(\eta_i) x_i\}$.
  - Here $e_j$ is the $j$-th unit vector.
  - $f'(\eta)$ is $\Lambda(1-\Lambda)(1-2\Lambda)$ for logit and $-\eta\phi(\eta)$ for probit.
- For a factor level $l$, the discrete change from the reference level: $\frac{1}{W}\sum_i w_i \{F(x_i^{(l)\prime}\hat\beta) - F(x_i^{(0)\prime}\hat\beta)\}$.
  - Its Jacobian is $\frac{1}{W}\sum_i w_i \{f(x_i^{(l)\prime}\hat\beta)\,x_i^{(l)} - f(x_i^{(0)\prime}\hat\beta)\,x_i^{(0)}\}$.
  - Stata says so in a note: "dy/dx for factor levels is the discrete change from the base level."
- $\hat V_{\text{AME}} = J\hat V J'$.
- **Verified:** these formulas reproduced Stata in all ten L0 cases (logit and probit × OIM, robust, clustered, weighted robust and weighted clustered). The estimates agreed within $2.57 \times 10^{-16}$ and the variance matrices within $3.03 \times 10^{-18}$ (L0 e).
- **Example**, logit OIM: x1 .0851889 (.0094375), x2 −.0634325 (.0071179), Middle .0720717 (.0220104), High .1882679 (.0256701).

**Marginal effects at the means (MEMs)**, recommended. They match `margins, dydx(*) atmeans`.
- The evaluation point is $\bar x = \frac{1}{W}\sum_i w_i x_i$ over every column, so each factor indicator is set to its sample proportion. Stata lists `1.f1 = .4125, 2.f1 = .344, 3.f1 = .2435` (L0 f).
- For a covariate: $f(\bar x'\hat\beta)\hat\beta_j$.
- For a factor level: $F(\bar x^{(l)\prime}\hat\beta) - F(\bar x^{(0)\prime}\hat\beta)$, with factor $m$'s indicators set to $l$ and to the reference, and every other column at its mean.
- **Example**, logit OIM: x1 .0904325 (.0105177) (L0 f).
- **Not yet verified:** L0 did not recompute MEMs in Mata, so L2's comparison of the analytic R reference with Stata confirms this formula for factor terms.

**Predictive margins by factor level**, recommended. They match `margins f1`.
- For each level $l$ of each factor: $\frac{1}{W}\sum_i w_i F(x_i^{(l)\prime}\hat\beta)$, with Jacobian $\frac{1}{W}\sum_i w_i f(x_i^{(l)\prime}\hat\beta)\,x_i^{(l)}$.
- **Example**, logit OIM: Low .229776 (.0141106), Middle .3018477 (.0168891), High .4180439 (.0214451) (L0 f).
- **Verified in R:** `marginaleffects::avg_predictions()`, given Stata's $\hat V$, reproduced these within $6.2 \times 10^{-10}$.

### Classification, AUC and information criteria (recommended)

- **Classification table:** with $\hat p_i = F(\eta_i)$, row $i$ is classified as the event when $\hat p_i \ge c$. The cutoff $c$ defaults to 0.5 (owner decision), matching `estat classification` (L0 k).
  - The table gives the four counts and their totals, then sensitivity, specificity, the positive and negative predictive values, and the percentage correctly classified.
  - On the L0 data, logit at 0.5 gives sensitivity 20.50%, specificity 94.36% and 72.20% correctly classified (L0 k).
- **AUC:** the area under the ROC curve, $\frac{1}{n_1 n_0}\sum_{i: y_i=1}\sum_{j: y_j=0}\left[\mathbf 1(\hat p_i > \hat p_j) + \tfrac12 \mathbf 1(\hat p_i = \hat p_j)\right]$, matching `lroc` (equal to `roctab`). On the L0 data it is .6875750 for logit and .6874810 for probit (L0 k).
- **AIC and BIC:** AIC $= -2\ell + 2k$ and BIC $= -2\ell + k\ln n$. Here $k$ counts the identified coefficients and $n$ the rows, matching `estat ic`'s note "BIC uses N = number of observations". On the L0 data, logit gives AIC 2260.374 and BIC 2288.378 (L0 k).
- **Sample:** all three are computed on the estimation sample, so they exclude rows dropped for a level that predicts perfectly.

**With probability weights**, AIC/BIC, the classification table and AUC are hidden, each with a footnote saying why (owner decision). For AIC/BIC this is CONVENTIONS 4; for classification and AUC it is an addition ("Conventions and exceptions", item 1). The evidence:
- Stata refuses `estat classification` and `lroc` after a pweighted fit ("pweights not allowed", r(101); their help says only fweights are allowed).
- Stata does compute `estat ic` on the pseudo-likelihood, with no warning: AIC 5406.331 (L0 k).
- R gives yet another number (Section 2).

### Outcome

The dependent variable must be one of the following (owner decision):
- **Numeric, with only the values 0 and 1:** 1 is the event.
- **A factor with exactly two levels among the rows used:** the event level is chosen in the Event Level box. The box starts at None, which means the default, and the default follows R (CONVENTIONS 4; owner decision, after the L5 click-through): when both levels are numbers, the larger value, as `glm()` models it with a factor made by `factor()`, which sorts numeric codes; otherwise the second level as listed. jamovi lists an integer variable set to Nominal with its levels sorted by value, ascending or descending as the first two distinct values from the top run, not in order of first appearance (observed in jamovi 2.7.41 from probed columns, not read from source; CONVENTIONS 4). The bundled ybin set to Nominal lists 1, 0, and its default event is still 1. No result the UI suite checks depends on the order jamovi gives: where the order changes a result, the item sets it with `reorder_levels`, and the runner confirms the order. A chosen level is used as chosen. Choosing the other level reverses the sign of every coefficient and marginal effect.
- **Footnotes:** "Event: ybin_f = Yes (the default; choose another level in Event level)." when the default applies to a factor outcome, and "Event: ybin_f = No." when a level was chosen. A numeric 0/1 outcome has no levels to choose from, so its footnote is "Event: ybin = 1.".
- **A stale level:** the box keeps a level chosen for an earlier outcome. A level that is not a level of the current outcome falls back to the default, with the INFO Notice "'No' is not a level of ybin, so the default event, 1, is used." (`event_level_stale`). `binreg_fit()` itself still rejects such a level (`event_level_not_found`), for R users of the estimator.

Anything else is rejected with `dep_not_binary`. This includes a numeric variable with any other value (1/2, 0/1/2) and a factor with three or more levels.

This deliberately departs from Stata, which treats zero as failure and any other nonmissing value as success (L0 i):
- Stata fits 0/1/2 exactly as 0/1 ($\text{mreldif} = 0$).
- Stata rejects 1/2 with "outcome does not vary", r(2000).

The departure is made under CONVENTIONS 2.3 and 4 ("the module never recodes an outcome on its own"). It is documented in the rejection message, in the coefficient table's event footnote, which names the modeled event ("The model is for the probability that ybin = 1."), and in the README's known behaviors. Choosing the event level is not a recoding: the user chooses it, the Event Level box shows it, and the footnote names it.

In jamovi, a Nominal or Ordinal variable arrives in R as a factor, so a two-level Nominal variable coded 1/2 is accepted, with event 2. A Continuous variable coded 1/2 is rejected. Click-through item 12 checks both.

### Data handling

- **As in `ols`** (PILOT_SPEC Section 1; CONVENTIONS 4 and 8, reusing `ols`'s term keys and factor-level handling):
  - listwise deletion across the outcome, the predictors, the cluster variable (when clustering) and the weight;
  - treatment contrasts on the first level present in the sample;
  - ordered factors converted to unordered;
  - collinear terms shown as "omitted", the later term of a set. L2 confirmed this for `logit` and `probit`: "note: x3 omitted because of collinearity." (case l).
- **A factor level that predicts the outcome perfectly** (every row at that level has $y = 1$, or every row has $y = 0$) is omitted, together with its rows, with a WARNING Notice giving the factor, the level and the row count, as Stata does (owner decision). This is CONVENTIONS 4's "documented rule with a Notice". Stata's message: "note: 4.f4 != 0 predicts success perfectly; 4.f4 omitted and 58 obs not used.", with $N = 1{,}942$ and the row shown as "(empty)" (L0 h). The module shows the level as "omitted".
  - The check repeats until no level predicts perfectly, because dropping rows can create a new case.
  - **A level predicting failure** behaves the same (L2 case g): "note: 4.f4 != 0 predicts failure perfectly; 4.f4 omitted and 123 obs not used.", with $N = 1{,}877$.
  - **The reference level** (L2 cases h1 and h2):
    - **Stata:** it checks the reference level too: "note: 0.f5 != 0 predicts success perfectly; 0.f5 omitted and 87 obs not used." It then keeps the empty level as the base, and drops the *last* level instead: "note: 3.f5 omitted because of collinearity." So its effective reference becomes High income, the last level.
    - **The module:** applies the rule to the reference level and makes the next level present the reference (`reference_changed`). That is CONVENTIONS 4's "first level present in the estimation sample, as lm() does" (owner decision), and a documented departure from Stata.
    - **What differs:** only the factor's coefficients, which are expressed against a different level. The likelihood, the other coefficients, the model test and every marginal effect are the same.
    - **Parity:** Stata's factor coefficients are converted to the module's reference before comparison (Section 5, test 4).
- **Complete separation by a numeric covariate** is rejected (owner decision). Stata stops too: "outcome = xsep > .4992376 predicts data perfectly", r(2000) (L0 h). The check runs per covariate:
  - compute $\max(x \mid y = 0)$ and $\min(x \mid y = 1)$, and the mirror pair;
  - separation is complete when either pair is strictly ordered (for example, $\max(x \mid y = 0) < \min(x \mid y = 1)$).
- **Quasi-complete separation by a numeric covariate** is rejected with a clear message, a documented departure from Stata (owner decision). It is the case where either pair is equal rather than strictly ordered.
  - Stata instead drops the covariate and fits the boundary rows alone: "note: outcome = xquasi > 1 predicts data perfectly except for xquasi == 1 subsample: xquasi omitted and 1712 obs not used.", leaving $N = 288$ (L0 h).
  - The module's message names the covariate and the boundary value.
  - A numeric 0/1 covariate whose nonzero rows are all events falls under this rule. The message suggests moving such a variable to Factors, where the factor-level rule applies.
- **An outcome that doesn't vary** among the rows used is rejected, including after the factor-level rule has dropped rows. Stata gives "outcome does not vary; remember: 0 = negative outcome, all other nonmissing values = positive outcome", r(2000) (L0 h).
- **Separation by a combination of covariates** is not caught by the per-covariate check. It is rejected with `separation_combination` (owner decision; CONVENTIONS 4: no estimates the likelihood does not identify).
  - **Stata (L2 case i):** it reports the fit as converged and prints estimates, with only a note.
    - **Complete separation by x1 + x2 (i1):** the log likelihood reaches 0, "LR chi2(-1) = 2517.92", every SE is blank, x1 is 8232.386, and "Note: 1353 failures and 647 successes completely determined."
    - **Quasi-complete separation by xa + xb (i2):** xa is 20.58 (SE 1794.0), and "Note: 880 failures and 624 successes completely determined." (probit: 879 and 514).
    - Return code 0 in both, at Stata's default tolerances (script 14b).
    - **At the reference's 1e-14 tolerances** (script 15), (i1) still returns 0, but (i2) runs all 300 iterations, ending "(not concave)", and stops with "convergence not achieved", r(430), with xa's SE blank and "Note: 880 failures and 655 successes completely determined." So whether Stata reports (i2) at all depends on its tolerance, which supports rejecting it.
  - **The trigger,** as implemented in L3 (`R/binreg_separation.R`). It is evaluated whenever Newton–Raphson stops: on converging, on reaching 300 iterations, or when the equilibrated information cannot be factored. A fit is rejected only when both of the following hold:
    1. **Rows at the boundary:** at least one row has a fitted probability numerically 0 or 1, i.e. $\min(\log F(\eta_i), \log(1 - F(\eta_i))) < \log 2^{-53}$. At that point $\hat p$ rounds to 0 or 1 in double precision: $|\eta| > 36.74$ for logit, $|\eta| > 8.2$ for probit. Stata's "completely determined" rows are of this kind.
    2. **Evidence that the likelihood is not identified,** at least one of:
       - **(a) The likelihood still rises along the last direction.** Take the last Newton direction $d$. If $\ell(\beta + t d) - \ell(\beta) > 10^{-10}|\ell|$ at every $t = 2, 4, \dots, 2^{20}$, the condition holds. A finite MLE has $\ell(\beta + td)$ falling for large $t$; under separation it rises toward its supremum.
       - **(b) The information degenerates.** The condition number of the equilibrated information $D^{-1/2} H D^{-1/2}$, with $D = \operatorname{diag}(H)$ (owner decision), rises at least 10-fold at each of the last five iterations, or exceeds $10^{14}$, or the matrix cannot be factored. Equilibration makes the test independent of the covariates' scales.
  - **The negative controls** (Section 5, test 4): an identified model with one row at $|x\beta| > 37$, and the same with x1 multiplied by $10^5$. Each has one row at the boundary, so condition 1 holds, but neither (a) nor (b) does, so neither is rejected.
  - **Calibration (L3).** The thresholds were fixed before any run and not changed afterwards.
    - **Rejected, for both links:** (i1) by (a), with a rise of $5.0 \times 10^{-5}|\ell|$ (logit) and $0.87|\ell|$ (probit); (i2) by (b), with an information matrix that could not be factored (logit) and $\kappa = 1.97 \times 10^{16}$ (probit).
    - **Accepted, nothing flagged:** the main models and edge cases a, g, h, j, k, l and n have no boundary row, a largest $\kappa$ of 10.3, and no rise.
    - **Edge case (m), weighted clustered, accepted, nothing flagged:** missing, zero, negative and all three together, for both links (8 fits). They have no boundary row (min log value −3.22 or above), no rise, and a largest $\kappa$ of 11.26. It was first left out of the calibration run by oversight and added at the owner's request.
    - **The negative controls:** one boundary row each, $\kappa \le 9.9$ with a ratio of 1, and no rise.
    - **The Monte Carlo fits:** none of the 5,000 was rejected or had a boundary row. The largest $\kappa$ was 17.7, and no fit showed a rise (Section 4).
  - **Message:** the rejection names the rows' count and says the outcome is perfectly predicted by a combination of the covariates.
  - **`not_converged`:** stays for fits that reach 300 iterations without meeting either condition.
- **Logit and probit** behave identically in every one of these cases in Stata (L0 h), and the module treats them identically.

### Probability weights

These work as in `ols` (PILOT_SPEC Section 8; CONVENTIONS 4, reusing `ols`'s weight handling under CONVENTIONS 8), adjusted for ML:
- **SE types:** weights are allowed with Robust and Clustered SEs. With model-based (OIM) SEs they are rejected with the message "Probability weights require Robust or Clustered standard errors." (owner decision). Stata's message is "pweights not allowed with option vce(oim)", r(198) (L0 d).
- **No default switch:** Stata switches to robust when no `vce()` is given (L0 d). The module keeps OIM as its default, so a user who adds weights must choose Robust or Clustered. The rejection message says what to do.
- **Estimation:** weighted ML, with $\hat V$ as in "Standard-error options" and $n$ counting rows (L0 b).
- **Fit table:** a footnote gives the sum of weights.
- **Estimation sample:** the three steps of PILOT_SPEC Section 8, with their Notices, for missing, zero and negative weights (owner decision, Option A; CONVENTIONS 4). L2 explored Stata's behavior (case m):
  - **Missing and zero weights:** Stata drops those rows silently ($N = 1{,}997$ with three of either), and its fit equals the fit on the positive-weight rows exactly (mreldif 0).
  - **Negative weights:** `logit` and `probit` stop with "negative weights encountered", r(402), unlike `regress`, which drops them silently.
  - **The module:** drops negative-weight rows with the WARNING Notice, as `ols` does, a documented departure from Stata. Its numbers equal Stata's fit on the rows with a positive weight.
- **Data-level weights:** `weightsSupport: none` and the data-level-weights Notice, unchanged from `ols`.
- **Hidden items:** AIC/BIC, the classification table and AUC are hidden, with footnotes (above).

### Out of scope for version 0.3

- other links (cloglog, scobit);
- frequency and analytic weights, and survey design;
- ROC and cutoff plots;
- marginal effects at user-chosen values (`at()`), and contrasts between non-reference levels;
- interactions;
- penalized (Firth) estimation for separated data;
- multiway clustering;
- output variables (predicted probabilities, residuals).

### Relation to jamovi's Binomial Logistic Regression

jmv 2.8.0's `logRegBin` is bundled with jamovi 2.7.41. Its option definitions are in `jamovi-full.yaml` and its R code in the bundled jmv package; both were read in L0.
- **Estimation:** it fits `stats::glm(family = "binomial")`, logit only. Its SEs are model-based only (`summary.glm`, $z$ tests), and its CIs come from `confint.default`.
- **Weights:** it takes jamovi's data-level weights as `glm` prior (frequency) weights (`weightsSupport = "integerOnly"`) and has no probability weights.
- **Odds ratios:** `OR`, computed as `exp`.
- **Margins:** its `emMeans` are `emmeans` predicted probabilities. It has no AMEs, no MEMs and no delta-method marginal effects.
- **Fit and classification:**
  - deviance, AIC, BIC, four pseudo-$R^2$ measures, an LR model test and per-term LR tests;
  - a classification table at `cutOff` (default 0.5, minimum 0, maximum 1), classifying positive when `fitted > cutOff`, a strict ">" where Stata uses "≥";
  - AUC (ROCR), and ROC and cutoff plots;
  - VIF, Box–Tidwell and Cook's distance;
  - model blocks, reference levels and output variables.
- **Outcome:** `dep` is `permitted: factor`, and "can only be performed on dependent variables with two levels."

This analysis adds what `logRegBin` lacks: probit, robust and clustered SEs, probability weights, and marginal effects with delta-method SEs, all matching Stata.

---

## 2. Relation to R defaults

This section follows CONVENTIONS 6.2 and 7. R 4.5.3 was run on the L0 data (`12_sim_binary.dta`), with sandwich 3.1.3 and fixest 0.14.2; fixest was in a scratch library only. Each R entry below is verified output from that run (scratch scripts `r_defaults.R` and `glm_hc_types.R`, outside the repository). Every default the R reference relies on is listed here. "mreldif" is the largest relative difference, and a "V ratio" is an R variance divided by Stata's, element by element on the diagonal.

| Issue | Stata | R default (verified) | Module's choice | Why |
|---|---|---|---|---|
| Outcome coded 1/2 | Rejected: "outcome does not vary", r(2000) (L0 i) | `glm()` stops: "y values must be 0 <= y <= 1" | Rejected, `dep_not_binary` | Explicit coding, and agrees with R |
| Outcome coded 0/1/2 | Fits it as zero against nonzero, $\hat\beta$ identical to 0/1 (L0 i) | `glm()` stops: "y values must be 0 <= y <= 1" | Rejected, `dep_not_binary` | Owner decision: a deliberate departure from Stata, so a miscoded outcome is never silently collapsed |
| Outcome a three-level factor | Not applicable (Stata needs a numeric outcome) | `glm()` runs with no warning: the first level is failure and every other level success, giving $\hat\beta$ identical to collapsing the levels (mreldif 0) | Rejected, `dep_not_binary` | R's silent collapsing is exactly what the rule prevents |
| Outcome a two-level factor | Not applicable | The second level is the event. Reversing the level order negates $\hat\beta$ exactly ($5.6 \times 10^{-16}$) | Accepted. The Event Level box defaults to the second level | Matches `glm()`, and the choice is explicit |
| Weights with model-based SEs | Rejected: "pweights not allowed with option vce(oim)", r(198) (L0 d) | `glm(family = binomial, weights = w)` warns "non-integer #successes in a binomial glm!" and treats `w` as frequency weights. Its SEs are 0.54 to 0.63 times Stata's weighted robust SEs (logit; probit 0.55 to 0.63). `quasibinomial` gives no warning, estimates a dispersion of 2.34 and reports $t$ tests | Rejected: "Probability weights require Robust or Clustered standard errors." | R's default silently gives standard errors that are far too small |
| Model-based SE, probit | Inverse observed information (L0 b) | `vcov(glm)` uses the expected information. Probit V ratio 0.9968 to 1.0281, logit 1.0000 | Observed information | Matches Stata. Logit is unaffected |
| Robust SE | $\frac{n}{n-1}$, observed bread (L0 b) | `sandwich::vcovHC()` defaults to `type = "HC3"`: V ratio 1.0039 to 1.0065 (logit), 0.9975 to 1.0650 (probit). **No `vcovHC` type gives $\frac{n}{n-1}$ for a `glm` fit.** All nine were run on the logit fit, against `HC0`:<br>• `"HC0"` and `"HC"` give 1, with SEs $2.5 \times 10^{-4}$ from Stata's;<br>• `"HC1"` gives $\frac{n}{n-k}$ = 1.002506, $1.0 \times 10^{-3}$ from Stata's;<br>• `"HC2"`, `"HC3"`, `"HC4"`, `"HC4m"` and `"HC5"` give ratios that vary by coefficient, 1.0012 to 1.0079;<br>• `"const"` gives the model-based variance.<br>Only `HC0` $\times\, n/(n-1)$ by hand matches, within $8.4 \times 10^{-9}$. For probit the `sandwich` bread is the expected information as well | Stata's rule. The R reference scales `HC0` by hand, and for probit computes the bread by hand | Students check against Stata (CONVENTIONS 2.2, 3) |
| Clustered SE | $\frac{G}{G-1}$ only (L0 b) | `sandwich::vcovCL()` on a `glm` defaults to `type = "HC0"` (its code chooses `"HC1"` only for `lm` objects), with `cadjust = TRUE`, i.e. $G/(G-1)$. That is exactly Stata's for logit (V ratio 1.0000). For probit the expected-information bread gives V ratios 0.9956 to 1.0749 | Stata's rule. For logit, R's default already agrees (CONVENTIONS 2.1); the R reference states `type = "HC0", cadjust = TRUE` explicitly | As above |
| Clustered SE, fixest | $\frac{G}{G-1}$ only (L0 b) | `fixest::feglm(cluster = ~g)`: the defaults `ssc(K.adj = TRUE, G.adj = TRUE)` give $\frac{G}{G-1}\cdot\frac{n-1}{n-k}$, V ratio 1.002005 (logit). Its default IID SEs also carry $\frac{n-1}{n-k}$ (1.002005 against `vcov(glm)`). For probit it also uses the expected information | Stata's rule | fixest's extra factor is $(n-1)/(n-k)$, which Stata uses for `regress` but not for `logit` |
| Inference | $z$ everywhere, clustered included (L0 a) | `summary.glm()`: $z$ for `binomial` and $t$ for `quasibinomial`. fixest: $z$ | $z$ | Matches Stata |
| A factor level predicting perfectly | That level and its 58 rows omitted, with a note (L0 h) | `glm()` gives no warning and reports `converged = TRUE` after 15 iterations. The level's coefficient is 17.45 (SE 305.6) for logit and 6.10 (SE 76.2) for probit, with $p$ = .95 and .94 | Omitted with its rows, plus a WARNING Notice | Matches Stata. R's result is a meaningless coefficient with no warning |
| Complete separation by a covariate | Stops: "outcome = xsep > .4992376 predicts data perfectly", r(2000) (L0 h) | `glm()` warns "glm.fit: algorithm did not converge" and "glm.fit: fitted probabilities numerically 0 or 1 occurred", and still reports estimates: xsep 86.25 (SE 18,280) for logit, 24.31 (SE 3,405) for probit, after 25 iterations | Rejected, `separation_complete` | The estimates do not exist |
| Quasi-complete separation by a covariate | Drops the covariate and fits only the 288 boundary rows (L0 h) | `glm()` gives the same two warnings. xquasi is 16,851 (SE 96,134) for logit and 5,695 (SE 12,546) for probit; x1 and x2 stay finite | Rejected, `separation_quasi`, a departure from Stata | Owner decision: Stata's silently refit 288-row model answers a different question |
| Outcome doesn't vary | Stops: "outcome does not vary", r(2000) (L0 h) | `glm()` warns only "glm.fit: algorithm did not converge". The intercept is 26.57 (SE 8,036) for logit and 6.99 (SE 1,669) for probit, and the slopes are below $10^{-8}$ | Rejected, `dep_constant` | Matches Stata |
| AIC and BIC, unweighted | $-2\ell + 2k$, $-2\ell + k\ln N$ (L0 k) | `AIC()` and `BIC()` give 2260.373879 and 2288.378392 (logit), equal to Stata's 2260.374 and 2288.378 | Shown | Stata and R agree |
| AIC and BIC, weighted | Computed on the pseudo-likelihood with no warning: 5406.331 (L0 k) | `AIC()` on `glm(binomial, weights = w)` gives 5351.531 with no warning, from `dbinom(round(w*y), round(w), p)`: each row is treated as `round(w)` trials. The pseudo-likelihood gives 5406.331. `quasibinomial` gives `NA` | Hidden, with a footnote | Neither number is a valid information criterion under probability weights |
| Classification and AUC, weighted | Refused: "pweights not allowed", r(101) (L0 k) | No built-in | Hidden, with footnotes | Matches Stata |
| Convergence | NR, `nrtolerance(1e-5)`. Over the ten reference models, $\hat\beta$, SEs and AMEs are within $2.4 \times 10^{-9}$ of a tight fit, but single elements of $\hat V$ miss by up to $1.27 \times 10^{-6}$ (script 13) | `glm.control()`: `epsilon = 1e-08`, `maxit = 25`. Against Stata, logit $\hat\beta$ is within $7.7 \times 10^{-11}$ and unweighted probit within $3.6 \times 10^{-8}$, but weighted probit misses by $2.1 \times 10^{-6}$, outside the parity rule | NR to a far tighter tolerance. The Stata references use `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`, and the R reference uses `glm.control(epsilon = 1e-14, maxit = 100)` | R's default can fail the $10^{-6}$ parity rule, and Stata's default fails CONVENTIONS 3's 1e-8 for references |
| Convergence at a tight `epsilon`, probit | Converges to $10^{-14}$ tolerances (script 13) | Even `glm.control(epsilon = 1e-14)` stops short for probit:<br>• glm fits probit by Fisher scoring, which converges linearly, and stops when the deviance, which is flat at the maximum, changes by less than `epsilon`;<br>• in the L2 dry run the gradient was still $2.6 \times 10^{-6}$, and $\hat\beta$ $9.1 \times 10^{-9}$ (relative) from the MLE;<br>• glm also keeps the working weights and residuals from *before* its last update, and `sandwich`'s `bread()` and `estfun()` read them, so the score it uses was $2.9 \times 10^{-6}$ from the exact score.<br>Logit, by Newton–Raphson, was within $10^{-12}$ after one rerun | The R reference reruns `glm()` from its own estimate until the exact gradient is below $10^{-10}$ (one rerun for logit, three for probit), so the score `sandwich` reads matches the exact score within $6.3 \times 10^{-11}$ | Keeps the R reference's convergence error far below CONVENTIONS 3's 1e-8 |
| Separation by a combination of covariates | Fits it, with "Note: … completely determined." and $\ell = 0$ or SEs in the thousands (L2 case i) | On the L2 constructions:<br>• complete (i1): `glm()` warns "glm.fit: algorithm did not converge" and "glm.fit: fitted probabilities numerically 0 or 1 occurred", with coefficients up to 2,598;<br>• quasi-complete (i2): only the second warning, `converged = TRUE` and coefficients up to 21.49 | Rejected, `separation_combination` (Section 1) | The estimates are not identified (CONVENTIONS 4) |
| A reference level predicting perfectly | Drops the level's rows, keeps the empty base, and omits the last level as collinear (L2 case h) | `glm()` gives a huge coefficient with no warning, as for any level (row above) | The next level present becomes the reference, with Notices | CONVENTIONS 4, as `lm()` does |
| Negative probability weights | `logit`, `probit`: "negative weights encountered", r(402) (L2 case m); `regress` drops them silently | `glm()` stops: "negative weights not allowed" | Dropped, with a WARNING Notice giving the count | The same rule as `ols` (CONVENTIONS 4) |
| Marginal effects | `margins`, with delta-method SEs and discrete change for factors (L0 e, f) | Base R has none. `marginaleffects` 1.0.0, given Stata's $\hat V$, matches the AMEs within $1.7 \times 10^{-9}$ and their SEs within $4.9 \times 10^{-9}$. Its datagrid "mean" sets factors to their mode, so it cannot reproduce `atmeans` with factors | Analytic, Stata's definitions | The package must not depend on `marginaleffects`, and MEMs need Stata's factor proportions |
| Classification cutoff | Positive when $\hat p \ge c$ (L0 k) | No built-in. jmv's `logRegBin` uses `fitted > cutOff` | $\ge$ | Matches Stata |

---

## 3. Package structure

**Plain R estimator:** `binreg_fit()` in `R/binreg_fit.R`, with no `jmvcore` dependency (CLAUDE.md, hard rule 6).
- **Signature** (approved in L3): `binreg_fit(data, dep, covs = character(0), factors = character(0), link = c("logit", "probit"), seType = c("oim", "robust", "cluster"), cluster = NULL, weights = NULL, eventLevel = NULL, ciWidth = 95, cutoff = 0.5, maxIter = 300)`. `maxIter` exists for the tests.
- **Files:** `R/binreg_fit.R`, plus `binreg_ml.R` (likelihood and Newton–Raphson), `binreg_separation.R` (outcome coding, the factor-level loop, the per-covariate checks and `separation_combination`), `binreg_margins.R` (AMEs, MEMs, predictive margins, odds ratios) and `binreg_stats.R` (the model test, classification, AUC).
- **Shared with `ols_fit()`:**
  - **Split helpers:** `ols_prepare()` is now `prep_sample()` (with `dep_type = "raw"` for the binary outcome) followed by `prep_design()` (with the perfect-prediction levels); `prep_subset()` drops rows.
  - **Extracted helper:** `collinear_columns()` holds the QR step.
  - **Reused unchanged:** the term keys, `ols_terms()`, `ols_factor_levels()`, `vcov_rank()`, `rm_reject()` and `rm_note()`.
  - **The check:** after the split, the full suite passed and the outputs of scripts 03, 04, 10 and 11 were byte-identical to the committed ones.
- **With weights:** AIC and BIC are returned as NA, and the classification table and AUC as `NULL` and NA, since they are undefined under probability weights (CONVENTIONS 4).
- **Returns:**
  - the coefficient table, the fit statistics and $\hat V$;
  - the odds-ratio table (logit);
  - the AME, MEM and predictive-margins tables with their variance matrices;
  - the classification counts and AUC;
  - the notes, as codes with data.
- **Rejections** are R conditions of class `raidermetrics_reject`, as in `ols_fit()`.
- **Design matrix and estimation sample:** it builds the design matrix directly from the columns, and shares `ols_fit()`'s design-matrix and estimation-sample helpers where they apply unchanged. Any refactor of `ols_fit()` must leave every existing test passing.
- **Independence:** it uses no `sandwich`, `marginaleffects` or `glm()`, so the R reference stays an independent check.

**jamovi analysis:** named `binreg` (`jamovi/binreg.a.yaml`, `binreg.r.yaml`, `binreg.u.yaml` and `R/binreg.b.R`).
- Menu group "Econometrics"; title "Binary Regression (Logit/Probit)".
- `compilerMode: tame` in `binreg.u.yaml`, and `weightsSupport: none` in `binreg.a.yaml`.
- Versions: `DESCRIPTION` and `jamovi/0000.yaml` go to 0.3.0 at L7; `binreg.a.yaml` is 0.3.0; whether `ols.a.yaml` changes is decided at L7 (Section 6, L7). The `ols` analysis is otherwise unchanged.

### Options (`binreg.a.yaml`)

| Name | Type | Notes |
|---|---|---|
| `dep` | Variable | `permitted: [numeric, factor]`, `default: null`. The outcome (Section 1, "Outcome") |
| `eventLevel` | Level | `variable: (dep)`, `allowNone: true`, shown by a `LevelSelector` with no `defaultLevelIndex`, so the box starts at None (NULL: the default event of Section 1, "Outcome"). Checked in 2.7.41 and 28.14 (L5): the box stays at None when an outcome is assigned, and a chosen level sticks. **No default in `binreg()`:** the compiler writes a Level option with no default as an argument with no default, so hand-written calls pass `eventLevel = NULL`; `.sourcifyOption()` in `binreg.b.R` always writes it (`eventLevel = NULL` or `eventLevel = "No"`), and both copied calls ran in R with `pkgload::load_all()` in both series. Two alternatives were rejected in L5: a String option with `allowNone` on the LevelSelector (the UI compiler rejects `allowNone` there, in both series), and the L4 String option with `defaultLevelIndex: 1` (the client fills in the second level as listed, which for a 0/1 variable set to Nominal is 0) |
| `covs` | Variables | Numeric predictors, `default: null` |
| `factors` | Variables | Categorical predictors, `default: null` |
| `link` | List | `logit` ("Logit"), `probit` ("Probit"). Default `logit` |
| `seType` | List | `oim` ("Model-based (OIM)"), `robust` ("Robust"), `cluster` ("Clustered"). Default `oim` (owner decision) |
| `cluster` | Variable | Optional, `default: null`, used only under `cluster`. Labeled "Cluster Variable (Clustered SEs only)". A variable left there under another SE type is ignored, with the INFO Notice `ols` uses |
| `weights` | Variable | Optional probability weights, `permitted: numeric`, `default: null`. Labeled "Probability Weights (Robust and Clustered SEs only)" |
| `ci` | Bool | Show confidence intervals, default true |
| `ciWidth` | Number | Default 95, minimum 50, maximum 99.9 |
| `oddsRatios` | Bool | Odds-ratio table, default false. `enable: (link:logit)` in `.u.yaml`, which works on a CheckBox in 2.7.41 (CLAUDE.md) |
| `ame` | Bool | AME table, default true (core) |
| `mem` | Bool | MEM table, default false |
| `predMargins` | Bool | Predictive margins by factor level, default false |
| `classTable` | Bool | Classification table, default false |
| `cutoff` | Number | Default 0.5, minimum 0, maximum 1. `enable: (classTable)` |
| `auc` | Bool | AUC column in the fit table, default false |

AIC and BIC are always shown in the fit table when there are no weights; they have no option.

### User interface (`binreg.u.yaml`)

```
Binary Regression (Logit/Probit)
+-----------------------------------------------------------------+
| [variables] -> Dependent Variable (0/1 or two levels)       [1]   |
|                  Event Level: [ level selector ]                  |
|             -> Covariates                                         |
|             -> Factors                                            |
|             -> Cluster Variable (Clustered SEs only)        [1]   |
|             -> Probability Weights (Robust and Clustered    [1]   |
|                SEs only)                                          |
+- Model ---------------------------------------------------------+
|  Link             (o) Logit   ( ) Probit                          |
|  Standard Errors  (o) Model-based (OIM)  ( ) Robust               |
|                   ( ) Clustered                                   |
+- Coefficients (collapsed) --------------------------------------+
|  [x] Confidence intervals   Interval [ 95 ] %                     |
|  [ ] Odds ratios (logit only)          <- enable: (link:logit)    |
+- Marginal Effects (collapsed) ----------------------------------+
|  [x] Average marginal effects                                     |
|  [ ] Marginal effects at the means                                |
|  [ ] Predictive margins by factor level                           |
+- Classification (collapsed) ------------------------------------+
|  [ ] Classification table   Cutoff [ 0.5 ]  <- enable: (classTable)|
|  [ ] Area under the ROC curve (AUC)                               |
+-----------------------------------------------------------------+
```

There is no JavaScript. Variable boxes cannot be disabled in 2.7.41, so the cluster and weight boxes are labeled instead, as in `ols`.

### Results (`binreg.r.yaml`)

1. **Model fit** (`modelFit`). Columns:
   - $N$, the log likelihood, pseudo $R^2$, $\chi^2$, df, $p$, AIC, BIC, AUC and Clusters.
   - The log-likelihood title is "Log likelihood" unless weights are set, and "Log pseudolikelihood" with weights, whatever the SE type (CONVENTIONS 5). The $\chi^2$ title is "LR χ²" under OIM and "Wald χ²" otherwise. Both are set in `.init()`, since they depend only on options.
   - An options-only footnote names the model test and its distribution (CONVENTIONS 3): "LR test of the slopes against an intercept-only model, χ² on the number of slopes." under OIM, and "Wald test of the slopes using the selected standard errors, χ² on the number of slopes." otherwise.
   - AIC and BIC are hidden with weights. AUC is shown when `auc` is set and there are no weights. Clusters are shown when clustered. Column visibility is set in `.init()` with `Column$setVisible()`, which exists in jmvcore 2.7.35 (verified); its effect is tested headless in L4.
   - Options-only footnotes, set in `.init()`, appear with weights:
     - one each for AIC/BIC, for the classification table (when `classTable` is set) and for AUC (when `auc` is set), each saying why the item is not shown;
     - one for pseudo $R^2$: "Pseudo R² is computed from the pseudo-likelihood." (CONVENTIONS 4).
   - Data-dependent footnote: the sum of weights.
2. **Coefficients** (`coefs`). Columns: term, estimate, SE, $z$, $p$, CI bounds.
   - Footnotes set in `.init()`: the event ("The model is for the probability that ybin = 1."); the weights; and the SE type, its adjustment and the distribution (CONVENTIONS 3). For example: "Model-based standard errors, from the observed information. z tests and normal-based confidence intervals." With Robust: "Robust standard errors, with the adjustment n/(n - 1). …". With Clustered: "Cluster-robust standard errors by cluster_id, with the adjustment G/(G - 1). …".
   - Tables 3 to 6 below carry the same SE-type footnote.
   - Data-dependent footnotes: omitted terms, and a factor level dropped because it predicts perfectly.
3. **Odds ratios** (`oddsRatios`), `visible: (oddsRatios && link:logit)`. The columns of `coefs`, with the baseline-odds footnote. Whether the 2.7.41 results schema accepts `link:logit` inside a `visible:` expression is checked in L4. If it does not, R hides the table in `.init()`.
4. **Average marginal effects** (`ame`), `visible: (ame)`. Columns: term, dy/dx, SE, $z$, $p$, CI. Footnote: "Delta-method standard errors. For a factor level, the effect is the discrete change in probability from the reference level."
5. **Marginal effects at the means** (`mem`), `visible: (mem)`. Same columns. Footnote: "Evaluated at the means of the covariates and at the proportions of each factor level in the sample."
6. **Predictive margins** (`predMargins`), `visible: (predMargins)`. One table, with rows keyed by factor and level. Columns: factor, level, margin, SE, CI. The $z$ and $p$ columns were removed after the L5 click-through (owner decision); `binreg_fit()` still returns them. Footnote: "The average predicted probability with every row set to the given level." With no factors, the table shows a footnote saying so.
7. **Classification** (`classification`), a group of two tables, each `visible: (classTable)`:
   - `classCounts`: observed (event, no event, total) against predicted (event, no event, total);
   - `classStats`: sensitivity, specificity, positive and negative predictive values, and percent correctly classified;
   - footnote: "Classified as the event when the predicted probability is at least 0.5."
   - **Why the rule is on the tables (L4):** the compiler drops a `visible:` key on a Group, and both jmvcore (`Group$visible`) and the 2.7.41 client show a group whenever a child is visible. With weights, R hides both tables in `.init()`.

`clearWith`:
- **Every value-changing option:** `dep`, `eventLevel`, `covs`, `factors`, `link`, `seType`, `cluster`, `weights` and `ciWidth`.
- **Classification:** also `cutoff`.
- **Visibility-only options stay out:** `ci`, `oddsRatios`, `ame`, `mem`, `predMargins`, `classTable` and `auc`.
- **Filling hidden tables:** `.run()` fills a table only when it is visible and not yet filled. So turning on `mem` computes the MEMs without clearing the other tables.

Rows are built in `.init()` from `levels(self$data[[v]])`, with character row keys, as in `ols`. The tables keep their structure: a dropped or collinear level is shown as "omitted".

Shared building blocks (CONVENTIONS 8): `binreg` reuses `ols`'s term keys and labels (`ols_terms()`), factor-level handling, weight handling and estimation-sample steps, Notice helper, and syntax quoting (`sourcify_name()`). Any of these that must change is moved to a shared file and keeps every existing test passing.

### R equivalent (CONVENTIONS 6.4)

**Status: done in R2b of version 1.0.0 (2026-11-12).** The design was approved by the owner with two changes: the weighted fits' family, and the cases checking separation. It is a README block run by a test, as R2a's for Linear Regression (PILOT_SPEC Section 9). The plan originally sketched here is what it became, with the additions below.

- **Where:** README.md, "Using the syntax in R", "Binary regression in R", between `<!-- r-equivalent-binreg:begin -->` and `<!-- r-equivalent-binreg:end -->`.
- **What it reproduces:** every table, for the bundled Simulated binary data, `ybin` (1 the event) on `x1` and `x2` with `f1` in Factors:
  - Coefficients, Odds Ratios (logit), Model Fit;
  - Average Marginal Effects, Marginal Effects at the Means, Predictive Margins;
  - Classification and the AUC.

  Under weights it gives AIC, BIC, the classification table and the AUC as `NA`, as the analysis hides them.
- **Its five settings:** `link`, `se` (`"oim"`, `"robust"`, `"cluster"`), `weights` (with `"robust"` or `"cluster"` only), `level` and `cutoff`.
- **The code:**
  - **The fit:** `glm()` at `glm.control(epsilon = 1e-14, maxit = 100)`, then refit once from its own estimates (`update(fit, start = coef(fit))`). `glm()` stops when the deviance settles, so its estimates are good only to about $10^{-7}$. Without the refit, the clustered SE of `x2` with three clusters, where it is tiny, missed the rule by $1.06 \times 10^{-6}$ (the test's first run).
  - **Weighted fits** use the `quasibinomial` family: the same estimates, without binomial's warning about non-integer counts (the owner's choice). sandwich's robust and clustered variances of the quasibinomial fit match the analysis: the dispersion cancels between bread and meat. The weighted logit cases of the test confirm it.
  - **The variance:**
    - logit: `vcov()`, `vcovHC(type = "HC0")` $\times\, n/(n-1)$, `vcovCL(cluster = ~cluster_id)` (HC0, $G/(G-1)$);
    - probit: the observed information $H$ and the rows' scores by hand, $H^{-1}$ or the sandwich around it.
  - **The tests of the coefficients:** `lmtest::coeftest()` and `coefci()` with `df = Inf`.
  - **Model Fit:**
    - the log likelihood from the fitted probabilities (`logLik()` treats weights as trials), and $\ell_0$;
    - McFadden's $R^2$;
    - LR under model-based SEs, Wald otherwise, blank on rank$(V) - 1$ degrees of freedom when the clustered variance is not of full rank;
    - `AIC()` and `BIC()` unweighted;
    - the AUC by ranks.
  - **The AMEs and predictive margins:** `marginaleffects::avg_slopes()` and `avg_predictions(variables = "f1")`, with `vcov = V` and `wts` under weights. Both met the decision rule in every case, so the fallback to base R the owner allowed was not needed.
  - **The MEMs** in base R: `datagrid()` sets a factor to its most frequent level.
  - **Classification** at the cutoff, in percent.
- **The known difference:** `glm()` does not detect separation. The analysis leaves out a factor level that predicts the outcome perfectly, with its rows, and rejects separation by covariates. `glm()` only warns "fitted probabilities numerically 0 or 1 occurred". The README says so.
- **Packages:** sandwich 3.1-3, lmtest 0.9-40 and marginaleffects 1.0.0, from the R validation library; none is in DESCRIPTION.
- **The test,** `tests/testthat/test-binreg-r-equivalent.R`. It reads the block from the README exactly as printed, sets the settings, runs it, and compares every visible table with `raidermetrics::binreg()` under the decision rule. For each link it covers:
  - the five SE and weight combinations;
  - missing `ybin` and `cluster_id`, robust and clustered;
  - zero, negative and missing weights, robust and clustered;
  - 10 clusters, and 3 clusters (the Wald test blank).

  Then three more cases:
  - logit robust at 90% with cutoff 0.3;
  - probit with an Ordinal `f1`;
  - **the separation test:**
    - a factor level that predicts every event: the analysis's WARNING and "omitted";
    - complete separation by `x1`: the analysis's rejection;
    - in both, `glm()`'s fitted-probabilities warning, with no assertion on `glm()`'s coefficients.

  **At R2b:** 1,581 expectations, 0 failed, 0 warnings.

### Rejections and notes

User-facing text does not mention Stata (owner decision, version 0.2), and `test-messages.R` covers `R/binreg.b.R`.

| Rejection code | When |
|---|---|
| `dep_not_binary` | The outcome is numeric with a value other than 0 and 1, a factor without exactly two levels among the rows used, or another type. Message: "The dependent variable '…' must be coded 0 and 1, or have exactly two levels. It has the values …." When the outcome is numeric with exactly two distinct values, the message adds "It has two values, so set its measure type to Nominal and choose the event level." (L5, owner decision) |
| `dep_constant` | The outcome takes one value among the rows used, including after levels that predict perfectly are dropped |
| `event_level_not_found` | `binreg_fit()` only: the chosen event level is not a level of the outcome. In `binreg()` such a level falls back to the default, with the `event_level_stale` Notice |
| `separation_complete` | A covariate separates the outcome completely. The message names it and gives the threshold |
| `separation_quasi` | A covariate separates the outcome except at one boundary value. The message names it and the value, and suggests Factors for a 0/1 variable |
| `separation_combination` | A combination of covariates separates the outcome: rows at a fitted probability numerically 0 or 1, together with evidence that the likelihood is not identified (Section 1, "Data handling"). The message gives the number of such rows |
| `not_converged` | No convergence in 300 iterations without meeting the `separation_combination` conditions |
| `weights_se_not_allowed` | Weights with Model-based (OIM) SEs. Message: "Probability weights require Robust or Clustered standard errors." |
| `cov_not_numeric`, `no_rows`, `too_few_observations`, `cluster_missing`, `too_few_clusters`, `weights_not_numeric`, `non_finite`, `variable_not_found`, `variable_repeated`, `bad_argument` | As in `ols` |

| Note code | Kind | Meaning |
|---|---|---|
| `rows_dropped`, `negative_weights_dropped`, `zero_weights_dropped` | Notice | As in `ols` (Option A; Section 1, "Probability weights") |
| `level_predicts_perfectly` | Notice, WARNING | A factor level predicting the event or its absence perfectly was dropped, with its rows. Gives the factor, the level, which outcome it predicts, and the row count |
| `collinear_omitted`, `levels_absent`, `reference_changed`, `factor_single_level`, `few_clusters` | Notice | As in `ols`. `reference_changed` also covers a reference level dropped because it predicts perfectly |
| `no_slopes` | Footnote | No predictors: LR $\chi^2 = 0$ on 0 df with a blank $p$ under OIM; a blank Wald $\chi^2$ otherwise (Section 1, "Inference") |
| `wald_unavailable_rank` | Footnote | The Wald $\chi^2$ is blank because $\hat V$ is not of full rank; the df shown are $\max(\text{rank}(\hat V) - 1, 0)$ |
| `aic_hidden_weights`, `class_hidden_weights`, `auc_hidden_weights` | Footnote, options-only | AIC/BIC, the classification table or AUC not shown with weights |
| `pseudo_r2_weights` | Footnote, options-only | With weights, pseudo $R^2$ is computed from the pseudo-likelihood |
| `cluster_ignored`, `data_weights_ignored` | Notice in the jamovi layer, INFO | As in `ols` |
| `event_level_stale` | Notice in the jamovi layer, INFO | A stored event level is not a level of the outcome, so the default event is used (Section 1, "Outcome") |

No outcome assigned: the analysis returns quietly.

---

## 4. Validation pipeline (`validation/`)

This section follows CONVENTIONS 7.

| Script | Run by | Purpose |
|---|---|---|
| `12_stata_binary_behavior.do` | Done (L0) | Exploratory. Committed at `bbae928` |
| `13_stata_binary_convergence.do` | Done (L1) | Exploratory: Stata's default fits against tight fits, for the ten reference models (Section 1, "Estimation"). Writes `validation/output/13_stata_binary_convergence.log` and `.dta` |
| `14_simulate_binary.R` | Done (L2) | Reads `sim_ols_pw.csv` (exact doubles). Writes `validation/data/sim_binary.dta` and `.csv` (LF endings; x1, x2, f1, cluster_id, w, ybin, ybin_f; 17 significant digits) and `data/sim_binary.omv`. See "Simulated data" |
| `14b_stata_binary_edge_behavior.do` | Done (L2) | Exploratory: Stata's behavior in edge cases (g) to (n), on `sim_binary.dta`. Writes `validation/output/14b_stata_binary_edge_behavior.log` and `.dta`. (The spec had given the exploration no number; `14b` keeps 14 to 18 as numbered) |
| `15_stata_binary_reference.do` | Done (L2), after owner review | The references and the edge cases, each listed below |
| `16_r_binary_reference.R` | Done (L2) | The independent R references, `validation/reference/r_binreg_<link>_<case>.rds` |
| `17_compare_binary_references.R` | Done (L2) | Stata against R under the decision rules below. Writes `validation/output/17_compare_binary_references.csv` |
| `18_coverage_mc_binary.R` | Claude Code | Monte Carlo interval indicators, package against reference |

`15_stata_binary_reference.do` writes one file per quantity family (owner decision), covering logit and probit × `oim`, `robust`, `cluster`, and `robust` and `cluster` with `[pweight=w]`:
- **The files:** in `validation/reference/`:
  - `stata_binreg_coef.dta`: the coefficient table, `r(table)`;
  - `stata_binreg_vcov.dta`: $\hat V$, and the margins `r(V)`;
  - `stata_binreg_fit.dta`: the `e()` results and $\sum w$;
  - `stata_binreg_or.dta`: logit only, from `logit, or`;
  - `stata_binreg_ame.dta`, `stata_binreg_mem.dta` (with `r(at)`) and `stata_binreg_pm.dta`;
  - `stata_binreg_class.dta`: at cutoffs 0.5 and 0.3, `estat classification`'s nine percentages and the four counts by hand (unweighted; with weights, the return code);
  - `stata_binreg_roc.dta`: `lroc`, unweighted;
  - `stata_binreg_ic.dta`: `estat ic`;
  - `stata_binary_edge_behavior.dta`: the edge cases.
- **Layout:** every file has the same header line of columns, `case, model, se_type, weights, block, term, col, quantity, value, strvalue`, with doubles at full precision. Term names are in canonical form (`1.f1` for `ybin:1b.f1` and `1bn.f1`), and each file's data label names its family.
- **Tolerances:** each fit uses `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)` (owner decision; CONVENTIONS 3), because script 13 found that Stata's defaults leave single elements of $\hat V$ up to $1.27 \times 10^{-6}$ from the tight fit. The do-file asserts `e(converged) == 1` after each main fit.
- **Immutability:** the do-file stops if any target file exists, and saves every file at the end without `replace`.
- **The run:** it ran on 2026-10-28 with no error (log in `validation/output/`), after a dry run into a scratch folder.

### R reference (`16_r_binary_reference.R`)

- **Estimates:** `glm(ybin ~ x1 + x2 + f1, family = binomial(link), control = glm.control(epsilon = 1e-14, maxit = 100))`.
  - **Reruns:** each fit is rerun from its own estimate until the exact gradient is below $10^{-10}$ (Section 2, "Convergence at a tight `epsilon`").
  - **Weights:** `binomial(link)` with `weights = w`, the expected warning "non-integer #successes in a binomial glm!" muffled, and no other warning allowed. `binomial` rather than `quasibinomial` keeps the dispersion at 1, so the score `estfun()` returns can be combined with a hand-computed bread.
- **Logit SEs:**
  - **Model-based:** `vcov()`.
  - **Robust:** `sandwich::vcovHC(type = "HC0")` $\times\, n/(n-1)$ by hand, since no `vcovHC` type gives $n/(n-1)$ (Section 2).
  - **Clustered:** `sandwich::vcovCL(fit, cluster = ~cluster_id)`, whose defaults for a `glm` give $G/(G-1)$; the script checks they equal `type = "HC0", cadjust = TRUE`.
  - **Check:** the hand-bread route agrees with each within $10^{-10}$.
- **Probit SEs:** the observed-information bread $nH^{-1}$ is computed by hand, for the OIM variance and both sandwiches (owner decision). `sandwich::sandwich()` combines it with `meat()` and `meatCL()`.
- **AMEs and predictive margins:** `marginaleffects::avg_slopes()` and `avg_predictions(variables = "f1")`, given the reference $\hat V$ and `wts = w`. These are numerical derivatives, independent of the package's analytic ones.
- **MEMs:** computed analytically, since `marginaleffects` cannot set factor indicators to their proportions (owner decision).
- **Odds ratios:** by `exp()`.
- **Classification:** positive when $\hat p \ge$ the cutoff: the four counts and Stata's nine percentages, at 0.5 and 0.3.
- **AUC:** the trapezoid rule over the empirical ROC curve (owner decision).
- **AIC and BIC:** `AIC()` and `BIC()` on the unweighted fit. With weights, $-2\ell + 2k$ and $-2\ell + k \ln n$ from the pseudo-likelihood computed directly, to compare with Stata's `estat ic` (the module hides them).
- **Not compared:** Stata's margins `r(V)` off-diagonal elements. Their diagonals are compared through the SEs.
- **Package versions:** recorded in each file's `attr(, "versions")`, along with the reruns, the final gradient and the gap between `estfun()` and the exact score.

The L0 pre-check, against Stata's default-tolerance fits, gave these largest relative differences:
- coefficients: $7.7 \times 10^{-11}$ (logit) and $2.0 \times 10^{-9}$ (probit);
- OIM, robust and clustered SEs: $5.2 \times 10^{-10}$ or less, using the hand-computed observed bread for probit;
- AME estimates and SEs: $4.9 \times 10^{-9}$ or less;
- predictive margins: $6.2 \times 10^{-10}$ or less.

`marginaleffects` must be at least 1.0.0. It is used only in `validation/`, from a library outside the package's dependencies, and never in `DESCRIPTION`.

### Simulated data (`14_simulate_binary.R`)

A latent-index model on the x1, x2, f1, cluster_id and w of `sim_ols_pw`, unchanged and in the same row order (owner decision).

**The model:**
$$y^* = b_0 + 0.45\,x_1 - 0.33\,x_2 + 0.40\,\text{Middle} + 0.95\,\text{High} + a_g + e,$$
with:
- a cluster effect $a_g \sim N(0, 0.5^2)$, one per cluster;
- a standard logistic error $e$;
- $\text{ybin} = \mathbf 1(y^* > 0)$;
- $b_0$ set, after $a_g$ is drawn and before $e$ is drawn, so that the expected event rate given the covariates and the cluster effects is 0.30.

`ybin_f` is `ybin` as a factor with levels No, then Yes. Both the dataset and the redraws below come from one function, `generate_binary(seed)`, which draws $a_g$ and then $e$.

**The seed rule** (owner decision, fixed before any redraw):
- **The rule:** use the first seed from 23261027 upward at which every logit coefficient lies within 2 SD of its design mean over the redraws.
- **The redraws:** the design means and SDs come from 300 redraws, `generate_binary(24261027 + r)`, each fit by logit. The seeds 23261027 (script 00's seed + 3 × 10⁶) and 24261027 + r overlap no other script's seeds.
- **Why:** seed 23261027 gave an x1 coefficient 3.45 SD below its design mean (logit; probit 3.36). Rebuilding the latent index from `sim_binary.csv` with that seed reproduced every row of `ybin`, so it was a valid but unlucky draw, not a bug.
- **The result:** the rule chose **seed 23261028** ($b_0 = -1.379362$), where the largest |z| is 1.71 (logit) and 1.73 (probit), both for x1.

| Term | Latent | Population-averaged (logit) | Redraw mean (logit) | Estimate (logit) | z | Redraw mean (probit) | Estimate (probit) | z |
|---|---|---|---|---|---|---|---|---|
| Intercept | $b_0$ | −1.3188 | −1.3316 | −1.3509 | −0.23 | −0.8028 | −0.8194 | −0.34 |
| x1 | 0.45 | 0.4289 | 0.4305 | 0.3398 | −1.71 | 0.2564 | 0.2021 | −1.73 |
| x2 | −0.33 | −0.3146 | −0.3221 | −0.2819 | 0.70 | −0.1912 | −0.1694 | 0.64 |
| Middle | 0.40 | 0.3815 | 0.3853 | 0.3756 | −0.08 | 0.2284 | 0.2259 | −0.04 |
| High | 0.95 | 0.9047 | 0.9153 | 0.9720 | 0.45 | 0.5481 | 0.5865 | 0.51 |

The table's columns:
- **Population-averaged:** the logit fit to $E[\text{ybin} \mid x]$ with $a_g$ integrated out (40-point Gauss–Hermite), at the intercept that gives an expected rate of 0.30. The cluster effect attenuates the latent slopes by a factor of 0.952 to 0.954.
- **Redraw means:** these also include the variation in $b_0$ across draws.
- **Probit:** it is misspecified for this logistic latent model, so its "design" values are the redraw means.

**The data:**
- **Events:** 587 of 2,000 (29.35%); by f1, Low income 185/825 (22.42%), Middle income 200/688 (29.07%), High income 202/487 (41.48%).
- **Per cluster:** 2 to 60 events (clusters of 10 to 152 rows), 7 to 109 non-events, and event rates of 0.103 to 0.636.
- **No separation:** the outcome classes overlap on x1 and x2, and every level of f1 and every cluster has both outcomes.
- **Fits:** logit and probit converge in 4 and 5 iterations. Fitted probabilities: logit [0.058, 0.760], probit [0.0464, 0.7511] (script 14's log; corrected in L6, where the range was given for both links).

**Bundled dataset:** a separate `data/sim_binary.omv`, registered in `jamovi/0000.yaml` as "Simulated binary data" (owner decision).
- **How it is written:** by script 14 with jmvReadWrite 0.4.14 (archive version 11.0, the same as jamovi 2.7.41's), not saved from jamovi.
- **Its contents:** f1 levels Low income, Middle income, High income and `ybin_f` levels No, Yes are stored in that order in its metadata. `ybin` is a Continuous integer column. Read back, every column matches the CSV.
- **To check in the click-through:** that jamovi 2.7.41 opens it with these orders (Section 7, item 17).
- **`data/sim_ols.omv`:** stays byte-identical. Its SHA-256 is `361D03AB55D80C1C9CB587E6F4A5EB24CF3C4E38539EB06C7863A2783202EE49`, unchanged through L2; L7 checks it again.

### Edge cases (`stata_binary_edge_behavior.dta`)

Each case is built from `sim_binary.dta` as in scripts 12 and 14b, for logit and probit, under OIM unless stated, with the tight tolerances.
- **What is stored:** the return code. For a fit that runs: its coefficient table, $\hat V$, the `e()` results, and the eigenvalues of $\hat V$ sorted from largest to smallest, as `eig_1` to `eig_k` (Mata's `symeigenvalues()`), so the rank can be read at any tolerance.
- **The L0 cases:**
  - (a) **a factor level predicting success perfectly:** a fourth level, "Events only" (`ybin == 1 & x1 > 1.5`). Stata drops it and its rows, and the reference stores the fit.
  - (b) **complete separation:** `xsep = ybin + 0.5 * runiform()` (seed 20261027). r(2000).
  - (c) **quasi-complete separation:** `xquasi`, as in L0. Stata's fit on the boundary rows is stored to document the departure, and the module rejects the case.
  - (d) **an outcome that doesn't vary:** r(2000).
  - (e) **an outcome coded 0/1/2:** Stata's zero-against-nonzero fit is stored, and the module rejects it.
  - (f) **an outcome coded 1/2:** r(2000), and the module rejects it.
- **The L2 cases** (explored in script 14b; the findings are in Section 1):
  - (g) a level predicting failure perfectly: dropped with its 123 rows;
  - (h1) and (h2) the reference level predicting success or failure: Stata drops its rows and omits the last level as collinear; the module departs;
  - (i1) complete separation by x1 + x2, and (i2) quasi-complete separation by xa + xb: Stata fits both with a note at its defaults. In the reference, at 1e-14 tolerances, (i2) is r(430). The module rejects both;
  - (j) intercept only, under OIM, robust, clustered and weighted clustered;
  - (k3), (k5) and (k6) 3, 5 and 6 clusters with 4 slopes, clustered;
  - (l) a collinear predictor placed last;
  - (m) missing, zero and negative weights, separately and together, weighted clustered: the negative cases are r(402) in Stata, and the module drops those rows;
  - (n) all weights 1, under robust and clustered SEs.

### Monte Carlo (`18_coverage_mc_binary.R`)

500 replications (owner decision; CONVENTIONS 7). In each replication the package and the R reference compute 95% intervals for the four slopes and the four AMEs:
- **Unweighted:** logit and probit × OIM, robust and clustered, 24,000 indicators.
- **Weighted:** logit and probit × robust and clustered, 16,000 indicators.

That is 40,000 indicators in all.

**Pass condition:** the package and the R reference agree on every confidence-interval indicator, on the same seeds (owner decision; CONVENTIONS 7). Nominal coverage is reported for teaching and is not a pass condition.

**Data-generating process** (owner decision):
- **Design:** each replication draws a new design from script 00's process (`simulate()` in script 04), with seed $22261027 + r$. This gives 40 clusters of unequal size, and x2 has a cluster component. These seeds never coincide with those of scripts 04, 07 and 11 ($20261027 + r$, $21261027$, $21261027 + r$).
- **Outcome, with cluster structure:** $y_i = \mathbf 1(U_i < F(x_i'\beta))$, where $U_i = \Phi(\sqrt{\rho}\,a_g + \sqrt{1-\rho}\,e_i)$, with $a_g$ and $e_i$ independent standard normals drawn from the same stream after the design, and $\rho = 0.3$.
  - Each $U_i$ is exactly uniform, so $\Pr(y_i = 1 \mid x_i) = F(x_i'\beta)$: the marginal model is correctly specified.
  - The outcomes are correlated within clusters, so the clustered SEs are the ones that should cover, and the model-based and robust SEs show what ignoring clustering costs.
  - The same $U_i$ serve both links.
- **True $\beta$**, script 14's design values (owner decision):
  - **Slopes:** x1 0.45, x2 −0.33, Middle 0.40, High 0.95, for both links.
  - **Intercept:** set in each replication, as in script 14, so that the expected event rate $\frac1n\sum_i F(x_i'\beta)$ is 0.30 given that replication's $X$. There is no cluster effect to integrate here, because the cluster structure is in $U_i$.
  - **Probit:** the same slopes on the probit scale make every effect stronger than under logit. The coverage comparison does not depend on that.
- **Weighted variant:** the same samples, with $w_i = 1/\pi_i$ and $\pi_i = 0.1 + 0.8\,\Lambda(-x_{1i} + 0.5 v_i)$, as in script 07. The $v_i$ are drawn from the same stream after $e_i$. Because the marginal model is correctly specified, weighted ML is consistent for $\beta$.
- **Targets:**
  - For each slope, the true $\beta_j$.
  - For each AME, the sample AME at the true $\beta$, conditional on the simulated $X$ of that replication (owner decision). That is $\frac{1}{W}\sum_i w_i f(x_i'\beta)\beta_j$ for a covariate, and the corresponding discrete change for a factor level, with $w_i = 1$ unweighted.

**L3 result** (2026-10-28; outputs `validation/output/18_coverage_mc_binary_*.csv`, LF endings):
- **The pass condition is met:** all 40,000 interval indicators are identical for the package and the reference, and no package fit was rejected. The largest difference between interval bounds was $1.5 \times 10^{-9}$. Package fits took 4 or 5 iterations.
- **Nominal coverage of the 95% intervals:**
  - **Clustered SEs, unweighted and weighted:** 0.92 to 0.96 for every slope and AME.
  - **OIM and robust SEs:** about right for x1 and the factor levels, and for x2 0.53 to 0.60. x2 has a cluster-level component, and the outcomes are correlated within clusters, so ignoring the clustering understates its uncertainty.
  - **Probit OIM and robust AME of x1:** 0.87.

### Decision rules

These are PILOT_SPEC Section 3's, unchanged.
- **Parity:** a relative difference of $10^{-6}$, or an absolute $10^{-8}$ when the reference is below $10^{-6}$ in absolute value, and an absolute $10^{-10}$ for $p$-values. This covers $\hat\beta$, SEs, $z$, CI bounds, $\ell$, $\ell_0$, $\chi^2$, pseudo $R^2$, AIC, BIC, AUC, the odds ratios and every margins quantity.
- **Exact agreement:** $N$, $G$, the df, the classification counts and the omitted terms.
- **Reporting:** the comparison reports the largest relative difference for each quantity.
- **Failures:** any failure stops work and is reported, and reference files are never edited (hard rule 1).
- **R reference:** the same rule applies to the package against the R reference.

**L2 result** (`17_compare_binary_references.R`, 2026-10-28):
- **Counts:** 1,738 values compared: 1,738 passed and 0 failed, with 978 skipped.
- **The skips:**
  - 320 base-level rows that only Stata stores;
  - 60 convergence results and strings;
  - 590 margins `r(V)` elements, whose diagonals are compared through the SEs;
  - 8 return codes for classification and `lroc` with weights.
- **No value needed the absolute fallback.** The 108 exact comparisons (N, cluster counts, df, rank and classification counts) were all equal.
- **Largest relative differences:** among $p$-values, $9.1 \times 10^{-8}$, for the weighted robust logit AME of x2. Without $p$-values, by family:
  - **Coefficients:** $2.1 \times 10^{-13}$;
  - **$\hat V$:** $4.8 \times 10^{-12}$;
  - **Fit:** $2.9 \times 10^{-13}$;
  - **Odds ratios:** $7.0 \times 10^{-15}$;
  - **AMEs:** $2.4 \times 10^{-9}$;
  - **MEMs:** $9.8 \times 10^{-10}$;
  - **Predictive margins:** $1.6 \times 10^{-13}$;
  - **Classification:** 0;
  - **AUC:** $2.9 \times 10^{-9}$;
  - **Information criteria:** $3.1 \times 10^{-16}$.
- **Why the margins differ most:** the AME and MEM differences come from numerical derivatives, in `marginaleffects` and in Stata's `margins` respectively.

### Rerunning the pipeline (2026-11-02)

Scripts 12 to 18 were rerun in the working repository on 2026-11-02, one at a time in pipeline order, with `RAIDERMETRICS_REF_DIR` set to a scratch folder outside it, and reproduced every output. This replaces the scratch copies of L6 (Section 6, "L6 result"). What the rerun established for the next one:

- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` unset, every script writes where the table says. With it set (since 2026-11-02; script 16 already did), every output goes to that folder instead: the logs and data files of do-files 12, 13 and 14b, script 14's `sim_binary.{csv,dta}` and `sim_binary.omv`, the references and log of do-file 15, the references of script 16, script 17's CSV and the Monte Carlo CSVs of script 18. Nothing then reads `validation/reference/`: script 17 reads the references from the same folder, and do-file 13 reads do-file 12's `12_sim_binary.dta` from it. The other inputs are the committed data: `sim_ols_pw.{csv,dta}` (scripts 12 and 14) and `sim_ols.csv` (18), and `validation/data/sim_binary.dta` (14b, 15 and 16), not script 14's rerun copy, which equals it value for value. Do-file 15 still stops if any of its targets exists. A rerun with the variable set leaves every tracked file untouched: afterwards `git status` listed no output, data or reference file.
- **The comparisons** (CONVENTIONS 7): byte identity by SHA-256 where the output is deterministic; every other value under the decision rules above; the Monte Carlo interval indicators exactly.
- **Expected differences.** Byte-identical: `sim_binary.csv`, the ten `r_binreg_*.rds` references (which match `SHA256SUMS`), script 17's CSV and script 18's three CSVs, so the 40,000 interval indicators agree exactly. The differences, all expected:
  - **The `.dta` header timestamps** (haven and Stata write the time of writing): `sim_binary.dta` (haven), the files of do-files 12 (two), 13 and 14b, and the eleven references of do-file 15. Every value and every label is exactly equal.
  - **The date in do-file 15's notes:** each of its eleven files carries the note "Written by validation/15_stata_binary_reference.do on <date>", from `c(current_date)`.
  - **The padding of Stata's `.dta` files:** the bytes after the NUL terminator of the fixed-width variable-name, format, value-label-name and variable-label fields, in the value labels' and characteristics' name fields and after the sort list's terminator. Stata leaves them unset, so they hold whatever memory held; no reader uses them. L6 recorded the same ("header timestamps and padding bytes").
  - **The zip entry dates of `sim_binary.omv`;** its five entries are identical.
  - **Log lines of do-files 12, 13, 14b and 15** (their `validation/output/` logs): the log's path; the opening, run and closing times; each `save` or `use` command echoed as written (with the folder's macro) and Stata's messages after it, with the new folder's path and, before a save into the new folder, the note "(file … not found)". No other line differs.
  - No output of this pipeline has timing rows.
- **The Stata batch logs** were scanned for the license's serial number and licensee as CONVENTIONS 7 describes ("The serial-number scan") and deleted. The scan of 2026-11-02 read the 16 batch logs of the four pipelines' do-files (01 to 31) before any was deleted. It found neither the serial number nor either banner line in any kept file, in any of the repository's 150 revisions, or in any commit message or identity. The licensee's name and organization appear only where the owner is named as the author, as CONVENTIONS 7 expects.
- **Run times on this machine:** 12 21.2 s, 13 14.1 s, 14 8.2 s, 14b 12.1 s, 15 50.5 s, 16 3.0 s, 17 0.5 s, 18 6.1 min.

---

## 5. Tests (`tests/testthat/`)

1. **Parity with the ten Stata references:**
   - coefficients, SEs, $z$, $p$, CIs, the model test, $\ell$, $\ell_0$, pseudo $R^2$;
   - unweighted only: AIC, BIC, classification at 0.5 and 0.3, AUC. With weights, the test checks that the module returns NA for AIC and BIC, and counts Stata's weighted values as skips, "undefined under probability weights (CONVENTIONS 4)" (owner decision);
   - logit only: the odds ratios;
   - AMEs, MEMs and predictive margins with their SEs.
2. **Parity with the R references.**
3. **Headless `binreg()` calls**, checking the same numbers. These cover every table and its visibility, the "LR" and "Wald" titles, the log-likelihood title (which changes only with weights) and the hidden weighted items with their footnotes. The syntax-mode call round-trips with variable names containing spaces.
4. **Edge cases**, each expecting a correct result or a clear rejection:
   - every case in `stata_binary_edge_behavior.dta`:
     - case (a) checks the dropped rows, $N$ and the Notice; cases (b) to (f) check the rejection codes; case (g) checks the dropped rows and the Notice;
     - cases (h1) and (h2) check parity after Stata's factor coefficients are converted to the module's reference level, and the `reference_changed` Notice;
     - cases (j) and (k) check the blank tests, their df and the footnotes;
     - case (l) checks the omitted term;
     - case (m) checks the Notices and their counts. For missing and zero weights it checks the module's fit against Stata's. For negative and combined weights, where Stata stops with r(402), it checks the coefficients against an independent `glm()` fit on the rows with a positive weight;
     - case (n) checks the equality with the unweighted fits;
   - **separation by a combination of covariates:** (i1) and (i2) must be rejected with `separation_combination`, for both links;
   - **the negative controls**, for both links, neither of which may be rejected:
     - an identified model with one row at $|x\beta| > 37$ (so its fitted probability is numerically 0 or 1), which must also match an R fit;
     - the same model with x1 multiplied by $10^5$ (owner decision). Its x1 coefficient, SE, AME and MEM must equal the unscaled fit's divided by $10^5$, and every other quantity must be unchanged, under the parity rule;
   - every rejection code in Section 3;
   - an outcome given as a two-level factor, as a Nominal 0/1 and as numeric 0/1, all giving identical results;
   - the event level reversed, which negates $\hat\beta$ and every AME;
   - a three-level factor outcome;
   - missing values, an empty dataset, names and labels with spaces, accents and apostrophes, a single-level factor and an ordered factor;
   - one cluster, and no cluster variable;
   - weights under OIM;
   - weights multiplied by 10, which leaves every result unchanged;
   - all weights 1, which equals the unweighted robust and clustered fits.
5. **`.init()` on a zero-row data frame** builds the expected rows for every table, with and without weights and for both links.
6. **Convergence:**
   - the fit matches a refit at stricter thresholds within $10^{-12}$;
   - setting the iteration limit low (an argument of `binreg_fit()` for testing) triggers `not_converged`.
7. **The data-level-weights Notice** appears, and the numbers stay unweighted.
8. **Every existing test still passes**, including the ASCII guard on `tests/` and `test-messages.R`, which is extended to `R/binreg.b.R`.

All tests run against jmvcore 2.7.35.

---

## 6. Phases

| Phase | Work | Done when |
|---|---|---|
| L0 | Exploratory Stata do-file, gap check and R comparison | Done; committed at `bbae928` |
| L1 | This specification, and `13_stata_binary_convergence.do` (done) | Owner approves it |
| L2 | Scripts 14, 14b and 15 to 17. The owner reviews the do-file before script 15 runs. The edge cases are explored, then the module's behavior in the cases marked "not explored in L0" is settled with the owner | Stata and R references agree under the decision rules. The reference files are read-only. **Done 2026-10-28:** 1,738 of 1,738 compared values passed (Section 4, "L2 result"), and the 21 reference files are read-only |
| L3 | `binreg_fit()` and tests 1, 2, 4 and 6; script 18 | Those tests pass. Script 18's indicators agree with the R reference's on every interval. **Done 2026-10-28:** 4,878 checks in 147 tests, 0 failed, 4 skipped (the weighted AIC/BIC); 40,000 of 40,000 indicators identical |
| L4 | jamovi files, `jmvtools::prepare()`, headless tests; the "R equivalent" design (Section 3) | Tests 3, 5, 7 and 8 pass. The full suite's counts are reported. The L4 checks of Section 3 are resolved (`defaultLevelIndex`, `visible:` with `link:logit`, `setVisible()`). **Done 2026-10-28:**<br>• 5,206 checks in 165 tests, 0 failed, 4 skipped;<br>• `defaultLevelIndex` counts from 0 and the client fills in a level;<br>• `(oddsRatios && link:logit)` evaluates in jmvcore 2.7.35;<br>• `Column$setVisible(FALSE)` sends Visible NO, which the client hides;<br>• the event level is a String option, and the classification visibility is on the tables (see above);<br>• the module was built and installed into 2.7.41 |
| L5 | Install into jamovi 2.7.41 (hard rules 2 and 7). The owner runs the click-through there, and again in the current series (CONVENTIONS 7), installed as in PILOT_SPEC Phase 7, item 9 | Every item in Section 7 passes in both series. **Done 2026-10-29:** the UI suite passed all 433 checks in 2.7.41 and in 28.14, with the same displayed text in both (Section 7, "Results of the UI suite") |
| L6 | A fresh subagent clones the repository, reruns all tests and scripts 17 and 18, and checks the serial number, reference hashes and ASCII guard, as in PILOT_SPEC Phase 6 | The independent run agrees. **Done 2026-10-29:** every step passed (Section 6, "L6 result") |
| L7 | Release 0.3.0:<br>• `data/sim_binary.omv`, with `sim_ols.omv`'s SHA-256 shown unchanged;<br>• the README: the Stata equivalences, a "Relation to R defaults" section from Section 2, the departures under CONVENTIONS 2.3 as known behaviors, and the validation summary;<br>• a README section "Using the syntax in R": the install command for when the repository is public (`remotes::install_github("DJLacombeTTU/raidermetrics")`), a note on `vars()`, which works only inside an analysis call: no package defines it (neither jmvcore nor jmv), and the analysis functions read it without evaluating it, so the syntax jamovi shows runs without `library(jmvcore)` (O7 finding; this plan had assumed the call needs it), and a note that hand-written `binreg()` calls pass `eventLevel = NULL` for the default event;<br>• `jamovi/0000.yaml`;<br>• find out from the jamovi developer documentation or jmv's own practice what an analysis's version (the `version` of an `.a.yaml`) controls, and bump `ols.a.yaml` only if that convention requires it;<br>• an output-folder option for script 17, in the style of `RAIDERMETRICS_REF_DIR`, and one for script 15 that defaults to today's behavior (writing to `validation/reference`), so that a verification needs no scratch copies of the repository (changing script 15 does not touch the committed references);<br>• the update to the jamovi library submission | The owner approves the release commit. **Not released on its own:** 0.3.0's work shipped with 0.4.0 (NEWS.md). The library submission moved to RELEASE_1_0_PLAN.md, R9 (2026-11-12) |

At every phase, Claude Code commits only when the owner asks, and pushes only when the owner explicitly says to push.

### L6 result (fresh-clone verification, 2026-10-29)

A new subagent with no context from the earlier sessions cloned `origin/main` at commit `3eab6dc` into `jamovi_dev\l6_clone`, outside the working repository, and wrote every other output under `jamovi_dev\l6_scratch`. It was given only the repository URL, CLAUDE.md, CONVENTIONS.md, PILOT_SPEC.md, this spec and the owner's instructions. It reported and changed nothing. The decision rule was CONVENTIONS 7, plus byte identity where stated.

| Step | Result | Evidence |
|---|---|---|
| Tests, `test_local()` | Pass | jmvcore 2.7.35: 167 tests, 5,249 checks, 0 failed, 4 skipped (the weighted AIC/BIC). L4's 165 tests and 5,206 checks grew through the L5 tests: the suite at the L4 commit `23721d5` gives exactly 5,206 in 165 |
| Scripts 16 and 17 | Pass | The 10 new `r_binreg_*.rds` files are byte-identical to the committed ones. Script 17: 1,738 of 1,738 compared values pass and 978 are skipped, with no absolute fallback and all 108 exact comparisons equal |
| Script 15 (Stata) | Pass | No `r(###)` error. 5,910 values in the 11 files are exactly equal to the committed references; only the `.dta` header timestamps and padding bytes differ |
| Serial number | Pass | It appears only in the batch log of the scratch copy, which is not in Git. It is in no tracked file, revision, commit diff or commit message (the scan's procedure: CONVENTIONS 7, "The serial-number scan") |
| References | Pass | All 37 match their Git blobs and the working repository's copies, and none was ever modified. All 37 are read-only in the working repository |
| Monte Carlo, scripts 04, 11 and 18 | Pass | All 7 CSVs are byte-identical to the committed ones. Script 18: 40,000 of 40,000 indicators, largest bound difference 1.54e-9 |
| Data | Pass | `sim_ols.omv` has the recorded SHA-256. Script 14 regenerates `sim_binary.csv` byte for byte |
| Build and install, 2.7.41 | Pass | `Built: R 4.5.0; 2026-10-29 00:58:42 UTC`. Hard rule 7 holds, and the generated files are identical to HEAD |
| UI suite, 2.7.41 | Pass | 433 of 433 checks (236 OLS, 197 binary). `%APPDATA%\jamovi` was restored byte for byte |
| Install and UI suite, 28.14 | Pass | `Built: R 4.6.0; 2026-10-29 01:24:15 UTC`; 433 of 433, with the same displayed text as 2.7.41 for every check; restored byte for byte |
| Reinstall, 2.7.41 | Pass | `Built: R 4.5.0; 2026-10-29 01:49:37 UTC` |
| Documentation | Pass, with corrections | Every quoted result it could compare agrees, including the L2 and L3 numbers and every expected number in Section 7, items 1 to 9. Three corrections followed: the test count (above), the versions (Section 3), and the probit fitted-probability range (Section 4). The README's 0.2 test count is due for update in L7 |

Scripts 17 and 15 ran in scratch copies of the clone, because neither could yet write to another folder (an L7 task, done on 2026-11-02: both follow `RAIDERMETRICS_REF_DIR`, Section 4, "Rerunning the pipeline"). Not checked, because no step produces them: the results of scripts 12, 13 and 14b and of the L0 Mata checks, and the owner's observations from earlier phases.

---

## 7. Click-through checklist (owner, Phase L5)

The checklist runs in jamovi 2.7.41 and again in the current series (CONVENTIONS 7). The data are "Simulated binary data" (`data/sim_binary.omv`), opened from the Data Library. Unless an item says otherwise, the model is:
- Dependent Variable ybin, Covariates x1 and x2, Factors f1;
- Logit, Model-based (OIM).

The expected numbers below come from the L2 Stata references (`validation/reference/stata_binreg_*.dta`), shown to jamovi's three decimals.

1. Defaults:
   - Model Fit: N 2000, Log likelihood −1136.152, LR χ² 148.720 on 4 df, $p$ < .001, pseudo $R^2$ 0.061, AIC 2282.303, BIC 2310.308.
   - Coefficients: x1 0.340 (0.052), x2 −0.282 (0.039), f1: Middle income 0.376 (0.121), f1: High income 0.972 (0.128), Intercept −1.351 (0.087).
   - The event footnote names ybin = 1.
   - AMEs: x1 0.065 (0.010), x2 −0.054 (0.007), Middle 0.068 (0.022), High 0.196 (0.026).
2. Probit:
   - Log likelihood −1135.896, LR χ² 149.232.
   - x1 0.202 (0.031), x2 −0.169 (0.023), Middle 0.226 (0.071), High 0.587 (0.077), Intercept −0.819 (0.050).
3. Logit, Robust, then Clustered on cluster_id:
   - The estimates are unchanged.
   - The log-likelihood title stays "Log likelihood", because no weights are set (CONVENTIONS 5).
   - The test title becomes "Wald χ²", with 140.355 (Robust) and 110.402 (Clustered), and the test footnote changes to the Wald wording. Clustered also shows Clusters 40.
   - The x1 SEs are 0.052 (Robust) and 0.063 (Clustered).
4. Odds ratios:
   - x1 1.405 (0.073), x2 0.754 (0.030), Middle 1.456 (0.177), High 2.643 (0.338), Intercept 0.259 (0.023), with the baseline-odds footnote.
   - Switching to Probit disables the checkbox and hides the table; switching back restores it.
5. Marginal effects at the means: x1 0.068 (0.010), x2 −0.057 (0.008), Middle 0.069 (0.022), High 0.203 (0.027). Turning MEMs on and off does not blank the other tables.
6. Predictive margins: Low income 0.223 (0.014), Middle income 0.291 (0.017), High income 0.419 (0.022). The table has no $z$ or $p$ columns (from the L5 change below).
7. Classification and AUC:
   - Cutoff 0.5: sensitivity 13.80%, specificity 95.75%, 71.70% correctly classified; AUC 0.665.
   - Cutoff 0.3: sensitivity 58.09%, specificity 65.04%, 63.00% correctly classified. Only the classification tables change.
8. Probability weights w under Model-based (OIM): the results are replaced by "Probability weights require Robust or Clustered standard errors."
9. Clustered on cluster_id, with w:
   - x1 0.355 (0.068), Wald χ² 125.766, and the footnote "Sum of weights: 4,636.452."
   - The title is now "Log pseudolikelihood", with −2716.754. Pseudo $R^2$ is 0.067, with the footnote that it is computed from the pseudo-likelihood.
   - AIC, BIC, AUC and the classification tables are hidden, each with its footnote.
   - AMEs: x1 0.071 (0.013).
10. Event level: use ybin_f (No, Yes) as the dependent variable.
    - The Event Level box shows None, the numbers are those of item 1, and the footnote reads "Event: ybin_f = Yes (the default; choose another level in Event level)."
    - Choose No: every coefficient and AME changes sign, and the footnote reads "Event: ybin_f = No.".
11. Toggle the CI, AME and odds-ratio checkboxes. Each table updates in place, and none goes blank and refills.
12. The outcome rule. On a copy of the data, make a Continuous variable equal to ybin + 1: it is rejected with the message of `dep_not_binary`. Set it to Nominal: it is accepted, with event 2 (the larger value, the default), the default footnote and the numbers of item 1. Put f1 as the dependent variable: it is rejected.
13. Missing values in x1: N drops and the Notice gives the count. An empty dataset: no crash.
14. jamovi's data-level weights set to w: jamovi's STRONG_WARNING, then the module's INFO Notice, and unweighted numbers.
15. Syntax mode: the R call reproduces item 9's numbers in RStudio.
16. Save as .omv with a `binreg` and an `ols` analysis, close, and reopen: both restore. A file saved under 0.2.0 reopens unchanged.
17. The Data Library shows both "Simulated OLS data" and "Simulated binary data".
    - The first is unchanged: six columns, and the numbers of PILOT_SPEC click-through item 1.
    - The second opens with seven columns: x1, x2, f1, cluster_id, w, ybin and ybin_f.
      - **f1:** its levels are in the order Low income, Middle income, High income.
      - **ybin_f:** No, Yes.
      - **ybin:** Continuous.

The perfect-prediction and separation cases are covered by test 4. They need computed columns that the click-through would have to build by hand.

Results (owner, 2026-10-28, jamovi 2.7.41 with raidermetrics built 2026-10-28 16:38:14 UTC; DESCRIPTION still says 0.2.0, which changes in L7):
- Items 1 to 11 and 13 to 17 passed.
- Item 12 passed except the Nominal path, which a computed variable in 2.7.41 cannot test. `test-binreg-headless.R` covers it: a factor with levels 1 and 2 has event 2, the coefficients of ybin and the footnote "Event: y12n = 2."
- Item 15 ran with `pkgload::load_all()`, because raidermetrics is not installed in the R library. It reproduced item 9's numbers to 7 significant digits.
- Item 16 used `jamovi_dev/clickthrough_binreg.omv`, outside the repository.

Changes after the 2.7.41 run (owner), built and installed 2026-10-28 17:38:18 UTC, with headless tests:
- `dep_not_binary` adds the sentence about Nominal only when the outcome is numeric with exactly two distinct values.
- The Predictive Margins table has no $z$ and $p$ columns. The SE, the CI and the footnotes stay.
- L7 gains the README section "Using the syntax in R" (Section 6).

The run in the current series was then replaced by the automated click-through (CONVENTIONS 7): the UI suite in `uitest/` runs every item of this section and of PILOT_SPEC Section 6 in a real jamovi, with expected values computed in R from the estimators or the references.

Results of the UI suite (2026-10-28 and 29), after the decisions below on the event level and blank cells:
- **jamovi 2.7.41** (`Built: R 4.5.0; 2026-10-29 00:11:45 UTC`), run folder `uitest/results/2.7.41_2026-10-29_3`: 433 of 433 checks passed, 0 failed, 0 skipped. That is 236 checks for the 22 OLS items and 197 for the 17 binary items here.
- **jamovi 28.14** (`Built: R 4.6.0; 2026-10-28 23:11:29 UTC`, installed as in PILOT_SPEC Phase 7, item 9), run folder `uitest/results/28.14_2026-10-28_5`: 433 of 433 checks passed, 0 failed, 0 skipped.
- **The same displayed text in both series:** compared check by check, all 433 checks showed identical text, with the same result. This includes the Event level box at "- None -", the Odds ratios checkbox disabled under Probit, the tables and columns hidden under weights, the empty blank cells, the Notice types, and the syntax round trip.
- **Where the series differ:** only in how the interface reacts to a test driver, all handled by the suite. In 28.14 a ribbon menu can miss a click, a click on the selected cell starts an edit, and the Add menu holds each entry twice. The 28.14 `.jmo` also holds the top-level README, which R 4.6 installs.
- **The first 28.14 run** passed 415 of 433. Its 18 failures were two of the suite's own actions on the data grid (OLS item 7 and binary item 12), with no expected value involved, and were fixed in `uitest/lib/jamovi.mjs`.
- **After every run** `%APPDATA%\jamovi` was restored byte for byte, with the modules folder unchanged, and no jamovi process was left.

Decisions made during L5 (owner):
- **The event level follows R** (Section 1, "Outcome"; CONVENTIONS 4). `eventLevel` is a Level option with `allowNone`, so the Event level box starts at None. The bundled ybin set to Nominal lists its levels 1, 0, and the L4 design defaulted it to event 0; under the rule the default event is 1.
- **Blank cells are empty** (CONVENTIONS 3). The jamovi layer writes "" rather than NA, which jamovi shows as ".".

---

## 8. Acceptance

Version 0.3 is complete when:
- every test and decision rule in Sections 4 and 5 passes;
- script 18's indicators agree with the R reference's on every interval;
- every click-through item passes, in both jamovi series;
- the independent verification in Phase L6 agrees;
- the owner approves the release.
