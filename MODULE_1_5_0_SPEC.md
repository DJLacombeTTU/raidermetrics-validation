# MODULE_1_5_0_SPEC.md: the module fixes of 1.5.0 (phase D5a)

**Status: released on 2026-12-12 in version 1.5.0 (`release-1.5.0`).** Every item here shipped, with D5f's `term_too_many` (Section 1.6) and D6b's weights labels W12, W40 and W41 (MANUAL_SPEC.md Section 31). The gate passed in one run on 2026-12-11 and 12 (MANUAL_SPEC.md Section 32), and release step 3 followed (Section 33).

Written in D5a, 2026-12-07, on `dev-1.5` from `f3c8c0f` (D3g). It specifies the module changes the owner decided for 1.5.0 (MANUAL_SPEC.md Sections 10.5, 10.7, 10.11 and 24.4), with the exact old and new text of every message, the files, the tests, the manual text each changes, and the expected effect on outputs. Section 6 records the results.

**What does not change:** no option, option name or default; no analysis version (every analysis stays at its 1.4.x version here; D6 sets 1.5.0); nothing in `validation/` (references and pipelines untouched, MANUAL_SPEC.md Section 7); no estimate, standard error or test statistic of any existing output, except the cells each item names (a blanked test cell, an omitted margin, a pseudo R² of exactly 0 for a model with no slopes). The module version stays 1.4.1 until D6.

**Every new or changed user-visible text is the owner's** (standing rule 4): each is listed in Section 2 with its old and new form, used as written here, and goes to the owner for approval in the D5a report. Module messages name no other software.

## 1. The items

The finding numbers are D3f's (MANUAL_SPEC.md Section 23; evidence in `jamovi_dev\d3f_work\findings.csv` and `jamovi_dev\d3g_work\resolution.csv`). Each item gives the finding, the change, the files, the tests and the manual text. The wording is in Section 2, by the W number.

### 1.1 The usage line (Section 10.5; commit 1)

- **Finding:** the first R usage line of `jamovi/binreg.a.yaml`, `binreg(data, dep = "ybin", covs = c("x1", "x2"), factors = "f1")`, stops with `argument "eventLevel" is missing, with no default`.
- **Change:** the line becomes `binreg(data, dep = "ybin", eventLevel = NULL, covs = c("x1", "x2"), factors = "f1")`; `jmvtools::prepare()` regenerates `R/binreg.h.R`. `sim_binary` holds both `ybin` (0/1) and `ybin_f` (labeled); with `ybin` and `eventLevel = NULL` the event is the second level, 1, as the README says.
- **Test:** `tests/testthat/test-usage-lines.R` reads the `description: R: usage:` block of each of the eleven `jamovi/*.a.yaml` files, parses each line, and evaluates it with `data` set to the analysis's bundled data set (read with `uitest/read_omv.R`, as the syntax round trip and the manual read them). The map from analysis to data set is in the test; an analysis with no entry, a line that does not parse, or a line that stops fails the test. It never skips (standing rule 5).
- **Copies (standing rule 3):** the old line is searched for in `R/`, `tests/`, `uitest/`, `validation/`, the README, the specifications and `manual/`.
- **Found by the new test (D5a):** Interval Regression's third usage line names `contrib_band`, a bracket code that no bundled data set holds (the README's R equivalent builds it). The line now builds it from `contrib_lo` inside the call, the same six bands, so that it runs on `sim_tobit`; its coefficients equal the first line's exactly (W37).
- **The catalog generator** (`manual/messages/generate_catalog.R`), which every commit reruns: its YAML reader turned a one-item list into a scalar, so each run rewrote `explanations.yaml` in another layout; it now keeps the lists, and a run that adds nothing leaves the file byte for byte. It also counts `do.call(rm_reject, ...)` among the dynamic calls (S1-03, a wording point of Section 24.4): 2 become 4.
- **Manual:** none (the quick starts' calls are written in `manual/quickstart.yaml` and already set the event).

### 1.2 Wording (commit 2)

| Item | Finding | Change | Files | W |
|---|---|---|---|---|
| S1-06 | `cell_empty`'s one-factor wordings say no row has the level, when the level has rows and the covariate is 0 in all of them (a factor × covariate product; a product of two factors keeps its wording) | The one-factor Notice, its inflation-equation form, the margins' not-identified text and the coefficient footnote say what happened | `R/terms_layer.R` | W1 to W4 |
| S1-17 | The score test's footnote reads a small p-value as "significant"; Goodness of Fit's says Value/df above 1 "indicates overdispersion" | Reworded (the incidence-rate-ratio footnote is unchanged, as decided) | `R/countreg_layer.R` | W5, W6 |
| S1-22 | The link test's "a nonzero coefficient on the square" | "A small p-value for the square" | `R/diag_layer.R` | W7 |
| S1-23 | Multinomial's base-outcome footnote: causal reading, and "not ... the tests" though the coefficients' own z tests change with the base | Association reading; "the coefficients and their z tests"; "the tests across outcomes" | `R/mnreg.b.R` | W8, W9 |
| S1-31 | The Tobit family's latent-mean footnote "these equal the coefficients", and the comparison footnote's "moves one for one with the coefficient", are wrong with products, squares or transformations | A second wording when the model declares terms; a main-effects model keeps its footnotes | `R/limreg_layer.R` | W10, W11 |
| S1-34 | Linear Regression's weights label invites weights with either robust choice, though HC3 refuses them | Relabeled (Linear Regression only: the other analyses have one robust choice, which allows weights) | `jamovi/ols.u.yaml`; `uitest/clickthrough_ols.yaml` (the boxes are found by label) | W12 |
| S1-35 | The Shapiro–Wilk footnote presents 4 to 2,000 as the approximation's range | The footnote says the range is a caution and gives the algorithm's own; when it appears is unchanged (outside 4 to 2,000) | `R/diag_layer.R` | W13 |
| S1-36 | Ordered Regression's turning-point Notice: "not a turning point of any probability" is false (every category's probability is level where the linear predictor turns) | Reworded to what holds | `R/terms_layer.R` | W14 |
| S1-37 | Ordered Regression's odds-ratio footnote "the same at every threshold" beside varying terms | The exception named when a term varies | `R/ordreg.b.R` | W15 |
| S1-39 | Ordered Regression's quasi-separation advice "move it to Factors" fails unless the indicator's rows at one value are all in an end category | The advice qualified (Multinomial's message already gives none) | `R/ordreg.b.R` | W16 |
| S1-40 | Truncated Regression's not-unique message speaks of censoring | Its own text | `R/limreg_layer.R` | W17 |
| S1-44 | `no_censored` and `all_exact`: "smaller than OLS's by √((n − k)/n)" holds only for the Model-based against the Classical SEs | Said so | `R/limreg_layer.R` | W18, W19 |
| S1-53 | The combining-outcomes footnote: "the other outcome's coefficients are all zero", though its intercept is free | "slopes", the intercept left free | `R/mnreg.b.R` | W20 |
| S2-05 (wording point) | The effect plot's Notice: "differs from zero", a rejection stated as fact | Reworded as a pointwise test | `R/diag_layer.R` | W21 |
| S2-33 (wording point) | First differences with time effects: "The intercept is the average change per time step" | A second wording with time effects | `R/panelreg_layer.R` | W22 |
| S3-45 (wording point) | Panel's Model Fit footnote omits that the test includes the time effects, and "the covariates' slopes" under Mundlak leaves out factor levels | Said so | `R/panelreg_layer.R` | W23 |
| S5-01 (wording point) | Three messages say "Uncheck" where the module and the manual say "tick" (the owner kept "tick") | "Untick" | `R/countreg_layer.R` | W24 |

### 1.3 Behavior (commit 3)

- **S1-02, the missing footnotes.** Linear and Panel Regression's Average Marginal Effects, Marginal Effects at the Means and Predictive Margins gain the footnotes the other analyses' have (INTERACTIONS_SPEC.md Section 6.3: "the other analyses' footnotes, with 'the expected value of {dep}' for the probability"): the standard-error note, the "effects" note of each marginal-effects table, the "at the means" note, and the "margins" note (W25 to W28). Every analysis's Conditional Marginal Effects table gains its standard-error note (Section 6.3: "+ the SE-type note"), the same text its Coefficients table has. Files: `R/ols.b.R`, `R/panelreg_layer.R`, and the CME table in `R/binreg.b.R`, `R/fracreg.b.R`, `R/mnreg.b.R`, `R/ordreg.b.R`, `R/countreg_layer.R`, `R/limreg_layer.R`.
- **S1-04, a factor moderator with typed values.** Today the estimator rejects them with `bad_argument`, which no layer maps, so the user sees "The model could not be estimated." Now the values are ignored with an INFO Notice, new code `moderator_values_ignored` (W29), and the levels are used. `tl_cme()` leaves the box's text unparsed when the moderator is in Factors, so a level name typed there is ignored too instead of stopping with `cme_value_unreadable`. Files: `R/terms_effects.R`, `R/terms_layer.R`.
- **S1-07, the constraints table with Vary across thresholds (terms) only.** The table is shown and filled when either box is in use: `.init()` sets it visible when `varyTerms` holds a term (jmvcore 2.7.35's `setVisible()` replaces the `visible:` expression, read from its source), and `.fillConstraints()` returns early only when both boxes are empty. With either box in use, the coefficients' and odds ratios' "vary" footnotes are given too. `jamovi/ordreg.r.yaml` is not changed. File: `R/ordreg.b.R`.
- **S1-32, differences of exactly 0.** Without a product of the focal variable and the moderator, a linear model's differences between conditional effects are exactly 0 with SE 0, and their t (or z) and p are blank with no footnote. Each such row gains a footnote (W30). File: `R/terms_layer.R`.
- **S1-41, the Hausman footnote names the step that failed.** The test's auxiliary steps are a random-effects fit, a within (fixed-effects) fit, and the test's own computation. The estimator records which failed (`step`: `re`, `fe` or `test`, in the test's list; the status stays `re_failed` and the reason is unchanged), and the footnote names it (W31, W32). Files: `R/panelreg_fit.R`, `R/panelreg_layer.R`.
- **S1-42, a rank note.** Under Robust standard errors (not clustered) the heteroskedasticity test's footnote said the σ model "could not be estimated" when that model converged but the robust variance of its σ coefficients is not of full rank. That case now raises its own note, `het_rank` (W33). File: `R/limreg_diag.R`, `R/diag_layer.R`.
- **S4-20 (wording point), a factor at power 2.** Today `bad_argument`, so "The model could not be estimated." Now its own rejection, `factor_square` (W34). Files: `R/terms_engine.R`, `R/layer_common.R` or `R/terms_layer.R` (where the shared rejections are mapped).
- **S1-09 (wording point), McFadden's R² with no slopes.** Binary Regression showed −2.2e−16 for a model with an intercept only, where 1 − ll/ll0 is 0 exactly. With no slopes the pseudo R² is set to 0. Any other analysis that shows the same is listed in Section 6. File: `R/binreg_fit.R`.

### 1.4 Panel Regression's predictive margins, and the zero-SE guard (commit 4)

- **Panel Regression's predictive margins (Section 10.7).** Under fixed effects, a factor that does not vary within units (`region` on `sim_panel`) is omitted from the coefficients, and its non-reference levels read "omitted" in Predictive Margins, but its reference level showed a margin with SE 1.2e−8, z 1.3e9 and p 0 (`jamovi_dev\d5a_work\scratch\pm1.R`). Now a factor whose every non-reference level present is omitted is omitted at every level, its reference included, with the reason its levels have: under fixed effects `time_invariant`, whose footnote is "Omitted: it does not vary within any unit, so fixed effects cannot estimate it." (existing text), and under first differences, which have no predictive margins, nothing. The Notice is the one the coefficients already give, `time_invariant_omitted`. No new text. File: `R/panelreg_fit.R` (after the effects are computed, so the shared term engine and every other analysis are untouched).
- **The zero-SE guard (Section 10.7),** investigated in Section 3, and implemented as Section 3.3 sets out: in the three delta-method table functions, a standard error that is zero to numerical precision blanks its row's test statistic and p-value, and the layer gives a footnote (W35). Files: `R/terms_effects.R`, `R/binreg_margins.R`, `R/ols_fit.R`, `R/layer_common.R` and the layer's fill functions.

### 1.5 The Breusch–Pagan Notice (S1-43; commit 5)

- **The statistic does not change,** so the module keeps matching the reference results (PANEL_SPEC.md PD7).
- **When the one-sided score has the wrong sign** (A = 1 − Σᵢ(Σₜ eᵢₜ)² / Σ eᵢₜ² > 0, the pooled residuals negatively correlated within units) while σu is estimated above 0, the estimator adds the note `bp_wrong_sign`, and the layer gives a WARNING Notice (W36). With σu estimated at 0 the LM is already 0 with p = 1, and no Notice is given.
- **The test case** is built from the D3g verifier's design (`jamovi_dev\d3g_work\verify\scratch_b6\p3.R`), simulated data written into the test itself: n = 200 units, T = 5, a within part of x with slope 3 and a between part with slope −1, sd(u) = 0.2. The test checks that the statistic equals the formula's value and that the Notice appears; and, on `sim_panel` under random effects, that it does not.
- Files: `R/panelreg_tests.R`, `R/panelreg_fit.R`, `R/panelreg_layer.R`; a new test file.

### 1.6 A term of more than two variables (D5f, 2026-12-08; commit `29c01b7`)

Added in D5f by the owner's decision 6 on D5e (finding F-05; MANUAL_SPEC.md Section 29), under D5a's rules.

- **Finding:** jamovi's Model Builder can make a product of three or more variables, or give a covariate a power of 3 or more. `terms_spec()` rejected any term of more than two variables with `bad_argument`, which no layer maps, so the analysis stopped with only "The model could not be estimated."
- **Change:** a new rejection, `term_too_many` (W39), raised before any other check of the terms (`terms_check_size()` in `R/terms_engine.R`), with the term's label: each variable once, in the order it first appears, its power as a superscript, a covariate under its transformation (`x1 × x2 × f1`, `x1³`, `asinh(x2)² × x1`). The same check covers the inflation equation's terms (through the same engine) and Vary across thresholds (terms) (`R/ordreg_fit.R`, before the model's terms). A malformed term (empty, not text, or missing) is still `bad_argument`. Files: `R/terms_engine.R`, `R/ordreg_fit.R`, `R/terms_layer.R`.
- **Test:** `tests/testthat/test-module-1-5-0.R`, "a term of more than two variables stops with its own message …": the exact message in all eleven analyses' layers, the inflation equation, Vary across thresholds (terms), a cube and a transformed covariate, the estimator's condition class, and a square still running; `tests/testthat/test-terms-engine.R`'s expectation for a three-variable term, which was `bad_argument`, is now `term_too_many` with its data (standing rule 3). A second such expectation, in `tests/testthat/test-ordreg-vary-terms.R` (a three-variable entry in `varyTerms`, which the panel cannot produce), was missed in commit 1 and found by D5f's first full suite (2 failed expectations); it is updated the same way in D5f's commit 4.
- **Manual:** the catalog regenerated (203 codes), the explanation of `term_too_many`, `bad_argument`'s explanation, every analysis chapter's list, Chapter 24's count, and `limits.yaml`'s `two-variable-terms`.
- **Unchanged:** no option, default or analysis version; nothing in `validation/`; every other output (the full suite, MANUAL_SPEC.md Section 29).

## 2. The wording table

Every new or changed user-visible text, old and new. `{}` is jamovi's placeholder, filled as the code shows. "None" means a new text.

| W | Finding | Where | Old | New |
|---|---|---|---|---|
| W1 | S1-06 | `cell_empty` Notice, one factor | No rows used have {f} = {l}, so {term} cannot be estimated. Omitted. | {x} is 0 in every row used with {f} = {l}, so {term} cannot be estimated. Omitted. |
| W2 | S1-06 | `cell_empty`, inflation equation, one factor | Inflation equation: no rows used have {f} = {l}, so {term} cannot be estimated. Omitted. | Inflation equation: {x} is 0 in every row used with {f} = {l}, so {term} cannot be estimated. Omitted. |
| W3 | S1-06 | the omitted coefficient's footnote, `cell_empty` (both kinds of product) | Omitted: no rows used have this combination of levels. | Omitted: this term is 0 in every row used. |
| W4 | S1-06 | `effect_not_identified`, one factor | No rows used have {f} = {l}, so the margins that set rows into that level are not identified. They are left blank. | {x} is 0 in every row used with {f} = {l}, so the margins that set rows into that level are not identified. They are left blank. |
| W5 | S1-17 | Score Test for Zero Inflation, footnote's second sentence | A significant result means that the zeros are not where this model puts them along these predictors. | A small p-value means that the data are hard to reconcile with where this model puts the zeros along these predictors. |
| W6 | S1-17 | Goodness of Fit footnote, middle clause | Value/df well above 1 indicates overdispersion; | Value/df well above 1 is consistent with overdispersion, and also with a misspecified mean or excess zeros; |
| W7 | S1-22 | Link Test footnote, second sentence | A nonzero coefficient on the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. | A small p-value for the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative. |
| W8 | S1-23 | Multinomial logit, Coefficients' base footnote | Each coefficient compares an outcome with {b}: a positive coefficient means that a one-unit increase makes the outcome more likely relative to {b}. Choosing another base outcome changes the coefficients but not the predicted probabilities, the marginal effects or the tests. | Each coefficient compares an outcome with {b}: a positive coefficient means that the predictor, or the factor level against its reference, is associated with a higher probability of the outcome relative to {b}. Choosing another base outcome changes the coefficients and their z tests but not the predicted probabilities, the marginal effects or the tests across outcomes. |
| W9 | S1-23 | Multinomial probit, its last sentence | Choosing another base outcome changes the coefficients but not the predicted probabilities, the marginal effects or the tests. | Choosing another base outcome changes the coefficients and their z tests but not the predicted probabilities, the marginal effects or the tests across outcomes. |
| W10 | S1-31 | Latent-mean table's footnote, with declared terms (unchanged without) | E({y}*) = xb, so these equal the coefficients. | E({y}*) = xb, so each effect is the derivative of xb, which combines the coefficients of every term containing the covariate. |
| W11 | S1-31 | Comparison footnote's second sentence, with declared terms (unchanged without; all three variants) | The latent mean moves one for one with the coefficient; | The latent mean moves one for one with xb; |
| W12 | S1-34 | Linear Regression's weights box | Probability Weights (Robust and Clustered SEs only) | Probability Weights (HC1 or CR1 only) (the owner's, D6b, 2026-12-10: jamovi cut D5a's form, "Probability Weights (HC1 and Clustered SEs only)", to "… SEs o" at the panel's default width; MANUAL_SPEC.md Section 31) |
| W13 | S1-35 | `sw_range` | The normal approximation behind the Shapiro–Wilk p-value is reliable for 4 to 2,000 observations; this model has {n}. | The normal approximation behind the Shapiro–Wilk p-value is most reliable for 4 to 2,000 observations and is stated for up to 5,000; this model has {n}. (the owner's wording, 2026-12-07; D5a's first draft read "Outside 4 to 2,000 observations the normal approximation behind the Shapiro–Wilk p-value is used with caution, though its author states it for up to 5,000; this model has {n}.") |
| W14 | S1-36 | `turning_point_not_monotone`, Ordered Regression | Turning points are not shown in Ordered Regression: the category probabilities do not rise or fall steadily with the linear predictor, so a turning point of the predictor is not a turning point of any probability. | Turning points are not shown in Ordered Regression: every category's probability is level where the linear predictor turns, but a middle category's probability can turn at other values too, and the value is a maximum for some categories and a minimum for others. |
| W15 | S1-37 | Odds Ratios footnote, when a term is in either Vary box (unchanged otherwise) | Odds ratios for a higher category against a lower or equal one, the same at every threshold. Thresholds are not exponentiated. | Odds ratios for a higher category against a lower or equal one, the same at every threshold except for terms in Vary across thresholds. Thresholds are not exponentiated. |
| W16 | S1-39 | Ordered `separation_quasi`, its last sentence (both directions) | Remove {x}, or, if it is a 0/1 indicator, move it to Factors. | Remove {x}, or, if it is a 0/1 indicator whose rows at one of its two values are all in the lowest or all in the highest category, move it to Factors. |
| W17 | S1-40 | Truncated `not_converged`, not unique | The model could not be estimated: its estimates are not unique. This usually means that some predictors nearly predict censoring perfectly, or are nearly collinear. | The model could not be estimated: its estimates are not unique. This usually means that some predictors are nearly collinear, or nearly constant, in the truncated sample. |
| W18 | S1-44 | `no_censored`, second sentence | The standard errors use the maximum likelihood estimate of σ, so they are smaller than OLS's by the factor √((n - k)/n). | The standard errors use the maximum likelihood estimate of σ, so the Model-based standard errors are smaller than the Classical standard errors of ordinary least squares by the factor √((n - k)/n). |
| W19 | S1-44 | `all_exact`, second sentence | as W18 | as W18 |
| W20 | S1-53 | Tests for Combining Outcomes footnote, last clause | the test is that the other outcome's coefficients are all zero. | the test is that the other outcome's slopes are all zero, its intercept left free. |
| W21 | S2-05 | `effect_band_pointwise` | The band is pointwise: where it excludes zero, the effect at that value of {m} differs from zero. It is not a band for the curve as a whole. | The band is pointwise: where it excludes zero, a test at that value of {m} rejects a zero effect at the band's level. It is not a band for the curve as a whole, and points found by scanning the curve overstate the evidence. |
| W22 | S2-33 | First differences' Coefficients footnote, with time effects (unchanged without) | First differences of consecutive observations (time step {s}). The intercept is the average change per time step. | First differences of consecutive observations (time step {s}). With time effects, the intercept is the average change at {t}, the first time with a first difference, and each time effect is the difference in the average change from it. |
| W23 | S3-45 | Panel Model Fit's test footnote | F test of the slopes, using the selected standard errors. / Wald χ² test of the slopes, using the selected standard errors. / Wald χ² test of the covariates' slopes, the unit means excluded (they have the Mundlak test). | With time effects: F test of the slopes, the time effects included, using the selected standard errors. / Wald χ² test of the slopes, the time effects included, using the selected standard errors. / Wald χ² test of the slopes, the time effects included and the unit means excluded (they have the Mundlak test). Without time effects the first two are unchanged, and the third reads: Wald χ² test of the slopes, the unit means excluded (they have the Mundlak test). |
| W24 | S5-01 | `zi_no_zeros`, `dep_not_integer` (two forms) | Uncheck Zero-inflated model. / Uncheck Zero-inflated model to fit Poisson regression, which allows it. / ... which allows them. | Untick Zero-inflated model. / Untick Zero-inflated model to fit Poisson regression, which allows it. / ... which allows them. |
| W25 | S1-02 | Linear and Panel AME footnote `effects` | none | Effects on the expected value of {y}. For a covariate, the average derivative; for a factor level, the average change from the reference level. Delta-method standard errors. |
| W26 | S1-02 | Linear and Panel MEM footnote `effects` | none | Effects on the expected value of {y}. For a covariate, the derivative at the means; for a factor level, the change from the reference level at the means. Delta-method standard errors. |
| W27 | S1-02 | Linear and Panel MEM footnote `at` | none | Evaluated at the means of the covariates and at the proportions of each factor level in the sample. (the other analyses' text) |
| W28 | S1-02 | Linear and Panel Predictive Margins footnote `margins` | none | The average predicted value of {y} with every row set to the given level. |
| W25a | S1-02 | the standard-error note on Linear and Panel AME, MEM and Predictive Margins, and on every analysis's CME table | none | the analysis's own standard-error note, word for word as on its Coefficients table |
| W29 | S1-04 | `moderator_values_ignored`, INFO Notice | The model could not be estimated. (the analysis stopped) | {m} is a factor, so its conditional effects are shown at each of its levels; the values in Moderator values are not used. |
| W30 | S1-32 | Differences Between Conditional Effects, footnote on a difference of exactly 0 | none | The effect of {f} does not depend on {m} in this model, which has no product of the two, so the difference is exactly 0 and is not tested. |
| W31 | S1-41 | Hausman footnote, the within fit failed | The Hausman test is not available: random effects cannot be estimated on these data. {reason} | The Hausman test is not available: fixed effects cannot be estimated on these data. {reason} |
| W32 | S1-41 | Hausman footnote, the computation failed | as W31's old | The Hausman test is not available: its statistic could not be computed on these data. {reason} |
| W33 | S1-42 | `het_rank`, footnote | The test is not available: the model with σ varying with the predictors could not be estimated. The results above are unaffected. | The test is not available: the robust variance of the {q} coefficients that let σ vary has rank {r}, so their Wald test cannot be formed. The results above are unaffected. |
| W34 | S4-20 | `factor_square`, rejection | The model could not be estimated. | {f} is a factor, so it has no square or higher power: a power above 1 applies to covariates only. Set its power to 1. |
| W35 | Section 10.7 | the zero-SE footnote | none | The standard error is zero to numerical precision, so the test and its p-value are not shown. |
| W36 | S1-43 | `bp_wrong_sign`, WARNING Notice | none | The residuals of the pooled regression are negatively correlated within units, so the Breusch–Pagan test's evidence does not point toward unit effects, and its one-sided p-value does not apply here. |
| W37 | Section 10.5 (found by the test) | Interval Regression's third R usage line | intreg(data, boundsMode = "brackets", bracketCode = "contrib_band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE, covs = c("x1", "x2"), factors = "f1") | intreg(transform(data, contrib_band = ifelse(is.na(contrib_lo), 1, findInterval(contrib_lo, c(0, 3, 6, 10, 15)) + 1)), boundsMode = "brackets", bracketCode = "contrib_band", cutPoints = "0, 3, 6, 10, 15", bracketLowOpen = TRUE, covs = c("x1", "x2"), factors = "f1") |
| W38 | Section 10.5 | Binary Regression's first R usage line | binreg(data, dep = "ybin", covs = c("x1", "x2"), factors = "f1") | binreg(data, dep = "ybin", eventLevel = NULL, covs = c("x1", "x2"), factors = "f1") |
| W39 | D5e F-05 (D5f) | `term_too_many`, rejection | The model could not be estimated. | {term} is a product of more than two variables, but a term holds at most two: a product of two variables, or a covariate's square. Remove the term from the model. |
| W40 | D6b (the owner, 2026-12-10) | the weights box of Binary, Ordered, Multinomial, Fractional, Poisson, Negative Binomial, Tobit, Truncated and Interval Regression | Probability Weights (Robust and Clustered SEs only) (jamovi showed "Probability Weights (Robust and Clustered SE", its last letter cut, at the panel's default width) | Probability Weights (Robust/Clustered only) (the owner's second choice in D6b, 2026-12-10: the first, "Probability Weights (Robust or Clustered only)", was still cut, since jamovi 2.7.41 draws the panel over a label that runs past about 255 px) |
| W41 | D6b (the owner, 2026-12-10) | Panel Regression's weights box | Probability Weights (Pooled OLS, Fixed effects and First differences only) (jamovi showed "Probability Weights (Pooled OLS, Fixed effects", its last letter cut, at the panel's default width) | Probability Weights (Pooled, FE or FD only) (the owner's second choice in D6b, 2026-12-10: the first, "Probability Weights (Pooled OLS, FE or FD only)", was still cut, as W40's) |

`{y}` in W25, W26 and W28 is the outcome as the model uses it: `ln(y)` or `asinh(y)` under an outcome transformation, as the analysis's plots already label it.

## 3. The zero-SE guard: investigation

### 3.1 Where a numerically zero standard error can arise

A standard error enters a table either from an estimator's own variance matrix (coefficients, thresholds, tests) or from the delta method, V(g) = J V Jᵀ, in three functions shared by every analysis: `te_delta()` (`R/terms_effects.R`: conditional effects, differences, effects through the term engine), `binreg_delta_table()` (`R/binreg_margins.R`: z inference, used by Binary, Fractional, Ordered, Multinomial, the count and Tobit family, and Panel under random effects) and `ols_delta_table()` (`R/ols_fit.R`: t inference, Linear and Panel Regression). The cases found:

1. **A margin with zero variance computed with rounding error.** Panel Regression under fixed effects, a factor omitted as time-invariant: its reference level's predictive margin is the outcome's mean, a fixed quantity under the model, so its variance is 0; the computed SE is 1.2e−8 and z 1.3e9. Item 1.4's first part removes this case at its source.
2. **A difference of exactly 0:** J = 0, so SE = 0 and the statistic is 0/0, already blank (S1-32 adds its footnote).
3. **An exact fit:** handled by N1's rule (`exact_fit`: SEs, tests and intervals blank).
4. **A coefficient:** a column with no variation is removed by the rank checks, so a coefficient's SE is not numerically zero unless the fit is exact (case 3).

### 3.2 The rule

The variance J V Jᵀ of a row is a sum of products. Computed in floating point, its rounding error is bounded by about p ε (Σᵢ |Jᵢ| σᵢ)², with σᵢ = √Vᵢᵢ, p the number of parameters and ε the machine epsilon, since |Vᵢⱼ| ≤ σᵢσⱼ. A variance no larger than that bound is not distinguishable from 0: **the standard error is zero to numerical precision when J V Jᵀ ≤ p ε (|J| σ)²**, with |J| σ > 0. It is a property of the computation, needs no tolerance chosen from data, and is invariant to rescaling a predictor. Rows with J = 0 (case 2) are left as they are.

When the rule holds, the row's statistic and p-value are set to `NA` (blank in the table), its estimate, SE and interval are kept, and the layer adds W35 on the SE cell.

### 3.3 The proof that it meets the constraint

The rule holds when SE / (|J| σ) ≤ √(p ε), about 1.5e−7 for p = 100. Over the typical runs of every analysis with every effects table on (`jamovi_dev\d5a_work\scratch\zse1.R`, 250 rows: Linear with and without terms, Binary, Ordered, Multinomial, Fractional, Poisson, zero-inflated Negative Binomial, Tobit, and Panel under all four estimators, with and without time effects), the smallest ratio other than the defect's 6.3e−9 is 0.057, six orders of magnitude above the bound. The constraint is proved by the outputs: the full suite (every existing expectation, the reference comparisons included) passes unchanged except in the cases the guard is for, and Part 3's invariance comparison finds no blanked statistic outside them (Section 6).

## 4. The manual

Every commit regenerates the messages catalog (`manual/messages/generate_catalog.R`), writes the explanation of each new code in `manual/messages/explanations.yaml` and lists it in the chapters of every analysis that can raise it, changes the text MANUAL_SPEC.md Section 24.4's "Manual" column names, and renders; `options_map.R --check` and every check chunk pass (MANUAL_SPEC.md Section 8's rule). The texts by item:

- **S1-02:** `ame_notes` of Chapters 4 and 14; `se-common`; Chapter 3's footnote sentence.
- **S1-04:** `cme`; `bad_argument` and `cme_value_unreadable`; the new `moderator_values_ignored`.
- **S1-06:** `cell_empty`'s explanation and its shown wording.
- **S1-07:** Chapter 6, two sentences.
- **S1-17:** Chapter 9's Goodness of Fit; `ziscore_test`.
- **S1-22:** Chapters 5 and 18.
- **S1-23:** Chapter 7's Coefficients.
- **S1-31:** `lim-me-xb`.
- **S1-32:** `cme_note` of Chapters 4 and 14; `lim-cme-scale`.
- **S1-34:** Chapter 3 and Chapter 4's weights label; the label in `shots.yaml`'s text (captions and alt text) where it is quoted.
- **S1-35:** Chapter 18; `sw_range`.
- **S1-36:** `turning_point_not_monotone`; Chapters 6 and 16.
- **S1-37:** Chapter 6.
- **S1-39:** `separation_quasi`.
- **S1-40:** `not_converged`.
- **S1-41:** `aux_error`.
- **S1-42:** `het_fit_failed`; the new `het_rank`.
- **S1-43:** Chapter 14's bullet, replaced by the Notice's description; the new `bp_wrong_sign`.
- **S1-44:** `no_censored`, `all_exact`.
- **S1-53:** Chapter 7's Tests.
- **The wording points, the guard and the predictive margins:** `effect_band_pointwise` and Chapter 19; Chapter 14's first-differences and Model Fit sentences; `zi_no_zeros` and `dep_not_integer`; the new `factor_square` and `bad_argument`; Chapter 14's predictive margins; Chapter 17's footnotes (W35).

A screenshot whose image shows a changed text goes on MANUAL_SPEC.md Section 15's list for the 1.5.0 retake.

## 5. NEWS items, drafted for D6

Not written to NEWS.md here (D6 writes the 1.5.0 entry).

- Binary Regression's first R usage example now sets `eventLevel = NULL`; it stopped with a missing argument. A new test runs every usage example of every analysis on its bundled data.
- Panel Regression: under fixed effects, a factor that does not vary within units is now shown as omitted at every level of Predictive Margins, its reference level included; its reference level showed a margin with a standard error of about 1e-8.
- A standard error that is zero to numerical precision in a marginal-effects, margins or conditional-effects table now leaves its test and p-value blank, with a footnote.
- Panel Regression: a Notice when the pooled residuals are negatively correlated within units, where the Breusch–Pagan test's one-sided p-value does not apply. The statistic is unchanged.
- Linear and Panel Regression's marginal-effects and margins tables now have the footnotes the other analyses' have, and every Conditional Marginal Effects table names its standard errors.
- Conditional marginal effects: values typed in Moderator values for a factor moderator are ignored with a Notice; the analysis stopped.
- Ordered Regression: the Test of the Proportional Odds Constraints is shown when only Vary across thresholds (terms) is in use.
- Differences between conditional effects that are exactly 0 (no product of the two variables) have a footnote saying why they are not tested.
- The Hausman test's footnote names the step that failed; the heteroskedasticity test of the Tobit family has its own footnote for a variance of less than full rank; a factor with a power above 1 in the Model Builder stops with its own message.
- A term of more than two variables, such as a product of three variables or a covariate given a power of 3 in the Model Builder, now stops with a message that names the term; the analysis stopped with "The model could not be estimated." (D5f)
- Binary Regression's McFadden R² is exactly 0 for a model with no slopes.
- Reworded messages and footnotes, listed in MODULE_1_5_0_SPEC.md Section 2, and Linear Regression's weights box relabeled "Probability Weights (HC1 and Clustered SEs only)".

## 6. Results

Filled in at the end of D5a (2026-12-07); MANUAL_SPEC.md Section 25 has the same record.

- **The commits:** `ce84d9a` (1), `cdad824` (2), `a6be9f6` (3), `8cae921` (4), `78fb438` (5), and `5e1005e` (6, the owner's W13), on `dev-1.5`.
- **The owner's approval** (2026-12-07, on D5a's report): W1 to W38 and the report's choices 1 to 20 accepted, with W13 replaced by the owner's wording (Section 2), applied in `5e1005e` with its test, explanation and catalog; the records committed as "D5a: records"; then the push.
- **Found on the way:** Interval Regression's bracket usage line (W37), by the new test; Chapter 24's check chunk, which counted the catalog's codes (198, now 202); the catalog generator's YAML reader; and group 4's footnote on Ordered Regression's thresholds, whose z is blank by design, fixed in group 5 (the helper acts only on the tables the delta method builds).
- **The zero-SE guard:** as Section 3 proposes. No existing expectation changed: the targeted run of group 4 (77 files, 1,190 tests, 70,900 expectations) and the full suite pass, and Part 3's comparisons find no zero-SE footnote on their grids.
- **Invariance:** the estimators' values `identical()` to `f3c8c0f`'s in all 112 cases of 74c's grid that fit; the layer's 302 differences over 41 runs all in the expected classes (MANUAL_SPEC.md Section 25.2).
- **The full suite:** 1,837 tests, 116,522 expectations, 0 failed, 0 errors, 0 warnings, the 8 known skips.
- **Untested here:** the item files changed under standing rule 3 (`uitest/`; no jamovi in this phase): the gate's UI suite runs them. Truncated Regression's not-unique message (W17) is reached by no test: the verifier could not reproduce its condition.
