# PILOT_SPEC.md: OLS with robust and clustered standard errors

The first analysis in the `raidermetrics` jamovi module. Its purposes are to (1) give students OLS with the standard-error choices jamovi's built-in regression lacks, and (2) test the whole development workflow (skills, Claude Code, jmvtools, Git, cross-platform builds) on a small, fully verifiable model before the larger course modules.

Status: **done.** Phases 0 to 6 passed for version 0.1.0 and again for 0.2.0 (2026-10-27; Section 5). The one OWNER DECISION never acted on (Section 3, the course dataset) is closed: no course dataset was used (RELEASE_1_0_PLAN.md, R0-D15). Phase 7, the library submission, and Phase 8, the debrief, moved to RELEASE_1_0_PLAN.md as R9 and R10.

---

## 1. The model

Linear regression $y = X\beta + u$ estimated by OLS, $\hat\beta = (X'X)^{-1}X'y$, with $n$ observations, $k$ estimated coefficients including the intercept, residuals $\hat u$, and leverages $h_{ii}$ (the diagonal of $X(X'X)^{-1}X'$).

### Standard-error options

| Option | Variance estimator | Stata equivalent | Expected R reference |
|---|---|---|---|
| Classical | $s^2 (X'X)^{-1}$ with $s^2 = \frac{\hat u'\hat u}{n-k}$ | `regress` (default) | `vcov(lm_fit)` |
| Robust (HC1) | $\frac{n}{n-k}(X'X)^{-1}\left(\sum_i \hat u_i^2 x_i x_i'\right)(X'X)^{-1}$ | `vce(robust)` | `sandwich::vcovHC(type = "HC1")` |
| Robust (HC3) | $(X'X)^{-1}\left(\sum_i \frac{\hat u_i^2}{(1-h_{ii})^2} x_i x_i'\right)(X'X)^{-1}$ | `vce(hc3)` | `sandwich::vcovHC(type = "HC3")` |
| Clustered (CR1) | $\frac{G}{G-1}\frac{n-1}{n-k}(X'X)^{-1}\left(\sum_g X_g'\hat u_g \hat u_g' X_g\right)(X'X)^{-1}$ | `vce(cluster g)` | `sandwich::vcovCL(type = "HC1", cadjust = TRUE)` |

$G$ is the number of clusters. The Stata and R equivalences were confirmed in Phase 2: on the simulated data, `03_compare_references.R` found a maximum relative difference of $2.69 \times 10^{-12}$, for a $p$-value; every other quantity agreed within $1.3 \times 10^{-13}$, for all four SE types.

### Inference

- Classical, HC1, HC3: $t$ statistics with $n-k$ degrees of freedom.
- Clustered: $t$ statistics with $G-1$ degrees of freedom.
- Overall model test: Wald $F = \frac{1}{q}\hat\beta_s'(\hat V_s)^{-1}\hat\beta_s$ for the $q$ slope coefficients, using the selected variance estimator, with denominator degrees of freedom $n-k$ (or $G-1$ when clustered).

These match what Stata reports, as confirmed in Phase 2. With robust or clustered SEs, Stata reports the $F$ test as missing whenever the full $k \times k$ variance matrix has rank below $k$, and shows its numerator degrees of freedom as $\max(\text{rank}(\hat V) - 1, 0)$. With clustering this happens whenever $q \ge G-1$, not only when $q > G-1$ (`05_stata_edge_behavior.do`, cases d and g). The module does the same and reports $F$ as unavailable with a footnote.

### Data handling

- Listwise deletion across the dependent variable, predictors, and cluster variable. The fit table reports the $N$ used, and a Notice reports how many rows were dropped.
- Factors use treatment contrasts with the first level present in the estimation sample as the reference, matching Stata's default base level. If listwise deletion removes the first level, the next level present becomes the reference, as in Stata (case f); its row is shown as the reference, with a footnote. jamovi's importer sets factor level order independently of the .dta value order, so the reference level in jamovi can differ from Stata's base; the reference footnote shows it, and a reference-level option is deferred past the pilot. Ordered factors (jamovi's ordinal variables) are first converted to unordered factors, so they get the same treatment contrasts.
- Perfectly collinear terms are reported as "omitted" in the coefficient table with a Notice. As in `lm()` and Stata, the later term of a collinear set is the one omitted (case e). Factor levels absent from the estimation sample are also shown as "omitted". Parity comparisons cover the identified coefficients only.
- With no predictors, the model is fit with an intercept only, as Stata does. The $F$ test matches Stata's `regress y`: $F = 0$ with degrees of freedom $(0, n-1)$, or $(0, G-1)$ when clustered (case c), a blank $p$-value, and a footnote saying that with no predictors there is no slope coefficient to test.
- A constant dependent variable is not rejected. As in Stata (case b), every slope is omitted, the intercept equals the constant with a missing SE, $R^2$ and adjusted $R^2$ are missing, root MSE is 0, and $F$ is missing, with a Notice. Stata shows $F$'s numerator degrees of freedom as $q$ under classical SEs and 0 otherwise; the module does the same.
- HC3 when some observation has leverage $h_{ii} = 1$ (for example a factor level with a single observation) is not rejected. As in Stata (case a), every HC3 SE, $t$, $p$, and CI bound is missing, $F$ is missing on $(0, n-k)$, and the estimates and fit statistics are still reported, with a Notice. The other SE types are computed as usual.

### Out of scope for the pilot

Survey design (strata and finite-population corrections), other kinds of weights (frequency and analytic weights), instrumental variables, panel fixed effects, marginal effects, multiway clustering, and small-cluster corrections (CR2, wild cluster bootstrap). These are candidates for later analyses. Probability weights, Stata's `[pweight=]`, were added in version 0.2 (Section 8).

---

## 2. Package structure

- **Plain R estimator** in `R/`, with no `jmvcore` dependency. Suggested entry point: a function taking a data frame, the dependent variable, covariates, factors, the SE type, an optional cluster variable, and a confidence level. It returns a coefficient table, fit statistics, the variance matrix, and a list of notes. Notes are codes and numbers, not text; the `.b.R` layer turns them into translated messages. Claude Code proposes the exact signature for the owner's approval.
  - The estimator builds the design matrix directly from the columns, not from a formula of user variable names, so names and labels with special characters need no encoding.
  - It computes all four variance matrices itself, without `sandwich`. The R reference in `validation/` uses `sandwich`, so it is a genuinely independent check.
- **jamovi analysis** named `ols` (files `jamovi/ols.a.yaml`, `ols.r.yaml`, `ols.u.yaml`, and `R/ols.b.R`), which calls the plain estimator.
- Menu: group "Econometrics", analysis title "Linear Regression (Robust SE)"; module title "Applied Econometrics" (owner decisions, Phases 4 and 5). The package name stays `raidermetrics`.

### Options (`ols.a.yaml`)

| Name | Type | Notes |
|---|---|---|
| `dep` | Variable | Single variable, numeric only, `default: null` |
| `covs` | Variables | Numeric predictors, `default: null` |
| `factors` | Variables | Categorical predictors, `default: null` |
| `seType` | List | `classical` ("Classical"), `hc1` ("Robust (HC1)"), `hc3` ("Robust (HC3)"), `cluster` ("Clustered (CR1)"). Default `hc1`, which `ols_fit()` also uses; HC3 stays (owner decisions, Phase 4). Stata's `regress` default is classical. |
| `cluster` | Variable | Optional, `default: null`. Used only when `seType` is `cluster`. jamovi 2.7.41 cannot disable a variable box (an `enable:` rule on it has no effect), so the box is labeled "Cluster Variable (Clustered SEs only)", and a variable left there under another SE type is ignored with an INFO Notice (no JavaScript) |
| `ci` | Bool | Show confidence intervals, default true |
| `ciWidth` | Number | Default 95, minimum 50, maximum 99.9 |
| `residPlot` | Bool | Residuals-versus-fitted plot, default false |
| `weights` | Variable | Optional probability weights, Stata's `[pweight=]` (version 0.2, Section 8). Numeric, `default: null`. Allowed only with `hc1` and `cluster`; Classical and HC3 are rejected, as Stata rejects them. The box is labeled "Probability Weights (Robust and Clustered SEs only)" |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W12.

The analysis declares `weightsSupport: none` in `ols.a.yaml`, so jamovi's data-level Weights, which are frequency weights, are not applied; probability weights come only from the `weights` option, and a Notice points to it when data-level weights are set (Section 8). `compilerMode: tame` belongs in `ols.u.yaml`: the installed analysis schema does not allow it in `ols.a.yaml`.

### Results (`ols.r.yaml`)

1. **Model fit table** (`modelFit`): $N$, $R^2$, adjusted $R^2$, root MSE, $F$, its two degrees of freedom, $p$, and the number of clusters when clustered.
2. **Coefficient table** (`coefs`): term, estimate, SE, $t$, $p$, and CI lower and upper bounds. A footnote names the SE type and its finite-sample adjustment, and gives the degrees of freedom of the $t$ tests ($n-k$, or $G-1$ when clustered). It depends only on options, so it is set in `.init()`. Data-dependent footnotes (omitted terms, $F$ unavailable, no slope coefficient to test) are set in `.run()` with `init = FALSE`.
3. **Residual plot** (`residPlot`): residuals against fitted values. The fitted values and residuals are stored in the image state, and the plot is drawn only from that state.

Every option that changes a result's values must appear in that result's `clearWith`. Options that change only what is visible do not. The CI columns use `visible: (ci)`, so `ci` stays out of `clearWith` and `ciWidth` goes in.

Tables are built in `.init()` and filled in `.run()`. The coefficient table has one row for the intercept, each covariate, and each non-reference level of each factor, built in `.init()` from `levels()` of the factor columns, which `.init()` sees even though it gets no rows. Row keys are the term names, as character strings. The structure stays stable: a row absent from the estimation sample or collinear is shown as "omitted" rather than removed. The zero-row behavior was verified on jamovi 28.x only, so it is tested with a zero-row data frame (Section 4) and in the click-through.

### Rejections and notices

- `jmvcore::reject()`: non-numeric dependent variable, no usable rows, more coefficients than observations, a cluster variable with fewer than two clusters, or clustered SEs requested without a cluster variable.
- Notice: rows dropped for missing values, omitted collinear terms, factor levels absent from the estimation sample, a changed reference level, a factor with a single level in the estimation sample, few clusters (for example fewer than 30, where CR1 can understate uncertainty), a constant dependent variable, HC3 with a leverage of 1, or an unavailable $F$ test. Notices are created in R, not declared in `ols.r.yaml`.
- No dependent variable assigned: the analysis returns quietly, with neither a rejection nor a Notice.
- User-facing messages, Notices and footnotes do not mention Stata (owner decision, version 0.2); `test-messages.R` checks every translated string in `R/ols.b.R`. Stata is named in this spec, in code comments and in the module description in `jamovi/0000.yaml`.
- Probability weights (version 0.2) add the rejections `weights_se_not_allowed` and `weights_not_numeric`, the notes `negative_weights_dropped` and `zero_weights_dropped`, and the data-level-weights Notice; they are listed in Section 8, "Estimation sample, rejections and notes".

The estimator, `ols_fit()` in `R/ols_fit.R`, signals each rejection as an R condition of class `raidermetrics_reject` with a code, and returns each Notice or footnote as a code with data. The jamovi layer turns codes into translated text.

| Rejection code | When |
|---|---|
| `dep_not_numeric`, `cov_not_numeric` | The dependent variable or a covariate is not numeric |
| `no_rows` | No usable rows, including an empty dataset |
| `too_few_observations` | $n - k < 1$ |
| `cluster_missing` | Clustered SEs without a cluster variable |
| `too_few_clusters` | Fewer than two clusters in the estimation sample |
| `variable_not_found`, `variable_repeated`, `non_finite`, `bad_argument` | Argument problems, mainly for R users |

| Note code | Meaning |
|---|---|
| `rows_dropped` | Rows removed for missing values |
| `collinear_omitted` | Terms omitted for perfect collinearity |
| `levels_absent` | Factor levels not in the estimation sample |
| `reference_changed` | The first level is absent, so a later level is the reference |
| `factor_single_level` | A factor has one level in the estimation sample |
| `few_clusters` | Fewer than 30 clusters |
| `dep_constant` | Constant dependent variable (case b) |
| `exact_fit` | The outcome an exact linear function of the predictors (the residual sum of squares at most $10^{-24}$ of the total): the estimates are kept; the SEs, tests, CIs and $F$ are blank, with a WARNING (R3 of 1.0.0, N1: residual-based SEs of about $10^{-17}$ had given $t$ near $10^{16}$) |
| `hc3_leverage_one` | HC3 with $h_{ii} = 1$, so the HC3 SEs are missing (case a) |
| `f_unavailable_rank` | Robust or clustered variance matrix not of full rank, so $F$ is unavailable |
| `no_slopes` | Intercept only: $F = 0$, $p$ blank |

---

## 3. Validation pipeline (`validation/`)

Each script starts with a comment giving its filename.

| Script | Run by | Purpose |
|---|---|---|
| `00_simulate_data.R` | Claude Code | Generate the simulated dataset (below) and save it as `validation/data/sim_ols.dta` and `.csv`. Fixed seed. |
| `01_stata_reference.do` | Claude Code, after owner review | Run `regress` with each of the four SE options on `sim_ols.dta` and save every reported quantity to `validation/reference/stata_ols_<se>.dta` at full double precision (not via a formatted CSV). |
| `02_r_reference.R` | Claude Code | An independent computation with `lm()` and `sandwich`, sharing no code with the package (which does not use `sandwich`). Saved to `validation/reference/`. |
| `03_compare_references.R` | Claude Code | Compare Stata and R references to each other. Any disagreement is resolved, and the expected equivalences in Section 1 updated, before Phase 3 starts. |
| `04_coverage_mc.R` | Claude Code | Monte Carlo (500 replications from the same data-generating process): 95% CI coverage for each slope under each SE type, computed by both the package and the reference implementation. |
| `05_stata_edge_behavior.do` | Claude Code | How Stata's `regress` behaves in edge cases (a) to (g) of Section 4, test 4. Saves `validation/reference/stata_edge_behavior.dta` (read by test 4) and its log to `validation/output/`. |
| `06_stata_pweight_behavior.do` | Claude Code | Exploratory (version 0.2, Section 8): how `regress` handles `[pweight=]` under each `vce()` option, and zero, negative and missing weights. Writes only to `validation/output/`. |
| `07_simulate_pweights.R` | Claude Code | Adds the probability weight `w` to the simulated data (seed 21261027) and saves `validation/data/sim_ols_pw.dta` and `.csv`. |
| `08_stata_pweight_reference.do` | Claude Code, after owner review | Weighted HC1 and CR1 references, `validation/reference/stata_ols_pw_<se>.dta`, and edge cases (h) to (p), `stata_pw_edge_behavior.dta`. |
| `09_r_pweight_reference.R` | Claude Code | The independent weighted references from `lm()` and `sandwich`, `validation/reference/r_ols_pw_<se>.rds`. |
| `10_compare_pweight_references.R` | Claude Code | Compares the Stata and R weighted references under the decision rules below, as script 03 does, plus the sum of weights. |
| `11_coverage_mc_pw.R` | Claude Code | Monte Carlo coverage with weights (500 replications, HC1 and CR1), package against reference, with script 04's decision rule. |

### Simulated data (`00_simulate_data.R`)

- $n = 2{,}000$ in $G = 40$ clusters of unequal size.
- `x1`: individual-level, standard normal.
- `x2`: a cluster-level component plus individual noise, so the regressor is correlated within clusters.
- `f1`: three-level factor with labels containing spaces ("Low income", "Middle income", "High income").
- Error $u = a_g + e_i$, with a cluster effect $a_g$ and heteroskedastic $e_i$ whose variance rises with $|x_1|$.
- $y = 1 + 0.5x_1 - 0.3x_2 + 0.4\cdot\text{Middle} + 0.8\cdot\text{High} + u$.

This design makes the four SE types differ visibly, which matters for both testing and teaching.

### Private course-data check

The same do-file is run on a course dataset kept in `data-private/`, with outputs saved to `data-private/reference/`. **OWNER DECISION:** the dataset, the variables, and the cluster variable (for example, a state identifier). *Closed 2026-11-12 (RELEASE_1_0_PLAN.md, R0-D15): never acted on. No course dataset was used, and `data-private/` was never created. Hard rule 4 still governs one if it is ever wanted.*

### Decision rules (fixed before any comparison is run)

- **Parity with Stata:** coefficients, SEs, $t$, CI bounds, $R^2$, and $F$ agree within a relative difference of $10^{-6}$. Only when the reference value is near zero, meaning its absolute value is below $10^{-6}$, may it pass instead within an absolute difference of $10^{-8}$. $p$-values follow the same rule with an absolute bound of $10^{-10}$. The comparison reports the maximum relative difference for each quantity, not only pass or fail.
- **Monte Carlo:** the package's coverage rates must equal the reference implementation's on the same seeds. Coverage levels themselves are reported for teaching and are not a pass/fail criterion.
- Any failure stops work and is reported. Reference files are never edited (CLAUDE.md, hard rule 1).

### Rerunning the pipeline (2026-11-02)

Scripts 00 to 11 (this section and Section 8) were rerun in the working repository on 2026-11-02, one at a time in pipeline order, with `RAIDERMETRICS_REF_DIR` set to a scratch folder outside it, and reproduced every output. What the rerun established for the next one:

- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` unset, every script writes where the tables say. With it set (since 2026-11-02), every output goes to that folder instead: the simulated data of scripts 00 and 07 (`sim_ols.{csv,dta}`, `sim_ols_pw.{csv,dta}`), the Stata references and logs of do-files 01, 05 and 08, the log and two data files of do-file 06, the R references of scripts 02 and 09, the CSVs of scripts 03 and 10, and the Monte Carlo CSVs of scripts 04 and 11. Nothing then reads `validation/reference/`: scripts 03 and 10 read the references from the same folder. The other inputs are the committed data: every script after 00 reads `validation/data/sim_ols.{csv,dta}` or `sim_ols_pw.{csv,dta}`, not the rerun's copies, which equal them byte for byte (the CSVs) or value for value (the `.dta` files). A rerun with the variable set leaves every tracked file untouched: afterwards `git status` listed no output, data or reference file.
- **The comparisons** (CONVENTIONS 7): byte identity by SHA-256 where the output is deterministic; every other value under the decision rule above; the Monte Carlo interval indicators exactly.
- **Expected differences.** Byte-identical: `sim_ols.csv`, `sim_ols_pw.csv`, the seven `r_ols_*.rds` references (which match `SHA256SUMS`), the CSVs of scripts 03 and 10, and the four Monte Carlo CSVs, so the 8,000 interval indicators of script 04 and the 4,000 of script 11 agree exactly. The differences, all expected:
  - **The `.dta` header timestamps** (haven and Stata write the time of writing): `sim_ols.dta` and `sim_ols_pw.dta` (haven), do-file 06's two files and the nine Stata references. Every value and every label is exactly equal.
  - **The padding of Stata's `.dta` files:** the bytes after the NUL terminator of the fixed-width variable-name, format, value-label-name and variable-label fields, in the value labels' name fields and after the sort list's terminator. Stata leaves them unset, so they hold whatever memory held; no reader uses them (FRACTIONAL_SPEC Section 4, "Rerunning the pipeline (F6)").
  - **Log lines of do-files 01, 05, 06 and 08** (their `validation/output/` logs): the log's path; the opening, run and closing times; each `save` command echoed as written (with the folder's macro) and Stata's messages after it, with the new folder's path and, before a save into the new folder, the note "(file … not found)". No other line differs.
  - No output of this pipeline has timing rows or zip dates.
- **The Stata batch logs** (`<file>.log` in the repository root) were scanned for the license's serial number and licensee as CONVENTIONS 7 describes ("The serial-number scan") and deleted. The scan of 2026-11-02 read the 16 batch logs of the four pipelines' do-files (01 to 31) before any was deleted. It found neither the serial number nor either banner line in any kept file, in any of the repository's 150 revisions, or in any commit message or identity. The licensee's name and organization appear only where the owner is named as the author, as CONVENTIONS 7 expects.
- **Run times on this machine:** 00 1.7 s, 01 6.2 s, 02 0.9 s, 03 0.5 s, 04 20.8 s, 05 6.1 s, 06 5.0 s, 07 0.5 s, 08 7.1 s, 09 0.5 s, 10 0.4 s, 11 11.8 s: about a minute in all.

---

## 4. Tests (`tests/testthat/`)

1. Parity with the Stata references for all four SE types on the simulated data, and for the intercept-only fit, including its $F = 0$, degrees of freedom $(0, n-1)$, and missing $p$-value.
2. Parity with the R reference (a second independent check). The R reference stores the intercept-only $F$ as missing, so that one value is checked against Stata only (test 1).
3. Headless calls of the jamovi analysis function as an R user would make them, checking the same numbers.
4. Edge cases, each expecting either a correct result or a clear rejection:
   - missing values in the dependent variable, a predictor, and the cluster variable,
   - an empty dataset,
   - variable names with spaces and accented characters,
   - factor labels with spaces, accents, and apostrophes,
   - a perfectly collinear predictor (listed last, so R and Stata omit the same term),
   - a single-level factor,
   - an ordered factor (treatment contrasts on the first level, the same estimates as the unordered factor),
   - no predictors (an intercept-only fit),
   - a non-numeric dependent variable,
   - clustered SEs with one cluster, and with no cluster variable chosen,
   - and each case explored by `05_stata_edge_behavior.do`, checked against its reference, `stata_edge_behavior.dta`: (a) HC3 with a single-observation factor level, (b) a constant dependent variable, (c) an intercept-only clustered fit, (d) 3 clusters with 4 slopes, (e) `x3 = x1 + x2` placed last, (f) all "Low income" rows removed, and (g) 5 and 6 clusters with 4 slopes.
5. `.init()` on a zero-row copy of the data builds the expected coefficient rows.

All tests run against jmvcore 2.7.35, the version jamovi 2.7.41 bundles.

---

## 5. Phases

| Phase | Work | Done when |
|---|---|---|
| 0 | Install the two skills in `.claude/skills/`. Configure a hook that blocks edits to `validation/reference/`, and mark reference files read-only once created. | Hook blocks a test edit |
| 1 | Read both skills and list every disagreement between them | Owner has resolved each in CLAUDE.md |
| 2 | Scripts 00 to 03; owner runs the Stata do-file | Stata and R references agree |
| 3 | Plain R estimator and its tests | Tests 1, 2, and 4 pass |
| 4 | jamovi files, `jmvtools::prepare()`, headless tests | Test 3 passes |
| 5 | Install into jamovi; owner runs the click-through checklist | Every item passes |
| 6 | A fresh subagent clones the repository, reruns all tests and script 04, and regenerates the parity comparison | Independent run agrees. **Passed 2026-10-27, at commit `deb7046`** (version 0.1.0). **Passed again for version 0.2.0 on 2026-10-27, at commit `7c95dc5`:** a fresh subagent cloned the local repository, ran `testthat::test_local()` (1,847 checks passed, 0 failed, 0 skipped), and reran scripts 03, 04, 10 and 11; every output matched the committed one by value, `tests/` was pure ASCII, the reference files were unchanged, and no file in `validation/` or the history contained the Stata serial number. |
| 7 | Submit the module to the jamovi library, once the prerequisites below are met | Accepted into the jamovi library, and installs from it on Windows and macOS. **Moved to RELEASE_1_0_PLAN.md, R9** (2026-11-12). The macOS install is checked before the submission, with Linux or jamovi cloud if available. **Note:** macOS is covered by the jamovi library's multi-platform build (RELEASE_1_0_PLAN.md, "R8 result"), not by a local install (R8b, 2026-11-14). |
| 8 | Debrief: where each skill helped or misled; update CLAUDE.md | Lessons recorded. **Moved to RELEASE_1_0_PLAN.md, R10** (2026-11-12) |

### Phase 7 prerequisites

Drafted from `jamovi-traps` (`references/build-install-ship.md`, "Shipping") and this project's findings, and revised by the owner. To be checked against dev.jamovi.org before submitting (CLAUDE.md precedence).

- (a) The TTU Office of Research Commercialization confirms in writing that TTU does not claim the module (OP 74.04, Section 15.a(1)), with the use of Claude disclosed (Section 15.a(8)). **Received** (recorded 2026-11-12, RELEASE_1_0_PLAN.md, R0-D1). The Office replied that software developed purely for teaching is not owned by TTU (the Regents' Rules on pedagogical works) and that the owner may release it as open source. The e-mail stays in the owner's records, not in the repository. The copyright holder is Donald Lacombe.
- (b) The repository is made public.
- (c) A README covering the purpose, installation, the Stata equivalence table from Section 1, the validation summary, and the GPL (≥ 2) license.
- (d) Phase 6 passed. Done (2026-10-27, commit `deb7046`).

1. Module name distinctive, with no dot and not containing "jamovi". `raidermetrics` meets this.
2. An OSI-approved licence in `DESCRIPTION` (GPL 2 or later recommended). `GPL (>= 2)` meets this.
3. English user interface at minimum. Met.
4. An example dataset, small and with no personal or confidential data, registered under `datasets:` in `jamovi/0000.yaml`. Done: `data/sim_ols.omv`, registered as "Simulated OLS data". It is an `.omv` because jamovi's CSV importer sorts text levels alphabetically and its .dta importer ignores the value-label order, so only an `.omv` keeps f1 ordered Low, Middle, High. The owner saved it from jamovi 2.7.41, and for version 0.2 saved it again with the probability weight `w` (Section 8); its data match `validation/data/sim_ols_pw.csv` exactly, every column including `w`, its f1 levels are stored as Low income, Middle income, High income, and it contains no analyses. `data/` is the only location the compiler supports, so `R CMD INSTALL` also installs a second copy as R package data (49 KB, no errors or warnings).
5. Input checks that survive missing data, unusual variable names, and an empty dataset. Covered by test 4 and the click-through.
6. No build artefacts committed (`build/`, `*.jmo`). `.gitignore` covers them.
7. Version bumped in both `jamovi/0000.yaml` and `DESCRIPTION`.
8. `CLAUDE.md`, `PILOT_SPEC.md` and `validation/` stay in the public repository. Comments that cite them are fine, because reviewers clone the whole repository.
9. Which jamovi series the library builds for. Answered: both. dev.jamovi.org, "Distributing Modules", says the jamovi project builds a library module "for all the different platforms" and lists eight setups, including "jamovi solid on Windows" and "jamovi current on linux on arm". So the module was tested on the current series too, on 2026-10-27, with jamovi 28.14.0.0 (the latest current-series build on archives.jamovi.org, 2026-10-21; signed by The jamovi Project), which bundles R 4.6.0 and jmvcore 28.3. It installs to its own folder, `C:\Program Files\jamovi 28.14.0.0`, and left `jamovi 2.7.41.0` byte-for-byte unchanged, but both series share `%APPDATA%\jamovi`, including its `modules` folder and lockfile, so a module installed for one replaces the copy the other loads, and only one series should run at a time. Results:
   - `jmvtools::install(home = "C:/Program Files/jamovi 28.14.0.0/bin")` built and installed the module (`Built: R 4.6.0; 2026-10-27 22:01:14 UTC`). The 28.14 compiler regenerated `R/ols.h.R` and the YAML unchanged. Its `.jmo` has one extra entry, `R/raidermetrics/README.md`, because R 4.6's `R CMD INSTALL` installs a top-level README and R 4.5's does not; no development-only file is inside.
   - The full test suite, run under R 4.5.3 against 28.14's own jmvcore 28.3 in a temporary library (`RAIDERMETRICS_JMVCORE=28.3`), passed: 1,847 checks in 78 tests, every file with the same count as under 2.7.35. Thirteen headless `ols()` cases (both tables, footnotes, Notices, plot state, syntax-mode source and two rejections) were exactly identical under jmvcore 2.7.35 and 28.3: 0 differences in 117 elements.
   - Owner, inside jamovi 28.14 (R 4.6.0): weighted CR1 gave $F$ 33.0 on (4, 39), 40 clusters, x1 0.469 (SE 0.0585), with the residual plot rendered; Classical with weights showed the rejection; unweighted HC1 matched item 1, x1 0.499 (SE 0.0481), $F$ 73.4.
   - Afterwards, on 2026-10-28, with 28.14 closed and only 2.7.41 running, `jmvtools::install()` rebuilt the module for 2.7.41 (`Built: R 4.5.0; 2026-10-28 14:17:37 UTC`, replacing the 28.14 build). The compiler left the generated files unchanged, and the `.jmo` had no development-only file. Compared with the backup taken before 28.14 was installed, the module folder differed only in the four files a rebuild rewrites (`DESCRIPTION`, `Meta/package.rds`, and the `build-time` line of `jamovi.yaml` and `jamovi-full.yaml`). Everything else in `%APPDATA%\jamovi` that differed was Electron cache and storage, the lockfile and the port file; `settings.json` was unchanged. `jmvtools::check()` again found jamovi 2.7.41.

Submission route: the "Submit a Module" form at dev.jamovi.org/submit, which asks for the GitHub repository URL, an optional subdirectory and optional comments. Per "Distributing Modules", the maintainer named in `jamovi/0000.yaml` (Donald Lacombe, donald.lacombe@ttu.edu) must then confirm the submission by email. (`jamovi-traps` describes an older route by email to contact@jamovi.org; dev.jamovi.org takes precedence, CLAUDE.md.)

---

## 6. Click-through checklist (owner, Phase 5)

1. Run on the simulated data. The displayed numbers match the Stata output.
2. Toggle the CI checkbox. The coefficient table updates in place and does not go blank and refill.
3. Switch through all four SE types, with cluster_id in the Cluster Variable box. Output updates each time. Under Classical, HC1 and HC3 the numbers are those of item 1 and an INFO Notice says cluster_id is not used because the standard errors are not clustered. (The box cannot be disabled in jamovi 2.7.41; this item first failed because an `enable:` rule on it had no effect.)
4. Choose clustered SEs without a cluster variable. A clear message appears and nothing crashes.
5. Remove all predictors. An intercept-only fit, with $F = 0.00$ on $(0, n-1)$ degrees of freedom, a blank $p$-value, and the footnote saying there is no slope coefficient to test.
6. Add missing values. $N$ drops and the Notice reports the count.
7. Rename variables to include spaces and accents, and relabel factor levels with special characters. Everything still works.
8. Add a collinear predictor. It is shown as omitted, with a Notice.
9. Set an integer dependent variable to Nominal, then Ordinal. The analysis runs on its numeric codes, as Stata would and as jamovi's own Linear Regression does, with the same numbers as when it is Continuous, and a Notice says its numeric codes were used. A text variable cannot be placed in the dependent variable box.
10. Open an empty dataset. No crash.
11. Turn on syntax mode, copy the R call, run it in RStudio, and get the same numbers.
12. Save as .omv, close, and reopen. Results restore correctly.
13. Set a weight variable in jamovi on the simulated data. The results do not change: $N$ stays 2,000 and the numbers match item 1.
14. Few clusters. jamovi does not let the same variable sit in both Factors and Cluster Variable, so the item is run as: y ~ x1 + x2, Clustered (CR1) on f1, with f1 not used as a predictor. That gives 3 clusters and 2 slopes, so $q = G - 1$. Expected, and seen in Phase 5: $F$ blank on $(1, 2)$, with the footnote that the $F$ test is not available because of the variance matrix's rank; Clusters = 3; and a WARNING Notice that there are only 3 clusters.

Probability weights (version 0.2, Section 8). Items 15 to 22 use the bundled "Simulated OLS data" (`data/sim_ols.omv`, with `w`), opened from jamovi's Data Library. Unless an item says otherwise, the model is Dependent Variable y, Covariates x1 and x2, Factors f1, and Probability Weights w. Expected numbers come from the Stata references `stata_ols_pw_hc1.dta`, `stata_ols_pw_cluster.dta` and `stata_pw_edge_behavior.dta`, shown to jamovi's three decimals.

15. Open "Simulated OLS data" from the Data Library. It has six columns, the last being w, and f1's levels are in the order Low income, Middle income, High income.
16. Robust (HC1), with w in Probability Weights. Model Fit: N = 2000, $R^2$ = 0.149, adjusted $R^2$ = 0.147, root MSE = 1.578, $F$ = 58.958 on (4, 1995), $p$ < .001, with the footnote "Sum of weights: 4,636.452." Coefficients (estimate, SE): x1 0.469 (0.054), x2 −0.260 (0.028), f1: Middle income 0.296 (0.097), f1: High income 0.749 (0.106), Intercept 0.984 (0.060); 95% CI for x1 [0.363, 0.575]. The SE footnote ends "Estimates are weighted by w (probability weights)." No Notices. Toggling the CI checkbox updates the table in place.
17. Clustered (CR1), with cluster_id in Cluster Variable and w in Probability Weights. The estimates are those of item 16; SEs: x1 0.058, x2 0.046, f1: Middle income 0.104, f1: High income 0.117, Intercept 0.116; $F$ = 32.998 on (4, 39); Clusters = 40; 95% CI for x1 [0.351, 0.587]; the same sum-of-weights footnote.
18. With w in Probability Weights, choose Classical, then Robust (HC3). Each time the results are replaced by the message "Probability weights require Robust (HC1) or Clustered (CR1) standard errors." Choosing Robust (HC1) again restores item 16.
19. Negative, zero and missing weights, on a copy of the data: in w, delete the values in rows 1 to 3, type 0 in rows 4 to 6, and type −1 in rows 7 to 9 (rows 1 to 9 are all in cluster 1). Clustered (CR1) on cluster_id. Three Notices, in this order: INFO "3 rows were excluded because they have missing values.", WARNING "3 rows were excluded because their probability weights are negative.", INFO "3 rows were excluded because their probability weights are zero." N = 1991, Clusters = 40, $R^2$ = 0.148, root MSE = 1.580, $F$ = 32.987 on (4, 39), "Sum of weights: 4,616.79."; x1 0.467 (0.058), x2 −0.261 (0.046), f1: Middle income 0.296 (0.105), f1: High income 0.749 (0.117), Intercept 0.985 (0.116) (Stata case p). Then set every w to 0: the message says there are no rows to estimate, mentioning weights that are zero or negative.
20. jamovi's data-level weights. Set Data > Weights to w, and leave the Probability Weights box empty; Robust (HC1). jamovi's STRONG_WARNING ("The data is weighted, however this analysis does not support weights. This analysis used the data unweighted.") appears first, then the INFO Notice "To use probability weights, put the weight variable in the Probability Weights box." The numbers are the unweighted HC1 results: N = 2000, x1 0.499 (0.048), x2 −0.255 (0.025), $F$ = 73.423 on (4, 1995), $R^2$ = 0.159 (`stata_ols_hc1.dta`). Then also put w in Probability Weights: both Notices remain and the numbers become item 16's. Finally clear Data > Weights.
21. Syntax mode with item 16's model: the call includes `weights = w`. Rename w to "sample weight" and the call shows `` weights = `sample weight` ``. Copying the call into RStudio, with the data loaded as `data`, reproduces item 16's numbers.
22. Save the item 17 analysis as .omv, close, and reopen: the Probability Weights box still holds w and the results are those of item 17. A file saved under version 0.1.0 (for example from Phase 5) reopens with the Probability Weights box empty and its original numbers.

Results (owner, 2026-10-27, jamovi 2.7.41 with raidermetrics 0.2.0 built 2026-10-27 20:58:15 UTC): items 15 to 18 and 20 to 22 passed. Item 19 was not run; its behavior is covered by the headless tests (`test-headless-pweights.R`: the three Notices, their order, types and counts, and N = 1,991) and by edge case (p) in `test-edge-pweights.R`. Seen in jamovi:

- Item 16, HC1: N 2000, $R^2$ 0.149, root MSE 1.58, $F$ 59.0 on (4, 1995), x1 0.469 (SE 0.0541).
- Item 17, CR1: $F$ 33.0 on (4, 39), 40 clusters, x1 SE 0.0585.
- Item 18: the rejection message for both Classical and HC3.
- Item 20: jamovi's warning, then the pointer Notice, then the unweighted numbers. This confirms in jamovi what was inferred from the jmvcore source: the data-level weights reach the analysis, and the module's Notice follows jamovi's warning.

---

## 7. Acceptance

The pilot is complete when every test and decision rule in Sections 3 and 4 passes, every click-through item passes, the independent verification in Phase 6 agrees, and the module is accepted into the jamovi library and installs from it on Windows and macOS.

**Note:** macOS is covered by the jamovi library's multi-platform build (RELEASE_1_0_PLAN.md, "R8 result"), not by a local install (R8b, 2026-11-14).

---

## 8. Probability weights (version 0.2)

Status: approved by the owner (2026-10-27), with the decisions recorded below. Stata's behavior comes from `validation/06_stata_pweight_behavior.do` (exploratory; log in `validation/output/`), run on `sim_ols.dta` with a positive weight correlated with $x_1$ (correlation 0.63). Each formula was checked there by recomputing Stata's stored results in Mata.

### Stata's behavior with `[pweight=w]`

| `vce()` | Allowed | Stata's message |
|---|---|---|
| none | Yes; robust is the default | |
| `ols` | No, r(198) | `pweights not allowed with option vce(ols)` |
| `robust` | Yes | |
| `hc3` | No, r(198) | `pweights not allowed with option vce(hc3)` |
| `cluster g` | Yes | |

Weights: a row with a missing weight is dropped, like any missing value. A row with a zero weight is dropped from the estimation sample: $N$, the degrees of freedom and the cluster count all exclude it, and a cluster whose weights are all zero is not counted in $G$. A row with a negative weight is also dropped, silently: with one weight negated, $N$ fell to 1,999 with no message, and the estimates equal the fit without that row. If every weight is zero, `regress` stops with `no observations`, r(2000). Stata reports the sum of weights, `(sum of wgt is ...)`, but has no message about the dropped rows.

### Formulas

$w_i > 0$ is the weight, $n$ the number of rows with a positive weight, $W = \sum_i w_i$, and $\hat u_i = y_i - x_i'\hat\beta$.

- Estimates: $\hat\beta = (X'WX)^{-1}X'Wy$.
- Robust (HC1): $\frac{n}{n-k}(X'WX)^{-1}\left(\sum_i w_i^2 \hat u_i^2 x_i x_i'\right)(X'WX)^{-1}$.
- Clustered (CR1): $\frac{G}{G-1}\frac{n-1}{n-k}(X'WX)^{-1}\left(\sum_g s_g s_g'\right)(X'WX)^{-1}$, with $s_g = \sum_{i \in g} w_i \hat u_i x_i$.
- Degrees of freedom: $n-k$, or $G-1$ when clustered. $n$ counts rows, not the sum of weights.
- $R^2 = 1 - \frac{\sum_i w_i \hat u_i^2}{\sum_i w_i (y_i - \bar y_w)^2}$, with $\bar y_w = \sum_i w_i y_i / W$.
- Adjusted $R^2 = 1 - (1-R^2)\frac{n-1}{n-k}$. Stata stores it in `e(r2_a)` but does not show it in the output header; the module shows it, as it does now.
- Root MSE $= \sqrt{\frac{n}{W}\cdot\frac{\sum_i w_i \hat u_i^2}{n-k}}$: the weights are rescaled to sum to $n$. `summary(lm(..., weights = w))$sigma` omits the $n/W$ factor and so differs from Stata's (by a factor of 1.114 on the exploratory data).
- $F$: the Wald statistic of Section 1 with the weighted $\hat V$, on $(q, n-k)$ or $(q, G-1)$ degrees of freedom. The rank rule of Section 1 applies unchanged.

All of these are unchanged when the weights are multiplied by a constant ($10w$: largest relative difference $5.7 \times 10^{-16}$). With every $w_i = 1$ they equal the unweighted HC1 and CR1 results exactly.

### R reference (`lm()` plus `sandwich`)

`fit <- lm(y ~ x1 + x2 + f1, data = d, weights = w)` on the rows with $w_i > 0$, then `sandwich::vcovHC(fit, type = "HC1")` and `sandwich::vcovCL(fit, cluster = ~cluster_id, type = "HC1", cadjust = TRUE)`. $R^2$ and adjusted $R^2$ come from `summary(fit)`, root MSE is `summary(fit)$sigma * sqrt(n / W)`, and $F$ is the Wald statistic from the `sandwich` matrix, as in `02_r_reference.R`.

Zero-weight rows must be removed before calling `lm()`. If they are kept, `sandwich` counts them in $n$ and in $G$: on the exploratory data the HC1 SEs then differ from Stata's by up to $5 \times 10^{-3}$ (relative), and the CR1 SEs with an all-zero cluster by up to $3 \times 10^{-2}$. With them removed, a pre-check against the exploratory results agreed within $3.8 \times 10^{-13}$ for $p$-values and $4 \times 10^{-15}$ for every other quantity, for HC1 and CR1 (sandwich 3.1.3). `lm()` itself rejects negative weights (`missing or negative weights not allowed`).

Confirmed on `sim_ols_pw` (version 0.2, step 1): `10_compare_pweight_references.R` found every quantity within the Section 3 decision rules for HC1 and CR1, with no value needing the absolute fallback. The maximum relative difference was $2.51 \times 10^{-12}$, for an element of $\hat V$; every other quantity agreed within $1.5 \times 10^{-13}$, and $N$, the sum of weights, $R^2$ and the degrees of freedom agreed exactly.

### Options and user interface

- New option `weights`: Variable, `default: null`, `permitted: numeric`, title "Probability Weights". `ols_fit()` gains a `weights = NULL` argument after `cluster`. As with the cluster variable, the weight variable may also be a predictor, as Stata allows, so `variable_repeated` does not cover it.
- `ols.u.yaml`: a fourth target box in the variable supplier, labeled "Probability Weights (Robust and Clustered SEs only)", with one variable at most.

  *Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W12.
- SE choices with weights: Classical and HC3 are rejected, as Stata rejects them, with the message "Probability weights require Robust (HC1) or Clustered (CR1) standard errors." (owner decision). The default, HC1, is allowed. Disabling the two radio buttons while a weight is assigned would need an `enable:` rule that tests a Variable option; whether the 2.7.41 client evaluates one is not verified, so the rejection is the guaranteed behavior and the `enable:` rule is added only if the implementation phase shows it works (no JavaScript). *Closed 2026-11-12 (RELEASE_1_0_PLAN.md, P8): the rule was not added. Such a rule was later shown to work in both series, `enable: (!weights)` in Panel Regression (PANEL_SPEC P1-D4, verified in P4). Linear Regression keeps the rejection, its tested behavior.*
- `weightsSupport` stays `none`, because jamovi's data-level Weights (Data > Weights) are frequency weights: under `auto` jmvcore replicates each row by its rounded weight (`expandWeights`), which is not probability weighting. With `none`, jmvcore 2.7.35 adds its own STRONG_WARNING whenever data-level weights are set: "The data is weighted, however this analysis does not support weights. This analysis used the data unweighted." This is verified in the jmvcore source (`Analysis$asProtoBuf`), and the owner saw it in jamovi during click-through item 13. The module adds an INFO Notice after it: "To use probability weights, put the weight variable in the Probability Weights box." The analysis detects the data-level weights from `private$.weightsStatus`, which jmvcore 2.7.35 sets in `Analysis$init()` to `weightsStatus$UNSUPPORTED` exactly when the data carry the `"jmv-weights"` attribute and the analysis declares `weightsSupport: none`, the same condition under which `asProtoBuf()` adds jmvcore's warning (verified in the source; `data_weights_ignored()` in `R/ols.b.R`). The Notice names no variable, because in headless calls jmvcore keeps `"jmv-weights"` but drops `"jmv-weights-name"`. Click-through item 20 confirmed it in jamovi: jmvcore's warning, then this Notice, then the unweighted numbers.
- Results: `weights` joins `clearWith` for `modelFit` and `coefs`. The SE footnote names the weights, ending "Estimates are weighted by w (probability weights)." A data-dependent footnote on the fit table gives the sum of weights, as Stata does ("Sum of weights: 4,636.452." on the simulated data). The residual plot shows the unweighted residuals $\hat u_i$ against fitted values, with no change.
- Syntax mode: `.sourcifyOption()` handles `weights` like `cluster`.
- Versions: 0.2.0 in `DESCRIPTION`, `jamovi/0000.yaml` and `ols.a.yaml`. Files saved under 0.1.0 have no `weights` option and reopen with its default, null.

### Estimation sample, rejections and notes

The estimation sample is built in three steps, and each row dropped is counted once, at the first step that drops it (owner decisions):

1. Listwise deletion over the dependent variable, the predictors, the cluster variable (when clustering) and the weight. A missing weight counts in the existing `rows_dropped` Notice.
2. Rows with a negative weight are dropped, as Stata drops them, with a WARNING Notice giving the count.
3. Rows with a zero weight are dropped, as Stata drops them, with an INFO Notice giving the count.

Factor levels, the reference level and the cluster count are then taken from the rows that remain, so the existing notes (`levels_absent`, `reference_changed`, `few_clusters`) apply unchanged.

| Code | Kind | When |
|---|---|---|
| `weights_not_numeric` | Rejection | The weight variable is not numeric (mainly for R users; jmvcore stops a factor first) |
| `weights_se_not_allowed` | Rejection | Weights with Classical or HC3 SEs |
| `no_rows` | Rejection (existing) | No row with a positive weight, including every weight zero |
| `non_finite` | Rejection (existing) | An infinite weight |
| `rows_dropped` | Note (existing) | Now also counts rows with a missing weight |
| `negative_weights_dropped` | Note (new), WARNING | Rows with a negative weight removed, with the count. The numbers match Stata's; Stata gives no message. |
| `zero_weights_dropped` | Note (new), INFO | Rows with a zero weight removed, with the count. The numbers match Stata's; Stata gives no message. |
| `data_weights_ignored` | Notice in the jamovi layer, INFO | jamovi's data-level weights are set |

### Simulated data

`sim_ols.dta` and `sim_ols.csv` stay unchanged, since every existing reference depends on them. `07_simulate_pweights.R` reads `sim_ols.csv` (exact doubles), adds the weight, and writes `validation/data/sim_ols_pw.dta` and `sim_ols_pw.csv`, with the same columns in the same form as script 00 writes them (17 significant digits in the CSV), plus `w`, and reads both back to check them. The weight is an inverse inclusion probability, $w_i = 1/\pi_i$ with $\pi_i = 0.1 + 0.8\,\Lambda(-x_{1i} + 0.5 v_i)$, $v_i \sim N(0,1)$, so $\pi_i \in (0.1, 0.9)$, $w_i \in (10/9, 10)$, and $w_i$ rises with $x_1$. Its seed is 21261027 (script 00's seed plus $10^6$), so it never coincides with the seeds $20261027 + r$ of script 04's replications. Because the model is correctly specified, weighted and unweighted OLS estimate the same $\beta$, and weighting mainly widens the SEs: a teaching point in itself.

The bundled `data/sim_ols.omv` gains the `w` column (owner decision). Done: the owner saved it from jamovi from `sim_ols_pw.dta`, and it was checked as before (Phase 7, item 4), now against `sim_ols_pw.csv`. Its `jamovi/0000.yaml` description mentions `w`.

### Validation scripts and reference files

| Script | Writes |
|---|---|
| `07_simulate_pweights.R` | `validation/data/sim_ols_pw.dta`, `.csv` |
| `08_stata_pweight_reference.do` | `validation/reference/stata_ols_pw_hc1.dta` and `stata_ols_pw_cluster.dta` (the format of script 01, plus `sum_w`), and `stata_pw_edge_behavior.dta` (the format of script 05, plus `sum_w`) |
| `09_r_pweight_reference.R` | `validation/reference/r_ols_pw_hc1.rds` and `r_ols_pw_cluster.rds` (the format of script 02, plus `sum_w`) |
| `10_compare_pweight_references.R` | `validation/output/`: the Section 3 decision rule, Stata against R |
| `11_coverage_mc_pw.R` | `validation/output/`: Monte Carlo coverage with weights, 500 replications, package against reference, with script 04's decision rule: the package's coverage rates must equal the reference implementation's on the same seeds (owner decision). Passed in version 0.2, step 2: all 4,000 indicators identical. |

Reference files are saved without `replace` and marked read-only (CLAUDE.md, hard rule 1). The edge cases in `stata_pw_edge_behavior.dta`, each built from `sim_ols_pw.dta`:

- (h) zero weights in rows 1 to 10, under HC1;
- (i) every weight in cluster 1 zero, under CR1;
- (j) missing weights in rows 1 to 10, under HC1;
- (k) negative weights in rows 11 to 15, under HC1 and CR1;
- (l) a constant dependent variable with weights, under HC1 and CR1;
- (m) intercept only with weights, under HC1 and CR1;
- (n) 5 clusters ($q = G-1$) and 6 clusters with 4 slopes, with weights, under CR1;
- (o) all weights 1, under HC1 and CR1, to compare with the unweighted references;
- (p) rows 1 to 3 with a missing weight, rows 4 to 6 zero, rows 7 to 9 negative, under CR1, so that one fit exercises all three steps of the estimation sample.

### Tests

1. Parity with the Stata references for HC1 and CR1 with weights (decision rules of Section 3).
2. Parity with the R references.
3. Headless `ols(..., weights = "w")` calls give the same numbers; the syntax-mode call round-trips with a weight variable whose name has a space.
4. Edge cases (h) to (p) against `stata_pw_edge_behavior.dta`, including the Notice counts in (h), (j), (k) and (p). Every rejection code above is triggered. Multiplying the weights by 10 leaves every result unchanged within the decision rule.
5. `.init()` on a zero-row data frame with a weight variable set builds the same rows as without one.
6. The data-level weights Notice appears in a headless call with the `"jmv-weights"` attribute set, and the numbers stay unweighted.
7. With no weight variable, every existing test passes unchanged: 0.2.0 reproduces 0.1.0 exactly.

Click-through additions: a weight variable under each SE type (Classical and HC3 give the rejection message); negative and zero weights (the WARNING and INFO Notices with their counts); data-level weights set, alongside and without the Probability Weights box (both Notices, and the numbers unchanged); syntax mode with weights; saving and reopening a 0.1.0 file; the bundled dataset with `w`.

Follow-on edits, done in version 0.2, step 3: Section 1's "Out of scope" no longer lists probability weights; Section 2's options table has `weights`, and its rejections and notices point here; Section 3's script table lists scripts 06 to 11.

---

## 9. "R equivalent" block

**Status: done in R2a of version 1.0.0 (2026-11-12),** as a README block run by a test, the form the later analyses use (RELEASE_1_0_PLAN.md, R0-D2). It is not the jamovi option first designed here (2026-10-28; summarized at the end of this section).

- **Where:** README.md, "Using the syntax in R", "Linear regression in R", between `<!-- r-equivalent-ols:begin -->` and `<!-- r-equivalent-ols:end -->`.
- **What it reproduces,** for the bundled Simulated OLS data, `y` on `x1` and `x2` with `f1` in Factors:
  - Coefficients: estimate, SE, $t$, $p$ and the confidence interval;
  - Model Fit: $N$, $R^2$, adjusted $R^2$, root MSE, $F$ with df1, df2 and $p$, and the number of clusters under CR1.
- **Its three settings:** `se` (`"classical"`, `"hc1"`, `"hc3"` or `"cluster"`), `weights` (`TRUE` with `"hc1"` or `"cluster"` only, the two the module allows) and `level`.
- **The code:**
  - `lm()`, and the variance from sandwich: `vcov()`, `vcovHC(type = "HC1")`, `vcovHC(type = "HC3")`, or `vcovCL(cluster = ~cluster_id, type = "HC1", cadjust = TRUE)`, which is Stata's $G/(G-1) \times (n-1)/(n-k)$;
  - lmtest's `coeftest()` and `coefci()` with the degrees of freedom given: $n - k$, or $G - 1$ when clustered;
  - the Wald $F$ of the slopes by hand, with the same variance and degrees of freedom;
  - under weights, the root MSE times $\sqrt{N/W}$ (Section 8).

  The data step is listwise deletion over the model's variables: the cluster variable counts only under CR1, and zero and negative weights are dropped. A `factor(f1, ordered = FALSE)` line gives an Ordinal factor treatment contrasts, as the module does.
- **A variance not of full rank:** the $F$ test is blank, on rank$(V) - 1$ numerator degrees of freedom, as the module and Stata report it (`R/ols_vcov.R`).
  - The first R2a draft gave the number of slopes there. The test's three-cluster case caught it, and the block was corrected before it was committed.
- **One case differs, and is not tested:** under HC3, a row with leverage 1 gives `vcovHC()` non-finite values where the module leaves the cells blank. The README says so.
- **Packages:** sandwich 3.1-3 and lmtest 0.9-40, both pinned in the R validation library (`validation/r_validation_packages.csv`). Neither is in DESCRIPTION, and lmtest is not in R's main library. The README tells readers to install both from CRAN.
- **The test,** `tests/testthat/test-ols-r-equivalent.R`:
  - It reads the block from the README exactly as printed, sets the three settings, and runs it in a new environment holding `data`.
  - It runs `raidermetrics::ols()` on the same data, and compares Coefficients and Model Fit under the Section 3 decision rule.
  - It is skipped, with its reason, when lmtest is not in the validation library.
  - **13 cases:**
    - the six combinations;
    - Robust (HC1) at 90%;
    - missing values in `y` and in `cluster_id`, under HC1 and under CR1;
    - zero, negative and missing weights, under HC1 and under CR1;
    - an Ordinal `f1`;
    - three clusters, where the $F$ test is blank.
  - **At R2a:** 239 expectations, 0 failed. In the prototype the largest relative difference was $7.4 \times 10^{-13}$.
- **Not covered by this test:**
  - names with spaces or accents, and the intercept-only fit, which the first design tested through a generated block;
  - the README block names the bundled data's variables, so names are covered by syntax mode's tests and by R3's edge cases.

**The first design (2026-10-28), superseded.** It had:
- an option `rEquivalent` and a `Preformatted` output `rCode` in jamovi;
- the text written by a plain function `ols_r_code()`;
- lmtest to be installed in R's main library.

Its pre-check on `sim_ols_pw.csv` agreed with the Stata references within $1.0 \times 10^{-14}$ ($p$-values within $2.7 \times 10^{-12}$). R0-D2 replaced it so that all eight blocks take one form, with no new jamovi option and no new click-through items.
