# PATCH_1_4_1_SPEC.md: raidermetrics 1.4.1, the clean-room patch

**Status: released on 2026-12-06 as version 1.4.1 (`release-1.4.1`): the gate passed in one run on 2026-12-05 and 06 (Section 13), and release step 3 followed (Section 14).** **The phases:** Q0 (the plan, the interface and the handover), written 2026-12-05 on `patch-1.4` from `release-1.4.0` (`c73d3e9`). The owner settled QD-0 to QD-7 the same day (Section 8), and Q0 then carried out QD-0 and QD-1 (e) and was committed (Section 9). Q1 starts in a fresh session on the owner's word.

*Note (Q3, 2026-12-05):* Q1 to Q3 are done: Q2's result is Section 10, Q3's Section 11, and the gate's instructions Section 12. The gate (Q4) starts from a fresh clone on the owner's word.

*Note (release step 3, 2026-12-06):* the gate (Q4) ran from a fresh clone of `4c14709` on 2026-12-05 and 06 and passed in one run (Section 13; the owner's N1 to N5). Release step 3 followed (Section 14). Q0 to Q4 are done; R9b, which publishes 1.4.1, starts on the owner's word.

| Decision | Subject | Recommendation | Settled |
|---|---|---|---|
| QD-0 | README.md's two R equivalent blocks (new finding) | Rewrite them in Q1 with the functions; a short dirty-side step stubs them first | (a), 2026-12-05: stubbed in Q0; in Q1's scope |
| QD-1 | The Shapiro-Wilk papers, which no open source supplies | The owner supplies them from the Texas Tech library; AS R94's Fortran listing is not read | **(e)**, the owner's, 2026-12-05: compare with R's `swilk.c`; restored with its attribution (Section 3.1) |
| QD-2 | The two legacy tests that require exact equality with released packages | Pre-approve narrowing exactly the affected cells to the R3 numerics class | (a), 2026-12-05 |
| QD-3 | The rerun classes, with the references immutable | References unchanged; `validation/output` replaced by Q2's reruns; new classes recorded | (a), 2026-12-05 |
| QD-4 | Do-file 87 at n = 3 | (a) the exact p-value restated in Q1 from Shapiro and Wilk (1965), with QD-1 (a) | (a), 2026-12-05: the formula from Shapiro and Wilk (1965) or from `swilk.c` |
| QD-5 | Module and R reference written in one session | Written as separate implementations, recorded | as recommended, 2026-12-05 |
| QD-6 | NEWS and the independence statement | As drafted (Section 7), NEW TEXT | NEWS as drafted; the statement in the owner's wording (Section 7); one NEWS line no longer fits QD-1 (e), for the owner at Q3 |
| QD-7 | `PUBLIC_RELEASE_PLAN.md` names `release-1.4.0` | Changed at R9b to `release-1.4.1`, with the owner | noted; R9b changes it later |
| Q2-P2 | Q1's choice 2: probabilities below 2.2251e-308, where 1.4.1 matches 1.4.0 but not Stata (Q2, Part 2) | (a) keep 1.4.1 and record the departure | **(a), with (c) in Q3**, the owner's, 2026-12-05: recorded in Section 5.4 and DIAGNOSTICS_SPEC.md Section 3.5; Q3 adds the three inputs as a test |

## 1. What 1.4.1 changes, and why

**The finding.** The copying audit of 2026-12-05 (`jamovi_dev\reports\2026-12-05_1134_R9-audit.md`) found that two module functions of 1.4.0 follow Stata's own code rather than the published methods: the skewness and kurtosis test of Linear Regression, and the grouping of Binary Regression's Hosmer-Lemeshow test. A third, Shapiro-Wilk above 5,000 rows, could not be classed either way. The same code appears in the R reference scripts 87b and 89b, in two exploration scripts, and in two blocks of the do-files 87 and 89 and their logs. Two specifications quoted Stata's text at length. Q0 found one more place: the R equivalent blocks in `README.md` (QD-0). Nothing is wrong with the results. The issue is where the code came from, before the repositories become public at R9b.

**The owner's decisions (2026-12-05), as the Q0 prompt records them:**
1. **A patch release, 1.4.1,** under standing rule 7: branch `patch-1.4` from `release-1.4.0`. It holds the rewrites, their tests, the documentation of the fix and its NEWS entry. After release it reaches `dev-1.4` by an ordinary merge the owner approves. R9b then publishes 1.4.1, not 1.4.0.
2. **D1 to D3: clean-room rewrites** of `ols_diag_sktest`, the Hosmer-Lemeshow grouping in `binreg_diag_hl` and `ols_diag_swilk_large`, in two sessions. Q0 (this one, the "dirty" side, which has read the third-party code and the audit's evidence) writes an interface specification and removes the old bodies. A fresh session, Q1, which never sees the old code or the third-party code, writes the new ones.
3. **D4, the validation blocks:**
   - the R reference functions (`87b_r_ols_diag.R`: `sk_test`, `sw_test`; `89b_r_binreg_diag.R`: `hl`): clean-room rewrites in Q1, like the module's;
   - the do-file blocks (`87_stata_ols_diag.do`: `dsw`; `89_stata_binreg_diag.do`: `dhltab`): replaced by calls to Stata's own commands wherever a command supplies the numbers the pipeline records; a restatement remains only where no command supplies a number, and is then written in Q1 from the published method;
   - the two exploration scripts (`validation/exploration/v12_r_ols.R`, `v12_r_binreg.R`): their copied blocks are removed, with a dated note in the specifications; they are not rewritten or rerun;
   - logs 87 and 89 are replaced by the rerun's logs (Q2), scanned first.
4. **D5 and D6:** the two quotations (`COUNT_SPEC.md`, the Vuong note; `MULTINOMIAL_SPEC.md`, the `cmmprobit` passage) are paraphrased with their citations.
5. **D7: the full gate** in 1.2.1's form (the whole UI suite in both series, `test_local()`, the stall check), plus pipelines 87, 89 and 94 rerun in lanes, with byte identity except where Section 5 says otherwise.
6. **The independence statement,** for the validation repository's front page at R9b and the README and manual later, gains: "Two diagnostic functions that had followed Stata's code were rewritten from the published methods in 1.4.1."

**What does not change.** No option, table, column, footnote, Notice or rejection. No reference file: nothing under `validation/reference/` is edited, added or removed (hard rule 1). No other estimator or test. Every analysis keeps the version 1.4.0, since none of its options or results changes (CLAUDE.md, "YAML"); the module becomes 1.4.1 in Q3. Files saved under earlier versions open as before.

## 2. The clean-room protocol

**Two sides.**
- **The dirty side** (Q0, and Q2 where it needs the do-files' old blocks): it may read anything. Everything it writes that Q1 reads describes observable behavior and published sources only: inputs, outputs, the returned structure, results at the edges as the tests and references show them, and citations. Never an intermediate quantity, a tolerance, a tie rule, a branch structure or a name from Stata's code or from the earlier functions.
- **The clean side** (Q1): a fresh Claude Code session, started by the owner in this clone on `patch-1.4`, that has not taken part in Q0 or the audit.

**What Q1 reads.** `PATCH_1_4_1_INTERFACE.md` lists it: at its top, what Q1 never opens (Stata's code, other implementations' source, the audit and Q0's report, the earlier code in Git and in every copy, and the passages of this repository that describe it); then what Q1 may read (the interface, this specification, the published sources of Section 3, the tests, the references and data, CONVENTIONS, CLAUDE.md, the rest of `R/` and of `DIAGNOSTICS_SPEC.md`, and the validation libraries named there).

**How Q1 records it.** Q1's report has a section "Sources read": every file and document it opened, with its path, the section or pages, and the clock time, in the order read; and the statement that it opened nothing on the do-not-open list. Q1's commit message carries the same statement. A session that opens a forbidden item by mistake says so at once, stops, and the owner decides (the work may have to be redone in another fresh session).

**How the result is checked.**
- **Against the references:** every test of Section 5 row T-1, and the reruns of 87b and 89b into a scratch folder compared with the committed references (Section 5).
- **Similarity, after Q1's commit (in Q2):** a read-only audit, by an agent or a fresh session that may read Stata's code (standing rule 11 allows an agent for independent read-only work), compares Q1's bodies with `sktest.ado`, `lfit.ado` and `swilk.ado` for what the audit looked for: shared intermediate names, constants beyond the published ones, the same branch structure and statement order. It reports a class (A, B, C) per function, as the audit did.
- **Independence of the R references (QD-5):** Q1 writes each module function and its R reference as separate implementations (for example, one by its own decomposition, the other closer to the manual's notation), and says in its report how they differ. Stata's references remain the independent check.

## 3. The published sources, function by function

Readable means that Q1 can open it on this machine or openly online. The Stata 19 manuals are in `C:\Program Files\Stata19\docs\` (`r.pdf`, `d.pdf`).

| Function | Published sources | Readable | Gap |
|---|---|---|---|
| `ols_diag_sktest`; 87b's `sk_test` | [R] sktest, "Methods and formulas", pp. 2901-2903 (r.pdf PDF pages 2912-2914): every formula and constant, Royston's adjustment and the unadjusted K² included. [R] summarize, "Methods and formulas", p. 3012 (PDF 3023): the moments and the coefficients of skewness and kurtosis. D'Agostino, Belanger and D'Agostino (1990), *American Statistician* 44: 316-321; Royston (1991c), STB-3 sg3.5 | **Yes:** the two manual entries fully specify the test | None |
| `binreg_diag_hl` (grouping and statistic); 89b's `hl` | [R] estat gof, "Methods and formulas", p. 759 (PDF 770), and "Stored results", p. 758: the groups' boundaries from the cumulative counts, N i / G, and the χ² on G − 2 df. [D] pctile, "Methods and formulas", p. 783 (d.pdf PDF 790): the default percentile and `xtile`'s categories, empty ones included. Hosmer and Lemeshow (1980), *Communications in Statistics: Theory and Methods* 9: 1043-1069 | **Yes:** the two manual entries fully specify the groups and the cutoffs | None. Q0 checked that the published definitions, evaluated exactly, give 1.4.0's groups and cutoffs in all 165 cases tried (5 fits × 33 values of G) and in the two few-predictions cases of the tests |
| `ols_diag_swilk_large`; 87b's `sw_test` | Shapiro and Wilk (1965), *Biometrika* 52: 591-611; Royston (1992), *Statistics and Computing* 2: 117-119; Royston (1995), Remark AS R94, *Applied Statistics* 44: 547-551; R's `swilk.c` | **No published paper.** [R] swilk's "Methods and formulas" (p. 3037, PDF 3048) cites these papers and gives no formula. NAG's documentation of `g01ddc` (support.nag.com, 2013) gives W's definition and no approximation. The three papers are behind Springer and JSTOR. AS R94 is mostly a Fortran listing, which is code. R's `swilk.c` (GPL-2 or later) is open | **Settled by QD-1 (e):** compared with `swilk.c` and restored with its attribution (Section 3.1); out of Q1's scope |

### 3.1 Shapiro-Wilk against R's `swilk.c` (QD-1 (e), Q0, 2026-12-05)

**The file.** `src/library/stats/src/swilk.c`, fetched from R's official Subversion at the tag of the installed R, `https://svn.r-project.org/R/tags/R-4-5-3/src/library/stats/src/swilk.c`: 214 lines, 5,870 bytes, SHA-256 `20a9b19182a92bbc68896c21cd3c1d337ce7bb7de34a98bfa8a78de13e27177d`, ETag `"70011//tags/R-4-5-3/src/library/stats/src/swilk.c"`, last changed 2016-01-26. Its header: "Copyright (C) 2000-2016 The R Core Team. Based on Applied Statistics algorithms AS181, R94 (C) Royal Statistical Society 1982, 1995", under the GNU GPL, version 2 or later; translated from the Fortran by f2c and polished by M. Maechler. Q0's copy is in `jamovi_dev\q0_work\swilk_c\`.

**What was compared:** `ols_diag_swilk_large` (`R/ols_diag.R`) and 87b's `sw_test`, as they were at `release-1.4.0`.

**The structure, step by step:**

| Step of `swilk.c` | `ols_diag_swilk_large` | 87b `sw_test` |
|---|---|---|
| n = 3: the coefficient √(1/2) | not reached (n > 5,000) | the same, √0.5 exactly where `swilk.c` writes 0.70710678 |
| m_i = Φ⁻¹((i − 0.375)/(n + 0.25)); `summ2` = Σ m_i² | the same quantity, as Σ(m − m̄)² over all n | the same |
| a1 = poly(c1, 1/√n) + \|m_n\|/√summ2, c1 = (0, .221157, −.147981, −2.07119, 4.434685, −2.706056) | the same constants, in the same nested (Horner) form `poly()` evaluates | the same |
| n > 5: a2 from c2 = (0, .042981, −.293762, −1.752461, 5.682633, −3.582633); `fac` from both corrections; n ≤ 5: one correction | the n > 5 branch | both branches, at n > 5 and n ≤ 5 |
| the other coefficients m_i / fac | the same | the same |
| W as the squared correlation of the sorted data with the coefficients | `cor()`², then log(1 − W) by `log1p` | `cor()`², then `log1p` |
| n = 3: the exact p = (6/π)(asin √W − asin √(3/4)), clipped at 0 | — | the same formula, not clipped |
| 4 ≤ n ≤ 11: γ = −2.273 + .459 n; y = −log(γ − log(1 − W)); mean and log-SD polynomials in n (c3, c4); p = 1e-99 when log(1 − W) ≥ γ | — | the same constants and steps, without the guard |
| n ≥ 12: mean and log-SD polynomials in log n (c5, c6); p the upper tail | the same constants and steps; also returns z = (y − m)/s | the same |

**The differences** are of form, not of method: m over all n where `swilk.c` takes half and doubles; W by `cor()` where `swilk.c` computes 1 − W directly for accuracy near 1; an exact √0.5; no zero-range or sort checks; no guard for log(1 − W) ≥ γ at 4 ≤ n ≤ 11; and the names. `swilk.c` names the two corrections `a1` and `a2`; the module writes `A1` and `A2`, the feature the audit shared with `swilk.ado`, a port of the same AS R94.

**Numerically**, on 36 samples (n = 3, 4, 5, 6, 7, 8, 11, 12, 20, 100, 2,000, 5,000; normal, exponential and t₃ draws, seed 20261205), against `swilk.c` compiled in R 4.5.3 (`stats:::C_SWilk`): `sw_test`'s W within 6.9e-15 and p within 1.2e-11 (relative), and `ols_diag_swilk_large`'s, for n ≥ 12, the same. The script and its output are in `jamovi_dev\q0_work\swilk_c\` (`compare.R`, `compare_out.txt`).

**Result: each follows `swilk.c`'s structure.** Under QD-1 (e), Q0 restored both from `release-1.4.0`, their bodies byte-identical to the tag's, each with a header crediting R's `swilk.c` (The R Core Team, GPL-2 or later, R 4.5.3) and Royston (1995, AS R94). Both are out of Q1's scope. The package's license, GPL (>= 2), is compatible.

## 4. The do-file blocks

**`dsw` (do-file 87).** It writes the block `sw` of `stata_diag_ols.dta`: W, z and p for every spec (bundled, terms, logy, ihsy, diag, big with 6,000 rows, n3, n7, n8, n20). The do-file already runs Stata's `swilk` beside it and writes `swilk`'s `r(W)`, `r(z)`, `r(p)` as the block `x_sw` (reported, not judged). Q0 compared the two blocks of the committed reference at full precision:

| Specs | W | z and p |
|---|---|---|
| bundled, terms, logy, ihsy, diag, big, n20 (n ≥ 12) | bit-identical | bit-identical |
| n7, n8 | bit-identical | 10 to 90 units in the last place (relative difference at most 2.0e-14) |
| n3 | bit-identical | p 1.2e-5, z 8.2e-5 relative: `sw` holds the exact p-value at n = 3, `swilk` its approximation (a documented departure, DIAGNOSTICS_SPEC.md Section 10.1, Q-L3) |

(The do-file's header comment, which expected `swilk`'s float coefficients to differ by about 5e-7, is not borne out in Stata 19.)

**Result:** `dsw` is **replaced by `swilk`** (`r(W)`, `r(z)`, `r(p)`, [R] swilk "Stored results", p. 3036) for every n ≥ 4. At **n = 3** no command supplies the exact p-value: under QD-4 (a) it is restated in Q1 from Shapiro and Wilk (1965) (the interface, Section 7); under QD-4 (b) the block takes `swilk`'s approximation there too.

**`dhltab` (do-file 89).** It writes the block `hltab10` of `stata_diag_binreg.dta`: per group, n, obs1, exp1 and cut, and stops unless the statistic they give equals `estat gof`'s `r(chi2)` within 1e-9 and their number equals `r(m)`. `estat gof, group(10) table` prints the table at display precision and stores only `r(N)`, `r(m)`, `r(df)`, `r(chi2)` and `r(p)` ([R] estat gof, "Stored results", p. 758), so no command stores the table. Stata's own commands do supply each number:

| Number | Command and result |
|---|---|
| each row's group | `xtile` with `nquantiles(10)` on the fitted probabilities ([D] pctile: its categories) |
| cut | `_pctile` with `nquantiles(10)`: `r(r1)` to `r(r9)` ([D] pctile, "Stored results", p. 783); the last group's cut, the largest fitted probability (`summarize`, `r(max)`) |
| n, obs1, exp1 | `summarize` or `collapse` by group: the count, and the sums of the outcome and of the fitted probabilities |

**Result:** `dhltab` is **replaced by `xtile`, `_pctile` and `summarize`**, and the check against `estat gof`'s `r(chi2)` and `r(m)` stays, so every run confirms that `xtile`'s groups are `estat gof`'s. No restatement remains in do-file 89.

Q2 writes both replacements. They are calls to Stata's commands, not restatements, so no clean-room step is needed for them.

## 5. The expected differences

Enumerated before any code, as IMPROVEMENTS_SPEC.md Section 3.5 does. **The R3 numerics class** is |rerun − committed| ≤ 1e-12 + 1e-10 × |committed| (standing rule 8). A rewrite from the same formulas changes, at most, the last digits; a different group, a missing case or a difference outside its class stops the work.

### 5.1 Tests

| # | Tests | Kind of comparison | Expected |
|---|---|---|---|
| T-1 | `test-diag-ols.R`, `test-diag-binreg.R`, `test-ols-r-equivalent.R`, `test-binreg-r-equivalent.R` | Against the committed references (`stata_diag_ols.dta`, `r_diag_ols.rds`, `stata_diag_binreg.dta`, `r_diag_binreg.rds`) and against `shapiro.test()`, by the decision rule (relative 1e-6) | **Unchanged:** pass. The references stay; a last-digit change is far inside 1e-6 |
| T-2 | `test-legacy-1-2.R`, `test-legacy-1-3.R` | The 1.2.0 settings run by the released 1.2.1 and 1.3.0 packages against this tree: **every table's largest relative difference exactly 0** (`syntax_table_diff()`). The ols setting has `normTests` (n = 2,000: the skewness and kurtosis row is rewritten; Shapiro-Wilk there is `shapiro.test()`, unchanged); the binreg setting has `hlTest`, `hlGroups = 5`, `hlTable` | **May fail** in the numeric cells of the Normality table's skewness and kurtosis row, the Hosmer-Lemeshow table and the groups table, by last digits. Clean-room code cannot aim at the earlier code's exact arithmetic. **QD-2** |
| T-3 | `test-diag-headless-1.R` (tolerance 0), `test-diag-auxfit.R` and the SE-type checks of `test-diag-ols.R` and `test-diag-binreg.R` (`identical()`) | Two values of this tree against each other | **Unchanged**, if the new functions are deterministic |
| T-4 | `test-syntax-roundtrip.R` (1e-12), `test-invariance-1-2.R` (`identical()`), `test-image-clearwith.R` | This tree against itself | **Unchanged** |
| T-5 | The edge files `test-edge-diag-linear.R`, `test-edge-diag-binary.R` and their fixture `edge_matrix_diag_expected.csv` | Outcome classes, codes and notes, not values | **Unchanged** |
| T-6 | `test-reference-hashes.R`, `test-bundled-data-hashes.R` | Hashes | **Unchanged** (no reference or bundled data changes) |
| T-7 | `test-ols-r-equivalent.R`, `test-binreg-r-equivalent.R`, the README side | The README's `sktest()` and `hosmer()` (rewritten in Q1, QD-0) against the module, decision rule | Pass, by the decision rule |
| T-8 | The known skips | Count | **Exactly 8**, as now |

### 5.2 The click-through suite

| # | Items | Expected |
|---|---|---|
| U-1 | `uitest/clickthrough_ols.yaml` (the Normality table) and `clickthrough_binreg.yaml` (the Hosmer-Lemeshow and groups tables): checks against the committed Stata references at displayed precision, and against live estimator calls (`u_nr`, `u_nc`) | **Unchanged.** A last-digit change cannot move a displayed value except at an exact rounding tie, which no current value is near (to be confirmed by Q1's targeted values, not assumed) |

### 5.3 The pipelines (Q2's reruns and the gate's), the references immutable

| # | Output | Expected |
|---|---|---|
| P-87a | `sim_diag_*.csv`, `.dta` | **Unchanged** (its existing classes) |
| P-87 | `stata_diag_ols.dta` | Every block but `sw`: every value equal (header timestamp differs, the existing class). `sw`: specs with n ≥ 12 bit-identical; n7, n8: W identical, z and p within the R3 class (Section 4); n3: under QD-4 (a) within the R3 class, under QD-4 (b) p and z differ by 1.2e-5 and 8.2e-5 relative, a documented departure. `x_sw`: unchanged |
| P-87 log | `87_stata_ols_diag.log` | **Replaced** by Q2's log (decision 3), scanned first; the program listing it echoes changes with the do-file |
| P-87b | `r_diag_ols.rds` | Blocks `sk` and `sk_na`: within the R3 class; every other block bit-identical, `sw` included (`sw_test` restored, Section 3.1). The file's byte identity and its `SHA256SUMS` line cannot hold if any value moves; **the committed file stays** (hard rule 1). **QD-3** |
| P-87b | `87b_r_ols_crosscheck.csv` | **Unchanged** (byte identity): its only rows that involve the rewritten code would be Shapiro-Wilk's, and `sw_test` is restored |
| P-87c | `87c_compare_ols_diag.csv` | The rows of `sk` and `sk_na`: `value_r` and `diff` change in the last digits. The rows of `sw` at n3, n7 and n8: `value_s` and `diff` (do-file 87's `swilk` and the n = 3 program). Every row passes (4,792 values) |
| P-89 | `stata_diag_binreg.dta` | `hl10`, `hl5` (from `estat gof`): unchanged. `hltab10`: n and obs1 equal; cut equal (one average of the same two numbers) or within the R3 class; exp1 within the R3 class (a sum taken another way); the check against `estat gof` passes. Every other block equal |
| P-89 log | `89_stata_binreg_diag.log` | **Replaced** by Q2's log, scanned first |
| P-89b | `r_diag_binreg.rds` | Blocks `hl10`, `hl5`, `hltab10`: df, m, n, obs1 equal; chi2, p, exp1, cut within the R3 class; every other block bit-identical; the committed file stays (QD-3) |
| P-89c | `89c_compare_binreg_diag.csv` | Those blocks' rows change in the last digits; every row passes (18,348 values) |
| P-94 | `94_mc_diag_size_power_indicators.csv` | `ind_pkg` and `ind_ref` identical in every row (a flip needs a p-value within about 1e-14 of 0.05). `pkg_a` and `ref_a` of `sk` and `hl`: within the R3 class. Every other value identical, `sw` included (the module uses `shapiro.test()` at n = 300, and `sw_test` is restored). The file's bytes change, since it writes 17 digits |
| P-94 | `94_mc_diag_size_power_summary.csv` | Every rate, count, `agree` (29 of 29 rows) and `in_band` (14 of 14) identical. `largest_p_reldiff` of the rows `sk` (now 0, since module and reference were the same code) and `hl` changes, and must stay within the decision rule (at most 1e-6); the `sw` rows are unchanged |

**The Hosmer-Lemeshow groups at ties.** If the rewrite's groups differ from `estat gof`'s in any reference case (n or obs1 not equal, or a different number of groups), that is a departure for the owner, never an adjusted reference. The references have no tied predictions; the tests' two few-predictions cases do.

### 5.4 A departure from Stata, recorded in Q2 (the owner's decision Q2-P2, 2026-12-05)

| # | Case | Stata 19 `sktest` | 1.4.0 and 1.4.1 | Class |
|---|---|---|---|---|
| D-SK | A probability below 2.2251e-308, the smallest normal double. **The adjusted χ² and its p** for 1416.79 < K² ≤ 1489.05 (Z_c = −Φ⁻¹(exp(−K²/2))). **A single p-value** (skewness or kurtosis) for 37.52 < \|Z\| ≤ 38.46 | Shows "." for the adjusted χ² and p, and 0 for the single p-value. **The cause,** observed by Q2's probe: Stata's `exp()` and `normal()` return 0 below 2.2251e-308 (`exp(-721.8)` = 0, `normal(-38)` = 0), and `invnormal(0)` is missing | Show the computed values, subnormal numbers included, down to 4.9e-324 in R. **These are the mathematically correct values.** On the input with two symmetric outliers at n = 2,600, the module gives χ² 1127.11 and p 1.78e-245, and p_kurt 7.14e-316 | **B against 1.4.0:** the same cells and blanks on Q2's three inputs, the values to the last digits. The departure was already in 1.4.0. A recorded departure against Stata. The single p-values agree with Stata under the decision rule and display alike ("< .001") |

Beyond the bands the module and `sktest` agree, the blanks included. Q2's inputs and the side-by-side values are in its report (`jamovi_dev\reports\2026-12-05_1344_Q2.md`, Part 2). **For Q3 (the owner's (c)):** a test with Q2's three inputs that fixes this behavior: an owner-approved change to `tests/`. The inputs, with x ~ N(0, 1) and e the residuals of `lm(y ~ x)`:
- y normal, with y[1] = 1000 and y[2] = −1000, at n = 2,600 and at n = 3,000, seed 1;
- y exponential, at n = 5,500, seed 3.

DIAGNOSTICS_SPEC.md Section 3.5 carries the same record in a dated note.

## 6. The phases, run times and the gate

| Phase | Work | Where | Run time | Stops |
|---|---|---|---|---|
| Q0 | This plan, the interface, the stubs, the exploration removals, D5 and D6, the dated notes | this clone, `patch-1.4` | about 2.5 h | the owner's decisions (Section 8) |
| Q0, after the decisions | QD-0's README stubs, QD-1 (e)'s comparison and restoration, the documents updated; the Q0 commit and push | this clone | about 30 min | Q1 on the owner's word |
| Q1 | The clean-room rewrite: `ols_diag_sktest`, `binreg_diag_hl`, `sk_test`, `hl`, the README's `sktest()` and `hosmer()` (QD-0) and the n = 3 program (QD-4) (Shapiro-Wilk is restored, Section 3.1); targeted tests (rule 11 from 1.1.0); the legacy tests (QD-2); 87b and 89b rerun into a scratch folder and compared with the committed references (R objects, `identical()` where expected, the R3 class elsewhere, rule 7 from 1.1.0); one full `test_local()` (about 25 min); commit | fresh session | about 3 to 4 h | its report |
| Q2 | Do-files 87 and 89 (`swilk`; `xtile`, `_pctile`, `summarize`; the n = 3 program), a trial rerun (rule 10 from 1.1.0), then 87a, 87, 87b, 87c, 89, 89b, 89c and 94 rerun into a scratch folder in that order (about 15 min serially: the do-files 1.4 min, the R scripts a few minutes, 94 about 9.3 min with 8 workers) and compared under Section 5.3; the serial-number scan; the logs (and outputs, QD-3) replaced; a dated note in DIAGNOSTICS_SPEC.md Section 11.7 for the classes; the similarity audit (Section 2); commit | a session that may read the do-files | about 2 to 3 h | its report |
| Q3 | Release step 1: version 1.4.1 in `DESCRIPTION` and `jamovi/0000.yaml` (dated), `prepare()`, NEWS, README, the full suite, the 2.7.41 build and its listing (hard rule 7), commit, push `patch-1.4` | this clone | about 1.5 to 2 h | its report |
| Q4 | The gate, from a fresh clone of the pushed commit: the setup and preflight, the pipelines 87, 89 and 94 in one lane (about 20 min with the do-files' scan), the stall check with `test_local()`, the full UI suite in 2.7.41 and 28.14 | a new gate folder | about 12.5 to 13 h | GATE DONE, the report |
| Release step 3 | Documentation-only fixes, the gate recorded here; `main` fast-forwarded to `patch-1.4` and tagged `release-1.4.1`; `main`'s build installed; the pushes on the owner's word; then the merge of `patch-1.4` into `dev-1.4`, which the owner approves | this clone | about 1 h | the owner approves the release |
| R9b | Publishes 1.4.1 (`PUBLIC_RELEASE_PLAN.md`, QD-7) | | | |

**The gate's projection.** The 1.4.0 gate took 11 h 53 min in 1.2.1's form (CLAUDE.md, "Releasing a version"): the setup and preflight, the stall check with `test_local()` (24.7 min), and the UI suite (295.0 and 306.4 min). 1.4.1 adds three pipelines (8 steps, about 15 to 20 min serially, with Stata, so the serial-number scan returns) and the 28 legacy files as before. **About 12.5 to 13 h.** The counts it expects (tests, expectations, UI checks) are those of Q3's suite and the dry parse, checked against the latest output (rule 2 from 1.1.0).

*Note (release step 3, 2026-12-06):* the gate took **11 h 47 min** in one run, against this projection of about 12.5 to 13 h (the owner's N4; Section 13): the setup and preflight 15 min; the pipelines 8.9 min, or 9.5 min with the scan; the stall check 1 h, with `test_local()` 25.3 min inside it; the UI suite 295.6 min in 2.7.41 and 305.2 min in 28.14 by `run.log`, about 10 h 17 min of wall time with the driver; the builds, the reinstall and the restore about 3 min. The gate's report gives about 12 h as the better figure for a gate of this form.

## 7. The documentation

**Done in Q0** (dated notes, never rewrites; rule 3 from 1.1.0):
- `DIAGNOSTICS_SPEC.md`: a dated note at each statement that the formulas or the grouping were transcribed from Stata's code: line 156 (Section 3.5), line 229 (Section 4.3), the Q-L3 and Q-B1 rows of Section 10.1 (lines 622 and 630) and line 926 (the function list). The audit's "626 to 630" holds the Q-T1 to Q-T4 rows, which say nothing about transcription; only line 630 needed the note. Line 154 says the formulas come from [R] sktest's "Methods and formulas", which is the published method, and has no note.
- `DIAGNOSTICS_SPEC.md` line 616: the dated note that the exploration scripts' blocks `sk()` and `hl()` were removed and the scripts are not run again.
- `COUNT_SPEC.md` (the Vuong note, Section "c. Is zero inflation needed?") and `MULTINOMIAL_SPEC.md` (decision 4, the multinomial probit): the quotations paraphrased, each with its citation and a dated note. Stata's printed messages in COUNT_SPEC stay verbatim: they are output.

**Later:** README.md's present-tense statements (Q3), DIAGNOSTICS_SPEC.md Section 11.7's classes (Q2), and this file's results sections (each phase).

**NEW TEXT for the owner (QD-6):**

The NEWS entry, for Q3:

> ## raidermetrics 1.4.1
>
> - **Linear Regression:** the skewness and kurtosis test, and Shapiro–Wilk above 5,000 observations, are rewritten from their published methods (D'Agostino, Belanger and D'Agostino 1990 with Royston's 1991 adjustment, as Stata's manual documents them; Shapiro and Wilk 1965 and Royston 1992 and 1995).
> - **Binary Regression:** the grouping of the Hosmer–Lemeshow test is rewritten from its published definition (Stata's manual entries for `estat gof` and `pctile`).
> - The results agree with 1.4.0's to the last digits, and every comparison with Stata's own results passes as before. No option, table or note changes, and files saved under earlier versions open as before.

The owner approved this entry on 2026-12-05 (QD-6). *Note (Q0, after the decisions):* under QD-1 (e), Shapiro–Wilk above 5,000 observations is **restored with its attribution, not rewritten** (Section 3.1), so the first bullet's "and Shapiro–Wilk above 5,000 observations, are rewritten" no longer holds. For the owner at Q3, NEW TEXT for that bullet:

> - **Linear Regression:** the skewness and kurtosis test is rewritten from its published method (D'Agostino, Belanger and D'Agostino 1990 with Royston's 1991 adjustment, as Stata's manual documents it). Shapiro–Wilk above 5,000 observations now credits R's own implementation, which it follows (`swilk.c`, the R Core Team; Royston 1995).

The independence statement, in the owner's wording (QD-6, 2026-12-05), for the validation repository's front page at R9b and the README and manual later:

> Two diagnostic functions that had followed Stata's code, and the README's R examples that repeated them, were rewritten from the published methods in 1.4.1.

## 8. Decisions for the owner

**QD-0. README.md's R equivalent blocks (a new finding of Q0).** `README.md` holds two R equivalent blocks with the same translated code as the module: a function `sktest()` in "Linear regression in R" (lines 921 to 939 at Q0) and a function `hosmer()` in Binary Regression's diagnostics block (lines 1282 to 1300). The audit did not list them. README.md ships in the `.jmo` and will be public. `test-ols-r-equivalent.R` and `test-binreg-r-equivalent.R` run both blocks and compare them with the module by the decision rule. The Q0 prompt's list of changed files does not include README.md, so Q0 left it unchanged.
- **(a) Recommended:** treat them as D1 and D2. A short dirty-side step (Q0b, in this session or the next, before the Q0 commit) replaces each block's function with a stub that keeps its name and result, and Q1 writes both from the published sources, self-contained in base R as the README's blocks are. The interface gains a section for each.
- (b) Remove the two functions from the README's blocks and leave the module as the only implementation. That removes documented R equivalents and changes two tests.

**QD-1. The Shapiro–Wilk sources.** No openly readable source specifies Royston's method (Section 3). It affects `ols_diag_swilk_large`, 87b's `sw_test` (every n from 3), and do-file 87 at n = 3 (QD-4).
- **(a) Recommended:** before Q1, the owner downloads from the Texas Tech library, into a new folder `jamovi_dev\q1_sources\`: Royston (1992), Royston (1995) and Shapiro and Wilk (1965); and, optionally, D'Agostino, Belanger and D'Agostino (1990) and Hosmer and Lemeshow (1980). Q1 reads the papers' text, and **not** the Fortran listing in Royston (1995), which is code (AS R94 is what Stata's and R's implementations port).
- (b) As (a), but the AS R94 listing may be read as the published algorithm. Simpler for Q1, but it is translating published code, the same kind of copying in another form.
- (c) Withdraw Shapiro–Wilk above 5,000 rows (a blank row with a footnote). A user-visible change, and 87b's `sw_test` would still need the papers for n from 3 to 2,000.
- (d) The audit's alternative for D3 alone: settle it as class B by a recorded comparison with AS R94 and R's `swilk.c`, on the dirty side. Leaves 87b's `sw_test`, also unclear, to (a) or (b).

**QD-2. The two legacy tests.** `test-legacy-1-2.R` and `test-legacy-1-3.R` require the released packages' tables to equal this tree's exactly (Section 5.1, T-2). The rewrite may move the last digits of the skewness and kurtosis row and of the two Hosmer–Lemeshow tables.
- **(a) Recommended:** pre-approve: Q1 runs both tests unchanged first. If they pass, nothing changes. If they fail only in the numeric cells of those three tables, within the R3 numerics class, Q1 changes the two tests so that exactly those tables' numeric cells are compared under the R3 class and everything else exactly as now, and lists every such cell in its report. Any other difference stops Q1.
- (b) Q1 stops at the first failure and the owner decides.

**QD-3. The rerun classes, with the references immutable.** The committed `r_diag_ols.rds` and `r_diag_binreg.rds` were written by the earlier code; their current class is byte identity with their `SHA256SUMS` line (DIAGNOSTICS_SPEC.md Section 11.7), which a rerun of the rewritten 87b and 89b cannot meet if any last digit moves.
- **(a) Recommended:** the references stay as committed (hard rule 1), and the module's tests keep reading them. Q2 replaces the committed outputs in `validation/output/` that the rewrite changes (logs 87 and 89, `87b_r_ols_crosscheck.csv`, `87c_compare_ols_diag.csv`, `89c_compare_binreg_diag.csv`, and script 94's two files) with its rerun's, after checking that nothing else reads them (rule 4 from 1.1.0: Q0 found no other reader). DIAGNOSTICS_SPEC.md Section 11.7 gains a dated note: the four reference files' new classes (Section 5.3's rows), and byte identity for the replaced outputs. Later gates then expect byte identity everywhere except the references' listed blocks.
- (b) Keep every committed output; every later gate compares 87 to 94 under Section 5.3's classes.

**QD-4. Do-file 87 at n = 3.** `swilk` supplies W, z and p for every n ≥ 4 (bit-identical at n ≥ 12, Section 4), but not the exact p-value at n = 3 that the pipeline records.
- **(a) Recommended, with QD-1 (a):** Q1 writes a short Stata program, from Shapiro and Wilk (1965), that turns W at n = 3 into the exact p and z = −Φ⁻¹(p), in a new file `validation/sw_n3_stata_lib.do`, which Q2 includes in do-file 87 (rule 15 from 1.1.0: every list that names such files is updated in the same commit).
- (b) Take `swilk`'s own approximation at n = 3 too: no restatement remains, and the rerun's n3 p and z differ from the committed reference by 1.2e-5 and 8.2e-5 relative, a permanent and documented class (the module and the tests keep the exact p-value).

**QD-5. One session writes both implementations.** Q1 writes each module function and its R reference. Recommended, unless the owner prefers otherwise: Q1 writes them as separate implementations and says how they differ; Stata's references stay the independent check.

**QD-6. NEWS and the independence statement:** Section 7's NEW TEXT, for approval or editing.

**QD-7. `PUBLIC_RELEASE_PLAN.md`** (on `dev-1.4`) names `release-1.4.0` throughout. R9b publishes 1.4.1, so its references change; that is a change to the plan, made with the owner at R9b after the merge into `dev-1.4`.

**The owner's settlements (2026-12-05), as given:**
- **QD-0 (a):** stub README.md's `sktest()` and `hosmer()` blocks as dirty-side work, and add them to the interface and to Q1's scope.
- **QD-1 (e), replacing (a) to (d):** fetch R's `src/library/stats/src/swilk.c` from R's official source and record the version. Compare `ols_diag_swilk_large` and 87b's `sw_test`, at `release-1.4.0`, with it. If each follows `swilk.c`'s structure, restore it from the tag with a header crediting R's `swilk.c` (GPL-2 or later, R Core Team) and Royston (1995, AS R94), take it out of Q1's scope, and record the comparison. If not, Q1 ports `swilk.c` with that attribution. In both cases `swilk.c` comes off the do-not-open list; `swilk.ado` stays on it.
- **QD-2 (a), QD-3 (a), QD-4 (a), QD-5:** as recommended. QD-4's n = 3 program may take its formula from Shapiro and Wilk (1965) or from `swilk.c`.
- **QD-6:** NEWS as drafted (Section 7), and the independence statement in the owner's wording (Section 7).
- **QD-7:** noted; R9b changes it later.
- **Q0's six choices** are accepted, except that `swilk.c` comes off the do-not-open list.

## 9. Q0 result (2026-12-05)

Q0 ran from 11:42 AM to 12:07 PM, stopped before its commit for the decisions above, and resumed after them. Its reports are `jamovi_dev\reports\2026-12-05_1207_Q0.md` and the update after the decisions.
- **Done before the stop:** this plan; the interface; the stubs of `ols_diag_sktest`, `ols_diag_swilk_large`, `binreg_diag_hl`, `sk_test`, `sw_test` and `hl`; the exploration scripts' blocks removed; D5 and D6; the dated notes in DIAGNOSTICS_SPEC.md; `R CMD INSTALL` of the branch; the stubbed functions' test files (19 of 53 tests failing, all from the stubs).
- **Done after the decisions:** README.md's two blocks stubbed (QD-0); Shapiro-Wilk compared with `swilk.c` and restored (QD-1 (e), Section 3.1); the interface and this plan updated; the two new files added to `.Rbuildignore` (rule 15 from 1.1.0); the checks repeated; the commit on `patch-1.4` and its push.

## 10. Q2 result (2026-12-05)

Q2 started at 1:31 PM, on `patch-1.4` from Q1's `3314dbc`, in a session that may read Stata's code. It stopped twice for the owner, and both stops were settled the same day. Its reports are in `jamovi_dev\reports\` (`2026-12-05_1344_Q2.md`, `2026-12-05_1410_Q2.md` and the final one).

**The similarity check (Section 2).** All seven of Q1's bodies are class A against `sktest.ado`, `lfit.ado` and `swilk.ado`:
- `ols_diag_sktest`, 87b's `sk_test` and README's `sktest()`;
- `binreg_diag_hl`, 89b's `hl` and README's `hosmer()`;
- `sw_n3_stata_lib.do`.

None uses the code's own names, tolerances, tie expressions or branch structure, and what they share is the manuals' published formulas and notation. The audit's verbatim scanner found no run of 3 lines in Q1's files, and its only runs of 20 words are the GPL notice in README.md.

**Q1's choice 2 by observed behavior:** 1.4.1 equals 1.4.0, and departs from Stata where a probability falls below 2.2251e-308. The owner settled it as Q2-P2; it is recorded in Section 5.4 and DIAGNOSTICS_SPEC.md Section 3.5.

**The do-files (Section 4):**
- **Do-file 87:** `dsw` is replaced by `swilk`'s `r(W)`, `r(z)` and `r(p)`, with `sw_n3` (`validation/sw_n3_stata_lib.do`, `include`d) for the exact p and z at n = 3.
- **Do-file 89:** `dhltab` is replaced by `xtile`, `_pctile` and `summarize`, and the check against `estat gof`'s `r(chi2)` and `r(m)` is kept.
- **The sort state (the owner's Decision 1 (a)).** The block keeps one sort by phat and puts Stata's sort state back after the new commands. The first trial showed that the later `vce(cluster)` link fits depend on that state (DIAGNOSTICS_SPEC.md Section 11.7).
- **The verbatim scan:** none of the old restated statements remains, and the audit's verbatim scan finds 0 runs in either do-file or in their new logs.

**The reruns (Section 5.3), the references untouched:**
- **The runs:** a first trial; trial A2 and run B after the fix, in scratch folders; run B compared with the committed files, and with trial A2.
- **Every output met its row of Section 5.3:**
  - P-87: n3 is even bit-identical; n7 and n8's z and p are within the R3 class;
  - P-87b: `sk` and `sk_na` within the R3 class, the rest identical, and the crosscheck byte-identical;
  - P-87c: every one of the 4,792 values passes;
  - P-89: `hltab10`'s exp1 within the R3 class, everything else equal;
  - P-89b: chi2, p and exp1 within the R3 class; df, m, n, obs1 and cut identical;
  - P-89c: every one of the 18,348 values passes;
  - P-94: the indicators identical, the four changed `largest_p_reldiff` values at most 7.06e-11, and 29 of 29 rows agreeing.
- **Determinism:** trial A2 and run B are byte-identical, apart from the `.dta` timestamps and the logs' eight lines.
- **Replaced under QD-3 (a):** the logs (home folder written `%USERPROFILE%`), 87c, 89c and script 94's two files. The new classes are in DIAGNOSTICS_SPEC.md Section 11.7.

**For Q3:**
- the test of Section 5.4 (the owner's (c));
- the library lists in CLAUDE.md and DIAGNOSTICS_SPEC.md Section 11.2, to name `sw_n3_stata_lib.do` (the owner, 2026-12-05);
- the owner's D-1 cleaning of the 23 Stata logs and the CONVENTIONS 7 rule, on `patch-1.4` before the release.

## 11. Q3 result (2026-12-05): release step 1

Q3 started at 3:13 PM on `patch-1.4` at `a5cc65b` (Q2's commit, equal to `origin/patch-1.4`), in this clone, with jamovi closed and no other Claude Code session. Its report is `jamovi_dev\reports\2026-12-05_*_Q3.md`.

**The owner's decisions for Q3 (2026-12-05),** carried out:
1. **The version:** 1.4.1 in `DESCRIPTION` and `jamovi/0000.yaml`, dated 2026-12-05. Every analysis's `.a.yaml` stays 1.4.0. `jmvtools::prepare()` rewrote the eleven `R/*.h.R` byte-identical and left `0000.yaml` as edited.
2. **NEWS.md:** the 1.4.1 entry at the top, word for word from the owner's text, under the file's `#` headings.
3. **The underflow test** (Section 5.4, Q2-P2 (c)): `tests/testthat/test-sktest-underflow.R` and its fixture `tests/testthat/fixtures/sktest_underflow_residuals.csv`, Q2's three residual vectors (`kurt_sub`, `kurt_zero`, `skew_sub`; 2,600, 3,000 and 5,500 rows) copied at 17 significant digits from Q2's files, not regenerated. 4 tests, 44 expectations:
   - `kurt_sub`: p_kurt positive and below 1e-300; χ² and p numbers;
   - `kurt_zero`: p_kurt exactly 0; χ² and p `NA`;
   - `skew_sub`: p_skew positive and below 1e-300; χ² and p `NA`;
   - df 2 in each; every recorded cell (p_skew, p_kurt, χ², p) against both 1.4.0's and 1.4.1's values from Q2's table, under the decision rule (p-values under its p-value rule); χ² 1127.1097620383953.

   Alone, with `test-ascii.R`: 7 tests, 51 expectations, 0 failed, 0 warnings. In a scratch copy outside the clone with kurt_sub's 1.4.1 χ² changed to 1127.2, it failed exactly that expectation (relative difference 8.01e-05).
4. **The D-1 cleaning:** the 21 Stata logs under `validation/output/` that still held the Windows home path (R9a's list, less 87 and 89): 63 replacements of the home path by `%USERPROFILE%` on 63 lines, every one a path line (42 `log:` headers, 15 ado-path entries, 6 `which` lines), every other byte and the line endings kept. Afterwards the user name has 0 occurrences in the working tree. No hash list covers the logs: each is named only by its writer and by specifications. CONVENTIONS 7 gains the rule, with a decision-log row.
5. **The library lists:** CLAUDE.md's list of unnumbered libraries and a dated note under DIAGNOSTICS_SPEC.md Section 11.2's table name `validation/sw_n3_stata_lib.do`.
6. **The present-tense text:** README.md's version sentence ("Version 1.4.1 provides …"), the `.jmo` name in its side-loading step and its test-suite counts; REVIEWERS.md's test-suite counts. REVIEWERS.md holds no present-tense version statement.
7. **The gate's instructions:** Section 12, and a dated note in CLAUDE.md, "Releasing a version", step 2.

### 11.1 The build check

- **Copies aside first:** the 15 `.jmo` files in the clone (0.1.0 to 1.4.0) copied to `q3_work\jmo_aside\`, each copy's SHA-256 equal to its original's.
- **The session:** `hold_awake.ps1` from 3:26 PM (`q3_work\awake\`), session 1.
- **`%APPDATA%\jamovi`** snapshotted with jamovi closed at 3:27 PM (1,579 files), and restored at 3:29 PM: `"identical": true`, 0 written, 0 removed; `modulesChanged` lists only the build's 7 files.
- **The settings check** (no `format` key at any level of `settings.json`): passed before the install, after it, and after the restore (911 bytes, unchanged since 2026-11-30).

| Build | `Built:` before (UTC) | `Built:` after (UTC) | `.jmo` | Entries | SHA-256 |
|---|---|---|---|---|---|
| 2.7.41, 3:27:47 to 3:29:01 PM, 73.7 s | 2026-12-05 16:08:47, version 1.4.0 | 2026-12-05 21:28:10, version 1.4.1 | `raidermetrics_1.4.1.jmo`, 4,159,900 bytes | 54, equal as a set to U7's listing (IMPROVEMENTS_SPEC.md Section 21.5; the order differs, as M3 recorded) and equal in order to the clone's `raidermetrics_1.4.0.jmo` | `73CAB5C8…` |

- "Module installed successfully"; the output's only warning is jamovi's own `DeprecationWarning`; stderr empty.
- Only `raidermetrics` under `R/`; no development-only file.
- **`NEWS.md`** in the `.jmo` is byte-identical to the working copy (49,721 bytes). `README.md` is not in a 2.7.41 build; the gate's 28.14 build checks it (Section 12).
- No `temp/` left. The 1.4.1 build stays installed in 2.7.41.

### 11.2 The full suite

Run once, after every edit, from `Rterm.exe` pinned to the performance threads (affinity 65535) at High priority, with `TESTTHAT_CPUS=16`; all 16 workers read back High / 65535; jmvcore 2.7.35; from 3:30:02 to 3:55:12 PM, 25.2 min.

**1,822 tests, 116,300 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped**, `[ FAIL 0 | WARN 0 | SKIP 8 | PASS 116292 ]`: exactly the 8 known skips (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." The counts are Q2's (Section 10) plus the new file's 4 tests and 44 expectations, and they equal the counts README.md and REVIEWERS.md state. No file the suite reads changed during the run, and no `Rplots.pdf` and no `temp/` were left.

The edits to this specification that record the suite came after it; no test reads this file.

## 12. The gate's instructions (Q4)

Written in Q3 (2026-12-05) from 1.4.0's (IMPROVEMENTS_SPEC.md Section 21.7), with the owner's changes for Q3. CLAUDE.md, "Releasing a version", step 2, applies throughout, with standing items (a) to (f), K3, L5, M2 and M3.

**The form** (the owner's D7; Section 1, decision 5): 1.2.1's, from a fresh clone: the setup, `test_local()` inside the stall check, and the full UI suite in 2.7.41 and 28.14, **plus pipelines 87, 89 and 94** rerun in one lane. Stata runs, so **the serial-number scan of every batch log returns** (standing item (e)).

**The commit:** the head of `origin/patch-1.4` after Q3's push, whose full hash the gate's prompt gives (Q3's report, `jamovi_dev\reports\2026-12-05_*_Q3.md`). The chat checks that `origin/patch-1.4` points to it and that HEAD equals it after the checkout.

**The folders** (all under `%USERPROFILE%\Desktop\jamovi_dev\`, outside the repository):
- the gate folder `gate_1_4_1`, which the owner creates empty;
- the scratch folder `gate_1_4_1_scratch`, which also holds the gate's `status.md` (M3, item 4); `RAIDERMETRICS_REF_DIR` for `test_local()` is this folder itself (K4), and for the pipelines a folder of the group's own inside it;
- the validation library `gate_1_4_1_lib` (`RM_VALIDATION_LIB`, set in every command that starts R or Stata).

**The owner's start steps:**
- close jamovi;
- create the empty gate folder, open VS Code in it, and start the chat there;
- before an evening gate, disable `\Adobe Acrobat Update Task`, and re-enable it after GATE DONE (K3);
- do not change jamovi's results settings on the gate machine before the gate (L5).

**1. Setup and preflight** (about 0.5 h):
- the folder empty; clone, check out the commit, confirm HEAD; start `hold_awake.ps1` at once, with its log and stop file in the scratch folder, and keep it running to the end;
- **the verified series:** exactly `jamovi 2.7.41.0: 2.7.41.0` and `jamovi 28.14.0.0: 28.14.0.0`; anything else stops the gate;
- the clone's own `.Rprofile`; `npm ci --no-update-notifier` in `uitest/` with the portable npm (M3, item 1); `validation/00_setup_r_validation_lib.R` with `RM_VALIDATION_LIB` set to `gate_1_4_1_lib` in the same command (about 70 to 110 s); jmvcore 2.7.35;
- **standing item (b), the machine preflight:** no Adobe Creative Cloud or Killer process; the seven services Manual (AdobeARMservice, AdobeUpdateService, KAPSService, Killer Analytics Service, Killer Network Service, Killer Provider Data Helper Service, KNDBWM); `\Launch Adobe CCXProcess` Disabled (Enabled is a finding for the owner before going on); `\Adobe Acrobat Update Task`'s state reported; the Acrobat DC helpers allowed and recorded; the top 10 processes by CPU over 30 s from `Get-Counter '\Process(*)\% Processor Time'` (K4);
- **the settings check (L5):** no `format` key at any level of `%APPDATA%\jamovi\settings.json`, checked recursively; again after each install and after the final restore; a key found stops the gate and goes to the owner;
- **standing item (c), the legacy files:** the 28 files below copied from `jamovi_dev\` into the gate folder (the items open them from `../`) and each checked against its SHA-256; `uitest/expected.R` alone over the eleven item files, 0 source errors, its plan file in a folder with a `files` subfolder; `node run.mjs --dry`: 497 items, 6,138 checks and 115 image checks;
- **(d):** the `tscon` id from `hold_awake.ps1`'s log at the time; `tscon <id> /dest:console; exit` in PowerShell, with `hold_awake.ps1` already running, and the prompt it ran in closed afterwards. The owner may move the session to the console before the gate's console line (M3, item 5);
- **(f):** priorities and affinities read back through each process's own handle (`$p.Refresh()`), with a short retry.

**The legacy files** (standing item (c)): the same 28 as for 1.4.0 (IMPROVEMENTS_SPEC.md Section 21.7); Q3 hashed the 28 files in `jamovi_dev\` on 2026-12-05 and found every one equal. 1.4.1 saves no new legacy file.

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

**2. The pipelines** (about 0.3 to 0.5 h with the scan), in one lane, after the setup and before the stall check (CLAUDE.md, "Releasing a version", step 2, "Lanes"):
- **The steps,** in Q2's order: 87a, 87, 87b, 87c, 89, 89b, 89c, 94, one group, every step judged from its output and its empty stderr (0 `r(###)` in every log), never from its exit status alone. Q2's run B took 8 min 18 s (Section 10; DIAGNOSTICS_SPEC.md Section 11.7, Q2's run times: 94 480.8 s with 8 workers).
- **The lane form:** the do-files run from the lane's own folder in the scratch folder, through a directory junction `validation` to the clone's `validation`, removed afterwards as a link only; the R scripts pinned (High / 65535, read back through the handle); `R_PARALLEL_PORT` set to the lane's port, outside 11000 to 11999; script 94's `mc_run()` with its default 8 workers, pinned. `RAIDERMETRICS_REF_DIR` names the group's folder and `RM_VALIDATION_LIB` the clone's library, in every starting command. The runner refuses to start with any of `RAIDERMETRICS_MC_REPS`, `RAIDERMETRICS_MC_WORKERS`, `RAIDERMETRICS_STATA_ADO`, `D_REPS`, `DG_ONLY`, `RAIDERMETRICS_94_OUT`, `RAIDERMETRICS_98_CELLS` or `RAIDERMETRICS_99_PART` set. The tooling base is the 1.3.0 gate's (`jamovi_dev\gate_1_3_0_scratch\tools\`); Q2's runner (`jamovi_dev\q2_work\run_pipeline.ps1`) ran these eight steps.
  *Note (release step 3, 2026-12-06; the owner's N3):* "the clone's library" here means the gate's validation library, `gate_1_4_1_lib` (above, "The folders"), as for 1.4.0. A fresh clone has no library of its own, and the gate used `gate_1_4_1_lib` throughout (Section 13).
- **The comparison** with the committed files, under the classes Q2 recorded (DIAGNOSTICS_SPEC.md Section 11.7, Q2's note "the classes after 1.4.1's rewrite"), byte identity everywhere else:
  - 87a's `sim_diag_*` files: the csv byte-identical; the dta values, labels and formats equal, the header timestamp aside;
  - `stata_diag_ols.dta`: every value, label and format equal, the header's timestamp aside, except block `sw` at n7 and n8, W equal and z and p within the R3 numerics class;
  - `r_diag_ols.rds`: every value identical except blocks `sk` and `sk_na`, within the R3 class;
  - `stata_diag_binreg.dta`: every value equal, the header's timestamp aside, except `hltab10`'s exp1, within the R3 class; blocks `link` and `x_link` equal;
  - `r_diag_binreg.rds`: chi2 and p of `hl10` and `hl5`, and `hltab10`'s exp1, within the R3 class; everything else identical;
  - the two `log using` logs: every line equal but the eight of the existing class (the two `log:` paths, opened on, closed on, the run line, the reference folder, the save line, the wrote line);
  - `87b_r_ols_crosscheck.csv`, `87c_compare_ols_diag.csv`, `89c_compare_binreg_diag.csv`, `94_mc_diag_size_power_indicators.csv` and `94_mc_diag_size_power_summary.csv`: byte-identical.

  A difference outside its class stops the gate. Nothing under `validation/reference/` changes (hard rule 1).
- **Standing item (e) and the scan:** before any rerun of a step or the group, copy its batch logs aside; after the group, the serial-number scan of every batch log (CONVENTIONS 7), counts only, then the batch logs deleted.

**3. The stall check** (standing item (a), 1 h), with the session on the console: `hold_awake.ps1` and the sampler (`jamovi_dev\v0_work\sampler.ps1`, every 15 s, the top 20), with a pinned, parallel `test_local()` at its start as the load: `Rterm.exe` at High priority and affinity 65535, `TESTTHAT_CPUS=16`, every worker set to High and read back High / 65535, and `RAIDERMETRICS_REF_DIR` (the scratch folder) and `RM_VALIDATION_LIB` (`gate_1_4_1_lib`) set in the starting command. **It passes** when `hold_awake.ps1`'s log has no silence over 15 s in the hour; if it fails, the gate stops with DECISION NEEDED and runs no UI file. **The suite expects** Q3's counts (Section 11): 1,822 tests, 116,300 expectations, 0 failed, 0 errors, 0 warnings, exactly the 8 known skips (Stata's weighted AIC and BIC, 4 in `test-binreg-parity-stata.R` and 4 in `test-ordreg-parity-stata.R`), stderr only "Starting 16 test processes."; about 25 min.

**4. The UI suite**, 2.7.41 then 28.14, file by file (`--only`), each series after its own build and install, with no jamovi process before it:
- **hard rules 2 and 7:** "Module installed successfully"; the `Built:` stamp changed before the series starts; `raidermetrics_1.4.1.jmo` with **54 entries in 2.7.41** (the listing equal as a set to 1.4.0's and to Q3's, Section 11) and **55 in 28.14** (`README.md` under R 4.6, byte-identical to the clone's `README.md`, as `NEWS.md` is in both); listings recorded in the archive's own order and compared as a set, any order difference reported (M3, item 2); only `raidermetrics` under `R/`; no development-only file; no `temp/` left;
- `%APPDATA%\jamovi` snapshotted before the first install and restored identical at the end, the settings check after each install and after the restore; after the gate the installed module is the gate's last build (M3, item 3);
- **expected per series: 497 items, 6,138 checks and 115 image checks,** every one passing. The minutes are the 1.4.0 gate's `run.log` spans (IMPROVEMENTS_SPEC.md Section 22.1):

| File | Items | Checks | Image | 1.4.0 gate, 2.7.41 min | 1.4.0 gate, 28.14 min |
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

With about 7 min of driver time between files, **about 300 min in 2.7.41 and 305 to 325 min in 28.14.**

**What the gate's report states for each file**, besides `RESULT: PASS` and its items, checks and image checks:
- unrequested option changes: 0; option changes lost or unanswered: 0; screenshot failures: 0; NOT RUN: none;
- changes without a request: ols item 9 step 4 and fracreg item 10 step 7 only;
- **resends and refocuses:** the counts of "resize_image retry" and "had lost the focus" lines in every `run.log`, 0 expected; any found is reported with its item and step;
- page errors, each with its item and step (`summary.json`, `page_errors`);
- helper gaps over 2 s (`helper_gaps`); holds over 15 s, each placed at the file's start (the snapshot) or its end (the restore), expected there with the helper's clock unbroken (M3, item 6); a hold during an item is a finding;
- `foreground` as read in `monitor.csv` (`PickerHost.exe` recorded if it recurs: L7);
- **recommended:** each file's rows compared with the 1.4.0 gate's run of the same file (`jamovi_dev\gate_1_4_0\raidermetrics\uitest\results\`), by item, step, check, kind, target and expected value, all identical expected. No item takes an expected value from a live call of a rewritten function: the skewness and kurtosis and the Hosmer–Lemeshow checks read the committed Stata references, which do not change, and the live normality calls of `clickthrough_ols.yaml` (`u_nr`, `u_nc`) feed only Shapiro–Wilk's z, restored unchanged (Section 3.1; Section 5.2, U-1).

**The tooling-stop rule** (M2): a driver defect that stops the chain while every check has passed is not a gate stop; a failed check still is.

**The session:** one station change is allowed, from RDP to the console (the owner's `tscon`), and only before the stall check; from the start of the stall check to the end, every row of `hold_awake.ps1`'s log shows the same session ID, Console, state 0 (Active), desktop `Default` and LogonUI `False`.

**The projection:** setup and preflight about 0.5 h; the pipelines with the scan about 0.3 to 0.5 h; the stall check 1 h, with `test_local()` (about 25 min) inside it; the UI suite about 10 to 10.5 h; builds, installs and restores about 0.5 h: **about 12.5 to 13 h in all** (Section 6).

*Note (release step 3, 2026-12-06):* the gate took 11 h 47 min (Section 13; the note after Section 6's projection).

The clone commits nothing and pushes nothing. A failure stops the release: no merge, tag or push. After GATE DONE, release step 3 records the gate here, fast-forwards `main` to `patch-1.4`, tags `release-1.4.1`, and builds and installs `main`'s 2.7.41 build; then `patch-1.4` reaches `dev-1.4` by an ordinary merge the owner approves (standing rule 7), so that `dev-1.4`'s R9a commit and 1.4.1 meet.

## 13. Gate result (Q4, release step 2, 2026-12-05 to 2026-12-06)

**Status: PASSED** (the owner's N1, 2026-12-06), in Section 12's form, in one run. The report is `jamovi_dev\reports\2026-12-06_0353_gate_1_4_1.md`.

**The run:**
- **The clone:** `jamovi_dev\gate_1_4_1\raidermetrics`, on `patch-1.4` at `4c14709f0532e989c0ee1c844ca67e2f63fb0f9c`, equal to `origin/patch-1.4` as `git ls-remote` gave it before the clone.
- **The folders:** the scratch folder `gate_1_4_1_scratch` (`RAIDERMETRICS_REF_DIR` for `test_local()`; for the pipelines its group folder `pipe_diag`), which also holds the gate's `status.md`; the validation library `gate_1_4_1_lib`, set as `RM_VALIDATION_LIB` in every command that started R or Stata.
- **The time:** from the clone at 4:03 PM on 2026-12-05 to GATE DONE at 3:50 AM on 2026-12-06, **11 h 47 min**, against the projected 12.5 to 13 h (the owner's N4; below, "The times").
- **The clone committed nothing and pushed nothing.** At the end HEAD was `4c14709`, `git status --porcelain` was empty, and only ignored files were present (`.Rprofile`, `build/`, `raidermetrics_1.4.1.jmo`, `uitest/node_modules/`, `uitest/results/`).

**1. Setup and preflight** (4:03 to 4:18 PM):
- **The setup:** the folder empty; the clone checked out and its HEAD confirmed; `hold_awake.ps1` from 4:04:07 PM (session 1) to 3:48:20 AM; the clone's own `.Rprofile`; `npm ci --no-update-notifier`, exit 0, stderr empty; the validation library in 67.6 s, "All 75 packages at their versions; jmvcore 2.7.35", stderr empty.
- **The installed series:** exactly `jamovi 2.7.41.0: 2.7.41.0` and `jamovi 28.14.0.0: 28.14.0.0`. No jamovi process; one Claude Code session.
- **Standing item (b):**
  - no Creative Cloud or Killer process;
  - the seven services Manual and Stopped;
  - `\Launch Adobe CCXProcess` and `\Adobe Acrobat Update Task` both Disabled;
  - the Acrobat DC helpers running, allowed and recorded.
  - Defender and WMI were busier than at the 1.4.0 preflight (msmpeng 15.84 CPU-s and wmiprvse 11.77 CPU-s over 30 s, against a top value of 1.27 at 1.4.0). The stall check later found no silence, so this is recorded only.
- **The settings check (L5)** passed: no `format` key at any level of `settings.json` (911 bytes, written 2026-11-30).
- **Standing item (c):** all 28 legacy files copied into the gate folder, every SHA-256 equal to Section 12's table. `uitest/expected.R` alone gave 0 source errors with empty stderr, and `run.mjs --dry` counted 497 items, 6,138 checks and 115 image checks, every file equal to Section 12's table.
- **The session** moved once, from `RDP-Tcp#0` to `Console`, at 4:10:03 PM, before the console line, with session 1 unchanged (M3, item 5).

**2. The pipelines** (4:18 to 4:27 PM), in one lane (port 12101, a junction to the clone's `validation`, every R script pinned and read back High / 65535 through its handle, Stata run from the lane folder; none of the eight forbidden variables set):

| Step | Wall | Outputs | Judgment |
|---|---|---|---|
| 87a | 1.2 s | 10 | ok |
| 87 (Stata) | 2.5 s | 2 | ok |
| 87b | 1.1 s | 2 | ok |
| 87c | 0.6 s | 1 | ok |
| 89 (Stata) | 4.8 s | 2 | ok |
| 89b | 2.4 s | 1 | ok |
| 89c | 1.8 s | 1 | ok |
| 94 | 448.6 s (8 workers, pinned by `mc_parallel.R`) | 2 | ok |

- **How each step was judged:** from its expected outputs, its empty stderr, 0 `r(###)` in every log (both of each do-file's logs), the namespace check where the script has one, and `git status` of the clone, which stayed clean after every step. The 8 steps took 8.9 min, against Q2's run B at 8 min 18 s; script 94 took 448.6 s, against Q2's 480.8 s.
- **The comparison** (`compare141.R`, tested beforehand on a copy of Q2's run B and on a copy with planted differences): **COMPARE141 PASS**, every output within its class of Section 12:
  - 87a: all 5 csv byte-identical, and the 5 dta values, labels and formats equal;
  - `stata_diag_ols.dta`: 4,878 rows; W identical everywhere; the z and p of n7 and n8 within R3 (4 values, largest relative difference 2.02e-14); everything else identical;
  - `r_diag_ols.rds`: 4,792 rows; 38 values within R3 (`sk` 24, largest 1.92e-14; `sk_na` 14, largest 1.51e-14), 0 outside;
  - `stata_diag_binreg.dta`: 18,359 rows; `hltab10`'s exp1 47 of 50 within R3 (3 identical, largest 6.07e-15); n, obs1 and cut identical; `link` and `x_link` identical;
  - `r_diag_binreg.rds`: 18,348 rows; 52 values within R3 (hl10 10, hl5 10, hltab10's exp1 32); df, m, n, obs1 and cut identical;
  - the two `log using` logs (1,488 and 1,116 lines): exactly the class's 8 lines differ in each;
  - `87b_r_ols_crosscheck.csv`, `87c_compare_ols_diag.csv` (4,792 of 4,792 rows passing), `89c_compare_binreg_diag.csv` (18,348 of 18,348), and script 94's two files (29 of 29 rows agreeing, 14 of 14 in band): byte-identical;
  - `validation/reference/` untouched (hard rule 1).
- **The serial-number scan** (CONVENTIONS 7; standing item (e)), counts only: the 2 batch logs, with 0 `r(###)`; the clone's working tree, the scratch folder and `reports\`. **The serial number and both banner lines: 0 files.** The author's name and university appear where the documents name the author (gate finding 6, below). The batch logs were then deleted; no step was rerun. The junction was removed as a link only.

**3. The stall check** (4:27:54 to 5:27:54 PM; standing item (a)), with the session on the console (confirmed at 4:27 PM, session 1):
- **`hold_awake.ps1`:** 717 rows in the hour, all session 1, Console, state 0, Default, LogonUI False; the largest gap 6 s and no silence over 10 s. **PASSED.**
- **The sampler:** 237 rows, the longest interval 15.3 s.
- **`test_local()`,** pinned and parallel (the main Rterm and all 16 workers read back High / 65535; `TESTTHAT_CPUS=16`), 4:27:54 to 4:53:09 PM, **25.3 min:** **1,822 tests, 116,300 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped** (`[ FAIL 0 | WARN 0 | SKIP 8 | PASS 116292 ]`), exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`); stderr only "Starting 16 test processes."

**4. The UI suite**, file by file, each series after its own build and install:

| Build | Time | `.jmo` | Entries | Listing |
|---|---|---|---|---|
| 2.7.41, 5:28:33 PM | 40.7 s | 4,159,906 bytes, `ADC9A246…` | 54 | equal to Q3's and to the 1.4.0 gate's 2.7.41 listing, as a set and in order |
| 28.14, 10:32:59 PM | 46.7 s | 4,288,909 bytes, `E48D2BDC…` | 55 | equal to the 1.4.0 gate's 28.14 listing, as a set and in order (gate choice 4); the only extra entry against 2.7.41 is `README.md` |
| 2.7.41 reinstall, 3:46:30 AM | 51.3 s | 4,159,908 bytes, `0CDD3559…` | 54 | equal to the first 2.7.41 build's, in order; the hash and size differ by the build stamp |

- **Every build:** "Module installed successfully"; the only warning jamovi's known `DeprecationWarning` (2.7.41); stderr empty; `Built:` changed at each install, before each series started; only `raidermetrics` under `R/`; no development-only file; no `temp/`; `NEWS.md` byte-identical to the clone's in all three, and `README.md` in the 28.14 build.

| File | Items | Checks | Image | 2.7.41 min (1.4.0 gate) | 28.14 min (1.4.0 gate) |
|---|---|---|---|---|---|
| ols | 49 | 487 | 19 | 26.9 (26.8) | 27.2 (27.1) |
| binreg | 39 | 387 | 15 | 21.2 (21.3) | 22.2 (22.5) |
| ordreg | 50 | 599 | 11 | 28.7 (28.8) | 29.3 (29.3) |
| mnreg | 43 | 581 | 15 | 29.0 (29.1) | 29.8 (32.1) |
| fracreg | 38 | 475 | 5 | 21.6 (21.6) | 22.8 (22.8) |
| poissonreg | 59 | 834 | 11 | 37.5 (36.8) | 38.7 (38.0) |
| nbreg | 66 | 895 | 10 | 40.6 (40.5) | 41.3 (42.0) |
| tobitreg | 37 | 468 | 8 | 21.7 (21.7) | 21.2 (22.2) |
| truncatedreg | 32 | 320 | 7 | 18.6 (17.6) | 21.3 (18.7) |
| intreg | 41 | 527 | 6 | 24.5 (24.7) | 24.9 (25.0) |
| panelreg | 43 | 565 | 8 | 25.3 (26.1) | 26.5 (26.7) |
| **All** | **497** | **6,138** | **115** | **295.6 (295.0)** | **305.2 (306.4)** |

**Facts common to all 22 files:**
- `RESULT: PASS` on the first attempt, every check and image check passing; no NOT RUN, so no rerun; Node's stderr empty; the runner's restore identical after every file; 0 screenshot failures.
- 0 unrequested option changes; 0 option changes lost or unanswered; the changes without a request only the known two (ols item 9 step 4, fracreg item 10 step 7), once each per series.
- 0 "resize_image retry" lines, 0 "had lost the focus" lines and 0 page errors.
- **Helper gaps over 2 s:** one, 2.62 s, in 2.7.41 truncatedreg.
- **Holds over 15 s:** 20, of 33.8 to 43.0 s, in 18 files, none during an item: 18 at a file's end, while the runner restored, and 2 at a file's start, while it took its snapshot and started jamovi (28.14 truncatedreg, 33.8 s, and poissonreg, 37.4 s). In every hold the helper's own lines stayed 1.0 to 1.1 s apart (M3, item 6).
- **`monitor.csv`:** session state 0, Console, Default, not locked, LogonUI false in every row; `foreground` named Code in every row; no `PickerHost.exe` row.
- **Compared with the 1.4.0 gate's run of the same file and series,** by item, step, check, kind, target and expected value, in order: **identical in all 22 files**, as Section 12 predicted.

**The restore and the settings checks:** the final restore (3:47:24 AM) reported `"identical": true` (1,579 files, 3 written, 0 removed). `modulesChanged` lists 6 raidermetrics files, because the snapshot held Q3's 2.7.41 build and the restore leaves the gate's reinstall installed, with its own build stamp (M3, item 3); `NEWS.md` is not among them, since both builds carry the same file. All six settings checks passed (the preflight; after the snapshot; after each of the three installs; after the restore), `settings.json` unchanged at 911 bytes.

**5. The wind-down:** `hold_awake.ps1` and the sampler stopped on their stop files at 3:48:20 AM; no process of the gate's was left; `status.md` (in the scratch folder) ends `GATE DONE - PASSED`, with no line in its fallback file.

**The times** (the owner's N4), against Section 6's projection of about 12.5 to 13 h:

| Part | Projected | Actual |
|---|---|---|
| Setup and preflight | 0.5 h | 15 min |
| The pipelines, with the scan | 0.3 to 0.5 h | 8.9 min (9.5 min with the scan) |
| The stall check, with `test_local()` | 1 h | 1 h; `test_local()` 25.3 min |
| The UI suite | 10 to 10.5 h | 295.6 min (2.7.41) and 305.2 min (28.14) by `run.log`; about 10 h 17 min of wall time with the driver |
| Builds, installs and restores | 0.5 h | about 3 min |
| **In all** | **12.5 to 13 h** | **11 h 47 min** |

**The gate's seven choices are accepted** (the owner's N2):
1. **The snapshot step's own stdout and stderr were not recorded.** The chain opened the step's output files before their folder existed, so Node's output was lost, and the chain's stderr test read the missing file as length 0. Node exited 0, and the step's other test, that `manifest.json` exists, ran and passed. The chat then verified the snapshot file by file against its manifest (`verify_snapshot.py`: all 1,579 files present with their SHA-256, none extra), and the final restore read that snapshot and reported identical. **Recorded with its reason** (N2): equivalent evidence of what the missing check guards, kept and listed as a choice, so it falls under the tooling-stop rule (M2; IMPROVEMENTS_SPEC.md Section 22.1, and, on `dev-1.4` since R9a, CLAUDE.md, "Releasing a version", step 2): every check passed, the attempt was judged with the gate's own criteria, nothing was rerun, the evidence was kept, and the report listed it as a choice.
2. The pipelines used `gate_1_4_1_lib`, as the prompt and Section 12's folders name it (N3, below).
3. "Nothing written in the clone" read as nothing tracked (N3, below).
4. The 28.14 build compared with the 1.4.0 gate's 28.14 listing, since no 1.4.1 listing for 28.14 existed: equal, in order.
5. Recorded without stopping: the two holds at a file's start, the one 2.62 s helper gap, and the comparison with the 1.4.0 gate as a note (all 22 identical).
6. The serial-number scan covered the working trees, not Git history, as at the 1.3.0 gate.
7. The 1.3.0 gate's Monte Carlo slots removed from `run_job.ps1` for a single lane; script 94's workers pinned by `mc_parallel.R` itself.

**The documentation findings,** with their dispositions:
1. **Section 12's "the clone's library"** means the gate's library, `gate_<version>_lib`, as for 1.4.0 (the owner's N3): a dated note in Section 12, and one in CLAUDE.md, "Releasing a version", step 2.
2. **"Nothing written in the clone"** (the gate's prompt) means nothing tracked: the builds write `build/` and the `.jmo` into the clone and the runner writes `uitest/results/`, all ignored, by design (N3): recorded in CLAUDE.md's note.
3. **The times for the next projection:** Section 6's note and CLAUDE.md's (N4).
4. **The listings now agree in order,** in both series. The gate's 28.14 listing (`gate_1_4_1_scratch\ui\jmo_28.14_listing.txt`) is the latest for 28.14. Recorded; nothing else changed.
5. **Holds at a file's start:** two of the twenty. Section 12 already expects a start or an end, so no text changes.
6. **The serial-number scan's name hits:** the licensee's name in 6 tracked documents (CLAUDE.md, PILOT_SPEC.md, README.md, RELEASE_1_0_PLAN.md, REVIEWERS.md, `jamovi/0000.yaml`) and the organization's in 4, where the documents name the author; the banner lines in 0 files. The gate proposed that CONVENTIONS 7 or the gate's instructions say so. That is a rule change and the owner's: recorded, CONVENTIONS.md unchanged.
7. **The gate's tooling** (the owner's N3): **a missing stderr file must stop a gate stage, not read as 0 bytes;** the chain must create a step's output folder before opening its redirect files; `verify_snapshot.py` is worth keeping as a standing check after the snapshot. These are for the next gate's tools, outside the repository; the first is recorded in CLAUDE.md's note.

**REVIEWERS.md's two stale statements** (Q3's report; the owner's N5) are corrected in release step 3 (Section 14), since REVIEWERS.md does not ship. README.md's Conventions section waits for the manual's release (D-8).

## 14. Release step 3 result (2026-12-06)

**Status: done to the stop before the push.** One commit on `patch-1.4`, "1.4.1: release step 3 (gate recorded, documentation)". After it, `main` is fast-forwarded to that commit, which is tagged `release-1.4.1` (annotated, "raidermetrics 1.4.1"); `main`'s 2.7.41 build is built and installed (hard rules 2 and 7); and `patch-1.4` is merged into `dev-1.4` (`git merge --no-ff`), the ordinary merge of standing rule 7, which the owner approved in this step's prompt. The merge comes before the pushes, as the owner's prompt orders it, where Section 6's table put the pushes first. `release-1.4.0` stays at `c73d3e9`, and the older tags are unchanged. As at 1.1.0 to 1.4.0, the hashes, the build's record, the merge's record and the pushes are in the report (`jamovi_dev\reports\2026-12-06_*_release-1.4.1-step3.md`), not here.

**No output was regenerated.** Nothing from the gate, its tooling included, was copied into the repository. The commit changes Markdown files only, and neither README.md nor NEWS.md.

**The documents:**
- **This specification:** Sections 13 and 14, the status line and a note under it, and dated notes after Section 6's projection and in Section 12 (the library, N3; the times, N4).
- **CLAUDE.md:**
  - "What this project is": 1.4.1's release;
  - "Releasing a version", step 2: the 1.4.1 gate's counts in the `test_local()` bullet, and a dated note with its actual times (N4) and the findings (N3);
  - "Version 1.3.0", "The order of the work after 1.3.0": a dated note pointing to the order after 1.4.1;
  - a new section, "Version 1.4.1": what it changed and why, its release, and the order of the work after it (R9b, then the user manual, then R10).
- **REVIEWERS.md** (N5): the sentence "Every result matches the corresponding Stata command" gains the recorded departures, pointing to DIAGNOSTICS_SPEC.md Section 3.5's note (D-SK); the versioning paragraph's patch sentence covers 1.4.1.
- **Unchanged:** README.md and NEWS.md, which ship; `uitest/README.md`; the plan files; `PATCH_1_4_1_INTERFACE.md`, the clean side's record of Q1.

**The full suite** (standing rule 12): parallel, 16 workers, pinned, with the main process and every worker read back High / 65535, jmvcore 2.7.35, and nothing in the repository edited during the run. It ran from 9:53:15 to 10:17:52 AM, **24.6 min**. **1,822 tests, 116,300 expectations, 0 failed, 0 errors, 0 warnings, 8 skipped** (`[ FAIL 0 | WARN 0 | SKIP 8 | PASS 116292 ]`), exactly the known 8 (4 in `test-binreg-parity-stata.R`, 4 in `test-ordreg-parity-stata.R`). stderr held only "Starting 16 test processes." This paragraph was written after the run. The commit changes only `CLAUDE.md`, `REVIEWERS.md` and this specification, which no test reads. No Stata ran, so no serial-number scan was needed.