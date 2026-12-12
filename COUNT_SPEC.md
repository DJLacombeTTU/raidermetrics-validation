# COUNT_SPEC.md: Count Regression (Poisson/Negative Binomial)

The sixth analysis in the `raidermetrics` module, for version 0.7. It gives students regression models for a count outcome $y \in \{0, 1, 2, \dots\}$: $E(y \mid x) = \exp(x'\beta + o)$, with $o$ the log of an exposure or a given offset, estimated by Poisson maximum likelihood (a quasi-ML estimator, consistent whenever the mean is correct) or by negative binomial maximum likelihood, with model-based, robust and clustered SEs, probability weights, incidence-rate ratios, marginal effects on $E(y \mid x)$, predicted probabilities $\Pr(y = k)$ and fit statistics, as Stata's `poisson`, `nbreg` and `margins` provide. **Phase 2** (Z0 to Z7) adds the zero-inflated Poisson and negative binomial models, which have a second equation, the inflation model for the zeros. The phase 1 design leaves room for it (Section 3, "Room for a second equation").

Status: **Phases C0 to C7 done** (C0 to C4 on 2026-11-04, C5 and C6 on 2026-11-05, C7 on 2026-11-06): C2's references frozen; C3's estimator `countreg_fit()` with its tests and Monte Carlo; C4's jamovi layer, the analyses `poissonreg` and `nbreg`; C5's UI suite; C6's fresh-clone verification; C7's release of version 0.7.0, tagged `release-0.7.0` at `42475b9`, whose release gate passed (Section 4, "C7 result"). **Phase 2 (zero inflation): Z0, the exploration, done and approved 2026-11-06** (Section 9), ZD1 to ZD10 settled as recommended with three additions; **Z1, the zero-inflated specification, approved 2026-11-06** (Section 9, Z1), its seven choices settled (choice 6 changed by the owner); **Z2 done 2026-11-06** (Section 9, "Z2 Stage A result" and "Z2 Stage B result"): the references written by scripts 50 to 53 and recorded in `SHA256SUMS`, every comparison passing; **Z3 done 2026-11-06** (Section 9, "Z3 result"): the estimator `R/countreg_zi.R`, its tests and script 54's Monte Carlo passing, `starts_differ` decided as an INFO Notice; **changed after Z3 on 2026-11-07** (Section 9, "Changes after Z3"): the full boundary $\pi \to 0$ reported as the model without inflation (ZD7's rejection reversed), the ridge and separation searches with the simplex `R/lp_simplex.R`, script 54 rerun and script 55 added, both passing, **approved by the owner 2026-11-07**; **Z4 done 2026-11-07** (Section 9, "Z4 result"): the jamovi layer of both analyses, tests Z3, Z6, Z8 and Z10, the README's R equivalent block, the module built and installed into 2.7.41; **Z5 done 2026-11-07** (Section 9, "Z5 result"): click-through items Z1 to Z14 in both count item files, every check of all seven item files passing in 2.7.41 and 28.14; **Z6 passed 2026-11-08** (Section 9, "Z6 result"): the fresh clone at `247ff21` reproduced every output of scripts 50 to 55, 850 tests and 2,764 checks in each series; **Z7, the release of 0.8.0, done 2026-11-08** (Section 9, "Z7 result"): `DESCRIPTION` and `0000.yaml` 0.8.0, the README's zero-inflation part, NEWS, and Z6's documentation findings fixed; tagged `release-0.8.0` at `d25baac`, whose release gate passed, **approved by the owner 2026-11-08**. **Phase C0 (feasibility and exploration) done and approved, 2026-11-04;** the owner settled CD1 to CD12 as recommended, with two additions (Section 0). **Phase C1: this specification, approved by the owner on 2026-11-04,** with C1-Q1 settled as design A (two analyses, `poissonreg` and `nbreg`, on one estimator) and D1 to D7 approved as proposed (Section 0).

**C1's own evidence** comes from two more exploration scripts, run in R 4.5.3 on C0's data with the same `C0_OUT` folder: `validation/exploration/c1_freq_cap.R` (the frequency table's cap rule, `c1_freq_cap.csv`) and `validation/exploration/c1_nb2_hessian.R` (the analytic NB2 score and observed information against numerical derivatives, `c1_nb2_hessian.csv`), cited as **[c1: file]**.

**Sources.** Every Stata behavior cited here comes from `validation/exploration/c0_stata_count.do`, run in Stata 19 SE on 2026-11-04 in batch mode (323 s for the run whose outputs are cited; its run times differ between runs, nothing else does). Every R behavior comes from `validation/exploration/c0_r_count.R`, run in R 4.5.3 from the repository root (5 s), with:
- MASS 7.3.65 and stats from R's own library;
- haven 2.5.5, sandwich 3.1-3, numDeriv 2016.8-1.1 and lpSolve 5.6.23 from the validation library, all already in its manifest. No package was added.

Both scripts write only to the folder named by `C0_OUT`, here `%USERPROFILE%\Desktop\jamovi_dev\c0_work`, outside the repository:
- the do-file writes its own log `c0_stata_count_run.log`, its data `c0_data.dta` and its results `c0_stata_results.dta` (long form: part, case, quantity, term, value, strvalue);
- the R script writes `c0_r_compare.csv` (every R value against Stata's, with the relative difference) and `c0_r_behavior.csv` (what each fit did).

The batch log was scanned and deleted as CONVENTIONS 7 says.

**How numbers are traced.** A number cited here is followed by its source:
- **[cmp: case, quantity]**, the rows of `c0_r_compare.csv` with that case and quantity (the largest relative difference when a group is cited);
- **[beh: case, tool]**, a row of `c0_r_behavior.csv`;
- **[st: case, quantity]**, a row of `c0_stata_results.dta`;
- **[log: case]**, the do-file's log at the line `==== <part> <case>:`.

**The exploration data.** These outcomes were drawn by the do-file (Stata seed 41261027); they are not the module's simulated data, which Section 4 designs. They use:
- the x1, x2, f1, cluster_id and w of `sim_ols_pw` (2,000 rows, 40 clusters);
- an exposure $e_i = 0.5 + 1.5u_i$ ($u_i$ uniform) and the mean $\mu_i = e_i\exp(0.4x_1 - 0.3x_2 + 0.3\,\text{Middle} + 0.6\,\text{High})$.

| Outcome | Draw | Zeros | Mean | Variance | Max |
|---|---|---|---|---|---|
| `y_p` | Poisson($\mu$) | 517 | 1.957 | 4.569 | 17 |
| `y_nb2` | Poisson($\mu g c_g$): $g \sim$ Gamma(1/0.8, 0.8), the NB2 mixing with $\alpha = 0.8$, and a cluster factor $c_g = e^{0.3a_g - 0.045}$ of mean 1 | 808 | 1.862 | 11.245 | 60 |
| `y_nb1` | Poisson($h$), $h \sim$ Gamma($\mu$/1.5, 1.5), NB1 with $\delta = 1.5$ | 784 | 1.994 | 8.088 | 24 |
| `y_und` | Binomial(5, min($\mu$/5, 0.9)), underdispersed | 429 | 1.858 | 2.347 | 5 |
| `y_half` | `y_nb2`/2 | non-integer in 760 rows | | | |

These figures come from [st: data rows]. The main fits use `y_nb2` on x1, x2 and f1 with `exposure(expo)`. `y_nb1` is missing in 3 rows, where the gamma draw fell below 1e-6, the smallest mean Stata's `rpoisson()` accepts; Stata's fits drop those rows (N = 1,997) and so does R [beh: nb1_oim, data].

---

## 0. Decisions

### Fixed by the owner (C0 prompt, 2026-11-04)

1. **Scope of phase 1:** Poisson and negative binomial regression. **Phase 2:** zero-inflated Poisson and negative binomial. The phase 1 design must leave room for the second equation.
2. **Branch:** `dev-0.7` from `main` at `ee5cbd3`. No module code in C0, and jamovi stays closed.

### Settled by the owner (C0 approval, 2026-11-04)

Every decision below was **settled as recommended** (owner, 2026-11-04), with two additions, to CD5 and CD6, recorded in the table. CD1 to CD6 are the ones the C0 prompt asked for; CD7 to CD12 came out of the exploration. CD11's single analysis meets a jamovi limit in C1 (C1-Q1, below).

| # | Decision | Settled (2026-11-04) | Evidence (C0) |
|---|---|---|---|
| CD1 | **NB2 only, or NB1 too** | **NB2 only in 0.7.** Keep NB1 possible later: the dispersion is its own parameter block (Section 3), so NB1 would add only a log likelihood | NB2 is `nbreg`'s default and `MASS::glm.nb`'s only model. **No standard R package fits NB1**, so its R reference and R equivalent block would be hand-written code; the hand-written NB1 matches Stata within $8.8 \times 10^{-13}$ (b) and $3.2 \times 10^{-9}$ ($\hat V$) [cmp: nb1_oim]. **NB2's coefficient score $(y - \mu)/(1 + \alpha\mu)\,x$ is linear in $y$**, so its $\hat\beta$ is consistent whenever the mean is right, as Poisson's is. **NB1's score is not linear in $y$** (Section 1), so NB1 lacks that robustness. Each model fits its own data better: NB2 on `y_nb2` gives $\ell = -3384.40$ against NB1's $-3468.15$; on `y_nb1`, NB1 gives $-3420.56$ against NB2's $-3466.17$ [beh: nb2_on_nb1, nb1_on_nb2] |
| CD2 | **The default SEs for negative binomial** | **Model-based, from the joint observed information** of $(\beta, \ln\alpha)$, as `nbreg` does (CONVENTIONS 3). Robust and clustered stay available. Not `vcov(glm.nb)` | The joint observed information reproduces Stata within $4.0 \times 10^{-8}$ [cmp: nb2_oim, V joint OIM (hand)]. **`vcov(glm.nb)` differs by up to 1.64%** (x1: +1.64%, x2 +0.75%, intercept +0.28%) [beh: nb2_se_compare, vcov(glm.nb)]. Two effects make up that difference: (i) **almost all of it is expected rather than observed information**: the expected-information $\beta$ block reproduces `vcov(glm.nb)` exactly (the same ratios) [beh: nb2_se_compare, expected info b block]; (ii) **dropping the $\beta$–$\alpha$ cross terms costs only $3.4 \times 10^{-5}$**: the observed $\beta$ block inverted alone [beh: nb2_se_compare, observed b block alone], since every correlation between $\hat\beta_j$ and $\ln\hat\alpha$ is below 0.0083 [beh: nb2_se_compare, joint OIM]. On these data NB2's robust SEs are 0.976 to 1.003 times its model-based ones (computed from [st: nb2_rob, V] and [st: nb2_oim, V]), so the model's variance is close to right |
| CD3 | **The default SEs for Poisson** (not asked; it decides what most students see) | **Robust as the default,** an exception to CONVENTIONS 3 like fractional regression's (FRACTIONAL_SPEC decision 2), with model-based available under a footnote saying it assumes variance = mean | Poisson is the standard quasi-ML estimator for an exponential mean (Section 1). Its model-based variance assumes $\operatorname{Var}(y \mid x) = \mu$, which overdispersed data break. On `y_nb2` (variance/mean 6.0), **robust SEs are 1.79 to 2.71 times the model-based ones**, and clustered 2.00 to 2.96 times (computed from [st: pois_rob, V], [st: pois_cl, V] and [st: pois_oim, V]). Stata's own `poisson` notes, for a non-integer outcome: "if you are fitting an exponential-mean model, consider using robust standard errors" [beh: pois_half, Stata]. **The alternative:** keep model-based as the default (CONVENTIONS 3) and rely on the deviance and Pearson statistics to flag overdispersion |
| CD4 | **Tests and statistics under robust SEs and weights** | (a) **Model test:** LR under model-based SEs, Wald otherwise (CONVENTIONS 3).<br>(b) **LR test of $\alpha = 0$:** shown only under model-based SEs without weights, as $\bar\chi^2_{01}$ with the boundary $p$-value $\tfrac12 P(\chi^2_1 > \text{LR})$; hidden otherwise, with a footnote.<br>(c) **AIC, BIC, the deviance and Pearson statistics:** hidden under weights (CONVENTIONS 4); shown otherwise, whatever the SE type, because they describe the fitted likelihood, not the variance estimator.<br>(d) **McFadden pseudo $R^2$:** shown, with the pseudolikelihood footnote under weights.<br>(e) **The fit-statistic label** follows CONVENTIONS 5: "Log likelihood" unless weights are set. Stata prints "Log pseudolikelihood" under `vce(robust)` even without weights (CD12) | **Stata:**<br>- under robust or clustered SEs, `poisson` and `nbreg` switch to a Wald model test (`e(chi2type)` "Wald") and label the objective "log pseudolikelihood", **with or without weights** [beh: pois_rob, nb2_rob, nb2_cl, Stata];<br>- `nbreg` drops the LR test of $\alpha$ under robust, clustered and weighted fits (`e(chi2_c)` missing) [beh: nb2_rob, nb2_pw, nb2_pw_cl];<br>- `lrtest` refuses after robust, clustered or weighted fits ("LR test likely invalid for models with robust VCE", r(498)) [beh: pois_rob_lrtest…, pw_lrtest…], and with `force` after weights it prints a **negative** statistic, −12,955.18 [beh: pw_lrtest_pois_pw_pois_oim__force];<br>- **`estat gof` runs after weights without comment** and reports the weighted deviance, 12,916.76 [cmp: pw_estat_gof]; **`estat ic` does the same**, AIC 21,166.63 with the weights counted as frequencies, equal to R's `AIC()` on `glm(weights = w)` [cmp: pw_estat_ic];<br>- after `vce(robust)` both `estat gof` and `estat ic` return the model-based fit's values unchanged [cmp: pois_rob_estat_gof; beh: pois_rob_estat_ic].<br>**The boundary $p$:** `nbreg` reports "Prob >= chibar2", and $\tfrac12$ of the $\chi^2_1$ upper tail reproduces it; the naive $p$ is twice as large: 0.196 against 0.393 on Poisson data [beh: nb2_on_pois, Stata] |
| CD5 | **Whether to show $\Pr(y = k)$** | **Yes, as an optional table, off by default:** "Observed and predicted frequencies": the observed share and the average predicted probability under the fitted model. **Addition (owner): the rows run from $k = 0$ up to a cap chosen from the data, with a final "$K$ or more" row.** **The cap rule:** $K$ is the smallest $k \ge 1$ at which the share of rows with $y \ge k$ is at most 5% (weighted shares with weights), but never above max $y$ or 20; the table has one row for each of $0, \dots, K - 1$ and a last row "$K$ or more", whose predicted share is $1 - \sum_{k < K}\overline{\Pr}(y = k)$. On C0\'s outcomes it gives $K$ = 7, 8, 8 and 5 (`y_p`, `y_nb2`, `y_nb1`, `y_und`; 8, 10, 9 and 5 weighted), so 6 to 11 rows; for the underdispersed outcome the cap is max $y$ = 5 (7.7% of rows at 5), and for a 0/1 outcome $K = 1$, the rows "0" and "1 or more" [c1: c1_freq_cap.csv]. No SEs in that table; average $\Pr(y = k)$ with delta-method SEs could be added later as margins. Not shown for a non-integer outcome (Poisson), with a footnote | It is the plainest overdispersion diagnostic, and the bridge to zero inflation. On `y_nb2` **40.4% of rows are 0; Poisson predicts 27.6%, NB2 41.1%** [beh: pois_oim, zeros; nb2_oim, zeros]. Stata's `margins, predict(pr(0))` is reproduced within $6 \times 10^{-16}$ (Poisson) and $3.4 \times 10^{-10}$ (NB2), and its delta-method SE within $1.4 \times 10^{-11}$ and $8.0 \times 10^{-10}$ [cmp: pois_oim_m_apr0; nb2_oim_m_apr0]. `predict, pr(k)` and `pr(k, .)` match row by row within $3.8 \times 10^{-15}$ [cmp: pois_pred] |
| CD6 | **Pre-fit existence checks** | **The rule of Section 1, "Existence":**<br>0. the rank shortcut on the rows with $y > 0$;<br>1. **a factor level with every row at 0 is omitted with its rows**, with a WARNING (as in the binary and fractional analyses). **Addition (owner): the WARNING names the factor and level responsible and the number of rows dropped** (`level_predicts_perfectly`, Section 3);<br>2. **an exact null-space check**, when the rows with $y > 0$ leave one free direction: reject when the rows at 0 all move one way along it;<br>3. with two or more free directions left after step 1, **the after-fit rule (C2b or C2c)**.<br>The binary analysis's C1 is not used: on counts it fires on finite fits and misses infinite ones. Not recommended: dropping the separated rows silently (`ppmlhdfe`'s approach, below) | Section 1, "Existence": the exact condition, checked by LP on 10 cases; the rule classifies all 10 correctly. **Neither tool detects the problem:**<br>- `poisson` reports "converged" with no message for a factor level all at 0 (max $\lvert b\rvert$ 17.4; at 1e-14, 36.6 with **rank($\hat V$) 1 of 6**) and for a covariate positive only at the zeros (750, then 1,660, rank 1) [beh: f_zero, x_zint, Stata];<br>- `glm(poisson)` reports `converged = TRUE` **with no warning** for the factor level [beh: f_zero, glm poisson].<br>The warning "fitted rates numerically 0 occurred" is no evidence either way: it appears on the finite comb1 and nc1 and is missing on the infinite f_zero |
| CD7 | **Exposure and offset in the dialog** | **Two optional variable boxes, "Exposure" and "Offset".** Exposure is logged internally and must be positive: rows with exposure $\le 0$ are **rejected** with a message giving their count, as Stata does. Setting both is rejected, as in Stata. Missing values are deleted listwise. The IRR footnote says "per unit of exposure" when an exposure is set | **Stata:**<br>- `exposure()` with a zero or negative value stops: "exposure() must be greater than zero", r(459) [beh: expo0, exponeg];<br>- `offset(ln 0)` silently drops the row (N 1,999) [beh: expo0, Stata p_offset_lnexpo0];<br>- both options together: "only one of offset() or exposure() can be specified", r(198) [beh: expo_and_offset].<br>**R:** `offset(log(expo))` with a 0 stops with the misleading "NA/NaN/Inf in 'y'"; with a negative value it warns "NaNs produced" and **silently drops the row** (n 1,999) [beh: expo0, exponeg].<br>`exposure(e)` and `offset(ln e)` give identical estimates [cmp: pois_offset]. Stata's `predict, xb` includes the offset, differing from $x'b$ by exactly $\ln e_1$ in row 1 [beh: pois_pred, R]. jamovi cannot disable a variable box (CLAUDE.md), so the both-set case must be rejected rather than prevented |
| CD8 | **The outcome rules** | **Negative values:** rejected.<br>**All zero:** rejected.<br>**Non-integer values:** accepted by Poisson with an INFO Notice (quasi-ML; robust SEs advised), rejected by negative binomial, whose likelihood is for counts (CONVENTIONS 4).<br>**Factor outcomes:** rejected | **Negative:** Stata stops ("must be greater than or equal to zero", r(459)); R stops ("negative values not allowed for the 'Poisson' family", from `glm.nb` too) [beh: neg].<br>**All zero:** Stata stops ("is zero for all observations", r(498)). `glm` reports **converged, $\ell \approx 0$, max $\lvert b\rvert$ 38.5** with only the "fitted rates" warning; `glm.nb` stops with "missing value where TRUE/FALSE needed" [beh: allzero].<br>**Non-integer:** `poisson` runs with "note: noncount dependent variable encountered; if you are fitting an exponential-mean model, consider using robust standard errors."; `nbreg` with "note: you are responsible for interpretation of non-count dep. variable"; `glm` with "note: y_half has noninteger values" [beh: pois_half, nb2_half, glm_pois_half]. **R warns once per distinct non-integer value**, "non-integer x = 1.500000" and so on, from `dpois()` and `dnbinom()` inside the AIC computation, and fits anyway [beh: pois_half, glm poisson; nb2_half, glm.nb]. The Poisson estimates agree within $3.4 \times 10^{-15}$ [cmp: pois_half] |
| CD9 | **$\alpha$ at the boundary** (no overdispersion, or underdispersion) | **When NB2's maximum lies at $\alpha = 0$,** report the Poisson estimates with $\alpha = 0$ and the LR statistic 0 ($p = 1$), with a Notice that the data show no overdispersion. Do not report a non-converged fit. **Compute $\ell$ in the stable form** of Section 1 | **Underdispersed `y_und`:** `nbreg` ends "convergence not achieved", r(430), after 300 iterations at both tolerances, and still prints an LR test of $\alpha = 0$ ($\bar\chi^2 = 2.7 \times 10^{-3}$, $p = 0.479$); NB1 behaves the same. `glm.nb` returns $\theta = 33{,}184$ with "iteration limit reached" [beh: under]. **The NB2 profile rises toward the Poisson $\ell$ as $\ln\alpha \to -\infty$:** $-272$, $-40.2$, $-1.99$, $-0.036$ at $\ln\alpha = -1, -3, -6, -10$ [beh: under, NB2 profile].<br>**The naive form of $\ell$ loses precision there:** at $\ln\alpha = -20$ it gives $+6.7 \times 10^{-4}$ above the Poisson $\ell$, which is impossible; the stable form gives $-1.7 \times 10^{-6}$ [beh: under, NB2 profile, naive and stable]. **Stata shows the same artifact:** its fit ends $1.3 \times 10^{-3}$ above the Poisson $\ell$, and that is its positive LR statistic [st: nb2_under_tight, ll; p_under, ll].<br>On binary or {0, 1, 2} outcomes `nbreg` reaches $\alpha$ of $5.7 \times 10^{-10}$ and $4.6 \times 10^{-19}$ with "Prob >= chibar2 = 1.000"; the second also prints "convergence not achieved" and still returns rc 0 [beh: bin, y012].<br>On Poisson data the MLE is interior: $\ln\alpha = -4.476$ (SE 1.21), LR 0.731, $p = 0.196$, the same in Stata and R [beh: nb2_on_pois] |
| CD10 | **Marginal effects at the means with an exposure** | **Follow Stata:** the covariates at their means, **each row's exposure kept and averaged**, so the MEM of $x_j$ is $\hat\beta_j\exp(\bar x'\hat\beta)\,\bar e$. The footnote says so | Stata's `margins, dydx(*) atmeans` matches this within $4.5 \times 10^{-10}$, while the exposure at its mean log is off by 0.066 [beh: pois_oim_m_mem, formula]. `r(at)` lists only x1, x2 and the f1 indicators [beh: pois_oim_m_mem, Stata r(at)] |
| CD11 | **Analysis and estimator names** | `countreg`, "Count Regression (Poisson/Negative Binomial)", `countreg_fit()`; check CRAN for a clash in C1. **C1:** the CRAN check could not run (R's connection to CRAN timed out on 2026-11-04 from this machine) and moves to C4. The single analysis meets the jamovi limit of C1-Q1. **C4, the CRAN check** (2026-11-04; not exactly reproducible, since it reads the live databases): no CRAN package is named after either analysis or `raidermetrics` (`available.packages()` from cloud.r-project.org, 25,580 packages, and from the Posit mirror, 25,572; case-insensitive). For exported functions, R-universe's search found one clash for the Poisson analysis's first name, which led to its rename (the note below), and none for `nbreg()`. **The new name, checked 2026-11-04:** no CRAN package exports a function `poissonreg()` (R-universe, `exports:poissonreg`: no result). The tidymodels package **poissonreg 1.0.2** (2026-04-20) shares the name but exports only `tidy()`: `poisson_reg()` is exported by **parsnip 1.6.1** (2026-09-27), which poissonreg lists under Depends, so `library(poissonreg)` attaches it (both read in the CRAN tarballs' `NAMESPACE` and `DESCRIPTION`). A package name does not mask a function, so `raidermetrics::poissonreg()` and `library(poissonreg)` coexist. mixpoissonreg 1.0.0 exports `mixpoissonreg()`, a different name | As for fractional regression (FRACTIONAL_SPEC recommendation 4) |
| CD12 | **"Log pseudolikelihood" under robust SEs without weights** | **CONVENTIONS 5 kept** ("Log likelihood" unless weights are set); the difference from Stata goes in the README | Stata labels `poisson, vce(robust)` and `nbreg, vce(robust)` "log pseudolikelihood" without weights [beh: pois_rob, nb2_rob, Stata]. The number is the same either way [cmp: pois_oim, ll] |

### Settled in C1 (owner, 2026-11-04)

**C1-Q1. One default standard error per model in one analysis: jamovi cannot express it.** CD2 makes model-based SEs the default for negative binomial and CD3 makes robust SEs the default for Poisson, while CD11 puts both models in one analysis with one `seType` option. **In the installed compiler a `List` option's `default` is a single string** (`jamovi-compiler/schemas/optionschemas.yaml` in jmvtools: `List`, `default: type: string`, with `additionalProperties: false`; read 2026-11-04), so the default cannot depend on the model. The options:

| | Design | For | Against |
|---|---|---|---|
| **A (recommended)** | **Two analyses sharing one estimator:** "Poisson Regression" (`poissonreg`, robust default) and "Negative Binomial Regression" (`nbreg`, model-based default), both calling `countreg_fit()` | Each default is the settled one, with no JavaScript. Each panel shows only its model's options (the goodness-of-fit table for Poisson; the dispersion and the LR test of $\alpha$ for NB2), so no `enable:` rules. It mirrors Stata (`poisson`, `nbreg`), and phase 2 fits in place: zero-inflated Poisson in the first, zero-inflated NB2 in the second (Stata's `zip`, `zinb`) | Two sets of YAML files and two UI-suite files; the estimator, the layer helpers and most of the results definitions are shared. Comparing Poisson with NB2 takes two analyses, as it takes two commands in Stata |
| B | One analysis, robust the default for both models | One analysis, as CD11 settled | Contradicts CD2; under CD4 the LR test of $\alpha$ would be hidden in NB2's default output |
| C | One analysis, with a second JavaScript file that sets `seType` when the model changes | Both defaults, one analysis | CLAUDE.md allows JavaScript only in `ordreg.js`; the event would also overwrite a student's own SE choice whenever they switch models, and the UI suite would have to guard it |

**Settled: A** (owner, 2026-11-04): two analyses, "Poisson Regression" (`poissonreg`) and "Negative Binomial Regression" (`nbreg`), on one estimator, `countreg_fit()`, as this specification is written. CD11's single analysis `countreg` is replaced by these two; the estimator keeps the name `countreg_fit()`.

**C1 design choices, approved as proposed** (owner, 2026-11-04; Section 3 gives each in place):
- **D1.** IRRs on by default, the usual reading of a count model's coefficients (fractional regression's odds ratios are off by default).
- **D2.** An Outcome Summary table, on by default: N, zeros, mean, variance, variance/mean, maximum.
- **D3.** Poisson's Goodness of Fit table (deviance and Pearson), on by default; hidden under weights (CD4).
- **D4.** NB2's dispersion ($\ln\alpha$ and $\alpha$) and its LR test of $\alpha = 0$ in two small tables of their own, not in the coefficient table, as Stata sets `/lnalpha` and `alpha` apart.
- **D5.** The coefficient table has an Equation column from 0.7, hidden while there is one equation, so phase 2 adds the inflation rows without changing the table.
- **D6.** The R equivalent block (CONVENTIONS 6.4) in base R only, as fractional regression's: `glm()` with the sandwich by hand for Poisson, and a short hand-written NB2 Newton loop with the analytic derivatives of Section 1, not `glm.nb`, whose variance differs (CD2).
- **D7.** The $\alpha$ boundary (CD9) detected by the estimator, the rule fixed in C3 and tested on the boundary cases of Section 4.

**Rename (owner, 2026-11-04, after C4):** the Poisson analysis, first named `poisreg`, is `poissonreg`, because Epi 2.66 on CRAN exports `poisreg()` (a `glm()` family) and the module avoids any overlap with a CRAN function name.

### Conventions and exceptions

This analysis follows `CONVENTIONS.md`: inference and convergence CONVENTIONS 3, data handling 4, messages 5, bridges 6, validation 7 and shared building blocks 8. Exceptions and additions, settled with CD1 to CD12 (2026-11-04):
1. **Robust SEs are the Poisson default** (CD3; CONVENTIONS 3 has model-based). Reason: Poisson regression is a quasi-ML estimator of an exponential mean, and only the robust and clustered variances are valid when the variance is not the mean.
2. **The LR test of $\alpha = 0$ uses the boundary distribution $\bar\chi^2_{01}$** (CD4), an addition: CONVENTIONS 3 does not cover tests on the boundary.
3. **Non-integer outcomes are accepted by Poisson** (CD8), with a Notice, because the quasi-ML estimator is defined for any $y \ge 0$; negative binomial rejects them (CONVENTIONS 4).
4. **Departures from Stata,** each recorded in the README's known behaviors (C7) and in the message the user sees (CONVENTIONS 2.3): existence is checked (CD6), where `poisson` and `nbreg` report converged fits or fail on identified data; NB2's maximum at $\alpha = 0$ is reported as the Poisson fit (CD9), where `nbreg` reports non-convergence and a spurious LR statistic; "Log likelihood" under robust SEs without weights (CD12).

---

## 1. The models

$y_i \in \{0, 1, 2, \dots\}$ is row $i$'s count. $x_i$ holds the $k$ columns of the design: the intercept first, then the covariates and the factors' treatment indicators. $o_i$ is the offset, $o_i = \ln e_i$ for an exposure $e_i > 0$. Then $\eta_i = x_i'\beta + o_i$ and $\mu_i = \exp(\eta_i)$. $w_i > 0$ are probability weights (1 without weights), $n$ is the number of rows and $G$ the number of clusters.

### Poisson

$$\ell(\beta) = \sum_i w_i\{y_i\eta_i - \mu_i - \ln y_i!\}.$$

- **Score:** $s_i = w_i(y_i - \mu_i)x_i$.
- **Observed information:** $H = \sum_i w_i\mu_i x_ix_i'$. It equals the expected information because the log link is canonical.
  - $H^{-1}$ at the estimate reproduces Stata's OIM variance within $2.9 \times 10^{-13}$ [cmp: pois_oim, V (H^-1 at the estimate)].
  - R's `vcov(glm)` reproduces it only within $6.3 \times 10^{-9}$ [cmp: pois_oim, V], because `glm.fit` takes the working weights from its last iteration's starting point, before the final update.
- **Quasi-ML** (Gourieroux, Monfort and Trognon 1984): the score is linear in $y_i$, so $\hat\beta$ is consistent whenever $E(y \mid x) = \mu$, whatever the distribution of $y$, a non-integer $y \ge 0$ included. The model-based variance $H^{-1}$ needs $\operatorname{Var}(y \mid x) = \mu$ in addition.
- **Concavity:** each term's second derivative in $\eta$ is $-\mu_i < 0$, so $\ell$ is concave, and strictly concave when $X$ has full column rank. The maximum is unique when it exists.

### Negative binomial 2 (NB2, `nbreg`'s default)

$\operatorname{Var}(y \mid x) = \mu + \alpha\mu^2$: a Poisson mixed over a gamma with mean 1 and variance $\alpha$. With $m = 1/\alpha$, Stata estimates $a = \ln\alpha$:

$$\ell_i = w_i\{\ln\Gamma(y_i + m) - \ln\Gamma(m) - \ln y_i! - m\ln(1 + \alpha\mu_i) + y_i\ln(\alpha\mu_i) - y_i\ln(1 + \alpha\mu_i)\}.$$

- **The stable form** (CD9). Since $\ln\Gamma(y + m) - \ln\Gamma(m) + y\ln\alpha = \sum_{j=0}^{y-1}\ln(1 + j\alpha)$,
$$\ell_i = w_i\Big\{\sum_{j=0}^{y_i - 1}\operatorname{log1p}(j\alpha) + y_i\ln\mu_i - \ln y_i! - (m + y_i)\operatorname{log1p}(\alpha\mu_i)\Big\}.$$
  This form has no difference of two log-gamma values of size $m\ln m$. It agrees with the naive form within $4.5 \times 10^{-13}$ at $\alpha = 0.93$ [beh: nb2_oim, stable vs naive ll]. At $\alpha = e^{-20}$ the naive form errs by $6.7 \times 10^{-4}$ [beh: under, NB2 profile, naive and stable]. **The switch, fixed in C3:** the package uses these sums whenever every $y$ is a whole number and max $y$ is between 1 and $10^5$, whatever $\alpha$, and the large-count form (Section 4, "Notes on references") otherwise. The validation library and `cntml` use the sums only below $\alpha = 10^{-4}$, the rule the references were computed with. Near $\alpha = 10^{-4}$ to $10^{-3}$ that rule leaves $\ell$ good to only about $10^{-9}$ (Section 4, "C3 result").
- **Scores:**
  - $\partial\ell_i/\partial\eta_i = w_i(y_i - \mu_i)/(1 + \alpha\mu_i)$;
  - $\partial\ell_i/\partial a = w_i[\{\ln(1 + \alpha\mu_i) - \psi(y_i + m) + \psi(m)\}/\alpha + (y_i - \mu_i)/(1 + \alpha\mu_i)]$.
  - Both agree with numerical derivatives within $7.0 \times 10^{-9}$ [beh: nb2_score_check].
- **Information:**
  - the $\beta$ block of the observed information is $\sum_i w_i\mu_i(1 + \alpha y_i)/(1 + \alpha\mu_i)^2\,x_ix_i'$, and of the expected information $\sum_i w_i\mu_i/(1 + \alpha\mu_i)\,x_ix_i'$;
  - the expected cross terms between $\beta$ and $a$ are zero, but the observed ones are not;
  - `MASS::glm.nb` reports the inverse of the expected $\beta$ block at fixed $\theta = 1/\alpha$ (CD2).
- **The analytic observed information** (C1), per row and before the weight, in the stable forms $\psi(y + m) - \psi(m) = \sum_{j<y}1/(m + j)$ and $\psi'(y + m) - \psi'(m) = -\sum_{j<y}1/(m + j)^2$:
  - $\partial^2\ell_i/\partial\eta^2 = -\mu(1 + \alpha y)/(1 + \alpha\mu)^2$;
  - $\partial^2\ell_i/\partial\eta\,\partial a = -(y - \mu)\alpha\mu/(1 + \alpha\mu)^2$;
  - $\partial^2\ell_i/\partial a^2 = \mu/(1 + \alpha\mu) + m^2\{\psi'(y + m) - \psi'(m)\} - L/\alpha - (y - \mu)\alpha\mu/(1 + \alpha\mu)^2$, with $L = \ln(1 + \alpha\mu) - \{\psi(y + m) - \psi(m)\}$.
  - Checked against numerical derivatives on C0's data at $\ln\alpha = -0.075$ (the estimate), $-1$, $-10$ and $-25$: the score within $8.4 \times 10^{-8}$ and the information within $4.2 \times 10^{-8}$, numDeriv's own accuracy. Newton with them converges in 9 steps to $\ln\hat\alpha = -0.0751527525$ and $\ell = -3384.4025289468$, max $|g|$ $3.2 \times 10^{-14}$ [c1: c1_nb2_hessian.csv].
- **For fixed $\alpha$, $\ell$ is concave in $\beta$:** the weight $\mu(1 + \alpha y)/(1 + \alpha\mu)^2 > 0$. It is not jointly concave in $(\beta, a)$ in general.
- **Quasi-ML in $\beta$:** for fixed $\alpha$ the $\beta$ score is linear in $y$. So $\hat\beta$ is consistent when only the mean is correct, with $\hat\alpha$ converging to a pseudo-true value (inferred from the score; not tested in C0).
- **$\Pr(y = k)$** $= \frac{\Gamma(k + m)}{\Gamma(m)\,k!}(1 + \alpha\mu)^{-m}\left(\frac{\alpha\mu}{1 + \alpha\mu}\right)^k$, so $\Pr(y = 0) = (1 + \alpha\mu)^{-1/\alpha}$.
- **The boundary:** $\alpha = 0$ is Poisson, at the edge of the parameter space ($a \to -\infty$; CD9).
- **Convergence of the references:**
  - the hand-written NB2 reaches a gradient of $3.2 \times 10^{-13}$ [beh: nb2_oim, hand NB2];
  - **Stata's `nbreg` at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)` stops $1.6 \times 10^{-8}$ (relative) short in $\ln\alpha$**, and $3.3 \times 10^{-8}$ short at its default tolerances [cmp: nb2_oim, b (hand); nb2_default];
  - `glm.nb` is off by $1.6 \times 10^{-8}$ (at `epsilon = 1e-14`) and $2.2 \times 10^{-8}$ (default) [cmp: nb2_oim, b (glm.nb …)];
  - all are inside the decision rule (1e-6), but C2's Stata references should be polished by Newton steps, as script 22 did for `gologit2`.
- Stata's `glm, family(nbinomial ml)` matches within $9.3 \times 10^{-11}$, with "Negative binomial parameter estimated via ML and treated as fixed once" [cmp: glm_nbml; beh: glm_nbml].

### Negative binomial 1 (NB1, `nbreg, dispersion(constant)`)

$\operatorname{Var}(y \mid x) = \mu(1 + \delta)$, from $y \sim \text{NB}(r = \mu/\delta,\ p = 1/(1 + \delta))$, with $d = \ln\delta$ estimated:

$$\ell_i = w_i\{\ln\Gamma(y_i + r_i) - \ln\Gamma(r_i) - \ln y_i! - r_i\ln(1 + \delta) + y_i\ln\delta - y_i\ln(1 + \delta)\}, \quad r_i = \mu_i/\delta.$$

- **Scores:**
  - $\partial\ell_i/\partial\eta_i = w_ir_i\{\psi(y_i + r_i) - \psi(r_i) - \ln(1 + \delta)\}$;
  - $\partial\ell_i/\partial d = w_i[-r_i\{\psi(y_i + r_i) - \psi(r_i)\} + r_i\ln(1 + \delta) + (y_i - \mu_i)/(1 + \delta)]$;
  - both agree with numerical derivatives within $1.2 \times 10^{-8}$ [beh: nb1_score_check].
- **The $\beta$ score is not linear in $y$** (through $\psi(y + r)$), so NB1 is not consistent for $\beta$ when only the mean is correct (inferred; not tested in C0).
- Fitted by hand-written Newton steps: $\hat\delta = 1.5916$; LR of $\delta = 0$, 1,030.64. Everything matches `nbreg, dispersion(constant)`: b $8.8 \times 10^{-13}$, $\hat V$ $3.2 \times 10^{-9}$, $\ell$ $1.3 \times 10^{-16}$, robust $\hat V$ $7.9 \times 10^{-9}$ [cmp: nb1_oim, nb1_rob].

### Variances

| Type | Formula | Stata | Reproduced (C0) |
|---|---|---|---|
| Model-based (OIM) | $H^{-1}$, $H$ the observed information of all parameters ($\beta$, and $a$ or $d$) | default | Poisson $2.9 \times 10^{-13}$; NB2 joint $4.0 \times 10^{-8}$ [cmp: pois_oim, nb2_oim] |
| Robust | $\frac{n}{n-1}H^{-1}\left(\sum_i s_is_i'\right)H^{-1}$, over all parameters | `vce(robust)` | Stata's own Mata recomputation $4.8 \times 10^{-17}$ [beh: pois_cl, Stata Mata check]; R `sandwich()` $\times\,n/(n-1)$ $8.3 \times 10^{-9}$; NB2 joint by hand $5.6 \times 10^{-9}$ [cmp: pois_rob, nb2_rob] |
| Clustered | $\frac{G}{G-1}H^{-1}\left(\sum_g S_gS_g'\right)H^{-1}$, $S_g = \sum_{i \in g}s_i$ | `vce(cluster g)` | Mata $3.8 \times 10^{-17}$; `vcovCL()` at its defaults $8.0 \times 10^{-9}$; NB2 joint $3.4 \times 10^{-9}$ [cmp: pois_cl, nb2_cl] |

- **R gotchas:**
  - `vcovHC(type = "HC1")` uses $n/(n-k)$ and differs from Stata by 0.10% [beh: pois_rob, vcovHC HC1];
  - **`sandwich()` and `vcovCL()` on a `glm.nb` fit treat $\theta$ as known**, so they miss $\ln\alpha$'s row and column and differ from Stata's joint robust and clustered SEs by up to 3.5% and 4.0% [beh: nb2_rob, nb2_cl].
- **Weighted:** Poisson with probability weights, b within $9.4 \times 10^{-15}$, robust $\hat V$ $8.7 \times 10^{-9}$, clustered $4.4 \times 10^{-8}$; weighted NB2 by hand, b $1.1 \times 10^{-14}$, $\hat V$ $3.1 \times 10^{-9}$. `glm.nb(weights = w)` gives the same point estimates ($6.5 \times 10^{-13}$) [cmp: pois_pw, nb2_pw].

### Incidence-rate ratios

$\exp(\hat\beta_j)$, SE $\exp(\hat\beta_j)\,\text{se}_j$, CI transformed; $z$ and $p$ are the coefficient's. It is the factor by which a one-unit increase in $x_j$ multiplies the expected count, per unit of exposure when one is set. `poisson, irr` reproduced within $1.8 \times 10^{-15}$ (IRR) and $2.6 \times 10^{-15}$ (SE) [cmp: pois_irr].

### Marginal effects and predictions

All on $E(y \mid x) = \mu$, exposure included; Stata's `predict, n` and `margins`' default.
- **AMEs:**
  - for a covariate, $\hat\beta_j\bar\mu$, $\bar\mu = \frac1W\sum_iw_i\mu_i$, with Jacobian $\frac1W\sum_iw_i\mu_i(e_j + \hat\beta_jx_i)$;
  - for a factor level, the average discrete change from the reference level.
  - Reproduced within $4.2 \times 10^{-15}$, their $\hat V$ $1.1 \times 10^{-14}$ (model-based) and $1.1 \times 10^{-8}$ (robust). For NB2, $3.8 \times 10^{-10}$ and $2.1 \times 10^{-9}$, from `margins`' numerical derivatives [cmp: pois_oim_m_ame, pois_rob_m_ame, nb2_oim_m_ame].
  - `predict(ir)` (the rate without exposure) and its AMEs: $3.8 \times 10^{-15}$ [cmp: pois_oim_m_ame_ir].
- **MEMs:** CD10.
- **Predictive margins** by level: $2.0 \times 10^{-15}$ [cmp: pois_oim_m_pm_f1].
- **$\Pr(y = k)$:** CD5.

### Existence of the MLE (C0 c)

**The literature:**
- Santos Silva, J. M. C. and Tenreyro, S. (2010), "On the existence of the maximum likelihood estimates in Poisson regression", *Economics Letters* 107(2), 310–312, doi:10.1016/j.econlet.2010.02.020 (as cited in FRACTIONAL_SPEC Section 1, where the condition commonly attributed to it is derived; the paper itself was not reread).
- Correia, S., Guimarães, P. and Zylkin, T., "Verifying the existence of maximum likelihood estimates for generalized linear models", arXiv:1903.01633 (v7, September 2025; the abstract read at arXiv on 2026-11-04). It extends the problem to GLMs generally and gives methods to check the conditions. Its procedures were not reread for C0.

**The condition** (FRACTIONAL_SPEC Section 1, "The derivation", step 5, with no rows at 1 and the rows with $y > 0$ in the part of the interior rows). Write $X_+$ for the design's rows with $y > 0$ and $X_0$ for those with $y = 0$. **The Poisson MLE fails to exist if and only if some $d \ne 0$ has $X_+d = 0$ and $X_0d \le 0$** ($X$ of full column rank).
- **The same condition holds for NB2 and NB1 at any fixed dispersion** (derivation, checked against the cases below). Along $\beta + td$:
  - a zero row's term, $-m\ln(1 + \alpha\mu)$ (NB1: $-r\ln(1 + \delta)$, with $r$ proportional to $\mu$), rises toward 0 as its $\eta \to -\infty$;
  - a positive row's term tends to $-\infty$ as its $\eta \to \pm\infty$: as $y\eta$ at $-\infty$, and through $(y + m)\ln(1 + \alpha\mu)$ at $+\infty$ (NB1: through $\ln\Gamma(y + r) - \ln\Gamma(r) - r\ln(1 + \delta)$).
  - So the supremum over $\beta$ is approached along the same directions for every dispersion, and is not attained.
- **The rank shortcut:** when $X_+$ has full column rank, the MLE exists.

**The cases** (Stata at its defaults and at the 1e-14 tolerances; R `glm(poisson)` at its defaults and at `epsilon = 1e-14`, and `glm.nb` at its defaults; the exact classification by LP, `lpSolve`, scratch only) [beh: <case>, every tool]:

| Case | Construction | LP | rank $X_+$/k | Null-space check | `poisson` default / 1e-14 | `nbreg` | `glm` default / 1e-14; `glm.nb` | Prototype rule | min rel. info (C2c) / $\kappa$ at 1e-14 |
|---|---|---|---|---|---|---|---|---|---|
| f_zero | a level (4) of 40 rows, all 0 | infinite | 5/6 | dim 1: infinite | "converged", 8 it., max $\lvert b\rvert$ 17.4 / 23 it., 36.6, **rank $\hat V$ 1**; no message | converged, 20.8 / 137 it., 36.1, rank 1; no message | converged, **no warning**, 15.3 / 29.3; `glm.nb` 22.3, no warning | R1 omits level 4 | $2.3 \times 10^{-13}$ / $1.1 \times 10^{-15}$ |
| f_two | levels 4 and 5, 40 zero rows each | infinite | 5/7 | dim 2 | converged, 16.3, no message | converged, 19.1 | 16.3 / 30.3, no warning; 23.3 | R1 omits both | $8.2 \times 10^{-14}$ / $3.2 \times 10^{-15}$ |
| f_rare | f_zero plus one row with $y > 0$ at level 4 | **finite** | 6/6 | dim 0 | 3.198 = R | 3.195 = R | 3.198; 3.195 | fitted | 0.049 / 5,160 |
| x_zint | $e^{x_2}$ on the rows at 0, 0 elsewhere | infinite | 5/6 | dim 1: infinite (808 rows one way) | "converged", 16 it., **750** / 31 it., **1,660, rank 1**; no message | **"convergence not achieved", r(430)**, 300 it. (24 s) | **"did not converge"** + "fitted rates numerically 0" / converged, 1,131, "fitted rates"; `glm.nb` 834, both warnings | R2 rejects | $6.2 \times 10^{-18}$ / $6.1 \times 10^{-16}$ |
| x_zpos | 0 on the rows at 0, $e^{x_1}$ elsewhere | **finite** | 6/6 | dim 0 | 0.555 = R | 0.572 = R | 0.555; `glm.nb` 0.572 with **"did not converge", "alternation limit reached"** | fitted | 1.79 / 711 |
| x_two | 0 on the rows with $y > 0$, $x_2$ (both signs) on the zeros | **finite** | 5/6 | dim 1: **finite** (399 rows one way, 409 the other) | 0.576 = R | 0.595 = R | 0.576; 0.595 | fitted (R2 passes) | 1.27 / 34 |
| comb | $x_a - x_b = e^{x_2}$ on the zeros, 0 elsewhere | infinite | 5/6 | dim 1: infinite | **r(430)**, 300 it., $\ell$ $-2718.0187$ (R: $-2718.0101$) | r(430), 300 it. | did not converge / 1,112, "fitted rates"; `glm.nb` 834 | null-space check rejects | 0.159 / $9.4 \times 10^{15}$ |
| comb1 | comb with one row with $y > 0$ at 0.5 | **finite** | 6/6 | dim 0 | 34.28 = R | **r(430), 300 it., stuck at $\ell$ $-2564.81$** | 34.28, "fitted rates"; **`glm.nb` stops: "no valid set of coefficients has been found"** | fitted | 0.159 / $3.5 \times 10^{5}$ |
| nc1 | row 1 repeated with $x_1 = -2000$, $y = 0$ | **finite** | 5/5 | dim 0 | 0.614 = R | **r(430), 300 it., $\ell$ $-3389.48$; the maximum is $-3384.40$** | 0.614, "fitted rates"; `glm.nb` reaches $-3384.40$ | fitted | 0.0011 / 32 |
| nc2 | the same with $x_1 = +2000$ ($e^{x'b}$ overflows at the start) | **finite** | 5/5 | dim 0 | 0.618 = R | 0.567 = R | 0.618; 0.567 | fitted | 0.89 / 11,200 |

**What C0 shows:**
- **Stata has no existence check,** in `poisson` or in `nbreg`.
  - For a factor level all at 0 it reports "converged" with no message, as `fracreg` and `mlogit` do, and the coefficient grows with the tolerance.
  - For a covariate it reports "converged" (`poisson`) with a coefficient of 750, or fails with r(430) (`nbreg`).
  - **`nbreg` also fails on two identified cases,** comb1 and nc1 (r(430), with an $\ell$ short of the maximum), so a C2 edge reference for NB must come from R or from an `ml` evaluator, as FD3 decided for fractional regression.
  - `glm` (IRLS) on f_zero, x_zint and comb: "converged" with no message, max $\lvert b\rvert$ 15.9, 912.9 and 913.2 [beh: glm_f_zero, glm_x_zint, glm_comb, Stata].
- **R gives no reliable signal either.** "fitted rates numerically 0 occurred" appears on finite fits (comb1, nc1) and is missing on infinite ones (f_zero, f_two). `glm.nb` fails outright on the finite comb1.
- **The binary analysis's C1** (a fitted value numerically at its bound, here $\mu_i < 2^{-53}$ for a row at 0) **is not usable for counts.** Computed from the linear predictor (`fitted()` is clamped at `.Machine$double.eps` by `poisson()$linkinv`, which would hide it):
  - it flags 801 rows of x_zint and comb, but also **385 rows of the finite comb1 and 1 row of nc1**;
  - it flags **none** of the infinite f_zero and f_two, whose fitted values at the zeros stop near $10^{-13}$ when the fit converges [beh: <case>, glm poisson 1e-14, C1 rows].
- **The after-fit diagnostics separate the classes, with one exception.**
  - C2c (min relative information) is below $2.3 \times 10^{-13}$ in every infinite case but comb and at least 0.0011 in every finite case.
  - comb's is 0.159, the same as the finite comb1's: the direction mixes two columns.
  - $\kappa$ of the information is at least $1.1 \times 10^{15}$ in every infinite case at 1e-14 ($9.3 \times 10^{8}$ at the defaults) and at most $3.5 \times 10^{5}$ in every finite case. So **C2b decides comb**, as it did in fractional regression.
- **The rank of $X_+$ alone is not enough:** x_two has a rank-deficient $X_+$ (5/6) and a finite estimate. **The null-space check decides it exactly:** with one free direction $v$, the 808 zero rows split 399/409 in sign along $v$.
- **Dropping only the factor level's rows** gives the finite fit Stata and R agree on, within $7.9 \times 10^{-16}$ [cmp: p_f_zero_drop].

**The rule** (CD6, settled 2026-11-04), for Poisson and NB alike:
0. **The rank shortcut:** when $X_+$ (after collinear columns are omitted on all rows) has full column rank, no check runs.
1. **Before fitting, factor levels:** a level whose rows are all at 0 is omitted with its rows, with the WARNING `level_predicts_perfectly` naming the factor, the level and the number of rows dropped (the owner's addition; Section 3, "Rejections and Notices"), repeated until nothing changes. A reference level in this position is handled by `reference_changed`.
2. **Before fitting, the null space of $X_+$:**
   - when it has dimension 1, spanned by $v$, the model is **rejected** when $X_0v$ is one-signed and not all zero, with a message naming the columns in $v$'s support: `separation_split` for a single covariate, `separation_combination` otherwise;
   - dimension 1 covers every single covariate and every single combination; C0 found it exact on f_zero, x_zint, comb and x_two.
3. **After fitting, when the null space still has dimension 2 or more** after step 1: C2b or C2c, unchanged from `ml_combination_check()` and `ordreg_c2c()`, **without C1**. The margins, from the table: C2c below $2.3 \times 10^{-13}$ against at least $1.1 \times 10^{-3}$; $\kappa$ at least $1.1 \times 10^{15}$ against at most $3.5 \times 10^{5}$. C3 recalibrates with the package's code.
4. **The negative controls,** none of which may be rejected: f_rare, x_zpos, x_two, comb1, nc1 and nc2.

Not recommended: dropping the separated rows of a covariate split and refitting, which is what Correia, Guimarães and Zylkin's `ppmlhdfe` is known for (not reread for C0). It changes the estimation sample without the student choosing it. Step 1 does exactly this, but only for a factor level, where the omitted rows are visible in the factor's table.

### Data handling and edge cases (C0 d)

- **The outcome:** CD8.
- **Exposure and offset:** CD7.
- **Collinearity:**
  - Stata omits the later term ("note: x3 omitted because of collinearity", `o.x3` in `e(b)`) [beh: collin, Stata].
  - **R's `glm` at `epsilon = 1e-14` does not detect it:** `glm.fit` passes `min(1e-07, control$epsilon/1000)` to its QR as the rank tolerance (read in `stats::glm.fit`, R 4.5.3), here $10^{-17}$, so $x_3 = 2x_1 - x_2$ is kept, the fit "did not converge", and max $\lvert b\rvert$ is $3.4 \times 10^{12}$ [beh: collin, glm poisson].
  - At its defaults (`epsilon = 1e-8`, tolerance $10^{-11}$) `glm.nb` drops $x_3$ as Stata does [beh: collin, glm.nb].
  - **C2's R references must find collinear columns before fitting at tight tolerances** (as `collinear_columns()` does in the package).
- **Very large counts:**
  - `y_nb2` + $10^9$: Stata's `poisson` ends r(430) after 300 iterations, though its $\ell$ ($-1.36 \times 10^{11}$) equals R's converged fit [beh: big].
  - `y_nb2` × $10^6$: `poisson` is fine. `nbreg` ends r(430) yet at the maximum: the hand-written NB2 converges to the same $\ell = -21{,}795.5732$ ($\ln\alpha = 2.569$). **`glm.nb` fails:** $\theta = 2.8 \times 10^9$, $\ell = -2.48 \times 10^9$, with "NaNs produced" and "alternation limit reached" [beh: huge].
- **A regressor × 1000:** fine in both [beh: x1k].
- **Overflow of $\exp(x'b)$** (nc2, a row at $x_1 = 2000$): both reach the maximum (table above).
- **Clustering:** the $G/(G-1)$ multiplier on the joint score, as in the table of variances. With 40 clusters, NB2's clustered SEs are 0.79 to 1.38 times its model-based ones.
- **Probability weights:** the pseudolikelihood. Model-based SEs are rejected (CONVENTIONS 4), and CD4 decides what is hidden.

### Fit statistics and tests (C0 e)

| Statistic | Poisson (`y_nb2`) | NB2 | Reproduced | Valid under robust SEs | Under weights |
|---|---|---|---|---|---|
| $\ell$, $\ell_0$ (constant only, with the offset) | $-4100.72$, $-4893.76$ | $-3384.40$, $-3598.81$ (constant-only NB2, $\alpha$ re-estimated) | $2.2 \times 10^{-16}$, $1.9 \times 10^{-16}$; NB2 $1.3 \times 10^{-16}$ [cmp: pois_oim, nb2_cons] | yes (the same numbers) | pseudolikelihood |
| McFadden $R^2 = 1 - \ell/\ell_0$ | 0.1621 | 0.0596 | exact [cmp: pois_oim r2_p; nb2_oim r2_p] | yes | descriptive, with footnote |
| AIC, BIC | 8211.45, 8239.45 ($k$ = 5) | 6780.81, 6814.41 ($k$ = 6, $\alpha$ counted) | `AIC()`, `BIC()` on `glm` and `glm.nb` within $2.2 \times 10^{-16}$ [cmp: pois_oim, nb2_oim] | yes | hidden (Stata prints them, weights as frequencies) |
| Deviance, Pearson $\chi^2$ (df $n - k$) | 4970.63, 5581.78 (df 1,995; $p \approx 0$); Pearson/df 2.80 | — (`glm.nb`'s deviance at the fitted $\theta$: 2034.27) | `estat gof` within $9.1 \times 10^{-15}$ [cmp: pois_oim, gof …] | they test the Poisson variance, not the SEs | hidden (Stata reports the weighted deviance silently) |
| LR test of $\alpha = 0$, $\bar\chi^2_{01}$ | — | 1432.64, $p = \tfrac12 P(\chi^2_1 > 1432.64)$ | $1.9 \times 10^{-15}$ [cmp: nb2_oim, LR chibar2]; `lrtest nbreg poisson` refuses ("test involves different estimators", r(498)), and with `force` gives the same statistic with a naive df-1 $p$ [beh: lr_nb_pois, lr_nb_pois_force] | hidden (Stata hides it) | hidden |
| Model test | LR | LR | — | Wald | Wald |

On underdispersed data the deviance and Pearson statistics fall below their df: 1500.20 and 1263.12 on 1,995, Pearson/df 0.633 [beh: under, glm poisson; Stata p_under].

---

## 2. Relation to R defaults and to Stata (every R entry verified by running R in C0)

| Quantity | R default | Stata | Module |
|---|---|---|---|
| Poisson coefficients | `glm(family = poisson)` (needs a tight `epsilon` and its own collinearity check) | `poisson` | the same |
| Poisson model-based variance | `vcov(glm)`: last iteration's weights, $6.3 \times 10^{-9}$ off | OIM | $H^{-1}$ at the estimate |
| Robust | `sandwich()` × $n/(n-1)$; `vcovHC(type = "HC1")` is 0.10% off | `vce(robust)` | $n/(n-1)$ |
| Clustered | `vcovCL()` at its defaults ($G/(G-1)$) | `vce(cluster)` | $G/(G-1)$ |
| NB2 coefficients | `MASS::glm.nb` ($\theta = 1/\alpha$; $1.6 \times 10^{-8}$ off at `epsilon = 1e-14`) | `nbreg` | the joint MLE |
| NB2 variance | `vcov(glm.nb)`: the expected-information $\beta$ block at fixed $\theta$, up to 1.6% off | joint OIM in $(\beta, \ln\alpha)$ | joint OIM |
| NB2 robust/clustered | `sandwich`/`vcovCL` on `glm.nb` treat $\theta$ as known (3.5%, 4.0% off) | joint | joint |
| $\theta$'s SE | `glm.nb`'s `SE.theta`, $8.1 \times 10^{-5}$ off the delta method from Stata's $\ln\alpha$ [cmp: nb2_oim, SE theta] | SE of $\ln\alpha$, and of $\alpha$ by the delta method | $\ln\alpha$ and $\alpha$ |
| NB1 | none | `nbreg, dispersion(constant)` | not offered (CD1) |
| LR test of $\alpha$ | none built in; $2(\ell_{NB} - \ell_P)$ by hand | $\bar\chi^2_{01}$ in `nbreg`'s output | $\bar\chi^2_{01}$ |
| IRRs | `exp(coef())` | `irr` | the same |
| AMEs, MEMs, $\Pr(y = k)$ | by formula (`marginaleffects` not tried in C0) | `margins` | by formula |
| AIC | `AIC()` counts weights as frequencies, and $\theta$ for `glm.nb` | `estat ic` (the same, weights too) | hidden under weights |
| Non-integer $y$ | warnings from `dpois`/`dnbinom` in the AIC, fit kept | note, fit kept | Poisson: Notice; NB: rejected (CD8) |

---

## 3. Package structure

Design A of C1-Q1 (settled 2026-11-04): two analyses sharing one estimator.

| | Poisson Regression | Negative Binomial Regression |
|---|---|---|
| Analysis name, R function | `poissonreg`, `poissonreg()` | `nbreg`, `nbreg()` |
| Menu | Econometrics | Econometrics |
| Model | Poisson (quasi-ML) | NB2 (CD1) |
| `seType` order and default | `robust` (default), `cluster`, `oim` (CD3) | `oim` (default), `robust`, `cluster` (CD2) |
| Non-integer outcome | fitted, INFO Notice | rejected (CD8) |
| Model-specific tables | Goodness of Fit (D3) | Dispersion, Overdispersion Test (D4) |
| Phase 2 | zero-inflated Poisson | zero-inflated NB2 |

- **The estimator:** `countreg_fit(data, dep, covs = NULL, factors = NULL, exposure = NULL, offset = NULL, model = c("poisson", "nb2"), se_type = c("oim", "robust", "cluster"), cluster = NULL, weights = NULL, ci_width = 95, ...)`. It is exported, has no `jmvcore` dependency (hard rule 6), and returns codes and numbers in the shape of `fracreg_fit()`'s: the coefficients with their keys, the dispersion, the fit statistics and tests, the IRRs, the margins, the frequency table, the outcome summary, the notes (codes with their data) and the diagnostics. It lives in four files:
  - `R/countreg_fit.R`: the fit;
  - `R/countreg_ml.R`: the Poisson and NB2 log likelihoods, scores and observed informations, NB2 in the stable forms of Section 1, with the start (the Poisson fit, then $\ln\alpha$ from the method-of-moments value $\tilde\alpha = \sum_i w_i\{(y_i - \mu_i)^2 - y_i\}/\sum_i w_i\mu_i^2$, floored at $e^{-10}$);
  - `R/countreg_checks.R`: the outcome, exposure and existence rules, and the $\alpha$ boundary (D7);
  - `R/countreg_margins.R`: IRRs, AMEs, MEMs, predictive margins and the frequency table.
- **The jamovi layer:** `R/poissonreg.b.R` and `R/nbreg.b.R`, thin, over shared helpers in `R/countreg_layer.R` (tables, footnotes, Notices, syntax). `jamovi/poissonreg.{a,r,u}.yaml` and `jamovi/nbreg.{a,r,u}.yaml`, `compilerMode: tame`, version `0.7.0` (0.8.0 since zero inflation, Section 9), `weightsSupport: none`.
- **Reused** (CONVENTIONS 8): `prep_sample()`, `prep_subset()`, `prep_design()`, `collinear_columns()`, `ml_newton()`, `ml_combination_check()` (C2b only, without C1; Section 1, "Existence"), `mnreg_c2c()` for C2c, `binreg_equilibrate()`, `binreg_model_test()`, the weight handling, the Notice helper and `layer_sourcify_variables()`.

### Options (`poissonreg.a.yaml`, `nbreg.a.yaml`)

| Option | Type | Notes |
|---|---|---|
| `dep` | Variable | `permitted: [numeric]`, `suggested: [continuous]`, `default: null`. A Nominal or Ordinal integer variable is used by its codes, with the INFO Notice of fractional regression's D4 |
| `covs` | Variables | numeric, `default: null` |
| `factors` | Variables | factor, `default: null` |
| `exposure` | Variable | "Exposure", numeric, `default: null` (CD7) |
| `offset` | Variable | "Offset", numeric, `default: null` (CD7) |
| `seType` | List | per analysis, as in the table above, listed so that the order and the default agree; "Robust", "Clustered", "Model-based (OIM)" |
| `cluster` | Variable | `default: null` |
| `weights` | Variable | probability weights, `permitted: [numeric]`, `default: null` |
| `ci`, `ciWidth` | Bool, Number | "Confidence interval", "Confidence level"; true, 95 (50 to 99.9) |
| `irr` | Bool | "Incidence-rate ratios", default **true** (D1) |
| `outcomeSummary` | Bool | "Outcome summary", default true (D2) |
| `gof` | Bool | `poissonreg` only: "Goodness of fit (deviance and Pearson)", default true (D3) |
| `freqTable` | Bool | "Observed and predicted frequencies", default false (CD5) |
| `ame`, `mem`, `predMargins` | Bool | "Average marginal effects", "Marginal effects at the means", "Predictive margins by factor level"; true, false, false |


### User interface (`poissonreg.u.yaml`, `nbreg.u.yaml`, `compilerMode: tame`)

```
Poisson Regression                       Negative Binomial Regression
  -> Dependent Variable (a count)          (the same boxes)
  -> Covariates
  -> Factors
  -> Exposure (or Offset, not both)
  -> Offset (or Exposure, not both)
  -> Cluster Variable (Clustered SEs only)
  -> Probability Weights (Robust and Clustered SEs only)
  Standard Errors  (o) Robust ( ) Clustered ( ) Model-based (OIM)
                   [NB: (o) Model-based (OIM) ( ) Robust ( ) Clustered]
  [x] Confidence interval   Confidence level [95] %      enable: (ci)
  [x] Incidence-rate ratios
  [x] Outcome summary
  [x] Goodness of fit (deviance and Pearson)      [Poisson only]
  [ ] Observed and predicted frequencies
  > Marginal Effects (collapsed)
      [x] Average marginal effects
      [ ] Marginal effects at the means
      [ ] Predictive margins by factor level
```

The variable boxes carry labels instead of `enable:` rules, which have no effect on a `VariablesListBox` (CLAUDE.md); exposure and offset together are rejected (CD7). No JavaScript.

### Results (`poissonreg.r.yaml`, `nbreg.r.yaml`)

`clearWith` on every table: `dep`, `covs`, `factors`, `exposure`, `offset`, `seType`, `cluster`, `weights`, and `ciWidth` on the tables with intervals. **C4:** the Outcome Summary keeps `seType` and `cluster` (this draft had left them out), because with clustered SEs the rows with the cluster variable missing are dropped, so the sample depends on both; fractional regression's Outcome Summary lists them for the same reason. Not `ci`, `irr`, `outcomeSummary`, `gof`, `freqTable`, `ame`, `mem` or `predMargins`, which change only visibility. Footnotes are set in `.init()` unless marked *run*. `.init()` builds the rows from the factors' levels with zero rows (CLAUDE.md); the frequency table's rows depend on the data and are added in `.run()`.

1. **Model Fit:** N | Log likelihood | McFadden R² | AIC | BIC | χ² | df | p | Clusters (`seType:cluster`).
   - The fit-statistic label is "Log likelihood", or "Log pseudolikelihood" with weights (CONVENTIONS 5; CD12). The χ² column is titled "LR χ²" under model-based SEs and "Wald χ²" otherwise (CD4).
   - Under weights the AIC and BIC cells are blank, with the footnote "AIC and BIC are not shown with probability weights: they need a true likelihood." (CONVENTIONS 4).
   - Footnotes: the model test ("Likelihood-ratio test of the slopes against the model with the intercept only{, the same exposure| and the same offset}." or "Wald test of the slopes using the selected standard errors, χ² on the number of slopes."); "McFadden's pseudo R² = 1 - ll/ll0, where ll0 is the log likelihood of the model with the intercept only" (NB2: "…of the negative binomial model with the intercept only, its α estimated again"); "AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients{ and α}."; with weights, the pseudolikelihood note of CONVENTIONS 4; with clustered SEs, the few-clusters caution of fractional regression's D12; *run*, no predictors: "With no predictors there is no slope coefficient to test."
2. **Outcome Summary** (`outcomeSummary`; D2): N | Zeros | Zeros % | Mean | Variance | Variance/mean | Maximum | Count per unit of {e} (with an exposure: $\sum y/\sum e$). One row, "Rows used", and with weights a second, "Weighted" (N, Zeros and Maximum blank there; the row-label column shown only with weights).
   - **C4, transposed from this draft's Statistic | Value | Weighted:** the jamovi client gives a column one number of decimals, set by the column's smallest value (`Resources/client/assets/quill-*.js` in jamovi 2.7.41, read 2026-11-04; jmvcore's text output does the same), so a Value column holding N and the rate per month showed N as 2000.0000. One column per statistic gives each its own type and decimals.
   - Footnotes: the one below; with weights, "The Weighted row weights each row by {w} (probability weights); N, Zeros and Maximum are not weighted."; with an exposure, "Count per unit of {e}: the sum of the counts over the sum of {e}."
   - Footnote: "The rows used to fit the model. A variance much larger than the mean suggests overdispersion, but these are unconditional; {Poisson: the Goodness of Fit table | NB2: the test of α = 0} checks the variance given the predictors."
3. **Coefficients:** Equation (D5; hidden while there is one equation) | Term | Estimate | SE | z | p | CI.
   - Footnotes: the model, "E({dep} | predictors) = {e} × exp(xb)" with an exposure, "exp({o} + xb)" with an offset, "exp(xb)" otherwise; the SE footnote (below); *run*: "Reference level of {f}: {l}."; omitted rows, among them "Omitted: no row at this level has {dep} above 0, so its coefficient would be minus infinity. The level and its rows were left out."
4. **Dispersion** (NB2 only; D4): Parameter ("ln α", "α") | Estimate | SE | CI. No z or p, as in Stata.
   - Footnotes: "Var({dep} | predictors) = E + αE², with E the predicted mean; α = 0 is the Poisson model." and "α's standard error is by the delta method, and its interval is exp() of ln α's." At the boundary (CD9), *run*: the α row shows 0, the ln α row is blank, and "The likelihood is largest at α = 0, the Poisson model, so the estimates are the Poisson estimates."
5. **Overdispersion Test** (NB2 only; D4): Test ("Likelihood ratio, α = 0") | χ̄²(01) | p.
   - Footnote: "Compares this model with the Poisson model. Because α cannot be negative, the p-value is half the χ²(1) upper tail."
   - Under robust or clustered SEs or weights, the row is blank and *run* "Not shown with robust or clustered standard errors or with probability weights: the test assumes the negative binomial model holds exactly." (CD4).
   - At the boundary: χ̄² 0 and p 1.
6. **Goodness of Fit** (Poisson only, `gof`; D3): Statistic ("Deviance", "Pearson χ²") | Value | df | Value/df | p.
   - Footnote: "Tests of the Poisson assumption that the variance of {dep} given the predictors equals its mean, on N - k degrees of freedom. Value/df well above 1 indicates overdispersion; robust standard errors, the default, do not depend on that assumption."

     *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W6.
   - With weights the rows are blank: "Not shown with probability weights: the statistics need a true likelihood." (CD4).
7. **Incidence-Rate Ratios** (`irr`; D1): Term | IRR | SE | z | p | CI.
   - Footnotes: "Incidence-rate ratios, exp(coefficient): the factor by which a one-unit increase multiplies the expected count of {dep}{, per unit of {e}}." and "The intercept row is the expected count{ per unit of {e}| at {o} = 0} when every covariate is 0 and every factor is at its reference level."
8. **Average Marginal Effects** (`ame`), **Marginal Effects at the Means** (`mem`): Term | Effect | SE | z | p | CI, with no intercept row.
   - Footnotes: "Effects on the expected count of {dep}{, at each row's {e}}. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors."
   - MEMs add: "Evaluated at the means of the covariates and at the proportions of each factor level; {e} is kept at each row's value and averaged." (CD10).
9. **Predictive Margins** (`predMargins`): Factor | Level | Predicted count | SE | CI.
   - Footnote: "The average predicted count of {dep} with every row set to the given level."
10. **Observed and Predicted Frequencies** (`freqTable`; CD5): Count ("0", …, "K or more") | Observed N | Observed % | Predicted % (with weights "Weighted %" in place of Observed %).
    - Footnotes: "Rows 0 to K - 1 and a last row for K or more, where K is the smallest count with at most 5% of rows at or above it (at most the largest count, and at most 20)." and "Predicted %: the average over the rows of the model's probability of each count."
    - *run*, a non-integer outcome: the table is empty, with "Not shown: {dep} has values that are not whole numbers."

**SE footnotes** (tables 3, 7 to 9). With weights each ends "Estimates are weighted by {w} (probability weights)."

| SE type | Footnote |
|---|---|
| Robust | "Robust standard errors, with the small-sample adjustment n/(n - 1). They allow any variance of {dep} given the predictors, but assume that the observations are independent; for grouped observations choose Clustered. z tests and normal-based confidence intervals." |
| Clustered | "Cluster-robust standard errors by {c}, with the adjustment G/(G - 1). They allow any variance and any correlation within clusters, but assume that the clusters are independent. z tests and normal-based confidence intervals." |
| Model-based, Poisson | "Model-based standard errors, from the observed information. They assume that the variance of {dep} given the predictors equals its predicted mean. Counts often vary more than that, and then these standard errors are too small. Robust standard errors, the default, do not need the assumption. z tests and normal-based confidence intervals." |
| Model-based, NB2 | "Model-based standard errors, from the observed information of the coefficients and ln α together. They assume that the variance of {dep} given the predictors is E + αE², with E the predicted mean. z tests and normal-based confidence intervals." |

**Syntax mode:** the call always writes `seType`, as fractional regression's D8, because the two analyses' defaults differ from each other. For example:

```r
raidermetrics::poissonreg(
    data = data,
    dep = late_payments,
    covs = vars(x1, x2),
    factors = f1,
    exposure = months_observed,
    seType = "robust")
```

### Rejections and Notices

The wording follows CONVENTIONS 5. The estimator returns codes and data; the layer writes the text (hard rule 6). C4 fixes the final wording in the headless tests, as fractional regression's F4 did.

| Code | Kind | Draft message |
|---|---|---|
| `dep_negative` | Rejection | "{dep} is a count and cannot be negative, but {k} of its values are below 0 (the smallest is {min})." |
| `dep_all_zero` | Rejection | "{dep} is 0 in every row used, so the model cannot be estimated." |
| `dep_not_integer` | Rejection (NB2) | "Negative binomial regression needs a count, but {k} values of {dep} are not whole numbers (for example {v}). Poisson Regression can fit an outcome that is not a count." |
| `dep_not_integer` | INFO (Poisson) | "{k} values of {dep} are not whole numbers, so the model is fitted by Poisson pseudo-maximum likelihood. The coefficients are valid if the model for the mean is right, but the model-based standard errors, the likelihood-ratio tests, AIC, BIC and the goodness-of-fit tests assume counts. Use robust standard errors." (reworded in 1.1.0, INTERACTIONS_SPEC.md Section 5.2, OD-3; 1.0.0's: "… are not whole numbers. The estimates are still valid if the model for the mean is right; the model-based standard errors and the goodness-of-fit tests assume counts.") |
| `dep_not_numeric` | Rejection | "The dependent variable {dep} must be numeric: a count, 0, 1, 2, …" |
| `exposure_not_positive` | Rejection | "The exposure {e} must be greater than 0, but {k} rows have values at or below 0." |
| `exposure_and_offset` | Rejection | "Use an exposure or an offset, not both. An exposure e is the same as an offset of ln(e)." |
| `level_predicts_perfectly` | WARNING | "{f} = {l}: all {n} of its rows have {dep} = 0, so its coefficient would be minus infinity. The level and its {n} rows were left out." (one row: "…its only row has {dep} = 0 … The level and its row were left out.") (CD6) |
| `reference_changed` | INFO | the binary analysis's wording |
| `separation_split` | Rejection | "{x} predicts zeros of {dep} perfectly: every row with {dep} above 0 has {x} = {c0}, and all {n} rows with {x} {above|below} {c0} have {dep} = 0. Its coefficient would be infinite, so the model cannot be estimated. Remove {x} from the model." |
| `separation_combination` | Rejection | with names (null-space dimension 1): "A combination of {x1, x2, …} is the same for every row with {dep} above 0 and moves {n} rows with {dep} = 0 in one direction only, so the coefficients would be infinite. Remove one or more of these predictors."; after the fit (dimension 2 or more): "A combination of the predictors predicts some zeros of {dep} perfectly, so the coefficients would be infinite. Remove one or more of the predictors." |
| `alpha_boundary` | INFO (NB2) | "The data show no overdispersion: the negative binomial likelihood is largest at α = 0, the Poisson model, so the estimates are the Poisson estimates. Poisson Regression gives the same coefficients." |
| `ll0_unavailable` | Footnote (R3, N7) | "The likelihood-ratio test and the pseudo R² are not available: the model with the intercept only did not converge." The Poisson intercept-only fit is checked against its closed form, $\ln(\sum w y / \sum w\,\text{exposure})$ (also its start), and the zero-inflated fallback without inflation for convergence |
| `lr_alpha_unavailable` | Footnote (NB2; R3, N6) | "The likelihood-ratio test of α = 0 is not available: the Poisson fit did not converge, so the negative binomial fit was started from the method of moments." A fallback no known data reach: when the Poisson fit converges it is NB2's start, as before |
| `not_converged` | Rejection | fractional regression's wording, with "predict zeros perfectly" in place of "predict the outcome perfectly" |
| `weights_se_not_allowed` | Rejection | "Probability weights require Robust or Clustered standard errors." |
| The coded outcome, the unused cluster variable, `few_clusters` | INFO, INFO, WARNING | fractional regression's wording |
| Shared (`R/layer_common.R`) | | as fractional regression: `rows_dropped`, the weights Notices, `collinear_omitted`, `levels_absent`, `factor_single_level`, the data-level-weights pointer; `cov_not_numeric`, `non_finite` (offset included), `no_rows`, `weights_not_numeric`, `too_few_observations`, `cluster_missing`, `too_few_clusters`, `variable_not_found`, `variable_repeated` |

### R equivalent (CONVENTIONS 6.4; D6)

Base R only, in the README, between `r-equivalent` markers, as fractional regression's (FRACTIONAL_SPEC Section 3, "R equivalent"):
- **Poisson:** `glm(family = poisson)` with `offset(log(exposure))` at its default tolerance (so its QR finds collinear columns; Section 4, "Notes on references"), then Newton steps with $H = X'\operatorname{diag}(w\mu)X$ to the decision rule's precision, and the robust and clustered variances by hand with $n/(n-1)$ and $G/(G-1)$.
- **NB2:** a short Newton loop on $(\beta, \ln\alpha)$ with the analytic score and information of Section 1, started from the Poisson fit; the joint observed information inverted for the model-based SEs; the same sandwich for robust and clustered SEs. Not `MASS::glm.nb`, whose variance is the expected-information $\beta$ block at fixed $\theta$ (CD2).
- It reproduces Coefficients, IRRs, Model Fit, Dispersion, the LR test of $\alpha = 0$ and the AMEs. Test 8 runs it for both models and the five SE and weight cases (C4: README, "Count regression in base R", between the `r-equivalent-count` markers).

### README notes (C7)

The known behaviors (CONVENTIONS 2.3) and the bridges (CONVENTIONS 6):
- the defaults, robust for Poisson and model-based for NB2, and why;
- existence: what `poisson`, `nbreg`, `glm` and `glm.nb` do (Section 1), and what the module does instead;
- $\alpha$ at the boundary: `nbreg`'s non-convergence and its spurious LR statistic on underdispersed data, and `glm.nb`'s "iteration limit reached";
- exposure and offset in Stata and R, R's silent dropping of a negative exposure, and Stata's `predict, xb` including the offset;
- R's defaults: `vcov(glm.nb)` and `sandwich` on `glm.nb` (CD2), `vcovHC("HC1")`, `glm.fit`'s rank tolerance at a tight `epsilon`, and the warnings for non-integer outcomes;
- "Log likelihood" where Stata prints "Log pseudolikelihood" (CD12), and `estat ic` and `estat gof` after weights.

### Room for a second equation

So that phase 2 adds the inflation equation without changing phase 1's results or options:
- **Parameters as blocks.** `countreg_fit()` holds its parameters as named blocks:
  - `count` ($\beta$);
  - `inflate` (empty in phase 1);
  - `dispersion` ($\ln\alpha$; absent for Poisson).

  They are stacked into one vector for `ml_newton()` with one joint observed information, and every variance, test and margin works on the stacked vector. CD2's evidence is why: the dispersion's cross terms are small here but are part of Stata's variance, and they will not be small between the count and inflation equations.
- **Term keys carry the equation,** as the multinomial analysis's do (`eq:<j>|<term key>`, `R/mnreg_fit.R`), here `eq:count|…` and later `eq:inflate|…`, so the tables and the syntax-mode call need no change when a second equation appears. **As built (C3, C4):** `countreg_fit()` and the layer use the plain term keys of the other analyses (`intercept`, `cov:x1`, …), with the hidden Equation column filled "Count"; the `eq:` prefix is added in Z3 and Z4 with the inflation rows. Row keys are internal to the results: the options, and so the syntax-mode call, do not contain them.
- **The coefficient table's Equation column** exists from 0.7, hidden while there is one equation (D5).
- **Options:** phase 2 adds an "Inflation predictors" box and the inflation link to each analysis; nothing in phase 1 depends on them.
- **Existence:** the zero-inflated models have their own conditions; the inflation equation is a binary model of the zeros. Z0 explored them (Section 9, "d. Existence and identification"), and the phase 1 checks are written per equation.
- **The simulated data** carries a zero-inflated outcome from the start (Section 4).

---

## 4. Validation pipeline (`validation/`)

This section follows CONVENTIONS 7. Script numbers continue from 44.

| Script | Purpose |
|---|---|
| `validation/exploration/c0_stata_count.do`, `c0_r_count.R`, `c1_freq_cap.R`, `c1_nb2_hessian.R` | Done (C0 and C1, 2026-11-04). Exploratory; write only to the folder named by `C0_OUT`, outside the repository |
| `44_simulate_count.R` | `validation/data/sim_count.{csv,dta}` and `data/sim_count.omv` (bundled; recorded in `bundled_data_SHA256SUMS`) |
| `45_stata_count_edge.do` | The existence and edge cases (below), by `poisson` and `nbreg` (behavior, with script 21's machinery: `rc`, `last_line`, `posted_after_error`) and, for every case whose estimate exists, by the evaluator `cntml`: `validation/reference/stata_countreg_edge_behavior.dta` |
| `45a_stata_count_ml.do` | The `ml` evaluator `cntml` (below), run by scripts 45 and 46; writes nothing |
| `45b_r_count_edge.R` | The R references for every edge case whose estimate exists (the LP classification recorded with each): `validation/reference/r_countreg_edge_{poisson,nb2}.rds` |
| `46_stata_count_reference.do` | The Stata references, `validation/reference/stata_countreg_{poisson,nb2}.dta`, polished by `cntml` |
| `47_r_count_reference.R` | The R references, `validation/reference/r_countreg_<model>_<case>.rds`, from the hand-written likelihoods |
| `48_compare_count_references.R` | Stata against R under the decision rule |
| `count_r_lib.R` | The R reference's Poisson and NB2 likelihoods, shared by 45b and 47 (and 49): the design with Stata's term names and a fixed QR tolerance, the per-row log likelihoods, scores and observed information (the stable sums and the large-count form), Newton with step-halving, the three variances, NB2's boundary check, the frequency cap. Validation-only; it shares no code with the package or with `cntml` |
| `49_coverage_mc_count.R` | The Monte Carlo (below) |

**Where the outputs go:** as in fractional regression (FRACTIONAL_SPEC Section 4): with `RAIDERMETRICS_REF_DIR` set, every output of scripts 44 to 49 goes to that folder, and the do-files stop while their reference output exists.

**The R validation library:** haven, sandwich, numDeriv, marginaleffects, lpSolve, jmvReadWrite, zip and pkgload, all already pinned. No package is added. To build the library on a new machine or for a verification clone, see CLAUDE.md, "Environment" (`validation/00_setup_r_validation_lib.R`, with `RM_VALIDATION_LIB`). `MASS` (R's own library) appears in no reference script: `glm.nb` was C0's object of study, not a reference. **Z0 added `pscl` 1.5.9** for the zero-inflation exploration (Section 9); its imports are all base or recommended.

### Notes on references (from C0)

Each finding constrains how scripts 45 to 47 compute their references (owner, 2026-11-04):
- **Stata's `nbreg` stops short of the maximum.** At `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)` its $\ln\alpha$ is $1.6 \times 10^{-8}$ (relative) from the maximum, and $3.3 \times 10^{-8}$ at its defaults [cmp: nb2_oim, b (hand); nb2_default]. **`nbreg` also fails on identified data:** r(430) after 300 iterations on comb1 and nc1, at an $\ell$ short of the maximum ($-3389.48$ against $-3384.40$ on nc1) (Section 1, "Existence"). And it returns r(430) at the maximum on large counts ("Very large counts"). **So the Stata references are polished, and the edge references come from an evaluator** (FD3's approach for fractional regression; below).
- **`MASS::glm.nb` is not a reference.**
  - Its variance is the expected-information $\beta$ block at fixed $\theta$, up to 1.64% off the joint observed information (CD2).
  - `sandwich` and `vcovCL` on it treat $\theta$ as known (3.5% and 4.0% off).
  - Its estimates are $1.6 \times 10^{-8}$ from the maximum even at `epsilon = 1e-14`.
  - It fails outright on two cases the hand-written likelihood fits: "no valid set of coefficients has been found" on the finite comb1, and $\theta = 2.8 \times 10^9$ with $\ell = -2.48 \times 10^9$ on counts × $10^6$, where the maximum is $\ell = -21{,}795.5732$ [beh: comb1, huge].
  - **So the R references use the hand-written NB2 likelihood** with the analytic derivatives of Section 1.
- **`glm.fit`'s rank tolerance shrinks with `epsilon`.** It passes `min(1e-07, control$epsilon/1000)` to its QR, so at `epsilon = 1e-14` an exactly collinear column is kept and the fit diverges (max $|b|$ $3.4 \times 10^{12}$) [beh: collin, glm poisson]. **So the R references find collinear columns first** (a QR at the default tolerance, the same rule as the package's `collinear_columns()`), then fit the reduced design tightly.
- **`fitted()` on a Poisson `glm` is floored at `.Machine$double.eps`** (`poisson()$linkinv`), so any check on near-zero means uses $\exp(\eta)$ from the linear predictor (`predict(type = "link")`), never `fitted()` (Section 1, "Existence").
- **Found in C2 Stage A (2026-11-04):**
  - **NB2's log likelihood cancels badly at very large counts.** At $y \approx 10^9$, $\ln\Gamma(y + m)$ and $\ln\Gamma(y + 1)$ are each about $2 \times 10^{10}$, and so are $y\eta$ and $(m + y)\ln(1 + \alpha\mu)$, so the textbook form loses about $10^{-6}$ per row. The gradients stay accurate, so the estimates are right, but $\ell$ is wrong by about 0.01 over 2,000 rows. **`nbreg` reports $\ell = -43{,}009.3643$ at `y + 1e9` (its defaults), 0.0075 above the true maximum, $-43{,}009.3718$,** which `cntml` and R reach with the large-count form. The form: $y\ln\alpha + y\eta - y\ln(1 + \alpha\mu) = -y\operatorname{log1p}\{1/(\alpha\mu)\}$, and for $y \ge 10^5$, with $a = y + m$ and $b = y + 1$, $\ln\Gamma(a) - \ln\Gamma(b) = (m - 1)\ln b + (a - \tfrac12)\operatorname{log1p}\{(m - 1)/b\} - (m - 1) + \frac{1}{12a} - \frac{1}{12b} - \frac{1}{360a^3} + \frac{1}{360b^3}$, within $1.5 \times 10^{-11}$ of R's `lbeta` form for $y$ from $10^5$ to $10^6$ and $m$ from 0.05 to $10^4$, where the plain `lgamma` difference is already off by up to $1.1 \times 10^{-9}$. The package's estimator (C3) must use this form too.
  - **Poisson at `y + 1e9` has a round-off floor:** R's Newton stops at a standardized gradient of $2.3 \times 10^{-9}$, which no step can lower. `cnt_fit()` accepts a standardized gradient below $10^{-6}$ when three steps in a row fail to raise $\ell$, and records it (`roundoff`).
  - **`nbreg` with the intercept only** at the tight tolerances returns r(430) at the maximum (script 45, no_pred; script 46's $\ell_0$ fits), and its estimates there lie $3.0 \times 10^{-9}$ (relative) from the maximum.
  - **`margins`' numerical derivatives:** MEM covariances that are small next to the variances agree with R's analytic Jacobian only to about $10^{-11}$ absolute, 1.1 to $3.6 \times 10^{-6}$ relative (C2 Stage A result, below).
- **Candidate StataCorp report: `nbreg`, and `zinb` (item 4)** (recorded 2026-11-04 for the owner, item 4 on 2026-11-06; nobody has been contacted). Stata 19 SE, `nbreg` (NB2) with `exposure(months_observed)` on `sim_count`, at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)` unless marked. Each maximum was reached by R's hand-written likelihood and by the `ml` evaluator `cntml`, and they agree under CONVENTIONS 7.
  1. **Five identified cases where `nbreg` misses the maximum** (script 45, `validation/45_stata_count_edge.do`; the gaps from `48_count_edge_table.csv`):
     - **comb1:** r(430) after 300 iterations at $\ell = -2509.235$; the maximum is $-2416.883$, a gap of 92.35;
     - **nc1:** r(430) at $-3284.890$ against $-3257.701$, a gap of 27.19;
     - **y_big** (`late_payments + 1e9`): r(430), returning the Poisson fit, $\ell = -2.204 \times 10^{11}$, against the NB2 maximum $-43{,}009.372$;
     - **y_huge** (`late_payments × 1e6`): "converged", rc 0, at $\ell$ $2.2 \times 10^{-6}$ ($1.1 \times 10^{-10}$ relative) from the maximum, the cancellation error of item 2;
     - **no_pred** (no predictors, model-based and clustered): r(430) after 300 iterations, at the maximum.
  2. **A wrong log likelihood at counts near $10^9$** (script 45, case y_big, tol default): `nbreg` reports "converged" with $\ell = -43{,}009.3643$, **above** the maximum of $-43{,}009.3718$ by 0.0075. This is the cancellation of $\ln\Gamma(y + m) - \ln\Gamma(y + 1)$ and of $y\eta - (m + y)\ln(1 + \alpha\mu)$ at $y \approx 10^9$ (above).
  3. **r(430) at the maximum:**
     - `nbreg` with the intercept only, at the tight tolerances, ends r(430) while at the maximum: script 45 no_pred, and script 46's intercept-only ($\ell_0$) fits, whose estimates lie $3.0 \times 10^{-9}$ relative from it;
     - Stata's `ml` (not `nbreg` itself) ends r(430) when started at the maximum, `cntml` initialized from `nbreg`'s `e(b)` (script 46's intercept-only NB2 fits), because its 1e-14 tests cannot be met there.
  4. **`zinb` stops silently on a ridge below the maximum** (added in Z0, 2026-11-06; `validation/exploration/z0_stata_zi.do`, case `zinb_ioff`; Section 9, Z0 a). `zinb late_payments_zi x1 x2 i.f1, inflate(x2 i.f1, offset(oz)) exposure(months_observed)` at the tight tolerances, with `oz` = 0.3 x1 an inflation offset, returns rc 0 and `e(converged)` 1 after 7 iterations, with no message, at $\ell = -2882.8557$: the inflation coefficient of High income is $-42.70$ with an SE of $6.4 \times 10^{8}$ and rank($\hat V$) 1, a ridge on which $\pi \to 0$ for every High-income row. The maximum is finite and 0.842 higher, $\ell = -2882.0135$ (that coefficient $-0.361$, SE 0.481; $\ln\alpha$ 0.024 against `zinb`'s 0.306), reached by the hand-written ZINB likelihood from its own start and by `pscl::zeroinfl`. Newton started at `zinb`'s estimates stays on the ridge, which is a local supremum at infinity. `zip` with the same offset reaches its maximum.
     - **`zinb` reports a converged interior point below a supremum** (added after Z3, 2026-11-07; Section 9, "Changes after Z3"). On script 54's design B replication 293 (a correctly specified ZINB, n = 2,000, the inflation equation x2 and f1), `zinb` at the tight tolerances, in batch mode, returns rc 0 and `e(converged)` = 1 for both links, at an interior point with finite SEs: $\ell = -2859.81710802$ (logit; the inflation coefficient of x2 0.648, SE 0.310) and $-2859.93998764$ (probit; 0.374, SE 0.189), the same point as the package's Newton. The likelihood has no maximum: along a direction that sends the 30 zeros with the largest x2 in each income group to $\pi = 1$ and all 861 positive counts to $\pi \to 0$, it rises to $-2859.0195$ (NB2's $\ell$ on the other 1,970 rows), 0.80 above the logit's point and 0.92 above the probit's, and `zinb` gives no message. The module rejects both fits (`inflation_not_identified`, the ridge search for the logit and the separation search for the probit).
  - **On C0's data** (`validation/exploration/c0_stata_count.do`): `nbreg` missed the maximum on comb1 and nc1 too, and its $\ln\alpha$ stopped $1.6 \times 10^{-8}$ (relative) short at the tight tolerances.
- Also: `vcov(glm)` uses the last iteration's working weights ($6.3 \times 10^{-9}$ off $H^{-1}$ at the estimate), so the references compute $H^{-1}$ at the estimate; Stata's `predict, xb` includes the offset; and Stata's `rpoisson()` returns missing for a mean below $10^{-6}$ (C0's data), so any Stata draw in scripts 45 and 46 floors or checks its means.

### The evaluator `cntml` (`45a_stata_count_ml.do`)

A Stata `ml` evaluator, as built in C2 Stage A: two `lf2` programs, `cntml_lf2p` for Poisson (one equation) and `cntml_lf2` for NB2 (the outcome's equation and `/lnalpha`), for any positive weights:
- the log likelihood, score and observed information of Section 1;
- for NB2 the stable sums when $\alpha < 10^{-4}$, the largest $y$ is between 1 and $10^5$ and every $y$ is a whole number; otherwise the **large-count form** $C - \ln\Gamma(m) - y\,\operatorname{log1p}\{1/(\alpha\mu)\} - m\operatorname{log1p}(\alpha\mu)$, with $C = \ln\Gamma(y + m) - \ln\Gamma(y + 1)$ by Stirling's series without cancelling terms for $y \ge 10^5$ (below, "Notes on references");
- `ml maximize` at the 1e-14 tolerances, then up to five plain Newton steps $b + gV$, as script 22 does for `gologit2`, until the standardized gradient $\max_k |g_k|\sqrt{V_{kk}}$, from an OIM evaluation, is below $10^{-10}$;
- `ml`'s own r(430) is accepted and recorded (`e(ml_rc)`, `e(ml_converged)`), since `ml` started at the maximum (from the command's `e(b)`) cannot always meet its 1e-14 tests; `e(converged)` is 1 when the standardized gradient is below $10^{-10}$.

**How scripts 45 and 46 use it:**
- **Script 46:** each reference fit runs `poisson` or `nbreg` at the tight tolerances (r(430) accepted when `e(b)` was posted: `nbreg` with the intercept only stops so at the maximum; the return code is recorded), then `cntml` from its estimates. The script asserts that the two $\ell$ agree within $10^{-10}$ relative, and that the polished $b$ moves by less than $10^{-6}$ relative (the decision rule). The polished $b$ and the evaluator's variance at it (`vce(oim)`, `vce(robust)` or `vce(cluster)`, with `iterate(0)` at the polished point) are posted into the command's `e()` by `ereturn repost`, so `margins`, `estat ic`, `estat gof` and the IRRs use them.
- **Script 45:** wherever `poisson` or `nbreg` fails to reach the maximum (its $\ell$ more than $10^{-10}$ relative below `cntml`'s, `e(converged)` 0, or a missing SE), `cntml`'s result is the judged Stata reference. The command's own result is recorded as behavior, never as a reference.

### The reference grid (`46`, `47`)

- **Fits:** Poisson and NB2, each × model-based, robust, clustered, weighted robust and weighted clustered (10 fits), all with `months_observed` as the exposure. In addition, for each model, model-based without an exposure and with the offset `ln(months_observed)`; the second must equal the exposure fit, which is asserted.
- **Quantities, for each fit:**
  - $b$, $\hat V$ ($\ln\alpha$ included);
  - the IRRs and their SEs;
  - AMEs, MEMs (`atmeans`, with `r(at)`) and predictive margins (`margins f1`), with their $\hat V$;
  - the average $\Pr(y = k)$ for $k < K$ and the share $\Pr(y \ge K)$, by `margins, predict(pr(k))` and `predict(pr(K, .))`, with their SEs, $K$ from the cap rule;
  - $\ell$, $\ell_0$ (the constant-only model with the exposure; for NB2 with $\alpha$ re-estimated), the model test, McFadden's $R^2$;
  - unweighted: AIC and BIC (`estat ic`), and for Poisson the deviance and Pearson statistics (`estat gof`);
  - NB2 model-based unweighted: the LR test of $\alpha = 0$ and $\alpha$.
- **Stata files:** `stata_countreg_{poisson,nb2}.dta`, long form as in the other analyses.
- **R (script 47):**
  - Poisson by Newton on its analytic score and information, from `glm()` at its default tolerance (collinearity found first);
  - NB2 by Newton on $(\beta, \ln\alpha)$ with the analytic derivatives of Section 1, to $g'H^{-1}g < 10^{-24}$;
  - the variances by hand, checked against `sandwich()` × $n/(n-1)$ and `vcovCL()` for Poisson;
  - the margins, $\Pr(y = k)$ and the statistics by the formulas of Section 1, with `marginaleffects` (Richardson) as a reported cross-check.
- **Convergence:** every reference converged below $10^{-8}$ relative (CONVENTIONS 3), shown by the standardized gradient (every element below $10^{-10}$).

### Edge cases (`45`, `45b`)

On `sim_count`, each a deterministic function of the data and row order unless marked (recorded with its count and sum so that the tests can confirm their copy is Stata's), for both models where they apply:
- **Existence** (Section 1): f_zero, f_two and f_ref (the reference level all at 0, `reference_changed`), x_zint, comb; the negative controls f_rare, x_zpos, x_two, comb1, nc1 and nc2; and the fits without f_zero's and f_two's rows, which are the module's results.
- **The outcome:** negative, all zero, non-integer (`late_payments`/2), binary, {0, 1, 2}, plus $10^9$, × $10^6$, and a factor outcome.
- **Exposure and offset:** a zero, a negative and a missing exposure; both set; an offset with $-\infty$.
- **$\alpha$ at the boundary:**
  - y_det, the rounded mean, deterministic and underdispersed;
  - y_pois, a Poisson draw with Stata seed 41261028, giving a small interior $\alpha$;
  - y_bin and y_012.
- **The rest:** a collinear term; few clusters (3, 5, 6); x1 missing in 25 rows; missing, zero and negative weights; no predictors.

### Simulated data (`44_simulate_count.R`)

- **The story:** `late_payments`, "Number of late payments on credit accounts (simulated)", observed over `months_observed`, the exposure.
- **Predictors:** the x1, x2, f1, cluster_id and w of `sim_ols_pw`, unchanged and in the same row order (2,000 rows, 40 clusters), as `sim_multinomial` and `sim_fractional` use them.
- **The exposure:** `months_observed`, uniform on the integers 6 to 36, drawn first.
- **The count outcome,** drawn so that $E(y \mid x) = \mu$ holds exactly:
  - $\mu_i = \text{months}_i \exp(a + 0.5\,x_{1i} - 0.4\,x_{2i} + 0.3\,\text{Middle}_i + 0.6\,\text{High}_i)$, the slopes of the earlier simulated data;
  - $a$ is solved before any draw so that the mean of $\mu$ is 2;
  - $y_i \sim \text{Poisson}(\mu_i g_i c_{g(i)})$, with $g_i \sim \text{Gamma}(1/\alpha, \alpha)$, $\alpha = 1$ (the NB2 mixing), and a cluster factor $c_g = \exp(0.3a_g - 0.045)$, $a_g \sim N(0, 1)$, of mean exactly 1.
  - The mean condition holds by construction: $g$ and $c$ are independent of $x$ with mean 1.
  - The variance is $\mu + \{(1 + \alpha)e^{0.09} - 1\}\mu^2 = \mu + 1.19\mu^2$, so NB2 is close but not exact. Poisson, and NB2's $\hat\beta$ (Section 1, NB2), stay consistent; NB2's model-based SEs are mildly misspecified, and clustered SEs matter.
  - **About 40% zeros:** C0's data, with $\alpha = 0.8$, a mean of 1.86 and the same cluster factor, had 40.4% [st: data, zeros y_nb2].
- **The zero-inflated outcome, generated now and unused until Z2,** so that the bundled file need not change at phase 2:
  - `late_payments_zi`, "Number of late payments, with households that never pay late (simulated)";
  - it equals 0 when an independent uniform $M_i$ is below $\pi_i = \Lambda(-1.2 + 0.6\,x_{2i} - 0.5\,\text{High}_i)$, and `late_payments` otherwise;
  - the share of structural zeros is about a quarter, and of all zeros about 55% (design estimates; script 44 computes them).
- **Draw order** from `set.seed(seed)`: `months_observed`, then $a_g$ (one per cluster), then $g_i$, then the Poisson uniforms, then $M_i$, each in row order. The counts come from `qpois()` of the uniforms, so the draws depend on nothing but the seed, as script 37's do.
- **Columns:**
  - `late_payments` and `late_payments_zi` (Continuous, integer);
  - `months_observed` (Continuous, integer);
  - x1, x2, f1 (Nominal, its labels), cluster_id and w.

  Written with jmvReadWrite, read back and the measure types checked, and the MD5 of `data/sim_ols.omv` checked unchanged, as script 37 does.
- **The seed rule** (written into the script before any draw):
  - the first seed from **42261027** upward (at most 42261100) at which every coefficient of the NB2 fit of `late_payments` (5, and $\ln\alpha$) lies within 2 SD of its design mean;
  - and at which the zeros of `late_payments` are between 35% and 50% and those of `late_payments_zi` between 50% and 65%.
  - The design means and SDs come from 300 redraws with seeds **43261027 + r**. The empirical mean check uses 20,000 redraws with seeds **43761027 + r**, as script 37 does.

### Seed blocks

| Block | Use |
|---|---|
| Stata 41261027 | C0's exploration data (`c0_stata_count.do`; used) |
| Stata 41261028 | script 45's y_pois |
| Stata 41261029 to 41261099 | scripts 45 and 46, if they draw more |
| R 42261027 to 42261100 | `sim_count`'s seed search (script 44) |
| R 43261027 + r, r ≤ 300 | its redraws |
| R 43761027 + r, r ≤ 20,000 | its empirical mean check |
| R 44261027 + r, 44761027 + r, 44861027 + r, r ≤ 500 | the Monte Carlo (script 49): design A and its null covariates |
| R 45261027 + r, r ≤ 500 | design B |
| R 46261027 + r, r ≤ 500 | phase 2's Monte Carlo (script 54), design A (used) |
| R 46761027 + r, 46861027 + r, 46961027 + r, r ≤ 500 | script 54's designs B and C (Poisson, NB2) (used; Section 9, Z1, "The validation pipeline") |
| Stata 47261027 | Z0's exploration draws (`z0_stata_zi.do`: `y_pois`, `y_zip`, `y_few`; used) |
| R 47361027 + 1000(k − 1) + r, k ≤ 4, r ≤ 500 | Z0's Monte Carlo (`z0_r_mc.R`; used) |

**No overlap:** the largest seeds in use are R 40861527 and Stata 36261099 (FRACTIONAL_SPEC Section 4, "Seed blocks"), and every new block starts at 41261027 or above. The blocks are disjoint: 41261027–41261099; 42261027–42261100; 43261028–43261327; 43761028–43781027; 44261028–44261527; 44761028–44761527; 44861028–44861527; 45261028–45261527; 46261028–46261527; script 54's 46761028–46761527, 46861028–46861527 and 46961028–46961527 (checked by the script against every block above); and Z0's Stata 47261027 and R 47361028–47364527 (a search of `validation/`, `tests/`, `uitest/` and `R/` on 2026-11-06 found no seed at or above 47000000 before them). A search of `validation/`, `tests/`, `uitest/` and `R/` on 2026-11-04 (every `set.seed()`, `set seed` and `<seed> + r`) found no seed at or above 41000000 but C0's own 41261027; the largest before it is 40861027 + r.

### Monte Carlo (`49_coverage_mc_count.R`)

500 replications each. The package and the R reference must agree on every confidence-interval indicator and every Wald and LR statistic (CONVENTIONS 7); nominal coverage is reported, not required.
- **Design A (Poisson quasi-ML):** `sim_count`'s generator with fresh draws: robust, clustered and weighted clustered SEs, with a null covariate at the cluster level and one at the row level, as fractional regression's design A.
- **Design B (NB2):** NB2 draws without the cluster factor, so that the model holds exactly: model-based and robust SEs, and the LR test of $\alpha = 0$; on Poisson draws, the share of LR rejections at 5% against the $\bar\chi^2_{01}$ level.

### Decision rule

CONVENTIONS 7: relative difference at most $10^{-6}$, with the absolute fallback ($10^{-8}$, or $10^{-10}$ for $p$-values) only when the reference value is below $10^{-6}$ in magnitude; fixed before any comparison runs.

### C2 Stage A result (2026-11-04)

As fractional regression's F2 did, Stage A ran every script in a scratch tree outside the repository (`jamovi_dev\c2_work`), so no file in `validation/data/`, `data/`, `validation/reference/` or `validation/output/` changed. The tree was built from `HEAD` plus the working copies of the new scripts. The result below is from one clean run of the final scripts in order (`tree_final`), after the drafts had been run and corrected in another tree; script 47 was rerun from its final text and gave the same 14 reference files, identical in every value.

**Wall times:** 44: 148.5 s; 45: 532.4 s; 45b: 5.2 s; 46: 249.1 s; 47: 4.8 s; 48: about 10 s.

**The data (script 44).** Seed 42261027, the first tried, met the seed rule (largest $|z|$ 1.77, the High coefficient):
- `late_payments`: 908 zeros (45.40%), mean 1.9375, variance 13.54, maximum 37; the mean of $\mu$ is 2.039;
- `late_payments_zi`: 1,112 zeros (55.60%), 204 of them structural (10.20%);
- `months_observed`: 6 to 36, mean 21.20;
- the mean condition over 20,000 redraws: the joint Wald test across ten bins gives $p = 0.482$ for `late_payments` and $p = 0.807$ for `late_payments_zi`;
- 32 of 32 read-back checks pass, and `sim_ols.omv` is unchanged.

**The grid (script 46 against script 47): 3,364 of 3,372 values pass.** Largest relative differences:
- coefficients $4.0 \times 10^{-13}$, $\hat V$ $3.0 \times 10^{-12}$, IRRs $1.8 \times 10^{-15}$;
- AMEs $4.9 \times 10^{-15}$ and their $\hat V$ $4.1 \times 10^{-13}$; predictive margins $2.1 \times 10^{-15}$;
- MEMs $1.0 \times 10^{-9}$, their SEs $3.8 \times 10^{-9}$ (`margins`' numerical derivatives);
- $\ell$ $3.4 \times 10^{-16}$, $\ell_0$ $2.7 \times 10^{-16}$, McFadden $R^2$ $3.3 \times 10^{-15}$, the model test $4.9 \times 10^{-15}$, AIC and BIC $2.7 \times 10^{-16}$;
- the deviance $1.0 \times 10^{-14}$ and Pearson $9.2 \times 10^{-16}$; $\alpha$ $1.8 \times 10^{-15}$ (its SE $1.2 \times 10^{-12}$); the LR test of $\alpha = 0$ $2.2 \times 10^{-16}$;
- the frequency table: $K$ = 9 (11 weighted) in both; predicted shares $7.4 \times 10^{-15}$, their SEs $6.0 \times 10^{-9}$.

**The eight failures are MEM covariances,** all off-diagonal elements that are small next to the variances, all from `margins, dydx(*) atmeans`:

| Model, case | Element | Stata | R (analytic) | Relative difference |
|---|---|---|---|---|
| Poisson oim and offset_oim | x2, 2.f1 (both orders) | 5.172558e-06 | 5.172568e-06 | $2.0 \times 10^{-6}$ |
| Poisson noexp_oim | x2, 2.f1 (both orders) | 9.695562e-06 | 9.695572e-06 | $1.1 \times 10^{-6}$ |
| NB2 robust | x1, 2.f1 (both orders) | 1.393312e-05 | 1.393307e-05 | $3.6 \times 10^{-6}$ |

Each is off by about $10^{-11}$ in absolute terms. The MEMs themselves agree within $1.0 \times 10^{-9}$ and their SEs within $3.8 \times 10^{-9}$, so the analytic formula is right, and the differences are `margins`' numerical Jacobian. Fractional regression's F2 met the same source of error and passed by margin: its largest MEM covariance difference was $4.3 \times 10^{-7}$. **How to treat these elements is for the owner (the Stage A report).**

**The edge cases (script 45 against script 45b): 1,213 of 1,213 judged values pass, and `cntml` against R 1,067 of 1,067.**
- **The existence classification** by LP agrees with script 45's codes in all 14 existence cases. `x_two` has a rank-deficient $X_+$ (5 of 6 columns) and a finite estimate, as at C0.
- **NB2's $\alpha$ boundary** (`cnt_nb2_boundary()`) agrees with script 45's codes in all 26 NB2 cases. `y_bin`, `y_012` and `y_det` are at $\alpha = 0$, and `y_pois` is interior ($\alpha$ = 0.0056).
- **Judged against `cntml`, because the command misses the maximum:**
  - Poisson, `y + 1e9`: r(430) after 300 iterations;
  - NB2, comb1: r(430), stuck at $\ell = -2509.235$ against the maximum $-2416.883$;
  - NB2, nc1: r(430) at $-3284.890$ against $-3257.701$;
  - NB2, `y + 1e9`: at the tight tolerances, r(430) and a fall back to the Poisson fit;
  - NB2, `y` × $10^6$: "converged", but its $\ell$ is $1.1 \times 10^{-10}$ (relative) from the maximum, the cancellation error of the plain form;
  - NB2 with no predictors (model-based and clustered): r(430) at the maximum.
- **`cntml` on Poisson at `y + 1e9`** stops at a standardized gradient of $1.3 \times 10^{-9}$, the same round-off floor as R's $2.3 \times 10^{-9}$ (above), and every value still agrees with R under the rule.
- **No existence check in either command:**
  - for f_zero and f_two, `poisson` reports "converged" with no message, and max $|b|$ grows with the tolerance (f_zero: 17.6, then 36.0). `nbreg` reports "converged" with rc 0. At the tight tolerances it prints "convergence not achieved" from an inner stage and still returns rc 0, posting rank($\hat V$) 1 and 2 respectively;
  - for f_ref (the reference level all at 0), both commands end r(430);
  - for x_zint, `poisson` reports "converged" with max $|b|$ 640, then 1,557, and `nbreg` ends r(430); comb ends r(430) in both.

**The owner's decision on the eight MEM covariances (2026-11-04):** option (a), as a general rule. CONVENTIONS 7 now judges the off-diagonal elements of a covariance matrix on the correlation scale, $|V_{\text{Stata},ij} - V_{R,ij}|/\sqrt{V_{R,ii}V_{R,jj}} \le 10^{-6}$, and the diagonal elements as before (CONVENTIONS Section 9, 2026-11-04). Script 48 applies it; the package's tests apply it from C3 on. Earlier pipelines are not rerun, since they passed the stricter rule. Under it the grid passes 3,372 of 3,372, the MEM off-diagonals within $1.3 \times 10^{-8}$ on the correlation scale.

**Stage A's changes to the scripts as first drafted:**
- `cntml`'s Poisson branch needed its own `lf2` program (one equation).
- The large-count form of the NB2 likelihood ("Notes on references").
- `ml`'s r(430) is accepted when `cntml` starts at the maximum, with the polish as the criterion.
- Script 46 accepts `nbreg`'s r(430) when it has posted `e(b)`, and writes its values as single arguments to its posting program.
- Script 45 records `y_pois` row by row, and fits `poisson` with the NB2 analysis's SEs where NB2 is at $\alpha = 0$.
- `cnt_fit()`'s round-off rule.
- Script 47's `marginaleffects` cross-check is restricted to the model's predictors, since `avg_slopes()` also reports the offset variable.
- Script 48 compares no $z$ or $p$ for $\ln\alpha$, which Stata does not report (D4), and labels its behavior table by each model's own code.

### C2 Stage B result (2026-11-04)

Approved by the owner on 2026-11-04 (scripts 44, 45a, 45, 45b, 46, 47, 48 and `count_r_lib.R`). The scripts ran for real, in order, in the repository; wall times 169, 568, 5, 265, 10 and 3 s.
- **The results match Stage A in all 27 comparisons:**
  - `sim_count.csv` byte for byte;
  - `sim_count.dta` and `sim_count.omv` value for value;
  - the 16 R reference files identical;
  - the 3 Stata reference files value for value, the edge file's 212 run-time rows (of 16,347) excepted;
  - the five CSV outputs of 45b, 47 and 48.
- **Script 48:** the grid 3,372 of 3,372; the edge cases 1,213 of 1,213 judged values and 1,067 of 1,067 for `cntml`.
- **Hashes:** the 19 new reference files are in `validation/reference/SHA256SUMS`, and `data/sim_count.omv` in `validation/bundled_data_SHA256SUMS` (SHA-256 ad125982…). The reference files are read-only in this clone.
- **The banner scan** (CONVENTIONS 7) found the serial number and the banner lines only in the two batch logs, which are deleted.

### C3 result (the estimator, 2026-11-04)

`countreg_fit()` (exported) in `R/countreg_fit.R`, with `R/countreg_ml.R` (the likelihoods, scores, information and the Newton wrapper), `R/countreg_checks.R` (the outcome, exposure and existence rules, the alpha score at 0) and `R/countreg_margins.R` (AMEs, MEMs, predictive margins, the frequency table, the outcome summary). It has no `jmvcore` dependency and shares no code with `validation/count_r_lib.R` or `cntml`. It reuses `prep_sample()`, `prep_subset()`, `prep_design()`, `collinear_columns()`, `ml_newton()`, `ml_combination_check()`, `mnreg_c2c()`, `binreg_equilibrate()`, `binreg_model_test()`, `binreg_delta_table()`, `binreg_fill_rows()`, `binreg_level_rows()` and `binreg_odds_ratios()` (the IRRs). On `sim_count` a fit takes 0.02 to 0.3 s.

**Details fixed in C3:**
- **The exposure or offset** joins the listwise deletion and the non-finite check as an extra column of the sample (`prep_sample()`), and follows the rows that step 1 drops. An exposure at or below 0 is rejected before step 1.
- **The alpha boundary** (D7). After the Poisson fit, $s_0 = \tfrac12\sum_i w_i\{(y_i - \hat\mu_i)^2 - y_i\}$. NB2's Newton starts from the Poisson $b$ and $\ln\alpha = \ln\max(\tilde\alpha, 10^{-4})$, $\tilde\alpha$ the moment estimate, when $s_0 > 0$, and $\ln 0.1$ otherwise.
  - The fit is interior when Newton converges with $\ln\alpha > -20$ and $\ell$ above the Poisson $\ell$ by more than $10^{-10}|\ell|$.
  - It is at the boundary when $s_0 \le 0$, or when $\ln\alpha$ reaches $-20$ with no gain.
  - Otherwise it is `not_converged`.
  - At the boundary the estimates, SEs and tests are the Poisson fit's with the NB2 analysis's SE type, $\alpha = 0$, the LR statistic 0 with $p = 1$, and the note `alpha_boundary`.
  - The intercept-only NB2 for $\ell_0$ follows the same rule.
- **The LR test of alpha:** $p$ is half the $\chi^2_1$ upper tail, and 1 when the statistic is 0 (the $\bar\chi^2_{01}$ mixture).
- **The round-off floor** (`countreg_newton()`). At very large counts, `ml_newton()` can stop at its iteration limit at the maximum: at `y + 1e9` its $g'H^{-1}g$ stays near $10^{-18}$ against $|\ell| \approx 2 \times 10^{11}$. Such a stop is accepted when the Newton step is within $10^{-8}$ of every SE and $g'H^{-1}g \le \epsilon_{\text{mach}}\max(1, |\ell|)$, recorded as `fit$roundoff`. `ml_newton()` itself is unchanged.
- **NB2's stable sums whatever alpha.** The package uses $\sum_{j<y}\operatorname{log1p}(j\alpha)$ and its derivatives for every whole-number outcome with max $y \le 10^5$; the large-count form serves very large or non-integer outcomes. The first Monte Carlo run used the C2 switch (sums only below $\alpha = 10^{-4}$) and found its limit:
  - on Poisson draws whose NB2 maximum is interior near $\alpha = 10^{-4}$ to $10^{-3}$, NB2's gain over Poisson is about $10^{-4}$, but the log-gamma form leaves $\ell$ good to only about $10^{-9}$;
  - 5 package fits of 500 stopped "no ascent" (`not_converged`), and one LR statistic of $5.8 \times 10^{-4}$ differed from the reference by $4.1 \times 10^{-6}$ relative;
  - with the sums, the package converges in 4 steps on both replications.
  
  `count_r_lib.R` gained the option `stable_all` (default `FALSE`, the rule scripts 45b and 47 ran with). Rerun with the default into a scratch folder, 45b and 47 reproduce all 16 R reference files identically; script 49 uses `stable_all = TRUE`. On the grid the two forms agree within $10^{-13}$, and all 113 count tests pass with the new rule.
- **The existence rule** as Section 1 states it. Step 3 (C2b or C2c, without C1) decides only with a null space of dimension 2 or more after step 1; none of script 45's cases reaches it, since f_two is resolved by step 1.
- **The frequency table** carries delta-method SEs, which the tests compare with the references, although CD5's table does not show them.
- **The outcome summary's weighted variance** is $\sum_i w_i(y_i - \bar y_w)^2/W$.

**Tests** (`tests/testthat/`):
- `helper-countreg.R`, with `expect_parity_vcov()`, the amended covariance rule;
- `test-countreg-parity.R`, tests 1 and 2: both models × seven cases against scripts 46 and 47;
- `test-countreg-edge.R`, test 4: every case of 45b against R and Stata's judged fit, the infinite cases, the boundary, and the outcome, exposure, weight and cluster rules;
- `test-countreg-misc.R`, tests 5 and 7: the cap rule, the frequency table, convergence, the outcome summary.

Together: 113 tests, 4,775 expectations, 0 failed, 0 skipped, 9.5 s.

**The Monte Carlo (script 49), 500 replications per design, 4.8 min: passes.**
- The package and the reference agree on all 32,500 interval indicators (design A 22,500; design B 10,000) and on all 9,000 statistics under the decision rule: the model tests, the null-covariate Wald tests, NB2's LR test of $\alpha = 0$, and whether NB2 is at the boundary.
- No fit failed in either implementation.
- The outputs are in `validation/output/49_coverage_mc_count_{indicators,summary,stats,failures}.csv`.

**Nominal coverage of the package's 95% intervals** (reported, not required):

| Design, SEs | Coefficients | AMEs |
|---|---|---|
| A (Poisson quasi-ML, overdispersed and clustered), model-based | 0.43 to 0.62 | 0.33 to 0.62 |
| A, robust (ignores the clusters) | 0.80 to 0.95 | 0.80 to 0.95 |
| A, clustered (40 clusters) | 0.89 to 0.93 | 0.90 to 0.94 |
| A, weighted robust / weighted clustered | 0.84 to 0.94 / 0.88 to 0.92 | 0.82 to 0.95 / 0.87 to 0.92 |
| B (exact NB2), model-based / robust | 0.93 to 0.96 (ln $\alpha$ 0.958 / 0.954) | 0.94 to 0.96 |

**Test sizes:**
- **The Wald test of a null covariate** at 5%:
  - model-based: 0.40 to 0.57 (overdispersion);
  - robust: 0.06 (row-level) and 0.18 (cluster-level);
  - clustered: 0.07 to 0.09.
- **On Poisson draws:** NB2's maximum is at $\alpha = 0$ in 57.2% of replications, against the ½ of the $\bar\chi^2_{01}$ theory. The LR test of $\alpha = 0$ rejects at 5% ($\text{LR} > 2.7055$) in 2.8%.
  - **Both are finite-sample properties of the boundary test, not defects** (the owner, 2026-11-04). The 50:50 mixture of a point mass at 0 and $\chi^2_1$ holds asymptotically. The Monte Carlo standard error of a share near ½ over 500 replications is $\sqrt{0.25/500} = 0.022$, so 57.2% is about 3 standard errors above 50%: in samples of this size, more than half of Poisson draws put NB2's maximum at $\alpha = 0$. Fewer interior maxima leave fewer large LR statistics, and the test is conservative: 2.8% against 5%, about 2.2 Monte Carlo standard errors ($\sqrt{0.05 \times 0.95/500} = 0.0097$) below its nominal size. The package and the reference agree on every one of these indicators, so the figures describe the test, not the implementation.

### C4 result (the jamovi layer, 2026-11-04)

**Files:**
- `jamovi/poissonreg.{a,r,u}.yaml` and `jamovi/nbreg.{a,r,u}.yaml`: `compilerMode: tame`, version 0.7.0, `weightsSupport: none`, Econometrics;
- `R/countreg_layer.R`, which holds the whole layer (rows, titles, footnotes, Notices, rejection messages, syntax mode), and the thin `R/poissonreg.b.R` and `R/nbreg.b.R`, which call it with their model;
- `R/poissonreg.h.R` and `R/nbreg.h.R`, generated by `jmvtools::prepare()`; `NAMESPACE` exports `poissonreg` and `nbreg`;
- `jamovi/0000.yaml`: the two analyses, Poisson first in the menu (set by hand and kept by `prepare()`, rerun to confirm), and the Data Library entry "Simulated late payments" (`sim_count.omv`);
- README: "Count regression in base R", the R equivalent block (D6), between the `r-equivalent-count` markers.

**Departures from this draft, recorded in place in Section 3:** the Outcome Summary transposed to one column per statistic, and its `clearWith` keeping `seType` and `cluster`. Term keys stay unprefixed until Z3 ("Room for a second equation"). The wording of every footnote, Notice and rejection is fixed by the headless tests.

**Tests** (`tests/testthat/`):
- `test-countreg-headless.R`, tests 3, 6 and 9: 25 tests, 903 expectations;
- `test-countreg-r-equivalent.R`, test 8: the README block for both models and the five SE and weight cases, 2 tests, 429 expectations. Against `countreg_fit()` the block agrees within 1e-12 relative in every case;
- `test-messages.R` covers `R/countreg_layer.R` (102 translated strings).

**The full suite** (`test_local()`, jmvcore 2.7.35): 710 tests, 31,415 expectations, 0 failed, the 8 known skips, 36.9 min. Each file was timed from start to end (top-level code included):
- the multinomial probit files take 23.5 of the 36.9 minutes: `test-mnreg-probit.R` 14.4 min, `test-mnreg-ondemand.R` 6.4 min, `test-mnreg-edge.R` 4.0 min;
- the other multinomial files and the ordered files take most of the rest;
- the four count files take 23 s together.

No R code or test outside the count files has changed since `main` (0.6.0), so the rise from 13.5 to 17.0 min at 0.6.0, to 26.1 min at C3 and to 36.9 min here comes from how fast this machine runs the same multinomial code, not from the count tests. The suite has varied this much before: 13.2 against 38.1 min at M6 (MULTINOMIAL_SPEC), and 17.0 against 46.5 min on 2026-11-03 (CLAUDE.md). The cause is not established. The CPU is an i9-13900F, with 8 performance and 16 efficiency cores, so one candidate is where Windows schedules the single-threaded R process (inferred, not tested).

**Build:** `jmvtools::install()` into 2.7.41 (54 s), "Module installed successfully". `Built:` moved from 05:36:09 to 19:16:38 UTC. The `.jmo` (42 files) holds only the `raidermetrics` package under `R/`, `ui/poissonreg.js`, `ui/nbreg.js` and `data/sim_count.omv`, and no development file. `%APPDATA%\jamovi` outside `modules` was snapshotted before the install and restored after it, identical to the snapshot.

### C5 result (the UI suite, 2026-11-04 and 2026-11-05)

**Item files:** `uitest/clickthrough_poissonreg.yaml` and `clickthrough_nbreg.yaml`, the 18 items of Section 7 each. The expected values come from `uitest/expected.R` (`countreg_fit()`, `cf()` and the `text_source` calls); no number is typed into either file.

**Development runs** (2.7.41, `--only`):
- Poisson, run 1: 25 of 301. The Exposure and Offset box labels contain a comma, and the unquoted flow-mapping keys split at it; quoted (commit `18e3de4`).
- Poisson, run 2: 300 of 301. Item 11's frequency-table footnote came back empty: jamovi draws no footnotes on a table with no rows. That finding led to the module-wide change to empty tables (hidden, with an INFO Notice; CONVENTIONS 5, commit `eb86e15`).
- Poisson, run 3: 305 of 305.
- NB2, run 1: 284 of 288. Item 17 saved the file before the analysis had finished (the save request at 23:54:39.642, the analysis complete at 23:54:40.124), so the reopened file held stale results. The save now has a step of its own in both count files (commit `52f0641`).
- NB2, run 2: 289 of 289.

**Full runs** (all seven item files, one unbroken RDP session each, `%APPDATA%\jamovi` restored byte for byte identical after each):

| Item file | 2.7.41 | 28.14 |
|---|---|---|
| `clickthrough_ols.yaml` | 236 of 236 | 236 of 236 |
| `clickthrough_binreg.yaml` | 200 of 200 | 200 of 200 |
| `clickthrough_ordreg.yaml` | 350 of 350 | 350 of 350 |
| `clickthrough_mnreg.yaml` | 426 of 426 | 426 of 426 |
| `clickthrough_fracreg.yaml` | 337 of 337 | 337 of 337 |
| `clickthrough_poissonreg.yaml` | 306 of 306 | 306 of 306 |
| `clickthrough_nbreg.yaml` | 289 of 289 | 289 of 289 |
| **Total** | **2,144 of 2,144, PASS, 89.8 min** | **2,144 of 2,144, PASS, 91.6 min** |

Each build was installed with hard rules 2 and 7 checked, and with the `%APPDATA%\jamovi` snapshot taken before the install and restored identical after it. The 2.7.41 build is installed at the end (`Built:` 2026-11-05 03:12:31 UTC).

### C6 result (the fresh-clone verification, 2026-11-05)

A new session, given only the repository, cloned `dev-0.7` at `abe304f` into a folder of its own and built its own validation library (`RM_VALIDATION_LIB` set to a new folder; 63 of 63 packages at their pinned versions, 68.4 s). It reran scripts 44 to 49 into a scratch folder named by `RAIDERMETRICS_REF_DIR` ("Rerunning the pipeline (C6)", below), ran `test_local()`, and built, installed and ran the full UI suite in both series from the clone. **Every check passed,** and the per-file counts equal the main clone's at the same commit.

**The expected totals at `abe304f`,** which a later run of the same code should give. They include commit `30a5e85` (empty tables with no predictors hidden, with a Notice), which came after C5 and added 6 tests, 116 expectations and 43 checks:
- **`test_local()`** (jmvcore 2.7.35): 716 tests, 31,531 expectations, 0 failed, 0 errors, the 8 known skips, 0 warnings; 14.1 min pinned to the performance cores (CLAUDE.md, "Common commands").
- **The UI suite,** the same counts in both series:

  | Item file | 2.7.41 | 28.14 | Since C5 |
  |---|---|---|---|
  | `clickthrough_ols.yaml` | 236 | 236 | |
  | `clickthrough_binreg.yaml` | 206 | 206 | +6 |
  | `clickthrough_ordreg.yaml` | 364 | 364 | +14 |
  | `clickthrough_mnreg.yaml` | 431 | 431 | +5 |
  | `clickthrough_fracreg.yaml` | 343 | 343 | +6 |
  | `clickthrough_poissonreg.yaml` | 312 | 312 | +6 |
  | `clickthrough_nbreg.yaml` | 295 | 295 | +6 |
  | **Total** | **2,187, PASS, 85.4 min** | **2,187, PASS, 86.6 min** | +43 |

  Each run was made in one unbroken console session, and the suite's restore of `%APPDATA%\jamovi` was identical after each. The 2.7.41 `.jmo` has 42 entries and the 28.14 one 43, the same plus `README.md`, which R 4.6 installs (CLAUDE.md, hard rule 7).

**C6's documentation findings,** fixed in C7: CLAUDE.md had no step for building the validation library (now under "Environment"); this section had no "Rerunning the pipeline" subsection (below); CLAUDE.md's `Built:` command could not show the timestamp, because the installed `DESCRIPTION` wraps the field (now `read.dcf()`); no document gave the totals at HEAD after `30a5e85` (above); the status line was out of date; and `validation/r_validation_lib.R`'s header listed its scripts only up to 43.

### Rerunning the pipeline (C6)

The fresh-clone verification (C6, 2026-11-05) reran scripts 44 to 49 from a clone at `abe304f`, one at a time and in order, and reproduced every output. What it established for the next rerun:

- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` set, every output of scripts 44 to 49 goes to that folder ("Where the outputs go", above), so the rerun leaves every tracked file untouched: the clone's `git status` was clean afterwards. Do-files 45 and 46 stop while their reference output exists, so the folder starts empty.
- **What each script reads.**
  - Script 44 reads `validation/data/sim_ols_pw.{csv,dta}` and checks that `data/sim_ols.omv` is unchanged.
  - **Scripts 45, 45b, 46 and 47 read the committed `validation/data/sim_count.dta`,** not script 44's rerun copy in the scratch folder, which equals it value for value (their headers: 45 line 16, 45b line 13, 46 line 16, 47 line 12).
  - Script 48 reads only reference files, from `RAIDERMETRICS_REF_DIR` when it is set: the rerun's own outputs of 45, 45b, 46 and 47.
  - Script 49 reads `validation/data/sim_ols_pw.csv` and draws its own samples.
- **The comparisons.** Byte identity by SHA-256 where the output is deterministic; every other value under the decision rule (CONVENTIONS 7); the Monte Carlo interval indicators exactly.
- **Expected differences.** 23 files are byte-identical: script 44's `sim_count.csv`; 45b's two edge `.rds` files and its CSV; 47's 14 `.rds` files (which match `SHA256SUMS`) and its cross-check CSV; 48's three CSVs; and 49's four CSVs, so the 32,500 interval indicators and the 9,000 statistics agree exactly. The differences, all expected:
  - **Stata's timing rows,** the quantity `seconds`, in script 45's `stata_countreg_edge_behavior.dta`: 210 of its 212 timing rows differed (a run time can repeat by chance). Every other value of its 16,347 rows, and every string, is exactly equal.
  - **The `.dta` header timestamps:** script 44's `sim_count.dta` (4 bytes, all in the timestamp; all 2,000 × 8 values and every label equal) and the three Stata files.
  - **The padding of Stata's `.dta` files** (FRACTIONAL_SPEC Section 4, "Rerunning the pipeline (F6)"): 383 bytes of `stata_countreg_poisson.dta` and 379 of `stata_countreg_nb2.dta`, all before the data section, where every value and label is exactly equal. The edge file's other differing bytes are its timestamp, its padding and the timing rows above.
  - **The zip entry dates of `sim_count.omv`;** its five entries are identical.
  - **Log lines of do-files 45 and 46** (their logs, in the scratch folder): the log's path, the opening, run and closing times, and the reference folder; 9 lines of 45's log and 11 of 46's. No other line differs.
- **The Stata batch logs** (`<file>.log` in the clone's root) were scanned as CONVENTIONS 7 describes and deleted. Neither the serial number nor a banner line was found in any kept file, revision, commit message or identity.
- **The R validation library.** C6 built it from scratch into a new folder named by `RM_VALIDATION_LIB` (CLAUDE.md, "Environment"), and the loaded-namespace check passed in every R script: 18 packages from the library in script 44, 16 in 45b, 23 in 47, 15 in 48 and 13 in 49 (which also loads jmvcore and raidermetrics, both allowed).
- **Run times on this machine,** one script at a time:

  | Script | C2 Stage B (the repository) | C6 (fresh clone) |
  |---|---|---|
  | 44 | 169 s | 54 s |
  | 45 | 568 s | 573 s |
  | 45b | 5 s | 6.3 s |
  | 46 | 265 s | 286.9 s |
  | 47 | 10 s | 4.5 s |
  | 48 | 3 s | 2.9 s |
  | 49 | 4.8 min (C3) | 4.6 min |
  | `test_local()` | 36.9 min (C4, 710 tests, not pinned) | 14.1 min (716 tests, pinned) |

### C7 result (the 0.7.0 release gate, 2026-11-05 and 2026-11-06)

The release gate (CLAUDE.md, "Releasing a version", step 4) ran from `main` at `42475b9`, the commit tagged `release-0.7.0`. **Every check passed,** with the totals C6 recorded at `abe304f` ("C6 result", above): `42475b9` changes only documents, comments and version numbers.

- **`test_local()`** (jmvcore 2.7.35): 716 tests, 31,531 expectations, 0 failed, 0 errors, the 8 known skips, 0 warnings; 14.6 min pinned to the performance cores.
- **Builds,** each with jamovi closed, holding hard rules 2 and 7: 2.7.41 (52.5 s; `Built:` changed; 42 entries), 28.14 (53.5 s; 43 entries, the same plus `README.md`), and 2.7.41 again to finish (52.8 s; the same 42 entries). After each, the generated files differed from HEAD only in line endings and were returned with `git checkout --` (CLAUDE.md, "Compatibility and dependencies").
- **The UI suite,** all seven item files in each series:

  | Item file | 2.7.41 | 28.14 |
  |---|---|---|
  | `clickthrough_ols.yaml` | 236 | 236 |
  | `clickthrough_binreg.yaml` | 206 | 206 |
  | `clickthrough_ordreg.yaml` | 364 | 364 |
  | `clickthrough_mnreg.yaml` | 431 | 431 |
  | `clickthrough_fracreg.yaml` | 343 | 343 |
  | `clickthrough_poissonreg.yaml` | 312 | 312 |
  | `clickthrough_nbreg.yaml` | 295 | 295 |
  | **Total** | **2,187, PASS, 87.1 min** | **2,187, PASS, 88.1 min** |

  Each run was made in one unbroken RDP session: every `monitor.csv` row (963 and 979) shows it Active and unlocked, and neither `run.log` has a session change, a reverted option, an unfocused window, a failed save or a screenshot timeout.
- **Restores.** The suite's own restore of `%APPDATA%\jamovi` was byte for byte identical after each run, with the modules folder unchanged. The gate's snapshot of the folder outside `modules` (1,757 files, taken before the first install) was restored at the end with jamovi closed: `"identical": true`.
- **The push.** The check for files that must not leave the machine (CONVENTIONS 7) ran on its own before the push and found nothing. `dev-0.7`, `main` and `release-0.7.0` were pushed on 2026-11-06, with main's 2.7.41 build installed and jamovi closed. This record followed as a documentation commit; the tag stays on `42475b9`.

---

## 5. Tests (`tests/testthat/`)

1. **Parity with the Stata references,** both models × the seven cases: coefficients, SEs, $z$, $p$, CIs, $\ell$, $\ell_0$, the model test, McFadden's $R^2$, AIC and BIC, the deviance and Pearson statistics, $\ln\alpha$, $\alpha$ and the LR test of $\alpha$, the IRRs, AMEs, MEMs, predictive margins and the frequency table's predicted shares.
2. **Parity with the R references.**
3. **Headless `poissonreg()` and `nbreg()` calls:** every table and its visibility; the footnotes word for word; the defaults (robust for Poisson, model-based for NB2); the hidden statistics under robust SEs and weights (CD4); the syntax-mode call reproducing every table.
4. **Edge cases** (script 45's file), each against its R reference (script 45b) where the estimate exists, and against Stata's: the command's where it reaches the maximum, `cntml`'s where it does not, with the command's behavior there asserted as behavior:
   - **existence:** f_zero, f_two and f_ref omitted with their rows (the WARNING naming the level and the number of rows; CD6), x_zint (`separation_split`), comb (`separation_combination`), and the negative controls f_rare, x_zpos, x_two, comb1, nc1 and nc2, none rejected;
   - **the rank shortcut:** a fit with a full-rank $X_+$ runs no check (the returned diagnostics);
   - **the outcome and exposure rules** (CD7, CD8);
   - **$\alpha$ at the boundary** (CD9): y_det, y_bin and y_012 reported as the Poisson fit with the Notice; y_pois fitted with its small interior $\alpha$;
   - missing values, an empty dataset, names with spaces and accents, ordered factors, one cluster, few clusters, weights under model-based SEs, weights × 10, all weights 1.
5. **The frequency table's cap rule:** $K$ on fixed vectors (C1's cases: $K$ = 7, 8, 8, 5 and 1 on C0's outcomes; weighted shares), the "K or more" row, the non-integer outcome.
6. **`.init()` on a zero-row data frame,** both analyses.
7. **Convergence:** a refit at stricter thresholds agrees within $10^{-12}$; a low iteration limit gives `not_converged`.
8. **The R equivalent block** (D6) reproduces the tables under the decision rule, both models and the five SE and weight cases.
9. **The data-level-weights Notice.**
10. **Every existing test still passes,** including the ASCII guard and `test-messages.R`, extended to the two new `.b.R` files.

All tests run against jmvcore 2.7.35.

---

## 6. Phases

| Phase | Work | Done when |
|---|---|---|
| C0 | Feasibility and exploration: `c0_stata_count.do`, `c0_r_count.R`, the skeleton, the decisions for the owner. **Done 2026-11-04;** CD1 to CD12 settled | The owner has the decisions |
| C1 | This specification, with the owner's decisions; `c1_freq_cap.R` and `c1_nb2_hessian.R`. **Approved 2026-11-04:** C1-Q1 settled as A, D1 to D7 approved | Approved by the owner |
| C2 | Stage A: script 44 (run) and drafts of 45 to 48, with 45a (run in scratch). Stage B, after owner review: the references and the comparison. **Done 2026-11-04** (Section 4, "C2 Stage A result" and "C2 Stage B result"): the grid 3,372 of 3,372 under the amended covariance rule; the edge cases all pass | Stata and R agree under the decision rule for every model and SE case; every reference file is recorded in `SHA256SUMS` |
| C3 | `countreg_fit()`: estimation, SEs, IRRs, margins, the frequency table, the outcome and exposure rules, the existence checks, the $\alpha$ boundary (D7); tests 1, 2, 4, 5 and 7; script 49 | Those tests pass, and every Monte Carlo indicator agrees. **Done 2026-11-04** (Section 4, "C3 result"): 113 tests, 4,775 expectations; script 49: 32,500 of 32,500 indicators and 9,000 of 9,000 statistics |
| C4 | The jamovi layer (`poissonreg.*.yaml`, `nbreg.*.yaml`, the two `.b.R` files and `R/countreg_layer.R`), tests 3, 6, 8 and 9, the Data Library entry for `sim_count.omv`, the CRAN name check (CD11) | Tests pass; the module builds and installs into 2.7.41 (hard rules 2 and 7). **Done 2026-11-04** (Section 4, "C4 result"): 710 tests, 0 failed; built and installed |
| C5 | The UI suite: `uitest/clickthrough_poissonreg.yaml` and `clickthrough_nbreg.yaml` (Section 7), in 2.7.41 and 28.14 | Every check passes in both series. **Done 2026-11-05** (Section 4, "C5 result"): 2,144 of 2,144 checks in each series |
| C6 | Fresh-clone verification by a new subagent. **Passed 2026-11-05** at `abe304f` (Section 4, "C6 result" and "Rerunning the pipeline (C6)"): 716 tests, 0 failed; 2,187 of 2,187 checks in each series | The independent run agrees |
| C7 | Release 0.7.0 (CLAUDE.md, "Releasing a version"): versions, README (known behaviors, the bridges, the R equivalent block), NEWS. `DESCRIPTION` and `0000.yaml` 0.7.0, the README for all seven analyses, NEWS, and C6's documentation findings fixed; merged into `main` by fast-forward and tagged `release-0.7.0` | The release gate passes; the owner approves. **Passed 2026-11-06** at `42475b9` (Section 4, "C7 result"): 716 tests, 0 failed; 2,187 of 2,187 checks in each series; approved by the owner and pushed 2026-11-06 |
| Z0 | Zero inflation, exploration: Stata's `zip` and `zinb`, R's `pscl::zeroinfl` (pinned in the validation library in Z0; a reported comparison only), the inflation equation's existence conditions, the Vuong test's status. **Done 2026-11-06** (Section 9); approved and ZD1 to ZD10 settled by the owner the same day | Findings recorded; decisions listed |
| Z1 | The zero-inflated specification (Section 9, Z1): options, panel, results, footnotes, Notices and rejections, the R equivalent plan, scripts 50 to 54, tests Z1 to Z10, click-through items Z1 to Z14. **Approved 2026-11-06**; the seven choices settled, choice 6 changed (Section 9, Z1, "Choices made in Z1") | Approved by the owner |
| Z2 | References for ZIP and ZINB on `late_payments_zi`: scripts 50 to 53 (Section 9, Z1). **Done 2026-11-06** (Section 9, "Z2 Stage A result", "Z2 Stage B result"): the grid 7,109 of 7,109, the MEM check 82 of 82, the edge cases 889 of 889; 27 reference files in `SHA256SUMS` | Agreement under the decision rule |
| Z3 | The estimator's second equation | Tests and Monte Carlo pass. **Done 2026-11-06** (Section 9, "Z3 result"): 100 zero-inflation tests, the full suite 816 tests, 0 failed; script 54's 53,444 indicators and 12,990 statistics agree. **Changed 2026-11-07** ("Changes after Z3"): the full suite 823 tests, 0 failed; script 54's rerun, 53,192 indicators and 12,945 statistics, agrees with no package fit moved; script 55's 2,000 data sets agree |
| Z4 | The jamovi layer: the inflation predictors and link | Tests pass; builds and installs. **Done 2026-11-07** (Section 9, "Z4 result"): the supplier inside the CollapseBox works in both series; the full suite 850 tests, 0 failed; built and installed into 2.7.41 |
| Z5 | The UI suite for zero inflation | Both series pass. **Done 2026-11-07** (Section 9, "Z5 result"): all seven item files, 2,764 of 2,764 checks in 2.7.41 and in 28.14 |
| Z6 | Fresh-clone verification | Agrees. **Passed 2026-11-08** at `247ff21` (Section 9, "Z6 result" and "Rerunning the pipeline (Z6)"): every rerun output reproduced; 850 tests, 0 failed; 2,764 of 2,764 checks in each series |
| Z7 | Release 0.8.0 (0.7.0 was released without zero inflation) | The gate passes; the owner approves. **Gate passed 2026-11-08** at `d25baac`, tagged `release-0.8.0` (Section 9, "Z7 result"): 850 tests, 0 failed; 2,764 of 2,764 checks in each series. **Approved by the owner 2026-11-08** |

At every phase, Claude Code commits only when the owner asks, and pushes only when the owner explicitly says to push.

---

## 7. Click-through items (`uitest/clickthrough_poissonreg.yaml`, `clickthrough_nbreg.yaml`; written in C5)

Expected values from the estimator or the references (CLAUDE.md, "UI suite"); every message holding counts or values from the data checked through `text_source` (fractional regression's D11). For each analysis unless marked:
1. The defaults on `sim_count` (late_payments on x1, x2, f1, with months_observed as the exposure): every visible table, and the selected SE radio button (`radio_checked`: Robust for Poisson, Model-based for NB2).
2. Each SE type, and Clustered with cluster_id (the Clusters column).
3. Probability weights under Robust and Clustered; under Model-based, the rejection.
4. The offset ln(months) in place of the exposure (the same tables); both set (the rejection).
5. An exposure with a zero (the rejection naming the count).
6. IRRs, AMEs, MEMs and predictive margins switched on and off: values unchanged elsewhere.
7. The frequency table: the rows to "K or more", with and without weights.
8. Poisson: the Goodness of Fit table, and its blank rows under weights. NB2: the Dispersion table and the Overdispersion Test, and the test's blank row under Robust.
9. A factor level all at 0: the WARNING naming the level and the number of rows; the reference level all at 0.
10. A covariate split: the rejection.
11. Non-integer outcome: Poisson's INFO Notice and empty frequency table; NB2's rejection.
12. NB2 on y_det: the boundary Notice, α = 0, the test χ̄² 0, p 1.
13. Confidence level 90%; the confidence interval off.
14. Few clusters: the WARNING.
15. jamovi's data-level weights: the Notice.
16. Syntax mode: the call shown, then run in R, reproducing the tables (headless, test 3).
17. A file saved and reopened: the same results.
18. A timed item: one full fit, as fractional regression's item 22.

---

## 8. Acceptance

Version 0.7 is complete when:
- every test and decision rule in Sections 4 and 5 passes, for both models;
- the Monte Carlo designs agree with the R reference on every interval indicator and every statistic;
- every UI-suite item passes in both jamovi series;
- the independent verification of Phase C6 agrees;
- the owner approves the release.

---

## 9. Phase 2: zero inflation

The zero-inflated Poisson model (ZIP) in Poisson Regression and the zero-inflated NB2 model (ZINB) in Negative Binomial Regression (C1-Q1, design A), as Stata's `zip` and `zinb`. This section holds phase 2's material; Z1 wrote the specification into it (approved 2026-11-06).

### Z0: feasibility and exploration (2026-11-06)

**Status: done and approved (owner, 2026-11-06); ZD1 to ZD10 settled as recommended, with three additions (below).** No module code was written and jamovi stayed closed.

**Sources.** Every Stata behavior cited here comes from `validation/exploration/z0_stata_zi.do`, run in Stata 19 SE in batch mode on 2026-11-06 (190.5 s). Every R result comes from three scripts run in R 4.5.3 from the repository root:
- `validation/exploration/z0_zi_lib.R`: the hand-written ZIP and ZINB likelihood (below), with the margins and the tests; sourced by the other two;
- `validation/exploration/z0_r_zi.R` (22 s): every Stata case refitted by hand and by `pscl::zeroinfl`, the margins, the tests, and the existence cases with their classification by linear programming;
- `validation/exploration/z0_r_mc.R` (268 s): the Monte Carlo of question c.

All of them write only to the folder named by `Z0_OUT`, here `%USERPROFILE%\Desktop\jamovi_dev\z0_work`, outside the repository:
- the do-file: `z0_stata_zi_run.log`, `z0_data.dta` (the data with the drawn outcomes and the edge variables) and `z0_stata_results.dta` (long form: part, case, quantity, term, value, strvalue);
- `z0_r_zi.R`: `z0_r_compare.csv` (Stata against the hand-written fit: case, quantity, term, stata, r, diff) and `z0_r_behavior.csv` (case, tool, item, value, text);
- `z0_r_mc.R`: `z0_mc_reps.csv` and `z0_mc_summary.csv`.

The batch log was scanned and deleted as CONVENTIONS 7 says. A number is followed by its source: **[zst: case, quantity]** (`z0_stata_results.dta`), **[zcmp: case, quantity]** (`z0_r_compare.csv`, the largest difference when a group is cited), **[zbeh: case, tool, item]** (`z0_r_behavior.csv`) and **[zmc: process, column]** (`z0_mc_summary.csv`).

**The R validation library gains `pscl` 1.5.9** (Posit snapshot 2026-10-23; its imports are all base or recommended packages, MASS 7.3-65 from R's own library), added to `validation/r_validation_packages.csv` in Z0. The library was rebuilt with `00_setup_r_validation_lib.R`: 64 of 64 packages at their versions, jmvcore 2.7.35, the main library unchanged (8.6 s, `pscl` the only install). `z0_r_zi.R`'s namespace check passed (20 packages from the library, 11 base or recommended).

**The data.** The main fits use the bundled `sim_count` unchanged: `late_payments_zi` on x1, x2 and f1 with `exposure(months_observed)`, and the inflation equation x2 and f1, which is the design of Section 4 ("Simulated data"): $\pi = \Lambda(-1.2 + 0.6x_2 - 0.5\,\text{High})$, mean 0.223 over the rows [zst: rows, mean_pi_true]. The do-file draws three more outcomes on sim_count's mean $\mu = \text{months}\exp(-2.934827518208 + 0.5x_1 - 0.4x_2 + 0.3\,\text{Middle} + 0.6\,\text{High})$ (the intercept script 49 asserts), with Stata's generator from seed **47261027**:

| Outcome | Draw | Zeros | Mean | Variance |
|---|---|---|---|---|
| `late_payments` | sim_count's NB2 outcome, no inflation | 908 | 1.938 | 13.54 |
| `late_payments_zi` | sim_count's zero-inflated outcome | 1,112 | 1.588 | 11.98 |
| `y_pois` | Poisson($\mu$), no inflation | 593 | 2.008 | 6.67 |
| `y_zip` | 0 with probability $\pi$, Poisson($\mu$) otherwise | 876 | 1.665 | 6.09 |
| `y_few` | `late_payments_zi` + 1 at 90% of its zeros | 110 | 2.089 | 10.64 |

[zst: rows, zeros_* mean_* var_*]. The edge variables are deterministic: `dpos` (1 in the 103 rows with row number divisible by 10 and `late_payments_zi` > 0), `dzero` (the 97 such rows with `late_payments_zi` = 0), `x_zint` ($e^{x_2}$ on the zeros, 0 elsewhere), `x_zpos` (0 on the zeros, $e^{x_1}$ elsewhere), `f4` (f1 with a fourth level on the `dzero` rows), `f4p` (the same on the `dpos` rows), `oz` ($0.3x_1$, an arbitrary inflation offset), `y_nozero` (`late_payments_zi` + 1) and `y_allzero`.

#### a. The models, estimates and variances

**The model.** For row $i$, $\eta_i = x_i'\beta + o_i$ (the count equation, with the exposure or offset) and $\zeta_i = z_i'\gamma + o^z_i$ (the inflation equation, with its own offset); $\mu_i = e^{\eta_i}$ and $\pi_i = F(\zeta_i)$, $F$ the logistic or the normal cdf. With $p_{0i}$ the count model's $\Pr(y = 0)$, $e^{-\mu}$ or $(1 + \alpha\mu)^{-1/\alpha}$, and $P_i(k)$ its $\Pr(y = k)$:
$$\Pr(y_i = 0) = \pi_i + (1 - \pi_i)p_{0i}, \qquad \Pr(y_i = k) = (1 - \pi_i)P_i(k),\ k > 0, \qquad E(y_i) = (1 - \pi_i)\mu_i.$$
$\pi$ is the probability of a "structural" zero, a row that could not have a positive count. Stata's `e(b)` has the equations `<depvar>` (count), `inflate` and, for ZINB, `/lnalpha`, in that order [zst: zip_oim, b; zinb_oim, b].

**The hand-written reference** (`z0_zi_lib.R`). Per row, the log likelihood and its first and second derivatives in $(\eta, \zeta, a)$, $a = \ln\alpha$, chained to the parameters through $x$ and $z$:
- **positive counts:** $\ln(1 - F(\zeta)) + \ln P(y)$, whose derivatives separate: in $\zeta$, $-F$ and $-F(1 - F)$ (logit) or $-h$ and $-h(h - \zeta)$ with $h = \phi(\zeta)/\{1 - \Phi(\zeta)\}$ (probit); in $(\eta, a)$, Section 1's Poisson and NB2 derivatives in the stable sums;
- **zeros:** $\ln L$ with $L = F + (1 - F)p_0$, computed as a log-sum-exp; with $\ell_j = L_j/L$ and $\ell_{jk} = L_{jk}/L - \ell_j\ell_k$, $L_\zeta = f(1 - p_0)$, $L_{\zeta\zeta} = f'(1 - p_0)$, $L_\eta = (1 - F)p_{0,\eta}$, $L_{\zeta\eta} = -f\,p_{0,\eta}$ and the same in $a$; $\ln p_0$ has the derivatives $-\mu$ (Poisson) or $-\mu/(1 + \alpha\mu)$, $-\mu/(1 + \alpha\mu)^2$, $m\{\ln(1 + \alpha\mu) - \alpha\mu/(1 + \alpha\mu)\}$ and $\alpha\mu^2/(1 + \alpha\mu)^2$ (NB2), the third by its series below $\alpha\mu = 10^{-3}$.
- **Checked against numerical derivatives** of the analytic score (`numDeriv`), at the estimate and at a shifted point, for ZIP and ZINB, logit and probit, and ZINB with an inflation offset: the observed information within $1.1 \times 10^{-10}$ (relative to its largest element) and the score within $4.2 \times 10^{-8}$, `numDeriv`'s own accuracy [zbeh: *, hand, info_vs_numderiv_*, score_vs_numderiv_*].
- **Newton** with step-halving, from the Poisson fit, a logit of $y = 0$ on $z$ shifted down by 1, and $\ln\alpha = 0$: 6 to 9 iterations to $g'I^{-1}g < 10^{-24}$ in every main case [zbeh: *, hand, iterations]. Started from Stata's estimates it reaches the same maximum, within $10^{-12}$ in $\ell$, except in `zinb_ioff` (below) [zbeh: *, hand_from_stata].
- **Variances:** $I^{-1}$; robust $\frac{n}{n-1}I^{-1}(\sum_i s_is_i')I^{-1}$; clustered $\frac{G}{G-1}$ on the cluster sums, the scores weighted, as Section 1.

**Agreement with Stata at the tight tolerances** (`tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`), over 13 ZIP and 12 ZINB fits (OIM, robust, clustered, weighted robust, weighted clustered; probit with model-based and robust SEs; offset in place of exposure; `inflate(_cons)` with logit and probit; the same variables in both equations; a variable only in the inflation equation; and for ZIP the inflation offset) [zcmp: zip_* and zinb_*, without `zinb_ioff` and the default-tolerance fits]:

| | $b$ | $\hat V$ diagonal | $\hat V$ off-diagonal (correlation scale) | $\ell$ |
|---|---|---|---|---|
| ZIP | $1.6 \times 10^{-11}$ | $3.2 \times 10^{-12}$ | $1.9 \times 10^{-12}$ | $1.4 \times 10^{-16}$ |
| ZINB | $8.7 \times 10^{-10}$ | $3.6 \times 10^{-10}$ | $3.2 \times 10^{-10}$ | $1.6 \times 10^{-16}$ |

The largest ZINB differences are in `zinb_same` (the same variables in both equations) [zcmp: zinb_same, b].

**What Stata does:**
- **`inflate()` is required:** without it, "option inflate() required", r(198) [zst: noinflate]. `inflate(_cons)` is intercept-only inflation; `inflate(varlist, offset(v))` the inflation offset; `inflate(varlist, noconstant)` is accepted although the help file does not list it (10 parameters, no inflation constant) [zst: zip_noconst_inf].
- **Exposure and offset:** `exposure(months)` and `offset(ln months)` give the same fit within $9.9 \times 10^{-16}$ [zcmp: zip_off, b]; both together, "cannot specify both exposure() and offset()", r(198) [zst: exp_and_off].
- **The inflation offset** enters $\pi$: `predict, xb equation(inflate)` minus the same with `nooffset` equals `oz` within $2.2 \times 10^{-16}$ [zst: zip_ioff, xb_inflate_includes_oz].
- **`probit`** changes only the inflation link. With `inflate(_cons)` the two links give the same $\ell$ ($-3234.339799$ for ZIP, $-2885.168226$ for ZINB), a reparameterization of one probability [zst: zip_icons, zip_icons_prb, ll]. With x2 and f1 in the inflation equation they differ slightly: ZIP $\ell$ $-3214.4822$ (logit) and $-3214.4682$ (probit), ZINB $-2880.3543$ and $-2880.4872$; the average $\pi$ is 0.409827 and 0.409821 (ZIP) [zst: zip_oim, zip_prb_oim, pi_mean].
- **Weights:** probability weights with `vce(robust)` or `vce(cluster)`; with `vce(oim)`, "pweights not allowed with option vce(oim)", r(198) [zst: zip_pw_oim]. Frequency weights are accepted [zst: zip_fw].
- **The model test** `e(chi2)` (LR, or Wald under robust SEs) tests the count equation's slopes only (df 4), against $\ell_0$, the fit with the count equation reduced to its constant **and the inflation equation kept whole**: $-3860.149128$ (ZIP) and $-3066.478603$ (ZINB), reproduced by hand [zst: zip_oim, ll_0; zinb_oim, ll_0].
- **Convergence at the default tolerances** falls short of the decision rule: $4.8 \times 10^{-6}$ (ZIP, the inflation constant) and $2.6 \times 10^{-4}$ (ZINB, inflate:2.f1) relative in $b$, and $3.1 \times 10^{-5}$ in ZINB's $\hat V$ [zcmp: zip_default, zinb_default]. Z2's references use the tight tolerances and are polished by Newton steps, as C2's were.
- **A silent wrong answer in `zinb` with an inflation offset** (`zinb_ioff`, `inflate(x2 i.f1, offset(oz))`): rc 0, `e(converged)` 1 after 7 iterations, no message, at $\ell = -2882.8557$ with the inflation coefficient of High income at $-42.70$ (its SE $6.4 \times 10^{8}$; rank($\hat V$) 1). That is a ridge on which $\pi \to 0$ for every High-income row. The maximum, which the hand-written Newton and `zeroinfl` both reach from their own starts, is finite and **0.842 higher** ($\ell = -2882.0135$; the coefficient $-0.361$, SE 0.481; $\ln\alpha$ 0.024 against Stata's 0.306) [zst: zinb_ioff; zbeh: zinb_ioff, stata, ll_gap_below_max; zbeh: zinb_ioff, pscl_tight]. Newton started at Stata's point stays on the ridge, so the ridge is a local supremum at infinity. `zip` with the same offset reaches the maximum [zcmp: zip_ioff].

**`pscl::zeroinfl` 1.5.9** (its controls: `method = "BFGS"`, `maxit = 10000`, `EM = FALSE`, the default `reltol`) [zbeh: pscl, pscl, control_defaults]:
- **Estimates:** at its defaults within $1.0 \times 10^{-5}$ (ZIP) and **$3.6 \times 10^{-3}$ (ZINB)** of the maximum, whose $\ell$ it misses by only $5.7 \times 10^{-8}$; with `reltol = 1e-15`, within $1.4 \times 10^{-8}$ and $4.8 \times 10^{-7}$ [zbeh: zip_oim, zinb_oim, pscl_default, pscl_tight].
- **Model-based SEs:** from `optim`'s finite-difference Hessian, within $7.5 \times 10^{-7}$ (ZIP) and $2.4 \times 10^{-5}$ (ZINB at its defaults; $1.0 \times 10^{-6}$ tight), at the edge of the decision rule. ZINB's $\ln\alpha$ is $-\ln\theta$, with `SE.logtheta`.
- **Robust and clustered SEs:** `sandwich()` × $n/(n-1)$ and `vcovCL(type = "HC0", cadjust = TRUE)` match ZIP's within $1.5 \times 10^{-6}$ and $1.9 \times 10^{-6}$, the bread being the numerical Hessian. **For ZINB, both omit $\theta$'s row and column, as on `glm.nb` (CD2), and the robust SEs are off by up to 56% and the clustered by 59%** [zbeh: zinb_oim, pscl_*, max_rel_se_robust_vs_hand].
- **Weights** are frequency weights in its likelihood, so the point estimates equal the probability-weighted ones (within $2.4 \times 10^{-6}$), with "non-integer #successes in a binomial glm!" from its starting `glm` [zbeh: zip_pw, pscl_default].
- **The inflation offset** goes in the zero part of the formula, `y ~ x + offset(log(e)) | z + offset(oz)`; it reaches the maximum in `zinb_ioff` [zbeh: zinb_ioff, pscl_tight, ll_minus_hand].
- **`pscl::zeroinfl` is a reported comparison only, not a reference** (settled by the owner, 2026-11-06), as `brant::brant` was for the ordered analysis (ORDINAL_SPEC, OD1): its ZINB estimates are $3.6 \times 10^{-3}$ off at its defaults, its SEs come from a finite-difference Hessian, and `sandwich()` and `vcovCL()` omit $\theta$'s row and column. The R reference is the hand-written likelihood; Z2 reports `zeroinfl` at `reltol = 1e-15` beside it, unjudged (Z1, "The validation pipeline").

#### b. Margins

Stata's `predict` after `zip` and `zinb` (their help files, Stata 19): `n`, the default, $(1 - \pi)\mu$ with the exposure; `ir`, the same without it; `pr`, **$\pi$, "the probability of a degenerate zero"** ("Note that pr is not equivalent to pr(0)"); `pr(n)`; `pr(a,b)`; `xb`, the count equation with its offset; `xb equation(inflate)`. The count-part mean $\mu$ has no statistic of its own: `margins, expression(exp(predict(xb)))` gives it.

The derivatives, for a covariate $x_j$ with coefficient $\beta_j$ in the count equation and $\gamma_j$ in the inflation equation (0 where it is absent), $f = F'$:
- $\partial E(y)/\partial x_j = (1 - \pi)\mu\beta_j - f\gamma_j\mu$;
- $\partial\Pr(y = 0)/\partial x_j = f\gamma_j(1 - p_0) + (1 - \pi)p_0\,\partial\ln p_0/\partial\eta\,\beta_j$;
- $\partial\pi/\partial x_j = f\gamma_j$; $\partial\mu/\partial x_j = \mu\beta_j$.

For a factor, the average discrete change from the reference level, the level set in both equations. The hand-written margins reproduce `margins` on ZIP and ZINB (OIM and robust), probit ZIP, and `zip_b`/`zinb_b` (x1 only in the count equation, x2 only in the inflation equation, f1 in both) [zcmp: margin_*]:
- the four averages within $4.2 \times 10^{-14}$, their SEs within $1.2 \times 10^{-9}$; predictive margins by f1 within $1.9 \times 10^{-15}$, SEs $1.8 \times 10^{-10}$;
- the AMEs within $1.3 \times 10^{-7}$ and their SEs within $1.6 \times 10^{-7}$, the error of `margins`' numerical derivatives (the hand-written Jacobian is Richardson's).

On `late_payments_zi` [zst: <case>_m_*]:

| | ZIP | ZINB |
|---|---|---|
| $E(y)$ | 1.548 (0.041) | 1.592 (0.063) |
| $\Pr(y = 0)$ | 0.551 (0.010) | 0.556 (0.010) |
| $\pi$ | 0.410 (0.016) | 0.204 (0.042) |
| $\mu$ | 2.376 (0.048) | 1.881 (0.109) |
| AME of x1 (count only) on $E(y)$ | 0.749 (0.037) | 0.800 (0.073) |
| AME of x2 (both) on $E(y)$ | $-0.817$ (0.037) | $-0.798$ (0.060) |
| of which through $\pi$ ($\partial\pi/\partial x_2$) | 0.070 (0.011) | 0.062 (0.019) |

With x2 only in the inflation equation (`zip_b`), its AME on $E(y)$ is $-0.343$ (0.023), all of it through $\pi$ [zst: zip_b_m_n_ame].

#### c. Is zero inflation needed? The tests

**Stata 19 refuses the Vuong test.** `zip, vuong` and `zinb, vuong` stop with "Vuong test is not appropriate for testing zero inflation. Specify option forcevuong to perform the test anyway.", r(498) [zst: zip_vuong, zinb_vuong]. `forcevuong` computes it, only for model-based SEs without constraints ("The Vuong statistic cannot be computed with constraints(), vce(cluster), or vce(robust)", r(499) [zst: zip_forcev_rob]) and not with weights other than frequency weights (`zip.ado` line 96, read; not run). Stata's note `j_vuong.sthlp` (version 1.0.1, 25sep2017, read 2026-11-06) gives the reason for the refusal. Greene (1994) applied Vuong's (1989) test for nonnested models to zero inflation, but Wilson (2015) showed that the test does not apply there: the plain count model is the zero-inflated model with an inflation probability of 0, a point on the boundary of the parameter space, so the two models are nested and the test's regularity conditions fail. The statistic is then not standard normal under the null, and its true distribution is not known, so it cannot be used for inference. *Note (Q0 of 1.4.1, 2026-12-05): this passage paraphrases the note, which it had quoted at length until 1.4.1 (the copying audit, D5); Stata's printed messages above are output and stay verbatim.* The note points to information criteria instead (`[R] zip`, example 2). The statistic is $\sqrt n\,\bar m/s_m$ with $m_i$ the per-row difference of the ZIP and Poisson log likelihoods, reproduced within $3.9 \times 10^{-8}$ [zcmp: zip_forcev, vuong].

**Other tools:**
- `zinb`'s option `zip` prints the LR test of ZINB against ZIP, "Likelihood-ratio test of alpha=0: chibar2(01) = 668.26 Pr>=chibar2 = 0.0000" (`e(chi2_cp)`), the boundary test of CD4; not under robust SEs [zst: zinb_zipopt, zinb_zipopt_rob]. At $\alpha \to 0$ it prints $1.7 \times 10^{-4}$ with "convergence not achieved", as `nbreg` does (CD9) [zst: yzip_zinb_zipopt].
- `lrtest` refuses ZIP against Poisson and ZINB against ZIP ("test involves different estimators: zip vs. poisson", r(498)); with `force` it treats the inflation parameters as ordinary restrictions, $\chi^2(4)$ [zst: lr_zip_pois, lr_zip_pois_force].
- `estat ic` runs after any fit, robust and weighted included, as after `poisson` (CD4) [zst: zip_rob_ic, zip_pw_ic].

**The literature** (citations confirmed from bibliographic records and abstracts on 2026-11-06; the papers were not read in full, except where Stata's note quotes them):
- Vuong, Q. H. (1989), "Likelihood ratio tests for model selection and non-nested hypotheses", *Econometrica* 57, 307–333; Greene, W. H. (1994), working paper EC-94-10, NYU Stern, which proposed it for zero inflation (both as cited by Stata).
- **Wilson, P. (2015), "The misuse of the Vuong test for non-nested models to test for zero-inflation", *Economics Letters* 127, 51–53, doi:10.1016/j.econlet.2014.12.029:** a zero-inflated model and its parent are neither strictly nor partially non-nested in Vuong's sense, and the zero-inflation parameter sits on the boundary, so the statistic is not standard normal.
- **van den Broek, J. (1995), "A score test for zero inflation in a Poisson distribution", *Biometrics* 51(2), 738–743, doi:10.2307/2532959:** a score test of a constant mixing probability, $\chi^2(1)$, with covariates in the Poisson mean.
- Jansakul, N. and Hinde, J. P. (2002), "Score tests for zero-inflated Poisson models", *Computational Statistics & Data Analysis* 40(1), 75–96; Ridout, M., Hinde, J. and Demétrio, C. G. B. (2001), "A score test for testing a zero-inflated Poisson regression model against zero-inflated negative binomial alternatives", *Biometrics* 57, 219–223.
- He, H., Zhang, H., Ye, P. and Tang, W. (2019), "A test of inflated zeros for Poisson regression models", *Statistical Methods in Medical Research* 28(4), 1157–1169: observed against expected zeros under the Poisson model, without fitting ZIP.
- Wilson, P. and Einbeck, J. (2019), "A new and intuitive test for zero modification", *Statistical Modelling* 19(4), 341–361, doi:10.1177/1471082X18762277: the number of zeros, Poisson-binomial under the null.

**What the data show.** On the bundled and drawn outcomes [zbeh: tests_*]:

| Outcome (truth) | Pair | LR | Vuong z | AIC: with / without | BIC: with / without | Zeros: observed / without / with inflation |
|---|---|---|---|---|---|---|
| `late_payments_zi` (ZINB-like) | ZIP / Poisson | 1,029.2 | 9.47 | 6,447.0 / 7,468.1 | 6,497.4 / 7,496.1 | 1,112 / 798.0 / 1,102.8 |
| | ZINB / NB2 | 14.88 | 1.90 | 5,780.7 / 5,787.6 | 5,836.7 / 5,821.2 | 1,112 / 1,095.9 / 1,112.8 |
| | ZINB / NB2, `inflate(_cons)` | 5.26 ($\bar\chi^2_{01}$ $p$ = 0.011) | 1.10 | 5,784.3 / 5,787.6 | 5,823.5 / 5,821.2 | |
| `late_payments` (NB2, no inflation) | ZIP / Poisson | 678.4 | 7.64 | 7,441.0 / 8,111.4 | 7,491.4 / 8,139.4 | 908 / 644.2 / 886.9 |
| | ZINB / NB2 | 2.22 | 0.66 | 6,533.2 / 6,527.4 | 6,589.2 / 6,561.0 | 908 / 906.1 / 905.7 |
| `y_pois` (Poisson) | ZIP / Poisson | 3.79 | 0.69 | 5,943.1 / 5,938.9 | 5,993.5 / 5,966.9 | 593 / 613.2 / 615.4 |
| `y_zip` (ZIP) | ZIP / Poisson | 254.4 | 6.34 | 5,602.2 / 5,848.6 | 5,652.6 / 5,876.6 | 876 / 743.0 / 876.6 |

- **ZIP against Poisson flags overdispersion as zero inflation:** on `late_payments`, which has none, LR 678 and Vuong 7.6. The comparison that isolates inflation is ZINB against NB2, where the same data give LR 2.2 and Vuong 0.66.
- **van den Broek's score test is erratic with covariates:** its weights $1/p_{0i} = e^{\mu_i}$ make it hinge on the zeros in the rows with the largest means. It gives $\chi^2 = 1{,}993$ on `late_payments_zi` (a zero in a row with $p_0 = 5 \times 10^{-11}$) but $p = 0.71$ on `y_zip`, whose zero inflation is real and gives LR 254 [zbeh: tests_yzip_zip, score_vdB].

**The Monte Carlo** (`z0_r_mc.R`; 500 replications of 1,000 rows per process; sim_count's design for $\mu$ and $\pi$, fresh x1, x2 ~ N(0, 1), f1 with sim_count's shares, months on 6..36; R seeds $47361027 + 1000(k - 1) + r$): the share of replications in which each statistic says "zero inflation" at 5% [zmc]:

| Statistic (says "inflation" when) | P: no inflation | ZIP | NB2: no inflation | ZINB |
|---|---|---|---|---|
| **ZIP against Poisson** | | | | |
| LR, `inflate(_cons)`, $\bar\chi^2_{01}$ at 5% | 0.052 | 1.000 | 1.000 | |
| LR, inflation x2 and f1, $\chi^2(4)$ at 5% | 0.060 | 1.000 | 1.000 | |
| Vuong z > 1.645, `inflate(_cons)` | 0.000 | 1.000 | 1.000 | |
| Vuong z > 1.645, inflation x2 and f1 | 0.110 | 1.000 | 1.000 | |
| van den Broek, $\chi^2(1)$ at 5% | 0.002 | 0.508 | 0.636 | |
| AIC lower with inflation: `_cons` / x2 and f1 | 0.062 / 0.098 | 1.000 / 1.000 | 1.000 / 1.000 | |
| BIC lower with inflation: `_cons` / x2 and f1 | 0.008 / 0.000 | 1.000 / 1.000 | 1.000 / 1.000 | |
| Observed / predicted zeros under Poisson (mean) | 0.999 | 1.190 | 1.444 | |
| **ZINB against NB2** | | | | |
| LR, `inflate(_cons)`, $\bar\chi^2_{01}$ at 5% | | | 0.060 | 0.436 |
| LR, inflation x2 and f1, $\chi^2(4)$ at 5% | | | 0.082 | 0.820 |
| Vuong z > 1.645, `inflate(_cons)` | | | 0.002 | 0.038 |
| Vuong z > 1.645, inflation x2 and f1 | | | 0.082 | 0.772 |
| AIC lower with inflation: `_cons` / x2 and f1 | | | 0.094 / 0.138 | 0.524 / 0.876 |
| BIC lower with inflation: `_cons` / x2 and f1 | | | 0.010 / 0.000 | 0.140 / 0.052 |
| Observed / predicted zeros under NB2 (mean) | | | 1.000 | 1.015 |

The Monte Carlo SE of a share near 0.05 is 0.010. The zeros averaged 30.9%, 45.3%, 44.6% and 56.1% of the rows. Under the processes without inflation, most fits with inflation end on the boundary $\pi \to 0$ (786 of 1,000 ZIP fits on P data and 600 of 2,000 ZINB fits on NB2 data stopped at the iteration limit or stalled; 51 of 1,000 on ZINB data); their $\ell$ approaches the boundary value from below, so their LR statistics are, if anything, slightly small [zmc: not_converged].

- **The LR test of intercept-only inflation against the boundary mixture $\bar\chi^2_{01}$ holds its size** (0.052 on Poisson data, 0.060 on NB2 data), the boundary result for a mixing probability at 0 (inferred from the size, as for $\alpha = 0$ in CD4). With covariates in the inflation equation, the naive $\chi^2(4)$ is a little liberal (0.060 and 0.082) and has no theoretical footing: under the null the inflation slopes are not identified and the constant is on the boundary.
- **The Vuong test is mis-sized in both directions and weak where it matters:** 0.000 and 0.002 with `inflate(_cons)` (it can hardly reject), 0.110 with covariates on Poisson data, and power 0.038 against ZINB with `inflate(_cons)`, where the LR test has 0.436. This is Wilson's point in numbers.
- **van den Broek's score test is undersized (0.002) and weak** (0.508 against ZIP, where every other statistic has 1.000), for the reason above.
- **Every ZIP-against-Poisson statistic rejects on NB2 data without inflation** (1.000): it detects overdispersion. Only the ZINB-against-NB2 comparison separates the two.
- **AIC** chooses inflation 6% to 14% of the time when there is none, and catches ZINB's modest inflation 52% (`_cons`) and 88% (covariates) of the time; **BIC** almost never chooses it wrongly but catches it only 5% to 14% of the time.
- **Observed against predicted zeros** shows the excess plainly (1.190 and 1.444 under Poisson) but cannot tell inflation from overdispersion either; under NB2 the excess left by ZINB data is small (1.015), which is why every test has little power there.

**Recommendation (ZD4).** Show no Vuong test and no score test. When inflation is on, add a **Zero Inflation** table that compares the model with its version without inflation on the same rows: the log likelihood, AIC and BIC of each (AIC and BIC hidden under weights, CD4), the observed zeros and each model's predicted zeros, and the average $\pi$. Add the **LR test** against the model without inflation only under model-based SEs without weights (CD4), with the $\bar\chi^2_{01}$ $p$-value when the inflation equation is the constant alone, and with the statistic but a blank $p$ and a footnote when it has predictors (CONVENTIONS 3: no standard reference distribution). In Negative Binomial Regression the Overdispersion Test then compares ZINB with ZIP, as `zinb, zip` does. A footnote in Poisson Regression says that excess zeros against Poisson can be overdispersion, and points to Negative Binomial Regression. Details and alternatives: ZD4.

#### d. Existence and identification

**Three ways the maximum fails to exist, and one way a fit goes wrong:**
1. **The count equation**, at any $\pi$ and $\alpha$: Section 1's condition, some $d \ne 0$ with $X_+d = 0$ and $X_0d \le 0$. Along it each zero row's $\ln\{\pi + (1 - \pi)p_0\}$ rises as $p_0 \to 1$, and the positive rows do not change.
2. **The inflation equation:** some $d \ne 0$ with $Z_+d \le 0$ and $Z_0d \ge 0$, not all zero. Along it every positive row's $\ln(1 - F)$ and every zero row's $\ln\{F + (1 - F)p_0\}$ is nondecreasing, and one at least rises, so $\ell$ has no maximum. **This is the binary analysis's separation condition applied to the indicator of $y = 0$** (derived here, not taken from a source; confirmed by linear programming on every case below). It differs from the count equation's: `x_zpos` (0 at the zeros, positive elsewhere) is finite in the count equation and infinite in the inflation equation.
   **Corrected after script 54's rerun (the owner, 2026-11-06): the condition above is the two-sided case of a wider one.** Inflation-side non-existence also arises from **one-sided separation**: some $d$ with $z_i'd \le 0$ for every positive count and $z_i'd > 0$ for some zeros, the other zeros unrestricted, along which $\ell$ can keep rising.
   - Along $d$, the zeros with $z_i'd > 0$ go to $\pi = 1$ and contribute $\ln 1 = 0$. The rows with $z_i'd < 0$ go to $\pi \to 0$: a positive count loses nothing ($\ln(1 - F) \to 0$), and a zero falls to $\ln p_0$, losing its inflation. With a constant in the inflation equation, a small shift of it sends the rows on the boundary hyperplane to $\pi \to 0$ as well. So the limit is $\ell$ of the fit without inflation on the rows not sent to $\pi = 1$ (derived here; checked numerically in Z4).
   - The condition on the positive counts is necessary: a direction that sends a positive count to $\pi \to 1$ sends $\ell \to -\infty$. The one-sided condition is not sufficient: when that limit lies below the fit, the fit can be a finite maximum. In the two-sided case ($Z_0d \ge 0$), no zero loses anything, and $\ell$ rises along $d$ whatever the data.
   - **The example** is script 54's design B replication 293. The 30 zeros with the largest x2 in each income group (22 Low, 7 Middle, 1 High), each above its group's largest x2 among the positive counts, go to $\pi = 1$; all 861 positive counts go to $\pi \to 0$. The limit, NB2 on the other 1,970 rows, is $\ell = -2859.0194659$, for either link. That is 0.92 above the converged, identified interior fit with the probit link ($-2859.9399878$) and 0.80 above it with the logit ($-2859.8171082$).
   - **Stata's `zinb`**, at tolerance, ltolerance and nrtolerance $10^{-14}$, ends at that interior point with rc 0 and `e(converged)` = 1, after 8 iterations, for both links, without a message. At the default tolerances it gives the same point after 6 iterations. A development run, `jamovi_dev\z2b\dbg293.do`, outside the repository.
   - The module checks the one-sided case after fitting, with the separation search of Z1, step 6.
3. **The boundary $\pi \to 0$:** no separation, but no zero inflation in the data (or too few zeros to estimate it), so $\ell$ rises toward its value without inflation as the inflation constant, or a combination, goes to $-\infty$. The LP check cannot see it: the hand-written fit ends with the smallest eigenvalue of $I$ at most $3.9 \times 10^{-12}$ and $\kappa(I) \ge 3.7 \times 10^{15}$, against at least 0.12 and at most $2.2 \times 10^{4}$ in every finite case [zbeh: <case>, hand, min_eig_I, kappa_I]. ZINB has a second boundary, $\alpha \to 0$ (CD9).
4. **A local supremum at infinity:** `zinb_ioff` (a, above): a ridge with $\pi \to 0$ in one group, below a finite maximum.

| Case | LP: inflation / count | Hand-written | `zip`/`zinb` at 1e-14 | at default tolerances | `zeroinfl` |
|---|---|---|---|---|---|
| `dpos` in the inflation equation (all its rows positive) | yes / no | no maximum: the largest $\lvert\theta\rvert$ 31.1 after 300 iterations, $\kappa(I)$ $4.5 \times 10^{15}$ | "converged", rc 0, no message: 41.9, rank 1 of 12 | "converged": 20.8 | "converged": 17.8, SE 826 |
| the same, ZINB | yes / no | no maximum: 32.7 | "converged": 42.6, rank 1 |  | "converged": 17.8, SE 1,069 |
| `dzero` in the inflation equation (all its rows 0) | yes / no | no maximum: 32.0 | "converged": 43.5, SE $2.8 \times 10^{8}$, p 1.000, rank 1 | "converged": 21.8 | "converged": 16.3, SE 336 |
| the same, ZINB | yes / no | no maximum: 34.2 | "converged": 46.2, rank 1 |  | "converged": 16.3, SE 215 |
| `dzero` in the count equation only | no / yes | no maximum: 31.3 | "converged": 37.5, rank 1 |  | "converged": 15.9, SE 301 |
| `dzero` in both equations | yes / yes | no maximum: 16.3 | r(430), "convergence not achieved": 348.8 |  | "converged": 16.3, 11 SEs NaN, "system is computationally singular" |
| `dpos` in the count equation (control) | no / no | converged, 7 iterations | the same maximum |  | the same |
| `x_zint` in the inflation equation (positive only at zeros) | yes / no | no maximum: 1,822; $\ell$ $\to -2165.0$ | r(430) at $\ell = -3041.36$, 876 below |  | "converged": 1,045, SE 15,229 |
| `x_zpos` in the inflation equation (positive only off zeros) | yes / no | no maximum: 971 | r(430): 8,423 | "converged": 797 | "converged": 606, SE 30,320 |
| `x_zpos` in the count equation (control) | no / no | converged, 7 iterations | the same maximum |  | the same |
| `f4` in the inflation equation (a level all 0) | yes / no | no maximum: 31.9 | "converged": 43.4, rank 1 |  | "converged": 16.1, SE 325 |
| `f4p` in the inflation equation (a level all positive) | yes / no | no maximum: 31.3 | "converged": 42.8, rank 1 |  | "converged": 18.1, SE 867 |
| `y_pois`, `inflate(_cons)` (control) | no / no | converged: constant $-5.80$ | the same maximum | "converged", the same | the same |
| `y_pois`, inflation x2 and f1 ($\pi \to 0$) | no / no | no maximum: 32.3 | r(430): 257.0 |  | "converged": 14.5, SE 692 |
| `late_payments`, ZINB, `inflate(_cons)` (control) | no / no | converged: constant $-4.42$ | r(430) at the maximum | "converged", the same | the same |
| `late_payments`, ZINB, inflation x2 and f1 ($\pi \to 0$) | no / no | no maximum: 43.1 | r(430): 692.4 |  | "converged": 36.4, SE 31,468 |
| `y_few`, ZIP ($\pi \to 0$) | no / no | no maximum: 31.3 | r(430): 339.4 |  | "converged": 12.7, SE 41.9 |
| `y_few`, ZINB ($\pi \to 0$) | no / no | no maximum: 32.5 | "converged": 45.6, rank 4 of 12 |  | "converged": 11.9, SE 30.9 |
| `y_zip`, ZINB ($\alpha \to 0$) | no / no | $\ln\alpha \to -30.8$ | r(430) after 300 iterations | r(430) | the ZIP estimates, $\theta$ huge |
| `y_nozero`, ZIP |  | no maximum: 31.6 | "converged" with a note: 45.9, rank 4 of 11 |  | stops: "minimum count is not zero" |

The number after "no maximum" is the largest $\lvert\theta\rvert$ after 300 Newton iterations; after a Stata or `zeroinfl` result, the largest $\lvert b\rvert$; "SE" is the largest SE [zbeh: <case>, lp, hand, stata, pscl_default]. **No tool says the estimate does not exist:** `zip` and `zinb` either report "converged" with no message (coefficients near $\pm 40$, SEs near $10^{8}$, "p = 1.000") or stop with "convergence not achieved", r(430). At the default tolerances, as a student runs them, the three separation cases tried all report "converged" (`x_zpos` in the inflation equation with a coefficient of 797). `zeroinfl` reports `converged = TRUE` in every case it fits, with largest coefficients of 11.9 to 1,045 and largest SEs of 30.9 to 31,468, and warns only through its starting `glm` ("fitted probabilities numerically 0 or 1 occurred") or, with `dzero` in both equations, through `solve()` ("system is computationally singular", 11 SEs NaN).

**Mapped onto the module's checks** (ZD7):
- the count equation: CD6 unchanged, on the count design;
- the inflation equation, before fitting: the binary analysis's check on the indicator of $y = 0$ with the inflation design: a factor level whose rows are all 0 is omitted with its rows (the limiting estimates of every other parameter are those of the fit without them, since those rows' $\ell$ goes to 0 and their score to 0 as $\pi \to 1$); a level whose rows are all positive, and any covariate split, are rejected, naming the term;
- after fitting: the boundary $\pi \to 0$ by C2b/C2c on the joint information (the margins above), rejected with a message that the data show no zero inflation in that equation; ZINB's $\alpha \to 0$ by D7's rule, reporting the ZIP fit;
- the ridge: the start of `z0_zi_lib.R` (Poisson or NB2 fit, then a logit of $y = 0$) reached the finite maximum in every identified case here; Z3 adds a second start (from the fit without inflation and $\pi$ at the share of excess zeros) and keeps the higher $\ell$;
- after an identified fit, added after Z3: the ridge search (restarts with one inflation coefficient at $\pm 40$), and the separation search for condition 2's one-sided case (an LP per zero, then restarts along the directions found), each rejecting a fit that a restart moves (Z1, step 6).

#### e. Edge cases

- **No zeros** (`y_nozero`): `zip` and `zinb` print "note: y_nozero never equal to zero; use poisson instead." and fit anyway, rc 0, "converged", the inflation constant at $-45.9$, rank($\hat V$) 4 of 11 (1 of 7 with `inflate(_cons)`) [zst: nozero_zip]. `zeroinfl` stops: "invalid dependent variable, minimum count is not zero". **Recommended: reject**, with a message that a model of excess zeros needs zeros.
- **All zeros:** "y_allzero never varies; always equal to zero", r(459) [zst: allzero_zip]; `zeroinfl` stops ("0 (non-NA) cases" after its starting `glm` failed). The module already rejects it (`dep_all_zero`).
- **A factor in the inflation equation:** the main fits (f1 in both equations) are regular; a level all at 0 or all positive is the separation of d.
- **Weights and clustering:** as in phase 1; the weighted robust and clustered fits agree with Stata (a). Model-based SEs with probability weights are rejected (CONVENTIONS 4), as Stata does.
- **ZINB with $\alpha$ near 0** (`y_zip`, ZIP data): `zinb` ends r(430) after 300 iterations (17 s) at $\ell$ $8.5 \times 10^{-5}$ **above** the ZIP maximum, the cancellation of CD9, and its LR test prints $1.7 \times 10^{-4}$ with $p = 0.4948$ [zst: yzip_zinb, yzip_zinb_zipopt]. The hand-written fit runs $\ln\alpha$ to $-30.8$; `zeroinfl` returns the ZIP estimates with a huge $\theta$. **Recommended: D7's rule:** report the ZIP fit with $\alpha = 0$ and an INFO Notice.
- **Few zeros** (`y_few`, 5.5%): ZIP's inflation constant runs to $-\infty$ (Stata r(430); `zeroinfl` "converged" with an SE of 42); ZINB "converged" silently, |b| 45.6, rank 4 of 12 [zst: yfew_zip, yfew_zinb]: the boundary of d.3.
- **The same variables in both equations** (x1, x2 and f1 in both): identified and regular here, ZIP $\ell$ $-3212.52$, ZINB $-2880.31$; the largest correlation between a count and an inflation estimate is 0.38 for ZIP and 0.72 for ZINB in the main fit [zbeh: zip_oim, zinb_oim, precision, max_abs_corr_count_inflate].

#### f. Does `late_payments_zi` support a precise inflation equation?

The design: $\gamma$ = ($-1.2$, 0.6 x2, 0 Middle, $-0.5$ High); 204 rows with `late_payments` > 0 were set to 0, and $\pi$ averages 0.223 over the rows. The fits [zbeh: <case>, precision]:

| Inflation term | Design | ZIP, model-based | ZIP, clustered | ZINB, model-based | ZINB, clustered |
|---|---|---|---|---|---|
| x2 | 0.6 | 0.300 (0.050) | (0.049) | 0.400 (0.128) | (0.144) |
| Middle income | 0 | $-0.146$ (0.148) | (0.205) | $-0.004$ (0.349) | (0.379) |
| High income | $-0.5$ | $-0.456$ (0.157) | (0.159) | $-0.423$ (0.408) | (0.458) |
| Constant | $-1.2$ | $-0.169$ (0.108) | (0.129) | $-1.278$ (0.337) | (0.359) |
| $\ln\alpha$ | about 0.17 ($\alpha \approx 1.19$ with the cluster factor, Section 4) | | | $-0.053$ (0.147) | (0.205) |

- **ZINB, the model that matches the design, recovers it:** the average $\pi$ 0.204 (design 0.223), the count slopes 0.502, $-0.442$, 0.333 and 0.739 against 0.5, $-0.4$, 0.3 and 0.6. x2's inflation coefficient is precise ($z$ = 3.1) and so is the constant ($z$ = $-3.8$); High income's is not ($z$ = $-1.0$, SE 0.41). The count and inflation estimates correlate up to 0.72 (0.82 clustered).
- **ZIP's inflation equation absorbs the overdispersion:** $\pi$ averages 0.410, the constant $-0.17$ against $-1.2$; its model-based SEs are about half its robust ones in the count equation (robust/model-based 1.73 to 2.16; for ZINB 0.98 to 1.23) [zcmp: zip_rob, zinb_rob, V_diag]. That is a lesson the file teaches well.
- **Assessment: the file serves.** It shows real but modest zero inflation beyond NB2 (LR 5.26, $\bar\chi^2_{01}$ $p$ = 0.011 with `inflate(_cons)`; AIC prefers ZINB, BIC NB2), a precise x2 and an imprecise High income in the inflation equation, and ZIP's confusion of overdispersion with inflation. The bundled file is not changed.

#### Z0 decisions (settled by the owner, 2026-11-06)

**All ten were settled as recommended** (owner, 2026-11-06), with three additions:
1. **ZD4:** the Zero Inflation table's footnotes say why the LR $p$-value is blank when the inflation equation has predictors (under no zero inflation the inflation coefficients are not identified, so the statistic has no standard distribution) and why it is shown for intercept-only inflation (the $\bar\chi^2_{01}$ boundary test). Z1 gives the wording (Results, table 11).
2. **`zinb`'s silent wrong answer with an inflation offset** joins the candidate StataCorp report in Section 4 ("Notes on references"), item 4. Nobody is contacted.
3. **`pscl::zeroinfl` is a reported comparison only, not a reference** (a, above), as `brant::brant` was for the ordered analysis.

ZD1 to ZD6 are the ones the Z0 prompt asked for.

| # | Decision | Settled (as recommended) | Evidence (Z0) and alternatives |
|---|---|---|---|
| ZD1 | **The default SEs once inflation is on.** One `seType` option has one default (C1-Q1: a `List` option's `default` is a single string) | **Each analysis keeps its default, whatever the inflation setting:** Poisson Regression robust, so ZIP is robust by default; Negative Binomial Regression model-based, so ZINB is model-based. The inflation checkbox never changes `seType`. ZIP's robust default departs from `zip` (OIM) and is recorded with CD3; the footnote says that ZIP, unlike Poisson, is not consistent when only the mean is right, so robust SEs protect the inference about the fitted model, not the model itself | On `late_payments_zi` ZIP's robust SEs are 1.73 to 2.16 times its model-based ones in the count equation (1.07 to 1.13 in the inflation equation); ZINB's are 0.98 to 1.23 [zcmp: zip_rob, zinb_rob, V_diag]. ZIP's model-based SEs assume no overdispersion beyond the inflation, which count data rarely satisfy. **Alternatives:** B, model-based for ZIP too, as Stata: the student would have to switch from the Poisson default by hand, and CD3's reason applies to ZIP at least as strongly; C, JavaScript that switches `seType` when inflation is turned on: not allowed (CLAUDE.md), and it would overwrite the student's choice (C1-Q1's option C) |
| ZD2 | **The inflation link** | **Logit and probit, logit the default**, as `zip` and `zinb` (`probit` option) | Both links are derived, implemented and reproduced: probit ZIP within $1.6 \times 10^{-14}$, probit ZINB $6.0 \times 10^{-14}$ in $b$ [zcmp: zip_prb_oim, zinb_prb_oim]. The choice barely changes the fit: $\ell$ differs by 0.014 (ZIP) and 0.133 (ZINB), the average $\pi$ by $6 \times 10^{-6}$; with `inflate(_cons)` the two are identical. The binary analysis offers both links. `zeroinfl` offers five (logit, probit, cloglog, cauchit, log). **Alternative:** logit only: one option fewer, and odds ratios have a reading that probit coefficients do not |
| ZD3 | **An empty inflation box** | **A checkbox "Zero-inflated model", off by default. When it is on, an empty inflation box means intercept-only inflation** (Stata's `inflate(_cons)`). When it is off, inflation predictors are ignored, with an INFO Notice, because a variable box cannot be disabled (CLAUDE.md) | Stata requires `inflate()` (r(198)) and spells intercept-only inflation `inflate(_cons)`; `zeroinfl`'s `y ~ x` without a bar uses the count regressors in the inflation equation too, a third convention. Intercept-only inflation is a model in its own right and the one case with a test whose size holds (LR with $\bar\chi^2_{01}$: 0.052 and 0.060) [zmc]. **Alternative:** no checkbox: an empty box means no inflation, and intercept-only inflation cannot be fitted |
| ZD4 | **The zero-inflation tests and statistics** | **The Zero Inflation table and the LR test of c's recommendation; no Vuong test; no score test.** Under model-based SEs without weights, the LR test against the model without inflation: $\bar\chi^2_{01}$ $p$ for intercept-only inflation, the statistic with a blank $p$ and a footnote otherwise. AIC, BIC, observed and predicted zeros and the average $\pi$ always (AIC and BIC hidden under weights). In Negative Binomial Regression the Overdispersion Test becomes ZINB against ZIP ($\bar\chi^2_{01}$, as `zinb, zip`) | Stata 19 refuses `vuong` (r(498)) and its note cites Wilson (2015); the Monte Carlo: Vuong's size 0.000 to 0.110 and power 0.038 against ZINB with `_cons`; the score test's power 0.508 where LR has 1.000; LR with $\bar\chi^2_{01}$ sized 0.052 and 0.060 [zmc]. **Alternatives:** (b) a $p$-value from $\chi^2(k_z)$ for covariate inflation, labelled approximate (size 0.060 and 0.082 here, no theory behind it); (c) AIC, BIC and zeros only, with no test at all, as Stata's note advises |
| ZD5 | **The dialog** | A collapsed **"Zero Inflation"** section in each analysis, below the count equation's boxes:<br>`[ ] Zero-inflated model`<br>`-> Inflation covariates` (numeric)<br>`-> Inflation factors`<br>`Inflation link (o) Logit ( ) Probit` (`enable: (zeroInflated)`)<br>Two boxes, as the count equation has, so the term keys and the factor handling are the count equation's. No inflation offset (ZD9) | Stata takes one varlist with `i.` factors; jamovi separates covariates and factors in every raidermetrics analysis (CONVENTIONS 8). `enable:` works on the radio buttons but not on a variable box (CLAUDE.md), hence the Notice of ZD3. **Alternative:** one "Inflation predictors" box taking both kinds, with the type read from the data: one box fewer, but unlike the count equation |
| ZD6 | **The coefficient table's equations** (D5's hidden Equation column) | **The Equation column is shown when inflation is on and hidden otherwise:** the count rows, then the inflation rows, labelled "Count" and "Inflation" on each group's first row; term keys `eq:count\|…` and `eq:inflate\|…` (Section 3, "Room for a second equation"; Z1, Choices 5, proposes plain keys for the count rows). A footnote: "Inflation: the {logit/probit} of the probability that {dep} is an excess zero, a row that is always 0; a positive coefficient raises it." ln α stays in the Dispersion table (D4). The IRR table keeps the count equation only, with a footnote; no odds ratios for the inflation equation | Stata prints the equations `<depvar>`, `inflate` and `/lnalpha` in that order [zst: zip_oim, b]. D5 built the column for this. **Alternatives:** two tables, Count Coefficients and Inflation Coefficients (the column then never shows); or inflation odds ratios in their own optional table, logit only |
| ZD7 | **Existence and identification** | The mapping of d: CD6 on the count design; before fitting, the binary separation check on the indicator of $y = 0$ with the inflation design (a level all at 0: omitted with its rows, WARNING; a level all positive or a covariate split: rejected, naming the term); after fitting, C2b/C2c on the joint information for $\pi \to 0$ (rejected: no evidence of zero inflation in that equation; **the rejection of the full boundary is reversed by the owner after Z3**, 2026-11-06: the fit without inflation is reported with an INFO Notice, while partial divergence stays rejected; Section 9, "Z3 result", "Changes after Z3"; fit without it); ZINB's $\alpha \to 0$ by D7 (the ZIP fit, INFO Notice); no zeros: rejected; a second start, against ridges like `zinb_ioff`'s | d's table: no tool reports non-existence; LP classifies every case; after the fit $\kappa(I) \ge 3.7 \times 10^{15}$ in every case without a maximum against $\le 2.2 \times 10^{4}$ with one. `zinb`'s silent stop on a ridge 0.84 below the maximum (a) |
| ZD8 | **Which margins** | The existing AME, MEM and predictive-margin tables on $E(y) = (1 - \pi)\mu$, Stata's `predict(n)`, now covering variables in either or both equations; the average $\pi$ in the Zero Inflation table; $\Pr(y = k)$ in the frequency table under the fitted model | b: all four quantities and their AMEs reproduced. **Alternatives:** optional tables of AMEs on $\pi$ and on $\Pr(y = 0)$ (both reproduced within $1.6 \times 10^{-7}$), off by default |
| ZD9 | **The inflation offset** | **Not offered** in 0.8 | Rarely needed by students; `zinb` with it stopped silently 0.84 below the maximum (a); `zip` and `zeroinfl` handle it. **Alternative:** an "Inflation offset" box |
| ZD10 | **The bundled data** | **Keep `sim_count` unchanged** | f: ZINB recovers the design with a precise x2 ($z$ = 3.1) and an imprecise High income ($z$ = $-1.0$); the inflation beyond NB2 is modest (LR 5.26, $p$ = 0.011) and ZIP's absorption of overdispersion is visible. Both make honest teaching points |

### Z1: the zero-inflated specification (2026-11-06)

**Status: approved by the owner, 2026-11-06,** with the seven choices at the end settled (choice 6 changed). It applies ZD1 to ZD10 as settled. Where it decides something the decisions left open, it says so and gives the reason, so the owner can change it at approval; those points are listed at the end ("Choices made in Z1"). Everything in phase 1 (Sections 1 to 8) still holds with Zero-inflated model off: **with the checkbox off, every option, table, footnote and Notice of 0.7.0 is unchanged**, which test Z10 and the existing UI items check.

#### The model and its estimation

- **The likelihood:** Z0 a, "The model", with the inflation link logit (the default) or probit (ZD2). NB2's $\alpha$ is constant across rows. The inflation equation has its own constant; no inflation offset (ZD9).
- **Parameters, in Stata's order:** the count equation $\beta$, the inflation equation $\gamma$, and for ZINB $\ln\alpha$ (Section 3, "Room for a second equation": the blocks `count`, `inflate`, `dispersion`), stacked into one vector with one joint observed information.
- **The derivatives:** Z0 a's per-row first and second derivatives in $(\eta, \zeta, a)$, NB2's in the stable forms of Section 1 (the sums for whole-number counts up to $10^5$, the large-count form otherwise), the zeros' $\ln L$ as a log-sum-exp. Z0 checked them against numerical derivatives within $1.1 \times 10^{-10}$.
- **Variances:** $I^{-1}$, robust $\frac{n}{n-1}I^{-1}(\sum s_is_i')I^{-1}$, clustered with $\frac{G}{G-1}$, over all parameters (Section 1, "Variances"). Probability weights as in phase 1; model-based SEs with weights are rejected (CONVENTIONS 4).
- **Starting values: two starts, the higher maximum kept** (ZD7). Both take $\beta$ (and $\ln\alpha$) from the fit without inflation on the same rows, which the analysis needs anyway for the Zero Inflation table:
  - **start A** (Z0's): $\gamma$ from the logit or probit of $\mathbb 1(y = 0)$ on the inflation design, its constant lowered by 1;
  - **start B:** $\gamma$'s slopes 0 and its constant $F^{-1}(s)$, with $s$ the share of excess zeros, (observed zeros $-$ zeros predicted without inflation)/$n$, held between 0.01 and 0.5.
  - Newton with step-halving from each (`ml_newton()`), to the phase 1 criterion. **The fit kept** is the converged one with the higher $\ell$; when they differ by more than $10^{-6}$ relative the fit records it (`starts_differ`), for the tests. Z3 calibrates the rule on Z0's `zinb_ioff` ridge, rebuilt as a test case with an exposure-only design if one can be found, otherwise on the offset case through the estimator's internal argument. (Z3: an exposure-only ridge was found; Section 9, "Z3 result".)
- **The checks, in order** (ZD7; Section 1, "Existence", for the count equation):
  1. the phase 1 sample, outcome and exposure rules, with the inflation predictors in the listwise deletion when the checkbox is on (only then);
  2. **no zeros** among the rows used: rejected (`zi_no_zeros`); every value 0: `dep_all_zero`, as now. A value that is not a whole number: rejected for ZIP as for ZINB (`dep_not_integer`), because ZIP's likelihood is for counts and it is not a quasi-ML estimator (Choices, 1);
  3. **the count equation:** CD6's steps 0 to 2 on the count design, unchanged; a factor level all at 0 in the count equation is omitted with its rows (`level_predicts_perfectly`), which also removes those rows from the inflation equation;
  4. **the inflation equation, before fitting** (the binary analysis's checks on $\mathbb 1(y = 0)$ with the inflation design: the scans of `binreg_perfect_levels()` and `binreg_covariate_separation()`, with the outcomes below and their own codes; the binary helpers drop a level of either kind, where here a level all positive is rejected):
     - a level of an inflation factor whose rows are all 0: **omitted with its rows**, WARNING `inflate_level_all_zero`; the limiting estimates of every other parameter are those of the fit without its rows (Z0 d);
     - a level whose rows are all positive: **rejected**, `inflate_level_all_positive`;
     - an inflation covariate that separates the zeros from the positive counts, completely or quasi-completely (every zero at or above a value and every positive count at or below it, or the reverse): **rejected**, `inflate_separation_split`;
  5. **the fit**, from both starts;
  6. **after fitting:**
     - **the full boundary $\pi \to 0$:** when the fit's largest fitted $\pi$ is below $10^{-8}$, its $\ell$ is within $10^{-8}$ (relative) of the fit without inflation, and no inflation level was omitted as all at 0 in step 4 (whose rows have $\pi = 1$), **the fit without zero inflation is reported**, as CD9 reports the Poisson fit at $\alpha = 0$: phase 1's fit on the same rows, $\pi = 0$, the LR statistic 0 in the Zero Inflation table ($\bar\chi^2_{01}$ $p = 1$ with the intercept alone in the inflation equation, blank otherwise), and the INFO Notice `inflation_boundary`. **Changed by the owner after Z3** (2026-11-06; ZD7's rejection reversed; Section 9, "Z3 result", "Changes after Z3"). Was: rejected, `inflation_boundary`;
     - **otherwise C2b/C2c** (`ml_combination_check()`, `mnreg_c2c()`) on the joint information, applied to the inflation block always and to the count block when CD6's null space has dimension 2 or more: **rejected**, `inflation_not_identified` (settled by the owner after Z2 Stage A, replacing `inflate_separation_combination`; the naming rule below), or CD6's `separation_combination` when the diverging direction lies in the count equation alone. Z0's margins: $\kappa(I) \ge 3.7 \times 10^{15}$ without a maximum, at most $2.2 \times 10^{4}$ with one; Z3 adds C2c and recalibrates with the package's code (Section 9, "Z3 result");
     - **ZINB's $\alpha \to 0$** (D7, CD9): when the score in $\alpha$ at $\alpha = 0$ and the ZIP fit is not positive and no interior maximum beats the ZIP fit, the estimates are the ZIP fit's with $\alpha = 0$ and the INFO Notice `alpha_boundary` (its zero-inflated wording);
     - the Hessian check, as in phase 1;
     - **the ridge search** (the owner, after Z3's Monte Carlo, 2026-11-06), on every converged, identified fit: Newton restarted from the estimate with one inflation coefficient at $-40$ and then $+40$, for each inflation coefficient in turn (`countreg_zi_ridge()`: $2k_z$ runs, each with the fit's Newton and its climb out of a non-positive-definite start). **Threshold:** when any run ends with $\ell > \ell_{\text{fit}} + 10^{-6}|\ell_{\text{fit}}|$, whatever its status, the fit is a local maximum below a supremum it does not attain, and it is **rejected**, `inflation_not_identified`. The terms are named by the naming rule (Rejections and Notices) at the highest such point, with the path from the fit to that point in place of the path from the start. The rejection's data add both $\ell$ and the coefficient and value the run started from. Added after script 54's design B replications 168 (logit and probit), 293 and 443 (logit), whose converged, identified fits lay below such suprema ("Z3 result", "Changes after Z3").
     - **the separation search** (the owner, after script 54's rerun, 2026-11-06), on every fit the ridge search did not reject: a direction $d$ with $z_i'd \le 0$ for every positive count and $z_i'd > 0$ for some zeros, the other zeros unrestricted (Z0 d, condition 2 as corrected). **The LP:** for each zero, $\max z_i'd$ subject to $Z_+d \le 0$ and $-1 \le d_l \le 1$, on the inflation design with each column divided by its largest absolute value, so that the box does not depend on a covariate's units, over the rows of positive weight. A zero is separated when that maximum exceeds $10^{-8}$. It is solved by a small dense simplex in `R/lp_simplex.R` (`lp_cone_support()`, base R, no new dependency): the dual LP, which has one equality row per inflation coefficient, by the primal simplex for the first zero and the dual simplex from the previous optimal basis for each later one, with Bland's rule against cycling and a pivot element larger than $10^{-7}$ in magnitude (in script 54's run with this search, design A replication 463 reached a dual pivot element of $-3.0 \times 10^{-9}$, rounding error on an exact 0, which made the basis singular; R stopped with a Lapack error); a zero that a vertex already found separates is not solved again. **The restarts:** Newton from the estimate with the inflation coefficients moved by $t d$, $t$ such that the largest $z_i'(td)$ is 40, along each distinct vertex found, the one separating the most zeros first (every separated zero is separated by at least one of them). **Threshold and naming:** those of the ridge search; the rejection's data add `search = "separation"`, the number of zeros separated and the direction (in the design's units, scaled to a largest absolute component of 1). The ridge search's rejection carries `search = "ridge"`. **Why per-zero LPs:** the owner asked for one LP maximizing the number, or a bounded sum, of zeros with $z_i'd > 0$. With the other zeros unrestricted, neither is a linear program: the number is an integer program, and a bounded sum such as $\sum_i \min\{1, \max(0, z_i'd)\}$ is convex in $d$, so maximizing it is not an LP; the concave versions ($s_i \le z_i'd$ with $s_i \ge 0$) force every zero to $z_i'd \ge 0$, which is the two-sided condition and misses replication 293. A zero can be separated exactly when it lies outside the cone of the positive counts (Farkas), which its own LP decides; the vertices found stand in for the maximum number. So the search is not exhaustive: which zeros a vertex separates together depends on the box, and so on the design's units, and a set of zeros that no vertex found separates together is not tried (in script 54, the reference's LPs on the unscaled design missed the package's 27 zeros of design B replication 404, logit). Added after script 54's rerun, where the reference's random start 3 found a point 0.92 above the package's converged, identified fit for design B replication 293, probit: the 30 zeros with the largest x2 in each income group (22 Low, 7 Middle, 1 High) go to $\pi = 1$ and all 861 positive counts to $\pi \to 0$. No single inflation coefficient at $\pm 40$ reaches that ray, and the package's Newton from the reference's 10 random starts did not either.
- **Fit statistics:**
  - $\ell$; **$\ell_0$, Stata's `e(ll_0)`: the model with the count equation's constant only and the same inflation equation** (and $\alpha$ estimated again), reproduced in Z0 a; when that fit itself reaches $\pi \to 0$, $\ell_0$ is the constant-only fit without inflation, its supremum (Z0: ZINB with `inflate(_cons)` gives $-3146.625$, the constant-only NB2's);
  - **the model test** (CONVENTIONS 3): LR under model-based SEs, Wald otherwise, on the count equation's slopes only, as `zip` and `zinb` (df 4 on the main fit); the inflation equation is tested in the Zero Inflation table;
  - McFadden's $R^2 = 1 - \ell/\ell_0$ with that $\ell_0$;
  - AIC and BIC counting both equations' coefficients and $\alpha$;
  - **the fit without inflation** on the same rows (Poisson, or NB2 with its own $\alpha$ boundary): $\ell$, AIC, BIC and the predicted zeros;
  - **the LR test of zero inflation:** $2(\ell - \ell_{\text{no inflation}})$; with the inflation equation's constant alone, $p = \frac12 P(\chi^2_1 > \text{LR})$ (1 when LR is 0); with predictors, no $p$ (ZD4);
  - **ZINB against ZIP** (`zinb, zip`): $2(\ell_{\text{ZINB}} - \ell_{\text{ZIP}})$, $\bar\chi^2_{01}$, ZIP fitted on the same rows with the same inflation equation;
  - **the deviance and Pearson statistics are not computed** with inflation (Choices, 2).
- **Margins** (ZD8), all on $E(y) = (1 - \pi)\mu$, with the exposure kept per row (CD10):
  - **AMEs:** Z0 b's derivatives, analytic, for a covariate in the count equation, the inflation equation or both; for a factor level, the average discrete change with the level set in both equations; delta-method SEs with the analytic Jacobian;
  - **MEMs:** at the means of every covariate and factor indicator of both equations, each row's exposure kept and averaged (CD10's rule): $(1 - F(\bar z'\gamma))\exp(\bar x'\beta)\bar e$ and its derivatives (Choices, 3);
  - **predictive margins:** the average $E(y)$ with every row at the level, in both equations;
  - **the frequency table:** $\Pr(y = k)$ of Z0 a under the fitted model, averaged, with the same cap rule (CD5);
  - **the average $\pi$,** shown in the Zero Inflation table; its delta-method SE is returned by the estimator and tested against `margins, predict(pr)`, but not shown.

#### Options (`poissonreg.a.yaml`, `nbreg.a.yaml`; added, every phase 1 option unchanged)

| Option | Type | Notes |
|---|---|---|
| `zeroInflated` | Bool | "Zero-inflated model", default false (ZD3) |
| `inflCovs` | Variables | "Inflation covariates", `permitted: [numeric]`, `default: null` |
| `inflFactors` | Variables | "Inflation factors", `permitted: [factor]`, `default: null` |
| `inflLink` | List | "Inflation link": `logit` ("Logit", the default), `probit` ("Probit") (ZD2) |
| `ziTable` | Bool | "Zero inflation comparison", default true; the Zero Inflation table (table 11), shown only with `zeroInflated` (Choices, 4) |

Both analyses' versions become **0.8.0**, their options having changed (CLAUDE.md, "YAML"). A file saved under 0.7.0 opens with the new options at their defaults, so with inflation off and the same results; the UI suite checks it (item Z13).

#### User interface (`poissonreg.u.yaml`, `nbreg.u.yaml`)

```
  (phase 1's variable boxes, standard errors and checkboxes, unchanged)
  > Zero Inflation (collapsed)
      [ ] Zero-inflated model
      -> Inflation covariates
      -> Inflation factors
      Inflation link  (o) Logit ( ) Probit          enable: (zeroInflated)
      [x] Zero inflation comparison                  enable: (zeroInflated)
  > Marginal Effects (collapsed)
```

- **The two inflation boxes** take variables from the data set's list. A `VariablesListBox` needs a `VariableSupplier`, so the CollapseBox holds a second `VariableSupplier` (`persistentItems: false`) with the two `TargetLayoutBox`es. **Verified in Z4** (2026-11-07; Section 9, "Z4 result"): the installed compiler's schema accepts it, and in 2.7.41 and 28.14 the second supplier lists the data set's variables, moves them into both boxes, and the server receives them. So the fallback was not needed. It was: the two boxes join the main supplier, below Offset, labelled "Inflation covariates (zero-inflated model only)" and "Inflation factors (zero-inflated model only)", and the CollapseBox keeps the checkbox, the link and the comparison checkbox.
- **The boxes cannot be disabled** (CLAUDE.md), so they are labelled "Inflation covariates" and "Inflation factors" and are used only when the checkbox is on; filled with it off, they give the INFO Notice `inflation_ignored`. The radio buttons and the comparison checkbox take `enable: (zeroInflated)`.
- No JavaScript.

#### Results (`poissonreg.r.yaml`, `nbreg.r.yaml`)

**`clearWith`:** the four model options `zeroInflated`, `inflCovs`, `inflFactors` and `inflLink` join every table's list, the Outcome Summary's included, because they change the rows used and every estimate. `ziTable` changes only visibility and stays out.

Phase 1's tables 1 to 10 keep their numbers and columns. With inflation on:

1. **Model Fit:** the same columns. Footnotes, in place of phase 1's model-test and McFadden footnotes:
   - "Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept only and the same inflation equation{, the same exposure| and the same offset}." (model-based), or "Wald test of the count equation's slopes using the selected standard errors, χ² on the number of slopes." (otherwise);
   - "McFadden's pseudo R² = 1 - ll/ll0, where ll0 is the log likelihood of the model with the count equation's intercept only and the same inflation equation{, α estimated again}.";
   - "AIC = -2ll + 2p and BIC = -2ll + p ln(N), where p counts the coefficients of both equations{ and α}."
2. **Outcome Summary:** unchanged; its footnote's second sentence becomes "…; the Zero Inflation table checks the zeros given the predictors."
3. **Coefficients** (ZD6): the Equation column is shown (`visible: (zeroInflated)`; hidden otherwise, D5). The count rows first, then the inflation rows; "Count" and "Inflation" on each group's first row only. **Row keys:** the count rows keep phase 1's plain keys (`intercept`, `cov:x1`, …), so the 0.7 UI items and saved files find them; the inflation rows are `eq:inflate|<key>` (`eq:inflate|intercept`, `eq:inflate|cov:x2`, `eq:inflate|fac:f1:High income`, …) (Choices, 5). Footnotes, added:
   - the model: "E({dep} | predictors) = (1 - π) × {e} × exp(xb){| × exp({o})}, where π, the probability that a row is an excess zero, is {the logistic function|the standard normal distribution function} of zg.";
   - "Inflation: the {logit|probit} of the probability that {dep} is an excess zero, a row that is always 0; a positive coefficient raises it.";
   - *run*: "Reference level of {f} in the inflation equation: {l}." for each inflation factor; an omitted inflation level: "Omitted: every row at this level has {dep} = 0, so its probability of an excess zero would be 1. The level and its rows were left out."
4. **Dispersion** (NB2): unchanged; its first footnote becomes "Var({dep} | predictors, not an excess zero) = E + αE², with E the count part's mean; α = 0 is the zero-inflated Poisson model."; at the boundary the *run* footnote names the zero-inflated Poisson model.
5. **Overdispersion Test** (NB2): the row becomes "Likelihood ratio, α = 0 (zero-inflated Poisson)", and its footnote "Compares this model with the zero-inflated Poisson model with the same predictors in both equations. Because α cannot be negative, the p-value is half the χ²(1) upper tail." Hidden statistics as CD4.
6. **Goodness of Fit** (Poisson): hidden with inflation on, with the INFO Notice `gof_zero_inflated` when its checkbox is on (CONVENTIONS 5; Choices, 2).
7. **Incidence-Rate Ratios:** the count equation only, with the footnote "For the count part: the factor by which a one-unit increase multiplies the expected count of {dep} among rows that are not excess zeros{, per unit of {e}}."
8. **AMEs and MEMs:** on $E(y)$; rows for every slope of either equation, a variable in both appearing once; the footnote gains "With zero inflation the expected count is (1 - π) × the count part's mean, and an effect includes the change in π." MEMs: "Evaluated at the means of the covariates and at the proportions of each factor level in both equations; {e} is kept at each row's value and averaged."
9. **Predictive Margins:** the factors of either equation, each level set in both equations; the footnote adds "…, the level set in both equations."
10. **Observed and Predicted Frequencies:** "Predicted %" under the zero-inflated model; the footnote adds "With zero inflation, the predicted share of 0 includes the excess zeros."
11. **Zero Inflation** (new; `visible: (zeroInflated && ziTable)`; ZD4): Model | Log likelihood | AIC | BIC | Zeros % | Average π | LR χ² | p, with three rows:
    - "Observed": Zeros % only (with weights, the weighted share);
    - "Zero-inflated": every column (the average π without its SE);
    - "Without zero inflation": Log likelihood, AIC, BIC, Zeros %.

    The log-likelihood column is titled "Log likelihood", or "Log pseudolikelihood" with weights (CONVENTIONS 5). Footnotes:
    - always: "Compares the model with zero inflation with the same model without it, fitted to the same rows. Zeros %: the observed share of rows with {dep} = 0, and each model's average predicted probability of 0.";
    - **inflation equation with its constant alone,** with the LR test shown: "Likelihood-ratio test of no zero inflation. With an inflation equation of the intercept alone, no zero inflation means π = 0, the edge of the possible values, so the p-value is half the χ²(1) upper tail (χ̄²(01))." At $\text{LR} = 0$, $p = 1$;
    - **inflation equation with predictors** (the $p$ cell blank): "No p-value: without zero inflation the inflation equation's coefficients are not identified, so the likelihood-ratio statistic has no standard distribution. Compare AIC and BIC, or test zero inflation with the intercept alone in the inflation equation.";
    - **robust or clustered SEs** (LR and $p$ blank, CD4): "The likelihood-ratio test is not shown with robust or clustered standard errors: it assumes that the model holds exactly.";
    - **weights** (LR, $p$, AIC and BIC blank, CONVENTIONS 4): "Not shown with probability weights: the likelihood-ratio test, AIC and BIC need a true likelihood.";
    - **Poisson only:** "Excess zeros against the Poisson model can also come from overdispersion. Negative Binomial Regression with a zero-inflated model separates the two."

    **At the full boundary $\pi \to 0$** (Z1, step 6, as changed after Z3): the fit is phase 1's without inflation, so tables 1 and 4 to 10 show phase 1's values on the same rows (the Overdispersion Test is NB2 against Poisson, the model reported); the coefficient table's inflation rows are blank (`omit_reason` `pi_boundary`); in this table the "Zero-inflated" row shows the reported fit's log likelihood, AIC, BIC and predicted zeros, the average π 0, LR 0 and $p$ 1 (intercept alone) or blank; the INFO Notice `inflation_boundary` explains. Z4 settles the footnotes' wording at the boundary.

**SE footnotes with inflation** (tables 3 and 7 to 9; phase 1's otherwise):

| SE type | Footnote |
|---|---|
| Robust, ZIP | phase 1's robust footnote, then: "Unlike Poisson regression's, the zero-inflated model's estimates need the whole model to be right; robust standard errors protect the inference about the fitted model, not the model itself." |
| Clustered, ZIP or ZINB | phase 1's clustered footnote, then the same sentence for ZIP |
| Robust, ZINB | phase 1's robust footnote |
| Model-based, ZIP | "Model-based standard errors, from the observed information of both equations. They assume that the zero-inflated Poisson model holds exactly. Counts that vary more than it allows make them too small; robust standard errors, the default, do not need the assumption. z tests and normal-based confidence intervals." |
| Model-based, ZINB | "Model-based standard errors, from the observed information of both equations and ln α together. They assume that the zero-inflated negative binomial model holds exactly. z tests and normal-based confidence intervals." |

**Syntax mode:** the call writes `zeroInflated`, and with it on `inflCovs`, `inflFactors` and `inflLink` (always, as `seType` is always written; fractional regression's D8), for example:

```r
raidermetrics::nbreg(
    data = data,
    dep = late_payments_zi,
    covs = vars(x1, x2),
    factors = f1,
    exposure = months_observed,
    seType = "oim",
    zeroInflated = TRUE,
    inflCovs = x2,
    inflFactors = f1,
    inflLink = "logit")
```

#### Rejections and Notices (added; the wording follows CONVENTIONS 5, the layer writes it, Z4's tests fix the final wording)

| Code | Kind | Draft message |
|---|---|---|
| `inflation_ignored` | INFO | "The inflation covariates and factors ({vars}) are used only when Zero-inflated model is checked, so they were ignored." |
| `zi_no_zeros` | Rejection | "{dep} is never 0 in the rows used, so there are no zeros to model. Uncheck Zero-inflated model." |
| `dep_not_integer` | Rejection (ZIP) | "The zero-inflated model needs a count, but {k} values of {dep} are not whole numbers (for example {v}). Uncheck Zero-inflated model to fit Poisson regression, which allows them." |
| `inflate_level_all_zero` | WARNING | "Inflation equation: {f} = {l}: all {n} of its rows have {dep} = 0, so its probability of an excess zero would be 1. The level and its {n} rows were left out." (one row: "…its only row has {dep} = 0 … The level and its row were left out.") |
| `inflate_level_all_positive` | Rejection | "Inflation equation: every one of the {n} rows with {f} = {l} has {dep} above 0, so its probability of an excess zero would be 0 and its coefficient minus infinity. Remove {f} from the inflation factors." |
| `inflate_separation_split` | Rejection | "Inflation equation: {x} separates the zeros of {dep} from the other counts: every row with {dep} = 0 has {x} {at or above/at or below} {c}, and every row with {dep} above 0 has it {at or below/at or above} {c}. Its inflation coefficient would be infinite. Remove {x} from the inflation covariates." |
| `inflation_not_identified` | Rejection | "Inflation equation: the likelihood keeps rising as {some inflation coefficients/the coefficients of {terms}} go to plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows. This happens when the inflation predictors separate the zeros of {dep} from the other counts, or when some rows show no excess zeros beyond the count model's. {Remove one or more inflation predictors, or fit the model without zero inflation.|Remove {variables} from the inflation equation, or fit the model without zero inflation.|Fit the model without zero inflation.}" Settled by the owner after Z2 Stage A, replacing `inflate_separation_combination`. **The remedy** (the owner, after Z4, 2026-11-07): when the terms named include the inflation intercept, it names the inflation equation's other variables (a factor by its name, once), for example "… the coefficients of Intercept and x2 go to plus or minus infinity … Remove x2 from the inflation equation, or fit the model without zero inflation."; with the intercept alone named, "Fit the model without zero inflation."; otherwise the general remedy. **The naming rule:** {terms} are named when the after-fit diagnostics identify the diverging direction clearly: in the eigenvector of the smallest eigenvalue of the information (scaled by the design's column norms, so that a covariate's units do not matter), the fewest terms whose squared components sum to at least 0.9, named when there are at most three of them; otherwise the general wording. The threshold 0.9 is the owner's; the limit of three terms is Z3's (a longer list identifies nothing). **Generalized in Z3 (Section 9, "Z3 result") when the null space has dimension 2 or more:** when two or more eigenvalues of the scaled information are below $10^{-10}$ (C2c's bound), the eigenvector of the smallest is an arbitrary member of that null space, which also holds coefficients that are only flat (those of rows already at $\pi = 0$). The weights are then the squared components of the path the estimate travelled (the estimate minus its start, in the scaled coordinates) projected onto the span of those eigenvectors, and the same 0.9 and three-term rule names the terms. With one such eigenvalue the projection is that eigenvector scaled, so the rule is the owner's unchanged. **Also raised by the ridge search** (Z1, step 6; the owner, after Z3): when a restart from the estimate with one inflation coefficient at $\pm 40$ ends more than $10^{-6}$ (relative) above the fit's $\ell$, the same rejection and message, the terms named by the same rule at the highest point found, with the path from the fit to that point. **And by the separation search** (Z1, step 6; the owner, after script 54's rerun): when a restart along a direction that separates some zeros from every positive count ends more than $10^{-6}$ (relative) above the fit's $\ell$, the same rejection, message and naming (design B replication 293, probit: Intercept and x2) |
| `inflation_boundary` | INFO | "The estimated probability of an excess zero is 0: the data show no zero inflation beyond the count model's, so the model without zero inflation is reported." The owner's wording, 2026-11-06, after Z3: the full boundary is reported as the fit without inflation, not rejected (Z1, step 6; "Z3 result", "Changes after Z3"). Was a rejection |
| `alpha_boundary` | INFO (ZINB) | "The data show no overdispersion beyond the zero inflation: the likelihood is largest at α = 0, the zero-inflated Poisson model, so the estimates are its estimates. Poisson Regression with a zero-inflated model gives the same coefficients." |
| `gof_zero_inflated` | INFO | "The Goodness of Fit table tests the Poisson model without zero inflation, so it is not shown. The Zero Inflation table compares the two models." |
| `starts_differ` | INFO | "Two starting values reached different maxima; the higher one is reported." **Decided in Z3:** script 54 found it in at most 0.4% of the fits of any design (Section 9, "Z3 result"), under the 1% of Choices, 6 |
| `zi_lr_unavailable` | Footnote (ZIP, ZINB; R3, N7) | "The likelihood-ratio test of zero inflation is not available: the model without zero inflation did not converge." |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W24.

Every phase 1 code keeps its wording. `separation_split`, `separation_combination` and `level_predicts_perfectly` keep theirs, and name the count equation when inflation is on ("Count equation: …" prefixed). **Changed in Z4:** `not_converged` is not prefixed, because with inflation it comes from the Newton iterations of the whole model, not from the count equation (Section 9, "Z4 result").

#### Relation to R defaults and to Stata (zero inflation)

| Quantity | R | Stata | Module |
|---|---|---|---|
| ZIP, ZINB | `pscl::zeroinfl(y ~ x + offset(log(e)) \| z, dist = "poisson"\|"negbin")`: BFGS on its own controls; ZINB $3.6 \times 10^{-3}$ off at its defaults (Z0 a) | `zip`, `zinb` with `inflate()` | Newton on the analytic information, two starts |
| Intercept-only inflation | `y ~ x \| 1` (`y ~ x` alone puts x in both equations) | `inflate(_cons)` | the checkbox with empty inflation boxes |
| Model-based variance | `vcov()`: the inverse of `optim`'s finite-difference Hessian | OIM | the analytic observed information |
| Robust, clustered | `sandwich()`, `vcovCL()` on the numerical bread; for ZINB without $\theta$ (56% and 59% off) | joint | joint |
| $\alpha$ | `theta` = $1/\alpha$, `SE.logtheta` | `/lnalpha` | ln α and α |
| Zero-inflation test | `vuong()`: Vuong's statistic (not appropriate; Z0 c) | `vuong` refused; `forcevuong` | the Zero Inflation table (ZD4) |
| ZINB against ZIP | by hand | `zinb, zip` | the Overdispersion Test |
| Margins | by formula | `margins, predict(n)`, `predict(pr)` | by formula |
| No zeros | stops | note, fits anyway | rejected |

#### R equivalent (CONVENTIONS 6.4; D6 extended)

Base R, in the README between new `r-equivalent-countzi` markers, after the count block: a log likelihood, score and observed information for ZIP and ZINB with a logit inflation equation (Z0 a's formulas, about 60 lines, NB2's terms through `lgamma()` and `digamma()`/`trigamma()`, adequate away from $\alpha \to 0$), Newton from the fit without inflation, then the model-based, robust and clustered variances as in the count block. It reproduces Coefficients (both equations), IRRs, Model Fit, Dispersion and the Zero Inflation table's $\ell$, LR and zeros. `pscl::zeroinfl` is named in the README as the usual R tool, with its differences (the Relation table above), not used in the block. Test Z8 runs it for both models and the model-based, robust and clustered cases, weighted and not.

#### The validation pipeline (scripts 50 to 55)

CONVENTIONS 7. Outputs as phase 1: with `RAIDERMETRICS_REF_DIR` set, every output of scripts 50 to 55 goes to that folder, and the do-files stop while their reference output exists. Script 55 (added after Z3) does the same: `validation/55_compare_lp_simplex.R` writes `55_compare_lp_simplex.csv` to the folder `RAIDERMETRICS_REF_DIR` names when it is set, otherwise to `validation/output`. Scripts 54 and 55 run for hours; run them pinned to the performance cores at high priority (CLAUDE.md, "Common commands"). Rerunning the pipeline: "Rerunning the pipeline (Z6)", below.

| Script | Purpose |
|---|---|
| `50_stata_zi_edge.do` | The existence and edge cases (below) by `zip` and `zinb` (behavior, with script 45's machinery) and, for every case whose estimate exists, by the evaluator `ziml`: `validation/reference/stata_zi_edge_behavior.dta`. It rebuilds Z0's drawn outcomes (`y_pois`, `y_zip`, `y_few`: Stata seed 47261027, Z0's draw order) and asserts their zeros (593, 876, 110) and sums |
| `50a_stata_zi_ml.do` | The `ml` evaluator `ziml`, run by 50 and 51; writes nothing |
| `50b_r_zi_edge.R` | The R references for every edge case whose estimate exists, with the LP classification of both equations (Z0 d) recorded with each: `validation/reference/r_zi_edge_{zip,zinb}.rds` |
| `51_stata_zi_reference.do` | The Stata references, `validation/reference/stata_zi_{zip,zinb}.dta`, polished by `ziml` |
| `52_r_zi_reference.R` | The R references, `validation/reference/r_zi_<model>_<case>.rds`, from `zi_r_lib.R` |
| `53_compare_zi_references.R` | Stata against R under the decision rule; `pscl::zeroinfl` (`reltol = 1e-15`) reported beside them in its own CSV, unjudged |
| `54_coverage_mc_zi.R` | The Monte Carlo (below): five files, `validation/output/54_coverage_mc_zi_{indicators,stats,summary,failures,ridge}.csv` |
| `55_compare_lp_simplex.R` | The package's simplex (`lp_cone_support()`) against `lpSolve`, every zero's LP of the separation search (Z1, step 6), on script 54's 500 design A replications (five inflation columns), its 500 design B replications and 1,000 random problems of design B's shape: the maximum under the decision rule, the same zeros separated, the package's points feasible: `validation/output/55_compare_lp_simplex.csv` |
| `zi_r_lib.R` | The R reference's ZIP and ZINB likelihood, from Z0's `z0_zi_lib.R`: per-row derivatives, Newton with step-halving and both starts, the three variances, the margins, the Zero Inflation statistics. Validation-only; it shares no code with the package or with `ziml` |

**The evaluator `ziml`:** `lf2` programs for ZIP (two equations) and ZINB (three, with `/lnalpha`), logit and probit, any positive weights, with Z0 a's derivatives (NB2's in `cntml`'s forms); `ml maximize` at the 1e-14 tolerances, then up to five Newton steps to a standardized gradient below $10^{-10}$, as `cntml` (Section 4). **Script 51** runs `zip` or `zinb`, then `ziml` from its estimates, asserts that the two $\ell$ agree within $10^{-10}$ relative and that $b$ moves by less than $10^{-6}$ relative, and posts the polished $b$ and `ziml`'s variance into `e()` for `margins` and `estat ic`. Where they disagree beyond that, as `zinb` did on Z0's ridge, the script stops and reports.

**The grid (51, 52)**, on `sim_count`: `late_payments_zi` on x1, x2 and f1 with `exposure(months_observed)`, the inflation equation x2 and f1. For ZIP and ZINB:
1. logit, model-based; 2. robust; 3. clustered; 4. weighted robust; 5. weighted clustered;
6. probit, model-based; 7. probit, robust;
8. `inflate(_cons)`, model-based;
9. `offset(ln months)` in place of the exposure (asserted equal to 1);
10. x1, x2 and f1 in both equations, model-based.

**Quantities, for each fit:** $b$ and $\hat V$ ($\ln\alpha$ included); the IRRs; AMEs, MEMs (`atmeans`, `r(at)`) and predictive margins by f1 on `predict(n)`, with their $\hat V$; the average $\Pr(y = k)$ for $k < K$ and the share $\Pr(y \ge K)$ with SEs; the average $\pi$ (`predict(pr)`) with its SE; $\ell$, $\ell_0$ (`e(ll_0)`), the model test and McFadden's $R^2$; unweighted, AIC and BIC (`estat ic`); the fit without inflation on the same rows (`poisson` or `nbreg`, polished by `cntml`), its $\ell$, AIC, BIC and predicted zeros; the LR statistic of zero inflation (with its $\bar\chi^2_{01}$ $p$ in case 8); for ZINB model-based unweighted, `zinb, zip`'s statistic.

**Edge cases (50, 50b)**, each recorded with its count and sum so the tests can confirm their copy (Z0 d and e):
- **inflation separation:** `dpos`, `x_zint` and `x_zpos` in the inflation equation (rejected), `f4p` (a level all positive: rejected), `f4` (a level all at 0: omitted; the reference is the fit without its rows), `dzero` in both equations (rejected by the count equation's rule first);
- **negative controls:** `dpos` and `x_zpos` in the count equation, `y_pois` with `inflate(_cons)` (an interior fit), `late_payments` with ZINB and `inflate(_cons)` (interior), `late_payments` with ZIP and x2, f1 (interior), `y_zip` with ZIP;
- **the boundary $\pi \to 0$:** `y_few` (ZIP and ZINB), at the full boundary: reported by the module as the fit without inflation, with the INFO Notice `inflation_boundary` ("Changes after Z3", change 1; Z1 planned a rejection); `y_pois` with x2 and f1 (ZIP) and `late_payments` with x2 and f1 (ZINB), which Z2 found to be partial divergence (code 5), not the full boundary: rejected with `inflation_not_identified`;
- **$\alpha \to 0$:** `y_zip` with ZINB: the ZIP fit is the reference;
- **outcomes:** no zeros (`y_nozero`), all zero, a value that is not a whole number (`late_payments_zi`/2; Stata's `zip` behavior recorded), negative;
- **the rest:** an inflation factor with a single level present, an inflation covariate collinear with the inflation constant, an inflation predictor missing in 25 rows (listwise deletion), few clusters, weights × 10.

**The R validation library:** haven, sandwich, numDeriv, lpSolve and pscl, all pinned; nothing added.

**The Monte Carlo (54)**, 500 replications each; the package and the R reference must agree on every interval indicator and every statistic; nominal coverage reported:
- **design A, ZIP:** `sim_count`'s covariates, cluster and weights, fresh draws of the zero-inflated outcome with the cluster factor (so robust and clustered SEs matter): robust, clustered and weighted clustered SEs, logit; a null covariate in each equation;
- **design B, ZINB without the cluster factor** (the model exact): model-based and robust SEs, logit and probit; `zinb, zip`'s statistic;
- **design C, the LR test of intercept-only inflation:** Poisson data for ZIP and NB2 data for ZINB, the share of rejections at 5% against the $\bar\chi^2_{01}$ level (Z0: 0.052 and 0.060). **The size is over all 500 replications** (the owner, after Z3): a fit at the full boundary is reported with LR = 0 and counts as not rejected; a failed fit is counted apart and fails the run if it is one-sided. The boundary share is reported beside it.
- **The ridge searches** (the owner, after Z3). The package runs its own (Z1, step 6) and rejects a fit it moves; after script 54's rerun it also runs the separation search (Z1, step 6), and the reference gains a third search, the separation limits (`sep_search()`): for every zero, `lpSolve`'s maximum of $z_i'd$ subject to $Z_+d \le 0$ and $-1 \le d_l \le 1$ on the unscaled design; for each distinct maximizing vertex where it exceeds $10^{-8}$, the supremum along it with no Newton: the fit without inflation (`zi_plain()`) on the rows not sent to $\pi = 1$. That is the limit, because those rows contribute 0, and with a constant in the inflation equation a small shift of it sends every other row, including the positive counts on the boundary hyperplane, to $\pi \to 0$ (checked in Z4: on replication 293 the package's restart ends at NB2's $\ell$ on the other 1,970 rows, within $10^{-8}$). It is computed once per design and replication, and not in design C, whose inflation equation has the constant alone and so no separating direction. The reference's two other searches run, as before, on every converged reference fit, once per link and weighting (the SE types share the estimate), each with the reference's own Newton (`zi_newton()`) from its own estimate: the same $\pm 40$ search (`ridge_search()`: one inflation coefficient at $-40$ and then $+40$, for each in turn), and an independent one, so that the reference does not share the package's blind spots (`random_search()`: 10 starts with every inflation coefficient drawn uniformly on $[-40, 40]$ and the other parameters at the reference's estimate). A point above a fit by more than $10^{-6}$ relative "moves" it. **The package's separation rejections, checked** (after the first full run with the separation search): neither side's separation search is exhaustive (Z1, step 6), and in that run the package rejected design B replication 404, logit, by a separation of 27 zeros whose limit lies 0.060 above the fit, while no vertex of the reference's LPs separated those zeros together, so the reference kept the fit and the run stopped on a one-sided failure. So the reference also checks every rejection by the package's separation search (`sep_confirm()`): the zeros the package's direction sends to $\pi = 1$, on the unscaled design, must be as many as it reports, `lpSolve` must confirm that one direction separates them all (the maximum of $t$ subject to $Z_+d \le 0$, $z_i'd \ge t$ for each of them, $-1 \le d_l \le 1$ and $t \le 1$ exceeds $10^{-8}$), and the limit is computed as in `sep_search()`. A confirmed limit above the reference's fit fails the reference fit too (search `pkg_separation` in the ridge file); an unconfirmed rejection stays one-sided and stops the script. A reference fit that any of the three moves counts as failed, recorded with that point; a converged package fit that any reference search moves is a package defect, and the script stops after writing its outputs. The counts, by design, fit and search, are in the summary, and every search, with both implementations' $\ell$, is in `54_coverage_mc_zi_ridge.csv`; the package's own rejections are in the failures file. Added after Z3's replication 284, where the reference converged to a local maximum 1.51 below a ridge; the package-side $\pm 40$ search of the run after Z3 moved into the package (Z1, step 6).
- **In every design, the share of replications in which `starts_differ` fires** (Choices, 6): under 1% in each design gives the INFO Notice; otherwise the rate is recorded and it stays silent.
- **Seeds:** design A $46261027 + r$ (the block reserved for phase 2), B $46761027 + r$, C $46861027 + r$ (Poisson) and $46961027 + r$ (NB2), $r \le 500$: blocks 46761028–46761527, 46861028–46861527 and 46961028–46961527, disjoint from every block of Section 4. **The reference's random starts** (the owner, after Z3): $47461027 + 6(r - 1) + s$, with slot $s$ = 1 and 2 for design A unweighted and weighted, 3 and 4 for design B logit and probit, 5 and 6 for design C ZIP and ZINB: block 47461028–47464027, disjoint from every other block. **Script 55's random problems** (after script 54's rerun): $47561027 + p$, $p \le 1000$: block 47561028–47562027, disjoint from every other block (a search of the repository on 2026-11-06 found no seed in it).

**Decision rule:** CONVENTIONS 7, with the covariance rule of 2026-11-04.

#### Tests (`tests/testthat/`, added)

- **Z1. Parity with the Stata references,** both models × the ten grid cases: coefficients of both equations, SEs, $z$, $p$, CIs, $\ell$, $\ell_0$, the model test, McFadden's $R^2$, AIC, BIC, $\ln\alpha$ and $\alpha$, the IRRs, AMEs, MEMs, predictive margins, the frequency table's predicted shares, the average $\pi$, the Zero Inflation table and ZINB-against-ZIP's statistic.
- **Z2. Parity with the R references.**
- **Z3. Headless `poissonreg()` and `nbreg()` with `zeroInflated = TRUE`:** every table and its visibility; the Equation column; the footnotes word for word, the three Zero Inflation $p$ cases included; the defaults (robust for ZIP, model-based for ZINB, ZD1); the hidden statistics under robust SEs and weights; `inflation_ignored` with the checkbox off; the syntax-mode call reproducing every table.
- **Z4. Edge cases** (script 50's file), each against its R reference (50b) where the estimate exists and against Stata's (the command's where it reaches the maximum, `ziml`'s where it does not): every case of the list above, with the code and the message's data asserted for each rejection and Notice. The full-boundary cases (`y_few` in ZIP and ZINB, with predictors and with the intercept alone; `x_zpos` in ZINB's count equation; with an inflation covariate missing in 25 rows; weighted and clustered) are fits: identical to phase 1's fit on the same rows, $\pi = 0$, LR 0 and its $p$ (1 or blank), the note's data. **The ridge search's cases** (the owner, after Z3): script 54's design B replications 168 (logit and probit), 293 and 443 (logit), drawn as the script draws them, ZINB with model-based SEs: `inflation_not_identified`, naming f1: High income, with the coefficient and value the search started from and $\ell_{\text{ridge}} > \ell + 10^{-6}|\ell|$; with both searches switched off, the same data give an identified fit at that $\ell$. **The separation search's case** (the owner, after script 54's rerun): replication 293, probit: `inflation_not_identified` with `search = "separation"`, naming Intercept and x2, 30 zeros separated, the direction $(-1, 0.416, -0.266, -0.372)$ in (constant, x2, Middle, High); the separated rows are zeros only, the largest x2 in each income group (22, 7, 1), each above that group's largest x2 among the positive counts; the point reached equals NB2's $\ell$ on the other rows within $10^{-8}$; with the separation search switched off, the ridge search finds nothing and the identified fit is reported. Replication 404 (after the first full run with the separation search): 27 zeros separable (3, 15, 9 by income group), whose limit lies 0.060 above the logit's fit and 0.064 below the probit's, so the logit is rejected with `search = "separation"` and the limit equals NB2's $\ell$ on the other rows within $10^{-8}$, and the probit is kept. `test-lp-simplex.R` checks `lp_cone_support()` against vertex enumeration on 40 problems with three columns (600 LPs), that skipping covered zeros finds the same separated zeros, and, on script 54's design A replication 463 (the pivot of rounding size), every one of the 919 zeros' LPs by its optimality certificate: the point is in the polytope, the dual solution is feasible, and the two objectives are equal.
- **Z5. The starts:** both run; the higher maximum kept; `starts_differ` on the ridge case (Z3's choice of case: ZINB with start A's High-income inflation coefficient at $-40$; "Z3 result").
- **Z6. `.init()` on a zero-row data frame** with inflation on, both analyses: the Equation column, the inflation rows from the factors' levels, the Zero Inflation table's rows.
- **Z7. Convergence:** a refit at stricter thresholds agrees within $10^{-12}$; a low iteration limit gives `not_converged`.
- **Z8. The R equivalent block** (`r-equivalent-countzi`) reproduces the tables under the decision rule.
- **Z9. The derivatives:** the analytic score against central differences of the log likelihood, and the analytic information against central differences of the analytic score, in base R (no package beyond testthat), within $10^{-6}$ relative; ZIP and ZINB, logit and probit, at the estimate and away from it. Z0's `numDeriv` check (within $1.1 \times 10^{-10}$) stays in the exploration.
- **Z10. Phase 1 unchanged:** with `zeroInflated = FALSE`, every phase 1 test passes unchanged, and a 0.7.0 call (no inflation arguments) gives identical results; at the full boundary, `zeroInflated = TRUE` returns the `zeroInflated = FALSE` fit unchanged in every table and fit statistic, with the note `inflation_boundary` added; the ASCII guard and `test-messages.R` cover the new codes.

#### Click-through items (added to `uitest/clickthrough_poissonreg.yaml` and `clickthrough_nbreg.yaml`)

Expected values from the estimator or the references (CLAUDE.md, "UI suite"); messages with data checked through `text_source`. For each analysis unless marked, on `sim_count` (`late_payments_zi` on x1, x2, f1, exposure `months_observed`):
- **Z1.** Zero-inflated model on with x2 and f1 in the inflation boxes: every visible table, the Equation column and the inflation rows, the Zero Inflation table (Poisson: LR blank under the robust default; NB2: LR with a blank $p$ under model-based), the selected SE radio button unchanged by the checkbox.
- **Z2.** The inflation boxes emptied: intercept-only inflation; under Model-based, the LR test with its $\bar\chi^2_{01}$ $p$ and its footnote.
- **Z3.** The probit link: the inflation rows and footnotes change, the rest as computed.
- **Z4.** Each SE type with inflation; Clustered with `cluster_id`; probability weights (the blank cells and footnotes).
- **Z5.** The checkbox off with the inflation boxes filled: the `inflation_ignored` Notice and the phase 1 tables exactly.
- **Z6.** An inflation factor with a level all at 0 (the WARNING) and one with a level all positive (the rejection), from columns made by data edits; an inflation covariate that separates the zeros (the rejection).
- **Z7.** No zeros: the rejection (a computed column `late_payments_zi + 1`, by data edit).
- **Z8.** NB2: `late_payments` with x2 and f1 in the inflation equation: `inflation_not_identified`, naming Intercept and f1: Middle income (corrected after Z3: Z2 found this case to be code 5, partial divergence, not the full boundary). Poisson: the same outcome fits (Z0: interior). The full boundary, reported as the fit without inflation with the INFO Notice `inflation_boundary`: Z5 picks a case on bundled data (a computed column if none exists).
- **Z9.** NB2: the Overdispersion Test against ZIP and its footnote; the Dispersion table's footnote.
- **Z10.** AMEs, MEMs and predictive margins with inflation, on and off: values unchanged elsewhere; a variable only in the inflation equation (x2 moved out of the count covariates).
- **Z11.** The frequency table with inflation.
- **Z12.** Syntax mode: the call shown, then run in R, reproducing the tables (headless, test Z3).
- **Z13.** A file saved under 0.7.0 reopened: the 0.7.0 results unchanged; then inflation turned on and saved and reopened under 0.8.0.
- **Z14.** A timed item: one full fit with inflation, as item 18.

#### Phases Z2 to Z7, with Z1's detail

| Phase | Work | Done when |
|---|---|---|
| Z2 | Stage A: `zi_r_lib.R`, `50a` and drafts of 50 to 53, run in scratch. Stage B, after owner review: the references and the comparison | Stata and R agree under the decision rule for every grid and edge case; every reference file is recorded in `SHA256SUMS`. **Done 2026-11-06** ("Z2 Stage A result", "Z2 Stage B result") |
| Z3 | The estimator's second equation in `countreg_fit()` (`R/countreg_zi.R` for the zero-inflated likelihood and checks), tests Z1, Z2, Z4, Z5, Z7 and Z9; script 54 | Those tests pass, and every Monte Carlo indicator and statistic agrees. **Done 2026-11-06** ("Z3 result"); changed 2026-11-07 ("Changes after Z3") |
| Z4 | The jamovi layer: options, panel, results, footnotes and Notices of this section; tests Z3, Z6, Z8 and Z10; the README's R equivalent block | Tests pass; the module builds and installs into 2.7.41 (hard rules 2 and 7). **Done 2026-11-07** ("Z4 result") |
| Z5 | The click-through items above | Both series pass. **Done 2026-11-07** ("Z5 result") |
| Z6 | Fresh-clone verification | The independent run agrees. **Passed 2026-11-08** ("Z6 result") |
| Z7 | Release 0.8.0: versions, README (Count Regression's zero-inflation part, the Stata equivalence and R-defaults rows above, the known behaviors: Stata's silent fits on separation, `zinb`'s ridge, `vuong` refused, `pscl`'s ZINB sandwich), NEWS | The gate passes; the owner approves. **Gate passed 2026-11-08** ("Z7 result"); **approved by the owner 2026-11-08** |

#### Choices made in Z1 (settled by the owner, 2026-11-06)

**Choices 1 to 5 and 7 are settled as written. Choice 6 is changed** (owner, 2026-11-06): `starts_differ` stays recorded in the fit, and Z3's Monte Carlo counts how often it fires on ordinary data, in each design. If it fires in under 1% of the replications of every design, the analyses add the INFO Notice `starts_differ`: "Two starting values reached different maxima; the higher one is reported." If it fires more often, it stays silent and the rate is recorded here. Z3 records the decision either way.

1. **A value that is not a whole number is rejected with inflation, in Poisson Regression too.** ZIP's likelihood is for counts and, unlike Poisson's, its estimates are not consistent when only the mean is right. Alternative: accept it with a Notice, as phase 1's Poisson does. Stata's `zip` behavior is recorded in script 50.
2. **The Goodness of Fit table is hidden with inflation.** The deviance and Pearson statistics test the Poisson variance; ZIP's Pearson statistic has no standard reference distribution with its estimated inflation. The Zero Inflation table takes its place.
3. **MEMs with inflation** are evaluated at the means of both equations' predictors. **Confirmed in Z2 Stage A:** `margins, atmeans` after `zip` and `zinb` does the same (the MEM check, `infonly_oim`: 82 of 82 values agree).
4. **The Zero Inflation table has its own checkbox,** on by default, so a student can hide it like the other optional tables; it is shown only with inflation on.
5. **The count rows keep phase 1's plain row keys** and only the inflation rows carry `eq:inflate|`, a change from Section 3's plan of `eq:count|` keys, so that 0.7.0's UI items and saved files keep their rows.
6. **`starts_differ`** is recorded in the fit; whether it also gives an INFO Notice is decided by Z3's Monte Carlo (the rule above). **Decided in Z3: the INFO Notice** (at most 0.4% in any design; "Z3 result").
7. **Separation in the count equation with inflation on** keeps CD6's rule and messages, prefixed "Count equation:".

### Z2 Stage A result (2026-11-06)

**Status: Stage A done, for the owner's review of the scripts** (as C2's Stage A). Scripts 50, 50a, 50b, 51, 52 and 53 and `zi_r_lib.R` were written and run end to end, with `RAIDERMETRICS_REF_DIR` set to a scratch folder outside the repository (`jamovi_dev\z2_scratch`). Nothing was written to `validation/reference`, `validation/data`, `validation/output` or `data`. Stata ran in batch mode at the tight tolerances; every Stata fit is polished by `ziml`, and every fit without inflation by `cntml`.

**Run times on this machine,** one script at a time: 50, 401 s; 50b, 24 s; 51, 74 s; 52, 44 s; 53, 11 s.

**The results:**

| Comparison (script 53) | Values | Pass | Largest difference |
|---|---|---|---|
| The grid, Stata (51) against R (52), 11 cases × ZIP and ZINB | 7,109 | 7,109 | $1.9 \times 10^{-7}$ relative (a MEM variance; `margins`' numerical derivatives); coefficients and $\hat V$ within $6.7 \times 10^{-13}$ and $3.4 \times 10^{-12}$ |
| The MEM check (`infonly_oim`) | 82 | 82 | within the grid's |
| The edge cases, judged Stata against R (50 against 50b) | 889 | 889 | $8.6 \times 10^{-13}$ |
| The edge cases, `ziml` against R | 860 | 860 | $4.6 \times 10^{-11}$ |

- **`ziml` agrees with `zip` and `zinb`** at their tight tolerances in all 22 grid fits: $b$ within $5.4 \times 10^{-11}$ relative, $\ell$ within $3.2 \times 10^{-16}$, with no polish step except one (`zinb`, `same_oim`, one step) [51's log].
- **The ZIP fits converge in 5 or 6 iterations at the tight tolerances; `zinb` with `inflate(_cons)` on `late_payments` stops with r(430) at the maximum** (as `nbreg` does, Section 4, "Notes on references"), so that case is judged against `ziml`.
- **$\ell_0$** (Z1, Stata's `e(ll_0)`) is reproduced in every case. For ZINB with `inflate(_cons)` the constant-only zero-inflated fit does not exist ($\pi \to 0$), and both scripts take the constant-only NB2 fit ($\ell_0 = -3146.624866$), the source column agreeing (`ll_0_source` 2).
- **The analytic Jacobians of the margins** (`zi_r_lib.R`) agree with `numDeriv`'s within $1.7 \times 10^{-9}$ (margins) and $1.2 \times 10^{-8}$ (the frequency table) [52_r_zi_crosscheck.csv].
- **Z1's Choices 3 is confirmed: `margins, atmeans` after `zip` and `zinb` evaluates both equations' predictors at their means.** In `infonly_oim`, x2 is in the inflation equation only. Stata's `r(at)` holds x2 at its mean, $-0.1718995$, and all 82 MEM values and SEs agree with the R reference's formula $(1 - F(\bar z'\gamma))\exp(\bar x'\beta)\bar e$.
- **`pscl::zeroinfl` (reported, unjudged), at `reltol = 1e-15`:**
  - ZIP: $b$ within $2.2 \times 10^{-8}$, SEs within $1.7 \times 10^{-6}$;
  - ZINB logit: $b$ within $4.8 \times 10^{-7}$; robust and clustered SEs off by 56% and 59%, θ's row and column missing;
  - **ZINB with the probit link: `converged = TRUE` at $\ell$ 1.343 below the maximum**, its estimates up to 29.5 times off (relative) [53_pscl_report.csv]. This adds to the reasons recorded in Z0 a.

**Edge-case behavior** (53_zi_edge_table.csv):
- **`zip` fits a non-integer outcome** (`y_half`) with rc 0 and no note at all; `zinb` ends r(430). This bears out Z1's Choices 1.
- **Separation** (`dpos`, `dzero`, `f4`, `f4p` in the inflation equation): `zip` and `zinb` report "converged" with no message: |b| about 42 at the tight tolerances and 20 at their defaults; `zinb`'s largest SE is $1.9 \times 10^{8}$ to $6.9 \times 10^{8}$, with rank($\hat V$) 1. Covariates positive only at, or only off, the zeros: r(430) at the tight tolerances; at the defaults `x_zpos` gives "converged" with a coefficient of 797 (ZIP) and 756 (ZINB).
- **The rejections:** no zeros, "never equal to zero; use poisson instead" and a fit with |b| 46; all zeros and a negative value, r(459).
- **An inflation factor with one level present:** "note: 1.fsingle omitted because of collinearity", and the level appears as `1o.fsingle` in `e(b)`. `zi_design()` lists it as omitted in the same form.

**Found in Stage A: a fourth way the maximum fails to exist** (code 5 in scripts 50 and 50b). Z0 d listed separation (code 0) and the boundary $\pi \to 0$ for every row (code 3). Three cases fit neither:

| Case | $\ell$ approached | Without inflation | Stata (tight / default) |
|---|---|---|---|
| ZINB, `dpos` in the count equation | $-2866.6755$ | $-2870.4508$ | "converged" with no message: the High-income inflation coefficient at $-35.0$, SE $1.3 \times 10^{7}$, rank 3 of 12 / "converged", $-15.1$ |
| ZINB, `late_payments` with x2 and f1 in the inflation equation | $-3255.6475$ | $-3257.7009$ | r(430), $\lvert b\rvert$ 692 / "converged", $\lvert b\rvert$ 30.3 |
| ZIP, `y_pois` with x2 and f1 | $-2962.5541$ | $-2964.4479$ | r(430), $\lvert b\rvert$ 257 / "converged", $\lvert b\rvert$ 20.7 |

The inflation coefficients diverge, so that $\pi \to 0$ for some rows only. The supremum lies above the fit without inflation, so Z1's full-boundary test (every $\pi$ below $10^{-8}$ and $\ell$ equal to the fit without inflation) does not apply, and there is no separation, so the LP check does not apply either. For `dpos` in ZINB's count equation, the profile of $\ell$ in the High-income inflation coefficient rises monotonically to the supremum: $-2869.765$ at 2, $-2867.306$ at $-2$, $-2866.678$ at $-8$, and $-2866.6754617$ at $-30$. Every refit converges, so no finite maximum exists. C2b/C2c catch all three, with $\kappa(I)$ from $3.8 \times 10^{15}$ to $7 \times 10^{15}$ after the iteration limit (50b uses C2b's threshold, $10^{14}$). **Z1's after-fit rule therefore rejects them, but its message `inflate_separation_combination` says the predictors separate the zeros, which is false here.** The owner decides the wording at the end of Stage A ("Z2 Stage A, for the owner").

**Two other Z1 cases changed code** when the R classification ran, both recorded in 50's header: ZINB with `x_zpos` in the count equation is the full boundary (code 3: NB2 with `x_zpos` predicts every zero, $\pi \to 0$ everywhere), not an existing estimate; and ZINB with `dpos` in the count equation is code 5, above.

**The starts** (Z1, Choices 6): in the grid, start A was kept everywhere except ZINB with weights, where start A did not converge and start B did; `starts_differ` (both converged, different maxima) did not fire in any grid or edge fit. On ZINB with the probit link, start B stopped below the maximum without converging. Z3's Monte Carlo counts `starts_differ` per design.

**The scripts as run:** 50's header lists the codes 0, 1, 2, 3 and 5. 51 adds the case `infonly_oim` (the MEM check) to Z1's ten. 53 judges the grid, the MEM check and the edge cases, and writes `pscl`'s comparison to its own CSV. Every R script passed the validation library's namespace check: 16 packages from the library for 50b and 52, 18 for 53.

#### Z2 Stage A, for the owner (settled 2026-11-06)

**Both settled by the owner:** Stage B approved (below), and the recommended message adopted as `inflation_not_identified`, with the owner's addition that the terms carrying the diverging direction are named when the diagnostics identify them clearly (Z1's Rejections and Notices table gives the rule and its threshold).

1. **Approve the scripts for Stage B,** which runs them into `validation/reference` and `validation/output` with the hashes recorded in `SHA256SUMS` (CLAUDE.md, hard rule 1).
2. **The after-fit message for code 5.** Recommended: replace `inflate_separation_combination` by `inflation_not_identified`, one message covering both causes, since the after-fit diagnostics cannot tell them apart: "Inflation equation: the likelihood keeps rising as some inflation coefficients go to plus or minus infinity, so the probability of an excess zero would be exactly 0 or 1 for some rows. This happens when the inflation predictors separate the zeros of {dep} from the other counts, or when some rows show no excess zeros beyond the count model's. Remove one or more inflation predictors, or fit the model without zero inflation." Alternative: two messages, chosen by the direction in which the fitted $\pi$ diverge ($\pi \to 1$ for some rows: separation; $\pi \to 0$ only: no excess zeros for those rows), at the cost of a rule Z3 must calibrate.

### Z2 Stage B result (2026-11-06)

**Status: done.** Scripts 50, 50b, 51, 52 and 53 ran in that order with `RAIDERMETRICS_REF_DIR` unset, into `validation/reference` (27 files: `stata_zi_edge_behavior.dta`, `stata_zi_{zip,zinb}.dta`, `r_zi_edge_{zip,zinb}.rds` and the 22 `r_zi_<model>_<case>.rds`) and `validation/output` (the two `log using` logs and six CSVs). Run times: 50, 381 s; 50b, 24 s; 51, 73 s; 52, 43 s; 53, 8.5 s. Script 53: the grid 7,109 of 7,109, the MEM check 82 of 82, the edge cases 889 of 889 (judged) and 860 of 860 (`ziml`), as in Stage A.

**Against Stage A** (`jamovi_dev\z2_scratch`):
- byte-identical: all 24 R reference files and all six CSVs;
- the three Stata files: every value equal, except 127 rows of the edge file's run times (quantity `seconds`); every other column of every row equal; their bytes differ in the `.dta` header as phase 1's did (Section 4, "Rerunning the pipeline (C6)");
- the two logs: 9 and 11 lines differ, the log's path and its opening, run and closing times.

**The hashes:** the 27 files are added to `validation/reference/SHA256SUMS` (177 files), and `test-reference-hashes.R` passes. The batch logs were scanned as CONVENTIONS 7 says (the serial number and both banner lines found nowhere, in the working tree, `jamovi_dev\z2b`, any revision, message or identity) and deleted.

#### Teaching notes (for the README, Z7)

- **Fitting a zero-inflated model to data without excess zeros sends the inflation coefficients to infinity.** `late_payments` has no excess zeros beyond NB2 (Z0 c: ZINB against NB2, LR 2.2). ZINB with x2 and f1 in the inflation equation has no maximum: the likelihood keeps rising, to $-3255.6475$ against NB2's $-3257.7009$, as the inflation coefficients diverge so that $\pi \to 0$ for some rows. `zinb` reports "convergence not achieved" at the tight tolerances and "converged" with coefficients near 30 at its defaults; the module rejects it with `inflation_not_identified`, naming the terms that carry the direction (Intercept and f1: Middle income), and its remedy names f1, since the intercept cannot be removed. ZIP on Poisson data (`y_pois`) does the same. The lesson: test for zero inflation (the Zero Inflation table) before reading an inflation equation, and fit the model without inflation when the data show none.
- **The same can happen for one group only.** With `dpos` in ZINB's count equation, the High-income rows show no excess zeros: their inflation coefficient runs to $-\infty$ while the rest of the fit looks regular, and `zinb` reports "converged" with no message (the coefficient $-35$, SE $1.3 \times 10^{7}$). The module rejects it, naming "f1: High income".
- **ZIP takes overdispersion for zero inflation** (Z0 c and f): against Poisson, every statistic finds inflation in NB2 data that has none; only ZINB against NB2 separates the two.
- **A correctly specified model can still have no maximum** (added after Z3, 2026-11-07). In script 54's design B, ZINB is the true model, but the inflation coefficient of High income is weakly identified (true value $-0.5$). In 6 of the 500 data sets (replications 12, 168, 284, 293, 404 and 443) the likelihood had no maximum for at least one link: it keeps rising as some inflation coefficients diverge, for one group or for the zeros with the largest x2. The module rejects 11 of those 12 fits (replication 404's probit fit has a maximum) with `inflation_not_identified` and names the terms that carry the direction: f1: High income in 6 fits (drop f1 from the inflation equation), Intercept and x2 in 5, where the message's remedy names x2 alone: "Remove x2 from the inflation equation, or fit the model without zero inflation." (the intercept cannot be removed). `zinb` reported a converged interior point on replication 293 (Section 4, the candidate StataCorp report, item 4). The lesson: a correct model does not guarantee an estimate in a given sample, and the remedy is a smaller inflation equation.

### Z3 result (the estimator, 2026-11-06)

**Status: done.** `countreg_fit()` gains `zeroInflated`, `inflCovs`, `inflFactors` and `inflLink`. With `zeroInflated = TRUE` it hands the fit to `countreg_zi_fit()` in the new `R/countreg_zi.R` (ZIP for `model = "poisson"`, ZINB for `"nb2"`). With `zeroInflated = FALSE` the phase 1 path is unchanged, and any inflation predictors give the note `inflation_ignored`. `R/countreg_zi.R` has no `jmvcore` dependency and shares no code with `validation/zi_r_lib.R` or `ziml`. It reuses `ml_newton()`, `binreg_newton()` (start A), `binreg_equilibrate()`, `binreg_model_test()`, `binreg_delta_table()`, `binreg_fill_rows()`, `binreg_odds_ratios()`, `countreg_rows()` (the count equation's per-row derivatives), the sample and design steps and CD6's checks.

**The fit's contents:**
- the coefficient table with an `equation` column (`count`, `inflate`); the inflation keys carry the prefix `eq:inflate|`;
- the IRRs (count equation only), $\ln\alpha$ and $\alpha$, AMEs, MEMs (at the means of both equations' predictors, as Stata's `atmeans`) and predictive margins on $E(y) = (1 - \pi)\mu$, the frequency table, the average $\pi$ with its SE;
- the Zero Inflation statistics: the fit without inflation ($\ell$, AIC, BIC, predicted zeros), the LR statistic (its $\bar\chi^2_{01}$ $p$ only with intercept-only inflation), ZINB against ZIP;
- the starts: `start`, `ll_starts`, `status_starts`, `starts_differ`.

**Details fixed in Z3:**
- **Non-positive-definite starts.** In 7 of design B's probit replications (script 54's first run) both starts lay where the information is not positive definite. `ml_newton()` stops there with "singular" before its first step, so the package returned `not_converged` where the reference converged. `countreg_zi_climb()` now takes eigen-modified ascent steps from such a point: the Newton step with each eigenvalue of the information replaced by its absolute value, floored at $10^{-8}$ of the largest, with step-halving. It stops once the information can be equilibrated and factored, after at most 50 steps, and `ml_newton()` resumes from there. **This path is used only by zero inflation:** `countreg_zi_climb()` is called only from `countreg_zi_newton()`, and `ml_newton()` (`R/ml_common.R`) is unchanged. Replications 141, 153 and 289 then reach the reference's maxima to the printed digits ($-2969.988291$, $-2993.244526$, $-2865.320304$).
- **C2c added after the fit.** ZINB's `dpos_cnt` case "converged" on a ridge. Its equilibrated $\kappa$ was 35, so C2b passed, but the relative information of the High-income inflation coefficient was $1.5 \times 10^{-23}$. A fit is identified only when Newton converged, the equilibrated $\kappa \le 10^{14}$, and every parameter's relative information $H_{pp}/\sum_i w_i d_{ip}^2$ is at least $10^{-10}$ (C2c, as `ordreg_c2c()`). C2c applies whatever Newton's status; C2b only where Newton converged. A singular information where Newton stopped short (`maxIter = 0`) is not evidence of divergence and gives `not_converged`.
- **The naming rule** (Z1's Rejections and Notices table). The owner's 0.9 rule is used as written when one eigenvalue of the scaled information is below $10^{-10}$. In `late_payments` (ZINB) and `y_pois` (ZIP) the estimate ends with two such eigenvalues: one direction diverges, and the other is flat. In `late_payments` the null space is spanned by Intercept with Middle income (0.74 and 0.26 of the squared weight) and by High income alone (the High-income rows are already at $\pi \approx 0$). Taking the smallest eigenvector named "f1: High income", a coefficient that is only flat, at 2.8. The travelled path projected onto the null space names "Intercept" and "f1: Middle income", which diverged (to $-54.3$ and $+40.9$). The same projection gives "Intercept" and "f1: High income" for `y_pois`, and "f1: High income" for `dpos_cnt` (one null eigenvalue).
- **`starts_differ`** is TRUE when both starts converged and their $\ell$ differ by more than $10^{-6}|\ell|$. Test Z5's ridge case: ZINB on `late_payments_zi` with start A's High-income inflation coefficient at $-40$. That start "converges" on the ridge at $-2881.8859$, 1.53 below the maximum $-2880.3543$ that start B reaches, as `zinb` did on Z0's `zinb_ioff`. Z1 named Z0's `zinb_ioff` first, but it needs an inflation offset, which neither the package nor the estimator's internal functions take; this exposure-only ridge is the rebuilt case Z1 allowed for.

**Tests** (`tests/testthat/`):
- `helper-countreg-zi.R`, the readers and canonical names;
- `test-countreg-zi-parity.R`, Z1 and Z2: both models × the grid fits against scripts 51 and 52 (coefficients, $\hat V$, IRRs, AMEs, MEMs, predictive margins, fit and Zero Inflation statistics, the frequency table, the average $\pi$), the offset case, and the default SEs;
- `test-countreg-zi-edge.R`, Z4: every case of 50b against its R reference and Stata's judged fit, every rejection with its data (the three code-5 cases with their named terms), the outcome rules;
- `test-countreg-zi-misc.R`, Z5 (the starts, the ridge case, the note), Z7 (one more Newton step moves nothing; `maxIter = 0` gives `not_converged`), Z9 (the analytic score and information against central differences, ZIP and ZINB, logit and probit, at and away from the estimate), and Z10's estimator part (`zeroInflated = FALSE` gives phase 1's fit, with `inflation_ignored`).

Together: 100 tests, 5,966 expectations, 0 failed. **The full suite, pinned (Rterm, High, performance cores): 816 tests, 0 failed, 8 skipped (the standing Stata weighted AIC and BIC skips), 37,497 expectations, 15.4 min,** jmvcore 2.7.35.

**The other analyses are unaffected.** Every phase 1 test passes unchanged. Script 49 (count regression's Monte Carlo, the only earlier one that calls `countreg_fit()`) was rerun into a scratch folder: its four outputs, the indicators included, are byte-identical to the committed files (4.6 min). The earlier Monte Carlo scripts of the other analyses were not rerun: `ml_newton()` and every file they load are unchanged.

**The Monte Carlo (script 54), 500 replications per design, 56.6 min pinned: passes.**
- The package and the reference agree on all 53,444 interval indicators and all 12,990 statistics under the decision rule. The statistics are the model tests, the null-covariate Wald tests, the LR tests of zero inflation, ZINB against ZIP, and design C's boundary indicator and LR statistic.
- **Failed fits:** replication 284 of design B only, in both implementations, so none is one-sided. Its High-income rows show fewer zeros than the others (47%, against 59% and 55%).
  - **Logit:** the package rejects it with `inflation_not_identified`, and the reference stops at its iteration limit at the same $\ell$, $-2980.84788$.
  - **Probit:** the reference converged to a regular point, $\ell = -2982.7504632$ (positive definite information, $\kappa$ 399). The package's start A reached the same point, and its start B reached $-2981.2379023$ with the High-income inflation coefficient at $-10.4$. The profile in that coefficient rises monotonically from $-2982.63$ at $-1$ to $-2981.2379023$ at $-8$ and beyond. The reference's point is therefore a local maximum, not the supremum. The package's rejection is right, and the reference had missed the ridge because its start B stopped at its iteration limit below it.
- **Script 54's adjudication** (added in Z3, before its final run). Where the package rejects with `inflation_not_identified` and the reference converged, `ridge_search()` restarts the reference's own Newton from its estimate with each inflation coefficient at $\pm 40$. A point above the reference's maximum by more than $10^{-6}$ relative makes the reference fail too, recorded with that point in `54_coverage_mc_zi_failures.csv`. For replication 284 it found $-2981.2379023$ from `inflate:3.f1` $= -40$, the package's value.
- The first run (55.3 min) stopped on 14 one-sided failures, the non-positive-definite starts above. The second (68.6 min), after the climb, stopped on replication 284's two probit fits; the ridge search and the per-fit `starts_differ` rates were then added. The outputs are in `validation/output/54_coverage_mc_zi_{indicators,stats,summary,failures}.csv`, and, from the reruns after Z3 on, a fifth, `54_coverage_mc_zi_ridge.csv` (every reference search; "Changes after Z3").

**`starts_differ` (Z1, Choices 6): decided, the INFO Notice.** The share of fits completed by both implementations in which the package's `starts_differ` fires, by design and fit (once per link and weighting):

| Design, fit | Fits | `starts_differ` (package) | (reference) | Start B kept |
|---|---|---|---|---|
| A, ZIP logit, unweighted | 500 | 0 | 0 | 0.020 |
| A, ZIP logit, weighted | 500 | 0 | 0 | 0.046 |
| B, ZINB logit | 499 | 0 | 0.008 | 0.202 |
| B, ZINB probit | 499 | 0.004 (2) | 0.010 | 0.204 |
| C, ZIP intercept-only (interior fits) | 144 | 0 | 0 | 0.125 |
| C, ZINB intercept-only (interior fits) | 263 | 0 | 0 | 0.266 |

It is under 1% in every design, so the fit carries the note `starts_differ` (data: the reported $\ell$, both starts' $\ell$, the start kept), which the jamovi layer shows as the INFO Notice "Two starting values reached different maxima; the higher one is reported." (Z4). Replication 284's probit fit, whose starts differ, is rejected and so shows no Notice.

**Nominal coverage of the package's 95% intervals** (reported, not required):

| Design, SEs | Count equation | Inflation equation | AMEs | $\ln\alpha$ |
|---|---|---|---|---|
| A (ZIP, clustered data), robust | 0.626 to 0.966 (null x3 0.638) | 0.792 to 0.948 | 0.512 to 0.944 | |
| A, clustered | 0.874 to 0.944 (x3 0.896) | 0.778 to 0.946 | 0.858 to 0.942 | |
| A, weighted clustered | 0.880 to 0.952 | 0.828 to 0.952 | 0.872 to 0.946 | |
| B (exact ZINB), logit, model-based / robust | 0.932 to 0.954 / 0.938 to 0.950 | 0.938 to 0.970 / 0.928 to 0.976 | 0.934 to 0.952 | 0.922 / 0.932 |
| B, probit (misspecified link), model-based / robust | 0.930 to 0.954 / 0.938 to 0.952 | 0.263 to 0.962 / 0.295 to 0.962 | 0.766 to 0.932 | 0.920 / 0.922 |

The probit fits' targets are the logit design values, which are not the probit's pseudo-true values, so their inflation coverage is not 95% by construction.

**Design C** (the LR test of intercept-only inflation at 5%, against $\bar\chi^2_{01}$): ZIP on Poisson data rejects in 3.6% of replications, with the maximum at $\pi \to 0$ in 71.2%; ZINB on NB2 data rejects in 6.0%, at the boundary in 47.4%. Package and reference agree on every replication. Z0's figures were 0.052 and 0.060.

### Changes after Z3 (2026-11-06 to 2026-11-07)

Three changes to Z3's estimator, each settled by the owner after a run of script 54, and the validation that goes with them. Z1's text carries each change where it applies (step 6, the Rejections and Notices table, the Monte Carlo's procedure, the tests); this subsection records why and what the runs found.

**1. ZD7's rejection of the full boundary, reversed** (the owner, after Z3's approval). Z3 rejected a fit at the full boundary $\pi \to 0$ with `inflation_boundary`. Such a fit now reports the model without zero inflation, as CD9 reports the Poisson fit when NB2's maximum lies at $\alpha = 0$: phase 1's fit on the same rows, $\pi = 0$, the LR statistic 0 in the Zero Inflation table ($\bar\chi^2_{01}$ $p = 1$ with the intercept alone in the inflation equation, blank otherwise) and the INFO Notice `inflation_boundary` in the owner's wording. The test is Z1 step 6's: the largest fitted $\pi$ below $10^{-8}$, $\ell$ within $10^{-8}$ (relative) of the fit without inflation, and no inflation level omitted as all at 0. **Why** (the owner: handle it like CD9's $\alpha$ boundary): at the full boundary the maximum exists. It is the model without inflation, a point on the edge of the parameter space ($\pi = 0$), as $\alpha = 0$ is for NB2; nothing about the count equation is unidentified, and the answer to the question the model asks (is there zero inflation?) is no. A rejection gave no estimates at all for data that simply show no excess zeros, which in design C are 71.2% of the ZIP and 47.4% of the ZINB replications. Partial divergence, where some rows go to $\pi = 0$ or 1 and others do not, is a different matter, with no maximum, and stays `inflation_not_identified`. Design C's size is now over all 500 replications, a boundary fit counted as LR = 0 and not rejected: **ZIP 0.036 and ZINB 0.060, with the maximum at the boundary in 71.2% and 47.4% of replications.**

**2. The ridge search** (the owner, after Z3's Monte Carlo: Z1 step 6, `countreg_zi_ridge()`). Script 54's rerun with the reference's $\pm 40$ search on every converged fit moved four converged, identified package fits of design B: replications 168 (logit and probit), 293 and 443 (logit). Each was a local maximum below a supremum reached as some inflation coefficients diverge (partial divergence: in 168 the High-income rows go to $\pi \to 0$; in 293 and 443 a split in x2 as well). The package now restarts Newton from every converged, identified fit with each inflation coefficient in turn at $-40$ and $+40$, and rejects with `inflation_not_identified` when a run ends more than $10^{-6}$ (relative) above the fit, naming the terms by the naming rule at the highest point. The reference gained an independent search, 10 random starts per fit, so that it does not share the package's blind spots.

**3. The separation search** (the owner, after the next rerun: Z1 step 6, `countreg_zi_separation()` and `R/lp_simplex.R`). In that rerun the reference's random start 3 moved the package's converged fit of design B replication 293, probit, by 0.92: along one direction the 30 zeros with the largest x2 in each income group go to $\pi = 1$ and all 861 positive counts to $\pi \to 0$, which no single coefficient at $\pm 40$ reaches. Z0's existence derivation missed this case and is corrected (Z0 d, condition 2): a direction with $z_i'd \le 0$ for every positive count and $z_i'd > 0$ for some zeros, the other zeros unrestricted. The package now solves, for each zero, the LP $\max z_i'd$ subject to $Z_+d \le 0$ and $-1 \le d_l \le 1$ on the scaled inflation design, with a dense simplex in base R (no new dependency), and restarts Newton along each distinct vertex found, with the ridge search's threshold and naming. **A deviation from the owner's instruction:** the owner asked for one LP maximizing the number, or a bounded sum, of separated zeros; with the other zeros unrestricted neither is a linear program (Z1 step 6 gives the reasons), so the search solves one LP per zero, which decides exactly whether that zero can be separated, and tries every vertex found. **Stata on replication 293** (`zinb`, tight tolerances, both links): return code 0 and `e(converged)` = 1 at the package's interior point, $\ell = -2859.81710802$ (logit) and $-2859.93998764$ (probit), with the same coefficients and SEs as the package's identified fit (x2 in the inflation equation 0.648 (SE 0.310) and 0.374 (0.189)). The limit on the ray is $-2859.01946592$ for both links, 0.80 and 0.92 higher, so `zinb` reports a converged maximum that is not the supremum.

**The first full run with the separation search** (264.2 min, pinned) moved no converged package fit, but stopped on five one-sided failures, each fixed before the final run:
- **Design A, replication 463** (three fits): the package stopped with a Lapack error. The simplex took a dual pivot element of $-3.0 \times 10^{-9}$, rounding error on an exact 0, and the next basis was singular. Pivot elements must now exceed $10^{-7}$ in magnitude; `test-lp-simplex.R` checks all 919 zeros' LPs of that replication by their optimality certificates, and script 55 gained design A's 500 replications.
- **Design B, replication 404, logit** (two fits): the package rejected the fit by a separation of 27 zeros (3, 15 and 9 by income group) whose limit, NB2 without inflation on the other rows, lies 0.060 above the fit. The probit fit lies 0.064 above the same limit and is kept. The rejection is right, but no vertex of the reference's own LPs, on the unscaled design, separates those 27 zeros together: which zeros a vertex separates depends on the box and so on the design's units, and neither search is exhaustive. The reference now also checks every rejection by the package's separation search (`sep_confirm()`): `lpSolve` confirms that one direction separates the zeros the package names, and the limit is computed independently. Replication 404 joined Z4's cases.

**The final run of script 54** (500 replications per design, 263.5 min, pinned) passes. No converged package fit is moved by any reference search (the $\pm 40$ search, the 10 random starts, the reference's separation search, and the check of the package's separation rejections). The package and the reference agree on all 53,192 indicators and all 12,945 statistics, and they fail on the same 22 fits, all in design B, with 0 failing in one only: replications 12, 168, 284, 293 and 443 (all four fits each) and 404 (the two logit fits). The package's own searches reject 9 of those fits by link and weighting (the robust fits share their model-based fit's estimates): 5 by the separation search (12 logit and probit, 23 zeros; 293 probit, 30; 404 logit, 27; 443 probit, 51) and 4 by the ridge search (168 logit and probit, 293 logit, 443 logit). In 293 logit and 443 logit the ridge search reaches a point above the fit first; the reference's separation search then finds the same limits as the package's probit fits, $-2859.0194659$ and $-2977.6503114$. Replication 284's fits are rejected by Newton's own divergence check, as in Z3. The reference's searches move the reference's own fit in 10 of design B's model-based fits, replications 12, 168, 293 and 443 for both links, 404 logit and 284 probit (by search: $\pm 40$ in 2 logit and 2 probit, the random starts in 1 and 1, its separation search in 3 and 3, and the check of the package's separation in 2 and 3), each of them a fit the package rejects. `starts_differ` (the package's kept start against the reference's) is 0 in every design and fit except design B's probit, 0.004 (2 of 495). Design C is unchanged: ZIP 0.036 and ZINB 0.060 over all 500 replications, boundary shares 0.712 and 0.474, no failed fit. The package's mean time per fit, its searches included: design A 1.61 to 1.63 s, design B 1.06 s (logit) and 0.88 s (probit), design C 0.19 s (ZIP) and 0.37 s (ZINB).

**Script 55** (the package's simplex against `lpSolve`, 67.8 min, pinned) passes: the two agree on every one of the 2,000 data sets, on every zero's maximum under the decision rule and on which zeros can be separated, and every maximizing point the package returns lies in the polytope (the largest $z'd$ over the positive counts $6.4 \times 10^{-15}$).

| Data sets | Number | With a separable zero | Zeros separable | Largest absolute difference | Largest relative difference |
|---|---|---|---|---|---|
| design A | 500 | 500 | 29,217 | $1.3 \times 10^{-12}$ | $8.8 \times 10^{-8}$ |
| design B | 500 | 500 | 12,840 | $9.6 \times 10^{-13}$ | $1.1 \times 10^{-8}$ |
| random, like design B | 250 | 242 | 19,121 | $9.9 \times 10^{-13}$ | $1.0 \times 10^{-8}$ |
| random, steep slope | 250 | 250 | 124,077 | $9.9 \times 10^{-13}$ | $8.6 \times 10^{-8}$ |
| random, zeros at random | 250 | 235 | 1,836 | $9.8 \times 10^{-13}$ | $2.5 \times 10^{-8}$ |
| random, zeros in the middle | 250 | 8 | 12 | $5.7 \times 10^{-13}$ | $1.2 \times 10^{-10}$ |

The relative differences are at their largest where the maximum is small, just above $10^{-6}$.

**The added time per fit** of the separation search (seconds, median of 5 runs for the bundled data and the mean over replications 2 to 41 for script 54's designs; unpinned, measured before the pivot tolerance was added):

| Data | Fit | With the search | Without | Added |
|---|---|---|---|---|
| bundled `late_payments_zi` | ZIP, logit | 0.800 | 0.450 | 0.350 |
| | ZIP, probit | 0.660 | 0.340 | 0.320 |
| | ZINB, logit | 1.240 | 0.860 | 0.380 |
| | ZINB, probit | 1.080 | 0.740 | 0.340 |
| design B, replications 2 to 41 | ZINB, logit | 1.141 | 0.864 | 0.277 |
| | ZINB, probit | 0.944 | 0.634 | 0.309 |
| design A, replications 2 to 41 | ZIP, logit, robust | 1.740 | 0.629 | 1.111 |

Design A, with five inflation columns, needs about 11 pivots per zero against 3 for design B's four. The bundled fits are all kept: 21 zeros are separable, along 2 vertices, and no restart rises above the fit.

**Tests:** Z4 gained design B replications 168 (logit and probit), 293 and 443 (logit) for the ridge search, 293 (probit) and 404 (logit rejected, probit kept) for the separation search, each with its named terms and limit, and the full boundary's report as the model without inflation; `test-lp-simplex.R` is new (the simplex against vertex enumeration, `skip_covered`, and design A replication 463's certificate). The full suite, run pinned on 2026-11-07: 823 tests (816 at Z3), 0 failed, 0 errors, 8 skipped (Stata's weighted AIC and BIC, as before), 40,223 expectations, 15.8 min.

### Z4 result (the jamovi layer, 2026-11-07)

**Status: done 2026-11-07.** The options, the panel, the results, the footnotes and the Notices of Z1 are in both analyses; tests Z3, Z6, Z8 and Z10 pass; the module builds and installs into 2.7.41 (hard rules 2 and 7). Before it, the owner's two additions after Z3's approval: Stata's result on design B replication 293 joined the candidate StataCorp report (Section 4, item 4) and the teaching notes gained design B's 6 data sets without a maximum ("Z2 Stage B result", "Teaching notes").

**The supplier inside the CollapseBox (Z1, "User interface"), checked first.** The installed compiler's schema (`jamovi-compiler/schemas/uictrlschemas.yaml`) makes a `CollapseBox` a `ControlContainer` with no restriction on its children, and `jmvtools::prepare()` compiled the panel without a message. In jamovi, a probe opened each analysis on the bundled late payments data, expanded Zero Inflation, moved x2 and f1 from the second supplier into the two boxes, chose Probit and read the syntax-mode call: in 2.7.41 (Poisson Regression) and in 28.14 (both analyses) the second supplier lists the data set's variables (those in the inflation boxes left out, `persistentItems: false`), both moves are accepted, the radio buttons and the comparison checkbox are disabled until the checkbox is on and enabled after it, and the call shows `zeroInflated = TRUE, inflCovs = x2, inflFactors = f1, inflLink = "probit"`, so the server received the options. Verified by running both series; the fallback of Z1 was not needed.

**What was built** (`jamovi/poissonreg.*.yaml`, `jamovi/nbreg.*.yaml`, `R/countreg_layer.R`, the two `.b.R` files):
- **Options** as Z1's table; both analyses' versions 0.8.0 (the module's version stays 0.7.0 until Z7). They follow `weights` in the option list, so a syntax-mode call writes them after the standard errors.
- **The panel:** the Zero Inflation CollapseBox between the checkboxes and Marginal Effects, with the checkbox, a second `VariableSupplier` holding the two boxes, the link's radio buttons and the comparison checkbox (`enable: (zeroInflated)` on the last three).
- **The results:** the four model options join every `clearWith` (`ziTable` does not); the Equation column `visible: (zeroInflated)`, "Count" and "Inflation" on every row with `combineBelow`, so each shows once per group; the **Zero Inflation table** (`zeroInflation`, `visible: (zeroInflated && ziTable)`) placed after the Overdispersion Test (NB2) or Goodness of Fit (Poisson), before the IRRs, with Z1's three rows and columns. The Goodness of Fit table is hidden by `.init()` with inflation on (`setVisible()`, so no `!` is needed in a `visible:` expression).
- **One function for every model-dependent footnote,** `countreg_layer_notes()`, called by `.init()` with the options. With inflation off every string and its order are phase 1's; test Z10 and the unchanged phase 1 tests check it.
- **The R equivalent block** in the README ("Zero-inflated count regression in base R", between `r-equivalent-countzi` markers, after the count block): about 180 lines, longer than Z1's estimate of 60 because it also computes ll0, the three variances, the dispersion and the Zero Inflation table. It fits from the model without inflation and start A only; on the bundled data that reaches the package's maximum in all ten cases (both models, the five SE and weight cases), within $9.4 \times 10^{-14}$ (relative) in every coefficient and $2.6 \times 10^{-14}$ in every SE. Its Newton stops when no step raises the log likelihood: with weights, ZINB's log likelihood cannot meet the absolute criterion of $10^{-20}$, and a first draft ran its 200 iterations (15 s) for the weighted ZINB cases.

**Wording settled in Z4** (Z1's drafts otherwise):
- **Model Fit:** the test's footnotes end, as phase 1's, with ", χ² on the number of slopes"; with an exposure: "Likelihood-ratio test of the count equation's slopes against the model with the count equation's intercept only, the same inflation equation and the same exposure, χ² on the number of slopes." When ll0 falls back to the constant-only model without inflation (Z1, "Fit statistics"), a run footnote says so: "With the count equation's intercept only, the likelihood is largest without zero inflation, so ll0 is that model's log likelihood without it."
- **Coefficients:** the model footnote follows phase 1's ("The model is for the expected count of '{dep}': E({dep} | predictors) = (1 - π) × {e} × exp(xb), where π, …"), with an offset "(1 - π) × exp({o} + xb)"; the reference levels of the inflation equation's factors are their own footnotes ("Reference level of f1 in the inflation equation: Low income.").
- **IRRs:** "Incidence-rate ratios, exp(coefficient), for the count part: …", and the intercept's footnote names "the count part's expected count".
- **Zero Inflation table:** the first footnote adds "Average π: the average probability of an excess zero." and, with weights, reads "the weighted share … each model's weighted average predicted probability of 0".
- **`inflation_not_identified`:** "the coefficient of {term} goes" for one term and "the coefficients of {a}, {b} and {c} go" for several; ln α is written with its symbol. **Changed after Z4's approval** (the owner, 2026-11-07): the remedy names the variables to remove when the inflation intercept is among the terms (Z1, "Rejections and Notices").
- **`separation_combination` with inflation:** the after-fit rule names the count equation's terms without a count of rows, so its wording is "Count equation: A combination of {terms} predicts some zeros of '{dep}' perfectly, so the coefficients would be infinite. Remove one or more of these predictors."
- **`not_converged`** is not prefixed "Count equation:" (a change from Z1's last line of the Rejections and Notices table): with inflation it comes from the Newton iterations of the whole model.
- **`dep_not_integer` for ZIP**, one value: "… but 1 value of '{dep}' is not a whole number ({v}). Uncheck Zero-inflated model to fit Poisson regression, which allows it."; `inflate_level_all_positive` with one row: "the only row with {f} = {l} has '{dep}' above 0, …".

  *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W24.
- **Syntax mode:** `inflLink` is written whenever the checkbox is on and never when it is off (it changes nothing then, even when not at its default); `zeroInflated`, `inflCovs` and `inflFactors` are left to jmvcore, which writes them when they are not at their defaults (the boxes filled with the checkbox off reproduce the `inflation_ignored` Notice).

**The full boundary's footnotes (settled here; Z1, "Results", table 11):** the fit reported is phase 1's, so `.run()` calls `countreg_layer_notes()` again with phase 1's model, which replaces every model-dependent footnote by phase 1's under the same key (and removes the inflation footnote). Tables 1 and 4 to 10 then equal the analysis without inflation exactly, values, footnotes and visibility (test Z10), the Goodness of Fit table included: it is shown again, with phase 1's values, and gives no Notice. The coefficient table's inflation rows are blank, with the table footnote "The inflation equation's coefficients are not shown: the estimated probability of an excess zero is 0 for every row, so the model without zero inflation is reported." A row of the marginal-effects tables or Predictive Margins for a predictor only in the inflation equation is blank, with the cell footnote "Not estimated: this predictor is only in the inflation equation, and the model without zero inflation is reported." The Zero Inflation table keeps its own footnotes.

**Tests** (`tests/testthat/`):
- `test-countreg-zi-headless.R` (new; 25 tests, 903 expectations): Z6, `.init()` on zero rows for three specifications (inflation predictors shared with the count equation, a covariate and a factor only in the inflation equation, intercept-only inflation), against `countreg_fit()`'s keys and labels; Z3, every table of both models in eight grid cases (model-based, robust, clustered, weighted robust, weighted clustered, probit, intercept-only inflation, an offset) equal to `countreg_fit()` exactly, the Equation column, the Zero Inflation table's cells and blanks, the defaults, every footnote word for word with the table's three p-value cases, the Notices and rejections of Z1 word for word on script 50's edge variables, `inflation_ignored`, the syntax-mode round trip with names that need quoting; Z10's layer part, the full boundary for both models with and without inflation predictors.
- `test-countreg-zi-r-equivalent.R` (new; 2 tests, 391 expectations): Z8, the README block for both models and the five SE and weight cases, under the decision rule.
- `test-countreg-headless.R` (phase 1): its check of the radio buttons' order read every `optionPart` in the `.u.yaml`, so it now reads only the Standard Errors buttons. Its `sub()` held a raw line break where `"\r$"` was meant (a no-op, since `readLines()` drops the line ends), now the escape. No phase 1 expectation changed.
- **The full suite** (pinned, 2026-11-07): 850 tests (823 after Z3's changes), 0 failed, 0 errors, 8 skipped (Stata's weighted AIC and BIC, as before), 41,517 expectations, 17.1 min.

**The build** (hard rules 2 and 7). The supplier check used a build of the YAML alone, installed into 2.7.41 (`Built` 2026-11-07 14:27:59 UTC) and then 28.14 (14:31:17 UTC). The final build was installed into 2.7.41: `Module installed successfully`, no error in the output, `Built` changed from 14:31:17 to 15:12:55 UTC, and the `.jmo` (42 entries) holds the one package `raidermetrics` and no development-only file (the README stays out). In that installed copy a second probe ran each analysis from the panel with x2 and f1 in the inflation boxes. Both equations' rows came out with "Count" and "Inflation" once each, and the Zero Inflation table matched the headless values: ZIP under robust SEs with LR blank; ZINB under model-based SEs with LR 14.9 and p blank. The Goodness of Fit table was hidden with its Notice (Poisson), unchecking the comparison hid the table, and unchecking the model hid the Equation column and the table and gave `inflation_ignored`; no error. `%APPDATA%\jamovi` outside `modules` was snapshotted before the first install and restored at the end, identical byte for byte. The awake request (display and system required) was held for the whole task, and its log shows one session throughout (RDP, active, the Default desktop, no lock).

### Z5 result (the click-through items, 2026-11-07)

**Status: done 2026-11-07.** Items Z1 to Z14 are in `uitest/clickthrough_poissonreg.yaml` (13 items; Z9 is NB2's) and `uitest/clickthrough_nbreg.yaml` (14 items), and every check passes in 2.7.41 and 28.14.

**First, the remedy of `inflation_not_identified`** (the owner, after Z4's approval): when the terms named include the inflation intercept, the remedy names the inflation equation's other variables ("Remove x2 from the inflation equation, or fit the model without zero inflation."; a factor by its name, once, so "Intercept and f1: Middle income" gives "Remove f1 …"), and with the intercept alone, "Fit the model without zero inflation."; otherwise the general remedy is kept. Z1's Rejections and Notices table, the Z4 result and the teaching notes are updated, and `test-countreg-zi-headless.R` checks the four cases (the late payments case, an intercept with a covariate and ln α, an intercept with a factor level and a covariate, the intercept alone).

**The items** follow Z1's list ("Click-through items"), on `late_payments_zi` with x1, x2, f1 and the exposure, x2 and f1 in the inflation equation:
- **Numbers** name a source on `countreg_fit()`; **every text** (footnote, Notice, error, the Equation column's labels, the Overdispersion Test's row) is the same model run headless (`text_source`: `fnote()`, `notices()`, `msg()` on `runz()`, the analysis with the item's options), never typed. Rows of the coefficient table are found as [equation, term], `expected.R`'s `ot()` reading the count analyses' equation ("Count" or "Inflation").
- **The inflation boxes** are filled from the Zero Inflation section's own variable list: `assign_from` now takes a supplier by its place among the panel's suppliers (`supplier: 2`) as well as by its label (`uitest/lib/jamovi.mjs`), since that supplier has no label.
- **Cases on the bundled data:** Z6's columns are made by data edits (`fz3`, a level whose 376 rows are all 0 every third zero, copied to Nominal; `fp`, a level whose 195 rows are all above 0; `xz`, `EXP(x2)` on the zeros), Z7's is `late_payments_zi + 1`, and Z8's full boundary is item 12's underdispersed `ydet` (π → 0 for both models; for NB2 also α = 0, so the model reported is the Poisson fit). Z8's Poisson case is `late_payments` with x2 and f1, which fits; NB2's is rejected, naming Intercept and f1: Middle income, the remedy naming f1.
- **Z13's file saved under 0.7.0** (`count_070.omv`, kept outside the repository with the earlier versions' files, `jamovi_dev\count_070.omv`): the tag `release-0.7.0` was exported (`git archive`) outside the repository, built and installed into 2.7.41 (`Built` 15:36:11 UTC), and a probe saved a Poisson and a negative binomial analysis of `late_payments_zi` at their defaults; the 0.7.0 panel has no Zero Inflation section, which the probe confirmed. The current build was then installed again (`Built` 15:45:14 UTC). The bundled data have not changed since 0.7.0.
- **Z12's run in R:** `uitest/run_syntax.R` now writes the Zero Inflation table too.
- **Z14's timing** (from the click on Zero-inflated model to settled and Ready, every table on, n = 2,000): ZIP 5.3 s and ZINB 5.4 s in the full 2.7.41 run (5,279 and 5,356 ms), 5.4 s and 5.3 s in 28.14 (5,372 and 5,328 ms), 5.5 s and 5.3 s in the dev runs (5,536 and 5,327 ms). Phase 1's item 18 (everything on, no inflation) took 5.3 to 5.5 s in the same runs.

**Runs** (each under the suite's rules: one unbroken, unlocked session, the display held, `%APPDATA%\jamovi` snapshotted and restored identical byte for byte):
- **Dev runs in 2.7.41**, the Z items alone: poissonreg 287 of 287 checks (`uitest/results/2.7.41_2026-11-07`), nbreg 290 of 290 (`2.7.41_2026-11-07_2`).
- **All seven item files in 2.7.41** (`2.7.41_2026-11-07_3`, 16:25:56 to 18:12:29 UTC): 173 items, 2,764 of 2,764 checks, PASS (poissonreg 599, nbreg 585).
- **The build for 28.14:** `Module installed successfully`, no error in the output, `Built` from 15:45:14 to 18:13:29 UTC (R 4.6.0); the `.jmo` (43 entries, the README among them since R 4.6 installs it) holds the one package `raidermetrics` and no development-only file.
- **The first 28.14 run** (`28.14_2026-11-07`) stopped at 18:38:00 UTC with `RESULT: NOT RUN` ("session state unknown: the session helper stopped reporting") after 696 checks, all passing (poissonreg's 31 items and ordreg's first four). No check failed and the session did not change: the monitor's last rows show session 1, RDP-Tcp#0, Active, not locked; the LocalSessionManager and RemoteConnectionManager logs have no event in that hour; the awake log shows the same session throughout. The helper (`session.ps1`) writes a line every second, and none was read for more than 5 s while ordreg item 4 quit (8.7 s, against about 6 s for the others). The monitor's row before the stop came 8.9 s after the previous one instead of 5 s, and its CPU readings had not changed since 18:37:43, so the runner's event loop and the helper both stalled for several seconds. The cause was not found. The whole run was repeated, not the items after the stop.
- **All seven item files in 28.14** (`28.14_2026-11-07_2`, 18:41:51 to 20:29:35 UTC): 173 items, 2,764 of 2,764 checks, PASS.
- **The 2.7.41 build installed at the end:** `Module installed successfully`, `Built` from 18:13:29 to 20:30:17 UTC (R 4.5.0), the `.jmo` (42 entries) holds the one package and no development-only file; jamovi closed. `%APPDATA%\jamovi` outside `modules` was restored to the snapshot taken before the task's first install, identical byte for byte. The awake log has 3,529 readings, all one session (session 1, RDP-Tcp#0, Active, the Default desktop, no lock).

**Tests:** the full suite after the remedy change (pinned, 2026-11-07): 850 tests, 0 failed, 0 errors, 8 skipped (Stata's weighted AIC and BIC, as before), 41,519 expectations, 17.8 min.

**After Z5** (the owner, 2026-11-07): the UI suite's runner stops on helper silence only while it is itself responsive, and waits up to 60 s for a fresh helper line after it was held (CLAUDE.md, "UI suite"; commit `247ff21`). ordreg's item file alone in 2.7.41 passed with it, 364 of 364 checks.

### Z6 result (the fresh-clone verification, 2026-11-07 and 2026-11-08)

**Status: passed.** A new session, given only the repository, cloned `dev-0.8` at `247ff21` into a folder of its own and built its own validation library (`RM_VALIDATION_LIB` set to a new folder; 64 of 64 packages at their pinned versions, pscl 1.5.9 among them, 68.7 s). It reran scripts 50 to 55 into a scratch folder named by `RAIDERMETRICS_REF_DIR` ("Rerunning the pipeline (Z6)", below), ran `test_local()`, and built, installed and ran the full UI suite in both series from the clone. **Every check passed,** and every count equals the main clone's at the same commit.

**The expected totals at `247ff21`,** which a later run of the same code should give:
- **`test_local()`** (jmvcore 2.7.35), pinned: 850 tests, 41,519 expectations, 0 failed, 0 errors, the 8 known skips (undefined under probability weights, CONVENTIONS 4: `test-binreg-parity-stata.R` and `test-ordreg-parity-stata.R`, 4 each), 0 warnings; 21.1 min.
- **The UI suite,** 173 items, the same counts in both series:

  | Item file | Items | 2.7.41 | 28.14 | Since C6 |
  |---|---|---|---|---|
  | `clickthrough_ols.yaml` | 22 | 236 | 236 | |
  | `clickthrough_binreg.yaml` | 17 | 206 | 206 | |
  | `clickthrough_ordreg.yaml` | 24 | 364 | 364 | |
  | `clickthrough_mnreg.yaml` | 25 | 431 | 431 | |
  | `clickthrough_fracreg.yaml` | 22 | 343 | 343 | |
  | `clickthrough_poissonreg.yaml` | 31 | 599 | 599 | +287 |
  | `clickthrough_nbreg.yaml` | 32 | 585 | 585 | +290 |
  | **Total** | **173** | **2,764, PASS, 107.6 min** | **2,764, PASS, 110.2 min** | +577 |

  Each run was made in one unbroken RDP session, with no session change, lock, reverted option, focus failure or screenshot failure, and the suite's restore of `%APPDATA%\jamovi` was identical after each. The task's own snapshot of the folder outside `modules` (1,757 files, before the first install) was restored at the end, identical byte for byte. The 2.7.41 `.jmo` has 42 entries and the 28.14 one 43, the same plus `README.md` (hard rule 7).

**Z6's documentation findings,** fixed in Z7:
1. no "Rerunning the pipeline" subsection for scripts 50 to 55 (below);
2. no command for running scripts 54 and 55 pinned: CLAUDE.md now gives the Rterm command for any R script, and the two scripts' headers point to it;
3. the pipeline subsection was titled for scripts 50 to 54 but listed 55, whose `RAIDERMETRICS_REF_DIR` behavior was not stated: retitled and stated;
4. stale text on the full boundary $\pi \to 0$: `50_stata_zi_edge.do`'s header (code 3; comments only, its outputs unchanged) and the edge-case list above now say that the module reports such a fit as the fit without inflation. `50b_r_zi_edge.R`'s label for code 3 ("pi -> 0 for every row: rejected") is written into its output CSV, which must stay byte-identical, so it is left as Z2 wrote it;
5. script 54's outputs were listed as four files: all five are now listed;
6. no documented command held the display for a whole task: `uitest/lib/hold_awake.ps1`, with its start and stop in CLAUDE.md ("Common commands"), used from Z7 on.

### Rerunning the pipeline (Z6)

The fresh-clone verification (Z6, 2026-11-07) reran scripts 50 to 55 from a clone at `247ff21`, one at a time, and reproduced every output. What it established for the next rerun, as "Rerunning the pipeline (C6)" (Section 4) did for phase 1:

- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` set, every output of scripts 50 to 55 goes to that folder, logs included, and every tracked file is left untouched: the clone's `git status` was clean after every script. Scripts 50, 50b, 51 and 52 stop while their reference outputs exist, so the folder starts empty.
- **The run order:** 50, 51, 50b, 52, 53, 54, 55. `50a_stata_zi_ml.do` is not run on its own: it defines the evaluator `ziml` and writes nothing, and 50 and 51 run it. 50b needs 50's output, and 53 needs those of 50, 50b, 51 and 52; 54 and 55 need none of them.
- **What each script reads.**
  - **50, 51 and 52 read the committed `validation/data/sim_count.dta`.**
  - **50b** reads `sim_count.dta` and script 50's `stata_zi_edge_behavior.dta` from the folder `RAIDERMETRICS_REF_DIR` names: the rerun's own, whose codes it must match.
  - **53** reads the reference files of 50, 50b, 51 and 52 from that folder, the rerun's own, and `sim_count.dta` (for `pscl`).
  - **54 and 55** read `validation/data/sim_ols_pw.csv`, draw their own samples, and load the package from the clone (`pkgload::load_all()`).
  - The R scripts load their packages from the validation library (`RM_VALIDATION_LIB`; CLAUDE.md, "Environment").
- **Running 54 and 55 pinned.** Both run for hours. Run them with CLAUDE.md's pinned Rterm command ("Common commands") and `--file=validation/54_coverage_mc_zi.R` or `--file=validation/55_compare_lp_simplex.R`; Z6 confirmed priority High and affinity 65535 for both.
- **The comparisons.** Byte identity by SHA-256 where the output is deterministic; the Stata files value by value; the Monte Carlo interval indicators exactly.
- **Byte-identical: 36 files.** 50b's two edge `.rds` files (which match `SHA256SUMS`) and `50b_r_zi_edge.csv`; 52's 22 `r_zi_<model>_<case>.rds` (which match `SHA256SUMS`) and `52_r_zi_crosscheck.csv`; 53's four CSVs (`53_compare_zi_grid.csv`, `53_compare_zi_edge.csv`, `53_zi_edge_table.csv`, `53_pscl_report.csv`); 54's five CSVs (`54_coverage_mc_zi_{indicators,stats,summary,failures,ridge}.csv`), so the 53,192 indicators and 12,945 statistics agree exactly; and `55_compare_lp_simplex.csv`.
- **Expected differences,** in the other five files:
  - **Stata's timing rows,** the quantity `seconds`, in script 50's `stata_zi_edge_behavior.dta`: 125 of its 128 timing rows differed at Z6 (65 for zip, 60 for zinb; 127 at Z2 Stage B, since a run time can repeat by chance). Every other value of its 18,386 rows, and every string and label, is exactly equal. Its bytes differ in 1,494 places before the data section (the timestamp and padding) and in 864 inside it, all in those timing values.
  - **The `.dta` header bytes** of script 51's `stata_zi_zip.dta` (5,671 rows) and `stata_zi_zinb.dta` (6,236 rows): 500 bytes each, all before the data section (the timestamp and padding); every value exactly equal.
  - **Log lines of do-files 50 and 51** (their `log using` logs, in the scratch folder): the log's path (twice), the opening and closing times, the run time, the reference folder, and the paths saved and written, with the Done line; 9 lines of 50's log and 11 of 51's. No other line differs, and neither has an `r(###);` line.
- **The Stata batch logs** (`<file>.log` in the clone's root) were scanned as CONVENTIONS 7 describes and deleted. Neither the serial number nor a banner line was found in any kept file, revision, commit message or identity.
- **The loaded-namespace check** passed in every R script: 16 packages from the library in 50b, 16 in 52, 18 in 53, and 14 in 54 and in 55 (which also load jmvcore and raidermetrics, both allowed).
- **Run times on this machine,** one script at a time:

  | Script | The repository | Z6 (fresh clone) |
  |---|---|---|
  | 50 | 381 s (Z2 Stage B) | 428.3 s |
  | 51 | 73 s | 81.7 s |
  | 50b | 24 s | 20.9 s |
  | 52 | 43 s | 38 s |
  | 53 | 8.5 s | 8.8 s |
  | 54, pinned | 263.5 min (the final run after Z3) | 295.3 min |
  | 55, pinned | 67.8 min | 72.3 min |
  | `test_local()`, pinned | 17.8 min (Z5) | 21.1 min |

### Z7 result (the 0.8.0 release gate, 2026-11-08)

**Status: the gate passed; approved by the owner 2026-11-08.** The release commit `d25baac` on `dev-0.8` set version 0.8.0 and the date 2026-11-08 in `DESCRIPTION` and `0000.yaml` (the headers regenerated by `jmvtools::prepare()`), added zero inflation to the descriptions of `poissonreg` and `nbreg` (both at 0.8.0 since Z4, when their options and results changed; the other five analyses keep their versions), and added the README's zero-inflation part, the NEWS entry for 0.8.0 and the fixes of Z6's documentation findings ("Z6 result", above). `main` was fast-forwarded to it and tagged `release-0.8.0` (an annotated tag), as CLAUDE.md's "Releasing a version" describes. The gate ran from `main` at `d25baac`, with the display and system held awake for the whole task by `uitest/lib/hold_awake.ps1`:

- **`test_local()`** (jmvcore 2.7.35), pinned: 850 tests, 41,519 expectations, 0 failed, 0 errors, the 8 known skips, 0 warnings; 18 min. The same totals as at `247ff21`.
- **2.7.41:** built and installed (`Built` 2026-11-08 14:51:52 UTC, changed from the earlier build; 46.7 s); the `.jmo` has 42 entries, `raidermetrics` the only package under `R/`, nothing development-only (hard rules 2 and 7). The full UI suite, 173 items: **2,764 of 2,764 checks, PASS**, 106.8 min.
- **28.14:** built and installed (`Built` 16:41:39 UTC, R 4.6.0; 60.9 s); 43 entries, the same plus `README.md`. The full UI suite: **2,764 of 2,764 checks, PASS**, 108.6 min.
- **Each item file's checks,** the same in both series and the same as at Z6: ols 236, binreg 206, ordreg 364, mnreg 431, fracreg 343, poissonreg 599, nbreg 585.
- **Each run** was made in one unbroken RDP session (session 1, `RDP-Tcp#0`, Active), with no session change, lock, reverted option, focus failure or screenshot failure, and the suite's restore of `%APPDATA%\jamovi` was identical after each. The runner brought the jamovi window back to the front 9 times in the 2.7.41 run and twice in the 28.14 run, each before the action and with no step failing (the foreground: jamovi's own other window, the Claude app, or Explorer).
- **Afterwards** `main`'s 2.7.41 build was installed again (`Built` 18:33:34 UTC, 42 entries, clean) and jamovi left closed. The task's snapshot of `%APPDATA%\jamovi` outside `modules` (1,757 files, before the first install) was restored, identical byte for byte. After each build the generated files differed from `HEAD` only in line endings and were checked out again.
- **The holder's log** has 3,020 rows over 4 h 13 min, every one the same session (Active, input desktop `Default`, no LogonUI), with no gap above 7 s.
- **The check for files that must not leave the machine** (CONVENTIONS 7) ran on its own over the 10 commits from `9b6c085` (`origin/main`) to `d25baac` and the tag: no forbidden path, no file over 5 MB, and neither the serial number nor a banner line in any file, revision, commit message or identity. The owner's name and organization appear only in the author and copyright fields where they did before. Then `dev-0.8`, `main` and `release-0.8.0` were pushed.
