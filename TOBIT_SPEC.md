# TOBIT_SPEC.md: Tobit, Truncated and Interval Regression

The eighth and ninth analyses in the `raidermetrics` module, version 0.9.0, and a tenth, interval regression, planned for version 0.10.0. They give students regression models for a continuous outcome that is observed only within limits. The model is $y^* = x'\beta + \varepsilon$, $\varepsilon \sim N(0, \sigma^2)$. In **censored** data (Tobit) values beyond a limit are recorded at the limit. In **truncated** data rows beyond a limit are missing from the sample altogether. In **interval** data each row's value is known only to lie in a range. Each model offers model-based, robust and clustered SEs, probability weights, and the marginal effects on four statistics (the latent mean, the observed mean $E(y)$, the mean within the limits $E(y \mid a < y < b)$ and the probability $\Pr(a < y < b)$), as Stata's `tobit`, `truncreg`, `intreg` and `margins` provide.

**The design constraint** (the owner, T0 prompt): one shared estimator for censored and truncated normal regression, with per-row lower and upper bounds. Tobit (fixed limits, censoring), truncated regression (fixed limits, truncation) and interval regression (per-row bounds) are then special cases (Section 1, "The general form").

Status: **Phase T0 (feasibility and exploration) done and approved, 2026-11-08;** the owner settled TD1 to TD12, changing TD2 and TD7 and adding to TD4 (Section 0, "Settled by the owner"). Branch `dev-0.9` from `main` at `7d35e3a`. **Phase T1, this specification, approved by the owner 2026-11-08,** with the T1 design choices T1-D1 to T1-D10 as recommended (Section 0, "T1 design choices"); T4 must check the marginal-effects tables in the jamovi window at a normal size, with a screenshot in its report (since the T3 approval: the stacked per-statistic tables and the comparison table). **Phase T2 done 2026-11-08** (Section 6, "T2 Stage A result" and "T2 Stage B result"): the simulated data, the evaluator `limml`, scripts 56 to 60, 18 reference files in `SHA256SUMS` and two bundled files in `bundled_data_SHA256SUMS`; the grid 4,017 of 4,017 and the edge cases 637 of 637 under the decision rule. **Phase T3 done 2026-11-08** (Section 6, "T3 result"): `limreg_fit()` with tests 1, 2, 4, 5, 6 and 8, all passing, and script 61, whose 103,000 interval indicators and 7,500 statistics agree with the R reference; **approved by the owner 2026-11-08** with three decisions (Section 0, "Settled at the T3 approval"), carried out (Section 6, "T3 result"). **Phase T4 done 2026-11-08** (Section 6, "T4 result"): the jamovi layer, tests 3, 7, 9 and 10, the README's R equivalent blocks, built and installed into 2.7.41, and the screenshot check. **T4 approved by the owner 2026-11-08** with three points; **Phase T5 done 2026-11-08** (Section 6, "T5 result"): the step limit and the fits that stop short (`maximum_near_boundary`), the SE footnote convention confirmed, and the two item files passing in both series. **T5 approved by the owner 2026-11-08. Release step 1 for 0.9.0** (CLAUDE.md, "Releasing a version"): the version 0.9.0 in `DESCRIPTION` and `0000.yaml`, the README's Tobit and truncated regression parts (the analyses, the datasets, a syntax example, the Stata equivalents, the R defaults, the validation and the known behaviors), and the NEWS entry; the branch pushed for the fresh-clone gate (T6). **Phase T6, the fresh-clone gate, passed 2026-11-08 and 2026-11-09** at `8db7d55` (Section 6, "T6 result"): scripts 56 to 61 reproduced (Section 4, "Rerunning the pipeline (T6)"); 956 tests, 0 failed; 3,250 of 3,250 checks in each series; **approved by the owner 2026-11-09.** **Phase T7, the release:** T6's 20 documentation findings fixed, `main` fast-forwarded to `dev-0.9` and tagged `release-0.9.0`. **Phase I0 (interval regression, exploration) done 2026-11-09** on `dev-0.10` from `main` at `release-0.9.0` (Section 6, "I0 result"): the decisions ID1 to ID15 proposed (Section 0, "I0: interval regression, the decisions proposed"), for the owner to settle; **approved by the owner 2026-11-09,** ID1 to ID15 as recommended with four additions (Section 0, "Settled at the I0 approval"). **Phase I1, the interval-regression specification, written 2026-11-09** (Section 3, "Interval Regression (I1)"; Sections 1, 4, 5, 7 and 8), with the design choices I1-D1 to I1-D12 (Section 0); **approved by the owner 2026-11-09,** I1-D2 changed to the option names `meLowerOn`, `meLower`, `meUpperOn` and `meUpper` (Section 0, "Settled at the I1 approval"). **Phase I2 done 2026-11-09** (Section 6, "I2 result"): scripts 62 to 66, 15 reference files in `SHA256SUMS`; the grid 6,048 of 6,048, the judged edge cases 358 of 358 and the classification 24 of 24 under the decision rule; script 67 (the Monte Carlo) in I3, with the estimator; **approved by the owner 2026-11-09,** with I1-D13 added (bracket codes with cut points; Section 0). **Phase I3 done 2026-11-09** (Section 6, "I3 result"): `limreg_fit(model = "interval")` with the existence rule, the corrected objective, the fit in Olsen's parameters and bracket mode; tests I-1, I-2, I-4 to I-6, I-8, I-11 and I-12 (I-3, I-7, I-9 and I-10 with the layer in I4); script 67; the verification on I0's 12,000 samples and 5,000 weighted ones (`maximum_near_boundary` 0); `test_local()` 1,006 tests, 0 failed. **Approved by the owner 2026-11-09,** with I-3, I-7, I-9 and I-10 moved to I4. **Phase I4 done 2026-11-09** (Section 6, "I4 result"): the jamovi layer of `intreg` (both entry modes, the Brackets table, the margins' limits), tests I-3, I-7, I-9 and I-10, every intreg code fired by a test, the README section and R equivalent block, NEWS; built and installed into 2.7.41, with the screenshots; `test_local()` 1,030 tests, 0 failed. **Approved by the owner 2026-11-09,** with the comparison footnote changed in all three analyses (`tobitreg` and `truncatedreg` to 0.10.0). **Phase I5 done 2026-11-09** (Section 6, "I5 result"): `clickthrough_intreg.yaml`, 23 items, 383 of 383 checks in 2.7.41 and in 28.14; the Tobit and truncated item files rerun and passing in both series; `test_local()` 1,030 tests, 0 failed. **Approved by the owner 2026-11-09. Release 0.10.0, step 1:** version 0.10.0, the README and NEWS, CLAUDE.md's gate amendments; both pipelines (56 to 61 and 62 to 67) rerun into a scratch folder and reproduced (Section 4, "Rerunning the pipeline before the 0.10.0 gate"); `dev-0.10` pushed for the gate (I6). **Phase I6, the fresh-clone gate, passed 2026-11-09 and 2026-11-10** at `c9ab2ae` (Section 6, "I6 result"): both pipelines, 56 to 61 and 62 to 67, reproduced; 1,030 tests, 0 failed; 3,633 of 3,633 checks in each series; **approved by the owner 2026-11-10,** with the `.omv` judgment confirmed. **Phase I7, the release:** I6's five documentation findings fixed, `main` fast-forwarded to `dev-0.10` and tagged `release-0.10.0`.

**Sources.**
- **Stata:** every Stata behavior cited here comes from `validation/exploration/t0_stata_tobit.do`, run in Stata 19 SE on 2026-11-08 in batch mode (123 s for the run whose outputs are cited).
- **R:** every R behavior comes from `validation/exploration/t0_r_tobit.R`, run in R 4.5.3 from the repository root (81 s). It uses:
  - haven 2.5.5, numDeriv 2016.8-1.1 and lpSolve 5.6.23 from the validation library, already pinned;
  - **censReg 0.5-40 and truncreg 0.2-5, added to the validation library in T0.** Nine dependencies came with them: maxLik 1.6-10, miscTools 0.6-30 and digest 0.6.39; censReg's glmmML 1.1.7 and plm 2.6-7; and plm's bdsmatrix 1.3-7, collapse 2.1.8, Rdpack 2.6.6 and rbibutils 2.4.1. All come from the Posit snapshot of 2026-10-23 that the library already uses, installed by `validation/00_setup_r_validation_lib.R` in 18.1 s, with the main library unchanged;
  - survival 3.8-6 and stats from R's own library.
- **AER was not added.** It would bring 40 more packages through `car` (`lme4`, `ggplot2`, `quantreg` and others; computed from the snapshot's `PACKAGES` file). Its `tobit()` is a wrapper of `survival::survreg()`, read in AER 1.2-17's `R/tobit.R` (the snapshot's source tarball): it builds a `Surv()` response, counting `y <= left` as left-censored and `y >= right` as right-censored, and calls `survreg(dist = "gaussian")`. So `t0_r_tobit.R` makes AER's exact `survreg` call, and its results are `AER::tobit`'s.
- **Three more scripts:**
  - `validation/exploration/t0_tobit_lib.R`: the general likelihood, written for the exploration only;
  - `validation/exploration/t0_r_mc.R`: two Monte Carlo studies, run pinned with `validation/mc_parallel.R` and 8 workers (34 s);
  - `validation/exploration/t0_r_names.R`: the name check, which reads live databases.

**Where the outputs go.** Every script writes only to the folder named by `T0_OUT`, here `%USERPROFILE%\Desktop\jamovi_dev\t0_work`, outside the repository:
- the do-file writes its log `t0_stata_tobit_run.log`, its data `t0_data.dta` and its results `t0_stata_results.dta` (long form: part, case, quantity, term, value, strvalue);
- `t0_r_tobit.R` writes `t0_r_compare.csv` (1,056 comparisons: every R value against Stata's, with the relative difference), `t0_r_behavior.csv` (what each fit or tool did) and `t0_r_derivs.csv` (analytic against numerical derivatives);
- `t0_r_mc.R` writes `t0_mc_A.csv`, `t0_mc_B.csv` and their summaries;
- `t0_r_names.R` writes `t0_names.csv`.

The batch logs were scanned and deleted as CONVENTIONS 7 says.

**How numbers are traced.** A number cited here is followed by its source:
- **[cmp: case, quantity]**: the rows of `t0_r_compare.csv` (the largest relative difference when a group is cited);
- **[beh: case, tool]**: a row of `t0_r_behavior.csv`;
- **[st: case, quantity]**: a row of `t0_stata_results.dta`;
- **[der: case]**: a row of `t0_r_derivs.csv`;
- **[mc: design]**: `t0_mc_summary_A.csv` or `t0_mc_summary_B.csv`.

**The exploration data.** These outcomes were drawn by the do-file (Stata seed 48261027). They are not the module's simulated data, which Section 4 designs. They use:
- the x1, x2, f1, cluster_id and w of `sim_ols_pw` (2,000 rows, 40 clusters);
- $x'\beta = 0.3 + 0.5x_1 - 0.4x_2 + 0.3\,\text{Middle} + 0.6\,\text{High}$;
- $\varepsilon = 0.5a_g + \sqrt{0.75}\,u$, with $a_g \sim N(0, 1)$ per cluster and $u \sim N(0, 1)$. So $\varepsilon \sim N(0, 1)$ in every row, correlated within clusters: the model holds row by row, and clustered SEs matter.

| Outcome | Construction | At the lower limit | At the upper limit | Model |
|---|---|---|---|---|
| `yl` | $\max(y^*, 0)$ | 585 | — | Tobit, left |
| `yr` | $\min(y^*, 2)$ | — | 328 | Tobit, right |
| `y2` | $\min(\max(y^*, 0), 2)$ | 585 | 328 | Tobit, two limits |
| `yv` | $y^*$ censored at `lv` (−0.5 in every third row, else 0) and `uv` = 1.5 + a uniform | 494 | 342 | Tobit with limits in variables |
| `lo`, `hi` | `yv` as an interval, missing on the censored side | | | interval regression |
| `yt` | drawn from $N(x'\beta, 1)$ truncated below at 0, by the inverse CDF of one uniform per row | | | truncated, exactly |
| `yt2`, `ytv` | the same uniform, truncated to (0, 2), and below at `lv` | | | truncated, exactly |

These counts come from [st: t_left, t_right, t_two, t_var; N_lc, N_rc]. The existence and edge-case variables are listed with their cases in Section 1.

---

## 0. Decisions

### Fixed by the owner (T0 prompt, 2026-11-08)

1. **Scope:** Tobit and truncated regression, with interval regression later (phases I0 to I7), all on **one shared estimator** for censored and truncated normal regression with per-row bounds.
2. **Branch:** `dev-0.9` from `main` at `7d35e3a`. No module code in T0, and jamovi stays closed.
3. **Validation tools:** hand-written R references, with `AER::tobit` or censReg and the truncreg package as reported comparisons where they can be pinned (above, "Sources").
4. **Process:** CLAUDE.md's "Phase template", which takes this specification through T1 to T7, with the fresh-clone gate combined with the release gate. New Monte Carlo scripts use `validation/mc_parallel.R`.

### Settled by the owner (T0 approval, 2026-11-08)

| # | Settled | Note |
|---|---|---|
| TD1 | Model-based (OIM) default SEs; robust and clustered available | as recommended |
| **TD2** | **Changed:** the Marginal Effects table (off by default; AME or MEM) shows **all four Tobit statistics side by side, grouped by statistic**: the latent mean, $E(y)$, $E(y \mid a < y < b)$ and $\Pr(a < y < b)$, as the owner's October plan said. **Truncated regression** shows the statistics that apply: the latent mean, $E(y \mid a < y < b)$ and the probability of being in the sample, $\Pr(a < y < b)$ | **Why (the owner):** the teaching point is that **the same coefficient gives four different effects**. On T0's `y2`, x1's coefficient 0.560 is its effect on the latent mean; its AMEs are 0.305 on $E(y)$, 0.145 on $E(y \mid 0 < y < 2)$ and 0.0394 on $\Pr(0 < y < 2)$. A single statistic at a time would hide that |
| TD3 | Fixed limits only; limits in variables with interval regression | as recommended. In T1 a limit becomes a checkbox with a number box, because the installed compiler's `Number` option takes no blank default (T1-D1) |
| **TD4** | (a) **with an addition**: the Notice also says "If units beyond the limit are missing from the data, rather than recorded at it, use truncated regression."; (b) and (c) as recommended | the owner |
| TD5 | The existence rule of Section 1 | as recommended |
| TD6 | LR or Wald; AIC and BIC without weights; no pseudo $R^2$; no specification test in 0.9; z | as recommended. **The CM test's over-rejection and Cragg's rejection under skewed errors go into the teaching notes** (Section 9) |
| **TD7** | **Changed: `tobitreg`, `truncatedreg`, `intreg` (later); the estimator `limreg_fit()`** | the owner chose `truncatedreg`, T0's alternative, over `truncnreg` |
| TD8 | Tobit and truncated regression together in 0.9; interval regression later | as recommended |
| TD9 to TD12 | z; $\ln\sigma$ and $\sigma$ in a Scale table; probability weights only; a row at a limit is censored | as recommended |

**And:** Stata's `margins, atmeans` with limits in variables, which uses row 1's limits silently, goes into a candidate StataCorp entry (Section 10). Nobody is contacted.

### Recommended in T0 (the record; settled above)

Each row gives T0's recommendation and its evidence, kept as written. TD1 to TD7 are the ones the T0 prompt asked for; TD8 to TD12 came out of the exploration.

| # | Decision | Recommendation | Evidence (T0) |
|---|---|---|---|
| TD1 | **Default SEs** | **Model-based (OIM)**, the joint observed information of $(\beta, \ln\sigma)$, as CONVENTIONS 3 and Stata's `tobit` and `truncreg` have it. Robust and clustered stay available; probability weights force robust or clustered (CONVENTIONS 4). Not robust as the default, unlike Poisson (COUNT_SPEC CD3): Tobit and truncated regression are not quasi-ML estimators, so a robust variance does not repair a wrong distribution | The likelihood uses the whole normal distribution: the score in $\beta$ is not linear in $y$ (Section 1). So $\hat\beta$ is inconsistent when the errors are not normal and homoskedastic, and a robust variance only describes the spread of an inconsistent estimator (inferred from the score; consistency is not tested in T0). **Where the model holds row by row, robust and model-based SEs agree:** robust/OIM is 0.993 to 1.011 for `tobit` and 0.976 to 1.042 for `truncreg`. **Clustered SEs differ with the cluster component:** 0.73 to 2.51 for `tobit` (x2, which varies by cluster, 2.16; the intercept 2.51) and 1.09 to 1.24 for `truncreg` (computed from [st: t_two, t_two_rob, t_two_cl, tr_left, tr_left_rob, tr_left_cl; V]) |
| TD2 | **Which marginal effects to show by default** | **Coefficients always** (they are the effects on the latent mean, $\partial E(y^*)/\partial x = \beta$). **One optional Marginal Effects table, off by default,** with a choice of statistic and of AME or MEM (AME the default):<br>- **Tobit:** the observed mean $E(y)$, Stata's `ystar(a,b)`, as the default statistic. Also available: $E(y \mid a < y < b)$ (`e(a,b)`), $\Pr(a < y < b)$ (`pr(a,b)`) and the latent mean (`xb`);<br>- **truncated regression:** $E(y \mid a < y < b)$, the mean in the truncated population the sample comes from, as the default. Also available: $\Pr(a < y < b)$ and the latent mean. $E(y)$ is not offered, since a truncated sample has no censored mean to report.<br>The limits are the model's own, so the student never types them twice | All four statistics, as AMEs, MEMs and average predictions, reproduce Stata's `margins` (Section 1, "Marginal effects"). They answer different questions. On `y2`: x1's coefficient is 0.560 (latent); its AME is 0.305 on $E(y)$, 0.145 on $E(y \mid 0 < y < 2)$ and 0.0394 on $\Pr(0 < y < 2)$ [st: t_two_m_ame_xb, ame_ystar, ame_e, ame_pr]. McDonald and Moffitt (1980) decompose the effect on $E(y)$ into the change in the probability of being uncensored and the change in the mean of the uncensored. **A single default keeps the table readable**; the choice is one ComboBox (D-options in T1) |
| TD3 | **How limits are entered** | **Fixed numbers only** in Tobit and truncated regression: two text boxes, "Lower limit" and "Upper limit", either left blank for no limit. **Limits that vary by row come with interval regression** (I phases), where each row's bounds are two variables. The estimator takes per-row bounds from the start, so nothing changes in it later | **Stata's `tobit` accepts variables since version 15:** `whatsnew14to15.sthlp`, item 5 ("You can now specify censoring points -- upper, lower, or both -- that vary observation by observation"). Since then `tobit.ado` (version 2.1.2, 27 Aug 2025) is a front end to `gsem ..., family(gaussian, lc() rc())`, and a caller below version 15 is sent to `tobit_14.ado`. **Under `version 14:` a variable limit stops with "must specify at least one of ll() or ul()", r(198)**, a misleading message [beh: t_var_v14]. `truncreg` accepts a variable lower limit [st: tr_var]. **A silent problem with variable limits:** `margins, atmeans` evaluates the statistics at the limits of the **first row** of the data. Stata's MEMs of $E(y)$ and $E(y \mid a < y < b)$ on `yv` equal those at row 1's limits within $3.3 \times 10^{-10}$ [cmp: t_var_m_mem_ystar, t_var_m_mem_e, margin at the limits of row 1]. They differ from the MEMs with each row's own limits averaged by 25% ($E(y)$), 84% ($E(y \mid a < y < b)$) and 395% ($\Pr(a < y < b)$) [cmp: t_var_m_mem_*, margin]. **R:** censReg refuses a vector ("argument 'left' must be a scalar (single number)") [beh: t_left_censReg]; `AER::tobit` takes vectors (its `ifelse()` construction); `survreg` takes any interval. jamovi's text box and variable box design is checked in T1 |
| TD4 | **The Tobit-equals-OLS and truncation-boundary messages** | **(a) No row at a censoring limit:** fit, with an INFO Notice: "No observation is at a censoring limit, so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of σ, so they are smaller than OLS's by the factor √((n − k)/n)." **(b) Rows at or beyond a truncation limit:** reject, with "N observations have values at or beyond a truncation limit. A truncated sample cannot contain them. If those values were recorded at the limit, the data are censored: use Tobit Regression." **(c) Every row at a censoring limit:** reject (TD5's existence rule, step 1) | **(a)** Tobit without limits, and with limits outside the data (−5, 10), gives OLS's coefficients within $8.1 \times 10^{-15}$ and $\hat\sigma = \sqrt{\text{RSS}/n}$ within $3.9 \times 10^{-15}$. Every OIM SE is OLS's times 0.99874922 = $\sqrt{1995/2000}$ [cmp: ed_nolim, ed_outside; beh: ed_nolim]. **(b)** `truncreg` drops such rows with only a note: on `yl`, whose 585 zeros sit at the limit 0, "(585 obs truncated)", N 1,415; on `yt` with `ll(0.5)`, 566 rows dropped [beh: ed_trunc_at, ed_trunc_beyond]. **The truncreg package** stops for rows below the point ("response not truncated, contains observations < 'point'"). **For rows exactly at the point it fits anyway,** with only "NaNs produced" and coefficients of −1.44 to 1.30 [beh: tr_left_truncreg]. **(c)** Stata ends with "initial values not feasible", r(1400); `survreg` with "Time variable is not numeric"; censReg with "there are no uncensored observations" [beh: ex_allc] |
| TD5 | **Existence checks** | **The rule of Section 1, "Existence":**<br>0. reject when every row is at a limit (no uncensored row);<br>1. **before fitting,** an exact linear-programming check in Olsen's parameterization finds a factor level or covariate combination that predicts censoring, and a perfect fit of the uncensored rows. Such a model is rejected with a message naming the columns, as in the count analyses. A factor level whose rows are all at the same limit is omitted with its rows, with a WARNING naming it (as COUNT_SPEC CD6);<br>2. **after fitting, for truncated regression,** a fit whose $\ln\sigma$ grows without bound is rejected ("the data are more spread out than a truncated normal distribution allows"). T3 calibrates the rule. For an intercept-only model the exact condition is checked instead (del Castillo 1994) | Section 1, "Existence": ten cases. **No tool detects the infinite cases.** Stata reports "converged", rc 0 and no message for a factor level all at the limit (max $\lvert b\rvert$ 8.66, rank($\hat V$) 1 of 6) and for a covariate positive only at the limit (569, rank 1). `survreg` and censReg do the same (5.9 and 5.5; 417 and 358). For a perfect fit `survreg` reports a converged fit with $\ell = 17{,}040$ [beh: ex_flim, ex_xcint, ex_pf; every tool]. **The hand-written Newton also "converged" on the factor case,** because the gradient vanishes numerically as $\beta_j \to -\infty$ [beh: ex_flim, R hand]. So the check must come before the fit |
| TD6 | **Which tests and statistics to show** | **(a) Model test:** LR under model-based SEs without weights, Wald otherwise (CONVENTIONS 3).<br>**(b) AIC and BIC:** shown without weights, hidden with them (CONVENTIONS 4); $k$ counts $\sigma$.<br>**(c) McFadden pseudo $R^2$: not shown,** an exception to Stata's `tobit`. With a density in the likelihood it depends on the outcome's units.<br>**(d) No specification test in 0.9:** neither the conditional-moment normality test nor Cragg's test of Tobit against a two-part model.<br>**(e) The coefficient table uses z,** as CONVENTIONS 3 has it for every maximum-likelihood model (TD9) | **(c)** On `y2/100`, the same fit and the same LR statistic (896.30), Stata's `e(r2_p)` is **−0.196**, against 0.165 on `y2`; $\ell = 2729.88$ is positive [cmp: st_scaled; beh: st_scaled]. `truncreg` reports no pseudo $R^2$ [st: tr_left]. **(d) The normality test** (Pagan and Vella 1989; skewness and kurtosis of the generalized residuals, outer-product form) **over-rejects** under a correct Tobit: 13.4% at n = 500 and 9.2% at n = 2,000, against 5% (500 replications each). It rejects 100% under skewed errors [mc: A]. Skeels and Vella (1999) report reasonable size for Tobit's CM tests in their design (from the abstract; the paper was not read). **Cragg's LR test** (Cragg 1971; Lin and Schmidt 1984) has the right size, 4.6% and 5.4%, but also rejects 100% under skewed errors, where neither model holds. So a rejection does not point to the two-part model [mc: A]. Stata has neither test built in (`estat gof` after `tobit`: r(321)) [beh: st_gof]. **(a), (b):** `lrtest` refuses after robust fits ("LR test likely invalid for models with robust VCE", r(498)) [beh: st_lrtest_rob]. Under weights `estat ic` prints AIC 10,614.96 from the pseudolikelihood without comment [cmp: st_ic_pw] |
| TD7 | **Analysis names** | **"Tobit Regression" (`tobitreg`)** and **"Truncated Regression" (`truncnreg`)**; later **"Interval Regression" (`intreg`)**. The estimator: `limreg_fit()`. Not `tobit` (exported by VGAM and phoring, and by AER, which R-universe's search missed) nor `truncreg` (the truncreg package exports `truncreg()`; so do npsf and oneinfl) | `t0_r_names.R` on 2026-11-08: CRAN's 25,646 packages and R-universe's export search, both case-insensitive. **No CRAN package and no export** for `tobitreg`, `truncnreg`, `truncatedreg`, `intreg` or `intervalreg`. `censreg` matches the package censReg by case only [t0_names.csv]. **R-universe's search is not exhaustive:** it lists `tobit` for VGAM and phoring only, while AER 1.2-17 exports `tobit()` (read in its source). The module avoids any overlap with a CRAN function name (COUNT_SPEC, the rename of `poisreg`). **Alternatives:** `truncatedreg` (longer, plainer) for truncated regression; `intervalreg` for interval regression |
| TD8 | **The order of building** (asked as part of TD7 in the prompt) | **Tobit and truncated regression together in 0.9:** two analyses on one estimator, as Poisson and negative binomial share `countreg_fit()`. **Interval regression later, in its own version (I0 to I7).** The estimator takes per-row bounds and truncation from T3 on, tested on all three forms, so interval regression adds a jamovi layer and its own existence rule, not a new likelihood | The general likelihood, score and information are one function for all three forms, checked on 11 cases [der] (Section 1). Truncated regression shares the panel design with Tobit: two limit boxes, the same SE choices and margins. Interval regression needs a two-variable outcome in the panel. Its data can have no point observations at all, so it needs its own existence rule (Section 1: the $\sigma \to \infty$ boundary when every row is a half-line). **Alternative:** Tobit alone in 0.9 and truncated regression in its own version: a smaller release, but the same estimator work |
| TD9 | **z or t in the coefficient table** | **z**, CONVENTIONS 3, with the README noting that Stata's `tobit` reports t | **Stata's `tobit` reports t statistics with $N - \text{df}_m$ degrees of freedom** (1,996 here, not $n - k$ = 1,994), under model-based, robust, clustered and weighted SEs alike: `tobit.ado` sets `e(df_r) = e(N) - e(df_m)`, and `r(table)`'s df row is 1,996. **`test` after `tobit` therefore reports F(2, 1996), not $\chi^2$** [beh: t_two, t_two_rob, t_two_cl, t_two_pw; st_wald]. `truncreg` and `intreg` report z (`r(table)`'s df row missing) [beh: tr_left, i_var]. The p-values differ little at n = 2,000 and more at small n |
| TD10 | **How $\sigma$ is reported** | Estimated as $\ln\sigma$. Reported in a small "Scale" table of its own, as NB2's dispersion is (COUNT_SPEC D4): $\ln\sigma$ with its SE and CI, and $\sigma$ with a delta-method SE and the CI exponentiated from $\ln\sigma$'s | **Stata parameterizes differently in each command** [beh: e(b) names]:<br>- `tobit` (version 15 on): `/var(e.y)`, $\sigma^2$;<br>- `tobit` under `version 14`: `sigma:_cons`;<br>- `truncreg`: `/sigma`;<br>- `intreg`: `lnsigma:_cons`.<br>All are the same fit: transformed by the delta method, the hand-written OIM variance in $(\beta, \ln\sigma)$ reproduces each, `tobit` within $2.0 \times 10^{-14}$ [cmp: t_two…, i_var]. `survreg` and censReg report $\ln\sigma$ ("Log(scale)", "logSigma") |
| TD11 | **Weights** | Probability weights only, in the analysis's own Weights box (CONVENTIONS 4). Model-based SEs rejected under weights; frequency weights not offered | `tobit [pw]` uses robust SEs by default and labels the objective "log pseudolikelihood" [beh: t_two_pw]. Negative weights stop with "negative weights encountered", r(402) [beh: ed_negw]. Frequency weights reproduce the replicated data's $\ell$ exactly [cmp: ed_fw] |
| TD12 | **A row exactly at a censoring limit** | Censored, as Stata and AER count it | `tobit` treats $y \le$ `ll()` as left-censored and $y \ge$ `ul()` as right-censored (`tobit.sthlp`); `AER::tobit` uses `y <= left` and `y >= right` (its source) |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W18.

### Conventions and exceptions

These analyses follow `CONVENTIONS.md`: inference and convergence 3, data handling 4, messages 5, bridges 6, validation 7 and shared building blocks 8. Exceptions and additions, settled with TD1 to TD12 (2026-11-08):
1. **No pseudo $R^2$** (TD6 c). CONVENTIONS 4 shows descriptive ratios such as pseudo $R^2$. Reason: with a density in the likelihood the ratio depends on the outcome's units (−0.196 against 0.165 for the same fit).
2. **Departures from Stata,** each recorded in the README's known behaviors and in the message the user sees (CONVENTIONS 2.3):
   - existence is checked (TD5), where `tobit` reports converged fits on unidentified data;
   - rows beyond a truncation limit are rejected, not dropped (TD4 b);
   - z rather than t (TD9);
   - no MEMs with limits that vary by row, where Stata's `atmeans` takes row 1's limits (TD3);
   - Tobit rejects values beyond a limit, where `tobit` counts them as censored (T1-D4);
   - truncated regression's model test is LR under model-based SEs, where `truncreg` reports Wald (T1-D10).
3. **Replaced at the owner's T3 approval (2026-11-08):** T1-D3's single table with Effect, SE and p only is gone. Each ticked statistic has its own table with the module's usual columns (Effect, SE, z, p, CI), and a compact comparison table of effects only (Section 0, "Settled at the T3 approval").

### T1 design choices (proposed with this specification, 2026-11-08)

Choices made in writing Section 3, for the owner to approve with it. Each gives a recommendation and its reason.

| # | Choice | Recommendation | Reason |
|---|---|---|---|
| T1-D1 | **How a limit is entered** | A checkbox and a number box per limit (`lowerOn` with `lower`, `upperOn` with `upper`), the number box enabled by the checkbox | The installed compiler's `Number` option needs a numeric default, so a blank cannot mean "no limit" (Section 3, "Options"). The pattern is `ci` with `ciWidth`. **Alternative:** a `String` option parsed in R, blank for none, which jamovi would not check as a number |
| T1-D2 | **The defaults** | The lower limit on, at 0; the upper limit off, its box showing 1 | Censoring at 0 is the textbook Tobit (spending, hours, contributions); the upper limit's number is ignored while it is off. Truncated regression gets the same defaults, so the two panels match |
| T1-D3 | **The Marginal Effects table's columns** | Effect, SE and p under each statistic's `superTitle`, 13 columns in Tobit and 10 in truncated regression | With z and both interval bounds, Tobit's table would have 21 columns. The SE and p carry the inference; the interval can be computed from them, and the syntax-mode result holds it. **Alternative:** add the interval when "Confidence interval" is on |
| T1-D4 | **Tobit values beyond a limit** | **Rejected** (`dep_beyond_limit`) | In censored data a value beyond a limit cannot occur: it would have been recorded at the limit. A value below the lower limit usually means the limit was mistyped. `tobit` counts such values as censored without comment (`tobit.sthlp`: "Observations with depvar ≤ ll() are left-censored"), which hides the mistake. **Alternative:** follow Stata |
| T1-D5 | **A warning for heavy truncation** | WARNING `heavy_truncation` when the average fitted probability of being in the sample is below 10% | In T0's Monte Carlo at 5% kept, 2.4% of samples of n = 500 had no maximum, $\hat\sigma$'s median was 0.53 (true 1) and x1's estimate had an SD of 0.92 around a median of 0.24 (true 0.5); at 20% kept every sample had a maximum and the median of x1 was 0.41 to 0.49 [mc: B]. 10% lies between the two. T3 records the warning's rate on script 61's designs |
| T1-D6 | **The R equivalent** | Tobit through `survival::survreg()` (`AER::tobit`'s own call) with the multipliers added; truncated regression in a short base-R Newton loop | `survreg` ships with R, matches the OIM within $3.1 \times 10^{-9}$, and lacks only Stata's $n/(n-1)$ and $G/(G-1)$ (T0). No standard package matches truncated regression. **Alternative:** base R for both, as fractional regression's block is |
| T1-D7 | **The simulated data** | Two files, `sim_tobit` and `sim_truncated`; the outcomes **not rounded**; `sim_tobit` carrying the survey bands for interval regression | Two stories, two files (Section 4). Rounding would group the uncensored values, which Tobit ignores. The bands now spare a change to a bundled file later |
| T1-D8 | **The summary tables** | Censoring Summary (Tobit) and Outcome Summary (truncated), on by default | The shares at each limit are the first thing to read in censored data, and Stata prints them with every `tobit` fit [beh: t_two] |
| T1-D9 | **No limit set** | Rejected (`limits_none`) | Without a limit either analysis is linear regression; the message points there |
| T1-D10 | **Truncated regression's model test** | LR against the intercept-only truncated model under model-based SEs without weights (CONVENTIONS 3), Wald otherwise; blank, with a footnote, when that model has no maximum | `truncreg` reports Wald even with OIM (`e(chi2type)` "Wald") [beh: tr_left]. CONVENTIONS 3 has LR under model-based SEs for every ML model. The intercept-only truncated model can lack a maximum while the full model has one (Section 1, "Existence") |


### Settled at the T3 approval (the owner, 2026-11-08)

1. **Click-through item 11's data** is generated by the suite at run time, from a fixed seed, as `uitest/expected.R` computes its values, not read from a stored file. The sample is the heavy-truncation sample of test 4 (`test-limreg-edge.R`):
   - **construction:** R `set.seed(50961027)`; x = 40,000 draws of N(0, 1); y* = 1 + 0.5x + N(0, 1); the rows with y* > 3, truncated below at 3;
   - **the expected result:** 1,515 rows kept (3.8%); the fitted model puts **5.434348%** of the population within the limit, so the `heavy_truncation` WARNING shows 5.4% (to the precision the message prints).
2. **Existence for truncated regression with predictors:** the exact concavity-based condition is the primary check, before the fit; the after-fit $\sigma$ rule is kept only as a backstop for numerical failure. The case where the maximum exists but its information cannot be factored gets its own code, `information_singular`, with the message "The maximum exists, but its standard errors cannot be computed: the information matrix is singular at the estimate." The derivation is in Section 1, "Existence of the truncated-regression MLE"; its verification on 12,000 new samples and five likelihood profiles is in Section 6, "T3 result", under "After the owner's T3 approval".
3. **The marginal effects layout (replaces T1-D3):**
   - a "Marginal Effects" section with **one checkbox per statistic**, all off by default (four for Tobit: latent mean, $E(y)$, $E(y \mid a < y < b)$, $\Pr(a < y < b)$; three for truncated regression), plus the AME/MEM choice;
   - **each ticked statistic gets its own table,** titled with the statistic, with the module's usual columns: Effect, SE, z, p and the confidence interval;
   - **with two or more ticked, a compact "Comparison of Marginal Effects" table:** one row per predictor, one column per ticked statistic, effects only, with a footnote on why they differ;
   - **only the ticked statistics are computed** (`limreg_fit(marginStats = )`);
   - T4's screenshot check covers the stacked tables and the comparison table.

### I0: interval regression, the decisions proposed (2026-11-09; the owner settles)

Each row gives I0's recommendation, its alternative and its evidence (keys as Section 6, "I0 result", defines them). ID5 changes a settled rule (TD5's step 0) for interval data only; ID6 changes shared estimator code that Tobit runs but cannot reach in the changed case.

| # | Decision | Recommendation | Evidence (I0) |
|---|---|---|---|
| ID1 | **The analysis and the estimator** | **"Interval Regression" (`intreg`, TD7), version 0.10.0,** in the Econometrics menu after Truncated Regression. `limreg_fit()` gains `model = "interval"`, with the outcome given as two variables, `lowerBound` and `upperBound` (the options' names too); `limreg_rows()` turns them into Section 1's rows, a missing bound infinite and lower = upper a point. **Alternative:** a separate estimator function, against TD8's design of one estimator | The package's engine, given the rows directly (`limreg_start()`, `limreg_newton()`, `limreg_fit()`'s variances), reproduces every `intreg` fit of I0 under the decision rule: 450 of 450 values within $1.9 \times 10^{-14}$ (b, V on the correlation scale, $\ell$, $\ell_0$, LR and Wald) over the bands and the mixed data, each with five SE and weight cases [icmp]. No new likelihood is needed (TD8) |
| ID2 | **The panel** | Two single-variable boxes, **"Lower bound" and "Upper bound"** (numeric), then Covariates and Factors; Standard Errors (Model-based, the default; Robust; Clustered, with the cluster box); the Weights box; the confidence level; Scale (on); the Bound Summary (on); the Marginal Effects section (ID8). **No truncation option**: no course case needs it, and Stata's `intreg` has none; the estimator keeps the truncation interval, should one be needed later. Stata's `het()` stays out of scope. **Alternative:** one box taking two variables in order, which leaves the order to the user's care | Stata's `intreg lo hi` takes the bounds as two variables, a missing one open [ist: i_band, i_mix]. Model-based SEs as Tobit's default (TD1): where the model holds row by row, model-based and robust coverage agree [imc: B, C] |
| ID3 | **Missing bounds** | **A missing bound means no bound on that side.** A row with both bounds missing carries no information: it is dropped as a row with a missing value, listwise, and counted in the usual note on dropped rows. **Alternative:** reject such data | Stata drops them without a message: N 195 of 200 with 5 such rows [ibeh: ed_missing] |
| ID4 | **Bounds in the wrong order; equal bounds** | **Lower above upper: rejected (`bounds_order`),** naming the number of rows and the first, and asking to check that the variables are in the right boxes. **Lower = upper: an exact value** (a point). **Alternative:** drop the offending rows with a WARNING | Stata stops with "observations with lo > hi not allowed", r(498) [ibeh: ed_order], and counts lo = hi as uncensored (33 and 308 such rows) [ist: ed_missing, i_mix; N_unc] |
| **ID5** | **The existence rule** (changes TD5's step 0 for interval data; Tobit unchanged) | **Section 1, "Existence of the interval-regression MLE":**<br>0. **no `no_uncensored` step** for interval data;<br>1. a factor level whose rows are all open on the same side is omitted with its rows, with a WARNING, until none is left (Tobit's `level_at_limit`, "at the limit" read as "open on that side");<br>2. the existence program (with ID6): `separation_split`, `separation_combination`, `perfect_fit` (with exact values), and **`interval_fit`** for $\sigma \to 0$ without an exact value: one plane lies within every row's bounds;<br>3. **with half-lines only**, the boundary test at $\sigma \to \infty$: **`scale_not_identified`** when $D \le 0$.<br>**Alternative for 1:** reject, with the program's message | **On 12,000 samples the rule agrees with an independent verdict on the likelihood in 11,996;** the other 4 are the independent optimizer's stops, each resolved by the profile likelihood and the package's own Newton in the rule's favor [iex; iex: disagree]. **TD5's step 0 is wrong for interval data:** it rejects every sample with half-lines only, and 4,043 of the 6,001 such samples have a maximum (current status data) [iex: pkg_step0_wrong]. **A level open on one side always has an infinite coefficient:** 842 samples, all without a maximum [iex: level_open]. **No tool detects these cases** (ID5's evidence, Section 6, "I0 result", finding 6) |
| ID6 | **The program's objective** | **Count the exact values' $+1$ in the $d_h$ term only when there is an exact value,** a one-line change in `limreg_existence()` (`R/limreg_checks.R`). **Alternative:** leave the program as it is and run the boundary test first for half-line data | Without exact values the $+1$ is an increase no term makes. On half-line data whose bounds all lie on one plane (one cut for every row), the program then reports `perfect_fit` where the truth is $\sigma \to \infty$ (D = 0) [ibeh: ex_const]. **Tobit cannot reach the case:** its step 0 requires an uncensored row, a point, before the program runs. So Tobit's results, references and tests are unchanged; I3 confirms with the Tobit tests. In the verification the uncorrected program never rejected a sample that has a maximum [iex: pkg_program_wrong 0]: the case needs every bound on one plane |
| ID7 | **The fit for half-line data** (I3) | **Newton in Olsen's $(\delta, h)$, where the log likelihood is concave,** from the boundary test's probit or the midpoint start, then in $(\beta, \ln\sigma)$ for the information, as truncated regression does in its natural parameters; 2,000 steps; **a `maximum_near_boundary` message** for half-line data whose maximum lies close to $\sigma \to \infty$ (as truncated regression's, T5). I3 reruns this phase's 12,000 samples with the package's fit and requires it to converge wherever the rule says a maximum exists. **Alternative:** Newton in $(\beta, \ln\sigma)$ with more steps and several starts | **The package's Newton (300 steps, midpoint start) fails on 176 of the 8,515 samples with a maximum, every one with half-lines only** (designs 4, 5, 7, 10, 12), and on `ex_cs2`, where it stops "singular" at $\ell = 300\log 0.5$ [iex: pkg_failed_with_max; ibeh: ex_cs2]. With 2,000 steps it converges on 3 of the 4 disagreeing samples; the fourth (design 7, replication 349) has its maximum $1.2 \times 10^{-8}$ above the boundary's supremum, its profile likelihood flat within $3 \times 10^{-6}$ from $\ln\sigma = 1$ to 8 [iex: disagree] |
| ID8 | **Marginal effects** | **The latent mean always** (its effects are the coefficients); **$E(y)$, $E(y \mid a < y < b)$ and $\Pr(a < y < b)$ only at fixed limits the user enters** in the Marginal Effects section: "Lower limit" and "Upper limit", each a checkbox with a number box as in Tobit's panel (T1-D1), both off by default, the three statistics' checkboxes enabled when either is on. **No limits taken from the bound variables.** AME (the default) or MEM; one table per ticked statistic and the comparison table, as Tobit's (the T3 approval, point 3). **Alternatives:** the latent mean only; or limits defaulting to the open bounds when those are constant (0 and 15 in `sim_tobit`), which does not generalize | `intreg` has no model limits; Stata's `predict` and `margins` take whatever limits the user writes, numbers or variables, a missing value infinite; `margins` without `predict()` gives the linear prediction [img; ist: marginsok]. **With the band variables as limits, `margins, atmeans` uses row 1's limits silently,** as `tobit` does (Section 10): its MEMs equal Stata's own MEMs at (3, 6) exactly, and the MEMs averaged over each row's own limits differ from them by 14%, 593% and 1,266% of Stata's value (the last with the sign reversed) [img: mem, *_var]. At fixed limits (0, 15) the package's analytic margins reproduce `margins` within $7.1 \times 10^{-8}$ except `pr()`'s effects ($1.7 \times 10^{-6}$; `margins`' numerical derivatives, as T0 found) [img] |
| ID9 | **Results** | Coefficients; Scale (on); Model Fit: N, the log likelihood (pseudolikelihood with weights), AIC and BIC (hidden with weights), and the model test, LR under model-based SEs without weights and Wald otherwise (CONVENTIONS 3; TD6); **the Bound Summary** (on): the rows by kind, **exact values, intervals, no lower bound, no upper bound**, with counts and percentages (weighted percentages with weights). No pseudo $R^2$ (TD6 c); z statistics | Stata prints the same four counts ("Uncensored", "Left-censored", "Right-censored", "Interval") and reports LR under OIM (335.23 on the bands) and Wald under robust SEs and weights, with the objective labelled a pseudolikelihood under robust SEs even without weights [ist: i_band, i_band_rob, i_band_pw]. The package reproduces both tests within $5.4 \times 10^{-15}$ [icmp: chi2] |
| ID10 | **The R equivalent** (CONVENTIONS 6.4) | **`survival::survreg(Surv(lo, hi, type = "interval2"), dist = "gaussian")` for the fit and the model-based variance, and the robust and clustered variances by hand** from the analytic score, a few lines; the README says why. **Alternative:** a base-R Newton loop for everything, as truncated regression's block | survreg reproduces b and $\ln\sigma$ (within $1.5 \times 10^{-15}$ on the bands, $5.7 \times 10^{-11}$ on the mixed data) and the model-based variance ($2.4 \times 10^{-15}$, $4.6 \times 10^{-12}$). **Its robust and clustered variances are wrong for interval-censored rows** (survival 3.8-6): their dfbeta residuals differ from the influence $S H^{-1}$ by up to 0.0083 against values of 0.025, and their column sums at the maximum are −1.34 to 1.04 instead of 0, while the half-line rows agree within $3.5 \times 10^{-17}$. With Stata's multipliers, its robust variance is off by up to 11.8% on the bands and its clustered variance by up to 639% [icmp: survreg_dfbeta, survreg_dfbeta_colsum, survreg_Vdiag_mult] |
| ID11 | **The data** | **The bundled `sim_tobit`'s `contrib_lo` and `contrib_hi`** (generated in T2 for this; the file unchanged) as the Data Library example. **For validation, a validation-only data set** with exact values, intervals and both half-lines (like I0's mixed data), and the interval edge cases. **Alternative:** a new bundled data set with exact values too | The bands have no exact value (583 rows with no lower bound, 1,246 intervals, 171 with no upper bound), so the reference grid needs a second data set to cover points [ist: data band] |
| ID12 | **The pipeline** | **New scripts 62 to 67, one for each role of 56 to 61:** 62 the validation data, 63 and 63b the edge cases (Stata, R), 64 and 65 the reference grid (Stata, R), 66 the comparisons, 67 the Monte Carlo; 57a's evaluator `limml` reused unchanged (it already takes interval rows from two variables). 56 to 61 and their outputs stay as T6 reproduced them. **Alternative:** extend 56 to 61 in place, each rerun with its existing outputs byte-identical | The list of what each needs is in Section 6, "I0 result", "Additions for I1" |
| ID13 | **A teaching note in the README** | **Include it:** interval regression on the bands against OLS on the band midpoints | Section 6, "I0 result", finding 9: the midpoint slopes are about 40% smaller, a difference a student sees at once |
| ID14 | **Versions** | `intreg` 0.10.0. The estimator changes (ID5 to ID7) change no Tobit or truncated-regression option or result, so `tobitreg` and `truncatedreg` stay at 0.9.0 (CLAUDE.md, "YAML") | ID6's evidence |
| ID15 | **Candidate reports** (recorded for the owner; nobody contacted) | Section 10: Stata's `atmeans` after `intreg` with variable limits (extending the `tobit` entry), and survival's dfbeta residuals for interval-censored rows | ID8's and ID10's evidence |

### Settled at the I0 approval (the owner, 2026-11-09)

**ID1 to ID15 as recommended,** with four additions:
1. **Weights in the boundary test:** with probability weights, the test at $\sigma \to \infty$ (the probit at the boundary and the derivative $D$) uses the weights. Section 1 states it. I3's verification adds weighted designs: weights unrelated to the outcome, and weights that change $D$'s sign, if such a case can be built (reported if it cannot).
2. **ID13, the teaching table:**
   - It adds a row, OLS on the exact values (`contrib_pct`), so that students see that interior banding costs little and that the difference comes from the open bands (the plug-in values at 0 and 15). The note says this in two sentences.
   - One more sentence: data made only of half-lines is the current status design (in economics, single-bounded contingent valuation), which the module fits, and why.
3. **ID7:** I1 defines when `maximum_near_boundary` fires for half-line data (the quantity, its scale and the threshold), as T5 did for truncated regression. I3 reports how many of I0's 12,000 samples trigger it.
4. **ID15:** before the survival entry is final, record the survival version tested and check the current CRAN release's NEWS for any change to dfbeta residuals for interval-censored rows. **Done in I1** (Section 10): survival 3.8-6 tested, and CRAN's 3.8-12 NEWS has no such change.

### I1 design choices (proposed 2026-11-09; the owner settles)

| # | Choice | Recommendation | Reason |
|---|---|---|---|
| I1-D1 | **The estimator's interface** | `limreg_fit(model = "interval")` takes the bounds as `lowerBound` and `upperBound` (column names); `dep` is not used. `lower` and `upper` keep their meaning of fixed limits, and for interval data are used only by the marginal effects. **Alternative:** new arguments `meLower`, `meUpper` | One estimator, as TD8 and ID1 have it. The margins' code (`limreg_margins()`) already takes the limits as `lim`, unchanged |
| I1-D2 | **The marginal effects' limit options** (changed at the I1 approval: `meLowerOn`, `meLower`, `meUpperOn`, `meUpper`) | Tobit's names, `lowerOn`, `lower`, `upperOn`, `upper`, labelled "Lower limit" and "Upper limit", placed in the Marginal Effects section, **both off by default** (numbers 0 and 1, as Tobit's). **Alternative:** `meLowerOn` and the rest | The same names let `R/limreg_layer.R`'s limit and condition helpers serve all three analyses. Off by default because interval data have no limit of their own (ID8) |
| I1-D3 | **Limits in the wrong order** | **A WARNING, the other tables shown, the three limit-dependent marginal-effects tables hidden** (`me_limits_order`). **Alternative:** reject, as Tobit does | Here the limits define no part of the model, only three optional tables. A rejection would blank the coefficients for a margins typo |
| I1-D4 | **A limit-dependent statistic ticked with neither limit on** | **An INFO Notice, those tables hidden** (`me_limits_none`). The checkboxes are disabled while no limit is on (`enable: (meLowerOn \|\| meUpperOn)`, as settled at the I1 approval), but a box ticked earlier stays ticked when its limit is turned off | Verified: jamovi 2.7.41's own `jmv` module uses `enable: "(box \|\| violin \|\| dot)"` (its UI code, read 2026-11-09). CLAUDE.md lists `enable:` as working on CheckBox controls |
| I1-D5 | **How tables and messages name the outcome** | **"y\*"**, defined in the Coefficients table's model footnote: "y* = xb + e … Each row's y* is known only to lie between {lo} and {hi}". The marginal-effects titles use E(y\*), E(y), E(y \| …) and Pr(…). **Alternative:** a name made from the two variables ("{lo}–{hi}") | The model has one latent outcome but two variables. "y*" is what the README and the course call it, and it reads cleanly in every title |
| I1-D6 | **The Bound Summary's rows** | **All four always:** exact values, intervals, no lower bound, no upper bound, zeros shown. **Alternative:** only the rows with counts | The four kinds are the vocabulary of interval data. A zero is informative: the bands have no exact value, and current status data have no interval |
| I1-D7 | **Every row exact** | **INFO `all_exact`**, as Tobit's `no_censored`: "Every row has an exact value (the lower bound equals the upper), so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of σ, so they are smaller than OLS's by the factor √((n - k)/n)." **Alternative:** no Notice | The same teaching point as TD4 a, and the same equality (T0's evidence) |
| I1-D8 | **`maximum_near_boundary` for half-line data** (the owner's addition 3) | **Fires when** the data are half-lines only, the boundary test says a maximum exists ($D > 0$), and the fit stops short with $\hat\sigma > 10\,s_c$. $s_c$ is the weighted standard deviation of the rows' finite bounds $c_i$ (each half-line row has exactly one). **Checked after `information_singular`**, as for truncated regression. **Alternative:** the boundary test's own margin, $D$ relative to its terms below $10^{-4}$ | The bounds are the only values half-line data show, so $s_c$ is the scale $\sigma$ is measured against, as the outcome's SD is in truncated regression (T5). On I0's near-boundary sample (design 7, replication 349) the package stopped at $\ln\hat\sigma = 6.2$; $s_c$ there is about 0.5, a ratio near 1,000 (computed from the design's bounds, 0 or 1 at random). The threshold 10 is T5's; I3 reports the count over the 12,000 samples. **The message** is in Section 3 |
| I1-D9 | **Rows with both bounds missing** | Counted in the shared `rows_dropped` Notice, whose count then includes them; **no code of their own** (ID3) | Such a row is a row with a missing outcome, as in every other analysis |
| I1-D10 | **The validation data** | Script 62 writes **two validation-only files**, drawn in R so that Stata and R read the same values (as I0 did): `validation/data/sim_interval.{csv,dta}`, with a mixed outcome (`mix_lo`, `mix_hi`) and a current-status outcome (`cs_lo`, `cs_hi`); and `validation/data/sim_interval_edge.{csv,dta}`, the edge cases with a `case` column. No bundled file changes. **Alternative:** the edge data drawn in Stata, as script 57 drew Tobit's | One generator for every value avoids the Stata-to-R copy checks script 57 needed. It is I0's approach, already shown to work |
| I1-D11 | **The marginal-effects limits in the reference grid** | Bands: (0, 15), (0, ·) and (·, 15). Mixed and current-status data: (0, 15). **Alternative:** limits from each data set's quantiles | 0 and 15 are the plan's limits on the bands, the natural teaching limits. One-sided limits test the infinite-limit branches |
| I1-D12 | **The Data Library entry** | Its description starts "Simulated data for Tobit and interval regression" (now "for Tobit regression"); the rest is unchanged, since it already describes `contrib_lo` and `contrib_hi`. **Alternative:** unchanged | So a student looking for interval-regression data finds it |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W18.

### Settled at the I1 approval (the owner, 2026-11-09)

I1-D1 and I1-D3 to I1-D12 as recommended. **I1-D2 changed:** the marginal effects' limits in `intreg` get their own option names, **`meLowerOn`, `meLower`, `meUpperOn` and `meUpper`**, with the labels unchanged ("Lower limit" and "Upper limit" in the Marginal Effects section). So syntax mode and the R equivalent never show `lower =` or `upper =` beside `lowerBound` and `upperBound`. Tobit and truncated regression keep their names. `limreg_fit()`'s arguments stay `lower` and `upper` (I1-D1); only the analysis's options, and what users see, change.

### I1-D13: bracket codes with cut points (settled by the owner, 2026-11-09)

**A second way to enter the outcome.** The option "Outcome entered as" (`boundsMode`) takes "Bounds in two variables" (`bounds`, the default) or "Bracket codes with cut points" (`brackets`).
- **Bracket mode:**
  - one variable box, **"Bracket code"** (`bracketCode`), whose levels are the brackets in order;
  - a text box, **"Cut points"** (`cutPoints`): the bracket boundaries in increasing order, comma-separated;
  - two checkboxes, **"Lowest bracket has no lower bound"** (`bracketLowOpen`, off by default) and **"Highest bracket has no upper bound"** (`bracketHighOpen`, on by default).
- **The brackets:** $m$ cut points $c_1 < \dots < c_m$ make $m - 1$ brackets $[c_j, c_{j+1}]$, plus $(-\infty, c_1]$ first when the lowest is open and $[c_m, \infty)$ last when the highest is open. Level $j$ of the code maps to the $j$-th bracket.
- **The levels' order:**
  - **integer codes** are ordered by value (a jamovi integer variable's values, with their labels);
  - **text variables** follow the level order set in the data's setup, with a WARNING, **`bracket_text_order`**: text levels are sorted alphabetically on import, so the order should be checked in the Brackets table.
- **The Brackets table,** always shown in bracket mode: code, its label if any, lower bound, upper bound, N and % (weighted with weights).
- **Rejections:**
  - `cuts_not_numeric`: a cut point is not a number;
  - `cuts_not_increasing`: the cut points are not strictly increasing;
  - `cuts_too_few`: fewer than two cut points;
  - **`brackets_mismatch`:** the number of levels is not the number of brackets. The message lists the levels found, and says that codes such as "don't know" or "refused" should be set as missing values in the data.
- **What the mode does:** it only builds each row's lower and upper bounds. Everything from `limreg_rows()` on is unchanged. Rows with a missing code are dropped and counted in the usual note (`rows_dropped`).
- **Validation, with no new reference files** (tests in I3):
  - a code built from `sim_tobit`'s `contrib_lo` and `contrib_hi`, with cut points 0, 3, 6, 10 and 15 and both ends open (the six bands); the bracket-mode fit must equal the two-variable fit, and the committed band references, exactly, under every SE and weight case;
  - each rejection; the text-order WARNING; both ends closed; the top open only.
  - The bundled `sim_tobit` stays unchanged.
- **Click-through items (I5):**
  - bracket mode on the bands;
  - a mismatch caused by an unset code such as 99;
  - a text code imported in alphabetical order: its WARNING, then the corrected fit after the levels are reordered.
- **Where each part is built:**
  - **I3:** the bounds builder (`limreg_bracket_bounds()`, in `R/limreg_checks.R`) and its tests, through `limreg_fit(bracketCode = , cutPoints = , bracketLowOpen = , bracketHighOpen = )`;
  - **I4:** the layer: the options, the panel, the Brackets table, the Notices' wording, syntax mode, the R equivalent, and the README and NEWS.

### Settled at the I4 approval (the owner, 2026-11-09)

- **The Comparison of Marginal Effects footnote,** in all three analyses: its middle sentence says "the other effects respond less" (it said "the other three" in `intreg`, and named every statistic in `tobitreg` and `truncatedreg`, which read wrongly when only some are ticked). Under the analysis-version rule (CLAUDE.md, "YAML"), `tobitreg` and `truncatedreg` move to version 0.10.0; this replaces ID14's "stay at 0.9.0".
- **The error box over the dimmed Model Fit heading** (I4's screenshot 4) is jamovi's display of a rejection, and stays: in 2.7.41 the box overlaps the heading in every analysis (seen in the suite's screenshots of Tobit's `limits_order` and Binary Regression's weights rejection, 2026-11-09), while 28.14 draws it clear of the heading.

---

## 1. The models

$x_i$ holds the $k$ columns of the design: the intercept first, then the covariates and the factors' treatment indicators. $\mu_i = x_i'\beta$, $\sigma = e^s$, and $w_i > 0$ are probability weights (1 without weights). $\phi$ and $\Phi$ are the standard normal density and distribution function.

### The general form

Row $i$ has two intervals:
- **an observation interval** $[l_i, u_i]$:
  - $l_i = u_i$: the value is seen (a point);
  - $l_i = -\infty$: left-censored at $u_i$;
  - $u_i = \infty$: right-censored at $l_i$;
  - otherwise interval-censored;
- **a truncation interval** $(a_i, b_i)$: the row is in the sample only because $a_i < y^* < b_i$; $(-\infty, \infty)$ when there is no truncation.

Its log likelihood is
$$\ell_i = w_i\{\log f_i - \log P(a_i, b_i)\},\qquad P(a, b) = \Phi\!\left(\tfrac{b - \mu_i}{\sigma}\right) - \Phi\!\left(\tfrac{a - \mu_i}{\sigma}\right),$$
with
- $\log f_i = \log\phi(z_i) - s$, $z_i = (y_i - \mu_i)/\sigma$, for a point ($a_i < y_i < b_i$);
- $\log f_i = \log P(l_i', u_i')$ for an interval, **with $[l_i', u_i'] = [l_i, u_i] \cap (a_i, b_i)$**. Only $y^*$ inside the truncation interval can be in the sample. Without the intersection, a row left-censored at 0 with truncation $(-0.5, 2.5)$ would have a "probability" above 1, and the likelihood would be unbounded (found in T0: the combined case's derivatives then failed to match, and the fit diverged).

**The special cases:**

| Model | Observation interval | Truncation interval |
|---|---|---|
| Tobit, limits $L < U$ | $y \le L$: $(-\infty, L]$; $y \ge U$: $[U, \infty)$; otherwise the point $y$ | none |
| Tobit with limits in variables (Stata 15 on) | the same with $L_i$, $U_i$ | none |
| Truncated regression | the point $y$ | $(L, U)$, or $(L_i, U_i)$ |
| Interval regression (`intreg lo hi`) | $[lo_i, hi_i]$, a missing bound infinite | none |
| Censored and truncated together | intersected as above | $(a_i, b_i)$ |

**$\log P$ is computed stably** as a difference of two upper-tail probabilities when $z_l > 0$, and of two lower-tail ones otherwise, both from `pnorm(log.p = TRUE)`.

**One fit, four Stata commands.** The hand-written likelihood reproduces:
- `tobit` (left, right, two limits, limits in variables, with every SE type and weights): $b$, $\hat V$ and $\ell$ within $2.0 \times 10^{-14}$;
- `intreg` on the same intervals: within $9.6 \times 10^{-14}$, with the same $\ell$ as `tobit` with variable limits ($-2317.37380138867$);
- `truncreg`: $\ell$ within $1.7 \times 10^{-15}$, but $b$ only within $1.7 \times 10^{-6}$, and $3.1 \times 10^{-5}$ with two limits, because `truncreg` stops short (Section 4, "Notes on references") [cmp: every case of parts a and b].

### Score and observed information

For an interval term $g = \log P(l, u)$, write $z_l = (l - \mu)/\sigma$, $z_u = (u - \mu)/\sigma$ and $r_\cdot = \phi(z_\cdot)/P$. A term with an infinite bound contributes $r = 0$, and its $z r$ products are set to 0. In $(\mu, s)$:
- $g_\mu = -(r_u - r_l)/\sigma$, and $g_s = -(z_ur_u - z_lr_l)$;
- $g_{\mu\mu} = -(z_ur_u - z_lr_l)/\sigma^2 - g_\mu^2$;
- $g_{\mu s} = (r_u - r_l)/\sigma - (z_u^2r_u - z_l^2r_l)/\sigma - g_\mu g_s$;
- $g_{ss} = (1 - z_u^2)z_ur_u - (1 - z_l^2)z_lr_l - g_s^2$.

For a point:
- $g_\mu = z/\sigma$, and $g_s = z^2 - 1$;
- $g_{\mu\mu} = -1/\sigma^2$, $g_{\mu s} = -2z/\sigma$, and $g_{ss} = -2z^2$.

A row's derivatives are its observation term's minus its truncation term's, times $w_i$. The score in $\beta$ is $x_i\,\partial\ell_i/\partial\mu$, and the information is assembled as $\sum_i x_ix_i'\,\ell_{\mu\mu,i}$, $\sum_i x_i\,\ell_{\mu s,i}$ and $\sum_i\ell_{ss,i}$.

**Checked against numerical derivatives** (numDeriv's `grad`, `jacobian` of the analytic score, and `hessian`) on 11 cases, at the estimate and at a point away from it:
- the cases: Tobit left, right, two limits and variable limits; interval; truncated left, two limits and variable; censored and truncated together; weighted Tobit; weighted truncated;
- **the score within $6.8 \times 10^{-7}$ and the information within $6.0 \times 10^{-7}$**, relative to $\max(1, \lvert\cdot\rvert)$, numDeriv's own accuracy;
- Newton with them converges in 6 to 11 steps, to $g'H^{-1}g < 10^{-24}$ [der].

### Concavity and uniqueness

- **Tobit:** Olsen (1978) shows that in the parameterization $\delta = \beta/\sigma$, $h = 1/\sigma$ the Tobit log likelihood is globally concave, so a maximum is unique when it exists.
- **Censored and interval data in general:** each term is $\log\Pr(hl - x'\delta < \varepsilon < hu - x'\delta)$ for an interval and $\log h + \log\phi(hy - x'\delta)$ for a point. The first is the log of the integral of a log-concave function over a set convex in $(\varepsilon, \delta, h)$, so it is concave by Prékopa's theorem; the second is concave. So **every censored or interval model here has a concave log likelihood** in $(\delta, h)$. Pratt (1981) proves concavity for regression on grouped or censored responses under a log-concave error density (from the abstract).
- **Truncation is not concave in $(\beta, \ln\sigma)$:** $-\log P(a, b)$ is convex. **It is concave in the natural parameters** $\gamma = \beta/\sigma^2$, $t_2 = -1/(2\sigma^2)$ (found in T3; below, "Existence of the truncated-regression MLE"), so a maximum is unique when it exists. Orme (1989) argued that a solution of the truncated-regression likelihood equations is unique when it exists. Orme and Ruud (2002) revisit that argument and show that local concavity at stationary points does not by itself give uniqueness in several dimensions (from its abstract and a citing paper; neither paper was read).
- **The module's practice:** a Newton fit from OLS starting values, with the after-fit existence rule (below) for truncation. T3 tests several starting points on the truncated cases.

### Variances

| Type | Formula | Stata | Reproduced (T0) |
|---|---|---|---|
| Model-based (OIM) | $H^{-1}$, $H$ the observed information of $(\beta, \ln\sigma)$ | default | `tobit` $1.4 \times 10^{-15}$; `truncreg` within $1.7 \times 10^{-6}$ (it stops short) [cmp: t_two, tr_left] |
| Robust | $\frac{n}{n-1}H^{-1}\left(\sum_i s_is_i'\right)H^{-1}$ | `vce(robust)` | `tobit` $2.0 \times 10^{-15}$ [cmp: t_two_rob] |
| Clustered | $\frac{G}{G-1}H^{-1}\left(\sum_g S_gS_g'\right)H^{-1}$ | `vce(cluster g)` | `tobit` $1.2 \times 10^{-14}$; weighted $2.0 \times 10^{-14}$ [cmp: t_two_cl, t_two_pw_cl] |

- **`survreg`, AER's engine:**
  - its variance equals the OIM in $(\beta, \ln\sigma)$ within $3.1 \times 10^{-9}$ (its default tolerance; $\ln\hat\sigma$ within $7.3 \times 10^{-8}$);
  - **with `robust = TRUE` it omits Stata's $n/(n-1)$, and with `cluster =` it omits $G/(G-1)$:** each equals the module's formula without the multiplier within $3.7 \times 10^{-9}$ and $6.0 \times 10^{-9}$ [cmp: t_two_survreg].
- **censReg:** its `vcov()` equals the OIM within $8.8 \times 10^{-9}$ [cmp: t_two_censReg]. It has no robust or clustered variance and no weights (its arguments are `formula left right data subset start nGHQ logLikOnly ...`).
- **The truncreg package** has a `weights` argument [beh: tr_left_truncreg]. At its default tolerance its estimates are $9.9 \times 10^{-4}$ off and its variance $4.7 \times 10^{-4}$ [cmp: tr_left_truncreg].
- **The old Tobit** (`version 14: tobit`, `sigma:_cons`) agrees in $b$ ($1.6 \times 10^{-11}$) but its variance differs by $1.2 \times 10^{-5}$ [cmp: t_two_v14]. It is not a reference.

### Predictions and marginal effects

With $\alpha_a = (a - \mu)/\sigma$, $\alpha_b = (b - \mu)/\sigma$, $P = \Phi(\alpha_b) - \Phi(\alpha_a)$ and $\lambda = \{\phi(\alpha_a) - \phi(\alpha_b)\}/P$:

| Statistic | Stata | Formula | $\partial/\partial\mu$ |
|---|---|---|---|
| Latent mean | `xb` | $\mu$ | 1 |
| Probability within the limits | `pr(a,b)` | $P$ | $\{\phi(\alpha_a) - \phi(\alpha_b)\}/\sigma$ |
| Mean within the limits | `e(a,b)` | $\mu + \sigma\lambda$ | $1 + \{\alpha_a\phi(\alpha_a) - \alpha_b\phi(\alpha_b)\}/P - \lambda^2$ |
| Observed (censored) mean | `ystar(a,b)` | $a\Phi(\alpha_a) + b\{1 - \Phi(\alpha_b)\} + P(\mu + \sigma\lambda)$ | $P$ |

- **Conventions:** an infinite limit drops its term. For Tobit, $a$ and $b$ are the censoring limits; for truncated regression, the truncation limits.
- **AMEs:** for a covariate, the average of $\partial m/\partial\mu$ times $\beta_j$; for a factor level, the average discrete change from the reference level. **MEMs:** the same at the (weighted) means of the design columns, factor indicators included, as `margins, atmeans`. **Average predictions:** the mean of $m$.
- **Delta-method variances.** In T0 the Jacobian was taken numerically; T3 writes it analytically.
- **Reproduced** [cmp: <est>_m_<type>_<stat>; 726 comparisons over 121 margins cases]. For Tobit, apart from the MEMs with variable limits (finding 2):
  - every prediction, row by row: $5.5 \times 10^{-13}$, and $3.5 \times 10^{-14}$ with variable limits;
  - every average prediction within $1.2 \times 10^{-15}$, and every discrete change within $3.7 \times 10^{-8}$;
  - every continuous AME and MEM of `xb`, `ystar` and `e` within $3.7 \times 10^{-10}$;
  - every variance of a margin of `xb` within $5.4 \times 10^{-11}$.

  The truncated-regression margins agree within $2.4 \times 10^{-6}$ (estimates) and $1.6 \times 10^{-5}$ (variances), the size of `truncreg`'s own stopping short.
- **Two findings:**
  1. **`margins`' numerical derivatives are not accurate to $10^{-6}$** for the non-linear statistics:
     - **the variances of the margins of `pr()`, `e()` and `ystar()`** differ from the analytic delta method by up to $8.7 \times 10^{-6}$, $4.5 \times 10^{-5}$ and $5.1 \times 10^{-6}$ unweighted, and **$1.2 \times 10^{-4}$, $8.2 \times 10^{-4}$ and $6.3 \times 10^{-5}$ with probability weights**, while their estimates agree;
     - **the continuous AMEs and MEMs of `pr()`** differ by $7.4 \times 10^{-6}$ unweighted and **$1.05 \times 10^{-4}$ weighted**, the same ratio for x1 and x2;
     - the discrete changes and the fitted values agree. So the differences come from `margins`' numerical Jacobian in the parameters, and its derivative of `pr()` in the covariate, not from the model (inferred from the pattern; `margins`' steps were not read) [cmp: t_two…_m_…_pr, _e, _ystar].
     - **T2 therefore computes the Stata references for margins in Mata from the analytic formulas and Jacobians of the table above,** with `margins` recorded as behavior (Section 4, "Notes on references"). `margins, expression()` would still use the numerical Jacobian.
  2. **With limits in variables, `margins, atmeans` uses row 1's limits** (TD3).
- **censReg's `margEff()`** gives the MEMs on $E(y)$ for covariates, equal to Stata's within $2.7 \times 10^{-9}$ [cmp: t_two_censReg]. For factor levels it reports a derivative, not a discrete change (0.122 and 0.373, against Stata's discrete changes) [beh: t_two_censReg].

### Existence (T0 c)

**The literature:**
- Olsen (1978) for concavity, above.
- **No paper giving the exact existence condition for Tobit was found** (a search on 2026-11-08). The condition below is derived from concavity, the same way COUNT_SPEC derives Poisson's from Santos Silva and Tenreyro (2010). It is then checked on the cases.
- del Castillo (1994), for the singly truncated normal family, a non-steep exponential family: the likelihood equations can have no solution, and the maximum is then a limit on the boundary (from the abstract and Levine, Richards and Su 2023, arXiv:2303.10287; del Castillo's paper was not read).
- Amemiya (1973) proves consistency and asymptotic normality of the truncated and Tobit MLE (from the abstract).

**The condition for censored and interval rows.** In $(\delta, h)$, a direction $(d, d_h)$ with $d_h \ge 0$ along which no row's term decreases:
- a point $y$: $d_hy - x'd = 0$ (and $d_h > 0$ then sends that term to $+\infty$);
- left-censored at $u$: $d_hu - x'd \ge 0$;
- right-censored at $l$: $d_hl - x'd \le 0$;
- interval $[l, u]$: $d_hl - x'd \le 0 \le d_hu - x'd$.

Because the log likelihood is concave, **the MLE fails to exist when such a direction exists and some term strictly increases along it.** The linear program `t0_lp_exists()` finds one: it maximizes the total increase with $\lvert d_j\rvert \le 1$ and $0 \le d_h \le 1$. With $X$ of full column rank, it exists if and only if the optimum is positive.
- **$d_h = 0$** gives the separation cases: a combination of columns zero on every uncensored row and pointing the right way on every censored one.
- **$d_h > 0$** gives the perfect fit: the uncensored rows lie exactly on a hyperplane that the censored rows respect, and $\sigma \to 0$.

**The boundary $h \to 0$** ($\sigma \to \infty$) is the one direction the program does not cover. Along it, every interval's probability tends to 0 while a half-line's tends to a probit probability, so the supremum can lie there when there are no points and no finite intervals:
- **with fixed limits $L < U$ and no uncensored row, it always does:** at the probit optimum the derivative in $h$ is $(L - U)\sum_{\text{left}}\lambda_i < 0$ for any shift of the intercept;
- so **Tobit with no uncensored row has no MLE**, at one limit (the program finds it) or at two (the program does not; step 0 of the rule rejects it).

**The cases** (Stata at the 1e-14 tolerances and its defaults; `survreg` and censReg at their defaults; the hand-written Newton) [beh: <case>, every tool]:

| Case | Construction | LP | Stata | `survreg` | censReg | Hand Newton |
|---|---|---|---|---|---|---|
| ex_pf | `y_pf` = max($x'\beta$, 0), no error: a perfect fit | **positive** (194.9; $d_h$ = 1, $d = \beta$) | r(430), $\ell$ = 53,083.8, rank($\hat V$) 4 | **"converged", 28 it., $\ell$ = 17,040, no warning** | code 4, "Iteration limit exceeded", $\ell$ 50,811 | $\ln\sigma \to -11.6$, $\ell$ 16,710 |
| ex_allc | every row at 0 | **positive** | "initial values not feasible", r(1400) | error "Time variable is not numeric" | "there are no uncensored observations" | $\ell \to 0$ |
| ex_both | `y_both` = 0 if $y^* < 1$, else 2; no uncensored row, two limits | **0** | **r(430) at $\ell$ = −1360.93, max $\lvert b\rvert$ $3.2 \times 10^9$, rank 1** | "Ran out of iterations", $\ell$ −1066.32 | "there are no uncensored observations" | $\ln\sigma \to 13.0$; $\ell \to -1066.2157$, the probit $\ell$ of (y = 2) |
| ex_flim | level 4 = the first 40 rows at 0 | **positive** (direction $f_4 = -1$) | **"converged", rc 0, no message, max $\lvert b\rvert$ 8.66, rank 1** (defaults: 5.59) | 5.90, no warning | 5.54, no warning | **"converged", 8.56** |
| ex_frare | ex_flim plus one uncensored row at level 4 | 0 | 1.80 = R | — | — | 1.80 |
| ex_xcint | $e^{x_2}$ on the rows at 0, 0 elsewhere | **positive** (direction $x_{cint} = -1$) | **"converged", rc 0, 569, rank 1** (defaults: 389) | 417, no warning | 358, no warning | did not converge in 400 steps (502) |
| ex_xcpos | 0 on the rows at 0, $e^{x_1}$ elsewhere | 0 | = R | — | — | converged |

On ex_both the hand-written fit along $\hat b = \sigma\,\hat b_{\text{probit}}$ gives $\ell$ = −3432.05, −1247.52, −1088.64, −1066.62 and −1066.22 at $\ln\sigma$ = 0, 2, 4, 8 and 12, rising to the probit's −1066.2157 [beh: ex_both, R]. Stata's r(430) stops 295 below it.

**Truncated regression.**
- **Intercept only, one truncation point $a$:** the MLE exists if and only if the coefficient of variation of $y - a$ (with the $n$ denominator) is below 1. The boundary is the exponential distribution, the limit of the truncated normal as $\mu \to -\infty$ with $\sigma^2/(a - \mu)$ fixed (del Castillo 1994, as summarized above).
  - Checked: `y_tln` = $e^{N(0,1)}$, CV 1.377: no maximum, the hand-written $\ln\sigma \to 5.7$;
  - `y_texp` = Exp(1) draws, CV 0.983: a maximum exists, far out (intercept −51.72, $\ln\sigma$ = 1.997), reached in 232 steps.
  - **Stata ends r(430) on both,** with the same $\ell$ as R on `y_texp` ($-2018.87437$), so it fails on an existing maximum. On `y_tln` with regressors it posts no estimates at all [beh: ex_tln0, ex_texp0, ex_tln].
  - **The truncreg package returns estimates on both, with only "NaNs produced":** −192 with $\sigma$ = 17.9, and −36.2 with $\sigma$ = 6.2, where the maximum is −51.72 with $\sigma$ = 7.36 [beh: ex_tln0, ex_texp0, truncreg].
- **Intercept only, two truncation points:** the doubly truncated normal is the part $t_2 < 0$ of the exponential family $\exp(t_1y + t_2y^2)$ on $(a, b)$. Its MLE exists if and only if that family's MLE has $t_2 < 0$; $t_2 \ge 0$ means the data are as spread out as a uniform or more.
  - Checked: `y_tbeta` = 2 Beta(0.5, 0.5), U-shaped: $t_2$ = 1.634, no maximum (hand-written $\ln\sigma \to 7.2$; Stata r(430));
  - `yt2`: $t_2 = -0.194$, a maximum [beh: ex_tbeta0, tr_two].
- **With regressors** T0 found no exact condition, so T1 settled an after-fit rule: a fit whose $\ln\sigma$ keeps rising, as on ex_tln and ex_tbeta (hand-written $\ln\sigma$ 5.7 and 7.4 after 400 steps; Stata r(430)), is rejected. **T3 derived an exact condition for any design, which replaced it as the primary check at the owner's T3 approval** (below, "Existence of the truncated-regression MLE"); the after-fit rule remains as a backstop.
- **How often it happens** [mc: B]. 500 samples each, normal errors, truncated at the point that keeps 50%, 20% or 5% of rows on average:
  - at 5% kept, **12 of the 496 full-rank samples of n = 500** (about 20 rows kept; 4 more lost a factor level) **and 4 of 500 of n = 2,000** (about 100 rows) had no maximum;
  - none at 20% or 50%;
  - at 5% kept and n = 500, the median $\hat\sigma$ is 0.53 (true 1) and x1's median estimate 0.24 (true 0.5, SD 0.92).

**The rule** (TD5, settled 2026-11-08; the checks' order is in Section 3, "Rejections and Notices"):
0. **No uncensored row** (every row at a limit): reject, for Tobit and for interval data without points or finite intervals.
1. **Before fitting, censored models:**
   - a factor level whose rows are all at the same limit is omitted with its rows, with a WARNING naming the factor, the level and the rows dropped, repeated until nothing changes (as COUNT_SPEC CD6);
   - then the linear program: a positive optimum is rejected, naming the columns of the direction (separation), or saying that the uncensored rows fit a plane exactly ($d_h > 0$);
   - **the rank shortcut:** when the uncensored rows' design has full column rank and does not fit exactly, the program finds nothing and need not run.
2. **Truncated models (changed at the owner's T3 approval, 2026-11-08):** the exact condition below, before the fit, for every design (the intercept-only conditions are its special case). The after-fit rule on $\hat\sigma$ is kept only as a backstop, used when the exact check's own fit fails: no maximum when $\hat\sigma$ exceeds 1,000 times the outcome's weighted SD, or when the fit did not converge with $\hat\sigma$ above 10 times it (calibrated in T3; Section 6, "T3 result"). A maximum that exists but at which the information matrix cannot be factored is rejected with its own code, `information_singular`.

### Existence of the truncated-regression MLE (T3; the owner's decision at the T3 approval)

**The argument.**
1. **An exponential family.** Write $t_{1i} = \mu_i/\sigma^2 = x_i'\gamma$ with $\gamma = \beta/\sigma^2$, and $t_2 = -1/(2\sigma^2) < 0$. A truncated row's log density is
   $$\log f(y_i) = t_{1i}y_i + t_2y_i^2 - A_i(t_{1i}, t_2),\qquad A_i = \log\int_{a_i}^{b_i}e^{t_{1i}u + t_2u^2}\,du,$$
   an exponential family with sufficient statistic $(y, y^2)$ and natural parameter $(t_{1i}, t_2)$. The map $(\beta, \sigma) \mapsto (\gamma, t_2)$ is one-to-one onto $t_2 < 0$.
2. **Concavity.** $A_i$ is convex (a log-partition function), and $(t_{1i}, t_2)$ is linear in $(\gamma, t_2)$. So the weighted log likelihood $\sum_i w_i\log f(y_i)$ is concave in $(\gamma, t_2)$, strictly so for full-rank data, and a maximum is unique when it exists. In $(\beta, \ln\sigma)$ the same function is not concave (above).
3. **Where the supremum can escape.**
   - $t_2 \to -\infty$ ($\sigma \to 0$) with $\gamma$ following can raise the likelihood without bound only if the rows lie exactly on a plane, a perfect fit.
   - Along a direction with $t_2$ fixed and $\gamma$ growing, the term of every row whose $t_{1i}$ changes falls to $-\infty$ (some row's does, for full-rank data), since its density then concentrates at a limit, away from the row's value.
   - So, apart from a perfect fit, the supremum is either attained at $t_2 < 0$ or approached at the boundary $t_2 \to 0$ ($\sigma \to \infty$).
4. **The boundary family.** At $t_2 = 0$ the density is $\propto e^{t_{1i}u}$ on $(a_i, b_i)$:
   - **one limit:** an exponential distribution of the distance $d_i$ to the limit ($y_i - L$, or $U - y_i$), with rate $\lambda_i = \mp x_i'\gamma$, linear in $x$ and required positive;
   - **two limits:** the family $e^{t_iu}$ on $u = (y - L)/(U - L) \in (0, 1)$, $t_i = x_i'g$, any sign.

   In both, the log likelihood is concave, and each term falls to $-\infty$ in every direction that moves its parameter, so for full-rank data the boundary family has a unique maximum $\hat g$.
5. **The condition.** Let $f$ be the concave log likelihood on the closed set $t_2 \le 0$, and $\hat\phi = (\hat g, 0)$ its maximum on the face $t_2 = 0$, where $\partial f/\partial\gamma = 0$.
   - If $\partial f/\partial t_2 < 0$ at $\hat\phi$, the maximum of $f$ over $t_2 \le 0$ cannot be on the face: there the KKT condition needs $\partial f/\partial t_2 \ge 0$. It is attained at $t_2 < 0$: the MLE exists.
   - If $\partial f/\partial t_2 \ge 0$, then $\hat\phi$ satisfies the KKT conditions of the concave problem, so it is the maximum over $t_2 \le 0$. No interior point is higher, by strict concavity: the MLE does not exist, and $\sigma \to \infty$.

   Since $\partial f/\partial t_2 = \sum_i w_i\{y_i^2 - E_i(y^2)\}$, which equals $\sum_i w_i\{d_i^2 - E_i(d^2)\}$ at a point where $\partial f/\partial\gamma = 0$ (the intercept absorbs the linear terms), the condition is
   $$\textbf{the MLE exists} \iff \sum_i w_i d_i^2 < \sum_i w_i E_{\hat g}(d_i^2),$$
   where $E(d^2) = 2/\lambda_i^2$ for the exponential (one limit), and $\mathrm{Var} + \text{mean}^2$ of $e^{t_iu}$ on $(0, 1)$ (two limits; $d = u$).
6. **The special cases.**
   - With the intercept only and one limit, $\hat\lambda = 1/\bar d$, and the condition is $\overline{d^2} < 2\bar d^2$, that is, **the CV of $d$ below 1**, del Castillo's condition.
   - With two limits it is $t_2 < 0$ in $e^{t_1u + t_2u^2}$, T0's condition.
   - The likelihood's supremum without a maximum is the boundary family's maximized log likelihood, on the $y$ scale. That gives an independent check: **a maximum exists exactly when some point's log likelihood exceeds that supremum.**

**In the package** (`limreg_truncated_exists()`, `R/limreg_checks.R`):
- **The boundary family** is fitted by `ml_newton()`, on $d/\bar d_w$ (one limit) or $u$ (two limits), scales that leave the condition unchanged.
- **The value reported** is $\{\sum w d^2 - \sum w E(d^2)\}/\sum w d^2$: negative when the MLE exists.
- **The fit** is Newton in $(\gamma, t_2)$, where the likelihood is concave, then in $(\beta, \ln\sigma)$ for the information (`limreg_newton_truncated()`). T3's verification found that Newton in $(\beta, \ln\sigma)$ alone can need over a thousand steps near the boundary: three intercept-only models of design 1 needed 350 to 1,237.

**`information_singular`.** The maximum exists, but the information matrix in $(\beta, \ln\sigma)$ cannot be factored at the estimate. The fit stops there, stationary: $\max_j|g_j|/\sqrt{|H_{jj}|} \le 10^{-6}$ (`limreg_stationarity()`). There are no standard errors. The case was found in T3's calibration: replication 301 of design B (19 rows, the condition's margin 0.05%, stationarity $4.7 \times 10^{-8}$). **Widened at T5** (the owner's T4 approval, point 1; Section 6, "T5 result"): a fit that stopped short, stationary within $10^{-5}$, where the equilibrated information cannot be factored or has an eigenvalue below $10^{-8}$. That also covers a factor level with one row, whose parameter is then nearly unidentified (design 4, replication 506 of T3's verification).

**`maximum_near_boundary`** (T5): truncated regression whose maximum exists, by the exact check, but whose fit stops short of it with $\hat\sigma$ above 10 times the outcome's weighted SD. Newton then needs thousands of steps, or cannot meet the convergence rule in double precision. The message says so instead of `not_converged`.
3. **Negative controls,** none of which may be rejected: ex_frare, ex_xcpos, `y_texp` intercept-only, `yt2`, and the heavy truncations below.

### Existence of the interval-regression MLE (I0; the rule proposed as ID5)

**The rows.** Each row's observation interval comes from two bound variables, a missing bound infinite (above, "The general form"): an **exact value** ($l = u$), a **finite interval** ($l < u$, both finite), **no lower bound** $(-\infty, u]$ or **no upper bound** $[l, \infty)$. The last two are the **half-lines**. There is no truncation.

**The argument.** In Olsen's parameters $\delta = \beta/\sigma$, $h = 1/\sigma$ the log likelihood $f(\delta, h)$ is concave (above, "Concavity and uniqueness"). The MLE, a maximum with $0 < \sigma < \infty$, fails to exist exactly when the supremum is approached along a direction or at the boundary $h = 0$:
1. **A direction of increase:** $(d, d_h)$ with $d_h \ge 0$, along which no row's term decreases and some term increases. That is the existence program of "The condition for censored and interval rows" (above).
   - **$d_h = 0$:** a separation, with a coefficient tending to $\pm\infty$.
   - **$d_h > 0$ with an exact value:** the exact values lie on a plane that every other row respects, a perfect fit. $\sigma \to 0$, and the likelihood is unbounded.
   - **$d_h > 0$ without an exact value: the boundary $\sigma \to 0$.** Some $\beta$ puts every fitted value within its row's bounds: $l_i \le x_i'\beta \le u_i$, a half-line bounding one side only. Along $(\delta, h) + t(\beta, 1)$ every row's probability rises to 1, or to 1/2 for a row whose bound lies on the plane. So the log likelihood rises to its supremum (0 when every fitted value is strictly inside) without reaching it. **This is a linear feasibility problem, and the program decides it.**
2. **The boundary $h = 0$ ($\sigma \to \infty$).**
   - **An exact value's term**, $\log h + \log\phi(hy - x'\delta)$, tends to $-\infty$ as $h \to 0$, uniformly in $\delta$.
   - **A finite interval's term** satisfies $\log\Pr(hl - x'\delta < \varepsilon < hu - x'\delta) \le \log\{h(u - l)\phi(0)\} \to -\infty$.
   - **So with any exact value or finite interval, the supremum cannot lie at $h = 0$,** and the program alone decides existence.
   - **With half-lines only,** $f$ stays finite at $h = 0$:
     $$f(\delta, 0) = \sum_{\text{no lower bound}} w_i\log\Phi(-x_i'\delta) + \sum_{\text{no upper bound}} w_i\log\Phi(x_i'\delta),$$
     a probit of the no-upper-bound indicator on $X$. Let $\hat\delta_0$ be its maximum. It exists once the program has found no direction with $d_h = 0$, since those include the probit's separations.
   - **By concavity and the KKT conditions on $h \ge 0$,** the maximum over $h \ge 0$ lies at $h = 0$ exactly when $\partial f/\partial h \le 0$ at $(\hat\delta_0, 0)$:
     $$D = \sum_{\text{no lower bound}} w_i\,u_i\,\frac{\phi(x_i'\hat\delta_0)}{\Phi(-x_i'\hat\delta_0)} - \sum_{\text{no upper bound}} w_i\,l_i\,\frac{\phi(x_i'\hat\delta_0)}{\Phi(x_i'\hat\delta_0)}.$$
     **The MLE exists if and only if $D > 0$.**
   - **Equivalently:** in the probit of the no-upper-bound indicator on $X$ and each row's finite bound $c_i$, $\Pr = \Phi(x_i'\delta - hc_i)$, the bound must get a negative coefficient $-h$. The bounds must carry information on the scale.
3. **The special cases.**
   - **Tobit with no row between its limits** (every row below $L$ or above $U > L$): the probit's intercept equation makes the two sums of $\phi/\Phi$ equal, so $D = (L - U)\sum w_i\phi/\Phi < 0$, and the MLE never exists. TD5's step 0 is this case.
   - **One bound for every row** ($c_i = c$): the bound is collinear with the intercept, so $D = 0$. $\sigma$ is not identified: the model is a probit.
   - **Current status data** (one varying bound per row) have a maximum when the bounds vary enough with the outcome to identify the scale. The sign of $D$ decides.
   - **A factor level whose rows all lack a lower bound (or all lack an upper one)**, whatever their bounds: the direction that lowers (raises) that level's coefficient raises those rows' probabilities toward 1 and leaves every other row unchanged. So the coefficient is $\mp\infty$: the program's $d_h = 0$ case, and Tobit's `level_at_limit` with "at the limit" read as "open on that side".
   - **A covariate constant on every row that has both bounds or an exact value, which moves each half-line row toward its open end** (the program's `separation_split`).
4. **The program's objective (ID6).** Its $d_h$ term adds $+1$ for the exact values' $\log h$. Without an exact value that is an increase no term makes. On half-line data whose bounds all lie on one plane, every term is constant along $(\beta, 1)$, and the $+1$ makes the program report a perfect fit where the truth is $D = 0$. Counting the $+1$ only when there is an exact value removes the case. Tobit cannot reach it: its step 0 requires an uncensored row, a point.

**The rule (ID5):**
0. no `no_uncensored` step: data with half-lines only can have a maximum;
1. a factor level whose rows are all open on the same side is omitted with its rows, with a WARNING, until none is left;
2. the program (with ID6): `separation_split`, `separation_combination`, `perfect_fit` (with an exact value) and `interval_fit` ($\sigma \to 0$ without one);
3. with half-lines only: `scale_not_identified` when $D \le 0$ (judged relative to the terms' size; in I0's samples the values of $D$ over its scale were at least $1.9 \times 10^{-6}$ where a maximum exists and at most $-4.6 \times 10^{-6}$ where none does [iex: samples]).

**Weights (the owner's addition 1 at the I0 approval).** With probability weights $w_i$, the boundary test uses them and the program does not need them:
- **the program needs none:** with positive weights a direction raises the weighted log likelihood exactly when it raises the unweighted one, so its verdict does not depend on them (it runs unweighted, as for Tobit);
- the boundary test's probit maximizes $\sum_i w_i\log\Phi(\pm x_i'\delta)$;
- $D$ is the weighted sum above.

The weighted log likelihood is concave too, and the KKT argument is unchanged, so the rule is exact for the weighted likelihood the estimator maximizes. Weights can change $D$'s sign, since they reweight the evidence the bounds carry on the scale. I3's verification includes weights unrelated to the outcome, and a constructed case where they change the sign (Section 4, "The I3 verification").

**`maximum_near_boundary` for half-line data (I1-D8; the owner's addition 3).** The message fires when all three hold:
- **the data are half-lines only,** and the boundary test says a maximum exists ($D > 0$);
- **the fit stops short:** it did not converge, and `information_singular` did not apply;
- **$\hat\sigma > 10\,s_c$** at the stop. $s_c$ is the weighted standard deviation of the rows' finite bounds, $s_c^2 = \sum w_i(c_i - \bar c_w)^2 / \sum w_i$, with $c_i$ the one finite bound of row $i$.

$s_c$ plays the part the outcome's SD plays for truncated regression (T5): the bounds are the only values half-line data show. A common bound ($s_c = 0$) cannot reach this check, since then $D = 0$ and `scale_not_identified` applies first. I3 reports how many of I0's 12,000 samples trigger it.

**Verified** on 12,000 samples in 12 designs (`validation/exploration/i0_r_existence.R`; Section 6, "I0 result", finding 5):
- **8,515 have a maximum and 3,485 do not:**
  - 2,078 at $\sigma \to 0$;
  - 468 at $\sigma \to \infty$;
  - 814 separations: 796 of them a level open on one side, 18 a combination of covariates (46 more samples with an open level are reported as $\sigma \to 0$, the program's direction meeting both; every one of the 842 samples with an open level has no maximum);
  - 125 perfect fits.
- **The independent verdict agrees on 11,996:** a Newton fit on the R reference's likelihood, judged on the likelihood's suprema at both boundaries.
- **The other 4 are that optimizer's stops.** Each is resolved in the rule's favor by its profile likelihood and by the package's Newton at 2,000 steps. One of them (design 7, replication 349) has a maximum only $1.2 \times 10^{-8}$ above the boundary's supremum [iex; iex: disagree].

### Data handling and edge cases (T0 d)

- **No row at a limit:** TD4 a.
- **Every row at a limit:** TD4 c and the existence rule. **A limit above every value** (`ll(5)` on `y2`, so every row is censored) ends in "initial values not feasible", r(1400), in Stata [beh: ed_above].
- **Limits in the wrong order:** Stata's `ll(2) ul(0)` stops with "observations with ll() > ul() not allowed", r(198) [beh: ed_lgtu]. The module rejects it.
- **Limits outside the data range:** TD4 a (no censored row).
- **Rows at or beyond a truncation limit:** TD4 b.
- **Heavy truncation** (an edge case, not an existence failure):
  - `truncreg yt if yt > 2, ll(2)` keeps 303 rows (15%): $\hat\sigma$ 1.028 (SE 0.153);
  - with `if yt > 3, ll(3)`, 63 rows (3%): $\hat\sigma$ 0.853 (SE 0.285), and the largest coefficient SE 1.31;
  - both converge, and the hand-written fit matches within $3.8 \times 10^{-6}$ (Stata stopping short) [beh, cmp: ed_heavy, ed_heavy3].
  - The Monte Carlo above gives the rate at which the maximum is lost.
- **Weights:** TD11. **Clustering:** the multipliers of the variance table; with 40 clusters, clustered SEs are up to 2.5 times the model-based ones here (TD1).
- **Collinearity:** both commands omit x3 = 2 x1 − x2 ("note: x3 omitted because of collinearity") and report the fit without it [beh: ed_collin, ed_collin_tr]. The module omits the same term `lm()` would, with a Notice (CONVENTIONS 4).

### Fit statistics and tests (T0 e)

| Statistic | Tobit (`y2`) | Truncated (`yt`) | Reproduced | Under robust SEs | Under weights |
|---|---|---|---|---|---|
| $\ell$; $\ell_0$ (constant only, $\sigma$ re-estimated) | −2275.935; −2724.084 | −1853.062; not reported | $1.4 \times 10^{-15}$ [cmp: t_two] | the same numbers | pseudolikelihood |
| Model test | LR 896.30, 4 df | Wald 334.67 (`truncreg` uses Wald even with OIM) | $1.4 \times 10^{-15}$; Wald $1.2 \times 10^{-5}$ (stopping short) [cmp: t_two, tr_left] | Wald | Wald |
| McFadden pseudo $R^2$ | 0.1645 (`e(r2_p)`), and −0.196 on `y2/100` | — | exact [cmp: t_two, st_scaled] | | |
| AIC, BIC ($k$ = 6, $\sigma$ counted) | 4563.87, 4597.48 | 3718.12, 3751.73 | exact [cmp: st_ic, st_ic_tr] | the same | printed by Stata from the pseudolikelihood |
| Normality CM test | not built in | | size 13.4% / 9.2% at 5% (T0 MC) | | |
| Cragg's LR (Tobit vs probit + truncated) | 10.99, 5 df, p = 0.052, from Stata's three $\ell$ | | exact [beh: cragg] | | |

---

## 2. Relation to R defaults and to Stata (every R entry verified by running R in T0)

| Quantity | R | Stata | Module |
|---|---|---|---|
| Tobit coefficients | `AER::tobit` = `survival::survreg(Surv(...), dist = "gaussian")`, within $2.9 \times 10^{-9}$ at its default tolerance; censReg within $9.3 \times 10^{-9}$ | `tobit` (via `gsem`) | the same, tighter |
| Its scale | `log(scale)`, `logSigma` ($\ln\sigma$) | `/var(e.y)` ($\sigma^2$) | $\ln\sigma$ and $\sigma$ (TD10) |
| Model-based variance | `vcov(survreg)`, `vcov(censReg)`: the OIM | OIM | OIM |
| Robust | `survreg(robust = TRUE)`: no $n/(n-1)$ | $n/(n-1)$ | $n/(n-1)$ |
| Clustered | `survreg(cluster = )`: no $G/(G-1)$; censReg: none | $G/(G-1)$ | $G/(G-1)$ |
| Weights | `survreg(weights = )`: frequency weights (estimates equal; robust variance by `robust = TRUE`); censReg: none | `pweight` | probability weights |
| Limits in variables | `survreg` (any interval); `AER::tobit` (vectors); censReg: scalars only | Stata 15 on | interval regression (TD3) |
| Coefficient statistic | z | **t with $N - \text{df}_m$** | z (TD9) |
| Truncated regression | the truncreg package, $9.9 \times 10^{-4}$ off at its default tolerance; `sigma`; one-sided only (`direction = "left"` or `"right"`) | `truncreg` (`/sigma`), stops short (Section 4) | the general estimator |
| Rows at the truncation point | truncreg package: fits silently ("NaNs produced") | dropped, with a note | rejected (TD4 b) |
| Marginal effects | censReg `margEff()`: MEMs on $E(y)$, derivatives for factor levels | `margins` (numerical derivatives: variances up to $8.2 \times 10^{-4}$ off under weights) | analytic, discrete changes for factor levels |
| Pseudo $R^2$ | none | `tobit`: `e(r2_p)` | not shown (TD6 c) |

---

## 3. Package structure (T1)

Two analyses sharing one estimator (TD7, TD8):

| | Tobit Regression | Truncated Regression |
|---|---|---|
| Analysis name, R function | `tobitreg`, `tobitreg()` | `truncatedreg`, `truncatedreg()` |
| Menu | Econometrics | Econometrics |
| Model | censored normal regression | truncated normal regression |
| The limits | censoring limits $L$, $U$ | truncation limits $L$, $U$ |
| `seType` order and default | `oim` (default), `robust`, `cluster` (TD1) | the same |
| Summary table | Censoring Summary (T1-D8) | Outcome Summary (T1-D8) |
| Marginal effects (TD2) | four statistics side by side | three statistics side by side |
| Later | interval regression, `intreg`, a third analysis on the same estimator (I phases) | |

- **The estimator:** `limreg_fit(data, dep, covs = character(0), factors = character(0), model = c("tobit", "truncated"), lower = NULL, upper = NULL, seType = c("oim", "robust", "cluster"), cluster = NULL, weights = NULL, ciWidth = 95, maxIter = 300)`.
  - **Changed in T5** (the owner's T4 approval): `maxIter = NULL`, which gives each Newton stage 300 steps for Tobit and **2,000 for truncated regression** (Section 6, "T5 result").
  - **Changed in T3:** the argument names follow the other estimators (`seType`, `ciWidth`, `maxIter`, as in `countreg_fit()`), and both the AMEs and the MEMs are returned, so the analyses' `meType` is applied in the jamovi layer and the estimator has no `me_type` argument.
  - **`lower` and `upper`** are numbers, or `NULL` for no limit. The estimator turns them into Section 1's per-row observation intervals $(l_i, u_i)$ and truncation intervals $(a_i, b_i)$ in one function, `limreg_rows()`, so every later computation sees only the general form. Interval regression (I1) adds per-row bounds from two variables to that one function.
  - **What it returns:** it is exported, has no `jmvcore` dependency (hard rule 6), and returns codes and numbers in the shape of `countreg_fit()`'s: the coefficients with their keys; the scale ($\ln\sigma$ and $\sigma$); the fit statistics and the model test; the censoring or outcome summary; the marginal effects of every statistic (estimate, SE, z, p, CI); the notes (codes with their data); and the diagnostics (iterations, gradient, the existence check's result).
  - **Its files:**
    - `R/limreg_fit.R`: the fit, the variances, the model test and the summaries;
    - `R/limreg_ml.R`: Section 1's general log likelihood, score and observed information in $(\beta, \ln\sigma)$, with the stable $\log P$; the start (OLS on the points, or on all rows at their limits), then `ml_newton()`;
    - `R/limreg_checks.R`: the outcome and limit rules, and the existence rule (Section 1). The linear program runs on `lp_cone_support()` in `R/lp_simplex.R`, the package's own simplex, already used by the count analyses' separation search. Its cone $\{z: Az \le 0, \lvert z_j\rvert \le 1\}$ is T0's program in $z = (d, d_h)$: a point gives two rows ($\pm$), a left- or right-censored row one, and $d_h \ge 0$ one;
    - `R/limreg_margins.R`: the four statistics of Section 1's table, their AMEs and MEMs, and **analytic** Jacobians in $(\beta, \ln\sigma)$ (T0 took them numerically).
- **The jamovi layer:** `R/tobitreg.b.R` and `R/truncatedreg.b.R`, thin, over shared helpers in `R/limreg_layer.R` (tables, footnotes, Notices, syntax). `jamovi/tobitreg.{a,r,u}.yaml` and `jamovi/truncatedreg.{a,r,u}.yaml`, `compilerMode: tame`, version `0.9.0` (0.10.0 from the I4 approval: the comparison footnote), `weightsSupport: none`, `menuGroup: Econometrics`.
- **Reused** (CONVENTIONS 8): `prep_sample()`, `prep_subset()`, `prep_design()`, `collinear_columns()`, `ml_newton()`, `lp_cone_support()`, the weight handling, the term keys, the Notice helper (`layer_notice()` and the rest of `R/layer_common.R`) and `layer_sourcify_variables()`.

### Options (`tobitreg.a.yaml`, `truncatedreg.a.yaml`)

| Option | Type | Notes |
|---|---|---|
| `dep` | Variable | `permitted: [numeric]`, `suggested: [continuous]`, `default: null` |
| `covs` | Variables | numeric, `default: null` |
| `factors` | Variables | factor, `default: null` |
| `lowerOn`, `lower` | Bool, Number | Tobit "Lower limit", truncated "Lower truncation limit"; true, 0 (T1-D1, T1-D2) |
| `upperOn`, `upper` | Bool, Number | "Upper limit", "Upper truncation limit"; false, 1. The number is ignored while its checkbox is off |
| `seType` | List | `oim` (default), `robust`, `cluster`: "Model-based (OIM)", "Robust", "Clustered" (TD1) |
| `cluster` | Variable | `default: null` |
| `weights` | Variable | probability weights, `permitted: [numeric]`, `default: null` (TD11) |
| `ci`, `ciWidth` | Bool, Number | "Confidence interval", "Confidence level"; true, 95 (50 to 99.9) |
| `censSummary` | Bool | `tobitreg` only: "Censoring summary", default true (T1-D8) |
| `outcomeSummary` | Bool | `truncatedreg` only: "Outcome summary", default true (T1-D8) |
| `scale` | Bool | "Scale (σ)", default true (TD10) |
| `meXb`, `meYstar`, `meE`, `mePr` | Bool | One per statistic, all false (the owner, T3 approval). Tobit: "Latent mean, E(y*)", "Observed mean, E(y)", "Mean between the limits, E(y \| a < y < b)", "Probability between the limits, Pr(a < y < b)". Truncated regression has `meXb`, `meE` and `mePr`: "Latent mean, E(y*)", "Mean in the truncated population, E(y \| a < y < b)", "Probability of being in the sample, Pr(a < y* < b)" |
| `meType` | List | `ame` (default), `mem`: "Averaged over the rows (AME)", "At the means (MEM)" (TD2) |

**Why a checkbox and a number for each limit** (T1-D1): in the installed compiler a `Number` option's `default` must be a number (`jamovi-compiler/schemas/optionschemas.yaml` in jmvtools: `Number`, `default: type: number`, `additionalProperties: false`; read 2026-11-08), so a blank box cannot mean "no limit". A checkbox with its number box enabled by it is the `ci` and `ciWidth` pattern the other analyses use, and `enable:` works on a TextBox in jamovi 2.7.41 (CLAUDE.md, "YAML").

### User interface (`tobitreg.u.yaml`, `truncatedreg.u.yaml`, `compilerMode: tame`)

```
Tobit Regression                          Truncated Regression
  -> Dependent Variable                     (the same boxes)
  -> Covariates
  -> Factors
  -> Cluster Variable (Clustered SEs only)
  -> Probability Weights (Robust and Clustered SEs only)
  Limits                                    Truncation Limits
    [x] Lower limit  [0]      enable: (lowerOn)      [x] Lower truncation limit [0]
    [ ] Upper limit  [1]      enable: (upperOn)      [ ] Upper truncation limit [1]
  Standard Errors  (o) Model-based (OIM) ( ) Robust ( ) Clustered
  [x] Confidence interval   Confidence level [95] %      enable: (ci)
  [x] Censoring summary                     [x] Outcome summary
  [x] Scale (σ)
  > Marginal Effects (collapsed)
      [ ] Latent mean, E(y*)                            [ ] Latent mean, E(y*)
      [ ] Observed mean, E(y)                           [ ] Mean in the truncated population, E(y | a < y < b)
      [ ] Mean between the limits, E(y | a < y < b)     [ ] Probability of being in the sample, Pr(a < y* < b)
      [ ] Probability between the limits, Pr(a < y < b)
      Evaluated  [Averaged over the rows (AME) v]
```

Each number box is labeled "Lower value" or "Upper value" (T4: two boxes labeled alike could not be told apart by the UI suite, which finds a box by its label). The variable boxes carry labels instead of `enable:` rules, which have no effect on a `VariablesListBox` (CLAUDE.md). The ComboBox for `meType` is always enabled (an unused choice changes nothing). No JavaScript.

### Results (`tobitreg.r.yaml`, `truncatedreg.r.yaml`)

**`clearWith`** on every table: `dep`, `covs`, `factors`, `lowerOn`, `lower`, `upperOn`, `upper`, `seType`, `cluster`, `weights`; `ciWidth` on the tables with intervals; `meType` on the marginal-effects tables and the comparison table.
- The summaries keep `seType` and `cluster` too: with clustered SEs, rows with the cluster variable missing are dropped (COUNT_SPEC C4).
- **Not in `clearWith`:** `ci`, `censSummary`, `outcomeSummary`, `scale` and the statistic checkboxes, which change only visibility (a newly ticked statistic is computed by the rerun the change starts).
- **Footnotes** are set in `.init()` unless marked *run*. `.init()` builds the rows from the factors' levels with zero rows (CLAUDE.md).
- **`{L}`, `{U}`** below stand for the limits as set, in the shortest decimal form.

**Tobit Regression:**

1. **Model Fit:** N | Log likelihood | AIC | BIC | χ² | df | p | Clusters (`seType:cluster`).
   - The label is "Log likelihood", or "Log pseudolikelihood" with weights (CONVENTIONS 5). The χ² column is titled "LR χ²" under model-based SEs without weights and "Wald χ²" otherwise (TD6 a).
   - No pseudo $R^2$ (TD6 c).
   - With weights the AIC and BIC cells are blank, with "AIC and BIC are not shown with probability weights: they need a true likelihood." (CONVENTIONS 4).
   - **Footnotes:**
     - the model test: "Likelihood-ratio test of the slopes against the model with the intercept only, σ estimated again." or "Wald test of the slopes using the selected standard errors, χ² on the number of slopes.";
     - "AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients and σ.";
     - with weights, the pseudolikelihood note of CONVENTIONS 4;
     - with clustered SEs, the few-clusters caution;
     - *run*, no predictors: "With no predictors there is no slope coefficient to test."
2. **Censoring Summary** (`censSummary`; T1-D8): Observations | N | % (| Weighted %). One row per limit set and one between:
   - "At or below {L} (left-censored)";
   - "Between the limits (uncensored)";
   - "At or above {U} (right-censored)".

   Footnote: "A value at a limit is treated as censored there: the latent value could be anywhere at or beyond the limit." With weights: "Weighted % weights each row by {w} (probability weights)."
3. **Coefficients:** Term | Estimate | SE | z | p | CI.
   - **The model footnote:** "{dep}* = xb + e, with e normal, mean 0 and standard deviation σ. {dep} = {L} when {dep}* ≤ {L}{, {U} when {dep}* ≥ {U}}, and {dep}* otherwise. The coefficients are effects on the latent {dep}*; Marginal Effects gives the effects on {dep} itself." (only the clauses for the limits set).
   - The SE footnote (below); *run*: "Reference level of {f}: {l}."; omitted rows (collinear, or a level left out by `level_at_limit`).
4. **Scale** (`scale`; TD10): Parameter ("ln σ", "σ") | Estimate | SE | CI. No z or p, as for NB2's dispersion.
   - Footnote: "σ is the standard deviation of e in the latent model. Its standard error is by the delta method, and its interval is exp() of ln σ's."
5. **Marginal effects, one table per ticked statistic** (the owner, T3 approval; replaces T1-D3): Term | Effect | SE | z | p | CI (Lower, Upper under the CI `superTitle`, shown with `ci`).
   - **Titles:** "Marginal Effects on the Latent Mean, E({dep}*)", "Marginal Effects on the Observed Mean, E({dep})", "Marginal Effects on the Mean Between the Limits, E({dep} | {cond})", "Marginal Effects on the Probability Between the Limits, Pr({cond})", where {cond} is "{L} < {dep} < {U}", or "{dep} > {L}" or "{dep} < {U}" with one limit.
   - One row per covariate and per factor level other than the reference; no intercept row.
   - **Footnotes:**
     - "{The average over the rows | The value at the means of the covariates and the proportions of each factor level} of each covariate's derivative and each factor level's change from the reference level, with delta-method standard errors and z tests.";
     - the statistic's own: latent mean, "E({dep}*) = xb, so these equal the coefficients."; observed mean, "E({dep}), with censored values counted at their limits."; mean between the limits, "E({dep} | {cond}), the mean among the uncensored."; probability, "Pr({cond}), the chance of being uncensored.";

       *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W10.
     - the SE footnote (below).
6. **Comparison of Marginal Effects** (shown when two or more statistics are ticked): Term | one column per ticked statistic, headed by the statistic's short name (Latent mean, E(y), E(y | a < y < b), Pr(a < y < b)), effects only.
   - **Footnote (why they differ):** "One coefficient, several effects: each column answers a different question about the same model. The latent mean moves one for one with the coefficient; the other effects respond less, because only part of the distribution lies between the limits, and each is in its own units. The standard errors and tests are in each statistic's table."
7. **Notices** (Section "Rejections and Notices"), through the Notice helper.

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W11.

**Truncated Regression:** the same, except:

2. **Outcome Summary** (`outcomeSummary`; T1-D8): N | Mean | SD | Minimum | Maximum. One row, "Rows used", and with weights a second, "Weighted" (N, Minimum and Maximum blank there).
   - Footnote: "The sample holds only units with {L} < {dep} < {U}{ (no upper limit)}: units outside the limits are not in the data."
3. **Coefficients.** The model footnote: "{dep}* = xb + e, with e normal, mean 0 and standard deviation σ, in the whole population; a unit is in the sample only if {L} < {dep}* < {U}. The coefficients are effects on {dep}* in the whole population."
5. **Marginal effects:** three statistics, each with its table. Titles: "Marginal Effects on the Latent Mean, E({dep}*)", "Marginal Effects on the Mean in the Truncated Population, E({dep} | {cond})", "Marginal Effects on the Probability of Being in the Sample, Pr({cond*})", {cond*} written with {dep}*.
   - The statistics' footnotes: the latent mean's as Tobit's; "E({dep} | {cond}), the mean among units like those sampled."; "Pr({cond*}), the chance that a unit is in the sample."
6. **Comparison of Marginal Effects:** as Tobit's, with columns Latent mean, E(y | a < y < b) and Pr(a < y* < b), and the footnote's middle sentence "The latent mean moves one for one with the coefficient; the other effects respond less, because the sample holds only part of the distribution, and each is in its own units."

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W11.
- **Model Fit:** the LR test against the truncated model with the intercept only (T1-D10). When that model has no maximum (Section 1, "Existence": possible even when the full model has one), the χ², df and p cells are blank: "The model with the intercept only has no maximum here, so the likelihood-ratio test cannot be computed." (CONVENTIONS 3). **Added after the T3 approval:** when that model's maximum exists but lies so near $\sigma \to \infty$ that its fit does not converge (`ll0_not_converged`; T3's verification), the cells are blank too: "The model with the intercept only could not be fitted precisely enough (its maximum lies very close to σ → ∞), so the likelihood-ratio test cannot be computed."

**SE footnotes** (Coefficients, Scale, Marginal Effects). With weights each ends "Estimates are weighted by {w} (probability weights)."

| SE type | Footnote |
|---|---|
| Model-based | "Model-based standard errors, from the observed information of the coefficients and ln σ together. They assume that the model holds: e normal with a constant variance. z tests and normal-based confidence intervals." |
| Robust | "Robust standard errors, with the small-sample adjustment n/(n - 1). They do not need the variance to be right, but the estimates themselves need the normal model with a constant variance: if it fails, the coefficients are biased whichever standard errors are chosen. They assume independent observations; for grouped observations choose Clustered. z tests and normal-based confidence intervals." |
| Clustered | "Cluster-robust standard errors by {c}, with the adjustment G/(G - 1). They allow correlation within clusters but assume independent clusters, and, like robust standard errors, they do not correct the estimates if the normal model fails. z tests and normal-based confidence intervals." |

**Syntax mode:** for example

```r
raidermetrics::tobitreg(
    data = data,
    dep = contrib_pct,
    covs = vars(x1, x2),
    factors = f1,
    lowerOn = TRUE,
    lower = 0,
    upperOn = TRUE,
    upper = 15)
```

The call writes the limit options always, because they define the model.

### Rejections and Notices

The wording follows CONVENTIONS 5. The estimator returns codes and data; the layer writes the text (hard rule 6). T4 fixes the final wording in the headless tests.

| Code | Kind | Draft message |
|---|---|---|
| `limits_none` | Rejection | Tobit: "Set a lower limit, an upper limit or both. Without a limit nothing is censored, and the model is linear regression." Truncated: "Set a lower truncation limit, an upper one or both. Without a limit the model is linear regression." (T1-D9) |
| `limits_order` | Rejection | "The lower limit ({L}) must be below the upper limit ({U})." |
| `dep_not_numeric` | Rejection | "The dependent variable {dep} must be numeric." |
| `dep_constant` | Rejection (truncated; R3, F10) | "The dependent variable '{dep}' takes only one value in the rows used, so the model cannot be estimated." Added at R3 of 1.0.0: a constant outcome gave `maximum_near_boundary` with "σ about Inf times the standard deviation … after 0 iterations" |
| `bounds_one_side` | Rejection (interval; R3, F12) | "Every row's interval is open below: no row has a lower bound, so the likelihood has no maximum (the intercept would go to minus infinity). Interval regression needs some rows with a lower bound." and its mirror for above. Added at R3 of 1.0.0: those data gave `interval_fit` (left-open) or a `separation_combination` that named the covariates and a part of the rows (right-open) |
| `dep_beyond_limit` | Rejection (Tobit; T1-D4) | "{k} values of {dep} are below the lower limit {L} (the smallest is {min}). In censored data a value beyond a limit is recorded at the limit, so check the limit." (and "above the upper limit {U} (the largest is {max})") |
| `no_censored` | INFO (Tobit; TD4 a) | "No observation of {dep} is at a censoring limit, so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of σ, so they are smaller than OLS's by the factor √((n - k)/n). If units beyond the limit are missing from the data, rather than recorded at it, use truncated regression." |
| `no_uncensored` | Rejection (Tobit; TD4 c) | "Every observation of {dep} is at a censoring limit, so the model cannot be estimated: no value between the limits is observed." |
| `level_at_limit` | WARNING (Tobit; TD5) | "{f} = {l}: all {n} of its rows have {dep} at the {lower limit {L}|upper limit {U}}, so its coefficient would be {minus|plus} infinity. The level and its {n} rows were left out." |
| `reference_changed` | INFO | the binary analysis's wording |
| `separation_split` | Rejection (Tobit) | "{x} predicts censoring of {dep} perfectly: every uncensored row has {x} = {c0}, and all {n} rows with {x} {above|below} {c0} are at the {lower|upper} limit. Its coefficient would be infinite, so the model cannot be estimated. Remove {x} from the model." |
| `separation_combination` | Rejection (Tobit) | "A combination of {x1, x2, …} is the same for every uncensored row and moves {n} censored rows toward their limits only, so the coefficients would be infinite. Remove one or more of these predictors." |
| `perfect_fit` | Rejection (Tobit; truncated since R3 of 1.0.0, item 4: the outcome an exact linear function of the predictors, the residual sum of squares at most $10^{-24}$ of the total, detected before the fit, which had stopped with `not_converged`) | "The values of {dep} between the limits are an exact linear function of the predictors, so σ would be 0 and the model cannot be estimated." |
| `dep_beyond_truncation` | Rejection (truncated; TD4 b) | "{k} observations have values of {dep} at or beyond a truncation limit ({k1} at or below {L}{, {k2} at or above {U}}). A truncated sample cannot contain them. If those values were recorded at the limit, the data are censored: use Tobit Regression." |
| `truncated_no_maximum` | Rejection (truncated; TD5) | "The values of {dep} are more spread out than a truncated normal distribution allows, so the likelihood has no maximum (σ grows without bound) and the model cannot be estimated." |
| `maximum_near_boundary` | Rejection (truncated; T5) | "The likelihood has a maximum, but it lies close to the boundary σ → ∞ (σ about {r} times the standard deviation of '{dep}'), and the estimates did not converge to the required precision after {n} iterations. The values of '{dep}' are almost as spread out as a truncated normal distribution allows, so the estimates would be very imprecise." |
| `information_singular` | Rejection (the owner, T3 approval) | "The maximum exists, but its standard errors cannot be computed: the information matrix is singular at the estimate." |
| `heavy_truncation` | WARNING (truncated; T1-D5) | "The fitted model puts on average only {p}% of the population within the truncation limits. With so little of the distribution observed, the estimates are imprecise and depend heavily on the normal model." |
| `not_converged` | Rejection | fractional regression's wording |
| `weights_se_not_allowed` | Rejection | "Probability weights require Robust or Clustered standard errors." |
| The coded outcome, the unused cluster variable, `few_clusters` | INFO, INFO, WARNING | fractional regression's wording |
| Shared (`R/layer_common.R`) | | as the count analyses: `rows_dropped`, the weights Notices, `collinear_omitted`, `levels_absent`, `factor_single_level`, the data-level-weights pointer; `cov_not_numeric`, `non_finite`, `no_rows`, `weights_not_numeric`, `too_few_observations`, `cluster_missing`, `too_few_clusters`, `variable_not_found`, `variable_repeated` |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W18, W19.

**The order of the checks** (T3 fixes it in code):
1. the options: `limits_none`, `limits_order`, `weights_se_not_allowed`;
2. the sample (listwise deletion, weights, collinearity);
3. the outcome: `dep_beyond_limit` or `dep_beyond_truncation`;
4. Tobit: `no_uncensored`, then `level_at_limit` (repeated until nothing changes), then the linear program (`separation_*`, `perfect_fit`) unless the rank shortcut applies;
5. truncated: the exact existence check (`truncated_no_maximum`), before the fit (changed at the T3 approval);
6. the fit (`information_singular`, then for truncated regression `maximum_near_boundary`, then `not_converged`; for truncated regression whose exact check failed, the after-fit backstop, `truncated_no_maximum`); truncated: `heavy_truncation`;
7. Tobit: `no_censored`.

### R equivalent (CONVENTIONS 6.4; T1-D6)

In the README, between `r-equivalent-tobit` markers, as the count analyses' block is:
- **Tobit:** `survival::survreg()` with AER's `Surv()` construction and `dist = "gaussian"`, at `survreg.control(rel.tolerance = 1e-12)`. `survival` ships with R as a recommended package, and the call is what `AER::tobit` makes (T0, "Sources").
  - The model-based variance is `vcov()` (the OIM in $(\beta, \ln\sigma)$, T0).
  - Robust: `vcov(update(fit, robust = TRUE)) * n / (n - 1)`; clustered: with `cluster =`, times $G/(G-1)$ (T0 found both multipliers missing in `survreg`).
  - The four marginal effects by a few lines of base R from Section 1's table.
- **Truncated regression:** no standard package matches (the truncreg package is one-sided, loose at its default tolerance, and not shipped with R). So a short base-R Newton loop on Section 1's likelihood, score and information, as COUNT_SPEC's NB2 block is.
- **Tests:** test 9 runs both blocks for the five SE and weight cases and checks every table against the analyses' output. The Tobit block's test needs `survival`, which is in R's own library; it is called through `requireNamespace()` and is not added to `DESCRIPTION` (CLAUDE.md, "Compatibility and dependencies").

### README notes (written in release step 1)

The known behaviors (CONVENTIONS 2.3) and the bridges (CONVENTIONS 6):
- the model-based default, and why robust SEs do not rescue a wrong Tobit (TD1);
- the four statistics and Stata's names for them (`xb`, `ystar(a,b)`, `e(a,b)`, `pr(a,b)`);
- existence: what `tobit`, `survreg` and censReg do (Section 1), and what the module does instead;
- `truncreg`'s silent dropping of rows beyond a limit (TD4 b), and its failures on an existing maximum;
- Stata's t statistics in `tobit` (TD9), its `var(e.y)`, `sigma` and `lnsigma` (TD10), and the pseudo $R^2$ the module leaves out (TD6 c);
- limits in variables in Stata 15 and later, and `margins, atmeans` with them (Section 10);
- R's defaults: `survreg`'s missing multipliers, censReg's scalar limits and factor derivatives, and the truncreg package's tolerance and its fit at the truncation point;
- the teaching notes of Section 9, in short.

### Room for interval regression

So that `intreg` adds a jamovi layer and not a new likelihood (TD8):
- **`limreg_rows()` is the only place where options become per-row intervals.** I1 gives it a third model, interval data from two variables `lo` and `hi`, with a missing bound meaning infinity.
- **The likelihood, score, information, variances and marginal effects** take Section 1's general rows from T3 on, and T3's tests cover interval and combined rows (Section 5, test 5).
- **The existence rule** for interval data without points (the $\sigma \to \infty$ boundary) is I0's question; T3 implements Tobit's steps 0 and 1 on the general rows, so they apply to interval data as they stand. **Answered in I0** (Section 1, "Existence of the interval-regression MLE"): step 0 does not apply to interval data, and a test at the boundary $\sigma \to \infty$ is added (ID5).
- **The data:** `sim_tobit` carries the bands from the start (Section 4).

### Interval Regression (I1)

The tenth analysis, on the same estimator (ID1, TD8). Section 1 gives the model ("The general form", rows from two bound variables) and its existence rule ("Existence of the interval-regression MLE").

| | Interval Regression |
|---|---|
| Analysis name, R function | `intreg`, `intreg()` (TD7) |
| Menu | Econometrics, after Truncated Regression; `menuGroup: Econometrics` |
| Version | `0.10.0` (ID14) |
| Model | normal regression on interval data: each row's $y^*$ known to lie between its bounds |
| The outcome | two variables, the lower and the upper bound; a missing bound means no bound on that side |
| `seType` order and default | `oim` (default), `robust`, `cluster` (ID2, TD1) |
| Summary table | Bound Summary (ID9) |
| Marginal effects | the latent mean always; $E(y)$, $E(y \mid a < y < b)$ and $\Pr(a < y < b)$ at limits the user sets (ID8) |

#### The estimator (I3)

- **`limreg_fit(model = "interval", lowerBound, upperBound, ...)`** (I1-D1). The rest is unchanged: `covs`, `factors`, `seType`, `cluster`, `weights`, `ciWidth`, `maxIter` and `marginStats`. `lower` and `upper` are the marginal effects' limits (the analysis passes its options `meLower` and `meUpper` as them, when `meLowerOn` and `meUpperOn` are on), a number each or `NULL`, and both may be `NULL`.
- **`limreg_rows()`** gains the interval model: $l_i$ = the lower bound or $-\infty$, $u_i$ = the upper bound or $+\infty$, no truncation. Equal bounds make a point.
- **The sample:**
  - `prep_sample()` drops a row when a covariate, factor, cluster variable or weight is missing, or **both** bounds are (ID3, I1-D9);
  - **one missing bound is kept, as an open side;**
  - the bounds are converted with `jmvcore::toNumeric()` in the layer before any row is dropped (CLAUDE.md).
- **The existence rule** (ID5, Section 1):
  - `limreg_levels_open()` drops a level whose rows are all open on the same side;
  - `limreg_existence()` with the corrected objective (ID6);
  - `limreg_interval_boundary()`, the weighted test at $\sigma \to \infty$ for half-line data (the owner's addition 1).
- **The fit for interval data** (ID7):
  - Newton in Olsen's $(\delta, h)$, where the log likelihood is concave, from the midpoint start, or, for half-line data, from the boundary test's probit with $h$ set from $s_c$;
  - then Newton in $(\beta, \ln\sigma)$, which supplies the information;
  - `maxIter = NULL` gives each stage 2,000 steps, as truncated regression's.
- **Returned as for Tobit,** with `summary` the Bound Summary's counts (`group`: `exact`, `interval`, `no_lower`, `no_upper`; `n`, `percent`, `w_percent`) and `fit$boundary` the boundary test's $D$, its relative value, and $s_c$.

#### Options (`intreg.a.yaml`)

| Option | Type | Notes |
|---|---|---|
| `lowerBound` | Variable | "Lower bound": `permitted: [numeric]`, `suggested: [continuous]`, `default: null` |
| `upperBound` | Variable | "Upper bound": the same |
| `covs` | Variables | numeric, `default: null` |
| `factors` | Variables | factor, `default: null` |
| `seType` | List | `oim` (default), `robust`, `cluster`: "Model-based (OIM)", "Robust", "Clustered" |
| `cluster` | Variable | `default: null` |
| `weights` | Variable | probability weights, `permitted: [numeric]`, `default: null` |
| `ci`, `ciWidth` | Bool, Number | "Confidence interval", "Confidence level"; true, 95 (50 to 99.9) |
| `boundSummary` | Bool | "Bound summary", default true (ID9) |
| `scale` | Bool | "Scale (σ)", default true |
| `meXb`, `meYstar`, `meE`, `mePr` | Bool | all false: "Latent mean, E(y*)", "Observed mean, E(y)", "Mean between the limits, E(y \| a < y < b)", "Probability between the limits, Pr(a < y < b)" |
| `meLowerOn`, `meLower` | Bool, Number | "Lower limit"; false, 0 (I1-D2, its names settled at the I1 approval) |
| `meUpperOn`, `meUpper` | Bool, Number | "Upper limit"; false, 1 |
| `meType` | List | `ame` (default), `mem`: "Averaged over the rows (AME)", "At the means (MEM)" |

`weightsSupport: none`; `compilerMode: tame`. Both bound variables are required: `.run()` returns quietly while either is unassigned (CLAUDE.md).

#### User interface (`intreg.u.yaml`)

```
Interval Regression
  -> Lower Bound
  -> Upper Bound
  -> Covariates
  -> Factors
  -> Cluster Variable (Clustered SEs only)
  -> Probability Weights (Robust and Clustered SEs only)
  Standard Errors  (o) Model-based (OIM) ( ) Robust ( ) Clustered
  [x] Confidence interval   Confidence level [95] %      enable: (ci)
  [x] Bound summary
  [x] Scale (σ)
  > Marginal Effects (collapsed)
      [ ] Latent mean, E(y*)
      Limits for the other effects
        [ ] Lower limit  [0]        enable: (meLowerOn)
        [ ] Upper limit  [1]        enable: (meUpperOn)
      [ ] Observed mean, E(y)                            enable: (meLowerOn || meUpperOn)
      [ ] Mean between the limits, E(y | a < y < b)      enable: (meLowerOn || meUpperOn)
      [ ] Probability between the limits, Pr(a < y < b)  enable: (meLowerOn || meUpperOn)
      Evaluated  [Averaged over the rows (AME) v]
```

- The number boxes are labelled "Lower value" and "Upper value", as Tobit's (T4).
- A Label under the bound boxes reads "A missing bound means no bound on that side." Labels stand in where `enable:` cannot work, since it has no effect on a variable box (CLAUDE.md).
- No JavaScript.

#### Results (`intreg.r.yaml`)

**`clearWith`:**
- **on every table:** `lowerBound`, `upperBound`, `covs`, `factors`, `seType`, `cluster`, `weights`;
- **on the tables with intervals:** `ciWidth`;
- **on the marginal-effects tables and the comparison table only:** `meType`, `meLowerOn`, `meLower`, `meUpperOn` and `meUpper`. The limits change no other table.
- **Not in `clearWith`:** `ci`, `boundSummary`, `scale` and the statistic checkboxes.

`{L}` and `{U}` stand for the limits as set, and `{lo}` and `{hi}` for the bound variables' names.

1. **Model Fit:** as Tobit's: N | Log likelihood | AIC | BIC | χ² | df | p | Clusters, with the same footnotes (LR under model-based SEs without weights, Wald otherwise; AIC and BIC blank with weights).
2. **Bound Summary** (`boundSummary`; ID9, I1-D6): Observations | N | % (| Weighted %). Four rows, always:
   - "Exact value (lower = upper)";
   - "Interval (both bounds)";
   - "No lower bound";
   - "No upper bound".

   **Footnote:** "Each row's y* lies between {lo} and {hi}; a missing bound means no bound on that side, and rows with both bounds missing are left out." With weights, the weighted-% footnote as Tobit's.
3. **Coefficients:** Term | Estimate | SE | z | p | CI.
   - **The model footnote** (I1-D5): "y* = xb + e, with e normal, mean 0 and standard deviation σ. Each row's y* is known only to lie between {lo} and {hi} (an exact value when they are equal). The coefficients are effects on y*."
   - The SE footnote, and, *run*, the reference levels and the omitted rows (collinear, or a level left out by `level_open`).
4. **Scale:** as Tobit's.
5. **Marginal effects,** one table per ticked statistic: Term | Effect | SE | z | p | CI.
   - **Titles:** "Marginal Effects on the Latent Mean, E(y*)", "Marginal Effects on the Observed Mean, E(y)", "Marginal Effects on the Mean Between the Limits, E(y | {cond})", "Marginal Effects on the Probability Between the Limits, Pr({cond})". {cond} is "{L} < y < {U}", or "y > {L}" or "y < {U}" with one limit.
   - **Footnotes:**
     - the averaging sentence, as Tobit's;
     - the statistic's own:
       - latent mean: "E(y*) = xb, so these equal the coefficients.";

         *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W10.
       - observed mean: "E(y), where y is y* censored at the limits set under Marginal Effects: below {L} counted as {L}{, above {U} as {U}}.";
       - mean between the limits: "E(y | {cond}), the mean of y* within the limits set under Marginal Effects.";
       - probability: "Pr({cond}), the chance that y* lies within the limits set under Marginal Effects.";
     - **under the last three:** "The limits are those set under Marginal Effects, not the bounds of the data: each row's bounds describe what is known about that row, not a limit on y*.";
     - the SE footnote.
6. **Comparison of Marginal Effects:** as Tobit's. The footnote's middle sentence reads: "The latent mean moves one for one with the coefficient; the other effects respond less, because only part of the distribution lies within the limits you set, and each is in its own units."
7. **Notices,** through the Notice helper.

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W11.

**SE footnotes:** as Tobit's table, with "the normal model with a constant variance" unchanged.

#### Syntax mode

```r
raidermetrics::intreg(
    data = data,
    lowerBound = contrib_lo,
    upperBound = contrib_hi,
    covs = vars(x1, x2),
    factors = f1)
```

With the marginal effects on E(y) at the limits 0 and 15:

```r
raidermetrics::intreg(
    data = data,
    lowerBound = contrib_lo,
    upperBound = contrib_hi,
    covs = vars(x1, x2),
    factors = f1,
    meYstar = TRUE,
    meLowerOn = TRUE,
    meLower = 0,
    meUpperOn = TRUE,
    meUpper = 15)
```

Options at their defaults are left out, as jamovi writes them, so the limits appear only when set, always under their own names (settled at the I1 approval).

#### Rejections and Notices

The wording follows CONVENTIONS 5 and never names other software. The estimator returns codes and data, and the layer writes the text (hard rule 6). I4 fixes the final wording in the headless tests.

| Code | Kind | Draft message |
|---|---|---|
| `bounds_not_numeric` | Rejection | "The lower bound {lo} must be numeric." (or the upper) |
| `bounds_order` | Rejection (ID4) | "In {k} rows the lower bound {lo} is above the upper bound {hi} (the first is row {r}: {lo} = {a}, {hi} = {b}). Check that each variable is in the right box." |
| `level_open` | WARNING (ID5) | "{f} = {l}: all {n} of its rows have no {lower\|upper} bound, so its coefficient would be {minus\|plus} infinity. The level and its {n} rows were left out." |
| `separation_split` | Rejection | "{x} predicts which rows are open perfectly: every row with both bounds or an exact value has {x} = {c0}, and all {n} rows with {x} {above\|below} {c0} have no {lower\|upper} bound. Its coefficient would be infinite, so the model cannot be estimated. Remove {x} from the model." |
| `separation_combination` | Rejection | "A combination of {x1, x2, …} is the same for every row with both bounds or an exact value, and moves {n} rows toward their open side only, so the coefficients would be infinite. Remove one or more of these predictors." |
| `perfect_fit` | Rejection | "The exact values of y* are an exact linear function of the predictors, and every other row's bounds contain it, so σ would be 0 and the model cannot be estimated." |
| `interval_fit` | Rejection (ID5) | "A linear function of the predictors lies within every row's bounds, so the likelihood rises as σ shrinks toward 0 and has no maximum. The bounds are too wide for this sample to estimate the model: more rows, or narrower bounds, are needed." |
| `scale_not_identified` | Rejection (ID5) | "Every row has only a lower or only an upper bound, and these bounds do not vary enough with y* to estimate its spread: the likelihood has no maximum (σ grows without bound). With one bound per row, the bounds must differ from row to row and be informative about y*." |
| `maximum_near_boundary` | Rejection (I1-D8) | "The likelihood has a maximum, but it lies close to the boundary σ → ∞ (σ about {r} times the standard deviation of the bounds), and the estimates did not converge to the required precision after {n} iterations. The bounds carry little information on the spread of y*, so the estimates would be very imprecise." |
| `information_singular` | Rejection | as Tobit's |
| `not_converged` | Rejection | as Tobit's |
| `weights_se_not_allowed` | Rejection | as Tobit's |
| `all_exact` | INFO (I1-D7) | "Every row has an exact value (the lower bound equals the upper), so the coefficients equal ordinary least squares. The standard errors use the maximum likelihood estimate of σ, so they are smaller than OLS's by the factor √((n - k)/n)." |
| `me_limits_none` | INFO (I1-D4) | "Tick Lower limit, Upper limit or both under Marginal Effects to see the effects on E(y), E(y \| a < y < b) and Pr(a < y < b)." (the options `meLowerOn`, `meUpperOn`) |
| `me_limits_order` | WARNING (I1-D3) | "Under Marginal Effects, the lower limit ({L}) must be below the upper limit ({U}), so the effects on E(y), E(y \| a < y < b) and Pr(a < y < b) are not shown." ({L}, {U}: `meLower`, `meUpper`) |
| The coded outcome (for each bound), the unused cluster variable, `few_clusters`, `reference_changed` | INFO, INFO, WARNING, INFO | as Tobit's |
| Shared (`R/layer_common.R`) | | as Tobit's: `rows_dropped` (its count includes the rows with both bounds missing; I1-D9), the weights Notices, `collinear_omitted`, `levels_absent`, `factor_single_level`, the data-level-weights pointer; `cov_not_numeric`, `non_finite`, `no_rows`, `weights_not_numeric`, `too_few_observations`, `cluster_missing`, `too_few_clusters`, `variable_not_found`, `variable_repeated` |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W18, W19.

**The order of the checks:**
1. the options: `weights_se_not_allowed`;
2. the sample: listwise deletion, with rows dropped only when both bounds are missing; then the weights;
3. the bounds: `bounds_not_numeric`, `bounds_order`;
4. `level_open`, repeated until nothing changes; then the design and its collinear terms;
5. the existence program, unless the rank shortcut applies: `separation_split`, `separation_combination`, `perfect_fit`, `interval_fit`;
6. with half-lines only, the boundary test: `scale_not_identified`;
7. the fit: `information_singular`, then `maximum_near_boundary` for half-line data, then `not_converged`;
8. after the fit: `all_exact`; the marginal effects' limits, `me_limits_order` or `me_limits_none`; the model test and the rest as Tobit's.

#### Bracket mode (I1-D13)

- **Options** (`intreg.a.yaml`):

  | Option | Type | Notes |
  |---|---|---|
  | `boundsMode` | List | "Outcome entered as": `bounds` ("Bounds in two variables", the default), `brackets` ("Bracket codes with cut points") |
  | `bracketCode` | Variable | "Bracket code": `permitted: [numeric, factor]`, `default: null` |
  | `cutPoints` | String | "Cut points", comma-separated, `default: ""` |
  | `bracketLowOpen` | Bool | "Lowest bracket has no lower bound", false |
  | `bracketHighOpen` | Bool | "Highest bracket has no upper bound", true |

  In bracket mode `lowerBound` and `upperBound` are ignored, and in bounds mode the bracket options are. `.run()` returns quietly while the mode's required variables are unassigned. `clearWith` on every table adds `boundsMode`, `bracketCode`, `cutPoints`, `bracketLowOpen` and `bracketHighOpen`.
- **The panel:** a ComboBox "Outcome entered as" at the top. Under it, the two bound boxes and the bracket-code box, labelled for their mode, since `enable:` has no effect on a variable box (CLAUDE.md). Then the cut-points TextBox and the two checkboxes, with `enable: (boundsMode:brackets)`.
- **The Brackets table** (`brackets`, visible in bracket mode): Code | Label | Lower | Upper | N | % (| Weighted %), one row per bracket, a blank Lower or Upper for an open end.
  - **Footnote:** "Each level of {code} is a bracket, in the order of the levels: {lowest open sentence}. Check that the order matches the brackets."
  - with weights, the weighted-% footnote.
- **Notices** (wording fixed in I4):
  - `bracket_text_order` (WARNING): "{code} is a text variable. Text levels are sorted alphabetically when data are imported, so the brackets follow that order unless it was changed in the variable's setup. Check the order in the Brackets table.";
  - `cuts_not_numeric`: "The cut points must be numbers separated by commas: '{text}' is not.";
  - `cuts_not_increasing`: "The cut points must increase from left to right: {cuts}.";
  - `cuts_too_few`: "Enter at least two cut points.";
  - `brackets_mismatch`: "{code} has {k} levels ({levels}), but the cut points and open ends give {m} brackets. Each level must be one bracket: codes such as 'don't know' or 'refused' should be set as missing values in the data."
- **Syntax mode:**

  ```r
  raidermetrics::intreg(
      data = data,
      boundsMode = "brackets",
      bracketCode = contrib_band,
      cutPoints = "0, 3, 6, 10, 15",
      bracketLowOpen = TRUE,
      covs = vars(x1, x2),
      factors = f1)
  ```

- **The R equivalent:** the bounds built from the code and the cut points in two lines, then the same block as bounds mode:

  ```r
  cuts <- c(0, 3, 6, 10, 15); j <- as.integer(factor(data$contrib_band))
  lo <- c(NA, cuts)[j]; hi <- c(cuts, NA)[j]
  ```

  (both ends open: $m + 1$ brackets; the README gives the other open-end cases.)
- **The README and NEWS:** bracket mode with its example, the order of text levels, and the advice on "don't know" codes.

#### R equivalent (CONVENTIONS 6.4; ID10)

In the README, between `r-equivalent-intreg` markers, under "Using the syntax in R" ("Interval regression in R"):
- **the fit:** `survival::survreg(Surv(lo, hi, type = "interval2") ~ ..., dist = "gaussian")` at `survreg.control(rel.tolerance = 1e-12)`; the model-based variance is `vcov()`;
- **robust and clustered SEs computed by hand.** The score in $(\beta, \ln\sigma)$ comes from Section 1's analytic formulas for each row's interval or point (a few lines), then the sandwich with $n/(n-1)$ or $G/(G-1)$. The block says why: survreg's `robust = TRUE` and `cluster()` give wrong variances for rows with both bounds (Section 10);
- **the marginal effects** at fixed limits, by the same base R as Tobit's block, with the limits in variables named `me_lower` and `me_upper` (never `lower` and `upper`, which would read as the bounds; settled at the I1 approval).

Test I-9 runs the block for the five SE and weight cases on the bands and checks every table.

#### README notes (release step 1 of 0.10.0)

A section "Interval Regression", in the style of "Tobit and Truncated Regression":
- **what interval data are:** survey bands; exact values among them; open bands;
- **the two bound variables,** a missing bound meaning no bound, and the messages for bounds in the wrong order;
- **the Bound Summary;**
- **existence:**
  - $\sigma \to 0$ (one plane inside every row's bounds);
  - $\sigma \to \infty$ (half-lines only, bounds that carry no information on the scale);
  - open levels and separation;
  - what Stata's `intreg` and R's survreg do instead;
- **the marginal effects:** at fixed limits only, set under Marginal Effects (`meLowerOn`, `meLower`, `meUpperOn`, `meUpper` in syntax mode), with why per-row limits are not offered (Stata's `atmeans` uses row 1's limits; Section 10);
- **the teaching note** (ID13, with the owner's additions 2): a table of interval regression on the bands, OLS on the band midpoints (0 and 15 for the open bands) and OLS on the exact `contrib_pct` (x1, x2, the levels and their SEs, from I0's finding 9), and three sentences:
  - "OLS on the midpoints gives nearly the same slopes as OLS on the exact values, so banding the interior costs little. The difference from interval regression comes from the open bands: counting 'no contribution' as 0 and 'at the limit' as 15 treats 38% of the rows as known values, when they are only known to lie beyond them.";
  - "Data made only of half-lines, each row known only to lie above or below one value that differs from row to row, is the current status design, in economics single-bounded contingent valuation ('would you pay $X?'); the module fits it, because varying bounds identify σ, and rejects data whose bounds do not.";
- **known behaviors** (CONVENTIONS 2.3):
  - Stata's silent drop of rows with both bounds missing;
  - its r(459) message on half-line data with a common bound;
  - its "converged" on separations;
  - survreg's sandwich for interval-censored rows;
  - z statistics, as `intreg` reports;
- **the R equivalent block;**
- the version, the analysis count (ten) and the validation figures, at the release.

#### Settled in I4 (the jamovi layer, 2026-11-09)

What I4 fixed where this section left a choice, and what building the layer showed. Section 6, "I4 result", has the evidence.
- **The panel:** the ComboBox "Outcome entered as" sits above the variable boxes. The three outcome boxes are labelled "Lower Bound (Bounds in two variables)", "Upper Bound (Bounds in two variables)" and "Bracket Code (Bracket codes with cut points)", after the mode each serves. The Label "A missing bound means no bound on that side." follows the variable boxes. A Label "Brackets" holds the cut-points TextBox (`width: large`) and the two checkboxes, each with `enable: (boundsMode:brackets)`. The margins' limits sit under a Label "Limits for the other effects", between Latent mean and the three statistics that need them.
- **The Brackets table** comes between Model Fit and the Bound Summary. Its rows are made in `.init()` from the cut points and open ends, which are options. **Its Label column shows a label only where it differs from its code:** jamovi imports an integer column as a Nominal integer whose levels are its codes, and a column repeating the codes says nothing. Its footnote: "Each value of {code} is one bracket, taken in increasing order of the codes, or for a text variable in the order of its levels, so that the first is the lowest bracket. {A blank Lower or Upper means no bound on that side.} Check that the order matches the brackets." (the middle sentence only with an open end).
- **The Bound Summary's footnote in bracket mode:** "Each row's y* lies within its bracket of {code}; rows with the code missing are left out." **The model footnote in bracket mode:** "… Each row's y* is known only to lie within the bracket that its value of {code} gives. …"
- **Notices added** (CLAUDE.md, "YAML": a variable box cannot be disabled, so an unused one gets a Notice), INFO:
  - in bracket mode, a variable in Lower Bound or Upper Bound: "{lo} is in the Lower Bound box but is not used, because the outcome is entered as bracket codes. Choose Bounds in two variables to use it." (and the Upper Bound and both-boxes forms);
  - in bounds mode, a variable in Bracket Code: "{code} is in the Bracket Code box but is not used, because the outcome is entered as bounds in two variables. Choose Bracket codes with cut points to use it.";
  - the coded outcome, for each bound: "{v} is set to Nominal or Ordinal in jamovi, so its numeric codes were used as the lower bound." (the upper bound, or both bounds). A bracket code is never converted: its levels are the brackets.
- **Separation without anchoring rows.** With half-lines only, no row holds a split covariate at one value, so the program's direction has a threshold instead. `limreg_existence()` now reports it (`value`, the point where x'd changes sign) and `anchored = FALSE` (TRUE for Tobit, whose step 0 guarantees a point, so Tobit's messages are unchanged). The messages then drop the anchoring clause: "{x} predicts which rows are open perfectly: all {n} rows with {x} below {c} have no lower bound and all {m} rows with {x} above {c} have no upper bound. …" and "A combination of {x1, x2} moves {n} rows toward their open side only, so the coefficients would be infinite. …". Before the fix the message would have read "{x} = NA".
- **`not_converged`, the singular kind,** reads "… This usually means that some predictors nearly predict which rows are open, or are nearly collinear." (Tobit's says "censoring"); the other kind is Tobit's. **An omitted open level's footnote:** "Omitted: every row at this level is open on the same side (no lower bound, or no upper bound), so its coefficient would be infinite. The level and its rows were left out." **`reference_changed`** after `level_open`: "The first level of {f} was left out because none of its rows has a lower bound (an upper bound), so {l} is the reference level."
- **Few clusters** (the owner, I4 prompt): the module's existing behavior, as the other analyses have it: the `few_clusters` WARNING, and with the clustered variance's rank below the number of coefficients the Wald test blank with `wald_unavailable_rank`'s footnote (I2's `ed_fewcl`: 3 clusters, rank 2 against 5 coefficients).
- **Messages no data reach through the layer** are tested through a mocked estimator, as the count analyses do: `bounds_not_numeric`, `cov_not_numeric` and `weights_not_numeric` (jmvcore's `permitted: numeric` refuses a text variable before `.run()`), `variable_not_found` and `variable_repeated`. `maximum_near_boundary`, `information_singular` and the step-limited `not_converged` are reached by calling the real estimator with a step limit (`maxIter`), and `ll0_not_converged` by a mocked intercept-only Newton; no test hook ships in the module.

---

## 4. Validation pipeline (`validation/`)

This section follows CONVENTIONS 7. Script numbers continue from 56.

| Script | Purpose |
|---|---|
| `validation/exploration/t0_*` | Done (T0, 2026-11-08). Exploratory; write only to the folder named by `T0_OUT` |
| `56_simulate_tobit.R` | The simulated data of "Simulated data", below: `validation/data/sim_tobit.{csv,dta}` and `sim_truncated.{csv,dta}`, and the bundled `data/sim_tobit.omv` and `data/sim_truncated.omv` (recorded in `bundled_data_SHA256SUMS`) |
| `57_stata_tobit_edge.do` | The existence and edge cases of Section 1, by `tobit` and `truncreg` (behavior), and by an `ml` evaluator for every case whose estimate exists |
| `57a_stata_tobit_ml.do` | The evaluator `limml`: the general log likelihood of Section 1, its score and information (`lf2`), for any positive weights; run by 57 and 58 |
| `57b_r_tobit_edge.R` | The R references for the edge cases, with the LP classification |
| `58_stata_tobit_reference.do` | The Stata references: `tobit` and `truncreg`, each polished by `limml`; the margins in Mata from the analytic formulas |
| `59_r_tobit_reference.R` | The R references from a hand-written likelihood (`limreg_r_lib.R`, sharing no code with the package or `limml`) |
| `60_compare_tobit_references.R` | Stata against R under the decision rule |
| `61_coverage_mc_tobit.R` | The Monte Carlo, in parallel (`validation/mc_parallel.R`) |
| `validation/exploration/t3b_truncated_exact.R` | The verification of the exact existence check on 12,000 new samples in 12 designs, and five likelihood profiles (after the owner's T3 approval; Section 6, "T3 result"); writes only to the folder named by `T3_OUT` |
| `validation/exploration/t3_truncated_existence.R` | T3's calibration of the after-fit existence rule against an exact condition, on T0's design B samples (Section 6, "T3 result"); writes only to the folder named by `T3_OUT` |
| `limreg_r_lib.R` | The R reference's general likelihood (Section 1), score, information, Newton, variances, the four statistics with their Jacobians, and the existence LP (lpSolve). Validation-only; it shares no code with the package or with `limml`. Shared by 56, 57b, 59 and 61 |

**The R validation library:** censReg and truncreg are pinned since T0 (above, "Sources"); `survival` is R's own. **Where the outputs go:** as in the count analyses. With `RAIDERMETRICS_REF_DIR` set, every output of scripts 56 to 61 goes to that folder, and the do-files stop while their reference output exists. Rerunning the pipeline: "Rerunning the pipeline (T6)", below.

### Notes on references (from T0)

- **`truncreg` stops short of the maximum.** At the 1e-14 tolerances its $\ell$ equals the maximum within $1.7 \times 10^{-15}$, but its intercept is $1.7 \times 10^{-6}$ (relative) from it. With two limits it ends r(430) after 300 iterations at the maximum; at its default tolerance it converges in 4 iterations, and its intercept is $3.1 \times 10^{-5}$ off [cmp: tr_left, tr_two, tr_two_default]. **So the Stata references for truncated regression are polished by an `ml` evaluator**, as the count analyses' `cntml` polishes `nbreg`.
- **`truncreg` fails on an existing maximum** (`y_texp`, r(430) at the maximum's $\ell$): the edge references come from the evaluator.
- **`margins`' numerical derivatives** are off by up to $8.2 \times 10^{-4}$ in the variances of the margins of `e()` under weights, and $1.05 \times 10^{-4}$ in the continuous AMEs of `pr()` (Section 1). **So the Stata references for margins are computed in Mata** from the analytic statistics and Jacobians of Section 1, at the polished estimates. `margins` is recorded as behavior, and its estimates must agree with Mata's wherever T0 found them accurate (`xb`, the averages and discrete changes, the continuous AMEs of `ystar` and `e`).
- **`tobit` (via `gsem`) converges tightly:** within $1.9 \times 10^{-11}$ of the maximum at its default tolerance and within $1.4 \times 10^{-15}$ at 1e-14 [cmp: t_left_default, t_left]. It needs no polishing, but `limml` is run on it as a check.
- **With limits in variables, no MEM reference is taken from `atmeans`** (TD3).
- **Found in T2:**
  - **`truncreg` ends r(430) at the tight tolerances in every one-limit case** of the grid (300 iterations, "backed up"), with `e(b)` posted 2.7 × 10⁻⁷ to 5.6 × 10⁻⁷ (relative) from the maximum; the two-limit cases converge, 2.8 × 10⁻⁶ short. `limml` reaches the maximum from its estimates with no Newton step needed (standardized gradient at most 3.3 × 10⁻¹¹) [60_tobit_behavior.csv].
  - **`tobit` reaches the maximum** in every grid case: its `e(b)`, in limml's parameterization, within 1.9 × 10⁻¹¹ of the polished $b$.
  - **Stata's `margins` command** on the commands' own fits differs from the analytic margins by up to 1.3 × 10⁻⁵ (the MEM of `pr()`), reported in `60_tobit_behavior.csv` and never judged.
  - **AIC and BIC count the free parameters, `e(rank)` = k + 1,** not `colsof(e(b))`, which counts the base level's column (script 58's first draft did; the comparison caught it).
  - **`limml`'s scale parameter is the free parameter `/lnsigma`** (`_b[/lnsigma]`), and its `e(b)` keeps the base level `1b.f1` with 0.

### The evaluator `limml` (`57a_stata_tobit_ml.do`)

A Stata `ml` evaluator, `lf2`, with two equations: the linear predictor and `/lnsigma`.
- **Section 1's general log likelihood, score and observed information.** Each row's observation and truncation intervals come from four variables, missing meaning infinite.
- **The stable $\log P$:** upper-tail probabilities when both bounds are above the mean.
- **Polishing:** `ml maximize` at the 1e-14 tolerances, then up to five plain Newton steps until the standardized gradient is below $10^{-10}$, as `cntml` does. `ml`'s own r(430) is accepted and recorded when the gradient test passes.

**How scripts 57 and 58 use it:**
- **Script 58:**
  - each fit runs `tobit` or `truncreg` at the tight tolerances (r(430) accepted when `e(b)` was posted), then `limml` from its estimates, transformed to $\ln\sigma$;
  - the two $\ell$ must agree within $10^{-10}$ relative;
  - the polished $b$ and the evaluator's variance (OIM, robust or clustered, with `iterate(0)`) are the references;
  - **the margins are computed in Mata** from the polished $b$ and $\hat V$ by Section 1's formulas and analytic Jacobians;
  - `margins` is run and recorded as behavior, and must agree with Mata's where T0 found it accurate (Section 1, "Marginal effects").
- **Script 57:** wherever a command fails to reach the maximum (its $\ell$ below `limml`'s by more than $10^{-10}$ relative, or a missing SE), `limml`'s result is the judged reference; the command's own result is recorded as behavior.

### The reference grid (`58`, `59`)

- **Tobit, on `sim_tobit`'s `contrib_pct`:**
  - two limits (0, 15) × model-based, robust, clustered, weighted robust and weighted clustered;
  - the lower limit only (0) and the upper limit only (15), model-based (the other end's values then count as uncensored; a valid fit, used as a reference).
- **Truncated, on `sim_truncated`'s `assets_k`:**
  - the lower limit 250 × the same five SE cases;
  - **two limits (250, 700): only the rows of `sim_truncated` with `assets_k` between 250 and 700, a doubly truncated sample,** model-based and robust. The sample, truncated below at 250 by construction, restricted to the rows below 700, is exactly a sample truncated to (250, 700): the rows at or above 700 are left out, as a truncated sample leaves them out. (T2: the largest `assets_k` is 872, so T1's 1000 would have dropped no row and the upper limit would have bound nothing.)
- **Quantities, for each fit:**
  - $b$ and $\hat V$ in $(\beta, \ln\sigma)$, and $\sigma$ with its delta-method SE;
  - $\ell$, $\ell_0$ (the intercept-only model, $\sigma$ re-estimated), the model test (LR or Wald, as the module shows it);
  - AIC and BIC (unweighted);
  - the censoring counts (Tobit) or the outcome summary (truncated);
  - **every statistic as AMEs and MEMs with their $\hat V$:** four for Tobit, three for truncated regression; and the average predictions.
- **Stata files:** `validation/reference/stata_limreg_{tobit,truncated}.dta`, long form as in the other analyses. **R files:** `validation/reference/r_limreg_<model>_<case>.rds`.
- **Convergence:** every reference converged below $10^{-8}$ relative (CONVENTIONS 3), shown by the standardized gradient (every element below $10^{-10}$).

### Edge cases (`57`, `57b`)

On `sim_tobit` and `sim_truncated`. Each is a deterministic function of the data and the row order unless marked, recorded with its count and sum so that the tests can confirm their copy is Stata's.
- **Tobit existence** (Section 1):
  - f_lim: level 4 = the first 40 rows at 0 (the WARNING, then the fit without them);
  - f_lim_up: the same at 15;
  - f_rare: f_lim plus one uncensored row (finite);
  - x_cint: $e^{x_2}$ on the rows at 0, 0 elsewhere (`separation_split`);
  - comb: $x_a - x_b = e^{x_2}$ on the rows at 0 (`separation_combination`);
  - x_cpos (finite);
  - y_pf: the design's latent mean exactly, censored at 0 and 15, with no error (`perfect_fit`);
  - y_allc (every row at 0) and y_both (every row at 0 or 15; `no_uncensored`).
- **Truncated existence:**
  - intercept-only draws above 250: lognormal (CV of $y - 250$ above 1) and exponential (below 1), drawn by script 57 with Stata seed 48261028, in that order;
  - y_tbeta: a U-shaped draw on (250, 1000), drawn next from the same stream (no maximum);
  - the full model on a lognormal outcome (`truncated_no_maximum`);
  - y_lr, drawn (last, from the same stream) from N(250 + 200 x1, 50²) truncated below at 250: the full model has a maximum and the intercept-only model none (CV of $y - 250$ = 1.27; the blank LR test, T1-D10).
- **Limits:**
  - no limit set; limits in the wrong order and equal;
  - a Tobit value below the lower limit (`dep_beyond_limit`);
  - no row at a limit (the `no_censored` Notice; the coefficients equal OLS, the SEs OLS's times $\sqrt{(n-k)/n}$);
  - limits outside the data;
  - truncated rows at and beyond a limit (`dep_beyond_truncation`).
- **Heavy truncation:**
  - the rows above the 301st and the 61st largest `assets_k` (300 and 60 rows, about the 85th and 97th percentiles), truncated there; ranks rather than percentiles, so that Stata and R pick the same value (both fitted; the second is expected to give `heavy_truncation`, which T3 confirms).
  - **T3: it does not.** The fit on the 60 rows puts 40.4% of the population within the limit, and the fit on the 300 rows 18.8%, so neither gives the WARNING (it needs under 10%). With so few rows from the tail, $\hat\sigma$ (95.7) is far below the true 150. Test 4 asserts both, and shows the WARNING on a constructed sample instead (Section 6, "T3 result"). Click-through item 11's sample is generated by the suite at run time from R seed 50961027 (Section 0, "Settled at the T3 approval", point 1; Section 7).
- **The rest:**
  - collinearity;
  - x1 missing in 25 rows;
  - missing, zero and negative weights;
  - few clusters (3, 5, 6);
  - no predictors;
  - an ordered factor;
  - names with spaces and accents.

### Simulated data (`56_simulate_tobit.R`; designed in T0, settled in T1-D7, generated in T2)

**Two data sets, both on the x1, x2, f1, cluster_id and w of `sim_ols_pw`,** unchanged and in the same row order (2,000 rows, 40 clusters), as the other simulated data use them.

1. **`sim_tobit`: 401(k) contributions, censored at both ends.**
   - `contrib_pct`, "Employee 401(k) contribution, percent of salary (simulated)": 0 for employees who do not contribute, and at most the plan's limit of 15% of salary.
   - The latent rate is $y^* = a + 2.0\,x_1 - 1.6\,x_2 + 1.2\,\text{Middle} + 2.4\,\text{High} + \sigma\varepsilon$, four times the slopes of the earlier simulated data, with $\varepsilon = 0.5a_g + \sqrt{0.75}\,u$ as in T0. Each row is normal, and clustered SEs matter.
   - $a$ and $\sigma$ are solved before any draw so that about 25% of the rows are at 0 and 10% at 15, on average over the draws.
   - `contrib_pct` = min(max($y^*$, 0), 15), **not rounded** (T1-D7): rounding would group the uncensored values, which Tobit ignores.
   - **Generated now and unused until the I phases,** so that the bundled file need not change later (as `late_payments_zi` was in COUNT_SPEC): `contrib_lo` and `contrib_hi`, the contribution in survey bands {0}, (0, 3], (3, 6], (6, 10], (10, 15) and {15}. Each row's lower and upper bound, the lower missing at 0 and the upper missing at 15.
2. **`sim_truncated`: an advisory firm's clients, truncated by an asset minimum.**
   - `assets_k`, "Investable assets of the firm's clients, in thousands of dollars (simulated)": the firm takes only clients with at least $250,000. So the sample is truncated below at 250.
   - The latent assets are $y^* = c + 60\,x_1 - 48\,x_2 + 36\,\text{Middle} + 72\,\text{High} + \tau u$, with $c$ and $\tau$ solved so that about 35% of the latent population falls below 250 (65% kept, far from the heavy truncation where the maximum can fail) and $\tau \approx 150$.
   - Each row's value is drawn from the truncated normal by the inverse CDF of one uniform. The sample then follows the truncated regression model exactly, with the fixed design, as T0's `yt` does.
   - **Two files** (T1-D7), since the stories differ. One file with both outcomes would need a story in which the same 2,000 people are both employees and the firm's clients.
3. **Columns of both files:** the outcome (Continuous); x1, x2, f1 (Nominal, its labels), cluster_id and w. Written with jmvReadWrite, read back, their measure types checked, and the MD5 of `data/sim_ols.omv` checked unchanged, as script 44 does. The Data Library entries: "Simulated 401(k) contributions" and "Simulated advisory clients".

**Draw order** from `set.seed(seed)`: $a_g$ (one per cluster), then $u$ (the 401(k) errors), then the truncated uniforms, each in row order. The truncated draws use `qnorm()` of the uniforms, so they depend on nothing but the seed.

**The seed rule** (as script 44's):
- the first seed from **49261027** upward (at most 49261100) at which every coefficient of the Tobit fit of `contrib_pct`, and of the truncated fit of `assets_k`, lies within 2 SD of its design mean, and at which the shares at 0 and 15 lie within 20% to 30% and 7% to 13%;
- the design means and SDs come from 300 redraws with seeds **49361027 + r**, and the empirical mean check from 20,000 redraws with seeds **49761027 + r**.

### Seed blocks

| Block | Use |
|---|---|
| Stata 48261027 | T0's exploration data (`t0_stata_tobit.do`; used) |
| R 48361027 + 1000(k − 1) + r, k ≤ 10, r ≤ 500 | T0's Monte Carlo (`t0_r_mc.R`; used: 48361028 to 48370527) |
| Stata 48261028 | script 57's draws: t_ln, t_gam, t_beta and y_lr's uniform, in that order (used) |
| Stata 48261029 to 48261099 | later Stata draws of this analysis, if any |
| R 49261027 to 49261100 | the simulated data's seed search (script 56) |
| R 49361027 + r, r ≤ 300 | its redraws |
| R 49761027 + r, r ≤ 20,000 | its empirical mean check (49761028 to 49781027) |
| R 50261027 + r, r ≤ 500 | the Monte Carlo (script 61), design A (Tobit) |
| R 50361027 + r, 50461027 + r, r ≤ 500 | design A's null covariates (cluster level, row level) |
| R 50761027 + r, r ≤ 500 | design B (truncated) |
| R 50961027 | `test-limreg-edge.R`'s heavy-truncation sample (one draw; T3), also click-through item 11's data (Section 0, "Settled at the T3 approval") |
| R 51061027 + 1000(k − 1) + r, k ≤ 12, r ≤ 1,000 | `t3b_truncated_exact.R`'s samples (51061028 to 51073027; used) |
| R 51261027 | `i0_r_data.R`'s exploration data (one draw; used) |
| R 51361027 + 1000(k − 1) + r, k ≤ 12, r ≤ 1,000 | `i0_r_existence.R`'s samples (51361028 to 51373027; used) |
| R 51461027 + r, 51561027 + r, 51661027 + r, r ≤ 500 | `i0_r_mc.R`'s designs A, B and C (used) |
| R 51761027 to 51761100 | script 62's seed search (I1) |
| R 51861027 + r, r ≤ 300 | its redraws |
| R 52061027 | script 62's edge cases (one stream) |
| R 52161027 + r, 52261027 + r, 52361027 + r, r ≤ 500 | script 67's designs A, C and D |
| R 52461027 + 1000(k − 1) + r, k ≤ 5, r ≤ 1,000 | I3's weighted designs (k 1 to 4: designs 4, 6, 7 and 12 with weights; k 5: the sign-changing design); I0's 12,000 samples keep their seeds |
| R 52561027, 52561028, 52561029 | click-through items 11, 12 and 13's generated data |
| R 52661027, 52661028, 52661029 | I4's headless tests: current status data with no intercept-only maximum (`ll0_no_maximum`), half-line data split by x1 (`separation_split` and `separation_combination` without anchoring rows), and the near-collinear x3 (`information_singular`) |
| R 52761027 to 53061026 | later interval-regression draws (closed at 53061026 by the owner on 2026-11-10, at the P0 approval of PANEL_SPEC.md, whose blocks start at 53061027) |

**No overlap:** the largest seeds in use before T0 were R 47561027 + 1000 (script 55's random problems, 47562027) and Stata 47261027 (COUNT_SPEC Section 4, "Seed blocks"). A search on 2026-11-08 of `validation/`, `tests/`, `uitest/` and `R/` for 8-digit numbers from 47000000 up found only those blocks, script 54's 47461027 + r, a constant (48275182, inside $-2.934827518208$) and fragments of a SHA-256 (49458058, 52539814). T0's blocks start above them, and every block in the table is disjoint from the others.

### Monte Carlo (`61_coverage_mc_tobit.R`)

500 replications per design, split across workers by `mc_run()` (CLAUDE.md, "Monte Carlo in parallel"): per-replication seeds and outputs in replication order, so the indicator files are byte-identical whatever the number of workers.
- **The pass condition:** the package and the R reference must agree on every confidence-interval indicator and every Wald and LR statistic (CONVENTIONS 7); nominal coverage is reported, not required.
- **Design A (Tobit):** `sim_tobit`'s generator with fresh draws (seed 50261027 + r), limits 0 and 15:
  - model-based, robust, clustered and weighted clustered SEs;
  - a null covariate at the cluster level ($c_g$ + noise, seed 50361027 + r) and one at the row level (seed 50461027 + r), each added alone, with the Wald test of its zero coefficient by both implementations and its 5% rejection rate reported;
  - **indicators:** every coefficient, $\ln\sigma$, and the AMEs and MEMs of the four statistics. The AME's target is the sample AME at the true parameters given that replication's design (weighted in the weighted fits).
- **Design B (truncated):** `sim_truncated`'s generator (seed 50761027 + r), truncated below at 250:
  - model-based, robust and clustered SEs;
  - indicators for the coefficients, $\ln\sigma$, and the three statistics' AMEs;
  - the rate of `heavy_truncation` and `truncated_no_maximum` reported (expected 0 at 65% kept; T1-D5).

### Rerunning the pipeline (T6)

The fresh-clone gate (T6, 2026-11-08 and 2026-11-09) reran scripts 56 to 61 from a clone at `8db7d55`, one at a time, with `RAIDERMETRICS_REF_DIR` set to an empty scratch folder outside the clone, and reproduced every output. What it established for the next rerun, as COUNT_SPEC's "Rerunning the pipeline (C6)" and "(Z6)" did for the count analyses:

- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` set, every output of scripts 56 to 61 goes to that folder, the do-files' `log using` logs included, and every tracked file is left untouched: the clone's `git status` was clean after every script. Scripts 57, 57b, 58 and 59 stop while their reference outputs exist, so the folder starts empty.
- **The run order:** 56, 57, 57b, 58, 59, 60, 61.
  - `57a_stata_tobit_ml.do` is not run on its own: it defines the evaluator `limml` and writes nothing, and 57 and 58 run it.
  - The exploration scripts (`validation/exploration/t0_*`, `t3_truncated_existence.R`, `t3b_truncated_exact.R`) are not pipeline steps and are not rerun.
  - 61 runs pinned, with CLAUDE.md's Rterm command and `--file=validation/61_coverage_mc_tobit.R` (8 workers by default); the others with `Rscript.exe` or, for the do-files, Stata in batch mode.
- **What each script reads.**
  - **57, 57b, 58 and 59** read script 56's `sim_tobit.dta` and `sim_truncated.dta` from the folder `RAIDERMETRICS_REF_DIR` names: the rerun's own.
  - **57b** also reads 57's `stata_limreg_edge_behavior.dta` from that folder, whose codes it must match. It stops on any disagreement, so a run that completes means every case agrees.
  - **60** reads the reference files of 57, 57b, 58 and 59 from that folder.
  - **61** reads `validation/data/sim_ols_pw.csv`, always the committed copy, draws its own samples, and loads the package from the clone (`pkgload::load_all()`).
  - The R scripts load their packages from the validation library (`RM_VALIDATION_LIB`; CLAUDE.md, "Environment"). The do-files use no user-written command.
- **The comparisons.** Byte identity by SHA-256 where the output is deterministic; the `.dta` files value by value; the Monte Carlo indicators exactly.
- **Byte-identical: 27 files.**
  - 56's `sim_tobit.csv` and `sim_truncated.csv`;
  - 57b's `r_limreg_edge.rds` (which matches `SHA256SUMS`) and `57b_r_tobit_edge.csv`;
  - 59's 14 `r_limreg_<model>_<case>.rds` (each matching `SHA256SUMS`) and `59_r_tobit_crosscheck.csv`;
  - 60's four CSVs (`60_compare_tobit_grid.csv`, `60_compare_tobit_edge.csv`, `60_tobit_edge_table.csv`, `60_tobit_behavior.csv`);
  - 61's four CSVs (`61_coverage_mc_tobit_{indicators,stats,summary,failures}.csv`), so the 103,000 indicators and 7,500 statistics agree exactly.
- **Expected differences,** in the other nine files:
  - **56's `sim_tobit.dta` and `sim_truncated.dta`** (written by haven): every value and attribute identical; the bytes that differ all lie in the header timestamp (offsets 120 to 136, `dd Mon yyyy hh:mm`): its time, and its day too when the rerun falls on another day than the committed file was written. At T6, the same day, 4 bytes differed (offsets 132 to 136); in release step 1 of 0.10.0 and at I6, a day later, 4 bytes (offsets 121, 133, 135 and 136).
  - **56's `sim_tobit.omv` and `sim_truncated.omv`**, against `data/`: 5 members each, every member's content and CRC identical; the bytes that differ all lie in the 10 DOS time and date fields (5 local headers, 5 central-directory entries). On the day the committed file was written only the two-byte time fields differ (20 bytes at T6); on a later day the date fields' day bits too (30 bytes in release step 1 of 0.10.0 and at I6: 20 time bytes and one byte of each date field).
  - **The `.dta` files written by Stata** differ in bytes Stata does not initialize: the header timestamp, and the bytes after the terminating null in the varnames, formats, value-label-names and variable-labels fields and after the sortlist's terminating 0 (both sortlists empty).
    - **58's `stata_limreg_tobit.dta`** (3,305 rows) and **`stata_limreg_truncated.dta`** (2,766 rows): every value and label identical, 0 differing bytes in the data section; 910 and 955 differing bytes in the header area.
    - **57's `stata_limreg_edge_behavior.dta`** (15,388 rows): every value, string and label identical outside the 119 run-time rows (quantity `seconds`), of which 117 differed in `value`. Of its 2,763 differing bytes, 4 are the timestamp, 386, 1,240 and 338 the padding of the varnames, value-label-names and variable-labels fields, 4 the sortlist's, and 791 data bytes, all in `value` of `seconds` rows.
  - **The `log using` logs of 57 and 58** (1,244 and 5,256 lines): 9 and 13 lines differ, all paths and the reference folder, the date and time, and the Done line. Neither has an `r(###);` line.
- **The Stata batch logs** (`<file>.log` in the clone's root) were scanned as CONVENTIONS 7 describes and deleted: neither the serial number nor a banner line in any other file, revision, commit message or identity.
- **The loaded-namespace check** passed in every R script.
- **Run times on this machine,** one script at a time:

  | Script | The repository (T2 Stage B; 61 at T5) | T6 (fresh clone) |
  |---|---|---|
  | 56 | 27.3 s | 36.6 s |
  | 57 | 314.7 s | 331.8 s |
  | 57b | 3.7 s | 4.2 s |
  | 58 | 175.5 s | 178.5 s |
  | 59 | 5.8 s | 6.7 s |
  | 60 | 3.3 s | 3.3 s |
  | 61, pinned | 103.3 s | 141.2 s |
  | `test_local()`, pinned | 20.2 min (release step 1) | 23.0 min |

  The cause of the longer times in the clone is not known.

### Rerunning the pipeline before the 0.10.0 gate (release step 1, 2026-11-09)

The I phases changed what 56 to 61 run on: `limreg_r_lib.R` gained the interval rows and the boundary test (I2), and the package's existence program its corrected objective and the separation data (I3, I4). So the 0.10.0 gate reruns both pipelines. Before it, release step 1 reran all 14 scripts from the main clone at the release commit's parent, one at a time, into an empty scratch folder named by `RAIDERMETRICS_REF_DIR`, with the main validation library:

- **The run order:** 56, 57, 57b, 58, 59, 60, 61, then 62, 63, 63b, 64, 65, 66, 67. 61 and 67 run pinned (CLAUDE.md's Rterm command, 8 workers by default); the do-files in Stata batch mode; the rest with `Rscript.exe`. The exploration scripts (`t0_*`, `t3*`, `i0_*`, `i3_interval_existence.R`) are not pipeline steps.
- **What 62 to 67 read,** besides what the section above gives for 56 to 61:
  - **62** reads `validation/data/sim_ols_pw.csv`, always the committed copy;
  - **63 and 63b** read 62's `sim_interval_edge.dta` from the scratch folder; 63b also reads 63's `stata_limreg_interval_edge.dta`, whose codes it must match (it stops on any disagreement);
  - **64 and 65** read 62's `sim_interval.dta` from the scratch folder and `validation/data/sim_tobit.dta`, always the committed copy;
  - **66** reads the reference files of 63, 63b, 64 and 65 from the scratch folder;
  - **67** reads `validation/data/sim_ols_pw.csv` and loads the package from the clone.
- **The pass counts,** every one as before: 56's read-back 42 of 42; 57b's classification 18 of 18 (it stops otherwise; no count printed); 60's grid 4,017 of 4,017 and edge cases 637 of 637 (reported: the command 130 of 130); 61's 103,000 indicators (0 disagree) and 7,500 statistics (0 outside the rule), 0 failed fits; 62's read-back 8 of 8; 63b's classification 24 of 24; 66's grid 6,048 of 6,048 and judged edge cases 358 of 358 (reported: 136 of 141, the 5 others `ed_fewcl`'s SEs, as in I2); 67's 84,000 indicators (0 disagree), 3,000 statistics (0 outside the rule) and 500 design D codes (0 disagree), 0 failed fits. Every R script's namespace check passed; no tracked file was written.
- **Byte-identical: 53 files.** The 27 of the section above (56 to 61), and 26 more:
  - 62's `sim_interval.csv` and `sim_interval_edge.csv`;
  - 63b's `r_limreg_interval_edge.rds` (matching `SHA256SUMS`) and `63b_r_interval_edge.csv`;
  - 65's 12 `r_limreg_interval_<data>_<case>.rds` (each matching `SHA256SUMS`) and `65_r_interval_crosscheck.csv`;
  - 66's four CSVs (`66_compare_interval_grid.csv`, `66_compare_interval_edge.csv`, `66_interval_edge_table.csv`, `66_interval_behavior.csv`);
  - 67's five CSVs (`67_coverage_mc_interval_{indicators,stats,rule,summary,failures}.csv`).
- **Equal in value, not in bytes: 15 files.** The nine of the section above, and six more:
  - **62's `sim_interval.dta` and `sim_interval_edge.dta`** (haven): every value and attribute identical; 3 bytes differ, offsets 133, 135 and 136, the header timestamp's time (here and at I6; the committed files were written the same day, so the day did not differ. A rerun on another day differs in the day too, as for 56's files above);
  - **63's `stata_limreg_interval_edge.dta`** (2,474 rows) and **64's `stata_limreg_interval.dta`** (7,964 rows): every value, string and label identical, 0 differing bytes in the data section; 290 and 1,028 differing bytes before it (the header's timestamp and uninitialized padding);
  - **the `log using` logs of 63 and 64** (1,682 and 1,663 lines): 10 and 12 lines differ, all paths and the reference folder, the date and time, and the Done line; no `r(###);` line.
  - **The counts of differing header bytes vary from run to run.** For 58's `stata_limreg_tobit.dta` and `stata_limreg_truncated.dta`, before the `<data>` tag: 910 and 955 at T6, 791 and 847 in this rerun, 1,618 and 1,630 at I6. What does not vary: 0 differing bytes from the `<data>` tag on, and every value equal. For 57's `stata_limreg_edge_behavior.dta` that means every value equal outside the 119 `seconds` rows, whose `value` bytes differ from `<data>` on (791 bytes at T6, 797 in this rerun, 791 at I6; 118 cells differed in this rerun, 116 at I6). That the tobit file's 791 here equals the edge file's 791 at T6 is a coincidence.
- **The Stata batch logs** (four, in the clone's root) held the serial number and the licensee line once each; nothing else did (the scratch folder and the working tree: 0). They were deleted.
- **Run times on this machine** (main clone, one at a time): 56 39.2 s, 57 372.1 s, 57b 5.5 s, 58 184.3 s, 59 4.0 s, 60 3.2 s, 61 pinned 104.4 s, 62 6.0 s, 63 61.4 s, 63b 2.4 s, 64 50.5 s, 65 2.2 s, 66 5.1 s, 67 pinned 53.8 s; in all about 15 minutes.

### Decision rule

CONVENTIONS 7: relative difference at most $10^{-6}$, with the absolute fallback ($10^{-8}$, or $10^{-10}$ for $p$-values) only when the reference value is below $10^{-6}$ in magnitude, and the covariance rule for off-diagonal elements; fixed before any comparison runs.

### Interval regression: scripts 62 to 67 (I1; ID12)

New scripts, one for each role of 56 to 61, which stay as T6 reproduced them. CONVENTIONS 7 applies throughout.

| Script | Purpose |
|---|---|
| `62_simulate_interval.R` | The validation data (I1-D10): `validation/data/sim_interval.{csv,dta}` and `validation/data/sim_interval_edge.{csv,dta}`, drawn in R. Nothing bundled |
| `63_stata_interval_edge.do` | The edge cases by `intreg` (behavior), and by `limml` (57a, unchanged) wherever a maximum exists |
| `63b_r_interval_edge.R` | The R references for the edge cases, and the classification by the rule from the R reference library: lpSolve's program with the corrected objective, and the boundary test with `glm()`'s weighted probit |
| `64_stata_interval_reference.do` | The Stata references: `intreg` polished by `limml`; the margins in Mata from the analytic formulas |
| `65_r_interval_reference.R` | The R references from `limreg_r_lib.R` |
| `66_compare_interval_references.R` | Stata against R under the decision rule; the tools' behavior table |
| `67_coverage_mc_interval.R` | The Monte Carlo, on `mc_parallel.R` |
| `validation/exploration/i3_interval_existence.R` | I3's verification (below), writing only to the folder named by `I3_OUT` |

**Where the outputs go:** as for 56 to 61. With `RAIDERMETRICS_REF_DIR` set, every output of 62 to 67 goes to that folder, and the do-files, 63b and 65 stop while their reference outputs exist. `limreg_r_lib.R` gains the interval rows (its `lim_rows()` takes two bound vectors) and the boundary test, still sharing no code with the package. 62 to 67 join its users.

**The run order:** 62, 63, 63b, 64, 65, 66, 67.

#### The validation data (`62_simulate_interval.R`; I1-D10)

On `sim_ols_pw`'s x1, x2, f1, cluster_id and w (2,000 rows, 40 clusters), the latent outcome of `sim_tobit`: $y^* = a + 2.0\,x_1 - 1.6\,x_2 + 1.2\,\text{Middle} + 2.4\,\text{High} + \sigma\varepsilon$, with $\varepsilon = 0.5a_g + \sqrt{0.75}\,u$, $a$ = 4.000325159466 and $\sigma$ = 7.032071931968 (script 56's constants).
- **`sim_interval`:**
  - **`mix_lo`, `mix_hi`:** each row's kind drawn by a uniform:
    - 15% exact ($y^*$ itself);
    - 40% an interval of width $\sigma \times$ U(0.5, 3) holding $y^*$ at a uniform position;
    - 22.5% with no lower bound, the upper $y^* + \sigma \times$ U(0, 1.5);
    - 22.5% with no upper bound, the lower $y^* - \sigma \times$ U(0, 1.5);
  - **`cs_lo`, `cs_hi`:** current status, each row's bound $c_i \sim N(5, 8^2)$, with $y^* \le c_i$ (no lower bound) or $y^* > c_i$ (no upper bound);
  - **the columns:** x1, x2, f1 (labels), cluster_id and w.
- **`sim_interval_edge`:** I0's edge cases with a `case` column, their rows as `i0_r_data.R` built them (scaled to this outcome where a case needs it):
  - `ed_missing`, `ed_order`, `ed_exact` (every row exact: the `all_exact` Notice and the OLS equality);
  - `ex_sig0`, `ex_const`, `ex_gap`, `ex_cs`, `ex_cs2`;
  - `ex_lev` (a level all with no lower bound; the WARNING) and `ex_lev_up` (no upper bound);
  - `ex_split`, `ex_comb`, `ex_pf`, `ex_pf_neg`;
  - `ex_near`: I0's design 7, replication 349, a maximum near $\sigma \to \infty$;
  - `ex_wflip`: a weighted half-line case whose weights change $D$'s sign, if I2 can build one (reported if not; the owner's addition 1);
  - the rest as Tobit's: collinearity, a missing covariate, missing, zero and negative weights, few clusters, no predictors, an ordered factor, names with spaces and accents.
- **The seed rule** (as script 56's):
  - the first seed from 51761027 upward (at most 51761100) at which every coefficient of the `mix` and `cs` fits lies within 2 SD of its design mean, the SDs from 300 redraws (51861027 + r);
  - the edge cases from R seed 52061027, one stream, in the order above.
- **Written with read-back checks;** `data/sim_tobit.omv` checked unchanged (its SHA-256 in `bundled_data_SHA256SUMS`).

#### The edge cases (`63`, `63b`)

Each case as I0 ran it (Section 6, "I0 result", finding 4), with three things recorded:
- **Stata's `intreg`:** its return code, convergence, $\ell$, max $|b|$, rank($\hat V$) and messages;
- **`limml`'s fit** wherever the rule says a maximum exists;
- **R's classification:** the code, the program's value and $d_h$, and $D$ relative to its terms.

The R classification must agree with the code the package gives (tested in I3, test I-4). Where `intreg` fails to reach an existing maximum, `limml`'s result is the judged reference, as script 57's.

#### The reference grid (`64`, `65`)

- **The bands** (`sim_tobit`'s `contrib_lo`, `contrib_hi`): model-based, robust, clustered, weighted (robust) and weighted clustered.
- **`sim_interval`'s mixed outcome:** the same five cases.
- **`sim_interval`'s current-status outcome:** model-based and robust.
- **Quantities:**
  - $b$ and $\hat V$ in $(\beta, \ln\sigma)$; $\sigma$ with its SE;
  - $\ell$, $\ell_0$ (the intercept-only fit), the model test, AIC and BIC;
  - the Bound Summary's counts;
  - **the four statistics' AMEs and MEMs with their $\hat V$, and the average predictions,** at the limits of I1-D11: bands (0, 15), (0, ·) and (·, 15); mixed and current status (0, 15);
  - `margins` recorded as behavior, never judged.
- **Files:** `validation/reference/stata_limreg_interval.dta`, and `validation/reference/r_limreg_interval_<data>_<case>.rds`, each recorded in `SHA256SUMS` in the commit that adds it (hard rule 1).
- **Convergence:** every reference's standardized gradient below $10^{-10}$.

#### The Monte Carlo (`67_coverage_mc_interval.R`)

500 replications per design, on `mc_run()`; pinned; indicator files byte-identical whatever the number of workers. **The pass condition:** the package and the R reference agree on every interval indicator and every Wald and LR statistic (CONVENTIONS 7).
- **Design A:** `sim_tobit`'s generator in its bands (I0's design A); model-based, robust, clustered and weighted clustered SEs. Indicators: every coefficient, $\ln\sigma$, and the AMEs and MEMs of the four statistics at (0, 15).
- **Design C:** current status on 500 rows (I0's design C); model-based and robust SEs; the coefficients and $\ln\sigma$.
- **Design D:** the bands on 15 rows; the rule's rejection rate and code by sample, the package against the R reference's classification.

#### The I3 verification (`validation/exploration/i3_interval_existence.R`)

- **I0's 12,000 samples** (`i0_r_existence.R`'s designs and seeds, unchanged), each fitted by `limreg_fit(model = "interval")`. Its code must agree with the rule's and the independent verdict's. It must converge wherever a maximum exists, apart from `maximum_near_boundary` and `information_singular`, whose counts are reported (the owner's additions 1 and 3).
- **Weighted designs** (the owner's addition 1), 1,000 samples each:
  - designs 4, 6, 7 and 12 with $w$ drawn independently of the outcome, U(0.2, 5);
  - **a constructed design where the weights change $D$'s sign:** a few informative half-line rows, with bounds near $y^*$, plus many uninformative ones, whose side is drawn independently of their bound. Weights near 0 on the informative rows leave the uninformative rows' $D$, whose sign is random. If no sample flips the sign, I3 says so.
- **Reported:**
  - agreement by design;
  - `maximum_near_boundary` and `information_singular` counts;
  - the package's iterations;
  - the times.

---

## 5. Tests (`tests/testthat/`)

1. **Parity with the Stata references,** both models × every grid case: coefficients, SEs, z, p, CIs; $\ln\sigma$, $\sigma$ and their SEs; $\ell$, $\ell_0$, the model test, AIC and BIC; the censoring counts or the outcome summary; every marginal effect (AME and MEM, every statistic) with its SE, z and p.
2. **Parity with the R references,** the same quantities.
3. **Headless `tobitreg()` and `truncatedreg()` calls:**
   - every table and its visibility, and the footnotes word for word;
   - the defaults (model-based SEs; the lower limit on at 0, the upper off);
   - LR and Wald switching; the blank AIC and BIC under weights;
   - each statistic's table, its title and columns, AME and MEM; the comparison table with two, three and four statistics ticked, hidden with one; only the ticked statistics computed (the owner, T3 approval);
   - the blank LR cells when the intercept-only truncated model has no maximum (T1-D10);
   - the syntax-mode call reproducing every table.
4. **Edge cases** (script 57's file), each against its R reference (script 57b) where the estimate exists, and against Stata's: the command's where it reaches the maximum, `limml`'s where it does not, with the command's behavior there asserted as behavior:
   - **existence:** every case of Section 4, "Edge cases", with its code, and the negative controls, none rejected;
   - **the rank shortcut:** a fit whose uncensored rows' design has full rank and no exact fit runs no program (the returned diagnostics);
   - **the limit and outcome rules,** `no_censored` with its OLS equality, `heavy_truncation`;
   - missing values, an empty dataset, names with spaces and accents, ordered factors, one cluster, few clusters, weights under model-based SEs, weights × 10, all weights 1.
5. **The general likelihood:**
   - its score and information against central differences, written in the test (base R), on Section 1's 11 cases, **interval and combined rows included**, so that interval regression's likelihood is tested from T3;
   - $\log P$ in both tails (bounds 40 standard deviations out);
   - `limreg_rows()` for each model, with the intersection of censoring and truncation.
6. **The existence program** on `lp_cone_support()`: its optimum's sign, and the columns of its direction, against the lpSolve classification recorded in script 57b's references, on every case.
7. **`.init()` on a zero-row data frame,** both analyses.
8. **Convergence:** a refit at stricter thresholds agrees within $10^{-12}$; a low iteration limit gives `not_converged`. **T3:** three more Newton steps move the estimate at most $3.2 \times 10^{-12}$ relative (truncated; Tobit $1.2 \times 10^{-16}$). The shared convergence rule bounds the last step by $10^{-8}$ standard errors, not by $10^{-12}$ relative, so the test uses $10^{-8}$ SEs and $10^{-10}$ relative, as `test-countreg-zi-misc.R` does.
9. **The R equivalent blocks** (T1-D6) reproduce the tables under the decision rule, both models and the five SE and weight cases.
10. **The data-level-weights Notice.**
11. **Every existing test still passes,** including the ASCII guard, `test-messages.R` (extended to the two new `.b.R` files) and `test-bundled-data-hashes.R` (with the two new `.omv` files in `bundled_data_SHA256SUMS`).

### Interval regression (I1)

- **I-1. Parity with the Stata references,** every grid case of scripts 64 and 65: coefficients, SEs, z, p, CIs; $\ln\sigma$, $\sigma$ and their SEs; $\ell$, $\ell_0$, the model test, AIC and BIC; the Bound Summary; every marginal effect (AME and MEM, every statistic, every limit set) with its SE, z and p.
- **I-2. Parity with the R references,** the same quantities.
- **I-3. Headless `intreg()` calls:**
  - every table, its visibility and its footnotes word for word;
  - the defaults: model-based SEs, no limits, every marginal effect off;
  - LR and Wald switching, and AIC and BIC blank under weights;
  - each statistic's table and title, with one and two limits; the comparison table;
  - `me_limits_none` (a limit-dependent statistic ticked with no limit) and `me_limits_order` (the other tables unchanged);
  - the Bound Summary with zeros;
  - the limits (`meLowerOn`, `meLower`, `meUpperOn`, `meUpper`) changing only the marginal-effects tables (`clearWith`), and the enable rules' names;
  - the syntax-mode call reproducing every table, with the limits written as `meLower` and `meUpper` and no `lower =` or `upper =`.
- **I-4. Edge cases** (script 63's file), each with its code against 63b's classification, and against its R reference where a maximum exists:
  - `bounds_order`;
  - rows with both bounds missing dropped and counted in `rows_dropped`;
  - exact values;
  - `all_exact` with the OLS equality;
  - `level_open` (both sides), `separation_split`, `separation_combination`, `perfect_fit`, `interval_fit`, `scale_not_identified`;
  - `maximum_near_boundary` on `ex_near`;
  - the negative controls (`ex_cs`, `ex_cs2`, `ex_pf_neg`), none rejected;
  - the weighted cases;
  - the rest as Tobit's test 4.
- **I-5. `limreg_rows()` for the interval model:** a missing bound infinite, equal bounds a point; and `prep_sample()` keeping rows with one bound missing.
- **I-6. The existence program and the boundary test:**
  - the corrected objective (ID6): `ex_const` gives `scale_not_identified`, not `perfect_fit`;
  - **every Tobit case of test 6 unchanged** (its codes and optima);
  - $D$ against a weighted probit fitted in the test by `glm()`, with and without weights.
- **I-7. `.init()` on a zero-row data frame.**
- **I-8. Convergence** (the fit in Olsen's parameters, then $(\beta, \ln\sigma)$):
  - a refit at stricter thresholds agrees within $10^{-8}$ SEs and $10^{-10}$ relative;
  - a low iteration limit gives `not_converged`;
  - `ex_cs2`, where the Newton as it stood failed, converges.
- **I-9. The R equivalent block** reproduces the tables for the five SE and weight cases.
- **I-10. The data-level-weights Notice.**
- **I-12. Bracket mode (I1-D13):**
  - a code built from `sim_tobit`'s `contrib_lo` and `contrib_hi` (cut points 0, 3, 6, 10, 15, both ends open): the bracket-mode fit equals the two-variable fit, and the committed band references, exactly, under every SE and weight case;
  - `cuts_not_numeric`, `cuts_not_increasing`, `cuts_too_few`, `brackets_mismatch` (its levels listed);
  - the `bracket_text_order` WARNING for a text code;
  - both ends closed; the top open only; rows with a missing code counted in `rows_dropped`;
  - the Brackets table's rows, counts and weighted shares.
- **I-11. Every existing test still passes:** the Tobit and truncated tests unchanged (ID6), the ASCII guard, `test-messages.R` extended to `intreg.b.R`, and the hash tests.

All tests run against jmvcore 2.7.35.

---

## 6. Phases

The phases follow CLAUDE.md's "Phase template". Phase 6 is the fresh clone of the pushed release commit, combined with the release gate.

**Tobit and truncated regression (version 0.9):**

| Phase | Work | Done when |
|---|---|---|
| T0 | Feasibility and exploration (Section 0's decisions) | The owner settles TD1 to TD12. **Done 2026-11-08** ("T0 result"); **approved 2026-11-08,** TD2 and TD7 changed and TD4 added to |
| T1 | This specification: Section 3's options, panel, results, footnotes, Notices and rejections, the R equivalent; Section 4's scripts 56 to 61; Section 5's tests 1 to 11; Section 7's click-through items; T1-D1 to T1-D10. **Written 2026-11-08; approved by the owner 2026-11-08,** T1-D1 to T1-D10 as recommended | The owner approves it |
| T2 | Stage A: `limreg_r_lib.R`, `57a`, script 56 (run) and drafts of 57 to 60, run in scratch. Stage B: the references and the comparisons. Stage B follows Stage A without a stop when Stage A has no failure and no DECISION NEEDED (CLAUDE.md, "Phase template") | Stata and R agree under the decision rule for every grid and edge case; every reference file is in `SHA256SUMS` and every bundled file in `bundled_data_SHA256SUMS`. **Done 2026-11-08** ("T2 Stage A result", "T2 Stage B result"): the grid 4,017 of 4,017, the edge cases 637 of 637, the classification 18 of 18 |
| T3 | `limreg_fit()`: estimation, SEs, the scale, the margins with analytic Jacobians, the limit and outcome rules, the existence rule; tests 1, 2, 4, 5, 6 and 8; script 61 | Those tests pass, and every Monte Carlo indicator and statistic agrees. **Done 2026-11-08** ("T3 result") |
| T4 | The jamovi layer (`tobitreg.*.yaml`, `truncatedreg.*.yaml`, the two `.b.R` files, `R/limreg_layer.R`); tests 3, 7, 9 and 10; the Data Library entries; the README's R equivalent block; **the screenshot check of the stacked marginal-effects tables and the comparison table** in the jamovi window at a normal size | The tests pass; the module builds and installs into 2.7.41 (hard rules 2 and 7). **Done 2026-11-08** ("T4 result") |
| T5 | The click-through items of Section 7, developed with targeted runs | The two new item files pass in both series. **Done 2026-11-08** ("T5 result") |
| T6 | The fresh-clone gate on the pushed release commit (version 0.9.0 set, documents and README done): the validation library rebuilt, scripts 56 to 61 rerun, `test_local()` pinned, the full UI suite in both series | The independent run agrees, with its documentation findings reported. **Passed 2026-11-08 and 2026-11-09** at `8db7d55` ("T6 result"): every rerun output reproduced; 956 tests, 0 failed; 3,250 of 3,250 checks in each series; 20 documentation findings, all fixed in T7 |
| T7 | Documentation-only fixes; merge, tag `release-0.9.0` and push | The owner approves. **Gate approved by the owner 2026-11-09;** the 20 findings fixed, `main` fast-forwarded and tagged `release-0.9.0` |

**Interval regression (a later version):**

| Phase | Work | Done when |
|---|---|---|
| I0 | Exploration: `intreg` (two bound variables; point, interval and half-line rows); the existence rule for data without points (the $\sigma \to \infty$ boundary); MEMs with per-row bounds; the bands of `sim_tobit` | The owner settles its decisions. **Done 2026-11-09** ("I0 result"); **approved 2026-11-09,** ID1 to ID15 as recommended, with four additions |
| I1 | The specification: `intreg`'s options (two variables for the bounds), results, Notices; scripts 62 to 67 (ID12) | The owner approves it. **Written 2026-11-09; approved 2026-11-09,** I1-D2 changed |
| I2 | References for `contrib_lo`/`contrib_hi` (Stage A, then B) | Agreement under the decision rule. **Done 2026-11-09** ("I2 result"): the grid 6,048 of 6,048, the judged edge cases 358 of 358, the classification 24 of 24; script 67 in I3 |
| I3 | The estimator's interval-data tests, and the existence rule for half-line data | Tests and Monte Carlo pass. **Done 2026-11-09** ("I3 result"): 1,006 tests, 0 failed; script 67's 84,000 indicators agree; the verification's 13,269 fits with a maximum all converge, `maximum_near_boundary` 0 of 18,000 |
| I4 | The jamovi layer of `intreg` | Tests pass; builds and installs. **Done 2026-11-09** ("I4 result") |
| I5 | The click-through items | Both series pass. **Done 2026-11-09** ("I5 result") |
| I6 | The fresh-clone gate on the pushed release commit (version 0.10.0 set): the validation library rebuilt, scripts 56 to 67 rerun, `test_local()` pinned, the full UI suite in both series | Agrees. **Passed 2026-11-09 and 2026-11-10** at `c9ab2ae` ("I6 result"): every rerun output reproduced; 1,030 tests, 0 failed; 3,633 of 3,633 checks in each series; 5 documentation findings, all fixed in I7 |
| I7 | Documentation-only fixes; merge, tag `release-0.10.0` and push | The owner approves. **Gate approved by the owner 2026-11-10;** the 5 findings fixed, `main` fast-forwarded and tagged `release-0.10.0` |

At every phase, Claude Code commits only when the owner asks, and pushes only when the owner explicitly says to push.

### T0 result (2026-11-08)

**Status: done; approved by the owner 2026-11-08,** with TD2 and TD7 changed and TD4 (a) added to (Section 0).
- **Stata:** `t0_stata_tobit.do` ran in batch mode in 123 s, every case recorded (Sections 0 and 1).
- **R:** `t0_r_tobit.R` made 1,056 comparisons with Stata. Every `tobit` and `intreg` fit quantity agrees within $9.6 \times 10^{-14}$ (b, $\hat V$, $\ell$, LR) and $5.5 \times 10^{-13}$ (row predictions). The differences above $10^{-6}$ are all explained:
  - `truncreg` stopping short;
  - `margins`' numerical derivatives (the variances of non-linear margins, and the continuous effects on `pr()`);
  - the old `version 14` Tobit's variance;
  - the R packages' default tolerances;
  - Stata's `atmeans` with variable limits.
- **Derivatives:** the general likelihood's analytic score and information agree with numerical derivatives on all 11 cases. Its namespace check passed: 34 packages from the validation library and 17 base or recommended.
- **Monte Carlo:** `t0_r_mc.R`'s 5,000 replications (10 designs × 500) ran in 34 s on 8 pinned workers.
- **Names:** `t0_r_names.R` checked 14 names.
- **Mistakes in T0's own scripts,** found and fixed before the results above:
  - `margins` called without its comma;
  - `r()` cleared by `frame post` before being copied;
  - a recycled scalar in the R predictions;
  - the missing intersection of censoring with truncation;
  - an unforced promise in the Monte Carlo's seed function.

  None affected a reported number, since each was caught by a comparison failing.

### T1 result (2026-11-08)

**Status: approved by the owner 2026-11-08,** T1-D1 to T1-D10 as recommended.
- **What T1 added:**
  - T0's settlements (Section 0);
  - T1-D1 to T1-D10;
  - Section 3 complete: the estimator and its files, options, panel, both analyses' tables with their footnotes, the SE footnotes, syntax mode, 16 analysis-specific Notice and rejection codes (plus three worded as in fractional regression, and the shared helpers' list) with the order of the checks, the R equivalent, the README notes, and the room for interval regression;
  - Section 4's evaluator, grid, edge cases, data columns, seeds and Monte Carlo designs;
  - tests 1 to 11, 19 click-through items per analysis, and the acceptance criteria;
  - the teaching notes (Section 9) and the candidate StataCorp report (Section 10).
- **New evidence read in T1:**
  - jmvtools' `optionschemas.yaml`: `Number` takes only a numeric default (T1-D1);
  - `nbreg.u.yaml`'s `ci`/`ciWidth` pattern;
  - `R/ml_common.R`: `ml_newton()` takes any `evaluate()` returning ℓ, score and information;
  - `R/lp_simplex.R`: `lp_cone_support()` solves T0's existence program in cone form.
- **No code, script or data file was changed in T1.**

### T2 Stage A result (2026-11-08)

**Status: passed, with no failure and no DECISION NEEDED, so Stage B followed without a stop** (CLAUDE.md, "Phase template"). Every script ran with `RAIDERMETRICS_REF_DIR` set to `jamovi_dev\t2_scratch\stageA`, outside the repository; nothing was written to `validation/reference/`.
- **`limreg_r_lib.R`,** checked first against numDeriv on random rows and limits (finite, one-sided, two-sided): the statistics' first and second derivatives in $(\mu, s)$ within $2.6 \times 10^{-10}$; the score and information within $2.5 \times 10^{-9}$; the margins' analytic Jacobians within $7.1 \times 10^{-10}$, Tobit and truncated (a scratch check, not a pipeline step).
- **`limml`,** smoke-tested on the data: its Tobit fit equals `tobit`'s ($\ell$ −4898.381350047918 against −4898.381350047917), from `tobit`'s estimates and from its own start.
- **Script 56:** seed 49261027, the first of its block, accepted (below, "T2 Stage B result").
- **Scripts 57, 57b, 58, 59 and 60,** after these fixes to my own drafts, each caught by a run:
  - `rpost`'s arguments split on spaces, so every expression passed to it (`exp(a - b)`, `chi2tail(4, x)`, `M[i, j]`) is now evaluated first (`` `=...' ``);
  - Mata reads `1..k :== c` as `1..(k :== c)`: parenthesized;
  - AIC and BIC counted `colsof(e(b))`, the base level's column included, against R's k + 1: now `e(rank)`;
  - the upper truncation limit 1000 bound nothing (the largest `assets_k` is 872): now 700;
  - the do-file was edited while a run was reading it; that run was discarded and the scripts rerun from an empty folder.
- **Then:** the grid 4,017 of 4,017, the edge cases 637 of 637, the classification 18 of 18.

### T2 Stage B result (2026-11-08)

**Status: passed.** Scripts 56, 57, 57b, 58, 59 and 60 ran for real, one at a time, in 27.3 s, 314.7 s, 3.7 s, 175.5 s, 5.8 s and 3.3 s.
- **The data** (script 56):
  - **the constants:** $a$ = 4.000325159466 and $\sigma$ = 7.032071931968 (expected shares 25% at 0 and 10% at 15); $c$ = 282.524431937265 with $\tau$ = 150 (35% below 250);
  - **seed 49261027,** every coefficient within 2 SD of its design mean (largest $\lvert z\rvert$ 1.83, the truncated fit's Middle income);
  - **`contrib_pct`:** 583 rows at 0 (29.15%), 171 at 15 (8.55%), 1,246 between; the survey bands 583, 281, 297, 364, 304 and 171 rows;
  - **`assets_k`:** 250.68 to 872.01, mean 405.96, SD 115.12; the CV of `assets_k` − 250 is 0.738;
  - **the mean conditions** over 20,000 redraws: joint Wald p = 0.113 (`contrib_pct` − E(y | x)) and 0.936 (`assets_k` − E(y | x, y > 250));
  - **files:** 42 of 42 read-back checks; `data/sim_ols.omv` unchanged. Stage A's CSVs are byte-identical to Stage B's; the `.omv` files differ only in their zip members' timestamps, every member's content identical.
- **The reference grid** (script 58 against script 59): **4,017 of 4,017 pass.** The largest differences: $1.2 \times 10^{-13}$ for Tobit (b, $\hat V$, $\ell$, the tests, AIC, BIC, the margins of `xb`, `ystar` and `e`), $2.8 \times 10^{-12}$ for the variances of Tobit's `pr()` margins, and $8.3 \times 10^{-12}$ for truncated regression.
- **The edge cases** (script 57 against script 57b), `limml` judged: **637 of 637 pass,** within $6.6 \times 10^{-11}$ (a p-value). Where the command reached the maximum, its own coefficients also agree (reported): `tobit` within $4.1 \times 10^{-11}$, `truncreg` within $6.0 \times 10^{-7}$.
- **The classification** (script 57b against script 57's codes): **18 of 18 agree.**
  - **The linear program** finds the Tobit cases without a maximum: a level at 0 (objective 40), a level at 15 (40), $x_{cint}$ and the combination (2,098.7), and the perfect fit ($d_h$ 0.417, objective 362.0). It finds none for f_lim_kept, f_lim_up_kept, f_rare and x_cpos.
  - **No row between the limits:** y_allc and y_both.
  - **The truncated conditions:** the CVs of t_ln, t_gam and y_lr are 1.132, 0.705 and 1.273, so only t_gam's intercept-only model has a maximum; t_beta's $t_2$ is 6.84 (none); with predictors, the fits of t_beta and t_ln stop at $\ln\sigma$ 10.9 and 8.8 without converging (none), and y_lr's converges ($\ln\sigma$ 3.91).
  - **`no_cens`** (limits −10 and 100): the coefficients equal OLS within $10^{-9}$, and each SE is OLS's times $\sqrt{(n-k)/n}$ within $10^{-9}$ (asserted).
- **The commands' behavior** (`60_tobit_edge_table.csv`, `60_tobit_behavior.csv`):
  - `tobit` reports "converged" with no message for f_lim, f_lim_up and x_cint (rank($\hat V$) 3, 3 and 1 at the tight tolerances), as in T0; r(430) for comb and for the perfect fit ($\ell$ = 48,138.5); "initial values not feasible" for y_allc; r(430) with $\lvert b\rvert$ up to $7.4 \times 10^9$ for y_both;
  - `tobit` with the lower limit 1 counts the values below it as censored, without a message (T1-D4); it runs with missing and zero weights without a message, and stops on negative ones ("negative weights encountered", r(402));
  - `truncreg` ends r(430) on every truncated case without a maximum, with "cannot compute an improvement -- discontinuous region encountered" for the lognormal outcomes, and drops rows at or beyond the limit with "(380 obs truncated)" and "(1 obs truncated)" (TD4 b).
- **The reported cross-checks** (`59_r_tobit_crosscheck.csv`): `survreg`, AER's engine, at `rel.tolerance = 1e-12` within $3.6 \times 10^{-15}$ (b, $\ln\sigma$, and the SEs with robust × n/(n − 1)); censReg within $9.4 \times 10^{-8}$; the truncreg package $1.0 \times 10^{-2}$ off in b and $2.4 \times 10^{-5}$ in $\sigma$ at its default tolerance.
- **Files:** 18 reference files in `validation/reference/`, recorded in `SHA256SUMS` (195 lines) and marked read-only; `data/sim_tobit.omv` and `data/sim_truncated.omv` in `bundled_data_SHA256SUMS`. Both hash tests pass.
- **The serial-number scan** (CONVENTIONS 7) of the four batch logs (the smoke test, a debugging run, scripts 57 and 58): no serial number or banner line in any working-tree file, scratch file, revision, commit message or identity; the owner's name and organization only in the usual author fields. The batch logs were deleted.
- **`test_local()`,** pinned, after the new data and reference files: 850 tests, 41,519 expectations, 0 failed, 0 errors, the 8 known skips, 0 warnings; 18.9 min (jmvcore 2.7.35). No test covers the new files yet beyond the two hash tests; the module's own tests come in T3 and T4.

### T3 result (2026-11-08)

**Status: done.** The owner's T2 approval asked that this specification say the two-limit truncated cases use only the rows of `sim_truncated` between 250 and 700; Section 4, "The reference grid", now says so.
- **The estimator,** in base R with no `jmvcore` (hard rule 6), exported in `NAMESPACE`:
  - `R/limreg_ml.R`: Section 1's general rows, the stable $\log P$, the score and information; the start (least squares on each row's value, interval midpoint or finite end); Newton through `ml_newton()`, with damped (Levenberg) steps wherever the information in $(\beta, \ln\sigma)$ is not positive definite, resumed if `ml_newton()` stops at such a matrix;
  - `R/limreg_checks.R`: the limits (`limits_none`, `limits_order`), the outcome rules (`dep_beyond_limit`, `dep_beyond_truncation`), `limreg_rows()`, `no_uncensored`, `level_at_limit`, the existence program on `lp_cone_support()` with the rank shortcut, and del Castillo's intercept-only conditions with the weighted moments;
  - `R/limreg_margins.R`: the four statistics, their AMEs, MEMs and average predictions, with analytic Jacobians in $(\beta, \ln\sigma)$;
  - `R/limreg_fit.R`: the checks in Section 3's order, the variances, the scale, the model test (LR or Wald; blank with `ll0_no_maximum` when the truncated intercept-only model has no maximum), AIC and BIC, the summaries, `heavy_truncation` and `no_censored`.
  - **Two departures from Section 3's signature,** recorded there: the other estimators' argument names (`seType`, `ciWidth`, `maxIter`), and both AMEs and MEMs returned (no `me_type`).
- **The grid** (first check, before the tests): all 14 cases agree with the R references within $6.1 \times 10^{-11}$ (b, $\hat V$, $\ell$, $\ell_0$, the test, $\sigma$'s SE, every margin), Tobit within $1.5 \times 10^{-12}$.
- **The after-fit existence rule, calibrated** (`validation/exploration/t3_truncated_existence.R`, pinned, 8 workers, 33.6 s):
  - **The yardstick, derived in T3:** in the natural parameters $\gamma = \beta/\sigma^2$, $t_2 = -1/(2\sigma^2)$ the truncated normal is an exponential family linear in $(\gamma, t_2)$, so **its log likelihood is concave in $(\gamma, t_2)$**, though not in $(\beta, \ln\sigma)$ (Section 1, "Concavity and uniqueness"). As $t_2 \to 0$ the model tends to an exponential regression on $y - L$ whose rate is linear in $x$. So the MLE exists if and only if, at that regression's maximum, $\sum_i (y_i - L)^2 < \sum_i 2/\hat\lambda_i^2$. With the intercept only this is del Castillo's CV < 1.
  - **The samples:** T0's design B, the same samples (T0's seeds): 2,996 full-rank samples at 50%, 20% and 5% kept, n = 500 and 2,000.
  - **Without a maximum:** 8 of 496 at 5% kept and n = 500, 4 of 500 at n = 2,000, none at 20% or 50%. T0's count of 12 of 496 used its own looser rule.
  - **The package's rule agrees on 2,995 of 2,996.** The 13 rejected samples (the 12 without a maximum and replication 301, below) all ended unconverged (11 at a matrix that could not be factored, 2 at the iteration limit), with $\hat\sigma$ at 53 to 157 times the outcome's SD. Every converged fit had the ratio at most 15.2.
  - **The one disagreement** is replication 301 at 5% kept and n = 500 (19 rows). Its maximum exists, by a margin of 0.05%, and lies at 54.6 times the SD. Newton in $(\beta, \ln\sigma)$ and BFGS in the natural parameters both stop at the same point ($\ln\hat\sigma$ 3.5656), where the information is numerically singular. So no standard error exists, and the rule's rejection, `truncated_no_maximum`, is the practical answer.
  - **Not adopted at first:** TD5 had settled the after-fit rule, and it was kept. **The owner made the exact condition the primary check at the T3 approval** (below, "After the owner's T3 approval").
  - **The reference's own classification,** `lim_fit()` diverging, agreed on only 2,985 of 2,996. On 10 samples without a maximum it stopped as converged below its $\ln\sigma$ cap, and on one with a maximum (replication 491) it diverged. It is used only on scripts 57b and 59's cases, where it agrees with Stata's codes.
- **The tests** (`tests/testthat/`; 78 tests, 7,242 expectations; all pass):
  - `helper-limreg.R`;
  - **tests 1 and 2,** `test-limreg-parity.R` (42 tests, 6,099 expectations): every grid case against Stata and R;
  - **test 4,** `test-limreg-edge.R` (10 tests, 928 expectations): every existence case with its code; the negative controls f_rare, x_cpos, t_gam0 and y_lr fitted, with the rank shortcut; every fit against its R reference and `limml`'s; Stata's return codes asserted as behavior; the limit and outcome rules; `no_censored` with the OLS equality; weights, clusters, names, ordered factors;
  - **test 5,** `test-limreg-likelihood.R` (13 tests, 97 expectations): the score and information within $10^{-6}$ of central differences on the 11 cases, at the estimate and away from it; $\log P$ at 40 SDs; `limreg_rows()` and the intersection;
  - **test 6,** `test-limreg-lp.R` (10 tests, 47 expectations): the program's sign, its direction's columns and $d_h$ against lpSolve's classification on all nine Tobit cases;
  - **test 8,** `test-limreg-misc.R` (3 tests, 71 expectations): convergence (the tolerance in Section 5, test 8), five starting points per truncated fit, the arguments and the result's shape.
- **Heavy truncation** (Section 4, "Edge cases"): the 85th and 97th percentile cuts fit, with 18.8% and 40.4% within the limit, so no WARNING. The WARNING is shown on a constructed sample instead: 40,000 latent rows truncated at 3, with R seed 50961027: 1,515 rows kept (3.8%), and the fit puts 5.4% within the limit. Click-through item 11 needs another file (Section 7).
- **Script 61,** pinned (Section 4, "Monte Carlo"):
  - **8 workers, 101.9 s:** **103,000 interval indicators, all agreeing between the package and the reference;** 7,500 statistics within $9.4 \times 10^{-10}$; no failed fit.
  - **Rerun with 3 workers** into a scratch folder (197.5 s): **all four outputs byte-identical.**
  - **Coverage (reported, not required):**
    - design A: clustered SEs 0.900 to 0.952 (weighted 0.908 to 0.952);
    - design A, model-based and robust: down to 0.444, for x2 and the statistics that move with it. x2 varies by cluster, and the errors share a cluster component, as in T0 (TD1);
    - design B: 0.916 to 0.950.
  - **The null covariates' 5% rejection rates:**
    - at the cluster level: 0.534 (model-based), 0.540 (robust), 0.106 (clustered) and 0.102 (weighted clustered);
    - at the row level: 0.036 to 0.068.
  - **Design B:** on average 65.2% of the population lies within the limit (at least 57.0%). Neither `heavy_truncation` nor `truncated_no_maximum` occurred.
- **`test_local()`,** pinned: 928 tests, 48,761 expectations, 0 failed, 0 errors, the 8 known skips; 19.0 min (jmvcore 2.7.35).

**After the owner's T3 approval (2026-11-08):** the three decisions of Section 0, "Settled at the T3 approval", were carried out.
- **The exact existence check** (Section 1, "Existence of the truncated-regression MLE") is the primary check for truncated regression with any design. `limreg_truncated_exists()` replaces the intercept-only rule; the after-fit rule is the backstop, used only when the check's own fit fails (it never did). On script 57's cases the check agrees with script 57b's classification on all seven truncated cases, its value on the intercept-only cases equal to $(CV^2 - 1)/(CV^2 + 1)$ from Stata's CV within $10^{-10}$.
- **`information_singular`:** replication 301 of T3's calibration now gets it (stationarity $4.7 \times 10^{-8}$).
- **Newton in the natural parameters** (`limreg_newton_truncated()`), added after the verification's first run showed that the package rejected 41 samples with a maximum as `not_converged`. In 35 of them the full model's fit converged when run directly. In the six cases examined, five failures came from the intercept-only model's fit (for $\ell_0$), which in $(\beta, \ln\sigma)$ needed 350 to 1,237 steps near the boundary (three cases rerun with up to 5,000 steps). With it, the grid's truncated cases agree with the R references within $3.4 \times 10^{-13}$ (before: $6.1 \times 10^{-11}$).
- **`ll0_not_converged`** (added): where the intercept-only model's maximum exists but lies too near $\sigma \to \infty$ for its fit to converge in double precision, the LR test is blank with a footnote, as without a maximum (T1-D10), and the analysis is not rejected.
- **The verification** (`validation/exploration/t3b_truncated_exact.R`, pinned, 8 workers, 550.6 s):
  - **12,000 new samples** in 12 designs: one limit below and above, two limits narrow and wide, weighted, normal, lognormal, t(3) and uniform errors, n from 200 to 2,000, 2% to 50% kept. 11,957 had full rank, and **2,475 had no maximum** by the check (from 9 of 994 in design 1 to 997 of 1,000 with lognormal errors).
  - **The likelihood confirms every verdict.** Where the check finds no maximum, the fit's log likelihood never exceeds the boundary family's supremum (largest relative gap $-1.5 \times 10^{-9}$). Where it finds one, the fit exceeds it in every sample (smallest gap $1.4 \times 10^{-8}$). The smallest $|$value$|$ of the check was $5.1 \times 10^{-5}$.
  - **The package's verdict equals the check's on all 11,957** (`truncated_no_maximum` exactly where the check finds no maximum).
  - **Where a maximum exists (9,482),** the package as committed fits 9,474. In the run, 9,452 fitted and 30 gave `not_converged`. Those 30 were rerun with the final code (`nc30.R` in the scratch folder): 22 now fit, with `ll0_not_converged` and the LR test blank. **8 (0.08%) remain `not_converged`:** Newton stops short of a maximum the likelihood shows to exist, within the package's 300 steps.
    - The study's own fit, allowed 2,000 steps, reached 5 of them: design 4, replication 543; design 6, 503; design 8, 978; design 10, 141 and 877.
    - It failed on the other 3: design 4, replication 506 (stopped at stationarity $1.03 \times 10^{-6}$), and design 10, replications 594 and 841 (at the iteration limit).
  - **The five profiles** (t_ln_x, t_beta_x, and replications 171, 269 and 392 of design 1): the log likelihood maximized over $\beta$ rises at every step of $\ln\sigma$ = ln(SD) + 0, …, 5, staying below the supremum with the gap shrinking (for t_ln_x from 459 to 0.0098). In the first run, a sixth step (σ about 400 SDs out) failed in the three design-1 cases: the log likelihood's terms are then about $10^5$ in size, and their difference is no longer accurate to the gap.
- **The marginal effects:** `limreg_fit(marginStats = )` computes only the statistics asked for, with the same values; the share within the limits ($\bar P$, for `heavy_truncation`) is computed in any case.
- **Script 61, rerun pinned** (102.2 s): the indicators, summary and failures files byte-identical to the committed ones; the statistics file differs only in design B's package values, by at most $1.9 \times 10^{-11}$ relative (the tighter convergence); all 103,000 indicators and 7,500 statistics agree.
- **Tests:** the edge tests gain the exact check, the backstop, `information_singular` and `ll0_not_converged`; the misc tests gain `marginStats`.
- **`test_local()`,** pinned: 931 tests, 48,805 expectations, 0 failed, 0 errors, the 8 known skips; 19.9 min (jmvcore 2.7.35).


### T4 result (2026-11-08)

**Status: done.**
- **The jamovi layer:**
  - `jamovi/tobitreg.{a,r,u}.yaml` and `jamovi/truncatedreg.{a,r,u}.yaml` (version 0.9.0, `compilerMode: tame`, `weightsSupport: none`);
  - the bindings `R/tobitreg.b.R` and `R/truncatedreg.b.R`, over `R/limreg_layer.R`;
  - the generated `R/tobitreg.h.R` and `R/truncatedreg.h.R` and `jamovi/0000.yaml`, with the two analyses, the module description and the Data Library entries "Simulated 401(k) contributions" and "Simulated advisory clients";
  - `NAMESPACE` exports `tobitreg()` and `truncatedreg()`.
- **Choices made in T4, recorded in Section 3:**
  - the limit number boxes are labeled "Lower value" and "Upper value": two boxes labeled alike could not be told apart by the UI suite;
  - the `meType` ComboBox is always enabled;
  - the option descriptions say "sigma" in words, because the compiler copies them unescaped into the generated `.h.R`, which must stay ASCII (`test-ascii.R`).
- **One table per ticked statistic, and the comparison table** (the owner, T3 approval), with the titles, columns and footnotes of Section 3. `limreg_fit(marginStats = )` receives only the ticked statistics.
- **The LR test with no $\ell_0$:** its χ², df and p cells are blank, with `ll0_no_maximum`'s or `ll0_not_converged`'s footnote.
- **Tests** (all pass):
  - `test-limreg-headless.R` (tests 3, 7 and 10): `.init()` on zero rows against `limreg_fit()`'s keys; every grid case's tables equal to `limreg_fit()`'s output exactly, AME and MEM, the four (three) statistics and the comparison table; the defaults; the titles; the footnotes, rejections and Notices word for word (`information_singular` and the heavy-truncation WARNING on click-through item 11's data among them); no predictors; syntax mode; data-level weights;
  - `test-limreg-r-equivalent.R` (test 9): the README's two blocks, "Tobit and truncated regression in R", for the five SE and weight cases. The Tobit block uses `survival::survreg()`, AER's call, with Stata's multipliers added. The truncated block is a base-R Newton loop. Both agree with the analyses within $2.5 \times 10^{-8}$ (the margins' numerical Jacobian) and $10^{-11}$ elsewhere;
  - `test-messages.R` covers `R/limreg_layer.R`.
- **`test_local()`,** pinned: 955 tests, 50,342 expectations, 0 failed, 0 errors, the 8 known skips; 19.5 min (jmvcore 2.7.35).
- **Build and install into 2.7.41** (hard rules 2 and 7):
  - `jmvtools::install()` reported "Module installed successfully", with no error in the log (only a deprecation warning from jamovi's Python);
  - `Built:` changed from 18:33:34 to 23:34:32 UTC, and to 23:37:16 UTC after the relabeling rebuild;
  - the `.jmo` (48 entries) holds only the package `raidermetrics`, the eight bundled data files, `jamovi.yaml`, `jamovi-full.yaml` and the nine UI files; no development file.
  - `%APPDATA%\jamovi` outside `modules` was snapshotted before the first install and restored at the end, byte for byte identical. The display was held awake throughout, one session (RDP-Tcp#0, Active, desktop Default, no LogonUI).
- **The screenshot check** (the T1 and T3 approvals):
  - a scratch item file (outside the repository) through the UI suite's runner (`--file`): Tobit with the four statistics, AME then MEM, then two; truncated regression with its three. **PASS, 21 of 21 checks** against `limreg_fit()`;
  - then a probe at jamovi's own window size (1280 × 800, the options panel open) scrolled the results to each marginal-effects table and to the comparison table.
  - **Each statistic's table (Term, Effect, SE, z, p, CI) fits without horizontal scrolling.** Titles of up to "Marginal Effects on the Mean Between the Limits, E(contrib_pct | 0 < contrib_pct < 15)" fit on one line.
  - **The comparison table is compact**, five columns: Term, Latent mean, E(y), E(y | a < y < b), Pr(a < y < b). Its footnote wraps to six lines.
  - **The stack is long:** five tables under the coefficients, each with three footnotes, and the SE footnote is repeated under every table.
  - The screenshots are in the report's folder (`jamovi_dev\reports\2026-11-08_T4_screenshots`).


### T5 result (2026-11-08)

**Status: done.** The owner approved T3's follow-up and T4 on 2026-11-08 with three points, all carried out here.

**Point 1: truncated regression's step limit, and the fits that stop short.** T3's verification left 8 of its 9,482 samples with a maximum as `not_converged` within 300 steps. Each was rerun with 300, 2,000 and 20,000 steps per stage (`jamovi_dev\t5_work\nc8.R`, outside the repository):

| Sample (design, replication) | Rows | Check's margin | σ/SD where it stops | 2,000 steps | 20,000 steps | Verdict now |
|---|---|---|---|---|---|---|
| 8, 978 (weighted) | 24 | −0.31% | 22.1 | converged (1,122) | converged | fits |
| 10, 141 (t(3)) | 86 | −0.30% | 27.5 | converged (593) | converged | fits |
| 10, 877 (t(3)) | 91 | −0.42% | 24.2 | converged (1,126) | converged | fits |
| 4, 543 | 36 | −0.017% | 74.8 | stationary, information singular | the same | `information_singular` |
| 6, 503 (two limits) | 17 | −0.011% | 38.6 | stationary, information singular | the same | `information_singular` |
| 10, 594 (t(3)) | 79 | −0.18% | 29.1 | not converged | converged (5,459) | `maximum_near_boundary` |
| 10, 841 (t(3)) | 91 | −0.063% | 44.4 | not converged | not converged | `maximum_near_boundary` |
| 4, 506 | 34 | −33.5% | 1.46 | stopped (no ascent, 54) | the same | `information_singular` |

- **The step limit:** `maxIter = NULL` now gives truncated regression 2,000 steps per stage, the owner's figure. The table shows it is enough for three of the five fits that were still converging. One more (10, 594) needs 5,459. A higher limit was not chosen: at n = 2,000 each step takes some milliseconds, and a fit that never converges (10, 841) would keep jamovi busy for minutes. Tobit keeps 300.
- **Where the maxima lie:**
  - The fits that stop short of a maximum near σ → ∞ stop with σ̂ 29 to 75 times the outcome's SD, and the check's margin under 0.2%.
  - There the log likelihood is flat to about $10^{-12}$ relative, and Newton either needs thousands of steps or cannot meet the convergence rule in double precision (10, 841).
  - **New message, `maximum_near_boundary`:** a truncated fit that stops short, of a maximum the exact check says exists, with σ̂ above 10 times the outcome's SD. The message says the maximum lies close to σ → ∞ and that the estimates would be very imprecise. Its wording is in Section 3; it replaces `not_converged` there.
- **4, 506 is a different case.** Its maximum is at a modest σ (1.46 SDs; margin −33.5%). Of its 34 rows, one is the only row of the reference level, so the intercept is nearly unidentified (−605, with the two level effects +608). BFGS in the natural parameters reaches the same log likelihood. The equilibrated information's smallest eigenvalue is $7.7 \times 10^{-10}$, and the fit stops stationary to $1.03 \times 10^{-6}$, just above the old cutoff. **`information_singular` was widened** to cover it: a failed fit, stationary within $10^{-5}$, whose equilibrated information cannot be factored or has an eigenvalue below $10^{-8}$. Its message ("its standard errors cannot be computed") is right for it; `not_converged`'s advice to rescale would not be.
- **With these changes, the 30 samples that gave `not_converged` in T3's run** (`nc30.R`):
  - 13 fit;
  - 12 fit with the LR test blank (`ll0_not_converged`);
  - 3 give `information_singular` and 2 `maximum_near_boundary`;
  - none `not_converged`.
- **Tests** (`test-limreg-edge.R`): 10, 841 gives `maximum_near_boundary`; 8, 978 converges within the default and not within 300; 4, 506 gives `information_singular`. `ll0_not_converged` now uses design 3, replication 484, since replication 196's intercept-only model converges within 2,000 steps. `test-limreg-headless.R` checks the new message word for word.
- **Script 61, rerun pinned** (103.3 s): all four outputs byte-identical to the committed ones.

**Point 2: the standard-error footnote under the marginal-effects tables.**
- **The convention of every existing analysis** (`binreg.b.R`, `ordreg.b.R`, `mnreg.b.R`, `fracreg.b.R`, `countreg_layer.R`): the full SE footnote, the same text as under Coefficients, with "Estimates are weighted by {w} (probability weights)." under weights, set first, under each AME and MEM table (and the other estimate tables).
- **The Tobit and truncated tables already follow it exactly:** `limreg_layer_notes()` sets the same SE note first under Coefficients, Scale and each marginal-effects table, the weights sentence included, then the table's own notes. The headless tests check the order.
- **Unchanged.** The comparison table has no SE footnote, since it shows no standard errors.

**Point 3: the click-through items.**
- **`uitest/clickthrough_tobitreg.yaml`:** 17 items, Section 7's 1 to 10 and 13 to 19. **`uitest/clickthrough_truncatedreg.yaml`:** 16 items, 1 to 7 and 11 to 19. Items 8 to 10 are Tobit's, and 11 and 12 truncated regression's.
- **Item 4 follows the T3 approval's layout:**
  - each statistic ticked alone, with its table's title (a new `table_title` check) and values;
  - then every statistic, and the comparison table;
  - MEM, then robust SEs;
  - then down to one statistic and off.
- **Data generated at run time** (the owner's point 1 at the T3 approval). An item file's new `generated` section holds an R expression. `uitest/expected.R` writes its data frame, at full precision, to the run's temporary folder and reads it back for the sources. The new action `open_generated` imports it.
  - Item 11 generates the heavy-truncation sample from R seed 50961027 (1,515 rows): the WARNING shows 5.4%, and the coefficients are checked against `limreg_fit()`.
  - Item 12 generates script 57's lognormal outcome t_ln (its Stata draws, read from the reference file) on sim_truncated's x1 and x2: `truncated_no_maximum`.
- **Runner changes:**
  - `uitest/run.mjs`: `open_generated`, `table_title`, the two analyses in `--only`;
  - `uitest/lib/jamovi.mjs`: a table's title read with its cells;
  - `uitest/expected.R`: the `generated` section;
  - `uitest/run_syntax.R`: the new tables written for the syntax-run check.

  The suite's README documents them. As CLAUDE.md asks of a runner change, it was checked on an existing item file: `clickthrough_binreg.yaml` in 2.7.41, **PASS, 206 of 206**.
- **Development runs** (2.7.41): the Tobit file's first run passed all but two checks, both mine.
  - Item 5 set up the model and toggled the options in one step, so its watch saw the tables blank when the upper limit was set. It is now two steps, as in the nbreg file.
  - Item 16's syntax run lacked the new tables in `run_syntax.R`.

  Both fixed, and the two items passed (13 of 13). The truncated file passed at its first run.
- **The final runs**, the build for each series installed first, each run in one unbroken RDP session (RDP-Tcp#0, Active), AppData restored byte for byte by the suite after each:

| File | 2.7.41 | 28.14 |
|---|---|---|
| `clickthrough_tobitreg.yaml` | **PASS, 303 of 303** (10.0 min) | **PASS, 303 of 303** (11.1 min) |
| `clickthrough_truncatedreg.yaml` | **PASS, 183 of 183** (10.0 min) | **PASS, 183 of 183** (10.0 min) |

- **Builds:**
  - **2.7.41:** `Built:` 23:37:16 → 00:36:51 UTC, the `.jmo` with 48 entries and no development file;
  - **28.14:** 00:36:51 → 01:22:30 UTC (R 4.6.0), 49 entries, `README.md` added as R 4.6 installs it;
  - then 2.7.41's build reinstalled.

  `%APPDATA%\jamovi` outside `modules` was snapshotted before the first install and restored at the end, byte for byte identical. The display was held for the whole task.
- **`test_local()`,** pinned, after the estimator changes and again after the runner changes: 956 tests, 50,356 expectations, 0 failed, 0 errors, the 8 known skips; 19.3 and 19.4 min (jmvcore 2.7.35).

### T6 result (the fresh-clone gate, 2026-11-08 and 2026-11-09)

**Status: passed; approved by the owner 2026-11-09.** A new session, given only the repository and the gate's instructions, cloned `dev-0.9` at `8db7d55` (release step 1: version 0.9.0, the README and NEWS) into a folder of its own and built its own validation library (`RM_VALIDATION_LIB` set to a new folder; 75 of 75 packages at their pinned versions, 92.9 s; the main library unchanged). It reran scripts 56 to 61 into a scratch folder named by `RAIDERMETRICS_REF_DIR` (Section 4, "Rerunning the pipeline (T6)"), ran `test_local()`, and built, installed and ran the full UI suite in both series from the clone. **Every check passed.** The clone committed nothing and pushed nothing.

- **The scripts:** the grid 4,017 of 4,017, the edge cases 637 of 637, the classification 18 of 18; script 61's 103,000 indicators all agreeing, its 7,500 statistics within the rule (largest relative difference $9.41 \times 10^{-10}$), no failed fit; 27 outputs byte-identical, the other nine differing only where Section 4 says.
- **`test_local()`** (jmvcore 2.7.35), pinned: 956 tests, 50,356 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips; 23.0 min.
- **The installs** (hard rules 2 and 7): 2.7.41, `Built:` 01:46:01 → 03:57:25 UTC (2026-11-09), 48 entries; 28.14, → 06:05:19 UTC (R 4.6.0), 49 entries, the same plus `README.md`; the 2.7.41 build reinstalled at the end, → 08:15:18 UTC, 48 entries. Each install ended "Module installed successfully"; the generated files differed from HEAD only in line endings and were checked out again.
- **The UI suite,** 206 items, the same counts in both series:

  | Item file | Items | Checks |
  |---|---|---|
  | `clickthrough_ols.yaml` | 22 | 236 |
  | `clickthrough_binreg.yaml` | 17 | 206 |
  | `clickthrough_ordreg.yaml` | 24 | 364 |
  | `clickthrough_mnreg.yaml` | 25 | 431 |
  | `clickthrough_fracreg.yaml` | 22 | 343 |
  | `clickthrough_poissonreg.yaml` | 31 | 599 |
  | `clickthrough_nbreg.yaml` | 32 | 585 |
  | `clickthrough_tobitreg.yaml` | 17 | 303 |
  | `clickthrough_truncatedreg.yaml` | 16 | 183 |
  | **Total** | **206** | **3,250** |

  **2.7.41: PASS, 3,250 of 3,250, 125.0 min. 28.14: PASS, 3,250 of 3,250, 128.0 min.** No NOT RUN, failed check, reverted option or screenshot timeout; the suite's restore of `%APPDATA%\jamovi` was identical after each.
- **The task's snapshot** of `%APPDATA%\jamovi` outside `modules` (1,757 files) was restored at the end, identical byte for byte. The awake log has 3,662 rows, every one session 1; one station change (RDP to the console) came at the start, before the UI part, and from the start of the 2.7.41 run on every row is the console, Active, desktop `Default`, no LogonUI.

**T6's 20 documentation findings,** all fixed in T7 (documentation-only: Markdown files and script comments):
1. TOBIT_SPEC had no "Rerunning the pipeline" subsection: added to Section 4, with this gate's comparisons;
2. CLAUDE.md's `--only` list stopped at `nbreg`: `tobitreg` and `truncatedreg` added;
3. CLAUDE.md said "all seven item files": now nine;
4. CLAUDE.md and this specification said "planned for version 0.9": now version 0.9.0;
5. CLAUDE.md spoke of the date in `DESCRIPTION`, which has no Date field: the version in `DESCRIPTION`, the version and date in `jamovi/0000.yaml`;
6. CLAUDE.md's gate step gave no `npm ci` command: the portable `npm.cmd`;
7. the pinned `test_local()` command named no script in the repository: CLAUDE.md now says to write the one-line script outside it and pass its full path;
8. CLAUDE.md's list of unnumbered validation libraries lacked `limreg_r_lib.R`;
9. CLAUDE.md's "Before 1.0.0" omitted the Tobit and truncated R equivalent block;
10. CLAUDE.md's list of the UI suite's sources was incomplete: every estimator now named;
11. the `DeprecationWarning` in the 2.7.41 install output: CLAUDE.md, hard rule 2, says it is jamovi's own;
12. the README's install steps named `raidermetrics_0.8.0.jmo` and seven analyses: now 0.9.0 and nine;
13. this specification dated T5 by UTC (2026-11-09): now the local date, 2026-11-08;
14. Section 4's heavy-truncation case and Section 7 still spoke of prepared files: now the data generated at run time;
15. Section 3's R equivalent named test 8 for the blocks: test 9;
16. the users of `limreg_r_lib.R`: 56, 57b, 59 and 61, in this specification and the library's header;
17. "(T7)" for README parts written in release step 1;
18. script 61's header had no "Reads" line: `validation/data/sim_ols_pw.csv`, always the committed copy;
19. script 57b's header now says that the script stops on any disagreement with 57's codes, so a completed run means all agree (its output unchanged);
20. `uitest/README.md`'s "Files" table lacked `lib/hold_awake.ps1`.

### I0 result (2026-11-09)

**Status: done; the decisions ID1 to ID15 (Section 0) are for the owner to settle.** Branch `dev-0.10` from `main` at `release-0.9.0` (`bcbecbd`). No module code was changed: the package's functions were called as they are, and the two departures I0 proposes (ID5, ID6) were tried in the exploration's own code.

**Sources.** Nine files in `validation/exploration/`:
- `i0_r_data.R` draws the exploration data in R (seed 51261027), so that Stata and R read the same values.
- `i0_stata_intreg.do` and `i0_stata_fail.do` run in Stata 19 SE in batch mode; their recording programs, adapted from T0's, are in `i0_stata_lib.do`.
- `i0_r_intreg.R`, `i0_r_existence.R`, `i0_r_fail.R` and `i0_r_mc.R` run in R 4.5.3, from the validation library: haven, pkgload and lpSolve, already pinned. survival 3.8-6 is R's own.
- `i0_lib.R` holds the shared functions:
  - the proposed rule, `i0_rule()`;
  - the program with ID6's correction, `i0_existence()`;
  - the boundary test, `i0_boundary()`;
  - the independent verdict, `i0_indep()`;
  - the package's engine as it stands, `i0_pkg_fit()` and `i0_pkg_vcov()`;
  - survreg, `i0_survreg()`.

  `limreg_fit()` has no interval model yet, so the engine is given Section 1's rows directly.

**Where the outputs go.** Every script writes only to the folder named by `I0_OUT`, here `%USERPROFILE%\Desktop\jamovi_dev\i0_work`, outside the repository:
- the data: `i0_mixed.dta`, `i0_edge.dta`;
- Stata: `i0_stata_results.dta`, `i0_stata_pred.dta`, `i0_stata_fail.dta`, and the scripts' own logs;
- R: `i0_r_compare.csv`, `i0_r_behavior.csv`, `i0_r_margins.csv`, `i0_r_teaching.csv`, `i0_exist_samples.csv`, `i0_exist_summary.csv`, `i0_exist_disagree.csv`, `i0_exist_fail.dta`, `i0_stata_fail_summary.csv`, `i0_mc_indicators.csv` and `i0_mc_summary.csv`.

The three Stata batch logs (two runs of `i0_stata_intreg.do`, one of `i0_stata_fail.do`) were scanned as CONVENTIONS 7 says. Each held the serial number once and each banner line once; nothing else did: 0 in the working tree, in `I0_OUT` and in the 204 revisions. They were deleted.

**How numbers are traced:**
- **[ist: case, quantity]**: a row of `i0_stata_results.dta`;
- **[icmp: case, quantity]**: rows of `i0_r_compare.csv`;
- **[ibeh: case, tool]**: a row of `i0_r_behavior.csv`;
- **[img: estimates, type, statistic]**: rows of `i0_r_margins.csv`;
- **[iex]**, **[iex: design]**: `i0_exist_summary.csv`; **[iex: samples]**: `i0_exist_samples.csv`; **[iex: disagree]**: `i0_exist_disagree.csv`;
- **[ifail: code]**: `i0_stata_fail_summary.csv`;
- **[imc: design, fit]**: `i0_mc_summary.csv`;
- **[iteach]**: `i0_r_teaching.csv`.

**The exploration data** (`i0_r_data.R`):
- **The mixed data.** On `sim_ols_pw`'s 2,000 rows: $y^* = 1 + 0.5x_1 - 0.4x_2 + 0.3\,\text{Middle} + 0.6\,\text{High} + \varepsilon$, with $\varepsilon = 0.5a_g + \sqrt{0.75}\,u$ as in T0. Each row is drawn as one of four kinds:
  - an exact value: 308 rows;
  - an interval of width U(0.5, 3) holding $y^*$: 756;
  - no lower bound, the upper $y^*$ + U(0, 1.5): 472;
  - no upper bound: 464.
- **The edge cases,** each on its own rows. They are listed with their results in finding 4.

**Findings.**

1. **Stata's `intreg`** [ist: i_band*, i_mix*]:
   - **On the bands of `sim_tobit`:** N 2,000, of which 0 exact, 583 with no lower bound, 171 with no upper bound and 1,246 intervals.
     - It converges in 5 iterations at the tight tolerances, and in 4 at its defaults, to the same $\ell$ = −3282.401751.
     - $\ell_0$ = −3450.017642, the constant-only fit.
     - LR 335.23 under OIM. Wald under robust SEs (328.81), clustered SEs (115.50) and probability weights (269.68; 94.80 clustered).
     - Under robust SEs the objective is labelled a pseudolikelihood even without weights.
     - z statistics; $\ln\sigma$ as `lnsigma:_cons`.
   - **On the mixed data:** 308 exact, 472 and 464 open on one side, 756 intervals; $\ell$ = −1784.661075, LR 521.98.
2. **The package's engine reproduces every fit** [icmp], under the decision rule with the correlation-scale covariance rule (CONVENTIONS 7):
   - **The comparisons:** the bands and the mixed data, each model-based, robust, clustered, weighted (robust) and weighted clustered.
   - **450 of 450 values pass, the largest difference $1.9 \times 10^{-14}$.** By quantity:
     - $b$ and $\ln\sigma$: $2.8 \times 10^{-15}$;
     - $V$'s diagonal: $1.6 \times 10^{-14}$; its off-diagonal elements on the correlation scale: $1.9 \times 10^{-14}$;
     - $\ell$: exact; $\ell_0$: $2.6 \times 10^{-16}$; the LR and Wald statistics: $5.4 \times 10^{-15}$.
   - **The R reference** (`limreg_r_lib.R`): 430 of 430, within $1.7 \times 10^{-14}$.
   - **survreg** (ID10):
     - $b$ and $\ln\sigma$ within $1.5 \times 10^{-15}$ (bands) and $5.7 \times 10^{-11}$ (mixed, its default tolerance);
     - the model-based variance within $2.4 \times 10^{-15}$ and $4.6 \times 10^{-12}$;
     - **its robust and clustered variances are wrong for interval-censored rows:**
       - for those rows its dfbeta residuals differ from the reference's $SH^{-1}$ by up to 0.0083, against values up to 0.025;
       - their column sums at the maximum are −1.34 (the intercept) to 1.04, where they should be 0;
       - the rows with no lower or no upper bound agree within $3.5 \times 10^{-17}$;
       - with Stata's $n/(n-1)$ and $G/(G-1)$, its robust variances are off by up to 11.8% (bands) and 0.13% (mixed), and its clustered variances by up to 639% and 43% [icmp: survreg_dfbeta, survreg_dfbeta_colsum, survreg_Vdiag_mult].
3. **Rows with both bounds missing, lower above upper, lower = upper** [ibeh: ed_missing, ed_order; ist]:
   - **Both missing:** Stata drops them without a message (N 195 of 200).
   - **Lower above upper:** "observations with lo > hi not allowed", r(498).
   - **Lower = upper:** counted as uncensored, an exact value.
4. **The existence and edge cases** [ibeh: every case and tool; ist]. The counts are exact / interval / no lower / no upper.

   | Case | Rows | The rule (ID5) | The package as it stands | survreg | Stata (tight; defaults where different) |
   |---|---|---|---|---|---|
   | `ex_sig0`: every interval holds 0.5 + x1 | 0/10/0/0 | `interval_fit` | program `perfect_fit`; its Newton reports "converged", $\ell = -3.5 \times 10^{-21}$ | no warning, $\ell = -3.0 \times 10^{-10}$ | r(430), $\ell$ = 0, rank($\hat V$) 0 |
   | `ex_const`: one bound, 0.6, for every row | 0/0/37/163 | `scale_not_identified` ($D$ = 0) | step 0 `no_uncensored`; program `perfect_fit` (ID6); Newton singular | "initial iteration failed" | r(459) "lo and hi collinear with independent variables" |
   | `ex_gap`: no lower bound at 0 or no upper at 1, none between | 0/0/38/262 | `scale_not_identified` ($D$/scale −1) | step 0; Newton at the step limit, $\ln\sigma$ 13.2 | "Ran out of iterations", $\ln$ scale 6.3 | r(459), the same message (its starting values' regression) |
   | `ex_cs`: current status, cut ~ N(1, 1) | 0/0/118/182 | exists ($D$/scale 0.49) | **step 0 rejects a fit that exists** | fits | fits |
   | `ex_cs2`: current status, cut 0 or 1 | 0/0/63/237 | exists (0.31) | **step 0 rejects; its Newton stops singular at $\ell = 300\log 0.5$** | fits | fits |
   | `ex_pf`: 30 exact values on a plane, 70 intervals around it | 30/70/0/0 | `perfect_fit` | `perfect_fit`; Newton singular, $\ell$ 500.9 | no warning, $\ell$ 119.9 | r(430), $\ell$ 335.1 |
   | `ex_pf_neg`: one interval moved off the plane | 30/70/0/0 | exists | fits | fits | fits |
   | `ex_lev`: a level of 20 rows, all with no lower bound | 48/105/90/77 | `separation_combination` (ID5: the level dropped with a WARNING) | program `separation_combination`; **Newton "converged", max \|b\| 9.5** | **no warning,** 5.9 | **"converged", rc 0, max \|b\| 8.05, no message** (defaults 5.37) |
   | `ex_split`: $e^{x_2}$ on the rows with no lower bound, 0 elsewhere | 48/105/70/77 | `separation_split` | program `separation_split`; **Newton "converged", 120** | **no warning,** 62.8 | **"converged", rc 0, 96.3, rank($\hat V$) 1** (defaults 53.2, rank 5) |

5. **The verification of the rule** (`i0_r_existence.R`, pinned, 8 workers, 936.2 s; seeds 51361027 + 1000(k − 1) + r) [iex]:
   - **The setup:** 12 designs of 1,000 samples on `sim_ols_pw`'s first $n$ rows, every one full rank. The designs are in the script's header: bands, current status, mixed rows, intervals only, weights, an open level and the intercept only, $n$ = 8 to 200.

   | Design | Data | Exists | $\sigma \to 0$ | $\sigma \to \infty$ | Separation | Perfect fit | Agree |
   |---|---|---|---|---|---|---|---|
   | 1 | six bands, n 8 | 986 | 12 | 0 | 2 | 0 | 1,000 |
   | 2 | six bands, f1, n 15 | 987 | 0 | 0 | 13 | 0 | 1,000 |
   | 3 | three wide bands, n 15 | 633 | 367 | 0 | 0 | 0 | 1,000 |
   | 4 | current status, n 12 | 514 | 454 | 26 | 6 | 0 | 1,000 |
   | 5 | current status, f1, n 25 | 724 | 153 | 3 | 120 | 0 | 999 |
   | 6 | nearly one cut, n 200 | 731 | 0 | 269 | 0 | 0 | 1,000 |
   | 7 | cut 0 or 1, n 15 | 680 | 222 | 93 | 5 | 0 | 998 |
   | 8 | mixed rows, n 8 | 762 | 113 | 0 | 0 | 125 | 1,000 |
   | 9 | intervals only, n 8 | 794 | 206 | 0 | 0 | 0 | 999 |
   | 10 | current status, weighted, n 15 | 709 | 264 | 24 | 3 | 0 | 1,000 |
   | 11 | three bands, f1, an open level likely, n 24 | 311 | 26 | 0 | 663 | 0 | 1,000 |
   | 12 | current status, intercept only, n 8 | 684 | 261 | 53 | 2 | 0 | 1,000 |
   | **Total** | | **8,515** | **2,078** | **468** | **814** | **125** | **11,996** |

   - **The independent verdict:** a Newton fit on the R reference's likelihood, and BFGS polished by Newton, the better kept. A sample has a maximum when that fit converges with a non-singular information, its $\ell$ is below 0 by more than $10^{-8}$ without an exact value (the supremum at $\sigma \to 0$), and, with half-lines only, its $\ell$ exceeds the probit's (`glm()`), the supremum at $\sigma \to \infty$.
   - **The 4 disagreements** are all "exists" by the rule and stops by the independent optimizer. Each is resolved by its profile likelihood (maximized over $b$ at $\ln\sigma = -6, \ldots, 8$) and by the package's Newton at 2,000 steps [iex: disagree]:
     - design 5, replication 544; design 7, 785; design 9, 874: interior maxima, the package converging (stationarity $10^{-10}$ to $10^{-12}$);
     - **design 7, replication 349: a maximum $1.2 \times 10^{-8}$ above the probit supremum,** the profile flat within $3 \times 10^{-6}$ from $\ln\sigma = 1$ to 8, and the package stopping stationary ($10^{-9}$) with a singular information. ID7's `maximum_near_boundary` case.
   - **Open levels:** 842 samples have a level whose rows are all open on one side, and none of them has a maximum. 796 are reported as separations, 46 as $\sigma \to 0$.
   - **The boundary test's margin:** $D$ relative to its terms is at least $1.9 \times 10^{-6}$ where a maximum exists (5 samples below $10^{-4}$) and at most $-4.6 \times 10^{-6}$ where none does [iex: samples].
6. **What the tools do without a maximum** (the same 12,000 samples) [iex; ifail]:
   - **The package as it stands:**
     - its step 0 rejects all 6,001 samples with half-lines only, **4,043 of which have a maximum**;
     - its Newton (300 steps) **reports "converged" on 2,182 samples without a maximum** (785 separations, 1,393 at $\sigma \to 0$, 4 at $\sigma \to \infty$);
     - it fails on 176 that have one (ID7);
     - its uncorrected program rejected no sample that has a maximum (ID6).
   - **survreg gives no warning on 2,063 samples without a maximum** (1,238 at $\sigma \to 0$, 799 separations, 26 at $\sigma \to \infty$). On 226 samples that have one, it says "Ran out of iterations and did not converge".
   - **Stata** (`i0_stata_fail.do`, 73 samples, 3 per design and code; 788.5 s of fitting):
     - at the tight tolerances, r(430) "convergence not achieved" on every perfect fit (3), $\sigma \to \infty$ (18) and $\sigma \to 0$ (30);
     - **"converged", rc 0, on 9 of the 22 separations** (max \|b\| up to 17.7);
     - at its defaults, also "converged" on 10 separations (max \|b\| up to 53.8) and **6 of the 30 samples at $\sigma \to 0$**.
7. **Marginal effects** [img; ist]:
   - **What `intreg`'s `predict` and `margins` take.** `intreg` has no model limits, so `predict` and `margins` take the limits the user writes: `e(a,b)`, `ystar(a,b)` and `pr(a,b)`, with numbers or variables.
     - A missing value is infinite: Stata's row predictions with the band variables as limits equal the formulas with missing taken as infinite, within $7.7 \times 10^{-15}$ on all 2,000 rows.
     - `e(marginsok)` is "default XB Pr E YStar". `margins` without `predict()` gives the linear prediction, so `margins, dydx(*)` returns the coefficients.
   - **At fixed limits (0, 15),** after the band fit (model-based, robust, weighted): 216 values. The package's `limreg_margins()` reproduces Stata's `margins`:
     - `xb`: within $4.1 \times 10^{-15}$;
     - `ystar` and `e`: within $3.6 \times 10^{-10}$ (estimates) and $7.1 \times 10^{-8}$ (variances);
     - `pr()`'s AMEs and MEMs: $1.7 \times 10^{-6}$ and $3.2 \times 10^{-6}$, `margins`' numerical derivatives, as T0 found for Tobit (Section 1). 208 of the 216 values pass.
   - **With the band variables as limits:**
     - the AMEs and average predictions use each row's own limits (within $3.3 \times 10^{-7}$ and $2.1 \times 10^{-16}$);
     - **`atmeans` uses row 1's limits (3 and 6), silently:** its MEMs equal Stata's own MEMs at (3, 6) exactly, and `r(at)` lists only the covariates;
     - the MEMs averaged over each row's own limits differ from them by 14% (`ystar`), 593% (`e`) and 1,266% (`pr`, the sign reversed).
   - **What a per-row limit would mean.** Each row's own band as $(a, b)$ asks for the mean within that row's band, a different question in every row. A student asking for "the effect of x1 on the expected contribution, with 0 and 15 counted as 0 and 15" means the fixed limits (0, 15). Hence ID8.
8. **The panel** (ID2 to ID4, ID9). Stata's handling of the bounds (finding 3) and its header counts (finding 1) are what the Bound Summary and the rejections follow. No case in I0 called for truncation: Stata's `intreg` has none, and the estimator keeps the truncation interval should one be needed.
9. **The teaching note: interval regression against OLS on the band midpoints** [iteach]. On `sim_tobit`, OLS takes the bands' midpoints (1.5, 4.5, 8, 12.5), with 0 for "no contribution" and 15 for "at the limit". The design's true values are 2.0, −1.6, 1.2 and 2.4, and $\sigma$ = 7.03.

   | Estimate (SE) | x1 | x2 | Middle | High | $\sigma$ |
   |---|---|---|---|---|---|
   | Interval regression on the bands | 1.786 (0.171) | −1.853 (0.130) | 1.630 (0.395) | 2.969 (0.435) | 7.15 |
   | OLS on the midpoints (classical; HC1) | 1.083 (0.108; 0.106) | −1.127 (0.080; 0.075) | 0.971 (0.251; 0.250) | 1.604 (0.278; 0.281) | 4.86 (RMSE) |
   | Tobit on the exact `contrib_pct` | 1.805 (0.170) | −1.853 (0.129) | 1.604 (0.391) | 2.955 (0.431) | 7.14 |
   | OLS on the exact `contrib_pct` | 1.114 (0.107) | −1.138 (0.080) | 0.964 (0.250) | 1.628 (0.277) | |

   - **What a student would see:** the midpoint slopes are 54% to 61% of interval regression's, about 40% smaller, with SEs smaller in the same proportion, so the z statistics are close (x1: 10.1 against 10.4). The midpoint fit is as confident about a much smaller effect.
   - **The cause is the open bands, not the banding.** OLS on the exact values gives nearly the midpoint fit's slopes (1.114 against 1.083). Interval regression on the bands gives nearly Tobit's on the exact values (1.786 against 1.805), with SEs only 0.8% larger. Banding costs little information here; treating "0" and "15" as values costs the 38% of rows that are censored.
10. **The Monte Carlo** (`i0_r_mc.R`, pinned, 8 workers, 25.9 s; 500 replications per design) [imc]:
    - **24,000 interval indicators. The package's engine and the R reference agree on every one, and no fit failed.**
    - **Design A,** `sim_tobit`'s generator in its bands, with the errors' cluster component:
      - clustered SEs cover 0.910 to 0.946, weighted 0.914 to 0.940;
      - model-based and robust SEs cover the coefficients of x1 and the levels at 0.930 to 0.956;
      - they under-cover x2 (0.58), the intercept (0.52) and $\ln\sigma$ (0.70), which move with the cluster component, as in script 61's design A.
    - **Design B** (n 100, independent errors): 0.928 to 0.952.
    - **Design C** (current status, n 500): 0.936 to 0.966.
    - The rule accepted every sample of B and C. Its rejections at small $n$ are in finding 5.
11. **Additions for I1 (ID12's scripts, by the roles of 56 to 61), and the click-through items.**
    - **The data (56's role):** `sim_tobit` unchanged. A validation-only data set with exact values, intervals and both half-lines, on `sim_ols_pw`'s x1, x2, f1, cluster_id and w (I0's mixed design), with a seed rule as script 56's.
    - **The edge cases (57's and 57b's roles):**
      - I0's cases (`ed_missing`, `ed_order`, `ex_sig0`, `ex_const`, `ex_gap`, `ex_cs`, `ex_cs2`, `ex_lev`, `ex_split`, `ex_pf`, `ex_pf_neg`) and a maximum near $\sigma \to \infty$ (design 7, replication 349's data);
      - for each, Stata's behavior, `limml`'s fit where a maximum exists, and R's classification by the rule, with $D$ and the program's value.
    - **The reference grid (58's and 59's roles):**
      - `intreg` on the bands and on the validation data, with every SE and weight case, $\ell_0$ and the model test;
      - the margins at fixed limits, (0, 15), (0, ·) and (·, 15), computed in Mata from the analytic formulas, as T2's are, with `margins` recorded as behavior;
      - the Bound Summary's counts.
    - **The comparisons (60's role):** the grid and the edge cases under the decision rule, and the tools' behavior table.
    - **The Monte Carlo (61's role):** designs A and C here, 500 replications each, every indicator agreeing between the package and the reference, and the rule's rejection rate on one small-$n$ design.
    - **57a:** `limml` unchanged.
    - **The click-through items (`uitest/clickthrough_intreg.yaml`):**
      1. the defaults on `sim_tobit`'s bands, with the Bound Summary (0, 1,246, 583, 171);
      2. each SE type;
      3. weights;
      4. the marginal effects: off; then with the limits 0 and 15, each statistic alone, all four with the comparison table, AME and MEM;
      5. Scale and the summary, off and on;
      6. the bounds in the wrong boxes (`bounds_order`);
      7. a row with both bounds missing (data edit);
      8. rows with lower = upper (data edit);
      9. a level whose rows all lack a lower bound (the WARNING);
      10. a covariate splitting the rows (`separation_split`);
      11. `interval_fit` and 12. `scale_not_identified` on data generated at run time (as Tobit's item 11);
      13. current status data generated at run time, which fit;
      14. the confidence level;
      15. few clusters;
      16. jamovi's data-level weights;
      17. syntax mode;
      18. a file saved and reopened;
      19. the Data Library;
      20. a timed item.
12. **Mistakes in I0's own scripts,** found and fixed before the results above. None affected a reported number.
    - `efit` dropped the quotes of a string condition (r(133)); the do-file uses one indicator per case.
    - The independent Newton alone, from the midpoint start, stalled below an existing maximum on 2 of 480 trial samples; the independent verdict now takes the better of two routes.
    - The survreg call passed a zero-column matrix for the intercept-only design 12, so survreg's results for that design were invalid in the first full run. The verification was rerun in full after the fix, with the same verdicts by design.
    - A teaching-table index stopped `i0_r_intreg.R` before it wrote that table.
    - `i0_stata_intreg.do`'s programs were moved into `i0_stata_lib.do` after its run. It was run again: every recorded value is identical apart from the run times, and the R comparison file is byte-identical.
13. **Run times on this machine:**
    - `i0_r_data.R` 1.5 s;
    - `i0_stata_intreg.do` 36.3 s;
    - `i0_r_intreg.R` 15.0 s;
    - `i0_r_existence.R` 936.2 s pinned (the first full run 920.2 s);
    - `i0_stata_fail.do` 788.5 s of fitting;
    - `i0_r_mc.R` 25.9 s pinned.

    Every R script's namespace check passed.

### I2 result (2026-11-09)

**Status: done.** Stage A passed with no failure and nothing needing a decision, so Stage B followed without a stop (CLAUDE.md, "Phase template").

- **The scripts:** 62, 63, 63b, 64, 65 and 66, as Section 4 specifies.
  - `limreg_r_lib.R` gains the interval model in `lim_rows()`, an option for the program's corrected objective (`lim_lp_exists(point_term = "if_points")`; the default unchanged) and the boundary test `lim_boundary()` (`glm()`'s weighted probit, polished by up to five Newton steps).
  - **Script 67, the Monte Carlo, comes in I3.** It compares the package's interval fit with the R reference, and the package has no interval model before I3 (the phase template puts the Monte Carlo in phase 3, as script 61 came in T3).
- **The library change leaves 56 to 61 as they were.** Scripts 57b and 59, rerun into a scratch folder against copies of their committed inputs, gave all 17 of their outputs byte-identical. Script 61, rerun pinned (151.5 s), gave all four byte-identical. Nothing under 56 to 61, their outputs, their references or the bundled data changed (`git diff` empty).

**Stage A** (`RAIDERMETRICS_REF_DIR` = `jamovi_dev\i2_scratch\stageA`, outside the repository):
- **Script 62:**
  - the first seed, 51761027, met the seed rule (largest |z| 0.93, `cs:x2`);
  - the mixed outcome has 307 exact rows, 796 intervals, 442 with no lower bound and 455 with no upper bound; the current-status outcome has 996 and 1,004;
  - `ex_wflip` was built on the stream's second try: $D$ over its scale +0.302 unweighted, −0.00629 with the weights (the owner's addition 1);
  - 8 of 8 read-back checks.
- **Fixes to my own drafts, each caught by a run:**
  - script 63's term pattern missed `limml`'s free parameter `/lnsigma`, which left every judged case's ln σ unmatched (60 rows); it now matches "lnsigma" anywhere, as script 58's `canon` does;
  - script 63's message scan read `r(eof)` after posting, which clears `r()`; it is now read first, as T0's was;
  - the boundary test, from `glm()` alone, gave `ex_const` (one common bound, $D = 0$ in exact arithmetic) a $D$ over its scale of $1.65 \times 10^{-11}$, a factor of 6 under the threshold; with the Newton polish it is $-6.2 \times 10^{-18}$;
  - the R reference's Newton stalled on `ex_near` from the midpoint start ($\ell$ −10.40); 63b now retries from BFGS and reaches $\ell$ = −2.761304004, `limml`'s value.

**Stage B** (into the repository; one at a time):

| Script | Time |
|---|---|
| 62 | about 9 s |
| 63 | 64.7 s |
| 63b | 4.0 s |
| 64 | 50.4 s |
| 65 | 2.6 s |
| 66 | 5.8 s |

- **The reference grid** (script 64 against script 65): **6,048 of 6,048 pass.**
  - Coefficients and $\hat V$ agree within $1.9 \times 10^{-14}$, the off-diagonal elements on the correlation scale within $1.5 \times 10^{-14}$.
  - $\ell$, $\ell_0$, the tests, AIC and BIC agree within $5.9 \times 10^{-15}$; the Bound Summary's counts exactly.
  - Every margin at every limit set agrees: estimates within $4.7 \times 10^{-14}$, variances within $3.7 \times 10^{-12}$.
  - Every `limml` polish converged (standardized gradient at most $3.5 \times 10^{-14}$) and agreed with `intreg` ($\ell$ within $2.0 \times 10^{-16}$, $b$ within $1.2 \times 10^{-10}$).
- **The edge cases:**
  - **the classification** (63b against 63's codes): **24 of 24**;
  - **the judged cases** (`limml` against 63b's R reference): **358 of 358**, within $5.2 \times 10^{-13}$ (a p-value; the estimates within $1.1 \times 10^{-13}$);
  - **reported:** `intreg` where it reaches the maximum, and `ex_near`. 136 of 141 agree; the 5 others are `ed_fewcl`'s SEs, where `intreg` with 3 clusters and 6 parameters posts a $\hat V$ of rank 2, with missing slope SEs and an intercept SE of 2.64 against 0.78. The judged `limml` SEs there agree with R's.
  - **`ex_near`:** `intreg` reports "converged" (max |b| 72); `limml` and the R reference reach the same $\ell$, −2.761304004, with $D$ over its scale $1.90 \times 10^{-6}$, I0's value for the same sample.
- **survreg (reported):**
  - $b$ and $\ln\sigma$ within $4.2 \times 10^{-15}$; model-based SEs within $1.1 \times 10^{-15}$;
  - its robust SEs ($\times\, n/(n-1)$) are 5.8% off on the bands and 0.06% on the mixed data, **but within $3.3 \times 10^{-15}$ on the current-status data**, which has no row with both bounds. That isolates Section 10's dfbeta defect to interval-censored rows.
- **Stage A against Stage B:**
  - all 19 R outputs byte-identical (the 13 `.rds` reference files, 63b's, 65's and 66's CSVs);
  - the Stata `.dta` files and the data files equal in every value;
  - the data CSVs byte-identical.
- **Files:** 15 reference files in `validation/reference/`, recorded in `SHA256SUMS` (210 lines) and marked read-only; the validation data `validation/data/sim_interval.{csv,dta}` and `sim_interval_edge.{csv,dta}`; the outputs `63b_r_interval_edge.csv`, `65_r_interval_crosscheck.csv`, the four `66_*.csv`, and the do-files' `log using` logs.
- **The serial-number scan** (CONVENTIONS 7) of the batch logs: each held the serial number and each banner line once; nothing else did (0 in the working tree, the scratch folders and the 207 revisions). The batch logs were deleted.
- **Targeted tests,** pinned (jmvcore 2.7.35): the hash tests and the two limreg test files that use the reference library (`test-limreg-edge.R`, `test-limreg-lp.R`). 26 tests, 1,027 expectations, 0 failed, 0 errors, 0 skipped; 13.3 s.

### I3 result (2026-11-09)

**Status: done.** The owner approved I2 (with script 67 moved here) and added I1-D13 (bracket codes with cut points; Section 0), recorded before I3 began.

**The estimator** (hard rule 6; no `jmvcore`):
- **`R/limreg_checks.R`:**
  - `limreg_rows()` gains the interval model;
  - the existence program counts the points' +1 only with a point (ID6), and reports `interval_fit` for $d_h > 0$ without one;
  - new functions:
    - `limreg_interval_limits()`, the margins' limits, either or both;
    - `limreg_interval_bounds()`, the bounds from two variables or from a bracket code;
    - `limreg_bounds_order()`;
    - `limreg_levels_open()`;
    - `limreg_interval_boundary()`, the weighted probit at $h = 0$, $D$, its relative value and $s_c$;
    - `limreg_parse_cuts()`, `limreg_bracket_bounds()` and `limreg_bound_summary()`.
- **`R/limreg_ml.R`:** `limreg_newton_interval()`, Newton in Olsen's $(\delta, h)$ by the chain rule from $(\beta, \ln\sigma)$, as truncated regression's natural-parameter stage. It starts from the probit for half-line data and the midpoint otherwise, the other start as a fallback, then `limreg_newton()` for the information (ID7).
- **`R/limreg_fit.R`:**
  - `model = "interval"` with `lowerBound` and `upperBound`, or `bracketCode`, `cutPoints`, `bracketLowOpen` and `bracketHighOpen` (I1-D13); `maxIter` 2,000;
  - the outcome passed to `prep_sample()` is each row's number, missing where both bounds (or the code) are. So listwise deletion and the level drops carry the bounds with the rows, and no shared function changed;
  - the order of the checks as Section 3 gives it;
  - `maximum_near_boundary` for half-line data (I1-D8);
  - $\ell_0$ blank, with `ll0_no_maximum`, when the intercept-only model fails the rule;
  - `all_exact`, `me_limits_none`, `me_limits_order`;
  - the Bound Summary, the Brackets table, and `fit$boundary`, `fit$mode`, `fit$bounds` and `fit$natural`.
- **Fixes found in I3,** each by a test or the verification:
  - limits in the wrong order were still used for the average probability (NaN warnings): they are now not used at all;
  - a bound column missing in every row (every row open on one side) reaches R as logical, and was rejected as `bounds_not_numeric` in 19 of the verification's samples: it is now read as numeric missing (a test added);
  - `bounds_order`'s row number is an integer.

**Tobit and truncated regression (ID6):** their seven test files pass unchanged (the parity, edge, likelihood, program, convergence, headless and R-equivalent tests). The Tobit fit of `contrib_pct` gives $\ell$ = −4898.3813500479, T2's value.

**The tests** (`tests/testthat/`; helper `helper-intreg.R`):

| File | Tests | Expectations | Covers |
|---|---|---|---|
| `test-limreg-interval-parity.R` | 36 | 9,579 | I-1, I-2: every grid case of scripts 64 and 65 and every limit set |
| `test-limreg-interval-edge.R` | 4 | 431 | I-4: every edge case's code against 63 and 63b; the fits against `limml` and R; the notes; the diagnostics |
| `test-limreg-interval-misc.R` | 5 | 55 | I-5, I-6, I-8, and the margins' limits |
| `test-limreg-interval-brackets.R` | 6 | 136 | I-12: bracket mode equal to the two-variable fit and the band references exactly under every SE and weight case; the rejections; the text-order WARNING; both ends closed; the top open only; a missing code; a jamovi integer variable |

**Tests I-3, I-7, I-9 and I-10** (headless `intreg()`, `.init()`, the README's R equivalent, the data-level weights Notice) need the jamovi layer and the README block, so they come in I4, as T3 and T4 split them.

**Script 67** (pinned, 8 workers, 68.6 s):
- **500 replications: 84,000 interval indicators, 3,000 statistics and 500 design D codes, all agreeing between the package and the R reference** (the largest relative difference of a statistic $1.0 \times 10^{-11}$); no failed fit.
- **Rerun with 3 workers** into a scratch folder (122.7 s): all five outputs byte-identical.
- **Coverage (reported):**
  - **design A:** clustered SEs 0.896 to 0.948 (weighted 0.894 to 0.956). Model-based and robust SEs under-cover x2 (0.52 to 0.53), the intercept (0.56), $\ln\sigma$ (0.70) and the margins that move with them, as in script 61's design A (the errors' cluster component);
  - **design C:** 0.920 to 0.968;
  - **design D** (15 rows): 0.85 to 0.92.
- **Design D** had a maximum in every sample (with 15 rows and three parameters a band rejection is rare), so it compared codes but no rejection. The rejections are compared in the verification below.

**The I3 verification** (`validation/exploration/i3_interval_existence.R`, pinned, 8 workers, 1,635.6 s; outputs in `jamovi_dev\i2_scratch\i3`, outside the repository):
- **The samples:** I0's 12,000 (designs 1 to 12, their seeds unchanged) and 5,000 weighted ones: W1 to W4, I0's designs 4, 6, 7 and 12 with weights U(0.2, 5) unrelated to the outcome; W5, the sign-flip design, fitted with and without the weights. That is 18,000 fits.
- **A maximum exists in 13,269 fits, and the package converges on every one of them.** It needs at most 55 Newton steps (median 5). **`maximum_near_boundary`: 0 of 18,000** (the owner's addition 3), including I0's near-boundary sample (design 7, replication 349, $D$ over its scale $1.9 \times 10^{-6}$), which the fit in Olsen's parameters reaches. `information_singular`: 0; `not_converged`: 0.
- **The package's code equals the R reference's in 17,991 fits.**
  - The other 9 have no maximum by both. Two programs (lpSolve) show that each has both a direction with $d_h = 0$ (a separation) and one with $d_h > 0$ ($\sigma \to 0$), so both codes are right; the two solvers' optima pick different ones.
  - The weighted designs agree as the unweighted do: 3,997 of 4,000 fits for W1 to W4, and all 2,000 of W5.
- **The independent verdict agrees in 17,992 fits.**
  - In the other 8 the package converged where the independent optimizer stopped. The R reference's Newton started at the package's estimate converges at the same $\ell$ in 6 (standardized gradient at most $1.5 \times 10^{-11}$).
  - The remaining 2 (I0's 5/544 and 7/785) reach the same $\ell$ to 10 digits without meeting the reference's convergence rule; I0's profiles showed their interior maxima.
- **The owner's addition 1:** in W5 the weights change $D$'s sign in **530 of 1,000 samples**. The package and the reference both reject the weighted fit (`scale_not_identified`) and fit the unweighted one.

**`test_local()`,** pinned (jmvcore 2.7.35): 1,006 tests, 60,557 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips; 25.7 min.

### I4 result (2026-11-09)

**Status: done.** The owner approved I3, with tests I-3, I-7, I-9 and I-10 moved here.

**The jamovi layer:**
- `jamovi/intreg.{a,r,u}.yaml` (version 0.10.0, `compilerMode: tame`, `weightsSupport: none`, Econometrics after Truncated Regression); the binding `R/intreg.b.R` over `R/limreg_layer.R`, which gains the model "interval"; the generated `R/intreg.h.R` and `jamovi/0000.yaml`, with the analysis, the module description and the Data Library entry's new first words (I1-D12); `NAMESPACE` exports `intreg()`.
- Both entry modes, the Bound Summary, the Brackets table, the margins' limits (`meLowerOn`, `meLower`, `meUpperOn`, `meUpper`), the Notices and the syntax mode of Section 3. The choices made in I4 are in Section 3, "Settled in I4".
- **The estimator** (`R/limreg_checks.R`), two changes: `limreg_bracket_limits()`, the brackets' bounds from the cut points, now shared by the estimator and the layer's `.init()`; and the separation messages' data without anchoring rows (`anchored`, and the threshold as `value`). Tobit's results and messages are unchanged: its tests pass as they stood.
- **Syntax mode** writes a margins limit whenever its checkbox is on, even at its default value, and never while it is off, so `meLower = 0` appears with `meLowerOn = TRUE`, and no call holds `lower =` or `upper =`.

**Tests** (all pass):
- `test-limreg-interval-headless.R` (I-3, I-7, I-10): `.init()` on zero rows in both modes against `limreg_fit()`'s keys; seven grid cases (the five SE and weight cases and the three limit sets), AME and MEM, every table equal to `limreg_fit()`'s output exactly; the mixed and current-status data; bracket mode equal to the bounds exactly, with the Brackets table; the defaults; `me_limits_none` and `me_limits_order` with the other tables unchanged; `clearWith` read from the results and the `enable:` rules read from `intreg.u.yaml`; the footnotes, Notices and rejections word for word; syntax mode, three calls and the bracket call of Section 3, each run again; data-level weights.
- `test-limreg-interval-r-equivalent.R` (I-9): the README's block for the five SE and weight cases (coefficients, scale, Model Fit, the AMEs of all four statistics at 0 and 15), under the decision rule; and the two bracket lines, which rebuild `contrib_lo` and `contrib_hi` from the codes exactly.
- `test-messages.R` covers `R/intreg.b.R`.

**Every intreg code and the test that fires it** (H: `test-limreg-interval-headless.R`, which also checks the wording; the I3 files: E edge, M misc, B brackets):

| Code | Fired by | Tests |
|---|---|---|
| `weights_se_not_allowed` | weights under model-based SEs | H |
| `cuts_not_numeric`, `cuts_not_increasing`, `cuts_too_few` | "0, 3, six, 10"; "0, 3, 3, 10"; "" and "5" | H, B |
| `brackets_mismatch` | a code 99 not set as missing; then set missing, N 1,999 | H, B |
| `bounds_not_numeric` | the estimator on a text column (jmvcore refuses one in the analysis first); the wording through a mocked estimator | M; H (mock) |
| `bounds_order` | the bound variables swapped (1,246 rows); one row out of order | H, E |
| `separation_split` | `ex_split` (anchored); half-lines split by x1 (seed 52661028) | H, E |
| `separation_combination` | `ex_comb` (anchored); the same half-lines with x1 and x2 | H, E |
| `perfect_fit`, `interval_fit` | `ex_pf`, `ex_sig0` | H, E, M |
| `scale_not_identified` | `ex_const`, `ex_gap`, `ex_wflip` | H, E, M |
| `maximum_near_boundary` | `ex_near` stopped after 3 steps of each stage ($\sigma$ about 23 $s_c$); the results stay hidden (the analysis in error, no estimate in any table) | H |
| `information_singular` | the bands with x3 = x1 + noise of SD $10^{-6}$ (seed 52661029), stopped after 5 steps; with its own limit the same fit converges | H |
| `not_converged` | the bands stopped after 1 step; the singular kind through a mocked estimator | H, M |
| `level_open` | `ex_lev`, `ex_lev_up`; a one-row level open on each side | H, E |
| `reference_changed` | the first level absent; the first level open on either side | H |
| `bracket_text_order` | a text code | H, B |
| `rows_dropped` | a row with both bounds missing; a code set missing | H, E, B |
| `negative_weights_dropped`, `zero_weights_dropped` | one weight of each | H, E |
| `collinear_omitted`, `levels_absent`, `factor_single_level` | x3 = 2 x1; an unused level; a one-level factor | H, E |
| `few_clusters`, `wald_unavailable_rank` | I2's `ed_fewcl` (3 clusters, rank 2 against 5 coefficients) | H, E |
| `no_slopes` | no predictors | H |
| `ll0_no_maximum` | current status data whose cut moves with x1 (seed 52661027) | H |
| `ll0_not_converged` | a mocked intercept-only Newton: no interval sample reaches it (below) | H |
| `all_exact` | lower = upper = `contrib_pct` in every row: the coefficients equal OLS and the SEs OLS's times $\sqrt{(n-k)/n}$ | H, E |
| `me_limits_none`, `me_limits_order` | a statistic ticked with no limit; limits 15 and 0 | H, M |
| `non_finite`, `no_rows`, `too_few_observations`, `cluster_missing`, `too_few_clusters` | an infinite bound; x1 missing everywhere; 3 rows and 3 coefficients; Clustered without a variable; one cluster | H |
| `cov_not_numeric`, `weights_not_numeric`, `variable_not_found`, `variable_repeated` | jmvcore refuses these before `.run()`; the wording through a mocked estimator | H (mock) |
| `bad_argument` | `limreg_fit(model = "interval")` without bound variables (not reachable from the analysis) | `test-limreg-misc.R` |
| The layer's own: data-level weights, the unused cluster variable, the unused bound boxes (three forms) and code box, the coded bound, no predictors | each | H |

- **`maximum_near_boundary` never fired in I3's 18,000 fits,** as reported. Here the real estimator, stopped short on `ex_near`, gives it with ratio 22.8 after 9 iterations in all, and the analysis shows its message with every table empty.
- **`ll0_not_converged` cannot be reached on interval data:** shifting the open rows' bounds so that the intercept-only model's $D$ approaches 0 (down to $5.7 \times 10^{-8}$ relative), its fit in Olsen's parameters converged in at most 5 steps. Its footnote and the blank LR cells are tested with the intercept-only Newton mocked to stop.

**The README and NEWS:** the section "Interval Regression" (interval data and open bands, the two entry modes with the advice on "don't know" codes and text levels, the Bound Summary, the marginal effects at limits you set, existence, and the teaching table with its three rows and the owner's sentences, each figure recomputed with the package: 1.786, 1.083 and 1.114 for x1, 37.7% of rows open); "Interval regression in R" (`survival::survreg()` for the fit and the model-based variance, the sandwich by hand from the analytic score, the margins at `me_lower` and `me_upper`, and the two bracket lines with the other open-end cases); interval rows in "Stata equivalence", "Relation to R defaults" and the known behaviors; the stale "planned for a later version" statements corrected; NEWS 0.10.0. **Left for release step 1:** the version line and the analysis count ("Version 0.9.0 provides nine analyses", and the installation step's "nine"), `DESCRIPTION`'s description, and "How it was validated".

**Build and install into 2.7.41** (hard rules 2 and 7):
- `jmvtools::install()` reported "Module installed successfully", with only the known DeprecationWarning from jamovi's Python; `Built:` changed from 13:48:30 to 19:44:43 UTC, and to 19:50:56 UTC after the Label-column fix was rebuilt;
- the `.jmo` (49 entries) holds only the package `raidermetrics`, the eight bundled data files, `jamovi.yaml`, `jamovi-full.yaml` and the ten UI files; no development file;
- `%APPDATA%\jamovi` outside `modules` was snapshotted before the first install and restored at the end, byte for byte identical (1,757 files). The display was held awake throughout: 140 rows, one session (console, Active, desktop Default, no LogonUI).

**The screenshots** (the owner's I4 prompt), through `uitest/probe.mjs` with a step file outside the repository, at jamovi's own window size (1600 × 1000 pixels at this display's scaling), on `sim_tobit`'s bands with three code columns added (integer codes, the same with one 99, and text codes), in `jamovi_dev\reports\2026-11-09_I4_screenshots`: the panel in bracket mode with the Brackets group; the panel in two-variable mode; the results in bracket mode (Model Fit, Brackets, Bound Summary; then Coefficients and Scale); the mismatch from the unset 99, listing the seven levels; the text-order WARNING with the Brackets table in alphabetical order; and the marginal effects on E(y) and on Pr(0 < y < 15) with the comparison table.
- **Found by the screenshots:** jamovi imports an integer column as a Nominal integer whose level labels are its codes, so the Label column repeated the codes; it now shows a label only where it differs from its code (a test added). The same import makes `contrib_lo` and `contrib_hi` Nominal, which the coded-bound Notice reported correctly; the probe set them to Continuous, as in the bundled file.

**`test_local()`,** pinned (jmvcore 2.7.35): 1,030 tests, 61,611 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips; 20.9 min.

### I5 result (2026-11-09)

**Status: done.** The owner approved I4 with one change, made first (Section 0, "Settled at the I4 approval").

**The comparison footnote:** "the other effects respond less" in all three analyses (`R/limreg_layer.R`). `tobitreg` and `truncatedreg` move to version 0.10.0. The headless tests (`test-limreg-headless.R`, `test-limreg-interval-headless.R`) and the click-through checks of `clickthrough_tobitreg.yaml` and `clickthrough_truncatedreg.yaml` (item 4 of each) hold the new wording; NEWS says so.

**The error box over the dimmed Model Fit heading** is jamovi's own display: the suite's 2.7.41 screenshots of Tobit's `limits_order` and Binary Regression's weights rejection show the same overlap, and 28.14 draws the box clear of the heading. It stays.

**`uitest/clickthrough_intreg.yaml`:** the 23 items of Section 7, 383 checks, every number from `limreg_fit()` and every data-dependent message from a headless `intreg()` call (`text_source`).

**Runner additions** (CLAUDE.md, "UI suite": checked on the new item file, in both series):
- the action `missing_values: {column, values}`, which sets values as missing in a column's setup (Setup > Missing values > Add Missing Value; `lib/jamovi.mjs`, `missingValues()`). In 28.14 the condition list stays in a focus mode after a value is entered, and the panel's OK cannot be clicked until Escape ends it; found when item 22 failed in 28.14's first run (8 checks, the action's click timing out), probed step by step, and fixed. Every result below is from the final code;
- the check `{library_description: <entry>, contains: <text>}` (`libraryDescription()`);
- `run_syntax.R` exports the Bound Summary and the Brackets table; `--only intreg` in the usage text; `uitest/README.md` updated.

**The runs** (each a PASS with every check passed):

| Item file | Series | Items | Checks | Wall |
|---|---|---|---|---|
| `clickthrough_intreg.yaml` | 2.7.41 | 23 | 383 of 383 | 856 s |
| `clickthrough_intreg.yaml` | 28.14 | 23 | 383 of 383 | 902 s |
| `clickthrough_tobitreg.yaml` | 2.7.41 | 17 | 303 of 303 | 619 s |
| `clickthrough_tobitreg.yaml` | 28.14 | 17 | 303 of 303 | 621 s |
| `clickthrough_truncatedreg.yaml` | 2.7.41 | 16 | 183 of 183 | 600 s |
| `clickthrough_truncatedreg.yaml` | 28.14 | 16 | 183 of 183 | 567 s |

The Tobit and truncated files do not use the runner's new code; their runs are from before its 28.14 fix and stand. Earlier runs are not counted: in 2.7.41, items 1, 19, 22 and 23, then the whole file (383 of 383, before the 28.14 fix); in 28.14, the file's first run (375 of 383, item 22's step 2 failing) and item 22 alone three times while the fix was found (fail, fail, pass).

**Builds** (hard rules 2 and 7): 2.7.41, `Built:` 19:50:56 → 21:03:29 UTC (49 entries); 28.14, → 21:53:11 UTC (R 4.6.0; 50 entries, `README.md` added, as R 4.6 installs it); 2.7.41 again, → 22:55:56 UTC, so that the installed module is the 2.7.41 build. Each `.jmo` holds only the package `raidermetrics` and no development file. `%APPDATA%\jamovi` outside `modules` was snapshotted before the first install and restored at the end, byte for byte identical (1,757 files); the display was held awake throughout (1,540 rows, one session: console, Active, desktop Default, no LogonUI).

**`test_local()`,** pinned (jmvcore 2.7.35): 1,030 tests, 61,611 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips; 19.3 min.

**Left for release step 1:** CLAUDE.md's `--only` list ("Common commands") does not yet name `intreg`; CLAUDE.md is changed only with the owner.

### I6 result (the fresh-clone gate, 2026-11-09 and 2026-11-10)

**Status: passed; approved by the owner 2026-11-10.** A new session, given only the repository and the gate's instructions, cloned `dev-0.10` at `c9ab2ae` (release step 1: version 0.10.0, the README and NEWS, CLAUDE.md's gate amendments) into an empty folder of its own and built its own validation library (`RM_VALIDATION_LIB` set to a new folder; 75 of 75 packages at their pinned versions, 93.7 s; the main library unchanged). It reran scripts 56 to 67 into a scratch folder named by `RAIDERMETRICS_REF_DIR` (Section 4, "Rerunning the pipeline (T6)" and "Rerunning the pipeline before the 0.10.0 gate"), ran `test_local()`, and built, installed and ran the full UI suite in both series from the clone. **Every check passed.** The clone committed nothing and pushed nothing.

- **The scripts:** pipeline A, the grid 4,017 of 4,017, the edge cases 637 of 637 (the command 130 of 130), the classification 18 of 18, script 61's 103,000 indicators all agreeing and its 7,500 statistics within the rule, no failed fit; pipeline B, the grid 6,048 of 6,048, the judged edge cases 358 of 358 (reported 136 of 141, the 5 others `ed_fewcl`'s SEs), the classification 24 of 24, script 67's 84,000 indicators and 500 design D codes all agreeing and its 3,000 statistics within the rule, no failed fit. 53 outputs byte-identical (28 of them matching their `SHA256SUMS` lines); the other 15 equal in value, differing only where Section 4 says, once findings 1 to 3 are applied. Every namespace check passed, every stderr was empty, and no tracked file was written. Wall times: 56 33.4 s, 57 300.5 s, 57b 3.6 s, 58 158.3 s, 59 2.6 s, 60 3.3 s, 61 pinned 135.4 s, 62 6.7 s, 63 61.6 s, 63b 2.5 s, 64 45.4 s, 65 2.6 s, 66 5.9 s, 67 pinned 66.4 s.
- **The `.omv` judgment,** confirmed by the owner: the gate's comparison flagged `sim_tobit.omv` and `sim_truncated.omv`, whose 30 differing bytes are the DOS time fields and, because the rerun fell a day after the commit, the DOS date fields; every member's content and CRC identical. Not a failure (finding 1).
- **The serial-number scan** (CONVENTIONS 7): the four batch logs held the serial and licensee lines once each; 0 in the working tree, the scratch folders, 213 revisions, the commit messages and identities. The batch logs were deleted.
- **`test_local()`** (jmvcore 2.7.35), pinned: `FAIL 0 | WARN 0 | SKIP 8 | PASS 61603`, that is 61,611 expectations with the 8 known skips; 22.7 min. The number of tests was not printed by the prescribed script (finding 4); release step 1's run of the same commit's code counted 1,030.
- **The installs** (hard rules 2 and 7): 2.7.41, `Built:` 2026-11-09 22:55:57 → 2026-11-10 02:11:16 UTC, 49 entries; 28.14, → 04:32:50 UTC (R 4.6.0), 50 entries, the same plus `README.md`; the 2.7.41 build reinstalled at the end, → 06:56:18 UTC, 49 entries. Each install ended "Module installed successfully"; the generated files differed from HEAD only in line endings and were checked out again.
- **The UI suite,** 229 items, the same counts in both series:

  | Item file | Items | Checks |
  |---|---|---|
  | `clickthrough_ols.yaml` | 22 | 236 |
  | `clickthrough_binreg.yaml` | 17 | 206 |
  | `clickthrough_ordreg.yaml` | 24 | 364 |
  | `clickthrough_mnreg.yaml` | 25 | 431 |
  | `clickthrough_fracreg.yaml` | 22 | 343 |
  | `clickthrough_poissonreg.yaml` | 31 | 599 |
  | `clickthrough_nbreg.yaml` | 32 | 585 |
  | `clickthrough_tobitreg.yaml` | 17 | 303 |
  | `clickthrough_truncatedreg.yaml` | 16 | 183 |
  | `clickthrough_intreg.yaml` | 23 | 383 |
  | **Total** | **229** | **3,633** |

  **2.7.41: PASS, 3,633 of 3,633, 139.0 min. 28.14: PASS, 3,633 of 3,633, 141.7 min.** No NOT RUN, failed check, reverted option, screenshot timeout or focus failure; the suite's restore of `%APPDATA%\jamovi` was identical after each.
- **The task's snapshot** of `%APPDATA%\jamovi` outside `modules` (1,757 files) was restored at the end, identical byte for byte. The awake log has 4,005 rows, every one session 1, state 0; one station change (RDP to the console) came before the UI suite, and from the start of the first suite run all 3,393 rows show the console, Active, desktop `Default`, no LogonUI.

**I6's five documentation findings,** all fixed in I7 (documentation-only: Markdown files):
1. the `.omv` expectation said only the DOS time fields differ, which holds only when the rerun falls on the day the committed file was written: Section 4 now gives the date fields too (30 bytes on a later day);
2. the haven `.dta` files' offsets ("132 to 136, the header timestamp's time") missed the day digit (offset 121) on a later day: Section 4 now gives the timestamp's whole field, offsets 120 to 136;
3. the run-to-run example ("791 for 58's `stata_limreg_tobit.dta`, against 910 at T6") read as a mix-up with the edge file's 791 data bytes. It was right (release step 1's rerun had 791 header bytes there), and the equal numbers a coincidence: Section 4 now gives both files' counts at T6, release step 1 and I6;
4. the prescribed `test_local()` script printed expectations, not the number of tests, and how tests are counted was undocumented: CLAUDE.md's pinned command now holds a one-line script printing tests, expectations, failures, errors, skips and warnings from `as.data.frame()` of the results, and says what each counts;
5. the gate prompt said a log written by PowerShell's `*>` is UTF-16; at the gate it was UTF-8 with a byte-order mark: CLAUDE.md now says such a log has no fixed encoding here and is read by its byte-order mark.

---

## 7. Click-through items (`uitest/clickthrough_tobitreg.yaml`, `clickthrough_truncatedreg.yaml`; written in T5)

- **Expected values** come from the estimator or the references (CLAUDE.md, "UI suite"). Every message holding counts or values from the data is checked through `text_source`.
- **The data:** Tobit items use `sim_tobit` (`contrib_pct` on x1, x2 and f1); truncated items use `sim_truncated` (`assets_k`, lower limit 250).
- **Cases that need constructed data** (a level at a limit, a split covariate) use data edits on the open copy. Cases that need random draws (no maximum, heavy truncation) open data the suite generates at run time: an item file's `generated` section holds R code, `uitest/expected.R` writes its data at full precision to the run's temporary folder and computes the expected values on that file, and the action `open_generated` opens it (Section 6, "T5 result").

For each analysis unless marked:
1. **The defaults:** every visible table, and the selected SE radio button (`radio_checked`: Model-based). Tobit: then the upper limit on at 15, with the Censoring Summary's three rows.
2. **Each SE type,** and Clustered with cluster_id (the Clusters column).
3. **Probability weights** under Robust and Clustered; under Model-based, the rejection.
4. **Marginal effects** (the owner, T3 approval): each statistic ticked alone, its table's title and values; then all four (three in truncated regression), the stacked tables and the comparison table's values; AME then MEM; the values elsewhere unchanged; then all off, every table hidden.
5. **Scale and the summary table** off and on: values unchanged elsewhere.
6. **The limits:**
   - both off (`limits_none`);
   - the wrong order (`limits_order`);
   - Tobit: the upper limit only (right censoring).
7. **Values beyond a limit:** Tobit with the lower limit at 1 (`dep_beyond_limit`); truncated with the lower limit at 300 (`dep_beyond_truncation`).
8. **Tobit, no row at a limit** (limits −10 and 100): the `no_censored` Notice word for word, its truncated-regression sentence included, and the coefficients equal to Linear Regression's.
9. **Tobit, a factor level all at 0:** the WARNING naming the level and its rows, and the fit without them.
10. **Tobit, a split covariate:** `separation_split`.
11. **Truncated, heavy truncation:** the WARNING with its percentage, on data the suite generates at run time from R seed 50961027 (Section 0, "Settled at the T3 approval": 1,515 rows; expected fitted share 5.434348%). Not the subset above the 61st largest value, which gives no WARNING (its fit puts 40.4% within the limit).
12. **Truncated, no maximum** (script 57's lognormal outcome t_ln, its Stata draws read from the reference file, on `sim_truncated`'s x1 and x2, generated at run time): `truncated_no_maximum`.
13. **Confidence level 90%;** the confidence interval off.
14. **Few clusters:** the WARNING.
15. **jamovi's data-level weights:** the Notice.
16. **Syntax mode:** the call shown, then run in R, reproducing the tables (headless, test 3).
17. **A file saved and reopened:** the same results.
18. **The Data Library:** both new entries open with their columns and measure types.
19. **A timed item:** one full fit, as fractional regression's item 22.

### Interval regression items (`uitest/clickthrough_intreg.yaml`; I1)

- **The data:** `sim_tobit`'s bands (`contrib_lo`, `contrib_hi`, on x1, x2 and f1) unless marked.
- **Expected values** come from `limreg_fit()` or the references, through `uitest/expected.R`.
- **Constructed data:** data edits on the open copy, or data generated at run time by the item file's `generated` section and opened by `open_generated` (T5's mechanism), from the seeds of Section 4.

1. **The defaults:**
   - every visible table, and the SE radio button (Model-based);
   - the Bound Summary's four rows: 0, 1,246, 583, 171;
   - the marginal-effects checkboxes needing limits disabled.
2. **Each SE type,** and Clustered with cluster_id.
3. **Probability weights** under Robust and Clustered; under Model-based, the rejection.
4. **Marginal effects:**
   - the latent mean alone (equal to the coefficients);
   - then Lower limit on at 0 (`meLowerOn`, `meLower`): the three other checkboxes enabled; each ticked alone, with its title and values;
   - the upper limit on at 15: all four, the comparison table, AME then MEM;
   - the limits changed: the coefficients unchanged;
   - the lower limit set above the upper: `me_limits_order`, the three tables hidden;
   - both limits off with a statistic still ticked: `me_limits_none`.
5. **Scale and the Bound Summary,** off and on.
6. **The bound variables in the wrong boxes:** `bounds_order`, with the count and the first row.
7. **A row with both bounds missing** (a data edit): N falls by one, and the dropped-rows Notice counts it.
8. **Rows with equal bounds** (a data edit): the Bound Summary's exact row.
9. **A level whose rows all lack a lower bound** (a data edit): the `level_open` WARNING and the fit without it.
10. **A covariate splitting the rows** (a data edit): `separation_split`.
11. **`interval_fit`** on data generated at run time (R seed 52561027): a few rows with wide bounds around a plane.
12. **`scale_not_identified`** on data generated at run time (R seed 52561028): half-lines with one common bound.
13. **Current status data,** generated at run time (R seed 52561029): a fit, with the Bound Summary's interval and exact rows at 0.
14. **Confidence level 90%;** the confidence interval off.
15. **Few clusters:** the WARNING.
16. **jamovi's data-level weights:** the Notice.
17. **Syntax mode:** the call shown, with the limits as `meLower` and `meUpper`, then run in R, reproducing the tables.
18. **A file saved and reopened:** the same results.
19. **The Data Library:** `sim_tobit` opens with `contrib_lo` and `contrib_hi` Continuous, and its description names interval regression (I1-D12).
20. **A timed item:** one full fit.
21. **Bracket mode on the bands** (I1-D13): a code variable made from the bands, cut points 0, 3, 6, 10, 15, both ends open; the Brackets table, and the coefficients equal to item 1's.
22. **A mismatch:** one row's code set to 99, not set as missing: `brackets_mismatch`, listing the levels; then 99 set as missing: the fit, one row fewer.
23. **A text code** imported in alphabetical order: the `bracket_text_order` WARNING and the Brackets table in the wrong order; then the levels reordered in the setup: the corrected fit, equal to item 21's.

**As written in I5** (`uitest/clickthrough_intreg.yaml`, 23 items): items 21 and 22 compute the bracket code in jamovi from `contrib_pct` (1 at 0, then up to 3, 6, 10, below 15, and 6 at 15 or more), which gives the bands' codes exactly; item 22 copies it to a Nominal data column, sets row 5 to 99, and then sets 99 as missing in the variable's setup with the runner's new action `missing_values`; item 23 imports `band_txt` and `f1` from a generated CSV, so both arrive in alphabetical order, and reorders both, so that its fit equals item 21's exactly; item 19 checks the entry's description with the new check `library_description`; item 4 also moves the lower limit to 3 and checks that the coefficients, Model Fit and Bound Summary never blank (`clearWith`).

---

## 8. Acceptance

Version 0.9 is complete when:
- every test and decision rule in Sections 4 and 5 passes, for both analyses;
- the Monte Carlo designs agree with the R reference on every interval indicator and every statistic;
- every UI-suite item passes in both jamovi series;
- the fresh-clone gate of phase T6 agrees;
- the owner approves the release.

Version 0.10 (interval regression) is complete when:
- every test and decision rule of Sections 4 and 5 for interval regression passes, and every earlier test still does;
- I3's verification agrees with the rule on I0's 12,000 samples and the weighted designs;
- script 67's indicators and statistics agree with the R reference;
- every item of `clickthrough_intreg.yaml`, and every earlier item file, passes in both jamovi series;
- the fresh-clone gate of phase I6 agrees;
- the owner approves the release.

---

## 9. Teaching notes

For the course and for the README's known behaviors (written in release step 1). Each comes from T0's evidence.
1. **One coefficient, four effects** (TD2's reason). On T0's `y2`, censored at 0 and 2, x1's coefficient is 0.560: its effect on the latent mean.
   - Its AMEs are 0.305 on the observed mean $E(y)$, 0.145 on the mean of the uncensored and 0.0394 on the probability of being uncensored.
   - McDonald and Moffitt (1980) split the effect on $E(y)$ into the change in the probability of being uncensored and the change in the mean of the uncensored.
   - The Marginal Effects table puts the four side by side.
2. **Censored or truncated is a fact about the data, not a choice of model.** The latent model is the same. In censored data a unit beyond a limit is in the sample, recorded at the limit; in truncated data it is not in the sample at all. Each analysis's messages point to the other (TD4 a, b).
3. **Tobit with nothing censored is OLS:** the same coefficients, and SEs smaller by $\sqrt{(n-k)/n}$ because $\sigma$ is the maximum likelihood estimate (T0, within $8.1 \times 10^{-15}$).
4. **Robust SEs do not rescue a wrong Tobit.** The estimator needs the normal model with a constant variance. A robust variance describes the spread of an estimator that is then biased (TD1; the SE footnotes say so).
5. **Specification tests are weaker than they look** (TD6 d; T0's Monte Carlo, 500 replications per design):
   - the conditional-moment test of normality (Pagan and Vella 1989, outer-product form) **over-rejects** under a correct Tobit: 13.4% at n = 500 and 9.2% at n = 2,000, at a nominal 5%;
   - **Cragg's test** of Tobit against the two-part model has the right size (4.6% and 5.4%) but **rejects 100% of the time when the errors are skewed**, where neither model holds. A rejection says Tobit fails, not that the two-part model is right;
   - neither is shown in 0.9.
6. **Pseudo $R^2$ depends on the units** when the likelihood holds a density: Stata's `e(r2_p)` is 0.165 on `y2` and −0.196 on `y2/100`, for the same fit and the same LR statistic (TD6 c).
7. **Heavy truncation costs a great deal of precision.** With 5% of the population kept (about 20 rows of 500), 2.4% of samples had no maximum, and x1's estimate had a median of 0.24 (true 0.5) and an SD of 0.92 [mc: B].
8. **Software can report a converged fit that does not exist.** Stata, `survreg` and censReg report "converged" with no message when a factor level or covariate predicts censoring, and `survreg` reports a perfect fit as converged with $\ell = 17{,}040$ (Section 1, "Existence").
9. **Stata's `tobit` reports t statistics** with $N - \text{df}_m$ degrees of freedom; `truncreg`, `intreg` and the module report z (TD9).

---

## 10. Candidate StataCorp report (recorded 2026-11-08 for the owner; nobody has been contacted)

**`margins, atmeans` after `tobit` with limits in variables evaluates the statistics at the first row's limits, silently.**
- **Setting:** Stata 19 SE, `tobit` version 2.1.2 (27 Aug 2025), T0's data (`validation/exploration/t0_stata_tobit.do`, case `t_var`):
  `tobit yv x1 x2 i.f1, ll(lv) ul(uv)`, with `lv` −0.5 in every third row and 0 otherwise, and `uv` = 1.5 plus a uniform.
- **What happens:**
  - `margins, dydx(*) predict(e(lv, uv)) atmeans` and `predict(ystar(lv, uv)) atmeans` return the MEMs evaluated at the covariates' means **and at row 1's limits** (lv = 0, uv = 1.528785): they equal that computation within $3.3 \times 10^{-10}$;
  - nothing in the output says so: `r(at)` lists x1, x2 and the f1 indicators only, and no note mentions the limits;
  - the result changes with the order of the rows.
- **The size:** against the MEMs with each row's own limits averaged, they differ by 25% (`ystar`), 84% (`e`) and 395% (`pr`, where the numerical-derivative error of Section 1 adds $1.1 \times 10^{-4}$) [cmp: t_var_m_mem_*].
- **What one would expect:** either the limits at their means, or each row's own limits averaged, or a message that `atmeans` is ambiguous with limits in variables.
- **The same after `intreg` (I0):** with `sim_tobit`'s band variables as limits, `margins, dydx(*) predict(e(contrib_lo, contrib_hi)) atmeans`, and the same with `ystar()` and `pr()`, return the MEMs at row 1's limits (3 and 6) exactly, with `r(at)` listing only the covariates. The MEMs averaged over each row's own limits differ from them by 14%, 593% and 1,266% [img: mem, *_var].
- **Related, not part of the report:** `truncreg` at the 1e-14 tolerances stops short of the maximum, ends r(430) at the maximum with two limits, and fails on an existing maximum (Section 4, "Notes on references").

### Candidate report to the survival package's maintainer (recorded 2026-11-09 for the owner; nobody has been contacted)

**`residuals.survreg(type = "dfbeta")`, and so `robust = TRUE` and `cluster()`, are wrong for interval-censored rows.**
- **Version tested:** survival 3.8-6, the version R 4.5.3 ships (its recommended package); **checked at I1 (2026-11-09), the owner's addition 4:** CRAN's current release is 3.8-12 (2026-09-09), and its NEWS for 3.8-7 to 3.8-12 mentions no change to survreg, dfbeta residuals, robust variances or interval censoring; the one change to residuals, in 3.8-10, is to coxph's weighted Schoenfeld residuals (GitHub issue 339). 3.8-12 itself was not run.
- **Setting:** survival 3.8-6, `survreg(Surv(lo, hi, type = "interval2") ~ x1 + x2 + f1, dist = "gaussian")` on `sim_tobit`'s bands (`validation/exploration/i0_r_intreg.R`).
- **What happens:**
  - the fit, $\ln\sigma$ and the model-based variance are right (Stata's `intreg` and the module's within $2.4 \times 10^{-15}$);
  - the dfbeta residuals of the rows with both bounds finite (status 3) differ from the influence $S H^{-1}$ by up to 0.0083 against values of 0.025, and their column sums at the maximum are −1.34 to 1.04 instead of 0;
  - those of the left- and right-censored rows agree within $3.5 \times 10^{-17}$;
  - so `robust = TRUE` gives a variance off by up to 11.8%, and `cluster()` by up to 639% (with Stata's multipliers) [icmp: survreg_dfbeta, survreg_dfbeta_colsum, survreg_Vdiag_mult].
- **What one would expect:** dfbeta residuals that sum to zero at the maximum, and the sandwich Stata's `intreg, vce(robust)` gives.

---

## References

Each entry notes how far it was checked in T0.

- Amemiya, T. (1973), "Regression analysis when the dependent variable is truncated normal", *Econometrica* 41(6), 997–1016, doi:10.2307/1914031. Abstract read at the Econometric Society's page.
- Cragg, J. G. (1971), "Some statistical models for limited dependent variables with application to the demand for durable goods", *Econometrica* 39(5), 829–844. Bibliographic record and abstract.
- del Castillo, J. (1994), "The singly truncated normal distribution: a non-steep exponential family", *Annals of the Institute of Statistical Mathematics* 46(1), 57–66. Abstract and secondary summary (Levine, Richards and Su 2023, arXiv:2303.10287).
- Lin, T.-F. and Schmidt, P. (1984), "A test of the Tobit specification against an alternative suggested by Cragg", *Review of Economics and Statistics* 66(1), 174–177, doi:10.2307/1924712. Bibliographic record.
- McDonald, J. F. and Moffitt, R. A. (1980), "The uses of Tobit analysis", *Review of Economics and Statistics* 62(2), 318–321. The title and year were found in T0; the journal, volume and pages are the standard citation and were not confirmed.
- Olsen, R. J. (1978), "Note on the uniqueness of the maximum likelihood estimator for the Tobit model", *Econometrica* 46(5), 1211–1215, doi:10.2307/1911445. Abstract.
- Orme, C. (1989), "On the uniqueness of the maximum likelihood estimator in truncated regression models", *Econometric Reviews* 8(2), 217–222, doi:10.1080/07474938908800171. Abstract.
- Orme, C. D. and Ruud, P. A. (2002), "On the uniqueness of the maximum likelihood estimator", *Economics Letters* 75(2), 209–217. Bibliographic record and a citing summary.
- Pagan, A. and Vella, F. (1989), "Diagnostic tests for models based on individual data: a survey", *Journal of Applied Econometrics* 4(S), S29–S59. Abstract.
- Pratt, J. W. (1981), "Concavity of the log likelihood", *Journal of the American Statistical Association* 76, 103–106. Abstract.
- Skeels, C. L. and Vella, F. (1999), "A Monte Carlo investigation of the sampling behavior of conditional moment tests in Tobit and Probit models", *Journal of Econometrics* 92(2), 275–294. Abstract.
- Santos Silva, J. M. C. and Tenreyro, S. (2010), as cited in COUNT_SPEC Section 1.
