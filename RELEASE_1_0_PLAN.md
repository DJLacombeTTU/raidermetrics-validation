# RELEASE_1_0_PLAN.md: the road to raidermetrics 1.0.0

**Status: R0 (planning) written and approved by the owner 2026-11-12, with changes** (Section 5, "Settled by the owner"). R0-D1 was settled by TTU's reply; R0-D7 was changed to a gate that reruns every pipeline; a privacy listing was added for the owner's decision before R9 (Section 3.1); and R3's scope was set by the owner (Section 4.1). **R1, the documentation pass, done 2026-11-12** (Section 6, "R1 result"). **Section 3.1's privacy cleaning committed 2026-11-12. R2a, Linear Regression's R equivalent, done 2026-11-12** (Section 6, "R2a result"). **R2b, Binary Regression's, done 2026-11-12** (Section 6, "R2b result"). **R2c, Ordered Regression's, done 2026-11-12** (Section 6, "R2c result"). **R2d, the multinomial logit's, done 2026-11-12** (Section 6, "R2d result"): R2 is complete. **R3 part 1, the edge-case matrix, built and run 2026-11-12; the first stop's fixes made the same day, stopped at three batched decisions, and complete after the fourth round** (Section 6, "R3 part 1 result" and its second, third and fourth rounds). **R3 part 2, the click-through items, started the same day and complete 2026-11-12** (Section 6, "R3 part 2"). **R4, repository and validation hygiene, done 2026-11-12** (Section 6, "R4 result"). **R5, the `foreground` column, done 2026-11-13 as documentation only** (Section 6, "R5 result"). **R6, release step 1, done 2026-11-13** (Section 6, "R6 result"); `dev-1.0` pushed for the gate. Branch `dev-1.0` from `main` at `release-0.11.0` (`9286673`). No code, test, script or reference was changed in R0 or R1.

What R0 did, and where each part is:
- **Section 1:** an inventory of every open item in CLAUDE.md's "Before 1.0.0" list and in the eight specifications and CONVENTIONS.md, each with its source.
- **Section 2:** jamovi's library requirements, read on dev.jamovi.org on 2026-11-12, with the repository checked against each.
- **Section 3:** what making the GitHub repository public requires, with the read-only scans R0 ran.
- **Section 4:** the proposed phases to 1.0.0.
- **Section 5:** the decisions R0-D1 to R0-D16, each with a recommendation.

How the inventory was made. Four read-only agents each read whole files: PILOT, LOGIT, ORDINAL and CONVENTIONS; MULTINOMIAL and FRACTIONAL; COUNT; TOBIT and PANEL. I checked the items that the phases and decisions rest on against the files myself. One claim was wrong and is corrected here: FRACTIONAL_SPEC L730 says `release-0.6.0` was "never pushed", but `git ls-remote` shows it on GitHub at `7c7df03` (Section 1.6). Line numbers are those of `9286673`.

---

## 1. Inventory of open items

"Open" means the text records the item as not done. Closed items (marked done later in the same file) are not listed. Items marked **[1.0]** are proposed for 1.0.0 in Section 4; the others are proposed to stay open after 1.0.0 (R0-D14).

### 1.1 CLAUDE.md, "Before 1.0.0"

| # | Item | Source | |
|---|---|---|---|
| C1 | "R equivalent" blocks for Linear Regression (designed in PILOT_SPEC Section 9, never implemented), Binary Regression (planned, not designed), Ordered Regression (planned, to follow the binary design) and the multinomial logit (planned). The multinomial probit has none by design. | CLAUDE.md L211 to L216; PILOT L392 to L468; LOGIT L30, L432 to L440; ORDINAL L142; MULTINOMIAL L91; CONVENTIONS 6.4 (L54) | **[1.0]** |
| C2 | `monitor.csv`'s `foreground` column names the Claude desktop app, not jamovi: find what it records and fix it. This is a runner change. | CLAUDE.md L218; PANEL_SPEC "P6b result", finding 7 | **[1.0]** **Done at R5, documentation only:** the column was right (Section 6, "R5 result"). |
| C3 | Do-file 21b's unused `ebrant` (lines 325 to 358). Remove it "with the next change that reruns 21b". | CLAUDE.md L219; ORDINAL L14 | **[1.0]** with 1.5's O4 to O7 **Done at R4** (Section 6, "R4 result"). |

Two stale lines in CLAUDE.md are not on that list:
- L103 still says three jamovi behaviors are "verified on jamovi 28.x only, to be confirmed in the Phase 5 click-through". PILOT's test 5 and the UI suite have covered them since 0.1.0.
- L241 calls the screenshot timeout "still open" (Section 1.10, U1).

Both are documentation fixes. **[1.0]**

### 1.2 PILOT_SPEC.md (Linear Regression)

| # | Item | Source | |
|---|---|---|---|
| P1 | Phase 7: submit to the jamovi library. Done when it is "accepted into the jamovi library, and installs from it on Windows and macOS". The macOS part is now met by the library's own multi-platform builds rather than by a check of ours (the owner, R8, 2026-11-14; R0-D13 as changed again). | L205, L274 | **[1.0]** R9 |
| P2 | Prerequisite (a): written confirmation from TTU's Office of Research Commercialization that TTU does not claim the module (OP 74.04 §15.a(1)), with the use of Claude disclosed (§15.a(8)). The README carried `<!-- OWNER DECISION: copyright holder pending TTU ORC confirmation -->` (README L1876). | L212 | **Closed:** the reply was received (R0-D1); the README and DESCRIPTION were updated in R1 |
| P3 | Prerequisite (b): make the repository public. | L213 | **[1.0]** R9 |
| P4 | Phase 8: the debrief ("where each skill helped or misled; update CLAUDE.md"). | L206 | **[1.0]** R10 |
| P5 | The OWNER DECISION on a course dataset in `data-private/` (dataset, variables, cluster). It was never acted on, and `data-private/` does not exist. The status line (L5) still says "draft for the owner's review". | L5, L147 | close in R1 (R0-D15) |
| P6 | A user-chosen reference level, "deferred past the pilot". | L35 | after 1.0 |
| P7 | The pilot's out-of-scope list: survey design, frequency and analytic weights, IV, marginal effects for OLS, multiway clustering, CR2 and the wild cluster bootstrap. Panel FE has since arrived as `panelreg`. | L41 to L43 | after 1.0 |
| P8 | Whether an `enable:` rule on a Variable option works was never recorded. It was settled module-wide by CLAUDE.md ("a variable box cannot be disabled"), and `ols.u.yaml` has no such rule. | L321 | close in R1 |
| P9 | The R-equivalent sub-items: HC3 at leverage 1 gives non-finite values from `vcovHC()` where the module shows blanks, and no test covers that; `lmtest` comes from the validation library. | L452, L460 | **[1.0]** with C1 |

### 1.3 LOGIT_SPEC.md (Binary Regression)

| # | Item | Source | |
|---|---|---|---|
| L1 | The R equivalent block (C1). | L30, L432 to L440 | **[1.0]** |
| L2 | Out of scope for 0.3: cloglog and scobit; frequency and analytic weights; ROC and cutoff plots; `at()` margins and non-reference contrasts; interactions; Firth; multiway clustering; output variables. | L253 to L262 | after 1.0 |
| L3 | L7's "update to the jamovi library submission" and its status row were never marked done; 0.3.0 shipped with 0.4.0. | L731 | close in R1 |
| L4 | The L0 Mata checks and the owner's earlier observations were not rechecked at L6 (scripts 12 to 14b were, on 2026-11-02). | L754 | close in R1, as recorded |

### 1.4 ORDINAL_SPEC.md (Ordered Regression)

| # | Item | Source | |
|---|---|---|---|
| O1 | The R equivalent block (C1). | L142 | **[1.0]** |
| O2 | A question for the library submission: can the solid build server build a module with `minApp: 2.7.41`, when the highest solid requirement in the library's index is 2.7.27? | L747 | **[1.0]** R9, submission comments |
| O3 | `.gitattributes` forcing LF on `R/*.h.R` and `jamovi/*.yaml`, so fresh clones stop listing them as modified after a build. Deferred "to the release's other repository changes". Today's `.gitattributes` does not cover them. | L738 | **[1.0]** R4 **Done at R4.** |
| O4 | An ado-folder variable (for example `RAIDERMETRICS_STATA_ADO`) for do-files 19 to 22, which name `C:/Users/<user>/...` literally (`19_stata_ordered_behavior.do` L77). | L17, L736 | **[1.0]** R4 **Done at R4** (`validation/stata_ado_lib.do`, `RAIDERMETRICS_STATA_ADO`). |
| O5 | Do-files stop on a version mismatch of gologit2 and oparallel. Since 2026-11-03 only `brant.ado` is checked, by its SHA-256. | L19, L739 | **[1.0]** R4 **Done at R4** (gologit2 and oparallel by SHA-256). |
| O6 | `%USERPROFILE%`-style paths instead of the owner's absolute paths in CLAUDE.md, this spec, `uitest/README.md` and do-files 19 to 22. The committed Stata logs keep theirs (O7 decision). | L740, L746 | **Done 2026-11-12,** for documents, do-files, exploration scripts and the logs' path lines (Section 3.1) |
| O7 | The status line (L5) still says "O7, the release, is next"; 0.4.0 was released. | L5 | **[1.0]** R1 |
| O8 | gologit2's autofit, and the out-of-scope models: cloglog and cauchit, scale models, stereotype and continuation ratio, panel and random effects. | L76, L371 to L373 | after 1.0 |
| O9 | The score wild cluster bootstrap, "deferred module-wide". | L358; MULTINOMIAL L291; FRACTIONAL L252 | after 1.0 |
| O10 | Pratt (1981): only the abstract was read. | L206 | after 1.0 (Section 1.12) |

### 1.5 MULTINOMIAL_SPEC.md (Multinomial Regression)

| # | Item | Source | |
|---|---|---|---|
| M1 | A candidate StataCorp report: `mprobit, probitparam` standard errors are $2^{-1/4}$ times the default's where the rescaling implies $2^{-1/2}$. A reproduction and draft exist outside the repository (`jamovi_dev\m2_work\probitparam_example.do`, `probitparam_report_draft.txt`, 2026-10-30). Not sent. | L65 | R0-D12 |
| M2 | The status line (L5) still says M4 "Stage B … awaits the owner's review"; M5 to M7 are done. | L5 | **[1.0]** R1 |
| M3 | Text that M4 superseded but never edited: the `categories_alphabetical` Notice (L41, L197, L550), "draft wording" (L527, L541), and test 9's `identical()` guard (L745). | as given | **[1.0]** R1 |
| M4 | M7's "library submission update" and the release-approval row were never recorded. | L763 | close in R1 |
| M5 | Power of the two tests in Monte Carlo design A was planned as "reported only" and is not reported. | L671 | close in R1, as recorded |
| M6 | The logit separation rule was not recalibrated with the package's code (the probit was, at M3p). | L276, L387, L434 | after 1.0 |
| M7 | Out of scope: correlated-error probit, conditional, mixed and nested logit, Firth, `slogit`. | L32, L288 to L291 | after 1.0 |
| M8 | Unverified: Prékopa (1973)'s page range; Albert and Anderson's own wording; the listed order of `y3n` in UI item 7. | L144, L231, L211 | after 1.0 (Section 1.12) |
| M9 | M0's evidence scripts live outside the repository (`jamovi_dev\m0_work`). FRACTIONAL moved its exploration scripts into `validation/exploration/`. | L17 to L19 | R0-D15 **Done at R4** (R0-D15 b). |

### 1.6 FRACTIONAL_SPEC.md (Fractional Regression)

| # | Item | Source | |
|---|---|---|---|
| F1 | The status line (L5) ends at F6. The F7 record says `release-0.6.0` was "never pushed" (L730), but it is on GitHub at `7c7df03`. The library-submission update and the release approval were not recorded (L715). | L5, L715, L730 | **[1.0]** R1 |
| F2 | The UI suite's unexplained events of the 0.6.0 gate: screenshot timeouts in 28.14 (L720 to L723); mnreg item 24 at 31 s (L720); fracreg item 19's move-up timeout (L721); mnreg item 3's revert (L727 to L728); fracreg item 15's lost save (L731 to L735). None has recurred since its mitigation. | as given | Section 1.10 |
| F3 | Whether a Group Policy makes the session lock when the display turns off (needs administrator rights). | L724 | after 1.0 |
| F4 | The heteroskedastic fractional probit, and the out-of-scope models (two-part, beta, fractional multinomial, panel, RESET-type tests, bootstrap, jackknife, frequency weights). | L24, L250 to L252 | after 1.0 |
| F5 | Unverified sources and inferences: Cameron and Windmeijer (1997); Gourieroux, Monfort and Trognon (1984); Sampford (1953); Santos Silva and Tenreyro (2010); `fracreg`'s failure pattern; the jamovi workarounds "inferred, not run"; the pasted-column level order. | L48, L92, L107, L192, L241, L258, L263, L764 | after 1.0 (Section 1.12) |
| F6 | No candidate report: `fracreg`'s silent failures (FD3, L51) are recorded only as README known behaviors. | L51 | R0-D12 |

### 1.7 COUNT_SPEC.md (Poisson, negative binomial, zero inflation)

| # | Item | Source | |
|---|---|---|---|
| N1 | A candidate StataCorp report: `nbreg` misses the maximum on five identified cases; it reports a log likelihood 0.0075 above the true maximum near y ≈ 1e9; r(430) at the maximum; `zinb` stops silently 0.842 below the maximum with an inflation offset, and reports convergence at an interior point (script 54, design B, replication 293; evidence in `validation/exploration/dbg293.do` and its four R scripts since R4, written in `jamovi_dev\z2b`). Not sent. | L517 to L529, L1148, L1215, L1688 | R0-D12 |
| N2 | NB1, "possible later". | L54, L290 | after 1.0 |
| N3 | An inflation offset, "not offered in 0.8". | L1230 | after 1.0 |
| N4 | The average Pr(y = k) with delta-method SEs: the estimator computes them and the tests check them, but no table shows them. | L58, L397, L726 | after 1.0 |
| N5 | The existence rule's step 3 for the count equation was never reached by a case, so never recalibrated. | L241, L725 | after 1.0 |
| N6 | Recorded limits with no fix planned: the separation search is not exhaustive (L1262, L1653); the README's ZI block has one start and no ridge or separation search (L1697); NB2's robustness to a misspecified variance and NB1's inconsistency are not tested (L138, L158). | as given | after 1.0 |
| N7 | `50b_r_zi_edge.R`'s stale label for code 3, kept so the output stays byte-identical. | L1771 | after 1.0 |
| N8 | Stale wording: Section 7's heading "proposed" (L938), "Z1 writes the specification into it" (L975), the Z2 row without "Done" (L1489), and Section 3's YAML version 0.7.0 (L318). | as given | **[1.0]** R1 |
| N9 | Test-suite time varied threefold with no code change; the cause was not established. It is mitigated by pinning. | L781 | Section 1.10 |

### 1.8 TOBIT_SPEC.md (Tobit, truncated and interval regression)

| # | Item | Source | |
|---|---|---|---|
| T1 | A candidate StataCorp report: `margins, atmeans` after `tobit` and `intreg` with variable limits silently uses row 1's limits. The MEMs are off by 25% to 395% after `tobit` and by 14% to 1,266% after `intreg`. Not sent. | L78, L163, L2335 to L2347 | R0-D12 |
| T2 | A candidate report to the survival package's maintainer: `residuals.survreg(type = "dfbeta")`, and so `robust = TRUE` and `cluster()`, are wrong for interval-censored rows. The robust variance is off by up to 11.8% and the clustered by up to 639%. Checked on survival 3.8-6; 3.8-12's NEWS shows no relevant change, but 3.8-12 itself was not run. Not sent. | L158, L2349 to L2359 | R0-D12 |
| T3 | No specification tests (conditional-moment normality, Cragg), "no specification test in 0.9". | L73, L91, L2324 to L2327 | after 1.0 |
| T4 | No truncation option for interval regression; Stata's `het()` out of scope. | L150, L1902 | after 1.0 |
| T5 | The T6 clone ran slower than the main clone; the cause is not known. | L1252 | Section 1.10 |
| T6 | Unverified sources: McDonald and Moffitt (1980)'s journal details; Skeels and Vella (1999); Orme (1989); Orme and Ruud (2002); del Castillo (1994). | L91, L293, L346, L2369, L2371 | after 1.0 (Section 1.12) |

### 1.9 PANEL_SPEC.md (Panel Regression)

| # | Item | Source | |
|---|---|---|---|
| A1 | The `foreground` column (C2). | "P6b result", finding 7 | **[1.0]** **Done at R5** (C2). |
| A2 | A candidate jamovi report: an option change lost when the answer to an older revision overtakes it. There is one trace, from the P6 gate; 492 probe trials did not reproduce it. mnreg item 3's revert of 0.6.0 "may be the same race; that is not shown". | Section 10; "P6 result"; "The fix" | R0-D12 |
| A3 | Two candidate plm reports: `phtest.panelmodel()` returns `abs()` of the statistic with df the number of coefficients; `phtest.formula(method = "aux")` picks the tested coefficients by position. Checked on plm 2.6-7. Not sent. | Section 10 | R0-D12 |
| A4 | A weighted Mundlak test, "a possible later addition". | Section 0 PD12; Section 9 | after 1.0 |
| A5 | Clusters other than the unit; ML random effects; between `wls`; Stata's default (non-`sa`) components; an HC-only SE type; a real dataset; nonlinear and dynamic panels; bootstrap. | Section 0 PD3 to PD5, PD13, PD14, PD16 | after 1.0 |
| A6 | Helper stalls (P6 and P6b; PowerShell logging inferred), quits holding the runner about 25 s, the pinned Monte Carlo faster in the clone. | "P6 result", "P6b result", findings 6 and 7 | Section 1.10 |
| A7 | Other plm and sandwich behaviors recorded but not proposed as reports: the singular `ercomp()` with time effects; `within_intercept()`'s SE; `vcovCL()` counting unused factor levels as clusters; `vcovHC()` refusing weights. | Sections 3 and 6 | R0-D12 |

### 1.10 The UI suite's unexplained events (F2, N9, T5, A6, CLAUDE.md L241)

Each was mitigated:
- the runner now waits on jamovi's own signals;
- the option guard and the pacing;
- the save checks;
- the session and lock guards;
- the 15 s helper limit;
- pinning.

None recurred in the gates of 0.7.0 to 0.11.0, which ran 3,633 to 4,033 checks per series with every check passing. **Recommendation:** record them as closed, mitigated but not explained, in one paragraph of CLAUDE.md ("UI suite"), and stop calling the screenshot timeout "still open". They are not 1.0.0 blockers (R0-D10).

### 1.11 CONVENTIONS.md

| # | Item | Source | |
|---|---|---|---|
| V1 | 6.4: "an analysis without the block records why in its spec". Linear, Binary and Ordered Regression say "planned", not why. C1 closes this either way. | L54 | **[1.0]** |
| V2 | Section 7: every version has a fresh-clone verification and a click-through in both series. That applies to 1.0.0. | L67 to L68 | **[1.0]** R7 |
| V3 | jamovi's level order for an integer column set to Nominal is "observed, not read from source". It is guarded by the UI suite. | L33 | after 1.0 |

### 1.12 Unverified citations

The specs say plainly which papers were not read: O10, M8, F5, T6, and COUNT's Santos Silva and Tenreyro, Correia et al. and the Z0 papers (L193, L194, L1083). The specs need not change; they are honest records. **The README** is the public document. **Recommendation:** in R1, check every reference the README cites against the publication (journal, volume, pages), and change nothing in the specs.

### 1.13 Problems in other software recorded with no report proposed

From the four agents' reading:
- SPost13's `brant` gives wrong statistics when a predictor is omitted for collinearity, and ignores `vce(cluster)` (ORDINAL L92 to L97, L555);
- `oparallel` does the same (L95);
- gologit2's r(503) on a 150-row fit (L554) and its weighted `e(ll)` (L427);
- `logit`'s converged report under separation (LOGIT L218 to L222);
- Mata's `rank()` (LOGIT L123);
- `sandwich::estfun()` on `clm(nominal =)` (ORDINAL L227);
- `marginaleffects` on `clm(nominal =)` (L405);
- `brant::brant`'s small error (L85 to L88);
- `polr` keeping an empty level (L303);
- four jamovi client and compiler behaviors: `enable:` on a variable box, `visible:` dropped on a Group, `events` keys compiled to empty handlers, and no footnotes on a table with no rows (PILOT L63, LOGIT L420, ORDINAL L481, CONVENTIONS L45).

R0-D12 asks which, if any, become reports.

### 1.14 Known properties found after the release

- **The `atmeans` references carry float rounding of about $10^{-8}$** (found in X1 of 1.1.0, 2026-11-15; INTERACTIONS_SPEC.md, Section 9.5, F1, and X1-J). Stata's `margins` holds `at()` values in temporary variables of the default storage type, float unless `set type double`; a MEM then moves by about $10^{-8}$ in absolute terms. The reference do-files that use `atmeans`, 15, 22, 31, 39, 46, 51, 58 and 64, do not set it, so their MEM references carry this rounding. They passed the 1.0.0 comparisons at $10^{-6}$. **A known property, not a defect:** nothing in those references changes (hard rule 1), and a future comparison against them allows for it.

---

## 2. jamovi's library requirements

**Read on 2026-11-12:**
- "Distributing Modules", https://dev.jamovi.org/tutorial/tuts0111-distributing-modules: "Step 1: Preparing for Submission", "Step 2: Submission and Review" and "Step 3: Submitting an Update";
- the submission form, https://dev.jamovi.org/submit;
- the module definition, https://dev.jamovi.org/api/module-definition;
- "Module Datasets", https://dev.jamovi.org/tutorial/tuts0110-module-datasets;
- "Translation", https://dev.jamovi.org/tutorial/tuts0204-translation;
- "Input Checks", https://dev.jamovi.org/tutorial/tuts0104-input-checks;
- "Additional Notes", https://dev.jamovi.org/tutorial/tuts0112-additional-notes.

The older URL `tuts0204-distributing-modules.html` returns 404, and `tuts0110-distributing-modules` returns 404. The page numbering has changed since PILOT_SPEC was written; PILOT L225 quotes the older page.

| Requirement (the page's words, short) | The repository | Verdict |
|---|---|---|
| A "distinctive, memorable name"; no dot; not containing "jamovi" | `raidermetrics` | Met (PILOT L217, item 1) |
| Analyses need "clear titles and descriptions" | All 11 `.a.yaml` files have a `title` and `description.main` and `.R`; `0000.yaml` gives each a description | Met. Minor: the module's title is "Applied Econometrics" in `0000.yaml` and "Econometrics Analyses for jamovi" in DESCRIPTION's `Title` (R0-D9) |
| Example data, bundled as module datasets, with usage notes in README.md or the submission comments | 10 `.omv` files registered under `datasets:`, all simulated; the README says how to open them | Met |
| Datasets contain "absolutely no sensitive, confidential, or personally identifiable information" | All simulated, each written by its pipeline's simulation step (for example `37_simulate_fractional.R`, `44_simulate_count.R`, `56_simulate_tobit.R`, `68_simulate_panel.R`); no file under `data-private/` was ever committed (Section 3) | Met |
| "Stability and testing": missing data, special characters in variable names, entirely empty datasets | Listwise deletion with a Notice everywhere (CONVENTIONS 4). `.init()` on zero rows is tested (`test-init-zero-rows.R`). A no-rows rejection is tested for binreg, ordreg, mnreg, fracreg, limreg and panelreg. Names with spaces and accents are tested in the UI for ols (item "Names with spaces and accents, levels with special characters") and headless for ols and countreg (`check.names = FALSE` in `test-headless.R` and `test-countreg-headless.R`). | **Not shown for every analysis.** No single test runs all 11 on empty data, all-missing data and unusual names. R3 adds one (R0-D5) |
| Builds with `jmvtools::install()` without errors | Every release since 0.1.0; last at 13:44:07 UTC on 2026-11-12 | Met |
| `DESCRIPTION`: accurate summary and author information | `Authors@R` with `aut` and `cre`; the description is accurate | Met. Missing: `URL`, `BugReports`, and a `cph` (copyright holder) role, which waits on P2 (R0-D1, R0-D9) |
| Clean repository: no `build/`, `dist/` or `.jmo` | `.gitignore` excludes all three; no such path in any of the 226 revisions (Section 3) | Met |
| An OSI-approved license named in DESCRIPTION; not AGPL3; GPL2+ recommended; GPL compliance for bundled GPL packages | `GPL (>= 2)`, the full GPL-2 text in `LICENSE`. Bundled: jmvcore 2.7.35 (GPL (>= 2)), R6 2.6.1 (MIT), testthat 3.3.2 (MIT, Suggests). | Met. The copyright notice waits on P2 |
| English at minimum | English (American) throughout, wrapped for translation with `.()` | Met. No translation catalog; none is required (R0-D9) |
| Version in both `0000.yaml` and `DESCRIPTION`, semantic versioning | Both at 0.11.0, set together at every release | Met; 1.0.0 in R6 |
| The maintainer in `0000.yaml` confirms the submission by email | `maintainer: Donald Lacombe <donald.lacombe@ttu.edu>` | Met |
| A GitHub repository URL on the form | Private today (Section 3) | **Blocked on P2 and P3** |
| Dependencies are installed from "a fixed CRAN snapshot"; use `::`, not `import()` | Imports only jmvcore, R6 and base packages; the NAMESPACE has only `importFrom(jmvcore, .)`, which "Translation" recommends | Met |
| Platforms: the library builds for solid and current on Windows, macOS (Apple Silicon and Intel) and Linux | `usesNative: false`, pure R. Tested on Windows only, in solid 2.7.41 and current 28.14. | Met for building. Untested by us on macOS and Linux. PILOT's acceptance asks for "installs from it on Windows and macOS". **Since R8 (the owner, 2026-11-14), the library's own builds cover that:** listing a module means the jamovi project "takes care of building your module for all the different platforms (macOS, Windows, Linux, and their respective architectures)" from its GitHub repository (dev.jamovi.org, "Distributing Modules"). Per-platform builds matter for compiled C or Fortran code, and this module has none (R0-D13) |
| `minApp` | 2.7.41, the version tested. ORDINAL L747's question for the build server goes in the submission comments (O2) | Open question, R9 |

---

## 3. Making the GitHub repository public

**Today:** the repository is private. An anonymous request to the GitHub API for it returns 404 (2026-11-12).

**The scans R0 ran (read-only):**

| Check | Result |
|---|---|
| CONVENTIONS 7's serial-number scan over every revision | 0 hits for the serial number and both banner lines in all 226 revisions, the working tree, commit messages and identities (the pre-push scan of release-0.11.0, step 3, 2026-11-12). The licensee name and organization appear only as the author: `CLAUDE.md`, `PILOT_SPEC.md`, `README.md`, `jamovi/0000.yaml`, `DESCRIPTION`, and the commit identities. |
| Hard rule 4: no course data | No path under `data-private/` in any revision (all 836 paths ever committed). `data-private/` does not exist on this machine. All committed data are simulated. |
| Other paths that must stay private | None ever committed: `.Rprofile`, `*.jmo`, `stata.lic`, root `*.log`, `uitest/results/`, `node_modules/`, `build/`, `.claude/skills/` (the two unlicensed skills), `.Renviron`, `.RData`, `.Rhistory`. |
| Third-party code | No `.ado`, `.mlib` or help file is tracked; gologit2, oparallel and SPost13 stay in `jamovi_dev\tools\stata_ado`. |
| Commit identities | 224 commits as Donald Lacombe <donald.lacombe@ttu.edu>; 2 made on GitHub's web interface as DJLacombeTTU with a personal address. ORDINAL's O7 decision (2026-10-30) was no history rewrite. Since 2026-11-12 this history stays private, and the public repository is a fresh snapshot (Section 3.1). |
| The Windows user name | `C:\Users\<user>` appears in 53 tracked files: 29 Stata `log using` logs, 12 do-files, 6 R scripts and 6 documents. It is also in history. The O7 decision: they stay; replacement going forward is O6. **Replaced by `%USERPROFILE%` on 2026-11-12** (Section 3.1); the archive's history keeps it, and the public snapshot will not. |
| File sizes | The largest blob ever is 27.5 MB (`validation/output/26_mc_ordinal_npo_indicators.csv`). That is under GitHub's 50 MB warning and its 100 MB limit. The tracked tree is 59.9 MB. |
| Committed tool settings | `.claude/settings.json` and `.claude/hooks/protect-reference.sh`: a hook that blocks edits under `validation/reference/`. They contain no personal data. |

**Already settled:**
- **PILOT L224, item 8:** "`CLAUDE.md`, `PILOT_SPEC.md` and `validation/` stay in the public repository".
- **ORDINAL L745 to L746:** no history rewrite, and the user-name paths stay.

**What R0 proposes before the switch** (R9 unless noted):
1. **TTU's written confirmation (P2).** Received (R0-D1, recorded 2026-11-12): TTU's Office of Research Commercialization replied that software developed purely for teaching is not owned by TTU (the Regents' Rules on pedagogical works), and that the owner may release it as open source. The e-mail stays in the owner's records, not in the repository. The copyright holder is Donald Lacombe; the README and DESCRIPTION say so since R1. This item no longer blocks R9.
2. **A final scan the day of the switch:**
   - CONVENTIONS 7's scan, the full form over every revision and every branch and tag;
   - the path check above;
   - a search of every revision for credentials and tokens (`token`, `password`, `secret`, `ghp_`, `BEGIN .* PRIVATE KEY`);
   - a search for course or student identifiers.
   R0 ran the first two; the third and fourth are new.
3. **The README, written for the public** (R1 and R6; R0-D8):
   - **"Installation":** the library paragraph is an OWNER DECISION placeholder (L253). The side-load step points to "this repository's Releases page", which has no releases (R0-D11).
   - **"Using the syntax in R":** "Once this repository is public, the package installs from GitHub" (L274). It needs rewording at the switch.
   - **"License":** the copyright placeholder (L1876).
   - **"Contact":** an address for issues (GitHub Issues) beside the e-mail. jamovi's reviewers may give their feedback as a GitHub issue.
   - **A short "For developers" section:**
     - `CLAUDE.md` is the instruction file the AI agent worked under, and its machine paths are this machine's;
     - the specifications record every decision;
     - `validation/` holds the scripts and references;
     - `uitest/` is the click-through suite.
   - **A table of contents.** The README is 1,882 lines, about 1,100 of them the R equivalent blocks and the Stata and R tables, which CONVENTIONS 6 places in the README.
4. **GitHub settings** (the owner, in the web interface): description, topics, Issues on, and whether to delete the merged branches `dev-0.5` to `dev-0.11` and `release-0.4.0` on `origin`. Every release keeps its tag (R0-D11). *Since Section 3.1's decision, these apply to the new public repository. The private archive keeps its branches and tags unchanged, so there is nothing to delete.*
5. **`RELEASE_1_0_PLAN.md` (this file)** stays public, as the specs do. R1 added it to `.Rbuildignore`; it does not ship, because `R CMD INSTALL` installs no top-level Markdown file other than `README.md` under R 4.6.

### 3.1 Privacy before going public

**Decided by the owner, 2026-11-12:** publish a **fresh public repository from a cleaned snapshot.** Existing history is not rewritten or force-pushed.

- **This repository stays private** as the development archive, with its full history unchanged.
- **Before R9, on `dev-1.0`:**
  - **Done 2026-11-12:**
    - the Windows user name replaced by `%USERPROFILE%` in all 53 files, the Stata logs' path lines only;
    - the personal address removed from ORDINAL_SPEC and this file;
    - the full privacy scan rerun on the working tree. Its result, below ("The cleaned working tree"), has 0 hits of personal data.
  - **The hashes:** no hashed file was among the 53, so no hash changed. The hash tests were rerun anyway.
- **At R9, with the owner's approval only:**
  - the public repository is created from the release-1.0 tree as **a single initial commit**, authored with the owner's GitHub no-reply address;
  - the full scan is rerun on it: every blob, message, identity and tag.
  - Nothing is pushed, and no public repository is created, without the owner's approval at R9.
- **R9 decisions (the owner, 2026-11-12):**
  - **The names.** This private repository is renamed `DJLacombeTTU/raidermetrics-dev`, and the new public repository takes the name `DJLacombeTTU/raidermetrics`. DESCRIPTION's `URL` and `BugReports` and the README's `remotes::install_github("DJLacombeTTU/raidermetrics")` stay as they are, so they point at the public repository. At R9, this clone's remote `origin` is updated to the renamed repository: `git remote set-url origin https://github.com/DJLacombeTTU/raidermetrics-dev.git`, then `git ls-remote` to confirm.
  - **The order:** rename first, then create the public repository. GitHub redirects a renamed repository's old URL until a repository is created at that name, so the redirect ends when the public one is created.
  - **The no-reply address** for the public repository's initial commit: **not yet supplied.** The owner's message held a placeholder, so no address is recorded. The owner gives it at R9, from GitHub's Settings, Emails, in the form `<id>+<user>@users.noreply.github.com`.
  - **Neither the rename nor the public repository happens before R9.** Both need the owner's approval at that step.

The R0 listing that the decision rests on follows. **The scan:** every blob of every revision (1,540 unique blobs, 287.8 MB, 227 revisions after R0; R1's commit adds only Markdown and the two files listed in its result), with gzip (`.rds`) and zip (`.omv`) blobs scanned inside, together with every commit message, identity and tag message. Its script is kept outside the repository (`privacy_scan.py`, in the session's scratch folder).

It searched for:
- e-mail addresses;
- Windows and Unix home paths (`C:\Users\…`, `/c/Users/…`, `/home/…`, `/Users/…`), and OneDrive;
- IPv4 addresses;
- phone numbers;
- TTU R-numbers (`R` and 8 digits);
- SSN patterns;
- access tokens and private keys (`ghp_`, `github_pat_`, `gho_`, `AKIA…`, `BEGIN … PRIVATE KEY`, Slack tokens);
- `password`, `secret`, `api_key`, `access_token` and `credential` followed by `:` or `=`;
- a street address (`Lubbock`, `TX 794xx`, `Box 4xxxx`);
- this computer's name and its Windows domain.

The Stata license values are covered by CONVENTIONS 7's scan, rerun in R1 over all 227 revisions and the working tree with R1's edits (Section 6, "R1 result").

**The two commits with a personal address,** both made on GitHub's web interface before the first local commit, as author DJLacombeTTU with a personal address, committer GitHub. They stay in this private archive and do not reach the public repository:

| Commit | Date | Message |
|---|---|---|
| `9ddf0bd` | 2026-10-27 | Initial commit |
| `4328171` | 2026-10-27 | Update .gitignore to include new ignore patterns |

The address also appeared in two documents, ORDINAL_SPEC's O7 decisions (L745) and this file. It was removed from both on 2026-11-12.

**The 53 files with the Windows user name** (`C:\Users\<user>\…` or `C:/Users/<user>/…`), as found in R0: the same 53 paths at HEAD and across all history, and no other user name. The count after each is the number of lines; 146 in all.

- **Documents (6):**
  - `CLAUDE.md` 5;
  - `COUNT_SPEC.md` 2;
  - `ORDINAL_SPEC.md` 3;
  - `PANEL_SPEC.md` 2;
  - `TOBIT_SPEC.md` 2;
  - `uitest/README.md` 1.
- **Do-files (6, 2 lines each):** `validation/19_stata_ordered_behavior.do`, `21_stata_ordinal_edge_behavior.do`, `21a_stata_brant_omitted.do`, `21b_stata_genordered_edge.do`, `22_stata_ordinal_reference.do`, `28_stata_multinomial_behavior.do`.
- **Exploration scripts (12, 1 line each):** `validation/exploration/c0_r_count.R`, `c0_stata_count.do`, `c1_freq_cap.R`, `c1_nb2_hessian.R`, `i0_r_data.R`, `i0_stata_fail.do`, `i0_stata_intreg.do`, `p0_stata_panel.do`, `t0_r_tobit.R`, `t0_stata_tobit.do`, `z0_r_zi.R`, `z0_stata_zi.do`.
- **Stata `log using` logs (29),** in `validation/output/`:
  - `19_stata_ordered_behavior.log` 12;
  - `21_stata_ordinal_edge_behavior.log` 10;
  - `21a_stata_brant_omitted.log` 4;
  - `21b_stata_genordered_edge.log` 8;
  - `22_stata_ordinal_reference.log` 12;
  - `28_stata_multinomial_behavior.log` 8;
  - `58_stata_tobit_reference.log` 4;
  - `63_stata_interval_edge.log` 3;
  - `64_stata_interval_reference.log` 5;
  - `69_stata_panel_edge.log` 3;
  - 2 lines each: `01_stata_reference.log`, `05_stata_edge_behavior.log`, `06_stata_pweight_behavior.log`, `08_stata_pweight_reference.log`, `12_stata_binary_behavior.log`, `13_stata_binary_convergence.log`, `14b_stata_binary_edge_behavior.log`, `15_stata_binary_reference.log`, `30_stata_multinomial_edge.log`, `31_stata_multinomial_reference.log`, `36_stata_fractional_behavior.log`, `38_stata_fractional_edge.log`, `39_stata_fractional_reference.log`, `45_stata_count_edge.log`, `46_stata_count_reference.log`, `50_stata_zi_edge.log`, `51_stata_zi_reference.log`, `57_stata_tobit_edge.log`, `70_stata_panel_reference.log`.

**How the 53 files were cleaned (2026-11-12).** A script replaced the home path `C:\Users\<user>` and `C:/Users/<user>` with `%USERPROFILE%` byte for byte, keeping every other byte and line ending. That made 146 replacements, every one the first part of a path, and left no occurrence of the user name.
- **Documents, comments and the logs:** the literal `%USERPROFILE%`. In the 29 logs, only the lines that hold a path changed:
  - each log's `log:` header;
  - the do-files' echoed `local adodir` line;
  - the ado-path listing;
  - `which` and "is read from" lines;
  - Stata's temporary-file lines.

  No other line of a log changed. A search of the logs for a path that Stata had wrapped across two lines found none.
- **The one executable line, in the six do-files 19, 21, 21a, 21b, 22 and 28:** `local adodir "C:/Users/<user>/Desktop/jamovi_dev/tools/stata_ado"` became `` local adodir = subinstr("`: env USERPROFILE'", "\", "/", .) + "/Desktop/jamovi_dev/tools/stata_ado" ``. That is Stata's reading of `%USERPROFILE%`, with backslashes turned to slashes, because the do-files compare `adodir` with `findfile`'s result in forward slashes.
  - It stays one line, so no line number cited elsewhere moves (21b's `ebrant`, lines 325 to 358).
  - Checked in Stata 19 batch mode on 2026-11-12: the line, copied from do-file 19, gives exactly the old value, and `brant`, `oparallel`, `gologit2` and `mlogtest` are all found there. The batch log had no `r(###)` and was deleted; Stata's output went to a file only (CONVENTIONS 7).
- **CLAUDE.md:** "Environment" now says that PowerShell does not expand `%USERPROFILE%` and gives each tool's form (`$env:USERPROFILE`, `$USERPROFILE`, `Sys.getenv("USERPROFILE")`, `` `: env USERPROFILE' ``).
- **Effects on reruns (R4 and R7):**
  - A rerun of 19, 21, 21a, 21b, 22 or 28 writes the new `local adodir` command into its log where the committed log shows the old one with `%USERPROFILE%`. R4's and R7's comparisons list that line as an expected difference, beside the path lines that already differ in any clone. The value it gives, every other line and every reference are unchanged.
  - R4 keeps O4 (an ado-folder variable) and O5. O6 is now done for the do-files and the documents.
- **In this archive's history** the user name stays. It does not reach the public repository, which starts from a cleaned snapshot.

**Nothing else personal appears in any revision.** The other matches:
- **E-mail:** `donald.lacombe@ttu.edu`, the author and maintainer, public by design (DESCRIPTION, `0000.yaml`, README, PILOT and ORDINAL, and the commit identities); `contact@jamovi.org` (PILOT); `noreply@anthropic.com` and `noreply@github.com` (commit trailers and committers); and `rwilliam@nd.edu`, gologit2's author's address, printed by gologit2 in four ordinal Stata logs.
- **IPv4-shaped strings:** only version numbers (`2.7.41.0`, `28.14.0.0`, `1.18.6.1`).
- **The Windows domain:** it matched only "TTU" or "ttu", the institution's name and the e-mail domain. One three-byte "Ttu" inside a compressed reference `.rds` is binary data.
- **0 hits:** phone numbers, R-numbers, SSN patterns, tokens or keys, secret assignments, street address, the computer's name, OneDrive.
- The one other "Users" path match is the literal `C:\\Users\\...` in `.claude/hooks/protect-reference.sh`'s comment.

**The cleaned working tree** (2026-11-12, after the replacement and the removal). The same scan, in a working-tree mode, read every tracked file, and every untracked file not ignored, of `dev-1.0`'s working tree: 831 files, 246.6 MB. It added two searches: the Windows user name itself, and the personal address, both its local part and its mail provider's name. The result is in Section 6, "Privacy cleaning result".

---

## 4. The phases to 1.0.0

The phase template (CLAUDE.md) is for new models. For 1.0.0 this plan uses the letter R and adapts the template:
- each phase ends with its report;
- the next phase starts when the owner says so;
- **one** full gate covers every code change (R7), as in "Releasing a version";
- in each phase, targeted test and UI runs prove the change.

The estimates are working sessions of this agent, measured as at 0.9.0 to 0.11.0; "h" is wall time.

| Phase | Work | Changes | Gate? | Estimate |
|---|---|---|---|---|
| **R0** | This plan | `RELEASE_1_0_PLAN.md` | No | Done |
| **R1** | **Documentation pass.** Stale status lines and text (C1's two stale lines, P5, P8, L3, L4, O7, M2 to M5, F1, N8). The UI-suite paragraph of Section 1.10. The README's references checked (1.12). `%USERPROFILE%` paths in the documents (O6, documents part). A pointer to this plan in CLAUDE.md's opening. `.Rbuildignore` gains this file. **Added by the owner:** DESCRIPTION's title, `URL`, `BugReports` and copyright holder, and the README's public sections. **Done 2026-11-12** (Section 6, "R1 result"); the README's references moved to R6. The documents' paths were done after Section 3.1's decision, on the same day. | Markdown, `.Rbuildignore`, DESCRIPTION's metadata | Covered by R7 | Done |
| **R2** | **The four R equivalent blocks (C1, V1),** one sub-phase each, in this order: R2a Linear (PILOT Section 9's design, revised to the README-block form the later analyses use; R0-D2), R2b Binary (observed-information bread for probit by hand), R2c Ordered (`ordinal::clm` with `sandwich` for the proportional-odds model; the Brant test and margins in base R; the generalized model as R0-D3 settles), R2d the multinomial logit (`nnet::multinom` polished, `sandwich`). Each block is run by its own `test-*-r-equivalent.R`, as at 0.8.0 to 0.11.0, against the estimator and the references. `lmtest`, `ordinal` and `nnet` come from the validation library (already pinned). | `README.md`, 4 new test files; no `R/` change | Covered by R7 | 4 to 6 sessions (R2a 1, R2b 1 to 1.5, R2c 1.5 to 2, R2d 1). **R2a done 2026-11-12** (Section 6, "R2a result"). **R2b done 2026-11-12** ("R2b result"). **R2c done 2026-11-12** ("R2c result"). **R2d done 2026-11-12** ("R2d result"); R2 complete |
| **R3** | **Edge-case audit (Section 2, "Stability"),** with the owner's scope (Section 4.1): the full matrix of cases for all 11 analyses run without jamovi, and one click-through item per analysis for edits made in jamovi, checked in both series. A crash or a wrong result is fixed here, in `R/`; a fix that changes behavior stops for the owner's decision. | `tests/`, `uitest/`; perhaps `R/` | Covered by R7 | 2 to 3 sessions for the matrix and the 11 items, plus fixes (unknown until run). **Part 1 (the matrix) built and run 2026-11-12, stopped at the batched decision** ("R3 part 1 result") |
| **R4** | **Repository and validation hygiene.** `.gitattributes` LF for `R/*.h.R` and `jamovi/*.yaml`, with `git add --renormalize` showing no blob change (O3). Do-files 19 to 22: the ado-folder variable (O4), version checks for gologit2 and oparallel (O5), and 21b's `ebrant` removed (C3); the `%USERPROFILE%` paths (O6) were done on 2026-11-12 (Section 3.1). Then 19, 21, 21a, 21b and 22 are rerun into a scratch folder and compared as ORDINAL Section 4 says ("Rerunning the pipeline", L567): byte identity, or equality in value where Stata's `.dta` padding differs; no reference changes. So is 28, whose `adodir` line also changed (MULTINOMIAL Section 4). Each log's new `local adodir` command line is an expected difference (Section 3.1). R0-D15's exploration scripts move into the repository here. | `.gitattributes`, `validation/*.do` | Covered by R7 | 1 to 2 sessions; Stata about 10 min |
| **R5** | **The runner (C2).** Find what `monitor.csv`'s `foreground` records (the helper's `GetForegroundWindow` and the process lookup), fix it, and check it on one item file in each series (CLAUDE.md, "Targeted development runs"). **Done 2026-11-13 as documentation only, the owner's choice:** the column was right, and the runner is unchanged (Section 6, "R5 result"). | `uitest/lib/` | Covered by R7 | 1 session, 1 to 2 h |
| **R6** | **Release step 1 for 1.0.0:** version 1.0.0 in DESCRIPTION and `0000.yaml`, the date, `prepare()`; NEWS 1.0.0; the README's version-specific text; the README's references checked (Section 1.12, moved from R1). Each analysis keeps the version its own rule gives (CLAUDE.md, "YAML"), unless R3 changed it. **The gate's time, estimated before the gate** from every script's recorded run time (R0-D7 as changed), with the rerun order and the folders. Push `dev-1.0` for the gate. | Metadata, Markdown | Leads to R7 | 1 to 2 sessions **Done 2026-11-13** (Section 6, "R6 result"): about 27 h. |
| **R7** | **The gate** (CLAUDE.md, "Releasing a version", step 2), from a fresh clone of the pushed commit: the validation library; **every pipeline rerun**, every numbered validation script and do-file, compared with the committed files (R0-D7 as changed); `test_local()` pinned; the full UI suite in 2.7.41 and 28.14. | None | **The gate** | R6's estimate. The UI suite and tests took 6.2 h at P6b; the pipelines add their recorded run times, including scripts 54 and 55, which took hours each Order and resumption rule: Section 4, "The 1.0.0 gate's order". **Done 2026-11-14:** passed, after the owner accepted one Monte Carlo statistics file as equal in value; 22.2 h (Section 6, "R7 result"). |
| **R8** | **Release step 3:** documentation-only findings, the gate recorded here, fast-forward `main`, tag `release-1.0.0`, install `main`'s build, push on the owner's word. **Added by the owner:** the 16 regenerated Monte Carlo outputs of the R3 class committed, the R3 class restated (CONVENTIONS 7), and the README's three citation wordings from R6. **Done 2026-11-14** (Section 6, "R8 result"). | Markdown, 16 files in `validation/output/` | — | 1 session |
| **R9** | **Public and the library,** each step with the owner's approval (Section 3.1, decided 2026-11-12).<br>• **The new public repository:** created from the release-1.0 tree as a single initial commit, authored with the owner's GitHub no-reply address. This private repository keeps its history and stays private.<br>• **Before the public repository is created:** the full scan of it (every blob, message, identity and tag) and CONVENTIONS 7's scan.<br>• **The names (decided 2026-11-12, Section 3.1):** with the owner's approval, this repository is renamed `raidermetrics-dev` first; the public one is `DJLacombeTTU/raidermetrics`; this clone's `origin` is set to the renamed repository. DESCRIPTION and the README stay as they are. *The no-reply address* is still to be supplied by the owner.<br>• **Then:** the GitHub settings and Release on the public repository (R0-D11); README edits that need the public URL.<br>• **Before the submission:** no platform check of ours. The macOS install check was replaced at R8 by the library's own multi-platform builds (the owner, Section 4.1). The owner is considering a short beta test with students before the submission (R8; not yet decided). Then the submission form: repository URL, and comments with O2's `minApp` question and the testing done. The review takes "1-2 weeks"; its fixes are 1.0.x releases through the same gate rules. | Markdown; later 1.0.x | Each code fix: a gate | 1 to 2 sessions, then the review |
| **R10** | **After acceptance:** the README's library paragraph (L253), the candidate reports the owner chooses to send (R0-D12), and PILOT's Phase 8 debrief (P4). | Markdown | No | 1 session |

**Total before the gate:** about 10 to 14 sessions, then the gate (R6's estimate, unattended), then release. R9 waits on R8 and on the owner's approval of each of its steps. Section 3.1 is decided, and TTU's confirmation has been received.

**Why one gate.** R1 to R6 touch tests, the README, do-files and the runner, but not the estimators, unless R3 finds a fault. A gate per phase would cost about 7 h each for the same evidence. The order puts the runner changes (R3 part 2's actions and checks) before the gate, so the gate exercises them. R5 turned out to need no runner change.

**What R7 reruns** (R0-D7 as changed by the owner, 2026-11-12): **every pipeline**, that is, every numbered validation script and do-file from `00` to `73`, from the fresh clone, in each specification's rerun order, into a scratch folder named by `RAIDERMETRICS_REF_DIR`. Each output is compared with the committed file, as each specification's "Rerunning the pipeline" subsection says: byte identity where the output is deterministic, and equality in value where a file records its time or Stata's padding. The classes are written down in CONVENTIONS 7 ("Rerun comparisons", since R8). The printed run times of do-files 30 and 31, not only 28's, are among the expected log differences, as MULTINOMIAL Section 4 lists them. The list in "R4 result" names only 28's, because R4 reran only 28 of the three (the R7 gate's finding D2). Before the gate:
- R4's do-file changes are rerun in a scratch folder first, as release step 1 did at 0.11.0;
- R6 adds up the scripts' recorded run times into the gate's estimate.

**The 1.0.0 gate's order** (the owner, 2026-11-13). The parts are independent, and the UI suite is the part that has failed gates before, so it runs early:
1. **Setup:**
   - the clone and its hash check;
   - `hold_awake.ps1`, started before the switch to the console;
   - the clone's `.Rprofile`;
   - `npm ci`;
   - the new validation library.
2. **`test_local()`,** pinned.
3. **The UI block:**
   - snapshot `%APPDATA%\jamovi`;
   - the 2.7.41 build and full suite;
   - the 28.14 build and full suite;
   - reinstall 2.7.41;
   - restore the snapshot and confirm it is identical.

   The owner runs `tscon` after `hold_awake` is running and before the UI block. The computer stays untouched until the UI block reports done; after that, light use is fine while the scripts run, but nothing heavy.
4. **Every pipeline,** in each specification's rerun order, with the comparisons and the serial-number scan.

**The resumption rule** (the owner, 2026-11-13; for the 1.0.0 gate):
- **A failure stops the gate,** which reports it.
- **A fix that touches only `uitest/` or documentation** requires rerunning only the affected part: the UI block for `uitest/`, and nothing for documentation.
- **A fix that touches `R/`, `validation/`, `tests/` or `jamovi/`** restarts the gate from a fresh clone of the new commit.

It is narrower than CLAUDE.md's general rule ("Releasing a version", step 3: any fix after the gate other than documentation needs the gate again), which is unchanged.

### 4.1 Settled by the owner for R3 and R9 (2026-11-12)

**R3, the matrix run without jamovi.** For all 11 analyses, each case gives the analysis's proper message (a rejection or a Notice) or a correct result, and never an unhandled R error:

1. 0 rows;
2. 1 row;
3. all rows filtered out;
4. the outcome all missing;
5. a covariate all missing;
6. the outcome constant;
7. a covariate constant;
8. perfectly collinear covariates;
9. a factor with one level;
10. a factor with many levels (50 or more);
11. more parameters than rows;
12. extreme magnitudes (1e8 and 1e-8);
13. text in a numeric role;
14. weights all zero, negative or missing (where weights apply);
15. variable names with spaces, punctuation, non-English letters, 60 or more characters, R keywords (`if`, `TRUE`, `NA`), and names equal to other variables' names.

R3's report gives the full matrix, analysis by case, with the outcome of each.

**R3, the click-through items.** One item per analysis, for edits made in jamovi while the analysis is open: a variable in use deleted, a variable in use renamed, rows added, and a filter toggled. They are checked in both series.

**R3, the fixes.** Any case that crashes or gives a wrong result is fixed in R3. A fix that changes behavior stops for the owner's decision, as planned.

**R9.** The macOS install check moves before the submission. A Linux or jamovi cloud check is added if one is available. **Replaced at R8 (the owner, 2026-11-14):** there is no macOS install check, and the owner will not build for macOS. The jamovi project builds every listed module for macOS, Windows and Linux from its GitHub repository (dev.jamovi.org, "Distributing Modules"). The module is pure R (`usesNative: false`, no compiled code), the case those builds handle with nothing platform-specific.

---

## 5. Decisions for the owner

### Settled by the owner (R0 approval, 2026-11-12)

- **R0-D1, already settled.** TTU's Office of Research Commercialization replied that software developed purely for teaching is not owned by TTU (the Regents' Rules on pedagogical works), and that the owner may release it as open source. The e-mail stays in the owner's records, not the repository. R9 does not wait on it. The copyright holder is Donald Lacombe, and the README's License section and DESCRIPTION's `cph` follow that, as of R1.
- **R0-D7, changed.** The 1.0.0 gate reruns every pipeline, all numbered validation scripts and do-files, from a fresh clone, compared with the committed files: not only the changed ones. R6 estimates the gate's total time from the scripts' recorded run times before the gate (Section 4).
- **R0-D13, changed.** The macOS install check moves before the submission (R9), and a Linux or jamovi cloud check is added if one is available (Section 4.1). **Changed again at R8 (the owner, 2026-11-14):** the check is dropped in favor of the jamovi library's multi-platform builds of listed modules, option (b) of the table below (Section 4.1).
- **Privacy, added.** The two commits with a personal address and the 53 files with the Windows user name are listed, and nothing else personal in any revision is confirmed (Section 3.1). **Decided 2026-11-12:** a fresh public repository from a cleaned snapshot; this one stays private with its history (Section 3.1).
- **R3's scope, added** (Section 4.1): the matrix of 15 cases for all 11 analyses, one click-through item per analysis for edits made in jamovi, and the fixes.
- **Every other decision as recommended:** R0-D2 to R0-D6, R0-D8 to R0-D12, and R0-D14 to R0-D16.

The table below is the R0 proposal as written. The recommendations for R0-D1, R0-D7 and R0-D13 are superseded by the list above.

| ID | Question | Options | Recommendation |
|---|---|---|---|
| **R0-D1** | TTU's confirmation (P2) and the copyright holder | (a) the owner obtains ORC's written confirmation before the repository goes public, and the copyright line follows it; (b) release 1.0.0 privately and go public later | **(a), started now,** since it gates R9 and nothing else. 1.0.0 (R1 to R8) does not wait for it. The README's License section and DESCRIPTION's `cph` are filled in R9 from ORC's answer. |
| **R0-D2** | Form of the Linear Regression R equivalent | (a) a README block run by a test, as the seven later blocks are; (b) PILOT Section 9's `rEquivalent` option shown in jamovi | **(a).** It keeps one form across the module, adds no jamovi option, and needs no new UI items. PILOT Section 9 is revised to match. |
| **R0-D3** | Ordered Regression's block and the generalized model | (a) the proportional-odds model with `clm`, plus the generalized model fitted with `clm(nominal = )` and its variances by hand (`estfun()` refuses that fit, ORDINAL L227); (b) the proportional-odds model only, the spec recording why the generalized model has none | **(a) if R2c shows it works in one session; otherwise (b),** recorded as CONVENTIONS 6.4 asks. |
| **R0-D4** | The multinomial logit's block | (a) `nnet::multinom` polished to the maximum, with `sandwich`; (b) none, with the reason recorded | **(a).** MULTINOMIAL's references already use this route. |
| **R0-D5** | Scope of R3's edge-case audit | (a) headless, every analysis (above); (b) also one UI item per analysis on a data set with unusual names | **(a).** The jamovi layer passes names through unchanged (plain estimators build their own design matrices, CLAUDE.md), and ols's UI item already covers the client side. |
| **R0-D6** | R4's do-file and `.gitattributes` hygiene | (a) all of O3 to O6 and C3 in 1.0.0; (b) only C3 and O3; (c) none | **(a).** A public repository is read on other machines, and these were deferred to "the release's other repository changes"; one rerun of 19 to 22 covers them all. |
| **R0-D7** | The gate's rerun scope | (a) as in Section 4: the changed pipelines, and the package-loading Monte Carlo scripts only if `R/` changed; (b) every validation script from 01 to 73 once, for 1.0.0 | **(a).** (b) takes most of a day more; scripts 54 and 55 alone ran for hours each (CLAUDE.md), and every pipeline was reproduced at its own release. |
| **R0-D8** | The README for the public | (a) keep its content, CONVENTIONS 6 placing the tables and blocks there, and add a table of contents and a "For developers" section; (b) move the R equivalent blocks and Stata and R tables to separate Markdown files | **(a).** (b) changes a convention (CONVENTIONS 2.4, a decision for Section 9) and the tests that read the README's blocks. |
| **R0-D9** | Metadata | (a) DESCRIPTION's `Title` "Applied Econometrics for jamovi", matching `0000.yaml`; (b) `URL` and `BugReports` pointing at the GitHub repository; (c) a `cph` role per R0-D1; (d) no translation catalog for 1.0.0 | **All four.** The description's "for PhD courses at Texas Tech University" can stay: it says who it is for. |
| **R0-D10** | The UI suite's unexplained events (Section 1.10) | (a) record them as closed, mitigated, in one paragraph; (b) investigate before 1.0.0 | **(a).** None has recurred since its mitigation, through five gates. |
| **R0-D11** | GitHub Releases and branches | (a) a GitHub Release for `release-1.0.0` with the Windows `.jmo` files for 2.7.41 and 28.14, until the library lists the module; (b) no Releases, with the README's side-load text pointing to the library or a build from source. Separately: delete the merged branches on `origin` (tags kept), or keep them | **(a), and delete the merged branches.** The README already promises a Releases page. A `.jmo` is specific to its OS and series (tuts0111), so each asset is labeled. Deleting a branch rewrites no history. |
| **R0-D12** | Which candidate reports to send, and when | See the table below | **Send** S1, S2 and S3 together to StataCorp; send R1 and R2 after rerunning them on the current CRAN release; mention J1 in the submission comments only; hold the rest. **All after the repository is public,** so that each report can link its do-file or script. The owner sends them; nobody is contacted before. |
| **R0-D13** | macOS, from PILOT's acceptance condition | (a) keep it: after the library lists the module, the owner (or a colleague) installs it on a Mac and runs one analysis; (b) drop it, citing `usesNative: false` and the library's own builds | **(a),** a 10-minute check that closes the pilot's condition as written. |
| **R0-D14** | New features in 1.0.0 | (a) none: 1.0.0 is the stabilization release, and every "after 1.0" item in Section 1 stays recorded in its spec and in the README's "Out of scope"; (b) add a small one, such as N4's Pr(y = k) SEs, which the estimator already computes | **(a).** Any feature needs its own phases (CLAUDE.md, "Phase template"); it can be 1.1.0. |
| **R0-D15** | Records left open | (a) close P5 (the course dataset, never used: hard rule 4 keeps `data-private/` ready if ever wanted) and the record gaps (L4, M4, M5), as recorded, not re-done; (b) move M0's evidence scripts and the probitparam and dbg293 reproductions into `validation/exploration/` in R4 | **(a) and (b).** (b) keeps the evidence behind S1 and S2 with the repository, as FRACTIONAL did. Each file is scanned (CONVENTIONS 7) before it is committed. |
| **R0-D16** | The debrief (P4) | (a) do it in R10 as PILOT's Phase 8 asks: where each skill helped or misled, and what CLAUDE.md should keep; (b) drop it | **(a).** |

**The candidate reports (R0-D12):**

| ID | To | Subject | Evidence | Recommendation |
|---|---|---|---|---|
| S1 | StataCorp | `nbreg` misses identified maxima, reports a log likelihood above the maximum near y ≈ 1e9, and ends r(430) at the maximum; `zinb` stops on a ridge with an inflation offset and reports convergence at an interior point | COUNT L517 to L529; do-files 45 and 46, `z0_stata_zi.do`; `dbg293.do` (outside the repository) | **Send,** in one report with S2 and S3 |
| S2 | StataCorp | `mprobit, probitparam` SEs are $2^{-1/4}$, not $2^{-1/2}$, times the default's | MULTINOMIAL L65; `validation/exploration/probitparam_example.do` (since R4) and a draft outside the repository | **Send** |
| S3 | StataCorp | `margins, atmeans` after `tobit` and `intreg` with variable limits uses row 1's limits, silently | TOBIT L2335 to L2347; `t0_stata_tobit.do`, case `t_var` | **Send** |
| S4 | StataCorp | `fracreg` stops short of the maximum without a message (FD3) | FRACTIONAL L51 | Hold: it is recorded as known behavior, and no reproduction was prepared as a report |
| R1 | survival's maintainer | `residuals.survreg(type = "dfbeta")` wrong for interval-censored rows, so `robust` and `cluster()` are wrong | TOBIT L2349 to L2359; `i0_r_intreg.R` | **Send,** after rerunning on the current CRAN release (3.8-6 was checked; 3.8-12 was not run) |
| R2 | plm's maintainers | `phtest.panelmodel()`'s `abs()` and df; `phtest.formula(method = "aux")` choosing coefficients by position | PANEL Section 10; `p0_r_panel.R` | **Send,** after rerunning on the current CRAN release (2.6-7 was checked) |
| J1 | jamovi | An option change lost to a race between revisions | PANEL Section 10; one trace, 492 trials without a reproduction | **Mention in the submission comments,** with the trace offered; not a formal report on one unreproduced trace |
| J2 | jamovi | jamovi's data grid throws, in 2.7.41 and in 28.14, when a row filter is added while the grid is scrolled sideways: `TypeError: Cannot set properties of undefined (setting '0')` in `setCells`, then `Cannot read properties of undefined (reading 'push')` in `reshape`. The first on and off still work; from the second "on" the status bar counts the filtered rows but the analysis keeps every row, the switch stops responding, and jamovi does not quit cleanly. With the grid at its top left there is no error | R3 part 2 (Section 6): probes p10 and p11 (2.7.41), p16 (28.14) | Not filed (the owner, R3 part 2). The UI suite's runner scrolls the grid to its top left before adding a filter |
| X1 | SPost13's authors | `brant` wrong when a predictor is omitted; ignores `vce(cluster)` | ORDINAL L92 to L97, L555 | Optional; hold unless the owner wants it |
| X2 | others (Section 1.13) | gologit2, `oparallel`, `sandwich`, `marginaleffects`, `brant::brant`, `polr`, jamovi's compiler and client | as listed | Hold |
| X3 | marginaleffects' maintainers | On an `ordinal::clm(nominal = ~ x2)` fit, `marginaleffects::avg_slopes()` silently leaves out x2, the nominal-effects variable, with no message. `avg_predictions()` ran and matched the analysis within $8.6 \times 10^{-10}$. Added at the owner's request (R2c, 2026-11-12) | A minimal example in the R2c report: marginaleffects 1.0.0, ordinal 2026.7-26, R 4.5.3, the bundled `sim_ordinal` | Not filed; the owner decides (R0-D12) |
| X4 | brant's maintainer | `brant::brant()` fills the lower off-diagonal blocks of the slopes' covariance without transposing them, which changes the omnibus statistic (11.172 against 11.164 with converged logits on `sim_ordinal`). It also fits its binary logits at `glm()`'s default tolerance. Found in R2c (2026-11-12) | brant 0.3-0; the R2c report and ORDINAL_SPEC (OD1 note) | Not filed; the owner decides (R0-D12) |
| X5 | ordinal's maintainer | `predict.clm()` with `type = "prob"` stops with "non-conformable arguments" when the new data hold the outcome and the outcome's values there do not cover every category, although the factor keeps all its levels. It happens on proportional odds and nominal fits alike; with every category present, or without the outcome column, it runs and gives the same probabilities. The R2c report first put the cause in a factor set to one level; the check after R2c (2026-11-12) found f1's levels kept and the data's first five rows, unchanged, failing the same way | A minimal example in the R2d report: ordinal 2026.7-26, R 4.5.3, the bundled `sim_ordinal` | Not filed; the owner decides (R0-D12) |
| X6 | sandwich's maintainers (and nnet's) | `sandwich()` and `vcovCL()` on a weighted `nnet::multinom()` fit use unweighted scores, with no message: `estfun.multinom()` reads the weights from `model.frame(fit)`, and nnet's `model.frame.multinom()` rebuilds the frame without them unless the fit was made with `model = TRUE`. On the bundled data the robust SEs are 0.35 to 0.48 of the correct ones. The fit stores its weights (`fit$weights`), which `estfun()` could read. Found in R2d (2026-11-12) | A minimal example in the R2d report: nnet 7.3-20, sandwich 3.1-3, R 4.5.3, the bundled `sim_multinomial` | Not filed; the owner decides (R0-D12) |
| X7 | nnet's maintainer | `vcov.multinom()` inverts the Hessian with a generalized inverse (tolerance $\sqrt{\varepsilon}$), so on a separated fit the direction that cannot be estimated is dropped and its coefficients get SEs near zero ($2.4 \times 10^{-10}$ and below; `solve()` gives 3,378 to 14,940), with convergence code 0 and no warning. A user reads a coefficient of 23.4 with a tiny SE as highly significant. Found in R2d (2026-11-12) | A minimal example in the R2d report: nnet 7.3-20, R 4.5.3, the bundled `sim_multinomial` with every High income row set to Bus | Not filed; the owner decides (R0-D12) |

**Stata's reports and CONVENTIONS 7.** StataCorp's technical support asks for the license serial number. The owner adds it to the message, and it never enters a file of this project.

---

## 6. Phase results

### R1 result (the documentation pass, 2026-11-12)

**Status: done.** It is documentation and metadata only, covered by R7's gate. The commit is on `dev-1.0` and not pushed.

**What changed:**
- **CLAUDE.md:**
  - a pointer to this plan in "What this project is", and another at the head of "Before 1.0.0";
  - the stale "to be confirmed in the Phase 5 click-through" line rewritten: the module depends on none of the three jamovi 28.x behaviors, and it says how (L103, Section 1.1);
  - the screenshot timeout closed as mitigated, not explained, with the suite's other unexplained events (R0-D10; Section 1.10).
- **`.Rbuildignore`:** `^RELEASE_1_0_PLAN\.md$`.
- **DESCRIPTION** (R0-D9, R0-D1 as settled):
  - `Title: Applied Econometrics for jamovi`, matching `0000.yaml`'s title;
  - `role = c("aut", "cre", "cph")`;
  - `URL` and `BugReports` pointing at the GitHub repository and its issues.
- **README:**
  - **Contents:** a table of contents.
  - **Installation:** the side-load step no longer points to a Releases page; it says to obtain the `.jmo` from the instructor or build it from source, and that a `.jmo` works only on the system and jamovi series it was built for. The library paragraph and its OWNER DECISION comment stay until R10.
  - **For developers:** a new section on what each folder holds, what ships in a `.jmo`, the specifications and this plan, and what `CLAUDE.md` is.
  - **License:** "Copyright (C) 2026 Donald Lacombe" and the GPL notice, replacing the OWNER DECISION placeholder.
  - **Contact:** the issue tracker beside the e-mail. The issue links work for others once the repository is public (R9).
- **Specifications:**
  - **PILOT:** the status line; P5's course dataset closed; Phases 7 and 8 moved to R9 and R10; prerequisite (a) recorded as received; P8's `enable:` question closed with PANEL_SPEC's P1-D4 finding.
  - **LOGIT:** L7's row (released with 0.4.0; the submission moved to R9).
  - **ORDINAL:** the status line and O7's row (0.4.0 released 2026-10-30).
  - **MULTINOMIAL:** the status line (M4 to M7); the superseded passages marked (`categories_alphabetical` at L41, L197 and L550, the draft wordings at L527 and L541, the shared-code guard at L745); design A's unreported power recorded (R0-D15); M7's row.
  - **FRACTIONAL:** the status line (F7 and the gate); F7's row; L730's "never pushed" corrected (`release-0.6.0` is on GitHub at `7c7df03`).
  - **COUNT:** N8's four stale passages (L318's version, Section 7's heading, L975, the Z2 row).
- **This file:** the owner's R0 decisions and additions (Sections 3.1, 4, 4.1 and 5), and this result.

**Not done in R1, and where each went:**
- **The README's references checked against their publications (Section 1.12):** not in the owner's R1 list, so it moved to R6.
- **`%USERPROFILE%`-style paths in the documents (O6, documents part):** they waited on the owner's decision on Section 3.1. They were done the same day, together with the do-files' paths ("Privacy cleaning result", below).

**The diff** (`git diff --stat 460461c`, before the commit):

| File | Lines changed |
|---|---|
| `.Rbuildignore` | 1 |
| `CLAUDE.md` | 13 |
| `COUNT_SPEC.md` | 8 |
| `DESCRIPTION` | 6 |
| `FRACTIONAL_SPEC.md` | 6 |
| `LOGIT_SPEC.md` | 2 |
| `MULTINOMIAL_SPEC.md` | 18 |
| `ORDINAL_SPEC.md` | 4 |
| `PILOT_SPEC.md` | 12 |
| `README.md` | 52 |
| `RELEASE_1_0_PLAN.md` | this file |

- No path under `R/`, `jamovi/`, `tests/`, `uitest/`, `validation/`, `data/` or `inst/` changed, nor `NAMESPACE`.
- The only files that are not Markdown are `.Rbuildignore` (one line) and DESCRIPTION (four metadata fields: Title, the `cph` role, `URL` and `BugReports`).
- The version stays 0.11.0.
- `git diff --check` found no whitespace errors.

**The checks:**
- **DESCRIPTION:** `read.dcf()` reads it; its `Authors@R` evaluates to "Donald Lacombe <donald.lacombe@ttu.edu> [aut, cre, cph]"; and `tools:::.check_package_description()` reports no problem (R 4.5.3, jmvcore 2.7.35).
- **The targeted tests,** pinned (High, 65535): every test that reads the README's code blocks or the hashed files, plus the ASCII guard. That is `test-fracreg-r-equivalent.R`, `test-countreg-r-equivalent.R`, `test-countreg-zi-r-equivalent.R`, `test-limreg-r-equivalent.R`, `test-limreg-interval-r-equivalent.R`, `test-panelreg-r-equivalent.R`, `test-reference-hashes.R`, `test-bundled-data-hashes.R` and `test-ascii.R`.
  - Result: **16 tests, 3,236 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty.
  - The README's new sections do not disturb the blocks' markers.
  - DESCRIPTION's new fields load (`load_all()` reads it for every test).
- **CONVENTIONS 7's scan,** over all 227 revisions and the working tree with R1's edits; its banner values came from a one-line Stata batch run outside the repository, whose log was deleted at once:
  - the serial number and both banner lines: 0 everywhere;
  - the licensee's name: only where the author is named (CLAUDE.md, `0000.yaml`, PILOT, README, and now this file) and in the commit identities;
  - the organization: only in DESCRIPTION, `0000.yaml`, README and this file.
- **The privacy scan** of Section 3.1: run once over every blob, 83.6 s.
- **Not built.** Nothing that changes the `.jmo` changed except DESCRIPTION's fields and the README, which ships only in 28.14's build. The gate (R7) builds and lists both series' `.jmo` files (hard rules 2 and 7).
- `inst/` on this machine holds an empty, untracked `i18n` folder. It is not in Git and not in any `.jmo` listing, so there is still no translation catalog.

### Privacy cleaning result (Section 3.1's decision, 2026-11-12)

**Status: done and committed on `dev-1.0`, on `b0abde7`,** at the owner's word (2026-11-12), with Section 3.1's R9 decisions. Nothing is pushed.

**The change:** 54 files.
- The 53 files of Section 3.1: 148 insertions and 147 deletions. The one extra line is CLAUDE.md's new note on `%USERPROFILE%`.
- This file.

By kind:
- **29 Stata logs:** 107 lines changed. Each new line equals its old line with the home path replaced, checked line by line: 0 mismatches. No log's line count changed.
- **6 do-files:** each has 1 comment line and its `local adodir` line changed.
- **12 exploration scripts:** 1 comment line each.
- **6 documents:** CLAUDE.md, COUNT, ORDINAL (also the personal address, at L745), PANEL, TOBIT and `uitest/README.md`.

No path under `R/`, `jamovi/`, `tests/`, `data/` or `inst/` changed, nor `NAMESPACE`, DESCRIPTION or the runner. `git diff --check` found no whitespace errors.

**The hashes:** none of the 53 files is in `validation/reference/SHA256SUMS` or `validation/bundled_data_SHA256SUMS`, and no test hashes `validation/output/` or a do-file, so no hash changed. The hash tests were rerun anyway, pinned: `test-reference-hashes.R`, `test-bundled-data-hashes.R` and `test-ascii.R`, **6 tests, 22 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty.

**The do-files' new line in Stata** (Section 3.1): it gives exactly the old `adodir`, and the four commands are found there.

**The working-tree scan** after every edit, the plan's included: 831 files and 246.6 MB, the result in the table below. The `privacy_scan.py` working-tree mode is kept outside the repository.

| Search | Hits | Where, and what |
|---|---|---|
| The Windows user name | **0** | |
| The personal address (its local part, and its mail provider's name) | **0** | |
| Home paths (`C:\Users\<name>`, `/home/<name>`, `/Users/<name>`) | **0** | Only the generic `C:\\Users\\...` in the protect-reference hook's comment, and the same text in this file's list of searches |
| This computer's name | **0** | |
| Phone, R-number, SSN, token or key, secret assignment | **0** | |
| E-mail addresses | the author's `ttu.edu` address (DESCRIPTION, `0000.yaml`, README, PILOT, ORDINAL); `contact@jamovi.org`; `rwilliam@nd.edu` | `rwilliam@nd.edu` is gologit2's author's published address, printed by gologit2 in four ordinal Stata logs. The trailers' no-reply addresses appear only in this file's text |
| Street address, OneDrive | this file only | The scan's own list of search terms, in Section 3.1 |
| The Windows domain | "TTU" or "ttu" | The institution and the e-mail domain. Three random bytes inside one compressed `.rds` |
| IPv4-shaped strings | version numbers only | `2.7.41.0`, `28.14.0.0`, `1.18.6.1` |

### R2a result (Linear Regression's R equivalent, 2026-11-12)

**Status: done.** It needed no decision: R0-D2 settled the form, and sandwich and lmtest were already pinned in the validation library. Covered by R7. No file under `R/`, `jamovi/`, `validation/`, `data/` or `uitest/` changed.

**What changed:**
- **README:**
  - a new section, "Linear regression in R", in "Using the syntax in R" before the fractional block. It holds the introduction and the block, between `<!-- r-equivalent-ols:begin -->` and `<!-- r-equivalent-ols:end -->`;
  - the table of contents;
  - the validation summary's list of the R code the tests run.
- **`tests/testthat/test-ols-r-equivalent.R`** (new). It runs the block exactly as printed in 13 cases against `raidermetrics::ols()` (PILOT_SPEC Section 9).
- **PILOT_SPEC Section 9:** rewritten as the as-built record, with the first (jamovi option) design summarized as superseded.
- **CLAUDE.md:** "Before 1.0.0" now lists Linear Regression's block; three analyses remain (R2b to R2d).

**How it was built:**
1. **The prototype.** The block was written outside the repository and run in R 4.5.3 against `raidermetrics::ols()` (`pkgload::load_all()`). Every value agreed in all 12 cases first tried (all but the three-cluster case), largest relative difference $7.4 \times 10^{-13}$.
2. **The test's first run found one fault in the block,** in its three-cluster case. With a clustered variance not of full rank, the block gave the $F$ test's numerator degrees of freedom as the number of slopes (4). The module reports rank$(V) - 1$ (1), as Stata does (`R/ols_vcov.R`). The block now does the same, and its comment says so. The module was right, so nothing in it changed.
3. **The rerun,** pinned (High, 65535), of `test-ols-r-equivalent.R` with the ASCII guard: **4 tests, 246 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty. The block in the README is byte-identical to the file the test passed on.

**Left for R6:** the README's test counts (1,178 tests, 68,253 expectations) are now low. R6 updates them with the full suite's run, as release step 1 always does.

### R2b result (Binary Regression's R equivalent, 2026-11-12)

**Status: done.** The owner approved the design (stated and stopped for, 2026-11-12) with three changes:
- weighted fits with the quasibinomial family, with a check that sandwich still matches;
- the fallback to base R allowed for marginaleffects without a stop;
- the separation cases asserting the analysis's behavior and `glm()`'s warning, not `glm()`'s coefficients.

Covered by R7. No file under `R/`, `jamovi/`, `validation/`, `data/` or `uitest/` changed.

**What changed:**
- **README:** "Binary regression in R" (after the linear block), with its introduction stating the separation difference; the contents list; the validation summary's list.
- **`tests/testthat/test-binreg-r-equivalent.R`** (new).
- **LOGIT_SPEC:** exception 2, and Section 3's "R equivalent" rewritten as built.
- **CLAUDE.md:** "Before 1.0.0".

**The routes taken:**
- **Weighted fits: quasibinomial.** The weighted logit cases show sandwich's robust and clustered variances of the quasibinomial fit matching the analysis within the rule:
  - robust and clustered;
  - with zero, negative and missing weights;
  - for both links (probit's variance is by hand in any case).

  So binomial with a targeted warning handler was not needed.
- **marginaleffects:** `avg_slopes()` and `avg_predictions()` met the rule in every case, weighted included. No table fell back to base R.

**The test's first run:** 1,584 of 1,588 expectations passed. The 4 failures were one value, `x2`'s clustered SE in the logit with three clusters, which is tiny ($z \approx -188$). It was off by $1.06 \times 10^{-6}$ relative, propagated to its $z$ and its odds ratio's SE and $z$.
- **The cause:** `glm()`'s estimates stop at about $10^{-7}$ precision, because its criterion is the deviance's change.
- **The fix,** within the approved design ("`glm()` at the analysis's precision"): one refit from `glm()`'s own estimates, `update(fit, start = coef(fit))`, as the README's "Relation to R defaults" already advises for logit.

**The final run,** pinned (High, 65535), with the ASCII guard:
- **5 tests, 1,588 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty; 10.2 s.
- The block raised no warning in any normal case.
- In the separation cases `glm()` raised "fitted probabilities numerically 0 or 1 occurred", as asserted.

**The owner's follow-up (with R2c, 2026-11-12): one `glm()` call instead of the refit?**
- **The check:** the R2b test was run with the README's refit line removed, leaving the single call `glm.control(epsilon = 1e-14, maxit = 100)`; README.md was then restored from Git.
- **The result:** 1,581 expectations, the same 4 failed (`x2`'s clustered SE with 3 clusters, $1.06 \times 10^{-6}$ relative), 0 warnings.
- **So the refit stays.** Its comment now says why: alone, that fit left `x2`'s clustered SE 1.06e-6 from the analysis's.

### R2c result (Ordered Regression's R equivalent, 2026-11-12)

**Status: done.** The owner approved the design with seven changes:
1. `df = Inf` written in `coeftest()`;
2. every variance argument written out with its reason;
3. one complete-cases step before every fit and margin, with weighted margins through `wts`;
4. the cause of `brant::brant()`'s difference;
5. block 3 independent of `R/`;
6. a minimal example of the marginaleffects problem, a README warning and a candidate report;
7. a test of the text outcome.

Covered by R7. No file under `R/`, `jamovi/`, `validation/`, `data/` or `uitest/` changed.

**What changed:**
- **README:**
  - "Ordered regression in R" (after the binary section), three blocks between `<!-- r-equivalent-ordreg:begin -->` and `<!-- r-equivalent-ordreg:end -->`;
  - the contents list and the validation summary;
  - in "Relation to R defaults", the nominal-effects row now carries a warning, and the `brant::brant` row its two causes;
  - the R2b block's refit comment.
- **`tests/testthat/test-ordreg-r-equivalent.R`** (new).
- **ORDINAL_SPEC:** exception 2 as built, and the cause of `brant::brant`'s difference (OD1 note).
- **CLAUDE.md "Before 1.0.0".**
- **This file:** X3 and X4 among the candidate reports (Section 5); X5 added after R2c's check (below, R2d).

**The Brant question (change 4):**
- **Not precision of the ordered fit.** `brant::brant()` gives 11.1742 (omnibus) both on `polr()`'s default fit and on one refitted within $2.9 \times 10^{-13}$ of `clm()`'s.
- **Its source** fits the binary logits with `glm()` at the default tolerance.
  - With that call tightened (`epsilon = 1e-14`), its per-term statistics match the analysis within $10^{-7}$, but the omnibus is still 11.1725, against 11.1641.
  - An independent computation of Brant's formula, with converged logits, gives 11.1640836799, the analysis's to $1.4 \times 10^{-13}$; $D\hat VD'$ has a condition number of 233.
  - With its lower off-diagonal covariance blocks copied instead of transposed, it gives 11.1724844, `brant::brant()`'s value. So `brant::brant()` (line 70 of its source) has a missing transpose, which leaves each term's test unchanged and changes only the omnibus.
- **The analysis's Brant test matches its Stata reference** (SPost13's `brant`): `test-ordreg-parity-stata.R` gave 16 tests, 1,186 expectations, 0 failed.
- **So the block keeps its own Brant code,** and ORDINAL_SPEC and the README say so.

**Block 3 (R0-D3):** it worked within the session, so **(a): kept.**

**Independence of block 3 (change 5):**
- A parse of the three blocks: 330 lines, 0 mentions of `raidermetrics`, 0 names used that the package defines (exported or internal), and no block function named like a package function.
- The scores, sandwich, constraint test and margins were written from Section 1 of ORDINAL_SPEC (the unified form); nothing in `R/` was opened to write them.

**Two fixes during the build, both to the blocks or the test, none to the analysis:**
1. **The analysis shows the Brant test whenever the link is logit and the SEs model-based, unweighted, also with Vary filled.** The statistic uses only the binary logits, so the block's Brant code moved to the setup block, as a function each model block calls after its own fit.
   - The first attempt ran it before `clm()`, so the separation case's Brant code failed before `clm()` could warn.
2. **The test's call** passes the outcome's name through `do.call()`: the analysis function reads a bare symbol as a variable name.

**The final run,** pinned (High, 65535), of `test-ordreg-r-equivalent.R`, `test-binreg-r-equivalent.R` and the ASCII guard:
- **8 tests, 4,745 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty; 196.7 s;
- by file: ordered 3,157 (proportional odds 2,168, generalized 981, the known difference 8), binary 1,581, ASCII 7.

### R2d result (the multinomial logit's R equivalent, 2026-11-12)

**Status: done; R2 is complete.** The owner approved the design with five changes:
1. the tests for combining outcomes reproduce what the analysis shows: LR from the merged-outcome factorization with Model-based SEs, unweighted, and otherwise the Wald test of the slope contrasts (with the base, of the other outcome's slopes), for every pair;
2. a README warning on `multinom()`'s silence under separation, saying how to spot it;
3. a Newton step, if needed, written from MULTINOMIAL_SPEC's formulas;
4. the base set with `relevel()`, and treatment contrasts for an Ordinal factor;
5. the null model on the same complete-cases sample.

Covered by R7. No file under `R/`, `jamovi/`, `validation/`, `data/` or `uitest/` changed.

**What changed:**
- **README:**
  - "Multinomial regression in R" (after the ordered section), one block between `<!-- r-equivalent-mnreg:begin -->` and `<!-- r-equivalent-mnreg:end -->`, and its line in the contents;
  - in "Relation to R defaults" (multinomial): the weighted-convergence note on the `multinom()` row; the weights row now names `model = TRUE`; two new rows (`sandwich()` and `vcovCL()` on a weighted fit without `model = TRUE`, and `coeftest()`); the separation row carries the warning (change 2);
  - after R2c's check: the ordered table's nominal-effects row no longer puts `predict()`'s failure in a factor set to one level (X5);
  - the R2b block's refit comment now gives the reason the owner suggested: `glm()` stops on the relative change in the deviance, which moves with the square of the coefficients' error.
- **`tests/testthat/test-mnreg-r-equivalent.R`** (new).
- **MULTINOMIAL_SPEC:** exception 1 as built; in Section 2, the weights row (`model = TRUE`) and the separation row (`vcov()`'s generalized inverse).
- **ORDINAL_SPEC:** the AMEs row's `predict()` sentence corrected (X5).
- **CLAUDE.md "Before 1.0.0":** the R-equivalent item closed.
- **This file:** X3 corrected, and X5, X6 and X7 added (Section 5).

**R2c's check (the owner, with R2d's approval):** the new data in R2c's example kept all of f1's levels (`identical(levels(nd$f1), levels(d$f1))` is `TRUE`), and `predict()` still failed. But f1 was not the cause: the data's first five rows, unchanged, fail the same way. `predict.clm(type = "prob")` fails whenever the new data hold the outcome and its values there do not cover every category, on proportional odds fits as well as nominal ones; with every category present, or without the outcome column, it runs and gives the same probabilities. So the failure is ordinal's, and it is now its own candidate report, X5; X3 keeps only marginaleffects' `avg_slopes()`.

**The block:**
- **Packages:** nnet's `multinom()` (with R), sandwich and marginaleffects. lmtest is not used: `coeftest()` stops on `multinom()`'s matrix of coefficients ("length of 'dimnames' [2] not equal to array extent"), so the $z$ tests are written out, as in R2c's generalized block.
- **Settings (4):** the standard errors, the weights, the confidence level and the base outcome.
  - One complete-cases step builds `d`, from which the fit, the null model's closed form, the refits and every margin are computed (change 5).
  - `relevel(droplevels(factor(d$mode)), ref = base)` sets the base and drops an empty category (change 4).
  - `factor(d$f1, ordered = FALSE)` gives an Ordinal factor treatment contrasts; the README says why and points to the ordered block (change 4).
- **The fit and the Newton step (change 3):**
  - `multinom(reltol = 1e-16, abstol = 1e-300, maxit = 1000)` stops $2.4 \times 10^{-9}$ from the analysis's estimates on the unweighted data, but $1.08 \times 10^{-6}$ on the weighted data, outside the rule. A new search from its own estimates does not move ($1.08 \times 10^{-6}$ again, twice).
  - One Newton step, with the score $\sum_i w_i (y_{ij} - P_{ij}) x_i$ and the information $H_{jm} = \sum_i w_i P_{ij}(\delta_{jm} - P_{im}) x_i x_i'$ of MULTINOMIAL_SPEC Section 1, brings it to $4.2 \times 10^{-14}$ (unweighted, $8 \times 10^{-16}$). The step runs in every case, not only under weights.
  - `multinom()` is then rerun at the result with `Wts` and `maxit = 0`, which reproduces those estimates exactly (difference 0), so `vcov()`, `sandwich()` and marginaleffects all work from them. nnet's weight layout (per outcome, a bias and then the coefficients, the base's all zero) was checked against `fit$wts`: identical.
- **`model = TRUE`, found while building:** without it the weighted robust and clustered SEs were up to 65% off, because `estfun.multinom()` finds no weights in `model.frame()` (X6). With it, `sandwich()` and `vcovCL()` equal the sandwich written out to the last digit (ratio 1). MULTINOMIAL_SPEC Section 2 had recorded the weighted sandwich as matching Stata; the condition is now recorded with it.
- **Variance:** `vcov(fit)`, `sandwich(fit) * n / (n - 1)`, or `vcovCL(fit, cluster = d$cluster_id, type = "HC0", cadjust = TRUE)`, each with its reason in a comment.
- **Tables:**
  - Model Fit, with the null log likelihood in closed form on the same rows;
  - Coefficients and Relative Risk Ratios;
  - AMEs and predictive margins from marginaleffects (`numderiv = "richardson"`, `wts` under weights);
  - MEMs in base R with analytic Jacobians, the factor indicators at their weighted shares;
  - the tests of each predictor: LR from `update()` refits without the predictor, or Wald;
  - the tests for combining outcomes (change 1).
- **The combining test's LR (change 1):** the model with the slopes of outcomes $a$ and $b$ equal is the multinomial logit with $a$ and $b$ merged, times a constant split of the merged category, $W_a/(W_a+W_b)$. So $\ell_c$ is the merged fit's log likelihood plus $W_a \ln(W_a/(W_a+W_b)) + W_b \ln(W_b/(W_a+W_b))$. With the base, the constrained model has the other outcome's slopes at zero, which the same merge gives. Against the analysis's constrained Newton fits it agreed within $5.1 \times 10^{-14}$ (relative) on every pair, with base Car and base Train. The owner's stop rule was not reached.
- **Separation (change 2):** with every High income row set to Bus, `multinom()` gives no warning, convergence code 0, and a coefficient of 23.44 for Bus.
  - `vcov()` gives the level's three coefficients SEs near zero ($2.4 \times 10^{-10}$, $1.5 \times 10^{-11}$, $1.2 \times 10^{-11}$), not large ones. It inverts the Hessian (condition ratio $7.1 \times 10^{-12}$) with a generalized inverse at tolerance $\sqrt{\varepsilon}$, which drops the direction that cannot be estimated. `solve()` gives 3,378, 11,930 and 14,940 (X7).
  - So the README's warning says to look for a coefficient far larger than the others **with an SE near zero**, and to check `table(d$f1, d$y)` for empty cells. The owner's wording ("very large coefficients and standard errors") does not fit what `vcov()` reports, so the README follows `multinom()`'s actual output.

**Independence (change 3):**
- A parse of the block: 191 lines, 0 mentions of `raidermetrics`, and 0 of the package's 367 names (exported or internal) used.
- The Newton step, the MEMs and both tests were written from MULTINOMIAL_SPEC Section 1: the logit's score, information and derivatives, and the two tests.
- `R/mnreg_ml.R`, the module's Newton code, was not opened. `R/mnreg_tests.R` was read only to learn what the analysis shows: the df of a blank model test, $\max(r - (J - 1), 0)$, and the order of the pairs. No code was copied from it.

**The test** (`tests/testthat/test-mnreg-r-equivalent.R`) runs the block as printed and the headless analysis with every table on, matching rows by their labels:
- the five standard-error and weight cases; 90%; missing values (outcome, covariate, cluster) under OIM and clustered; zero, negative and missing weights, robust and clustered; an Ordinal factor; 10 clusters; 3 clusters, where the clustered variance has rank 2 and the model test (df 0) and all nine tests are blank in both;
- base Train, OIM and weighted clustered; Train with no rows (three outcomes, so the merged fits have two categories), OIM and robust;
- a text outcome with its levels in alphabetical order, as jamovi imports a CSV file (default base Bus), and the numeric outcome `mode_code` (base 1), OIM and weighted robust;
- the known difference: the analysis's WARNING and its omitted level, and, as documentation, the block run up to its fit with no warning, convergence code 0 and a coefficient above 20.

**The final run,** pinned (High, 65535), of `test-mnreg-r-equivalent.R`, `test-ordreg-r-equivalent.R`, `test-binreg-r-equivalent.R` and the ASCII guard, from 11:10:44 to 11:15:47 (about 303 s):
- **10 tests, 6,625 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty;
- by file: multinomial 1,880, ordered 3,157, binary 1,581, ASCII 7.

### R3 part 1 result (the edge-case matrix, 2026-11-12)

**Status: built and run; stopped at the batched decision.** Nothing under `R/` changed. The owner approved the design with five changes:
1. every cell run twice: at the analysis's default standard errors, and with clustered ones on `cluster_id`. For Panel Regression, whose default is already clustered by unit, the second run uses model-based SEs. Weights cells use robust SEs in the first run where the default rejects weights.
2. two cluster rows, a single cluster (C1) and the cluster variable all missing (C2), run only in the clustered run;
3. correctness by invariance, with misses at the extreme scales reported by size and parameter and left to the owner;
4. case 15's last sub-case read both ways (G15f, G15g), plus a variable in two roles (G15h to G15j);
5. an inventory of each analysis's own edge cases, with the uncovered ones added as rows (S1 to S9).

**Files:** `tests/testthat/helper-edge-matrix.R` (columns, cases, the cell runner, the checks), `tests/testthat/test-edge-matrix.R` (one `test_that()` per column), `tests/testthat/fixtures/edge_matrix_expected.csv` (each cell's outcome, code and check; `ok`, or `open` with its finding).

**How a cell is judged.** Each cell is a headless call of the analysis on its bundled data, with every optional table on.
- **REJECT:** `jmvcore::reject()` was called; the mocked `rm_reject()` records the estimator's code.
- **RESULT:** tables with values.
- **ERROR:** any other error, that is, an unhandled R error.
- **WARNING:** an R warning escaped.
- **EMPTY:** no error and no values; none occurred.
- **Checks** (the decision rule, CONVENTIONS 7):
  - renamed variables (G15a to G15g) and text holding numbers (G13a, G13c) against the plain run;
  - a covariate rescaled (G12a, G12b) and the outcome rescaled with its limits (G12c, G12d) against the plain run, transformed: linear columns by the factor, ratio tables on the log scale, $\ln\sigma$ shifted by $\ln s$, and the log likelihood, AIC and BIC not compared;
  - the 50-level factor against its 49 indicators as covariates (coefficients and Model Fit);
  - an omitted term (G07 to G09) against the fit without it, row by row;
  - a variable in a second role (G15i, G15j) against a copy of it.

**The columns (18):** the 11 analyses, plus zero inflation (Poisson, NB), the multinomial probit, and the panel's pooled, RE, BE and FD estimators. In the zero-inflated columns' G10 the inflation equation keeps the covariates only: with the 50 levels in it too, each fit took about 160 s.

**The inventory (change 5):**

| Analysis | Case | Covered by | Matrix row |
|---|---|---|---|
| Panel | a unit observed once | `singleton_units`: `test-panelreg-headless.R`, `test-panelreg-misc.R` | (covered) |
| Panel | every unit a singleton | "singletons" (`fe_no_df`): `test-panelreg-edge.R` | (covered) |
| Panel | duplicate unit-time pairs | "dup" (`duplicate_unit_time`): `test-panelreg-edge.R` | (covered) |
| Panel | gaps in time for FD | "step2", "nopairs" (`fd_no_pairs`), `fd_rows_without_previous`: `test-panelreg-edge.R`, `-headless.R`, `-misc.R` | (covered) |
| Panel | a non-integer time | "noninteger" (`time_not_integer`): `test-panelreg-edge.R` | (covered) |
| Panel | a text time | `time_not_numeric`: `test-panelreg-misc.R` | (covered) |
| Panel | the outcome constant within every unit (found in R3) | none | S9 |
| Interval | lower above upper | `ed_order` (`bounds_order`): `test-limreg-interval-edge.R` | (covered) |
| Interval | both bounds missing | `ed_missing`: `test-limreg-interval-edge.R` | (covered) |
| Interval | point intervals | `ed_exact` (`all_exact`): `test-limreg-interval-edge.R` | (covered) |
| Interval | every row left-open | none | S1 |
| Interval | every row right-open | none | S2 |
| Tobit | every row censored | `y_allc` (`no_uncensored`): `test-limreg-edge.R` | (covered) |
| Tobit | none censored | `no_cens` (`no_censored`): `test-limreg-edge.R` | (covered) |
| Tobit | limits equal | `test-limreg-edge.R` L272 (the estimator) | (covered) |
| Truncated | every row beyond the truncation point | none ("beyond_trunc" has some rows only) | S3 |
| Truncated | limits equal | none | S4 |
| Count, ZI | all zeros | `dep_all_zero`: `test-countreg-edge.R`, `test-countreg-zi-edge.R` | (covered) |
| ZI | no zeros | `zi_no_zeros`: `test-countreg-zi-edge.R` | (covered) |
| Binary | an outcome not coded 0/1 | `dep_not_binary`: `test-binreg-edge.R`, `test-binreg-misc.R` | (covered) |
| Binary | a single 1; a single 0 | none | S5, S6 |
| Ordered, multinomial | two categories | `dep_two_categories`: `test-ordreg-edge.R`, `test-ordreg-misc.R`, `test-mnreg-edge.R` | (covered) |
| Ordered, multinomial | a category with one row | none (ordered's "one row" test is a factor level with one row) | S7, S8 |

Of the 113 rejection and note codes in `R/`, four were reported as appearing in no test: `be_too_few_units`, `re_too_few_units`, `combine_test_unavailable`, `pred_test_unavailable`. **Corrected in the second round:** the search looked for code names, and all four are tested by their messages (`test-panelreg-headless.R` L461 with data; `test-mnreg-headless.R` L358 with a mocked restricted fit).

**The run.** 18 columns, 42 rows (31 generic, C1 and C2, S1 to S9), 1,136 cells: REJECT 549, RESULT 533, ERROR 50, WARNING 4, EMPTY 0. Of the checks, 505 pass and 6 miss. It took 17.2 min pinned, 7.8 of them the multinomial probit; S9's ten cells were added by a rerun of the panel columns.

**The findings, each with its proposed fix (the batched stop):**

| # | Cells | What happens | Proposed fix |
|---|---|---|---|
| F1 | 32 | A covariate ×1e8 or ×1e-8: `solve()` of a Wald quadratic form on a badly scaled variance stops ("system is computationally singular"). `binreg_model_test()` (binary, fractional, count, zero-inflated, Tobit, truncated, interval), `mnreg_model_test()`, the Brant test's `wald()` | One helper, `wald_quad(b, V)`, beside `vcov_rank()` in `ols_vcov.R`, solving on the correlation scale (the same number); used at all 8 quadratic forms: `binreg_stats.R:33`, `mnreg_tests.R:32` and `:56`, `ols_vcov.R:72`, `ordreg_tests.R:36`, `:103` and `:174`, `panelreg_panel.R:107` |
| F2 | 10 | Panel, a covariate ×1e8: the estimators' normal equations, `solve(crossprod(Z * sw))`, stop | An inverse equilibrated by the diagonal, at `panelreg_estimators.R:41` and `:105` |
| F3 | 2 | Interval, the bounds ×1e-8: `limreg_existence()`'s LP stops, "lp_cone_support: unbounded dual, which cannot happen" (its last row pins the outcome column's scale at 1) | Divide the bounds by their largest absolute value before the check (existence does not depend on units) |
| F4 | 10 | Panel, the outcome constant: FE and FD stop, FE and RE leak "the standard deviation is zero" (`cor()`), and pooled, RE and BE report noise (slopes about $10^{-13}$ with $t$ near 10 and $p$ below $10^{-15}$) | Reject `dep_constant` for every estimator, with the shared wording ("The dependent variable '{}' takes only one value in the rows used, so the model cannot be estimated."), new in the panel layer |
| F5 | 6 | Panel, the outcome constant within every unit: FE and FD stop, FE and RE leak the `cor()` warning, and RE reports noise ($\sigma_e = 1.7 \times 10^{-15}$, slopes about $10^{-32}$, one with $p = 0.004$). Pooled and BE are correct | Reject it for FE, FD and RE with a new message ("The dependent variable '{}' does not vary within any unit, so {estimator} cannot estimate the model. Pooled OLS and Between estimation use the differences between units."), and guard both `cor()` calls (`panelreg_estimators.R:58`, `panelreg_panel.R:114`) so that a zero standard deviation gives NA without a warning |
| F6 | 4 now, 16 after F1 | Extreme scale. A covariate ×1e-8: its coefficient becomes of order $10^7$ ($3.4 \times 10^7$ in the binary column, $5.2 \times 10^7$ in NB), and its odds ratio, RRR or IRR is `Inf` (est, SE, CI), so the log-scale check misses at that row, with relative difference Inf. Binary, ordered, multinomial, fractional, Poisson, NB and both zero-inflated, in both runs once F1 removes the crash | For the owner. (a) Leave it: the arithmetic is right, and the README's known behaviors say so (recommended). (b) A blank cell with a footnote when the ratio overflows |
| F7 | 2 | Extreme scale. Panel FE and RE, model-based run, a covariate ×1e-8: the Hausman test is 58.22 on 1 df, against 92.45 on 4 df on the plain data (df1 relative difference 0.75). The generalized inverse drops singular values below max × k × $10^{-9}$, as `hausman.ado`'s MatGinv does, so a rescaled covariate changes the rank | For the owner. (a) Equilibrate the difference before the SVD, so the rank does not depend on units; identical on the references, which the full suite would confirm (recommended). (b) Keep Stata's rule and say so in the README |
| F8 | 16 | Wording: "The model has 1 coefficients but only 1 complete rows" | Singular forms when a count is 1 |
| F9 | 4 | Wording: interval regression on 0 rows says "The dependent variable 'null' must be numeric" (`ols_design.R:106` with `dep = NULL`) | Reject `no_rows` before the design is built, as every other analysis does |
| F10 | 2 | Wording: truncated regression with a constant outcome says "σ about Inf times the standard deviation … after 0 iterations" (`maximum_near_boundary`) | Reject `dep_constant` before fitting, with the shared wording |
| F11 | 6 | Wording: zero inflation's Notice "Omitted because of perfect collinearity with earlier terms: x1, x1 (inflation equation)" | Name the count equation too: "x1 (count equation), x1 (inflation equation)" |
| F12 | 4 | Wording: interval regression with every row open on one side. Left-open gives `interval_fit` ("the bounds are too wide"); right-open gives `separation_combination`, which names x1 and x2 and 485 rows, although the intercept alone moves all 2,000 | A specific rejection for every row open on the same side, naming the side |

**The preview of F1, F2 and F3.** These were applied to the loaded namespace only (`assignInNamespace()`, a script outside the repository), and the 44 cells they concern were rerun:
- every one became a result;
- every check passed, the largest difference $1.1 \times 10^{-8}$;
- except the G12b ratio cells (F6), which then show `Inf` in both runs in eight columns, and F7.

**Other cells read by eye:**
- G06 in OLS (documented: slopes omitted with a Notice), Poisson and NB (a constant count with varying exposure is a proper model);
- S5 and S6 (binary, a single 1 or 0: the levels with no event are left out, as documented, and the rest fits), S7;
- S9 pooled and BE.

All correct. The jmvcore rejections (G13, G15h for the multinomial outcome) are jmvcore's own messages ("Argument 'covs' requires a numeric variable"), which jamovi's variable boxes prevent.

**The test, pinned:** `test-edge-matrix.R` and the ASCII guard (High, 65535), 12:54:21 to 13:08:24 (14.1 min): **21 tests, 5,509 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings;** stderr empty. The open cells are recorded as they now are, so the test passes and any change shows; after the decision they take their final outcomes. The full suite was not rerun at this stop.

**The matrix** (one entry when both runs agree; otherwise run 1 / run 2; "res ok" a result whose check passed, "res" one with no check, "jmvcore" a rejection by jmvcore's option check; F-numbers the findings):

| Case | ols | binreg | ordreg | mnreg | mnreg_probit | fracreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations (F8) | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows) | too_few_observations | dep_constant | dep_two_categories | dep_two_categories | dep_two_categories | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok / **ERROR** (F1) | **ERROR** (F1) | res ok / **ERROR** (F1) | res ok / **ERROR** (F1) | **ERROR** (F1) |
| G12b a covariate times 1e-8 | res ok | res MISS (F6) / **ERROR** (F1) | **ERROR** (F1) | res MISS (F6) / **ERROR** (F1) | res ok / **ERROR** (F1) | **ERROR** (F1) |
| G12c the outcome times 1e8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G12d the outcome times 1e-8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | n/a | n/a | n/a | n/a | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | jmvcore | jmvcore | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | res ok | res ok | res ok |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S5 binary: a single 1 | n/a | res | n/a | n/a | n/a | n/a |
| S6 binary: a single 0 | n/a | res | n/a | n/a | n/a | n/a |
| S7 ordered: a category with one row | n/a | n/a | res | n/a | n/a | n/a |
| S8 multinomial: a category with one row | n/a | n/a | n/a | level_outcome_empty | level_outcome_empty | n/a |

| Case | poissonreg | poissonreg_zi | nbreg | nbreg_zi | tobitreg | truncatedreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations (F8) | zi_no_zeros | too_few_observations (F8) | zi_no_zeros | too_few_observations (F8) | too_few_observations (F8) |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res | zi_no_zeros | res | zi_no_zeros | perfect_fit | maximum_near_boundary (F10) |
| G07 a covariate constant | res ok | res ok (F11) | res ok | inflation_not_identified | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok (F11) | res ok | res ok (F11) | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows) | too_few_observations (F8) | zi_no_zeros | too_few_observations (F8) | zi_no_zeros | too_few_observations | too_few_observations |
| G12a a covariate times 1e8 | **ERROR** (F1) | **ERROR** (F1) | res ok / **ERROR** (F1) | res ok / **ERROR** (F1) | res ok / **ERROR** (F1) | res ok / **ERROR** (F1) |
| G12b a covariate times 1e-8 | **ERROR** (F1) | **ERROR** (F1) | res MISS (F6) / **ERROR** (F1) | res MISS (F6) / **ERROR** (F1) | res ok / **ERROR** (F1) | res ok / **ERROR** (F1) |
| G12c the outcome times 1e8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S3 truncated: every row beyond the truncation point | n/a | n/a | n/a | n/a | n/a | dep_beyond_truncation |
| S4 truncated: the two limits equal | n/a | n/a | n/a | n/a | n/a | limits_order |

| Case | intreg | panelreg_fe | panelreg_pooled | panelreg_re | panelreg_be | panelreg_fd |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | dep_not_numeric (F9) | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations (F8) | too_few_units | too_few_units | too_few_units | too_few_units | too_few_units |
| G03 all rows filtered out (0 rows, levels kept) | dep_not_numeric (F9) | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | interval_fit | **ERROR** (F4) / **WARN** (F4) | res (F4) | res (F4) / **WARN** (F4) | res (F4) | **ERROR** (F4) |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows) | too_few_observations | too_few_units | too_few_units | too_few_units | too_few_units | too_few_units |
| G12a a covariate times 1e8 | res ok / **ERROR** (F1) | **ERROR** (F2) | **ERROR** (F2) | **ERROR** (F2) | **ERROR** (F2) | **ERROR** (F2) |
| G12b a covariate times 1e-8 | res ok / **ERROR** (F1) | res ok / res MISS (F7) | res ok | res ok / res MISS (F7) | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | **ERROR** (F3) | res ok | res ok | res ok | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14b weights all negative | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14c weights all missing | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | interval_fit | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok / weights_se_not_allowed | res ok / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | res ok / weights_se_not_allowed |
| C1 a single cluster | n/a / too_few_clusters | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a |
| C2 the cluster variable all missing | n/a / no_rows | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a |
| S1 interval: every row left-open | interval_fit (F12) | n/a | n/a | n/a | n/a | n/a |
| S2 interval: every row right-open | separation_combination (F12) | n/a | n/a | n/a | n/a | n/a |
| S9 panel: the outcome constant within every unit | n/a | **ERROR** (F5) / **WARN** (F5) | res | res (F5) / **WARN** (F5) | res | **ERROR** (F5) |

### R3 part 1, second round (the fixes, the matrix's additions, 2026-11-12)

**Status: fixes made, the matrix rerun, the suite run; stopped again at a batched decision (N1 to N4).** The owner's decisions on the first stop:
- F1, F2, F3 approved, F1 with every Wald rank decision on the correlation scale;
- F4 and F5 approved, with checks for the spurious significance behind them (G06's check, a new row G16);
- F6 as option (c): the arithmetic kept, plus one shared Notice and a README line;
- F7 as option (a), changed: scaling by the FE variance's diagonal, recorded in PANEL_SPEC;
- F8 to F12 approved;
- additions: G11 rebuilt, G15k, a case for each unreached code, G14's wording, a fixture of final outcomes with ERROR and WARNING asserted independently, and the zero-inflated G10 run once with the factor in the inflation equation.

**The fixes (under `R/`):**
- **F1:** `wald_quad()` beside `vcov_rank()` in `ols_vcov.R`, used at the 8 quadratic forms (`ols_vcov.R`, `binreg_stats.R`, `ordreg_tests.R` three, `mnreg_tests.R` two, `panelreg_panel.R`). Every rank decision that sets a Wald df or blanks a test already went through `vcov_rank()`, which judges the rank on the correlation scale; none other was found.
- **F2:** `panelreg_inv()`, the inverse equilibrated by the diagonal, at the two normal-equation solves in `panelreg_estimators.R`.
- **F3:** `limreg_existence()` divides the bounds by their largest finite absolute value; the direction's `d_h` is returned in the bounds' own units.
- **F4, F5:** `panelreg_fit()` rejects `dep_constant` (every estimator) and `dep_no_within` (FE, FD, RE), with their messages in `panelreg_layer.R`; the `cor()` in `panelreg_within()` is guarded. The other `cor()` (`panelreg_r2corr()`) already had Stata's guard.
- **F6:** `layer_ratio_overflow()` in `layer_common.R`, called by the five layers that show ratios: one WARNING naming the terms whose ratio, SE or a confidence limit is infinite. One line in the README's known behaviors.
- **F7:** `panelreg_hausman()` scales the difference and $b - B$ by $\mathrm{diag}(V_{FE})^{-1/2}$ before the SVD; PANEL_SPEC Section 1 records it as a deliberate difference from `hausman.ado`. The README's Hausman text and its R-equivalent block do the same.
- **F8:** singular forms in `too_few_observations`.
- **F9:** interval regression builds its row index as a numeric vector, so 0 rows give `no_rows`.
- **F10:** truncated regression rejects a constant outcome (`dep_constant`).
- **F11:** in a zero-inflated model, every term in a Notice names its equation.
- **F12:** interval regression rejects every row open on one side (`bounds_one_side`).
- **Item 9:** `prep_sample()` raises `no_rows` with the weight's name when rows complete in every other variable exist; the message names it and says the weights must be positive and non-missing.
- **Specifications:** PANEL_SPEC (F4, F5, F7), TOBIT_SPEC (F10, F12); the README's known behaviors (F4, F5, F6, F10, F12).

**The matrix's additions:** G06 with a check for spurious significance (a coefficient with a finite statistic on an SE below $10^{-6}$ times the plain run's), G11 rebuilt (four rows, the outcome varying, every level of the factor), G15k (the outcome also in Factors: ordered and both multinomials), G16 (the outcome exactly $1 + x_1 + 2x_2$: OLS and the five panel estimators, checked for exact coefficients and against an SE that is zero up to rounding), S10 (three panel units). The G12b check accepts an infinite ratio when the overflow Notice is there.

**The four "unreached" codes (decision 8): a correction.** The first round's report said they appeared in no test. That was wrong: its search looked for the code names, and the tests check the messages.
- `be_too_few_units` and `re_too_few_units` are reached by data in `test-panelreg-headless.R` (three units, L461), and now also by the matrix's S10 (three units: the between regression's terms equal the units) and G11's panel rows.
- `combine_test_unavailable` and `pred_test_unavailable` (the multinomial LR tests' restricted fit not converging) are tested in `test-mnreg-headless.R` (L358) through a mocked restricted fit, because no data reach them. A restricted model is the full model on a subspace, so a separating direction of the restricted model is one of the full model: when the full MLE exists, so does the restricted one. Only the iteration limit can make the restricted fit fail, and at `maxIter = 5`, the smallest at which the full fit converges (logit and probit), every restricted fit converged. **Proposed for the owner:** keep the two codes as a guard (they are tested), with a comment saying no data reach them; or remove them with their notes and the mocked test.

**Item 11, the zero-inflated G10 with the 50 levels in the inflation equation too** (once, outside the test): zero-inflated Poisson a result in both runs, the check against the 49 indicators in both equations passing exactly (0), 6.0 and 5.2 min; zero-inflated NB rejected in both runs with `inflation_not_identified` (some inflation coefficients diverge), its proper message, 0.1 min.

**The matrix, run 4** (16.2 min pinned): 1,164 cells, REJECT 576, RESULT 585, ERROR 3, WARNING 0, EMPTY 0; checks 559 pass and 14 miss. Every F1 to F12 cell is settled. The 18 open cells are the new rows' findings.

**The findings of this round (the second batched stop; nothing under `R/` changed for them):**

| # | Cells | What happens | Proposed fix |
|---|---|---|---|
| N1 | 12 | G16, the outcome an exact linear function of the covariates: OLS and all five panel estimators report the coefficients with SEs that are zero up to rounding and finite statistics: OLS's intercept SE $6.3 \times 10^{-17}$ with $t = 1.6 \times 10^{16}$; FE's employment levels, whose true coefficients are 0, at $-3.3 \times 10^{-15}$ with $t = -4.45$ ($p = 10^{-5}$); FD's intercept (truly 0) with $t = -2.5$ | Detect an exact fit (residual sum of squares at most $10^{-24}$ times the total, on the estimator's own transformed outcome) and, as OLS does for a constant outcome, keep the estimates and leave SEs, tests, CIs and the model test blank, with a Notice ("The outcome is an exact linear function of the predictors: the residuals are zero up to rounding, so standard errors and tests are not defined.") |
| N2 | 3 | S10, three units, cluster-robust SEs: the panel F test crashes ("system is computationally singular") in FE, pooled and FD; `panelreg_wald()` has no rank rule, though the clustered variance has rank 2 | The other analyses' rank rule in `panelreg_wald()`: when `vcov_rank()` of the tested block is below its size, the statistic is blank, with a footnote giving the clusters and the rank |
| N3 | 1 | S10, FE with model-based SEs (Hausman and Mundlak on): the random-effects fit the tests need is rejected (`re_too_few_units`), and the whole FE analysis is rejected with random effects' message | Catch it: the FE results are shown, and the Hausman and Mundlak rows are blank with a footnote giving random effects' reason |
| N4 | 2 | Extreme scale. The multinomial at G12b: Train's coefficient of x1 is about $-2.4 \times 10^7$, so its relative risk ratio is exp of that, 0 (underflow), with SE 0 and CI [0, 0]; $z$ and $p$ are the coefficient's | Extend F6's Notice to ratios that underflow to 0 ("…too close to 0 to display…"), so that an SE of 0 is not read as precision |

**What the full suite found, and what changed:**
- **F5 fired too early.** A panel whose units are all observed once has no within variation, so `dep_no_within` replaced the more precise `fe_no_df`, `fd_no_pairs` and `re_no_within_df` (7 failures in `test-panelreg-edge.R` and `test-panelreg-headless.R`). F5 now applies only when some unit has more than one row; the panel tests then pass (32 tests, 1,438 expectations, 0 failed), and the matrix's S9 is unaffected.
- **Tests changed for the approved fixes:**
  - `test-headless-pweights.R`: item 9's wording;
  - `test-limreg-interval-misc.R`: every row open below is now `bounds_one_side` (F12);
  - **flagged for the owner:** `test-mnreg-ondemand.R` and `test-ordreg-gen-parity.R` compared fits with `identical()` against results recorded from the M3p and O3 code. They now compare within $10^{-12}$ (relative). F1's `wald_quad()` solves the same quadratic forms on the correlation scale, which moves the Wald and Brant statistics in their last bits ($3$ to $5 \times 10^{-16}$ relative); the recorded fixtures are unchanged.
  - The four files then pass: 60 tests, 4,478 expectations, 0 failed.
- **No reference value moved.** Every parity test against the Stata and R references, and the reference-hash test, passed, including the panel's under F7.

**The full suite, pinned (the last run, 15:00:30 to 15:49:11, 48.7 min; the matrix is about 16 of them):** **1,204 tests, 82,076 expectations, 3 failed, 0 errors, 8 skipped, 0 warnings;** stderr empty. The 3 failures are N2's cells, which the new assertion of no ERROR catches (decision 10). The reference, parity and R-equivalent files (16): 50,683 expectations, 0 failed; the 8 skips are the long-standing ones (undefined under probability weights, CONVENTIONS 4). CLAUDE.md's "expect about 20 to 25 min" for `test_local()` is now about 50 min; that is left for R6's documentation.

**The matrix after this round** (one entry when both runs agree, otherwise run 1 / run 2; N-numbers the open cells):

| Case | ols | binreg | ordreg | mnreg | mnreg_probit | fracreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res ok | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | separation_complete | separation_complete | dep_two_categories | dep_two_categories | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res MISS (N4) | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G12d the outcome times 1e-8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | n/a | n/a | n/a | n/a | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | jmvcore | jmvcore | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | res ok | res ok | res ok |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | res MISS (N1) | n/a | n/a | n/a | n/a | n/a |
| G15k the outcome also in Factors | n/a | n/a | variable_repeated | variable_repeated | variable_repeated | n/a |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S5 binary: a single 1 | n/a | res | n/a | n/a | n/a | n/a |
| S6 binary: a single 0 | n/a | res | n/a | n/a | n/a | n/a |
| S7 ordered: a category with one row | n/a | n/a | res | n/a | n/a | n/a |
| S8 multinomial: a category with one row | n/a | n/a | n/a | level_outcome_empty | level_outcome_empty | n/a |

| Case | poissonreg | poissonreg_zi | nbreg | nbreg_zi | tobitreg | truncatedreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | zi_no_zeros | too_few_observations | zi_no_zeros | too_few_observations | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res ok | zi_no_zeros | res ok | zi_no_zeros | perfect_fit | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | zi_no_zeros | too_few_observations | zi_no_zeros | too_few_observations | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S3 truncated: every row beyond the truncation point | n/a | n/a | n/a | n/a | n/a | dep_beyond_truncation |
| S4 truncated: the two limits equal | n/a | n/a | n/a | n/a | n/a | limits_order |

| Case | intreg | panelreg_fe | panelreg_pooled | panelreg_re | panelreg_be | panelreg_fd |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | too_few_units | too_few_units | too_few_units | too_few_units | too_few_units |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | interval_fit | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | fe_no_df | too_few_observations | re_no_within_df | be_too_few_units | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14b weights all negative | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14c weights all missing | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | interval_fit | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok / weights_se_not_allowed | res ok / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | res ok / weights_se_not_allowed |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | n/a | res MISS (N1) | res MISS (N1) | res MISS (N1) | res MISS (N1) | res MISS (N1) |
| C1 a single cluster | n/a / too_few_clusters | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a |
| C2 the cluster variable all missing | n/a / no_rows | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a |
| S1 interval: every row left-open | bounds_one_side | n/a | n/a | n/a | n/a | n/a |
| S2 interval: every row right-open | bounds_one_side | n/a | n/a | n/a | n/a | n/a |
| S9 panel: the outcome constant within every unit | n/a | dep_no_within | res | dep_no_within | res | dep_no_within |
| S10 panel: three units (as many as the terms of the regression on the unit means) | n/a | **ERROR** (N2) / re_too_few_units (N3) | **ERROR** (N2) / res | re_too_few_units | be_too_few_units | **ERROR** (N2) / res |

### R3 part 1, third round (N1 to N4, the auxiliary-fit audit, 2026-11-12)

**Status: N1 to N4 fixed, the additions run, the suite run; stopped at a third batched decision (N5, and two gaps the audit found, N6 and N7).** The owner's decisions on the second stop:
- N1 to N4 approved as proposed;
- the two multinomial guard codes kept as tested guards, with a comment;
- the $10^{-12}$ tolerance in the two recorded-fixture tests, and the two updated expectations, approved;
- additions: the auxiliary-fit audit with a row S11; G16 extended to Tobit, truncated and interval; the ratio Notices confirmed in every analysis that shows ratios; G11 in the multinomial examined.

**The fixes (under `R/`):**
- **N1:** an exact fit (the residual sum of squares at most $10^{-24}$ of the total, on each estimator's own transformed outcome) keeps the estimates and blanks the SEs, tests, CIs and the model test, with the shared WARNING `exact_fit`. In OLS (`ols_fit.R`), and in the panel: each estimator returns `exact`, and `panelreg_fit()` blanks the variance, the model test and every specification test.
- **N2:** `panelreg_wald()` applies the rank rule (`vcov_rank()`). A blank statistic carries its rank, and `panelreg_fit()` adds a `wald_rank` note for the model test, the Mundlak test or the robust Hausman test, written as a footnote by the layer.
- **N3:** the Hausman test's fits (classic and robust) are made by `aux()`, which catches a rejection or an error. The row is then blank with a footnote giving random effects' own message (`panelreg_layer_reject_message()`, split from `panelreg_layer_reject()`), and the analysis is not rejected.
- **N4:** `layer_ratio_underflow()`: a ratio or confidence limit of exactly 0 (exp() underflowing) gets its own WARNING, "…too close to 0 to display…".
- **Decision 2:** comments at `pred_test_unavailable` and `combine_test_unavailable` in `mnreg_tests.R`: no data reach them in exact arithmetic, and they guard against a numerical failure of the restricted fit.
- **Documents:** PILOT_SPEC and PANEL_SPEC (the new notes); the README's known behaviors (an exact fit, the underflow, the Hausman test's auxiliary fits).

**The additions:**
- **S11** (ordered): 150 rows of categories 2 and 3 put in a new level, "Middle only". The proportional-odds fit is shown, with no warning. In the model-based run the Brant table is blank, with "The Brant test is not available: the binary logit for threshold 1|2 could not be estimated, because the predictors separate the categories on either side of it or the fit did not converge."
- **G16 extended:**
  - Tobit, the outcome censored at 0 and 15: `perfect_fit`;
  - truncated, $300 + x_1 + 2x_2$: `not_converged`;
  - interval, bounds of the exact value $\pm 1$: `interval_fit`;
  - all in both runs, proper messages.
- **G12e** (a covariate $\times -10^{-8}$; decision 6a): with G12b, every analysis that shows ratios has one that overflows and one that underflows. The check accepts an infinite or zero ratio only with its Notice.
- **Decision 6a:** six analyses show ratios: binary, ordered, multinomial logit, fractional, Poisson and NB, with the zero-inflated forms of the last two. They are filled by five layer files, which is what "five" counted in the second round's report. In all eight columns and both runs, G12b gives the overflow Notice and G12e the underflow Notice (the multinomial both at once, since its outcomes' coefficients differ in sign); the matrix checks both.
- **Decision 6b:** G11's four multinomial rows hold three categories (Car, Bus, Train), each with every level of f1:
  - Low income has two rows, both Car;
  - Middle income one, Bus;
  - High income one, Train.

  `mnreg_perfect_levels()` leaves out Low income first, as documented ("the outcome rules apply to the reduced sample"), and two categories remain, so `dep_two_categories` fires and points to Binary Regression. That is finding N5.

**The auxiliary-fit audit (decision 4):**

| Test | Auxiliary fit | On failure | How it is tested |
|---|---|---|---|
| Ordered: the Brant test | the $J - 1$ binary logits of $y > j$ | status "unavailable": the Brant table blank, a footnote naming the threshold; the analysis shown | `test-ordreg-headless.R` L288 (data); the matrix's S11 (new) |
| Ordered: the test of the proportional-odds constraints (Vary filled) | the proportional-odds fit | `constraint_test_unavailable`: the test blank, a footnote | `test-ordreg-headless.R` L324 (a mocked note) |
| Multinomial: the tests of each predictor (LR) | the fit without the predictor | `pred_test_unavailable`: that row blank, a footnote; a guard no data reach | `test-mnreg-headless.R` L358 (a mocked fit) |
| Multinomial: the tests for combining outcomes (LR) | the fit with the pair's slopes equal | `combine_test_unavailable`: that row blank, a footnote; a guard | the same |
| Tobit, truncated, interval: the model's LR test | the intercept-only fit | `ll0_no_maximum`, `ll0_not_converged`: the LR test blank, a footnote | `test-limreg-edge.R`, `test-limreg-interval-headless.R` |
| Poisson, NB: the model's LR test | the intercept-only fit (NB's used only when it converges) | the Poisson intercept-only fit's convergence is not checked; it is a one-parameter concave problem | values only (`test-countreg-parity.R`) |
| Zero-inflated: the model's LR test | the intercept-only fit with the inflation equation; on an error or a fit not identified, the one without inflation | the fallback, by `tryCatch()`; the fallback's convergence is not checked | values only (`test-countreg-zi-parity.R`, `ll0_source`); **N7** |
| NB: the LR test of $\alpha = 0$ (overdispersion) | the Poisson fit of the full model, which is also NB's start | its non-convergence rejects the whole NB analysis (`not_converged`) | none; **N6** |
| Zero-inflated: the Zero Inflation table (LR against the model without inflation; ZINB against ZIP) | the fits without inflation (`countreg_plain_fit()`), and ZIP | ZIP not identified: its LR blank; the fit without inflation used whether or not it converged | values only (`test-countreg-zi-*`); **N7** |
| Panel: the classic Hausman test (model-based SEs) | FE and RE on the common sample | since N3: the row blank, a footnote giving RE's reason (rejections and errors caught) | the matrix's S10, FE run 2 |
| Panel: the robust Hausman (Mundlak) test (cluster-robust SEs) | RE with the unit means | since N3: the same | the matrix's S10, FE run 1 |
| Panel RE: the Mundlak test; FE: the F test of the unit effects; RE: the LM test | part of the main fit, or closed-form OLS fits | not auxiliary, or cannot fail | — |
| Binary, ordered, multinomial, fractional: the model's LR test | none (the null log likelihood is in closed form) | — | — |

**Run 5 of the matrix** (13.9 min pinned): 1,208 cells; REJECT 581, RESULT 627, ERROR 0, WARNING 0, EMPTY 0; checks 609, all passing. The 18 results without a check (S5 to S7, S9, S10, S11) were read and are correct. Open: N5's 4 cells.

**The findings of this round (the third batched stop; nothing under `R/` changed for them):**

| # | Cells | What happens | Proposed fix |
|---|---|---|---|
| N5 | 4 | The multinomial logit and probit at G11: the outcome holds three categories. After the level all one outcome (Low income, all Car) is left out, two remain, and the message is "The dependent variable 'mode' has only two categories in the rows used. Use Binary Regression (Logit/Probit)…". The reason, the level left out, is not named, and the pointer to Binary Regression is wrong | When the outcome rule fails only after levels were left out, a message that names them: "After leaving out f1 = Low income, whose rows are all 'Car', only two categories of 'mode' remain (Bus, Train), so the model cannot be estimated." The same for one category left. The ordered analysis's same path to be checked with it |
| N6 | 0 (no data reach it) | NB: the Poisson fit of the full model is both NB's start and the overdispersion test's comparison, so its non-convergence rejects the whole analysis. No data reach it in exact arithmetic: the Poisson likelihood is concave, and its estimate exists whenever NB's does | Keep it as a guard, with a comment saying so (as decision 2); or, when the Poisson fit fails, start NB from the method-of-moments start and blank the overdispersion test with a footnote |
| N7 | 0 (no data seen) | Zero-inflated: the fit without inflation (`countreg_plain_fit()`) feeds the Zero Inflation table's LR test and the fallback null model, and its convergence is not checked; a fit that stopped short would give a wrong statistic | Check its `converged`: when false, the Zero Inflation LR test (and the model test, when it uses that fit) blank, with a footnote |

**The full suite, pinned** (16:18:41 to 16:58:40, 40.0 min): 1,204 tests, 82,361 expectations, **2 failed and 1 error**, 8 skipped, 0 warnings; stderr empty.
- **All three are in one test, and the cause was mine:** `test-binreg-r-equivalent.R`'s separation test found no block markers in README.md. I wrote README.md at 16:19:06, during the run, while that file was reading it.
- **Rerun on its own,** the file passes: 2 tests, 1,581 expectations, 0 failed.
- **Every other file passed,** among them `test-edge-matrix.R` (7,258 expectations, 0 failed; no cell ERROR or WARNING) and the other reference, parity and R-equivalent files, so no reference value moved.
- The full suite was not rerun after the README edit; the next round's run will include it.

**The matrix after this round** (one entry when both runs agree, otherwise run 1 / run 2; N5 marks the open cells):

| Case | ols | binreg | ordreg | mnreg | mnreg_probit | fracreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res ok | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | separation_complete | separation_complete | dep_two_categories (N5) | dep_two_categories (N5) | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12e a covariate times -1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G12d the outcome times 1e-8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | n/a | n/a | n/a | n/a | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | jmvcore | jmvcore | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | res ok | res ok | res ok |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | res ok | n/a | n/a | n/a | n/a | n/a |
| G15k the outcome also in Factors | n/a | n/a | variable_repeated | variable_repeated | variable_repeated | n/a |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S5 binary: a single 1 | n/a | res | n/a | n/a | n/a | n/a |
| S6 binary: a single 0 | n/a | res | n/a | n/a | n/a | n/a |
| S7 ordered: a category with one row | n/a | n/a | res | n/a | n/a | n/a |
| S11 ordered: a factor level whose rows are all in the middle categories (2 and 3) | n/a | n/a | res | n/a | n/a | n/a |
| S8 multinomial: a category with one row | n/a | n/a | n/a | level_outcome_empty | level_outcome_empty | n/a |

| Case | poissonreg | poissonreg_zi | nbreg | nbreg_zi | tobitreg | truncatedreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | zi_no_zeros | too_few_observations | zi_no_zeros | too_few_observations | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res ok | zi_no_zeros | res ok | zi_no_zeros | perfect_fit | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | zi_no_zeros | too_few_observations | zi_no_zeros | too_few_observations | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12e a covariate times -1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | n/a | n/a | n/a | n/a | perfect_fit | not_converged |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S3 truncated: every row beyond the truncation point | n/a | n/a | n/a | n/a | n/a | dep_beyond_truncation |
| S4 truncated: the two limits equal | n/a | n/a | n/a | n/a | n/a | limits_order |

| Case | intreg | panelreg_fe | panelreg_pooled | panelreg_re | panelreg_be | panelreg_fd |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | too_few_units | too_few_units | too_few_units | too_few_units | too_few_units |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | interval_fit | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | fe_no_df | too_few_observations | re_no_within_df | be_too_few_units | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12e a covariate times -1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14b weights all negative | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14c weights all missing | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | interval_fit | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok / weights_se_not_allowed | res ok / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | res ok / weights_se_not_allowed |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | interval_fit | res ok | res ok | res ok | res ok | res ok |
| C1 a single cluster | n/a / too_few_clusters | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a |
| C2 the cluster variable all missing | n/a / no_rows | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a |
| S1 interval: every row left-open | bounds_one_side | n/a | n/a | n/a | n/a | n/a |
| S2 interval: every row right-open | bounds_one_side | n/a | n/a | n/a | n/a | n/a |
| S9 panel: the outcome constant within every unit | n/a | dep_no_within | res | dep_no_within | res | dep_no_within |
| S10 panel: three units (as many as the terms of the regression on the unit means) | n/a | res | res | re_too_few_units | be_too_few_units | res |

### R3 part 1, fourth round: complete (2026-11-12)

**Status: R3 part 1 complete.** The owner's decisions on the third stop, all made at `ca6b42d`:
- **N5:** after factor levels are left out, too few categories is reported with them (`dep_categories_after_levels`), in the multinomial and the ordered analysis: "After leaving out f1 = Low income, whose rows are all 'Car', only two categories of 'mode' remain (Bus, Train), so the model cannot be estimated." Its forms for one category left and for several levels are written too, and the pointer to Binary Regression is gone.
- **N6: negative binomial's fallback.** The Poisson fit stays NB2's start whenever it converges, so no current result moves. Only when it does not, NB2 starts from the closed-form Poisson start with α by the method of moments, and the LR test of α = 0 is blank with a footnote; the analysis is rejected only if NB2 itself fails. Tested through a mocked Poisson failure; the NB estimates agree with the normal fit within $10^{-8}$. No known data reach it.
- **N7:**
  - zero inflation's fit without inflation is used for the LR test of zero inflation and the fallback null model only when it converged; otherwise those are blank, with a footnote.
  - **The Poisson intercept-only fit is checked, not replaced:** its closed form, the log of the weighted total count over the weighted total exposure, is also its start. When the iterated fit disagrees with it (more than $10^{-8}$ relative) or does not converge, the null log likelihood is blank, and with it the model's LR test and the pseudo R², with a footnote. Checking keeps every current value.
  - Tested through mocked fits.
- **Item 4:** truncated regression rejects an exact linear outcome before the fit (the residual sum of squares at most $10^{-24}$ of the total), with Tobit's `perfect_fit` message: "The values of 'assets_k' between the limits are an exact linear function of the predictors, so σ would be 0 and the model cannot be estimated."
- **Item 5:** the full suite ran on the committed state, start to finish, with nothing edited while it ran.

The matrix now records only the rejection code the user sees (a rejection caught inside the analysis, such as an auxiliary fit's, is not the outcome).

**The matrix, run 6** (16.6 min pinned): 1,208 cells; REJECT 581, RESULT 627, ERROR 0, WARNING 0, EMPTY 0; all 609 checks pass. It differs from run 5 in exactly the 6 cells of N5 and item 4. The fixture holds every cell's final outcome; none is open.

**The full suite, pinned, on `ca6b42d`** (17:40:29 to 18:28:15, 47.8 min): **1,209 tests, 82,385 expectations, 0 failed, 0 errors, 8 skipped, 0 warnings;** stderr empty. The 26 reference, parity and R-equivalent files: 50,683 expectations, 0 failed, the 8 long-standing skips. No reference value moved. `test-edge-matrix.R`: 7,266 expectations; `test-r3-guards.R`: 9.

**The auxiliary-fit audit, updated:**

| Test | Auxiliary fit | On failure | How it is tested |
|---|---|---|---|
| Ordered: the Brant test | the $J - 1$ binary logits | the table blank, a footnote naming the threshold | `test-ordreg-headless.R` L288; the matrix's S11 |
| Ordered: the proportional-odds constraints test | the proportional-odds fit | blank, a footnote (`constraint_test_unavailable`) | `test-ordreg-headless.R` L324 (mocked) |
| Multinomial: the tests of each predictor; combining outcomes (LR) | the restricted fits | that row blank, a footnote; guards no data reach | `test-mnreg-headless.R` L358 (mocked) |
| Tobit, truncated, interval: the model's LR test | the intercept-only fit | blank, a footnote (`ll0_no_maximum`, `ll0_not_converged`) | `test-limreg-edge.R`, `test-limreg-interval-headless.R` |
| Poisson, NB: the model's LR test | the intercept-only fit | since N7: checked against its closed form; on disagreement the LR test and pseudo R² blank, a footnote (`ll0_unavailable`) | `test-r3-guards.R` (mocked) |
| Zero-inflated: the model's LR test | the intercept-only fit with inflation, else without | since N7: the fallback used only when it converged; otherwise blank, a footnote | the same code path as above; not mocked separately |
| NB: the LR test of α = 0 | the Poisson fit, also NB2's start | since N6: NB2 from the method-of-moments start, the test blank with a footnote (`lr_alpha_unavailable`) | `test-r3-guards.R` (mocked) |
| Zero-inflated: the Zero Inflation table | the fit without inflation; ZIP | since N7: its LR test blank with a footnote when that fit did not converge (`zi_lr_unavailable`); ZIP not identified: its LR blank | `test-r3-guards.R` (mocked) |
| Panel: the classic and robust Hausman tests | FE and RE fits | since N3: the row blank, a footnote giving RE's reason | the matrix's S10 |
| Panel: RE's Mundlak, FE's F test of the unit effects, the LM test | part of the main fit, or closed-form OLS | not auxiliary, or cannot fail | — |
| Binary, ordered, multinomial, fractional: the model's LR test | none (closed form) | — | — |

**The final matrix** (one entry when both runs agree, otherwise run 1 / run 2):

| Case | ols | binreg | ordreg | mnreg | mnreg_probit | fracreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res ok | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | separation_complete | separation_complete | dep_categories_after_levels | dep_categories_after_levels | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12e a covariate times -1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G12d the outcome times 1e-8 (limits too) | res ok | n/a | n/a | n/a | n/a | n/a |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | n/a | n/a | n/a | n/a | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | jmvcore | jmvcore | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | res ok | res ok | res ok |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | res ok | n/a | n/a | n/a | n/a | n/a |
| G15k the outcome also in Factors | n/a | n/a | variable_repeated | variable_repeated | variable_repeated | n/a |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S5 binary: a single 1 | n/a | res | n/a | n/a | n/a | n/a |
| S6 binary: a single 0 | n/a | res | n/a | n/a | n/a | n/a |
| S7 ordered: a category with one row | n/a | n/a | res | n/a | n/a | n/a |
| S11 ordered: a factor level whose rows are all in the middle categories (2 and 3) | n/a | n/a | res | n/a | n/a | n/a |
| S8 multinomial: a category with one row | n/a | n/a | n/a | level_outcome_empty | level_outcome_empty | n/a |

| Case | poissonreg | poissonreg_zi | nbreg | nbreg_zi | tobitreg | truncatedreg |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | zi_no_zeros | too_few_observations | zi_no_zeros | too_few_observations | dep_constant |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | res ok | zi_no_zeros | res ok | zi_no_zeros | perfect_fit | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | zi_no_zeros | too_few_observations | zi_no_zeros | too_few_observations | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12e a covariate times -1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | n/a | n/a | n/a | n/a | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14b weights all negative | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G14c weights all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | res ok | res ok | res ok | res ok | res ok |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok | res ok | inflation_not_identified | res ok | res ok |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | n/a | n/a | n/a | n/a | perfect_fit | perfect_fit |
| C1 a single cluster | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters | n/a / too_few_clusters |
| C2 the cluster variable all missing | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows | n/a / no_rows |
| S3 truncated: every row beyond the truncation point | n/a | n/a | n/a | n/a | n/a | dep_beyond_truncation |
| S4 truncated: the two limits equal | n/a | n/a | n/a | n/a | n/a | limits_order |

| Case | intreg | panelreg_fe | panelreg_pooled | panelreg_re | panelreg_be | panelreg_fd |
|---|---|---|---|---|---|---|
| G01 0 rows (a new data set: no levels) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G02 1 row | too_few_observations | too_few_units | too_few_units | too_few_units | too_few_units | too_few_units |
| G03 all rows filtered out (0 rows, levels kept) | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G04 the outcome all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G05 a covariate all missing | no_rows | no_rows | no_rows | no_rows | no_rows | no_rows |
| G06 the outcome constant | interval_fit | dep_constant | dep_constant | dep_constant | dep_constant | dep_constant |
| G07 a covariate constant | res ok | res ok | res ok | res ok | res ok | res ok |
| G08 perfectly collinear covariates | res ok | res ok | res ok | res ok | res ok | res ok |
| G09 a factor with one level | res ok | res ok | res ok | res ok | res ok | res ok |
| G10 a factor with 50 levels | res ok | res ok | res ok | res ok | res ok | res ok |
| G11 more parameters than rows (4 rows, the outcome varying, every level of the factor) | too_few_observations | fe_no_df | too_few_observations | re_no_within_df | be_too_few_units | too_few_observations |
| G12a a covariate times 1e8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12b a covariate times 1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12e a covariate times -1e-8 | res ok | res ok | res ok | res ok | res ok | res ok |
| G12c the outcome times 1e8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G12d the outcome times 1e-8 (limits too) | res ok | res ok | res ok | res ok | res ok | res ok |
| G13a a covariate stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13b a covariate stored as text holding words | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G13c a numeric outcome stored as text holding numbers | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore | jmvcore |
| G14a weights all zero | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14b weights all negative | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G14c weights all missing | no_rows | no_rows / weights_se_not_allowed | no_rows / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | no_rows / weights_se_not_allowed |
| G15a names with spaces | res ok | res ok | res ok | res ok | res ok | res ok |
| G15b names with punctuation | res ok | res ok | res ok | res ok | res ok | res ok |
| G15c names with non-English letters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15d names of 60 or more characters | res ok | res ok | res ok | res ok | res ok | res ok |
| G15e R keywords as names (if, TRUE, NA, function, else) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15f names R would make the same (x 1 and x.1) | res ok | res ok | res ok | res ok | res ok | res ok |
| G15g names of the code's internal columns | res ok | res ok | res ok | res ok | res ok | res ok |
| G15h the outcome also as a covariate | interval_fit | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15i the cluster variable also as a covariate | res ok | variable_repeated | variable_repeated | variable_repeated | variable_repeated | variable_repeated |
| G15j the weight variable also as a covariate (weighted) | res ok | res ok / weights_se_not_allowed | res ok / weights_se_not_allowed | weights_estimator_not_allowed | weights_estimator_not_allowed | res ok / weights_se_not_allowed |
| G16 the outcome an exact linear function of the covariates (1 + x1 + 2 x2) | interval_fit | res ok | res ok | res ok | res ok | res ok |
| C1 a single cluster | n/a / too_few_clusters | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a | too_few_units / n/a |
| C2 the cluster variable all missing | n/a / no_rows | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a | no_rows / n/a |
| S1 interval: every row left-open | bounds_one_side | n/a | n/a | n/a | n/a | n/a |
| S2 interval: every row right-open | bounds_one_side | n/a | n/a | n/a | n/a | n/a |
| S9 panel: the outcome constant within every unit | n/a | dep_no_within | res | dep_no_within | res | dep_no_within |
| S10 panel: three units (as many as the terms of the regression on the unit means) | n/a | res | res | re_too_few_units | be_too_few_units | res |

### R3 part 2 (the click-through items for data edits, 2026-11-12)

**The owner's decisions on the first stop** (the console was locked, so no suite run was made):
- **Deleting a variable:** jamovi keeps a deleted variable in its analysis box, in 2.7.41 and in 28.14. jmvcore's own options check (`OptionVariables`, code `a_is_not_in_b`) then rejects the analysis before the module's `.init()` or `.run()` runs: "Argument 'covs' contains 'x2' which is not present in the dataset". A module cannot catch it. The tables are cleared, so no stale numbers remain. Each item R3 therefore checks, after each deletion, jmvcore's error and that no numbers remain (`empty`); then the variable is removed from its box: for the covariate, a refit without it; for the outcome, the instruction state with no error and no numbers. Confirmed by the owner.
- **The 2.7.41 grid bug:** a candidate jamovi report, J2 (Section 5), not filed. The runner keeps its workaround (the grid scrolled to its top left before a filter is added).
- **Page errors** (jamovi's own uncaught client exceptions, logged by the runner) are reported, not treated as failures.

**Item R3** (one per item file; the runner's actions `add_rows`, `delete_column`, `filter`, `filter_active`, the check `empty`; `expected.R`'s `append_rows()` and `keep_rows()`; `uitest/README.md`): x1 renamed "x one" (panel: income_k, "income k"); three rows typed below the last one; the filter `` `x one` > 0 `` (panel: `` `income k` > 50 ``) on, then off; x2 (panel: debt_ratio) deleted, then removed from Covariates; the outcome (intreg: both bounds) deleted, then removed from its box. Every number is checked against an estimator call on the edited data.

**The runner check, 2.7.41 (2026-11-12, stopped at the first failure):** the whole OLS item file, 23 items, 14.2 min: 282 checks, 281 passed, 1 failed; 0 page errors; AppData restored identical. Item R3 passed all 8 steps (46 checks). The failure is item 19, step 2 ("every weight 0"): the item still expects the old `no_rows` text, and the module now gives the weights message added in R3 part 1's second round (`26f02f5`, `layer_common.R`): "No row has a usable probability weight: in every row with complete data, 'w' is zero, negative or missing. Probability weights must be positive and non-missing." It is the only item in the 11 files that expects the old text. Not changed: the owner decides. The R3 items of the other files, the 28.14 runs and the J2 probe in 28.14 were not run.

**The owner approved updating item 19's expected text** (the only stale text: a check of every message R3 changed against the 11 item files, the README, the specs and the tests found no other). **The runs, 2026-11-12, on the console, with the display held and AppData restored identical afterwards:**
- the runner check, the whole OLS item file in 2.7.41: 23 items, 282 of 282 checks, 14.2 min;
- the R3 items of all 11 files in 2.7.41: 88 steps, 498 of 498 checks, 19.8 min;
- the R3 items of all 11 files in 28.14: 88 steps, 498 of 498 checks, 19.9 min;
- page errors: 0 in each of the three runs; no helper gap over 2 s, no screenshot failure.

**The J2 probe in 28.14, without the workaround (for the record):** with the grid scrolled to its right end, adding the filter `` `x one` > 0 `` threw the same errors as in 2.7.41 (8 in `setCells`, 3 in `reshape`, all in the main window), and from the second "on" the analysis kept N 2000 while the status bar counted 1,016 rows filtered; the next switch did not take, and jamovi did not quit cleanly. So J2 reproduces in 28.14. A first probe whose grid was not scrolled (the rename left it at the left edge in 28.14) showed no error.

### R4 result (repository and validation hygiene, 2026-11-12)

**Status: done,** with R0-D6 (a) and R0-D15 (b). Committed on `dev-1.0`, not pushed.

**O3, `.gitattributes`:** `R/*.h.R text eol=lf` and `jamovi/*.yaml text eol=lf`. `git add --renormalize .` staged no file but `.gitattributes` itself, so no blob changed; the 45 files were then checked out again with LF. A fresh build in a clean clone leaves `git status` clean: a clone of `1279b1b` with `core.autocrlf=true` checked out all 45 files with LF and listed nothing; `jmc --build` (no install; 33.6 s) rewrote the 11 `R/*.h.R` files and `0000.yaml` and wrote the `.jmo`; `git status` still listed nothing.

**O4, the ado folder:** `validation/stata_ado_lib.do`, which do-files 19, 21, 21a, 21b, 22 and 28 include, sets `adodir` from the environment variable `RAIDERMETRICS_STATA_ADO`, or, when it is unset, `%USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado`, and puts it first on the ado-path. Documented in the README ("For developers"), CONVENTIONS 7 (with a decision-log row), ORDINAL_SPEC's install section and CLAUDE.md. No other do-file names an ado path: the exploration do-files' `%USERPROFILE%` lines are their own output folders.

**O5, the version checks:** `rm_check_ado` in the library stops a do-file unless the command's `.ado` file is read from the ado folder and has the SHA-256 ORDINAL_SPEC records: gologit2 in 19, 21, 21b and 22, oparallel in 19 and 22, as `brant.ado` has been checked since 2026-11-03. Do-file 19 no longer installs a missing gologit2 or oparallel from SSC, which serves only its latest version. Tested in Stata batch mode with a scratch do-file: the recorded files pass; a changed `gologit2.ado` first on the ado-path stops with code 9 ("has SHA-256 ..., not the recorded ...: another version of gologit2"); the file read from another folder stops with 601; a missing command stops with 601; `RAIDERMETRICS_STATA_ADO` written with backslashes and a trailing backslash gives the default folder.

**C3:** do-file 21b's unused `ebrant` removed (it was never called; 21 and 21a keep their own).

**R0-D15 (b):** M0's nine evidence scripts (`m0_*.R`), the `probitparam` reproduction (`probitparam_example.do`) and the five `dbg293` scripts copied into `validation/exploration/`, each with a note naming the scratch folder it was written and run in; their outputs, scratch library and the report draft stay outside. The Windows user name in two paths (`dbg293.do`, `dbg293stata.R`) became `%USERPROFILE%` forms. Each file was scanned before the commit (below).

**The rerun** (into a scratch folder named by `RAIDERMETRICS_REF_DIR`, one at a time, `RAIDERMETRICS_STATA_ADO` unset): 19 1.1 min, 21 15.5 min, 21a 9 s, 21b 6.0 min, 22 21.4 min, 28 9.5 min.
- **Values:** every value and every label of the 18 data files is exactly equal to the committed one: do-file 19's two files (18,000 and 12,108 values), do-file 28's three (96,000, 53,370 and 19,985; the 21 timing rows of `28_stata_multinomial_results.dta` excepted, as MULTINOMIAL Section 4 allows), and the 13 Stata references of do-files 21, 21a, 21b and 22 (1,810,382 values). No reference changes; none is byte-identical, the differences being the header timestamps, the padding and the references' dated notes (ORDINAL Section 4).
- **Logs:** each reaches its closing line; the only error line is do-file 19's `r(2000);`, as committed. Every other differing line falls in the classes of ORDINAL and MULTINOMIAL Section 4 or follows from this change: the log's path, times and save messages (re-wrapped by the scratch path's length); each committed log's `local adodir` line (Section 3.1); the echoed lines of the library and the checks, with the check lines they print, and, in 21b, the removed `ebrant`; the folder `which brant` reports and the `brant` check of 2026-11-03 in 21a (its committed log predates that check); the names of Stata's temporary variables in 22's `nlcom` expressions; and the run times do-file 28 prints, with their padding. A strict comparison, which joins wrapped lines, masks those classes and drops the explained code, leaves no other difference.
- **The serial-number scan** (CONVENTIONS 7), over the seven batch logs (the six do-files and the test): the serial number and both banner lines are in no file of the working tree (11,796 files, the copied scripts included), no scratch file, none of the 241 revisions, and no commit message or identity. The licensee and organization appear only where the owner is named as the author. The batch logs were deleted.

### R5 result (the `foreground` column, 2026-11-13)

**Status: done as documentation only,** the owner's choice of 2026-11-13. The runner's code is unchanged and no jamovi run was made. The runtime change proposed after R4 (three new `monitor.csv` columns, a per-step check and a summary count) was declined: it would change no conclusion, and it would put a runner change in front of the gate. Committed on `dev-1.0`, not pushed.

**What the two columns record:**
- **`foreground`** is read every second by the session helper (`uitest/lib/session.ps1`): `GetForegroundWindow()`, then `GetWindowThreadProcessId()`, then the process name. It names the process that owns the operating system's foreground window, so it is correct by construction.
- **`win_focused`** is Electron's `BrowserWindow.isFocused()`. It is what `ensureFocus()` (`uitest/lib/jamovi.mjs`) tests before every action, and it can be true while another program is in front. When it is false, the runner calls `show()`, `moveTop()` and `focus()` and waits for it to become true. Windows usually refuses a background program's request to take the foreground, so that can satisfy `isFocused()` without putting jamovi in front.
- **Why the runs never depended on either:** Playwright sends clicks and keys to the page through the DevTools protocol, not the operating system, and every clipboard copy is read back and compared with what jamovi wrote.

**The evidence**, read from each run's `monitor.csv` and `run.log`:
- the gates' copies are in `jamovi_dev\reports\2026-11-10_I6_evidence`, `2026-11-10_P6_evidence` and `2026-11-11_P6b_evidence`;
- the development runs are in `uitest/results/`;
- "step rows" are the rows taken during an item's steps, leaving out its launch rows;
- times are UTC.

| Run | Started from | Step rows | `foreground` in step rows | `win_focused` true / false in step rows | "focus:" lines |
|---|---|---|---|---|---|
| I6 gate, 2.7.41, 2026-11-10 02:14 to 04:30 | Windows Terminal | 1,291 | `WindowsTerminal` in all | 1,102 / 17 | 0 |
| I6 gate, 28.14, 2026-11-10 04:35 to 06:54 | Windows Terminal | 1,308 | `WindowsTerminal` in all | 1,129 / 19 | 0 |
| P6 gate, first 2.7.41 run, 2026-11-10 23:04 to 01:03 | VS Code | 1,124 | `Code` in all | 975 / 21 | 0 |
| P6 gate, second 2.7.41 run, 2026-11-11 02:17 to 04:52 | the `tscon` prompt left open (PANEL_SPEC finding 10) | 1,453 | `cmd` in all | 1,274 / 22 | 2 |
| P6b gate, 2.7.41, 2026-11-12 00:25 to 03:04 | the Claude desktop app | 1,517 | `claude` in all | 1,294 / 25 | 0 |
| P6b gate, 28.14, 2026-11-12 03:09 to 05:50 | the Claude desktop app | 1,537 | `claude` in all | 1,328 / 25 | 0 |
| Development runs, 2026-11-11 20:19 to 21:44 (8 runs, both series) | VS Code | 714 | `jamovi` in 682; `Code` in 32 | 650 / 2 | 0 |
| R3 part 2's runs, 2026-11-13 02:36 to 04:00 (4 runs, both series) | VS Code | 651 | `jamovi` in 637; `Code` or `claude` in 14 | 602 / 0 | 0 |

The rest of each run's step rows have no `win_focused` value: the frame test came back without one.

**What the evidence shows:**
- **In the gates, another program held the foreground from start to end,** while `win_focused` read true in most rows. That other program was the one the gate was started from, or, in P6's second run, the Command Prompt left open after `tscon`.
- **P6's two "focus:" lines** (02:52:25 and 02:52:29, before `compute`) are Electron reporting that the window had lost the focus. The runner brought it back to `isFocused()`, and `cmd` stayed in front.
- **In the development runs, jamovi took the foreground at most steps.** Why it did there and not in the gates is not known. Windows' foreground-lock rules are a plausible cause; that is not confirmed and was not tested.
- **Two statements in R4's report were inexact.** It said 492 step rows of "today's three runs" named jamovi, with VS Code only at launch and quit, and that P6's second run had no "focus:" line. The table above gives the counts.

**Documents corrected:**
- CLAUDE.md's "UI suite" paragraph ("Before every action"), and its "Before 1.0.0" item, closed with the reason;
- `uitest/README.md` ("Outputs");
- PANEL_SPEC Section 6, "P6b result", finding 7: its inference was backwards.

The code comment in `uitest/lib/session.mjs` that says `win_focused` and `foreground` both show another program in front was left as it is, since this phase changes no runner file.

**The recorded versions of gologit2 and oparallel (an addition to R4, the owner, 2026-11-13).** Do-file 19 no longer installs from SSC, so the README ("For developers") and ORDINAL_SPEC ("Installing the commands on a new machine") now say where to get the recorded versions.
- **SSC itself:** on 2026-11-13, SSC still served exactly the recorded files. All 11 `.ado` hashes matched for gologit2 3.2.8 (Distribution-Date 20250822) and oparallel 1.0.9 (20190613).
- **The dated SSC archive:** the daily snapshots of SSC kept by the `ssc-ng/archive` repository on GitHub (formerly `labordynamicsinstitute/ssc-mirror`, archived on 2026-09-24). Its tag `2026-11-12` has every file both packages list, and all 11 recorded `.ado` hashes match. `net install` from that tag gives the recorded versions after SSC moves on. This was checked by downloading the files each `.pkg` lists and hashing them; `net install` itself was not run in Stata.
- **The packages' authors:** neither author's own site offers another source. Richard Williams's Stata package list (`stata.toc`) does not include gologit2, and Maarten Buis's oparallel page sends readers to `ssc install oparallel`.
- **No third-party `.ado` file is committed.** Whether they may be redistributed is a licensing question the owner keeps.

### R6 result (release step 1 for 1.0.0, 2026-11-13)

**Status: done,** with the owner's changes of 2026-11-13. Committed on `dev-1.0` and pushed for the gate (the report gives the commit); `main` is untouched and nothing is tagged.

**The version:**
- 1.0.0 in `DESCRIPTION` and `jamovi/0000.yaml`, which is dated 2026-11-13. `jmvtools::prepare()` then changed only the version line of each `R/*.h.R` and the version and date of `0000.yaml`.
- **All eleven analyses are version 1.0.0** (the owner): R3 changed every analysis's results for some input, though no result on the validated data moved. NEWS says so.

**NEWS 1.0.0:**
- the edge cases (R3), by analysis;
- the analysis versions;
- the R equivalents (R2), the README and DESCRIPTION (R1);
- where to get the Stata commands, and the ado folder and its checks (R4);
- the UI suite's data-edit items (R3 part 2);
- the series tested.

Nothing about the repository's address or going public (R9).

**The README:**
- the version (L33, L284);
- the test suite's counts: 1,209 tests and 82,385 expectations, from the last full run (`ca6b42d`; no test or `R/` file changed since);
- the multinomial logit in the list of R code;
- the UI suite's 4,531 checks per series, which the gate confirms;
- the Stata commands' sources;
- one citation fix (below).

**CLAUDE.md:**
- `test_local()`'s expected time (about 50 min);
- the 1.0.0 gate's length;
- a full UI run per series (about 3 h).

**Follow-ups to R4 and R5 (the owner, 2026-11-13):**
- **The two `net install` commands** from `ssc-ng/archive`'s tag `2026-11-12` were run in Stata 19 batch mode into a scratch ado folder. Both reported "installation complete" with no error line. All 11 `.ado` files have the SHA-256 ORDINAL_SPEC lists, and the tools folder is untouched. The batch log was scanned and deleted.
- **SPost13's exposure is documented** in ORDINAL_SPEC and the README:
  - its own site serves only the latest version;
  - it is not on SSC;
  - on 2026-11-13 the site still served the five recorded files, and so did the Internet Archive's captures of 2026-06-11 (all five hashes match);
  - the files are not committed;
  - the references stand without a rerun.
- **One finding: do-file 28 checks only where `mlogtest` is read from, not its hash.** The documents now say so; the do-file is unchanged.
- **`uitest/lib/session.mjs`:** the comment on `foreground` and `win_focused` corrected (a comment only).

**The README's citations, checked against primary sources** (Section 1.12):
- **Sources:** Crossref's DOI records, the publishers' pages where reachable, Stata's manuals, Springer's abstract, and Statistics Canada's PDF of Bell and McCaffrey. JSTOR, Wiley, ScienceDirect and SAGE refused automated access, so the content of those papers was not read.
- **Correct:**
  - Papke and Wooldridge (1996), *Journal of Applied Econometrics* 11(6), 619 to 632;
  - Wilson (2015), *Economics Letters* 127, 51 to 53;
  - Cheng and Long (2007), *Sociological Methods & Research* 35(4), 583 to 600, with the quotation word for word (in the abstract Crossref holds);
  - McDonald and Moffitt (1980), *Review of Economics and Statistics* 62(2), 318 to 321, and del Castillo (1994), *Annals of the Institute of Statistical Mathematics* 46(1), 57 to 66: their bibliographic data;
  - the attributions to Swamy and Arora with Baltagi and Chang's unbalanced form (`xtreg, re sa`, by Stata's [XT] xtreg), Mundlak, Breusch and Pagan (with Baltagi and Li's form), Hausman, Brant, Vuong, Small and Hsiao, and Bell and McCaffrey.
- **Wrong, and corrected:** the README's known behaviors called `brant` "Stata's" twice; it is SPost13's command (the other passages already said so).
- **Unconfirmed, reported and left unchanged:**
  - that Stata refuses the Vuong test "following Wilson (2015)": Stata's note says only that "recent work has shown" the test inappropriate, and names no one;
  - "Cragg's test": the test is usually credited to Lin and Schmidt (1984), *Review of Economics and Statistics* 66(1), and Cragg (1971) proposed the model;
  - del Castillo's threshold of 1 for the coefficient of variation: the abstract states a condition in terms of it, but not the value;
  - the content of McDonald and Moffitt's decomposition, Olsen's concavity, McFadden's pseudo $R^2$, Papke and Wooldridge's functional-form tests, and Wooldridge's auxiliary regression for the robust Hausman test (papers or books not reached).
- **The specifications are untouched,** although the check closes TOBIT_SPEC's open note on McDonald and Moffitt's journal details (L2373) for the next documentation pass.

**The gate's estimate, from every script's recorded run time:**
- Most of each pipeline's times are from its last full rerun:
  - linear, binary, ordered R scripts and multinomial: 2026-11-02;
  - fractional: 2026-11-01;
  - count: C6;
  - zero inflation: Z6;
  - Tobit: I6;
  - panel, 61, 67 and the validation library: P6b;
  - the six ordered and multinomial do-files: R4.
- The four evaluator libraries (38a, 45a, 50a, 57a) run inside the do-files that call them.

| Part | Recorded time |
|---|---|
| Validation library | 1.7 min |
| `test_local()`, pinned (R3, `ca6b42d`) | 47.8 min |
| Builds and installs (P6b) | 2.7 min |
| UI suite, 2.7.41: P6b's 161.5 + R3's items 19.8 | 181.3 min |
| UI suite, 28.14: P6b's 164.0 + R3's items 19.9 | 183.9 min |
| Linear, 00 to 11 | 1.0 min |
| Binary, 12 to 18 | 7.9 min |
| Ordered, 19 to 27 (25: 91.9, 26: 120.9) | 262.7 min |
| Multinomial, 28 to 35b (30: 93.2, 35: 259.4 with 16 workers, 35b: 34.4) | 449.4 min |
| Fractional, 36 to 43 | 60.9 min |
| Count, 44 to 49 | 20.1 min |
| Zero inflation, 50 to 55 (54: 295.3, 55: 72.3) | 377.2 min |
| Tobit and truncated, 56 to 61 | 10.7 min |
| Interval, 62 to 67 | 3.3 min |
| Panel, 68 to 73 | 3.1 min |
| **Sum** | **1,614 min (26.9 h)** |
| Clone, comparisons, scans, snapshot and restore | about 20 to 40 min |
| **The gate** | **about 27 to 28 h** |

**The parts in the gate's order:**
- setup, about 10 min;
- `test_local()`, about 50 min;
- the UI block, about 6.2 h, at the console with the computer untouched;
- the pipelines, about 20 h, during which light use is fine.

**How far the estimate can move:**
- **Shorter:** scripts 00 to 43 were timed before the pinning rule of 2026-11-04.
- **Longer:**
  - script 35 has taken as long as 280.8 min;
  - script 34 took 67.5 min alongside other jobs;
  - older Stata times for 21, 22 and 28 were about twice R4's;
  - `R/` changed at R3, and the scripts that load the package have not been timed since.

**The UI suite's expected counts per series:** 264 items and 4,531 checks.
- Each file gains item R3: 46 checks, 38 in ordreg's file (R3 part 2's runs).
- So the files hold:
  - ols 23 items, 282 checks;
  - binreg 18, 252;
  - ordreg 25, 402;
  - mnreg 26, 477;
  - fracreg 23, 389;
  - poissonreg 32, 645;
  - nbreg 33, 631;
  - tobitreg 18, 349;
  - truncatedreg 17, 229;
  - intreg 24, 429;
  - panelreg 25, 446.

### R7 result (the 1.0.0 gate, 2026-11-13 and 14)

**Status: passed,** after the owner's decision on one file (below). The gate ran from a fresh clone of `9d3cf3a` (`dev-1.0`) in `jamovi_dev\raidermetrics_r7`, from 15:10 on 2026-11-13 to 13:23 on 2026-11-14 (local), **22.2 h** against R6's estimate of about 27 to 28 h. The clone committed nothing, pushed nothing, and was clean after every script.

**Setup:**
- jamovi 2.7.41.0 and 28.14.0.0 installed, nothing else.
- The owner was at the console in person, so there was no `tscon`.
- The validation library: 75 of 75 packages in 82.8 s, in a new folder; the main libraries unchanged.
- jmvcore 2.7.35.

**`test_local()`, pinned:** 1,209 tests, 82,385 expectations, 0 failed, 0 errors, 8 skipped, 0 warnings; empty stderr; 38.7 min.

**The UI block:**
- **Both series PASS:** 264 items and 4,531 of 4,531 checks each, 180.5 min (2.7.41) and 183.7 min (28.14).
- 0 page errors and 0 screenshot failures in each series. 1,678 changes paced in each.
- **The installs:** 54 entries in each 2.7.41 `.jmo`, 55 in the 28.14 one (with `README.md`). Only `R/raidermetrics` under `R/`, and no development-only file.
- **`%APPDATA%\jamovi`:** the restore was identical to the snapshot, and a second comparison at the very end was identical too.
- **`awake.csv`:** 15,863 rows, every one showing session 1, Active, Console, desktop `Default`, LogonUI `False`.

**The pipelines:** 87 scripts in 10 pipelines, 883.9 min (14.7 h) against the recorded 20.0 h.

| Pipeline | Wall (recorded) | Files | Identical | Equal in value | R3 | Logs | Outside |
|---|---|---|---|---|---|---|---|
| Linear | 0.8 min | 32 | 15 | 13 | 0 | 4 | 0 |
| Binary | 7.4 min | 36 | 15 | 17 | 0 | 4 | 0 |
| Ordered | 111.8 min (262.7) | 73 | 46 | 18 | 4 | 5 | 0 |
| Multinomial | 321.9 min (449.4) | 52 | 27 | 17 | 5 | 3 | 0 |
| Fractional | 42.4 min (60.9) | 47 | 28 | 14 | 2 | 3 | 0 |
| Count | 14.3 min (20.1) | 33 | 25 | 5 | 1 | 2 | 0 |
| Zero inflation | 369.0 min (377.2) | 41 | 35 | 3 | 1 | 2 | 0 |
| Tobit | 10.5 min (10.7) | 36 | 26 | 7 | 1 | 2 | 0 |
| Interval | 3.2 min (3.3) | 32 | 25 | 4 | 1 | 2 | 0 |
| Panel | 2.6 min (3.1) | 72 | 62 | 7 | 0 | 2 | 1 |
| **Total** | **883.9 min** | **454** | **304** | **105** | **15** | **29** | **1** |

- **The scripts' own checks:** every judged comparison inside the scripts passed. Every Monte Carlo indicator file is byte-identical to the committed one.
- **The R3 class** (as first written: 1e-10 relative, or 1e-12 absolute where the committed value is 0): the 15 files in it differed by at most 6.6e-13 relative (27's text cell), and by at most 9.3e-14 elsewhere.
- **The serial-number scan:** 0 hits for the serial number and both banner lines in the working tree, the scratch folders, 245 revisions, the commit messages and the identities. The licensee and organization appear only as the author.

**The decision (the owner, 2026-11-14): `73_coverage_mc_panel_stats.csv` accepted as equal in value.**
- **What was outside:** 10 cells of its `pkg` column, 5 `cre_model`/`cre_cluster` pairs. Their relative differences run from 1.08e-10 to 4.96e-10, and their absolute differences are at most 4.3e-12.
- **Why they are rounding:**
  - they are correlated-random-effects coefficients on Mundlak means whose estimates in those replications happen to be near zero (0.0008 to 0.029);
  - in every cell the rerun is as close to the R reference as the committed value, or closer;
  - the indicators, failures and summary are byte-identical;
  - script 73 reports 0 statistics outside its rule.
- **The R3 class** was then restated (CONVENTIONS 7, "Rerun comparisons"). Under the restated rule, 8 of the 10 cells pass. The pair at file lines 13588 and 13594 does not (4.29e-12 against a bound of 1.87e-12), and stands on the decision.

**The judgments, accepted by the owner:**
- **J1:** script 30b's stderr held only R's "50 or more warnings" line, and was treated as documented. The diagnostic rerun found 536 VGAM warnings and byte-identical outputs (MULTINOMIAL Section 4).
- **J2:** `27_r_readme_defaults.csv` row 40, a text cell holding four numbers, compared number by number.
- **J3:** the log checker's "printed run time" class. It reclassifies differing lines only when, with the seconds masked, the committed and rerun lines are the same multiset.

**The documentation findings, all closed at R8:**
- **D1:** scripts 00 to 11, 17 and 24 do not source `r_validation_lib.R`, though CLAUDE.md said every script did. Recorded as a known gap.
- **D2:** do-files 30 and 31 print run times too (Section 4, "What R7 reruns").
- **D3:** 30b, 34 and 35b write R's warning summary to stderr by design (CLAUDE.md, MULTINOMIAL Section 4).
- **D4:** stale recorded times, below.
- **D5:** the R3 class near zero and in a text cell: restated in CONVENTIONS 7.
- **D6:** script 35's own worker pool (CLAUDE.md, "Monte Carlo in parallel").
- **D7:** a helper silence inside one step goes unseen (CLAUDE.md, "UI suite").

**The stall (D7).** In the 28.14 run the session helper was silent for 18.38 s, ending 03:43:37 UTC on 2026-11-14, wholly inside fracreg item 15, step 1. `hold_awake.ps1` stalled the same 18 s, so the stall was machine-wide in PowerShell. Node kept time. The session was the same before and after, and no check fell inside the silence, so the run went on and passed. The runner was not changed (the owner).

**The times (D4), recorded against measured:**

| Part | Recorded (R6) | R7 |
|---|---|---|
| `test_local()` | 47.8 min | 38.7 min |
| UI suite, 2.7.41 and 28.14 | 181.3 and 183.9 min | 180.5 and 183.7 min |
| Ordered (25, 26) | 262.7 min (91.9, 120.9) | 111.8 min (33.2, 33.1) |
| Multinomial (30, 35, 35b) | 449.4 min (93.2, 259.4, 34.4) | 321.9 min (51.1, 198.0, 11.8) |
| All scripts | 20.0 h | 14.7 h |
| The gate | about 27 to 28 h | 22.2 h |

ORDINAL and MULTINOMIAL Section 4 now carry the R7 times script by script. The other pipelines were within a few minutes of their records.

The gate's full report and evidence are outside the repository, in `jamovi_dev\reports\` (`2026-11-14_1323_R7.md` and the folder `2026-11-14_R7_evidence`).

### R8 result (release step 3 for 1.0.0, 2026-11-14)

**Status: done.** Committed on `dev-1.0`; `main` fast-forwarded to it and tagged `release-1.0.0`; `main`'s 2.7.41 build installed. The pushes were approved by the owner for the private repository, and the report records them. Nothing goes public before R9.

**The regenerated outputs.** The 16 files the gate placed in the R3 class or accepted were copied from the gate's scratch folder into `validation/output/`, byte for byte:
- `25_coverage_mc_ordinal_tests.csv`, `26_mc_ordinal_npo_designA_size.csv`, `26_mc_ordinal_npo_tests.csv`, `27_r_readme_defaults.csv`;
- `34_coverage_mc_multinomial_size.csv`, `_size_x4.csv`, `_tests.csv`, `35_mc_multinomial_probit_tests.csv`, `35b_mc_multinomial_logit_b_tests.csv`;
- `42_coverage_mc_fractional_fits.csv`, `43_mc_fractional_probit_fits.csv`;
- `49_coverage_mc_count_stats.csv`, `54_coverage_mc_zi_stats.csv`, `61_coverage_mc_tobit_stats.csv`, `67_coverage_mc_interval_stats.csv`, `73_coverage_mc_panel_stats.csv`.

Details:
- Each copy's SHA-256 equals the gate's file. All are LF, and `*.csv` is `eol=lf`, so the committed blobs are the same bytes.
- No reference, data or other file changed.
- No hash record covers `validation/output/`.
- No test or other validation script reads these files.
- Under the restated rule (CONVENTIONS 7) every differing value of the 15 R3 files passes, and 18,860 of 73's 18,862; the two others stand on the owner's decision (R7 result).

**The documents:**
- CONVENTIONS 7, "Rerun comparisons", with a decision-log row: the value classes and the restated R3 class.
- CLAUDE.md: D1, D3, D4, D6 and D7, and the gate's times.
- MULTINOMIAL Section 4: 30b's warnings reaching the summary line (J1) and the R7 times.
- ORDINAL Section 4: the R7 times.
- This plan:
  - D2;
  - R9 without the macOS check (the library's multi-platform builds; Section 4.1, R0-D13);
  - the owner's possible student beta test before the submission;
  - the R7 result.

**The README** (R6's citation check):
- **Vuong:** Stata's note names no one, and Wilson (2015) shows why the test is inappropriate; Stata's reason is no longer attributed to Wilson.
- **Cragg:** "Cragg's test" became a likelihood-ratio test of Tobit against Cragg's (1971) two-part model, as TOBIT_SPEC computes it (probit plus truncated regression).
- **del Castillo:** the threshold of 1 softened to what the abstract supports. del Castillo (1994) gives the conditions in terms of the coefficient of variation, and the value 1 is the module's own derivation (TOBIT_SPEC Section 1). The paper itself was not read.
- **The code blocks** of the R-equivalent sections are unchanged.

**Tests, after the edits:** the 10 R-equivalent test files and the two hash tests, pinned, in the main clone. 21 tests, 10,086 expectations, 0 failed, 0 errors, 0 skipped, 0 warnings, empty stderr, 7.1 min.

**For R9** (the owner's decisions): the no-reply address, the privacy items, and whether to run a short student beta test before the submission. Nothing in R8 depends on them.

### R8b result (syntax mode in plain R, 2026-11-14)

**Status: done.** Committed on `dev-1.0`, with `main` fast-forwarded to it. `release-1.0.0` stays at `44981d7`, since the module's code did not change: R8b added a test, its helper and documentation.

**What syntax mode is.** In jmvcore 2.7.35, `Analysis$asProtoBuf()` adds a results element named `syntax` with `preformatted = self$asSource()`. `asSource()` returns `"<package>::<analysis>("` followed by `private$.asArgs()`: `data = data` and every option whose value differs from its default.

**What the UI suite already did.** 14 items run the call syntax mode shows (`uitest/run_syntax.R`), in both series at every full run:
- ols 11 and 21;
- binreg 15;
- ordreg 16;
- mnreg 21;
- fracreg 14;
- poissonreg 16 and Z12;
- nbreg 16 and Z12;
- tobitreg 16;
- truncatedreg 16;
- intreg 17;
- panelreg 21.

Each item copies the call from jamovi's syntax panel and runs it with `Rscript`. But that run:
- loads the package from the clone with `pkgload::load_all()`, in the main R library, not a fresh one;
- reads the `.omv` with the suite's own reader (`uitest/read_omv.R`);
- compares the item's chosen numbers with their sources to 1e-8 relative, not every table.

**The round trip** (`tests/testthat/test-syntax-roundtrip.R`, with `helper-syntax-roundtrip.R`):
- **The library:**
  - a new library in the session's temporary folder;
  - raidermetrics installed into it from the source with `R CMD INSTALL`;
  - jmvcore 2.7.35, R6, rlang, jsonlite and base64enc copied from the library they are installed in. That is the closure of jmvcore's and R6's Depends, Imports and LinkingTo, computed from the installed packages' DESCRIPTION files, without the base packages R's own library provides (graphics, grDevices, methods, stats, utils).
  - Nothing was downloaded, nothing was installed elsewhere, and the library held nothing else.
- **The cases:** 35 settings of the 11 analyses:
  - each analysis at its defaults with every optional table on (Linear Regression's residual plot, an image, left off);
  - a weighted setting and a clustered one;
  - the zero-inflated Poisson and negative binomial models;
  - Panel Regression's default, which is already clustered by unit, a weighted fixed-effects fit, and random effects with the Mundlak correction and the Hausman test under model-based standard errors.
- **The reference:** each case run in the main session as the generated analysis function runs it, on the bundled `.omv` read as jamovi passes it. Its `asSource()` and every table (`asDF`, through every group and array) were kept.
- **The user's session:** one `Rscript --vanilla` process, `.libPaths()` the new library only (with R's own library of base packages, which R always keeps).
  - It reads each data set with `read.csv()` from its CSV copy in `validation/data/`, which equals the `.omv` in every value: checked for all nine data sets.
  - It sets the factor types the jamovi data set defines (Nominal as `factor()`, Ordinal as `factor(ordered = TRUE)`, with jamovi's level order).
  - It evaluates the generated code, and uses no other raidermetrics function.
  - Every namespace it loaded came from the new library or from R's own library.

**The result: every case ran, and every table is identical.** In each case the user's session gave the same tables, rows, columns and strings as the module's own run, and every number was exactly equal: the largest relative difference was 0 in every case.

| Analysis | Settings (tables compared in each, with rows) | Ran | Largest difference |
|---|---|---|---|
| ols | defaults; weighted; clustered (2, 2) | 3 of 3 | 0 |
| binreg | defaults, all tables; weighted, robust; clustered (8, 8) | 3 of 3 | 0 |
| ordreg | the same three (9, 9) | 3 of 3 | 0 |
| mnreg | the same three (8, 8) | 3 of 3 | 0 |
| fracreg | defaults, all tables; weighted; clustered (7, 7) | 3 of 3 | 0 |
| poissonreg | defaults, all tables; weighted; clustered; zero-inflated (10, 10) | 4 of 4 | 0 |
| nbreg | defaults, all tables; weighted, robust; clustered; zero-inflated (11, 11) | 4 of 4 | 0 |
| tobitreg | defaults, all tables; weighted, robust; clustered (9, 9) | 3 of 3 | 0 |
| truncatedreg | the same three (8, 8) | 3 of 3 | 0 |
| intreg | the same three (10, 9) | 3 of 3 | 0 |
| panelreg | defaults (FE, clustered by unit) with Hausman (7, 5); weighted FE (7, 4); RE, Mundlak, Hausman, model-based (7, 6) | 3 of 3 | 0 |

**The test:**
- **Skips:** it skips, with its reason, when jmvcore, R6 or a dependency is not installed, or when the library cannot be built. It never fails for an environment reason.
- **What it checks:**
  - the library's contents and versions;
  - the user session's library paths and namespaces;
  - every case's tables;
  - that the comparison detects a relative change of $10^{-9}$.
- **On its own:** 1 test, 221 expectations, 0 failed, 39.3 s.
- **No fix was needed in `R/`.**

**The README:** a new section, "Running an analysis in R", before "Using the syntax in R". It covers:
- installing the package: the `install_github` line once the repository is public, and from a copy of the source until then;
- that jmvcore and R6 are its only dependencies, with the five packages they bring;
- that the checks used jmvcore 2.7.35, and CRAN's newer jmvcore was not checked;
- syntax mode, and that the data import must be written by hand;
- a worked example on the bundled binary data, which was run in the fresh library and matched the module.

**PILOT_SPEC:** a one-line note at the acceptance text (L206 and L275): macOS is covered by the jamovi library's multi-platform build ("R8 result"), not by a local install.

**The full suite, pinned, on the final files:** 1,210 tests, 82,606 expectations, 0 failed, 0 errors, 8 skipped (the 8 known), 0 warnings, empty stderr, 47.3 min.

**Cleanup:** `jamovi_dev\r7_gate` deleted, after its 231 kept files were confirmed equal by hash to the evidence in `reports\2026-11-14_R7_evidence\gate`, and the round trip's temporary library deleted. The empty `raidermetrics_r7` folder deleted too: nothing was using it, and it was removed without error.
