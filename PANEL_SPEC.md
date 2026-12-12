# PANEL_SPEC.md: Panel Regression (linear static panel models)

The eleventh analysis in the `raidermetrics` module, Panel Regression (`panelreg`), planned for version 0.11.0. It gives students the linear static panel estimators on data in long format, one row per unit and period:
- pooled OLS;
- fixed effects, one-way (unit effects) and two-way (unit effects and time dummies);
- random effects, with an optional Mundlak correction (correlated random effects);
- between;
- first differences;
- the Hausman comparison of fixed and random effects, classic and fully robust.

The model is $y_{it} = x_{it}'\beta + z_i'\gamma + a_i + \varepsilon_{it}$, with $x_{it}$ varying within units, $z_i$ constant within units, and $a_i$ the unit effect.

**Status: Phase P0 (feasibility and exploration) done and approved, 2026-11-10;** the owner settled PD1 to PD16, changing PD3 and PD12, adding to PD11, and adding three requirements (Section 0, "Settled at the P0 approval"). Branch `dev-0.11` from `main` at `release-0.10.0` (`7b682dc`). **Phase P1, this specification, written 2026-11-10; approved by the owner 2026-11-10,** P1-D2, P1-D3, P1-D7 and P1-D8 changed and a Monte Carlo design added (Section 0, "Settled at the P1 approval"); P1 also checked the weighted statistics (Section 0, "P1 findings: the weighted statistics"). **Phase P2 done 2026-11-10** (Section 6, "P2 Stage A result" and "P2 Stage B result"): scripts 68 to 72, 53 reference files in `SHA256SUMS` and two bundled files in `bundled_data_SHA256SUMS`; the grid 10,236 of 10,236 and the edge cases 907 of 907 under the decision rule. **Phase P3 done 2026-11-10** (Section 6, "P3 result"): `panelreg_fit()`, its tests, and script 73, whose 120,000 interval indicators and 51,000 statistics agree with the R reference; **approved by the owner 2026-11-10,** with design E' (P3-D1). **Phase P4 done 2026-11-10** (Section 6, "P4 result"): the jamovi layer, built and installed into both series; **approved by the owner 2026-11-10,** with Model Fit's Units and Clusters columns removed and the screenshots retaken. **Phase P5 done 2026-11-10** (Section 6, "P5 result"): `clickthrough_panelreg.yaml`, 24 items, 400 of 400 checks in 2.7.41 and in 28.14; **approved by the owner 2026-11-10. Release 0.11.0, step 1:** version 0.11.0, the README and NEWS; scripts 68 to 73, 61 and 67 rerun into a scratch folder and reproduced (Section 4, "Rerunning the pipeline before the 0.11.0 gate"); `dev-0.11` pushed for the gate (P6). **The gate from `37ca346` did not pass, 2026-11-10** (Section 6, "P6 result"): a 2.7.41 run stopped for helper silence, and its repeat lost one option change in intreg item 18 to a race in jamovi (Section 10). **Ended by the owner 2026-11-11 with option A.** The runner now waits for jamovi's answer to each option change and allows the session helper 15 s of silence ("The fix"). **Release 0.11.0, step 1, repeated 2026-11-11:** the date 2026-11-11, NEWS with the runner changes, `test_local()` pinned, and `dev-0.11` pushed for a new gate. **The gate from `25642d9` passed, 2026-11-11** (P6b; Section 6, "P6b result"): every rerun output reproduced, 1,178 tests with 0 failed, and 4,033 of 4,033 checks in each series; **approved by the owner 2026-11-12. P7, 2026-11-12:** the gate's seven documentation findings fixed, `main` fast-forwarded and tagged `release-0.11.0`.

**Sources.**
- **Stata:** every Stata behavior cited here comes from `validation/exploration/p0_stata_panel.do`, run in Stata 19 SE on 2026-11-10 in batch mode (44.5 s for the run whose outputs are cited). It uses only Stata's own commands. The ado files it calls were also read, at these versions:

  | File | Version |
  |---|---|
  | `xtreg.ado` | 2.0.2 |
  | `xtreg_fe.ado` | 2.4.0 |
  | `xtreg_re.ado` | 1.8.5 |
  | `xtreg_be.ado` | 1.7.3 |
  | `xtreg_ml.ado` | 2.8.3 |
  | `xtreg_cre.ado` | 1.0.9 |
  | `xtreg_mundlak.ado` | 1.1.0 |
  | `hausman.ado` | 3.2.7 |
  | `xttest0.ado` | 1.5.6 |

- **R:** every R behavior comes from `validation/exploration/p0_r_panel.R`, run in R 4.5.3 from the repository root (9.9 s). It uses:
  - plm 2.6-7, sandwich 3.1-3 and haven 2.5.5 from the validation library, all already pinned (plm since T0, as a dependency of censReg). **No package was added to the validation library;**
  - nlme 3.1-168 and stats from R's own library.
- **The hand computations,** `validation/exploration/p0_panel_lib.R`: every estimator, variance, test and statistic in base R, sharing no code with plm. They are the independent check, written for the exploration only.
- **Three more scripts:**
  - `validation/exploration/p0_r_data.R`: the exploration panels;
  - `validation/exploration/p0_r_mc.R`: the Monte Carlo, run pinned with `validation/mc_parallel.R` and 8 workers (28.4 s);
  - `validation/exploration/p0_r_names.R`: the name check, which reads live databases.
- **P1 added** `validation/exploration/p1_r_weights.R`: the weighted statistics, on P0's outputs (Section 0, "P1 findings"). It wrote only to the folder named by `P1_OUT`, `%USERPROFILE%\Desktop\jamovi_dev\p1_work`. No Stata run in P1.
- **Sources read.** Where a behavior is stated from code, the code was read at the versions above:
  - Stata's ado files;
  - plm's `ercomp`, `phtest.formula` and `phtest.panelmodel` (deparsed from the installed 2.6-7).

**Where the outputs go.** Every script writes only to the folder named by `P0_OUT`, here `%USERPROFILE%\Desktop\jamovi_dev\p0_work`, outside the repository:
- `p0_r_data.R` writes the panels as `p0_<name>.dta` and `.csv`;
- the do-file writes its log `p0_stata_panel_run.log` and its results `p0_stata_results.dta` (24,217 rows, long form: part, case, quantity, term, value, strvalue);
- `p0_r_panel.R` writes `p0_r_compare.csv` (4,963 comparisons) and `p0_r_behavior.csv` (what each tool did);
- `p0_r_mc.R` writes `p0_mc_reps.csv`, `p0_mc_tests.csv` and their summaries;
- `p0_r_names.R` writes `p0_names.csv`.

The batch log was scanned and deleted as CONVENTIONS 7 says.

**How numbers are traced.** A number cited here is followed by its source:
- **[cmp: case, quantity]**: the rows of `p0_r_compare.csv` (the largest relative difference when a group is cited). Cases starting `b_` use the balanced panel and `u_` the unbalanced one;
- **[beh: case, tool]**: a row of `p0_r_behavior.csv`;
- **[st: case, quantity]**: a row of `p0_stata_results.dta`;
- **[mc: design]**: `p0_mc_summary.csv` or `p0_mc_tests_summary.csv`;
- **[names]**: `p0_names.csv`;
- **[w1: case, quantity]**: the rows of P1's `p1_weights_compare.csv` (Section 0, "P1 findings");
- **[src: file]**: code read at the versions above.

**The exploration data** (`p0_r_data.R`, one R stream from seed 53061027; not the module's simulated data, which PD13 proposes):

| Panel | Construction | Rows | Units |
|---|---|---|---|
| `pb` | balanced, 6 years (2001 to 2006), 20 regions of 5 units. $a_i \sim N(0,1)$; $z_i = 0.3a_i + N(0,1)$ (time-invariant); $x_{1it} = 0.6a_i + N(0,1)$ (correlated with $a_i$); $x_{2it} = N(0,1)$; a factor `f` with 3 levels that varies within units ($0.4a_i + N(0,1)$ cut at −0.5 and 0.5); a time-invariant factor `sector`; $\varepsilon_{it}$ AR(1) within units ($\rho = 0.5$, variance 1). $y = 1 + 0.5x_1 - 0.3x_2 + 0.4z + 0.3[f{=}2] + 0.6[f{=}3] + 0.1(\text{year} - 2001) + a_i + \varepsilon$. Weights `w` (constant within units) and `wv` (varying) | 600 | 100 |
| `pu` | the same design with 150 units, each row kept with probability 0.7: unbalanced, with gaps and singleton units. $T_i$: 1 (2 units), 2 (11), 3 (25), 4 (49), 5 (48), 6 (14); 100 units have a gap | 619 | 149 |
| `pneg` | 30 units × 4 years, no unit effect, errors centered within units: the between regression fits exactly, so $\hat\sigma_u^2 < 0$ | 120 | 30 |
| `phaus` | the first of 500 small panels (20 × 3, $a_i \sim N(0, 0.3^2)$ independent of $x$) with a negative Hausman statistic: candidate 496 | 60 | 20 |
| `pdup` | `pb` with row 1 (unit 1, 2001) repeated | 601 | 100 |
| `pconst` | `pb` with unit 1's `x1`, `x2` and `f` held at their 2001 values | 600 | 100 |

---

## 0. Decisions

### Fixed by the owner (P0 prompt, 2026-11-10)

- **The estimators** (the owner's plan of 2026-11-01):
  - pooled OLS;
  - fixed effects, one-way (unit) and two-way (unit and time);
  - random effects;
  - between;
  - first differences;
  - the Hausman comparison of fixed and random effects, classic and fully robust.
- **Random effects gets a checkbox, "Mundlak correction (correlated random effects)",** which adds the unit means of the time-varying covariates. Their coefficients go in their own block, and the Mundlak test that they are jointly zero is reported automatically.
- **Out of scope:** nonlinear and dynamic panel models, and bootstrap standard errors.
- **Process:** CLAUDE.md's "Phase template" (P0 to P7). P0 explores and recommends; the owner decides. Stata is used for validation only.

### Settled at the P0 approval (the owner, 2026-11-10)

| | Settled |
|---|---|
| PD1, PD2, PD4 to PD10, PD13 to PD16 | As recommended |
| PD3 | **Changed: random effects uses Swamy and Arora's variance components in Baltagi and Chang's form for unbalanced panels:**<br>- Stata's `xtreg, re sa`; plm's `random.models = c("within", "between")`;<br>- not Stata's default.<br>**The reason:** the README's R equivalent must reproduce every result, and no plm setting reproduces Stata's default on unbalanced panels.<br>**The README says** the two agree on balanced panels, and that Stata's `xtreg, re` needs `sa` to match.<br>**A negative unit-variance estimate, as P0 found it:**<br>- set to 0, so $\theta_i = 0$ and random effects equals pooled OLS, with PD3's INFO Notice;<br>- Stata does the same without a message, `sa` included [beh: neg_re, neg_re_sa];<br>- plm truncates it at 0 in every method (`sigma2[sigma2 < 0] <- 0` in `ercomp`) [src: plm `ercomp`] |
| PD11 | **As recommended, the inferred time step kept,** and stated in a note whenever a panel is analyzed: "Time step: 2, inferred from the time variable." |
| PD12 | **Changed: probability weights for pooled OLS, fixed effects (one-way and two-way) and first differences.**<br>- **Constant within each unit** (longitudinal survey weights); otherwise a rejection giving the number of units where they vary and the first one.<br>- **Standard errors cluster-robust only,** as in the module's other analyses. Model-based SEs, and the results that need them (the F test of the unit effects), are disabled with a Notice.<br>- **With a weight variable set,** random effects (with or without Mundlak), between and the Hausman test are disabled with a Notice saying they have no sound weighted form here.<br>- **The weighted results are labeled as such,** and $R^2$ follows what Stata reports under pweights (P1 records which statistics are shown: "P1 findings" below, P1-D8).<br>- **Validated against `xtreg, fe` and `regress` with pweights:** balanced and unbalanced, one-way and two-way, clustered SEs. The R equivalent reproduces them (plm or `lm` with weights, the clustered variance by hand where plm's departs).<br>- **A weighted pooled regression with unit means is not offered as a weighted Mundlak test in 0.11** (unverified, no Stata reference); recorded as a possible later addition (Section 9) |
| Mundlak (addition) | A footnote under the means block: the correction does not protect time-invariant covariates from correlation with the unit effect (P0: 33% coverage for z) |
| R equivalent (addition) | **The Hausman and Mundlak tests computed by hand, not with `phtest()`:** it drops the sign, and `method = "aux"` tests the wrong coefficients with a time-invariant covariate. **README notes** on both, and on plm's `fd` differencing across gaps. **The two `phtest()` problems** are recorded as candidate reports (Section 10; nobody contacted) |
| Housekeeping in P1 (addition) | **Done in P1:**<br>- TOBIT_SPEC's interval seed block closed at 53061026;<br>- CLAUDE.md names PANEL_SPEC.md;<br>- `validation/r_validation_lib.R`'s header lists the exploration scripts (and the numbered scripts 56 to 67, also missing) |

### Recommended in P0 (the record; settled above)

| | Decision | Recommendation | Alternative | Evidence |
|---|---|---|---|---|
| PD1 | **One analysis or several** | **One analysis, "Panel Regression",** with an Estimator ComboBox: Pooled OLS, Fixed effects, Random effects, Between, First differences. Checkboxes:<br>- "Time effects", the two-way models;<br>- "Mundlak correction (correlated random effects)", enabled for Random effects only;<br>- "Hausman test", enabled for Fixed and Random effects.<br>The options that do not apply are disabled by `enable:` rules, which work on CheckBox and ComboBox controls (CLAUDE.md, "YAML") | Five analyses (Pooled, Fixed Effects, Random Effects, Between and First-Difference Regression), each with a shorter panel. The Hausman test would then sit in one of them and fit the other model silently | The estimators share every input: the unit and time variables, the outcome, the covariates and the factors. They also share every data check (Section 1, "Data layout"). **The Hausman and Mundlak tests need the FE and RE fits on the same sample,** which one analysis guarantees. Stata's `xtreg` is one command with `fe`, `re`, `be` and `cre`; plm's `plm()` is one function with `model =`. A student switching estimators keeps the same variable boxes, as a Stata user retypes one option |
| PD2 | **Names** | **"Panel Regression" (`panelreg`); the estimator `panelreg_fit()`** | For separate analyses: "Fixed Effects Regression" `fixedreg`, "Random Effects Regression" `randomreg`. **Not `fereg`,** a CRAN package, and **not `rereg`,** which matches the CRAN package reReg by case | `p0_r_names.R` on 2026-11-10, against CRAN's 25,646 packages and R-universe's export search, both case-insensitive. **No package and no export** for `panelreg`, `panelreg_fit`, `panreg`, `panellm`, `xtreg`, `linpanel`, `fixedreg` or `randomreg`. `mundlak` is exported by iop and underdisp [names]. R-universe's search is not exhaustive (TOBIT_SPEC TD7) |
| PD3 | **Random effects: the variance components** | **Stata's default** (`xtreg, re`):<br>- $\hat\sigma_e^2 = \text{RSS}_W / (N - n - k_W)$ from the within regression ($k_W$ the slopes that vary within units);<br>- $\hat\sigma_u^2 = s_B^2 - \hat\sigma_e^2 / \bar T$, with $s_B^2$ the residual variance of the between regression (OLS on the $n$ unit means, $n - K_B$ df) and $\bar T$ the harmonic mean of $T_i$;<br>- a negative $\hat\sigma_u^2$ is set to 0, so $\theta = 0$ and random effects equal pooled OLS. An INFO Notice says so | **Swamy and Arora's small-sample form, Stata's `xtreg, re sa`.** It is the same as the default on balanced panels; on unbalanced panels it uses Baltagi and Chang's trace form:<br>$\hat\sigma_u^2 = \big(\sum_i T_i \hat e_{Bi}^2 - (n - K_B)\hat\sigma_e^2\big) / \big(N - \text{tr}[(\sum_i T_i \bar x_i \bar x_i')^{-1} \sum_i T_i^2 \bar x_i \bar x_i']\big)$.<br>plm reproduces it exactly with `random.models = c("within", "between")`, so the R equivalent block would be plm alone. A third choice, both in a ComboBox, adds an option most students would not understand | **Balanced:** the default, `sa` and plm's `swar` agree: $\hat\sigma_u = 0.817001465$ [cmp: b_re_conv, sigma_u; b_re_sa; plm swar]. **Unbalanced (`pu`), $\hat\sigma_u$:**<br>- the default 0.773171543;<br>- `sa` 0.740173103;<br>- plm's default `swar` 0.738749512, which matches neither;<br>- `random.models = c("within", "between")` 0.740173103, which is `sa` exactly (28 of 28 values) [cmp: u_re_conv, u_re_sa].<br>**plm's `swar` on unbalanced data** is the trace form with the residuals of the between regression weighted by $T_i$ (its `"Between"` model). The hand version reproduces it within $4.6 \times 10^{-15}$ [cmp: u_plm_swar; src: plm `ercomp`]. **No plm setting gives Stata's default on unbalanced panels:** `dfcor` must be 3 there ("dfcor should equal 3 for unbalanced panels") [src: plm `ercomp`]. **amemiya, walhus and nerlove differ from Stata** by 3.4% to 66% in $\hat\sigma_u$. amemiya stops on any time-invariant covariate ("not estimable due to variable(s) lacking within variation: z") [beh: u_re_conv, plm amemiya]. **Negative $\hat\sigma_u^2$:**<br>- on `pneg` the default gives −0.210, and Stata sets $\sigma_u = 0$, $\theta = 0$, $\rho = 0$ with no message; its coefficients equal pooled OLS exactly [beh: neg_re];<br>- plm's swar, amemiya and walhus also set it to 0 silently, nerlove gives 0.00064 [beh: neg_re, plm *];<br>- Stata's `mle` gives $\sigma_u = 0$ with "rho omitted", nlme $1.5 \times 10^{-5}$ [beh: neg_mle].<br>**$\theta_i$ per unit** is $1 - \hat\sigma_e/\sqrt{T_i\hat\sigma_u^2 + \hat\sigma_e^2}$. Stata reports its minimum, 5th, 50th and 95th percentiles and maximum over units, which the hand computation reproduces with R's `quantile(type = 2)` [cmp: u_re_conv, thta_*]. On `pu` it runs from 0.2296 to 0.5576 (default) and from 0.2162 to 0.5419 (`sa`) |
| PD4 | **Standard errors and the default** | **Two types, for every estimator but Between: model-based, and cluster-robust by unit,** each with Stata's small-sample factor for that estimator (Section 1, "Variances"). **Default: cluster-robust.** No heteroskedasticity-only "robust" type: in `regress` (pooled, FD) it ignores the panel, and in `xtreg` "robust" already means clustered by unit. **Between: model-based only** | Model-based by default, as Stata's `xtreg` and plm's `vcov()` have it, with cluster-robust a choice | **Serial correlation is the rule in panels:**<br>- on `pb` (AR(1) errors), FE's SE of x1 is 0.03631 model-based against 0.03788 clustered, and RE's 0.03640 against 0.03702;<br>- on `pu`, FE's is 0.04524 against 0.05047, and RE's 0.04362 against 0.04632 [cmp: b_fe_conv, b_fe_cl, b_re_*, u_*; V x1].<br>**`xtreg, vce(robust)` is identical to `vce(cluster id)`** for fe and re [cmp: b_fe_rob, b_re_rob]. **`xtreg, be vce(robust)` stops:** "vcetype robust not allowed", r(198) [beh: b_be_rob]. Wooldridge (2010, Section 10.5) recommends cluster-robust inference for FE and RE (cited from the text, not re-read in P0) |
| PD5 | **Clusters other than the unit** | **The unit only** in 0.11 | An optional cluster variable, which must nest the units (each unit in one cluster) | **Stata rejects clusters that do not nest the units,** for fe and re: "panels are not nested within clusters", r(498) [beh: b_fe_clnn, b_re_clnn]. It accepts them with `nonest`, and then uses the same factor $G/(G-1)\cdot(N-1)/(N-k-1)$ [cmp: b_fe_clnn_nonest]. A nesting cluster (`region`, 20 clusters of 5 units) works with the same factor [cmp: b_fe_clreg] |
| PD6 | **t or z** | **Pooled, FE, FD and Between: t; Random effects (with or without Mundlak): z, with a Wald $\chi^2$ model test.** RE is an exception to CONVENTIONS 3 ("linear models: t") | t for RE as well, with the README noting that Stata and plm report z | Stata's RE reports z: `r(table)`'s df row is missing, and `e(chi2type)` is Wald [beh: b_re_conv, stata]. **plm's `summary()` prints "z-value" for random effects** and "t-value" with an F statistic on 4 and 496 df for within [beh: b_re_conv, b_fe_conv, plm summary]. **FE:** t with $N - n - k$ df under model-based SEs (496 on `pb`), and $G - 1$ (99) clustered [beh: b_fe_conv, b_fe_cl, stata]. The two tools agree, so CONVENTIONS 2.1 applies |
| PD7 | **What each estimator reports** | **Model Fit:**<br>- $N$, units, and $T_i$ minimum, mean and maximum;<br>- $R^2$ within, between and overall, as Stata defines them (Section 1, "$R^2$");<br>- for FE and RE: $\sigma_u$, $\sigma_e$ and $\rho$;<br>- for RE: $\theta$, one value when balanced, and the minimum, median and maximum when unbalanced;<br>- the model test under the SE type.<br>**FE:** the F test that all unit effects are zero, under model-based SEs only, as Stata; under cluster-robust SEs a footnote says why it is absent. The intercept, Stata's `_cons`, with its SE.<br>**RE:** the Breusch and Pagan LM test, as `xttest0` computes it. When $\hat\sigma_u = 0$ it reports LM 0 and p 1, as Stata does | **(a)** The F test under both SE types, as plm's `pFtest` always gives it. **(b)** No FE intercept, as plm. **(c)** For the LM test, Honda's one-sided form | **All reproduced by hand within $5 \times 10^{-14}$:**<br>- $R^2$, $\sigma_u$, $\sigma_e$, $\rho$ and `corr` [cmp: b_fe_*, u_re_*, b_be*];<br>- $F_f$ (13.92 on `pb`, 6.06 on `pu`; plm's `pFtest` the same within $2.8 \times 10^{-15}$) [cmp: *_fe_conv, F_f];<br>- the FE intercept and its SE (plm's `within_intercept()` the same) [cmp: *_fe_conv, _cons].<br>**Stata posts $F_f$ only under `vce(conventional)`** [src: `xtreg_fe.ado`]. **LM test:**<br>- `xttest0` = $N^2/2 \cdot A_1^2/(\sum_i T_i^2 - N)$, with $A_1 = 1 - \sum_i(\sum_t \hat e_{it})^2/\sum\hat e_{it}^2$ from pooled OLS (Baltagi and Li's unbalanced form);<br>- its p-value is the chi-bar-squared, half the $\chi^2_1$ tail. It equals plm's `plmtest(type = "bp")` statistic and the p of `type = "honda"` [cmp: *_xttest0; beh: *_xttest0, plm plmtest *];<br>- **on `pneg` Stata gives LM 0 and p 1** because $\hat\sigma_u = 0$ [src: `xttest0.ado`], while the formula gives 19.92 with $A_1 > 0$ (Honda −4.46) [beh: neg_xttest0] |
| PD8 | **The Hausman test** | **One "Hausman test" checkbox,** whose table holds:<br>- **under model-based SEs, the classic test with `sigmamore`:** both variances scaled to RE's $\hat\sigma$ ($V_{FE} \cdot (\text{rmse}_{RE}/\hat\sigma_{e,FE})^2$), the generalized inverse, df the rank;<br>- **under cluster-robust SEs, the fully robust test:** the Wald test of the unit means in the Mundlak regression, with cluster-robust variances (Wooldridge 2010, Section 10.7.3).<br>A negative classic statistic (possible only without `sigmamore`) is never shown as a p-value | The classic test as Stata's default, `hausman fe re`, with no scaling, and a footnote when the statistic is negative | **The plain test misbehaves; `sigmamore` does not.**<br>- **Negative statistic, plain test:** 9.4%, 1.0% and 3.6% of replications in designs 2, 4 and 5, where $a_i$ is correlated with $x_1$;<br>- **negative statistic, `sigmamore`:** never;<br>- **size, plain test:** 8.0% and 7.8% at 5% (designs 1 and 3);<br>- **size, `sigmamore`:** 5.8% and 6.2%, the same as the conventional Mundlak test's [mc: 1 to 5].<br>On `phaus` the plain statistic is −55.88; Stata warns "chi2 < 0 ==> model fitted on these data fails to meet the asymptotic assumptions of the Hausman test" (`hausman.ado`'s text) and returns p = 1. `sigmamore` gives 10.53 (p 0.0052) and `sigmaless` 12.46 [cmp: hneg_haus*]. **`hausman` refuses cluster-robust fits:** "hausman cannot be used with vce(robust), vce(cluster cvar), or p-weighted data", r(198); with `force` it gives −14.75 on `pb` [beh: b_haus_cl*]. **plm's `phtest()`:**<br>- it reports the absolute value: +55.88 with p $7.3 \times 10^{-13}$ on `phaus`;<br>- it inverts with `solve()` rather than a generalized inverse, with df the number of coefficients [beh: hneg_haus, plm phtest; src: `phtest.panelmodel`];<br>- its `method = "aux"` tests the wrong coefficients when a covariate is time-invariant. Its indices $(k + 2):(2k + 1)$ assume the RE design has $k$ columns, so on `pb` it tests `3.f`, `w:x1`, `w:x2` and `w:2.f` (65.15 against the right 48.93) [cmp: b_plm_aux; beh: b_plm_aux; src: `phtest.formula`]. Without `z` it agrees with the hand version and with `estat mundlak` after `fe` (55.378) |
| PD9 | **The Mundlak correction** | **What it adds:** the unit means, over each unit's rows in the estimation sample, of every covariate column that varies within some unit. That includes factor dummies, and time dummies when Time effects is on. A time-invariant column gets no mean: a footnote names it, with no Notice.<br>**How it is fitted:** RE GLS, with its variance components re-estimated on the augmented model.<br>**What it shows:** the means' coefficients in their own table, "Unit means (Mundlak)"; and the **Mundlak test** (Wald $\chi^2$, df the means estimated), reported automatically under the selected SE type | Means of the time-varying covariates only, excluding time dummies. That breaks the equality with FE in unbalanced two-way models, as Wooldridge (2019) shows (cited from the owner's prompt; the paper was not re-read in P0) | **What `xtreg, cre` does** [src: `xtreg_cre.ado`; st: *_cre*]:<br>- it takes `egen mean()` of every `fvexpand`ed covariate over the estimation sample, base levels included;<br>- `_rmcoll` drops the collinear ones: "note: z omitted from xt_means because of collinearity";<br>- **balanced, two-way:** all five time-dummy means are omitted (constant); **unbalanced:** they are kept [beh: b_cre2_conv, u_cre2_conv];<br>- `sa` passes through to the RE fit.<br>**The slopes on time-varying covariates equal FE's** within $1.4 \times 10^{-14}$:<br>- by RE and by pooled OLS on the Mundlak equation;<br>- balanced and unbalanced, one-way and two-way, with factor covariates [beh: *_cre*, hand and stata].<br>**The SEs do not equal FE's:**<br>- model-based: equal on `pb` (0.036311), not on `pu` (0.045117 against FE's 0.045239);<br>- clustered: 0.038038 against 0.037878 (`pb`) and 0.050676 against 0.050469 (`pu`) [cmp: *_cre_*, *_fe_*].<br>**`estat mundlak`** refits `cre` on the fit's covariates with the same `vce()` (after fe, re and cre, model-based or clustered) [src: `xtreg_mundlak.ado`; cmp: *_mund_*]. It refuses after a weighted fe, r(198) [beh: *_mund_fepw].<br>**On balanced panels the test equals:**<br>- the Hausman `sigmaless` statistic (48.928) [cmp: b_haus_less, b_mund_re];<br>- the auxiliary-regression Hausman, conventional and clustered (48.928, 57.270) [cmp: b_mund_cre, b_mund_crecl, hand auxiliary regression].<br>On unbalanced panels they differ (62.915 against 69.609), because $\theta_i$ varies [cmp: u_mund_cre].<br>**It does not repair time-invariant covariates:** with $a_i$ correlated with $z$, CRE's 95% interval for z covers 33% to 34%, against 95% for x1 [mc: 5] |
| PD10 | **Time effects (two-way)** | **"Time effects" adds time dummies as fixed regressors** (Stata's `i.year`) to Pooled, FE, RE, CRE and FD:<br>- in FD they enter in levels on the differenced equation, the base the first period with a difference, as `regress D.y D.x i.year`;<br>- not offered for Between;<br>- their coefficients go in a table of their own (P1) | plm's `effect = "twoways"`: for `within` the same slopes, but for `random` a two-way error-components model, a different estimator | Two-way FE reproduced within $2.4 \times 10^{-12}$, and two-way RE within $1.6 \times 10^{-13}$ [cmp: *_fe2_*, *_re2_*]. **FD:** Stata drops `2002b.year` as the base [beh: *_fd2_cl]. **plm's twoways within** gives the same slopes, but its `vcovHC(type = "sss")` misses Stata's factor by 1.0% [cmp: *_fe2_cl, plm twoways] |
| PD11 | **Data layout, rejections and Notices** | **Rejections:**<br>- duplicate (unit, time) pairs;<br>- a time variable that is not integer-valued;<br>- fewer than two units;<br>- FE with no residual df;<br>- RE with no more units than between-regression terms;<br>- FD with no unit observed in two consecutive periods.<br>**Long format:** a Unit variable (any type) and a Time variable (integer-valued numbers), both required.<br>**Gaps are allowed.** **FD differences only adjacent periods,** "adjacent" meaning a step of the time variable's period. **The period** is the greatest common divisor of the within-unit time differences, named in a footnote.<br>**Notices:**<br>- **time-invariant covariates under FE and FD:** omitted, with a Notice naming them (CONVENTIONS 4);<br>- **singleton units under FE:** an INFO Notice with their count;<br>- **FD:** an INFO Notice with the number of rows that have no previous period because of a gap;<br>- **fewer than 30 units under cluster-robust SEs:** the WARNING of CONVENTIONS 4;<br>- **a negative $\hat\sigma_u^2$:** PD3's INFO Notice;<br>- **missing values:** listwise, with the CONVENTIONS 4 Notice.<br>**No message** for a unit whose covariates never change, or a covariate constant within only some units | The period fixed at 1, as Stata's default `xtset`, so a time variable in steps of 2 would leave FD with no observations and be rejected | **Duplicates:**<br>- `xtset id year` stops with "repeated time values within panel", r(451);<br>- with only `xtset id`, `xtreg, fe` fits all 601 rows without a word;<br>- `regress D.` then stops with "time variable not set", r(111);<br>- plm warns "duplicate couples (id-time)" and fits 601 rows [beh: dup_*].<br>**Gaps:** Stata's `D.` is missing across a gap, so `pu` gives 353 differences. **plm's `fd` differences consecutive rows across gaps (470)**; made into one unit per run of consecutive years, it reproduces Stata exactly [beh: u_fd_conv; cmp: u_fd_conv, plm fd, runs as units].<br>**Steps of 2:** Stata infers a period of 1 ("2001 to 2011, but with gaps"), so `D.` gives "no observations", r(2000); with `delta(2)` it gives 500 differences. plm gives 500 [beh: delta2_*].<br>**Singletons** (2 in `pu`) are kept by Stata and plm, and count in $N$ and $n$: $N - n - k$ = 466 [beh: u_fe_conv, data].<br>**Time-invariant covariates under fe:** "note: z omitted because of collinearity"; `i.sector` loses both levels; plm drops `z` silently [beh: *_fe_z, *_fe_sector].<br>**Other cases:**<br>- `pconst` and a covariate constant in 3 units fit without a message [beh: const_*, part_fe];<br>- one unit under `re`: "insufficient observations", r(2001); two units fit with $\sigma_u = 0$ [beh: one_re, two_re] |
| PD12 | **Weights** | **None in 0.11** (`weightsSupport: none`; jamovi's data-level weights get CONVENTIONS 4's Notice) | Probability weights for Pooled, FE and FD only, constant within units, with cluster-robust SEs forced | **Stata:**<br>- `xtreg, fe` accepts pweights, aweights and fweights, but only when constant within units: "weight must be constant within id", r(199);<br>- re, be and cre refuse all weights: "weights not allowed", r(101);<br>- `regress` (pooled and FD) takes pweights;<br>- `estat mundlak` refuses after a weighted fe [beh: *_fe_pw*, *_fe_aw, *_fe_fw, *_re_pw, *_be_pw, *_cre_pw, *_pool_pw, *_fd_pw, *_mund_fepw].<br>The hand versions of the weighted fe, pooled and FD fits agree with Stata within $1.5 \times 10^{-14}$ [cmp: *_fe_pw, *_pool_pw, *_fd_pw]. **Weights would work for three of the five estimators and for neither test** |
| PD13 | **Data** | **Validation data:** two simulated panels on `pb`'s design, drawn by a new script from a new seed:<br>- `sim_panel`, balanced (150 units × 6 years);<br>- `sim_panel_unbal`, unbalanced, with gaps and singleton units.<br>The design: AR(1) errors; $a_i$ correlated with $x_1$ (FE and RE differ, and Mundlak matters); a time-invariant continuous $z$ and factor; a factor that varies within units; a region variable that nests the units.<br>**Both bundled in the Data Library.** **No real dataset in 0.11** | **Also bundle plm's Grunfeld data** (10 firms × 20 years, 200 rows; plm is GPL (>= 2), compatible with the module's GPL (>= 2)) as the classic FE, RE and Hausman example | **plm's documentation:** its Grunfeld data "is the same data as used in Baltagi (2001)", and "various versions of the Grunfeld data circulate online … some of which contain errors in a few data points" (Kleiber and Zeileis 2010) (plm 2.6-7, `?Grunfeld`). **Whether Stata's `webuse grunfeld` is the same version was not checked** (it would need a download), so a student comparing the two programs might not get the same numbers. The simulated panels have a known truth |
| PD14 | **Between** | **OLS on the unit means** (Stata's `be` default), model-based SEs only, t with $n - K$ df and F$(k, n - K)$ | Offer `wls` (weighted by $T_i$) as an option | `be` and `be wls` reproduced within $3 \times 10^{-14}$ [cmp: *_be, *_be_wls]. plm's `between` is the unweighted form [cmp: *_be, plm] |
| PD15 | **First differences** | **An intercept, as Stata and plm include one.** Its coefficient is the average change per period; a footnote says so.<br>**Factors:** differenced dummies built by the module. Stata cannot difference factor variables: `D.i.f` stops, r(198) [beh: *_fd_fv].<br>**Time effects:** PD10 | No intercept (`regress …, nocons`) | `regress D.y D.x1 D.x2 D.f2 D.f3` reproduced within $3 \times 10^{-14}$, model-based and clustered [cmp: *_fd_*]. plm's `fd` includes an intercept ([beh: *_fd_conv, plm]; the comparisons match by name, `_cons`) |
| PD16 | **Maximum-likelihood random effects** (`xtreg, mle`) | **Not offered**: the plan's random effects is GLS | Offer it as a variance-component choice | **`xtreg, mle` agrees with `nlme::lme(method = "ML")`:**<br>- coefficients and $\ell$ within $4.2 \times 10^{-10}$;<br>- $\sigma_u$ and $\sigma_e$ within $5 \times 10^{-8}$ (nlme's printed precision).<br>**The variances differ by up to 7%:** Stata uses the observed information of the full likelihood, nlme $(X'V^{-1}X)^{-1}$ [cmp: *_re_mle]. `mle` accepts `vce(cluster id)` [beh: *_re_mle_cl] |

### Conventions and exceptions

- **CONVENTIONS 3:**
  - **t for Pooled, FE, FD and Between; z for Random effects** (PD6, an exception, because Stata and plm both report z);
  - the finite-sample factors follow Stata per estimator (Section 1, "Variances");
  - every table states its SE type, factor and distribution in a footnote.
- **CONVENTIONS 4:**
  - listwise deletion with a Notice;
  - factors with treatment contrasts and the first level as reference;
  - collinear and time-invariant terms omitted with a Notice (PD11);
  - the WARNING for fewer than 30 clusters (clusters are the units, PD5);
  - **probability weights in the analysis's own Weights box,** for Pooled, FE and FD only (PD12). Zero and negative weights are dropped with the shared Notices; model-based SEs with weights are rejected, as CONVENTIONS 4 requires (P1-D2 as settled), and so are Random effects and Between (P1-D3 as settled). No likelihood statistic is shown in any case (P1-D9). Under weights the statistics without a consistent weighted form are omitted (P1-D8 as settled).
- **CONVENTIONS 6.4, the R equivalent** (Section 3, "R equivalent"):
  - **Pooled:** `lm()` with `sandwich::vcovCL(type = "HC1")`, which gives Stata's factor, weights included.
  - **FE:**
    - unweighted: plm's `within`, with `vcovHC(type = "sss")` times $(N-k)/(N-k-1)$, and `within_intercept()` for the intercept;
    - weighted: `lm()` with the unit dummies and weights, and `sandwich::vcovCL(type = "HC0", cadjust = FALSE)` times Stata's factor. plm's `vcovHC()` refuses weighted fits (P1 findings).
  - **RE:** plm's `random.models = c("within", "between")`, exact (PD3).
  - **Between:** plm's `between`.
  - **FD:** `lm()` on differences built by base R with the period rule, weighted or not. plm's `fd` differences across gaps (P0) and stops with weights (P1).
  - **CRE:** plm's random model on the formula with the unit means, which a line of base R computes.
  - **The Hausman and Mundlak tests, $F_f$ and the LM test:** base R (the owner, P0 approval), with the generalized inverse by `svd()`.
  - **$R^2$ and the variance components:** base R, Stata's definitions.

### P1 findings: the weighted statistics (`validation/exploration/p1_r_weights.R`, 2026-11-10)

**What the script does:** it checks every statistic `xtreg, fe` and `regress` post under pweights in P0's weighted fits (`b_fe_pw`, `u_fe_pw`, `b_pool_pw`, `u_pool_pw`, `b_fd_pw`, `u_fd_pw`), by hand and with plm and `lm`. It ran in 2.1 s, writing `p1_weights_compare.csv` to the folder named by `P1_OUT` (`jamovi_dev\p1_work`). **Every hand value agrees with Stata's within $1.0 \times 10^{-14}$** [w1: case, quantity]. The definitions:
- **The weights are normalized to sum to $N$** (pweights). $\text{RSS} = \sum w\hat e^2$: Stata's `e(rss)`, 351.98 on `pb`.
- **Fixed effects:**
  - $\hat\sigma_e = \sqrt{\text{RSS}/(N - n - k)}$; `e(rmse)` is $\sqrt{\text{RSS}/(N - k - 1)}$ (not shown by the module);
  - **within $R^2$ weighted:** $1 - \text{RSS}/\sum w\tilde y^2$;
  - **between and overall $R^2$, $\hat\sigma_u$ and `corr` unweighted,** computed from the weighted coefficients, as `xtreg_fe.ado` computes them (its `summarize` and `correlate` take no weights) [src: `xtreg_fe.ado`];
  - $\hat\rho$ from those $\hat\sigma_u$ and $\hat\sigma_e$;
  - **$F$:** the Wald F with the clustered variance, numerator df $k$, Stata's `e(df_b)`. Under clustering `e(df_m)` is $k - 1$, a bookkeeping value: 3 for 4 slopes, weighted or not [st: b_fe_cl, b_fe_pw, df_m];
  - **no $F_f$ under weights** (Stata posts it only under `vce(conventional)`);
  - `e(ll)` is posted but not displayed.
- **`regress` (pooled, FD):** $R^2$ weighted, $1 - \text{RSS}/\sum w(y - \bar y_w)^2$; `e(rmse)` $= \sqrt{\text{RSS}/(N - K)}$; $F$ the Wald F.
- **FD:** a difference row carries its own row's weight (constant within units, so the same as the previous row's).
- **plm 2.6-7:**
  - `plm(..., weights =)` gives the weighted coefficients for `pooling` and `within` (within $6 \times 10^{-15}$);
  - **`vcovHC()` stops on a weighted fit:** "vcovXX functions not implemented for weighted panel regressions";
  - **`plm(model = "fd", weights =)` stops:** "variable lengths differ (found for 'X')" (the same call without weights runs).
- **`lm()` with weights:**
  - **FE:** with `factor(unit)` and `sandwich::vcovCL(cluster = ~unit, type = "HC0", cadjust = FALSE)` times $\frac{G}{G-1}\frac{N-1}{N-k-1}$, it reproduces `xtreg, fe`'s weighted variance within $4.8 \times 10^{-15}$;
  - **pooled:** with `vcovCL(type = "HC1")` it reproduces `regress`'s within $2.5 \times 10^{-15}$ [w1: *_fe_pw, *_pool_pw].
- **Not covered by P1:** two-way weighted FE and FD (time dummies added). They use the same formulas and are references in P2's grid (Section 4).

### Settled at the P1 approval (the owner, 2026-11-10)

| | Settled |
|---|---|
| P1-D1, P1-D4 to P1-D6, P1-D9 to P1-D16 | As recommended |
| P1-D2 | **Changed: the alternative.** Model-based SEs with a weight variable set are rejected, as CONVENTIONS 4 requires in every other analysis, with the module's usual message (`weights_se_not_allowed`): "Probability weights require cluster-robust standard errors." (the other analyses' "Robust or Clustered", Panel Regression having no Robust type) |
| P1-D3 | **Changed: Random effects (with or without Mundlak) and Between with a weight variable set are rejected** (`weights_estimator_not_allowed`), with a message saying they have no weighted form here and naming the estimators that accept weights. **The Hausman rows with weights:** hidden with an INFO Notice, as recommended (`weights_hausman_not_available`) |
| P1-D7 | **As the owner settled it at P1:** both rows, with a footnote that the two statistics coincide on balanced panels and can differ on unbalanced ones. **Superseded by P2-D1 (below):** the premise came from P0's plm-style construction; under the specification's (Stata's) construction the two are the same statistic on every panel |
| P1-D8 | **Changed: the alternative.** Under weights, within $R^2$ and $\hat\sigma_e$ only. Between and overall $R^2$, $\hat\sigma_u$ and $\hat\rho$ are blank, with a footnote that they are omitted because they have no consistent weighted form. A README note says what Stata prints instead (P1 findings) |
| PD4 (confirmed) | **Cluster-robust SEs stay the default.** The coefficient footnote always names the clustering: "clustered by unit ({unit}, G = {G} units)" (Section 3, "SE footnotes"; *run*, since G depends on the data) |
| Monte Carlo (addition, for P3) | **A design with AR(1) idiosyncratic errors within units** (ρ 0.5, plus the unit effect). It reports the coverage of model-based and cluster-robust SEs for Pooled OLS, FE and RE. The README's panel section uses its result to explain why cluster-robust SEs are the default (Section 4, design E) |

### Settled at the P2 Stage A decisions (the owner, 2026-11-10)

| | Settled |
|---|---|
| P2-D1 | **Under cluster-robust SEs, one row,** labeled "Mundlak test (robust Hausman)", with the footnote "The fully robust Hausman test and the Mundlak test are the same test." It is shown when the Hausman checkbox or the Mundlak correction is on.<br>**Under model-based SEs, PD8 unchanged:** the classic Hausman test (`sigmamore`) and the Mundlak test are separate rows, each shown with its own option.<br>**The reason:** under the specification's construction, which is Stata's, the robust Hausman statistic (the auxiliary regression) and the clustered Mundlak test are the same statistic on balanced and unbalanced panels alike (Section 1, "The tests"; P2 Stage A: 103.5897874905 both on `sim_panel_unbal`). **P0's unbalanced difference came from plm's construction**, an intercept of 1 and $\theta_i$ from plm's `swar`, which P0's hand version copied; a README note says so. The grid keeps the unbalanced case showing the equality |
| P2-D2 | **A rejection, `re_no_within_df`,** as proposed: "Random effects needs variation within units to estimate σe: {N} observations, {n} units and {k} time-varying slopes leave no degrees of freedom." Its edge case is `singletons` under RE (Stata r(2001)); its test is in P-4; it is checked with `re_too_few_units`, in step 4 of the order of the checks |
| CLAUDE.md (addition) | `validation/panel_r_lib.R` added to CLAUDE.md's list of unnumbered validation libraries |

### P1 design choices (proposed with this specification, 2026-11-10; settled above)

| | Choice | Recommendation | Alternative |
|---|---|---|---|
| P1-D1 | **The default estimator** | **Fixed effects**, the estimator the course builds on and the one most panel questions start from | Pooled OLS, the first in the list |
| P1-D2 | **Model-based SEs chosen with weights set** | **The fit uses cluster-robust SEs,** with an INFO Notice (`weights_se_cluster`): "Probability weights need cluster-robust standard errors, so they are used. Model-based standard errors and the F test of the unit effects are not available with weights." The Model-based radio button is disabled while weights are set, if P1-D4's rule works | **Reject,** as the other analyses' `weights_se_not_allowed` does ("Probability weights require Robust or Clustered standard errors.") |
| P1-D3 | **Random effects or Between chosen with weights set; the Hausman test with weights** | **RE or Between:** the Panel Summary is shown, every estimation table is hidden, and a WARNING Notice (`weights_estimator_not_available`) says: "Random effects has no sound weighted form here, so no estimates are shown. Remove the probability weights, or choose Pooled OLS, Fixed effects or First differences." (and "Between estimation …"). **The Hausman test:** its rows are hidden, with an INFO Notice (`weights_hausman_not_available`). The Mundlak and Hausman checkboxes are disabled while weights are set (P1-D4) | A rejection (`jmvcore::reject`) for RE and Between with weights, which shows jamovi's error box |
| P1-D4 | **Enable rules that test the weight box** (`enable: (!weights && …)`) | **Written into `.u.yaml`, and verified in P4** in both series with a probe. CLAUDE.md records `enable:` working on CheckBox, RadioButton, TextBox, ComboBox and Label controls, but not whether an expression can test a variable box for a value. **If it cannot,** those rules lose their weight clause, and the R Notices of P1-D2 and P1-D3 carry the rule alone. The schema accepts the key either way | No weight clause in any rule; only the Notices |
| P1-D5 | **The tables** | **Seven:**<br>- Panel Summary;<br>- Model Fit;<br>- Variance Components (FE, RE);<br>- Coefficients;<br>- Unit Means (Mundlak);<br>- Time Effects;<br>- Specification Tests.<br>Section 3, "Results" | Variance Components and Specification Tests folded into Model Fit, which would then carry up to 14 columns |
| P1-D6 | **The time dummies' coefficients** | **A Time Effects table of their own,** shown whenever Time effects is on, so the Coefficients table stays the same size as the model grows | In the Coefficients table, after the covariates |
| P1-D7 | **The Hausman test under cluster-robust SEs, with Mundlak also on** | **Both rows shown.** They are the same Wald test (P0: the robust Hausman is the Mundlak test with clustered SEs), so a footnote says they coincide | Only the Mundlak row, with the Hausman checkbox's row hidden and a footnote |
| P1-D8 | **What Model Fit and Variance Components show under weights** | **What Stata reports** (P1 findings). A footnote says which are weighted:<br>- within $R^2$ and $\hat\sigma_e$ weighted;<br>- between and overall $R^2$, $\hat\sigma_u$ and $\hat\rho$ computed without weights from the weighted coefficients.<br>The footnote: "With probability weights, R² within and σe are weighted; R² between, R² overall and σu are computed without weights from the weighted estimates, as Stata does." | Hide between and overall $R^2$, $\hat\sigma_u$ and $\hat\rho$ under weights, as a mixture a student could misread |
| P1-D9 | **Log likelihood** | **Not shown for any estimator,** weighted or not: `xtreg` does not display it, nor does `regress`. So no "pseudolikelihood" label arises. The weighted results are labeled in the SE footnote ("Estimates are weighted by {w} (probability weights, constant within units).") and in P1-D8's footnote | Show `e(ll)` as "Log likelihood" or "Log pseudolikelihood" |
| P1-D10 | **The time variable and the period** | **The variable:**<br>- numeric with integer values; a Nominal or Ordinal integer column is converted with `jmvcore::toNumeric()` before rows are dropped;<br>- text, or a non-integer value, is rejected.<br>**The period** is the greatest common divisor of the differences between consecutive times within units (PD11). **When no unit has two times** (every unit a singleton) **or the sample has one time value:**<br>- the period is not defined, and the note reads "Time step: not defined (no unit has two time values).";<br>- FD rejects; FE rejects for want of df; Pooled, RE and Between run | The period from the distinct time values of the whole sample. It would differ only when every unit's times are spaced more widely than the sample's |
| P1-D11 | **Singleton units** | **FE (one-way and two-way):** an INFO Notice with their count. **FD:** they give no difference, counted in the FD Notice with the gap rows. **RE, Pooled, Between:** no message, since they contribute | A Notice under every estimator |
| P1-D12 | **The validation and bundled data** (PD13) | **A household savings panel** (Section 4, "The validation data"):<br>- `household`, `year` (2019 to 2024), `savings_pct`;<br>- time-varying `income_k` (correlated with the household effect) and `debt_ratio`;<br>- time-invariant `educ_yrs` and `region`, a factor;<br>- a factor `employment` that changes within households;<br>- `hh_weight`, a survey weight constant within households.<br>Two panels: `sim_panel` (150 × 6, balanced) and `sim_panel_unbal` (200 households, each row kept with probability 0.7) | P0's generic names (`x1`, `x2`, `z`, `f`, `sector`) |
| P1-D13 | **Name and place** | **"Panel Regression"** (`panelreg`), menu Econometrics after Interval Regression, `menuGroup: Econometrics`, version `0.11.0`. Module version 0.11.0 | A menu subgroup "Panel data" (none of the other analyses has one) |
| P1-D14 | **Where the R equivalent's test finds plm** | **From the validation library,** through `validation/r_validation_lib.R`'s finder (`RM_VALIDATION_LIB`, or `..\tools\r_validation_lib`):<br>- plm is not in R's main library and must not go in `DESCRIPTION` (CLAUDE.md);<br>- the test puts that library at the end of `.libPaths()` for its own run only;<br>- it skips with a stated reason if plm 2.6-7 is absent there. **A gate counts that skip as a failure.**<br>sandwich (in the main library) and MASS are used as they are | Install plm into the main library. That changes the machine's R setup and would need the owner (CLAUDE.md) |
| P1-D15 | **The Specification Tests table's checkbox** | **One checkbox, "Specification tests", on by default.** It shows:<br>- the F test of the unit effects (FE, model-based, unweighted);<br>- the Breusch and Pagan LM test (RE);<br>- the Mundlak test (when the correction is on);<br>- the Hausman test (when its checkbox is on). | Each test always shown, with no checkbox |
| P1-D16 | **The pipeline's grid** | **Section 4, "The reference grid":** 25 fits on each of the two panels, the weighted cases included, plus the tests | A smaller grid without the two-way weighted FD cases |

---

## 1. The models (P0)

**Notation.** Unit $i = 1, \dots, n$ observed in $T_i$ periods, $N = \sum_i T_i$. $x_{it}$ holds the covariate columns that vary within some unit ($k$ of them after omissions); $z_i$ the time-invariant columns; $K$ counts every column of the fitted design including the intercept. $\bar w_i$ is unit $i$'s mean of $w$ over its rows in the estimation sample; $\tilde w_{it} = w_{it} - \bar w_i$; $G$ is the number of clusters ($n$ when clustering by unit).

### The estimators, as Stata computes them (every formula reproduced by hand: Section 6, "P0 result")

- **Pooled OLS** (`regress`): OLS of $y_{it}$ on $(x_{it}, z_i, 1)$.
- **Fixed effects** (`xtreg, fe`):
  - **slopes:** OLS of $\tilde y_{it}$ on $\tilde x_{it}$;
  - **the intercept and the variance:** from the regression of $\tilde y_{it} + \bar{\bar y}$ on $(\tilde x_{it} + \bar{\bar x}, 1)$, the grand means added back, $\widehat{\_cons} = \bar{\bar y} - \bar{\bar x}'\hat\beta$;
  - **$\hat\sigma_e^2$** $= \text{RSS}/(N - n - k)$;
  - **$\hat u_i$** $= \bar y_i - \bar x_i'\hat\beta - \widehat{\_cons}$, with $\hat\sigma_u$ the SD of the $\hat u_i$ over units ($n - 1$ denominator) and $\hat\rho = \hat\sigma_u^2/(\hat\sigma_u^2 + \hat\sigma_e^2)$;
  - **`corr`** $= \text{corr}(x_{it}'\hat\beta + \widehat{\_cons}, \hat u_i)$;
  - **$F_f$** $= \big((\text{RSS}_{pooled} - \text{RSS})/(n-1)\big)/\big(\text{RSS}/(N - n - k)\big)$.
- **Two-way FE:** FE with time dummies among the $x_{it}$.
- **Between** (`xtreg, be`): OLS of $\bar y_i$ on $(\bar x_i, z_i, 1)$, one row per unit; with `wls`, weights $T_i$.
- **Random effects** (`xtreg, re`):
  - $\hat\sigma_e$ and $\hat\sigma_u$ as PD3;
  - $\theta_i = 1 - \hat\sigma_e/\sqrt{T_i\hat\sigma_u^2 + \hat\sigma_e^2}$;
  - OLS of $y_{it} - \theta_i\bar y_i$ on $(x_{it} - \theta_i\bar x_i,\ z_i(1 - \theta_i),\ 1 - \theta_i)$.
- **First differences** (`regress D.y D.x`): OLS of $\Delta y_{it}$ on $(\Delta x_{it}, 1)$ over the rows whose previous period (time minus the period) is present.
- **Correlated random effects** (`xtreg, cre`): RE on $(x_{it}, z_i, \bar x_i)$, the variance components re-estimated on that design.

### Variances (Stata's factors; reproduced by hand to $10^{-12}$ or better)

| Estimator | Model-based | Cluster-robust (by unit) | Distribution |
|---|---|---|---|
| Pooled, FD (`regress`) | $\frac{\text{RSS}}{N - K}(X'X)^{-1}$ | $\frac{G}{G-1}\frac{N-1}{N-K}$ CR0 | t$(N - K)$; t$(G - 1)$ |
| FE (`xtreg, fe`) | $\hat\sigma_e^2(Z'Z)^{-1}$, $Z = (\tilde x + \bar{\bar x}, 1)$ | $\frac{G}{G-1}\frac{N-1}{N-k-1}$ CR0 on $Z$: the absorbed unit effects not counted, the intercept counted. Stata's V[x1, x1] over the hand version: 1.000000000000; with $\frac{N-1}{N-n-k}$ it would be 0.8336 [beh: b_fe_cl, hand] | t$(N - n - k)$; t$(G - 1)$ |
| RE, CRE (`xtreg, re`) | $\frac{\text{RSS}^*}{N-K}(X^{*\prime}X^*)^{-1}$ on the $\theta$-transformed data | $\frac{G}{G-1}\frac{N-1}{N-K}$ CR0 on the transformed data. Over the hand version: 1.000000000000; with $G/(G-1)$ alone, 1.0084 [beh: b_re_cl, hand] | z |
| Between (`xtreg, be`) | $\frac{\text{RSS}_B}{n-K}(\bar X'\bar X)^{-1}$ | not available (r(198)) | t$(n - K)$ |

- **plm's `vcovHC(method = "arellano", type = "sss", cluster = "group")`** uses $\frac{G}{G-1}\frac{N-1}{N-K_{plm}}$, with $K_{plm}$ the number of plm coefficients:
  - **pooled and RE:** that is Stata's factor [cmp: *_pool_cl, b_re_cl, plm];
  - **FE:** $K_{plm} = k$ (no intercept), so it is $(N-k-1)/(N-k)$ times Stata's: 0.99832 on `pb` [beh: b_fe_cl, plm];
  - **two-way FE:** off by 1.0%.
- **`lm` with `sandwich::vcovCL(type = "HC1")`** gives Stata's pooled factor, and `vcovHC(type = "HC1")` Stata's `vce(robust)` [cmp: *_pool_*, lm+sandwich].
- **Model tests:**
  - **pooled, FD:** F$(K-1, \cdot)$;
  - **FE:** F$(k, N - n - k)$ model-based, F$(k, G - 1)$ clustered;
  - **RE:** Wald $\chi^2_k$ with the selected variance;
  - **Between:** F$(K - 1, n - K)$;
  - all reproduced by hand [cmp: *F, chi2].

### $R^2$ (Stata's definitions; reproduced by hand)

| Estimator | Within | Between | Overall |
|---|---|---|---|
| FE | $1 - \text{RSS}/\sum\tilde y^2$ (equals plm's `r.squared`) | $\text{corr}^2(\bar x_i'\hat\beta, \bar y_i)$ over units | $\text{corr}^2(x_{it}'\hat\beta, y_{it})$ |
| RE, CRE, BE | $\text{corr}^2$ of the within-demeaned fitted values and outcome | $\text{corr}^2$ of the unit means (for BE, the means regression's own $R^2$) | $\text{corr}^2(x_{it}'\hat\beta, y_{it})$ |
| Pooled, FD | the ordinary $R^2$ | | |

On `pb`, FE gives within 0.4578, between 0.4923 and overall 0.4028; RE 0.4565, 0.6257 and 0.5680; BE 0.3778, 0.7292 and 0.5464 [cmp].

### The tests

- **Hausman** (`hausman.ado`):
  - the statistic is $(b - B)'(V_b - V_B)^{+}(b - B)$ over the common coefficients without `_cons`;
  - $^{+}$ is the Moore-Penrose inverse by SVD, with singular values below $\max(\text{sv}) \cdot k \cdot 10^{-9}$ set to zero, and df = rank;
  - **a deliberate difference from `hausman.ado`** (the owner's decision, RELEASE_1_0_PLAN.md, R3, F7, 2026-11-12): the module applies that rule to the difference scaled by the fixed-effects variance's diagonal, $S(V_b - V_B)S$ with $S = \mathrm{diag}(V_b)^{-1/2}$, and to $S(b - B)$. When the difference has full rank the statistic is the same; but `hausman.ado`'s rule, on the unscaled difference, depends on the covariates' units. In the R3 edge-case matrix, a covariate multiplied by $10^{-8}$ changed Stata's rule from 92.45 on 4 df to 58.22 on 1 df, because the rescaled covariate's variance dominated the singular values. The scale is the FE variance's diagonal, not the difference's own, which can be negative;
  - **the variants:** `sigmamore` multiplies $V_{FE}$ by $(\text{rmse}_{RE}/\hat\sigma_{e,FE})^2$; `sigmaless` multiplies $V_{RE}$ by the inverse.

  On `pb` the statistics are 423.24 (plain), 45.49 (sigmamore) and 48.93 (sigmaless); on `pu` 101.91, 57.40 and 62.57. Two-way: 520.89 and 107.75 with df 9 [cmp: *_haus*].
- **The robust Hausman test** (P1-D7 as settled; Wooldridge 2010, Section 10.7.3), the auxiliary regression:
  - $\theta_i$ comes from the RE fit **without** the means (Swamy and Arora, PD3);
  - OLS of $y_{it} - \theta_i\bar y_i$ on $(1 - \theta_i)$, $x_{it} - \theta_i\bar x_i$, $z_i(1 - \theta_i)$ and the within-demeaned time-varying columns $x_{it} - \bar x_i$ (time dummies included in two-way models);
  - the Wald $\chi^2$ of the last block's coefficients, with the cluster-robust variance and `regress`'s factor $\frac{G}{G-1}\frac{N-1}{N-K}$. In Stata it is $q \cdot F$ from `test` after `regress …, nocons vce(cluster id)`, $q$ the block's size.

  **It equals the Mundlak test with clustered SEs, on balanced and unbalanced panels alike** (P2 Stage A; Section 6, "P2 Stage A result"):
  - **On `sim_panel`:** 88.7117838113 both, one-way and two-way.
  - **On `sim_panel_unbal`:** 103.5897874905 both one-way, and 108.5620676437 both two-way.

  **Why they coincide:**
  - The unit means are collinear with $\bar x_i$ in the between regression and constant within units, so `xtreg, cre sa` drops them from both variance-component regressions. Its $\hat\sigma_u$ and $\hat\sigma_e$, and so $\theta_i$, are the plain RE fit's: 2.5511989162 both on `sim_panel_unbal`.
  - With the same $\theta_i$ and the quasi-demeaned intercept $(1 - \theta_i)$, the auxiliary regression is a reparameterization of the Mundlak regression: $(1 - \theta_i)\bar x_i = (x_{it} - \theta_i\bar x_i) - (x_{it} - \bar x_i)$. The two Wald tests are the same test, with the same CR1 factor (the same $K$).

  **P0's difference on `pu`** (90.61 against 85.48 [cmp: u_mund_crecl]) came from plm's construction, which P0's hand version copied: an intercept of 1 and $\theta_i$ from plm's `swar`, against Stata's default components in `estat mundlak`. It is not a property of the test. **Settled as P2-D1** (Section 0): one row under cluster-robust SEs, "Mundlak test (robust Hausman)".
- **Mundlak:** the Wald $\chi^2$ of the means' coefficients in the CRE fit:
  - **`pb`:** 48.93 model-based, 57.27 clustered (100 clusters);
  - **`pu`:** 62.92 and 85.48 (149 clusters);
  - **after fe** (no `z`): 55.38 and 54.92 on `pb` [cmp: *_mund_*].
- **Breusch and Pagan:** PD7. **`pb`:** LM 364.30, p $1.6 \times 10^{-81}$. **`pu`:** 141.11, p $7.6 \times 10^{-33}$ [cmp: *_xttest0].

### Under probability weights (P1; PD12 as settled)

**Pooled, FE (one-way and two-way) and FD only,** with the weights $w_i$ constant within units and normalized to sum to $N$.
- **Pooled and FD:** weighted least squares.
- **FE:** weighted least squares on the within-transformed data. The unit means are unweighted, which with weights constant within a unit equal the weighted ones. The intercept uses the weighted grand means.
- **Variances:** cluster-robust only, with the scores $w_i\hat e_{it}x_{it}$ summed by unit and each estimator's factor of "Variances" unchanged.
- **The statistics:** as "P1 findings: the weighted statistics" (Section 0).

### Data layout

PD11 and PD12 hold the findings: duplicates, gaps, steps other than 1, singletons, time-invariant covariates, weights, and clusters that do not nest units.

### Monte Carlo (`p0_r_mc.R`; 500 replications per design, 8 workers)

**The design:** $n = 100$, $T = 5$; $x_1 = c\,a_i + N(0,1)$, $z_i = d\,a_i + N(0,1)$; $\varepsilon$ iid $N(0,1)$; the truth $\beta_{x1} = 0.5$, $\gamma_z = 0.4$.

The table gives 95% coverage, model-based / clustered:

| Design | x1: FE | x1: RE | x1: CRE | z: RE | z: CRE |
|---|---|---|---|---|---|
| 1 balanced, $c = 0$ | 0.966 / 0.958 | 0.954 / 0.954 | 0.964 / 0.956 | 0.942 / 0.944 | 0.942 / 0.940 |
| 2 balanced, $c = 0.6$ | 0.946 / 0.938 | **0.018 / 0.020** | 0.944 / 0.938 | 0.870 / 0.944 | 0.934 / 0.928 |
| 3 unbalanced, $c = 0$ | 0.962 / 0.956 | 0.958 / 0.952 | 0.960 / 0.954 | 0.944 / 0.934 | 0.942 / 0.942 |
| 4 unbalanced, $c = 0.6$ | 0.950 / 0.954 | **0.050 / 0.054** | 0.946 / 0.948 | 0.920 / 0.942 | 0.944 / 0.932 |
| 5 balanced, $c = 0.6$, $d = 0.5$ | 0.952 / 0.954 | **0.048 / 0.064** | 0.952 / 0.952 | **0.008 / 0.014** | **0.332 / 0.344** |

- **RE's bias in x1** when $a_i$ is correlated with $x_1$: +0.215 (design 2), +0.233 (design 4) and +0.184 (design 5). **CRE removes it:** its bias is at most 0.0022 in absolute value, and its estimates equal FE's [mc: 1 to 5].
- **CRE does not fix a time-invariant covariate** correlated with $a_i$: z's bias is +0.166 (design 5).
- **Rejection rates at 5%** (designs 1 to 5):
  - **Mundlak, model-based:** 0.058, 1, 0.062, 1, 1;
  - **Mundlak, clustered:** 0.070, 1, 0.082, 1, 1;
  - **Hausman, plain:** 0.080, 0.906, 0.078, 0.986, 0.964, with negative statistics in 0, 9.4%, 0, 1.0% and 3.6% of replications;
  - **Hausman, `sigmamore`:** 0.058, 1, 0.062, 1, 1, never negative.
- **$\hat\sigma_u^2 < 0$:** in no replication [mc].
- **Time:** 28.4 s; each design took 5.4 to 5.6 s on 8 pinned workers.

---

## 2. Relation to R defaults and to Stata (P0; every R entry verified by running R)

| Quantity | Stata | R (plm 2.6-7 unless named) | Agreement |
|---|---|---|---|
| Pooled OLS, clustered | `regress …, vce(cluster id)` | `plm(model = "pooling")` + `vcovHC(type = "sss")`; `lm` + `sandwich::vcovCL(type = "HC1")` | exact |
| FE slopes, model-based V | `xtreg, fe` | `plm(model = "within")`, `vcov()` | exact |
| FE intercept | `_cons` | `within_intercept()` | exact |
| FE clustered | `xtreg, fe vce(cluster id)` | `vcovHC(type = "sss")` × $(N-k)/(N-k-1)$ | plm alone off by 0.17% (`pb`) |
| $F_f$ | `e(F_f)` (conventional only) | `pFtest(within, pooling)` | exact |
| Two-way FE | `xtreg … i.year, fe` | `effect = "twoways"` (slopes); `+ factor(year)` | slopes exact; plm's `sss` off by 1.0% (twoways) or 0.17% |
| RE, balanced | `xtreg, re` (= `sa`) | `random.method = "swar"` (default); `random.models = c("within", "between")` | exact |
| RE, unbalanced, default | `xtreg, re` | none | plm's `swar` differs (σ_u 0.7387 against 0.7732) |
| RE, unbalanced, `sa` | `xtreg, re sa` | `random.models = c("within", "between")` | exact |
| RE clustered | `xtreg, re vce(cluster id)` | `vcovHC(type = "sss")` | exact where the RE fit is |
| RE: amemiya, walhus, nerlove | none | `random.method` | differ (3.4% to 66% in $\hat\sigma_u$) |
| RE by ML | `xtreg, mle` | `nlme::lme(method = "ML")` | b and $\ell$ to $4 \times 10^{-10}$; V up to 7% |
| Between | `xtreg, be` | `plm(model = "between")` | exact |
| FD | `regress D.y D.x` | `plm(model = "fd")` | exact on balanced panels; across gaps plm differs (470 rows against 353) |
| Hausman, classic | `hausman fe re` (generalized inverse, df = rank, sign kept) | `phtest(within, random)` (`solve()`, df = coefficients, absolute value) | the same when positive and invertible |
| Hausman, robust | `estat mundlak` after a clustered fit | `phtest(method = "aux", vcov = …)` | **plm wrong with time-invariant covariates**; otherwise the same on balanced panels |
| BP LM | `xttest0` | `plmtest(type = "bp")` statistic; `type = "honda"` p | statistic exact; Stata's p is the one-sided (chi-bar) one |
| t or z | t (fe, be, regress), z (re) | t (within), z (random) in `summary()` | the same |
| Weighted pooled, clustered (P1) | `regress … [pw = w], vce(cluster id)` | `lm(weights =)` + `sandwich::vcovCL(type = "HC1")`; plm `pooling` with `weights =` (coefficients only) | exact; plm's `vcovHC()` refuses weighted fits |
| Weighted FE (P1) | `xtreg, fe [pw = w]` (clustered by default) | `lm(… + factor(unit), weights =)` + `vcovCL(type = "HC0", cadjust = FALSE)` × $\frac{G}{G-1}\frac{N-1}{N-k-1}$; plm `within` with `weights =` (coefficients only) | exact |
| Weighted FD (P1) | `regress D.y D.x [pw = w], vce(cluster id)` | `lm()` on the differences, `weights =`, `vcovCL(type = "HC1")` | exact (hand); plm `fd` with weights stops |

---

## 3. Package structure (P1)

One analysis on one estimator (PD1, PD2):

| | Panel Regression |
|---|---|
| Analysis name, R function | `panelreg`, `panelreg()` |
| Menu | Econometrics, after Interval Regression; `menuGroup: Econometrics` (P1-D13) |
| Version | `0.11.0` |
| Estimators | Pooled OLS, Fixed effects, Random effects (with the Mundlak correction), Between, First differences |
| `seType` order and default | `cluster` (default), `model` (PD4) |
| Weights | probability weights, constant within units; Pooled, FE and FD only (PD12) |

### The estimator (P3)

- **The signature:** `panelreg_fit(data, dep, unit, time, covs = character(0), factors = character(0), estimator = c("fe", "pooled", "re", "be", "fd"), timeEffects = FALSE, mundlak = FALSE, hausman = FALSE, seType = c("cluster", "model"), weights = NULL, ciWidth = 95)`.
- **What it returns:** it is exported, has no `jmvcore` dependency (hard rule 6), and returns codes and numbers:
  - **the panel summary:** units, rows, $T_i$ minimum, mean and maximum, units with a gap, singleton units, the period;
  - **the coefficients** with their term keys: `cov:`, `fac:`, the time dummies `time:<value>` and the means `mean:<key>`;
  - **$\hat V$** of the chosen type, and the model test;
  - **the fit statistics:** $R^2$ within, between and overall, or one $R^2$;
  - **the variance components:** $\hat\sigma_u$, $\hat\sigma_e$, $\hat\rho$, and $\theta_i$ per unit with its minimum, median and maximum;
  - **the specification tests:** $F_f$, LM, Mundlak, Hausman, each with its statistic, df and p, or a code when not computed;
  - **the notes:** codes with their data;
  - **the diagnostics:** the omitted terms, the rank, $\hat\sigma_u^2$ before truncation.
- **The Hausman test fits both FE and RE,** on the same sample and with the same covariates. FE drops the time-invariant columns; the test runs over the common coefficients (PD8).
- **Its files:**
  - `R/panelreg_fit.R`: the orchestration and the variances;
  - `R/panelreg_panel.R`: the panel checks (duplicates, the weights' constancy, the period, gaps and runs), and the within, between and first-difference transforms;
  - `R/panelreg_estimators.R`: pooled, within, between, RE with Swamy and Arora's components in Baltagi and Chang's form, FD and CRE;
  - `R/panelreg_tests.R`: $F_f$, the LM test, the Mundlak test, and the Hausman test (`sigmamore`, the SVD generalized inverse) with its robust form.
- **The jamovi layer:** `R/panelreg.b.R`, thin, over `R/panelreg_layer.R` (tables, footnotes, Notices, syntax). `jamovi/panelreg.{a,r,u}.yaml`, `compilerMode: tame`, version `0.11.0`, `weightsSupport: none` (the analysis's own Weights box; jamovi's data-level weights get the shared Notice).
- **Reused** (CONVENTIONS 8):
  - `prep_sample()`, `prep_subset()`, `prep_design()` and `collinear_columns()`;
  - the term keys and the weight handling (negative and zero weights);
  - the Notice helper (`layer_notice()`, `layer_shared_notice()` and the rest of `R/layer_common.R`), and `layer_sourcify_variables()`.

  **The unit and time variables** join the listwise deletion as `prep_sample()`'s extra columns (P3 adds the argument, the existing callers unchanged).

### Options (`panelreg.a.yaml`)

| Option | Type | Notes |
|---|---|---|
| `dep` | Variable | "Dependent Variable"; `permitted: [numeric]`, `suggested: [continuous]`, `default: null` |
| `unit` | Variable | "Unit"; `permitted: [factor, numeric, id]` (the installed schema's three types), `suggested: [nominal, id]`, `default: null` |
| `time` | Variable | "Time"; `permitted: [numeric, factor]` (a Nominal or Ordinal integer column is converted; P1-D10), `suggested: [continuous, ordinal]`, `default: null` |
| `covs` | Variables | "Covariates"; numeric, `default: null` |
| `factors` | Variables | "Factors"; factor, `default: null` |
| `estimator` | List | `fe` "Fixed effects (within)" (default, P1-D1), `pooled` "Pooled OLS", `re` "Random effects (GLS)", `be` "Between", `fd` "First differences" |
| `timeEffects` | Bool | "Time effects (two-way)"; false |
| `mundlak` | Bool | "Mundlak correction (correlated random effects)"; false |
| `hausman` | Bool | "Hausman test (fixed vs random effects)"; false |
| `seType` | List | `cluster` "Cluster-robust (by unit)" (default), `model` "Model-based" |
| `weights` | Variable | "Probability Weights"; `permitted: [numeric]`, `default: null` |
| `ci`, `ciWidth` | Bool, Number | "Confidence interval", "Confidence level"; true, 95 (50 to 99.9) |
| `panelSummary` | Bool | "Panel summary"; true |
| `varComp` | Bool | "Variance components"; true |
| `specTests` | Bool | "Specification tests"; true (P1-D15) |

### User interface (`panelreg.u.yaml`, `compilerMode: tame`)

```
Panel Regression
  -> Dependent Variable
  -> Unit
  -> Time
  -> Covariates
  -> Factors
  -> Probability Weights (Pooled OLS, Fixed effects and First differences only)
  Model
    Estimator  [Fixed effects (within) v]
    [ ] Time effects (two-way)                         enable: (estimator:fe || estimator:pooled || estimator:re || estimator:fd)
    [ ] Mundlak correction (correlated random effects) enable: (estimator:re && !weights)                    (P1-D4)
    [ ] Hausman test (fixed vs random effects)         enable: ((estimator:fe || estimator:re) && !weights)  (P1-D4)
  Standard Errors
    (o) Cluster-robust (by unit)                       enable: (estimator:fe || estimator:pooled || estimator:re || estimator:fd)
    ( ) Model-based                                    enable: (!weights)        (P1-D4)
  [x] Confidence interval   Confidence level [95] %    enable: (ci)
  [x] Panel summary
  [x] Variance components                              enable: (estimator:fe || estimator:re)
  [x] Specification tests
```

- **Variable boxes:** they carry labels, not `enable:` rules, which have no effect on a `VariablesListBox` (CLAUDE.md). The Weights box's label names the three estimators.
- **Disabled controls:** a checkbox left ticked while disabled is ignored by R without a Notice; its control shows it disabled. A stale radio choice gets the Notices of P1-D2 and `be_model_based`.
- **No JavaScript.**
- **P4 confirms each rule** against the installed schema and in the jamovi window, in both series (P1-D4).

### Results (`panelreg.r.yaml`)

**`clearWith`** on every estimation table:
- `dep`, `unit`, `time`, `covs`, `factors`, `estimator`, `timeEffects`, `mundlak`, `seType`, `weights`;
- `ciWidth` on the tables with intervals;
- `hausman` on Specification Tests only.

**Not in `clearWith`:** `ci`, `panelSummary`, `varComp` and `specTests`, which change only visibility.

**Footnotes** are set in `.init()` unless marked *run*. `.init()` builds the rows from the factors' levels with zero rows (CLAUDE.md); the time dummies' rows, which need the data, are added in `.run()`.

1. **Panel Summary** (`panelSummary`). Units | Observations | Min T | Mean T | Max T | Units with gaps | Singleton units; one row.
   - **The time-step note,** *run* and always (PD11): "Time step: {s}, inferred from the time variable." or "Time step: not defined (no unit has two time values)." (P1-D10).
   - **The panel's form,** *run*: "Balanced: every unit is observed at every time." or "Unbalanced: units are observed at different numbers of times."
   - With FD, *run*: "First differences use {m} pairs of consecutive observations."
2. **Model Fit.** The columns by estimator, set visible in `.init()`:
   - **FE, RE, Between:** N | R² within | R² between | R² overall | the model test;
   - **Pooled, FD:** N | R² | the model test.

   No Units or Clusters column (the owner, P4 approval): the clusters are always the units, which the Panel Summary counts and the SE footnote gives as G.

   **The model test:** F | df1 | df2 | p for Pooled, FE, Between and FD; Wald χ² | df | p for RE.
   - **Footnotes:**
     - **the $R^2$ definitions, by estimator:**
       - FE: "R² within is from the regression on deviations from unit means; R² between and R² overall are squared correlations of the fitted values (without the unit effects) with the unit means and with the outcome.";
       - RE and Between: "Each R² is the squared correlation of the fitted values with the outcome: within units, between unit means, and overall.";
       - Pooled and FD: "R² of the {pooled | first-difference} regression.";
     - **the model test:** "F test of the slopes, using the selected standard errors." or "Wald χ² test of the slopes, using the selected standard errors."; with the Mundlak correction, "Wald χ² test of the covariates' slopes, the unit means excluded (they have the Mundlak test)." (as `xtreg, cre`'s `e(chi2)`; P2 Stage A);

       *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W23.
     - **with weights** (P1-D8 as settled), *run*: R² between and R² overall blank, and "R² between and R² overall are omitted with probability weights: they have no consistent weighted form. R² within is weighted." (Pooled and FD keep their one R², weighted, as the weighted regression's own);
     - **the few-clusters caution,** under cluster-robust SEs (CONVENTIONS 4).
3. **Variance Components** (`varComp`; FE and RE). σu | σe | ρ | θ.
   - **θ** (RE only): one value when balanced. Unbalanced, three columns, θ minimum | θ median | θ maximum (over units).
   - **Footnotes:**
     - "σu is the standard deviation of the unit effects, σe that of the idiosyncratic error, and ρ = σu² / (σu² + σe²), the share of the variance due to the unit effects.";
     - **FE:** "σu is the standard deviation of the estimated unit effects.";
     - **RE:** "Swamy and Arora's estimates (Baltagi and Chang's form for unbalanced panels). θ = 1 − σe / √(Ti σu² + σe²) is the share of each unit's mean removed by the GLS transformation.";
     - *run*, `sigma_u_zero`: "The estimate of σu² was negative and is set to 0."
     - **with weights** (FE; P1-D8 as settled): σu and ρ blank, and "σu and ρ are omitted with probability weights: they have no consistent weighted form. σe is weighted."
4. **Coefficients.** Term | Estimate | SE | t or z | p | CI (Lower, Upper under the CI `superTitle`, shown with `ci`).
   - **An "Intercept" row** for every estimator; FE's is Stata's `_cons` (PD7).
   - **Footnotes:**
     - **the model, by estimator:**
       - **Pooled:** "Pooled OLS: one regression on all rows, ignoring the panel structure in the estimates.";
       - **FE:** "Fixed effects: deviations from each unit's means. The intercept is the average of the unit intercepts over the rows.";
       - **RE:** "Random effects: GLS, with the unit effects uncorrelated with the covariates.";
       - **Between:** "Between: OLS on the unit means, one row per unit.";
       - **FD:** "First differences of consecutive observations (time step {s}). The intercept is the average change per time step.";

         *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W22.
     - the SE footnote (below);
     - *run*, the reference levels;
     - the omitted rows (collinear, time-invariant under FE and FD).
5. **Unit Means (Mundlak)** (RE with `mundlak`). Term ("Mean of {x}") | Estimate | SE | z | p | CI.
   - **Footnotes:**
     - "The unit means of the time-varying covariates, over each unit's rows in the sample. With them the coefficients in Coefficients equal fixed effects' estimates; the means' coefficients measure how the unit effect moves with the covariates.";
     - **the owner's addition:** "The correction does not protect the coefficients of time-invariant covariates: if they are correlated with the unit effect, their estimates remain biased.";
     - *run*, the time-invariant terms without a mean: "{terms} do not vary within units, so they have no mean term.";
     - the SE footnote.
6. **Time Effects** (`timeEffects`; P1-D6). Term ("{time value}") | Estimate | SE | t or z | p | CI.
   - **Footnote,** *run*: "Effects of each time relative to {first time}{, the first time with a first difference}."
7. **Specification Tests** (`specTests`; P1-D15). Test | Statistic | df1 | df2 | p, the rows as they apply:
   - **"F test that all unit effects are zero"** (FE, model-based, unweighted): F(n − 1, N − n − k). Under cluster-robust SEs or weights the row is hidden, with the footnote "The F test of the unit effects assumes homoskedastic, independent errors, so it is shown only with model-based standard errors and no weights.";
   - **"Breusch–Pagan LM test for random effects"** (RE): LM with df1 1, the p one-sided (half the χ²(1) tail). Footnote: "Tests σu² = 0 against σu² > 0, from the pooled OLS residuals (Baltagi and Li's form for unbalanced panels). When σu is estimated at 0, LM is reported as 0 with p = 1.";
   - **Under model-based SEs** (PD8 unchanged; P2-D1), two separate rows:
     - **"Mundlak test: unit means jointly zero"** (RE with `mundlak`): Wald χ²(number of means). Footnote: "A small p-value is evidence that the unit effects are correlated with the covariates, so random effects without the correction is inconsistent; fixed effects and the correction are consistent either way.";
     - **"Hausman test: fixed vs random effects"** (`hausman`; FE or RE, unweighted): the classic test with σ from random effects in both variances (Stata's `sigmamore`), χ²(rank). Footnote: "Compares fixed and random effects over the coefficients they share, both variances scaled to the random-effects σ (Stata's sigmamore); df is the rank of the difference of the variances.";
     - *run*, a negative classic statistic (not expected with `sigmamore`, P0): the cells blank, "The difference of the variances is not positive definite here, so the classic test is not valid. Choose cluster-robust standard errors for the robust form.";
   - **Under cluster-robust SEs** (P2-D1), one row, **"Mundlak test (robust Hausman)"**, shown when `hausman` (FE or RE, unweighted) or `mundlak` (RE) is on:
     - Wald χ²(q) of the unit means in the correlated random-effects regression with cluster-robust SEs. It is the same statistic as the auxiliary-regression Hausman test (Section 1, "The tests");
     - Footnote: "The fully robust Hausman test and the Mundlak test are the same test." With the Mundlak correction on, the Mundlak footnote above follows it;
8. **Notices** (Section "Rejections and Notices"), through the Notice helper.

**SE footnotes** (Coefficients, Unit Means, Time Effects; *run* under cluster-robust SEs, since they hold G). With weights each ends "Estimates are weighted by {w} (probability weights, constant within units)."

| Estimator, SE type | Footnote |
|---|---|
| Pooled or FD, cluster-robust | "Cluster-robust standard errors, clustered by unit ({unit}, G = {G} units), with the adjustment G/(G − 1) × (N − 1)/(N − K). They allow any correlation within a unit over time. t tests with G − 1 degrees of freedom." |
| FE, cluster-robust | "Cluster-robust standard errors, clustered by unit ({unit}, G = {G} units), with the adjustment G/(G − 1) × (N − 1)/(N − k − 1), k the slopes (the unit effects are not counted). They allow any correlation within a unit over time. t tests with G − 1 degrees of freedom." |
| RE, cluster-robust | "Cluster-robust standard errors, clustered by unit ({unit}, G = {G} units), from the GLS-transformed regression, with the adjustment G/(G − 1) × (N − 1)/(N − K). z tests and normal-based confidence intervals." |
| Pooled or FD, model-based | "Model-based standard errors: they assume independent errors with a constant variance. t tests with N − K degrees of freedom." |
| FE, model-based | "Model-based standard errors: they assume independent errors with a constant variance. t tests with N − n − k degrees of freedom (n units, k slopes)." |
| RE, model-based | "Model-based standard errors from the GLS-transformed regression: they assume the random-effects model holds. z tests and normal-based confidence intervals." |
| Between | "Model-based standard errors from the regression on the unit means. t tests with n − K degrees of freedom." |

**Syntax mode:** for example

```r
raidermetrics::panelreg(
    data = data,
    dep = savings_pct,
    unit = household,
    time = year,
    covs = vars(income_k, debt_ratio, educ_yrs),
    factors = vars(employment, region),
    estimator = "re",
    mundlak = TRUE,
    hausman = TRUE)
```

The call writes `estimator` always, `timeEffects`, `mundlak` and `hausman` when true, and `seType` and `weights` when they differ from the defaults, as the other analyses write theirs.

### Rejections and Notices

The wording follows CONVENTIONS 5: no other software is named. The estimator returns codes and data; the layer writes the text (hard rule 6). P4 fixes the final wording in the headless tests.

| Code | Kind | Draft message |
|---|---|---|
| `time_not_numeric` | Rejection | "The time variable {t} must hold numbers (for example years). Text values cannot be ordered in time." |
| `time_not_integer` | Rejection | "The time variable {t} must hold whole numbers; {k} values are not whole (the first is {v} in row {r})." |
| `duplicate_unit_time` | Rejection | "{k} units have more than one row for the same time (the first is unit {u} at time {t}). Each unit can have one row per time." |
| `weights_vary_within_unit` | Rejection (PD12) | "The probability weights must be the same in every row of a unit. They vary within {k} units (the first is unit {u})." |
| `too_few_units` | Rejection | "A panel needs at least two units; the data hold {n}." |
| `dep_constant` | Rejection, every estimator (R3, F4) | "The dependent variable '{dep}' takes only one value in the rows used, so the model cannot be estimated." Added at R3 of 1.0.0: without it, a constant outcome crashed FE and FD, leaked `cor()`'s warning, and gave pooled, RE and BE slopes of about $10^{-13}$ with $t$ near 10 |
| `exact_fit` | WARNING, every estimator (R3, N1) | "The outcome is an exact linear function of the predictors: the residuals are zero up to rounding, so standard errors and tests are not defined." The residual sum of squares at most $10^{-24}$ of the total, on the estimator's own transformed outcome; the estimates are kept, the SEs, the model test and the specification tests blank. Added at R3 of 1.0.0: FE had given levels whose true coefficient is 0 a $t$ of $-4.45$ |
| `wald_rank` | Footnote (R3, N2) | "{The model test / The Mundlak test / The robust Hausman test} is not available: with {G} clusters the cluster-robust variance matrix of the tested coefficients has rank {r}, less than the {q} coefficients tested." The other analyses' rank rule, in `panelreg_wald()`. Added at R3 of 1.0.0: with three units the F test had stopped ("system is computationally singular") |
| Hausman `re_failed` | Footnote (R3, N3) | "The Hausman test is not available: random effects cannot be estimated on these data. {the reason}" The Hausman test's fits are auxiliary: when random effects cannot be fitted, the row is blank and the analysis is not rejected. Added at R3 of 1.0.0: FE with three units had been rejected with random effects' message |
| `dep_no_within` | Rejection, FE, FD and RE (R3, F5) | "The dependent variable '{dep}' does not vary within any unit, so {Fixed effects / First differences / Random effects} cannot estimate the model. Pooled OLS and Between estimation use the differences between units." Added at R3 of 1.0.0, for the same reason |
| `fe_no_df` | Rejection | "Fixed effects leaves no residual degrees of freedom: {N} observations, {n} units and {k} slopes." |
| `fd_no_pairs` | Rejection | "No unit has observations at two consecutive times (time step {s}), so first differences cannot be formed." |
| `be_too_few_units` / `re_too_few_units` | Rejection | "{Between estimation | Random effects} needs more units ({n}) than terms in the regression on the unit means ({K})." |
| `re_no_within_df` | Rejection (P2-D2) | "Random effects needs variation within units to estimate σe: {N} observations, {n} units and {k} time-varying slopes leave no degrees of freedom." |
| `weights_estimator_not_allowed` | Rejection (P1-D3 as settled) | "{Random effects | Between estimation} has no weighted form here. Probability weights are accepted by Pooled OLS, Fixed effects and First differences." (Random effects with the Mundlak correction is Random effects) |
| `weights_hausman_not_available` | INFO (P1-D3) | "The Hausman test needs random effects, which has no weighted form here, so it is not shown with probability weights." |
| `weights_se_not_allowed` | Rejection (P1-D2 as settled) | "Probability weights require cluster-robust standard errors." (the module's message, Panel Regression having no Robust type) |
| `be_model_based` | INFO | "Between estimation has model-based standard errors only, so they are used." |
| `time_invariant_omitted` | WARNING (PD11) | "{terms} do not vary within any unit, so {fixed effects | first differences} cannot estimate {its | their} coefficient{s}. Omitted." |
| `no_time_varying` | INFO | "No covariate varies within units, so {fixed effects | first differences} estimates no slopes{; only the intercept is shown}." (the model test blank, CONVENTIONS 3) |
| `singleton_units` | INFO (P1-D11) | "{k} units have a single observation. They count among the units but do not contribute to the fixed-effects estimates." |
| `fd_rows_without_previous` | INFO (PD11) | "{k} observations follow a gap in their unit's times{, and {s} units have a single observation}, so they have no previous observation and give no first difference." |
| `sigma_u_zero` | INFO (PD3) | "The estimated variance of the unit effects is negative ({v}), so it is set to 0: θ is 0 and random effects equals pooled OLS here." |
| `mundlak_none` | INFO | "No covariate varies within units, so the Mundlak correction adds no means and its test is not computed." |
| `hausman_none` | INFO | "Fixed and random effects share no time-varying coefficient, so the Hausman test cannot be computed." |
| `few_clusters` | WARNING | the shared wording, the clusters being units (CONVENTIONS 4) |
| Shared (`R/layer_common.R`) | | `rows_dropped`, `negative_weights_dropped`, `zero_weights_dropped`, `collinear_omitted`, `levels_absent`, `factor_single_level`, the data-level-weights pointer; `cov_not_numeric`, `non_finite`, `no_rows`, `weights_not_numeric`, `too_few_observations`, `variable_not_found`, `variable_repeated` (the unit and time the same variable among them) |

**The order of the checks** (P3 fixes it in code):
1. **The options:**
   - any of `dep`, `unit` or `time` unassigned: return quietly (CLAUDE.md);
   - `variable_repeated`;
   - with weights: `weights_estimator_not_allowed` (RE, Between), then `weights_se_not_allowed`, both rejections; `weights_hausman_not_available` (INFO);
   - `be_model_based`.
2. **The sample:**
   - `time_not_numeric` (after `toNumeric()`);
   - listwise deletion over `dep`, `covs`, `factors`, `unit`, `time` and `weights` (`rows_dropped`);
   - `non_finite`, then the weights' signs;
   - `time_not_integer`, `no_rows`, `too_few_observations`.
3. **The panel:** `duplicate_unit_time`; `weights_vary_within_unit`; `too_few_units`; the period (P1-D10).
4. **The design:**
   - factors (`levels_absent`, `factor_single_level`) and `collinear_omitted` on the pooled design;
   - then by estimator:
     - **FE:** `time_invariant_omitted`, `no_time_varying`, `singleton_units`, `fe_no_df`;
     - **FD:** the differences, `fd_rows_without_previous`, `fd_no_pairs`, `time_invariant_omitted`, `no_time_varying`;
     - **RE (with or without Mundlak):** `re_no_within_df`, then `re_too_few_units`; **Between:** `be_too_few_units`.
5. **The fit:** RE's `sigma_u_zero`.
6. **The tests:** `mundlak_none`, `hausman_none`; a negative classic Hausman statistic (the footnote).
7. **The clusters:** `few_clusters`.

### R equivalent (CONVENTIONS 6.4; the owner's P0 additions)

In the README, between `r-equivalent-panelreg` markers, one block per estimator, each reproducing the tables:
- **Pooled:**
  ```r
  fit <- lm(savings_pct ~ income_k + debt_ratio + educ_yrs + employment + region, d, weights = w)
  sandwich::vcovCL(fit, cluster = ~household, type = "HC1")
  ```
  Without weights, `weights = NULL`.
- **FE:**
  - **unweighted:** `plm(…, model = "within")`, then `plm::vcovHC(fit, method = "arellano", type = "sss", cluster = "group") * (N - k) / (N - k - 1)`, and `plm::within_intercept(fit)` for the intercept;
  - **weighted:** `lm(… + factor(household), weights = w)`, with `sandwich::vcovCL(…, type = "HC0", cadjust = FALSE) * G / (G - 1) * (N - 1) / (N - k - 1)` on the slopes. The intercept from the weighted grand means, in two lines.
- **RE:** `plm(…, model = "random", random.models = c("within", "between"))`; `plm::ercomp()` for σu, σe and θ; the clustered variance by `vcovHC(type = "sss")`.
- **Between:** `plm(…, model = "between")`.
- **FD:** the differences built in base R with the period rule (the previous row exists, in the same unit, one time step earlier); then `lm()` and `vcovCL(type = "HC1")`, with or without weights.
- **CRE:**
  - the means, `ave(x, household)` for each time-varying column, factor dummies included;
  - then the RE call on the augmented formula;
  - the Mundlak test, $b_m'\hat V_m^{-1}b_m$, in base R.
- **Hausman:** the classic `sigmamore` statistic with the generalized inverse by `svd()`, in base R; the robust form by its auxiliary regression (`lm()` on the quasi-demeaned data with the within columns, `sandwich::vcovCL(type = "HC1")`, a Wald test), in base R.
- **LM test:** from the pooled OLS residuals, base R.
- **$R^2$ and the variance components:** Stata's definitions, base R.
- **Two-way:** `factor(year)` added to each formula; for FD in levels on the differences.
- **The test** (Section 5, P-9) runs every block for the grid's cases and checks every table. It takes plm from the validation library (P1-D14). sandwich is in R's main library, MASS is not needed, and none goes into `DESCRIPTION`.

### README notes (written in release step 1)

The known behaviors (CONVENTIONS 2.3) and the bridges (CONVENTIONS 6):
- **The Stata equivalents:**
  - `xtreg, fe`, `xtreg, re sa`, `xtreg, be` and `xtreg, cre sa`;
  - `regress` and `regress D.y D.x`, the time dummies with `i.year`;
  - `vce(cluster id)`, `[pw = w]`;
  - `hausman fe re, sigmamore`, `estat mundlak`, `xttest0`.
- **PD3:** `xtreg, re` without `sa` differs on unbalanced panels, and the two agree on balanced ones. plm's default `swar` matches neither on unbalanced panels; `random.models = c("within", "between")` matches `sa`.
- **The robust Hausman test and the Mundlak test** (P2-D1): the same statistic under Stata's construction (`estat mundlak` after a clustered fit), so one row. P0 saw them differ on an unbalanced panel only because plm's `phtest(method = "aux")` builds the auxiliary regression with an intercept of 1 and its own `swar` θ.
- **The Hausman test:**
  - why `sigmamore` (P0's Monte Carlo);
  - Stata's refusal after clustered fits;
  - the robust form.
- **plm's `phtest()`:** it reports the absolute value and inverts with `solve()`; its `method = "aux"` tests the wrong coefficients when a covariate is time-invariant (Section 10).
- **plm's `fd`:** it differences across gaps; Stata's `D.` does not.
- **Stata's `D.`** with a time variable in steps of 2 needs `xtset …, delta(2)`; the module infers the step.
- **Duplicates:** Stata rejects them at `xtset id year`, and plm only warns.
- **Under weights:** what Stata prints that the module omits (P1-D8 as settled): `xtreg, fe [pw]` still reports between and overall R², σu and ρ, computed without weights from the weighted coefficients, beside a weighted within R² and σe (P1 findings); plm's `vcovHC()` refusing weighted fits.
- **Why cluster-robust SEs are the default:** P3's Monte Carlo design E (AR(1) errors) gives the coverage of model-based and cluster-robust SEs.
- **The teaching notes** of Section 9, in short.

## 4. Validation pipeline (`validation/`)

New scripts, numbered from 68, one for each role the other pipelines have. CONVENTIONS 7 applies throughout.

| Script | Purpose |
|---|---|
| `68_simulate_panel.R` | The validation data (P1-D12):<br>- `validation/data/sim_panel.{csv,dta}` and `sim_panel_unbal.{csv,dta}`;<br>- the edge cases `sim_panel_edge.{csv,dta}`;<br>- the bundled `data/sim_panel.omv` and `data/sim_panel_unbal.omv`, recorded in `validation/bundled_data_SHA256SUMS` (hard rule 7) |
| `69_stata_panel_edge.do` | The edge cases in Stata: return codes, messages and fits, recorded as behavior; judged where a fit exists |
| `69b_r_panel_edge.R` | The R references for the edge cases, and the codes the module must give, by the rule of Section 3 ("Rejections and Notices"), from the R reference library |
| `70_stata_panel_reference.do` | The Stata references for the grid (below) |
| `71_r_panel_reference.R` | The R references for the grid, from `validation/panel_r_lib.R` and plm where it reproduces Stata |
| `72_compare_panel_references.R` | Stata against R under the decision rule (CONVENTIONS 7, the covariance rule included); the tools' behavior table |
| `73_coverage_mc_panel.R` | The Monte Carlo, on `mc_parallel.R`. **Written in P3,** with the estimator, since it compares the package with the R reference (as I2 moved script 67) |
| `validation/panel_r_lib.R` | **The R reference library,** not a pipeline step (CLAUDE.md, "Conventions"): P0's `p0_panel_lib.R` grown into the references' code, still sharing no code with the package. It adds the Swamy-Arora components in Baltagi and Chang's form, the period rule and the Panel Summary |

**Where the outputs go:** as for the other pipelines. With `RAIDERMETRICS_REF_DIR` set, every output of 68 to 73 goes to that folder, and the do-files, 69b and 71 stop while their reference outputs exist there. **The run order:** 68, 69, 69b, 70, 71, 72, then 73 (from P3).

**The do-files use no user-written command.** RE is always fitted with `sa`; the CRE references with `xtreg, cre sa`; the classic Hausman test with `hausman fe re, sigmamore`. Plain `hausman` and RE without `sa` are recorded as behavior, never judged.

#### The validation data (`68_simulate_panel.R`; P1-D12)

**The design:**
- `household` (an integer id) and `year` (2019 to 2024). The household effect $a_i \sim N(0, 3^2)$.
- **Covariates:**
  - `income_k` $= 50 + 2a_i + 12\,v_{it}$: time-varying, correlated with $a_i$;
  - `debt_ratio` $= 0.3 + 0.1\,u_{it}$, truncated to [0, 1]: time-varying, uncorrelated;
  - `educ_yrs` $= 14 + \text{round}(0.3a_i + 2\,N(0,1))$: time-invariant, weakly correlated;
  - `region`: four time-invariant levels, Northeast, Midwest, South and West;
  - `employment`: Unemployed, Part-time, Full-time, drawn each year from probabilities shifted by $a_i$, so it changes within households.
- **The errors:** AR(1) within households, $\rho = 0.5$, standard deviation 4.
- **The outcome:** `savings_pct` $= 6 + 0.08\,$`income_k` $- 5\,$`debt_ratio` $+ 0.3\,$`educ_yrs` $+ 1.5[\text{Part-time}] + 3[\text{Full-time}] + $ the region effects $(0, 0.5, -0.5, 1) + 0.3(\text{year} - 2019) + a_i + \varepsilon_{it}$.
- **The weights:** `hh_weight` $\sim U(0.5, 3)$, constant within households, independent of the outcome.

**The panels:**
- **`sim_panel`:** 150 households × 6 years = 900 rows, balanced.
- **`sim_panel_unbal`:** 200 households, each row kept with probability 0.7. It must contain at least 2 singleton households and at least 20% of households with a gap; the seed rule enforces it.

**`sim_panel_edge`,** one stream, a `case` column:
- `dup` (a repeated household-year);
- `noninteger` (a year 2020.5);
- `step2` (years 2019, 2021, …, 2029: the period 2);
- `nopairs` (every household seen in two non-consecutive years: `fd_no_pairs`);
- `singletons` (every household once: `fe_no_df`);
- `oneunit`;
- `negsu` (P0's `pneg` construction: `sigma_u_zero`);
- `hneg` (the first small panel with a negative plain Hausman statistic, as P0's search: the classic test with `sigmamore` positive);
- `tinv` (only time-invariant covariates: `no_time_varying`, `mundlak_none`, `hausman_none`);
- `wvary` (weights varying within 3 households: `weights_vary_within_unit`);
- `wzero`, `wneg` (zero and negative weights);
- `constunit` (one household's covariates constant);
- `textunit` (a text household id);
- `fewunits` (12 households: `few_clusters`);
- `missing` (missing values in each variable, unit and time included);
- `collinear`, `constcov`;
- a factor with a level absent from the sample;
- names with spaces and accents: **a test-only case** (Section 5, P-4). Stata's variable names cannot hold them, so they are not in `sim_panel_edge`.

**The seed rule** (as script 56's):
- **the seed:** the first from 53261027 upward (at most 53261100) at which every coefficient of the FE and RE (`sa`) fits on both panels lies within 2 SD of its design mean (the SDs from 300 redraws, 53361027 + r), and the unbalanced panel meets its two counts;
- **the edge cases:** from R seed 53461027, one stream, in the order above.

**Written with read-back checks.** The bundled `.omv` files are recorded in `bundled_data_SHA256SUMS`.

#### The edge cases (`69`, `69b`)

**For each case, script 69 records:**
- Stata's return code and messages;
- where a fit exists: `xtreg` or `regress`'s $b$ and $\hat V$, the $R^2$s, the $\sigma$s and the tests.

**Script 69b** gives the R reference where a fit exists, and the code the module must give. **The judged cases:**
- `step2` (`xtset …, delta(2)` against the inferred period);
- `negsu`;
- `hneg` (plain, `sigmamore` and `sigmaless`);
- `constunit`, `textunit`, `fewunits`, `missing`, `collinear`, `constcov`.

**The rest is behavior:** `dup`'s r(451), `noninteger`, and the weights cases' r(199).

#### The reference grid (`70`, `71`; P1-D16)

**On each of `sim_panel` and `sim_panel_unbal`:**
- **The specification:** `savings_pct` on `income_k`, `debt_ratio`, `educ_yrs`, `i.employment` and `i.region`. FE and FD omit the time-invariant terms, as the module does.
- **"pw" means** `[pw = hh_weight]` with clustered SEs.

**The cases, 25 per panel:**

| Estimator | One-way | Two-way (`i.year`) |
|---|---|---|
| Pooled (`regress`) | model-based, clustered, pw | clustered, pw |
| FE (`xtreg, fe`) | model-based, clustered, pw | model-based, clustered, pw |
| RE (`xtreg, re sa`) | model-based, clustered | model-based, clustered |
| CRE (`xtreg, cre sa`) | model-based, clustered | model-based, clustered |
| Between (`xtreg, be`) | model-based | — |
| FD (`regress D.y D.x`) | model-based, clustered, pw | clustered, pw (`i.year` in levels) |

**The tests:**
- $F_f$ (FE model-based, one-way and two-way);
- `xttest0` after RE;
- `hausman fe re, sigmamore` (one-way, two-way);
- `estat mundlak` after the CRE fits, model-based and clustered;
- **the robust Hausman test** by its auxiliary regression, built in the do-file (Section 1, "The tests"), one-way and two-way, **beside the clustered Mundlak test on both panels** (P2-D1): equal on both, `sim_panel_unbal` the unbalanced case showing the equality.

**The quantities:**
- $b$ and $\hat V$;
- $N$, the units, $T_i$ minimum, mean and maximum;
- the $R^2$s, the model test and its df;
- $\hat\sigma_u$, $\hat\sigma_e$, $\hat\rho$, and $\theta$ (its minimum, 50th percentile and maximum over units);
- for FD, the number of differences.

**The files:** `validation/reference/stata_panel.dta`, and `validation/reference/r_panel_<data>_<case>.rds`, each recorded in `SHA256SUMS` in the commit that adds it (hard rule 1).

**What 72 judges:**
- every quantity, Stata against the R reference, under the decision rule;
- plm, where Section 2 says it reproduces Stata, as a third check, never as the reference;
- the weighted cases, against both Stata and `lm` with sandwich (P1 findings).

#### The Monte Carlo (`73_coverage_mc_panel.R`)

500 replications per design, on `mc_run()`, pinned. The indicator files are byte-identical whatever the number of workers.

**The pass condition:** the package and the R reference agree on every interval indicator and every test statistic (CONVENTIONS 7). Nominal coverage is reported.

**The designs:** P0's generator, with the household names, $n = 100$, $T = 5$, $a_i$ correlated with `income_k`.
- **A, balanced:** every estimator (CRE included), both SE types; every coefficient's interval; $F_f$, the LM, Mundlak and Hausman statistics.
- **B, unbalanced with gaps:** the same.
- **C, weighted** (`hh_weight` constant within units), balanced and unbalanced: Pooled, FE and FD, clustered.
- **D, two-way, unbalanced:** Pooled, FE, RE, CRE and FD, both SE types.
- **E, AR(1) errors** (the owner, P1 approval; **E' since P3-D1**): $\varepsilon_{it} = 0.5\,\varepsilon_{i,t-1} + \sqrt{0.75}\,u_{it}$ within units (SD 4), plus the unit effect, balanced. **The unit effect is independent of the covariates,** and the covariates' within-unit parts are AR(1) with ρ 0.5 (`income_k` = 50 + 12 v*, `debt_ratio` from u*, the employment latent h*, each z*ₜ = 0.5 z*ₜ₋₁ + √0.75 zₜ; `educ_yrs` = 14 + round(2g)). Pooled OLS, FE and RE, model-based and cluster-robust. The coverage of each SE type is reported for the README (why cluster-robust is the default); the pass condition is as above. **E as first specified** (P0's generator with AR(1) errors) measured the bias of pooled OLS and RE rather than the SEs ("P3 result").

### Rerunning the pipeline before the 0.11.0 gate (release step 1, 2026-11-10)

The 0.11.0 gate reruns scripts 68 to 73, and also scripts 61 and 67 (TOBIT_SPEC Section 4), which load the package, which gained `panelreg`. Before it, release step 1 reran all nine from the main clone, one at a time, into an empty scratch folder named by `RAIDERMETRICS_REF_DIR`, with the main validation library:

- **The run order:** 68, 69, 69b, 70, 71, 72, 73, then 61 and 67. 73, 61 and 67 run pinned (CLAUDE.md's Rterm command, 8 workers by default); the do-files in Stata batch mode; the rest with `Rscript.exe`. The exploration scripts (`validation/exploration/p0_*`, `p1_r_weights.R`) are not pipeline steps.
- **What each reads:**
  - **68** reads `data/sim_ols.omv` (only to confirm it is unchanged) and writes everything to the scratch folder;
  - **69 and 69b** read 68's `sim_panel_edge.dta` from the scratch folder; **70 and 71** read its `sim_panel.dta` and `sim_panel_unbal.dta` from there;
  - **72** reads the reference files of 69, 69b, 70 and 71 from the scratch folder;
  - **73, 61 and 67** load the package from the clone; 61 and 67 also read `validation/data/sim_ols_pw.csv`, always the committed copy, and 73 draws its own panels;
  - the do-files, 69b and 71 stop while their reference outputs exist in the scratch folder, so it starts empty. The do-files use no user-written command.
- **The pass counts,** every one as at P2 and P3:
  - 68: the seed 53261041 (14 rejected before it), read-back 73 of 73;
  - 71: the cross-checks, 252 values (largest relative difference $5.0 \times 10^{-12}$);
  - 72: the grid 10,236 of 10,236 ($5.0 \times 10^{-11}$), the edge cases 907 of 907 ($5.3 \times 10^{-12}$);
  - 73: 120,000 indicators (0 disagree), 51,000 statistics (0 outside the rule; $5.3 \times 10^{-9}$), 0 failed fits;
  - 61: 103,000 indicators (0 disagree), 7,500 statistics (0 outside the rule), 0 failed fits;
  - 67: 84,000 indicators (0 disagree), 3,000 statistics (0 outside the rule), 500 design D codes (0 disagree), 0 failed fits.

  Every R script's namespace check passed and its stderr was empty; neither do-file's log has an `r(###);` line; no tracked file was written.
- **Byte-identical: 72 files.**
  - 68's `sim_panel.csv`, `sim_panel_unbal.csv` and `sim_panel_edge.csv` (against `validation/data/`);
  - 69b's `r_panel_edge.rds` (matching `SHA256SUMS`) and `69b_r_panel_edge.csv`;
  - 71's 50 `r_panel_<data>_<case>.rds` (each matching `SHA256SUMS`) and `71_r_panel_crosscheck.csv`;
  - 72's `72_compare_panel_grid.csv`, `72_compare_panel_edge.csv` and `72_panel_behavior.csv`;
  - 73's four CSVs (`73_coverage_mc_panel_{indicators,stats,summary,failures}.csv`);
  - 61's four CSVs and 67's five, against `validation/output/`: the panel code changed nothing in the Tobit and interval Monte Carlo.
- **Equal in value, not in bytes: 9 files.**
  - **68's `sim_panel.dta`, `sim_panel_unbal.dta` and `sim_panel_edge.dta`** (haven; 900, 829 and 1,909 rows): every value and attribute identical; the bytes that differ are the digits of the header timestamp's time that differ (offsets 132, 133, 135 and 136 hold `hh:mm`'s four digits: 4 bytes here, 3 in the P6 gate, whose rerun was written at 16:30 against the committed 09:00). The committed files were written the same day; a rerun on another day differs in the day too (offsets 120 to 136; TOBIT_SPEC Section 4).
  - **68's `sim_panel.omv` and `sim_panel_unbal.omv`,** against `data/`: 5 members each, every member identical; 20 bytes differ, the 10 DOS time fields (on a later day the date fields' day bits too).
  - **The `.dta` files written by Stata:** 70's `stata_panel.dta` (17,212 rows) and 69's `stata_panel_edge_behavior.dta` (1,635 rows): every value, string and label identical, and 0 differing bytes from the `<data>` tag on; 1,698 and 421 bytes differ before it, the header's timestamp and the padding Stata does not initialize. That count varies from run to run (1,694 and 302 between P2's Stage A and Stage B), so it is reported, not judged.
  - **The `log using` logs of 69 and 70** (1,219 and 2,585 lines): 7 lines differ in each: the log's path (twice), the opening and closing times, the run's date line, the saved reference file's path, and the data and reference folders (70) or a temporary file's name (69); no `r(###);` line.
- **The Stata batch logs** (two, in the repository root) held the serial number and the licensee line once each; nothing else did (the scratch folders, the working tree, every revision, commit message and identity: 0). They were deleted.
- **Run times on this machine** (main clone, one at a time): 68 29.6 s, 69 9.3 s, 69b 0.8 s, 70 38.3 s, 71 4.5 s, 72 5.6 s, 73 pinned 116.7 s, 61 pinned 144.6 s, 67 pinned 72.7 s; in all about 7 minutes.

### Seed blocks

| Block | Use |
|---|---|
| R 53061027 | `p0_r_data.R`'s exploration panels (one stream; used) |
| R 53161027 + 1000(k − 1) + r, k ≤ 5, r ≤ 500 | `p0_r_mc.R`'s designs (53161028 to 53165527; used) |
| Stata 53061027 to 53061099 | Stata draws of this analysis, if any (none planned) |
| R 53261027 to 53261100 | script 68's seed search |
| R 53361027 + r, r ≤ 300 | its redraws |
| R 53461027 | script 68's edge cases (one stream) |
| R 53561027 + 1000(k − 1) + r, k ≤ 10, r ≤ 500 | script 73's designs (A to D; k counts design × panel) |
| R 53761027 to 53761030 | click-through items' generated data (Section 7) and the headless tests' constructed samples |
| R 53762028 to 53762527 | P3's exploration of design E' (`jamovi_dev\p3_work\e_alt.R`, outside the repository; used) |
| from R 53861027 | later panel draws |

**No overlap:** a search on 2026-11-10 of `validation/`, `tests/`, `uitest/` and `R/` for 8-digit numbers from 52000000 up found only TOBIT_SPEC's blocks, the largest used being R 52661029. TOBIT_SPEC reserves "from 52761027" for later interval-regression draws, open-ended. **This specification takes 52761027 to 53061026 as the interval block's extent;** the owner may record that in TOBIT_SPEC.

## 5. Tests (`tests/testthat/`)

- **P-1. Parity with the Stata references,** every grid case of scripts 70 and 71 on both panels:
  - coefficients, SEs, t or z, p, CIs;
  - $N$, the units, the $T_i$ summaries, the $R^2$s, the model test;
  - $\hat\sigma_u$, $\hat\sigma_e$, $\hat\rho$, $\theta$;
  - $F_f$, LM, Mundlak and Hausman (`sigmamore`) with their df and p;
  - the time effects and the unit means.
- **P-2. Parity with the R references,** the same quantities.
- **P-3. Headless `panelreg()` calls:**
  - every table, its visibility and its footnotes word for word, for each estimator;
  - the defaults: FE, cluster-robust SEs, the three display checkboxes on;
  - the time-step note on every run, and its "not defined" form;
  - the columns of Model Fit by estimator, F or Wald χ²;
  - the Variance Components' θ columns, balanced and unbalanced;
  - Time Effects with time effects on;
  - Unit Means and the Mundlak row, with the owner's footnote;
  - the Hausman and Mundlak rows under model-based SEs, and the single "Mundlak test (robust Hausman)" row under cluster-robust SEs, with the Hausman checkbox, the correction, or both (P2-D1); its value against the references' robust Hausman and clustered Mundlak statistics on both panels;
  - $F_f$ hidden under clustered SEs and under weights;
  - **under weights:**
    - P1-D2 (`weights_se_not_allowed`, a rejection);
    - P1-D3 (RE, RE with Mundlak and Between: `weights_estimator_not_allowed`, a rejection; the Hausman rows hidden with `weights_hausman_not_available`);
    - P1-D8: R² between and overall, σu and ρ blank, with their footnotes;
    - the SE footnote's "clustered by unit ({unit}, G = {G} units)" on every cluster-robust table;
    - P2-D1's footnote;
    - the SE footnote's weighted sentence;
  - stale disabled checkboxes ignored (Mundlak ticked under FE: no means);
  - `be_model_based`;
  - the syntax-mode call reproducing every table.
- **P-4. Edge cases** (script 69's file), each with its code against 69b's, and against its reference where a fit exists (`singletons` under RE: `re_no_within_df`, P2-D2):
  - every case of Section 4, "The validation data";
  - each rejection's message with its counts and first unit or row;
  - each Notice's counts.
- **P-5. The pieces:**
  - the within and between transforms, the period rule (the GCD; gaps; steps of 2; the "not defined" case), the FD pairs;
  - Swamy and Arora's components in Baltagi and Chang's form against a direct base-R computation written in the test, balanced (where it equals Stata's default) and unbalanced;
  - $\theta_i$ per unit;
  - the SVD generalized inverse and its rank on a singular difference.
- **P-6. `.init()` on a zero-row data frame,** for each estimator, with and without time effects and weights.
- **P-7. The weights:**
  - the weighted fits equal the reference cases;
  - weights × 10 give the same results (normalization);
  - all weights 1 give the unweighted fit's coefficients, with clustered SEs;
  - zero and negative weights dropped with the shared Notices;
  - `weights_vary_within_unit`'s count and first unit.
- **P-8. The data-level-weights Notice.**
- **P-9. The R equivalent block** (Section 3) reproduces the tables under the decision rule:
  - every estimator, unweighted and weighted where allowed, one-way and two-way;
  - the Hausman and Mundlak tests by hand;
  - plm taken from the validation library (P1-D14).
- **P-10. Every existing test still passes:**
  - the ASCII guard;
  - `test-messages.R`, extended to `panelreg.b.R`;
  - `test-reference-hashes.R` and `test-bundled-data-hashes.R`, the two `.omv` files in `bundled_data_SHA256SUMS`;
  - `prep_sample()`'s callers unchanged by its new argument.

All tests run against jmvcore 2.7.35.

## 6. Phases

The phases follow CLAUDE.md's "Phase template". Phase 6 is the fresh clone of the pushed release commit, combined with the release gate.

| Phase | Work | Done when |
|---|---|---|
| P0 | Feasibility and exploration (Section 0's decisions) | The owner settles PD1 to PD16. **Done 2026-11-10** ("P0 result"); **approved 2026-11-10,** PD3 and PD12 changed, PD11 added to, three additions |
| P1 | This specification: options, panel, results, footnotes, Notices and rejections, the R equivalent; Section 4's scripts; Section 5's tests; Section 7's click-through items | The owner approves it. **Written 2026-11-10** ("P1 result"); **approved 2026-11-10,** P1-D2, P1-D3, P1-D7 and P1-D8 changed, design E added |
| P2 | References (scripts 68 to 72, `panel_r_lib.R`): Stage A in scratch, Stage B for real; script 73 in P3 | Stata and R agree under the decision rule on every grid and edge case. **Stage A done 2026-11-10** ("P2 Stage A result"): every value agrees; P2-D1 and P2-D2 settled by the owner. **Stage B done 2026-11-10** ("P2 Stage B result"): the references written and recorded, every value agrees |
| P3 | `panelreg_fit()`, its tests, the Monte Carlo | The tests pass; every Monte Carlo indicator and statistic agrees. **Done 2026-11-10** ("P3 result"): every grid and edge case within the rule; 120,000 indicators and 51,000 statistics agreeing; **approved 2026-11-10,** with E' replacing design E (P3-D1) |
| P4 | The jamovi layer | The tests pass; builds and installs into 2.7.41. **Done 2026-11-10** ("P4 result"): every test passing; built and installed in 2.7.41 and 28.14; P1-D4's rules verified in both series |
| P5 | The click-through items | The new item file passes in both series. **Done 2026-11-10** ("P5 result"): 24 items and 400 checks passing in 2.7.41 and in 28.14 |
| P6 | The fresh-clone gate | Agrees. **The gate from `37ca346` did not pass (2026-11-10;** "P6 result"): one 2.7.41 run stopped for helper silence, and its repeat failed 3 checks, an option change lost by jamovi. **Ended by the owner 2026-11-11 (option A);** the runner fixed ("The fix") and release step 1 repeated for a new gate. **The gate from `25642d9` passed 2026-11-11** ("P6b result"): every rerun output reproduced; 1,178 tests, 0 failed; 4,033 of 4,033 checks in each series; 7 documentation findings, all fixed in P7 |
| P7 | Release | The owner approves. **Gate approved by the owner 2026-11-12;** the 7 findings fixed, `main` fast-forwarded and tagged `release-0.11.0` |

At every phase, Claude Code commits only when the owner asks, and pushes only when the owner explicitly says to push.

### P0 result (2026-11-10)

**Status: done; approved by the owner 2026-11-10** (Section 0, "Settled at the P0 approval").
- **Stata:** `p0_stata_panel.do` ran in batch mode in 44.5 s, every case recorded: 24,217 result rows. A first run stopped at once because the panels were written in Stata/MP's format 119 (haven's `version = 15`); writing them in haven's default format fixed it. No result came from that run.
- **R against Stata:** `p0_r_panel.R` made 4,963 comparisons.
  - **The hand computations against Stata: 3,491 values, 0 outside the decision rule,** the largest difference $2.4 \times 10^{-12}$ (two-way FE). They cover every estimator, variance type, $R^2$, $\sigma$, $\theta$, F and $\chi^2$ test, the Hausman variants, `estat mundlak`, `xttest0`, the weighted fits and the edge cases.
  - **The hand computations against plm's own numbers: 36 of 36 within $3.2 \times 10^{-14}$:**
    - plm's unbalanced `swar`;
    - plm's `phtest(method = "aux")`, including the coefficients it picks by mistake.
  - **plm, lm and nlme against Stata: 1,372 values.** The 656 outside the rule are all explained in Sections 0 and 2:
    - plm's `random.method` other than Stata's;
    - its unbalanced `swar`;
    - the FE `sss` factor;
    - `fd` across gaps;
    - `phtest`;
    - nlme's ML variances.
  - **The auxiliary-regression Hausman against the Mundlak test:** equal on `pb`; on `pu` the two differ by 10.6% and 6.0%, because $\theta_i$ varies.
  - **Namespace check:** passed, 29 packages from the validation library and 14 base or recommended.
- **Monte Carlo:** `p0_r_mc.R`'s 2,500 replications ran in 28.4 s on 8 pinned workers. A first run, before the `sigmamore` columns were added, printed the same summary for every other column (the seeds make each replication reproducible).
- **Names:** `p0_r_names.R` checked 20 names.
- **Mistakes in P0's own scripts,** found and fixed before the results above:
  - a comparison judged a missing value;
  - `pdat()` assumed a factor column;
  - the FD year dummies took a different base year from Stata's;
  - `estat mundlak` after fe was compared with a CRE fit that kept `z`;
  - $\theta$'s percentiles were taken over rows instead of units;
  - the ML coefficient names kept their `y:` prefix.

  Each was caught by a comparison failing; none changed a cited number.
- **Stata's batch log** was scanned as CONVENTIONS 7 describes and deleted:
  - the serial and licensee lines appeared once each in the log;
  - 0 serial or banner hits in the working tree, `p0_work`, 214 revisions, the commit messages and the identities;
  - the licensee and organization appeared only where the owner is named as the author.

### P1 result (2026-11-10)

**Status: written; approved by the owner 2026-11-10** (Section 0, "Settled at the P1 approval").
- **The specification:**
  - Section 3 (the estimator, options, panel, results and footnotes, the Notices and rejections with codes and the order of the checks, syntax mode, the R equivalent, the README notes);
  - Section 4 (scripts 68 to 73, the R reference library, the validation data, the edge cases, the reference grid with the weighted cases, the Monte Carlo, the seeds);
  - Section 5 (tests P-1 to P-10);
  - Section 7 (24 click-through items, the weights items 8 to 13 among them);
  - Sections 8 to 10.
- **The weighted statistics,** checked by `validation/exploration/p1_r_weights.R` against P0's weighted Stata fits (Section 0, "P1 findings"):
  - every hand value within $1.0 \times 10^{-14}$ of Stata's;
  - plm's coefficients with `weights =` exact;
  - its `vcovHC()` refusing weighted fits, and its `fd` with weights stopping;
  - `lm()` with sandwich and Stata's factor exact.

  Evidence key **[w1: case, quantity]**: the rows of `p1_weights_compare.csv` (in `P1_OUT`, `jamovi_dev\p1_work`).
- **The owner's housekeeping:**
  - TOBIT_SPEC's interval seed block closed at 53061026;
  - CLAUDE.md names PANEL_SPEC.md;
  - `validation/r_validation_lib.R`'s header lists the exploration scripts, and the numbered scripts 56 to 67, also missing (a comment-only change).
- **Tests:** none of the package's code changed. The hash tests were run (Section 5, P-10's two).

### P2 Stage A result (2026-11-10)

**Status: Stage A done, every comparison passing. The two decisions below were settled by the owner on 2026-11-10 (Section 0, "Settled at the P2 Stage A decisions"); Stage B follows ("P2 Stage B result").**

**The scripts:** `validation/panel_r_lib.R`, 68, 69, 69b, 70, 71 and 72, run into an empty scratch folder named by `RAIDERMETRICS_REF_DIR` (`jamovi_dev\p2_stageA\ref`), with the main validation library. Nothing was written to `validation/`, `data/` or the reference files: `git diff` shows scripts 56 to 67 and every output untouched. Script 73 moves to P3 (it compares the package with the R reference).

**Script 68:**
- **the seed:** 53261041, the 15th of its block (the 14 before it each had a coefficient beyond 2 SD, or too few singletons);
- **`sim_panel`:** 150 households × 6 years = 900 rows;
- **`sim_panel_unbal`:** 200 households, 829 rows, $T_i$ from 1 to 6 (mean 4.145), 5 singleton households, 136 with a gap;
- **`sim_panel_edge`:** 19 cases, 1,909 rows (the `hneg` panel the 188th candidate);
- **read-back:** 73 of 73;
- **time:** 20.8 s.

`household` is written to the `.omv` files as a Nominal integer (a factor of the ids with `dataType` Integer). `write_omv()` ignores a `measureType` on an integer column, as the first run found.

**Script 70** (Stata batch, 33.4 s): 17,212 reference rows, no `r(###);`. **Script 69** (8.1 s): 1,635 rows.

**Script 71** (3.3 s): 50 references, and 252 cross-check values against plm and `lm`, the largest difference $5.0 \times 10^{-12}$:
- plm within, between and `random.models = c("within", "between")`;
- plm's `vcovHC(type = "sss")`, with FE's correction;
- `lm` with sandwich for pooled, FD and weighted FE.

**plm's random model on the Mundlak formula stops** ("system is exactly singular"): its between regression keeps the means beside $\bar x_i$, where Stata's `_rmcoll` drops them. Recorded in the cross-check file.

**Script 69b:** 24 judged edge fits, and the codes the module must give (22 rows; `69b_r_panel_edge.csv`).

**Script 72:**
- **the grid:** 10,236 of 10,236 values within the rule, the largest difference $5.0 \times 10^{-11}$;
- **the edge cases:** 907 of 907, the largest $5.3 \times 10^{-12}$.

**Mistakes in P2's own scripts,** found and fixed in Stage A; none changed a value that passed:
- **the `.omv` measure type** (above);
- **script 70:** an `rpost` argument with a space, and `r()` read after `frame post` had cleared it. T0 met the same; the values are now copied to locals first;
- **script 71:** the time dummies indexed past their base;
- **plm's singular CRE fit:** stopped script 71 until it was recorded;
- **the CRE model test:** the reference first tested the means as well. Stata's `xtreg, cre` tests the covariates without the means (`xtreg_cre.ado`'s `test` of its covariates). The reference now does the same, and Section 3's Model Fit footnote says so;
- **script 69's `missing` case:** its first run kept the row whose year is missing, which the module drops. It now leaves the row out.

**Findings beyond the references:**
- **`xtreg, cre sa`'s variance components equal the plain RE fit's** (2.2225288234 on `sim_panel`, 2.5511989162 on `sim_panel_unbal`). So the robust Hausman test equals the Mundlak test on both panels (Section 1, "The tests").
- **On `sim_panel_unbal`, Stata's default RE components differ from `sa`:** $\hat\sigma_u$ 2.4688962447 against 2.5511989162 (the README note of PD3).
- **The plain Hausman statistic** is 175.24 and 121.84, `sigmamore` 90.59 and 97.31, `sigmaless` 100.39 and 109.10 (`72_panel_behavior.csv`).
- **The edge cases' behavior** (`72_panel_behavior.csv`):
  - `xtset` stops on `dup` and `noninteger` (r(451));
  - `D.` finds no observations on `step2` without `delta(2)` and on `nopairs` (r(2000));
  - one unit stops `xtreg` (r(2000));
  - all-singleton data stop `xtreg, re` (r(2001)), while `xtreg, fe` reports a fit;
  - varying and negative weights stop `xtreg, fe` (r(199), r(402));
  - zero weights drop their rows (116 of 120).

**The decisions, as put to the owner** (settled: Section 0):
- **P2-D1: the P1-D7 footnote.** The settled footnote says the robust Hausman statistic and the Mundlak test "coincide on balanced panels and can differ on unbalanced ones". Under this specification's definitions they coincide on unbalanced panels too, exactly (above). The planned grid case "showing both values" shows them equal.

  | Option | What changes |
  |---|---|
  | **Recommendation:** keep both rows, with the footnote "The robust Hausman test and the Mundlak test are the same test: they give the same statistic." | The grid records both values on both panels, equal |
  | Show the Mundlak row only, with a footnote that it is the robust Hausman test | One row fewer |
  | Define the robust Hausman test as plm's construction (an intercept of 1, $\theta_i$ from plm's `swar`), which differs on unbalanced panels | Not recommended: that test has no Stata reference, and its difference reflects arbitrary choices, not a property of the test |
- **P2-D2: a code the specification lacks.** With no within-unit degrees of freedom (every unit a singleton), RE cannot estimate $\sigma_e$: Stata stops with r(2001) (`singletons`). Section 3 has `re_too_few_units` (the between side) but nothing for the within side.

  | Option | Wording |
  |---|---|
  | **Recommendation:** a rejection, `re_no_within_df` | "Random effects needs variation within units to estimate σe: {N} observations, {n} units and {k} time-varying slopes leave no degrees of freedom." |
  | Fold it into `fe_no_df`'s wording | Reuse that rejection's wording for RE |

**After the decisions, Stage B:**
- the scripts rerun for real, into `validation/data/`, `data/`, `validation/reference/` and `validation/output/`;
- the 53 reference files (the 50 grid `.rds`, `r_panel_edge.rds`, `stata_panel.dta` and `stata_panel_edge_behavior.dta`) recorded in `SHA256SUMS`, and the two `.omv` files in `bundled_data_SHA256SUMS`;
- the comparisons run again;
- the batch logs scanned and deleted.

### P2 Stage B result (2026-11-10)

**Status: done.** After the owner settled P2-D1 and P2-D2 (Section 0), 69b's code table gained `re_no_within_df`, and 69b and 72 were rerun in Stage A's folder. Then the six scripts ran for real, one at a time, from the repository root with `RAIDERMETRICS_REF_DIR` unset.

**Run times** (Stata in batch mode):

| Script | Time |
|---|---|
| 68 | 20.1 s |
| 69 | 8.1 s |
| 69b | 0.8 s |
| 70 | 33.3 s |
| 71 | 2.7 s |
| 72 | 5.0 s |

Every R script's stderr was empty and its namespace check passed. Both Stata logs end "Done" with no `r(###);` line.

**The files:**
- **`validation/reference/`:** 53 files, each recorded in `SHA256SUMS` in this commit (hard rule 1): `stata_panel.dta`, `stata_panel_edge_behavior.dta`, `r_panel_edge.rds` and the 50 `r_panel_<data>_<case>.rds`. The file grows from 210 to 263 lines.
- **`validation/data/`:** `sim_panel`, `sim_panel_unbal` and `sim_panel_edge`, each `.csv` and `.dta`.
- **`data/`:** `sim_panel.omv` and `sim_panel_unbal.omv`, recorded in `bundled_data_SHA256SUMS` (8 to 10 lines; hard rule 7).
- **`validation/output/`:** `69_stata_panel_edge.log`, `69b_r_panel_edge.csv`, `70_stata_panel_reference.log`, `71_r_panel_crosscheck.csv` and `72_compare_panel_{grid,edge}.csv`, `72_panel_behavior.csv`.

**The comparisons:**
- **the grid:** 10,236 of 10,236 within the rule, the largest difference $5.0 \times 10^{-11}$;
- **the edge cases:** 907 of 907 ($5.3 \times 10^{-12}$);
- **the cross-checks:** 252 values within $5.0 \times 10^{-12}$;
- **script 68:** the seed 53261041 again; read-back 73 of 73.

**Stage A against Stage B:**
- **59 of the 68 files are byte-identical,** the 50 R references and the CSVs among them.
- **The haven `.dta` files** (`sim_panel`, `sim_panel_unbal`, `sim_panel_edge`): 3 bytes differ, offsets 133, 135 and 136, the header timestamp's time.
- **Stata's `.dta` files:** 0 differing bytes from `<data>` on, so every value and label is identical; 1,694 and 302 bytes differ before it (the timestamp and uninitialized padding).
- **The `.omv` files:** 5 members each, every member and CRC identical; 20 bytes differ (the zip time fields).
- **The run logs:** 7 lines each, the times and a temporary file's path.

**The other checks:**
- **untouched:** `git diff` shows no change to scripts 56 to 67, or to any earlier file in `validation/output/`, `validation/data/`, `data/` or `validation/reference/`;
- **the batch logs:** scanned as CONVENTIONS 7 describes (0 serial or banner hits outside them) and deleted.

**Next: P3,** the estimator `panelreg_fit()`, its tests, and script 73 (the Monte Carlo, design E included).

### P3 result (2026-11-10)

**Status: done; approved by the owner 2026-11-10, P3-D1 settled as E' (below, "P3-D1 as settled").**

**The estimator,** in base R and stats only (`DESCRIPTION` unchanged; no plm or other validation-library package in `R/`):
- **`R/panelreg_fit.R`:** the orchestration, the checks in Section 3's order, and the tables;
- **`R/panelreg_panel.R`:**
  - the time variable's conversion, the period and the Panel Summary;
  - the within, between and first-difference transforms by `rowsum()`, so no N-by-N matrix and no unit dummies;
  - OLS and the sandwich;
- **`R/panelreg_estimators.R`:** pooled, within, between, Swamy and Arora's components and RE GLS;
- **`R/panelreg_tests.R`:** the classic Hausman test (`sigmamore`, the SVD generalized inverse) and the LM test.

`panelreg_fit()` is exported (`NAMESPACE`). The shared helpers are reused unchanged:
- **`prep_sample()`:** the time variable joins its listwise deletion as an extra numeric column under a reserved name, the unit as its cluster variable, so the function itself is untouched;
- `prep_design()` and `collinear_columns()`;
- the term keys, `rm_reject()` and `rm_note()`.

**Found while writing it:** the within-transformed unit means of a column constant within units are zero only up to rounding, which LINPACK's QR (its tolerance relative to the column's own norm) keeps as a column. So the within step of the variance components now takes only the columns that vary within units (`panelreg_varies_within()`). Before that fix the unbalanced CRE's statistics differed from Stata by $1.7 \times 10^{-4}$; after it, by $10^{-13}$.

**The tests** (Section 5), all passing:
- **P-1 and P-2,** `test-panelreg-parity.R`: every grid case on both panels against Stata and R, under the rule and the covariance rule. Covered:
  - the coefficients, time effects and means (b, SE, t or z, p, CI, df), and $\hat V$;
  - the fit statistics, the variance components, $F_f$, LM, both Hausman forms and the Mundlak test;
  - the Panel Summary;
  - P2-D1's equality;
  - FE with the time-invariant covariates included.
- **P-4,** `test-panelreg-edge.R`: every case of script 69b's code table with its code and data, and every judged fit against both references.
- **P-5 and P-7, and the option rules,** `test-panelreg-misc.R`:
  - the period rule;
  - Swamy and Arora's components and $\theta_i$ against a direct computation;
  - the generalized inverse's rank;
  - the weights' normalization, weights of 1, and the rejections and note;
  - stale options, between's SEs, the time variable's types, the Notices;
  - a 15,000-row panel fitting in under 30 s.
- **Moved to P4,** as I3 moved the layer's tests: P-3 (the headless `panelreg()` calls), P-6 (`.init()`), P-8 (the data-level-weights Notice) and P-9 (the README's R equivalent).

**The new tests:** 130 tests and 4,896 expectations, 0 failed.

**`test_local()`,** pinned (jmvcore 2.7.35), 21.6 min:
- 1,160 tests (1,030 before), 66,507 expectations;
- 0 failed, 0 errors, 0 warnings;
- the 8 known skips (Stata's weighted AIC and BIC).

No existing file in `R/` or `tests/` changed.

**Script 73** (`73_coverage_mc_panel.R`), pinned, 8 workers: 500 replications of each of designs A, B, C (balanced and unbalanced), D and E, in 83.6 s:
- **120,000 interval indicators, 0 disagreeing** between the package and `panel_r_lib.R`;
- **51,000 statistics, 0 outside the rule** (the largest relative difference $5.3 \times 10^{-9}$);
- **0 failed fits;**
- **rerun with 3 workers** (129.0 s, into a scratch folder): the four output files byte-identical.

**The coverage of `income_k`** (designs A to D, the unit effect correlated with it):
- FE, CRE and FD cover 0.92 to 0.97 under both SE types;
- RE covers 0.14 to 0.26, pooled OLS 0.03 to 0.12, between 0.07 to 0.16 (P0's finding again).

**DECISION NEEDED, P3-D1: design E as specified does not show what the README needs.**
- **What E is:** P0's generator, as Section 4 gives it, with AR(1) errors. The unit effect is correlated with `income_k`, and the time-varying covariates are independent over time.
- **What it shows:**
  - pooled OLS and RE are biased, so their coverage reflects the bias whichever SE type is chosen: `income_k` 0.024 and 0.040 (pooled, model-based and clustered), 0.530 and 0.524 (RE);
  - with covariates independent over time, the serial correlation of the errors barely affects the SEs: FE 0.956 model-based and 0.954 clustered.
- **The recommendation, E':** keep E's errors (AR(1), ρ 0.5, SD 4, plus the unit effect), but draw the unit effect independent of the covariates, and make the covariates' within-unit parts AR(1) (ρ 0.5) as in real panels.

  An exploration outside the repository (`jamovi_dev\p3_work\e_alt.R`, 500 replications, R seeds 53762028 to 53762527, unassigned until now and recorded in Section 4's seed table) gives, for `income_k` model-based against clustered:
  - pooled 0.862 against 0.954;
  - FE 0.898 against 0.930;
  - RE 0.904 against 0.928.

  For `debt_ratio`: 0.866 and 0.944, 0.930 and 0.956, 0.930 and 0.954. That is the README's case.
- **The alternative:** keep E as specified and report its result as it is. The README would then argue for cluster-robust SEs from P0's and design A's numbers instead.

The other outputs of 73 do not depend on the decision, but E's rows would be rerun with E' (about 15 s).

**P3-D1 as settled (the owner, 2026-11-10): E' replaces E** in script 73 and in Section 4.
- **The rerun:** script 73, pinned with 8 workers, 112.7 s.
  - 120,000 indicators and 51,000 statistics, 0 disagreeing (largest relative difference $5.3 \times 10^{-9}$); 0 failed fits.
  - Rerun with 3 workers (167.0 s): the four files byte-identical.
  - The rows of designs A to D are byte-identical to the first run (106,000 indicator rows), since their draws are unchanged.
- **E as first specified** tested the bias of pooled OLS and RE rather than their SEs (above).
- **The coverage of E'** (model-based against cluster-robust; `73_coverage_mc_panel_summary.csv`), the table the README uses for the cluster-robust default:

| Estimator | `income_k` | `debt_ratio` | `educ_yrs` (time-invariant) |
|---|---|---|---|
| Pooled OLS | 0.856 against 0.956 | 0.858 against 0.946 | 0.694 against 0.922 |
| Fixed effects | 0.928 against 0.948 | 0.934 against 0.960 | — |
| Random effects | 0.930 against 0.946 | 0.944 against 0.956 | 0.936 against 0.924 |

### P4 result (2026-11-10)

**Status: done; approved by the owner 2026-11-10,** with Model Fit's Units and Clusters columns removed and the screenshots retaken (below).

- **The jamovi layer:** `jamovi/panelreg.{a,r,u}.yaml` (`compilerMode: tame`, version `0.11.0`, `weightsSupport: none`), `R/panelreg.b.R` (thin) over `R/panelreg_layer.R`, `R/panelreg.h.R` generated, `panelreg` exported, and the two panels declared in `jamovi/0000.yaml` for the Data Library with their descriptions. The options, panel, tables, footnotes and syntax mode are as Section 3 specifies.
- **Two changes to the estimator,** neither touching a reference or a P3 test:
  - `fit$time_base`, the time the time effects are relative to (the first time; for FD the first time with a difference), for the Time Effects footnote;
  - `no_time_varying` under fixed effects now fires when no covariate varies within units even with time dummies in the model, as it already did for first differences and as its message says. Before, it fired only when the time dummies were absent too.
- **The wording, fixed in the headless tests** (Section 3: "P4 fixes the final wording"). Departures from Section 3's drafts:
  - the classic Hausman footnote drops "(Stata's sigmamore)": module messages name no other software (CONVENTIONS 5; `test-messages.R`);
  - singular and plural forms for every count; `fd_rows_without_previous` has a form for gaps alone, for singletons alone and for both; `fd_no_pairs` has a form for an undefined time step ("No unit has observations at two times, so first differences cannot be formed.").
- **Additions that follow the module's existing conventions,** not in Section 3's table:
  - **Specification Tests with no row** is hidden (a table with no rows draws no footnotes, CONVENTIONS 5). Under fixed effects the F test's footnote becomes an INFO Notice, so the default analysis shows it; for pooled OLS, between and first differences with no test the table is hidden without a Notice. With another row (the robust Hausman row under FE) the F test's text stays a footnote.
  - **Unit Means** is hidden under `mundlak_none`, whose Notice explains it.
  - **Time Effects with one time** (one time in the sample, or for FD one time with a difference) is hidden with an INFO Notice.
  - **A dependent variable set to Nominal or Ordinal** is used by its codes with the INFO Notice every other analysis gives.
  - **θ** shows one column from `.init()`; `.run()` shows the minimum, median and maximum instead when the units have different numbers of observations, so a rejected or not yet computed RE shows one θ column.
- **P1-D4 verified: an `enable:` rule can test that the Weights box is filled,** in 2.7.41 and in 28.14. A probe (`jamovi_dev\p4_work\p4_probe.mjs`, outside the repository) read the six controls' states for the five estimators without and with `hh_weight`: 10 of 10 states as Section 3 specifies in each series (Mundlak only for RE without weights; Hausman only for FE or RE without weights; Model-based only without weights; Cluster-robust, Time effects and Variance components by estimator). So the rules keep their weight clause, and the R side carries the rule as well: `weights_se_not_allowed` still rejects when Model-based was selected before the weights were set (Section 7, item 9), `weights_estimator_not_allowed` rejects RE and Between, and `weights_hausman_not_available` covers a Hausman box ticked before the weights.
- **The R equivalent** (the README's "Panel regression in R", between `r-equivalent-panelreg` markers): a setup block with three settings and seven blocks (pooled, FE, RE, the Mundlak correction, between, FD, the classic Hausman test). It departs from Section 3's plan where plm does not match the analysis, each found by running it:
  - **FE in base R,** by Stata's construction (the regression on the demeaned data plus the grand means), weighted and unweighted alike: `plm::within_intercept()` gives the intercept and its model-based SE exactly but its clustered SE off by $6 \times 10^{-4}$ relative.
  - **RE and the Mundlak correction in base R** (Swamy and Arora's components by hand, then the GLS step): plm's random effects stops (`ercomp()` singular) with `factor(year)` on a balanced panel, where its between regression keeps the time dummies' constant means, and with the Mundlak means (P2's finding).
  - **Between by plm.**
  - **FD:** `sandwich::vcovCL()` counts a factor's unused levels as clusters, so the FD block passes `droplevels()`: without it the clustered SEs on `sim_panel_unbal` were off by $3.3 \times 10^{-4}$ (200 clusters counted for 177).
- **Tests** (Section 5):
  - `test-panelreg-headless.R`: P-6 (`.init()` on zero rows, every estimator with and without time effects and weights), P-3, P-8, and every code of `panelreg_fit()` with its message word for word, each fired by data, or by a mocked estimator where jmvcore's option check stops the data first (`cov_not_numeric`, `dep_not_numeric`, `weights_not_numeric`, `variable_not_found`), where no option reaches it (`bad_argument`), or where no data P0 found produce it (the classic Hausman test's not-positive-definite form). The robust row is checked against Stata's `chi2_mundlak` (`cre_cluster`) and `hr_chi2` (`re_cluster`) on both panels.
  - `test-panelreg-r-equivalent.R`: P-9, the blocks as printed, on both panels, 54 estimator cases and the classic Hausman test under FE and RE, one-way and two-way; every value within the decision rule.
  - `test-messages.R` extended to `R/panelreg_layer.R`.
- **Build and install** (hard rules 2 and 7): 2.7.41 and 28.14, each with "Module installed successfully" and its `Built:` time changed. The `.jmo` holds raidermetrics as its only package and no development file (54 entries for 2.7.41, 55 for 28.14 with `README.md`). The 2.7.41 build is the one installed. `%APPDATA%\jamovi` was snapshotted before the first install and restored identical (1,757 files).
- **Screenshots, as reported in P4: wrong.** The P4 report described thirteen shots per series by their names, but the probe's scroll had not moved the results pane. Nine shots per series (2a to 2c, 3a to 3c, 4a, 4b, 6) showed the top of the results instead of the tables named, and 1b and 2a to 2c (and 3a to 3c) were byte-identical. The owner found it from the hashes at the P4 approval. The shots were retaken in P5 (below, "P5 result"), and CLAUDE.md's UI suite section now requires every image to be opened and its visible tables listed, and treats duplicate hashes as a failure.
- **At the P4 approval** (the owner, 2026-11-10): Model Fit lost its Units and Clusters columns. The clusters are always the units, which the Panel Summary counts and the SE footnote gives as G; at 1280 × 800 the Clusters column had run past the results pane's edge.

### P5 result (2026-11-10)

**Status: done; approved by the owner 2026-11-10.**

- **`uitest/clickthrough_panelreg.yaml`:** the 24 items of Section 7, 400 checks. Numbers come from `panelreg_fit()` and, for the F test of the unit effects, the classic and robust Hausman tests, the Mundlak tests, the units with gaps and the weighted FE coefficient, also from `stata_panel.dta`. Texts with counts from the data come from headless calls (`text_source`). Items 15, 17 and 18 use data generated at run time from seeds 53761027 to 53761029 (Section 4's seed table), and items 13 and 14 edit the open copy.
- **Departures from the item list:**
  - item 1 checks Specification Tests hidden with the F test's Notice, as P4 settled;
  - items 2, 8 and 9 check the radio buttons' enable rules with a new runner check, `radio_disabled` / `radio_enabled` (`uitest/run.mjs`, `uitest/lib/jamovi.mjs`), since `disabled` reads checkboxes and text boxes only.
- **Runner changes:** that check; `uitest/run_syntax.R` writes Panel Regression's own tables (Panel Summary, Variance Components, Unit Means, Time Effects, Specification Tests) for item 21; `--only panelreg` in the usage text. They were checked on this item file (CLAUDE.md, "UI suite").
- **Runs:**

| Series | Items | Checks | Passed | Wall time | AppData restore |
|---|---|---|---|---|---|
| 2.7.41 | 24 | 400 | 400 | 16.0 min | byte-identical |
| 28.14 | 24 | 400 | 400 | 16.4 min | byte-identical |

  - **A first 2.7.41 run failed 61 checks,** all from one cause in the item file. The Weights box's label holds a comma, and in a YAML flow mapping the comma split the key, so items 8 to 13 never assigned the weight. Item 10's numbers then compared the unweighted fit with the weighted sources. The key was quoted, and the whole file was rerun (the passing run above); no item was rerun alone.
  - The timed item (24) settled 5.5 s after the click in 2.7.41 and 5.3 s in 28.14.
- **The P4 screenshots retaken,** 13 per series, at 1280 × 800 in both (1600 × 1000 pixels at 125% display scaling). Every image was opened and its visible tables listed in the report, and all 26 MD5 hashes are distinct. The probe now scrolls a table with `scrollIntoView()` and then puts the window's own page back at the top, and the rejection shots scroll to the analysis heading. The 2.7.41 window did not grow.

### P6 result (2026-11-10): the gate did not pass

**Status: not passed. The owner ended it on 2026-11-11 with option A:** no merge, tag or push; the runner fixed on `dev-0.11` (below, "The fix"), and release step 1 repeated for a new gate.

**The gate:** a fresh clone of `37ca346` in `raidermetrics_p6`, with `RAIDERMETRICS_REF_DIR` and `RM_VALIDATION_LIB` set to new folders. The session was session 1 on the console throughout, and jamovi was closed before each series. Everything before the UI suite passed:
- **Setup:** the validation library, 75 of 75 packages, 93.1 s; jmvcore 2.7.35.
- **The nine reruns** (Section 4's order) gave Section 4's pass counts exactly.
  - 72 files were byte-identical, and 9 were equal in value: the haven `.dta` files (3 bytes, offsets 132, 133 and 135: written at 16:30 against the committed 09:00), the `.omv` files (20 bytes, the DOS time fields), Stata's `.dta` files (1,203 and 190 bytes before `<data>`, 0 after), and the `log using` logs (7 lines each, of the expected kinds).
  - Wall times: 68 28.5 s, 69 9.2 s, 69b 0.8 s, 70 34.4 s, 71 2.7 s, 72 4.9 s; pinned, 73 82.7 s, 61 102.9 s and 67 52.5 s (116.7, 144.6 and 72.7 s in release step 1).
- **The serial-number scan:** 0 hits outside the two batch logs, which were deleted.
- **`test_local()`, pinned:** 1,178 tests, 68,253 expectations, 0 failed, 0 errors, 8 skipped (the known ones), 0 warnings; 20.0 min. A first start was stopped after a minute because `RM_VALIDATION_LIB` was not set in its shell (finding 1 below).
- **The 2.7.41 install:** Built `2026-11-10 23:01:12 UTC`, 54 entries, only `R/raidermetrics/`, nothing development-only.

**The first 2.7.41 run** (17:02 to 19:04 local): **NOT RUN,** "session state unknown: the session helper stopped reporting", in intreg item 2, after 121.6 min. All 3,177 checks recorded before it passed.
- The session helper was silent for 5.15 s (19:03:26.470 to 19:03:31.619), over the 5 s limit of the time.
- The gate's holder (`hold_awake.ps1`) stalled at the same moment: awake.csv has no row from 19:03:21 to 19:03:31. In `Microsoft-Windows-PowerShell/Operational` both processes stop in mid-iteration at 19:03:26, and no PowerShell process logs anything until 19:03:31.587.
- The Node runner kept time: its monitor rows came on schedule, and jamovi quit cleanly.
- System, Application, TerminalServices-LocalSessionManager and Defender have no event between 19:02 and 19:05.
- Machine-wide policy enables PowerShell module and script-block logging (`HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell`), and the Operational log is circular and full at 15 MB, so it wraps within minutes under the two helpers. A stall in writing it would hold every PowerShell process and not Node. That is an inference; the cause was not observed.

**The repeated 2.7.41 run** (the owner chose option A; 20:16 to 22:53 local, 157.4 min): **FAIL, 4,030 of 4,033.**
- Every item file ran, with all its items and checks. Ten files passed every check.
- **The three failures are all in intreg item 18.** Its step 1 sets seType Robust, the limits 0 and 15, and two checkboxes in one action: "Observed mean, E(y)" (`meYstar`) and "Probability between the limits, Pr(a < y < b)" (`mePr`). The guard found `mePr` off: "option reverted: Probability between the limits, Pr(a < y < b) (set on); the panel shows off".
- Step 2 saved the analysis with the option off, and step 3's `meCompare` check on the reopened file found no table.
- **The trace** (`messages.csv`, UTC; analysis 2): the first revert with a trace since the guard and `messages.csv` were added (FRACTIONAL_SPEC Section 6).

| Time | Message | `mePr` |
|---|---|---|
| 04:24:48.063 | the panel changes `meYstar`; request, revision 18 | false |
| 04:24:48.201 | the panel changes `mePr`; request, revision 20 | **true** |
| 04:24:48.204 | the answer to revision 18 (INITED, final) | false |
| 04:24:48.428 | the answer to revision 20 (IN_PROGRESS), options equal to revision 18's answer | **false** |
| 04:24:48.430 | the main window to the panel: `updateOptions` | **false** |
| 04:24:48.442 | the panel reports `mePr` changed to false | false |
| 04:24:48.450 | the answer to revision 20 (COMPLETE, final), the same options | false |

  - The two clicks were 138 ms apart. The request for revision 20 left 3 ms before the answer to revision 18 arrived.
  - The server's answers to revision 20 carried `mePr` false, though that revision's request carried true. The recorder writes "=" only for options equal to the previous answer's (`uitest/lib/messages.mjs`).
  - The client applied that answer to the panel at the panel's own revision, as jamovi's client does with an echo (FRACTIONAL_SPEC Section 6, "The investigation").
  - Item 18 had passed in both series in the 0.10.0 gate.
  - The module has no events code for intreg.
  - Recorded as a candidate jamovi report (Section 10).
- **Helper silences in the repeated run,** measured outside the runner as the gaps between the helper's logged PowerShell events (a Bash loop copied the Operational log's new events every 60 s; none were missed). The helper logged 40,090 events; normal gaps are about 1 s. 9 gaps were over 1.25 s and 4 over 2 s:

| Gap (UTC) | Length | Where |
|---|---|---|
| 02:38:44.474 to 02:38:48.242 | 3.77 s | poissonreg item 4; the holder stalled with it (awake.csv 8 s) |
| 03:38:50.390 to 03:38:53.014 | 2.62 s | nbreg item 3, launch |
| 03:43:20.798 to 03:43:24.080 | 3.28 s | nbreg item 9; a monitor row 0.93 s late |
| 04:13:19.929 to 04:13:23.335 | 3.41 s | mnreg item 25 |

  The holder's gaps over 7 s in the whole gate (awake.csv, local time):
  - 17:07:54 (8 s, before the first run);
  - 18:13:16 (8 s);
  - 19:03:21 (10 s, the first run's stop);
  - 20:38:40 (8 s).
- **The session:** the owner's RDP connection (20:11:56 to 20:13:21) and `tscon` back to the console fell between the runs. Every awake.csv row from the repeated run's start to the end shows Console, state 0, desktop Default, LogonUI False. The `tscon` Command Prompt stayed in the foreground for the whole run, and the runner brought jamovi back in front of it twice (finding 10).
- **28.14 was not run.** At the end:
  - jamovi was closed, and the installed module was the clone's 2.7.41 build;
  - `%APPDATA%\jamovi` was restored identical to the gate's snapshot;
  - the clone was clean.
- **The documentation findings,** and where each is fixed:
  1. A verification clone's `test_local()` needs `RM_VALIDATION_LIB` set, because `test-panelreg-r-equivalent.R` falls back to the main library. Fixed in CLAUDE.md ("Releasing a version", step 2, and the pinned command).
  2. P4's and P5's status lines still said "the phase's report is with the owner". Fixed above.
  3. Section 4's "4 bytes differ" for the haven files holds only when four time digits differ. Fixed in Section 4.
  4. The README's "while jamovi is open" for `jmvtools::install()` conflicted with CLAUDE.md. Fixed in the README.
  5. `uitest/README.md` did not say that the item files run in reverse alphabetical order. Fixed there.
  6. CLAUDE.md's "Helper silence" did not record this stop. Fixed, with the runner change (below, "The fix").
  7. The pinned Monte Carlo scripts ran faster in the clone than in release step 1. Recorded above, for the record.
  8. The revert, unexplained at mnreg item 3, now has a trace. Recorded here and in Section 10, with pointers from CLAUDE.md ("UI suite") and FRACTIONAL_SPEC Section 6.
  9. The runner did not log helper silences under its limit. Fixed: it logs every gap over 2 s (below, "The fix").
  10. A gate's session instructions did not say to close the `tscon` Command Prompt. Fixed in CLAUDE.md ("Releasing a version", step 2).
- **The evidence** (the suite outputs of both runs, awake.csv, the event extract) is kept outside the repository, in `jamovi_dev\reports\2026-11-10_P6_evidence\`.

#### The fix (2026-11-11, on `dev-0.11`; the owner's option A)

**The probe** (`uitest/race_probe.mjs`, outside the item files) sets up intreg item 18's model in Interval Regression: both bounds, x1 and x2, f1, robust SEs, and the limits 0 and 15. Each trial:
- unticks "Observed mean, E(y)" and "Probability between the limits, Pr(a < y < b)", each change answered;
- ticks the first, waits the gap, and ticks the second;
- reads both boxes back once the analysis has settled. A box that reads off is a revert.

The two ticks are clicks made inside the options frame, the second by `setTimeout(gap)`. Playwright's own clicks put 140 to 190 ms between two ticks, so they could not make the short gaps. The gaps take turns within each round. Each run is one jamovi launch, against the module built from this branch.

**Unpaced** (as the runner was in the gate), 20 trials per gap; "B first" counts the trials whose second request left before the first change's first answer arrived:

| Gap (ms) | 2.7.41: reverts | B first | Requests apart (ms, mean) | 28.14: reverts | B first | Requests apart (ms, mean) |
|---|---|---|---|---|---|---|
| 0 | 0 | 20 | 1 | 0 | 20 | 1 |
| 50 | 0 | 20 | 52 | 0 | 20 | 52 |
| 100 | 0 | 20 | 102 | 0 | 15 | 114 |
| 150 | 0 | 2 | 182 | 0 | 4 | 189 |
| 200 | 0 | 1 | 212 | 0 | 0 | 231 |
| 300 | 0 | 0 | 321 | 0 | 0 | 311 |
| All | **0 of 120** | 63 | | **0 of 120** | 59 | |

- **No revert in 240 unpaced trials, so the race was not reproduced.**
- When nothing interferes, the first change's first answer comes 124 to 156 ms after its request (the mean, by gap).
- **The second request's lead falls into two clusters.** It left 130 ms or more before that answer, or 50 ms or more after it. Hardly ever in between: when the second request reaches the server first, the first answer seems to wait for it (my reading of the timings).
- The gate's request left 3 ms before the answer, inside that rare band.
- **A finer sweep was added to aim at the band:** gaps 100 to 200 ms in 5 ms steps, 6 trials each, 126 trials per series.
  - 2.7.41: 0 reverts; 1 trial with the second request 0 to 10 ms before the answer.
  - 28.14: 0 reverts; 3 such trials.
  - With the main runs, 5 trials in all landed in the gate's band, and none reverted.
- So the race needs more than that timing, or a narrower one. The gate's revert stays the only one seen since the trace was added.

**Paced** (each tick through `Jamovi.paced()`, the gap waited after the first one's answer), 20 trials per gap:

| Gap (ms) | 2.7.41: reverts | Requests apart (ms, mean) | 28.14: reverts | Requests apart (ms, mean) |
|---|---|---|---|---|
| 0 | 0 | 467 | 0 | 561 |
| 50 | 0 | 515 | 0 | 620 |
| 100 | 0 | 566 | 0 | 671 |
| 150 | 0 | 627 | 0 | 714 |
| 200 | 0 | 686 | 0 | 769 |
| 300 | 0 | 779 | 0 | 867 |
| All | **0 of 120** | | **0 of 120** | |

The second request never left before the first change's answer: the pacing removes the overlap the race needs. Each probe run took 15 to 17 min.

**The runner's changes** (CLAUDE.md, "UI suite"; `uitest/README.md`):
- **The pacing of option changes:** after each option change, the runner waits for jamovi's final answer, complete or error, at the change's revision or a later one. That answer must carry every option the change's request changed, with the requested value. If not, the step fails at once with "option change lost by jamovi: …", and the change is never made again. The guard still reads the panel back after the step.
  - This is `uitest/lib/jamovi.mjs`, `paced()`. It reads a record of each analysis's requests and answers that `uitest/lib/messages.mjs` keeps.
- **Helper silence:** the limit is 15 s, not 5 s. A changed session or a lock still stops a run at the next line.
  - The helper stamps each line with its own clock. Every gap over 2 s in the helper is logged ("session helper gap: …") and listed in `summary.json`.
  - Lines that only arrived late because the runner was held are counted apart, and logged only when over 15 s. Each quit's synchronous process listing holds the runner 2 to 6 s, and the snapshot of `%APPDATA%\jamovi` longer.
  - The first check run (28.14, intreg) still logged each late line. That change was made after it and before the other seven runs.

**The check runs** (the module built from this branch, 2026-11-11, the session on the console). Every run passed every check, and every restore was identical.

| Run | Checks | Paced changes (time) | 2.7.41 | 28.14 | 0.10.0 gate, 2.7.41 / 28.14 | P6 repeated run, 2.7.41 |
|---|---|---|---|---|---|---|
| intreg | 383 of 383 | 147 (94.8 s; 95.2 s) | 15.0 min | 14.3 min | 13.4 / 13.7 min | 14.0 min |
| fracreg | 343 of 343 | 136 (88.9 s; 95.8 s) | 14.8 min | 14.4 min | 13.4 / 13.9 min | 13.7 min |
| mnreg item 3 | 22 of 22 | 4 (8.8 s; 8.8 s) | 31 s | 32 s | 27 / 28 s | 35 s |
| truncatedreg | 183 of 183 | 92 (54.0 s; 53.8 s) | 9.2 min | 9.1 min | 9.1 / 9.0 min | 9.2 min |

- The times run from an item file's first item to its end, as `run.log` gives them, without the run's start (`expected.R`, the snapshot).
- **What the pacing costs:**
  - against the P6 repeated run (the same commit without pacing), 2.1 min on these three files' 36.9 min (6%) in 2.7.41;
  - against the 0.10.0 gate, 1.2 min on 36.6 min (3%) in 28.14.
- fracreg's one change without a request is item 7's refused text variable (a `try_assign`, where none is expected). These check runs did not include ols, whose item 9 step 4 has the other such change: a full run has two in each series ("P6b result", finding 5).
- **The helper's own gaps over 2 s:**
  - in 2.7.41: 6.47 s (intreg), 3.14 s (fracreg) and 3.11 s (truncatedreg). The first would have stopped the run under the old 5 s limit.
  - in 28.14: 2.05 s and 2.02 s.
- **The runner's snapshot took 48 to 55 s** in these runs: the probes' launches had grown `%APPDATA%\jamovi` to 1,935 files. The task's own snapshot (1,757 files) was restored at the end.

### P6b result (the repeated gate, 2026-11-11)

**Status: passed; approved by the owner 2026-11-12.** A new session, given only the repository and the gate's instructions, cloned `dev-0.11` at `25642d9` (the runner's pacing and release step 1 repeated) into an empty folder of its own (`raidermetrics_p6b`). It built its own validation library: `RM_VALIDATION_LIB` set to a new folder, 75 of 75 packages at their pinned versions in 100.8 s, the main library unchanged. It reran Section 4's nine scripts into a scratch folder named by `RAIDERMETRICS_REF_DIR`, ran `test_local()` pinned, and built, installed and ran the full UI suite in both series from the clone. **Every check passed.** The clone committed nothing and pushed nothing.

- **The session:** session 1 throughout. The owner's `tscon` moved it from RDP to the console at 17:41:09 local, before any suite run; no `tscon` Command Prompt was left open. The installed series were exactly 2.7.41.0 and 28.14.0.0, and no jamovi process ran before either series.
- **The scripts** (Section 4's order), with Section 4's pass counts exactly:
  - 68: seed 53261041, read-back 73 of 73;
  - 71: 252 cross-check values, largest difference $5.0 \times 10^{-12}$;
  - 72: the grid 10,236 of 10,236 ($5.0 \times 10^{-11}$), the edge cases 907 of 907 ($5.3 \times 10^{-12}$);
  - 73: 120,000 indicators and 51,000 statistics agreeing ($5.3 \times 10^{-9}$);
  - 61: 103,000 indicators and 7,500 statistics agreeing;
  - 67: 84,000 indicators, 3,000 statistics and 500 design D codes agreeing.

  No fit failed. Every namespace check passed, every stderr was empty, and no tracked file was written.
  - Wall times: 68 24.4 s, 69 8.1 s, 69b 0.8 s, 70 33.4 s, 71 2.6 s, 72 5.1 s; pinned, 73 111.2 s, 61 138.4 s and 67 71.1 s.
  - 69's first start ran without `RAIDERMETRICS_REF_DIR` (finding 1). Its guard found the committed reference and stopped with `r(602)` before `log using`, so nothing was written; it was rerun with both variables set.
- **The comparisons:** 72 files byte-identical, the 51 rds files also matching `SHA256SUMS`. 9 files equal in value, differing only where Section 4 says:
  - the haven `.dta` files: 5 bytes each, at offsets 121, 132, 133, 135 and 136, the header timestamp on a later day;
  - the two `.omv` files: 30 bytes each, the DOS time and date fields (checked for this record; the gate's report named one);
  - Stata's `.dta` files: 1,550 and 1,166 bytes before `<data>`, 0 after;
  - the `log using` logs: 7 lines each, of the expected kinds.
- **The serial-number scan** (CONVENTIONS 7): 0 hits in the working tree, the scratch folders, 225 revisions, the commit messages and identities. The two batch logs were deleted.
- **`test_local()`,** pinned with the clone's library: 1,178 tests, 68,253 expectations, 0 failed, 0 errors, 8 skipped (the known binreg and ordreg parity skips), 0 warnings; `[ FAIL 0 | WARN 0 | SKIP 8 | PASS 68245 ]`; 23.4 min.
- **The installs** (hard rules 2 and 7); each ended "Module installed successfully", and the generated files differed from HEAD only in line endings and were checked out again:

  | Install | Built: | Entries |
  |---|---|---|
  | 2.7.41 | 2026-11-12 00:22:32 UTC | 54 |
  | 28.14 | 2026-11-12 03:06:29 UTC (R 4.6.0) | 55, adding `README.md` |
  | 2.7.41, at the end | 2026-11-12 05:53:08 UTC | 54 |

- **The UI suite,** 253 items and 4,033 checks in each series, the same per-file counts as the expected table (panelreg 24 items, 400 checks):

  | Series | Result | Time | Paced changes | Helper gaps over 2 s (longest) | Lines read late (over 15 s) |
  |---|---|---|---|---|---|
  | 2.7.41 | **PASS,** 4,033 of 4,033 | 161.5 min | 1,614 in 1,474.8 s; 2 without a request, 0 untracked | 9 (7.88 s) | 539 (27.18 s, truncatedreg item 15's quit) |
  | 28.14 | **PASS,** 4,033 of 4,033 | 164.0 min | 1,614 in 1,506.5 s; 2 without a request, 0 untracked | 16 (5.68 s) | 534 (26.21 s, nbreg item 3's quit) |

  - No NOT RUN, screenshot failure, reverted option, focus failure or save failure.
  - No "option change lost by jamovi" and no "option change not answered".
  - Every gap was under the 15 s limit. The holder stalled at the same moments as the two longest gaps (awake.csv intervals of 11 s and 7 s), the pattern of the P6 gate ("P6 result").
  - The suite's restore was identical after each run (1,757 and 1,758 files).
- **The end:** the task's snapshot of `%APPDATA%\jamovi` was restored identical (1,757 files). awake.csv has 4,457 rows, every one session 1. From the first suite start to the end, 3,938 of 3,938 rows show Console, state 0, desktop `Default`, LogonUI `False`.
- **The evidence** (both series' `summary.json`, `run.log`, `results.csv`, `messages.csv` and `monitor.csv`, and `awake.csv`) is kept outside the repository, in `jamovi_dev\reports\2026-11-11_P6b_evidence\`.

**P6b's seven documentation findings,** all fixed in P7 (documentation-only: Markdown files):
1. Nothing told a gate run under Claude Code's PowerShell tool that the tool keeps no environment between calls, so 69's first start ran without `RAIDERMETRICS_REF_DIR`. CLAUDE.md now says that every command starting a validation script, a do-file or `test_local()` sets `RAIDERMETRICS_REF_DIR` and `RM_VALIDATION_LIB` in that same command ("Common commands", "Set the environment variables"), and the gate's steps say it too ("Releasing a version", step 2).
2. The validation library took 100.8 s, above the gate prompt's 70 to 95 s; CLAUDE.md cited only C6 and F6. It now gives all four times and expects 70 to 110 s.
3. `test_local()` took 23.4 min against the expected 20. CLAUDE.md's gate step now gives P6's and P6b's times and expects 20 to 25 min.
4. The README cited Section 6, "P3-D1 as settled", which is a paragraph of "P3 result", not a heading. The README now names both.
5. "The fix" named only fracreg's change without a request. A full run has two in each series, ols item 9 step 4 and fracreg item 10 step 7, both refused text variables. Recorded there and in CLAUDE.md's pacing rule.
6. One quit in each series held the runner about 25 s, where CLAUDE.md gave 2 to 6 s. The helper had no gap, so the late lines were logged as designed. CLAUDE.md's helper-silence rule now records it; the cause was not investigated.
7. `monitor.csv`'s `foreground` column read `claude` in every row of both runs while jamovi held the focus. Most likely it recorded the Claude desktop app's window; that is inferred. CLAUDE.md ("UI suite") and `uitest/README.md` now say not to rely on it, and fixing it is in CLAUDE.md's "Before 1.0.0": a runner change, so not at 0.11.0.
   **Corrected at R5 of 1.0.0 (2026-11-13): this inference was backwards** (RELEASE_1_0_PLAN.md Section 6, "R5 result").
   - **The column was right.** `foreground` names the process that owns the operating system's foreground window: the session helper reads `GetForegroundWindow` and that window's process. The Claude desktop app was in front for the whole of both runs.
   - **jamovi did not "hold the focus".** That reading came from `win_focused`, which is Electron's `BrowserWindow.isFocused()`. It can be true while another program is in front, because Windows usually refuses a background program's request to take the foreground.
   - **The earlier gates were the same.** I6 and P6 showed Windows Terminal, VS Code and `cmd` in every row.
   - **No run depended on it.** Clicks and keys reach the page through the DevTools protocol, not the operating system, and every clipboard copy is read back.
   - The runner was not changed.

## 7. Click-through items (`uitest/clickthrough_panelreg.yaml`; written in P5)

- **Expected values** come from `panelreg_fit()` or the references, through `uitest/expected.R` (CLAUDE.md, "UI suite"). Every message holding counts or values from the data is checked through `text_source`.
- **The data:** `sim_panel` and `sim_panel_unbal` from the Data Library (`savings_pct` on `income_k`, `debt_ratio`, `educ_yrs`, `employment`, `region`; unit `household`, time `year`) unless marked.
- **Constructed data:** data edits on the open copy, or data generated at run time (`open_generated`), from R seeds 53761027 to 53761030.

**The items:**
1. **The defaults,** balanced:
   - every visible table: Panel Summary with "Time step: 1, inferred from the time variable.", Model Fit, Variance Components, Coefficients; Specification Tests hidden, with the F test's reason as an INFO Notice (P4: under cluster-robust SEs the table has no row);
   - the Estimator (Fixed effects) and the SE radio (Cluster-robust).
2. **Each estimator** in turn (Pooled, RE, Between, FD): the tables, the columns, the $R^2$s, the footnotes; Between's Cluster-robust radio disabled.
3. **Model-based SEs** under FE: the $F_f$ row appears; under cluster-robust it hides with its footnote.
4. **The unbalanced panel:** the Panel Summary's gaps and singletons; FE's `singleton_units` Notice; RE's θ minimum, median and maximum; FD's `fd_rows_without_previous` Notice.
5. **Time effects** on, for FE, RE and FD: the Time Effects table, its base; then off.
6. **The Mundlak correction** under RE: the Unit Means table with both footnotes, the coefficients equal to FE's, the Mundlak row; the checkbox disabled under the other estimators.
7. **The Hausman test** under model-based SEs (`sigmamore`, with the Mundlak row separate when the correction is on), then under cluster-robust SEs: the single "Mundlak test (robust Hausman)" row and its footnote (P2-D1), on `sim_panel` and on `sim_panel_unbal`.
8. **Probability weights** under FE: `hh_weight` set; the SE footnote's weighted sentence and its "clustered by unit (household, G = 150 units)"; R² between and overall, σu and ρ blank with their footnotes (P1-D8 as settled); the values against the weighted reference.
9. **Weights with Model-based selected** (selected before the weights are set): the `weights_se_not_allowed` rejection (P1-D2 as settled); the radio disabled if P1-D4's rule works.
10. **Weights under Pooled and FD,** one-way and two-way: the values.
11. **Weights under RE, RE with Mundlak, then Between:** the `weights_estimator_not_allowed` rejection, naming the three estimators that accept weights (P1-D3 as settled).
12. **Weights with Hausman ticked** (FE): the Hausman row hidden and `weights_hausman_not_available`; the Mundlak and Hausman checkboxes disabled while weights are set (P1-D4).
13. **Weights not constant within a household** (a data edit to one row's weight): `weights_vary_within_unit`, with 1 household and its id.
14. **A duplicate household-year** (a data edit): `duplicate_unit_time`, with the count and the first pair.
15. **A time variable in steps of 2** (generated, seed 53761027): the note "Time step: 2, inferred from the time variable.", and FD's differences.
16. **A time-invariant covariate under FE** (`educ_yrs`, `region`): `time_invariant_omitted`; under RE they are estimated.
17. **A negative unit variance** (generated, seed 53761028, `sim_panel_edge`'s `negsu` construction): `sigma_u_zero` and RE equal to Pooled OLS.
18. **Few units** (generated, seed 53761029, 12 households): `few_clusters`.
19. **Confidence level 90%;** the confidence interval off.
20. **jamovi's data-level weights:** the Notice.
21. **Syntax mode:** the call shown, then run in R, reproducing the tables.
22. **A file saved and reopened:** the same results.
23. **The Data Library:** both new entries open with their columns and measure types.
24. **A timed item:** one full fit on `sim_panel_unbal` with time effects, Mundlak and Hausman.

## 8. Acceptance

Version 0.11 is complete when:
- every test and decision rule in Sections 4 and 5 passes, every estimator and the weighted cases included;
- the Monte Carlo designs agree with the R reference on every interval indicator and every statistic;
- every UI-suite item passes in both jamovi series;
- the README holds the Stata equivalents, the R defaults table, the R equivalent block (run by P-9), and the known behaviors of Section 3, "README notes";
- the fresh-clone gate of phase P6 agrees;
- the owner approves the release.

## 9. Teaching notes

- **Random effects is efficient only when the unit effect is unrelated to the covariates;** when it is not, its slopes are biased (P0's Monte Carlo: coverage 2% to 6%). The Mundlak correction gives fixed effects' slopes back, and its test asks the question directly.
- **No correction rescues a time-invariant covariate** correlated with the unit effect (P0: 33% coverage for z under the correction).
- **The classic Hausman test** can be negative and over-rejects; `sigmamore` and the robust form behave (P0).
- **Weights:** longitudinal survey weights, constant within units; random effects and between estimation have no sound weighted form here.
- **A possible later addition** (the owner, P0 approval): a weighted pooled regression with the unit means as a weighted Mundlak test. Not offered in 0.11: unverified, and Stata has no reference for it.

## 10. Candidate reports (recorded for the owner; nobody has been contacted)

They would be reported only on the owner's decision.

### plm (recorded 2026-11-10)

Two behaviors of plm 2.6-7's `phtest()`, read in its source and reproduced in P0.
1. **`phtest.panelmodel()` returns `abs()` of the statistic.**
   - It inverts the difference of the variances with `solve()`, so a non-positive-definite difference gives a positive statistic with a small p-value where the test is invalid: +55.88, p $7.3 \times 10^{-13}$, on P0's `phaus`, where Stata's `hausman` reports −55.88 with its warning [beh: hneg_haus, plm phtest].
   - Its df is the number of coefficients, not the rank.
2. **`phtest.formula(method = "aux")` takes the tested coefficients by position,** `(nvars + 2):(nvars * 2 + 1)`, with `nvars` the within design's columns.
   - When the model has a time-invariant covariate, the random-effects design has more columns, and the test picks the wrong coefficients: on P0's `pb`, `3.f` and three within columns, giving 65.15 instead of 48.93 [cmp: b_plm_aux; beh: b_plm_aux].
   - Without time-invariant covariates it agrees with the hand computation and with Stata's `estat mundlak`.

### jamovi: an option change lost when the answer to an older revision overtakes it (recorded 2026-11-11)

- **What was seen:** in jamovi 2.7.41, in the P6 gate (Section 6, "P6 result", with the full trace), two options were changed 138 ms apart. The request carrying the second change (revision 20) left 3 ms before the answer to the first (revision 18) arrived.
  - The server's answers to revision 20 carried the second option unchanged.
  - The client applied that echo to the options panel, and the checkbox went back to off.
  - Nothing else touched the option: the module has no events code for that analysis, and the click had taken (the panel reported the change and the request carried it).
- **Earlier:** mnreg item 3's Probit click reverted to Logit in the 2.7.41 gate of 0.6.0 (FRACTIONAL_SPEC Section 6). That was a single click right after a variable move, with no trace recorded, and 135 probe runs did not reproduce it. It may be the same race; that is not shown.
- **The reproduction:** not reproduced. The probe (`uitest/race_probe.mjs`) ran 492 unpaced trials in 2.7.41 and 28.14, with gaps of 0 to 300 ms and a 5 ms sweep from 100 to 200 ms. None reverted, including the 5 trials whose second request left 0 to 10 ms before the first answer, as in the gate (Section 6, "The fix"). A report would rest on the one trace.
- **What a report would ask:** whether the server is meant to answer a revision with options that lack that revision's change, and whether the client should apply an echo that differs from the options it sent at that revision.
- **What the suite does about it:** the runner waits for jamovi's answer to each option change before the next one, and fails a step whose change comes back lost.

## References

- Baltagi, B. H. (2001). *Econometric Analysis of Panel Data* (2nd ed.). Wiley.
- Baltagi, B. H., and Chang, Y.-J. (1994). Incomplete panels: A comparative study of alternative estimators for the unbalanced one-way error component regression model. *Journal of Econometrics*, 62, 67–89.
- Baltagi, B. H., and Li, Q. (1990). A Lagrange multiplier test for the error components model with incomplete panels. *Econometric Reviews*, 9, 103–107.
- Grunfeld, Y. (1958). *The Determinants of Corporate Investment*. PhD thesis, University of Chicago.
- Hausman, J. A. (1978). Specification tests in econometrics. *Econometrica*, 46, 1251–1271.
- Kleiber, C., and Zeileis, A. (2010). The Grunfeld data at 50. *German Economic Review*, 11, 404–417.
- Mundlak, Y. (1978). On the pooling of time series and cross section data. *Econometrica*, 46, 69–85.
- Swamy, P. A. V. B., and Arora, S. S. (1972). The exact finite sample properties of the estimators of coefficients in the error components regression models. *Econometrica*, 40, 261–275.
- Wooldridge, J. M. (2010). *Econometric Analysis of Cross Section and Panel Data* (2nd ed.). MIT Press.
- Wooldridge, J. M. (2019). Correlated random effects models with unbalanced panels. *Journal of Econometrics*, 211, 137–150.
