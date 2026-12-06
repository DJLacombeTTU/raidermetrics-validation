# PATCH_1_4_1_INTERFACE.md: what phase Q1 writes

**Status:** written in Q0 of 1.4.1 (2026-12-05), on `patch-1.4`, for phase Q1, and updated the same day for the owner's decisions on Q0 (`PATCH_1_4_1_SPEC.md`, Section 8, all settled). Q1 starts in a fresh session on the owner's word.

**Q1's scope:** Sections 1, 3, 4, 6, 7, 8 and 9. Sections 2 and 5 (Shapiro-Wilk) are **not** in Q1's scope: under the owner's QD-1 (e), Q0 compared them with R's `swilk.c` and restored them with its attribution (the specification, Section 3.1).

This file says **what** each function must do, as its callers, tests and references observe it, and **where** the method is published. It says nothing about how any earlier version computed it. Q1 writes every body from the published sources alone.

## Do not open

Q1 never opens, lists, searches or runs a command that prints any of these, before Q1's own commit:

1. **Stata's code:** every `.ado`, `.mata`, `.mlib`, `.class` and `.dlg` file under `C:\Program Files\Stata19\` (among them `sktest.ado`, `swilk.ado`, `lfit.ado`, `lstat.ado`, `roctab.ado`); the user-written commands in `jamovi_dev\tools\stata_ado`; and the copies of Stata's source in `jamovi_dev\v1_work\explore\` (`v12_stata_sources*.txt`). Stata's help files (`.sthlp`) are not needed and are not opened either.
2. **Other implementations' source code of these methods**, in any language: the Fortran of Algorithm AS 181 and of Remark AS R94 (StatLib, or the listings printed in the journal), and the source of any R, Python or other package that computes the skewness and kurtosis test or Hosmer-Lemeshow. **R's own `src/library/stats/src/swilk.c` is not on this list** (the owner's QD-1 (e)): Q1 may read it, for the n = 3 program of Section 7. Calling R's `stats::shapiro.test()` and `stats::quantile()` as functions, to check results, is allowed.
3. **The copying audit:** `jamovi_dev\reports\*_R9-audit.md` and everything in `jamovi_dev\audit_work\`. Also Q0's report, `jamovi_dev\reports\*_Q0.md`.
4. **The earlier code in Git:** no `git log -p`, `git show`, `git diff`, `git blame`, `git grep` across revisions, `git archive` or checkout of an earlier revision for these paths: `R/ols_diag.R`, `R/binreg_diag.R`, `validation/87b_r_ols_diag.R`, `validation/89b_r_binreg_diag.R`, `validation/87_stata_ols_diag.do`, `validation/89_stata_binreg_diag.do`, `validation/exploration/v12_r_ols.R`, `validation/exploration/v12_r_binreg.R`, `README.md`. Plain `git log --stat` (names only) and `git diff` of Q1's own uncommitted work are allowed.
5. **Every other copy of the earlier code:** the release tags' trees (`release-1.0.0` to `release-1.4.0`) and every clone, snapshot, build or installed package outside this clone's working tree: the gate clones and `r9_work` in `jamovi_dev\`, the `.jmo` files, `build/`, `temp/`, and the installed module in `%APPDATA%\jamovi\modules\raidermetrics`. `test-legacy-1-2.R` and `test-legacy-1-3.R` build released packages in temporary folders when they run; running them is allowed, opening what they extract is not.
6. **Passages of this repository that describe the earlier code:**
   - `DIAGNOSTICS_SPEC.md`, the lines that hold Q0's dated notes about the copying audit: the bullet "The skewness and kurtosis row" in Section 3.5 (line 156 at Q0), the Hosmer-Lemeshow paragraph of Section 4.3 (line 229), the paragraph before Section 10.1's table (line 616), the table rows Q-L3 and Q-B1 of Section 10.1 (lines 622 and 630), and the bullet `ols_diag_bp(dd, vars)` of the function list (line 926);
   - (README.md may be read: Q0 replaced its two blocks that held the earlier code with stubs, QD-0. Its history stays under item 4.)
   - `validation/87_stata_ols_diag.do`, `validation/89_stata_binreg_diag.do` and their logs `validation/output/87_stata_ols_diag.log`, `89_stata_binreg_diag.log`;
   - every file in `validation/exploration/` whose name starts with `v12_`.

## What Q1 may read

Only these, and Q1's report lists, with the time read, every one it opened (Section 2 of the specification):

- this file and `PATCH_1_4_1_SPEC.md`;
- the published sources named in each section below, from the places given there, and R's own help pages (documentation, not source), such as `?shapiro.test` and `?quantile`;
- `tests/testthat/` (every file), `validation/reference/` (values, read with R), `validation/data/`;
- `CONVENTIONS.md`, `CLAUDE.md`, and the rest of `DIAGNOSTICS_SPEC.md`;
- the rest of `R/` (the stubs included), for the module's style and helpers such as `rm_note()`;
- `README.md` (the stubs of Sections 8 and 9 included), and R's `swilk.c` (at `https://svn.r-project.org/R/tags/R-4-5-3/src/library/stats/src/swilk.c`, or Q0's copy in `jamovi_dev\q0_work\swilk_c\swilk.c`, SHA-256 `20a9b19182a92bbc68896c21cd3c1d337ce7bb7de34a98bfa8a78de13e27177d`);
- `validation/r_validation_lib.R`, `validation/terms_r_lib.R`, `validation/terms_stata_lib.do` (its `tp` program, if Q1 writes the Stata program of Section 7), `validation/94_mc_diag_size_power.R`, and the stubbed `validation/87b_r_ols_diag.R` and `validation/89b_r_binreg_diag.R`.

## The decision rule

Every comparison with a reference below uses CONVENTIONS 7's decision rule, as `tests/testthat/helper-references.R` implements it (`parity_ok()`): a value passes when its relative difference from the reference is at most 1e-6, or, only when the reference's absolute value is below 1e-6, when its absolute difference is at most 1e-8 (1e-10 for a p-value). Both missing agree.

---

## 1. `ols_diag_sktest(x)`: the skewness and kurtosis test (module)

**File:** `R/ols_diag.R`. Internal (not exported). Base R and `stats` only.

**Argument:** `x`, a numeric vector of residuals, no missing values, length n ≥ 8. The caller, `ols_diag_normality(dd)`, calls it only when n ≥ 8, and only for an unweighted fit that is not exact; otherwise it blanks the row itself.

**Returns** a list with exactly these five elements, in this order, each an unnamed scalar:

| Element | Type | What it is |
|---|---|---|
| `p_skew` | double | the p-value of the test based on skewness alone |
| `p_kurt` | double | the p-value of the test based on kurtosis alone |
| `chi2` | double | the joint statistic **with Royston's adjustment**, Stata's "Adj chi2(2)" |
| `df` | integer | always `2L` |
| `p` | double | the p-value of the adjusted joint statistic |

Every double is a finite number or `NA_real_`, never `NaN` or `Inf`. The caller appends `list(notes = ...)` with `c()`, and the jamovi layer reads the elements by name (`R/diag_layer.R`, the Normality table's row "Skewness and kurtosis").

**Behavior to match:** Stata's `sktest` on the same residuals, default (adjusted), unweighted: `r(p_skew)`, `r(p_kurt)`, `r(chi2)`, `r(p_chi2)`. The skewness and kurtosis are the moment coefficients with divisor n.

**At the edges, as the references and tests show them:**
- The references cover n = 8, 20, 2,000, 6,000 and the other sample sizes of pipeline 87's specs; their p-values run from about 3.5e-34 to 0.94, and the adjusted χ² up to about 120.
- [R] sktest's technical note says that with the adjustment the χ² "might show as '.'", an absurdly large value. Wherever a quantity of the published formulas has no real value or underflows, the affected elements are `NA_real_`. No reference and no test holds such a case.
- n < 8 never reaches this function.

**Published sources (readable):**
- [R] sktest, "Methods and formulas", printed pages 2901 to 2903 of the Stata 19 [R] manual (`C:\Program Files\Stata19\docs\r.pdf`, PDF pages 2912 to 2914): every formula and constant of the test, Royston's adjustment included.
- [R] summarize, "Methods and formulas", printed page 3012 (PDF page 3023): the moments, the coefficient of skewness and the coefficient of kurtosis.
- D'Agostino, R. B., A. J. Belanger and R. B. D'Agostino, Jr. 1990. A suggestion for using powerful and informative tests of normality. *American Statistician* 44: 316-321 (if the owner supplies it; not needed beyond the manual).
- Royston, P. 1991c [the letter is [R] sktest's]. sg3.5: Comment on sg3.4 and an improved D'Agostino test. *Stata Technical Bulletin* 3: 23-24 (optional).

**Checked by:**
- `tests/testthat/test-diag-ols.R`: the block `sk` against `validation/reference/stata_diag_ols.dta` (Stata's `sktest`) and `validation/reference/r_diag_ols.rds`, for the specs bundled (every SE type), diag, terms, logy, ihsy, the 1e8-scaled covariate, n8, n20 and big; the blank row below n = 8. Decision rule.
- `tests/testthat/test-diag-headless-1.R` (the analysis shows exactly the function's values, tolerance 0), `test-ols-r-equivalent.R` (against the README's R equivalent, decision rule), `test-edge-diag-linear.R` (finite values where expected).
- `tests/testthat/test-legacy-1-2.R` and `test-legacy-1-3.R`: the Normality table of the 1.2.0 setting against the released 1.2.1 and 1.3.0 packages, **difference exactly 0 at present**: see the specification, Section 5, row T-2, and decision QD-2.
- The UI items of `uitest/clickthrough_ols.yaml` (the Normality table against `stata_diag_ols.dta`, at displayed precision).

## 2. `ols_diag_swilk_large(x)`: Shapiro-Wilk above 5,000 rows (module): NOT IN Q1'S SCOPE

*Settled in Q0 (QD-1 (e)):* the function follows R's `swilk.c`, and Q0 restored it from `release-1.4.0` with a header crediting `swilk.c` (The R Core Team, GPL-2 or later) and Royston (1995, AS R94). Q1 does not change it. The text below stays as the record of its interface and checks.

**File:** `R/ols_diag.R`. Internal. Base R and `stats` only.

**Argument:** `x`, a numeric vector of residuals, in any order, no missing values. `ols_diag_swilk()` calls it when n > 5,000, where `stats::shapiro.test()` refuses; a test calls it directly at n = 5,000. It should give the right answer for every n from 12 up.

**Returns** a list with exactly these three elements, in this order, each an unnamed double scalar:

| Element | What it is |
|---|---|
| `W` | the Shapiro-Wilk statistic |
| `z` | W's normalizing transformation: approximately standard normal under normality, large when W is small |
| `p` | the upper-tail probability of `z` |

These are what Stata's `swilk` reports as `r(W)`, `r(z)` and `r(p)`, and what `shapiro.test()` reports as the statistic and p-value. In pipeline 87's case of 6,000 rows, z is about 1.67 and p about 0.047.

**Published sources:**
- Shapiro, S. S., and M. B. Wilk. 1965. An analysis of variance test for normality (complete samples). *Biometrika* 52: 591-611: the statistic.
- Royston, P. 1992. Approximating the Shapiro-Wilk W-test for non-normality. *Statistics and Computing* 2: 117-119: the approximate coefficients and the normalizing transformation for large n.
- Royston, P. 1995. Remark AS R94: A remark on Algorithm AS 181: The W test for normality. *Applied Statistics* 44: 547-551: the extension of the range of n.
- [R] swilk, "Methods and formulas", printed page 3037 (PDF page 3048), gives only these citations, and NAG's documentation of its routine `g01ddc` gives the definition of W but not the approximation.
- **None of the three papers is openly readable** (Springer and JSTOR). Decision QD-1 settles how Q1 gets them: recommended, the owner places PDFs from the Texas Tech library in `jamovi_dev\q1_sources\`.

**Checked by:** `tests/testthat/test-diag-ols.R`, "Shapiro-Wilk and the skewness test across their ranges": the block `sw` of spec big (n = 6,000) against `stata_diag_ols.dta` and `r_diag_ols.rds`; and, at n = 5,000, W and p against `stats::shapiro.test()` on the same residuals. Decision rule.

## 3. `binreg_diag_hl(dd, groups = 10L)`: Hosmer and Lemeshow's test (module)

**File:** `R/binreg_diag.R`. Internal. Base R and `stats` only.

**Arguments:**
- `dd`, the design from `binreg_diag_design()` (`R/diag_link.R`). The function uses `dd$y` (the outcome as 0 and 1, numeric), `dd$p` (the fitted probabilities, strictly between 0 and 1) and `dd$weighted` (logical).
- `groups`, the number of groups asked for (`hlGroups`, 3 to 100). It may arrive as a double (10, 5).

**Returns** a list with exactly these six elements, in this order:

| Element | Type | What it is |
|---|---|---|
| `stat` | double | the Hosmer-Lemeshow χ² |
| `df` | integer | the number of groups formed less 2 |
| `p` | double | the χ² upper-tail p-value on `df` |
| `groups` | integer | the number of groups formed, m (at most `groups`) |
| `table` | data.frame | one row per group, columns below |
| `notes` | list | footnote codes, made with `rm_note()` |

`table` has exactly these columns, in this order: `group` (integer, 1 to m), `cutoff` (double), `obs1`, `exp1`, `obs0`, `exp0`, `total` (all double). For each group: `total` its number of rows, `obs1` its observed events, `exp1` the sum of its fitted probabilities, `obs0 = total - obs1` and `exp0 = total - exp1`, and `cutoff` its upper cutoff (below).

**Blank results:**
- **Weighted** (`dd$weighted` true): `stat`, `p` `NA_real_`, `df` and `groups` `NA_integer_`, `table` with zero rows and the columns and types above, `notes` `list(rm_note("diag_weights"))`.
- **Fewer than three groups formed** (m < 3): `stat`, `p` `NA_real_`, `df` `NA_integer_`, `groups` m as an integer, `table` with zero rows, `notes` `list(rm_note("hl_few_groups", groups = m))`, so the note's data is `list(groups = m)` with m an integer.
- Otherwise `notes` is `list()`.

**Callers:** the jamovi layer (`R/diag_layer.R`) fills the Hosmer-Lemeshow table from `stat`, `df`, `p` and `groups`, and the groups table from `table`'s columns, hiding it when it has no rows; script 94 reads `$p`.

**Behavior to match:** Stata's `estat gof, group(G)` after `logit` or `probit`, unweighted: `r(chi2)`, `r(df)`, `r(m)`, `r(p)`. The robust and clustered SE types change nothing.

**The groups, as the published sources define them:**
- [R] estat gof, "Methods and formulas": the rows ordered by fitted probability; the upper boundary of group i is the fitted probability at the smallest position whose cumulative count reaches N i / G; the groups are the intervals between successive boundaries, closed on the right.
- [D] pctile, "Methods and formulas": the default percentile (which averages two adjacent ordered values in one stated case), and `xtile`'s categories, including when a category is empty and where its elements then go.
- In every reference case and in the tests' cases, the groups formed and the `cutoff` column agree with [D] pctile's default percentiles of the fitted probabilities at 100 i / G, for i = 1, ..., G - 1, with `xtile`'s categories, with the largest fitted probability as the last group's cutoff, and with empty categories not counted as groups. Q0 checked this against the module's 1.4.0 results on the bundled, diag and terms fits, logit and probit, for every G from 3 to 30 and 40, 50, 60, 75 and 100 (165 cases), and on the two few-predictions cases of the tests. Rows with equal fitted probabilities always fall in the same group.
- **A numerical caution, from Q0's own check:** every reference case has N a multiple of G (N = 1,500 or 2,000; G = 10 or 5), so every internal boundary is the case [D] pctile treats separately, where N i / G is a whole number. R's `quantile(type = 2)`, which implements that percentile, missed the case at G = 20, 50 and 100 on the 1,500-row data, because N i / G is evaluated in floating point; it agreed everywhere else. The tests check only the structure of the groups for G other than 5 and 10, so they would not notice.

**The statistic:** Hosmer and Lemeshow's, over the groups formed: for group g with n_g rows, O_g observed events and E_g expected events, the sum of (O_g - E_g)^2 / (E_g (1 - E_g / n_g)), on m - 2 degrees of freedom (DIAGNOSTICS_SPEC.md Section 4.3 states it outside the passages listed above; [R] estat gof states the Pearson form it is "calculated similarly" to).

**Published sources (readable):**
- [R] estat gof, "Methods and formulas", printed page 759 of the [R] manual (PDF page 770), and "Stored results", page 758.
- [D] pctile, "Methods and formulas", printed page 783 of the Stata 19 [D] manual (`C:\Program Files\Stata19\docs\d.pdf`, PDF page 790).
- Hosmer, D. W., Jr., and S. A. Lemeshow. 1980. Goodness of fit tests for the multiple logistic regression model. *Communications in Statistics: Theory and Methods* 9: 1043-1069 (if the owner supplies it).

**Checked by:**
- `tests/testthat/test-diag-binreg.R`: blocks `hl10`, `hl5` and `hltab10` (n, obs1, exp1, cut) against `validation/reference/stata_diag_binreg.dta` (`estat gof`'s results; the table computed in pipeline 89) and `r_diag_binreg.rds`, for logit and probit on the bundled and diag data and logit on the terms data (decision rule); the table's identities; the SE types; G = 3, 7, 20, 50 and 100 (structure: groups between 3 and G, df = groups - 2, totals summing to n, cutoffs strictly increasing); two and three distinct predictions; the weights blank.
- `test-diag-headless-1.R` (tolerance 0 against the analysis), `test-diag-auxfit.R` (`identical()` on two calls), `test-binreg-r-equivalent.R` (against the README's R equivalent, decision rule), `test-edge-diag-binary.R`.
- `test-legacy-1-2.R` and `test-legacy-1-3.R`: the Hosmer-Lemeshow and groups tables of the 1.2.0 setting (G = 5) against the released packages, **difference exactly 0 at present** (the specification, Section 5, row T-2; decision QD-2).
- The UI items of `uitest/clickthrough_binreg.yaml` (against `stata_diag_binreg.dta`, at displayed precision).

## 4. `sk_test(x, adjust)`: the skewness and kurtosis test (R reference)

**File:** `validation/87b_r_ols_diag.R`. **Self-contained:** script 94 evaluates only the top-level assignments named `ols`, `nr2`, `sk_test` and `sw_test` from this file (`ref_defs()` in `validation/94_mc_diag_size_power.R`), so any helper must be defined inside the function's body. Base R and `stats` only. Written independently of Section 1 (the specification, Section 2).

**Arguments:** `x`, residuals, n ≥ 8 (the script calls it only then); `adjust`, `TRUE` or `FALSE`.

**Returns** a named numeric vector:
- `adjust = TRUE`: `c(p_skew = , p_kurt = , chi2 = , p = )`, as in Section 1 (no `df`);
- `adjust = FALSE`: `c(chi2 = , p = )`, the joint statistic **without** Royston's adjustment and its χ²(2) upper-tail p-value: Stata's `sktest, noadjust`.

**Callers:** `norm_blocks()` writes the blocks `sk` (adjusted) and `sk_na` (unadjusted); script 94 uses `sk_test(e, TRUE)[["p"]]` at n = 300.

**Sources:** as Section 1.

**Checked by:** `validation/87c_compare_ols_diag.R` (every row of 87b's output against do-file 87's, decision rule), and through the committed `r_diag_ols.rds` the module's tests. The script's output must reproduce the committed `validation/reference/r_diag_ols.rds` in the class the specification's Section 5 states (row P-87b).

## 5. `sw_test(x)`: Shapiro-Wilk (R reference): NOT IN Q1'S SCOPE

*Settled in Q0 (QD-1 (e)):* restored from `release-1.4.0` with the same attribution as Section 2; Q1 does not change it. The text below stays as the record.

**File:** `validation/87b_r_ols_diag.R`. Self-contained, as Section 4. Written independently of Section 2.

**Argument:** `x`, residuals, any n ≥ 3 (the script's cases are n = 3, 7, 8, 20, 2,000, 6,000 and the sizes of its other specs; script 94's n = 300).

**Returns** `c(W = , z = , p = )`, named, as Section 2, for every n ≥ 3. R's documentation of `shapiro.test()` (its help page, "Details") states that the p-value is exact at n = 3 and that approximations are used otherwise, separately for 4 ≤ n ≤ 11 and n ≥ 12, after Royston (1992, 1995). The references show:
- **n = 3:** the exact p-value of W under normality, and z = −Φ⁻¹(p) (`r_diag_ols.rds`, spec n3: W 0.95398884, z −0.22014966, p 0.58712270), the p-value `shapiro.test()` reports at n = 3;
- **4 ≤ n ≤ 11:** specs n7 and n8;
- **n ≥ 12:** the other specs.

**Callers:** `norm_blocks()` writes the block `sw` and cross-checks W and p against `shapiro.test()` (n ≤ 5,000) into `87b_r_ols_crosscheck.csv`; script 94 uses `sw_test(e)[["p"]]`.

**Sources:** as Section 2, with Shapiro and Wilk (1965) for the exact distribution at n = 3.

**Checked by:** 87c against do-file 87's `sw` block; through `r_diag_ols.rds`, the module's tests. Class: the specification's Section 5, row P-87b.

## 6. `hl(y, p, G)`: Hosmer and Lemeshow's test (R reference)

**File:** `validation/89b_r_binreg_diag.R`. Self-contained: script 94 evaluates only the assignments named `delong` and `hl` from this file. Base R and `stats` only. Written independently of Section 3.

**Arguments:** `y` (0 and 1), `p` (fitted probabilities), `G` (10 or 5 here).

**Returns** a list with these elements: `chi2`, `df` (= m − 2), `m` (groups formed), `p`, and the per-group vectors `n`, `obs1`, `exp1`, `cut`, each of length m (the groups and cutoffs as Section 3).

**Callers:** `fit_blocks()` writes `chi2`, `df`, `m`, `p` into the blocks `hl10` and `hl5`, and, for G = 10, one row per group of `n`, `obs1`, `exp1`, `cut` into `hltab10`; script 94 uses `hl(y, p, 10)$p` at n = 1,500.

**Sources:** as Section 3.

**Checked by:** `validation/89c_compare_binreg_diag.R` against do-file 89's output, decision rule; through `r_diag_binreg.rds`, the module's tests. Class: the specification's Section 5, row P-89b.

## 7. Do-file 87 at n = 3 (QD-4 (a), settled)

Pipeline 87's Stata reference records, for spec n3, Shapiro-Wilk's W from Stata and the **exact** p-value at n = 3 with z = −Φ⁻¹(p) (the committed `stata_diag_ols.dta`, block `sw`, spec n3: W 0.95398884, z −0.22014966, p 0.58712270). No Stata command supplies that p-value: `swilk` reports its own approximation, about 1.2e-5 away (relative). Q1 writes a short Stata program, in a new file `validation/sw_n3_stata_lib.do` (its first line a comment giving its filename, CLAUDE.md "Conventions"), that takes W (from `swilk`'s `r(W)`) at n = 3 and returns the exact p and z = −Φ⁻¹(p) in `r(p)` and `r(z)`. Its formula may come from Shapiro and Wilk (1965) or from R's `swilk.c` (the owner, QD-4), cited in its header. Q2 includes it in do-file 87 and updates every list that names validation libraries (rule 15 from 1.1.0). Q1 checks it on the committed values above, in a scratch Stata batch run that writes nothing under `validation/` (its log scanned and deleted, CONVENTIONS 7, rule 6 from 1.1.0).

## 8. README.md's `sktest()`: the skewness and kurtosis test (R equivalent)

**Where:** `README.md`, "Linear regression in R", the diagnostics block between `<!-- r-equivalent-ols-diag:begin -->` and its end marker (the stub `sktest <- function(x) stop("rewritten in 1.4.1 (Q1)")`, line 923 at Q0). Written for readers of the README: plain base R and `stats`, self-contained, short, with a comment line citing [R] sktest. Written independently of Sections 1 and 4 (QD-5).

**Argument:** `x`, the residuals `e <- residuals(fit)` of the block, n ≥ 8.

**Returns** the named numeric vector `c(pSkew = , pKurt = , chi2 = , df = 2, p = )`, as Section 1 (chi2 the adjusted statistic). The next line of the block, unchanged, uses it: `skTest <- if (!weights) sktest(e) else c(pSkew = NA, pKurt = NA, chi2 = NA, df = NA, p = NA)`.

**Sources:** as Section 1.

**Checked by:** `tests/testthat/test-ols-r-equivalent.R`, "the Linear Regression R equivalent's diagnostics reproduce the analysis's (1.2.0)", which runs the block and compares `skTest` with the module's row by the decision rule (p-values with the p rule).

## 9. README.md's `hosmer()`: Hosmer and Lemeshow's test (R equivalent)

**Where:** `README.md`, Binary Regression's diagnostics block between `<!-- r-equivalent-binreg-diag:begin -->` and its end marker (the stub `hosmer <- function(y, p, G = 10) stop("rewritten in 1.4.1 (Q1)")`, line 1268 at Q0). Written for readers of the README, as Section 8, citing [R] estat gof and [D] pctile. Written independently of Sections 3 and 6.

**Arguments:** `y` (`yy <- d$ybin`, 0 and 1), `p` (`fitted(m0)`), `G` (10 by default).

**Returns** the named numeric vector `c(chi2 = , df = , p = , groups = )`: the statistic, the groups formed less 2, its p-value and the groups formed, as Section 3. The next line of the block, unchanged, uses it: `hlTest <- if (weights) c(chi2 = NA, df = NA, p = NA, groups = NA) else hosmer(yy, p, 10)`. The README's prose above the block ("grouped by their predicted probability as Stata's `estat gof, group()` groups them, with tied predictions kept together") stays true.

**Sources:** as Section 3.

**Checked by:** `tests/testthat/test-binreg-r-equivalent.R`, "the Binary Regression R equivalent's diagnostics reproduce the analysis's (1.2.0)", which runs the block for both links and every SE and weight case and compares `hlTest` with the module's by the decision rule.
