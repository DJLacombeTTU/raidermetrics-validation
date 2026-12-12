# ORDINAL_SPEC.md: Ordered Regression (Logit/Probit)

The third analysis in the `raidermetrics` module, for version 0.4. It gives students the proportional odds logit and probit, with the standard-error choices, probability weights, marginal effects and tests of the proportional odds assumption that Stata's `ologit`, `oprobit`, `margins`, `brant` and `gologit2` provide. It also gives the generalized ordered model, in which chosen predictors get a coefficient for each threshold. jamovi's built-in ordinal regression has none of these except the logit fit itself (Section 1, "Relation to jamovi's Ordinal Logistic Regression").

Status: **approved by the owner on 2026-10-29 (Phases O0 and O1),** with the decisions recorded in Section 0. Phases O2 to O6 are done (O6, the fresh-clone verification, on 2026-10-30; Section 6). O7 is done: version 0.4.0 was released through the `release-0.4.0` branch on 2026-10-30, with binary regression's 0.3.0 work (NEWS.md). The library submission moved to RELEASE_1_0_PLAN.md, R9, and the deferred repository changes (Section 6, "Deferred to O7 or later") to its R4 (2026-11-12).

Every Stata behavior cited here comes from `validation/19_stata_ordered_behavior.do` (exploratory; log in `validation/output/19_stata_ordered_behavior.log`), last run in Stata 19 SE on 2026-10-29. The do-file builds a five-category outcome `y5` from `sim_ols_pw.dta`, cutting `y` at its 10th, 30th, 65th and 90th percentiles (200, 400, 700, 500 and 200 rows). Findings are cited by their letter, for example (O0 b).

The user-written commands, with the version lines and paths that the log records from `which`:
- **brant:** SPost13's `brant`, "version 4.0.0 2017-08-23 | long freese", read from the owner's installation (`%USERPROFILE%\ado\plus\b\brant.ado`) when scripts 19 to 22 were first run, and from the tools folder since (below).
- **gologit2:** "version 3.2.8 9aug2025".
- **oparallel:** "version 1.0.9 21Feb2018".

All three come from `jamovi_dev\tools\stata_ado`. Every do-file adds that folder to the ado-path for its run. It goes first, with `adopath ++` rather than `adopath +`, because the owner's PLUS also holds gologit2 3.2.5 (17 May 2019) and SPost13, which `adopath +` would leave in front. When scripts 19 to 22 were first run, the tools folder held no `brant`, so SPost13's in PLUS was used; the two copies are byte-identical. SPost13 4.0.0 (distribution date 19Jul2020) has been in the tools folder since 2026-10-30, when script 28 installed it there (its `stata.trk`). **Since 2026-11-03 SPost13 is part of the setup below, as gologit2 and oparallel are, and no do-file installs it:** no pipeline depends on another pipeline's installs. Every do-file that calls `brant` (19, 21, 21a and 22; 21b defines a helper for it but never calls it) puts the tools folder first and stops unless `brant.ado` is read from there and its SHA-256, computed with Windows' `certutil -hashfile`, is the value in the table below (`85c707ca…`): "brant.ado (…) has SHA-256 …, not the recorded …", `r(9)`, or `r(601)` when it is read from elsewhere. Do-file 28 stops (`r(601)`) when `mlogtest` is missing from the tools folder. The do-files also stop unless gologit2 and oparallel are read from the tools folder, and they install nothing into Stata's own folders.

**Installing the commands on a new machine** (found missing in O6). From Stata:
- **gologit2 3.2.8 and oparallel 1.0.9,** into the tools folder: `net set ado "%USERPROFILE%/Desktop/jamovi_dev/tools/stata_ado"`, then `ssc install gologit2` and `ssc install oparallel`.
  - **SSC serves only each package's latest version.** On 2026-11-13 those were still exactly the recorded files: all 11 `.ado` hashes in the table below matched.
  - **Once SSC moves on, install them from the dated SSC snapshots** that the GitHub repository `ssc-ng/archive` keeps (formerly `labordynamicsinstitute/ssc-mirror`). Its tag `2026-11-12` holds the recorded files, with every `.ado` hash below matching:
    - `net install gologit2, from("https://raw.githubusercontent.com/ssc-ng/archive/2026-11-12/fmwww.bc.edu/repec/bocode/g/")`
    - `net install oparallel, from("https://raw.githubusercontent.com/ssc-ng/archive/2026-11-12/fmwww.bc.edu/repec/bocode/o/")`

    oparallel's package brings `g/gologit3_lf2.ado` with it. **Both commands were run on 2026-11-13** (R6 of 1.0.0), in Stata 19 batch mode, into a scratch ado folder (not the tools folder). Both reported "installation complete", with no error. The 11 `.ado` files they installed all have the SHA-256 the table below lists.
  - **The authors offer no other source.** Richard Williams's Stata package list does not include gologit2, and Maarten Buis's oparallel page points to SSC.
  - **The `.ado` files are not committed to this repository.** Whether they may be redistributed is a licensing question, left to the owner.
  - **If no source has these exact files, the do-files cannot be rerun, but the references stand.** Rerunning do-files 19, 21, 21b and 22 needs these exact files. The committed references and outputs remain valid without a rerun.

  Since R4 of 1.0.0 the do-files read the ado folder from `validation/stata_ado_lib.do`: the folder named by the environment variable `RAIDERMETRICS_STATA_ADO`, or, when it is unset, this one. Another folder works if the variable names it in the command that starts Stata.
- **SPost13 4.0.0 (`brant`, `mlogtest`),** into the tools folder too: `net set ado "%USERPROFILE%/Desktop/jamovi_dev/tools/stata_ado"`, `net from https://www.stata.com/users/`, `net link slong` (which leads to https://spost.su.domains/), then `net install spost13_ado`. The older address `jslsoc.sitehost.iu.edu` no longer serves it. Then `net set ado PLUS` restores Stata's default. Check `brant.ado` against the table below: do-files 19, 21, 21a and 22 stop if its SHA-256 differs.
  - **The site serves only the latest version,** with no archive of earlier ones, and SPost13 is not on SSC, so the SSC snapshots do not hold it. Its package file is dated 19 July 2020. On 2026-11-13 the site still served exactly the recorded files: the five `.ado` hashes in the table below matched.
  - **The Internet Archive's Wayback Machine** holds captures of the site from 11 June 2026, and the five files there match the table too. Download each one in its raw form, `https://web.archive.org/web/20260611id_/https://spost.su.domains/spost13_ado/<file>` (for example `brant.ado`), and check its hash. Installing from there with `net install` was not tried.
  - **What the do-files check:** do-files 19, 21, 21a and 22 stop on any other `brant.ado`. Do-file 28 checks only that `mlogtest` is read from the ado folder, not its hash.
  - **The `.ado` files are not committed to this repository,** for the same licensing reason as above.
  - **If no source has these exact files, the do-files cannot be rerun, but the references stand.** Rerunning do-files 19, 21, 21a, 22 and 28 needs these exact files. The committed references and outputs remain valid without a rerun.
- SSC and the SPost13 site serve their latest versions, and nothing pins a version at install time. Before rerunning the Stata scripts on a new machine, check these hashes. The do-files print each command's version line (`which`) in their logs and check where every command is read from; they stop on a different `brant.ado`, and, since R4 of 1.0.0, on a different `gologit2.ado` or `oparallel.ado` (do-files 19, 21, 21b and 22, by `rm_check_ado` in `validation/stata_ado_lib.do`). Do-file 19 no longer installs a missing gologit2 or oparallel from SSC: SSC serves only its latest version, which may not be the recorded one, so it stops and points here.

The SHA-256 of every `.ado` file the scripts' commands can load (help files excluded). In O6, fresh installs from SSC and the SPost13 site on 2026-10-30 gave these hashes, which match the tools folder and, for SPost13, the owner's PLUS. The owner's PLUS also holds gologit2 3.2.5, whose files differ. The `mlogtest` row (SPost13's "version 3.5.0 2016-10-25", which script 28 loads) was added at M6: a fresh install on 2026-10-31 gave it, and it matches the tools folder and PLUS.

| Package | File (under the ado folder) | SHA-256 |
|---|---|---|
| SPost13 4.0.0 | `b/brant.ado` | `85c707ca157e57cb95429c0df4b84945805884327c4de6e5250b9c492b37733f` |
| SPost13 4.0.0 | `_/_rm_modelinfo2.ado` | `56a27b01eb31b05cbd0b0b9f475c32fb329e324fb66cf3c733d0ea2908a0dcee` |
| SPost13 4.0.0 | `_/_rm_rhsnames.ado` | `cccba5622973a4df7fe7da39550a22bd46a8803e493c9e0f41e9e94e8f63e99e` |
| SPost13 4.0.0 | `_/_rm_matrix_noomitted.ado` | `8030eba704a8f8c9574f3adc8a0d01e3daa5c81a80ab1253416ab88f53c6a809` |
| SPost13 4.0.0 | `m/mlogtest.ado` | `f03b7af2a35c9f5595d9d346b01ca27269d0974d9a4143ff1fecb6b48d948ac8` |
| gologit2 3.2.8 | `g/gologit2.ado` | `f6660e65542f732cb8b4d98e5963b1dde6daa1d38b9d1547316176d7f881f7c4` |
| gologit2 3.2.8 | `g/gologit2_autofit.ado` | `4d14d811bc5a205f9976cd3c0b6f8fa1ff350b42ae9fc2a4f6d36f51364f785b` |
| gologit2 3.2.8 | `g/gologit2_lincom.ado` | `c8e92302a9973303210b6454b256d2b50905443b0488f1ac807ffe9a65c47fe2` |
| gologit2 3.2.8 | `g/gologit2_ll.ado` | `c3102a2d5caeed76122cb73bcff5093765708db6a1de019648f49a635d39deb1` |
| gologit2 3.2.8 | `g/gologit2_p.ado` | `79243ff91ac32216e80376a3a7ede8c5ec93a4b6fa03bcb6efc0716e4a64a578` |
| gologit2 3.2.8 | `g/gologit2_svy.ado` | `fc0e44edde22b70f6f416f21b4a720dcfd80e3916acf34632fba0a8bc2abe360` |
| gologit2 3.2.8 | `g/gologit2_svy_check.ado` | `ed2a7027c816c0ecfaa660e4aa10b57e4b60aac814b7cdf52ee8ab10d4a29b52` |
| gologit2 3.2.8 | `g/gologit3_lf2.ado` | `e5f08c79a018ea3631e6be25e54d939875c3dce184a9c5b7c8352bad199132c2` |
| gologit2 3.2.8 | `g/gsvy.ado` | `9d34a2b5e873fff90d3fb6bde1619823fc222799baac7e22fc07861274833110` |
| oparallel 1.0.9 | `o/oparallel.ado` | `b648f1124de0bf3fcb4e2a7bc47d5a32db5eb4b2ba2d51ac13a1091f4eaa7d49` |
| oparallel 1.0.9 | `o/oparallel_ex.ado` | `8f0b63966bd6e7192fe6bdce8030b67421b0b0da6a09b4840a5c32b96ad843a8` |

The R evidence comes from scratch scripts outside the repository, run in R 4.5.3:
- **O0:** `o0_r_compare.R` and `o0_brant.R`.
- **The O2 checks:** `o2_checks.R`, which uses the functions of `validation/23_r_ordinal_reference.R`.
- **Packages:** MASS 7.3.65 and sandwich 3.1.3 from the main library; ordinal 2026.7-26, marginaleffects 1.0.0, brant 0.3-0 and VGAM 1.1-14 from the validation scratch library.

---

## 0. Decisions

### The owner's decisions (fixed)

1. **Scope:**
   - the proportional odds logit and probit;
   - model-based, robust and clustered SEs, and probability weights;
   - odds ratios (logit);
   - average marginal effects on each category's probability, and marginal effects at the means;
   - predicted probabilities of each category by factor level;
   - fit statistics;
   - the Brant test (logit, overall and per predictor);
   - the generalized ordered model, for both links. Predictors named in a "Vary across thresholds" box get a coefficient for each threshold: some predictors give the partial proportional odds model, all of them the fully generalized model. It comes with a test of the constraints.
2. **Marginal effects:** one table, with an Outcome column.
3. **An outcome with two categories is rejected,** with a message pointing to Binary Regression.
4. **The bundled dataset satisfies proportional odds.** Departures are tested on a second dataset, which is not bundled.

### The recommendations, with the O0 evidence

| # | Recommendation | O0 evidence | Status |
|---|---|---|---|
| 5 | One analysis, `ordreg`, menu title "Ordered Regression (Logit/Probit)", estimator `ordreg_fit()`. An empty "Vary across thresholds" box gives the proportional odds model | gologit2 with no constrained predictors is the fully generalized model, and with `pl` (every predictor constrained) it reproduces `ologit`: $\hat\beta$ within $2 \times 10^{-8}$ and $\ell$ equal (O0 j). One estimator covers both | Kept, with OD6: how the box relates to Covariates and Factors |
| 6 | Defaults as in the binary analysis: logit, model-based SEs from the observed information, $z$ inference, R conventions first | Stata's OIM variance is the inverse observed information, within $1.9 \times 10^{-12}$ (logit) and $3.6 \times 10^{-13}$ (probit) (O0 a); $z$ under every SE type (O0 c); `clm`'s model-based SEs agree within $1.3 \times 10^{-11}$ (Section 2) | Kept |
| 7 | Outcome: numeric with three or more distinct values, in value order, or a factor with three or more levels, in listed order (CONVENTIONS 4) | Stata orders numeric codes by value and ignores their spacing and sign: codes $y/2 + 0.25$, $y^2$ and $y - 3$ give $\hat\beta$ identical to the codes 1 to 5 (mreldif 0), and `e(cat)` lists the values in ascending order (O0 a). It fits 60 and 120 categories without complaint (O0 a) | Kept, with OD4's limits on the number of categories |
| 8 | Thresholds, no intercept: $P(Y \le j) = F(\kappa_j - x'\beta)$, so a positive coefficient moves toward higher categories. Thresholds labeled in R's style, "1\|2". The generalized model uses the same form with $\beta_j$ | The formula reproduces Stata's $\ell$ within $6.5 \times 10^{-16}$ (logit) and $4.8 \times 10^{-16}$ (probit) (O0 a). Raising x1 by 1 raises the mean $P(Y = 5)$ from 0.1012 to 0.1627 ($\hat\beta_{x1} = 0.588$) (O0 a). `polr` and `clm` use the same form and signs (Section 2). The mapping to gologit2, `clm(nominal = )` and `vglm()` was verified (Section 1, "The generalized model") | Kept |
| 9 | Negative predicted probabilities in the generalized model: the estimates are reported, with a WARNING Notice giving the number of rows affected | gologit2 reports the fit and prints "WARNING! 451 in-sample cases have an outcome with a predicted probability that [is] less than 0." on a constructed outcome whose cumulative curves cross (O0 j) | Kept |
| 10 | The test of the proportional odds constraints: likelihood ratio under model-based SEs, Wald otherwise (CONVENTIONS 3) | Stata's `lrtest` of `ologit` against gologit2 needs `force` ("test involves different estimators"), and then gives LR $\chi^2(3) = 7.38$ for x2 and $\chi^2(12) = 32.64$ for the fully generalized model. The latter equals `oparallel`'s likelihood-ratio test (O0 i, j) | Kept |
| 11 | gologit2's autofit (the stepwise choice of constraints) is deferred | | Kept |
| 12 | Version 0.4.0 | | Kept |

### The owner's decisions on O0 (2026-10-29)

- **OD1. The Brant reference is SPost13's `brant, detail`.** It gives the overall statistic and a test for each predictor, with their df. `oparallel` is kept as a cross-check of the overall statistic only.
  - **On the O0 data:** `brant, detail` gives "All | 38.78 0.000 12" and per-predictor rows x1 19.20, x2 5.25, d2 1.17 and d3 7.12, each on 3 df. `r(chi2)` is 38.78399793936577, and `r(ivtests)` holds each predictor's $\chi^2$ and $p$; the df appear only in the display.
  - **The formula:** Brant's (1990) statistic, computed in R from the $J - 1$ binary logits fit to a gradient below $10^{-10}$, is within $8.1 \times 10^{-10}$ of `brant`'s overall statistic and $1.6 \times 10^{-9}$ of its per-predictor $\chi^2$ ($1.3 \times 10^{-8}$ for the $p$-values). The df agree exactly.
  - **The cross-check:** `oparallel`'s overall statistic, 38.78402876070332, is $7.9 \times 10^{-7}$ from `brant`'s. That is inside the CONVENTIONS 7 rule, but with little room to spare.
  - **`brant::brant`** (R) is reported, not used:
    - its per-predictor rows sit $1.1 \times 10^{-4}$ from `brant, detail` and from the formula;
    - its "Omnibus" (38.88) sits $2.6 \times 10^{-3}$ from them;
    - neither meets the rule.
    - **The cause** (R2c of 1.0.0, 2026-11-12), not the ordered fit's precision, since a `polr()` fit within $3 \times 10^{-13}$ of `clm()`'s gives the same numbers. `brant::brant` fits its binary logits at `glm()`'s default tolerance; fitted to convergence, its per-predictor statistics match the formula within $10^{-7}$. It also fills the lower off-diagonal blocks of the slopes' covariance without transposing them, which changes only its omnibus statistic: 11.172 against the formula's 11.164 on `sim_ordinal`, with converged logits.
    - **The module's Brant test matches its Stata reference** from SPost13's `brant`: `tests/testthat/test-ordreg-parity-stata.R`, rerun on 2026-11-12, gave 16 tests and 1,186 expectations with 0 failed.
- **OD2. The Brant test is shown only for unweighted logit fits with model-based SEs.** Otherwise it is hidden, with a footnote pointing to the test of the constraints, which uses the selected SEs (recommendation 10).
  - **The reason, from what `brant` itself does (O0 i):**
    - after a weighted fit it stops: "brant does not work with weights" (r(9992));
    - after `vce(cluster cluster_id)` it runs and reports the same statistic as after the unclustered fit, 38.78399793936604 against 38.78399793936577 (relative difference $7 \times 10^{-15}$), so it ignores the clustering without saying so;
    - after `vce(robust)` it does the same ($6.8 \times 10^{-15}$);
    - after `oprobit` it stops: "brant can only be used after ologit" (r(9991)).
  - So Stata offers no Brant test that accounts for weights or clustering, and none for probit. `oparallel` behaves the same way: "pweight not allowed" (r(101)), and the same statistic after `vce(cluster)`.
  - With no identified slopes, the Brant test is not computed; the cell is blank and a footnote says why.
  - When a predictor is omitted for collinearity, the Brant test uses the identified slopes. Stata's brant returns incorrect statistics in this case; its reference is the model refit without the omitted term (script 21a).
  - **Under clustering the Brant test over-rejects.** In script 25's design A (proportional odds true, 40 clusters, 500 replications), Brant overall rejected at 0.162 at the 5% level, with the package and script 23's formula agreeing. By predictor: 0.198 for x2, which has a cluster-level component ($x_2 = c_g + e$), against 0.054 for x1, which has none. The `brant_independence` footnote stays; its wording is to be reviewed at O4.
- **OD3. The data are simulated from the ordered model itself.** `sim_ordinal` and `sim_ordinal_npo` draw each outcome from the ordered logit with a cluster copula, the one used in the binary Monte Carlo. Each row's latent uniform is exactly uniform, so each dataset's marginal model is exactly the ordered logit it is drawn from (Section 4, "Simulated data"). **Proportional odds therefore holds exactly in `sim_ordinal`.**
  - **Why:** cutting `sim_ols`'s heteroskedastic `y` does not give proportional odds. On `y5` the Brant test rejects it ($\chi^2(12) = 38.78$, $p = 0.0001$; Wolfe–Gould 31.85, LR 32.64, Wald 34.25) (O0 i).
- **OD4. The number of categories.** `ologit`, `polr` and `clm` fit 120 categories without complaint (O0 a). A Continuous variable placed in the outcome box by mistake would get one threshold per distinct value.
  - **More than 20 distinct values:** the outcome is fitted, with the WARNING Notice `dep_many_categories`: "{dep} has {k} categories. If it is a continuous measure, Linear Regression may be more suitable."
  - **More than 100:** the outcome is rejected (`dep_too_many_categories`).
  - **Both are departures from R and Stata's `ologit`** ("Conventions and exceptions").
  - **Support for the threshold of 20:** gologit2 refuses an outcome with more than 20 categories unless `force` is given. It prints "{y} has {M} categories - a maximum of 20 is normally allowed" and "Make sure you are using an ordinal dependent variable", then exits with r(149) (`gologit2.ado`, lines 306–311). `ologit` has no limit.
- **OD5. No $z$ or $p$ for thresholds and predicted probabilities.** The threshold table and the predicted-probability table show the estimate, the SE and the CI only.
  - **Stata:** it shows thresholds without $z$ or $p$, and leaves them missing in `r(table)` (O0 f).
  - **The departure:** `summary(clm)` shows them. A threshold's $z$ tests whether the threshold is zero, but the threshold's value depends on the location of the latent scale, which is arbitrary. The predicted-probability rule follows the binary analysis (L5).
- **OD6. The Vary box takes predictors already in the model** (owner decision at O4, 2026-10-29: design C of the Stage A report, replacing the O1 decision that the box took variables of its own). Its variables come from a second variable list, "Predictors in the model", that the handlers in `jamovi/js/ordreg.js` fill from Covariates and Factors, as jmv's analyses fill a supplier from their model (CLAUDE.md's one exception to "No JavaScript"). A Vary variable enters as a covariate when it is in Covariates and as a factor when it is in Factors (every level varies). Removing a variable from Covariates or Factors removes it from Vary across thresholds (`utils.checkValue()`, as jmv uses it for a list option).
  - **Why JavaScript:** a box limited to the model's terms needs an events handler in both series. The client refuses a `Supplier`, or a `VariableSupplier` with `populate: manual`, without an update handler, and `populate` takes only `auto` or `manual` (Stage A, question 1(b)).
  - **Headless and syntax calls,** where nothing prunes, reject a Vary variable that is in neither Covariates nor Factors (`vary_not_in_model`).
  - **The estimator keeps its O1 interface:** each variable in one of `covs`, `factors` and `vary`. The layer passes Covariates and Factors without the Vary variables (`ordreg_layer_model()` in `R/ordreg.b.R`), so in the estimator a Vary variable comes after the other predictors of its box ("Data handling"). The tables list the terms in the user's order (owner decision, before O5): covariates, then factors, each in box order, with a Vary term in its place and its threshold rows grouped there.
  - **To check:** O5 confirms the filling and the pruning in both series (Section 7, item 19).
  - **What O5 found and fixed** (the first live run, 2.7.41; the Stage B build had only been checked to compile):
    - the panel is jus 3.0, and jus 3.0 takes its handlers from `jamovi/js/<analysis>.js` by name (`view_updated`, `covs_changed`, `factors_changed`, `varySupplier_updated`, `varySupplier_changed`), with the helpers as `utils`, as jmv's anova does. The Stage B file, `ordreg.events.js` wired through `events:` keys in `.u.yaml` (the jus 2.0 way, as in jmv's logregord), compiled but never ran, so the list stayed empty. Its replacement, `ordreg.js`, has the same logic;
    - the list is a `VariableSupplier` with `populate: manual` (as jmv's logregbin fills its marginal-means box), not a plain `Supplier`, whose items are terms;
    - `vary` has no `permitted` list: the supplier's items carry no measure type, so a permitted list made the box refuse every item. The box only ever receives variables from Covariates and Factors, whose types those boxes check.
- **Odds ratios.** Thresholds are never exponentiated, in either model, as in `ologit, or`. gologit2's `or` also exponentiates its constants (Section 2, "Stata equivalents").

---

### Conventions and exceptions

This analysis follows `CONVENTIONS.md`, cited below as "CONVENTIONS n":
- **Section 1, "The model":** inference and convergence follow CONVENTIONS 3; data handling, the outcome rules and the weights follow CONVENTIONS 4.
- **Section 2:** follows CONVENTIONS 6.2, with every R entry verified by running R in O0.
- **Section 3:** follows CONVENTIONS 5 (messages and labels), 6 (bridges) and 8 (shared building blocks: the binary analysis's term keys, factor handling, Notices and jamovi-layer helpers).
- **Section 4:** follows CONVENTIONS 7 (validation and the UI suite).

Departures from Stata and R are made under CONVENTIONS 2.3. Each is recorded in Section 2, in the README's known behaviors (O7) and in the message the user sees:
- **two-category outcomes are rejected** (decision 3). Stata fits them as `logit`, with cut1 = −`_cons` (O0 g);
- **a factor level whose rows all lie in the lowest, or all in the highest, category is omitted** with its rows and a WARNING Notice. Stata reports a coefficient of −23.29 (SE 3,075) under "converged = 1", with only the note "101 observations completely determined. Standard errors questionable." (O0 g);
- **an outcome with more than 20 categories gets a WARNING Notice suggesting Linear Regression, and one with more than 100 is rejected** (OD4). `ologit`, `polr` and `clm` fit any number of categories without comment (O0 a); gologit2 refuses more than 20 without `force`;
- **thresholds and predicted probabilities have no $z$ or $p$** (OD5). This departs from `summary(clm)`, because a threshold's $z$ tests a value that depends on the arbitrary location of the latent scale. Stata also leaves them out (O0 f);
- **the weighted model-based fit is rejected,** as in the binary analysis. Stata refuses it too (O0 d), so this agrees with Stata and departs only from R;
- **the Brant test is hidden under robust, clustered and weighted fits** (OD2). There Stata's `brant` refuses (weights) or ignores the SE choice (clustering, robust).

The log-likelihood label follows CONVENTIONS 5, as in the binary analysis: "Log likelihood" unless weights are set. Stata writes "Log pseudolikelihood" under any robust or clustered fit, even unweighted (O0 b, d).

Exceptions and additions to CONVENTIONS, each with its reason:
1. **The Brant test is hidden under robust, clustered and weighted fits** (OD2). CONVENTIONS 4 hides likelihood statistics under weights only. Reason: the Brant variance assumes independent, unweighted rows, and neither Stata nor R offers a robust version to validate against.
2. **The "R equivalent" blocks (CONVENTIONS 6.4): done in R2c of version 1.0.0 (2026-11-12),** in the binary analysis's form (LOGIT_SPEC Section 3). The design was approved by the owner with seven changes.
   - **Where:** README.md, "Ordered regression in R", markers `r-equivalent-ordreg`. Three blocks:
     - **the setup block:** the four settings `link`, `se`, `weights` and `level`; one complete-cases step over every variable used; shared base-R functions; and the Brant test;
     - **the proportional odds block;**
     - **the generalized block,** with `x2` in Vary across thresholds.

     Between them they reproduce every table, for the bundled `sim_ordinal`, `y_ord` on `x1` and `x2` with `f1`.
   - **The proportional odds block:**
     - `clm()` at `gradTol = relTol = 1e-12`;
     - the variance: `vcov()`, `sandwich()` × $n/(n-1)$, or `vcovCL(type = "HC0", cadjust = TRUE)`, each argument written out;
     - `coeftest()` and `coefci()` with `df = Inf`;
     - `avg_slopes()` and `avg_predictions()` with `numderiv = "richardson"` and `wts` under weights;
     - the MEMs in base R.
   - **The generalized block** (R0-D3 (a): it works, so it is kept): `clm(nominal = ~ x2)`, with $\gamma_j = -\delta_j$. Its scores, robust and clustered variances, test of the constraints, AMEs, MEMs and predictive margins are written in base R from Section 1's unified form. They call nothing in the package: checked, no name the package defines is used, and nothing in `R/` was copied.
   - **The Brant test:** Brant's formula, as in Section 1, with the binary logits fitted to convergence (`glm()`, then once more from its own estimates). `brant::brant` differs (Section 0, OD1 note).
   - **The known difference:** `clm()` does not detect a factor level whose rows all lie in the lowest or highest category. It warns "Hessian is numerically singular"; the module omits the level.
   - **The test,** `tests/testthat/test-ordreg-r-equivalent.R`, covers:
     - both models and both links, under every SE and weight case;
     - 90%;
     - missing values;
     - zero, negative and missing weights;
     - an Ordinal factor;
     - 10 and 3 clusters (the Wald and constraint tests blank);
     - an empty category;
     - the text outcome `y_ord_f`, its levels set by hand as the README says;
     - the known difference.

     At R2c: 3,157 expectations, 0 failed.
3. **The generalized model's Stata reference is Stata's `ml` with an analytic evaluator, not gologit2** (owner decision, 2026-10-29). Script 22 fits $P(y > j) = F(\theta_j)$, $\theta_j = x'b_j + c_j$ (gologit2's form, $c_j = -\kappa_j$), with an `lf2` evaluator written for it: analytic scores and Hessian, for logit and probit. The predictors that do not vary share one $b$ through constraints. It is maximized with `ml maximize` at the script 22 tolerances, with `ml`'s own `vce()` for OIM, robust, clustered and the two weighted cases.
   - **The polish step:** after `ml maximize` stops, if any element of the gradient is $10^{-10}$ or more, script 22 takes one plain Newton step, $b + gV$. Here $g$ and $V = (-H)^{-1}$ are the evaluator's analytic gradient and inverse Hessian at $b$, from an OIM evaluation (`iterate(0)`) with the weights as iweights, so that $H$ is the weighted Hessian and $V$ respects the constraints. The requested fit is then evaluated at the new $b$ with `iterate(0)`. This is repeated at most five times, and the number of steps is recorded (`polish_steps`).
     - **Why:** `ml maximize` does not take a step once the gain in the log likelihood ($g'Vg/2$, about $10^{-18}$ here) is below the precision of the log likelihood. In the O2 dry run two fits (logit, fully generalized, weighted robust and weighted clustered) stopped with the gradient at $1.2 \times 10^{-8}$; one step brought it to $1.45 \times 10^{-13}$. No other fit needed a step.
   - **Margins:** AMEs and predicted probabilities from Stata's `margins`, through a predict program and `e(marginsdefault)`, with `margins`' delta-method SEs.
   - **MEMs by `nlcom`** (owner decision, 2026-10-29): each MEM is written as a closed-form function of `_b[]` at the covariate means (weighted means when weighted), $\partial P_m/\partial x_k = f(\theta_{m-1})\,b_{m-1,k} - f(\theta_m)\,b_{m,k}$ for a continuous term and $P_m(f_1 = l) - P_m(f_1 = 1)$ for a level of f1, and `nlcom` computes it and its delta-method SE.
     - **Why:** in the O2 dry run, `margins, dydx(*) atmeans` through the predict program differentiates numerically twice, once for the derivative in $x$ and once for the delta-method Jacobian. Its MEM SEs for x1 and x2 were up to $7.1 \times 10^{-7}$ from R's, and 10 generalized-model MEM p-values and CI bounds failed the CONVENTIONS 7 rule, at $1.0$ to $4.3 \times 10^{-6}$. R's analytic MEM Jacobian matches a Richardson Jacobian within $10^{-10}$. AMEs pass, because averaging over the rows smooths the error.
     - **Checks in script 22:** `nlcom`'s Jacobian (from `testnl`'s `g()`, which `nlcom` calls) and its SEs against a Richardson Jacobian of the same expressions; and the `nlcom` estimates and SEs against `margins, dydx(*) atmeans` within $10^{-6}$, the size of `margins`' numerical error, to confirm the expressions are the same quantity. The `margins` MEMs are kept as block `mem_margins` and reported, not judged, in script 24.
     - The proportional odds model's MEMs stay with `margins`; they pass (within $2.4 \times 10^{-7}$ in the dry run).
   - **The constraint tests:** Wald with `test`; LR from the two log likelihoods.
   - **Why not gologit2:** gologit2 fits with numerical derivatives (`ml model lf`, line 371 of `gologit2.ado`), which leave it about $5 \times 10^{-7}$ from the maximum whatever the tolerance. In the O2 dry run that grew to about $10^{-5}$ in off-diagonal covariances, z values and p-values. There were 496 values outside the CONVENTIONS 7 rule, while its coefficients, SEs, margin SEs and constraint-test statistics stayed within $10^{-6}$.
   - **Its role now:** gologit2 is kept in script 22 as a reported cross-check (models `npl_gologit2`, `full_gologit2`). Script 24 reports its differences from the `ml` reference and from R and judges none of them, as for `oparallel`.
   - **The checks the `ml` reference must pass:** the gradient below $10^{-10}$ in every element; the log likelihood equal to gologit2's within $10^{-12}$ (relative; gologit2's multiplied by the mean weight when weighted); the estimates equal to gologit2's within $10^{-6}$. They are asserted before any file is saved.
   - **The proportional odds model is unchanged:** `ologit` and `oprobit` remain its Stata reference. VGAM stays in script 23 as a cross-check of the generalized estimates and log likelihood.
4. **All Stata code is validation-only and never ships:** scripts 19 to 22, the `ml` evaluator, its predict and fit programs, and the user-written commands (SPost13, gologit2, oparallel). It lives in `validation/` and in `jamovi_dev\tools\stata_ado`, outside the module. Hard rule 7 keeps `validation/` out of the `.jmo`. **At the next build** the `.jmo` listing is checked: it must hold no `.do`, `.ado`, `.log` or `.dta` file and nothing from `validation/` or `uitest/`.

---

## 1. The model

$y_i \in \{1, \dots, J\}$, $J \ge 3$, is the outcome's category, in the order of decision 7. $x_i$ holds the $k$ predictor columns, with no intercept. $F$ is the link's distribution function, $\Lambda$ for logit and $\Phi$ for probit, with density $f$ and derivative $f'$: for logit $f = \Lambda(1 - \Lambda)$ and $f' = f(1 - 2\Lambda)$; for probit $f = \phi$ and $f'(z) = -z\phi(z)$. $w_i > 0$ is the probability weight, with $w_i = 1$ unweighted. $n$ is the number of rows used, $W = \sum_i w_i$, and $G$ is the number of clusters.

**The proportional odds model:**

$$P(y_i \le j \mid x_i) = F(\kappa_j - x_i'\beta), \quad j = 1, \dots, J-1, \qquad \kappa_1 < \dots < \kappa_{J-1},$$

with $\kappa_0 = -\infty$ and $\kappa_J = +\infty$. A positive $\beta_v$ moves probability toward higher categories.

**The generalized model.** The predictors are split into parallel ones $x_{P}$ (Covariates and Factors, less those in the Vary box) and non-parallel ones $x_{N}$ (the Vary box, OD6):

$$P(y_i \le j \mid x_i) = F(\kappa_j - x_{P,i}'\beta - x_{N,i}'\gamma_j).$$

An empty Vary box gives the proportional odds model, and an empty Covariates and Factors gives the fully generalized model. The thresholds are not constrained to be ordered; the fitted cumulative probabilities can then cross, which gives negative category probabilities (recommendation 9).

**The unified form.** Both models are linear in the parameters at each threshold. Write $\theta = (\beta, \gamma_1, \dots, \gamma_{J-1}, \kappa_1, \dots, \kappa_{J-1})$ and, for row $i$ and threshold $j$,

$$\lambda_{ij} = a_{ij}'\theta, \qquad a_{ij} = (-x_{P,i},\ -x_{N,i} \otimes e_j,\ e_j),$$

with $e_j$ the $j$-th unit vector of length $J - 1$, and $\lambda_{i0} = -\infty$, $\lambda_{iJ} = +\infty$. Then $P(y_i \le j) = F(\lambda_{ij})$, and the probability of row $i$'s category is $P_i = F(\lambda_{i,y_i}) - F(\lambda_{i,y_i - 1})$. Every formula below uses this form, so one implementation serves both models.

**The log likelihood,** or pseudo-likelihood with weights:

$$\ell(\theta) = \sum_i w_i \ln P_i.$$

Write $u = \lambda_{i,y_i}$ and $l = \lambda_{i,y_i-1}$ for row $i$'s upper and lower bounds, and $a_u$, $a_l$ for their $a$ vectors (with $f(\pm\infty) = f'(\pm\infty) = 0$).

- **The score of row $i$:** $s_i = w_i\,\{f(u)\,a_u - f(l)\,a_l\}/P_i$.
- **The observed information:**
$$H = \sum_i w_i \left[ \frac{s_i s_i'}{w_i^2} - \frac{f'(u)\,a_u a_u' - f'(l)\,a_l a_l'}{P_i} \right].$$

In the proportional odds model, $a_{ij} = (-x_i, e_j)$. This gives the familiar $\partial \ln P_i/\partial\beta = -x_i\{f(u) - f(l)\}/P_i$ and $\partial \ln P_i/\partial\kappa_m = \{f(u)\mathbf 1(m = y_i) - f(l)\mathbf 1(m = y_i - 1)\}/P_i$. O0 checked these scores in Mata. The score sum at Stata's estimate is $8.5 \times 10^{-9}$ (logit) and $2.9 \times 10^{-6}$ (probit, at Stata's default tolerance), and the inverse of the Hessian reproduces Stata's `e(V)` (O0 a).

**The null model** is the thresholds-only fit. Its log likelihood is closed-form, $\ell_0 = \sum_j W_j \ln(W_j / W)$, with $W_j$ the weighted count of category $j$; on the O0 data Stata's `e(ll_0)` is −2992.8319 (O0 a).

### Estimation

Newton–Raphson on $\ell$ with the observed information $H$, as in the binary analysis (LOGIT_SPEC Section 1, "Estimation"), with these changes:
- **Start:** $\beta = 0$, and $\kappa_j = F^{-1}(\sum_{m \le j} W_m / W)$, the thresholds-only MLE. **In the generalized model** the start is the proportional odds fit on the same columns (also the null of the LR constraint test), each varying coefficient copied to every threshold; if that fit does not converge, the thresholds-only start.
- **The feasibility rule.** Step-halving also halves any step that would make some $P_i \le 0$, and the log likelihood is $-\infty$ there. In the proportional odds model a step must also keep the thresholds strictly increasing (below). **In the generalized model the thresholds are not constrained:** a step is feasible when every row's own-category probability is positive, $u_i > l_i$ with $u_i = \lambda_{i,y_i}$ and $l_i = \lambda_{i,y_i-1}$, and that is the only check. At an MLE every row's own category has positive probability. Other categories' probabilities may be negative (recommendation 9).
- **Numerical stability:** $P_i$ is computed as $F(u) - F(l)$ when $u \le 0$, and as $\bar F(l) - \bar F(u)$, with $\bar F = 1 - F$ from the upper tail, otherwise. Both $F$ and $\bar F$ are computed on the log scale (`plogis` and `pnorm` with `log.p = TRUE`).
  - **Close bounds** (O3g). When $u - l < 10^{-3}$, both finite, the difference of the two log probabilities loses relative precision, so $\ln P_i$ is computed from the width $d = u - l$: for logit exactly, $\ln(\text{expm1}(d)) - u + \ln F(u) + \ln F(l)$ when $u > 0$ and its mirror $l + \ln(\text{expm1}(d)) + \ln F(-l) + \ln F(-u)$ otherwise; for probit by the expansion of $\int_l^u \phi$ about the midpoint $m$, with $h = d/2$, $2h\,\phi(m)\{1 + h^2(m^2 - 1)/6 + h^4(m^4 - 6m^2 + 3)/120\}$, whose next term is below $10^{-11}$ (relative) for $h \le 5 \times 10^{-4}$ and $|m| \le 100$. Checked against numerical integration within $10^{-9}$ on the log scale for widths from $2 \times 10^{-12}$ to $10^{-3}$ and midpoints from $-30$ to $30$, and the two methods agree where they meet (`test-ordreg-gen-misc.R`). It applies in both models; no proportional odds fit in the suite reaches it (all 543 calls `identical()`).
  - **Signed probabilities.** The fitted probability of a category a row does not have is computed with its sign, $\pm\exp(\ln|F(\lambda_j) - F(\lambda_{j-1})|)$, so a negative probability too small for double precision is still counted (nc1 with x1 varying: $-4.2 \times 10^{-22}$ for the row with x1 = 120, which Stata's `predict`, computing $1 - F$ in double precision, rounds to 0; `clm`'s count agrees with the package's).
- **Equilibration and the convergence rule:** as in the binary analysis, $g'H^{-1}g \le 10^{-20}$ and $\max_j |d_j|/\sqrt{(H^{-1})_{jj}} \le 10^{-8}$, with a limit of 300 iterations. The Newton loop and the `separation_combination` trigger are shared with the binary analysis in `R/ml_common.R` (`ml_newton()`, `ml_combination_check()`; owner decision, O3 design), with `binreg`'s functions as thin wrappers. Before any ordered code was written, every `ols_fit()` and `binreg_fit()` result the test suite produces (381 calls) was shown `identical()` before and after the change, the suite passed (167 tests, 0 failed), and a rerun of script 18 gave outputs byte-identical to the committed ones.
- **The thresholds are estimated directly,** not through increments. Every category present has rows, and for a row in category $j$, $P_i > 0$ requires $\kappa_{j-1} < \kappa_j$, so a step that keeps every $P_i > 0$ keeps the thresholds ordered. Step-halving also rejects a step with non-increasing thresholds, as a guard. The MLE is interior, so $\hat V = H^{-1}$ is the thresholds' variance directly, with no mapping.
- **Concavity:** Pratt (1981, *JASA* 76, 103–106) shows that the ordinal regression log likelihood is concave when the log of the density of the latent error is concave, which holds for the logistic and the normal. **Not verified:** this comes from the paper's abstract and from papers citing it; the full text was not read. The estimator's guards (step-halving, the feasibility check, the convergence rule and the `separation_combination` trigger) do not depend on it.
- **Stata's defaults are close here** (O0 h). Against fits at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`:
  - `ologit` is within $1.7 \times 10^{-11}$ ($\hat\beta$) and $3.2 \times 10^{-13}$ ($\hat V$) unweighted, and $9.2 \times 10^{-12}$ and $8.1 \times 10^{-13}$ weighted and clustered;
  - `oprobit` is within $1.4 \times 10^{-9}$ and $1.8 \times 10^{-11}$;
  - $\ell$ agrees exactly in every case, and each tight fit needs one iteration more (4 and 5 for `ologit`, 3 and 4 for `oprobit`).
  - The same holds for robust, clustered and weighted robust fits (script 19, part h, now covers all five cases).
  - So unlike the binary analysis, Stata's defaults already meet CONVENTIONS 3's 1e-8. The references still use the tight tolerances, for uniformity (owner decision, 2026-10-29).
- **gologit2's precision is limited by its numerical derivatives.**
  - **The tolerances:** it accepts `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)` (rc 0, converged) for both links and both generalized models (script 19, part j).
  - **The cause:** it fits with `ml model lf` (line 371 of `gologit2.ado`), so its gradient and Hessian are numerical.
  - **The result:** at its tight estimate the analytic gradient of the log likelihood is still $4$ to $7 \times 10^{-5}$, against $10^{-13}$ at `clm`'s. Its coefficients sit up to $1.6 \times 10^{-7}$ (relative) from the MLE, and its SEs up to $7.7 \times 10^{-8}$. Its log likelihood equals `clm`'s within $3 \times 10^{-15}$, and its default fit is within $1.2 \times 10^{-6}$ of its tight one.
  - **For the references:** coefficients and SEs pass the CONVENTIONS 7 rule ($10^{-6}$), but in the O2 dry run off-diagonal covariances, z values, p-values and margin estimates did not. So the generalized model's Stata reference is Stata's `ml` with an analytic `lf2` evaluator, and gologit2 is a reported cross-check ("Conventions and exceptions", exception 3).

### Standard-error options

| Option | Variance estimator | Stata equivalent | R reference |
|---|---|---|---|
| Model-based (OIM), the default | $H^{-1}$ | `ologit`, `oprobit`, `gologit2` (default) | `vcov(clm_fit)` |
| Robust | $\frac{n}{n-1} H^{-1}\left(\sum_i s_i s_i'\right) H^{-1}$ | `vce(robust)` | proportional odds: `sandwich::sandwich(clm_fit)` $\times\, n/(n-1)$; generalized: the same sandwich with scores written in the reference script |
| Clustered | $\frac{G}{G-1} H^{-1}\left(\sum_g S_g S_g'\right) H^{-1}$, $S_g = \sum_{i \in g} s_i$ | `vce(cluster g)` | proportional odds: `sandwich::vcovCL(clm_fit, type = "HC0")` ($G/(G-1)$ by default); generalized: as for robust |

`sandwich::estfun()` refuses a `clm(nominal = )` fit ("estimating functions for scale regression not implemented yet"), though `bread()` works. So the R reference writes the scores itself, from the unified form. For the proportional odds model it checks them against `estfun()` within $10^{-9}$, and its sandwich against `sandwich()` and `vcovCL()` within $10^{-10}$ (O2 checks).

The multipliers were confirmed by recomputing Stata's `e(V)` in Mata (O0 b), with the observed information as the bread:
- **Robust:** $n/(n-1)$, with mreldif $4.0 \times 10^{-12}$ (logit) and $8.2 \times 10^{-13}$ (probit). The alternatives give $6.1 \times 10^{-6}$ (a multiplier of 1) and $4.3 \times 10^{-5}$ ($n/(n-k)$).
- **Clustered:** $G/(G-1)$ alone, $5.6 \times 10^{-12}$ (logit) and $1.0 \times 10^{-12}$ (probit). Adding $(n-1)/(n-k)$ gives $6.7 \times 10^{-5}$.
- **With probability weights:** the same rules, with $n$ counting rows: $4.9 \times 10^{-12}$ (weighted robust) and $6.9 \times 10^{-12}$ (weighted clustered), logit; $1.0 \times 10^{-12}$ and $1.5 \times 10^{-12}$, probit (O0 d).

### Inference

- **Coefficient tests:** $z$ and normal-based CIs under every SE type (O0 c: "test statistic row of r(table): z; df row: .").
- **The model test,** on $q$ degrees of freedom, $q$ being the number of slope parameters ($k$, or $k_P + k_N(J-1)$ in the generalized model):
  - **under OIM:** the likelihood-ratio test against the thresholds-only fit. Stata gives LR $\chi^2(4) = 341.73$ (O0 a), and gologit2 gives $\chi^2(7) = 349.11$ when x2 varies (O0 j);
  - **otherwise:** the Wald test of the slopes. Stata gives 268.22 (robust) and 176.22 (clustered), each reproduced in Mata from `e(V)` (O0 b).
- **Pseudo $R^2$:** McFadden's $1 - \ell/\ell_0$, shown with weights with a footnote (CONVENTIONS 4). Stata shows it with weights (0.0550) (O0 d).
- **Thresholds:** estimate, SE and CI, with no $z$ or $p$ (OD5).

### Odds ratios (logit only)

$\exp(\hat\beta_v)$, with SE $\exp(\hat\beta_v)\,\text{se}_v$ and the CI transformed from $\hat\beta_v$'s. It is the odds ratio for a higher category against a lower or equal one, the same at every threshold. In the generalized model, each $\gamma_{vj}$ gives its own odds ratio, for threshold $j$. **Thresholds are never exponentiated, in either model** (owner decision, 2026-10-29), as in Stata's `ologit, or`, which notes "Estimates are transformed only in the first equation to odds ratios." (O0 f). gologit2's `or` also exponentiates its constants (`_cons` 7.51313 = $e^{2.0167}$, O0 j), so for the generalized model the module's odds ratios match gologit2's slopes only (Section 2, "Stata equivalents").

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W15.

### Marginal effects

$P_{ij}(x) = F(\lambda_{ij}) - F(\lambda_{i,j-1})$ is the probability of category $j$. With $b_{vj}$ the coefficient of covariate $v$ at threshold $j$ ($\beta_v$, or $\gamma_{vj}$ if $v$ varies) and $b_{v0} = b_{vJ} = 0$:
- **The AME of covariate $v$ on category $j$:** $\frac{1}{W}\sum_i w_i\left\{-b_{vj} f(\lambda_{ij}) + b_{v,j-1} f(\lambda_{i,j-1})\right\}$.
- **A factor level:** the average discrete change from the reference level, $\frac{1}{W}\sum_i w_i \{P_{ij}(\text{level}) - P_{ij}(\text{reference})\}$.
- **The MEM:** the same at the weighted means of the design columns, with factor indicators at their weighted sample proportions. These are Stata's `atmeans` values: x1 −0.0501, x2 −0.1719, Low 0.4125, Middle 0.344, High 0.2435 (O0 e).
- **Predicted probabilities by factor level:** $\frac{1}{W}\sum_i w_i P_{ij}(x_i \text{ with the factor set to the level})$, for every level and category.
- **SEs:** delta-method, $\hat V_{\text{AME}} = J \hat V J'$, with the analytic Jacobian $J = \partial\,\text{AME}/\partial\theta$. For a covariate, the term's derivative is $-(\partial b_{vj}/\partial\theta) f(\lambda_{ij}) - b_{vj} f'(\lambda_{ij})\,a_{ij}$, and the same at $j - 1$.
- **The table** has an Outcome column (decision 2): one row per term and category. The effects of each term sum to zero across the categories. Stata's sums are below $5 \times 10^{-17}$ (O0 e).

O0 checked the formulas against Stata. `margins, dydx(*)` covers every outcome by default, as `predict(pr outcome(#))` for each $j$ (O0 e). Its x1 AMEs (−0.0500849, −0.0597659, −0.0082192, 0.0678783, 0.0501917) are those of the formula above (−0.0500848816, …), and the factor rows are discrete changes ("dy/dx for factor levels is the discrete change from the base level"). The same holds weighted and clustered, and for probit. `margins f1` gives all 15 level × outcome probabilities.

### The Brant test (logit)

For each threshold $j$, fit the binary logit of $\mathbf 1(y_i > j)$ on $z_i = (1, x_i)$, giving $\hat b_j$ and fitted $\hat\pi_{ij} = P(y_i > j)$ (Brant 1990; Long and Freese's `brant`). With $Z$ the matrix of rows $z_i'$ (the intercept and the identified columns) and $H_j = Z'W_{jj}Z$ the information of binary fit $j$, the full coefficient vectors have the covariance blocks, for $j \le m$,

$$\hat V_{jm} = H_j^{-1}\, Z'W_{jm}Z\, H_m^{-1}, \qquad W_{jm} = \operatorname{diag}\{\hat\pi_{im}(1 - \hat\pi_{ij})\},$$

computed with the full inverses $H_j^{-1}$, intercept included; the slopes' covariance $\hat V$ is then the slope block of each $\hat V_{jm}$ (owner decision, O3 design). Taking the slope block of $(X'W_{jj}X)^{-1}$ alone, without the intercept, would give a different matrix. With $D$ the contrasts $b_1 - b_j$, $j = 2, \dots, J-1$:
- **the overall test** is $(D\hat b^*)'(D\hat V D')^{-1}(D\hat b^*)$, on $(J-2)k$ degrees of freedom;
- **the per-predictor test** of $v$ uses only $v$'s contrasts, on $J - 2$ degrees of freedom.

On the O0 data the formula, with the binary logits fit to a gradient below $10^{-10}$, reproduces SPost13's `brant, detail` (O0 i):
- the overall statistic 38.7839979 against `brant`'s 38.7839979, a relative difference of $8.1 \times 10^{-10}$;
- the per-predictor statistics x1 19.2011139, x2 5.2532950, d2 1.1695551 and d3 7.1197053, within $1.6 \times 10^{-9}$, each on 3 df.

With the ordered fit's probabilities in place of $\hat\pi_{ij}$, the statistic is 1.16, so the binary fits' probabilities are essential. Shown for logit, model-based and unweighted (OD2). If a binary fit does not converge (a separated split), the test is blank with a footnote.

**The Brant test assumes independent observations** (owner decision, 2026-10-29). Its variance treats the rows as independent, and Stata's `brant` ignores `vce(cluster)` (OD2). With clustered data, the test of the constraints with clustered SEs should be used instead. The Brant table carries this as a footnote (`brant_independence`, Section 3).
- **The observation that motivated this:** on `sim_ordinal_npo` (seed 29261027), where x1 and Middle are parallel in the true model and only x2 varies, the Brant test rejects for x1 ($\chi^2(3) = 11.44$, $p = 0.0096$) and for Middle ($\chi^2(3) = 9.08$, $p = 0.028$), as well as for x2 ($p = 0.0003$).
- **A guess, to be measured:** this comes from the within-cluster correlation of the copula ($\rho = 0.3$), which the test ignores. It is untested, and the Monte Carlo of O3 measures it (Section 4, design A).
- **The dataset is kept as drawn,** and no test asserts that x1 or Middle fail to reject on it (Section 5).

### The test of the constraints

When the Vary box is not empty, the analysis also fits the proportional odds model and tests $H_0: \gamma_{v1} = \dots = \gamma_{v,J-1}$ for every varying coefficient, on $(J-2) \times$ (number of varying coefficients) degrees of freedom (recommendation 10):
- **under OIM:** $\text{LR} = 2(\ell_{\text{generalized}} - \ell_{\text{PO}})$. Stata's `lrtest po npl, force` gives $\chi^2(3) = 7.377$ for x2, and $\chi^2(12) = 32.643$ for the fully generalized model (O0 j);
- **otherwise:** the Wald test $(R\hat\theta)'(R\hat V R')^{-1}(R\hat\theta)$, with $R$ the contrasts $\gamma_{vj} - \gamma_{v1}$ and $\hat V$ the selected variance. Under weights the LR test is not defined (CONVENTIONS 4), so it is always the Wald test there.
- **Rank** (owner decision, O4): when $R\hat V R'$ has rank below the number of constraints $q$, by the rule of the model test's `wald_unavailable_rank` (`vcov_rank()`), the Wald test is missing and the estimator returns the note `constraint_test_rank` with $G$ (missing unless clustered), the rank $r$ and $q$. With clustered SEs this happens whenever $G - 1 < q$. No O3g result changes: every estimator test passes as before, and script 26 rerun after the change reproduces its five output files byte for byte.

### The generalized model's relation to other software

Verified in O0 on the partial (x2 varies) and fully generalized models, for both links. The figures are at tight tolerances on both sides: gologit2 at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`, `clm` at `gradTol = relTol = 1e-12`, `vglm` at `epsilon = 1e-14` (Section 2).
- **gologit2** fits $P(Y > j) = F(x'b_j + c_j)$. So $b_j = $ our $\beta$ or $\gamma_j$, and $c_j = -\kappa_j$. With every predictor constrained (`pl`) it reproduces `ologit`: $\hat\beta_{x1}$ 0.58843954 against 0.58843952, and $c_1 = 2.037114 = -\text{cut}_1$ (O0 j).
- **`ordinal::clm(nominal = ~ x2)`** fits $P(Y \le j) = F(\theta_j + x_N'\delta_j - x_P'\beta)$. So $\kappa_j = \theta_j$ and $\gamma_j = -\delta_j$. Its coefficients are within $1.6 \times 10^{-7}$ of gologit2's, and its log likelihood within $2.7 \times 10^{-15}$.
- **`VGAM::vglm(cumulative(parallel = FALSE ~ x2))`** fits $\text{logit}\,P(Y \le j) = \alpha_j + x'\beta^V_j$. So $\kappa_j = \alpha_j$ and our coefficients are $-\beta^V_j$. Its coefficients are within $1.6 \times 10^{-7}$ of gologit2's, and its log likelihood within $2.7 \times 10^{-15}$.
- **Where the gap lies:** `clm` and `vglm` agree with each other within $10^{-6}$ (checked in the reference script), and both have gradients near $10^{-13}$. The $1.6 \times 10^{-7}$ is gologit2's numerical-derivative stopping point ("Estimation").

### Outcome

- **Accepted:**
  - a numeric outcome with at least three distinct values among the rows used, in value order, whatever their spacing or sign (recommendation 7; O0 a);
  - **more than 20 categories** among the rows used (numeric values or factor levels present): fitted, with the WARNING Notice `dep_many_categories`. **More than 100:** rejected with `dep_too_many_categories` (OD4);
  - a factor (Nominal or Ordinal in jamovi) with at least three levels present, in the listed order (CONVENTIONS 4).
- **Two categories present** are rejected with `dep_two_categories`, which points to Binary Regression (decision 3).
- **One category present** is rejected with `dep_constant`. Stata stops with "too few categories in variable y_const", r(148) (O0 g).
- **A factor level with no rows** in the estimation sample is left out, with an INFO Notice, and the thresholds are relabeled ("2\|4"). Stata does the same with a numeric outcome missing one value (`e(cat)` = 1 2 4 5, `e(k_cat)` = 4) (O0 g); `clm` drops the empty level (thresholds 1\|2, 2\|4, 4\|5), while `polr` keeps it silently (Section 2).
- **Threshold labels:** "1\|2", …, from the values or the level labels (recommendation 8).

### Data handling

- **As in the binary analysis** (LOGIT_SPEC Section 1, "Data handling"; CONVENTIONS 4 and 8):
  - listwise deletion;
  - treatment contrasts on the first level present;
  - ordered factors converted to unordered for the predictors;
  - collinear terms omitted. For collinearity, a term in Vary across thresholds counts as later than the parallel terms of its box;
  - missing, zero and negative weights, as in `ols` and `binreg`;
  - the few-clusters WARNING.
- **Perfect prediction**, extending the binary analysis's rule to ordered models. O0 established which cases make the MLE infinite (O0 g; Section 2):
  - **A factor level whose rows all lie in the lowest category, or all in the highest,** has an infinite coefficient. Stata reports it as converged ("converged = 1"), with the note "101 observations completely determined. Standard errors questionable.": f_low = −23.29 (SE 3,075) for logit and −6.97 (SE 68.6) for probit, and f_high = +23.99. `polr` gives −18.09 with no warning; `clm` gives −26.17 with "Hessian is numerically singular". The module omits the level and its rows, with a WARNING Notice naming the level, the category and the row count (`level_predicts_extreme`), and repeats the check until none remains. This departs from Stata (CONVENTIONS 2.3).
    - **Reference level:** a reference level in this position is handled as in the binary analysis (`reference_changed`).
    - **A level confined to a middle category** has a finite MLE and is not flagged.
  - **A covariate that separates only an extreme category** has a finite MLE, because the shared slope is identified by the other categories. Stata gives x_low 0.768 (SE 0.032), and `polr` and `clm` agree. It is not flagged, and it is a negative control (Section 5, test 4).
  - **A covariate that orders every category** is rejected as `separation_complete` when every adjacent pair is strictly ordered: $\max(x \mid y = j) < \min(x \mid y = j+1)$ for all $j$, or the mirror. With equality at a boundary it is `separation_quasi`. Not explored in O0: O2's edge do-file records Stata's behavior here.
  - **Separation by a combination of predictors** uses the binary analysis's trigger, adapted:
    1. at least one row's own-category probability is numerically 1, $\ln(1 - P_i) < \ln 2^{-53}$;
    2. and the likelihood rises along the last Newton direction at every $t = 2, \dots, 2^{20}$ by more than $10^{-10}|\ell|$ (C2a), or the equilibrated information degenerates (condition number at least 10-fold at each of the last five iterations, above $10^{14}$, or not factorizable; C2b), or some slope coefficient carries almost no information (C2c): $H_{pp} / \sum_i w_i (a_{u,ip}^2 + a_{l,ip}^2) < 10^{-10}$, with $H$ the unequilibrated observed information at the final iterate and $a_u$, $a_l$ the bound vectors (owner decision, O3g).
    - The calibration and negative controls are those of LOGIT_SPEC, recomputed in O3, plus the extreme-category covariate above.
    - **Why C2c** (O3g). A fit can "converge" because the boundary rows' terms have underflowed: the gradient vanishes, so C2a's rise is 0, and equilibration keeps C2b's condition number small, while the coefficient's information falls toward 0. With x_low varying, the generalized fit converged after 51 iterations with C2a and C2b false and a relative information of $10^{-23}$ (logit).
    - **It changes no O3 result.** Every O3 edge classification is unchanged; all 543 fit calls of the suite are `identical()` before and after (the replay of O3g); and over every design A fit of script 25 (5,000, both links and all five SE types) the smallest value is 0.1429, nine orders of magnitude above the limit. Among the O3 edge fits it is at least 0.0186 (nc1, logit), and it is below the limit only for `comb` ($4.9 \times 10^{-26}$), which C2a already rejects. Its value joins the diagnostics only when it decides a rejection (it holds and C2a and C2b do not), so every other fit and rejection is returned exactly as in O3.
    - **The Brant test's binary fits use it too** ($H_{pp} / \sum_i z_{ip}^2$): a split separated by a combination of columns, which the binary fit's own rule misses because the fit converges by underflow, makes the test unavailable at that threshold (comb2 below: x1 + x2 separates the split $y > 1$; before O3g the final solve failed with a singular matrix).
- **The generalized model:**
  - **Separation in the generalized model** (closes the O3g question opened in O3; owner decision, 2026-10-29). Two cases are finite under proportional odds but not once the separating predictor varies: a covariate that separates one extreme category (`x_low`, below every other row exactly in category 1), and a factor level confined to a middle category (`f_mid`'s level 4, all in category 3). Two checks, both per threshold:
    1. **Before fitting, a varying column that alone separates a split** (`separation_vary`). For each varying column $c$ (a covariate in the Vary box, or one level of a factor in it) and each threshold $j$, the model is rejected when, in the estimation sample (after listwise deletion and the dropping of zero and negative weights), $\max(x_c \mid y \le j) \le \min(x_c \mid y > j)$ or $\min(x_c \mid y \le j) \ge \max(x_c \mid y > j)$: complete separation when the inequality is strict, quasi-complete otherwise. For a 0/1 column this means that its rows with value 1, or its rows with value 0, all lie on one side of the split. A column constant in the sample has already been dropped as collinear.
       - **The argument.** Only $\lambda_{ij} = \kappa_j - x_{ic}\gamma_{cj} - \dots$ involves $\gamma_{cj}$, and $\lambda_{ij}$ enters the likelihood only through the rows in category $j$ (as their upper bound) and in category $j + 1$ (their lower bound). Take $m$ between the two sides and move along the ray $\gamma_{cj} = \gamma_{cj}^0 + t$, $\kappa_j = \kappa_j^0 + t\,m$, $t \ge 0$, with every other parameter fixed (for separation in the other direction, $-t$). Then $\lambda_{ij}(t) = \lambda_{ij}(0) - t(x_{ic} - m)$. A row in category $j$ has $x_{ic} \le m$, so its upper bound does not decrease, and neither does its probability $F(\lambda_{ij}) - F(\lambda_{i,j-1})$. A row in category $j + 1$ has $x_{ic} \ge m$, so its lower bound does not increase, and its probability does not decrease. Every other row is unchanged, and no own-category probability falls, so the ray stays feasible. With positive weights the log likelihood is therefore non-decreasing along the ray from every point.
       - **Checked, with one qualification for ties.** (a) When some row in category $j$ or $j + 1$ lies strictly on its side ($x_{ic} \ne m$), as always under complete separation, its probability rises strictly toward its limit, so the supremum is not attained at any finite point: the MLE does not exist. (b) When every row in categories $j$ and $j + 1$ ties at $m$, the likelihood is constant along the ray: $\gamma_{cj}$ is not identified (its column of the information is zero), so there is no unique MLE either. This is fm4 at 1|2 and 4|5: all its rows are in category 3, whose probability involves only thresholds 2 and 3. gologit2 and Stata's `lf2` fit print those coefficients as 0 "(omitted)" and report the unbounded ones at 2|3 and 3|4. Either way the coefficient cannot be estimated. (c) Weights: the argument holds for any positive weights. A row with zero weight does not enter the likelihood but would enter the data check, so the check runs after zero weights are dropped (`test-ordreg-gen-misc.R` constructs a zero-weight row that would otherwise break the separation).
       - **Not for the proportional odds model.** There $\beta_c$ is shared, so the ray moves $\lambda_{ij}$ at every threshold, and the rows at the other splits pull back: a covariate that separates one split only has a finite MLE (x_low, "Perfect prediction" above). The proportional odds analogue is the covariate that orders every category (`separation_complete`), checked before fitting as in O3.
    2. **After fitting, a combination** (`separation_vary_combination`). The proportional odds rule, per threshold: C1 holds at threshold $j$ when some row has $\ln F(\lambda_{ij})$ or $\ln(1 - F(\lambda_{ij}))$ below $\ln 2^{-53}$; C2a, C2b and C2c as in the proportional odds model, C2c over every slope coefficient ($\beta$ and each $\gamma_j$). Rejection is C1 together with C2a, C2b or C2c.
       - **What the rejection names:** the varying coefficients whose relative information is below the C2c limit, as (predictor, threshold) pairs; when the rejection came from C2a or C2b alone, the varying coefficients with at least a tenth of the largest share of the last Newton direction ($|d_{cj}|$ times the column's standard deviation), at the thresholds where C1 holds.
    - **The fit both models share.** The generalized fit starts from the proportional odds fit on the same columns, which is first checked by the proportional odds rule: separation there rejects the generalized model too, which contains it (`separation_combination`).
    - **The margins table** (`o3g_table.R`, scratch; logit / probit). The pre-fit check, then C1 (rows at the boundary, min log value), C2a (rise over $|\ell|$), C2b ($\kappa$ max) and C2c (min relative information) from a fit with the pre-fit check switched off:

      | Case | Pre-fit | C1 rows; min log | C2a | C2b | C2c | Result |
      |---|---|---|---|---|---|---|
      | gsep_x_low_npl | x_low @ 1\|2 | 2000 at 1\|2; −158.8 / −483.1 | 0 | 16.6 / 16.4 | $10^{-23}$ / $1.5 \times 10^{-21}$ | `separation_vary` |
      | gsep_x_low_full | x_low @ 1\|2 | 2000 at 1\|2; −150.5 / −431.0 | 0 | 38.2 / 34.1 | $1.1 \times 10^{-24}$ / $1.4 \times 10^{-22}$ | `separation_vary` |
      | gsep_f_mid_npl, _full | fm4 @ 1\|2, 2\|3, 3\|4, 4\|5 | none; −5.6 / −7.1 | — | ∞ (singular at the start) | — | `separation_vary` |
      | f_mid as a factor | f_mid (level Edge only) @ all four | as gsep_f_mid_npl | — | ∞ | — | `separation_vary` (before O3g: `not_converged`) |
      | neg150 | f1 (level High income) @ 1\|2 | 35 at 1\|2; −54.9 / −67.4 | 0 | 47.6 / 4,145 | $2.9 \times 10^{-21}$ / $4.1 \times 10^{-19}$ | `separation_vary` |
      | comb2 (x1 + x2 separates 1\|2; both varying) | passes | 1993 at 1\|2; −18,445 / −6.9 million | 0 | 44,471 / 44,895 | $3.8 \times 10^{-24}$ / $2.2 \times 10^{-22}$ | `separation_vary_combination`: x1 @ 1\|2, x2 @ 1\|2 |
      | comb2, only x1 varying | passes | none | 0 | 18.7 / 17.8 | 0.13 / 0.43 | fitted |
      | nc1, x1 varying | passes | 1 at every threshold; −71.0 / −682.9 | 0 | 15.1 / 14.4 | 0.0124 / 0.0448 | fitted |
      | nc2, x1e5 varying | passes | as nc1 | 0 | 15.1 / 14.4 | 0.0124 / 0.0448 | fitted |
      | cross | passes | none | ≈ 0 | 1,870 / 1,721 | 0.80 / 1.64 | fitted, 503 / 498 rows with a negative probability |
      | cross2 | passes | none | 0 | 343 / 302 | 0.69 / 1.67 | fitted, 294 / 292 rows with a negative probability |

      The separated cases' relative information lies between $10^{-24}$ and $4 \times 10^{-19}$; the identified ones' at or above 0.0124, so the limit of $10^{-10}$ has some nine orders of magnitude on either side.
    - **Stata and R on the same cases** (scripts 21b and 23b; behavior, not references). Stata's `ml` with the `lf2` evaluator never gives a clean fit in a separated case: it stops with r(430) after 300 iterations (x_low and f_mid partial, f_mid as a factor, comb2), or reports converged = 1 with a rank-deficient e(V) (x_low fully generalized: rank 5 for 20 parameters; f_mid fully generalized: rank 2 of 24; neg150: rank 5 of 20 for logit, 16 for probit). `clm(nominal = )` does not converge either (code 1, "absolute convergence criterion was met, but relative criterion was not met", with coefficients of up to 1,573; or code −1 for f_mid, "maximum number of consecutive Newton modifications reached"). In every identified case `lf2` converges with full rank.
    - **The evidence that opened the question** (O3). In script 21's file (case `gsep_f_mid_full`, probit, tight tolerances), gologit2's fully generalized fit returns rc 0 and e(converged) = 1, after 23 iterations. Its fm4 coefficient in equation 2 is 564,352.9, and in equation 3 it is −61.13; neither has a standard error. It omits fm4 from equations 1 and 4: the coefficient is 0 with zero variance, and e(b) carries no omission marker (`_ms_omit_info` flags none), so only the printed table says "(omitted)". The rank of e(V) is 20 of 24, and 113 in-sample rows have a negative predicted probability. A fit that reports convergence can still be unbounded, so a converged status is no evidence that the estimates exist. The pre-fit check rejects this case before fitting.
  - **Resolved O3g design question: the clustered Wald test with few clusters.** With 40 clusters, the chi-squared clustered Wald test of x2's proportional odds constraints (3 df) rejected at 0.168 at the 5% level under a true null (script 25, design A, 500 replications; the reference's test, `clm(nominal = ~ x2)` with script 23's clustered sandwich). Candidate remedies: an $F$ reference distribution with $G - 1$ denominator df, or a wild cluster bootstrap. The choice is to be made in O3g, with the package's own test.
    - **O3g evidence** (script 26): the package's own test in design A (proportional odds true, G = 40, 3 df), logit / probit, rejects at 0.168 / 0.130 against $\chi^2(3)$ and at 0.148 / 0.122 as $W/3$ against $F(3, 39)$; the reference's logit test gives the same 0.168 and 0.148. So $F(q, G - 1)$ reduces the over-rejection only a little. In design B the clustered test's power is 0.886 / 0.998 against $\chi^2$ and 0.862 / 0.996 against $F$. The package stores the $F$ version (`constraint_test$f`) and does not show it.
    - **Decision (owner, 2026-10-29): χ² as in CONVENTIONS 3; F not shown, since it moves size from 0.168 to 0.148 at a matching loss of power. A score wild cluster bootstrap is deferred to v0.5 as a module-wide question covering binary regression and OLS.** The package keeps computing the F version (`constraint_test$f`), which is not shown. Resolved.
  - negative fitted probabilities for categories a row does not have are allowed, with the WARNING Notice `negative_probabilities` giving the row count (recommendation 9). The count equals gologit2's and Stata's `lf2` fit's on `cross` (503 logit, 498 probit; script 21's construction on `sim_ordinal_npo`) and on `cross2` (294, 292; the same construction on `sim_ordinal` with x1 and x2 swapped, script 21b), at default and tight tolerances. `neg150` (the first 150 rows of `sim_ordinal_npo`, fully generalized) turned out to be a separation case (High income has no row in category 1) and is rejected;
  - the AMEs and predicted probabilities are reported as computed.

### Probability weights

As in the binary analysis (LOGIT_SPEC Section 1, "Probability weights"):
- **Model-based SEs with weights are rejected.** Stata: "pweights not allowed with option vce(oim)", r(198) (O0 d).
- **Robust and clustered SEs** with weights are the pseudo-ML sandwich.
- **Hidden under weights,** each with a footnote: AIC and BIC (Stata computes them from the pseudo-likelihood with no warning, 13240.79 and 13285.59, O0 f), the LR constraint test (replaced by the Wald test) and the Brant test (OD2).

### Out of scope for version 0.4

- gologit2's autofit (recommendation 11).
- Other links (cloglog, cauchit), scale (heteroskedastic) models, and stereotype or continuation-ratio models.
- Ordered models for panel data, and random effects.

### Relation to jamovi's Ordinal Logistic Regression

jmv 2.8.0, bundled with jamovi 2.7.41, has `logRegOrd` (menu "Regression > Logistic Regression > Ordinal Outcomes"). Its R code calls `MASS::polr(formula, data = data, model = TRUE, Hess = TRUE, weights = self$weights)`, with no `method` argument, so it is logit only. Its options, from `jamovi-full.yaml`:
- **Variables:** `dep` (Variable, factor), `covs`, `factors`, `blocks` (model comparison) and `refLevels`.
- **Fit statistics:** `modelTest` ("Overall model test"), `dev` ("Deviance", default on), `aic` (on) and `bic`; `pseudoR2` (McFadden, Cox & Snell and Nagelkerke); `omni` ("Likelihood ratio tests").
- **Estimates:** `thres` ("Model thresholds"), `ci` and `ciWidth`, and `OR` with `ciOR` and `ciWidthOR`.
- **What the R code computes:** the CIs from `confint()` (profile likelihood); the AIC and BIC from `stats::AIC()` and `BIC()`; the model test from the deviance difference.
- **What it lacks:** probit; robust and clustered SEs; probability weights (its `weights = self$weights` are jamovi's data-level frequency weights); marginal effects; predicted probabilities; the Brant test; the generalized model.
- **Its SEs** come from `polr`'s `optim` Hessian, which sits about $10^{-6}$ from Stata's analytic one, with estimates about $10^{-5}$ from Stata's (Section 2).

---

## 2. Relation to R defaults

This section follows CONVENTIONS 6.2 and 7. Every R entry is verified output on `19_sim_ordered.dta`, from O0 (`o0_r_compare.R`, `o0_brant.R`) and from the O2 checks (`o2_checks.R`, at tight tolerances on both sides). "mreldif" is the largest relative difference from Stata.

| Issue | Stata (O0) | R default (verified) | Module's choice | Why |
|---|---|---|---|---|
| Parameterization | $P(y \le j) = F(\kappa_j - x'\beta)$ (a) | `polr`: "logit P(Y <= k) = zeta_k - eta"; `clm`: $\theta_j - x'\beta$. Same signs and values | The same form, thresholds labeled "1\|2" | Stata and R agree |
| Numeric outcome | Ordered by value, spacing ignored (a) | `polr`: "response must be a factor"; `clm`: "response in 'formula' needs to be a factor" | Accepted, in value order | Stata's rule; R needs a factor only for bookkeeping |
| Two categories | Fitted, equal to `logit`, cut1 = −`_cons` (g) | `polr`: "response must have 3 or more levels"; `clm` fits it ($\hat\beta_{x1}$ 0.44731575, equal to Stata's) | Rejected, pointing to Binary Regression | Decision 3 |
| An empty category | Uses the values present: `e(cat)` = 1 2 4 5 (g) | `clm` drops the empty level (thresholds 1\|2, 2\|4, 4\|5); `polr` keeps it silently and fits four thresholds | Dropped with an INFO Notice | Agrees with Stata and `clm` |
| One category | "too few categories", r(148) (g) | `polr`: "attempt to find suitable starting values failed"; `clm`: "response has only 1 level" | Rejected, `dep_constant` | Agrees |
| Model-based SE | Inverse observed information (a) | `clm`: analytic Hessian, SEs within $1.3 \times 10^{-11}$ (logit) and $9.5 \times 10^{-10}$ (probit). `polr`: `optim`'s Hessian, SEs within $3.1 \times 10^{-6}$; estimates within $7.7 \times 10^{-6}$ (logit) and $1.5 \times 10^{-5}$ (probit) | Observed information | `polr` fails the $10^{-6}$ parity rule; `clm` is the R reference |
| Convergence | Within $1.7 \times 10^{-11}$ (logit) and $1.4 \times 10^{-9}$ (probit) of a tight fit (h) | `clm.control()`: Newton, `gradTol = 1e-06`, `relTol = 1e-06`, `maxIter = 100`; at those defaults $\hat\beta$ is within $2.9 \times 10^{-11}$ (logit) and $2.0 \times 10^{-9}$ (probit) of Stata's | Tight Newton–Raphson; the R reference sets `gradTol = relTol = 1e-12` | Keeps reference error far below 1e-8 |
| Robust SE | $\frac{n}{n-1}$ (b) | `sandwich::sandwich(clm_fit)` has multiplier 1: $2.5 \times 10^{-4}$ from Stata's; $\times\, n/(n-1)$ gives $2.9 \times 10^{-11}$ (logit), $2.9 \times 10^{-9}$ (probit). `sandwich` on `polr` works too, within $5.5 \times 10^{-6}$ | Stata's rule | CONVENTIONS 3 |
| Clustered SE | $\frac{G}{G-1}$ (b) | `vcovCL(clm_fit, type = "HC0")` defaults to `cadjust = TRUE`, $G/(G-1)$: $2.9 \times 10^{-11}$ (logit), $1.8 \times 10^{-9}$ (probit) | Stata's rule | R's default already agrees (CONVENTIONS 2.1) |
| Weights | Pseudo-ML; `vce(oim)` refused (d) | `clm(weights = w)` gives the pseudo-ML estimates ($5 \times 10^{-12}$), but its model-based variance treats `w` as frequency weights: SE of x1 0.0281 against Stata's weighted robust 0.0623 (logit). The weighted `sandwich` $\times\, n/(n-1)$ and `vcovCL` match Stata within $8 \times 10^{-12}$ | Rejected under OIM; sandwich otherwise | R's default SEs are far too small |
| Inference | $z$ (c) | `clm`: $z$; `polr`'s summary prints "t value" for a normal statistic | $z$ | Stata and `clm` agree |
| Log-likelihood label | "Log pseudolikelihood" under any robust fit (b) | `logLik()` has no label | CONVENTIONS 5 | As the binary analysis |
| AMEs | `margins` covers every outcome by default (e) | `marginaleffects::avg_slopes(clm_fit)` returns one row per term and outcome (`group`). With its default `numderiv = "fdforward"` its SEs are $8.8 \times 10^{-6}$ (logit) and $4.8 \times 10^{-6}$ (probit) from `margins`, and $9.0 \times 10^{-6}$ and $6.1 \times 10^{-6}$ weighted and clustered. With `numderiv = "richardson"` they are within $1.6 \times 10^{-8}$ and $1.0 \times 10^{-8}$ (weighted and clustered: $1.1 \times 10^{-8}$, $7.9 \times 10^{-9}$), estimates within $2.7 \times 10^{-8}$. On a `clm(nominal = )` fit `avg_slopes()` silently omits the varying predictor, and, on any `clm()` fit, `predict(type = "prob")` fails ("non-conformable arguments") on new data that hold the outcome without every category present (RELEASE_1_0_PLAN.md, candidate report X5) | Analytic Jacobians, Stata's definitions | The default step fails the parity rule. The R reference uses `numderiv = "richardson"` for the proportional odds model, and analytic margins for the generalized models (owner decision, 2026-10-29) |
| Predicted probabilities | `margins f1` (e) | `avg_predictions(variables = "f1", numderiv = "richardson")`: estimates within $5.7 \times 10^{-9}$, SEs within $3.7 \times 10^{-9}$ of `margins f1` | Analytic | Agrees |
| MEMs | `atmeans`, factor proportions (e) | `marginaleffects` sets factors to their mode | Factor proportions | Stata's definition, as the binary analysis. The R reference's analytic MEMs are within $2.0 \times 10^{-8}$ (estimates) and $5.1 \times 10^{-9}$ (SEs) of Stata's (O2 checks) |
| Odds ratios | Slopes only; cuts untransformed (f). gologit2's `or` also exponentiates `_cons` (j) | `exp(coef(fit))` | Slopes only; thresholds never exponentiated, in either model | Thresholds are not odds ratios |
| Brant test | SPost13's `brant, detail`: overall 38.78 on 12 df, and per predictor x1 19.20, x2 5.25, d2 1.17, d3 7.12, each on 3 df (i). `oparallel`'s overall statistic is $7.9 \times 10^{-7}$ from `brant`'s | Brant's formula in R: within $8.1 \times 10^{-10}$ (overall) and $1.6 \times 10^{-9}$ (per predictor) of `brant, detail`. `brant::brant`: per-predictor rows $1.1 \times 10^{-4}$ off, "Omnibus" 38.88 ($2.6 \times 10^{-3}$) | Brant's formula, logit, unweighted and model-based (OD2) | `brant::brant` fails the parity rule; it is reported, not used |
| Generalized model | gologit2: $P(Y > j) = F(x'b_j + c_j)$ (j); numerical derivatives (`ml model lf`), so it stops up to $1.6 \times 10^{-7}$ from the MLE even at tight tolerances | `clm(nominal = )`: $\gamma_j = -\delta_j$; `vglm(cumulative(parallel = FALSE ~ x2))`: coefficients $= -\beta^V_j$. At tight tolerances both are within $1.6 \times 10^{-7}$ of gologit2 (coefficients) and $2.7 \times 10^{-15}$ (log likelihoods), for both links and both generalized models | This spec's form | Section 1 |
| A factor level in an extreme category | Coefficient −23.29 (SE 3,075), "converged = 1", "Note: 101 observations completely determined. Standard errors questionable." (g) | `polr`: −18.09 (SE $4 \times 10^{-8}$), no warning. `clm`: −26.17, "Hessian is numerically singular" | Omitted with its rows, WARNING Notice | The estimate does not exist (CONVENTIONS 4) |
| A covariate separating an extreme category | Finite: 0.768 (SE 0.032) (g) | `polr` and `clm`: finite, no warning | Fitted, no Notice | The MLE is finite |

At the tight tolerances the references use, the R reference's proportional odds fits agree with Stata's within $1.1 \times 10^{-15}$ (coefficients and thresholds), $6.7 \times 10^{-15}$ (SEs) and exactly in $\ell$. That holds for both links and all five SE cases (O2 checks, `reference_fit()` of script 23 on the O0 data).

### Stata equivalents

| Module output | Stata (proportional odds) | Stata (generalized) | Notes |
|---|---|---|---|
| Coefficients and thresholds | `ologit y x1 x2 i.f1` or `oprobit …`; `/cut1` … | `gologit2 y x1 x2 i.f1, npl(x2)` (x2 varies), or with no `npl()` (every predictor varies); `link(probit)` for probit | Module threshold $\kappa_j$ = `cut`$_j$ = −gologit2's `_cons`$_j$. gologit2 is the command a Stata user would run; the validation reference for the generalized model is Stata's `ml` with an analytic evaluator (exception 3) |
| Model-based, robust, clustered SEs | default, `vce(robust)`, `vce(cluster g)` | the same | |
| Probability weights | `[pweight = w]`, with `vce(robust)` or `vce(cluster g)` | the same | |
| Odds ratios | `ologit, or`: slopes exponentiated, cuts untransformed | `gologit2, or`: **every coefficient exponentiated, the constants `_cons` included** | The module never exponentiates thresholds, so it matches gologit2's slopes only |
| AMEs | `margins, dydx(*)` | the same | All outcomes; factor levels as discrete changes |
| MEMs | `margins, dydx(*) atmeans` | the same | |
| Predicted probabilities | `margins f1` | the same | |
| Fit statistics, AIC, BIC | `e(ll)`, `e(ll_0)`, `e(chi2)`, `e(r2_p)`; `estat ic` | the same, except with probability weights | **With pweights gologit2 divides `e(ll)` and `e(ll_0)` by the mean weight** (`ereturn scalar ll = e(ll)/ r(mean)`, `gologit2.ado`, lines 386–392), and so its AIC and BIC too. `ologit` and the module do not. Pseudo $R^2$ and the model test are unaffected |
| Brant test | `brant, detail` (SPost13) | | Unweighted, model-based fits only (OD2) |
| Test of the constraints | | LR: `lrtest po gen, force` (po stored from `ologit`); Wald: `test [#1]x2 = [#2]x2 = [#3]x2 = [#4]x2` | `force` is required: "test involves different estimators: gologit2 vs. ologit" (O0 j) |

---

## 3. Package structure

- **Files:** `R/ordreg_fit.R` (the estimator, `ordreg_fit()`), with `ordreg_ml.R` (likelihood and Newton–Raphson in the unified form), `ordreg_outcome.R` (the outcome rules and perfect prediction), `ordreg_margins.R` (AMEs, MEMs, predicted probabilities, odds ratios) and `ordreg_tests.R` (the model test, the Brant test, the constraint test). No `jmvcore` dependency (hard rule 6). Shared code with `binreg` (the convergence rule, the separation trigger, the term keys) moves to a common file where it is identical.
- **jamovi:** `jamovi/ordreg.a.yaml`, `ordreg.r.yaml`, `ordreg.u.yaml` (`compilerMode: tame`) and `R/ordreg.b.R`, using `R/layer_common.R`. `weightsSupport: none`. Version 0.4.0 in `DESCRIPTION`, `jamovi/0000.yaml` and `ordreg.a.yaml` at O7.

### Options (`ordreg.a.yaml`)

| Option | Type | Notes |
|---|---|---|
| `dep` | Variable | numeric or factor; `default: null` |
| `covs` | Variables | numeric |
| `factors` | Variables | factor |
| `vary` | Variables | each also in `covs` or `factors` (OD6); no `permitted` list (OD6, "What O5 found") |
| `link` | List | `logit` (default), `probit` |
| `seType` | List | `oim` (default), `robust`, `cluster` |
| `cluster` | Variable | `default: null` |
| `weights` | Variable | probability weights, `default: null` |
| `ci`, `ciWidth` | Bool, Number | default true, 95 (50 to 99.9) |
| `oddsRatios` | Bool | "Odds ratios (logit only)"; default false |
| `ame`, `mem`, `predMargins` | Bool | default true, false, false; `predMargins` is "Predictive margins by factor level", as in the binary analysis (owner decision, O4) |
| `brant` | Bool | "Brant test (logit, model-based SEs only)"; default false |

### User interface (`ordreg.u.yaml`, `compilerMode: tame`)

```
+----------------------------------------------------------------+
|  [variables]          ->  Dependent Variable [          ]      |
|                       ->  Covariates         [          ]      |
|                       ->  Factors            [          ]      |
|                       ->  Cluster Variable (Clustered SEs only)|
|                       ->  Probability Weights (Robust and      |
|                           Clustered SEs only)                  |
|  [Predictors in the model] -> Vary across thresholds [      ]  |
|  Link:  (o) Logit  ( ) Probit                                  |
|  Standard Errors: (o) Model-based (OIM) ( ) Robust ( ) Clustered|
|  [x] Confidence interval  Confidence level [95] %   (ci)       |
|  [ ] Odds ratios (logit only)                (link:logit)      |
|  > Marginal Effects                                            |
|      [x] Average marginal effects                              |
|      [ ] Marginal effects at the means                         |
|      [ ] Predictive margins by factor level                    |
|  > Proportional Odds                                           |
|      [ ] Brant test (logit, model-based SEs only)              |
|                                   (link:logit && seType:oim)   |
+----------------------------------------------------------------+
```

- **"Predictors in the model"** is a `VariableSupplier` with `populate: manual`, filled from Covariates and Factors by the jus 3.0 handlers in `jamovi/js/ordreg.js` (OD6), in a `LayoutBox`.
- **The compiler's event keys** (found at Stage B, now unused): in `.u.yaml`, `uischema.yaml` allows only a string for the `events` of a top-level child, and `processEventsList()` in `uicompiler.js` reads a control's event under its alias, so `changed` and `updated` compile to empty handlers. With jus 3.0 the handlers are not declared in `.u.yaml` at all.

### Results (`ordreg.r.yaml`)

Visibility follows jmvcore 2.7.35's `ResultsElement$.update()`, which shows an element bound to a list option when the list has an element (`length(vis) > 0`; Stage A 1(c)):

1. **Model Fit:** N, Log likelihood (Log pseudolikelihood with weights), Pseudo $R^2$, LR or Wald $\chi^2$, df, $p$, AIC and BIC (hidden with weights), Clusters (`seType:cluster`).
2. **Coefficients:** Term (`combineBelow`), Threshold (`visible: (vary)`), Estimate, SE, $z$, $p$, CI (`ci`). A varying term has one row per threshold, keyed `<term key>|thr:<j>`. Every table lists the terms in the user's order (OD6).
3. **Thresholds:** Threshold (R's labels, "Strongly disagree\|Disagree"), Estimate, SE, CI (OD5).
4. **Odds Ratios** (`oddsRatios && link:logit`): as Coefficients; thresholds never exponentiated.
5. **Average Marginal Effects** (`ame`) and **Marginal Effects at the Means** (`mem`): Term (`combineBelow`), Outcome, Effect, SE, $z$, $p$, CI; rows by term, then category.
6. **Predictive Margins** (`predMargins`): Factor and Level (`combineBelow`), Outcome, Predicted probability, SE, CI.
7. **Brant Test** (`brant && link:logit && seType:oim`): Term ("Overall", then each term), $\chi^2$, df, $p$. A term omitted from the model has a blank row with its omission footnote.
8. **Test of the Proportional Odds Constraints** (`vary`): LR or Wald $\chi^2$, df, $p$.

`.init()` builds every table's rows from the variables and their levels. With a numeric outcome the categories are unknown there, so `.run()` rebuilds a table (`deleteRows()`) whenever its keys differ from the fit's: a numeric outcome, a category with no rows, a varying term that is omitted.

**Footnotes** (`R/ordreg.b.R`, checked word for word in `test-ordreg-headless.R`): the SE type on every table with SEs; Model Fit's test and pseudo $R^2$ notes ("…against a model with thresholds only…"), the weighted notes as in the binary analysis, and `brantHidden` ("The Brant test is not shown: it is available only for logit with model-based standard errors, because it cannot use robust or clustered standard errors. To test proportional odds with the selected standard errors, use Vary across thresholds and the test of the constraints."); "Positive coefficients move probability toward higher categories."; the Vary note ("Terms in Vary across thresholds have a coefficient at each threshold. At threshold a|b, a positive coefficient moves probability from the categories up to a to those from b up."); the reference levels; the thresholds' model ("Thresholds of the cumulative model P({dep} ≤ j) = F(threshold j - linear predictor), with F the logistic distribution function.", or "standard normal"), "Thresholds have no z test or p-value, because their values depend on where the latent scale is centered." and, on every fit, "Categories of {dep}, from lowest to highest: {list}." (which also settles labels that contain "|"); the odds-ratio notes; the effects notes ("…Each term's effects sum to zero across the categories, because the probabilities sum to one. Delta-method standard errors."); the predictive-margins notes; and these, as decided at O4:

| Table | Footnote |
|---|---|
| Brant Test | `brant_independence`: "The Brant test assumes that the observations are independent. When they come in groups, such as students within schools, it rejects proportional odds too often, even when proportional odds holds. For grouped data, put the predictor in Vary across thresholds and use the test of the constraints with Clustered standard errors." With Vary filled: "The Brant test is of the model with every term parallel; it does not depend on Vary across thresholds." |
| Constraints, LR | "LR test that each term in Vary across thresholds has the same coefficient at every threshold (this model against the proportional odds model), χ² on the number of constraints." and "The likelihood-ratio test assumes that the observations are independent. When they come in groups, such as students within schools, it rejects the constraints too often, even when they hold. For grouped data, choose Clustered standard errors, which give a Wald test that allows for the grouping." |
| Constraints, Wald | "Wald test that each term in Vary across thresholds has the same coefficient at every threshold, using the selected standard errors, χ² on the number of constraints." Clustered, also: "With few clusters, the clustered test can reject the constraints too often even when they hold. Treat a p-value close to the cutoff with caution." |

The simulation figures behind these footnotes (Brant 0.162, LR 0.214, clustered Wald 0.168 at the 5% level; design A, 40 clusters, logit) are in the README's known behaviors, not in the footnotes (owner decision, O4).

### Rejections and Notices

The text as the headless runs produce it is checked word for word in `tests/testthat/test-ordreg-headless.R` and `test-ordreg-layer-outcome.R`. Every Notice and rejection that names the outcome quotes it as '{dep}', as the binary analysis does; footnotes name it unquoted, as the binary analysis's footnotes do.

| Code | Kind | Message |
|---|---|---|
| `dep_two_categories` | Rejection | "The dependent variable '{dep}' has only two categories in the rows used. Use Binary Regression (Logit/Probit) for an outcome with two categories." |
| `dep_constant` | Rejection | "The dependent variable '{dep}' takes only one value in the rows used, so the model cannot be estimated." |
| `dep_categories_after_levels` | Rejection (R3, N5) | "After leaving out {f} = {level}, whose rows are all '{category}', only two categories of '{dep}' remain ({a}, {b}), so the model cannot be estimated." (and its forms for one category left and for several levels). Added at R3 of 1.0.0: after factor levels are left out, too few categories had given `dep_two_categories`, which named neither the levels nor the reason and pointed to Binary Regression |
| `dep_not_ordinal` | Rejection | "The dependent variable '{dep}' must be numeric, or a Nominal or Ordinal variable." |
| `dep_many_categories` | WARNING (OD4; more than 20 categories) | "'{dep}' has {k} categories. If it is a continuous measure, Linear Regression may be more suitable." |
| `dep_too_many_categories` | Rejection (OD4; more than 100 categories) | "'{dep}' has {k} categories, more than the 100 an ordered model allows here. If it is a continuous measure, use Linear Regression." |
| `categories_by_code` | INFO (O4) | When an Integer factor's stored order differs from its code order: "'{dep}' is ordered by its numeric codes, from lowest to highest: {list}. Reordering its levels in the data setup does not change this; recode the values to change the order." |
| `categories_alphabetical` | INFO (O4) | When a Text outcome has three or more levels in exact alphabetical order, by Unicode codepoint (R's `sort(method = "radix")`, the C-locale order; jamovi's importer sorts text values with Python's `list.sort()`, which is codepoint order): "The categories of '{dep}' are in alphabetical order, which is how text values are ordered when data are imported: {list}. If that is not their natural order, reorder the levels in the variable's setup." |
| `weights_se_not_allowed` | Rejection | "Probability weights require Robust or Clustered standard errors." |
| `vary_not_in_model` | Rejection (O4, headless and syntax calls) | "{x} is in Vary across thresholds but not in Covariates or Factors. Put it in Covariates or Factors as well, or remove it from Vary across thresholds." Several: "{x and y} are in … Put them … or remove them …" |
| `separation_complete` | Rejection | "{x} predicts the outcome perfectly: each category's values of {x} are all greater than those of the category below it. Its coefficient would be infinite, so the model cannot be estimated. Remove {x} from the model." ("less than" in the other direction) |
| `separation_quasi` | Rejection | "{x} predicts the outcome perfectly except at {x} = {value}: apart from rows at that value, each category's values of {x} are all greater than those of the category below it. Its coefficient would be infinite, so the model cannot be estimated. Remove {x}, or, if it is a 0/1 indicator, move it to Factors." |
| `separation_combination` | Rejection | "A combination of the predictors predicts the outcome perfectly for {n} rows (their predicted probabilities are 0 or 1), so the coefficients would be infinite. Remove one or more of the predictors." (the binary analysis's wording, changed in both analyses at O4) |
| `separation_vary` (a covariate) | Rejection (O3g, before fitting) | "{x} predicts the outcome perfectly at threshold {thresholds} once it varies across thresholds: at each, it alone separates the categories below the threshold from those above it. Its coefficient there would be infinite or undefined, so the model cannot be estimated. Remove {x} from Vary across thresholds." "thresholds" when there are several. |
| `separation_vary` (a factor level) | Rejection (O3g, before fitting) | "{f} (level {level}) predicts the outcome perfectly at threshold {thresholds} once {f} varies across thresholds: at each, all of its rows lie on one side of the threshold. Its coefficient there would be infinite or undefined, so the model cannot be estimated. Remove {f} from Vary across thresholds." With several predictors involved, each gets its own sentence, and the last one says "Remove them from Vary across thresholds." |
| `separation_vary_combination` | Rejection (O3g, after fitting: C1 with C2c) | "A combination of the predictors that vary across thresholds predicts the outcome perfectly at threshold {thresholds} for {n} rows (their predicted probabilities are 0 or 1), so the coefficients of {predictors} there would be infinite. Remove one of them from Vary across thresholds." {n} is the number of distinct rows with a probability of 0 or 1 at any of the listed thresholds (`n_rows` in the rejection's data; owner decision, before O5): on the two-threshold case in `test-ordreg-headless.R`, 1,993 rows at 1\|2 and 1,997 at 4\|5 give 2,000. |
| `not_converged` | Rejection | As in the binary analysis |
| `empty_category` | INFO | "Category '{c}' of '{dep}' has no observations in the estimation sample, so it was left out. The thresholds are {list}." Several: "Categories 'a' and 'b' of '{dep}' have … so they were left out. …" |
| `level_predicts_extreme` | WARNING | "{f} = {level} predicts the outcome perfectly: all {n} of its rows are in the lowest category, '{c}'. The level and its rows were left out." ("highest"; one row: "its only row is in …, '{c}'. The level and its row were left out.") |
| `negative_probabilities` | WARNING | "{n} rows have a negative predicted probability for at least one category (the most negative is {p}). The estimates are reported; letting fewer predictors vary across thresholds can avoid this." One row: "1 row has … ({p})." {p} is the smallest fitted probability to 2 significant digits when it is -0.0001 or below (cross: -0.69), otherwise "between -0.0001 and 0" (owner decision, O4). |
| `constraint_test_unavailable` | Footnote (O3g) | "The test of the constraints is not available: the model without coefficients for each threshold did not converge." |
| `constraint_test_rank` | Footnote (O4) | "The test of the constraints is not available: with {G} clusters the clustered variance matrix of the constraints has rank {r}, less than the {q} constraints." Robust: "The test of the constraints is not available because the robust variance matrix of the constraints is not of full rank." |
| no varying coefficient | Footnote (O4) | "No coefficient varies across thresholds (the terms in Vary across thresholds are omitted), so there are no constraints to test." |
| `constraint_test_wald_weights` | Not shown (owner decision, O4) | Returned by the estimator; a weighted fit has robust or clustered SEs, so its test is the Wald test the test footnote describes |
| `brant_unavailable` | Footnote | "The Brant test is not available: the binary logit for threshold {j\|k} could not be estimated, because the predictors separate the categories on either side of it or the fit did not converge." |
| Brant, no slopes | Footnote | "With no predictors there is no slope coefficient to test." |
| Brant, an omitted term | Footnote | "The test uses the terms that are not omitted." |
| As in `binreg` | | `rows_dropped`, `negative_weights_dropped`, `zero_weights_dropped`, `collinear_omitted`, `levels_absent`, `reference_changed` (its "left out" form keyed on `level_predicts_extreme`), `factor_single_level`, `few_clusters`, the unused cluster variable, `data_weights_ignored`, `no_slopes`, `wald_unavailable_rank`, `cov_not_numeric`, `no_rows`, `too_few_observations`, `cluster_missing`, `too_few_clusters`, `variable_repeated`, `bad_argument` |

*Note (D5a, 2026-12-07):* 1.5.0 changes the wording quoted here; the new text is in MODULE_1_5_0_SPEC.md Section 2, W16.

In the O3g messages, {thresholds} lists threshold labels in R's style, "1|2" or "1|2, 2|3 and 3|4"; {level} is the level's label; {predictors} names covariates by name and factor levels as "{f} (level {level})". The wording follows the binary analysis's separation messages (`R/binreg.b.R`). The estimator returns the (predictor, threshold) pairs as data (`pairs`: variable, level, label, threshold, threshold_label, and complete for the pre-fit check); the text is set in the jamovi layer at O4 (CLAUDE.md, hard rule 6).

---

## 4. Validation pipeline (`validation/`)

This section follows CONVENTIONS 7.

| Script | Purpose |
|---|---|
| `19_stata_ordered_behavior.do` | Done (O0; rerun 2026-10-29 with SPost13's `brant` and tight-tolerance fits). Exploratory |
| `20_simulate_ordinal.R` | Writes `validation/data/sim_ordinal.{csv,dta}`, `data/sim_ordinal.omv` (bundled) and `validation/data/sim_ordinal_npo.{csv,dta}` (not bundled) |
| `21_stata_ordinal_edge_behavior.do` | Exploratory: Stata in the edge cases not explored in O0: a covariate ordering every category, quasi ordering, missing, zero and negative weights, few clusters, a rank-deficient clustered $\hat V$, no predictors, a negative-probability case on `sim_ordinal_npo`, and gologit2's "conformability error", r(503), on a 150-row fully generalized fit (O0 j) |
| `21a_stata_brant_omitted.do` | The Brant test with a predictor omitted for collinearity: Stata's (incorrect) statistics on the collinear model as behavior, and the model without the omitted term as the reference (O3) |
| `21b_stata_genordered_edge.do` | The generalized model's edge cases (O3g): Stata's `ml` with script 22's `lf2` evaluator on the separated cases (behavior) and the identified ones (references: comb2 with only x1 varying, nc1 and nc2 with x1 varying, cross, cross2), and gologit2's negative-probability count on cross2. `stata_ordreg_gen_edge.dta` |
| `22_stata_ordinal_reference.do` | The Stata references, `validation/reference/stata_ordreg_<family>.dta`, after owner review (immutability as in script 15) |
| `23_r_ordinal_reference.R` | The R references, `validation/reference/r_ordreg_<data>_<model>_<link>_<case>.rds` (32 files) |
| `23a_r_brant_omitted.R` | Brant's formula on the collinear model's identified columns (O3) |
| `23b_r_genordered_edge.R` | `clm(nominal = )` on script 21b's cases (O3g): references where `clm` converges with a standardized gradient below $10^{-9}$ (comb2 with only x1 varying, nc1, cross, and cross2 for probit); behavior otherwise. `r_ordreg_gen_edge.rds` |
| `24_compare_ordinal_references.R` | Stata against R under the decision rule |
| `25_coverage_mc_ordinal.R` | Monte Carlo design A (proportional odds true) |
| `26_mc_ordinal_npo.R` | Monte Carlo design B (x2 varying), and the design A size of the package's constraint test (O3g) |
| `27_r_readme_defaults.R` | The README's "Relation to R defaults" tables for binary and ordered regression (O7): every R entry on the bundled data, and a check that the README shows each as computed. `validation/output/27_r_readme_defaults.csv` |
| `00_setup_r_validation_lib.R`, `r_validation_lib.R` | The pinned R validation library and its loaded-namespace check, used by every R validation script |

**Rerunning the pipeline** (2026-11-02). Scripts 19 to 27 were rerun in the working repository on 2026-11-02, one at a time in pipeline order, with `RAIDERMETRICS_REF_DIR` set to a scratch folder outside it, and reproduced every output. This replaces O6's scratch copy of the clone. What the rerun established for the next one:
- **Where the outputs go.** With `RAIDERMETRICS_REF_DIR` unset, every script writes where the table says. With it set (since 2026-11-02; scripts 23, 23a and 23b already did), every output goes to that folder instead: the logs of do-files 19 to 22 and do-file 19's two data files, script 20's four data files and `sim_ordinal.omv`, the references of do-files 21, 21a, 21b and 22 and of scripts 23, 23a and 23b, script 24's three CSVs, the Monte Carlo CSVs of scripts 25 and 26 (at 500 replications; with fewer, set by `RAIDERMETRICS_MC_REPS`, they still go to a temporary folder) and script 27's CSV. Nothing then reads `validation/reference/`: script 24 reads the references from the same folder. The other inputs are the committed data: `validation/data/sim_ordinal.dta` and `sim_ordinal_npo.dta` (do-files 21 to 22, scripts 23 and 23b), not script 20's rerun copies, which equal them value for value; `sim_ols_pw.{csv,dta}` (19, 20), `sim_ols.csv` (25, 26), and `sim_binary.csv` and `sim_ordinal.csv` (27). Do-files 21 to 22 still stop while their output exists. A rerun with the variable set leaves every tracked file untouched: afterwards `git status` listed no output, data or reference file. `RM_VALIDATION_LIB` names a fresh validation library (`00_setup_r_validation_lib.R`), and the ado folder is set up as in the header above.
- **Judging the do-files.** Do-file 19's log has one error line, `r(2000);`, the string outcome it fits inside `capture noisily` on purpose; the committed log has the same. A rerun's do-file logs must show exactly the committed logs' error lines and reach their closing line.
- **The comparisons** (CONVENTIONS 7): byte identity by SHA-256 where the output is deterministic; every other value under the decision rule; the Monte Carlo interval indicators exactly.
- **Expected differences.** Byte-identical: `sim_ordinal.csv` and `sim_ordinal_npo.csv`, the 34 `r_ordreg_*.rds` references (which match `SHA256SUMS`), and every CSV of scripts 24 to 27, so the 120,000 interval indicators of design A and the 155,000 of design B agree exactly. The differences, all expected:
  - **The `.dta` header timestamps** (haven and Stata write the time of writing): `sim_ordinal.dta` and `sim_ordinal_npo.dta` (haven), do-file 19's two files and the 13 Stata references of do-files 21, 21a, 21b and 22. Every value and every label is exactly equal.
  - **The date in the Stata references' notes:** each of the 13 carries the note "Written by validation/<do-file> on <date>", from `c(current_date)`.
  - **The padding of Stata's `.dta` files:** the bytes after the NUL terminator of the fixed-width variable-name, format, value-label-name and variable-label fields, in the value labels' and characteristics' name fields and after the sort list's terminator. Stata leaves them unset, so they hold whatever memory held; no reader uses them. O6 recorded the same ("header timestamps and padding").
  - **The zip entry dates of `sim_ordinal.omv`;** its five entries are identical.
  - **Log lines of do-files 19 to 22** (their `validation/output/` logs): the log's path; the opening, run, done and closing times; each `save` command echoed as written (with the folder's macro) and Stata's messages after it, with the new folder's path and, before a save into the new folder, the note "(file … not found)"; and, in 19, 21 and 22, the folder `which brant` reports. Stata takes a command from the first folder on its ado-path that holds it, and these three do-files put the tools folder first (`adopath ++`). The committed logs (2026-10-29) read SPost13's `brant.ado` from the owner's PLUS folder, because the tools folder did not yet hold it; do-file 28 installed SPost13 there on 2026-10-30 (the opening of this spec, "The user-written commands"), so the rerun read it from the tools folder. The two files are byte-identical (SHA-256 `85c707ca…`, the hash table there). Do-file 19's header, which still said the tools folder holds no `brant`, was corrected on 2026-11-03. No other line differs.
  - No output of this pipeline has timing rows.
- **The Stata batch logs** were scanned for the license's serial number and licensee as CONVENTIONS 7 describes ("The serial-number scan") and deleted. The scan of 2026-11-02 read the 16 batch logs of the four pipelines' do-files (01 to 31) before any was deleted. It found neither the serial number nor either banner line in any kept file, in any of the repository's 150 revisions, or in any commit message or identity. The licensee's name and organization appear only where the owner is named as the author, as CONVENTIONS 7 expects.
- **Run times on this machine:** 19 1.9 min, 20 10.3 s, 21 26.8 min, 21a 10.3 s, 21b 11.1 min, 22 40.8 min, 23 4.5 min, 23a 1.0 s, 23b 2.3 s, 24 34 s, 25 91.9 min, 26 120.9 min, 27 30.3 s: about 5 h in all, one at a time.
  - **In the R7 gate of 1.0.0** (2026-11-13 and 14, a fresh clone, every R script pinned to the performance cores at High priority, one at a time): 19 1.0 min, 20 10.2 s, 21 15.7 min, 21a 11.2 s, 21b 6.4 min, 22 19.9 min, 23 1.5 min, 23a 1.2 s, 23b 2.7 s, 24 14.8 s, 25 33.2 min, 26 33.1 min, 27 12.7 s. About 1.9 h in all (RELEASE_1_0_PLAN.md Section 6, "R7 result").

**The rerun of 2026-11-03** (the `brant` check). After SPost13 moved into the documented setup and do-files 19, 21, 21a and 22 gained the check of `brant.ado`'s path and SHA-256, the four were rerun in the working repository, one at a time, with `RAIDERMETRICS_REF_DIR` set to a scratch folder, together with do-file 28 (MULTINOMIAL_SPEC Section 4). The committed outputs were left as they are; the rerun was compared with them as above.
- **Values.** Every value and every label of do-file 19's two data files and the 12 references of do-files 21, 21a and 22 is exactly equal to the committed one: 12,108 and 18,000 values in do-file 19's files, and 1,757,576 in the references. None is byte-identical; the bytes that differ are the header timestamps, the padding and the date in the references' notes, the classes listed above.
- **Logs.** Each log reaches its closing line, and do-file 19's has its one `r(2000);` line, as before. Besides the lines listed above (path, times, saves), they differ only in: the check's own lines, ending "brant.ado's SHA-256 is the recorded value"; the folder `which brant` reports, now the tools folder in all four (21a, which had no `adopath` line, now puts the tools folder first, and its log prints the ado-path); do-file 19's corrected header comment; and, in 22, the names of Stata's temporary variables (`__000009` and the like) in the printed `nlcom` expressions. The check's `tempfile` and `tempname` take the first names, so later ones move up; with the names normalized, 22's log has no other difference.
- **The batch logs** were scanned as above and deleted: neither the serial number nor either banner line is in any kept file, in any of the repository's 158 revisions, or in any commit message or identity.
- **Run times:** 19 2.0 min, 21 23.1 min, 21a 20.2 s, 22 43.1 min.

### Simulated data (`20_simulate_ordinal.R`)

Both datasets use the x1, x2, f1, cluster_id and w of `sim_ols_pw`, unchanged and in the same row order. Each draws its outcome from the ordered logit with the cluster copula of the binary Monte Carlo (script 18; OD3):
- **The latent uniform:** $U_i = \Phi(\sqrt\rho\,a_g + \sqrt{1-\rho}\,e_i)$, with $\rho = 0.3$, and $a_g$ (one per cluster, drawn first) and $e_i$ standard normal.
  - Each $U_i$ is exactly uniform, so the marginal model is exactly the ordered logit it is drawn from.
  - The rows are correlated within clusters, so clustered and unclustered SEs differ.
- **The category:** $y_i = 1 + \sum_j \mathbf 1\{U_i > \Lambda(\kappa_j - x_i'b_j)\}$. Since the cumulative probabilities increase in $j$, $P(y_i \le j \mid x_i) = P(U_i \le \Lambda(\kappa_j - x_i'b_j)) = \Lambda(\kappa_j - x_i'b_j)$ exactly.
- **`sim_ordinal`** (bundled):
  - $b_j = \beta$ for every $j$, so **proportional odds holds exactly**;
  - slopes x1 0.45, x2 −0.33, Middle 0.40, High 0.95 (the binary analysis's design values);
  - thresholds $\kappa_j$ solved before any draw, so that $\frac1n\sum_i \Lambda(\kappa_j - x_i'\beta)$ equals the cumulative shares 0.10, 0.30, 0.65 and 0.90;
  - `y_ord`, numeric 1 to 5, and `y_ord_f`, Ordinal, labeled Strongly disagree, Disagree, Neutral, Agree and Strongly agree;
  - the `.omv` is written with jmvReadWrite, as script 14 writes `sim_binary.omv`, with `y_ord_f` an ordered factor and `y_ord` Continuous. The script reads it back and checks the measure types and the level order. `data/sim_ordinal.omv` is committed with the O2 data; its Data Library entry in `jamovi/0000.yaml` is added at O4 (owner decision, 2026-10-29).
- **`sim_ordinal_npo`** (not bundled):
  - the same, except that x2's coefficient varies across thresholds: −0.15, −0.30, −0.40, −0.55;
  - the thresholds are solved in the same way, with $b_j$ in place of $\beta$;
  - the script asserts that every row's cumulative probabilities increase in $j$, so the data are valid.
- **The seed rule,** written into the script before any draw (as script 14's):
  - **`sim_ordinal`:** the first seed from 27261027 upward at which every coefficient of the ordered logit fit (four slopes, four thresholds) lies within 2 SD of its design mean. The design mean and SD come from 300 redraws with seeds $28261027 + r$, each fit by `clm`.
  - **`sim_ordinal_npo`:** the same, from 29261027 upward, for the partial model's eleven coefficients (x2 varying), with redraws $30261027 + r$.
  - **No overlaps:** these streams overlap no earlier script's seeds (20261027, 21261027 and 23261027 upward, and $20261027 + r$, $21261027 + r$, $22261027 + r$, $24261027 + r$), nor the Monte Carlo's ($25261027 + r$, $26261027 + r$, $r \le 500$). The draft spec's 23261028 was sim_binary's seed and was replaced. The script asserts that no seed it uses falls in those ranges.
  - **The tests are not part of the rule.** The script reports each dataset's Brant test and, for `sim_ordinal_npo`, the LR test of x2's constraints. `sim_ordinal` should not reject proportional odds, and `sim_ordinal_npo` should. Either result going the other way stops work for the owner's decision.
- **Diagnostics reported:** the category shares, the observations per category in each cluster (minimum and maximum), the Brant test overall and per predictor, and the SHA-256 of `data/sim_ols.omv`, which must be unchanged.

### The reference grid

- **Stata (`22`):** each fit at `tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)`, logit and probit × OIM, robust, clustered, weighted robust and weighted clustered:
  - the proportional odds model on `sim_ordinal` (`ologit`, `oprobit`);
  - the partial model, x2 varying, and the fully generalized model on `sim_ordinal_npo`, by Stata's `ml` with the `lf2` evaluator of script 22 (the reference; exception 3), and by gologit2 (`npl(x2)` and fully generalized; a reported cross-check, models `npl_gologit2` and `full_gologit2`).
  - For each: the coefficients and thresholds, $\hat V$, `e()`, odds ratios (logit), AMEs, MEMs (`atmeans`; `nlcom` for the `ml` reference, exception 3) and predicted probabilities (`margins f1`) for every outcome, and `estat ic`.
  - The proportional odds model on `sim_ordinal_npo` under OIM (both links), as the null of the LR constraint tests.
  - The Brant test from SPost13's `brant, detail` on both datasets (logit, unweighted, OIM), with `oparallel`'s overall statistic as a cross-check.
  - The constraint tests: Wald (`test [#1]x2 = [#2]x2 = …`, every case; for the fully generalized model, every predictor, accumulated), and LR under OIM, from the log likelihoods for the `ml` reference and by `lrtest po gen, force` for gologit2.
  - **Reported, not judged** in script 24: `oparallel`'s overall Brant statistic, the `ml` reference's `margins` MEMs (block `mem_margins`), and every gologit2 value, its weighted `ll`, `ll_0`, AIC and BIC included. The `ml` reference's weighted log likelihoods are judged at $10^{-6}$ as usual.
  - The edge cases are not in script 22. Script 21 writes its own reference file, `stata_ordreg_edge_behavior.dta`, and script 22's files are never modified after it runs.
- **R (`23`):** `ordinal::clm` (`gradTol = relTol = 1e-12`) for the proportional odds model, and `clm(nominal = )` for the generalized models, each checked against an analytic gradient below $10^{-9}$.
  - **Variances:** `vcov(clm)` for OIM. The sandwich uses scores written in the script, checked against `sandwich()` $\times\, n/(n-1)$ and `vcovCL(type = "HC0")` for the proportional odds model.
  - **Margins:** the proportional odds AMEs and predicted probabilities come from `marginaleffects` with `numderiv = "richardson"`, checked against the analytic values. The generalized models' margins and every MEM are analytic.
  - **The Brant test:** Brant's formula, with the binary logits refined to a gradient below $10^{-10}$; `brant::brant` is reported only.
  - **The constraint tests:** by hand.
  - **Cross-check:** `VGAM::vglm` (`epsilon = 1e-14`) against `clm` for the generalized models, within $10^{-6}$.
- **Files,** layout and immutability: as in the binary analysis (LOGIT_SPEC Section 4).
  - **Stata:** one file per quantity family, `stata_ordreg_<family>.dta`: coef, vcov, fit, or, ame, mem, pm, ic, brant, ctest.
  - **The long form:** the columns case, data, model, link, se_type, weights, block, term, col, quantity, value, strvalue.
  - **Term names:**
    - `x1`, `2.f1` and `cut1` for the proportional odds model;
    - `eq<j>:x1` and `eq<j>:_cons` for the generalized model's equation $j$ (`ml` and gologit2);
    - `<term>:out<m>` for a margin on category $m$.

### Decision rules

CONVENTIONS 7, unchanged: a relative difference of $10^{-6}$, an absolute $10^{-8}$ for references below $10^{-6}$, and $10^{-10}$ for $p$-values; exact agreement for N, G, df, the categories, the omitted terms and the dropped levels. Every failure stops work, and the reference files are never edited (hard rule 1).

### Monte Carlo (`25_coverage_mc_ordinal.R`, `26_mc_ordinal_npo.R`)

Two designs, 500 replications each, on the binary analysis's pattern (LOGIT_SPEC Section 4, "Monte Carlo"): design A in script 25 (O3) and design B in script 26 (O3g):
- **Each replication:** a new design from script 00's process, then the outcome by the copula above, with $\rho = 0.3$. Seeds: $25261027 + r$ (design A) and $26261027 + r$ (design B), distinct from every earlier script.
- **Design A, proportional odds true:**
  - fits: the proportional odds model, logit and probit × OIM, robust and clustered, and weighted robust and clustered ($w = 1/\pi$, as in script 07);
  - intervals: the four slopes, and the AMEs of the four terms on the five categories. That is $24 \times 10 \times 500 = 120{,}000$ indicators.
  - **reported only, not a pass condition** (owner decision, 2026-10-29): under the clustered proportional odds data, the 5% rejection rates of:
    - the Brant test, overall and for x1 (logit, unweighted);
    - the Wald test of the constraints with clustered SEs, x2 varying (logit, unweighted).
  - **Why:** proportional odds is true in design A, so both rates estimate the tests' size under clustering. They measure the guess in Section 1, "The Brant test (logit)".
- **Design B, x2 varying:**
  - **script 26** (O3g; owner decision, 2026-10-29), seeds $26261027 + r$;
  - the coefficients of `sim_ordinal_npo` (x1 0.45, Middle 0.40, High 0.95; x2 −0.15, −0.30, −0.40, −0.55), on each replication's design, with the thresholds solved for each link as in design A; fits: the true model, x2 in the Vary box, under the same ten SE cases;
  - intervals: x1, Middle, High, x2's four coefficients, the four thresholds and the twenty AMEs. That is $31 \times 10 \times 500 = 155{,}000$ indicators;
  - **the reference:** script 23's method, `clm(nominal = ~ x2)` with its sandwich and its analytic AMEs; `marginaleffects` is not used for the generalized model;
  - **also judged:** the constraint test's statistic, package against reference, under the decision rule (LR under OIM without weights, Wald otherwise, 3 df);
  - **counted, by implementation:** every fit that fails, is rejected or has a negative predicted probability; a package failure where the reference succeeds is a fail;
  - **reported only:** nominal coverage; the power of the constraint test (LR; clustered Wald against $\chi^2$ and as $W/q$ against $F(q, G - 1)$); the Brant test's power, overall and for x2 (logit, unweighted, model-based);
  - **the data-generating process with probit:** the same coefficients on probit's narrower scale make the cumulative curves cross for a few rows with extreme x2 (35 rows in 27 of the 1,000 replication-links; none for logit, which is asserted). For those rows the outcome does not follow the model exactly; they are counted and reported, and move only the targets (nominal coverage), not the pass condition, which compares the two implementations' intervals.
- **Targets:** the true coefficients, and the sample AMEs at the true parameters, conditional on each replication's $X$.
- **Pass condition:** the package and the R reference agree on every interval indicator, on the same seeds (CONVENTIONS 7). Nominal coverage is reported, not required.
- **The R reference in script 25** (owner decision, O3 design): `clm` with script 23's sandwich, and script 23's analytic AMEs. `marginaleffects` with `numderiv = "richardson"` takes about 10 s a fit, about 14 hours for design A. So it is checked against the analytic AMEs on every 25th replication only, and the largest gaps are reported. The estimates are judged within $10^{-6}$ (relative).
  - **Its SEs are reported only** (owner decision, 2026-10-29). In the first full run, three fits of replication 25 (probit, unweighted: OIM, robust and clustered) had SE gaps of $6.4$ to $6.8 \times 10^{-6}$, all on x1's AME on category 3, which is near zero (0.00026). marginaleffects' built-in Richardson (`numderiv = "richardson"`) and numDeriv's Richardson `jacobian()` give the same gaps. The AME SEs are judged through the interval indicators against the analytic R reference. On that AME the package's SE is within $2.2 \times 10^{-13}$ of the analytic SE, and an independent numerical check (a Richardson difference of the analytic AMEs) within $6 \times 10^{-12}$; over that fit's 20 AMEs the check is within $2.0 \times 10^{-11}$.
- **Design A's reported-only rates:** the Brant rates come from both the package and script 23's formula. The clustered Wald constraint test needs the generalized model, so in O3 it comes from the reference (`clm(nominal = ~ x2)` with script 23's clustered sandwich); the package's is added in O3g.
- **Design B results** (O3g, 31.5 minutes): the package and the reference agree on all 155,000 interval indicators (largest bound difference $1.6 \times 10^{-11}$) and on all 5,000 constraint-test statistics. No fit failed or was rejected in either implementation. 532 fits (in 120 replications) have a negative predicted probability for some row, with the same count in both implementations. **Pass condition met.**
  - **Nominal coverage of the 95% intervals** (reported only; range across terms, logit / probit): clustered, coefficients 0.898–0.938 / 0.884–0.936, thresholds 0.914–0.924 / 0.904–0.916, AMEs 0.884–0.936 / 0.884–0.944; weighted clustered, coefficients 0.890–0.930 / 0.890–0.924, thresholds 0.902–0.918 / 0.900–0.916, AMEs 0.890–0.936 / 0.884–0.942. Under OIM, robust and weighted robust SEs, which ignore the clustering, as low as 0.35 (AMEs) and 0.48 (thresholds).
  - **Power at 5%** (reported only; G = 40, 3 df): LR 0.960 / 1.000; clustered Wald 0.886 / 0.998 against $\chi^2$ and 0.862 / 0.996 against $F(3, 39)$; weighted clustered 0.878 / 0.998 and 0.852 / 0.998; robust 0.958 / 1.000; weighted robust 0.944 / 1.000. The Brant test (logit, model-based): 0.894 overall and 0.962 for x2, the package and script 23 alike.
- **Design A size of the package's constraint test** (script 26, on script 25's data and seeds, with x2 in the Vary box; reported only), logit / probit: LR 0.214 / 0.178; clustered Wald 0.168 / 0.130 against $\chi^2(3)$ and 0.148 / 0.122 as $W/3$ against $F(3, 39)$. The logit figures equal the reference's from script 25's saved statistics (0.168 against $\chi^2$, and 0.148 against $F(3, 39)$, computed from them without refitting). The LR test assumes independent rows, which the clustered design violates.

---

## 5. Tests (`tests/testthat/`)

1. **Parity with the Stata references,** for the three models × two links × five SE cases: coefficients, thresholds, SEs, $z$, $p$, CIs, $\ell$, $\ell_0$, the model test, pseudo $R^2$, AIC and BIC (unweighted), odds ratios, AMEs, MEMs and predicted probabilities with their SEs, the Brant test and the constraint tests.
2. **Parity with the R references.**
3. **Headless `ordreg()` calls:** every table and its visibility, the Outcome column, the LR and Wald titles, the hidden weighted items with their footnotes, the Brant footnote under robust fits, and the syntax-mode round trip with spaced names.
4. **Edge cases:**
   - every case in script 21's file;
   - two categories (`dep_two_categories`); one category; an empty factor level (the INFO Notice and the relabeled thresholds);
   - a numeric outcome with non-integer, negative and non-consecutive codes, giving results identical to the codes 1 to $J$;
   - a factor level in the lowest and in the highest category (omitted, with the Notice), including the reference level;
   - **the negative controls,** none of which may be rejected: a covariate that separates only an extreme category (finite, as Stata and R agree); an identified model with one row whose own-category probability is numerically 1; the same model with x1 multiplied by $10^5$;
   - separation by a combination of predictors (`separation_combination`), for both links;
   - the generalized model with crossing curves on constructed outcomes: the `negative_probabilities` Notice and its count, which must equal gologit2's and Stata's `lf2` fit's (cross: 503 logit, 498 probit; cross2: 294, 292);
   - the generalized model's separation (O3g): every case of scripts 21 and 21b rejected before fitting or by C1 with C2c, naming the predictors and thresholds, with Stata's and `clm`'s behavior on them; the identified negative controls against `lf2` and `clm`; the pre-fit check's criterion (complete, quasi-complete, an indicator's 0-rows, a zero-weight row) and its absence from the proportional odds model;
   - the empty Vary box equals the proportional odds model, `identical()` to results recorded from the O3 code (`tests/testthat/fixtures/ordreg_o3_fits.hex`: the binary serialization, xz-compressed, as hexadecimal text so that the ASCII guard on `tests/` holds; from commit 201e35e); every predictor in the Vary box equals the fully generalized model;
   - the Brant test on `sim_ordinal_npo` is checked against the references only. No test asserts that x1 or Middle fail to reject there (Section 1, "The Brant test (logit)");
   - missing values, an empty dataset, names with spaces and accents, ordered factors, one cluster, weights under OIM, weights multiplied by 10, all weights 1.
5. **`.init()` on a zero-row data frame,** for both models and links.
6. **Convergence:** a refit at stricter thresholds agrees within $10^{-12}$; a low iteration limit triggers `not_converged`.
7. **The data-level-weights Notice.**
8. **Every existing test still passes,** including the ASCII guard and `test-messages.R`, extended to `R/ordreg.b.R`.
9. **The jamovi layer** (O4): `test-ordreg-headless.R` (tests 3, 5 and 7: `.init()` on zero rows for the three models and both links, with special characters, an ordered factor and a coded outcome; 30 headless runs, two links × five SE cases × three models, every table `identical()` to `ordreg_fit()`, with titles and visibility; every footnote, Notice and rejection word for word; the Vary box's rules; the syntax round trip) and `test-ordreg-layer-outcome.R` (the outcome's code order, built as the engine sends it, with a negative control; the two category Notices with the cases where each stays silent; the categories footnote). The installed-copy guard (`test-load-path.R`) runs `ordreg()` from an installed copy.

All tests run against jmvcore 2.7.35.

---

## 6. Phases

| Phase | Work | Done when |
|---|---|---|
| O0 | Gap check, `19_stata_ordered_behavior.do`, R comparison | Done 2026-10-28; script 19 rerun 2026-10-29 with SPost13 and tight tolerances |
| O1 | This specification | Approved 2026-10-29, with OD1 to OD6 settled |
| O2 | Stage A: the data script (run), drafts of the Stata reference do-file and the R reference and comparison scripts (not run). Stage B, after owner review: the references and the comparison. Script 21 moved to O3 | Stata and R agree under the decision rule, for every model, link and SE case. The reference files are read-only. **Done 2026-10-29:** 24,598 values compared, all pass |
| O3 | `ordreg_fit()` for the **proportional odds model**: estimation, SEs, odds ratios, margins, the Brant test, the outcome rules and perfect prediction; tests 1, 2, 4 and 6 for that model; script 21 (run once, covering O3 and O3g); script 25, design A | Those tests pass, and design A's indicators agree on every interval |
| O3g | The **generalized model**, built only after O3 passes: the Vary box, the constraint test, negative probabilities, the separation rule; the remaining estimator tests; scripts 21b and 23b; script 26, design B | All tests pass, and design B's indicators agree on every interval |
| O4 | The jamovi layer (`ordreg.*.yaml`, `R/ordreg.b.R`), headless tests 3, 5 and 7, and the Data Library entry for `sim_ordinal.omv` in `jamovi/0000.yaml` | Tests pass; the module builds and installs into 2.7.41 (hard rules 2 and 7). At the first build after O2 (whichever phase that is), the `.jmo` listing shows no `.do`, `.ado`, `.log` or `.dta` file and nothing from `validation/` or `uitest/` **Stage B done 2026-10-29:** 325 tests, 15,978 expectations, 0 failed, 8 skipped (the weighted Stata AIC and BIC); built and installed into 2.7.41 (Built: 2026-10-30 02:51:46 UTC); the `.jmo` holds only `raidermetrics` under `R/`, `LICENSE`, the three datasets (`sim_ordinal.omv` byte-identical to `data/`) and the compiled UI code with the events, and nothing from `validation/` or `uitest/` |
| O5 | The UI suite: `uitest/clickthrough_ordreg.yaml` (Section 7), run in 2.7.41 and 28.14, with the Vary box's filling and pruning (item 19) | Every check passes in both series, with the same displayed text. **Done 2026-10-30:** all three item files in each series, 780 of 780 checks (ols 236, binreg 197, ordreg 347), the displayed text identical in the two series for every check; `%APPDATA%\jamovi` restored byte for byte after each run. The first live run found that the Stage B panel events never ran (OD6, "What O5 found and fixed"). Test suite at O5: 325 tests, 15,996 expectations (15,988 passed, 8 skipped), 0 failed, 0 errors |
| O6 | Fresh-clone verification by a new subagent | The independent run agrees. **Done 2026-10-30:** every step passed, with no mismatch (below, "O6 result") |
| O7 | Release 0.4.0: versions, README (Stata equivalences, Relation to R defaults, known behaviors, validation summary), the library submission update | The owner approves the release. **Done 2026-10-30** (the `release-0.4.0` branch). The library submission moved to RELEASE_1_0_PLAN.md, R9 |

At every phase, Claude Code commits only when the owner asks, and pushes only when the owner explicitly says to push.

### O6 result (fresh-clone verification, 2026-10-30)

A new subagent with no context from the earlier sessions cloned `origin/main` at commit `77765fe` into `jamovi_dev\o6_clone` and wrote every other output under `jamovi_dev\o6_work`. It worked only from the repository's documents and recorded each gap it hit. It changed nothing tracked. The decision rule was CONVENTIONS 7, plus byte identity where stated. It took about 1 h 41 min.

| Step | Result | Evidence | Time |
|---|---|---|---|
| Clone | Pass | `.Rprofile` written from CLAUDE.md's two settings | about 1 min |
| R validation library, from scratch | Pass | All 61 packages at their pinned versions; the namespace check passes in every script. The main library is unchanged (200 packages, DESCRIPTION files identical); jmvcore 2.7.35 | about 2 min |
| Stata ado-files, from scratch | Pass | gologit2 3.2.8, oparallel 1.0.9 and SPost13 brant 4.0.0, the recorded versions, byte-identical to the copies in use (hashes in the header) | about 2 min |
| Scripts 19 to 26 | Pass | The 34 `r_ordreg_*.rds` files and every CSV of 20, 24, 25 and 26 are MD5-identical. The `.dta` files of script 20 differ only in the header timestamp, and `sim_ordinal.omv` only in its zip entry dates. 159,207 Stata cells in 15 files are exactly equal; only header timestamps and padding differ. Script 24: 24,598 values pass. Monte Carlo: 120,000 of 120,000 and 155,000 of 155,000 indicators | about 41 min, in parallel |
| Serial number | Pass | Only in the 9 batch logs, all deleted; in no tracked file, revision, diff or commit message (the scan's procedure: CONVENTIONS 7, "The serial-number scan") | about 1 min |
| Tests, `test_local()` | Pass | jmvcore 2.7.35: 325 tests, 15,996 expectations, 15,988 passed, 8 skipped (the weighted AIC/BIC), 0 failed | 2.9 min |
| Build and install, 2.7.41 | Pass | `Built: R 4.5.0; 2026-10-30 12:49:44 UTC`; 31 entries; hard rule 7 holds | under 1 min |
| Build and install, 28.14 | Pass | `Built: R 4.6.0; 2026-10-30 13:33:31 UTC`; 32 entries, the extra one `R/raidermetrics/README.md` (PILOT_SPEC Phase 7, item 9) | under 1 min |
| UI suite, both series | Pass | 780 of 780 in each (ols 236, binreg 197, ordreg 347), with the same displayed text; restored byte for byte after each run | about 40 min each |
| Reinstall from the main repository, 2.7.41 | Pass | `Built: R 4.5.0; 2026-10-30 14:16:06 UTC`; `%APPDATA%\jamovi` outside `modules` matches the subagent's own snapshot taken before its first launch (1,716 of 1,716 files) | about 2 min |

The gaps it found, all now documented: how to install the Stata commands, and where SPost13 now comes from (header); how to rerun the scripts without touching the references (Section 4); the O5 test count (O5 row); and, in CLAUDE.md, the 28.14 install command, opening jamovi from the shell, the snapshot to take before opening it by hand, and the line endings of the generated files on a fresh clone. Smaller corrections went into CLAUDE.md and the script headers.

### Deferred to O7 or later

- **An ado-folder variable** (for example `RAIDERMETRICS_STATA_ADO`) for do-files 19 to 22, and `adopath ++` in 21a: the folder is written literally, so another machine or user needs the same path. Deferred because the do-files produced immutable references, and a change to them needs a rerun showing identical outputs. **Done at R4 of 1.0.0** (`validation/stata_ado_lib.do`; RELEASE_1_0_PLAN.md Section 6, "R4 result").
- **An output-folder option** for scripts 20, 24, 25 and 26 and the do-files: until then a verification reruns them in a scratch copy (Section 4). Deferred for the same reason; the scratch-copy method works. Done on 2026-11-02: every script of the pipeline follows `RAIDERMETRICS_REF_DIR`, and a rerun showed identical outputs (Section 4, "Rerunning the pipeline").
- **`.gitattributes`** forcing LF on `R/*.h.R` and `jamovi/*.yaml`: it would stop fresh clones listing the generated files as modified after a build. Deferred because it changes how Git checks out tracked files on every machine, and is best made with the release's other repository changes. **Done at R4 of 1.0.0.**
- **Do-files stop on a version mismatch** for gologit2, oparallel and brant, against the recorded versions (the hashes remain the check for file contents). Today they print the `which` lines and check only where gologit2 and oparallel are read from. Deferred for the same reason as the ado-folder variable: the change touches the do-files that produced the references. **Done at R4 of 1.0.0** for gologit2 and oparallel, by SHA-256 as `brant.ado` already was.
- **`%USERPROFILE%`-style paths** in place of the owner's absolute paths (`C:\Users\<user>\...`) in CLAUDE.md, this spec, `uitest/README.md` and do-files 19 to 22. The committed Stata logs keep the paths they recorded. Deferred because the do-files' paths go with the ado-folder variable above, and the documents' with the next pass over them.

### O7 decisions (owner, 2026-10-30)

From the history scan before the repository goes public (87 commits, every branch; no Stata serial number, licensee line or credential in any blob, message or identity):
- **No history rewrite.** The author addresses stay: a personal address on the two commits made on GitHub's web interface (`9ddf0bd`, `4328171`), alongside `donald.lacombe@ttu.edu`. A rewrite would change every later commit's hash, and the specs cite commit hashes as evidence. (Superseded for the public repository on 2026-11-12: this repository stays private with its history unchanged, and the public one is a fresh snapshot. RELEASE_1_0_PLAN.md, Section 3.1.)
- **The username paths stay** in the files and in history; replacing them going forward is deferred (above).
- **`minApp` stays 2.7.41,** the only version tested. The binding limit is DESCRIPTION's `jmvcore (>= 2.7.35)`, first bundled in jamovi 2.7.36; the jus 3.0 handlers need 1.0.4, `allowNone` 1.2.19, and jmvcore's Notices 2.4.0. The library submission asks jamovi whether its solid build server can build a module with `minApp: 2.7.41`, since the highest solid requirement in the library's index is 2.7.27.

---

## 7. Click-through items (`uitest/clickthrough_ordreg.yaml`)

The UI suite runs these in both series (CONVENTIONS 7). The data are "Simulated ordinal data" (`sim_ordinal.omv`) from the Data Library. Unless an item says otherwise, the model is y_ord_f on x1 and x2, with f1 in Factors, logit, model-based. Every number names its source (`ordreg_fit()` or a reference file).

1. **Defaults:** Model Fit (N, $\ell$, LR $\chi^2$ on 4 df, pseudo $R^2$, AIC, BIC); Coefficients; Thresholds labeled "Strongly disagree\|Disagree" and so on, with no $z$ or $p$ columns; AMEs with an Outcome column, 20 rows.
2. **Probit:** the same tables; the Odds ratios checkbox disabled (`link:logit`), and the Brant checkbox disabled (`link:logit && seType:oim`).
3. **Robust, then Clustered on cluster_id:** the estimates are unchanged; "Wald χ²"; Clusters 40; the Brant table hidden with its footnote.
4. **Odds ratios** (logit): slopes only.
5. **Marginal effects at the means:** the evaluation-point footnote.
6. **Predictive margins by factor level:** 15 rows, with no $z$ or $p$.
7. **Brant test** (logit, model-based): the overall row and one row per term.
8. **x2 in Vary across thresholds:** the Threshold column shows x2's four coefficients; the test of the constraints is LR on 3 df.
9. **The same under Robust:** the constraint test becomes Wald.
10. **Probability weights w under model-based:** the rejection message.
11. **Clustered with w:** "Log pseudolikelihood"; AIC and BIC hidden; the Brant table hidden; the constraint test Wald.
12. **y_ord (Continuous):** the same numbers as y_ord_f.
13. **The outcome rules:** a computed two-category variable is rejected with the message pointing to Binary Regression. f1 (three levels) as the outcome is accepted, in its listed order.
14. **Missing values in x1:** N drops, with the Notice. An empty dataset: no crash.
15. **Data-level weights:** jamovi's warning, then the module's INFO Notice, with unweighted numbers.
16. **Syntax mode:** the copied call, run in R with `pkgload::load_all()`, reproduces item 11's numbers.
17. **Save and reopen:** an `ordreg` analysis restores, and so do the `ols` and `binreg` analyses in the same file.
18. **The Data Library:** "Simulated ordinal data" has seven columns, with y_ord_f Ordinal in the order Strongly disagree to Strongly agree. The other two datasets are unchanged.
19. **Vary filling and pruning (OD6, design C):** "Predictors in the model" lists x1, x2 and f1, the contents of Covariates and Factors, and nothing else (not y_ord_f, cluster_id or w). x2 moved into Vary across thresholds gives x2's four coefficients; then x2 removed from Covariates disappears from Vary across thresholds, the Threshold column and the constraint test disappear, and the results equal the model without x2. f1 in Vary gives f1's levels a coefficient per threshold. A saved analysis with x2 in Vary reopens with it there.
20. **Many categories (OD4):** a computed outcome with 25 distinct values gives the `dep_many_categories` WARNING and is fitted; one with 120 values is rejected.
21. **An Integer outcome typed in order 3, 1, 5, 2, 4** (a new Integer column, values entered in that order in the first five rows, then copied from y_ord; set to Ordinal): Setup lists its levels in jamovi's stored order (5, 4, 3, 2, 1 by the `insertLevel` rule, Stage A 1(a); recorded as seen); the Thresholds read 1|2, 2|3, 3|4, 4|5; the estimates equal y_ord's; the `categories_by_code` Notice lists 1, 2, 3, 4, 5. Reordering its levels in Setup changes nothing.
22. **sim_ordinal's level order:** opened from the Data Library, y_ord_f's Thresholds read Strongly disagree\|Disagree to Agree\|Strongly agree and the categories footnote lists the five labels in that order, with no category Notice; y_ord (Continuous) gives the same estimates and the thresholds 1\|2 to 4\|5.
23. **`categories_alphabetical`:** y_ord_f's text values imported from a CSV (levels Agree, Disagree, Neutral, Strongly agree, Strongly disagree) give the INFO Notice; after the levels are reordered in Setup to the natural order, the Notice is gone and the estimates equal y_ord_f's. A three-level text outcome in a natural, non-alphabetical order gives no Notice.
24. **Every visibility rule,** in both series:
    - panel: Confidence level enabled only with Confidence interval (`ci`); Odds ratios only with Logit (`link:logit`); Brant test only with Logit and Model-based (`link:logit && seType:oim`);
    - results: Lower and Upper columns (`ci`) in Coefficients, Thresholds, Odds Ratios, both effects tables and Predictive Margins; Clusters (`seType:cluster`); AIC and BIC hidden with weights; the Threshold column of Coefficients and Odds Ratios, and the constraint table, only with Vary across thresholds filled (`vary`); Odds Ratios (`oddsRatios && link:logit`); each effects table and Predictive Margins by its checkbox; the Brant table only with the checkbox, Logit and Model-based (`brant && link:logit && seType:oim`), its `brantHidden` footnote on Model Fit otherwise;
    - toggling a visibility-only option (Confidence interval) does not blank the tables.

---

## 8. Acceptance

Version 0.4 is complete when:
- every test and decision rule in Sections 4 and 5 passes, for both models;
- both Monte Carlo designs agree with the R reference on every interval indicator;
- every UI-suite item passes in both jamovi series;
- the independent verification in Phase O6 agrees;
- the owner approves the release.
