# EXTENSIONS_SPEC.md: inflation-equation terms, varying terms and the zero-inflation score test (version 1.3.0)

Version 1.3.0 extends three existing analyses of the `raidermetrics` module and adds none:
1. **terms in the zero-inflation equation** of Poisson and Negative Binomial Regression, with a covariate's transformation applied in both equations;
2. **interactions and squares that vary across thresholds** in Ordered Regression's generalized model;
3. **the score test for zero inflation** in Negative Binomial Regression, as the owner settled it after S0.

There is no plan file: the owner's Y0 decisions (Section 2.1) and this specification, once approved at Stop 1, are 1.3.0's plan (CLAUDE.md, "Version 1.3.0").

**Status: released on 2026-12-01 as version 1.3.0 (`release-1.3.0`): the gate passed in four runs from 2026-11-29 to 2026-12-01 (Section 16.9), and release step 3 followed (Section 16.10).** **The phases: Y1, the specification, written 2026-11-27; approved by the owner at Stop 1 (2026-11-27), with the decisions of Section 15.3: D-1 settled as (b), which adds E4 (Section 3.6), D-9 accepted, which makes `inflation_ignored`'s rewording E3 (Section 3.5), and three wordings edited (Section 14). Phase Y2, the references, started 2026-11-27; the owner accepted its three choices C-1 to C-3, with an addition to C-2, and its references were written at Stage B (Section 16.1). Phase Y3a, the inflation-equation terms and E1, E2 and E4 in the estimator, was done on 2026-11-27 (Section 16.2). Phase Y3b, varying terms in the estimator, with a diagnosis of the slow separation search, was done on 2026-11-27 (Section 16.3). Phase Y3c, the score test and the guard's Monte Carlo, was done on 2026-11-27 and 2026-11-28; it stopped before its commit, and the owner settled its three decisions on 2026-11-28 (Section 16.4). Phase Y4, the jamovi layer, ran on 2026-11-28; it stopped before its commit, and the owner settled its decisions on 2026-11-28 (Section 16.5). Phase Y5, the click-through items, ran on 2026-11-28 and 2026-11-29 (Section 16.6). Phase Y6, hardening, ran on 2026-11-29; it stopped at two findings, the separation search's fix and the score test's auxiliary fits, which the owner settled on 2026-11-29 (Section 16.7). Phase Y7, release step 1, ran on 2026-11-29: version 1.3.0, NEWS, the README and the documents, with Section 7.3's "Rerunning the pipeline" (Section 16.8).** Branch `dev-1.3`, from `main` at `e3ce1c9` (`release-1.2.1`), with the setup (`917fe91`) and Y0's exploration scripts (`b41deaf`). 1.3.0's phases are Y0 to Y8 (Section 10).

**Sources.**
- **The code** at `b41deaf`, whose `R/`, `jamovi/`, `tests/` and `uitest/` equal `release-1.2.1`'s (the two Y0 commits changed only CLAUDE.md and `validation/exploration/`). Every `file:line` here is to that commit.
- **The Y0 report,** `jamovi_dev\reports\2026-11-27_1110_Y0.md` (sections A1 to C5 and Part 2, cited as "Y0, A2" and so on), and its exploration scripts in `validation/exploration/` (`y13_*`).
- **S0:** the owner's decisions, `jamovi_dev\handoff\zinb_score_test\S0_DECISIONS.md`, and the S0 report, `jamovi_dev\reports\2026-11-21_1053_S0.md` (cited as "S0, Section 3.3" and so on).
- **The specifications 1.3.0 builds on:** INTERACTIONS_SPEC.md (the term engine; decisions 4, 5 and 12; Sections 3.9 and 4), COUNT_SPEC.md (zero inflation, Section 9), ORDINAL_SPEC.md (the generalized model) and DIAGNOSTICS_SPEC.md (1.2.0's outputs, which 1.3.0 keeps).
- **Read-only checks in Y1,** in `%USERPROFILE%\Desktop\jamovi_dev\y1_work\`, outside the repository; nothing in the repository was written by them:
  - `trace_zi.R` and `trace_zi2.R`: `countreg_zi_fit()` traced while 43 test files that can fit a zero-inflated model ran (one at a time, pinned), logging every call that meets E1's or E2's condition (Section 3) with the test-file lines on its call stack;
  - `e1_readme_check.R`: whether the README's zero-inflated transformation example still has a maximum in its ten configurations once E1 applies (Section 3.4).

**Marking.** Every behavior relied on is marked **[verified: source]** (read in the code), **[verified: test]** (run in Y0 or Y1), **[verified: docs]** or **[inferred]**.

---

## 1. Status and scope

### 1.1 The three items, in the owner's order

| Item | Analyses | What it adds | Section |
|---|---|---|---|
| 1 | Poisson Regression, Negative Binomial Regression (Zero-inflated model) | Every term type of 1.1.0 in the inflation equation: products, squares, and a covariate's log or IHS transformation, which now applies in both equations (E1) | 4 |
| 2 | Ordered Regression (the generalized model) | Products and squares that vary across thresholds | 5 |
| 3 | Negative Binomial Regression | The score test for zero inflation, with its guard | 6 |

The order is the owner's (CLAUDE.md, "Version 1.3.0"). Y3 builds them in that order (Y3a, Y3b, Y3c).

### 1.2 What 1.3.0 does not do

- **No new prediction scales for zero-inflated models.** Margins stay on $E(y) = (1 - \pi)\mu$ (COUNT_SPEC ZD8; decision 5). No margins on $\pi$ or on $\Pr(y = 0)$, although Y0's simulation found the $\Pr(y = 0)$ AMEs the most sensitive to a wrong inflation equation (Y0, A4).
- **No Vuong test** (decision 6; COUNT_SPEC ZD4: Stata 19 refuses it, and Wilson 2015).
- **No score test for the zero-inflated Poisson model** (S0-4). Poisson Regression keeps its footnote that excess zeros against Poisson can be overdispersion.
- **No bootstrap p-values and no F reference** for the score test (S0-6).
- **No robust or clustered form of the score test** (S0-5).
- **No automatic choice of the varying terms** (gologit2's `autofit`). The student chooses what varies; the Brant test, unchanged, guides the choice (decision 9).
- **No per-equation transformations:** one transformation per covariate, in both equations (decision 2).
- **No inflation offset** (COUNT_SPEC ZD9, unchanged), no terms of three variables (INTERACTIONS_SPEC decision 1, unchanged), no turning points for inflation-equation squares (decision 5).

---

## 2. Decisions

### 2.1 The owner's decisions on Y0 (2026-11-27)

The owner approved this table as written, on 2026-11-27. It departs from the Y0 report's recommendations at decisions 4 and 18; **those two rows are the owner's**. Decision 13 is the owner's revision of the approved row, which had named zinbscore 1.0.3. The table is recorded verbatim; the last column cites the Y0 evidence by section (Y0's own evidence column).

| # | Decision | Settled | Y0 evidence |
|---|---|---|---|
| 1 | Item 1's scope | **(a) Full:** every term type in the inflation equation | A4 (the misspecification simulation: MATERIAL, 5 of 8 moderate cells); Part 2 (`R/countreg_zi.R:600`, `R/terms_engine.R:80`) |
| 2 | Transformations | **(i):** one transformation per covariate, applied in both equations; the Transformations list gains rows for inflation-only covariates. **An explicit exception to the invariance rule** (E1, below). It is a correction: README line 59 says a transformed covariate is used transformed "everywhere it appears", and `R/countreg_zi.R:600` leaves it untransformed in the inflation equation | Part 2, "Verified, the inconsistency behind decision 1(b)"; README:59 against 2956; INTERACTIONS_SPEC:1034 |
| 3 | Interface | **(i):** a second Model Builder, "Inflation model", in the Zero Inflation section, fed from Inflation covariates and factors by the shared JS helper, with its own Terms list | Part 2, "Layer, syntax and YAML" (`poissonreg.u.yaml`, `terms_helper.js`); CLAUDE.md "YAML" |
| 4 | Test rows | **(i):** a variable's row joins all its columns in both equations, and **inflation-only variables always get a row**. Term tests gain rows for the inflation equation's terms, labeled by equation. **A second stated exception** (E2, below) | Part 2, "Tests (X1-I)" (`R/terms_effects.R:635-642, 841-847`; `countreg_zi.R:820-850`). **The owner's: Y0 recommended (ii)** |
| 5 | Scales | **(i):** E(y) only, as now (ZD8). AMEs, MEMs, margins and conditional effects go through both equations, with conditional effects for products in either equation, and no turning points for inflation-equation squares | A2 (Stata's `margins` through both equations); A4 (the $\Pr(y = 0)$ AMEs); COUNT_SPEC ZD8 |
| 6 | Vuong | No change | Part 2 (no Vuong output in `R/` or `jamovi/`); COUNT_SPEC:1078 |
| 7 | Hierarchy | Allow a product to vary while a component is parallel, and the reverse. An INFO when a product varies but a component does not (wording at Stop 1). The existing `hierarchy` WARNING stays | B1 (G1 and G2, rc 0) |
| 8 | Vary control | **(i):** keep `vary` unchanged, and add a separate Terms control (for example `varyTerms`) filled from the model's products and squares | Part 2, item 2, "YAML and JS" (`ordreg.a.yaml:76-85`, `ordreg.u.yaml:91-108`, `ordreg.js`) |
| 9 | Brant | Unchanged | Part 2 (`ordreg_tests.R:61-113`; `ordreg.b.R:195-200`) |
| 10 | Negative probabilities, references | Keep the in-sample WARNING. References through script 22's `ordgen` `ml` programs (`lf2`) with Mata margins; gologit2 and `margins` as cross-checks, with factor products spelled out by level | B2, B3, B4 |
| 11 | Old documentation slips | Record them in Y1's specification, with dated notes in INTERACTIONS_SPEC.md for its stale citations (rule 3 from 1.1.0) | Part 2, "Documentation slips found" |
| 12 | Guard | Accept a guard if size stays within 0.03 to 0.07 in every cell it lets through, at 2,000 replications per cell. Choose the guard statistic and threshold that pass with the fewest blanked replications in the sim_count-like cells. Y0's C1 design, about 25 cells | C1 (the design and its timing); the S0 report (Section 3.3) |
| 13 | zinbscore | **Adopt 1.0.2** (the owner, 2026-11-27, revising the approved row, which named 1.0.3). It goes into `tools\stata_ado` in Y2 as a reported cross-check only, with its SHA-256 values, from `jamovi_dev\handoff\zinb_score_test\stata\` (`zinbscore.ado`, SHA-256 `31523ea4…`, and `zinbscore.sthlp`). 1.0.3, with tight `nbreg` tolerances and the help file's stored-name fix, was never made. 1.0.2 fits `nbreg` at default tolerances, so it agrees with the reference to about 5 significant digits (S0: LM within 1.1e-5 relative). The comparison uses that class, recorded with its reason. The reference stays the do-file's Mata computation. A later 1.0.3 is the owner's separate work, outside the module | C4; S0 carried items 5 and 6. **The owner's revision** |
| 14 | Versions | Poisson, Negative Binomial and Ordered Regression become 1.3.0. The other eight stay 1.2.0 | Part 2 (every analysis at `version: '1.2.0'`); CLAUDE.md "YAML" |
| 15 | Gate | **(i):** every pipeline, about 36 to 37 h | Part 4, "The gate's projected time" |
| 16 | Phases | Y3 split into Y3a (inflation terms and transformations), Y3b (varying terms) and Y3c (the score test and the guard's Monte Carlo), each with its own report and one full suite. Y2 is one phase over the three reference sets | Part 4, decision 16 |
| 17 | Score-test candidates | The inflation design as built, with a joint χ² per term (S0-7). The inflation controls stay enabled when the score test is on and Zero-inflated model is off (S0-3) | C3 |
| 18 | Legacy files | Files with a transformed inflation covariate reopen with the new results. A NEWS entry and a README note state the correction, and a UI item reopens such a file. **No INFO:** nothing reads an analysis's version when a file reopens, so an INFO could not tell which files are affected | Part 4, decision 18 (follows from decision 2). **The owner's: Y0 recommended an INFO or a NEWS line** |

### 2.2 The S0 decisions (the owner, 2026-11-21)

Cited from `S0_DECISIONS.md`; Section 6 implements them.

| # | Settled | Where |
|---|---|---|
| S0-1 | Reopen ZD4 for 1.3.0, **with the guard (S0-h). No release without the guard.** | Sections 6.7, 7.4 |
| S0-2 | NB1 is fitted internally for the test only. The test uses the baseline with the larger log likelihood. NB1's log likelihood is shown in a footnote, and its estimates never. CD1 is otherwise unchanged | Section 6.4 |
| S0-3 | Its own checkbox, "Score test for zero inflation", off by default, in Negative Binomial Regression's Zero Inflation section. The candidates are the Inflation covariates and factors, and the test runs whether or not Zero-inflated model is checked. **Rows (S0-a's alternative 3):** the NB2 tables keep their own rows; when a candidate's missing values change the rows, the test refits NB2 (and NB1) on the rows where every candidate is observed and gives its N in a footnote. Turning the test on never changes the NB2 tables | Sections 6.1, 6.5 |
| S0-4 | No ZIP version. The existing footnote stays | Section 1.2 |
| S0-5 | Hidden with probability weights and with robust or clustered SEs, as CD4 hides the LR test, with footnotes. No robust form | Section 6.6 |
| S0-6 | χ² p-values only: no F column and no bootstrap p | Section 6.2 |
| S0-7 | A joint χ² per term (the one-step Wald on the sub-block of $V^{-1}$), with column-level z values within it. A product without its components is allowed, with the existing `hierarchy` WARNING. The candidate matrix comes from the 1.1.0 terms engine unchanged | Section 6.3 |
| S0-8 | 1.3.0, with the inflation-equation terms, after 1.2.0 | Section 1.1 |
| S0-e | One table, "Score Test for Zero Inflation": the joint row (χ², df, p); the intercept's z and p, with a note when z < 0; one row per candidate (the one-step z and p); for each factor or term, a joint χ² row. The one-step estimates and SEs are not shown | Section 6.2 |

**S0's items carried into this specification,** and what becomes of each:
1. **The guard's Monte Carlo:** Section 7.4 (Y0's C1 design, decision 12's criterion, fixed here before Y3c's run).
2. **Clustering:** Section 7.4's two clustering cells decide whether the README example carries a caveat (Section 6.10).
3. **The README example:** Section 6.10.
4. **Footnotes:** at most two always, the others only when they apply: Section 6.8.
5. **References:** the do-file's own computation is the reference, zinbscore a reported cross-check: Section 7.1, pipeline 97.
6. **zinbscore 1.0.3:** superseded by decision 13 (1.0.2 adopted as a cross-check; 1.0.3 is the owner's separate work).

### 2.3 What the decisions leave open

The specification had to choose some things the decisions do not settle. Each is in Section 15.1 as DECISION NEEDED, with a recommendation; the body of this specification is written to the recommendation, and changes if the owner decides otherwise.

---

## 3. The invariance rule and its four exceptions

### 3.1 The rule

**With no inflation-equation term, no varying term and the score test off, every output (every test, pipeline, syntax round trip, UI check and legacy file) is byte-identical to 1.2.1, except where E1, E2, E3 or E4 applies.** A difference outside the lists of Sections 3.4 (E1, E2), 3.5 (E3) and 3.6 (E4) stops the work (CLAUDE.md, standing rule 8). E1 and E2 are decisions 2 and 4; E3 and E4 were added at Stop 1 (the owner, 2026-11-27: D-9 accepted, and D-1 settled as (b)).

The three conditions, precisely:
- **no inflation-equation term:** `inflModelTerms` is null, or holds exactly the main effects of Inflation covariates and Inflation factors (in any order). That is every file saved before 1.3.0 and every headless call that does not set the option;
- **no varying term:** `varyTerms` is null or empty;
- **the score test off:** `ziScore` is false (Negative Binomial Regression only).

Each new option's default meets its condition, so a file saved under 1.0.0 to 1.2.1 reopens with its results, except under E1 to E4.

### 3.2 E1 (decision 2): transformations in the inflation equation

**Where a covariate with a log or IHS transformation is also an inflation covariate, the inflation equation now uses the transformed column.** Until 1.2.1 the inflation design was built without `transforms` (`R/countreg_zi.R:600`; `terms_spec()` then sets every transformation to none, `R/terms_engine.R:80`) **[verified: source]**, so such a covariate entered the inflation equation untransformed, against README line 59 and NEWS line 65 ("everywhere it appears"). E1 is a correction.

Under E1, in a zero-inflated model with such a covariate $x$:
- the inflation coefficient row reads `ln(x)` or `asinh(x)` (key `eq:inflate|log:x` or `eq:inflate|ihs:x`), in place of `x` (`eq:inflate|cov:x`);
- every estimate of the zero-inflated model changes: both equations' coefficients, the variance, the fit statistics, the Zero Inflation table, the frequency table, every margin (AME, MEM, predictive margins, conditional effects and their differences), the term and variable tests, the link test, the elasticities, the plots and their tables;
- $x$'s marginal effect carries the chain rule's $t'(x)$ in both equations (Section 4.6).

### 3.3 E2 (decision 4): a row for each inflation-only variable

**Where a zero-inflated model has a variable that appears only in the inflation equation, Tests of Each Variable (`varTests`) gains its row:** the joint test of its inflation-equation columns (Section 4.7). Until 1.2.1, `te_var_sets()` keeps only the variables of the count equation's terms (`R/terms_effects.R:635-642`, called at 849 with the count record), so such a variable has no row **[verified: source]**. With the row comes its footnote (Section 4.7, `var_tests_inflation_only`). Nothing else changes: the other rows, and the existing footnote `var_tests_both_equations`, keep their values and conditions.

E2 changes an output only when `varTests` is on, the model is zero-inflated, and a variable is in the inflation equation but not in the count equation's terms.

### 3.4 The expected differences, enumerated before any code

Built in Y1 from the code, the test files, the pipelines, the syntax round-trip cases, the eleven UI item files and the 25 legacy files, and from the two traces, which ran every test file that can fit a zero-inflated model and logged each fit that meets E1's or E2's condition (Sources). **Everything not listed here must stay byte-identical. An unlisted difference stops the work.**

**The traces** **[verified: test]** (11:45 AM to 12:13 PM, 2026-11-27): two runs, one test file at a time, pinned; 43 files (20 and 23), 496 tests, 0 failed, 0 errors, 0 skipped; 637 zero-inflated fits (481 and 156). **E1's condition is met by 14 fits:** the 10 of E1-1 and the 4 cells of edge row T15 (E1-5). An inflation-only variable is in 91 fits, **with `varTests` on in 10:** those of E2-1. stderr held nothing but one "Loading required namespace: ggplot2" message in the second run.

**E1, every output it changes:**

| # | Output | E1's case | How it changes |
|---|---|---|---|
| E1-1 | `tests/testthat/test-countreg-zi-r-equivalent.R:123-147`, the test "the zero-inflated R equivalent's interaction and transformation examples reproduce the analysis", its second model `r2` (lines 143-144) | `transforms = list(list(var = "x2", fn = "ihs"))` with `inflCovs = "x2"`, Poisson and NB2 × oim, robust, cluster, pw_robust, pw_cluster: **10 fits** (the trace's only E1 calls) | The analysis's AME of `x2` changes (the model now has $\text{asinh}(x2)$ in both equations). The test passes again only once the README block changes with it (E1-2); the test file itself is unchanged, since it reads the block and the same table row (`cov:x2`) |
| E1-2 | README.md, the block `r-equivalent-countzi-terms` (lines 2958-3029) and its paragraph (line 2956) | the block's second example, "A transformation" (lines 3010-3021) | The inflation design becomes `model.matrix(~ asinh(x2) + f1, d)`; the block refits with it (the block's `refit()` takes a count design only, so it gains the inflation design as an argument); the effect becomes $(1 - \pi)\mu\,b/\sqrt{1 + x2^2} - \pi(1 - \pi)\,g\,\mu/\sqrt{1 + x2^2}$; the comment at 3010-3012 and the paragraph's "the inflation equation as it is" (line 2956) say both equations. The block's first example (`x1 * x2` in the count equation) is unchanged. Y1 fitted E1's model in all ten configurations, every fit identified by the module's checks (`e1_readme_check.R`; for example ZINB oim, log likelihood −2883.64 against −2883.48 today, the inflation coefficient 0.525 on `asinh(x2)` against 0.384 on `x2`) **[verified: test]** |
| E1-3 | README.md, line 295 ("Terms (1.1.0) enter the count equation only …") and line 5215 ("Out of scope": "terms in a zero-inflated model's inflation equation") | the README's present-tense statements | Rewritten in Y7 for items 1 and 2 (Section 9.4); not a computed output |
| E1-4 | The Transformations list of Poisson and Negative Binomial Regression, in the panel | a file with an inflation covariate that is not a count covariate | It gains a row (None) for that covariate when the file opens; the analysis reruns with the same results (a None row changes nothing). Syntax mode leaves the rows out when every row is None (`tl_sourcify()`, `R/terms_layer.R:93-108`) **[verified: source]**; when another row is Log or IHS, jmvcore writes the whole list, the new None row included **[inferred]**. No test, syntax round-trip case or UI item checks that text **[verified: source; grep of `uitest/` and `tests/`]** |
| E1-5 | Edge row T15, "the log of a covariate with values at or below 0", in its four zero-inflated cells (`tests/testthat/fixtures/edge_matrix_terms_expected.csv` lines 308, 330, 396 and 418) | the logged covariate is also an inflation covariate (`helper-edge-matrix.R:1249-1250` puts the column's covariates in the inflation equation) | **None:** the cells stop with `log_domain` in the count equation's design, built before the inflation design and on the same rows, so the outcome, code, data and notes are as today. Section 4.4's builder keeps the count design first |

*Note (2026-11-27, Y3a):* E1-1 also needs Section 4.3's layer construction of the inflation coefficient rows. With the estimator alone, the analysis stopped in `.init()`'s rows: `Table$setRow(): rowKey 'eq:inflate|ihs:x2' not found`, since `R/countreg_layer.R` built the inflation rows with `ols_terms()`. By the owner's decision of 2026-11-27, Y3a brings that construction forward for transformations only: the inflation coefficient rows come from `terms_rows()` with the inflation covariates' transformations (falling back to `ols_terms()` as `tl_coef_rows()` does), and the AME and MEM rows of inflation-only covariates are keyed by the variable. `inflModelTerms` in the layer stays Y4's.

**E2, every output it changes:**

| # | Output | E2's case | How it changes |
|---|---|---|---|
| E2-1 | `tests/testthat/test-terms-transform.R:199-237`, the test "pipeline 85, transformed covariates: zero-inflated Poisson and negative binomial regression" | pipeline 85's zero-inflated model: count terms without `x2`, `inflCovs = "x2"`, `varTests = TRUE`: ZIP and ZINB × oim, robust, cluster, pw_robust, pw_cluster, **10 fits** (the trace's only E2 calls in the first run) | `fit$var_tests` gains the row `x2`. `terms_expect_parity()` fails on an estimator row the reference lacks (`tests/testthat/helper-terms.R:380-395`) **[verified: source]**, and pipeline 85 posts no `tvar` row for `x2`. The test drops that row before the comparison, as it already drops `f1`'s (line 230), with a comment that pipeline 95 references it. Both references (Stata and R) of all 10 fits: 20 comparisons |

No other fit meets E2's condition: the 81 other fits with an inflation-only variable have `varTests` off **[verified: test]**.

**What stays byte-identical, and why** (each checked by reading, and the tests also by the traces):

| Output | Why neither exception reaches it |
|---|---|
| Every other test (43 files traced, 637 zero-inflated fits) | No other fit has a transformed covariate in the inflation equation, and no other fit with an inflation-only variable has `varTests` on **[verified: test]**. (E3's and E4's outputs are listed in Sections 3.5 and 3.6.) Files that cannot fit a zero-inflated model (the other nine analyses' tests and edge files) cannot meet either condition **[verified: source]** |
| `tests/testthat/test-syntax-roundtrip.R` | Its two zero-inflated cases (`helper-syntax-roundtrip.R:54-55`) have no transformation and no `varTests`; its terms cases for Poisson and Negative Binomial Regression are not zero-inflated **[verified: source]** |
| The edge matrices' fixtures (`tests/testthat/fixtures/edge_matrix_*expected.csv`) | Only edge row T15 meets a condition, and it changes nothing (E1-5). The traces ran the zero-inflated and count columns of all three matrices (`test-edge-matrix-*`, `test-edge-terms-*`, `test-edge-diag-*`) **[verified: test]** |
| Every validation pipeline | The references are independent of the module (Stata and hand-written R), so no reference changes. Of the scripts that load the package: 54 fits zero-inflated models with neither transformations nor `varTests` (lines 374, 502) **[verified: source]**; 74c compares 1.0.0's cases, which have neither (1.0.0 had no transformations or variable tests); 27 covers Binary and Ordered Regression; 04, 11, 49, 55, 73, 86 and 94 fit no zero-inflated model **[verified: source]**. Pipelines 81, 85, 92, 93 and `diag_stata_fits.do` fit `inflate(x2 i.f1)` with `x2` untransformed **[verified: source]**; 85's zero-inflated case has `x2` in the inflation equation only, which reaches the module only through E2-1 |
| The eleven UI item files | No source in `clickthrough_poissonreg.yaml` or `clickthrough_nbreg.yaml` fits a zero-inflated model with a transformation or with `varTests` (lines 104-137 and 75-107) **[verified: source]**; `zi_infonly` (an inflation-only `x2`) checks the AME, MEM and coefficient tables only (poissonreg 903-905, nbreg 875-877). The other nine files have no zero inflation |
| The 25 legacy files | None is zero-inflated with a transformation or variable tests. The four count files saved under 1.0.0 and 1.1.0 have empty inflation boxes (their `inflCovs` and `inflFactors` hold no variable), so they show no `inflation_ignored`, whose wording item 3 changes; `count_070.omv` predates the inflation options; `clickthrough_pw.omv` and `clickthrough_test.omv` hold Linear Regression only **[verified: test, the files' analysis entries read in Y1]**. The other legacy files are of the other analyses |
| `vary` and every Ordered Regression output | `vary` keeps its type and meaning (decision 8). `varyTerms` is new, and empty in every existing file, test and syntax case |
| Negative Binomial Regression without the score test | The new option is off by default. `inflation_ignored`'s new wording (Section 6.9) fires only where it fires now, with the score test off: that is E3 (Section 3.5) |

*Note (2026-11-27, Y2):* the last row was written in Y1 before D-9 was settled; D-9 was accepted at Stop 1, so `inflation_ignored`'s rewording is E3, enumerated in Section 3.5.

**The ZIP and ZINB invariance check before any other work in Y3a:** with E1's to E4's tests set aside, the full suite and every listed script byte-identical (the value classes of CONVENTIONS 7 only where the scripts already have them), as Section 7.6 sets out.

### 3.5 E3 (D-9, accepted at Stop 1): `inflation_ignored` in Negative Binomial Regression

**In Negative Binomial Regression, `inflation_ignored` reads "The inflation covariates and factors ({}) are used only when Zero-inflated model or Score test for zero inflation is checked, so they were ignored."** (W30), in place of 1.2.1's "… are used only when Zero-inflated model is checked, so they were ignored." (`R/countreg_layer.R:719-720`). It fires where it fires today, with both checkboxes off and the inflation boxes filled. Poisson Regression's text is unchanged (Section 6.9).

**Every output E3 changes** (standing rule 3's search of `R/`, `tests/`, `uitest/`, `validation/`, the README and the specifications for the old text and its code, 2026-11-27):

| # | Output | How it changes |
|---|---|---|
| E3-1 | `tests/testthat/test-countreg-zi-headless.R:417`, the expected text, inside the loop over `c("poisson", "nb2")` at line 392 | Its `nb2` pass expects W30; the `poisson` pass keeps the old text. The expected copy becomes model-specific |

No other output shows the text: `test-countreg-zi-misc.R:134-135` checks the note's code and data only (unchanged); no UI item checks it; the four count legacy files have empty inflation boxes (Section 3.4); the README has no copy; COUNT_SPEC.md's copy is a record and stays as written (rule 3 from 1.1.0) **[verified: source]**.

### 3.6 E4 (D-1, settled as (b) at Stop 1): the inflation equation's term tests

**With Zero-inflated model on and Tests of Model Terms checked, the table shows every term of the inflation equation, its main effects included, whatever terms it holds** (Section 4.7). The owner's reason: under (a), rows would come and go with an unrelated term, which decision 4 rejected for Tests of Each Variable; and for a variable in both equations, the variable's row and an inflation term's row are different tests.

**The condition at Stop 1:** E4 stands if a trace finds its differences only in tests and pipeline comparisons; any UI item, legacy file or syntax round-trip case affected would have sent the table back to (a). **The trace** (Y2, `jamovi_dev\y2_work\e4_trace.R`) **[verified: test]**: `countreg_zi_fit()` traced with an exit tracer that, in every fit with `termTests` on, computes each inflation term's test with the fit's own `lr_refit()` (LR under oim) or Wald, through the module's `te_test_table()`. It ran the five test files in which Y1's traces (which logged `termTests` for all 637 zero-inflated fits, on code unchanged since: `git diff b41deaf 2c98279 -- R tests validation jamovi uitest` empty) found such fits, one at a time, pinned, 1:31 to 1:40 PM; repeated from 1:40 to 1:49 PM with nothing in the repository changing (standing rule 2: a file was created in `validation/` during the first run), the two outputs byte-identical. **46 fits; 118 inflation-term rows; 1 fit gains a note.** No syntax round-trip case, UI item or legacy file has a zero-inflated model with term tests on (`helper-syntax-roundtrip.R:77` adds `termTests` only to the non-zero-inflated terms cases; the items' term-test checks, poissonreg X7 and V8 and nbreg X7 and V7, use non-zero-inflated fits; the count legacy files are not zero-inflated) **[verified: source]**. **So E4 stands.**

**Every output E4 changes:**

| # | Output | E4's case | How it changes |
|---|---|---|---|
| E4-1 | `tests/testthat/test-countreg-zi-terms.R:91-114`, spec `main` ("zero-inflated regression with terms matches pipeline 81") | ZIP and ZINB × 5 cases, `termTests = TRUE`: **10 fits**, 2 inflation rows each (x2, f1) | `fit$term_tests` gains the inflation rows. `terms_expect_parity()` fails on rows pipeline 81 lacks, so the test drops them before the comparison, with a comment that pipeline 95 references them. Both references: 20 comparisons. `expect_identical(unique(type), …)` (line 109) still holds: the inflation rows take the same test type |
| E4-2 | `tests/testthat/test-terms-transform.R:199-237` (pipeline 85's zero-inflated test; also E2-1) | **10 fits**, 2 inflation rows each (x2, f1) | The same: the inflation rows dropped before the comparison with pipeline 85 |
| E4-3 | `tests/testthat/test-terms-auxfit.R:159-170`, ZIP and ZINB ("the LR tests' restricted fit fails locally") | **14 fits**, 3 inflation rows each (x1, x2, f1) | The tables gain the rows in both the full and the mocked runs. The mock fails only a restricted fit whose count design lacks the product (`ax_without_product()`, line 43); an inflation term's refit keeps the full count design, so its rows are the same in both runs, and the test's comparison (`ax_expect_local()`, lines 54-90) holds unchanged **[inferred; Y3a confirms]** |
| E4-4 | `tests/testthat/test-edge-terms-zip.R`, `test-edge-terms-zinb.R`: rows T01 and T06 with tests on, runs 1 and 2 | **12 cells**, 3 inflation rows each | One cell, ZINB T01 under oim, gains `term_test_unavailable` for the inflation term x2 (its restricted fit fails). Its fixture's notes (`edge_matrix_terms_expected.csv` line 380) already hold that code, and the helper records `sort(unique(codes))` (`helper-edge-matrix.R:970-971`), so **the fixture is unchanged**. T06's rescaling check compares every table of the scaled and unscaled fits; an inflation term's statistic is scale-invariant, so the new rows should pass **[inferred; Y3a confirms]** |

No pipeline output changes: no package-loading script fits a zero-inflated model with term tests (Section 3.4's pipeline row) **[verified: source]**. Pipeline 95 references the inflation equation's term tests (Section 7.1).

---

## 4. Item 1: terms in the inflation equation

Poisson and Negative Binomial Regression, with Zero-inflated model checked (and, in Negative Binomial Regression, the score test's candidates, Section 6). Every term kind of INTERACTIONS_SPEC Section 2.1 enters the inflation equation as it enters the count equation: covariate × covariate, factor × covariate, factor × factor, a covariate's square, and a covariate's log or IHS transformation (decision 1).

### 4.1 Options (`poissonreg.a.yaml`, `nbreg.a.yaml`)

| Option | Type | Default | Notes |
|---|---|---|---|
| `inflModelTerms` | Terms | null: the main effects of `inflCovs` and `inflFactors` | Title "Inflation Model Terms". The inflation Model Builder (Section 4.2). R description: "a list of terms of the inflation equation, each a character vector: a main effect, a product of two variables (covariates or factors of the inflation equation) or a covariate's square; or a formula. `NULL` (default) gives the main effects of `inflCovs` and `inflFactors`" |
| `transforms` | unchanged (Array of Group `var`, `fn`) | every covariate none | **Rows for every covariate of either equation:** Covariates in box order, then the Inflation covariates that are not Covariates, in box order (decision 2). The `.b.R` passes each equation the transformations of its own covariates; a covariate in both boxes has one row and one transformation, used in both (E1). A row whose covariate is in neither box is rejected with `bad_argument`, as today (`R/terms_engine.R:80-86`) |

**clearWith:** every results element whose `clearWith` lists `inflCovs` also lists `inflModelTerms` (the rule of CLAUDE.md, "YAML").

**Versions:** `poissonreg` and `nbreg` become 1.3.0 (decision 14).

### 4.2 The panel (`poissonreg.u.yaml`, `nbreg.u.yaml`)

In the Zero Inflation section, after the Inflation covariates and Inflation factors boxes and before Inflation link (decision 3):

```yaml
      - type: Label
        label: Inflation model
        children:
          - type: Supplier
            name: inflModelSupplier
            label: Inflation predictors
            persistentItems: true
            higherOrders: true
            stretchFactor: 1
            format: term
            children:
              - type: TargetLayoutBox
                transferAction: interactions
                children:
                  - type: ListBox
                    name: inflModelTerms
                    isTarget: true
                    valueFilter: unique
                    template:
                      type: TermLabel
```

- **The same controls as the count equation's Model Builder** (`nbreg.u.yaml:63-79`) **[verified: source]**: Interaction for a product, the power box for a square (X6's probe chose it in both series, INTERACTIONS_SPEC Section 10.8). Whether a `Label` may hold a `Supplier` in the installed compiler's schema, and whether two Model Builders work in one panel in 2.7.41, are checked first in Y4 (Section 13, risk 1) **[inferred]**.
- **The JavaScript helper** (`jamovi/js/terms_helper.js`), generalized from one Model Builder to a list of them, each a supplier, a terms list and its variable boxes:
  - the count builder, (`modelSupplier`, `modelTerms`, `covs` and `factors`), unchanged in behavior;
  - the inflation builder, (`inflModelSupplier`, `inflModelTerms`, `inflCovs` and `inflFactors`), with the same rules: the supplier lists the inflation boxes' variables; a removed variable takes its terms with it; an added variable is appended as a main effect; with no terms yet (a new analysis, or a file saved before 1.3.0) the main effects are set;
  - the Transformations rows: Covariates, then the Inflation covariates that are not Covariates (Section 4.1). An existing row is kept, a new one is None;
  - new handlers `inflCovs_changed`, `inflFactors_changed` and `inflModelSupplier_updated`, in `poissonreg.js` and `nbreg.js` only (the other analyses have no inflation boxes, and the helper skips a builder whose controls are absent).
- **The conditional effects' and the plots' suppliers** (`cmeSupplier`, `mpSupplier`) list the variables of both equations: the count model's, then the inflation-only ones (decision 5's conditional effects for products in either equation; D-4 for the plots). With Zero-inflated model off, an inflation-only focal variable or moderator is ignored with the existing INFO `cme_unused`, and an inflation-only axis variable with the plots' existing Notice for a variable not in the model **[inferred: Y3a checks the plot Notice's code path]**.
- **Enabling.** A Model Builder cannot be disabled (CLAUDE.md, "YAML": `enable:` has no effect on a variable box in 2.7.41; the `ListBox` and `Supplier` controls are not among those it works on) **[verified: CLAUDE.md, from 1.0.0's checks; inferred for `Supplier`]**. The inflation controls stay enabled whether or not Zero-inflated model is checked, which decision 17 also requires for the score test. With both off, the inflation boxes and terms are ignored, with `inflation_ignored` (Section 6.9).

### 4.3 Results (`poissonreg.r.yaml`, `nbreg.r.yaml`)

No new table. Changes to existing ones:
- **Coefficients:** the inflation rows come from the engine's record of the inflation design (labels `x1 × x2`, `x1²`, `f1: High income × x2`, `ln(income)`, `asinh(wealth)`; keys `eq:inflate|<key>`). `.init()` builds them from names and levels alone, through the engine as the count rows do (`tl_coef_rows()`), in place of `ols_terms(inflCovs, inflFactors, levelsZ)` (`R/countreg_layer.R:50-63`) **[verified: source]**. With no inflation term and no transformed inflation covariate, the engine's rows equal `ols_terms()`'s, keys, labels and order (INTERACTIONS_SPEC Section 2.9, X3's `identical()` check on the count design) **[inferred for the inflation call; Y3a's invariance check confirms]**.
- **AME, MEM:** one row per base variable of either equation, a variable in both equations once (as `countreg_layer.R:56-61` does today).
- **Tests of Model Terms:** an Equation column (`eq`, title "Equation", `visible: false` in the YAML, shown by the layer only when the table has inflation rows: with Zero-inflated model on and at least one term in the inflation equation), and the inflation equation's terms (Section 4.7; D-1 as settled at Stop 1, E4).
- **Tests of Each Variable:** E2's rows and footnote (Section 4.7).
- **No ratio table for the inflation equation** (COUNT_SPEC ZD6, unchanged). The IRR table keeps the count equation; `ratio_product` keeps its condition, a product or square in the count equation.

### 4.4 The inflation design

**One builder for both designs.** The two designs are built in three places today, each with its own copy of the second `terms_design()` call: `countreg_zi_fit()` (`R/countreg_zi.R:594-612`), `countreg_zi_plot_context()` (`R/plot_grid.R:345-394`, the call at 370), and the boundary fit's path, which receives `terms_z` from the fit (`countreg_zi.R:686-690`) **[verified: source]**. Y3a moves them into one helper (an internal name, for example `countreg_zi_designs()`), so the construction exists once. Its inflation call is

`terms_design(si, data, zl$perfect, inflModelTerms, transforms[names(transforms) %in% inflCovs])`,

and the count call receives `transforms[names(transforms) %in% covs]`.

**The existence checks, extended to terms** (COUNT_SPEC Section 9, "d. Existence and identification"; ZD7):
- **The level scan** (`countreg_zi_levels()`, `R/countreg_zi.R:298-327`) is unchanged: it runs over the levels of Inflation factors, whatever terms hold them. A level whose rows are all 0 is omitted with its rows (WARNING `inflate_level_all_zero`); a level whose rows are all positive is rejected (`inflate_level_all_positive`).
- **The covariate split** (`countreg_zi_covariate_split()`, lines 334-349) looks each covariate up by its untransformed key (line 337), so a transformed covariate's column is missed today, and products and squares are never checked **[verified: source]**. It runs on **every covariate-valued column of the identified inflation design**: a main effect on its transformed scale, a product, a square and a level × covariate column, each named by its label, with the existing rejection `inflate_separation_split` and a term form of its message (Section 14).
- **Collinearity:** `collinear_columns()` on $Z$, as today (line 618), with `collinear_omitted`.
- **Empty cells:** the engine's `cell_empty` from the inflation call (a factor × factor or level × covariate column that is zero in every row used), merged into the notes as today (lines 610-612).
- **After the fit:** the ridge search and the separation search (lines 714-729) work on $Z$'s columns, whatever they are, and name the coefficients by the inflation record's labels (`lab()`, lines 681-685) **[verified: source]**. COUNT_SPEC's conditions (d.2, the two-sided and one-sided cases) are conditions on the columns of $Z$, so they hold for term columns unchanged **[verified: the derivation, COUNT_SPEC Section 9 d]**.

**Hierarchy, missing variables.** The engine's second call raises `hierarchy` (a product or square in the inflation equation without the main effect of its variable there) and `term_variable_missing` (an `inflModelTerms` entry whose variable is not an inflation covariate or factor), each with an inflation-equation form of its text (Section 14), so that a student can tell which equation it means.

### 4.5 Transformations in both equations (E1)

One transformation per covariate (decision 2), stored once in `transforms` and applied in every equation the covariate enters: its main effect, its products and its square, in the count and the inflation equations. An inflation-only covariate gets a Transformations row and can be transformed (decision 2). The log's domain check (`log_domain`, INTERACTIONS_SPEC Section 2.5) runs on the rows used, which are the same rows for both equations, so an inflation-only covariate set to log with a value at or below 0 is rejected with the existing message **[verified: source, `prep_sample()` takes the union of both equations' variables, `countreg_zi.R:566-575`]**.

### 4.6 Marginal effects and margins through both equations (decision 5)

On $E(y_i) = (1 - \pi_i)\mu_i$ only, $\pi_i = F(\zeta_i)$, $\zeta_i = Z_i g$, $\mu_i = e^{X_i b + \text{off}_i}$, $F$ the inflation link with density $f$. With $D^x_{iv}$ and $D^z_{iv}$ the rows of column derivatives of INTERACTIONS_SPEC Section 2.2 in each design, $d^x_{iv} = D^x_{iv} b$ and $d^z_{iv} = D^z_{iv} g$:

$$\text{AME}_v = \frac{1}{W}\sum_i w_i\,\mu_i \left[(1 - \pi_i)\, d^x_{iv} - f(\zeta_i)\, d^z_{iv}\right],$$

with a design's part zero when $v$ is not in it. The Jacobian follows INTERACTIONS_SPEC Section 3.2's substitution in both blocks. This is 1.2.1's `countreg_zi_te_model()` (`R/countreg_zi.R:400-427`) with the inflation record now holding terms: `te_deriv()` and `te_col_deriv()` (`R/terms_effects.R:136-184`) differentiate any record's products and squares **[verified: source for main effects and the count equation's terms; inferred for inflation terms (Y0, Part 2); pipeline 95 references them]**.
- **A factor's discrete change** sets every column containing the factor, in both equations, to each level (INTERACTIONS_SPEC Section 3.3).
- **MEM:** each base variable at its mean and every column of both designs rebuilt from the means (a product at the product of the means, a transformed covariate at the transformation of its mean; Section 3.4 there), the exposure averaged (CD10).
- **Predictive margins:** as Section 3.5 there, both designs at the level.
- **Conditional effects and their differences** (Sections 3.6 and 3.7 there): the focal variable and the moderator may come from either equation; the moderator is set to each value in every column containing it, in both equations. A product in either equation thus gives its interaction on the scale of $E(y)$ (decision 5).
- **Turning points:** for the count equation's squares only, by 1.2.1's rule (INTERACTIONS_SPEC Section 3.8, evaluated on the count record, `tp_b = theta[id_x]`, `countreg_zi.R:836-837`) **[verified: source]**. An inflation-equation square has none (decision 5): with Turning points checked and a square in the inflation equation, the INFO `turning_point_inflation` says so (Section 14).
- **The link test, elasticities and plots** (DIAGNOSTICS_SPEC Sections 4.6, 5 and 6) read the same two-design context (`countreg_zi_plot_context()`), so they follow both equations' terms once the builder of Section 4.4 serves them **[inferred]**.

### 4.7 Tests of each variable and of each term (decision 4; E2)

**Tests of Each Variable** (`varTests`):
- a variable's row joins all its identified columns **in both equations**, as today (`zkeys_of()`, `R/countreg_zi.R:832-842`, which reads the inflation record's components, so inflation products and squares are included) **[verified: source]**;
- **an inflation-only variable always gets a row** (E2), testing its inflation columns. Rows are in the AME tables' order: the count model's covariates in box order, then inflation-only covariates in box order, then factors in the order of `unique(c(factors, inflFactors))` (`te_var_sets()` called with `c(m_covs, m_factors)`, `countreg_zi.R:786-788, 849`) **[verified: source]**;
- **footnotes:** `var_tests_both_equations` keeps its text and its condition, a row whose variable has columns in both equations (Y3a computes "both" from the two records, not from the box, so an inflation-only row does not raise it); a new footnote, `var_tests_inflation_only`, names the rows of inflation-only variables (Section 14);
- the statistic is the analysis's: LR under model-based SEs without weights, from the restricted zero-inflated fit without the tested columns (`lr_refit`, lines 824-831), Wald otherwise; a restricted fit that fails blanks only its row, with `term_test_unavailable` (standing rule 9).

**Tests of Model Terms** (`termTests`): the count equation's terms, as today; **and, with Zero-inflated model on, every term of the inflation equation** (its main effects included, whatever terms it holds), each tested on its inflation columns, under the Equation column's "Inflation" (D-1 settled as (b) at Stop 1: E4, Section 3.6). An inflation equation with no term (intercept-only inflation) adds no row. The test is the analysis's: LR from the restricted zero-inflated fit without the term's inflation columns under model-based SEs without weights, Wald otherwise, a failed refit blanking only its row with `term_test_unavailable` (standing rule 9).

*Note (2026-11-27, Y2):* Y1 wrote this paragraph to D-1's option (a), inflation rows only when the inflation equation has a product or square; the owner settled D-1 as (b) at Stop 1, and the paragraph now gives (b).

### 4.8 Rejections and Notices

| Code | Kind | Condition | Text |
|---|---|---|---|
| `inflate_separation_split` | Rejection (existing) | now also a product, square or transformed covariate's column that separates the zeros from the positive counts | the existing text for a covariate (`R/countreg_layer.R:805`); a term form, Section 14 |
| `inflate_level_all_zero`, `inflate_level_all_positive`, `inflation_not_identified` | unchanged | | unchanged; `inflation_not_identified` names product columns by their labels |
| `hierarchy` | WARNING (existing code) | a product or square in the inflation equation without its variable's main effect there | an inflation-equation form, Section 14 |
| `term_variable_missing` | INFO (existing code) | an `inflModelTerms` entry with a variable that is not an inflation covariate or factor (syntax mode, or a stale term) | an inflation-equation form, Section 14 |
| `cell_empty` | WARNING (existing code) | an empty cell of an inflation product | an inflation-equation form, Section 14 |
| `collinear_omitted`, `log_domain`, `dep_not_integer` | unchanged | | unchanged |
| `turning_point_inflation` | INFO (new) | Turning points checked, a square in the inflation equation | Section 14 |
| `var_tests_inflation_only` | footnote (new) | a row of Tests of Each Variable for an inflation-only variable | Section 14 |
| `inflation_ignored` | INFO (existing) | Poisson Regression: unchanged. Negative Binomial Regression: Section 6.9 | |

A non-count outcome with zero inflation stays refused (`dep_not_integer`, INTERACTIONS_SPEC decision 7a), terms or not.

### 4.9 The R equivalent block (README, "Zero-inflated count regression in base R")

The block `r-equivalent-countzi-terms` (README lines 2958-3029), run by `test-countreg-zi-r-equivalent.R` for both models, every SE type and with weights:
1. **The interaction in the count equation** (`x1 * x2 + f1`): unchanged.
2. **The transformation** becomes E1's model: `asinh(x2)` in both designs (E1-2, Section 3.4).
3. **New: a product in the inflation equation.** Count design `x1 + x2 + f1`; inflation design `x1 * x2 + f1` (`x1`, `x2`, `x1:x2`, the levels of `f1`). The AME of `x1` by the chain rule through both equations, $(1 - \pi)\mu\,b_{x1} - \pi(1 - \pi)\,\mu\,(g_{x1} + g_{x1x2}\,x2)$ under the logit link, and its conditional effect at `x2` = −1 and 1, with the delta method as the block's other examples. The block's fitting function takes both designs. The test compares them with the analysis's AME and Conditional Marginal Effects tables (`inflCovs = c("x1", "x2")`, `inflModelTerms = list("x1", "x2", "f1", c("x1", "x2"))`).

Whether the new model has an identified maximum in all ten configurations is checked in Y2 (pipeline 95 fits the same specification) **[inferred]**; a configuration without one changes the example, a README text the owner approves.

---

## 5. Item 2: interactions and squares that vary across thresholds

Ordered Regression's generalized model (ORDINAL_SPEC Section 1). Until 1.2.1 a term enters with one coefficient, and only main effects may vary (INTERACTIONS_SPEC decision 4). 1.3.0 lets products and squares vary.

### 5.1 The option (`ordreg.a.yaml`)

| Option | Type | Default | Notes |
|---|---|---|---|
| `varyTerms` | Terms | null (none) | Title "Vary across thresholds (terms)". R description: "a list of the model's products and squares (each a character vector of two names, as in `modelTerms`) whose columns get a coefficient for each threshold; `NULL` (default) for none" |
| `vary` | unchanged (Variables) | null | Main effects only, as today (decision 8) |

`vary` keeps its type, so files saved under 1.0.0 to 1.2.1 and every syntax case are untouched (decision 8). `ordreg` becomes 1.3.0 (decision 14). Every results element whose `clearWith` lists `vary` also lists `varyTerms`.

### 5.2 The panel (`ordreg.u.yaml`) and its JavaScript

After the Vary across thresholds box's `LayoutBox` (`ordreg.u.yaml:91-108`), a second one:

```yaml
  - type: LayoutBox
    margin: large
    stretchFactor: 1
    children:
      - type: Supplier
        name: varyTermsSupplier
        label: Terms in the model
        populate: manual
        persistentItems: false
        stretchFactor: 1
        format: term
        children:
          - type: TargetLayoutBox
            label: Vary across thresholds (terms)
            children:
              - type: ListBox
                name: varyTerms
                isTarget: true
                template:
                  type: TermLabel
```

`jamovi/js/ordreg.js` fills `varyTermsSupplier` with the products and squares of `modelTerms` (the entries with two names), in their order, and keeps `varyTerms` to them (`utils.checkValue()` with `FormatDef.term`, as `vary` is kept to the model's variables today), on `view_updated`, `covs_changed`, `factors_changed`, a new `modelTerms_changed`, and `varyTermsSupplier_updated` and `_changed`. A term removed from Model Terms leaves `varyTerms` with it. The supplier's pattern is ordreg's existing one for `vary` (OD6, ORDINAL_SPEC Section 3) **[verified: source]**; its use with terms (`format: term`, `FormatDef.term`) is checked first in Y4 (Section 13, risk 3) **[inferred]**.

### 5.3 The design and the estimator

- **Which columns vary.** The columns whose variable is in `vary` (1.2.1's statement, `R/ordreg_fit.R:165`, unchanged) **and** the columns of each term in `varyTerms`, matched to the model's declared terms by their variables in either order (a square as `c(x, x)`), in the design's column order. The new columns are added by a second statement after line 165, which stays as it is, so the tracers of pipelines 74 and 74b, which match its text (`74_capture_design.R:87, 226`; `74b_compare_design.R:192`), keep matching (internal; Section 15.2).
- **One rule, one function.** 1.2.1 copies the rule at `R/plot_grid.R:311-313`, `R/ordreg.b.R:373`, `R/diag_link.R:204` and `R/diag_layer.R:416-418` **[verified: source, Y0]**. Y3b makes it one function (an internal name, `ordreg_vary_keys()`), used everywhere.
- **The estimator** is ORDINAL_SPEC's unified form unchanged: $x_N$ holds the varying columns, products and squares included; $\theta = (\beta, \gamma_1, \dots, \gamma_{J-1}, \kappa)$; row keys `<key>|thr:<j>` (`R/ordreg_fit.R:333-338, 380-381`) **[verified: source]**.
- **Rejections for `varyTerms`** (syntax mode and headless calls; the panel offers only the model's products and squares):
  - an entry that is not a product or square of the model: `vary_term_not_in_model` (D-6);
  - an entry with one name (a main effect): `vary_term_main` (D-6).
- **`vary_term`** (a list element of `vary` with two names, `R/ordreg_fit.R:81-87`) stays, reachable from R only, as today: the panel's Vary box holds variables only (Y0, Part 2). Its message changes to point to the new box (Section 14; README line 194 with it, Section 12, slip 3).

### 5.4 The INFO of decision 7

`vary_component_parallel` (INFO): for each varying term and each of its variables whose main effect is in the model but does not vary. One per (term, variable). Not given for a variable without a main effect in the model, where `hierarchy` already speaks; not given when the variable varies (the reverse case, a varying main effect with a parallel product, draws nothing, as since 1.1.0). Proposed wording in Section 14.

### 5.5 Margins per category through varying terms

AMEs, MEMs, predictive margins, conditional effects and their differences, on each category's probability, through the record with the varying columns' threshold-specific coefficients (`te_setup()` with `c(par_keys, vary_keys)`, `R/ordreg_fit.R:438-440`; `ordreg_te_model_gen()`, `R/ordreg_margins.R:158-199`) **[inferred: a varying product's column picks up its coefficients once it is in `vary_keys` (Y0, Part 2); no test covers it today; pipeline 96 references it]**. Stata's `margins` after gologit2 differentiates correctly through varying products and squares (Y0, B2: 50 comparisons within 3.2e-8) **[verified: test]**.

### 5.6 Negative fitted probabilities (decision 10)

The in-sample WARNING `negative_probabilities` is unchanged, code and text (`R/ordreg_fit.R:472-477`). Margin, discrete-change and plot designs are not checked, as today. Y0 found negative fitted probabilities rare with varying terms: none on `sim_ordinal` and `sim_terms_ordinal`, 3 of 300 rows in a harsh subsample (Y0, B3) **[verified: test]**.

### 5.7 Separation, Brant, the constraint test, tests and turning points

- **Separation.** `ordreg_vary_split_check()` and `ordreg_vary_combination()` name the involved predictors through `terms$variable`, which is NA for a product (`R/ordreg_tests.R:260-271`) **[verified: source, Y0]**. They name a varying term's column by its label (`x1 × x2`, `f1: High × x2`, `x1²`). `separation_vary` and `separation_vary_combination` gain a term form whose remedy points to Vary across thresholds (terms) (Section 14).
- **Brant:** unchanged (decision 9): it tests every column of the fully parallel model, products and squares included, and its footnote says it does not depend on Vary (`R/ordreg.b.R:195-200`).
- **The test of the constraints:** unchanged in form; it counts every varying column, products and squares included.
- **Tests of model terms and of each variable:** a varying term's test takes its columns at every threshold, and a variable's test every column containing it at every threshold (the key index at `R/ordreg_fit.R:436` maps a varying key to its threshold columns) **[inferred; pipeline 96 references it]**.
- **Turning points:** not shown in Ordered Regression, as today (`turning_point_not_monotone`).

### 5.8 The R equivalent block (README, "Ordered regression in R")

The generalized block (`r-equivalent-ordreg`, README lines 1317-1654) fits `x2` varying with `clm(..., nominal = ~ x2)` and writes out the scores and margins (README line 1302) **[verified: source]**. The terms block (`r-equivalent-ordreg-terms`, lines 1658-1719) gains an example with `x1:x2` varying and `x1`, `x2` parallel: `clm()` with `nominal = ~ x1:x2` if `clm()` accepts a product there **[inferred; Y4 checks]**, otherwise the model's likelihood by hand, as the block already writes its scores; the AME of `x1` on each category by the chain rule, with the delta method. The test (`test-ordreg-r-equivalent.R`) compares it with the analysis for both links, every SE type and with weights.

---

## 6. Item 3: the score test for zero inflation (Negative Binomial Regression)

As the owner settled it (S0-1 to S0-8, S0-e; decision 17). The derivation is S0's (S0 report, Section 1.1), verified there against an independent Python reference and zinbscore **[verified: test, in S0]**.

### 6.1 The option and its place

| Option | Type | Default | Notes |
|---|---|---|---|
| `ziScore` | Bool | false | Title "Score test for zero inflation" (S0-3). `nbreg.a.yaml` only. R description: "`TRUE` or `FALSE` (default), the score test of this model against a zero-inflated model whose probability of an excess zero depends on the inflation predictors, with or without `zeroInflated`" |

A CheckBox in the Zero Inflation section, after Inflation table (`ziTable`), with no `enable:` rule: the test runs whether or not Zero-inflated model is checked (S0-3). The inflation boxes and the inflation Model Builder serve as its candidates and stay enabled (decision 17; Section 4.2).

### 6.2 The table (`nbreg.r.yaml`)

`ziScore`, title **"Score Test for Zero Inflation"**, `visible: (ziScore)`. Columns: `term` (text, no title), `z` (number), `chi2` (title χ², number), `df` (integer), `p` (number, `zto,pvalue`). No F column, no bootstrap p-value (S0-6); the one-step estimates and SEs are not shown (S0-e). `clearWith`: every option of the NB2 fit and the inflation design (`dep`, `covs`, `factors`, `modelTerms`, `transforms`, `exposure`, `offset`, `seType`, `cluster`, `weights`, `zeroInflated`, `inflCovs`, `inflFactors`, `inflModelTerms`) and `ziScore`.

**Rows** (S0-e), built in `.init()` from the inflation design's labels (names and levels only):
1. **"All inflation predictors":** χ², df and p of the joint test. With no candidates, df = 1 and χ² = z², the intercept's test alone (S0, Section 3.3).
2. **"Intercept":** z and p, with a footnote when z < 0 (Section 6.8).
3. **Each term of the inflation model,** in its order:
   - a term with one column (a covariate, a transformed covariate, a covariate × covariate product, a square): one row, its label, z and p;
   - a term with two or more columns (a factor, a factor × covariate or factor × factor product): a joint row with the term's label (χ², df, p), then one row per column (z, p) (D-7).

### 6.3 The statistics (S0, Section 1.1)

For row $i$ of the test's rows, with the chosen baseline (Section 6.4): $f_{0i} = f(0; \hat\mu_i, \hat\theta)$, $s_i = 1\{y_i = 0\}/f_{0i} - 1$ (the score at $g = 0$ of the identity-link inflated model, an interior point, so the test is two-sided), and $z_i$ the candidate row, a leading 1 and the inflation design's identified columns.
- $U = \sum_i z_i s_i$; every information block expected: $I_{gg} = \sum_i \frac{1 - f_{0i}}{f_{0i}} z_i z_i'$, $I_{g\theta} = \sum_i z_i\,(\partial \log f_{0i}/\partial(b, \theta))'$, and $I_{\theta\theta}$ the baseline's expected information (S0's NB2 and NB1 blocks, with $E[S_2]$ summed over $y = 0..Y$, $Y$ extended until the upper tail is below $10^{-17}$, and the large-$\mu$ limit $m^2\psi'(m) - m$ where the grid would be impractical; $(1 - f_0)/f_0$ as `expm1(-log f0)`, `log1p` throughout; S0, Section 3.3).
- $V = I_{gg} - I_{g\theta} I_{\theta\theta}^{-1} I_{\theta g}$; **the joint statistic** $\text{LM} = U'V^{-1}U \sim \chi^2(q)$, $q$ the number of candidate columns, the intercept included.
- **The intercept:** $z_{\text{int}} = U_1/\sqrt{V_{11}}$, the score statistic for the constant alone.
- **Each column:** the one-step $\tilde g = V^{-1}U$, $\text{se} = \sqrt{\text{diag}(V^{-1})}$, $z = \tilde g/\text{se}$, each conditional on the other candidates.
- **Each term with columns $S$** (S0-7): $W_S = \tilde g_S' [(V^{-1})_{SS}]^{-1} \tilde g_S \sim \chi^2(|S|)$. A one-column term's $W$ is its $z^2$ (S0, S0-j), so it shows $z$ only.
- **The candidates** are the inflation design as built (decision 17): the engine's second call with `inflModelTerms` and the transformations, on the test's rows, its collinear columns dropped by `collinear_columns()` with `collinear_omitted` (S0, Section 3.3). A product without its components is allowed, with `hierarchy` (S0-7).
- **What it reads:** $y$, the rows, $\hat\mu_i$ with the exposure, the dispersion and $X$ (through $I_{\theta\theta}$ and $I_{g\theta}$). Not the fit's variance, SE type or Hessian (S0, Section 1.1). It therefore runs inside the estimator, where $y$, $X$ and the rows are at hand (S0, Section 2).

**Where the code goes:** a new file `R/countreg_ziscore.R`, plain functions with no jmvcore (hard rule 6): the NB1 fit, the expected information, the statistics and the guard's statistics. They return codes and numbers; the layer writes the text. They are called from `countreg_fit()`'s NB2 path (Zero-inflated model off) and from `countreg_zi_fit()` (on).

### 6.4 The baseline (S0-2)

- **NB2** is this analysis's model. **NB1** ($\text{Var} = (1 + \delta)\mu$; COUNT_SPEC Section 1, "Negative binomial 1") is fitted internally, for the test only, by Newton steps with its analytic derivatives, starting from the Poisson fit, under CONVENTIONS 3's convergence rule.
- The test uses **the baseline with the larger log likelihood** (NB2 on a tie). A footnote names it and gives both log likelihoods; NB1's estimates are never shown (S0-2; CD1 otherwise unchanged).
- **NB1 unavailable** (not converged, or its $\log f_0$ below −709 in some row, where $f_0$ underflows: S0, Section 3.3): the test uses NB2, with the footnote `ziscore_nb1_unavailable` (standing rule 9: an auxiliary fit's failure blanks only its own part).
- **The chosen baseline at its dispersion boundary** (NB2's $\alpha \to 0$, CD9; or NB1's $\delta \to 0$): the test is not shown, with the INFO `ziscore_boundary` (S0, Section 3.3: degenerate there).

### 6.5 The rows (S0-3)

- **Zero-inflated model off.** The NB2 tables keep their rows. The test's rows are theirs less any row with a candidate missing. When they are the same rows, the test uses the analysis's own NB2 fit (equal to an independent fit within 9.4e-12: S0, Section 2) **[verified: test, in S0]**. Otherwise the test refits NB2 (and NB1) on its rows, for the test only, and the footnote `ziscore_rows` gives its N and the tables' N. Turning the test on never changes the NB2 tables.
- **Zero-inflated model on.** The zero-inflated analysis's rows, which already require every inflation variable to be observed and leave out the rows of an all-zero inflation level (ZD7), and its fit without inflation (`plain`, `R/countreg_zi.R:652-660`) **[verified: source]**; no refit. A rejection of the zero-inflated model rejects the analysis as today, the test with it (D-8).
- **A degenerate inflation level, Zero-inflated model off:** a level of an inflation factor whose rows are all 0, or all positive, among the test's rows. The test is finite and flags it (S0, Section 3.3, case 4: z 3.29 and −3.10). The INFO `ziscore_level_degenerate` says that the zero-inflated model would leave out (all 0) or reject (all positive) that level (S0, Section 3.3), so the screen does not send a student to a model that will be refused.

### 6.6 When the test is hidden (S0-5)

With probability weights, or with robust or clustered SEs, the table is not shown, and an INFO says why (`ziscore_weights`, `ziscore_se`; S0-d's sentences), given only with the checkbox on. A table with no rows can carry no footnote, so the reason goes in a Notice (CONVENTIONS 5), as the analyses' other hidden tables do (`layer_empty_table()`, `R/countreg_layer.R:566-572`) **[verified: source]**.

### 6.7 The guard (S0-h, S0-1; decision 12)

When the guard fires, the table shows every statistic and **no p-values**, with the footnote `ziscore_guard`. Its statistic and threshold come from Y3c's Monte Carlo (Section 7.4), under the criterion fixed there before the run. The candidate statistics, computed on the test's rows under the chosen baseline (S0 carried item 1):
- the observed zeros $n_0 = \#\{y_i = 0\}$;
- the expected zeros under the baseline, $E_0 = \sum_i f_{0i}$;
- the largest leverage, $h_{\max} = \max_i h_i$, $h_i = \frac{1 - f_{0i}}{f_{0i}}\, z_i' I_{gg}^{-1} z_i$ (S0, Section 3.3);
- the effective number of rows, $n_{\text{eff}} = (\sum_i h_i)^2 / \sum_i h_i^2$.

**No release without a guard** (S0-1). If no guard passes the criterion, Y3c stops with DECISION NEEDED.

### 6.8 Footnotes (S0 carried item 4; Y0, C5)

At most two always, the others only when they apply. Proposed wordings are in Section 14, for the owner at Stop 1.

| Code | When | Content |
|---|---|---|
| `ziscore_test` | always | What the test is (S0's footnotes 1 and 2 merged): a score test against a zero-inflated negative binomial model whose probability of an excess zero depends on the inflation predictors; only this model is fitted; a significant result means the zeros are not where this model puts them, not that some rows are always 0; each z is conditional on the other predictors |
| `ziscore_baseline` | always | the baseline used, with both log likelihoods (S0-2) |
| `ziscore_multiple` | two or more candidate columns, the intercept not counted | some predictors are flagged by chance |
| `ziscore_negative_intercept` | $z_{\text{int}} < 0$ | the model predicts more zeros than observed; a flag then more likely reflects the dispersion or the count equation |
| `ziscore_guard` | the guard fires | no p-values, and why |
| `ziscore_rows` | the test's rows differ from the tables' (Section 6.5) | the test's N and the tables' N |
| `ziscore_nb1_unavailable` | NB1 unavailable (Section 6.4) | the test uses NB2 |

INFO Notices: `ziscore_weights`, `ziscore_se` (Section 6.6), `ziscore_boundary` (6.4), `ziscore_level_degenerate` (6.5).

### 6.9 `inflation_ignored` in Negative Binomial Regression

The inflation boxes are now used when either checkbox is on, so the INFO fires only with **both** off. Its text, "The inflation covariates and factors ({}) are used only when Zero-inflated model is checked, so they were ignored." (`R/countreg_layer.R:719-720`), is then incomplete in Negative Binomial Regression. Rewording it changes an existing output with the score test off. **Settled at Stop 1 (D-9 accepted): it is reworded there, W30, as the stated exception E3** (Section 3.5). Poisson Regression's text is unchanged.

### 6.10 The README example (S0 carried item 3; S0, Section 3.4)

`late_payments_zi` in the bundled `sim_count`; count equation x1, x2, f1; exposure `months_observed`; candidates x1, x2, f1 and w (`cluster_id`, an identifier, left out). S0's values (NB2 chosen): joint χ²(6) = 13.10, p = 0.042; z(Intercept) 2.22; x2 flagged (z 2.42, p = 0.015); x1 0.78, w −0.19; f1 χ²(2) = 0.20, p = 0.91; on `late_payments`, nothing flagged (χ²(6) = 2.09, p = 0.91). Y3c recomputes them with the module. The README says:
- the screen misses High income, a true inflation variable in the design, so **a variable not flagged may still affect the probability of an excess zero**;
- the joint p of 0.042 is **borderline**, not a firm result;
- **the clustering caveat** if Section 7.4's clustering cells fail the size bounds (S0 carried item 2): `sim_count` has a cluster effect, and the test assumes independent rows. The caveat's wording is written in Y7 from Y3c's result, for the owner.

S0's README bullets (S0 report, Section 5) are the starting text, with S0's coverage figures replaced by this release's.

### 6.11 The R equivalent block and the Stata equivalence

- **A new README block,** `r-equivalent-countzi-score`, after the zero-inflated blocks: base R only (about 80 lines; S0, Section 4): the NB2 fit by the README's own Newton loop, the NB1 fit, the expected information on the tail-mass grid, LM, the intercept's z, the one-step z and a factor's joint χ². Its test runs it on the README example and on an NB1-chosen case, against the analysis's table, under the decision rule.
- **The Stata equivalence table** (README): Stata has no official command. The user-written `zinbscore` computes the same test; because it fits `nbreg` at Stata's default tolerances, it agrees with the module to about 5 significant digits (S0: LM within 1.1e-5 relative). Module messages never name it (CONVENTIONS 5).

---

## 7. Validation

**The decision rule** is CONVENTIONS 7's, unchanged: $10^{-6}$ relative, with the absolute fallback ($10^{-8}$, or $10^{-10}$ for p-values) when the reference is below $10^{-6}$; covariances on the correlation scale. New references are immutable once written and are recorded in `validation/reference/SHA256SUMS` in the commit that adds them (hard rule 1). Every pipeline follows the phase template's Stage A, into a scratch folder named by `RAIDERMETRICS_REF_DIR`, then Stage B. New pipelines are numbered from 95 (CLAUDE.md, "Version 1.3.0").

### 7.1 Pipelines

| No. | Pipeline | Stata | Independent R | Compare |
|---|---|---|---|---|
| 95 | **Inflation-equation terms and E1** | `95_stata_zi_infl_terms.do`: `zip` and `zinb` at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`, as 81; `inflate()` with `c.x1#c.x2`, `i.f1#c.x2`, `i.f1#i.f2`, `c.x#c.x`, the generated `ln` and `asinh` columns (E1: the same generated column in both equations), different terms in each equation, and an inflation-only variable; the margins on $E(y)$ in Mata from the analytic derivatives (`terms_stata_mi.do`'s pattern, Section 7.2), with `margins`' own posted as `x_` cross-checks for factor-variable terms; the tests (`tterm`, `tvar`) in both equations, LR by constraints under oim, Wald otherwise, E2's inflation-only row and E4's inflation main-effect term tests included | `95b_r_zi_infl_terms.R`, by hand with `zi_r_lib.R` and `terms_r_lib.R` | `95c_compare_zi_infl_terms.R` |
| 96 | **Varying terms** | `96_stata_ordreg_vary_terms.do`: script 22's `ordgen` `ml` programs (`lf2`), the varying columns products and squares: a product varying with its components parallel (Y0's G1), the components varying with the product parallel (G2), all three (G3), a factor × covariate product varying (G4b), a square (G5); logit and probit; the margins on each category in Mata (`terms_stata_mi.do`'s generalized ordered margins); the test of the constraints; the term and variable tests; gologit2 3.2.8 and `margins` posted as `x_` cross-checks, recorded, not judged, with factor products spelled out by level (decision 10; Y0, B1: G4 against G4b) | `96b_r_ordreg_vary_terms.R`, by hand as 77b | `96c_compare_ordreg_vary_terms.R` |
| 97 | **The score test** | `97_stata_zi_score.do`: `nbreg` (NB2) and `nbreg, dispersion(constant)` (NB1) at tight tolerances, polished by Newton steps with script 45a's `cntml` evaluator (rule 5 from 1.1.0); the test in Mata from S0's derivation (both baselines, the tail-mass grid, the large-$\mu$ limit, the per-term statistics, the guard's statistics); zinbscore 1.0.2 from the tools folder, its SHA-256 checked (`validation/stata_ado_lib.do`), posted as `x_` cross-checks; and the Mata computation evaluated at zinbscore's own `nbreg` estimates, S0's exact check | `97b_r_zi_score.R`, base R from S0's derivation, written independently of the module | `97c_compare_zi_score.R` |
| 97a | **Data for 97** | | `97a_simulate_zi_score.R` (D-12): NB2 and NB1 draws (S0's designs A to G in kind), few zeros, large means, an exposure, a candidate with missing values, a degenerate level, a factor candidate, terms as candidates (a product, a square, a factor × covariate, a transformed covariate) and a collinear candidate; `.csv` and `.dta`, committed (hard rule 4) | |
| 98 | **The guard's Monte Carlo** (Section 7.4) | | `98_mc_zi_score_guard.R` (`mc_run()`) | in the script |
| 99 | **Coverage, items 1 and 2** (Section 7.5) | | `99_coverage_mc_extensions.R` (`mc_run()`) | in the script |

**The data of 95 and 96:** 74a's `sim_terms_zi` (with `income` for the log and `wealth` for the IHS, as pipeline 85 uses them) and `sim_count`; 74a's `sim_terms_ordinal` and `sim_ordinal`, with Y0's 300-row subsample (B3, H1) for the negative-probability count. No new data for items 1 and 2. 97 also runs the README example on `sim_count` (Section 6.10).

**Each pipeline references, for every SE type (oim, robust, cluster, pw_robust, pw_cluster) where the analysis offers it:** coefficients and SEs; fit statistics; AME, MEM and predictive margins; conditional effects and their differences where the case has a product; the tests; and Section 8.3's edge rows that have a numeric result. 95 adds the probit link on its main case under oim (the link enters the slope only through $f(\zeta)$).

**zinbscore's cross-check** (decision 13; D-10). zinbscore 1.0.2 goes into `tools\stata_ado` in Y2, from `jamovi_dev\handoff\zinb_score_test\stata\`, with its SHA-256 values recorded beside gologit2's (ORDINAL_SPEC, "Installing the commands on a new machine"; DIAGNOSTICS_SPEC Section 10.0) and checked by do-file 97 before it runs. Read in Y1 (Part 0) **[verified: test]**:

| File | Size (bytes) | SHA-256 |
|---|---|---|
| `zinbscore.ado` (first line `*! zinbscore 1.0.2  18nov2026`) | 17,551 | `31523ea494641a14a45314d2a82900ac2973e86dbc3a22b328683a7195970071` |
| `zinbscore.sthlp` | 3,999 | `fda3707e0ec205c6d51fa4714001289fd002ec6fd0057e69e45ec748a4f5d0af` |

Nothing was copied in Y1. *Note (Y2, 2026-11-27):* copied in Y2 into `tools\stata_ado\z\`, both hashes confirmed before and after the copy; the ado-file's hash is recorded in do-file 97 and checked there by `stata_ado_lib.do`'s `rm_check_ado`, as tobcm's and xtserial's are in 88 and 90 (Section 16.1). **Its comparison class:** zinbscore fits `nbreg` at Stata's default tolerances, so its statistics differ from the reference's by up to about $10^{-5}$ relative (S0: LM within 1.1e-5 relative, 72 of 660 values outside the decision rule, all from its fit). The cross-check is reported, not judged under the decision rule: it is recorded as agreeing when every statistic is within $10^{-4}$ relative of the reference (D-10). Evaluated at zinbscore's own `nbreg` estimates, the do-file's Mata must reproduce zinbscore under the decision rule (S0: within 1.5e-11) **[verified: test, in S0]**.

### 7.2 Item 1's transformed columns

**Stata's `margins` is wrong for a generated variable in `inflate()`:** for `x2` entering `inflate()` only as `ash_x2`, it gives 0 on `pr` against finite differences of 0.0702 and 0.0589, and is 18% and 47% off on `n` and `pr(0)` (Y0, A2) **[verified: test]**. So, as for the count equation since 1.1.0 (pipeline 85), do-file 95 computes every margin of a transformed covariate in Mata, from the chain rule through both equations, and posts `margins`' own results only for factor-variable terms, as cross-checks. Factor-variable terms in `inflate()` agree with finite differences within 9e-8 relative (Y0, A2: 60 comparisons) **[verified: test]**; the reference still comes from Mata, since `margins`' numerical `dydx()` is about $10^{-8}$ off (INTERACTIONS_SPEC Section 9.5, X1-F).

### 7.3 Rerunning the pipelines

Each new pipeline's "Rerunning the pipeline" subsection is written at Y7, with its comparison classes taken from a trial rerun into a scratch folder (rule 10 from 1.1.0). The expected classes: byte identity for the R references, the compare outputs and the Monte Carlo indicator files; the `.dta` files equal in value (timestamp and padding aside); the logs equal but for their path, time and output-folder lines (INTERACTIONS_SPEC Section 9.6, with G2).

#### Rerunning the pipeline: 97a, 95, 96, 97, 98 and 99 (written at Y7, 2026-11-29)

For the 1.3.0 gate, which reruns every pipeline (decision 15; Section 11). The committed outputs were written at Stage B of Y2 (97a, 95, 96, 97, on 2026-11-27), in Y3a (99, item 1), Y3b (99, item 2) and Y3c (98, the rerun of 2026-11-28 with the columns file's form). The classes below come from trial reruns (rule 10 from 1.1.0), not from reading the scripts.

**The trial reruns:**

| Pipeline | Trial | What it showed |
|---|---|---|
| 97a, 95, 96, 97 (each do-file, R reference and comparison) | Y2's second Stage A run, into its own scratch folder (Section 16.1, "Rerun classes") | the R references, 97a's CSV and every comparison CSV byte-identical; every `.dta` equal in value; each log differing in exactly 9 lines. At Stage B every R reference, comparison CSV and 97a's CSV was byte-identical to Stage A's |
| 98 | Y3c's second full run (10:45 to 10:56 AM on 2026-11-28, 16 workers), and its 3-worker run of cells 1, 16 and 22 | the indicator and guards files byte-identical to the first run's, and the columns summary equal to the one computed from the first run's per-replication file in all 115 rows; at 3 workers, the same indicator and column rows |
| 99, item 1 | Y3b's 4-replication run of the restructured script against `d80d3df`'s script, and Y6's trace of one replication per design (Section 16.7) | indicator, summary and failure files byte-identical; each design's fits identical under Y6's code |
| 99, item 2 | Y3b's run at 3 workers against the committed run at 16 | byte-identical files |

The code has changed since the committed runs of 98 and 99, in Y4 (`R/countreg_zi.R`, defect 1, an intercept-only inflation equation with Tests of Model Terms; neither script reaches it) and in Y6 (`R/countreg_ziscore.R`, a branch reached only by a thrown failure; Section 16.7's invariance). So byte identity is expected for both; neither has been rerun in full on the release code, and the gate's run is the check. The committed runs of 98 and 99 used 16 workers; a gate runs them at the default (8 workers, `RAIDERMETRICS_MC_WORKERS` unset, as the 1.2.0 gate's tooling requires), on which their files do not depend (CLAUDE.md, "Monte Carlo in parallel").

**What each output must meet** (the committed copies are in `validation/data/`, `validation/reference/` and `validation/output/`):

| Script | Output | Class | Why |
|---|---|---|---|
| 97a | `sim_zi_score.csv` | byte identity | Deterministic: `set.seed(97100001)` |
| 97a | `sim_zi_score.dta` | every value, label and format equal; the header's timestamp differs | `haven::write_dta()` stamps the time of writing (as 74a's and 87a's) |
| 95, 96, 97 | `stata_zi_infl_terms.dta`, `stata_ordreg_vary_terms.dta`, `stata_zi_score.dta` | every value, label and format equal; the header's timestamp differs | CONVENTIONS 7, item 2 |
| 95, 96, 97 | `95_stata_zi_infl_terms.log`, `96_stata_ordreg_vary_terms.log`, `97_stata_zi_score.log` | every line equal but nine, of 1.1.0's G2 kinds: the log's path (twice), "opened on", "closed on", the "run" line, `Done`, and the lines that name the output folder (`reference folder …`, the `saved` line and the `wrote` line, its row count equal). 96 and 97 also print the ado path (`which gologit2`, `which zinbscore`), equal when the ado folder is the same | the `log using` logs' path, time and save lines; a rerun's `RAIDERMETRICS_REF_DIR` names a scratch folder |
| 95b, 96b, 97b | `r_zi_infl_terms.rds`, `r_ordreg_vary_terms.rds`, `r_zi_score.rds` | byte identity, and the SHA-256 of `validation/reference/SHA256SUMS` | Deterministic: analytic derivatives and fixed starts |
| 95c, 96c, 97c | `95c_compare_zi_infl_terms.csv`, `96c_compare_ordreg_vary_terms.csv`, `97c_compare_zi_score.csv`, `97c_zinbscore.csv` | byte identity | Computed from the references alone |
| 98 | `98_mc_zi_score_guard_indicators.csv`, `_guards.csv`, `_columns.csv` | byte identity | Deterministic: each replication's seed (`98000000 + 10000 k + r`), `mc_run()`'s ordered results |
| 99 | `99_coverage_mc_zi_indicators.csv`, `_summary.csv`, `_failures.csv`; `99_coverage_mc_ord_indicators.csv`, `_summary.csv`, `_failures.csv` | byte identity (both failure files hold the header only) | Deterministic: the seeds `99100000 + 1000 (k − 1) + r` and `99106000 + r`, `mc_run()`'s ordered results |

**What each script must report:** 95c 31,145 values, 96c 47,566 and 97c 406, each with 0 failures and its "unavailable" tests agreeing on both sides (95: one, ZINB under oim, `infl_fxf`'s inflation term x2; C-1); 97c S0's exact check, 36 values passing, and zinbscore's agreement, 54 values within D-10's $10^{-4}$, with case big's r(498) as a reported return code; 98 the chosen guard `n0 < 10` and "README clustering caveat: NEEDED" (cell 22's size 0.0775); 99 77,000 indicators for item 1 and 17,000 for item 2, 0 disagreeing, 0 failed fits. Every R script's stderr is empty, and no do-file's log has an `r(###);` error line (the committed logs have none; their only `r(###)` text is in echoed comments: one in 95's log, three in 97's).

**The order:** in a thirteenth gate group, `ext`, in its own new folder named by `RAIDERMETRICS_REF_DIR`: 74a (do-files 95 and 96 and scripts 95b and 96b read 74a's `sim_terms_zi.dta` and `sim_terms_ordinal.dta` from that folder when the variable is set), 97a, then 95, 95b, 95c, 96, 96b, 96c, 97, 97b, 97c, then 98 and 99. Do-files 96 and 97 read gologit2 and zinbscore from the ado folder and stop unless their SHA-256 are the recorded ones. 74a's outputs in this group meet 74a's classes (INTERACTIONS_SPEC Section 9.6).

**Run times** (measured): 97a 0.4 s; 95 Stata 166.8 s, R 60.9 s, compare 4.0 s; 96 58.6 s, 57.5 s and 7.7 s; 97 26.4 s, 4.0 s and 0.5 s (Stage B, Section 16.1); 98 675 s (16 workers, the committed run); 99 item 1 6,445.6 s and item 2 48.3 s (16 workers). About 2.2 h for the group, almost all of it 99. The times at 8 workers have not been measured; with 16 workers sharing the 8 performance cores (CLAUDE.md, rule 16 from 1.1.0, the owner's note), 8 workers are expected to take about as long **[inferred]**.

*Note (release step 3, 2026-12-01; the owner's L7):* in the gate's run 1, at 8 workers and beside the other lanes, 98 took 17.8 min and 99 155.6 min (Section 16.9), against 11.3 and about 108 min at 16 workers in their committed runs. These are still not times alone: the four other lanes ran beside them throughout. Every output of both was byte-identical.

### 7.4 The guard's Monte Carlo (Y3c; decision 12; S0 carried item 1)

`validation/98_mc_zi_score_guard.R`, through `mc_run()` (`validation/mc_parallel.R`; seed `function(r) <base> + r`; pinned), with the module's own code (`R/countreg_ziscore.R`). **Fixed here, before any run** (decision 12):

**The cells** (Y0's C1 design; each factor varied separately around a base cell):

| Series | Cells | Values |
|---|---|---|
| Base | 1 | NB2, n = 1,000, mean about 2.5, α = 0.8, five candidate columns (two normal covariates, a binary covariate, a three-level factor) |
| Mean | 3 | about 0.5, 8 and 18, at α = 0.8 |
| Dispersion | 3 | α = 0.1, 0.4 and 2, at mean 2.5 |
| n | 4 | 150, 300, 500 and 2,000 |
| Candidates | 4 | 1, 3, 6 and 10 columns, a binary covariate and a factor among them |
| Zeros at a fixed mean and dispersion | 4 | mean 8, α = 0.1 ($\Pr(y = 0) \approx 0.01$), n = 300, 1,000, 3,000 and 8,000 (about 3 to 80 zeros) |
| NB1 data | 2 | $\delta$ = 0.5 and 2, mean 2.5, n = 1,000 (the larger-likelihood rule exercised) |
| Clustering (C2) | 2 | script 44's `sim_count` process (40 clusters, cluster factor $\exp(0.3 a_g - 0.045)$, exposure 6 to 36), with and without the cluster factor; candidates x1, x2, f1 and w; the outcome without inflation (`late_payments`'s process) |
| **Total** | **23** | **2,000 replications each: 46,000** |

Every cell draws its outcome **without inflation** (the null), so a rejection at 5% is a size error.

**The guard statistics and thresholds compared** (every one computed on every replication, from the same fits): $n_0 \in \{10, 20, 30, 40, 50, 60, 80, 100\}$ (the guard fires below the threshold); $E_0$ on the same grid; $h_{\max} \in \{0.3, 0.5, 0.7, 0.9\}$ (fires above); $n_{\text{eff}} \in \{10, 20, 30, 50, 80, 100\}$ (fires below); and each pair of an $n_0$ and an $h_{\max}$ threshold (fires when either does): 58 candidate guards.

**The acceptance criterion** (decision 12, with D-5's reading):
1. **Size** is the rejection rate at the 5% level of the joint χ² test, among the replications the guard lets through.
2. A guard **passes** when, in every **decisive cell**, its size lies within **0.03 to 0.07**. A decisive cell is a cell other than the two clustering cells in which the guard lets through at least 1,000 of the 2,000 replications (Monte Carlo SE of a size of 0.05 then at most 0.007). In a cell where it lets through fewer, the size is reported with its Wilson 95% interval and the share blanked, and does not decide (D-5).
3. **Among the guards that pass,** the one that blanks the fewest replications over the **sim_count-like cells** is chosen: the cells at the base cell's mean and dispersion (the base cell, the n series and the candidates series) and the two clustering cells (D-5). Ties go to the simpler statistic ($n_0$, then $E_0$, $h_{\max}$, $n_{\text{eff}}$, the pairs), then to the guard that fires less often.
4. **The clustering cells** are reported (size with and without the guard) and decide only the README's clustering caveat (Section 6.10; S0 carried item 2): a size outside 0.03 to 0.07 in the cell with the cluster factor draws the caveat.
5. **If no guard passes,** Y3c stops with DECISION NEEDED: there is no release without a guard (S0-1).
6. **A failed decisive cell is reported with its distance** (the owner, Stop 1, D-5): for each decisive cell outside 0.03 to 0.07, Y3c's report gives how far its size lies from the nearer bound, in Monte Carlo standard errors ($\sqrt{p(1-p)/n_{\text{let through}}}$ at the cell's size). Across 23 cells a correct guard falls outside the bounds somewhere about 9% of the time by noise alone ($1 - 0.996^{23}$).

**Reported, not deciding:** each candidate column's z rejection rate; the baseline chosen (NB2 or NB1) per cell; the distribution of $n_0$, $E_0$, $h_{\max}$ and $n_{\text{eff}}$ per cell; failed fits. The indicator file must be byte-identical whatever the number of workers (CLAUDE.md, "Monte Carlo in parallel").

**Timing first (rule 16):** Y3c times one replication of the slowest cell (the zeros series at n = 8,000, and the 10-candidate cell) with the module's code, and projects the run before launching it. Y0's projection with S0's prototype: 0.12 to 0.23 s per replication, so 46,000 replications are at most about 10,600 CPU-s, about 11 min on 16 workers (Y0, C1) **[verified: test, the prototype]**; the module's code may be slower **[inferred]**.

### 7.5 The coverage Monte Carlo (Y3a, Y3b)

`validation/99_coverage_mc_extensions.R`, 500 replications per design through `mc_run()`, as pipeline 86 (INTERACTIONS_SPEC Section 9.4):
- **item 1:** ZIP and ZINB, each with an inflation product (Y0's D2, moderate), an inflation square (D1, moderate) and an IHS covariate in both equations (E1): **6 designs**; the indicators are the 95% intervals of the AMEs of x1 and x2 on $E(y)$ and of the conditional effects of x1 at x2 = −1 and 1, against the true values from the data-generating process on each replication's rows (Y0's convention, A4);
- **item 2:** the generalized ordered logit with x1 × x2 varying and x1, x2 parallel (Y0's G1): **1 design**; the intervals of the AME of x1 on each category;
- SE types oim and robust in each design;
- **pass condition** (CONVENTIONS 7): the package and the script's own R reference agree on every indicator; nominal coverage is reported, not required. The indicator file must be byte-identical whatever the number of workers.

**Projection (rule 16):** Y0's simulation took 0.36 s per replication of two ZINB fits at n = 2,000 with its prototype (Y0, A4); the module's fit adds the ridge and separation searches **[inferred: slower]**. About 7,000 replications at 0.5 to 2 s each is 1 to 4 CPU-h, 5 to 15 min on 16 workers. Each phase times one replication of its slowest design before launching.

### 7.6 The invariance check in Y3a, Y3b and Y3c (standing rules 8 and 12)

Before each Y3 phase changes code, and on each of its commits: script 74c and script 27 rerun into scratch folders (byte identity), the phase's targeted test files (each alone with `test-ascii.R`, 0 warnings: rule 11 from 1.1.0), and, on the phase's last commit, the full suite once. Every difference must be one of Section 3.4's; Y3a, which brings E1 and E2, lists each one it meets against that list. A new headless test, `test-legacy-1-2.R` (Section 8.1), runs every syntax round-trip setting of 1.0.0 to 1.2.0 in 1.3.0 and in `release-1.2.1`'s own package, as `test-legacy-1-1.R` does for 1.1.0, and requires identical tables.

*Standing check (the owner, 2026-11-27, after Y3b):* every phase that changes `R/` runs every tracer's step-finding as part of its invariance checks: each step pattern of every validation script that traces the module's internals (today `74_capture_design.R` and `74b_compare_design.R`, five patterns each), counted on the phase's tree with the script's own `find_steps()`, must find exactly one step, and every function they trace must exist. Y3a's `countreg_zi_designs()` had left `countreg_zi_fit()`'s pattern with none, unnoticed until Y3b (Section 16.3).

### 7.7 Measured times and projections (rule 16)

| Script | Measured basis | Projection |
|---|---|---|
| 95 | Pipeline 81 at Stage B: Stata 391.1 s, R 269.9 s, compare 34.9 s (INTERACTIONS_SPEC Section 9.5); Y0's zero-inflated do-file, 20 fits with terms in `inflate()`: 26.7 s (Y0, A1) | 10 to 15 min |
| 96 | Pipeline 77 at Stage B: 1,358.2 s, 807.3 s and 138.7 s; Y0's gologit2 do-file: 11.2 s (Y0, B1) | 15 to 30 min |
| 97a, 97 | S0's Stata runs: 10 to 13 s each; one test in R about 0.1 s on 2,000 rows (S0, Section 3.3) | 5 to 10 min |
| 98 | Section 7.4 | 12 to 30 min |
| 99 | Section 7.5 | 10 to 30 min |
| The new tests | the parity tests of 77 and 81 (`test-ordreg-terms.R`, `test-countreg-zi-terms.R`) | 2 to 5 min more in `test_local()` with 16 workers |

Together about 1 to 2 h of scripts, which the gate adds (Section 11).

---

## 8. Tests

### 8.1 New and changed test files

| File | What it tests |
|---|---|
| `test-countreg-zi-infl-terms.R` (new) | Parity with pipeline 95, both models, every SE type and weights; E1's cases; E2's rows and footnotes; the split check on term columns; the inflation-equation forms of `hierarchy`, `cell_empty` and `term_variable_missing`; `turning_point_inflation` |
| `test-countreg-zi-infl-layer.R` (new) | The headless layer of Poisson and Negative Binomial Regression with `inflModelTerms`: the coefficient rows built in `.init()` on zero rows, labels and keys, the Equation column of Tests of Model Terms, `clearWith`, and incomplete option states (rule 8 from 1.1.0): a stale term, an empty list, null, the inflation boxes with Zero-inflated model off |
| `test-ordreg-vary-terms.R` (new) | Parity with pipeline 96; `vary_component_parallel`; `vary_term_not_in_model`, `vary_term_main` and the reworded `vary_term`; the term forms of the separation messages; `negative_probabilities` unchanged; `vary` alone unchanged |
| `test-nbreg-ziscore.R` (new) | Parity with pipeline 97 (both baselines, the rows rule with Zero-inflated model off and on, terms as candidates); the footnotes and when each appears; the guard; the hidden cases and their Notices; the layer's table |
| `test-nbreg-ziscore-edge.R` (new) | S0's edge cases (S0, Section 3.3): no candidates, collinear candidates, a degenerate level, $f_0$ near 1, very large means (NB1's underflow), the boundary, a failed NB1 fit |
| `test-legacy-1-2.R` (new) | Section 7.6: 1.2.1's settings give 1.2.1's tables in 1.3.0, the new results hidden |
| `test-countreg-zi-r-equivalent.R` (changed) | E1's README block (E1-2) and the new inflation-product example (Section 4.9); the score test's block (Section 6.11) |
| `test-ordreg-r-equivalent.R` (changed) | The varying-product example (Section 5.8) |
| `test-terms-transform.R` (changed) | E2-1 and E4-2: the row of `x2` in Tests of Each Variable, and the inflation rows of Tests of Model Terms, dropped before the comparison with pipeline 85 |
| `test-countreg-zi-terms.R` (changed) | E4-1: the inflation rows of Tests of Model Terms dropped before the comparison with pipeline 81 |
| `test-countreg-zi-headless.R` (changed) | E3-1: `inflation_ignored`'s expected text in Negative Binomial Regression |
| `test-init-zero-rows.R` (changed) | `.init()` with inflation terms and with `varyTerms`, on zero rows |
| `helper-syntax-roundtrip.R` (changed) | Section 8.2 |
| Every file holding a copy of a changed message | standing rule 3, with the search and its hits in the phase's report |

Each new or changed test file runs alone with `test-ascii.R`, with 0 warnings, before the phase's one full suite (rule 11 from 1.1.0). **No new test may skip:** the known skips stay exactly 8 (standing rule 5).

### 8.2 Syntax round trip (standing rule 10)

A new `syntax_cases_130()`, appended to `syntax_cases()`:
- Poisson Regression, zero-inflated, with `inflModelTerms` holding a product and a square, and `transforms` with an IHS inflation-only covariate;
- Negative Binomial Regression, zero-inflated, the same, with `ziScore = TRUE`;
- Negative Binomial Regression without zero inflation, with `ziScore = TRUE` and a factor candidate;
- Ordered Regression with `varyTerms` holding a product and a square, and `vary` a covariate.

### 8.3 Edge-matrix rows

New rows Y01 to Y20, run by new files in the pattern of `test-edge-terms-*.R` (columns: Poisson and Negative Binomial Regression zero-inflated for Y01 to Y07, Ordered Regression for Y08 to Y12, Negative Binomial Regression for Y13 to Y20), with a fixture `edge_matrix_extensions_expected.csv`:

| Row | Case | Expected |
|---|---|---|
| Y01 | an inflation product whose column separates the zeros from the positive counts | REJECT `inflate_separation_split`, naming the product |
| Y02 | an inflation factor × factor product with an empty cell | WARNING `cell_empty` (inflation form) |
| Y03 | an inflation product without its main effects | WARNING `hierarchy` (inflation form) |
| Y04 | an inflation-only covariate set to log with values at or below 0 | REJECT `log_domain` |
| Y05 | an `inflModelTerms` entry whose variable is not an inflation covariate or factor | INFO `term_variable_missing` (inflation form) |
| Y06 | the square of a 0/1 inflation covariate | WARNING `collinear_omitted` |
| Y07 | inflation terms on data without excess zeros ($\pi \to 0$) | the boundary fit reported (COUNT_SPEC Z1, step 6) |
| Y08 | a varying product whose column alone separates the categories at a threshold | REJECT `separation_vary` (term form) |
| Y09 | a varying product with a parallel component | INFO `vary_component_parallel` |
| Y10 | a `varyTerms` entry not in the model | REJECT `vary_term_not_in_model` (D-6) |
| Y11 | a main effect in `varyTerms` | REJECT `vary_term_main` (D-6) |
| Y12 | varying terms with negative fitted probabilities (Y0's H1 data) | WARNING `negative_probabilities` |
| Y13 | the score test on data with no zeros | the guard: statistics without p-values |
| Y14 | a candidate collinear with the constant | WARNING `collinear_omitted`; the test on the rest |
| Y15 | a degenerate inflation level, Zero-inflated model off | INFO `ziscore_level_degenerate` |
| Y16 | the score test with probability weights | hidden; INFO `ziscore_weights` |
| Y17 | the score test with robust and with clustered SEs | hidden; INFO `ziscore_se` |
| Y18 | NB1 not converged | NB2 used; footnote `ziscore_nb1_unavailable` |
| Y19 | the chosen baseline at its dispersion boundary | hidden; INFO `ziscore_boundary` |
| Y20 | a candidate with missing values | the test on fewer rows, footnote `ziscore_rows`; the NB2 tables unchanged |

*Note (Y6, 2026-11-29):* the rows are run by `test-edge-extensions-zip.R`, `-zinb.R`, `-ordreg.R` and `-nbreg.R` against `tests/testthat/fixtures/edge_matrix_extensions_expected.csv` (48 cells, every one with this table's code). Y07 is built on `y_few`, and Y13 follows the guard settled in Y3c (n0 < 10) with W6's no-zeros form (P3); the constructions are in Section 16.7.

*Note (Y2, 2026-11-27): Y02 in Y3a.* In pipeline 95's edge row y02 (an empty inflation cell, f1 = 3 and f2 = 3), Stata's `margins`, run without `noestimcheck`, marks the AMEs of 2.f1, 3.f1, 2.f2 and 3.f2 estimable (block `est_ame`, reported), though the cell's inflation coefficient is not identified; in pipeline 81's count-equation case t03, `margins` flagged the same kind of margin not estimable. The module's rule blanks them (`effect_not_identified`; `R/countreg_zi.R:793` applies it to the inflation design). So Y3a judges Y02's blanks by the module's rule, not by Stata's flags. **A candidate report to StataCorp** (`margins` after `zip` and `zinb` does not check estimability in the inflation equation), **the owner's to decide;** it is not one of the jamovi upstream reports recorded in REVIEWERS.md (Section 16.1).

### 8.4 The targeted UI items (rule 8 from 1.1.0)

In Y4, before its report, in 2.7.41, one targeted item per new control: the inflation Model Builder (an interaction, a square, a removed variable taking its terms), the Transformations rows of inflation-only covariates, the `varyTerms` supplier and box (filled from Model Terms, kept in step when a term is removed), and the `ziScore` checkbox (on with Zero-inflated model off and on). They become items of Section 9 in Y5.

---

## 9. Click-through items

### 9.1 The items, per item file

Every number checked against an `expected.R` source (an estimator call or a reference); no number is written into an item file (CLAUDE.md, "UI suite").

**`clickthrough_poissonreg.yaml` and `clickthrough_nbreg.yaml`** (the same items in each):
- Y1: an interaction in the inflation Model Builder; the inflation coefficient rows;
- Y2: a square in the inflation equation;
- Y3: transform an inflation-only covariate (its new Transformations row) and a covariate in both equations (E1);
- Y4: an inflation product without its main effect: the `hierarchy` WARNING's inflation form;
- Y5: conditional effects with an inflation-equation moderator, and their differences;
- Y6: Tests of Model Terms with inflation rows and the Equation column; Tests of Each Variable with an inflation-only variable (E2) and its footnote;
- Y7: **the legacy file of decision 18** (Section 9.2) reopened: E1's new results, every new option at its default;
- Y8: the syntax item gains `inflModelTerms`.

**`clickthrough_nbreg.yaml` only:**
- Y9: the score test with Zero-inflated model off: the joint, intercept and candidate rows, a factor's joint row, the always-shown footnotes;
- Y10: the score test with Zero-inflated model on;
- Y11: hidden under robust SEs and under weights, with their Notices;
- Y12: the guard (generated data with few zeros, `transform()` in the item's data source, as the existing items' `cntz`);
- Y13: a candidate with missing values: `ziscore_rows`, the NB2 tables unchanged;
- Y14: NB1 chosen (generated NB1-like data): the baseline footnote;
- Y15: `inflation_ignored` with both checkboxes off (its text W30, E3).

**`clickthrough_ordreg.yaml`:**
- Y1: a product into Vary across thresholds (terms), from a supplier filled by Model Terms;
- Y2: `vary_component_parallel`;
- Y3: a varying square;
- Y4: a term removed from Model Terms leaves Vary across thresholds (terms);
- Y5: margins per category with a varying product;
- Y6: the syntax item gains `varyTerms`;
- Y7: a file saved under 1.2.1 with `vary` set, reopened: `vary` and its results unchanged (Section 13, risk 2).

About 30 new items. The other eight item files are unchanged.

### 9.2 The legacy files (decision 18; D-11)

Saved in Y5 from the `release-1.2.1` build in a scratch install, as X8 saved 1.0.0's (INTERACTIONS_SPEC Section 14.4, item 8), kept outside the repository beside the other 25 in `jamovi_dev\`, and named in each item file's `legacy:` block:
- `legacy_1_2_1_poissonreg_zi.omv` and `legacy_1_2_1_nbreg_zi.omv`: `sim_count`, zero-inflated, count covariates x1 and x2 with x2 IHS, factor f1, inflation covariate x2 and factor f1 (E1's case: Y7 checks the new results);
- `legacy_1_2_1_ordreg.omv`: `sim_ordinal` with `vary = x2` (risk 2).

Their SHA-256 values are recorded in this specification at Y5, and the gate copies them with the other 25 (CLAUDE.md, "Releasing a version", step 2, item (c)).

*Recorded at Y5 (2026-11-28):* saved from `release-1.2.1` (`e3ce1c9`), extracted with `git archive`, built and installed in jamovi 2.7.41 (`Built:` 2026-11-28 22:28:59 UTC); `%APPDATA%\jamovi` restored identical afterwards, and the Y4 build reinstalled. The count files' model is the zero-inflated items' (`runz()`): `late_payments_zi` on x1, x2 (IHS) and f1, exposure `months_observed`, x2 and f1 in the inflation equation, each analysis's default SEs (robust in Poisson Regression, model-based in Negative Binomial Regression). The ordered file's model is `y_ord_f` on x1, x2 and f1, x2 in Vary across thresholds, model-based SEs.

| File | Bytes | SHA-256 |
|---|---|---|
| `legacy_1_2_1_poissonreg_zi.omv` | 64,530 | `81b34ea6447bbe70b088ed06b48fe2a4480cc530a0da61db3cd67c9172f6afd4` |
| `legacy_1_2_1_nbreg_zi.omv` | 64,750 | `090ea78469f5e1538ef70ef07626622f96b90e33d4546410bf7dd93929969afe` |
| `legacy_1_2_1_ordreg.omv` | 62,720 | `bd76c4d3fe794ec9f6fac13cbacd1a7d51a6a18c3dd1a6173d747832caebc18f` |

### 9.3 The expected differences in the items

None of the existing items changes (Section 3.4): no source fits a zero-inflated model with a transformation or with variable tests, and no legacy file is zero-inflated with either. The new items add checks; Y5 records the new totals from the suite's own output (rule 2 from 1.1.0), and Y5 checks the item files against Section 9.1 item by item before its full runs (rule 9 from 1.1.0).

### 9.4 The README and NEWS (Y7)

- NEWS: the three items; **the correction (E1), stated:** a covariate with a log or IHS transformation that is also an inflation covariate is now transformed in the inflation equation too, as the README always said ("everywhere it appears"); files saved under 1.1.0 to 1.2.1 with such a covariate reopen with the corrected results (decision 18; wording in Section 14).
- README: the zero-inflated section's terms bullet (line 295), its R equivalent blocks (Section 4.9; E1-2), the generalized model's bullet and the `vary_term` text (line 194; Section 12, slip 3), `vary =` in "Using the syntax in R" (line 616) with `varyTerms`, the score test's bullet and example (Section 6.10), the Stata equivalence tables (gologit2's `npl()` with products; zinbscore), "Out of scope" (line 5215), and the present-tense statements of version and counts.

---

## 10. Phases

Following the phase template (CLAUDE.md), with Y3 split in three (decision 16). **Effort** is Claude Code session time, from comparable measured phases: the elapsed time between consecutive 1.2.0 phase reports (an upper bound: it includes the owner's waits and overnight runs): V0 1.1 h (4:01 to 5:06 PM), V2 about 0.6 h, V3 about 1.1 h, V4 about 2.7 h, V5a about 1.9 h, V6 about 4.2 h, V7b about 8.7 h, V8 about 3.4 h (report times in `jamovi_dev\reports\`); Y0 took 0.5 h (10:44 to 11:12 AM, against 5 to 7 h planned). 1.3.0 changes three analyses where 1.2.0 changed eleven, but adds new controls and an estimator.

| Phase | Work | Produces | Stops | Effort |
|---|---|---|---|---|
| Y0 | Feasibility and exploration (done) | The 18 decisions, settled 2026-11-27 | The owner's decisions | 0.5 h (done) |
| Y1 | This specification; the documentation slips' notes; CLAUDE.md | EXTENSIONS_SPEC.md, approved | **Stop 1** | 1.5 to 3 h |
| Y2 | References, one phase over three sets: zinbscore into `tools\stata_ado`; 97a; pipelines 95, 96 and 97, Stage A then Stage B, each timed first (rule 16); the trial reruns for the classes (rule 10) | The references and their `SHA256SUMS` lines; every grid and edge case agreeing under the decision rule | Stage A to Stage B without stopping when Stage A is clean; any finding against this specification stops | 6 to 10 h |
| Y3a | The inflation terms and E1: one builder for both designs, the existence checks, margins through both equations, E2's tests; the inflation half of 99 | Tests passing against 95; Section 3.4's differences and no other; 99's item 1 designs agreeing | the report | 3 to 5 h |
| Y3b | The varying terms: `varyTerms` in the estimator, the INFO, the separation forms, `ordreg_vary_keys()`; the ordered half of 99 | Tests passing against 96; invariance byte-identical; 99's item 2 design agreeing | the report | 2 to 4 h |
| Y3c | The score test (`R/countreg_ziscore.R`), its footnote codes; the guard's Monte Carlo (98), timed first | Tests passing against 97; a guard chosen under Section 7.4's criterion; invariance byte-identical | the report; DECISION NEEDED if no guard passes | 4 to 6 h |
| Y4 | The jamovi layer of the three analyses: YAML, the JS helper's generalization and `ordreg.js`, the `.b.R` files, Notices and footnotes, versions, the headless tests, the syntax round trip, `test-legacy-1-2.R`, the README's R equivalent blocks; build and install in 2.7.41; the targeted UI items (Section 8.4); Section 13's risks first | Tests passing; built and installed (hard rules 2 and 7); each new control's targeted item passing in 2.7.41 | the report; a failed risk check stops with DECISION NEEDED | 4 to 7 h |
| Y5 | The click-through items (Section 9); the three legacy files saved from the 1.2.1 build; the item files checked against Section 9.1 (rule 9) | The three item files passing in both series | the report, with the console reminder before any stop that precedes a UI run (rule 12) | 4 to 8 h, plus the UI runs |
| Y6 | Hardening: edge rows Y01 to Y20, the auxiliary-fit audit of the new fits (NB1, the restricted inflation refits), the full suite | The suite passing with the 8 known skips | **Stop 2**, only if something new appears; otherwise the report | 3 to 4 h |
| Y7 | Release step 1: the README and NEWS (Section 9.4), the "Rerunning the pipeline" subsections, version 1.3.0, the full suite | Committed; `dev-1.3` pushed when the owner says | the report, with the gate's instructions | 2 to 4 h |
| Y8 | The gate from a fresh clone (Section 11); release step 3 | `release-1.3.0` on `main`, pushed when the owner says | the owner approves the release | the gate (about 36 to 37 h) plus 0.5 to 1 h |
| **Total** | | | | **about 30 to 50 h of sessions, plus the gate** |

*Note (release step 3, 2026-12-01):* Y7 revised the gate's projection to about 38 h serially (CLAUDE.md, "Releasing a version", step 2, the Y7 note). The gate ran its pipelines in five lanes and took four runs, about 30.3 h of wall time, two stopped series included (Section 16.9; Section 11's note).

---

## 11. The gate (decision 15)

**Every pipeline,** as the 1.2.0 gate did (its 150 steps), and the new ones (97a, 95, 96, 97, 98, 99, each family's do-file, R reference and comparison in turn), from a fresh clone of the pushed release commit (CLAUDE.md, "Releasing a version", step 2).

**The projection** (Y0, Part 4): the 1.2.0 gate's pipelines took 24.5 h (DIAGNOSTICS_SPEC Section 16.9); the new pipelines add about 1.2 h (Section 7.7 gives 1 to 2 h), so about 25.7 h of scripts. With `test_local()` (about 0.4 h), the stall check (1 h), the UI suite (about 4.5 h per series, plus about 20 min per series for the new items), and the setup and builds (about 0.5 h), **the gate takes about 36 to 37 h.**

**The standing gate items (a) to (f)** (CLAUDE.md, "Releasing a version", step 2) apply unchanged:
- (a) the one-hour stall check before the UI suite;
- (b) the machine preflight (Creative Cloud, Killer, the services, the two scheduled tasks, the top 10 processes by CPU);
- (c) the legacy files: **28** from 1.3.0 on, the 25 of 1.2.1 and Section 9.2's three, each checked against its recorded SHA-256, then `uitest/expected.R` alone over the eleven item files with 0 source errors;
- (d) the `tscon` id read from `hold_awake.ps1`'s log at the time;
- (e) the batch logs copied aside before a rerun;
- (f) read-backs through the process handle.

Also: only jamovi 2.7.41 and 28.14 installed (CLAUDE.md, "UI suite", "Verified series"); zinbscore's SHA-256 values among the tools folder's checked hashes.

*Note (2026-11-27, after Y3b):* "every pipeline" does not include 74 and 74b, which no gate reruns (INTERACTIONS_SPEC.md Section 9.6, "Why 74 and 74b are not rerun"): they were 1.1.0's one-time capture checks (X2 to X4), and 74c checks the invariance that matters for release. Y3b's report had said that script 74 would stop at the gate, after Y3a left its `countreg_zi_fit()` pattern with no step; that premise was wrong. The owner chose to repoint the pattern anyway (Section 16.3), and Section 7.6's step-finding check now runs in every phase that changes `R/`.

*Note (release step 3, 2026-12-01; the owner's L8):* the projection above (about 36 to 37 h), and Y7's revision of it (about 38 h, within 36 to 44 h), assumed the pipelines would run one at a time. The gate ran them in five lanes (Section 16.9; CLAUDE.md, "Releasing a version", step 2): 163 steps in 9.36 h of wall time, 2,387.5 min of group time, against 26 to 29 h serially; run 1 took 9 h 47 min in all. `test_local()` took 28.9, 23.5 and 25.0 min; each stall check 1 h; the UI suite 280.6 min in 2.7.41 (run 3) and 305.2 min in 28.14 (run 4). The four runs took about 30.3 h of wall time, including the two series that stopped (run 2's 2.7.41, 148.9 min, and run 3's 28.14, about 4.4 h).

---

## 12. Documentation slips (decision 11)

Found in Y0 (Part 2, "Documentation slips found") and checked in Y1. Each is recorded here with what becomes of it; no record is rewritten (rule 3 from 1.1.0).

1. **Pipeline 77's `autofit` failure, recorded nowhere.** Do-file 77 runs `capture noisily gologit2 yord `main', autofit nolog` (`validation/77_stata_ordreg_terms.do:642`), "recorded for 1.3.0, not judged". In the committed log (`validation/output/77_stata_ordreg_terms.log:52476-52504`), gologit2 constrains `3.f1#2.f2` and `2.f1#3.f2`, then stops: "pl(1o.f1#co.x2) is not a subset of the X variables". Its return code is stored as the `beh_gologit2` row `rc` of `stata_terms_ordreg.dta`, a behavior block that no comparison judges **[verified: source]**. INTERACTIONS_SPEC Section 9.5, item 3, records `autofit` as rc 0 for X1's exploration model only (`c.x1#c.x2`). Y0 reproduced the failure with `npl(i.f1#c.x2)` (G4, r(198)) and found that the levels spelled out work (G4b) **[verified: test]**. **What becomes of it:** recorded here. Nothing in 77 changes (its reference is immutable, and the row is not judged); pipeline 96 spells factor products out by level for gologit2 (decision 10); 1.3.0 offers no `autofit` (Section 1.2).
2. **INTERACTIONS_SPEC's line citations.** Its Sources paragraph says every `file:line` is to `5c2373b`, and at that commit the cited lines are right **[verified: source, `git show 5c2373b:<file>` in Y1]**: `R/ordreg_fit.R:98-102` is the Vary handling, 149-154 the `vary_keys` statement and the generalized fit's call, 400-413 the generalized model's margins; `R/countreg_zi.R:409-492` is `countreg_zi_margins()`, 620-700 `countreg_zi_fit()`'s start and :659 the inflation design's `prep_design()` call. Against today's code (Y0 called them stale) they are at `R/ordreg_fit.R:81-87` (`vary_term`), 109-113 (the Vary handling), 165-171 (`vary_keys` and the call), 333-340 (the generalized design); `R/countreg_zi.R:400-427` (`countreg_zi_te_model()`), 561-642 (`countreg_zi_fit()`'s designs and checks) and 600 (the inflation design). **What becomes of it:** dated notes in INTERACTIONS_SPEC.md after Section 4's table and after Section 10.1's list, giving today's locations (Y1). `validation/74_capture_design.R:20`, which cites `R/ordreg_fit.R:149`, also cites `5c2373b`, the commit it captured; it stays as it is.
3. **The misnumbered item.** INTERACTIONS_SPEC.md line 303 cites "X1, Section 9.5, item 4" for gologit2; gologit2 is item 3 (Section 9.3's list, and Section 9.5's row "3. gologit2 3.2.8", line 585). **What becomes of it:** the dated note after Section 4's table says so (Y1).
4. **The README's unreachable `vary_term` message.** README line 194 quotes the rejection as if a student could meet it in the panel ("a term placed in Vary across thresholds is rejected with …"). The Vary box holds variables only (`format: variable`, `ordreg.u.yaml:91-108`; `ordreg.js` fills it from Covariates and Factors), so only a direct `ordreg_fit()` call with a list raises it **[verified: source; Y0]**. **What becomes of it:** README.md is not edited in Y1. In Y4, with the code, the README describes Vary across thresholds (terms) and the reworded `vary_term`, reachable from R only (Section 5.3).
5. **`R/ordreg.b.R:11`** names `jamovi/js/ordreg.events.js`; the file is `jamovi/js/ordreg.js` **[verified: source]**. **What becomes of it:** a code comment, corrected in Y3b or Y4 with the code that changes the file. *Note (2026-11-27, Y3b):* corrected in Y3b (Section 16.3).

---

## 13. The risks Y4 checks first

Each is **inferred** until Y4 checks it, before the rest of the layer, in a probe build with jamovi closed by the owner, as X6 probed the squares (INTERACTIONS_SPEC Section 10.8). A failed check stops with DECISION NEEDED.

1. **The second Model Builder in 2.7.41** (and 28.14). Y0 inferred it works from `terms_helper.js` and ordreg's supplier pattern (decision 3). Unverified: (a) the installed compiler's schema accepting the `Supplier` inside a `Label` in a `CollapseBox`; (b) two `Supplier`s with `transferAction: interactions` and `higherOrders: true` in one panel; (c) the helper's handlers for `inflCovs_changed` and `inflFactors_changed`; (d) the power box in the second builder. **The check:** a probe module with the panel only, in both series, through Interaction, the power box, a removed variable and a reopened file. **Fallbacks,** each the owner's (they change decision 3): (a) the same controls at the section's top level, without the `Label` (layout only); (b) if a second interactions builder cannot work: `inflModelTerms` set from syntax mode only, with the panel listing the inflation terms read-only; or Y0's option (iii), a checkbox "Use the count model's terms in the inflation equation".
2. **`vary` keeps its type safely for old files.** Decision 8 leaves `vary` as it is and adds `varyTerms` (default null). 1.1.0 and 1.2.0 added options the same way, and their legacy files reopened unchanged (INTERACTIONS_SPEC Section 10.10; DIAGNOSTICS_SPEC Section 16.7) **[verified: those phases' runs]**. **The check:** headless, `test-legacy-1-2.R` (Section 7.6); in jamovi, ordreg item Y7 with `legacy_1_2_1_ordreg.omv` (`vary = x2`) in both series, with the existing 1.0.0 and 1.1.0 ordreg items passing unchanged.
3. **The `varyTerms` supplier with terms.** `format: term` in a `Supplier` with `populate: manual`, filled with terms, and `utils.checkValue()` with `FormatDef.term`, are new to the module. **The check:** the targeted item of Section 8.4 first. **Fallback** (the owner's, it changes decision 8's control): `varyTerms` filled by the student from a supplier listing the model's products and squares as text items, matched in R.
4. **The Transformations rows from two boxes.** One row per covariate, kept when the covariate moves between Covariates and Inflation covariates, dropped only when it leaves both. **The check:** the targeted item of Section 8.4.
5. **The Equation column of Tests of Model Terms,** shown by the layer only with inflation rows: the coefficient table's Equation column already works this way (COUNT_SPEC ZD6) **[verified: source]**; low risk.

---

## 14. Wordings for Stop 1

Every new user-facing string. **All thirty were approved by the owner at Stop 1 (2026-11-27): as Y1 proposed them, except W4, W9 and W10, which the owner edited** (the texts below are the approved ones; Y1's proposals for those three are in the note after the table). W21 keeps "This is usually a mistake", because it copies the existing `hierarchy` WARNING (`R/terms_layer.R:519`). The wording follows CONVENTIONS 5: plain American English, saying what happened and what to do; **no module message names other software** (checked for every row). Braces are filled by the layer.

| # | Code or place | Kind | Text (approved at Stop 1) |
|---|---|---|---|
| W1 | `vary_component_parallel` (decision 7) | INFO | "{term} varies across thresholds but {x} does not. The effect of {x} then differs across thresholds only through {term}. Add {x} to Vary across thresholds if its own effect should vary." |
| W2 | `ziscore_test` | footnote, always | "Score test of this model against a zero-inflated negative binomial model in which the probability of an excess zero depends on the inflation predictors; only this model is fitted. A significant result means that the zeros are not where this model puts them along these predictors. It does not show that some rows are always 0: a group with low counts, a dispersion that changes with a predictor, or a wrong count equation gives the same result. Each predictor's z is conditional on the other inflation predictors." |
| W3 | `ziscore_baseline` | footnote, always | NB1 chosen: "The test uses the negative binomial model with variance proportional to the mean (log likelihood {ll1}), which fits these rows better than this analysis's model ({ll2}); its estimates are not shown." NB2 chosen: "The test uses this analysis's model, which fits these rows better (log likelihood {ll2}) than the negative binomial model with variance proportional to the mean ({ll1})." |
| W4 | `ziscore_multiple` | footnote | "With several predictors, some may be flagged by chance: at the 5% level, about 1 in 20 predictors unrelated to the zeros is flagged." (edited by the owner) |
| W5 | `ziscore_negative_intercept` | footnote | "The intercept's statistic is negative: this model predicts more zeros than observed. A flagged predictor then more likely reflects the dispersion or the count equation than excess zeros." |
| W6 | `ziscore_guard` | footnote | "No p-values: {only {k} rows have {dep} = 0 / a few rows carry most of the test's information}, too few for the χ² approximation to hold." (the branch follows the guard statistic Y3c chooses) |
| W7 | `ziscore_rows` | footnote | "The test uses the {n} rows where every inflation predictor is observed; the other tables use {N}." |
| W8 | `ziscore_nb1_unavailable` | footnote | "The negative binomial model with variance proportional to the mean could not be estimated on these rows, so the test uses this analysis's model." |
| W9 | `ziscore_weights` | INFO | "The score test for zero inflation is not shown with probability weights: it relies on the model's likelihood, which weighted estimation does not use." (edited by the owner) |
| W10 | `ziscore_se` | INFO | "The score test for zero inflation is not shown with robust or clustered standard errors: it uses the model-based variance, which those options replace." (edited by the owner) |
| W11 | `ziscore_boundary` | INFO | "The score test for zero inflation is not shown: the data show no overdispersion, so the negative binomial model reduces to the Poisson model, where the test is not reliable." |
| W12 | `ziscore_level_degenerate` | INFO | All zeros: "{f} = {l}: every row used has {dep} = 0. The score test flags this level, but the zero-inflated model would leave the level and its rows out." No zeros: "{f} = {l}: no row used has {dep} = 0. The score test flags this level, but the zero-inflated model cannot estimate it and would stop." |
| W13 | NEWS, the E1 correction (decision 18) | NEWS entry | "**A correction for zero-inflated models.** A covariate with a log or IHS transformation that is also an inflation covariate is now transformed in the inflation equation too. The README has always said that a transformed covariate is used transformed everywhere it appears, but until 1.2.1 the inflation equation used it untransformed. A file saved under 1.1.0 to 1.2.1 with such a covariate reopens with the corrected results." |
| W14 | README, the E1 correction (decision 18) | README note, in "Zero-inflated models" | "**Transformations in both equations (1.3.0).** A covariate's log or IHS transformation applies in both equations, as everywhere else in the module. Until 1.2.1 the inflation equation used it untransformed, so a file saved before 1.3.0 with a transformed covariate in the inflation boxes reopens with different, corrected results." |
| W15 | The inflation Model Builder | labels | the heading "Inflation model"; the supplier "Inflation predictors"; the option title "Inflation Model Terms" |
| W16 | `varyTerms` | labels | the box and option title "Vary across thresholds (terms)"; the supplier "Terms in the model" |
| W17 | `ziScore` | labels | the checkbox "Score test for zero inflation" (S0-3); the table "Score Test for Zero Inflation" (S0-e); its rows "All inflation predictors" and "Intercept" |
| W18 | Tests of Model Terms | label | the column "Equation", its values "Count" and "Inflation" (as the coefficient table's) |
| W19 | `var_tests_inflation_only` | footnote | "{x} is in the inflation equation only; its row tests its inflation coefficients." Several: "{x and y} are in the inflation equation only; their rows test their inflation coefficients." |
| W20 | `turning_point_inflation` (D-13) | INFO | "Turning points are shown for squares in the count equation only; the square of {x} in the inflation equation has none." |
| W21 | `hierarchy`, inflation form (D-14) | WARNING | "{term} is in the inflation equation without the main effect of {x} there. This is usually a mistake: the term's coefficient then also carries {x}'s own effect on the excess zeros. Add {x} to the inflation model unless you mean to leave it out." |
| W22 | `term_variable_missing`, inflation form (D-14) | INFO | "{term} was left out of the inflation equation: {x} is not among the inflation covariates or factors." |
| W23 | `cell_empty`, inflation form (D-14) | WARNING | "Inflation equation: no rows used have {f1} = {l} and {f2} = {m}, so {label} cannot be estimated. Omitted." (factor × covariate: "Inflation equation: no rows used have {f} = {l}, so {label} cannot be estimated. Omitted.") |
| W24 | `inflate_separation_split`, term form | rejection | "Inflation equation: {term} separates the zeros of '{dep}' from the other counts: every row with '{dep}' = 0 has {term} at or above {v}, and every row with '{dep}' above 0 has it at or below {w}. Its inflation coefficient would be infinite. Remove {term} from the inflation model terms." (the existing covariate form, `R/countreg_layer.R:805`, with the term and its remedy) |
| W25 | `separation_vary`, term form | rejection | "{term} predicts the outcome perfectly at threshold {thresholds} once it varies across thresholds: at each, it alone separates the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the model cannot be estimated. Remove {term} from Vary across thresholds (terms)." |
| W26 | `separation_vary_combination`, with a term among the predictors | rejection | the existing text, its last sentence "Remove one of them from Vary across thresholds or Vary across thresholds (terms)." (unchanged when no term is involved) |
| W27 | `vary_term`, reworded (R calls only) | rejection | "Vary across thresholds takes main effects only; {term} is a term. Put it in Vary across thresholds (terms)." |
| W28 | `vary_term_not_in_model` (D-6) | rejection | "{term} is in Vary across thresholds (terms) but not in the model. Add it to Model Terms, or remove it from Vary across thresholds (terms)." |
| W29 | `vary_term_main` (D-6) | rejection | "{x} is a main effect: put it in Vary across thresholds, not in Vary across thresholds (terms)." |
| W30 | `inflation_ignored`, Negative Binomial Regression (D-9) | INFO | "The inflation covariates and factors ({}) are used only when Zero-inflated model or Score test for zero inflation is checked, so they were ignored." |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W2, W5.

*Y1's proposals for the three the owner edited* (kept as the record): W4 "With several predictors, some are flagged by chance: at the 5% level, about 1 in 20 predictors unrelated to the zeros."; W9 "The score test for zero inflation is not shown with probability weights: it needs a true likelihood."; W10 "The score test for zero inflation is not shown with robust or clustered standard errors: it assumes that the model holds exactly." (W9 and W10 were S0-d's sentences.)

**Texts added in Y4 (P1 to P7), approved by the owner on 2026-11-28.** The table above had no text for these; Y4 proposed them (its report, DECISION NEEDED 2). The owner approved P1, P4, P5, P6 and P7 as proposed, and P2 and P3 with the edits shown; the texts below are the approved ones.

| # | Code or place | Kind | Text (approved 2026-11-28) |
|---|---|---|---|
| P1 | `ziscore_unavailable` | INFO | "The score test for zero inflation is not available: the fits it needs could not be computed on these rows. The other results are unaffected." |
| P2 | `turning_point_none` with `turning_point_inflation`, merged | INFO | "Turning points need a covariate and its square in the count equation. The square of {x} in the inflation equation has no turning point." Several: "Turning points need a covariate and its square in the count equation. The squares of {x and z} in the inflation equation have no turning point." (edited by the owner) |
| P3 | `ziscore_guard` (W6), its forms for one row and for none | footnote | One row: "No p-values: only 1 row has {dep} = 0, too few for the χ² approximation to hold." No row: "No p-values: no row has {dep} = 0, so the χ² approximation cannot hold." (the no-row form edited by the owner) |
| P4 | the score table, a term with fewer than two testable columns | footnote | "No joint test: fewer than two of this term's columns could be tested." |
| P5 | `inflate_separation_split` (W24), the other direction | rejection | "Inflation equation: {term} separates the zeros of '{dep}' from the other counts: every row with '{dep}' = 0 has {term} at or below {v}, and every row with '{dep}' above 0 has it at or above {w}. Its inflation coefficient would be infinite. Remove {term} from the inflation model terms." |
| P6 | README | text | the paragraphs that introduce the new R equivalent examples (the inflation-equation product, the score test, the varying product) and the rewritten `vary_term` bullet, as in `README.md` at Y4's commit |
| P7 | README, Section 4.9's example | example | the inflation-equation product is f1 × x2 (`x2 + f1 + f1:x2`), not x1 × x2, which has no maximum in NB2 with probability weights |

*Y4's proposals for the two the owner edited* (kept as the record): P2 "Turning points need a covariate together with its square in the count equation; the square of {x} in the inflation equation has no turning point." (several: "...; the squares of {x and z} in the inflation equation have no turning point."); P3's no-row form "No p-values: no row has {dep} = 0, too few for the χ² approximation to hold."

Unchanged on purpose: `negative_probabilities`, Brant's footnotes, the test of the constraints' footnotes, `var_tests_both_equations`, `inflate_level_all_zero`, `inflate_level_all_positive`, `inflation_not_identified`, and Poisson Regression's `inflation_ignored`.

---

## 15. Decisions for Stop 1

### 15.1 DECISION NEEDED: choices the decisions do not settle (settled at Stop 1, 2026-11-27)

**Settled by the owner at Stop 1 (2026-11-27): D-1 as (b), the owner's, not Y1's recommended (a); D-2 to D-15 as recommended** (Section 15.3). The table keeps Y1's text as the record; the body of the specification follows the settled options. Each row had a recommendation, to which Y1 wrote the body.

| # | Question | Options | Recommendation and reason |
|---|---|---|---|
| D-1 | **When Tests of Model Terms shows the inflation equation's terms** (decision 4 says it gains them; the invariance rule says a model without an inflation term is unchanged) | (a) only when the inflation equation has a product or square, then every inflation term, main effects included; (b) always, with any zero-inflated model: a third exception to the invariance rule | **(a)**: it keeps the invariance rule exact, and a main effect's term test is the variable's test, which Tests of Each Variable already gives |
| D-2 | **How Tests of Model Terms labels the equation** | (a) an Equation column, shown only with inflation rows, "Count" and "Inflation" on each group's first row; (b) the equation in the label, "Inflation: x1 × x2" | **(a)**: the coefficient table's form (COUNT_SPEC ZD6), and the count rows keep their labels |
| D-3 | **The Transformations list's order** (decision 2's added rows) | (a) Covariates in box order, then the inflation-only covariates in box order; (b) a second list in the Zero Inflation section | **(a)**: one row per covariate is decision 2's "one transformation per covariate"; a second list would show a covariate in both boxes twice |
| D-4 | **The plots' variables** (decision 5 names conditional effects only) | (a) the margins and effect plots take inflation-only variables too, through $E(y)$ and both equations, their suppliers listing both equations' variables; (b) the count model's variables only | **(a)**: the plots show the same $E(y)$ as the AMEs, which already cover inflation-only variables (`zi_infonly`, a UI source); excluding them would be a rule of its own |
| D-5 | **Reading decision 12's criterion** for the guard's Monte Carlo | (a) Section 7.4: a decisive cell lets through at least 1,000 of its 2,000 replications; the clustering cells decide only the README caveat; the sim_count-like cells are the base cell's n and candidates series and the two clustering cells; ties to the simpler statistic; the 58-guard grid; (b) every cell with any replication let through decides (a cell with a few let through would fail any guard on noise); (c) a Wilson-interval rule | **(a)**: decision 12's "every cell it lets through" needs a definition when a guard lets part of a cell through; at 1,000 replications the size's Monte Carlo SE is at most 0.007, so a true 0.05 falls outside 0.03 to 0.07 in about 0.4% of cells. Clustered rows break the independence the test assumes, which no guard can repair, and S0 carried item 2 already gives that case its own remedy |
| D-6 | **`varyTerms` entries the panel cannot produce** (syntax mode) | (a) rejections: `vary_term_not_in_model` for a term not in the model, `vary_term_main` for a main effect; (b) left out with an INFO, as `term_variable_missing` does for Model Terms | **(a)**: Ordered Regression already rejects a Vary variable not in the model (`vary_not_in_model`, ORDINAL_SPEC Section 3); a term that silently stays parallel would mislead |
| D-7 | **The score table's joint rows** | (a) a joint row only for a term with two or more columns; a one-column term a z row (its χ² is z², S0-j); (b) a joint row for every term | **(a)**: S0-e's "for each factor or term, a joint χ² row" read with S0-j's finding that one column's joint χ² is its z² |
| D-8 | **The score test when Zero-inflated model is on and the zero-inflated fit is rejected** | (a) the analysis is rejected as today, the test with it; (b) the test computed before the zero-inflated fit and shown, with the rejection turned into a Notice | **(a)**: with Zero-inflated model on, the analysis is the zero-inflated model; (b) would change 1.2.1's failure rule for it. The student unchecks Zero-inflated model to see the test, and S0-3 lets it run then |
| D-9 | **`inflation_ignored` in Negative Binomial Regression** (Section 6.9) | (a) keep its text: the invariance rule holds, but the text says the boxes are used only with Zero-inflated model, which is no longer the whole truth; (b) reword it there (W30), a third stated exception: its expected copy in `tests/testthat/test-countreg-zi-headless.R:417` (the `nb2` pass of the loop at line 392) changes, and no other test, item or legacy file shows it (Section 3.4) | **(b)**: a Notice that names the wrong condition misleads; the change is one sentence in one analysis, enumerated. If chosen, it is E3, and Section 3 lists it |
| D-10 | **zinbscore's comparison bound** (decision 13's "about 5 significant digits") | (a) agreeing when every statistic is within $10^{-4}$ relative, reported, not judged, with the exact check at zinbscore's own estimates under the decision rule; (b) $5 \times 10^{-5}$; (c) the largest difference reported, with no bound | **(a)**: S0 measured up to 1.1e-5, so $10^{-4}$ leaves room for other data without hiding a formula error, which the exact check would catch at 1e-6 |
| D-11 | **The legacy files** (decision 18 requires one) | (a) three, saved from the 1.2.1 build: Poisson and Negative Binomial Regression zero-inflated with a transformed inflation covariate, and Ordered Regression with `vary`; (b) one, Negative Binomial Regression | **(a)**: each count item file then checks E1 on reopening, and the ordreg file checks risk 2 in jamovi. The gate's item (c) grows from 25 files to 28 |
| D-12 | **The score test's validation data** | (a) a new simulator in the repository, 97a, with fixed seeds; (b) S0's seven `t_*.dta` from the handoff folder, made outside the repository by the handoff's own builder | **(a)**: every reference input reproducible from the repository, as 74a and 87a are |
| D-13 | **A square in the inflation equation with Turning points checked** | (a) the INFO `turning_point_inflation` (W20); (b) nothing | **(a)**: CONVENTIONS 5: a result the student asked for and does not get is explained |
| D-14 | **Messages raised in the inflation equation** (`hierarchy`, `term_variable_missing`, `cell_empty`, `inflate_separation_split` for a term) | (a) inflation forms that name the equation (W21 to W24), the count equation's texts unchanged; (b) the existing texts for both equations | **(a)**: with the same variable in both equations, the existing texts would not say which equation is meant |
| D-15 | **The score test's multiplicity footnote** (S0 carried item 4: "two or more candidates") | (a) two or more candidate columns, the intercept not counted; (b) two or more candidate variables | **(a)**: the footnote is about the number of z statistics shown, which is the number of columns |

### 15.2 Other choices a careful reader could have made differently

Within the specification's own scope; none changes an existing output:
- **The score test's checkbox after Inflation table,** last in the Zero Inflation section (S0-3 names the section only).
- **Pipeline 95's probit case,** the main case under oim only; **pipeline 96's cases** G1 to G5 (Y0's), both links; **pipeline 99's designs,** seven, oim and robust, 500 replications each (pipeline 86's size).
- **The guard's 23 cells** (Y0's "about 25"): the series of Section 7.4, the base cell counted once.
- **Pipeline numbers and names:** 95, 96, 97 (with 97a), 98 and 99; the reference files `stata_zi_infl_terms.dta`, `r_zi_infl_terms.rds`, `stata_ordreg_vary_terms.dta`, `r_ordreg_vary_terms.rds`, `stata_zi_score.dta` and `r_zi_score.rds`.
- **The edge rows Y01 to Y20** and the new test files' names (Section 8).
- **Internal names** (the decision budget, standing rule 4): `countreg_zi_designs()`, `ordreg_vary_keys()`, `R/countreg_ziscore.R`, and the second statement after `R/ordreg_fit.R:165` that keeps pipelines 74 and 74b's tracers matching.

### 15.3 Settled at Stop 1 (the owner, 2026-11-27)

1. **D-1: option (b), not Y1's (a)** (the owner's). Tests of Model Terms shows the inflation equation's terms with any zero-inflated model when the table is on, main effects included. The reason: under (a), rows would come and go with an unrelated term, which decision 4 rejected for Tests of Each Variable; and for a variable in both equations, the variable's row and an inflation term's row are different tests. This is **E4**, a fourth stated exception, **on condition of a trace:** E4 stands if its differences reach only tests and pipeline comparisons; any UI item, legacy file or syntax round-trip case affected falls back to (a), recorded and reported, not a stop. **Outcome (Y2):** the trace found its differences in four test files only, so E4 stands (Section 3.6).
2. **D-2 to D-15: as Y1 recommended.** D-9 accepted, so `inflation_ignored`'s rewording is **E3** (Section 3.5). **D-5:** if a guard fails a decisive cell in Y3c, the report says how far the cell's size is from the 0.03 to 0.07 bounds, in Monte Carlo standard errors; across 23 cells a correct guard fails somewhere about 9% of the time by noise alone (Section 7.4, item 6).
3. **Wordings W1 to W30: as Y1 proposed, with three edits:**
   - **W4:** "With several predictors, some may be flagged by chance: at the 5% level, about 1 in 20 predictors unrelated to the zeros is flagged."
   - **W9:** "The score test for zero inflation is not shown with probability weights: it relies on the model's likelihood, which weighted estimation does not use."
   - **W10:** "The score test for zero inflation is not shown with robust or clustered standard errors: it uses the model-based variance, which those options replace."

   W21 keeps "This is usually a mistake", because it copies the existing `hierarchy` WARNING (`R/terms_layer.R:519`).
4. **CLAUDE.md's opening paragraph** gains one sentence naming EXTENSIONS_SPEC.md as 1.3.0's specification.
5. **The specification is approved** with these changes. Y2 starts.

---

## 16. Phase results

### 16.1 Y2 result (2026-11-27)

**What Y2 did.**
- **Setup:** zinbscore 1.0.2 went into the tools folder, and script 97a wrote its data.
- **Stage A:** pipelines 95, 96 and 97 ran into scratch folders (`jamovi_dev\y2_work\`, outside the repository). Each was timed first (rule 16 from 1.1.0) and rerun once for its comparison classes (rule 10).
- **Stage B:** after the owner's decisions on Stage A's three choices, the pipelines ran again and wrote the references.
- **Reports:** `jamovi_dev\reports\2026-11-27_1441_Y2.md` (Stage A, stopped with DECISION NEEDED) and the Stage B report of the same day.

**zinbscore** (decision 13; D-10).
- **The files:** `zinbscore.ado` (17,551 bytes, SHA-256 `31523ea4…70071`) and `zinbscore.sthlp` (3,999 bytes, `fda3707e…af5d0af`), in `tools\stata_ado\z\`, Stata's letter-subfolder layout (gologit2 sits at `g\`).
- **How they got there:** the handoff has no package file for `net install`, so they were copied, with their hashes confirmed before and after.
- **Where the hash is checked:** the ado-file's hash is recorded in do-file 97 (`local sha_zinbscore`) and checked by `rm_check_ado` on every run, as 1.2.0 recorded tobcm's and xtserial's in 88 and 90 (DIAGNOSTICS_SPEC Section 10.0).
- **`stata_ado_lib.do` is unchanged:** it is `include`d by 19 to 28 and 77, so a new line would enter their logs.

**The grids, at Stage B.** Every value is judged under the decision rule, and every one passes:

| Pipeline | Values | Failures | Largest relative difference | Largest correlation-scale difference |
|---|---|---|---|---|
| 95, inflation-equation terms (E1, E2, E4) | 31,145 | 0 | 8.7e-8 | 1.5e-8 |
| 96, varying terms | 47,566 | 0 | 7.1e-9 | 1.2e-9 |
| 97, the score test | 406 | 0 | 1.7e-8 | (none) |

**Pipeline 95.**
- **Specs:** six, as in Section 7.1's row (`infl_prod`, `infl_fxc`, `infl_fxf`, `infl_sq`, `e1`, `diff`). Each runs for ZIP and ZINB under oim, robust, cluster, pw_robust and pw_cluster; `infl_prod` also with the probit link under oim.
- **Edge rows:** y02, y03 and y06, under oim and cluster.
- **Reported, not judged:** of Stata's 33,735 rows, 2,562 are cross-checks (`x_`, `margins` where it applies), 24 are estimability rows (`est_ame`, y02) and 4 are retry rows (`beh_retry`, below). Four `margins` cross-checks of y02 (`x_pm_f1`, ZIP and ZINB under oim and cluster) end with r(111).
- **Unavailable:** one test, on both sides (C-1, below).

**Pipeline 96.**
- **Cases:** script 22's `ordgen` (`lf2`) with Y0's G1 to G5 (g4 spelled out by level, `2.f1#c.x2 3.f1#c.x2`), logit and probit, every SE type.
- **Cross-checks, reported:** `margins` after `ordgen`, and gologit2 with `npl()` (coefficients, log likelihood, margins). gologit2's log likelihoods equal `ordgen`'s to the printed digits in all five specs.
- **Edge row Y12** (`sim_ordinal`, rows 1 to 300, g3's design): 2 rows with a negative fitted probability, the smallest −0.0807728, the same on both sides. Y0's gologit2 run gave 3 rows and −0.052, from its numerically differentiated fit.

**Pipeline 97.**
- **Data:** 97a's (1,000 rows, seed 97100001; zeros: `y_nb2` 244, `y_nb1` 234, `y_few` 37, `y_big` 271, `y_zinb` 474) and `sim_count`.
- **The twelve cases:**
  - readme and lp;
  - nb2, nb1 (NB1 chosen), few, none (q = 1);
  - terms (a product, a square, a factor × covariate and `ln(zpos)` as candidates);
  - miss (970 rows), col (a collinear candidate dropped), deg (a level all positive);
  - big (NB1 unavailable, NB2 chosen);
  - zinb (LM 137.6).
- **The README case reproduces S0:** LM 13.0974 on 6 df, z(_cons) 2.2185.
- **zinbscore:**
  - S0's exact check (judged): 36 values, all passing, the largest relative difference 2.5e-7.
  - The agreement (reported, D-10's bound $10^{-4}$): 54 values, all within, the largest 3.8e-6 (S0: up to 1.1e-5).
  - In case big, zinbscore stops with r(498), recorded as a reported return code: NB1's $P(0)$ underflows there.

**The owner's decisions on Stage A's three choices** (2026-11-27; all accepted):
- **C-1, accepted as done.** A test whose restricted fit has no maximum is recorded as unavailable on both sides.
  - **How:** 95b posts `unavailable = 1` when its refit does not converge. 95c and 96c read Stata's return-code row (quantity `rc`, nonzero, outside the reported blocks) as the same marker, so the comparison requires the two sides to agree on every such test.
  - **At Stage B:** one test is unavailable on both sides: ZINB under oim, spec `infl_fxf`, the inflation term x2 (Tests of Model Terms). Its refit's inflation coefficients for the cell f1 = 3, f2 = 1 diverge ($\pi \to 0$ there).
  - **Why it is useful:** it is exactly what the module blanks with `term_test_unavailable` (standing rule 9).
- **C-2, accepted, with an addition.** 95's LR refits use `t95_tlr`, a copy of `terms_stata_lib.do`'s `tlr` with one change: a failed constrained refit is tried once more from the full fit's estimates (`from()`), at the same tolerances and iteration limit. `tlr` itself is shared by 77 to 85 and stays unchanged.
  - **The addition** (the owner): every test whose refit needed the retry is marked in the reference, in block `beh_retry`, with the first refit's return code (`first_rc`) and the retry's (`retry_rc`, 0 when it converged). 95c lists them.
  - **At Stage B:**

  | Model, SE, spec | Test | `first_rc` | `retry_rc` | Outcome |
  |---|---|---|---|---|
  | ZINB, oim, `infl_fxf` | x2, Tests of Each Variable (its columns in both equations) | 430 | 0 | From `zinb`'s default start, Stata stopped on a ridge (f1 = 3's inflation coefficients near −19 and +18 to +20) at ll −2131.229. From the full fit's estimates it reaches the interior maximum that R reaches, −2131.139 (largest inflation coefficient 2.7, condition number 1.6e3), and the test agrees |
  | ZINB, oim, `infl_fxf` | `inflate:x2`, Tests of Model Terms | 430 | 430 | No maximum from either start: unavailable on both sides (C-1) |

  - **For Y3a:** in each test whose retry converged (here the first row), Y3a must show that the module's own refit reaches the same interior maximum, not the ridge.
- **C-3, accepted.** Spec `e1`'s inflation equation is `ihsw lninc lnhrs x2`, not Y2's first choice, `ihsw lninc lnhrs i.f1`.
  - **Why:** with `i.f1` there, Stata's weighted ZINB stopped on a ridge (f1 = Mid's inflation coefficient near −682, r(430)). It did so from the default start (ll −3251.818) and from the oim estimates (−3253.567), both below the interior maximum that R reaches, −3250.425.
  - **What the variant keeps:** both transformations in both equations (E1), a transformed inflation-only covariate (`lnhrs`) and an inflation-only variable (`x2`, E2).
  - **Factors in the inflation equation remain covered under all five SE configurations** (oim, robust, cluster, pw_robust and pw_cluster, for ZIP and ZINB):
    - by `infl_fxc` (`i.f1` and `i.f1#c.x2`: 4 inflation factor coefficients per fit);
    - by `infl_fxf` (`i.f1`, `i.f2` and `i.f1#i.f2`: 8 per fit);
    - and also by `infl_prod`, `infl_sq` and `diff` (`i.f1`).

**Y02, a finding for Y3a:** see Section 8.3's note. Stata's `margins` marks y02's inflation empty-cell AMEs estimable; Y3a judges the blanks by the module's rule. It is a candidate report to StataCorp, the owner's to decide, not a jamovi upstream report.

**Two smaller choices,** each following a rule or a precedent:
1. **97 drops a collinear candidate by adding columns one at a time,** so the later column goes, as the module's `collinear_columns()` does (INTERACTIONS_SPEC Section 2.7). `_rmcoll` on the whole list had dropped z1 rather than zcol, with the same statistic.
2. **zinbscore's hash is recorded in do-file 97** (above).

**Rerun classes** (rule 10 from 1.1.0), from a trial rerun of Stage A into a second scratch folder (2026-11-27):
- **Byte-identical:** the R references (`r_zi_infl_terms.rds`, `r_ordreg_vary_terms.rds`, `r_zi_score.rds`), 97a's CSV and every comparison CSV (95c, 96c, 97c, `97c_zinbscore.csv`).
- **Equal in value:** every `.dta` (the header's timestamp differs).
- **The Stata logs:** each differs in exactly 9 lines, of 1.1.0's G2 kinds: the log path (twice), opened on, closed on, the run line, `Done`, and the reference-folder, saved and wrote lines.
- **The ado path:** do-files 96 and 97 also print it (`which gologit2`, `which zinbscore`), and it differs when the ado folder differs, as 77's does.
- **At Stage B:** every R reference, comparison CSV and 97a's CSV was byte-identical to Stage A's (95's to the check run made after the retry flag was added).

These are the classes that Y7's "Rerunning the pipeline" subsections record (Section 7.3).

**What Y2 committed.**
- **The references,** in `validation/reference/` and recorded in `SHA256SUMS` in the Y2 commit: `stata_zi_infl_terms.dta`, `r_zi_infl_terms.rds`, `stata_ordreg_vary_terms.dta`, `r_ordreg_vary_terms.rds`, `stata_zi_score.dta`, `r_zi_score.rds`.
- **Beside them:** 97a's `validation/data/sim_zi_score.csv` and `.dta`, and the logs and comparison CSVs in `validation/output/`.
- **The library headers:** the R libraries' headers name the new scripts (rule 15 from 1.1.0). The Stata libraries' headers are unchanged, since `include` and `do` echo them into other pipelines' logs.

**Times** (Stage B, 2:52 to 2:59 PM; the R steps pinned):

| Pipeline | Stata | R | Compare |
|---|---|---|---|
| 97a | | 0.4 s | |
| 95 | 166.8 s | 60.9 s | 4.0 s |
| 96 | 58.6 s | 57.5 s | 7.7 s |
| 97 | 26.4 s | 4.0 s | 0.5 s |

- **In all, about 6.5 min,** against Section 7.7's projection of 30 to 55 min for the three pipelines. Their grids are smaller than those of pipelines 77 and 81, on which the projection rested.
- **Stage A's slowest blocks, timed first:**
  - ZINB `infl_fxf` under oim: 71 s (104 s with C-2's retry);
  - genprobit g3 under oim: 6.1 s in Stata and 1.9 s in R;
  - case big: 3.1 s and 0.7 s.

**Checks.**
- **The serial-number scan** (CONVENTIONS 7) covered every batch log of Y2, the failed runs' included, before each was deleted: no file held the serial number, its line, the licensee line or the organization.
- **The logs:** no `r(###)` error in any of the three.
- **No test file changed in Y2:** the specification's Y2 row names none, and `test-reference-hashes.R` covers the new references.

### 16.2 Y3a result (2026-11-27)

**What Y3a did.** Phase Y3a added terms and transformations to the inflation equation of zero-inflated Poisson and Negative Binomial Regression, through the estimator (Section 4.4 to 4.8) and the coefficient rows of the layer's `.init()` (Section 4.3, by the owner's decision below). It brought E1, E2 and E4 (Sections 3.4 and 3.6) and wrote the inflation half of script 99. E3 and the panel's `inflModelTerms` are Y4's.
- **Reports:** `jamovi_dev\reports\2026-11-27_1605_Y3a.md` (stopped with DECISION NEEDED) and the final report of the same day.
- **Part 0:** `dev-1.3` was pushed at `ff336e1`.
- **Part 1:**
  - CLAUDE.md's list of user-written commands names zinbscore 1.0.2.
  - `validation/r_validation_lib.R`'s header names 1.2.0's scripts (87a to 94), and 1.3.0's 97c and 99.
  - Its list (d), the scripts that load raidermetrics, gains 74c and 86 (the owner's decision 4), and also 61, 67, 73 and 94, each checked to source the library and load the package.

**The owner's decisions after the stop** (2026-11-27). E1-1 needed the layer's coefficient rows: a transformed inflation covariate's row (`eq:inflate|ihs:x2`) had no row to fill. The owner decided:
1. **Option (a).** The layer builds the inflation coefficient rows through `terms_rows()` with the inflation equation's transformations, falling back to `ols_terms()` when the rows are rejected. The AME and MEM rows of an inflation-only covariate are keyed by the variable. `R/countreg_layer.R` joined the files Y3a may change.
2. **Choice 1, the smaller alternative.** Only the plot's boundary branch (`countreg_plot_context`) keeps the count equation's transformations. The plain path keeps its `bad_argument` rejection of a transformation row of neither equation.
3. **Script 99's details** were approved.
4. **List (d)** of `r_validation_lib.R` was fixed (above).

**The estimator** (`R/countreg_zi.R`, `R/countreg_fit.R`, `R/plot_grid.R`, `R/countreg_layer.R`).
- **One design builder:**
  - `countreg_zi_designs()` builds both equations through `terms_design()`, the inflation equation from `inflModelTerms` and its own transformations.
  - `countreg_split_transforms()` splits the transformation rows between the equations (E1).
  - The inflation equation's keys are prefixed `eq:inflate|`. Its `hierarchy`, `term_variable_missing` and `cell_empty` notes carry `equation = "inflate"`.
- **The existence checks:** the separation split (`inflate_separation_split`) covers every inflation column with a value form. An untransformed main effect keeps 1.0.0's data (`variable`, `direction`, `value`, `dep`); any other column adds `term` and `key`.
- **Margins** run through both equations (Section 4.6).
  - The model's variables are those of both records.
  - The effect rows cover both equations' terms.
  - Each inflation square has its `turning_point_inflation` note.
- **Tests:**
  - Tests of Model Terms holds the inflation equation's terms, keyed `eq:inflate|<term>`, with an `equation` column (E4).
  - Tests of Each Variable gains a row for each inflation-only variable, its columns in the inflation equation (E2).
  - A refit with no maximum blanks only its row, with `term_test_unavailable` (standing rule 9).
- `countreg_fit()` gains `inflModelTerms` as its last argument; with main effects only, it gives the same fit as `NULL` (tested).

**Validation against pipeline 95** (`tests/testthat/test-countreg-zi-infl-terms.R`, new: 25 tests, 547 expectations). Every row of every spec, under the decision rule, against both Stata's and R's references:
- **The cases:** ZIP and ZINB; six specs under oim, robust, cluster, pw_robust and pw_cluster, `infl_prod` also with the probit link under oim; edge rows y02, y03 and y06 under oim and cluster.
- **What is compared:** both equations' coefficients and ln α with their variance, the fit, the ratios, the AME, the MEM and its point, the predictive margins, the conditional effects and their differences, and both test tables.
- **The result:** all pass.
- **C-1:** the one test unavailable in the references, `inflate:x2` (ZINB, oim, `infl_fxf`), is unavailable in the module too, blanked with `term_test_unavailable`.
- **C-2's named test:** in the same fit, x2's variable test has a restricted refit that reaches ll −2131.139, the interior maximum, not the ridge at −2131.229 where Stata's first refit stopped. The test requires ll > −2131.229 + 0.05.
- **Y02** is judged by the module's rule (Section 8.3's note). The module blanks exactly the margins that set a row into the empty cell, with `effect_not_identified` and `cell_empty`, and every other value agrees.
- **The messages,** as codes and data for Y4 to render:
  - the product split's term form;
  - `hierarchy`, `cell_empty`, `collinear_omitted` and `term_variable_missing` with `equation`;
  - `log_domain` for an inflation-only covariate;
  - `bad_argument` for a transformation row of neither equation;
  - `turning_point_inflation`;
  - E2's footnote data.

**E1 to E4.** Each difference met in Y3a is one of Section 3.4's or 3.6's:
- **E1-1, E1-2:** the README block `r-equivalent-countzi-terms` and its paragraph were rewritten (Part 3 of the prompt).
  - The block's `refit()` now takes its own starts.
  - Example 2 puts `asinh(x2)` in both equations, with the effect through both.
  - `test-countreg-zi-r-equivalent.R` passes against it (4 tests, 711 expectations).
- **E2-1** (`test-terms-transform.R`): the x2 row of Tests of Each Variable is expected and then dropped.
- **E4-1** (`test-countreg-zi-terms.R`) and **E4-2** (`test-terms-transform.R`): the two inflation term rows (`eq:inflate|cov:x2`, `eq:inflate|fac:2:f1`) are expected and then dropped.
- **E3** was left to Y4, as the prompt says.

**Invariance** (standing rules 8 and 12; rule 7 from 1.1.0, the expected differences written down before the run).
- **The baseline,** on unchanged code (3:51 PM): 74c passed, and 27 was byte-identical to the committed file.
- **After the code** (4:49 to 5:11 PM):
  - **74c:** its cases, leaves and summary were byte-identical to the baseline's. It ran 115 cases: 112 fits and 3 rejected in both trees.
  - **27:** byte-identical to the committed file.
  - **The layer grid:** 14 cases, each through `poissonreg()` and `nbreg()`, against `ff336e1`'s package (a `git archive`). Every printed table and every row key was identical, `zi_infonly` and its plots and elasticities included. The differences were exactly the expected ones:
    - **`vartests_infonly` (E2):** the x2 row. In NB2 under oim that row is blank, with the `term_test_unavailable` footnote, since its refit has no maximum.
    - **`termtests` (E4):** two inflation rows appended. The count rows' printed digits change with the column width. The Equation column itself is Y4's.
    - **`e1_both` (E1):** the inflation row `asinh(x2)`, key `eq:inflate|ihs:x2`.
  - **The test files,** each alone, all passing with stderr empty:

    | File | Tests | Expectations |
    |---|---|---|
    | `test-ascii.R` | 3 | 7 |
    | `test-plots-grid.R` | 11 | 797 |
    | `test-elasticities.R` | 9 | 1,522 |
    | `test-invariance-1-2.R` | 1 | 142 |
    | `test-legacy-1-1.R` | 1 | 1,101 |
    | `test-syntax-roundtrip.R` | 2 | 631 |
    | `test-init-zero-rows.R` | 2 | 6 |
    | `test-diag-headless-1.R` | 9 | 363 |
    | `test-diag-headless-2.R` | 6 | 699 |

  - **The changed files, run earlier (4:10 to 4:48 PM), all passing:** `test-countreg-zi-terms.R` (22, 234), `test-terms-transform.R` (13, 800), `test-terms-auxfit.R` (14, 1,236), `test-countreg-zi-headless.R` (25, 905) and `test-countreg-zi-misc.R` (6, 103).
  - **The new file alone** with `test-ascii.R`: 0 warnings, 797 s.

**Script 99, the inflation half** (Section 7.5; `validation/99_coverage_mc_extensions.R`).
- **Designs:**
  - ZIP and ZINB, each with an inflation product (Y0's D2), an inflation square (D1) and an IHS covariate in both equations (E1).
  - n = 2,000, under oim and robust, 500 replications each, with seeds `99100000 + 1000(k − 1) + r`.
  - The indicators: every coefficient and ln α, the AMEs of x1 and x2, and the conditional effects of x1 at x2 = −1 and 1.
  - The package (`countreg_fit()`) is compared against the script's own reference, built from `zi_r_lib.R` and `terms_r_lib.R`.
- **Timed first** (rule 16 from 1.1.0): about 82 s per replication over the six designs. The square designs took 30 s (ZIP) and 42 s (ZINB); the others 1.5 to 4 s. That projected 45 to 70 min on 16 workers.
- **The profile:** about 15 of a square design's 16 s per fit are spent in `countreg_zi_separation()`, the LP and its Newton restarts. That is 1.0.0's existing search, unchanged.
- **The criterion, stated before the run** (5:18 PM): the package and the reference agree on every indicator, and no replication fails in one implementation only. Coverage is reported, not required.
- **The run** (5:18 to 7:05 PM; pinned, 16 workers):
  - 6,445.6 s, against the projection of 45 to 70 min. The serial timing did not allow for 16 workers on 8 cores. Per replication, the square designs ran 2.8 times slower than their serial timing, the others about 1.7 times.
  - **Passed:** 77,000 indicators, 0 disagreements and 0 failed fits. The largest relative difference between the two implementations' interval bounds was 1.6e-9.
  - **Coverage, reported:**
    - the AMEs, 0.934 to 0.966;
    - the conditional effects, 0.928 to 0.960;
    - the coefficients, 0.920 to 0.968.
  - Its three outputs are in `validation/output/` (`99_coverage_mc_zi_indicators.csv`, `_summary.csv`, `_failures.csv`).

**The full suite,** once, on the phase's final code (7:07 to 7:31 PM; pinned, 16 workers, each read back as High / 65535):
- **Counts:** 1,685 tests, 109,135 expectations, 0 failed, 0 errors, 0 warnings, and 8 skipped, the known 8 (standing rule 5). stderr held only "Starting 16 test processes."
- **The deltas from 1.2.1** (1,660 and 108,522): +25 tests and +547 expectations from the new file, and +66 expectations from the changed files' E2 and E4 checks.
- **Time:** 24.0 min.
- **The phase was one commit,** backed by this suite (standing rule 12).

**Choices made in Y3a,** each with its reason:
1. **The README in Y3a:** Part 3 of the prompt authorized it.
2. **The layer change:** the owner's decision 1.
3. **The boundary-branch filter:** the owner's choice 1.
4. **The data forms Y4 will render:**
   - the `equation` field of the inflation notes;
   - `term` and `key` in the separation split's data;
   - one `turning_point_inflation` note per square;
   - the `equation` column of the term tests.
   
   These follow the count equation's existing forms.
5. **`turning_point_none` keeps its condition:** no turning-point pair in the count equation. So a model whose only square is in the inflation equation gets both `turning_point_none` and `turning_point_inflation`. Y4 may merge them when it renders them.
6. **List (d) was extended** beyond 74c and 86, to every script that loads raidermetrics (above).

**Findings.**
1. **The separation search is slow with an inflation square.** At n = 2,000, a user's ZINB fit with an inflation square takes about 20 s. Almost all of that is `countreg_zi_separation()` (above), 1.0.0's existing behavior, which an inflation square reaches more often. Script 99 is also slower than Section 7.5 projected. *Note (2026-11-27, Y3b):* diagnosed in Section 16.3.
2. **`countreg_layer_key_variable()` returns NA for `log:` and `ihs:` keys.** So the `inflation_not_identified` remedy would not name a transformed inflation covariate. It is outside Y3a's files, and goes to Y4.
3. **In NB2 under oim, `vartests_infonly`'s x2 test is unavailable:** its refit has no maximum. It is blanked by standing rule 9, as designed.
4. **The new test file takes 797 s alone,** against Section 7.7's projection of 2 to 5 min more in the suite.
5. **Y02's estimability in Stata's `margins`:** a candidate report to StataCorp, the owner's to decide (Section 16.1).

### 16.3 Y3b result (2026-11-27)

**What Y3b did.** Two things, in order: a read-only diagnosis of Y3a's finding 1, the slow separation search with an inflation square (it changed no code), then varying terms in Ordered Regression's generalized model in the plain estimator (Section 5), against pipeline 96's references, with the ordered half of script 99. `varyTerms` reaches the panel in Y4.
- **Report:** Y3b's report of 2026-11-27 in `jamovi_dev\reports\`.
- **Part 0:** `dev-1.3` was pushed at `d80d3df`.
- **Part 1:** CLAUDE.md's rule 16 (standing rules from 1.1.0) has a dated note: a parallel run's projection scales the serial time per replication by Y3a's measured slowdown with 16 workers (about 1.7 times for light fits, 2.8 times for heavy ones), or times a short parallel batch.

**The diagnosis of the slow separation search** (read-only; the scripts in `jamovi_dev\y3b_work\sep_diag\`).
- **The steps,** on script 99's design 5 (ZINB, inflation square), replication 1 (seed 99104001), timed in the package (`R/countreg_zi.R:272-301`):
  - the fit took 21.0 s: Newton 7 iterations (condition number 18.4), the ridge search 0.47 s, the separation search 20.1 s;
  - the LP (`lp_cone_support()`, `R/lp_simplex.R:30`), one per zero not yet covered: 697 zeros, 422 solved and 275 skipped as covered, 189,468 pivots (up to 1,258 for one zero), 6.7 s; it found 366 distinct separating vertices;
  - one Newton restart per vertex (`countreg_zi_newton()`, `R/countreg_zi.R:291`): 366 restarts, 669 `ml_newton()` calls (most restarts start where the information is singular, climb with `countreg_zi_climb()`, 303 climbs, and resume), about 13 s. Every restart ended 8 to 324 log-likelihood units below the fit, one at the fit itself: the search returned NULL.
  - For comparison, design 4 (an inflation product) found 8 vertices (LP 0.21 s, 14 Newton calls), design 6 (IHS) 6 vertices.
- **The cause, measured:** with the square of x1 in the inflation equation, a direction is a quadratic in x1, and a concave one is positive only between two adjacent positive rows' values of x1. So every run of zeros between two adjacent positive counts along x1 is "separated" by its own vertex: all 366 vertices separate a run of zeros with no positive row inside its range of x1, 352 have exactly the two adjacent positive rows on their face, 364 have a negative square coefficient (a bump), and the median height of the bump over its zeros is 2.4e-7. The LP's warm start from the previous zero's basis then travels far between unrelated bumps (the pivots), and each bump costs a full ZINB restart. A product makes few such directions; a square makes one per gap.
- **Does the search change verdicts on good fits? Yes.** On `sim_count` itself, ZINB (the default model-based SEs) with x2 squared in the inflation equation converges in 6 iterations, condition number 56.6, largest coefficient 3.1, and the search rejects it (`inflation_not_identified`): 33 zeros separable, the limit (NB2 without inflation on the other rows) at ll −2873.545 against the fit's −2880.288. Script 54's design B, replications 293 (probit) and 404 (logit), are rejected the same way (`test-countreg-zi-edge.R:180-249`). So the search cannot be skipped for fits that look finite and well conditioned; it can only be made cheaper.
- **The click times** (estimator time plus the layer's overhead, measured without the square since `inflModelTerms` reaches the layer in Y4; `sim_count` as jamovi passes it, the analysis's default SEs):

  | Model, n | Square | Today | With prototype 2 |
  |---|---|---|---|
  | ZIP, 2,000 | x1² / x2² | 27.8 s / 25.8 s | 3.7 s / 2.9 s (search) |
  | ZINB, 2,000 | x2² | 32.8 s, then rejected | 4.8 s (search), rejected the same |
  | ZINB, 2,000 | x1² | 1.8 s, rejected before the search | unchanged |
  | ZIP, 500 | x1² / x2² | 2.2 s / 2.3 s | 0.2 s (search) |
  | ZINB, 500 | x1² | 2.8 s, then rejected | 0.3 s (search) |

- **Candidate fixes,** each in `R/countreg_zi.R` (`countreg_zi_separation()`) only:
  1. **The limit bound (prototype 1).** Along a vertex v, the limit's likelihood is at most the model without inflation fitted on the rows with z'v < 0 (each other row's term is at most 0). A restart whose bound is not above the fit's ll + 1e-6 |ll| (the search's own threshold) is skipped. **Checked by a trace of both versions** on every search in the 22 test files that can fit a zero-inflated model and in 74c's 10 zero-inflated cases: **577 searches, every result identical()**, the 5 rejections included; search time 1,180 s → 432 s. Design 5: 19.7 s → 9.9 s. It does not help ZINB on `sim_count` (its bounds stay above the fit).
  2. **Prototype 2,** recommended: prototype 1 with every positive row kept in the bound's fit (a positive count's term is at most its count-model term whatever π is), and, in the search's own order, a vertex skipped when its bound is at or below the best restart found so far (it cannot replace it). **Identical on 14 named cases** (99's square designs, `sim_count`'s eight square clicks, 54's design B, 74c's rejected case), with the click times above; design 5 still takes 10.2 s, the LP's 6.7 s being the rest. It has not yet been through the 577-search trace.
  3. A warm-start order for the LP (successive zeros close together): it would cut the LP's time, but it changes which vertices are found (`skip_covered` depends on the order), so a rejection's direction and count could change. Not prototyped; not recommended without the owner's decision.
  4. Caching the search across the oim and robust fits: it would halve script 99's search time and the tests', but a jamovi click is one fit, and a change of SE type reruns the analysis; across clicks it is the fit cache, last in the owner's order.
  5. Skipping the search for well-conditioned fits: rejected, since it changes verdicts (above).

  The bounds rest on one assumption, stated rather than proved: a restart ends at or below its vertex's limit, as the tests and script 54's ridge file record for every separation found (status "limit"). A restart that climbed to a higher interior maximum would be skipped under 1 or 2; in the trace's 577 searches and the 14 named cases none did.
- **Recommendation:** prototype 2 in Y6 (hardening), checked by the same trace of both versions over every zero-inflated test file and 74c, every result identical(). The owner decides.
  *Note (2026-11-27, the owner's decision after Y3b):* **settled.** Prototype 2 goes into Y6, proved by the full trace of both versions (every zero-inflated test file and 74c), every result identical(); fix 1 is the fallback if any verdict differs. The faster search no longer catches a restart that climbs to a higher interior maximum (the assumption stated above): Y6 must confirm that no test or pipeline relies on that.
  *Note (2026-11-29, Y6; the owner's decision after Y6):* **not adopted, and no speed fix in 1.3.0.** Y6's trace of both versions (643 searches: every zero-inflated test file, 74c's zero-inflated cases and script 99's item 1) found prototype 2 not identical in one search, `test-nbreg-ziscore-edge.R`'s D-8 case: the same rejection, with another limit in its message. The assumption stated above is false: a restart started along one vertex can climb to a limit along another direction, above its own vertex's bound (4 restarts in that search; the old version's best, from vertex 15, ended 2.85 above its bound). Fix 1 rests on the same assumption, so neither bound is sound. No restart ended at a higher interior maximum. `countreg_zi_separation()` stays as at Y5, with a code comment saying why, and a sound speed-up is deferred to the speed work (Section 16.7).

**Varying terms in the estimator** (Section 5).
- **`R/ordreg_fit.R`:**
  - `ordreg_fit()` gains `varyTerms` (last argument): a list of the model's products and squares. A malformed value is rejected with `bad_argument` (`argument = "varyTerms"`), a one-name entry with `vary_term_main` (D-6, W29, data `variable`), an entry that is not one of the model's declared products or squares with `vary_term_not_in_model` (D-6, W28, data `variables`, `label`).
  - The INFO `vary_component_parallel` (decision 7, W1): for each varying term (an entry repeated in either order counts once) and each of its variables whose main effect is in the model but not in `vary`, with data `variables` (the entry), `label` (the term's label in the model) and `variable`, as the `hierarchy` note's data.
  - The varying columns: line 165's statement is unchanged (pipelines 74 and 74b's tracer, which matches the next statement, still finds exactly one step), and a second statement adds the terms' columns through `ordreg_vary_keys()`.
  - The separation pairs' term form (W25, W26): `ordreg_vary_term_pairs()` adds `term_key` and `term_label` when a listed column belongs to a varying product or square, and leaves 1.2.1's pairs unchanged otherwise.
  - `vary_term` keeps its code and data; its text (W27) is the layer's, in `R/terms_layer.R`, for Y4.
- **One rule, `ordreg_vary_keys()`,** used in `ordreg_fit()`, `ordreg_gen_plot_context()` and `ordreg_plot_context()` (`R/plot_grid.R`), `ordreg_diag_design()` (`R/diag_link.R`), `dl_context()` and `dl_link()` (`R/diag_layer.R`), and the layer's rows (`R/ordreg.b.R`). With `keys` NULL it answers, from the options alone, whether the model is generalized (the link test and the plot context's choice). The plot contexts and the link test's design take `varyTerms`; the layer passes it once the option exists (Y4).
- **Slip 5** (Section 12) is corrected: `R/ordreg.b.R:11` names `jamovi/js/ordreg.js`.
- **Margins, Brant, the constraint test, tests and turning points** needed no code: margins per category, the term and variable tests and the constraint test run through `vary_keys` (Sections 5.5 and 5.7), Brant is unchanged, and a varying square draws `turning_point_not_monotone` as before.
- **The README's R equivalent block** (Section 5.8) is left for Y4: its test compares the block with the analysis, which takes `varyTerms` only from Y4.

**Validation against pipeline 96** (`tests/testthat/test-ordreg-vary-terms.R`, new: 17 tests, 335 expectations; 27 s alone).
- **The cases:** g1 to g5, logit and probit, oim, robust, cluster, pw_robust and pw_cluster, each against both references: the coefficients in the equation form and their variance, the fit, the odds ratios, the AME and MEM of each category and the MEM's point, the predicted probabilities by f1's level, the conditional effects and their differences, the constraint test, and the term and variable tests. **93,780 values judged (46,890 against each reference), 0 failures;** the largest relative difference 7.1e-9, the largest on the correlation scale 1.2e-9. No margin is blank.
- **Edge row Y12:** the coefficients and the fit agree with both references; 2 rows with a negative fitted probability, the smallest −0.0807728, and `negative_probabilities` with n = 2, unchanged.
- **The codes and data for Y4:** `vary_component_parallel` (g1: x1 and x2; g4: f1 and x2; g5: x1 once; none when the components vary), `vary_term_not_in_model`, `vary_term_main`, `bad_argument`, `vary_term` unchanged, the term form of `separation_vary` (a product separating threshold 1) and of the combination's pairs, Brant identical to the proportional odds fit's, `ordreg_vary_keys()` against 1.2.1's statement, the plot context reproducing the fit's AME of x1 in each category (g1, g4, g5), and no link-test design with varying terms.

**Invariance** (`varyTerms` empty; the expected differences, written before the runs: none).
- **74c:** cases, leaves and summary byte-identical to a baseline run on `d80d3df`'s code (115 cases).
- **27:** byte-identical to the committed file.
- **The layer grid:** 22 `ordreg()` cases (the proportional odds and generalized models, every table, each SE type and weights, the link test with and without `vary`, the plots and elasticities, terms, a transformation) against `d80d3df`'s package (a `git archive`): printed text, row keys and image states identical() in all 22.
- **Script 99's item 1:** a 4-replication run of the restructured script gave indicator, summary and failure files byte-identical to the same run of `d80d3df`'s script.
- **The test files, each alone, all passing, 0 warnings:** the 23 Ordered Regression and shared files (the ordreg files, `test-plots-grid-ord.R`, `test-plots-render.R`, the diagnostics, elasticities and terms files) with `test-invariance-1-2.R` (142), `test-legacy-1-1.R` (1,101), `test-syntax-roundtrip.R` (631) and `test-init-zero-rows.R`; the only skips the 4 known in `test-ordreg-parity-stata.R`.

**Script 99, item 2** (Section 7.5).
- **The design:** Y0's G1, the generalized ordered logit with x1 × x2 varying and x1, x2 parallel, J = 5, n = 2,000, x1 and x2 standard normal, f1 three equiprobable levels; the true values G1 fitted to `sim_ordinal` by `terms_r_lib.R`'s `tm_ord_fit()`, rounded to four decimals (adjacent indices cross only where |x1 x2| exceeds 24); oim and robust; seeds 99106000 + r. The items: the four parallel coefficients, the product's coefficient at each threshold, the thresholds, and the AME of x1 on each category. The reference: `tm_ord_fit()`, `tm_ml_vcov()`, `tm_ord_model()`, `tm_item_cov()` and `tm_block()`.
- `RAIDERMETRICS_99_PART` runs one item ("zi" or "ord"); unset, both. Item 1's code is unchanged but for its indentation.
- **The criterion, stated before the run:** the package and the reference agree on every indicator, and no replication fails in one implementation only; coverage is reported, not required.
- **Timed first** (Part 1's note): 32 replications on 16 workers took 8.6 s, projecting about 1 min.
- **The run** (pinned, 16 workers; stderr empty): 48.3 s. **Passed:** 17,000 indicators, 0 disagreements, 0 failed fits; the largest relative difference between the bounds 6.6e-9. Coverage, reported: the coefficients 0.928 to 0.964, the thresholds 0.934 to 0.952, the AMEs 0.942 to 0.962. The same run with 3 workers gave byte-identical files.
- **Outputs** in `validation/output/`: `99_coverage_mc_ord_indicators.csv`, `_summary.csv`, `_failures.csv` (header only). Nothing else reads them.

**The full suite:** once, on the phase's final code (9:43 to 10:08 PM; pinned, 16 workers, each read back as High / 65535): 1,702 tests, 109,470 expectations, 0 failed, 0 errors, 0 warnings, and 8 skipped, the known 8. stderr held only "Starting 16 test processes." The deltas from Y3a (1,685 and 109,135) are the new file's 17 tests and 335 expectations. Time: 24.5 min.

**Choices made in Y3b, and the stop.** Y3b stopped before its commit: five of its own choices could have been made differently, past standing rule 4's three. They await the owner:
*Note (2026-11-27):* the owner accepted all five as made, and Y3b was committed as `1b84b27`.
1. **Script 99's item 2 true values:** G1 fitted to `sim_ordinal` by `tm_ord_fit()`, rounded to four decimals.
2. **Its draws and estimand:** x1 and x2 standard normal, f1 equiprobable and n = 2,000, as in item 1; indicators beyond Section 7.5's AMEs (every coefficient and threshold), as in Y3a's approved details.
3. **The term form's data:** `term_key` and `term_label` in the separation pairs, only when a term's column is listed, so that 1.2.1's pairs stay identical.
4. **`vary_component_parallel`'s data and scope:** the `hierarchy` note's form; every `varyTerms` entry in the model, whether or not its columns are identified; a repeated entry counts once.
5. **`bad_argument` for a malformed `varyTerms`,** as for `modelTerms`.

Within the decision budget: `ordreg_vary_keys()` with `keys` NULL for the sites that ask only whether anything varies (one function, not two); `RAIDERMETRICS_99_PART` and the output names.

**Findings.**
1. **Pipeline 74's tracer no longer finds `countreg_zi_fit()`'s step.** `validation/74_capture_design.R:87` traces the statement starting `notes <- prep$notes`; since Y3a it is in `countreg_zi_designs()` (`R/countreg_zi.R:420`), so 74's `find_steps()` finds 0 steps in `countreg_zi_fit()` (1 at `release-1.2.1`), and script 74 would stop at the gate ("0 steps of countreg_zi_fit() start with …"). 74b's recorder reads `prep_z`, `Z` and `terms_z` from that frame. Outside Y3b's files; the owner's to place (a DECISION NEEDED in the report).
   *Note (2026-11-27, after Y3b's commit):* the gate does not rerun 74 or 74b (INTERACTIONS_SPEC.md Section 9.6, "Why 74 and 74b are not rerun"), so the statement that script 74 would stop at the gate was wrong. A check of every validation script that traces module internals found only 74 and 74b; on the current tree each pattern finds 1 step except `countreg_zi_fit()`'s `notes <- prep$notes` (0), and `notes <- dz$notes` (`R/countreg_zi.R:685`, after `prep_z`, `Z` and `terms_z` are set) finds 1. A rerun of 74b today would fail by construction: its tests mode would capture 128 test files against the 71 with calls in X2's capture, 24 of them now passing declared terms. What to do with the two scripts went back to the owner.
   *Note (2026-11-27, the owner's decision (a)):* both scripts' `countreg_zi_fit()` pattern now reads `notes <- dz$notes`, and their headers say they were 1.1.0's one-time capture checks, not rerun at gates. On the tree of the commit that made the change, every pattern of both scripts finds exactly one step (`panelreg_fit()` three, `countreg_zi_fit()` one, `ordreg_fit()` one) and every traced function exists. **The trial:** 74b's tests mode on the files that hold X2's zero-inflated test cases (`RM_CAPTURE_TEST_FILTER`; serially, with `TESTTHAT_PARALLEL=false`, since the suite's parallel workers do not start under the capture's profile), 10:22 to 10:31 PM, 515 s: 9 files, 142 tests, 9,282 expectations, 0 failed, 0 errors, 0 warnings, every trace check passed. In X2's 66 zero-inflated cases it made 286 inflation records, X2's 286 calls: all 117 of X2's (case, key) pairs were recorded again, none missing and none extra, and all 32 inflation designs are identical() to X2's capture (`jamovi_dev\x3_capture_1_0_0\`) in value, value SHA-256, inputs and status. The 23 records of cases added since X2 were counted, not judged (`jamovi_dev\y3b_work\trial74b\cmp74b.R`).
2. **The slow search** (above): a ZIP click with an inflation square on `sim_count` waits about 26 to 28 s, and ZINB with x2² waits 33 s before its rejection.
3. **Stray `Rplots.pdf`:** the layer grid's two runs (the `d80d3df` baseline, 9:14 PM, and the patched tree, 9:22 PM), whose plots draw to R's default device from the repository root, each left one there; both were deleted, neither committed.

### 16.4 Y3c result (2026-11-27)

**What Y3c did.** The score test for zero inflation in the plain estimator (Section 6), validated against pipeline 97, and the guard's Monte Carlo (pipeline 98) under Section 7.4's criterion, which chose the guard. The jamovi layer, the option's panel and every message's text are Y4's.
- **Reports:** Y3c's report of 2026-11-28 (12:24 AM) and the report on the owner's decisions of 2026-11-28, in `jamovi_dev\reports\`.
- **Part 0:** `dev-1.3` was pushed at `5935b46`.

**The estimator** (`R/countreg_ziscore.R`, new; hooks in `R/countreg_fit.R` and `R/countreg_zi.R`).
- **`countreg_fit()`** gains `ziScore` (last argument): TRUE adds the element `ziscore` and the test's notes; FALSE leaves every output as before. NB2 only: with `model = "poisson"` it is rejected (`bad_argument`). With the test on, the inflation boxes are its candidates, so `inflation_ignored` does not fire, and an inflation-only candidate's transformation is the test's, not the count equation's (decision 17).
- **The statistics** (Section 6.3), from S0's closed forms: U, the expected information (E[S2] in Lawless's survival form over the tail-mass grid), V, LM, z(intercept), each column's one-step z, and each term's joint chi2 (S0-7).
- **The baseline** (S0-2): NB1 fitted by Newton on its analytic derivatives (`countreg_nb1_eval()`, `countreg_nb1_fit()`), the larger log likelihood chosen, NB2 on a tie; NB1 unavailable when not converged or when its P(y = 0) underflows.
- **The rows** (S0-3): off, the tables keep their rows and the test runs on the rows where every candidate is observed, the analysis's NB2 fit reused when the rows are the same and refitted otherwise (`ziscore_rows`); on, the zero-inflated analysis's rows, its identified inflation design and its fit without inflation, after the zero-inflated fit (a rejection rejects the analysis, D-8).
- **The table** (S0-e, D-7): the joint row, the intercept's z, each term's joint row when it has two or more columns, and each column's z; collinear candidates left out (`collinear_omitted`), their rows marked omitted.
- **The codes:** `ziscore_test`, `ziscore_baseline`, `ziscore_multiple` (two or more candidate columns, D-15), `ziscore_negative_intercept`, `ziscore_guard`, `ziscore_rows`, `ziscore_nb1_unavailable`; the INFOs `ziscore_weights`, `ziscore_se`, `ziscore_boundary`, `ziscore_level_degenerate`; and `ziscore_unavailable` for an auxiliary failure (standing rule 9).
- **The guard** (Section 6.7): `countreg_ziscore_guard_rule`, fewer than 10 observed zeros (below); when it fires, every statistic stays and the p-values are blank.

**Validation against pipeline 97** (`tests/testthat/test-nbreg-ziscore.R`, new: 13 tests, 71 expectations). The twelve cases, each against both references: the fit block, the chosen baseline's table, both baselines' joint and intercept rows (the baseline not chosen from the module's own functions on the test's inputs), and the guard statistics. **812 values judged (406 per reference), 0 failures;** the largest relative difference 1.7e-8. zinbscore's rows are cross-checks only (D-10). **The README case** reproduces S0: LM 13.0974 on 6 df, z(intercept) 2.2185.

**The codes** (`tests/testthat/test-nbreg-ziscore-edge.R`, new: 15 tests, 109 expectations): W2 to W12, each from a case built to trigger it with its data checked; D-7's joint rows; D-8's rejection; D-15's count; the tables unchanged with the test on; the zero-inflated path equal to the plain path on the same rows; the argument's checks; `ziscore_unavailable`; NB1's derivatives against central differences; the guard at, just below and just above its threshold.

**Invariance** (`ziScore` FALSE; the expected differences, written before the runs: none). 74c byte-identical to the run on `1b84b27`'s `R/`; 27 byte-identical to the committed file; the count layer grid (Y3a's 14 cases, `poissonreg()` and `nbreg()`) identical in printed text and row keys to `5935b46`'s package; every tracer pattern of 74 and 74b one step; 40 Poisson, Negative Binomial and shared test files, `test-invariance-1-2.R`, `test-legacy-1-1.R` and `test-syntax-roundtrip.R` among them, all passing with 0 warnings.

**Pipeline 98, the guard's Monte Carlo** (`validation/98_mc_zi_score_guard.R`, `mc_run()`).
- **The criterion,** Section 7.4's, copied verbatim before the run.
- **The design:** Section 7.4's 23 cells x 2,000 replications; in cells 1 to 21 the count equation 0.3 x1 - 0.25 x2, so that the zeros series has Section 7.4's P(y = 0) of about 0.01 (median 3, 9, 28 and 75 zeros); the clustering cells on script 44's process.
- **Timed first:** 32 replications of cells 19, 15 and 16 on 16 workers (5.7, 4.5 and 6.1 s), projecting 25 to 45 min. **The run:** 816 s, pinned, 16 workers; 46,000 replications, every test computed. With 3 workers, cells 1, 16 and 22 gave identical indicator and column rows.
- **The guard chosen: n0 < 10.** 53 of the 58 guards pass; the five n0 < 40 guards fail in cell 4 (mean 18), size 0.075 on 1,000 let through, 0.60 Monte Carlo SEs above 0.07. Five guards blank no replication of the sim_count-like cells (n0 < 10, n0 < 20, E0 < 10, E0 < 20, n_eff < 10); the tie rule chose n0 < 10 (the simpler statistic; then 3,073 blanked in all against n0 < 20's 4,092). Its sizes in the 19 decisive cells: 0.0345 to 0.0640. It blanks only in the zeros series: 1,998 of 2,000 replications of cell 16 (median 3 zeros) and 1,075 of cell 17 (median 9), both then not decisive. Without any guard every non-clustering cell's size lies within 0.030 to 0.064.
- **Clustering:** with the cluster factor (cell 22) size 0.0775 (Wilson 0.067 to 0.090), outside the bounds; without it (cell 23) 0.0545. **The README needs the clustering caveat** (Section 6.10); its wording is Y7's.
- **Outputs** in `validation/output/`: `98_mc_zi_score_guard_indicators.csv` (one row per replication), `_guards.csv` (one row per guard and cell) and `_columns.csv` (one row per cell and candidate column: the replications with the column's z, its rejections at 5% and their rate; 115 rows). Each column's rejection rate lies within 0.0185 to 0.061 in the non-clustering cells and 0.045 to 0.0575 in the clustering cells.
- **The columns file's form** (the owner's decision 3, 2026-11-28). The first run wrote one row per replication and column (12.5 MB). The script now writes the per-cell summary, and was rerun with nothing else running (10:45 to 10:56 AM on 2026-11-28; 675 s, pinned, 16 workers): the indicator and guards files were byte-identical to the first run's, and the summary equals the one computed from the first run's per-replication file in all 115 rows.

**The README example** (Section 6.10) with the module: on `late_payments_zi`, NB2 chosen (ll -2887.80 against NB1's -2943.57), joint chi2(6) = 13.10, p = 0.042; z(intercept) 2.22; x2 z 2.42 (p = 0.015); x1 0.78; w -0.19; f1 chi2(2) = 0.20, p = 0.91; zeros expected 1,096, observed 1,112. On `late_payments`: chi2(6) = 2.09, p = 0.91, nothing flagged. S0's numbers, exactly.

**The full suite:** once, on the phase's final code (11:55 PM to 12:22 AM; pinned, 16 workers, each read back as High / 65535): 1,730 tests, 109,650 expectations, 0 failed, 0 errors, 0 warnings, and 8 skipped, the known 8. stderr held only "Starting 16 test processes." The deltas from Y3b (1,702 and 109,470) are the two new files' 28 tests and 180 expectations. Time: 27.5 min.

**Choices made in Y3c, and the stop.** Y3c stopped before its commit: seven of its own choices could have been made differently, past standing rule 4's three (the report's DECISION NEEDED). **The owner's decisions (2026-11-28):**
1. The seven choices accepted as made: (a) the table's data form for Y4; (b) `ziscore_unavailable`, whose wording goes on Y4's list of texts for the owner's approval; (c) `ziScore` with `model = "poisson"` rejected; (d) with probability weights only `ziscore_weights`; (e) NB1's boundary as defined above; (f) pipeline 98's design details; (g) NB1's log likelihood kept in the baseline note's data when its P(y = 0) underflows.
2. The comment-only change to `validation/r_validation_lib.R`'s header, naming script 98 (rule 15 from 1.1.0), accepted.
3. Option (a): the columns file replaced by the per-cell summary (above, "The columns file's form").

The commit follows these decisions. `R/` and `tests/` were unchanged since the full suite began (no file in either newer than its start), so it was not rerun.

### 16.5 Y4 result (2026-11-28)

**What Y4 did.** The jamovi layer of the three analyses: the options, panels and results of Sections 4.1 to 4.3, 5.1 and 5.2, and 6.1 and 6.2; the JavaScript helper generalized to two Model Builders and `ordreg.js`'s terms supplier; every code of Y3a to Y3c rendered with its Section 14 text; the analyses at 1.3.0; the headless tests, the syntax round trip's 1.3.0 cases, `test-legacy-1-2.R` and the README's R equivalent blocks; built and installed in 2.7.41, with the targeted UI items of Section 8.4. It stopped before its commit: its own choices exceed standing rule 4's three (the report's DECISION NEEDED).
- **Report:** Y4's report of 2026-11-28 in `jamovi_dev\reports\`.
- **Part 0:** `dev-1.3` pushed at `4606206`; the session on the console from 11:14:54 AM.

**The risks of Section 13, checked first** (a probe module of the panels only, `y4probe`, in both series; removed after, `%APPDATA%\jamovi` restored identical):
1. **Risk 1, the second Model Builder:** (a) the installed schema accepts the `Supplier` in a `Label` in a `CollapseBox` (the probe compiled); (b) two builders with `transferAction: interactions` and `higherOrders: true` work in one panel (Interaction in each); (c) `inflCovs_changed` and `inflFactors_changed` fire (the inflation supplier and main effects follow the boxes); (d) the power box gives the inflation equation's square; a removed variable takes its terms; a reopened file keeps the inflation terms (the square drawn as x²), and an added variable is appended. Identical in 2.7.41 and 28.14.
2. **Risk 3, the `varyTerms` supplier:** filled from Model Terms' products and squares, a product, a square and a factor × covariate product moved into the box, and the box kept in step when a term leaves Model Terms or its variable leaves Covariates. Identical in both series. **Finding:** a plain `Supplier` takes no `populate` property (the installed `uictrlschemas.yaml`, lines 457 to 480); Section 5.2's `populate: manual` was dropped, which changes nothing (a `Supplier` is always filled by code).
3. **Risk 4, the Transformations rows from two boxes:** one row per covariate, Covariates first, then the inflation-only covariates; a row kept when its covariate moves between the boxes, dropped only when it leaves both. Both series.
4. **Risk 5, the Equation column:** `visible: false` in the YAML, shown by the layer, grouped (Count, Inflation), hidden again with Zero-inflated model off. Both series.

**The layer** (YAML, `jamovi/js/terms_helper.js`, `poissonreg.js`, `nbreg.js`, `ordreg.js`, `R/countreg_layer.R`, `R/terms_layer.R`, `R/ordreg.b.R`; `jmvtools::prepare()` rewrote only the three analyses' headers). Every W1 to W30 text is used word for word; the texts the specification does not have are proposed in the report.

**Defects found and fixed in Y4:**
1. `countreg_zi_fit()` stopped with "'names' attribute [1] must be the same length as the vector [0]" for a zero-inflated model with an intercept-only inflation equation and Tests of Model Terms (Y3a's E4 code; `R/countreg_zi.R`, guarded). The table is 1.2.1's again.
2. The count equation's rows in `.init()` were built with every Transformations row, so a transformed inflation-only covariate beside a transformed count covariate (or a count product) gave "Table$setRow(): rowKey 'ihs:x1' not found" (found by the targeted item Y3). They take the count equation's transformations now.
3. Ordered Regression's Threshold column (coefficients, odds ratios) was bound to `vary` only, so varying terms alone showed threshold rows without labels (found by the targeted ordreg item). `.init()` shows it with varying terms.

**Tests** (each new or changed file alone with `test-ascii.R`, 0 warnings): `test-countreg-zi-infl-layer.R` (new, 11 tests, 129 expectations), `test-nbreg-ziscore-layer.R` (new, 7, 60), `test-ordreg-vary-terms-layer.R` (new, 5, 23), `test-legacy-1-2.R` (new, 1, 1,369: release-1.2.1's own package on every 1.0.0 to 1.2.0 syntax setting, every table identical, the new table hidden), `test-syntax-roundtrip.R` (Section 8.2's four cases and a check that each 1.3.0 option is written), `test-countreg-zi-headless.R` (E3-1), `test-init-zero-rows.R`, `test-countreg-zi-r-equivalent.R`, `test-ordreg-r-equivalent.R`.

**The README's R equivalent blocks:** the inflation-equation product (Section 4.9: f1 × x2, not x1 × x2, which has no maximum in NB2 with probability weights; proposed to the owner), the score test's base-R block (Section 6.11; the README example and pipeline 97's NB1 case), the varying product with `clm(nominal = ~ x1:x2)` (Section 5.8; scores written out, as sandwich's `estfun()` does not handle nominal effects), and the `vary_term` bullet (slip 4).

**Invariance** (every new option off, against `4606206`; the expected differences written first): 74c identical but for its log's own folder line; 27 byte-identical; the ordered layer grid identical in 22 of 22 cases; the count layer grid identical except `termtests` (the Equation column, E4), `vartests_infonly` (W19, E2), Negative Binomial Regression's `plain_ignored` (W30, E3) and the new `zi_icept_termtests` (defect 1); every tracer pattern one step; `test-invariance-1-2.R` and `test-legacy-1-1.R` pass.

**The full suite:** once on the code before the targeted items' fixes (12:41 to 1:06 PM: 1,756 tests, 111,901 expectations), and again on the final code after them (2:21 to 2:46 PM; pinned, 16 workers, each read back as High / 65535): 1,757 tests, 111,912 expectations, 0 failed, 0 errors, 0 warnings, and 8 skipped, the known 8. stderr held only "Starting 16 test processes." Time: 24.3 min. The deltas from Y3c (1,730 and 109,650) are the four new files' 24 tests and the changed files' tests and expectations.

**Build and UI (2.7.41):** built and installed three times (hard rules 2 and 7), the last `Built:` 2026-11-28 20:19:03 UTC; 54 entries, `raidermetrics` the only package, no development-only file, no `temp/` leftover. The runner gained `infl_interaction` and `infl_square` (`uitest/lib/jamovi.mjs`, `uitest/run.mjs`), and seven existing steps name the margins plot's supplier as 6 (each panel gains a supplier before it). The ordreg item file in full (the runner's change checked on one file): every existing item passed; the new item's four failures were defect 3, and the item passed (13 of 13) after the fix. Negative Binomial Regression's Y9 with V3 and V6: 24 of 24. Poisson Regression's Y1, Y3, V4 and V7: 28 of 30; Y3 passed after defect 2's fix; **Y1's square step failed** (the runner's Main Effects click on the inflation builder's menu after an interaction did not take; the control itself was verified by the Part 2 probe and a direct probe). `%APPDATA%\jamovi` restored identical (1,757 files); the 2.7.41 build left installed.

**The owner's decisions (2026-11-28):**
1. Choices A to N accepted as made.
2. P1, P4, P5, P6 and P7 approved as proposed; P2 and P3's no-row form approved with the owner's edits (Section 14, "Texts added in Y4"). The two strings were changed in `R/countreg_layer.R` and their expected copies in `test-countreg-zi-infl-layer.R` and `test-nbreg-ziscore-layer.R` (a search of the repository for the old wording found no other copy), and the "proposed in Y4" markers in comments and test titles now read "approved 2026-11-28". Only the files that check these texts were rerun, each alone with `test-ascii.R` (4:15 to 4:18 PM): 11 tests and 129 expectations, and 7 and 60, as before, 0 failed and 0 warnings. The full suite was not rerun (the owner's word: the change is two strings, and the final suite stands for the rest).
3. The fix of defect 1 in `R/countreg_zi.R` accepted.
4. Option (a): Poisson Regression's Y1 keeps its square step; the runner's click is fixed in Y5.

*Note (Y5, 2026-11-28):* Y5 found that decision 4 could not be carried out as stated: the square was refused by jamovi's own Model Builder, not by the runner's click. The owner chose again, and the square moved to item Y2 (Section 16.6).

While these were applied, `tests/testthat/test-countreg-zi-r-equivalent.R` was found to hold a raw carriage-return byte in the score block's `sub("\r$", ...)` (Y4's patch script wrote the escape as the byte itself), so Git took the file for binary and would have committed it with CRLF endings. The byte was replaced by the escape `\r`, which R reads as the same string. In that repair the working copy was overwritten by mistake; it was rebuilt from `4606206` by replaying Y4's three recorded edits, and matched the lost file in size (14,386 bytes), carriage returns (251) and the stray byte's place before the escape was written. The file was then rerun alone with `test-ascii.R`: 5 tests, 957 expectations, 0 failed, 0 warnings.

### 16.6 Y5 result (2026-11-28 and 29)

**What Y5 did.** It wrote Section 9.1's click-through items in the three item files, saved Section 9.2's legacy files, and ran the three files whole in both series. One runner change was needed, in `uitest/lib/jamovi.mjs` (below). `R/`, `tests/`, `jamovi/` and `uitest/run.mjs` are as Y4 committed them, and so are the other eight item files.
- **Reports:** Y5's reports in `jamovi_dev\reports\`: the stop in Part 2 (2026-11-28, 4:43 PM) and the final report (2026-11-29).
- **Part 0:** Y4's rebuilt test file was checked. `git diff 4606206 80c5389` holds Y4's three recorded edits and the `\r` escape, and nothing else; replaying the edits confirmed it. `dev-1.3` was pushed at `80c5389`. The session was on the console from 4:24:58 PM, and again from 6:37:26 PM after the stop.
- **Part 1:** the legacy files were saved from the `release-1.2.1` build, with their hashes in Section 9.2. The gate's legacy files become 28 (CLAUDE.md, standing item (c), dated note).

**A jamovi defect, found in Part 2.** Y4's Poisson Y1 added w² through the inflation builder's power box after the product x2 × w. The step failed, and Y4 put it down to the runner's click. It is jamovi's own Model Builder:
- **The cause.** jamovi's client compares a new term with each term in the list (`_areItemsEqual` in the term format, `analysisui-*.js`, the same code in 2.7.41 and 28.14). It moves its search cursor only when it finds a match at the cursor. So `[w, w]` compared with `[x2, w]` matches the `w` at index 1 twice and counts as equal. The list's `valueFilter: unique` (`testValue_unique`, which calls the comparison with the new term first) then drops w² as a duplicate of x2 × w, silently: no option change is sent.
- **The rule:** a square v² cannot be added once a product with v in second place is in the list. Adding the square first, or selecting v first for the product (w × x2), works.
- **Where:** every Model Builder of every analysis, in both series, since 1.1.0. Probes in 2.7.41 checked the count builder and the inflation builder:
  - with x1 × x2 in the list, x2² is refused and x1² accepted;
  - with w × x2 in the list, w² is accepted and x2² refused.

  It is not a module defect, and no existing item meets it: X2 and X6 square on a model without a product.
- **The owner's decision (2026-11-28), option (a):** Poisson Regression's Y1 keeps its interaction and removal steps. The square becomes item Y2 in both count files, entered before the product, with sources fitted on the terms in the order entered.
- **Follow-ups for later phases:**
  1. Y7: a README note for students: add a square before any product containing its variable, or select that variable first.
  2. A candidate upstream report in REVIEWERS.md, filed with R10.
  3. A probe for the jamovi-release watch, so that the README note can be removed once jamovi fixes the comparison.

**The runner change** (`uitest/lib/jamovi.mjs`, `builderAction()`, only the branch for a builder other than the count model's, `supplier !== 'Predictors'`).
- **The failure.** In 28.14's first full run, Poisson Y2's second step (x2 × w after w²) sent nothing: 8 of 819 checks failed, all in that step.
- **The cause.** Y4's path for the inflation builder makes one click on the actions button, then a forced click on the item. Probes in 28.14 showed that the button's first click does not always show the menu. A hidden menu lies over the variable lists, so the forced click lands on whatever lies beneath its item:
  - before any builder action, a layout cell, and the action still takes;
  - after the square, the terms list is one row longer, so the click lands on a list item. That changes the selection, and Interaction is disabled.
- **The fix.** The button is clicked until its menu shows, at most four clicks of 500 ms each, as the count builder's path does; a menu that does not show is still clicked through, as before. The second click showed the menu. The 500 ms keeps the action inside the pacing's 5 s: a first version with 1.5 s per click left four steps "without a request".
- **Scope.** Only `infl_interaction` and `infl_square` reach the changed branch (`uitest/run.mjs`, `INFL_BUILDER`), so the other eight item files and the ordered file are unaffected. Read after the change, the count builder's path (`supplier === 'Predictors'`) is unchanged.
- **Byte safety.** The file holds a raw 0xA0 byte and is CRLF in the working copy. It was edited by a script that wrote a new file, checked it (one block replaced, every other byte the same) and only then replaced the old one.

**The items** were checked against Section 9.1 item by item before the full runs (rule 9 from 1.1.0). There are 26 new items. Y4's five targeted items (Poisson Y1 and Y3, Negative Binomial Y9, Ordered Y1) stay as Section 9 items (Section 8.4).

`clickthrough_poissonreg.yaml` (50 to 56 items):
- **Y1:** its square step moved to Y2.
- **Y2:** w² through the power box, then x2 × w, then Turning points (`turning_point_inflation`).
- **Y3:** unchanged.
- **Y4:** `hierarchy`'s inflation form.
- **Y5:** conditional effects of x2 at values of w, an inflation-only moderator, through x2 × w, and their differences.
- **Y6:** Tests of Model Terms with the Equation column and the inflation rows; Tests of Each Variable with w (E2), and both footnotes.
- **Y7:** `legacy_1_2_1_poissonreg_zi` reopened: E1's asinh(x2) in both equations, and the inflation terms at their default.
- **Y8:** syntax mode, `inflModelTerms = ~ x2 + f1 + w + x2:w`, run in R.

`clickthrough_nbreg.yaml` (49 to 63 items):
- **Y1 to Y8,** as in Poisson Regression, with two departures forced by the data:
  - **Y2 checks the rejection** `inflation_not_identified` after the square, because no NB2 zero-inflated model with an inflation square has a maximum on `sim_count` (Y4's choice H; w² and x2² checked again in Y5).
  - **Y3's covariate in both equations is x2, after w is removed.** x1 IHS in both equations has no maximum, and neither has x2 IHS beside w, whether w is untransformed, IHS or log.
- **Y9:** the always-shown footnotes added (W2, W3 and W4), with the joint row's df and a level's z.
- **Y10:** the test with Zero-inflated model on.
- **Y11:** the test hidden under robust SEs (W10), then with weights (W9 alone).
- **Y12:** the guard, on `yfz`: the zeros of `late_payments` kept in the first 10 rows, 7 zeros, computed in jamovi and by `transform()` in the item's data. Every statistic is shown, with no p-values (W6).
- **Y13:** w's cells 1 to 5 cleared: W7, and the NB2 tables as without the test.
- **Y14:** generated NB1 data (seed 55301027, 1,000 rows), through the item file's `generated` section and `open_generated`: the NB1 baseline and W3's NB1 form.
- **Y15:** W30 with both checkboxes off, gone once the test is ticked.

`clickthrough_ordreg.yaml` (41 to 47 items):
- **Y2:** `vary_component_parallel` for each variable of a varying product, then only x2's once x1 varies.
- **Y3:** a varying square.
- **Y4:** two varying terms, one removed from Model Terms and the other kept.
- **Y5:** AMEs and MEMs on each category through a varying product.
- **Y6:** syntax mode, `varyTerms = ~ x1:x2`, run in R.
- **Y7:** `legacy_1_2_1_ordreg` reopened: `vary` and its results unchanged.

Two further points:
- A box or supplier reads a square as "w 2", because jamovi draws the power as a superscript. The tables' labels are `w²`.
- `uitest/expected.R` alone over the three files: 0 source errors (3.9 min).

**Targeted development runs (2.7.41):**
- Poisson Y1, Y2 and Y4 to Y8: 76 of 78. The two failures were box checks of the square, fixed to "w 2"; Y2 then passed 19 of 19.
- Negative Binomial Y1 to Y15: 165 of 165.
- Ordered Y1 to Y7: 90 of 90.

After the runner change (28.14), Poisson Y1 to Y5 and Y8 passed 59 of 59, with no change without a request.

**The full runs.** Each file was run whole, one at a time, with the build of `80c5389`'s code for each series (`Built:` 22:34:21 UTC on 2026-11-28 for 2.7.41's first round, 03:22:53 UTC for 28.14, and 07:05:11 UTC on 2026-11-29 for 2.7.41's reruns). Each run restored `%APPDATA%\jamovi` identical. Every run listed had 0 changes without a request, 0 helper gaps over 2 s, 0 screenshot failures and 0 page errors.

| Series | File | Items | Checks | Image checks | Time | Result |
|---|---|---|---|---|---|---|
| 2.7.41 | poissonreg | 56 | 819 | 9 | 37.7 min | PASS (after the runner change) |
| 2.7.41 | nbreg | 63 | 880 | 8 | 40.3 min | PASS (after the runner change) |
| 2.7.41 | ordreg | 47 | 582 | 7 | 27.0 min | PASS |
| 28.14 | poissonreg | 56 | 819 | 9 | 38.6 min | PASS (after the runner change) |
| 28.14 | nbreg | 63 | 880 | 8 | 40.3 min | PASS (after the runner change) |
| 28.14 | ordreg | 47 | 582 | 7 | 26.7 min | PASS |

- **Before the runner change:** 2.7.41 passed all three files (poissonreg 819 of 819 in 37.5 min, nbreg 880 of 880 in 40.6 min). 28.14's poissonreg failed 8 of 819 (Y2, step 2), and nbreg passed 880 of 880.
- **The reruns:** poissonreg and nbreg were rerun whole in both series after the change. The ordered file does not reach the changed branch, so its runs stand.
- **Totals per series:** 166 items, 2,281 checks and 24 image checks in the three files.
- **The machine** (report only): no Creative Cloud or Killer process before either series; the Acrobat DC helpers ran.
- **At the end:** `%APPDATA%\jamovi` restored identical to the snapshot taken before the 2.7.41 series (1,757 files), and the 2.7.41 build left installed.

**Unchanged:** `R/` and `tests/`, so the full suite was not run (Part 5).

**Choices made in Y5, and the stop.** Y5 stopped before its commit: six of its own choices could have been made differently, past standing rule 4's three. They were C (Negative Binomial Y2 checks the rejection), E (Y9 gains checks), F (Poisson Y2's Turning points step), G (Y5's focal variable and moderator), K (Y10 and Y15 as new items) and L (the runner change, not a change to the item); the report lists A to M. **The owner's decision (2026-11-29):** choices A to M accepted as made, and the commit made with no further run.


### 16.7 Y6 result (2026-11-29)

**What Y6 did.** The phase template's hardening, in three parts: the separation search's fix (Section 16.3), the edge rows Y01 to Y20 (Section 8.3), and the auxiliary-fit audit of 1.3.0's new fits (CLAUDE.md, standing rule 9 from 1.0.0). It stopped once at two findings, which the owner settled on 2026-11-29 (below).
- **Reports:** Y6's reports of 2026-11-29 in `jamovi_dev\reports\`: the stop (11:13 AM) and the final report.
- **Part 0:** `dev-1.3` was pushed at `cc8b374`; `status.md` was archived as `status_through_y5.md`.

**The separation search: not sped up in 1.3.0.**
- **Prototype 2** (Section 16.3) was written in `countreg_zi_separation()` and traced against `cc8b374`'s function, parsed from a `git archive` of the commit. Each search ran both versions back to back on the same inputs, compared their whole results with `identical()`, and returned the old one. The searches came from every test file that can fit a zero-inflated model (33, found by every route there is; 30 reached the search), 74c's 8 zero-inflated cases (rebuilt from 74c's grid code), and script 99's item 1, one replication per design (12 fits). 8 pinned shards, 10:52 to 11:10 AM; every test passed under the trace.
- **The result:** 643 searches, 642 identical and **1 not**: `test-nbreg-ziscore-edge.R`'s D-8 case (ZINB on `late_payments_zi`, 6 inflation columns). Both versions reject it (`inflation_not_identified`), but with different message data: the old version a limit at ll −2877.153 with 26 zeros separated, prototype 2 one at −2878.359 with 38, along another direction. Search time over the trace: 1,680.2 s against 423.7 s.
- **The cause: the bound is not sound.** It bounds the limit along its own vertex, but a restart started along one vertex can climb to a limit along another direction, above its own vertex's bound. In that search 4 of the 7 restarts that rose above the threshold ended above their own vertex's bound (by 0.04 to 2.85). The old version's best came from vertex 15, 2.85 above its bound (−2880.005); prototype 2 skipped it, its bound being below the best restart so far. Fix 1, which skips only below the threshold, would have restarted vertex 15 here, but vertices 12 and 18 also climbed above the threshold from bounds below it, so fix 1 rests on the same false assumption. Over all 14,528 vertices, 2,129 restarts ended below the fit and above their bound.
- **The interior-maximum question:** all 12 restarts that ended above the threshold were limits (`identified()` false at their end), none an interior point; the 174 restarts that ended identified ended at the fit itself. No test or pipeline relies on the search finding a higher interior maximum.
- **The owner's decision (2026-11-29), option (b):** no speed fix in 1.3.0. `countreg_zi_separation()` stays as at Y5, with a code comment that says why neither bound is sound, the trace's counterexample (vertex 15), and that a sound speed-up is deferred to the speed work. Prototype 2's diff is kept outside the repository (`jamovi_dev\y6_work\prototype2.patch`).
- **The click times on the current code** (`y6_work\click.R`): the analysis itself (`poissonreg()`, `nbreg()`, at their default SEs) on `sim_count` as jamovi passes it, `late_payments_zi` with exposure `months_observed`, count covariates x1, x2 and f1, inflation covariates x1, x2 and f1 with x1² or x2² in the inflation equation; the median of three, with the search's own share. For the README note in Y7:

  | Model | n | Inflation square | Click | Of which the search | Verdict |
  |---|---|---|---|---|---|
  | ZIP | 2,000 | none | 2.2 s | 1.5 s | fit |
  | ZIP | 2,000 | x1² | 28.5 s | 27.7 s | fit |
  | ZIP | 2,000 | x2² | 26.0 s | 25.0 s | fit |
  | ZINB | 2,000 | none | 3.4 s | 1.8 s | fit |
  | ZINB | 2,000 | x1² | 1.3 s | – | rejected before the search |
  | ZINB | 2,000 | x2² | 32.5 s | 31.1 s | rejected (`inflation_not_identified`) |
  | ZIP | 500 | none / x1² / x2² | 0.7 / 2.2 / 2.4 s | 0.4 / 1.9 / 2.1 s | fit |
  | ZINB | 500 | none / x1² / x2² | 0.4 / 2.9 / 0.4 s | – / 2.4 / – s | rejected |

**The auxiliary-fit audit.** Each of 1.3.0's auxiliary fits was forced to fail in the three modes of `test-terms-auxfit.R` (non-convergence, a rejection raised inside, an R error raised inside), through `nbreg()` and `poissonreg()`.
- **Local as required:** the restricted inflation refits behind E2's and E4's rows (also mocked not identified), in both models: exactly the rows that drop the inflation product blank, with `term_test_unavailable`'s footnote; every fit's non-convergence; NB1's own solver failing inside its fit.
- **The finding:** four fits of the score test took the analysis down when a rejection or an R error was raised inside them: NB1's fit, the Poisson fit that starts it, the NB2 refit on the test's rows, and NB2 on the zero-inflated model's rows. No handler stood around them (the calls at `R/countreg_fit.R:382`, `R/countreg_zi.R:788` and `:1083`). No known data reach these failures; the mocks force them.
- **The owner's decision (2026-11-29), option (b):** in `R/countreg_ziscore.R`, each of the four calls is wrapped in `tryCatch()` for rejections and errors, and a thrown failure goes to the outcome its non-convergence already has, with its own reason value: the Poisson fit `poisson_failed` and the two NB2 fits `nb2_failed` (`ziscore_unavailable`), NB1's fit `nb1_failed` (`ziscore_nb1_unavailable`, NB2 used). The reason is data only: no text changes. The two NB2 fits share a new helper, `countreg_zs_nb2_fit()`.
- **`tests/testthat/test-extensions-auxfit.R`** (new: 7 tests, 380 expectations): every fit in every mode, through the layer (the analysis shown, every other table identical to the run without the failure, the test's table empty with P1's Notice or, for NB1, shown with NB2 and W8's footnote), the reason values at the estimator, and E2's and E4's rows.

**The edge rows Y01 to Y20** (Section 8.3): a new section at the end of `tests/testthat/helper-edge-matrix.R` (`em_ext_cases()`, `em_ycell()`, `em_check_y()`, `em_ext_column_test()`), run by `test-edge-extensions-zip.R`, `-zinb.R`, `-ordreg.R` and `-nbreg.R` against `tests/testthat/fixtures/edge_matrix_extensions_expected.csv`, written from the module's own run and checked row by row against Section 8.3. Each cell's check encodes Section 8.3's behavior, never the module's output (the product named, the inflation forms' equation, the rows omitted, the guard's blank p-values, the hidden table, the rows of the refit, the other tables unchanged). 48 cells: Y01 to Y07 in both zero-inflated columns and Y08 to Y12 in Ordered Regression, each at the default SEs and clustered; Y13 to Y20 in Negative Binomial Regression. Every cell gives Section 8.3's code and passes its check. The owner accepted the four constructions on 2026-11-29:
  - (a) **Y07 on `y_few`,** script 50b's draw with fewer zeros than the count model predicts, on `sim_count`'s rows: on `late_payments` ZIP finds an interior π̄ of 0.04 (its NB2-like draws hold excess zeros against Poisson), and ZINB's inflation equation has no maximum;
  - (b) the score test's rows other than Y16 and Y17 at the default SEs only (clustered SEs hide the test, which Y17 checks);
  - (c) **Y18** by a mock holding NB1's Newton to one iteration;
  - (d) **Y14's** candidate collinear with the constant a constant column.
  - Y13 follows the settled guard (n0 < 10, Section 16.4) with W6's no-zeros form (P3).

**Invariance** (the expected differences, written before the runs: none; the new branches run only on a thrown failure, which no existing input reaches). 74c's CSVs byte-identical to Y4's run (Y5 changed no R) and RESULT passed; script 27 byte-identical to the committed file; the count layer grid (33 cases, with three new score-test cases) and the ordered one (22) identical in printed text and row keys to `cc8b374`'s package; `test-invariance-1-2.R` (142), `test-legacy-1-1.R` (1,106), `test-legacy-1-2.R` (1,369) and `test-syntax-roundtrip.R` (667) passing with 0 warnings; every tracer pattern of 74 and 74b one step, every traced function present.

**Tests.** Each new or changed file alone with `test-ascii.R` (11:32 to 11:34 AM): the five new files and the three score-test files, all passing, 0 warnings, stderr empty.

**The full suite:** once, on the phase's final code (11:44 AM to 12:09 PM; pinned, 16 workers, each read back as High / 65535): 1,768 tests, 112,584 expectations, 0 failed, 0 errors, 0 warnings, and 8 skipped, the known 8. stderr held only "Starting 16 test processes." The deltas from Y4 (1,757 and 111,912; Y5 changed no test) are the five new files' 11 tests and 672 expectations. Time: 24.7 min (Y4: 24.3 min); with no speed fix, the zero-inflated files take as long as before.

**The stop and the owner's decisions (2026-11-29).** Y6 stopped after its trace and its audit (report of 11:13 AM), with `R/countreg_zi.R` returned to `cc8b374` and nothing committed. The owner decided: (1) option (b) for the auxiliary fits, with new reason values; `R/countreg_ziscore.R` joined the phase's files; (2) option (b) for the search: no speed fix in 1.3.0, the reasons recorded here, in Section 16.3 and in a code comment, the click times measured on the current code for Y7's README note; (3) the four edge-row constructions accepted as drafted. The work then went on as above, and the commit follows.

**For Y7 (README and NEWS), from Y6:** an inflation square makes each click slow (the table above: about half a minute with ZIP at n = 2,000 on `sim_count`, and longer before ZINB's rejection); ZINB with x2, w and x2 × w in the inflation equation has no maximum on `late_payments`, data without inflation.

### 16.8 Y7, release step 1 (2026-11-29)

Release step 1 (CLAUDE.md, "Releasing a version", step 1), on `dev-1.3`. **Status: stopped before the commit** (standing rule 4: six of the phase's own choices could have been made differently), with the new README, NEWS and REVIEWERS text for the owner's approval. The report is Y7's of 2026-11-29 in `jamovi_dev\reports\`.

*Note (2026-11-29, the owner's decisions on Y7):* all the new text in NEWS, README and REVIEWERS approved as written, and the six choices accepted as made (the gate's `ext` group with 74a first; 98 and 99 at the default workers; the ten respaced math spans; E2 to E4 stated beside E1; S0's second README bullet only; "Out of scope" losing only the two items 1.3.0 does). Y7 was committed with no further run, and `dev-1.3` pushed.

**Part 0.** `dev-1.3` was pushed at `4913945` (`cc8b374..4913945`); `git ls-remote` returned `491394587e5cac22c3e141e1e4a63b660cd8a50b`.

**The version.** `DESCRIPTION` 1.3.0; `jamovi/0000.yaml` version 1.3.0, date 2026-11-29. `jmvtools::prepare()` rewrote every generated file byte-identical; parsed, `0000.yaml` differs from `4913945`'s in its version and date only. The analyses' versions were already Y4's (Poisson, Negative Binomial and Ordered Regression 1.3.0, the others 1.2.0). The module description (J3) was checked against 1.3.0 and is unchanged: nothing in it is now false.

**NEWS.md:** the 1.3.0 entry: the three items, W13, the additions E2 to E4, the versions, the validation (79,117 values compared at 95c to 97c; pipeline 99's 94,000 indicators; pipeline 98's guard; 20 edge kinds; the suite's counts) and the UI suite (30 new items, 468 items and 5,979 checks per series).

**README.md** (prose and tables only; the 54 `r-equivalent` blocks byte-identical): "Version 1.3.0 provides"; the overview's 1.3.0 sentence; the Model Builder defect (Section 16.6) as a student note under "Interactions, squares and transformations"; the coverage gap's score-test clause; "New in 1.3.0" in Ordered Regression and in "Zero-inflated models" (the inflation terms, W14, the slowness of an inflation square from Section 16.7's click times, ZINB's missing maximum); the score test's paragraph with Section 6.10's example (the module's numbers), the point on High income, the borderline joint p and the clustering caveat (pipeline 98's cell 22); "Running an analysis in R" (61 settings); `varyTerms`, `inflModelTerms` and `ziScore` in "Using the syntax in R"; four rows of "Stata equivalence" (gologit2's `npl()` with products; zinbscore, D-10; `inflate()` with terms; `margins` through both equations); "How it was validated" (pipelines 95 to 97, the invariance exceptions, pipelines 98 and 99, the suite's and the UI suite's counts); "Out of scope", "Known behaviors" ("Time"), "How it was developed" and "For developers"; the `.jmo` name. Ten math spans that Y3b and Y4 had written with `\,` or `\{` were respaced (`\,` to a space; `1\{y_i = 0\}` to `1\lbrace y_i = 0\rbrace`), so that the README's math has none of 1.2.1's J6 and K7 forms.

**REVIEWERS.md:** the present-tense counts and versions, and the Model Builder defect as a candidate upstream report, filed with R10. The `margins` estimability finding (Section 16.1, y02) stays in this specification only.

**CLAUDE.md:** "Version 1.3.0" (Y1 to Y6 done, Y7 in progress) and a dated note in "Releasing a version", step 2, with the 1.3.0 gate's expected totals and projected time.

**This specification:** the status line; Section 7.3's "Rerunning the pipeline" for 97a, 95, 96, 97, 98 and 99; this section.

**The checks:**
- `git diff --name-only 4913945`: `CLAUDE.md`, `DESCRIPTION`, `EXTENSIONS_SPEC.md`, `NEWS.md`, `README.md`, `REVIEWERS.md`, `jamovi/0000.yaml`.
- The README's math: none of `\operatorname`, `\,`, `y^*`, `\{`, `\_` in any math span; NEWS.md likewise.
- `test-library-metadata.R` with `test-ascii.R`: 8 tests, 64 expectations, 0 failed, 0 warnings.
- **The build** (2.7.41, `jmvtools::install()`, 67.7 s): `Built:` from `2026-11-29 07:05:11 UTC` (Y5) to `18:49:05 UTC`, version 1.3.0; `raidermetrics_1.3.0.jmo`, SHA-256 `25C579BC…F3EAF9A3`, 54 entries with Y5's names, `raidermetrics` the only package, nothing development-only, `NEWS.md` byte-identical to the working copy, no `temp/`. `%APPDATA%\jamovi` restored identical (1,757 files).
- **The full suite,** once (12:51:41 to 1:17:58 PM, **26.3 min**; pinned, 16 workers, each read back as High / 65535): **1,768 tests, 112,584 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." The counts equal Y6's, and the README's and NEWS's stated counts, set before the run, equal them. `git status` was the same before and after the run. CLAUDE.md, NEWS.md and README.md were not changed after it; this section was written after it (no test reads this file).

### 16.9 Gate result (release step 2, 2026-11-29 to 2026-12-01)

**Status: PASSED** (the owner's L1, 2026-12-01), within decision 15's scope: every pipeline, and 1.3.0's new ones. The gate ran in four runs, from one clone at one commit, which count as one gate (H1): `dev-1.3` at `48b948b`, cloned afresh into `jamovi_dev\gate_1_3_0` and checked out detached, with push disabled, the scratch folder `gate_1_3_0_scratch` and the validation library `gate_1_3_0_lib`. The clone committed nothing and pushed nothing. The reports are in `jamovi_dev\reports\`: `2026-11-30_0442_gate_1_3_0_run1.md`, `2026-11-30_1756_gate_1_3_0_run2.md`, `2026-12-01_0802_gate_1_3_0_run3.md` and `2026-12-01_1806_gate_1_3_0_run4.md`.

| Run | From the preflight to its end | Wall time | Work | Result |
|---|---|---|---|---|
| 1 | 6:55 PM, 2026-11-29, to 4:42 AM, 2026-11-30 | 9 h 47 min | the setup; every pipeline, 163 steps in 13 groups, in five lanes; the legacy files; the serial-number scan | passed |
| 2 | 2:19 to 5:55 PM, 2026-11-30 | 3 h 36 min | the stall check with `test_local()`; the 2.7.41 series | stopped at ols item 16: jamovi's display format |
| 3 | 9:18 PM, 2026-11-30, to 8:02 AM, 2026-12-01 | 10 h 44 min | the display reset; the stall check with `test_local()`; the 2.7.41 series; the 28.14 series | 2.7.41 passed whole; 28.14 stopped at fracreg item 19: an unrequested move |
| 4 | 11:53 AM to 6:06 PM, 2026-12-01 | 6 h 13 min | the stall check with `test_local()`; the 28.14 series | passed |

Runs 2 and 3 stopped as the rules require, and nothing was rerun to clear a failed check (L1).

**The precedent for lanes: the smoke test** (2026-11-29, 4:39 to 5:36 PM; `jamovi_dev\reports\2026-11-29_1734_parallel_smoke.md`). From a separate clone at `48b948b` (`jamovi_dev\partest`, push disabled), seven short groups ran in four lanes: fractional; count; tobit; and binary, interval, panel and linear. 288 files were compared: 202 byte-identical, 67 equal in value, 19 logs, **0 DIFF**, the same counts as at the 1.2.0 gate. Stata ran up to four batch instances at once with no refusal or collision, each lane's do-files running in a folder of its own outside the clone, which held a directory junction `validation` to the clone's `validation`. The lanes took 40.4 min of wall time against 83.5 min serially at the 1.2.0 gate. The owner chose lanes for run 1.

**Run 1: the preflight and the setup** (6:55 to 7:14 PM).
- **The preflight passed:** the gate folder empty; no jamovi process; one Claude Code session; only jamovi 2.7.41.0 and 28.14.0.0 installed; `dev-1.3` at `48b948b` on the remote; no Creative Cloud or Killer process; the seven services Manual and stopped; `\Launch Adobe CCXProcess` and `\Adobe Acrobat Update Task` both Disabled. The Acrobat DC helpers ran, recorded.
- **The setup:** the clone in 6.1 s, HEAD `48b948b`; `hold_awake.ps1` from 6:57:58 PM; the clone's `.Rprofile`; `npm ci` in 13.5 s; `gate_1_3_0_lib` in 66.8 s, all 75 packages at their versions and jmvcore 2.7.35.
- **The Stata ado folder:** 23 of 23 hashes, the 1.2.0 gate's 21 and zinbscore's `.ado` and `.sthlp` (Section 7.1).
- **The legacy files** (standing item (c)): 28 of 28 copied into the gate folder, each equal to its recorded SHA-256.
- **The lanes' folders:** `lanes\1` to `lanes\5`, each holding one junction, `validation`, to the clone's `validation`, which held 854 files.

**Run 1: three checks before the lanes.**
- **The static check** read all 162 step files (74a runs twice), the do-files they run and the libraries they source:
  - the do-files reach the repository only through `validation/…` paths;
  - every write goes to `RAIDERMETRICS_REF_DIR`, to 74c's folder (`RAIDERMETRICS_74C_DIR`), to temporary files, or, for Stata's batch log, to the working folder;
  - no group reads another group's folder;
  - the branches that would write elsewhere, or run only part of a script, need `D_REPS`, `DG_ONLY`, `RAIDERMETRICS_94_OUT`, `RAIDERMETRICS_98_CELLS` or `RAIDERMETRICS_99_PART`. The runner refused to start with any of them set; none was.
  - **The steps that start workers:** 35 makes its own cluster of 16; `mc_run()`, at its default of 8 pinned workers, serves 61, 67, 73, 78b, 85b, 86, 92b, 92d, 93b, 94, 98 and 99. No call passes `workers =`.
- **The port check:** `parallel` fixes its port from `R_PARALLEL_PORT` when it loads. With it set to 12101, a cluster's master listened on 127.0.0.1:12101, and six clusters started back to back on that port.
- **The tool test:** panel ran through the lane tooling in lane 5's arrangement in 1.81 min: 72 files, 63 byte-identical, 7 equal in value, 2 logs, 0 DIFF.

**Run 1: the aborted start** (the owner accepted it as run 1's choice 1).
- All five lanes started at 7:14:13 PM. Lanes 2 to 5 stopped at once, each unable to append to `reports\status.md` (40 tries 250 ms apart, all refused), before any of their steps ran. Lane 1's zi 50 was stopped after 2.2 min.
- Five lanes appending to one scratch file at once got through within four tries, so something outside the lanes held `status.md` for 10 s. It was not identified.
- Every append then went through one mutex, retried for up to 60 s, wrote to a fallback file if it still failed, and never stopped a lane. The aborted start's records were set aside, zi 50's batch log among them (scanned with the others), and all five lanes restarted at 7:17:38 PM, about 3.4 min later.
- No append failed afterwards, and no fallback file was written.

**Run 1: the lanes,** 7:17:38 PM to 4:39:16 AM, **561.6 min (9.36 h):**

| Lane | Port | Groups, in order | Wall (min) | Serial at the 1.2.0 gate's pace (min) |
|---|---|---|---|---|
| 1 | 12101 | zi | 561.6 | 363.6 |
| 2 | 12102 | multinomial, binary | 491.5 | 330.1 |
| 3 | 12103 | ext, tobit, ordered | 382.8 | 259.3 |
| 4 | 12104 | count, fractional, terms | 474.3 | 317.0 |
| 5 | 12105 | interval, panel, linear, diag | 480.8 | 332.5 |

**Every group passed,** 163 of 163 steps, each compared when its group ended:

| Group | Steps | Wall (min) | 1.2.0 gate (min) | Files: byte-identical / equal in value / logs | DIFF |
|---|---|---|---|---|---|
| linear | 12 | 0.71 | 0.95 | 15 / 13 / 4 | 0 |
| binary | 8 | 6.37 | 7.6 | 15 / 17 / 4 | 0 |
| ordered | 13 | 188.84 | 116.6 | 50 / 18 / 5 | 0 |
| multinomial | 10 | 484.87 | 322.5 | 32 / 17 / 3 | 0 |
| fractional | 9 | 79.14 | 42.5 | 30 / 14 / 3 | 0 |
| count | 7 | 17.96 | 14.5 | 26 / 5 / 2 | 0 |
| zi | 7 | 561.54 | 363.6 | 36 / 3 / 2 | 0 |
| tobit | 7 | 11.07 | 11.7 | 27 / 7 / 2 | 0 |
| interval | 7 | 2.40 | 3.4 | 26 / 4 / 2 | 0 |
| panel | 7 | 2.23 | 2.8 | 63 / 7 / 2 | 0 |
| terms | 36 | 375.33 | 260.4 | 42 / 21 / 11 | 0 |
| diag | 27 | 474.94 | 325.5 | 27 / 13 / 8 | 0 |
| ext | 13 | 182.13 | about 131 (Y7's projection) | 27 / 14 / 3 | 0 |
| **Total** | **163** | **2,387.5** | **1,472, and about 131** | **416 / 153 / 51 (620 files)** | **0** |

- **Groups 1 to 12** have the 1.2.0 gate's file counts. Every file equal in value differs only in the `.dta` header's timestamp and padding, and in Stata's own `seconds*` timing cells where a file has them. No log line is unclassified, and no error line differs.
- **Every step:** every R stderr empty, except 30b's, 34's and 35b's one-line warning summary; every R step pinned and read back High / 65535 through its own handle; no `r(###)` line in a batch log except ordered 19's allowed `r(2000)`; the clone's `git status` empty after every step.
- **terms:** 75c to 85c, 1,014,373 values, 0 failing; 86, 50,000 indicators, 0 disagreeing; 74c, 115 cases, 2,546 elements `identical()`, 918 within R3 and 0 outside.
- **diag:** 87c to 93c, 0 failing; 88f, all 4 cases within the bound; 94, 29 of 29 rows and 14 of 14 null rates within [0.018, 0.082].
- **multinomial:** 35's indicators byte-identical.
- **ext, against Section 7.3:** 97a's CSV, 74a's ten CSVs, the three R references (each equal to `SHA256SUMS`), the four comparison CSVs and the nine Monte Carlo files byte-identical; the 14 `.dta` files equal in value; each of the three logs differing in 9 lines per side, of G2's kinds. 95c reported 31,145 values, 96c 47,566 and 97c 406, all passing, with 95's one test unavailable on both sides; 97c's exact check 36 of 36 (largest relative difference $2.5 \times 10^{-7}$); zinbscore 54 of 54 within $10^{-4}$ (largest $3.8 \times 10^{-6}$), case big's r(498) a reported return code; 98 the guard `n0<10` and "README clustering caveat: NEEDED"; 99 77,000 and 17,000 indicators, 0 disagreeing, 0 failed fits.

**Run 1: the Monte Carlo steps and contention.**
- **At most two Monte Carlo steps ran at once,** through two slot files. Two steps waited for a slot: 85b 240.5 s and 93b 90.1 s. 35's main process ran High / 65535 and its 16 workers, `Rscript.exe` processes, Normal / 65535: they inherit the affinity but not the priority.
- **98 and 99 at 8 workers,** beside other lanes, took 17.8 and 155.6 min (their committed runs, at 16 workers: 11.3 and about 108 min). No Monte Carlo output changed with the timing.
- **The groups took 2,387.5 min in all,** against 1,603 min serially at the 1.2.0 gate's pace (ext's projected 131 included): ×1.49, against the smoke test's ×0.94 on its short groups. The long groups ran ×1.44 to ×1.86 their serial time, the long Stata steps about ×1.9. zi, in lane 1, bounded the run.
- At most five Stata instances ran at once, with no license refusal and every exit code 0. Available memory never fell below 30,557 MB of 65,254 MB.
- `hold_awake.ps1` logged 6,970 rows, the largest gap 6 s. The RDP session was disconnected from 11:03:14 PM, which run 1, needing no console, allowed.

**Run 1: the end.**
- **`uitest/expected.R`** (standing item (c)), run alone, pinned, once lane 3 had ended and beside the other three lanes: 468 items over the eleven item files, **0 source errors**, in 678.0 s (the 1.2.1 gate's run, with nothing beside it: 150.4 s).
- **The junctions** were removed as links only. The clone's `validation` still held 854 files.
- **The serial-number scan** (CONVENTIONS 7) read 54 batch logs: 51 from the lanes, 2 from the tool test and 1 from the aborted start. The serial number was in 0 files outside them: the clone's working tree, the scratch folder and `reports`. The licensee and organization appear only where the author is named. The batch logs were then deleted.

**Run 2** (2026-11-30; a reboot at 9:12 AM; session 1, on the console).
- **The preflight passed** (above, run 1's items).
- **The stall check,** 2:22:05 to 3:22:05 PM, **passed:** `hold_awake.ps1`'s largest gap 6 s, none over 7 s. Its load, `test_local()`, ran 28.9 min: **1,768 tests, 112,584 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** the known 8; the main process and its 16 workers High / 65535.
- **The 2.7.41 series,** file by file: truncatedreg, tobitreg, poissonreg, panelreg and ordreg passed; **ols failed one check, item 16, step 1, check 8**: Model Fit's p was displayed `< .0001`, not `< .001`.
  - **The cause:** jamovi's results format on the machine had been set to 4 significant figures and p-values to 4 decimal places, `main.format` in `%APPDATA%\jamovi\settings.json`, written at 12:36 PM that day. The 1.2.1 gate's snapshot of the file had no `format` key, that is, jamovi's defaults. The module was right (L2).
  - It is the only text check on a p-value's format in the eleven item files. The number checks compare against their sources' values and passed at the 4-figure display.
  - **The gate stopped,** as the rule requires: 5 files of 2.7.41 passed and the ols file failed (2,187 of 2,188 checks passed in the 6 files), 5 files and the 28.14 series were not run, and nothing was rerun. The snapshot's restore put the same setting back.

**Run 3** (2026-11-30 to 2026-12-01).
- **The display reset,** authorized by the owner: `reset_format.py` removed the one member `main.format`, and the file went from 969 to 911 bytes. `settings_check.py`, which searches every level of the file, found no `format` key after the reset, after the install and after the final restore. The preflight's own reading, of top-level keys only, had missed the key under `main`. `main.theme = "default"` and `main.palette = "Greys"`, absent from the 1.2.1 snapshot, were left as found; they affect no check (93 of 93 image checks passed in 2.7.41). The removal stays (L2).
- **The console** from 9:48 PM, by `tscon` (the session had been RDP). **The stall check,** 9:48:38 to 10:48:38 PM, **passed:** largest gap 6 s. Its load, `test_local()`, 23.5 min, the same counts.
- **The 2.7.41 series,** 10:50 PM to 3:31 AM: **passed whole,** 468 items, 5,979 checks and 93 image checks, 280.6 min of file time. ols item 16, step 1, check 8 displayed `< .001` and passed.
- **The 28.14 series,** from 3:33 AM: the first nine files passed; **fracreg failed item 19, step 1** ("A reference level left out"), 10 of its 465 checks; binreg was not run. The gate stopped, and nothing was rerun.
- **The unrequested move** (`uitest\results\28.14_2026-12-01_10` in the gate's clone):
  - the runner made three paced moves, `stock_share` to the dependent box, `x1, x2` to Covariates and `frn` to Factors, and the analysis answered revision 8 with `factors: [frn]` at 13:48:40.436 UTC;
  - 1.6 s later the panel sent `factors: [frn, fr1]` (13:48:41.740 UTC, answered at revision 10), which the runner had not made: `run.log` shows 3 changes paced;
  - the guard read back "option reverted: Factors (set to frn); the panel shows frn, fr1";
  - the screenshot shows a real move: fr1 in Factors, the Factors arrow still focused, and the selection passed on to `w`, which is what a second press of the arrow would leave;
  - the session was unchanged, jamovi was in front, CPU was 2 to 4%, and no helper gap reached 2 s;
  - the module's JavaScript never writes `factors`, fracreg is not among 1.3.0's analyses, and the item had passed at the 1.2.0 and 1.2.1 gates and in 2.7.41 that night.

  The owner ruled it a test-harness input event, not a module defect (L2). Its cause is not known.

**Run 4** (2026-12-01; a reboot at 11:07 AM; session 1, on the console).
- **The preflight passed,** with `settings_check.py` (no `format` key) and one Acrobat DC helper, `acrotray`, recorded.
- **The stall check,** 11:55:30 AM to 12:55:30 PM, **passed:** largest gap 6 s. Its load, `test_local()`, 25.0 min, the same counts.
- **The 28.14 series,** 12:57:50 to 6:03:28 PM: **passed whole,** every file on its first attempt, 468 items, 5,979 checks and 93 image checks, 305.2 min of file time; only the two known changes without a request (ols item 9 step 4, fracreg item 10 step 7); no revert and no lost, unanswered or unfocused change.
- **fracreg item 19's moves:** the panel sent `dep: stock_share`, `covs: [x1, x2]` and `factors: [frn]` (revision 8, answered complete), and no fourth change.
- **The unrequested-move check** (`detect_moves.py`, outside the repository; run 4's choices 1 and 2, accepted in L3). After every file the series driver counted, step by step, the panel's `onOptionsChanged` messages that carry an option the module's JavaScript never writes, and compared them with `run.log`'s paced changes; more panel changes than paced ones would have stopped the gate. The panel's whole-option messages, which carry `data` and come when an analysis is re-created, are set aside. On runs 2 and 3's 27 result folders it flags only run 3's fracreg 19.1. In run 4 it was clean in all 11 files.

**The builds** (hard rules 2 and 7):

| Run | Build | `Built:` after (UTC) | Entries | SHA-256 |
|---|---|---|---|---|
| 2 | 2.7.41 | 2026-11-30 21:23:23 | 54 | `024B6557…` |
| 3 | 2.7.41 | 2026-12-01 04:50:13 | 54 | `37C8BF89…` |
| 3 | 28.14 | 2026-12-01 09:32:26 | 55 (`README.md` added) | `04A8583D…` |
| 3 | 2.7.41 reinstall | 2026-12-01 14:00:00 | 54 | `62608CA2…` |
| 4 | 28.14 | 2026-12-01 18:57:03 | 55 | `AC08523C…` |
| 4 | 2.7.41 reinstall | 2026-12-02 00:04:19 | 54 | `F0F5ACB6…` |

- **Every build:** the `.jmo` was present; the output, read in full, ended "Module installed successfully", with stderr empty and only jamovi's known `DeprecationWarning`; `raidermetrics` was the only package under `R/`; nothing development-only was inside; no `temp/` was left.
- Runs 3 and 4's builds of each series have the same listing; their hashes differ because the archive stores build times.

**The restores** of `%APPDATA%\jamovi` outside `modules`, each with jamovi closed, at the end of runs 2, 3 and 4: `"identical": true`, 1,579 files each time. Runs 3 and 4 restored the snapshot taken after the reset, so `settings.json` kept no `format` key (911 bytes).

**The session.** From each run's console start to its end, every row of `hold_awake.ps1`'s log showed session 1, Console, state 0, desktop `Default` and LogonUI False, and its largest gap was 6 s.

**The gate's times against Y7's projection** (L8; CLAUDE.md, "Releasing a version", step 2, the Y7 note):

| Part | Projected at Y7 (serial) | The gate |
|---|---|---|
| The pipelines | about 26.7 h of scripts (25.5 to 32 h) | 9.36 h of lanes; 2,387.5 min of group time |
| `test_local()` | about 25 min | 28.9, 23.5 and 25.0 min (runs 2, 3 and 4) |
| The stall check | 1 h | 1 h in each of runs 2, 3 and 4 |
| The UI suite | about 285 and 287 min | 280.6 min (2.7.41, run 3) and 305.2 min (28.14, run 4) |
| In all | about 38 h (36 to 44 h) | run 1, 9 h 47 min against 26 to 29 h serially; the four runs, about 30.3 h of wall time, the two series that stopped included |

**The observations** (L7, recorded, not acted on):
- **PickerHost** (K5) recurred in run 3. In 2.7.41 it came to the front at fracreg item 15, step 1 (the save item), and held the foreground to the end of that file; it came again in binreg; and the same process was still in front for 28.14's first two files. No check was affected. It did not appear in run 4, which followed a reboot.
- **A `status.md` append can be refused for 10 s** by something outside the gate (run 1's aborted start).
- **`uitest/expected.R`** took 678 s beside lanes, against 150 s alone.
- **98 and 99** took 17.8 and 155.6 min at 8 workers beside other lanes; they are still not times alone (Section 7.3's note).
- **The UI files ran 2 to 10% slower,** file by file, in run 4's daytime 28.14 series than in run 3's overnight one, and 6.5% slower in all than Y7's table (305.2 min against 286.5), with more lines read late (1,060, against 756 in run 3's first ten 28.14 files). Run 4 followed a reboot; the cause is not known.

**The gate's documentation findings, with their dispositions:**
- run 1's 1 (the lane form), 2 (the refused append), 3 (PSOCK workers are `Rscript.exe`) and 5 (`groups.csv`'s five header lines: shared files are to be created before the lanes start): L4, in CLAUDE.md, "Releasing a version", step 2;
- run 1's 4 (98's and 99's times) and 6 (`expected.R`'s time): L7;
- run 2's 1, run 3's 1 and 2, and run 4's 1 (the display format, and the recursive check): L5, in standing item (b);
- run 2's 2, run 3's 5 and run 4's 5 (`test_local()`'s times): L8;
- run 2's 3 (the screenshots' 1280 × 800 is in device-independent pixels; the PNGs are 1600 × 1000 at this machine's 125% scaling): recorded; no ruling;
- run 3's 3 and run 4's 2 (PickerHost): L7;
- run 3's 4 and run 4's 3 (the unrequested move, and the runner's hardening): L6, in CLAUDE.md, "UI suite";
- run 4's 4 (the daytime series): L7.

**The owner's decisions** (2026-12-01):
- **L1.** The gate is accepted as PASSED within decision 15's scope. Under H1, runs 1 to 4 make one gate: run 1, the setup, every pipeline (163 steps, 0 DIFF), the legacy files and the scan; run 2, `test_local()` and a stall check; run 3, the display reset, a stall check, `test_local()` and the 2.7.41 series, passed whole; run 4, a stall check, `test_local()` and the 28.14 series, passed whole.
- **L2.** The stops are recorded with their rulings: run 2's, caused by jamovi's display format, with the module right, and the format's removal stays; run 3's, a test-harness input event, not a module defect, which did not recur in run 4.
- **L3.** The gate's choices are accepted: run 1's one, run 3's seven and run 4's five, its choices 1 to 3 included. Run 4's unrequested-move check made the gate stricter.
- **L4.** Lanes become the standing procedure for a gate's pipeline runs (CLAUDE.md, "Releasing a version", step 2, and "Environment", Stata).
- **L5.** A new preflight item in standing item (b): no `format` key at any level of `%APPDATA%\jamovi\settings.json`; if one is found, the gate stops and asks the owner. A new start step for the owner: no change to jamovi's results settings on the gate machine before a gate.
- **L6.** "UI suite" records the unrequested move and run 4's check; the runner's hardening is deferred to a later release that changes `uitest/`.
- **L7.** The observations above are recorded, not acted on.
- **L8.** The gate's times are recorded beside Y7's projection (above).
- **L9.** `reports\status.md` (outside the repository) is archived as `status_through_1.3.0.md`, and a new `status.md` starts under the 50-line limit.

### 16.10 Release step 3 result (2026-12-01)

**Status: done.** One commit on `dev-1.3`, "1.3.0: release step 3 (gate recorded, documentation)". `main` was fast-forwarded to it and tagged `release-1.3.0` (annotated, "raidermetrics 1.3.0"), and `main`'s 2.7.41 build was installed. `release-1.2.1` stays at `e3ce1c9`, `release-1.2.0` at `0ff5bb4`, `release-1.1.0` at `ade5ab7` and `release-1.0.0` at `44981d7`. As at 1.1.0, 1.2.0 and 1.2.1, the pushes are recorded in the report, not here.

**No output was regenerated.** Nothing from the gate, its tooling included, was copied into the repository. The commit changes Markdown files only.

**The documents:**
- **This specification:** Sections 16.9 and 16.10; the status line; a dated note in Section 7.3 (98's and 99's times, L7), after Section 10's phase table, and in Section 11 (the gate's times, L8).
- **CLAUDE.md:**
  - "What this project is": 1.3.0's release;
  - "Environment", Stata: the lane form of batch mode (L4);
  - "Releasing a version", step 2: the lanes (L4), standing item (b)'s settings check and the owner's start step (L5), `test_local()`'s counts at 1.3.0, and the gate's times as a dated note (L8);
  - "UI suite": the unrequested move, run 4's check and the deferred hardening (L6), and PickerHost's recurrence (L7);
  - "Version 1.3.0": released, the gate's actual times beside its projection, and "The order of the work after 1.3.0" with item 1 done.
- **README.md, NEWS.md and REVIEWERS.md** are unchanged: nothing in them is stale after the gate. REVIEWERS.md's present-tense counts are the gate's (468 items, 5,979 checks, 1,768 tests, 112,584 expectations).
- **The plan files** are unchanged (`RELEASE_1_0_PLAN.md`, `RELEASE_1_1_PLAN.md`, `RELEASE_1_2_PLAN.md`); 1.3.0 has none.

**The full suite** (standing rule 12): parallel, 16 workers, pinned, with the main process and every worker read back High / 65535, jmvcore 2.7.35, and nothing edited during the run. It ran from 6:32:27 to 6:56:00 PM, **23.6 min**. **1,768 tests, 112,584 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." This paragraph was written after the run. The commit changes only `CLAUDE.md` and this specification, which no test reads. No Stata ran, so no serial-number scan was needed.

---

## References

- Wilson, P. (2015), "The misuse of the Vuong test for non-nested models to test for zero-inflation", *Economics Letters* 127, 51–53, as cited in COUNT_SPEC Section 9.
- The score test's derivation: the S0 report, Section 1.1 (`jamovi_dev\reports\2026-11-21_1053_S0.md`), and `jamovi_dev\s0_work\derivation.md`, outside the repository.
