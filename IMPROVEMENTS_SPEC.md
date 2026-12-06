# IMPROVEMENTS_SPEC.md: output variables, plotted values as data, image sizing and the runner (version 1.4.0)

Version 1.4.0 improves how the `raidermetrics` module delivers results. It adds no analysis and changes no estimate:
1. **Output variables:** predicted values, residuals and predicted probabilities saved to the spreadsheet, each value in its own row;
2. **"Open plotted values as data":** an Action button beside each table of plotted values, which opens the plot's values as a new data set;
3. **Plot sizing with `setSize2`:** a resized plot scales its panels and keeps its legend strip;
4. **The runner hardening** that release step 3 of 1.3.0 deferred (the owner's L6);
5. **A fix:** the counts plot's empty `clearWith` (1.2.0 to 1.3.0), with an audit of every image.

There is no plan file: the owner's decisions on U0 (Section 2.1) and this specification, once approved at Stop 1, are 1.4.0's plan (CLAUDE.md, "Version 1.4.0").

**Status: released on 2026-12-05 as version 1.4.0 (`release-1.4.0`): the gate passed in one run on 2026-12-04 and 05 (Section 22.1), and release step 3 followed (Section 22.2).** **The phases:** written in U1 on 2026-12-01 (`634d8be`); Stop 1 passed on 2026-12-01. The owner approved it with D-1 to D-15 as recommended, except D-4, which gains a Stata reference in U3, and with one invariance run in U3 (Section 16.3, the settlements verbatim; Sections 10 and 12 amended accordingly). Branch `dev-1.4`, from `main` at `f8b462b` (`release-1.3.0`), with the setup (`4b40abd`), U0's CLAUDE.md note (`c1ab4b9`) and U1 (`634d8be`), pushed on 2026-12-01. 1.4.0's phases are U0 to U8 (Section 12). U2 built the runner (Section 8.6); the owner settled its four points on 2026-12-02 (Section 16.4). U3 added the positions to every estimator, pipeline 100 and the invariance proof on 2026-12-02 (`170392b`; Section 17), with the owner's row ii-6 (Section 3.5). U4 built the jamovi layer on 2026-12-02 and 03 (Section 18); it stopped before its full suite and commit with four points for the owner, which the owner settled on 2026-12-03, and was then committed after the full suite (Section 18.6). U5 wrote the seven remaining items and ran every item file in both series on 2026-12-03 and 04 (Section 19). It stopped once for a runner fix, which the owner approved, and once for a session change; every file then passed in both series. U6, hardening, reviewed the loose ends, the auxiliary paths, the expected differences, the decisions and the release-facing text, drafted the gate's instructions and ran the full suite on 2026-12-04 (Section 20); no finding needed Stop 2. U7, release step 1, set the version to 1.4.0, added the rejection test, applied P1 to P9, checked the build, ran the full suite and fixed the gate's instructions on 2026-12-04 (Section 21). The owner approved its text the same day, and U7b made two corrections to shipped text and pushed both commits (Section 21.9). U8's gate ran from a fresh clone of U7b's commit and passed (Section 22.1), and release step 3 recorded it, fast-forwarded `main` and tagged `release-1.4.0` (Section 22.2). U0 to U8 are done.

**Sources.**
- **The code** at `c1ab4b9`, whose `R/`, `jamovi/`, `tests/`, `uitest/` and `validation/` equal `release-1.3.0`'s (the two 1.4.0 commits changed only CLAUDE.md). Every `file:line` here is to that commit.
- **The U0 report,** `jamovi_dev\reports\2026-12-01_2033_U0.md` (cited as "U0, 3.1", "U0, Part 5" and so on), its drafts (`jamovi_dev\u0_work\notes\`) and its probe records (`jamovi_dev\u0_work\p5\`).
- **The specifications 1.4.0 builds on:** DIAGNOSTICS_SPEC.md (1.2.0's plots and plotted-values tables; Section 5.4, the counts plot; V6-F1 and V7-F1), INTERACTIONS_SPEC.md (the term engine; Section 9.6, why pipelines 74 and 74b are not rerun), EXTENSIONS_SPEC.md (1.3.0, the outputs 1.4.0 keeps), and COUNT_SPEC.md, TOBIT_SPEC.md and PANEL_SPEC.md for the quantities the new columns hold.
- **Read-only checks in U1,** in `%USERPROFILE%\Desktop\jamovi_dev\u1_work\`, outside the repository; none writes to it:
  - `images.R`, `anchors.R` and `audit.R`: every image, table and `clearWith` anchor of the eleven `.r.yaml` files, and the audit of Section 9;
  - `assource.R`: how jmvcore 2.7.35 writes syntax-mode arguments;
  - `fitnames.R`: each estimator's return value on its bundled data (names, per-row values, whether a sample is embedded);
  - `probe_checks.R`: three statements checked on jmvcore 2.7.35 with U0's probe module (`u0_work\rmprobe`, loaded with `pkgload::load_all()`).

**Marking.** Every behavior relied on is marked **[verified: source]** (read in the code), **[verified: test]** (run in U0 or U1), **[verified: docs]** or **[inferred]**. "U0 Part 5" probes were run in jamovi 2.7.41 and 28.14; "U1" checks in R 4.5.3 with jmvcore 2.7.35.

---

## 1. Status and scope

### 1.1 The items

| Item | Analyses | What it adds | Section |
|---|---|---|---|
| 1 | All eleven | Output variables: one or two columns per analysis (ordered and multinomial: one per category), panel for pooled, fixed effects and random effects only | 5 |
| 2 | All eleven | An Action button beside each of the 22 tables of plotted values (margins and effect plots) | 6 |
| 3 | All eleven | `setSize2` for the images 1.2.0 sizes in `.init()`: panels scale, the legend strip stays | 7 |
| 4 | None | Vector image mode: **not in 1.4.0** (decision 4) | 1.2 |
| 5 | The UI runner | The unrequested-change check (C) and the arrow's blur (A); the column, new-window and resize checks the new items need | 8 |
| Fix | Poisson, Negative Binomial Regression | The counts plot's `clearWith`, and an audit of all 27 images | 9 |

### 1.2 What 1.4.0 does not do

- **No vector images** (decision 4). No `mode: vector`, no `setMode()`, and no SVG branch in the runner.
- **No Output for Panel Regression's between (BE) and first-difference (FD) estimators** (decision 1): BE has one residual per unit and FD one per pair, not one per row (U0, 3.1).
- **None of U0's "Later" columns** (U0, 3.1): standardized residuals and leverage (Linear), the linear predictor (Fractional, Binary, Ordered), $\Pr(y = 0)$ and $\Pr(y = k)$ (count), the probability of an excess zero (zero-inflated), the margins' expectations $E(y)$ and $E(y \mid a < y < b)$ (Tobit family), and the fixed-effects unit effects (Panel).
- **No speed work** (the size test and the fit cache stay last in the owner's order; CLAUDE.md, "Version 1.3.0", "The order of the work after 1.3.0"). The plotted-values table stays as slow as it is (V6-F1); the Action is the fast route beside it.
- **No R9 or R10,** no upstream reports, and no dataset tags.
- **Nothing that needs a jamovi newer than 2.7.41:** no Text or Svg element, no `openExternal` (28.4), no `export` (28.7), no Color option.

---

## 2. Decisions

### 2.1 The owner's decisions on U0 (2026-12-01)

The owner approved U0's recommendations as written and settled the counts-plot defect, on 2026-12-01. The table is recorded verbatim; Section 2.2 gives U0's evidence for each row.

| # | Decision | Settled |
|---|---|---|
| 1 | Output variables | **(a):** U0 Section 3.1's first set in all 11 analyses: ordered and multinomial with one column per category (`initInRun`), panel limited to pooled, FE and RE. **The mechanism:** every estimator returns the data positions of its final sample (from `keep`, through every `prep_subset()` and panel's sort), and the layer writes `rownames(self$data)[positions]`. A test checks, for every analysis and every drop path, that the positions number n, and that n plus every Notice's dropped count is the number of rows of `self$data`. `clearWith` is the `*fit` anchor. Titles: varTitle "<Quantity> (<dep>)", with a varDescription naming the analysis. **The owner's exception to standing rule 10:** Output options are not R arguments (jamovi's compiler leaves them out), so R users get the values from the estimator's fit, and the README says so |
| 2 | Open plotted values | **(a), beside the table,** for the 22 margins and effect plots. The data set is the image state's rows (U0 Section 3.2), titled "Plotted values: <plot>, <analysis>". **A guard for plain R:** the Action performs only inside jamovi; in plain R it is skipped with a Notice, so the syntax jamovi shows after a click (`openData = TRUE`) still runs in R |
| 3 | `setSize2` | **(a):** in `.init()`, with M = the panels and B = the legend strip, the default sizes unchanged. CLAUDE.md's rule that images are sized in `.init()` stands. The five-panel guess for a numeric outcome stays (the owner, 2026-11-24) |
| 4 | Vector mode | **(a): none in 1.4.0.** No SVG branch in the runner |
| 5 | Runner hardening | **C + A:** the runner's own check fails any step whose panel sends a change the runner did not make ("unrequested option change from the panel: …"), setting aside whole-option messages; and the runner moves focus off the arrow after each move (`arrow.blur()`) |
| 6 | Invariance rule | With every new option off, every test, pipeline, syntax round trip and UI check is byte-identical to 1.3.0, except: **(i)** each analysis's R function gains one argument per Action (default `FALSE`); **(ii)** the estimators' return values gain a positions field; **(iii)** the counts plot redraws on a model change (decision 10). Every other difference stops the work |
| 7 | The gate | **1.2.1's form:** setup, `test_local()`, the stall check, and the full UI suite in both series, with no pipeline reruns. The estimators' invariance is proved inside the estimator phase: the scripts that call the module's estimators are rerun into a scratch folder and compared byte for byte (standing rule 8). Lanes stay available if any pipeline must run |
| 8 | Phases | U0's row 8: U1 the specification; U2 the runner (C + A, the column check and the new-window check); U3 the estimators' positions, their tests and the invariance proof; U4 the jamovi layer (Outputs, the 22 Actions with the R guard, `setSize2`, the counts-plot fix, the README); U5 the click-through items; U6 hardening (Stop 2 only if something new appears); U7 release step 1; U8 the gate and release |
| 9 | New UI items | U0's row 9: 11 Output items, 11 Action items, 3 `setSize2` items and 2 counts-plot items, about 37 min per series |
| 10 | **The counts-plot defect** (1.2.0 to 1.3.0) | **Fixed in 1.4.0, not in a 1.3.1 patch.** No one has received the module, and the owner will not distribute it until it is complete. The fix: `clearWith: *fit` for `countsPlot` in poissonreg and nbreg. **Widened:** audit every one of the 27 images' `clearWith` against what its state is computed from (its table's `clearWith` where it has one), and add a headless test that each image's `clearWith` covers its table's. Any other gap found is listed for the owner, not fixed silently. A NEWS entry states the fix and the versions affected |

### 2.2 U0's evidence, by decision

| # | U0 evidence |
|---|---|
| 1 | U0, 3.1 (the row bookkeeping, the table of per-row values, the ambiguous mappings, the mechanism); Part 4, row 1; Part 5, "Output" (each value in its own row; rows 3, 4 and 7 empty; update on an option change, the filter, the untick); Part 2, "Outside jamovi" (Output options are not arguments) |
| 2 | U0, 3.2 (22 plotted-values tables, the state's `rows`); Part 4, row 2; Part 5, "Action" (0.06 to 0.14 s in R, the window in 0.34 to 0.65 s, against 224 s for the 2,500-row table); Part 2, "Outside jamovi" (`openData = TRUE` fails the analysis in plain R) |
| 3 | U0, 3.3 (the layout's fixed legend strip, `plot_image_size()`); Part 4, row 3; Part 5, "setSize2" (honored in both series; a resize keeps B; R draws at M + B) |
| 4 | U0, 3.4; Part 4, row 4; Part 5, "Vector" (2.7.41 ignores it; 28.14's SVG 24 times the PNG at 2,000 rug marks) |
| 5 | U0, 3.5 (designs A, B and C); Part 4, row 5; Part 5, "Moves" (120 trials, 0 second moves; A costs nothing measurable, B about 0.85 s per move) |
| 6 | U0, Part 4, row 6 |
| 7 | U0, Part 4, row 7 |
| 8 | U0, Part 4, row 8 |
| 9 | U0, Part 4, row 9 |
| 10 | U0, DECISION NEEDED 1 (the probe: the plot byte-identical after x2 was removed while the table changed); `jamovi/poissonreg.r.yaml:725`, `jamovi/nbreg.r.yaml:785`; `R/poissonreg.h.R:1573`, `R/nbreg.h.R:1657` |

### 2.3 What the decisions leave open

The specification had to choose some things the decisions do not settle. Each is in Section 16.1 as DECISION NEEDED, with a recommendation. The body of this specification is written to the recommendations, and changes if the owner decides otherwise.

---

## 3. The invariance rule and its exceptions

### 3.1 The rule

**With every new option off, every test, pipeline, syntax round trip and UI check is byte-identical to 1.3.0, except where (i), (ii) or (iii) applies** (decision 6; CLAUDE.md, standing rule 8). "Every new option off" means: every Output option unticked (an `OptionOutput` cannot default to ticked: jmvcore's `OptionOutput` takes no default [verified: source, jmvcore 2.7.35]), and every Action at `FALSE`. Every file saved under 1.0.0 to 1.3.0 and every headless call that does not set the new options meets it.

The exceptions:
- **(i)** each analysis's R function gains one argument per Action (default `FALSE`): `mpOpen` and `epOpen` (Section 6.1);
- **(ii)** the estimators' return values gain a positions field, `positions` (Section 5.5);
- **(iii)** the counts plot redraws on a model change (Section 9.1).

**Two differences the three exceptions do not cover** were found while enumerating, and go to the owner (Section 16.1): `setSize2` changes the R property `image$height` of the images with a legend strip (D-2, Section 3.6), and Panel Regression's estimator must return per-row values it does not return today (D-3, Section 3.3). Until the owner decides, both are listed here as expected differences.

### 3.2 (i) The Action arguments

**What changes:** `jamovi/*.a.yaml` gain two `Action` options each, and the generated headers gain `mpOpen = FALSE, epOpen = FALSE` in `<analysis>Options$initialize()` and in the analysis function, with two `OptionAction$new()` calls [verified: source, the compiler's `header.template` lines 7-14 and 193-203, which write `= FALSE` for an Action without a default].

**What jamovi's syntax would show.** The compiler writes `jmvcore::OptionAction$new("<name>", <name>, action="open")` with no `default=` [verified: source, `compiler.js:209-244`, and U0's `rmprobe` header], and `Analysis$.sourcifyOption()` writes every option whose value is not `identical()` to its default [verified: source, jmvcore 2.7.35]. So, left alone, **every analysis's syntax would gain `mpOpen = FALSE, epOpen = FALSE`, whether or not the button was ever clicked** [verified: test, U1 `probe_checks.R`: `rmprobe::probe(…, openData = FALSE)` with the option never set; U0 Part 5 saw the same line in 28.14].

**This specification leaves the Action out of the syntax when it is `FALSE`** (D-1, recommended): `tl_sourcify()` (`R/terms_layer.R:112`), which all eleven analyses already call from their `.sourcifyOption()` overrides [verified: source, `grep` of `R/*.b.R`: 11 overrides], returns `""` for `mpOpen` and `epOpen` when `FALSE`, as it does for the default `modelTerms`. Right after a click the value is `TRUE` and the syntax shows `mpOpen = TRUE`, which runs in R through the guard (Section 6.4).

### 3.3 (ii) The positions field

Every estimator returns `positions`, the row numbers in the `data` it was given of the rows its final sample holds, in the order of its per-row values (Section 5.5). It is carried by `prep_sample()` (a new field `rows` of its value) and `prep_subset()`, and returned at the top level of each `*_fit()` value.

**Where it reaches no comparison** [verified: source]:
- `terms_design()` and `prep_design()` copy named fields of the sample (`R/terms_engine.R`, `terms_design()`'s `list(y, X, col_keys, terms, g, w, n, n_dropped, …)`; `R/ols_design.R:280-284`), so the sample's new field never reaches their values, and `tests/testthat/test-terms-engine.R:42-44, 62-64` and `test-terms-invariance.R`, which compare them with `identical()`, are unchanged. (U0's Part 4 row 6 expected these tests to need handling; with the field on the sample, not the design, they do not.)
- No estimator embeds its sample in its value [verified: test, U1 `fitnames.R`: no element of any `*_fit()` value is a list holding `xcov` and `xfac`].

**D-3: Panel Regression's per-row values.** `panelreg_fit()` returns nothing per row today [verified: test, `fitnames.R`]; FE's linear prediction and unit effects are local to `panelreg_within()` (`R/panelreg_estimators.R:56-57`). Decision 1's panel columns need the estimator to return them (hard rule 6), so its value gains `fitted` and `residuals` beside `positions` for pooled, FE and RE (Section 5.4). That is wider than (ii)'s "a positions field"; D-3 asks the owner to widen (ii) to it.

### 3.4 (iii) The counts plot

`countsPlot`'s `clearWith` becomes `*fit` in `jamovi/poissonreg.r.yaml` and `jamovi/nbreg.r.yaml` (Section 9.1). With no option changed after the plot is drawn, the plot is the same; after a change to an option of `*fit`, it is computed again.

### 3.5 The expected differences, enumerated before any code

Built in U1 from the code, the 176 test files, the validation scripts that load the package, the eleven UI item files, the 28 legacy files and the generated headers. **Everything not listed here must stay byte-identical. An unlisted difference stops the work.** The lists assume the recommendations of Section 16.1; where a recommendation changes the list, the row says so.

**(i), the Action arguments:**

| # | Output | How it changes |
|---|---|---|
| i-1 | `R/<analysis>.h.R`, all eleven | `mpOpen = FALSE, epOpen = FALSE` in `<analysis>Options$initialize()` and in `<analysis>()`, two `OptionAction$new()` calls, two `@param` lines. (The headers change also for the new Output options and Output elements, which are new options, not exceptions: Section 5) |
| i-2 | jamovi's syntax, every analysis | **None** under D-1. Without D-1, every syntax line gains `mpOpen = FALSE,\n    epOpen = FALSE`, and the rows i-3 and i-4 apply |
| i-3 | The whole-syntax literals (without D-1 only) | 11 `expect_identical()` of a whole syntax string against a literal fail: `test-countreg-zi-headless.R:624`, `test-fracreg-headless.R:469`, `test-limreg-headless.R:367, 378`, `test-limreg-interval-headless.R:720, 725, 735, 742`, `test-panelreg-headless.R:404, 410, 419` [verified: source]. `test-terms-headless.R:284` compares two syntaxes of this tree, both of which would gain the line, so it would still pass |
| i-4 | `test-legacy-1-1.R`, `test-legacy-1-2.R` (without D-1 only) | **Fail**: they run the current syntax of every 1.0.0 to 1.2.0 setting in `release-1.1.0`'s and `release-1.2.1`'s own packages (`syntax_user_run()`), whose functions have no `mpOpen` argument ("unused argument") [verified: source, lines 38-45 and 40-48] |
| i-5 | `test-syntax-roundtrip.R`, `test-invariance-1-2.R` | **None**: the round trip's expectations do not compare the syntax text with a stored string (only `^raidermetrics::[a-z]+\\(` and option names); `test-invariance-1-2.R`'s defaults come from a fixed list of 1.2.0's options (`inv_new`, lines 16-19), which the Actions are not in [verified: source]. New round-trip cases are added (Section 11.3) |
| i-6 | The UI items' syntax checks | **None**: every `syntax` check is `contains:` (`uitest/run.mjs:294-299`), and `syntax_run` runs the shown call with `uitest/run_syntax.R` against this tree's package [verified: source] |

**(ii), the positions field:**

| # | Output | How it changes |
|---|---|---|
| ii-1 | `validation/74c_compare_results.R` | Each case that fits (112 of its 115 at 1.3.0's gate; 3 are rejected in both trees) gains one leaf `<names> positions` (with D-3, `<names> positions fitted residuals` in its panel pooled, FE and RE cases), classed "outside" (lines 247-248), so RESULT fails. D-5 settles how 74c treats it (recommended: 74c sets the new elements aside by name, after checking their length) |
| ii-2 | `validation/74_capture_design.R`, `74b_compare_design.R` | Not rerun by any gate or by U3 (INTERACTIONS_SPEC.md Section 9.6; EXTENSIONS_SPEC.md Section 11's note). A rerun would find every key new: the key hashes `prep_design()`'s inputs, and the sample is one of them. Recorded; no action. Their tracer patterns must still find exactly one step each (EXTENSIONS_SPEC.md Section 7.6's standing check), which U3 runs |
| ii-3 | Tests | **None** [verified: source]. No test compares a whole estimator value across trees. Five tests compare two values from this tree with `identical()` (`test-countreg-zi-infl-terms.R:354`, `test-countreg-zi-misc.R:128`, `test-diag-auxfit.R:45, 71, 127, 157`), each on the same sample, so both sides gain the same positions **[inferred; U3's targeted runs confirm]**. `test-diag-limreg.R:294` and `test-diag-panel.R:60` compare test results, not fits. *Note (U3, 2026-12-02):* "None" was wrong for four tests, which compare a whole value, or its names, with values recorded earlier; U3's suite found them, and the owner added row ii-6 |
| ii-4 | Every validation script that calls an estimator (Section 10.2) | **None**: none serializes a fit; each writes values it extracts [verified: source, `grep` of `saveRDS` and the writes in the 21 scripts]. Each is rerun in U3 and compared byte for byte, in its existing comparison class |
| ii-5 | `uitest/expected.R` | **None**: it evaluates numeric sources on the estimators' values; no source reads a whole value [verified: source] |
| ii-6 | Four tests that compare a whole value, or its names, with values recorded earlier (added by the owner in U3, 2026-12-02, option (a)) | `test-terms-transform.R:553` and `test-ols-terms.R:65` compare `names(ols_fit(...))` with a literal list, which gains `"positions"`. `test-mnreg-ondemand.R:37` and `test-ordreg-gen-parity.R:156-157` compare each `mnreg_fit()` and `ordreg_fit()` value with the M3p and O3 code's stored fits (`fixtures/mnreg_m3p_fits.hex`, `ordreg_o3_fits.hex`, unchanged): `positions` is set aside by name after a check of its length against the fit's n, as 74c does under D-5, and every other element is compared as before. U3's first full suite failed in exactly these four tests, 61 expectations, each naming only `positions` |

**(iii), the counts plot:**

| # | Output | How it changes |
|---|---|---|
| iii-1 | `R/poissonreg.h.R:1573`, `R/nbreg.h.R:1657` | `clearWith=NULL` becomes the `*fit` list (with the version and the new options, part of the regenerated headers) |
| iii-2 | Tests | **None.** `test-diag-headless-2.R:75-122` asserts that no display option is in any item's `clearWith` and no statistic option in a 1.2.0 item's; `*fit` holds neither [verified: source]. `test-plot-flags-clearwith.R` reads only the margins and effect images [verified: source] |
| iii-3 | UI items | **None.** Every counts-plot check (poissonreg V2, V3, V7, V8; nbreg's four, `uitest/clickthrough_nbreg.yaml:1218-1276`) draws the plot on a freshly set-up analysis and changes no option of `*fit` after it **[inferred from the item text]** |
| iii-4 | Legacy files | **None**: reopening a file changes no option, so a stored state is kept as before **[inferred]** |

**D-2, `setSize2`** (not covered by (i) to (iii); Section 3.6):

| # | Output | How it changes |
|---|---|---|
| s-1 | `tests/testthat/test-diag-headless-2.R:298-323`, the helper `h()` (line 301) | It reads `a$results[[item]]$height`. jmvcore 2.7.35's `height` returns `private$.height`, which `setSize2()` sets to M, not M + B [verified: source]. Seven expectations are of images with a legend strip and would read 400: lines 305 (468), 307 (450), 310 (450), 311 (468), 314 (432), 320 (450), 322 (432). The test reads `a$results[[item]]$size$height` instead, the size R draws at and jamovi receives, whose values are unchanged. Lines 284, 291-292, 295 and 318-319 (no strip) are unchanged |
| s-2 | The images' protobuf | For the images with a strip, `heightM` and `heightB` become the panels and the strip instead of the whole height and 0 (`Image$asProtoBuf()` [verified: source]). `width` and `height` sent are unchanged. No test or UI check reads `heightM` or `heightB` [verified: source] |

**Panel's per-row values (D-3):** `panelreg_fit()`'s value gains `fitted` and `residuals` (pooled, FE, RE); reaches only 74c (row ii-1).

**Other expected changes, not exceptions** (release work and new options):
- `jamovi/*.a.yaml` (the new options; every analysis's `version: '1.4.0'`, Section 4), `jamovi/*.r.yaml` (the Output elements; the counts plot), `jamovi/*.u.yaml` (the Save section and the buttons), `jamovi/0000.yaml`, `DESCRIPTION`, `NEWS.md`, `README.md`;
- the eleven `R/*.h.R` (regenerated, never hand-edited);
- the edge matrix's new group and fixture (Section 11.2), new test files and new UI items: additions, not changes.

*Note (U6, 2026-12-04):* every row above is marked seen or not seen, with where, in Section 20.2; no difference outside this list was seen in U3 to U5.

### 3.6 What stays byte-identical, and why

| Output | Why no exception reaches it |
|---|---|
| Every existing test, apart from Section 3.5's rows | Read for each kind of comparison: whole syntax strings (only under D-1's alternative), whole estimator values (same sample both sides), image sizes (D-2), result-item walks (`test-diag-headless-2.R:91`, `test-invariance-1-2.R:71`, `test-legacy-1-1.R:60`, `test-legacy-1-2.R:63`: the new Output elements carry `*fit` lists without display options, and the legacy walks collect only Tables) [verified: source] |
| The edge matrices' fixtures | They record each cell's outcome, code, notes and the 1.2.0 images' visibility and state (`helper-edge-matrix.R:1674-1680`), not sizes or fits; new options are off in every existing row [verified: source] |
| Every validation pipeline | No reference changes (Stata and hand-written R); the scripts that load the package write extracted values (row ii-4) |
| The eleven UI item files | No check reads a syntax string whole, an image's `heightM`, or a counts plot after a model change; every new option is off in every existing item [verified: source, inferred for iii-3] |
| The 28 legacy files | They reopen with every new option off: no Output column, no Action, the same syntax under D-1, the same results [inferred; U5's reopen items cover the 1.2.1 and 1.3.0-era files unchanged] |
| `test-init-zero-rows.R` | The Output elements have nothing to build in `.init()` (`items: 1`, or `initInRun: true` with no keys) [verified: source, `Output$initialize()`] |

---

## 4. Versions

**All eleven analyses become 1.4.0** (CLAUDE.md, "YAML": an analysis's version is the module version in which its options or results last changed). Each gains two Action options (all eleven have a margins plot and an effect plot with their tables [verified: source, U1 `images.R`: 27 images, a `marginsPlot` and an `effectPlot` in each `.r.yaml`]) and at least one Output option (decision 1). Poisson and Negative Binomial Regression also change `countsPlot`. None would stay at its version. Today: ols, binreg, fracreg, mnreg, panelreg, tobitreg, truncatedreg and intreg at 1.2.0; poissonreg, nbreg and ordreg at 1.3.0 [verified: source, U1 `anchors.R`].

---

## 5. Item 1: Output variables

### 5.1 The options (`.a.yaml`)

Each is `type: Output`, with only `name` and `title` (the compiler accepts no other property for it [verified: source, `compiler.js:220`]). The names are internal (they are not R arguments); the titles are the checkboxes' labels.

| Analysis | Option | Panel label |
|---|---|---|
| ols | `predictOV`, `residsOV` | Predicted values; Residuals |
| fracreg | `predictOV`, `residsOV` | Predicted values; Residuals |
| binreg | `probOV` | Predicted probability |
| ordreg | `probsOV` | Predicted probabilities |
| mnreg | `probsOV` | Predicted probabilities |
| poissonreg, nbreg | `meanOV` | Predicted mean |
| tobitreg, truncatedreg, intreg | `xbOV` | Linear prediction |
| panelreg | `xbOV`, `residsOV` | Linear prediction; Residuals |

14 options in all. `predictOV` and `residsOV` are jmv's own names for Linear Regression's (verified in jamovi 2.7.41's bundled `modules\jmv\ui\linreg.js`).

### 5.2 The results elements (`.r.yaml`)

One `type: Output` element per option, with the option's name, `measureType: continuous`, and:
- **`clearWith`: the analysis's fit options,** the anchor that holds exactly the options of its `*_fit()` call that change the fit [verified: source, U1 `anchors.R`]: `*fit` in fracreg, intreg, poissonreg, nbreg, panelreg, tobitreg and truncatedreg; `*model` in mnreg; `*fitOptions` in ordreg. **ols and binreg have no such anchor** (ols's coefficient table has no anchor; binreg's `*estimation` includes `ciWidth`), so each gains an anchor `&fit` on its first Output element: ols `dep, depTransform, covs, modelTerms, transforms, factors, seType, cluster, weights`; binreg `dep, eventLevel, covs, modelTerms, transforms, factors, link, seType, cluster, weights`. A YAML anchor changes nothing in the generated header but the new element itself.
- **Titles** set in R (Section 5.7): single columns through `setTitle()` and `setDescription()` without a key, which jmvcore 2.7.35 applies to the column [verified: source, `Output$setTitle()`]; per-category columns through `set()`.
- **ordreg and mnreg:** `initInRun: true`.

Why `*fit` and not `*`: the default `clearWith: "*"` would clear the column on every option change (`ciWidth`, a table's checkbox) and rewrite it; `*fit` rewrites it only when the values change. The sample-defining options (`seType` and `cluster` through the cluster's listwise deletion, `zeroInflated` and the inflation boxes, `vary`) are all in it [verified: source, `R/ols_design.R:156`; Section 9.3].

### 5.3 The panel (`.u.yaml`)

A new `CollapseBox` labeled **Save**, the last section of each panel, collapsed, holding the analysis's `Output` controls in Section 5.1's order, as jmv's Linear Regression does (its "Save" section [verified: source, jmv's `linreg.js` in 2.7.41]). The compiler makes an `Output` control for each Output option [verified: source, U0 Part 2]. Panel Regression's Save section also holds a Label: "Saved for the pooled, fixed-effects and random-effects estimators" (Section 15).

### 5.4 Each column's quantity, scale and formula

Every value belongs to one row of the final sample; rows outside it (missing values, zero or negative weights, dropped levels, filtered rows) are left empty.

| Analysis | Column | Quantity and scale | Code |
|---|---|---|---|
| ols | Predicted values | $\hat y_i = x_i'b$, **on the scale fitted**: $y$, or $\ln y$ or $\operatorname{asinh} y$ with Transformation of the outcome; the constant outcome's fit $\hat y_i = y_1$ | `R/ols_fit.R:74, 121, 129, 134`, returned as `fitted` (:270) |
| ols | Residuals | $y_i - \hat y_i$ on the same scale; with probability weights the unweighted residual (as Stata's `predict, residuals`) | `R/ols_fit.R:130, 135`, `residuals` |
| fracreg | Predicted values | $G(x_i'b)$, $G$ the logit or probit CDF: the predicted mean, a fraction | `R/fracreg_fit.R:220`, `fitted` |
| fracreg | Residuals | $y_i - G(x_i'b)$, on the outcome's scale; computed in the layer from the outcome at `positions` and `fitted` | `R/fracreg.b.R:135-139` (the outcome as converted) |
| binreg | Predicted probability | $\Pr(y_i = \text{event} \mid x_i) = F(x_i'b)$, the event as Event level sets it | `R/binreg_fit.R:220`, `fitted` |
| ordreg | Predicted probabilities, one per category | $\Pr(y_i = j \mid x_i)$, $j = 1, \dots, J$ in the outcome's order; the generalized model's values can be negative (Section 5.6) | `R/ordreg_fit.R:275` (parallel), `:494` (generalized), `fitted` ($n \times J$) |
| mnreg | Predicted probabilities, one per category | $\Pr(y_i = j \mid x_i)$, in the categories' order (`fit$fit$categories`) | `R/mnreg_fit.R:316`, `fitted` ($n \times J$) |
| poissonreg, nbreg | Predicted mean | $\mu_i = \exp(x_i'b + o_i)$, $o_i = \ln(\text{exposure}_i)$ or the offset, 0 without: the expected count **for the row's own exposure**. Zero-inflated: $E(y_i) = (1 - \pi_i)\mu_i$; at the inflation boundary (COUNT_SPEC Z1, step 6), the fit without inflation's $\mu_i$ | `R/countreg_fit.R:402`; `R/countreg_zi.R:1088`; the boundary path `R/countreg_zi.R:592-600` |
| tobitreg | Linear prediction | $x_i'b$, the mean of the latent (uncensored) outcome | `R/limreg_fit.R:482`, `fitted` |
| truncatedreg | Linear prediction | $x_i'b$, the mean of the outcome in the population without truncation | the same |
| intreg | Linear prediction | $x_i'b$, the mean of the latent outcome | the same |
| panelreg (pooled) | Linear prediction; Residuals | $x_{it}'b$ (intercept and time dummies included); $e_{it} = y_{it} - x_{it}'b$ | new: `panelreg_pooled()`'s `e` (`R/panelreg_estimators.R:31`) |
| panelreg (FE) | Linear prediction; Residuals | $x_{it}'b + b_0$, $b_0 = \bar y - \bar x'b$ the intercept the coefficient table reports (the average of the unit intercepts); $e_{it} = y_{it} - x_{it}'b - b_0 - \hat u_i$, $\hat u_i$ the unit mean of $y - x'b - b_0$: the within residual | new: `panelreg_within()`'s `xb` and `uhat` (`R/panelreg_estimators.R:53, 56-57`) |
| panelreg (RE) | Linear prediction; Residuals | $x_{it}'b$ (with the Mundlak means when on); $e_{it} = y_{it} - x_{it}'b - \hat u_i$, $\hat u_i = \lambda_i (\bar y_i - \bar x_i'b)$, $\lambda_i = T_i \hat\sigma_u^2 / (T_i \hat\sigma_u^2 + \hat\sigma_e^2) = 1 - (1 - \theta_i)^2$ (D-4) | new: from `panelreg_re()`'s `theta` and the components (`R/panelreg_estimators.R:128-143`) |

**Panel's scale:** with Transformation of the outcome, both columns are on the $\ln$ or $\operatorname{asinh}$ scale, as the fit. **BE and FD:** no values; an INFO Notice (W12, Section 15); the column, if ticked, is left without values (Section 5.8).

**What R users read** (decision 1's exception): `fit$fitted`, `fit$residuals` (ols, panel), `fit$positions`. The README says so (Section 5.9).

### 5.5 The positions

**The mechanism** [verified: source for every step named]: `prep_sample()` (`R/ols_design.R:83-198`) adds `rows = which(keep)` to its value; `prep_subset()` (`:202-213`) subsets it with `s$rows <- s$rows[keep]`; each estimator returns `positions` = its final sample's `rows`. The layer writes `rownames(self$data)[positions]` with `setRowNums()`, then the values with `setValues()`, only while `isNotFilled()`. Every layer passes `self$data` itself to its estimator, its columns converted and its rows untouched (`data <- self$data`: `R/ols.b.R:68`, `binreg.b.R:140`, `fracreg.b.R:135`, `mnreg.b.R:170`, `ordreg.b.R:266`, `countreg_layer.R:461`, `limreg_layer.R:449`, `panelreg_layer.R:182`), so a position in `data` is a position in `self$data`, and its row name is jamovi's row number, filters included [verified: test, U0 Part 5: row names 1 to 6, 8 to 12 under a filter on row 7]. Two precedents map positions back the same way (`R/limreg_layer.R:909`, `R/panelreg_layer.R:603`).

**Every drop, by estimator:**

| Estimator | Where `keep` starts | Later drops | How the positions survive |
|---|---|---|---|
| `ols_fit()` | `prep_sample()` through `ols_prepare()` (`R/ols_fit.R:70`) | none: collinear columns drop columns; the constant outcome and the exact fit keep every row | `s$rows` |
| `binreg_fit()` | `:88` (`dep_type = "raw"`) | factor levels that predict the outcome perfectly, `level_predicts_perfectly` (`R/binreg_separation.R:75-79`) | `prep_subset()` |
| `fracreg_fit()` | `:87` | `level_predicts_perfectly` (`R/fracreg_outcome.R:55-59`) | `prep_subset()` |
| `ordreg_fit()` | `:131` | `level_predicts_extreme` (`R/ordreg_outcome.R:79-84`); the generalized model uses the same sample | `prep_subset()` |
| `mnreg_fit()` | `:117` | `level_predicts_outcome` (`R/mnreg_outcome.R:97-102`) | `prep_subset()` |
| `countreg_fit()` | `:153` (exposure or offset as an extra covariate) | `level_predicts_perfectly` (`R/countreg_checks.R:62-66`) | `prep_subset()` |
| `countreg_zi_fit()` | `R/countreg_zi.R:667`, on `data` with the column `.rm_zi_row` | the count equation's levels (`countreg_perfect_levels()`), then `inflate_level_all_zero` (`:330-336`) | `prep_subset()`; and the boundary path below |
| `limreg_fit()`, Tobit and truncated | `R/limreg_fit.R:205` | `level_at_limit` (`R/limreg_checks.R:101-105`) | `prep_subset()` |
| `limreg_fit()`, interval | `:197`, the outcome being each row's number (`:192-196`) | `level_open` (`R/limreg_checks.R:340-344`) | `prep_subset()`; `s$y` equals `s$rows` throughout, which U3 asserts |
| `panelreg_fit()` | `R/panelreg_fit.R:149`, on `data` with the time column | none after `prep_sample()`; the sort by unit and time (`:168-179`) | `s$rows <- s$rows[ord]` beside `rows <- rows[ord]` (`:179`); the local `rows` (`:159`) equals `s$rows` before the sort, which U3 asserts. FD's effects subset (`:504`) is not the fit's sample |

**The places where the mapping is ambiguous today, and how this resolves each:**
1. **The level drops** leave no positions today (U0, 3.1): resolved by `prep_subset()` carrying `rows`.
2. **The zero-inflated boundary** (`R/countreg_zi.R:772-781`): the result comes from `countreg_fit(data[rows_sample, ], …)` (`:592-600`), a fresh sample whose positions index `rows_sample`, the rows after listwise deletion (`:668`). Resolved: `countreg_zi_boundary_fit()` returns `rows_sample[out$positions]`. `rows_sample` equals the outer sample's `rows` before the level drops (both are `which(keep)` of the same deletion), which U3 asserts; the path is taken only when no inflation level was dropped (`zl$n_perfect == 0`, `:772`).
3. **Panel's sort:** resolved by sorting `s$rows` with the sample. The values are in sorted order; `setRowNums()` puts each in its row whatever the order [verified: source, `Output$setValues()` and `asProtoBuf()` send the row numbers with the values].
4. **Panel's BE and FD:** no per-row values (Section 5.4). `positions` is still returned (the sample's N rows), and the Output is not written.

**The test** (decision 1; Section 11.1): for every analysis and every drop path, `length(fit$positions) == fit$fit$n` (Panel FD: the sample's N, since `fit$fit$n` counts pairs), every position in `seq_len(nrow(data))` and distinct, and `length(positions)` plus the counts `n` of every row-dropping note (`rows_dropped`, `negative_weights_dropped`, `zero_weights_dropped`, `level_predicts_perfectly`, `level_predicts_extreme`, `level_predicts_outcome`, `inflate_level_all_zero`, `level_at_limit`, `level_open`) equals `nrow(data)` [verified: source, each note carries `n`]. An infinite value becomes NA before the deletion and is counted in `rows_dropped` (`R/ols_design.R:115-123`).

### 5.6 Ordered Regression's generalized model

Its probabilities can be negative for some rows and categories (`R/ordreg_fit.R:497-498`), and the WARNING `negative_probabilities` already says how many rows and the most negative value (`R/ordreg.b.R:612-613, 644-657`). **The columns hold the model's values as computed, negative ones included** (D-8, recommended): they are what the margins and the tables use, and clipping would make the saved probabilities disagree with them. The Notice is unchanged (invariance).

### 5.7 The multi-column Outputs (ordreg, mnreg)

`initInRun: true` [verified: source, `Output$initialize()` sets `items <- 0`]. In `.run()`, while `isNotFilled()` (which is `TRUE` with no keys [verified: source]): `set(keys, titles, descriptions, measureTypes)` with one key per category, then `setRowNums()` once (one row mapping is shared by every column of one option [verified: docs, jamovi-traps `data-io.md`, verified there on 28.x]), then `setValues(values, key = k)` per category.
- **Keys:** the category's position `"1"` to `"J"` (D-15's choice): the key set changes only when the number of categories does.
- **Titles and descriptions:** in `set()`. **jmvcore 2.7.35's quirk:** `setTitle(title, key)` and `setDescription(…, key)` return without doing anything when the key exists (`if (!is.na(index)) return()`), so titles per key go through `set()` only [verified: source, U0 Part 2].
- **When reopened,** `fromProtoBuf()` restores the keys, titles and descriptions from the file, so `isNotFilled()` reads each key's staleness [verified: source].

### 5.8 Behavior

| Situation | What happens | Evidence |
|---|---|---|
| Ticked | The column appears, its values in the rows used, other rows empty | [verified: test, U0 Part 5, both series] |
| An option of `*fit` changes | The column is cleared and refilled with the new values | [verified: test, U0 Part 5, No intercept] |
| Another option changes (`ciWidth`, a table's checkbox) | The column is kept, not rewritten | [verified: source, `Output$fromProtoBuf()`: clears only on an option in `clearWith` or a change to a bound variable's data] |
| A filter switched off or on | The newly included row fills, or the excluded row empties | [verified: test, U0 Part 5] |
| Unticked | The column is removed from the spreadsheet | [verified: test, U0 Part 5] |
| The analysis rejects (an error) | No values are written; the column, cleared by the option change, is sent stale with no data | [verified: source, `asProtoBuf()` sends `incData` with no values for a stale column]; what jamovi then shows is **[inferred]** (an empty column), checked in U4 (risk 14.6) |
| Panel BE or FD | Not written; INFO W12 | the same as the row above |
| The outcome changes (ordreg, mnreg) | The keys are set again in `.run()`; a different number of categories adds or deletes keys | risk 14.1 |
| A changed title (Linear and Panel with Transformation of the outcome: "ln(y)") | The title is set in `.run()` and sent with every result | [verified: source]; whether jamovi renames an existing column is **[inferred]**, checked in U4 (risk 14.5) |

### 5.9 The README for R users (decision 1's exception)

A new section, "Saving predicted values and residuals", in "What it does now", and a paragraph in "Running an analysis in R" (wording W26, Section 15): the Save options are not arguments of the R functions, because jamovi's compiler leaves Output options out; in R the values are in the estimator's result, `fit$fitted` (and `fit$residuals` for Linear and Panel Regression), with `fit$positions`, the rows of the data they belong to:

```r
fit <- raidermetrics::ols_fit(d, "y", c("x1", "x2"), "f1", seType = "hc1")
d$pred <- NA_real_
d$pred[fit$positions] <- fit$fitted
```

---

## 6. Item 2: Open plotted values as data

### 6.1 The options and their place

| Option | Type | Title | Placement (`.u.yaml`) |
|---|---|---|---|
| `mpOpen` | `Action`, `action: open` | Open plotted values as data | an `ActionButton` right after the margins plot's "Table of plotted values" checkbox (`mpTable`), `enable: (marginsPlot)` |
| `epOpen` | `Action`, `action: open` | Open plotted values as data | right after the effect plot's (`epTable`), `enable: (effectPlot)` |

In all eleven analyses: **22 Actions** for the 22 plotted-values tables (decision 2). The counts plot keeps `freqTable` and gets no button. The compiler's Action schema allows `open` [verified: source, `optionschemas.yaml:151-169`] and makes an `ActionButton` [verified: source, U0 Part 2]. Whether `enable:` works on an `ActionButton` in 2.7.41 is **[inferred]** (CLAUDE.md lists the controls it works on; `ActionButton` is not among them): risk 14.7.

### 6.2 The data set

**From the image's state, nothing recomputed:** the `rows` of the margins or effect plot's state (`R/diag_layer.R:695-706, 728-740`), which `dl_plot_table()` already writes row by row (`:751-768`). Each row of the state is a row of the data set, in the state's order: 50 grid points × lines × categories (U0, 3.2).

| Column | When | Name | Type (jamovi) | Values |
|---|---|---|---|---|
| Line | margins with Lines by; effect plot with a focal factor's levels | the Lines-by variable's name (margins), or the focal variable's (effect) | Nominal (text) | `rows$line` |
| Axis | always | the horizontal axis variable's name (`mpVar`, or the Moderator) | Continuous; Nominal (text) for a factor moderator | `rows$x` |
| Outcome | ordreg, mnreg | "Outcome" | Nominal (text) | the category's label, `info$scaleLabels[[rows$scale]]` |
| Estimate | always | "Estimate" (margins) or "Effect" (effect), as the table's column | Continuous | `rows$estimate`; missing where `rows$ok` is `FALSE` |
| SE | always | "SE" | Continuous | `rows$se`, the same |
| Lower, Upper | always | "Lower", "Upper" | Continuous | `rows$lower`, `rows$upper`, the same |

- **Types:** decimal columns open as Continuous, a factor as Nominal text, as U0 Part 5 saw [verified: test, both series].
- **Descriptions:** each column carries its description in the attribute `jmv-desc`, which jamovi shows as the column's description [verified: test, U0 Part 5]; wordings W17 (Section 15).
- **A name clash** (an axis or Lines-by variable named Estimate, Effect, SE, Lower, Upper or Outcome): the variable's column takes the suffix " (variable)". Internal; no test or item meets it today.
- **Title:** "Plotted values: Margins Plot, <analysis>" or "Plotted values: Effect Plot, <analysis>", with the analysis's title (W16).

**When the Action performs:** in `.run()`, after `dl_margins()` or `dl_effect()` has the state, if the option is `TRUE` and the guard (Section 6.3) passes: `self$options$option("mpOpen")$perform(function(action) list(data = df, title = title))` [verified: source, `OptionAction$perform()`]. With no state (the plot off, or not drawn: no axis variable, a statistic that needs limits), nothing is performed and no Notice is added; the plot's own INFO already says why. The cost: 0.06 to 0.14 s in R for 2,500 rows, the window in 0.34 to 0.65 s [verified: test, U0 Part 5].

**After a click,** the next run resets the option to `FALSE`, and a later option change opens no second window [verified: test, U0 Part 5, both series].

### 6.3 The plain-R guard

`perform()` needs jamovi's session folder: `Analysis$.getSessionTemp()` calls `private$.resourcesPathSource()`, which only jamovi sets, so in plain R it fails with "attempt to apply non-function", **after** `perform()` has added a hidden `Array` named after the option to the results [verified: test, U1 `probe_checks.R`: the error, and `openData` among the results' items afterwards]. `perform()` also writes the data set with `jmvReadWrite`, bundled in both jamovi series (0.4.12) but not in R 4.5.3's library [verified: source, U0 Part 2; U1: `requireNamespace("jmvReadWrite")` is `FALSE`].

**The guard** (`R/diag_layer.R`, a helper `dl_in_jamovi(self)`): `tryCatch({ self$.getSessionTemp(); TRUE }, error = function(e) FALSE)` [verified: test, U1: `FALSE` in plain R]. When the option is `TRUE` and the guard is `FALSE`, `perform()` is not called, and an INFO Notice says where the values are (W18). The analysis otherwise runs as without the option. The call that performs goes through one helper, `dl_open_action(self, name, df, title)`, so tests can replace it (Section 11.1).

### 6.4 The syntax after a click

Right after a click, jamovi's syntax shows `mpOpen = TRUE` (U0 Part 5 saw `openData = TRUE` in both series). Run in R, the call reaches the guard, adds its Notice, and gives every table [the round trip of Section 11.3 checks it]. After the next run the value is `FALSE` and, under D-1, the argument is left out of the syntax (Section 3.2).

---

## 7. Item 3: `setSize2`

**Where:** `dl_init()`'s `size()` (`R/diag_layer.R:165-168`), which sizes every image 1.2.0 sizes in `.init()`, calls `img$setSize2(500, H_M, 0, H_B)` instead of `img$setSize(500, H_M + H_B)`, with $H_M = \max(400, 220P)$ for $P$ panels and $H_B$ the legend strip, `plot_legend_px()` (`R/plot_render.R:96-99`). So M + B equals `plot_image_size()` (`:86-88`), today's size. `residPlot` (Linear Regression's 1.0.0 plot), never sized at run time, is unchanged.

| Image | Analyses | M (width × height) | B (width, height) | Default size |
|---|---|---|---|---|
| `marginsPlot`, one panel | all | 500 × 400 | 0, the strip of the Lines-by entries with a title row (ordreg, mnreg: the categories, no title) | today's |
| `marginsPlot`, one panel per category | ordreg, mnreg (`mpPanels`) | 500 × max(400, 220J) | 0, 0 | today's |
| `effectPlot` | ordreg, mnreg: J panels; the others: one | 500 × max(400, 220P) | 0, the strip of a focal factor's non-reference levels | today's |
| `qqPlot`, `rocPlot` | ols, binreg | 500 × 400 | 0, 0 | 500 × 400 |
| `countsPlot` | poissonreg, nbreg | 500 × 400 | 0, 32 (two entries, one row: 14 + 18) | 500 × 432 |

- **With B = 0, `setSize2(w, h, 0, 0)` sets exactly the private fields `setSize(w, h)` sets** [verified: source, jmvcore 2.7.35 `Image$setSize()` and `setSize2()`]. Only the images with a strip change, and only in `$height` (D-2, Section 3.5) and the protobuf's `heightM` and `heightB`.
- **The default PNGs are unchanged:** R draws at `size`, M × scale + B with scale 1 [verified: source, `Image$size`], and U0 Part 5 found that R draws at exactly M + B and that PNG bytes depend only on the size and the state [verified: test].
- **A user resize** scales M and keeps B: jamovi sends `results/<name>/widthScale` and `heightScale` = (new − B) / M [verified: test, U0 Part 5: 1.25 and 1.04 for a 500 × 1250 + 60 plot].
- **The panel count:** unknown in `.init()` for a numeric outcome, where the five-panel guess stays (decision 3; `R/diag_layer.R:152-155`). Risk 14.4.
- **U0's observations** (not decisions): a user resize sends a request and runs `.run()` again, so in raidermetrics it refits the model (that matters for the speed work); in 28.14 a second resize in one probe run sent no request, the first having worked (cause not known).
- **V7-F1** is unaffected: a resize clears the file path, so the plot is drawn again from its state [verified: source, `Image$fromProtoBuf()`; U0, 3.3].

---

## 8. Item 5: the runner

All in `uitest/` (U2), checked on one item file as a runner change (CLAUDE.md, "UI suite", "Targeted development runs").

### 8.1 C: the unrequested-change check

`detect_moves.py`'s rule (the 1.3.0 gate's run 4, `jamovi_dev\gate_1_3_0_scratch\run4\tools\detect_moves.py`) moved into the runner, per step:
- **A user change from the panel:** an `onOptionsChanged` message from the options panel to the main window (`lib/messages.mjs` already logs each, with its values) that carries an option the module's JavaScript never writes. The JavaScript writes only the suppliers (names ending `Supplier`), `modelTerms`, `inflModelTerms`, `varyTerms`, `transforms`, and `cmeFocal`, `cmeModerator`, `mpVar`, `mpLines` set to `null`.
- **Set aside:** whole-option messages, those carrying `data` (a new analysis's panel sending its whole option set; seen in the 1.3.0 gate's run 3 at three steps).
- **The rule:** a step with more user changes than the runner paced (`ctx.pacing.n`, plus the changes "without a request") fails at its end, after `verifyOptions()` (`uitest/run.mjs:758`), with "unrequested option change from the panel: <option> = <value>", naming each extra change. Nothing is retried.
- **Where:** in the step loop of `run.mjs` (`:725-790`), reading the messages the tap already keeps for `messages.csv`.

### 8.2 A: the arrow's blur

In `Jamovi.assign()` (`uitest/lib/jamovi.mjs:843-850`) and `assignFrom()` (`:861-876`), `await arrow.blur()` after `arrow.click()` and before `boxHolds()`: no click and no key, so nothing else moves. In U0's 120 trials A changed neither the moves nor the time measurably [verified: test, U0 Part 5]; that it prevents the rare second activation is **[inferred]** (U0, Part 4, row 5).

### 8.3 The column check

A new check, `column: {name: <title>, rows: {<row>: <source>, …}, empty: [<row>, …]}`: the spreadsheet column's cells read with `columnTexts()` after `selectCell()` (`uitest/lib/jamovi.mjs:219`), each listed row against its `expected.R` source at the table's rounding, and the `empty` rows blank. `expected.R` gains a helper that places an estimator's per-row values by `positions` (the rows outside the sample missing), so no number is typed into an item file (CLAUDE.md, "UI suite"). Columns of a per-category Output are named by their titles.

### 8.4 The new-window check

A new action, `open_data: {button: <label>}`: note the windows open, click the button (`#2` for the second of two same-named buttons, as `Table of plotted values#2`), wait for a new window whose title is the expected data set title, and make it the window the next checks read (`mainWindow()` already takes the newest, `:408-416`). The checks then use the existing `columns`, `measure`, `title_contains` and the new `column` checks, and `rowCount()` (`:212`). A closing action, `close_data`, closes that window and waits until the first is the newest again, then confirms the focus as every action does.

### 8.5 The resize action and the size check

Decision 9's three `setSize2` items need two things the runner lacks (D-12): an action `resize_image: {image: <name>, keys: <n>}` that focuses the image and presses Ctrl+Arrow keys, as U0's probe did (`u0_work\u0_probe.mjs`), waiting for the new image; and a check `image_size: {image: <name>, width, height}` against the PNG's decoded size (`pngInfo()`, already there). The expected size is M × scale + B from the scales jamovi reports, computed in the item from M and B, not typed (the item names M and B; the check reads the scales from `messages.csv`).

### 8.6 As built in U2 (2026-12-01 and 02)

U2 built Sections 8.1 to 8.5 in `uitest/` (`run.mjs`, `lib/jamovi.mjs`, the new `lib/unrequested.mjs`, `expected.R`, `README.md`), checked offline on the 1.3.0 gate's traces and in jamovi on fracreg, ordreg and a probe item on U0's probe module, in both series (U2's report). Where the build reads or adds to the sections above; points (a) and (b) change rules this specification and CLAUDE.md state, and the owner approved both on 2026-12-02 (Section 16.4):
- **(a) C's echoes (8.1).** U2's first probe run found two kinds of panel message that change nothing: after a tick of an Output option jamovi fills its `vars` and `synced` and gives them to the panel, which sends them back with the `value` unchanged; and once an Action is performed jamovi sets it back to false, which the panel sends back too. Counted as user changes, they failed every step with an Output or an Action. C sets aside, besides 8.1's list, any option the panel sends with the value it already holds (the last value the main window gave it, or it sent itself; an Output option by its `value`). Over the 1.3.0 gate's 38 result folders this changes no count (the same user changes in every folder) and the same one step is flagged.
- **(b) The pacing of an Output tick and an Action's click.** jamovi answers a tick with the column it made (`{value: true, vars: [<column>]}` for `{value: true, vars: []}`; U0's probe), and an Action's click with the option already false. `paced()` compares an Output option by its `value`, and, for `open_data` only, takes an option requested true and answered false as the action done (the window is then waited for). CLAUDE.md's "The pacing of option changes" says an answer whose options lack the change fails the step.
- **C's other details:** the trigger is 8.1's count rule. To name the extra changes the runner matches each user change against the options each paced request changed (`paced()` returns them): a change no request accounts for is named, or, without the requests (an offline trace), the newest beyond the number made. A message of the step read after its checks, or at the quit, fails the step's checks then, and a step with no checks gains one failed row (`kind` `unrequested`): passing runs keep their counts.
- **The column check (8.3):** reads for up to 30 s for the column to hold what is expected (it is written with the results) and gives the time; `{column: {name, absent: true}}` is the absence check (an Output unticked, whose column jamovi removes); rows below those drawn are reached by scrolling the grid. `expected.R`: `per_row()`, `at_row()`, `kept_rows()`; a row source that gives `NA` expects a blank cell.
- **The new window (8.4):** `open_data` takes `button` and `title`, and its click is paced; `close_data` closes the newest window through jamovi's own path; `row_count` takes a source.
- **The resize and the size check (8.5):** the image is clicked at a point computed in the main window before the keys (a script's focus alone sent no request in U2's first probe run, and a locator click waited for a stable element in the second), and keys that send no request fail the step at once. `image_size` takes `m` and `b`, and compares the element's size with M × scale + B exactly and the PNG's decoded size with that times the display's device pixel ratio, within a pixel (1.25 on this machine: 562 × 387 for 450 × 310).
- **Additions:** an item file's `module` (the probe module's panels are `rmprobe-probe`); `run.mjs --dry`, which parses and counts the item files without jamovi (468 items, 5,979 checks and 93 image checks at U2).

---

## 9. Decision 10: the counts plot and the audit

### 9.1 The fix

`countsPlot`'s `clearWith:` in `jamovi/poissonreg.r.yaml:725` and `jamovi/nbreg.r.yaml:785` becomes `*fit`, the anchor at `:11` of each file (`dep, covs, modelTerms, transforms, factors, exposure, offset, seType, cluster, weights, zeroInflated, inflCovs, inflFactors, inflModelTerms, inflLink`), the same list as `freqTable`'s, whose values the plot draws (`plot_counts_state()`, `R/plot_render.R:60-63`; DIAGNOSTICS_SPEC.md Section 5.4: "as `freqTable`"). Its versions: 1.2.0 (V5a, `4b1f46d`, 2026-11-22), 1.2.1 and 1.3.0 (U0, DECISION NEEDED 1).

### 9.2 The audit of all 27 images

What each state reads [verified: source, `R/diag_layer.R:569-747`, `R/ols.b.R:208-211`]: the margins and effect plots' states come from the plot context `cx$pc()`, built from the fit, the data and the fit's arguments, and from the plot's own options and `ciWidth`; the Q-Q plot's and the ROC curve's from the design rebuild `cx$dd()`, built from the fit and its arguments; the counts plot's from `fit$freq`; `residPlot`'s from `fit$fitted` and `fit$residuals`. So each state depends on the fit's options (the anchors of Section 5.2, which hold the options that change the fit and its sample) and the plot's own options. The comparison [verified: test, U1 `audit.R`]:

| # | Analysis | Image | Its `clearWith` (count; what it lacks of the fit's options) | State from | Table beside it (what the image lacks of its list) | Verdict |
|---|---|---|---|---|---|---|
| 1 | binreg | `rocPlot` | 8; **lacks `seType`, `cluster`** | `cx$dd()` | `rocArea` (`ciWidth`: the curve has no interval) | **GAP** (Section 9.3) |
| 2 | binreg | `marginsPlot` | 20; none | `cx$pc()` | `mpTable` (none) | covers |
| 3 | binreg | `effectPlot` | 17; none | `cx$pc()` | `epTable` (none) | covers |
| 4 | fracreg | `marginsPlot` | 19; none | `cx$pc()` | `mpTable` (none) | covers |
| 5 | fracreg | `effectPlot` | 16; none | `cx$pc()` | `epTable` (none) | covers |
| 6 | intreg | `marginsPlot` | 29; none | `cx$pc()` | `mpTable` (none) | covers |
| 7 | intreg | `effectPlot` | 26; none | `cx$pc()` | `epTable` (none) | covers |
| 8 | mnreg | `marginsPlot` | 19; none | `cx$pc()` | `mpTable` (none) | covers |
| 9 | mnreg | `effectPlot` | 17; none | `cx$pc()` | `epTable` (none) | covers |
| 10 | nbreg | `countsPlot` | **0**; lacks all 15 | `fit$freq` | `freqTable` (all 15) | **GAP**: the fix of 9.1 |
| 11 | nbreg | `marginsPlot` | 25; none | `cx$pc()` | `mpTable` (none) | covers |
| 12 | nbreg | `effectPlot` | 22; none | `cx$pc()` | `epTable` (none) | covers |
| 13 | ols | `residPlot` | 9; none | `fit$fitted`, `fit$residuals` | none | covers |
| 14 | ols | `qqPlot` | 7; **lacks `seType`, `cluster`** | `cx$dd()` | `normTable` (`normTests`: the table's own checkbox) | **GAP** (Section 9.3) |
| 15 | ols | `marginsPlot` | 19; none | `cx$pc()` | `mpTable` (none) | covers |
| 16 | ols | `effectPlot` | 16; none | `cx$pc()` | `epTable` (none) | covers |
| 17 | ordreg | `marginsPlot` | 20; none | `cx$pc()` | `mpTable` (none) | covers |
| 18 | ordreg | `effectPlot` | 18; none | `cx$pc()` | `epTable` (none) | covers |
| 19 | panelreg | `marginsPlot` | 23; none | `cx$pc()` | `mpTable` (none) | covers |
| 20 | panelreg | `effectPlot` | 20; none | `cx$pc()` | `epTable` (none) | covers |
| 21 | poissonreg | `countsPlot` | **0**; lacks all 15 | `fit$freq` | `freqTable` (all 15) | **GAP**: the fix of 9.1 |
| 22 | poissonreg | `marginsPlot` | 25; none | `cx$pc()` | `mpTable` (none) | covers |
| 23 | poissonreg | `effectPlot` | 22; none | `cx$pc()` | `epTable` (none) | covers |
| 24 | tobitreg | `marginsPlot` | 23; none | `cx$pc()` | `mpTable` (none) | covers |
| 25 | tobitreg | `effectPlot` | 20; none | `cx$pc()` | `epTable` (none) | covers |
| 26 | truncatedreg | `marginsPlot` | 23; none | `cx$pc()` | `mpTable` (none) | covers |
| 27 | truncatedreg | `effectPlot` | 20; none | `cx$pc()` | `epTable` (none) | covers |

Each margins and effect image's list is its table's plus its display flags (`mpBand`, `mpRug`, and `mpPanels` in ordreg and mnreg; `epBand`), as V7b set them. Their states also read option values outside the fit (`mpVar`, `mpLines`, `mpLineValues`, `mpAt`, `mpStat`, the ranges, `cmeFocal`, `cmeModerator`, `epStat`, the limits of intreg's margins); every one is in the image's list [verified: source, `R/diag_layer.R:671-747` against the lists]. They do not read `cmeValues` (`plot_lines()` reads the line values, `R/plot_grid.R:115`) or `meType` [verified: source].

**Tables that keep a state.** Only `cmTest` (Tobit and Interval Regression) keeps one (the bootstrap, `R/diag_layer.R:401-405`). Its list has `seType` but not `cluster`, by design: with clustered SEs the test is not shown (`cm_cluster`), and otherwise the cluster does not enter the sample. Every other table is filled again in each `.run()`, so a `clearWith` gap in a table cannot show stale values [verified: source].

### 9.3 Two further gaps: the Q-Q plot and the ROC curve (DECISION NEEDED, D-6)

`ols`'s `qqPlot` and `binreg`'s `rocPlot` lack `seType` and `cluster`. Both join the listwise deletion together: the cluster variable's missing rows are dropped only with clustered SEs (`R/ols_design.R:96-99, 156`) [verified: source]. So, with a cluster variable that has missing values:
- **The consequence:** switching Standard Errors to or from Clustered, or changing the cluster variable while clustered, changes the rows of the fit, but the Q-Q plot and the ROC curve keep the state of the previous rows: a stale picture, as the counts plot's (U0's probe showed the mechanism in jamovi for the counts plot). The tables beside them (`normTable`, `rocArea`, `hlTest`) are right, since they are filled again each run, so plot and table can disagree. Without missing cluster values the rows are the same and nothing is stale. **[Inferred]** from the code and U0's probe of the same mechanism; not seen in jamovi for these two plots.
- **Since:** 1.2.0 (V5a).
- **The proposed fix:** add `seType` and `cluster` to both images' `clearWith`, so each equals its analysis's fit options. No existing test or item changes [verified: source; Section 3.5, iii-2, and the items' text: ols item 737's second step changes the weights, which are already in the list]. It would widen exception (iii) to the three plots, add a NEWS line, and (recommended) two UI items, `image_changed` after a change of the SE type with a cluster variable that has missing values.
- **Nothing is changed until the owner decides.**

### 9.4 The headless test

A new test file, `tests/testthat/test-image-clearwith.R`, reading each image's `clearWith` from the results object the generated header builds (`private$.clearWith`, which holds the expanded anchors, as `test-diag-headless-2.R:32` reads it):
1. **every image's list holds its analysis's fit options** (Section 5.2's set);
2. **every margins, effect and counts image's list holds its table's** (`mpTable`, `epTable`, `freqTable`: the plot draws that table's values);
3. the Q-Q plot and the ROC curve are checked by (1) only: their tables' lists hold the tables' own options (`normTests`; `ciWidth`), which the plots do not read, so a literal "covers its table's" would fail by design (D-7).

Under D-6's fix every image passes; without it, (1) fails for `qqPlot` and `rocPlot`, so the test as written requires D-6, or lists those two as known exceptions with the owner's decision cited.

---

## 10. Validation

### 10.1 One new reference: Panel Regression's per-row values (D-4, amended at Stop 1)

*Amended at Stop 1 (2026-12-01; Section 16.3, settlement 2).* As written in U1, this section said that 1.4.0 writes no reference and that D-4's unit effects were not checked against Stata. The owner settled D-4 otherwise: Panel Regression's fixed- and random-effects columns are the only new numbers in 1.4.0, so "inferred" is not enough.

**The script, in U3.** A new reference pipeline with the next free number, **100** (1.3.0 used 95 to 99): a do-file, `validation/100_stata_panel_predict.do`, its R comparison, `validation/100b_compare_panel_predict.R`, and the reference files they write, recorded in `SHA256SUMS` in the same commit (hard rule 1). The names are U3's to settle within that pattern.
- **What it fits:** on `sim_panel` (balanced) and `sim_panel_unbal` (unbalanced, with gaps and singleton units; PANEL_SPEC.md, Section 1), the default model of each panel's existing references, with `xtreg, fe` and `xtreg, re`. Random effects is fitted with the module's variance components, Swamy and Arora's in Baltagi and Chang's form (`xtreg, re sa`; PANEL_SPEC.md, PD3), since Stata's default `xtreg, re` estimates other components on an unbalanced panel and would not be the module's estimator. The owner settled `xtreg, re sa` on both panels on 2026-12-02 (Section 16.4).
- **What it computes:** after each fit, `predict` with `xb`, `e` and `u`, written per row with the panel's unit and time, so each value is matched to its row of the data. With `xtreg` there is no iteration, so rule 5 from 1.1.0's tight tolerances hold by construction; the do-file records `e(sigma_u)`, `e(sigma_e)` and, for RE, `e(theta)` (or its quantiles on the unbalanced panel) beside them.
- **What it compares:** the module's per-row values from `panelreg_fit()` (D-3: `fitted`, `residuals` and `positions`; Section 5.4), placed by `positions`, against Stata's: FE's linear prediction against `xb`, which includes Stata's `_cons`, so the script **settles FE's intercept convention** ("with the average of the unit intercepts", Section 5.4 and W11); FE's and RE's residuals against `e`; the unit effect $\hat u_i$ implied by the module's columns (the linear prediction plus the residual, subtracted from $y$) against `u`; pooled's linear prediction and residuals against `regress` and `predict, xb` and `residuals` on the same rows.
- **Its tolerance class:** the decision rule of CONVENTIONS 7, fixed before the comparison runs: relative difference at most $10^{-6}$, with the absolute fallback ($10^{-8}$) only where Stata's value is below $10^{-6}$ in magnitude, as every panel reference since P2 (PANEL_SPEC.md, Section 4). A difference outside it stops U3 with DECISION NEEDED (hard rule 1).
- **Stata's batch logs** are scanned for the serial number and licensee before they are deleted (CONVENTIONS 7; rule 6 from 1.1.0).
- **Before launching,** its slowest block is timed on one case (rule 16 from 1.1.0); `xtreg` on 619 rows takes well under a second, so the pipeline is expected to take minutes.

*Note (U3, 2026-12-02):* done in U3: 33 of 33 judged values within the rule, FE's intercept convention settled as W11 states it (Section 17.2).

### 10.2 The invariance proof in U3 (decision 7; standing rule 8)

*Amended at Stop 1 (2026-12-01; Section 16.3, settlement 3): one run, not two.* As written in U1, a baseline run on `c1ab4b9`'s tree came before U3's changes and a second run after them. The owner settled one run instead:

**One run, at the end of U3,** of the 21 scripts below, each into a scratch folder (`RAIDERMETRICS_REF_DIR`) and compared against its committed 1.3.0 outputs as a gate compares them: byte identity where the output is deterministic, or the comparison class the script already has (CONVENTIONS 7, "Rerun comparisons"), and 74c as D-5 settles. They run in lanes, with the 1.3.0 gate's tooling (CLAUDE.md, "Releasing a version", step 2, "Lanes"). A second run is made only if a later phase changes estimator code. The expected differences, written first (rule 7 from 1.1.0): only Section 3.5's ii-1.

**The 21 scripts that load the package and call its estimators** [verified: source, `grep` of `load_all`, `library(raidermetrics)` and `raidermetrics::` in `validation/*.R`], with their times in the 1.3.0 gate's lanes (`gate_1_3_0_scratch\jobs_*.csv`; under the load of five lanes, ×1.44 to ×1.86 their serial times for the long groups):

| Script | Estimators | 1.3.0 gate (s) |
|---|---|---|
| 04 | `ols_fit` | 14.5 |
| 11 | `ols_fit` | 8.7 |
| 18 | `binreg_fit` | 351.2 |
| 25 | `ordreg_fit` | 4,088.3 |
| 26 | `ordreg_fit` | 3,954.3 |
| 27 | `binreg_fit`, `ordreg_fit` | 29.8 |
| 34 | `mnreg_fit` | 2,387.5 |
| 35 | `mnreg_fit` (16 workers of its own) | 15,929.7 |
| 35b | `mnreg_fit` | 960.7 |
| 42 | `fracreg_fit` | 357.1 |
| 49 | `countreg_fit` | 494.3 |
| 54 | `countreg_fit` (zero-inflated) | 29,171.1 |
| 55 | the LP simplex | 3,873.7 |
| 61 | `limreg_fit` | 140.9 |
| 67 | `limreg_fit` (interval) | 62.6 |
| 73 | `panelreg_fit` | 90.6 |
| 74c | every `*_fit()`, against `release-1.0.0` | 110.8 |
| 86 | `binreg_fit`, `countreg_fit` | 86.4 |
| 94 | five estimators | 551.2 |
| 98 | `countreg_fit` | 1,066.5 |
| 99 | `countreg_fit`, `ordreg_fit` | 9,337.8 |

`mc_parallel_check.R` (script 04's design with 1, 3 and 8 workers, about 23 s) is a check of `mc_run()`, not a pipeline output, and is left out. 74 and 74b are not rerun (Section 3.5, ii-2).

**The projection (rule 16):** 73,068 s, **about 20.3 h** at the gate's lane-loaded times. Serially, at about 1/1.5 of those for the long scripts, about 14 h. In three lanes bounded by script 54 (about 8.1 h at the gate's pace, nearer 5.5 h alone), **about 8.5 to 9 h for the one run** (amended at Stop 1; U1 projected two runs, about 17 to 18 h). Before launching, U3 times script 54's slowest block on one case as rule 16 requires, and scales any parallel step by the slowdown Y3a measured (CLAUDE.md, rule 16's note). The lane tooling of the 1.3.0 gate (`gate_1_3_0_scratch\tools\`) runs them (decision 7: "Lanes stay available").

**Also in U3:** the tracer step-finding check of 74 and 74b (every pattern one step, every traced function present; EXTENSIONS_SPEC.md Section 7.6), since U3 edits `R/countreg_zi.R` and `R/panelreg_fit.R` near their patterns.

*Note (U3, 2026-12-02):* the run was made on `170392b`: all 21 scripts byte-identical to `release-1.3.0`, 74c as D-5 settles, in 7.43 h of wall time against the 8.5 to 9 h above (Section 17.3).

---

## 11. Tests

### 11.1 New headless test files

| File | What it checks |
|---|---|
| `test-positions.R` | Section 5.5's test: for each of the eleven analyses and each drop path (the edge rows of 11.2), `positions`' length, range and distinctness, and the arithmetic with the dropped-row notes; the interval outcome equals `positions`; panel's `positions` sorted with the sample; the zero-inflated boundary's mapping through `rows_sample` |
| `test-outputs.R` | Every Output against the fit, through the analysis (the Output enabled through its private option state, jamovi-traps' `enable_output()` [verified: test, U1 `probe_checks.R`: values and row numbers on jmvcore 2.7.35]): row numbers `rownames(data)[positions]`, values `fitted` / `residuals` / the per-category matrix, titles and descriptions; a data set with non-sequential row names (as under a filter); `isNotFilled()` after an option outside `*fit` changes; panel BE and FD with the INFO and no values; Section 5.4's panel identities (FE: the residuals equal `lm()` with unit dummies; RE: $\hat u_i = \lambda_i(\bar y_i - \bar x_i'b)$ from the returned components; pooled: $y - x'b$); ordreg's generalized model with a negative probability |
| `test-plot-data.R` | The Action's data set against the state, for every analysis's margins and effect plot: columns, names, types, the `ok`-false rows missing, the descriptions, the title; `dl_open_action()` replaced with `testthat::local_mocked_bindings()` and `dl_in_jamovi()` mocked to `TRUE`, so the data frame and title it would receive are captured |
| `test-action-guard.R` | In plain R, `mpOpen = TRUE` and `epOpen = TRUE` in every analysis: no error, the INFO W18, every table identical to the run without them, and no `mpOpen` or `epOpen` item added to the results; the syntax without the Actions under D-1 |
| `test-image-clearwith.R` | Section 9.4 |
| `test-legacy-1-3.R` | Recommended (D-11), as `test-legacy-1-2.R` for 1.3.0: every round-trip setting of 1.0.0 to 1.3.0 (`syntax_cases_110()`, `_120()`, `_130()`) run in 1.4.0 and in `release-1.3.0`'s own package, every table identical, and no table added |

Changed test files: `test-diag-headless-2.R` (D-2, row s-1), and, under D-6, nothing more. Each new or changed file runs alone with `test-ascii.R` and 0 warnings before the phase's full suite (rule 11 from 1.1.0). Every new test that can skip states its reason; none is expected to skip on this machine, so the known-skip count stays 8.

### 11.2 Edge-matrix rows for the drop paths

A new group, **outputs**, rows P01 to P08 (D-10), with its own fixture `tests/testthat/fixtures/edge_matrix_outputs_expected.csv` and test files `test-edge-outputs-*.R`, so every existing fixture stays byte-identical. Each cell runs the analysis with its Output options enabled and records, besides the usual outcome, code and notes, whether Section 5.5's arithmetic holds and the Output's row numbers' hash.

| Row | Edge | Columns |
|---|---|---|
| P01 | Missing values in the outcome, a covariate, a factor and the weight | all 18 |
| P02 | A cluster variable with missing values, run with and without clustered SEs | the 16 with a cluster option (not the panel columns) |
| P03 | Negative and zero weights | all 18 |
| P04 | Non-sequential row names (jamovi's under a filter) | all 18 |
| P05 | A factor level that predicts the outcome perfectly (`level_predicts_*`) | binary, fractional, ordered, multinomial (both), Poisson, NB2, ZIP, ZINB |
| P06 | An inflation level all at zero; the inflation boundary | ZIP, ZINB |
| P07 | A level at a limit (Tobit, truncated); a level open on one side (interval) | tobitreg, truncatedreg, intreg |
| P08 | Rows in shuffled order, with a missing time | the five panel columns (BE and FD: the INFO, no values) |

*Note (U3, 2026-12-02):* as built in U3 (Section 17.1):
- **P02 runs in 13 columns,** not 16: the 18 columns less the 5 panel columns. "The 16" above was a miscount.
- **P06 is two rows,** P06a (an inflation level all at zero) and P06b (the inflation boundary), since one data set cannot take both paths.
- **Every row runs once,** at the column's default SEs, except P02, which runs with and without clustered SEs.
- **The group records the estimator's positions** (the outcome, the code, the note codes, the number of positions and the MD5 of `rownames(data)[positions]`), since the analyses have no Outputs before U4. U4 checks its Output row numbers against the same fixture.

### 11.3 Syntax round trip (standing rule 10, and decision 1's exception)

- `syntax_cases_140()`: one case per analysis with a margins and an effect plot drawn and `mpOpen = TRUE, epOpen = TRUE`: the reference run and the fresh-library run both pass through the guard, and every table matches.
- A test "every option 1.4.0 adds is set away from its default in a setting of its analysis", as 1.3.0's: `mpOpen` and `epOpen` in all eleven.
- **The Output options cannot be covered** (they are not arguments; decision 1's exception): the README's R route (Section 5.9) is checked instead by `test-outputs.R`, which runs the README's three lines on the bundled data.

### 11.4 The UI items (decision 9)

27 new items, IDs `U1` to `U4` per file (1.4.0's letter), developed with targeted runs (U5):

| Item file | Output (U1) | Action (U2) | `setSize2` (U3) | Counts plot (U4) | New |
|---|---|---|---|---|---|
| ols | Predicted values and Residuals: a missing value, a zero weight and a filter; the columns by row; a covariate removed refills them; unticking removes one | margins plot's data set: window, title, columns, types, a row's values | | | 2 |
| binreg | Predicted probability | effect plot's (a focal factor: Line column) | one legend strip (Lines by a factor): resize keeps the strip | | 3 |
| fracreg | Predicted values and Residuals | margins | | | 2 |
| ordreg | per category (J columns, titles) | margins with panels (Outcome column) | panels: resize scales the panels | | 3 |
| mnreg | per category | effect | panels | | 3 |
| poissonreg | Predicted mean with exposure | margins | | x2 removed: `image_changed` | 3 |
| nbreg | Predicted mean, zero-inflated | effect | | x2 removed: `image_changed` | 3 |
| tobitreg | Linear prediction | margins (`mpStat`) | | | 2 |
| truncatedreg | Linear prediction | effect | | | 2 |
| intreg | Linear prediction | margins | | | 2 |
| panelreg | FE: Linear prediction and Residuals; then BE: the INFO | margins | | | 2 |

**About 37 min per series** (U0's row 9: Output about 1.5 min each, Action 1.2, `setSize2` 1.5, counts 1), so 495 items in all, the suite about 318 and 342 min per series. Under D-6, two more items (ols, binreg), about 2 min.

---

## 12. Phases

Decision 8's phases, with estimates from U0's row 8 and measured times of comparable 1.3.0 phases (from the reports' times: Y4, the jamovi layer, about 4 h; Y5, the click-through items, about 10 h with its UI runs; Y6 about 1.5 h; Y7 about 1 h).

| Phase | Work | Produces | Stops | Effort |
|---|---|---|---|---|
| U0 | Feasibility and exploration | The decisions | The owner settles them (done 2026-12-01) | done |
| U1 | This specification | `IMPROVEMENTS_SPEC.md`, the expected differences, the audit | **Stop 1** | 2 to 3.5 h |
| U2 | The runner: C + A (Section 8.1, 8.2), the column check, the new-window actions, the resize action and size check (D-12), `expected.R`'s positions helper | The runner changes, checked on one item file in both series | The phase's report | 4 to 6 h |
| U3 | `prep_sample()`'s `rows`, `prep_subset()`, every estimator's `positions` (and panel's values, D-3), the boundary mapping; `test-positions.R`, the edge group; **the D-4 reference, pipeline 100** (Section 10.1: `xtreg, fe` and `re` with `predict, xb e u` on both panels, against the module's per-row values under the decision rule, written to `validation/reference/` and `SHA256SUMS`); **the invariance proof, one run** at the end of U3 of the 21 scripts, in lanes, against the committed 1.3.0 outputs (Section 10.2), 74c as D-5 settles | The tests pass; pipeline 100 agrees under the decision rule; every script's outputs identical to 1.3.0's in their classes | The phase's report | 5 to 7 h of work, plus pipeline 100 (about 1 h with its scan and the `SHA256SUMS` lines; Stata's run minutes), plus about 8.5 to 9 h of unattended reruns for the one run (amended at Stop 1; U1 projected two runs, about 17 to 18 h) |
| U4 | The jamovi layer: 14 Outputs, 22 Actions and the guard, `setSize2`, the counts-plot fix (and D-6), the four other new test files, the round-trip cases, the README; risks 14.1 to 14.7 first; targeted UI items for each new control (rule 8 from 1.1.0) | The tests pass; the module builds and installs into 2.7.41 | The phase's report | 8 to 12 h |
| U5 | The 27 items (Section 11.4), item files checked against the list item by item (rule 9 from 1.1.0) | The item files pass in both series | The phase's report | 5 to 7 h |
| U6 | Hardening: the edge rows' review, the auxiliary paths (rejections with Outputs on), the documents | Findings | Stop 2 only if something new appears | 3 to 5 h |
| U7 | Release step 1: version, NEWS, README, documents, the gate's instructions | The pushed release commit | The phase's report | 2 to 3 h |
| U8 | The gate (Section 13) and release step 3 | `release-1.4.0` on `main` | The owner approves the release | about 13 h for the gate |

*Note (release step 3, 2026-12-05):* U8's gate took 11 h 53 min in one run, against the table's about 13 h and Section 21.7's about 12 to 12.5 h (Section 22.1); release step 3 followed (Section 22.2).

One full suite per phase, on its last commit (standing rule 12); every earlier commit backed by its targeted test files and, in U3 and U4, by 74c and script 27 rerun into scratch folders.

---

## 13. The gate (decision 7)

**1.2.1's form**, from a fresh clone of the pushed U7 commit (CLAUDE.md, "Releasing a version", step 2): the setup (`.Rprofile`, `npm ci`, the validation library), `test_local()` pinned and parallel, the stall check, and the full UI suite in 2.7.41 and 28.14. **No pipeline reruns**; the estimators' invariance was proved in U3. The lanes stay available if anything makes a pipeline rerun necessary.

**The standing items** (CLAUDE.md, step 2):
- **(a) The stall check:** one hour of `hold_awake.ps1` and the sampler with a pinned `test_local()` at its start, on the console; no silence over 15 s.
- **(b) The machine preflight:** no Creative Cloud or Killer process; the seven services Manual; `\Launch Adobe CCXProcess` Disabled; `\Adobe Acrobat Update Task`'s state reported (the owner disables it before an evening gate); the top 10 processes by CPU from `Get-Counter`; **the settings check**: no `format` key at any level of `%APPDATA%\jamovi\settings.json` (the 1.3.0 gate's `settings_check.py`), also after each install and after the final restore.
- **(c) The legacy files:** the 28 files copied from `jamovi_dev\` into the gate folder and checked against their SHA-256 values; `uitest/expected.R` alone over the eleven item files, 0 source errors. 1.4.0 saves no new legacy file (none of its items reopens one; D-11 covers 1.3.0's settings headlessly).
- **(d) The `tscon` id** from `hold_awake.ps1`'s log at the time.
- **(e) Batch logs:** no Stata runs in this gate; nothing to copy.
- **(f) Read-backs** through the process handle.

**The projection:** the setup and preflight about 0.5 h; the stall check 1 h, with `test_local()` (about 25 to 30 min: 1.3.0's 23.5 to 28.9 min plus the new files and edge group) inside it; the UI suite about 318 min in 2.7.41 and 342 min in 28.14 (the 1.3.0 gate's 280.6 and 305.2 min plus 37 each); builds, installs and restores about 0.5 h. **About 13 h in all,** within about 12.5 to 14 h.

*Note (U5, 2026-12-04):* on U5's measured runs of the 497 items, the UI suite takes about 300 min in 2.7.41 and about 300 to 325 min in 28.14, so the gate takes about 12 to 12.5 h in all (Section 19.7).

*Note (release step 3, 2026-12-05):* the gate took 11 h 53 min in all: `test_local()` 24.7 min inside the hour's stall check, and the UI suite 295.0 min in 2.7.41 and 306.4 min in 28.14 of `run.log` time, both overnight (Section 22.1, the owner's M4).

**Expected totals,** fixed at U7 from the suite's own output (rule 2 from 1.1.0): the tests and expectations of U6's last suite, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips; 495 items (497 under D-6), their checks counted from the item files at U7.

*Note (U7, 2026-12-04):* fixed in Section 21.7: 1,818 tests and 116,256 expectations (U6's, plus U7's rejection test), 0 failed, 0 errors, 0 warnings, the 8 known skips; 497 items, 6,138 checks and 115 image checks per series.

---

## 14. The risks U4 checks first

Each **[inferred]** until checked, in 2.7.41 and 28.14, with a targeted probe or item before the layer is built on it.

1. **`initInRun` multi-column Outputs in both series:** the J columns appear with their titles; a reopened file keeps them; changing the outcome to one with another number of categories adds or removes columns without misplacing the others (jamovi-traps reports, for 28.x, that values sent with a deletion land one column to the right: `data-io.md`, "Scoping and deletion"). If it misplaces, the fallback is to send the deletion alone: one run that empties, then the next that fills.
2. **An Output whose sample changes with an option:** the cluster with clustered SEs (a row with a missing cluster value empties under Clustered and fills under Robust); the inflation variables with Zero-inflated model; ordreg's Vary variables. Each is in `*fit` (Section 5.2), so each clears and refills.
3. **The Action's guard in syntax mode:** the round trip's fresh session (Section 11.3) and a `syntax_run` item after a click.
4. **`setSize2` in `.init()` with the panel count unknown:** a numeric outcome's five-panel guess, then the real J at `.run()`; the image keeps `.init()`'s size, as today.
5. **A column title that changes with an option** (Transformation of the outcome in Linear and Panel Regression): does jamovi retitle the existing column, or create a new one. Fallback: a fixed title "Predicted values (<dep>)" with the scale in the description.
6. **A stale Output with no values** (a rejection; panel BE and FD): does jamovi empty the column or keep the old values.
7. **`enable:` on an `ActionButton` in 2.7.41:** if it has no effect, a click with the plot off does nothing visible; the fallback is the INFO W19.

---

## 15. Wordings for Stop 1

Every new user-facing string. **All are for the owner at Stop 1.** `{dep}` is the outcome's name (with Transformation of the outcome `ln(dep)` or `asinh(dep)`), `{analysis}` the analysis's title (for example "Linear Regression (Robust SE)").

| # | Where | Text |
|---|---|---|
| W1 | Section label (all eleven) | Save |
| W2 | ols, fracreg: options; panelreg: Residuals | Predicted values; Residuals |
| W3 | ols: varTitle, varDescription | "Predicted values ({dep})", "{analysis}: the fitted values x′b, on the scale of {dep}"; "Residuals ({dep})", "{analysis}: the residuals, {dep} minus the fitted value" |
| W4 | fracreg | "Predicted values ({dep})", "{analysis}: the predicted mean, G(x′b)"; "Residuals ({dep})", "{analysis}: the residuals, {dep} minus the predicted mean" |
| W5 | binreg: option; varTitle; varDescription | Predicted probability; "Predicted probability of {event} ({dep})"; "{analysis}: the predicted probability that {dep} is {event}" |
| W6 | ordreg, mnreg: option; per column | Predicted probabilities; "Predicted probability of {category} ({dep})"; "{analysis}: the predicted probability that {dep} is {category}" |
| W7 | poissonreg, nbreg: option; varTitle | Predicted mean; "Predicted mean ({dep})" |
| W8 | poissonreg, nbreg: varDescription | "{analysis}: the expected count, exp(x′b), at the row's exposure"; with an offset "…, exp(x′b + offset)"; zero-inflated "{analysis}, zero-inflated: the expected count, (1 − π)μ"; with neither an exposure nor an offset "{analysis}: the expected count, exp(x′b)" (the owner, U4's DECISION NEEDED 1 (b), 2026-12-03) |
| W9 | tobitreg, truncatedreg, intreg: option; varTitle | Linear prediction; "Linear prediction ({dep})"; Interval Regression "Linear prediction ({lower}, {upper})", or "({code})" with a bracket code |
| W10 | tobitreg, intreg; truncatedreg: varDescription | "{analysis}: x′b, the mean of the latent outcome"; "{analysis}: x′b, the mean of the outcome without truncation" |
| W11 | panelreg: varTitle, varDescription | "Linear prediction ({dep})", "{analysis}, {estimator}: x′b" (FE: "…: x′b, with the average of the unit intercepts"); "Residuals ({dep})", "{analysis}, {estimator}: {dep} minus x′b" (FE and RE: "…minus x′b and the unit's effect") |
| W12 | panelreg, INFO, BE or FD with an Output ticked | "Linear prediction and residuals are saved for the pooled, fixed-effects and random-effects estimators only, so the columns are left empty." |
| W13 | panelreg, Save section Label | Saved for the pooled, fixed-effects and random-effects estimators |
| W14 | Action buttons (margins, effect) | Open plotted values as data |
| W15 | (not used; reserved) | |
| W16 | Data set titles | "Plotted values: Margins Plot, {analysis}"; "Plotted values: Effect Plot, {analysis}" |
| W17 | Data set column descriptions | Line: "Lines by {variable}" (effect: "Level of {focal}"); Axis: "Horizontal axis: {variable}"; Outcome: "The category of {dep}"; Estimate: "The margin, {ylab}"; Effect: "The effect of {focal}"; SE: "Delta-method standard error"; Lower, Upper: "{ciWidth}% confidence interval, lower bound" / "…, upper bound" |
| W18 | INFO, the plain-R guard | margins: "The plotted values open as a new data set only in jamovi. In R they are in the table of plotted values (mpTable = TRUE)."; effect: the same with "(epTable = TRUE)" |
| W19 | INFO, fallback of risk 14.7 | "Tick Margins plot (or Effect plot) to open its plotted values as data." |
| W20 | NEWS, title and summary | "# raidermetrics 1.4.0" / "Four improvements to how results are delivered, in all eleven analyses, and a fix. No estimate changes, and every new option is off by default." |
| W21 | NEWS, "New in every analysis" | "**Save predictions to the spreadsheet.** A new Save section saves, row by row, the predicted values and residuals (Linear, Fractional and Panel Regression), the predicted probability (Binary), the predicted probability of each category (Ordered and Multinomial), the predicted mean (Poisson and Negative Binomial) or the linear prediction (Tobit, Truncated and Interval). Rows the model did not use are left empty. Panel Regression saves them for the pooled, fixed-effects and random-effects estimators." |
| W22 | NEWS | "**Open plotted values as data.** A button beside each Table of plotted values opens the plot's values as a new data set in a second window, in under a second where the table can take minutes." |
| W23 | NEWS | "**Plots resize better.** A plot with a legend below it or one panel per category scales its panels when resized and keeps its legend's size." |
| W24 | NEWS, "Fix" | "**The plot of observed and predicted counts** (Poisson and Negative Binomial Regression) now redraws when the model changes. In 1.2.0, 1.2.1 and 1.3.0 it kept the first model's predicted line after a change to the predictors, exposure, standard errors, weights or zero inflation; the frequency table beside it was always right." *Widened at Stop 1 (Section 16.3, settlement 5) to name the Q-Q plot and the ROC curve with the counts plot. The added text, drafted in U2 and approved as drafted on 2026-12-02 (Section 16.4):* "**The Normal Q-Q Plot** (Linear Regression) **and the ROC Curve** (Binary Regression) now redraw when Standard Errors is switched to or from Clustered, or the cluster variable is changed. In 1.2.0, 1.2.1 and 1.3.0, when the cluster variable had missing values, they kept the picture of the rows used before the change; the tables beside them were always right." |
| W25 | NEWS, "Changes for existing users" | "All eleven analyses are version 1.4.0. Files saved under 1.3.0 and earlier open with their options and results. In R, the analysis functions gain the arguments mpOpen and epOpen (default FALSE), which open data only in jamovi." |
| W26 | README, "Saving predicted values and residuals" and the paragraph in "Running an analysis in R" | Section 5.9's content: the columns per analysis (Section 5.4's table in words), rows outside the sample left empty, a filter respected, the scale with a transformed outcome; in R, `fit$fitted`, `fit$residuals` and `fit$positions` with the three-line example |
| W27 | README, "Opening plotted values as data" | The button, the data set's columns, and that it works only in jamovi (the table of plotted values is the route in R) |

---

## 16. Decisions for Stop 1

### 16.1 DECISION NEEDED: choices the decisions do not settle

| # | Choice | Options | Recommendation |
|---|---|---|---|
| D-1 | **The Action in the syntax** (Section 3.2) | (a) Leave `mpOpen`/`epOpen` out of the syntax when `FALSE`, through `tl_sourcify()`. (b) Let jamovi write `mpOpen = FALSE, epOpen = FALSE` in every analysis's syntax. (c) `default: false` in the `.a.yaml`, which the compiler would pass to `OptionAction$new()` [verified: source, `compiler.js:224-237`]; but the schema types it `bool`, not a JSON-schema type, and marks it "to deprecate" | **(a).** The syntax stays byte-identical, so `test-legacy-1-1.R` and `-1-2.R` keep passing (under (b) they fail: Section 3.5, i-4) and 11 whole-syntax tests are unchanged. The owner's (i) drops U0's "and jamovi's syntax shows `<name> = FALSE`" |
| D-2 | **`setSize2` and `image$height`** (Section 3.5, s-1) | (a) A fourth stated exception, (iv): the strip images' `$height` is M, `test-diag-headless-2.R`'s `h()` reads `$size$height` (values unchanged), and the protobuf's `heightM`/`heightB` split. (b) `setSize2` only for images without a strip, which defeats decision 3's B | **(a)** |
| D-3 | **Panel's per-row values** (Section 3.3) | (a) Widen (ii): `panelreg_fit()` also returns `fitted` and `residuals` (pooled, FE, RE). (b) Compute them in the layer, against hard rule 6 | **(a)** |
| D-4 | **The unit effect in Panel's residuals** (Section 5.4) | FE: $\hat u_i$ the unit mean of $y - x'b - b_0$, so the residual is the within residual. RE: the BLUP $\lambda_i(\bar y_i - \bar x_i'b)$. Alternatives for RE: the composite residual $y - x'b$ | **As stated,** which should match Stata's `predict, xb` and `predict, e` after `xtreg` (**[inferred]**: not checked against Stata, since 1.4.0 writes no reference; the headless identities check the algebra). The README states the formulas |
| D-5 | **74c and the new fields** (Section 3.5, ii-1) | (a) U3 changes 74c to set aside `positions` (and panel's `fitted`, `residuals`) at the top level of each value, after checking their lengths, the rest compared as before. (b) Run 74c unchanged and accept exactly the enumerated `<names>` leaves, RESULT failing for them only | **(a),** recorded in 74c's header and Section 10.2; its baseline run on `c1ab4b9` first |
| D-6 | **The Q-Q plot's and the ROC curve's `clearWith`** (Section 9.3; Part 2 of U1) | (a) Fix in 1.4.0 with the counts plot: add `seType` and `cluster`; widen (iii); a NEWS sentence; two UI items. (b) Fix without new items. (c) Leave them | **(a)** |
| D-7 | **The headless `clearWith` test's rule** (Section 9.4) | (a) Every image covers its fit options; the margins, effect and counts plots also cover their tables'. (b) Literally "covers its table's" for all, failing for `qqPlot` (`normTests`) and `rocPlot` (`ciWidth`) by design | **(a)** |
| D-8 | **Negative probabilities in ordreg's columns** (Section 5.6) | (a) The values as computed. (b) Clipped at 0 | **(a)** |
| D-9 | **Panel BE and FD with an Output ticked** (Section 5.4) | (a) No values and the INFO W12, plus the Label W13. (b) Hide the Save section's controls for BE and FD (not possible: an `Output` control's `enable:` is untested, and the box cannot be disabled) | **(a)** |
| D-10 | **Edge rows in a new group with its own fixture** (Section 11.2) | (a) A new group "outputs", P01 to P08. (b) Rows in the existing fixtures | **(a):** existing fixtures stay byte-identical |
| D-11 | **A legacy test for 1.3.0** | (a) `test-legacy-1-3.R` against `release-1.3.0`. (b) None | **(a),** as 1.3.0 added `test-legacy-1-2.R` |
| D-12 | **The runner's resize action and size check** (Section 8.5) | (a) In U2, with the column and new-window checks. (b) Leave the `setSize2` items to screenshots | **(a):** decision 9's `setSize2` items need them; decision 8's U2 list does not name them |
| D-13 | **The Save section** (Section 5.3) | (a) A last CollapseBox "Save", as jmv's Linear Regression. (b) The Output checkboxes inside existing sections | **(a)** |
| D-14 | **The Action's placement** (Section 6.1) | (a) Right after each Table of plotted values, enabled with its plot. (b) At the end of the Plots section | **(a)** |
| D-15 | **Per-category keys** (Section 5.7) | (a) The category's position. (b) The category's label | **(a):** fewer deletions when the outcome changes; risk 14.1 checks both behaviors |

### 16.2 Other choices a careful reader could have made differently

- **Internal names** (the decision budget, standing rule 4): `predictOV`, `residsOV`, `probOV`, `probsOV`, `meanOV`, `xbOV`, `mpOpen`, `epOpen`; the sample's field `rows` and the estimators' `positions`; `dl_in_jamovi()`, `dl_open_action()`; the new test files' names; item IDs `U1` to `U4`.
- **Fractional Regression's residuals computed in the layer** from the outcome and `fitted`, not returned by the estimator, to keep (ii) to the positions field.
- **ols's and binreg's new `&fit` anchors** on their first Output element.
- **The invariance proof's list:** the 21 scripts that load the package, without `mc_parallel_check.R` and without 74 and 74b.
- **The guard's test:** `.getSessionTemp()` in a `tryCatch()`, rather than reading `private$.resourcesPathSource`.

### 16.3 Stop 1: the owner's settlements (2026-12-01)

The owner approved this specification on 2026-12-01 with these settlements, recorded verbatim from the U2 prompt:

> 1. **D-1 to D-15 as recommended,** except D-4 (item 2).
> 2. **D-4, the panel unit effects and residuals, gets a Stata check.** The FE and RE columns are the only new numbers in 1.4.0, so "inferred" is not enough. In U3, a new reference script, with the next free pipeline number, fits `xtreg, fe` and `xtreg, re` on `sim_panel` (and the unbalanced panel), runs `predict` with `xb`, `e` and `u`, and compares the module's per-row values at tight tolerances (rule 5 from 1.1.0). It settles FE's intercept convention ("with the average of the unit intercepts"). Its batch logs are scanned for the serial number before deletion. Section 10's "no new references" is amended accordingly.
> 3. **U3's invariance proof is one run,** at the end of U3, of the 21 scripts that call the estimators, compared against the committed 1.3.0 outputs as a gate compares them, in lanes. A second run is made only if a later phase changes estimator code. This replaces the phase table's two runs.
> 4. **D-6 (a):** the Q-Q plot and the ROC curve are fixed in 1.4.0, with two items.
> 5. **The wordings are approved as written,** with two notes:
>    - W24 (the NEWS fix) is widened to name the Q-Q plot and the ROC curve with the counts plot;
>    - W18 names R, which is accepted because the Notice appears only in plain R.
> 6. **The push of `634d8be`** is approved (Part 0).

**Where each is applied:**
- **1:** the body was written to the recommendations (Section 2.3), so D-1, D-2, D-3 and D-5 to D-15 change nothing in it. With D-6 (a) the conditional counts read as settled: 29 new UI items (Section 11.4), 497 in all (Section 13), and exception (iii) covers the three plots.
- **2:** Section 10.1 (rewritten: pipeline 100) and the phase table's U3 row. The settlement names `xtreg, re`; Section 10.1 fits `xtreg, re sa`, the module's random effects (PANEL_SPEC.md, PD3), which the owner settled in U2 (Section 16.4).
- **3:** Section 10.2 and its projection, and the phase table's U3 row.
- **4:** nothing to change in the body, which was written to D-6 (a).
- **5:** W24 in Section 15, with the added text drafted in U2 and approved there (Section 16.4); W18 unchanged.
- **6:** `634d8be` was pushed at the start of U2 (`git ls-remote origin dev-1.4` showed it, 2026-12-01).

### 16.4 U2: the owner's settlements (2026-12-02)

U2 stopped before its suite and commit with four points for the owner (U2's report, `jamovi_dev\reports\2026-12-02_0239_U2.md`, DECISION NEEDED 1 to 4; the path corrected in U3, 2026-12-02, where it had lost its backslashes). The owner settled them on 2026-12-02, verbatim:

> All four approved as recommended: (1) the echo rule, (2) the pacing changes with the CLAUDE.md line, (3) W24 as drafted, (4) xtreg, re sa on both panels.

**Where each is applied:**
- **(1) The echo rule:** Section 8.6, point (a), narrows Section 8.1: C sets aside an option the panel sends with the value it already holds (`uitest/lib/unrequested.mjs`, `PanelTracker`).
- **(2) The pacing changes:** Section 8.6, point (b): an Output option is compared by its `value`, and for `open_data` an option requested true and answered false is the action done. CLAUDE.md's "The pacing of option changes" gains the line.
- **(3) W24:** the added text in Section 15, as drafted.
- **(4) `xtreg, re sa`:** Section 10.1, on `sim_panel` and `sim_panel_unbal`.

---

## 17. U3 result (2026-12-02)

U3 ran in the main clone on `dev-1.4`, from 11:20 AM to the evening of 2026-12-02 (US Central). It pushed `2dca3cd` (U2) at its start, and made two commits, neither pushed: the code, `170392b` ("1.4.0: U3, positions in every estimator, pipeline 100"), and this record. Its report is `jamovi_dev\reports\2026-12-02_*_U3.md`; a first report, `2026-12-02_1233_U3.md`, stopped in Part 3 with the DECISION NEEDED below.

### 17.1 The positions

**The code** (Section 5.5, as written):
- `prep_sample()` returns `rows = unname(which(keep))`, and `prep_subset()` subsets it with every other field.
- Every estimator returns its final sample's rows as `positions`, the last element of its value:
  - `ols_fit()`, `binreg_fit()`, `fracreg_fit()`, `mnreg_fit()` and `ordreg_fit()` (both models);
  - `countreg_fit()`: plain, zero-inflated, and the zero-inflated boundary, whose positions map back through the zero-inflated sample (`rows_sample`);
  - `limreg_fit()` and `panelreg_fit()`.
- **Section 5.5's equalities are asserted in the code** with `stopifnot()`:
  - the zero-inflated `rows_sample` equals `s$rows`;
  - the interval outcome's row ids equal `s$rows` after the open-level drop;
  - panel's local `rows` equals `s$rows` before the sort, and both are sorted together.
- **Panel Regression's per-row values** (D-3, Section 5.4). Pooled, FE and RE also return `fitted` and `residuals`; BE and FD return neither. They come from a new `panelreg_row_values()` (`R/panelreg_estimators.R`), so the functions pipeline 74 traces keep their bodies:
  - the fitted value is x′b with the reported intercept; for FE that intercept is b₀ = ȳ − x̄′b;
  - the residual is y − x′b − λᵢ ēᵢ, where ēᵢ is unit i's mean of y − x′b, with λᵢ = 1 for FE and 1 − (1 − θᵢ)² for RE.

**The tests:**
- `test-positions.R` (Section 11.1): 9 tests. They cover:
  - every analysis and drop path;
  - the zero-inflated boundary;
  - panel's shuffled rows for all five estimators;
  - a placement check: a refit on `data[positions, ]` gives the same per-row values;
  - pooled against `lm()`.
- The edge group **outputs** (Section 11.2, with the note there): 18 tests and 101 cells, in 93 RESULT and 8 REJECT. Every REJECT is the module's existing behavior:
  - Panel RE and BE refuse weights (P01, P03);
  - ZINB with weights, and on P05: `inflation_not_identified`, as rows G07 and G15j;
  - Truncated on P07: `dep_beyond_truncation`.
- **Row ii-6** (Section 3.5, the owner's option (a), 2026-12-02). The first full suite found four tests that compare a whole estimator value, which row ii-3 had said none did; every failure named only `positions`. The two `names()` literals gained `"positions"`. The M3p and O3 stored-fit comparisons now set `positions` aside by name, after a check of its length; their fixtures are unchanged.
- **Targeted runs**, each with `test-ascii.R` and 0 failed, 0 warnings:

| Run | Tests | Expectations |
|---|---|---|
| `test-positions.R` | 12 | 212 |
| The edge group | 21 | 825 |
| Row ii-3's seven files | 76 | 1,709 |
| Row ii-6's four files | 74 | 5,259 |

- **The full suite** on the final code, pinned with 16 workers, from 1:01 to 1:25 PM (24.4 min):
  - **1,795 tests, 113,666 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips;**
  - against 1.3.0's 1,768 tests and 112,584 expectations: 27 more tests (9 in `test-positions.R` and 18 in the edge group).
- **The tracer check of 74 and 74b** (Section 10.2): each script's 5 patterns find one step each, and all 8 traced functions are present.

### 17.2 Pipeline 100 (Section 10.1)

**The files:**
- `validation/100_stata_panel_predict.do`: `regress`, `xtreg, fe` and `xtreg, re sa` on `sim_panel` (900 rows) and `sim_panel_unbal` (829 rows), on script 70's default model;
  - `predict` with `xb`, `e` (pooled: the residuals) and `u`, per row with household and year;
  - `e(sigma_u)`, `e(sigma_e)`, θ and `_cons` recorded;
  - plain `xtreg, re` on the balanced panel, for information.
- `validation/100b_compare_panel_predict.R`: the module's values placed by `positions`, every row matched one to one by household and year.
- **The reference,** `validation/reference/stata_panel_predict.dta`, with 16,532 per-row values and 41 fit values. It is recorded in `SHA256SUMS` (`e9039d02…`; 310 entries).
- **The outputs:** `100_stata_panel_predict.log`, `100b_compare_panel_predict.csv` and `100b_panel_predict_info.csv`.

**Timing** (rule 16): the slowest block, the unbalanced panel's `re sa` with its three predictions and the export, took 0.69 s.

**The result:** **33 of 33 judged values within the rule** (relative 10⁻⁶, or absolute 10⁻⁸ where |Stata| < 10⁻⁶), in Stage A and Stage B. That is 16 per-row quantities and 17 fit values. Stage B's CSVs were byte-identical to Stage A's. The largest differences, by quantity (relative):

| Panel | Pooled `xb`, `e` | FE `xb`, `e`, `u` | RE `xb`, `e`, `u` |
|---|---|---|---|
| Balanced | 7.6e-14, 3.3e-11 | 3.1e-16, 3.2e-13, 1.1e-13 | 4.7e-14, 3.4e-11, 5.6e-12 |
| Unbalanced | 3.4e-13, 1.2e-10 | 4.9e-16, 6.4e-13, 1.2e-13 | 7.9e-14, 1.1e-11, 1.9e-11 |

**The variance components** (Stata's; the module agrees within 6e-15):

| Panel | FE σ_u, σ_e | RE σ_u, σ_e | RE θ |
|---|---|---|---|
| Balanced | 3.88673, 3.44720 | 2.22253, 3.44720 | 0.465026 |
| Unbalanced | 4.55408, 3.55127 | 2.55120, 3.55127 | min 0.187847, max 0.505925 (5%, 50%, 95%: 0.298513, 0.428744, 0.505925) |

- **FE's intercept convention is settled:** the module's linear prediction, with b₀ = ȳ − x̄′b (the average of the unit intercepts), equals Stata's `xb`, which includes its `_cons`, within 5e-16 on both panels, and the two `_cons` agree within 3e-16. **W11's wording holds,** unchanged.
- **The unit effect:** after `re sa`, Stata's `predict, u` equals the module's λᵢ(ȳᵢ − x̄ᵢ′b) within 1.9e-11.
- **Plain `re` against `re sa` on the balanced panel** (information only, as Section 10.1 expects): σ_u, σ_e and θ agree within 5e-16 and `_cons` within 1.5e-12, and the per-row `xb`, `e` and `u` agree within 1.1e-13 absolute.
- **The serial-number scan** covered the three batch logs (the timing, Stage A and Stage B):
  - serial number and banner line: 0 files;
  - licensee and organization: only the files that already name the author, as at the 1.3.0 gate.

  The logs were then deleted. The committed log shows the full home path, as the 1.3.0 logs 95 to 97 do.

### 17.3 The invariance run (Section 10.2)

**The setup:**
- **The commit:** `170392b`.
- **The comparison base:** `release-1.3.0`'s `validation/`, from `git -c core.autocrlf=false archive` (854 files), and the 1.3.0 gate's own three 74c CSVs.
- **The library:** a validation library built for the run in 72.1 s.
- **The lanes:** three, each step into its own `RAIDERMETRICS_REF_DIR` under `jamovi_dev\u3_work\runs\`, ports 12101 to 12103, at most two Monte Carlo steps at once. No do-file runs, so there was no junction.
- **Rule 16:** script 54 on 2 replications took 57 s, so about 3.6 h alone; projected 5.5 to 6.1 h under load, and about 6 to 7 h for the run.
- **The expected differences,** written before the launch (rule 7 from 1.1.0): every output byte-identical, and 74c's three CSVs byte-identical to the 1.3.0 gate's, with 152 fields set aside by D-5.

**The result: 21 of 21 scripts ok, no rerun, and every output byte-identical to `release-1.3.0`.**
- Every comparison found its expected number of files, 0 DIFF and 0 files without a counterpart.
- **74c:** its three CSVs are byte-identical to the 1.3.0 gate's, with the RESULT line "every element identical(), the margins within the R3 class". `74c_set_aside.csv` records 152 fields in 112 cases (positions 112, fitted 20, residuals 20), every length as expected.
- **stderr:** empty, except 34's and 35b's single warning-summary line (CLAUDE.md).
- **After each step:** the namespace check passed (04 and 11 predate the validation library), and `git status` was clean.

| Lane | Scripts in order | Start | End | Wall |
|---|---|---|---|---|
| 1 | 54 | 1:29 PM | 8:54 PM | 445.9 min |
| 2 | 35, 35b, 34, 55, 27, 04, 11 | 1:29 PM | 8:44 PM | 435.8 min |
| 3 | 99, 25, 26, 98, 94, 49, 42, 18, 61, 74c, 73, 86, 67 | 1:29 PM | 7:37 PM | 368.7 min |

| Script | U3 (s) | 1.3.0 gate (s) | | Script | U3 (s) | 1.3.0 gate (s) |
|---|---|---|---|---|---|---|
| 04 | 11.7 | 14.5 | | 49 | 319.7 | 494.3 |
| 11 | 6.8 | 8.7 | | 54 | 26,753.6 | 29,171.1 |
| 18 | 388.9 | 351.2 | | 55 | 4,225.1 | 3,873.7 |
| 25 | 3,924.7 | 4,088.3 | | 61 | 125.4 | 140.9 |
| 26 | 3,223.7 | 3,954.3 | | 67 | 58.0 | 62.6 |
| 27 | 12.3 | 29.8 | | 73 | 85.9 | 90.6 |
| 34 | 2,234.2 | 2,387.5 | | 74c | 76.2 | 110.8 |
| 35 | 18,752.2 | 15,929.7 | | 86 | 75.4 | 86.4 |
| 35b | 890.4 | 960.7 | | 94 | 543.3 | 551.2 |
| 42 | 223.1 | 357.1 | | 98 | 1,032.9 | 1,066.5 |
| | | | | 99 | 12,018.3 | 9,337.8 |

**Against the projection:**
- **The scripts:** 74,981.8 s in all (20.8 h), against the 73,068 s (20.3 h) of Section 10.2.
- **The run:** 7.43 h of wall time, against Section 10.2's 8.5 to 9 h and U3's own 6 to 7 h.
- **Script 54,** the bound, took 7.43 h: more than the one-case timing's 5.5 to 6.1 h under load, and less than the 1.3.0 gate's 8.1 h. 35 and 99 ran slower than at the gate. They ran side by side in the two Monte Carlo slots for the whole of 99's run (3.3 h). The cause was not investigated.

**The session:** `hold_awake.ps1` ran for the whole run. Its 5,336 rows show one session, disconnected throughout (no UI run was part of U3), and no silence over 7 s. It, the heartbeat and every lane were stopped at the end, and no process of the run was left.

### 17.4 Corrections to this specification found in U3

- **Section 3.5, row ii-3:** wrong for four tests. Row ii-6 was added, the owner's (above).
- **Section 11.2:** P02 runs in 13 columns, not 16; P06 is two rows. A dated note there.
- **Section 16.4:** U2's report path had lost its backslashes. Corrected.
- **W11:** confirmed by pipeline 100, so unchanged.

---

## 18. U4 (2026-12-02 and 03): the jamovi layer, as built; stopped before its suite and commit

U4 ran in the main clone on `dev-1.4`, from 10:48 PM on 2026-12-02 (US Central). It pushed `13620c0` (U3) at its start. It stopped before Part 5's full suite and Part 6's commit, with four points for the owner (its report, `jamovi_dev\reports\2026-12-03_*_U4.md`, DECISION NEEDED 1 to 4): three choices that change user-visible text, and one finding of risk 14.6. The working tree holds everything below.

### 18.1 The risks (Section 14), checked first

Checked in 2.7.41 and 28.14 on a build of the layer drafted for all eleven analyses, with U2's runner (`u4_work\risk_items.yaml`, 9 items) and, for risk 7, a `uitest/probe.mjs` step that reads the buttons' DOM (`u4_work\probe_enable.mjs`). Every risk is **[verified: test]** in both series.

| Risk | What was checked | 2.7.41 | 28.14 |
|---|---|---|---|
| 14.1 multi-column Outputs | Ordered Regression: five columns with their titles; the outcome to `f1` (3 categories) and back, every column read by name; saved and reopened. Multinomial Regression: four columns, then three. The deletion of keys sent with the other columns' values misplaced nothing (jamovi-traps' 28.x warning did not apply) | pass | pass |
| 14.2 a sample that changes with an option | the cluster variable missing at row 5: filled under Robust, empty under Clustered; an inflation-only covariate missing at row 7: filled, then empty with the zero-inflated model; Ordered Regression's Vary across thresholds refills the columns | pass | pass |
| 14.3 the guard in syntax mode | the Action's window (title, columns, rows, types, values), then the syntax after the click run in R (`syntax_run`): the call runs through the guard | pass | pass |
| 14.4 `setSize2` with the panel count unknown | a Continuous outcome of 3 categories, one panel per category: the image keeps `.init()`'s five-panel guess (M 500 x 1100, B 0); Lines by `f1`: M 500 x 400, B 0 x 50 | pass | pass |
| 14.5 a title that changes with an option | Transformation of the outcome to IHS: jamovi renames the column "Predicted values (y)" to "Predicted values (asinh(y))"; no second column | pass | pass |
| 14.6 a stale column with no values | Panel Between: the INFO W12, the columns kept with their titles and emptied. **A rejection** (ln of an outcome at or below 0): the column is emptied and **renamed to its option's label**, "Predicted values" (DECISION NEEDED 4) | pass | pass |
| 14.7 `enable:` on an ActionButton | with the plots off both buttons are `aria-disabled="true"`; with Margins plot ticked only the first is enabled (greyed and blue in the screenshots) | pass | pass |

**Findings made on the way:**
- **A single column's title must be set at every run.** jmvcore 2.7.35's `ResultsElement$fromProtoBuf()` restores only an element's state [verified: source], so a single Output's title comes from its `varTitle` whenever jamovi creates the analysis again. Set only when the values are written, the title would fall back to the option's label after an option outside the fit's changed. The layer sets the title and description at every run, the values only while the column is not filled; risk 14.2's confidence-level step confirms the title is kept.
- **A computed variable of whole numbers is Nominal in jamovi,** so `.init()` reads its levels (risk 14.4's first run drew 3 panels); the item copies it to a Continuous column.

### 18.2 The layer

**Shared, in `R/diag_layer.R`** (every analysis reaches it through `dl_init()` and `dl_run()`):
- **`setSize2`** (Section 7, decision 3): `dl_init()`'s `size()` calls `img$setSize2(500, M, 0, B)`, with B = `plot_legend_px()` (the strip) and M = `plot_image_size()` − B, so M + B is 1.3.0's size. With B = 0 the private fields equal `setSize()`'s.
- **The Action** (Section 6): `dl_action()` is called in `dl_margins()` and `dl_effect()` after the state and the table. With the option TRUE:
  - inside jamovi, `dl_plot_data()` builds the data set from the state's rows (Line, the axis variable, Outcome, Estimate or Effect, SE, Lower, Upper; text as factors; `ok`-false rows missing; `jmv-desc` descriptions W17; the " (variable)" suffix), and `dl_open_action()` calls `perform()` with the title W16;
  - in plain R the guard `dl_in_jamovi()` (`.getSessionTemp()` in a `tryCatch()`) is FALSE, and the INFO W18 is added instead.
- **The Outputs** (Section 5): `dl_run_outputs()`, last in `dl_run()`, so a rejection writes nothing.
  - `dl_output1()` sets a single column's title and description at every run, and its row numbers (`rownames(self$data)[fit$positions]`) and values while `isNotFilled()`.
  - `dl_output_multi()` writes keys "1" to "J" with `set()`, one `setRowNums()`, and `setValues(key = )` per category.
  - `dl_outputs_panel()` handles pooled, FE and RE (W11), and for BE and FD the INFO W12 with the titles kept and no values.
- **`R/terms_layer.R`:** `tl_sourcify()` returns "" for `mpOpen` and `epOpen` while FALSE (D-1).
- **The headers** `R/*.h.R` were regenerated by `jmvtools::prepare()`; `jamovi/0000.yaml` is unchanged. **No estimator, `prep_sample()` or `prep_subset()` changed:** under `R/` only `diag_layer.R`, `terms_layer.R` and the eleven headers.

**Per analysis** (all eleven: `.a.yaml` version `1.4.0` (Section 4), `mpOpen` and `epOpen` (Action, `open`) and the Output options appended after the last option, so every existing argument keeps its position; `.u.yaml` an `ActionButton` after each Table of plotted values, `enable: (marginsPlot)` or `(effectPlot)`, and a last CollapseBox "Save"; `.r.yaml` the Output elements):

| Analysis | Outputs (Section 5.1) | Column (Section 5.4), title and description | `clearWith` (Section 5.2) | Other |
|---|---|---|---|---|
| ols | `predictOV`, `residsOV` | `fit$fitted`, `fit$residuals` on the scale fitted; W3, "{dep}" as ln(y) or asinh(y) | new `&fit` (9 options) on `predictOV` | `qqPlot` gains `seType`, `cluster` (D-6) |
| binreg | `probOV` | `fit$fitted`; W5 with `fit$fit$event$level` | new `&fit` (10) | `rocPlot` gains `seType`, `cluster` (D-6) |
| fracreg | `predictOV`, `residsOV` | `fit$fitted`; y at the positions − fitted, from the converted outcome; W4 | `*fit` | |
| ordreg | `probsOV` (`initInRun`) | `fit$fitted` per category, negative values as computed (D-8); W6 | `*fitOptions` | |
| mnreg | `probsOV` (`initInRun`) | `fit$fitted` per category; W6 | `*model` | |
| poissonreg, nbreg | `meanOV` | `fit$fitted`; W7, W8 (exposure or none, offset, zero-inflated) | `*fit` | `countsPlot`: `clearWith: *fit` (decision 10) |
| tobitreg, truncatedreg | `xbOV` | `fit$fitted`; W9, W10 | `*fit` | |
| intreg | `xbOV` | `fit$fitted`; W9 "(lower, upper)" or "(code)", W10 | `*fit` | |
| panelreg | `xbOV`, `residsOV` | pooled, FE, RE: `fit$fitted`, `fit$residuals`, W11; BE, FD: none, W12 | `*fit` | the Save box's Label W13, after the Output controls |

### 18.3 The tests

Each new and changed file was run alone with `test-ascii.R`, with 0 failed, 0 errors, 0 skips and 0 warnings (rule 11 from 1.1.0):

| File | New or changed | Tests | Expectations |
|---|---|---|---|
| `test-outputs.R` | new (Section 11.1): every analysis's columns against the fit, filtered row names, the titles and descriptions, Panel's identities and BE/FD, Ordered Regression's negative probabilities (test 549's `cross` case), `isNotFilled()` through jmvcore's `fromProtoBuf()`, and the README's block run as printed | 10 | 252 |
| `test-plot-data.R` | new: the data set against the state, for both plots of all eleven analyses (`syntax_cases_120()`'s settings) | 4 | 403 |
| `test-action-guard.R` | new: plain R, both Actions TRUE in all eleven: no error, W18, every table identical, no item added; the syntax names a TRUE Action and leaves out a FALSE one (D-1) | 3 | 126 |
| `test-image-clearwith.R` | new (Section 9.4, D-7 (a)): all 27 images hold their fit options, the margins, effect and counts images their table's list; the Outputs' lists equal the fit options | 2 | 70 |
| `test-legacy-1-3.R` | new (D-11 (a)): 1.0.0's to 1.3.0's 61 settings run by `release-1.3.0`'s own package, every table identical, none added, no Action in the syntax | 1 | 1,403 |
| `test-syntax-roundtrip.R`, `helper-syntax-roundtrip.R` | changed (Section 11.3): `syntax_cases_140()`, both Actions TRUE in 1.2.0's eleven plot settings (72 settings in all); a test that 1.4.0's arguments are set away from their defaults | 4 | 822 |
| `test-diag-headless-2.R` | changed (D-2, row s-1): `h()` reads `$size$height`; values unchanged | 6 | 714 |
| `helper-edge-matrix.R` (which the five `test-edge-outputs-*.R` files run) | changed (Section 11.2's note): each RESULT cell run again with its Output ticked; the column's row numbers hash to the fixture's `rows_hash` (BE and FD: none); the fixture unchanged | 18 | 911 (U3: 818; 93 cells checked) |

**Changed existing expectations:** only row s-1's (`test-diag-headless-2.R`'s `h()`), whose values are unchanged. **Not yet run:** the full suite (Part 5), which waits for the owner's decisions.

### 18.4 The UI items (Section 11.4's U1 and U2)

The targeted item for each new control (rule 8 from 1.1.0) is Section 11.4's U1 (the Output) and U2 (the Action) in each of the eleven item files: 22 items. U3 (`setSize2`), U4 (the counts plot) and D-6's two items are U5's. Each file's sources are in its `fits:` section, named `u_*`: the columns through `per_row()` and `at_row()` on the fit's positions; the data sets through the analysis's plot context (`*_plot_context()`, `plot_margins_data()`, `plot_effect_data()`), as 1.2.0's items do.

- **The dry parse** (`run.mjs --dry`): 490 items, 6,096 checks and 93 image checks (U2: 468, 5,979 and 93); no unknown action or check, no source error.
- **The targeted run in 2.7.41** (`--items U1,U2` over the eleven files, 11:53 PM to 12:13 AM, 19.8 min): 112 of 117 checks. The 5 failures were the items' faults:
  - ols U1's `set_cells` took one row, `[3]`, where the action takes a range, `[3, 3]`, so the zero weight was never typed;
  - nbreg U2's sources used Robust SEs, but Negative Binomial Regression's default is model-based (`oim`).

  Both were fixed in the item files, and both items passed in the whole-file runs below.
- **The four whole files in 2.7.41,** each compared row for row with the 1.3.0 gate's run 3 of the same file (`u4_work\tools\compare_results.py`, by item, step, check, kind, target and expected value):

| File | Checks | Existing rows (the gate's) | New rows | Time |
|---|---|---|---|---|
| ols | 478 of 478 | 464, identical, all pass (464) | 14 | 25.9 min |
| binreg | 374 of 374 | 364, identical (364) | 10 | 20.2 min |
| poissonreg | 828 of 828 | 819, identical (819) | 9 | 37.7 min |
| nbreg | 889 of 889 | 880, identical (880) | 9 | 41.0 min |

  Every run's restore was identical, with 0 unrequested changes, 0 helper gaps over 2 s and 0 page errors. ols's one change without a request is the known one (item 9, step 4). The counts-plot, ROC and Q-Q items are among the identical rows (Section 3.5, rows iii-2 and iii-3).
- **28.14:** the risk items only (Section 18.1). The new items' runs in 28.14 are U5's, which ends with every item file passing in both series.

### 18.5 Builds, installs and the environment

| Build | Series | `Built:` (UTC) | `.jmo` entries |
|---|---|---|---|
| Part 1, the layer as drafted | 2.7.41 | 2026-12-03 05:07:51 (before: 2026-12-02 07:45:31, U2's) | 54 |
| Part 1 | 28.14 | 2026-12-03 05:24:10 (R 4.6.0) | 55 (`README.md` under R 4.6) |
| Part 4, the final tree | 2.7.41 | 2026-12-03 05:52:54 | 54 |

- **Each build:** "Module installed successfully" (2.7.41's one `DeprecationWarning` is jamovi's own), the stamp changed, only `raidermetrics` under `R/`, no development-only file, no `temp/` left behind.
- **Copies aside:** before the first build, `raidermetrics_1.3.0.jmo` (SHA-256 `5181b588…`, release step 3's) was copied to `u4_work\jmo_aside\`, as was the 28.14 build before the last.
- **Left installed:** the 2.7.41 build of the final tree. Nothing under `R/`, `jamovi/`, `data/` or `inst/`, and neither `NEWS.md` nor `README.md`, changed after it.
- **`%APPDATA%\jamovi`:** snapshotted at 11:07 PM (1,579 files) and restored at 2:19 AM, identical; `modulesChanged` lists the build's files.
- **The settings check** (no `format` key at any level of `settings.json`) passed before the first install, after each install and at the end.
- **The session:** `hold_awake.ps1` ran from 11:07 PM to 2:19 AM. Its 2,306 rows show session 1 throughout, Console, Active, desktop `Default`, LogonUI `False`, and the largest gap was 6 s.

### 18.6 The owner's decisions, the full suite and the commit (2026-12-03)

*Added 2026-12-03; Sections 18.1 to 18.5 keep what was true when U4 stopped.* The owner settled U4's four points on 2026-12-03: **1 (b)**, a fourth W8 variant with neither an exposure nor an offset, "{analysis}: the expected count, exp(x′b)" (Section 15, W8); **2 (a)**, Panel Regression's columns under BE and FD keep W11's titles, emptied; **3 (a)**, the Actions' R descriptions as built; **4 (a)**, a rejection leaves a single column emptied under its option's label.

- **The change:** `dl_run_outputs()` in `R/diag_layer.R` gives the base W8 text only with an exposure, and the new variant with neither (one line added); `test-outputs.R` gains that case. The search for W8's wording (standing rule 3) found it only in `R/diag_layer.R`, `test-outputs.R` and Section 15; no UI item reads the description.
- **Rerun:** `test-outputs.R` alone with `test-ascii.R`: 10 tests, 258 expectations (from 252), 0 failed, 0 errors, 0 skips, 0 warnings. The 2.7.41 build of the final tree, `Built: 2026-12-03 19:49:42 UTC`, 54 entries, listing identical to Section 18.5's Part 4 build; then the U1 items of poissonreg and nbreg in 2.7.41 (the Output's column, the only items on the changed code path), 1 of 1 check each, PASS. `%APPDATA%\jamovi` snapshotted before the install and restored after, identical (1,579 files); the settings check passed before and after.
- **The full suite** (Part 5), pinned and parallel with 16 workers, 1:57 to 2:22 PM, 25.4 min: **1,816 tests, 116,196 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, exactly the 8 known skips (standing rule 5).
- **Left installed:** the 2.7.41 build above.
- **The commit:** "1.4.0: U4, the jamovi layer (Outputs, Actions, setSize2, plot fixes)", on `dev-1.4`, not pushed.

---

## 19. U5 (2026-12-03 and 04): the click-through items

U5 wrote the seven items that Section 11.4 left to it, ran all eleven item files in both series, and compared every file with the 1.3.0 gate's run of the same file: run 3 for 2.7.41, run 4 for 28.14. Two things went wrong in 28.14:
- mnreg's run failed at its new item U3, in the runner's `resize_image`;
- U5 stopped with DECISION NEEDED, and the owner approved a runner fix on 2026-12-04 (Section 19.3).

Every item file then passed in both series, with every existing check identical to the gate's. Nothing under `R/`, `jamovi/`, `tests/`, `validation/` or `DESCRIPTION` changed, and `uitest/expected.R` was not changed.

### 19.1 The seven items

| File | Item | What it checks |
|---|---|---|
| binreg | U3 | the margins plot with Lines by f1: `image_size` M 500 × 400, B 0 × 50, at the default size and after a resize of 5 keys each way (50 px) |
| ordreg | U3 | the margins plot with one panel per category: M 500 × 1100, B 0; resized 5 keys |
| mnreg | U3 | the same as ordreg U3: M 500 × 880 |
| poissonreg | U4 | the counts plot redraws when x2 leaves the model (decision 10); Predicted % from the fit `u_f4` |
| nbreg | U4 | the same, NB2 |
| ols | U4 | the Q-Q plot redraws on Robust → Clustered → Robust (D-6); `cluster_id` emptied at rows 1 to 50, so that the sample changes under Clustered; N and the Shapiro–Wilk z each way |
| binreg | U4 | the ROC curve redraws on OIM → Clustered → OIM (D-6); N and the area's SE each way |

- **The values:** every expected value comes from an R source in the item file's `fits:` section, named `u_*`.
- **The item IDs** continue each file's 1.4.0 numbering, so D-6's items are U4 in ols and binreg.
- **The IDs against Section 11.4's list:** checked item by item (rule 9 from 1.1.0).
- **The dry parse** (`run.mjs --dry`): 497 items, 6,138 checks and 115 image checks, against U4's 490, 6,096 and 93; `image_size` counts as an image check. 0 source errors. The totals were the same after the runner change.
- **The targeted run in 2.7.41** (2:50 to 3:02 PM on 2026-12-03, `--items U3,U4`): 42 of 42 checks passed. In the two D-6 items, step 3's image came back to step 1's PNG hash exactly.

### 19.2 2.7.41

The first series ran from 3:02 to 8:01 PM on 2026-12-03, with the runner as U2 built it. All eleven files passed.

**The comparison with the gate's run 3** (`u5_work\tools\compare_results.py`): every file's existing rows were identical, matched by item, step, check, kind, target and expected value, with nothing found only in one run or only in the other.

**The reruns with the fixed runner:** after the fix in Section 19.3, the three files that use `resize_image` (ordreg, mnreg and binreg) were run again whole on 2026-12-04, after the 2.7.41 build was reinstalled (Section 19.5):
- ordreg and mnreg, 11:22 AM to 12:20 PM;
- binreg, first from 12:20 PM. It ended `NOT RUN` at 12:41 PM, with its 378 recorded checks all passing, when an RDP connection took the session over (12:41:46 PM) and left it disconnected (12:41:57 PM).
- U5's rule for a session change is to stop. The owner approved a rerun once the session was back on the console (`awake.csv`, Console from 1:26:58 PM), and binreg ran whole from 1:27 to 1:49 PM.

The three whole runs passed, their existing rows identical to the gate's run 3. U3, step 2 was one paced change answered in 1.7 to 2.1 s, with no retry and no refocus.

### 19.3 28.14, and the runner fix

**The first series** started at 8:04 PM on 2026-12-03:
- The first seven files passed, identical to the gate's run 4: truncatedreg, tobitreg, poissonreg, panelreg, ordreg, ols and nbreg.
- mnreg failed 579 of 581 checks. Both failures were in U3, step 2: `resize_image: no analysis request followed the keys`.
- The session was unchanged, the focus check had passed, and `messages.csv` shows no message at all after the keys.
- Three diagnostic runs of mnreg U3 alone passed. They do not count toward the file (Section 19.6).
- U5 stopped with DECISION NEEDED (`jamovi_dev\reports\2026-12-04_0008_U5.md`).

**The owner's decision** (2026-12-04): "Option (a) approved, with one addition: in resizeImage(), if no analysis request at all follows the keys, send the key sequence once more and log the retry (at most once)." Option (a) had two parts:
- read the focus again 300 ms after the click, and set it once more if it had moved;
- on a failure, put the focus's whereabouts in the failure's detail.

**The first fix** did both, and added the retry. It did not cure the failure. ordreg's rerun in 28.14 (8:34 to 9:04 AM) failed 597 of 599 at U3, step 2: the keys were sent twice, with the focus on the image both times ("results frame focused, active the image; main window focused, active iframe.analysis"). So the focus was not the cause.

**The cause,** read in jamovi's client: the results view's image, the same code in 2.7.41's `resultsview-CmqlfJYb.js` and 28.14's `resultsview-CDm5kSBa.js`.
- **How the image works:**
  - A Ctrl+Arrow keydown sets `manualResize` and changes the element's size.
  - Any keyup with Ctrl held clears `manualResize`.
  - The ResizeObserver marks the image for a request only while `manualResize` is set.
  - The debounced `applyScaleValues()` (500 ms) sends `widthScale` and `heightScale` only for a marked image.
- **Where the runner lost the request:**
  - Playwright's `press()` sends keydown and keyup back to back.
  - When the keyup lands before the next frame's ResizeObserver callback, the size changes but no request is ever sent.
  - Whether a frame falls between the two events is a matter of timing. Of the presses before the fix:
    - in 2.7.41, the targeted and first-series sends all took, 6 of 6;
    - in 28.14, 4 of 7 sends took: the ordreg series run and the three diagnostic runs did, while mnreg's series run and both of ordreg's rerun sends did not.
  - This is inferred from the code and these counts; the frame timing itself was not observed.

**The fix** (`uitest/lib/jamovi.mjs`, `resizeImage()`):
- Ctrl is held for the whole sequence, and each arrow is held down across two animation frames of the results frame before its keyup. The frames' wait gives up after 1 s.
- The owner's additions stay:
  - the focus is read again 300 ms after the click, and set once more if something took it, logged ("had lost the focus");
  - a key sequence that no analysis request at all follows within 5 s is sent once more and logged ("resize_image retry"), never a third time;
  - a failure names where the focus was.
- `paced()` gains `requestFromChange`, used by `resize_image` only. It counts the 5 s for a request from the end of the change rather than its start, since a resend makes the change itself longer than 5 s. Its default is off, so every other paced change behaves as before.

This is the one exception to the pacing rule's "the change is never made again" (CLAUDE.md, "UI suite"; `uitest/README.md`).

**The checks:**
- The dry parse was unchanged.
- U3 alone in ordreg, mnreg and binreg in 28.14 passed 3 of 3, each resize answered in 1.6 to 2.1 s, with no retry.
- Then whole files in 28.14, 9:11 to 11:19 AM: ordreg, mnreg, intreg, fracreg and binreg (mnreg and the three files the series had not reached, with ordreg and binreg again for their U3). All passed, their existing rows identical to the gate's run 4.
- In every run with the fix, in both series, no "resize_image retry" or "had lost the focus" line was logged, and each U3 step 2 had one paced change, answered in 1.5 to 2.2 s (1.5 s in the 2.7.41 binreg run the RDP connection stopped).

**Not rerun:** the 28.14 runs of truncatedreg, tobitreg, poissonreg, panelreg, ols and nbreg, which passed under the runner before the fix, were kept. None of them uses `resize_image`, and `requestFromChange` is off for every other change.

### 19.4 Each item file's final run

The minutes are each run's `run.log` span. The gate's are those of its run 3 (2.7.41) and run 4 (28.14).

| File | Items | Checks | Image | Existing rows (gate's) | New rows | 2.7.41 min (gate) | 28.14 min (gate) |
|---|---|---|---|---|---|---|---|
| truncatedreg | 32 | 320 | 7 | 311 | 9 | 18.1 (17.4) | 17.6 (18.4) |
| tobitreg | 37 | 468 | 8 | 459 | 9 | 21.5 (19.6) | 21.9 (21.9) |
| poissonreg | 59 | 834 | 11 | 819 | 15 | 36.2 (34.5) | 36.3 (36.8) |
| panelreg | 43 | 565 | 8 | 552 | 13 | 25.7 (24.8) | 26.3 (26.6) |
| ordreg | 50 | 599 | 11 | 582 | 17 | 28.1 (26.8) | 28.4 (28.6) |
| ols | 49 | 487 | 19 | 464 | 23 | 26.5 (23.6) | 26.4 (26.6) |
| nbreg | 66 | 895 | 10 | 880 | 15 | 40.0 (37.5) | 40.7 (41.1) |
| mnreg | 43 | 581 | 15 | 565 | 16 | 28.4 (26.8) | 29.1 (28.9) |
| intreg | 41 | 527 | 6 | 518 | 9 | 24.3 (23.1) | 24.3 (25.2) |
| fracreg | 38 | 475 | 5 | 465 | 10 | 21.4 (20.2) | 21.5 (22.7) |
| binreg | 39 | 387 | 15 | 364 | 23 | 21.7 (19.4) | 21.8 (21.3) |
| **All** | **497** | **6,138** | **115** | **5,979** | **159** | **291.9 (273.7)** | **294.3 (298.1)** |

**The counts:**
- The existing rows total the 1.3.0 gate's 5,979 checks.
- The 159 new rows are U4's 22 items and U5's 7. ols has 23 new rows: U1 and U2, U4's targeted items, have 14, and U5's U4 has 9.

**In every final run:**
- `RESULT: PASS`, every check passed, and node's stderr was empty;
- 0 unrequested changes, 0 option changes lost or unanswered, 0 screenshot failures, and 0 NOT RUN;
- `%APPDATA%\jamovi` restored identical;
- the known changes without a request (ols item 9 step 4, fracreg item 10 step 7) and no others.

**Helper gaps over 2 s:** two, in 2.7.41's nbreg (2.67 and 2.56 s), and none elsewhere.

**Page errors:** one, in 28.14's binreg (Section 19.6). There were none in any other run.

### 19.5 Builds, installs and the environment

| Build | Series | `Built:` (UTC) | `.jmo` entries | SHA-256 |
|---|---|---|---|---|
| Part 2 | 2.7.41 | 2026-12-03 20:47:56 (before: 19:49:42, U4's) | 54, listing identical to U4's | `1E374D11…` |
| Part 3 | 28.14 | 2026-12-04 02:03:31 (R 4.6.0) | 55 (`README.md` under R 4.6) | `E0E5CCB1…` |
| Part 3, reinstall | 2.7.41 | 2026-12-04 17:20:47 | 54, listing identical | `5C48720C…` |

- **Each build:**
  - "Module installed successfully" (2.7.41's one `DeprecationWarning` is jamovi's own);
  - the stamp changed;
  - only `raidermetrics` under `R/`, and no development-only file;
  - no `temp/` left behind.
- **The version:** `DESCRIPTION` is still 1.3.0 until U7, so each build is `raidermetrics_1.3.0.jmo`.
- **Copies aside:** each build was copied to `u5_work\jmo_aside\` before the next overwrote it.
- **Left installed:** the 2.7.41 build.
- **`%APPDATA%\jamovi`:** snapshotted before the first install, at 2:46 PM on 2026-12-03 (1,579 files), and restored at 1:50 PM on 2026-12-04, identical; `modulesChanged` lists the build's files.
- **The settings check** (no `format` key at any level of `settings.json`) passed before the first install, after each install, before each series, and at the end.
- **The session:** `hold_awake.ps1` ran from 2:34 PM on 2026-12-03 to 1:50 PM on 2026-12-04: 16,660 rows, session 1 throughout, largest gap 6 s.
  - **On the console:** from 2:34:59 PM on 2026-12-03 to 8:26:21 AM, from 8:28:47 AM to 12:41:48 PM, and from 1:26:58 PM. The owner's `tscon` came after each RDP stretch.
  - **On RDP or disconnected:** between those times. The first stretch was the owner's reply to the first stop. The second was the connection that stopped binreg.
  - **Every passing run** lay inside a console stretch.

### 19.6 Findings

1. **`resize_image`'s keyup race** (Section 19.3): fixed in the runner, on the owner's decision.
2. **A page error in 28.14's binreg,** item 16 (save and reopen), step 3 (a file saved under 0.2.0), in window 2:
   - The error: "Cannot read properties of null (reading 'classList')".
   - The step's 3 checks passed, and page errors do not fail a step (`uitest/README.md`).
   - It is the first page error in any 1.3.0-gate or U5 run, and the item and its step are unchanged since 1.3.0.
   - The cause is not known. It is jamovi's own client code, not the module's, and the step does no resize.
   - Recorded for U6.
3. **The runner held about 40 s at a file's start or end.** Most whole-file runs log one "session helper lines read late" of 36 to 44 s, with the helper's own clock unbroken (about 1 to 1.8 s). It falls either before the first line of `run.log`, around the snapshot of `%APPDATA%\jamovi`, or at the end, around its restore. The gate's run 4 logged the same in 10 of its 11 files (41.0 to 54.4 s), so it is not new.
   - The per-run "read-late max" of `u5_work\tools\file_summary.py` leaves out a hold at the end. `run.log`'s last lines have it.
4. **An RDP connection during binreg's 2.7.41 rerun** (above, Section 19.2): the runner stopped it `NOT RUN`, as its session rule requires, and the file was rerun whole once the session was back on the console.
5. **The diagnostic and fix-check runs** (mnreg U3 alone three times before the fix; ordreg, mnreg and binreg U3 alone after it) were for diagnosis. None of them recovers a file: every file's result above is a whole run.

### 19.7 The gate's UI projection (Section 13, updated)

**U5's measured figures:**
- In 2.7.41 the eleven files took 291.9 min of `run.log` time, against the gate's run 3's 273.7: 18.2 min more, for the 29 new items.
- In 28.14 they took 294.3 min, against the gate's run 4's 298.1. That run 4 was a daytime run, 2 to 10% slower than run 3's overnight files (CLAUDE.md, L7).

**The projection:**
- Each series adds about 7 min of driver time between files to its `run.log` time: 280.6 − 273.7 at the gate.
- **2.7.41:** about 300 min.
- **28.14:** about 300 to 325 min, the higher end if the series runs by day (the gate's 305.2 min plus U5's 18).

Section 13's 318 and 342 min were estimates from U0's per-item times, made before the items existed. On U5's measurement the gate takes **about 12 to 12.5 h in all**, against Section 13's 13 h.

### 19.8 The commit

"1.4.0: U5, the click-through items (both series)", on `dev-1.4`, not pushed. It holds:
- the six item files;
- the runner change (`uitest/lib/jamovi.mjs`, `uitest/run.mjs`);
- `uitest/README.md`'s `resize_image` and pacing text;
- this section;
- CLAUDE.md's notes.

---

## 20. U6 (2026-12-04): hardening

U6 ran in the main clone on `dev-1.4`, from 2:56 PM on 2026-12-04 (US Central; times from `Get-Date`), without jamovi. It pushed `e305600` (U5) at its start, reviewed the loose ends U3 to U5 left, the auxiliary paths, the release-facing text and the expected differences, drafted the gate's instructions for U7, and ran the phase's one full suite. It changed only documentation: `REVIEWERS.md`, this section with a dated note in Section 3.5, and CLAUDE.md's note. Nothing under `R/`, `jamovi/`, `tests/`, `uitest/`, `validation/` or `DESCRIPTION` changed, and neither did `README.md` or `NEWS.md`, which ship: their proposed edits are in Section 20.4, for the owner. No finding needed Stop 2.

### 20.1 The known loose ends

1. **The keyboard-resize race in jamovi's client** (Section 19.3). Settled in the runner by U5's fix, which the owner accepted on 2026-12-04 (choice 1). **What remains:** it is a jamovi behavior, and it is now recorded in `REVIEWERS.md` as the seventh of "Did you find anything in jamovi itself?", beside the Model Builder defect, V6-F1 and V7-F1, with its evidence. The client's code was read again in U6 in both installed series (`resultsview-CmqlfJYb.js` in 2.7.41, `resultsview-CDm5kSBa.js` in 28.14): the keyup handler clears `manualResize` whenever Ctrl is held, the Ctrl+Arrow keydown sets it and changes the size by 10 px, and the `ResizeObserver` callback marks the image (`updating`) only while it is set. U0's observation that a second resize in one probe run sent no request in 28.14 (Section 7) is probably the same race **[inferred]**. Nothing is filed until R10.
2. **The key resend in `resizeImage()`.** It stays, a logged exception (the owner's approval of U5, choice 1). CLAUDE.md's pacing rule ("UI suite", "The pacing of option changes", *The one exception*) and `uitest/README.md` (the pacing bullet) both name it [verified: source]. **What remains:** the gate's report must show a resend, and the runner does not count one. A resend and a refocus are logged in `run.log` only, as "resize_image retry: …" and "resize_image: … had lost the focus …" (`uitest/run.mjs:817-818`); `summary.json` and the end-of-run counts carry neither. **Recommendation:** the gate's instructions (Section 20.5) search every `run.log` for both lines and report their counts, 0 expected; no runner change.
3. **U5's page error** (Section 19.6, finding 2). **The trace:** the runner keeps only the first line of a page error's message (`uitest/lib/jamovi.mjs:179-186`), so no stack exists to read. What the run records instead (`uitest\results\28.14_2026-12-04_20`):
   - the error came at 17:06:26 UTC, while jamovi 28.14 opened the copy of the file saved under 0.2.0 (`open_legacy` quits jamovi and launches it with the file);
   - `messages.csv` holds, for step 3, only the new instance's start (InstanceRequest, SettingsRequest, InfoRequest and DataSetRR, 17:06:26.644 to .669 UTC) and no analysis request at all: the step's three checks read the results stored in the file;
   - so no code of the module ran in that step, and the error cannot touch the module's output.
   It is the only page error in the 191 result folders of this clone that record page errors (from 2026-11-13, both series), and 1 of the 21 runs in 28.14 that reached binreg item 16, step 3. **Recommendation:** recorded, no decision: jamovi's client, at the load of a file from 0.2.0, with every check passing. The gate reports any page error with its step (Section 20.5).
4. **U5's holds of about 40 s** (Section 19.6, finding 3). Of U5's 29 whole-file runs, 23 log a hold over 15 s ("session helper lines read late"): 24 holds of 36.1 to 43.4 s (ordreg's failed 28.14 rerun had two), with the helper's own clock 1.0 to 1.8 s apart, and none during an item. 6 fall at the start, ending just before the first item, while `%APPDATA%\jamovi` is snapshotted; 18 at the end, from the last quit to the end of the restore. U4's runs and U5's runs of single items show the same, 32.5 to 43.9 s (`u6_work\holds.py` over the result folders of 2026-12-03 and 04: 30 holds in 29 of 53 runs). Both are synchronous copies of the folder in the runner, which CLAUDE.md already names as a cause of lines read late for the snapshot ("UI suite"). The gate's run 4 of 1.3.0 had the same. **For the projection:** the holds lie inside each file's `run.log` span, so U5's figures (Section 19.7) already include them; nothing changes. The gate's instructions treat a hold over 15 s at a file's start or end, with the helper's clock unbroken and no session change, as expected (Section 20.5).
5. **R6.3: a rejected analysis empties a single saved column under its option's label** (U4's DECISION NEEDED 4, settled (a) on 2026-12-03). The README's Save section does not say so. **Proposed** (Section 20.4, P3), for the owner: a bullet after "Rows the model did not use are left empty": "**When the analysis stops with an error**, its saved columns are emptied, and a single column shows the checkbox's label, for example "Predicted values", until the analysis runs again."
6. **The expected differences** (Section 3.5): Section 20.2.
7. **The decisions:** Section 20.3.

**The auxiliary paths: rejections with Outputs on** (the phase table's U6 row). The edge group "outputs" runs its RESULT cells again with the Output ticked (Section 18.3), not its 8 REJECT cells, and no item file ticks an Output on a rejection; U4 checked one in jamovi (risk 14.6) with its risk items, outside the repository. U6 reran, in plain R from a scratch script (`u6_work\reject_outputs.R`, which loads the package and the test helpers and writes nothing to the repository), the 8 REJECT cells (ZINB on P01, P03 and P05, `inflation_not_identified`; Truncated on P07, `dep_beyond_truncation`; Panel RE and BE on P01 and P03, `weights_estimator_not_allowed`) and U4's Linear Regression with ln(y) and y at or below 0, each with every Output of its analysis ticked. **All 9 ended in the analysis's own rejection, with its own message and no other error, and wrote no row number and no value to any Output.** **Recommendation:** no test added in 1.4.0; the behavior follows from `dl_run_outputs()` running last in `dl_run()` (Section 18.2), and the run is recorded here. A headless test of the same 9 cells is possible if the owner wants one (a change to `tests/`).

### 20.2 The expected differences (Section 3.5), each marked

| Row | Expected | Seen | Where |
|---|---|---|---|
| i-1 | the headers gain the Actions | seen | U4: the eleven regenerated `R/*.h.R` (Section 18.2) |
| i-2 | no change to the syntax, under D-1 | as expected: none | U4: `test-action-guard.R`, `test-legacy-1-3.R` and the round trip (Section 18.3) |
| i-3 | 11 whole-syntax literals fail (without D-1 only) | not seen (D-1 applied) | U4's and U6's full suites: the 11 tests pass |
| i-4 | `test-legacy-1-1.R`, `-1-2.R` fail (without D-1 only) | not seen | the same |
| i-5 | none | none | U4: the round trip with 72 settings |
| i-6 | none | none | U5: every existing check identical to the 1.3.0 gate's, `syntax` checks included |
| ii-1 | 74c gains `positions` (panel: `fitted`, `residuals`) | seen | U3: 152 fields set aside in 112 cases, the CSVs byte-identical (Section 17.3) |
| ii-2 | 74 and 74b not rerun; their tracer patterns hold | as expected | U3: 5 patterns each, 8 functions (Section 17.1) |
| ii-3 | none | **wrong for four tests**, corrected by ii-6 | U3's first full suite (Section 17.4) |
| ii-4 | none | none | U3: 21 of 21 scripts byte-identical to `release-1.3.0` (Section 17.3) |
| ii-5 | none | none | U5: `uitest/expected.R` unchanged, every existing check identical |
| ii-6 | four tests compare a whole value or its names | seen | U3: 61 expectations in 4 files, each naming only `positions` (Section 17.1) |
| iii-1 | the counts plot's `clearWith` | seen | U4: `R/poissonreg.h.R`, `R/nbreg.h.R`; `test-image-clearwith.R` |
| iii-2 | no test changes | none | U4's full suite |
| iii-3 | no UI item changes | none | U4 and U5: the counts-plot checks identical to the gate's |
| iii-4 | legacy files unchanged | none | U5: every legacy reopen check identical to the gate's |
| s-1 | `test-diag-headless-2.R`'s `h()` reads `$size$height` | seen | U4 (Section 18.3), values unchanged |
| s-2 | the protobuf's `heightM` and `heightB` split | seen, indirectly | U4's risk 14.4 and U5's `image_size` checks (M and B as set); no check reads the fields themselves |
| D-3 | Panel's `fitted` and `residuals` | seen | U3: 74c (20 and 20 fields), pipeline 100 |
| Other | `.a.yaml` versions, `.r.yaml`, `.u.yaml`, NEWS, README | seen | U4; `0000.yaml` and `DESCRIPTION` wait for U7 (Section 20.4) |

**No difference outside the list** was seen in U3 to U5. The other changes those phases made are additions, not differences in an existing output: the new options, elements, test files, edge group and fixture, items and runner checks (C's failure rows appear only when a step fails: Section 8.6). D-6 widened exception (iii) to the Q-Q plot and the ROC curve, whose existing checks were identical in U4 and U5.

### 20.3 The decisions, each marked

| Decision | Carried out | Where |
|---|---|---|
| U0's 1, Outputs | yes | U3 (`positions`, `170392b`), U4 (`dl_run_outputs()`, 14 options, `fac1993`), U4 and U5 items |
| U0's 2, the Actions and the guard | yes | U4: 22 Actions, `dl_in_jamovi()`, W18; `test-action-guard.R`, `test-plot-data.R` |
| U0's 3, `setSize2` | yes | U4: `dl_init()`'s `size()`; U5's U3 items |
| U0's 4, no vector mode | yes | no `mode: vector` or `setMode()` in `jamovi/` or `R/` |
| U0's 5, C + A | yes | U2: `uitest/lib/unrequested.mjs`, `arrow.blur()` in `assign()` and `assignFrom()` |
| U0's 6, the invariance rule | yes | U3's invariance run; U4's and U5's existing checks identical; Section 20.2 |
| U0's 7, the gate's form | drafted | Section 20.5, for U7 and U8 |
| U0's 8, the phases | U0 to U6 done | Sections 17 to 20 |
| U0's 9, the items | yes, 27 and D-6's 2 | U4's 22, U5's 7 (Sections 18.4 and 19.1) |
| U0's 10, the counts plot | yes | U4: `clearWith: *fit`, `test-image-clearwith.R`, NEWS W24; U5's U4 items |
| D-1 | yes | `R/terms_layer.R:144` |
| D-2 | yes | `test-diag-headless-2.R:299-304` |
| D-3 | yes | `panelreg_row_values()` (U3) |
| D-4 (amended at Stop 1: pipeline 100) | yes | `validation/100_stata_panel_predict.do`, `100b_compare_panel_predict.R`, `stata_panel_predict.dta` in `SHA256SUMS` (Section 17.2) |
| D-5 | yes | `validation/74c_compare_results.R`'s header and `74c_set_aside.csv` |
| D-6 (a) | yes | `qqPlot` (9 options) and `rocPlot` (10) hold `seType` and `cluster`; ols and binreg U4 items; NEWS W24 |
| D-7 (a) | yes | `test-image-clearwith.R` |
| D-8 (a) | yes | `test-outputs.R`'s negative-probability case |
| D-9 (a) | yes | W12 and W13 in `R/diag_layer.R` and `jamovi/panelreg.u.yaml` |
| D-10 (a) | yes | `test-edge-outputs-*.R`, `fixtures/edge_matrix_outputs_expected.csv` |
| D-11 (a) | yes | `test-legacy-1-3.R` |
| D-12 (a) | yes | `resize_image` and `image_size` in `uitest/run.mjs` |
| D-13 (a) | yes | the last CollapseBox "Save", collapsed, in all eleven `.u.yaml` |
| D-14 (a) | yes | each `ActionButton` right after its Table of plotted values, `enable:` with its plot |
| D-15 (a) | yes | `dl_output_multi()`: keys "1" to "J" |
| Stop 1, 1 to 6 | yes | D-list above; pipeline 100 (U3); one invariance run (U3); D-6 (U4, U5); the wordings (U4) with W24 widened; the push (U2) |
| U2's 1 to 4 | yes | `PanelTracker` (echo rule); `paced()` and CLAUDE.md's pacing line; W24 in NEWS; `xtreg, re sa` in pipeline 100 |
| U3's row ii-6 | yes | the two `names()` literals and the M3p and O3 comparisons (Section 17.1) |
| U4's 1 (b), 2 to 4 (a) | yes | the fourth W8 variant (`R/diag_layer.R`, `test-outputs.R`); the others as built (Section 18.6) |
| U5's approval | yes | the runner fix with the focus re-check and the logged resend (`e305600`); the binreg rerun stands |

### 20.4 The release-facing text

**Checked against the code and Section 15, and found right:**
- **README, "Saving predicted values and residuals" (W26) and "Opening plotted values as data" (W27):** every statement matches the layer (Section 18.2) and Sections 5 and 6. The one new R block, between the markers `outputs-r:begin` and `outputs-r:end`, is run as printed by `test-outputs.R` (line 105); the sections have no other R block.
- **NEWS, 1.4.0:** W20 to W25 word for word, W24 with its widened text. NEWS names no W8 text.
- **Versions** (Section 4): all eleven `.a.yaml` at 1.4.0. `jamovi/0000.yaml` (1.3.0, 2026-11-29) and `DESCRIPTION` (1.3.0) are for release step 1 to set.
- **The labels and help text:** 14 Output options (Predicted values 2, Residuals 3, Predicted probability 1, Predicted probabilities 2, Predicted mean 2, Linear prediction 4: W2, W5 to W7, W9); 22 Actions titled "Open plotted values as data" (W14), each with the R description U4's decision 3 (a) settled; 11 Save sections (W1); 22 `ActionButton`s; the Panel Label W13. In `R/diag_layer.R`, W3 to W12 (W8's four variants) and W16 to W18 as written in Section 15.
- **Other software:** of the user-visible strings 1.4.0 adds (`git diff release-1.3.0..HEAD` over `R/` and `jamovi/`, headers aside), only W18 names any, R, the approved exception.

**Proposed edits, for the owner** (README.md and NEWS.md ship; standing rule 4: user-visible text). None is applied. P1 and P2 are release step 1's ordinary work; the others need the owner's wording:

| # | File | Now | Proposed |
|---|---|---|---|
| P1 | README:38 | "Version 1.3.0 provides eleven analyses" | "Version 1.4.0 provides …" (release step 1) |
| P2 | README:50 | ends with 1.3.0's sentence | add: "Version 1.4.0 adds to every analysis a Save section, which writes predicted values or residuals to the spreadsheet, and a button that opens a plot's values as data (sections below)." |
| P3 | README, Save section | no word on a rejection (R6.3) | Section 20.1, item 5's bullet |
| P4 | README, "How it was validated", Panel Regression | no row for pipeline 100 | a row "1.4.0, per-row values (100) \| `regress`, `xtreg, fe`, `xtreg, re sa`, `predict` with `xb`, `e` and `u` \| none (Stata only) \| 13,849 \| relative \| $1.2 \times 10^{-10}$", the comment line gaining `100b_compare_panel_predict.csv`, and "In all" gaining "and 1.4.0's pipeline 100 holds 13,849" (13,832 per-row values and 17 fit values, all within the rule; `validation/output/100b_compare_panel_predict.csv`) |
| P5 | README, invariance | paragraphs for 1.2.0 and 1.3.0 only | a 1.4.0 paragraph: every output unchanged while the new options are off, apart from three stated exceptions (the Action arguments, the estimators' positions, the three plots' redraw); `IMPROVEMENTS_SPEC.md` Section 3; the 21 validation scripts that call the estimators reproduced 1.3.0's outputs byte for byte; `test-legacy-1-3.R` |
| P6 | README:5401 | 1,768 tests, 112,584 expectations; 468 items, 5,979 checks; the edge cases to 1.3.0 | U6's counts (Section 20.6); 497 items, 6,138 checks; "1.4.0 added 29 items"; "and 9 more for 1.4.0's saved values" (the edge group "outputs") |
| P7 | README:5403, 5559 | the specifications listed to `EXTENSIONS_SPEC.md` | add `IMPROVEMENTS_SPEC.md` (version 1.4.0's saved values, plotted values as data and plot sizing); at 5403 also the missing comma after "(panel regression)" |
| P8 | NEWS, 1.4.0's summary (W20) | "Four improvements to how results are delivered, in all eleven analyses, and a fix." with "## Fix" over two entries | "Three improvements …, and two fixes." and "## Fixes" (U4's finding 3: vector mode was dropped by decision 4; the runner's hardening does not ship) |
| P9 | REVIEWERS.md:5, 11, 20, 24 to 26, 36 | 1.3.0's sentences and counts | 1.4.0's sentence; "About 1.55 million values" (1,540,470 + 13,849); the edge cases; 497 items, 6,138 checks; U6's test counts; 72 settings; the versioning paragraph with 1.4.0 |

### 20.5 The gate's instructions, drafted for U7

**The form** (decision 7): 1.2.1's, from a fresh clone of the pushed U7 commit (CLAUDE.md, "Releasing a version", step 2). No pipeline reruns.

**The owner's start steps:** close jamovi; create the empty gate folder and open VS Code in it; disable `\Adobe Acrobat Update Task` before an evening gate, and re-enable it after GATE DONE; do not change jamovi's results settings on the gate machine before the gate (L5).

**1. Setup and preflight** (about 0.5 h):
- the folder empty; clone, check out the commit, confirm HEAD; start `hold_awake.ps1` at once (standing item (d): the `tscon` id from its log at the time);
- the verified series: `jamovi 2.7.41.0: 2.7.41.0` and `jamovi 28.14.0.0: 28.14.0.0`, nothing else;
- `.Rprofile`, `npm ci` with the portable npm, the validation library into a new folder (`RM_VALIDATION_LIB` in the same command; about 70 to 110 s); jmvcore 2.7.35;
- **standing item (b):** no Creative Cloud or Killer process; the seven services Manual; `\Launch Adobe CCXProcess` Disabled (Enabled is a finding for the owner); `\Adobe Acrobat Update Task`'s state reported; the top 10 processes by CPU over 30 s from `Get-Counter`;
- **the settings check:** no `format` key at any level of `%APPDATA%\jamovi\settings.json` (recursive); repeated after each install and after the final restore; a key found stops the gate;
- **standing item (c), the legacy files:** the 28 files copied from `jamovi_dev\` into the gate folder and checked against their SHA-256 (INTERACTIONS_SPEC.md Section 10.10, DIAGNOSTICS_SPEC.md Section 16.7, the 1.1.0 gate's report, EXTENSIONS_SPEC.md Section 9.2); `uitest/expected.R` alone over the eleven item files, 0 source errors, its plan file in a folder with a `files` subfolder; `run.mjs --dry`: 497 items, 6,138 checks, 115 image checks;
- **(e):** no Stata runs; nothing to copy. **(f):** read-backs through the process handle.

**2. The stall check** (standing item (a), 1 h), on the console: `hold_awake.ps1` and the sampler, with a pinned, parallel `test_local()` (16 workers, every worker read back High / 65535; `RAIDERMETRICS_REF_DIR` the gate's scratch folder and `RM_VALIDATION_LIB` the clone's library, in the starting command) as its load. It passes with no silence over 15 s in the hour. **The suite expects** 1,816 tests, 116,196 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips (U6's run, Section 20.6), stderr only "Starting 16 test processes."; about 25 min.

**3. The UI suite**, 2.7.41 then 28.14, each after its build and install (hard rules 2 and 7: the `Built:` stamp changed; `raidermetrics_1.4.0.jmo`, 54 entries in 2.7.41 and 55 in 28.14 (`README.md` under R 4.6), only `raidermetrics` under `R/`, no development-only file, no `temp/` left), with `%APPDATA%\jamovi` snapshotted first and restored identical at the end, and no jamovi process before each series. **Expected per series:** 497 items, 6,138 checks and 115 image checks, every one passing; **about 300 min in 2.7.41 and 300 to 325 min in 28.14** (Section 19.7), the higher end by day.

**What the gate's report states for each file**, besides PASS and the counts:
- unrequested option changes: 0; changes without a request: ols item 9 step 4 and fracreg item 10 step 7 only;
- **resends and refocuses** (Section 20.1, item 2): the count of "resize_image retry" and "had lost the focus" lines in every `run.log`, 0 expected; any found is reported with its step;
- page errors, each with its step (`summary.json`, `page_errors`); one was seen in U5 (Section 20.1, item 3);
- helper gaps over 2 s; holds over 15 s ("lines read late"), each placed at the file's start (the snapshot) or end (the quit and restore), which are expected with the helper's clock unbroken (Section 20.1, item 4); a hold during an item is reported as a finding;
- **recommended:** each file's existing rows compared with U5's final run of the same file (Section 19.4), by item, step, check, kind, target and expected value, as U5 compared with the 1.3.0 gate (`u5_work\tools\compare_results.py`), all identical expected.

**Legacy files** (the U6 prompt's question). CLAUDE.md has no rule that a release saves new legacy files; standing item (c) covers the files that exist. Section 13, approved at Stop 1, settles that 1.4.0 saves none. For the owner's information: 1.1.0, 1.2.0 and 1.3.0 each saved, in Y5's case under 1.2.1, a file in each analysis they changed and reopened it in an item (REVIEWERS.md), and 1.4.0 changes all eleven. What 1.4.0 changes on reopening (options a file does not hold, the Outputs and the Actions) is already exercised in all eleven analyses by the reopen items of the files saved under 1.0.0 and 1.1.0, which hold neither; 1.3.0's own options are covered headlessly by `test-legacy-1-3.R`. No file saved under 1.3.0 is reopened in an item. **Recommendation:** none needed, as Section 13 settles. Saving them would need jamovi, new items and both series' runs before the gate.

**The projection:** setup and preflight about 0.5 h; the stall check 1 h, with `test_local()` inside it; the UI suite about 10 to 10.4 h; builds, installs and restores about 0.5 h: **about 12 to 12.5 h in all.**

### 20.6 The full suite

Run once, on the tree of this commit (every file a test reads is unchanged by the commit: no test reads `REVIEWERS.md`, this specification or CLAUDE.md, and `README.md` is not edited), from `Rterm.exe` pinned to the performance threads (affinity 65535) at High priority, with `TESTTHAT_CPUS=16`; all 16 workers read back High / 65535; jmvcore 2.7.35; from 2:58:42 to 3:24:08 PM, 25.4 min.

**1,816 tests, 116,196 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, `[ FAIL 0 | WARN 0 | SKIP 8 | PASS 116188 ]`: exactly the 8 known skips (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." The counts equal U4's (Section 18.6): U5 and U6 added no test.

### 20.7 The commit

"1.4.0: U6, hardening", on `dev-1.4`, not pushed: `REVIEWERS.md` (the seventh jamovi behavior), this section with its note in Section 3.5 and a status-line sentence, and CLAUDE.md's note on U6.

## 21. U7 (2026-12-04): release step 1

U7 ran in the main clone on `dev-1.4`, from 4:56 PM on 2026-12-04 (US Central; times from `Get-Date`), as CLAUDE.md's "Releasing a version", step 1. It pushed `3fb9fcd` (U6) at its start (`e305600..3fb9fcd`, confirmed with `git ls-remote`), set the version, carried out the owner's decisions on U6, added one test file, built and installed the 2.7.41 build as a check, ran the phase's one full suite, fixed the gate's instructions (Section 21.7) and committed. **The U7 commit is not pushed:** the push waits for the owner's approval of the new README, NEWS and REVIEWERS.md text, which U7's report gives verbatim. jamovi was opened only by `jmvtools::install()`'s headless server, and Stata was not used.

### 21.1 The owner's decisions on U6 (2026-12-04)

1. **P1 to P9 are approved** as Section 20.4 describes them. Where 20.4 gives the text verbatim (P1, P2, P3, P4's row, P8's two phrases), it is used word for word; where it describes the content (P5's paragraph, P6's count sentences, P7, P9's versioning paragraph), U7 wrote it in the file's style, and each such sentence is new text for the owner, verbatim in U7's report.
2. **The gate's report counts the resend and refocus lines** ("resize_image retry" and "had lost the focus") in every `run.log`, 0 expected, as Section 20.5 drafts it. No runner change.
3. **The 9 rejection-with-Outputs cases become a headless test in 1.4.0** (Section 21.3).
4. **No new legacy files:** Section 13 and Section 20.5's recommendation stand.

### 21.2 The version

- **`DESCRIPTION`:** `Version: 1.4.0`. **`jamovi/0000.yaml`:** `version: 1.4.0`, `date: '2026-12-04'`. The eleven `.a.yaml` files were already at 1.4.0 (Section 4) and were not changed.
- **`jmvtools::prepare()`** (5:00 PM) wrote the eleven headers, the eleven `.src.js` files and `0000.yaml`. `git diff` shows `0000.yaml` changed in its version and date lines only, and the eleven `R/*.h.R` files are byte-identical to `3fb9fcd` (SHA-256 before and after): they hold no version line. No `temp/` was left.
- **The module description** (the same text in `DESCRIPTION` and `0000.yaml`) was read against 1.4.0. No statement in it is wrong: it does not mention the Save section or the Actions, and nothing it says is changed by them. It was left as it is.

### 21.3 The rejection test (the owner's decision 3)

**`tests/testthat/test-outputs-reject.R`**, one new file; no existing test file or helper changed. It makes U6's scratch check (Section 20.1, "The auxiliary paths"; `jamovi_dev\u6_work\reject_outputs.R`) a test.
- **The cells:** the 8 REJECT cells of the edge group "outputs", built by the existing helpers as the group builds them (`em_columns()`, `em_outputs_cases()`, `em_data()`, `em_se()`, `em_args()`): ZINB on P01, P03 and P05 (`inflation_not_identified`), Truncated on P07 (`dep_beyond_truncation`), Panel RE and BE on P01 and P03 (`weights_estimator_not_allowed`), the codes the fixture records; and U4's Linear Regression with ln(y) where y is at or below 0 (`log_domain_outcome`; `sim_ols_pw.csv`'s minimum y is about −7.2).
- **How each runs:** with every Output of its analysis ticked, through its private option state as `test-outputs.R` does (decision 1's exception), then `init()` and `run()`; the estimator's rejection codes recorded by a mocked `rm_reject()`, the calls to `jmvcore::reject()` by a mocked `reject()`, and warnings by a calling handler, as `em_call()` records them.
- **What each cell asserts:** the run ends in an error; `jmvcore::reject()` was called exactly once; the last code the estimator raised is the cell's own; the message is the analysis's translated text, not the bare code; no warning; and each Output holds no row number and no value (`length(.rowNums) + sum(lengths(.values))` is 0).
- **Alone** (with `test-ascii.R`, rule 11 from 1.1.0), pinned at High priority: **2 tests, 60 expectations, 0 failed, 0 errors, 0 warnings, 0 skipped**; 5.4 s and 0.1 s of test time, 7.0 s with the package load (4:59 PM). The 60: 6 per single-Output cell (three ZINB, one Truncated), 7 per Panel cell (four), and 8 for Linear Regression (its two Outputs, and that the data reach below 0). `test-ascii.R`: 3 tests, 7 expectations, all passing.
- **The deliberate failure:** a copy outside the repository (`u7_work\neg\`) with Truncated's expected key changed to `dep_beyond_truncation_BROKEN`, run against the clone's package and helpers, failed exactly 1 of its 60 expectations ("truncatedreg P07 oim rejection code"); an unchanged copy run the same way passed all 60. Neither copy is in the clone.
- **It cannot skip,** so the known-skip count stays 8.

### 21.4 The text edits

**README.md:**

| # | Where | Change |
|---|---|---|
| P1 | "What it does now" | "Version 1.4.0 provides eleven analyses …" |
| P2 | the paragraph after the list | Section 20.4's sentence, verbatim, at its end |
| P3 | "Saving predicted values and residuals" | Section 20.1, item 5's bullet, verbatim, after "Rows the model did not use are left empty" |
| P4 | "How it was validated", Panel Regression | the pipeline 100 row, verbatim; the comment line gains `100b_compare_panel_predict.csv`; "In all" gains the clause (13,849 = 13,832 per-row and 17 fit values, all passing, largest difference $1.2 \times 10^{-10}$, from `validation/output/100b_compare_panel_predict.csv`) |
| P5 | "Invariance" | a 1.4.0 paragraph after 1.3.0's |
| P6 | "The test suite and the click-through suite" | 1,818 tests with 116,256 expectations; the edge cases gain 1.4.0's 9 kinds and the 9 rejection cases; 497 items with 6,138 checks; a clause on 1.4.0's 29 items |
| P7 | the two lists of specifications | `IMPROVEMENTS_SPEC.md` added to both; the missing comma after "(panel regression)" |
| — | "Side-loading a .jmo file", step 1 | `raidermetrics_1.4.0.jmo`, for `raidermetrics_1.3.0.jmo` (a version string, as P1) |

**NEWS.md:** P8, "Three improvements …, and two fixes." and "## Fixes". The entry otherwise holds W20 to W25 word for word. It states the version, and W25 says that files saved under 1.3.0 and earlier open with their options and results, as Section 15 words it; the three stated exceptions are W25's arguments (i), and W24's redraws (iii). The positions field (ii) is in the estimators' return values, which NEWS does not describe; the README's Save section names `fit$positions`.

*Note (U7b, 2026-12-04):* NEWS now describes the positions field, and the README's sentence on each version's gate no longer says that every gate reran its version's validation scripts: the owner's corrections (B) and (A) in Section 21.9.

**REVIEWERS.md** (P9): 1.4.0's sentence in "What is the module?"; "About 1.55 million values" (1,540,470 + 13,849 = 1,554,319), with 1.4.0's 13,849; the edge cases with 1.4.0's 9 kinds, the 9 rejection cases and their two test files; 497 items with 6,138 checks and 1.4.0's 29 items; 1,818 tests with 116,256 expectations; 72 settings of the syntax round trip (46 for 1.0.0 and 1.1.0, 11 for 1.2.0, 4 for 1.3.0 and 11 for 1.4.0, counted from `syntax_cases()`); and the versioning paragraph with 1.4.0. The seven jamovi behaviors are as U6 left them. Nothing is filed.

**The README's math** (1.2.1's J6 and K7 rules): no `\operatorname`, `\,`, `y^*`, `\{` or `\_` anywhere in the file. U7's added lines hold one math span, `$1.2 \times 10^{-10}$`: `\times`, once.

### 21.5 The build check

- **Copies aside first:** the 14 `.jmo` files in the clone (0.1.0 to 1.3.0) were copied to `u7_work\jmo_aside\`, each copy's SHA-256 equal to its original's.
- **The session:** `hold_awake.ps1` from 5:07 PM (`u7_work\awake\`), session 1.
- **`%APPDATA%\jamovi`** snapshotted with jamovi closed at 5:07 PM (1,579 files), and restored at 5:10 PM: `"identical": true`, nothing removed or written; `modulesChanged` lists only the build's files.
- **The settings check** (no `format` key at any level of `settings.json`): passed before the install, after it, and after the restore.

| Build | `Built:` before (UTC) | `Built:` after (UTC) | `.jmo` | Entries | SHA-256 |
|---|---|---|---|---|---|
| 2.7.41, 5:08 to 5:09 PM, 74.3 s | 2026-12-04 17:20:47 (U5's, 1.3.0) | 2026-12-04 23:08:28, version 1.4.0 | `raidermetrics_1.4.0.jmo`, 4,160,396 bytes | 54, the listing identical to U5's last 2.7.41 build (`5C48720C…`) | `AA62B4CC…` |

- "Module installed successfully"; the output's only warning is jamovi's own `DeprecationWarning`; stderr empty.
- Only `raidermetrics` under `R/`; no development-only file.
- **`NEWS.md`** in the `.jmo` is byte-identical to the working copy (48,774 bytes). **`README.md`** is not in a 2.7.41 build (R 4.5's `R CMD INSTALL` leaves it out); it ships in 28.14's (R 4.6, 55 entries), so the gate's 28.14 build checks it (Section 21.7).
- No `temp/` left. The 1.4.0 build stays installed in 2.7.41.

### 21.6 The full suite

Run once, after every edit to a file a test reads, from `Rterm.exe` pinned to the performance threads (affinity 65535) at High priority, with `TESTTHAT_CPUS=16`; all 16 workers read back High / 65535; jmvcore 2.7.35; from 5:10:24 to 5:35:16 PM, 24.9 min.

**1,818 tests, 116,256 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, `[ FAIL 0 | WARN 0 | SKIP 8 | PASS 116248 ]`: exactly the 8 known skips (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." The counts are U6's (Section 20.6) plus the new file's 2 tests and 60 expectations, and they equal the counts README.md and REVIEWERS.md state. No `Rplots.pdf` and no `temp/` were left.

The edits to this specification and CLAUDE.md that record the suite came after it; no test reads either file.

### 21.7 The gate's instructions, final

**The form** (decision 7): 1.2.1's, from a fresh clone of the head of `origin/dev-1.4` after U7b's push, whose full hash the gate's prompt gives (CLAUDE.md, "Releasing a version", step 2): the setup, `test_local()` inside the stall check, and the full UI suite in 2.7.41 and 28.14. **No pipeline reruns:** the estimators' invariance was proved in U3 (Section 17.3). The lanes stay available if anything makes a pipeline rerun necessary.

**The commit:** the head of `origin/dev-1.4` after U7b's push, whose full hash the gate's prompt gives (Section 21.9; U7b's report, `jamovi_dev\reports\2026-12-04_*_U7b.md`). The chat checks that `origin/dev-1.4` points to it and that HEAD equals it after the checkout.

**The folders** (all under `%USERPROFILE%\Desktop\jamovi_dev\`, outside the repository):
- the gate folder `gate_1_4_0`, which the owner creates empty;
- the scratch folder `gate_1_4_0_scratch` (`RAIDERMETRICS_REF_DIR` for `test_local()` is this folder itself: the owner's K4);
- the validation library `gate_1_4_0_lib` (`RM_VALIDATION_LIB`, set in every command that starts R).

**The owner's start steps:**
- close jamovi;
- create the empty gate folder, open VS Code in it, and start the chat there;
- before an evening gate, disable `\Adobe Acrobat Update Task`, and re-enable it after GATE DONE (K3);
- do not change jamovi's results settings on the gate machine before the gate (L5).

**1. Setup and preflight** (about 0.5 h):
- the folder empty; clone, check out the commit, confirm HEAD; start `hold_awake.ps1` at once, with its log and stop file in the scratch folder, and keep it running to the end;
- **the verified series:** exactly `jamovi 2.7.41.0: 2.7.41.0` and `jamovi 28.14.0.0: 28.14.0.0` (CLAUDE.md, "UI suite", "Verified series"); anything else stops the gate;
- the clone's own `.Rprofile`; `npm ci` in `uitest/` with the portable npm; `validation/00_setup_r_validation_lib.R` with `RM_VALIDATION_LIB` set to `gate_1_4_0_lib` in the same command (about 70 to 110 s); jmvcore 2.7.35;
- **standing item (b), the machine preflight:** no Adobe Creative Cloud or Killer process; the seven services Manual (AdobeARMservice, AdobeUpdateService, KAPSService, Killer Analytics Service, Killer Network Service, Killer Provider Data Helper Service, KNDBWM); `\Launch Adobe CCXProcess` Disabled (Enabled is a finding for the owner before going on); `\Adobe Acrobat Update Task`'s state reported; the Acrobat DC helpers allowed and recorded; the top 10 processes by CPU over 30 s from `Get-Counter '\Process(*)\% Processor Time'` (K4);
- **the settings check (L5):** no `format` key at any level of `%APPDATA%\jamovi\settings.json`, checked recursively; again after each install and after the final restore; a key found stops the gate and goes to the owner;
- **standing item (c), the legacy files:** the 28 files below copied from `jamovi_dev\` into the gate folder (the items open them from `../`) and each checked against its SHA-256; `uitest/expected.R` alone over the eleven item files, 0 source errors, its plan file in a folder with a `files` subfolder; `node run.mjs --dry`: 497 items, 6,138 checks and 115 image checks;
- **(d):** the `tscon` id from `hold_awake.ps1`'s log at the time; `tscon <id> /dest:console; exit` in PowerShell, with `hold_awake.ps1` already running, and the prompt it ran in closed afterwards;
- **(e):** no Stata runs in this gate, so there are no batch logs to copy aside, and **no serial-number scan is needed**;
- **(f):** priorities and affinities read back through each process's own handle (`$p.Refresh()`), with a short retry.

**The legacy files** (standing item (c)): the 11 saved under 1.0.0 (INTERACTIONS_SPEC.md Section 10.10, prefixes), the 11 under 1.1.0 (DIAGNOSTICS_SPEC.md Section 16.7), the three older files (the 1.1.0 gate's report, prefixes) and the 3 under 1.2.1 (EXTENSIONS_SPEC.md Section 9.2). The full values are the 1.3.0 gate's list (`gate_1_3_0_scratch\legacy_hashes_gate130.txt`), whose prefixes equal the recorded ones; U7 hashed the 28 files in `jamovi_dev\` on 2026-12-04 and found every one equal:

| File | SHA-256 |
|---|---|
| `clickthrough_pw.omv` | `756ad3bf76490428f70ac48f6f03e7215e54949a7fffae4827f962e8943e239b` |
| `clickthrough_test.omv` | `904d05d1916f9fdb813a0147d4e239beb90683a0f9276fb8cad4a1683c3afe05` |
| `count_070.omv` | `be1015ef60efc31a566c06628cade07e2e83eee3bfd6221563a42ad6cffd0262` |
| `legacy_1_0_0_binreg.omv` | `47cc811b5ba6ef250ed4794baae2ce8707bbc39bd157fc8f518f7a4e02599d6f` |
| `legacy_1_0_0_fracreg.omv` | `c4183f15834344f4a83ce1d630569209c261ce7eb79496d192a10ba2afc22002` |
| `legacy_1_0_0_intreg.omv` | `2b0665908ea93a6933d35e3f2288ced74c805e1e3004da77ad235aef47261769` |
| `legacy_1_0_0_mnreg.omv` | `033459fd5c55952151545d1618a01213e9e31ac2f3a68684dd17ca46bfa7ea62` |
| `legacy_1_0_0_nbreg.omv` | `a3c53005592ad1064fb43de9c3051926c8a5d399cbf5be94dd676b8520586786` |
| `legacy_1_0_0_ols.omv` | `e1fafa905678ba2569438eb742324725056dc2a13d17f8bb1863b72ebaffa1cc` |
| `legacy_1_0_0_ordreg.omv` | `820bb76ccfc4f7252e2cd740ac4e7f1fb38fee4a5f3a8237589f6bc1948ed340` |
| `legacy_1_0_0_panelreg.omv` | `06ca9a9a1003d61f3e30730b7e7506f724ee0cb57a1d287bbd74d5ecda75d657` |
| `legacy_1_0_0_poissonreg.omv` | `48364a0b479e5d2fd35e0206fc474cb9d3ee47c86b107dfd7a9982f06a03dabe` |
| `legacy_1_0_0_tobitreg.omv` | `d46a1337028ec7d14685e35bc995512c4fc158d69342957451a94742d1801322` |
| `legacy_1_0_0_truncatedreg.omv` | `df0c9bc22918406c7b0ac4b10ceb179444b2d308eed236d43280ffc32b6566e2` |
| `legacy_1_1_0_binreg.omv` | `3d168e1d783a0048b18786b4634239ecb613e305638a67683612845092d559f0` |
| `legacy_1_1_0_fracreg.omv` | `b61dbdcaa9e6dfd58b691ce2eb9894b0cf59072dc66a462775378c1a7b789bee` |
| `legacy_1_1_0_intreg.omv` | `4e88dade82b4b5b1c0fc1f0ddb2c238c4529bd3e7b52b89d66056b5860a70827` |
| `legacy_1_1_0_mnreg.omv` | `a520162341cbb75cd567a20f449fd1169abce4ac49cd7c014e242ccaba558bc5` |
| `legacy_1_1_0_nbreg.omv` | `886d5700a019e5b1f0b8f852d3c7ca4fbf1188b87bd8c75933dc82d0bd26eadc` |
| `legacy_1_1_0_ols.omv` | `87981ee89db0b15d67309cf1b52a1ca6caf96910781843427ebae80f7da9874a` |
| `legacy_1_1_0_ordreg.omv` | `e8e08bae93676d295970c4b5d2aec622fd9fae7e19c59a3f42d0798bcb136ed7` |
| `legacy_1_1_0_panelreg.omv` | `0f0a526e4017cdb1c89b3e235023bbb0d408de9615ca72ba2bc72afb0f6c3dff` |
| `legacy_1_1_0_poissonreg.omv` | `bbb16fe0714b10cf7b1ebe812e38219316f6d2448dd90837fdfaa72ba41c4965` |
| `legacy_1_1_0_tobitreg.omv` | `0b2bcff51a97f657c280d41fb50840320592f36103621e5401c9b4f95cd49e28` |
| `legacy_1_1_0_truncatedreg.omv` | `3eb371026adc84a5a615305ef9d16c6ee041726160e1a32c09870fd0592b1a3c` |
| `legacy_1_2_1_nbreg_zi.omv` | `090ea78469f5e1538ef70ef07626622f96b90e33d4546410bf7dd93929969afe` |
| `legacy_1_2_1_ordreg.omv` | `bd76c4d3fe794ec9f6fac13cbacd1a7d51a6a18c3dd1a6173d747832caebc18f` |
| `legacy_1_2_1_poissonreg_zi.omv` | `81b34ea6447bbe70b088ed06b48fe2a4480cc530a0da61db3cd67c9172f6afd4` |

1.4.0 saves no new legacy file (Section 13; the owner's decision 4).

**2. The stall check** (standing item (a), 1 h), with the session on the console: `hold_awake.ps1` and the sampler (`jamovi_dev\v0_work\sampler.ps1`, every 15 s, the top 20), with a pinned, parallel `test_local()` at its start as the load: `Rterm.exe` at High priority and affinity 65535, `TESTTHAT_CPUS=16`, every worker set to High and read back High / 65535, and `RAIDERMETRICS_REF_DIR` (the scratch folder) and `RM_VALIDATION_LIB` (`gate_1_4_0_lib`) set in the starting command. **It passes** when `hold_awake.ps1`'s log has no silence over 15 s in the hour; if it fails, the gate stops with DECISION NEEDED and runs no UI file. **The suite expects** 1,818 tests, 116,256 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`), stderr only "Starting 16 test processes." (U7's run, Section 21.6); about 25 min.

**3. The UI suite**, 2.7.41 then 28.14, file by file (`--only`), each series after its own build and install, with no jamovi process before it:
- **hard rules 2 and 7:** "Module installed successfully"; the `Built:` stamp changed before the series starts; `raidermetrics_1.4.0.jmo` with **54 entries in 2.7.41** (the listing equal to U7's, Section 21.5) and **55 in 28.14** (`README.md` under R 4.6, byte-identical to the clone's `README.md`, as `NEWS.md` is in both); only `raidermetrics` under `R/`; no development-only file; no `temp/` left;
- `%APPDATA%\jamovi` snapshotted before the first install and restored identical at the end, the settings check after each install and after the restore;
- **expected per series: 497 items, 6,138 checks and 115 image checks,** every one passing:

| File | Items | Checks | Image | U5, 2.7.41 min | U5, 28.14 min |
|---|---|---|---|---|---|
| ols | 49 | 487 | 19 | 26.5 | 26.4 |
| binreg | 39 | 387 | 15 | 21.7 | 21.8 |
| ordreg | 50 | 599 | 11 | 28.1 | 28.4 |
| mnreg | 43 | 581 | 15 | 28.4 | 29.1 |
| fracreg | 38 | 475 | 5 | 21.4 | 21.5 |
| poissonreg | 59 | 834 | 11 | 36.2 | 36.3 |
| nbreg | 66 | 895 | 10 | 40.0 | 40.7 |
| tobitreg | 37 | 468 | 8 | 21.5 | 21.9 |
| truncatedreg | 32 | 320 | 7 | 18.1 | 17.6 |
| intreg | 41 | 527 | 6 | 24.3 | 24.3 |
| panelreg | 43 | 565 | 8 | 25.7 | 26.3 |
| **All** | **497** | **6,138** | **115** | **291.9** | **294.3** |

The minutes are each file's `run.log` span in U5's final runs (Section 19.4). With about 7 min of driver time between files, **about 300 min in 2.7.41 and 300 to 325 min in 28.14**, the higher end if the series runs by day (Section 19.7).

**What the gate's report states for each file**, besides `RESULT: PASS` and its items, checks and image checks:
- unrequested option changes: 0; option changes lost or unanswered: 0; screenshot failures: 0; NOT RUN: none;
- changes without a request: ols item 9 step 4 and fracreg item 10 step 7 only;
- **resends and refocuses** (the owner's decision 2): the counts of "resize_image retry" and "had lost the focus" lines in every `run.log`, 0 expected; any found is reported with its item and step;
- page errors, each with its item and step (`summary.json`, `page_errors`); U5 saw one (Section 20.1, item 3);
- helper gaps over 2 s (`helper_gaps`); holds over 15 s ("session helper lines read late"), each placed at the file's start (the snapshot) or its end (the last quit and the restore), expected there with the helper's clock unbroken (Section 20.1, item 4); a hold during an item is a finding;
- `foreground` as read in `monitor.csv` (`PickerHost.exe` recorded if it recurs: L7);
- **recommended:** each file's existing rows compared with U5's final run of the same file (Section 19.4), by item, step, check, kind, target and expected value (as `u5_work\tools\compare_results.py` did), all identical expected.

**The session:** one station change is allowed, from RDP to the console (the owner's `tscon`), and only before the stall check; from the start of the stall check to the end, every row of `hold_awake.ps1`'s log shows the same session ID, Console, state 0 (Active), desktop `Default` and LogonUI `False`.

**The projection:** setup and preflight about 0.5 h; the stall check 1 h, with `test_local()` (about 25 min) inside it; the UI suite about 10 to 10.4 h; builds, installs and restores about 0.5 h: **about 12 to 12.5 h in all**, unchanged by U7's suite, which took 24.9 min against U6's 25.4.

*Note (release step 3, 2026-12-05):* the gate's actual times (the owner's M4; Section 22.1): **11 h 53 min in all**, from 7:10 PM on 2026-12-04 to GATE DONE at 7:03 AM on 2026-12-05; `test_local()` 24.7 min; the UI suite 295.0 min in 2.7.41 and 306.4 min in 28.14 by `run.log`, overnight. 28.14 ran 4.1% over U5, mnreg the most (+10.3%).

The clone commits nothing and pushes nothing. A failure stops the release: no merge, tag or push. After GATE DONE, release step 3 (U8) records the gate here, fast-forwards `main`, tags `release-1.4.0`, and builds and installs `main`'s 2.7.41 build.

### 21.8 The commit

"1.4.0: U7, release step 1 (version, NEWS, README, documents, rejection test)", on `dev-1.4`, not pushed: `DESCRIPTION` and `jamovi/0000.yaml` (the version and date), `tests/testthat/test-outputs-reject.R`, `README.md`, `NEWS.md`, `REVIEWERS.md`, this section with its notes in the status line and Section 13, and CLAUDE.md's notes. Its hash is in U7's report.

### 21.9 U7b (2026-12-04): two text corrections and the push

U7b ran in the main clone on `dev-1.4`, from 6:19 PM on 2026-12-04 (US Central; times from `Get-Date`), on the U7 commit `5a38ff957b92e0613686cfe15bbd208b76c04097`, with `origin/dev-1.4` at `3fb9fcd`. jamovi and Stata were not used.

**The owner's decisions on U7** (2026-12-04):
1. **The new text** (U7's report, items 1 to 13) is approved as committed.
2. **The three choices** are accepted as committed: the two 9s, the `.jmo` name in the side-loading steps, and the test's extra assertions with `init()`.
3. **Two corrections before the push,** both to shipped text, in the owner's wording, word for word:
   - **(A) README.md, "The test suite and the click-through suite", its last sentence.** It said each version's gate reran "that version's validation scripts", which is not true of 1.2.1 or 1.4.0. "reran the test suite and that version's validation scripts," became "reran the test suite and, for each version that added validation scripts, those scripts (1.4.0's scripts, including the invariance check, ran before its release instead),"; the rest of the sentence is unchanged.
   - **(B) NEWS.md, 1.4.0, "Changes for existing users".** The exported estimators gain a return element, which the entry did not say, and which broke four of the module's own tests (row ii-6 of Section 3.5). The bullet's last sentence is now: "The estimators `ols_fit()`, `binreg_fit()`, `fracreg_fit()`, `ordreg_fit()`, `mnreg_fit()`, `countreg_fit()`, `limreg_fit()` and `panelreg_fit()` return a new element, `positions`, the rows of the data their fitted values belong to."
4. **The push of both commits** (U7's and U7b's) is authorized once U7b's checks pass.

**The gate's commit** (Section 21.7, changed): the head of `origin/dev-1.4` after U7b's push, whose full hash the gate's prompt gives. U7b's report gives it, read from `git ls-remote`.

**The checks, the commit and the push** are in U7b's report (`jamovi_dev\reports\2026-12-04_*_U7b.md`): the test files that read README.md or NEWS.md, run alone, and `test-outputs.R`, `test-library-metadata.R` and `test-ascii.R`; no full suite, since the gate's stall check runs it from the fresh clone. The commit is "1.4.0: U7b, two text corrections (README gate sentence, NEWS positions)": README.md, NEWS.md, this section with its notes in the status line and Sections 21.4 and 21.7, and CLAUDE.md's notes.

---

## 22. Release

### 22.1 Gate result (release step 2, 2026-12-04 to 2026-12-05)

**Status: PASSED** (the owner's M1, 2026-12-05), in 1.2.1's form (decision 7): the setup and preflight, the stall check with `test_local()`, and the full UI suite in 2.7.41 and 28.14, with no pipeline reruns and no Stata, so no serial-number scan. The gate ran in one run, **11 h 53 min**, from 7:10 PM on 2026-12-04 to GATE DONE at 7:03 AM on 2026-12-05 (US Central). Its clone was `dev-1.4` at `c95ec17`, U7b's commit and the head of `origin/dev-1.4`, cloned afresh into `jamovi_dev\gate_1_4_0`. Its scratch folder was `gate_1_4_0_scratch`, which was also `RAIDERMETRICS_REF_DIR` and held the gate's `status.md`, and its validation library was `gate_1_4_0_lib`. The clone committed nothing and pushed nothing. The report is `jamovi_dev\reports\2026-12-05_0704_gate_1_4_0.md`.

**The setup and preflight** (7:10 to 7:37 PM):
- **The clone:** the gate folder was empty; HEAD equaled `origin/dev-1.4`.
- **The holder and the clone's files:** `hold_awake.ps1` ran from 7:11:36 PM to 7:02:48 AM. The clone had its own `.Rprofile`.
- **`npm ci`** took 10.1 s, exit 0; its stderr held only npm's notice of a new major version (M3, item 1).
- **`gate_1_4_0_lib`** took 70.5 s, pinned: all 75 packages at their versions, jmvcore 2.7.35, stderr empty.
- **The preflight:**
  - only jamovi 2.7.41.0 and 28.14.0.0 installed, and no jamovi process;
  - one Claude Code session;
  - standing item (b): no Creative Cloud or Killer process, the seven services Manual and stopped, `\Launch Adobe CCXProcess` and `\Adobe Acrobat Update Task` both Disabled, and the Acrobat DC helpers (AcrobatNotificationClient, acrotray, AdobeCollabSync) recorded;
  - the top 10 by CPU over 30 s (K4), led by WmiPrvSE (1.27 CPU-s) and System (1.14).
- **The settings check** (L5): no `format` key at any level of `%APPDATA%\jamovi\settings.json` (911 bytes, unchanged since 2026-11-30).
- **The legacy files** (standing item (c)): 28 of 28 copied into the gate folder, each equal to its SHA-256 in Section 21.7. `uitest/expected.R`, run alone, gave 0 source errors in 315.3 s. `run.mjs --dry` counted 497 items, 6,138 checks and 115 image checks, every file equal to Section 21.7's table.

**The console** (standing item (d)):
- **The station** changed once, from `RDP-Tcp#0` to `Console`, at 7:19:13 PM: the owner's `tscon` (M2, choice 3). That was before the gate's console line at 7:37 PM, which gave session id 1 from `hold_awake.ps1`'s log. The gate's poller confirmed the console at 7:38:34 PM.
- **Session 1** never changed. All 8,506 rows of `hold_awake.ps1`'s log from 7:11:36 PM to GATE DONE show session 1, desktop `Default` and LogonUI False, and every one of the 8,184 rows from the confirmation on shows Console, state 0. The largest gap was 6 s, with none over 7 s.

**The stall check** (standing item (a)), 7:38:34 to 8:38:34 PM, **passed:**
- **`hold_awake.ps1`:** 717 rows, the largest gap 6 s, no silence over 10 s.
- **The sampler:** 239 rows, its longest interval 15.1 s; total CPU 17.0% on average, 65.7% at most.
- **Its load, `test_local()`:** pinned and parallel, with the main process and its 16 workers read back High / 65535 through their handles, from 7:38:34 to 8:03:18 PM, **24.7 min**. **1,818 tests, 116,256 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes."

**The builds** (hard rules 2 and 7):

| Build | Time | `Built:` after (UTC) | Entries | SHA-256 |
|---|---|---|---|---|
| 2.7.41 | 8:39:17 to 8:39:59 PM, 41.6 s | 2026-12-05 02:39:31 | 54 | `0DDB659E…` |
| 28.14 | 1:46:26 to 1:47:17 AM, `install()` 50 s | 2026-12-05 07:46:40 | 55 (`README.md` added) | `7DA449AC…` |
| 2.7.41 reinstall | 7:00:55 to 7:01:42 AM, `install()` 47.4 s | 2026-12-05 13:01:10 | 54 | `660479F2…` |

- **Every build:** the output, read in full, ended "Module installed successfully", with stderr empty and no error line. Its only warning was jamovi's known `DeprecationWarning` in the 2.7.41 builds, and none in 28.14's. `raidermetrics` was the only package under `R/`, nothing development-only was inside, no `temp/` was left, and `git status` stayed clean.
- **The listings:**
  - Both 2.7.41 builds have the same listing. It equals U7's (Section 21.5) as a set but not in order (M3, item 2): the gate's builds hold their entries in ASCII order, `R/` first, while U7's listing file puts `data/` first.
  - The 28.14 listing equals U5's in order.
- **`NEWS.md`** is byte-identical to the clone's in all three builds, and `README.md` in 28.14's.
- **The two 2.7.41 builds** differ in hash and size by the build stamp, as in the 1.3.0 gate.

**The UI suite,** file by file, after each series' own build, with no jamovi process before it: **both series passed whole, every file on its first attempt.** 2.7.41 ran from 8:40 PM to 1:46 AM and 28.14 from 1:47 to 7:00 AM. The minutes are each file's `run.log` span; U5's are in Section 21.7.

| File | Items | Checks | Image | 2.7.41 min | 28.14 min |
|---|---|---|---|---|---|
| ols | 49 | 487 | 19 | 26.8 | 27.1 |
| binreg | 39 | 387 | 15 | 21.3 | 22.5 |
| ordreg | 50 | 599 | 11 | 28.8 | 29.3 |
| mnreg | 43 | 581 | 15 | 29.1 | 32.1 |
| fracreg | 38 | 475 | 5 | 21.6 | 22.8 |
| poissonreg | 59 | 834 | 11 | 36.8 | 38.0 |
| nbreg | 66 | 895 | 10 | 40.5 | 42.0 |
| tobitreg | 37 | 468 | 8 | 21.7 | 22.2 |
| truncatedreg | 32 | 320 | 7 | 17.6 | 18.7 |
| intreg | 41 | 527 | 6 | 24.7 | 25.0 |
| panelreg | 43 | 565 | 8 | 26.1 | 26.7 |
| **All** | **497** | **6,138** | **115** | **295.0** | **306.4** |

**Facts common to all 22 files:**
- **The result:** exit 0 and `RESULT: PASS`, with every check and image check passing. There was no NOT RUN and no rerun, and Node's stderr was empty. The counts equal Section 21.7's, file by file.
- **Against U5's final runs** (Section 19.4), compared by item, step, check, kind, target and expected value: identical in all 22 files.
- **Option changes:** 0 unrequested; 0 lost or unanswered. The only changes without a request are the known two, ols item 9 step 4 and fracreg item 10 step 7, once in each series.
- **Failures and retries:** 0 screenshot failures and 0 page errors.
- **Resends and refocuses** (the owner's decision 2 on U6): 0 "resize_image retry" lines and 0 "had lost the focus" lines. U5's keyboard-resize race in 28.14 did not recur.
- **Helper gaps over 2 s:** 0 in 2.7.41, and 2 in 28.14 (panelreg 2.62 s, ols 2.66 s).
- **Holds over 15 s:** one in 19 of the 22 files, of 38.7 to 43.5 s. Each fell at the file's end, after the last item, while the helper's own lines stayed 1.0 to 1.1 s apart: the runner was reading the helper late while it restored (M3, item 6). None fell during an item. U5 shows the same hold, of 37 to 39 s.
- **`monitor.csv`:** every row shows session state 0, Console, desktop `Default` and not locked. `foreground` named Code in every row except 4 jamovi rows in tobitreg's 2.7.41 file, so PickerHost did not appear (L7).
- **`hold_awake.ps1`** in each file's window: the largest gap 6 s.

**The restore and the settings checks:**
- **The final restore** came at 7:01:45 AM, with jamovi closed. It reported `"identical": true`: 1,579 files, 3 written, 0 removed.
- **`modulesChanged`** lists 7 raidermetrics files. The snapshot held U7's install, built from `5a38ff9`, and the reinstall put back the 2.7.41 build of `c95ec17`, whose `NEWS.md` U7b corrected. So after a gate the installed module is the gate's last build (M3, item 3).
- **The six settings checks** (the preflight, before the first install, after each of the three installs, after the restore) found no `format` key, and `settings.json` stayed at 911 bytes.

**The wind-down:**
- `hold_awake.ps1` and the sampler stopped on their stop files at 7:02:48 AM, and no process of the gate's remained.
- The clone stayed at `c95ec17`, with `git status` empty and no stash.

**The gate's times against the projection** (the owner's M4; Section 21.7):

| Part | Projected (Section 21.7) | The gate |
|---|---|---|
| Setup and preflight | about 0.5 h | 7:10 to 7:37 PM |
| The stall check, with `test_local()` | 1 h; `test_local()` about 25 min | 1 h; `test_local()` 24.7 min |
| The UI suite | about 300 min (2.7.41) and 300 to 325 min (28.14), with driver time | 295.0 and 306.4 min of `run.log` time, overnight |
| In all | about 12 to 12.5 h | 11 h 53 min |

Against U5, by the gate's report, 2.7.41 ran 1.0% over (295.0 against 292.1 min) and 28.14 4.1% over (306.4 against 294.4), with mnreg the most (+10.3%, 32.1 against 29.1). Section 21.7's table sums U5's rounded minutes to 291.9 and 294.3.

**The gate's documentation findings, with their dispositions:**
- 1, npm's update notice on stderr: M3, item 1;
- 2, the listings' order: M3, item 2;
- 3, the restore and the installed module: M3, item 3;
- 4, where the gate's `status.md` lives: M3, item 4;
- 5, the console before the gate's console line: M3, item 5;
- 6, the times: M4;
- 7, the end-of-file hold: M3, item 6.

**The owner's decisions** (2026-12-05):
- **M1. The gate is accepted as PASSED** in 1.2.1's form (decision 7). It comprised:
  - the setup and preflight;
  - the stall check with `test_local()` (1,818 tests, 116,256 expectations, the 8 known skips);
  - both UI series, each passed whole on the first attempt (497 items, 6,138 checks, 115 image checks each), every file identical to U5's final run (22 of 22);
  - 0 unrequested changes, 0 resends or refocuses, 0 page errors;
  - the builds, the restore and six settings checks.
- **M2. The gate's six choices are accepted.**
  - **Choice 1,** with its reason: the 8:58 PM stop came from a regular expression in the chat's own driver, not from a check. truncatedreg had passed whole, and it was judged with the driver's own criteria, identical to U5, without a rerun. **A driver defect that stops the chain while every check has passed is not a gate stop; a failed check still is.**
  - **Choice 3:** the early console change was the owner's `tscon`.
- **M3. The documentation findings are recorded:**
  1. the gate's setup runs `npm ci --no-update-notifier`;
  2. reference `.jmo` listings are recorded in the archive's own order and compared as a set, with any order difference reported;
  3. the restore puts back `%APPDATA%\jamovi` but not an earlier module build: after a gate, the installed module is the gate's last build;
  4. a gate's `status.md` lives in its scratch folder;
  5. the owner may move the session to the console before the gate's console line; the gate checks the session id, not the order;
  6. the end-of-file hold of about 40 s is expected; a runner that reads the helper during its restore is a candidate for a later release that changes `uitest/`.
- **M4. The gate's times are recorded** beside the projection of about 12 to 12.5 h (above).
- **M5. `reports\status.md`** (outside the repository) is archived as `status_through_1.4.0.md`, and a new `status.md` starts under the 50-line limit.

### 22.2 Release step 3 result (2026-12-05)

**Status: done.** One commit on `dev-1.4`, "1.4.0: release step 3 (gate recorded, documentation)". After it, `main` is fast-forwarded to that commit, which is tagged `release-1.4.0` (annotated, "raidermetrics 1.4.0"), and `main`'s 2.7.41 build is built and installed (hard rules 2 and 7). `release-1.3.0` stays at `f8b462b`, `release-1.2.1` at `e3ce1c9`, `release-1.2.0` at `0ff5bb4`, `release-1.1.0` at `ade5ab7` and `release-1.0.0` at `44981d7`. As at 1.1.0 to 1.3.0, the hashes, the build's record and the pushes are in the report (`jamovi_dev\reports\2026-12-05_*_release-1.4.0-step3.md`), not here.

**No output was regenerated.** Nothing from the gate, its tooling included, was copied into the repository. The commit changes Markdown files only.

**The documents:**
- **This specification:**
  - Sections 22.1 and 22.2, and the status line;
  - dated notes after Section 12's phase table, in Section 13, and after Section 21.7's projection (M4).
- **CLAUDE.md:**
  - "What this project is": 1.4.0's release;
  - "Releasing a version", step 2: M3's items 1 to 5, `test_local()`'s counts at 1.4.0, and the gate's times as a dated note (M4);
  - "UI suite": M3's item 6, and that the keyboard-resize race did not recur in the gate;
  - "Version 1.4.0": released, a dated note after U7b's, and the gate's actual times in its scope line;
  - "Version 1.3.0", "The order of the work after 1.3.0": item 2 marked done as 1.4.0.
- **Unchanged:**
  - **README.md, NEWS.md and REVIEWERS.md:** nothing in them is stale after the gate. REVIEWERS.md's present-tense counts are the gate's (497 items, 6,138 checks, 1,818 tests, 116,256 expectations), and its seventh jamovi behavior, that every resize has sent its request since the suite holds each arrow across two frames, held in all 22 files.
  - **`uitest/README.md`,** which is under `uitest/`. Its step 3 still says `npm ci`, while CLAUDE.md's gate setup adds `--no-update-notifier` (M3, item 1).
  - **The plan files** (`RELEASE_1_0_PLAN.md`, `RELEASE_1_1_PLAN.md`, `RELEASE_1_2_PLAN.md`); 1.4.0 has none.

**The full suite** (standing rule 12): parallel, 16 workers, pinned, with the main process and every worker read back High / 65535, jmvcore 2.7.35, and nothing edited during the run. It ran from 8:28:37 to 8:53:23 AM, **24.8 min**. **1,818 tests, 116,256 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped,** exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." This paragraph was written after the run. The commit changes only `CLAUDE.md` and this specification, which no test reads. No Stata ran, so no serial-number scan was needed.

---

## References

- U0: `jamovi_dev\reports\2026-12-01_2033_U0.md`; `jamovi_dev\u0_work\`.
- U1's checks: `jamovi_dev\u1_work\` (`images.R`, `anchors.R`, `audit.R`, `assource.R`, `fitnames.R`, `probe_checks.R`).
- jmvcore 2.7.35 (R 4.5.3's library; jamovi 2.7.41's bundled copy): `Output`, `OptionOutput`, `OptionAction$perform()`, `Image$setSize2()`, `Image$size`, `Analysis$.sourcifyOption()`, `Options$eval()`.
- The jmvtools 28.4 compiler (jamovi-compiler 0.3.5): `header.template`, `compiler.js` (`optionify()`), `schemas/optionschemas.yaml`.
- jamovi-traps (local, `.claude/skills/jamovi-traps/references/data-io.md` and `testing.md`; verified there on 28.x).
- jmv 2.7.41's `ui/linreg.js` (the Save section and its Output controls).
